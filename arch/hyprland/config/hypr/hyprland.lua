-- Hyprland config (Lua), tracked in the personal repo and linked to
-- ~/.config/hypr/hyprland.lua by arch/hyprland/setup.sh.
--
-- It started as the default file Hyprland 0.57 generates and was edited in
-- place, which is why the section banners and wiki links are still here.
-- The desktop shell is Noctalia: it is started from the AUTOSTART section,
-- most shell keys call it through `noctalia msg`, and the last lines of this
-- file load the colours it generates into ~/.config/hypr/noctalia.lua.
--
-- Wiki: https://wiki.hypr.land/configuring/
-- Check after an edit: `hyprctl configerrors` (Hyprland reloads on save;
-- after several quick saves run `hyprctl reload` first).


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-- The desk: two identical BenQ EW270Q panels side by side, used as one wide
-- screen (see the workspace rules and the SUPER + arrow keys). They are matched
-- by serial: the models are identical, so matching by port would silently swap
-- left and right if a cable moved. Positions are pinned because "auto" lays
-- monitors out in connection order, which need not match the desk; scale is
-- pinned to 1 because the positions are in unscaled pixels.
local leftScreen  = "desc:BNQ BenQ EW270Q X7T01266019"
local rightScreen = "desc:BNQ BenQ EW270Q X9T00756019"

-- Both report 60 Hz as "preferred" but run up to 200 Hz. 144 Hz is chosen over
-- 200 because games on this GPU (GTX 1660 Ti) land well below 144 fps anyway,
-- and VRR (misc.vrr below) covers the gap.
hl.monitor({
    output   = leftScreen,
    mode     = "2560x1440@144",
    position = "0x0",
    scale    = 1,
})
hl.monitor({
    output   = rightScreen,
    mode     = "2560x1440@144",
    position = "2560x0",
    scale    = 1,
})

-- Auto-HDR (the default, 1) sends HDR signalling whenever a fullscreen window
-- declares HDR, which fullscreen browser video did here. The BenQ answers every switch in and
-- out of HDR with a few seconds of black ("HDR content detected"), so fullscreen
-- stays SDR. Ruled out first: VRR (misc.vrr = 0 still blanked).
hl.config({
    render = {
        cm_auto_hdr = 0,
    },
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "ghostty"
local fileManager = "thunar"
local browser     = "org.ladybird.Ladybird.desktop"   -- desktop entry id; Ladybird is a per-user Flatpak
local editor      = "dev.zed.Zed.desktop"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function () 
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

-- Desktop shell (bar, launcher, notifications, lock screen). `uwsm app --`
-- runs it in its own systemd scope instead of inside the compositor's unit.
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- noctalia")
end)

-- Solaar, hidden: the Logitech MX Keys S mic mute and emoji keys only work
-- while it is running, because Solaar re-applies their diversion each time the
-- keyboard connects and acts on each press (see solaar/rules.yaml).
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- solaar --window=hide")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        -- Small gaps: 4 px between windows, 8 px to the screen edges and the bar.
        gaps_in  = 4,
        gaps_out = 8,

        -- Thin border; its colour is set at the end of this file, after the theme.
        border_size = 1,

        col = {
            active_border   = { colors = {"rgba(33ccffee)", "rgba(00ff99ee)"}, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 12,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Dim unfocused windows slightly, so focus is clear without a loud border.
        dim_inactive = true,
        dim_strength = 0.08,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
-- Workspaces slide horizontally: a higher-numbered one comes in from the right,
-- a lower one from the left. (The installer default was a quick cross-fade.)
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
        -- 2 = variable refresh only for fullscreen windows (games), so the desktop keeps a
        -- fixed rate. Set to 0 if the monitor flickers in game menus or loading screens.
        vrr                     = 2,
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        -- NumLock on when the session starts. The login screen has its own
        -- setting: /etc/sddm.conf.d/numlock.conf.
        numlock_by_default = true,

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- See https://wiki.hypr.land/configuring/core/binds/ for the bind syntax.

-- Everything from here to the Noctalia block is ported from the owner's earlier
-- Hyprland keymap (arch/hyprland/config/hypr/hyprland/bindings*.conf in the
-- personal repo), translated to the Lua dispatchers.

-- App launchers. `uwsm app --` starts each one in its own systemd scope and
-- takes either a command or a desktop entry id.
local launch = "uwsm app -- "
hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd(launch .. terminal))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(launch .. browser))
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd(launch .. editor))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.exec_cmd(launch .. fileManager))

-- Leave the session (the power menu on SUPER+Escape is the usual way out).
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Universal copy / paste / cut: SUPER+C, V, X send the legacy Ctrl+Insert,
-- Shift+Insert and Ctrl+X to the focused window, which GTK, Qt, Electron and
-- terminals all honour. Ghostty's tracked config maps those two Insert combos
-- to its clipboard for exactly this.
hl.bind(mainMod .. " + C", hl.dsp.send_shortcut({ mods = "CTRL",  key = "Insert" }))
hl.bind(mainMod .. " + V", hl.dsp.send_shortcut({ mods = "SHIFT", key = "Insert" }))
hl.bind(mainMod .. " + X", hl.dsp.send_shortcut({ mods = "CTRL",  key = "X" }))

-- Close, float, fullscreen, layout
hl.bind(mainMod .. " + W", hl.dsp.window.close())
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))    -- dwindle only

-- Emergency: force-kill the process of every open window (SIGKILL, no save prompts).
hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd("hyprctl clients -j | jq -r '.[].pid' | xargs -r kill -9"))

-- Noctalia shell, driven over its IPC (`noctalia msg --help` lists every command).
-- Control centre sits on A, not the S that Noctalia's docs suggest, because S is
-- the scratchpad workspace below.
local shell = "noctalia msg "
hl.bind(mainMod .. " + Space",    hl.dsp.exec_cmd(shell .. "panel-toggle launcher"))
hl.bind(mainMod .. " + A",        hl.dsp.exec_cmd(shell .. "panel-toggle control-center"))
hl.bind(mainMod .. " + Escape",   hl.dsp.exec_cmd(shell .. "panel-toggle session"))
hl.bind(mainMod .. " + L",        hl.dsp.exec_cmd(shell .. "session lock"))
hl.bind(mainMod .. " + CTRL + V", hl.dsp.exec_cmd(shell .. "panel-toggle clipboard"))
hl.bind(mainMod .. " + comma",    hl.dsp.exec_cmd(shell .. "settings-toggle"))
hl.bind("ALT + Tab",              hl.dsp.exec_cmd(shell .. "window-switcher hold"))
hl.bind("ALT + SHIFT + Tab",      hl.dsp.exec_cmd(shell .. "window-switcher hold reverse"))
hl.bind("Print",                  hl.dsp.exec_cmd(shell .. "screenshot-region"))
hl.bind(mainMod .. " + Print",    hl.dsp.exec_cmd(shell .. "screenshot-fullscreen"))
-- The Logitech MX Keys S screenshot key (in the block above the numpad) does not
-- send a Print keycode: it types the chord SUPER + SHIFT + S, the Windows
-- snipping shortcut. Bound here so that key does what Print does.
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(shell .. "screenshot-region"))

-- Focus with SUPER + arrows; swap the window with its neighbour with SUPER + SHIFT + arrows.
-- The two screens act as one wide desk. Left and right continue past the edge
-- of the workspace: with no tiled window on that side, SUPER + arrow crosses to
-- the screen beside it and SUPER + SHIFT + arrow carries the active window
-- there. At the outer edges of the desk both stop.

-- True when a tiled window on the active workspace lies entirely to the given
-- side ("left" or "right") of the active window.
local function hasNeighbour(dir)
    local win = hl.get_active_window()
    if not win then return false end
    for _, other in ipairs(hl.get_workspace_windows(hl.get_active_workspace())) do
        if other.address ~= win.address and not other.floating then
            if dir == "right" and other.at.x >= win.at.x + win.size.x then return true end
            if dir == "left"  and other.at.x + other.size.x <= win.at.x then return true end
        end
    end
    return false
end

-- The monitor directly beside the active one on the given side, or nil at the
-- outer edge of the desk.
local function screenBeside(dir)
    local here = hl.get_active_monitor()
    if not here then return nil end
    local nearest
    for _, other in ipairs(hl.get_monitors()) do
        local onThatSide = (dir == "right" and other.x > here.x) or (dir == "left" and other.x < here.x)
        if onThatSide and (not nearest or math.abs(other.x - here.x) < math.abs(nearest.x - here.x)) then
            nearest = other
        end
    end
    return nearest
end

-- The tiled window on a screen's visible workspace that lies against the edge
-- facing the active window (its left edge when arriving from the left), or nil
-- when that workspace has none. Of several windows stacked along that edge, the
-- one most level with the active window wins, so crossing lands where the eye
-- expects. Hyprland's own directional focus went to that screen's last-used
-- window instead when tried (once, from a fullscreen window).
local function windowFacing(screen, dir)
    local from = hl.get_active_window()
    local level = from and (from.at.y + from.size.y / 2) or (screen.y + screen.height / 2)
    local best, bestEdge, bestOffset
    for _, win in ipairs(hl.get_workspace_windows(screen.active_workspace)) do
        if not win.floating then
            -- Smaller is closer to the facing edge, in both directions.
            local edge   = (dir == "right") and win.at.x or -(win.at.x + win.size.x)
            local offset = math.abs(win.at.y + win.size.y / 2 - level)
            if not best or edge < bestEdge or (edge == bestEdge and offset < bestOffset) then
                best, bestEdge, bestOffset = win, edge, offset
            end
        end
    end
    return best
end

for _, dir in ipairs({ "left", "right" }) do
    -- A window carried to the right arrives from the left, so it belongs at the
    -- left edge of the new screen, and the other way round.
    local arrivalSide = (dir == "right") and "left" or "right"

    hl.bind(mainMod .. " + " .. dir, function()
        if hasNeighbour(dir) then
            hl.dispatch(hl.dsp.focus({ direction = dir }))
            return
        end
        local screen = screenBeside(dir)
        if not screen or not screen.active_workspace then return end
        local target = windowFacing(screen, dir)
        if target then
            hl.dispatch(hl.dsp.focus({ window = target }))
        else
            hl.dispatch(hl.dsp.focus({ monitor = screen.name }))
        end
    end)

    hl.bind(mainMod .. " + SHIFT + " .. dir, function()
        if hasNeighbour(dir) then
            hl.dispatch(hl.dsp.window.swap({ direction = dir }))
            return
        end
        local screen = screenBeside(dir)
        if not screen or not screen.active_workspace or not hl.get_active_window() then return end
        hl.dispatch(hl.dsp.window.move({ workspace = screen.active_workspace.id }))
        -- Step it towards the arrival edge only while a window is still on that
        -- side: at the edge, one more step would carry it back across the
        -- screens. The window count bounds the loop.
        for _ = 1, #hl.get_workspace_windows(hl.get_active_workspace()) do
            if not hasNeighbour(arrivalSide) then break end
            hl.dispatch(hl.dsp.window.move({ direction = arrivalSide }))
        end
    end)
end
for _, dir in ipairs({ "up", "down" }) do
    hl.bind(mainMod .. " + " .. dir,         hl.dsp.focus({ direction = dir }))
    hl.bind(mainMod .. " + SHIFT + " .. dir, hl.dsp.window.swap({ direction = dir }))
end

-- Resize the active window in 100 px steps: SUPER + minus/equal for width,
-- SUPER + SHIFT + minus/equal for height.
hl.bind(mainMod .. " + minus",         hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + equal",         hl.dsp.window.resize({ x = 100,  y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 100,  relative = true }), { repeating = true })

-- Workspaces: SUPER + [1-9, 0] switches, SUPER + SHIFT + n moves the window and
-- follows it, SUPER + SHIFT + ALT + n moves the window and stays put. Each
-- number lives on a fixed screen (see the workspace rules), so these keys can
-- also change screens.
local numberedWorkspaces = 10
for i = 1, numberedWorkspaces do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,               hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,       hl.dsp.window.move({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Next and previous workspace on the focused screen, and the last-used one
hl.bind(mainMod .. " + Tab",         hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + CTRL + Tab",  hl.dsp.focus({ workspace = "previous" }))

-- Scratchpad
hl.bind(mainMod .. " + S",       hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mainMod .. " + ALT + S", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

-- Window groups (tabbed windows): toggle, leave, join the group in a direction
hl.bind(mainMod .. " + G",       hl.dsp.group.toggle())
hl.bind(mainMod .. " + ALT + G", hl.dsp.window.move({ out_of_group = true }))
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mainMod .. " + ALT + " .. dir, hl.dsp.window.move({ into_group = dir }))
end
-- Inside a group the same left/right keys also step through its windows, as
-- they did in the old keymap; only one of the two actions applies at a time.
hl.bind(mainMod .. " + ALT + left",        hl.dsp.group.prev())
hl.bind(mainMod .. " + ALT + right",       hl.dsp.group.next())
hl.bind(mainMod .. " + ALT + Tab",         hl.dsp.group.next())
hl.bind(mainMod .. " + ALT + SHIFT + Tab", hl.dsp.group.prev())
hl.bind(mainMod .. " + ALT + mouse_down",  hl.dsp.group.next())
hl.bind(mainMod .. " + ALT + mouse_up",    hl.dsp.group.prev())
for i = 1, 5 do
    hl.bind(mainMod .. " + ALT + " .. i, hl.dsp.group.active({ index = i }))
end

-- Scroll through the focused screen's workspaces with SUPER + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "m-1" }))

-- Move/resize windows with SUPER + left/right mouse button and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Volume and brightness keys go through Noctalia rather than wpctl/brightnessctl
-- so that its on-screen display shows the change.
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(shell .. "volume-up"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(shell .. "volume-down"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(shell .. "volume-mute"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(shell .. "mic-mute"),        { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(shell .. "brightness-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(shell .. "brightness-down"), { locked = true, repeating = true })

-- Media-player keys also go through Noctalia (no playerctl needed), so the keys
-- and the shell's media widget act on the same player.
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(shell .. "media next"),     { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(shell .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(shell .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(shell .. "media previous"), { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Each workspace belongs to one screen: odd numbers to the left, even to the
-- right, so 1|2 and 3|4 sit side by side as pairs. Each bar lists only its own
-- screen's workspaces. 1 to 4 are kept alive while empty, so both bars always
-- show the same two in the same place; higher numbers appear on their screen
-- while they hold windows. Each screen starts on its lowest workspace.
local pinnedWorkspaces = 4
for i = 1, numberedWorkspaces do
    hl.workspace_rule({
        workspace  = tostring(i),
        monitor    = (i % 2 == 1) and leftScreen or rightScreen,
        persistent = i <= pinnedWorkspaces,
        default    = i <= 2,
    })
end

-- Noctalia: Hyprland's layer animations glitch against the shell's own surfaces
-- (a panel tears when reopened while it is still closing), so they are switched
-- off for those surfaces only. From Noctalia's Hyprland documentation.
hl.layer_rule({
    name  = "noctalia-no-anim",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    no_anim = true,
})

-- Noctalia: its settings window floats at a fixed share of the monitor instead of tiling.
hl.window_rule({
    name  = "noctalia-settings-float",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = "monitor_w*0.5625 monitor_h*0.85",
})

-- For Noctalia Color templates
--
-- Noctalia's `hyprland` theme template generates ~/.config/hypr/noctalia.lua.
-- Two constraints shape the line below:
--   * On a fresh install that file does not exist until the shell has applied
--     its templates once, so loading it is wrapped in pcall: a missing file
--     means an unthemed border, not a config error on first login.
--   * The template's hook appends its own loader to this file unless it finds
--     the literal text require("noctalia") here, so that call is kept verbatim.
local themed, noctalia = pcall(function() return require("noctalia") end)
if themed then
    noctalia.apply_theme()

    -- Calmer focus border than the theme's default. apply_theme() above paints
    -- the active border in the palette's primary accent; this replaces it with
    -- the palette's secondary colour. It reads the colour from the generated
    -- file, so it follows palette changes, and it must stay after apply_theme().
    hl.config({
        general = {
            col = { active_border = noctalia.colors.secondary },
        },
    })
end
