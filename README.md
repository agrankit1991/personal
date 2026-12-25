# personal-script

Personal Arch Linux (COSMIC / KDE Plasma / Hyprland) and macOS setup automation.

Every OS/desktop gets **one TUI install script**. Each presents a checkbox
menu (via [`gum`](https://github.com/charmbracelet/gum), falling back to
plain `y/n` prompts if `gum` isn't installed) of installable components. Only
the script's own desktop setup (plus, on Arch, disk utility support and the
code disk) is pre-selected — everything else is opt-in, so running the KDE script only
installs KDE Plasma unless you ask for more.

## Structure

```
shared/           # Single source of truth for everything cross-platform
  lib/             # log.sh, prompt.sh (checkbox menu), backup.sh, sudo.sh, packages.sh
  config/          # zsh, Starship, Ghostty, fastfetch, git templates
  ide/             # Java code-style XMLs (Eclipse, IntelliJ)
  packages/        # Package lists that are identical on pacman and Homebrew
  install-*.sh     # dotfiles, git, oh-my-zsh, mise, starship, lazyvim installers

arch/              # Arch Linux
  lib/pacman.sh     # pacman / paru (AUR) / flatpak wrappers
  lib/fstab.sh      # guarded /etc/fstab entries for data disks
  packages/         # Arch-specific package/AUR/flatpak lists (see below)
  components/       # code-disk, terminal, dev-tools, postgres, apps, disk-utility,
                     # power-profiles, snapshots, steam, firewall, encrypted-dns
  ARCH_INSTALL.md   # base Arch install (disk partitioning, bootloader, BTRFS) —
                     # reference only, deliberately NOT a script (see below)
  hyprland/         # Hyprland + Noctalia desktop: install.sh, setup.sh,
                     # login-screen.sh, profile-leftovers.sh, config/ (hypr,
                     # noctalia, noctalia-greeter, uwsm, gtk-3.0)
  cosmic/           # COSMIC desktop: install.sh, setup.sh, capture-config.sh,
                     # config/ (tracked COSMIC settings, fuzzel, systemd unit),
                     # scripts/ (clipboard-history picker)
  kde/              # KDE Plasma desktop: install.sh, setup.sh

macos/             # macOS
  lib/brew.sh       # Homebrew wrapper (+ Xcode CLT / Homebrew bootstrap)
  packages/         # macOS-specific formula/cask lists
  components/       # terminal, dev-tools, postgres, apps
  install.sh
```

### Package lists

Every package/app/cask name lives as plain text under a `packages/`
directory — one name per line, blank lines and full-line `#` comments
ignored — instead of inline in a script, so the actual install list is easy
to scan and edit without reading bash:

- `shared/packages/` — names identical on both pacman and Homebrew (most of
  the terminal CLI tool list, mise's Java/Node/Gradle versions).
- `arch/packages/*.txt` — Arch/AUR/flatpak-specific lists, one file per
  component (`terminal-extra.txt`, `hyprland-base.txt`, `kde-media.txt`, ...).
- `macos/packages/*.txt` — Homebrew formula/cask lists.

`shared/lib/packages.sh`'s `read_package_list <file>` loads one of these
into the array `PACKAGE_LIST` for a component script to pass straight to
`install_pkg`/`install_aur`/`install_cask`.

## Usage

```bash
# Arch — pick your desktop:
./arch/hyprland/install.sh
./arch/cosmic/install.sh
./arch/kde/install.sh

# macOS:
./macos/install.sh
```

Each script asks for `sudo` once up front (cached for the run). On Arch,
`paru` (the AUR helper) is always bootstrapped unconditionally right after —
every component may need an AUR package, so it isn't gated behind any menu
selection. It's built from the **source** `paru` AUR package rather than
`paru-bin`/`paru-bin-debug`, whose prebuilt binaries have proven unreliable
here; that costs a few minutes of Rust compile time on a fresh machine.
The script then asks which components to install. Every step is
safe to re-run: config files are only touched if they aren't already in
place (and the *first* pre-existing file is backed up to `<name>.backup` —
later re-runs won't clobber that backup with something we installed
ourselves), and system changes such as the login manager's config or an
`/etc/fstab` entry are only written when they are not already there, after
the original file has been kept once as `<name>.before-setup`.

### A disk of its own for `~/code`

Projects can live on a separate disk, so that reinstalling the system leaves
them alone. The disk is recognised by its file system label, `code`; keep it
out of the Arch installer's disk selection. This repo is on it as well
(`~/code/personal`), so on the fresh system mount it once by hand and start
the installer from there:

```bash
mkdir -p ~/code
sudo mount /dev/disk/by-label/code ~/code
~/code/personal/arch/<desktop>/install.sh     # hyprland or cosmic
```

The installer's first step, **Code disk**, then makes the mount permanent.

To prepare a new disk (this erases the partition):
`sudo mkfs.ext4 -L code -E root_owner=$(id -u):$(id -g) /dev/<partition>`.

Two limits: snapper's snapshots of `/home` do not reach into another disk,
and one disk is not a backup.

### Config files are symlinked

Configs are **symlinked** out of this repo rather than copied into place, so
editing one here takes effect immediately with no re-run of the installer,
and a change made on a whim is already tracked instead of waiting to be
copied back by hand. `shared/lib/backup.sh` has both flavours —
`link_file`/`link_dir` and `install_file`/`install_dir` — and everything uses
the linking pair except where noted below.

Two consequences worth knowing:

- The links hold **absolute paths**, so the repo is expected to stay where it
  was first cloned. Move it and every link dangles at once.
- The repo is **live**. A `git checkout` of an older commit, a rebase, or a
  `git clean` changes your running config the moment it touches the file —
  which for something like `hypr/` means a half-finished edit is in effect as
  soon as you save it.

Two things are still copied. **COSMIC's config dirs** (`arch/cosmic/`) are
rewritten continuously by the desktop itself; linking them would keep the
repo permanently dirty with churn and leave `capture-config.sh` — the script
that pulls UI changes back in — copying files onto themselves. The
**cliphist systemd unit** is copied because `systemctl enable` reads a
symlinked unit file as an alias of its target rather than as the unit itself.

The editor settings (`shared/config/{zed,vscode}/settings.jsonc`; VS Code's
on macOS only, since the Arch lists no longer install it) *are* linked,
which is a deliberate trade: Zed and VS Code write these files back
when you change a setting in their UI, so linking means the change lands in
the repo instead of being lost on the next install — but the editor, not you,
owns the formatting of whatever it rewrites. Check `git diff` before
committing rather than assuming the comment blocks came through intact.

### Components (per script)

- **Code disk** *(Hyprland and COSMIC installers, on by default)* - mounts
  the disk labelled `code` at `~/code` through `/etc/fstab`, with `nofail` so
  that a missing disk does not stop the boot. Does nothing on a machine
  without such a disk, and leaves a `~/code` that already holds files alone.
- **Terminal environment** — zsh + Oh My Zsh (+ 4 plugins), Starship prompt,
  modern CLI tools (ripgrep, fd, bat, eza, zoxide, fzf, btop, ...), Ghostty
  (the terminal emulator the shared `config/ghostty` dotfile configures —
  a pacman package on Arch, a cask on macOS), Neovim + LazyVim, mise,
  JetBrains Mono Nerd Font.
- **Dev tools** - on Arch: rootless Docker (a user service, no `docker`
  group, data in its own btrfs subvolume), the GitHub CLI, and the
  toolchains in `arch/packages/mise-tools.txt`. On macOS: Docker plus
  mise-managed Java/Node/Gradle from `shared/packages/mise-tools.txt`.
- **PostgreSQL** *(optional, off by default)* — a local dev Postgres
  instance with a throwaway `dev`/`dev` role and database.
- **GUI apps** - on Arch, exactly what the lists under `arch/packages/apps*`
  name: Zed and Obsidian (pacman), Brave (AUR), Ulaa and LocalSend
  (Flathub), Ladybird (its publisher's own Flatpak source), and Claude Code
  from Anthropic's installer. macOS has its own cask lists.
- **Git/SSH configuration** — identity, aliases, global excludes/commit
  template, and an ed25519 SSH key for GitHub (skips key generation if one
  already exists).
- **Disk utility** *(COSMIC and KDE installers, on by default)* — GNOME Disks
  plus FAT32 (`dosfstools`) and NTFS (`ntfs-3g`) support.
- **Power profiles** *(Arch only, on by default)* — `power-profiles-daemon`,
  enabled as a service, so the desktop's Performance / Balanced / Power
  Saver switcher (and `powerprofilesctl`) works. Warns instead of acting if
  `tlp` is enabled, since the two conflict and picking between them is a
  real choice.
- **Desktop setup** *(on by default)* — see below.

### Hyprland desktop setup

Hyprland started through uwsm, with the Noctalia shell providing the bar,
launcher, notifications, lock screen and polkit agent. It replaces the
waybar + rofi + swaync desktop this folder used to build (still in git
history). Starting point: Arch installed with archinstall's Hyprland profile.

The installer's menu has everything pre-selected and is meant to be **run
twice on a fresh machine**: once from the profile's default session, then,
after a reboot and Noctalia's first-start wizard, once more from inside the
new desktop. The second run does what needs the running shell (theme
templates, weather location, the login screen's look) and removes the
profile's leftover packages. Further runs change nothing.

What its Hyprland-specific parts do:

- **Desktop** (`setup.sh`) - packages, the keyring and OpenSSH's agent,
  Thunar with its preferences, viewers (Loupe, Papers, mpv) and default
  apps, hidden launcher entries, day-first date formats. Links five tracked
  files into `~/.config`: `hypr/hyprland.lua` (keybinds, rules, look),
  `noctalia/config.toml` (every shell setting), `uwsm/env`,
  `gtk-3.0/gtk.css` and `brave-flags.conf` (Brave keeps its encryption key
  in the keyring, which Chromium does not do by itself under Hyprland).
- **Login screen** (`login-screen.sh`) - greetd running Noctalia's greeter
  instead of SDDM. It edits `/etc/pam.d/greetd` and switches the login
  manager, so it checks that the greeter is completely in place first,
  switches for the next boot only, and leaves SDDM installed as a fallback
  until the machine has booted through greetd once. Recovery steps are at
  the top of the script.
- **Leftovers** (`profile-leftovers.sh`) - removes what the profile installs
  and this desktop replaces (dunst, wofi, hyprlauncher, kitty, Dolphin,
  Chromium, the print service, later SDDM). The complete removal list is
  shown first and needs a confirmation.

Shared components the same menu offers: **Snapshots** (snap-pac),
**Steam** (multilib, NVIDIA's 32-bit libraries, the library disk in
`/etc/fstab` with `nofail`), **Firewall** (ufw, deny incoming, LocalSend
allowed from the local network) and **Encrypted DNS** (systemd-resolved,
Quad9 over TLS, undone automatically if a test lookup fails).

Three values are asked for at run time because they belong to one machine
and not in a public repo: the local network range, the Steam library disk,
and the weather coordinates. Each can be skipped.

Noctalia loads `~/.config/noctalia/*.toml` and then applies
`~/.local/state/noctalia/settings.toml` on top. A change made in its
Settings window is saved to that state file, so it wins on that machine but
is not in the repo until it is copied into `config/noctalia/config.toml`.

Why each choice was made, including the dead ends, is recorded in
`arch/hyprland/NOCTALIA_SETUP.md`.

Not automated, on purpose: NumLock *before disk decryption* (add `numlock`
to `HOOKS` in `/etc/mkinitcpio.conf`, then `sudo mkinitcpio -P`), which
edits the initramfs and only matters with an encrypted disk.

### COSMIC desktop setup

`xdg-desktop-portal-gtk` (so GTK apps render correctly under COSMIC), NumLock
on at the login screen and in the session, COSMIC Terminal as the default
terminal and, if it is installed, Brave as the default browser. COSMIC
bundles its own file manager and media apps, so there's no GNOME-app-suite
step here. `network-manager-applet` is
removed rather than installed — COSMIC has its own network applet, so the
GTK one only adds a duplicate tray icon.

**Universal copy/paste.** SUPER+C and SUPER+V copy and paste everywhere, the
way Omarchy does it on Hyprland. COSMIC's shortcut actions can only spawn a
command or drive a window — there is no "send a keystroke" action — so the
remap happens below the compositor in `keyd` (`/etc/keyd/default.conf`).
They map to Ctrl+Insert and Shift+Insert, the legacy combos that GTK, Qt,
Electron and terminals all honour, so one binding covers every app without
per-window special-casing.

Two details there are load-bearing. `[meta:M]` keeps SUPER working for
everything *not* explicitly bound, which is what leaves SUPER+W, SUPER+E and
the rest of the COSMIC shortcuts alive. The `[meta+shift]` composite layer
hands SUPER+SHIFT+V back to the compositor — without it the plain `v`
binding still fires with Shift merely passed through, and COSMIC never sees
the combo at all. Composite layers must be declared *after* the layers they
are built from.

**Clipboard history** on SUPER+SHIFT+V: `cliphist` records every clipboard
change via a systemd *user* service, and a `fuzzel` picker
(`/usr/local/bin/clipboard-history`) selects from it. COSMIC has no
clipboard manager of its own, and its one community applet is panel-click
only — no keybinding is possible — hence this pair instead. Ghostty needs
the matching `shift+insert=paste_from_clipboard` override in
`shared/config/ghostty/config`; its default binds that to
`paste_from_selection`, which pastes the mouse-highlight rather than what
SUPER+C copied.

COSMIC Terminal needs two bindings of its own, tracked in
`com.system76.CosmicTerm/v1/shortcuts_custom`: Shift+Insert to paste the
clipboard, for the same reason, and Ctrl+Insert to copy, which it leaves
unbound. It never passes a bound key on to the running program, so SUPER+C
does not reach Neovim's own Ctrl+Insert mapping there as it does in Ghostty.

**External monitor brightness.** COSMIC's settings daemon has spoken DDC/CI
since 1.0.14, so the brightness keys need no script — only `/dev/i2c-*`
nodes the session can reach. `ddcutil` is installed for the
`modules-load.d` and udev snippets it ships, which provide exactly that;
`ddcutil detect` is also how to diagnose a monitor with DDC/CI switched off
in its own OSD menu. Desktops have no `/sys/class/backlight`, so the
brightness bindings do nothing at all until this is in place.

#### Tracked COSMIC settings — read this before re-running the installer

The theme, panel, dock, pinned dock apps and keyboard shortcuts are tracked
in `cosmic/config/cosmic/`, one directory per COSMIC config ID, listed in
`cosmic/config/cosmic-ids.txt`.

**These are installed wholesale.** Anything tweaked afterwards in COSMIC
Settings is silently overwritten the next time `setup.sh` runs. That is a
real trap across ~60 theme files alone, so the loop is two-way:

```
tweak in COSMIC Settings  →  ./arch/cosmic/capture-config.sh  →  git diff  →  commit
```

`capture-config.sh` copies the live settings back out of `~/.config/cosmic`
into the repo. Both directions read `cosmic-ids.txt`, so they cannot drift,
and tracking something new is one line in that file plus a re-capture — no
code change. Capture *replaces* rather than merges, so a setting removed in
the UI also disappears from the repo instead of lingering as a stale tracked
file; the cost is that hand-edits under `config/cosmic/` are overwritten by
the next capture, so treat the UI as the source of truth for these.

For the theme, both `CosmicTheme.Dark.Builder` and the derived
`CosmicTheme.Dark` are tracked — the Builder is what COSMIC generates from,
but shipping the derived output means a fresh machine looks right
immediately instead of waiting for a regeneration.

### KDE Plasma desktop setup

Base Plasma packages (`plasma-desktop`, Dolphin, Konsole, etc.), Elisa
(music) and Haruna (video) since neither ships with `plasma-desktop`,
Dolphin thumbnailer plugins (`ffmpegthumbs`, `kdegraphics-thumbnailers`,
`kimageformats`), and NumLock in two places:

- **Login screen** — KDE here uses **Plasma Login Manager**
  (`plasma-login-manager` package, `plasmalogin` service), *not* classic
  SDDM — see the ["Plasma Login Manager" section of the Arch
  Wiki](https://wiki.archlinux.org/title/Activating_numlock_on_bootup#Plasma_Login_Manager).
  Its NumLock setting lives in
  `/var/lib/plasmalogin/.config/kdedefaults/kcminputrc` (owned by the
  `plasmalogin` system user), not `/etc/sddm.conf.d`. If `sddm.service` is
  enabled from a previous run, it's disabled first so the two login
  managers don't fight over the display. (The Hyprland desktop uses neither:
  its greeter's NumLock setting is in
  `arch/hyprland/config/noctalia-greeter/greeter.toml`.)
- **Plasma session** — set via `kwriteconfig6`/`kwriteconfig5`, so it merges
  into `~/.config/kcminputrc` instead of overwriting it.

## Design notes

- **No spinners around package managers.** `gum spin` (or any wrapper that
  hides a subprocess's output) is never used around `pacman`/`paru`/`brew`
  calls — those can need a `sudo` password or hit a rare interactive
  confirmation, and burying that under a spinner is how install scripts
  silently hang. `sudo` is cached up front instead
  (`shared/lib/sudo.sh`), and package managers always run with their output
  visible and their `--noconfirm`/non-interactive flags set explicitly.
- **`shared/lib/prompt.sh`'s `checkbox_menu`** returns its selection via the
  global array `MENU_RESULT` (not a `declare -n` nameref) so the same code
  runs on both Arch's bash and macOS's stock bash 3.2. It must be called as
  a bare statement, never through a pipe or subshell — bash runs the
  right-hand side of a pipe in a subshell, and `MENU_RESULT` would be set
  there and lost when the subshell exits.
- **`arch/ARCH_INSTALL.md`** (disk partitioning, BTRFS subvolumes + Snapper,
  bootloader) stays a plain doc, not a script — it runs before there's even
  a filesystem to check out this repo onto, and it's the kind of thing you
  want to read, not blindly pipe into a shell.
