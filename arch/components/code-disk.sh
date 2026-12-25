#!/bin/bash
# "Code disk" component: a permanent mount at ~/code for a disk that holds the
# projects and nothing else, so that reinstalling the system leaves them alone.
#
# The disk is recognised by its label, "code". A machine without such a disk
# skips the component.
#
# This repo normally lives on that disk, as ~/code/personal. On a fresh system
# the disk therefore has to be mounted once by hand before the installer can
# be started, and this component then makes the mount permanent:
#
#   mkdir -p ~/code
#   sudo mount /dev/disk/by-label/code ~/code
#   ~/code/personal/arch/<desktop>/install.sh
#
# Start the installer from ~/code and not from a temporary mount elsewhere:
# the config links it creates hold the repo's absolute path.
#
# Depends on: shared/lib/{log,backup}.sh, arch/lib/fstab.sh.

mount_code_disk_component() {
    log_section "Code disk"

    local mount_point="$HOME/code"
    if has_fstab_entry "$mount_point"; then
        log_success "$mount_point already has an /etc/fstab entry"
        return 0
    fi

    local uuid
    uuid="$(lsblk -no UUID /dev/disk/by-label/code 2>/dev/null || true)"
    if [ -z "$uuid" ]; then
        log_info "No disk labelled 'code' on this machine: nothing to do"
        return 0
    fi

    if mountpoint -q "$mount_point"; then
        if [ "$(findmnt -no UUID --mountpoint "$mount_point")" != "$uuid" ]; then
            log_warn "Another disk is mounted at $mount_point; the one labelled 'code' is not set up"
            return 0
        fi
    elif [ -n "$(ls -A "$mount_point" 2>/dev/null)" ]; then
        log_warn "$mount_point already holds files, and mounting the disk there would hide them."
        log_warn "Move them away and run this installer again; the disk is not set up."
        return 0
    fi

    mount_disk_at_boot "$uuid" "$mount_point" "Code disk"
}
