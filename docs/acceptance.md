# 0.3.0 acceptance gates

## Private snapshots and comparisons

- Keep existing RA1 snapshots readable. Use explicit destinations, mode
  0600 and no overwrite. Reject symlink inputs and destinations. Keep real
  inventories, paths and reports outside Git. Use synthetic fixtures in CI.
- Compare a baseline against a fresh scan and against a saved inventory.
  Use identical ordered roots and mode. Verify the baseline checksum is
  unchanged and a comparison alone leaves no persistent inventory.
- Require exit 0 for complete comparisons, including differences. Preserve
  partial coverage from either side with a warning and exit 1, even if no
  changes appear. Reject truncated files, bad counts and incompatible
  scopes or modes with exit 2.
- Exercise additions, missing apps, version and architecture changes.
  Match moves only for unambiguous bundle IDs. Keep relative component
  paths under the correct owner after a move. Group standalone items
  separately. Omit component deltas for quick comparisons.
- Reconcile deep Intel counts across all owners, including unchanged files.
  The sum of owner deltas and entries minus exits must both equal the
  global delta. Cover opposite transitions with zero net change and
  reclassification at a stable path. Count i386 and Intel-only x86_64.
- On Apple silicon, reconcile the fresh summary with the comparison.
  Investigate discrepancies through read-only metadata and file headers.
  Missing entries alone cannot establish an uninstall. Architecture
  changes cannot establish runtime use.

## Open scope and release checks

- Resolve the original observed-translation milestone before release.
  The scanner reports its own translation state. Per-app runtime evidence
  is still pending and must stay distinct from static inventory changes.
- Align the CLI, tests, package name, CI archive path, release instructions
  and formula with the candidate version during release preparation.
  Keep the following regression and distribution checks from 0.2.0.

## Local regression checks

- Compare quick output and exit status with the released CLI using the
  same scope. Keep the installed release and tap unchanged during development.
- Exercise thin and universal mains, standalone drivers, nested plugins,
  frameworks, helpers, libraries and non-Mach-O formats. Exclude the main
  from component counts. Missing or unreadable inputs must remain visible.
- Verify sibling ARM slices and host-specific Swift imports. Reject
  symlink escapes and Intel-only peers. Missing optional tools must
  not trigger installation or raise confidence.
- Compare full, grouped and summary views on identical synthetic roots.
  Each group must satisfy Intel = High + Medium + Low. Embedded plus
  standalone hits must equal all component hits. Mixed apps must be
  counted once. Filters preserve totals and unresolved mains.
- Require exit 1 and explicit partial coverage for skipped roots, missing
  executables, read errors or scan limits. Reject conflicting views with
  exit 2. Check an empty scope and a clean scope with zero findings.

## Local candidate

- Run Bash syntax checks, ShellCheck and /bin/bash tests/test_audit.sh.
  Require success for thin and universal headers, scripts, wrappers,
  malformed metadata, symlink escapes, filters and exit codes.
  Exercise unreadable files as a non-root user.
- Compare synthetic Caskroom records with a mocked pkgutil. Require
  exact plist paths, current and legacy metadata, string and array IDs,
  rejection of patterns, and one count per bundle.
- On Apple silicon, check quick and detailed totals agree, including
  unresolved bundles. Compare representative matches with local receipts.
  Missing origin alone must not change the architecture exit status.
- Verify the archive contains only tracked release files, the CLI
  remains executable and its version matches the formula. Check the
  SHA-256 against the exact asset and validate Ruby syntax.

## Before distribution

- Review public files and author identity. Confirm the release target
  and review the changes since the previous tag. Require explicit approval before publication.
- Require green macOS tests and Linux lint in GitHub Actions. Tag the
  reviewed source commit used for the asset. Upload that exact asset
  to the matching release and verify the downloaded checksum before
  distributing the formula. Do not substitute GitHub's source tarball.
- After separate approval, validate brew style, audit, installation and
  brew test in an isolated environment. Confirm the qualified tap works.
  Record the tested macOS and Homebrew versions before announcing support.

## Known limits

Quick mode inspects main executables. Deep mode samples selected code paths. Intel hardware, translated shells,
nonstandard receipt layouts and older macOS releases need more coverage.
No runtime dependency analysis, online recommendations or migration actions
are included. An unresolved bundle must remain visible in filtered reports.
