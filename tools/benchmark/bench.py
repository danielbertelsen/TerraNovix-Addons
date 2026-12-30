#!/usr/bin/env python3
"""TerraNovix-benchmarken (punkt 620 og 621): bygger en fast testverden og måler den. Se README.md.
    python bench.py bygg by --core C:/TerraNovix
    python bench.py kjor by --core C:/TerraNovix
Alt skjer i en egen brukermappe, så verdener, innstillinger og addons på maskinen røres ikke."""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import scener

HERE = Path(__file__).resolve().parent
ADDONS = HERE.parents[1] / "addons"
PORT = 24640


def find_godot(given):
    for c in (given, os.environ.get("GODOT"), shutil.which("godot"),
              os.path.expandvars(r"%LOCALAPPDATA%\Microsoft\WinGet\Links\godot_console.exe"), "/tmp/gd/Godot_v4.5-stable_linux.x86_64"):
        if c and Path(c).exists():
            return str(c)
    sys.exit("Fant ikke Godot: gi --godot")


class Home:
    """En midlertidig brukermappe for Godot med addonene i."""

    def __init__(self, core, mods, edits=()):
        self.dir = Path(tempfile.mkdtemp(prefix="tnx_bench_"))
        name = next(l.split('"')[1] for l in (core / "game" / "project.godot").read_text(encoding="utf-8").splitlines() if l.startswith("config/name="))
        # TNX_ADDON_DOCS: en tom mappe i stedet for Dokumenter/TerraNovix/Addons, ellers blir spillerens addons med
        self.env = dict(os.environ, APPDATA=str(self.dir), XDG_DATA_HOME=str(self.dir), TNX_ADDON_DOCS=str(self.dir / "docs"))
        if "TNX_ADDON_DOCS" not in (core / "game" / "scripts" / "addon_sources.gd").read_text(encoding="utf-8"):
            print("OBS: denne core-en kan ikke slå av Dokumenter/TerraNovix/Addons. Addons der blir med i benchmarken "
                  "og kan gi avvist innlogging; flytt dem bort eller oppdater core.")
        self.user = self.dir / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / name
        todo, done = [m for m in mods if m != "base"], set()
        while todo:
            m = todo.pop()
            if m in done:
                continue
            done.add(m)
            src = HERE / m if (HERE / m).is_dir() else ADDONS / m / "src"
            shutil.copytree(src, self.user / "mods" / m)
            todo += [d for d in json.loads((src / "mod.json").read_text(encoding="utf-8")).get("depends", []) if d != "base"]
        for mod, name, old, new in edits:  # scenens egne endringer i KOPIEN av en addon (scener.py)
            f = self.user / "mods" / mod / name
            text = f.read_text(encoding="utf-8")
            if old not in text:
                sys.exit("%s/%s er endret siden scenen ble skrevet: finner ikke «%s» (rett scener.py)" % (mod, name, old))
            f.write_text(text.replace(old, new), encoding="utf-8")

    def close(self):
        if os.environ.get("KEEP"):
            return
        shutil.rmtree(self.dir, ignore_errors=True)


def start(a, home, args, log, script=None):
    cmd = [a.godot] + (["--headless"] if a.headless or "--server" in args else []) + ["--path", str(a.core / "game")]
    cmd += ["--script", str(HERE / script)] if script else ["res://main.tscn"]
    return subprocess.Popen(cmd + ["--"] + args + ["--innstillingsfil", "user://bench.cfg"], env=home.env,
                            stdout=open(log, "w", encoding="utf-8"), stderr=subprocess.STDOUT)


def lines(log, prefix):
    return [l.split(prefix, 1)[1].strip() for l in Path(log).read_text(encoding="utf-8", errors="replace").splitlines() if prefix in l]


def problems(log):
    return [l for l in Path(log).read_text(encoding="utf-8", errors="replace").splitlines()
            if "SCRIPT ERROR" in l or "FEIL:" in l or "error in an" in l or "ukjent blokk" in l]


def wait_for(proc, log, seconds):
    """Venter på måleprosessen. Avvises innloggingen, går spillet til menyen og ville ellers blitt stående til fristen."""
    end = time.time() + seconds
    while proc.poll() is None:
        refused = lines(log, "koblingen mislyktes:")
        if refused or time.time() > end:
            proc.kill()
            if refused:
                sys.exit("Innloggingen ble avvist: %s (se %s)" % (refused[0], log))
            raise subprocess.TimeoutExpired(proc.args, seconds)
        time.sleep(1)


def check(log, proc, what):
    bad = problems(log)
    if proc.returncode != 0 or (bad and what == "byggingen"):
        sys.exit("%s feilet (kode %s), se %s\n%s" % (what, proc.returncode, log, "\n".join(bad[:5])))


def build(a, scene):
    home = Home(a.core, scene["mods"], scene.get("edits", ()))
    spec = {k: scene[k] for k in ("mods", "world", "stand", "steps")}
    spec["name"] = "bench_" + a.scene
    (home.dir / "spec.json").write_text(json.dumps(spec), encoding="utf-8")
    log = a.out / (a.scene + "-bygg.log")
    p = start(a, home, ["--intern-server", "--spec", str(home.dir / "spec.json")], log, "bygg.gd")
    p.wait(timeout=a.timeout)
    check(log, p, "byggingen")
    world = lines(log, "BENCH_WORLD")[0]
    folder = home.user / "worlds" / world
    if "patch" in scene:
        data_file = folder / "regions" / "addon_data.json"
        data = json.loads((data_file).read_text(encoding="utf-8"))
        cars = {v.split()[0]: [int(v.split()[1])] + [float(n) for n in v.split()[2:]] for v in lines(log, "BENCH_CAR")}
        scene["patch"](data, cars)
        (data_file).write_text(json.dumps(data), encoding="utf-8")
    measure = dict(scene["measure"], world=world)
    if a.scene in ("server", "mp"):
        measure["villages"] = [[int(n) for n in v.split()] for v in lines(log, "BENCH_VILLAGE")]
        if not measure["villages"]:
            sys.exit("Ingen landsbyer funnet, se %s" % log)
    shutil.make_archive(str(a.out / a.scene), "zip", folder)
    (a.out / (a.scene + ".json")).write_text(json.dumps({"mods": scene["mods"], "edits": scene.get("edits", []), "measure": measure}, indent=1), encoding="utf-8")
    home.close()
    print("Bygget:", a.out / (a.scene + ".zip"))


def run(a):
    manifest = json.loads((a.out / (a.scene + ".json")).read_text(encoding="utf-8"))
    measure = manifest["measure"]
    if a.seconds:
        measure["seconds"], measure["settle"] = a.seconds, min(a.seconds, measure["settle"])
    home = Home(a.core, manifest["mods"], manifest.get("edits", ()))
    shutil.unpack_archive(a.out / (a.scene + ".zip"), home.user / "worlds" / measure["world"])
    stamp = time.strftime("%Y%m%d-%H%M%S")
    out = a.out / ("%s-%s.json" % (a.scene, stamp))
    log = a.out / (a.scene + "-maal.log")
    others = []
    try:
        if "villages" in measure:
            villages = measure["villages"][: a.villages]
            server_log = a.out / "server.log"
            others.append(start(a, home, ["--server", "--world", measure["world"], "--port", str(PORT), "--max-spillere", "32"], server_log))
            end = time.time() + 120
            while "klar på UDP" not in server_log.read_text(encoding="utf-8", errors="replace"):
                if time.time() > end or others[0].poll() is not None:
                    sys.exit("Serveren startet ikke, se %s" % server_log)
                time.sleep(1)
            join = ["--connect", "127.0.0.1:%d" % PORT]
            # «server»: den som måler står i den første landsbyen. «mp»: den står ved industrien, og botene i landsbyene.
            spots = [[v[0] + 0.5, v[1] + 25, v[2] - 30.5] for v in villages]
            if "stand" not in measure:
                measure["stand"] = spots.pop(0)
            (home.dir / "spec0.json").write_text(json.dumps(measure), encoding="utf-8")
            for i, spot in enumerate(spots, 1):
                (home.dir / ("spec%d.json" % i)).write_text(json.dumps(dict(measure, bot_stand=spot)), encoding="utf-8")
                a2 = argparse.Namespace(**dict(vars(a), headless=True))
                others.append(start(a2, home, join + ["--navn", "Bot%d" % i, "--noekkel", "%032x" % i, "--spec", str(home.dir / ("spec%d.json" % i))],
                                    a.out / ("bot%d.log" % i), "maal.gd"))
                time.sleep(3)
            args = join + ["--navn", "Maaler", "--noekkel", "%032x" % 99, "--spec", str(home.dir / "spec0.json")]
        else:
            (home.dir / "spec.json").write_text(json.dumps(measure), encoding="utf-8")
            args = ["--spec", str(home.dir / "spec.json")]
        p = start(a, home, args + ["--ut", str(out.resolve())], log, "maal.gd")
        wait_for(p, log, a.timeout)
        refused = lines(log, "koblingen mislyktes:")  # med --connect avslutter spillet selv
        if refused:
            sys.exit("Innloggingen ble avvist: %s (se %s)" % (refused[0], log))
        check(log, p, "målingen")
        for i in range(1, len(others)):  # en avvist bot avslutter stille, og tallene gjelder da færre spillere
            bot_log = a.out / ("bot%d.log" % i)
            if lines(bot_log, "koblingen mislyktes:"):
                sys.exit("Bot %d ble avvist, se %s" % (i, bot_log))
    finally:
        for o in others:
            o.kill()
    server_logs = [log, a.out / "server.log"] if others else [log]
    if (home.user / "logs" / "serverprosess.log").exists():
        server_logs.append(shutil.copy(home.user / "logs" / "serverprosess.log", a.out / (a.scene + "-serverprosess.log")))
    result = json.loads(out.read_text(encoding="utf-8"))
    result["errors"] = [l for f in server_logs for l in problems(f)][:20]  # en måling med feil i loggen er mistenkelig
    result["players"] = len(others) or 1
    out.write_text(json.dumps(result, indent=1), encoding="utf-8")
    home.close()
    report(result)
    print("Lagret:", out)


def report(r):
    print("GPU %s, CPU %s" % (r["gpu"], r["cpu"]))
    for part in ("snu", "sirkel"):
        m = r[part]
        b = m["budget"]
        print("%-7s fps %.0f (1%% lav %.0f), p99 %.1f ms, verst %.0f ms, over 33 ms: %d | klient core %.2f gd %.2f lua %.2f ms"
              % (part, m["fps"], m["fps_1pct_low"], m["p99_ms"], m["worst_ms"], m["over_33ms"], b["core_ms"], b["gdscript_ms"], b["lua_addons_ms"]))
        s = m.get("server")
        if s:
            print("        server: fps %.0f, core %.2f gd %.2f addons %.2f ms per bilde, verste core+base %.1f ms"
                  % (s["fps"], s["core_ms"], s["gdscript_ms"], s["lua_addons_ms"], s["worst_ms"]))
    if r.get("vehicles"):
        print("kjøretøy: %d, %d flyttet seg under målingen (en tog ved stasjon kan stå)" % (r["vehicles"], r["vehicles_moved"]))
    print(r["simstats"])
    if r["errors"]:
        print("OBS, feil i loggen:", *r["errors"][:5], sep="\n  ")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("action", choices=["bygg", "kjor"])
    ap.add_argument("scene", choices=sorted(scener.SCENES))
    ap.add_argument("--core", type=Path, required=True, help="TerraNovix med bygd game/bin")
    ap.add_argument("--godot")
    ap.add_argument("--out", type=Path, default=HERE / "ut", help="hvor verdener og resultater legges")
    ap.add_argument("--headless", action="store_true", help="uten tegning (skyen): bare simuleringen")
    ap.add_argument("--innbyggere", type=int, default=100, help="scenene «by», «levendeby» og «alt»")
    ap.add_argument("--villages", "--landsbyer", type=int, default=3, help="scenene «server» og «mp»: en spiller i hver")
    ap.add_argument("--seconds", "--sek", type=float, default=0, help="kortere målinger (prøvekjøring)")
    ap.add_argument("--timeout", type=float, default=1800)
    a = ap.parse_args()
    a.core = a.core.resolve()
    a.godot = find_godot(a.godot)
    a.out.mkdir(parents=True, exist_ok=True)
    if a.action == "bygg":
        town = {"by": scener.by, "levendeby": scener.levende_by, "alt": scener.alt}.get(a.scene)
        build(a, town(a.innbyggere) if town else scener.SCENES[a.scene]())
    else:
        run(a)


if __name__ == "__main__":
    main()
