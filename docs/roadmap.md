# Development plan

- 0.1.0 — Quick main-executable scan. Before release, review partial
  coverage and validate on macOS CI. Local fixtures cover permission
  failures, wrapper layouts, linked paths and incomplete bundles.
- 0.2.0 — Group embedded components by parent and bound deep scans.
- 0.3.0 — Separate observed translation from possible dependencies.
- 0.4.0 — Offer opt-in migration research with dated sources.
- 0.5.0 — Add JSON, Markdown and optional local comparisons.
- 1.0.0 — Review coverage, support and maintenance needs.

## First release checklist

Confirm repository ownership, author identity and package name.
After publication approval, tag the tested main commit v0.1.0 and
publish release notes. Compute SHA-256 from the actual tagged archive.
In a follow-up commit add Formula/rosetta-audit.rb to this same tap
(rogeriopradoj/rosetta-audit). Use the fixed archive URL, verified digest,
MIT license, macOS requirement and bin.install "bin/rosetta-audit".
Test the installed command on a generated script bundle and assert
script=1. Review brew style and brew audit. Obtain installation approval
before installing and running brew test. Document installation only
after the qualified formula has passed.
