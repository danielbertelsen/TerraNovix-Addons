#!/usr/bin/env python3
"""Generates blocks.json, items.json, recipes.json, categories.json, lang/*.json and placeholder textures for Nordic Logistics.
Run from anywhere: python3 addons/nordic_logistics/tools/lag_data.py. Textures that already exist are never overwritten
(GPT replaces the placeholders). Edit the tables here, not the JSON."""
import json, os
from pathlib import Path
SRC = Path(__file__).resolve().parent.parent / "src"
MOD = "nordic_logistics"
CAT = f"{MOD}:logistics"

HALF = [[0, 0, 0, 1, 0.5, 1]]
# Rising belt: four steps, 0.25 higher towards the front (north, the way the belt goes). A player standing on it is pushed forward and walks up.
STEPS = [[0, 0, 0.75, 1, 0.25, 1], [0, 0, 0.5, 1, 0.5, 0.75], [0, 0, 0.25, 1, 0.75, 0.5], [0, 0, 0, 1, 1.0, 0.25]]
PIPE = {"sides": 6, "to": ["self", "grid"], "post": [0.3, 0.3, 0.3, 0.7, 0.7, 0.7], "arm": [0.35, 0.35, 0.0, 0.65, 0.65, 0.5]}

DRAWER = {"shape": "cube", "rotates": True, "interact": "mod", "front_hit": True, "tool": "axe", "sound": "wood"}

# id, extra fields, name en, name nb, colour for the placeholder texture
BLOCKS = [
    # Glass pipe: see-through (transparent = blend, the texture has alpha) so what goes through can be shown inside.
    ("vacuum_pipe", {"shape": "boxes", "transparent": "blend", "connects": {**PIPE, "to": ["self", "grid", f"{MOD}:order_terminal", f"{MOD}:crafting_bench"]}, "textures": {"all": f"{MOD}:vacuum_pipe"}}, "Vacuum Pipe", "Vakuumrør", "#cfe6f2"),
    ("extractor", {"shape": "cube", "textures": {"all": f"{MOD}:extractor"}}, "Extractor", "Uttrekker", "#c07a30"),
    ("inserter", {"shape": "cube", "textures": {"all": f"{MOD}:inserter"}}, "Inserter", "Innsetter", "#3a8a5a"),
    ("sorter", {"shape": "cube", "rotates": True, "textures": {"front": f"{MOD}:sorter_front", "all": f"{MOD}:sorter"}}, "Sorter", "Sorterer", "#6a5ab0"),
    ("crate", {"shape": "cube", "textures": {"all": f"{MOD}:crate"}}, "Logistics Crate", "Lagerkasse", "#8a6a3a"),
    # Half-block belts (a model, see tools/lag_modeller.py): the game draws the rolling surface on top (belt_view in belts.lua).
    ("belt", {"shape": "model", "model": "belt", "rotates": True, "conveyor": {"speed": 1.5}, "collision": HALF, "hit": HALF,
              "textures": {"top": f"{MOD}:belt_top", "all": f"{MOD}:belt"}}, "Conveyor Belt", "Transportbånd", "#2c2c2c"),
    # A belt that rises one block (API 1.179, punkt 395): in at the back, out UP, so the belt on top takes over (belts.lua). The game draws the
    # rolling surface and the items on a 45 degree slope; the model is a wedge from 0.05 at the back to 1 at the front.
    ("belt_rise", {"shape": "model", "model": "belt_rise", "rotates": True, "conveyor": {"speed": 1.5}, "collision": STEPS, "hit": STEPS,
              "textures": {"top": f"{MOD}:belt_top", "all": f"{MOD}:belt"}}, "Rising Conveyor Belt", "Stigende transportbånd", "#2c2c2c"),
    ("belt_fast", {"shape": "model", "model": "belt_fast", "rotates": True, "conveyor": {"speed": 3.0}, "collision": HALF, "hit": HALF,
              "textures": {"top": f"{MOD}:belt_fast_top", "all": f"{MOD}:belt"}}, "Fast Conveyor Belt", "Raskt transportbånd", "#3a2c2c"),
    # Step 3: liquids (tnx:fluid). Glass pipe like the vacuum pipe, but blue-tinted.
    ("fluid_pipe", {"shape": "boxes", "transparent": "blend", "connects": PIPE, "textures": {"all": f"{MOD}:fluid_pipe"}}, "Fluid Pipe", "Væskerør", "#9fc8e8"),
    ("pump", {"shape": "cube", "rotates": True, "textures": {"front": f"{MOD}:pump_front", "all": f"{MOD}:pump"}}, "Pump", "Pumpe", "#3a6a9a"),
    ("fluid_intake", {"shape": "cube", "textures": {"bottom": f"{MOD}:intake_bottom", "all": f"{MOD}:fluid_intake"}}, "Fluid Intake", "Væskeinntak", "#2f5a7a"),
    ("fluid_outlet", {"shape": "cube", "textures": {"bottom": f"{MOD}:intake_bottom", "all": f"{MOD}:fluid_outlet"}}, "Fluid Outlet", "Væskeutløp", "#4f7a9a"),
    ("tank", {"shape": "cube", "transparent": "blend", "textures": {"all": f"{MOD}:tank"}}, "Fluid Tank", "Væsketank", "#a0c8dc"),
    ("shutoff_valve", {"shape": "boxes", "boxes": [[0.3, 0.3, 0.3, 0.7, 0.7, 0.7], [0.2, 0.2, 0.2, 0.8, 0.8, 0.8]], "textures": {"all": f"{MOD}:shutoff_valve"}}, "Shutoff Valve", "Stengekran", "#b03a2a"),
    # Step 4: gas (tnx:gas). Metal pipes, compressor, gas tank.
    ("gas_pipe", {"shape": "boxes", "transparent": "blend", "connects": PIPE, "textures": {"all": f"{MOD}:gas_pipe"}}, "Gas Pipe", "Gassrør", "#c0b040"),
    ("compressor", {"shape": "cube", "rotates": True, "textures": {"front": f"{MOD}:compressor_front", "all": f"{MOD}:compressor"}}, "Compressor", "Kompressor", "#8a7a2a"),
    ("gas_tank", {"shape": "cube", "textures": {"all": f"{MOD}:gas_tank"}}, "Gas Tank", "Gasstank", "#9a9a5a"),
    ("belt_junction", {"shape": "cube", "textures": {"all": f"{MOD}:belt_junction"}}, "Belt Junction", "Bånd-knutepunkt", "#505a66"),
    # Step 5: orders over the network (orders.lua, terminal.lua). interact = mod: the click opens our own window.
    ("order_terminal", {"shape": "cube", "interact": "mod", "textures": {"side": f"{MOD}:order_terminal_side", "all": f"{MOD}:order_terminal"}}, "Order Terminal", "Bestillingsterminal", "#2f4858"),
    ("crafting_bench", {"shape": "cube", "interact": "mod", "textures": {"top": f"{MOD}:crafting_bench_top", "bottom": f"{MOD}:order_terminal", "all": f"{MOD}:crafting_bench"}}, "Crafting Bench", "Håndverksbenk", "#5a4a38"),
    # The big tank (big_tank.lua): walls, ports for pipes and the controller with the gauge.
    ("tank_wall", {"shape": "cube", "textures": {"all": f"{MOD}:tank_wall"}}, "Tank Wall", "Tankvegg", "#8d979f"),
    ("tank_port", {"shape": "cube", "textures": {"all": f"{MOD}:tank_port"}}, "Tank Port", "Tankport", "#4f86a8"),
    ("tank_controller", {"shape": "cube", "interact": "mod", "textures": {"all": f"{MOD}:tank_controller"}}, "Large Tank Controller", "Styring for stor tank", "#6b7780"),
    # Drawers and barrels (drawers.lua): the game draws the thing and the number on the front, a hit there takes out.
    ("drawer_1", {**DRAWER, "textures": {"front": f"{MOD}:drawer_1_front", "all": f"{MOD}:drawer_side"}}, "Drawer", "Skuff", "#a9793f"),
    ("drawer_2", {**DRAWER, "textures": {"front": f"{MOD}:drawer_2_front", "all": f"{MOD}:drawer_side"}}, "Double Drawer", "Dobbel skuff", "#a9793f"),
    ("drawer_4", {**DRAWER, "textures": {"front": f"{MOD}:drawer_4_front", "all": f"{MOD}:drawer_side"}}, "Quad Drawer", "Firedelt skuff", "#a9793f"),
    ("barrel", {**DRAWER, "textures": {"front": f"{MOD}:barrel", "top": f"{MOD}:barrel_top", "bottom": f"{MOD}:barrel_top", "all": f"{MOD}:barrel"}}, "Storage Barrel", "Lagertønne", "#8f5f33"),
    ("drawer_controller", {"shape": "cube", "interact": "mod", "textures": {"all": f"{MOD}:drawer_controller"}}, "Drawer Controller", "Skuffestyring", "#5d6f7d"),
    # Larger chests: the game's own chest window.
    ("steel_chest", {"shape": "cube", "storage": {"slots": 54}, "textures": {"all": f"{MOD}:steel_chest"}}, "Steel Chest (54 slots)", "Stålkiste (54 plasser)", "#7a858f"),
    ("titanium_chest", {"shape": "cube", "storage": {"slots": 108}, "textures": {"all": f"{MOD}:titanium_chest"}}, "Titanium Chest (108 slots)", "Titankiste (108 plasser)", "#a9b4c4"),
    # The big storage (big_storage.lua): walls that carry things and the controller that holds them.
    ("storage_wall", {"shape": "cube", "textures": {"all": f"{MOD}:storage_wall"}}, "Storage Wall", "Lagervegg", "#5f7f8c"),
    ("storage_controller", {"shape": "cube", "interact": "mod", "textures": {"all": f"{MOD}:storage_controller"}}, "Large Storage Controller", "Styring for stort lager", "#46606b"),
]
# id, name en, name nb, colour
ITEMS = [
    ("storage_upgrade_iron", "Iron Storage Upgrade (x2)", "Lageroppgradering i jern (x2)", "#c9ced3"),
    ("storage_upgrade_steel", "Steel Storage Upgrade (x4)", "Lageroppgradering i stål (x4)", "#5b6470"),
    ("storage_upgrade_titanium", "Titanium Storage Upgrade (x8)", "Lageroppgradering i titan (x8)", "#a9b4c4"),
]

def r(item, n=1): return {"item": item, "count": n}
RECIPES = [
    ("vacuum_pipe", 4, [r("nordic_machines:pipe_segment", 2), r("base:glass")]),
    ("extractor", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron"), r("base:iron_ingot", 2)]),
    ("inserter", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron"), r("base:stick", 2)]),
    ("sorter", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:plate_iron", 2), r("nordic_machines:gear_iron")]),
    ("crate", 1, [r("base:chest"), r("nordic_machines:plate_iron", 4)]),
    ("belt", 6, [r("base:leather", 3), r("nordic_machines:gear_iron")]),
    ("belt_fast", 4, [r(f"{MOD}:belt", 4), r("nordic_machines:plate_iron", 2)]),
    ("belt_rise", 2, [r(f"{MOD}:belt", 2), r("nordic_machines:plate_iron")]),
    ("fluid_pipe", 4, [r("nordic_machines:pipe_segment", 2), r("base:glass")]),
    ("pump", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron", 2), r("nordic_machines:plate_iron", 2)]),
    ("fluid_intake", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron"), r("base:bucket")]),
    ("fluid_outlet", 1, [r("nordic_machines:pipe_segment", 2), r("base:bucket")]),
    ("tank", 1, [r("base:glass", 4), r("nordic_machines:plate_iron", 4)]),
    ("shutoff_valve", 1, [r("nordic_machines:pipe_segment", 1), r("nordic_machines:plate_iron", 1), r("base:stick")]),
    ("gas_pipe", 4, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:plate_iron")]),
    ("compressor", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron", 3), r("nordic_machines:plate_iron", 3)]),
    ("gas_tank", 1, [r("nordic_machines:plate_iron", 8)]),
    ("belt_junction", 1, [r("nordic_machines:plate_iron", 3), r("nordic_machines:gear_iron")]),
    ("order_terminal", 1, [r("nordic_machines:circuit_board_t1"), r("nordic_machines:plate_iron", 4), r("nordic_machines:pipe_segment", 2), r("base:chest")]),
    ("crafting_bench", 1, [r("nordic_machines:circuit_board_t1"), r("nordic_machines:plate_iron", 2), r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron", 2), r("base:chest")]),
    ("tank_wall", 4, [r("nordic_machines:plate_iron", 4)]),
    ("tank_port", 1, [r(f"{MOD}:tank_wall"), r("nordic_machines:pipe_segment", 2)]),
    ("tank_controller", 1, [r(f"{MOD}:tank_wall"), r("nordic_machines:pipe_segment"), r("nordic_machines:gear_iron"), r("base:glass")]),
    ("drawer_1", 2, [r("#base:planks", 8), r("base:chest")]),
    ("drawer_2", 2, [r("#base:planks", 8), r("base:chest"), r("base:stick")]),
    ("drawer_4", 2, [r("#base:planks", 8), r("base:chest"), r("base:stick", 2)]),
    ("barrel", 1, [r("#base:planks", 16), r("nordic_machines:plate_iron", 2)]),
    ("drawer_controller", 1, [r(f"{MOD}:drawer_1"), r("nordic_machines:circuit_board_t1"), r("nordic_machines:pipe_segment", 2)]),
    ("steel_chest", 1, [r("base:chest", 2), r("nordic_machines:plate_steel", 4)]),
    ("titanium_chest", 1, [r(f"{MOD}:steel_chest"), r("nordic_machines:plate_titanium", 6)]),
    ("storage_wall", 4, [r("#base:planks", 4), r("nordic_machines:plate_iron", 2)]),
    ("storage_controller", 1, [r(f"{MOD}:storage_wall"), r("nordic_machines:circuit_board_t1"), r("nordic_machines:gear_iron"), r("base:chest")]),
    ("storage_upgrade_iron", 1, [r("nordic_machines:plate_iron", 4), r("base:stick", 2)]),
    ("storage_upgrade_steel", 1, [r(f"{MOD}:storage_upgrade_iron"), r("nordic_machines:plate_steel", 4)]),
    ("storage_upgrade_titanium", 1, [r(f"{MOD}:storage_upgrade_steel"), r("nordic_machines:plate_titanium", 4)]),
]

LANG = {
    "en": {
        f"itemcat.{MOD}.logistics": "Logistics",
        f"{MOD}.filter_set": "Filter set: only {item} passes",
        f"{MOD}.filter_cleared": "Filter cleared: everything passes",
        f"{MOD}.filter_hint": "Right-click with an item in hand to filter on it; with an empty hand to clear the filter",
        f"{MOD}.no_filter_here": "This block has no filter",
        f"{MOD}.valve_open": "Valve open",
        f"{MOD}.valve_closed": "Valve closed",
        f"{MOD}.terminal.page_order": "Items",
        f"{MOD}.terminal.page_keep": "Keep stocked",
        f"{MOD}.terminal.page_routes": "Routes",
        f"{MOD}.terminal.search": "Search",
        f"{MOD}.terminal.empty": "Nothing here yet. Put storage in the same pipe network, or a crafting bench that knows a recipe.",
        f"{MOD}.terminal.order_help": "Click an item and choose how many. A green corner: it can be made.",
        f"{MOD}.terminal.ready": "Ready (click to take)",
        f"{MOD}.terminal.own_state": "Has its own state",
        f"{MOD}.terminal.on_the_way": "On the way",
        f"{MOD}.terminal.wait_no_stock": "Waiting: none in stock",
        f"{MOD}.terminal.wait_no_room": "Waiting: the terminal is full",
        f"{MOD}.terminal.wait_not_connected": "Waiting: no way here (a sorter or belt stops it)",
        f"{MOD}.terminal.wait_unloaded": "Waiting: too far away",
        f"{MOD}.terminal.wait_no_capacity": "Waiting: the network is busy",
        f"{MOD}.terminal.wait_other": "Cannot be ordered now",
        f"{MOD}.terminal.keep_help": "The terminal and the chests next to it are kept at the amount you choose. Click an item below to add it, and one in the list to stop.",
        f"{MOD}.terminal.keep_held": "Add the item you held",
        f"{MOD}.terminal.keep_full": "The terminal can keep eight kinds stocked",
        f"{MOD}.terminal.routes_help": "Choose where things go first. Click a block to change it.",
        f"{MOD}.terminal.no_routes": "No crates, extractors, inserters or sorters in the network",
        f"{MOD}.terminal.route": "{name} ({x}, {y}, {z})",
        f"{MOD}.terminal.route_note": "Priority {priority}, {filter} in the filter",
        f"{MOD}.terminal.priority": "Priority",
        f"{MOD}.terminal.priority_help": "Things go to the highest priority first. A crate also takes from crates with a lower priority.",
        f"{MOD}.terminal.filter_help": "Click items to let only those through. No items in the filter: everything passes.",
        f"{MOD}.terminal.in_filter": "In the filter",
        f"{MOD}.terminal.filter_full": "The filter is full (24)",
        f"{MOD}.terminal.protected": "This block is protected",
        f"{MOD}.terminal.busy": "On its way (click to stop) and ready (click to take)",
        f"{MOD}.terminal.can_make": "Can be made",
        f"{MOD}.terminal.too_many": "{n} of {all} kinds do not fit in the list. The search finds them all.",
        f"{MOD}.terminal.find": "Search the whole storage",
        f"{MOD}.terminal.find_back": "Back to the list",
        f"{MOD}.terminal.none": "There is none of it in the storages, and no bench can make it",
        f"{MOD}.terminal.job_fetching": "Fetching ingredients",
        f"{MOD}.terminal.job_working": "Being made",
        f"{MOD}.terminal.job_waits": "Waiting for ingredients",
        f"{MOD}.pick.title": "How many?",
        f"{MOD}.pick.keep_title": "Keep how many stocked?",
        f"{MOD}.pick.stock": "{n} in the storages",
        f"{MOD}.pick.stock_and_make": "{n} in the storages. Can be made.",
        f"{MOD}.pick.short": "Only {n} in the storages. You get those.",
        f"{MOD}.pick.fetch": "All of it is in the storages.",
        f"{MOD}.pick.no_bench": "No bench on the network knows how to make this",
        f"{MOD}.pick.plan_ok": "Everything is there. This is what happens:",
        f"{MOD}.pick.plan_missing": "Something is missing",
        f"{MOD}.pick.busy": "The terminal cannot take on more jobs now",
        f"{MOD}.pick.missing": "Missing: has {have} of {need}",
        f"{MOD}.pick.from_storage": "From the storage",
        f"{MOD}.pick.on_the_way": "Made on the way",
        f"{MOD}.pick.result": "Is made",
        f"{MOD}.pick.order": "Order",
        f"{MOD}.pick.keep": "Keep stocked",
        f"{MOD}.pick.keep_help": "The terminal fetches or makes more when there are fewer.",
        f"{MOD}.terminal.back": "Back",
        f"{MOD}.bench.knows": "Knows {n} of {max} recipes (click to forget)",
        f"{MOD}.bench.knows_none": "Click a recipe to teach it to the bench. It gets the ingredients through the pipes when you order from a terminal.",
        f"{MOD}.bench.from": "Recipes from",
        f"{MOD}.bench.held": "The item you held",
        f"{MOD}.bench.base": "TerraNovix",
        f"{MOD}.bench.furnace": "The furnace next to it",
        f"{MOD}.bench.full": "The bench can know {max} recipes. Click one it knows to forget it.",
        f"{MOD}.bench.locked": "You have not unlocked this recipe yet",
        f"{MOD}.big_tank.empty": "Empty",
        f"{MOD}.big_tank.amount": "{amount} of {capacity} m³",
        f"{MOD}.big_tank.gauge": "{amount}\n/ {capacity}\nm³",
        f"{MOD}.big_tank.ports": "Ports: {n}",
        f"{MOD}.big_tank.unformed": "Not built. The box must be closed, hollow and made of tank walls and ports.",
        f"{MOD}.big_tank.kept": "{amount} m³ waits here until the tank is whole again",
        f"{MOD}.big_tank.size": "Room inside",
        f"{MOD}.big_tank.will_hold": "Holds {capacity} m³",
        f"{MOD}.big_tank.preview": "Show where the walls go",
        f"{MOD}.big_tank.drain": "Throw away the contents",
        f"{MOD}.big_tank.not_empty": "The tank is not empty. Pump it out or throw away the contents first.",
        f"{MOD}.drawer.full": "No room for that",
        f"{MOD}.drawer.has_upgrade": "This upgrade is already in",
        f"{MOD}.drawer.too_full": "Take some out first: the smaller upgrade has no room for all of it",
        f"{MOD}.drawer.upgraded": "Now room for {n} of each kind",
        f"{MOD}.drawer.in_use": "An order is taking things from here. Try again in a moment.",
        f"{MOD}.drawer.too_much": "Too much in it to break. Empty it to 40 stacks or less first.",
        f"{MOD}.big_storage.gauge": "{percent} %\n{amount}\n{kinds} kinds",
        f"{MOD}.big_storage.amount": "{amount} of {capacity} things",
        f"{MOD}.big_storage.kinds": "{n} of {max} kinds",
        f"{MOD}.big_storage.unformed": "Not built. The box must be closed, hollow and made of storage walls or glass.",
        f"{MOD}.big_storage.size": "Room inside",
        f"{MOD}.big_storage.will_hold": "Holds {capacity} things",
        f"{MOD}.big_storage.preview": "Show where the walls go",
        f"{MOD}.big_storage.put": "Put in everything it already has",
        f"{MOD}.big_storage.take": "Click to take a stack",
        f"{MOD}.big_storage.not_empty": "The storage is not empty. Take the things out first.",
        f"{MOD}.filter_usage": "Usage: /nl_filter x y z [item]  (no item clears the filter)",
    },
    "nb": {
        f"itemcat.{MOD}.logistics": "Logistikk",
        f"{MOD}.filter_set": "Filter satt: bare {item} slipper gjennom",
        f"{MOD}.filter_cleared": "Filter fjernet: alt slipper gjennom",
        f"{MOD}.filter_hint": "Høyreklikk med en gjenstand i hånden for å filtrere på den; med tom hånd fjernes filteret",
        f"{MOD}.no_filter_here": "Denne blokka har ikke filter",
        f"{MOD}.valve_open": "Stengekranen er åpen",
        f"{MOD}.valve_closed": "Stengekranen er stengt",
        f"{MOD}.terminal.page_order": "Varer",
        f"{MOD}.terminal.page_keep": "Hold fylt",
        f"{MOD}.terminal.page_routes": "Ruter",
        f"{MOD}.terminal.search": "Søk",
        f"{MOD}.terminal.empty": "Ingenting her ennå. Sett et lager i det samme rørnettet, eller en håndverksbenk som kan en oppskrift.",
        f"{MOD}.terminal.order_help": "Klikk på en vare og velg hvor mange. Grønt hjørne: den kan lages.",
        f"{MOD}.terminal.ready": "Klar (klikk for å ta)",
        f"{MOD}.terminal.own_state": "Har egen tilstand",
        f"{MOD}.terminal.on_the_way": "På vei",
        f"{MOD}.terminal.wait_no_stock": "Venter: tomt på lager",
        f"{MOD}.terminal.wait_no_room": "Venter: terminalen er full",
        f"{MOD}.terminal.wait_not_connected": "Venter: ingen vei hit (en sorterer eller et bånd stopper)",
        f"{MOD}.terminal.wait_unloaded": "Venter: for langt unna",
        f"{MOD}.terminal.wait_no_capacity": "Venter: nettet er opptatt",
        f"{MOD}.terminal.wait_other": "Kan ikke bestilles nå",
        f"{MOD}.terminal.keep_help": "Terminalen og kistene inntil holdes på antallet du velger. Klikk på en vare nederst for å legge den til, og på en i lista for å slutte.",
        f"{MOD}.terminal.keep_held": "Legg til varen du holdt",
        f"{MOD}.terminal.keep_full": "Terminalen kan holde åtte slag fylt",
        f"{MOD}.terminal.routes_help": "Velg hvor varene går først. Klikk på en blokk for å endre den.",
        f"{MOD}.terminal.no_routes": "Ingen kasser, uttrekkere, innsettere eller sorterere i nettet",
        f"{MOD}.terminal.route": "{name} ({x}, {y}, {z})",
        f"{MOD}.terminal.route_note": "Prioritet {priority}, {filter} i filteret",
        f"{MOD}.terminal.priority": "Prioritet",
        f"{MOD}.terminal.priority_help": "Varene går til høyeste prioritet først. En kasse henter også fra kasser med lavere prioritet.",
        f"{MOD}.terminal.filter_help": "Klikk på varer for å slippe bare dem gjennom. Tomt filter: alt slipper gjennom.",
        f"{MOD}.terminal.in_filter": "I filteret",
        f"{MOD}.terminal.filter_full": "Filteret er fullt (24)",
        f"{MOD}.terminal.protected": "Blokka er beskyttet",
        f"{MOD}.terminal.busy": "På vei (klikk for å stoppe) og klart (klikk for å ta)",
        f"{MOD}.terminal.can_make": "Kan lages",
        f"{MOD}.terminal.too_many": "{n} av {all} slag får ikke plass i lista. Søket finner alle.",
        f"{MOD}.terminal.find": "Søk i hele lageret",
        f"{MOD}.terminal.find_back": "Tilbake til lista",
        f"{MOD}.terminal.none": "Det ligger ikke på lager, og ingen benk kan lage det",
        f"{MOD}.terminal.job_fetching": "Henter ingredienser",
        f"{MOD}.terminal.job_working": "Lages nå",
        f"{MOD}.terminal.job_waits": "Venter på ingredienser",
        f"{MOD}.pick.title": "Hvor mange?",
        f"{MOD}.pick.keep_title": "Hold hvor mange fylt?",
        f"{MOD}.pick.stock": "{n} på lager",
        f"{MOD}.pick.stock_and_make": "{n} på lager. Kan lages.",
        f"{MOD}.pick.short": "Bare {n} på lager. Du får dem.",
        f"{MOD}.pick.fetch": "Alt ligger på lager.",
        f"{MOD}.pick.no_bench": "Ingen benk på nettet kan lage dette",
        f"{MOD}.pick.plan_ok": "Alt er på plass. Dette skjer:",
        f"{MOD}.pick.plan_missing": "Noe mangler",
        f"{MOD}.pick.busy": "Terminalen kan ikke ta imot flere jobber nå",
        f"{MOD}.pick.missing": "Mangler: har {have} av {need}",
        f"{MOD}.pick.from_storage": "Fra lageret",
        f"{MOD}.pick.on_the_way": "Lages på veien",
        f"{MOD}.pick.result": "Lages",
        f"{MOD}.pick.order": "Bestill",
        f"{MOD}.pick.keep": "Hold fylt",
        f"{MOD}.pick.keep_help": "Terminalen henter eller lager mer når det blir færre.",
        f"{MOD}.terminal.back": "Tilbake",
        f"{MOD}.bench.knows": "Kan {n} av {max} oppskrifter (klikk for å glemme)",
        f"{MOD}.bench.knows_none": "Klikk på en oppskrift for å lære den bort til benken. Den får ingrediensene gjennom rørene når du bestiller fra en terminal.",
        f"{MOD}.bench.from": "Oppskrifter fra",
        f"{MOD}.bench.held": "Varen du holdt",
        f"{MOD}.bench.base": "TerraNovix",
        f"{MOD}.bench.furnace": "Ovnen ved siden av",
        f"{MOD}.bench.full": "Benken kan {max} oppskrifter. Klikk på en den kan for å glemme den.",
        f"{MOD}.bench.locked": "Du har ikke låst opp denne oppskriften ennå",
        f"{MOD}.big_tank.empty": "Tom",
        f"{MOD}.big_tank.amount": "{amount} av {capacity} m³",
        f"{MOD}.big_tank.gauge": "{amount}\n/ {capacity}\nm³",
        f"{MOD}.big_tank.ports": "Porter: {n}",
        f"{MOD}.big_tank.unformed": "Ikke bygget. Boksen må være lukket, hul og laget av tankvegger og porter.",
        f"{MOD}.big_tank.kept": "{amount} m³ venter her til tanken er hel igjen",
        f"{MOD}.big_tank.size": "Rom inni",
        f"{MOD}.big_tank.will_hold": "Rommer {capacity} m³",
        f"{MOD}.big_tank.preview": "Vis hvor veggene skal stå",
        f"{MOD}.big_tank.drain": "Kast innholdet",
        f"{MOD}.big_tank.not_empty": "Tanken er ikke tom. Pump den ut eller kast innholdet først.",
        f"{MOD}.drawer.full": "Ikke plass til det",
        f"{MOD}.drawer.has_upgrade": "Denne oppgraderingen står i fra før",
        f"{MOD}.drawer.too_full": "Ta ut noe først: den mindre oppgraderingen har ikke plass til alt",
        f"{MOD}.drawer.upgraded": "Nå er det plass til {n} av hvert slag",
        f"{MOD}.drawer.in_use": "En bestilling henter herfra. Prøv igjen om litt.",
        f"{MOD}.drawer.too_much": "For mye i den til å bryte den. Tøm den til 40 stabler eller mindre først.",
        f"{MOD}.big_storage.gauge": "{percent} %\n{amount}\n{kinds} slag",
        f"{MOD}.big_storage.amount": "{amount} av {capacity} ting",
        f"{MOD}.big_storage.kinds": "{n} av {max} slag",
        f"{MOD}.big_storage.unformed": "Ikke bygget. Boksen må være lukket, hul og laget av lagervegger eller glass.",
        f"{MOD}.big_storage.size": "Rom inni",
        f"{MOD}.big_storage.will_hold": "Rommer {capacity} ting",
        f"{MOD}.big_storage.preview": "Vis hvor veggene skal stå",
        f"{MOD}.big_storage.put": "Legg inn alt den har fra før",
        f"{MOD}.big_storage.take": "Klikk for å ta en stabel",
        f"{MOD}.big_storage.not_empty": "Lageret er ikke tomt. Ta ut tingene først.",
        f"{MOD}.filter_usage": "Bruk: /nl_filter x y z [gjenstand]  (uten gjenstand fjernes filteret)",
    },
}

def write(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

def main():
    blocks = []
    for bid, extra, en, nb, color in BLOCKS:
        b = {"id": f"{MOD}:{bid}", "hardness": 1.5, "tool": "pickaxe", "tier": 0, "category": CAT, "sound": "stone", "color": color}
        b.update(extra)
        blocks.append(b)
        LANG["en"][f"block.{MOD}.{bid}"] = en
        LANG["nb"][f"block.{MOD}.{bid}"] = nb
    write(SRC / "blocks.json", {"blocks": blocks})
    items = []
    for iid, en, nb, color in ITEMS:
        items.append({"id": f"{MOD}:{iid}", "color": color, "category": CAT, "texture": f"{MOD}:{iid}", "stack": 16})
        LANG["en"][f"item.{MOD}.{iid}"] = en
        LANG["nb"][f"item.{MOD}.{iid}"] = nb
    write(SRC / "items.json", {"items": items})
    write(SRC / "categories.json", {"categories": [{"id": CAT, "icon": f"{MOD}:vacuum_pipe", "order": 77}]})
    recipes = []
    for rid, n, ing in RECIPES:
        recipes.append({"id": f"{MOD}:{rid}", "type": "process", "station": "base:workbench", "ingredients": ing, "result": r(f"{MOD}:{rid}", n)})
    # Rutenettet (punkt 889): tools/rutenett.json har det som skiller seg fra tabellen over (type, mønster, antall). null fjerner et felt.
    GRID = json.loads((Path(__file__).parent / "rutenett.json").read_text(encoding="utf-8"))
    for _r in recipes:
        _r.update(GRID.get(_r["id"], {}))
        for _k in [k for k in _r if _r[k] is None]: del _r[_k]
    write(SRC / "recipes.json", {"recipes": recipes})
    (SRC / "lang").mkdir(exist_ok=True)
    for lang, d in LANG.items():
        write(SRC / "lang" / f"{lang}.json", {"strings": d})
    # Placeholder textures (64x64): a colour with a simple pattern so each block is told apart. Never overwrites.
    from PIL import Image, ImageDraw
    tex = SRC / "textures" / MOD / "blocks"
    tex.mkdir(parents=True, exist_ok=True)
    def make(name, color, kind="plain"):
        p = tex / f"{name}.png"
        if p.exists(): return
        im = Image.new("RGB", (64, 64), color)
        d = ImageDraw.Draw(im)
        dark = tuple(max(0, c - 50) for c in Image.new("RGB", (1, 1), color).getpixel((0, 0)))
        d.rectangle([0, 0, 63, 63], outline=dark, width=3)
        if kind == "arrow":
            d.polygon([(32, 8), (50, 34), (38, 34), (38, 56), (26, 56), (26, 34), (14, 34)], fill=(230, 230, 230))
        elif kind == "stripes":
            for y in range(6, 60, 10): d.rectangle([4, y, 59, y + 4], fill=dark)
        elif kind == "ring":
            d.ellipse([14, 14, 49, 49], outline=(230, 230, 230), width=4)
        im.save(p)
    # Drawer fronts: a frame and a dark hollow for each kind (the game draws the thing in the middle of it).
    def wood(name, holes, plank="#a9793f"):
        p = tex / f"{name}.png"
        if p.exists(): return
        im = Image.new("RGB", (64, 64), plank)
        d = ImageDraw.Draw(im)
        for y in range(15, 64, 16): d.line([(0, y), (63, y)], fill="#8a5f2e")
        d.rectangle([0, 0, 63, 63], outline="#6d4822", width=3)
        for h in holes: d.rectangle(h, fill="#7c5529", outline="#5a3a1a", width=2)
        im.save(p)
    wood("drawer_side", [])
    wood("drawer_1_front", [[6, 6, 57, 57]])
    wood("drawer_2_front", [[6, 5, 57, 29], [6, 34, 57, 58]])
    wood("drawer_4_front", [[5, 5, 29, 29], [34, 5, 58, 29], [5, 34, 29, 58], [34, 34, 58, 58]])
    wood("barrel", [[0, 8, 63, 12], [0, 51, 63, 55]], "#8f5f33")
    def panel(name, color, draw):
        p = tex / f"{name}.png"
        if p.exists(): return
        im = Image.new("RGB", (64, 64), color)
        d = ImageDraw.Draw(im)
        shade = lambda k: tuple(max(0, min(255, c + k)) for c in Image.new("RGB", (1, 1), color).getpixel((0, 0)))
        draw(d, shade)
        d.rectangle([0, 0, 63, 63], outline=shade(-60), width=2)
        im.save(p)
    def chest(d, shade): # corner fittings, the lid and a lock
        d.rectangle([0, 0, 63, 20], fill=shade(18))
        d.rectangle([0, 20, 63, 23], fill=shade(-60))
        for x in (0, 52): d.rectangle([x, 0, x + 11, 63], fill=shade(-28), outline=shade(-60))
        d.rectangle([26, 15, 37, 31], fill="#d9b34a", outline="#6b5215", width=2)
        d.rectangle([30, 22, 33, 27], fill="#3a2c0c")
    panel("steel_chest", "#7a858f", chest)
    panel("titanium_chest", "#a9b4c4", chest)
    def ribs(d, shade): # like a freight container
        for x in range(4, 60, 14): d.rectangle([x, 5, x + 6, 58], fill=shade(-22)), d.line([(x + 7, 5), (x + 7, 58)], fill=shade(25), width=2)
        d.rectangle([0, 0, 63, 5], fill=shade(-40)), d.rectangle([0, 58, 63, 63], fill=shade(-40))
    def bench_side(d, shade): # drawers under a wooden top
        d.rectangle([0, 0, 63, 12], fill="#a9793f"), d.line([(0, 13), (63, 13)], fill=shade(-50), width=2)
        for y in (18, 40): d.rectangle([7, y, 56, y + 17], fill=shade(14), outline=shade(-45), width=2), d.rectangle([26, y + 7, 37, y + 10], fill="#c9ced3")
    def bench_top(d, shade): # a three by three grid
        for x in (13, 26, 39):
            for y in (13, 26, 39): d.rectangle([x, y, x + 11, y + 11], fill=shade(-45), outline=shade(-75))
    panel("crafting_bench", "#5a4a38", bench_side)
    panel("crafting_bench_top", "#a9793f", bench_top)
    panel("storage_wall", "#5f7f8c", ribs)
    panel("storage_controller", "#46606b", lambda d, shade: (d.rectangle([5, 3, 58, 60], fill="#171d22", outline=shade(50), width=2)))
    def hub(d, shade):
        d.rectangle([5, 5, 58, 58], fill=shade(-30), outline=shade(30), width=2)
        for x in (12, 35):
            for y in (12, 35): d.rectangle([x, y, x + 17, y + 17], fill="#a9793f", outline="#5a3a1a", width=2)
        d.ellipse([26, 26, 37, 37], fill="#5fd0a0", outline="#1d4a38", width=2)
    panel("drawer_controller", "#5d6f7d", hub)
    (SRC / "textures" / MOD / "items").mkdir(parents=True, exist_ok=True)
    for i, (iid, en, nb, color) in enumerate(ITEMS):
        p = SRC / "textures" / MOD / "items" / f"{iid}.png"
        if p.exists(): continue
        im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        d.rectangle([10, 10, 53, 53], fill=color, outline="#2f3740", width=3)
        for k in range(i + 1): d.polygon([(32, 14 + k * 11), (46, 25 + k * 11), (18, 25 + k * 11)], fill="#f2c14e")
        im.save(p)
    p = tex / "vacuum_pipe.png"
    if not p.exists():
        g = Image.new("RGBA", (64, 64), (200, 225, 240, 14))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(120, 140, 155, 230), width=4)
        dg.line([(10, 54), (54, 10)], fill=(255, 255, 255, 36), width=3)
        g.save(p)
    for bid, extra, en, nb, color in BLOCKS:
        for t in set(extra.get("textures", {}).values()):
            name = t.split(":")[1]
            kind = "arrow" if name.endswith("front") else "stripes" if name.startswith("belt") else "ring" if name in ("extractor", "inserter", "sorter") else "plain"
            make(name, color, kind)
    make("belt_fast_top", "#5a3a2c", "stripes")
    make("intake_bottom", "#1f3a5a", "ring")
    p = tex / "gas_pipe.png" # glass-like too (API 1.179): the gas inside is drawn through it
    if not p.exists() or Image.open(p).mode != "RGBA":
        g = Image.new("RGBA", (64, 64), (225, 215, 150, 90))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(150, 135, 50, 235), width=4)
        dg.line([(10, 54), (54, 10)], fill=(255, 255, 255, 36), width=3)
        g.save(p)
    p = tex / "fluid_pipe.png"
    if not p.exists() or Image.open(p).mode != "RGBA":
        g = Image.new("RGBA", (64, 64), (150, 200, 235, 80))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(60, 100, 140, 230), width=4)
        dg.line([(10, 54), (54, 10)], fill=(255, 255, 255, 36), width=3)
        g.save(p)
    p = tex / "tank.png"
    if not p.exists() or Image.open(p).mode != "RGBA":
        g = Image.new("RGBA", (64, 64), (190, 225, 240, 50))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(90, 95, 100, 255), width=5)
        g.save(p)
    make("belt_top", "#3c3c3c", "stripes")

if __name__ == "__main__":
    main()
