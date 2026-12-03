#!/usr/bin/env bash
set -euo pipefail
ref=refs/heads/fluxdo-regex-sync-state
mode=$1
remote=$(git ls-remote origin "$ref")
previous=${remote%%$'\t'*}
if [[ -n "$previous" ]]; then
  git fetch --no-tags origin "$ref"
  last=$(git show FETCH_HEAD:last-checked)
  [[ "$last" =~ ^[0-9]+$ ]]
else
  last=0
fi
now=${CHECK_EPOCH:-$(date +%s)}
[[ "$now" =~ ^[0-9]+$ ]]
if [[ "$mode" = due ]]; then
  (( now - last >= 259200 )) || exit 75
elif [[ "$mode" = mark ]]; then
  blob=$(printf '%s\n' "$now" | git hash-object -w --stdin)
  tree=$(printf '100644 blob %s\tlast-checked\n' "$blob" | git mktree)
  parents=()
  [[ -z "$previous" ]] || parents=(-p "$previous")
  state=$(git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit-tree "$tree" "${parents[@]}" -m 'Record verified FluxDO sync check')
  git push origin "$state:$ref"
else
  exit 2
fi
