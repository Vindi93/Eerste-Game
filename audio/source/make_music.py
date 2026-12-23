"""De muziek: vier stukken in d mineur die rondlopen, met steeds hetzelfde motief erin."""
from synth import *

# Het motief van het spel: (tel, noot, duur). De gis geeft het de spannende klank.
THEME = [(0, "D5", 1.4), (1.5, "E5", 0.5), (2, "F5", 1), (3, "A5", 1), (4, "G#5", 1.5), (5.5, "A5", 0.5), (6, "E5", 2)]
ANSWER = [(0, "F5", 1.4), (1.5, "E5", 0.5), (2, "D5", 1), (3, "Bb4", 1), (4, "C#5", 1.5), (5.5, "D5", 0.5), (6, "E5", 2)]
ENDING = ANSWER[:4] + [(4, "C#5", 1), (5, "E5", 1), (6, "D5", 2)]   # hetzelfde, maar nu komt het thuis


def down(name, octaves=1):
    return name[:-1] + str(int(name[-1]) - octaves)


def play_line(song, bar, line, instrument, gain, pan=0.0, wet=0.3, octaves=0):
    for beat, name, dur in line:
        song.add(bar, beat, instrument(note(down(name, octaves)), dur * song.beat), gain, pan, wet)


def tremolo(freq, dur):
    """Gitaar met een trillende klank."""
    x = pluck(freq, dur + 0.8, 0.55, 0.998)
    return x * (0.75 + 0.25 * np.sin(2 * np.pi * 5.5 * np.arange(len(x)) / SR))


def menu():
    """Titelscherm: langzaam en donker, een lege straat bij nacht."""
    s = Song(78, 16, swing=0.3, tail=4)
    chords = [("D2", "F3 A3 C4 E4"), ("D2", "F3 A3 B3 E4"), ("Bb1", "D3 F3 A3 D4"), ("A1", "C#3 G3 Bb3 E4"),
              ("D2", "F3 A3 C4 E4"), ("D2", "F3 A3 B3 E4"), ("Bb1", "D3 F3 A3 D4"), ("A1", "C#3 G3 Bb3 E4"),
              ("G1", "Bb2 F3 A3 D4"), ("C2", "E3 Bb3 D4"), ("F1", "A2 E3 G3 C4"), ("Bb1", "D3 F3 A3 C4"),
              ("E2", "G3 Bb3 D4"), ("A1", "C#3 G3 Bb3 E4"), ("D2", "F3 A3 C4 E4"), ("A1", "C#3 G3 Bb3")]
    fifth = {"D2": "A2", "Bb1": "F2", "A1": "E2", "G1": "D2", "C2": "G2", "F1": "C2", "E2": "Bb1"}
    for bar, (root, chord) in enumerate(chords):
        s.add(bar, 0, upright(note(root), 1.3), 0.9)
        s.add(bar, 2, upright(note(fifth[root]), 0.7), 0.7)
        s.add(bar, 3.5, upright(note(root), 0.35), 0.55)
        for i, n in enumerate(chord.split()):
            s.add(bar, 0.02 * i, epiano(note(n), 2.2), 0.19, -0.3 + 0.2 * i, 0.4)
            if bar % 2:
                s.add(bar, 2.5, epiano(note(n), 0.6), 0.11, -0.3 + 0.2 * i, 0.4)
        for beat in (0, 1, 1.5, 2, 3, 3.5):
            s.add(bar, beat, hat(0.09, 40), 0.1 if beat % 1 else 0.17, 0.3, 0.1)
        s.add(bar, 0, kick(45, 120), 0.4)
        s.add(bar, 2.5, kick(45, 120), 0.25)
        for beat in (1, 3):
            s.add(bar, beat, rim(), 0.22, -0.15, 0.6)
    for bar, line in ((0, THEME), (2, ANSWER), (4, THEME), (6, ENDING)):
        play_line(s, bar, line, tremolo, 0.42, 0.2, 0.6, 1)
    for bar, line in ((8, [(0, "D5", 2), (2, "Bb4", 1), (3, "A4", 1), (4, "G4", 3)]), (10, [(0, "A4", 2), (2, "C5", 1), (3, "E5", 1), (4, "D5", 3)]),
                      (12, [(0, "G4", 1.5), (1.5, "Bb4", 0.5), (2, "D5", 2), (4, "C#5", 3)]), (14, [(0, "D5", 3)])):
        play_line(s, bar, line, strings, 0.2, -0.2, 0.7)
        play_line(s, bar, line, tremolo, 0.25, 0.25, 0.6, 1)
    return s.render(2.2)


def city():
    """De kaart: een rustige beat waar je lang naar kunt luisteren."""
    s = Song(86, 24, swing=0.32, tail=3)
    loop = [("D2", "F3 A3 C4 E4"), ("Bb1", "D3 F3 A3 C4"), ("G1", "Bb2 D3 F3 A3"), ("A1", "C#3 E3 G3 Bb3")]
    middle = [("G1", "Bb2 D3 F3 A3"), ("C2", "E3 G3 Bb3 D4"), ("F1", "A2 C3 E3 G3"), ("Bb1", "D3 F3 A3 C4")]
    under_theme = [loop[0], ("D2", "F3 A3 B3 E4"), loop[2], loop[3]]
    for bar in range(24):
        root, chord = (middle if 8 <= bar < 12 else under_theme if bar // 4 in (1, 5) else loop)[bar % 4]
        r = note(root)
        for beat, f, d in ((0, r, 0.9), (1.5, r, 0.3), (2.5, r * 1.5, 0.4), (3.5, r * 2 if bar % 2 else r * 1.122, 0.25)):
            s.add(bar, beat, upright(f, d), 0.95)
        for i, n in enumerate(chord.split()):
            s.add(bar, 0.5, epiano(note(n), 1.2), 0.15, -0.35 + 0.22 * i, 0.35)
            s.add(bar, 2.5 if bar % 2 else 3, epiano(note(n), 0.5), 0.11, -0.35 + 0.22 * i, 0.35)
        thin = bar in (11, 23)   # even adem voor het volgende stuk
        for beat in (0, 2.5) if thin else (0, 1.75, 2.5):
            s.add(bar, beat, kick(50, 150), 0.7 if beat != 1.75 else 0.4)
        for beat in (1, 3):
            s.add(bar, beat, snare(0.2, 180), 0.36, 0, 0.25)
        for k in range(8):
            if not thin or k < 4:
                s.add(bar, k / 2, hat(), 0.2 if k % 2 == 0 else 0.12, 0.25, 0.05)
    # Het motief komt kort langs en laat daarna ruimte
    play_line(s, 4, THEME, tremolo, 0.3, 0.3, 0.5, 1)
    play_line(s, 6, ANSWER, tremolo, 0.3, 0.3, 0.5, 1)
    play_line(s, 8, [(0, "D5", 3), (4, "E5", 3), (8, "C5", 3), (12, "D5", 3)], strings, 0.13, -0.3, 0.6)
    play_line(s, 16, [(0.5, "A4", 0.4), (1, "C5", 0.4), (1.5, "D5", 1), (4.5, "F5", 0.4), (5, "D5", 0.4), (5.5, "C5", 1),
                      (8.5, "Bb4", 0.4), (9, "D5", 0.4), (9.5, "A4", 1), (12.5, "G4", 0.4), (13, "Bb4", 0.4), (13.5, "C#5", 1)], epiano, 0.24, -0.25, 0.5)
    play_line(s, 20, THEME, tremolo, 0.24, 0.3, 0.5, 1)
    play_line(s, 22, ENDING, tremolo, 0.24, 0.3, 0.5, 1)
    return s.render(1.6)


def fight():
    """Gevecht op straat of in een gebouw: snel, met een stuwende bas."""
    s = Song(136, 24, tail=2)
    riff = [(0, "D2"), (0.5, "D2"), (1, "D3"), (1.5, "D2"), (2, "D2"), (2.5, "F2"), (3, "D2"), (3.5, "Eb2")]
    lift = {8: 0, 9: 0, 10: -4, 11: -4, 12: -7, 13: -7, 14: -5, 15: -5}   # het middenstuk verschuift de riff
    for bar in range(24):
        up = 2 ** (lift.get(bar, 0) / 12)
        for beat, n in riff:
            s.add(bar, beat, synth_bass(note(n) * up, 0.42 * s.beat, 5.0, 1100), 0.3)
        fill = bar % 8 == 7
        for beat in (0, 0.75, 2, 2.75) if bar % 2 else (0, 1.5, 2, 3.5):
            s.add(bar, beat, kick(), 0.75)
        for beat in (1, 2.5, 3, 3.25, 3.5, 3.75) if fill else (1, 3):
            s.add(bar, beat, snare(), 0.5, 0, 0.15)
        for k in range(8):
            s.add(bar, k / 2, hat(0.05, 80), 0.24 if k % 2 == 0 else 0.15, 0.3)
        if bar >= 16:
            for k in range(4):
                s.add(bar, k + 0.75, hat(0.04, 100), 0.12, -0.3)
        # Korte stoten van de blazers
        if bar >= 4 and bar % 2 == 0:
            for n in ("D4", "F4", "A4"):
                s.add(bar, 0, brass(note(n) * up, 0.18), 0.3, 0.2, 0.3)
                s.add(bar, 1.5, brass(note(n) * up, 0.12), 0.24, 0.2, 0.3)
        if 8 <= bar < 16:   # strijkers die zenuwachtig heen en weer gaan
            for k in range(16):
                s.add(bar, k / 4, strings(note(("D4", "F4", "A4", "G#4")[k % 4]) * up, 0.05, 0.01), 0.34, -0.3, 0.2)
    for bar, line in ((16, THEME), (18, ANSWER), (20, THEME), (22, ENDING)):
        play_line(s, bar, line, brass, 0.36, -0.15, 0.35, 1)
    return s.render(1.0, 1.5)


def cage():
    """De fight club: zwaar en slepend, met ruimte voor het publiek."""
    s = Song(98, 16, tail=3)
    for bar in range(16):
        line = [(0, "D2", 0.9), (1.5, "D2", 0.4), (2.25, "F2", 0.6), (3, "Eb2", 0.8)] if bar % 4 != 3 else [(0, "Bb1", 1.4), (2, "A1", 1.6)]
        for beat, n, d in line:
            s.add(bar, beat, synth_bass(note(n), d * s.beat, 7.0, 800), 0.4)
        for beat in (0, 1.5, 2.25) if bar % 2 == 0 else (0, 0.75, 2.25, 3.5):
            s.add(bar, beat, kick(42, 160, 0.45), 0.85)
        s.add(bar, 2, clap(), 0.7, 0, 0.45)
        s.add(bar, 2, snare(0.25, 170), 0.4, 0, 0.3)
        for k in range(16):
            if k % 4 != 3 or bar % 4 == 3:
                s.add(bar, k / 4, hat(0.04, 95), 0.16 if k % 2 == 0 else 0.09, 0.3 if k % 4 else -0.3)
        if bar % 4 == 3:
            for i, beat in enumerate((3, 3.25, 3.5, 3.75)):
                s.add(bar, beat, tom(130 - i * 18), 0.45, -0.4 + i * 0.27, 0.3)
        if bar >= 8:
            for beat in (0, 1, 2, 3):   # stampende voeten
                s.add(bar, beat, tom(62, 0.3), 0.35, 0, 0.5)
    for bar, line in ((4, THEME), (6, ANSWER), (12, THEME), (14, ENDING)):
        play_line(s, bar, line, brass, 0.32, 0.15, 0.5, 2 if bar < 8 else 1)
    return s.render(1.8, 1.6)


TRACKS = {"menu": menu, "city": city, "fight": fight, "cage": cage}
