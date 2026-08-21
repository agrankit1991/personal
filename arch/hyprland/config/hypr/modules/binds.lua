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

local apps      = require("modules.apps")
local looknfeel = require("modules.looknfeel")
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

-- Do two ranges overlap? Used to ignore windows that sit in the requested
-- direction but do not actually line up with the active one — the same
-- constraint Hyprland's own directional search applies.
local function overlaps(a_start, a_end, b_start, b_end)
    return a_start < b_end and b_start < a_end
end

-- Is there a tiled window neighbouring the active one in `dir`? A candidate
-- counts only when it also overlaps on the perpendicular axis, the same
-- constraint Hyprland's own directional search applies, so a window sitting far
-- above and to the left does not absorb a leftward press.
local function has_neighbour(dir)
    local active = hl.get_active_window()
    if not active then return false end
    local workspace = active.workspace and active.workspace.id
    if not workspace then return false end

    local ax, ay = active.at.x, active.at.y
    local aw, ah = active.size.x, active.size.y
    local acx, acy = ax + aw / 2, ay + ah / 2

    for _, other in ipairs(hl.get_windows()) do
        local same_workspace = other.workspace and other.workspace.id == workspace
        if other.address ~= active.address and same_workspace
            and other.mapped and not other.hidden and not other.floating then
            local ox, oy = other.at.x, other.at.y
            local ow, oh = other.size.x, other.size.y
            local ocx, ocy = ox + ow / 2, oy + oh / 2

            local aligned_v = overlaps(ay, ay + ah, oy, oy + oh)
            local aligned_h = overlaps(ax, ax + aw, ox, ox + ow)

            if (dir == "left"  and ocx < acx and aligned_v)
                or (dir == "right" and ocx > acx and aligned_v)
                or (dir == "up"    and ocy < acy and aligned_h)
                or (dir == "down"  and ocy > acy and aligned_h) then
                return true
            end
        end
    end
    return false
end

-- Swap the active window as far as it will go in `dir`.
--
-- Used after a window crosses onto another workspace, to seat it against the
-- edge it entered from. Dwindle otherwise drops the arriving window wherever
-- the focused window's split happens to put it, which is sometimes the near
-- side and sometimes the far side — inconsistent either way.
--
-- The loop is safe because each swap strictly advances the window past one
-- neighbour, and geometry updates synchronously, so has_neighbour sees the new
-- positions on the next iteration. The bound is a backstop against a layout
-- where a swap silently fails and the condition never clears.
local MAX_STEPS = 20

-- Repeat `make_dispatcher` in `dir` until nothing lies that way. Terminates
-- because each step moves the active window (or the focus) strictly past one
-- neighbour, and geometry updates synchronously, so has_neighbour sees the new
-- state on the next iteration. The bound is a backstop for a layout where a
-- step fails silently and the condition never clears.
local function walk_to_edge(dir, make_dispatcher)
    for _ = 1, MAX_STEPS do
        if not has_neighbour(dir) then return end
        hl.dispatch(make_dispatcher(dir))
    end
end

local function slide_to_edge(dir)
    walk_to_edge(dir, function(d) return hl.dsp.window.swap({ direction = d }) end)
end

local function focus_to_edge(dir)
    walk_to_edge(dir, function(d) return hl.dsp.focus({ direction = d }) end)
end

-- Run `fn` with window movement animations off, then restore them.
--
-- Crossing a workspace is two steps — land the window, then slide it to the
-- edge — and animating both means watching it appear in dwindle's chosen spot
-- and then shuffle sideways. Suppressing the `windows` leaf collapses that into
-- the window simply being where it belongs on arrival. The `workspaces` leaf is
-- untouched, so the workspace transition itself still animates.
--
-- pcall guarantees the restore: leaking a disabled animation because a dispatch
-- errored would silently degrade every later window movement.
local function without_window_animation(fn)
    hl.animation({ leaf = "windows", enabled = false })
    local ok, err = pcall(fn)
    hl.animation(looknfeel.window_animation)
    if not ok then error(err) end
end

-- Swap the active window with its neighbour in `dir`. When there is none, a
-- vertical press carries the window onto the adjacent workspace and follows
-- it, seating it against the edge it came in through: pushed up, it arrives
-- at the bottom edge, so the motion reads as continuous rather than
-- teleporting the window to the opposite side of the screen.
--
-- Bound as a plain Lua function rather than a dispatcher, which hl.bind accepts
-- alongside HL.Dispatcher values. Hyprland's swap dispatcher reports "no window
-- to swap with" only as a log line, so the edge has to be detected here instead
-- of by inspecting a return value.
--
-- Horizontal presses deliberately have no fallback: workspaces are a linear
-- sequence, so "left" has no workspace to mean.
-- The number keys cover 1-10, so that is as far as these bindings will travel.
-- The first five always exist; modules/rules.lua marks them persistent. The
-- rest come into being when a window is moved onto them.
local WORKSPACE_FIRST, WORKSPACE_LAST = 1, 10

local function workspace_exists(id)
    for _, workspace in ipairs(hl.get_workspaces()) do
        if workspace.id == id then return true end
    end
    return false
end

-- The workspace one step along `dir`, or nil when the direction is horizontal
-- or the step would leave the range.
--
-- `must_exist` is the difference between the two callers. Moving a window to
-- workspace 6 is a reason to create workspace 6; merely looking that way is
-- not, and would strand the focus on a blank screen — so focus stops at the
-- last workspace that exists while a window move can extend the range.
local function adjacent_workspace(dir, must_exist)
    local step = (dir == "up" and -1) or (dir == "down" and 1) or nil
    if not step then return nil end

    local active = hl.get_active_window()
    local current = active and active.workspace and active.workspace.id
    if not current then
        -- An empty workspace has no active window to ask.
        local workspace = hl.get_active_workspace()
        current = workspace and workspace.id
    end
    if not current then return nil end

    local target = current + step
    if target < WORKSPACE_FIRST or target > WORKSPACE_LAST then return nil end
    if must_exist and not workspace_exists(target) then return nil end
    return target
end

-- The edge a window or the focus arrives at, having travelled in `dir`: going
-- up, you come in from the bottom.
local function entering_edge(dir)
    return dir == "up" and "down" or "up"
end

local function swap_or_push(dir)
    return function()
        if has_neighbour(dir) then
            return hl.dispatch(hl.dsp.window.swap({ direction = dir }))
        end

        local target = adjacent_workspace(dir)
        if not target then return end

        without_window_animation(function()
            hl.dispatch(hl.dsp.window.move({ workspace = target }))
            slide_to_edge(entering_edge(dir))
        end)
    end
end

-- Focus the neighbour in `dir`, or cross to the adjacent workspace when there
-- is none, landing on the window nearest the edge you came in through so the
-- movement stays continuous. No animation suppression here: nothing is being
-- rearranged, only focused.
local function focus_or_switch(dir)
    return function()
        if has_neighbour(dir) then
            return hl.dispatch(hl.dsp.focus({ direction = dir }))
        end

        local target = adjacent_workspace(dir, true)
        if not target then return end

        hl.dispatch(hl.dsp.focus({ workspace = target }))
        focus_to_edge(entering_edge(dir))
    end
end

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    -- Only the vertical pair falls through to a workspace, so only it earns the
    -- longer description; the horizontal pair stops at the edge of the layout.
    local crosses = dir == "up" or dir == "down"
    hl.bind(mainMod .. " + " .. dir,
        focus_or_switch(dir),
        { desc = "Focus " .. dir .. (crosses and " (or cross to next workspace)" or "") })
    hl.bind(mainMod .. " + SHIFT + " .. dir,
        swap_or_push(dir),
        { desc = "Swap window " .. dir .. (crosses and " (or push to next workspace)" or "") })
    hl.bind(mainMod .. " + ALT + " .. dir,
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
