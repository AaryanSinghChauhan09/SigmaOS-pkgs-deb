#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# repo-install-all.sh — fleet-wide apt install check for the
# trixie-sigmaos overlay.
#
# Builds the suite metapackages plus every component .deb listed in
# tests/components.list, assembles them into a flat apt repository
# (dpkg-scanpackages), then runs `apt-get install` for EVERY sigmaos-*
# package inside a pinned debian:trixie-slim container against the real
# trixie archive. Unlike repo-install.sh (which installs only
# sigmaos-base and its Depends closure), this proves that all ~50 overlay
# packages co-install cleanly: no file conflicts, no unresolvable
# Depends, and `dpkg --audit`/`apt-get check` stay clean.
#
# Usage: tests/repo-install-all.sh [--fleet-dir=DIR] [--keep]
#   --fleet-dir  sibling checkout root containing the component repos
#                (default: parent of this repo)
#   --keep       keep the temporary work dir
#
# Env: SIGMAOS_TRIXIE_SNAPSHOT=YYYYMMDDTHHMMSSZ pins the in-container
# Debian archive to that snapshot.debian.org timestamp (point-release
# regression checks); unset/"off" uses the live trixie mirrors.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLEET_DIR="$(cd "$ROOT/.." && pwd)"
KEEP=0
IMAGE="debian:trixie-slim@sha256:353279db7fe205451ab3aaf24621c31ce51c344b72fc8a1e9e8003dc03833747"

for arg in "$@"; do
    case "$arg" in
        --fleet-dir=*) FLEET_DIR="${arg#*=}" ;;
        --keep) KEEP=1 ;;
        *) echo "repo-install-all: unknown arg '$arg'" >&2; exit 2 ;;
    esac
done

SNAPSHOT="${SIGMAOS_TRIXIE_SNAPSHOT:-off}"
case "$SNAPSHOT" in
    off|"") SNAPSHOT=off ;;
    [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]T[0-9][0-9][0-9][0-9][0-9][0-9]Z) ;;
    *) echo "repo-install-all: invalid SIGMAOS_TRIXIE_SNAPSHOT='$SNAPSHOT'" >&2; exit 2 ;;
esac

for tool in dpkg-deb dpkg-scanpackages docker; do
    command -v "$tool" >/dev/null || { echo "repo-install-all: $tool not installed" >&2; exit 1; }
done

WORK="$(mktemp -d)"
if [[ "$KEEP" -eq 1 ]]; then
    echo "repo-install-all: work dir kept at $WORK"
else
    trap 'rm -rf "$WORK"' EXIT
fi
DEBS="$WORK/debs"
POOL="$WORK/repo/pool"
mkdir -p "$DEBS" "$POOL"

echo "==> Building suite metapackages"
"${ROOT}/scripts/build-suite-debs.sh" --output "$DEBS" >/dev/null

COMPONENTS=()
while IFS= read -r _entry; do
    [[ -n "$_entry" && "$_entry" != "#"* ]] && COMPONENTS+=("$_entry")
done < "${ROOT}/tests/components.list"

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
EXPECTED="$(find "$DEBS" -maxdepth 1 -name '*.deb' -type f | wc -l)"
echo "==> apt install all ${EXPECTED} sigmaos packages in $IMAGE"

docker run --rm \
    -e EXPECTED="$EXPECTED" \
    -e SIGMAOS_TRIXIE_SNAPSHOT="$SNAPSHOT" \
    -v "$WORK/repo:/repo:ro" \
    "$IMAGE" bash -euo pipefail -c '
    if [[ "${SIGMAOS_TRIXIE_SNAPSHOT:-off}" != "off" ]]; then
        ts="$SIGMAOS_TRIXIE_SNAPSHOT"
        sed -i \
            -e "s|URIs: http://deb.debian.org/debian$|URIs: http://snapshot.debian.org/archive/debian/$ts|" \
            -e "s|URIs: http://deb.debian.org/debian-security$|URIs: http://snapshot.debian.org/archive/debian-security/$ts|" \
            /etc/apt/sources.list.d/debian.sources
        echo "=== trixie archive pinned to snapshot $ts ==="
    fi
    echo "deb [trusted=yes] file:///repo ./" > /etc/apt/sources.list.d/sigmaos.list
    DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Check-Valid-Until=false update -qq
    mapfile -t pkgs < <(apt-cache pkgnames | grep "^sigmaos-")
    echo "=== installing ${#pkgs[@]} sigmaos packages ==="
    printf "%s\n" "${pkgs[@]}"
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${pkgs[@]}"
    echo "=== installed sigmaos packages ==="
    dpkg-query -W -f="\${Package} \${Version}\n" "sigmaos-*" | sort
    INSTALLED="$(dpkg-query -W -f="\${Package}\n" "sigmaos-*" | wc -l)"
    echo "=== dpkg audit / apt check ==="
    dpkg --audit
    DEBIAN_FRONTEND=noninteractive apt-get check
    if [[ "$INSTALLED" -lt "$EXPECTED" ]]; then
        echo "FAIL: installed $INSTALLED sigmaos packages, expected >= $EXPECTED"
        exit 1
    fi
    echo "=== per-package binary smoke (--help/--version where safe) ==="
    for f in /usr/bin/sigmaos-*; do
        [ -x "$f" ] || continue
        case "$(basename "$f")" in
            sigmaos-live-password) continue ;;  # refuses outside live session by design
            # debconf/dpkg protocol helpers reject --help/--version upstream
            # too (verified rc=1 parity vs Debian debconf/dpkg) — not a defect.
            sigmaos-debconf-show|sigmaos-dpkg-preconfigure|sigmaos-dpkg-reconfigure) continue ;;
        esac
        if ! "$f" --help >/dev/null 2>&1 && ! "$f" --version >/dev/null 2>&1; then
            echo "WARN: $(basename "$f") --help/--version both failed"
        fi
    done
' 2>&1 | grep -v "^W: Target Packages"

echo "repo-install-all: PASS — ${EXPECTED} overlay packages co-installed on trixie"
