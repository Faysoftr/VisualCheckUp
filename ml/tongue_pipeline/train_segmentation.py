"""Stage 2: Lightweight mobile tongue segmentation trainer (U-Net + MobileNetV3 / DeepLabV3+)
with Dice + IoU tracking and LiteRT (.tflite) / ONNX export for Flutter Android & iOS.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import albumentations as A
import cv2
import numpy as np
import segmentation_models_pytorch as smp
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, Dataset
from tqdm import tqdm


class TongueSegDataset(Dataset):
    def __init__(
        self,
        image_paths: list[Path],
        masks_dir: Path,
        img_size: int = 256,
        is_train: bool = True,
    ) -> None:
        self.samples: list[tuple[Path, Path]] = []
        for ip in image_paths:
            mp = masks_dir / f"{ip.stem}.png"
            if mp.exists():
                self.samples.append((ip, mp))
        if not self.samples:
            raise ValueError(f"No matching image/mask pairs found in {masks_dir}")

        if is_train:
            self.transform = A.Compose(
                [
                    A.Resize(img_size, img_size),
                    A.HorizontalFlip(p=0.5),
                    A.ShiftScaleRotate(
                        shift_limit=0.08,
                        scale_limit=0.14,
                        rotate_limit=18,
                        border_mode=cv2.BORDER_CONSTANT,
                        p=0.7,
                    ),
                    # Simulate warm indoor lamps, cool daylight, and phone camera exposure drift
                    A.ColorJitter(
                        brightness=0.22,
                        contrast=0.22,
                        saturation=0.22,
                        hue=0.04,
                        p=0.75,
                    ),
                    A.GaussianBlur(blur_limit=(3, 5), p=0.2),
                ]
            )
        else:
            self.transform = A.Compose([A.Resize(img_size, img_size)])

    def __len__(self) -> int:
        return len(self.samples)

    def __getitem__(self, idx: int) -> tuple[torch.Tensor, torch.Tensor]:
        img_path, mask_path = self.samples[idx]
        bgr = cv2.imread(str(img_path))
        rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        mask = cv2.imread(str(mask_path), cv2.IMREAD_GRAYSCALE)
        mask = (mask > 127).astype(np.float32)

        aug = self.transform(image=rgb, mask=mask)
        image_t = torch.from_numpy(aug["image"]).permute(2, 0, 1).float() / 255.0
        mask_t = torch.from_numpy(aug["mask"]).unsqueeze(0).float()
        return image_t, mask_t


def compute_dice_iou(logits: torch.Tensor, targets: torch.Tensor, eps: float = 1e-6) -> tuple[float, float]:
    probs = torch.sigmoid(logits)
    preds = (probs >= 0.5).float()
    inter = (preds * targets).sum(dim=(1, 2, 3))
    pred_sum = preds.sum(dim=(1, 2, 3))
    targ_sum = targets.sum(dim=(1, 2, 3))
    dice = ((2.0 * inter + eps) / (pred_sum + targ_sum + eps)).mean().item()
    union = pred_sum + targ_sum - inter
    iou = ((inter + eps) / (union + eps)).mean().item()
    return dice, iou


class ProbabilityWrapper(nn.Module):
    """Wraps segmentation logits with Sigmoid + NHWC output for LiteRT mobile runtime."""

    def __init__(self, core: nn.Module) -> None:
        super().__init__()
        self.core = core

    def forward(self, nhwc_rgb_0_to_1: torch.Tensor) -> torch.Tensor:
        nchw = nhwc_rgb_0_to_1.permute(0, 3, 1, 2)
        logits = self.core(nchw)
        probs = torch.sigmoid(logits)
        return probs.permute(0, 2, 3, 1)


def export_model(model: nn.Module, img_size: int, out_dir: Path, export_litert: bool) -> None:
    model_cpu = ProbabilityWrapper(model.cpu().eval())
    dummy_nhwc = torch.randn(1, img_size, img_size, 3)

    onnx_path = out_dir / "tongue_segmentation.onnx"
    torch.onnx.export(
        model_cpu,
        dummy_nhwc,
        str(onnx_path),
        input_names=["image_nhwc"],
        output_names=["mask_prob_nhwc"],
        opset_version=17,
    )
    print(f"Exported ONNX: {onnx_path}")

    if not export_litert:
        return

    tflite_path = out_dir / "tongue_segmentation.tflite"
    try:
        import ai_edge_torch

        edge_model = ai_edge_torch.convert(model_cpu, (dummy_nhwc,))
        edge_model.export(str(tflite_path))
        print(f"Exported LiteRT (.tflite): {tflite_path}")
    except ImportError:
        print(
            "[INFO] ai-edge-torch not installed. Convert ONNX -> LiteRT using:\n"
            f"  pip install ai-edge-torch  (Linux/Colab) OR onnx2tf -i {onnx_path} -o {out_dir / 'tf_saved'}"
        )


def build_model(arch: str, encoder: str) -> nn.Module:
    if arch == "unet":
        return smp.Unet(encoder_name=encoder, encoder_weights="imagenet", in_channels=3, classes=1)
    if arch == "unetplusplus":
        return smp.UnetPlusPlus(encoder_name=encoder, encoder_weights="imagenet", in_channels=3, classes=1)
    if arch == "deeplabv3plus":
        return smp.DeepLabV3Plus(encoder_name=encoder, encoder_weights="imagenet", in_channels=3, classes=1)
    raise ValueError(f"Unsupported architecture: {arch}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Train mobile tongue segmentation model")
    parser.add_argument("--images-dir", type=Path, required=True)
    parser.add_argument("--masks-dir", type=Path, required=True)
    parser.add_argument("--arch", choices=["unet", "unetplusplus", "deeplabv3plus"], default="unet")
    parser.add_argument("--encoder", type=str, default="timm-mobilenetv3_large_100")
    parser.add_argument("--img-size", type=int, default=256)
    parser.add_argument("--epochs", type=int, default=35)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--lr", type=float, default=3e-4)
    parser.add_argument("--val-ratio", type=float, default=0.15)
    parser.add_argument("--out-dir", type=Path, default=Path("outputs/segmentation"))
    parser.add_argument("--export-litert", action="store_true")
    args = parser.parse_args()

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    all_images = sorted(
        p for p in args.images_dir.iterdir() if p.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}
    )
    rng = np.random.default_rng(42)
    indices = rng.permutation(len(all_images))
    val_count = max(1, int(len(all_images) * args.val_ratio))
    val_imgs = [all_images[i] for i in indices[:val_count]]
    train_imgs = [all_images[i] for i in indices[val_count:]]

    train_ds = TongueSegDataset(train_imgs, args.masks_dir, img_size=args.img_size, is_train=True)
    val_ds = TongueSegDataset(val_imgs, args.masks_dir, img_size=args.img_size, is_train=False)
    train_loader = DataLoader(train_ds, batch_size=args.batch_size, shuffle=True, num_workers=2)
    val_loader = DataLoader(val_ds, batch_size=args.batch_size, shuffle=False, num_workers=2)

    model = build_model(args.arch, args.encoder).to(device)
    bce_loss = nn.BCEWithLogitsLoss()
    dice_loss = smp.losses.DiceLoss(mode="binary")
    optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=1e-4)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=args.epochs)

    args.out_dir.mkdir(parents=True, exist_ok=True)
    best_dice = 0.0
    history: list[dict[str, float]] = []

    for epoch in range(1, args.epochs + 1):
        model.train()
        train_loss = 0.0
        for imgs, masks in tqdm(train_loader, desc=f"Epoch {epoch}/{args.epochs} [train]", leave=False):
            imgs, masks = imgs.to(device), masks.to(device)
            optimizer.zero_grad()
            logits = model(imgs)
            loss = 0.5 * bce_loss(logits, masks) + 0.5 * dice_loss(logits, masks)
            loss.backward()
            optimizer.step()
            train_loss += loss.item()
        scheduler.step()

        model.eval()
        dices, ious = [], []
        with torch.no_grad():
            for imgs, masks in val_loader:
                imgs, masks = imgs.to(device), masks.to(device)
                logits = model(imgs)
                d, iou = compute_dice_iou(logits, masks)
                dices.append(d)
                ious.append(iou)

        val_dice = float(np.mean(dices))
        val_iou = float(np.mean(ious))
        history.append({"epoch": epoch, "train_loss": train_loss / max(1, len(train_loader)), "val_dice": val_dice, "val_iou": val_iou})
        print(f"Epoch {epoch:02d} | loss={history[-1]['train_loss']:.4f} | val_dice={val_dice:.4f} | val_iou={val_iou:.4f}")

        if val_dice > best_dice:
            best_dice = val_dice
            torch.save(model.state_dict(), args.out_dir / "best_tongue_seg.pt")

    (args.out_dir / "metrics_history.json").write_text(json.dumps(history, indent=2), encoding="utf-8")
    model.load_state_dict(torch.load(args.out_dir / "best_tongue_seg.pt", map_location="cpu"))
    export_model(model, args.img_size, args.out_dir, export_litert=args.export_litert)


if __name__ == "__main__":
    main()
