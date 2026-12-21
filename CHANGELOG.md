# Changelog

## 0.2.0 — Deep Scan

- Inspect Intel-only helpers, frameworks, plugins, libraries and drivers with
  `--deep`. The default scan still checks only app entry points.
- Use `--grouped` for component counts by owner or `--summary` for totals
  and coverage gaps. Both modes perform the same deep inspection.
- Distinguish mixed apps from Intel-only mains. Report evidence for ARM
  alternatives using parallel binaries and optional Swift import checks.
- Separate foreign executables, media and other file formats from Mach-O
  findings. Report partial coverage when reads fail or scan limits apply.

The scan does not establish runtime use or future compatibility. No
migration or configuration changes are required to keep using quick mode.

## 0.1.0 — Architecture Audit

- Added offline main-executable inspection, repeated path selection,
  Intel filtering and local installation clues.
- Introduced the macOS Homebrew formula and synthetic regression tests.
