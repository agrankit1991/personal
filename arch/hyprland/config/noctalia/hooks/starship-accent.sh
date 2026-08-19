#!/usr/bin/env bash
# Point starship's theme_secondary at Noctalia's current secondary colour.
#
# The prompt deliberately keeps its own catppuccin palette — Noctalia's starship
# template is disabled for that reason. Only the first segment follows the
# desktop theme, and this is what keeps it current when the palette changes.
#
# Noctalia exposes no IPC for individual palette colours, so the value is read
# out of the Hyprland colour file its own template generates. That is the
# coupling to be aware of: if the hyprland template is ever disabled this exits
# quietly, leaving the last colour in place rather than writing a wrong one.
set -euo pipefail

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
src="$config_home/hypr/noctalia.lua"
dst="$config_home/starship.toml"

[ -r "$src" ] || exit 0
[ -e "$dst" ] || exit 0

hex="$(sed -n 's/^local secondary = "rgb(\([0-9a-fA-F]\{6\}\))".*/\1/p' "$src" | head -1)"
[ -n "$hex" ] || exit 0

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
sed "s|^theme_secondary = \"#.*\"|theme_secondary = \"#${hex}\"|" "$dst" >"$tmp"

# Written through the symlink, not moved over it: starship.toml is linked into
# a git checkout and replacing it would break the link.
cmp -s "$dst" "$tmp" || cat "$tmp" >"$dst"
