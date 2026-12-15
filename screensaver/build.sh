#!/bin/bash
# Builds imahora.saver for Apple silicon and Intel with the Command Line Tools alone (no Xcode), signs it
# and zips it for a release (the version is in the release tag, not in the file name). Prints the SHA-256 the cask needs.
#
#   ./build.sh [output folder]      default: ./build. Ad hoc signature: macOS asks to allow it once.
#
# Release build, installed with a double click: a Developer ID signature, notarized by Apple and stapled.
#   IMH_SIGN="Developer ID Application" ./build.sh [output folder]
#   needs that certificate in the keychain and a notarytool keychain profile (IMH_NOTARY_PROFILE, default em-notary)
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
out="${1:-$here/build}"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$here/Info.plist")"
saver="$out/imahora.saver"
zip="imahora-screensaver.zip"   # same name in every release: the site can link releases/latest/download/imahora-screensaver.zip
sign="${IMH_SIGN:--}"
profile="${IMH_NOTARY_PROFILE:-em-notary}"

mkdir -p "$out"
# Built in the system temporary folder: synced folders (iCloud) add extended attributes that codesign refuses.
work="$(mktemp -d)"
bundle="$work/imahora.saver"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"

clang -bundle -fobjc-arc -fmodules -O2 -Wall -Werror \
  -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 \
  -framework Cocoa -framework ScreenSaver -framework WebKit \
  -o "$bundle/Contents/MacOS/imahora" "$here"/*.m

cp "$here/Info.plist" "$bundle/Contents/Info.plist"
cp "$here/thumbnail.png" "$here/thumbnail@2x.png" "$here/preview.jpg" "$bundle/Contents/Resources/"
cp "$here/../LICENSE" "$here/../NOTICE" "$bundle/Contents/Resources/"
xattr -cr "$bundle"

if [ "$sign" = "-" ]; then
  codesign --force --sign - --timestamp=none "$bundle"
  codesign --verify --strict --verbose=2 "$bundle"
else
  # Notarization wants the hardened runtime and a secure timestamp.
  codesign --force --options runtime --timestamp --sign "$sign" "$bundle"
  codesign --verify --strict --verbose=2 "$bundle"
  (cd "$work" && ditto -c -k --norsrc --noextattr --noqtn --keepParent imahora.saver notarize.zip)
  xcrun notarytool submit "$work/notarize.zip" --keychain-profile "$profile" --wait --output-format plist > "$work/notary.plist" || true
  status="$(/usr/libexec/PlistBuddy -c 'Print status' "$work/notary.plist")"
  if [ "$status" != "Accepted" ]; then
    id="$(/usr/libexec/PlistBuddy -c 'Print id' "$work/notary.plist")"
    xcrun notarytool log "$id" --keychain-profile "$profile" >&2 || true
    echo "notarization: $status" >&2
    exit 1
  fi
  # The ticket goes inside the bundle, so Gatekeeper accepts it even offline.
  xcrun stapler staple "$bundle"
  xcrun stapler validate "$bundle"
  # What Gatekeeper will say on a downloaded copy ("accepted, source=Notarized Developer ID").
  spctl --assess --type open --context context:primary-signature --verbose=2 "$bundle" \
    || echo "warning: spctl did not accept the bundle; try it on a downloaded copy before publishing" >&2
fi
(cd "$work" && ditto -c -k --norsrc --noextattr --noqtn --keepParent imahora.saver "$zip")

# Replace the previous build only now that the new one is complete.
if [ -d "$saver" ]; then mv "$saver" "$work/previous.saver"; fi
ditto "$bundle" "$saver"
cp "$work/$zip" "$out/$zip"
rm -rf "$work"

echo "built: $saver, version $version, signed: $( [ "$sign" = "-" ] && echo "ad hoc" || echo "Developer ID, notarized" )"
lipo -archs "$saver/Contents/MacOS/imahora"
shasum -a 256 "$out/$zip"
