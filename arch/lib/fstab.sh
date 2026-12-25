#!/bin/bash
# Permanent mounts for data disks: guarded edits of /etc/fstab.
#
# A bad line in /etc/fstab can stop the next boot, so components go through
# these helpers instead of writing to the file themselves.
#
# Source this file; do not execute it directly. Depends on
# shared/lib/{log,backup}.sh.

# has_fstab_entry MOUNT_POINT
# True when /etc/fstab already mounts something there. Callers check it first,
# which is what makes a mount step safe to re-run.
has_fstab_entry() {
    findmnt --fstab --noheadings --mountpoint "$1" >/dev/null 2>&1
}

# mount_disk_at_boot UUID MOUNT_POINT DESCRIPTION
# Mounts a data disk now and on every boot. DESCRIPTION names the disk in the
# log and in the comment above its /etc/fstab line.
#
# The caller has made sure that the disk exists and that MOUNT_POINT has no
# entry yet. A disk that is already mounted there stays mounted. Problems are
# reported as warnings and return 0, because a missing data disk is no reason
# to abort an installer. Needs sudo.
mount_disk_at_boot() {
    local uuid="$1" mount_point="$2" description="$3"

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
    printf '\n# %s. nofail: boot continues if the disk is absent.\nUUID=%s\t%s\t%s\trw,noatime,nofail,x-systemd.device-timeout=10s\t0 %s\n' \
        "$description" "$uuid" "$mount_point" "$fstype" "$fsck_pass" | sudo tee -a /etc/fstab >/dev/null

    if sudo findmnt --verify >/dev/null 2>&1; then
        sudo rm -f /etc/fstab.rollback
    else
        sudo mv -f /etc/fstab.rollback /etc/fstab
        log_warn "The new /etc/fstab entry failed 'findmnt --verify' and was taken out again"
        return 0
    fi

    sudo systemctl daemon-reload
    if mountpoint -q "$mount_point"; then
        log_success "$description stays mounted at $mount_point, from now on at every boot"
    elif sudo mount "$mount_point"; then
        log_success "$description mounted at $mount_point"
    else
        log_warn "The entry is in /etc/fstab but mounting failed now; check 'journalctl -b' after a reboot"
    fi
}
