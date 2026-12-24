# Homebrew tap

Homebrew formulae for my command-line tools.

## PsuCtl

[PsuCtl](https://github.com/thoemmi/PsuCtl) controls a Kiprim DC310S bench power
supply over USB serial. On macOS and Linux, you can install `psuctl` and
`psuctl-preview` side by side.

Use `psuctl` for stable releases.

```sh
brew install thoemmi/tap/psuctl
psuctl --version
brew upgrade psuctl
```

Use `psuctl-preview` for public previews and every stable release.

```sh
brew install thoemmi/tap/psuctl-preview
psuctl-preview --version
brew upgrade psuctl-preview
```

Each command becomes available with its first release.

The PsuCtl release workflow generates both formulae. Please submit
changes to the [source template](https://github.com/thoemmi/PsuCtl/blob/main/.github/homebrew/psuctl.rb)
in PsuCtl.
