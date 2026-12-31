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
were included in a published archive. The last documented successful signature
verification (`52115057146`) predates this inventory expansion. Publish run
`52801989403` passed the workflow's all-package install before deployment for
the earlier 55-package, 53-component set. Commit `2d9635c` subsequently added
45 builder entries; no later successful publish run for the 98-entry inventory
is documented in current local evidence. The 2026-12-31 gap-analysis update
reports `InRelease` and `Release.gpg` served from Pages but does not link a
signature check for the expanded inventory.

## See Also

- [Home](Home.md) — component overview and dated publication evidence
- [AGENTS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/AGENTS.md) — engineering rules
- [STATUS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/STATUS.md) — current state dashboard
