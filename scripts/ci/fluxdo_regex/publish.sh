#!/usr/bin/env bash
set -euo pipefail
for value in "$BASE" "$SOURCE" "$UPSTREAM"; do [[ "$value" =~ ^[0-9a-f]{40}$ ]]; done
test "$TAG" = "fluxdo-regex-$SOURCE"
apk=fluxdo-regex-arm64-v8a.apk
[[ "$VERSION_CODE" =~ ^[0-9]+$ && "$VERSION_NAME" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
git fetch "$RUNNER_TEMP/candidate/source.bundle" refs/heads/fluxdo-regex-local
test "$(git rev-parse FETCH_HEAD)" = "$SOURCE"
git merge-base --is-ancestor "$BASE" "$SOURCE"
git merge-base --is-ancestor "$UPSTREAM" "$SOURCE"
head() { git ls-remote origin refs/heads/main | cut -f1; }
remote=$(head)
[[ "$remote" = "$BASE" || "$remote" = "$SOURCE" ]] ||
  { echo '::error::main changed during verification; rerun against the new head'; exit 1; }
(cd signed; sha256sum "$apk" > SHA256SUMS)
existing=$(git ls-remote origin "refs/tags/$TAG" | cut -f1)
if [[ -z "$existing" ]]; then
  git push origin "$SOURCE:refs/tags/$TAG"
else
  test "$existing" = "$SOURCE"
fi
error="$RUNNER_TEMP/draft-error"
if gh release view "$TAG" --json isDraft --jq '.isDraft' > "$RUNNER_TEMP/draft" 2>"$error"; then
  status=$(cat "$RUNNER_TEMP/draft")
else
  grep -Fqi 'release not found' "$error" || { cat "$error"; exit 1; }
  {
    printf 'FluxDO Android %s (arm64-v8a)\n\n' "$VERSION_NAME"
    printf 'Android versionCode: %s\nUpstream main: %s\nFork source: %s\nBuild time (UTC): %s\n\n' \
      "$VERSION_CODE" "$UPSTREAM" "$SOURCE" "$(date -u +'%Y-%m-%d %H:%M:%S')"
    printf 'Changes: case-insensitive Dart RegExp title filtering, verbatim saved expressions and a title preview; legacy keyword mode preserved.\n'
    printf 'Android startup smoke: x86_64 companion build; this ARM64 APK was signature and contents checked.\n'
    changes=$(git log --no-merges --format='- %s' -n 12 "$BASE..$UPSTREAM")
    if [[ -n "$changes" ]]; then printf '\nUpstream changes (commit subjects):\n%s\n' "$changes"; fi
  } > "$RUNNER_TEMP/notes"
  gh release create "$TAG" --verify-tag --draft --title "FluxDO Regex $VERSION_NAME ($VERSION_CODE)" --notes-file "$RUNNER_TEMP/notes"
  status=true
fi

verify_assets() {
  local dir
  dir=$(mktemp -d)
  gh release download "$TAG" -p "$apk" -p SHA256SUMS -D "$dir"
  test "$(find "$dir" -maxdepth 1 -type f | wc -l)" = 2
  (cd "$dir"; sha256sum -c SHA256SUMS)
  cmp "signed/$apk" "$dir/$apk"
  cmp signed/SHA256SUMS "$dir/SHA256SUMS"
}
if [[ "$status" = true ]]; then
  gh release view "$TAG" --json body --jq .body | grep -Fx "Android versionCode: $VERSION_CODE"
  gh release upload "$TAG" "signed/$apk" signed/SHA256SUMS --clobber
  verify_assets
  remote=$(head)
  [[ "$remote" = "$BASE" || "$remote" = "$SOURCE" ]]
  if [[ "$remote" != "$SOURCE" ]]; then
    git push origin "$SOURCE:refs/heads/main"
  fi
  test "$(head)" = "$SOURCE"
  gh release edit "$TAG" --draft=false --latest
elif [[ "$status" = false ]]; then
  # A completed run is immutable. Never clobber a public asset.
  gh release view "$TAG" --json body --jq '.body' | grep -Fx "Fork source: $SOURCE"
  test "$(head)" = "$SOURCE"
else
  exit 1
fi
gh release view "$TAG" --json isDraft,url --jq 'select(.isDraft==false)|.url' > "$RUNNER_TEMP/release-url"
test -s "$RUNNER_TEMP/release-url"
bash scripts/ci/fluxdo_regex/state.sh mark
cat "$RUNNER_TEMP/release-url" >> "$GITHUB_STEP_SUMMARY"
