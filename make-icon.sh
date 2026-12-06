#!/bin/zsh
# Fabrique icon/Coquille.icns à partir du document Icon Composer icon/Coquille.icon (rendu Liquid Glass par ictool)
set -euo pipefail
cd "$(dirname "$0")/icon"
ICTOOL="/Applications/Icon Composer.app/Contents/Executables/ictool"
T=$(mktemp -d); S="$T/Coquille.iconset"; mkdir -p "$S"
"$ICTOOL" Coquille.icon --export-image --output-file "$T/full.png" --platform macOS --rendition Default --width 1024 --height 1024 --scale 1 >/dev/null
# Gabarit des icônes macOS : la forme occupe 824 px sur 1024, centrée
magick "$T/full.png" -resize 824x824 -background none -gravity center -extent 1024x1024 "$T/padded.png"
for n in 16 32 128 256 512; do
  magick "$T/padded.png" -resize ${n}x${n} "$S/icon_${n}x${n}.png"
  magick "$T/padded.png" -resize $((n*2))x$((n*2)) "$S/icon_${n}x${n}@2x.png"
done
iconutil -c icns "$S" -o Coquille.icns
rm -rf "$T"
echo "OK → icon/Coquille.icns"
