#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build every composition metapackage defined in packages/*.env.
#
# Each .env file is sourced and must set PACKAGE, DEPENDS, optional
# RECOMMENDS, and DESCRIPTION. Output goes to dist/ (or --output).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PACKAGES_DIR="${ROOT}/packages"
OUT="${ROOT}/dist"

usage() {
    cat <<'EOF'
usage: build-suite-debs.sh [--output=DIR] [--version=VER]

Build all metapackages defined in packages/*.env via
build-metapackage.sh.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --output=*) OUT="${1#--output=}" ;;
        --output) shift; OUT="${1:?--output requires an argument}" ;;
        --version=*) export SIGMAOS_META_VERSION="${1#--version=}" ;;
        --version) shift; export SIGMAOS_META_VERSION="${1:?--version requires an argument}" ;;
        -h|--help) usage; exit 0 ;;
        *) echo "build-suite-debs: unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

shopt -s nullglob
specs=("${PACKAGES_DIR}"/*.env)
if [[ ${#specs[@]} -eq 0 ]]; then
    echo "build-suite-debs: no package specs in ${PACKAGES_DIR}" >&2
    exit 1
fi

for spec in "${specs[@]}"; do
    unset PACKAGE DEPENDS RECOMMENDS DESCRIPTION
    # shellcheck disable=SC1090
    source "$spec"
    : "${PACKAGE:?$(basename "$spec"): PACKAGE missing}"
    : "${DEPENDS:?$(basename "$spec"): DEPENDS missing}"
    : "${DESCRIPTION:=SigmaOS metapackage}"
    RECOMMENDS="${RECOMMENDS:-}"
    "${SCRIPT_DIR}/build-metapackage.sh" \
        --package="$PACKAGE" \
        --depends="$DEPENDS" \
        --recommends="$RECOMMENDS" \
        --description="$DESCRIPTION" \
        --output="$OUT"
done
