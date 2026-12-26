#!/bin/bash
# Installs Godot and its export templates for the checks. What was downloaded stays in ~/godot-dl.
#   tools/get_godot.sh          both
#   tools/get_godot.sh godot    without the templates, a twentieth of the download. Only the Build and update_test.sh need those.
set -euo pipefail
v=4.4.1
base=https://github.com/godotengine/godot/releases/download/$v-stable
root=; [ "$(id -u)" = 0 ] || root=sudo
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p ~/godot-dl
get() { [ -f ~/godot-dl/"$1" ] || { curl -fsSL -o "$work/$1" "$base/$2"; mv "$work/$1" ~/godot-dl/"$1"; }; unzip -q ~/godot-dl/"$1" -d "$work/new"; }
get g.zip Godot_v$v-stable_linux.x86_64.zip
$root install -m 755 "$work"/new/Godot_v* /usr/local/bin/godot
[ "${1:-}" = godot ] && exit 0
get t.zip Godot_v$v-stable_export_templates.tpz
to=~/.local/share/godot/export_templates; mkdir -p "$to"
rm -rf "$to/$v.stable"; mv "$work/new/templates" "$to/$v.stable"
