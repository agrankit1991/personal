-- Window and layer rules.
--
-- Both rules are carried over from stock unchanged. App-specific rules (browser
-- opacity, Steam, dialogs) lived in the retired hyprlang config and are not
-- reinstated here — they reference apps that are not installed yet, and porting
-- rules for software that isn't present is how config rots.

hl.window_rule({
    -- Ignore maximize requests from applications.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    -- Works around XWayland drag-and-drop producing a stray focusable surface.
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

-- Five workspaces always exist, whether or not anything is on them, so the bar
-- shows a stable row rather than one that grows and shrinks as windows come and
-- go. Beyond these, workspaces are created on demand — moving a window past the
-- last one brings the next into being.
--
-- `workspace` is a string here, not a number; the rule spec types it that way.
local PERSISTENT_WORKSPACES = 5

for i = 1, PERSISTENT_WORKSPACES do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end
