#!/usr/bin/env bash
set -euo pipefail
# Run only in an isolated checkout of the personal fork.
main=$(git rev-parse refs/remotes/origin/main)
upstream=$(git rev-parse FETCH_HEAD)
git checkout --detach "$main"
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
if ! git merge-base --is-ancestor "$upstream" "$main"; then
  # Deterministic merge (including interrupted run replay) on the same parents.
  epoch=$(git show -s --format=%ct "$main")
  other=$(git show -s --format=%ct "$upstream")
  test "$epoch" -ge "$other" || epoch=$other
  export GIT_AUTHOR_DATE="$((epoch + 1)) +0000"
  export GIT_COMMITTER_DATE="$GIT_AUTHOR_DATE"
  if ! git merge --no-ff --no-edit -m "Sync FluxDO upstream $upstream" "$upstream"; then
    git diff --name-only --diff-filter=U
    git merge --abort || true
    echo '::error::Upstream merge failed. Resolve the listed files on a separate branch; main and Releases were not changed.'
    exit 1
  fi
fi
candidate=$(git rev-parse HEAD)
printf 'base=%s\nupstream=%s\nsource=%s\ntag=fluxdo-regex-%s\n' "$main" "$upstream" "$candidate" "$candidate"
git diff --check "$main" "$candidate"
