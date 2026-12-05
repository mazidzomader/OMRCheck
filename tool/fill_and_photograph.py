"""Renders sheet.pdf like a printer, fills bubbles like a student, and fakes phone photos.

Usage: python tool/fill_and_photograph.py <dir>      (needs: pip install pymupdf pillow numpy)
Reads <dir>/sheet.pdf and <dir>/expected.json (from tool/sheet_roundtrip.dart make),
writes several <dir>/photo_*.jpg variants for `dart run tool/sheet_roundtrip.dart check <dir>`.
"""
import json
import random
import sys
from pathlib import Path

import numpy as np
import pymupdf
from PIL import Image, ImageDraw, ImageFilter

DPI = 200
PX_PER_MM = DPI / 25.4


def render(pdf_path: Path) -> Image.Image:
    page = pymupdf.open(pdf_path)[0]
    pix = page.get_pixmap(dpi=DPI, colorspace=pymupdf.csGRAY)
    return Image.frombytes("L", (pix.width, pix.height), pix.samples)


def fill(sheet: Image.Image, centres, rnd: random.Random) -> Image.Image:
    sheet = sheet.convert("RGB")
    d = ImageDraw.Draw(sheet)
    for x_mm, y_mm in centres:
        # Pencil-ish: slightly off-centre, imperfect size, dark grey-blue.
        cx = (x_mm + rnd.uniform(-0.3, 0.3)) * PX_PER_MM
        cy = (y_mm + rnd.uniform(-0.3, 0.3)) * PX_PER_MM
        r = 2.2 * rnd.uniform(0.8, 1.05) * PX_PER_MM
        shade = rnd.randint(30, 80)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(shade, shade, shade + 25))
    return sheet


def find_coeffs(src, dst):
    """Coefficients for PIL PERSPECTIVE mapping output (dst) points back to input (src)."""
    m = []
    for (x, y), (u, v) in zip(dst, src):
        m.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        m.append([0, 0, 0, x, y, 1, -v * x, -v * y])
    a = np.array(m, dtype=float)
    b = np.array(src, dtype=float).reshape(8)
    return np.linalg.solve(a, b).tolist()


def photograph(sheet: Image.Image, corners, size, rnd: random.Random, rotate=0, light=0.3, blur=0.8, noise=8):
    w, h = sheet.size
    page = [(0, 0), (w, 0), (w, h), (0, h)]
    coeffs = find_coeffs(page, corners)
    table = Image.new("RGB", size, (92, 80, 70))
    warped = sheet.transform(size, Image.Transform.PERSPECTIVE, coeffs, Image.Resampling.BICUBIC)
    mask = Image.new("L", sheet.size, 255).transform(size, Image.Transform.PERSPECTIVE, coeffs)
    table.paste(warped, (0, 0), mask)
    arr = np.asarray(table).astype(float)
    yy, xx = np.mgrid[0 : size[1], 0 : size[0]]
    gradient = 1 - light * (xx / size[0] * 0.6 + yy / size[1] * 0.4)
    arr = arr * gradient[..., None] * np.array([1.0, 0.97, 0.9])
    arr += np.random.default_rng(rnd.randint(0, 9999)).normal(0, noise, arr.shape)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))
    if rotate:
        img = img.rotate(rotate, expand=True)
    return img


def main():
    out = Path(sys.argv[1])
    expected = json.loads((out / "expected.json").read_text())
    rnd = random.Random(3)
    sheet = fill(render(out / "sheet.pdf"), expected["fill"], rnd)
    sheet.save(out / "flat_filled.png")

    variants = {
        "photo_1_flat.jpg": dict(corners=[(160, 140), (1840, 150), (1880, 2520), (120, 2500)], size=(2000, 2667)),
        "photo_2_tilted.jpg": dict(corners=[(330, 260), (1700, 300), (1880, 2480), (110, 2420)], size=(2000, 2667),
                                   light=0.5),
        "photo_3_upside_down.jpg": dict(corners=[(200, 180), (1800, 170), (1850, 2450), (150, 2470)],
                                        size=(2000, 2667), rotate=180),
        "photo_4_sideways.jpg": dict(corners=[(180, 160), (1780, 140), (1820, 2400), (140, 2420)],
                                     size=(2000, 2667), rotate=90),
        "photo_5_small_dim.jpg": dict(corners=[(620, 760), (1420, 780), (1440, 1900), (600, 1880)],
                                      size=(2000, 2667), light=0.55, noise=14, blur=1.2),
    }
    for name, v in variants.items():
        photograph(sheet, rnd=rnd, **v).convert("RGB").save(out / name, quality=85)
        print("wrote", name)


if __name__ == "__main__":
    main()
