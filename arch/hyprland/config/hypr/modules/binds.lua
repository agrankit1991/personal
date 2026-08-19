-- Keybindings.
--
-- Carried over from Hyprland's stock 0.56 binds, with the dead ones repaired.
-- Three stock binds pointed at software that is not installed on this machine:
--   SUPER+R  -> `hyprlauncher` (not installed) — now the launcher from apps
--   SUPER+M  -> `hyprshutdown` (not installed), falling through to a bogus
--               `hyprctl dispatch 'hl.dsp.exit()'` string — now a real exit
--   brightness / playerctl media keys -> `brightnessctl`, `playerctl` (neither
--               installed; this desktop also has no backlight device, so
--               brightness only works over DDC/CI). Dropped here and picked up
--               properly in Phase 4 by Noctalia's OSD and media widgets.
--
-- Program names come from modules/apps.lua rather than being written here, so
-- changing a default in ~/.config/uwsm/env changes it everywhere at once.
--
-- The launcher and clipboard picker are Noctalia panels, driven over its IPC
-- socket. Each falls back to wofi if that call fails, which is what happens in
-- the plain (non-uwsm) recovery session where Noctalia is not running — the
-- same reasoning as the fallbacks in modules/apps.lua.

local apps    = require("modules.apps")
local mainMod = "SUPER"

local function noctalia_panel(id, fallback)
    return hl.dsp.exec_cmd(
        [[sh -c 'noctalia msg panel-toggle ]] .. id .. [[ || ]] .. fallback .. [[']]
    )
end

-- Screenshots: grim captures, slurp selects a region, and `tee` puts the image
-- on disk and the clipboard in a single pass — the common case is pasting it
-- straight into a chat, the less common one is finding it later. `sh -c` is
-- explicit so the pipeline works whether or not exec_cmd goes through a shell.
local shot_dir = "$HOME/Pictures/Screenshots"

hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(apps.terminal),     { desc = "Terminal" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(apps.file_manager), { desc = "File manager" })
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(apps.browser),      { desc = "Browser" })
hl.bind(mainMod .. " + R", noctalia_panel("launcher", "wofi --show drun"), { desc = "App launcher" })
hl.bind(mainMod .. " + C", hl.dsp.window.close(),              { desc = "Close window" })
hl.bind(mainMod .. " + M", hl.dsp.exit(),                      { desc = "Exit Hyprland" })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }), { desc = "Toggle floating" })
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(),             { desc = "Pseudotile" })
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"),       { desc = "Toggle split" })

-- `region` adds an interactive selection; otherwise the whole output is taken.
local function screenshot(region)
    local select = region and [[-g "$(slurp)" ]] or ""
    return hl.dsp.exec_cmd(
        [[sh -c 'mkdir -p "]] .. shot_dir .. [[" && grim ]] .. select ..
        [[- | tee "]] .. shot_dir .. [[/$(date +%Y-%m-%d_%H-%M-%S).png" | wl-copy']]
    )
end

hl.bind("PRINT",               screenshot(true),  { desc = "Screenshot region" })
hl.bind(mainMod .. " + PRINT", screenshot(false), { desc = "Screenshot monitor" })

-- Clipboard history. The store is filled by cliphist.service, a systemd user
-- unit rather than a compositor exec, for the reason recorded in autostart.lua.
-- Noctalia's clipboard panel reads that same store.
hl.bind(mainMod .. " + CTRL + V",
    noctalia_panel("clipboard", "sh -c \'cliphist list | wofi --dmenu | cliphist decode | wl-copy\'"),
    { desc = "Clipboard history" })

-- Session menu: lock, log out, reboot, shut down.
hl.bind(mainMod .. " + ESCAPE", noctalia_panel("session", "true"), { desc = "Session menu" })

-- Lock immediately. Noctalia provides the lock screen and the idle watcher
-- that triggers it on a timer; this is the manual path to the same thing.
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("noctalia msg session lock"), { desc = "Lock screen" })

-- Move focus.
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }),  { desc = "Focus left" })
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { desc = "Focus right" })
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }),    { desc = "Focus up" })
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }),  { desc = "Focus down" })

-- Workspaces: SUPER+[0-9] to switch, SUPER+SHIFT+[0-9] to move the window.
for i = 1, 10 do
    local key = i % 10 -- workspace 10 lives on the 0 key
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }),       { desc = "Workspace " .. i })
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { desc = "Move to workspace " .. i })
end

-- Scratchpad.
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"),            { desc = "Toggle scratchpad" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }), { desc = "Move to scratchpad" })

-- Scroll through workspaces.
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { desc = "Next workspace" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { desc = "Previous workspace" })

-- Move / resize with the mouse.
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, desc = "Move window" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, desc = "Resize window" })

-- Volume. wpctl ships with wireplumber, which is already running.
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true, desc = "Volume up" })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true, desc = "Volume down" })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, desc = "Mute output" })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, desc = "Mute microphone" })
