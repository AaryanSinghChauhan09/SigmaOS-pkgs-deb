# SigmaOS-pkgs-deb — Status, Connections & AI Agent Rules

> **Last Inspected:** 2026-12-20 · **License:** `GPL-3.0-or-later` · **Maturity:** `beta`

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

Remaining steps before the overlay is "ready to use" (ordered; each maps
to a Debian archive-process gate):

1. ~~**Host the repo on GitHub**~~ — **done 2026-12-21:** repo created and
   `main` pushed; CI runs on every push.
2. **Signing key custody** — generate an offline master key + passphrase-less
   CI signing subkey; exact export/`gh secret set` commands are in
   `wiki/pkgs-deb_Wiki.md` "Maintainer runbook". Secrets:
   `SIGMAOS_DEB_GPG_KEY` (base64 armored secret key — imported into an
   ephemeral GNUPGHOME by `publish-repo.yml`), `SIGMAOS_DEB_SIGN_KEY`
   (subkey fingerprint), `SIGMAOS_ARCHIVE_PUBKEY` (armored public key for
   the `sigmaos-archive-keyring` deb), plus `SIGMAOS_ARCHIVE_KEYRING_B64`
   and `SIGMAOS_GPG_KEY_FILE` on SigmaOS-ISO. Until then publishes are
   unsigned (development only).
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
   publish; the `sigmaos-archive-keyring` deb ships once
   `SIGMAOS_ARCHIVE_PUBKEY` is set.
4. **Serve the repo** — **live on GitHub Pages** (workflow deploy,
   verified via apt). A custom domain (e.g. `pkgs.sigmaos.org/debian/`)
   can replace it later — update `SIGMAOS_DEB_REPO_URL` in both repos.
   `SigmaOS-ISO`'s `debian-live-build.yml` already forwards
   `SIGMAOS_DEB_REPO_URL` (repo variable, currently the Pages URL) and
   `SIGMAOS_ARCHIVE_KEYRING_B64` (secret) into the image build so
   `sigmaos-debian-trixie.sources` + `sigmaos-debian-extras.service`
   activate once the keyring secret exists.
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
   CI job).
6. **Point-release cadence** — rebuild/retest suite debs within two
   weeks of each Debian `13.x` point release; never hold back Debian
   packages.

<!-- sigmaos-whats-next:begin -->

## What's next

- **Declared maturity:** `Beta`
- **Next milestone:** first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key
- **Test evidence:** tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh + tests/smoke-debs.sh + tests/repo-install.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run, extracted-payload smoke, and a real `apt install sigmaos-base` resolution+install+binary-smoke pass in a trixie container
- Declared next milestone: first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key
- Harden edge cases, extend differential tests against the reference behavior, and wire the component into the ISO image / dependent suites.
- Agent entry points: `AGENTS.md` (rules), `STATUS.md` (current state + fleet connections), `COMPONENT.toml` (contract), `wiki/` (full docs).

<!-- sigmaos-whats-next:end -->
