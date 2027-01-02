# SigmaOS-pkgs-deb — Gaps to Become a Complete Debian Linux Distribution Component

> **Component:** `SigmaOS-pkgs-deb` · **Language:** `shell` · **Declared Status:** `Beta`
> **Description:** SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation

## Current Debian-Track Readiness Snapshot

- **`.deb` Builder (`scripts/build-deb.sh` / `debian/control`):** Missing
- **Registered in `SigmaOS-pkgs-deb` (`trixie-sigmaos`):** No
- **`debian/` Packaging Metadata:** Missing
- **Tests (`tests/` or inline):** Present
- **CI Workflows (`.github/workflows/`):** Present
- **Wiki Staging (`wiki/Home.md`):** Present
- **Contract Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`
- **Contract Depends On:** `SigmaOS-dget`
- **Next Declared Milestone:** ISO rebuild embedding sigmaos-archive-keyring + trixie-sigmaos sources so first-boot sigmaos-debian-extras.service installs sigmaos-base; then upgrade-path and point-release cadence verification

## Gaps to Fill for Full Debian Distribution Parity

- [ ] **Debian `.deb` builder missing:** Add `scripts/build-deb.sh` (or `debian/control` + `debian/rules`) with `Architecture`, `Depends`, `Description`, `conffiles`, `changelog.Debian.gz`, DEP-5 `copyright`, and compressed manpage(s).
- [ ] **Missing `debian/` metadata:** Add `debian/changelog` and DEP-5 `debian/copyright` for reproducible `.deb` packaging.
- [ ] **Clean-room `piuparts` & `autopkgtest` (DEP-8):** Verify install -> upgrade -> purge lifecycle in a clean `debian:trixie` chroot (`piuparts`) and add `debian/tests/control` smoke tests.
- [ ] **Reproducible build & multiarch parity:** Verify deterministic output with pinned `SOURCE_DATE_EPOCH` and cross-build parity for both `amd64` and `arm64`.
- [ ] **Automated `piuparts` + `autopkgtest` CI gate:** Run full install/upgrade/purge `piuparts` and DEP-8 `autopkgtest` on every published `.deb` in CI.
- [ ] **Offline primary-key custody & `.buildinfo`:** Complete offline signing-key custody audit and publish `.buildinfo` + `diffoscope` reproducibility reports.

## References

- [SigmaOS Debian Edition & Packaging Guide](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki/Debian-Edition-And-Packaging-Guide)
- [SigmaOS Debian & Derivatives Gap Analysis](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki/Debian-And-Derivatives-Gap-Analysis)
- [SigmaOS-pkgs-deb Overlay](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb)
- [SigmaOS-ISO Live & Installer](https://github.com/AaryanSinghChauhan09/SigmaOS-ISO)
