#!/usr/bin/env python3
"""Perceptual visual regression checks for the NUS-3D Godot review captures."""

from __future__ import annotations

import argparse
import base64
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops


def load_sample(path: Path, sample_size: tuple[int, int], expected_size: tuple[int, int]) -> Image.Image:
    with Image.open(path) as source:
        if source.size != expected_size:
            raise ValueError(f"{path}: expected {expected_size[0]}x{expected_size[1]}, got {source.width}x{source.height}")
        return source.convert("RGB").resize(sample_size, Image.Resampling.LANCZOS)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--image-dir", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--diff-dir", type=Path, default=Path("build/visual-regression-diffs"))
    parser.add_argument(
        "--refresh-baseline",
        action="store_true",
        help="Replace stored visual fingerprints with the current captures after an intentional visual update.",
    )
    args = parser.parse_args()

    data = json.loads(args.baseline.read_text(encoding="utf-8"))
    sample_size = tuple(data["sample_size"])
    thresholds = data["thresholds"]
    expected_images = data["images"]

    if args.refresh_baseline:
        for filename, metadata in expected_images.items():
            image_path = args.image_dir / filename
            with Image.open(image_path) as source:
                metadata["width"], metadata["height"] = source.size
                thumb = source.convert("RGB").resize(sample_size, Image.Resampling.LANCZOS)
                metadata["rgb_base64"] = base64.b64encode(thumb.tobytes()).decode("ascii")
        args.baseline.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Updated {len(expected_images)} visual baselines in {args.baseline}")
        return 0

    args.diff_dir.mkdir(parents=True, exist_ok=True)
    report = {
        "schema_version": 1,
        "baseline": str(args.baseline),
        "sample_size": list(sample_size),
        "thresholds": thresholds,
        "checks": [],
        "passed": True,
    }

    for filename, metadata in expected_images.items():
        image_path = args.image_dir / filename
        try:
            expected_size = (int(metadata["width"]), int(metadata["height"]))
            current = load_sample(image_path, sample_size, expected_size)
            raw = base64.b64decode(metadata["rgb_base64"], validate=True)
            expected_bytes = sample_size[0] * sample_size[1] * 3
            if len(raw) != expected_bytes:
                raise ValueError(f"{filename}: baseline fingerprint has {len(raw)} bytes; expected {expected_bytes}")
            baseline = Image.frombytes("RGB", sample_size, raw)
            diff = ImageChops.difference(current, baseline)
            pixels = list(diff.getdata())
            mean_absolute_error = sum(sum(pixel) for pixel in pixels) / (len(pixels) * 3 * 255)
            delta = int(thresholds["changed_pixel_channel_delta"])
            changed_pixel_ratio = sum(1 for pixel in pixels if max(pixel) >= delta) / len(pixels)
            passed = (
                mean_absolute_error <= float(thresholds["max_mean_absolute_error"])
                and changed_pixel_ratio <= float(thresholds["max_changed_pixel_ratio"])
            )

            preview = diff.point(lambda value: min(255, value * 4))
            preview = preview.resize((sample_size[0] * 10, sample_size[1] * 10), Image.Resampling.NEAREST)
            preview.save(args.diff_dir / f"{Path(filename).stem}_diff.png")

            check = {
                "image": filename,
                "source_run": metadata.get("source_run"),
                "mean_absolute_error": round(mean_absolute_error, 5),
                "changed_pixel_ratio": round(changed_pixel_ratio, 5),
                "max_mean_absolute_error": thresholds["max_mean_absolute_error"],
                "max_changed_pixel_ratio": thresholds["max_changed_pixel_ratio"],
                "passed": passed,
            }
        except Exception as exc:  # Keep all missing/invalid captures visible in one report.
            check = {"image": filename, "passed": False, "error": str(exc)}

        report["checks"].append(check)
        if not check["passed"]:
            report["passed"] = False
        status = "PASS" if check["passed"] else "FAIL"
        print(f"{status}: {filename} — MAE={check.get('mean_absolute_error', 'n/a')}, changed={check.get('changed_pixel_ratio', 'n/a')}")

    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Visual regression report: {args.report}")
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
