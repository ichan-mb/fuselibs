# Layout parity test

Renders one screen of layouts (stacks, grids, docks, wrap panels, min and max sizes, offsets,
transforms, clipping, visibility, padding, images, text, strokes, shapes and more) twice: with
native views, and inside a `<GraphicsView>`, where Fuse lays out and draws everything itself.
The GL renderer is the reference. For every cell the outline (the pixels that differ from the
grey background) of the two screenshots must overlap by at least 94%.

    ./run.sh ios        # booted iOS simulator
    ./run.sh android    # running emulator or device

The colours of iOS native views and of the GL renderer differ slightly on iOS (a colour space
difference), so the comparison looks at where things are drawn, not at their exact colour. Text is
compared by the number of dark pixels, and the `text_box` cell is skipped on iOS because the native
font is a little wider than the GL one and wraps earlier.

`cells.xml` holds the layouts, one cell each, in the order of `NAMES` in `compare.py`; `build.sh`
wraps it into `MainView.ux`.
