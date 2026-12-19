#!/usr/bin/env bash
# tests/publish-deb.sh — verify publish-deb.sh dry-run plan, deb
# validation, and distributions rendering without reprepro.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PUBLISH="${ROOT}/scripts/publish-deb.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }

# --- fixture .deb via dpkg-deb ---
PKGDIR="${TMP}/pkg"
mkdir -p "${PKGDIR}/DEBIAN" "${PKGDIR}/usr/share/sigmaos-pkgs-deb-test"
cat > "${PKGDIR}/DEBIAN/control" <<'EOF'
Package: sigmaos-pkgs-deb-test
Version: 0.1.0-1
Architecture: amd64
Maintainer: SigmaOS <sigmaos@localhost>
Description: publish-deb test fixture
EOF
echo hello > "${PKGDIR}/usr/share/sigmaos-pkgs-deb-test/hello.txt"
DEB="${TMP}/sigmaos-pkgs-deb-test_0.1.0-1_amd64.deb"
dpkg-deb --build --root-owner-group "$PKGDIR" "$DEB" >/dev/null
[[ -f "$DEB" ]] || fail "fixture deb not built"

REPO="${TMP}/repo"

# --- dry-run emits reprepro plan ---
out="$("$PUBLISH" --repo="$REPO" --dry-run "$DEB")"
grep -q "reprepro -b ${REPO} includedeb trixie-sigmaos ${DEB}" <<<"$out" \
    || fail "dry-run plan missing reprepro command: $out"

# --- distributions rendered, unsigned without key ---
grep -q '^Suite: trixie-sigmaos$' "${REPO}/conf/distributions" \
    || fail "distributions missing Suite"
grep -q '^Codename: trixie-sigmaos$' "${REPO}/conf/distributions" \
    || fail "distributions missing Codename"
if grep -q '^SignWith:' "${REPO}/conf/distributions"; then
    fail "SignWith present without SIGMAOS_DEB_SIGN_KEY"
fi

# --- signing key renders SignWith ---
SIGMAOS_DEB_SIGN_KEY="TESTKEY123" "$PUBLISH" --repo="$REPO" --dry-run "$DEB" >/dev/null
grep -q '^SignWith: TESTKEY123$' "${REPO}/conf/distributions" \
    || fail "SignWith not rendered from SIGMAOS_DEB_SIGN_KEY"

# --- --suite override targets the security suite ---
out="$("$PUBLISH" --repo="$REPO" --suite=trixie-sigmaos-security --dry-run "$DEB")"
grep -q "includedeb trixie-sigmaos-security ${DEB}" <<<"$out" \
    || fail "--suite override missing from dry-run plan: $out"
out="$(SIGMAOS_DEB_SUITE=trixie-sigmaos-security "$PUBLISH" --repo="$REPO" --dry-run "$DEB")"
grep -q "includedeb trixie-sigmaos-security ${DEB}" <<<"$out" \
    || fail "SIGMAOS_DEB_SUITE env not honored: $out"
if "$PUBLISH" --repo="$REPO" --suite='Bad Suite!' --dry-run "$DEB" 2>/dev/null; then
    fail "invalid suite name accepted"
fi

# --- rejects non-.deb argument ---
if "$PUBLISH" --repo="$REPO" --dry-run "${TMP}/not-a-deb.txt" 2>/dev/null; then
    fail "non-.deb argument accepted"
fi

# --- rejects missing file ---
if "$PUBLISH" --repo="$REPO" --dry-run "${TMP}/missing.deb" 2>/dev/null; then
    fail "missing .deb accepted"
fi

# --- rejects corrupt .deb ---
echo junk > "${TMP}/corrupt.deb"
if "$PUBLISH" --repo="$REPO" --dry-run "${TMP}/corrupt.deb" 2>/dev/null; then
    fail "corrupt .deb accepted"
fi

echo "PASS: publish-deb.sh dry-run, validation, and distributions rendering"
