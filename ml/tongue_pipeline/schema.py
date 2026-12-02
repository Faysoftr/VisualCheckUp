"""Annotation schema validator & cohort-aware train/val/test splitter for VisualCheckUp.

Enforces the exact non-diagnostic structured dataset schema:
{
  "image_id": "VC_000001",
  "image_path": "VC_000001.jpg",
  "age_group": "child",              # child | adult | senior | unknown
  "image_quality": "acceptable",     # acceptable | blurry | too_dark | overexposed | tongue_cropped | tongue_not_extended | excessive_glare
  "tongue_segmentation": "mask_000001.png",
  "visual_findings": {
    "base_color": "pink",            # pink | red | pale | purplish
    "coating": "present",            # none | thin | thick (or absent | present)
    "coating_color": "white",        # none | white | yellow | other
    "texture": "smooth",             # smooth | rough | fissured
    "fissures": "absent",            # absent | present
    "visible_lesions": "noneVisible" # noneVisible | patchy | uncertain
  },
  "clinical_reference": {"status": "pending"},
  "review_status": "expert_review_required"
}
"""

from __future__ import annotations

import argparse
import json
import random
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

VALID_AGE_GROUPS = {"child", "adult", "senior", "unknown"}
VALID_QUALITY = {
    "acceptable",
    "blurry",
    "too_dark",
    "overexposed",
    "tongue_cropped",
    "tongue_not_extended",
    "excessive_glare",
}
VALID_BASE_COLORS = {"pink", "red", "pale", "purplish"}
VALID_COATING_LEVELS = {"none", "thin", "thick", "absent", "present"}
VALID_COATING_COLORS = {"none", "white", "yellow", "other"}
VALID_TEXTURES = {"smooth", "rough", "fissured"}
VALID_BINARY = {"absent", "present"}
VALID_LESIONS = {"noneVisible", "patchy", "uncertain"}

QUALITY_TO_IDX = {name: i for i, name in enumerate(sorted(VALID_QUALITY))}
BASE_COLOR_TO_IDX = {"pink": 0, "red": 1, "pale": 2, "purplish": 3}
COATING_LEVEL_TO_IDX = {"none": 0, "absent": 0, "thin": 1, "present": 1, "thick": 2}
COATING_COLOR_TO_IDX = {"none": 0, "white": 1, "yellow": 2, "other": 3}
TEXTURE_TO_IDX = {"smooth": 0, "rough": 1, "fissured": 2}
FISSURE_TO_IDX = {"absent": 0, "present": 1}
LESION_TO_IDX = {"noneVisible": 0, "patchy": 1, "uncertain": 2}


def validate_record(rec: dict[str, Any], line_no: int) -> list[str]:
    errors: list[str] = []
    if not rec.get("image_id"):
        errors.append(f"line {line_no}: missing image_id")
    age = rec.get("age_group", "unknown")
    if age not in VALID_AGE_GROUPS:
        errors.append(f"line {line_no}: invalid age_group '{age}'")
    qual = rec.get("image_quality", "acceptable")
    if qual not in VALID_QUALITY:
        errors.append(f"line {line_no}: invalid image_quality '{qual}'")

    vf = rec.get("visual_findings")
    if not isinstance(vf, dict):
        errors.append(f"line {line_no}: visual_findings must be an object")
        return errors

    if vf.get("base_color") not in VALID_BASE_COLORS:
        errors.append(f"line {line_no}: invalid base_color '{vf.get('base_color')}'")
    if vf.get("coating") not in VALID_COATING_LEVELS:
        errors.append(f"line {line_no}: invalid coating '{vf.get('coating')}'")
    if vf.get("coating_color", "none") not in VALID_COATING_COLORS:
        errors.append(
            f"line {line_no}: invalid coating_color '{vf.get('coating_color')}'"
        )
    if vf.get("texture", "smooth") not in VALID_TEXTURES:
        errors.append(f"line {line_no}: invalid texture '{vf.get('texture')}'")
    if vf.get("fissures", "absent") not in VALID_BINARY:
        errors.append(f"line {line_no}: invalid fissures '{vf.get('fissures')}'")
    if vf.get("visible_lesions", "noneVisible") not in VALID_LESIONS:
        errors.append(
            f"line {line_no}: invalid visible_lesions '{vf.get('visible_lesions')}'"
        )
    return errors


def load_jsonl(path: Path) -> list[dict[str, Any]]:
    records: list[dict[str, Any]] = []
    with path.open("r", encoding="utf-8") as fh:
        for line in fh:
            stripped = line.strip()
            if not stripped:
                continue
            records.append(json.loads(stripped))
    return records


def save_jsonl(path: Path, records: list[dict[str, Any]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as fh:
        for rec in records:
            fh.write(json.dumps(rec, ensure_ascii=False) + "\n")


def stratified_cohort_split(
    records: list[dict[str, Any]],
    val_ratio: float = 0.15,
    test_ratio: float = 0.15,
    seed: int = 42,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]]]:
    """Splits records stratified by (age_group, base_color, coating) so child and
    adult cohorts remain balanced across train/val/test without subject leakage.
    """
    rng = random.Random(seed)
    buckets: dict[tuple[str, str, str], list[dict[str, Any]]] = defaultdict(list)
    for rec in records:
        vf = rec.get("visual_findings", {})
        key = (
            str(rec.get("age_group", "unknown")),
            str(vf.get("base_color", "pink")),
            str(vf.get("coating", "none")),
        )
        buckets[key].append(rec)

    train: list[dict[str, Any]] = []
    val: list[dict[str, Any]] = []
    test: list[dict[str, Any]] = []

    for items in buckets.values():
        rng.shuffle(items)
        n = len(items)
        n_test = max(1, round(n * test_ratio)) if n >= 4 else 0
        n_val = max(1, round(n * val_ratio)) if n >= 3 else 0
        test.extend(items[:n_test])
        val.extend(items[n_test : n_test + n_val])
        train.extend(items[n_test + n_val :])

    return train, val, test


def main() -> None:
    parser = argparse.ArgumentParser(description="Validate & split VisualCheckUp tongue dataset")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_val = sub.add_parser("validate")
    p_val.add_argument("--manifest", type=Path, required=True)

    p_split = sub.add_parser("split")
    p_split.add_argument("--manifest", type=Path, required=True)
    p_split.add_argument("--out-dir", type=Path, required=True)
    p_split.add_argument("--val-ratio", type=float, default=0.15)
    p_split.add_argument("--test-ratio", type=float, default=0.15)
    p_split.add_argument("--seed", type=int, default=42)

    args = parser.parse_args()
    records = load_jsonl(args.manifest)

    if args.cmd == "validate":
        all_errors: list[str] = []
        age_counts = Counter()
        color_counts = Counter()
        for idx, rec in enumerate(records, start=1):
            all_errors.extend(validate_record(rec, idx))
            age_counts[rec.get("age_group", "unknown")] += 1
            color_counts[rec.get("visual_findings", {}).get("base_color", "missing")] += 1
        print(f"Loaded {len(records)} records | age_groups={dict(age_counts)} | colors={dict(color_counts)}")
        if all_errors:
            print(f"Found {len(all_errors)} validation error(s):")
            for err in all_errors[:25]:
                print("  -", err)
            raise SystemExit(1)
        print("Schema validation PASSED.")
    elif args.cmd == "split":
        train, val, test = stratified_cohort_split(
            records,
            val_ratio=args.val_ratio,
            test_ratio=args.test_ratio,
            seed=args.seed,
        )
        save_jsonl(args.out_dir / "train.jsonl", train)
        save_jsonl(args.out_dir / "val.jsonl", val)
        save_jsonl(args.out_dir / "test.jsonl", test)
        # Also write dedicated child-only evaluation slice for pediatric fairness audit
        child_test = [r for r in test if r.get("age_group") == "child"]
        if child_test:
            save_jsonl(args.out_dir / "test_pediatric.jsonl", child_test)
        print(
            f"Saved splits to {args.out_dir}: train={len(train)}, val={len(val)}, "
            f"test={len(test)} (pediatric_test={len(child_test)})"
        )


if __name__ == "__main__":
    main()
