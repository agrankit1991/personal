#!/bin/bash
# "Profile leftovers" component: removes the packages archinstall's Hyprland
# profile installs that this desktop replaces or never uses (the list, with
# reasons, is arch/packages/hyprland-profile-leftovers.txt).
#
# Three safeguards, each from a mistake that nearly happened by hand:
#   - It only runs from inside the new desktop. Until Noctalia is up, the
#     leftovers are still the machine's notification daemon, launcher and
#     password prompt.
#   - Wanted packages that were installed only as dependencies of a leftover
#     are marked explicitly installed first, or `pacman -Rns` takes them too
#     (it would have removed openssh, wl-clipboard and ripgrep).
#   - Nothing is removed until the complete list has been shown and confirmed.
#
# Depends on: shared/lib/{log,packages,prompt}.sh, arch/lib/pacman.sh, and
# noctalia_is_running from setup.sh.

remove_profile_leftovers_component() {
    log_section "Installer Leftovers"

    if ! noctalia_is_running; then
        log_warn "Skipped: Noctalia is not running, and until it is these packages still"
        log_warn "provide notifications, the launcher and the password prompt."
        log_warn "Run this installer again from inside the new Hyprland session."
        return 0
    fi

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

    read_package_list "$repo_root/arch/packages/hyprland-kept-dependencies.txt"
    mark_explicit "${PACKAGE_LIST[@]}"

    read_package_list "$repo_root/arch/packages/hyprland-profile-leftovers.txt"
    local pkg leftovers=()
    for pkg in "${PACKAGE_LIST[@]}"; do
        # Removing the terminal emulator this script is running in would pull
        # the program out from under it.
        if [ "$pkg" = "kitty" ] && [ -n "${KITTY_WINDOW_ID:-}" ]; then
            log_warn "kitty is kept for now: this installer is running inside it. Re-run from Ghostty."
            continue
        fi
        leftovers+=("$pkg")
    done

    # The old login manager goes only once the machine has demonstrably
    # booted through the new one; until then it is the fallback.
    if systemctl is-enabled --quiet greetd.service 2>/dev/null \
        && systemctl is-active --quiet greetd.service; then
        leftovers+=(sddm)
    elif pacman -Qq sddm >/dev/null 2>&1; then
        log_info "sddm is kept until this machine has booted through greetd once"
    fi

    # Stopped first: removing a package does not stop its running service.
    if pacman -Qq cups >/dev/null 2>&1; then
        sudo systemctl disable --now cups.service cups.socket cups.path >/dev/null 2>&1 || true
    fi

    remove_pkg_reviewed "${leftovers[@]}"

    # A removed program keeps running until its process ends, and while dunst
    # holds the notification service name Noctalia's notifications stay off.
    local stale
    for stale in dunst nm-applet hyprlauncher; do
        if ! command -v "$stale" >/dev/null 2>&1; then
            pkill -x "$stale" 2>/dev/null || true
        fi
    done
}
