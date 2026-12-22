# SigmaOS-pkgs-deb — Status, Connections & AI Agent Rules

> **Last Inspected:** 2026-12-20 · **License:** `GPL-3.0-or-later` · **Maturity:** `beta`

## 1. Current Working Status

- **Description:** SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation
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
2. **Signing key custody** — generate an offline master key + CI signing
   subkey; document in wiki; `SIGMAOS_DEB_SIGN_KEY` must come from
   Actions secrets, never the repo. Until then publishes are unsigned
   (development only). The archive public key also goes into the
   `SIGMAOS_ARCHIVE_PUBKEY` secret so `sigmaos-archive-keyring` ships.
3. **First real publish** — `scripts/publish-deb.sh` the
   `trixie-sigmaos` + `trixie-sigmaos-security` suites (keyring deb,
   `sigmaos-base`, `sigmaos-desktop-xfce`, component debs built by each
   repo's `scripts/build-deb.sh` — all now lintian-clean: conffiles,
   GPL License-Reference, stripped ELF, max-compression changelog).
   Automation: `.github/workflows/publish-repo.yml` (manual dispatch)
   builds all debs, runs reprepro, and deploys `repo/` to GitHub Pages
   at `https://aaryansinghchauhan09.github.io/SigmaOS-pkgs-deb/` — the
   interim `SIGMAOS_DEB_REPO_URL` until `pkgs.sigmaos.org` exists.
   Unsigned until the secrets above are configured.
4. **Serve the repo** — GitHub Pages is live for this repo (workflow
   deploy); a custom domain (e.g. `pkgs.sigmaos.org/debian/`) can replace
   it later. Wire `SIGMAOS_DEB_REPO_URL` +
   `SIGMAOS_ARCHIVE_KEYRING` into `SigmaOS-ISO`'s
   `build_debian_live.sh` so the live/installed image carries
   `sigmaos-debian-trixie.sources` and `sigmaos-debian-extras.service`
   can `apt install sigmaos-base` on first boot.
5. **QA gates in CI** — add `lintian` (errors fail), `piuparts`
   install/upgrade, and `autopkgtest`-style smoke (`--help`, exit codes)
   jobs; the `lintian` job already exists in `ci.yml` — extend it to the
   full suite set once more component debs join the pipeline.
6. **Point-release cadence** — rebuild/retest suite debs within two
   weeks of each Debian `13.x` point release; never hold back Debian
   packages.

<!-- sigmaos-whats-next:begin -->

## What's next

- **Declared maturity:** `beta`
- **Next milestone:** first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key
- **Test evidence:** tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run
- Declared next milestone: first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key
- Harden edge cases, extend differential tests against the reference behavior, and wire the component into the ISO image / dependent suites.
- Agent entry points: `AGENTS.md` (rules), `STATUS.md` (current state + fleet connections), `COMPONENT.toml` (contract), `wiki/` (full docs).

<!-- sigmaos-whats-next:end -->
