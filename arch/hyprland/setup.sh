#!/bin/bash
# Hyprland desktop setup: compositor, uwsm session, secrets, clipboard, and the
# configuration tree.
#
# Package lists live under arch/packages/hyprland-*.txt, not inline here.
#
# Two conventions this file follows, both documented at length in
# arch/hyprland/SETUP_PLAN.md:
#
#   1. The session runs under uwsm, so session-wide environment belongs in
#      config/uwsm/env rather than in the compositor config. uwsm's preloader
#      exports it into the systemd user environment, where dbus-activated
#      services and XDG portals can see it.
#   2. Nothing is started from the compositor that systemd, D-Bus activation or
#      XDG autostart already owns. That is why there are no exec-once entries
#      for dunst, polkit or cliphist here. The polkit agent is a systemd user
#      unit rather than the XDG autostart entry it looks like it should be;
#      config/systemd/plasma-polkit-agent.service.d/install.conf explains why.
#
# Depends on: shared/lib/{log,backup,packages}.sh, arch/lib/pacman.sh,
# arch/components/sddm-numlock.sh.

install_hyprland_component() {
    log_section "Hyprland Desktop"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

    read_package_list "$repo_root/arch/packages/hyprland-base.txt"
    install_pkg "${PACKAGE_LIST[@]}"
    read_package_list "$repo_root/arch/packages/hyprland-fonts.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    _install_hypr_config
    _install_hypr_shell
    _install_hypr_media
    _install_hypr_icons
    _install_hypr_qt_theme
    _install_hypr_editor_theme
    _install_hypr_browser_theme
    _install_hypr_disk_mounting
    _install_hypr_keyring
    _install_hypr_login_theme
    _install_hypr_login_manager
    _install_hypr_user_services

    log_success "Hyprland desktop setup complete"
    log_warn "Log out and choose \"Hyprland (uwsm-managed)\" at the SDDM session" \
        "selector — the plain \"Hyprland\" entry skips uwsm, and with it the" \
        "session environment and XDG autostart."
}

# Links the config tree rather than copying it, so editing a file in the repo
# takes effect on the next reload with no re-run of this script.
_install_hypr_config() {
    local src_dir
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config"

    log_info "Installing Hyprland config..."
    link_dir "$src_dir/hypr" "$HOME/.config/hypr"
    link_dir "$src_dir/uwsm" "$HOME/.config/uwsm"

    link_dir "$src_dir/noctalia" "$HOME/.config/noctalia"

    # Linked as a single file, not a directory: systemd writes its own .wants
    # symlinks into ~/.config/systemd/user, which must stay a real directory.
    link_file "$src_dir/systemd/cliphist.service" \
        "$HOME/.config/systemd/user/cliphist.service"

    # Drop-in that gives the polkit agent's shipped unit an [Install] section;
    # see the file itself for why the agent's XDG autostart entry cannot start
    # it here. Linked per-file for the same reason as cliphist.service, one
    # level further down.
    link_file "$src_dir/systemd/plasma-polkit-agent.service.d/install.conf" \
        "$HOME/.config/systemd/user/plasma-polkit-agent.service.d/install.conf"

    # Chromium-family password store. Without this, Brave keeps passwords in an
    # unencrypted basic store instead of handing them to gnome-keyring — the
    # secret service set up by _install_hypr_keyring. It is a flags file rather
    # than a setting because the choice must be made before the browser starts.
    link_file "$src_dir/brave-flags.conf" "$HOME/.config/brave-flags.conf"
    link_file "$src_dir/chromium-flags.conf" "$HOME/.config/chromium-flags.conf"

    # Default applications per MIME type. Linked rather than copied because file
    # managers and browsers rewrite it on "open with -> always", and the change
    # is worth keeping.
    link_file "$src_dir/mimeapps.list" "$HOME/.config/mimeapps.list"

    mkdir -p "$HOME/Pictures/Screenshots"
}

_install_hypr_shell() {
    log_info "Installing Noctalia shell..."
    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/hyprland-shell.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    # GTK theme, from the AUR. Must be present *before* templates are applied,
    # or Noctalia skips setting gtk-theme and GTK apps stay light.
    read_package_list "$repo_root/arch/packages/hyprland-aur.txt"
    install_aur "${PACKAGE_LIST[@]}"

    # Brightness over DDC/CI needs the i2c-dev module present at every boot and
    # the user in the i2c group; ddcutil talks to the monitor over the display
    # cable rather than through a backlight device, of which this machine has
    # none. Group membership only takes effect at the next login.
    echo 'i2c-dev' | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null
    sudo modprobe -q i2c-dev || true
    if id -nG "$USER" | tr ' ' '\n' | grep -qx i2c; then
        log_success "Already in the i2c group"
    else
        sudo usermod -aG i2c "$USER"
        log_warn "Added to the i2c group — monitor brightness works after the next login."
    fi
}

# qt6ct reads its colour scheme by absolute path, so unlike every other config
# here this file cannot be symlinked out of the repo — the path embeds $HOME,
# and a hardcoded username is exactly what made the previous Hyprland config
# unusable on this machine. It is generated instead. The palette it points at is
# rendered by Noctalia's `qt` template.
# Media players and thumbnailers.
_install_hypr_media() {
    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/hyprland-media.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    # tumbler loads its format plugins once, at start, and is D-Bus activated —
    # so a daemon already running when a thumbnailer is installed keeps handing
    # out generic icons until something restarts it. Nothing will, and the
    # result looks like thumbnails that simply do not work.
    # -x matches the process name, not the command line. `pkill -f tumblerd`
    # also matches this very script, whose arguments contain that word, so the
    # installer would terminate itself partway through.
    pkill -x tumblerd >/dev/null 2>&1 || true

    log_success "Media applications and thumbnailers installed"
}

# Papirus icons, with folders following the palette.
#
# Noctalia's papirus-icons community template does the colour selection: it maps
# the palette accent onto the nearest of papirus-folders' named colours, since
# that script cannot take arbitrary hex. But it only ever touches
# ~/.local/share/icons/Papirus — the light variant — while a dark desktop wants
# Papirus-Dark, so its work would otherwise be invisible.
#
# This mirrors the template's choice onto a user-local Papirus-Dark. Reading the
# colour back out of the symlink the template just wrote is deliberate: it keeps
# one decision in one place rather than re-deriving the nearest colour here and
# risking a different answer.
_install_hypr_icons() {
    log_info "Applying icon theme..."

    local user_icons="$HOME/.local/share/icons"
    local light="$user_icons/Papirus"
    local dark="$user_icons/Papirus-Dark"

    local colour=""
    if [ -L "$light/64x64/places/folder.svg" ]; then
        # e.g. folder-palebrown.svg -> palebrown
        colour="$(basename "$(readlink "$light/64x64/places/folder.svg")" .svg)"
        colour="${colour#folder-}"
    fi

    if [ -n "$colour" ] && command -v papirus-folders >/dev/null 2>&1; then
        [ -d "$dark" ] || cp -r /usr/share/icons/Papirus-Dark "$user_icons/"
        papirus-folders -C "$colour" -t Papirus-Dark >/dev/null 2>&1 ||
            log_warn "Could not recolour Papirus-Dark folders to '$colour'"
        log_success "Papirus-Dark folders set to '$colour', matching the palette"
    else
        log_warn "Papirus template has not run yet; folders keep their default colour."
    fi

    if command -v gsettings >/dev/null 2>&1; then
        gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
    fi
}

# Noctalia's community VS Code template renders a colour-theme JSON into an
# extension directory but writes no package.json, so VS Code has no manifest to
# load it with and silently ignores it. Supply the manifest.
#
# VS Code also indexes extensions in extensions.json and will not read a
# directory absent from that index, so the index is dropped to force a rescan
# on next start. It is rebuilt automatically; an empty list is the state a fresh
# install begins from.
_install_hypr_editor_theme() {
    local ext_dir="$HOME/.vscode/extensions/noctalia.noctaliatheme-0.0.5"

    [ -d "$ext_dir/themes" ] || return 0

    cat >"$ext_dir/package.json" <<'JSON'
{
  "name": "noctaliatheme",
  "displayName": "Noctalia Theme",
  "description": "Colour theme generated by Noctalia from the current wallpaper.",
  "publisher": "noctalia",
  "version": "0.0.5",
  "engines": { "vscode": "^1.0.0" },
  "categories": ["Themes"],
  "contributes": {
    "themes": [
      {
        "label": "Noctalia",
        "uiTheme": "vs-dark",
        "path": "./themes/NoctaliaTheme-color-theme.json"
      }
    ]
  }
}
JSON
    rm -f "$HOME/.vscode/extensions/extensions.json"
    log_success "VS Code Noctalia theme manifest written"
}

# Brave's frame colour, via the Chromium enterprise policy system.
#
# Chromium-family browsers keep their theme as an opaque blob in a Preferences
# file they rewrite on exit, so there is nothing stable to edit. Managed
# policies are the supported path and the one Omarchy uses. The policy lives
# under /etc, which is why this needs root and why it is a setup step rather
# than something the palette hook can do unattended.
_install_hypr_browser_theme() {
    local base
    base="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

    # Root-owned on purpose. If this lived in the repo where the user can edit
    # it, the NOPASSWD rule below would amount to passwordless root.
    sudo install -o root -g root -m 755 \
        "$base/bin/noctalia-brave-theme" /usr/local/bin/noctalia-brave-theme

    # Validate before installing: a malformed file in /etc/sudoers.d breaks
    # sudo entirely, which is a bad way to discover a typo.
    if sudo visudo -cf "$base/config/sudoers/noctalia-brave-theme" >/dev/null; then
        sudo install -o root -g root -m 0440 \
            "$base/config/sudoers/noctalia-brave-theme" \
            /etc/sudoers.d/noctalia-brave-theme
    else
        log_error "sudoers rule failed validation; not installing it"
    fi

    sudo /usr/local/bin/noctalia-brave-theme || log_warn "Could not set the browser frame colour"
}

_install_hypr_qt_theme() {
    local qt_dir="$HOME/.config/qt6ct"
    mkdir -p "$qt_dir/colors"
    cat >"$qt_dir/qt6ct.conf" <<EOF
[Appearance]
custom_palette=true
color_scheme_path=$qt_dir/colors/noctalia.conf
icon_theme=Papirus-Dark
standard_dialogs=default
style=Fusion
EOF
    log_success "qt6ct pointed at the Noctalia palette"
}

# Mounting internal disks from the file manager.
#
# Deliberately copied, not symlinked: /etc/polkit-1/rules.d is trusted by a
# root daemon, and a symlink into a user-writable repo would turn any write
# there into privilege escalation. The cost is that editing the rule means
# re-running this script.
_install_hypr_disk_mounting() {
    local src_dir
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config"
    sudo install -Dm644 "$src_dir/polkit/50-udisks-internal-mount.rules" \
        /etc/polkit-1/rules.d/50-udisks-internal-mount.rules
    log_success "Internal disks mountable without an admin prompt"
}

_install_hypr_keyring() {
    log_info "Installing gnome-keyring (secret service + SSH agent)..."
    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/hyprland-keyring.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    # No PAM edit is required and none should be made. Arch's sddm package
    # already ships the pam_gnome_keyring lines in /etc/pam.d/sddm, prefixed
    # with '-' so PAM skips them while the module is absent. Installing
    # gnome-keyring puts pam_gnome_keyring.so on disk, which activates them,
    # and the login keyring is then created and unlocked at the next sign-in.
    log_success "Keyring PAM integration ships with sddm — no edit needed"
}

# Login screen: the astronaut theme with a Rosé Pine variant matching the
# desktop palette.
#
# Three system files have to be touched, and two of them belong to the theme
# package, so a package upgrade reverts them and re-running this restores them:
#   Themes/rose-pine.conf   the variant itself
#   Backgrounds/login.jpg   the greeter runs as the sddm user and cannot read
#                           $HOME, so the image has to live somewhere it can
#   metadata.desktop        the theme selects its variant through ConfigFile=,
#                           there is no per-user override
#
# Preview without logging out:
#   sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/sddm-astronaut-theme
_install_hypr_login_theme() {
    local theme_dir="/usr/share/sddm/themes/sddm-astronaut-theme"
    local src_dir
    src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config/sddm"

    if [ ! -d "$theme_dir" ]; then
        log_warn "sddm-astronaut-theme not installed; skipping login theme"
        return 0
    fi

    sudo install -Dm644 "$src_dir/rose-pine.conf" "$theme_dir/Themes/rose-pine.conf"
    sudo sed -i 's|^ConfigFile=.*|ConfigFile=Themes/rose-pine.conf|' "$theme_dir/metadata.desktop"

    # Chosen for the login screen specifically, not picked off the list by name:
    # a real photograph rather than an illustration, dark, and open through the
    # middle where the form sits. 2560x1440 crops to the display's 21:9 with no
    # upscaling.
    local wallpaper="$HOME/Pictures/Wallpapers/Dark/16215.jpg"
    if [ -f "$wallpaper" ]; then
        sudo install -Dm644 "$wallpaper" "$theme_dir/Backgrounds/login.jpg"
    else
        log_warn "Login background not found; the theme keeps its shipped image."
    fi

    sudo install -Dm644 "$src_dir/theme.conf" /etc/sddm.conf.d/theme.conf
    log_success "Login screen themed (Rosé Pine)"
}

_install_hypr_login_manager() {
    if systemctl is-enabled --quiet sddm.service 2>/dev/null; then
        log_success "sddm.service already enabled"
    else
        sudo systemctl enable sddm.service
        log_success "sddm.service enabled"
    fi
    configure_sddm_numlock

    # Creates ~/Downloads, ~/Pictures and friends. Safe to re-run: it only adds
    # what is missing. The xdg-user-dirs package also wires its own unit into
    # graphical-session-pre.target, so this mainly covers the first run.
    xdg-user-dirs-update
    log_success "XDG user directories present"
}

# User units, all idempotent. gnome-keyring-daemon.socket enables itself when
# the package is installed; gcr-ssh-agent.socket does not, cliphist is ours,
# and the polkit agent only becomes enableable via the drop-in linked above.
_install_hypr_user_services() {
    log_info "Enabling user services..."
    systemctl --user daemon-reload
    systemctl --user enable --now gnome-keyring-daemon.socket
    systemctl --user enable --now gcr-ssh-agent.socket
    systemctl --user enable --now cliphist.service
    systemctl --user enable --now plasma-polkit-agent.service
    log_success "Keyring, SSH agent, clipboard history and polkit agent enabled"
}
