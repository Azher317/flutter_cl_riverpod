---
paths:
  - "lib/core/permissions/**"
  - "lib/core/push/**"
  - "ios/Runner/Info.plist"
  - "ios/Podfile"
  - "android/app/src/main/AndroidManifest.xml"
---

# Permissions

Runtime permissions (camera, location, notifications, …) follow
[docs/guides/permissions.md](../../docs/guides/permissions.md):

1. **Ask Azher first, for every permission: optional or required?** Don't add a
   permission, an `ensurePermission` call, or a Podfile / Info.plist / manifest entry
   until he has answered. Never assume required.
2. Only through `ensurePermission(...)`, at the moment the user taps the feature. Never
   on launch, never the plugin directly, never re-asked without a new tap.
3. Refusal never blocks the app: optional features show their alternative; required
   ones stay unavailable with a short note.
4. iOS: no "Not now" before the system prompt (Guideline 5.1.1(iv)); Android: our
   rationale only when `shouldShowRationale` says so. Refused for good: `withoutIt`
   + Open Settings; restricted: a message only. `ensurePermission` does all this:
   never write a permission dialog yourself.
5. Declare only what the app uses; each iOS purpose string in `Info.plist` and in
   every `*.lproj/InfoPlist.strings`, and in `declared_permissions_test.dart`.
6. The structure ships no permission plugin (opt-in). Setting it up in an app is the
   checklist in docs/guides/permissions.md.
