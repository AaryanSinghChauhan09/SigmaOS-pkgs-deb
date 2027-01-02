#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# verify-deb-policy.sh — Debian Policy (§12.1, §12.7, §10.7) & conffile
# structural verifier for built .deb packages in trixie-sigmaos.
#
# Validates:
#   1. Required control fields (Package, Version, Architecture, Maintainer, Description)
#   2. /usr/share/doc/<pkg>/copyright and changelog(.Debian).gz presence
#   3. Every /usr/bin/* or /usr/sbin/* binary has a compressed manpage in /usr/share/man/
#   4. Every /etc/* file in the payload is declared in DEBIAN/conffiles
#
# Usage: verify-deb-policy.sh [deb ...]
#   With no args, builds and verifies suite metapackages, keyring deb,
#   and available core local component debs (doctor, welcome, timeshift).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLEET="$(cd "${ROOT}/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

DEBS=("$@")
if [[ "${#DEBS[@]}" -eq 0 ]]; then
    "${ROOT}/scripts/build-suite-debs.sh" --output "$WORK" >/dev/null
    if command -v gpg >/dev/null 2>&1; then
        GNUPGHOME="${WORK}/gnupg"
        mkdir -p "$GNUPGHOME"
        chmod 700 "$GNUPGHOME"
        export GNUPGHOME
        gpg --batch --pinentry-mode loopback --passphrase '' \
            --quick-generate-key 'policy-test <pt@test>' ed25519 sign never 2>/dev/null
        FPR="$(gpg --batch --with-colons -k 'policy-test <pt@test>' | awk -F: '/^fpr/{print $10; exit}')"
        gpg --batch --export "$FPR" > "${WORK}/key.gpg"
        SIGMAOS_DEB_REPO_URL="https://deb.example.invalid/debian" \
            "${ROOT}/scripts/build-keyring-deb.sh" --output "$WORK" "${WORK}/key.gpg" >/dev/null
    fi
    for comp in SigmaOS-doctor SigmaOS-welcome SigmaOS-timeshift; do
        builder="${FLEET}/${comp}/scripts/build-deb.sh"
        if [[ -x "$builder" ]]; then
            (cd "${FLEET}/${comp}" && bash scripts/build-deb.sh --output "$WORK" >/dev/null)
        fi
    done
    mapfile -t DEBS < <(find "$WORK" -maxdepth 1 -name '*.deb' | sort)
fi

[[ "${#DEBS[@]}" -gt 0 ]] || { echo "FAIL: no .deb files to verify" >&2; exit 1; }

fail=0
for deb in "${DEBS[@]}"; do
    pkg="$(dpkg-deb --field "$deb" Package)"
    for field in Package Version Architecture Maintainer Description; do
        val="$(dpkg-deb --field "$deb" "$field" || true)"
        if [[ -z "$val" ]]; then
            echo "FAIL [$pkg]: missing control field $field" >&2
            fail=1
        fi
    done

    contents="$(dpkg-deb -c "$deb")"
    grep -qE "\./usr/share/doc/${pkg}/copyright$" <<< "$contents" || {
        echo "FAIL [$pkg]: missing /usr/share/doc/${pkg}/copyright" >&2; fail=1; }
    grep -qE "\./usr/share/doc/${pkg}/changelog(\.Debian)?\.gz$" <<< "$contents" || {
        echo "FAIL [$pkg]: missing compressed changelog under /usr/share/doc/${pkg}/" >&2; fail=1; }

    while IFS= read -r binpath; do
        [[ -z "$binpath" ]] && continue
        bname="$(basename "$binpath")"
        grep -qE "\./usr/share/man/man[18]/${bname}\.[18]\.gz$" <<< "$contents" || {
            echo "FAIL [$pkg]: binary $bname missing compressed manpage" >&2; fail=1; }
    done < <(awk '{print $NF}' <<< "$contents" | grep -E '^\./usr/(local/)?(s?bin)/[^/]+$' || true)

    etc_files="$(awk '{print $NF}' <<< "$contents" | grep -E '^\./etc/.*[^/]$' | sed 's/^\.//' || true)"
    if [[ -n "$etc_files" ]]; then
        cdir="${WORK}/ctrl-${pkg}"
        mkdir -p "$cdir"
        dpkg-deb -e "$deb" "$cdir"
        if [[ ! -f "${cdir}/conffiles" ]]; then
            echo "FAIL [$pkg]: ships /etc files without DEBIAN/conffiles" >&2
            fail=1
        else
            while IFS= read -r ef; do
                [[ -z "$ef" ]] && continue
                grep -qx "$ef" "${cdir}/conffiles" || {
                    echo "FAIL [$pkg]: $ef missing from DEBIAN/conffiles" >&2; fail=1; }
            done <<< "$etc_files"
        fi
    fi
    echo "  ok $pkg"
done

if [[ "$fail" -eq 0 ]]; then
    echo "verify-deb-policy: PASS (${#DEBS[@]} .deb packages compliant)"
fi
exit "$fail"
