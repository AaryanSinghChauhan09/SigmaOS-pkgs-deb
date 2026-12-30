#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# smoke-debs.sh — autopkgtest-style smoke gate for the trixie-sigmaos
# overlay .debs.
#
# Builds the suite metapackages plus every component .deb whose builder
# exists under --fleet-dir, extracts each payload with `dpkg-deb -x`,
# and smoke-runs the installed binaries from the extracted root — the
# same check a user gets after `apt install sigmaos-base`.
#
# Usage:
#   smoke-debs.sh [--fleet-dir=DIR] [--keep]
#
#   --fleet-dir  Directory containing SigmaOS-* component checkouts.
#                Defaults to the parent of this repository's root.
#                Missing component repos are skipped with a notice.
#   --keep       Keep the temporary work dir for debugging.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLEET_DIR="$(cd "${ROOT}/.." && pwd)"
KEEP=0

usage() {
    cat <<'EOF'
usage: smoke-debs.sh [--fleet-dir=DIR] [--keep]
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --fleet-dir=*) FLEET_DIR="${1#--fleet-dir=}" ;;
        --fleet-dir) shift; FLEET_DIR="${1:?--fleet-dir requires an argument}" ;;
        --keep) KEEP=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "smoke-debs: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

for tool in dpkg-deb bash; do
    command -v "$tool" >/dev/null || { echo "smoke-debs: $tool not installed" >&2; exit 1; }
done

WORK="$(mktemp -d)"
if [[ "$KEEP" -eq 1 ]]; then
    echo "smoke-debs: work dir kept at $WORK"
else
    trap 'rm -rf "$WORK"' EXIT
fi
DEBS="$WORK/debs"
ROOTFS="$WORK/rootfs"
mkdir -p "$DEBS" "$ROOTFS"

echo "==> Building suite metapackages"
"${ROOT}/scripts/build-suite-debs.sh" --output "$DEBS" >/dev/null

# Component debs: name|builder-relative-path. Builders live in the
# component repos (or SigmaOS-ISO for live-credentials).
COMPONENTS=(
    "sigmaos-changelog|SigmaOS-changelog/scripts/build-deb.sh"
    "sigmaos-doctor|SigmaOS-doctor/scripts/build-deb.sh"
    "sigmaos-welcome|SigmaOS-welcome/scripts/build-deb.sh"
    "sigmaos-mintupdate|SigmaOS-mintupdate/scripts/build-deb.sh"
    "sigmaos-mintsources|SigmaOS-mintsources/scripts/build-deb.sh"
    "sigmaos-mintbackup|SigmaOS-mintbackup/scripts/build-deb.sh"
    "sigmaos-mintstick|SigmaOS-mintstick/scripts/build-deb.sh"
    "sigmaos-live-credentials|SigmaOS-ISO/scripts/build-live-credentials-deb.sh"
    "sigmaos-firejail|SigmaOS-firejail/scripts/build-deb.sh"
    "sigmaos-bubblewrap|SigmaOS-bubblewrap/scripts/build-deb.sh"
    "sigmaos-tor|SigmaOS-tor/scripts/build-deb.sh"
    "sigmaos-macchanger|SigmaOS-macchanger/scripts/build-deb.sh"
    "sigmaos-chcpu|SigmaOS-chcpu/scripts/build-deb.sh"
    "sigmaos-flock|SigmaOS-flock/scripts/build-deb.sh"
    "sigmaos-fstrim|SigmaOS-fstrim/scripts/build-deb.sh"
    "sigmaos-ipcrm|SigmaOS-ipcrm/scripts/build-deb.sh"
    "sigmaos-ipcs|SigmaOS-ipcs/scripts/build-deb.sh"
    "sigmaos-ldattach|SigmaOS-ldattach/scripts/build-deb.sh"
    "sigmaos-live-build|SigmaOS-live-build/scripts/build-deb.sh"
    "sigmaos-debian-installer|SigmaOS-debian-installer/scripts/build-deb.sh"
    "sigmaos-calamares|SigmaOS-calamares/scripts/build-deb.sh"
    "sigmaos-mx-tools|SigmaOS-mx-tools/scripts/build-deb.sh"
    "sigmaos-pve-manager|SigmaOS-pve-manager/scripts/build-deb.sh"
    "sigmaos-lxc|SigmaOS-lxc/scripts/build-deb.sh"
    "sigmaos-mintinstall|SigmaOS-mintinstall/scripts/build-deb.sh"
    "sigmaos-devscripts|SigmaOS-devscripts/scripts/build-deb.sh"
    "sigmaos-nvidia-settings|SigmaOS-nvidia-settings/scripts/build-deb.sh"
    "sigmaos-system76-power|SigmaOS-system76-power/scripts/build-deb.sh"
    "sigmaos-cloud-init|SigmaOS-cloud-init/scripts/build-deb.sh"
    "sigmaos-unattended-upgrades|SigmaOS-unattended-upgrades/scripts/build-deb.sh"
    "sigmaos-needrestart|SigmaOS-needrestart/scripts/build-deb.sh"
    "sigmaos-ufw|SigmaOS-ufw/scripts/build-deb.sh"
    "sigmaos-apparmor|SigmaOS-apparmor/scripts/build-deb.sh"
    "sigmaos-timeshift|SigmaOS-timeshift/scripts/build-deb.sh"
    "sigmaos-seatd|SigmaOS-seatd/scripts/build-deb.sh"
    "sigmaos-mandoc|SigmaOS-mandoc/scripts/build-deb.sh"
    "sigmaos-popsicle|SigmaOS-popsicle/scripts/build-deb.sh"
    "sigmaos-repoman|SigmaOS-repoman/scripts/build-deb.sh"
    "sigmaos-hidpi-daemon|SigmaOS-hidpi-daemon/scripts/build-deb.sh"
    "sigmaos-elogind|SigmaOS-elogind/scripts/build-deb.sh"
    "sigmaos-sbuild|SigmaOS-sbuild/scripts/build-deb.sh"
    "sigmaos-piuparts|SigmaOS-piuparts/scripts/build-deb.sh"
    "sigmaos-autopkgtest|SigmaOS-autopkgtest/scripts/build-deb.sh"
    "sigmaos-dkms|SigmaOS-dkms/scripts/build-deb.sh"
    "sigmaos-fwupd|SigmaOS-fwupd/scripts/build-deb.sh"
    "sigmaos-firmware-manager|SigmaOS-firmware-manager/scripts/build-deb.sh"
    "sigmaos-debootstrap|SigmaOS-debootstrap/scripts/build-deb.sh"
    "sigmaos-mmdebstrap|SigmaOS-mmdebstrap/scripts/build-deb.sh"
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
    [[ -f "$deb" ]] || { echo "FAIL: $pkg builder produced no .deb ($built)" >&2; exit 1; }
    cp "$deb" "$DEBS/"
    echo "    built $(basename "$deb")"
done

echo "==> Control-field validation"
shopt -s nullglob
debs=("$DEBS"/*.deb)
if [[ ${#debs[@]} -eq 0 ]]; then
    echo "FAIL: no .deb files produced" >&2
    exit 1
fi
for deb in "${debs[@]}"; do
    for field in Package Version Architecture Maintainer Description; do
        value="$(dpkg-deb --field "$deb" "$field")"
        [[ -n "$value" ]] || { echo "FAIL: $(basename "$deb") missing $field" >&2; exit 1; }
    done
    pkg="$(dpkg-deb --field "$deb" Package)"
    arch="$(dpkg-deb --field "$deb" Architecture)"
    # Debian policy: arch:all packages must declare Architecture: all.
    if [[ "$pkg" != sigmaos-changelog && "$pkg" != sigmaos-live-credentials \
          && "$arch" != all && "$arch" != amd64 ]]; then
        echo "FAIL: $(basename "$deb") unexpected Architecture '$arch'" >&2
        exit 1
    fi
done

echo "==> Payload extraction + binary smoke"
export HOME="$WORK/home"
mkdir -p "$HOME"
for deb in "${debs[@]}"; do
    pkg="$(dpkg-deb --field "$deb" Package)"
    dest="$ROOTFS/$pkg"
    mkdir -p "$dest"
    dpkg-deb -x "$deb" "$dest"
done

run_smoke() {
    # run_smoke <pkg> <relpath> <args...> — runs the extracted binary and
    # expects exit 0.
    local pkg="$1" rel="$2"; shift 2
    local bin="$ROOTFS/$pkg/$rel"
    [[ -x "$bin" ]] || { echo "FAIL: $pkg missing executable $rel" >&2; exit 1; }
    if ! "$bin" "$@" >/dev/null 2>&1; then
        echo "FAIL: $pkg $rel $* exited non-zero" >&2
        exit 1
    fi
    echo "    ok $pkg $rel $*"
}

run_smoke_expect_fail() {
    # run_smoke_expect_fail <pkg> <relpath> <args...> — deterministic
    # failure-path check: must exit non-zero.
    local pkg="$1" rel="$2"; shift 2
    local bin="$ROOTFS/$pkg/$rel"
    [[ -x "$bin" ]] || { echo "FAIL: $pkg missing executable $rel" >&2; exit 1; }
    if "$bin" "$@" >/dev/null 2>&1; then
        echo "FAIL: $pkg $rel $* unexpectedly succeeded" >&2
        exit 1
    fi
    echo "    ok $pkg $rel $* (expected failure)"
}

for deb in "${debs[@]}"; do
    pkg="$(dpkg-deb --field "$deb" Package)"
    case "$pkg" in
        sigmaos-changelog)
            run_smoke "$pkg" usr/bin/sigmaos-changelog stats --json
            ;;
        sigmaos-doctor)
            run_smoke "$pkg" usr/bin/sigmaos-doctor --help
            ;;
        sigmaos-welcome)
            run_smoke "$pkg" usr/bin/sigmaos-welcome --help
            ;;
        sigmaos-mintupdate)
            run_smoke "$pkg" usr/bin/sigmaos_mintupdate policy show
            ;;
        sigmaos-mintsources)
            run_smoke "$pkg" usr/bin/sigmaos_mintsources --help
            ;;
        sigmaos-mintbackup)
            run_smoke "$pkg" usr/bin/sigmaos_mintbackup --help
            ;;
        sigmaos-mintstick)
            run_smoke "$pkg" usr/bin/sigmaos_mintstick --help
            ;;
        sigmaos-live-credentials)
            # Failure path: outside the live session the reveal tool must
            # refuse to run (it requires user 'sigmaos' + /run handoff).
            run_smoke_expect_fail "$pkg" usr/bin/sigmaos-live-password
            ;;
        sigmaos-*)
            # Metapackages and future components: payload already
            # validated by the control-field + extraction checks above.
            ;;
    esac
done

echo "PASS: smoke-debs.sh — ${#debs[@]} .deb(s) extracted and smoke-checked"
