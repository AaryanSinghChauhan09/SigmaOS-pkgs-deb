#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# reproducibility-report.sh — prove overlay metapackage builds are
# deterministic and that every published .deb carries a matching .buildinfo
# record.
#
# Builds the whole suite twice with the pinned default epoch, asserts both
# runs produce byte-identical .debs per package, checks each .buildinfo
# records the checksum of its .deb, and diffs the two payload listings
# (a diffoscope-style textual comparison without diffoscope itself).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

for tool in dpkg-deb sha256sum; do
    command -v "$tool" >/dev/null || { echo "SKIP: $tool not installed"; exit 0; }
done

"${ROOT}/scripts/build-suite-debs.sh" --output "${WORK}/one" >/dev/null
"${ROOT}/scripts/build-suite-debs.sh" --output "${WORK}/two" >/dev/null

shopt -s nullglob
debs=("${WORK}"/one/*.deb)
if [[ ${#debs[@]} -eq 0 ]]; then
    echo "FAIL: no suite .debs produced" >&2
    exit 1
fi

for deb in "${debs[@]}"; do
    name="$(basename "$deb")"
    twin="${WORK}/two/${name}"
    [[ -f "$twin" ]] || { echo "FAIL: second run missing $name" >&2; exit 1; }
    one="$(sha256sum "$deb" | awk '{print $1}')"
    two="$(sha256sum "$twin" | awk '{print $1}')"
    [[ "$one" == "$two" ]] || { echo "FAIL: $name differs across builds ($one vs $two)" >&2; exit 1; }

    info="${deb%.deb}.buildinfo"
    [[ -f "$info" ]] || { echo "FAIL: missing .buildinfo for $name" >&2; exit 1; }
    grep -q "^ ${one} " "$info" \
        || { echo "FAIL: .buildinfo checksum mismatch for $name" >&2; exit 1; }
    grep -q '^ SOURCE_DATE_EPOCH=[0-9]\+$' "$info" \
        || { echo "FAIL: .buildinfo missing pinned SOURCE_DATE_EPOCH for $name" >&2; exit 1; }

    listing_one="${WORK}/one.list"
    listing_two="${WORK}/two.list"
    dpkg-deb --contents "$deb" | awk '{$1=""; $2=""; print}' > "$listing_one"
    dpkg-deb --contents "$twin" | awk '{$1=""; $2=""; print}' > "$listing_two"
    diff -u "$listing_one" "$listing_two" >/dev/null \
        || { echo "FAIL: payload listing differs across builds for $name" >&2; exit 1; }

    echo "reproducible: ${name} sha256 ${one} (+ .buildinfo)"
done

# Same-key double build of sigmaos-archive-keyring: identical payload and
# .buildinfo checksum when the epoch is pinned and the key is unchanged.
if command -v gpg >/dev/null; then
    KEYHOME="${WORK}/gnupg"
    mkdir -p "$KEYHOME"
    chmod 700 "$KEYHOME"
    GNUPGHOME="$KEYHOME" gpg --batch --pinentry-mode loopback --passphrase '' \
        --quick-generate-key 'repro-test <rt@test>' ed25519 sign never >/dev/null 2>&1
    FPR="$(GNUPGHOME="$KEYHOME" gpg --batch --with-colons -k 'repro-test <rt@test>' \
        | awk -F: '/^fpr/{print $10; exit}')"
    if [[ -n "$FPR" ]]; then
        GNUPGHOME="$KEYHOME" gpg --batch --export "$FPR" > "${WORK}/key.gpg"
        export SIGMAOS_DEB_REPO_URL="https://deb.example.invalid/debian"
        KEY_ONE="$("${ROOT}/scripts/build-keyring-deb.sh" --output="${WORK}/k1" "${WORK}/key.gpg" | tail -1)"
        KEY_TWO="$("${ROOT}/scripts/build-keyring-deb.sh" --output="${WORK}/k2" "${WORK}/key.gpg" | tail -1)"
        KONE="$(sha256sum "$KEY_ONE" | awk '{print $1}')"
        KTWO="$(sha256sum "$KEY_TWO" | awk '{print $1}')"
        [[ "$KONE" == "$KTWO" ]] || { echo "FAIL: keyring builds differ ($KONE vs $KTWO)" >&2; exit 1; }
        KINFO="${KEY_TWO%.deb}.buildinfo"
        [[ -f "$KINFO" ]] || { echo "FAIL: missing keyring .buildinfo" >&2; exit 1; }
        grep -q "^ ${KTWO} " "$KINFO" \
            || { echo "FAIL: keyring .buildinfo checksum mismatch" >&2; exit 1; }
        echo "reproducible: $(basename "$KEY_TWO") sha256 ${KTWO} (+ .buildinfo)"
    fi
fi

echo "reproducibility-report: all suite metapackages reproduce byte-identically"
