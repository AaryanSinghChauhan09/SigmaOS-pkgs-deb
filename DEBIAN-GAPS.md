# SigmaOS-pkgs-deb — Gaps to Become a Complete Debian Linux Distribution Component

> **Component:** `SigmaOS-pkgs-deb` · **Language:** `shell` · **Declared Status:** `Beta`
> **Description:** SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation

## Current Debian-Track Readiness Snapshot

- **Tests (`tests/` or inline):** Present
- **CI Workflows (`.github/workflows/`):** Present
- **Wiki Staging (`wiki/Home.md`):** Present
- **Contract Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`
- **Contract Depends On:** `SigmaOS-dget`
- **Next Declared Milestone:** ISO rebuild embedding sigmaos-archive-keyring + trixie-sigmaos sources so first-boot sigmaos-debian-extras.service installs sigmaos-base; then upgrade-path and point-release cadence verification

## Gaps to Fill for Full Debian Distribution Parity

- [x] **`autopkgtest` (DEP-8) smoke coverage:** CI installs every component `.deb` inside a pinned trixie container and smoke-runs each installed binary; `SigmaOS-piuparts` additionally ships `debian/tests/control` + offline `debian/tests/smoke` for real autopkgtest runs.
- [x] **Automated `piuparts` gate:** CI runs `piuparts --no-eatmydata -d trixie` per component `.deb` on the pinned trixie container (install/upgrade/purge lifecycle) alongside the flat-repo `apt-get install sigmaos-base` end-to-end step.
- [x] **Reproducible build + `.buildinfo` publication:** metapackage and keyring builders pin `SOURCE_DATE_EPOCH` (env override or fixed default), clamp staged mtimes, emit `.buildinfo` records, `publish-deb.sh` archives and checksum-validates them, and `tests/reproducibility-report.sh` proves byte-identical double builds in CI.
- [ ] **Multiarch parity:** cross-build component `.deb`s for `arm64` (`SIGMAOS_DEB_ARCH=arm64`) and diff payload manifests against `amd64` in CI.
- [ ] **Offline primary-key custody audit:** complete offline signing-key custody review for `SIGMAOS_DEB_SIGN_KEY` handling.

## References

- [SigmaOS Debian Edition & Packaging Guide](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki/Debian-Edition-And-Packaging-Guide)
- [SigmaOS Debian & Derivatives Gap Analysis](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki/Debian-And-Derivatives-Gap-Analysis)
- [SigmaOS-pkgs-deb Overlay](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb)
- [SigmaOS-ISO Live & Installer](https://github.com/AaryanSinghChauhan09/SigmaOS-ISO)
