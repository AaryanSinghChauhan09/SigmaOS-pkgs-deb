#!/usr/bin/env bash
# tests/build-keyring-deb.sh — build the keyring .deb from an ephemeral
# public key and verify control fields, keyring payload, and the
# signed-by sources.list entry.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

command -v gpg >/dev/null || { echo "SKIP: gpg not installed"; exit 0; }
command -v dpkg-deb >/dev/null || { echo "SKIP: dpkg-deb not installed"; exit 0; }

# Ephemeral keypair in an isolated GNUPGHOME.
GNUPG="${TMP}/gnupg"
mkdir -p "$GNUPG"
chmod 700 "$GNUPG"
export GNUPGHOME="$GNUPG"

gpg --batch --pinentry-mode loopback --passphrase '' \
    --quick-generate-key 'keyring-test <kt@test>' ed25519 sign never 2>/dev/null
FPR="$(gpg --batch --with-colons -k 'keyring-test <kt@test>' \
    | awk -F: '/^fpr/{print $10; exit}')"
[[ -n "$FPR" ]] || { echo "FAIL: no fingerprint" >&2; exit 1; }

# Binary and armored exports must both pack correctly.
gpg --batch --export "$FPR" > "${TMP}/key.gpg"
gpg --batch --armor --export "$FPR" > "${TMP}/key.asc"

URL="https://deb.example.invalid/debian"
export SIGMAOS_DEB_REPO_URL="$URL"

DEB_GPG="$("${ROOT}/scripts/build-keyring-deb.sh" --output="${TMP}/g" "${TMP}/key.gpg")"
DEB_ASC="$("${ROOT}/scripts/build-keyring-deb.sh" --output="${TMP}/a" --version=9.9-1 "${TMP}/key.asc")"

for DEB in "$DEB_GPG" "$DEB_ASC"; do
    [[ -f "$DEB" ]] || { echo "FAIL: deb not produced: $DEB" >&2; exit 1; }
done

check_field() {
    local got
    got="$(dpkg-deb -f "$DEB_GPG" "$1")"
    [[ "$got" == "$2" ]] || { echo "FAIL: $1='$got' expected '$2'" >&2; exit 1; }
}
check_field Package sigmaos-archive-keyring
check_field Architecture "$(dpkg --print-architecture 2>/dev/null || uname -m)"

# Payload checks on the .gpg-sourced package.
mkdir -p "${TMP}/x"
dpkg-deb -x "$DEB_GPG" "${TMP}/x"
[[ -f "${TMP}/x/usr/share/keyrings/sigmaos-archive-keyring.gpg" ]] \
    || { echo "FAIL: keyring missing" >&2; exit 1; }
grep -q "signed-by=/usr/share/keyrings/sigmaos-archive-keyring.gpg" \
    "${TMP}/x/etc/apt/sources.list.d/sigmaos-debian.list" \
    || { echo "FAIL: sources.list missing signed-by" >&2; exit 1; }
grep -q "trixie-sigmaos main" \
    "${TMP}/x/etc/apt/sources.list.d/sigmaos-debian.list" \
    || { echo "FAIL: sources.list missing suite" >&2; exit 1; }
grep -q "trixie-sigmaos-security main" \
    "${TMP}/x/etc/apt/sources.list.d/sigmaos-debian.list" \
    || { echo "FAIL: sources.list missing security suite" >&2; exit 1; }
grep -q "$URL" "${TMP}/x/etc/apt/sources.list.d/sigmaos-debian.list" \
    || { echo "FAIL: sources.list missing repo URL" >&2; exit 1; }

# Armored input must dearmor to the same keyring.
mkdir -p "${TMP}/y"
dpkg-deb -x "$DEB_ASC" "${TMP}/y"
cmp "${TMP}/x/usr/share/keyrings/sigmaos-archive-keyring.gpg" \
     "${TMP}/y/usr/share/keyrings/sigmaos-archive-keyring.gpg" \
    || { echo "FAIL: armored/binary keyrings differ" >&2; exit 1; }
dpkg-deb -f "$DEB_ASC" Version | grep -qx '9.9-1' \
    || { echo "FAIL: --version not applied" >&2; exit 1; }

# Missing env must fail fast.
if env -u SIGMAOS_DEB_REPO_URL "${ROOT}/scripts/build-keyring-deb.sh" "${TMP}/key.gpg" 2>/dev/null; then
    echo "FAIL: missing SIGMAOS_DEB_REPO_URL accepted" >&2; exit 1
fi

echo "PASS: build-keyring-deb.sh produced valid sigmaos-archive-keyring .deb"
