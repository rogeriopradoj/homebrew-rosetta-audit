# 0.2.0 acceptance gates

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
