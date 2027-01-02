# SigmaOS-pkgs-deb — Status, Connections & AI Agent Rules

> **Last Inspected:** 2027-01-02 · **License:** `GPL-3.0-or-later` · **Maturity:** `beta`

## 1. Current Working Status

- **Description:** Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation
- **Category / Domain:** `packaging` (Package Management & Distro Parity)
- **Primary Language:** `Shell` · **Source Files:** 10 (591 non-empty LOC) · **Dedicated Test Files:** 5
- **Rust Safety Guard (`#![forbid(unsafe_code)]`):** N/A

## 2. Connections

- **Provides:** sigmaos-deb-repo, sigmaos-pkgs-deb
- **Depends On:** `SigmaOS-dget`

## 3. AI Agent Rules & Competitor Parity

- Read `.agents/skills/sigmaos-pkgs-deb-maintenance/SKILL.md` before making changes.
- **Comparable Open-Source OS Benchmarks:** Arch pacman/libalpm + AUR, Debian trixie dpkg/apt/deb822/sbuild/lintian/piuparts/autopkgtest, LMDE/Mint apt-mint, NixOS declarative manifests, Fedora dnf, openSUSE zypper, FreeBSD pkg.
- Follow SigmaOS engineering standards: no stubs, SigmaOS identity only, single `main` branch, zero hardcoded secrets, AAA + FIRST tests.

## 4. Readiness Roadmap (Debian-overlay release gates)

Verified locally 2026-12-20: all five `tests/*.sh` pass (`publish-deb.sh`
dry-run, keyring deb, metapackage deb, suite debs, overlay pipeline).

Verified locally 2027-01-02: reproducibility gate
`tests/reproducibility-report.sh` passes — every suite metapackage and the
same-key keyring package rebuild byte-identically, each `.buildinfo`
records the matching sha256 with a pinned `SOURCE_DATE_EPOCH`, and payload
listings are identical across builds; `publish-deb.sh` archives and
checksum-validates the sidecars (dry-run verified).

Remaining steps before the overlay is "ready to use" (ordered; each maps
to a Debian archive-process gate):

1. ~~**Host the repo on GitHub**~~ — **done 2026-12-21:** repo created and
   `main` pushed; CI runs on every push.
2. **Signing key custody** — **expanded signed publish verified 2026-12-31; offline
   primary-key custody still needs a separate audit.** The fleet signing
   identity `SigmaOS Repo Signing Key
   <sigmaos@sigmaos.local>` (RSA-4096, fingerprint
   `5D84C58BA3122A437E37D03A88FE92B1F8871302`, already the Arch-track
   pacman signing key) is configured in Actions as `SIGMAOS_DEB_GPG_KEY`, `SIGMAOS_DEB_SIGN_KEY`,
   `SIGMAOS_ARCHIVE_PUBKEY` here, plus `SIGMAOS_ARCHIVE_KEYRING_B64`
   and `SIGMAOS_GPG_KEY_FILE` on SigmaOS-ISO. `publish-repo.yml` run
   `52115057146` produced a **signed** `trixie-sigmaos` publish:
   `InRelease` verifies (`gpg --verify` → Good signature) and a clean
   `debian:trixie` container's `apt-get update` with
   `deb [signed-by=…]` accepts the repo and resolves
   `sigmaos-base 0.1.0-1`; the `sigmaos-archive-keyring` deb shipped
   in the same publish. Expanded publish run `53015641196` deployed 101
   binary package outputs; follow-up run `53030437441` deployed the full
   101-package set on amd64 and arm64. `sigmaos-base` installed cleanly in
   an arm64 trixie container. The pinned-snapshot co-install of all 101
   published packages passed on snapshot `20261220T000000Z` (2026-12-31).
   The served `InRelease` and `Release.gpg` verified with `gpg --verify`
   against the archive keyring.
   A previous Wiki runbook version used
   `gpg --export-secret-keys` for CI secrets, which can export the primary
   secret as well as subkeys. Audit the configured payloads offline and
   rotate CI secrets to `gpg --export-secret-subkeys` if the primary secret
   is present; the successful signature check does not establish key
   separation.
3. ~~**First real publish**~~ — **done 2026-12-22 (unsigned dev
   publish):** run `51041204229` published `sigmaos-base`,
   `sigmaos-desktop-xfce`, `sigmaos-changelog`, `sigmaos-doctor`,
   `sigmaos-welcome`, and `sigmaos-live-credentials` into
   `trixie-sigmaos` and deployed to GitHub Pages. Verified end-to-end:
   a clean `debian:trixie` container's `apt-get update` + `apt-cache
   policy` resolves candidates from the Pages URL. Publish automation:
   `.github/workflows/publish-repo.yml` (manual dispatch) builds all
   debs, runs reprepro, and deploys `repo/` to Pages at
   `https://aaryansinghchauhan09.github.io/SigmaOS-pkgs-deb/` — the
   interim `SIGMAOS_DEB_REPO_URL` until `pkgs.sigmaos.org` exists.
   Re-run the workflow after adding the signing secrets for a signed
   publish; ~~the `sigmaos-archive-keyring` deb ships once
   `SIGMAOS_ARCHIVE_PUBKEY` is set~~ — **both done 2026-12-27** (see
   item 2): run `52115057146` is the first signed publish and includes
   `sigmaos-archive-keyring 0.1.0-1`.
4. **Serve the repo** — **live on GitHub Pages** (workflow deploy,
   verified via apt). A custom domain (e.g. `pkgs.sigmaos.org/debian/`)
   can replace it later — update `SIGMAOS_DEB_REPO_URL` in both repos.
   `SigmaOS-ISO`'s `debian-live-build.yml` already forwards
   `SIGMAOS_DEB_REPO_URL` (repo variable, currently the Pages URL) and
   `SIGMAOS_ARCHIVE_KEYRING_B64` (secret) into the image build so
   `sigmaos-debian-trixie.sources` + `sigmaos-debian-extras.service`; the
   installed-system e2e confirmed first-boot package installation.
5. **QA gates in CI** — **done 2026-12-24:** `ci.yml` gained a
   `component-debs` job that builds all component .debs (changelog,
   doctor, welcome, live-credentials, plus the Mint-parity tools
   `sigmaos-mintupdate`/`sigmaos-mintsources`/`sigmaos-mintbackup`/
   `sigmaos-mintstick`), runs lintian on them, `tests/smoke-debs.sh`
   extracts every payload with `dpkg-deb -x` and smoke-runs the
   installed binaries (including a deterministic failure-path check on
   `sigmaos-live-password`), and a `piuparts -d trixie` install/upgrade
   pass inside a digest-pinned `debian:trixie-slim` container. The four
   Mint-parity debs are also listed in `sigmaos-base`'s `Depends` so
   `apt install sigmaos-base` pulls the full toolset.
   **End-to-end install verified 2026-12-24:** `tests/repo-install.sh`
   assembles all debs into a flat apt repo and runs
   `apt-get install sigmaos-base` inside a digest-pinned
   `debian:trixie-slim` container against the real trixie archive —
   all 9 sigmaos packages resolve and install, and every installed
   binary passes its smoke check (wired into the `component-debs`
   CI job). **Upgrade path verified 2026-12-27:** the same test now
   stages a bumped `sigmaos-changelog` deb in a second flat repo added
   post-install; `apt-get upgrade` pulls `0.1.0-1 → 0.1.0-2` with
   `dpkg --audit` and `apt-get check` clean — the mechanism
   `trixie-sigmaos` updates use on installed systems.
6. **Point-release cadence** — rebuild/retest suite debs within two
   weeks of each Debian `13.x` point release; never hold back Debian
   packages.

<!-- sigmaos-whats-next:begin -->

## What's next

- **Declared maturity:** `Beta`
- **Next milestone:** ISO rebuild embedding sigmaos-archive-keyring + trixie-sigmaos sources so first-boot sigmaos-debian-extras.service installs sigmaos-base; then upgrade-path and point-release cadence verification
- **Test evidence:** tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh + tests/smoke-debs.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run, extracted-payload binary smoke checks; CI component-debs job: lintian + piuparts trixie install/upgrade + repo-install apt install+upgrade resolution (sigmaos-changelog 0.1.0-1 -> 0.1.0-2 via post-install repo update); signed publish verified end-to-end 2026-12-27 (run 52115057146): InRelease gpg --verify Good signature, apt-get update accepts signed-by keyring in clean debian:trixie, sigmaos-base 0.1.0-1 resolves
- Declared next milestone: ISO rebuild embedding sigmaos-archive-keyring + trixie-sigmaos sources so first-boot sigmaos-debian-extras.service installs sigmaos-base; then upgrade-path and point-release cadence verification
- Harden edge cases, extend differential tests against the reference behavior, and wire the component into the ISO image / dependent suites.
- Agent entry points: `AGENTS.md` (rules), `STATUS.md` (current state + fleet connections), `COMPONENT.toml` (contract), `wiki/` (full docs).

<!-- sigmaos-whats-next:end -->
