# Geluid en muziek

Alles in `music/` en `sfx/` is uitgerekend door de scripts in `source/`. Er zit geen opgenomen, gekocht of
gedownload geluid in, en ook geen samples of melodieën van anderen. Er gelden dus geen licenties van derden,
ook niet als het spel wordt verkocht.

Opnieuw maken (Python met numpy en scipy, en ffmpeg):

    python3 audio/source/make_audio.py            # alles
    python3 audio/source/make_audio.py city door_1   # alleen deze

- `source/make_gangs.py`: het thema van elke gang, in drie lagen: calm voor op de kaart, fight erbij in
  een gevecht, en hot als het spannend wordt
- `source/make_music.py`: de vier muziekstukken (menu, city, fight, cage)
- `source/make_sfx.py`: alle effecten en het publiek van de Fight Club
- `source/synth.py`: de instrumenten en filters

Hoe hard en hoe vaak iets klinkt, staat in `Sound.gd`. Komt er later toch geluid van iemand anders bij,
schrijf dan hier op waar het vandaan komt en onder welke licentie.
