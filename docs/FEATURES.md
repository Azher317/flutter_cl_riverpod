# Features

What each feature does today, its screens and what was left out. Updated when
a phase is done (build-phase step 5) or a small edit changes a feature. One
section per feature, in this shape:

## auth — sign in

Signs a person in with phone number and password, then hands the session to
`core/session/`. The router sends them on; the screen never navigates.

- **Role:** everyone (signed out).
- **Screens:** Login. Phone and tablet: one centred form.
- **API draft:** none (the real login endpoint in `docs/api/`).
- **Not built / decided:** <what the owner left out or decided, with a date>.
