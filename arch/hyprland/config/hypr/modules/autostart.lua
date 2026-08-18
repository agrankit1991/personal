-- Processes started with the session.
--
-- The rule this file encodes: if systemd, D-Bus activation, or XDG autostart
-- already owns a process's lifecycle, the compositor must not also start it.
-- Two supervisors for one process is how you get duplicates and races. That
-- rules out almost everything:
--
--   dunst    — D-Bus activated. org.knopwob.dunst.service maps
--              org.freedesktop.Notifications to dunst.service.
--   polkit   — XDG autostart under uwsm, from
--              /etc/xdg/autostart/polkit-kde-authentication-agent-1.desktop.
--   cliphist — cliphist.service, bound to graphical-session.target.
--
-- Noctalia is the exception that proves the rule: it ships no systemd unit and
-- is a compositor-scoped shell — bar, launcher, notifications, OSD, lock screen
-- and session panel — so its lifetime genuinely is the compositor's. It is
-- launched through `uwsm app --` so it still lands in its own systemd scope.

hl.on("hyprland.start", function()
    hl.exec_cmd("uwsm app -- noctalia -d")
end)
