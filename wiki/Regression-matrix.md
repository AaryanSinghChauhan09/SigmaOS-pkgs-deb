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

**Known gap — arm64 content:** the archive indexes `Architectures: amd64
arm64`, but only the five `Architecture: all` packages (metapackages and pure
payloads) have arm64 entries; the ~94 compiled payloads are amd64-only.
`sigmaos-base` is therefore uninstallable on arm64 — its `Depends` names
amd64-only component packages absent from the arm64 index. Closing this
requires arm64 deb builds (cross or native) or per-arch metapackage variants;
until then treat arm64 as index-complete but content-stub.

## See Also

- [Home](Home.md) — component overview and dated publication evidence
- [AGENTS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/AGENTS.md) — engineering rules
- [STATUS.md](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/blob/main/STATUS.md) — current state dashboard
