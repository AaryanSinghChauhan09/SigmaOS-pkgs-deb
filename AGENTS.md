# AGENTS.md — SigmaOS-pkgs-deb

Machine-readable rules for AI agents working in this repository.

## Build & Test

```sh
bash -n scripts/*.sh tests/*.sh
bash tests/publish-deb.sh
bash tests/build-keyring-deb.sh
bash tests/build-metapackage.sh
bash tests/build-suite-debs.sh
bash tests/overlay-pipeline.sh
bash tests/check-ci-sync.sh  # components.list <-> publish-repo.yml drift guard
bash tests/smoke-debs.sh   # add --fleet-dir=DIR to include component debs
bash tests/repo-install.sh # flat-repo apt install sigmaos-base in trixie container (needs docker)
bash tests/repo-install-all.sh # flat-repo apt install ALL sigmaos-* pkgs in trixie container
#   SIGMAOS_TRIXIE_SNAPSHOT=YYYYMMDDTHHMMSSZ pins the archive to a snapshot.debian.org timestamp (point-release regression)
```

## Rules

- Single `main` branch; feature branches only for work needing tests,
  merged after tests pass.
- No hardcoded secrets — `SIGMAOS_DEB_SIGN_KEY` comes from the
  environment or a secret manager, never committed.
- GPL-3.0-or-later. SigmaOS identity only; no upstream project references.
- Docs live in the GitHub Wiki; keep `docs/` minimal staging content.
- Follow SOLID, DRY, KISS, YAGNI; fail-fast errors; secure defaults.
- Component manifest: `COMPONENT.toml`. Interconnect: `tools-sigmaos.sh`.
- `repo/dists/`, `repo/pool/`, and the rendered
  `repo/conf/distributions` are generated artifacts — never commit them.
- Publishing requires `reprepro` and a signing key in the local GPG
  keyring; CI/maintainers run real publishes, tests only use
  `--dry-run`.

## Repository Skill

- Read `.agents/skills/sigmaos-pkgs-deb-maintenance/SKILL.md` before
  changing scripts, repo layout, manifests, or documentation.
- Also load `~/.agents/skills/sigmaos-universal-component-maintenance/SKILL.md` (universal rules for all SigmaOS repos).
- Also load `~/.agents/skills/sigmaos-engineering-principles-extended/SKILL.md` (domain-specific rules).
- Also load `.agents/skills/sigmaos-debian-mint-parity/SKILL.md`, `.agents/skills/sigmaos-testing-and-verification/SKILL.md`, and `.agents/skills/sigmaos-docs-wiki-and-security/SKILL.md`.

## Debian / Mint Track (Stability & Packaging)

- [x] Signed .deb publish into trixie-sigmaos via SigmaOS-pkgs-deb/scripts/publish-deb.sh
- [ ] Installed-system verification on clean trixie: apt install sigmaos-pkgs-deb
- [ ] Output byte-identical to Debian reference implementation on trixie

Maintenance & R&D (Debian-like stability):

- Track Debian stable releases and backport safe semantics compatible with SigmaOS identity.
- Maintain a compatibility matrix: every flag/option vs. Debian reference behavior.
- Regression watch: run differential tests on every Debian point release in CI; record results in wiki/Regression-matrix.md.
