#!/usr/bin/env bash
# Colour Brave's frame from the Noctalia palette.
#
# Chromium-based browsers expose no user-level setting for this that survives a
# theme change — the browser's own theme is a base64 blob in a Preferences file
# it rewrites on exit. The supported path is the enterprise policy system, which
# is how Omarchy does it: a managed policy naming BrowserThemeColor, applied to
# running instances with --refresh-platform-policy.
#
# The cost is that policies live under /etc, so this needs root. Run it from
# setup.sh, or wire it to Noctalia's colors_changed hook only if you are willing
# to grant passwordless sudo for exactly this script.
set -euo pipefail

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
src="$config_home/hypr/noctalia.lua"
[ -r "$src" ] || { echo "no Noctalia colour file at $src" >&2; exit 0; }

# `surface` is the window background, which is what a browser frame should be.
# `primary` is the accent and would make the whole chrome the highlight colour.
hex="$(sed -n 's/^local surface = "rgb(\([0-9a-fA-F]\{6\}\))".*/\1/p' "$src" | head -1)"
[ -n "$hex" ] || { echo "could not read surface colour" >&2; exit 0; }

# Follow the desktop's light/dark mode rather than assuming dark.
mode="dark"
if command -v noctalia >/dev/null 2>&1; then
    case "$(noctalia msg theme-mode-get 2>/dev/null | tail -1)" in
        light) mode="light" ;;
    esac
fi

read -r -d '' policy <<JSON || true
{
  "BrowserThemeColor": "#${hex}",
  "BrowserColorScheme": "${mode}"
}
JSON

# One directory per Chromium-family browser; only Brave is installed here, but
# the others cost nothing to support and the paths differ per browser.
# Keyed on the browser being installed, not on the policy directory existing —
# /etc/brave is created by this script, not by the package.
for pair in "brave:/etc/brave/policies/managed" "chromium:/etc/chromium/policies/managed"; do
    browser="${pair%%:*}"
    dir="${pair#*:}"
    command -v "$browser" >/dev/null 2>&1 || continue
    sudo install -d -m 755 "$dir"
    printf '%s\n' "$policy" | sudo tee "$dir/noctalia-color.json" >/dev/null
done

# Apply to already-running instances without restarting them.
for browser in brave chromium; do
    command -v "$browser" >/dev/null 2>&1 || continue
    pgrep -x "$browser" >/dev/null 2>&1 || continue
    "$browser" --refresh-platform-policy --no-startup-window >/dev/null 2>&1 || true
done

echo "Brave frame colour set to #${hex}"
