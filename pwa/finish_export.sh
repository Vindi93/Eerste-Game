#!/bin/sh
# Maakt een webexport klaar om te publiceren: eigen service worker en een versienummer,
# waarmee een geopend spel ziet dat er een nieuwere versie online staat.
# Gebruik: pwa/finish_export.sh <map met de export> <versie>
set -eu
OUT="$1"
VERSION="$2"
sed "s/__VERSION__/$VERSION/" "$(dirname "$0")/service_worker.js" > "$OUT/index.service.worker.js"
grep -q "__VERSION__" "$OUT/index.html"   # anders werkt de updatemelding niet
sed -i "s/__VERSION__/$VERSION/" "$OUT/index.html"
printf '%s' "$VERSION" > "$OUT/version.txt"
