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

The signing setup was first verified on 2026-12-27 in run
[`52115057146`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/actions/runs/52115057146).
The commands below are for initial provisioning or deliberate rotation, not
routine publishes. CI should receive the passphrase-less signing subkey while
the primary key stays offline.

**Use `--export-secret-subkeys` for CI secrets.** A previous version of this
runbook used `--export-secret-keys`, which can include the primary secret.
The Wiki cannot establish what is currently stored in Actions; verify the
existing secrets from an offline maintainer workstation before claiming that
the primary key stayed offline or replacing any configured secret.

```sh
# 1. Offline master key (certify-only; keep on offline media)
gpg --full-generate-key          # RSA 4096, Certify only, no expiry

# 2. Add a signing subkey with NO passphrase (required for CI batch signing)
gpg --quick-add-key <MASTER_FPR> rsa4096 sign never
SUBKEY_ID=$(gpg --with-colons --list-keys <MASTER_FPR> \
  | awk -F: '$1 == "sub" {print $5; exit}')

# 3. Secrets for SigmaOS-pkgs-deb
#    SIGMAOS_DEB_GPG_KEY  (base64 armored secret key for CI import):
gpg --export-secret-subkeys --armor <MASTER_FPR> | base64 -w0
#    SIGMAOS_DEB_SIGN_KEY (subkey fingerprint):
echo "$SUBKEY_ID"
#    SIGMAOS_ARCHIVE_PUBKEY (armored public key for the keyring .deb):
gpg --export --armor <MASTER_FPR>

# 4. Secrets for SigmaOS-ISO
#    SIGMAOS_ARCHIVE_KEYRING_B64 (binary .gpg keyring, base64):
gpg --export <MASTER_FPR> | base64 -w0
#    SIGMAOS_GPG_KEY_FILE (armored secret key for ISO detached signing):
gpg --export-secret-subkeys --armor <MASTER_FPR> | base64 -w0
```

`SIGMAOS_DEB_SIGN_KEY` accepts a GPG key ID or fingerprint; `SUBKEY_ID`
above is the signing subkey's key ID. The secret values are configured in
Actions according to `STATUS.md`. For routine publishing, use the workflow
with the existing key and verify the resulting `InRelease`. Expanded publish
run [`53015641196`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/actions/runs/53015641196)
(2026-12-31) deployed 101 binary package outputs from the 98-entry builder
inventory. Follow-up run [`53030437441`](https://github.com/AaryanSinghChauhan09/SigmaOS-pkgs-deb/actions/runs/53030437441)
cross-built every component for arm64 — the archive now serves the full
101-package set on amd64 and arm64, and `sigmaos-base` installed cleanly on
an arm64 trixie container. The workflow apt-installed every built
package before deployment; the served `InRelease` and `Release.gpg` verified
with `gpg --verify` against `sigmaos-archive-keyring`. The pinned-snapshot
co-install of the full published set **passed 2026-12-31** (all 101 packages
on snapshot `20261220T000000Z`). Signature verification does not
establish that CI lacks the offline primary secret; audit existing secret
payloads separately before claiming key separation.

## Roadmap

**Next milestone:** complete the offline primary-key custody audit and keep
the full-set pinned-snapshot co-install in the scheduled release checks. The
98-entry builder inventory now publishes 101 packages per architecture;
arm64 package installation and full pinned-snapshot co-install passed on
2026-12-31.

## See Also

- [Home](Home.md)
- [SigmaOS connector](https://github.com/AaryanSinghChauhan09/SigmaOS) — fleet registry and hub

---

*This page summarizes registry metadata; implementation details are established from the component repository's source, CI, and release evidence.*
