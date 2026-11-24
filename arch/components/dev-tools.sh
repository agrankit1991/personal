#!/bin/bash
# "Dev tools" component: rootless Docker, the GitHub CLI, and mise-managed
# language toolchains (arch/packages/mise-tools.txt).
#
# Docker runs rootless: the daemon is a systemd user service owned by the
# logged-in user. The system-wide docker.service is deliberately NOT enabled
# and the user is NOT added to the `docker` group, because membership of that
# group is equivalent to root. Shells find the daemon through DOCKER_HOST,
# exported in shared/config/zsh/exports.zsh.
#
# Depends on: shared/lib/{log,packages}.sh, arch/lib/pacman.sh,
# shared/install-mise.sh.

install_dev_tools_component() {
    log_section "Development Tools"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/dev-tools.txt"
    install_pkg "${PACKAGE_LIST[@]}"
    read_package_list "$repo_root/arch/packages/dev-tools-aur.txt"
    install_aur "${PACKAGE_LIST[@]}"

    install_mise
    install_mise_tools "$repo_root/arch/packages/mise-tools.txt"

    _configure_rootless_docker

    log_success "Development tools ready"
    log_info "Sign in to GitHub once with: gh auth login"
}

_configure_rootless_docker() {
    if id -nG "$USER" | grep -qw docker; then
        log_warn "User '$USER' is in the 'docker' group, which is root-equivalent and not"
        log_warn "needed for rootless Docker. Remove with: sudo gpasswd -d $USER docker"
    fi
    if ! grep -q "^$USER:" /etc/subuid 2>/dev/null; then
        log_warn "No /etc/subuid entry for '$USER': rootless Docker needs one."
        log_warn "Add it with: sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $USER"
    fi

    # Lets an unprivileged process bind ports from 80 up, which the project
    # stacks need (80/443). It applies to every user on the machine, not only
    # to Docker: acceptable on a single-user desktop behind a deny-incoming
    # firewall.
    local sysctl_file=/etc/sysctl.d/50-unprivileged-ports.conf
    if [ -f "$sysctl_file" ]; then
        log_success "Unprivileged ports from 80 already allowed"
    else
        printf 'net.ipv4.ip_unprivileged_port_start=80\n' | sudo tee "$sysctl_file" >/dev/null
        sudo sysctl --system >/dev/null
        log_success "Unprivileged processes may now bind ports from 80 up"
    fi

    _create_docker_data_subvolume

    systemctl --user enable --now docker.socket >/dev/null 2>&1
    log_success "Rootless Docker socket enabled (data in ~/.local/share/docker)"
}

# Gives Docker's data its own btrfs subvolume. Snapshots stop at subvolume
# boundaries, so the hourly snapper snapshots of /home then leave out image
# layers and database files. Only possible before Docker has written
# anything: the directory must not exist yet.
_create_docker_data_subvolume() {
    local data_dir="$HOME/.local/share/docker"
    if [ "$(stat -f -c %T "$HOME")" != "btrfs" ]; then
        return 0
    fi
    if [ ! -e "$data_dir" ]; then
        mkdir -p "$(dirname "$data_dir")"
        btrfs subvolume create "$data_dir" >/dev/null
        chmod 710 "$data_dir"
        log_success "Created a btrfs subvolume for Docker's data"
    elif [ "$(stat -c %i "$data_dir")" != "256" ]; then
        # Inode 256 is what the root of a btrfs subvolume always has.
        log_warn "$data_dir is a plain directory, so /home snapshots include Docker's data."
        log_warn "To change that: empty Docker, move the directory away, and re-run this installer."
    else
        log_success "Docker's data already has its own btrfs subvolume"
    fi
}
