#!/bin/bash
# Renders every native effect on one screen on the booted iOS simulator or the running Android
# emulator/device, and compares the screenshot with the golden for that device.
#
#   ./run.sh ios|android [--update]
#
# Needs `uno` on the PATH. --update stores the screenshot as the golden for this device.
set -e
platform=$1
update=$2
here=$(cd "$(dirname "$0")" && pwd)
out="$here/out"
mkdir -p "$out" "$here/goldens"
cd "$here"

case "$platform" in
ios)
	export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
	device=$(xcrun simctl list devices booted | grep Booted | head -1 | sed -E 's/^ *(.*) \([0-9A-F-]{36}\).*/\1/' | tr ' ' '_')
	[ -n "$device" ] || { echo "no booted simulator"; exit 2; }
	uno build ios-sim > "$out/build-ios.log" 2>&1 || { tail -20 "$out/build-ios.log"; exit 2; }
	app=$(find "$here/build/debug/ios-sim/build/Release-iphonesimulator" -maxdepth 1 -name "*.app" | head -1)
	bundle=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$app/Info.plist")
	xcrun simctl terminate booted "$bundle" 2>/dev/null || true
	xcrun simctl install booted "$app"
	xcrun simctl launch booted "$bundle" > /dev/null
	sleep 8
	xcrun simctl io booted screenshot "$out/ios-$device.png" > /dev/null 2>&1
	xcrun simctl terminate booted "$bundle" 2>/dev/null || true
	actual="$out/ios-$device.png"
	golden="$here/goldens/ios-$device.png"
	;;
android)
	adb=${ADB:-adb}
	device=$($adb shell getprop ro.product.model | tr -d '\r' | tr ' ' '_')
	[ -n "$device" ] || { echo "no android device"; exit 2; }
	uno build android > "$out/build-android.log" 2>&1 || { tail -20 "$out/build-android.log"; exit 2; }
	apk=$(find "$here/build/debug/android" -maxdepth 1 -name "*.apk" | head -1)
	package=$(basename "$apk" .apk | tr 'A-Z' 'a-z')
	$adb install -r "$apk" > /dev/null
	$adb shell am force-stop "com.apps.$package"
	$adb shell monkey -p "com.apps.$package" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
	prev=""
	for i in $(seq 1 20); do
		sleep 3
		$adb exec-out screencap -p > "$out/android-$device.png"
		cur=$(python3 -c "
from PIL import Image
im = Image.open('$out/android-$device.png').convert('RGB').resize((135, 303))
print(len(set(im.getdata())) > 200, hash(im.tobytes()))")
		[ "$cur" = "$prev" ] && case "$cur" in True*) break ;; esac
		prev=$cur
	done
	$adb shell am force-stop "com.apps.$package"
	actual="$out/android-$device.png"
	golden="$here/goldens/android-$device.png"
	;;
*)
	echo "usage: $0 ios|android [--update]"
	exit 2
	;;
esac

if [ "$update" = "--update" ]; then
	cp "$actual" "$golden"
	echo "golden updated: $golden"
	exit 0
fi

if [ ! -f "$golden" ]; then
	echo "no golden for this device: $golden (run with --update to create it)"
	exit 2
fi

python3 "$here/compare.py" "$actual" "$golden" "$out/diff-$platform-$device.png"
