---
name: pr
description: Push the current (or named) branch and open a GitHub pull request with a title and description written from the branch's commits. Use whenever the user asks to open, create or raise a PR or pull request, says "push this and make a PR", "send it for review" or "open a PR into develop", even if they don't type /pr.
argument-hint: ["<pr-title>"] [branch-name] [base-branch]
allowed-tools: Bash(bash .claude/skills/pr/scripts/preflight.sh:*), Bash(git branch:*), Bash(git status:*), Bash(git log:*), Bash(git diff:*), Bash(git remote:*), Bash(git checkout -b:*), Bash(git switch:*), Bash(git push -u origin:*), Bash(gh auth status), Bash(gh pr create:*), Bash(gh pr view:*), Bash(gh pr edit:*)
---

# Open a GitHub pull request

Invoking this skill is the user's go-ahead to push **one branch** and open **one PR**.
Anything beyond that — merging, force-pushing, committing, deleting branches — changes
shared history or the user's work, so it stays out of scope even if it looks helpful.

## Files in this skill

- `scripts/preflight.sh` — read-only check of the repo state. Run it first; it replaces
  five separate git/gh calls and the secret-file check.
- `templates/pr-body.md` — the PR description template. Read it in step 5.
- `examples/titles.md` — worked examples of generated titles. Read it only when you
  have to generate a title and the commits are mixed or ambiguous.
- `evals/cases.md` — test scenarios for whoever edits this skill. Not needed when
  opening a PR.

## Arguments

`$ARGUMENTS` is parsed positionally:

1. **PR title** (optional, quoted if it has spaces). A title the user gives is used
   verbatim — they chose those words. If missing, generate one (see "Title").
2. **Branch** (optional) — the branch the PR comes _from_. Default: current branch.
3. **Base** (optional) — the branch the PR targets. Default: `develop`, the repo's
   integration branch (`master` only holds a README stub, so PRs into it are mistakes).

If only one argument is given and it looks like a branch name (contains `/`, no
spaces, not quoted), treat it as the branch, not the title. Reject a branch name that
is empty, has spaces or starts with `-`: git would misread it as an option.

## Workflow

### 1. Preflight

```bash
bash .claude/skills/pr/scripts/preflight.sh <branch> <base>
```

It prints `key=value` lines plus `commits`, `uncommitted` and `sensitive` blocks.
Decide from its output:

| Output                      | Action                                                                                                             |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `branch_valid=no`           | Stop: empty name, spaces or leading `-`.                                                                           |
| `same_branch=yes`           | Stop: a PR from a branch into itself is meaningless.                                                               |
| `remote_url=` empty         | Stop: no `origin`. Don't invent a URL.                                                                             |
| `base_ref=MISSING`          | Stop and ask which base they meant.                                                                                |
| `commit_count=0`            | Stop: nothing to put in a PR. Don't push an empty branch.                                                          |
| `sensitive` block not empty | Stop and name the files. Once pushed, a secret is in the remote's history and has to be rotated, not just deleted. |
| `existing_pr=<url>`         | Don't create a duplicate. Report the URL and ask whether to update its description (`gh pr edit`).                 |
| `gh_ok=no`                  | Continue without `gh` — see step 6 fallback.                                                                       |

### 2. Get onto the right branch

- `branch_exists=no` → `git checkout -b <branch>` from current HEAD; say which commit
  it starts from.
- `on_branch=no` and the branch exists → **ask** before `git switch`: uncommitted
  changes would travel with the switch and end up somewhere the user didn't expect.

### 3. Uncommitted work

If the `uncommitted` block is not empty, the PR will contain only committed work.
Tell the user, list the paths in one line and suggest `/commit` first. Continue only
if they want the PR as is. Don't stage or commit anything yourself.

### 4. Push

```bash
git push -u origin <branch>
```

Plain push only. If it's rejected because the remote has commits you don't, stop and
explain: `--force` would silently delete someone else's work, so that decision is the
user's.

### 5. Title and description

Read the changes:

```bash
git log <base_ref>..HEAD --format='%s%n%n%b'
git diff <base_ref>...HEAD --stat
```

**Title** (only if the user gave none) — Conventional Commits, the same format as the
repo's commits: `<type>(<scope>)<!>: <subject>`.

- **Type**: the most significant intent across all commits:
  `feat` > `fix` > `perf` > `refactor` > `docs` > `test` > `build` > `ci` > `chore`.
- **Scope**: the one scope the commits share; if they span areas, omit it rather than
  invent a vague one.
- **Subject**: imperative, lowercase, no period, ≤ 50 chars (hard limit 72). It
  summarises the **whole PR**, not the newest commit — reviewers read the title as the
  PR's purpose.
- `!` if any commit has a breaking change.
- Never the branch name (`Feature/skills`).

See `examples/titles.md` for tricky cases. Use the generated title without asking and
mention it in the report so the user can change it.

**Description** — fill `templates/pr-body.md`. Explain _what and why_, not a list of
hashes. Copy breaking-change wording from any `BREAKING CHANGE:` footer. Never include
secrets or `.env` contents.

### 6. Create the PR

Pass the body through a single-quoted heredoc so backticks and `$` stay literal:

```bash
gh pr create --base <base> --head <branch> --title "<title>" --body-file - <<'EOF'
<filled template>
EOF
```

No reviewers, labels, assignees or `--draft` unless asked (`--draft` only when they
say "draft"). No merge, no auto-merge.

**Fallback when `gh_ok=no`:** the push has already happened; give the user the compare
URL from `git push` output (or `https://github.com/<owner>/<repo>/pull/new/<branch>`),
plus the title and the filled description to paste.

### 7. Report

Briefly: PR URL, title (say if generated), `<branch>` → `<base>`, number of commits,
and anything left out on purpose (e.g. "3 uncommitted files not included").
