#!/usr/bin/env bash
# build-keyring-deb.sh — pack the SigmaOS archive public key into a
# sigmaos-archive-keyring .deb for trixie-sigmaos apt consumers.
#
# The package installs:
#   /usr/share/keyrings/sigmaos-archive-keyring.gpg
#   /etc/apt/sources.list.d/sigmaos-debian.sources  (deb822 signed-by stanza)
#   /usr/share/doc/sigmaos-archive-keyring/copyright
#
# Usage:
#   SIGMAOS_DEB_REPO_URL=https://host/debian \
#     build-keyring-deb.sh [--version=VER] [--output=DIR] <public-key.{gpg,asc}>
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

VERSION="${SIGMAOS_KEYRING_VERSION:-0.1.0-1}"
OUT="${ROOT}/dist"
KEY=""

usage() {
    cat <<'EOF'
usage: build-keyring-deb.sh [--version=VER] [--output=DIR] <public-key.{gpg,asc}>

Env:
  SIGMAOS_DEB_REPO_URL    required — base URL of the trixie-sigmaos repo
  SIGMAOS_KEYRING_VERSION package version (default 0.1.0-1)
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --version=*) VERSION="${1#--version=}" ;;
        --version) shift; VERSION="${1:?--version requires an argument}" ;;
        --output=*) OUT="${1#--output=}" ;;
        --output) shift; OUT="${1:?--output requires an argument}" ;;
        -h|--help) usage; exit 0 ;;
        *) KEY="$1" ;;
    esac
    shift
done

REPO_URL="${SIGMAOS_DEB_REPO_URL:-}"
if [[ -z "$REPO_URL" ]]; then
    echo "build-keyring-deb: SIGMAOS_DEB_REPO_URL is required" >&2
    exit 2
fi
if [[ -z "$KEY" || ! -f "$KEY" ]]; then
    echo "build-keyring-deb: missing public key file" >&2
    usage >&2
    exit 2
fi
case "$KEY" in
    *.gpg|*.asc) ;;
    *) echo "build-keyring-deb: key must be .gpg or .asc: $KEY" >&2; exit 2 ;;
esac

# The payload is arch-independent data (public key + deb822 source), so
# the package is Architecture: all — arm64 systems need it as the trust
# root for trixie-sigmaos just as much as amd64.
ARCH="all"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "${STAGE}/DEBIAN" \
         "${STAGE}/usr/share/keyrings" \
         "${STAGE}/etc/apt/sources.list.d" \
         "${STAGE}/usr/share/doc/sigmaos-archive-keyring"

# Keyring payload: dearmor ASCII-armored input, copy binary as-is.
if [[ "$KEY" == *.asc ]]; then
    gpg --batch --yes --dearmor -o "${STAGE}/usr/share/keyrings/sigmaos-archive-keyring.gpg" "$KEY"
else
    install -m 644 "$KEY" "${STAGE}/usr/share/keyrings/sigmaos-archive-keyring.gpg"
fi

cat > "${STAGE}/etc/apt/sources.list.d/sigmaos-debian.sources" <<EOF
Types: deb
URIs: ${REPO_URL}
Suites: trixie-sigmaos trixie-sigmaos-security
Components: main
Signed-By: /usr/share/keyrings/sigmaos-archive-keyring.gpg
EOF

cat > "${STAGE}/usr/share/doc/sigmaos-archive-keyring/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: sigmaos-archive-keyring
Upstream-Contact: SigmaOS Contributors <sigmaos@users.noreply.github.com>
Source: https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb

Files: *
Copyright: 2026 SigmaOS Contributors
License: GPL-3.0-or-later
EOF

# The sources entry is administrator-editable configuration.
echo "/etc/apt/sources.list.d/sigmaos-debian.sources" > "${STAGE}/DEBIAN/conffiles"

# Deterministic build metadata: honour SOURCE_DATE_EPOCH; otherwise pin a
# fixed epoch so repeated builds of the same key/version stay byte-identical
# apart from the (already ephemeral, test-only) signing key payload.
EPOCH="${SOURCE_DATE_EPOCH:-1735689600}"
export SOURCE_DATE_EPOCH="$EPOCH"
CHANGELOG_DATE="$(date -u -d "@${EPOCH}" '+%a, %d %b %Y %H:%M:%S +0000')"

# changelog.Debian.gz — Debian policy changelog for the overlay package.
{
    printf '%s (%s) trixie-sigmaos; urgency=medium\n\n' "sigmaos-archive-keyring" "$VERSION"
    printf '  * Initial SigmaOS overlay packaging.\n\n'
    printf ' -- SigmaOS Contributors <sigmaos@users.noreply.github.com>  %s\n' \
        "$CHANGELOG_DATE"
} | gzip -9n > "${STAGE}/usr/share/doc/sigmaos-archive-keyring/changelog.Debian.gz"

cat > "${STAGE}/DEBIAN/control" <<EOF
Package: sigmaos-archive-keyring
Version: ${VERSION}
Architecture: ${ARCH}
Maintainer: SigmaOS Contributors <sigmaos@users.noreply.github.com>
Section: utils
Priority: optional
Description: SigmaOS Debian archive signing key and apt source
 Ships the SigmaOS trixie-sigmaos repository public key and a
 signed-by sources.list entry for apt.
EOF

mkdir -p "$OUT"
DEB="${OUT}/sigmaos-archive-keyring_${VERSION}_${ARCH}.deb"
# Normalize permissions for lintian (non-standard-dir/file-perm warnings).
find "$STAGE" -type d -exec chmod 0755 {} +
find "$STAGE" -type f -exec chmod 0644 {} +
find "$STAGE" -exec touch -d "@${EPOCH}" {} +
dpkg-deb --build -Zxz --root-owner-group "$STAGE" "$DEB" >/dev/null

# Reproducibility record: .buildinfo-style sidecar for the keyring package.
{
    printf 'Format: 1.0-SigmaOS\n'
    printf 'Source: SigmaOS-pkgs-deb\n'
    printf 'Binary: sigmaos-archive-keyring\n'
    printf 'Version: %s\n' "$VERSION"
    printf 'Architecture: %s\n' "$ARCH"
    printf 'Build-Date: %s\n' "$CHANGELOG_DATE"
    printf 'Build-Path: /build/SigmaOS-pkgs-deb\n'
    printf 'Checksums-Sha256:\n'
    printf ' %s %s sigmaos-archive-keyring_%s_%s.deb\n' \
        "$(sha256sum "$DEB" | awk '{print $1}')" "$(stat -c '%s' "$DEB")" "$VERSION" "$ARCH"
    printf 'Environment:\n'
    printf ' SOURCE_DATE_EPOCH=%s\n' "$EPOCH"
} > "${OUT}/sigmaos-archive-keyring_${VERSION}_${ARCH}.buildinfo"
echo "$DEB"
