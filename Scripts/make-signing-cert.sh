#!/bin/bash
# Makes Baro's code-signing certificate, "Baro Code Signing", in this Mac's login keychain
# (2026-12-11). Run once per Mac that builds releases:  Scripts/make-signing-cert.sh
#
# Why: macOS keeps a permission such as Screen Recording (the game overlay's FPS) against the
# app's signature. An ad-hoc signature names one exact build, so after every update macOS saw a
# new app and the permission was gone. Signed with this certificate, every version is the same
# app to macOS, and build.sh, release.sh and Scripts/test-update.sh use it when it is there.
#
# Made here: no Apple account, no name but Baro's. It isn't marked as trusted, so it needs no
# password: codesign signs with it anyway, and macOS's permissions only check that the
# certificate matches. Friends' Macs treat Baro as before (Open Anyway once, on first launch).
#
# The key stays in the Keychain, and only codesign may use it without asking. Releases must be
# signed with this same certificate (release.sh checks its fingerprint): to build releases on
# another Mac, export it from Keychain Access (login › My Certificates › Baro Code Signing ›
# File › Export Items) and import it there, rather than making a new one. If it were lost, a new
# one works too: anyone using FPS allows Screen Recording once more.
#
# Uses /usr/bin/openssl (Apple's LibreSSL) on purpose: Homebrew's OpenSSL 3, first in PATH on
# this Mac, writes .p12 files that `security import` rejects (found in MacCleaner, July 2026).
set -euo pipefail

NAME="Baro Code Signing"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
OPENSSL=/usr/bin/openssl

fingerprint() {
  security find-identity -p codesigning "$KEYCHAIN" 2>/dev/null | awk -v name="\"$NAME\"" 'index($0, name) { print $2; exit }'
}

if [[ -n "$(fingerprint)" ]]; then
  echo "\"$NAME\" is in the Keychain already ($(fingerprint)): nothing to do."
  exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/cert.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions    = v3
prompt             = no
[dn]
CN = $NAME
[v3]
keyUsage             = critical,digitalSignature
extendedKeyUsage     = critical,codeSigning
basicConstraints     = critical,CA:false
subjectKeyIdentifier = hash
EOF

# 20 years, so it never runs out while Baro is in use.
"$OPENSSL" req -x509 -newkey rsa:2048 -sha256 -days 7300 -nodes \
  -keyout "$TMP/key.pem" -out "$TMP/cert.pem" -config "$TMP/cert.cnf" 2>/dev/null
# The .p12 only carries the key into the Keychain; its password lives for these few lines.
PASS=$("$OPENSSL" rand -hex 16)
"$OPENSSL" pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -name "$NAME" \
  -out "$TMP/cert.p12" -passout "pass:$PASS"
rm -f "$TMP/key.pem"
security import "$TMP/cert.p12" -k "$KEYCHAIN" -f pkcs12 -P "$PASS" -T /usr/bin/codesign >/dev/null

if [[ -z "$(fingerprint)" ]]; then
  echo "The certificate didn't arrive in the Keychain." >&2
  exit 1
fi
echo "Made \"$NAME\", valid 20 years. Fingerprint (SHA-1): $(fingerprint)"
