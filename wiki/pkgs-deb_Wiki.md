# SigmaOS-pkgs-deb Component Wiki

SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation

## Overview

SigmaOS-pkgs-deb is a SigmaOS component. **Kind:** component · **Category:** packaging

**Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`

**Depends on:** `SigmaOS-dget`

**License:** GPL-3.0-or-later · **Maturity:** beta

**Test evidence:** tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run

## Engineering principles

SigmaOS components follow fleet-wide rules: single responsibility,
fail-fast errors, secure defaults, SOLID/GRASP, DRY/KISS/YAGNI,
AAA + FIRST testing, SigmaOS identity only, GPL-3.0-or-later, and
`#![forbid(unsafe_code)]` outside kernel/driver modules.

## Development & verification

Run the build/test/lint gates before committing:

```sh
bash -n scripts/*.sh tests/*.sh
bash tests/publish-deb.sh
bash tests/build-keyring-deb.sh
bash tests/build-metapackage.sh
bash tests/build-suite-debs.sh
bash tests/overlay-pipeline.sh
```

See `AGENTS.md` and `COMPONENT.toml` for the full contract and agent rules.

## Roadmap

**Next milestone:** first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key

## See Also

- [Home](Home.md)
- [SigmaOS connector](https://github.com/AaryanSinghChauhan09/SigmaOS) — fleet registry and hub

---

*This page summarizes registry metadata; implementation details are established from the component repository's source, CI, and release evidence.*
