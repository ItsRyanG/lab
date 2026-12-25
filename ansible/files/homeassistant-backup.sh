#!/bin/bash
# Managed by Ansible (ansible/site.yml).
# Commits Home Assistant's configuration and pushes it to a private repository.
set -euo pipefail

export GIT_DIR="${GIT_DIR:-/var/lib/homeassistant-backup/repo.git}"
export GIT_WORK_TREE="${GIT_WORK_TREE:-/var/lib/homeassistant}"
: "${BACKUP_REMOTE:?}"
export GIT_AUTHOR_NAME="Home Assistant" GIT_AUTHOR_EMAIL="homeassistant@localhost"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

[ -d "$GIT_DIR" ] || git init -q -b main
git config remote.origin.url "$BACKUP_REMOTE"

# An allowlist: .storage also holds logins and tokens, so only UI-made
# dashboards and helpers are taken from it. The last matching rule wins.
cat >"$GIT_DIR/info/exclude" <<'RULES'
*
!*/
!*.yaml
!/.storage/lovelace*
!/.storage/input_*
!/.storage/counter
!/.storage/timer
!/.storage/schedule
/.cache/
/.cloud/
/custom_components/
/deps/
/tts/
/www/
secrets.yaml
RULES

# A rebuilt VM must be restored first, not committed over the backup.
if ! git rev-parse -q --verify HEAD >/dev/null; then
  remote_main="$(git ls-remote origin refs/heads/main)"
  if [ -n "$remote_main" ]; then
    echo "The repository already has history. Restore it first (docs/home-assistant.md)." >&2
    exit 1
  fi
fi

git add -A
git diff --cached --quiet || git commit -q -m "chore: back up configuration"
# Pushed even without a new commit, to retry an earlier failure.
git push -q origin HEAD:main
