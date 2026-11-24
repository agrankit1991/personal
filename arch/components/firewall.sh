#!/bin/bash
# "Firewall" component: ufw with default-deny inbound, plus one exception so
# LocalSend can receive files from the local network.
#
# LocalSend uses port 53317 for both discovery (UDP) and transfers (TCP). The
# exception is limited to one network range, which is asked for at run time:
# it is the home network's address range, and that does not belong in a
# public repository.
#
# Depends on: shared/lib/{log,packages,prompt}.sh, arch/lib/pacman.sh.

_LOCALSEND_PORT=53317

install_firewall_component() {
    log_section "Firewall"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/firewall.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    sudo ufw default deny incoming >/dev/null
    sudo ufw default allow outgoing >/dev/null
    _allow_localsend_from_local_network
    sudo ufw --force enable >/dev/null
    # `ufw enable` loads the rules now; the unit is what loads them at boot.
    sudo systemctl enable --now ufw.service >/dev/null 2>&1

    log_success "ufw enabled (default deny incoming / allow outgoing)"
}

# Prints the address range of the network the default route goes through,
# e.g. 192.168.1.0/24, or nothing when there is no default route.
_detect_local_network() {
    local device
    device="$(ip -4 route show default 2>/dev/null \
        | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')"
    if [ -n "$device" ]; then
        ip -4 route show dev "$device" scope link 2>/dev/null | awk '$1 ~ /\// { print $1; exit }'
    fi
}

_allow_localsend_from_local_network() {
    if sudo ufw status 2>/dev/null | grep -q "$_LOCALSEND_PORT"; then
        log_success "LocalSend is already allowed through the firewall"
        return 0
    fi

    local network detected
    detected="$(_detect_local_network)"
    if [ -n "$detected" ] && confirm "Allow LocalSend (port $_LOCALSEND_PORT) from $detected, the network this machine is on?"; then
        network="$detected"
    else
        ask_value "Network range to allow LocalSend from, like 192.168.1.0/24 (empty to skip):"
        network="$ASKED_VALUE"
    fi

    if [ -z "$network" ]; then
        log_warn "No range given: LocalSend can send files but will not receive any"
        return 0
    fi
    if ! [[ "$network" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}/[0-9]{1,2}$ ]]; then
        log_warn "'$network' is not an IPv4 range such as 192.168.1.0/24; LocalSend rule skipped"
        return 0
    fi

    sudo ufw allow from "$network" to any port "$_LOCALSEND_PORT" proto tcp \
        comment "LocalSend transfers, local network only" >/dev/null
    sudo ufw allow from "$network" to any port "$_LOCALSEND_PORT" proto udp \
        comment "LocalSend discovery, local network only" >/dev/null
    log_success "LocalSend allowed from $network"
    log_info "If the router's range ever changes, these two rules must be replaced (sudo ufw status numbered)"
}
