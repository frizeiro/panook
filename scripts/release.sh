#!/usr/bin/env bash
#
# Builds a notarized Panook release, ready to publish. Publishes nothing.
#
# Usage: scripts/release.sh
#
# Needs, once per Mac:
#   - the "Developer ID Application" identity of the team in the keychain
#     (Xcode › Settings › Accounts › Manage Certificates › +);
#   - notarytool credentials saved in the keychain under $NOTARY_PROFILE:
#       xcrun notarytool store-credentials panook-notary --apple-id <email> --team-id SWAKFB6A2G
#
# Produces, in build/:
#   - Panook-<version>.zip: the signed, notarized and stapled app, for the GitHub Release;
#   - panook.rb: the Homebrew cask for that zip, for the frizeiro/homebrew-tap repository.

set -euo pipefail

NOTARY_PROFILE="${NOTARY_PROFILE:-panook-notary}"
REPOSITORY="frizeiro/panook"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Panook.app"

cd "$ROOT"

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "error: commit or stash your changes first; the version comes from the commit count." >&2
    exit 1
fi

SIGNING=distribution "$ROOT/scripts/build-app.sh" release

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
ZIP="$ROOT/build/Panook-$VERSION.zip"

echo "==> Notarizing $VERSION (this takes a few minutes)"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait

echo "==> Stapling"
xcrun stapler staple "$APP"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "==> Checking Gatekeeper"
spctl --assess --type execute --verbose=2 "$APP"

SHA256="$(shasum -a 256 "$ZIP" | awk '{ print $1 }')"
cat > "$ROOT/build/panook.rb" <<EOF
cask "panook" do
  version "$VERSION"
  sha256 "$SHA256"

  url "https://github.com/$REPOSITORY/releases/download/v#{version}/Panook-#{version}.zip"
  name "Panook"
  desc "Window switcher for every window on every Space"
  homepage "https://github.com/$REPOSITORY"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sonoma"

  app "Panook.app"

  zap trash: [
    "~/Library/Application Support/Panook",
    "~/Library/Preferences/io.github.frizeiro.panook.plist",
  ]
end
EOF

echo "==> Done"
echo "    $ZIP"
echo "    sha256 $SHA256"
echo "    $ROOT/build/panook.rb"
echo
echo "To publish (after review):"
echo "    git tag v$VERSION && git push origin v$VERSION"
echo "    gh release create v$VERSION \"$ZIP\" --repo $REPOSITORY --title \"Panook $VERSION\" --generate-notes"
echo "    copy build/panook.rb to Casks/panook.rb in frizeiro/homebrew-tap and push"
