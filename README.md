# Rosetta Audit

An offline Apple silicon migration scanner for macOS. Version 0.1.0 is in
development. Run from this checkout with the system Bash 3.2.

```sh
bin/rosetta-audit
bin/rosetta-audit --quick --intel-only
bin/rosetta-audit --path "/Applications/Example.app" --path ./Samples
bin/rosetta-audit --help
bin/rosetta-audit --version
```

Quick mode searches /Applications and ~/Applications if present.
Repeated paths replace those defaults. Use disjoint local directories
to avoid counting bundles twice. Avoid cloud-backed or network paths.
Discovery stays on each root filesystem, skips symlinks and stops at
the first .app. Use trusted roots without symlink ancestors.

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

Exit 0 means the requested scan completed without unknowns, even if Intel
items were found. Exit 1 indicates partial coverage. Exit 2 indicates
invalid usage or an unsupported platform. Progress goes to stderr.

Tested locally on macOS 27.3 on Apple silicon. Intel hosts remain untested.
Run `/bin/bash tests/test_audit.sh` for generated fixtures. For issues,
share a synthetic reproduction and redacted counts. Output includes local
paths and may reveal personal information.

[Roadmap and packaging](docs/roadmap.md) · MIT
