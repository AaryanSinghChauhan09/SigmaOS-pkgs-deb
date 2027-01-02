#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# emit-buildinfo.sh — emit a deterministic RFC822 .buildinfo manifest for a
# built .deb package (reproducible-builds / dpkg-genbuildinfo compatible).
#
# Usage: emit-buildinfo.sh <deb-file> [output-dir]
set -euo pipefail

[[ $# -ge 1 ]] || { echo "usage: emit-buildinfo.sh <deb-file> [output-dir]" >&2; exit 2; }
DEB="$1"
[[ -f "$DEB" ]] || { echo "emit-buildinfo: missing $DEB" >&2; exit 1; }
OUT_DIR="${2:-$(dirname "$DEB")}"
mkdir -p "$OUT_DIR"

PKG="$(dpkg-deb --field "$DEB" Package)"
VER="$(dpkg-deb --field "$DEB" Version)"
ARCH="$(dpkg-deb --field "$DEB" Architecture)"
SIZE="$(wc -c < "$DEB" | tr -d ' ')"
SHA256="$(sha256sum "$DEB" | awk '{print $1}')"
EPOCH="${SOURCE_DATE_EPOCH:-1767225600}"
BUILD_DATE="$(date -u -d "@${EPOCH}" '+%a, %d %b %Y %H:%M:%S +0000' 2>/dev/null || date -u '+%a, %d %b %Y %H:%M:%S +0000')"

OUT="${OUT_DIR}/${PKG}_${VER}_${ARCH}.buildinfo"
cat > "$OUT" <<EOF
Format: 1.0
Source: ${PKG}
Binary: ${PKG}
Architecture: ${ARCH}
Version: ${VER}
Build-Date: ${BUILD_DATE}
Build-Architecture: $(dpkg --print-architecture 2>/dev/null || echo "$ARCH")
Checksums-Sha256:
 ${SHA256} ${SIZE} $(basename "$DEB")
Environment:
 SOURCE_DATE_EPOCH="${EPOCH}"
 TZ="UTC"
EOF
echo "$OUT"
