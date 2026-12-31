#!/usr/bin/env bash
# tests/editor.sh path/to/godot : installs the built package in an empty project, opens the real editor and presses the button.
# Needs a screen, and python. Set BREAKDOWN_OUT=picture.png to keep a picture of the editor.
set -e
G=$1; R=$(cd "$(dirname "$0")/.." && pwd); P=$(mktemp -d); trap 'rm -rf "$P"' EXIT
python "$R/tools/package.py" >/dev/null
python -c "import zipfile, sys, glob; zipfile.ZipFile(glob.glob(sys.argv[1] + '/out/*.zip')[0]).extractall(sys.argv[2])" "$(cd "$R" && pwd -W 2>/dev/null || echo "$R")" "$(cd "$P" && pwd -W 2>/dev/null || echo "$P")"
mkdir -p "$P/tests"; cp -r "$R/tests/editor" "$P/tests/"
printf 'config_version=5\n\n[application]\n\nconfig/name="Empty"\n\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/drawcall_breakdown/plugin.cfg", "res://tests/editor/plugin.cfg")\n' >"$P/project.godot"
W=$(cd "$P" && pwd -W 2>/dev/null || pwd)
BREAKDOWN=res://tests/editor/two_boxes.tscn timeout 60 "$G" --path "$W" --editor --rendering-method gl_compatibility --resolution 1280x720 >"$P/log" 2>&1 || true
grep 'BREAKDOWN' "$P/log" || true
if grep -q 'drawcall_breakdown.*\(WARNING\|ERROR\)\|SCRIPT ERROR\|Parse Error' "$P/log"; then echo FAIL; cat "$P/log"; exit 1; fi
if grep -q 'BREAKDOWN 10 draw calls' "$P/log" && grep -q 'same nodes: true | undo untouched: true' "$P/log"; then echo ok; else echo FAIL; cat "$P/log"; exit 1; fi
