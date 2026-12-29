"""De muziek: vier stukken in d mineur die rondlopen, met steeds hetzelfde motief erin."""
from real import drum, guitar, real, solo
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


class Band(Song):
    """Echte muzikanten: niemand speelt precies op de tel of steeds even hard."""

    def add(self, bar, beat, x, gain=1.0, pan=0.0, wet=0.0):
        if beat * 2 % 1 != 0.5 and bar * 4 + beat > 0.1:   # de swing kijkt naar de precieze tel
            beat += rng.uniform(-0.007, 0.007) / self.beat
        super().add(bar, beat, x, gain * rng.uniform(0.9, 1.1), pan, wet)

    def hits(self, bar, pattern, sound, gain, pan=0.0, wet=0.0):
        """Een maat in 16 stappen: x is een slag, o een zachte, - is stil."""
        for k, c in enumerate(pattern.replace(" ", "")):
            if c != "-":
                self.add(bar, k / 4, sound(), gain * (0.5 if c == "o" else 1), pan, wet)


def lonely_guitar(freq, dur):
    """Een jazzgitaar met een langzaam trillende versterker."""
    x = real(26, 100, 0.9, 62)(freq, dur)
    return x * (0.78 + 0.22 * np.sin(2 * np.pi * 5.2 * np.arange(len(x)) / SR))


def menu():
    """Titelscherm: langzaam en donker, een lege straat bij nacht. Halverwege valt het orkest in."""
    s = Band(78, 16, swing=0.3, tail=5)
    chords = [("D2", "F3 A3 C4 E4"), ("D2", "F3 A3 B3 E4"), ("Bb1", "D3 F3 A3 D4"), ("A1", "C#3 G3 Bb3 E4"),
              ("D2", "F3 A3 C4 E4"), ("D2", "F3 A3 B3 E4"), ("Bb1", "D3 F3 A3 D4"), ("A1", "C#3 G3 Bb3 E4"),
              ("G1", "Bb2 F3 A3 D4"), ("C2", "E3 Bb3 D4"), ("F1", "A2 E3 G3 C4"), ("Bb1", "D3 F3 A3 C4"),
              ("E2", "G3 Bb3 D4"), ("A1", "C#3 G3 Bb3 E4"), ("D2", "F3 A3 C4 E4"), ("A1", "C#3 G3 Bb3")]
    fifth = {"D2": "A2", "Bb1": "F2", "A1": "E2", "G1": "D2", "C2": "G2", "F1": "C2", "E2": "Bb1"}
    bass, keys, vibes = real(32, 104, 0.4, 40), real(0, 66, 0.9, 58), real(11, 66, 1.8, 65)
    for bar, (root, chord) in enumerate(chords):
        r = note(root)
        big = 8 <= bar < 14
        for beat, f, d in ((0, r, 1.2), (2, note(fifth[root]), 0.8), (3.5, r, 0.35)):
            s.add(bar, beat, bass(f, d), 0.9 if beat != 3.5 else 0.6)
        for i, n in enumerate(chord.split()):
            s.add(bar, 0.03 * i, keys(note(n), 2.0), 0.34, -0.3 + 0.15 * i, 0.4)
            if bar % 2:
                s.add(bar, 2.5, keys(note(n), 0.5), 0.2, -0.3 + 0.15 * i, 0.4)
            s.add(bar, 0, real(48, 95 if big else 62, 0.8)(note(n) * (2 if big else 1), 3.8 * s.beat), 0.2 if big else 0.08, 0.4 - 0.25 * i, 0.6)
        s.add(bar, 1.5, vibes(note(chord.split()[-1]) * 2, 1.6), 0.18, 0.45, 0.8)
        s.hits(bar, "x--- x-o- x--- x-o-", lambda: drum(51, 70, 40), 0.13, 0.35, 0.2)
        s.hits(bar, "---- x--- ---- x---", lambda: drum(38, 70, 40), 0.24, -0.15, 0.5)
        s.hits(bar, "x--- ---- --o- ----", lambda: drum(36, 80, 40), 0.4)
        if bar in (8, 12):
            s.add(bar, 0, real(47, 100, 1.5, 45)(r * 2, 1.0), 0.45, 0, 0.6)
            s.add(bar, 0, drum(49, 80, 48, 2.6), 0.16, 0.2, 0.6)
        if bar in (7, 11):   # de pauken kondigen het aan
            for k in range(8):
                s.add(bar, 3 + k / 8, real(47, 55 + 6 * k, 0.4, 45)(note("A2"), 0.12), 0.1 + 0.03 * k, 0, 0.5)
    far = real(59, 90, 0.3, 69)
    for bar, line in ((0, THEME), (2, ANSWER), (4, THEME), (6, ENDING)):
        play_line(s, bar, line, lonely_guitar, 0.62, 0.15, 0.6, 1)
        if bar >= 4:
            play_line(s, bar, line, far, 0.26, -0.25, 1.0)
    for bar, line in ((8, [(0, "D5", 2), (2, "Bb4", 1), (3, "A4", 1), (4, "G4", 3)]), (10, [(0, "A4", 2), (2, "C5", 1), (3, "E5", 1), (4, "D5", 3)]),
                      (12, [(0, "G4", 1.5), (1.5, "Bb4", 0.5), (2, "D5", 2), (4, "C#5", 3)]), (14, [(0, "D5", 3)])):
        play_line(s, bar, line, real(48, 112, 0.5, 72), 0.5, -0.15, 0.6)
        play_line(s, bar, line, real(60, 100, 0.4, 57), 0.36, 0.25, 0.6, 1)
    return s.render(3.0)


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
    """De fight club: zwaar en slepend, met lage gitaren, stampende voeten en ruimte voor het publiek."""
    s = Band(98, 16, tail=3)
    bass = real(34, 122, 0.08, 38)
    for bar in range(16):
        line = [(0, 0, 1.4), (1.5, 0, 0.7), (2.25, 3, 0.7), (3, 1, 0.9)] if bar % 4 != 3 else [(0, -4, 1.9), (2, -5, 1.9)]
        for beat, up, d in line:   # halve tonen boven de lage D
            key = 38 + up
            for side in (0, 1):
                s.add(bar, beat, guitar((key, key + 7, key + 12), d * s.beat, False, 12, 3, side, 0.2), 0.42 if bar >= 4 else 0.3, 0.85 if side else -0.85, 0.1)
            s.add(bar, beat, bass(note("D2") * 2 ** (up / 12), d * s.beat), 0.55)
        if bar % 4 != 3:
            for side in (0, 1):
                s.add(bar, 1, guitar((38, 45), 0.13, True, 14, 4, side), 0.36, 0.85 if side else -0.85)
                s.add(bar, 1.25, guitar((38, 45), 0.13, True, 14, 4, side), 0.36, 0.85 if side else -0.85)
        s.hits(bar, "x--- --x- -x-- ----" if bar % 2 == 0 else "x--x ---- -x-- --x-", lambda: drum(36, 124, 16), 0.75)
        s.hits(bar, "---- ---- x--- ----", lambda: drum(38, 124, 16), 0.75, 0, 0.45)
        s.hits(bar, "---- ---- x--- ----", clap, 0.4, 0, 0.45)
        s.hits(bar, "x-o- x-o- x-o- x-o-", lambda: drum(42, 105, 16), 0.2, 0.3)
        if bar % 4 == 3:
            for i, key in enumerate((50, 48, 45, 43)):
                s.add(bar, 3 + i / 4, drum(key, 122, 16), 0.55, -0.4 + i * 0.27, 0.3)
        if bar % 4 == 0:
            s.add(bar, 0, drum(49, 118, 16, 1.8), 0.32, -0.3, 0.25)
        if bar >= 8:   # stampende voeten
            s.hits(bar, "x--- x--- x--- x---", lambda: drum(41, 122, 16), 0.45, 0, 0.6)
    for bar, line in ((4, THEME), (6, ANSWER), (12, THEME), (14, ENDING)):
        play_line(s, bar, line, real(57, 116, 0.2, 55), 0.42, 0.2, 0.5, 2)
        play_line(s, bar, line, real(60, 116, 0.2, 57), 0.4, -0.2, 0.5, 1)
        if bar >= 8:
            play_line(s, bar, line, solo(9, 0.35), 0.4, 0.05, 0.4)
    return s.render(1.6, 1.4)


TRACKS = {"menu": menu, "city": city, "fight": fight, "cage": cage}
