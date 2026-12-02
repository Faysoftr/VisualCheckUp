"""Stage 3: Multi-Task Tongue Visual Feature Classifier (EfficientNet-B0 / MobileNetV3-Large).

Predicts 6 non-diagnostic visual attributes simultaneously from segmented tongue crops:
  1. base_color     (4): pink, red, pale, purplish
  2. coating_level  (3): none, thin, thick
  3. coating_color  (4): none, white, yellow, other
  4. texture        (3): smooth, rough, fissured
  5. fissures       (2): absent, present
  6. visible_lesions(3): noneVisible, patchy, uncertain
"""

from __future__ import annotations

import argparse
from pathlib import Path

import albumentations as A
import cv2
import numpy as np
import timm
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, Dataset
from tqdm import tqdm

from schema import (
    BASE_COLOR_TO_IDX,
    COATING_COLOR_TO_IDX,
    COATING_LEVEL_TO_IDX,
    FISSURE_TO_IDX,
    LESION_TO_IDX,
    TEXTURE_TO_IDX,
    load_jsonl,
)


class TongueMultiTaskDataset(Dataset):
    def __init__(self, manifest_path: Path, images_dir: Path, img_size: int = 224, is_train: bool = True) -> None:
        self.records = [r for r in load_jsonl(manifest_path) if r.get("image_quality", "acceptable") == "acceptable"]
        self.images_dir = images_dir
        if is_train:
            self.transform = A.Compose(
                [
                    A.Resize(img_size, img_size),
                    A.HorizontalFlip(p=0.5),
                    A.Rotate(limit=15, border_mode=cv2.BORDER_CONSTANT, p=0.6),
                    A.ColorJitter(brightness=0.15, contrast=0.15, saturation=0.12, hue=0.02, p=0.6),
                ]
            )
        else:
            self.transform = A.Compose([A.Resize(img_size, img_size)])

    def __len__(self) -> int:
        return len(self.records)

    def __getitem__(self, idx: int) -> tuple[torch.Tensor, dict[str, torch.Tensor]]:
        rec = self.records[idx]
        img_rel = rec.get("image_path") or f"{rec['image_id']}.jpg"
        bgr = cv2.imread(str(self.images_dir / img_rel))
        rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        aug = self.transform(image=rgb)["image"]
        x = torch.from_numpy(aug).permute(2, 0, 1).float() / 255.0

        vf = rec["visual_findings"]
        targets = {
            "base_color": torch.tensor(BASE_COLOR_TO_IDX[vf["base_color"]], dtype=torch.long),
            "coating_level": torch.tensor(COATING_LEVEL_TO_IDX[vf["coating"]], dtype=torch.long),
            "coating_color": torch.tensor(COATING_COLOR_TO_IDX[vf.get("coating_color", "none")], dtype=torch.long),
            "texture": torch.tensor(TEXTURE_TO_IDX[vf.get("texture", "smooth")], dtype=torch.long),
            "fissures": torch.tensor(FISSURE_TO_IDX[vf.get("fissures", "absent")], dtype=torch.long),
            "visible_lesions": torch.tensor(LESION_TO_IDX[vf.get("visible_lesions", "noneVisible")], dtype=torch.long),
        }
        return x, targets


class MultiTaskTongueNet(nn.Module):
    def __init__(self, backbone_name: str = "efficientnet_b0") -> None:
        super().__init__()
        self.backbone = timm.create_model(backbone_name, pretrained=True, num_classes=0)
        feat_dim = self.backbone.num_features
        self.drop = nn.Dropout(0.25)
        self.head_base_color = nn.Linear(feat_dim, 4)
        self.head_coating_level = nn.Linear(feat_dim, 3)
        self.head_coating_color = nn.Linear(feat_dim, 4)
        self.head_texture = nn.Linear(feat_dim, 3)
        self.head_fissures = nn.Linear(feat_dim, 2)
        self.head_lesions = nn.Linear(feat_dim, 3)

    def forward(self, x: torch.Tensor) -> dict[str, torch.Tensor]:
        feat = self.drop(self.backbone(x))
        return {
            "base_color": self.head_base_color(feat),
            "coating_level": self.head_coating_level(feat),
            "coating_color": self.head_coating_color(feat),
            "texture": self.head_texture(feat),
            "fissures": self.head_fissures(feat),
            "visible_lesions": self.head_lesions(feat),
        }


class LiteRtFlatExportWrapper(nn.Module):
    """Exports NHWC input -> concatenated 19-dim probability vector for LiteRT."""

    def __init__(self, net: MultiTaskTongueNet) -> None:
        super().__init__()
        self.net = net

    def forward(self, nhwc_rgb: torch.Tensor) -> torch.Tensor:
        out = self.net(nhwc_rgb.permute(0, 3, 1, 2))
        return torch.cat(
            [
                torch.softmax(out["base_color"], dim=-1),
                torch.softmax(out["coating_level"], dim=-1),
                torch.softmax(out["coating_color"], dim=-1),
                torch.softmax(out["texture"], dim=-1),
                torch.softmax(out["fissures"], dim=-1),
                torch.softmax(out["visible_lesions"], dim=-1),
            ],
            dim=-1,
        )


def main() -> None:
    parser = argparse.ArgumentParser(description="Train multi-task tongue visual feature classifier")
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--val-manifest", type=Path, required=True)
    parser.add_argument("--images-dir", type=Path, required=True)
    parser.add_argument("--backbone", type=str, default="efficientnet_b0")
    parser.add_argument("--img-size", type=int, default=224)
    parser.add_argument("--epochs", type=int, default=25)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--lr", type=float, default=3e-4)
    parser.add_argument("--out-dir", type=Path, default=Path("outputs/features"))
    parser.add_argument("--export-litert", action="store_true")
    args = parser.parse_args()

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    train_ds = TongueMultiTaskDataset(args.manifest, args.images_dir, args.img_size, is_train=True)
    val_ds = TongueMultiTaskDataset(args.val_manifest, args.images_dir, args.img_size, is_train=False)
    train_loader = DataLoader(train_ds, batch_size=args.batch_size, shuffle=True, num_workers=2)
    val_loader = DataLoader(val_ds, batch_size=args.batch_size, shuffle=False, num_workers=2)

    model = MultiTaskTongueNet(args.backbone).to(device)
    ce = nn.CrossEntropyLoss(label_smoothing=0.05)
    optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=1e-4)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=args.epochs)

    args.out_dir.mkdir(parents=True, exist_ok=True)
    best_avg_acc = 0.0
    head_keys = ["base_color", "coating_level", "coating_color", "texture", "fissures", "visible_lesions"]

    for epoch in range(1, args.epochs + 1):
        model.train()
        for x, targets in tqdm(train_loader, desc=f"Epoch {epoch}/{args.epochs} [train]", leave=False):
            x = x.to(device)
            optimizer.zero_grad()
            preds = model(x)
            loss = sum(ce(preds[k], targets[k].to(device)) for k in head_keys) / len(head_keys)
            loss.backward()
            optimizer.step()
        scheduler.step()

        model.eval()
        correct = {k: 0 for k in head_keys}
        total = 0
        with torch.no_grad():
            for x, targets in val_loader:
                x = x.to(device)
                preds = model(x)
                bs = x.size(0)
                total += bs
                for k in head_keys:
                    correct[k] += (preds[k].argmax(dim=-1).cpu() == targets[k]).sum().item()

        accs = {k: correct[k] / max(1, total) for k in head_keys}
        avg_acc = float(np.mean(list(accs.values())))
        print(f"Epoch {epoch:02d} | avg_val_acc={avg_acc:.4f} | " + " ".join(f"{k}={v:.2f}" for k, v in accs.items()))
        if avg_acc > best_avg_acc:
            best_avg_acc = avg_acc
            torch.save(model.state_dict(), args.out_dir / "best_tongue_features.pt")

    model.load_state_dict(torch.load(args.out_dir / "best_tongue_features.pt", map_location="cpu"))
    wrapper = LiteRtFlatExportWrapper(model.cpu().eval())
    dummy = torch.randn(1, args.img_size, args.img_size, 3)
    onnx_path = args.out_dir / "tongue_features.onnx"
    torch.onnx.export(wrapper, dummy, str(onnx_path), input_names=["image_nhwc"], output_names=["attrs_prob_19"], opset_version=17)
    print(f"Exported ONNX: {onnx_path}")

    if args.export_litert:
        try:
            import ai_edge_torch

            edge = ai_edge_torch.convert(wrapper, (dummy,))
            tflite_path = args.out_dir / "tongue_features.tflite"
            edge.export(str(tflite_path))
            print(f"Exported LiteRT (.tflite): {tflite_path}")
        except ImportError:
            print("[INFO] Install ai-edge-torch on Linux/Colab to emit tongue_features.tflite directly.")


if __name__ == "__main__":
    main()
