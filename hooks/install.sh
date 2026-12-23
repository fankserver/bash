#!/bin/sh
# Install the conventional-commit hook for every git repository of this user.
set -eu

url=https://raw.githubusercontent.com/fankserver/bash/master/hooks/conventional-commit
dir=$HOME/.config/git/hooks
name=conventional-commit

fail() {
    echo "install: $*" >&2
    exit 1
}

main() {
    command -v git >/dev/null || fail 'git not found'
    mkdir -p "$dir"
    tmp=$(mktemp "$dir/.$name.XXXXXX")
    trap 'rm -f "$tmp"' EXIT

    # Hooks defined in the git config need git 2.54.
    printf '[hook "probe"]\nevent = commit-msg\ncommand = true\n' >"$tmp"
    GIT_CONFIG_GLOBAL=$tmp git hook list commit-msg 2>/dev/null | grep -q probe ||
        fail "git 2.54 or newer is required, found: $(git --version)"

    if command -v curl >/dev/null; then
        curl -fsSL "$url" -o "$tmp" || fail "download failed: $url"
    elif command -v wget >/dev/null; then
        wget -qO "$tmp" "$url" || fail "download failed: $url"
    else
        fail 'curl or wget is required'
    fi
    chmod 755 "$tmp"
    mv "$tmp" "$dir/$name"

    # shellcheck disable=SC2088 # git expands ~ when it runs the hook
    git config --global --replace-all "hook.$name.command" "~/.config/git/hooks/$name"
    git config --global --replace-all "hook.$name.event" commit-msg
    git config --global --add "hook.$name.event" prepare-commit-msg

    echo "Installed $dir/$name"
}

main
