#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
cli=bin/rosetta-audit
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bundle() {
    base="$tmp/$1.app/Contents"
    mkdir -p "$base/MacOS"
    plutil -create xml1 "$base/Info.plist"
    plutil -insert CFBundleExecutable -string Main "$base/Info.plist"
    exe="$base/MacOS/Main"
}
# Minimal headers for file(1), never runnable programs.
thin() {
    printf '\317\372\355\376%b\0\0\1\003\0\0\0\2\0\0\0' "$1"
    printf '%016d' 0 | tr 0 '\000'
}
bundle 'ARM test ü'
thin '\014' > "$exe"
thin '\007' > "$base/MacOS/Helper"
bundle Intel
thin '\007' > "$exe"
bundle Legacy
printf '\316\372\355\376\7\0\0\0\3\0\0\0\2\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0' > "$exe"
bundle Both
{
    printf '\312\376\272\276\0\0\0\2'
    for cpu in '\7\0\0\0\3\0\0\0\060' '\14\0\0\0\0\0\0\0\120'; do
        printf '\1\0\0%b\0\0\0\040\0\0\0\0' "$cpu"
    done
    thin '\007'
    thin '\014'
} > "$exe"
bundle Multiline
{
    printf '\312\376\272\276\0\0\0\2'
    printf '\0\0\0\7\0\0\0\3\0\0\0\060\0\0\0\040\0\0\0\0'
    printf '\1\0\0\14\0\0\0\0\0\0\0\120\0\0\0\040\0\0\0\0'
    cat "$tmp/Legacy.app/Contents/MacOS/Main"
    printf '\0\0\0\0'
    thin '\014'
} > "$exe"
bundle Script
printf '#!/bin/sh\ntouch "%s/ran"\n' "$tmp" > "$exe"
chmod +x "$exe"
ln -s "$tmp" "$tmp/loop"
[[ $($cli --version) == 'rosetta-audit 0.1.0' ]]
$cli --help | grep -q Usage
out=$($cli --quick --path "$tmp")
echo "$out"
[[ $out == *'Total=6 arm64=1 universal=2 intel=1 i386=1 script=1 unknown=0' && ! -e $tmp/ran ]]
bundle Broken
echo garbage > "$exe"
bundle Linked
ln -s "$tmp/Intel.app/Contents/MacOS/Main" "$exe"
if out=$($cli --intel-only --path "$tmp"); then exit 1; else [[ $? == 1 ]]; fi
[[ $out == *unknown=2* && $out != *Both.app* && $out == *Intel.app* ]]
if $cli --path "$tmp/missing" --path "$tmp/Intel.app"; then exit 1; else [[ $? == 1 ]]; fi
if $cli --path; then exit 1; else [[ $? == 2 ]]; fi
echo PASS
