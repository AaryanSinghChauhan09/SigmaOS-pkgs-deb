---
name: sigmaos-pkgs-deb-maintenance
description: "Maintain SigmaOS-pkgs-deb (packaging): reprepro trixie-sigmaos overlay repo — distributions template, publish-deb.sh validation/render/publish, dry-run testing without reprepro"
---

# SigmaOS-pkgs-deb Maintenance Skill

Use this skill whenever modifying `SigmaOS-pkgs-deb` scripts, repo
layout, manifests, or documentation.

## 1. Current Component Status

- **Component:** `SigmaOS-pkgs-deb` · **Version:** `0.1.0` · **Category:** `packaging` · **Maturity:** `beta`
- **Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb` · **Depends On:** `SigmaOS-dget`
- **Test Evidence:** all `tests/*.sh` green — dpkg-deb fixtures, dry-run plan, distributions rendering, keyring/metapackage .debs, end-to-end trixie-sigmaos dry-run
- **Next Milestone:** first signed `trixie-sigmaos` pool entries (`sigmaos-changelog` + `sigmaos-archive-keyring` .debs); release signing key

## 2. Source of Truth

- `COMPONENT.toml`: component contract (`provides`, `depends_on`), maturity.
- `repo/conf/distributions.in`: reprepro suite template — the only
  place suite/component/architecture policy lives.
- `scripts/publish-deb.sh`: validation → render → `reprepro includedeb`.
- `tests/publish-deb.sh`: the verification gate.

## 3. Domain Rules

- Never commit `repo/dists/`, `repo/pool/`, or rendered
  `repo/conf/distributions` — generated artifacts only.
- `SIGMAOS_DEB_SIGN_KEY` is environment-only; never hardcode a key ID.
- Every `.deb` must pass `dpkg-deb --field` validation and carry an
  allowed architecture (`amd64`, `arm64`, `all`) before publish.
- Tests must run without `reprepro` — use `--dry-run` only.
- SigmaOS identity only; GPL-3.0-or-later; no upstream project names.

## 4. Mandatory Verification Gate

```sh
bash -n scripts/*.sh tests/*.sh
bash tests/publish-deb.sh
bash tests/build-keyring-deb.sh
bash tests/build-metapackage.sh
bash tests/build-suite-debs.sh
bash tests/overlay-pipeline.sh
```
