---
paths:
  - "lib/features/**/presentation/**"
  - "lib/shared/**"
  - "lib/core/layout/**"
  - "lib/core/widgets/layout/**"
---

# Tablets (this app supports them)

`bin/new_app.sh` deletes this file and `TwoPane` for phone-only apps;
`ContentBox` and `context.window` stay in every app.

- **Every plan covers both sizes.** For each screen, say how it looks on a phone
  and on a tablet before writing code.
- **Decide from the window width, never the device:** `context.window.isTablet`,
  `context.window.twoPane`, `context.window.columns(...)`.
- **Side margins:** `ContentBox`, as in the home and login screens (checked).
- **List and details, form and summary:** `TwoPane`. Below 720 only `start`
  shows, so put the phone layout there.
- **Bottom navigation:** `AppShell` already switches to a side rail from 600.
- **Test overflow at every size:** as [testing.md](testing.md) says;
  `testAtScreenSizes` already includes the tablet sizes in this app
  (`appSupportsTablets`).
