#!/bin/zsh
# Compile Coquille.app et l'installe dans /Applications
set -euo pipefail
cd "$(dirname "$0")"

# Compilation dans un dossier temporaire : la seule copie de l'app est celle de /Applications
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
APP="$TMP/Coquille.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
[ -f icon/Coquille.icns ] || ./make-icon.sh
cp icon/Coquille.icns "$APP/Contents/Resources/Coquille.icns"
# Icône Liquid Glass pour macOS 26 : sans le document Icon Composer compilé (Assets.car + CFBundleIconName),
# le système enferme le .icns aplati dans un carré gris. Le .icns reste pour macOS 14 et 15.
xcrun actool icon/Coquille.icon --compile "$APP/Contents/Resources" --app-icon Coquille \
  --platform macosx --target-device mac --minimum-deployment-target 14.0 \
  --output-partial-info-plist "$TMP/icone.plist" >/dev/null
# Rubik, la police du logotype (licence OFL, texte de licence joint)
cp fonts/Rubik.ttf fonts/OFL-Rubik.txt "$APP/Contents/Resources/"

# Une table de textes par langue. Le français est la langue du code, son dossier dit seulement à macOS qu'il existe
cp -R Localization/*.lproj "$APP/Contents/Resources/"

swift build -c release
cp "$(swift build -c release --show-bin-path)/Coquille" "$APP/Contents/MacOS/Coquille"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Coquille</string>
  <key>CFBundleIdentifier</key><string>local.coquille</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>Coquille</string>
  <key>CFBundleIconFile</key><string>Coquille</string>
  <key>CFBundleIconName</key><string>Coquille</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.2</string>
  <key>CFBundleVersion</key><string>3</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST

codesign --force --sign - --identifier local.coquille "$APP"

pkill -x Coquille 2>/dev/null || true
rm -rf /Applications/Coquille.app
cp -R "$APP" /Applications/
# La signature ad hoc change à chaque compilation : l'ancienne autorisation Accessibilité ne vaut plus rien.
# On l'efface pour que la case des Réglages Système dise vrai. Elle est à réactiver après chaque compilation.
tccutil reset Accessibility local.coquille >/dev/null 2>&1 || true
echo "OK → /Applications/Coquille.app"
