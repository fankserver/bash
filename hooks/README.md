# Conventional Commits hook

Rejects commit messages that do not follow [Conventional Commits](https://www.conventionalcommits.org),
for example `fix(git): handle worktree branches`. It applies to all your repositories
and runs in addition to their own hooks. Requires git 2.54 or newer.

## Install or update
```bash
curl -fsSL https://raw.githubusercontent.com/fankserver/bash/master/hooks/install.sh | sh
# or
wget -qO- https://raw.githubusercontent.com/fankserver/bash/master/hooks/install.sh | sh
```

`--no-verify` does not skip the check for `-m` and `-F` messages. To turn it off:
```bash
# One repository
git config hook.conventional-commit.enabled false

# One commit
git -c hook.conventional-commit.enabled=false commit -m "..."
```

## Remove
```bash
git config --global --remove-section hook.conventional-commit
rm -f ~/.config/git/hooks/conventional-commit
```

## Test
```bash
hooks/test.sh
```

Runs in a temporary home directory, so it does not touch your git config. CI runs it on Linux and macOS.
