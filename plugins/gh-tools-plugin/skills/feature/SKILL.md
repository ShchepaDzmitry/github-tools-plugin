---
name: feature
description: Start and build a new feature or fix in this project. Fetches the latest dev, creates a well-named branch from it, turns the request into an implementation plan (asking only the questions that change the work), and after the user answers, implements it following the project's backend (NestJS) or frontend (Angular) conventions. Use whenever the user asks to add, build, implement, change or fix something in the app, says "new feature", "let's add ...", "start working on ...", or wants a plan for a change, even if they don't type /feature.
argument-hint: '<what to build or change>'
allowed-tools: Bash(bash .claude/skills/feature/scripts/sync.sh:*), Bash(git fetch origin:*), Bash(git switch -c:*), Bash(git branch:*), Bash(git status:*), Bash(git log:*), Bash(git diff:*)
---

# Build a feature

Invoking this skill is the user's go-ahead to **create one local branch** and to **implement the
agreed plan** in it. Everything that changes shared state stays out of scope unless the user asks:
committing, pushing, opening a PR (use `/pr`), merging, deleting branches, stopping their dev
servers.

## Files in this skill

- `scripts/sync.sh` — fetches `origin/dev` and reports the repo state. Run it first.
- `templates/plan.md` — the shape of the implementation plan. Read it in step 3.
- `references/backend.md` — conventions for NestJS work. Read it before touching `backend/`.
- `references/frontend.md` — conventions for Angular work. Read it before touching `frontend/`.
- `evals/cases.md` — test scenarios for whoever edits this skill. Not needed to build a feature.

## Workflow

### 1. Fetch the latest dev

```bash
bash .claude/skills/feature/scripts/sync.sh dev
```

It prints `key=value` lines and an `uncommitted` block. Decide from them:

| Output                     | Action                                                                                             |
| -------------------------- | -------------------------------------------------------------------------------------------------- |
| `fetch=FAILED`             | Say so. Branch from the local `dev` only if the user agrees; the base may be out of date.          |
| `base_ref=MISSING`         | Stop and ask which branch to start from.                                                           |
| `uncommitted` block filled | Those changes would travel into the new branch. Ask: carry them, or deal with them first.          |
| `current_has_unmerged=yes` | The current branch has commits that are not in dev. Mention it; the new branch won't contain them. |

The base is always `origin/dev` (the repo flow is `master` -> `dev` -> `feature/*`). Do not touch
the local `dev` branch.

### 2. Name and create the branch

Derive the name from the request, not from today's wording:

- `feature/<slug>` for new behaviour, `fix/<slug>` for a bug fix.
- 2 to 4 lowercase ASCII words joined by `-`, at most 40 characters, naming the capability
  (`feature/article-translation`, `fix/regenerate-confirmation`), not the task ("add button").
- If the work has a backend and a frontend part that the user wants as separate PRs, use
  `<slug>-backend` and `<slug>-frontend`. Otherwise one branch holds both.

Check the name is free (`bash .claude/skills/feature/scripts/sync.sh dev <name>` prints
`branch_taken=`), then create it from the fetched base without tracking it:

```bash
git switch -c <name> --no-track origin/dev
```

Say which branch you created and the commit it starts from.

### 3. Plan, and ask what you need

Read the code the change touches before planning (the module, its tests, a similar feature) so the
plan names real files. Decide which side is involved: `backend/`, `frontend/`, `shared/` or
several. Then write the plan in chat using `templates/plan.md`: goal, what is in and out of scope,
the split into backend and frontend stages, API and shared types, tests, docs, risks.

Questions:

- Ask only about decisions that change what you build and that you cannot settle from the request,
  the code or `CLAUDE.md`. Do not ask about things with an obvious convention.
- Put them in `AskUserQuestion` (up to four per call, two to four options each). Put your
  recommendation first, marked "(Recommended)", and say what each option costs.
- Settle small choices yourself, list them under "Assumptions" in the plan and let the user
  overrule them.
- If there are no real questions, say so and ask for approval of the plan instead.

**Stop after the plan.** Do not write feature code until the user has answered the questions or
approved the plan. If the answers change the plan materially, show the revised version first.

### 4. Implement

Work in the stages the plan names, backend first when both sides are involved (the frontend needs
the API). Before editing a side, read its reference file and follow it. For every stage:

1. Shared types first (`shared/src/index.ts`, types only), then the implementation.
2. Tests in the same change: unit tests beside the code, HTTP tests for new endpoints, component
   and store tests for the UI. Cover the failure and edge cases the plan lists, not only the happy
   path.
3. `npx prettier --write` on the changed files, then `npm run check` (lint, format, build, unit and
   HTTP tests). Fix what it reports; do not skip a failing step.

If you hit something the plan did not foresee and it changes scope, stop and tell the user instead
of widening the work quietly.

### 5. Verify and report

- Try the feature for real when it is cheap: start the built backend on another port with a
  throwaway data folder (see the references), call it, then stop it and delete what it created. Do
  not stop the user's dev servers without asking.
- Report: the branch, what was built per stage, the `npm run check` result with test counts, the
  assumptions you made, and anything you could not verify (for example, behaviour that needs the
  real Claude CLI or a browser).
- Leave the work uncommitted. Offer to commit it (one commit per plan stage) and to open the PR
  with `/pr`, targeting `dev`.
