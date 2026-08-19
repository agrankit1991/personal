#!/bin/bash
# Starship prompt installer — a FALLBACK, not the usual path.
#
# starship is listed in shared/packages/terminal.txt and installed from the
# package manager before this runs, so on Arch and macOS this function finds it
# already present and does nothing. The curl installer below exists only for
# platforms where starship is not packaged; prefer the package everywhere it
# exists, because a binary dropped into ~/.local/bin never gets updated with
# the rest of the system.

install_starship() {
    if command -v starship >/dev/null 2>&1; then
        log_success "Starship already installed"
    else
        log_info "Installing Starship prompt..."
        # --yes: the upstream installer asks "Install Starship latest for
        # <target>? [y/n]" by default. Piped through `sh` there's no tty for
        # that prompt to read from, so without --yes this can hang forever
        # under a non-interactive invocation.
        curl -sS https://starship.rs/install.sh | sh -s -- --yes
        log_success "Starship installed"
    fi
}
