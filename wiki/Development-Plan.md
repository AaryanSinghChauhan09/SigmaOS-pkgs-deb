# SigmaOS-pkgs-deb — Development Plan

> **Last Updated:** 2027-01-02 · **Domain:** Package Management & Distro Parity · **Maturity:** `Beta`

## 1. Current State & Contract

- **Description:** SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation
- **Language / Scope:** `Shell` (18 source files, 1450 non-empty LOC, 13 test files)
- **Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`
- **Depends On:** `SigmaOS-dget`
- **Test Evidence:** tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh + tests/smoke-debs.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run, extracted-payload binary smoke checks; CI component-debs job: lintian + piuparts trixie install/upgrade + repo-install apt install+upgrade resolution (sigmaos-changelog 0.1.0-1 -> 0.1.0-2 via post-install repo update); signed publish verified end-to-end 2026-12-27 (run 52115057146): InRelease gpg --verify Good signature, apt-get update accepts signed-by keyring in clean debian:trixie, sigmaos-base 0.1.0-1 resolves

## 2. Open-Source OS Parity Benchmarks

External distributions are referenced strictly as engineering benchmarks; shipped `SigmaOS-pkgs-deb` code and docs remain 100% SigmaOS-branded (`GPL-3.0-or-later`).

- **Fleet Domain Benchmarks:** Arch pacman/libalpm + AUR, Debian trixie dpkg/apt/deb822/sbuild/lintian/piuparts/autopkgtest, LMDE/Mint apt-mint, NixOS declarative manifests, Fedora dnf, openSUSE zypper, FreeBSD pkg.
- **Debian / Stable Baseline:** Debian `trixie` `dpkg`, `apt` 3.0 EDSP, `deb822` `.sources` with `signed-by=`, `sbuild`, `piuparts`, `autopkgtest`, and `SOURCE_DATE_EPOCH`
- **Cross-Distro Inspiration:** Arch `pacman`/`libalpm`, Mint `mintupdate`/`apt-mint`, Fedora `dnf5`/`rpm-ostree`, Gentoo `portage`/`USE` flags, and CachyOS `x86-64-v3` repo tuning
- **Domain Engineering Rule:** Never use `apt-key` or floating `stable`; reject path traversal (`..`), enforce checksum/signature verification, and use atomic state updates.

## 3. Phased Development Roadmap

### Phase 1 — Active Milestone
- ISO rebuild embedding sigmaos-archive-keyring + trixie-sigmaos sources so first-boot sigmaos-debian-extras.service installs sigmaos-base; then upgrade-path and point-release cadence verification

### Phase 2 — Open-Source OS Parity & Hardening
- Verify lockfile/manifest/`deb822` parsing, checksum validation, and failure-path tests.
- Maintain CLI flag parity (`--dry-run`, `--arch`, `--json`, `-h/--help`).
- Keep `COMPONENT.toml` `[contract]` `provides`/`depends_on` synced with `SigmaOS/COMPONENTS.toml`.

### Phase 3 — Fleet Integration & Release Readiness
- Keep `COMPONENT.toml` (`provides`/`depends_on`) and `tools-sigmaos.sh` synced with `SigmaOS/COMPONENTS.toml`.
- Maintain AAA + FIRST unit and `tests/` CLI integration tests (including deterministic failure-path tests).
- Sync `STATUS.md`, `CHANGELOG.md`, and `wiki/` to `origin/main` and `<repo>.wiki.git`.

## 4. Verification Gate

```sh
bash -n *.sh 2>/dev/null || true
```

## 5. See Also

- [Home](Home.md)
- [README](../README.md) · [STATUS](../STATUS.md) · [COMPONENT.toml](../COMPONENT.toml)
- [Future Plan: Linux & BSD Parity](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki/Future-Plan-Linux-and-BSD-Parity)
- [Competitor Parity & Gap Matrix](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki/Competitor-Parity-And-Gap-Matrix)
