#!/bin/bash
# Hyprland + Noctalia desktop install - single TUI entrypoint.
#
# Usage:
#   ./arch/hyprland/install.sh
#
# Starting point: Arch installed with archinstall's Hyprland profile (btrfs
# with snapper, NetworkManager, PipeWire, the GPU driver), this repo in place
# (cloned, or on a code disk mounted at ~/code, see
# arch/components/code-disk.sh), and a terminal in any session. What it
# leaves: the desktop described in NOCTALIA_SETUP.md beside this file.
#
# Run it twice on a fresh machine:
#   1. from the profile's default session. Installs everything, links the
#      config, switches the login manager for the next boot. Then reboot.
#   2. from inside the new desktop, after answering Noctalia's first-start
#      wizard. Finishes what needs the running shell: theme templates, the
#      weather location, the login screen's look, and removing the profile's
#      leftover packages.
# Every step checks before it acts, so further runs change nothing.
#
# The menu has everything pre-selected; untick parts for a machine that
# should differ (no Steam, no login-manager switch, ...).
#
# It asks for three things it cannot know and that do not belong in a public
# repo: the local network range (firewall), the Steam library disk, and the
# weather coordinates. Each can be skipped.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

source "$REPO_ROOT/shared/lib/log.sh"
source "$REPO_ROOT/shared/lib/sudo.sh"
source "$REPO_ROOT/shared/lib/backup.sh"
source "$REPO_ROOT/shared/lib/prompt.sh"
source "$REPO_ROOT/shared/lib/packages.sh"
source "$REPO_ROOT/arch/lib/pacman.sh"
source "$REPO_ROOT/arch/lib/fstab.sh"
source "$REPO_ROOT/shared/install-dotfiles.sh"
source "$REPO_ROOT/shared/install-oh-my-zsh.sh"
source "$REPO_ROOT/shared/install-mise.sh"
source "$REPO_ROOT/shared/install-starship.sh"
source "$REPO_ROOT/shared/install-lazyvim.sh"
source "$REPO_ROOT/shared/install-git.sh"
source "$REPO_ROOT/arch/components/code-disk.sh"
source "$REPO_ROOT/arch/components/snapshots.sh"
source "$REPO_ROOT/arch/components/terminal.sh"
source "$REPO_ROOT/arch/components/dev-tools.sh"
source "$REPO_ROOT/arch/components/apps.sh"
source "$REPO_ROOT/arch/components/steam.sh"
source "$REPO_ROOT/arch/components/power-profiles.sh"
source "$REPO_ROOT/arch/components/firewall.sh"
source "$REPO_ROOT/arch/components/encrypted-dns.sh"
source "$SCRIPT_DIR/setup.sh"
source "$SCRIPT_DIR/login-screen.sh"
source "$SCRIPT_DIR/profile-leftovers.sh"

require_not_root
log_section "Hyprland Desktop Install"

cache_sudo

# gum draws the checkbox menu below; without it the menu degrades to one
# yes/no question per line. Not fatal: before the system upgrade further
# down, a mirror may no longer carry the version the local database names.
if ! command -v gum >/dev/null 2>&1; then
    install_pkg gum || log_warn "Could not install gum; using yes/no prompts instead"
fi

checkbox_menu "Select components to install" \
    "code-disk|Code disk at ~/code (skipped if no disk is labelled 'code')|on" \
    "snapshots|Snapshots around every package change (snap-pac)|on" \
    "terminal|Terminal environment (zsh, starship, CLI tools, neovim)|on" \
    "git|Git and SSH configuration (asks for a key passphrase if there is no key)|on" \
    "dev-tools|Dev tools (rootless Docker, GitHub CLI, Java via mise)|on" \
    "apps|Apps (Zed, Obsidian, Brave, Ulaa, Ladybird, LocalSend, Claude Code)|on" \
    "steam|Steam and the games disk (NVIDIA only)|on" \
    "power-profiles|Power profiles (power-profiles-daemon)|on" \
    "hyprland|Hyprland desktop (Noctalia shell, Thunar, viewers, theme)|on" \
    "login-screen|Login screen (greetd + Noctalia greeter, replaces SDDM)|on" \
    "firewall|Firewall (ufw, LocalSend allowed from the local network)|on" \
    "leftovers|Cleanup of the Arch installer's leftover packages (list shown first)|on" \
    "encrypted-dns|Encrypted DNS (Quad9 over TLS, system-wide)|on"

if [ "${#MENU_RESULT[@]}" -eq 0 ]; then
    log_warn "Nothing selected - exiting."
    exit 0
fi

# Order is deliberate:
#   - the code disk first: this repo lives on it, and every config link made
#     below points into it;
#   - a snapshot, then the system upgrade, then everything else: the upgrade
#     is the largest change of the run, and nothing may be installed from a
#     package database older than the system (a partial upgrade);
#   - apps before the desktop, which sets Ladybird as the default browser;
#   - the desktop before the login screen and the leftovers, which both ask
#     whether Noctalia is running;
#   - encrypted DNS last, because a resolver problem would stop every
#     download after it.
menu_has code-disk      && mount_code_disk_component
menu_has snapshots      && snapshot_before_upgrade
sync_pacman
ensure_paru

menu_has snapshots      && install_snapshots_component
menu_has terminal       && install_terminal_component
menu_has git            && install_git
menu_has dev-tools      && install_dev_tools_component
menu_has apps           && install_apps_component
menu_has steam          && install_steam_component
menu_has power-profiles && install_power_profiles_component
menu_has hyprland       && install_hyprland_component
menu_has login-screen   && install_login_screen_component
menu_has firewall       && install_firewall_component
menu_has leftovers      && remove_profile_leftovers_component
menu_has encrypted-dns  && install_encrypted_dns_component

log_section "Done"
log_success "Selected components installed"
if noctalia_is_running; then
    log_info "Reboot once if this run installed or switched anything, so the session picks up"
    log_info "the new login shell, Flatpak's launcher entries and the login manager."
else
    log_info "Next: reboot, log in to Hyprland, answer Noctalia's first-start wizard,"
    log_info "then run this installer once more from inside the new desktop."
fi
