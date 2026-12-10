#!/usr/bin/env python3
"""Generate the 24-7 Reggae launcher icons.

Reproduces the in-app play button: a circle with the page's exact
LinearGradient (topLeft -> bottomRight, #D92B2B -> #F5C518 -> #00873E)
and a black Material play_arrow glyph, on the app's #172B20 background.

Outputs (1024x1024):
  assets/icon/icon-1024.png            full square: legacy icons, iOS, web
  assets/icon/icon-foreground-1024.png circle+play with transparency:
                                       Android adaptive icon foreground

Everything is drawn at 4x and downscaled for antialiasing.
"""

from PIL import Image, ImageDraw

SS = 4096  # supersampled canvas
OUT = 1024  # final size

BG = (0x17, 0x2B, 0x20)  # scaffoldBackgroundColor of the app
STOPS = [
    (0xD9, 0x2B, 0x2B),
    (0xF5, 0xC5, 0x18),
    (0x00, 0x87, 0x3E),
]

CIRCLE_LEGACY = 0.78  # circle diameter as fraction of the canvas
CIRCLE_FOREGROUND = 0.65  # stays inside the adaptive-icon safe zone

# On the page: iconSize 100 inside a circle of 100 + 2*16 padding.
ICON_BOX = 100 / 132
# Material play_arrow vertices on the 24dp grid: (8,5) (8,19) (19,12).
PLAY = [(8, 5), (8, 19), (19, 12)]


def _lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def _color_at(t):
    if t <= 0.5:
        return _lerp(STOPS[0], STOPS[1], t * 2)
    return _lerp(STOPS[1], STOPS[2], (t - 0.5) * 2)


def _diagonal_gradient(size):
    """Linear gradient topLeft -> bottomRight, matching LinearGradient."""
    small = max(size // 4, 2)
    img = Image.new("RGB", (small, small))
    pixels = []
    last = small - 1
    for y in range(small):
        for x in range(small):
            pixels.append(_color_at((x + y) / (2 * last)))
    img.putdata(pixels)
    return img.resize((size, size), Image.LANCZOS)


def _draw(circle_fraction):
    """Return (rgb image, content alpha mask) at supersampled size."""
    diameter = round(SS * circle_fraction)
    diameter -= diameter % 2  # keep the bounding box exactly diameter wide
    half = diameter // 2
    center = SS // 2
    box = (center - half, center - half, center + half - 1, center + half - 1)

    # The page maps LinearGradient to the circle's bounding box, so the
    # circle's top-left edge starts at the pure red stop — span the
    # gradient over the box, not the whole canvas.
    gradient = _diagonal_gradient(diameter)

    circle_mask = Image.new("L", (SS, SS), 0)
    ImageDraw.Draw(circle_mask).ellipse(box, fill=255)

    scale = ICON_BOX * diameter / 24
    triangle = [
        (center + (gx - 12) * scale, center + (gy - 12) * scale)
        for gx, gy in PLAY
    ]
    glyph_mask = Image.new("L", (SS, SS), 0)
    ImageDraw.Draw(glyph_mask).polygon(triangle, fill=255)

    rgb = Image.new("RGB", (SS, SS), BG)
    rgb.paste(
        gradient,
        (box[0], box[1]),
        circle_mask.crop((box[0], box[1], box[0] + diameter, box[1] + diameter)),
    )
    rgb.paste((0, 0, 0), (0, 0), glyph_mask)

    content = Image.new("L", (SS, SS), 0)
    content.paste(circle_mask, (0, 0))
    content.paste(glyph_mask, (0, 0), glyph_mask)
    return rgb, content


def _save(rgb, alpha, path, size=OUT):
    rgba = rgb.convert("RGBA")
    rgba.putalpha(alpha)
    rgba.resize((size, size), Image.LANCZOS).save(path)
    print(f"wrote {path}")


def main():
    rgb, content = _draw(CIRCLE_LEGACY)
    _save(rgb, Image.new("L", (SS, SS), 255), "assets/icon/icon-1024.png")
    _save(rgb, Image.new("L", (SS, SS), 255), "assets/icon/icon-256.png",
          size=256)

    rgb, content = _draw(CIRCLE_FOREGROUND)
    _save(rgb, content, "assets/icon/icon-foreground-1024.png")


if __name__ == "__main__":
    main()
