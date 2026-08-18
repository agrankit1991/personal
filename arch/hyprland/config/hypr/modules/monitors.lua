-- Displays.
--
-- Single monitor: LG ULTRAWIDE on DP-2. Mode verified against `hyprctl
-- monitors`, which reports 2560x1080 @ 59.978 Hz.
--
-- The retired hyprlang config in this repo declared DP-2 as 1920x1080@180 —
-- wrong resolution and wrong refresh rate. It was written for another machine.
-- If the mode string ever fails to match, Hyprland falls back to the display's
-- preferred mode rather than failing to start.

hl.monitor({
    output   = "DP-2",
    mode     = "2560x1080@59.98",
    position = "0x0",
    scale    = 1,
})
