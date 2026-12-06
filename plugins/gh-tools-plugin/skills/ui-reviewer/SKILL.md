---
name: ui-reviewer
description: Check the frontend changes of this project in a real browser with the Playwright MCP, and report what looks or behaves wrong. Use ONLY when the user explicitly asks to review, check, verify or look at the UI or the frontend changes in the browser ("review the UI", "check my frontend changes", "look at the profile page in the browser", "does the dark mode look right"), or types /ui-reviewer. Never run it on your own after editing code, and never for backend-only work.
argument-hint: '[pages: / /articles /profile /login /register | all] [--quick | --full]'
allowed-tools: Bash(bash .claude/skills/ui-reviewer/scripts/changes.sh:*), Bash(bash .claude/skills/ui-reviewer/scripts/stack.sh:*), Bash(git status:*), Bash(git diff:*), Bash(git log:*), Bash(git branch:*), mcp__playwright__browser_navigate, mcp__playwright__browser_snapshot, mcp__playwright__browser_take_screenshot, mcp__playwright__browser_click, mcp__playwright__browser_fill_form, mcp__playwright__browser_type, mcp__playwright__browser_press_key, mcp__playwright__browser_hover, mcp__playwright__browser_select_option, mcp__playwright__browser_resize, mcp__playwright__browser_emulate_media, mcp__playwright__browser_evaluate, mcp__playwright__browser_console_messages, mcp__playwright__browser_network_requests, mcp__playwright__browser_wait_for, mcp__playwright__browser_tabs, mcp__playwright__browser_close
---

# Review the frontend in the browser

Invoking this skill is the user's go-ahead to **run a throwaway copy of the app** and **look at it in
the Playwright browser**. It reports; it does not fix. Everything else stays out of scope unless the
user asks: editing code, committing, stopping or touching the user's own dev servers (ports 3000 and
4200), using the user's real account or data.

## Files in this skill

- `scripts/changes.sh` — read-only: lists the changed frontend files and the pages they affect.
- `scripts/stack.sh` — starts, stops and reports the throwaway app copy (backend on 3100, frontend
  on 4300, scratch database, a `reviewer` user).
- `references/checks.md` — the review matrix, the browser recipes and what counts as a finding.
  Read it before step 4.
- `screenshots/` — where the review puts its screenshots, one folder per run. Git-ignored; created
  on first use.
- `templates/report.md` — the shape of the report. Read it in step 6.
- `evals/cases.md` — test scenarios for whoever edits this skill. Not needed for a review.

## Arguments

`$ARGUMENTS` is optional and read loosely:

- **Pages**: route paths (`/`, `/articles`, `/profile`, `/login`, `/register`; `/article/:id` is the
  summarize page showing a stored article) or `all`. Without pages, the changed files decide.
- **Screens**: every review checks **two screen types, desktop (1400x900) and mobile (390x844)**,
  whatever the depth.
- **Depth**: `--quick` = changed pages, the current theme, on both screens. `--full` = every page in
  every theme on both screens. Default (neither): the changed pages in **light and dark** themes on
  both screens, plus console errors and the keyboard check.

If the user describes what to look at in words ("the filter on the articles page, on a phone"), that
wins over the defaults.

## Workflow

### 1. Decide what to review

```bash
bash .claude/skills/ui-reviewer/scripts/changes.sh
```

It prints `key=value` lines and a `files` block. The base is `origin/dev` (committed work on the
branch plus uncommitted and new files). Decide from it:

| Output                | Action                                                                                                                                       |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| `base_ref=MISSING`    | Say so; review the uncommitted files only, or the pages the user names.                                                                      |
| `frontend_files=0`    | Nothing to look at. Say so and ask which pages to review; do not invent work.                                                                |
| `only_tests=yes`      | Only spec files changed: no visible change. Say so and stop unless the user names pages.                                                     |
| `pages=ALL`           | A shared file (shell, tokens, theme, API, shared types) changed: review `/` and `/articles` and `/profile`, plus `/login` for shell changes. |
| `backend_changed=yes` | The copy is built from the current backend too; mention it in the report.                                                                    |

Say in one line what you are going to look at and why (which files led to which pages).

### 2. Check the browser tools

The Playwright MCP tools are deferred. Load them in one call:
`ToolSearch` with `select:mcp__playwright__browser_navigate,mcp__playwright__browser_snapshot,mcp__playwright__browser_take_screenshot,mcp__playwright__browser_click,mcp__playwright__browser_fill_form,mcp__playwright__browser_press_key,mcp__playwright__browser_resize,mcp__playwright__browser_emulate_media,mcp__playwright__browser_evaluate,mcp__playwright__browser_console_messages,mcp__playwright__browser_network_requests,mcp__playwright__browser_wait_for,mcp__playwright__browser_close`.

If they do not load, stop. Tell the user the server is missing or failed to connect and how to add
it (`claude mcp add --scope project --transport stdio playwright -- npx @playwright/mcp@latest`,
then restart Claude Code and approve it). Do not fall back to a hand-written browser script.

### 3. Start the throwaway copy

```bash
bash .claude/skills/ui-reviewer/scripts/stack.sh start
```

It builds the backend, starts it and `ng serve` on other ports, with a scratch database, copies of
`output/` and `config/tags.json` under `tmp/ui-review/`, and **no working Claude CLI** (so nothing
can spend the user's subscription). It prints `url=`, `user=` and `password=`. If a port is busy it
says so: set `UI_REVIEW_BE_PORT` / `UI_REVIEW_FE_PORT` and try again, never stop what is on it.
If `start` fails, show the tail of the log it names and stop.

### 4. Review

Follow `references/checks.md`. In short, for every page, theme and size in the matrix: sign in
through the form (the session lives in memory, so reloading signs out: navigate by clicking links),
take a screenshot into `.claude/skills/ui-reviewer/screenshots/<timestamp>/`, **look at it** (`Read` the PNG; the screenshot
tool only saves the file), read the console, and run the checks for the kind of change.

Never submit the summarize form, press Regenerate, Translate or a delete/confirm button, or add or
remove tags: those actions are for the real app. A failure of the fake Claude is expected, not a
finding.

### 5. Clean up, always

Whatever happened, finish with:

```bash
bash .claude/skills/ui-reviewer/scripts/stack.sh stop
```

and `browser_close`. Check `stack.sh status` says both ports are free. Do not stop anything the skill
did not start.

### 6. Report

Use `templates/report.md`: what was reviewed (pages, themes, sizes), findings ordered by severity
with the screenshot path and the likely source file, what looked fine, and what you could not check.
Findings come from what you saw, not from reading code; say how to reproduce each one.

**Report only.** Do not edit code. End by asking which findings the user wants fixed. Leave the
screenshots in `.claude/skills/ui-reviewer/screenshots/` (git-ignored) and name the run folder.
