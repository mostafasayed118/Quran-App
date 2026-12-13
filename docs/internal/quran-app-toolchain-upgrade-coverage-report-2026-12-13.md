# Quran App toolchain upgrade and coverage round two - report 2026-12-13

Branch: `chore/quran-toolchain-upgrade-coverage-2026-12-13`, cut from
`fix/quran-closeout-coverage-2026-12-12` at `72762db0`.
Nothing was pushed. No PR, no merge, no tag.

## Step 0 inventory (base `72762db0`, measured before any change)

- App version: `1.0.0+9` (`pubspec.yaml`).
- Dart SDK constraint: `^3.13.0`.
- Flutter pin: `3.47.5` in `.fvmrc` and in CI (`flutter-version: 3.47.5`).
- Android Gradle wrapper: `9.3.1`; AGP `9.1.0`; Kotlin `2.3.20`.
- Baseline analysis under 3.47.5: clean.
- Baseline full suite: `+2330` passed.
- Baseline coverage: 82.68% (LF 19270, LH 15933); handwritten uncovered
  954 lines; generated missed 2383.

## Phase 1 - toolchain (commit `bac362c2`)

Commit: `chore(toolchain): upgrade Flutter to 3.50.3 and Dart to 3.14.3`
(287 files).

- Flutter pin `3.47.5` to `3.50.3` in `.fvmrc` and CI. Dart constraint
  `^3.13.0` to `^3.14.3`.
- Flutter 3.50.3 was installed into the fvm cache so the new pin is
  reproducible; 3.47.5 remains installed for rollback.
- `material_ui` and `cupertino_ui` added as direct dependencies because
  `depend_on_referenced_packages` is enabled under 3.50.3.
- Material imports migrated to `package:material_ui/material_ui.dart`
  (277 files) and the Global localizations delegate trio migrated to the
  canonical const spread `...GlobalMaterialLocalizations.delegates`
  (37 files, mirroring new gen-l10n output).
- Only `dart fix --code=directives_ordering` applied (243 fixes). Its
  `deprecated_member_use` and `missing_dependency` proposals were not
  applied blindly.
- 43 files reformatted by the Dart 3.14 formatter;
  `lib/l10n/app_localizations.dart` regenerated.
- AGP raised `9.1.0` to `9.1.1` (minimum compatible) in
  `android/settings.gradle`; Gradle `9.3.1` and Kotlin `2.3.20` kept.
- Drift/freezed regeneration under the new toolchain produced
  byte-identical output (phantom modifications were line-ending stat
  artifacts, verified by byte comparison against HEAD and restored).

Phase 1 gates:

- `flutter analyze` under 3.50.3: exit 0, "No issues found!".
- Debug APK built successfully (345.3 s). The build logs a KGP warning
  for `home_widget`, `in_app_review`, and `workmanager_android` (a future
  Flutter will fail if those plugins apply the Kotlin Gradle plugin);
  the build itself succeeded.
- Full suite under genuine system UTC at concurrency 1: `+2330`
  ("All tests passed!").

## Phase 2 - packages (commits `265bb99f`, `75fe2d12`, `1d25f996`, `530404dc`, `7e9fbc69`)

- Group A (`265bb99f`, pubspec.yaml + pubspec.lock only): drift 2.36.0,
  file_picker 13.6.1, flutter_bloc 9.1.3, go_router 18.2.0,
  geolocator 14.2.0 direct; drift_dev 2.36.0, http 1.7.0 dev.
  `geolocator:^14.2.0` resolved through `pub add` despite the outdated
  report showing 14.0.1 in its Resolvable column (10 transitive changes);
  the caret was normalized by hand to `^14.2.0` with the lock unchanged.
- Group B1 (`75fe2d12`, lockfile only): 50 transitive patch/minor upgrades
  including sqlite3 3.9.3, analyzer 14.7.0, bloc 9.2.3, async 2.13.1,
  json_annotation 4.12.0.
- Group B2 (`1d25f996`): `built_collection` 6.0.0 alone. Changelog check:
  only `asList`/`asMap` return unmodifiable views; `lib/` was grep-verified
  not to use `built_collection`.
- Group B3 (`530404dc`): `vm_service` 15.4.0 alone (dev tooling only;
  `CodeRef.function` widened to `dynamic`).
- Group B4 (`7e9fbc69`): `cli_util` 0.4.2 alone.
- Each group was gated with analyze clean plus focused tests (31 passed
  for B1/B2/B3, 3 for B4) under system UTC.
- Final outdated state: direct and dev dependencies all up-to-date. The
  remaining solver-blocked transitives reported by `pub outdated` are
  documented, not forced: `cross_file` 0.4.0, `dbus` 0.8.1,
  `gsettings` 0.2.9, `material_color_utilities` 0.13.1, `test_api` 0.7.16.
- geolocator 14.2.0 pulled new transitive `geolocator_linux` 0.3.0 and
  bumped `geolocator_android` to 5.3.0 and `geolocator_apple` to 2.5.0.
  applicationId, signing config, and manifest permissions were untouched
  (pinned green by `security_platform_config_test`).
- `just_audio_background` checked against the pub.dev API: the latest
  published version is still `0.0.1-beta.17` (2025-05-13); no stable
  compatible release exists, so the pin stays. Real-device playback
  remains **UNVERIFIED** either way.

Phase 2 gate:

- Analyze clean under 3.50.3.
- One full suite with `--coverage` at concurrency 1 under system UTC:
  `+2330` passed. Coverage then: total 82.74% (LF 19268, LH 15943);
  generated missed 2383; handwritten LF 15294, missed 942 (93.84%).

## Timezone and concurrency disclosure (applies to every suite claim)

Every full-suite number in this report was measured under genuine UTC at
`--concurrency=1`. Both facts matter:

- Windows TZ hybrid zone (probe-proven): on this machine Dart treats any
  `TZ` environment value as a hybrid zone (base offset from the `TZ`
  string plus the system Egypt DST delta). `TZ=UTC` yields offset 0 in
  winter and +1 hour in July/October with Egypt zone names retained, and
  it broke `tracker_streak_long_test` seed generation. Genuine UTC
  therefore required switching the Windows system zone with
  `tzutil /s UTC` for the suite run only (TZ env var unset), then
  restoring `Egypt Standard Time` immediately afterwards and verifying
  with `tzutil /g`. The zone is currently restored to Egypt Standard Time.
- Concurrency 1: concurrency 2 OOM-crashed the VM on this machine
  (paging-file exhaustion), so every full suite ran at concurrency 1.

## Frozen-test deviations (complete list)

No Class A behaviour assertion was edited or weakened in any phase. The
changes below are the only touches to pre-existing test files, each made
only where the toolchain migration made the old form impossible:

1. Mechanical import swaps in 277 files:
   `package:flutter/material.dart` to `package:material_ui/material_ui.dart`.
   No assertion changed. The architecture-guard sample strings in the two
   guard test files were reverted to the old import string, so those two
   files stayed byte-identical to the base.
2. Await additions preserving every assertion byte-identical:
   `await tracker.runAsync(() => Future<void>.delayed(Duration.zero))`
   flushes after `_loadCairo()` (2 sites) in
   `update_gate_scale_probe_test`; `await` added to `getIt.unregister`
   calls in `test/app_route_tour_test.dart` (1 site) and
   `test/quran_workspace_route_test.dart` (8 sites) to clear
   `unawaited_futures` under the new analyzer.
3. Bounded-pump waits preserving assertions: app-shell detail-route test
   waits for the NavigationBar to unmount; `onboarding_boot_gate_test`
   waits for the OnboardingScreen to empty; `page_not_found_test` pumps
   raised from 400 ms to 1000 ms (2 sites).
4. Deliberate pin move (the only value change): `security_platform_config`
   asserted `.fvmrc` Flutter pin `3.47.5` before, `3.50.3` after. This is
   the toolchain pin the wave exists to move.
5. Class B inventory delta: `architecture_guard_test` `appLayerFiles` pin
   extended additively with one entry, `boot_actions.dart`. Set delta:
   +1 file; no behaviour assertion touched.
6. `test/location_service_test.dart`: batch 1 rewrote the file and dropped
   one of the three pre-existing tests. The original three tests were then
   restored verbatim (same names, same assertions, same values 30.05 and
   31.22) as an added group on top of the new groups, for 13 tests total,
   all passing. One label deviation: the original third test name contained
   an em dash character (U+2014) in HEAD; the restored label uses a
   hyphen-minus instead, to honour the no-em-dash rule. Assertions are
   byte-identical.
7. New Phase 3 tests use bounded pumps only (the multiline
   `pumpAndSettle(Duration, EnginePhase, Duration)` form) after
   `pump_settle_bounded_test` flagged bare calls in the new files. No
   pre-existing test was changed for this.
8. `test/just_audio_playback_service_test.dart` expects the production
   media title built with a `em dash` separator; the expected string is written
   with the Dart unicode escape `\u2014` instead of the literal character,
   so the new file contains no literal em dash. The runtime string under
   assertion is identical, and the targeted re-run passed (18 tests).
9. The saved-verses retry scenario was split after live failures showed
   that cancelling a watch subscription does not complete inside the
   widget FakeAsync zone: the widget test now asserts the error pane and
   its retry button after a failed watch, and a separate plain (non-widget)
   test drives `SavedVersesCubit.retry()`, asserts the resubscription
   (`watchCalls` 2), emits, and asserts the ready state. Both halves assert
   production behaviour; no assertion was weakened to pass.

## Phase 3 - coverage round two (commit `789bb2f0`)

Commit: `test(coverage): add round-two behavioral tests and boot seams`
(44 files). Production-code changes are extraction-only seams with
defaults identical to previous behaviour:

- `lib/app/boot_actions.dart` created by moving the `main.dart` boot side
  effects verbatim behind injectable seams; `lib/main.dart` re-exports
  `reminderRouteFor` and its `main()` body is otherwise unchanged.
- `lib/app/reminder_background_task.dart`: `handleReminderBackgroundTask`
  extracted from `reminderTaskDispatcher`, dispatcher behaviour identical.
- `lib/features/backup/presentation/backup_platform.dart`: optional named
  seams `pickBackupBytes({picker})` and
  `shareBackupJson(json, {directoryResolver, shareFiles})` added; existing
  cubit tear-offs still compile.
- 36 new behavioural test files (db schema shape via `PRAGMA table_info`,
  just_audio playback service, location service edges, backup platform,
  boot actions, zakat fields, bookmarks reload/tail, reciter and version
  policy edges, tracker khatma failure, saved verses, adhan stop, feelings
  edges, settings and prayer-times cubit failures, ayah sharer, reminder
  defaults, pack installer failures, backup codec/service, review gateway,
  home widget updater, audio downloader edges, db open refresh, update
  gate taps, prayer/ramadan navigation, search edges, player sheet states,
  home daily share, feelings screen navigation, qibla retry, and the final
  round-two edges for the qibla rebuild gate, juz index failures, feelings
  stream-done, and city repository fallbacks). Tests were written against
  the seams first (RED compile failure), then the seams were added (GREEN).
- No new dependencies. Fakes reuse existing patterns only
  (`FakeAudioPlayer` via `noSuchMethod`, `FakeGeolocatorPlatform`
  installed as the platform instance, MethodChannel mocks).

Honest-coverage findings (not padded):

- `lib/core/db/tables.dart`: all 74 uncovered lines are handwritten drift
  DSL getters that throw `UnsupportedError` at runtime (generator-only;
  probe-proven against drift 2.36.0). They are unreachable in the running
  app. The meaningful contract is pinned instead by
  `test/db_schema_shape_test.dart`, which asserts the generated SQLite
  schema of all 11 tables plus the ayah search FTS table via `PRAGMA`.
  That test adds zero coverage to `tables.dart`, and this report claims
  none.
- `lib/main.dart`: 30 missed lines are the entrypoint-only `main()` body;
  not run under widget/unit tests. Skipped and disclosed rather than
  contrived through extra seams.
- `lib/core/db/connection.dart` lines 184-195 and 273-280 need a real
  root-isolate token / a mobile platform and are unreachable on this
  Windows host; the reachable public `openAppDatabase()` paths are tested.
- `lib/features/backup/data/backup_service.dart` line 109 (isolate
  `jsonEncode`) is unreachable under `FLUTTER_TEST`.
- `lib/app/reminder_background_task.dart` lines 116-137 (plugin-bound
  refresh body) are not called directly in tests.
- `notifications_binding_init.dart` lines 11-12 read a Linux-only boot id
  path and are unreachable on Windows.

Phase 3 gate history (every suite under genuine system UTC, concurrency 1):

- Gate 1: `+2424` passed with coverage; total 83.65% (LF 19288,
  LH 16135); handwritten missed 770 (94.97%).
- Final attempt 1: analyze clean, then an OpenCode server restart killed
  the suite at `+539`. The machine was left on UTC and restored to Egypt
  Standard Time immediately on resume; the attempt was discarded.
- Final attempt 2: `+2514`, `-1` (only `pump_settle_bounded_test` flagging
  bare `pumpAndSettle()` in the new Phase 3 files; fixed with the bounded
  form). Coverage from that run: 84.62% (LF 19290, LH 16324); handwritten
  missed 587.
- Final attempt 3: `+2536` all passed. Coverage: 84.96% (LF 19290,
  LH 16388); handwritten missed 534 (96.51%). That was 0.04 points short
  of the 85% target (9 lines), so one final honest batch was added:
  `test/coverage_round2_edges_test.dart` (8 tests: qibla rebuild gate
  repeated-failure/loading, juz index stream-error and throwing-source,
  feelings stream-done-before-first-emission, city repository
  empty-catalog, id-only stored city, and empty stored id).
- Final attempt 4: analyze clean ("No issues found!"), full suite
  `+2544` all passed (TEST_EXIT=0) with `--coverage`.

## Final coverage (measured from the attempt-4 `coverage/lcov.info`)

- Total: LF 19290, LH 16404, **85.04%**.
- Generated: LF 3974, LH 1606, missed 2368.
- Handwritten: LF 15316, LH 14798, missed 518 (**96.62%**).
- Largest remaining handwritten misses: `lib/core/db/tables.dart` 74
  (unreachable generator-only getters, disclosed above), `lib/main.dart`
  30 (entrypoint-only), `lib/app/reminder_background_task.dart` 14,
  `lib/features/backup/data/backup_io.dart` 14,
  `lib/core/db/connection.dart` 12,
  `lib/features/recitation/data/audio_downloader.dart` 11.

## Invariants preserved

- Database schema unchanged: no schemaVersion bump, no table or column
  change; drift/freezed regeneration was byte-identical.
- applicationId, signing configuration, and manifest permissions
  unchanged.
- Deviation used one variable at a time with a gate between phases; a red
  gate stopped at that phase with evidence (the Phase 3 guard failure and
  the 84.96% shortfall both stopped for fixes rather than being passed
  over).
- No emulator was used. `docs/internal/L15_WAVE_B_OLD_REPORT.md` was not
  touched.
- The pre-existing untracked docs debris (`docs/internal/l15-wave-b-old-report-v2.md`,
  `docs/internal/quran-app-audio-integrity-design-2026-12-07.md`,
  `docs/internal/quran-app-master-report-2026-12-07.md`, `docs/previews/`,
  `docs/store/licensing-signoff-2026-12-05.md`) was never staged or
  committed.
- Real-device audio playback stays **UNVERIFIED**:
  `just_audio_background` remains `0.0.1-beta.17`, the latest published
  version, because no stable compatible release exists.

## Commits on this branch

1. `bac362c2` chore(toolchain): upgrade Flutter to 3.50.3 and Dart to 3.14.3
2. `265bb99f` chore(deps): upgrade direct patch and minor packages to latest resolvable
3. `75fe2d12` chore(deps): upgrade transitive patch and minor packages to latest resolvable
4. `1d25f996` chore(deps): upgrade built_collection to 6.0.0
5. `530404dc` chore(deps): upgrade vm_service to 15.4.0
6. `7e9fbc69` chore(deps): upgrade cli_util to 0.4.2
7. `789bb2f0` test(coverage): add round-two behavioral tests and boot seams
8. This report commit (docs only).

Explicit pathspecs were used for every commit; `git add -A` was never used.
Nothing was pushed.
