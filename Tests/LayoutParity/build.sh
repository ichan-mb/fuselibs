#!/bin/bash
# build.sh native|graphics: writes MainView.ux from cells.xml
here=$(cd "$(dirname "$0")" && pwd)
if [ "$1" = graphics ]; then
	{ echo '<App Background="#ffffff"><ClientPanel><GraphicsView Color="#ffffff">'; cat "$here/cells.xml"; echo '</GraphicsView></ClientPanel></App>'; } > "$here/MainView.ux"
else
	{ echo '<App Background="#ffffff"><ClientPanel>'; cat "$here/cells.xml"; echo '</ClientPanel></App>'; } > "$here/MainView.ux"
fi
