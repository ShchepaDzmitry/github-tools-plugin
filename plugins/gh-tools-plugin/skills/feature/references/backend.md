# Backend conventions (NestJS, `backend/`)

Read `CLAUDE.md` first; it overrides `PROJECT_CONTEXT.md`. This file lists what is easy to get
wrong in this codebase.

## Code

- TypeScript strict; no `any` in domain code. The package is ESM: relative imports end in `.js`
  (`import { X } from './x.js'`).
- Inject with an explicit token on **every** constructor parameter:
  `constructor(@Inject(TagService) private readonly tags: TagService) {}`. The test runner does not
  emit decorator metadata, so an implicit injection works in `nest build` and breaks in tests.
- A class with plain constructor parameters (numbers, options) is not `@Injectable`; create it in a
  `useFactory` provider so Nest does not try to inject them.
- Anything external (yt-dlp, the Claude CLI, a database, a hasher) sits behind an interface and an
  injection token (`LLM_PROVIDER`, `USER_REPOSITORY`, `PASSWORD_HASHER`). Controllers never call
  those directly. Make repository methods async even when the implementation is synchronous.
- Layout: one folder per feature (`summaries/`, `tags/`, `auth/`, ...) with `*.module.ts`,
  `*.controller.ts`, `*.service.ts`, `*.repository.ts`. Register the module in `app.module.ts`.
- Controllers stay thin: validate with zod through `parseBody(schema, body)` from
  `common/parse-body.ts` (bad input becomes `INVALID_REQUEST`, HTTP 400), call a service, return
  plain objects. Long work runs as a job (`JobsService.enqueue`), one at a time.
- Errors: throw `AppError(code, message)`. A **new error code** needs three edits: the `ErrorCode`
  union in `shared/src/index.ts`, the status map in `common/app-error.filter.ts`, and a message in
  `frontend/src/app/shared/error-messages.ts` (the frontend build fails without it).
- Config: add the setting to `AppConfig` and `loadConfig` in `config/app-config.ts`, to
  `.env.example` and to the README settings table. Paths resolve against the repo root.
- Prompts are versioned files in `backend/src/prompts/` (`name.v1.md`, copied by `nest-cli.json`).
  Changing a prompt's behaviour means a new version, so stored output is not served as current.
- Never log passwords, tokens or transcripts. Never return a password hash.
- Windows: spawn processes without a shell (`runProcess`), kill process trees on timeout, set
  `PYTHONUTF8=1` for yt-dlp. The API listens on 127.0.0.1 only.

## Tests

- Unit tests are `src/**/*.spec.ts` beside the code (Vitest, globals on). HTTP tests are
  `backend/test/*.e2e-spec.ts` using `Test.createTestingModule({ imports: [AppModule] })` and
  supertest, with `app.setGlobalPrefix('api')`.
- An e2e test must be isolated and must never reach a real service or the real data folders. Set
  these env vars in `beforeEach` and delete them in `afterEach`: `TAGS_FILE`, `OUTPUT_DIR`,
  `CACHE_DIR` (temp dir), `DB_FILE=:memory:`, `CLAUDE_CODE_BIN=definitely-not-installed-claude`,
  `STARTUP_CHECKS=false`. Replace providers with `overrideProvider(TOKEN).useValue(fake)`; the fakes
  live in `backend/test/helpers/fakes.ts` (`FakeLlm`, `FakeMetadataProvider`, ...).
- Use a cheap password hash in tests (`new ScryptPasswordHasher({ N: 1024, r: 8, p: 1 })`).
- Cover failure paths (validation, conflicts, unknown ids, provider failure) and that nothing is
  half-saved when a step fails. Test file-system code against a temp dir, SQLite against
  `:memory:` or a temp file.
- The real Claude CLI is never called from `npm run check`. Real-model checks are a separate,
  manual step (`npm run test:integration`) and cost subscription usage; ask before running one.

## Verifying by hand

Do not stop the user's dev servers. Run the built backend next to them:

```bash
npm run build -w backend
PORT=3100 DB_FILE=<scratchpad>/smoke.db OUTPUT_DIR=<scratchpad>/out STARTUP_CHECKS=false \
  node backend/dist/main
```

Call it with `curl`, then stop it (`netstat -ano | grep :3100`, then `taskkill //PID <pid> //F`) and
delete the scratch files. Opening `data/app.db` with a relative path from a script creates it, so
use scratch paths. The user's dev server only picks up new routes after it is restarted.
