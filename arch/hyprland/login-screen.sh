#!/bin/bash
# "Login screen" component: greetd running Noctalia's greeter, in place of
# the SDDM that archinstall's Hyprland profile sets up.
#
# What can go wrong here ends with no graphical login, so the order matters
# and every step checks before it edits:
#   1. install and configure the greeter while the old login manager stays
#      enabled and untouched;
#   2. switch only once the greeter binary, greetd's config and the greeter's
#      settings are all confirmed in place;
#   3. switch for the NEXT boot only (no --now, which would end the running
#      session), and leave the old login manager installed as a fallback.
# SDDM itself is removed later by profile-leftovers.sh, and only after the
# machine has actually booted through greetd.
#
# If the login screen ever fails to appear: Ctrl+Alt+F3 for a text console,
# log in, then either start the desktop by hand with
#     uwsm start hyprland-uwsm.desktop
# or go back with
#     sudo systemctl disable greetd && sudo systemctl enable sddm
# (after `sudo pacman -S sddm` if it has been removed).
#
# Known on NVIDIA: the greeter's compositor logs one "Flip event timeout"
# when it takes the display over from a running Hyprland (logout), with a
# pause of about three seconds. Cold boots are clean.
#
# Never run noctalia-greeter-session or noctalia-greeter-compositor with
# --help: neither treats it as help, both start the compositor for real.
#
# Depends on: shared/lib/{log,backup,packages}.sh, arch/lib/pacman.sh, and
# noctalia_is_running from setup.sh.

_GREETER_STATE_DIR=/var/lib/noctalia-greeter

install_login_screen_component() {
    log_section "Login Screen"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/hyprland-login-screen.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    _write_greetd_config
    _install_greeter_settings
    _add_keyring_to_greetd_pam
    _switch_login_manager_to_greetd
    _sync_greeter_look
}

# Points greetd at the greeter, on the first virtual console.
_write_greetd_config() {
    local config=/etc/greetd/config.toml wanted
    wanted='[terminal]
vt = 1

[default_session]
command = "/usr/bin/noctalia-greeter-session"
user = "greeter"'

    if [ "$(cat "$config" 2>/dev/null)" = "$wanted" ]; then
        log_success "greetd already runs the Noctalia greeter"
        return 0
    fi
    backup_root_file "$config"
    printf '%s\n' "$wanted" | sudo tee "$config" >/dev/null
    log_success "greetd configured to run the Noctalia greeter"
}

# Installs the tracked greeter settings, plus a [user] table so the screen
# opens at the password step for whoever runs this installer.
_install_greeter_settings() {
    local src settings="$_GREETER_STATE_DIR/greeter.toml" wanted
    src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config/noctalia-greeter/greeter.toml"
    wanted="$(cat "$src")

[user]
default = \"$USER\""

    if ! sudo test -d "$_GREETER_STATE_DIR"; then
        # Creates the state directory with the ownership the greeter expects.
        sudo noctalia-greeter-apply-appearance --setup-system >/dev/null
    fi
    if [ "$(sudo cat "$settings" 2>/dev/null)" = "$wanted" ]; then
        log_success "Greeter settings already up to date"
        return 0
    fi
    backup_root_file "$settings"
    printf '%s\n' "$wanted" | sudo tee "$settings" >/dev/null
    log_success "Greeter settings installed"
}

# Lets the login password unlock the keyring, as SDDM's PAM file does out of
# the box. The leading "-" makes PAM skip the line quietly if the module is
# ever missing, so a removed keyring cannot break logins.
_add_keyring_to_greetd_pam() {
    local pam_file=/etc/pam.d/greetd
    if grep -q 'pam_gnome_keyring\.so' "$pam_file" 2>/dev/null; then
        log_success "Keyring unlock already in $pam_file"
        return 0
    fi
    backup_root_file "$pam_file"
    printf '%s\n' \
        '-auth       optional     pam_gnome_keyring.so' \
        '-password   optional     pam_gnome_keyring.so    use_authtok' \
        '-session    optional     pam_gnome_keyring.so    auto_start' \
        | sudo tee -a "$pam_file" >/dev/null
    log_success "The login password now unlocks the keyring"
}

_switch_login_manager_to_greetd() {
    if systemctl is-enabled --quiet greetd.service 2>/dev/null; then
        log_success "greetd is already the login manager"
        return 0
    fi

    if [ ! -x /usr/bin/noctalia-greeter-session ] \
        || ! grep -q 'noctalia-greeter-session' /etc/greetd/config.toml 2>/dev/null \
        || ! sudo test -s "$_GREETER_STATE_DIR/greeter.toml"; then
        log_warn "The greeter is not completely in place, so the login manager was NOT switched."
        return 0
    fi

    # display-manager.service is an alias owned by whichever login manager is
    # enabled; greetd cannot take it while another one holds it.
    local current
    current="$(basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)" 2>/dev/null || true)"
    if [ -n "$current" ] && [ "$current" != "greetd.service" ]; then
        sudo systemctl disable "$current" >/dev/null 2>&1
        log_info "Disabled $current for the next boot; it stays installed as the fallback"
    fi
    sudo systemctl enable greetd.service >/dev/null 2>&1

    log_success "greetd takes over at the next boot; this session keeps running"
    log_warn "If no login screen appears after the reboot: Ctrl+Alt+F3, log in, and run"
    log_warn "  sudo systemctl disable greetd && sudo systemctl enable ${current:-sddm.service} && reboot"
}

# Copies the shell's wallpaper, palette and monitor layout to the greeter.
# Needs the running shell, which asks for admin rights through its own
# polkit prompt, and happens once: afterwards Noctalia keeps it in step.
_sync_greeter_look() {
    if sudo test -e "$_GREETER_STATE_DIR/sync.toml"; then
        log_success "Greeter already carries the shell's wallpaper and colours"
        return 0
    fi
    if ! noctalia_is_running; then
        log_warn "Noctalia is not running: the login screen keeps its default look until"
        log_warn "this installer is run again from inside the Hyprland session."
        return 0
    fi
    # The shell only registers this command if it found the greeter when it
    # started, so right after the greeter's install it is not there yet.
    if noctalia msg greeter-sync >/dev/null 2>&1; then
        log_success "Greeter now uses the shell's wallpaper and colours"
    else
        log_warn "Noctalia does not offer greeter-sync yet. Log out and in once (the shell"
        log_warn "finds the greeter at start-up), then run: noctalia msg greeter-sync"
    fi
}
