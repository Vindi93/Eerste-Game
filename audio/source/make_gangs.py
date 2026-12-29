"""Een eigen thema per gang, in drie lagen die precies even lang zijn en tegelijk lopen:

calm   de melodie met wat begeleiding, voor op de kaart
fight  drums en bas erbij, voor een gevecht
hot    wat erbij komt als het spannend wordt

Alle melodieën zijn hier bedacht, er zit geen bestaand liedje bij.
"""
from real import SR, drum, guitar, real, solo
from synth import *

LAYERS = ("calm", "fight", "hot")
LEVELS = {"calm": 0.1, "fight": 0.1, "hot": 0.095}   # hoe hard elke laag gemiddeld is


# ---------- Instrumenten ----------

def vibrato_saw(freq, dur, depth=0.006, rate=5.5, bright=1.0, scoop=0.0):
    """Zaagtand die na een moment begint te trillen. scoop = zoveel lager begint de toon."""
    t = time_of(dur)
    bend = 1 + depth * np.sin(2 * np.pi * rate * t) * np.clip((t - 0.12) / 0.2, 0, 1) - scoop * np.exp(-t * 28)
    phase = 2 * np.pi * np.cumsum(freq * bend) / SR
    return 0.6 * sum(np.sin(phase * k + k * 0.7) / k ** (2 - bright) for k in range(1, int(min(28, SR * 0.42 / freq)) + 1))


def shape(x, attack, release):
    t = np.arange(len(x)) / SR
    return x * np.minimum(t / attack, 1) * np.clip((len(x) / SR - t) / release, 0, 1)


def fiddle(freq, dur):
    x = vibrato_saw(freq, dur + 0.05, 0.005, 5.8, 0.9, 0.02)
    body = band(x, 250, 900) * 0.8 + band(x, 1800, 5200) * 0.7 + band(noise(dur + 0.05), 2500, 7000) * 0.03
    return shape(body, 0.018, 0.05) * 0.8


def whistle(freq, dur):
    t = time_of(dur + 0.04)
    phase = 2 * np.pi * np.cumsum(freq * (1 + 0.004 * np.sin(2 * np.pi * 5 * t) - 0.03 * np.exp(-t * 60))) / SR
    x = np.sin(phase) + 0.18 * np.sin(2 * phase) + band(noise(dur + 0.04), freq * 0.9, freq * 2.2) * 0.12
    return shape(x, 0.015, 0.04) * 0.5


def shakuhachi(freq, dur):
    """Bamboefluit: veel adem, en de toon buigt omhoog."""
    t = time_of(dur + 0.12)
    bend = 1 - 0.06 * np.exp(-t * 14) + 0.012 * np.sin(2 * np.pi * 4.6 * t) * np.clip((t - 0.35) / 0.4, 0, 1)
    phase = 2 * np.pi * np.cumsum(freq * bend) / SR
    air = band(noise(dur + 0.12), freq * 0.8, freq * 3)
    x = np.sin(phase) + 0.3 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase) + air * (0.25 + 0.9 * np.exp(-t * 18))
    return shape(x, 0.04, 0.12) * 0.5


def power_chord(freq, dur, muted=False):
    """Vervormde gitaar: grondtoon, kwint en octaaf door een oude versterker."""
    x = sum(pluck(freq * k, dur, 0.9, 0.993 if muted else 0.9995) * g for k, g in ((1, 1), (1.4983, 0.8), (2, 0.6)))
    if muted:
        x *= np.exp(-time_of(dur) * 12)[:len(x)]
    return fade_out(band(drive(band(x, 90, None), 9), 80, 3800), 0.03) * 0.5


def piano(freq, dur):
    """Vleugel: elke boventoon is iets te hoog en sterft sneller weg, met een tik van het hamertje."""
    n = dur + 0.35
    t = time_of(n)
    out = np.zeros_like(t)
    for k in range(1, int(min(14, SR * 0.42 / freq)) + 1):
        f = freq * k * (1 + 0.0004 * k * k) ** 0.5
        ring = np.exp(-t * (0.9 + 0.55 * k) * (freq / 260) ** 0.4)
        out += (np.sin(2 * np.pi * f * t) + 0.7 * np.sin(2 * np.pi * f * 1.0011 * t)) * ring / k ** 1.35
    out += band(noise(n), 700, 3500) * np.exp(-t * 120) * 0.25
    return shape(out, 0.002, 0.3) * 0.42


def choir(freq, dur, vowel="o", men=9):
    """Een tribune die meezingt, iedereen net naast de toon."""
    n = seconds(dur + 0.25)
    out = np.zeros(n + seconds(0.08))
    for _ in range(men):
        x = vibrato_saw(freq * (1 + rng.normal(0, 0.009)), dur + 0.25, 0.008, rng.uniform(4, 6), 0.9, rng.uniform(0.02, 0.07))
        at = int(rng.uniform(0, 0.07) * SR)
        out[at:at + n] += x[:n]
    size = rng.uniform(1.0, 1.08)
    formed = sum(band(out, f / size - 90 - f * 0.05, f / size + 90 + f * 0.05, 1) * g for f, g in zip(VOWELS[vowel], (1, 0.8, 0.4, 0.2)))
    formed += band(noise(len(out) / SR)[:len(out)], 500, 2500) * 0.08
    return shape(formed, 0.05, 0.22) * 1.6 / men ** 0.5


def taiko(deep=58, dur=0.9, hard=1.0):
    return drive(sweep(deep * 2.1, deep, dur, 26) * decay(dur, 5), 2.0) + band(noise(dur), 300, 5000) * decay(dur, 40) * 1.3 * hard


def wood(freq=900):
    return sweep(freq * 1.15, freq, 0.09, 80) * decay(0.09, 55) + band(noise(0.09), 1500, 5000) * decay(0.09, 130) * 0.4


def bodhran(freq=95, dur=0.3):
    """Ierse trom, met de hand gedempt."""
    return sweep(freq * 1.5, freq, dur, 35) * decay(dur, 14) + band(noise(dur), 400, 2200) * decay(dur, 70) * 0.35


def crash():
    return band(noise(1.8), 3500, 13000) * decay(1.8, 2.6, 0.003)


# ---------- Schrijven ----------

class Layers:
    """Drie even lange stukken met hetzelfde tempo."""

    def __init__(self, bpm, bars, swing=0.0, tune=1.0, loose=0.0):
        """tune = zoveel harder klinken de melodieën van line() dan hun eigen sterkte
        loose = zoveel seconden speelt iedereen hoogstens naast de tel, zoals een echte band"""
        self.loose = loose
        self.tune = {"calm": tune, "fight": 1.0, "hot": 1.5}
        self.parts = {layer: Song(bpm, bars, swing, tail=3) for layer in LAYERS}
        self.beat = 60 / bpm
        self.bars = bars

    def add(self, layer, bar, beat, x, gain=1.0, pan=0.0, wet=0.0):
        if self.loose:
            late = rng.uniform(-1, 1) * self.loose / self.beat
            if bar * 4 + beat + late > 0 and beat * 2 % 1 != 0.5:   # de swing kijkt naar de precieze tel
                beat += late
            gain *= rng.uniform(0.88, 1.1)
        self.parts[layer].add(bar, beat, x, gain, pan, wet)

    def hits(self, layer, bar, pattern, sound, gain, pan=0.0, wet=0.0):
        """Een maat in 16 stappen: x is een slag, o een zachte, - is stil."""
        for k, c in enumerate(pattern.replace(" ", "")):
            if c != "-":
                self.add(layer, bar, k / 4, sound(), gain * (0.5 if c == "o" else 1), pan, wet)

    def riff(self, layer, bar, pattern, root, gain, drive=14, wet=0.05, chugs=True, scoop=0.3):
        """Een gitaarmaat in 16 stappen, links en rechts door een andere gitarist. x is een gedempte aanslag, een
        cijfer een akkoord dat zoveel halve tonen boven root doorklinkt tot de volgende aanslag, - is wachten."""
        steps = pattern.replace(" ", "")
        for k, c in enumerate(steps):
            if c == "-" or c == "x" and not chugs:
                continue
            end = next((i for i in range(k + 1, 16) if steps[i] != "-" and (chugs or steps[i] != "x")), 16)
            for side in (0, 1):
                if c == "x":
                    x = guitar((root, root + 7), 0.14, True, drive, 4, side, scoop)
                else:
                    low = root + int(c, 16)
                    x = guitar((low, low + 7, low + 12), (end - k) / 4 * self.beat, False, drive, 3, side, scoop)
                self.add(layer, bar, k / 4, x, gain * (0.85 if c == "x" else 1), 0.85 if side else -0.85, wet)

    def line(self, layer, bar, text, instrument, gain, pan=0.0, wet=0.3, octaves=0, up=0):
        """Een melodie als "D5:1.5 E5:.5 -:1": noot en aantal tellen, - is een rust."""
        beat = 0.0
        for part in text.split():
            name, dur = part.split(":")
            if name != "-":
                freq = note(name) * 2 ** (octaves + up / 12)
                self.add(layer, bar, beat, instrument(freq, float(dur) * self.beat), gain * self.tune[layer], pan, wet)
            beat += float(dur)

    def chord(self, layer, bar, beat, names, dur, instrument, gain, pan=0.0, wet=0.2, spread=0.0):
        for i, n in enumerate(names.split()):
            self.add(layer, bar, beat + spread * i, instrument(note(n), dur * self.beat), gain, pan, wet)

    def render(self, room_size=1.6):
        """Alle lagen krijgen dezelfde versterking, zodat ze samen kloppen."""
        done = {}
        for layer, song in self.parts.items():
            size = seconds(room_size)
            out = song.dry
            for side in range(2):
                ir = band(rng.normal(0, 1, size), 250, 5000) * np.exp(-np.arange(size) / SR * 5 / room_size)
                ir /= np.sqrt((ir ** 2).sum())
                out[:, side] += fftconvolve(song.wet[:, side], ir)[:len(out)]
            loop, rest = out[:song.length], out[song.length:]
            loop[:len(rest)] += rest
            done[layer] = band(np.concatenate([loop, loop]), 35, None)[song.length:]
        return {layer: self._level(x, LEVELS[layer]) for layer, x in done.items()}

    def _level(self, x, wanted):
        """Even hard als dezelfde laag van de andere gangs, met wat meer glans en zonder harde pieken."""
        x = x + 0.7 * band(np.concatenate([x, x]), 1800, None, 1)[len(x):]
        gain = wanted / np.sqrt((x ** 2).mean())
        for _ in range(6):   # het afronden van de pieken maakt het zachter, dus een paar keer bijstellen
            out = 0.8 * np.tanh(x * gain / 0.8)
            gain *= wanted / np.sqrt((out ** 2).mean())
        return out


# ---------- De acht thema's ----------

def mafia():
    """Een donker steegje na middernacht: sluipende bas, vibrafoon, een verre trompet en een piano die iets weet."""
    s = Layers(84, 16, 0.3, 1.5, 0.008)
    a = [("D2 A2 C#3", "F3 A3 C#4 E4"), ("Eb2 Bb2 D3", "G3 Bb3 D4"), ("B1 F2 A2", "F3 A3 D4"), ("A1 E2 G2", "G3 Bb3 C#4")]
    b = [("G1 D2 Bb2", "Bb3 D4 E4"), ("F2 D2 A1", "A3 D4 F4"), ("E2 B1 D2", "G#3 D4 F4"), ("A1 Bb1 C#2", "G3 C#4 Eb4")]
    bass, vibes, keys = real(32, 100, 0.3, 40), real(11, 70, 1.5, 65), real(0, 62, 1.2, 60)
    for bar in range(16):
        walk, chord = (b if 8 <= bar < 12 else a)[bar % 4]
        names = chord.split()
        for beat, n in zip((0, 1.5, 3), walk.split()):
            s.add("calm", bar, beat, bass(note(n), 0.9 * s.beat), 0.95)
        for i, n in enumerate(names):
            s.add("calm", bar, 0.5 + i, vibes(note(n) * 2, 1.4), 0.3, 0.4, 0.8)
        s.chord("calm", bar, 1.5 if bar % 2 else 2.5, chord, 0.4, keys, 0.2, -0.3, 0.5)
        s.hits("calm", bar, "--x- --x- --x- --xo", lambda: drum(44, 60, 40), 0.1, 0.3, 0.2)   # de tikkende klok
        s.hits("calm", bar, "---- x--- ---- x---", lambda: drum(37, 70, 40), 0.12, -0.2, 0.7)
        # Gevecht: een sluipende loop van strijkers onder een zenuwachtig bekken
        r = note(walk.split()[0])
        for k, step in enumerate((1, 1, 1.189, 1, 1.4983, 1, 1.189, 1)):
            s.add("fight", bar, k / 2, real(42, 118, 0.1, 45)(r * 2 * step, 0.13), 0.42 if k % 4 == 0 else 0.3, -0.35, 0.25)
            s.add("fight", bar, k / 2, real(45, 110, 0.4, 60)(r * 4 * step, 0.2), 0.26, 0.35, 0.35)
        s.hits("fight", bar, "x--- x-ox --x- x-ox".replace("x-ox", "x-o-"), lambda: drum(51, 90), 0.24, 0.35, 0.1)
        s.hits("fight", bar, "x--- --x- --x- ----" if bar % 2 else "x--- ---- x-x- ----", lambda: drum(36, 110), 0.6)
        s.hits("fight", bar, "---- x--o ---- x-oo" if bar % 4 == 3 else "---- x--- -o-- x---", lambda: drum(38, 100), 0.45, 0.05, 0.25)
        s.add("fight", bar, 0, real(47, 115, 1.2, 45)(r * 2 if r < 60 else r, 0.8), 0.45, 0, 0.5)
        s.chord("fight", bar, 1.5, chord, 0.22, real(59, 115, 0.2), 0.16, 0.2, 0.4)
        # Spannend: trillende strijkers, lage hoorns en een piano die blijft hameren
        s.chord("hot", bar, 0, chord, 3.95, real(44, 105, 0.3), 0.3, -0.3, 0.4)
        for k in range(16):
            s.add("hot", bar, k / 4, real(0, 100, 0.2)(note(names[(0, 1, 2, 1)[k % 4]]) * 2, 0.12), 0.3 if k % 4 == 0 else 0.2, 0.35, 0.25)
        s.add("hot", bar, 0, real(60, 118, 0.4, 45)(r * 2, 1.8 * s.beat), 0.5, 0, 0.4)
        s.hits("hot", bar, "x--x --x- x--x --xx", lambda: drum(41, 105), 0.42, -0.2, 0.25)
        if bar % 4 == 0:
            s.add("hot", bar, 0, real(14, 90, 3, 60)(note("D4") if bar != 8 else note("G3"), 2), 0.4, 0.2, 0.6)
    far, low_reed = real(59, 88, 0.3, 69), real(71, 75, 0.3, 65)
    tune = "A4:2.5 Bb4:.5 A4:.5 F4:.5 G4:3 -:1 F4:1.5 E4:.5 D4:2 C#4:1.5 Bb3:.5 C#4:1 -:1"
    s.line("calm", 0, tune, far, 0.34, 0.15, 1.1)
    s.line("calm", 4, "-:1 D5:.5 E5:.5 F5:1 A5:1 -:1 G5:.5 F5:.5 D5:1 Bb4:1 -:1 F5:.5 D5:.5 B4:2 -:1 C#5:.5 E5:.5 G5:1 Bb5:1", keys, 0.42, -0.25, 0.8)
    s.line("calm", 8, "D5:2 E5:1 D5:1 A4:3 -:1 G#4:1.5 B4:.5 D5:1 F5:1 Eb5:2 C#5:1.5 -:.5", low_reed, 0.34, 0.1, 0.9)
    s.line("calm", 12, tune, far, 0.32, 0.15, 1.1)
    s.line("calm", 12, "-:4 -:2 D6:.5 Bb5:.5 G5:1 -:4 -:2 G5:.5 E5:.5 C#5:1", keys, 0.34, -0.25, 0.8)
    s.line("hot", 8, "D5:2 E5:1 D5:1 A4:3 -:1 G#4:1.5 B4:.5 D5:1 F5:1 Eb5:2 C#5:1.5 -:.5", real(56, 110, 0.2, 69), 0.55, 0.1, 0.5)
    s.line("hot", 12, tune, real(56, 110, 0.2, 69), 0.55, 0.1, 0.5)
    return s.render(3.2)


def yakuza():
    """Taiko, koto en een bamboefluit."""
    s = Layers(100, 18)
    figure = ["D4 A4 Bb4 D5 A4 Bb4 G4 A4", "D4 G4 A4 Bb4 A4 G4 Eb4 D4", "G3 D4 Eb4 G4 A4 G4 Eb4 D4", "A3 D4 Eb4 A4 Bb4 A4 G4 Eb4"]
    for bar in range(18):
        for k, n in enumerate(figure[bar % 4].split()):
            if bar % 6 != 5 or k < 5:
                s.add("calm", bar, k / 2, pluck(note(n), 1.3, 0.8, 0.997), 0.32 if k % 4 == 0 else 0.22, -0.3, 0.4)
        s.add("calm", bar, 0, upright(note("D2" if bar % 4 < 2 else "G1" if bar % 4 == 2 else "A1"), 1.6), 0.8)
        s.add("calm", bar, 0, taiko(52, 1.2, 0.4), 0.4, 0, 0.5)
        if bar % 2:
            s.add("calm", bar, 3, wood(), 0.2, 0.4, 0.6)
            s.add("calm", bar, 3.5, wood(1050), 0.14, 0.4, 0.6)
        for beat, g in ((0, 1), (0.75, 0.55), (1.5, 0.8), (2, 1), (2.75, 0.55), (3, 0.7), (3.5, 0.8)) if bar % 2 == 0 else ((0, 1), (1, 0.7), (1.5, 0.7), (2.5, 1), (3, 0.6), (3.25, 0.6), (3.5, 0.8), (3.75, 0.8)):
            s.add("fight", bar, beat, taiko(60, 0.8), 0.7 * g, 0, 0.35)
        for k in range(8):
            s.add("fight", bar, k / 2, wood(760 if k % 2 else 900), 0.22 if k % 2 == 0 else 0.13, 0.45, 0.2)
        for k in range(8):
            s.add("fight", bar, k / 2, synth_bass(note("D2") if bar % 4 < 2 else note("G1") * (1 if k < 6 else 1.06), 0.2, 4, 700), 0.22)
        for k in range(16):   # rollende trommels links en rechts
            s.add("hot", bar, k / 4, taiko(95 if k % 4 else 80, 0.3), (0.42 if k % 4 == 0 else 0.22) * (1 + 0.6 * (bar % 2) * k / 16), -0.5 if k % 2 else 0.5, 0.3)
        for k in range(16):
            s.add("hot", bar, k / 4, strings(note(("D4", "Eb4", "D4", "A4")[k % 4]), 0.05, 0.01), 0.34, 0.3, 0.2)
        if bar % 6 == 0:
            s.add("hot", bar, 0, crash(), 0.22, 0.2, 0.3)
    # Losse pianonoten met veel stilte ertussen
    for bar, n in enumerate("D3,A3 - G3,D4 - D3,Bb3 A5:.5,G5:.5,Eb5:1 D3,A3 - Eb3,Bb3 - G3,D4 Bb5:.5,A5:.5,D5:1 D3,A3 - G3,D4 - A2,Eb4 Eb5:.5,D5:.5,A4:1".split()):
        if ":" in n:
            s.line("calm", bar, "-:2 " + n.replace(",", " "), piano, 0.1, 0.15, 0.8)
        elif n != "-":
            s.chord("calm", bar, 0, n.replace(",", " "), 3.6, piano, 0.11, 0.15, 0.7, 0.5)
    s.line("calm", 0, "D5:3 Eb5:.5 D5:.5 A4:4 -:2 G4:1 A4:1 Bb4:2.5 A4:.5 G4:1 A4:3.5 -:.5", shakuhachi, 0.42, 0.25, 0.8)
    s.line("calm", 6, "A5:3 G5:.5 Eb5:.5 D5:4 -:1 Eb5:1 G5:1 A5:1 Bb5:2 A5:2 G5:1 Eb5:1 D5:2", shakuhachi, 0.38, 0.25, 0.8)
    s.line("calm", 12, "D5:2 A4:1 Bb4:1 G4:3 -:1 Eb5:2 D5:1 Bb4:1 A4:4 G4:1 A4:1 Eb4:2 D4:3.5 -:.5", shakuhachi, 0.42, 0.25, 0.8)
    s.line("hot", 12, "D4:2 A3:1 Bb3:1 G3:4 Eb4:2 D4:1 Bb3:1 A3:4 G3:1 A3:1 Eb3:2 D3:4", brass, 0.4, 0, 0.4)
    return s.render(2.2)


def bikers():
    """Metal in lage B: gitaren als kettingzagen, dubbele basdrum, en een breuk op halve snelheid."""
    s = Layers(144, 28, tune=1.3, loose=0.004)
    fast = ("0-xx x-xx 1-xx x-xx", "0-xx x-xx 6-5- 3-1-", "0-xx x-xx 1-xx x-xx", "xx3- xx1- xx6- 5-3-")
    gallop = ("x-xx x-xx 0--- 1---", "x-xx x-xx 3--- 1---", "x-xx x-xx 0--- 6---", "x-xx 5--- 3--- 1---")
    slow = ("0--- ---- --xx 1---", "0--- ---- 6--- 5---", "0--- ---- --xx 1---", "3--- ---- 1--- x-x-")
    bass = real(34, 118, 0.05, 38)
    for bar in range(28):
        half = 16 <= bar < 24
        steps = (slow if half else gallop if 8 <= bar < 16 else fast)[bar % 4]
        root = 35 + (3 if 12 <= bar < 16 else 0)   # B, en even naar D
        r = note("B1") * 2 ** ((root - 35) / 12)
        # Rustig: dezelfde riff zonder het gedempte hakken, log en zwaar
        s.riff("calm", bar, steps, root, 0.42, 9, 0.2, False)
        s.hits("calm", bar, "x--- ---- --x- ----", lambda: drum(36, 118, 16), 0.5)
        s.hits("calm", bar, "---- ---- x--- ----", lambda: drum(38, 118, 16), 0.45, 0, 0.5)
        s.hits("calm", bar, "x--- x--- x--- x---", lambda: drum(51, 90), 0.14, 0.35, 0.2)
        for k, c in enumerate(steps.replace(" ", "")):
            if c != "-":
                up = 0 if c == "x" else int(c)
                s.add("fight", bar, k / 4, bass(r * 2 ** (up / 12), 0.12 if c == "x" else 0.3), 0.42)
                if c != "x":
                    s.add("calm", bar, k / 4, bass(r * 2 ** (up / 12), s.beat * 1.5), 0.34)
        # Gevecht
        s.riff("fight", bar, steps, root, 0.62, 22)
        kicks = "x--- --x- --xx x---" if half else "x-xx x-xx x-xx x-xx" if bar % 4 != 3 else "xxxx xxxx xxxx xxxx"
        s.hits("fight", bar, kicks, lambda: drum(36, 122, 16), 0.5)
        s.hits("fight", bar, kicks, lambda: kick(55, 260, 0.1), 0.2)   # de harde tik van de klopper
        s.hits("fight", bar, "---- ---- x--- ----" if half else "---- x--- ---- x---" if bar % 4 != 3 else "---- x--- x-x- xxxx", lambda: drum(38, 124, 16), 0.68, 0, 0.22)
        s.hits("fight", bar, "x--- x--- x--- x---", lambda: drum(49 if half else 46, 105, 16), 0.2 if half else 0.24, 0.4, 0.1)
        if bar % 4 == 0:
            s.add("fight", bar, 0, drum(49, 122, 16, 1.6), 0.4, -0.4, 0.2)
        # Spannend: de drummer slaat door, en een derde gitaar scheurt eroverheen
        s.hits("hot", bar, "xxxx xxxx xxxx xxxx", lambda: drum(36, 118, 16), 0.32)
        s.hits("hot", bar, "--x- --x- --x- --x-" if not half else "---- x--- ---- x-xx", lambda: drum(38, 112, 16), 0.32, 0, 0.15)
        s.hits("hot", bar, "x-x- x-x- x-x- x-x-", lambda: drum(53, 100), 0.16, -0.4, 0.1)
        s.riff("hot", bar, steps, root + 12, 0.3, 18, 0.15, False, 0.1)
        if bar % 2 == 0:
            s.add("hot", bar, 0, drum(57, 120, 16, 1.6), 0.3, 0.45, 0.2)
        if bar % 8 == 7:
            s.hits("hot", bar, "xx-- ---- ---- ----", lambda: drum(50, 122, 16), 0.5, -0.4, 0.2)
            s.hits("hot", bar, "--xx xx-- ---- ----", lambda: drum(47, 122, 16), 0.5, 0, 0.2)
            s.hits("hot", bar, "---- --xx xxxx xxxx", lambda: drum(43, 122, 16), 0.5, 0.4, 0.2)
    wail, high = solo(8, 0.4), solo(14, 0.5)
    s.line("calm", 8, "B4:3 C5:1 D5:2 C5:1 B4:1 F#4:3 G4:1 F5:2 E5:1 C5:1 D5:3 F5:1 F#5:2 F5:1 D5:1 A4:3 C5:1 B4:2 -:2", wail, 0.34, 0.1, 0.7)
    s.line("calm", 20, "B4:4 -:1 F5:1 E5:1 C5:1 B4:4 D5:2 C5:2", wail, 0.34, 0.1, 0.7)
    lick = "B5:.5 C6:.5 B5:.5 G5:.5 F#5:.5 G5:.5 F#5:.5 D5:.5 B4:.5 D5:.5 F#5:.5 B5:.5 C6:.5 B5:.5 A5:.5 G5:.5 F#5:1 B5:1 C6:1 B5:1 D6:.5 C6:.5 B5:.5 G5:.5 F5:.5 E5:.5 D5:.5 C5:.5"
    under = "G5:.5 A5:.5 G5:.5 E5:.5 D5:.5 E5:.5 D5:.5 B4:.5 F#4:.5 B4:.5 D5:.5 G5:.5 A5:.5 G5:.5 F#5:.5 E5:.5 D5:1 G5:1 A5:1 G5:1 B5:.5 A5:.5 G5:.5 E5:.5 D5:.5 C5:.5 B4:.5 A4:.5"
    for bar in (0, 4, 24):
        s.line("hot", bar, lick, high, 0.42, -0.25, 0.3)
        s.line("hot", bar, under, high, 0.34, 0.25, 0.3)
    s.line("hot", 16, "B5:3 A5:.5 F#5:.5 F5:2 E5:2 D6:3 C6:1 B5:4 F#6:3 E6:1 F6:2 E6:1 C6:1 B5:3 D6:1 F#5:4", high, 0.46, 0, 0.45)
    return s.render(1.4)


def skinheads():
    """Een zweterig zaaltje: ska met een orgel en echte blazers, en rauwe straatpunk zodra het erop aankomt."""
    s = Layers(136, 24, 0.12, 1.3, 0.007)
    chords = [("A1", "A3 C4 E4"), ("A1", "A3 C4 E4"), ("D2", "A3 D4 F4"), ("E2", "G#3 B3 E4"), ("A1", "A3 C4 E4"), ("F1", "A3 C4 F4"), ("D2", "A3 D4 F4"), ("E2", "G#3 D4 E4")]
    bass, organ_, clean = real(33, 108, 0.06, 42), real(17, 90, 0.05), real(27, 112, 0.03, 57)
    for bar in range(24):
        root, chord = chords[bar % 8]
        r = note(root)
        third = 1.26 if root in ("E2", "F1") else 1.189
        for beat, k in ((0, 1), (1, third), (2, 1.4983), (2.5, 1.6818 if third < 1.2 else 1.4983), (3, third), (3.5, 1.4983)):
            s.add("calm", bar, beat, bass(r * k, 0.4 * s.beat if beat % 1 or beat == 2 else 0.8 * s.beat), 0.8)
        for beat in (0.5, 1.5, 2.5, 3.5):
            s.chord("calm", bar, beat, chord, 0.2, clean, 0.36, -0.45, 0.12, 0.012)
            s.chord("calm", bar, beat, chord, 0.3, organ_, 0.17, 0.45, 0.2)
        s.hits("calm", bar, "---- ---- x--- ----", lambda: drum(36, 105, 8), 0.5)
        s.hits("calm", bar, "---- ---- x--- ----" if bar % 4 != 3 else "---- ---- x--- x-xx", lambda: drum(37 if bar % 4 != 3 else 38, 105, 8), 0.4, 0, 0.25)
        s.hits("calm", bar, "o-x- o-x- o-x- o-x-", lambda: drum(42, 90), 0.2, 0.3)
        if bar % 8 == 0:
            s.add("calm", bar, 0, drum(49, 95, 8, 1.4), 0.16, 0.3, 0.2)
        # Gevecht: twee gitaren op standje rauw en een drummer die rechtdoor gaat
        low = {"A1": 45, "D2": 50, "E2": 40, "F1": 41}[root]
        s.riff("fight", bar, "0-0- 0-0- 0-0- 0-0-" if bar % 8 < 6 else "0--- --0- --0- 0---", low, 0.5, 8, 0.1, True, 0.0)
        for k in range(8):
            s.add("fight", bar, k / 2, real(34, 118, 0.04, 42)(r, 0.2), 0.42)
        s.hits("fight", bar, "x--- --x- x-x- ----" if bar % 2 else "x--- --x- x--- --x-", lambda: drum(36, 118, 16), 0.6)
        s.hits("fight", bar, "---- x--- ---- x---" if bar % 4 != 3 else "---- x--- --x- xxxx", lambda: drum(38, 118, 8), 0.6, 0, 0.2)
        s.hits("fight", bar, "x-x- x-x- x-x- x-x-", lambda: drum(46, 88), 0.2, 0.35)
        if bar % 4 == 0:
            s.add("fight", bar, 0, drum(49, 118, 8, 1.5), 0.34, -0.35, 0.15)
        # Spannend: laarzen op een houten vloer en dubbel tempo
        s.hits("hot", bar, "x--- x--- x--- x---", lambda: drum(41, 122, 16), 0.6, 0, 0.35)
        s.hits("hot", bar, "--x- --x- --x- --x-", lambda: drum(38, 110, 8), 0.36, 0, 0.2)
        s.riff("hot", bar, "0--- ---- 0--- ----", low + 12, 0.34, 7, 0.15, False, 0.0)
        s.hits("hot", bar, "x--- x--- x--- x---", lambda: drum(57, 95, 8), 0.14, 0.4, 0.1)
    horns = "A4:.5 C5:.5 E5:1 D5:.5 C5:.5 A4:1 -:.5 A4:.5 C5:.5 D5:.5 E5:2 F5:1 D5:1 A4:1 D5:1 E5:1.5 D5:.5 B4:2"
    tenor, bone, top = real(66, 108, 0.12, 60), real(57, 108, 0.12, 55), real(56, 104, 0.12, 69)
    for bar in (0, 8, 16):   # tenorsax voorop, in het refrein de trompet en trombone erbij
        s.line("calm", bar, horns, tenor, 0.44, 0.1, 0.3, -1)
        if bar:
            s.line("calm", bar, horns, bone, 0.3, -0.25, 0.3, -1)
            s.line("calm", bar, horns, top, 0.24, 0.3, 0.3)
    s.line("calm", 12, "E5:1 C5:.5 A4:.5 C5:1 E5:1 F5:1.5 E5:.5 C5:2 D5:.5 E5:.5 F5:1 E5:.5 D5:.5 A4:1 B4:1 D5:1 G#4:2", organ_, 0.4, 0.3, 0.3)
    s.line("hot", 0, horns, solo(7, 0.25, second=12), 0.56, 0, 0.25)
    s.line("hot", 8, horns, tenor, 0.54, 0.2, 0.25, -1)
    s.line("hot", 8, horns, top, 0.48, -0.2, 0.25)
    s.line("hot", 12, "A5:1 E5:.5 G5:.5 A5:1 C6:1 A5:1.5 G5:.5 F5:1 C5:1 D5:.5 F5:.5 A5:1 F5:.5 D5:.5 A5:1 G#5:1 B5:1 E5:2", solo(7, 0.3), 0.56, 0, 0.3)
    s.line("hot", 20, "A5:1 E5:.5 G5:.5 A5:1 C6:1 A5:1.5 G5:.5 F5:1 C5:1 D5:.5 F5:.5 A5:1 F5:.5 D5:.5 A5:1 G#5:1 B5:1 E5:2", solo(7, 0.3), 0.56, 0, 0.3)
    return s.render(0.9)


def hooligans():
    """Een clublied voor een vol stadion: de tribune zingt, een orkest valt in, en het laatste refrein gaat een toon omhoog."""
    s = Layers(104, 24, loose=0.006)
    verse = [("D2", "D4 F#4 A4"), ("A1", "C#4 E4 A4"), ("B1", "D4 F#4 B4"), ("G1", "D4 G4 B4")]
    chorus = [("G1", "D4 G4 B4"), ("A1", "C#4 E4 A4"), ("D2", "D4 F#4 A4"), ("B1", "D4 F#4 B4"), ("G1", "D4 G4 B4"), ("A1", "C#4 E4 A4"), ("D2", "D4 F#4 A4"), ("D2", "D4 F#4 A4")]
    # Het couplet is voor een paar stemmen, het refrein voor de hele tribune: lange noten en grote sprongen
    song = "D4:1.5 E4:.5 F#4:1 A4:1 E4:3 -:1 D4:1.5 E4:.5 F#4:1 B4:1 A4:1 G4:2 -:1"
    refrain = "B4:2 A4:1 G4:1 A4:3 E4:1 F#4:1.5 G4:.5 A4:1 D5:1 B4:3 -:1 B4:1 B4:1 D5:1 B4:1 A4:1.5 G4:.5 F#4:1 E4:1 D4:4 -:2 D4:1 D4:1"
    under = "G4:2 F#4:1 D4:1 E4:3 C#4:1 D4:1.5 E4:.5 F#4:1 A4:1 F#4:3 -:1 G4:1 G4:1 B4:1 G4:1 E4:1.5 E4:.5 D4:1 C#4:1 A3:4 -:2 A3:1 A3:1"
    crowd = lambda vowel, men: lambda f, d: choir(f, d, vowel, men)
    for bar in range(24):
        root, chord = verse[bar % 4] if bar < 8 else chorus[bar % 8]
        lift = 2 ** (2 / 12) if bar >= 16 else 1   # het laatste refrein
        r = note(root) * lift
        for beat, k, d in ((0, 2, 1.7), (2, 3 if bar % 2 else 2, 1.7)):
            s.add("calm", bar, beat, upright(r * k, d * s.beat), 0.75)
        for i, n in enumerate(chord.split()):
            f = note(n) * lift
            s.add("calm", bar, 0, real(48, 80, 0.6)(f, 3.8 * s.beat), 0.17 if bar < 8 else 0.26, 0.4 - 0.4 * i, 0.5)
            s.add("fight", bar, 0, real(48, 110, 0.4)(f * 2, 3.8 * s.beat), 0.24, 0.4 - 0.4 * i, 0.4)
            for k in range(8):   # strijkers die blijven stuwen
                s.add("hot", bar, k / 2, real(48, 118, 0.12)(f * 2, 0.16), 0.24, 0.4 - 0.4 * i, 0.3)
        s.add("calm", bar, 0, real(60, 90, 0.5, 50)(r * 2, 3.6 * s.beat), 0.24 if bar < 8 else 0.36, -0.3, 0.5)
        s.add("fight", bar, 0, real(47, 122, 1.0, 45)(r * (2 if r < 60 else 1), 1.2), 0.6, 0, 0.5)
        s.add("fight", bar, 3.5, real(47, 105, 0.6, 45)(r * (2 if r < 60 else 1), 0.4), 0.4, 0, 0.5)
        s.add("hot", bar, 0, real(57, 122, 0.3, 45)(r * 2, 1.9 * s.beat), 0.45, 0.2, 0.4)
        s.add("hot", bar, 2, real(57, 118, 0.3, 45)(r * 3, 1.9 * s.beat), 0.36, 0.2, 0.4)
        if bar % 8 == 0 and bar:   # klokken en een grote klap bij elk refrein
            s.add("calm", bar, 0, real(14, 100, 3, 62)(note("D4") * lift, 2.5), 0.34, 0.3, 0.7)
            s.add("calm", bar, 0, drum(49, 105, 48, 2.4), 0.3, 0, 0.5)
        if bar % 8 == 7:   # een roffel die het refrein aankondigt
            for k in range(16):
                s.add("calm", bar, k / 4, drum(38, 70 + 3 * k, 48), 0.08 + 0.02 * k, -0.1, 0.4)
                s.add("fight", bar, 2 + k / 8, real(47, 80 + 2 * k, 0.4, 45)(note("A2") * lift, 0.12), 0.16 + 0.025 * k, 0, 0.4)
        s.add("calm", bar, 0, tom(58, 0.5), 0.4, 0, 0.5)
        for beat in ((0, 1, 2, 2.5, 3) if bar % 4 == 3 else (1, 3)):   # klap, klap, klapklapklap
            s.add("calm", bar, beat, clap(), 0.3, 0.1, 0.55)
        for beat in (0, 2, 2.5) if bar % 2 else (0, 2):
            s.add("fight", bar, beat, drum(36, 120, 16), 0.75, 0, 0.2)
        for beat in (1, 3):
            s.add("fight", bar, beat, drum(38, 120, 16), 0.55, 0, 0.4)
            s.add("fight", bar, beat, clap(), 0.45, -0.2, 0.45)
        for beat in (1.5, 1.75, 3.5, 3.75):   # de roffel van een fanfare
            s.add("fight", bar, beat, drum(38, 85, 48), 0.24, 0.15, 0.3)
        for k in range(8):
            s.add("fight", bar, k / 2, real(34, 110, 0.05, 42)(r, 0.24), 0.36)
        s.riff("fight", bar, "0--- ---- 0--- 0-0-", round(69 + 12 * np.log2(r * 2 / 440)) - (12 if r > 60 else 0), 0.3, 8, 0.15, True, 0.0)
        for i, n in enumerate(chord.split()):
            for beat in (0, 2):
                s.add("fight", bar, beat, real(61, 112, 0.2)(note(n) * lift, 0.9 * s.beat), 0.24, -0.1 + i * 0.15, 0.35)
        for k in range(8):   # stampende voeten en trommels op de tribune
            s.add("hot", bar, k / 2, tom((62, 100)[k % 2], 0.3), 0.5 if k % 2 == 0 else 0.26, 0.35 if k % 2 else -0.35, 0.35)
        for beat in (0, 2):
            s.add("hot", bar, beat, drum(57, 110, 16, 1.4), 0.2, 0.35, 0.2)
        if bar % 4 == 0:
            s.add("hot", bar, 0, drum(49, 124, 48, 2.4), 0.45, 0, 0.4)
    trumpets, horns = real(56, 108, 0.15, 69), real(60, 112, 0.3, 57)
    for bar in (0, 4):
        s.line("calm", bar, song, crowd("o", 6 + bar), 0.5, 0, 0.5, -1)
        s.line("hot", bar, song, crowd("a", 12), 0.4, 0, 0.4)
        s.line("hot", bar, song, horns, 0.4, -0.2, 0.4)
    s.line("calm", 4, song, horns, 0.34, 0.25, 0.6)
    for bar, up in ((8, 0), (16, 2)):
        s.line("calm", bar, refrain, crowd("a", 16), 0.5, 0, 0.7, -1, up)
        s.line("calm", bar, refrain, crowd("o", 9), 0.24, 0.35, 0.8, 0, up)   # de hoge stemmen achteraan
        s.line("calm", bar, under, crowd("o", 10), 0.36, -0.3, 0.7, -1, up)
        s.line("hot", bar, refrain, crowd("a", 16), 0.42, 0.1, 0.5, 0, up)
        s.line("hot", bar, under, crowd("o", 10), 0.3, -0.3, 0.5, 0, up)
        s.line("hot", bar, refrain, trumpets, 0.34, 0.25, 0.4, 0, up)
        s.line("hot", bar, under, horns, 0.36, -0.25, 0.4, 0, up)
    s.line("calm", 8, under, horns, 0.3, 0.25, 0.6)
    s.line("calm", 16, refrain, trumpets, 0.3, 0.25, 0.6, 0, 2)
    s.line("fight", 16, "D5:4 C#5:4 D5:4 F#5:4 G5:4 A5:4 A5:4 A5:4", real(48, 118, 0.4, 72), 0.4, 0.2, 0.5, 0, 2)
    return s.render(2.8)


def irish():
    """Een snelle jig op viool en fluit, met een handtrom. Elke tel is in drieën verdeeld."""
    s = Layers(118, 24)
    third = 1 / 3

    def jig(layer, bar, text, instrument, gain, pan, octaves=0):
        for k, n in enumerate(text.split()):
            if n not in "-_":
                hold = 1
                notes = text.split()
                while k + hold < len(notes) and notes[k + hold] == "_":
                    hold += 1
                s.add(layer, bar, k * third, instrument(note(n) * 2 ** octaves, hold * third * s.beat * 0.95), gain, pan, 0.25)

    a = "E4 G4 B4 E5 _ D5 B4 A4 G4 A4 _ B4 " + "D5 _ B4 A4 G4 E4 G4 F#4 E4 D4 _ _ " \
        + "E4 G4 B4 E5 _ F#5 G5 F#5 E5 D5 _ B4 " + "A4 B4 A4 G4 E4 F#4 E4 _ _ E4 _ _"
    b = "G5 _ E5 F#5 E5 D5 E5 _ B4 D5 B4 A4 " + "G4 A4 B4 D5 _ E5 B4 _ _ A4 G4 A4 " \
        + "G5 F#5 E5 F#5 _ D5 E5 D5 B4 A4 _ G4 " + "E4 G4 A4 B4 A4 F#4 E4 _ _ E4 _ _"
    roots = {"a": "E2 D2 E2 E2".split(), "b": "G2 D2 G2 E2".split()}
    fills = {"E2": "E3 B3 E4 G4", "D2": "D3 A3 D4 F#4", "G2": "G3 B3 D4 G4"}
    for part, bar0 in enumerate(range(0, 24, 4)):
        kind = "aabbab"[part]
        tune = a if kind == "a" else b
        jig("calm", bar0, tune, fiddle if part % 2 == 0 else whistle, 0.42 if part % 2 == 0 else 0.4, 0.2 if part % 2 == 0 else -0.2, 0 if part % 2 == 0 else 1)
        jig("fight", bar0, tune, fiddle, 0.3, -0.3, 0 if part % 2 else -1)
        jig("hot", bar0, tune, fiddle, 0.36, 0.35, 1)
        for i in range(4):
            bar = bar0 + i
            root = roots[kind][i]
            for beat in range(4):
                s.add("calm", bar, beat, upright(note(root) * (1.5 if beat % 2 else 1), 0.42), 0.6)
                for k, n in enumerate(fills[root].split()):
                    s.add("calm", bar, beat + 0.01 * k, pluck(note(n), 0.5, 0.7, 0.995), 0.13, -0.35, 0.2)
                    s.add("calm", bar, beat + 2 * third, pluck(note(n), 0.2, 0.7, 0.99), 0.08, -0.35, 0.2)
                for k, g in ((0, 0.6), (1, 0.18), (2, 0.34)):
                    s.add("calm", bar, beat + k * third, bodhran(85 if k == 0 else 120), g * 0.7, 0.1, 0.2)
                    s.add("fight", bar, beat + k * third, bodhran(75 if k == 0 else 105, 0.35), g * 1.1, -0.1, 0.25)
                    s.add("hot", bar, beat + k * third, tom((70, 95, 120)[k], 0.25), 0.4 if k == 0 else 0.26, (k - 1) * 0.4, 0.25)
                    s.add("hot", bar, beat + k * third, hat(0.05, 60), 0.2)
                s.add("fight", bar, beat, kick(46, 160), 0.6)
                if beat % 2:
                    s.add("fight", bar, beat, snare(0.2, 190), 0.45, 0, 0.2)
                    s.add("fight", bar, beat, clap(), 0.25, 0.2, 0.3)
            s.add("fight", bar, 0, power_chord(note(root), 1.9 * s.beat), 0.26, 0.3, 0.1)
            s.add("fight", bar, 2, power_chord(note(root), 1.9 * s.beat), 0.26, 0.3, 0.1)
            for beat in range(4):
                s.add("hot", bar, beat, power_chord(note(root) * 2, 0.3, True), 0.4, -0.35)
                s.add("hot", bar, beat + 2 * third, power_chord(note(root) * 2, 0.14, True), 0.3, -0.35)
        s.add("hot", bar0, 0, crash(), 0.26, 0, 0.2)
    return s.render(1.4)


def miami():
    """Een feest op het strand: een piano die niet stil kan zitten, conga's, koebel en blazers."""
    s = Layers(116, 24, tune=1.3, loose=0.006)
    verse = [("C2", "C E G"), ("F1", "C F A"), ("G1", "B D G"), ("F1", "C F A")]
    lift = [("A1", "C E A"), ("D2", "D F A"), ("G1", "D F B"), ("C2", "C E G")]
    keys, bass = real(0, 106, 0.25, 72), real(33, 110, 0.06, 40)
    for bar in range(24):
        root, chord = (lift if 8 <= bar < 12 or 20 <= bar else verse)[bar % 4]
        r = note(root)
        low, mid, high = chord.split()
        # De montuno: octaven en akkoorden om en om, bijna altijd naast de tel
        for k, step in enumerate((0, 2, 3, 5, 7, 9, 11, 13, 15)):
            if k % 2 == 0:
                names = f"{high}4 {high}5" if k % 4 == 0 else f"{low}4 {low}5"
            else:
                names = f"{low}5 {mid}5"
            s.chord("calm", bar, step / 4, names, 0.24, keys, 0.4 if k % 2 == 0 else 0.3, -0.15, 0.15)
        for beat, k in ((0, 1), (1.5, 1.4983), (3, 2 if r < 60 else 1)):
            s.add("calm", bar, beat, bass(r * k, 0.9 * s.beat if beat else 1.2 * s.beat), 0.7)
        s.hits("calm", bar, "x--- --x- --x- x---" if bar % 2 else "--x- --x- x--- --x-", lambda: drum(75, 95), 0.22, 0.4, 0.3)
        s.hits("calm", bar, "--o- x-o- --o- x-xx", lambda: drum(62, 100), 0.34, 0.3, 0.15)
        s.hits("calm", bar, "---- ---- ---- --xx", lambda: drum(64, 105), 0.36, -0.3, 0.15)
        s.hits("calm", bar, "x-ox x-ox x-ox x-ox", lambda: drum(70, 80), 0.14, -0.4)
        s.hits("calm", bar, "x--- x--- x--- x---", lambda: drum(36, 95), 0.34)
        # Gevecht: de dansvloer gaat open
        s.hits("fight", bar, "x--- x--- x--- x---", lambda: drum(36, 122, 16), 0.72)
        s.hits("fight", bar, "---- x--- ---- x---", lambda: drum(38, 112), 0.42, 0, 0.25)
        s.hits("fight", bar, "---- x--- ---- x---", clap, 0.24, 0.1, 0.35)
        s.hits("fight", bar, "--x- --x- --x- --x-", lambda: drum(46, 100), 0.3, 0.25)
        s.hits("fight", bar, "x-x- x-xx -xx- x-x-", lambda: drum(56, 100), 0.2, -0.35, 0.15)
        for step, k in ((0, 1), (3, 1), (6, 1.4983), (8, 2), (11, 1), (14, 1.4983)):
            s.add("fight", bar, step / 4, real(34, 120, 0.05, 40)(r * k if r * k < 110 else r, 0.3), 0.5)
        s.chord("fight", bar, 0, f"{low}4 {mid}4 {high}4", 0.3, real(61, 112, 0.15), 0.2, 0.2, 0.3)
        if bar % 4 == 3:   # de timbales kondigen het volgende stuk aan
            s.hits("fight", bar, "---- ---- xxx- xxxx", lambda: drum(65, 118), 0.42, 0.3, 0.3)
            s.hits("fight", bar, "---- ---- ---x ----", lambda: drum(66, 118), 0.42, -0.2, 0.3)
        if bar % 4 == 0:
            s.add("fight", bar, 0, drum(49, 115, 0, 1.5), 0.3, -0.3, 0.2)
        # Spannend: carnaval
        s.hits("hot", bar, "xoxx oxxo xoxx oxxx", lambda: drum(63, 108), 0.32, 0.4, 0.15)
        s.hits("hot", bar, "x--- ---x --x- ---x", lambda: drum(41, 118), 0.5, -0.1, 0.25)
        s.hits("hot", bar, "xoox xoox xoox xoox", lambda: drum(54, 95), 0.18, -0.4, 0.1)
        for k in range(16):
            s.add("hot", bar, k / 4, keys(note(f"{(low, mid, high, mid)[k % 4]}{6 if k % 8 >= 4 else 5}"), 0.12), 0.3 if k % 4 == 0 else 0.2, -0.3, 0.2)
        for beat in (0, 0.75, 1.5, 3) if bar % 2 else (0, 1.5):
            s.chord("hot", bar, beat, f"{low}5 {mid}5 {high}4", 0.28, real(56, 116, 0.1, 69), 0.24, 0.25, 0.3)
    tune = "G5:1 E5:.5 G5:1 A5:.5 G5:1 A5:1 F5:.5 A5:1 C6:1.5 B5:1 G5:.5 B5:1 D6:.5 B5:1 C6:1.5 A5:.5 F5:1 -:1"
    bridge = "E5:1 A5:.5 C6:1 B5:.5 A5:1 F5:1 A5:.5 D6:2 -:.5 B5:1 D6:.5 F6:1 D6:.5 B5:1 C6:2 G5:1 E5:1"
    octaves = lambda f, d: mix(keys(f, d), (0, keys(f / 2, d), 0.7))
    s.line("calm", 4, tune, octaves, 0.6, 0.2, 0.3)
    s.line("calm", 8, bridge, octaves, 0.6, 0.2, 0.3)
    s.line("calm", 12, tune, real(56, 95, 0.12, 69), 0.46, 0.2, 0.35, -1)
    s.line("calm", 16, tune, octaves, 0.6, 0.2, 0.3)
    s.line("calm", 20, bridge, real(56, 95, 0.12, 69), 0.46, 0.2, 0.35, -1)
    s.line("calm", 20, bridge, octaves, 0.46, 0.2, 0.3)
    for bar, text in ((4, tune), (8, bridge), (16, tune), (20, bridge)):
        s.line("hot", bar, text, real(56, 116, 0.12, 69), 0.3, 0.1, 0.3)
        s.line("hot", bar, text, real(57, 112, 0.12, 57), 0.28, -0.2, 0.3, -1)
    return s.render(1.3)


def cartels():
    """Rock-'n-roll uit een kroeg aan de grens: twee kletterende gitaren, een piano met slaande deuren en een solo."""
    s = Layers(166, 36, 0.2, 1.3, 0.007)
    twelve = "A A A A D D A A E D A E".split()
    roots = {"A": 45, "D": 50, "E": 40}   # de lage snaren van een gitaar
    bass, drums = real(32, 118, 0.08, 43), 8
    for bar in range(36):
        name = twelve[bar % 12]
        root = roots[name]
        r = note("A1") * 2 ** ((root - 33 - 12) / 12)
        for beat, k in enumerate((1, 1.26, 1.4983, 1.6818) if bar % 2 == 0 else (2, 1.6818, 1.4983, 1.26)):
            s.add("calm", bar, beat, bass(r * k, 0.34), 0.75)
        for k in range(8):   # de rollende gitaar: grondtoon met om de beurt kwint en sext
            top = (7, 7, 9, 9, 10, 9, 7, 7)[k] if bar % 2 else (7, 7, 9, 9, 7, 7, 9, 9)[k]
            s.add("calm", bar, k / 2, guitar((root, root + top), 0.17, False, 3.5, 3, 0, 0.0), 0.42 if k % 2 == 0 else 0.28, -0.5, 0.12)
            for side in (0, 1):
                s.add("fight", bar, k / 2, guitar((root, root + top, root + 12), 0.17, False, 9, 3, side, 0.0), 0.48 if k % 2 == 0 else 0.36, 0.75 if side else -0.75, 0.08)
            s.add("fight", bar, k / 2, real(34, 120, 0.05, 43)(r, 0.17), 0.4 if k % 2 == 0 else 0.28)
        s.hits("calm", bar, "---- x--- ---- x---", lambda: drum(38, 88, drums), 0.3, 0, 0.25)
        s.hits("calm", bar, "x--- ---- x-x- ----", lambda: drum(36, 95, drums), 0.36)
        s.hits("calm", bar, "x--- x-o- x--- x-o-", lambda: drum(51, 90), 0.16, 0.35, 0.1)
        s.hits("fight", bar, "x--- --x- x-x- ----", lambda: drum(36, 120, 16), 0.6)
        s.hits("fight", bar, "---- x--- ---- x---" if bar % 4 != 3 else "---- x--- x-x- x-x-", lambda: drum(38, 122, drums), 0.66, 0, 0.22)
        s.hits("fight", bar, "x-x- x-x- x-x- x-x-", lambda: drum(46, 92), 0.2, 0.35)
        if bar % 4 == 0:
            s.add("fight", bar, 0, drum(49, 118, drums, 1.5), 0.32, -0.35, 0.15)
        third = {"A": "C#5 E5 A5", "D": "D5 F#5 A5", "E": "B4 E5 G#5"}[name]
        for k in range(12):   # de piano hamert in drieën
            s.chord("hot", bar, k / 3, third, 0.2, real(0, 118, 0.1, 72), 0.22 if k % 3 == 0 else 0.15, 0.4, 0.12)
        s.hits("hot", bar, "x--- x--- x--- x---", lambda: drum(43, 118, 16), 0.42, 0, 0.2)
        s.hits("hot", bar, "--x- --x- --x- --x-", lambda: drum(54, 110), 0.18, -0.4, 0.1)
        if bar % 4 == 3:
            s.hits("hot", bar, "x-x- x-x- x-x- x-x-", lambda: drum(50 if rng.random() < 0.5 else 47, 120, 16), 0.42, 0.2, 0.2)
        if bar % 12 in (8, 9, 10):   # enkel hier een korte groet van de trompetten
            s.chord("hot", bar, 0, third, 0.5, real(56, 118, 0.12, 69), 0.26, -0.3, 0.3)
            s.chord("hot", bar, 1.5, third, 0.3, real(56, 118, 0.12, 69), 0.24, -0.3, 0.3)
    double, single, wild = solo(5, 0.15, second=5), solo(6, 0.3), solo(9, 0.45)
    # Dubbele snaren die roepen, en een enkele snaar die antwoordt
    riff = "E5:.5 E5:.5 E5:.5 G5:.5 A5:.5 G5:.5 E5:1 -:.5 C5:.5 C#5:.5 E5:.5 A4:2 E5:.5 E5:.5 E5:.5 G5:.5 A5:.5 G5:.5 A5:1 C6:.5 A5:.5 G5:.5 E5:.5 A5:2 " \
        + "A5:.5 A5:.5 A5:.5 C6:.5 D6:.5 C6:.5 A5:1 -:.5 F#5:.5 A5:.5 C6:.5 D5:2 E5:.5 E5:.5 E5:.5 G5:.5 A5:.5 G5:.5 E5:1 D5:.5 C5:.5 A4:.5 C5:.5 A4:2 " \
        + "B4:.5 E5:.5 G#5:.5 B5:.5 D6:1 B5:1 A5:.5 F#5:.5 D5:.5 F#5:.5 A5:1 D5:1 C5:.5 C#5:.5 E5:.5 A5:1.5 E5:1 G#4:.5 B4:.5 E5:1 -:2"
    lead = "A4:.5 C5:.5 D5:.5 D#5:.5 E5:1 G5:1 A5:1.5 G5:.5 E5:.5 D5:.5 C5:1 A4:.5 C5:.5 C#5:.5 E5:.5 A5:2 C6:.5 A5:.5 G5:.5 E5:.5 G5:1 A5:1 " \
        + "D5:.5 F5:.5 F#5:.5 A5:.5 C6:1 A5:1 D6:1.5 C6:.5 A5:.5 F#5:.5 D5:1 E5:.5 G5:.5 A5:.5 C6:.5 A5:1 G5:1 E5:.5 D5:.5 C5:.5 C#5:.5 A4:2 " \
        + "E5:.5 G#5:.5 B5:.5 D6:.5 E6:2 D6:.5 C6:.5 A5:.5 F#5:.5 D5:2 C5:.5 C#5:.5 E5:.5 G5:.5 A5:2 E5:1 G#5:.5 B5:.5 E5:2"
    s.line("calm", 0, riff, double, 0.42, 0.25, 0.2)
    s.line("calm", 12, lead, single, 0.42, 0.2, 0.3)
    s.line("calm", 24, riff, double, 0.42, 0.25, 0.2)
    s.line("hot", 0, lead, wild, 0.42, 0.1, 0.25)
    s.line("hot", 12, riff, solo(9, 0.2, second=5), 0.42, 0.1, 0.25)
    s.line("hot", 24, lead, wild, 0.42, 0.1, 0.25, 0)
    return s.render(0.9)


THEMES = {f.__name__: f for f in (mafia, yakuza, bikers, skinheads, hooligans, irish, miami, cartels)}
