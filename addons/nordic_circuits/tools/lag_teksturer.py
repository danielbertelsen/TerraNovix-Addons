"""Plassholderteksturer (16x16) for Nordic Circuits. Ekte teksturer kommer fra GPT-runden (artifact «Missing textures»).
Kjør: python3 tools/lag_teksturer.py"""
from pathlib import Path
from PIL import Image, ImageDraw

UT = Path(__file__).resolve().parent.parent / "src/textures/nordic_circuits/blocks"
UT.mkdir(parents=True, exist_ok=True)


def flate(navn, bunn, tegn=None):
    im = Image.new("RGBA", (16, 16), bunn)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 15, 15], outline=tuple(max(0, c - 40) for c in bunn[:3]) + (255,))
    if tegn:
        tegn(d)
    if not (UT / f"{navn}.png").exists():  # ferdige teksturer skrives ikke over
        im.save(UT / f"{navn}.png")


GATE = (150, 150, 145, 255)
RED = (200, 40, 30, 255)
flate("wire", (180, 38, 30, 255))
flate("insulated", (235, 235, 230, 255), lambda d: d.line([0, 8, 15, 8], fill=(200, 200, 195, 255)))
flate("bundled", (60, 60, 70, 255), lambda d: [d.line([0, y, 15, y], fill=(90, 90, 100, 255)) for y in (4, 8, 12)])
flate("tripwire", (220, 220, 210, 255))
flate("lever", (110, 90, 68, 255))
flate("lamp", (235, 235, 230, 255), lambda d: d.rectangle([3, 3, 12, 12], outline=(200, 200, 195, 255)))
flate("and_gate", GATE, lambda d: (d.text((3, 2), "&", fill=(30, 30, 30, 255))))
flate("or_gate", GATE, lambda d: (d.rectangle([2, 6, 5, 8], fill=RED), d.rectangle([10, 6, 13, 8], fill=RED)))
flate("not_gate", GATE, lambda d: (d.ellipse([5, 9, 11, 15], outline=(30, 30, 30, 255))))
flate("rs_latch", GATE, lambda d: (d.rectangle([1, 3, 4, 6], fill=(40, 160, 40, 255)), d.rectangle([11, 3, 14, 6], fill=(40, 40, 160, 255))))
flate("delay", GATE, lambda d: (d.rectangle([6, 4, 10, 7], fill=(230, 200, 60, 255))))
flate("delay_pin", (230, 60, 40, 255))
flate("piston_side", (120, 120, 118, 255), lambda d: d.rectangle([0, 0, 15, 4], fill=(160, 120, 70, 255)))
flate("piston_front", (160, 120, 70, 255), lambda d: d.rectangle([6, 6, 9, 9], fill=(90, 90, 90, 255)))
flate("piston_back", (110, 110, 108, 255))
flate("dispenser_side", (120, 120, 118, 255))
flate("dispenser_front", (120, 120, 118, 255), lambda d: d.ellipse([4, 4, 11, 11], fill=(30, 30, 30, 255)))
PLC = (92, 98, 106, 255)
DARK = (28, 32, 36, 255)
GREEN = (70, 210, 90, 255)
BUS = (120, 60, 160, 255)
flate("plc_side", PLC, lambda d: [d.line([3, y, 12, y], fill=(70, 76, 84, 255)) for y in (4, 7, 10)])
flate("plc_cpu_front", PLC, lambda d: (d.rectangle([2, 2, 13, 7], fill=DARK), d.point([(4, 4), (6, 4), (8, 4), (4, 6), (5, 6)], fill=GREEN),
      d.rectangle([3, 10, 4, 11], fill=GREEN), d.rectangle([7, 10, 12, 12], fill=BUS)))
flate("plc_psu_front", PLC, lambda d: (d.polygon([(9, 2), (4, 9), (7, 9), (6, 13), (11, 6), (8, 6)], fill=(240, 200, 60, 255)), d.rectangle([13, 6, 15, 9], fill=GREEN)))
flate("plc_psu_back", PLC, lambda d: (d.ellipse([4, 4, 11, 11], fill=DARK), d.rectangle([6, 6, 6, 9], fill=(200, 200, 200, 255)), d.rectangle([9, 6, 9, 9], fill=(200, 200, 200, 255))))
flate("io_module", PLC, lambda d: ([d.rectangle([x, y, x + 1, y + 1], fill=c) for x, y, c in ((3, 3, RED), (7, 3, GREEN), (11, 3, RED), (3, 11, GREEN), (7, 11, RED), (11, 11, GREEN))],
      d.rectangle([5, 7, 10, 8], fill=BUS)))
flate("io_port", PLC, lambda d: (d.rectangle([4, 4, 11, 11], fill=DARK), d.rectangle([6, 6, 9, 9], fill=BUS)))
flate("signal_hatch", PLC, lambda d: (d.rectangle([4, 4, 11, 11], fill=DARK), [d.rectangle([x, y, x + 1, y + 1], fill=c) for x, y, c in ((5, 5, RED), (9, 5, GREEN), (5, 9, (240, 200, 60, 255)), (9, 9, (58, 90, 224, 255)))]))
flate("bus_connector", PLC, lambda d: (d.ellipse([3, 3, 12, 12], fill=BUS), d.ellipse([6, 6, 9, 9], fill=DARK)))
flate("bus_radio", PLC, lambda d: (d.line([8, 6, 8, 13], fill=DARK), d.arc([4, 2, 11, 9], 200, 340, fill=BUS), d.arc([1, 0, 14, 13], 210, 330, fill=BUS), d.rectangle([7, 5, 9, 6], fill=GREEN)))
flate("screen_front", PLC, lambda d: d.rectangle([1, 1, 14, 14], fill=(16, 20, 24, 255)))
flate("bus_cable", BUS, lambda d: d.line([0, 8, 15, 8], fill=(160, 100, 200, 255)))
print("skrev", len(list(UT.glob("*.png"))), "teksturer til", UT)
