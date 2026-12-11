#!/bin/bash
# build.sh native|graphics [1|2]: writes MainView.ux from cells.xml (page 1) or cells2.xml (page 2)
here=$(cd "$(dirname "$0")" && pwd)
cells="$here/cells.xml"
[ "$2" = 2 ] && cells="$here/cells2.xml"
if [ "$1" = graphics ]; then
	{ echo '<App Background="#ffffff"><ClientPanel><GraphicsView Color="#ffffff">'; cat "$cells"; echo '</GraphicsView></ClientPanel></App>'; } > "$here/MainView.ux"
else
	{ echo '<App Background="#ffffff"><ClientPanel>'; cat "$cells"; echo '</ClientPanel></App>'; } > "$here/MainView.ux"
fi
