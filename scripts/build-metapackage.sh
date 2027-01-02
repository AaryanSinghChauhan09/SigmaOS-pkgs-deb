#!/usr/bin/env bash
# build-metapackage.sh — pack a Debian metapackage (.deb with control
# only, no payload) for composition packages like sigmaos-base.
#
# Usage:
#   build-metapackage.sh --package=NAME --depends="dep1, dep2, ..." \
#       [--recommends="rec1, rec2"] [--version=VER] [--output=DIR] \
#       [--description=TEXT]
#
# Env: SIGMAOS_META_VERSION overrides the default 0.1.0-1.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

PACKAGE=""
DEPENDS=""
RECOMMENDS=""
VERSION="${SIGMAOS_META_VERSION:-0.1.0-1}"
OUT="${ROOT}/dist"
DESCRIPTION="SigmaOS metapackage"

usage() {
    cat <<'EOF'
usage: build-metapackage.sh --package=NAME --depends="d1, d2" \
       [--recommends="r1, r2"] [--version=VER] [--output=DIR] \
       [--description=TEXT]
EOF
}

debian_name_ok() {
    [[ "$1" =~ ^[a-z0-9][a-z0-9+.-]*$ ]]
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --package=*) PACKAGE="${1#--package=}" ;;
        --package) shift; PACKAGE="${1:?--package requires an argument}" ;;
        --depends=*) DEPENDS="${1#--depends=}" ;;
        --depends) shift; DEPENDS="${1:?--depends requires an argument}" ;;
        --recommends=*) RECOMMENDS="${1#--recommends=}" ;;
        --recommends) shift; RECOMMENDS="${1:?--recommends requires an argument}" ;;
        --version=*) VERSION="${1#--version=}" ;;
        --version) shift; VERSION="${1:?--version requires an argument}" ;;
        --output=*) OUT="${1#--output=}" ;;
        --output) shift; OUT="${1:?--output requires an argument}" ;;
        --description=*) DESCRIPTION="${1#--description=}" ;;
        --description) shift; DESCRIPTION="${1:?--description requires an argument}" ;;
        -h|--help) usage; exit 0 ;;
        *) echo "build-metapackage: unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

if [[ -z "$PACKAGE" || -z "$DEPENDS" ]]; then
    usage >&2
    exit 2
fi
debian_name_ok "$PACKAGE" || { echo "build-metapackage: invalid package name: $PACKAGE" >&2; exit 2; }
# Reject empty dependency entries and obvious garbage.
IFS=',' read -ra DEPS <<< "$DEPENDS"
for d in "${DEPS[@]}"; do
    d="$(echo "$d" | tr -d '[:space:]')"
    [[ -n "$d" ]] || { echo "build-metapackage: empty dependency entry" >&2; exit 2; }
done

if [[ -n "$RECOMMENDS" ]]; then
    IFS=',' read -ra RDEPS <<< "$RECOMMENDS"
    for d in "${RDEPS[@]}"; do
        d="$(echo "$d" | tr -d '[:space:]')"
        [[ -n "$d" ]] || { echo "build-metapackage: empty recommends entry" >&2; exit 2; }
    done
fi

command -v dpkg-deb >/dev/null || { echo "build-metapackage: dpkg-deb not installed" >&2; exit 1; }
ARCH="all"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "${STAGE}/DEBIAN" "${STAGE}/usr/share/doc/${PACKAGE}"

cat > "${STAGE}/usr/share/doc/${PACKAGE}/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: ${PACKAGE}
Upstream-Contact: SigmaOS Contributors <sigmaos@users.noreply.github.com>
Source: https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb

Files: *
Copyright: 2026 SigmaOS Contributors
License: GPL-3.0-or-later
 /usr/share/common-licenses/GPL-3
EOF

# Deterministic build metadata: honour SOURCE_DATE_EPOCH when set;
# otherwise pin a fixed epoch so two builds of the same version stay
# byte-identical (changelog trailer, staged mtimes, .buildinfo record).
EPOCH="${SOURCE_DATE_EPOCH:-1735689600}"
export SOURCE_DATE_EPOCH="$EPOCH"
CHANGELOG_DATE="$(date -u -d "@${EPOCH}" '+%a, %d %b %Y %H:%M:%S +0000')"
cat > "${STAGE}/usr/share/doc/${PACKAGE}/changelog" <<EOF
${PACKAGE} (${VERSION}) unstable; urgency=medium

  * Initial SigmaOS metapackage.

 -- SigmaOS Contributors <sigmaos@users.noreply.github.com>  ${CHANGELOG_DATE}
EOF
gzip -n -9 < "${STAGE}/usr/share/doc/${PACKAGE}/changelog" > "${STAGE}/usr/share/doc/${PACKAGE}/changelog.Debian.gz"
rm "${STAGE}/usr/share/doc/${PACKAGE}/changelog"

{
cat <<EOF
Package: ${PACKAGE}
Version: ${VERSION}
Architecture: ${ARCH}
Maintainer: SigmaOS Contributors <sigmaos@users.noreply.github.com>
Section: metapackages
Priority: optional
Depends: ${DEPENDS}
EOF
if [[ -n "$RECOMMENDS" ]]; then
    printf 'Recommends: %s\n' "$RECOMMENDS"
fi
cat <<EOF
Description: ${DESCRIPTION}
 This metapackage composes the SigmaOS ${PACKAGE} package set for the
 trixie-sigmaos archive; it carries no payload of its own.
EOF
} > "${STAGE}/DEBIAN/control"

mkdir -p "$OUT"
DEB="${OUT}/${PACKAGE}_${VERSION}_${ARCH}.deb"
# Normalize permissions for lintian (non-standard-dir/file-perm warnings).
find "$STAGE" -type d -exec chmod 0755 {} +
find "$STAGE" -type f -exec chmod 0644 {} +
find "$STAGE" -exec touch -d "@${EPOCH}" {} +
dpkg-deb --build -Zxz --root-owner-group "$STAGE" "$DEB" >/dev/null

# Reproducibility record: a .buildinfo-style sidecar carrying the pinned
# epoch and payload checksums so overlay publishing can prove determinism
# without re-running the build.
{
    printf 'Format: 1.0-SigmaOS\n'
    printf 'Source: SigmaOS-pkgs-deb\n'
    printf 'Binary: %s\n' "$PACKAGE"
    printf 'Version: %s\n' "$VERSION"
    printf 'Architecture: %s\n' "$ARCH"
    printf 'Build-Date: %s\n' "$CHANGELOG_DATE"
    printf 'Build-Path: /build/SigmaOS-pkgs-deb\n'
    printf 'Checksums-Sha256:\n'
    printf ' %s %s %s_%s_%s.deb\n' \
        "$(sha256sum "$DEB" | awk '{print $1}')" "$(stat -c '%s' "$DEB")" "$PACKAGE" "$VERSION" "$ARCH"
    printf 'Environment:\n'
    printf ' SOURCE_DATE_EPOCH=%s\n' "$EPOCH"
} > "${OUT}/${PACKAGE}_${VERSION}_${ARCH}.buildinfo"
echo "$DEB"
