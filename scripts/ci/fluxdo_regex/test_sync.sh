#!/usr/bin/env bash
set -euo pipefail
code=$(cd "$(dirname "$0")" && pwd)
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
git init --bare -q "$dir/origin"
git init -q -b main "$dir/work"
cd "$dir/work"
git config user.name Test
git config user.email test@example.invalid
echo common > file
git add file
git commit -qm initial
root=$(git rev-parse HEAD)
git remote add origin "$dir/origin"
git push -q -u origin main

CHECK_EPOCH=2000000000 bash "$code/state.sh" due
CHECK_EPOCH=2000000000 bash "$code/state.sh" mark
test "$(CHECK_EPOCH=2000259199 bash "$code/state.sh" due >/dev/null 2>&1; echo $?)" = 75
CHECK_EPOCH=2000259200 bash "$code/state.sh" due

# Set FETCH_HEAD from an independent simulated upstream repository.
git init --bare -q "$dir/upstream"
git push -q "$dir/upstream" main
git fetch -q "$dir/upstream" main
bash "$code/plan.sh" | grep -Fx "source=$root"
git checkout -q -B main "$root"
echo custom > fork-file
git add fork-file && git commit -qm fork
fork=$(git rev-parse HEAD)
git push -q origin main
git checkout -q -B upstream-work "$root"
echo updated > upstream-file
git add upstream-file && git commit -qm upstream
git push -q "$dir/upstream" HEAD:main
git fetch -q "$dir/upstream" main
run=$(bash "$code/plan.sh")
again=$(bash "$code/plan.sh")
test "$run" = "$again"
test "$(cat fork-file)" = custom
test "$(cat upstream-file)" = updated
test "$(git rev-parse refs/remotes/origin/main)" = "$fork"

git checkout -q -B main "$fork"
echo fork > file
git commit -qam fork-conflict
git push -q origin main
head=$(git rev-parse HEAD)
git checkout -q upstream-work
echo upstream > file
git commit -qam upstream-conflict
git push -q "$dir/upstream" HEAD:main
git fetch -q "$dir/upstream" main
if bash "$code/plan.sh" > "$dir/conflict" 2>&1; then exit 1; fi
grep -q '^file$' "$dir/conflict"
test "$(git rev-parse HEAD)" = "$head"
test "$(git ls-remote origin refs/heads/main | cut -f1)" = "$head"
test -z "$(git ls-remote --tags origin)"
echo 'Pass: due boundary, no-op, successful replay, conflict isolation and untouched Releases'
