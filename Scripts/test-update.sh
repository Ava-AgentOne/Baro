#!/bin/bash
# Tests Baro's updater on this Mac, without the internet (Phase 5). It makes throwaway copies of
# build/Baro.app under another bundle id (so the real Baro, its settings and its login item are
# untouched) and a throwaway release key. One copy updates itself from a local feed, and bad
# updates must be refused. While it runs, a second Baro icon shows for a few seconds at a time.
#
#   ./build.sh && Scripts/test-update.sh
set -uo pipefail
cd "$(dirname "$0")/.."

TEST_ID="com.avaagentone.baro.updatetest"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/baro-update-test.XXXXXX")
APP="$WORK/app/Baro.app"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
passed=0
failed=0
# Releases are signed with Baro's certificate when this Mac has it (Scripts/make-signing-cert.sh).
SIGN_ID=""
[[ "$(security find-identity -p codesigning 2>/dev/null)" == *'"Baro Code Signing"'* ]] && SIGN_ID="Baro Code Signing"

ok() { echo "  ok: $*"; passed=$((passed + 1)); }
bad() { echo "  FAILED: $*"; failed=$((failed + 1)); }

cleanup() {
  pkill -f "$WORK/" 2>/dev/null
  sleep 1
  "$LSREGISTER" -u "$APP" 2>/dev/null
  rm -rf "$WORK" "$HOME/Library/Caches/$TEST_ID"
  defaults delete "$TEST_ID" >/dev/null 2>&1
  rm -f "$HOME/Library/Preferences/$TEST_ID.plist"
}
trap cleanup EXIT
defaults delete "$TEST_ID" >/dev/null 2>&1

tool() { swift Scripts/release-tool.swift "$@"; }

# A copy of build/Baro.app: destination, version, public key ("" for none), and "release" to sign
# it the way releases are signed (with Baro's certificate, when this Mac has it). The installed
# copies stay ad hoc, like every copy made before 1.0.0, so a good update also shows that such a
# copy accepts an update signed with the certificate.
make_copy() {
  local dest="$1" version="$2" key="$3" how="${4:-}" plist="$1/Contents/Info.plist"
  rm -rf "$dest"
  mkdir -p "$(dirname "$dest")"
  ditto build/Baro.app "$dest"
  plutil -replace CFBundleIdentifier -string "$TEST_ID" "$plist"
  plutil -replace CFBundleShortVersionString -string "$version" "$plist"
  plutil -remove BaroUpdatePublicKey "$plist" 2>/dev/null
  if [[ -n "$key" ]]; then plutil -insert BaroUpdatePublicKey -string "$key" "$plist"; fi
  if [[ "$how" == release && -n "$SIGN_ID" ]]; then
    codesign --force --timestamp=none --sign "$SIGN_ID" "$dest" 2>/dev/null
  else
    codesign --force --sign - "$dest" 2>/dev/null
  fi
}

# A release in a folder: folder, version the feed claims, key file, its public key, and
# optionally another download address. The app inside is 0.8.1 and carries $PUB, unless
# INNER_VERSION or INNER_KEY say otherwise.
make_feed() {
  local folder="$1" version="$2" keyfile="$3" pub="$4" url="${5:-}"
  local inner_version="${INNER_VERSION:-0.8.1}" inner_key="${INNER_KEY-$PUB}"
  local zip="Baro-$inner_version.zip"
  mkdir -p "$folder"
  make_copy "$WORK/new/Baro.app" "$inner_version" "$inner_key" release
  ditto -c -k --sequesterRsrc --keepParent "$WORK/new/Baro.app" "$folder/$zip"
  printf -- "- A test line.\n" > "$WORK/notes.txt"
  tool feed --version "$version" --zip "$folder/$zip" --url "${url:-file://$folder/$zip}" \
    --notes "$WORK/notes.txt" --minimum-macos 14.0 --out "$folder/latest.json" \
    --key-file "$keyfile" --public-key "$pub" >/dev/null
}

# Starts the copy on a feed; returns once it has quit (to update) or said why it didn't.
run_copy() {
  "$APP/Contents/MacOS/Baro" --test-update-feed "file://$1/latest.json" --test-install-now >"$WORK/run.log" 2>&1 &
  local pid=$!
  for _ in $(seq 1 100); do
    kill -0 "$pid" 2>/dev/null || break
    grep -q "^update: .*failed" "$WORK/run.log" && break
    sleep 0.1
  done
  kill "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
}

version_of() { plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist" 2>/dev/null; }
key_of() { plutil -extract BaroUpdatePublicKey raw "$APP/Contents/Info.plist" 2>/dev/null; }

# Waits until the copy is the given version and has opened again.
reopened_as() {
  for _ in $(seq 1 150); do
    [[ "$(version_of)" == "$1" ]] && pgrep -f "$APP/Contents/MacOS/Baro" >/dev/null && return 0
    sleep 0.1
  done
  return 1
}

# Starts a 0.8.0 copy (with the right key unless a 4th argument says otherwise) on a feed that
# must be refused with the given words.
refused() {
  local name="$1" folder="$2" words="$3" key="${4-$PUB}"
  make_copy "$APP" 0.8.0 "$key"
  run_copy "$folder"
  if [[ "$(version_of)" == 0.8.0 ]] && grep -q "$words" "$WORK/run.log"; then
    ok "$name"
  else
    bad "$name: $(tr '\n' ' ' <"$WORK/run.log")"
  fi
}

[[ -d build/Baro.app ]] || { echo "Run ./build.sh first"; exit 1; }
KEY="$WORK/test.key"
OTHER="$WORK/other.key"
PUB=$(tool create-key --key-file "$KEY")
OTHER_PUB=$(tool create-key --key-file "$OTHER")

echo "1. A good update installs itself and opens again"
make_copy "$APP" 0.8.0 "$PUB"
make_feed "$WORK/good" 0.8.1 "$KEY" "$PUB"
started=$(date +%s)
run_copy "$WORK/good"
for _ in $(seq 1 150); do
  [[ "$(version_of)" == 0.8.1 ]] && pgrep -f "$APP/Contents/MacOS/Baro" >/dev/null && break
  sleep 0.1
done
[[ "$(version_of)" == 0.8.1 ]] && ok "the copy is now 0.8.1 ($(($(date +%s) - started)) s)" || bad "the copy is $(version_of)"
pgrep -f "$APP/Contents/MacOS/Baro" >/dev/null && ok "it opened again" || bad "it didn't open again"
[[ ! -e "$APP.previous" ]] && ok "no old copy left behind" || bad "$APP.previous is still there"
codesign --verify --strict "$APP" 2>/dev/null && ok "its signature is intact" || bad "its signature is broken"
if [[ -n "$SIGN_ID" ]]; then
  signer=$(codesign -dvv "$APP" 2>&1 | sed -n 's/^Authority=//p')
  [[ "$signer" == "$SIGN_ID" ]] && ok "it is signed with Baro's certificate now (the copy before was ad hoc)" \
    || bad "it is signed by ${signer:-no certificate}, not Baro's certificate"
fi
[[ -z "$(xattr -p com.apple.quarantine "$APP" 2>/dev/null)" ]] && ok "no quarantine mark" || bad "it has a quarantine mark"
grep -q "installing 0.8.1" "$WORK/run.log" && ok "it said what it was doing" || bad "$(tr '\n' ' ' <"$WORK/run.log")"
sleep 1
pkill -f "$APP/Contents/MacOS/Baro"

echo "2. Bad updates are refused, and the copy stays 0.8.0"
make_feed "$WORK/badsum" 0.8.1 "$KEY" "$PUB"
printf x >>"$WORK/badsum/Baro-0.8.1.zip"
refused "a damaged download" "$WORK/badsum" "didn't match its check code"
make_feed "$WORK/otherkey" 0.8.1 "$OTHER" "$OTHER_PUB"
refused "an update signed with another key" "$WORK/otherkey" "isn't signed with Baro's release key"
make_feed "$WORK/elsewhere" 0.8.1 "$KEY" "$PUB" "file:///private/tmp/elsewhere/Baro-0.8.1.zip"
refused "a download from anywhere else" "$WORK/elsewhere" "isn't on Baro's own release page"
make_feed "$WORK/wrongversion" 0.8.2 "$KEY" "$PUB"
refused "a zip that holds another version" "$WORK/wrongversion" "didn't hold Baro 0.8.2"
refused "a copy built without the release key" "$WORK/good" "built without its release key" ""

echo "3. Only newer versions are offered"
make_copy "$APP" 0.8.0 "$PUB"
"$APP/Contents/MacOS/Baro" --check-update --test-update-feed "file://$WORK/good/latest.json" | grep -q "Newer version 0.8.1" \
  && ok "0.8.0 is offered 0.8.1" || bad "0.8.0 wasn't offered 0.8.1"
"$APP/Contents/MacOS/Baro" --check-update --test-update-feed "file://$WORK/good/latest.json" --test-pretend-version 0.8.1 \
  | grep -q "No newer version" && ok "0.8.1 is offered nothing" || bad "0.8.1 was offered something"
"$APP/Contents/MacOS/Baro" --check-update --test-update-feed "file://$WORK/good/latest.json" --test-pretend-version 0.10.0 \
  | grep -q "No newer version" && ok "0.10.0 counts as newer than 0.8.1" || bad "0.10.0 was offered 0.8.1"

echo "4. The window opens by itself, once, and the app in front keeps the keyboard"
cat >"$WORK/windows.swift" <<'EOF'
import AppKit
// Prints how many ordinary windows a process shows, and whether it is the app in front.
let pid = pid_t(CommandLine.arguments[1])!
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
let windows = list.filter { ($0[kCGWindowOwnerPID as String] as? pid_t) == pid && ($0[kCGWindowLayer as String] as? Int) == 0 }
print("windows \(windows.count), in front \(NSWorkspace.shared.frontmostApplication?.processIdentifier == pid ? "yes" : "no")")
EOF
make_copy "$APP" 0.8.0 "$PUB"
for expected in "windows 1, in front no" "windows 0, in front no"; do
  "$APP/Contents/MacOS/Baro" --test-update-feed "file://$WORK/good/latest.json" >"$WORK/run.log" 2>&1 &
  pid=$!
  sleep 4
  state=$(swift "$WORK/windows.swift" "$pid")
  kill "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  if [[ "$expected" == "windows 1"* ]]; then name="the window opened by itself, without taking the keyboard"
  else name="it doesn't open again for the same version"; fi
  [[ "$state" == "$expected" ]] && ok "$name" || bad "$name: $state"
done

echo "5. A new release key: a copy moves to it, then takes only the new key"
NEW="$WORK/new.key"
NEW_PUB=$(tool create-key --key-file "$NEW")
make_copy "$APP" 0.8.0 "$PUB"
# 0.8.1 carries the new key and is signed with the old one, which the copy trusts.
INNER_KEY="$NEW_PUB" make_feed "$WORK/rotate" 0.8.1 "$KEY" "$PUB"
run_copy "$WORK/rotate"
if reopened_as 0.8.1 && [[ "$(key_of)" == "$NEW_PUB" ]]; then
  ok "an update signed with the old key moved the copy to the new key"
else
  bad "the copy is $(version_of), key $(key_of): $(tr '\n' ' ' <"$WORK/run.log")"
fi
sleep 1
pkill -f "$APP/Contents/MacOS/Baro"
sleep 1
INNER_VERSION=0.8.2 INNER_KEY="$NEW_PUB" make_feed "$WORK/old-after" 0.8.2 "$KEY" "$PUB"
run_copy "$WORK/old-after"
if [[ "$(version_of)" == 0.8.1 ]] && grep -q "isn't signed with Baro's release key" "$WORK/run.log"; then
  ok "after the move, an update signed with the old key is refused"
else
  bad "old key after the move: the copy is $(version_of): $(tr '\n' ' ' <"$WORK/run.log")"
fi
INNER_VERSION=0.8.2 INNER_KEY="$NEW_PUB" make_feed "$WORK/new-after" 0.8.2 "$NEW" "$NEW_PUB"
run_copy "$WORK/new-after"
if reopened_as 0.8.2; then
  ok "an update signed with the new key installs"
else
  bad "new key after the move: the copy is $(version_of): $(tr '\n' ' ' <"$WORK/run.log")"
fi
sleep 1
pkill -f "$APP/Contents/MacOS/Baro"

echo
echo "$passed passed, $failed failed"
[[ $failed -eq 0 ]]
