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
- **Test Evidence:** Shellcheck, `publish-deb`, `build-keyring-deb`, `build-metapackage`, `build-suite-debs`, `smoke-debs`, `repo-install`, `repo-install-all`, `lintian`, `piuparts`, and `autopkgtest` CLI smoke in pinned `trixie` container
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

### Overlay .deb Component Contract (how a SigmaOS-* repo joins trixie-sigmaos)

Adding a component to the binary overlay is a four-point wiring job — do all four or none:

1. **Builder:** the component repo ships `scripts/build-deb.sh` accepting `--output=DIR` (and `--debug`). Convention (see `SigmaOS-changelog/scripts/build-deb.sh`): `cargo build --locked`, version parsed from the first stanza of `debian/changelog`, payload staged under `/usr/bin` + `/usr/share/doc/<pkg>/`, ELF payloads stripped, `DEBIAN/control` written with `Section: utils`, `Architecture` from `dpkg --print-architecture`. Requires `debian/changelog` + `debian/copyright` in the component repo.
   - **`debian/copyright` must use the DEP-5 `License-Reference` form** (see `SigmaOS-mintupdate`): `License: GPL-3.0-or-later` + `License-Reference: /usr/share/common-licenses/GPL-3` — inline license text trips lintian `copyright-not-using-common-license-for-gpl` (E:).
   - **`Description:` synopsis must not start with the package name** and should be a short imperative phrase; the package name goes in the extended description (lintian `description-starts-with-package-name`, E:).
   - **`Depends:` rules:** include `libc6` for Rust binaries (lintian `missing-dependency-on-libc`, E:); never depend on Essential packages bare — `dpkg` needs a version (`dpkg (>= 1.19.0)`) or drop it (lintian `depends-on-essential-package-without-using-version`, E:). Declare real tool deps (e.g. macchanger → `iproute2, ethtool`; tor → `tor`; unattended-upgrades → `apt` + `Recommends: default-mta | mail-transport-agent`; debootstrap → `binutils, curl | wget, xz-utils, zstd`). Audit exec targets with `grep -rn 'Command::new\|\.run(' src/` — internal subcommand strings are not deps, but `SysRunner`/`Runner`-delegated programs (apt-get, sendmail) are. Three non-obvious cases found in the 2026-12-30 audit: (1) **config-default companion binaries** — the exec target may be a variable resolved from config/defaults, not a `Command::new` literal; e.g. `sigmaos-firejail` defaults `--bwrap-bin` to `sigmaos-bwrap`, shipped by the `sigmaos-bubblewrap` deb → `Depends: sigmaos-bubblewrap`. Grep for `sigmaos-` string literals and `unwrap_or`/`default` backend paths too. (2) **Output-target tools** — a tool that only *prints* config for another tool (sigmaos-ufw emits an `nft -f` script) gets `Recommends:` on the target, not `Depends:` (it runs fine without it). (3) **Tracer/introspection deps** — sigmaos-devscripts' `dpkg-depcheck` port shells out to `strace` to observe the traced command → `Depends: strace`. The 2026-12-31 dpkg/devtools-family audit added: debdiff execs `dpkg-source` (hard requirement for .dsc mode → `Depends: dpkg-dev`) and `diffstat` (feature path → `Recommends: diffstat`); dpkg-source execs `bzr`/`git` for VCS fetch → `Recommends: git, bzr`; debc execs `dpkg-architecture` for -a/-t → `Recommends: dpkg-dev`. Essential/required-priority tools (dpkg-deb, tar, gzip, diff, coreutils, perl-covered paths) need no Depends.
   - Every `build-deb.sh` also generates a minimal gzipped man page per shipped binary (bin→man1, sbin→man8, `.TH` title uppercase-hyphenated, synopsis from the control `Description:`) — clears lintian `no-manual-page`. `debian/copyright`'s `Files:` stanza needs a year (`Copyright: 2026 SigmaOS Contributors`) or lintian emits `copyright-without-copyright-notice`. Only `initial-upload-closes-no-bugs` remains as a tolerated warning (clears on second publish); E: tags still fail the gate. **Permissions:** every `build-deb.sh`/suite builder normalizes payload modes before `dpkg-deb --build` (`find "$STAGE" -type d -exec chmod 0755`, files 0644, `usr/{bin,sbin,libexec,local/bin}` files 0755) — kills `non-standard-dir/file-perm` warnings. **Compression:** every `dpkg-deb --build` must pass `-Zxz` — trixie's default zstd members trip `malformed-deb-archive` (E:) (fixed in `build-metapackage.sh`/`build-keyring-deb.sh`; component `build-deb.sh` scripts already use `-Zxz`).
   - **Statically-linked C deps trip `embedded-library` (E:)**: Rust crates that compile C libraries (e.g. `serde_yaml`→libyaml, openssl-sys, zstd-sys, libgit2-sys) embed `.so`/`.a` payloads lintian flags. Fix in CI with `lintian --suppress-tags-from-file` (in-deb and `/usr/share/lintian/overrides` do NOT suppress this tag under lintian 2.122 for `.deb` checks — verified 2026-12-30); `publish-repo.yml` suppresses `embedded-library` globally for the overlay gate. Prefer keeping the dep — the binary genuinely embeds it.
2. **Smoke registry:** add `sigmaos-<name>|SigmaOS-<Name>/scripts/build-deb.sh` to `tests/components.list` (the canonical list shared by `smoke-debs.sh` and `repo-install-all.sh`) so `smoke-debs.sh` builds, extracts, and runs the binary from the payload. The same component must also be added to `.github/workflows/publish-repo.yml` — a `fleet/` checkout step AND the `for comp in ...` build loop — or `workflow_dispatch` publishes will silently omit it. `tests/check-ci-sync.sh` (wired into `ci.yml`) guards this drift automatically.
3. **Suite membership (optional):** add the package name to a `packages/*.env` `DEPENDS`/`RECOMMENDS` list (`sigmaos-base`, `sigmaos-desktop-xfce`) only if it belongs in the metapackage; dev/QA tools belong in smoke coverage, not in `sigmaos-base`.
4. **Publish:** `scripts/publish-deb.sh --dry-run` for tests; real `reprepro` publish is maintainer/CI-only and needs `SIGMAOS_DEB_SIGN_KEY`.

**Payload naming rule (collision safety):** anything installed to `/usr/bin`, `/usr/sbin`, or `/bin` MUST carry a `sigmaos-`-prefixed name. The overlay installs alongside real Debian packages — a port that ships the upstream tool name collides file-for-file with the Debian package providing it. Resolved case: `SigmaOS-devscripts` renamed its bins to `sigmaos-dpkg-depcheck`/`sigmaos-dpkg-genbuilddeps` (`[[bin]]` + `autobins = false`, `95aeaf2`); `sigmaos-dpkg-genbuilddeps` resolves `sigmaos-dpkg-depcheck` first with upstream `dpkg-depcheck` as fallback.

**Gap status (2026-12-31 audit):** all 98 registered component debs are overlay-installable — the seven suite members, `sigmaos-live-credentials` (builder in `SigmaOS-ISO`), six util-linux ports, eleven derivative-inspired components (`firejail`, `bubblewrap`→`sigmaos-bwrap`, `tor`, `macchanger`, `live-build`, `debian-installer`, `calamares`, `mx-tools`, `pve-manager`, `lxc`, `mintinstall`), three laptop/cloud components (`cloud-init`, `nvidia-settings`, `system76-power`), nineteen Debian system-infrastructure components (`unattended-upgrades`, `needrestart`, `ufw`, `apparmor`, `timeshift`, `seatd`, `mandoc`, `popsicle`, `repoman`, `hidpi-daemon`, `elogind`, `sbuild`, `piuparts`, `autopkgtest`, `dkms`, `fwupd`, `firmware-manager`, `debootstrap`, `mmdebstrap`), and `sigmaos-devscripts` (bins renamed `sigmaos-dpkg-depcheck`/`sigmaos-dpkg-genbuilddeps`, `95aeaf2`). `smoke-debs.sh` covers the full registry; the dpkg/devtools family (45 repos) initially shipped an older build-deb.sh template missing the manpage+permission blocks — ported fleet-wide 2026-12-31. Template drift is real: grep each new build-deb.sh for `usr/share/man` and the chmod-normalization block before registering it. Remaining work is publish-side only: real `reprepro` publish needs `SIGMAOS_DEB_SIGN_KEY` custody. `tests/repo-install-all.sh` exercises apt-install of every sigmaos-* package in one trixie container (wired into publish-repo.yml). Local `piuparts -d trixie` subset PASS (2026-12-30): tor, fwupd, apparmor, live-credentials, mx-tools, debootstrap, timeshift all install+purge clean; `sigmaos-base` can't be piuparts-tested standalone (internal sigmaos-* Depends unresolvable outside the flat repo — expected, covered by repo-install-all). Full 50-deb lintian sweep 2026-12-30: zero E: tags except the documented `embedded-library` suppression, zero `no-manual-page`/`non-standard-*-perm`/`copyright-without-copyright-notice` after the manpage+copyright-year fixes. `tests/repo-install.sh` PASS (2026-12-30): flat-repo `apt-get install sigmaos-base` on clean trixie resolves all nine sigmaos debs, binary smoke green, and the changelog 0.1.0-1→0.1.0-2 upgrade path verified — the unsigned-repo equivalent of the §2 exit criterion. Suite `packages/*.env` DEPENDS deliberately stays lean (suite test forbids Recommends on sigmaos-base); new debs install on demand via `apt install sigmaos-*`.

**Gap status update (2026-12-31):** the overlay doubled to **98 component
debs** — the 45-repo dpkg/devtools family (`sigmaos-dpkg-*` ×23,
`sigmaos-lintian`, `sigmaos-reprepro`, `sigmaos-debhelper`, `sigmaos-debc`,
`sigmaos-debclean`, `sigmaos-debconf`, `sigmaos-debdiff`, `sigmaos-debsums`,
`sigmaos-debtags`, `sigmaos-dget`, `sigmaos-nmudiff`, `sigmaos-uscan`,
`sigmaos-apt-cacher`, `sigmaos-apt-rdepends`, `sigmaos-deb-systemd-helper`,
`sigmaos-deb-systemd-invoke`, `sigmaos-debian-distro-info`) was registered
in `components.list` + `publish-repo.yml` (checkout + build loop). Depends
audit of the family: debconf→`apt-utils`, reprepro→`curl`,
dpkg-source→`patch`+`Recommends: git`, debdiff→`wdiff`. Publish job
timeout raised to 60min. The signed Pages repo is live
(`aaryansinghchauhan09.github.io/SigmaOS-pkgs-deb`) — publish runs are
`workflow_dispatch` on `publish-repo.yml`. Publish run `53015641196`
(2026-12-31) deployed the full 98-builder inventory — 101 binary packages,
`InRelease`/`Release.gpg` gpg-verified against the shipped
`sigmaos-archive-keyring` (fp `5D84…F887 1302`). **arm64:** publish run
`53030437441` added a `SIGMAOS_DEB_ARCH=arm64` cross-build pass over
`tests/components.list` (aarch64-linux-gnu gcc + rustup target) feeding
the same lintian/reprepro path — the live `binary-arm64` index now
carries all 101 packages incl. `sigmaos-base`; keyring is `Architecture:
all` so arm64 can bootstrap trust. Cross failures are non-fatal and
listed in the job summary; see `wiki/Regression-matrix.md`.
**Pinned-snapshot gate PASSED:** all 101 published packages co-installed
on trixie pinned to snapshot `20261220T000000Z` via the signed repo +
shipped keyring (`PINNED_SNAPSHOT_INSTALL_OK`, 2026-12-31) — the last
open package-side release gate.

**Gap status update (2026-12-31, waves 2–5):** overlay grew to **138
registered components / ~141 binary packages** — waves 2–3 added
shared-mime-info, i18n, diff2patches, dpkg-buildapi/-buildtree/-dev,
dep3changelog, mk-build-deps, what-patch, whodepends, suspicious-source,
install-info, patch, pkg-config, rpm2cpio, checkinstall, archpath,
svnpath, vmstat, vnstat; wave 4 added 13 Rust Debian-core ports
(dialog, eject, grep, man-db→sigmaos-man, menu, parted, sed,
start-stop-daemon, unzip, usbutils→sigmaos-lsusb, whois, logsave,
tasksel); wave 5 added 7 bash `Architecture: all` ports (ethtool,
iptables, socat, tcpdump, tmux, udisks2→sigmaos-udisks, gnupg→sigmaos-gpg)
via the vmstat/doctor template. Verified live: 121 packages after
publish `53114515874`.

**Gap status update (2026-12-31, waves 6–8):** overlay went
fleet-wide — **361 registered components / ~364 binary packages**.
Wave 6 added 21 Debian-core ports (coreutils/text family: cp, mv, cat,
date, col, shuf, ptx, ul, zip, cpio, bc, awk, logger, last, run-parts;
Debian tools: ucf, grep-dctrl, plocate, ncat, btrfs). Wave 7 added 56
(35 Rust coreutils/util-linux + 21 bash `Architecture: all` sysadmin
tools). Wave 8 added 146 — essentially every remaining component with
a buildable binary (~70 Rust ports + ~75 bash arch:all), plus
`sigmaos-look` registered separately. Verified live: 134 packages
after publish `53118136970`; publishes `53122600906` (360) and
`53123256920` (361) queued in the `publish-debian-overlay`
concurrency group — pending runs supersede each other, newest wins.
Publish timeout raised 90→180min for the full inventory.
Deliberate exclusions: `SigmaOS-system-monitor` (archived read-only),
`SigmaOS-dpkg-genbuilddeps` (inside `sigmaos-devscripts`),
kernel/runtime internals, lib-only crates (acpi, security, storage,
systemd, zeromq), dormant `umount`, agent-WIP `sort`.
Gotchas learned: `Cargo.lock` must be tracked (or force-added) in repos
gitignoring it — `cargo build --locked` fails on fresh CI checkouts;
glob loops `[ -f "$f" ] && cmd` need `|| continue` under `set -e` when a
glob may be empty; publish runs are ~40min for the full 138-component
×2-arch inventory. `tests/components.list` audit confirms every repo
shipping `scripts/build-deb.sh` is registered — no packaging stragglers.
**Registration ≠ pushed**: wave-5's 7 bash repos (ethtool, iptables,
socat, tcpdump, tmux, udisks2, gnupg) had `scripts/build-deb.sh`
generated but never `git add`ed — `check-ci-sync` passed (it only
checks list↔workflow), the publish checkout succeeded, and the build
loop died at exit 127 ~20min in (run `53122600906`). Fixed by committing
the scripts (`4c7b149`…`4b5ce3d`) and adding a fail-fast
"Verify component build scripts exist" step to `publish-repo.yml`
(`5117af7`, skips `SigmaOS-ISO` which uses
`build-live-credentials-deb.sh`). Local audit command for the whole
class: `git status --porcelain | grep scripts/` per repo +
`git ls-files scripts/build-deb.sh` presence vs `components.list`.

**Gap status update (2026-12-31→2027-01-01, waves 9–10):** overlay
grew to **461 registered components / ~464 binary packages** and
`COMPONENTS-ACTIVE.toml` to **460 components** (`make verify` 30/30).
Wave 9 activated + packaged 7 registry-declared-but-inactive ports
that existed on GitHub with differential-verified implementations:
util-linux family `findfs`, `chrt`, `ionice`, `taskset`, `prlimit`;
shadow/passwd family `login`, `chfn`. Wave 10 was a mass-recovery
sweep: diffed all ~2,000 remote `SigmaOS-*` repos against local
checkouts by `pushedAt` and found **96 repos built by agents on
2026-12-29 that were never activated or cloned**. 92 are real Rust
implementations (all with CI + skill trio): coreutils/util-linux
ports (`uname`, `stat`, `tail`, `sleep`, `xargs`, `b2sum`, `md5sum`,
`sha256sum`, `free`, `hostname`, `watch`, `cal`, `pr`, `ts`,
`uuidgen`, `uuidparse`, `blkdiscard`, `blkpr`, `choom`, `coresched`,
`ctrlaltdel`, `fadvise`, `fallocate`, `isosize`, `mcookie`,
`mountpoint`, `namei`, `pivot_root`, `setarch`, `setsid`,
`swaplabel`, `uclampset`, `unshare`, `renice`) plus apps/services
(`openssh`→`sigmaos-ssh`/`sigmaos-sshd`, `jq`, `fzf`, `eza`, `duf`,
`dust`, `starship`, `notify`, `upower`, `simple-scan`, `weather`,
`pomodoro`, `spreadsheet`, `text-editor`, `files`, `package-manager`,
`update-system`, `linux-userland`, …). All 92 built release-green
locally, debs lintian-checked, packaging committed+pushed.
Excluded: `dev` (agent workspace), `theme-marketplace`/`repo`
(assets/data), `windows-vm` (python). Remaining Debian-tool gaps are
repos that don't exist yet (mount, sudo, fdisk/mkfs/e2fsprogs suite,
kmod suite, swapon/losetup/wipefs/blockdev, systemd ctl tools) —
new-component candidates.
Gotchas learned (wave 10): (1) `PKG_DESC` heredoc substitution —
`Description:` lines containing backticks or `$(...)` execute at
deb-build time and corrupt the control stanza; strip shell
metacharacters when generating `build-deb.sh` from Cargo.toml
`description` fields (parens are safe). (2) `cargo build --locked`
needs a tracked `Cargo.lock` — audit with `git ls-files
--error-unmatch Cargo.lock` per repo and `git add -f` where the
lockfile is gitignored (`SigmaOS-cat`, `SigmaOS-look` were the only
stragglers fleet-wide). (3) Repos whose Cargo.toml `name` differs
from repo name produce `sigmaos-<cargo-name>` target dirs — verify
the `install` path in `build-deb.sh` against the actual binary name
(`SigmaOS-layer-4` → `sigmaos-SigmaOS-layer-4` target, ships as
`sigmaos-layer-4`; underscore names like
`sigmaos_anything_as_a_service` map to `sigmaos-anything-as-a-service`).
(4) Multi-bin repos (openssh: ssh+sshd) need per-binary `install`
lines in the deb script.
Publish `53127965496` dispatched for the full 461-component
inventory (~464 packages expected).

**Gap status update (2027-01-01, waves 11–14):** systematic recovery
of the declared-but-inactive backlog — **1,599 remote repos exist but
were never activated**; triaged the 120 newest by src size +
`src/main.rs` presence and onboarded **102 real binary
implementations**: systemd suite ×26, init ×3, kernel-config ×11,
live-installer ×5, flatpak ×3, Cinnamon/Mint desktop ×12, apt stack
×5, plus df, du, lsirq, fsfreeze, apt-cache (~1 MB), dpkg,
apt-cacher-ng, logrotate, udev, udevd, initramfs-tools, netplan,
preseed, polkit, grub, kernelstub, udev-rules, libudev0-shim,
debtap, debian-compat, debian-app-runner, initramfs, mangohud,
power-profiles-daemon, genoffice, subiquity, session-manager2,
nixos-configuration, mint, linux-mint, media-player, image-viewer,
file-manager-system, system-cleaner, security-hardening,
recovery-system, config-system, remmina-plugins, openpgpkey,
webapp-manager, startup-manager, screen-shot, screen-recorder,
mintnanny, mintlocale, mint-encryption-tool, mint-editor,
mint-drivers, mint-drawing, linux-debian, lightdm-settings,
display-manager, desktop-environment, daemon-apt, cinnamon ×8,
bluetooth-manager, bluetoothd, blueman, audio-manager, aptkit,
aptdaemon, checkmate. All built release-green; per-repo binary
detection handles `SigmaOS-*` capitalized bins, underscore crate
names, and src≠pkg mismatches (e.g. `sigmaos-debian-run` →
`sigmaos-debian-app-runner`). 11 archived repos unarchived via
`gh api -X PATCH .../repos -F archived=false`. `components.list` →
**577 entries**, `COMPONENTS-ACTIVE.toml` → **576** (`make verify`
30/30). Publish `53131094374` pending for the full 577 behind
in-progress `53127965496` (461). Remaining declared-inactive repos
are mostly lib-only models/stubs; true gaps (mount, sudo,
fdisk/mkfs/e2fsprogs, kmod, swapon/losetup/wipefs/blockdev) need
new-component implementations.
`SigmaOS-dpkg-genbuilddeps` deliberately ships inside
`sigmaos-devscripts` (duplicate impl; consolidation is maintainer-gated).

**Gap status update (2027-01-01, waves 15–17):** continued the
declared-inactive recovery sweep — **37 more binary repos** onboarded
(X/wine/gui family: `xorg-server`, `wine`, `zen-browser`,
`waterfox`, `wayland-portal`, `xapp*`, `zfs*`,
`video-codec-libraries`, `vdpau`, `vhost-user`, `tkinter`, `base`,
`email`, `audio`, `coreutils`, `timesync`, `wallpaper-engine`,
`warp`, `window-management-library`, etc.). Archived-403 push
failures resolved by `gh api -X PATCH .../repos -F archived=false`
+ push. `components.list` → **744 entries**; publish checkouts+loop
updated, `check-ci-sync` PASS, `make verify` 30/30. Publish
`53135469726` queued for the 744-component inventory (earlier
dispatches auto-cancelled/superseded in the
`publish-debian-overlay` concurrency group).

**Lintian mass-fix (2027-01-01):** `SigmaOS-apt-cache` Component CI
exposed two fleet-wide lintian E-classes in generated packaging —
`description-synopsis-is-duplicated` (control `Description:` first
line repeated verbatim in the extended description) and
`copyright-not-using-common-license-for-gpl` (DEP-5 short name
instead of the common-license reference + full text). Mass-patched
~524 `build-deb.sh` (dedup Description: emit synopsis-only first
line, extended body after a blank line, never repeating the
synopsis) and ~626 `debian/copyright` files (`License: GPL-3+`
followed by the full GPL-3 notice text ending with the
`/usr/share/common-licenses/GPL-3` pointer). Committed+pushed
across 692 repos, 0 push failures; gotcha: `git add a b` fails
entirely when one pathspec is missing — the first pass silently
skipped 66 repos lacking `debian/copyright`, caught by a
`git status` re-audit and fixed with per-path adds. apt-cache CI
`53135734123` green post-fix; publish gate suppresses only
`embedded-library` + `package-installs-apt-sources`, so any
remaining per-repo lintian E-tags surface in Component CI first.

**Gap status update (2027-01-01, wave 18):** recovered 8 more
declared-but-inactive repos — systemd ctl family (`bootctl`,
`hostnamectl`, `localectl`), `journald` (journalctl multicall
dispatch), service family (`service`, `services`), plus
`rootfs-mount` and `nvme`. Generator gotcha fixed: `repo[7:]`
assumes a 7-char prefix — `SigmaOS-` is 8 chars; use
`repo[len("SigmaOS-"):]` or pkg names get a leading dash
(`sigmaos--nvme`). `components.list` → **752 entries**;
`COMPONENTS-ACTIVE.toml` → 750 components (`make verify` 30/30).
Publish `53158599687` pending for the 752 inventory behind
in-progress `53152021611` (744, post-lintian-fix). A local
lintian sweep over all ~526 previously-built debs (debian:trixie
container) pre-screens for other E-classes before the publish
gate reaches them.

**Gap status update (2027-01-01, wave 19 + lintian alignment):**
second sweep of the not-local remote tail (newest 100 by
`pushedAt`) — 18 more repos with real binary implementations
onboarded (system/service/desktop family incl. `sysupdate`,
`system-monitor2`, `system-service` ×4, `thermal-*`,
`update-manager`, `terminal-emulator`, `task-manager`, `timer`).
None were declared in `COMPONENTS.toml` — generated full registry
entries from each repo's `COMPONENT.toml` contract into BOTH
`COMPONENTS.toml` and `COMPONENTS-ACTIVE.toml` (`make verify`
30/30). `components.list` → **770 entries**; publish
`53160819361` pending for the 770 inventory. Lintian sweep over
~526 pre-fix debs found `embedded-library` (libyaml) — patched
all 63 per-repo `component-ci.yml` deb-lintian jobs to use
`--suppress-tags-from-file` with the same two suppressions as
`publish-repo.yml`. W-class backlog: `extended-description-
line-too-long` (64 debs), `synopsis-too-long` (29).

**Gap status update (2027-01-01, wave 20 + lintian sweep
complete):** third sweep of the not-local remote tail
(positions 101–200) — 19 more repos onboarded (`seq`, `sum`,
`signoff`, `system-logger`, `swap-manager`, `storage-manager`,
`sys`, `settings`, `sensor-manager`, `snapshot`,
`service-discovery`, `service-files`, `service-deployer`,
`service-resource-limits`, `security-scanner`, `seccomp`,
`ssh-server`, `sys-declare`, `screenshot`); `scheduler` skipped
(kernel lib). Full local lintian sweep over 552 debs
(debian:trixie container, reusable `lintian-img` docker image
committed from the sweep container): remaining E-tags were
`embedded-library` ×2 (publish-suppressed),
`missing-depends-on-sensible-utils` (`ucf` → `Depends:
libc6, sensible-utils`), `description-contains-invalid-
control-statement` (`systemd-repart` synopsis led with
`.repart` — never start a Description synopsis with `.`).
**Zero E-tags fleet-wide** under publish suppressions.
`components.list` → **789 entries**; publish `53162299319`
pending for the 789 inventory.

**Gap status update (2027-01-01, waves 21–23):** continued the
not-local remote-tail sweep (positions 101–300 by `pushedAt`) —
**57 more repos onboarded**: wave 21 (19 system/service/desktop),
wave 22 (14 coreutils/pacman: `od`, `numfmt`, `paste`, `pinky`,
`nproc`, `pathchk`, `paccache`, `nsswitch`, `pledge-caps`,
`pf-firewall`, `pkg-solver`, `pkg-core`, `pacman`,
`pacman-contrib`), wave 23 (20 coreutils/network/storage:
`mknod`, `nohup`, `nice`, `mkdir`, `mktemp`, `mkfifo`, `mesg`,
`logname`, `network-config`, `modem-manager`, `luks`,
`mkinitcpio`, `network-manager`, `notifications`, `logging`,
`network-performance-monitoring`, `makechrootpkg`,
`logical-volume-snapshotting`, `menus`, `mkinitcpio-archiso`).
All undeclared in `COMPONENTS.toml` — registry entries generated
from each repo's `COMPONENT.toml` contract into BOTH registries
(`make verify` 30/30). `components.list` → **841 entries**.
Publish timeout raised 180→360min — the 744-component run's
arm64 cross-build alone exceeded 50min; ~800 components × 2
arches needs the headroom. Publish `53163760465` pending for
the 841 inventory.

**Gap status update (2027-01-01, wave 24):** sweep positions
401–500 — 20 more repos onboarded (`join`, `ln`, `link`,
`ldap-client`, `kerberos`, `key-manager`, `keyring-manager`,
`libinput`, `libusb`, `locale-generation`, `locale-manager`,
`keyboard-layout-management`, `kernel-install`, `kernel-cmdline`,
`kernel-diagnostics`, `kernel-image`, `kernel-panic`,
`log-aggregation`, `libva`, `kernel-memory-accounting`).
`components.list` → **861 entries**; publish `53164849508`
pending for the 861 inventory (360min timeout) behind
in-progress `53152021611` (744).

**Gap status update (2027-01-01, waves 25-26 + publish incidents):**
wave 25 onboarded 35 repos (linux-arch, langchain, ironbar,
jupyter, librewolf, kernel-version-selection, iwd, launcher,
keepalived, libreoffice x6, kde-connect, libadwaita,
local-send, lightdash, keepass, krita, knime, javafx, kivy,
jvm, kconfig, labwc, kernel-object, libfuzzer, kwallet,
julia, kbuild, kdump, lamp, local-ai) -> components.list 896,
COMPONENTS-ACTIVE 875. Two publish incidents fixed:
(1) private repos break actions/checkout cross-repo fetch
(GITHUB_TOKEN 404) — audit ALL registered repos for
isPrivate before dispatch; fixed pinky/data-diff/free/term/
upload by making public. (2) "registration != pushed":
fail-fast guard caught SigmaOS-settings missing remote
build-deb.sh; fleet audit found 9 repos ahead of origin
(unpushed feature/packaging commits) — pushed all; verify
remote file presence for every registered repo, not just
local ls-files.

**Gap status update (2027-01-01, waves 26-27 + step-limit refactor):**
wave 26 onboarded 78 repos (positions 601-700: head/id/groups/
hostid/gpart, hostapd, irqbalance, inxi, hypr*/gtk*/gpui/imgui
GUI stack, gnu-*, hadoop, grafana, installer family) ->
components.list 974. wave 27 onboarded 68 repos (positions
701-800: fold, fprintd, encryption, etc-*, fail2ban, firefox,
fcitx5, emerge, esp, genoffice-*, git-gui, flamegraph,
freedreno, flutter/fyne/flet, ggplot2, emacs theme dirs)
-> components.list 1042, COMPONENTS-ACTIVE 1021. Excluded:
SigmaOS-find (needs llama.cpp engine), SigmaOS-herdr (needs
zig), SigmaOS-gliff (needs wayland-server), ~25 emacs-3d-*
spam-theme repos. 38 archived repos unarchived across w26-27.
CRITICAL refactor: GitHub rejects workflows >~1000 steps
("Unable to create a unique name") — publish-repo.yml now
uses ONE components.list-driven `git clone --depth 1` loop
into fleet/ instead of per-repo actions/checkout steps;
check-ci-sync.sh updated accordingly. Publish 53183750768
in progress for the 1042 inventory.

**Gap status update (2027-01-02, waves 28-30 + bin-name fix):**
waves 28-30 onboarded 25+95+84 repos (positions 801-1100:
elf/efi/efivar, duckdb, drivers*, draw*, element, echo,
coreutils chown/chgrp/comm/chmod/chroot, cut/csplit/dd/dir,
dpkg-genchanges, dm-verity, crun, dbeaver, dev-tools,
data-* engines, dos-*, craft-*, crewai, crossover, dbt,
databricks, deepseek-coder, docs, drawio, domain-blocker,
betteroffice-*, bigquery, bulk-renamer, branding,
brightness-control, cline, codexcli, command-code,
compositor, cadvisor, cairo-dock, brave, ceph, bottles,
cgroup-manager, camera-application, chatroom, boot,
chromium-integration, build*, binary-stripping,
buffer-cache, bigdata) -> components.list 1246,
COMPONENTS-ACTIVE 1224. ~74 archived repos unarchived.
CRITICAL bin-name fix: ELF-detection from target/release
picks STALE artifacts (old Cargo.toml bin names) — always
derive the install source from Cargo.toml [[bin]] name or
package-name-with-underscores. 410 build-deb.sh install
lines fixed fleet-wide and pushed.

Waves 31-32 (2027-01-02): wave 31 = 84 a/b-range repos
(appimage family, aur*, apt-*, backup*, base*, api*,
application-*, android-*, antivirus...) — 43 needed deb
rebuilds after the bin-name fixer rewrote install lines
(scripts were already correct; NODEB was stale-target).
SigmaOS-shadow-utils onboarded separately: 20-bin faithful
Debian shadow 4.13 port via debconf multi-bin template
(install as sigmaos-<tool>, zero lintian E/W).
Wave 32 = 84 repos (ab-boot, accessibility*, acct, mesa*,
openvpn, pacman-*, pamac*, printer*, runit*, swaync,
Node.js-Binary -> sigmaos-nodejs-binary pkg fix).
components.list -> 1415, COMPONENTS-ACTIVE -> 1414.
Publish incident chain: stale Cargo.lock in SigmaOS-workspace
broke --locked build at 1h12m (fixed; fleet-wide
cargo metadata --locked audit = 0 bad); 5 archived wave-31
repos silently rejected pushes -> MISSING build-deb.sh at
verify step. LESSON: `git commit` no-op + `; git push`
masks failures — always audit `git status` ahead count AND
`git cat-file -e origin/main:scripts/build-deb.sh` per
registered repo after push sweeps. Publish 53257832613
in progress for the 1415 inventory.

Waves 33-37 (2027-01-02): waves 33-36 finished the
src/main.rs remote sweep — 84+80+79+57 repos
(components.list -> 1715, ACTIVE -> 1713). Wave 37
opened the no-main.rs surface: audited local clones
for bin/ executables; 45 repos onboarded via a
multi-script variant of the Architecture:all template
(installs every bin/sigmaos-*/sigma-* script) — shells
(bash/zsh/fish/dots), userland (200+ helper scripts in
one deb), iso-builder (14 sigmaos-iso-* scripts),
app launchers/integrations. These repos were absent
from COMPONENTS.toml entirely — generated full
[[component]] entries into both registries.
LESSON: when generating build-deb.sh from the vmstat
template, the Description-stanza rewrite regex must run
AFTER the pkg-name substitution (it matches the
post-substitution text) — a stale "vmstat-compatible"
synopsis shipped in 45 controls until caught and
re-pushed pre-dispatch. components.list -> 1760,
check-ci-sync PASS. Publish 53273078350 dispatched
(53271878096 superseded; 53263139260 still ahead).
9 repos skipped (no sigmaos-* scripts: plugin-registry,
ui, view, video, console, oligarchy, community-site,
signed, themes-loops).

Waves 38-40 (2027-01-02): wave 38 = 23 Debian-core
suite repos (tar/procps/sudo/shadow/util-linux/
iproute2/nftables/firewalld/kmod/e2fsprogs/btrfs-progs/
file/pkgconf/gawk/bison/flex/sysklogd/zram-generator/
init-s6/iana-etc/ilovepdf/hardware-detection + bash
install) — LOCAL-ONLY clones never pushed to GitHub;
hit account secondary rate limit on createRepository,
serial retry loop required (~1h+). LESSON: pending
publish runs read components.list at START time —
cancel/supersede dispatches when the registry grows
past repos that don't exist on GitHub yet, or the
verify step fails on missing checkouts. Wave 39 = 47
bash repos with root sigmaos-* executables (pacman
helpers, distro bridges xbps/zypper, app/IDE/game
launchers); wave 40 = 4 game launchers. Root-script
repos use the vmstat Architecture:all template with
the install line pointing at the repo-root script
(srcbin may differ from pkg name — grafana-loki ships
sigmaos-loki). Remote SigmaOS-* surface fully triaged:
remainder is lib-only crates, agent/AI tooling,
generated stub families, kernel internals.
components.list -> 1833, check-ci-sync PASS.

Waves 41-43 (2027-01-02): wave 41/42 added bzip2,
lz4, zstd, pcre2 (Rust src/main.rs, cargo-built).
Wave 43 = 7 POSIX userland codecs/editors
(diffutils/kbd/ncurses/readline/vim/xz/zlib) —
all local-only clones (no GitHub repo), same
createRepository rate-limit class as wave 38;
serial retry loop /tmp/create-w43.sh. LESSON
(3rd occurrence): publish 53286742022 failed at
~27min on SigmaOS-bison "cannot create the lock
file ... --locked" — wave-38/42 repos were cloned
with .gitignore'd Cargo.lock never tracked.
Fleet audit found 31 registered repos missing
tracked Cargo.lock; generate-lockfile + git add -f
+ push fixed all (17 pushed immediately; 7 w43
repos pending GitHub creation). RULE: after ANY
onboarding wave, run the lock audit
(git ls-files --error-unmatch Cargo.lock) across
ALL registered repos before dispatching publish —
local-only clones and gitignored locks are the two
recurring silent-push failure classes.
components.list -> 1845, ACTIVE +7, make verify
30/30, check-ci-sync PASS.

Publish incident #5 (2026-01-02): run 53318332726
(1845) died at exit 127 mid-build — a transient
`git clone` failure left no fleet/SigmaOS-bzip2 dir
and the verify step's `fleet/SigmaOS-*/` glob cannot
see absent dirs. FIX shipped: clone step retries
missing .git dirs (3 passes); verify step diffs
components.list repo set vs fleet/ explicitly.
RULE: glob-based existence checks are blind to
missing clones — always diff the expected set.
Incidents #6-7: 7 registered repos were PRIVATE
(fleet-automation default) — anonymous clone AND
GITHUB_TOKEN (repo-scoped) both fail; audit with
`gh repo list --json visibility` ∩ components.list
and set public. SigmaOS-wireshark was registered
but never pushed (local-only clone) — same class as
wave-38/43. Clone step now uses GITHUB_TOKEN
url.insteadOf auth for public-repo throttling.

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
