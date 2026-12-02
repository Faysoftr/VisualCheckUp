"""Stage 1–2: Semi-automated tongue mask generation using SAM 2 (Segment Anything 2).

Generates clean binary masks (tongue=255, background=0) plus side-by-side visual
QC previews so annotators can rapidly audit masks in CVAT or Label Studio before
training the lightweight mobile U-Net + MobileNetV3 LiteRT segmenter.
"""

from __future__ import annotations

import argparse
from pathlib import Path

import cv2
import numpy as np
from tqdm import tqdm


def postprocess_binary_mask(mask_bool: np.ndarray) -> np.ndarray:
    """Morphological open/close + keep largest connected component."""
    mask_u8 = (mask_bool.astype(np.uint8)) * 255
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    opened = cv2.morphologyEx(mask_u8, cv2.MORPH_OPEN, kernel)
    closed = cv2.morphologyEx(opened, cv2.MORPH_CLOSE, kernel)

    num_labels, labels, stats, _ = cv2.connectedComponentsWithStats(closed, connectivity=8)
    if num_labels <= 1:
        return closed
    # Ignore background label 0; keep largest foreground component
    largest = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    return np.where(labels == largest, 255, 0).astype(np.uint8)


def build_tongue_prompts(h: int, w: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Returns (box_xyxy, point_coords, point_labels) biased to center tongue
    and negative exterior corners (clothes, upper lip/nose, outer cheeks).
    """
    box = np.array([w * 0.22, h * 0.22, w * 0.78, h * 0.82], dtype=np.float32)
    points = np.array(
        [
            [w * 0.50, h * 0.52],  # Positive: central tongue body
            [w * 0.50, h * 0.42],  # Positive: upper/posterior dorsum
            [w * 0.08, h * 0.90],  # Negative: lower-left clothes/neck
            [w * 0.92, h * 0.90],  # Negative: lower-right clothes/neck
            [w * 0.50, h * 0.08],  # Negative: nose / upper philtrum
            [w * 0.08, h * 0.35],  # Negative: left cheek
            [w * 0.92, h * 0.35],  # Negative: right cheek
        ],
        dtype=np.float32,
    )
    labels = np.array([1, 1, 0, 0, 0, 0, 0], dtype=np.int32)
    return box, points, labels


def save_qc_preview(rgb: np.ndarray, mask_u8: np.ndarray, out_path: Path) -> None:
    contours, _ = cv2.findContours(mask_u8, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    overlay = rgb.copy()
    cv2.drawContours(overlay, contours, -1, (0, 230, 180), 2)
    mask_rgb = cv2.cvtColor(mask_u8, cv2.COLOR_GRAY2RGB)
    combined = np.concatenate([overlay, mask_rgb], axis=1)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(out_path), cv2.cvtColor(combined, cv2.COLOR_RGB2BGR))


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate tongue binary masks with SAM 2")
    parser.add_argument("--images-dir", type=Path, required=True)
    parser.add_argument("--masks-dir", type=Path, required=True)
    parser.add_argument("--preview-dir", type=Path, default=None)
    parser.add_argument("--checkpoint", type=str, required=True)
    parser.add_argument("--config", type=str, default="configs/sam2.1/sam2.1_hiera_s.yaml")
    parser.add_argument("--device", type=str, default="cuda")
    args = parser.parse_args()

    try:
        from sam2.build_sam import build_sam2
        from sam2.sam2_image_predictor import SAM2ImagePredictor
    except ImportError as exc:
        raise SystemExit(
            "SAM 2 is not installed. Run: pip install git+https://github.com/facebookresearch/sam2.git"
        ) from exc

    sam2_model = build_sam2(args.config, args.checkpoint, device=args.device)
    predictor = SAM2ImagePredictor(sam2_model)

    args.masks_dir.mkdir(parents=True, exist_ok=True)
    image_paths = sorted(
        p for p in args.images_dir.iterdir() if p.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}
    )

    for img_path in tqdm(image_paths, desc="SAM 2 Tongue Masking"):
        bgr = cv2.imread(str(img_path))
        if bgr is None:
            continue
        rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        h, w = rgb.shape[:2]

        predictor.set_image(rgb)
        box, points, labels = build_tongue_prompts(h, w)
        masks, scores, _ = predictor.predict(
            point_coords=points,
            point_labels=labels,
            box=box[None, :],
            multimask_output=True,
        )
        best_idx = int(np.argmax(scores))
        clean_mask = postprocess_binary_mask(masks[best_idx] > 0.0)

        out_mask = args.masks_dir / f"{img_path.stem}.png"
        cv2.imwrite(str(out_mask), clean_mask)
        if args.preview_dir is not None:
            save_qc_preview(rgb, clean_mask, args.preview_dir / f"{img_path.stem}_qc.jpg")

    print(f"Generated {len(image_paths)} tongue masks in {args.masks_dir}")


if __name__ == "__main__":
    main()
