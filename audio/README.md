# Geluid en muziek

Alles in `music/` en `sfx/` is gemaakt door de scripts in `source/`. Alle melodieën zijn zelf bedacht.

De muziek van Mafia, Bikers, Skinheads, Hooligans, Miami en Cartels, het titelscherm, de Fight Club en de deuntjes
bij winst, verlies, promotie, beurt en nieuws gebruiken opnames van echte instrumenten uit
MuseScore_General, een gratis verzameling onder de MIT-licentie, met delen in het publieke domein. Je mag ze in een spel
gebruiken dat je verkoopt. De namen van de makers en de licentie staan in `source/MuseScore_General_LICENSE.txt`: zet die
mee in de credits. Al het andere geluid is uitgerekend, zonder opnames van anderen.

Opnieuw maken (Python met numpy, scipy en pyfluidsynth, en ffmpeg en de verzameling uit `source/real.py`):

    python3 audio/source/make_audio.py            # alles
    python3 audio/source/make_audio.py city door_1   # alleen deze

- `source/make_gangs.py`: het thema van elke gang, in drie lagen: calm voor op de kaart, fight erbij in
  een gevecht, en hot als het spannend wordt
- `source/make_music.py`: de vier muziekstukken (menu, city, fight, cage)
- `source/make_sfx.py`: alle effecten en het publiek van de Fight Club
- `source/real.py`: de echte instrumenten en de gitaarversterker
- `source/synth.py`: de instrumenten en filters

Hoe hard en hoe vaak iets klinkt, staat in `Sound.gd`. Komt er later toch geluid van iemand anders bij,
schrijf dan hier op waar het vandaan komt en onder welke licentie.
