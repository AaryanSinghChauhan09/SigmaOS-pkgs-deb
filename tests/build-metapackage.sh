#!/usr/bin/env bash
# tests/build-metapackage.sh — verify metapackage .deb control fields,
# Depends passthrough, name validation, and fail-fast paths.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

command -v dpkg-deb >/dev/null || { echo "SKIP: dpkg-deb not installed"; exit 0; }

DEB="$("${ROOT}/scripts/build-metapackage.sh" \
    --package=sigmaos-base \
    --depends="sigmaos-changelog, sigmaos-doctor, sigmaos-welcome, apt-listchanges, unattended-upgrades, needrestart" \
    --description="SigmaOS base toolset metapackage" \
    --output="$TMP" | tail -1)"
[[ -f "$DEB" ]] || { echo "FAIL: deb not produced: $DEB" >&2; exit 1; }

check_field() {
    local got
    got="$(dpkg-deb -f "$DEB" "$1")"
    [[ "$got" == "$2" ]] || { echo "FAIL: $1='$got' expected '$2'" >&2; exit 1; }
}
check_field Package sigmaos-base
check_field Architecture all
check_field Section metapackages
check_field Depends "sigmaos-changelog, sigmaos-doctor, sigmaos-welcome, apt-listchanges, unattended-upgrades, needrestart"

# No payload files beyond doc/copyright.
listing="$(dpkg-deb -c "$DEB")"
if grep -q 'usr/bin/' <<<"$listing"; then
    echo "FAIL: metapackage ships binaries" >&2; exit 1
fi

# Invalid package name rejected.
if "${ROOT}/scripts/build-metapackage.sh" --package='Bad_Name' --depends=x --output="$TMP" 2>/dev/null; then
    echo "FAIL: invalid package name accepted" >&2; exit 1
fi

# Missing depends rejected.
if "${ROOT}/scripts/build-metapackage.sh" --package=sigmaos-x --output="$TMP" 2>/dev/null; then
    echo "FAIL: missing --depends accepted" >&2; exit 1
fi

# Empty dependency entry rejected.
if "${ROOT}/scripts/build-metapackage.sh" --package=sigmaos-x --depends="foo,,bar" --output="$TMP" 2>/dev/null; then
    echo "FAIL: empty dependency entry accepted" >&2; exit 1
fi

echo "PASS: build-metapackage.sh produced valid sigmaos-base metapackage"
