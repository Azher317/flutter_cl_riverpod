---
name: plan-phase
description: Plan one phase in this session and write no code. Reads docs/phases/phase-N.md, the owner's preferences, the design images, docs/api/ and the code already there, then writes docs/plans/phase-N.md and lists the owner's questions in chat. Use when the owner says "plan phase N" (/plan-phase N), right before that phase is built.
---

# Plan phase N

`N` is the argument. One session plans ONE phase, right before it is built,
and writes no code. Then the owner answers the questions and runs
`/build-phase N` in a fresh session.

## Read

- `docs/phases/phase-N.md`: what the phase must do. Missing: stop and ask the
  owner to write it.
- `docs/owner-preferences.md`, when it exists.
- The design images the phase names (`design/screens/phone/`, and tablet ones
  when there are any).
- `docs/api/` (the backend contract) and `docs/api/drafts/`.
- The code that's already there: `docs/FEATURES.md`, `docs/guides/routing.md`
  (every route), `docs/guides/widgets.md` (every shared widget), and
  `lib/l10n/arb/` for keys that exist. Read with `grep -n` and `sed -n` line
  ranges; never re-read a file.

Follow the `add-feature` skill and `docs/guides/feature-brief.md`.

## Write `docs/plans/phase-N.md`

Exactly this layout:

```markdown
# Plan: phase-N

Status: waiting for the owner. Edit anything below, answer the questions, then say "approved, /build-phase N".

Features: <name>, <name>.

## Questions for the owner

- [ ] <feature>: <question>
- [ ] Conflict: <what two features both claim>

## Shared pieces (added once, before the features)

| Feature | Kind | Name | Value |
| --- | --- | --- | --- |
| <feature> | endpoint | Endpoints.<constName> | GET /path (paged) |
| <feature> | route | RouteNames.<constName> | /path → <Screen> (signed in only) |

Strings (every language file the app ships):

| Feature | Key | <lang> | <lang> | <lang> |
| --- | --- | --- | --- | --- |
| <feature> | <key> (<placeholders>) | <text> | <text> | <text> |

## Feature: <name>

<summary: one or two sentences>

Backend: <ready / a draft in docs/api/drafts/ / fake data>.

Screens:
- **<Screen>:** <what it shows; loading, error, empty and success> Tablet: <how it lays out>

Widgets. Reuse: <list>. Improve: <widget: parameter added, why>. Add: <widget: why no existing one fits>.

Models:
- `<Model>`: <fields>

Domain: <entities, usecases>

Providers: <the @riverpod usecase and notifier providers>

Tests:
- <one line per test group>
```

One string column per ARB in `lib/l10n/arb/`. Leave out the questions section
only when there is no question.

## Rules

- Every screen has its four states: loading, error (with retry), empty and
  success, each with its exact text in the strings table.
- Never guess what only the owner can decide (wording, what a role may see,
  behaviour the design doesn't show): write it as a `- [ ]` question.
- Check that no two features claim the same route, endpoint or string key; a
  clash goes into the questions as `Conflict:`.
- Check that no string is missing a language (no empty cell).
- Names and fields, not code. Plan ONE phase only.

## Stop

After writing the file, stop. In chat, list the questions for the owner (at
most 5 at a time, plain words) and say: answer them in the file, then run
`/build-phase N` in a fresh session.
