# Development plan

- 0.1.0 — Released main-executable scan and installation clues.
- 0.2.0 — Group Intel components by parent, check
  standalone drivers and plugins, and report deep scan limits.
- 0.3.0 — Private snapshots and grouped local comparisons. The original
  goal of distinguishing observed translation from possible dependencies
  remains open. See the [acceptance gates](acceptance.md).
- 0.4.0 — Offer opt-in migration research with dated sources.
- 0.5.0 — Add JSON and Markdown reports.
- 1.0.0 — Review coverage, support and maintenance needs.

## Release checklist

Follow the [acceptance gates](acceptance.md). The tap is
`rogeriopradoj/rosetta-audit`. Prepare the source asset from a clean
reviewed commit before committing the formula. Record the source commit
with the private build and retain the exact compressed file.

```sh
/bin/bash scripts/package.sh
/bin/bash tests/test_audit.sh "dist/$(git rev-parse HEAD)/rosetta-audit-0.2.0/bin/rosetta-audit"
```

The formula targets a versioned release asset. If source changes, rebuild
before release and update the checksum. Never replace a published asset.
