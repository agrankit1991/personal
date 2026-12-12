#!/bin/bash
# "GUI apps" component, shared by every Arch desktop script: general-purpose
# dev/desktop apps that aren't tied to any particular DE, plus Claude Code.
#
# Depends on: shared/lib/{log,backup,packages}.sh, arch/lib/pacman.sh.

install_apps_component() {
    log_section "GUI Apps"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

    read_package_list "$repo_root/arch/packages/apps.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    read_package_list "$repo_root/arch/packages/apps-aur.txt"
    install_aur "${PACKAGE_LIST[@]}"

    _install_claude_code

    # Editor settings. These live in shared/config/ because the content is
    # cross-platform, but the destinations are not (macOS puts them under
    # ~/Library/Application Support/), so they're installed here per OS
    # rather than by install-dotfiles.sh. The link target keeps the .jsonc
    # extension while the link itself is the .json name the editor looks for.
    #
    # Unlike the hand-edited configs, Zed writes this file back when you
    # change a setting through its UI. That is the point of linking it - the
    # change lands in the repo instead of being silently overwritten on the
    # next install - but it does mean the editor, not you, owns the
    # formatting of anything it rewrites, so check `git diff` before
    # committing rather than assuming the comment blocks survived intact.
    link_file "$repo_root/shared/config/zed/settings.jsonc" \
        "$HOME/.config/zed/settings.json"
    # Zed's keybindings; keybindings.md at the repo root is the reference. The
    # same write-back caveat applies: Zed ships a keymap editor UI that rewrites
    # this file, so a binding added through it lands in the repo rather than
    # being lost, but the comments explaining the modifier grammar may not
    # survive.
    link_file "$repo_root/shared/config/zed/keymap.jsonc" \
        "$HOME/.config/zed/keymap.json"

    # Claude Code's global instructions and settings. Unlike the editor files
    # above the destination is identical on every OS, so the reason these are
    # not in install-dotfiles.sh is the opposite one: Claude Code is installed
    # by this component and only on Arch, so linking its config from the
    # cross-platform dotfiles would create ~/.claude on machines that never
    # get the tool.
    #
    # settings.json is rewritten by Claude Code itself when a setting changes,
    # so it is linked for the same reason the editor settings are - the change
    # lands in the repo instead of being lost on the next install.
    #
    # Deliberately two files rather than the directory: the rest of ~/.claude
    # holds OAuth credentials, shell history and session transcripts, none of
    # which belong in a repo.
    link_file "$repo_root/shared/config/claude/CLAUDE.md" \
        "$HOME/.claude/CLAUDE.md"
    link_file "$repo_root/shared/config/claude/settings.json" \
        "$HOME/.claude/settings.json"

    # Flatpak apps last: each can pull in a runtime of several hundred MB, so
    # they are by far the slowest step and nothing else waits on them.
    _install_flatpak_apps "$repo_root"

    log_success "GUI apps ready"
}

# Claude Code from Anthropic's own installer, which puts a self-updating
# build under ~/.local/share/claude with a launcher in ~/.local/bin. No root.
_install_claude_code() {
    if command -v claude >/dev/null 2>&1 || [ -x "$HOME/.local/bin/claude" ]; then
        log_success "Claude Code already installed"
        return 0
    fi
    log_info "Installing Claude Code..."
    curl -fsSL https://claude.ai/install.sh | bash
    log_success "Claude Code installed"
}

# Lets the desktop's media keys and media widget control playback in Ulaa.
# Ulaa announces itself as a media player (MPRIS) under Chromium's bus name,
# org.mpris.MediaPlayer2.chromium.instance<pid>, but its Flatpak only permits
# org.mpris.MediaPlayer2.ulaa.*, so the sandbox refuses the name and no player
# ever appears. A per-user override grants the name it really uses. It takes
# effect the next time Ulaa starts, and applying it again changes nothing.
_let_ulaa_register_as_media_player() {
    if ! flatpak info com.ulaa.Ulaa >/dev/null 2>&1; then
        return 0
    fi
    flatpak override --user --own-name='org.mpris.MediaPlayer2.chromium.*' com.ulaa.Ulaa
    log_success "Ulaa may register as a media player (media keys work in it)"
}

# Installs the Flathub apps system-wide and the apps from other publishers'
# own Flatpak sources per user.
_install_flatpak_apps() {
    local repo_root="$1" app_id ref_url

    ensure_flatpak
    read_package_list "$repo_root/arch/packages/apps-flatpak.txt"
    for app_id in "${PACKAGE_LIST[@]}"; do
        install_flatpak_app "$app_id"
    done
    _let_ulaa_register_as_media_player

    read_package_list "$repo_root/arch/packages/apps-flatpakref.txt"
    local entry
    for entry in "${PACKAGE_LIST[@]}"; do
        app_id="${entry%% *}"
        ref_url="${entry##* }"
        if flatpak info "$app_id" >/dev/null 2>&1; then
            log_success "$app_id already installed (flatpak)"
        else
            # --user: a .flatpakref adds its publisher's remote, and adding a
            # remote system-wide needs root.
            flatpak install --user -y "$ref_url"
            log_success "$app_id installed (flatpak, from $ref_url)"
        fi
    done
}
