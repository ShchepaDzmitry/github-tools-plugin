# Frontend conventions (Angular, `frontend/`)

Read `CLAUDE.md` first; it overrides `PROJECT_CONTEXT.md`.

## Code

- Standalone components, signals and `ChangeDetectionStrategy.OnPush`. Use `input()`, `output()`,
  `computed()`, `signal()` and `inject()`; no NgModules, no constructor injection, no `@Input()`.
- Each component is a folder with `name.ts`, `name.html`, `name.scss` and `name.spec.ts`
  (`templateUrl` / `styleUrl`, not inline). Selector prefix is `app-`.
- Layout: `features/<feature>/` holds the page, its child components and a store service
  (`summarize-store.ts`) provided on the page (`providers: [Store]`). HTTP calls go in
  `core/api/*-api.ts` services (`providedIn: 'root'`, `HttpClient`); helpers shared between features
  go in `shared/`. Routes live in `app.routes.ts`; route params bind to inputs
  (`withComponentInputBinding`).
- State lives in the store as signals. Components receive data through inputs and report actions
  through outputs; they do not call the API directly.
- Errors: convert failures with `toApiError(e)` and show text through `errorMessage(code)` from
  `shared/error-messages.ts`. Backend error codes come from `@yts/shared`; `ClientErrorCode` adds
  `NETWORK`. Never show a raw server message as the only explanation.
- Types come from `@yts/shared` (types only). Do not copy a backend type into the frontend. Rules
  that exist on both sides (for example password rules) are written twice, each with tests.
- UI states to handle for every async action: idle, loading (disable the control, show progress),
  error (message + a way to retry), success, and empty.
- Accessibility is enforced by the linter: a `click` handler needs a real `<button>` or a key
  handler plus focus; give dialogs `role="alertdialog"`/`aria-modal` and labels, move focus into
  them, close on Escape; use `role="status"` / `aria-live` for changing text; label every input.
- Styles use the CSS variables in `src/styles.scss` (`--surface`, `--border`, `--primary`, ...) so
  dark mode works; the layout must work at phone width.
- Destructive actions (delete, regenerate, overwrite) ask for confirmation first and say exactly
  what is lost.
- Forms: validate on the client for convenience (the server validates again). Show field errors
  after the field is touched, keep the submit disabled while a request runs, and never keep a
  password in a store, in the URL or in `localStorage`.

## Tests

- Vitest through Angular's runner: `npm run test:ci -w frontend` (part of `npm test`).
  `TestBed` + `ComponentFixture`; call `fixture.componentRef.setInput(...)` for inputs and
  `fixture.detectChanges()` after each change.
- Store tests replace `SummaryApi` / `JobEvents` with `vi.fn()` fakes and drive job snapshots through
  a `Subject`. Component tests click real buttons and assert on rendered text and emitted outputs.
- Test the error and cancel paths, not only success.

## Editing notes

- Working copies use CRLF line endings. The Edit tool handles that. A script that does
  find-and-replace must normalise `\n` to `\r\n` before matching, or it will not match.
- Run `npx prettier --write` on changed files, including new untracked folders (pass the folder
  path), before `npm run check`; `format:check` is part of it.
- The dev server (`ng serve`) rebuilds on save, so the user sees changes on reload. A backend route
  added in the same change needs a backend restart; say so in the report.
