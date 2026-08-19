# ===============================
# Environment Variables
# ===============================

# FD (find) settings
export FD_OPTIONS="--follow --exclude .git --exclude node_modules"

# Editor preference.
#
# --wait is not optional: git, crontab, systemctl edit and friends spawn $EDITOR
# and read the file back when it exits. A GUI editor that returns immediately
# hands them an unmodified file, which looks like the edit was silently
# discarded. The previous value here was "code" with no --wait.
#
# Arch renames Zed's CLI to zeditor to stay clear of zsh's own `zed` function;
# upstream and Homebrew ship it as `zed`. Resolve rather than hardcode, and fall
# back to a terminal editor where neither exists — a TTY or SSH session has no
# display for a GUI editor to open on.
if (( $+commands[zeditor] )); then
    export EDITOR="zeditor --wait"
elif (( $+commands[zed] )); then
    export EDITOR="zed --wait"
else
    export EDITOR="nvim"
fi
export VISUAL="$EDITOR"

# History settings
export HISTSIZE=10000
export SAVEHIST=10000
export HISTFILE=~/.zsh_history
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE

# Fedora-specific paths
export PATH="$HOME/.local/bin:$PATH"

# Less configuration
export LESS='-R --use-color'

