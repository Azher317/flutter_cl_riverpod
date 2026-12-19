# Features

What each feature does today, its screens and what was left out. Updated when
a phase is done (build-phase step 5) or a small edit changes a feature. One
section per feature, in this shape:

## Offline (app-wide, core)

Level 1, decided 2026-12-19: the app knows when it can't reach the server
(no package; its own requests, settled over 1.5 s, a HEAD every 10 s while
offline), shows "No internet connection" under the status bar on every
screen ("Can't reach the server" when the phone's internet works and only
our server is down, 2026-12-19), checks the server once at once before a
write is refused or on Retry (sent if it answers), refuses writes with the
no-connection message otherwise, and shows a
read's last good answer with "updated X ago" where its repository opted in
(`cachedRead`). Back online, what failed for the connection reloads by itself.

- **Not built / decided:** no offline writing, no sync queue, no cached
  paged lists (2026-12-19).

## Session (app-wide, core)

Decided 2026-12-19 (no refresh token: our backends' tokens don't expire).
Restore at launch is capped at 3 s (signed out only when none is stored); a
Keychain read error is retried once and leaves the session unknown, never
signed out. A 401 on a signed-in call signs out once, keeps drafts, says
"session expired" on sign-in and returns to the same screen after signing
in; a manual sign-out opens Home. After 5+ minutes in the background, stale
loads reload (`ref.refreshWhenStale`), permission states are read again and
the app config is checked (hook only). Push taps signed out follow the sign-in mode (a guest
opens a public screen at once; decided 2026-12-19), open
only allow-listed routes (else Home), drop pushes for another account; a
push in the foreground is an in-app snackbar with "Open".

- **Not built / decided:** no refresh flow; no app config yet (the
  `AppConfigCheck` hook is there) (2026-12-19). Drafts: see Navigation.

## Navigation and forms (app-wide, core)

Decided 2026-12-19. Pages move the way the phone does (Android predictive
back, iOS slide with edge swipe, RTL from the reading side; none with
reduced motion); a fade only for the splash handover and full-screen dialog
pages. Tab shell back: a tab's pages, then the home tab, then exit. A
double tap opens one screen (`PushGuard`). Unknown links: the empty state
with "Go home". A form with changes asks "Discard changes?" on every way
back (`UnsavedChangesScope`); a multi-step form steps back first. Long
forms keep a draft per user (`FormDraft`): saved as the user types,
"Restore draft?" when reopened, cleared when sent; a manual sign-out
deletes drafts, a 401 keeps them. After Android ends the app in the
background it reopens on the same screen, a draft form filled.

Filling a form (decided 2026-12-19): a field says it is wrong only when the
user leaves it (opening its own picker, menu or sheet doesn't count) or
sends; once wrong, it re-checks on every change, so the error goes when
fixed. Sending with errors scrolls to and focuses the first wrong field and
reads its error aloud. A 422's field messages show under their fields (other
names in the snackbar) and clear when that field is edited. Sign-in is one
autofill group (phone, password) saved by password managers on success, and
can't be sent twice. Every number field takes Arabic-Indic (٠–٩) and
Persian (۰–۹) digits; a pasted `+964…` in the international phone format
keeps one country code.

- **Not built / decided:** no screen uses a draft yet (the base has no long
  form); a draft waits 0.5 s after the last change, so a kill inside that
  window loses the last keystrokes (2026-12-19). International phone: a
  pasted number with another country's code than the picked one keeps its
  digits under the picked code (no picker switch). A picked image takes no
  focus, so it is checked only when sent (2026-12-19).

## Dates, times and money (app-wide, core)

Decided 2026-12-19. Arabic dates use the Iraqi month names (كانون الثاني,
شباط … كانون الأول), in the app's own dates and in the date pickers; digits
are Western in every language. "5 minutes ago" reads in Arabic, English and
Kurdish with each language's plural forms: just now, minutes, hours under
24 hours, then calendar days on the phone's clock (yesterday is the date
before, N days is N dates back); "Updated …" says the same words. Money
is Iraqi dinars, whole, grouped: `1,500,000 د.ع` in Arabic and Kurdish,
`IQD 1,500,000` in English.

- **Not built / decided:** Kurdish month names stay as the Kurdish delegate has
  them; no screen shows money yet (2026-12-19).

## home — first screen

The app's first screen. Replace this section when the real Home is built.

- **Role:** everyone who reaches it.
- **Screens:** Home. Phone and tablet: one column.
- **API draft:** none.
- **Not built / decided:** <what the owner left out or decided, with a date>.
