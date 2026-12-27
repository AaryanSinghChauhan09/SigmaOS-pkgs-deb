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

# Upgrade-path fixture: a second flat repo carrying sigmaos-changelog at a
# bumped Debian revision. It is added to apt sources only AFTER the initial
# install inside the container, so `apt-get upgrade` must pull it in —
# the same mechanism trixie-sigmaos updates use on installed systems.
UPD="$WORK/repo-update"
UPD_POOL="$UPD/pool"
mkdir -p "$UPD_POOL"
UPGRADED_VER=""
CHANGELOG_DEB="$(find "$DEBS" -maxdepth 1 -name 'sigmaos-changelog_*.deb' | sort | head -1)"
if [[ -n "$CHANGELOG_DEB" ]]; then
    CUR_VER="$(dpkg-deb -f "$CHANGELOG_DEB" Version)"
    REV="${CUR_VER##*-}"
    if [[ "$REV" =~ ^[0-9]+$ ]]; then
        UPGRADED_VER="${CUR_VER%-*}-$((REV + 1))"
    else
        UPGRADED_VER="${CUR_VER}-1"
    fi
    ARCH="$(dpkg-deb -f "$CHANGELOG_DEB" Architecture)"
    UNPACK="$WORK/changelog-upgrade"
    mkdir -p "$UNPACK"
    dpkg-deb -R "$CHANGELOG_DEB" "$UNPACK/root"
    sed -i "s/^Version:.*/Version: ${UPGRADED_VER}/" "$UNPACK/root/DEBIAN/control"
    dpkg-deb -b "$UNPACK/root" "$UPD_POOL/sigmaos-changelog_${UPGRADED_VER}_${ARCH}.deb" >/dev/null
    (
        cd "$UPD"
        dpkg-scanpackages pool /dev/null > Packages 2>/dev/null
        gzip -kf Packages
    )
    echo "==> upgrade fixture: sigmaos-changelog ${CUR_VER} -> ${UPGRADED_VER}"
else
    echo "==> upgrade fixture skipped (no sigmaos-changelog deb built)"
fi

echo "==> apt install sigmaos-base in $IMAGE"
docker run --rm \
    -e EXPECT_UPGRADE_VER="$UPGRADED_VER" \
    -v "$WORK/repo:/repo:ro" \
    -v "$UPD:/repo-update:ro" \
    "$IMAGE" bash -euo pipefail -c '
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
    echo "=== upgrade path ==="
    V1="$(dpkg-query -W -f="\${Version}" sigmaos-changelog)"
    if [[ -n "\${EXPECT_UPGRADE_VER:-}" ]]; then
        echo "deb [trusted=yes] file:///repo-update ./" > /etc/apt/sources.list.d/sigmaos-update.list
        DEBIAN_FRONTEND=noninteractive apt-get update -qq
        DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
        V2="$(dpkg-query -W -f="\${Version}" sigmaos-changelog)"
        if [[ "$V2" != "$EXPECT_UPGRADE_VER" ]]; then
            echo "FAIL: sigmaos-changelog ${V1} -> ${V2}, expected ${EXPECT_UPGRADE_VER}"; exit 1
        fi
        dpkg --audit
        DEBIAN_FRONTEND=noninteractive apt-get check
        echo "    ok upgrade ${V1} -> ${V2}"
    fi
' 2>&1 | grep -v "^W: Target Packages"

echo "repo-install: PASS — sigmaos-base resolved, installed, and upgraded on trixie"
