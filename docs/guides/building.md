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
