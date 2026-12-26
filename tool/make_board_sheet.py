"""Draws an answer sheet the app did not print, in the style of Bangladeshi board sheets, and fakes
phone photos of it. Test material for the template builder (test/fixtures/board/).

Usage: python tool/make_board_sheet.py        (needs: pip install pymupdf pillow numpy)

Pink print, letters inside the bubbles, its own spacing, no corner squares. It copies no real board's form.
"""
import json
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from fill_and_photograph import PX_PER_MM as P
from fill_and_photograph import photograph

ROOT = Path(__file__).parent.parent
FONTS = ROOT / "assets" / "fonts"
PINK, PALE, BLACK = (205, 70, 120), (250, 226, 234), (40, 40, 40)
R = 1.9
OPTIONS, DIGITS = "কখগঘ", "০১২৩৪৫৬৭৮৯"
QUESTION_BLOCKS = [(30.0, 128.0), (89.0, 128.0), (148.0, 128.0)]  # first bubble; 20 questions each
STEP = (8.4, 7.1)
ROLL = (28.0, 58.0, 7.0, 5.9)  # first bubble, digit step, value step; 6 digits
SET = (120.0, 64.0, 9.5)


def font(name, mm):
    return ImageFont.truetype(str(FONTS / name), round(mm * P))


def bangla(size):
    return font("NotoSansBengali-Regular.ttf", size)


class Sheet:
    def __init__(self):
        self.im = Image.new("RGB", (round(210 * P), round(297 * P)), "white")
        self.d = ImageDraw.Draw(self.im)

    def text(self, x, y, s, size, fill=PINK, anchor="lm", bold=False):
        f = font("NotoSansBengali-SemiBold.ttf", size) if bold else bangla(size)
        self.d.text((x * P, y * P), s, font=f, fill=fill, anchor=anchor)

    def box(self, x0, y0, x1, y1, fill=None, width=0.3):
        self.d.rectangle([x0 * P, y0 * P, x1 * P, y1 * P], outline=PINK, fill=fill, width=round(width * P))

    def bubble(self, x, y, letter):
        self.d.ellipse([(x - R) * P, (y - R) * P, (x + R) * P, (y + R) * P], outline=PINK, width=round(0.25 * P), fill="white")
        self.text(x, y, letter, 2.6, anchor="mm")

    def fill(self, x, y, rnd):
        cx, cy, r = x + rnd.gauss(0, 0.15), y + rnd.gauss(0, 0.15), R * rnd.uniform(0.85, 1.08)
        s = rnd.randint(25, 80)
        self.d.ellipse([(cx - r) * P, (cy - r) * P, (cx + r) * P, (cy + r) * P], fill=(s, s, s + 20))


def question_bubble(q, o):
    x, y = QUESTION_BLOCKS[q // 20]
    return x + o * STEP[0], y + (q % 20) * STEP[1]


def roll_bubble(d, v):
    return ROLL[0] + d * ROLL[2], ROLL[1] + v * ROLL[3]


def blank():
    s = Sheet()
    s.text(105, 14, "বহুনির্বাচনি উত্তরপত্র", 7, anchor="mm", bold=True)
    s.text(105, 22, "নমুনা পরীক্ষা, সময় ৩০ মিনিট", 4, anchor="mm")
    s.box(14, 30, 196, 40)
    s.text(18, 35, "শিক্ষার্থীর নাম", 3.6)
    s.box(22, 44, 70, 116)
    s.d.rectangle([22 * P, 44 * P, 70 * P, 50 * P], fill=PALE)
    s.text(46, 47, "রোল নম্বর", 3.6, anchor="mm", bold=True)
    for d in range(6):
        for v in range(10):
            s.bubble(*roll_bubble(d, v), DIGITS[v])
    s.box(108, 50, 160, 70)
    s.text(112, 56, "সেট কোড", 3.6, bold=True)
    for i in range(4):
        s.bubble(SET[0] + i * SET[2], SET[1], OPTIONS[i])
    s.box(108, 76, 196, 116, fill=PALE)
    for i, line in enumerate(["কালো কালির বল পয়েন্ট কলম ব্যবহার করতে হবে।", "একটি প্রশ্নের জন্য একটি বৃত্ত ভরাট করতে হবে।",
                              "বৃত্ত সম্পূর্ণ ভরাট করতে হবে।", "উত্তরপত্র ভাঁজ করা যাবে না।"]):
        s.text(112, 84 + i * 8, line, 3.4)
    for x, y in QUESTION_BLOCKS:
        s.box(x - 13, y - 5, x + 3 * STEP[0] + 5, y + 19 * STEP[1] + 5)
    for q in range(60):
        x, y = question_bubble(q, 0)
        s.text(x - 5, y, "".join(DIGITS[int(c)] for c in str(q + 1)), 3.6, anchor="rm", bold=True)
        if q % 2:
            s.d.line([((x - 13) * P, (y - 3.55) * P), ((x + 3 * STEP[0] + 5) * P, (y - 3.55) * P)], fill=PALE, width=2)
        for o in range(4):
            s.bubble(*question_bubble(q, o), OPTIONS[o])
    s.text(105, 281, "পরীক্ষকের স্বাক্ষর ........................................", 3.6, fill=BLACK, anchor="mm")
    return s


PHOTOS = [
    dict(corners=[(150, 130), (1450, 145), (1475, 1985), (120, 1970)], size=(1600, 2133), light=0.25, blur=0.8, noise=6),
    dict(corners=[(260, 240), (1370, 270), (1500, 1960), (95, 1910)], size=(1600, 2133), light=0.45, blur=0.9, noise=8),
    dict(corners=[(170, 150), (1440, 140), (1480, 1970), (130, 1985)], size=(1600, 2133), rotate=180, light=0.3, noise=8),
    dict(corners=[(150, 130), (1430, 115), (1455, 1920), (115, 1940)], size=(1600, 2133), rotate=90, light=0.3, noise=7),
    # A scanner: the page fills the picture, slightly shifted and turned.
    dict(corners=[(9, 6), (1249, 14), (1238, 1768), (-3, 1760)], size=(1240, 1754), light=0.0, blur=0.6, noise=3),
]


def main():
    out = ROOT / "test" / "fixtures" / "board"
    out.mkdir(parents=True, exist_ok=True)
    rnd = random.Random(11)
    photograph(blank().im, corners=[(120, 100), (1490, 118), (1500, 2040), (105, 2030)], size=(1600, 2133),
               rnd=rnd, light=0.2, blur=0.7, noise=5).save(out / "blank.jpg", quality=85)
    sheets = []
    for i, p in enumerate(PHOTOS):
        s = blank()
        answers = [rnd.choice([0, 1, 2, 3, 0, 1, 2, 3, -1]) for _ in range(60)]
        roll = [rnd.randrange(10) for _ in range(6)]
        code = rnd.randrange(4)
        for q, a in enumerate(answers):
            if a >= 0:
                s.fill(*question_bubble(q, a), rnd)
        for d, v in enumerate(roll):
            s.fill(*roll_bubble(d, v), rnd)
        s.fill(SET[0] + code * SET[2], SET[1], rnd)
        photograph(s.im, rnd=rnd, **p).save(out / f"filled_{i + 1}.jpg", quality=82)
        sheets.append(dict(answers=answers, roll="".join(map(str, roll)), set=code))
    (out / "expected.json").write_text(json.dumps(dict(
        questionBlocks=QUESTION_BLOCKS, step=STEP, roll=ROLL, set=SET, radius=R, sheets=sheets)))


if __name__ == "__main__":
    main()
