"""Alle geluidseffecten. Elke functie geeft een geluid terug, SOUNDS bepaalt de bestandsnamen en hoe hard."""
from synth import *


# ---------- Klappen ----------

def punch(weight, crack):
    """Een vuistslag: een doffe bons met een korte klets erop."""
    body = sweep(210 - weight * 60, 58, 0.22, 38) * decay(0.22, 20)
    slap = band(noise(0.12), 700 + crack * 500, 4200 + crack * 2000) * decay(0.12, 65)
    cloth = band(noise(0.16), 200, 900) * decay(0.16, 32)
    # Kleine telefoonspeakers geven geen lage tonen: daar moet deze klets het doen
    knock = sweep(950 - weight * 250, 380 - weight * 60, 0.1, 45) * decay(0.1, 42)
    return drive(mix((0, body, 0.8), (0.002, slap, 1.3 + crack * 0.7), (0, cloth, 1.2), (0, knock, 0.75)), 1.9)


def club(pitch):
    """Hout of een pijp op een lichaam."""
    knock = sum(np.sin(2 * np.pi * pitch * r * time_of(0.2)) * decay(0.2, s) * g for r, s, g in ((1, 32, 1), (2.7, 50, 0.5), (4.9, 80, 0.3)))
    return drive(mix((0, punch(1, 0.2), 0.9), (0, knock, 0.6)), 1.5)


def blade():
    ring = sum(np.sin(2 * np.pi * f * time_of(0.28)) * decay(0.28, 20) for f in (2900, 4350, 6120)) / 3
    cut = band(noise(0.16), 2500, 9000) * np.sin(np.linspace(0, np.pi, seconds(0.16))) ** 2
    return mix((0, cut, 0.7), (0.05, ring, 0.18), (0.06, punch(0.4, 0.5), 0.6))


def whoosh(dur, low, high):
    x = noise(dur)
    t = np.linspace(0, 1, len(x))
    env = np.sin(np.pi * t ** 0.7) ** 2
    return (band(x, low, low * 2.2) * (1 - t) + band(x, high * 0.5, high) * t) * env


def glass():
    parts = [(0, band(noise(0.1), 3000, None) * decay(0.1, 60), 0.9)]
    for _ in range(22):
        f = rng.uniform(2400, 9500)
        d = rng.uniform(0.06, 0.25)
        parts.append((rng.exponential(0.06), np.sin(2 * np.pi * f * time_of(d)) * decay(d, 5 / d), rng.uniform(0.08, 0.3)))
    return mix(*parts, (0, punch(0.3, 0.2), 0.5))


def metal(base):
    ring = sum(np.sin(2 * np.pi * base * r * time_of(0.6)) * decay(0.6, 7 + r * 2) / r ** 0.5 for r in (1, 1.52, 2.36, 3.41, 4.77))
    return mix((0, ring, 0.28), (0, band(noise(0.05), 1500, None) * decay(0.05, 90), 0.6), (0, punch(0.8, 0.1), 0.6))


def smash():
    """Een stoel of plank die breekt."""
    parts = [(0, punch(1, 0.4), 0.8)]
    for _ in range(9):
        f = rng.uniform(300, 1300)
        parts.append((rng.exponential(0.045), np.sin(2 * np.pi * f * time_of(0.07)) * decay(0.07, 60)
            + band(noise(0.07), 900, 5000) * decay(0.07, 70), rng.uniform(0.3, 0.7)))
    return mix(*parts)


def body_fall():
    thud = drive(sweep(120, 42, 0.4, 20) * decay(0.4, 10), 2.2)
    cloth = band(noise(0.3), 150, 1400) * decay(0.3, 14)
    return room(mix((0, thud, 1), (0, cloth, 1.4), (0, punch(1, 0), 0.5), (0.11, thud, 0.4), (0.11, cloth, 1.0)), 0.2, 0.12)


def door():
    """De deur vliegt open."""
    return room(mix((0, club(140), 1), (0.01, smash(), 0.8), (0.2, club(110), 0.55)), 0.5, 0.35)


def bell(times=1):
    t = time_of(1.6)
    ding = sum(np.sin(2 * np.pi * 780 * r * t) * np.exp(-t * s) * g for r, s, g in ((1, 2.6, 1), (2.01, 3.5, 0.6), (2.76, 5, 0.5), (5.4, 11, 0.4)))
    ding += band(noise(1.6), 3000, None) * np.exp(-t * 90) * 0.5
    return fade_out(mix(*[(i * 0.26, ding, 1) for i in range(times)]), 0.3)


# ---------- Stemmen ----------

def crowd(count, dur, low, high, vowels, spread, breath=0.3):
    """Veel stemmen door elkaar, elk met een eigen toonhoogte en begin."""
    parts = []
    for _ in range(count):
        p = rng.uniform(low, high)
        d = dur * rng.uniform(0.5, 1)
        x = voice([p, p * rng.uniform(1.05, 1.35), p * 0.85], vowels[rng.integers(len(vowels))], d, breath, 0.3, rng.uniform(0.85, 1.12), 0.08, d * 0.4)
        parts.append((rng.uniform(0, spread), x, rng.uniform(0.3, 1)))
    return mix(*parts)


def cheer():
    x = crowd(34, 1.5, 140, 330, ("a", "ea", "eia"), 0.45)
    hiss = band(noise(2.0), 600, 5000)
    hiss *= np.interp(time_of(2.0), (0, 0.2, 0.8, 2.0), (0, 1, 0.7, 0))
    claps = [(rng.uniform(0.1, 1.5), clap(0.08), rng.uniform(0.1, 0.35)) for _ in range(30)]
    return fade_out(room(mix((0, normalize(x), 0.8), (0, hiss, 0.22), *claps), 0.6, 0.35), 0.5)


def ooh():
    """Het publiek schrikt mee."""
    x = crowd(26, 0.95, 120, 240, (("o", "oe"), "o", ("oe", "o")), 0.12)
    return fade_out(room(normalize(x), 0.6, 0.35), 0.4)


def murmur():
    """Rumoer van een volle zaal, dat rondloopt."""
    dur = 9.0
    out = np.zeros(seconds(dur))
    for _ in range(130):
        p = rng.uniform(100, 260)
        d = rng.uniform(0.15, 0.6)
        x = voice([p, p * rng.uniform(0.85, 1.3)], ("ae", "oa", "ue", "a", "oei"[0:1])[rng.integers(5)], d, 0.3, 0.3, rng.uniform(0.85, 1.15), 0.05, d * 0.5)
        at = (rng.integers(len(out)) + np.arange(len(x))) % len(out)
        out[at] += x * rng.uniform(0.1, 0.6) ** 1.5
    hall = band(np.tile(noise(dur), 2), 200, 1300)[len(out):]
    out = normalize(out) * 0.8 + hall * 0.2
    return band(np.tile(out, 2), 130, 3200)[len(out):]


# ---------- Knoppen en nieuws ----------

def click():
    return mix((0, sweep(1500, 700, 0.05, 90) * decay(0.05, 80), 0.8), (0, band(noise(0.03), 2000, 8000) * decay(0.03, 150), 0.4))


def coins(count):
    parts = []
    for i in range(count):
        f = rng.uniform(3100, 4300)
        ding = sum(np.sin(2 * np.pi * f * r * time_of(0.22)) * decay(0.22, 22 + 8 * r) / r for r in (1, 1.47, 2.09))
        parts.append((i * 0.055 + rng.uniform(0, 0.015), ding, rng.uniform(0.5, 1)))
    return mix(*parts)


def register():
    """Kassa: klik, la open en rinkel."""
    drawer = band(noise(0.18), 400, 3000) * decay(0.18, 22)
    ding = sum(np.sin(2 * np.pi * f * time_of(0.7)) * decay(0.7, 7) for f in (2093, 4192, 5290)) / 3
    return mix((0, rim(), 0.7), (0.06, drawer, 0.6), (0.1, ding, 0.7), (0.16, coins(4), 0.35))


def steps():
    """Een paar mensen lopen weg."""
    parts = []
    for i in range(5):
        x = band(noise(0.09), 150, 1600) * decay(0.09, 45) + sweep(130, 70, 0.09, 40) * decay(0.09, 40) * 0.8
        parts.append((i * 0.12 + rng.uniform(0, 0.02), x, 0.65 + 0.35 * (i % 2)))
        parts.append((i * 0.12 + rng.uniform(0.03, 0.07), x, 0.35))
    return mix(*parts)


def melody(notes, gap, last, instrument=epiano):
    return mix(*[(i * gap, instrument(note(n), last if i == len(notes) - 1 else gap * 1.6), 0.6) for i, n in enumerate(notes)])


def won():
    b = 0.17
    line = [(0, "D4", b), (1, "F4", b), (2, "A4", b), (3, "D5", b * 2), (5, "C5", b), (6, "D5", b * 8)]
    parts = [(at * b, brass(note(n), d), 0.55) for at, n, d in line]
    parts += [(6 * b, brass(note(n), b * 8), 0.35) for n in ("D3", "A3", "F#4", "A4")]
    parts += [(at * b, kick(), 0.8) for at in (0, 3, 6)] + [(6 * b, band(noise(1.6), 4000, None) * decay(1.6, 3), 0.25)]
    return fade_out(room(mix(*parts), 0.9, 0.3), 0.6)


def lost():
    b = 0.34
    parts = [(at * b, brass(note(n), d * b), 0.5) for at, n, d in ((0, "A4", 1), (1, "G#4", 1), (2, "F4", 1), (3, "D4", 4))]
    parts += [(3 * b, brass(note(n), 4 * b), 0.3) for n in ("D3", "F3", "A3")] + [(3 * b, tom(55, 1.0), 0.9)]
    return fade_out(room(mix(*parts), 1.1, 0.35), 0.7)


# naam -> (geluid, sterkte van de piek). Varianten hebben een cijfer: het spel kiest er steeds een andere.
# ---------- Kreten per gang ----------

def rolled(x, start, end, rate=24):
    """Een rollende r: de klank wordt een paar keer kort onderbroken."""
    t = np.arange(len(x)) / SR
    inside = (t > start) & (t < end)
    return x * np.where(inside, 0.35 + 0.65 * (np.sin(2 * np.pi * rate * t) > -0.2), 1)


def burst(low, high, dur=0.03, gain=0.6):
    """De tik van een k, p of t."""
    return band(noise(dur), low, high) * decay(dur, 110) * gain


def after(consonant, x, gap=0.02):
    return mix(consonant, (gap, x, 1))


# Drie kreten per gang: (toonhoogtes, klinkers, duur) voor voice(), met eromheen wat de mond verder doet.
# Geen woorden, maar wel de klank waaraan je de gang herkent.
SHOUTS = {
    # eh! / aoh! / uè!
    "mafia": (lambda: voice([150, 215, 160], ("e",), 0.24, 0.12, 0.3, 1.08, 0.015, 0.1, 0.05),
              lambda: voice([135, 200, 190, 120], ("a", "o", "o"), 0.42, 0.12, 0.3, 1.1, 0.02, 0.16),
              lambda: voice([170, 180, 235, 170], ("oe", "e", "e"), 0.36, 0.12, 0.3, 1.05, 0.02, 0.12)),
    # kiai: kort en scherp / ora! / tooo!
    "yakuza": (lambda: voice([260, 330, 240], ("i", "a"), 0.26, 0.18, 0.55, 0.98, 0.008, 0.07),
               lambda: rolled(voice([140, 170, 260, 200], ("o", "o", "a", "a"), 0.4, 0.14, 0.6, 1.08, 0.015, 0.1), 0.13, 0.2, 22),
               lambda: after(burst(1500, 5000), voice([210, 250, 235, 150], ("o",), 0.44, 0.16, 0.55, 1.05, 0.01, 0.15))),
    # diep en schor: raah! / yeah! / hoo!
    "bikers": (lambda: rolled(voice([95, 130, 120, 80], ("o", "a", "a"), 0.55, 0.3, 0.75, 1.22, 0.03, 0.2), 0.0, 0.12, 28),
               lambda: voice([110, 165, 150, 95], ("i", "e", "a"), 0.46, 0.28, 0.7, 1.2, 0.02, 0.18),
               lambda: voice([100, 125, 95], ("oe", "o"), 0.36, 0.3, 0.7, 1.25, 0.03, 0.14, 0.09)),
    # oi! in drie soorten
    "skinheads": (lambda: voice([150, 215, 220, 175], ("o", "o", "i"), 0.32, 0.14, 0.5, 1.1, 0.01, 0.09),
                  lambda: mix(voice([160, 220, 180], ("o", "i"), 0.2, 0.14, 0.5, 1.08, 0.01, 0.06), (0.24, voice([170, 240, 190], ("o", "i"), 0.26, 0.14, 0.5, 1.08, 0.01, 0.09), 1)),
                  lambda: voice([130, 185, 190, 140], ("o", "o", "i"), 0.44, 0.18, 0.6, 1.16, 0.015, 0.12)),
    # weeey! / come on-achtig / hup hup
    "hooligans": (lambda: voice([190, 250, 260, 245, 180], ("oe", "e", "e", "i"), 0.6, 0.18, 0.45, 1.02, 0.02, 0.2),
                  lambda: after(burst(1200, 4000), voice([170, 160, 235, 180], ("a", "u", "o", "o"), 0.46, 0.18, 0.45, 1.04, 0.01, 0.14)),
                  lambda: voice([210, 280, 220], ("a",), 0.3, 0.22, 0.5, 1.0, 0.015, 0.1, 0.08)),
    # hup! / yeoow! / hiyah!
    "irish": (lambda: voice([220, 300, 230], ("u",), 0.17, 0.16, 0.35, 0.98, 0.01, 0.05, 0.07),
              lambda: voice([200, 290, 340, 260], ("i", "a", "o", "oe"), 0.55, 0.12, 0.3, 0.96, 0.02, 0.18),
              lambda: voice([180, 230, 300, 210], ("i", "i", "a", "a"), 0.42, 0.14, 0.35, 1.0, 0.02, 0.13, 0.07)),
    # ey! / uepa! / wooh!
    "miami": (lambda: voice([190, 245, 205], ("e", "e", "i"), 0.3, 0.1, 0.22, 1.0, 0.015, 0.11),
              lambda: mix(voice([200, 260, 270], ("oe", "e"), 0.24, 0.1, 0.22, 1.0, 0.02, 0.03), (0.27, burst(400, 3000), 1), (0.29, voice([255, 235, 170], ("a",), 0.3, 0.1, 0.25, 1.0, 0.008, 0.14), 1)),
              lambda: voice([230, 330, 350, 270], ("oe",), 0.5, 0.12, 0.2, 0.98, 0.03, 0.18)),
    # grito: ay-ay-ay! / ajúa! / ey!
    "cartels": (lambda: mix(*[(0.21 * i, voice([260 + 25 * i, 330 + 25 * i, 270], ("a", "i"), 0.2, 0.1, 0.3, 1.0, 0.012, 0.05), 0.85 + 0.07 * i) for i in range(3)]),
                lambda: mix(voice([210, 225], ("a",), 0.16, 0.12, 0.35, 1.05, 0.015, 0.04), (0.16, voice([240, 350, 340, 210], ("oe", "oe", "a", "a"), 0.5, 0.12, 0.35, 1.02, 0.03, 0.18, 0.06), 1)),
                lambda: voice([170, 225, 175], ("e", "i"), 0.27, 0.13, 0.4, 1.1, 0.012, 0.1)),
}


def war_cry(gang):
    """De hele groep valt binnen: vier tot zes man roepen de kreet door elkaar, en dan nog een keer samen."""
    out = []
    for i in range(12):
        x = SHOUTS[gang][int(rng.integers(0, 2))]()
        by = rng.uniform(0.86, 1.1)   # iedereen heeft een eigen stem
        x = np.interp(np.arange(0, len(x) - 1, by), np.arange(len(x)), x)
        at = rng.uniform(0, 0.35) if i < 5 else 0.75 + rng.uniform(0, 0.09)
        out.append((at, x, rng.uniform(0.3, 0.6)))
    return room(mix(*out), 0.7, 0.35)


SOUNDS = {
    "punch_1": (lambda: punch(0.2, 0.3), 0.8), "punch_2": (lambda: punch(0.6, 0.0), 0.8),
    "punch_3": (lambda: punch(0.4, 0.7), 0.8), "punch_4": (lambda: punch(1.0, 0.2), 0.8),
    "club_1": (lambda: club(330), 0.85), "club_2": (lambda: club(260), 0.85),
    "blade_1": (blade, 0.75), "blade_2": (blade, 0.75),
    "swing_1": (lambda: whoosh(0.2, 500, 2600), 0.4), "swing_2": (lambda: whoosh(0.26, 380, 2000), 0.4),
    "throw_1": (lambda: whoosh(0.38, 300, 3200), 0.5),
    "glass_1": (glass, 0.75), "glass_2": (glass, 0.75),
    "metal_1": (lambda: metal(620), 0.75), "metal_2": (lambda: metal(480), 0.75),
    "smash_1": (smash, 0.85), "fall_1": (body_fall, 0.9), "fall_2": (body_fall, 0.9),
    "door_1": (door, 0.95), "bell_1": (bell, 0.7), "bell_end_1": (lambda: bell(3), 0.7),
    # Kreunen bij een harde klap
    "grunt_1": (lambda: voice([150, 125, 95], "u", 0.2, 0.2, 0.5, 1.05, 0.01, 0.12), 0.6),
    "grunt_2": (lambda: voice([125, 140, 90], ("u", "oe"), 0.24, 0.2, 0.5, 1.12, 0.01, 0.14), 0.6),
    "grunt_3": (lambda: voice([185, 150, 120], ("a", "u"), 0.18, 0.25, 0.4, 0.98, 0.01, 0.1), 0.6),
    "grunt_4": (lambda: voice([110, 118, 80], ("o", "u"), 0.27, 0.2, 0.6, 1.15, 0.01, 0.16), 0.6),
    # Wie valt, roept langer
    "groan_1": (lambda: voice([190, 165, 110, 80], ("a", "a", "u"), 0.62, 0.22, 0.5, 1.05, 0.02, 0.35), 0.65),
    "groan_2": (lambda: voice([150, 170, 120, 75], ("o", "a", "u"), 0.7, 0.22, 0.55, 1.12, 0.02, 0.4), 0.65),
    # Geroep
    "shout_1": (lambda: voice([170, 235, 215, 160], ("e", "e", "i"), 0.36, 0.14, 0.35, 1.05, 0.02, 0.12, 0.07), 0.7),   # hey!
    "shout_2": (lambda: voice([150, 205, 225, 170], ("o", "o", "i"), 0.38, 0.12, 0.4, 1.1, 0.015, 0.12), 0.7),         # oi!
    "shout_3": (lambda: voice([200, 250, 180], ("a",), 0.3, 0.16, 0.45, 1.0, 0.02, 0.12, 0.08), 0.7),                  # ha!
    "shout_4": (lambda: voice([140, 190, 200, 150], ("i", "a", "a"), 0.46, 0.14, 0.45, 1.12, 0.02, 0.2), 0.7),         # ya!
    "cheer_1": (cheer, 0.8), "cheer_2": (cheer, 0.8), "ooh_1": (ooh, 0.7), "ooh_2": (ooh, 0.7),
    "crowd": (murmur, 0.6),
    "click_1": (click, 0.4), "tap_1": (rim, 0.35), "step_1": (steps, 0.5), "buy_1": (register, 0.6), "coins_1": (lambda: coins(5), 0.4),
    "level_1": (lambda: melody(("D5", "F#5", "A5"), 0.07, 0.4), 0.5),
    "promote_1": (lambda: room(melody(("D4", "F4", "A4", "D5"), 0.11, 0.7, brass), 0.6, 0.25), 0.6),
    "turn_1": (lambda: melody(("A4", "D5"), 0.12, 0.6), 0.45),
    "news_1": (lambda: melody(("D4", "G#4"), 0.14, 0.7), 0.5),
    "win_1": (won, 0.8), "lose_1": (lost, 0.8),
}
for gang, shouts in SHOUTS.items():
    for number, shout in enumerate(shouts, 1):
        SOUNDS[f"shout_{gang}_{number}"] = (shout, 0.7)
    SOUNDS[f"cry_{gang}_1"] = (lambda gang=gang: war_cry(gang), 0.8)
