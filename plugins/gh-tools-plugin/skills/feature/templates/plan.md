# Plan: <feature name>

**Branch:** `<branch>` (from `origin/dev` at `<short sha>`)
**Touches:** backend / frontend / shared (delete what does not apply)

## Goal

<One or two sentences: what the user can do afterwards, and why.>

## Scope

- In: <bullets>
- Out (not now): <bullets, so nobody is surprised>

## Stage 1: backend

- <module / service / endpoint, with the real file paths>
- API: `<METHOD /api/...>` request and response shapes, error codes (new codes need a status in
  `app-error.filter.ts` and a message in the frontend `error-messages.ts`)
- Config / storage: <new env vars, files, tables>
- Tests: <unit and HTTP cases, including failures and edge cases>

## Stage 2: frontend

- <components / store / API service, with the real file paths>
- UI behaviour: <states: loading, empty, error, success>
- Tests: <component and store cases>

## Shared types and docs

- `shared/src/index.ts`: <types>
- Docs: <README / `.env.example` / `CLAUDE.md` lines to update>

## Assumptions

<Small choices made without asking; the user can overrule them.>

## Risks

<What could go wrong or is hard to verify.>

## Questions

<Numbered, each with a recommended answer. Or: "None, ready for approval.">
