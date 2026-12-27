#!/bin/bash
# Run the full suite with mandatory offline Draft 2020-12 validation.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z ${SCHEMA_RUBY:-} ]]; then
    if ruby -rjson_schemer -e 'exit JSONSchemer.respond_to?(:valid_schema?) ? 0 : 1' 2>/dev/null; then
        SCHEMA_RUBY=$(command -v ruby)
    else
        # Reuse an existing Homebrew toolchain without invoking brew.
        for vendor in /opt/homebrew/Library/Homebrew/vendor /usr/local/Homebrew/Library/Homebrew/vendor; do
            portable="$vendor/portable-ruby/current/bin/ruby"
            [[ -x $portable ]] || continue
            abi=$("$portable" -rrbconfig -e 'puts RbConfig::CONFIG.fetch("ruby_version")')
            gems="$vendor/bundle/ruby/$abi"
            if GEM_HOME="$gems" "$portable" -rjson_schemer -e 'JSONSchemer.method(:valid_schema?)' 2>/dev/null; then
                SCHEMA_RUBY=$portable
                SCHEMA_GEMS=$gems
                break
            fi
        done
    fi
fi
: "${SCHEMA_RUBY:?JSONSchemer unavailable. Set SCHEMA_RUBY and optionally SCHEMA_GEMS.}"
export SCHEMA_RUBY SCHEMA_GEMS
version_output=$("${1:-bin/rosetta-audit}" --version)
export REPORT_VERSION="${version_output#rosetta-audit }"
if (($#)); then
    export REPORT_DOCS="${1%/bin/rosetta-audit}/docs"
else
    export REPORT_DOCS=docs
fi
exec /bin/bash tests/test_audit.sh "$@"
