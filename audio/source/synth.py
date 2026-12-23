"""Bouwstenen om geluid uit te rekenen: golven, filters, instrumenten en stemmen.

Alles hier is zelf berekend. Er zit geen opgenomen of gekocht geluid in.
"""
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 32000
rng = np.random.default_rng(7)


def seconds(n):
    return int(round(n * SR))


def time_of(dur):
    return np.arange(seconds(dur)) / SR


def noise(dur):
    return rng.uniform(-1, 1, seconds(dur))


def band(x, low=None, high=None, order=2):
    """Laat alleen de tonen tussen low en high door."""
    if low and high:
        sos = butter(order, [low, min(high, SR * 0.49)], "bandpass", fs=SR, output="sos")
    elif low:
        sos = butter(order, low, "highpass", fs=SR, output="sos")
    else:
        sos = butter(order, min(high, SR * 0.49), "lowpass", fs=SR, output="sos")
    return sosfilt(sos, x, axis=0)


def decay(dur, speed, attack=0.001):
    t = time_of(dur)
    return np.minimum(t / attack, 1) * np.exp(-t * speed)


def fade_out(x, dur=0.01):
    n = min(seconds(dur), len(x))
    x = x.copy()
    ramp = np.linspace(1, 0, n)
    x[-n:] *= ramp if x.ndim == 1 else ramp[:, None]
    return x


def sweep(start, end, dur, speed):
    """Een sinus die snel van de ene naar de andere toonhoogte zakt."""
    t = time_of(dur)
    freq = end + (start - end) * np.exp(-t * speed)
    return np.sin(2 * np.pi * np.cumsum(freq) / SR)


def saw(freq, dur, bright=1.0):
    """Zaagtand uit losse boventonen, zodat er geen valse tonen bij komen."""
    t = time_of(dur)
    out = np.zeros_like(t)
    for k in range(1, int(min(40, SR * 0.42 / freq)) + 1):
        out += np.sin(2 * np.pi * freq * k * t + k * 0.7) / k ** (2 - bright)
    return out * 0.6


def mix(*parts):
    """Telt geluiden op. Elk deel is een geluid, of (begintijd, geluid, sterkte)."""
    parts = [p if isinstance(p, tuple) else (0, p, 1) for p in parts]
    out = np.zeros(max(seconds(at) + len(x) for at, x, _ in parts))
    for at, x, gain in parts:
        out[seconds(at):seconds(at) + len(x)] += x * gain
    return out


def drive(x, amount):
    return np.tanh(x * amount) / np.tanh(amount)


def normalize(x, peak=0.9):
    return x * (peak / max(1e-9, np.abs(x).max()))


def room(x, size=0.25, wet=0.2):
    """Korte galm van een kleine ruimte."""
    ir = noise(size) * np.exp(-time_of(size) * 6 / size)
    ir = band(ir, 200, 6000)
    ir /= np.sqrt((ir ** 2).sum())
    tail = fftconvolve(x, ir)
    out = tail * wet
    out[:len(x)] += x
    return out


# ---------- Stemmen ----------

# De klanken van een stem: drie of vier resonanties per klinker
VOWELS = {
    "a": (750, 1250, 2550, 3400), "u": (620, 1150, 2400, 3300), "o": (480, 850, 2500, 3300),
    "e": (540, 1800, 2550, 3500), "i": (320, 2200, 2900, 3600), "oe": (340, 760, 2300, 3200),
}


def voice(pitches, vowels, dur, breath=0.12, rough=0.35, size=1.0, attack=0.02, release=0.09, h=0.0):
    """Een uitroep. pitches en vowels lopen in gelijke stappen van begin naar eind.

    size > 1 is een groter lichaam met een lagere klank, h is een ademstoot vooraf.
    """
    t = time_of(dur)
    pitch = np.interp(t / dur, np.linspace(0, 1, len(pitches)), pitches)
    wobble = np.interp(t, np.arange(0, dur + 0.02, 0.012), rng.normal(0, 0.014, len(np.arange(0, dur + 0.02, 0.012))))
    phase = np.cumsum(pitch * (1 + wobble)) / SR
    pulse = (phase % 1.0)
    # De stembanden gaan langzaam open en klappen dicht. Die klap geeft de boventonen.
    source = np.where(pulse < 0.6, 2 * pulse / 0.6 - 3 * (pulse / 0.6) ** 2, 0)
    source *= 1 - rough * (0.5 + 0.5 * np.sin(np.pi * phase))   # schor: om en om een zwakkere trilling
    source += rng.normal(0, breath, len(t)) * (0.4 + np.abs(source))
    source = source - 0.6 * np.concatenate([[0], source[:-1]])   # de hoge tonen dragen de klinker
    out = np.zeros_like(t)
    spots = np.linspace(0, 1, len(vowels)) if len(vowels) > 1 else [0.5]
    for i, name in enumerate(vowels):
        if len(vowels) == 1:
            weight = 1.0
        else:
            weight = np.clip(1 - np.abs(t / dur - spots[i]) * (len(vowels) - 1), 0, 1)
        for k, freq in enumerate(VOWELS[name]):
            f = freq / size
            width = 70 + f * 0.07
            out += band(source, f - width, f + width, 1) * weight * (1, 0.9, 0.7, 0.45)[k]
    env = np.minimum(t / attack, 1) * np.minimum((dur - t) / release, 1)
    out = normalize(drive(normalize(out) * env, 1.8))
    if h > 0:
        puff = band(noise(h), 700, 4500) * np.sin(np.linspace(0, np.pi, seconds(h))) * 0.22
        out = mix(puff, (h * 0.75, out, 1))
    return out


# ---------- Muziek ----------

def note(name):
    """Toonhoogte van bijvoorbeeld "D4" of "Bb2"."""
    steps = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]]
    steps += name.count("#") - name[1:].count("b")
    return 440.0 * 2 ** ((steps + 12 * (int(name[-1]) + 1) - 69) / 12)


def pluck(freq, dur, bright=0.5, damp=0.996):
    """Getokkelde snaar (Karplus-Strong), per blok van een trilling berekend."""
    n = max(2, int(round(SR / freq)))
    string = rng.uniform(-1, 1, n)
    if bright < 1:
        for _ in range(int((1 - bright) * 12)):
            string = (string + np.roll(string, 1)) / 2
    out = np.empty(int(seconds(dur) * 1.1) + 2 * n)
    for at in range(0, len(out), n):
        out[at:at + n] = string[:len(out[at:at + n])]
        string = damp * (0.5 * string + 0.5 * np.roll(string, 1))
    # n is een heel getal en het middelen kost een halve stap per trilling, dus de toon wordt bijgestemd
    index = np.arange(seconds(dur)) * (freq * (n + 0.5) / SR)
    out = np.interp(index, np.arange(len(out)), out, right=0)
    return fade_out(normalize(out, 1), min(0.05, dur / 2))


def epiano(freq, dur):
    """Elektrische piano: een zachte toon met een belletje in de aanslag."""
    t = time_of(dur + 0.25)
    bell = np.sin(2 * np.pi * freq * 14 * t) * np.exp(-t * 22) * 0.35 if freq * 14 < SR * 0.45 else 0
    body = np.sin(2 * np.pi * freq * t + np.sin(2 * np.pi * freq * t) * (0.9 * np.exp(-t * 3) + 0.15) + bell)
    env = np.minimum(t / 0.004, 1) * np.exp(-t * 1.5) * np.clip((dur + 0.25 - t) / 0.25, 0, 1)
    return body * env


def upright(freq, dur):
    """Contrabas."""
    t = time_of(dur)
    out = pluck(freq, dur, 0.15, 0.997) * 0.6 + np.sin(2 * np.pi * freq * t) * np.exp(-t * 3) * 0.7
    out += band(noise(dur), 500, 1500) * np.exp(-t * 90) * 0.25
    return fade_out(band(out, None, 1400), 0.04)


def synth_bass(freq, dur, dirt=3.0, cutoff=700):
    t = time_of(dur)
    raw = saw(freq, dur, 1.0) + 0.8 * np.sin(2 * np.pi * freq * t)
    out = band(raw, None, cutoff) * np.minimum(t / 0.004, 1) * np.exp(-t * 2)
    return fade_out(band(drive(out, dirt), None, cutoff * 3), 0.02)


def strings(freq, dur, attack=0.08):
    t = time_of(dur + 0.3)
    out = sum(saw(freq * d, dur + 0.3, 0.8) for d in (0.996, 1.0, 1.0045))
    out = band(out, 150, 3200) * np.minimum(t / attack, 1) * np.clip((dur + 0.3 - t) / 0.3, 0, 1)
    return out * 0.4


def brass(freq, dur):
    t = time_of(dur + 0.1)
    raw = saw(freq, dur + 0.1) + saw(freq * 1.005, dur + 0.1)
    dark = band(raw, None, 900)
    open_ = np.minimum(t / 0.05, 1) * np.exp(-t * 2.5)
    out = dark * (1 - open_) + band(raw, None, 4200) * open_
    return drive(out * np.minimum(t / 0.02, 1) * np.clip((dur + 0.1 - t) / 0.1, 0, 1), 1.3) * 0.6


def kick(deep=48, punch=170, dur=0.35):
    return drive(sweep(punch, deep, dur, 32) * decay(dur, 9), 1.8) + band(noise(dur), 1500, 6000) * decay(dur, 150) * 0.25


def snare(dur=0.22, tone=190):
    return band(noise(dur), 1000, 9000) * decay(dur, 20) * 0.8 + sweep(tone * 1.5, tone, dur, 60) * decay(dur, 24) * 0.6


def rim(dur=0.08):
    return sweep(900, 520, dur, 90) * decay(dur, 60) + band(noise(dur), 2000, 7000) * decay(dur, 90) * 0.5


def hat(dur=0.06, speed=70):
    return band(noise(dur), 7500, None) * decay(dur, speed)


def clap(dur=0.25):
    burst = band(noise(dur), 900, 6000)
    env = sum(np.where(time_of(dur) >= d, np.exp(-(time_of(dur) - d).clip(0) * s), 0) for d, s in ((0, 160), (0.011, 160), (0.023, 22)))
    return burst * env


def tom(freq, dur=0.5):
    return drive(sweep(freq * 1.7, freq, dur, 22) * decay(dur, 7), 1.6) + band(noise(dur), 300, 2500) * decay(dur, 60) * 0.3


class Song:
    """Een muziekstuk dat naadloos rondloopt: wat na het einde nog naklinkt, komt terug aan het begin."""

    def __init__(self, bpm, bars, swing=0.0, tail=3.0):
        self.beat = 60 / bpm
        self.bars = bars
        self.swing = swing
        self.length = seconds(bars * 4 * self.beat)
        self.dry = np.zeros((self.length + seconds(tail), 2))
        self.wet = np.zeros_like(self.dry)

    def add(self, bar, beat, x, gain=1.0, pan=0.0, wet=0.0):
        """pan loopt van -1 (links) tot 1 (rechts), wet is hoeveel er door de galm gaat."""
        half = beat * 2 % 1
        if self.swing and abs(half - 0.5) < 0.01:   # de tussenslagen iets later
            beat += self.swing / 2
        at = seconds((bar * 4 + beat) * self.beat)
        x = x[:len(self.dry) - at]
        angle = (pan + 1) * np.pi / 4
        both = np.outer(x * gain, (np.cos(angle), np.sin(angle)))
        self.dry[at:at + len(x)] += both
        if wet:
            self.wet[at:at + len(x)] += both * wet

    def render(self, room_size=1.6, glue=1.2, low_cut=35):
        size = seconds(room_size)
        out = self.dry.copy()
        for side in range(2):
            ir = band(rng.normal(0, 1, size), 250, 5000) * np.exp(-np.arange(size) / SR * 5 / room_size)
            ir /= np.sqrt((ir ** 2).sum())
            out[:, side] += fftconvolve(self.wet[:, side], ir)[:len(out)]
        loop = out[:self.length]
        rest = out[self.length:]
        loop[:len(rest)] += rest
        # Twee keer achter elkaar door het filter, dan past het einde ook daarna nog op het begin
        loop = band(np.concatenate([loop, loop]), low_cut, None)[self.length:]
        level = np.sqrt((loop ** 2).mean())
        return drive(loop / level * 0.17, glue) * 1.0
