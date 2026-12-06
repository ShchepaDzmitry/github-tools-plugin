# Generated PR titles — worked examples

Read this only when the commits are mixed or ambiguous. Each case shows the commits
on the branch (oldest first), the right title, and why.

## 1. Several features in one scope

```
chore(skills): restrict commit skill tools
feat(skills): add standup skill
feat(skills): add pr skill
```

✅ `feat(skills): add standup and pr skills`
❌ `feat(skills): add pr skill` — describes only the newest commit.
The `chore` doesn't change the type: `feat` outranks it.

## 2. A single commit

```
fix(binance): retry order on 429 rate limit
```

✅ `fix(binance): retry order on 429 rate limit` — one commit, its subject is the PR.

## 3. Commits across several areas

```
feat(auth): add refresh token rotation
fix(settings): persist theme after reload
docs: update README setup section
```

✅ `feat: add refresh token rotation and fix theme persistence`
No scope: the commits don't share one, and a vague scope like `(app)` or `(misc)`
tells the reviewer nothing.

## 4. A breaking change

```
refactor(api): rename /orders to /trades

BREAKING CHANGE: /orders endpoint removed, clients must call /trades
```

✅ `refactor(api)!: rename orders endpoint to trades`
The `!` flags it in the PR list; the footer wording goes into the Notes section of the
description verbatim.

## 5. Fix plus its test

```
test(binance): cover partial fill case
fix(binance): handle partial fills in order sync
```

✅ `fix(binance): handle partial fills in order sync`
The test supports the fix — `fix` outranks `test`, and the subject is about the fix.

## 6. Subject too long

Draft: `feat(settings): add settings page with theme toggle, language picker and notification preferences` (97 chars)

✅ `feat(settings): add settings page` (33 chars)
Details go into the description's Summary, not the title.

## Anti-patterns

| Title                                  | Problem                                     |
| -------------------------------------- | ------------------------------------------- |
| `Feature/settings`                     | branch name, not a title                    |
| `feat(settings): Added settings page.` | past tense, capital letter, trailing period |
| `update stuff`                         | no type, says nothing                       |
| `feat(misc): various changes`          | invented scope, vague subject               |
