#!/usr/bin/env python3
"""Generate NoteNest launcher icons (indigo rounded square + note lines)."""
import os
import subprocess

BASE = os.path.join("android", "app", "src", "main", "res")
DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

BG = "#4F46E5"  # deep indigo


def generate(size: int, out_path: str) -> None:
    radius = round(size * 0.22)
    # note "paper" lines
    bar_h = max(3, round(size * 0.075))
    gap = max(3, round(size * 0.08))
    bar_r = max(1, bar_h // 2)
    left = round(size * 0.27)
    right = round(size * 0.73)
    third_right = left + round((right - left) * 0.62)
    total = 3 * bar_h + 2 * gap
    top = (size - total) // 2
    rows = [
        (top, right),
        (top + bar_h + gap, right),
        (top + 2 * (bar_h + gap), third_right),
    ]

    cmd = [
        "convert",
        "-size", f"{size}x{size}", "xc:none",
        "-fill", BG, "-stroke", "none",
        "-draw", f"roundrectangle 0,0 {size - 1},{size - 1} {radius},{radius}",
        "-fill", "white",
    ]
    for y, x2 in rows:
        cmd += [
            "-draw",
            f"roundrectangle {left},{y} {x2},{y + bar_h} {bar_r},{bar_r}",
        ]
    cmd.append(out_path)
    subprocess.run(cmd, check=True)


def main() -> None:
    for density, size in DENSITIES.items():
        directory = os.path.join(BASE, f"mipmap-{density}")
        os.makedirs(directory, exist_ok=True)
        out = os.path.join(directory, "ic_launcher.png")
        generate(size, out)
        print(f"wrote {out} ({size}x{size})")


if __name__ == "__main__":
    main()
