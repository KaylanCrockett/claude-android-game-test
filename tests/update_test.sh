#!/bin/bash
# Builds a real app, then feeds it a newer pack and a broken one.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); app=$work/src
mkdir -p "$app"; cp -r project.godot export_presets.cfg icon*.png boot game "$app/"
export XDG_DATA_HOME=$work/data
mkdir -p "$XDG_DATA_HOME/godot"
ln -s "${TEMPLATES:-$HOME/.local/share/godot/export_templates}" "$XDG_DATA_HOME/godot/export_templates"
user="$XDG_DATA_HOME/godot/app_userdata/Gloam Garden"; mkdir -p "$user/packs"
v=$(cat game/version.txt)
build() { godot --headless --path "$app" --import >/dev/null 2>&1 || true; godot --headless --path "$app" "$1" Linux "$2" >"$work/build.log" 2>&1 || { cat "$work/build.log"; exit 1; }; }
run() { timeout 25 xvfb-run -a -s "-screen 0 800x1300x24" "$work/app/gloam" --rendering-driver opengl3 --audio-driver Dummy --resolution 360x780 --quit-after "${1:-150}" >"$work/run.log" 2>&1 || true; }
want() { grep -q "$1" "$work/run.log" && echo "ok   $2" || { echo "FAIL $2"; cat "$work/run.log"; exit 1; }; }
state() { echo "$1" > "$user/packs/state.json"; }
mkdir -p "$work/app"; build --export-release "$work/app/gloam"
run; want "started version $v from app" "the built-in game starts"; want "GLOAM healthy" "and reports healthy"
echo $((v+1)) > "$app/game/version.txt"; build --export-pack "$user/packs/$((v+1)).pck"
state "{\"current\":$((v+1))}"
run; want "started version $((v+1)) from pack" "a newer pack replaces it"; want "GLOAM healthy" "and reports healthy"
echo $((v+2)) > "$app/game/version.txt"; echo 'func broken( {' >> "$app/game/main.gd"
godot --headless --path "$app" --export-pack Linux "$user/packs/$((v+2)).pck" >/dev/null 2>&1 || true
[ -s "$user/packs/$((v+2)).pck" ] || head -c 5000 /dev/urandom > "$user/packs/$((v+2)).pck"
state "{\"current\":$((v+2)),\"previous\":$((v+1))}"
run; grep -q "GLOAM healthy" "$work/run.log" && { echo "FAIL a broken pack passed as healthy"; exit 1; }
run; want "started version $((v+1)) from pack" "after a broken pack, the last good one is back"
rm -rf "$work"
