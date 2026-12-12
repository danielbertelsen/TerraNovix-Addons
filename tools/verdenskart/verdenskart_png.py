"""Gjør om .ppm fra verdenskart til .png (trenger Pillow). Bruk: python3 verdenskart_png.py <mappe> [skala]"""
import sys, pathlib
from PIL import Image
mappe = pathlib.Path(sys.argv[1])
skala = int(sys.argv[2]) if len(sys.argv) > 2 else 1
for p in sorted(mappe.glob("*.ppm")):
    im = Image.open(p)
    if skala > 1:
        im = im.resize((im.width * skala, im.height * skala), Image.NEAREST)
    im.save(p.with_suffix(".png"))
    p.unlink()
    print(p.with_suffix(".png"))
