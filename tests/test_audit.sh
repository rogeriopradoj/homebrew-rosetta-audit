#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
cli=${1:-bin/rosetta-audit}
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
[[ $($cli --version) == 'rosetta-audit 0.7.0-dev' ]]
$cli --help | grep -q Usage
# Substitute the probe boundary only in a disposable copy.
doctor_probe() {
    case "$1/$scenario" in
        hardware/restricted|translation/restricted|translation/intel) return 1 ;;
        hardware/intel) echo 0 ;;
        hardware/*) echo 1 ;;
        machine/intel|machine/translated) echo x86_64 ;;
        machine/*) echo arm64 ;;
        translation/translated|translation/conflict) echo 1 ;;
        translation/*) echo 0 ;;
        plist/missing-plist) return 1 ;;
        plist/*) echo ready ;;
        macho/missing-arm) echo 'Mach-O x86_64' ;;
        macho/*)
            if [[ $2 == '\007' ]]; then echo 'Mach-O x86_64'; else echo 'Mach-O arm64'; fi ;;
        swift/optional) return 1 ;;
        swift/*) return 0 ;;
        receipts/optional) return 1 ;;
        receipts/*) return 0 ;;
        process/blocked) echo 'private failure' >&2; return 1 ;;
        process/malformed) echo 'bad input' ;;
        process/intel|process/restricted) touch "$tmp/unexpected-probe"; return 1 ;;
        process/translated) echo '20000 98765 Sun Dec  6 09:32:01 2026 /private/Hidden.app/Contents/MacOS/Hidden' ;;
        process/*) echo '4004 98765 Sun Dec  6 09:32:01 2026 /private/Hidden' ;;
        *) return 1 ;;
    esac
}
doctor_listing() {
    [[ $scenario != listing-denied ]] || return 1
    /bin/ls "$@"
}
# Keep signature tests independent of the system magic database.
doctor_file() {
    case $scenario/${1##*/} in
        hints/fontconfig.bfc) echo 'raw G3 (Group 3) FAX' ;;
        hints/Conflict.net) echo 'Unexpected signature' ;;
        hints/Store) echo 'Java KeyStore' ;;
        hints/Metadata) echo 'Apple Desktop Services Store' ;;
        hints/Array) echo 'Hierarchical Data Format' ;;
        hints/Symbols) echo 'Microsoft Roslyn C' ;;
        hints/Unknown.xyz) echo 'Unexpected signature' ;;
        hints/Hidden.pem) echo 'Certificate, Version=3' ;;
        hints/Demo.ips) echo 'IPS patch file' ;;
        hints/Demo.ini) echo 'Generic INItialization configuration' ;;
        *) /usr/bin/file -b - ;;
    esac
}
declare -f doctor_probe doctor_listing doctor_file > "$tmp/doctor-cli"
mkdir -p "$tmp/Hidden/Apps" "$tmp/Hidden/Tools" "$tmp/Hidden/Caskroom"
# shellcheck disable=SC2016
sed -e 's/^doctor_probe() {/unused_probe() {/' -e 's|^application_root=/Applications|application_root="$HOME/Apps"|' \
    -e 's|^deep_locations=(/Library/.*|deep_locations=("$HOME/Tools")|' \
    -e 's|info=$(file -b -|info=$(doctor_file "$1"|' \
    -e 's|/bin/ls -f |doctor_listing -f |' "$cli" >> "$tmp/doctor-cli"
doctor_case() {
    local scenario=$1 expected=$2 pattern=$3 rc=0 result
    shift 3
    result=$(export scenario tmp; HOME="$tmp/Hidden" ROSETTA_AUDIT_CASKROOM="$tmp/Hidden/Caskroom" \
        /bin/bash "$tmp/doctor-cli" --doctor "$@" 2>&1) || rc=$?
    [[ $rc == "$expected" && $result == *"$pattern"* ]]
    [[ $result != *98765* && $result != *'private failure'* && $result != *Hidden* && $result != *09:32* && $result != *"$tmp"* ]] || return 1
    doctor_output=$result
}
doctor_case native 0 'Core checks ready.'
doctor_case native 0 'Hardware: Apple silicon | Execution: native'
doctor_case translated 0 'Execution: translated'
doctor_case intel 1 'Own process fields: not applicable'
doctor_case restricted 1 'Hardware: unknown'
doctor_case conflict 1 'Execution: unknown'
doctor_case optional 0 'Swift metadata tool: unavailable'
doctor_case missing-plist 1 'Plist extraction: unavailable'
doctor_case missing-arm 1 'Mach-O detection: unavailable'
doctor_case blocked 1 'Own process fields: unavailable'
doctor_case malformed 1 'Own process fields: unavailable'
doctor_case native 0 'Quick and correlation roots: 1 ready | 0 gaps | 1 optional absent'
doctor_case native 0 'Deep roots: 2 ready | 0 gaps | 2 optional absent'
doctor_case optional 0 'pkgutil: unavailable'
doctor_case native 0 'Caskroom (custom prefix): ready'
doctor_case listing-denied 1 'Custom #1: listing failed' --path "$tmp/Hidden/Apps"
doctor_case native 1 'Custom #2: absent' --path "$tmp/Hidden/Apps" --path "$tmp/Hidden/Missing"
doctor_case native 1 'Custom #1: filesystem root rejected' --path /
doctor_case native 1 'Custom #1: not a directory' --path "$tmp/doctor-cli"
doctor_case native 1 'Custom #1: symlink skipped' --path "$tmp/loop/."
doctor_case native 0 'Deep roots: 1 ready | 0 gaps | 0 optional absent' --path "$tmp/Hidden/Apps"
doctor_case native 2 Usage --path
doctor_case native 2 Usage --doctor
doctor_case native 2 Usage --include-names
doctor_case native 2 Usage --quick --deep
doctor_case native 2 Usage --deep --summary
doctor_case native 2 Usage --quick --json "$tmp/no-report"
doctor_case native 2 Usage --json "$tmp/no-report"
[[ ! -e $tmp/no-report ]]
if ((EUID != 0)); then
    chmod 100 "$tmp/Hidden/Tools"
    doctor_case native 1 'read denied'
    doctor_case native 1 'Deep roots: 1 ready | 1 gaps | 2 optional absent'
    chmod 400 "$tmp/Hidden/Tools"
    doctor_case native 1 'search denied' --path "$tmp/Hidden/Tools"
    doctor_case native 1 'parent inaccessible' --path "$tmp/Hidden/Tools/Missing"
    chmod 000 "$tmp/Hidden/Tools" "$tmp/Hidden/Caskroom"
    doctor_case native 1 'read and search denied'
    doctor_case native 0 'Caskroom (custom prefix): read and search denied' --path "$tmp/Hidden/Apps"
    chmod 700 "$tmp/Hidden/Tools" "$tmp/Hidden/Caskroom"
fi
[[ ! -e $tmp/unexpected-probe ]]
if "$cli" --doctor --snapshot "$tmp/no-snapshot" 2>/dev/null; then exit 1; else [[ $? == 2 ]]; fi
if "$cli" --running --doctor 2>/dev/null; then exit 1; else [[ $? == 2 ]]; fi
[[ ! -e $tmp/no-snapshot ]]
# Replace the process probes and clock delay in a disposable CLI copy.
# shellcheck disable=SC2016
sed -e 's|/usr/sbin/sysctl -n hw.optional.arm64|echo "$TEST_ARM"|' \
    -e 's|/bin/ps -ww -U "$UID" -o "$fields"|mock_processes "$fields"|' \
    -e 's|/bin/sleep "$interval"|mock_delay "$interval"|' \
    "$cli" > "$tmp/process-cli"
grep -Fq 'mock_processes ' "$tmp/process-cli"
mock_delay() {
    printf '%s\n' "$1" >> "$tmp/delays"
}
mock_processes() {
    : "${sample:?missing sample index}" "${samples:?missing sample count}"
    [[ $1 == "$TEST_FIELDS" ]] || return 2
    if [[ $sample == "${failed_sample:-0}" ]]; then return 1; fi
    if ((samples>1)); then
        case $sample in
            1) printf '%s\n' "$window_first" ;;
            2) printf '%s\n' "$window_second" ;;
            3) printf '%s\n' "$window_last" ;;
        esac
        return 0
    fi
    printf '%s\n' "$TEST_ROWS"
    return "$TEST_STATUS"
}
# Run a separate Bash process so EXIT cleanup sees the same scope as the CLI.
declare -f mock_processes mock_delay > "$tmp/mock-cli"
cat "$tmp/process-cli" >> "$tmp/mock-cli"
running_case() {
    local expected=$1 rc=0
    shift
    output=$(
        export tmp TEST_FIELDS TEST_ROWS TEST_STATUS failed_sample window_first window_second window_last
        TMPDIR="$tmp" /bin/bash "$tmp/mock-cli" "$@" 2>&1
    ) || rc=$?
    [[ $rc == "$expected" && $output != *'unbound variable'* ]]
    if compgen -G "$tmp/.rosetta-audit.*" >/dev/null; then exit 1; fi
}
export TEST_ARM=1
TEST_FIELDS=flags= TEST_STATUS=0
TEST_ROWS=$'4004\n10000\n20000\n0x00060001\n800a0000\nFFFFFFFF\n200000'
running_case 0 --running
[[ $output == *'processes: 7 | Translated: 4 | Unreadable rows: 0'* && $output != *executable* ]]
TEST_ROWS=4004
running_case 0 --running
[[ $output == *'Translated: 0 '* ]]
TEST_ROWS=$'4004\nbogus\n100020000'
running_case 1 --running
[[ $output == *'Unreadable rows: 2'* ]]
TEST_ROWS=''
running_case 1 --running
[[ $output != *'Translated: 0'* ]]
TEST_ROWS=20000 TEST_STATUS=1
running_case 1 --running
[[ $output == *'Process list unavailable'* ]]
TEST_STATUS=0 TEST_ARM=0
running_case 1 --running
[[ $output == *'Apple silicon'* ]]
TEST_ARM=1 TEST_FIELDS=flags=,comm=
TEST_ROWS=$'4004 /private/Native\n20001 /private/My App.app/Contents/Helper.app/Contents/MacOS/Test Helper\n20000 /private/tool'
running_case 0 --running --include-names
[[ $output == *'App #1 My App.app'* && $output == *'helper executable: Test Helper'* && $output == *'outside executable: tool'* ]]
[[ $output != *private* && $output != *Native* && $output != *Helper.app* ]]
TEST_ROWS='20000 -'
running_case 1 --include-names --running
[[ $output == *'Unavailable: 1'* && $output == *'No app attribution: 1'* ]]
TEST_ROWS=$'4004 /private/Native\n4004 short'
running_case 0 --grouped --running
[[ $output == *'Visible paths: 1/2 absolute'* && $output == *'coverage: not applicable'* ]]
# Two installations with the same basename must not merge. No executable
# needs to exist for metadata-based process attribution.
for location in first second; do
    folder="$tmp/runtime/$location/Example App.app/Contents"
    mkdir -p "$folder"
    plutil -create xml1 "$folder/Info.plist"
    plutil -insert CFBundleExecutable -string 'Real Main' "$folder/Info.plist"
done
first="$tmp/runtime/first/Example App.app/Contents"
second="$tmp/runtime/second/Example App.app/Contents"
TEST_ROWS="20000 $first/MacOS/Real Main
20000 $second/MacOS/Sidecar
20000 $first/Frameworks/Nested.app/Contents/MacOS/Real Main
20000 $first/MacOS/Sidecar
20000 $first/MacOS/Sidecar
4004 $second/MacOS/Real Main
20000 /private/Standalone"
running_case 0 --running --grouped
[[ $output == *'Visible paths: 7/7 absolute | Inside app bundles: 6'* ]]
[[ $output == *'Translated in apps: 5/6 | Main: 1 | Helper: 4 | Unknown role: 0'* && $output == *'Outside: 1 | Unavailable: 0'* ]]
[[ $output == *'App groups: 2 | Known roles within apps: 5/5'* ]]
[[ $output == *'App #1 | Processes: 4 | Main: 1 | Helper: 3'* && $output == *'App #2 | Processes: 1 | Main: 0 | Helper: 1'* ]]
[[ $output != *Example* && $output != *Sidecar* && $output != *Standalone* && $output != *"$tmp"* ]]
running_case 0 --include-names --running --grouped
[[ $output == *'App #2 Example App.app'* && $output == *'main executable: Real Main'* && $output != *"$tmp"* ]]
TEST_ROWS="20000 $tmp/runtime/Missing.app/Contents/MacOS/Missing
20000 short
20000 $first/../Other"
running_case 1 --running --grouped
[[ $output == *'Unknown role: 1'* && $output == *'Outside: 0 | Unavailable: 2'* ]]
[[ $output == *'Known roles within apps: 0/1'* ]]
rm -r "$tmp/runtime"
TEST_ROWS="20000 $tmp/Intel.app/Contents/MacOS/Main
20000 $tmp/Both.app/Contents/MacOS/Main
20000 $tmp/ARM test ü.app/Contents/MacOS/Helper
20000 $tmp/ARM test ü.app/Contents/MacOS/Helper
4004 $tmp/ARM test ü.app/Contents/MacOS/Main
20000 /elsewhere/Intel.app/Contents/MacOS/Main
20000 /private/tool"
running_case 0 --running --correlate --path "$tmp"
[[ $output == *'Inventory: 6 apps | Intel mains: 2 | With Intel components: 1'* ]]
[[ $output == *'Apps with translated main: 2 (Intel-only: 1) | With translated helpers: 1'* && $output == *'Helpers only: 1 | No matched observation: 3'* ]]
[[ $output == *'Matched processes: 2 main, 2 helper | Disk Intel: 3 | Universal: 1 | Review: 0'* ]]
[[ $output == *'App outside inventory: 1 | Outside bundles: 1'* ]]
[[ $output == *'Disk: arm64 | Intel components: 1 | Translated main: 0 | Helpers: 2'* ]]
[[ $output != *'.app'* && $output != *"$tmp"* && ! -e $tmp/ran ]]
running_case 0 --correlate --running --include-names --path "$tmp/Intel.app" --path "$tmp/Intel.app"
[[ $output == *'Intel.app | Disk: intel'* && $output == *'Inventory: 1 apps'* && $output != *"$tmp"* ]]
TEST_ROWS="20000 $tmp/ARM test ü.app/Contents/MacOS/Main
20000 $tmp/Intel.app/Contents/MacOS/Missing
20000 -"
running_case 1 --running --correlate --path "$tmp"
[[ $output == *'Review: 1'* && $output == *'Unresolved in app: 1'* && $output == *'Unavailable paths: 1'* ]]
TEST_ROWS=4004
running_case 0 --running --correlate --path "$tmp"
[[ $output == *'No matched observation: 6'* && $output == *'Translated: 0'* ]]
running_case 1 --running --correlate --path "$tmp/missing"
[[ $output == *'Partial coverage'* && $output != *"$tmp"* ]]
running_case 2 --correlate
running_case 2 --running --path "$tmp"
running_case 2 --running --correlate --snapshot "$tmp/forbidden"
TEST_FIELDS=flags=,pid=,lstart=,comm=
started='Sun Dec  6 09:32:01 2026'
main_path="$tmp/Intel.app/Contents/MacOS/Main"
helper_path="$tmp/ARM test ü.app/Contents/MacOS/Helper"
window_first="20000 40941 $started $main_path
20000 40942 $started $helper_path"
window_second="$window_first
20000 40943 $started $helper_path"
# A new start time distinguishes PID reuse from another sighting.
window_last="20000 40941 Sun Dec  6 09:32:07 2026 $main_path
4004 40942 $started $helper_path"
running_case 0 --running --samples 3 --interval 7 --summary
[[ $(cat "$tmp/delays") == $'7\n7' ]]
[[ $output == *'Usable samples: 3/3 | With translation: 3 | Peak translated: 3'* ]]
[[ $output == *'Translated sightings: 6 | Distinct instances: 4 | Repeat sightings: 2'* ]]
[[ $output == *'Translated in apps: 4/4 | Main: 2 | Helper: 2'* ]]
[[ $output != *40941* && $output != *'09:32'* && $output != *'App #'* && $output != *'.app'* ]]
running_case 0 --running --correlate --summary --samples 3 --path "$tmp"
[[ $output == *'Matched processes: 2 main, 2 helper'* && $output != *'App #'* ]]
[[ $output == *'Apps with translated main: 1 (Intel-only: 1) | With translated helpers: 1'* ]]
window_export() {
    local expected=$1 report=$2
    shift 2
    running_case "$expected" --running --samples 3 "$@" \
        --json "$tmp/$report.json" --markdown "$tmp/$report.md"
    [[ $(stat -f %Lp "$tmp/$report.json") == 600 && $(stat -f %Lp "$tmp/$report.md") == 600 ]]
    if grep -Eq '4094[123]|Sun Dec|/Contents/|/private/|/Users/' "$tmp/$report."{md,json}; then exit 1; fi
}
window_export 0 runtime-groups --grouped
window_export 0 runtime-summary --summary
window_export 0 runtime-correlation --correlate --path "$tmp" --include-names
window_export 0 runtime-brief --correlate --path "$tmp" --summary
running_case 2 --running --json "$tmp/runtime-groups.json"
running_case 2 --running --json - --markdown -
running_case 0 --running --samples 3 --summary --json -
[[ $output == '{"schema_version":2,'* && $output != *'Runtime executive'* ]]
running_case 0 --running --samples 3 --summary --markdown -
[[ $output == '# Rosetta Audit — Running'* ]]
failed_sample=2
window_export 1 runtime-partial --grouped
running_case 1 --running --samples 3 --grouped
[[ $output == *'Usable samples: 2/3'* && $output == *'Distinct instances: 3'* && $output == *'Partial window'* ]]
failed_sample=0
TEST_FIELDS=flags=,pid=,lstart=
window_first="20000 40941 $started"
window_second="$window_first"
window_last="$window_first"
window_export 0 runtime-flags
/usr/bin/ruby -rjson - "$tmp" <<'RUBY'
def window(name)
  base = File.join(ARGV.first, "runtime-#{name}")
  JSON.parse(File.read(base + ".json")).tap do |r|
    md = File.read(base + ".md")
    abort unless r["schema_version"] == 2 && md.include?(r["generated_at"])
    abort unless md.scan(/^\| [^|]+ \| (\d+) \|$/).flatten.map(&:to_i) == r["summary"].values
    abort if !r["include_names"] && (md + r.to_json).include?(".app")
  end
end
groups = window("groups")
abort unless groups["summary"].values_at("sightings", "distinct_instances", "repeat_sightings") == [6,4,2]
abort unless groups["items"].size == 2 && window("summary")["items"].empty?
named = window("correlation")
abort unless named["items"].any? { |item| item["name"] == "ARM test ü.app" && item["helper"] == 2 }
abort unless window("brief")["summary"] == named["summary"]
abort unless window("partial")["partial"] && window("partial")["summary"]["usable_samples"] == 2
abort unless window("flags")["view"] == "flags" && !window("flags")["summary"].key?("absolute_paths")
RUBY
running_case 0 --running --samples 2
[[ $output == *'Distinct instances: 1 | Repeat sightings: 1'* && $output != *40941* ]]
window_second='20000 bad identity'
running_case 1 --running --samples 2
[[ $output == *'Unreadable rows: 1'* && $output == *'Usable samples: 1/2'* ]]
window_first=''
running_case 1 --running --samples 2 --json "$tmp/unavailable.json"
[[ ! -e $tmp/unavailable.json ]]
running_case 1 --running --samples 2
[[ $output == *'No usable process observations'* && $output != *'Translated: 0'* ]]
for value in 0 -1 01 1.5 3601 123456789012345678901; do
    running_case 2 --running --samples "$value"
    running_case 2 --running --samples 2 --interval "$value"
done
running_case 2 --running --interval 2
running_case 2 --running --samples 2 --samples 2
running_case 2 --running --samples 2 --interval 2 --interval 1
running_case 2 --running --summary --include-names
running_case 2 --quick --samples 2
# A persistent translated instance among many native rows must stay unique.
TEST_FIELDS=flags=,pid=,lstart=,comm=
window_first=$(awk 'BEGIN { for (i=1; i<=600; i++)
    print (i==600 ? "0xA0000" : "4004"),i,"Sun Dec  6 09:32:01 2026 /Synthetic/App.app/Contents/Helpers/Task" }')
window_second=$window_first
window_last=$window_first
running_case 0 --running --samples 3 --summary
[[ $output == *'Process rows: 1800'* && $output == *'Distinct instances: 1 | Repeat sightings: 2'* ]]
[[ $output == *'Helper: 1'* && $output != *Synthetic* ]]
unset window_first window_second window_last
TEST_FIELDS=flags=,comm=
running_case 2 --running --grouped --grouped
running_case 2 --running --deep
running_case 2 --running --json "$tmp/forbidden" --markdown "$tmp/forbidden"
running_case 2 --running --running
[[ ! -e $tmp/forbidden ]]
out=$($cli --quick --path "$tmp")
echo "$out"
[[ $out == *'Total=6 arm64=1 universal=2 intel=1 i386=1 script=1 unknown=0' && ! -e $tmp/ran ]]
bundle Broken
echo garbage > "$exe"
bundle Linked
ln -s "$tmp/Intel.app/Contents/MacOS/Main" "$exe"
if out=$($cli --intel-only --path "$tmp"); then exit 1; else [[ $? == 1 ]]; fi
[[ $out == *unknown=2* && $out != *Both.app* && $out == *Intel.app* ]]
doctor_case native 1 'Main / linked (1)' --quick --path "$tmp/Linked.app"
doctor_case native 1 'Main / text (1)' --quick --path "$tmp/Broken.app"
doctor_case native 0 'No classification gaps' --quick --path "$tmp/Script.app"
[[ ! -e $tmp/ran ]]
if $cli --path "$tmp/missing" --path "$tmp/Intel.app"; then exit 1; else [[ $? == 1 ]]; fi
if $cli --path; then exit 1; else [[ $? == 2 ]]; fi
check_scan() {
    local expected=$1 pattern=$2 status=0 result
    shift 2
    result=$("$cli" "$@" 2>&1) || status=$?
    if [[ $status != "$expected" || $result != *"$pattern"* ]]; then
        printf 'Expected status %s and %s, got %s\n%s\n' "$expected" "$pattern" "$status" "$result" >&2
        exit 1
    fi
}

bundle Flat
mv "$base/Info.plist" "$tmp/Flat.app/"
printf '#!/bin/sh\nexit 0\n' > "$exe"
check_scan 0 'script=1 unknown=0' --path "$tmp/Flat.app"
echo broken > "$base/Info.plist"
check_scan 1 'invalid CFBundleExecutable' --path "$tmp/Flat.app"
doctor_case native 1 'Main / declaration (1)' --quick --path "$tmp/Flat.app"

wrapped="$tmp/Outer.app"
inner="$wrapped/Wrapper/Inner Name.app"
mkdir -p "$inner"
ln -s 'Wrapper/Inner Name.app' "$wrapped/WrappedBundle"
cp "$tmp/Intel.app/Contents/Info.plist" "$inner/Info.plist"
thin '\014' > "$inner/Main"
check_scan 0 'Total=1 arm64=1' --path "$wrapped"
thin '\007' > "$inner/Main"
check_scan 0 'intel=1' --intel-only --path "$wrapped"
chmod 000 "$inner/Main"
if [[ ! -r $inner/Main ]]; then
    check_scan 1 'unreadable' --path "$wrapped"
else
    echo 'SKIP permission test: privileged reader' >&2
fi
chmod 600 "$inner/Main"
plutil -replace CFBundleExecutable -string '../Main' "$inner/Info.plist"
check_scan 1 'invalid CFBundleExecutable' --path "$wrapped"
mv "$inner" "$tmp/Detached.app"
ln -s "$tmp/Detached.app" "$inner"
check_scan 1 'invalid wrapped bundle' --path "$wrapped"
ln -sfn 'Wrapper/../../Detached.app' "$wrapped/WrappedBundle"
check_scan 1 'invalid wrapped bundle' --path "$wrapped"
mv "$wrapped/Wrapper" "$tmp/Original"
ln -s "$tmp/Original" "$wrapped/Wrapper"
ln -sfn 'Wrapper/Inner Name.app' "$wrapped/WrappedBundle"
check_scan 1 'invalid wrapped bundle' --path "$wrapped"

bundle Incomplete
doctor_case native 1 'Main / wrapper (1)' --quick --path "$wrapped"
doctor_case native 1 'Main / executable_missing (1)' --quick --path "$tmp/Incomplete.app"
doctor_case native 1 'Discovery incomplete' --quick --path "$tmp/Hidden/Missing"
check_scan 1 'missing, unreadable or linked executable' --intel-only --path "$tmp/Incomplete.app"
check_scan 1 'Skipped invalid root' --path "$tmp/loop/"
check_scan 1 'Skipped invalid root' --path "$tmp/loop/././"
check_scan 0 'Total=1' --path "$tmp/Intel.app/./"
out=$(env -u HOME "$cli" --path "$tmp/Intel.app")
[[ $out == *'Total=1'* && $out == *'Intel.app'* ]]
# Never traverse the system root, even if this guard regresses.
root_probe() (
    # Invoked indirectly by the sourced CLI.
    # shellcheck disable=SC2317,SC2329
    find() { echo 'unexpected traversal'; return 1; }
    set +e
    # shellcheck source=/dev/null
    source "$cli" --path /./ --path /Applications/..
)
rc=0
out=$(root_probe 2>&1) || rc=$?
[[ $rc == 1 && $out == *'Skipped invalid root'* && $out != *'unexpected traversal'* ]]
check_scan 2 'Usage' --quick --version
check_scan 2 'Usage' --path --quick
check_scan 2 'Usage' --bad-option

export ROSETTA_AUDIT_CASKROOM=/
check_scan 2 'absolute path' --intel-details --path "$tmp/Intel.app"
export ROSETTA_AUDIT_CASKROOM="$tmp/Caskroom"
fixture="$tmp/Intel.app"
plist="$fixture/Contents/Info.plist"
plutil -insert CFBundleVersion -string 42 "$plist"
check_scan 0 'version=42 executable=Main' --intel-details --path "$fixture"
plutil -insert CFBundleShortVersionString -string 1.2 "$plist"
mkdir -p "$ROSETTA_AUDIT_CASKROOM/sample/1.2/subdir"
ln -s "$tmp/elsewhere/Intel.app" "$ROSETTA_AUDIT_CASKROOM/sample/1.2/Intel.app"
check_scan 0 'Origin unverified' --intel-details --path "$fixture"
ln -s "$fixture" "$ROSETTA_AUDIT_CASKROOM/sample/1.2/subdir/Intel.app"
out=$($cli --intel-details --path "$fixture" --path "$tmp/Both.app")
[[ $out == *'Caskroom link: sample'* && $out == *'version=1.2 executable=Main'* ]]
[[ $out == *'Intel main executables: 1'* && $out != *Both.app* && $out == *'Total=2'* ]]
mkdir "$fixture/Contents/_MASReceipt"
touch "$fixture/Contents/_MASReceipt/receipt"
check_scan 0 'App Store receipt present' --intel-details --path "$fixture"
plutil -insert CFBundleIdentifier -string com.codeweavers.CrossOverHelper.example "$plist"
check_scan 0 'CrossOver launcher' --intel-details --path "$fixture"
check_scan 1 'unknown=1' --intel-details --path "$fixture" --path "$tmp/Incomplete.app"
out=$($cli --intel-only --path "$fixture")
[[ $out != *version=* && $out != *'Caskroom link'* ]]

# Run the actual CLI in a subshell with only pkgutil replaced.
mock_scan() (
    # Called by the sourced CLI.
    # shellcheck disable=SC2317,SC2329
    pkgutil() {
        case $1 in
            --pkg-info)
                printf 'package-id: %s\nvolume: /\nlocation: %s\n' "$2" "${tmp#/}" ;;
            --files)
                case $2 in
                    org.example.editor) echo 'Intel.app/Contents/Info.plist' ;;
                    org.example.other) echo 'Other/Intel.app/Contents/Info.plist' ;;
                    *) echo 'Intel.app/Contents/Info.plist' ;;
                esac ;;
            --file-info) return 0 ;;
        esac
    }
    set +e
    # shellcheck source=/dev/null
    source "$cli" --intel-details --path "$fixture"
)
meta=$ROSETTA_AUDIT_CASKROOM/editor/.metadata
mkdir -p "$meta/1/20260101/Casks"
legacy="$meta/1/20260101/Casks/editor.json"
echo '{"artifacts":[{"uninstall":[{"pkgutil":"org.example.editor"}]}]}' > "$legacy"
out=$(mock_scan)
[[ $out == *'Cask + receipt: editor (org.example.editor)'* ]]
receipt="$meta/INSTALL_RECEIPT.json"
echo '{"uninstall_artifacts":[{"uninstall":[{"pkgutil":["org.example.other","org.*"]}]}]}' > "$receipt"
out=$(mock_scan)
[[ $out != *'Cask + receipt:'* ]]
echo '{"uninstall_artifacts":[{"uninstall":[{"pkgutil":["org.example.other","org.example.editor"]}]}]}' > "$receipt"
out=$(mock_scan)
[[ $out == *'Cask + receipt: editor (org.example.editor)'* && $out != *org.example.other* ]]
[[ $out == *'Installation clues: 1 | Origin unverified: 0'* ]]
check_scan 0 'ARM test ü.app' --path "$tmp/ARM test ü.app"
check_scan 2 Usage --quick --deep
bundle 'Mixed App'
thin '\014' > "$exe"
mkdir -p "$base/Frameworks/Test.framework/Versions/A" "$base/PlugIns/X.plugin/Contents/MacOS" "$base/Helpers" "$tmp/Sound.driver/Contents/MacOS"
fw="$base/Frameworks/Test.framework/Versions/A/Test"
thin '\007' > "$fw"
chmod +x "$fw"
ln -s Versions/A/Test "$base/Frameworks/Test.framework/Test"
thin '\007' > "$base/PlugIns/X.plugin/Contents/MacOS/X"
thin '\007' > "$base/Helpers/Tool"
chmod +x "$base/Helpers/Tool"
thin '\007' > "$base/MacOS/lib.so"
thin '\007' > "$tmp/Sound.driver/Contents/MacOS/Sound"
ln -s "$tmp" "$base/Helpers/Loop"
args=(--path "$tmp/Mixed App.app" --path "$tmp/Sound.driver" --path "$fixture")
out=$($cli --deep --intel-only "${args[@]}")
echo "$out"
[[ $out == *'intel_components=5 mixed_apps=1'* && $out == *'Total=2 arm64=1 universal=0 intel=1'* ]]
for role in driver framework helper plugin library; do [[ $out == *"  $role"* ]]; done
[[ $out == *'Components [main=arm64]'* && $out != *Loop* ]]
out=$($cli --quick "${args[@]}")
[[ $out != *Components* && $out != *intel_components* ]]
check_scan 0 'intel_components=0' --deep --path "$fixture"
chmod 000 "$fw"
if [[ ! -r $fw ]]; then check_scan 1 'errors=1' --deep --path "$tmp/Mixed App.app"; fi
chmod 700 "$fw"
cp "$tmp/Legacy.app/Contents/MacOS/Main" "$tmp/Both.app/Contents/MacOS/Legacy"
out=$($cli --deep --intel-only --path "$tmp/Both.app")
[[ $out == *'Components [main=universal]'* && $out == *'i386  Contents/MacOS/Legacy'* ]]
[[ $out == *'intel_components=1 mixed_apps=1'* ]]
cp "$fixture/Contents/MacOS/Main" "$tmp/Incomplete.app/Contents/MacOS/Tool"
check_scan 1 'Components [main=unknown]' --deep --path "$tmp/Incomplete.app"
cp "$tmp/Script.app/Contents/MacOS/Main" "$base/Helpers/Script"
mkdir "$base/Resources"
cp "$fw" "$base/Resources/Skipped"
out=$($cli --deep --intel-details "${args[@]}")
[[ $out == *'intel_components=5 mixed_apps=1'* && $out == *'Installation clues: 1'* ]]
[[ ! -e $tmp/ran && $out != *Skipped* ]]
bundle Formats
thin '\014' > "$exe"
printf 'plain text\n' > "$base/MacOS/fake.dylib"
printf '<svg xmlns="http://www.w3.org/2000/svg"></svg>' > "$base/MacOS/icon"
printf '\177ELF\002\001\001' > "$base/MacOS/foreign"
printf '\000\000\000\000' > "$base/MacOS/opaque"
printf '#!/bin/sh\nexit 1\n' > "$base/MacOS/script"
thin '\014' > "$base/MacOS/native"
thin '\007' > "$base/MacOS/helper"
out=$($cli --deep --path "$tmp/Formats.app")
echo "$out" | tail -3
[[ $out == *'candidates=7 intel_components=1 mixed_apps=1 unrecognized=1'* ]]
[[ $out == *'arm_capable=1 scripts=1 pe_dos=0 elf=1 media=1 text=1'* ]]
[[ $out == *'opaque=1 unsupported_macho=0 other=0'* ]]
# A foreign x86-64 executable and a PowerPC Mach-O are not Intel macOS hits.
{
    printf 'MZ'
    dd if=/dev/zero bs=1 count=58 2>/dev/null
    printf '\100\0\0\0PE\0\0\144\206\001\0'
    dd if=/dev/zero bs=1 count=12 2>/dev/null
    printf '\360\0\002\0\013\002'
    dd if=/dev/zero bs=1 count=300 2>/dev/null
} > "$base/MacOS/foreign.exe"
thin '\022' > "$base/MacOS/PowerPC"
out=$($cli --deep --intel-only --path "$tmp/Formats.app")
[[ $out == *'candidates=9 intel_components=1 mixed_apps=1 unrecognized=2'* ]]
[[ $out == *'pe_dos=1 elf=1'* && $out == *'opaque=1 unsupported_macho=1 other=0'* ]]
doctor_case native 0 'Component candidates: 9 | Unrecognized: 2 | Errors: 0' --deep --path "$tmp/Formats.app"
[[ $doctor_output == *'Executive summary | Advisories only'*'2 to verify | 0 to protect | 0 resource clues'* ]]
doctor_case native 0 'File / unsupported_macho (1)' --deep --path "$tmp/Formats.app"
doctor_case native 0 'File / opaque_no_suffix (1)' --deep --path "$tmp/Formats.app"
doctor_case native 0 'No classification gaps' --quick --path "$tmp/Formats.app"
[[ $doctor_output == *'Executive summary | No gaps detected'* && $doctor_output != *'Unrecognized files by priority'* ]]
doctor_case restricted 1 'Executive summary | Incomplete coverage' --quick --path "$tmp/Formats.app"
bundle Context
thin '\014' > "$exe"
dir="$base/Frameworks"
mkdir -p "$dir/mac_x64" "$dir/mac_arm64"
thin '\007' > "$dir/mac_x64/Example.dylib"
thin '\014' > "$dir/mac_arm64/Example.dylib"
thin '\007' > "$dir/libswiftExample.dylib"
thin '\007' > "$base/MacOS/Utility"
out=$($cli --deep --intel-only --path "$tmp/Context.app" --path "$tmp/Sound.driver")
[[ $out == *'Context high=1 medium=1 low=2'* ]]
[[ $out == *'high: ARM-capable sibling: Contents/Frameworks/mac_arm64/Example.dylib'* ]]
[[ $out == *'medium: bundled Swift library name'* && $out == *'low: driver or extension path'* ]]
[[ $out == *'intel_components=4 mixed_apps=1'* ]]
thin '\007' > "$dir/mac_arm64/Example.dylib"
check_scan 0 'Context high=0 medium=1 low=3' --deep --path "$tmp/Context.app"
mv "$dir/mac_arm64" "$tmp/Detached"
thin '\014' > "$tmp/Detached/Example.dylib"
ln -s "$tmp/Detached" "$dir/mac_arm64"
check_scan 0 'Context high=0 medium=1 low=2' --deep --path "$tmp/Context.app"
out=$($cli --quick --path "$tmp/Context.app")
[[ $out != *'Context high='* ]]
# Minimal ARM64 Mach-O header and one 64-byte LC_LOAD_DYLIB command.
# This fixture has no executable code and is only read by file and otool.
{
    printf '\317\372\355\376\014\0\0\1\0\0\0\0\2\0\0\0\1\0\0\0\100\0\0\0\0\0\0\0\0\0\0\0'
    printf '\014\0\0\0\100\0\0\0\030\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0'
    printf '%-40s' '/usr/lib/swift/libswiftExample.dylib' | tr ' ' '\000'
} > "$exe"
thin '\007' > "$dir/libswiftExampleExtra.dylib"
nested="$base/PlugIns/Example.appex/Contents"
mkdir -p "$nested/Frameworks" "$nested/MacOS"
cp "$base/Info.plist" "$nested/Info.plist"
thin '\007' > "$nested/MacOS/Main"
thin '\007' > "$nested/Frameworks/libswiftExample.dylib"
out=$($cli --deep --path "$tmp/Context.app")
if [[ -x /Library/Developer/CommandLineTools/usr/bin/otool ]]; then
    [[ $out == *'Context high=1 medium=2 low=2'* ]]
    [[ $out == *'high: ARM host references /usr/lib/swift/libswiftExample.dylib'* ]]
else
    [[ $out == *'Context high=0 medium=3 low=2'* ]]
fi
[[ $out == *'Example.appex/Contents/Frameworks/libswiftExample.dylib [medium:'* ]]
[[ $out == *'libswiftExampleExtra.dylib [medium:'* ]]

# Check independent application and standalone counts across report views.
out=$($cli --grouped --intel-only "${args[@]}")
echo "$out"
[[ $out != *'Contents/MacOS/'* && $out == *'Mixed App.app'* ]]
[[ $out == *'Embedded Intel files: 4 | Affected apps: 1 | Standalone Intel files: 1 | Standalone groups: 1'* ]]
printf '%s\n' "$out" | awk '
    /^arm64 +4 +0 +0 +4 / { mixed++ }
    /^standalone +1 +0 +0 +1 / { driver++ }
    /^intel +0 +0 +0 +0 / { main++ }
    END { exit !(mixed == 1 && driver == 1 && main == 1) }'
summary=$($cli --deep --summary "${args[@]}")
[[ $summary == *'Applications: 2 | Intel mains: 1 | Mixed apps: 1 | Unresolved mains: 0'* ]]
[[ $summary == *'5 Intel components: 0 high | 0 medium | 5 low'* ]]
[[ $summary != *'.app'* && $summary != *'.driver'* ]]
check_scan 1 'Partial coverage' --summary --path "$tmp/missing"
check_scan 1 'Incomplete.app' --grouped --intel-only --path "$tmp/Incomplete.app"
check_scan 1 'Unresolved mains: 1' --summary --path "$tmp/Incomplete.app"
check_scan 0 'Installation clues: 1' --grouped --intel-details "${args[@]}"
check_scan 2 Usage --summary --grouped
check_scan 2 Usage --summary --intel-details
check_scan 2 Usage --quick --grouped
check_scan 2 Usage --summary --quick
mkdir "$tmp/Empty"
check_scan 0 'Applications: 0' --summary --path "$tmp/Empty"
check_scan 0 '0 Intel components' --summary --path "$tmp/Script.app"
full=$($cli --deep "${args[@]}")
[[ ${full#*Executive summary} == "${out#*Executive summary}" ]]
# Lower the candidate budget only in an isolated copy of the CLI.
sed 's/checked >= 30000/checked >= 1/' "$cli" > "$tmp/limited"
chmod +x "$tmp/limited"
cli="$tmp/limited"
check_scan 1 'Limit reached: yes' --summary "${args[@]}"
check_scan 1 'Scan limit reached: split the scan' --doctor --deep "${args[@]}"
check_scan 1 'Gap: incomplete component count' --grouped "${args[@]}"
check_scan 1 'Partial coverage' --grouped --intel-only "${args[@]}"
cli=${1:-bin/rosetta-audit}
mkdir "$tmp/Samples"
bundle Editor
thin '\007' > "$exe"
thin '\007' > "$base/MacOS/Helper"
plutil -insert CFBundleIdentifier -string org.example.editor "$base/Info.plist"
plutil -insert CFBundleShortVersionString -string 1.0 "$base/Info.plist"
mv "$tmp/Editor.app" "$tmp/Samples/"
before="$tmp/before.ra1"
after="$tmp/after.ra1"
check_scan 0 'snapshot saved' --path "$tmp/Samples" --snapshot "$before"
[[ $(stat -f %Lp "$before") == 600 ]]
check_scan 2 'already exists' --path "$tmp/Samples" --snapshot "$before"
check_scan 0 'Changed fields=0' --path "$tmp/Samples" --compare "$before"
mv "$tmp/Samples/Editor.app" "$tmp/Samples/New Name.app"
base="$tmp/Samples/New Name.app/Contents"
thin '\014' > "$base/MacOS/Main"
plutil -replace CFBundleShortVersionString -string 2.0 "$base/Info.plist"
mv "$base/MacOS/Helper" "$tmp/old-helper"
thin '\014' > "$base/MacOS/New"
check_scan 0 'moved=1' --path "$tmp/Samples" --compare "$before" --snapshot "$after"
out=$("$cli" --compare "$before" "$after")
echo "$out"
[[ $out == *'Components added=1 missing=1 | Changed fields=2'* ]]
[[ $out == *'Intel components: 1 -> 0 (net -1)'* ]]
[[ $out == *'Moved from: '*Editor.app*'Version: 1.0 -> 2.0'*'- Contents/MacOS/Helper (intel) [-Intel]'* ]]
[[ $(grep -c '^App:' <<< "$out") == 1 ]]
check_scan 0 'No changes detected.' --compare "$before" "$before"
"$cli" --compare "$before" "$after" --json "$tmp/move.json" --markdown "$tmp/move.md"
"$cli" --compare "$before" "$after" --include-names --json "$tmp/named-move.json" --markdown "$tmp/named-move.md"
"$cli" --compare "$after" --path "$tmp/Samples" --json "$tmp/same.json" --markdown "$tmp/same.md"
# Isolate default roots, including a directory only selected in deep mode.
mkdir -p "$tmp/home/Library/Audio/Plug-Ins" "$tmp/home/Apps"
# The isolated copy must expand HOME at run time.
# shellcheck disable=SC2016
sed -e 's|^application_root=/Applications|application_root="$HOME/Apps"|' -e 's|^deep_locations=(/Library/.*|deep_locations=()|' "$cli" > "$tmp/defaults"
# shellcheck disable=SC2016
grep -Fq 'application_root="$HOME/Apps"' "$tmp/defaults"
grep -Fq 'deep_locations=()' "$tmp/defaults"
HOME="$tmp/home" /bin/bash "$tmp/defaults" --snapshot "$tmp/default.ra1" >/dev/null
HOME="$tmp/home" /bin/bash "$tmp/defaults" --compare "$tmp/default.ra1" --json "$tmp/default.json"
check_scan 2 Usage --compare "$before" --snapshot "$tmp/unused" --json -
check_scan 2 Usage --compare "$before" "$after" --research --json -
check_scan 2 'scope or mode mismatch' --quick --path "$tmp/Samples" --compare "$after"
check_scan 2 'scope or mode mismatch' --path "$tmp/Empty" --compare "$after"
sed '$d' "$before" > "$tmp/truncated"
check_scan 2 'incomplete snapshot' --compare "$before" "$tmp/truncated"
check_scan 2 'incomplete snapshot' --compare "$before" "$tmp/truncated" --json "$tmp/invalid.json"
[[ ! -e $tmp/invalid.json ]]
sed 's/^END.*/END	0	1	999/' "$before" > "$tmp/bad-count"
check_scan 2 'count mismatch' --compare "$before" "$tmp/bad-count"
sed '1s/deep/quick/' "$before" > "$tmp/bad-mode"
check_scan 2 'malformed record' --compare "$tmp/bad-mode" "$tmp/bad-mode"
sed 's/^END	0/END	1/' "$before" > "$tmp/partial-copy"
check_scan 1 'Partial coverage' --compare "$before" "$tmp/partial-copy"
check_scan 1 'Partial coverage' --compare "$tmp/partial-copy" "$before"
check_scan 1 'Partial audit' --compare "$tmp/partial-copy" "$before" --json "$tmp/partial.json" --markdown "$tmp/partial.md"
check_scan 1 'snapshot saved' --snapshot "$tmp/partial" --path "$tmp/Incomplete.app"
check_scan 1 'Partial coverage' --compare "$tmp/partial" "$tmp/partial"
ln -s "$before" "$tmp/link"
check_scan 2 'Invalid snapshot input' --compare "$tmp/link" "$after"
check_scan 2 'already exists' --snapshot "$tmp/link"
check_scan 0 'snapshot saved' --quick --path "$tmp/Samples" --snapshot "$tmp/quick"
mv "$tmp/Samples/New Name.app" "$tmp/Moved.app"
mv "$tmp/Intel.app" "$tmp/Samples/"
check_scan 0 'Apps added=1 missing=1 moved=0 | Components added=0 missing=0' --quick --path "$tmp/Samples" --compare "$tmp/quick"
"$cli" --quick --path "$tmp/Samples" --compare "$tmp/quick" --json "$tmp/quick-diff.json" --markdown "$tmp/quick-diff.md"
[[ $out != *'Intel components:'* ]]

# Two opposite transitions cancel globally. Keep each owner visible.
for stage in old new; do
    first=intel second=arm64
    if [[ $stage == new ]]; then first=universal; second=i386; fi
    {
        printf 'RA1\tdeep\t2026-01-01T00:00:00Z\nR\t/Examples\n'
        printf 'A\t/Examples/A.app\tarm64\torg.example.a\t1\n'
        printf 'A\t/Examples/B.app\tarm64\torg.example.b\t1\n'
        printf 'C\t/Examples/A.app\tHelper\t%s\n' "$first"
        printf 'C\t/Examples/B.app\tHelper\t%s\n' "$second"
        printf 'C\t/Examples/A.app\tStable\tintel\n'
        printf 'C\t/Examples/Audio.driver\tPlugin\t%s\n' "$stage" | sed 's/old$/arm64/;s/new$/universal/'
        printf 'END\t0\t2\t4\n'
    } > "$tmp/$stage.ra1"
done
out=$("$cli" --compare "$tmp/old.ra1" "$tmp/new.ra1")
expected='Apps added=0 missing=0 moved=0 | Components added=0 missing=0 | Changed fields=3
Intel components: 2 -> 2 (net +0)
Entered Intel count: 1 | Left Intel count: 1

App: /Examples/A.app
  Intel components: 2 -> 1 (net -1)
  ~ Helper: intel -> universal [-Intel]

App: /Examples/B.app
  Intel components: 0 -> 1 (net +1)
  ~ Helper: arm64 -> i386 [+Intel]

Standalone: /Examples/Audio.driver
  Intel components: 0 -> 0 (net +0)
  ~ Plugin: arm64 -> universal'
diff -u <(echo "$expected") <(echo "$out")
"$cli" --compare "$tmp/old.ra1" "$tmp/new.ra1" --json - --markdown "$tmp/offset.md" > "$tmp/offset.json"
/usr/bin/ruby -rjson - "$tmp" <<'RUBY'
Dir.chdir(ARGV[0]) do
  def read_report(base)
    data = JSON.parse(File.read(base+".json"))
    md = File.read(base+".md")
    abort unless data["mode"] == "compare" && data["summary"]["changed_owners"] == data["items"].size
    abort unless data["summary"].all? { |k,v| md.downcase.include?("| "+k.tr("_"," ")+" | "+v.to_s+" |") }
    abort unless md.include?("## Changes by owner") && md.include?("**Changed owners: "+data["items"].size.to_s+"**")
    abort if (md+data.to_s).include?(Dir.pwd) || (md+data.to_s).include?("org.example")
    data
  end
  moved = read_report("move")["items"].first
  abort unless moved["status"] == "moved" && moved["version_changed"] && moved["intel_delta"] == -1
  abort unless moved["components"].map { |x| x["status"] } == %w[missing added]
  abort if (File.read("move.md")+moved.to_s).match?(/Editor|Helper|\.app/)
  named = read_report("named-move")["items"].first
  abort unless named["previous_name"] == "Editor.app" && named["components"].first["name"] == "Helper"
  abort unless read_report("same")["items"].empty? && File.read("same.md").include?("No changes detected")
  abort unless read_report("partial")["partial"] && File.read("partial.md").include?("Partial coverage")
  quick = read_report("quick-diff")
  abort unless quick["view"] == "quick" && quick["items"].map { |row| row["status"] }.sort == %w[added missing]
  abort if quick["summary"].key?("intel_delta") || quick["items"].any? { |row| row.key?("components") }
  offsets = read_report("offset")
  abort unless offsets["items"].map { |row| row["intel_delta"] } == [-1,1,0]
  abort unless offsets["items"].last["status"] == "standalone" && offsets["summary"]["intel_delta"] == 0
end
RUBY

# Synthetic bundles only. Match identifiers even after a rename, never filenames.
mkdir "$tmp/Research"
research_bundle() {
    bundle "$1"
    thin "$2" > "$exe"
    if [[ -n $3 ]]; then
        plutil -insert CFBundleIdentifier -string "$3" "$base/Info.plist"
    fi
    mv "$tmp/$1.app" "$tmp/Research/"
}
research_bundle Renamed '\007' com.microsoft.VSCode
research_bundle Player '\007' org.openemu.OpenEmu
research_bundle OpenEmu '\007' org.openemu.OpenEmu.fake
research_bundle Anonymous '\007' ''
research_bundle Native '\014' com.microsoft.VSCode
research_bundle Launcher '\007' "https://example.invalid/\$(touch '$tmp/ran')"
scope=(--path "$tmp/Research")
out=$("$cli" --quick --research "${scope[@]}")
[[ $out == *'same-product=1 alternatives=1 unverified=3'* ]]
[[ $out == *'Same-product: Visual Studio Code'* && $out == *'Alternative: RetroArch'* ]]
[[ $out == *'missing or unreadable bundle ID'* && $out != *Native.app* && $out != *example.invalid* ]]
[[ $(grep -Ec '^  Source reviewed [0-9]{4}-[0-9]{2}-[0-9]{2}: https://' <<< "$out") == 2 ]]
[[ $out == *'https://docs.libretro.com/guides/install-macos/'* ]]
plain=$("$cli" --intel-only "${scope[@]}")
[[ $plain != *'Source reviewed'* && $plain != *'Migration leads'* ]]
[[ ${out##*Total=} == "${plain##*Total=}" ]]
# Exercise every remaining mapping, including aliases and IDs with spaces.
research_bundle ClientA '\007' com.jetpackduba.gitnuro
research_bundle ClientB '\007' com.github.Murmele.Gittyup
research_bundle Game '\007' com.mojang.minecraftlauncher
research_bundle Video '\007' de.clipgrab.ClipGrab
research_bundle Library '\007' com.amazon.SendToKindle
research_bundle Transfer '\007' com.amazon.UsbFileManager
research_bundle Receiver '\007' 'com.Logitech.Control Center.LCC Connection Utility'
research_bundle Pairing '\007' com.logitech.unifying.assistant
research_bundle WrongCase '\007' com.microsoft.vscode
out=$("$cli" --research "${scope[@]}")
[[ $out == *'same-product=1 alternatives=9 unverified=4'* ]]
[[ $(grep -Ec '^  Source reviewed [0-9]{4}-[0-9]{2}-[0-9]{2}: https://' <<< "$out") == 10 ]]
for candidate in 'GitHub Desktop' 'calibre' 'Logi Options+'; do
    [[ $(grep -Fc "Alternative: $candidate (" <<< "$out") == 2 ]]
done
[[ $out == *'Alternative: Prism Launcher ('* && $out == *'Alternative: yt-dlp ('* ]]
[[ $out == *'https://github.com/apps/desktop'* && $out == *'Getting-Started-Logi-Options'* ]]
[[ $out == *'Email delivery depends'* && $out == *'USB ebook transfer only'* ]]
[[ $(grep -Ec '^  Workflow reviewed [0-9]{4}-[0-9]{2}-[0-9]{2}: https://manual.calibre-ebook.com/faq.html$' <<< "$out") == 2 ]]
[[ $(grep -Fc 'Source reviewed' <<< "$out") == $(grep -Fc '  Check: ' <<< "$out") ]]
[[ $out == *'Confidence: high=10 medium=0 low=0 none=4'* ]]
[[ $out == *'Functional fit: core=1 partial=9 unknown=4'* ]]
mv "$tmp/Research" "$tmp/Initial"
mkdir "$tmp/Research"
research_bundle Arcade '\007' com.fightcade2
research_bundle Globe '\007' com.Google.GoogleEarthPro
research_bundle Reader '\007' 'HTML Mangareader'
research_bundle Archive '\007' https://git.io/hakuneko
research_bundle Tax '\007' com.apple.ScriptEditor.id.IRPF2022
research_bundle Watch '\007' io.rave.desktop
research_bundle Recovery '\007' com.reiboot.ReiBoot
research_bundle Rename '\007' com.simplestfilerenamer.simplestfilerenamer
research_bundle Maintenance '\007' com.logitech.LCC-Unstaller
research_bundle Signing '\007' com.lacunasoftware.webpki
research_bundle powershell '\007' com.codeweavers.CrossOverHelper.example
research_bundle Console '\007' com.codeweavers.CrossOverHelper.synthetic
helper="$tmp/Research/Console.app/Contents"
plutil -insert CXOriginalMenuName -string powershell "$helper/Info.plist"
check_scan 0 'unverified=1' --research --path "$tmp/Research/Console.app"
mv "$helper/MacOS/Main" "$helper/MacOS/Menu Helper"
plutil -replace CFBundleExecutable -string 'Menu Helper' "$helper/Info.plist"
out=$("$cli" --research "${scope[@]}")
[[ $out == *'same-product=1 alternatives=4 unverified=3 built-in=3 web=1'* ]]
[[ $out == *'Confidence: high=2 medium=6 low=1 none=3'* ]]
[[ $out == *'Functional fit: core=1 partial=8 unknown=3'* ]]
[[ $(grep -Ec '^  Source reviewed [0-9]{4}-[0-9]{2}-[0-9]{2}: https://' <<< "$out") == 12 ]]
[[ $(grep -Fc 'Alternative: PowerShell' <<< "$out") == 1 ]]
[[ $out == *'Restore erases data.'* && $out == *'Web: Google Earth on web'* ]]
[[ $out == *'Same-product: Web PKI (dedicated ARM64 installer since 2.15.0)'* ]]
[[ $out == *'Unverified: Legacy LCC maintenance tool'* && $out == *'Unverified: IRPF 2022'* ]]
[[ $out == *'Unverified: CrossOver launcher'* ]]
report=$("$cli" --summary --research "${scope[@]}")
[[ $report == *'Catalog coverage: 9/12 (75.0%)'* ]]
[[ $report == *'same-product builds=1 | compare workflows=7 | verify indirect hints=1 | investigate gaps=3'* ]]
[[ $report != *'.app'* && $report != *'https://'* && $report != *'Deep candidates'* ]]
diff -u <(sed -n "/^Migration executive summary/,/^Review:/p" <<< "$out") <(sed -n "/^Migration executive summary/,/^Review:/p" <<< "$report")
plutil -replace CXOriginalMenuName -string 'powershell-extra' "$helper/Info.plist"
check_scan 0 'Confidence: none | Functional fit: unknown' --research --path "$tmp/Research/Console.app"
check_scan 0 'unverified=1' --research --path "$tmp/Legacy.app"
check_scan 1 'unknown=1' --research --path "$tmp/Incomplete.app"
check_scan 0 'same-product=0 alternatives=0 unverified=0' --research --path "$tmp/Empty"
check_scan 2 Usage --research --deep
check_scan 0 'Catalog coverage: 0/0 (n/a)' --research --summary --path "$tmp/Empty"
check_scan 0 'Catalog coverage: 0/1 (0.0%)' --research --quick --summary --path "$tmp/Legacy.app"
check_scan 1 'Partial coverage' --research --summary --path "$tmp/Incomplete.app"
check_scan 1 'Unresolved mains: 1' --research --summary --path "$tmp/Incomplete.app"
check_scan 1 'Partial coverage' --research --summary --path "$tmp/missing"
check_scan 2 Usage --research --summary --deep
check_scan 2 Usage --summary --intel-details --research
check_scan 2 Usage --research --grouped
check_scan 2 Usage --research --compare "$before" "$after"
check_scan 2 Usage --research --snapshot "$tmp/forbidden"
[[ ! -e $tmp/forbidden && ! -e $tmp/ran ]]
# Date boundaries are relative to UTC. Never edit the real catalog.
source_fixture() {
    printf "migration_lead Alternative high partial %s 'Synthetic' %s\n" "$1" "\\"
    printf "    'Check compatibility.' %s\n" "\\"
    printf '    %s ;;\n' "$2"
}
source_fixture "$(date -u -v-90d +%F)" https://example.org/test > "$tmp/catalog"
/bin/bash scripts/check_sources.sh "$tmp/catalog"
for day in 2025-02-29 "$(date -u -v+1d +%F)" "$(date -u -v-91d +%F)"; do
    source_fixture "$day" https://example.org/test > "$tmp/catalog"
    if /bin/bash scripts/check_sources.sh "$tmp/catalog" >/dev/null 2>&1; then exit 1; fi
done
source_fixture "$(date -u +%F)" http://example.org/test > "$tmp/catalog"
if /bin/bash scripts/check_sources.sh "$tmp/catalog" >/dev/null 2>&1; then exit 1; fi
source_fixture "$(date -u +%F)" https://example.org/test |
    sed 's/Alternative high partial/Same-product low partial/' > "$tmp/catalog"
if /bin/bash scripts/check_sources.sh "$tmp/catalog" >/dev/null 2>&1; then exit 1; fi
# Exports use explicit destinations, independent of machine paths.
mkdir "$tmp/Exports"
weird='Café | <img> "Q" \ [x](file)'
bundle "$weird"
thin '\007' > "$exe"
thin '\007' > "$base/MacOS/Helper"
plutil -insert CFBundleIdentifier -string com.amazon.SendToKindle "$base/Info.plist"
mv "$tmp/$weird.app" "$tmp/Exports/"
scope=(--path "$tmp/Exports")
json="$tmp/private report.json"
md="$tmp/private report.md"
out=$(TMPDIR="$tmp" "$cli" --research "${scope[@]}" --json "$json" --markdown "$md")
[[ -z $out && $(stat -f %Lp "$json") == 600 && $(stat -f %Lp "$md") == 600 ]]
[[ -z $(find "$tmp" -name '.rosetta-audit.*' -print) ]]
cp "$json" "$tmp/original.json"
check_scan 2 'new file' --json "$json" "${scope[@]}"
cmp "$json" "$tmp/original.json"
ln -s "$tmp/absent" "$tmp/dangling"
check_scan 2 'new file' --markdown "$tmp/dangling" "${scope[@]}"
check_scan 2 'new file' --json "$tmp/unused" --markdown "$md" "${scope[@]}"
[[ ! -e $tmp/unused && ! -e $tmp/absent ]]
check_scan 2 Usage --json - --markdown -
check_scan 2 Usage --include-names
check_scan 2 Usage --json - --snapshot "$tmp/unused"
check_scan 2 Usage --json - --intel-details
check_scan 2 Usage --markdown "$tmp/same" --json "$tmp/./same"
"$cli" --research "${scope[@]}" --include-names --json - --markdown "$tmp/named.md" > "$tmp/named.json"
"$cli" --deep "${scope[@]}" --json "$tmp/deep.json" --markdown - > "$tmp/deep.md"
"$cli" --summary --research "${scope[@]}" --json - > "$tmp/summary.json"
"$cli" --path "$tmp/Empty" --json - > "$tmp/empty.json"
"$cli" --quick --intel-only "${scope[@]}" --path "$tmp/Research/Console.app" --path "$tmp/ARM test ü.app" --json - > "$tmp/filter.json"
"$cli" --deep --intel-only --path "$tmp/Mixed App.app" --path "$tmp/Sound.driver" --json - > "$tmp/group.json"
bundle $'Split\nRow\tEnd'
thin '\007' > "$exe"
"$cli" --path "${base%/Contents}" --include-names --json - --markdown "$tmp/ctrl.md" > "$tmp/ctrl.json"
status=0
"$cli" --path "$tmp/Incomplete.app" --json "$tmp/gap.json" --markdown "$tmp/gap.md" || status=$?
[[ $status == 1 ]]
/usr/bin/ruby -rjson - "$tmp" "$weird.app" <<'RUBY'
dir, name = ARGV
def report(dir, file)
  JSON.parse(File.read(File.join(dir, file + ".json")))
end
Dir.chdir(dir) do
  audit = report(dir, "private report")
  abort unless audit["schema_version"] == 1 && audit["partial"] == false
  abort unless audit["items"].first["category"] == "Alternative"
  abort if (File.read("private report.md") + File.read("private report.json")).match?(/Caf|example|https:|\.app|calibre|amazon/i)
  named = report(dir, "named")["items"].first
  abort unless named["name"] == name && named["workflow"].start_with?("https://")
  md = File.read("named.md")
  abort if md.include?("<img>") || md.include?("[x](") || md.include?(dir)
  abort unless md.include?("&#124;") && md.include?(named["source"])
  deep = report(dir, "deep")
  abort unless deep["summary"]["mixed_apps"] == 0 && deep["items"].first["intel_components"] == 1
  abort unless File.read("deep.md").include?("| Intel components | 1 |")
  abort unless md.include?("**Catalog coverage: 1/1 (100.0%)**") && md.include?("## Migration checks")
  summary = report(dir, "summary")
  abort unless summary["items"].empty? && summary["summary"] == audit["summary"]
  abort unless report(dir, "empty")["items"].empty?
  filtered = report(dir, "filter")
  abort unless filtered["view"] == "intel" && filtered["summary"]["applications"] == 3 && filtered["items"].size == 2
  groups = report(dir, "group")
  abort unless groups["summary"]["mixed_apps"] == 1 && groups["items"].any? { |row| row["architecture"] == "standalone" }
  abort unless groups["items"].map { |row| row["intel_components"] }.sum == groups["summary"]["intel_components"]
  abort unless report(dir, "ctrl")["items"].size == 1 && File.read("ctrl.md").lines.grep(/^\| 1 \|/).size == 1
  gap = report(dir, "gap")
  abort unless gap["partial"] && gap["summary"]["unresolved"] == 1 && File.read("gap.md").include?("Partial coverage")
end
RUBY
if [[ -n ${SCHEMA_RUBY-} ]]; then
    (
        if [[ -n ${SCHEMA_GEMS-} ]]; then export GEM_HOME=$SCHEMA_GEMS; fi
        "$SCHEMA_RUBY" tests/validate_schema.rb "$tmp"/{move,named-move,same,partial,quick-diff,offset,default,filter,group,ctrl,named,deep,summary,empty,gap}.json "$json" "$tmp"/runtime-*.json
    )
fi
bundle 'Diagnosis/Sparkle/Update'
doctor_case native 1 'Main / updater (1)' --quick --path "$tmp/Diagnosis"
doctor_case native 1 'Examples: Update.app' --quick --include-names --path "$tmp/Diagnosis"
mkdir -p "$tmp/Diagnosis/Hidden.app"
doctor_case native 1 'Main / metadata_missing (1)' --quick --path "$tmp/Diagnosis"
bundle 'Diagnosis/Container'
thin '\014' > "$exe"
for part in a b c d; do
    printf '\000\000\000\000' > "$base/MacOS/$part.fs"
done
: > "$base/MacOS/blank"
printf '\000\000\000\000' > "$base/MacOS/View.nib"
thin '\007' > "$base/MacOS/Intel.fs"
mkdir "$base/MacOS/SaveStates"
printf '\000\000\000\000' > "$base/MacOS/SaveStates/Hidden.fs"
doctor_case native 0 'File / saved_state_hint (1)' --deep --path "$tmp/Diagnosis/Container.app"
doctor_case native 0 'Treat as possible user data' --deep --path "$tmp/Diagnosis/Container.app"
mv "$base/MacOS/SaveStates/Hidden.fs" "$base/MacOS/SaveStates/state.fs"
doctor_case native 0 'File / opaque_fs (4)' --deep --path "$tmp/Diagnosis/Container.app"
doctor_case native 0 'Examples: a.fs, b.fs, c.fs ...' --deep --include-names --path "$tmp/Diagnosis/Container.app"
doctor_case native 0 'File / empty (1)' --deep --path "$tmp/Diagnosis/Container.app"
doctor_case native 0 'File / opaque_nib (1)' --deep --path "$tmp/Diagnosis/Container.app"
check_scan 0 'intel_components=1' --deep --path "$tmp/Diagnosis/Container.app"
if ((EUID != 0)); then
    chmod 000 "$exe" "$base/MacOS/blank"
    doctor_case native 1 'Main / access (1)' --quick --path "$tmp/Diagnosis/Container.app"
    doctor_case native 1 'File / read_error (1)' --deep --path "$tmp/Diagnosis/Container.app"
    chmod 600 "$exe" "$base/MacOS/blank"
fi
# A parent named emulator must not supply context to the bundle.
bundle 'emulator/Review'
thin '\014' > "$exe"
review="$tmp/emulator/Review.app"
core="$base/MacOS/Emulator/Core"
mkdir -p "$core/data" "$core/saves" "$base/MacOS/data"
for item in "$core/data/"{a.nvmem,b.nvmem2,c.eeprom,d.net,Conflict.net,e.bin} \
    "$core/saves/f.srm" "$core/Outside.net" "$base/MacOS/data/Outside.net" \
    "$core/"{Hidden.pem,Demo.ips,Demo.ini,Model.tflite,Table.dat,Hidden,.Hidden,Store,Metadata,Array,Symbols,Unknown.xyz}; do
    printf '\000\000\000\000' > "$item"
done
thin '\007' > "$core/data/Intel.net"
# Only matching locations inside the owner should trigger resource hints.
mkdir -p "$core/Contents/_MASReceipt" "$core/lib/security" "$core/ui" "$core/Alt/Contents"
for item in "$core/Contents/"{embedded.provisionprofile,CodeResources,_MASReceipt/receipt} \
    "$core/"{lib/security/cacerts,ui/font.fnt,lib/fontconfig.bfc} \
    "$core/"{embedded.provisionprofile,CodeResources,receipt,cacerts,font.fnt,fontconfig.bfc}; do
    printf '\000\000\000\000' > "$item"
done
thin '\007' > "$core/Alt/Contents/embedded.provisionprofile"
doctor_case hints 0 'Component candidates:' --deep --path "$review"
[[ $doctor_output == *'Unrecognized: 33 | Errors: 0'*'13 to verify | 11 to protect | 9 resource clues'* ]]
[[ $doctor_output == *'Verify uncertain formats'*'Protect possible user data'*'Resource and runtime clues'* ]]
doctor_case hints 1 'Executive summary | Incomplete coverage' --deep --path "$review" --path "$tmp/Incomplete.app"
[[ $doctor_output == *'Coverage gaps'*'Main / executable_missing'*'Verify uncertain formats'* ]]
for hint in 'emulator_state_hint (5)' 'state_conflict (1)' 'emulator_blob (1)' \
    'provision_hint (1)' 'code_resources_hint (1)' 'store_receipt_hint (1)' \
    'trust_store_hint (1)' 'ui_font_hint (1)' 'font_config_conflict (1)' \
    'opaque (4)' 'trust_material (2)' 'patch (1)' 'config (1)' \
    'finder (1)' 'dataset (1)' 'debug_hint (1)' 'other (2)' \
    'model_hint (1)' 'generic_data (1)' 'opaque_no_suffix (5)'; do
    [[ $doctor_output == *"File / $hint"* ]] || { echo "Missing doctor hint: $hint" >&2; exit 1; }
done
check_scan 0 'intel_components=2' --deep --path "$review"
echo PASS
