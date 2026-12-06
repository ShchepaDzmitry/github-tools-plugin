#!/usr/bin/env bash
# Fetch the base branch and report the repo state for the /feature skill.
# Usage: sync.sh [base] [candidate-branch]
# Prints key=value lines, then an `uncommitted` block. The only thing it changes is the
# remote-tracking ref origin/<base> (git fetch); no checkout, no merge, no push.

set -u

base=${1:-dev}
candidate=${2:-}

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "error=not a git repository"
  exit 1
fi

current=$(git branch --show-current 2>/dev/null)
echo "current_branch=${current:-DETACHED}"
echo "base=$base"
echo "remote_url=$(git remote get-url origin 2>/dev/null)"

if git fetch --quiet origin "$base" 2>/dev/null; then
  echo "fetch=ok"
else
  echo "fetch=FAILED"
fi

if git show-ref --verify --quiet "refs/remotes/origin/$base"; then
  base_ref="origin/$base"
  echo "base_ref=$base_ref"
  echo "base_commit=$(git log -1 --format='%h %s' "$base_ref")"
  # Commits on the current branch that dev does not have.
  extra=$(git rev-list --count "$base_ref..HEAD" 2>/dev/null || echo 0)
  echo "current_extra_commits=$extra"
  [ "${extra:-0}" -gt 0 ] && echo "current_has_unmerged=yes" || echo "current_has_unmerged=no"
else
  echo "base_ref=MISSING"
fi

if [ -n "$candidate" ]; then
  case "$candidate" in
    ""|-*|*" "*) echo "branch_valid=no" ;;
    *) echo "branch_valid=yes" ;;
  esac
  if git show-ref --verify --quiet "refs/heads/$candidate"; then
    echo "branch_taken=local"
  elif git show-ref --verify --quiet "refs/remotes/origin/$candidate"; then
    echo "branch_taken=remote"
  else
    echo "branch_taken=no"
  fi
fi

echo "--- uncommitted ---"
git status --short
