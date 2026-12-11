#!/bin/bash
# Build Baro.app with Swift Package Manager (no Xcode needed).
#
#   ./build.sh             build into build/Baro.app
#   ./build.sh --install   build, then replace /Applications/Baro.app and start it
#   ./build.sh --selftest  build, then print what this Mac reports and three readings
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Baro.app"

swift build -c release
BIN="$(swift build -c release --show-bin-path)/Baro"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Baro"
# Leave out the debug map: it lists the full path of the build folder on this Mac, which
# names the account it was built in (rule 4: nothing personal in the built app).
strip -S -x "$APP/Contents/MacOS/Baro"
cp Resources/Info.plist "$APP/Contents/Info.plist"
plutil -lint -s "$APP/Contents/Info.plist"
# The app icon, made from Design/app-icon/icon-A-dial.png (CLAUDE.md, rule 5, says how).
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# Signed with Baro's own certificate when this Mac has it (Scripts/make-signing-cert.sh,
# 2026-12-11). macOS keeps permissions such as Screen Recording (the overlay's FPS) against the
# signature: an ad-hoc one names only this exact build, so after every update the permission was
# gone. Without the certificate (another Mac, someone building Baro themselves) it is signed ad
# hoc and works the same otherwise. No timestamp: nothing is sent anywhere while building.
SIGN_ID="Baro Code Signing"
identities=$(security find-identity -p codesigning 2>/dev/null || true)
if [[ "$identities" == *"\"$SIGN_ID\""* ]]; then
  codesign --force --timestamp=none --sign "$SIGN_ID" "$APP" 2>/dev/null
else
  echo "No \"$SIGN_ID\" certificate in the Keychain, so signed ad hoc: macOS asks for Screen Recording again after each install (Scripts/make-signing-cert.sh makes it)" >&2
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"
echo "Built $APP ($(defaults read "$PWD/$APP/Contents/Info" CFBundleShortVersionString))"

case "${1:-}" in
  --install)
    if pgrep -x Baro >/dev/null; then
      pkill -x Baro || true
      sleep 1
    fi
    rm -rf /Applications/Baro.app
    ditto "$APP" /Applications/Baro.app
    # Finder keeps icons in a cache; a fresh date and re-registering make it look again.
    touch /Applications/Baro.app
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/Baro.app
    open /Applications/Baro.app
    echo "Installed and started /Applications/Baro.app"
    ;;
  --selftest)
    "$APP/Contents/MacOS/Baro" --selftest
    ;;
esac
