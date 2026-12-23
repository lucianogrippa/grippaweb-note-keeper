#!/usr/bin/env python3
"""Draws the application icon and writes it for every platform.

Requires Pillow. Usage: python3 tool/build_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
CANVAS = 2048  # Drawn big, then reduced: this makes the edges smooth
SMALL_SIZE = 32  # Up to this size the details are left out

INDIGO = (67, 85, 185, 255)  # Seed color of lib/app/theme/app_theme.dart
LILAC = (186, 195, 255, 255)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)

ANDROID_DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def draw_note(scale: float, detailed: bool, monochrome: bool = False) -> Image.Image:
    """A sheet with a padlock on a transparent canvas, in a 100x100 space."""
    image = Image.new("RGBA", (CANVAS, CANVAS), CLEAR)
    draw = ImageDraw.Draw(image)
    lock_color = CLEAR if monochrome else INDIGO

    def at(*values: float) -> list[float]:
        return [((value - 50) * scale + 50) * CANVAS / 100 for value in values]

    def length(value: float) -> int:
        return round(value * scale * CANVAS / 100)

    # Sheet with the top right corner cut
    draw.rounded_rectangle(at(26, 18, 74, 82), length(6), fill=WHITE)
    draw.polygon(at(58, 18, 58, 10, 82, 10, 82, 34, 74, 34), fill=CLEAR)
    if monochrome:
        # With a single color, a gap separates the fold from the sheet
        draw.polygon(at(58, 18, 74, 34, 58, 34), fill=CLEAR)
        draw.polygon(at(61, 21, 71, 31, 61, 31), fill=WHITE)
    else:
        draw.polygon(at(58, 18, 74, 34, 58, 34), fill=LILAC)
    if detailed:
        draw.rounded_rectangle(at(34, 28, 50, 32), length(2), fill=LILAC)

    # Padlock: shackle, body and keyhole
    draw.arc(at(40.5, 39, 59.5, 58), 180, 360, fill=lock_color, width=length(4.5))
    draw.rectangle(at(40.5, 48, 45, 54), fill=lock_color)
    draw.rectangle(at(55, 48, 59.5, 54), fill=lock_color)
    draw.rounded_rectangle(at(36, 53, 64, 73), length(4), fill=lock_color)
    if detailed:
        draw.ellipse(at(47, 58.5, 53, 64.5), fill=WHITE)
        draw.rounded_rectangle(at(48.6, 62, 51.4, 69), length(1.4), fill=WHITE)
    return image


def draw_icon(size: int, margin: float = 0, radius: float = 22) -> Image.Image:
    """The note on an indigo tile. Margin and radius are percentages."""
    detailed = size > SMALL_SIZE
    tile = Image.new("RGBA", (CANVAS, CANVAS), CLEAR)
    edge = margin * CANVAS / 100
    ImageDraw.Draw(tile).rounded_rectangle(
        [edge, edge, CANVAS - 1 - edge, CANVAS - 1 - edge],
        radius * CANVAS / 100,
        fill=INDIGO,
    )
    scale = (1 if detailed else 1.15) * (100 - 2 * margin) / 100
    tile.alpha_composite(draw_note(scale, detailed))
    return resize(tile, size)


def resize(image: Image.Image, size: int) -> Image.Image:
    # Premultiplied alpha avoids dark edges around the transparent areas
    return (
        image.convert("RGBa").resize((size, size), Image.LANCZOS).convert("RGBA")
    )


def save(image: Image.Image, path: str) -> None:
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target, optimize=True)


def build_android() -> None:
    resources = "android/app/src/main/res"
    # The launcher shows only the central 66% of an adaptive layer
    foreground = draw_note(0.62, detailed=True)
    monochrome = draw_note(0.62, detailed=False, monochrome=True)
    for density, factor in ANDROID_DENSITIES.items():
        save(draw_icon(round(48 * factor), 4), f"{resources}/mipmap-{density}/ic_launcher.png")
        layer = round(108 * factor)
        folder = f"{resources}/drawable-{density}"
        save(resize(foreground, layer), f"{folder}/ic_launcher_foreground.png")
        save(resize(monochrome, layer), f"{folder}/ic_launcher_monochrome.png")


def build_desktop() -> None:
    sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
    icons = [draw_icon(size) for size in sizes]
    icons[-1].save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(size, size) for size in sizes],
        append_images=icons[:-1],
    )
    for size in [16, 32, 64, 128, 256, 512, 1024]:
        # macOS icons leave an empty border around the tile
        margin = 9.8 if size > SMALL_SIZE else 3
        save(
            draw_icon(size, margin, 18),
            f"macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{size}.png",
        )
    save(draw_icon(256), "linux/runner/resources/app_icon.png")


def build_web() -> None:
    save(draw_icon(64), "site/favicon.png")
    save(draw_icon(16), "web/favicon.png")
    for size in [192, 512]:
        save(draw_icon(size), f"web/icons/Icon-{size}.png")
        save(draw_icon(size, radius=0), f"web/icons/Icon-maskable-{size}.png")


if __name__ == "__main__":
    build_android()
    build_desktop()
    build_web()
    print("Icons written for every platform")
