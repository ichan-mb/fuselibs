#!/bin/bash
# Renders the same layouts in native views and inside a GraphicsView (the GL renderer, the reference
# for layout) on the booted iOS simulator or the running Android emulator/device, and compares the
# outline of every cell.
#
#   ./run.sh ios|android
#
# Needs `uno` on the PATH. Screenshots and a side by side image are written to out/.
set -e
platform=$1
here=$(cd "$(dirname "$0")" && pwd)
out="$here/out"
mkdir -p "$out"
cd "$here"

capture() {
	variant=$1
	"$here/build.sh" "$variant"
	case "$platform" in
	ios)
		export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
		uno build ios-sim > "$out/build-ios-$variant.log" 2>&1 || { tail -20 "$out/build-ios-$variant.log"; exit 2; }
		app=$(find "$here/build/debug/ios-sim/build/Release-iphonesimulator" -maxdepth 1 -name "*.app" | head -1)
		xcrun simctl terminate booted com.apps.layoutparity 2>/dev/null || true
		xcrun simctl install booted "$app"
		xcrun simctl launch booted com.apps.layoutparity > /dev/null
		sleep 8
		xcrun simctl io booted screenshot "$out/ios-$variant.png" > /dev/null 2>&1
		xcrun simctl terminate booted com.apps.layoutparity 2>/dev/null || true
		;;
	android)
		adb=${ADB:-adb}
		uno build android > "$out/build-android-$variant.log" 2>&1 || { tail -20 "$out/build-android-$variant.log"; exit 2; }
		$adb install -r "$here/build/debug/android/LayoutParity.apk" > /dev/null
		$adb shell am force-stop com.apps.layoutparity
		$adb shell monkey -p com.apps.layoutparity -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
		sleep 10
		$adb exec-out screencap -p > "$out/android-$variant.png"
		$adb shell am force-stop com.apps.layoutparity
		;;
	*)
		echo "usage: $0 ios|android"
		exit 2
		;;
	esac
}

capture native
capture graphics
python3 "$here/compare.py" "$platform" "$out/$platform-native.png" "$out/$platform-graphics.png"
