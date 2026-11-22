#!/bin/bash
# Installs Oh My Zsh plus the four plugins shared/config/zsh/zshrc expects,
# and switches the login shell to zsh. Idempotent: safe to re-run on a box
# that already has all of this. OS-agnostic (curl + git only).
#
# Depends on shared/lib/log.sh.

_install_omz_plugin() {
    local name="$1" url="$2"
    local dest="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/$name"
    if [ -d "$dest" ]; then
        log_success "$name plugin already installed"
    else
        git clone --depth=1 "$url" "$dest"
        log_success "$name plugin installed"
    fi
}

install_oh_my_zsh() {
    if [ -d "$HOME/.oh-my-zsh" ]; then
        log_success "Oh My Zsh already installed"
    else
        log_info "Installing Oh My Zsh..."
        # KEEP_ZSHRC=yes makes the upstream installer leave an existing
        # ~/.zshrc alone instead of overwriting it with its own default.
        # Do not also copy the file aside and move it back: by this point
        # ~/.zshrc is a symlink into this repo (install_shared_dotfiles runs
        # first), and that round trip replaces the link with a plain copy.
        # RUNZSH=no keeps the installer from stalling the script on a
        # "switch shell now?" prompt.
        RUNZSH=no KEEP_ZSHRC=yes sh -c \
            "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        log_success "Oh My Zsh installed"
    fi

    log_info "Installing Oh My Zsh plugins..."
    _install_omz_plugin zsh-completions https://github.com/zsh-users/zsh-completions
    _install_omz_plugin zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting.git
    _install_omz_plugin zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions
    _install_omz_plugin k https://github.com/supercrabtree/k

    if [ "$SHELL" != "$(command -v zsh)" ]; then
        log_info "Changing default shell to zsh (log out/in for it to take effect)..."
        chsh -s "$(command -v zsh)"
        log_success "Default shell changed to zsh"
    else
        log_success "zsh is already the default shell"
    fi
}
