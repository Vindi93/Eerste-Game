"""Echte instrumenten: noten uit MuseScore_General, een gratis verzameling opnames onder de MIT-licentie.

Nodig: pip install pyfluidsynth, en op Ubuntu of Debian
apt install libfluidsynth3 musescore-general-soundfont-lossless
"""
import os
from functools import lru_cache

import fluidsynth
from scipy.signal import resample_poly

from synth import *

SOUNDFONT = os.environ.get("SOUNDFONT", "/usr/share/sounds/sf2/MuseScore_General_Full.sf2")
STEP = 160            # zo vaak kan de toonhoogte tijdens een noot veranderen, in samples
_player = None


def _open():
    global _player
    if _player is None:
        fs = fluidsynth.Synth(gain=0.5, samplerate=float(SR))
        fs.setting("synth.dynamic-sample-loading", 1)
        fs.setting("synth.reverb.active", 0)
        fs.setting("synth.chorus.active", 0)
        _player = fs, fs.sfload(SOUNDFONT)
    return _player


def _record(bank, program, key, dur, vel, tail, bend=None):
    """Eén noot. bend(t) geeft hoeveel halve tonen hij op tijd t hoger klinkt."""
    fs, font = _open()
    fs.program_select(0, font, bank, program)
    fs.pitch_bend(0, 0)
    out = []
    held, total = int(dur * SR), int((dur + tail) * SR)
    fs.noteon(0, key, vel)
    at = 0
    while at < total:
        if at < held <= at + STEP:
            fs.noteoff(0, key)
        if bend:
            fs.pitch_bend(0, int(np.clip(bend(at / SR) * 4096, -8192, 8191)))
        out.append(fs.get_samples(STEP))
        at += STEP
    fs.noteoff(0, key)
    fs.all_sounds_off(0)
    fs.get_samples(STEP * 4)
    return np.concatenate(out).reshape(-1, 2).mean(axis=1) / 32768


@lru_cache(None)
def _loudness(bank, program, key):
    x = _record(bank, program, key, 0.5, 100, 0)
    return np.sqrt((x ** 2).mean()) + 1e-6 if bank != 128 else np.abs(x).max() + 1e-6


@lru_cache(4000)
def _note(program, key, dur, vel, tail, cents, middle):
    x = _record(0, program, key, dur, vel, tail, (lambda t: cents / 100) if cents else None)
    return fade_out(x, min(0.05, tail)) * 0.16 / _loudness(0, program, middle)


def real(program, vel=96, tail=0.4, middle=60, loose=8):
    """Een instrument voor line() en chord(). middle = een gewone noot ervoor, die bepaalt hoe hard het klinkt."""
    def play(freq, dur):
        key = 69 + 12 * np.log2(freq / 440)
        cents = round((key - round(key)) * 100)
        v = int(np.clip(vel + rng.integers(-loose, loose + 1), 1, 127))
        return _note(program, round(key), round(dur, 2), v, tail, cents, middle)
    return play


@lru_cache(None)
def _hit(kit, key, vel, dur):
    return fade_out(_record(128, kit, key, dur, vel, 0.02), 0.03) * 0.8 / _loudness(128, kit, key)


def drum(key, vel=100, kit=0, dur=0.6):
    """Een echte trommel of bekken, elke slag net iets anders."""
    return _hit(kit, key, int(np.clip(vel + rng.integers(-3, 4) * 3, 1, 127)), dur)


# ---------- Elektrische gitaar ----------

def amp(x, gain, scoop=0.3, low=90, high=4800, edge=1.1):
    """Versterker en kast. Hij rekent op viervoudige snelheid, anders gaat de vervorming digitaal klinken."""
    x = band(x, low, None)
    x = resample_poly(x / (np.abs(x).max() + 1e-9), 4, 1)
    x = np.tanh(x * gain + 0.15) - np.tanh(0.15)
    x = resample_poly(np.tanh(x * 1.6), 1, 4)
    x = band(band(x, 65, high), None, high * 1.1)
    return x + edge * band(x, 1700, 3400) - scoop * band(x, 350, 750) + 0.3 * band(x, 70, 160)


CLEAN, MUTED, STEEL = 27, 28, 25   # de stalen snaren geven de volste toon voor een solo


@lru_cache(3000)
def _chord(keys, dur, muted, gain, take, scoop):
    """take = welke opname: elke keer iets anders gestemd en aangeslagen, zoals twee echte gitaristen."""
    own = np.random.default_rng(take * 97 + 5)
    x = 0
    for i, key in enumerate(keys):
        cents = own.uniform(-7, 7)
        y = _record(0, MUTED if muted else CLEAN, key, dur, int(own.integers(100, 122)), 0.06, lambda t: cents / 100)
        x = x + np.concatenate([np.zeros(int(i * own.uniform(0.001, 0.004) * SR)), y])[:len(y)]
    return fade_out(amp(x, gain, scoop), 0.03) * 0.3


def guitar(keys, dur, muted=False, gain=14, takes=3, side=0, scoop=0.3):
    """Een vervormd akkoord. keys zijn midi-noten."""
    return _chord(tuple(keys), round(dur, 2), muted, gain, int(rng.integers(takes)) + side * 10, scoop)


def solo(gain=9, vibrato=0.35, scoop=0.0, slide=1.0, second=0):
    """Een zingende sologitaar: hij trekt de snaar omhoog naar de toon en laat hem daarna trillen.
    second = zoveel halve tonen lager klinkt er een tweede snaar mee."""
    def play(freq, dur):
        key = round(69 + 12 * np.log2(freq / 440))
        up = slide * rng.uniform(0.6, 1.0) if dur > 0.3 else 0
        rate = rng.uniform(5.2, 6)
        bend = lambda t: -up * np.exp(-t * 32) + vibrato * np.sin(2 * np.pi * rate * t) * np.clip((t - 0.22) / 0.3, 0, 1)
        x = _record(0, STEEL, key, dur, int(rng.integers(100, 120)), 0.12, bend)
        if second:
            x = x + 0.8 * _record(0, STEEL, key - second, dur, 105, 0.12, lambda t: bend(t) * 0.2)
        return fade_out(amp(band(x, None, 2600), gain, scoop, 160, 4200, 0.3), 0.05) * 0.3
    return play
