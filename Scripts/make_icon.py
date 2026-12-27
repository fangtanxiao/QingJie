#!/usr/bin/env python3
"""Generate the 轻截 app icon. Requires Pillow and macOS iconutil."""

from pathlib import Path
import subprocess
import tempfile

from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parent.parent
SIZE = 1024


def rounded_mask(size: int, radius: int) -> Image.Image:
    scale = 4
    mask = Image.new("L", (size * scale, size * scale), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size * scale - 1, size * scale - 1),
        radius=radius * scale,
        fill=255,
    )
    return mask.resize((size, size), Image.Resampling.LANCZOS)


def gradient(size: int) -> Image.Image:
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    start = (56, 132, 255)
    end = (78, 76, 232)
    for y in range(size):
        for x in range(size):
            t = (0.55 * x + 0.45 * y) / (size - 1)
            pixels[x, y] = tuple(
                round(start[channel] + (end[channel] - start[channel]) * t)
                for channel in range(3)
            )
    # A soft highlight in the upper-left gives the tile some depth.
    glow = Image.new("L", (size, size), 0)
    ImageDraw.Draw(glow).ellipse(
        (-size * 0.25, -size * 0.35, size * 0.85, size * 0.7), fill=85
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.11))
    white = Image.new("RGB", (size, size), (255, 255, 255))
    image = Image.composite(white, image, glow.point(lambda v: round(v * 0.42)))
    return image


def main() -> None:
    base = gradient(SIZE).convert("RGBA")
    base.putalpha(rounded_mask(SIZE, 226))

    # White viewfinder corners and a shutter dot.
    overlay = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    white = (255, 255, 255, 255)
    stroke = 66
    inset = 232
    arm = 186
    radius = stroke // 2

    def line(p1, p2):
        draw.line((p1, p2), fill=white, width=stroke)
        for px, py in (p1, p2):
            draw.ellipse((px - radius, py - radius, px + radius, py + radius), fill=white)

    # Top-left
    line((inset, inset + arm), (inset, inset))
    line((inset, inset), (inset + arm, inset))
    # Top-right
    line((SIZE - inset - arm, inset), (SIZE - inset, inset))
    line((SIZE - inset, inset), (SIZE - inset, inset + arm))
    # Bottom-right
    line((SIZE - inset, SIZE - inset - arm), (SIZE - inset, SIZE - inset))
    line((SIZE - inset, SIZE - inset), (SIZE - inset - arm, SIZE - inset))
    # Bottom-left
    line((inset + arm, SIZE - inset), (inset, SIZE - inset))
    line((inset, SIZE - inset), (inset, SIZE - inset - arm))

    # Centre shutter dot with a subtle translucent halo.
    halo = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse(
        (SIZE / 2 - 128, SIZE / 2 - 128, SIZE / 2 + 128, SIZE / 2 + 128),
        fill=(255, 255, 255, 55),
    )
    overlay = Image.alpha_composite(overlay, halo)
    draw = ImageDraw.Draw(overlay)
    draw.ellipse(
        (SIZE / 2 - 76, SIZE / 2 - 76, SIZE / 2 + 76, SIZE / 2 + 76),
        fill=white,
    )

    icon = Image.alpha_composite(base, overlay)
    docs = ROOT / "docs"
    docs.mkdir(exist_ok=True)
    icon.save(docs / "app-icon.png")

    with tempfile.TemporaryDirectory() as temp:
        iconset = Path(temp) / "AppIcon.iconset"
        iconset.mkdir()
        for point in (16, 32, 128, 256, 512):
            for suffix, scale in (("", 1), ("@2x", 2)):
                target = iconset / f"icon_{point}x{point}{suffix}.png"
                icon.resize(
                    (point * scale, point * scale), Image.Resampling.LANCZOS
                ).save(target)
        resources = ROOT / "Resources"
        resources.mkdir(exist_ok=True)
        subprocess.run(
            [
                "iconutil",
                "-c",
                "icns",
                str(iconset),
                "-o",
                str(resources / "AppIcon.icns"),
            ],
            check=True,
        )

    print("Wrote docs/app-icon.png and Resources/AppIcon.icns")


if __name__ == "__main__":
    main()
