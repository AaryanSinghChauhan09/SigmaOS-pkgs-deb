#!/usr/bin/env bash
# tests/overlay-pipeline.sh — end-to-end local check of the Phase-2
# overlay flow: component .deb -> keyring .deb -> publish-deb dry-run.
# Runs without reprepro; sibling SigmaOS-changelog is used when present.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLEET="$(cd "${ROOT}/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }

command -v dpkg-deb >/dev/null || { echo "SKIP: dpkg-deb not installed"; exit 0; }

DEBS=()

# 1. Generic fixture .deb.
PKGDIR="${TMP}/pkg"
mkdir -p "${PKGDIR}/DEBIAN" "${PKGDIR}/usr/bin"
printf 'Package: sigmaos-overlay-fixture\nVersion: 0.1.0-1\nArchitecture: amd64\nMaintainer: SigmaOS <sigmaos@localhost>\nDescription: pipeline fixture\n' \
    > "${PKGDIR}/DEBIAN/control"
echo '#!/bin/sh' > "${PKGDIR}/usr/bin/sigmaos-overlay-fixture"
chmod +x "${PKGDIR}/usr/bin/sigmaos-overlay-fixture"
FIXTURE="${TMP}/sigmaos-overlay-fixture_0.1.0-1_amd64.deb"
dpkg-deb --build --root-owner-group "$PKGDIR" "$FIXTURE" >/dev/null
DEBS+=("$FIXTURE")

# 2. Keyring .deb from an ephemeral public key.
if command -v gpg >/dev/null; then
    GNUPG="${TMP}/gnupg"
    mkdir -p "$GNUPG"; chmod 700 "$GNUPG"
    GNUPGHOME="$GNUPG" gpg --batch --pinentry-mode loopback --passphrase '' \
        --quick-generate-key 'overlay-test <ot@test>' ed25519 sign never 2>/dev/null
    FPR="$(GNUPGHOME="$GNUPG" gpg --batch --with-colons -k 'overlay-test <ot@test>' \
        | awk -F: '/^fpr/{print $10; exit}')"
    GNUPGHOME="$GNUPG" gpg --batch --export "$FPR" > "${TMP}/key.gpg"
    KEYRING_DEB="$(SIGMAOS_DEB_REPO_URL="https://deb.example.invalid/debian" \
        "${ROOT}/scripts/build-keyring-deb.sh" --output="${TMP}/kr" "${TMP}/key.gpg")"
    DEBS+=("$KEYRING_DEB")
fi

# 3. Real component .deb when the sibling checkout exists.
CHLOG="${FLEET}/SigmaOS-changelog"
if [[ -x "${CHLOG}/scripts/build-deb.sh" ]]; then
    CHLOG_DEB="$("${CHLOG}/scripts/build-deb.sh" --debug --output="${TMP}/changelog-dist" | tail -1)"
    [[ -f "$CHLOG_DEB" ]] || fail "changelog deb missing: $CHLOG_DEB"
    DEBS+=("$CHLOG_DEB")
fi

# Bash-tool components ship build-deb.sh too (Architecture: all).
for comp in SigmaOS-doctor SigmaOS-welcome; do
    if [[ -x "${FLEET}/${comp}/scripts/build-deb.sh" ]]; then
        comp_deb="$("${FLEET}/${comp}/scripts/build-deb.sh" --output="${TMP}/${comp}-dist" | tail -1)"
        [[ -f "$comp_deb" ]] || fail "$comp deb missing: $comp_deb"
        DEBS+=("$comp_deb")
    fi
done

# sigmaos-live-credentials is packaged by the ISO component.
LC_DEB_SCRIPT="${FLEET}/SigmaOS-ISO/scripts/build-live-credentials-deb.sh"
if [[ -x "$LC_DEB_SCRIPT" ]]; then
    lc_deb="$("$LC_DEB_SCRIPT" --output "${TMP}/live-credentials-debs" | awk '/^built:/{print $2; exit}')"
    [[ -f "$lc_deb" ]] || fail "live-credentials deb missing: $lc_deb"
    DEBS+=("$lc_deb")
fi

# 4. Publish dry-run must emit one reprepro line per deb.
REPO="${TMP}/repo"
OUT="$("${ROOT}/scripts/publish-deb.sh" --repo="$REPO" --dry-run "${DEBS[@]}")"
COUNT="$(grep -c 'includedeb trixie-sigmaos' <<<"$OUT" || true)"
[[ "$COUNT" == "${#DEBS[@]}" ]] \
    || fail "expected ${#DEBS[@]} reprepro lines, got $COUNT: $OUT"
grep -q '^Suite: trixie-sigmaos$' "${REPO}/conf/distributions" \
    || fail "distributions not rendered"

echo "PASS: overlay pipeline (${#DEBS[@]} debs) -> trixie-sigmaos dry-run"
