#!/usr/bin/env python3
"""Maakt alle geluidsbestanden in audio/ opnieuw. Nodig: Python met numpy en scipy, ffmpeg, en wat in real.py staat.

Gebruik: python3 audio/source/make_audio.py [naam ...]   (zonder naam: alles)
"""
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import synth
from make_gangs import THEMES
from make_music import TRACKS
from make_sfx import SOUNDS

OUT = Path(__file__).resolve().parent.parent
MUSIC_LEVEL = 0.95


def write(path, x, quality):
    path.parent.mkdir(exist_ok=True)
    channels = 1 if x.ndim == 1 else 2
    data = (x.clip(-1, 1) * 32767).astype("<i2").tobytes()
    # bitexact: dezelfde invoer geeft steeds precies hetzelfde bestand
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(synth.SR), "-ac", str(channels), "-i", "-",
        "-c:a", "libvorbis", "-q:a", str(quality), "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)], input=data, check=True)


def make(name):
    synth.rng = __import__("numpy").random.default_rng(sum(ord(c) * 31 ** i for i, c in enumerate(name)))
    for module in ("make_sfx", "make_music", "make_gangs", "real"):
        sys.modules[module].rng = synth.rng
    if name in THEMES:
        for layer, x in THEMES[name]().items():
            write(OUT / "music" / f"{name}_{layer}.ogg", x, 1)
    elif name in TRACKS:
        write(OUT / "music" / f"{name}.ogg", synth.normalize(TRACKS[name](), MUSIC_LEVEL), 1)
    else:
        sound, peak = SOUNDS[name]
        x = synth.normalize(sound(), peak)
        write(OUT / "sfx" / f"{name}.ogg", x if name == "crowd" else synth.fade_out(x), 1)
    return name


if __name__ == "__main__":
    names = sys.argv[1:] or [*TRACKS, *THEMES, *SOUNDS]
    with ProcessPoolExecutor() as pool:
        for done in pool.map(make, names):
            print(done)
