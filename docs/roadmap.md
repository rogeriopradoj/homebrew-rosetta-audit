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

Follow the [acceptance gates](acceptance.md). The intended tap is
`rogeriopradoj/rosetta-audit`. Prepare the source asset from a clean
reviewed commit before committing the formula. Record the source commit
with the private build and retain the exact compressed file.

```sh
set -eo pipefail
source_commit=$(git rev-parse HEAD)
build="dist/$source_commit"
mkdir -p dist
mkdir "$build"
printf '%s\n' "$source_commit" > "$build/source-commit"
git archive --prefix=rosetta-audit-0.1.0/ "$source_commit" bin/rosetta-audit LICENSE README.md docs | gzip -n > "$build/rosetta-audit-0.1.0.tar.gz"
shasum -a 256 "$build/rosetta-audit-0.1.0.tar.gz"
```

The formula targets a versioned release asset. If source changes, rebuild
before release and update the checksum. Never replace a published asset.
