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

## home — first screen

The app's first screen. Replace this section when the real Home is built.

- **Role:** everyone who reaches it.
- **Screens:** Home. Phone and tablet: one column.
- **API draft:** none.
- **Not built / decided:** <what the owner left out or decided, with a date>.
