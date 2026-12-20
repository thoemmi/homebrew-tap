# Homebrew tap

Homebrew formulae for my command-line tools.

## PsuCtl

[PsuCtl](https://github.com/thoemmi/PsuCtl) controls a Kiprim DC310S bench power
supply over USB serial. Starting with the first stable release, you can
install and update it on macOS and Linux with Homebrew.

```sh
brew install thoemmi/tap/psuctl
psuctl --version
brew upgrade psuctl
```

The PsuCtl release workflow generates `Formula/psuctl.rb`. Please submit
changes to the [source template](https://github.com/thoemmi/PsuCtl/blob/main/.github/homebrew/psuctl.rb)
in PsuCtl.
