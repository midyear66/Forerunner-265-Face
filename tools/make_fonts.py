#!/usr/bin/env python3
"""Generate the watch face's BMFont (.fnt + .png) bitmap fonts from Roboto.

Roboto (Apache 2.0) ships with the Connect IQ SDK under
~/Library/Application Support/Garmin/ConnectIQ/Fonts.

Each font's line box starts at the top of its tallest glyph, so drawText's y
coordinate is the top of the ink. That keeps layout math in the view simple.

Usage: python3 tools/make_fonts.py
"""
import os
from PIL import Image, ImageDraw, ImageFont

FONT_DIR = os.path.expanduser("~/Library/Application Support/Garmin/ConnectIQ/Fonts")
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "resources", "fonts")

ASCII = "".join(chr(c) for c in range(32, 127))

# name: (ttf, pixel size, characters, tracking px, proportional "1")
FONTS = {
    "time": ("Roboto-Black.ttf", 112, "0123456789:", -5, True),
    "medium": ("Roboto-Medium.ttf", 33, ASCII + "—", 0, False),
    "temp": ("Roboto-Regular.ttf", 46, "0123456789-—", -1, False),
    "small": ("Roboto-Regular.ttf", 20, ASCII + "°—", 0, False),
    "badge": ("Roboto-Black.ttf", 16, "0123456789+", 0, False),
}


def render(name, ttf, size, chars, tracking, narrow_one):
    font = ImageFont.truetype(os.path.join(FONT_DIR, ttf), size)
    pad = size
    glyphs = []
    for ch in chars:
        canvas = Image.new("L", (size * 3, size * 3), 0)
        ImageDraw.Draw(canvas).text((pad, pad * 2), ch, font=font, fill=255, anchor="ls")
        box = canvas.getbbox()
        advance = round(font.getlength(ch)) + tracking
        if box is None:  # space
            glyphs.append((ch, None, 0, 0, advance))
            continue
        ink = canvas.crop(box)
        xoff = box[0] - pad
        if narrow_one and ch == "1":
            xoff = 2
            advance = ink.width + 6 + tracking
        glyphs.append((ch, ink, xoff, box[1] - pad * 2, advance))

    top = min(g[3] for g in glyphs if g[1] is not None)
    bottom = max(g[3] + g[1].height for g in glyphs if g[1] is not None)
    line_height = bottom - top
    base = -top

    # Simple row packing.
    sheet_w = 512
    x = y = row_h = 0
    placed = []
    for ch, ink, xoff, yoff, adv in glyphs:
        w, h = (ink.width, ink.height) if ink else (0, 0)
        if x + w + 1 > sheet_w:
            x, y, row_h = 0, y + row_h + 1, 0
        placed.append((ch, ink, x, y, w, h, xoff, yoff - top, adv))
        x += w + 1
        row_h = max(row_h, h)
    sheet_h = 1
    while sheet_h < y + row_h + 1:
        sheet_h *= 2

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (255, 255, 255, 0))
    for ch, ink, px, py, w, h, *_ in placed:
        if ink:
            white = Image.new("RGBA", ink.size, (255, 255, 255, 255))
            white.putalpha(ink)
            sheet.paste(white, (px, py))
    png = f"{name}.png"
    sheet.save(os.path.join(OUT_DIR, png))

    lines = [
        f'info face="{name}" size={size} bold=0 italic=0 charset="" unicode=1 '
        f"stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0",
        f"common lineHeight={line_height} base={base} scaleW={sheet_w} scaleH={sheet_h} "
        f"pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{png}"',
        f"chars count={len(placed)}",
    ]
    for ch, ink, px, py, w, h, xoff, yoff, adv in placed:
        lines.append(
            f"char id={ord(ch)} x={px} y={py} width={w} height={h} "
            f"xoffset={xoff} yoffset={yoff} xadvance={adv} page=0 chnl=15"
        )
    with open(os.path.join(OUT_DIR, f"{name}.fnt"), "w") as out:
        out.write("\n".join(lines) + "\n")
    print(f"{name}: lineHeight={line_height} base={base} sheet={sheet_w}x{sheet_h}")


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, spec in FONTS.items():
        render(name, *spec)
