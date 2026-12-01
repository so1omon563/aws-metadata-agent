#!/usr/bin/env bash
set -euo pipefail
helper=$(cd "$(dirname "$0")/../scripts" && pwd)/commit_homebrew_update.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
git init --bare -b main "$tmp/origin"
git clone "$tmp/origin" "$tmp/seed"
cd "$tmp/seed"
git config user.name Test
git config user.email test@example.invalid
formula=Formula/aws-metadata-agent.rb
branch=automation/aws-metadata-agent-v0.2.1
mkdir Formula
echo old > "$formula"
git add .
git commit -m seed
git push origin main

run_publisher() {
  git clone --single-branch "file://$tmp/origin" "$tmp/$1"
  (cd "$tmp/$1" && echo new > "$formula" && bash "$helper" "$branch" 0.2.1)
}
tip() { git --git-dir="$tmp/origin" rev-parse "$branch"; }

run_publisher first
first=$(tip)
[ "$(git --git-dir="$tmp/origin" show "$first:$formula")" = new ]
[ "$(git --git-dir="$tmp/origin" rev-parse "$first^")" = "$(git rev-parse HEAD)" ]
run_publisher retry
[ "$(tip)" = "$first" ]

git fetch origin "$branch"
git switch -c "$branch" FETCH_HEAD
mkdir -p .github/workflows
echo 'reviewed CI fix' > .github/workflows/test.yml
git add .
git commit -m 'Review: correct CI'
git push origin "$branch"
reviewed=$(tip)
run_publisher retry-ci
[ "$(tip)" = "$reviewed" ]
[ "$(cat "$tmp/retry-ci/.github/workflows/test.yml")" = 'reviewed CI fix' ]

echo 'independent edit' > "$formula"
git commit -am 'Review: update formula'
git push origin "$branch"
reviewed=$(tip)
if run_publisher conflict; then
  echo 'Publisher should refuse to overwrite a divergent formula' >&2
  exit 1
fi
[ "$(tip)" = "$reviewed" ]
echo 'Homebrew publication retry checks passed.'
