# Quran App closeout and coverage report (2026-12-12)

Branch: `fix/quran-closeout-coverage-2026-12-12`, cut from `49263d61`.
Local only: no push, no pull request, no merge, no tag. All Flutter commands
used the pinned toolchain (`C:\Users\ASUS\fvm\versions\3.47.5\bin\flutter.bat`,
Flutter 3.47.5 / Dart 3.13.4).

## Phase outcomes

- Phase 1 (hijri month-grid overflow): commit `d84f02a0`
  `fix(hijri): size month cells from scaled text and pin the grid test date`.
  `_MonthGrid` now derives `mainAxisExtent` from the scaled day and gregorian
  text heights (falling back to the previous aspect height at textScale 1.0),
  and `HijriCubit` gained an optional clock seam so the worst-case month
  (Hijri 1448-12, 30 days starting Friday) is pinned deterministically.
- Phase 2 (bookmarks cubit whole-map save): stopped, no commit. Grep proved
  `bookmark_meta_cubit.dart` whole-map save is the sole persistence path for
  set, remove, renameFolder and deleteFolder. Deleting it would break folder
  and note editing. The known residual stays open: a stale cubit whole-map
  save can resurrect an entry removed through `removeEntry`; closing that
  needs a port-level redesign, not a deletion.
- Phase 3 (backup cap): commit `7fda1998`
  `feat(backup): raise the backup size cap to 16 MiB on a single constant`.
  `kBackupMaxBytes` is now `16 * 1024 * 1024`; the encrypted envelope payload
  limit derives from the same constant. The frozen size guard derives from
  the constant and stayed untouched and green.
- Phase 4 (recitation pack review): skipped, no commit. `REVIEWER_NAME` is
  blank and the pack still carries `reviewedBy: ''`, so the recitation-basics
  pack stays REVIEWER NEEDED, unchanged. No reviewer name was invented.
- Phase 5 (coverage): commits `20b12379` and `1ef7cd0e`, plus this report.
  `20b12379` fixes the exact-alarm prompt context (root navigator key) with
  its lifecycle tests and the full route tour. `1ef7cd0e` adds 129 behavioral
  branch tests. No frozen test was edited. No dependency was added.
  `pubspec.lock` is untouched.

## Suite arithmetic

- At `49263d61`: 2184 tests.
- Phase 1 added 1 test: 2185 (confirmed by the baseline full run).
- Phases 2 to 4 added 0 tests.
- Phase 5 added 145 tests: route tour 8, backup 43, hijri 13, adhan picker
  10, notification posts 13, app lifecycle 8, playback 19, reader 6, home
  cards 4, reciter surah actions 9, library 8, verse detail 4.
- Final total: 2184 + 1 + 145 = 2330 tests, all passing in the final run.

## Coverage

Measured from `coverage/lcov.info` with generated code counted separately.
Generated means `*.g.dart` files plus the generated l10n localizations
(5 files).

| Run | LF | LH | Percent |
| --- | --- | --- | --- |
| Baseline (at `7fda1998`, 2185 tests) | 19266 | 15086 | 78.30 |
| Final (2330 tests) | 19270 | 15933 | 82.68 |

Final LF is 4 lines above baseline (the root-navigator prompt fix).
Generated, stated separately: baseline LF 3974, LH 1511, miss 2463; final
LH 1591, miss 2383. Non-generated: baseline LF 15292, LH 13575, miss 1717
(88.77 percent); final LF 15296, LH 14342, miss 954 (93.76 percent).

## Verification evidence

- `flutter analyze` (pinned): No issues found.
- Baseline full suite with `--coverage --concurrency=2`: 2185 passed, exit 0.
- Final full suite with `--coverage --concurrency=2` under `TZ=UTC`:
  `+2330: All tests passed!`, exit 0. Concurrency 2 is a runner-memory
  measure on this machine; it does not change test counts or coverage.
- Logs saved outside the repo during the session: phase5 baseline, analyze
  and final run logs under the system temp `opencode` folder.

## Deviations and disclosures

- Full-run count: the brief authorized a baseline run and a final run. The
  first final local run failed only `test_harness_guard_test.dart` because
  the new route tour built a raw `MaterialApp.router`. The tour now builds
  through the shared `routedAppShell` (extended with optional `darkTheme`
  and `themeMode` parameters, defaults unchanged), and the guard allowlist
  was not grown. The second final local run failed only the frozen
  `tracker_streak_long_test.dart`: at 23:15 Africa/Cairo time, absolute
  24-hour steps duplicate the DST-end date (2026-10-29), and the second
  toggle on that date unmarks it, so the streak reads 44 instead of 401.
  The same test passed in the baseline run and the first final run earlier
  the same day, passes solo under `TZ=UTC`, and the final run was therefore
  repeated under `TZ=UTC` (the CI timezone) and passed 2330 of 2330. This
  is a pre-existing time-of-day flake in a frozen test; no frozen test was
  edited. The owning fix, if wanted, is seeding by calendar date in that
  test, which needs an explicit unfreeze decision.
- The exact-alarm prompt fix (`lib/app/app.dart`, `lib/app/router.dart`) was
  found by the new lifecycle tests: the app state context sits above
  `MaterialApp`, so localization lookup and `showDialog` from it threw.
- The end-of-work debate review handoff was not run; this brief scoped the
  session to local commits and this report only.
- Device and emulator results remain UNVERIFIED. No emulator was used.
- Untracked sanctioned debris was left untouched throughout.

## Largest remaining uncovered areas

Non-generated: `lib/main.dart` bootstrap (about 80 lines; plugin startup
behind `runApp`, unreachable from widget tests), `lib/core/db/tables.dart`
declarations (74 lines, zero hits by construction), the just-audio playback
service (58 lines, platform audio), `backup_platform.dart` (25) and
`reciter_repository.dart` (23). Generated code dominates the generated miss:
`app_database.g.dart` alone accounts for about 1890 missed lines.

## Skipped (ponytail disclosure)

Skipped: a port-level redesign for the Phase 2 residual, any test for
`main.dart` plugin bootstrap, and padding-style tests for generated code.
Each was skipped because it needs an owner decision or cannot run
deterministically in widget tests.
