#!/bin/bash
# Reads a package-list file into the global array PACKAGE_LIST (a plain
# global, not a nameref, for bash 3.2 compatibility — same convention as
# MENU_RESULT in prompt.sh).
#
# Package/app lists live as plain text under */packages/ — one name per
# line, blank lines and full-line '#' comments ignored — specifically so
# they're easy to review and edit without reading bash. Names that are
# identical across pacman and Homebrew live in shared/packages/; anything
# OS- or component-specific lives under arch/packages/ or macos/packages/.
#
# Source this file; do not execute it directly.

read_package_list() {
    local file="$1"
    PACKAGE_LIST=()
    local line
    while IFS= read -r line || [ -n "$line" ]; do
        # Strip a trailing comment and surrounding whitespace before the empty
        # check, so a line that is only a comment collapses to nothing. Without
        # this, "pkg  # why" reached the package manager verbatim as one
        # impossible package name — a quiet trap in a file format that invites
        # annotating entries.
        line="${line%%#*}"
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"
        [ -z "$line" ] && continue
        PACKAGE_LIST+=("$line")
    done < "$file"
}
