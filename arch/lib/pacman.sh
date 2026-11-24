#!/bin/bash
# Arch package-manager wrappers: pacman, the paru AUR helper, and flatpak.
# Every desktop install.sh sources this to get a uniform install_pkg /
# install_aur / install_flatpak_app interface.
#
# Depends on shared/lib/log.sh, and on shared/lib/prompt.sh for the
# confirmation in remove_pkg_reviewed.

# Full system upgrade. Call this once per script run, not per component —
# Arch should never be partially upgraded (mixing a stale base with fresh
# deps of a newly installed package risks library version mismatches).
sync_pacman() {
    log_info "Syncing package database and upgrading system..."
    sudo pacman -Syu --noconfirm
}

# Installs packages and records them as explicitly installed.
#
# The second half matters on a machine set up by archinstall: `--needed`
# leaves the install reason of an already-installed package untouched, so a
# tool the profile pulled in only as a dependency (ripgrep, openssh and
# wl-clipboard were) stays a "dependency" and is swept away by a later
# `pacman -Rns` of the package that brought it.
install_pkg() {
    log_info "Installing (pacman): $*"
    sudo pacman -S --needed --noconfirm "$@"
    mark_explicit "$@"
}

# mark_explicit NAME...
# Sets the install reason of each named package to "explicitly installed" so
# that removing whatever depended on it does not take it along. Names that
# are not installed packages are skipped without an error.
mark_explicit() {
    local pkg installed=()
    for pkg in "$@"; do
        if pacman -Qq "$pkg" >/dev/null 2>&1; then
            installed+=("$pkg")
        fi
    done
    if [ "${#installed[@]}" -gt 0 ]; then
        sudo pacman -D --asexplicit "${installed[@]}" >/dev/null
    fi
}

# The mirror image of install_pkg: -Rns also drops deps the removed package
# dragged in that nothing else needs. Packages that aren't installed are
# filtered out first, so a re-run is a no-op instead of a pacman error.
remove_pkg() {
    local pkg installed=()
    for pkg in "$@"; do
        pacman -Qq "$pkg" >/dev/null 2>&1 && installed+=("$pkg")
    done
    if [ "${#installed[@]}" -eq 0 ]; then
        log_success "Already removed: $*"
        return 0
    fi
    log_info "Removing (pacman): ${installed[*]}"
    sudo pacman -Rns --noconfirm "${installed[@]}"
}

# remove_pkg_reviewed NAME...
# Like remove_pkg, but shows the complete list pacman would remove (the named
# packages plus every dependency nothing else needs) and removes nothing
# unless the user confirms that list. Use this wherever the named packages
# came from an installer profile: their dependency chains are long and have
# included tools that were still wanted. Returns 0 whether the user confirms
# or declines; a list pacman cannot compute is reported and left alone.
remove_pkg_reviewed() {
    local pkg installed=()
    for pkg in "$@"; do
        if pacman -Qq "$pkg" >/dev/null 2>&1; then
            installed+=("$pkg")
        fi
    done
    if [ "${#installed[@]}" -eq 0 ]; then
        log_success "Already removed: $*"
        return 0
    fi

    local plan
    if ! plan="$(pacman -Rs --print --print-format '%n' "${installed[@]}" 2>&1)"; then
        log_warn "pacman cannot remove ${installed[*]} as one set; nothing removed:"
        printf '%s\n' "$plan" | sed 's/^/    /'
        return 0
    fi

    log_info "Removing ${installed[*]} takes these packages with it:"
    printf '%s\n' "$plan" | sort | tr '\n' ' ' | fold -s -w 96 | sed 's/^/    /'
    printf '\n'
    if confirm "Remove these $(printf '%s\n' "$plan" | wc -l) packages?" n; then
        sudo pacman -Rns --noconfirm "${installed[@]}"
        log_success "Removed: ${installed[*]}"
    else
        log_warn "Kept: ${installed[*]}"
    fi
}

ensure_paru() {
    if command -v paru >/dev/null 2>&1; then
        log_success "paru already installed"
        return 0
    fi
    # Build the source `paru` package, NOT `paru-bin` (or its -debug
    # sibling) — the prebuilt binaries have proven unreliable here, so the
    # few minutes of Rust compile time buy a helper that actually works.
    # makepkg -s pulls in the cargo/rust makedep from the official repos on
    # its own, which also means it leaves an existing rustup install alone
    # instead of fighting it over the `rust` package.
    log_info "Installing paru (AUR helper) — built from source, takes a few minutes..."
    install_pkg base-devel git
    local build_dir
    build_dir="$(mktemp -d)"
    git clone https://aur.archlinux.org/paru.git "$build_dir/paru"
    (cd "$build_dir/paru" && makepkg -si --noconfirm)
    rm -rf "$build_dir"
    log_success "paru installed"
}

install_aur() {
    ensure_paru
    log_info "Installing (AUR via paru): $*"
    paru -S --needed --noconfirm "$@"
}

ensure_flatpak() {
    if ! command -v flatpak >/dev/null 2>&1; then
        install_pkg flatpak
    fi
    if ! flatpak remotes | grep -q flathub; then
        log_info "Adding flathub remote..."
        flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    fi
}

install_flatpak_app() {
    local app_id="$1"
    if flatpak list --app | grep -q "$app_id"; then
        log_success "$app_id already installed (flatpak)"
    else
        flatpak install -y flathub "$app_id"
        log_success "$app_id installed (flatpak)"
    fi
}
