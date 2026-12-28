# Development plan

- 0.1.0 — Released main-executable scan and installation clues.
- 0.2.0 — Group Intel components by parent, check
  standalone drivers and plugins, and report deep scan limits.
- 0.3.0 — Private Snapshots & Comparison. Save local RA1 inventories,
  compare by owner and show Intel count changes.
- 0.4.0 — Migration Research. Opt-in offline lookup
  for Intel mains with dated publisher links and explicit coverage gaps.
- 0.5.0 — JSON and Markdown reports for quick, deep, migration research
  and snapshot comparisons. JSON Schema v1 defines the export contract.
- 0.6.0 — Runtime observations:
  opt-in `--running` for current-user translation flags and optional
  executable and enclosing app names. Keep static findings separate.
  Group translated processes by enclosing app, distinguish main and
  helper evidence and report path, attribution and role coverage.
  Correlate translated main and helper paths with a deep app inventory
  using `--running --correlate`. Support bounded repeated samples,
  instance deduplication and executive summaries without saving history.
  Export the same window as JSON and Markdown under a separate runtime
  schema v2. Verify synthetic running and correlation examples against
  the CLI and preserve v1 for existing reports. Review live positives
  when available without launching targets for testing.
- 0.7.0 — Coverage and support checks. Start with
  `--doctor` to check the execution environment and the scanner's core
  capabilities before inspecting any applications. Keep the check
  independent of inventories and report formats. Check audit root access
  for default or explicit scopes and separate optional Swift and
  installation evidence from core coverage. Validate permission gaps
  with synthetic fixtures and never modify permissions during diagnosis.
  Add opt-in quick and deep gap reports with cause-specific guidance,
  privacy-preserving examples and conservative handling of possible user data.
  Separate conflicting emulator state clues from opaque data and
  provide guidance for configuration, patch and trust resources.
  Summarize coverage first and prioritize review before resource clues.
- 1.0.0 — Review coverage, support and maintenance needs.

## Release checklist

Follow the [acceptance gates](acceptance.md). The tap is
`rogeriopradoj/rosetta-audit`. Prepare the source asset from a clean
reviewed commit before committing the formula. Record the source commit
with the private build and retain the exact compressed file.

```sh
/bin/bash scripts/test_reports.sh
/bin/bash scripts/package.sh
/bin/bash scripts/test_reports.sh "dist/$(git rev-parse HEAD)/rosetta-audit-0.7.0/bin/rosetta-audit"
```

Tag the recorded source commit. A later formula-only commit changes the
Git archive metadata, so retain the original asset and its SHA-256.
The formula targets a versioned release asset. If source changes, rebuild
before release and update the checksum. Never replace a published asset.
