# Rosetta Audit

An offline Apple silicon migration scanner for macOS.

## Homebrew

```sh
brew install rogeriopradoj/rosetta-audit/rosetta-audit
rosetta-audit --quick
```

## From source

Download the [v0.1.0 release](https://github.com/rogeriopradoj/homebrew-rosetta-audit/releases/tag/v0.1.0)
or use this checkout. Run with the macOS system Bash 3.2.

```sh
bin/rosetta-audit
bin/rosetta-audit --quick --intel-only
bin/rosetta-audit --intel-details
bin/rosetta-audit --path "/Applications/Example.app" --path ./Samples
bin/rosetta-audit --help
bin/rosetta-audit --version
```

Quick mode searches /Applications and ~/Applications if present.
Repeated paths replace those defaults. Use disjoint local directories
to avoid counting bundles twice. Avoid cloud-backed or network paths.
Discovery stays on each root filesystem, skips symlinks and stops at
the first .app. The filesystem root and final symlink paths are rejected.
Use trusted local directories without symlinks in parent components.

The scanner reads Contents/Info.plist with plutil, then inspects the
declared executable under Contents/MacOS or an explicit Resources/ path
with file. If that plist is absent, a root Info.plist can declare
the executable under Contents/MacOS. For iOS-style wrappers without
Contents, the scanner reads the WrappedBundle link text and accepts
only a direct Wrapper/Name.app folder. It reads the inner Info.plist
and executable directly, rejecting linked directories or files.
The outer app counts once. It never launches apps, installs tools or saves reports.
The header shows ARM64 hardware support, the process environment,
the sysctl translation flag (1 means translated) and brew on PATH.
Restricted environments may report unknown.

| Example result | Interpretation |
| --- | --- |
| arm64 | ARM64 family detected without Intel |
| universal | ARM64 and Intel detected |
| intel | x86_64 detected without ARM64 |
| i386 | Legacy Intel detected without x86_64 or ARM64 |
| script | Interpreter and runtime architecture remain unverified |
| unknown | Missing, linked, unreadable or unsupported layout or format |

These are file signature hints. They cannot establish actual Rosetta use,
binary integrity or future compatibility. Helpers, unrelated nested apps,
drivers and plugins are outside quick mode. The Intel filter keeps
unknowns visible and totals include all inspected bundles.

### Installation clues

`--intel-details` filters to Intel and unresolved rows. For Intel
executables it prints the declared version (falling back to the build),
executable name and any of these local clues:

- Exact destination of a Homebrew app link in a standard Caskroom,
  up to four levels deep. Set `ROSETTA_AUDIT_CASKROOM` to an absolute
  path ending in /Caskroom to replace both standard locations.
- A cask and package receipt match when a literal package ID from the
  first uninstall artifact maps to the exact plist path on the startup
  volume. Legacy cask JSON is consulted only without a current receipt.
  Patterns and unsupported metadata are skipped.
- Installer package IDs returned by `pkgutil --file-info` for the plist.
- Presence of an App Store receipt file, without reading its contents.
- A CrossOver launcher bundle ID. This identifies the launcher only.

Paths preserve spaces and Unicode. Home paths use a tilde and control
characters are escaped. The installation summary counts each Intel bundle
once, even when several clues apply. A match indicates recorded ownership,
not proof that the current executable came from that installer.

The option consults local installation records even for a restricted
app path. It never invokes Homebrew. Receipts can be stale and package-based
casks can lack app links or searchable plist receipts. An unverified
origin means these checks were inconclusive. Version strings can differ
from package versions. Treat scripts and launchers as separate runtime
investigations before planning migrations.

Exit 0 means discovery succeeded without unknown architectures, even if
Intel items were found or origins were inconclusive. Exit 1 indicates
partial coverage, including skipped roots. Exit 2 indicates
invalid usage or an unsupported platform. Progress goes to stderr.

Tested locally on macOS 27.3 on Apple silicon. Intel hosts remain untested.
Run `/bin/bash tests/test_audit.sh` for generated fixtures. For issues,
share a synthetic reproduction and redacted counts. Output includes local
paths and may reveal personal information.

The CI workflow runs ShellCheck on Ubuntu and synthetic tests with
the system Bash on macOS. It does not scan the runner's applications
or publish reports.

[Release checks](docs/acceptance.md) · [Roadmap and packaging](docs/roadmap.md) · MIT
