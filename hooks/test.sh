#!/bin/sh
# Test the conventional-commit hook and its installer in a temporary home directory.
set -u

hooks=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Ignore the git settings of the caller.
for var in $(env | sed -n 's/^\(GIT_[A-Z0-9_]*\)=.*/\1/p'); do unset "$var"; done
unset XDG_CONFIG_HOME
export HOME="$tmp/home" GIT_CONFIG_NOSYSTEM=1
installed=$HOME/.config/git/hooks/conventional-commit
real_path=$PATH
passed=0
failed=0

pass() { passed=$((passed + 1)); }
fail() {
    failed=$((failed + 1))
    echo "FAIL: $1"
    [ -z "${out:-}" ] || printf '%s\n' "$out" | sed 's/^/    /'
}
check() {
    label=$1
    shift
    if "$@"; then pass; else fail "$label"; fi
}

accepts() {
    label=$1
    shift
    if out=$("$@" 2>&1); then pass; else fail "should accept: $label"; fi
}
rejects() {
    label=$1
    shift
    if out=$("$@" 2>&1); then
        fail "should reject: $label"
    else
        case $out in
            *'Commit rejected: not a Conventional Commit.'*) pass ;;
            *) fail "failed for another reason: $label" ;;
        esac
    fi
}

commit() { git commit --allow-empty "$@"; }
unchecked() { git -c hook.conventional-commit.enabled=false commit -q "$@"; }
add_file() { echo "$1" >"$1" && git add "$1"; }
# Set the editor to a script that runs the given sed command on the message.
editor() {
    # shellcheck disable=SC2016 # $1 belongs to the generated script
    printf '#!/bin/sh\nsed "%s" "$1" >"$1.new" && mv "$1.new" "$1"\n' "$1" >"$tmp/editor"
    chmod +x "$tmp/editor"
}
with_editor() { GIT_EDITOR=$tmp/editor "$@"; }

# Installer: a PATH with only the tools it needs, and downloads served from this checkout.
tools() {
    rm -rf "${tmp:?}/bin" && mkdir "$tmp/bin"
    for tool in sh git grep mkdir mktemp mv rm chmod cp cat; do
        printf '#!/bin/sh\nexec "%s" "$@"\n' "$(PATH=$real_path command -v $tool)" >"$tmp/bin/$tool"
    done
    for tool in "$@"; do
        cat >"$tmp/bin/$tool" <<FAKE
#!/bin/sh
echo $tool >"$tmp/downloader"
while [ \$# -gt 0 ]; do
    case \$1 in
        -o | -qO) target=\$2; shift ;;
        https://*/hooks/conventional-commit) url=\$1 ;;
    esac
    shift
done
[ -n "\$url" ] && cp "$hooks/conventional-commit" "\$target"
FAKE
    done
    chmod +x "$tmp/bin/"*
}
install() { out=$(PATH=$tmp/bin sh <"$hooks/install.sh" 2>&1); }
refuses() { ! install; }
downloaded_with() { [ "$(cat "$tmp/downloader")" = "$1" ]; }
not_installed() { [ ! -e "$installed" ] && [ ! -s "$HOME/.gitconfig" ]; }
registered() {
    [ -x "$installed" ] && cmp -s "$installed" "$hooks/conventional-commit" &&
        [ "$(git config --global --get-all hook.conventional-commit.event | tr '\n' ' ')" = 'commit-msg prepare-commit-msg ' ] &&
        [ "$(git config --global --get-all hook.conventional-commit.command | wc -l)" -eq 1 ]
}
no_leftovers() { [ "$(ls -A "$HOME/.config/git/hooks")" = conventional-commit ]; }

mkdir "$HOME"
cd "$tmp" || exit 1

tools
check 'installer refuses without curl and wget' refuses
check 'nothing is installed without a downloader' not_installed

tools curl
cat >"$tmp/bin/git" <<OLD
#!/bin/sh
[ "\$1" = hook ] && exit 129
exec "$(command -v git)" "\$@"
OLD
check 'installer refuses an old git' refuses
check 'nothing is installed with an old git' not_installed

tools wget
check 'installer works with wget' install
check 'wget is used' downloaded_with wget
check 'hook is registered' registered

tools curl wget
check 'installer can run again' install
check 'curl is preferred' downloaded_with curl
check 'hook is registered once' registered

printf '#!/bin/sh\nexit 22\n' >"$tmp/bin/curl"
check 'installer reports a failed download' refuses
check 'a failed download keeps the installed hook' registered
check 'installer removes its temporary files' no_leftovers
out=

# Hook: real commits, using the installed copy.
git config --global user.name Test
git config --global user.email test@example.com
git config --global init.defaultBranch main
git config --global advice.skippedCherryPicks false
git init -q "$tmp/repo" && cd "$tmp/repo" || exit 1

for type in feat fix docs style refactor perf test build ci chore revert; do
    accepts "$type" commit -m "$type: subject"
done
for subject in 'fix(git): a' 'fix(rocm,moe): a' 'feat!: a' 'feat(api)!: a' 'fixup! feat: a' 'squash! feat: a'; do
    accepts "$subject" commit -m "$subject"
done
for subject in 'Update README' 'WIP: a' 'Feat: a' 'feat:a' 'feat: ' 'feat a' 'feat(): a' 'feat (a): b' \
    'feature: a' 'chore(a) + perf(b): c' '#12 feat: a'; do
    rejects "$subject" commit -m "$subject"
done

accepts 'body after a blank line' commit -m 'feat: a' -m 'body'
rejects 'body without a blank line' commit -m 'feat: a
body'
echo 'Update README' >"$tmp/message"
rejects 'message from a file' commit -F "$tmp/message"
rejects '--no-verify' commit --no-verify -m 'Update README'
accepts '--no-verify with a valid message' commit --no-verify -m 'feat: a'
rejects 'core.hooksPath=/dev/null' git -c core.hooksPath=/dev/null commit --allow-empty -m 'Update README'
accepts 'disabled for one commit' unchecked --allow-empty -m 'Update README'

editor '1s/.*/feat: edited/'
add_file verbose
accepts 'edited message with a verbose diff' with_editor git commit -v
accepts 'invalid draft fixed in the editor' with_editor git commit --allow-empty -e -m draft
editor '1s/.*/edited/'
rejects 'edited message' with_editor git commit --allow-empty
editor ''
out=$(with_editor git commit --allow-empty 2>&1)
case $out in
    *'Commit rejected'*) fail 'an empty message is left to git' ;;
    *'empty commit message'*) pass ;;
    *) fail 'git aborts an empty message' ;;
esac

# Existing messages must survive being replayed.
git checkout -q -b old
add_file one && unchecked -m 'old one'
add_file two && unchecked -m 'old two'
git checkout -q main
add_file three && git commit -q -m 'feat: three'
accepts 'cherry-pick' git cherry-pick old~2..old
accepts 'git revert' git revert --no-edit HEAD
git reset -q --hard HEAD~3
git checkout -q old
accepts 'rebase' git rebase main
editor '/^pick/s/^pick/reword/;1s/^old.*/still old/'
rejects 'reword during a rebase' with_editor git rebase -i HEAD~1
git rebase --abort 2>/dev/null
git checkout -q main
add_file four && git commit -q -m 'feat: four'
accepts 'merge commit' git merge --no-edit old

mkdir "$tmp/repo-hooks"
printf '#!/bin/sh\necho ran >"%s/repo-hook"\n' "$tmp" >"$tmp/repo-hooks/commit-msg"
chmod +x "$tmp/repo-hooks/commit-msg"
git config core.hooksPath "$tmp/repo-hooks"
accepts 'commit in a repository with its own hook' commit -m 'feat: a'
check 'the hook of the repository still runs' [ -e "$tmp/repo-hook" ]
git config hook.conventional-commit.enabled false
accepts 'disabled for one repository' commit -m 'Update README'

echo "$passed passed, $failed failed ($(git --version))"
[ "$failed" -eq 0 ]
