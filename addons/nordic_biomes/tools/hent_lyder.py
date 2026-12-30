#!/usr/bin/env python3
"""Henter naturlydene (punkt 783) fra Freesound (bare CC0) og lager sømløse mono-løkker i src/sounds/.
Kildene står også i Inspirasjon.md. Trenger ffmpeg og nett til cdn.freesound.org.
Kjør: python3 tools/hent_lyder.py"""
import pathlib, subprocess, tempfile, urllib.request

OUT = pathlib.Path(__file__).resolve().parent.parent / "src" / "sounds"
P = "https://cdn.freesound.org/previews/"
# navn: (forhåndsvisning, start i sekunder, lengde)
SOUNDS = {
    "forest": ("723/723913_2008500-hq.mp3", 0, 27),
    "meadow": ("585/585318_11576705-hq.mp3", 10, 40),
    "bog":    ("547/547690_11069322-hq.mp3", 5, 40),
    "night":  ("867/867131_16094772-hq.mp3", 0, 24),
    "wind":   ("877/877968_19512113-hq.mp3", 0, 32),
    "cave":   ("583/583804_7841129-hq.mp3", 0, 23),
}
XF = 2  # sekunder slutten toner over i starten, så løkka ikke klikker

def ff(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *map(str, args)], check=True)


OUT.mkdir(exist_ok=True)
for name, (url, start, length) in SOUNDS.items():
    with tempfile.TemporaryDirectory() as tmp:
        src = pathlib.Path(tmp) / "in.mp3"
        src.write_bytes(urllib.request.urlopen(P + url).read())
        # Først utdraget til WAV (mono, -23 LUFS), så krysstones halen (XF s) inn foran resten fra samme fil lest to ganger.
        wav = pathlib.Path(tmp) / "cut.wav"
        ff("-ss", start, "-t", length, "-i", src, "-af", "loudnorm=I=-23:TP=-3", "-ac", 1, "-ar", 44100, wav)
        ff("-ss", XF, "-i", wav, "-t", XF, "-i", wav, "-filter_complex", f"[0][1]acrossfade=d={XF}:c1=qsin:c2=qsin",
           "-c:a", "libvorbis", "-q:a", 2, OUT / f"{name}.ogg")
    print(name, (OUT / f"{name}.ogg").stat().st_size)
