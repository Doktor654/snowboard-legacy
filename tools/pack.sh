#!/bin/sh
# Bygger exe-filen och packar den för att skicka: build/SnowboardLegacy_test.zip
cd "$(dirname "$0")/.." || exit 1
sh tools/export.sh
python - <<'P'
import zipfile
z = zipfile.ZipFile('build/SnowboardLegacy_test.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=6)
for a, b in (('build/SnowboardLegacy.exe', 'SnowboardLegacy.exe'), ('build/CREDITS.md', 'CREDITS.txt'), ('build/music/README.txt', 'music/README.txt'), ('build/boombox/README.txt', 'boombox/README.txt')): z.write(a, 'SnowboardLegacy/' + b)
z.writestr('SnowboardLegacy/LÄS MIG.txt', '\ufeff' + open('tools/vantext.txt', encoding='utf-8').read().replace('\n', '\r\n'))
z.close()
P
ls -la build/*.zip
