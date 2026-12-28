# Changelog

## 0.7.0 — Coverage and Support Checks

- Run `--doctor` to check scanner tools, execution context, access to
  scan roots and optional installation clues offline. The default check
  inspects no bundles and probes only its own process on Apple silicon.
- Add `--quick` to investigate unresolved main executables or `--deep`
  to include component formats. Both modes prioritize coverage gaps
  and give an executive summary with guidance for each category.
- Review conflicting signatures and preserve possible user data.
  Resource hints cannot establish CPU architecture or safe removal.
  Reports stay in the terminal. Only `--include-names` shows examples,
  limited to three escaped basenames per category.
- Return 1 for incomplete coverage and 2 for invalid combinations.
  Unrecognized component formats alone are advisory. Static schema v1,
  runtime schema v2 and private RA1 snapshots retain their formats.

## 0.6.0 — Runtime Observations

- Observe visible processes for the current user on Apple silicon with
  `--running`. The default reads only flags. Use `--grouped` to distinguish
  translated main executables, helpers and unresolved roles by application.
- Repeat readings with `--samples` and `--interval`. Count distinct
  instances by PID and start time. Use `--summary` for aggregate results.
- Add `--correlate` to match observations against one deep application
  inventory by exact path. A translated helper alone does not establish
  main translation. Gaps between readings can hide activity.
- Export runtime results to JSON and Markdown from the same window.
  Runtime schema v2 omits PIDs, process start times and full paths.
  App basenames require `--include-names`. Existing schema v1 reports
  and private RA1 snapshots retain their formats.
- Report incomplete coverage with exit 1. If no usable sample is available,
  no runtime export is written.

## 0.5.0 — JSON and Markdown Reports

- Export quick, deep and migration research scans with `--json FILE`
  and `--markdown FILE`. Request both formats in one pass or send one
  to stdout with `-`.
- Export live and saved snapshot comparisons with per-owner changes,
  component transitions and signed Intel deltas. Partial coverage stays
  visible in both formats and returns exit status 1.
- Omit names and research links by default. Use `--include-names` for
  basenames and dated research references. File destinations must be
  new. Reports are plaintext with owner-only permissions.
- Ship JSON Schema v1 (Draft 2020-12) and synthetic reports for all
  four modes. CI checks examples, generated reports and invalid cases
  against the source and packaged schema.

Existing terminal reports and private RA1 snapshots remain available.
Reports are for reading and automation. Use RA1 files as comparison inputs.

## 0.4.0 — Migration Research

- Use `--research` to look up Intel main executables in an offline
  catalog. Each reviewed entry includes a date, a publisher link and
  limitations to check. No inventory leaves the Mac.
- Distinguish native builds of the same product, alternative apps,
  built-in features, web workflows and unverified cases. Evidence
  confidence and functional fit are reported independently.
- Use `--research --summary` for coverage and review priorities without
  listing apps. Coverage includes partial and indirect leads. It does
  not establish feature parity or indicate that removal is safe.
- Check catalog dates and HTTPS link structure in CI. Maintainers review
  sources before release and at least every 90 days.

Research is opt-in. Existing quick scans, deep reports and RA1 snapshots
retain their previous defaults.

## 0.3.0 — Private Snapshots & Comparison

- Save a private plaintext RA1 inventory with `--snapshot FILE`. Deep
  inspection is the default for snapshots. Use `--quick` for apps only.
- Compare a fresh scan with `--compare OLD` or two saved inventories
  with `--compare OLD NEW`. Combine a live comparison with `--snapshot`
  to retain the new state without overwriting the baseline.
- Group changes by app or standalone owner. Show moves, version changes,
  architecture transitions and the Intel count before and after.
- Preserve partial coverage from either input and reject incompatible
  scopes. A missing item alone cannot confirm removal or runtime use.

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
