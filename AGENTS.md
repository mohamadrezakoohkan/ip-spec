# Contributing to IP Spec

Read `AGENTS.local.md` before making changes if it exists. It contains private
project context. Keep it ignored and leave its contents out of commits, logs,
issues, and release materials.

- Keep IP Spec a small, native macOS 13+ menu bar app. Use Swift 6, AppKit and
  system frameworks. Keep UI updates on the main actor.
- Describe the public IP country as an approximate network signal. Avoid
  claims about a person's location. Read only the country from the HTTPS
  trace. Never log the response or store IP addresses or location history.
- Keep parsing and change detection independent of the UI. Add deterministic
  cases to `Tests/main.swift` for changed behavior. A failed or canceled
  check must never replace a good result or trigger a notification.
- On macOS, run `BUILD_ONLY=1 bash install.sh "$(mktemp -d)"` to build,
  sign, verify and test without launching or touching an installed copy.
  Use `bash install.sh` for a normal install. Preserve the bundle identifier
  so upgrades retain preferences.
- Check the menu in light and dark mode, keyboard shortcuts, login approval,
  wake, offline recovery and notification permission changes on a Mac.
  Report any checks you could not run.
- Keep README instructions and media in sync with the UI. Use sample data
  for captures. Run `bash Tools/capture.sh .build/captures` on macOS and
  inspect the PNGs before publishing them.
