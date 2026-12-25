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

# Workflow

1. **Start in a worktree.** Run `git fetch origin` and `git worktree list`.
   For new work, run `git worktree add --detach ../ip-spec-alerts origin/main`
   and enter that directory. Pick a unique path for each task. When resuming
   a branch, use its existing worktree or attach it with `git worktree add`.
   Read any local guidance in the original checkout before switching directories.
2. **Choose a branch.** Use the requested name if supplied. Otherwise use
   `<type>/<short-kebab-case-description>`. For example, run
   `git switch -c feature/country-alerts` in the new worktree. Use `feature/`
   for features, `fix/` for bugs, or `docs/`, `refactor/`, `test/`, `ci/`
   or `chore/` as appropriate.
3. **Make and verify the change.** Keep edits focused on the task. Run the
   relevant checks above and inspect the diff.
4. **Commit focused changes.** Stage only intended files and review
   `git diff --cached`. Follow [Conventional Commits](https://www.conventionalcommits.org/)
   with an imperative subject such as `feat(menu): show the last check time`.
   Use an optional scope. After a blank line, explain the reason for the
   change and any important tradeoffs or migration steps.
5. **Push to origin.** Run `git push -u origin HEAD` for the first push,
   then `git push` for updates.
6. **Open a pull request.** Read [the PR template](.github/pull_request_template.md)
   and fill in its sections using the actual changes and verification results.
   Target `main` unless another base was requested.
7. **Review your own PR.** Read the full diff against the base. Choose the
   review focus based on the change and your judgment. Record findings or
   explain what you checked and any remaining uncertainty.
8. **Fix review findings.** For each fix, rerun the relevant checks, commit
   with the exact prefix `codereview-fix:` (for example,
   `codereview-fix: ignore invalid country results`) and push to the same
   branch. Recheck the updated diff and CI results. Skip this step if
   there are no findings.
9. **Merge when authorized.** Verify that the reviewed revision is current,
   required checks pass and blocking feedback is resolved. Merge through
   the PR and confirm the result on the base branch.
