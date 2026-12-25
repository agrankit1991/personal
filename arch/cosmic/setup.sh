#!/bin/bash
# COSMIC desktop-specific setup: GTK portal (so GTK apps behave under
# COSMIC), NumLock, default apps, universal copy/paste, clipboard history,
# monitor brightness and the tracked COSMIC settings. COSMIC bundles its own
# file manager/media apps, so there's no GNOME-app-suite step here the way
# there is for Hyprland.
#
# Depends on: shared/lib/{log,packages}.sh, arch/lib/pacman.sh.

install_cosmic_component() {
    log_section "COSMIC Desktop"

    local repo_root
    repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    read_package_list "$repo_root/arch/packages/cosmic.txt"
    install_pkg "${PACKAGE_LIST[@]}"

    _configure_cosmic_numlock
    _configure_cosmic_default_apps

    # COSMIC has a built-in network applet, so network-manager-applet only
    # adds a duplicate tray icon. Nothing here installs it — it arrives as a
    # dependency of other desktop stacks — so remove it explicitly.
    log_info "Removing duplicate network tray applet..."
    remove_pkg network-manager-applet

    # Universal copy/paste: SUPER+C and SUPER+V everywhere, the way Omarchy
    # does it on Hyprland. COSMIC's shortcut actions can only spawn commands
    # or drive windows — there's no "send a keystroke" action — so the remap
    # has to happen below the compositor, in keyd.
    #
    # Ctrl+Insert / Shift+Insert are the targets because they're the legacy
    # copy/paste combos that GTK, Qt, Electron and terminals all honour, so
    # one binding covers every app without per-window special-casing.
    #
    # `[meta:M]` is load-bearing: explicit bindings in a modifier layer drop
    # the layer's own modifier (giving a clean Ctrl+Insert), while unmapped
    # keys keep Meta — which is what leaves SUPER+W, SUPER+E and the rest of
    # the COSMIC shortcuts working.
    #
    # The [meta+shift] composite layer exists to give SUPER+SHIFT+V back to
    # the compositor: without it, the `v` binding above still fires with
    # Shift merely passed through, so COSMIC would never see the combo the
    # clipboard-history shortcut is bound to. Composite layers must be
    # declared after the layers they're built from.
    log_info "Configuring universal copy/paste (keyd)..."
    sudo mkdir -p /etc/keyd
    sudo tee /etc/keyd/default.conf > /dev/null <<'EOF'
[ids]
*

[meta:M]
c = C-insert
v = S-insert

[meta+shift]
v = M-S-v
EOF
    sudo systemctl enable keyd.service
    # restart, not `keyd reload`: keyd 2.6.0 segfaulted 5 seconds after a
    # reload here (seen once, cause not confirmed), which leaves SUPER+C and
    # SUPER+V dead. A restart loads the config above whether or not the daemon
    # is already running.
    sudo systemctl restart keyd.service
    log_success "SUPER+C / SUPER+V bound to copy/paste"

    # Clipboard history: cliphist records every clipboard change, fuzzel
    # picks from it on SUPER+SHIFT+V. COSMIC has no clipboard manager of its
    # own, and its one community applet is panel-click only — no keybinding
    # is possible — hence the cliphist/fuzzel pair instead.
    log_info "Configuring clipboard history..."
    local cosmic_dir="$repo_root/arch/cosmic"

    # /usr/local/bin rather than $HOME/scripts (where the Hyprland helpers
    # go) so the COSMIC shortcut can spawn it by bare name off PATH, the way
    # Spawn("code") works — no absolute $HOME path baked into the config.
    sudo install -Dm755 "$cosmic_dir/scripts/clipboard-history" \
        /usr/local/bin/clipboard-history

    link_dir "$cosmic_dir/config/fuzzel" "$HOME/.config/fuzzel"
    # Copied, not linked: `systemctl enable` reads a symlinked unit file as an
    # alias of its target rather than as the unit itself, which is not what
    # the enable below is asking for.
    install_file "$cosmic_dir/config/systemd/cliphist.service" \
        "$HOME/.config/systemd/user/cliphist.service"
    systemctl --user daemon-reload
    systemctl --user enable cliphist.service
    # restart, not `enable --now`: --now is a no-op when the unit is already
    # running, so re-running the installer would leave a stale watcher in
    # place. A freshly-started instance is also the only thing that reliably
    # got stores landing in the cliphist db during setup.
    systemctl --user restart cliphist.service
    log_success "Clipboard history running (SUPER+SHIFT+V)"

    # External monitor brightness. On a desktop there is no
    # /sys/class/backlight device, so DDC/CI over the monitor's I2C bus is
    # the only way to set brightness. ddcutil provides that, along with the
    # modules-load.d and udev snippets that make /dev/i2c-* exist and be
    # reachable from the session; `ddcutil detect` is also the way to
    # diagnose a monitor with DDC/CI switched off in its own OSD menu.
    #
    # modprobe here so it works this session too — the packaged
    # modules-load.d file only takes effect at the next boot.
    log_info "Enabling external monitor brightness (DDC/CI)..."
    sudo modprobe i2c-dev

    # cosmic-settings-daemon 1.6.0 reads a monitor over DDC/CI fine but its
    # writes do not land: IncreaseDisplayBrightness blocks for ~6s, drops
    # DisplayBrightness to -1 and leaves the monitor unchanged. This script
    # writes with ddcutil directly and applies a step in ~0.28s.
    #
    # The redirect happens in the shortcuts' system_actions rather than on
    # individual bindings, because that is what BrightnessUp/BrightnessDown
    # resolve to: stock COSMIC maps them to the failing busctl call. Pointing
    # the two actions at this script fixes every route to them at once --
    # the keyboard's XF86MonBrightness keys, which COSMIC's stock defaults
    # already bind, as well as any custom binding.
    #
    # /usr/local/bin for the same reason as clipboard-history above: the
    # COSMIC shortcut can then spawn it by bare name off PATH.
    sudo install -Dm755 "$cosmic_dir/scripts/monitor-brightness" \
        /usr/local/bin/monitor-brightness
    log_success "DDC/CI brightness keys enabled (SUPER+SHIFT+F5/F7)"

    # Shortcuts, theme, panel and dock — every tracked COSMIC config dir.
    # Each is replaced wholesale, so a binding or theme tweak made in COSMIC
    # Settings is overwritten on the next run; capture-config.sh is the way
    # back out, pulling UI changes into the repo. Both scripts read
    # cosmic-ids.txt, so the two directions cannot drift.
    #
    # Copied rather than linked (the odd ones out in this repo — see
    # shared/lib/backup.sh): COSMIC rewrites these files continuously as you
    # use the desktop, so linking would keep the repo permanently dirty with
    # churn and leave capture-config.sh copying files onto themselves.
    log_info "Installing COSMIC shortcuts, theme, panel and dock settings..."
    read_package_list "$cosmic_dir/config/cosmic-ids.txt"
    local cfg_id
    for cfg_id in "${PACKAGE_LIST[@]}"; do
        install_dir "$cosmic_dir/config/cosmic/$cfg_id" \
            "$HOME/.config/cosmic/$cfg_id"
    done

    log_success "COSMIC desktop setup complete"
}

# Turns NumLock on at the login screen and in the session. Each runs its own
# compositor with its own config, so both have to be told. BootOn applies when
# the compositor starts; the NumLock key still toggles it afterwards. Needs
# sudo for the login screen's copy.
_configure_cosmic_numlock() {
    log_info "Configuring COSMIC NumLock..."
    local compositor_dir=".config/cosmic/com.system76.CosmicComp/v1"
    local keyboard_config='(
    numlock_state: BootOn,
)'

    local greeter_dir="/var/lib/cosmic-greeter/$compositor_dir"
    sudo mkdir -p "$greeter_dir"
    printf '%s' "$keyboard_config" | sudo tee "$greeter_dir/keyboard_config" > /dev/null

    mkdir -p "$HOME/$compositor_dir"
    printf '%s' "$keyboard_config" > "$HOME/$compositor_dir/keyboard_config"
    log_success "NumLock on at the login screen and in the session"
}

# Makes COSMIC Terminal the terminal COSMIC Files opens and Brave the browser
# for links and web pages. Brave comes from the optional apps component, so
# without it the browser is left alone. Writes ~/.config/mimeapps.list; an
# entry in ~/.config/cosmic-mimeapps.list wins over it inside COSMIC.
_configure_cosmic_default_apps() {
    log_info "Configuring default apps..."
    xdg-mime default com.system76.CosmicTerm.desktop x-scheme-handler/terminal
    log_success "Default terminal: COSMIC Terminal"

    if [ -e /usr/share/applications/brave-browser.desktop ]; then
        xdg-mime default brave-browser.desktop \
            text/html application/xhtml+xml \
            x-scheme-handler/http x-scheme-handler/https \
            x-scheme-handler/about x-scheme-handler/unknown
        log_success "Default browser: Brave"
    else
        log_info "Brave is not installed; the default browser is left as it is"
    fi
}
