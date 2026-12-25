# Hyprland + Noctalia setup record

> **Context**
>
> - **What this is** - A step-by-step record of how a fresh Arch + Hyprland install was turned into the working desktop. It was written so it could be converted into one setup script, which now exists beside it (`install.sh`).
> - **Why it exists** - The setup was done by hand, one decision at a time, on 2026-11-22. The owner asked for it to be documented as it goes so that next time a single script does the same thing. Each step lists the exact command, why it is there, and what a script must do differently from the manual run.
> - **Environment** - Arch Linux, kernel 7.3.5-arch1-1, user `ankit`, btrfs root on `nvme0n1p2`, systemd-boot with a unified kernel image, NVIDIA GTX 1660 Ti on `nvidia-open` 620.73.04-1, two identical BenQ EW270Q monitors as of 2026-12-19 (`DP-1` left, `DP-3` right, both 2560x1440 at 144 Hz; one, `DP-3`, when this record was started; step 40). Installed from the Arch installer's Hyprland profile: `hyprland` 0.57.2-1 started through `uwsm` 0.27.2-1, login through `sddm`. Hyprland's config is Lua: `~/.config/hypr/hyprland.lua`, the installer's default file edited in place, tracked since step 39 as `arch/hyprland/config/hypr/hyprland.lua` and linked into place.
> - **How we got here** - Decisions and dead ends, so they are not repeated:
>   - *This replaces the older design in this folder.* `install.sh` and `setup.sh` here build a waybar + rofi + swaync desktop with a `hyprland.conf` config tree. The owner chose the Noctalia shell instead (over Dux Shell and over that older design), following `hyprland-setup-plan.md` in the `os-migration/` folder on the 500GB disk. `setup.sh` was not run. Whether Hyprland 0.57 still reads the old `hyprland.conf` format was never checked.
>   - *Root access during the manual run was `pkexec`,* one graphical password prompt per command, because the Claude Code session cannot answer `sudo`. A script run from a terminal should use `sudo` as the rest of this repo does. On a fresh install no polkit agent runs at all, so `pkexec` and mounting internal disks from a file manager fail until one is started.
>   - *`hyprpolkitagent` was installed as a stopgap and later removed* once Noctalia's own agent was on. A script should never install it.
>   - *Starship's upstream installer needs `sudo`* (it writes to `/usr/local/bin`), so the pacman package was chosen instead.
>   - *`pacman -Rns` on the installer's extras would have removed `openssh` and `wl-clipboard`,* which were only installed as dependencies of the network applet and hyprlauncher. They are marked explicitly installed first (step 6).
> - **Status** - Steps 1-41 are done on the machine (the later steps are not in numerical order in the text). Step 42 (the code disk) is in the installers but was only tested with stand-ins for `sudo`, not on a fresh system. The login manager is greetd with Noctalia's greeter, and SDDM has been removed. Step 9 (Nautilus) was superseded by step 10 (Thunar). The machine is at 804 packages. **The setup script exists since 2026-11-24** (step 39): `arch/hyprland/install.sh` with the components it calls, and the live config files are tracked under `arch/hyprland/config/` and linked into `~/.config`. It has been dry-run on this machine with `sudo` replaced by a recorder; it has NOT been run for real, and its fresh-install path has never been run at all. This record is now the history of why each choice was made; where a step's commands and the script differ, the script is current. Section "Not decided yet" lists what is still open.
> - **Public repository: keep private details out of this record.** This repository is public on GitHub. This record was kept untracked from 2026-11-22, at the owner's decision, because it held the home network addresses, private project and repository names, and database figures. On 2026-12-19 the owner had it scrubbed and committed: those details were replaced with general wording before the first commit, so no unscrubbed copy is in git. Kept on purpose: the username `ankit` in paths (already public through the GitHub account and commit author), the description of this machine's security setup, and the two monitor serial numbers (published with step 40, which the owner accepted). The branch `noctalia-setup` has been on GitHub since at least 2026-12-13 (the local reflog of `origin/noctalia-setup`). As of 2026-11-24 it held seven commits on top of `master`: the oh-my-zsh and install-git fixes, the zsh exports, the Noctalia-generated Ghostty and Fastfetch theme files, Zed's theme, the tracked desktop config files, and the installer rewrite (step 39); those were checked for the network range, coordinates, account name and project names before committing and contain none. When adding to this record, leave out addresses, coordinates, account details and private project or repository names.
> - **Working notes** - Dry-run every removal with `pacman -Rs --print <packages>` before running it. `hyprctl configerrors` shows config problems after a save (Hyprland reloads on save). `hyprctl binds` does not print the command text of Lua-defined binds, only an internal id. Noctalia's log is `~/.cache/noctalia/noctalia.log` and is written with a delay of several seconds, so a line missing right after a restart proves nothing (the polkit agent's registration line was "missing" twice this way); wait about 15 seconds before reading it. `noctalia msg --help` lists every IPC command and `noctalia config export full` prints every setting with its default. `cp` and `rm` are aliased to `cp -i` and `rm -i` in this shell; in a non-interactive run the prompt reads no answer and the command skips every file while exiting 0, so write files another way and delete with `command rm`. Before any live `hyprctl dispatch` test, read `hyprctl clients -j` again: a fullscreen game may have started since the last look (step 40).
> - **Last updated** - 2026-12-25

## Steps, in script order

### 1. Restore the workspace (before anything else)

```bash
sudo pacman -S --needed rsync
udisksctl mount -b /dev/disk/by-label/500GBHDD        # needs a polkit agent, or use sudo mount
bash /run/media/ankit/500GBHDD/os-migration/restore.sh workspace
```

Why: brings back `~/code` (including this repo), `~/.claude` and `~/Documents`. Run it with Claude Code closed, because it replaces `~/.claude.json` and `~/.claude/settings.json`. Details are in that folder's `README.md`.

Script note: this is a precondition of the setup script, not part of it, since the script lives inside what gets restored.

### 42. A disk of its own for `~/code` (2026-12-25)

```bash
# once, on the old system: erases the partition
sudo mkfs.ext4 -L code -E root_owner=1000:1000 /dev/disk/by-label/games
# on the fresh system, before the installer, which is on this disk
mkdir -p ~/code
sudo mount /dev/disk/by-label/code ~/code
~/code/personal/arch/<desktop>/install.sh
```

Why: the owner wants the projects to survive a reinstall without restoring them from a backup. The 250 GB SSD that held the Steam library (step 32) was given to them, and its games were given up.

Script: `arch/components/code-disk.sh`, the first entry in the Hyprland and COSMIC menus. It looks the disk up by the label `code` and writes the `/etc/fstab` line with the same options as step 32. The guarded edit (one pristine copy, `findmnt --verify`, undo on failure) moved from `steam.sh` to `arch/lib/fstab.sh`, which both use.

Details that are easy to get wrong:

- A mount at `~/code` itself, not a symlink to another mount point: the config links and the git worktrees hold absolute paths.
- The installer must be started from `~/code`, not from a temporary mount such as `/mnt`, for the same reason.
- `mkfs` refuses with "apparently in use by the system" while Steam runs, even after `umount`: Steam keeps its own mount namespace. `steam -shutdown` first.
- Snapper's hourly snapshots of `/home` do not include another disk.

Verified in a private namespace with a temporary `/etc`: a fresh system, a second run, files already in `~/code`, the disk already mounted by hand, another disk mounted there, a rejected entry being undone, no such disk, and the games disk through the shared helper. Not verified: a run with real `sudo` and a reboot.

### 2. Terminal environment

Done by calling this repo's own terminal component functions (`arch/components/terminal.sh`), not by reimplementing them.

```bash
# packages: shared/packages/terminal.txt + arch/packages/terminal-extra.txt + arch/packages/terminal-fonts.txt
sudo pacman -S --needed neovim zsh ripgrep fd bat eza zoxide duf ncdu fzf tldr tree btop jq wget lazygit fastfetch \
    man-db cmatrix rust unzip ghostty ttf-jetbrains-mono-nerd
sudo pacman -S --needed starship       # instead of the upstream installer, see below
# then, as the user: install_mise, install_lazyvim, install_shared_dotfiles, install_oh_my_zsh
sudo chsh -s /usr/bin/zsh ankit
```

Differences from `install.sh`, each deliberate:

- **Starship comes from pacman** (`extra/starship` 1.27.0-1). `install_starship` then finds it and skips its own download. Script change needed: add `starship` to `arch/packages/terminal-extra.txt`, or make `install_starship` prefer the package on Arch.
- **No `pacman -Syu` first.** The package database matched the installed system (0 pending upgrades), so a plain install was not a partial upgrade. A script should keep the full upgrade, ideally after a snapshot.
- **No paru build.** Nothing in the terminal component needs the AUR.
- **Bug fixed in `shared/install-oh-my-zsh.sh`:** its copy-aside-and-move-back of `~/.zshrc` replaced the symlink with a plain copy on a first install. The block was removed; `KEEP_ZSHRC=yes` already keeps the file. Uncommitted as of this writing.

### 3. Ghostty as the SUPER+Q terminal

In `~/.config/hypr/hyprland.lua`:

```lua
local terminal    = "ghostty"     -- was "kitty"
```

`kitty` was kept as a fallback until Ghostty had been used across a login, then removed at the owner's choice: `sudo pacman -Rns kitty` (also takes `librsync`, `kitty-terminfo`, `kitty-shell-integration`; 82 MiB) and `rmdir ~/.config/kitty` (empty).

### 4. Install and autostart the Noctalia shell

```bash
sudo pacman -S --needed noctalia          # extra/noctalia 5.6.0-1, pulls in libical
```

In `~/.config/hypr/hyprland.lua`, AUTOSTART section:

```lua
-- Desktop shell (bar, launcher, notifications, lock screen). `uwsm app --`
-- runs it in its own systemd scope instead of inside the compositor's unit.
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- noctalia")
end)
```

Why this method: Noctalia's docs recommend compositor autostart. The package also ships a systemd user unit (`/usr/share/noctalia/assets/noctalia.service`, with a `WantedBy=wayland-session@hyprland.desktop.target` line for uwsm sessions), but the docs label it experimental, so the owner chose the autostart hook. The `uwsm app --` wrapper is general uwsm practice and is not in Noctalia's docs.

To start it in an already running session: `uwsm app -t service -- noctalia`.

First start opens a setup wizard, which the owner completed by hand with telemetry declined. It also clones the plugin catalogues from `github.com`. Script note: how to pre-seed the wizard's answers was not investigated. The wizard leaves `~/.local/state/noctalia/.setup-complete` and `settings.toml` behind.

### 5. Remove dunst so Noctalia owns notifications

```bash
sudo pacman -Rns dunst
pkill -x dunst           # the running process survives the uninstall
# restart noctalia so it claims org.freedesktop.Notifications
```

Why: while dunst holds the notification service name, Noctalia logs `notifications disabled` and its notification history and do-not-disturb do not work.

### 6. Remove the installer extras Noctalia replaces

```bash
sudo pacman -D --asexplicit openssh wl-clipboard      # FIRST, or the next line removes them
sudo pacman -Rns hyprlauncher wofi network-manager-applet
pkill -x nm-applet; pkill -x hyprlauncher
```

Also removed by that command as now-unused dependencies: `nm-connection-editor`, `libnma`, `libnma-common`, `gcr-4`, `libappindicator`, `libdbusmenu-gtk3`, `libdbusmenu-glib`. Consequence the owner accepted: no GUI for advanced network settings (static IP, VPN); `nmtui` and `nmcli` remain.

### 7. Keybinds for the shell

In `~/.config/hypr/hyprland.lua`, KEYBINDINGS section. The SUPER+R bind and the `local menu = "hyprlauncher"` line were deleted, and this block added:

```lua
-- Noctalia shell, driven over its IPC (`noctalia msg --help` lists every command).
-- Control centre sits on A, not the S that Noctalia's docs suggest, because S is
-- the scratchpad workspace below.
local shell = "noctalia msg "
hl.bind(mainMod .. " + Space",    hl.dsp.exec_cmd(shell .. "panel-toggle launcher"))
hl.bind(mainMod .. " + A",        hl.dsp.exec_cmd(shell .. "panel-toggle control-center"))
hl.bind(mainMod .. " + Escape",   hl.dsp.exec_cmd(shell .. "panel-toggle session"))
hl.bind(mainMod .. " + CTRL + V", hl.dsp.exec_cmd(shell .. "panel-toggle clipboard"))
hl.bind(mainMod .. " + comma",    hl.dsp.exec_cmd(shell .. "settings-toggle"))
hl.bind("ALT + Tab",              hl.dsp.exec_cmd(shell .. "window-switcher hold"))
hl.bind("ALT + SHIFT + Tab",      hl.dsp.exec_cmd(shell .. "window-switcher hold reverse"))
hl.bind("Print",                  hl.dsp.exec_cmd(shell .. "screenshot-region"))
hl.bind(mainMod .. " + Print",    hl.dsp.exec_cmd(shell .. "screenshot-fullscreen"))
```

Added on 2026-11-28: the `Print` bind never fired from the owner's Logitech MX Keys S (on a Logi Bolt receiver, `046d:c548`). Its screenshot key, in the block above the numpad, sends the chord SUPER + SHIFT + S and no Print keycode, so that chord is now bound to the same action:

```lua
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(shell .. "screenshot-region"))
```

How this was found: `xkbcli interactive-wayland --uniline` (from libxkbcommon, already installed; `wev` and `evtest` are not) opens a window that prints every key it receives, and Escape closes it. Keys that Hyprland has a bind for are consumed by the compositor and never show up there. The Bolt receiver runs on `hid-generic`, which is its normal state on this kernel: `hid_logitech_dj` in 7.3.6 claims receiver ID `c547` but not `c548`. Not done: SUPER + Print (fullscreen) has no equivalent on this keyboard, because holding SUPER with the screenshot key presumably produces the same chord (unverified: inferred from the key already sending SUPER, not tested).

Added on 2026-11-29: the keyboard's **mic mute key** sent nothing at all (no event in `xkbcli interactive-wayland`, and the mic stayed unmuted although `noctalia msg mic-mute` works when run by hand). Logitech expects Logi Options+ to act on this key, and that has no Linux version. The usual Linux answer, taken from write-ups for this keyboard family rather than worked out here, is Solaar:

1. `sudo pacman -S solaar` (10 packages from `extra`; in `arch/packages/hyprland-logitech-keyboard.txt`). Its udev rule gives the logged-in user access to the Logitech `hidraw` nodes and to `/dev/uinput`; on this machine both ACLs were in place right after the install, without a reboot.
2. `solaar config "MX Keys S" divert-keys "Mute Microphone" Diverted` makes the keyboard report the key to Solaar. The setting lives in `~/.config/solaar/config.yaml`, which is not tracked (Solaar rewrites it and it holds serial numbers), so `setup.sh` applies it in `_install_hypr_logitech_keyboard`.
3. `config/solaar/rules.yaml`, linked to `~/.config/solaar/rules.yaml`, turns the press into `XF86_AudioMicMute`, which the existing Hyprland bind sends to Noctalia.
4. `hyprland.lua` autostarts `uwsm app -- solaar --window=hide`. Both the diversion and the rule only hold while Solaar runs.

The **emoji key** was handled the same way later that day, at the owner's request: diverted (`divert-keys "Emoji" Diverted`) and given a second rule that runs `noctalia msg panel-toggle launcher /emo`. It runs a command where mic mute presses a key, because no standard key means "emoji picker". Gotcha: Solaar 1.1.20 names this key `Emoji`; a 2024 write-up for the MX Mechanical Mini calls it `Open Emoji Panel`, which this version does not know, and a rule with an unknown key name never fires. Take names from `solaar show`. Solaar reads `rules.yaml` only at startup, so it was restarted after the edit.

Status: Solaar 1.1.20 is running, `divert-keys` reads back `Mute Microphone:Diverted` and `Emoji:Diverted`, and both rules load through Solaar's own parser (`python3 -c "from logitech_receiver import diversion; diversion.load_config_rule_file(); print(diversion.rules)"`). The owner confirmed on 2026-11-29 that the emoji key opens the picker. The owner confirmed the same day that the mic mute key works too. The new `setup.sh` function has not been run.

The **track keys** (Previous, Play/Pause, Next) were never a keyboard problem. They are ordinary media keys with working binds, but `noctalia msg media ...` controls MPRIS players, and the owner's browser never became one: Noctalia's log showed Ulaa playing audio with `mpris[no match]`. Cause, verified with `strings` on the binary: Ulaa registers as `org.mpris.MediaPlayer2.chromium.instance%i`, while its Flatpak only permits owning `org.mpris.MediaPlayer2.ulaa.*`, so the sandbox refuses the name. Fix: `flatpak override --user --own-name='org.mpris.MediaPlayer2.chromium.*' com.ulaa.Ulaa` (applied; also in `arch/components/apps.sh` as `_let_ulaa_register_as_media_player`). It takes effect only when Ulaa next starts: the keys stayed dead while the browser process from before the override was still running, and the owner confirmed on 2026-11-29 that they work after restarting Ulaa. The override can be tested without restarting the browser: `flatpak run --command=gdbus com.ulaa.Ulaa call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.RequestName org.mpris.MediaPlayer2.chromium.instance999999 0` answers `(uint32 1,)` when the sandbox allows the name. To see live players, `busctl --user list | grep -i mpris` while something plays. `mpv` is a separate case: it has no MPRIS support without the `mpv-mpris` plugin, which is not installed (unverified that the keys fail in it; inferred from the missing plugin).

Left unchanged: Dictation is divertable and does nothing on Linux, with no obvious action to give it. `Swap Fx function` is `True`, meaning the top row does its icon actions and F1-F12 need Fn; `solaar config "MX Keys S" fn-swap false` reverses that. Solaar prints `rules cannot access modifier keys in Wayland` at every start, which does not affect rules like these that have no modifier condition.

The default volume and brightness binds (which called `wpctl` and the uninstalled `brightnessctl`) were replaced:

```lua
-- Volume and brightness keys go through Noctalia rather than wpctl/brightnessctl
-- so that its on-screen display shows the change.
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(shell .. "volume-up"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(shell .. "volume-down"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(shell .. "volume-mute"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(shell .. "mic-mute"),        { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(shell .. "brightness-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(shell .. "brightness-down"), { locked = true, repeating = true })
```

The default media-player binds called `playerctl`, which is not installed; at the owner's choice they also go through Noctalia instead of installing it:

```lua
-- Media-player keys also go through Noctalia (no playerctl needed), so the keys
-- and the shell's media widget act on the same player.
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(shell .. "media next"),     { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(shell .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(shell .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(shell .. "media previous"), { locked = true })
```

Not tested with a player running: with nothing playing, `noctalia msg media toggle` answers `no active player or PlayPause unsupported`, which only shows the command exists.

The scheme is the owner's old shell keys (SUPER+Space, SUPER+Escape, SUPER+CTRL+V, Print) plus the keys from Noctalia's docs. Porting the rest of the old keymap (`config/hypr/hyprland/bindings*.conf`: SUPER+RETURN terminal, SUPER+B browser, universal copy/paste, tiling keys) was deferred as its own step. Valid panel names in 5.6.0: `clipboard`, `control-center`, `launcher`, `polkit`, `session`, `setup-wizard`, `test`, `tray-drawer`, `wallpaper`.

Script note: the script cannot patch the installer's default file line by line reliably. The finished `hyprland.lua` should be tracked in this repo and linked into place with `link_file`. Where it goes relative to the old `config/hypr/` tree is not decided.

### 8. Noctalia's polkit agent, then the keyring

```bash
noctalia msg config-set shell.polkit_agent true    # persists in ~/.local/state/noctalia/settings.toml
# restart noctalia: the agent only registers at start-up
pkexec true                                        # test: a Noctalia-drawn password prompt must appear
sudo pacman -Rns hyprpolkitagent polkit-kde-agent  # on a fresh install only polkit-kde-agent exists
```

Consequence: password prompts depend on Noctalia running. If the shell is down, start it from a terminal before anything that needs `pkexec`.

Script note: `config-set` needs the shell running. Setting it from a file before first start (a hand-written `~/.config/noctalia/*.toml` with `polkit_agent = true` under `[shell]`) is the likely route but is unverified.

```bash
sudo pacman -S --needed gnome-keyring seahorse     # adds gcr, gcr-4, libhandy, cracklib, libpwquality
```

Nothing to enable: the package ships `gnome-keyring-daemon.socket` enabled, and `/etc/pam.d/sddm` already has the three `pam_gnome_keyring.so` lines, so the "login" keyring is created with the login password and unlocked at the next SDDM login. Do not create a keyring by hand before that login, or its password will not match and auto-unlock will not work. If the greeter is later changed away from SDDM, its PAM file needs the same lines.

Why a keyring at all: without one Noctalia logs `secret-store ... provider-unavailable`, and clipboard history cannot store its encryption key, so it stays session-only.

### 9. Nautilus as the file manager

```bash
sudo pacman -S --needed nautilus gvfs          # 41 packages, 23 MiB download
xdg-mime default org.gnome.Nautilus.desktop inode/directory
```

In `~/.config/hypr/hyprland.lua`:

```lua
local fileManager = "nautilus"    -- was "dolphin"; SUPER+E
```

Why: the owner's pick over keeping Dolphin or trying `cosmic-files`. `gvfs` gives Nautilus trash and mounting of drives from the sidebar; `gio mount -l` lists the internal disks through its udisks2 monitor. Before this, folders opened in `kitty-open.desktop`.

Things to know:

- Nautilus requires `localsearch`, GNOME's file indexer, so this swaps KDE's `baloo` for GNOME's indexer rather than removing indexing. Whether to limit or disable it is undecided.
- Removing Dolphin afterwards (`pacman -Rs --print dolphin`) lists 54 packages, and **`ripgrep` is one of them**: it was installed by the profile only as a dependency of `ripgrep-all` (needed by `kio-extras`), and `pacman -S --needed` in step 2 did not change that. Run `sudo pacman -D --asexplicit ripgrep` before removing Dolphin. Script note: after installing the terminal lists, mark every package on them explicit, since `--needed` leaves the install reason of an already-installed package untouched.
- The same list contains `smbclient`, `cifs-utils` (Windows/NAS shares) and `libmtp` (phones). Nautilus would need `gvfs-smb` and `gvfs-mtp` for those; neither is installed and neither has been asked for.
- "Files" in the launcher is Nautilus: the entry `org.gnome.Nautilus.desktop` has `Name=Files`. The owner looked for "Nautilus" and did not find it.

Dolphin was then removed at the owner's choice:

```bash
sudo pacman -D --asexplicit ripgrep     # FIRST
sudo pacman -Rns dolphin                # 53 packages, 217 MiB: dolphin, baloo, kio, kio-extras, breeze-icons, KDE libs
pkill -x baloo_file
```

Left behind in the home directory, since pacman does not touch user files: `~/.config/dolphinrc`, `~/.local/share/baloo`, `~/.local/share/dolphin`. Not deleted yet.

### 10. Thunar replaces Nautilus (script: install Thunar directly, skip step 9's Nautilus)

After seeing Nautilus, the owner asked for more functionality and better theming. Nautilus is GTK 4 / libadwaita, which accepts colour changes only, and it requires the `localsearch` indexer. Thunar is GTK 3 (full themes, plus Noctalia's GTK 3 template and a dedicated community `thunar` template), has custom actions, a bulk renamer, tabs and split view, and needs no indexer.

```bash
sudo pacman -S --needed thunar thunar-volman tumbler thunar-archive-plugin gvfs   # thunar 4.20.10
xdg-mime default thunar.desktop inode/directory
```

In `~/.config/hypr/hyprland.lua`:

```lua
local fileManager = "thunar"      -- SUPER+E
```

Things to know:

- `gvfs` is still needed (trash, mounting); it stays from step 9, so a script that skips Nautilus must install it here.
- `thunar-archive-plugin` does nothing without an archive program (`file-roller`, `engrampa`, `ark` or `xarchiver`). The owner chose `file-roller` (`sudo pacman -S --needed file-roller`, 44.8-1, pulls in `libnautilus-extension`); the plugin ships a matching `file-roller.tap` helper, and `application/zip` now opens in File Roller. For 7z and RAR the owner also chose `sudo pacman -S --needed 7zip unrar` (26.06-1 and 1:7.3.2-1), which provide the `7z` and `unrar` commands that the `extract` function in `shared/config/zsh/functions.zsh` calls.
- `tumbler` shows image thumbnails; video thumbnails need `ffmpegthumbnailer`, installed on 2026-11-24 (see item 9 under "Not decided yet").
- Launcher names: "Thunar File Manager" and "Bulk Rename".
- Nautilus was then removed at the owner's choice, keeping only `xdg-user-dirs` from its dependency chain:

  ```bash
  sudo pacman -D --asexplicit xdg-user-dirs    # FIRST: tracks ~/Downloads, ~/Pictures, ...; its autostart entry creates them at login
  sudo pacman -Rns nautilus                    # 90 packages, 265 MiB
  ```

  That removal also took the `localsearch` indexer, `ffmpeg` with about 50 codec libraries, and `upower`, because after Dolphin left nothing else needed them. `ffmpeg` returns as a dependency when a video player or `ffmpegthumbnailer` is installed. A script that never installs Nautilus or removes Dolphin last avoids this churn, but must still install `xdg-user-dirs` explicitly.
- How the Thunar and GTK templates look once enabled has not been tested; no Noctalia theme template is enabled yet.

### 11. Theming: Noctalia's built-in templates

The owner chose to theme everything that has a template, and said the configs in this repo (the Catppuccin Starship palette, the Ghostty look) were samples, not choices to preserve; what matters most is the terminal tools and how the terminal looks.

```bash
sudo pacman -S --needed adw-gtk-theme          # extra 6.5-1: the GTK 3 theme Noctalia's GTK script switches to
noctalia msg config-set theme.templates.builtin_ids '["gtk3","gtk4","qt","ghostty","btop","hyprland"]'
noctalia msg templates-apply
```

Both `noctalia msg` commands need the shell running. The setting persists in `~/.local/state/noctalia/settings.toml`. Active palette at the time: builtin `Noctalia`, dark mode.

What the templates write (read from `/usr/share/noctalia/assets/templates/builtin.toml` and the `apply.sh` scripts beside it):

| Template | Writes | Also edits |
|---|---|---|
| `gtk3`, `gtk4` | `~/.config/gtk-3.0/noctalia.css`, `~/.config/gtk-4.0/noctalia.css` | adds `@import url("noctalia.css");` to each `gtk.css`; sets `gtk-theme` to `adw-gtk3-dark` (or `adw-gtk3` in light mode) via `gsettings`, only if that theme is installed |
| `qt` | `~/.config/qt5ct/colors/noctalia.conf`, `~/.config/qt6ct/colors/noctalia.conf` | nothing; inert until `qt6ct` is installed and selected |
| `ghostty` | `~/.config/ghostty/themes/noctalia` | appends `theme = noctalia` to `~/.config/ghostty/config`, reloads Ghostty |
| `btop` | `~/.config/btop/themes/noctalia.theme` | sets `color_theme` in `btop.conf`, only once btop has been run and created that file |
| `hyprland` | `~/.config/hypr/noctalia.lua` | appends `require("noctalia").apply_theme()` to `hyprland.lua` |

Things to know:

- **Two of these land in this repo**, because `~/.config/ghostty` is a symlink to `shared/config/ghostty`: the tracked `config` gains `theme = noctalia`, and `themes/noctalia` appears as an untracked, generated file that changes with the palette. That config is shared with macOS, where no such theme exists unless the file is committed. How to handle this in the repo (commit, ignore, or stop linking the Ghostty config on Linux) is undecided.
- On the very first apply the `gtk3` hook failed with `GTK4 noctalia.css not found`, because one script serves both templates and ran before the GTK 4 file existed. A second `templates-apply` is clean. Script note: apply twice, or apply once and ignore that one warning.
- Without `adw-gtk-theme` the GTK script leaves `gtk-theme` at `Adwaita` and GTK 3 apps such as Thunar do not follow the palette properly.
- The `kitty` built-in template was left out because kitty is due for removal.
- How the result looks has not been judged by anyone but the owner; only file contents and the absence of errors were checked.

### 12. Theming: community templates (reviewed first), Starship excluded

The owner's instruction: "for starship use my config colors for everything else use theme color". So the community `starship` template stays off and the prompt keeps the Catppuccin Mocha palette in `shared/config/starship.toml`.

Community templates are third-party: enabling one downloads its files, including shell hooks that run as the user, from the public repository `github.com/noctalia-dev/community-templates`, identified by an md5 in `~/.local/state/noctalia/community-templates/catalog.json`. The setup plan's rule is "install no third-party plugins", so every script was read before enabling: downloaded as text from `raw.githubusercontent.com/noctalia-dev/community-templates/main/<template>/<file>`, md5 compared with the catalogue (all matched), and compared again byte for byte with what Noctalia downloaded (identical). That review covers the versions of 2026-11-22 only; whether Noctalia re-downloads changed scripts automatically was not verified.

```bash
nvim --headless "+Lazy! sync" +qa                   # LazyVim's first-run plugin install (32 plugins)
nvim --headless "+lua LazyVim.json.save()" +qa      # creates ~/.config/nvim/lazyvim.json, see below
noctalia msg config-set theme.templates.community_ids '["bat","fzf","lazygit","lazyvim","fastfetch","zed","thunar","claude-code"]'
noctalia msg templates-apply      # first run fails: the files are still downloading
sleep 20
noctalia msg templates-apply      # second run applies them
```

And in `shared/config/zsh/exports.zsh` (this repo), because nothing else loads the generated fzf colours:

```zsh
[[ -f ~/.config/fzf/themes/noctalia.sh ]] && source ~/.config/fzf/themes/noctalia.sh
```

| Template | Hook reviewed | Writes |
|---|---|---|
| `bat` | `apply.sh`: sets `--theme=noctalia`, runs `bat cache --build` | `~/.config/bat/config`, `themes/noctalia.tmTheme` |
| `fzf` | none | `~/.config/fzf/themes/noctalia.sh` (and `.fish`) |
| `lazygit` | `apply.sh`: rewrites the `gui.theme` block | `~/.config/lazygit/config.yml`, `themes/noctalia.yml` |
| `lazyvim` | `apply.sh`: creates a plugin spec, never overwrites one | `~/.config/nvim/colors/noctalia.lua`, `lua/plugins/noctalia.lua` |
| `fastfetch` | `apply.sh`: merges colour keys with `jq` | this repo: `shared/config/fastfetch/config.jsonc` (rewritten), `themes/noctalia.jsonc` |
| `thunar` | none | `~/.config/gtk-3.0/noctalia-extensions/` |
| `claude-code` | none | `~/.claude/themes/noctalia.json` |
| `zed` | none | `~/.config/zed/themes/noctalia.json`, once Zed has been started |

Things to know:

- **Order matters for LazyVim.** The template is gated on `~/.config/nvim/lazyvim.json`, which LazyVim only writes during an interactive start. Without it Noctalia skips the colourscheme file as "client not installed" but still runs the hook, which writes a plugin spec selecting `noctalia`; Neovim then falls back to `habamax` with an error. Creating the file first (the two `nvim --headless` lines) avoids that. Verified afterwards: a headless Neovim reports `colors_name = noctalia`.
- **Zed was skipped** for the same "client not installed" reason (`~/.config/zed` does not exist until Zed runs once). The template has no hook, so the theme also has to be selected in Zed's settings. Not done.
- **Claude Code:** the theme file is written; whether and how Claude Code picks up `~/.claude/themes/noctalia.json` was not verified.
- **The Fastfetch hook refuses a config with comments** (it needs strict JSON) and re-serialises the file with `jq`, so the tracked `config.jsonc` changed by 14 insertions and 4 deletions.
- **`chromium-based` was deliberately not enabled.** Its script is careful, but its method is to create, with root, a file in Chromium's managed-policy folder (`/etc/chromium/policies/managed/noctalia-color.json`) that the user then owns and can write. Any program running as the user could then set browser policies (force-installed extensions, proxy) that normally need root, and Chromium reports itself as managed. Pending the owner's decision.
- Uncommitted changes this step left in this repo: `shared/config/zsh/exports.zsh`, `shared/config/fastfetch/config.jsonc`, new `shared/config/fastfetch/themes/`.

### 13. Noctalia's recommended Hyprland rules

In `~/.config/hypr/hyprland.lua`, WINDOWS AND WORKSPACES section, from Noctalia's Hyprland documentation page:

```lua
-- Noctalia: Hyprland's layer animations glitch against the shell's own surfaces
-- (a panel tears when reopened while it is still closing), so they are switched
-- off for those surfaces only.
hl.layer_rule({
    name  = "noctalia-no-anim",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    no_anim = true,
})

-- Noctalia: its settings window floats at a fixed share of the monitor instead of tiling.
hl.window_rule({
    name  = "noctalia-settings-float",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = "monitor_w*0.5625 monitor_h*0.85",
})
```

The owner chose these two and declined the optional blur rule. `hyprctl configerrors` is empty after the edit; the visual effect was not observed by the person writing this. Note that Noctalia's `hyprland` theme template (step 11) also appended `require("noctalia").apply_theme()` at the end of this file, so the tracked copy for the script must include that line and `~/.config/hypr/noctalia.lua` must exist before Hyprland loads it.

### 14. Monitor brightness over DDC/CI

```bash
sudo pacman -S --needed ddcutil                         # 3.0.2-1, pulls in i2c-tools
noctalia msg config-set brightness.enable_ddcutil true   # off by default; needs the shell running
# restart noctalia so it probes the monitor
```

Why both: a desktop monitor has no backlight device, so brightness goes over the monitor cable. `ddcutil` ships `/usr/lib/modules-load.d/ddcutil.conf` (loads `i2c-dev`) and `/usr/lib/udev/rules.d/60-ddcutil-i2c.rules` (gives the logged-in user access to `/dev/i2c-*`); on this machine both were already active right after the install, with no reboot. But Noctalia ignores `ddcutil` until `brightness.enable_ddcutil` is `true`; before that, `noctalia msg brightness-up` answers `error: brightness control unavailable`.

Verified: `ddcutil detect` finds the BenQ EW270Q on `/dev/i2c-6` (connector DP-3); after the setting and a restart Noctalia logs `found ddcutil display connector=DP-3 bus=6`, and `noctalia msg brightness-up` moved `ddcutil getvcp 10` from 0 to 5 (restored afterwards). The monitor reported brightness 0 of 100 at the time. DDC/CI must be enabled in the monitor's own menu for any of this to work.

### 25. The bar: a vertical strip on the right, like the owner's COSMIC panel

The owner's original wish was "a simple panel, somewhat like the COSMIC panel". The tracked COSMIC settings in `arch/cosmic/config/cosmic/com.system76.CosmicPanel.Panel/v1/` show what that meant: `anchor = Right`, size XS, `expand_to_edges = true`, `border_radius = 0`, `opacity = 1.0`, with workspaces and the app button at the top, the time in the centre and the status applets at the bottom. Noctalia's default is a floating island at the top, inset 100 px with rounded ends.

```bash
# shape and position
noctalia msg config-set bar.default.position '"right"'
noctalia msg config-set bar.default.margin_ends 0
noctalia msg config-set bar.default.radius 0                  # and radius_top_left, _top_right, _bottom_left, _bottom_right = 0
noctalia msg config-set bar.default.concave_edge_corners false
# size: icons about 18 px on a 42 px strip
noctalia msg config-set bar.default.scale 1.25
noctalia msg config-set bar.default.thickness 42
# contents: the default widget lists are kept; two rough spots fixed
noctalia msg config-set widget.network.show_label false       # was showing the device name, truncated to "enp"
noctalia msg config-set widget.media.hide_when_no_media true
noctalia msg config-set widget.media.hide_when_idle true
# clock: hours over minutes, then a smaller, dimmer weekday over day; full date on hover
noctalia msg config-set widget.clock.vertical_format '"{:%H}\n{:%M}"'
noctalia msg config-set widget.clock.tooltip_format '"{:%A, %d %B %Y}"'
noctalia msg config-set widget.clock-date.type '"clock"'
noctalia msg config-set widget.clock-date.vertical_format '"{:%a}\n{:%d}"'
noctalia msg config-set widget.clock-date.format '"{:%a %d}"'
noctalia msg config-set widget.clock-date.tooltip_format '"{:%A, %d %B %Y}"'
noctalia msg config-set widget.clock-date.font_scale 0.8
noctalia msg config-set widget.clock-date.color '"on_surface_variant"'
noctalia msg config-set bar.default.center '["clock","clock-date"]'
```

And in `~/.config/hypr/hyprland.lua`, five fixed workspaces, so the bar always lists 1 to 5:

```lua
for i = 1, 5 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end
```

Superseded on 2026-12-19 by step 40: with a second monitor, each workspace is bound to a screen (odd left, even right) and only 1 to 4 are persistent.

Choices the owner made: full-length square bar on the right (over keeping the island, or capsules); keep the default widgets and only fix the network label and idle media (over COSMIC's exact applet list or an icons-only strip); scale 1.25 at 42 px (over 1.15/38 and 1.5/50); time then weekday and day (over day and month, 12-hour, or time only); and five persistent workspaces.

Facts worth keeping:

- `bar.default` and `widget.<name>` entries merge with their defaults when one field is set, unlike `idle.behavior.<name>` (step 20). Checked by reading the widget lists back after the first change.
- A widget instance with its own settings is a `[widget.<name>]` table with a `type`; an unmatched name in a bar list is itself the type with defaults. There is no `date` widget in 5.6.0; a second `clock` instance does the job.
- The docs' workspace example hardcodes a monitor name; without `monitor` the rule still creates all five on a single-monitor machine (`hyprctl workspaces -j` shows `ispersistent` for 1 to 5).
- Widget reference used: `https://docs.noctalia.dev/noctalia/v5.6.0/bar/` and `.../bar/widgets/<name>/`.
- Each result was checked on a `grim` screenshot of the strip. A script should write these as one TOML block rather than twenty `config-set` calls.

### 26. Thunar's sidebar

Before: Places listed Computer, the home folder, Desktop, Recent, Trash and one bookmark (`code`); icons were 16 px in tight rows; the selected row was a solid pale-yellow block on which the home icon all but vanished; an empty image-preview box sat at the bottom. The owner chose a full tidy of contents and look.

```bash
# hide entries nobody clicks (hidden from the sidebar only; nothing is deleted)
xfconf-query -c thunar -p /hidden-bookmarks -n -a \
    -t string -s "computer:///" -t string -s "recent:///" -t string -s "network:///" -t string -s "file://$HOME/Desktop"
# bookmarks, in sidebar order
printf 'file://%s/Documents\nfile://%s/Downloads\nfile://%s/Pictures\nfile://%s/Videos\nfile://%s/Music\nfile://%s/code\n' \
    "$HOME" "$HOME" "$HOME" "$HOME" "$HOME" "$HOME" > ~/.config/gtk-3.0/bookmarks
# bigger icons, no empty preview box
xfconf-query -c thunar -p /shortcuts-icon-size -n -t string -s THUNAR_ICON_SIZE_24
xfconf-query -c thunar -p /last-image-preview-visible -n -t bool -s false
thunar -q      # restart so the CSS below is loaded
```

Appended to `~/.config/gtk-3.0/gtk.css`, after the `@import url("noctalia.css");` line that Noctalia's GTK template maintains:

```css
.thunar .sidebar treeview.view {
    -GtkTreeView-vertical-separator: 10;
}
.thunar .sidebar treeview.view:selected,
.thunar .sidebar treeview.view:selected:hover {
    background-color: alpha(@accent_bg_color, 0.18);
    color: @accent_color;
}
.thunar .sidebar treeview.view:selected label,
.thunar .sidebar treeview.view:selected:hover label {
    background-color: transparent;
    color: @accent_color;
}
.thunar .sidebar treeview.view:selected:backdrop,
.thunar .sidebar treeview.view:selected:backdrop label {
    background-color: alpha(@accent_bg_color, 0.10);
    color: @window_fg_color;
}
```

Why it is built this way:

- Noctalia's community `thunar` template hardcodes hex colours into `~/.config/gtk-3.0/noctalia-extensions/thunar.thunar.css` and regenerates that file, so edits there would be lost. Rules placed after the import in `gtk.css` win at equal specificity, and Noctalia's GTK hook leaves `gtk.css` alone as long as it still contains the import line.
- Only the named colours from `noctalia.css` (`@accent_bg_color`, `@accent_color`, `@window_fg_color`) are used, so the highlight follows palette changes.
- Setting names and values were read out of the Thunar binary (`hidden-bookmarks`, `shortcuts-icon-size`, `THUNAR_ICON_SIZE_24`, the `computer:///`, `recent:///`, `network:///` URIs), not guessed. `-GtkTreeView-vertical-separator` is a GTK 3 style property; it will not exist if Thunar moves to GTK 4.

Verified on a screenshot after restarting Thunar: the four entries are gone, the five folders appear above `code`, rows are roomier, and the selected row is a muted tint with accent-coloured text and a visible icon.

**The rest of the window**, the owner's choice of "modernise" over also switching to icon view:

```bash
xfconf-query -c thunar -p /last-menubar-visible -n -t bool -s false               # Ctrl+M shows it again; a menu button replaces it
xfconf-query -c thunar -p /last-location-bar -n -t string -s ThunarLocationButtons   # clickable path buttons, not a typed field
xfconf-query -c thunar -p /misc-highlighting-enabled -n -t bool -s false           # required for the CSS below, see the gotcha
thunar -q
```

Appended to the same block in `~/.config/gtk-3.0/gtk.css`:

```css
.thunar .standard-view exo-icon-view:selected:not(.rubberband),
.thunar .standard-view treeview.view:selected:not(.rubberband),
.thunar .standard-view .view:selected:not(.rubberband),
.thunar .standard-view exo-icon-view:selected:hover:not(.rubberband),
.thunar .standard-view treeview.view:selected:hover:not(.rubberband),
.thunar .standard-view .view:selected:hover:not(.rubberband) {
    background-color: alpha(@accent_bg_color, 0.18);
    color: @accent_color;
}
```

Gotcha that cost a round trip: with Thunar's file-highlighting feature on (`misc-highlighting-enabled`, the default since 4.18), Thunar paints selected rows in the file list itself, with the theme's solid selection colour, and ignores the CSS background while still honouring the CSS text colour. The first attempt therefore produced accent-yellow text on a solid accent-yellow row: an invisible file name. Turning the feature off hands the row back to CSS. The cost is losing per-file custom highlight colours from the right-click menu.

How this was verified without a person clicking: `dbus-send --session --dest=org.xfce.FileManager /org/xfce/FileManager org.xfce.FileManager.DisplayFolderAndSelect string:"file://$HOME" string:"code" string:"" string:""` selects a file in a Thunar window (issued a second time, once the window had finished loading), and single pixels captured with `grim -g "x,y 1x1" -t ppm -` showed the selected row at RGB 61,60,68 against 21,22,46 for an unselected one. A typed path field in an earlier screenshot was only the edit mode, entered while the owner was using the window.

**Path bar buttons** got the same tint afterwards. Two sets of rules were needed in `gtk.css`, because the theme styles the checked button twice: once through `window.thunar toolbar#location-toolbar > toolitem > widget > widget.linked.path-bar > button:checked` (and the `button.toggle.path-bar-button:checked` variants), which reaches the home button, and once through `.thunar toolbar .path-bar button:checked`, `button.path-bar-button:checked` and `button.location-button:checked`, which is what the current folder's button matches. Overriding only the first left the current folder solid yellow. Both sets, with their `:hover`, `label` and `image` variants, now set `background-color: alpha(@accent_bg_color, 0.18)`, `border-color: alpha(@accent_bg_color, 0.35)` and `color: @accent_color`. The complete block is in `~/.config/gtk-3.0/gtk.css` (86 lines); copy it from there when writing the script rather than from the excerpts in this file.

Not changed: the file list's default view (details).

### 41. Ladybird on SUPER+B and as the default browser (2026-12-19)

The owner asked: "change super + B to ladybird and make it default browser". This replaces Ulaa in both roles (the default from step 15, the SUPER+B target from step 29). Ladybird was already installed by the apps component as a per-user Flatpak (`org.ladybird.Ladybird` 2026.51.1 from its publisher's remote, listed in `arch/packages/apps-flatpakref.txt`), so nothing was installed. Ulaa and Brave stay installed.

```bash
# arch/hyprland/config/hypr/hyprland.lua (linked into ~/.config/hypr; Hyprland reloads on save)
local browser     = "org.ladybird.Ladybird.desktop"   -- desktop entry id; Ladybird is a per-user Flatpak

xdg-settings set default-web-browser org.ladybird.Ladybird.desktop
```

- Ladybird's entry is in the per-user export directory, `~/.local/share/flatpak/exports/share/applications/org.ladybird.Ladybird.desktop`, not in `/var/lib/flatpak/exports/share` where Ulaa's is. The running session's `XDG_DATA_DIRS` (shell and `systemctl --user show-environment`) already lists both, so neither `uwsm app --` nor `xdg-settings` needed step 15's workaround. The entry declares `text/html`, `application/xhtml+xml` and the `http` and `https` schemes.
- `xdg-settings` rewrote the same five lines of `~/.config/mimeapps.list` it wrote for Ulaa: `text/html` and the `http`, `https`, `about` and `unknown` handlers.
- Script: `setup.sh` (`_install_hypr_default_apps`) sets Ladybird instead of Ulaa when its entry exists in the per-user export directory, and `install.sh`'s order comment names Ladybird.
- Verified: `hyprctl configerrors` empty after the save; `xdg-settings get default-web-browser` and `xdg-mime query default` for `text/html`, `application/xhtml+xml` and the `http`, `https`, `about` and `unknown` schemes all answer `org.ladybird.Ladybird.desktop`; `bash -n` passes on `setup.sh` and `install.sh`.
- Verified by the owner on 2026-12-20: SUPER+B opens Ladybird. Not verified: a link opened from another app (`xdg-open`) landing in Ladybird.
- To go back: `xdg-settings set default-web-browser com.ulaa.Ulaa.desktop` and the previous `browser` line from git.
- Committed as `83c205a` and pushed to `origin/noctalia-setup` at the owner's request. This record was committed after it, once scrubbed (see the Context block).

### 40. Two monitors side by side (2026-12-19)

A second BenQ EW270Q was added to the left of the first. Until this step the config assumed one monitor: the five persistent workspaces had no `monitor`, so all of them sat on whichever monitor came up first (DP-1); workspace 6 appeared on DP-3 only while it held a window; the SUPER+arrow edge walk (step 29) was fixed to 1-5; and DP-1 ran at its "preferred" 60 Hz because only DP-3 had a mode rule.

**Decisions the owner made, in order:**

1. The screens should feel side by side: "if i move any window to the right, it should go to that monitor". Offered first and not picked as such: 1-5 left and 6-10 right with plain workspace rules; per-monitor 1-5 written in Lua; the `hyprsplit` plugin, the usual community answer for per-monitor numbering (a hyprpm plugin with no ABI guarantee, rebuilt after every Hyprland update).
2. Odd workspaces on the left screen, even on the right ("keep 1,3 to monitor1 and 2,4 to monitor2"), extended to every number up to 10 so each SUPER+n has a fixed screen. Only 1-4 are persistent. Over: 5 and up opening on the focused screen, or keeping 5 pinned on the left.
3. At the outer edges of the desk the arrows stop. Over: stepping to that screen's next workspace, or wrapping round to the other screen.
4. The physical order matches Hyprland's: DP-1 left, DP-3 right. Positions are pinned, because `position = "auto"` follows connection order.
5. Monitors are matched by serial (`desc:`), over port names: with two identical models, a cable moved to another port would otherwise swap left and right silently. The two serials are now in the public repo, which the owner accepted.
6. Both run at 144 Hz, over leaving DP-1 at 60.
7. SUPER+Tab / SUPER+SHIFT+Tab / SUPER+scroll step through the focused screen's workspaces (`m+1` / `m-1`), over all workspaces in number order (`e+1` / `e-1`).

**In `hyprland.lua`** (the tracked file is current; this is the shape):

```lua
local leftScreen  = "desc:BNQ BenQ EW270Q X7T01266019"   -- DP-1 on 2026-12-19
local rightScreen = "desc:BNQ BenQ EW270Q X9T00756019"   -- DP-3 on 2026-12-19
hl.monitor({ output = leftScreen,  mode = "2560x1440@144", position = "0x0",    scale = 1 })
hl.monitor({ output = rightScreen, mode = "2560x1440@144", position = "2560x0", scale = 1 })

for i = 1, 10 do
    hl.workspace_rule({
        workspace  = tostring(i),
        monitor    = (i % 2 == 1) and leftScreen or rightScreen,
        persistent = i <= 4,
        default    = i <= 2,
    })
end
```

SUPER+left/right: the neighbouring tiled window on the same workspace if there is one; otherwise the screen beside (`screenBeside`: the nearest monitor by `x` on that side), landing on its window against the shared edge (`windowFacing`: closest to that edge, ties broken by vertical level with the current window), or on the screen itself when its workspace is empty; nothing at the outer edges. SUPER+SHIFT+left/right: swap with the neighbour, or `hl.dsp.window.move({ workspace = <the other screen's visible workspace> })`, then step the window towards the arrival edge while `hasNeighbour(arrivalSide)` holds. Step 29's loop stepped once per window and relied on extra steps at the edge doing nothing, which is no longer safe with a screen on that side.

**Found while building it:**

- Noctalia's workspaces widget shows only the workspaces of the monitor hosting the bar while its "Workspace Monitors" list is empty, the default (from that setting's description in `/usr/share/noctalia/assets/translations/en.json`). So no bar change was needed. Not yet seen on screen.
- `/usr/share/hypr/stubs/hl.meta.lua` holds the Lua API's type stubs: the fields of `hl.workspace_rule` and `hl.monitor` specs, and of monitor, workspace and window objects. `hl.get_active_monitor()` and `hl.get_monitors()` (`name`, `x`, `width`, `active_workspace`, ...) exist.
- `hyprctl repl` checks: `hl.dsp.focus({ monitor = "DP-3" })`, `hl.dsp.focus({ window = <window object> })`, `hl.dsp.focus({ workspace = "m+1" })` and `hl.dsp.window.move({ monitor = "DP-3" })` build; `hl.dsp.focus({ bogus_key = 1 })` returns nil. `hl.get_monitor("desc:BNQ BenQ EW270Q X9T00756019")` resolves to DP-3, and the same `desc:` strings work as `monitor` in workspace rules (`hyprctl workspacerules` shows them).
- Hyprland's own directional focus does cross screens, but in the one test (from fullscreen cs2 on DP-3, going left) it went to the left screen's last-used window, not the one against the shared edge; hence `windowFacing`. Not repeated from a tiled window.
- On reload, the empty persistent workspaces 2 and 4 moved from DP-1 to DP-3 by themselves, and 5 disappeared.
- That live focus test took focus away from a running game, and because the windows had changed since the last look, focusing back went elsewhere; `hl.dsp.focus({ monitor = "DP-3" })` restored it. Read `hyprctl clients -j` immediately before any live dispatch.

**Verified** after saving (Hyprland reloaded on its own): `hyprctl configerrors` empty; DP-1 2560x1440@144 at 0,0 and DP-3 2560x1440@144 at 2560,0, both scale 1; workspaces 1 and 3 on DP-1, 2 and 4 on DP-3, all persistent; 6 (cs2 and Steam) on DP-3; the fullscreen game kept focus through the reload. Committed as `a6dda53` and pushed to `origin/noctalia-setup` at the owner's request.

**Not verified:** every key in this step by press (arrows across screens, where a carried window lands, the outer-edge stop, Tab and scroll staying on one screen); that each bar shows only its own screen's workspaces; idle power and GPU memory clock with two screens at 144 Hz (NVIDIA cards often hold memory clocks high with several high-refresh screens); whether Noctalia's DDC brightness finds DP-1 too (step 14 saw only DP-3). The lock screen layout (step 31) is still DP-3 only, see "Not decided yet".

### 39. The setup script (2026-11-24)

**Decisions the owner made, in order:**

1. The new desktop replaces the old waybar/rofi one in `arch/hyprland`, keeping the installer's structure (menu, components, package lists, link helpers), over a sibling directory or one standalone replay script.
2. Noctalia's settings are a tracked file (step 38), over replayed `config-set` commands or a stripped copy of the state file.
3. Machine values are asked for at run time, each skippable: the local network range (firewall), the Steam library disk, the weather coordinates. Over an untracked values file or leaving them manual.
4. The script installs exactly what this machine has. Dropped from the lists: VS Code, IntelliJ IDEA, OpenCode, Thunderbird, OnlyOffice, DBeaver, Bazaar; also not in this menu: PostgreSQL, GNOME Disks, AppArmor.
5. Login-critical steps (login manager switch, PAM, fstab, resolv.conf, removals) are automated with guards and run late, over printing them as manual steps as the old installer did.
6. The old helper scripts and the Bibata cursor theme were deleted with the old config; `gum` is installed by the script for its menu; the work is committed to the local branch only.

**What exists now:**

| Path | Role |
|---|---|
| `arch/hyprland/install.sh` | entry point: menu (everything pre-selected), ordering |
| `arch/hyprland/setup.sh` | desktop: packages, config links, keyring, Thunar, default apps, launcher entries, date formats, and the steps that need the running shell |
| `arch/hyprland/login-screen.sh` | greetd + Noctalia greeter, PAM keyring lines, the switch away from SDDM |
| `arch/hyprland/profile-leftovers.sh` | reviewed removal of the installer profile's packages |
| `arch/components/{snapshots,steam,firewall,encrypted-dns}.sh` | new shared components; `firewall.sh` was `arch/hyprland/security.sh` minus AppArmor |
| `arch/components/{dev-tools,apps}.sh` | rewritten: rootless Docker; this machine's apps, Claude Code from Anthropic's installer, Ladybird from its own Flatpak source |
| `arch/hyprland/config/` | `hypr/hyprland.lua`, `noctalia/config.toml`, `uwsm/env`, `gtk-3.0/gtk.css` (all four linked into `~/.config`), `noctalia-greeter/greeter.toml` (copied to `/var/lib/noctalia-greeter/`, with a `[user]` table appended) |
| `arch/packages/*.txt` | lists rewritten to match the machine; `hyprland-profile-leftovers.txt` and `hyprland-kept-dependencies.txt` are the removal and keep lists |

Helper additions: `install_pkg` now also marks its packages explicitly installed (the `--needed` gotcha from step 9), `mark_explicit` and `remove_pkg_reviewed` in `arch/lib/pacman.sh`, `ask_value` in `shared/lib/prompt.sh`, `backup_root_file` in `shared/lib/backup.sh` (keeps `<file>.before-setup` once), and `install_mise_tools` takes an optional list file so Arch uses `arch/packages/mise-tools.txt` while macOS keeps the shared list.

**How it is meant to be run:** twice on a fresh machine. The first run, from the profile's default session, installs and links everything and switches the login manager for the next boot. After a reboot and Noctalia's first-start wizard, the second run does what needs the running shell (theme templates, weather location, greeter look) and removes the leftovers, including SDDM once greetd is the active login manager.

**Changes to the live machine made while building it:** `~/.config/hypr/hyprland.lua`, `~/.config/gtk-3.0/gtk.css` and `~/.config/uwsm/env` became links into the repo (the previous `hyprland.lua` is kept as `hyprland.lua.backup`). `hyprland.lua` got an honest header and a tolerant last block: `pcall(function() return require("noctalia") end)`, so a fresh install without the generated `noctalia.lua` gets an unthemed border, not a config error. The literal `require("noctalia")` must stay in the file, because the theme template's hook (`/usr/share/noctalia/assets/templates/hyprland/apply.sh`) appends its own loader when `grep -F` does not find it; the hook appends with `>>`, which keeps the symlink. Verified after `hyprctl reload`: no config errors, 102 binds, the same border colour, NumLock, gaps, five persistent workspaces and slide animation as before.

**Removed from the branch** (all still in git history on `master`): the old `config/hypr/*.conf` tree, `waybar`, `rofi`, `swaync`, the old uwsm session entry, `chromium-flags.conf`, `scripts/` (12 helpers), `themes/` (Bibata cursor), `arch/components/sddm-numlock.sh`, and the lists `hyprland-aur`, `hyprland-gnome-apps`, `hyprland-codecs`, `hyprland-cron`, `security-apparmor`. Earlier steps in this record that cite `config/hypr/hyprland/bindings/tiling.conf` or `envs.conf` refer to those removed files. `config/brave-flags.conf` (`--password-store=gnome`) is still there, unlinked, pending a decision.

**Browser password stores, checked read-only on 2026-11-24** (the owner uses the browsers' own password managers). Chromium-based browsers encrypt saved passwords with a key that is either kept in the keyring or, on desktops they do not recognise, a fixed built-in one. Found: the login keyring holds an entry labelled `Ulaa Safe Storage` (schema `chrome_libsecret_os_crypt_password_v2`), and Ulaa's Flatpak has `org.freedesktop.secrets=talk`, so Ulaa, the default browser, keeps its key in the keyring. Only entry labels and tags were read, no secret, and the password database itself was not inspected. Brave has never been started (no profile directory) and has no flags file, so nothing is stored yet; which store it would choose by itself under `XDG_CURRENT_DESKTOP=Hyprland` is not verified. The installed Brave binary contains the strings `gnome` and `basic` as store names; whether `--password-store=gnome` is still honoured is also not verified. 

Decision (2026-11-24): the owner chose to link the flags file before Brave's first start. While doing so the old value turned out to be dead: Chromium's `components/password_manager/core/browser/password_manager_switches.cc` (main branch, read that day) documents the switch as "Possible values are kwallet, kwallet5, kwallet6, gnome-libsecret, basic. Any other value will lead to Chrome detecting the best backend automatically", so `--password-store=gnome` is ignored without a warning. The file now says `--password-store=gnome-libsecret`, with the reasoning as comments (the `brave-bin` launcher skips comment lines), and is linked to `~/.config/brave-flags.conf` by `_install_hypr_keyring` in `setup.sh`. Checked: the launcher's own filter yields exactly that one flag. **Verified on 2026-11-24 at 14:19**, after the owner started Brave for the first time: its main process runs as `/opt/brave-bin/brave --password-store=gnome-libsecret`, and the login keyring gained an entry labelled `Brave Safe Storage` (tags `application brave`, schema `chrome_libsecret_os_crypt_password_v2`) created in the same minute as the profile. So Brave 1.100 honours the value and keeps its key in the keyring. Labels and tags were read with `busctl --user get-property org.freedesktop.secrets <item path> org.freedesktop.Secret.Item Label`; no secret was read. Also seen: Brave's window runs natively on Wayland (`xwayland: false`), which settles the "Brave on NVIDIA under Wayland has not been tested" note in step 15 as far as starting goes. Not established: whether Brave would have chosen the keyring without the flag; with the flag in place that no longer matters.

**Verified:** `bash -n` passes for every script including the COSMIC and KDE installers that share the components. A full dry run on this machine, with `sudo` and `paru` replaced by recorders and the git component deselected, went through all twelve parts and exited 0 with every step reporting "already done". The recorded privileged commands were: `pacman -Syu`, `pacman -S --needed` and `pacman -D --asexplicit` per list, the three `ufw` defaults and `systemctl enable --now ufw`, and one rewrite of `/var/lib/noctalia-greeter/greeter.toml`. Afterwards the default apps, Thunar settings, launcher overrides, Hyprland and Noctalia were unchanged.

**Menu ticks fixed (2026-12-25):** `gum` splits `--selected` at commas, so the seven entries whose labels contain one (the desktop itself among them) started unticked. `checkbox_menu` in `shared/lib/prompt.sh` escapes them. Checked with `gum` 2.0.2 by pressing only Enter: all 13 entries come back.

**Not verified, and it matters:**

- The script has never run with real `sudo`. On this machine the first real run will rewrite `greeter.toml` once (same settings, with comments).
- The fresh-install path has never run at all: every branch that installs, writes a system file, switches the login manager, mounts the disk, enables DNS or removes packages was only read, not executed. Untested assumptions include: Noctalia's first-start wizard leaving `config.toml`'s values in force; `noctalia-greeter-apply-appearance --setup-system` being needed and sufficient to create `/var/lib/noctalia-greeter`; `xfconf-query` working from the profile's default session; and the `[location]` check for the weather prompt.
- With the recorder, `sudo ufw status` returns nothing, so the firewall component took its "ask for a range" path; the "already allowed" path needs a real run.
- The git component (`install_git`) was left out of the dry run because it reads and writes `~/.ssh`.
- The COSMIC and KDE installers now get rootless Docker and the new app lists through the shared components; neither was run.
- `shared/packages/mise-tools.txt` (used by macOS) still lists Java 25, Node and Gradle and was left alone.

### 38. Noctalia's settings moved into a tracked file (supersedes the `config-set` commands in earlier steps)

Decided on 2026-11-24 as part of the setup-script work: the new desktop replaces the old waybar/rofi one in `arch/hyprland` (installer structure kept), and Noctalia's settings are kept as a file in the repo, not as replayed commands.

How Noctalia loads settings (from the help text in its binary, then confirmed on the running shell): every `*.toml` in `~/.config/noctalia/`, then `~/.local/state/noctalia/settings.toml` on top as overrides. The state file is where the Settings window and `noctalia msg config-set` save. Until this step the config directory was empty and everything lived in the state file.

What was done:

1. `arch/hyprland/config/noctalia/config.toml` was created from the state file minus its `[location]` table, with comments on why each group is set, and linked with the repo's `link_file` to `~/.config/noctalia/config.toml`.
2. The state file was backed up as `~/.local/state/noctalia/settings.toml.before-repo-config` and reduced to `config_version` plus `[location]` (the weather coordinates, which must not enter this public repo).
3. `noctalia msg config-reload`.

Verified: `noctalia config export full` (the merged, effective settings, 862 lines) was byte-identical before the change, after linking, and after emptying the state file; `noctalia config validate` passes for the repo directory alone and overall; no warnings in the shell log. Not tested: a cold start of the shell, as opposed to a reload.

Consequences for a script and for daily use:

- The script links one file before Noctalia first starts; none of the earlier steps' `config-set` commands are needed, and neither are their ordering traps. The earlier steps stay in this record as the history of why each value was chosen.
- `config-set` and the Settings window write only the keys that were set into the state file, even when the value equals the tracked one (tested with `brightness.enable_ddcutil`). Such a key then wins over the repo file on that machine. To make a change permanent: copy it into `config.toml` and delete it from the state file.
- The lock screen layout in `config.toml` is tied to output `DP-3` at 2560x1440.
- The weather coordinates are the one setting a script cannot take from the repo.

### 37. Encrypted DNS: systemd-resolved with DNS over TLS through Quad9

Before: `/etc/resolv.conf` was written by NetworkManager with the router (handed out by DHCP) as the only resolver, in plain text; `systemd-resolved` was disabled. The owner chose system-wide DNS over TLS through Quad9, over Cloudflare, browser-only secure DNS, or no change.

```bash
sudo mkdir -p /etc/systemd/resolved.conf.d
sudo tee /etc/systemd/resolved.conf.d/dns-over-tls.conf >/dev/null <<'CONF'
[Resolve]
DNS=9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 2620:fe::9#dns.quad9.net
DNSOverTLS=yes
Domains=~.
LLMNR=no
MulticastDNS=no
CONF
sudo systemctl enable --now systemd-resolved.service
sudo mv /etc/resolv.conf /etc/resolv.conf.before-resolved
sudo ln -sfn /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
sudo nmcli general reload            # NetworkManager picks up resolved without dropping the connection
```

Why each line: `DNSOverTLS=yes` is strict, with no fallback to plain text; the `#dns.quad9.net` suffix is the name the server's certificate is checked against; `Domains=~.` routes every lookup to these global servers instead of the per-link resolver from DHCP, which still appears under the wired link in `resolvectl status` but is not used; the backup is Quad9's own secondary address, so lookups stay with one provider; `LLMNR=no` and `MulticastDNS=no` keep the resolver from opening new network listeners (it listens on `127.0.0.53` and `127.0.0.54` only).

Verified: `resolvectl status` shows `+DNSOverTLS` and `Current DNS Server: 9.9.9.9#dns.quad9.net`; lookups report "acquired via local or encrypted transport"; `https://on.quad9.net/` answers "Yes, you ARE using quad9"; `ss` shows an established connection to `9.9.9.9:853` and none to the router's port 53; no errors in the resolver's journal; a lookup from inside a project's database container works (rootless Docker gives containers its own resolver at `127.0.0.11`, which forwards to the host).

Two things in `resolvectl status` that look wrong and are not: the `DNS Servers` list wraps over two lines, so a filter showing one line makes it seem only the IPv4 pair was taken up (all four are there); and `Fallback DNS Servers` lists the compiled-in Quad9, Cloudflare and Google addresses, which `resolved.conf(5)` says are "only used if no other DNS server information is known", so with `DNS=` set they never apply and `FallbackDNS=` was left alone.

To undo: delete the `.conf` file, `sudo systemctl disable --now systemd-resolved`, and move `/etc/resolv.conf.before-resolved` back. If Quad9 is ever unreachable, lookups fail until it returns; that is the price of the strict setting. Brave and Ulaa have their own secure-DNS settings, which are independent of this.

### 36. Environment for graphical apps: `~/.config/uwsm/env`

`shared/config/zsh/exports.zsh` only reaches terminals. Under uwsm, variables for every graphical app go in `~/.config/uwsm/env` (and `uwsm/env.d/*`), a POSIX shell file sourced when the session starts; it did not exist. The repo's old copy (`arch/hyprland/config/uwsm/env`) set `TERMINAL`, `BROWSER=brave` and `EDITOR=code`, none of which is right any more, so a new file was written instead of linking that one:

```sh
# OpenSSH agent run by systemd (ssh-agent.socket), so graphical apps such as
# Zed's git panel can use a key once it has been unlocked for the session.
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
```

The owner chose this over also installing a graphical passphrase prompt (`lxqt-openssh-askpass`; no askpass program is installed). Consequence: a graphical app can use the key only after the first `git` or `ssh` in a terminal has unlocked it for that login. For the running session the same value was set with `systemctl --user set-environment`; the file itself takes effect at the next login. Checked: `sh -n` passes, the socket exists, `man uwsm` lists `uwsm/env`. Not verified: Zed pushing over SSH.

### 35. Daily work tools: Zed's config and Java

**Zed.** Zed had only its untouched default `settings.json` and no keymap. The repo's own method (`arch/components/apps.sh`) links the tracked files, run here with the repo's helper in bash:

```bash
bash -c 'cd ~/code/personal && source shared/lib/log.sh && source shared/lib/backup.sh \
  && link_file "$PWD/shared/config/zed/settings.jsonc" "$HOME/.config/zed/settings.json" \
  && link_file "$PWD/shared/config/zed/keymap.jsonc"   "$HOME/.config/zed/keymap.json"'
```

Zed's default file is kept as `~/.config/zed/settings.json.backup`. The theme line in `shared/config/zed/settings.jsonc` changed from `"One Dark"` to `"Noctalia Dark"`, the owner's choice over the transparent variant or keeping One Dark; that name is one of five in `~/.config/zed/themes/noctalia.json`, the file Noctalia's community `zed` template generates once Zed has been started (step 12). On macOS, where that theme does not exist, Zed falls back to its default. Not verified by opening Zed.

**Java.** What the projects need was checked before installing: only one project (a service) uses Gradle, it pins Java 21 (`JavaLanguageVersion.of(21)`) and ships a wrapper (Gradle 9.2.1); `package.json` asks for Node 24 or newer and the system `nodejs` is 26, which Zed and npm depend on. So `shared/packages/mise-tools.txt` (`java@temurin-25 node@lts gradle@latest`) does not fit this machine: wrong Java version for the one Java project, an unneeded Gradle, and a second Node in front of the system one. The owner chose Temurin 21 only:

```bash
~/.local/bin/mise use -g java@temurin-21      # writes ~/.config/mise/config.toml; no root
```

**Obsidian.** The vault is at `~/Documents/Obsidian`. The owner chose the official package over the verified Flatpak (`md.obsidian.Obsidian`, which the old install list used): `sudo pacman -S --needed obsidian` (1.15.1-1, with `electron43`, `minizip`, `libxslt`; 102 MiB). It starts through `/usr/bin/obsidian`, which runs `electron43` and reads extra flags from `~/.config/obsidian/user-flags.conf`. Not started or pointed at the vault yet.

Verified (Java): a new zsh finds `java` 21.0.13.1 under `~/.local/share/mise/installs/java/temurin-21` with `JAVA_HOME` set, and `./gradlew --version` in that project reports Gradle 9.2.1 with launcher and daemon JVM 21. No build was run. Script note: `mise-tools.txt` should list what the projects pin, not a blanket "latest".

### 34. Login screen: Noctalia's greeter on greetd (active since 2026-11-23)

Read this section to the end: it was written as the work progressed, from "prepared but inactive", through two tests, to the switch and the first successful boot. The final state is: `greetd` enabled and running `noctalia-greeter`, `sddm` installed but disabled.

State at the start, 2026-11-23 00:15 IST: `greetd` and `noctalia-greeter` installed and configured, `greetd.service` disabled, `sddm.service` still enabled.

```bash
sudo pacman -S --needed greetd noctalia-greeter     # also greetd-agreety, wlroots0.20, libliftoff; creates user "greeter"

# greetd: run the greeter on console 1 (the content `noctalia-greeter-print-greetd-config` prints)
sudo cp -n /etc/greetd/config.toml /etc/greetd/config.toml.before-noctalia
printf '[terminal]\nvt = 1\n\n[default_session]\ncommand = "/usr/bin/noctalia-greeter-session"\nuser = "greeter"\n' | sudo tee /etc/greetd/config.toml

sudo noctalia-greeter-apply-appearance --setup-system        # initialises /var/lib/noctalia-greeter (greeter:greeter, 0750)

# admin settings, /var/lib/noctalia-greeter/greeter.toml (wins over synced values)
#   [session]  default = "Hyprland (uwsm-managed)"
#   [keyboard] numlock = true
#   [clock]    time_format = "{:%H:%M}", date_format = "%A, %d %B %Y"

# keyring unlock at login: the same three lines /etc/pam.d/sddm has, appended to /etc/pam.d/greetd
sudo cp -n /etc/pam.d/greetd /etc/pam.d/greetd.before-keyring
#   -auth       optional     pam_gnome_keyring.so
#   -password   optional     pam_gnome_keyring.so    use_authtok
#   -session    optional     pam_gnome_keyring.so    auto_start

noctalia msg greeter-sync      # copies wallpaper, palette and monitor layout to the greeter; asks for admin rights through polkit
```

Facts established:

- **uwsm:** the session entry `hyprland-uwsm.desktop` ("Hyprland (uwsm-managed)") has `Exec=uwsm start -e -D Hyprland hyprland.desktop`. SDDM runs that line today and the greeter runs the same line from the same file; `noctalia-greeter sessions` lists both Hyprland entries. Expected to work, not yet seen working.
- The package's `/usr/share/noctalia-greeter/setup_greetd_pam.sh` only adds a `pam_systemd.so` session line. On Arch that module is already in the include chain (`system-login`), so the script was not run.
- `noctalia msg greeter-sync` answered `unknown command` until Noctalia was restarted: the shell only registers the command if it finds the greeter at start-up, although `noctalia msg --help` always lists it.
- Maintenance, from the public GitHub API on 2026-11-23: repository `noctalia-dev/noctalia-greeter` created 2026-05-15, last push 2026-11-22, 23 commits in the previous 30 days, 34 contributors with one author far ahead (212 commits; the next has 21), 36 open and 64 closed issues, MIT. The Arch package (1.7.1-1, built 2026-11-20) is in `extra`. So: actively developed, six months old, largely one person's work. SDDM is a decade older and slower moving.
- The greeter runs on its own bundled wlroots compositor; its documentation says nothing about NVIDIA.

**Pre-test result (2026-11-23, 00:16 IST): it renders, with an NVIDIA driver warning.** The greeter was started on console 7 without touching the real services:

```bash
printf '[terminal]\nvt = 7\nswitch = false\n\n[default_session]\ncommand = "/usr/bin/noctalia-greeter-session"\nuser = "greeter"\n' | sudo tee /run/greetd-pretest.toml
sudo systemd-run --unit=greetd-pretest --collect -p RuntimeMaxSec=240 greetd --config /run/greetd-pretest.toml
# look with Ctrl+Alt+F7, return with Ctrl+Alt+F1; the unit stops itself after 4 minutes
```

The owner saw the login screen after 2 to 3 seconds, and switching back took about as long. The kernel log explains the delay: at the moment the greeter's compositor took over the display, `[drm:nv_drm_atomic_commit [nvidia_drm]] *ERROR* Flip event timeout on head 0`, followed three seconds later by a kernel `WARNING` in `__nv_drm_handle_flip_event` (`nv_flip == NULL`), and the greeter logged `failed to commit output DP-3` once. It was the only kernel warning of that boot; there were none in the hours of Hyprland use before it. The desktop was unaffected afterwards. Unknown: whether the same happens at a cold boot, where no other compositor is handing the display over. Also logged, harmless: `gkr-pam: couldn't unlock the login keyring` for the `greeter` user's own session, because the keyring lines apply to it too.

**Control test, suggested by the owner (00:21 IST): the same switch with SDDM's own greeter.** SDDM can open its login screen on a new console while the session keeps running:

```bash
dbus-send --system --print-reply --dest=org.freedesktop.DisplayManager \
    /org/freedesktop/DisplayManager/Seat0 org.freedesktop.DisplayManager.Seat.SwitchToGreeter
```

| | Noctalia greeter (00:16-00:21) | SDDM greeter (00:21 onward) |
|---|---|---|
| Delay the owner saw, each way | 2 to 3 s | "a few seconds, similar" |
| `Flip event timeout` in the kernel log | 1 | 0 |
| Kernel `WARNING` in `nvidia_drm` | 1 | 0 |
| Any `nvidia-drm` kernel line | 8 | 0 |

Two conclusions, one of which corrects what was first assumed:

- **The delay is not the greeter's fault.** It is the same with SDDM and without any driver error, so it belongs to switching between two graphical consoles on this hardware. It says nothing about boot, where there is no switch. The earlier reading, that the flip timeout was the delay, was wrong.
- **The driver warning is specific to the greeter's compositor taking over the display.** It did not occur with SDDM. Caveat: SDDM's greeter runs on the X server (`DisplayServer=x11`) and Noctalia's on its own Wayland compositor (wlroots 0.20), so this compares two display paths, not just two greeters; the warning may belong to "a second Wayland compositor on NVIDIA" in general. In the one test it had no visible consequence.

Side effects of the tests that last until the next boot: SDDM keeps an idle greeter session on tty3, and logind may still list the ended test's `greeter` session on tty7.

**Switched for the next boot (2026-11-23, about 00:26 IST)**, the owner's choice after the control test: `sudo systemctl disable sddm && sudo systemctl enable greetd`, both without `--now`, so the running session was untouched. `/etc/systemd/system/display-manager.service` now points at `greetd.service`. `sddm` is still installed and configured as the fallback. Status as of this writing: the reboot and first login through the greeter have NOT happened yet. After that login, check: `journalctl -b -k | grep -c 'Flip event timeout'`, `journalctl -b -u greetd`, the keyring (`busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/collection/login org.freedesktop.Secret.Collection Locked`), NumLock, and that the session is the uwsm one (`systemctl --user is-active wayland-wm@hyprland.desktop.service`). Remove `sddm` only after that passes; if it fails, use the recovery commands below and remove the greeter.

**First real boot through the greeter: passed (booted 2026-11-23 00:27 IST).** Checked two minutes after login:

- `greetd` active and enabled, `sddm` inactive and disabled; the session's logind `Service` is `greetd`, type `wayland`, on console 1.
- The session is the uwsm one: `wayland-wm@hyprland.desktop.service` and `wayland-session@hyprland.desktop.target` are active.
- **Kernel log clean:** 0 `Flip event timeout`, 0 `WARNING`, 0 NVIDIA errors, taint 12288 (out-of-tree and unsigned module only, no warning flag). So the driver warning seen in the pre-test did not occur at a cold boot; it belonged to taking the display over from a running Hyprland.
- Keyring: greetd's journal shows `gkr-pam: stashed password to try later in open session` and then `gkr-pam: unlocked login keyring`; the `login` collection reports `Locked = false`. The earlier `couldn't unlock the login keyring` line is the `greeter` user's own session and is harmless.
- NumLock LED on. `$SHELL` zsh, `LC_TIME=en_GB.UTF-8` (date prints `23/11/26`), Flatpak in `XDG_DATA_DIRS`, Docker and ssh-agent sockets present, `~/games` mounted, `ufw`, `power-profiles-daemon` and `upower` active, no failed units, Hyprland with 0 config errors, 102 binds and five persistent workspaces, Noctalia started by the autostart hook with its polkit agent, both idle behaviours and DDC brightness registered and no warnings.
- Boot took 25.2 s in total, 3.5 s of it in userspace.

**SDDM was then removed**, the owner's choice over keeping it as a disabled fallback for a few weeks:

```bash
sudo pacman -Rns sddm           # also xorg-server, xorg-xauth, libxmu, xf86-input-libinput; 9.7 MiB
sudo rm -f /etc/sddm.conf.d/numlock.conf && sudo rmdir /etc/sddm.conf.d    # the drop-in from step 33, now unread
```

`xorg-xwayland` stays (X11 apps such as Steam use it), there are no orphans, and `display-manager.service` still points at `greetd.service`. Left behind and harmless: the `sddm` system user and `/var/lib/sddm`.

**Default user**, added afterwards at the owner's choice so the greeter opens at the password step on this single-user machine: a `[user]` section with `default = "ankit"` appended to `/var/lib/noctalia-greeter/greeter.toml` (backup beside it as `greeter.toml.before-default-user`). The file now holds `[session] default`, `[keyboard] numlock`, `[clock]` formats and `[user] default`. Takes effect at the next login; not yet seen.

**Readability fix (2026-11-23, evening).** After a day of use the owner reported that the date on the login screen was hard to read "due to text and background color". Cause: the greeter's clock defaults to `position = "above-panel"`, which on this wallpaper is on top of the pale moon; its date line is 14 px in a light colour; and the greeter's wallpaper `blur` and `tint` default to 0.0. The shell sync copies the wallpaper, palette and monitor layout but not the lock screen's blur and tint, so the login screen showed the wallpaper sharp and bright while the lock screen showed it blurred and darkened. The greeter has no setting for the clock's text colour. The owner chose to make it match the lock screen; `greeter.toml` (backup `greeter.toml.before-look`) is now:

```toml
[session]
default = "Hyprland (uwsm-managed)"

[user]
default = "ankit"

[keyboard]
numlock = true

[appearance.wallpaper]
blur = 0.5        # the lock screen's blur_intensity
tint = 0.3        # the lock screen's tint_intensity; tint uses the scheme's surface colour

[clock]
position = "top-center"
time_format = "{:%H:%M}"
date_format = "%A, %d %B %Y"
time_font_size = 72
date_font_size = 22
```

The full list of keys is in the project's `examples/greeter.toml` (`https://raw.githubusercontent.com/noctalia-dev/noctalia-greeter/main/examples/greeter.toml`). The file is valid TOML (checked with Python's `tomllib`), but the result has not been seen: the login screen cannot be previewed or captured from inside a session. One assumption to confirm at the next login: that `[appearance.wallpaper]` here merges per key with the synced `path` and `fill_mode` in `sync.toml`, as the docs' "wins when the same value is set" suggests. If the wallpaper is missing and the background is a plain colour, add `path = "/var/lib/noctalia-greeter/wallpaper.png"` and `fill_mode = "crop"` to this section. Lesson for a script: set blur, tint and the clock position together with the lock screen settings, since the two screens are configured separately.

The owner looked after a logout and login on 2026-11-23 at 21:19 and reported "yes much better". Whether the wallpaper showed (the per-key merge assumption above) and whether the greeter opened at the password step were not explicitly confirmed.

**The NVIDIA driver warning recurs whenever the greeter's compositor starts on a display another compositor was just using.** Timeline of the boot of 2026-11-23 20:59, from `journalctl -b -k` and `journalctl -b -u greetd`:

| Time | Event | Flip timeout + kernel WARNING |
|---|---|---|
| 20:59:51 | cold boot, greeter starts | none |
| 21:05:05 | login | none |
| 21:12:52 | `noctalia-greeter-session --help` and `noctalia-greeter-compositor --help` run inside the session; neither treats `--help` as help, both start the compositor | yes |
| 21:19:06 | logout, greeter starts again | yes, at 21:19:10 |
| 21:19:26 | login | none |

Together with the pre-test (console switch into the greeter: yes) and the first boot (cold: none), the pattern is consistent: clean at cold boot, one `Flip event timeout on head 0` and one `WARNING` in `__nv_drm_handle_flip_event` each time the greeter's wlroots compositor takes over from, or starts beside, a running Hyprland. Observed effect: a pause of about three seconds before the login screen appears after a logout. No failure, no failed units, and the desktop is unaffected afterwards. Not tried: running the greeter's compositor with legacy modesetting (`WLR_DRM_NO_ATOMIC=1` in greetd's `command`), a common workaround for flip problems between wlroots and the NVIDIA driver; whether it helps here is unknown. Do not run the greeter's `-session` or `-compositor` binaries with `--help` again: they start for real.

Decision (2026-11-23): the owner chose to leave this alone and watch it, over trying the legacy-modesetting workaround or returning to SDDM. To re-check, after any update of `nvidia-open`, `nvidia-utils`, `noctalia-greeter` or `wlroots0.20`, log out and in once and compare `journalctl -b -k | grep -c 'Flip event timeout'` with the number of greeter starts in `journalctl -b -u greetd | grep -c 'session opened for user greeter'`. Expected today: one timeout per greeter start after the first. Anything beyond a short pause (a black screen, a greeter that does not appear, a failed login) is the point at which to try the workaround or reinstall SDDM.

**There is no second login manager any more.** If the greeter ever fails to appear, for example after an update: Ctrl+Alt+F3 for a text console, log in, and either start the desktop by hand with `uwsm start hyprland-uwsm.desktop`, or reinstall the old one with `sudo pacman -S sddm && sudo systemctl disable --now greetd && sudo systemctl enable --now sddm`. The recovery commands written earlier in this section assumed SDDM was still installed and no longer apply as they stand.

What was planned before the switch, kept for reference: a pre-test on a spare console (run `greetd` with a copy of the config that has `vt = 7` and `switch = false`, look with Ctrl+Alt+F7, return with Ctrl+Alt+F1); then `sudo systemctl disable sddm && sudo systemctl enable greetd` (no `--now`, which would kill the running session), reboot, log in; check the keyring is unlocked and NumLock is on; only then remove `sddm`. Recovery from a failed greeter, on a text console (Ctrl+Alt+F3): `sudo systemctl disable --now greetd && sudo systemctl enable --now sddm`.

To abandon instead: `sudo pacman -Rns greetd noctalia-greeter`; the two `.before-*` backups show the original files.

### 33. NumLock on at login and in the session

Superseded in part: SDDM was removed in step 34, and its drop-in below with it. NumLock at the login screen now comes from `[keyboard] numlock = true` in `/var/lib/noctalia-greeter/greeter.toml`. The Hyprland half still applies.

```bash
sudo mkdir -p /etc/sddm.conf.d
printf '[General]\nNumlock=on\n' | sudo tee /etc/sddm.conf.d/numlock.conf     # same as arch/components/sddm-numlock.sh
```

```lua
-- in the input block of ~/.config/hypr/hyprland.lua
numlock_by_default = true,
```

Two places because they are two programs: SDDM sets it on the login screen, Hyprland for the session that follows. `hyprctl getoption input:numlock_by_default` reports `true`; the SDDM half can only be confirmed at the next boot or logout. Not done, and deliberately manual per this repo's README: NumLock in the initramfs (the `numlock` mkinitcpio hook), which only matters when something is typed before the login screen, such as a disk passphrase; this machine has none. If the login manager is ever changed, the greeter needs its own setting (`[keyboard].numlock` for noctalia-greeter).

### 32. Steam, multilib, and the games SSD at ~/games

**The disk part is superseded (2026-12-25):** this SSD now holds `~/code` (step 42), so no disk is labelled `games` any more. The Steam component then lists the disks and asks for a UUID; press Enter to skip.

```bash
# the 250 GB SSD (ext4, label "games") mounted permanently at ~/games
mkdir -p ~/games
sudo cp -n /etc/fstab /etc/fstab.before-games
printf '\n# 250 GB SSD with the Steam library. nofail: boot continues if the disk is absent.\nUUID=03f37aab-a2c1-4fa2-b4b3-1c7b588f669a\t/home/ankit/games\text4\trw,noatime,nofail,x-systemd.device-timeout=10s\t0 2\n' | sudo tee -a /etc/fstab
sudo findmnt --verify && sudo systemctl daemon-reload && sudo mount /home/ankit/games

# multilib and Steam
sudo cp -n /etc/pacman.conf /etc/pacman.conf.before-multilib
sudo sed -i '/^#\[multilib\]$/,/^#Include = \/etc\/pacman.d\/mirrorlist$/ s/^#//' /etc/pacman.conf
sudo pacman -Syu --needed steam lib32-nvidia-utils
```

Why each detail:

- `nofail` and the 10 s device timeout: without them a missing or dead SSD drops the boot into an emergency shell.
- The UUID is this particular disk's; a script must look it up (`lsblk -no UUID /dev/disk/by-label/games`) instead of hardcoding it.
- The `sed` range uncomments exactly the two lines of `[multilib]` and leaves `[multilib-testing]` commented.
- `-Syu`, not `-Sy`: a new repository needs a database sync, and on Arch a sync without an upgrade risks a partial upgrade. A check against a temporary copy of the database (`fakeroot pacman -Sy --dbpath <tmp>` then `pacman -Qu --dbpath <tmp>`) showed 0 pending upgrades beforehand.
- `lib32-nvidia-utils` is named explicitly: Steam only requires "a 32-bit Vulkan driver", and with `--noconfirm` pacman would pick the first provider, which is not the NVIDIA one. Its version (620.73.04-1) must equal `nvidia-utils`.

Result: 83 packages, 247 MiB download; `steam` 1.0.0.87-3; `snap-pac` took pre and post snapshots. The SSD holds `~/games/SteamLibrary/steamapps`, owned by the user, and is nearly full (211 of 229 GB). Not done: Steam has not been started, and the library folder still has to be added inside Steam (Settings, Storage). Steam's launcher entry is visible in the Noctalia launcher.

### 31. Lock screen: clock and date, no weather row, no session buttons

The default lock screen is the blurred wallpaper with one login box: a hint, a weather row with forecast, the password field, and Log Out / Suspend / Reboot / Shut Down buttons. It had no clock, its weather row printed the location as raw coordinates (a side effect of setting the weather location by latitude and longitude in step 22), and the buttons let anyone at the locked screen shut the machine down. The owner chose a clock with date, no weather row and no session buttons.

Lock screen widgets live under `lockscreen_widgets` in Noctalia's settings and use the same widget types and `settings` keys as desktop widgets (documented at `https://docs.noctalia.dev/noctalia/v5.6.0/desktop/widgets/`; the lock screen itself is undocumented). The layout is only used when `lockscreen_widgets.enabled` is `true`; it is `false` by default.

```bash
L='lockscreen_widgets.widget."lockscreen-login-box@DP-3".settings'
T='lockscreen_widgets.widget."lockscreen-clock@DP-3"'
D='lockscreen_widgets.widget."lockscreen-date@DP-3"'
noctalia msg config-set "$L.show_weather" false
noctalia msg config-set "$L.show_session_buttons" false
# time: large, transparent, upper middle
noctalia msg config-set "$T.type" '"clock"';  noctalia msg config-set "$T.output" '"DP-3"'
noctalia msg config-set "$T.cx" 1280.0;       noctalia msg config-set "$T.cy" 170.0
noctalia msg config-set "$T.box_width" 560.0; noctalia msg config-set "$T.box_height" 190.0
noctalia msg config-set "$T.placement_width" 2560.0; noctalia msg config-set "$T.placement_height" 1440.0
noctalia msg config-set "$T.settings.format" '"{:%H:%M}"'
noctalia msg config-set "$T.settings.background" false
noctalia msg config-set "$T.settings.center_text" true
# date: a second clock widget in a smaller box beneath it (the clock type has no date option)
#   same keys with cy 300.0, box_height 56.0, format "{:%A, %d %B}"
noctalia msg config-set lockscreen_widgets.widget_order '["lockscreen-clock@DP-3","lockscreen-date@DP-3","lockscreen-login-box@DP-3"]'
noctalia msg config-set lockscreen_widgets.enabled true
noctalia msg config-set shell.show_location false     # hides location text and coordinates on all shell surfaces
```

Gotchas:

- **Widget ids contain `@`, so they must be quoted in the path**: `lockscreen_widgets.widget."lockscreen-clock@DP-3".type`. Unquoted, `config-set` fails with `expected '=', saw '@'`, although `config-get` accepts the unquoted form. The first attempt set `widget_order` and `enabled` (which have no `@`) while every widget field was rejected, leaving the lock screen pointing at a widget that did not exist until the commands were repeated with quotes. Set the widget entries first and `widget_order` last.
- Positions are in pixels of this 2560x1440 monitor and the ids name the output `DP-3`; both are machine-specific.
- `grim` can capture the lock screen while it is locked (it shows the lock surface), which is how the layout was checked; the person at the machine then has to unlock. The lock screen editor (`noctalia msg lockscreen-widgets-edit`) is not a substitute for checking: with a fullscreen window open it does not show, and a screenshot captures that window instead.

Verified by screenshot after the first pass: the clock appears, the weather row and buttons are gone. Verified by a second lock-and-screenshot on 2026-11-23 at 00:31: the time is large and transparent in the upper middle, `Monday, 23 November` sits beneath it, both clear of the wallpaper's artwork, and the login box shows only the hint, the media line and the password field. Still shown in the login box: a "Nothing Playing" line when no media is playing (`show_media`), which has no hide-when-idle option there.

### 30. Window look: thin secondary-colour border, small gaps, slight dimming

Before: a 2 px border in the solid accent colour (set by Noctalia's generated `~/.config/hypr/noctalia.lua`), 5 px gaps between windows, 20 px to the screen edges, rounding 10, no dimming. The owner chose "calm" over borderless, a thinner accent border, or no change.

In the `hl.config` block of `~/.config/hypr/hyprland.lua`:

```lua
general = {
    gaps_in  = 4,
    gaps_out = 8,
    border_size = 1,
    ...
},
decoration = {
    rounding     = 12,
    dim_inactive = true,
    dim_strength = 0.08,
    ...
},
```

And at the very end of the file, after the line Noctalia's theme template appended:

```lua
require("noctalia").apply_theme()

-- Must stay after apply_theme(), which paints the active border in the primary accent.
hl.config({
    general = {
        col = { active_border = require("noctalia").colors.secondary },
    },
})
```

`noctalia.lua` returns its palette as `colors = { primary, surface, on_surface, secondary, ... }`, so the override follows palette changes without editing the generated file.

Gotcha: after three saves in quick succession, `hyprctl getoption general:col.active_border` still showed the accent colour although the file was correct; Hyprland's automatic reload had fired before the last save landed. `hyprctl reload` re-read the file and the option became `ffb3b8ed`. When several edits are made in a row, finish with `hyprctl reload` before checking values.

Verified after the reload: `gaps_in 4`, `gaps_out 8`, `border_size 1`, `rounding 12`, `dim_inactive true`, `dim_strength 0.08`, active border `b3b8ed`; no config errors; 102 binds and five persistent workspaces still registered; and a half-scale screenshot showing two tiled windows with thin borders and small gaps.

### 29. Window and workspace keys, ported from the owner's old keymap

The owner asked for the window and workspace shortcuts from the keymaps tracked in this repo. Two sources exist and they agree where they overlap: `arch/hyprland/config/hypr/hyprland/bindings/tiling.conf` (hyprlang syntax) and the COSMIC shortcuts in `arch/cosmic/config/cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom` (SUPER+W closes; SUPER+Q and SUPER+T are explicitly disabled there). `tiling.conf` was ported to the Lua API in `~/.config/hypr/hyprland.lua`.

| Keys | Action | Lua |
|---|---|---|
| SUPER+W | close window | `hl.dsp.window.close()` |
| SUPER+T | float/tile | `hl.dsp.window.float({ action = "toggle" })` |
| SUPER+F | fullscreen | `hl.dsp.window.fullscreen({ mode = "fullscreen" })` |
| SUPER+arrows / +SHIFT | focus / swap with neighbour | `hl.dsp.focus({ direction = d })`, `hl.dsp.window.swap({ direction = d })` |
| SUPER+minus, equal / +SHIFT | resize width / height by 100 px | `hl.dsp.window.resize({ x = -100, y = 0, relative = true })` |
| SUPER+1..0 / +SHIFT / +SHIFT+ALT | switch / move and follow / move silently | `hl.dsp.focus({ workspace = i })`, `hl.dsp.window.move({ workspace = i })`, `...({ workspace = i, follow = false })` |
| SUPER+Tab / +SHIFT / +CTRL | next / previous / last-used workspace | `hl.dsp.focus({ workspace = "e+1" })`, `"e-1"`, `"previous"` |
| SUPER+S / SUPER+ALT+S | scratchpad / send window to it | `hl.dsp.workspace.toggle_special("scratchpad")`, `hl.dsp.window.move({ workspace = "special:scratchpad", follow = false })` |
| SUPER+G / SUPER+ALT+G | toggle group / leave group | `hl.dsp.group.toggle()`, `hl.dsp.window.move({ out_of_group = true })` |
| SUPER+ALT+arrows | join the group in that direction; left/right also step within a group | `hl.dsp.window.move({ into_group = d })`, `hl.dsp.group.prev()` / `next()` |
| SUPER+ALT+Tab / +SHIFT, SUPER+ALT+scroll | next / previous window in group | `hl.dsp.group.next()`, `hl.dsp.group.prev()` |
| SUPER+ALT+1..5 | nth window in group | `hl.dsp.group.active({ index = i })` |
| CTRL+ALT+Delete | SIGKILL every window's process | `hl.dsp.exec_cmd("hyprctl clients -j \| jq -r '.[].pid' \| xargs -r kill -9")` |

Removed installer defaults: SUPER+C (close) and SUPER+V (float), replaced by SUPER+W and SUPER+T; SUPER+SHIFT+S (send to scratchpad), replaced by SUPER+ALT+S; the special workspace is named `scratchpad`, not `magic`. Kept: SUPER+P pseudo, SUPER+J toggle split, SUPER+M exit, mouse drag and resize, SUPER+scroll.

Not ported: ALT+Tab stays on Noctalia's window switcher (the old keymap cycled windows there); moving a workspace to another monitor (one monitor here, argument format unverified); the old launcher, copy/paste and media keys, which are not window management (undecided, see below).

How the translation was verified, since the Hyprland wiki leaves gaps:

- `hyprctl repl '<lua>'` evaluates Lua in the running compositor and prints the result. Listing `pairs(hl.dsp)` gives the authoritative set of dispatchers for the installed version.
- Building a dispatcher with valid arguments returns userdata; with an invalid value (`mode = "bogus"`, `direction = "sideways"`) it returns nil, without an error. Every expression in the table was checked this way before going into the config.
- After the edit: `hyprctl configerrors` empty, 97 binds registered, and the only key bound twice is SUPER+ALT+left/right, on purpose.
- Not verified: behaviour. Nobody has pressed these keys yet. In particular, that `follow = false` and `"previous"` do what the old `movetoworkspacesilent` and `workspace, previous` did is inferred from the names, and the index base of `group.active` is not documented.

**Left and right continue past the edge of the workspace**, at the owner's request ("move to right workspace in super + right arrow if there is no app on the right, same for super shift arrow keys"). Hyprland has no option for this, so SUPER+left/right and SUPER+SHIFT+left/right are bound to Lua functions:

```lua
local firstWorkspace, lastWorkspace = 1, 5

local function hasNeighbour(dir)          -- a tiled window entirely to that side of the active one?
    local win = hl.get_active_window()
    if not win then return false end
    for _, other in ipairs(hl.get_workspace_windows(hl.get_active_workspace())) do
        if other.address ~= win.address and not other.floating then
            if dir == "right" and other.at.x >= win.at.x + win.size.x then return true end
            if dir == "left"  and other.at.x + other.size.x <= win.at.x then return true end
        end
    end
    return false
end

local function adjacentWorkspace(dir)     -- nil at either end and on special workspaces
    local id = hl.get_active_workspace().id + (dir == "right" and 1 or -1)
    if id < firstWorkspace or id > lastWorkspace then return nil end
    return id
end
```

SUPER+arrow focuses the neighbour if there is one, otherwise `hl.dispatch(hl.dsp.focus({ workspace = id }))`; SUPER+SHIFT+arrow swaps with the neighbour, otherwise `hl.dispatch(hl.dsp.window.move({ workspace = id }))`. Up and down keep the plain focus and swap dispatchers. It stops at workspaces 1 and 5 instead of wrapping.

What made this possible, found with `hyprctl repl`: `hl.bind` accepts a function as its second argument; inside it, dispatchers must be wrapped in `hl.dispatch(...)`, and the effect is visible on the next line; `hl.get_active_window()` returns an object with `address`, `at = {x, y}`, `size = {x, y}`, `floating`, `workspace`, `class`, `title`, `pid`; `hl.get_active_workspace()` has `id` and `name`; `hl.get_workspace_windows(ws)` returns an array. Verified: no config errors, the four keys show as function binds in `hyprctl binds`, and a dry run of the logic on a one-window workspace 2 predicts workspace 3 for right and 1 for left. Not verified by key press.

Two refinements the owner asked for right after ("add animations when the workspace is getting changed, also if a window is getting moved to the right workspace it will be the left most window there and vice versa, it feels natural"):

```lua
-- workspaces slide horizontally instead of the installer's quick cross-fade
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 4, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4, bezier = "easeOutQuint", style = "slide" })
```

```lua
-- in the SUPER + SHIFT + left/right function, after carrying the window across:
hl.dispatch(hl.dsp.window.move({ workspace = id }))
local arrivalSide = (dir == "right") and "left" or "right"
for _ = 1, #hl.get_workspace_windows(hl.get_active_workspace()) do
    hl.dispatch(hl.dsp.window.move({ direction = arrivalSide }))
end
```

The slide direction was Claude's pick to match the left/right keys; a slide with fade (`slidefade`) or a vertical slide (`slidevert`, matching the bar's top-to-bottom workspace list) are the alternatives and the owner had not yet commented. `hyprctl animations -j` confirms the three leaves at speed 4, `easeOutQuint`, `slide`. The arrival-side loop rests on an assumption that was not tested with real windows: that in the dwindle layout, moving a window in one direction once per window on the workspace always reaches that edge, and that further moves at the edge are no-ops on a single monitor. Superseded on 2026-12-19 by step 40: with two monitors the left/right keys cross screens instead of walking workspaces, the arrival loop stops as soon as no window remains on the arrival side (a step past the edge could carry the window back across), and SUPER+Tab / scroll use `m+1` / `m-1`.

The owner also reported that "some shortcuts are still not working" without naming them; the session journal shows no failed launches, so which ones is an open question.

**App keys and universal copy/paste/cut** were ported next, at the owner's choice; the COSMIC volume and brightness keys on SUPER+F5/F6/F7 were explicitly left out.

```lua
local terminal    = "ghostty"
local fileManager = "thunar"
local browser     = "com.ulaa.Ulaa.desktop"   -- desktop entry id; Ulaa is a Flatpak
local editor      = "dev.zed.Zed.desktop"

local launch = "uwsm app -- "                  -- takes a command or a desktop entry id
hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd(launch .. terminal))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(launch .. browser))
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd(launch .. editor))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.exec_cmd(launch .. fileManager))

hl.bind(mainMod .. " + C", hl.dsp.send_shortcut({ mods = "CTRL",  key = "Insert" }))
hl.bind(mainMod .. " + V", hl.dsp.send_shortcut({ mods = "SHIFT", key = "Insert" }))
hl.bind(mainMod .. " + X", hl.dsp.send_shortcut({ mods = "CTRL",  key = "X" }))
```

SUPER+Q (terminal) and the old SUPER+E (file manager) are gone; SUPER+E now opens Zed. `hyprctl configerrors` is empty and 102 binds are registered.

**Copy/paste is unverified.** `send_shortcut` accepts any `mods` text when the dispatcher is built (even a nonsense modifier returns userdata), so the build-time check used for the other keys says nothing here. An automated end-to-end test was attempted and done badly: a throwaway Ghostty window was meant to receive Shift+Insert, but it never took focus, and the keystroke went to the owner's browser instead. Lesson for any future test: pass `window = ...` to `send_shortcut` and never rely on focus on a machine someone is using. The owner then tested by hand and reported on 2026-11-23: "super c v is working". So `mods = "CTRL"` / `mods = "SHIFT"` with `key = "Insert"` is the right form. SUPER+X (cut) was not separately confirmed.

### 28. Day-first dates, and no exchange-rate fetch

The installer left the system on `en_US.UTF-8` for everything, so dates read month first (`11/22/2026`) and locale-following apps use a 12-hour clock. The owner chose British English for dates and times only, over Singapore English (four-digit year, weeks start Sunday) and Indian English (12-hour clock), because the bar is on a 24-hour clock.

```bash
sudo sed -i 's/^#\s*en_GB.UTF-8 UTF-8/en_GB.UTF-8 UTF-8/' /etc/locale.gen
sudo locale-gen
echo 'LC_TIME=en_GB.UTF-8' | sudo tee -a /etc/locale.conf      # LANG stays en_US.UTF-8; takes effect at the next login
noctalia msg config-set shell.date_format '"%A, %d %B %Y"'       # was "%A, %x"
noctalia msg config-set shell.launcher.fetch_exchange_rates false
```

Under `en_GB`: short date `22/11/26`, time `23:27:24`, weeks start on Monday. The two-digit year is that locale's weak point, which is why the control centre's date line is set explicitly; it now reads `Sunday, 22 November 2026` (checked on a screenshot). `fetch_exchange_rates` was the launcher calculator's network lookup of currency rates, the one launcher feature that went online; it is off at the owner's choice.

### 27. Launcher: hide entries that are not apps you start by name

Noctalia's launcher has no ignore list for applications (`shell.launcher` only has `pinned` and a panel ignore list), so entries are hidden the XDG way: a per-user copy of the entry in `~/.local/share/applications/` with `NoDisplay=true`. The app stays installed, keeps its file associations and its place in other apps' menus; deleting the copy restores the entry.

```bash
for id in thunar-settings thunar-volman-settings system-config-printer cups thunar-bulk-rename \
          uuctl xfce4-about lstopo qv4l2 qvidcap btop htop nvim vim; do
    awk 'BEGIN{done=0} /^NoDisplay=/{next} {print} /^\[Desktop Entry\]$/ && !done {print "NoDisplay=true"; done=1}' \
        "/usr/share/applications/$id.desktop" > "$HOME/.local/share/applications/$id.desktop"
done
```

The owner chose to hide all fourteen: four settings pages (Thunar Preferences, Removable Drives and Media, Print Settings, Manage Printing), six helper tools (Bulk Rename, uuctl, About Xfce, Hardware Locality lstopo, two Qt V4L2 utilities) and four terminal programs (btop++, Htop, Neovim, Vim). Left visible: Brave, Ulaa, LocalSend, Ghostty, Zed, Thunar File Manager, Image Viewer, Document Viewer, mpv Media Player, File Roller, Passwords and Keys, Noctalia.

Things to know: the copies are snapshots, so a package update that changes an entry's `Exec` line is not picked up by a hidden copy (harmless while hidden, relevant if un-hidden by editing rather than deleting). The list depends on what is installed; a script should skip ids whose system file does not exist. Noctalia picked the overrides up without a restart: opening the launcher with `noctalia msg panel-open launcher btop` no longer lists btop++.

Also seen, not changed: `shell.launcher.fetch_exchange_rates = true`, which means the launcher's calculator fetches currency rates from the network; and the control centre shows the date month-first (`11/22/2026`), which follows the system locale.

### 24. Editor, SSH agent, and the git/SSH key setup

The backup had no `secrets/` folder, so `~/.ssh` and the GitHub CLI login did not survive the reinstall, and all six repositories with a remote use `git@github.com`. Three things were settled before generating a new key.

**Default editor: Neovim.** The repo's configs pointed at VS Code, which is not installed, so `git commit` without `-m` failed. Changed in this repo: `EDITOR` and `VISUAL` in `shared/config/zsh/exports.zsh` (`code` to `nvim`), and `core.editor` in `shared/install-git.sh` (`code --wait` to `nvim`); applied to the live config with `git config --global core.editor nvim`. Zed stays the graphical editor and the default for text files.

**Passphrase with OpenSSH's own agent**, the owner's pick over storing the passphrase in the keyring (`gcr-ssh-agent`), no agent, or no passphrase. This follows the setup plan: SSH keys are high-value and stay out of the keyring.

```bash
systemctl --user enable --now ssh-agent.socket      # ships with openssh; socket at $XDG_RUNTIME_DIR/ssh-agent.socket
```

```zsh
# shared/config/zsh/exports.zsh
[[ -S "${XDG_RUNTIME_DIR:-}/ssh-agent.socket" ]] && export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
```

The passphrase is typed once per login, on first use (`AddKeysToAgent yes` in `~/.ssh/config`, which `install-git.sh` writes). Limit: only terminals get `SSH_AUTH_SOCK` this way. Graphical apps started from the launcher (Zed's git panel, for example) do not see it, and no `ssh-askpass` program is set up for them. Undecided.

**Bug fixed in `shared/install-git.sh`:** it started a new `ssh-agent` whenever `ssh-add -l` returned non-zero, but that command returns 1 when an agent is reachable and merely empty. With the systemd agent running, the script would have started a second agent and loaded the key into it, out of reach of every shell. It now starts one only on exit status 2 (no agent reachable).

**The key itself is generated by the owner**, in a new terminal, because of the passphrase prompt and because the Claude Code settings deny it any read of `~/.ssh`:

```bash
bash -c 'cd ~/code/personal && source shared/lib/log.sh && source shared/lib/backup.sh && source shared/install-git.sh && install_git'
```

That sets the git identity and aliases, links the global gitignore and commit template, creates `~/.ssh/id_ed25519` with a passphrase, writes `~/.ssh/config`, adds the key to the agent and prints the public key, which then has to be added at `https://github.com/settings/keys` and to `authorized_keys` on the production host.

Status on 2026-11-22: the owner ran it and added the key at GitHub. Checked afterwards: the systemd agent holds one ED25519 key and is the only `ssh-agent` process, `core.editor` is `nvim`, and both git links point into this repo. Not yet confirmed: an actual login to GitHub. A non-interactive test stopped at `Host key verification failed`, because github.com is not in `known_hosts` on a fresh machine; the owner has to run `ssh -T git@github.com` once and accept GitHub's host key (a script could pre-seed it from GitHub's published keys instead). The production host has not been given the new key.

**GitHub CLI**, at the owner's request: `sudo pacman -S --needed github-cli` (2.105.0-1, the package that provides `gh`). Signing in is interactive (`gh auth login`, protocol SSH, browser login) and was done by the owner.

Verified after the owner accepted GitHub's host key and signed in: `ssh -T git@github.com` in batch mode answers with the successful-authentication greeting; `gh auth status` shows the account logged in with the token stored in the keyring, git protocol `ssh`, scopes `admin:public_key`, `gist`, `read:org`, `repo`; and `git ls-remote origin` on this repo lists `master` and `bawandar/hyprland`.

### 23. Snapshots around updates

```bash
sudo pacman -S --needed snap-pac       # extra 3.0.1-3
```

What the installer had already set up: `snapper` 0.13.2 with configs `root` (`/`) and `home` (`/home`), `TIMELINE_CREATE="yes"` (hourly, keeping 10 hourly, 10 daily, 0 weekly, 10 monthly), `NUMBER_LIMIT="50"`, and `snapper-timeline.timer` and `snapper-cleanup.timer` enabled. What was missing for the plan's "one before every update": nothing snapshotted around pacman transactions. `snap-pac` adds the hooks `05-snap-pac-pre.hook`, `10-snap-pac-removal.hook` and `zz-snap-pac-post.hook`; `/etc/snap-pac.ini` is left at its defaults, which cover the `root` config only. `paru` goes through pacman, so AUR updates are covered too.

Verified: installing the package itself produced snapshot 4 of `root`, type `number`, description `snap-pac`, at 22:50:43, next to the hourly timeline snapshots of 20:00, 21:00 and 22:00 (`sudo snapper -c root list`).

Limits, so the snapshots are not over-trusted:

- They undo file changes (`snapper undochange <pre>..<post>`); they are not bootable entries. The bootloader is systemd-boot with a unified kernel image on the separate `/boot` partition, which is outside every snapshot, so a system that will not boot after an update needs a rescue USB, and rolling `/` back without the matching kernel image can itself break booting.
- Flatpak apps and runtimes live under `/var/lib/flatpak`, inside the `root` snapshots (about 4 GB).
- Rootless Docker's data would sit inside the hourly `home` snapshots; it was given its own subvolume instead (step 21).

### 22. Noctalia privacy settings and weather

The setup plan's privacy list is satisfied by Noctalia's defaults, which were checked rather than assumed: `telemetry_enabled = false` (the owner declined it in the wizard), `external_ip_enabled = false`, `location.auto_locate = false`. `offline_mode` stays `false` at the owner's choice, so weather and the catalogue checks keep working.

Weather was enabled but blank because no location was set. The owner chose to set it by coordinates instead of by name, because a place name is sent to Noctalia's own server for lookup:

```bash
noctalia msg config-set location.latitude  <one decimal place>
noctalia msg config-set location.longitude <one decimal place>
# location.address stays empty
```

The actual values are deliberately not recorded here; they are in `~/.local/state/noctalia/settings.toml` under `[location]`. Both keys are absent from `noctalia config export full` until set, and `config-get` reports `path not found` for them before that. A script should take them as input rather than hardcode them.

Verified: `~/.cache/noctalia/weather.json` was written with a current forecast, and after a shell restart the log shows `[weather] loaded cached weather data`. Not verifiable from the log: which hosts the weather request went to, because Noctalia does not log its weather requests; the only hosts it logs are the GitHub catalogue fetches. That the request goes to `api.open-meteo.com` rests on the URL template in the binary and on the address field being empty.

### 21. Rootless Docker

The owner's choice over Podman and over ordinary Docker with the `docker` group (membership of which is equivalent to root). Both of the owner's project stacks only need named volumes, one read-only bind mount and ports 80/443, so nothing in them requires a root daemon.

```bash
sudo pacman -S --needed docker docker-compose docker-buildx rootlesskit slirp4netns   # docker 1:29.10.0-1
# AUR, read first: fetches dockerd-rootless.sh and the setup tool from moby/moby at the version tag (sha256-pinned),
# installs user units docker.socket / docker.service and a sysctl file for unprivileged user namespaces
paru -S --needed docker-rootless-extras                                               # 29.10.0-1
printf 'net.ipv4.ip_unprivileged_port_start=80\n' | sudo tee /etc/sysctl.d/50-unprivileged-ports.conf
sudo sysctl --system
systemctl --user enable --now docker.socket
```

And in `shared/config/zsh/exports.zsh` (this repo):

```zsh
[[ -S "${XDG_RUNTIME_DIR:-}/docker.sock" ]] && export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/docker.sock"
```

Deliberately not done, and a script must not do them either: `systemctl enable docker.service` or `docker.socket` at system level, and `usermod -aG docker`. Note that `arch/components/dev-tools.sh` in this repo sets up ordinary root Docker and would need changing to match. `/etc/subuid` and `/etc/subgid` already had `ankit:100000:65536` from the installer.

Verified: `docker info` reports `rootless`, storage driver `overlayfs`, root dir `~/.local/share/docker`; `dockerd` runs as `ankit`; the system `docker.service` is inactive; `docker run --rm hello-world` printed its greeting; `docker compose` 5.8.0 and `buildx` 0.39.1 respond.

Known limits:

- `docker info` warns `No cpuset support` and `No io.weight / io.max support`: systemd delegates only `cpu memory pids` to the user session. Neither compose file sets CPU-set or I/O limits, so nothing is affected. Delegating more needs a drop-in for `user@.service`; not done.
- `net.ipv4.ip_unprivileged_port_start=80` lets any program running as any user listen on ports 80 and above, not just Docker. Acceptable on a single-user desktop behind a deny-incoming firewall, and those ports are not opened in `ufw`.
- Images and volumes now live in the home directory, under `~/.local/share/docker`.

**Docker's data folder is its own btrfs subvolume**, the owner's choice, so the hourly snapper snapshots of `/home` do not capture database files (snapshots stop at subvolume boundaries). Do this before Docker has any data:

```bash
systemctl --user stop docker.service docker.socket
btrfs subvolume create ~/.local/share/docker        # no root needed; the directory must not exist yet
chmod 710 ~/.local/share/docker
systemctl --user start docker.socket
stat -c %i ~/.local/share/docker                    # 256 means it is a subvolume root
```

On this machine Docker already held data, so it was emptied first (`docker compose down -v` for both stacks, `docker system prune -af --volumes`), the old directory renamed to `~/.local/share/docker.old`, the subvolume created in its place, and the databases restored again. Moving the data across was rejected: it would have meant copying files owned by container user ids, and overlay bookkeeping files, through a user namespace, when a clean restore takes five minutes. The emptied `docker.old` (600 KB) still has to be deleted by the owner: `rootlesskit rm -rf ~/.local/share/docker.old`.

**Database restore under rootless Docker** (the migration README's step 3), with the migration bundle's script unchanged:

```bash
udisksctl mount -b /dev/disk/by-label/500GBHDD
DOCKER_HOST=unix://$XDG_RUNTIME_DIR/docker.sock bash /run/media/ankit/500GBHDD/os-migration/restore.sh databases
```

It took 321 s the first time and 323 s the second, including pulling `postgres:17-alpine`, and leaves only the two project database containers running. Verified both times with identical results (table, index and size figures for both databases, left out of this public record), and one database's row count matched exactly the figure the migration README recorded from the source database. So `restore.sh`, written and tested against root Docker, works under rootless Docker as is. Not done: starting the sites themselves (api, web, caddy); the worker must stay off, per the migration README.

### 20. Idle lock, monitor off, and a lock key

Noctalia ships three idle behaviours, all disabled: lock at 600 s, screen off at 660 s, lock-and-suspend at 900 s. The owner chose lock and screen off at the default timings, no suspend (the computer keeps running background jobs, and suspend on NVIDIA under Wayland is untested), plus SUPER+L.

```bash
noctalia msg config-set idle.behavior.lock.action '"lock"'
noctalia msg config-set idle.behavior.lock.timeout 600
noctalia msg config-set idle.behavior.lock.enabled true
noctalia msg config-set idle.behavior.screen-off.action '"screen_off"'
noctalia msg config-set idle.behavior.screen-off.timeout 660
noctalia msg config-set idle.behavior.screen-off.enabled true
noctalia msg config-set idle.behavior.lock-and-suspend.action '"lock_and_suspend"'
noctalia msg config-set idle.behavior.lock-and-suspend.timeout 900
noctalia msg config-set idle.behavior.lock-and-suspend.enabled false
noctalia msg config-set idle.behavior_order '["lock","screen-off","lock-and-suspend"]'
```

```lua
hl.bind(mainMod .. " + L",        hl.dsp.exec_cmd(shell .. "session lock"))
```

Gotchas, both hit during the manual run:

- **An override replaces a whole behaviour entry; it is not merged with the default.** Setting only `idle.behavior.lock.enabled true` left `action = ""` and `timeout = 0.0`, removed `lock-and-suspend` from the list, and changed `behavior_order`. Noctalia then logs `idle behavior 'lock' disabled by zero timeout`, so nothing happens, silently. Every field that matters has to be set, which is why the block above is so long. For a script, writing these as a TOML block in a config file is simpler than ten `config-set` calls.
- **Text values need TOML quotes** on the command line: `'"lock"'`, not `lock` (`error: invalid TOML value ... could not determine value type`). Numbers, booleans and arrays are fine as shown.

Verified: the log shows `registered idle behavior 'lock' timeout=600s` and `'screen-off' timeout=660s` without a shell restart, `noctalia config validate` passes, and SUPER+L is registered in `hyprctl binds`. Not verified: nobody waited ten minutes, and the lock command was not run, to avoid locking the owner out mid-session. `lockscreen.lock_before_suspend` is `true` by default.

### 19. Firewall: default-deny inbound, LocalSend allowed from the home network

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from <home network range> to any port 53317 proto tcp comment "LocalSend transfers, home network only"
sudo ufw allow from <home network range> to any port 53317 proto udp comment "LocalSend discovery, home network only"
sudo ufw --force enable
```

`ufw` 0.36.2 came with the installer profile and was already active with deny-incoming and no rules; the first, second and last lines are there so a script reaches the same state on any install. The owner's condition was "file sharing should work like local send": LocalSend uses port 53317 for both discovery (UDP, multicast) and transfers (TCP), so those two rules open it to the home network only. `<home network range>` stands for this network's /24 range (the real addresses are left out of this public record; `sudo ufw status` shows the range in use); if the router's range changes the rules must be updated, and a script should derive the range instead of hardcoding it. LocalSend was then installed at the owner's choice from Flathub, the author's verified build, over the two community AUR packages: `flatpak install -y --noninteractive flathub org.localsend.localsend_app` (1.18.2). Its sandbox is tight: network, GPU, and `xdg-download` only, so received files land in `~/Downloads` and files to send are picked through the file dialog. No transfer has been tested, so the firewall rules are still unproven.

Why this install took about 25 minutes: LocalSend is built on Freedesktop runtime 26.08, while Ulaa uses 25.08, so nothing was shared and a second full runtime came down (platform 671 MB, two GL packages of 470 MB each, codecs). Flatpak storage is about 4 GB for two apps of 12 MB and 58 MB. The connection was also slow at the time, about 1 MiB/s to both an Arch mirror and Flathub's CDN, against roughly 8 MiB/s during the Ulaa install an hour earlier. Script note: run Flatpak installs last and unattended.

### 18. Viewers: Loupe, Papers, mpv

```bash
sudo pacman -S --needed loupe papers mpv        # 62 packages with dependencies; mpv brings ffmpeg back
xdg-mime default org.gnome.Loupe.desktop image/png image/jpeg image/gif image/webp image/svg+xml image/bmp image/tiff image/avif image/heic
xdg-mime default org.gnome.Papers.desktop application/pdf
xdg-mime default mpv.desktop video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg \
    audio/mpeg audio/flac audio/ogg audio/x-wav audio/mp4 audio/aac audio/opus
```

The setup plan's picks, chosen by the owner over the old GNOME set (Showtime, Amberol) and a keyboard-driven set (imv, zathura). Before this, images and PDFs opened in the Ulaa browser and video and audio had no handler. Verified with `xdg-mime query default` only; no file was actually opened.

### 17. Icon theme: Papirus, with folders recoloured to the palette

```bash
sudo pacman -S --needed papirus-icon-theme       # extra 20260801-1, 112 MiB
# add "papirus-icons" to theme.templates.community_ids (step 12's list), then templates-apply twice
```

The owner's pick over Tela Circle, Breeze and staying on Adwaita. The community `papirus-icons` template was reviewed like the others: its `apply.sh` sets `icon-theme` to `Papirus-Dark` or `Papirus-Light` via `gsettings` according to the palette's luminance, picks the Papirus folder colour nearest the accent, copies the three Papirus variants into `~/.local/share/icons` (453 MB there), and recolours that copy with the bundled `papirus-folders` script, which was compared byte for byte with `github.com/PapirusDevelopmentTeam/papirus-folders` master and is identical. No root, no network. Result on 2026-11-22: `icon-theme = Papirus-Dark`, folder colour `paleorange`. Whether Noctalia's own launcher uses the same icon theme was not checked.

### 16. Power profiles

```bash
sudo pacman -S --needed power-profiles-daemon          # 0.30-1
sudo systemctl enable --now power-profiles-daemon.service
```

This is what `arch/components/power-profiles.sh` already does, including its check that `tlp` is not enabled (it is not installed here). Verified: `powerprofilesctl list` shows performance, balanced and power-saver on the `intel_pstate` driver, and `noctalia msg power-set balanced` answers `ok` without a shell restart.

### 15. Browsers: Brave (AUR, via paru) and Ulaa (Flathub), Chromium removed

The owner's instruction: "remove chromium I will use brave and ulaa browser". Neither is in the official Arch repos. Chosen sources: Brave from the AUR package `brave-bin` (maintained by the AUR account `brave`, already on `arch/packages/apps-aur.txt`), Ulaa from Flathub (`com.ulaa.Ulaa`, verified as ulaa.com), following the setup plan's rule of few AUR packages and Flatpak for proprietary apps. The AUR also has a community `ulaa-browser` package (one maintainer, 6 votes), which was not used.

```bash
# Flatpak and Ulaa
sudo pacman -S --needed flatpak                       # Arch's package already configures the flathub remote system-wide
sudo pacman -D --asexplicit xdg-desktop-portal-gtk    # file picker for Flatpak apps; was only a dependency
flatpak install -y --noninteractive flathub com.ulaa.Ulaa     # 2.53.0; long download

# paru, built from source as ensure_paru in arch/lib/pacman.sh does, then Brave
git clone https://aur.archlinux.org/paru.git && (cd paru && makepkg -si)       # 2.2.1, compiles with cargo
paru -S --needed brave-bin                                                    # 1:1.100.58-1

# Chromium, only after Brave runs
sudo pacman -Rns chromium                             # chromium, simdutf, openh264, minizip: 452 MiB
```

How the manual run differed: `makepkg -si` and `paru` both call `sudo`, which the Claude Code session cannot answer, so both packages were built with plain `makepkg` in `~/.cache/aur-build/` and installed with `pkexec pacman -U <file>`. Both PKGBUILDs were read before building: `brave-bin` repackages Brave's official release zip from `github.com/brave/brave-browser` (sha256-pinned) into `/opt/brave-bin` with a launcher that reads `~/.config/brave-flags.conf`; `paru` builds the author's release tarball (sha256-pinned) with `cargo`.

Things to know:

- **Updates:** `pacman -Syu` does not update AUR packages. `paru -Syu` in a terminal updates the system and Brave together (the `update` function in `shared/config/zsh/functions.zsh` does this), and `flatpak update` updates Ulaa. Brave released four times in two weeks, and those are security updates.
- **Flatpak apps are invisible to the launcher until the next boot.** Their entries live in `/var/lib/flatpak/exports/share/applications`, which is only searched if `XDG_DATA_DIRS` lists it. Flatpak's generator (`/usr/lib/systemd/user-environment-generators/60-flatpak`) sets that when the systemd user manager starts, which happened before Flatpak was installed. Fixed for the running session with `systemctl --user set-environment "XDG_DATA_DIRS=<the generator's value>"` and a Noctalia restart. Script note: reboot after the script, as already noted for `$SHELL`.
- **Flatpak disk use:** 2.8 GB for one 12 MB app, because of the shared Freedesktop runtime and a 1 GB copy of the NVIDIA driver matching the host's (`org.freedesktop.Platform.GL.nvidia-620-73-04`). That extension has to be updated together with the host driver.
- **Ulaa's sandbox:** network, all devices, `xdg-download`, `xdg-music`, `xdg-pictures`, `xdg-videos`, `host-etc`, the keyring and notifications. Not the rest of the home directory.
- **Default browser: Ulaa**, the owner's choice over Brave (replaced by Ladybird on 2026-12-19, step 41). Set with `XDG_DATA_DIRS=<value including /var/lib/flatpak/exports/share> xdg-settings set default-web-browser com.ulaa.Ulaa.desktop`; the variable is only needed while the session predates the Flatpak install, because `xdg-settings` must be able to find the entry. It writes `text/html` and the `http`, `https`, `about` and `unknown` scheme handlers into `~/.config/mimeapps.list`. Verified: `xdg-open https://archlinux.org` opened the page in an Ulaa window.
- Leftover user files of the removed apps were deleted by the owner personally with `rm -rf ~/.config/chromium ~/.cache/chromium ~/.config/dolphinrc ~/.local/share/baloo ~/.local/share/dolphin` (423 MB). Claude Code could not do it: its settings deny `rm -rf` under the home directory, and the trash route was unsafe because `gio trash --empty` also empties the old trash on the 500GB disk. On a fresh install a script has nothing to delete here if it removes the packages before they are ever started.
- Noctalia's `chromium-based` theme template (step 12) would handle Brave the same risky way and stays off.
- Not verified: neither browser has been opened, and Brave on NVIDIA under Wayland has not been tested here.

## Package summary for the script

| Action | Packages |
|---|---|
| Install | the three terminal lists, `starship`, `noctalia`, `gnome-keyring`, `seahorse`, `upower`, `adw-gtk-theme`, `gvfs`, `thunar`, `thunar-volman`, `tumbler`, `thunar-archive-plugin`, `file-roller`, `7zip`, `unrar` |
| Install, continued | `snap-pac`, `ddcutil`, `power-profiles-daemon`, `papirus-icon-theme`, `loupe`, `papers`, `mpv`, `flatpak`; `docker`, `docker-compose`, `docker-buildx`, `rootlesskit`, `slirp4netns`; AUR: `paru` (from source), `brave-bin`, `docker-rootless-extras`; Flathub: `com.ulaa.Ulaa`, `org.localsend.localsend_app` |
| Mark explicit (before any removal) | `openssh`, `wl-clipboard`, `ripgrep`, `xdg-user-dirs`, `xdg-desktop-portal-gtk` |
| Remove | `dunst`, `hyprlauncher`, `wofi`, `network-manager-applet`, `polkit-kde-agent`, `dolphin`, `chromium`, `kitty`, `sddm` |
| Still installed from the profile, undecided | `cups` and the printing packages |

## Verified and not verified

Verified on the machine:

- An interactive zsh starts without errors and Starship initialises; `ghostty +validate-config` accepts the tracked config.
- Noctalia runs in its own unit, owns the notification service, and registered its polkit agent (log line plus two real `pkexec` prompts answered).
- `hyprctl configerrors` is empty after every config edit, and all new binds appear in `hyprctl binds`.
- After the removals: `ssh`, `scp`, `ssh-keygen`, `wl-copy` still exist and `pacman -Qtdq` reports no orphans.

Verified after a logout and login on 2026-11-22 (21:19 IST):

- Noctalia started from the `hyprland.start` hook, in its own scope (`app-Hyprland-noctalia-*.scope`), owns notifications, and registered its polkit agent.
- The keyring was created and unlocked by SDDM's PAM lines with no prompt: `~/.local/share/keyrings/login.keyring` exists, `gnome-keyring-daemon` holds `org.freedesktop.secrets`, the `login` collection reports `Locked = false`, and Noctalia's `secret-store` warning is gone.
- `xdg-user-dirs` created Desktop, Downloads, Music, Pictures, Public, Templates and Videos.
- Ghostty opens with zsh. No failed systemd units, system or user; no Hyprland config errors.
- SUPER+Escape opens the power menu (confirmed by the owner).

Found at that login:

- **`SHELL` is still `/usr/bin/bash` in the session environment** even though the login shell is zsh. The systemd user manager was started at boot, before `chsh`, and a quick logout does not restart it (it is given 10 seconds to linger). Ghostty starts zsh regardless, but programs that read `$SHELL` see bash until the next reboot. Script note: reboot after the script, do not just log out.
- **Noctalia logged three `upower` warnings at every start** (`GetDisplayDevice failed`, `EnumerateDevices failed`, `failed to enumerate keyboard backlights`) because `upower` was removed with Nautilus. Fixed at the owner's choice with `sudo pacman -S --needed upower` (explicit install, pulls in `libimobiledevice` and four small libraries); after a shell restart the log shows `upower connected (no system battery present)` and no warnings. Script note: install `upower` explicitly alongside `noctalia`.

Verified after a full reboot on 2026-11-22 (booted 22:40 IST), with steps 1-20 in place:

- `$SHELL` is `/usr/bin/zsh` in the session and in the systemd user manager, and `XDG_DATA_DIRS` includes Flatpak's export folders, so both hand-patches from before the reboot are no longer needed. The Ulaa and LocalSend launcher entries are present.
- Noctalia started from the autostart hook in its own scope and, per its log within 8 seconds of login: `upower connected`, both idle behaviours registered (lock 600 s, screen-off 660 s), the polkit agent registered, and `found ddcutil display connector=DP-3`. No warnings or errors since boot.
- `ufw`, `power-profiles-daemon` (balanced) and `upower` are active; the keyring is unlocked; no failed units, system or user; no Hyprland config errors.
- Theme and defaults survived: `adw-gtk3-dark`, `Papirus-Dark`, default browser Ulaa, folders in Thunar, images in Loupe, PDFs in Papers, video in mpv.
- Monitor brightness read 10 of 100, up from 0 before the reboot, so something (presumably the owner, with the keys or the slider) changed it through the new path.

Not verified:

- Of the new keybinds only SUPER+Escape has been confirmed by the owner. Ghostty is in use (the post-login session ran inside it), but how it was opened was not stated. The rest are registered, not tested.
- Thunar's window, thumbnails and drive mounting have not been observed.
(The "Verified and not verified" list above was written after step 8 and is superseded by the verification notes inside each later step.)

## Not decided yet

Rewritten on 2026-11-23 from a fresh check of the machine, in the order of impact proposed to the owner. Each is a choice for the owner, to be made one at a time. The setup script is last at the owner's request.

1. **Backups of work that exists nowhere else.** Deferred by the owner on 2026-11-23 ("avoid 1 for now"); still open. Five repositories under `~/code` have no remote at all, another has 2 unpushed commits, and one project worktree has uncommitted changes (names left out of this public record; checking each repository under `~/code` for a remote and for unpushed or uncommitted work finds them). Their only other copy is the migration bundle of 2026-11-21 on the 500GB disk, whose `backup.sh` refuses to run on a different installation by design. On 2026-11-23 the same applied to this record, the `noctalia-setup` branch and the configs that were untracked then (`~/.config/hypr/hyprland.lua`, Noctalia's `settings.toml`, `~/.config/gtk-3.0/gtk.css`, the greeter's `greeter.toml`).
2. **The new SSH key on the production host.** Only the owner can do this; until then production is unreachable from this machine.
3. ~~Daily work tools.~~ Done on 2026-11-24, see step 35 (Zed config and theme, Temurin 21, Obsidian).
4. ~~A password manager.~~ Dropped by the owner on 2026-11-23: "I use password manager from browser".
5. ~~The SSH agent for graphical apps.~~ Done on 2026-11-24, see step 36.
6. ~~NVIDIA and Wayland environment variables under uwsm~~ Settled on 2026-11-24: none are set, at the owner's choice. Reasons: the Hyprland wiki's NVIDIA page (as summarised by a fetch on that date, not read verbatim) no longer lists any variables and only says to use the official driver with the open kernel modules; Ghostty and Ulaa already run natively on Wayland (`hyprctl clients -j` shows `xwayland: false`); nothing is misbehaving; and the old list in `arch/hyprland/config/hypr/hyprland/envs.conf` contains entries that would break things now, such as `QT_STYLE_OVERRIDE=kvantum` with no kvantum installed. Per the wiki's uwsm page, if a variable is ever needed, theming, NVIDIA and toolkit variables go in `~/.config/uwsm/env`, and `HYPR*` / `AQ_*` variables in `~/.config/uwsm/env-hyprland`, not in `hyprland.lua`. Hardware video decoding in a browser (VA-API through the installed `libva-nvidia-driver`) was offered as an optional experiment and declined.
7. ~~Printing.~~ Settled on 2026-11-24: the owner does not print from this machine, so the installer profile's printing stack was removed: `sudo systemctl disable --now cups.service cups.socket cups.path`, then `sudo pacman -Rns cups cups-pk-helper system-config-printer` (nine packages with `cups-filters`, `libcupsfilters`, `libppd`, `pdfio`, `python-pycups`, `python-cairo`; 27.6 MiB), and the two launcher overrides from step 27 for `cups.desktop` and `system-config-printer.desktop` were deleted. `cups` had been listening on localhost port 631 only, with 0 printers and 0 jobs. `libcups` (needed by GTK and Qt for print dialogs) remains. `ghostscript`, also from the profile and then required by nothing, was removed next at the owner's choice, keeping `poppler-data` (character tables Papers uses for East Asian PDFs, installed only as ghostscript's dependency): `sudo pacman -D --asexplicit poppler-data`, then `sudo pacman -Rns ghostscript` (six packages with `jbig2dec`, `ijs`, `libpaper`, `libidn`, `libxt`; 44.4 MiB). For a script: add `cups`, `cups-pk-helper`, `system-config-printer` and `ghostscript` to the removal list, `poppler-data` to the mark-explicit list, and drop the two ids from the launcher-override loop.
8. ~~Encrypted DNS.~~ Done on 2026-11-24, see step 37.
9. ~~Thunar extras.~~ Settled on 2026-11-24: the owner chose video thumbnails only. `sudo pacman -S --needed ffmpegthumbnailer` (2.3.1-1, one package); tumbler's plugin `/usr/lib/tumbler-1/plugins/tumbler-ffmpeg-thumbnailer.so` then resolves all its libraries and is not disabled in `/etc/xdg/tumbler/tumbler.rc`. Not verified on a real video: `~/Videos` is empty. Declined: `gvfs-mtp` (Android over USB; LocalSend covers phone transfers) and `gvfs-smb` (network shares; seven packages including the Samba client, and no share is in use). Not offered: `gvfs-afc`, `gvfs-gphoto2`, `libgsf`, `libgepub`, `libopenraw`, `catfish`.
10. **Secure Boot** (disabled). Deferred by the owner on 2026-11-23. The most effort for the least gain on a machine without disk encryption.
11. ~~The setup script.~~ Written on 2026-11-24, see step 39. Still open under it: a real run on this machine (the owner's, since it needs `sudo` in a terminal); a test of the fresh-install path, for example in a virtual machine; and the browser password-store question behind `config/brave-flags.conf`. The generated Ghostty and Fastfetch theme files were committed earlier on the local branch and are left as they are.
12. **The lock screen on the left monitor.** Added 2026-12-19. The tracked lock screen layout (step 31) has clock and date widgets for DP-3 only. Noctalia's state file has meanwhile gained a login box on DP-1 (`lockscreen-login-box@DP-1`, seen in `noctalia config export full`), which is not in the tracked `config.toml`. Open: lay out the left screen's lock screen and copy it into `config.toml`, or leave it as it is.

Settled and no longer open: the login manager (step 34), leftover files of removed apps, portals, snapshots around updates (step 23), the firewall (step 19), Steam's library folder (already added by the owner), and the `chromium-based` theme template (stays off, step 12).

Known and accepted: the NVIDIA flip timeout when the greeter starts after a logout (step 34).
