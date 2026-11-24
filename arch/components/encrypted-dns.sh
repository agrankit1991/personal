#!/bin/bash
# "Encrypted DNS" component: every DNS lookup on the system goes to Quad9
# over TLS through systemd-resolved, instead of to the router in plain text.
#
# The setting is strict (DNSOverTLS=yes): if Quad9 cannot be reached, lookups
# fail rather than fall back to plain text. Because a broken resolver would
# also stop the installer from downloading anything, this component should
# run last, and it undoes itself if a test lookup fails.
#
# Browsers have their own "secure DNS" setting, which is independent of this.
#
# Depends on: shared/lib/{log,backup}.sh.

_RESOLVED_DROPIN=/etc/systemd/resolved.conf.d/dns-over-tls.conf
_RESOLVED_STUB=/run/systemd/resolve/stub-resolv.conf

install_encrypted_dns_component() {
    log_section "Encrypted DNS"

    if [ -f "$_RESOLVED_DROPIN" ] \
        && systemctl is-active --quiet systemd-resolved.service \
        && [ "$(readlink /etc/resolv.conf || true)" = "$_RESOLVED_STUB" ]; then
        log_success "systemd-resolved already resolves over TLS"
        return 0
    fi

    sudo mkdir -p "$(dirname "$_RESOLVED_DROPIN")"
    sudo tee "$_RESOLVED_DROPIN" >/dev/null <<'CONF'
# System-wide encrypted DNS through Quad9 (no logging of client addresses,
# blocks known malware domains). Written by arch/components/encrypted-dns.sh.
[Resolve]
# The name after # is what the server's TLS certificate is checked against.
# All four addresses are Quad9's own, so lookups stay with one provider.
DNS=9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 2620:fe::9#dns.quad9.net
# Encrypted or nothing: never fall back to plain-text DNS.
DNSOverTLS=yes
# Send every lookup to the servers above rather than to the resolver the
# network hands out over DHCP.
Domains=~.
# No local name broadcasts, so the resolver opens no extra listening ports.
LLMNR=no
MulticastDNS=no
CONF

    sudo systemctl enable systemd-resolved.service >/dev/null 2>&1
    sudo systemctl restart systemd-resolved.service

    # Programs find the resolver through /etc/resolv.conf, which until now
    # was a plain file written by NetworkManager.
    backup_root_file /etc/resolv.conf
    sudo ln -sfn "$_RESOLVED_STUB" /etc/resolv.conf
    _reload_network_manager_dns

    if _dns_answers; then
        log_success "DNS now goes to Quad9 over TLS (check: resolvectl status)"
    else
        log_warn "No answer over TLS after 15 s; putting plain DNS back"
        _restore_plain_dns
    fi
}

# NetworkManager only notices the switch to systemd-resolved on a reload;
# a reload, unlike a restart, does not drop the connection.
_reload_network_manager_dns() {
    if systemctl is-active --quiet NetworkManager.service; then
        sudo nmcli general reload
    fi
}

# True once a real lookup succeeds. Retries because the first TLS handshake
# to the resolver takes a moment after a restart.
_dns_answers() {
    local attempt
    for attempt in 1 2 3 4 5; do
        if resolvectl query archlinux.org >/dev/null 2>&1; then
            return 0
        fi
        sleep 3
    done
    return 1
}

_restore_plain_dns() {
    sudo rm -f "$_RESOLVED_DROPIN"
    sudo systemctl disable --now systemd-resolved.service >/dev/null 2>&1
    if sudo test -e /etc/resolv.conf.before-setup; then
        sudo rm -f /etc/resolv.conf
        sudo cp -p /etc/resolv.conf.before-setup /etc/resolv.conf
    fi
    _reload_network_manager_dns
    log_warn "Encrypted DNS was not enabled; the system resolves as it did before"
}
