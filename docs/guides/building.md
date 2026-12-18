# Building

Always a fresh session, and one job per session. /clear after each run is
pushed and reported.

## A new phase

1. Write `docs/phases/phase-N.md`: what the phase must do and its design
   images.
2. In a fresh session, run the plan-phase skill. It writes
   `docs/plans/phase-N.md` and lists questions.
3. Answer the questions in the plan (tick them).
4. In a fresh session, run `/build-phase N`. Over 10 new screens: split with
   `--screens` or `--features`, one fresh session each.

## A small edit

A fresh session. Say what to change in plain words and name the screen. Change
the screen code, run `bin/gates.sh`, and update `docs/FEATURES.md`.

## 1–2 new features (no phase)

Write a short brief ([feature-brief.md](feature-brief.md)) with the exact
empty and error texts. Use the add-feature skill, render the screens and match
the design, then update `docs/FEATURES.md` and the API draft in
`docs/api/drafts/`.

## Run with no backend

A new app has no server yet (every `env/*.json` host is a placeholder), and a
feature waits on fake data until its backend is ready. To run the whole app on
the simulator anyway, sign-in included:

```bash
bin/flutter_quiet.sh run --dart-define-from-file=env/fake.json
```

(VS Code: the "fake backend" launch config.) Sign in with the test account:

- **Phone:** `0770 123 4567` (international format: `+964 770 123 4567`)
- **Password:** `test1234`

Any other phone or password shows the real "wrong phone or password" error.
Features on fake data (`datasources/mock/`) answer as usual; a feature already
switched to its real backend shows its error state, since there is no server.

Debug builds only: in a profile or release build the app stops at launch on
this file, and `bin/build_release.sh` refuses it. The sign-in it uses
(`lib/features/auth/data/datasources/fake/`) stays in the app; it is not
a feature's fake data and does not block a release.
