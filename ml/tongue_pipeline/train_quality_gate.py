"""Stage 3b: Lightweight MobileNetV3-Small 7-Class Tongue Image Quality Gate.

Rejects unusable photos before segmentation/analysis:
  acceptable | blurry | too_dark | overexposed | tongue_cropped |
  tongue_not_extended | excessive_glare
"""

from __future__ import annotations

import argparse
from pathlib import Path

import albumentations as A
import cv2
import timm
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, Dataset
from tqdm import tqdm

from schema import QUALITY_TO_IDX, load_jsonl


class QualityGateDataset(Dataset):
    def __init__(self, manifest_path: Path, images_dir: Path, img_size: int = 224, is_train: bool = True) -> None:
        self.records = load_jsonl(manifest_path)
        self.images_dir = images_dir
        self.transform = A.Compose(
            [A.Resize(img_size, img_size), A.HorizontalFlip(p=0.5)]
            if is_train
            else [A.Resize(img_size, img_size)]
        )

    def __len__(self) -> int:
        return len(self.records)

    def __getitem__(self, idx: int) -> tuple[torch.Tensor, torch.Tensor]:
        rec = self.records[idx]
        img_rel = rec.get("image_path") or f"{rec['image_id']}.jpg"
        bgr = cv2.imread(str(self.images_dir / img_rel))
        rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        aug = self.transform(image=rgb)["image"]
        x = torch.from_numpy(aug).permute(2, 0, 1).float() / 255.0
        y = torch.tensor(QUALITY_TO_IDX[rec.get("image_quality", "acceptable")], dtype=torch.long)
        return x, y


class QualityExportWrapper(nn.Module):
    def __init__(self, core: nn.Module) -> None:
        super().__init__()
        self.core = core

    def forward(self, nhwc_rgb: torch.Tensor) -> torch.Tensor:
        return torch.softmax(self.core(nhwc_rgb.permute(0, 3, 1, 2)), dim=-1)


def main() -> None:
    parser = argparse.ArgumentParser(description="Train MobileNetV3-Small image quality gate")
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--val-manifest", type=Path, required=True)
    parser.add_argument("--images-dir", type=Path, required=True)
    parser.add_argument("--img-size", type=int, default=224)
    parser.add_argument("--epochs", type=int, default=20)
    parser.add_argument("--batch-size", type=int, default=32)
    parser.add_argument("--lr", type=float, default=5e-4)
    parser.add_argument("--out-dir", type=Path, default=Path("outputs/quality"))
    parser.add_argument("--export-litert", action="store_true")
    args = parser.parse_args()

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    train_loader = DataLoader(
        QualityGateDataset(args.manifest, args.images_dir, args.img_size, True),
        batch_size=args.batch_size,
        shuffle=True,
        num_workers=2,
    )
    val_loader = DataLoader(
        QualityGateDataset(args.val_manifest, args.images_dir, args.img_size, False),
        batch_size=args.batch_size,
        shuffle=False,
        num_workers=2,
    )

    model = timm.create_model("mobilenetv3_small_100", pretrained=True, num_classes=len(QUALITY_TO_IDX)).to(device)
    criterion = nn.CrossEntropyLoss()
    optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=1e-4)

    args.out_dir.mkdir(parents=True, exist_ok=True)
    best_acc = 0.0

    for epoch in range(1, args.epochs + 1):
        model.train()
        for x, y in tqdm(train_loader, desc=f"Quality Epoch {epoch}/{args.epochs}", leave=False):
            x, y = x.to(device), y.to(device)
            optimizer.zero_grad()
            loss = criterion(model(x), y)
            loss.backward()
            optimizer.step()

        model.eval()
        correct, total = 0, 0
        with torch.no_grad():
            for x, y in val_loader:
                preds = model(x.to(device)).argmax(dim=-1).cpu()
                correct += (preds == y).sum().item()
                total += y.size(0)
        acc = correct / max(1, total)
        print(f"Epoch {epoch:02d} | val_acc={acc:.4f}")
        if acc > best_acc:
            best_acc = acc
            torch.save(model.state_dict(), args.out_dir / "best_tongue_quality.pt")

    model.load_state_dict(torch.load(args.out_dir / "best_tongue_quality.pt", map_location="cpu"))
    wrapper = QualityExportWrapper(model.cpu().eval())
    dummy = torch.randn(1, args.img_size, args.img_size, 3)
    onnx_path = args.out_dir / "tongue_quality.onnx"
    torch.onnx.export(wrapper, dummy, str(onnx_path), input_names=["image_nhwc"], output_names=["quality_probs_7"], opset_version=17)
    print(f"Exported ONNX: {onnx_path}")

    if args.export_litert:
        try:
            import ai_edge_torch

            edge = ai_edge_torch.convert(wrapper, (dummy,))
            tflite_path = args.out_dir / "tongue_quality.tflite"
            edge.export(str(tflite_path))
            print(f"Exported LiteRT (.tflite): {tflite_path}")
        except ImportError:
            print("[INFO] Install ai-edge-torch on Linux/Colab to emit tongue_quality.tflite directly.")


if __name__ == "__main__":
    main()
