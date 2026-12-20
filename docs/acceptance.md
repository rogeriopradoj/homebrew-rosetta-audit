# 0.1.0 acceptance gates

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

- Review public files and author identity. Confirm repository ownership
  and name availability. Require explicit approval before publication.
- Require green macOS tests and Linux lint in GitHub Actions. Tag the
  reviewed source commit used for the asset. Upload that exact asset
  to the matching release and verify the downloaded checksum before
  distributing the formula. Do not substitute GitHub's source tarball.
- After separate approval, validate brew style, audit, installation and
  brew test in an isolated environment. Confirm the qualified tap works.
  Record the tested macOS and Homebrew versions before announcing support.

## Known limits

Only the main executable is inspected. Intel hardware, translated shells,
nonstandard receipt layouts and older macOS releases need more coverage.
No deep dependency analysis, online recommendations or migration actions
are included. An unresolved bundle must remain visible in filtered reports.
