#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# check-ci-sync.sh — drift guard between tests/components.list and
# .github/workflows/publish-repo.yml.
#
# Every component deb in components.list must have BOTH a `fleet/`
# checkout step AND an entry in the `for comp in ...` build loop in
# publish-repo.yml — otherwise workflow_dispatch publishes silently
# omit it (see sigmaos-pkgs-deb-maintenance skill). SigmaOS-ISO is the
# exception: its builder (build-live-credentials-deb.sh) is invoked
# separately for sigmaos-live-credentials.
#
# Usage: tests/check-ci-sync.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WF="${ROOT}/.github/workflows/publish-repo.yml"
LIST="${ROOT}/tests/components.list"

[[ -f "$WF" && -f "$LIST" ]] || { echo "check-ci-sync: missing $WF or $LIST" >&2; exit 1; }

fail=0
while IFS='|' read -r _pkg builder _rest; do
    [[ -z "${builder:-}" || "$builder" == \#* ]] && continue
    repo="$(dirname "$builder" | cut -d/ -f1)"
    if [[ "$repo" != "SigmaOS-ISO" ]]; then
        : # fleet checkout is components.list-driven (single clone step)
        # the build loop names bare repo dirs; extract the for-comp list
        loop_repos="$(sed -n '/for comp in/,/; do/p' "$WF" \
            | sed 's/[ \\;]/\n/g' | grep '^SigmaOS-')"
        grep -qx "$repo" <<< "$loop_repos" || {
            echo "FAIL: $repo missing from build loop in publish-repo.yml"; fail=1; }
    fi
done < "$LIST"

# fleet checkout must stay components.list-driven (single clone step)
grep -q 'tests/components.list' "$WF" && grep -q 'fleet/${repo}' "$WF" || {
    echo "FAIL: publish-repo.yml lost the components.list-driven fleet checkout"; fail=1; }

# live-credentials must keep its dedicated builder invocation
grep -q 'build-live-credentials-deb.sh' "$WF" || {
    echo "FAIL: publish-repo.yml lost the live-credentials builder step"; fail=1; }

if [[ "$fail" -eq 0 ]]; then
    echo "check-ci-sync: PASS — components.list and publish-repo.yml in sync"
fi
exit "$fail"
