#!/bin/sh
# Maakt een webexport klaar om te publiceren: eigen service worker en een versienummer,
# waarmee een geopend spel ziet dat er een nieuwere versie online staat.
# Gebruik: pwa/finish_export.sh <map met de export> <versie>
set -eu
OUT="$1"
VERSION="$2"
# De pakketjes uit make_packs.gd, zie Packs.gd
PACKS=$(cd "$OUT/packs" && printf "'%s'," *.pck)
sed -e "s/__VERSION__/$VERSION/" -e "s/__PACKS__/$PACKS/" "$(dirname "$0")/service_worker.js" > "$OUT/index.service.worker.js"
grep -q "__VERSION__" "$OUT/index.html"   # anders werkt de updatemelding niet
sed -i "s/__VERSION__/$VERSION/" "$OUT/index.html"
printf '%s' "$VERSION" > "$OUT/version.txt"
