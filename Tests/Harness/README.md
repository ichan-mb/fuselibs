# Device test harness

Runs Uno test projects on the iOS simulator and on an Android emulator or device, and reports
how many tests passed, failed or threw. `Tests/NativeEffectsVisual/run.sh` is the screenshot
counterpart.

    Tests/Harness/run-suites.sh ios sim1
    Tests/Harness/run-suites.sh android emu1
    Tests/Harness/ios-test.sh Source/Fuse.Effects/Tests mytag

- `suites.txt` lists the suites: the test project directory and its project name.
- Results are written to `$HARNESS_OUT` (default `$TMPDIR`) as `t-<tag>-<project>.res`, one line
  per finished test. A suite that crashes midway prints a warning, because the started and
  finished counts differ.
- `uno` must be on the PATH. iOS needs a booted simulator, Android needs `adb` and a device.
- Run `npm run prepack` after editing library sources so the tests build against your change.
