---
name: sigmaos-pkgs-deb-maintenance
description: Maintenance rules, current status, competitor gap analysis, and verification gates for SigmaOS-pkgs-deb.
---

# SigmaOS-pkgs-deb — Component Maintenance Skill

Use this skill whenever modifying `SigmaOS-pkgs-deb` code, tests, manifests, or documentation.

## 1. Component Identity

| Field | Value |
|-------|-------|
| **Name** | `SigmaOS-pkgs-deb` |
| **Kebab** | `pkgs-deb` |
| **Description** | SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation |
| **Version** | 0.1.0 |
| **Kind** | component |
| **Category** | packaging |
| **Language** | unknown |
| **License** | GPL-3.0-or-later |
| **Tier** | Not declared in COMPONENT.toml |
| **Provides** | "sigmaos-deb-repo", "sigmaos-pkgs-deb" |
| **Depends on** | "SigmaOS-dget" |

## 2. Current Status

- **Working State:** Implemented & CI-gated (`ci.yml` + `publish-repo.yml`) — see `STATUS.md`
- **Maturity:** beta
- **Test Evidence:** Shellcheck, `publish-deb`, `build-keyring-deb`, `build-metapackage`, `build-suite-debs`, `smoke-debs`, `repo-install`, `lintian`, `piuparts`, and `autopkgtest` CLI smoke in pinned `trixie` container
- **Next Milestone:** Provision offline/CI GPG signing custody for `trixie-sigmaos` `InRelease`
- **CI Workflows:** `.github/workflows/ci.yml`, `.github/workflows/publish-repo.yml`
- **Git State:** `main`; clean, pushed

## 3. Rules & Guidelines

### 3.1 Non-Negotiable Directives (all SigmaOS repos)

- **SigmaOS Identity Only:** No upstream distro names, trademarks, or project references in shipped code, CLI output, comments, or UI strings. Internal skills and gap matrices may name competitors for benchmarking only.
- **No Demo, No Stub:** Every scaffold, `todo!()`, `unimplemented!()`, or dummy output must be real, tested, production-ready code before the work is considered done.
- **No Unsafe Code:** Rust crates enforce `#![forbid(unsafe_code)]` at the crate root. Exceptions only for kernel/driver/FFI crates with explicit, justified, reviewed `unsafe` blocks.
- **GPL-3.0-or-later:** All SigmaOS components carry `GPL-3.0-or-later`. Never introduce an incompatible license or strip license headers.
- **Zero Hardcoded Secrets:** No API keys, tokens, passwords, or private keys in source, configuration files, or logs. Use environment variables or `SigmaOS-secret-manager`.

### 3.2 Component-Specific Rules

### Debian Overlay & Engineering Principles
- **Suite Pinning & `deb822`:** Target pinned `trixie-sigmaos` / `trixie-sigmaos-security`; never use floating `stable` or deprecated `apt-key` (always `signed-by=/usr/share/keyrings/sigmaos-archive-keyring.gpg`).
- **Mandatory QA Gates:** Enforce `lintian` (errors fail), `piuparts` (clean install/upgrade/purge), and `autopkgtest` CLI smoke before publishing into `reprepro`.
- **Reproducibility & Identity:** Honour `SOURCE_DATE_EPOCH`, keep `debian/` (`control`, `rules`, `changelog`, DEP-5 `copyright`) clean, and maintain SigmaOS-only identity (`GPL-3.0-or-later`).
- **SOLID, GRASP & Systems Discipline:** Single Responsibility, Separation of Mechanism & Policy, DRY/KISS/YAGNI, Boy Scout Rule, Atomic Operations, Fail-Fast, and FIRST + AAA test discipline.


### 3.3 Build & Test Commands

```sh
./tools-sigmaos.sh check
```

## 4. Competitor Gap Analysis

Compare this component against open-source operating system equivalents. Never surface competitor names in shipped code or UI — use them only in internal skills, gap matrices, and wiki benchmarks.

| Competitor OS | Equivalent Feature | SigmaOS Status | Gap | Action |
|---------------|-------------------|----------------|-----|--------|
| Open-source OS equivalent | Core functionality | See STATUS.md | No competitor gap analysis recorded | Complete gap analysis for this component |

## 5. Verification Gate (before any commit)

```sh
./tools-sigmaos.sh check
```

For `[contract]` (`provides` / `depends_on`) changes, also run:
```sh
make verify   # in sigmaos-work/SigmaOS/
```

## 6. Fleet Sync Requirements

- Keep `COMPONENT.toml` truthful: `description` must not be a placeholder, `provides` and `depends_on` must be accurate.
- Keep `AGENTS.md` current — must reference this skill and build/test commands.
- Keep `tools-sigmaos.sh` functional (`info`, `test`, `build`, `check`, `status` commands).
- Keep `wiki/` free of `$comp` placeholders; sync to GitHub Wiki (`SigmaOS.wiki.git`).
- Keep `STATUS.md` dated and accurate.
- Run `make verify` in `sigmaos-work/SigmaOS/` when `[contract]` fields change.

## 7. How to Apply This Skill

AI agents must load this skill before modifying `SigmaOS-pkgs-deb`:

```
Load: ~/.agents/skills/sigmaos-universal-component-maintenance/SKILL.md
Load: ~/.agents/skills/sigmaos-engineering-principles-extended/SKILL.md
Load: .agents/skills/sigmaos-pkgs-deb-maintenance/SKILL.md
Load: skills/sigmaos-pkgs-deb-maintenance/SKILL.md   (alternate path)
```

For domain-specific rules (Debian packaging, kernel development, desktop GUI, network protocols, security/auth, storage/filesystem), also load the matching domain skill from `~/.agents/skills/`.
