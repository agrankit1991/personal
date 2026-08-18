-- Keyboard, pointer and gestures.

hl.config({
    input = {
        kb_layout = "us",

        follow_mouse = 1,
        sensitivity  = 0, -- -1.0 to 1.0; 0 means no modification

        -- This is a desktop with a numpad, so NumLock on at login is the
        -- sensible default. Note this only covers the Hyprland session — the
        -- SDDM login field and the initrd are separate, see SETUP_PLAN.md.
        numlock_by_default = true,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- The stock config shipped an `hl.device` block for a device named
-- "epic-mouse-v1". That is upstream's placeholder example, not hardware that
-- exists here, so it is intentionally not carried over.
