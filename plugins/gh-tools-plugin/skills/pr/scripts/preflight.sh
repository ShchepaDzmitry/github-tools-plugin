#!/usr/bin/env bash
# Read-only preflight for the /pr skill.
# Usage: preflight.sh [branch] [base]
# Prints key=value lines, then blocks:
#   --- commits ---      commits that would go into the PR (oldest first)
#   --- uncommitted ---  output of git status --short
#   --- sensitive ---    changed files that look like secrets or local data
# Changes nothing: no checkout, no fetch, no push.

set -u

current=$(git branch --show-current 2>/dev/null)
if [ -z "$current" ] && ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "error=not a git repository"
  exit 1
fi

branch=${1:-$current}
base=${2:-develop}

echo "branch=$branch"
echo "base=$base"
echo "current_branch=${current:-DETACHED}"

# Branch name sanity: empty, spaces or a leading dash would be misread by git.
case "$branch" in
  ""|-*|*" "*) echo "branch_valid=no" ;;
  *) echo "branch_valid=yes" ;;
esac

[ "$branch" = "$base" ] && echo "same_branch=yes" || echo "same_branch=no"
[ "$branch" = "$current" ] && echo "on_branch=yes" || echo "on_branch=no"

if git show-ref --verify --quiet "refs/heads/$branch"; then
  echo "branch_exists=yes"
  head_ref=$branch
else
  echo "branch_exists=no"
  head_ref=HEAD   # would be created from the current HEAD
fi

echo "remote_url=$(git remote get-url origin 2>/dev/null)"

# Base: prefer the local branch, fall back to the remote-tracking one.
if git show-ref --verify --quiet "refs/heads/$base"; then
  base_ref=$base
elif git show-ref --verify --quiet "refs/remotes/origin/$base"; then
  base_ref=origin/$base
else
  base_ref=MISSING
fi
echo "base_ref=$base_ref"

if [ "$base_ref" != MISSING ]; then
  count=$(git rev-list --count "$base_ref..$head_ref" 2>/dev/null || echo 0)
else
  count=0
fi
echo "commit_count=$count"

# gh availability and an existing PR for this branch.
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  echo "gh_ok=yes"
  echo "existing_pr=$(gh pr view "$branch" --json url --jq .url 2>/dev/null)"
else
  echo "gh_ok=no"
  echo "existing_pr="
fi

echo "--- commits ---"
[ "$base_ref" != MISSING ] && git log --reverse --format='%h %s' "$base_ref..$head_ref" 2>/dev/null

echo "--- uncommitted ---"
git status --short

echo "--- sensitive ---"
# Files touched by the PR whose names suggest secrets or local data.
# Example/template env files are allowed: they are meant to be committed.
if [ "$base_ref" != MISSING ]; then
  git diff --name-only "$base_ref...$head_ref" 2>/dev/null | grep -Ei \
    -e '(^|/)\.env($|\.)' \
    -e '\.(sqlite|sqlite3|db|pem|key|p12|pfx|keystore|jks)$' \
    -e '(^|/)data/' \
    -e '(^|/)id_(rsa|ed25519|ecdsa)' \
    -e '(^|/)(credentials|secrets?)(\.|$|/)' \
  | grep -Eiv '(^|/)\.env\.(example|sample|template|dist)$'
fi
exit 0
