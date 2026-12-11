#!/bin/bash
# android-test.sh <test project dir> <tag> <package>
#
# Builds an Uno test project for Android, runs it on the connected emulator or device and writes
# the finished tests to $OUT/t-<tag>.res. <package> is the application id, com.apps.<projectname
# in lower case>. Needs `uno` and `adb` (or ANDROID_HOME/platform-tools) on the PATH.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=${TESTCWD:-$(cd "$here/../.." && pwd)}
OUT=${HARNESS_OUT:-${TMPDIR:-/tmp}}
adb=$(command -v adb || echo "${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb")
dir=$1; tag=$2; pkg=$3
cd "$root"
uno test android -b "$dir" > "$OUT/t-$tag-build.log" 2>&1
apk=$(find "$dir/build/test/android" -maxdepth 1 -name "*.apk" | head -1)
[ -n "$apk" ] || { echo "$tag: build failed"; grep -E "E[0-9]{4}|error:" "$OUT/t-$tag-build.log" | head -5; exit 1; }
"$adb" install -r -t "$apk" > /dev/null || { echo "$tag: install failed"; exit 1; }
"$adb" logcat -c
"$adb" shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
last=0; same=0
for _ in $(seq 1 90); do
	sleep 6
	n=$("$adb" logcat -d | grep -c "unotests://")
	if [ "$n" -gt 0 ] && [ "$n" -eq "$last" ]; then
		same=$((same + 1)); [ "$same" -ge 3 ] && break
	else
		same=0
	fi
	last=$n
done
"$adb" logcat -d > "$OUT/t-$tag.log"
"$adb" shell am force-stop "$pkg"
grep -o "event=test\(Passed\|Asserted\|Threw\|Failed\|Ignored\)&testName=[A-Za-z0-9_.]*" "$OUT/t-$tag.log" | sort -u > "$OUT/t-$tag.res"
echo "$tag: $(cut -d'&' -f1 "$OUT/t-$tag.res" | sort | uniq -c | tr '\n' ' ')"
grep -E "FATAL" "$OUT/t-$tag.log" | head -3
rm -rf "$dir/build/test/android"
exit 0
