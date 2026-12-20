#!/bin/bash
# Baut DNSBonjourMenu für andere Macs: universell (Apple-Chip und Intel), ab macOS 13,
# mit Developer ID signiert, von Apple beglaubigt (notarisiert), als DMG.
#
# Voraussetzungen auf diesem Mac:
#  - Xcode bzw. Command Line Tools
#  - Zertifikat „Developer ID Application“ im Schlüsselbund
#  - notarytool-Profil im Schlüsselbund (Standard: cmephone, sonst NOTARY_PROFILE=…)
# Schalter: NOTARIZE=0 ohne Beglaubigung, UPLOAD=0 ohne Upload auf apps.wiederhol.de.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="DNSBonjourMenu"
APP="${APP_NAME}.app"
DMG="${APP_NAME}.dmg"
IDENTITY="${IDENTITY:-Developer ID Application: Thomas Wiederhold (83BLV56527)}"
NOTARY_PROFILE="${NOTARY_PROFILE:-cmephone}"
NOTARIZE="${NOTARIZE:-1}"
UPLOAD="${UPLOAD:-1}"
MIN_OS="13.0"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
UPLOAD_URL="https://apps.wiederhol.de/upload"

# 1. Universell bauen
echo "Baue $APP (arm64 + x86_64, ab macOS $MIN_OS)..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources" && cp AppIcon.icns "$APP/Contents/Resources/"
for arch in arm64 x86_64; do
  swiftc -parse-as-library -O -target "${arch}-apple-macos${MIN_OS}" \
    -framework SwiftUI -framework AppKit DNSBonjourMenuApp.swift -o "$WORK/$arch"
done
lipo -create "$WORK/arm64" "$WORK/x86_64" -output "$APP/Contents/MacOS/$APP_NAME"
chmod +x "$APP/Contents/MacOS/$APP_NAME"

# 2. Mit Developer ID und Hardened Runtime signieren
echo "Signiere mit $IDENTITY..."
codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
codesign --verify --strict --verbose=2 "$APP"

notarize() {  # $1 = Datei (zip oder dmg)
  echo "Beglaubige $(basename "$1") bei Apple (dauert meist 1–5 min)..."
  xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --wait | tee "$WORK/notary.log"
  if ! grep -q "status: Accepted" "$WORK/notary.log"; then
    id=$(awk '/^  id:/{print $2; exit}' "$WORK/notary.log")
    [ -n "$id" ] && xcrun notarytool log "$id" --keychain-profile "$NOTARY_PROFILE"
    echo "Beglaubigung abgelehnt." >&2
    exit 1
  fi
}

if [ "$NOTARIZE" = 1 ]; then
  ditto -c -k --keepParent "$APP" "$WORK/$APP_NAME.zip"
  notarize "$WORK/$APP_NAME.zip"
  xcrun stapler staple "$APP"
fi

# 3. DMG mit Verknüpfung zu /Applications, signiert und beglaubigt
echo "Erstelle $DMG..."
STAGING_DIR="$WORK/dmg"
mkdir -p "$STAGING_DIR"
ditto "$APP" "$STAGING_DIR/$APP"
ln -s /Applications "$STAGING_DIR/Programme"
rm -f "$DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING_DIR" -ov -format UDZO "$DMG" >/dev/null
codesign --force --timestamp --sign "$IDENTITY" "$DMG"

if [ "$NOTARIZE" = 1 ]; then
  notarize "$DMG"
  xcrun stapler staple "$DMG"
  spctl --assess --type execute --verbose=2 "$APP"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
fi

echo "Erstellt: $PWD/$APP und $PWD/$DMG"

# 4. Auf den Server hochladen
if [ "$UPLOAD" = 1 ]; then
  echo "Lade $DMG auf $UPLOAD_URL hoch..."
  # Falls Basic-Auth in Nginx aktiv ist, ergänze: -u "admin:DEIN_PASSWORT"
  HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" -F "file=@${DMG}" "$UPLOAD_URL")
  if [ "$HTTP_STATUS" = "200" ] || [ "$HTTP_STATUS" = "302" ]; then
    echo "✅ Upload erfolgreich! Verfügbar unter https://wiederhol.de"
  else
    echo "❌ Upload fehlgeschlagen (HTTP Status: $HTTP_STATUS)"
    exit 1
  fi
fi
