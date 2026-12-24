#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Verify build-suite-debs.sh produces the sigmaos-base and
# sigmaos-desktop-xfce metapackages with correct control fields.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

"${ROOT}/scripts/build-suite-debs.sh" --output "$WORK" >/dev/null

check_field() {
    local deb="$1" want="$2" field="$3" got
    got="$(dpkg-deb --field "$deb" "$field")"
    [ "$got" = "$want" ] || { echo "FAIL: $(basename "$deb") $field: want '$want' got '$got'" >&2; exit 1; }
}

BASE_DEB="$WORK/sigmaos-base_0.1.0-1_all.deb"
DESK_DEB="$WORK/sigmaos-desktop-xfce_0.1.0-1_all.deb"
[ -f "$BASE_DEB" ] || { echo "FAIL: missing $BASE_DEB" >&2; exit 1; }
[ -f "$DESK_DEB" ] || { echo "FAIL: missing $DESK_DEB" >&2; exit 1; }

check_field "$BASE_DEB" "sigmaos-base" Package
check_field "$BASE_DEB" "all" Architecture
check_field "$BASE_DEB" "metapackages" Section
case "$(dpkg-deb --field "$BASE_DEB" Depends)" in
    *sigmaos-changelog*sigmaos-doctor*sigmaos-welcome*sigmaos-live-credentials*sigmaos-mintupdate*sigmaos-mintsources*sigmaos-mintbackup*sigmaos-mintstick*unattended-upgrades*) ;;
    *) echo "FAIL: sigmaos-base Depends missing expected entries" >&2; exit 1 ;;
esac
if [ -n "$(dpkg-deb --field "$BASE_DEB" Recommends)" ]; then
    echo "FAIL: sigmaos-base should not set Recommends" >&2; exit 1
fi

check_field "$DESK_DEB" "sigmaos-desktop-xfce" Package
case "$(dpkg-deb --field "$DESK_DEB" Depends)" in
    *sigmaos-base*task-xfce-desktop*) ;;
    *) echo "FAIL: sigmaos-desktop-xfce Depends wrong" >&2; exit 1 ;;
esac
case "$(dpkg-deb --field "$DESK_DEB" Recommends)" in
    *firefox-esr*pipewire*orca*) ;;
    *) echo "FAIL: sigmaos-desktop-xfce Recommends missing entries" >&2; exit 1 ;;
esac

# Metapackages must not ship payload files outside doc/copyright.
dpkg-deb -x "$BASE_DEB" "$WORK/base-root"
if find "$WORK/base-root" -type f ! -path '*/usr/share/doc/*' | grep -q .; then
    echo "FAIL: sigmaos-base ships unexpected files" >&2
    find "$WORK/base-root" -type f ! -path '*/usr/share/doc/*' >&2
    exit 1
fi

echo "PASS: build-suite-debs.sh produced sigmaos-base + sigmaos-desktop-xfce"
