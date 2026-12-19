# SigmaOS-pkgs-deb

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
- `tests/publish-deb.sh` — dry-run/validation test suite

## Usage

```sh
# Validate and preview (no reprepro needed):
scripts/publish-deb.sh --dry-run path/to/package.deb

# Real publish (requires reprepro + signing key in keyring):
SIGMAOS_DEB_SIGN_KEY=<keyid> scripts/publish-deb.sh path/to/package.deb
```

Generated repo output lands in `repo/dists/` and `repo/pool/` and is
served over HTTPS by the release pipeline.

## See Also

- SigmaOS-dget — Debian source fetcher used to obtain upstream sources
- SigmaOS-changelog — first component targeted for `.deb` packaging
