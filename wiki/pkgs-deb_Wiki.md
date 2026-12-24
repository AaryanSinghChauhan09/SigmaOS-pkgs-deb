# SigmaOS-pkgs-deb Component Wiki

SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation

## Overview

SigmaOS-pkgs-deb is a SigmaOS component. **Kind:** component · **Category:** packaging

**Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`

**Depends on:** `SigmaOS-dget`

**License:** GPL-3.0-or-later · **Maturity:** beta

**Test evidence:** tests/publish-deb.sh + tests/build-keyring-deb.sh + tests/build-metapackage.sh + tests/build-suite-debs.sh + tests/overlay-pipeline.sh + tests/smoke-debs.sh: dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage/suite .debs, end-to-end trixie-sigmaos dry-run, extracted-payload binary smoke checks; CI `component-debs` job adds lintian + `piuparts -d trixie` install/upgrade for all component debs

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
bash tests/smoke-debs.sh            # optional --fleet-dir=DIR for component debs
```

CI additionally runs `lintian` on every built .deb and a
`piuparts -d trixie` install/upgrade pass inside a pinned
`debian:trixie-slim` container (the `component-debs` job in
`.github/workflows/ci.yml`).

See `AGENTS.md` and `COMPONENT.toml` for the full contract and agent rules.

## Maintainer runbook: signing keys & secrets

The publish pipeline is fully automated; the only manual step is GPG key
custody (offline master + CI subkey). Follow Debian archive practice:
the master key stays offline, CI gets a passphrase-less **signing
subkey** exported as a secret.

```sh
# 1. Offline master key (certify-only; keep on offline media)
gpg --full-generate-key          # RSA 4096, Certify only, no expiry

# 2. Add a signing subkey with NO passphrase (required for CI batch signing)
gpg --quick-add-key <MASTER_FPR> rsa4096 sign never
SUBKEY_FPR=$(gpg --with-colons --list-keys <MASTER_FPR> \
  | awk -F: '/^sub/{print $5; exit}')

# 3. Secrets for SigmaOS-pkgs-deb
#    SIGMAOS_DEB_GPG_KEY  (base64 armored secret key for CI import):
gpg --export-secret-keys --armor <MASTER_FPR> | base64 -w0
#    SIGMAOS_DEB_SIGN_KEY (subkey fingerprint):
echo "$SUBKEY_FPR"
#    SIGMAOS_ARCHIVE_PUBKEY (armored public key for the keyring .deb):
gpg --export --armor <MASTER_FPR>

# 4. Secrets for SigmaOS-ISO
#    SIGMAOS_ARCHIVE_KEYRING_B64 (binary .gpg keyring, base64):
gpg --export <MASTER_FPR> | base64 -w0
#    SIGMAOS_GPG_KEY_FILE (armored secret key for ISO detached signing):
gpg --export-secret-keys --armor <MASTER_FPR> | base64 -w0
```

Add the secrets with `gh secret set <NAME> --repo
AaryanSinghChauhan09/SigmaOS-pkgs-deb` (or `-R
AaryanSinghChauhan09/SigmaOS-ISO` for the ISO-side pair), then re-run
`publish-repo.yml` for a signed `trixie-sigmaos` publish and
`debian-live-build.yml` so the ISO ships `sigmaos-debian-trixie.sources`
+ `sigmaos-archive-keyring.gpg` + `sigmaos-debian-extras.service`.

## Roadmap

**Next milestone:** first signed trixie-sigmaos pool entries (sigmaos-base + sigmaos-desktop-xfce + tools + keyring .debs); release signing key

## See Also

- [Home](Home.md)
- [SigmaOS connector](https://github.com/AaryanSinghChauhan09/SigmaOS) — fleet registry and hub

---

*This page summarizes registry metadata; implementation details are established from the component repository's source, CI, and release evidence.*
