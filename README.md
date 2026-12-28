# Rosetta Audit

An offline Apple silicon migration scanner for macOS.

## Homebrew

```sh
brew install rogeriopradoj/rosetta-audit/rosetta-audit
rosetta-audit --quick
```

## From source

Download the versioned tarball from [Releases](https://github.com/rogeriopradoj/homebrew-rosetta-audit/releases)
or use this checkout. Run with the macOS system Bash 3.2.

```sh
bin/rosetta-audit
bin/rosetta-audit --quick --intel-only
bin/rosetta-audit --intel-details
bin/rosetta-audit --path "/Applications/Example.app" --path ./Samples
bin/rosetta-audit --help
bin/rosetta-audit --version
```

### Check the scanner environment (0.7.0 development checkout)

```sh
bin/rosetta-audit --doctor
bin/rosetta-audit --doctor --path /Applications --path "$HOME/Applications"
```

The default check reads hardware and execution signals, tests
`plutil` and `file` with synthetic plist and Mach-O data, and checks
for the optional Swift metadata tool and `pkgutil` without launching them. On confirmed
Apple silicon it tests the process parser against the scanner's own
process only. It never opens apps, queries other processes, reads receipts,
checks for updates or saves a report.

The directory check verifies read and search permissions and attempts a
nonrecursive listing with all names discarded. Quick and correlation
coverage starts with `/Applications` and the user's Applications folder
when present. Deep totals include those roots plus the configured Library
locations. They count directories, not applications or files.

Repeat `--path` to replace both sets with trusted local directories.
Custom roots appear by argument number. Missing explicit roots, denied
access, non-directories, final symlinks and the filesystem root count
as gaps. Search permission allows traversal. Read permission allows
listing. Neither guarantees access to nested files. The check does not
change permissions or request elevated access.

Absent optional default roots are counted separately. Caskroom access
is reported independently for the two standard Homebrew prefixes or
the configured `ROSETTA_AUDIT_CASKROOM`. Missing or inaccessible optional
installation clues do not prevent architecture inspection.

Exit 0 means the core probes passed. Exit 1 indicates a gap, including
restricted access, conflicting signals or an Intel host where runtime
observation does not apply. Static scanning can still work. A missing
optional tool alone does not cause failure. Unsupported combinations
exit 2. The check cannot establish Rosetta installation,
visibility of other processes or compatibility of any app.

### Investigate classification gaps (0.7.0 development checkout)

```sh
bin/rosetta-audit --doctor --quick
bin/rosetta-audit --doctor --deep
bin/rosetta-audit --doctor --deep --path /Applications/Example.app --include-names
```

Add `--quick` to inspect main executables after the environment checks.
Add `--deep` instead to include component candidates using the same
scope, exclusions and limits as a deep scan. With either option the
report groups gaps by cause and suggests a local check. It omits file
names by default. `--include-names` adds up to three shell-escaped
basenames per category. Even a basename can identify personal data.
The report goes to the terminal only.

The executive summary appears automatically after the environment checks
when you select a scan. **Incomplete coverage** means a core check failed,
a main is unresolved, a scan limit was reached or discovery or reading
failed. **Advisories only** means some component formats need review.
**No gaps detected** applies only to the checks and candidates in scope.

Start with coverage gaps. Then verify uncertain formats, protect possible
user data and credentials, and review resource and runtime clues. The three
file counts add up to the unrecognized subtotal. Read errors are separate.
A conflicting signature takes priority over a possible save location.
Preserve the file while investigating. Each section uses stable category
order so repeated reports are easier to compare.

Missing metadata, invalid executable declarations, linked files, denied
access and missing executables need different checks. A Sparkle path
can indicate an updater copy. Compare with the installed bundle before
drawing conclusions. No diagnostic establishes that a copy is disposable.

Unrecognized component counts are broken down by signature and context.
For example, opaque `.fs` files under a save-states folder may contain
user progress. Preserve them and verify backup support with the host.
In deep diagnostics, emulator hints require a matching folder inside the
owner and a matching suffix (such as `.net` in `emulator/Core/data` or
`.srm` in `emulator/Core/saves`). A conflicting signature gets a separate
warning. Preserve possible saves until the host confirms their role.
Keep certificates, trust stores, embedded provisioning profiles and store
receipts private. Bundle locations can suggest signing resources or receipts.
These hints do not validate signatures, purchases or installation sources.
A G3 fax signature at `lib/fontconfig.bfc` requires manual review with the
runtime vendor. Files without a signature
or suffix still need manual review against the publisher’s manifest.
File suffixes never override a recognized Mach-O header. Resource hints
do not establish CPU architecture. Read errors, skipped roots, unresolved
mains and scan limits give exit 1. Unrecognized component formats alone
are advisory. Existing scan totals, snapshots and export formats are unchanged.

### Running processes (0.6.0 or later)

```sh
bin/rosetta-audit --running
bin/rosetta-audit --running --grouped
bin/rosetta-audit --running --include-names
```

On Apple silicon this reads one macOS `ps` listing by default for the current real
user. It counts visible processes with the hexadecimal `P_TRANSLATED`
flag (0x00020000). The default requests flags alone. `--grouped` also
requests executable paths, without arguments. Groups use the full outer
`.app/Contents/` location so identically named installations stay distinct.
Only report-local numbers appear unless you use `--include-names`, which
implies grouping and adds app and executable basenames. Names can be sensitive.

Path coverage counts usable absolute paths across all readable flag rows.
App attribution counts only translated processes. Role coverage uses only
those attributed to apps. An empty denominator means not applicable.

- Main requires the exact `Contents/MacOS/CFBundleExecutable` path using
  the executable name from the outer app's Info.plist.
- Helper means another executable inside that bundle, including nested
  apps. This describes location, not a verified parent-child relationship.
- Unknown means the main could not be distinguished from a sibling because
  metadata was unavailable or invalid. Outside means an absolute path
  without a recognized app container. Unavailable means no usable path.
  Unknown and unavailable translated rows make the grouped result partial.

Helpers count separately. A translated helper does not establish that
the app main is translated. Zero means no flag was observed in this
sample. Other users, hidden or short-lived processes and past activity
may be missed. No target is launched or attached to. Exit 0 includes
positive observations. Exit 1 indicates unavailable
or incomplete evidence. Incompatible scan and snapshot options exit 2.

### Repeat observations and summarize translation

```sh
bin/rosetta-audit --running --samples 6 --interval 10 --summary
bin/rosetta-audit --running --samples 3 --grouped
bin/rosetta-audit --running --samples 3 --interval 5 --correlate --summary
```

`--samples` accepts 1 to 3600 readings. For two or more, `--interval`
sets the pause in whole seconds (1 to 3600, default 1). The first
reading starts immediately. Six readings have five pauses, plus collection
time. The command ends after the requested window. No history is saved.

Repeated readings request PID and process start time in addition to flags.
Neither identifier appears in the report. A translated instance counts
once per PID and start time, using its first translated observation for
attribution. Start times have one-second precision. Changes within the
same instance or very fast PID reuse can therefore be missed.

The window reports usable samples, samples with translation, the peak in
one reading, total translated sightings and distinct instances. Path
coverage uses all readable rows, including repeats. App and role counts
use distinct translated instances. `--summary` enables path inspection
and hides individual groups. It cannot be combined with `--include-names`.
Failed readings leave gaps and return exit 1. If all fail there is no
translation estimate. A zero count only describes the samples collected.

### Correlate observations with the app inventory

```sh
bin/rosetta-audit --running --correlate
bin/rosetta-audit --running --correlate --include-names --path /Applications/Example.app
```

This mode finishes sampling **before** one deep
inspection of apps in the usual Applications folders. Repeat `--path` to
replace those roots. Standalone Library locations are excluded. No RA1
snapshot is needed. The join runs in a pipe and does not save an inventory.

The outer bundle path and the executable path must match exactly. A
main matches the executable resolved by the static scanner. A helper
must match a separate deep-scan candidate inside that app. Same-name
bundles at other paths do not match. Counts of processes include repeated
instances. An app can contribute to both main and helper totals.

The report shows apps with Intel mains or Intel components, observed
translation or unresolved evidence. Totals include other apps. A helper
can run translated while the app main is ARM. A universal binary can run
its Intel slice. Review marks translated processes whose matched file is
neither Intel x86_64 nor universal. Files can change after sampling.

Paths outside the selected inventory and processes outside bundles are
counted separately. Missing paths, unresolved matches within an app,
review flags and static scan gaps produce exit 1. A missing match can
also reflect path aliases, a process that already exited, or a file
excluded by deep scan rules. It cannot establish inactivity or safe removal.

### Runtime exports (0.6.0 or later)

```sh
bin/rosetta-audit --running --json -
bin/rosetta-audit --running --grouped --samples 3 --interval 5 \
  --json running.json --markdown running.report.md
bin/rosetta-audit --running --correlate --summary --samples 3 \
  --json correlation.json --markdown correlation.report.md
```

Use new files in a private directory. Both outputs share one sampling
window and, for correlation, one disk scan. The UTC timestamp marks
the start of collection. With one sample, `interval_seconds` is zero.
Incomplete results retain `partial: true` and exit 1. If no sample is
usable, the CLI exits 1 without creating a report.

[Runtime schema v2](docs/runtime.schema.json) covers only `running` and
`correlate`. The four existing modes still use [v1](docs/report.schema.json).
Consumers limited to v1 should reject v2. RA1 snapshots are unchanged.

- `flags` is the default for running. It omits paths and role metrics.
- `grouped` reports app totals and distinct translated instances per role.
  Correlation defaults to this view and adds disk evidence. An unresolved
  row means an uncertain role or, in correlation, an unmatched executable.
  Outside and unavailable instances appear only in the totals.
- `summary` retains aggregate coverage with an empty `items` array.

Runtime exports omit PIDs, process start times, executable names and
paths. Only `--include-names` adds app basenames. It implies grouping
and is incompatible with `--summary`. A saved report contains sensitive
observations even when names are omitted.

### JSON and Markdown exports (0.5.0 or later)

Choose a private directory outside Git. Both destinations must be new.
Requesting both formats runs the scan once. These examples use a source
checkout. With Homebrew, use `rosetta-audit` instead of `bin/rosetta-audit`.

```sh
dir="$HOME/Library/Application Support/rosetta-audit/reports"
(umask 077 && mkdir -p "$dir")
bin/rosetta-audit --deep --json "$dir/deep.json" --markdown "$dir/deep.md"
bin/rosetta-audit --research --summary --json -
bin/rosetta-audit --research --include-names --markdown "$dir/review.md"
```

Use `-` for one format on stdout. The CLI replaces its normal report and
keeps progress and diagnostics on stderr. Diagnostics may contain paths.
Files are plaintext, mode 0600. Shell redirection controls its own permissions.
Each file is created independently. If writing the second file fails,
the first may already exist.
Exports omit paths, host details, bundle IDs and installation records.
Rows use report-local numbers. Aggregate counts and rare combinations can
still reveal software details. Review before sharing. Explicit
`--include-names` adds basenames and, for catalog matches, products, checks,
dates and public links. Control characters in names use Bash display escaping.

[JSON Schema v1](docs/report.schema.json) (Draft 2020-12) includes
`version`, UTC `generated_at`, `mode` (quick, deep, research or compare),
`view` (all, intel or summary for live scans), `include_names`, `partial`,
`summary` and `items`. The top-level partial flag is a boolean. In a research
summary the partial count describes functional fit. Numeric discovery and
limit flags use 0 or 1. Deep rows group Intel files and confidence counts
per owner, including standalone groups with hits. Research rows describe
Intel mains and unresolved entries. Filters retain inventory totals.
Summary views leave items empty. A partial report exits 1 and counts can
be incomplete. Invalid options and export errors exit 2.

For automation, select the schema by `schema_version` and read fields by
name. The CLI version is independent. Markdown highlights the main counts,
groups supporting metrics and flags incomplete scans. Its layout can change.
See the [compatibility policy](docs/acceptance.md#report-compatibility).

#### Comparison exports

Use a saved baseline with the original scan options or two saved snapshots
in chronological order. In the second form there is no live scan.

```sh
snap="$HOME/Library/Application Support/rosetta-audit/snapshots"
bin/rosetta-audit --compare "$snap/before.ra1" --json "$dir/diff.json" --markdown "$dir/diff.md"
bin/rosetta-audit --compare "$snap/before.ra1" "$snap/after.ra1" --json -
```

For `mode=compare`, `view` is the snapshot mode (`quick` or `deep`).
Each changed owner has a status and flags for version and bundle ID
changes. Values of those fields remain private. Deep comparisons nest
component events and signed Intel deltas. Counts include unchanged Intel
files. A zero net change can hide offsetting transitions. Partial inputs
produce exit 1 and a warning even when the list is empty. Missing entries
alone cannot establish an uninstall.

Use `--include-names` for basenames in RA1 escaped form. Duplicate names
are possible. Comparison exports exclude filters, report views and
`--snapshot`. Save a new snapshot separately if needed. Installation
details stay in the terminal.

#### Synthetic examples

These examples use invented bundles and minimal file headers. The research
fixture uses a catalog ID to exercise the lookup. The comparison shows an
editor renamed during an Intel-to-ARM transition. The anonymous running
example has two usable samples out of three. The named correlation example
shows six sightings of four distinct instances, including two helpers
under an ARM app. All process observations in these examples are simulated.

| Report | JSON | Markdown |
| --- | --- | --- |
| Quick | [Data](docs/examples/synthetic-quick.json) | [Report](docs/examples/synthetic-quick.md) |
| Deep | [Data](docs/examples/synthetic-deep.json) | [Report](docs/examples/synthetic-deep.md) |
| Research | [Data](docs/examples/synthetic-research.json) | [Report](docs/examples/synthetic-research.md) |
| Compare | [Data](docs/examples/synthetic-compare.json) | [Report](docs/examples/synthetic-compare.md) |
| Running (v2) | [Data](docs/examples/synthetic-running.json) | [Report](docs/examples/synthetic-running.md) |
| Correlate (v2) | [Data](docs/examples/synthetic-correlate.json) | [Report](docs/examples/synthetic-correlate.md) |

### Migration Research (0.4.0 or later)

With Homebrew, use `rosetta-audit --research --summary` for a quick overview.
For a source checkout, use the commands below.

```sh
bin/rosetta-audit --research
bin/rosetta-audit --research --summary
bin/rosetta-audit --research --path ./Samples --intel-details
```

This optional quick scan looks up Intel-only main executables (including
i386) in a curated catalog bundled with the CLI. It makes no network requests,
opens no links and writes no inventory. It cannot be combined with deep
views, snapshots or comparisons. Use `--intel-details` for local version
and installation clues.

The detailed report ends with an executive summary. Add `--summary` to
skip app rows and links. This combination checks main executables only.
Standalone `--summary` still performs a deep scan. Coverage is the share
of Intel mains with a lead, including indirect and partial matches. Empty
scopes show `n/a`. Unresolved mains and skipped roots remain coverage gaps.
Review same-product builds, compare alternative workflows, verify indirect
launcher hints and investigate unmatched items separately. These counts
do not imply that any app can be removed.

- **Same-product** identifies a documented build for Apple silicon.
- **Alternative** suggests a different tool for a related workflow.
- **Built-in** and **Web** identify macOS or browser workflows.
- **Unverified** means no replacement is established. A dated link here
  documents what still needs checking. Missing and unknown IDs also fall
  into this category. A native build may exist.

Confidence describes evidence for the suggested route. **High** uses an
explicit Apple silicon or Universal build from the publisher. **Medium**
uses a documented built-in or browser feature, or a listing with Mac
limitations. **Low** relies on an indirect launcher hint. **None** means
no supported recommendation. These are qualitative labels.

Functional fit is independent. **Core** covers the same product's primary
workflow, **partial** covers a narrower task and **unknown** leaves the
workflow unresolved. No rating guarantees full parity. For example, a
Universal replacement can have high confidence and partial functional fit.

Matches use exact, case-sensitive bundle IDs except for the CrossOver helper
family. A PowerShell hint additionally requires the Menu Helper executable
and an exact original menu value. No bottle contents are inspected.
Names alone cannot trigger a suggestion. IDs can be spoofed.
The primary link documents the lead. A second workflow link can clarify
device restrictions or data loss risks. The date is when the linked evidence was reviewed, independent
of publication and scan dates. Recheck current downloads, system requirements,
plugins, hardware and data compatibility before switching. Several apps may
share a suggestion. Counts refer to apps. Unresolved mains are separate
and still affect the exit status. Missing catalog entries do not.
Maintainers [review sources](docs/acceptance.md#source-maintenance) before
release and at least every 90 days. Installed catalogs do not refresh online.

### Private Snapshots & Comparison (0.3.0 or later)

Use a private directory outside your checkout. Each destination must be
new. These examples use the default deep scan from source. With Homebrew,
replace `bin/rosetta-audit` with `rosetta-audit`.

```sh
dir="$HOME/Library/Application Support/rosetta-audit/snapshots"
(umask 077 && mkdir -p "$dir")
bin/rosetta-audit --snapshot "$dir/before.ra1"
bin/rosetta-audit --compare "$dir/before.ra1"
bin/rosetta-audit --compare "$dir/before.ra1" --snapshot "$dir/after.ra1"
bin/rosetta-audit --compare "$dir/before.ra1" "$dir/after.ra1"
```

One input compares against a fresh scan. Two inputs compare saved files
offline, oldest first. For a fresh scan repeat the original mode and paths
in the same order. Use `--quick` for applications only. Output filters
do not narrow the inventory.

RA1 files are private **plaintext** (0600). They contain UTC time, escaped
paths, bundle IDs, versions, architectures and deep candidate classifications.
Keep files and diff output out of public issues and Git. The scanner never
executes snapshot contents. Live comparisons discard their temporary inventory
unless you request a new snapshot.

Applications match by path, then by unique bundle ID for moves. Components
match by owner and relative path, including non-code candidates. Changed
fields count individual differences. Missing entries alone cannot establish
an uninstall. Exit 0 includes successful comparisons with differences.
Exit 1 preserves partial coverage, including in saved snapshots. Exit 2
indicates invalid input, incompatible scope or a snapshot failure.

The comparison starts with totals, then groups changes by application or
standalone owner. Each deep group shows the Intel count before and after,
including unchanged Intel files. Relative paths use `+` for added, `-` for
missing and `~` for reclassified files. The markers `[+Intel]` and `[-Intel]`
track entries into and exits from the Intel-only count (x86_64 or i386).
For example, a helper changing from Intel to Universal leaves the count
even though its path remains present. Opposite changes can yield a zero net
difference. Main executables are reported separately.

### Deep scan (requires 0.2.0 or later)

```sh
bin/rosetta-audit --summary
bin/rosetta-audit --grouped --intel-only
bin/rosetta-audit --deep --intel-only
bin/rosetta-audit --deep --path "/Applications/Example.app"
bin/rosetta-audit --deep --path "/Library/Audio/Plug-Ins"
```

Use either `--quick` (default) or `--deep`. Deep mode keeps the app
summary and groups additional Intel-only files under their outer app
or standalone bundle. Roles are inferred from paths. `--intel-only`
keeps Intel component groups even when the parent has an ARM slice.
`--intel-details` adds installation clues for Intel main executables only.

#### Choosing a report

- `--summary` shows the executive summary and coverage gaps. It omits
  individual findings, but diagnostics can still contain private paths.
- `--grouped` shows one row per outer app or standalone item. Add
  `--intel-only` to keep Intel mains, groups with Intel files and gaps.
  `--intel-details` adds installation notes below Intel main rows.
- `--deep` lists the individual Intel files and evidence behind the counts.

Outside migration research, both compact views imply deep scanning and
exclude `--quick`. Choose just one. The summary excludes `--intel-details`.
Filtering never changes totals.

```text
Main           Intel   High Medium    Low  Application or standalone item
universal          3      1      0      2  /Applications/Example.app
intel              0      0      0      0  /Applications/Legacy.app
standalone         1      0      0      1  /Library/Extensions/Example.kext
```

Main is the architecture of the app entry point. Intel counts additional
Intel-only files and equals High + Medium + Low. In this example Legacy
has an Intel main and zero extra Intel files. Affected apps have at least
one embedded Intel file. Mixed apps are the subset with ARM-capable mains.
Standalone groups are counted separately. A dash indicates a skipped
component check. Counts marked incomplete are lower bounds.

By default, deep mode also checks existing Audio/Plug-Ins, Extensions,
DriverExtensions, PrivilegedHelperTools and Internet Plug-Ins under
/Library, plus ~/Library/Audio/Plug-Ins. Explicit paths replace all
defaults. Point to an app, a supported bundle or a directory containing
them. Loose files are considered only under PrivilegedHelperTools.

Candidates include executable files, framework binaries, files in
Contents/MacOS and Contents/Helpers, and .so, .node and .dylib files.
Resources, Headers, _CodeSignature and symlinks are skipped in component
discovery. Only Intel findings are listed. The deep summary counts
candidate files separately from main executables. `mixed_apps` counts
ARM64 or universal mains with Intel components.
Neither a mixed app nor a driver on disk proves Rosetta use.

#### Reading the context labels

Each Intel component gets one label describing the evidence for an ARM
alternative. The label is independent of migration priority. A low label
on a driver is a reason to check its loading status and hardware needs.

| Confidence | Evidence | Next check |
| --- | --- | --- |
| High | Same filename with a verified ARM slice in a parallel architecture directory, or an exact system Swift import in the local host's ARM slice | Verify the feature actually selects that implementation |
| Medium | A bundled `libswift*.dylib` in `Contents/Frameworks` without a confirmed system import | Check the host and indirect dependencies |
| Low | Only the component path and Intel architecture are known | Check how the component is loaded or invoked |

The scanner pairs `mac_x64` and `mac_x86_64` with `mac_arm64`, and
`x64` and `x86_64` with `arm64`. Both files must be directly inside
those sibling directories in the same scanned bundle. A matching name
does not guarantee equivalent behavior. Drivers and system extensions
always require separate investigation.

When the Command Line Tools copy of `otool` is already available, the
scanner reads the ARM64 imports of the bundle containing the Swift
library, including nested extensions. It looks for the exact filename
under `/usr/lib/swift/`. Missing tools or unreadable imports leave the
Swift finding at medium confidence. The scanner never invokes the
developer tools installer. The three context counts partition Intel
components only and do not change exit codes or quick scan results.

The `Formats` line groups candidates by the signature reported by macOS
`file`. ARM-capable Mach-O files, scripts, Windows/DOS executables,
ELF, media, text, metadata, archives and bytecode are counted separately.
Only Intel-only Mach-O files count toward `intel_components`. Archives
are not unpacked. The `Unrecognized` line breaks down the remaining
count into opaque or empty data, unsupported Mach-O architectures and
other signatures. These are heuristic labels, not compatibility verdicts.
The breakdown is a subtotal, so do not add it to `unrecognized` again.

Component checks stop after 30,000 candidates or five minutes, checked
between files. This is not a hard timeout on filesystem operations.
The main scan continues. A reached limit, traversal failure or read
error gives exit 1. Use narrower roots to investigate gaps.

### Quick scan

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
The outer app counts once. The scanner never launches apps or installs
tools. Use `--snapshot` for an RA1 inventory and explicit exports for reports.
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
From a Git checkout, run `/bin/bash tests/test_audit.sh` for generated fixtures. For issues,
share a synthetic reproduction and redacted counts. Output includes local
paths and may reveal personal information.

CI runs ShellCheck on Ubuntu. On macOS it checks source dates, formula
syntax, synthetic reports and the JSON contract for both the checkout and
packaged CLI. Run `/bin/bash scripts/test_reports.sh` for the complete
suite with an existing JSONSchemer installation. The scanner itself has no
validator dependency. CI does not scan the runner's apps or publish reports.

[Changelog](CHANGELOG.md) · [Release checks](docs/acceptance.md) · [Roadmap and packaging](docs/roadmap.md) · MIT
