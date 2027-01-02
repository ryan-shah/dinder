#!/usr/bin/env bash
#
# Updates one part of the gh-pages branch and leaves the rest alone.
#
#   bash tool/publish_pages.sh site            # build/web becomes the main site
#   bash tool/publish_pages.sh preview <PR>    # build/web becomes pr-<PR>/
#   bash tool/publish_pages.sh remove <PR>     # deletes pr-<PR>/
#
# Runs in GitHub Actions. Other runs may push at the same time, so it retries
# from the latest gh-pages.

set -euo pipefail

MODE=${1:?mode required}
PR=${2:-}
if [ "$MODE" != site ] && ! [[ "$PR" =~ ^[0-9]+$ ]]; then
  echo "publish_pages.sh: a PR number is required for '$MODE'" >&2
  exit 1
fi

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"
git config user.name github-actions
git config user.email github-actions@github.com

for attempt in 1 2 3 4 5; do
  PAGES=$(mktemp -d)
  if [ -n "$(git ls-remote --heads origin gh-pages)" ]; then
    git fetch --quiet --depth=1 origin gh-pages
    git worktree add --quiet --detach "$PAGES" FETCH_HEAD
  elif [ "$MODE" = remove ]; then
    echo "No gh-pages branch, nothing to remove."
    exit 0
  else
    git worktree add --quiet --detach "$PAGES" HEAD
    git -C "$PAGES" checkout --quiet --orphan "gh-pages-new-$attempt"
    git -C "$PAGES" rm -rfq .
  fi

  case "$MODE" in
    site)
      find "$PAGES" -mindepth 1 -maxdepth 1 ! -name .git ! -name 'pr-*' -exec rm -rf {} +
      cp -r build/web/. "$PAGES/"
      ;;
    preview)
      rm -rf "$PAGES/pr-$PR"
      cp -r build/web "$PAGES/pr-$PR"
      ;;
    remove)
      rm -rf "$PAGES/pr-$PR"
      ;;
    *)
      echo "publish_pages.sh: unknown mode '$MODE'" >&2
      exit 1
      ;;
  esac
  touch "$PAGES/.nojekyll"

  git -C "$PAGES" add -A
  if git -C "$PAGES" diff --cached --quiet; then
    echo "Nothing to publish."
    exit 0
  fi
  git -C "$PAGES" commit --quiet -m "Publish: $MODE ${PR:+#$PR}"
  if git -C "$PAGES" push --quiet origin HEAD:refs/heads/gh-pages; then
    exit 0
  fi
  echo "gh-pages moved during attempt $attempt, retrying."
  git worktree remove --force "$PAGES"
  sleep $((attempt * 2))
done

echo "publish_pages.sh: could not push to gh-pages" >&2
exit 1
