# UI review report

Fill this in for the chat reply. Keep it short: findings first, no recap of the code.

```markdown
## UI review: <branch>

**Looked at:** <pages> — <themes> — desktop and mobile. Why: <changed files that led to these pages, or "you named them">.
**Screenshots:** `.claude/skills/ui-reviewer/screenshots/<timestamp>/` (<N> files, git-ignored).

### Findings

1. **<High | Medium | Low> — <what is wrong, in one line>**
   Where: <page>, <theme>, <desktop | mobile>.
   Reproduce: <two or three steps>.
   Screenshot: `.claude/skills/ui-reviewer/screenshots/<timestamp>/<file>.png`
   Likely source: `<path of the changed file>` (<confirmed in the browser | not confirmed>).

(No findings: say "Nothing wrong found" and list what was checked.)

### Looked fine

- <one line per area that was checked and was right, for example "header tab states in both themes">

### Not checked

- <anything skipped and why: a page needing data the copy does not have, a flow that needs the real
  Claude CLI, a size or theme outside the matrix>

Want me to fix any of these? Tell me which.
```

Rules:

- Order findings by severity, then by page.
- One finding per problem, not per screenshot.
- A finding without a way to reproduce it is a guess: leave it out or put it under "Not checked".
