# DNS & Bonjour

Kleine macOS-Menüleisten-App, die mit einem Klick den DNS-Cache und/oder den Bonjour-/mDNS-Cache leert
(`dscacheutil -flushcache`, `killall -HUP mDNSResponder`). macOS fragt dabei nach Administratorrechten.

## Installation

DMG aus den [Releases](../../releases/latest) laden, öffnen und die App nach „Programme“ ziehen.
Voraussetzung: macOS 13 oder neuer, Apple-Chip oder Intel. Die App ist mit Developer ID signiert und von Apple beglaubigt.

## Selbst bauen

```bash
cd DNSBonjourMenu && ./build-macos.sh
```

Das Skript baut die App universell, signiert sie mit „Developer ID Application“, lässt App und DMG von Apple beglaubigen
(notarytool-Profil im Schlüsselbund, `NOTARY_PROFILE=…`) und lädt die DMG auf den eigenen Server hoch.
`UPLOAD=0` ohne Upload, `NOTARIZE=0` ohne Beglaubigung, `IDENTITY=…` wählt ein anderes Zertifikat.

## Lizenz

MIT, siehe [LICENSE](LICENSE).
