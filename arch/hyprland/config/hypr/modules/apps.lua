-- Default applications.
--
-- Read from the session environment rather than hardcoded, so that keybinds,
-- the shell, scripts and xdg-open all agree on what "the terminal" means. The
-- values are set once in ~/.config/uwsm/env.
--
-- The fallbacks are not decoration: the plain (non-uwsm) Hyprland session is
-- kept as a recovery path and does not source that file, so without them the
-- keybinds would launch nothing in exactly the session you would be using to
-- fix a problem.

return {
    terminal     = os.getenv("TERMINAL")     or "kitty",
    browser      = os.getenv("BROWSER")      or "brave",
    editor       = os.getenv("EDITOR")       or "zeditor --wait",
    gui_editor   = os.getenv("GUI_EDITOR")   or "zeditor",
    file_manager = os.getenv("FILE_MANAGER") or "thunar",
}
