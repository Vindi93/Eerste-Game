"""Een eigen thema per gang, in drie lagen die precies even lang zijn en tegelijk lopen:

calm   de melodie met wat begeleiding, voor op de kaart
fight  drums en bas erbij, voor een gevecht
hot    wat erbij komt als het spannend wordt

Alle melodieën zijn hier bedacht, er zit geen bestaand liedje bij.
"""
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


def trumpet(freq, dur, mute=False):
    x = vibrato_saw(freq, dur + 0.06, 0.007, 5.6, 1.0, 0.03)
    x = band(x, 900, 2600) * 1.3 + band(x, None, 700) * 0.15 if mute else band(x, 200, 5200)
    return shape(drive(x, 1.5), 0.02, 0.06) * 0.55


def mandolin(freq, dur):
    """Steeds opnieuw aangeslagen, zoals op een Siciliaans plein."""
    hits = [(k * 0.075, pluck(freq, 0.3, 0.8, 0.99), 0.7 + 0.3 * (k % 2 == 0)) for k in range(max(1, int(dur / 0.075)))]
    return fade_out(mix(*hits), 0.06) * 0.6


def power_chord(freq, dur, muted=False):
    """Vervormde gitaar: grondtoon, kwint en octaaf door een oude versterker."""
    x = sum(pluck(freq * k, dur, 0.9, 0.993 if muted else 0.9995) * g for k, g in ((1, 1), (1.4983, 0.8), (2, 0.6)))
    if muted:
        x *= np.exp(-time_of(dur) * 12)[:len(x)]
    return fade_out(band(drive(band(x, 90, None), 9), 80, 3800), 0.03) * 0.5


def lead_guitar(freq, dur):
    x = vibrato_saw(freq, dur + 0.06, 0.01, 5.2, 1.0, 0.05)
    return shape(band(drive(x, 6), 250, 3600), 0.008, 0.06) * 0.42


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


def metal_guitar(freq, dur, muted=False, up=(1, 1.4983, 2)):
    """Zwaar vervormd: eerst het laag eraf, dan hard oversturen, dan door een grote kast."""
    x = sum(pluck(freq * k * rng.uniform(0.998, 1.002), dur, 1.0, 0.99 if muted else 0.9998) * g for k, g in zip(up, (1, 0.9, 0.5)))
    x = band(drive(band(x, 140, None) * 1.4, 30), 75, 4600)
    x += band(x, 2000, 3800) * 0.5 - band(x, 380, 700) * 0.35   # weinig midden, veel rand
    if muted:
        x *= np.exp(-time_of(dur) * 16)[:len(x)]
    return fade_out(x, 0.015) * 0.42


def twang(freq, dur):
    """Rock-'n-rollgitaar met een korte echo."""
    x = band(drive(pluck(freq, dur + 0.1, 1.0, 0.997), 2.2), 180, 5200)
    return fade_out(mix(x, (0.11, x, 0.38), (0.22, x, 0.15)), 0.05) * 0.55


def organ(freq, dur):
    t = time_of(dur + 0.02)
    x = sum(np.sin(2 * np.pi * freq * k * t) * g for k, g in ((0.5, 0.5), (1, 1), (2, 0.6), (3, 0.35), (4, 0.2)))
    return shape(x * (1 + 0.12 * np.sin(2 * np.pi * 6.3 * t)), 0.006, 0.02) * 0.35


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


def big_snare():
    """De snare van de jaren 80: een galm die ineens wordt afgekapt."""
    x = snare(0.4, 180)
    tail = band(noise(0.4), 600, 6500) * 0.4 * np.exp(-time_of(0.4) * 3)
    return fade_out(np.where(time_of(0.4) < 0.24, x + tail, (x + tail) * np.exp(-(time_of(0.4) - 0.24).clip(0) * 60)), 0.02)


def ride():
    return band(noise(0.35), 5500, 12000) * decay(0.35, 12) * 0.5 + sum(np.sin(2 * np.pi * f * time_of(0.35)) for f in (3110, 4270, 5330)) * decay(0.35, 14) * 0.05


def crash():
    return band(noise(1.8), 3500, 13000) * decay(1.8, 2.6, 0.003)


def shaker():
    return band(noise(0.09), 5000, 12000) * np.sin(np.linspace(0, np.pi, seconds(0.09)))


def synth_lead(freq, dur):
    x = vibrato_saw(freq, dur + 0.15, 0.006, 5.0, 1.0) + vibrato_saw(freq * 1.006, dur + 0.15, 0.006, 5.3, 1.0)
    return shape(band(x, 150, 4200), 0.015, 0.15) * 0.4


def pad(freq, dur):
    x = sum(saw(freq * d, dur + 0.6, 0.9) for d in (0.993, 1.0, 1.007))
    return shape(band(x, 120, 1500), 0.35, 0.6) * 0.3


# ---------- Schrijven ----------

class Layers:
    """Drie even lange stukken met hetzelfde tempo."""

    def __init__(self, bpm, bars, swing=0.0, tune=1.0):
        """tune = zoveel harder klinken de melodieën van line() dan hun eigen sterkte"""
        self.tune = {"calm": tune, "fight": 1.0, "hot": 1.5}
        self.parts = {layer: Song(bpm, bars, swing, tail=3) for layer in LAYERS}
        self.beat = 60 / bpm
        self.bars = bars

    def add(self, layer, bar, beat, x, gain=1.0, pan=0.0, wet=0.0):
        self.parts[layer].add(bar, beat, x, gain, pan, wet)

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
    """Rokerige jazz met een mandoline en een gedempte trompet."""
    s = Layers(124, 24, 0.33, 1.6)
    turn = [("D2 F2 A2 C#3", "F3 A3 C4 E4"), ("Bb1 D2 F2 A2", "D3 F3 A3 C4"), ("G1 Bb1 D2 F2", "F3 Bb3 D4"), ("A1 C#2 E2 G2", "G3 C#4 E4")]
    bridge = [("G1 Bb1 D2 E2", "F3 Bb3 D4"), ("D2 E2 F2 G2", "F3 A3 D4"), ("E2 G2 Bb1 G1", "G3 Bb3 D4"), ("A1 E2 C#2 A1", "G3 C#4 E4")]
    for bar in range(24):
        walk, chord = (bridge if 8 <= bar < 16 and bar // 4 == 2 else turn)[bar % 4]
        for i, n in enumerate(walk.split()):
            s.add("calm", bar, i, upright(note(n), 0.42), 0.85)
        s.chord("calm", bar, 0.5 if bar % 2 else 1.5, chord, 0.7, epiano, 0.13, -0.3, 0.4)
        for beat in (0, 1, 1.5, 2, 3, 3.5):
            s.add("calm", bar, beat, ride(), 0.1 if beat % 1 else 0.15, 0.35, 0.1)
        for beat in (0, 2):
            s.add("fight", bar, beat, kick(50, 150), 0.6)
        for beat in (1, 3) if bar % 4 != 3 else (1, 2.5, 3, 3.5):
            s.add("fight", bar, beat, snare(0.2, 200), 0.42, 0.05, 0.2)
        for k in range(8):
            s.add("fight", bar, k / 2, hat(0.05, 75), 0.2 if k % 2 == 0 else 0.13, 0.3)
        s.chord("fight", bar, 0, chord, 0.2, brass, 0.16, 0.2, 0.3)
        s.chord("fight", bar, 1.5, chord, 0.15, brass, 0.13, 0.2, 0.3)
        for k in range(8):   # zenuwachtige strijkers en extra trommels
            s.add("hot", bar, k / 2, strings(note(chord.split()[k % 3]) * 2, 0.07, 0.01), 0.42, -0.35, 0.2)
        for beat in (0.5, 1.5, 2.5, 3.5):
            s.add("hot", bar, beat, tom(95 if beat < 2 else 75, 0.35), 0.4, -0.2 + beat * 0.1, 0.2)
        s.add("hot", bar, 0, brass(note(walk.split()[0]) * 2, 0.5), 0.4, 0, 0.3)
    # Een piano achter in de zaal: zachte akkoorden na de tel, en een antwoord waar de melodie ademt
    for bar in range(24):
        chord = (bridge if 8 <= bar < 12 else turn)[bar % 4][1]
        s.chord("calm", bar, 2.5 if bar % 2 else 3.5, chord, 0.5, piano, 0.13, 0.3, 0.45)
        if bar % 4 == 0:
            s.chord("calm", bar, 0, chord, 2.5, piano, 0.12, 0.3, 0.45, 0.06)
    for bar, fill in ((1, "-:2.5 A5:.5 F5:.5 D5:.5"), (3, "-:2.5 E5:.5 G5:.5 Bb5:.5"), (7, "-:2 C#6:.5 A5:.5 G5:.5 E5:.5"), (9, "-:2.5 D5:.5 F5:.5 A5:.5"),
                      (12, "D5:1 F5:.5 A5:.5 C6:1 A5:1 Bb5:1.5 A5:.5 F5:1 D5:1 F5:1 D5:.5 Bb4:.5 D5:2 C#5:1 E5:1 G5:.5 E5:.5 C#5:1"),
                      (17, "-:2.5 A5:.5 F5:.5 D5:.5"), (19, "-:2.5 E5:.5 G5:.5 Bb5:.5"), (23, "-:2 A5:.5 F5:.5 D5:1")):
        s.line("calm", bar, fill, piano, 0.13, 0.3, 0.5)
    tune = "D5:1.5 C#5:.5 D5:1 A4:1 F4:3 -:1 G4:1.5 A4:.5 Bb4:1 D5:1 C#5:3 -:1"
    s.line("calm", 0, tune, lambda f, d: trumpet(f, d, True), 0.4, 0.15, 0.6)
    s.line("calm", 4, "D5:1.5 E5:.5 F5:1 D5:1 A5:2 F5:1 D5:1 Bb4:1.5 D5:.5 G5:1 F5:1 E5:2 C#5:1 A4:1", mandolin, 0.42, -0.25, 0.4)
    s.line("calm", 8, "Bb4:2 D5:1 G5:1 F5:3 -:1 E5:1.5 D5:.5 Bb4:1 G4:1 A4:3 -:1", lambda f, d: trumpet(f, d, True), 0.36, 0.15, 0.6)
    s.line("calm", 16, tune, mandolin, 0.42, -0.25, 0.4)
    s.line("calm", 20, "D5:1 F5:1 A5:1 G#5:1 A5:2 F5:2 G5:1 F5:1 E5:1 C#5:1 D5:3 -:1", lambda f, d: trumpet(f, d, True), 0.36, 0.15, 0.6)
    s.line("hot", 16, tune, trumpet, 0.38, 0.1, 0.4)
    return s.render(1.8)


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
            s.line("calm", bar, "-:2 " + n.replace(",", " "), piano, 0.18, 0.15, 0.8)
        elif n != "-":
            s.chord("calm", bar, 0, n.replace(",", " "), 3.6, piano, 0.17, 0.15, 0.7, 0.5)
    s.line("calm", 0, "D5:3 Eb5:.5 D5:.5 A4:4 -:2 G4:1 A4:1 Bb4:2.5 A4:.5 G4:1 A4:3.5 -:.5", shakuhachi, 0.42, 0.25, 0.8)
    s.line("calm", 6, "A5:3 G5:.5 Eb5:.5 D5:4 -:1 Eb5:1 G5:1 A5:1 Bb5:2 A5:2 G5:1 Eb5:1 D5:2", shakuhachi, 0.38, 0.25, 0.8)
    s.line("calm", 12, "D5:2 A4:1 Bb4:1 G4:3 -:1 Eb5:2 D5:1 Bb4:1 A4:4 G4:1 A4:1 Eb4:2 D4:3.5 -:.5", shakuhachi, 0.42, 0.25, 0.8)
    s.line("hot", 12, "D4:2 A3:1 Bb3:1 G3:4 Eb4:2 D4:1 Bb3:1 A3:4 G3:1 A3:1 Eb3:2 D3:4", brass, 0.4, 0, 0.4)
    return s.render(2.2)


def bikers():
    """Heavy metal: gedempte gitaren die galopperen, dubbele basdrum en twee gitaren in harmonie."""
    s = Layers(138, 28, tune=1.5)
    roots = "E2 E2 G2 F2 E2 E2 C2 D2".split()
    bridge = "C2 C2 D2 D2 E2 E2 F2 B1".split()
    # Per maat 16 stappen: x is gedempt, O is een open akkoord op de grondtoon, F eentje een halve toon hoger, - is stil
    riffs = ("x-xxx-xxO--xF-O-", "x-xxx-xxO--xO-F-", "x-xxx-xxx-xxO---", "O--xF--xO--xx-xx")
    for bar in range(28):
        root = (bridge if 16 <= bar < 24 else roots)[bar % 8]
        r = note(root)
        half = 8 <= bar < 12   # even alles op halve snelheid
        # Rustig: een galmende schone gitaar boven een lange, verre dreun
        for k, step in enumerate((1, 1.4983, 2, 2.3784, 2.9966, 2.3784, 2, 1.4983)):
            s.add("calm", bar, k / 2, pluck(r * 2 * step, 1.1, 0.75, 0.998), 0.3 if k % 4 == 0 else 0.2, -0.3 if k % 2 else 0.3, 0.5)
        if bar % 2 == 0:
            s.add("calm", bar, 0, metal_guitar(r, 7.6 * s.beat if (bridge if 16 <= bar < 24 else roots)[(bar + 1) % 8] == root else 3.8 * s.beat), 0.2, 0, 0.5)
        elif (bridge if 16 <= bar < 24 else roots)[bar % 8 - 1] != root:
            s.add("calm", bar, 0, metal_guitar(r, 3.8 * s.beat), 0.2, 0, 0.5)
        for beat in (0, 2.5):
            s.add("calm", bar, beat, kick(44, 130), 0.45)
        s.add("calm", bar, 2, tom(80, 0.6), 0.32, 0.2, 0.5)
        s.add("calm", bar, 0, synth_bass(r, 3.6 * s.beat, 2, 400), 0.2)
        # Gevecht: links en rechts apart ingespeeld, dan klinkt het breed
        for side in (-0.8, 0.8):
            for k, c in enumerate(riffs[3] if half else riffs[bar % 4] if bar % 4 < 3 else riffs[0]):
                if c == "-":
                    continue
                f = r * (1.0595 if c == "F" else 1)
                s.add("fight", bar, k / 4 + rng.uniform(0, 0.008), metal_guitar(f, 0.13 if c == "x" else 0.42, c == "x"), 0.4 if c == "x" else 0.46, side)
        for k in range(8):
            s.add("fight", bar, k / 2, synth_bass(r, 0.2, 6, 900), 0.26)
        for k in (0, 6) if half else (0, 2, 3, 6, 7, 8, 10, 11, 14, 15):
            s.add("fight", bar, k / 4, kick(50, 210, 0.22), 0.6)
        for beat in (2,) if half else (1, 3) if bar % 8 != 7 else (1, 2, 2.5, 3, 3.25, 3.5, 3.75):
            s.add("fight", bar, beat, snare(0.26, 200), 0.62, 0, 0.25)
        for beat in range(4):
            s.add("fight", bar, beat, hat(0.18, 18), 0.22, 0.35)
        if bar % 4 == 0:
            s.add("fight", bar, 0, crash(), 0.26, -0.3, 0.2)
        # Spannend: dubbele basdrum zonder pauze, open akkoorden en een ride die doorhakt
        for k in range(16):
            s.add("hot", bar, k / 4, kick(54, 230, 0.13), 0.36)
        for beat, d in ((0, 1.9), (2, 1.9)):
            s.add("hot", bar, beat, metal_guitar(r * 2, d * s.beat), 0.34, 0.45 if beat else -0.45, 0.15)
        for k in range(8):
            s.add("hot", bar, k / 2, ride(), 0.2, -0.35, 0.1)
        if bar % 2 == 0:
            s.add("hot", bar, 0, crash(), 0.22, 0.4, 0.2)
    slow = lambda f, d: lead_guitar(f, d) * np.minimum(1, time_of(d + 0.06) * 5)
    s.line("calm", 4, "E5:3 D5:.5 B4:.5 G4:4 A4:2 G4:1 E4:1 F4:2 D4:2", slow, 0.24, 0.1, 0.8)
    s.line("calm", 12, "B4:3 A4:.5 G4:.5 E5:4 G5:2 E5:1 C5:1 D5:2 F#5:2", slow, 0.24, 0.1, 0.8)
    s.line("calm", 20, "E5:4 G5:2 B5:2 A5:3 G5:1 F#5:4", slow, 0.24, 0.1, 0.8)
    high = "E5:.5 F5:.5 E5:.5 D5:.5 E5:1 B4:1 G5:.5 F5:.5 E5:.5 D5:.5 E5:2 B5:1 A5:.5 G5:.5 D5:1 G5:1 A5:1 G5:.5 F5:.5 C5:1 A4:1"
    low_part = "C5:.5 D5:.5 C5:.5 B4:.5 C5:1 G4:1 E5:.5 D5:.5 C5:.5 B4:.5 C5:2 G5:1 F5:.5 E5:.5 B4:1 E5:1 F5:1 E5:.5 D5:.5 A4:1 F4:1"
    run = "E5 G5 C6 G5 E6 C6 G5 E5 E5 G5 C6 G5 E6 C6 G5 E5 F#5 A5 D6 A5 F#6 D6 A5 F#5 F#5 A5 D6 A5 F#6 D6 A5 F#5 E5 G5 B5 E6 G6 E6 B5 G5 E5 G5 B5 E6 G6 E6 B5 G5 F5 A5 C6 F6 C6 A5 F5 A5 D#5 F#5 B5 D#6 B5 F#5 D#5 B4"
    for bar in (0, 4, 24):
        s.line("hot", bar, high, lead_guitar, 0.36, -0.2, 0.3)
        s.line("hot", bar, low_part, lead_guitar, 0.3, 0.2, 0.3)
    s.line("hot", 12, "E5:2 G5:1 B5:1 E6:3 D6:.5 B5:.5 G5:1 B5:1 D6:2 C6:1 A5:1 F5:2", lead_guitar, 0.4, 0, 0.4)
    s.line("hot", 16, " ".join(f"{n}:.5" for n in run.split()), lead_guitar, 0.34, 0, 0.35)
    return s.render(1.3)


def skinheads():
    """Ska: de gitaar op de tegenslag, een lopende bas en koper."""
    s = Layers(144, 28, tune=1.4)
    chords = [("A2", "A3 C4 E4"), ("A2", "A3 C4 E4"), ("D2", "A3 D4 F4"), ("E2", "G#3 B3 E4"), ("A2", "A3 C4 E4"), ("F2", "A3 C4 F4"), ("D2", "A3 D4 F4"), ("E2", "G#3 D4 E4")]
    for bar in range(28):
        root, chord = chords[bar % 8] if bar < 24 else chords[4 + bar % 4]
        r = note(root)
        third = 1.26 if root in ("E2", "F2") else 1.189
        for beat, k in ((0, 1), (1, third), (2, 1.5), (3, third), (3.5, 1.5)):
            s.add("calm", bar, beat, upright(r * k, 0.36), 0.85)
        for beat in (0.5, 1.5, 2.5, 3.5):
            for n in chord.split():
                s.add("calm", bar, beat, pluck(note(n), 0.11, 0.9, 0.985), 0.26, -0.35, 0.15)
            s.chord("calm", bar, beat, chord, 0.22, organ, 0.13, 0.35, 0.2)
        for beat in (1, 3):
            s.add("calm", bar, beat, rim(), 0.24, 0, 0.3)
        for k in range(8):
            s.add("calm", bar, k / 2, hat(), 0.09 if k % 2 == 0 else 0.17, 0.3)
        for beat in (0, 1, 2, 3):
            s.add("fight", bar, beat, kick(), 0.65)
        for beat in (1, 3) if bar % 4 != 3 else (1, 2.5, 3, 3.5, 3.75):
            s.add("fight", bar, beat, snare(0.18, 220), 0.55, 0, 0.12)
        for k in range(4):
            s.add("fight", bar, k + 0.5, power_chord(r * 2, 0.13, True), 0.4, -0.3)
            s.add("fight", bar, k + 0.5, hat(0.12, 30), 0.2, 0.3)
        for k in range(8):   # laarzen, en een gitaar die alles volspeelt
            s.add("hot", bar, k / 2, power_chord(r * 2, 0.19), 0.34, 0.4)
            s.add("hot", bar, k / 2, synth_bass(r, 0.18, 4, 900), 0.2)
        for beat in (0, 2):
            s.add("hot", bar, beat, tom(58, 0.35), 0.5, 0, 0.3)
        if bar % 4 == 0:
            s.add("hot", bar, 0, crash(), 0.24, 0.2, 0.2)
    horns = "A4:.5 C5:.5 E5:1 D5:.5 C5:.5 A4:1 -:.5 A4:.5 C5:.5 D5:.5 E5:2 F5:1 D5:1 A4:1 D5:1 E5:1.5 D5:.5 B4:2"
    for bar in (4, 20):
        s.line("calm", bar, horns, trumpet, 0.3, 0.15, 0.3)
        s.line("calm", bar, horns, trumpet, 0.24, -0.15, 0.3, -1)
    s.line("calm", 12, "E5:1 C5:.5 A4:.5 C5:1 E5:1 F5:1.5 E5:.5 C5:2 D5:.5 E5:.5 F5:1 E5:.5 D5:.5 A4:1 B4:1 D5:1 G#4:2", organ, 0.3, 0.2, 0.3)
    s.line("hot", 4, horns, trumpet, 0.34, 0, 0.3)
    for bar in (8, 9, 16, 17, 24, 25):   # de hele straat roept mee
        s.line("hot", bar, "A3:.5 -:.5 A3:.5 -:.5 C4:1 A3:1", lambda f, d: choir(f, d, "o", 7), 0.4, 0, 0.35)
    return s.render(1.2)


def hooligans():
    """Een clublied: traag genoeg om met zijn allen mee te zingen, in drie stemmen en met een fanfare."""
    s = Layers(108, 24)
    verse = [("D2", "D4 F#4 A4"), ("A1", "C#4 E4 A4"), ("B1", "D4 F#4 B4"), ("G1", "D4 G4 B4")]
    chorus = [("G1", "D4 G4 B4"), ("A1", "C#4 E4 A4"), ("D2", "D4 F#4 A4"), ("B1", "D4 F#4 B4"), ("G1", "D4 G4 B4"), ("A1", "C#4 E4 A4"), ("D2", "D4 F#4 A4"), ("D2", "D4 F#4 A4")]
    # Het couplet is voor een paar stemmen, het refrein voor de hele tribune: lange noten en grote sprongen
    song = "D4:1.5 E4:.5 F#4:1 A4:1 E4:3 -:1 D4:1.5 E4:.5 F#4:1 B4:1 A4:1 G4:2 -:1"
    refrain = "B4:2 A4:1 G4:1 A4:3 E4:1 F#4:1.5 G4:.5 A4:1 D5:1 B4:3 -:1 B4:1 B4:1 D5:1 B4:1 A4:1.5 G4:.5 F#4:1 E4:1 D4:4 -:2 D4:1 D4:1"
    under = "G4:2 F#4:1 D4:1 E4:3 C#4:1 D4:1.5 E4:.5 F#4:1 A4:1 F#4:3 -:1 G4:1 G4:1 B4:1 G4:1 E4:1.5 E4:.5 D4:1 C#4:1 A3:4 -:2 A3:1 A3:1"
    crowd = lambda vowel, men: lambda f, d: choir(f, d, vowel, men)
    for bar in range(24):
        root, chord = verse[bar % 4] if bar < 8 else chorus[bar % 8]
        r = note(root)
        for beat, k, d in ((0, 2, 1.7), (2, 3 if bar % 2 else 2, 1.7)):
            s.add("calm", bar, beat, upright(r * k, d * s.beat), 0.75)
        s.chord("calm", bar, 0, chord, 3.8, organ, 0.1, 0.3, 0.4)
        s.add("calm", bar, 0, tom(58, 0.5), 0.4, 0, 0.5)
        for beat in ((0, 1, 2, 2.5, 3) if bar % 4 == 3 else (1, 3)):   # klap, klap, klapklapklap
            s.add("calm", bar, beat, clap(), 0.3, 0.1, 0.55)
        for beat in (0, 2, 2.5) if bar % 2 else (0, 2):
            s.add("fight", bar, beat, kick(46, 170), 0.8, 0, 0.15)
        for beat in (1, 3):
            s.add("fight", bar, beat, snare(0.26, 170), 0.5, 0, 0.35)
            s.add("fight", bar, beat, clap(), 0.45, -0.2, 0.45)
        for beat in (1.5, 1.75, 3.5, 3.75):   # de roffel van een fanfare
            s.add("fight", bar, beat, snare(0.12, 210), 0.22, 0.15, 0.2)
        for k in range(8):
            s.add("fight", bar, k / 2, power_chord(r * 2, 0.24, k % 4 != 0), 0.34, -0.35)
            s.add("fight", bar, k / 2, synth_bass(r * 2, 0.24, 3, 700), 0.22)
        for i, n in enumerate(chord.split()):
            s.add("fight", bar, 0, brass(note(n), 0.9 * s.beat), 0.16, -0.1 + i * 0.15, 0.35)
            s.add("fight", bar, 2, brass(note(n), 0.9 * s.beat), 0.13, -0.1 + i * 0.15, 0.35)
        for k in range(8):   # stampende voeten en trommels op de tribune
            s.add("hot", bar, k / 2, tom((62, 100)[k % 2], 0.3), 0.5 if k % 2 == 0 else 0.26, 0.35 if k % 2 else -0.35, 0.35)
        for beat in (0, 2):
            s.add("hot", bar, beat, power_chord(r * 4, 1.9 * s.beat), 0.32, 0.35, 0.2)
        if bar % 4 == 0:
            s.add("hot", bar, 0, crash(), 0.28, 0, 0.3)
    for bar in (0, 4):
        s.line("calm", bar, song, crowd("o", 6), 0.5, 0, 0.5, -1)
        s.line("hot", bar, song, crowd("a", 12), 0.4, 0, 0.4)
    s.line("calm", 4, song, trumpet, 0.16, 0.25, 0.5)
    for bar in (8, 16):
        s.line("calm", bar, refrain, crowd("a", 14), 0.5, 0, 0.6, -1)
        s.line("calm", bar, under, crowd("o", 9), 0.36, -0.3, 0.6, -1)
        s.line("hot", bar, refrain, crowd("a", 14), 0.42, 0.1, 0.5)
        s.line("hot", bar, under, crowd("o", 9), 0.3, -0.3, 0.5)
    s.line("calm", 16, refrain, trumpet, 0.18, 0.25, 0.5)
    s.line("hot", 16, refrain, trumpet, 0.2, 0.25, 0.4, 0, 12)
    return s.render(2.3)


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
    """Synthwave: een neonstraat in de jaren 80."""
    s = Layers(108, 20, tune=1.6)
    chords = [("A1", "A3 C4 E4"), ("F1", "A3 C4 F4"), ("C2", "G3 C4 E4"), ("G1", "G3 B3 D4")]
    lift = [("D2", "A3 D4 F4"), ("F1", "A3 C4 F4"), ("A1", "A3 C4 E4"), ("E2", "G#3 B3 E4")]
    for bar in range(20):
        root, chord = (lift if 8 <= bar < 12 else chords)[bar % 4]
        r = note(root)
        names = chord.split()
        s.chord("calm", bar, 0, chord, 3.9, pad, 0.24, -0.2, 0.4)
        for k in range(16):   # het rondlopende loopje
            n = note(names[(0, 1, 2, 1)[k % 4]]) * (2 if k % 8 >= 4 else 1) * 2
            s.add("calm", bar, k / 4, shape(band(saw(n, 0.16), None, 2600), 0.004, 0.1) * np.exp(-time_of(0.16) * 9), 0.17, 0.4 if k % 2 else -0.4, 0.35)
        for beat in (0, 1.5, 2.5):
            s.add("calm", bar, beat, synth_bass(r * 2, 0.4, 2, 500), 0.34)
        for beat in (0, 2):
            s.add("calm", bar, beat, kick(46, 130), 0.42)
        for beat in (1, 3):
            s.add("calm", bar, beat, clap(), 0.18, 0, 0.5)
        for k in range(8):
            s.add("fight", bar, k / 2, synth_bass(r * (2 if k % 2 == 0 else 4), 0.22, 3.5, 900), 0.36)
            s.add("fight", bar, k / 2, hat(0.05 if k % 2 == 0 else 0.12, 60 if k % 2 == 0 else 25), 0.18, 0.25)
        for beat in range(4):
            s.add("fight", bar, beat, kick(48, 180), 0.75)
        for beat in (1, 3):
            s.add("fight", bar, beat, big_snare(), 0.5, 0, 0.15)
        if bar % 4 == 3:
            for k in range(6):
                s.add("fight", bar, 2.5 + k / 4, tom(190 - 22 * k, 0.35), 0.42, -0.5 + k * 0.2, 0.3)
        for k in range(16):
            s.add("hot", bar, k / 4, synth_bass(r * 4, 0.11, 6, 1800), 0.26, 0.2 if k % 2 else -0.2)
            s.add("hot", bar, k / 4, shaker(), 0.16 if k % 2 else 0.1, -0.3)
        s.chord("hot", bar, 0, chord, 0.3, brass, 0.3, 0.1, 0.35)
        s.chord("hot", bar, 0.75, chord, 0.2, brass, 0.26, 0.1, 0.35)
        s.chord("hot", bar, 2.5, chord, 0.3, brass, 0.26, 0.1, 0.35)
        if bar % 4 == 0:
            s.add("hot", bar, 0, crash(), 0.24, 0, 0.3)
    tune = "E5:1.5 D5:.5 C5:1 A4:1 C5:2 A4:1 G4:1 E5:1.5 G5:.5 E5:1 C5:1 D5:3 -:1"
    s.line("calm", 4, tune, synth_lead, 0.3, 0.1, 0.6)
    s.line("calm", 8, "F5:2 E5:1 D5:1 C5:2 F5:2 E5:1.5 D5:.5 C5:1 A4:1 B4:3 -:1", synth_lead, 0.28, 0.1, 0.6)
    s.line("calm", 16, tune, synth_lead, 0.3, 0.1, 0.6)
    s.line("hot", 0, "A5:.5 -:.5 A5:.5 G5:.5 E5:1 C5:1 F5:.5 -:.5 F5:.5 E5:.5 C5:2 G5:.5 -:.5 G5:.5 E5:.5 C5:1 E5:1 D5:1 G5:1 B5:2", lead_guitar, 0.38, 0, 0.4)
    s.line("hot", 12, "A5:1 E5:.5 A5:.5 C6:1 B5:1 A5:1 F5:1 C5:2 E5:1 G5:1 C6:1.5 B5:.5 D6:2 B5:2", lead_guitar, 0.38, 0, 0.4)
    return s.render(2.0)


def cartels():
    """Rock-'n-roll van over de grens: een rollende gitaar in twaalf maten, met trompetten in twee stemmen."""
    s = Layers(164, 36, 0.28, 1.3)
    twelve = "A2 A2 A2 A2 D2 D2 A2 A2 E2 D2 A2 E2".split()
    thirds = {"A2": "A3 C4 E4 G4", "D2": "A3 C4 D4 F#4", "E2": "G#3 B3 D4 E4"}
    for bar in range(36):
        root = twelve[bar % 12]
        r = note(root)
        third = 1.1892 if root == "A2" else 1.26   # mineur op de grondtoon, dat geeft de Mexicaanse kleur
        for beat, k in enumerate((1, third, 1.4983, 1.6818) if bar % 2 == 0 else (2, 1.7818, 1.4983, third)):
            s.add("calm", bar, beat, upright(r * k, 0.34), 0.85)
        for k in range(8):   # de rollende gitaar: kwint, sext, kwint, septiem
            top = (1.4983, 1.4983, 1.6818, 1.6818, 1.7818, 1.7818, 1.6818, 1.6818)[k]
            gain = 0.24 if k % 2 == 0 else 0.15
            s.add("calm", bar, k / 2, twang(r, 0.17), gain, -0.35, 0.15)
            s.add("calm", bar, k / 2, twang(r * top, 0.17), gain, -0.35, 0.15)
            s.add("fight", bar, k / 2, power_chord(r * 2, 0.17, k % 2 == 1), 0.3, -0.4)
            s.add("fight", bar, k / 2, metal_guitar(r, 0.16, False, (1, top, 2)), 0.2, 0.4)
            s.add("fight", bar, k / 2, synth_bass(r, 0.16, 3, 800), 0.24)
            s.add("fight", bar, k / 2, ride(), 0.24 if k % 2 == 0 else 0.13, 0.3)
        for beat in (1, 3):
            s.add("calm", bar, beat, rim(), 0.22, 0.1, 0.4)
            s.add("calm", bar, beat, clap(), 0.1, -0.1, 0.4)
            s.add("fight", bar, beat, snare(0.22, 200), 0.6, 0, 0.25)
        for k in range(8):
            s.add("calm", bar, k / 2, shaker(), 0.1 if k % 2 else 0.06, 0.35)
        for beat in (0, 2, 2.5):
            s.add("fight", bar, beat, kick(48, 170), 0.7)
        if bar % 12 == 11:
            for k in range(8):
                s.add("fight", bar, k / 2, snare(0.14, 210), 0.3 + 0.04 * k, 0, 0.2)
        for k in range(12):   # een piano die in drieën hamert
            s.chord("hot", bar, k / 3, " ".join(n[:-1] + str(int(n[-1]) + 1) for n in thirds[root].split()[1:]), 0.2, piano, 0.17 if k % 3 == 0 else 0.11, 0.35, 0.15)
        for beat in (0, 1.5):
            s.chord("hot", bar, beat, thirds[root], 0.25, trumpet, 0.17, -0.2, 0.3)
        for beat in range(4):
            s.add("hot", bar, beat, tom(72, 0.25), 0.4, 0, 0.2)
        if bar % 4 == 0:
            s.add("hot", bar, 0, crash(), 0.24, 0, 0.2)
    horns = "E5:1 E5:.5 G5:.5 E5:1 C5:1 A4:3 -:1 E5:1 E5:.5 G5:.5 A5:1 G5:1 E5:3 -:1 " \
        + "F#5:1 F#5:.5 A5:.5 F#5:1 D5:1 C5:3 -:1 E5:1 C5:.5 D5:.5 E5:1 C5:1 A4:3 -:1 G#4:1 B4:1 E5:1 D5:1 F#5:1 E5:.5 D5:.5 C5:1 A4:1 A4:2 C5:.5 A4:1.5 -:4"
    horns_low = "C5:1 C5:.5 E5:.5 C5:1 A4:1 E4:3 -:1 C5:1 C5:.5 E5:.5 E5:1 E5:1 C5:3 -:1 " \
        + "D5:1 D5:.5 F#5:.5 D5:1 A4:1 A4:3 -:1 C5:1 A4:.5 B4:.5 C5:1 A4:1 E4:3 -:1 E4:1 G#4:1 B4:1 B4:1 D5:1 C5:.5 A4:.5 A4:1 F#4:1 E4:2 A4:.5 E4:1.5 -:4"
    solo = "A4:.5 C5:.5 D5:.5 D#5:.5 E5:1 G5:1 A5:.5 G5:.5 E5:.5 D5:.5 C5:1 A4:1 -:1 E5:.5 G5:.5 A5:1 C6:1 A5:.5 G5:.5 E5:1 -:2 " \
        + "D5:.5 F#5:.5 G5:.5 G#5:.5 A5:1 F#5:1 D5:.5 C5:.5 A4:1 C5:1 D5:1 E5:.5 G5:.5 E5:.5 D5:.5 C5:1 A4:1 -:4 " \
        + "E5:.5 F5:.5 G#5:1 B5:1 G#5:1 A5:.5 F#5:.5 D5:1 C5:1 D5:1 A4:1 C5:.5 D5:.5 E5:1 C5:1 E5:2 -:2"
    for bar in (0, 24):
        s.line("calm", bar, horns, trumpet, 0.3, 0.15, 0.4)
        s.line("calm", bar, horns_low, trumpet, 0.24, -0.1, 0.4)
    s.line("calm", 12, solo, twang, 0.62, 0.2, 0.5)
    s.line("hot", 0, solo, lead_guitar, 0.3, 0.1, 0.3)
    s.line("hot", 12, horns, trumpet, 0.3, 0.15, 0.4)
    s.line("hot", 12, horns_low, trumpet, 0.24, -0.15, 0.4)
    s.line("hot", 24, solo, lead_guitar, 0.3, 0.1, 0.3, 0)
    return s.render(1.3)


THEMES = {f.__name__: f for f in (mafia, yakuza, bikers, skinheads, hooligans, irish, miami, cartels)}
