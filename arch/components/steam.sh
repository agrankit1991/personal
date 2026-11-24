#!/bin/bash
# "Steam" component: the multilib repository, Steam with the NVIDIA driver's
# 32-bit libraries, and a permanent mount for the disk that holds the Steam
# library.
#
# Limited to NVIDIA on purpose: Steam needs a 32-bit Vulkan driver matching
# the installed GPU driver, and the only pairing this repo has been run with
# is nvidia-utils + lib32-nvidia-utils.
#
# The library disk is identified at run time (by the label "games", or by a
# UUID the user types), because a disk's UUID belongs to one machine.
#
# Depends on: shared/lib/{log,backup,packages,prompt}.sh, arch/lib/pacman.sh.

install_steam_component() {
    log_section "Steam"

    if ! pacman -Qq nvidia-utils >/dev/null 2>&1; then
        log_warn "Skipped: nvidia-utils is not installed, and this component only knows"
        log_warn "the NVIDIA pairing (steam + lib32-nvidia-utils). Install Steam by hand"
        log_warn "with the 32-bit Vulkan driver for this GPU."
        return 0
    fi

    _enable_multilib || return 0

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/steam.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    _mount_games_disk

    log_success "Steam ready"
    log_info "In Steam, add the library folder under Settings > Storage if it is not listed"
}

# Uncomments the [multilib] section of /etc/pacman.conf. Returns 1 if the
# repository is still not enabled afterwards.
_enable_multilib() {
    if pacman-conf --repo-list | grep -qx multilib; then
        log_success "multilib repository already enabled"
        return 0
    fi

    backup_root_file /etc/pacman.conf
    # The range covers exactly the two lines of [multilib]; [multilib-testing]
    # above it stays commented.
    sudo sed -i '/^#\[multilib\]$/,/^#Include = \/etc\/pacman.d\/mirrorlist$/ s/^#//' /etc/pacman.conf

    if ! pacman-conf --repo-list | grep -qx multilib; then
        log_warn "Could not enable multilib in /etc/pacman.conf; Steam skipped"
        return 1
    fi
    # A new repository needs its database, and on Arch a sync without an
    # upgrade is a partial upgrade, so this is -Syu rather than -Sy.
    sync_pacman
    log_success "multilib repository enabled"
}

# Adds an /etc/fstab entry mounting the Steam library disk at ~/games.
_mount_games_disk() {
    local mount_point="$HOME/games"
    if findmnt --fstab --noheadings --mountpoint "$mount_point" >/dev/null 2>&1; then
        log_success "$mount_point already has an /etc/fstab entry"
        return 0
    fi

    local uuid
    uuid="$(lsblk -no UUID /dev/disk/by-label/games 2>/dev/null || true)"
    if [ -z "$uuid" ] || ! confirm "Mount the disk labelled 'games' at $mount_point on every boot?"; then
        lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,MOUNTPOINTS
        ask_value "UUID of the disk holding the Steam library, from the list above (empty to skip):"
        uuid="$ASKED_VALUE"
    fi

    if [ -z "$uuid" ]; then
        log_warn "No disk chosen: $mount_point is not set up"
        return 0
    fi
    if [ ! -e "/dev/disk/by-uuid/$uuid" ]; then
        log_warn "No disk with UUID $uuid; $mount_point is not set up"
        return 0
    fi

    local fstype fsck_pass=0
    fstype="$(lsblk -no FSTYPE "/dev/disk/by-uuid/$uuid")"
    if [[ "$fstype" == ext* ]]; then
        fsck_pass=2
    fi

    mkdir -p "$mount_point"
    backup_root_file /etc/fstab
    # A separate copy for this one edit: .before-setup holds the pristine
    # file, which is the wrong thing to roll back to if fstab was edited by
    # hand in between.
    sudo cp -p /etc/fstab /etc/fstab.rollback
    # nofail and the short device timeout: without them a missing or dead
    # disk drops the boot into an emergency shell.
    printf '\n# Steam library disk. nofail: boot continues if the disk is absent.\nUUID=%s\t%s\t%s\trw,noatime,nofail,x-systemd.device-timeout=10s\t0 %s\n' \
        "$uuid" "$mount_point" "$fstype" "$fsck_pass" | sudo tee -a /etc/fstab >/dev/null

    if sudo findmnt --verify >/dev/null 2>&1; then
        sudo rm -f /etc/fstab.rollback
    else
        sudo mv -f /etc/fstab.rollback /etc/fstab
        log_warn "The new /etc/fstab entry failed 'findmnt --verify' and was taken out again"
        return 0
    fi

    sudo systemctl daemon-reload
    if sudo mount "$mount_point"; then
        log_success "Mounted the Steam library disk at $mount_point"
    else
        log_warn "The entry is in /etc/fstab but mounting failed now; check 'journalctl -b' after a reboot"
    fi
}
