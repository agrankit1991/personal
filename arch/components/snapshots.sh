#!/bin/bash
# "Snapshots" component: a btrfs snapshot before and after every pacman
# transaction, via snap-pac's hooks.
#
# Two entry points, because the installer upgrades the system before it
# installs anything: snapshot_before_upgrade covers that upgrade on a machine
# that does not have the hooks yet, install_snapshots_component adds them.
#
# It adds hooks to an existing snapper setup; it does not create one. The
# snapper configs and timers are what archinstall sets up when snapshots are
# chosen there.
#
# What the snapshots are good for: undoing file changes with
# `snapper undochange <pre>..<post>`. They are not bootable entries, and
# /boot is outside every snapshot.
#
# Depends on: shared/lib/{log,packages}.sh, arch/lib/pacman.sh.

# Takes one snapshot of / by hand, unless snap-pac is already installed (its
# hooks then snapshot the upgrade themselves) or there is no snapper config.
# The snapshot is handed to snapper's "number" clean-up, so it is pruned with
# the others instead of living forever.
snapshot_before_upgrade() {
    if pacman -Qq snap-pac >/dev/null 2>&1 || [ ! -e /etc/snapper/configs/root ]; then
        return 0
    fi
    sudo snapper -c root create --cleanup-algorithm number \
        --description "before personal setup: system upgrade"
    log_success "Snapshot of / taken before the system upgrade"
}

install_snapshots_component() {
    log_section "Snapshots"

    if [ ! -e /etc/snapper/configs/root ]; then
        log_warn "No snapper config for / (expected /etc/snapper/configs/root)."
        log_warn "snap-pac only adds hooks to an existing snapper setup, so this is skipped."
        return 0
    fi

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/snapshots.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    log_success "Every pacman and paru transaction is now snapshotted (sudo snapper -c root list)"
}
