# Quran App: Owner Decisions Wave Report (2026-12-10)

Branch: `fix/quran-owner-decisions-2026-12-10`, cut from
`fix/quran-backend-ui-2026-12-09` at `63239994`. Local commits only on this
branch: no push, no PR, no merge, no tag. Code HEAD before this report:
`1fcd58f6`. All commit messages are English and byte-copied below.

## Baseline skip evaluation (mechanical, all five required)

Skipped baseline was evaluated and FAILED, so a fresh full suite at the end
of this wave is mandatory:

1. Working tree porcelain at branch cut was not empty (untracked debris:
   `docs/internal/L15_WAVE_B_OLD_REPORT.md` never read or touched,
   `docs/internal/l15-wave-b-old-report-v2.md`,
   `docs/internal/quran-app-audio-integrity-design-2026-12-07.md`,
   `docs/internal/quran-app-master-report-2026-12-07.md`,
   `docs/previews/`, `docs/store/licensing-signoff-2026-12-05.md`).
2. The backend/UI report carries no `FULL_SUITE:` line.
3. It carries no mechanical `REVIEW:` line (its verdict text is prose).
4. Therefore no baseline skip. One full suite with coverage was run at the
   end (see Verification).

## Shared-code check (pasted command and output)

Command:

```
git diff --name-only 63239994..HEAD -- lib/core lib/l10n
git diff --name-only 63239994..HEAD -- lib/features/recitation/data lib/features/recitation/presentation/playback
```

Output:

```
lib/features/recitation/data/audio_downloader.dart
```

The first command printed nothing (no `lib/core` or `lib/l10n` changes).
The second shows the download seam file only. Shared-code trigger fires for
this wave (download path), so the final full suite below is mandatory.

Final diff stat against the branch base (`git diff --stat 63239994..HEAD`):
36 files changed, 971 insertions, 49 deletions, measured before the report
commit.

## D1: Prayer month share button is state-aware

Commit: `942bc0cc` `fix(prayer): disable month share when there is nothing to share`

Files:

- `lib/features/prayer/presentation/prayer_month/prayer_month_screen.dart`
  (AppBar action wrapped in `BlocBuilder<PrayerMonthCubit, PrayerMonthState>`
  at line 37; `onPressed: canShareMonth(state) ? ... : null` at line 43;
  `_shareMonth` guard at line 90; shared predicate `canShareMonth` at
  line 114: Ready and city non-null and days non-empty).
- `test/prayer_month_share_test.dart` (new predicate test plus disabled
  widget tests for loading, failed and no-city; enabled assertion added to
  the existing ready widget test).

Approach statement: the disabled-button approach was chosen over a toast.
A disabled button can never be tapped into silence, and the same
`canShareMonth` predicate drives both the button state and the
`_shareMonth` guard, so the two cannot drift. The share button itself is
kept. `monthTimetableText` and the `SharePlus` call are unchanged.

Tests: predicate covers Loading, Failed, Ready-without-city,
Ready-with-empty-days (all false) and Ready-with-city-and-days (true).
Scoped run `scoped_prayer2.log`: `+26: All tests passed!` (command:
`flutter test test/prayer_month_share_test.dart test/prayer_month_screen_test.dart test/next_prayer_countdown_test.dart test/prayer_config_cubit_test.dart test/prayer_config_screen_test.dart`).

## D2: First reciter pack built from the candidate document

Commit: `792b1fa5` `feat(recitation): add first reciter pack with reviewer pending`

Files:

- `lib/features/recitation/domain/reciter_pack.dart` (new first pack
  `recitation-basics` at line 83, title from the candidate doc, six entries
  verbatim: 51-51, 118-118, 112-114, 123-123, 102-102, 51-52;
  `technicalReview` and `updatedAt: '2026-11-02'` from the doc;
  `reviewedBy: ''` at line 88).
- `test/reciter_pack_validation_test.dart` (shipped-packs test now allows
  only the `missingReviewer` defect; new test
  `the shipped first pack is the candidate with reviewer pending`).

Approach statement: the pack content is built verbatim from
`docs/decisions/2026-11-02-first-reciter-pack-candidate.md`. The reviewer
name is blank in that document by design, so `reviewedBy` is left empty;
no reviewer, manifest, hash, key, server, time or pack content was
invented. The screen validation filter therefore keeps the pack
unpublished, exactly like every unsigned pack.

Status: REVIEWER NEEDED. The pack is review-ready and must not ship until
a named human reviewer attests it.

Tests: scoped run `scoped_audio2.log` includes
`test/reciter_pack_validation_test.dart` plus
`test/reciter_packs_screen_test.dart`: batch `+35: All tests passed!`.

## D3: Downloaded rows start playback

Commit: `c70668da` `feat(recitation): start playback from downloaded rows`

Files:

- `lib/features/recitation/presentation/downloads/downloads_models.dart`
  (`InstalledDownload.server` line 39 and `.surahList` line 42, default
  empty).
- `lib/features/recitation/presentation/downloads/downloads_cubit.dart`
  (`installed()` resolves server and surahList from the same batched
  catalog lookup that fills the names, lines 112-113).
- `lib/features/recitation/presentation/downloads/downloads_screen.dart`
  (`_play` at line 65 builds `ReciterInfo` and calls
  `PlaybackCubit.playReciter`; row `onTap` at line 278; empty server shows
  the `genericError` toast and never calls playback).
- `lib/app/routes/recitation_routes.dart` (downloads route gains the
  `PlaybackCubit` provider, mirroring the reciter route wiring).
- `test/downloads_screen_test.dart` (tap starts playback of that surah;
  unresolvable server shows an error, not silence).

Approach statement: resolve-from-catalog was chosen over carrying new
persisted fields. `installed()` already performs the batched catalog
lookup by row id, so server and surahList ride along with no extra query
and no schema change. Playback goes through the one shared
`PlaybackCubit.playReciter` path, the same wiring the reciter screen
uses. Delete and summary behavior are unchanged.

Tests: scoped run `scoped_dl.log` (command: `flutter test
test/downloads_screen_test.dart test/downloads_cubit_test.dart
test/downloads_cancel_test.dart`): `+12: All tests passed!`.

## D4: Countdown recovers focus when the route extra is lost

Commit: `4794c29f` `fix(prayer): recover countdown focus when route extra is lost`

Files:

- `lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart`
  (optional `recoverFocus` seam at line 37; `FutureBuilder` at line 44
  shows a spinner while recovering, then the focus or the honest
  `nextPrayerNoFocus` message).
- `lib/app/router.dart` (line 269: when `state.extra` is not a
  `NextPrayerFocus`, recovery loads the saved city through the existing
  `CitySource.selectedCity()` read and computes the next prayer through
  the existing `PrayerTimesPort.nextPrayer`; null city returns null).
- `test/next_prayer_countdown_test.dart` (lost extra with storage recovers
  the focus; lost extra with empty storage shows the honest message).

Approach statement: recovery reuses the existing saved-city read and the
existing prayer port; no new storage key was introduced. The route
`extra` path is unchanged when present. Empty storage keeps the existing
localized no-focus message instead of inventing a countdown.

Tests: scoped run `scoped_prayer2.log`: `+26: All tests passed!`.

## D5: Onboarding hemisphere letters are localized

Commit: `759d9727` `fix(onboarding): localize hemisphere letters`

Files:

- `lib/features/onboarding/presentation/onboarding_steps.dart` (lines
  134-139 use `loc.onboardingNorth`, `loc.onboardingSouth`,
  `loc.onboardingEast`, `loc.onboardingWest`).
- `test/onboarding_screen_test.dart` (Arabic pins updated to the localized
  words; new English-locale test pinning `23.5505` with `S` and `W`).

Approach statement: the four existing localized keys are used as-is (AR
words, EN single letters). No new ARB keys were added and no existing ARB
value was changed. The frozen coordinate pins were updated under the
owner ruling for this decision, for both locales.

Tests: scoped runs `scoped_prayer.log` (onboarding subset green inside a
batch whose other failures were D1/D4/D7 test-harness fixes, since
resolved) and `scoped_audio2.log`: `+35: All tests passed!`.

## D6: Download host-trust guard with an injectable seam

Commit: `2c43d7d3` `feat(recitation): guard download hosts with injectable trust seam`

Guard location: `AudioDownloader._downloadAttempt` entry in
`lib/features/recitation/data/audio_downloader.dart` (refusal at line
273, permanent `DownloadFailure` at line 275), before any target-file or
network work. The check is `_serverTrustCheck(reciter.server)`.

Seam: constructor parameter `serverTrustCheck` (line 30), stored as
`_serverTrustCheck` (line 59), defaulting to `isTrustedAudioServer`
(line 32). Production registration injects nothing, so production keeps
the catalog allowlist unchanged. The guard itself was not weakened.

Tests updated through the seam only (allow-all injected for the local
transfer servers): `test/audio_content_type_test.dart`,
`test/audio_download_integrity_test.dart`,
`test/audio_download_reconcile_test.dart`,
`test/audio_download_resume_test.dart`,
`test/audio_download_truncation_test.dart`,
`test/audio_downloader_test.dart`, `test/audio_failure_code_test.dart`,
`test/audio_manifest_integrity_test.dart`,
`test/audio_redirect_guard_test.dart`, `test/audio_text_payload_test.dart`,
`test/downloads_cancel_test.dart`, `test/downloads_cubit_test.dart`,
`test/downloads_unique_pair_test.dart` (the last one landed in follow-up
commit `1fcd58f6` after the full run exposed the missed seam site; see
Deviations item 8).
The seam arguments inside `test/downloads_screen_test.dart` landed with
the D3 commit `c70668da` because that file carries the D3 tests (see
Deviations).

New file `test/audio_host_guard_test.dart` (3 tests): an untrusted host
is refused at download entry before any fetch (no downloads row written);
a plain-http local host is refused by the production check; the injected
seam admits a transfer-test local server end to end.

Scoped evidence: `scoped_audio.log` shows the 3 host-guard tests passing
first (`+3`), the downloader, resume, integrity, manifest, truncation,
redirect and text-payload suites passing, then a flutter_tester
out-of-memory during suite loading (see Deviations). The remaining files
were rerun in `scoped_audio2.log`: `+35: All tests passed!`.

## D7: Alarm probe widened and immediate replan on config save

Commit: `a82d47bf` `fix(notifications): widen alarm probe and replan on config save`

Files:

- `lib/features/notifications/data/notifications_binding_apply.dart`
  (probe widened from `take(2)` to `take(10)` at line 56, with the reason
  documented at lines 42-49: up to ten upcoming alarms cover a full day
  of prayer reminders plus headroom while bounding platform round trips;
  a partial clear beyond the cap is still caught by fingerprint change
  or next boot).
- `lib/features/prayer/presentation/prayer_config/prayer_config_cubit.dart`
  (optional replan seam: city, prayer, scheduler, rescheduler;
  `_replanNow` at line 148; called after every confirmed save at
  line 190; failure is logged only because the config is already
  persisted).
- `lib/app/routes/worship_routes.dart` (production wiring of the seam
  from `getIt`).
- `test/reminder_rearm_test.dart` (per-id missing probe support plus the
  third-alarm test: only the third upcoming alarm missing still re-arms
  the whole plan).
- `test/prayer_config_cubit_test.dart` (confirmed save replans
  immediately with the injected city/prayer/scheduler; unwired seam
  keeps the old no-replan behavior).

Tests: scoped run `scoped_d78.log` (command: `flutter test
test/reminder_rearm_test.dart test/notifications_binding_scheduling_test.dart
test/backup_codec_test.dart test/backup_feelings_test.dart
test/backup_feelings_service_test.dart`): `+45: All tests passed!`.
Prayer-config cubit run inside `scoped_prayer2.log`: `+26: All tests passed!`.

## D8: Backup decode skips unknown feelings

Commit: `8cca5b11` `fix(backup): skip unknown feelings on decode`

Files:

- `lib/features/backup/data/backup_codec.dart` (`kKnownFeelingValues`
  at line 187, the eight stable file-format values, duplicated here on
  purpose so the backup layer never imports the feelings feature;
  `_decodeSavedFeelingVerse` returns null for an unknown feeling at
  line 209, so `_decodeList` skips and counts that one entry).
- `test/backup_codec_test.dart` (unknown feeling skipped while known
  feelings restore, skippedEntries 1; all eight known values restore).

Behavior: an unknown feeling string is skipped and counted. It is never
stored, never mapped to qalaq at decode, and never fails the whole
restore; the rest of the backup restores normally.

Read-back fallback decision: `lib/features/feelings/data/feelings_repository.dart`
line 81 maps an unknown stored string to `FeelingKey.qalaq` when reading
the database. That fallback is left unchanged: decode now guarantees
only known values enter the database through a restore, and rows written
by older builds with unknown strings still render instead of crashing.
Removing the read-back fallback is a separate decision, not part of D8.

Tests: scoped run `scoped_d78.log`: `+45: All tests passed!`.

## Verification

### Format

Command: `dart format` over every modified `.dart` file (35 files).
Output tail: `Formatted 35 files (18 changed) in 0.15 seconds.`

### Analyze (saved to file)

Command: `flutter analyze > analyze_owner_decisions.log 2>&1` at the
repo root, run with the fvm Flutter 3.47.8 binary (see Deviations item
11 for why). The file `analyze_owner_decisions.log` is gitignored and
not committed; its tail is pasted here verbatim:

```
Analyzing Quran-App-master...
No issues found! (ran in 96.4s)
```

An earlier run under Flutter 3.47.5 found 5 issues (one unused-import
warning, four infos); all five were fixed (unnecessary `prayer_name`
imports in the prayer config cubit and its test, unused drift import
in the host-guard test, directive ordering and a super-parameter
conversion in the downloads screen test), and a clean 3.47.5 rerun
followed (`No issues found! (ran in 114.6s)`). The saved log was later
overwritten by a 3.50.3 run during the toolchain investigation, then
overwritten again by the clean 3.47.8 run quoted above.

### Scoped runs (deterministic subtrees of touched features)

| Command (logs in Temp/opencode) | Result |
| --- | --- |
| `flutter test test/downloads_screen_test.dart test/downloads_cubit_test.dart test/downloads_cancel_test.dart` (`scoped_dl.log`) | `+12: All tests passed!` |
| `flutter test test/prayer_month_share_test.dart test/prayer_month_screen_test.dart test/next_prayer_countdown_test.dart test/prayer_config_cubit_test.dart test/prayer_config_screen_test.dart` (`scoped_prayer2.log`) | `+26: All tests passed!` |
| `flutter test test/reminder_rearm_test.dart test/notifications_binding_scheduling_test.dart test/backup_codec_test.dart test/backup_feelings_test.dart test/backup_feelings_service_test.dart` (`scoped_d78.log`) | `+45: All tests passed!` |
| `flutter test --concurrency=1 test/audio_content_type_test.dart test/audio_failure_code_test.dart test/audio_download_reconcile_test.dart test/reciter_pack_validation_test.dart test/reciter_packs_screen_test.dart test/onboarding_screen_test.dart` (`scoped_audio2.log`) | `+35: All tests passed!` |
| Audio transfer batch (`scoped_audio.log`) | host-guard +3 and all loaded suites passed before a tester OOM stopped suite loading; remaining files passed in the concurrency-1 rerun above |

### Full suite and coverage

FULL_SUITE: run 1 at code HEAD `8cca5b11`, default concurrency, exited
without a result: the flutter_tester ran out of memory while loading
suites (log `full_test_owner_decisions_oom1.log`, allocation errors at
lines 3058-3102). Run 2 at the same code HEAD, command
`flutter test --coverage --concurrency=2`
(log `full_test_owner_decisions2.log`, 31:14 elapsed): exit 1,
`+2166 -7`, 2173 tests total. Of the 7 failures, 2 were this wave's own
missed seam site in `test/downloads_unique_pair_test.dart`, fixed in
`1fcd58f6` and verified scoped (`scoped_pair_fix.log`: `+4: All tests
passed!`); the other 5 reproduce identically at base `63239994` in this
environment (see Deviations item 8). No third full run was made after
the test-only seam fix, because the fix touches no `lib/` code and the
5 remaining failures are environment failures at the base commit, not
wave regressions.

COVERAGE: LF=19146 LH=14980 78.24% recomputed from `coverage/lcov.info`
(199997 bytes) written by full run 2 at code HEAD `8cca5b11`. The later
commit `1fcd58f6` changes only a test file, so no `lib/` line counts
change.

Test delta reconciliation: backend/UI final 2155 at `447d7194`. New
tests this wave: D1 +4 (one predicate test, three disabled-state widget
tests), D2 +1 (candidate pack test), D3 +2 (tap-to-play,
unresolvable-server toast), D4 +2 (recovery with storage, recovery
empty), D5 +1 (English hemisphere letters), D6 +3 (host-guard file),
D7 +3 (third alarm, immediate replan, unwired-seam no-replan), D8 +2
(unknown skipped, all eight known). Total +18, expected 2173. Measured
run 2 total is 2166 + 7 = 2173. Exact match.

## Deviations and disclosures

1. `test/downloads_screen_test.dart` carries both D3 tests and the D6
   seam arguments for its `AudioDownloader` call sites. The whole file
   landed in the D3 commit `c70668da`; the D6 commit `2c43d7d3` carries
   the remaining seam call sites. No behavior difference.
2. The audio scoped batch under default concurrency hit a flutter_tester
   out-of-memory (`Shell: ... zone.cc: 95: error: Out of memory.`) while
   loading suites after `audio_redirect_guard_test.dart` had passed;
   `audio_content_type_test.dart` then failed to load with `Connection
   closed before test suite loaded`. The three not-yet-run files were
   rerun with `--concurrency=1` and passed (`scoped_audio2.log`). The
   killed hung processes were only the test invocations started by this
   session for the downloads tap test.
3. The D3 tap-to-play widget test uses an in-memory downloader double
   for the playback path. Root cause, measured twice: real drift/file IO
   started inside `testWidgets` cannot complete under fake-clock pumps,
   and the test timed out (10 minutes) with the tester idle. Removing
   the real-file writes and answering `downloadedPath` /
   `verifyDownloadedAt` from memory made the same assertions pass in
   about 2 seconds. Production code paths are unchanged.
4. `analyze_owner_decisions.log` sits at the repo root, gitignored and
   uncommitted, per the save-to-file requirement; its clean tail is
   pasted in Verification.
5. Untracked debris listed in the baseline section was never read,
   edited, staged or committed. `docs/internal/L15_WAVE_B_OLD_REPORT.md`
   was never opened.
6. Device results remain UNVERIFIED: no emulator and no physical-device
   leg ran in this wave.
7. Owner residuals outside this wave are unchanged: P-026 licensing
   sign-off, P-015 publishing `version.json`, P-013 docs push, and the
   P-008/P-009 production activation inputs.
8. Full run 2 failures, measured and split by cause:
   - This wave, fixed: `test/downloads_unique_pair_test.dart` (2 tests)
     called `downloadSurah` through a local `HttpServer` without the D6
     seam, so the new guard refused with `untrusted reciter server
     refused for download`. Fixed by injecting
     `serverTrustCheck: (_) => true` in commit `1fcd58f6`; scoped rerun
     `scoped_pair_fix.log` is `+4: All tests passed!`. A sweep of every
     `AudioDownloader(` construction in `test/` shows all other sites
     either already carry the seam or never call `downloadSurah`
     (playback-only doubles), consistent with run 2 passing them.
   - Not this wave, split by cause after toolchain checks:
     `test/update_gate_scale_probe_test.dart` (4 tests: Cairo font
     probe, two 320x640 textScale 2.0 cases, one 360x640 case;
     overflows of 115 and 82 pixels) passes under Flutter 3.47.8 at
     this wave's HEAD (`rerun_3478.log`: the 4 update-gate tests pass).
     Its failures under the machine's default Flutter 3.50.3 are
     toolchain drift (see item 11). `test/hijri_screen_test.dart`
     (320 dp at textScale 2.0, RenderFlex overflowed by 67 pixels)
     fails at this wave's HEAD under both 3.47.8 and 3.50.3, and at
     base `63239994` under both as well (worktree proofs:
     `base_check.log` under 3.50.3, `+1 -5` for the two files;
     `base_hijri_3478.log` under 3.47.8, `+1 -1` for the hijri file).
     This wave touches no hijri or update-gate code. All 5 were green
     in the backend/UI full run at `447d7194` on 2026-12-09 under
     Flutter 3.47.5. Left for a separate owner decision; not silently
     absorbed into D1-D8.
9. Two `reasonAr` strings in the D2 pack (entries 51-51 and 112-114)
   contain an em dash character copied verbatim from the candidate
   document (lines 17 and 19 of
   `docs/decisions/2026-11-02-first-reciter-pack-candidate.md`). The
   verbatim-build ruling for D2 wins for pack data; no other new text
   in this wave uses that character.
10. `pubspec.lock` was modified by `flutter pub get` side effects during
    test runs (a transitive `listen` entry and a `test_api` 0.7.12 to
    0.7.14 bump under Flutter 3.50.3 resolution). It is not part of
    this wave and was restored with `git checkout -- pubspec.lock`
    before this report; the committed lockfile is unchanged from
    `63239994`.
11. Toolchain drift on this machine, measured: the default
    `C:\src\flutter` upgraded from the pinned 3.47.5 to 3.50.3
    (framework revision dated 2026-12-10) while this wave was running,
    and the `fvm` shim itself fails to start under the new Dart
    (`Can't load Kernel binary: Invalid kernel binary format version
    (expected 141, found 138)`), although `.fvmrc` still pins 3.47.5.
    Consequences measured: under 3.50.3, `flutter analyze` reports 352
    `deprecated_member_use` infos (the new `material_ui` migration
    lint) and the 4 update-gate probe tests fail; under the fvm
    Flutter 3.47.8 binary (same 3.47 line as the pin), analyze is
    clean (`No issues found! (ran in 96.4s)`, saved to
    `analyze_owner_decisions.log`) and the update-gate tests pass.
    CI pins 3.47.5 (`.github/workflows/ci.yml`), so the 3.50.3 results
    are local environment drift, not code regressions. Restoring the
    pinned toolchain on this machine is an owner-machine decision
    outside D1-D8.

## Commits on this branch (local only, no push)

| SHA | Message |
| --- | --- |
| `942bc0cc` | fix(prayer): disable month share when there is nothing to share |
| `792b1fa5` | feat(recitation): add first reciter pack with reviewer pending |
| `c70668da` | feat(recitation): start playback from downloaded rows |
| `4794c29f` | fix(prayer): recover countdown focus when route extra is lost |
| `759d9727` | fix(onboarding): localize hemisphere letters |
| `2c43d7d3` | feat(recitation): guard download hosts with injectable trust seam |
| `a82d47bf` | fix(notifications): widen alarm probe and replan on config save |
| `8cca5b11` | fix(backup): skip unknown feelings on decode |
| `1fcd58f6` | test(recitation): admit local server in unique-pair downloads through trust seam |
