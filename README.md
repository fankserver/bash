Fankserver Bash
===============

## Git Aliases

### Install latest git aliases

**Option 1: Include in gitconfig (Recommended)**
```bash
# Add to your ~/.gitconfig (won't duplicate if already present)
echo "[include]" >> ~/.gitconfig
echo "    path = ~/.gitconfig_fankserver_alias" >> ~/.gitconfig

# Download the alias file
curl -s https://raw.githubusercontent.com/Fankserver/bash/master/gitconfig_alias > ~/.gitconfig_fankserver_alias
```

**Option 2: Direct append (may create duplicates)**
```bash
# Backup your gitconfig first!
cp ~/.gitconfig ~/.gitconfig.backup

# Append aliases
curl -s https://raw.githubusercontent.com/Fankserver/bash/master/gitconfig_alias >> ~/.gitconfig
```

### Remove aliases

**If using Option 1 (include method):**
```bash
# Remove the include path line
sed -i '/path.*gitconfig_fankserver_alias/d' ~/.gitconfig

# Optionally clean up empty [include] section
sed -i '/^\[include\]$/N;/^\[include\]\n$/d' ~/.gitconfig

# Remove the alias file
rm -f ~/.gitconfig_fankserver_alias
```

**If using Option 2 (direct append):**
```bash
# WARNING: This only removes the [alias] section, not individual aliases
# Make a backup first!
cp ~/.gitconfig ~/.gitconfig.backup

# Remove the entire [alias] section (use with caution)
perl -i -pe 'BEGIN{undef $/;} s/\[alias\][^\[]*(?=\[|$)//smg' ~/.gitconfig
```

### Update aliases
```bash
# If using Option 1, just re-download:
curl -s https://raw.githubusercontent.com/Fankserver/bash/master/gitconfig_alias > ~/.gitconfig_fankserver_alias
```

## Conventional Commits hook

Rejects commit messages that do not follow [Conventional Commits](https://www.conventionalcommits.org),
for example `fix(git): handle worktree branches`. It applies to all your repositories
and runs in addition to their own hooks. Requires git 2.54 or newer.

### Install or update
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

### Remove
```bash
git config --global --remove-section hook.conventional-commit
rm -f ~/.config/git/hooks/conventional-commit
```
