# 0.7.0-dev acceptance gates

## Environment checks

- Keep plain `--doctor` offline and read-only, without an inventory scan. Test static tools
  with synthetic inputs and the runtime parser with the current PID only.
  Never print identifiers, executable paths or raw probe errors.
- Cover native and translated Apple silicon, Intel, conflicting and
  restricted probes, malformed process listings and failed static tools.
  Distinguish optional metadata tooling from core checks.
- Test the same default app and Library roots as discovery, then verify
  repeated `--path` replaces both scopes. Number custom roots without
  disclosing paths or directory entries. Distinguish missing optional
  defaults, missing explicit roots, symlinks and invalid directories.
- Exercise denied read, search and parent traversal on disposable
  fixtures as a non-root user. Report optional receipt and Caskroom
  availability separately. Never infer nested coverage from root access.
- Return 1 when core coverage is incomplete and 2 for unsupported options.
  Recheck the installed release against the checkout for static regressions.
  Keep the schema v1, schema v2 and RA1 contracts intact.
- Only explicit `--doctor --quick` or `--doctor --deep` inspects bundles.
  Match existing discovery and scan limits. Suppress raw scan output
  and paths. Require opt-in for up to three escaped basenames per group.
- Distinguish declaration, metadata, wrapper, link, access, missing-main
  and updater clues. Reconcile file hints with the unrecognized subtotal
  separately from read errors. Cover opaque data, possible user state,
  conflicting signatures, generic data, extensionless files, private trust
  material and misleading folder names above the owner. Check profile,
  receipt, signing and font hints against identical names in unrelated
  directories. Preserve conflicting signatures as review items. Test
  empty files, unsupported Mach-O and Intel binaries with misleading
  suffixes. Do not infer removability, translation or architecture from paths.

- Verify automatic executive summaries for incomplete coverage, advisories
  alone and clean scans. Environment failures take precedence. Show coverage
  gaps before uncertain formats, sensitive data and resources. Count each
  unrecognized file once. Keep read errors outside the three file subtotals.
- Benchmark the previous and current checkout on identical synthetic Intel
  components in alternating order. Compare medians and verify candidate
  totals. Confirm full local coverage within existing scan limits without
  recording inventories. Skip unused Intel context work in diagnostics.

## Runtime observation

- Require explicit opt-in and confirmed Apple silicon. Read only real-user
  process flags by default. Never request arguments or launch a target.
- Cover set and unset bits, unrelated high bits, malformed rows, empty
  results, unavailable probes, nested bundles and missing names.
- Only show basenames on request. Reject incompatible options before I/O.
  Keep RA1 and report schema v1 independent of process observations.
- Group by outer bundle path. Test same-name installations, duplicate
  helpers, a helper-only group and a main whose name differs from its app.
  Reconcile translated totals with main, helper, unknown, outside and
  unavailable counts. Empty denominators must not imply full coverage.
- Verify on a Mac without starting Intel code. Record whether a positive
  flag was actually observed. Synthetic positives alone test parsing.
- Correlation uses one static scan after sampling and exact paths. Cover
  universal main translation, repeated Intel helpers under an ARM main,
  unknown paths, same names outside scope, conflicting evidence and no
  translation. Distinguish process counts from distinct apps. Never infer
  main translation from helpers or inactivity from an empty match.
- Verify N readings and N−1 pauses. Separate sightings from distinct
  PID/start-time pairs. Cover PID reuse, concurrent helpers, missing
  readings, malformed identities and invalid bounds. Keep identifiers,
  process start times and per-app rows out of the executive summary.
- For repeated observations, count path coverage over all readable rows.
  Deduplicate translated instances before looking up their roles. Verify
  that a persistent instance among 600 processes is counted once over
  three readings. Metadata must be read only for translated app candidates.
- Compare identical synthetic listings without sleep delays on the same
  machine. Check median elapsed time across at least three trials and
  verify identical counts. Separately time a live window with the requested
  pauses. Report collection overhead separately from sleep and disk scans.

## Report compatibility

Keep the v1 schema unchanged. Validate running and correlation reports
against the separate runtime schema v2 in source and packaged tests.
Require agreement between both formats, one sampling window, distinct
instance totals, aggregate-only summary views, opt-in app basenames and
no process identifiers. Reject cross-version and unexpected fields.

Use `schema_version` to select the contract, independently of the CLI
release. Keep v1 field names, meanings, types, allowed values and privacy
defaults stable. Objects are closed, so even a new field can break a strict
reader. An incompatible change requires a new schema version, examples
and migration notes. Reject unknown versions. Object key order, whitespace
and Markdown layout are presentation details. RA1 is versioned separately.

## Required export checks

- Parse JSON with an independent parser. Compare Markdown and JSON
  totals on the same scan. Reconcile deep owner counts and research leads.
- Test empty, partial and filtered scopes, named rows with punctuation,
  summary-only output and clean stdout. Check file permissions, symlink
  refusal, collisions, temporary file cleanup and opt-in disclosure.
- Keep real exports outside Git. Markdown must lead with totals, visibly
  warn on partial coverage and group metrics by topic. Check table rendering,
  escaped names, dated links, zero net changes and empty lists.
- Require Draft 2020-12 validation of both schemas, the four v1 examples,
  the two v2 examples and synthetic CLI output. Compare v2 examples with
  regenerated JSON values and Markdown, allowing only the collection
  timestamp to vary. Reject contradictory before/after
  states, unsupported versions, inconsistent research labels, missing
  evidence and identity fields in anonymous reports. Check arithmetic
  separately, including per-owner and global Intel deltas.
- Run `/bin/bash scripts/test_reports.sh` from the checkout and repeat with
  the extracted CLI path. CI compares packaged docs with the checkout and
  validates each against its own schema. A missing validator must fail CI.
  The wrapper uses JSONSchemer from an existing Ruby or Homebrew toolchain.
  Set `SCHEMA_RUBY` and optionally `SCHEMA_GEMS` for another local copy.
- Check live and saved comparisons, moves, hidden metadata, partial and
  incompatible inputs, grouped events and offsetting Intel deltas.

## Source maintenance

1. Review each record before release and at least every 90 calendar days
   in UTC. Recheck sooner after redirects, withdrawn builds, changed
   platform requirements or reports of incorrect matches. Compare the
   publisher's current product page with release notes where applicable.
2. Confirm the actual architecture or documented built-in or browser
   workflow. Generic macOS support is insufficient for a native claim.
   Document the shared task and at least one limitation. Cite a second
   source when the architecture page omits a material workflow dependency.
3. Use a fixed, public HTTPS link without tracking or user data. Prefer the
   canonical publisher URL. Record the UTC review date only after checking
   all cited pages for that record. Keep vendor release dates separate.
4. If evidence disappears or conflicts, replace the source or downgrade
   the claim. Without a defensible overlapping task, use Unverified or
   remove the mapping. Never refresh dates solely to pass CI.
5. Run `/bin/bash scripts/check_sources.sh` on macOS. The offline check
   reads three-line literal migration_lead calls, validates labels, dates
   and link syntax, and fails CI after day 90. It cannot verify availability
   or meaning. Installed clients retain their bundled catalog until updated.

## Migration research

- Keep research opt-in and offline. Use fixed HTTPS sources with review
  dates and exact bundle IDs except the documented CrossOver family.
  Never construct links from scanned data or inspect Windows payloads.
- Test renamed, missing, lookalike and untrusted IDs, native exclusions,
  i386, partial scans, empty roots, incompatible flags and default output.
- Check all five categories, confidence and functional fit independently.
  Each dimension must sum to the Intel main count. Require explicit
  launcher metadata for indirect hints. Never infer complete parity.
- Compare the executive section with the summary-only view. Reconcile
  review counts with Intel mains. Check zero denominators, incomplete
  bundles, missing roots and option order. Preserve deep summary behavior.
- Require same-product + alternative + built-in + web + unverified to equal
  Intel mains. Coverage excludes unverified entries and includes partial
  and indirect leads. Count apps, not URLs. Unmatched IDs alone preserve
  exit 0. Compare the underlying inventory and exit status with the installed
  release. Keep private results outside Git.
- Before release, recheck publisher evidence and align the development
  version, archive, CI and formula. Retain the regression gates below.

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

## Release scope

- Migration Research and snapshot comparisons use static evidence only.
  The static header describes the scanner process. Only explicit
  `--running` observations inspect other processes. Correlation describes
  sampled instances and cannot establish historical usage or safe removal.
- Align the CLI, tests, package name, CI archive path, release instructions
  and formula with the candidate version during release preparation.
  Run the complete regression suite against source and packaged CLI.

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
