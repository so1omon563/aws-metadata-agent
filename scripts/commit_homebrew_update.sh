#!/usr/bin/env bash
# Run from the disposable tap checkout after auditing the generated formula.
set -euo pipefail
branch=${1:?release branch required}
version=${2:?release version required}
formula=Formula/aws-metadata-agent.rb
generated=$(mktemp)
trap 'rm -f "$generated"' EXIT
cp "$formula" "$generated"
original=$(git rev-parse "HEAD:$formula")
# Restore only the generated path, never reset the whole checkout.
git restore --worktree -- "$formula"
if [ -n "$(git status --porcelain)" ]; then
  echo "Unexpected changes in the tap checkout; refusing to publish." >&2
  exit 1
fi

if git ls-remote --exit-code --heads origin "refs/heads/$branch" >/dev/null; then
  # A tap may have been cloned with a single-branch fetch refspec.
  git fetch --no-tags origin "refs/heads/$branch"
  git switch -c "$branch" FETCH_HEAD
  # Never overwrite independent, reviewed edits to the formula itself.
  if [ "$(git rev-parse "HEAD:$formula")" != "$original" ] && ! cmp -s "$generated" "$formula"; then
    echo "The release branch contains a different formula; reconcile it before retrying." >&2
    exit 1
  fi
else
  status=$?
  [ "$status" -eq 2 ] || exit "$status"
  git switch -c "$branch"
fi

cp "$generated" "$formula"
git add -- "$formula"
if ! git diff --cached --quiet -- "$formula"; then
  git -c user.name='github-actions[bot]' \
    -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    commit -m "Update aws-metadata-agent to ${version}"
  git push origin "HEAD:refs/heads/$branch"
fi
