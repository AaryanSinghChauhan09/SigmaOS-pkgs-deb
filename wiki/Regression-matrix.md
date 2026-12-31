# SigmaOS-pkgs-deb Regression Matrix

This matrix describes the repository's actual package and archive checks. It
does not claim byte-for-byte compatibility with Debian tools; this repository
does not maintain a CLI-flag differential suite.

| Gate | Workflow or script | Coverage and limits |
|---|---|---|
| CI wiring | [`ci.yml`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/.github/workflows/ci.yml), [`check-ci-sync.sh`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/tests/check-ci-sync.sh) | Checks that `tests/components.list` stays synchronized with the publish workflow's checkout and build lists. |
| Core package quality | [`ci.yml`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/.github/workflows/ci.yml) | Builds the core component package subset; runs payload smoke, lintian, piuparts install/upgrade, CLI smoke, and a `sigmaos-base` apt install/upgrade check. This job is not the full 98-package fleet sweep. |
| Full overlay build and install | [`publish-repo.yml`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/.github/workflows/publish-repo.yml) | Builds the registered component set, applies the lintian gate, assembles a flat apt repo, installs every built `sigmaos-*` package, and checks `dpkg --audit` and `apt-get check` before deployment. Signing and keyring steps depend on configured secrets. |
| Point-release install regression | [`point-release.yml`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/.github/workflows/point-release.yml), [`repo-install-all.sh`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/tests/repo-install-all.sh) | Runs weekly or by dispatch; builds packages listed in `tests/components.list` and installs the resulting set in a pinned or current Debian snapshot container. It checks package installation and co-installation, not Debian command output parity. |

The current inventory file contains 98 component builder entries. Publish run
[`53015641196`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/actions/runs/53015641196)
(2026-12-31) built and deployed the full set — 101 binary packages — to
`trixie-sigmaos` on Pages; the workflow's all-package apt install passed
before deployment, and the served `InRelease`/`Release.gpg` were verified
locally with `gpg --verify` against the `sigmaos-archive-keyring` deb shipped
in the same archive (key fingerprint `5D84 C58B A312 2A43 7E37 D03A 88FE 92B1
F887 1302`).

**arm64 content — resolved (2026-12-31):** `publish-repo.yml` now
cross-compiles every Rust component with `SIGMAOS_DEB_ARCH=arm64`
(`aarch64-linux-gnu` toolchain + rustup target) and feeds the results
through the same lintian gate and reprepro publish; the suite already
declared `Architectures: amd64 arm64`. Publish run `53030437441`
deployed **101 arm64 packages** (95 `Architecture: arm64` + 6 `all`),
including `sigmaos-base` — verified in the live `binary-arm64/Packages`
index and by ELF inspection (`e_machine=AArch64`). `sigmaos-archive-keyring`
is now `Architecture: all` so arm64 systems can install the trust root.
Per-component cross failures are reported in the job summary without
blocking the amd64 release gate. **Installed-system verification:**
`debian:trixie-slim` arm64 container (qemu) — `dpkg -i` keyring deb,
`signed-by` `apt-get update`, `apt-get install sigmaos-base` → 10
sigmaos packages installed, `apt-get check` clean (`ARM64_INSTALL_OK`).

**Pinned-snapshot co-install of the published set — PASSED
(2026-12-31):** `debian:trixie-slim` amd64 container with the Debian
archive pinned to snapshot `20261220T000000Z` (the same pin the ISO
ships), `sigmaos-archive-keyring` installed from the published pool,
`signed-by` `apt-get update` against `trixie-sigmaos`, then
`apt-get install` of **all 101 published `sigmaos-*` packages** —
`dpkg --audit` and `apt-get check` clean (`PINNED_SNAPSHOT_INSTALL_OK`).
This exercises the real published artifact end-to-end, complementing the
workflow's locally-built flat-repo check.

## See Also

- [Home](Home.md) — component overview and dated publication evidence
- [AGENTS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/AGENTS.md) — engineering rules
- [STATUS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/STATUS.md) — current state dashboard
