"""Plassholderteksturer (16x16) for Nordic Minecarts. Ekte teksturer kommer fra GPT-runden (artifact «Missing textures»).
Kjør: python3 tools/lag_teksturer.py"""
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parent.parent / "src/textures/nordic_minecarts"
for d in ("blocks", "items"):
    (R / d).mkdir(parents=True, exist_ok=True)


def tex(mappe, navn, bunn, tegn=None):
    im = Image.new("RGBA", (16, 16), bunn)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 15, 15], outline=tuple(max(0, c - 40) for c in bunn[:3]) + (255,))
    if tegn:
        tegn(d)
    if not (R / mappe / f"{navn}.png").exists():  # ferdige teksturer skrives ikke over
        im.save(R / mappe / f"{navn}.png")


GRAA, BRUN = (150, 154, 160, 255), (94, 70, 48, 255)
tex("blocks", "cart", (108, 112, 120, 255), lambda d: d.rectangle([3, 3, 12, 12], outline=(70, 72, 78, 255)))
tex("blocks", "tie", BRUN)
tex("items", "rail", (0, 0, 0, 0), lambda d: (d.rectangle([3, 0, 5, 15], fill=GRAA), d.rectangle([10, 0, 12, 15], fill=GRAA),
    [d.rectangle([2, y, 13, y + 1], fill=BRUN) for y in (2, 7, 12)]))
tex("items", "rail_tool", (60, 60, 64, 255), lambda d: d.rectangle([3, 7, 12, 8], fill=GRAA))
tex("items", "wrench", (176, 138, 80, 255))
tex("items", "minecart", (108, 112, 120, 255), lambda d: d.rectangle([2, 5, 13, 11], outline=(40, 40, 44, 255)))
tex("items", "switch_key", (192, 160, 64, 255))
