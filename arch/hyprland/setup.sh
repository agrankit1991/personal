#!/bin/bash
# Hyprland desktop setup: the compositor started through uwsm, the Noctalia
# shell (bar, launcher, notifications, lock screen, polkit agent), the
# keyring, Thunar, the viewers and default apps, and the theme.
#
# Configuration is tracked under arch/hyprland/config/ and linked into
# ~/.config, so editing a file in the repo changes the live desktop:
#   hypr/hyprland.lua      keybinds, window rules, look, autostart of Noctalia
#                          and Solaar
#   noctalia/config.toml   every shell setting (bar, idle, lock screen, ...)
#   uwsm/env               environment for graphical apps
#   gtk-3.0/gtk.css        Thunar styling on top of Noctalia's GTK theme
#   brave-flags.conf       makes Brave keep its encryption key in the keyring
#   solaar/rules.yaml      makes the Logitech keyboard's mic mute and emoji
#                          keys work
#
# Two kinds of step cannot be done by linking files, and are why this
# installer is meant to be run twice on a fresh machine:
#   - Steps that need the running shell (applying theme templates, the
#     weather location). They are skipped with a message until Noctalia is
#     up, so the second run, from inside the new desktop, completes them.
#   - Noctalia's first-start wizard, which is answered by hand.
#
# Package lists live under arch/packages/hyprland-*.txt, not inline here.
# The reasoning behind each choice is in NOCTALIA_SETUP.md beside this file.
#
# Depends on: shared/lib/{log,backup,packages,prompt}.sh, arch/lib/pacman.sh.

install_hyprland_component() {
    log_section "Hyprland Desktop"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

    local list
    for list in base fonts theme; do
        read_package_list "$repo_root/arch/packages/hyprland-$list.txt"
        install_pkg "${PACKAGE_LIST[@]}"
    done
    xdg-user-dirs-update

    _link_hypr_config
    _install_hypr_keyring "$repo_root"
    _install_hypr_file_manager "$repo_root"
    _install_hypr_default_apps "$repo_root"
    _install_hypr_logitech_keyboard "$repo_root"
    _hide_launcher_entries
    _set_day_first_dates
    _finish_in_noctalia_session

    log_success "Hyprland desktop setup complete"
}

# True when the Noctalia shell is running and answering on its IPC socket.
noctalia_is_running() {
    command -v noctalia >/dev/null 2>&1 && noctalia msg status >/dev/null 2>&1
}

_link_hypr_config() {
    local src_dir
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config"

    log_info "Linking the desktop's config files..."
    # Single files, not the directories: Noctalia generates files of its own
    # next to each of these (hypr/noctalia.lua, gtk-3.0/noctalia.css), and a
    # linked directory would put them in the repo.
    link_file "$src_dir/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
    link_file "$src_dir/noctalia/config.toml" "$HOME/.config/noctalia/config.toml"
    link_file "$src_dir/uwsm/env" "$HOME/.config/uwsm/env"
    link_file "$src_dir/gtk-3.0/gtk.css" "$HOME/.config/gtk-3.0/gtk.css"
}

# The keyring holds app secrets and is unlocked by the login manager's PAM
# lines (see login-screen.sh). SSH keys stay out of it: they are served by
# OpenSSH's own agent, a user socket whose address uwsm/env and the zsh
# config both export.
_install_hypr_keyring() {
    local repo_root="$1"
    read_package_list "$repo_root/arch/packages/hyprland-keyring.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    systemctl --user enable --now ssh-agent.socket >/dev/null 2>&1

    # Tells Brave to keep its encryption key in the keyring; see the file for
    # why Hyprland needs that spelled out. Linked whether or not Brave is
    # installed yet, because it has to be in place before Brave's first start.
    local src_dir
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config"
    link_file "$src_dir/brave-flags.conf" "$HOME/.config/brave-flags.conf"

    log_success "Keyring installed, ssh-agent socket enabled"
}

_install_hypr_file_manager() {
    local repo_root="$1"
    read_package_list "$repo_root/arch/packages/hyprland-file-manager.txt"
    install_pkg "${PACKAGE_LIST[@]}"
    xdg-mime default thunar.desktop inode/directory

    # Created once and then left alone: GTK rewrites this file whenever a
    # bookmark is added or removed in the sidebar.
    local bookmarks="$HOME/.config/gtk-3.0/bookmarks"
    if [ ! -e "$bookmarks" ]; then
        mkdir -p "$(dirname "$bookmarks")"
        printf 'file://%s\n' "$HOME/Documents" "$HOME/Downloads" "$HOME/Pictures" \
            "$HOME/Videos" "$HOME/Music" "$HOME/code" > "$bookmarks"
    fi

    # Thunar keeps its preferences in xfconf and rewrites them itself, so they
    # are set through xfconf-query rather than by tracking its XML file.
    if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
        log_warn "No D-Bus session: Thunar's preferences were not set. Re-run from a desktop session."
        return 0
    fi
    xfconf-query -c thunar -p /hidden-bookmarks -n -a \
        -t string -s "computer:///" -t string -s "recent:///" \
        -t string -s "network:///" -t string -s "file://$HOME/Desktop"
    xfconf-query -c thunar -p /shortcuts-icon-size -n -t string -s THUNAR_ICON_SIZE_24
    xfconf-query -c thunar -p /last-image-preview-visible -n -t bool -s false
    xfconf-query -c thunar -p /last-menubar-visible -n -t bool -s false
    xfconf-query -c thunar -p /last-location-bar -n -t string -s ThunarLocationButtons
    # Off because of gtk.css: with Thunar's own file highlighting on, it
    # paints selected rows itself and ignores the CSS background, which left
    # accent-coloured text on an accent-coloured row.
    xfconf-query -c thunar -p /misc-highlighting-enabled -n -t bool -s false
    log_success "Thunar installed and configured"
}

_install_hypr_default_apps() {
    local repo_root="$1"
    read_package_list "$repo_root/arch/packages/hyprland-viewers.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    log_info "Setting default apps..."
    xdg-mime default org.gnome.Loupe.desktop image/png image/jpeg image/gif image/webp \
        image/svg+xml image/bmp image/tiff image/avif image/heic
    xdg-mime default org.gnome.Papers.desktop application/pdf
    xdg-mime default mpv.desktop video/mp4 video/x-matroska video/webm video/quicktime \
        video/x-msvideo video/mpeg audio/mpeg audio/flac audio/ogg audio/x-wav audio/mp4 \
        audio/aac audio/opus

    # Ladybird is a per-user Flatpak installed by the apps component. Its
    # launcher entry lives in the user's Flatpak export directory, which the
    # session only searches after the first reboot following Flatpak's
    # install, hence the explicit XDG_DATA_DIRS: xdg-settings must be able to
    # find the entry.
    local flatpak_exports="$HOME/.local/share/flatpak/exports/share"
    if [ -e "$flatpak_exports/applications/org.ladybird.Ladybird.desktop" ]; then
        XDG_DATA_DIRS="$flatpak_exports:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" \
            xdg-settings set default-web-browser org.ladybird.Ladybird.desktop
        log_success "Default browser: Ladybird"
    else
        log_info "Ladybird is not installed; the default browser is left as it is"
    fi
}

# Makes the mic mute and emoji keys of the Logitech MX Keys S work. These keys
# send no key event of their own; Solaar has to "divert" each one and then
# acts on the press as config/solaar/rules.yaml says. hyprland.lua autostarts
# Solaar, because both halves only hold while it is running.
#
# The diversion is a per-device setting that Solaar keeps in its own
# ~/.config/solaar/config.yaml. That file is not tracked: Solaar rewrites it
# and it holds the devices' serial numbers. So the setting is applied here,
# which needs the keyboard connected and readable. On a machine where Solaar
# was only just installed that can take a re-plug of the receiver or a
# reboot, hence a warning and not a failure.
_install_hypr_logitech_keyboard() {
    local repo_root="$1"
    read_package_list "$repo_root/arch/packages/hyprland-logitech-keyboard.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    local src_dir
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config"
    link_file "$src_dir/solaar/rules.yaml" "$HOME/.config/solaar/rules.yaml"

    # One entry per key that has a rule in rules.yaml, named as `solaar show`
    # prints it. A rule for a key that is not diverted never fires.
    local key
    for key in "Mute Microphone" "Emoji"; do
        if ! solaar config "MX Keys S" divert-keys "$key" Diverted >/dev/null 2>&1; then
            log_warn "MX Keys S not reachable: its mic mute and emoji keys were not set up."
            log_warn "Connect the keyboard (re-plug the receiver or reboot), then run this installer again."
            return 0
        fi
    done
    log_success "MX Keys S mic mute and emoji keys diverted to Solaar"
}

# Hides launcher entries that are settings pages, helper tools or terminal
# programs rather than apps started by name. Noctalia's launcher has no
# ignore list, so this is the XDG way: a per-user copy of the entry with
# NoDisplay=true. The app stays installed and keeps its file associations;
# deleting the copy brings the entry back.
_hide_launcher_entries() {
    local hidden_ids=(thunar-settings thunar-volman-settings thunar-bulk-rename uuctl
        xfce4-about lstopo qv4l2 qvidcap btop htop nvim vim)
    local override_dir="$HOME/.local/share/applications" id system_entry
    mkdir -p "$override_dir"
    for id in "${hidden_ids[@]}"; do
        system_entry="/usr/share/applications/$id.desktop"
        # The list depends on what is installed; absent entries are skipped.
        if [ -f "$system_entry" ]; then
            awk 'BEGIN { done = 0 }
                 /^NoDisplay=/ { next }
                 { print }
                 /^\[Desktop Entry\]$/ && !done { print "NoDisplay=true"; done = 1 }' \
                "$system_entry" > "$override_dir/$id.desktop"
        fi
    done
    log_success "Launcher shows apps only (settings pages and terminal tools hidden)"
}

# British date and time formats (day first, 24-hour, weeks start Monday) for
# everything that follows the locale; the language stays en_US. Takes effect
# at the next login.
_set_day_first_dates() {
    if ! locale -a 2>/dev/null | grep -qi '^en_GB\.utf-\?8$'; then
        backup_root_file /etc/locale.gen
        sudo sed -i 's/^#\s*en_GB.UTF-8 UTF-8/en_GB.UTF-8 UTF-8/' /etc/locale.gen
        sudo locale-gen >/dev/null
    fi
    if grep -q '^LC_TIME=' /etc/locale.conf 2>/dev/null; then
        log_success "Date and time format already set ($(grep '^LC_TIME=' /etc/locale.conf))"
    else
        backup_root_file /etc/locale.conf
        printf 'LC_TIME=en_GB.UTF-8\n' | sudo tee -a /etc/locale.conf >/dev/null
        log_success "Dates are day-first from the next login (LC_TIME=en_GB.UTF-8)"
    fi
}

# Steps that talk to the running shell. Skipped, with instructions, when
# Noctalia is not up: on a fresh machine that is the first run of the
# installer, before the reboot into the new desktop.
_finish_in_noctalia_session() {
    if ! noctalia_is_running; then
        log_warn "Noctalia is not running, so two steps are still open:"
        log_warn "  - applying the theme templates (GTK, terminal tools, icons)"
        log_warn "  - the weather location"
        log_warn "Reboot, log in to Hyprland, answer Noctalia's first-start wizard,"
        log_warn "then run this installer again to finish them."
        return 0
    fi
    _apply_theme_templates
    _set_weather_location
}

# Renders Noctalia's theme templates (the lists are in noctalia/config.toml)
# so GTK, Ghostty, bat, fzf, lazygit, Neovim, Thunar and the icon theme
# follow the shell's palette.
_apply_theme_templates() {
    # One file from a built-in template and one from a community template:
    # both present means a full apply has already happened.
    if [ -f "$HOME/.config/hypr/noctalia.lua" ] && [ -f "$HOME/.config/fzf/themes/noctalia.sh" ]; then
        log_success "Theme templates already applied"
        return 0
    fi

    # The lazyvim template is gated on a file LazyVim only writes during an
    # interactive start. Without it Noctalia skips the colourscheme but still
    # installs a plugin spec selecting it, and Neovim then starts with an
    # error. Creating the file first avoids that.
    if command -v nvim >/dev/null 2>&1 && [ ! -f "$HOME/.config/nvim/lazyvim.json" ]; then
        log_info "Preparing LazyVim (first-run plugin install)..."
        nvim --headless "+Lazy! sync" +qa >/dev/null 2>&1 || true
        nvim --headless "+lua LazyVim.json.save()" +qa >/dev/null 2>&1 || true
    fi

    log_info "Applying theme templates (takes about 30 seconds)..."
    # Twice on purpose. The first apply reports failures: the community
    # templates are still downloading, and one script serves both GTK
    # templates and runs before the GTK 4 file exists. The second is clean.
    noctalia msg templates-apply >/dev/null 2>&1 || true
    sleep 20
    if noctalia msg templates-apply >/dev/null 2>&1; then
        log_success "Theme templates applied"
    else
        log_warn "templates-apply reported a problem; see ~/.cache/noctalia/noctalia.log"
    fi
    log_info "Zed gets its theme file after Zed has been started once and templates are applied again"
}

# The weather location is set by coordinates rather than by place name,
# because a name is sent to Noctalia's server for lookup. The coordinates are
# asked for here and saved by Noctalia in its state file, never in the repo.
_set_weather_location() {
    if grep -q '^\[location\]' "$HOME/.local/state/noctalia/settings.toml" 2>/dev/null; then
        log_success "Weather location already set"
        return 0
    fi

    local latitude longitude number='^-?[0-9]+(\.[0-9]+)?$'
    ask_value "Weather: latitude, one decimal place is enough, e.g. 51.5 (empty to skip):"
    latitude="$ASKED_VALUE"
    if [ -z "$latitude" ]; then
        log_warn "No location given: the weather widget stays blank"
        return 0
    fi
    ask_value "Weather: longitude, e.g. -0.1:"
    longitude="$ASKED_VALUE"
    if ! [[ "$latitude" =~ $number && "$longitude" =~ $number ]]; then
        log_warn "Latitude and longitude must be plain numbers; weather location not set"
        return 0
    fi

    noctalia msg config-set location.latitude "$latitude" >/dev/null
    noctalia msg config-set location.longitude "$longitude" >/dev/null
    log_success "Weather location set"
}
