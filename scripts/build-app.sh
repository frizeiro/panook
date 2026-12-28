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
# Version is MARKETING_BASE.<commit count>, e.g. 0.1.27; the build number is the commit count.
# A clone needs its full history for the count (in CI: fetch-depth: 0).
MARKETING_BASE="0.1"
CONFIG="${1:-release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Panook.app"
STAGING="$ROOT/build/Panook.staging.app"

cd "$ROOT"

echo "==> swift build -c $CONFIG"
swift build -c "$CONFIG" --product Panook
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

# The bundle is assembled and signed in a staging folder; the previous
# build/Panook.app is only replaced once the new one is signed.
echo "==> Packaging"
rm -rf "$STAGING"
trap 'rm -rf "$STAGING"' EXIT
mkdir -p "$STAGING/Contents/MacOS" "$STAGING/Contents/Resources"
cp "$BIN_DIR/Panook" "$STAGING/Contents/MacOS/Panook"
cp "$ROOT/Resources/Info.plist" "$STAGING/Contents/Info.plist"

BUILD_NUMBER="$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 0)"
VERSION="$MARKETING_BASE.$BUILD_NUMBER"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$STAGING/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$STAGING/Contents/Info.plist"
echo "==> Version $VERSION ($BUILD_NUMBER)"
cp "$ROOT/Resources/AppIcon.icns" "$STAGING/Contents/Resources/AppIcon.icns"

echo "==> Compiling translations"
xcrun xcstringstool compile "$ROOT/Resources/Localizable.xcstrings" --output-directory "$STAGING/Contents/Resources" >/dev/null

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
codesign --force --options runtime --timestamp=none --sign "$IDENTITY" "$STAGING"

TEAM_SIGNED="$(codesign -dv "$STAGING" 2>&1 | awk -F= '/^TeamIdentifier=/ { print $2 }')"
if [ "$TEAM_SIGNED" != "$TEAM_ID" ]; then
    echo "error: signed with team '$TEAM_SIGNED', expected '$TEAM_ID'." >&2
    exit 1
fi

rm -rf "$APP"
mv "$STAGING" "$APP"
echo "==> Done: $APP (team $TEAM_SIGNED)"
