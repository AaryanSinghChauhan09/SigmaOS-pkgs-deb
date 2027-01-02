# Changelog

## Unreleased

### Added

- overlay registration for `sigmaos-wireshark` (`tests/components.list` entry plus `sigmaos-desktop-xfce` recommends) backed by the new locally implemented component repository `SigmaOS-wireshark` — offline pcap/pcapng analyzer with reproducible `.deb` packaging and DEP-8 smoke (2027-01-02)
- reproducibility gate `tests/reproducibility-report.sh`: double-builds every suite metapackage (and the keyring package with one fixed key), asserts byte-identical `.deb`s, validates each `.buildinfo` checksum + pinned `SOURCE_DATE_EPOCH`, and diffs payload listings (diffoscope-style) across builds (2027-01-02)
- `.buildinfo` records emitted next to every built `.deb` by `build-metapackage.sh` and `build-keyring-deb.sh` (2027-01-02)
- `publish-deb.sh` archives matching `.buildinfo` sidecars under `repo/buildinfo/<suite>/` and fails closed on checksum mismatches (2027-01-02)

- trixie-sigmaos-security suite + publish --suite override (2026-12-20, `e027f9b`)
- publish via sigmaos-reprepro with system-reprepro fallback (2026-12-19, `0c5cddb`)
- suite metapackages sigmaos-base + sigmaos-desktop-xfce (2026-12-19, `a17d888`)
- generic metapackage .deb builder (sigmaos-base) (2026-12-19, `59eeb25`)
- build sigmaos-archive-keyring .deb for apt consumers (2026-12-19, `87f79e9`)
- scaffold SigmaOS Debian .deb overlay repository (2026-12-19, `e48ec3d`)

### Fixed

- satisfy lintian on metapackages (2026-12-21, `b1b783c`)
