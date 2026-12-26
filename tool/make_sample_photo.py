"""Makes the onboarding sample photo from the output of tool/sample_sheet.dart.

Usage: python tool/make_sample_photo.py <dir>
"""
import json
import random
import sys
from pathlib import Path

from fill_and_photograph import fill, photograph, render

folder = Path(sys.argv[1])
rnd = random.Random(11)
expected = json.loads((folder / "expected.json").read_text())
sheet = fill(render(folder / "sheet.pdf"), expected["fill"], rnd)
photo = photograph(sheet, corners=[(118, 96), (1402, 122), (1438, 1938), (74, 1916)], size=(1512, 2016),
                   rnd=rnd, light=0.22, blur=0.7, noise=3)
target = Path(__file__).parent.parent / "assets" / "sample" / "sample_sheet.jpg"
target.parent.mkdir(parents=True, exist_ok=True)
photo.convert("RGB").save(target, quality=82)
print("wrote", target, target.stat().st_size // 1024, "KB")
