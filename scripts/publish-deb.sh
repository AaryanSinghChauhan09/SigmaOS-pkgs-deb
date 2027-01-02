#!/usr/bin/env bash
# publish-deb.sh — publish SigmaOS-built .deb packages into the
# trixie-sigmaos reprepro overlay repository.
#
# Usage:
#   publish-deb.sh [--repo=DIR] [--dry-run] <package.deb>...
#
# Environment:
#   SIGMAOS_DEB_SIGN_KEY  GPG key ID/fingerprint for repo signing.
#                         Empty = unsigned repo (development only).
#
# The rendered repo/conf/distributions is written on every run so the
# signing state always matches the environment.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${SCRIPT_DIR}/../repo"
SUITE="${SIGMAOS_DEB_SUITE:-trixie-sigmaos}"
DRY_RUN=0
DEBS=()

usage() {
    cat <<'EOF'
usage: publish-deb.sh [--repo=DIR] [--suite=SUITE] [--dry-run] <package.deb>...

Publishes .deb files into the SigmaOS trixie-sigmaos reprepro overlay.
--suite selects the target suite (default: $SIGMAOS_DEB_SUITE or
trixie-sigmaos; use trixie-sigmaos-security for security updates).
--dry-run validates the packages and prints the reprepro commands
without executing them.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo=*) REPO_DIR="${1#--repo=}" ;;
        --repo) shift; REPO_DIR="${1:?--repo requires an argument}" ;;
        --suite=*) SUITE="${1#--suite=}" ;;
        --suite) shift; SUITE="${1:?--suite requires an argument}" ;;
        --dry-run|-n) DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        *.deb) DEBS+=("$1") ;;
        *) echo "publish-deb: not a .deb file: $1" >&2; exit 2 ;;
    esac
    shift
done

if [[ ! "$SUITE" =~ ^[a-z0-9][a-z0-9+._-]*$ ]]; then
    echo "publish-deb: invalid suite name: $SUITE" >&2
    exit 2
fi

if [[ ${#DEBS[@]} -eq 0 ]]; then
    usage >&2
    exit 2
fi

# Validate every package with dpkg-deb before touching the repo.
for deb in "${DEBS[@]}"; do
    if [[ ! -f "$deb" ]]; then
        echo "publish-deb: no such file: $deb" >&2
        exit 1
    fi
    if ! info="$(dpkg-deb --field "$deb" Package Version Architecture 2>&1)"; then
        echo "publish-deb: invalid .deb $deb: $info" >&2
        exit 1
    fi
    arch="$(printf '%s\n' "$info" | awk -F': ' '/^Architecture:/{print $2}')"
    case "$arch" in
        amd64|arm64|all) ;;
        *) echo "publish-deb: unsupported architecture '$arch' in $deb" >&2; exit 1 ;;
    esac
done

# Render distributions from the template.
mkdir -p "$REPO_DIR/conf"
SIGN_KEY="${SIGMAOS_DEB_SIGN_KEY:-}"
if [[ -n "$SIGN_KEY" ]]; then
    sign_line="SignWith: ${SIGN_KEY}"
else
    sign_line=""
fi
sed "s|@SIGN_WITH@|${sign_line}|" \
    "${SCRIPT_DIR}/../repo/conf/distributions.in" \
    > "${REPO_DIR}/conf/distributions"
if [[ -z "$SIGN_KEY" && "$DRY_RUN" -eq 0 ]]; then
    echo "publish-deb: warning: SIGMAOS_DEB_SIGN_KEY unset — repository will be unsigned" >&2
fi

REP_BIN=""
for cand in sigmaos-reprepro reprepro; do
    if command -v "$cand" >/dev/null 2>&1; then
        REP_BIN="$cand"
        break
    fi
done

for deb in "${DEBS[@]}"; do
    # Fail closed on stale reproducibility records: a .buildinfo sidecar
    # must match the .deb it ships with before anything enters the repo.
    info_sidecar="${deb%.deb}.buildinfo"
    if [[ -f "$info_sidecar" ]]; then
        deb_sha="$(sha256sum "$deb" | awk '{print $1}')"
        grep -q "^ ${deb_sha} " "$info_sidecar" || {
            echo "publish-deb: .buildinfo checksum mismatch for $deb" >&2
            exit 1
        }
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '%s -b %s includedeb %s %s\n' "${REP_BIN:-reprepro}" "$REPO_DIR" "$SUITE" "$deb"
        if [[ -f "$info_sidecar" ]]; then
            printf 'cp %s %s/buildinfo/%s/\n' "$info_sidecar" "$REPO_DIR" "$SUITE"
        fi
    else
        if [[ -z "$REP_BIN" ]]; then
            echo "publish-deb: neither sigmaos-reprepro nor reprepro installed; use --dry-run" >&2
            exit 1
        fi
        "$REP_BIN" -b "$REPO_DIR" includedeb "$SUITE" "$deb"
        if [[ -f "$info_sidecar" ]]; then
            mkdir -p "${REPO_DIR}/buildinfo/${SUITE}"
            install -m 644 "$info_sidecar" "${REPO_DIR}/buildinfo/${SUITE}/"
        fi
    fi
done
