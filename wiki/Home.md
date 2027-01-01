# SigmaOS-pkgs-deb

SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation

**Status:** Beta · shell · GPL-3.0-or-later

## Component Contract

- **Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`
- **Depends on:** `SigmaOS-dget`
- **Test evidence:** `tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh + tests/smoke-debs.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run, extracted-payload binary smoke checks; CI component-debs job: lintian + piuparts trixie install/upgrade + repo-install apt install+upgrade resolution (sigmaos-changelog 0.1.0-1 -> 0.1.0-2 via post-install repo update); signed publish verified end-to-end 2026-12-27 (run 52115057146): InRelease gpg --verify Good signature, apt-get update accepts signed-by keyring in clean debian:trixie, sigmaos-base 0.1.0-1 resolves`
- **Next milestone:** ISO rebuild embedding sigmaos-archive-keyring + trixie-sigmaos sources so first-boot sigmaos-debian-extras.service installs sigmaos-base; then upgrade-path and point-release cadence verification

## Overview

Debian binary overlay repository tooling for SigmaOS. Packages built by
SigmaOS component repos (starting with `sigmaos-changelog`) are published
into a `trixie-sigmaos` reprepro suite that Debian trixie systems consume
as an additional apt source.

## Layout

- `repo/conf/distributions.in` — reprepro suite template
  (`trixie-sigmaos`, `main` component, `amd64`/`arm64`)
- `scripts/publish-deb.sh` — validate `.deb` files with `dpkg-deb`,
  render `distributions` (optional `SignWith:` from
  `SIGMAOS_DEB_SIGN_KEY`), and run `reprepro includedeb`
- `scripts/build-keyring-deb.sh` — pack a SigmaOS archive public key
  into a `sigmaos-archive-keyring` `.deb` (keyring + `signed-by`
  sources.list entry); requires `SIGMAOS_DEB_REPO_URL`
- `scripts/build-metapackage.sh` — pack composition metapackages
  (e.g. `sigmaos-base`) with explicit `Depends:`/`Recommends:` lists
- `scripts/build-suite-debs.sh` + `packages/*.env` — build every
  composition metapackage (`sigmaos-base`, `sigmaos-desktop-xfce`)
- `tests/publish-deb.sh`, `tests/build-keyring-deb.sh`,
  `tests/build-metapackage.sh`, `tests/build-suite-debs.sh`,
  `tests/overlay-pipeline.sh` — test suites

## Usage

```sh
# Validate and preview (no reprepro needed):
scripts/publish-deb.sh --dry-run path/to/package.deb

# Real publish (requires sigmaos-reprepro or reprepro on PATH;
# signing key must already be in the local keyring):
SIGMAOS_DEB_SIGN_KEY=<keyid> scripts/publish-deb.sh path/to/package.deb

# Publish a security update to the trixie-sigmaos-security suite:
scripts/publish-deb.sh --suite=trixie-sigmaos-security path/to/package.deb
```

`publish-deb.sh` prefers `sigmaos-reprepro` (the SigmaOS component,
which implements `includedeb` pool copy + Packages index regeneration)
and falls back to the system `reprepro`. Both are invoked as
`<bin> -b <repo> includedeb trixie-sigmaos <deb>`.

Generated repo output lands in `repo/dists/` and `repo/pool/` and is
served over HTTPS by the release pipeline.

Example metapackage:

```sh
scripts/build-metapackage.sh --package=sigmaos-base \
  --depends="sigmaos-changelog, sigmaos-doctor, sigmaos-welcome, apt-listchanges, unattended-upgrades, needrestart" \
  --output=dist

# Or build the whole suite (sigmaos-base + sigmaos-desktop-xfce):
scripts/build-suite-debs.sh --output=dist
```

## What's next

- Declared next milestone: first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key
- Harden edge cases, extend differential tests against the reference behavior, and wire the component into the ISO image / dependent suites.
- Agent entry points: `AGENTS.md` (rules), `STATUS.md` (current state + fleet connections), `COMPONENT.toml` (contract), `wiki/` (full docs).

## See Also

- SigmaOS-dget — Debian source fetcher used to obtain upstream sources
- SigmaOS-changelog — first component targeted for `.deb` packaging

## Depends on

- [SigmaOS-dget](https://github.com/AaryanSinghChauhan09/SigmaOS-dget) — dget-compatible Debian source fetcher: package-spec parsing (.dsc/.changes/URL/pkg=version), Files: field extraction, Sources-index resolution, ordered download URLs, curl/wget download mode

## Links

- [Repository](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb)
- [README](../README.md) · [AGENTS](../AGENTS.md) · [COMPONENT.toml](../COMPONENT.toml)
- [SigmaOS Fleet Registry](https://github.com/AaryanSinghChauhan09/SigmaOS)
- [SigmaOS Documentation](https://github.com/AaryanSinghChauhan09/SigmaOS/wiki)
