-- Hyprland entry point.
--
-- Hyprland 0.56 configures in Lua via the `hl` API, not hyprlang. Type stubs
-- for editor autocomplete ship with the compositor at:
--   /usr/share/hypr/stubs/hl.meta.lua
--
-- No settings live in this file. It exists only to load the modules below in a
-- deliberate order: rules last, so they win over anything a layout module sets.
--
-- Environment variables are NOT set here. They live in ~/.config/uwsm/env,
-- which uwsm's preloader sources into the systemd user environment before this
-- config is even read — so they reach dbus-activated services and portals,
-- which hl.env() does not. modules/apps.lua reads them back with fallbacks.

-- Hyprland does not document ~/.config/hypr being on Lua's package.path, so set
-- it explicitly rather than depending on the loader's working directory.
local config_dir = (os.getenv("HOME") or "") .. "/.config/hypr"
package.path = config_dir .. "/?.lua;" .. config_dir .. "/?/init.lua;" .. package.path

require("modules.monitors")
require("modules.looknfeel")
require("modules.input")
require("modules.binds")
require("modules.rules")
require("modules.autostart")

-- For Noctalia Color templates
require("noctalia").apply_theme()
