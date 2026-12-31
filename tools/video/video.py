#!/usr/bin/env python3
"""Lager videoene av TerraNovix. Se README.md.
    python video.py bygg  --core C:/TerraNovix --promo <mappe eller zip med promoverdenen>   (en gang)
    python video.py film  teaser|lang --core C:/TerraNovix                                   (gir ut/teaser.mp4 og ut/lang.mp4)
    python video.py klipp teaser|lang --core C:/TerraNovix                                   (klipper på nytt av opptakene som ligger der)
    python video.py bilder teaser|lang --core C:/TerraNovix                                  (ett bilde per opptak, for å se over)
    python video.py fps    --core C:/TerraNovix            (ekte måling uten filming, til sluttbildet i den lange videoen; kjøres før «film lang»)
Godot tegner hvert bilde for seg (--write-movie), så filmen er jevn uansett hvor fort maskinen er. Teksten, strekene og logoene
tegnes av spillet samtidig (overlay.gd). ffmpeg klipper opptakene og setter dem i rekkefølgen fra scener.py."""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "benchmark"))
sys.path.insert(1, str(HERE))
import bench  # noqa: E402
import filmscener  # noqa: E402

MAX_GRAPHICS = {"view_distance": 32, "far_land": 4096, "far_detail": 1, "detail_distance": 2, "shadows": 2, "shadow_quality": 2, "shadow_distance": 1,
                "antialiasing": 3, "render_scale": 100, "ssao": True, "glow": True, "color_grading": True, "sun_rays": True, "water_reflections": True,
                "water_land_reflections": True, "water_quality": 2, "underwater": 2, "ambient_occlusion": True, "normal_maps": True, "particles": 2,
                "fx_lights": 32, "rounded": True, "rounded_distance": 6, "clouds": True, "leaves": 1, "mob_detail": 2, "mob_distance": 192,
                "show_fps": False, "language": "en"}
LIGHT = {"view_distance": 8, "far_land": 2048, "shadows": 1, "antialiasing": 0, "sun_rays": False, "show_fps": False, "language": "en"}


def ffmpeg():
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    try:
        import imageio_ffmpeg
    except ImportError:
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", "imageio-ffmpeg"])
        import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


class Home(bench.Home):
    """Brukermappa til én verden. Den blir liggende i ut/, så opptak kan tas om igjen uten å bygge på nytt."""

    def __init__(self, a, name, mods):
        fixed = a.out / ("hjem_" + name)
        self.keep = fixed.exists()
        if self.keep:
            self.dir = fixed
            title = next(l.split('"')[1] for l in (a.core / "game" / "project.godot").read_text(encoding="utf-8").splitlines() if l.startswith("config/name="))
            self.env = dict(os.environ, APPDATA=str(fixed), XDG_DATA_HOME=str(fixed), TNX_ADDON_DOCS=str(fixed / "docs"))
            self.user = fixed / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / title
            shutil.rmtree(self.user / "mods", ignore_errors=True)
        else:
            super().__init__(a.core, [])
            shutil.move(str(self.dir), str(fixed))
            old, self.dir = self.dir, fixed
            self.env = {k: v.replace(str(old), str(fixed)) for k, v in self.env.items()}
            self.user = fixed / self.user.relative_to(old)
        todo, done = [m for m in mods if m != "base"], set()
        while todo:
            m = todo.pop()
            if m in done:
                continue
            done.add(m)
            src = next(p for p in (HERE / m, bench.HERE / m, bench.ADDONS / m / "src") if p.is_dir())
            shutil.copytree(src, self.user / "mods" / m)
            todo += [d for d in json.loads((src / "mod.json").read_text(encoding="utf-8")).get("depends", []) if d != "base"]


def run(a, home, script, spec, log, engine=()):
    (home.dir / "spec.json").write_text(json.dumps(spec), encoding="utf-8")
    cmd = [a.godot, *engine, "--path", str(a.core / "game"), "--script", str(HERE / script), "--", "--intern-server",
           "--spec", str(home.dir / "spec.json"), "--innstillingsfil", "user://film.cfg"]
    with open(log, "w", encoding="utf-8") as f:
        p = subprocess.Popen(cmd, env=home.env, stdout=f, stderr=subprocess.STDOUT)
        try:
            p.wait(timeout=a.timeout)
        except subprocess.TimeoutExpired:
            p.kill()
            sys.exit("Tok for lang tid, se %s" % log)
    bad = bench.problems(log)
    if bad:
        print("OBS, feil i %s:" % log, *bad[:8], sep="\n  ")


def build(a, worlds):
    for name in worlds:
        w = filmscener.WORLDS[name]()
        shutil.rmtree(a.out / ("hjem_" + name), ignore_errors=True)
        home = Home(a, name, w["mods"])
        if name == "promo":
            unpack_promo(a, home)
        for i, step in enumerate(w["steps"]):
            if step[0] == "blocks" and len(step[1]) > 20000:
                f = home.dir / ("blokker%d.json" % i)
                f.write_text(json.dumps(step[1]), encoding="utf-8")
                w["steps"][i] = ["blockfile", str(f)]
        log = a.out / (name + "-bygg.log")
        run(a, home, "bygg_film.gd", {k: w[k] for k in ("mods", "world", "stand", "steps")} | {"name": "Film " + name}, log,
            ["--headless"] if a.headless else [])
        world = bench.lines(log, "BENCH_WORLD")
        if not world:
            sys.exit("Byggingen av %s feilet, se %s" % (name, log))
        if "patch" in w:
            f = home.user / "worlds" / world[0] / "regions" / "addon_data.json"
            data = json.loads(f.read_text(encoding="utf-8"))
            cars = {v.split()[0]: [int(v.split()[1])] + [float(n) for n in v.split()[2:]] for v in bench.lines(log, "BENCH_CAR")}
            w["patch"](data, cars)
            f.write_text(json.dumps(data), encoding="utf-8")
        (home.dir / "verden.txt").write_text(world[0])
        print("Bygget", name, *bench.lines(log, "BENCH_VILLAGE")[:3])


def copy_promo(a, folder, target):
    """Kopierer `folder` ut av promoverdenen: zip-fila, eller mappa den er pakket ut i (på PC-en C:/TerraNovix_Home/promobilde)."""
    if not a.promo:
        sys.exit("Gi --promo: Promobilde-verden.zip eller mappa den er pakket ut i")
    if a.promo.is_dir():
        name = folder.split("/", 1)[1]
        found = [p for p in (a.promo / folder, a.promo / name, *a.promo.rglob("worlds/promobilde" if "verden" in name else "mods/promobilde")) if p.is_dir()]
        if not found:
            sys.exit("Fant ikke %s i %s" % (folder, a.promo))
        shutil.copytree(found[0], target, dirs_exist_ok=True)
        return
    with zipfile.ZipFile(a.promo) as z:
        for n in z.namelist():
            if n.startswith(folder + "/") and not n.endswith("/"):
                f = target / n[len(folder) + 1:]
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_bytes(z.read(n))


def unpack_promo(a, home):
    copy_promo(a, "promobilde/mods/promobilde", home.user / "mods" / "promobilde")
    target = home.user / "worlds" / "promobilde"
    copy_promo(a, "promobilde/verden/promobilde", target)
    # toget der er fra en eldre utgave av togene uten motor: filmscener.py bygger det på nytt
    for f in ("subgrids.json", "couplings.json"):
        (target / "regions" / f).unlink(missing_ok=True)
    shutil.rmtree(target / "regions" / "grids", ignore_errors=True)
    w = json.loads((target / "world.json").read_text(encoding="utf-8"))
    w["addons"]["enabled"] = sorted(set(w["addons"]["enabled"]) | set(filmscener.WORLDS["promo"]()["mods"]))
    w["rules"] |= {"mobs_passive": True, "mobs_hostile": True}
    (target / "world.json").write_text(json.dumps(w), encoding="utf-8")


def open_world(a, name):
    home = Home(a, name, filmscener.WORLDS[name]()["mods"])
    if name == "promo":
        copy_promo(a, "promobilde/mods/promobilde", home.user / "mods" / "promobilde")
    return home, (home.dir / "verden.txt").read_text()


def spec_for(a, world, shots):
    settings = dict(LIGHT if a.lett else MAX_GRAPHICS)
    return {"world": world, "shots": shots, "settings": settings, "corner": filmscener.PC}


def facts(a, stills):
    """Tallene som står på skjermen: telt i kjernen nå, og FPS slik «video.py fps» målte den."""
    subprocess.check_call([sys.executable, str(a.core / "tools" / "api_docs.py")], cwd=a.core, stdout=subprocess.DEVNULL)
    text = (a.core / "docs" / "API-liste.md").read_text(encoding="utf-8")
    n = re.search(r"\*\*: (\d+) funksjoner, (\d+) hendelser", text)
    fps = a.out / "fps.json"
    if not fps.exists() and not stills and not a.only:
        sys.exit("Kjør «video.py fps» først: sluttbildet viser den målte bildefrekvensen")
    m = json.loads(fps.read_text()) if fps.exists() else {"fps": "?", "size": "?"}
    end = "%s FPS · %s\nMax graphics · 4 km view distance\n%s" % (m["fps"], m["size"], filmscener.PC.replace("Recorded on ", ""))
    return {"functions": int(n[1]), "events": int(n[2]), "api": re.findall(r"^\| `(tnx\..*?)` \|", text, re.M)[::6][:70], "end": end}


def override(a, w, h):
    # vinduet kan ikke bli større enn skjermen, men bildet i det kan: filmen tas av bildet
    f = a.core / "game" / "override.cfg"
    f.write_text('[display]\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\nwindow/stretch/mode="viewport"\n' % (w, h)
                 + "window/size/window_width_override=%d\nwindow/size/window_height_override=%d\n" % (min(w, 1280), min(h, 720 if w > h else 900))
                 + "[editor]\nmovie_writer/mjpeg_quality=0.95\n", encoding="utf-8")
    return f


def measure(a):
    """Bildefrekvensen i 1920 x 1080 med de samme innstillingene, tegnet som i et vanlig spill (ingen filming, uten bildelås)."""
    home, world = open_world(a, "promo")
    still = {k: v for k, v in filmscener.seasons(20, 1)[1].items() if k != "until"}
    spec = spec_for(a, world, [still | {"name": "fps"}]) | {"fps": True}
    spec["settings"] |= {"vsync": False, "max_fps": 0}
    log, f = a.out / "fps.log", override(a, 1920, 1080)
    try:
        run(a, home, "film.gd", spec, log)
    finally:
        f.unlink(missing_ok=True)
    line = bench.lines(log, "FILM_FPS")
    if not line:
        sys.exit("Målingen feilet, se %s" % log)
    print(line[0])
    (a.out / "fps.json").write_text(json.dumps({"fps": int(re.search(r"snitt (\d+)", line[0])[1]), "size": "1920 × 1080", "logg": line[0]}))


PART = 20  # sekunder film per kjøring: Godots avi tåler ikke mer enn 4 GB


def runs(shots, seconds):
    """(verden, nummer, opptak) for hver kjøring. Opptakene tas fra vår til vinter, så snøen fra ett ikke ligger igjen i det neste;
    cut() setter dem i riktig rekkefølge."""
    for name in dict.fromkeys(s["world"] for s in shots):
        groups, length = [[]], 0
        for s in sorted((s for s in shots if s["world"] == name), key=lambda s: s["day"]):
            if groups[-1] and length + s["seconds"] > seconds:
                groups.append([])
                length = 0
            groups[-1].append(s)
            length += s["seconds"]
        for i, some in enumerate(groups):
            yield name, i + 1, some


def film(a, stills):
    if a.shots:
        video = json.loads(a.shots.read_text(encoding="utf-8"))
    else:
        video = filmscener.lang(facts(a, stills)) if a.video == "lang" else filmscener.teaser()
    w, h = video["size"]
    if a.scale != 1:
        w, h = int(w * a.scale) // 2 * 2, int(h * a.scale) // 2 * 2
    shots = [s for s in video["shots"] if not a.only or s["name"] in a.only]
    if not stills and not a.behold:  # det som ble filmet sist, ligger igjen i verdenen: fulle kister, snøflekker, bål
        build(a, list(dict.fromkeys(s["world"] for s in shots)))
    folder = a.out / a.video
    folder.mkdir(exist_ok=True)
    if a.fra:
        split(a, video["shots"], folder)
    if not stills:
        for s in shots:  # mislykkes et opptak, skal ikke det gamle bli med i filmen
            (folder / (s["name"] + ".mp4")).unlink(missing_ok=True)
    for name, part, some in runs(shots, 9999 if stills else PART):
        home, world = open_world(a, name)
        spec = spec_for(a, world, some)
        cfg = override(a, w, h)
        log = a.out / ("%s-%s%d.log" % (a.video, name, part))
        try:
            if stills:
                run(a, home, "film.gd", spec | {"stills": str(folder)}, log)
            else:
                avi = folder / ("%s%d.avi" % (name, part))
                run(a, home, "film.gd", spec, log, ["--write-movie", str(avi), "--fixed-fps", "60"])
        finally:
            cfg.unlink(missing_ok=True)
        if not bench.lines(log, "FILM_DONE"):
            print("OBS: opptaket ble ikke ferdig, se", log)
        for line in bench.lines(log, "FILM_SHOT"):
            shot, first, count = line.split()
            clip(a, avi, int(first), int(count), folder / (shot + ".mp4"))
        if not stills:
            avi.unlink(missing_ok=True)
    if stills:
        print("Bilder i", folder)
    else:
        cut(a, video["shots"], folder)


def clip(a, avi, first, count, out):
    """Tar vare på ett opptak for seg, nesten uten tap, så klippingen kan endres uten å filme på nytt."""
    subprocess.check_call([ffmpeg(), "-y", "-loglevel", "error", "-i", str(avi), "-filter_complex",
                           "[0:v]trim=start_frame=%d:end_frame=%d,setpts=PTS-STARTPTS[v];[0:a]atrim=%f:%f,asetpts=PTS-STARTPTS[a]"
                           % (first, first + count, first / 60, (first + count) / 60), "-map", "[v]", "-map", "[a]",
                           "-c:v", "libx264", "-preset", "fast", "-crf", "12", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "256k", str(out)])


def split(a, shots, folder):
    """Henter opptakene som ikke filmes nå, ut av --fra, en film klippet uten overganger (før 27-12): der ligger de rett etter hverandre."""
    at = 0
    for s in shots:
        n = round(s["seconds"] * 60)
        if s["name"] not in a.only:
            clip(a, a.fra, at, n, folder / (s["name"] + ".mp4"))
        at += n


def cut(a, shots, folder):
    """Setter opptakene sammen i rekkefølgen fra filmscener.py. Bilde og lyd går over i hverandre (FADE), og slutten toner ut."""
    missing = [s["name"] for s in shots if not (folder / (s["name"] + ".mp4")).exists()]
    if missing:
        print("Filmen er ikke klippet, disse opptakene mangler ennå:", *missing)
        return
    d, inputs, graph, at = filmscener.FADE, [], [], 0
    for i, s in enumerate(shots):
        inputs += ["-i", str(folder / (s["name"] + ".mp4"))]
        graph.append("[%d:v]settb=1/60,fps=60[v%d]" % (i, i))
    v, sound = "v0", "0:a"
    for i, s in enumerate(shots[1:], 1):
        at += shots[i - 1]["seconds"] - d
        graph.append("[%s][v%d]xfade=transition=fade:duration=%g:offset=%g[x%d]" % (v, i, d, at, i))
        graph.append("[%s][%d:a]acrossfade=d=%g[y%d]" % (sound, i, d, i))
        v, sound = "x%d" % i, "y%d" % i
    end = at + shots[-1]["seconds"] - d
    graph.append("[%s]fade=t=out:st=%g:d=%g[v];[%s]afade=t=out:st=%g:d=%g[a]" % (v, end, d, sound, end, d))
    out = folder.with_suffix(".mp4")
    subprocess.check_call([ffmpeg(), "-y", "-loglevel", "error", *inputs, "-filter_complex", ";".join(graph), "-map", "[v]", "-map", "[a]",
                           "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", str(out)])
    print("Ferdig: %s (%.1f sekunder)" % (out, end + d))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("action", choices=["bygg", "fps", "film", "klipp", "bilder"])
    ap.add_argument("video", nargs="?", choices=sorted(filmscener.VIDEOS))
    ap.add_argument("--core", type=Path, required=True)
    ap.add_argument("--promo", type=Path)
    ap.add_argument("--godot")
    ap.add_argument("--out", type=Path, default=HERE / "ut")
    ap.add_argument("--worlds", nargs="*", help="bygg bare disse")
    ap.add_argument("--only", nargs="*", help="bare disse opptakene")
    ap.add_argument("--shots", type=Path, help="json med {size, shots} i stedet for scenene i filmscener.py (for å prøve kameraer)")
    ap.add_argument("--fra", type=Path, help="hent opptakene som ikke er i --only, ut av denne filmen (klippet uten overganger)")
    ap.add_argument("--behold", action="store_true", help="film i verdenene som de er, uten å bygge dem på nytt først")
    ap.add_argument("--scale", type=float, default=1, help="mindre bilde (prøvekjøring)")
    ap.add_argument("--lett", action="store_true", help="lett grafikk (prøvekjøring i skyen)")
    ap.add_argument("--headless", action="store_true", help="bygg uten vindu")
    ap.add_argument("--timeout", type=float, default=3600)
    a = ap.parse_args()
    a.core, a.out = a.core.resolve(), a.out.resolve()
    a.godot = bench.find_godot(a.godot)
    a.out.mkdir(parents=True, exist_ok=True)
    if a.action == "bygg":
        build(a, a.worlds or filmscener.WORLDS)
    elif a.action == "fps":
        measure(a)
    elif not a.video:
        ap.error("hvilken video?")
    elif a.fra and not (a.only and a.fra.is_file()):
        ap.error("--fra trenger --only (opptakene som skal filmes på nytt) og en film som finnes")
    elif a.action == "klipp":
        cut(a, filmscener.VIDEOS[a.video]()["shots"], a.out / a.video)
    else:
        film(a, a.action == "bilder")


if __name__ == "__main__":
    main()
