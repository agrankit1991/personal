-- Keybindings.
--
-- This restores the scheme from the pre-Lua hyprlang config (recoverable in
-- git history under legacy-hyprlang-config/), ported to the `hl` API, with
-- three changes that were asked for:
--
--   SUPER+F        was fullscreen, is now the file manager. Fullscreen moves to
--                  SUPER+SHIFT+F, swapping the pair — the old config had the
--                  file manager on SUPER+SHIFT+F.
--   SUPER+W        close window. Unchanged from the old scheme; it had been
--                  lost in the port to Lua, which used the stock SUPER+C.
--   SUPER+SHIFT+   swap window with its neighbour. Also from the old scheme and
--   arrows         also lost in the port, which is why it stopped working.
--
-- Dispatcher argument shapes are not documented — the shipped type stubs
-- declare every dispatcher as an untyped `fun(...)`. They were determined
-- against the running compositor with `hyprctl eval`, which evaluates Lua in
-- Hyprland's own state; `hyprctl repl` is the interactive form. Use that rather
-- than guessing when adding bindings, because a wrong argument shape produces a
-- key that silently does nothing.
--
-- Program names come from modules/apps.lua, which reads them from
-- ~/.config/uwsm/env, so a default changes in one place for keybinds, shell and
-- xdg-open together.

local apps    = require("modules.apps")
local mainMod = "SUPER"

-- Noctalia panels are driven over its IPC socket, with a fallback for the plain
-- non-uwsm recovery session where Noctalia is not running.
local function noctalia_panel(id, fallback)
    return hl.dsp.exec_cmd(
        [[sh -c 'noctalia msg panel-toggle ]] .. id .. [[ || ]] .. fallback .. [[']]
    )
end

-- Noctalia owns the OSD, so volume and brightness go through its IPC rather
-- than wpctl/ddcutil directly — that is what makes the on-screen indicator
-- appear.
local function noctalia_msg(cmd)
    return hl.dsp.exec_cmd("noctalia msg " .. cmd)
end

--------------------------------------------------------------------- apps ----

hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(apps.terminal),     { desc = "Terminal" })
hl.bind(mainMod .. " + F",      hl.dsp.exec_cmd(apps.file_manager), { desc = "File manager" })
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(apps.browser),      { desc = "Browser" })
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(apps.gui_editor),   { desc = "Editor" })

hl.bind(mainMod .. " + SPACE",  noctalia_panel("launcher", "wofi --show drun"), { desc = "App launcher" })
hl.bind(mainMod .. " + ESCAPE", noctalia_panel("session", "true"),              { desc = "Session menu" })
hl.bind(mainMod .. " + L",      noctalia_msg("session lock"),                   { desc = "Lock screen" })

------------------------------------------------------------------- window ----

hl.bind(mainMod .. " + W",         hl.dsp.window.close(),                   { desc = "Close window" })
hl.bind(mainMod .. " + T",         hl.dsp.window.float({ action = "toggle" }), { desc = "Toggle floating" })
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen(),              { desc = "Fullscreen" })
hl.bind(mainMod .. " + M",         hl.dsp.exit(),                           { desc = "Exit Hyprland" })

-- Force-kill every client. A blunt instrument kept from the old scheme: it
-- sends SIGKILL, so nothing gets to save state.
hl.bind("CTRL + ALT + DELETE", hl.dsp.exec_cmd(
    [[sh -c "hyprctl clients -j | jq -r '.[].pid' | xargs -r kill -9"]]
), { desc = "Force close all windows" })

------------------------------------------------------------ focus / move ----

local directions = { left = "left", right = "right", up = "up", down = "down" }
for key, dir in pairs(directions) do
    hl.bind(mainMod .. " + " .. key,
        hl.dsp.focus({ direction = dir }), { desc = "Focus " .. dir })
    -- The binding that prompted this rewrite.
    hl.bind(mainMod .. " + SHIFT + " .. key,
        hl.dsp.window.swap({ direction = dir }), { desc = "Swap window " .. dir })
    hl.bind(mainMod .. " + ALT + " .. key,
        hl.dsp.group.move_window({ direction = dir }), { desc = "Move into group " .. dir })
end

-- Resize with the key to either side of backspace.
hl.bind(mainMod .. " + minus",         hl.dsp.window.resize({ x = -100, y = 0 }), { desc = "Shrink width" })
hl.bind(mainMod .. " + equal",         hl.dsp.window.resize({ x = 100,  y = 0 }), { desc = "Grow width" })
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -100 }), { desc = "Shrink height" })
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 100 }),  { desc = "Grow height" })

--------------------------------------------------------------- workspaces ----

for i = 1, 10 do
    local key = i % 10 -- workspace 10 sits on the 0 key
    hl.bind(mainMod .. " + " .. key,
        hl.dsp.focus({ workspace = i }), { desc = "Workspace " .. i })
    hl.bind(mainMod .. " + SHIFT + " .. key,
        hl.dsp.window.move({ workspace = i }), { desc = "Move to workspace " .. i })
    -- Silent: move the window without following it.
    hl.bind(mainMod .. " + SHIFT + ALT + " .. key,
        hl.dsp.window.move({ workspace = i, silent = true }), { desc = "Move to workspace " .. i .. " silently" })
end

hl.bind(mainMod .. " + TAB",         hl.dsp.focus({ workspace = "e+1" }),      { desc = "Next workspace" })
hl.bind(mainMod .. " + SHIFT + TAB", hl.dsp.focus({ workspace = "e-1" }),      { desc = "Previous workspace" })
hl.bind(mainMod .. " + CTRL + TAB",  hl.dsp.focus({ workspace = "previous" }), { desc = "Last-used workspace" })

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { desc = "Next workspace" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { desc = "Previous workspace" })

hl.bind(mainMod .. " + SHIFT + ALT + left",  hl.dsp.workspace.move({ monitor = "left" }),  { desc = "Workspace to left monitor" })
hl.bind(mainMod .. " + SHIFT + ALT + right", hl.dsp.workspace.move({ monitor = "right" }), { desc = "Workspace to right monitor" })

hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("scratchpad"), { desc = "Toggle scratchpad" })
hl.bind(mainMod .. " + ALT + S",   hl.dsp.window.move({ workspace = "special:scratchpad", silent = true }), { desc = "Move to scratchpad" })

------------------------------------------------------------------- groups ----

hl.bind(mainMod .. " + G",             hl.dsp.group.toggle(),                     { desc = "Toggle group" })
hl.bind(mainMod .. " + ALT + G",       hl.dsp.group.move_window({ out = true }),  { desc = "Move out of group" })
hl.bind(mainMod .. " + ALT + TAB",     hl.dsp.group.next(),                       { desc = "Next window in group" })
hl.bind(mainMod .. " + ALT + SHIFT + TAB", hl.dsp.group.prev(),                   { desc = "Previous window in group" })

-- The old config bound SUPER+ALT+left/right twice, to both moveintogroup and
-- changegroupactive, so the second silently won. Group navigation lives on
-- ALT+TAB above instead, leaving the arrows to mean one thing.

hl.bind("ALT + TAB",         hl.dsp.window.cycle_next(),             { desc = "Cycle windows" })
hl.bind("ALT + SHIFT + TAB", hl.dsp.window.cycle_next({ prev = true }), { desc = "Cycle windows backwards" })

---------------------------------------------------------------- clipboard ----

-- Universal copy/paste: SUPER+C/V/X send the legacy Ctrl+Insert / Shift+Insert
-- combinations, which GTK, Qt and terminals all honour, so one pair of keys
-- works in both terminals and normal applications.
hl.bind(mainMod .. " + C", hl.dsp.send_shortcut({ mods = "CTRL",  key = "Insert" }), { desc = "Copy" })
hl.bind(mainMod .. " + V", hl.dsp.send_shortcut({ mods = "SHIFT", key = "Insert" }), { desc = "Paste" })
hl.bind(mainMod .. " + X", hl.dsp.send_shortcut({ mods = "CTRL",  key = "X" }),      { desc = "Cut" })

-- History, filled by cliphist.service.
hl.bind(mainMod .. " + CTRL + V",
    noctalia_panel("clipboard", "sh -c \\'cliphist list | wofi --dmenu | cliphist decode | wl-copy\\'"),
    { desc = "Clipboard history" })

-------------------------------------------------------------- screenshots ----

-- grim captures, slurp selects, tee puts the image on the clipboard and on disk
-- in one pass.
local shot_dir = "$HOME/Pictures/Screenshots"
local function screenshot(region)
    local select = region and [[-g "$(slurp)" ]] or ""
    return hl.dsp.exec_cmd(
        [[sh -c 'mkdir -p "]] .. shot_dir .. [[" && grim ]] .. select ..
        [[- | tee "]] .. shot_dir .. [[/$(date +%Y-%m-%d_%H-%M-%S).png" | wl-copy']]
    )
end
hl.bind("PRINT",               screenshot(true),  { desc = "Screenshot region" })
hl.bind(mainMod .. " + PRINT", screenshot(false), { desc = "Screenshot monitor" })

------------------------------------------------------------------- media ----

-- Routed through Noctalia so its on-screen display appears.
hl.bind("XF86AudioRaiseVolume", noctalia_msg("volume-up"),        { locked = true, repeating = true, desc = "Volume up" })
hl.bind("XF86AudioLowerVolume", noctalia_msg("volume-down"),      { locked = true, repeating = true, desc = "Volume down" })
hl.bind("XF86AudioMute",        noctalia_msg("volume-mute"),      { locked = true, desc = "Mute output" })
hl.bind("XF86AudioMicMute",     noctalia_msg("mic-mute"),         { locked = true, desc = "Mute microphone" })
hl.bind("XF86MonBrightnessUp",  noctalia_msg("brightness-up"),    { locked = true, repeating = true, desc = "Brightness up" })
hl.bind("XF86MonBrightnessDown",noctalia_msg("brightness-down"),  { locked = true, repeating = true, desc = "Brightness down" })
hl.bind("XF86AudioNext",  noctalia_msg("media next"),        { locked = true, desc = "Next track" })
hl.bind("XF86AudioPrev",  noctalia_msg("media previous"),    { locked = true, desc = "Previous track" })
hl.bind("XF86AudioPlay",  noctalia_msg("media toggle"),      { locked = true, desc = "Play/pause" })
hl.bind("XF86AudioPause", noctalia_msg("media toggle"),      { locked = true, desc = "Play/pause" })

------------------------------------------------------------------- mouse ----

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, desc = "Move window" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, desc = "Resize window" })
