#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# verify-deb-repro.sh — verify bit-for-bit reproducible .deb builds under
# pinned SOURCE_DATE_EPOCH for suite metapackages (and keyring deb).
#
# Usage: verify-deb-repro.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1767225600}"
export TZ=UTC

mkdir -p "${WORK}/a" "${WORK}/b"

"${ROOT}/scripts/build-suite-debs.sh" --output "${WORK}/a" >/dev/null
"${ROOT}/scripts/build-suite-debs.sh" --output "${WORK}/b" >/dev/null

fail=0
count=0
for deb_a in "${WORK}/a"/*.deb; do
    base="$(basename "$deb_a")"
    deb_b="${WORK}/b/${base}"
    if [[ ! -f "$deb_b" ]]; then
        echo "FAIL: second build missing $base" >&2
        fail=1
        continue
    fi
    sha_a="$(sha256sum "$deb_a" | awk '{print $1}')"
    sha_b="$(sha256sum "$deb_b" | awk '{print $1}')"
    if [[ "$sha_a" != "$sha_b" ]]; then
        echo "FAIL: non-reproducible .deb $base ($sha_a != $sha_b)" >&2
        fail=1
    else
        bi_a="$("${ROOT}/scripts/emit-buildinfo.sh" "$deb_a" "${WORK}/a")"
        bi_b="$("${ROOT}/scripts/emit-buildinfo.sh" "$deb_b" "${WORK}/b")"
        if ! cmp -s "$bi_a" "$bi_b"; then
            echo "FAIL: non-reproducible .buildinfo for $base" >&2
            fail=1
        fi
        echo "  ok $base ($sha_a, .buildinfo match)"
    fi
    count=$((count + 1))
done

if [[ "$fail" -eq 0 ]]; then
    echo "verify-deb-repro: PASS (${count} .deb packages bit-for-bit reproducible)"
fi
exit "$fail"
