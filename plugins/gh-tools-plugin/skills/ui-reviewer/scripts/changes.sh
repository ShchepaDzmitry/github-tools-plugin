#!/usr/bin/env bash
# List the changed frontend files and the pages they affect, for the /ui-reviewer skill.
# Usage: changes.sh [base]      (default: origin/dev)
# Prints key=value lines and a `files` block. Read-only: no fetch, no checkout, no write.
# Changed = committed on this branch since the base, plus uncommitted and new files.

set -u

base=${1:-origin/dev}

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "error=not a git repository"
  exit 1
fi

echo "current_branch=$(git branch --show-current 2>/dev/null)"
if ! git rev-parse --verify --quiet "$base" >/dev/null; then
  echo "base_ref=MISSING"
  committed=""
else
  echo "base_ref=$base"
  committed=$(git diff --name-only "$base"...HEAD -- frontend shared 2>/dev/null)
fi

uncommitted=$(git diff --name-only HEAD -- frontend shared 2>/dev/null)
untracked=$(git ls-files --others --exclude-standard -- frontend shared 2>/dev/null)
files=$(printf '%s\n%s\n%s\n' "$committed" "$uncommitted" "$untracked" | sed '/^$/d' | sort -u)

backend=$(
  {
    [ -n "$committed" ] && git diff --name-only "$base"...HEAD -- backend 2>/dev/null
    git diff --name-only HEAD -- backend 2>/dev/null
    git ls-files --others --exclude-standard -- backend 2>/dev/null
  } | sed '/^$/d' | sort -u
)
[ -n "$backend" ] && echo "backend_changed=yes" || echo "backend_changed=no"

if [ -z "$files" ]; then
  echo "frontend_files=0"
  echo "only_tests=no"
  echo "pages="
  echo "--- files ---"
  exit 0
fi

echo "frontend_files=$(printf '%s\n' "$files" | wc -l | tr -d ' ')"

pages=""
all=no
visible=0
add() { case " $pages " in *" $1 "*) ;; *) pages="$pages $1" ;; esac; }

while IFS= read -r f; do
  case "$f" in
    *.spec.ts) continue ;;
  esac
  visible=$((visible + 1))
  case "$f" in
    frontend/src/app/features/summarize/*) add "/"; add "/article/:id" ;;
    frontend/src/app/features/articles/*) add "/articles" ;;
    frontend/src/app/features/profile/*) add "/profile" ;;
    frontend/src/app/features/auth/login-page/*) add "/login" ;;
    frontend/src/app/features/auth/register-page/*) add "/register" ;;
    frontend/src/app/features/auth/*) add "/login"; add "/register" ;;
    # The shell, the design tokens, the theme, shared helpers and types touch every page.
    frontend/src/app/app.*|frontend/src/styles.scss|frontend/src/index.html) all=yes ;;
    frontend/src/app/core/*|frontend/src/app/shared/*|shared/*) all=yes ;;
    frontend/*) all=yes ;;
  esac
done <<EOF
$files
EOF

if [ "$visible" -eq 0 ]; then
  echo "only_tests=yes"
else
  echo "only_tests=no"
fi

if [ "$all" = yes ]; then
  echo "pages=ALL"
else
  echo "pages=${pages# }"
fi

echo "--- files ---"
printf '%s\n' "$files"
