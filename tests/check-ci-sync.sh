#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# check-ci-sync.sh — drift guard between tests/components.list and
# .github/workflows/publish-repo.yml.
#
# The amd64 and arm64 component .deb build steps must be driven directly by
# tests/components.list (single source of truth), never by a stale literal
# repo list in the workflow — otherwise workflow_dispatch publishes silently
# omit newly registered components. SigmaOS-ISO is the exception: its
# builder (build-live-credentials-deb.sh) is invoked separately for
# sigmaos-live-credentials.
#
# Usage: tests/check-ci-sync.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WF="${ROOT}/.github/workflows/publish-repo.yml"
LIST="${ROOT}/tests/components.list"

[[ -f "$WF" && -f "$LIST" ]] || { echo "check-ci-sync: missing $WF or $LIST" >&2; exit 1; }

fail=0

# Both component build steps must iterate tests/components.list at runtime.
list_driven="$(grep -c 'done < tests/components.list' "$WF" || true)"
if [[ "$list_driven" -lt 2 ]]; then
    echo "FAIL: publish-repo.yml needs list-driven amd64+arm64 build loops (found ${list_driven})"; fail=1
fi

# A literal repo list in the workflow is drift by construction.
if grep -q 'for comp in SigmaOS-' "$WF"; then
    echo "FAIL: publish-repo.yml still carries a literal component build loop"; fail=1
fi

# Every non-ISO entry must keep a fleet checkout path the loop can resolve
# (builder lives under scripts/build-deb.sh in its component repo).
while IFS='|' read -r _pkg builder _rest; do
    [[ -z "${builder:-}" || "$builder" == \#* ]] && continue
    repo="$(dirname "$builder" | cut -d/ -f1)"
    [[ "$repo" == "SigmaOS-ISO" ]] && continue
    [[ "$builder" == "${repo}/scripts/build-deb.sh" ]] || {
        echo "FAIL: unexpected builder path for $repo: $builder"; fail=1; }
done < "$LIST"

# fleet checkout must stay components.list-driven (single clone step)
# the literal ${repo} below references workflow syntax on purpose
# shellcheck disable=SC2016
if ! grep -q 'tests/components.list' "$WF" || ! grep -q 'fleet/${repo}' "$WF"; then
    echo "FAIL: publish-repo.yml lost the components.list-driven fleet checkout"; fail=1
fi

# live-credentials must keep its dedicated builder invocation
grep -q 'build-live-credentials-deb.sh' "$WF" || {
    echo "FAIL: publish-repo.yml lost the live-credentials builder step"; fail=1; }

if [[ "$fail" -eq 0 ]]; then
    echo "check-ci-sync: PASS — components.list and publish-repo.yml in sync"
fi
exit "$fail"
