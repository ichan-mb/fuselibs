# Native effects visual test

One screen with a cell for every native view effect (`DropShadow`, `Blur`, `Desaturate`, `Duotone`,
`Halftone`, `Mask`, `Glass`) and a few combinations, rendered on a booted iOS simulator or a running
Android emulator/device and compared with a stored screenshot.

    ./run.sh ios                 # compare with goldens/ios-<simulator name>.png
    ./run.sh android             # compare with goldens/android-<device model>.png
    ./run.sh ios --update        # store the current screenshot as the golden

`uno` must be on the PATH. Goldens are per device and OS rendering, so a new device or OS version needs
its own (`--update`, after looking at `out/<platform>-<device>.png`). The status bar and navigation bar
are cropped before comparing. On failure `out/diff-*.png` shows the difference, amplified.

Known, intended differences: `Halftone` is not drawn on iOS (no Core Animation filter), Android shows
it only on API 33 and up; iOS `Spread` is an approximation; iOS `Glass` blurs everything behind it.
