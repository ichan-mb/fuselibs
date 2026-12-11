#!/bin/bash
# run-suites.sh ios|android <tag> [suites file]
#
# Runs every suite in the suites file (default suites.txt: "<test project dir> <project name>"
# per line) on the booted iOS simulator or the connected Android emulator or device. Results go to
# $HARNESS_OUT (default $TMPDIR) as t-<tag>-<project>.res.
here=$(cd "$(dirname "$0")" && pwd)
platform=$1; tag=$2; suites=${3:-$here/suites.txt}
while read -r dir name; do
	[ -n "$dir" ] || continue
	if [ "$platform" = ios ]; then
		"$here/ios-test.sh" "$dir" "$tag-$name" < /dev/null
	else
		pkg=com.apps.$(echo "$name" | tr 'A-Z' 'a-z')
		"$here/android-test.sh" "$dir" "$tag-$name" "$pkg" < /dev/null
	fi
done < "$suites"
echo ALLDONE
