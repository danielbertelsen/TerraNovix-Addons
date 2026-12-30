#!/usr/bin/env python3
"""Hva bildetiden går til (punkt 771): scenen «alt» (alle addons, mye last), hver effekt av for seg, tegnepassene og flyturer.
    python tools/benchmark/bench.py bygg alt --innbyggere 200 --core <TerraNovix>
    python tools/benchmark/deler.py --core <TerraNovix> --ut <mappe> [--bare A1 C1] [--vis]
Verdenen er den samme når hver del starter. En del som har resultat.json fra før, hoppes over, så kjøringen kan fortsettes."""
import argparse
import json
import shutil
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

import bench
import scener

HD, FULL_HD, UHD = [1600, 900], [1920, 1080], [3840, 2160]
AMD = ["--gpu-index", "1"]
G = scener.GROUND

SHADER = {"clouds": 2, "mountain_shadows": True, "sun_rays": True, "water_land_reflections": True}  # alt på
STANDARD = {"clouds": 1, "water_land_reflections": False}  # det menyen har som standard, der det er lavere enn SHADER
OFF = {"shadows": 0, "ssao": False, "glow": False, "color_grading": False, "antialiasing": 0, "sun_rays": False, "mountain_shadows": False,
       "water_reflections": False, "water_land_reflections": False, "water_quality": 0, "clouds": 0,
       "normal_maps": False, "foliage_sway": False}
EFFECTS = [{"name": "grunn"}] + [{"name": "uten_" + k, "set": {k: v}} for k, v in OFF.items()] + [
    {"name": "vann_normal", "set": {"water_quality": 1}}, {"name": "skygge_lav", "set": {"shadow_quality": 0}},
    {"name": "skygge_hoy", "set": {"shadow_quality": 2}}, {"name": "skala_75", "set": {"render_scale": 75}},
    {"name": "standard", "set": STANDARD}, {"name": "alt_av", "set": OFF}, {"name": "uten_3d", "no_3d": True}]
# Det som ikke har en innstilling: [materiale, tekst i shaderen, ny tekst], og kall mot main.gd med det som setter det tilbake
MIRROR = "mix(mirror_clouds(sky_col, high, world_pos.xz, high_spread), land.rgb, land.a)"
LAND_OPEN = "v_form = away_from < 300.0 ? 1.0 :"
INSIDE = [
    {"name": "vann_uten_mipkjede", "code": [["water", "repeat_disable, filter_linear_mipmap;", "repeat_disable, filter_linear;"]]},
    {"name": "vann_uten_skyspeil", "code": [["water", MIRROR, "mix(sky_col, land.rgb, land.a)"]]},
    {"name": "vann_uten_brytning", "code": [["water", "#define REFRACT", ""]]},
    {"name": "blokk_uten_landoppslag", "code": [[m, LAND_OPEN, "v_form = true ? 1.0 :"] for m in ("block", "solid")]},
    {"name": "himmel_8_steg", "code": [["sky", "cloud_wind * cloud_time, 12,", "cloud_wind * cloud_time, 8,"]]},
    {"name": "fjernland_uten_stoy", "code": [[m, "fine * (textureGrad", "0.0 * (textureGrad"] for m in ("far", "far_open")]
     + [[m, "broad * (textureGrad", "0.0 * (textureGrad"] for m in ("far", "far_open")]},
    {"name": "skyggekart_1024", "run": ["RS.directional_shadow_atlas_set_size(1024, true)"], "undo": ["RS.directional_shadow_atlas_set_size(2048, true)"]},
    {"name": "skygge_ett_lag", "run": ["day_night._light.set('directional_shadow_mode', 0)"], "undo": ["day_night._light.set('directional_shadow_mode', 1)"]}]
WEATHER = [{"name": "regn", "weather": "precipitation"}]
# Endrer hva som er lastet eller meshet, så hver av dem venter på ro
LAND = [{"name": n, "set": s, "reload": True} for n, s in [
    ("grunn", {}), ("syn_8", {"view_distance": 8}), ("syn_24", {"view_distance": 24}), ("uten_fjernland", {"far_land": 0}),
    ("fjernland_lav", {"far_detail": -1}), ("fjernland_hoy", {"far_detail": 1}), ("uten_gress", {"grass_detail": 0}),
    ("gress_langt", {"grass_detail": 2}),
    ("uten_avrunding", {"rounded": False}), ("figurer_lav", {"mob_detail": 0})]]
# Lav (AMD): én ting PÅ om gangen, så vi ser hva Lav har råd til
LOW = [{"name": "lav"}] + [{"name": "med_" + k, "set": {k: v}} for k, v in {
    "shadows": 1, "ssao": True, "glow": True, "antialiasing": 1, "clouds": 1, "water_quality": 1, "water_reflections": True, "render_scale": 100}.items()] + [
    {"name": "uten_3d", "no_3d": True}]

# Resten av grafikkmenyen, for å se hvilke valg som er verdt en plass der. Bare tall i en shader (fog, edge_radius) er ikke med
REST = {"shadow_distance": 1, "particles": 0, "fx_lights": 8, "edge_style": 1,
        "detail_distance": 0, "mob_distance": 192}
# Det Lav har på i dag, av, og det Lav ikke tilbys, på
REST_LOW = dict(REST, particles=0, color_grading=False, normal_maps=False, foliage_sway=False, rounded=False,
                far_land=0, grass_detail=1, mountain_shadows=True, sun_rays=True, underwater=2)

# Hva blokkshaderen koster, bit for bit
LAND_CODE = [{"name": n, "code": [[m, old, new] for m in ("block", "solid")]} for n, old, new in [
    ("uten_anisotropi", "sampler2DArray blocks : source_color, filter_linear_mipmap_anisotropic", "sampler2DArray blocks : source_color, filter_linear_mipmap"),
    ("uten_korn", "land_grain(ALBEDO, floor(v_world - v_wn * 0.02), v_world, gx, gy, 1.0 - v_emit)", "ALBEDO"),
    ("uten_dis", "if (mist_density > 0.0)", "if (false)"),
    ("enkelt_lys", "shader_type spatial;", "shader_type spatial;\nrender_mode diffuse_lambert, specular_disabled;")]]

# Hvorfor skogen er dyrest: uten hull (skjermkortet kan hoppe over skjulte piksler igjen), og få piksler (resten er trekanter)
HOLES = [["block", "discard;", ";"], ["block", "ALPHA = t.a;\n\t\tALPHA_SCISSOR_THRESHOLD = alpha_cut;", ""]]
FOREST = [{"name": "uten_hull", "code": HOLES}, {"name": "skala_50", "set": {"render_scale": 50}},
          {"name": "uten_hull_skala_50", "code": HOLES, "set": {"render_scale": 50}}]


def each(values):
    return [{"name": "grunn"}] + [{"name": k + "_" + str(v).lower(), "set": {k: v}, "reload": True} for k, v in values.items()]


SHOTS = [{"tag": "gate", "from": [8.5, G + 2, -31], "at": [2, G + 3, 0]},
         {"tag": "by", "from": [-45, G + 26, -60], "at": [5, G, 10]},
         {"tag": "havn", "from": [-84, G + 5, 150], "at": [0, G, 165]},
         {"tag": "utsikt", "from": [0, G + 45, 60], "at": [600, G + 10, 500]},
         {"tag": "skog", "forest": True}]  # lavt mellom trær: løv og gress oppå hverandre
LAKE = {"create": {"seed": 373866636, "rules": scener.RULES}, "stand": [264, 137.5, -1412]}
LAKE_SHOTS = [{"tag": "innsjo", "lake": 3.5}, {"tag": "under_vann", "lake": -2.5}]  # skriptet finner vannet
WILD = {"create": {"seed": 878579719, "rules": dict(scener.RULES, mobs_passive=True)}}  # der hakket på nesten ett sekund ble funnet (758)
CENTER = [0.5, G + 40, -20.5]
VIEW = {"view_distance": 16, "show_fps": False}
MOBS = [m["id"] for f in sorted(scener.ADDONS.glob("*/src/mobs.json")) for d in [json.loads(f.read_text(encoding="utf-8"))]
        for m in (d["mobs"] if isinstance(d, dict) else d) if m.get("id", "").startswith("nordic_")]


def flights(**more):
    """Stå i byen, og fly ut av den to veier over land som ikke er lastet."""
    return [dict({"tag": "by_snu", "from": CENTER, "turn": True, "seconds": 40}, **more),
            dict({"tag": "ost", "from": CENTER, "dir": [1, 0, 0], "speed": 60, "seconds": 20}, **more),
            dict({"tag": "nord", "from": CENTER, "dir": [0, 0, -1], "speed": 60, "seconds": 20}, **more)]


def plan():
    """del -> (spec, argumenter til Godot). Uten «create» er det verdenen «alt»."""
    shader, low = dict(VIEW, **SHADER), dict(low_settings(), **dict(VIEW, view_distance=8))
    p = {}
    # B først: den sier per kamera om det er CPU-en eller skjermkortet som bestemmer
    for size, tag in ((FULL_HD, "_1080p"), (UHD, "_4k")):
        short = {"size": size, "settings": shader, "passes": True, "rounds": 1, "seconds": 6, "variants": [EFFECTS[0], next(v for v in EFFECTS if v["name"] == "standard")]}
        p["B1" + tag] = (dict(short, shots=SHOTS), [])
        p["B2" + tag] = (dict(short, shots=LAKE_SHOTS, **LAKE), [])
    p["A1_4k"] = ({"size": UHD, "settings": shader, "shots": SHOTS, "variants": EFFECTS + INSIDE + WEATHER}, [])
    p["A2_4k"] = (dict(LAKE, size=UHD, settings=shader, shots=LAKE_SHOTS, variants=EFFECTS + INSIDE), [])
    p["A3_4k"] = ({"size": UHD, "settings": shader, "shots": [SHOTS[1], SHOTS[4]], "variants": LAND}, [])
    p["A4_amd"] = ({"size": HD, "settings": low, "shots": SHOTS, "variants": LOW}, AMD)
    p["B4_amd"] = ({"size": HD, "settings": low, "shots": SHOTS, "variants": LOW[:1], "passes": True, "rounds": 1, "seconds": 6}, AMD)
    p["C1_standard"] = ({"size": FULL_HD, "settings": VIEW, "flights": flights(rounds=2)}, [])
    p["C1_shader"] = ({"size": FULL_HD, "settings": shader, "flights": flights(rounds=2)}, [])
    p["C2_skript"] = ({"size": FULL_HD, "settings": shader, "flights": flights(probe=True)}, [])
    p["C3_amd"] = ({"size": HD, "settings": low, "flights": flights(rounds=2)}, AMD)
    p["C3_amd_uten_fjernland"] = ({"size": HD, "settings": dict(low, far_land=0), "flights": flights()[1:]}, AMD)
    # Første tur lager landet, den andre leser det fra disk
    long = {"tag": "lang", "dir": [1, 0, 0], "speed": 60, "seconds": 90}
    p["C4_lang"] = (dict(WILD, size=FULL_HD, settings=shader, flights=[dict(long, rounds=2)]), [])
    p["C4_lang_skript"] = (dict(WILD, size=FULL_HD, settings=shader, flights=[dict(long, probe=True)]), [])
    p["C5_lang_amd"] = (dict(WILD, size=HD, settings=low, flights=[long]), AMD)
    show = [[2 + 1.5 * i, "summon %s {foran}" % m] for i, m in enumerate(MOBS)]
    figures = {"tag": "figurer", "from": [0.5, G + 3, -45], "seconds": 5 + 1.5 * len(show), "rounds": 2, "commands": show}  # i runde 2 er alle vist før
    booms = {"tag": "smell", "from": [150, G + 40, 0], "dir": [1, 0, 0], "speed": 12, "seconds": 125, "pitch": -60,
             "commands": [[3 + 15 * i, "boom 64 4000"] for i in range(8)]}
    for tag, size, settings, extra in (("", FULL_HD, shader, []), ("_amd", HD, low, AMD)):
        p["D1_figurer" + tag] = ({"size": size, "settings": settings, "flights": [figures]}, extra)
        p["D2_smell" + tag] = ({"size": size, "settings": settings, "flights": [booms]}, extra)
        p["D3_skript" + tag] = ({"size": size, "settings": settings, "flights": [dict(figures, probe=True), dict(booms, probe=True)]}, extra)
    few = [SHOTS[0], SHOTS[1], SHOTS[4]]
    p["E1_4k"] = ({"size": UHD, "settings": shader, "shots": few, "variants": each(REST)}, [])
    p["E2_4k"] = (dict(LAKE, size=UHD, settings=shader, shots=LAKE_SHOTS, variants=each({"underwater": 0})), [])
    p["E3_amd"] = ({"size": HD, "settings": low, "shots": few, "variants": each(REST_LOW)}, AMD)
    p["F1_4k"] = ({"size": UHD, "settings": shader, "shots": SHOTS, "variants": EFFECTS[:1] + LAND_CODE}, [])
    p["F2_amd"] = ({"size": HD, "settings": low, "shots": SHOTS, "variants": LOW[:1] + LAND_CODE}, AMD)
    # Uten dybdepass faller SSAO bort, så den måles bare på Lav. Godot leser valget når programmene lages, så det må stå fra start
    p["F3_amd_uten_dybdepass"] = ({"size": HD, "settings": low, "shots": SHOTS, "variants": LOW[:1], "project": "[rendering]\ndriver/depth_prepass/enable=false\n"}, AMD)
    p["G1_4k"] = ({"size": UHD, "settings": shader, "shots": few, "variants": EFFECTS[:1] + FOREST, "passes": True}, [])
    p["G2_amd"] = ({"size": HD, "settings": low, "shots": few, "variants": LOW[:1] + FOREST, "passes": True}, AMD)
    up = lambda scales: [{"name": f"{n}_{s}", "set": {"render_scale": s, "upscaling": k}} for s in scales for k, n in enumerate(("enkel", "fsr1", "fsr2"))]
    full = [{"name": "full", "set": {"render_scale": 100}}]
    p["H1_4k"] = ({"size": UHD, "settings": shader, "shots": few, "variants": full + up((65, 50)), "moving": True}, [])
    p["H2_4k"] = (dict(LAKE, size=UHD, settings=shader, shots=LAKE_SHOTS[:1], variants=full + up((65, 50)), moving=True), [])
    p["H3_1080p"] = ({"size": FULL_HD, "settings": shader, "shots": few, "variants": full + up((65,)), "moving": True}, [])
    p["H4_amd"] = ({"size": HD, "settings": low, "shots": few, "variants": full + up((75, 50)), "moving": True}, AMD)
    # Runde 2: små gevinster, så alle variantene måles fem ganger om hverandre, med tid per tegnepass
    prio = lambda n: "world.solid_material.set_render_priority(%d)" % n
    glow = "RS.environment_glow_set_use_bicubic_upscale(%s)"
    small = [EFFECTS[0], {"name": "glod_linear", "run": [glow % "false"], "undo": [glow % "true"]}, {"name": "hele_forst", "run": [prio(-1)], "undo": [prio(0)]},
             {"name": "hele_sist", "run": [prio(2)], "undo": [prio(0)]}]  # den siste er feil vei med vilje: er den lik grunn, er rekkefølgen slik i dag
    many = {"size": UHD, "settings": shader, "passes": True, "rounds": 5, "all_rounds": True, "seconds": 6}
    p["I1_4k"] = (dict(many, shots=SHOTS, variants=small), [])
    p["I2_4k"] = (dict(many, **LAKE, shots=LAKE_SHOTS, variants=small), [])
    p["I3_4k_natt"] = ({"size": UHD, "settings": shader, "shots": [dict(SHOTS[0], tag="gate_natt", hour=23)], "variants": small[:2], "moving": True, "passes": True}, [])
    for turn in "ab":  # terskelen leses ved start
        for v in ("0.05", "0.1"):
            p["I4_4k_kant_%s_%s" % (v, turn)] = (dict(many, rounds=2, shots=few, variants=EFFECTS[:1], moving=True,
                                                      project="[rendering]\nanti_aliasing/quality/smaa_edge_detection_threshold=%s\n" % v), [])
    return p


CORE = Path()


def debugger():
    """Godot gir tid per tegnepass bare når en feilsøker lytter. Denne tar imot og kaster alt."""
    s = socket.create_server(("127.0.0.1", 0))

    def listen():
        c = s.accept()[0]
        while c.recv(1 << 16):
            pass
    threading.Thread(target=listen, daemon=True).start()
    return ["--remote-debug", "tcp://127.0.0.1:%d" % s.getsockname()[1]]


def low_settings():
    """Nivået Lav: «low» i game/data/settings.json."""
    out, todo = {}, [json.loads((CORE / "game" / "data" / "settings.json").read_text(encoding="utf-8"))]
    while todo:
        x = todo.pop()
        if isinstance(x, dict) and "id" in x and "low" in x:
            out[x["id"]] = x["low"]
        todo += list(x.values()) if isinstance(x, dict) else x if isinstance(x, list) else []
    return out


def main():
    global CORE
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--core", type=Path, required=True)
    ap.add_argument("--ut", type=Path, required=True)
    ap.add_argument("--verden", type=Path, default=bench.HERE / "ut", help="der bench.py la alt.zip og alt.json")
    ap.add_argument("--godot")
    ap.add_argument("--bare", nargs="*", help="bare delene som begynner slik")
    ap.add_argument("--sek", type=float, help="kort prøve: så mange sekunder per måling")
    ap.add_argument("--liten", action="store_true", help="kort prøve: vindu på 640x360, synsvidde 5 og uten fjernland")
    ap.add_argument("--vis", action="store_true", help="skriv bare navnene på delene")
    a = ap.parse_args()
    CORE, a.ut = a.core.resolve(), a.ut.resolve()
    parts = {k: v for k, v in plan().items() if not a.bare or any(k.startswith(b) for b in a.bare)}
    if a.vis:
        sys.exit(print("\n".join(parts)))
    manifest = json.loads((a.verden / "alt.json").read_text(encoding="utf-8"))
    world = manifest["measure"]["world"]
    # Én brukermappe for alle delene: Godots lager av skjermkortprogrammer er kaldt i den første og varmt etterpå, som hos en spiller
    home = bench.Home(CORE, manifest["mods"], manifest.get("edits", ()))
    for key, (spec, extra) in parts.items():
        out = a.ut / key
        if (out / "resultat.json").exists():
            print(key, "finnes")
            continue
        out.mkdir(parents=True, exist_ok=True)
        shutil.rmtree(home.user / "worlds", ignore_errors=True)
        shutil.unpack_archive(a.verden / "alt.zip", home.user / "worlds" / world)
        spec = dict(spec, name=key) if "create" in spec else dict({"world": world, "stand": CENTER}, name=key, **spec)
        if a.liten:
            spec.update(size=[640, 360], settings=dict(spec["settings"], view_distance=5, far_land=0))
        if a.sek:
            spec["seconds"] = a.sek
            spec["flights"] = [dict(f, seconds=a.sek) for f in spec.get("flights", [])]
        if spec.get("passes"):
            extra = extra + debugger()
        (out / "spec.json").write_text(json.dumps(spec, indent=1), encoding="utf-8")
        start, log = time.time(), out / "logg.txt"
        override = CORE / "game/override.cfg"  # Godot leser den ved start
        if spec.get("project"):
            with open(override, "x", encoding="utf-8") as f:  # «x»: aldri over en som finnes
                f.write(spec["project"])
        with open(log, "w", encoding="utf-8") as f:
            try:
                code = subprocess.run([bench.find_godot(a.godot), "--path", str(CORE / "game"), *extra, "--script", str(bench.HERE / "maal_deler.gd"), "--",
                                       "--spec", str(out / "spec.json"), "--ut", str(out), "--innstillingsfil", "user://bench.cfg"],
                                      env=home.env, stdout=f, stderr=subprocess.STDOUT, timeout=3600).returncode
            except subprocess.TimeoutExpired:
                code = -1
            finally:
                if spec.get("project"):
                    override.unlink()
        server_log = home.user / "logs" / "serverprosess.log"
        if server_log.exists():
            shutil.copy(server_log, out / "serverprosess.log")
        bad = [l for f in (log, out / "serverprosess.log") if f.exists() for l in bench.problems(f)]
        if server_log.exists(): # uten alle addonene er tallene for en annen verden
            bad = [l for l in server_log.read_text(encoding="utf-8", errors="replace").splitlines() if "could not be loaded" in l] + bad
        print("%s: %.0f min, %s%s" % (key, (time.time() - start) / 60, "ferdig" if (out / "resultat.json").exists() else "INGEN RESULTATER, kode %d" % code,
                                      "".join("\n  " + l for l in bad[:5])), flush=True)
    home.close()


if __name__ == "__main__":
    main()
