# Review checks

Read `frontend.md` in `.claude/skills/feature/references/` for the code conventions the UI is built
on. This file says what to look at in the browser and how.

## The matrix

Every review looks at **two screen types, desktop and mobile**. Default: the pages `changes.sh`
names (or the ones the user named), each in

| Theme | Size             |
| ----- | ---------------- |
| light | desktop 1400x900 |
| dark  | desktop 1400x900 |
| light | mobile 390x844   |
| dark  | mobile 390x844   |

`--quick` = the current theme on both screens (two cells). `--full` = every page above in every
cell. A user who names one screen in words ("on a phone") gets just that one.

Pages and how to reach them (the session is held in memory, so a reload signs out; move between
pages by clicking, not by typing a URL, once signed in):

| Page             | Route          | How to reach it                                                    |
| ---------------- | -------------- | ------------------------------------------------------------------ |
| Sign in          | `/login`       | open the URL while signed out                                      |
| Register         | `/register`    | open the URL while signed out, or the Register tab                 |
| Summarize        | `/`            | sign in; the Summarize tab                                         |
| A stored article | `/article/:id` | Articles tab, then a row; needs an article in the copied `output/` |
| Articles         | `/articles`    | the Articles tab                                                   |
| Profile          | `/profile`     | the user pill in the header                                        |

## Browser recipes

- **Open the app:** `browser_navigate` to the `url=` that `stack.sh start` printed. It is
  `http://localhost:<port>` (use `localhost`, not `127.0.0.1`: the dev server listens on IPv6).
- **Size:** `browser_resize` (width, height).
- **Sign in:** go to `/login`, `browser_fill_form` the `#login-username` and `#login-password` fields
  with the `user=` and `password=` from `stack.sh`, then click the submit button.
- **Theme:** the header has a round button (`.theme-toggle`, label "Switch to the dark theme" /
  "Switch to the light theme"). Click it, then confirm with
  `browser_evaluate` `() => document.documentElement.dataset.theme`. To start from the system
  setting instead, call `browser_emulate_media` with `colorScheme` and clear the saved pick:
  `() => localStorage.removeItem('yts.theme')`, then reload (which signs out; sign in again).
  The pick is remembered per browser, so reset it before the next cell of the matrix.
- **Screenshot:** `browser_take_screenshot` with `filename`
  `.claude/skills/ui-reviewer/screenshots/<timestamp>/<page>-<theme>-<screen>.png` (for example
  `articles-dark-mobile.png`; `/` is `summarize`; the screen is `desktop` or `mobile`). The
  timestamp is the run, for example `20261102-1612`; use the same folder for the whole review. `fullPage: true` for pages longer than the window. Then `Read` the file and
  look at it: the tool only saves it.
- **Structure:** `browser_snapshot` gives the accessibility tree; use it to find elements to click
  and to check labels, headings and roles without guessing selectors.
- **Console and network:** `browser_console_messages` (errors and warnings) and
  `browser_network_requests` (failed requests: status 4xx/5xx other than expected ones).
- **Overflow:** `browser_evaluate`
  `() => ({ scrollW: document.documentElement.scrollWidth, innerW: window.innerWidth })`;
  a page wider than the window at 390px is a finding (horizontal scroll).
- **Focus and keyboard:** `browser_press_key` with `Tab` / `Shift+Tab` / `Enter` / `Escape`, then a
  snapshot or `browser_evaluate` `() => document.activeElement.outerHTML.slice(0, 160)`.

## What to check

For **every** page in the matrix:

1. **Looks right:** nothing overlaps, is cut off or touches the screen edge without padding; text is
   readable on its background (use the screenshot, not the code); the header tabs keep their
   states (white at rest, faint tint on hover, solid lime when open); cards and fields use the
   theme's colours; nothing is still light in dark mode or the other way round.
2. **Phone width:** no horizontal scroll, controls at least about 40px tall, the header wraps
   without hiding a tab, long names truncate instead of breaking the layout.
3. **Console:** no errors and no Angular warnings (for example `NG0...`). Expected noise: a failed
   Google Fonts request when offline, and failures caused by the fake Claude CLI.
4. **Keyboard:** Tab reaches every control in a sensible order with a visible focus ring; Enter or
   Space activates buttons; Escape closes anything that overlays the page.
5. **Labels:** every input has a label, icon-only buttons have an accessible name, headings do not
   skip levels, changing text (counts, results) uses `role="status"` or `aria-live`.

Then, by what changed:

| Changed area             | Also check                                                                                                                                                                  |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Header, tokens, theme    | all four matrix cells on `/` and `/articles`; the toggle changes the theme at once and keeps it after a link click; the signed-out header on `/login`                       |
| Articles page            | filters (type in the title box, pick a channel, toggle tags, Clear filters), the empty result, Collapse all / Expand all, channel sections open and close                   |
| Profile page             | the three tiles, the bar chart and its "Show as table" switch, the empty state for an account with no articles (the `reviewer` user has the copied articles)                |
| Summarize page / article | the form's validation text for a bad link (type `abc`, tab away; do **not** submit a real link), an opened stored article, the tag editor layout, the Download button label |
| Login / Register         | validation messages after leaving an empty field, the disabled state while submitting, the error text for a wrong password                                                  |
| Forms in general         | error text is near the field and is announced; no password is shown or kept in the page                                                                                     |

## What not to do

- Do not submit the summarize form with a real link, press Regenerate, Translate or a confirm
  button, add or remove tags, or log out and back in with the user's own account.
- Do not change files. A finding is a report, not a fix.
- Do not stop or restart anything on ports 3000 or 4200.

## What counts as a finding

| Severity | Meaning                                                                                                                            |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| High     | Broken: a console error, a control that does nothing, content unreadable or cut off, a layout that cannot be used at phone width   |
| Medium   | Wrong but usable: low contrast, a state that does not match the design, a missing label or focus ring, an overflow of a few pixels |
| Low      | Polish: spacing, alignment, wording                                                                                                |

Every finding needs: what you saw, where (page, theme, size), how to reproduce it in two or three
steps, the screenshot path, and the most likely source file from the `changes.sh` list. Do not
report something you only suspect from reading code; say it was not confirmed in the browser.
