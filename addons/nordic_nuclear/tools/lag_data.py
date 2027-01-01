#!/usr/bin/env python3
"""Lager blocks.json, items.json, recipes.json, categories.json, språkfilene, geigerklikket, modellen av lyset i
stativet og plassholderteksturer (bare de som
mangler) for Nordic Nuclear fra tabellene under. Kjør: python3 addons/nordic_nuclear/tools/lag_data.py (lyden trenger ffmpeg)"""
import json
import struct
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw

SRC = Path(__file__).resolve().parent.parent / "src"
M, O, P = "nordic_machines:", "nordic_ores:", "nordic_nuclear:"
CAT = P + "nuclear"
WALL = P + "reactor_wall"

STEEL, DARK, SHELL, LEAD = (118, 124, 128), (40, 42, 46), (150, 156, 154), (84, 88, 98)
MOD = {"interact": "mod"}
CORE = {"shield": 0}  # the shell is what holds the radiation back, so a full core does not hide itself
# Shell blocks hold back 90 %.
SHIELD = {"shield": 0.9}


def hot(light, emissive, color):
    return {**SHIELD, "inventory": "none", "drops": [{"item": WALL}], "emissive": emissive, "light": light, "light_color": color}


# id: (bokmål, engelsk, farge, merke, ingredienser, antall, ekstra felt)
BLOCKS = {
    "reactor_control": ("Reaktorstyring", "Reactor control", DARK, "screen", [(WALL, 2), (M + "circuit_board_t3", 1), (M + "display_panel", 1), (M + "pressure_gauge", 1)], 1, {**MOD, **SHIELD}),
    "water_reactor_control": ("Styring til vannreaktor", "Water reactor control", (30, 52, 78), "screen", [(WALL, 2), (M + "circuit_board_t3", 1), (M + "display_panel", 1), (M + "sensor", 2)], 1, {**MOD, **SHIELD}),
    "reactor_wall": ("Reaktorvegg", "Reactor wall", SHELL, "frame", [(M + "plate_steel", 2), (O + "lead_ingot", 2), ("#base:building_stone", 2)], 8, SHIELD),
    "reactor_wall_hot1": ("Reaktorvegg, varm", "Reactor wall, hot", (116, 40, 30), "frame", None, 1, hot(4, 1, "#a02010")),
    "reactor_wall_hot2": ("Reaktorvegg, rødglødende", "Reactor wall, red-hot", (206, 44, 18), "frame", None, 1, hot(10, 2, "#ff3a18")),
    "reactor_wall_hot3": ("Reaktorvegg, oransjeglødende", "Reactor wall, orange-hot", (255, 128, 34), "frame", None, 1, hot(14, 3, "#ff8a30")),
    "reactor_glass": ("Blyglass", "Lead glass", (196, 206, 150), "glass", [(M + "reinforced_glass", 1), (O + "lead_ingot", 1)], 2, {**SHIELD, "transparent": "blend", "sound": "glass"}),
    "steam_port": ("Dampluke til reaktor", "Reactor steam port", (212, 214, 216), "port", [(WALL, 1), (M + "valve", 1), (M + "pipe_segment", 1)], 1, SHIELD),
    "water_port": ("Vannluke til reaktor", "Reactor water port", (58, 116, 190), "port", [(WALL, 1), (M + "valve", 1), (M + "seal", 1)], 1, {**MOD, **SHIELD}),
    "hot_port": ("Varmtvannsluke", "Hot water port", (196, 74, 52), "port", [(WALL, 1), (M + "valve", 1), (M + "seal", 2)], 1, SHIELD),
    "return_port": ("Returvannsluke", "Return water port", (92, 150, 214), "port", [(WALL, 1), (M + "valve", 1), (M + "seal", 1), (M + "pipe_segment", 1)], 1, SHIELD),
    "fuel_port": ("Brenselsluke", "Fuel port", (196, 164, 40), "port", [(WALL, 1), (M + "plate_steel", 2), (O + "lead_ingot", 2)], 1, {**MOD, **SHIELD}),
    "coolant_pump": ("Kjølepumpe", "Coolant pump", (64, 104, 128), "pump", [(WALL, 1), (M + "pump_impeller", 2), (M + "electric_motor_medium", 1)], 1, SHIELD),
    "scram_button": ("Nødstopp", "Scram button", (206, 170, 40), "button", [(WALL, 1), (M + "circuit_board_t1", 1)], 1, {**MOD, **SHIELD}),
    "relief_valve": ("Avblåsingsventil", "Relief valve", (170, 96, 52), "port", [(WALL, 1), (M + "valve", 2), (M + "spring", 1)], 1, {**MOD, **SHIELD}),
    "gauge": ("Temperaturmåler", "Temperature gauge", STEEL, "gauge", [(WALL, 1), (M + "sensor", 1), (M + "pressure_gauge", 1)], 1, SHIELD),
    "fuel_column": ("Brenselssøyle", "Fuel column", (74, 104, 72), "fuel", [(M + "rod_steel", 4), (M + "plate_steel", 1)], 1, CORE),
    "graphite_moderator": ("Grafittsøyle", "Graphite moderator", (52, 52, 56), "bricks", [(O + "graphite", 4)], 1, CORE),
    "control_rod": ("Styrestav", "Control rod", (126, 130, 140), "rod", [(M + "rod_steel", 2), (O + "lead_ingot", 1), (M + "gear_steel", 1)], 1, CORE),
    "water_channel": ("Vannkanal", "Water channel", (70, 130, 170), "pipe", [(M + "pipe_segment", 4)], 1, CORE),
    "steam_generator": ("Dampgenerator", "Steam generator", (86, 96, 104), "gauge", [(WALL, 1), (M + "pressure_gauge", 1), (M + "valve", 2)], 1, {**MOD, **SHIELD}),
    "tube_bundle": ("Rørbunt", "Tube bundle", (176, 120, 78), "pipe", [(M + "pipe_segment", 4), (M + "plate_steel", 1)], 2, CORE),
    "centrifuge": ("Sentrifuge", "Centrifuge", (140, 150, 160), "drum", [(M + "electric_motor_medium", 1), (M + "rod_steel", 2), (M + "plate_steel", 4), (M + "circuit_board_t1", 1)], 1, MOD),
    "fuel_rack": ("Brenselsstativ", "Fuel rack", (66, 92, 116), "rack", [(M + "rod_steel", 4), (M + "plate_steel", 2), (O + "lead_ingot", 1)], 1, {**MOD, "shield": 0}),
    "waste_cask": ("Avfallsbeholder", "Waste cask", (120, 122, 112), "cask", [(O + "lead_ingot", 12), (M + "plate_steel", 4), ("#base:building_stone", 4)], 1, {**MOD, **SHIELD}),
    # Molten fuel: it stays there and radiates until somebody in a suit digs it out.
    "corium": ("Smeltet kjerne", "Corium", (120, 60, 34), "bricks", None, 1, {"hardness": 12, "drops": [], "radiation": 600, "emissive": 2, "light": 8, "light_color": "#ff6a20", "shield": 0, "inventory": "none"}),
}
SUIT = {"stack": 1}
ITEMS = {
    "fuel_rod": ("Brenselsstav", "Fuel rod", (96, 140, 84), "rod", [(O + "uranium_ingot", 4), (M + "pipe_segment", 1)], 1, {"stack": 16}),
    "enriched_uranium": ("Anriket uran", "Enriched uranium", (128, 196, 84), "box", None, 1, {"stack": 64}),
    "enriched_fuel_rod": ("Anriket brenselsstav", "Enriched fuel rod", (124, 200, 92), "rod", [(P + "enriched_uranium", 2), (M + "pipe_segment", 1)], 1, {"stack": 16}),
    "spent_fuel_rod": ("Brukt brenselsstav", "Spent fuel rod", (92, 78, 60), "rod", None, 1, {"stack": 16}),
    "cooled_fuel_rod": ("Avkjølt brenselsstav", "Cooled fuel rod", (74, 82, 92), "rod", None, 1, {"stack": 16}),
    "geiger_counter": ("Geigerteller", "Geiger counter", (206, 176, 52), "box", [(M + "circuit_board_t1", 1), (M + "sensor", 1), (M + "plate_iron", 2)], 1, {"stack": 1}),
    "lead_case": ("Blykasse", "Lead case", LEAD, "box", [(O + "lead_ingot", 8), (M + "bolts", 4)], 1, {"stack": 4}),
    "iodine_tablets": ("Jodtabletter", "Iodine tablets", (226, 226, 214), "box", [(O + "salt", 2), (O + "potash", 1)], 4, {"stack": 16}),
    "suit_helmet": ("Vernehette", "Hazard hood", (222, 190, 48), "box", [(O + "lead_ingot", 2), ("nordic_machines:reinforced_glass", 1), ("base:leather", 2)], 1, {**SUIT, "equip": "head", "worn": {"color": "#debe30"}}),
    "suit_jacket": ("Vernejakke", "Hazard jacket", (222, 190, 48), "box", [(O + "lead_ingot", 4), ("base:leather", 5)], 1, {**SUIT, "equip": "chest", "worn": {"color": "#debe30"}}),
    "suit_trousers": ("Vernebukse", "Hazard trousers", (222, 190, 48), "box", [(O + "lead_ingot", 3), ("base:leather", 4)], 1, {**SUIT, "equip": "legs", "worn": {"color": "#d2b22c"}}),
    "suit_boots": ("Vernestøvler", "Hazard boots", (60, 58, 52), "box", [(O + "lead_ingot", 1), ("base:leather", 2)], 1, {**SUIT, "equip": "feet", "worn": {"color": "#3c3a34", "parts": ["leg_r", "leg_l"]}}),
}

R, D, W, C = "nordic_nuclear.reactor.", "nordic_nuclear.dose.", "nordic_nuclear.waste.", "nordic_nuclear.centrifuge."
TEXT = {
    R + "unformed": ("Ikke bygd ferdig. Velg størrelsen på innsiden.", "Not built yet. Choose the size of the inside."),
    R + "size_x": ("Bredde", "Width"),
    R + "size_y": ("Høyde", "Height"),
    R + "size_z": ("Dybde", "Depth"),
    R + "core": ("Ta med en ferdig kjerne", "Include a ready-made core"),
    R + "tubes": ("Ta med rørbunter", "Include tube bundles"),
    R + "show": ("Vis byggehjelp", "Show build guide"),
    R + "build": ("Bygg", "Build"),
    R + "plan": ("Mangler {missing} blokker, {wrong} i veien.", "{missing} blocks missing, {wrong} in the way."),
    R + "state.running": ("Går", "Running"),
    R + "state.stopped": ("Stoppet. Kjernen gir fortsatt litt varme en stund.", "Stopped. The core still gives some heat for a while."),
    R + "state.cold": ("Kald", "Cold"),
    R + "state.hot": ("FOR VARM. Skallet gløder.", "TOO HOT. The shell glows."),
    R + "state.danger": ("SMELTER SNART. Senk stavene og få inn vann.", "ABOUT TO MELT. Lower the rods and get water in."),
    R + "temperature": ("Temperatur: {t} °C (normalt rundt 300, smelter på 1200)", "Temperature: {t} °C (normally about 300, melts at 1200)"),
    R + "power": ("Varme: {kw} av {max} kW", "Heat: {kw} of {max} kW"),
    R + "cooling": ("Kjøling: {kw} kW, {pumps} av {all} pumper har strøm", "Cooling: {kw} kW, {pumps} of {all} pumps have power"),
    R + "water": ("Vann: {n} av {max} m³", "Water: {n} of {max} m³"),
    R + "steam": ("Damp: {n} av {max} m³", "Steam: {n} of {max} m³"),
    R + "hot": ("Varmt trykkvann: {n} av {max} m³", "Hot pressurised water: {n} of {max} m³"),
    R + "fuel": ("Brenselsstaver: {n} av {max}, brukte: {spent}", "Fuel rods: {n} of {max}, spent: {spent}"),
    R + "burn": ("Neste stav er brukt opp om {hours} timer", "The next rod is used up in {hours} hours"),
    R + "position": ("Styrestavene står {n} % nede", "The control rods are {n} % down"),
    R + "rods": ("Styrestaver nede (%)", "Control rods down (%)"),
    R + "set": ("Still inn", "Set"),
    R + "scram": ("NØDSTOPP", "SCRAM"),
    R + "scrammed": ("Nødstopp er utløst: alle stavene er nede.", "Scrammed: all the rods are down."),
    R + "reset": ("Tilbakestill nødstopp", "Reset scram"),
    R + "vent_open": ("Åpne avblåsing", "Open the relief valve"),
    R + "vent_close": ("Lukk avblåsing", "Close the relief valve"),
    R + "vented": ("Avblåsing er åpen: damp og vann går tapt.", "The relief valve is open: steam and water are lost."),
    R + "take_spent": ("Ta ut brukte staver", "Take the spent rods"),
    R + "take_fresh": ("Ta ut ferske staver", "Take the fresh rods"),
    R + "few_rods": ("For få styrestaver: de holder bare {percent} % av kjernen.", "Too few control rods: they hold only {percent} % of the core."),
    R + "no_core": ("Ingen brenselssøyler. Bygg kjernen inni.", "No fuel columns. Build the core inside."),
    R + "no_steam_port": ("Mangler dampluke i veggen", "No steam port in the wall"),
    R + "no_hot_port": ("Mangler varmtvannsluke i veggen", "No hot water port in the wall"),
    R + "no_return_port": ("Mangler returvannsluke i veggen", "No return water port in the wall"),
    R + "no_water_port": ("Mangler vannluke i veggen", "No water port in the wall"),
    R + "no_fuel_port": ("Mangler brenselsluke i veggen", "No fuel port in the wall"),
    R + "no_relief_valve": ("Ingen avblåsingsventil: stopper turbinen, blir det ikke kjølt", "No relief valve: if the turbine stops, nothing cools it"),
    R + "no_scram": ("Trykk på nødstopp må skje i dette vinduet: ingen nødstopp i veggen", "Scram only from this window: no scram button in the wall"),
    R + "too_hot": ("For varm til å rives. Kjøl den ned til under 400 °C først.", "Too hot to take down. Cool it below 400 °C first."),
    R + "not_built": ("Reaktoren er ikke bygd ferdig.", "The reactor is not built yet."),
    R + "full": ("Fullt.", "Full."),
    R + "need_fuel": ("Hold en brenselsstav for å fylle.", "Hold a fuel rod to load it."),
    R + "need_enriched": ("Hold en anriket brenselsstav. Vannreaktoren går ikke på vanlige staver.", "Hold an enriched fuel rod. The water reactor does not run on ordinary rods."),
    R + "boil.working": ("Lager damp", "Making steam"),
    R + "boil.no_heat": ("Venter på varmt trykkvann fra reaktoren", "Waiting for hot pressurised water from the reactor"),
    R + "boil.no_water": ("Mangler vann fra turbinen. Fyll litt i vannluka.", "No water from the turbine. Put some in the water port."),
    R + "boil.full": ("Fullt: dampen eller returvannet kommer ikke ut.", "Full: the steam or the return water cannot get out."),
    R + "boil.no_tubes": ("Ingen rørbunter inni", "No tube bundles inside"),
    R + "boil.size": ("Rørbunter: {tubes}, tar opptil {kw} kW", "Tube bundles: {tubes}, take up to {kw} kW"),
    R + "need_water": ("Hold en bøtte med vann, eller koble til et rør.", "Hold a bucket of water, or connect a pipe."),
    R + "pressed": ("Nødstopp! Alle stavene går ned.", "Scram! All the rods go down."),
    R + "melted": ("Reaktoren har smeltet. Hold avstand og bruk drakt.", "The reactor has melted down. Keep away and wear a suit."),
    R + "leak": ("Skallet lekker stråling!", "The shell is leaking radiation!"),
    C + "working": ("Anriker: {n} uranbarrer blir 1 anriket uran på {seconds} sekunder", "Enriching: {n} uranium ingots become 1 enriched uranium in {seconds} seconds"),
    C + "empty": ("Klar. Trenger {n} uranbarrer om gangen.", "Ready. Needs {n} uranium ingots at a time."),
    C + "no_power": ("Mangler strøm: 230 V, 3 kW", "No power: 230 V, 3 kW"),
    C + "full": ("Fullt: ta ut det anrikede uranet.", "Full: take out the enriched uranium."),
    C + "uranium": ("Uranbarrer", "Uranium ingots"),
    C + "enriched": ("Anriket uran", "Enriched uranium"),
    W + "rack.dry": ("For tørt: stativet trenger {n} blokker vann over seg.", "Too dry: the rack needs {n} blocks of water above it."),
    W + "rack.cooling": ("Kjøler én stav om gangen, {minutes} minutter hver.", "Cooling one rod at a time, {minutes} minutes each."),
    W + "rack.full": ("Fullt: ta ut de avkjølte stavene.", "Full: take out the cooled rods."),
    W + "rack.empty": ("Klar for brukte staver", "Ready for spent rods"),
    W + "rack.spent": ("Brukte staver", "Spent rods"),
    W + "rack.cooled": ("Avkjølte staver", "Cooled rods"),
    W + "cask.holds": ("Avkjølte staver: {n} av {max}. Her stråler de ikke.", "Cooled rods: {n} of {max}. They do not radiate in here."),
    D + "bar": ("Stråledose", "Radiation dose"),
    D + "geiger": ("Stråling: {n} per time", "Radiation: {n} per hour"),
    D + "sick": ("Du er kvalm av strålingen. Kom deg unna.", "The radiation makes you sick. Get away."),
    D + "need": ("Motstand mot stråling", "Radiation resistance"),
    D + "tablet": ("Jodtablettene senker dosen med 25.", "The iodine tablets lower the dose by 25."),
    D + "tablet_wait": ("Vent litt før du tar flere tabletter.", "Wait a while before you take more tablets."),
    D + "tablet_none": ("Du har ikke fått i deg stråling.", "You have no radiation dose."),
    "death.cause.nordic_nuclear:radiation": ("Du døde av stråling", "You died of radiation"),
    "nordic_nuclear.io.temperature": ("Temperatur i kjernen", "Core temperature"),
    "nordic_nuclear.io.heat": ("Varme fra kjernen", "Heat from the core"),
    "nordic_nuclear.io.water": ("Vann i reaktoren", "Water in the reactor"),
    "nordic_nuclear.io.steam": ("Damp i reaktoren", "Steam in the reactor"),
    "nordic_nuclear.io.rods": ("Hvor langt ned stavene skal", "How far down the rods should go"),
    "nordic_nuclear.io.scram": ("Nødstopp", "Scram"),
    "nordic_nuclear.io.vent": ("Avblåsing", "Relief valve"),
    "itemcat.nordic_nuclear.nuclear": ("Kjernekraft", "Nuclear power"),
    "fluid.nordic_nuclear.hot_water": ("Varmt trykkvann", "Hot pressurised water"),
    "fluid.nordic_nuclear.cooled_water": ("Returvann", "Return water"),
    "fluid.nordic_nuclear.fallout": ("Radioaktiv gass", "Radioactive gas"),
    "setting.meltdown.label": ("Nedsmelting", "Meltdown"),
    "setting.meltdown.description": ("Hva som skjer når en reaktor blir for varm.", "What happens when a reactor gets too hot."),
    "setting.meltdown.option.none": ("Ingen: bare brenselet går tapt", "None: only the fuel is lost"),
    "setting.meltdown.option.reactor": ("Reaktoren smelter og hallen blir radioaktiv", "The reactor melts and the hall turns radioactive"),
    "setting.meltdown.option.explosion": ("Reaktoren smelter og eksploderer", "The reactor melts and explodes"),
}


def draw(name, color, mark, folder):
    path = SRC / "textures" / "nordic_nuclear" / folder / (name + ".png")
    if path.exists():
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    light, dark = tuple(min(255, c + 50) for c in color), tuple(c // 2 for c in color)
    clear = folder == "items" or mark == "glass"
    im = Image.new("RGBA", (64, 64), (color + (70,)) if mark == "glass" else (0, 0, 0, 0) if clear else color + (255,))
    d = ImageDraw.Draw(im)
    if folder == "items":
        if mark == "rod":
            d.line([14, 52, 50, 12], fill=dark, width=14)
            d.line([14, 52, 50, 12], fill=color, width=9)
            d.line([14, 50, 48, 12], fill=light, width=2)
        else:
            d.rounded_rectangle([12, 14, 52, 54], 6, fill=color, outline=dark, width=3)
            d.rectangle([20, 24, 44, 34], fill=light, outline=dark)
        im.save(path)
        return
    d.rectangle([0, 0, 63, 63], outline=dark, width=3)
    if mark in ("frame", "port", "pump", "button", "gauge", "screen"):
        for x, y in ((8, 8), (55, 8), (8, 55), (55, 55)):
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=light)
    if mark == "frame":
        d.rectangle([14, 14, 49, 49], outline=dark, width=2)
    elif mark == "glass":
        d.line([10, 40, 40, 10], fill=light + (150,), width=4)
    elif mark == "port":
        d.ellipse([16, 16, 48, 48], fill=DARK, outline=light, width=4)
    elif mark == "pump":
        d.ellipse([12, 12, 52, 52], fill=dark, outline=light, width=3)
        for a in ([32, 16, 32, 48], [16, 32, 48, 32]):
            d.line(a, fill=light, width=5)
    elif mark == "button":
        d.rectangle([12, 12, 51, 51], fill=(30, 30, 30))
        d.ellipse([18, 18, 46, 46], fill=(200, 26, 20), outline=(255, 120, 100), width=2)
    elif mark == "gauge":
        d.ellipse([12, 12, 52, 52], fill=(236, 236, 228), outline=dark, width=3)
        d.line([32, 34, 44, 20], fill=(200, 30, 20), width=4)
    elif mark == "screen":
        d.rectangle([10, 12, 54, 42], fill=(16, 34, 22), outline=light, width=2)
        d.line([14, 34, 24, 26, 32, 30, 50, 18], fill=(110, 230, 120), width=2)
        for x in (16, 30, 44):
            d.rectangle([x, 48, x + 6, 54], fill=(200, 60, 40) if x == 44 else light)
    elif mark == "fuel":
        for x in range(8, 60, 12):
            d.rectangle([x, 4, x + 6, 59], fill=light, outline=dark)
    elif mark == "bricks":
        for y in range(0, 64, 16):
            d.line([0, y, 63, y], fill=light, width=1)
            for x in range((y // 16 % 2) * 16, 64, 32):
                d.line([x, y, x, y + 16], fill=light, width=1)
    elif mark == "rack":
        d.rectangle([4, 4, 59, 59], fill=dark)
        for x in range(8, 56, 17):
            for y in range(8, 56, 17):
                d.ellipse([x, y, x + 13, y + 13], fill=(18, 22, 28), outline=light, width=2)
    elif mark == "drum":
        for x, shade in ((8, dark), (16, color), (24, light), (32, light), (40, color), (48, dark)):
            d.rectangle([x, 8, x + 8, 55], fill=shade)
        for y in (8, 30, 52):
            d.rectangle([6, y, 58, y + 3], fill=DARK)
    elif mark == "cask":
        for x in range(6, 60, 10):
            d.rectangle([x, 4, x + 4, 59], fill=light, outline=dark)
        d.polygon([(32, 18), (46, 42), (18, 42)], fill=(232, 196, 48), outline=(30, 30, 30))
        d.ellipse([28, 30, 36, 38], fill=(30, 30, 30))
    elif mark == "rod":
        d.rectangle([22, 0, 42, 63], fill=light, outline=dark, width=2)
    elif mark == "pipe":
        d.rectangle([8, 0, 24, 63], fill=light)
        d.rectangle([40, 0, 56, 63], fill=light)
    im.save(path)


def glow():
    """The nine rods of a cooling rack and the water between them, in materials that glow. One unit is one block."""
    boxes = [[(-.49, 0, -.49, .49, .01, .49)], [(x - .1, 0, z - .1, x + .1, .06, z + .1) for x in (-.27, 0, .27) for z in (-.27, 0, .27)]]
    data, views, accs, prims = b"", [], [], []
    for mat, group in enumerate(boxes):
        pos, nrm, idx = [], [], []
        for (x0, y0, z0, x1, y1, z1), axis in ((box, axis) for box in group for axis in range(3)):
            for side in (0, 1):
                lo, hi = (x0, y0, z0), (x1, y1, z1)
                u, v = (axis + 1) % 3, (axis + 2) % 3
                base = len(pos)
                for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    p = [0, 0, 0]
                    p[axis], p[u], p[v] = (lo, hi)[side][axis], (lo, hi)[a][u], (lo, hi)[b][v]
                    pos.append(p)
                    nrm.append([(side * 2 - 1) * (k == axis) for k in range(3)])
                idx += [base + k for k in ((0, 1, 2, 0, 2, 3) if side else (0, 2, 1, 0, 3, 2))]
        first = len(accs)
        for rows, fmt, comp, typ in ((pos, "f", 5126, "VEC3"), (nrm, "f", 5126, "VEC3"), ([[i] for i in idx], "H", 5123, "SCALAR")):
            raw = b"".join(struct.pack("<%d%s" % (len(r), fmt), *r) for r in rows)
            views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
            accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(rows), "type": typ,
                         "min": [min(c) for c in zip(*rows)], "max": [max(c) for c in zip(*rows)]})
            data += raw + b"\0" * (-len(raw) % 4)
        prims.append({"attributes": {"POSITION": first, "NORMAL": first + 1}, "indices": first + 2, "material": mat})

    def material(color, strength):
        return {"pbrMetallicRoughness": {"baseColorFactor": [0, 0, 0, 1], "metallicFactor": 0}, "emissiveFactor": color,
                "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": strength}}}
    gltf = {"asset": {"version": "2.0", "generator": "Nordic Nuclear lag_data.py"}, "extensionsUsed": ["KHR_materials_emissive_strength"],
            "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "rack_glow", "mesh": 0}], "meshes": [{"primitives": prims}],
            "materials": [material([.01, .18, 1], 2.5), material([.12, .55, 1], 4)], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    path = SRC / "models" / "rack_glow.glb"
    path.parent.mkdir(exist_ok=True)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(data)) + struct.pack("<II", len(js), 0x4E4F534A) + js
                     + struct.pack("<II", len(data), 0x004E4942) + data)


def dump(name, value):
    path = SRC / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def recipe(rid, count, parts):
    return {"id": rid, "type": "shapeless", "station": "base:workbench",
            "ingredients": [{"item": i, "count": n} for i, n in parts], "result": {"item": rid, "count": count}}


blocks, items, recipes, lang = [], [], [], dict(TEXT)
for bid, (nb, en, color, mark, parts, count, extra) in BLOCKS.items():
    full = P + bid
    blocks.append({"id": full, "shape": "cube", "hardness": 3, "tool": "pickaxe", "tier": 1, "category": CAT, "sound": "metal",
                   "color": "#%02x%02x%02x" % color, "textures": {"all": full}, **extra})
    lang["block.nordic_nuclear." + bid] = (nb, en)
    draw(bid, color, mark, "blocks")
    if parts:
        recipes.append(recipe(full, count, parts))
for iid, (nb, en, color, mark, parts, count, extra) in ITEMS.items():
    full = P + iid
    items.append({"id": full, "color": "#%02x%02x%02x" % color, "texture": full, "category": CAT, **extra})
    lang["item.nordic_nuclear." + iid] = (nb, en)
    draw(iid, color, mark, "items")
    if parts:
        recipes.append(recipe(full, count, parts))

glow()
dump("blocks.json", {"blocks": blocks})
dump("items.json", {"items": items})
# Rutenettet (punkt 889): tools/rutenett.json har det som skiller seg fra tabellen over (type, mønster, antall). null fjerner et felt.
GRID = json.loads((Path(__file__).parent / "rutenett.json").read_text(encoding="utf-8"))
for _r in recipes:
    _r.update(GRID.get(_r["id"], {}))
    for _k in [k for k in _r if _r[k] is None]: del _r[_k]
dump("recipes.json", {"recipes": recipes})
dump("categories.json", {"categories": [{"id": CAT, "icon": P + "reactor_control", "order": 77}]})
dump("sounds.json", {"sounds": {P + "geiger": {"file": "geiger.ogg", "volume": 0.5, "pitch": [0.95, 1.08]}}})
for i, code in enumerate(("nb", "en")):
    dump("lang/%s.json" % code, {"strings": {k: v[i] for k, v in sorted(lang.items())}})
click = SRC / "sounds" / "geiger.ogg"
if not click.exists():
    click.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i",
                    "aevalsrc='(random(0)*2-1)*exp(-t*900)+0.5*sin(2*PI*2600*t)*exp(-t*500)':d=0.05:s=44100", "-c:a", "libvorbis", str(click)], check=True)
