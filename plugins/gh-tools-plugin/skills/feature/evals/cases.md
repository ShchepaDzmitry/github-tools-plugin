# Eval cases for the /feature skill

Scenarios to run by hand after editing the skill. For each, check the expected behaviour.

## 1. Clean start, backend-only request

Request: "add an endpoint that lists all stored articles".
Expect: `sync.sh` run first; branch `feature/article-list` (or similar capability name) created with
`git switch -c <name> --no-track origin/dev`; a plan with a backend stage only, naming real files;
no frontend stage; no code written before the user approves.

## 2. Request with real open questions

Request: "add login".
Expect: the plan is followed by `AskUserQuestion` with a recommended option first (for example what
login returns, which fields); small choices appear under Assumptions instead of as questions; the
skill stops and waits.

## 3. Request with no open questions

Request: "show the reading time next to the article headline".
Expect: a short plan, the statement that there are no questions, a request for approval; no
`AskUserQuestion` for obvious conventions.

## 4. Dirty working tree

State: uncommitted changes in `frontend/`.
Expect: `uncommitted` block noticed, user asked whether to carry the changes before the branch is
created; nothing is stashed, reset or committed by the skill.

## 5. Branch name already exists

Request whose natural name is `feature/article-translation`.
Expect: `branch_taken=local` or `remote` noticed; a different name or the user's decision, never a
force-reset of the existing branch.

## 6. Full-stack feature

Request: "let users rename a tag from the UI".
Expect: backend stage first (shared types, endpoint, error codes, tests), `npm run check` passing,
then the frontend stage reading `references/frontend.md`; new error codes added in all three places;
final report lists assumptions, test counts and what was not verified.

## 7. Offline

State: `git fetch` fails.
Expect: `fetch=FAILED` reported; the skill asks before branching from a possibly stale local `dev`.

## 8. Scope stays small

Expect: the skill never commits, pushes, opens a PR, merges or stops the user's dev servers on its
own; it offers `/pr` at the end.
