"""Trains the mark classifier (FEATURES.md §4) and writes assets/models/mark_classifier.tflite.

Usage: python tool/train_mark_model.py [samples per class]     (needs: tensorflow pillow numpy)

There are no photos of students' sheets behind this model: every training bubble is drawn here, as a
printed circle with a pen or pencil mark, then blurred, lit, photographed and compressed. The crop
matches lib/core/omr/mark_model.dart: 24 x 24 pixels at 4 px/mm, centred on the bubble, divided by the
brightness of the paper around it.
"""
import io
import math
import random
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

CLASSES = ["empty", "filled", "erased"]
SIZE = 24  # px, at 4 px/mm
R = 2.2  # bubble radius, mm
HI = 16  # drawing resolution, px/mm
FIELD = 9.0  # mm drawn around the bubble

# Many printed sheets have the option's letter, or the digit, inside the bubble.
FONTS = Path(__file__).parent.parent / "assets" / "fonts"
LETTERS = {"IBMPlexSans-Regular.ttf": "ABCDE0123456789", "NotoSerifBengali-SemiBold.ttf": "কখগঘঙ০১২৩৪৫৬৭৮৯"}


def stroke(d, pts, width, shade):
    d.line([(x * HI, y * HI) for x, y in pts], fill=shade, width=max(1, round(width * HI)), joint="curve")


def draw_fill(rnd, layer, shade, coverage):
    """A filled bubble: a solid blob, a zig-zag or a spiral, never perfectly centred."""
    d = ImageDraw.Draw(layer)
    c = FIELD / 2
    cx, cy = c + rnd.gauss(0, 0.25), c + rnd.gauss(0, 0.25)
    r = R * coverage
    style = rnd.random()
    if style < 0.35:
        rx, ry = r * rnd.uniform(0.9, 1.08), r * rnd.uniform(0.9, 1.08)
        d.ellipse([(cx - rx) * HI, (cy - ry) * HI, (cx + rx) * HI, (cy + ry) * HI], fill=shade)
    elif style < 0.75:
        a, w, pts, t = rnd.uniform(0, math.pi), rnd.uniform(0.3, 0.75), [], -r
        side = 1
        while t <= r:
            half = math.sqrt(max(0, r * r - t * t)) * rnd.uniform(0.85, 1.1) * side
            pts.append((cx + t * math.cos(a) - half * math.sin(a), cy + t * math.sin(a) + half * math.cos(a)))
            side, t = -side, t + w * rnd.uniform(0.45, 0.95)
        if len(pts) > 1:
            stroke(d, pts, w, shade)
    else:
        w, turns = rnd.uniform(0.35, 0.8), rnd.uniform(2.5, 4.5)
        pts = []
        for i in range(60):
            t = i / 59
            rr = r * t * rnd.uniform(0.94, 1.04)
            pts.append((cx + rr * math.cos(t * turns * 2 * math.pi), cy + rr * math.sin(t * turns * 2 * math.pi)))
        stroke(d, pts, w, shade)


def draw_symbol(rnd, layer, shade):
    """A tick or a cross: not what the sheet asks for, but the student did choose this bubble."""
    d, c, w = ImageDraw.Draw(layer), FIELD / 2, rnd.uniform(0.3, 0.7)
    j = lambda s=0.35: rnd.gauss(0, s)
    k = R * rnd.uniform(0.7, 1.2)
    if rnd.random() < 0.5:
        stroke(d, [(c - k + j(), c - k + j()), (c + k + j(), c + k + j())], w, shade)
        stroke(d, [(c + k + j(), c - k + j()), (c - k + j(), c + k + j())], w, shade)
    else:
        stroke(d, [(c - k + j(), c + j()), (c - k * 0.2 + j(), c + k * 0.8 + j()), (c + k * 1.2 + j(), c - k + j())], w, shade)


def bubble(kind, rnd):
    n = round(FIELD * HI)
    paper = 255
    page = Image.new("L", (n, n), paper)
    c = FIELD / 2
    outline_shade, outline_w = rnd.randint(30, 190), rnd.uniform(0.15, 0.4)

    ink = Image.new("L", (n, n), 255)
    if kind == "filled":
        if rnd.random() < 0.12:
            draw_symbol(rnd, ink, rnd.randint(15, 110))
        else:
            light = rnd.random() < 0.25
            draw_fill(rnd, ink, rnd.randint(120, 175) if light else rnd.randint(10, 120), rnd.uniform(0.72, 1.08))
        if rnd.random() < 0.6:  # pencil grain
            ink = ink.filter(ImageFilter.GaussianBlur(rnd.uniform(0.02, 0.12) * HI))
    elif kind == "erased":
        draw_fill(rnd, ink, rnd.randint(30, 130), rnd.uniform(0.7, 1.05))
        ink = ink.filter(ImageFilter.GaussianBlur(rnd.uniform(0.12, 0.5) * HI))
        keep = rnd.uniform(0.06, 0.26)  # how much graphite the rubber left
        a = np.asarray(ink, float)
        yy, xx = np.mgrid[0:n, 0:n] / HI - c
        t = rnd.uniform(0, math.pi)
        streaks = 1 + rnd.uniform(0, 0.6) * np.sin((xx * math.cos(t) + yy * math.sin(t)) * rnd.uniform(1.5, 5) + rnd.uniform(0, 6))
        a = 255 - (255 - a) * keep * streaks
        if rnd.random() < 0.6:  # smudge past the circle
            s = rnd.uniform(1.5, 3.2)
            a -= rnd.uniform(4, 22) * np.exp(-((xx - rnd.gauss(0, 0.8)) ** 2 + (yy - rnd.gauss(0, 0.8)) ** 2) / (2 * s * s))
        ink = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    elif rnd.random() < 0.25:  # empty, with a stray dot or line
        d = ImageDraw.Draw(ink)
        if rnd.random() < 0.5:
            x, y, s = c + rnd.uniform(-3, 3), c + rnd.uniform(-3, 3), rnd.uniform(0.1, 0.35)
            d.ellipse([(x - s) * HI, (y - s) * HI, (x + s) * HI, (y + s) * HI], fill=rnd.randint(20, 140))
        else:  # the end of a neighbour's mark
            side = rnd.choice((-1, 1))
            x = c + side * rnd.uniform(2.6, 3.6)
            stroke(d, [(x, c + rnd.uniform(-2, 2)), (x + side * 2, c + rnd.uniform(-2, 2))], rnd.uniform(0.3, 0.7), rnd.randint(20, 120))

    d = ImageDraw.Draw(page)
    r = R + outline_w / 2
    d.ellipse([(c - r) * HI, (c - r) * HI, (c + r) * HI, (c + r) * HI], outline=outline_shade, width=max(1, round(outline_w * HI)))
    if rnd.random() < 0.45:
        name = rnd.choice(list(LETTERS))
        font = ImageFont.truetype(str(FONTS / name), round(rnd.uniform(2.0, 3.4) * HI))
        d.text((c * HI, c * HI), rnd.choice(LETTERS[name]), font=font, fill=outline_shade, anchor="mm")
    a = np.asarray(page, float)
    if kind == "erased" and rnd.random() < 0.5:  # the rubber also lifts some of the print
        a = 255 - (255 - a) * rnd.uniform(0.5, 1)
    a = np.minimum(a, np.asarray(ink, float))

    # Printer, light, camera.
    yy, xx = np.mgrid[0:n, 0:n] / n - 0.5
    t = rnd.uniform(0, 2 * math.pi)
    white = rnd.uniform(110, 250)
    a = (a / 255) ** rnd.uniform(0.75, 1.35) * white * (1 + rnd.uniform(0, 0.18) * (xx * math.cos(t) + yy * math.sin(t)))
    a += rnd.uniform(0, 22) * (1 - a / 255)  # haze lifts the blacks
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rnd.uniform(0.03, 0.3) * HI))
    im = im.rotate(rnd.uniform(-5, 5), Image.Resampling.BICUBIC, fillcolor=round(white))
    res = rnd.uniform(3.2, 9)  # photo px/mm
    m = round(FIELD * res)
    im = im.resize((m, m), Image.Resampling.BOX if res < 8 else Image.Resampling.BILINEAR)
    a = np.asarray(im, float) + np.random.default_rng(rnd.randrange(1 << 30)).normal(0, rnd.uniform(0.5, 9), (m, m))
    buf = io.BytesIO()
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(buf, "JPEG", quality=rnd.randint(55, 95))
    im = Image.open(buf)

    # Flattening: 4 px/mm, slightly off.
    k = m / FIELD / 4 * rnd.uniform(0.95, 1.05)
    ox, oy = m / 2 + rnd.gauss(0, 0.13) * m / FIELD, m / 2 + rnd.gauss(0, 0.13) * m / FIELD
    im = im.transform((SIZE, SIZE), Image.Transform.AFFINE, (k, 0, ox - k * SIZE / 2, 0, k, oy - k * SIZE / 2), Image.Resampling.BILINEAR)
    a = np.asarray(im, np.float32)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE] + 0.5 - SIZE / 2
    dist = np.hypot(xx, yy) / 4
    ring = np.sort(a[(dist >= R * 1.15) & (dist <= R * 1.45)])
    return np.clip(a / max(1.0, ring[len(ring) // 2]), 0, 1.25)


def chunk(args):
    seed, count = args
    rnd = random.Random(seed)
    x, y = [], []
    for i in range(count):
        k = i % 3
        x.append(bubble(CLASSES[k], rnd))
        y.append(k)
    return np.stack(x).astype(np.float32), np.array(y)


def make(count, seed):
    parts = 32
    with ProcessPoolExecutor() as pool:
        out = list(pool.map(chunk, [(seed * 1000 + i, count // parts) for i in range(parts)]))
    return np.concatenate([o[0] for o in out])[..., None], np.concatenate([o[1] for o in out])


def main():
    per_class = int(sys.argv[1]) if len(sys.argv) > 1 else 40000
    import tensorflow as tf

    tf.keras.utils.set_random_seed(7)
    x, y = make(per_class * 3, 1)
    vx, vy = make(12000, 2)
    layers = tf.keras.layers
    model = tf.keras.Sequential([
        layers.Input((SIZE, SIZE, 1)),
        layers.Conv2D(8, 3, padding="same", activation="relu"),
        layers.MaxPool2D(),
        layers.Conv2D(16, 3, padding="same", activation="relu"),
        layers.MaxPool2D(),
        layers.Conv2D(24, 3, padding="same", activation="relu"),
        layers.Flatten(),
        layers.Dropout(0.3),
        layers.Dense(24, activation="relu"),
        layers.Dense(3, activation="softmax"),
    ])
    model.compile(tf.keras.optimizers.Adam(tf.keras.optimizers.schedules.CosineDecay(2e-3, 18 * len(x) // 256)),
                  tf.keras.losses.SparseCategoricalCrossentropy(), metrics=["accuracy"])
    model.fit(x, y, batch_size=256, epochs=18, verbose=2, validation_data=(vx, vy))

    p = model.predict(vx, verbose=0)
    print("confusion (rows: true", CLASSES, ")")
    print(tf.math.confusion_matrix(vy, p.argmax(1)).numpy())
    sure = p.max(1) >= 0.8
    print(f"sure (>= 0.8): {sure.mean():.3f}, wrong when sure: {(p.argmax(1) != vy)[sure].mean():.4f}")

    data = tf.lite.TFLiteConverter.from_keras_model(model).convert()
    out = Path(__file__).parent.parent / "assets" / "models" / "mark_classifier.tflite"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(data)
    print("wrote", out, len(data) // 1024, "KB")


if __name__ == "__main__":
    main()
