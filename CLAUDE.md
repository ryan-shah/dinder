# Project Instructions for AI Agents

This file provides instructions and context for AI coding agents working on this project.

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:7510c1e2 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/SYNC_CONCEPTS.md for details and anti-patterns.

## Session Completion

**When ending a work session**, you MUST complete ALL steps below. Work is NOT complete until `git push` succeeds.

**MANDATORY WORKFLOW:**

1. **File issues for remaining work** - Create issues for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **PUSH TO REMOTE** - This is MANDATORY:
   ```bash
   git pull --rebase
   git push
   git status  # MUST show "up to date with origin"
   ```
5. **Clean up** - Clear stashes, prune remote branches
6. **Verify** - All changes committed AND pushed
7. **Hand off** - Provide context for next session

**CRITICAL RULES:**
- Work is NOT complete until `git push` succeeds
- NEVER stop before pushing - that leaves work stranded locally
- NEVER say "ready to push when you are" - YOU must push
- If push fails, resolve and retry until it succeeds
<!-- END BEADS INTEGRATION -->


## Build & Test

CI pins Flutter 3.44.4, the version installed locally. Bump both together.

```bash
flutter pub get
dart format lib test                  # CI fails on unformatted code
flutter analyze
flutter test --timeout 30s
flutter run -d chrome --dart-define=DEMO_MODE=true   # fakes; without it, the live backend
flutter build web --release --dart-define=DEMO_MODE=true
flutter build apk --debug --target-platform android-x64   # emulator only
```

- `lib/ui/theme/` mirrors `designs/ui/tokens.json`, and a test fails if they differ.
- `tool/ci_version.sh` sets the version from the commit count; `tool/publish_pages.sh` updates
  `gh-pages`. Each PR gets a preview at `https://ryan-shah.github.io/dinder/pr-<N>/`.
- No code generation yet: providers are written by hand.
- Backend: `cd functions && npm ci && npm test` type-checks, then runs every test in the Firestore
  emulator. Needs Node 22 and Java 25. On this machine both are portable and not on PATH:
  `export PATH="$LOCALAPPDATA/Programs/nodejs-portable:$LOCALAPPDATA/Programs/jre25-portable/bin:$PATH"`
- To play the live app locally without Google: put `GOOGLE_PLACES_API_KEY=fake` in the gitignored
  `functions/.secret.local`, run `npm run build && npm run play` in `functions/`, build the app with
  `--dart-define=EMULATOR_HOST=127.0.0.1`, then `node tool/guest.mjs CODE` joins as a second player.
- `test/features/every_screen_test.dart` opens every screen in light, dark, small and wide. Set
  `DINDER_SHOTS=<folder>` to save each one as a PNG. Add a case for every new screen or state.

Rules carried over from DejaPoo:

- Always run `flutter test --timeout 30s`. It does not bound `testWidgets`.
- Never use `flutter test --platform chrome`; it hangs on this Windows machine.
- A test run stalled for minutes is stuck. Stop the processes you started; don't wait.
- Send long runs to a log file and poll it, rather than piping through `tail` or `head`.

## Architecture & Design

**`designs/DESIGN.md` is the authoritative design document**: scope, decisions, constraints, data
model, and phases with exit criteria. Read it before starting work, and record any deviation in its
dated log.

Current status lives in `designs/PHASE_X_CURRENT_STATUS.md` (one per active phase). Completed phases
have a `designs/PHASE_X_HANDOFF.md`. Templates for both are in `designs/templates/`.

Sister project `../DejaPoo` is the reference for structure and workflows. Read its latest
`origin/main`, because the local checkout is often behind. Don't modify it from here.

## Agent Workflow: Phases, Status & Handoff

Each phase is a beads epic. These rules let any session end abruptly without losing work, and let a
fresh agent resume with no conversation context.

### Session start

1. Read `designs/DESIGN.md` and the current `designs/PHASE_X_CURRENT_STATUS.md`
2. `git pull --rebase`
3. `bd ready`, then `bd show <id>` and `bd update <id> --claim`

### During work

- **Beads is the sole task tracker.** Status and handoff docs are context. Reference bd ids in them,
  never checkbox lists.
- **Expand epics at phase start** into child issues (`bd create --parent <epic-id>`).
- **Commit and push after every completed issue.**
- **Update the status doc** when finishing an issue, making a design decision, or before a long or
  risky operation. It is a snapshot: under about 100 lines, overwriting stale content. "Next steps"
  must be executable with no other context.
- **When context runs low, stop starting new work.** Update the status doc, commit, push.
- **Record gotchas with `bd remember`.**

### Phase completion

1. Verify every exit criterion in `designs/DESIGN.md` with evidence
2. Update `README.md` to match the shipped state
3. Write `designs/PHASE_X_HANDOFF.md`, then delete that phase's status doc
4. File issues for deferred work; close the epic and its children
5. Commit, push, and run the Session Completion checklist above

## Conventions

- **This repo is public, including beads issues.** Never commit API keys, service accounts,
  keystores or personal data. Google API keys live only in Cloud Functions secrets.
- **No feature code before the Phase 1 design sign-off.**
- Mockups and fixtures use invented restaurants and placeholder images, never real Google content.
