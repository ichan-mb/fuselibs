#!/bin/bash
# ios-test.sh <test project dir> <tag>
#
# Builds an Uno test project for the iOS simulator, runs it on the booted simulator and writes
# the finished tests to $OUT/t-<tag>.res (one "event=...&testName=..." line per test).
# Needs `uno` on the PATH and a booted simulator. Run from anywhere; paths are relative to the
# repository root unless TESTCWD is set.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=${TESTCWD:-$(cd "$here/../.." && pwd)}
OUT=${HARNESS_OUT:-${TMPDIR:-/tmp}}
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
dir=$1; tag=$2
cd "$root"
rm -rf "$dir/build/test/ios-sim"
uno test ios-sim -b "$dir" > "$OUT/t-$tag-build.log" 2>&1 || { echo "$tag: build failed"; grep -E "E[0-9]{4}|error:" "$OUT/t-$tag-build.log" | head -5; exit 1; }
app=$(find "$dir/build/test/ios-sim" -name "*.app" -maxdepth 8 -type d | head -1)
bundle=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$app/Info.plist")
xcrun simctl install booted "$app"
xcrun simctl launch --console-pty booted "$bundle" > "$OUT/t-$tag.log" 2>&1 & pid=$!
last=0; same=0
for _ in $(seq 1 400); do
	n=$(wc -l < "$OUT/t-$tag.log")
	if [ "$n" -gt 0 ] && [ "$n" -eq "$last" ]; then
		same=$((same + 1)); [ "$same" -ge 3 ] && break
	else
		same=0
	fi
	last=$n; sleep 4
done
kill $pid 2>/dev/null
xcrun simctl terminate booted "$bundle" 2>/dev/null
xcrun simctl uninstall booted "$bundle"
rm -rf "$dir/build/test/ios-sim"
tr -d '\r' < "$OUT/t-$tag.log" | grep -o "event=test\(Threw\|Asserted\|Passed\|Failed\|Ignored\)&testName=[A-Za-z0-9_.]*" | sort -u > "$OUT/t-$tag.res"
echo "$tag: $(cut -d'&' -f1 "$OUT/t-$tag.res" | sort | uniq -c | tr '\n' ' ')"
started=$(tr -d '\r' < "$OUT/t-$tag.log" | grep -o "event=testStarted&testName=[A-Za-z0-9_.]*" | sort -u | wc -l)
finished=$(wc -l < "$OUT/t-$tag.res")
[ "$started" -ne "$finished" ] && echo "$tag: WARNING started $started but finished $finished (crash?)"
exit 0
