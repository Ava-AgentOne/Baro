#!/bin/bash
# Publishes a version of Baro on its GitHub page (Phase 5), the way PenPilot's releases work:
# a test release first, tried on this Mac, then promoted so every copy of Baro offers it.
#
#   ./release.sh test 0.8.0      build, pack and sign 0.8.0, then publish it as a TEST release:
#                                no copy of Baro is offered it. Prints how to try it here.
#   ./release.sh promote 0.8.0   make that same release the newest: every Baro offers it
#   ./release.sh notes 0.8.0     rewrite the release page from CHANGELOG.md
#
# Before "test": Resources/Info.plist has the version and BaroUpdatePublicKey, CHANGELOG.md has
# a "## 0.8.0" section whose "- " lines are what's new, everything is committed and pushed, and
# the release key is in this Mac's Keychain (swift Scripts/release-tool.swift create-key, once),
# and so is Baro's signing certificate (Scripts/make-signing-cert.sh, once; see SIGNING_CERT).
#
# A new release key (swift Scripts/release-tool.swift rotate-key, its public half put into
# Info.plist): "test" sees that the newest release trusts the previous key and signs this one
# version with it. Copies install it as usual and take only the new key from then on.
set -euo pipefail
cd "$(dirname "$0")"

REPO="Ava-AgentOne/Baro"
COMMAND="${1:-}"
VERSION="${2:-}"
if [[ -z "$COMMAND" || -z "$VERSION" ]]; then
  awk 'NR == 1 { next } /^#/ { print; next } { exit }' "$0"
  exit 1
fi
TAG="v$VERSION"
OUT="release/$VERSION"
ZIP="Baro-$VERSION.zip"
DMG="Baro-$VERSION.dmg"
# Every release is signed with Baro's certificate (since 1.0.0, 2026-12-11), so macOS treats each
# version as the same app and keeps its permissions (Screen Recording, for the overlay's FPS). A
# release signed with another certificate, or ad hoc, would make every copy ask again.
SIGNING_CERT="ed5d43901c3de25630e57a439a2d1b3927d5d976"

fail() {
  echo "release.sh: $*" >&2
  exit 1
}

# What's new: the "- " lines under "## <version>" in CHANGELOG.md.
notes() {
  awk -v heading="## $VERSION" '
    index($0, "## ") == 1 { on = ($0 == heading || index($0, heading " ") == 1); next }
    on && /^- /' CHANGELOG.md
}

# The release page; "test" puts a line on top saying nobody is offered it yet.
page() {
  if [[ "$1" == test ]]; then
    printf '**Test release:** no copy of Baro is offered this version yet.\n\n'
  fi
  printf "What's new in Baro %s:\n\n" "$VERSION"
  notes
  cat <<EOF

## Get it

- **New to Baro:** download \`$DMG\` below, open it and drag Baro into Applications. The first
  time you open Baro, macOS says it can't check it: click Done, then open System Settings ›
  Privacy & Security, scroll down and click **Open Anyway** (once). Baro needs a Mac with Apple
  Silicon and macOS 14 or newer.
- **Already have Baro 0.8.0 or later:** it offers this version by itself (or use Settings ›
  Software update › Check Now).

\`$ZIP\` and \`latest.json\` are what Baro's own updater reads. Every update is checked against a
signature that only Baro's release key can make.
EOF
}

case "$COMMAND" in
  test)
    have=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
    [[ "$have" == "$VERSION" ]] || fail "Resources/Info.plist says $have, not $VERSION"
    key=$(/usr/libexec/PlistBuddy -c "Print :BaroUpdatePublicKey" Resources/Info.plist 2>/dev/null) \
      || fail "Resources/Info.plist has no BaroUpdatePublicKey (swift Scripts/release-tool.swift create-key)"
    [[ "$key" == "$(swift Scripts/release-tool.swift public-key)" ]] \
      || fail "Resources/Info.plist's BaroUpdatePublicKey isn't the release key in this Mac's Keychain"
    [[ -n "$(notes)" ]] || fail "CHANGELOG.md has no \"## $VERSION\" section with \"- \" lines"
    [[ -z "$(git status --porcelain)" ]] || fail "commit everything first"
    git fetch -q --tags origin
    [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || fail "push main first"
    if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then fail "$TAG is on GitHub already"; fi

    # The key the copies out there trust: the one inside the newest release. After rotate-key
    # it is the previous key, and this version is signed with that one.
    sign=()
    newest=$(gh release list --repo "$REPO" --exclude-drafts --exclude-pre-releases --json tagName,isLatest \
      --jq '.[] | select(.isLatest) | .tagName')
    if [[ -n "$newest" ]]; then
      trusted=$(git show "$newest:Resources/Info.plist" | plutil -extract BaroUpdatePublicKey raw -) \
        || fail "can't read which release key $newest carries"
      if [[ "$trusted" != "$key" ]]; then
        [[ "$(swift Scripts/release-tool.swift public-key --previous 2>/dev/null)" == "$trusted" ]] \
          || fail "$newest trusts another release key, and it isn't this Mac's previous key"
        echo "A new release key: $VERSION is signed with the previous one, which $newest trusts."
        sign=(--previous-key --public-key "$trusted")
      fi
    fi

    ./build.sh >/dev/null
    built=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" build/Baro.app/Contents/Info.plist)
    [[ "$built" == "$VERSION" ]] || fail "the build says $built"
    [[ "$(/usr/libexec/PlistBuddy -c "Print :BaroUpdatePublicKey" build/Baro.app/Contents/Info.plist)" == "$key" ]] \
      || fail "the build doesn't carry the release key"
    requirement=$(codesign -d -r- build/Baro.app 2>&1)
    [[ "$requirement" == *"certificate leaf = H\"$SIGNING_CERT\""* ]] \
      || fail "the build isn't signed with Baro's certificate ($SIGNING_CERT): bring it from the Mac that made it (Scripts/make-signing-cert.sh says how)"

    rm -rf "$OUT"
    mkdir -p "$OUT"
    # The zip the updater downloads, and a disk image for a first install: Baro next to a
    # shortcut to Applications, to drag it onto.
    ditto -c -k --sequesterRsrc --keepParent build/Baro.app "$OUT/$ZIP"
    stage=$(mktemp -d)
    ditto build/Baro.app "$stage/Baro.app"
    ln -s /Applications "$stage/Applications"
    hdiutil create -quiet -volname "Baro $VERSION" -srcfolder "$stage" -fs HFS+ -format UDZO -ov "$OUT/$DMG"
    rm -rf "$stage"

    notes > "$OUT/notes.txt"
    swift Scripts/release-tool.swift feed --version "$VERSION" --zip "$OUT/$ZIP" \
      --url "https://github.com/$REPO/releases/download/$TAG/$ZIP" --notes "$OUT/notes.txt" \
      --minimum-macos "$(/usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" Resources/Info.plist)" \
      --out "$OUT/latest.json" ${sign[@]+"${sign[@]}"}
    page test > "$OUT/page.md"

    gh release create "$TAG" --repo "$REPO" --target "$(git rev-parse HEAD)" --title "Baro $VERSION" \
      --notes-file "$OUT/page.md" --prerelease --latest=false "$OUT/$DMG" "$OUT/$ZIP" "$OUT/latest.json"
    git fetch -q --tags origin
    echo
    echo "Published $TAG as a test release: https://github.com/$REPO/releases/tag/$TAG"
    echo "To try it, the installed Baro offers it as if it were older:"
    echo "  pkill -x Baro; open /Applications/Baro.app --args --test-update-feed https://github.com/$REPO/releases/download/$TAG/latest.json --test-pretend-version 0.0.1"
    echo "Then: ./release.sh promote $VERSION"
    ;;

  promote)
    mkdir -p "$OUT"
    page final > "$OUT/page.md"
    gh release edit "$TAG" --repo "$REPO" --prerelease=false --latest --notes-file "$OUT/page.md"
    echo "Promoted $TAG. What every Baro now reads:"
    build/Baro.app/Contents/MacOS/Baro --check-update --test-pretend-version 0.0.1
    if swift Scripts/release-tool.swift public-key --previous >/dev/null 2>&1; then
      echo
      echo "This Mac's Keychain still holds the previous release key. Once the copies out there"
      echo "have moved to $VERSION: swift Scripts/release-tool.swift forget-previous-key"
    fi
    ;;

  notes)
    mkdir -p "$OUT"
    if [[ "$(gh release view "$TAG" --repo "$REPO" --json isPrerelease --jq .isPrerelease)" == true ]]; then
      page test > "$OUT/page.md"
    else
      page final > "$OUT/page.md"
    fi
    gh release edit "$TAG" --repo "$REPO" --notes-file "$OUT/page.md"
    echo "Rewrote the page of $TAG"
    ;;

  *)
    fail "commands: test, promote, notes (see the top of this file)"
    ;;
esac
