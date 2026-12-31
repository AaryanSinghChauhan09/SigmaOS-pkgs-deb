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

The current inventory file contains 98 component builder entries. That count
describes registered build inputs; it does not by itself prove that 98 packages
were included in the last published signed archive. The most recent signed
publish recorded in [Home](Home.md) predates this inventory expansion.

## See Also

- [Home](Home.md) — component overview and dated publication evidence
- [AGENTS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/AGENTS.md) — engineering rules
- [STATUS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/STATUS.md) — current state dashboard
