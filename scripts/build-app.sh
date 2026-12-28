#!/usr/bin/env bash
#
# Builds Panook.app and signs it with the personal Apple Development identity.
#
# Usage: scripts/build-app.sh [release|debug]
#
# Signing is pinned to the team below. If no matching identity is found the
# script aborts instead of falling back to any other certificate.

set -euo pipefail

TEAM_ID="SWAKFB6A2G"
CONFIG="${1:-release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Panook.app"

cd "$ROOT"

echo "==> swift build -c $CONFIG"
swift build -c "$CONFIG" --product Panook
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

echo "==> Packaging $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Panook" "$APP/Contents/MacOS/Panook"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

echo "==> Looking for an Apple Development identity of team $TEAM_ID"
IDENTITY=""
ALL_CERTS="$(security find-certificate -a -Z -p)"
while read -r hash; do
    pem="$(printf '%s\n' "$ALL_CERTS" | awk -v h="$hash" '
        /^SHA-1 hash:/ { found = ($3 == h) ; next }
        found { print }
        /END CERTIFICATE/ { found = 0 }
    ')"
    [ -z "$pem" ] && continue
    if printf '%s\n' "$pem" | openssl x509 -noout -subject 2>/dev/null | grep -q "OU *= *$TEAM_ID"; then
        IDENTITY="$hash"
        break
    fi
done < <(security find-identity -v -p codesigning | awk '/"Apple Development:/ { print $2 }')

if [ -z "$IDENTITY" ]; then
    echo "error: no valid 'Apple Development' identity for team $TEAM_ID in the keychain." >&2
    exit 1
fi

echo "==> Signing"
codesign --force --options runtime --timestamp=none --sign "$IDENTITY" "$APP"

TEAM_SIGNED="$(codesign -dv "$APP" 2>&1 | awk -F= '/^TeamIdentifier=/ { print $2 }')"
if [ "$TEAM_SIGNED" != "$TEAM_ID" ]; then
    echo "error: signed with team '$TEAM_SIGNED', expected '$TEAM_ID'." >&2
    exit 1
fi

echo "==> Done: $APP (team $TEAM_SIGNED)"
