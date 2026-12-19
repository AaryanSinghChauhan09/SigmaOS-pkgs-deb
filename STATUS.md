# SigmaOS-pkgs-deb — Status, Connections & AI Agent Rules

> **Last Inspected:** 2026-12-20 · **License:** `GPL-3.0-or-later` · **Maturity:** `beta`

## 1. Current Working Status

- **Description:** SigmaOS Debian binary overlay repository tooling: reprepro trixie-sigmaos suite layout, signed .deb publish pipeline, and dpkg-deb validation
- **Category / Domain:** `packaging` (Package Management & Distro Parity)
- **Primary Language:** `Shell` · **Source Files:** 10 (591 non-empty LOC) · **Dedicated Test Files:** 5
- **Rust Safety Guard (`#![forbid(unsafe_code)]`):** N/A

## 2. Connections

- **Provides:** `sigmaos-deb-repo`, `sigmaos-pkgs-deb`
- **Depends On:** `SigmaOS-dget`

## 3. AI Agent Rules & Competitor Parity

- Read `.agents/skills/sigmaos-pkgs-deb-maintenance/SKILL.md` before making changes.
- **Comparable Open-Source OS Benchmarks:** Arch pacman/libalpm + AUR, Debian trixie dpkg/apt/deb822/sbuild/lintian/piuparts/autopkgtest, LMDE/Mint apt-mint, NixOS declarative manifests, Fedora dnf, openSUSE zypper, FreeBSD pkg.
- Follow SigmaOS engineering standards: no stubs, SigmaOS identity only, single `main` branch, zero hardcoded secrets, AAA + FIRST tests.
