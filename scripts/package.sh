#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source_commit=$(git rev-parse HEAD)
git diff --quiet "$source_commit" -- bin LICENSE README.md CHANGELOG.md docs scripts || {
    echo 'Commit source changes before packaging.' >&2
    exit 1
}
/bin/bash scripts/check_sources.sh
build="dist/$source_commit"
name=rosetta-audit-0.7.0-dev
mkdir -p dist
mkdir "$build"
printf '%s\n' "$source_commit" > "$build/source-commit"
git archive --prefix="$name/" "$source_commit" bin/rosetta-audit LICENSE README.md CHANGELOG.md docs/acceptance.md docs/roadmap.md \
    docs/report.schema.json docs/runtime.schema.json docs/examples/synthetic-{quick,deep,research,compare,running,correlate}.{json,md} |
    gzip -n > "$build/$name.tar.gz"
# git reads the tar header only. Drain the stream so gzip can verify its CRC.
archive_commit=$(gzip -dc "$build/$name.tar.gz" | { git get-tar-commit-id; cat >/dev/null; })
[[ $archive_commit == "$source_commit" ]]
tar -xzf "$build/$name.tar.gz" -C "$build"
cli="$build/$name/bin/rosetta-audit"
test -x "$cli"
cmp bin/rosetta-audit "$cli"
[[ $("$cli" --version) == 'rosetta-audit 0.7.0-dev' ]]
shasum -a 256 "$build/$name.tar.gz"
