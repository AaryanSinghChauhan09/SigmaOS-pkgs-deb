#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# repo-install.sh — end-to-end apt dependency-resolution check.
#
# Builds the sigmaos-base metapackage plus every component .deb, assembles
# them into a flat apt repository (dpkg-scanpackages), then runs
# `apt-get install sigmaos-base` inside a pinned debian:trixie-slim
# container against the real trixie archive. This is the closest
# pre-signing equivalent of installing from trixie-sigmaos: it proves the
# Depends metadata resolves and every payload lands.
#
# Usage: tests/repo-install.sh [--fleet-dir=DIR] [--keep]
#   --fleet-dir  sibling checkout root containing the component repos
#                (default: parent of this repo)
#   --keep       keep the temporary work dir
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLEET_DIR="$(cd "$ROOT/.." && pwd)"
KEEP=0
IMAGE="debian:trixie-slim@sha256:353279db7fe205451ab3aaf24621c31ce51c344b72fc8a1e9e8003dc03833747"

for arg in "$@"; do
    case "$arg" in
        --fleet-dir=*) FLEET_DIR="${arg#*=}" ;;
        --keep) KEEP=1 ;;
        *) echo "repo-install: unknown arg '$arg'" >&2; exit 2 ;;
    esac
done

for tool in dpkg-deb dpkg-scanpackages docker; do
    command -v "$tool" >/dev/null || { echo "repo-install: $tool not installed" >&2; exit 1; }
done

WORK="$(mktemp -d)"
if [[ "$KEEP" -eq 1 ]]; then
    echo "repo-install: work dir kept at $WORK"
else
    trap 'rm -rf "$WORK"' EXIT
fi
DEBS="$WORK/debs"
POOL="$WORK/repo/pool"
mkdir -p "$DEBS" "$POOL"

echo "==> Building suite metapackages"
"${ROOT}/scripts/build-suite-debs.sh" --output "$DEBS" >/dev/null

COMPONENTS=(
    "sigmaos-changelog|SigmaOS-changelog/scripts/build-deb.sh"
    "sigmaos-doctor|SigmaOS-doctor/scripts/build-deb.sh"
    "sigmaos-welcome|SigmaOS-welcome/scripts/build-deb.sh"
    "sigmaos-mintupdate|SigmaOS-mintupdate/scripts/build-deb.sh"
    "sigmaos-mintsources|SigmaOS-mintsources/scripts/build-deb.sh"
    "sigmaos-mintbackup|SigmaOS-mintbackup/scripts/build-deb.sh"
    "sigmaos-mintstick|SigmaOS-mintstick/scripts/build-deb.sh"
    "sigmaos-live-credentials|SigmaOS-ISO/scripts/build-live-credentials-deb.sh"
)

echo "==> Building component .debs (fleet-dir: $FLEET_DIR)"
for entry in "${COMPONENTS[@]}"; do
    pkg="${entry%%|*}"
    builder="${entry#*|}"
    if [[ ! -x "${FLEET_DIR}/${builder}" ]]; then
        echo "    skip $pkg (no ${FLEET_DIR}/${builder})"
        continue
    fi
    dist="$WORK/dist-$pkg"
    mkdir -p "$dist"
    built="$("${FLEET_DIR}/${builder}" --output "$dist" | tail -1)"
    deb="$dist/$(basename "$built")"
    [[ -f "$deb" ]] || { echo "FAIL: $pkg builder produced no .deb" >&2; exit 1; }
    cp "$deb" "$DEBS/"
    echo "    built $(basename "$deb")"
done

echo "==> Assembling flat apt repository"
cp "$DEBS"/*.deb "$POOL/"
(
    cd "$WORK/repo"
    dpkg-scanpackages pool /dev/null > Packages 2>/dev/null
    gzip -kf Packages
)

echo "==> apt install sigmaos-base in $IMAGE"
docker run --rm -v "$WORK/repo:/repo:ro" "$IMAGE" bash -euo pipefail -c '
    echo "deb [trusted=yes] file:///repo ./" > /etc/apt/sources.list.d/sigmaos.list
    DEBIAN_FRONTEND=noninteractive apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends sigmaos-base
    echo "=== installed sigmaos packages ==="
    dpkg-query -W -f="\${Package} \${Version}\n" "sigmaos-*"
    echo "=== binary smoke ==="
    smoke() { "$@" >/dev/null 2>&1 || { echo "FAIL: $* exited non-zero"; exit 1; }; echo "    ok $*"; }
    smoke sigmaos-changelog stats --json
    smoke sigmaos-doctor --help
    smoke sigmaos-welcome --help
    smoke sigmaos_mintupdate policy show
    smoke sigmaos_mintsources --help
    smoke sigmaos_mintbackup --help
    smoke sigmaos_mintstick --help
    # live-credentials reveal tool must refuse outside a live session.
    if sigmaos-live-password >/dev/null 2>&1; then
        echo "FAIL: sigmaos-live-password unexpectedly succeeded"; exit 1
    fi
    echo "    ok sigmaos-live-password (expected refusal)"
' 2>&1 | grep -v "^W: Target Packages"

echo "repo-install: PASS — sigmaos-base resolved and installed on trixie"
