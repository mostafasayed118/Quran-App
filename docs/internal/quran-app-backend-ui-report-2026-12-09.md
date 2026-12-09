# Quran App Backend and UI Fix Report 2026-12-09

Branch: `fix/quran-backend-ui-2026-12-09`, cut from `fix/quran-full-check-2026-12-08` at `6fadcc67`.
Report commit: local only. No push, no PR, no merge, no tag. Device results UNVERIFIED (no emulator used, no physical device run in this campaign).

## Scope and method

Phase 1 inventoried all 20 feature back ends (Drift, backup, notifications, update gate, audio) and Phase 2 inventoried all 43 screens plus additions. Every candidate defect was verified at source before editing; candidates cleared as non-defects were not touched. Logic fixes shipped with reproducing tests (RED first, then GREEN). Shared systems (backup, audio, notifications, update, feelings cubits, settings cubit) were checked before choosing scoped test sets, so the final full suite was mandatory and was run.

## Commits in this campaign

Source: `git log --oneline 6fadcc67..HEAD` (output below, newest first).

- `447d7194` test(recitation): update untrusted-server pin to the surfaced failure state
- `2b6dc430` style(test): drop unnecessary import flagged by analyze
- `9830b757` style: dart format backend-ui wave files
- `b19297b1` fix(notifications): queue the boot-permission grace until plugin ready instead of dropping it
- `eec575c8` fix(ui): localized splash brand, hadith live search and title refresh, reader mushaf failure surface and localized slider digits, bookmarks meta failure strip, ramadan select-city action, countdown missing-focus copy
- `b393d41b` fix(recitation,tracker): surface untrusted-server refusal, fail closed on integrity-check errors, reject empty audio bodies, zero-byte files fall back to stream, wird failure feedback, surahs default-star gating
- `693fcfe7` fix(update,backup): plain-text policy fetch, safe policy parse, feelings-aware merge preview, hadith positions merge, tasbih clamp
- `6df8a6e4` fix(settings): clear adhan preview indicator on idle, locale-first track names in picker
- `d4638600` fix(feelings): toast save/delete failures, open saved verses in reader, empty state for feeling verses
- `7247b9d1` fix(feelings): guard emits after close, surface watch errors, report save/delete failure
- `d3e0248b` feat(l10n): additive keys for splash brand, countdown missing focus, hemisphere labels

Diff size before this report: source `git diff --stat 6fadcc67..HEAD` tail reads `39 files changed, 781 insertions(+), 40 deletions(-)`.

## Backend fixes

Broken (user-visible failure or silent loss):

- Feelings emits after close guarded; save/delete now return `Future<bool>` with caught failures logged; watch errors after Ready now emit Failed (`7247b9d1`).
- Tracker `finishWirdToday()` null plan/anchor/firstAyah exits now mark the action failed instead of returning silently (`b393d41b`).
- Playback untrusted stored server now emits `PlaybackState.failed(kind: PlaybackFailureKind.network)` instead of a silent return (`b393d41b`).
- Update gate live fetch used Dio default JSON response type, so an `application/json` answer decoded to a Map and the String cast threw before signature verification; fetch now requests plain text (`693fcfe7`). This was high severity: the network path could never succeed against a normal JSON endpoint.
- Backup feelings-only delta now counts in `BackupSummary.isEmpty` and appears in the merge preview, so it can actually be merged and is no longer silent (`693fcfe7`).
- Backup `hadith_positions_v1` now merges per pack taking the furthest offset, keeps local packs absent from the import, and skips invalid documents instead of erasing local positions or storing invalid JSON verbatim (`693fcfe7`).

Partial (degraded or misleading behavior):

- Adhan preview indicator now clears when the player emits idle on natural completion, via a cubit subscription cancelled in `close()` (`6df8a6e4`).
- Audio integrity-check exceptions fail closed (forget the unverifiable file) instead of playing it unverified (`b393d41b`).
- Zero-byte downloaded files fall back to streaming (registry `downloadedPath` length guard), and empty 200 download bodies are rejected instead of promoted to zero-byte done files (`b393d41b`).
- `VersionPolicy.fromJson` returns null or drops a non-String `expires_at` instead of throwing `TypeError` (`693fcfe7`).
- Crafted backup tasbih count/target negatives decode as zero (`693fcfe7`).
- Boot-permission grace is queued until plugin ready (same pattern as pending permission/plan) instead of being dropped on a slow init (`b19297b1`).

Missing (UI-called function absent or dead), backend side:

- None beyond the UI items below; no feature back end was entirely missing.

Verified complete with no change: Drift schema v4 migrations and idempotent repairs, reseed-in-transaction, backup document-key union merges and khatma newest-wins, notification serialized reschedule and targeted cancels, update-gate signature/expiry/cache-age/plausibility checks, audio resume/validators/size cap/markup guards/redirect re-validation/catalog allowlist.

## UI fixes

Broken screens/elements fixed:

- Hadith search field `onChanged` was a no-op; it now calls `search`/`clearSearch`, and the stale title `buildWhen` was removed so the title refreshes on every state (`eec575c8`).
- Reciter-surahs set-default star is disabled until a Ready state loads a reciter (`b393d41b`).
- Reader mushaf with zero assembled pages now shows the standard error pane with retry instead of `SizedBox.shrink`; slider labels use localized digits (`eec575c8`).

Partial fixes:

- Adhan picker rows put the locale name first (Arabic in AR, English in EN) with the other language as subtitle, mirroring the settings row (`6df8a6e4`).
- Splash brand text now uses the localized `splashLatinBrand` key (`eec575c8`, key in `d3e0248b`).
- Countdown missing-focus message now uses `nextPrayerNoFocus` instead of the misleading no-city copy (`eec575c8`, key in `d3e0248b`). Full auto-load when route `extra` is lost remains an owner decision (below).
- Reciter-surahs empty message distinguishes filtered-downloads-empty from no-results (`b393d41b`).

Missing states added:

- Feeling-verses empty state; saved-verses rows open the reader at the verse; save/delete failures toast `genericError` (`d4638600`).
- Bookmarks meta failure strip with generic error copy and retry (`eec575c8`).
- Ramadan no-city empty state gains a select-city action that reloads on return (`eec575c8`).

## Owner decisions (not fixed here)

1. Prayer-month share button silent no-op. Options: implement share, or remove the button. Recommendation: remove until a real share payload exists.
2. Reciter packs permanently empty (decision 2026-11-02 D2). Needs content plus a named reviewer before any UI change matters.
3. Downloads rows cannot start playback. Documented read-only surface; needs `PlaybackCubit` in the downloads route plus server/surahList carried by `InstalledDownload`. Recommendation: separate scoped wave.
4. Countdown auto-load recovery when route `extra` is lost. Only the misleading message was fixed; full load is an architecture decision.
5. Onboarding hemisphere letters. Localized keys `onboardingNorth/South/East/West` were added (`d3e0248b`) and the code change was attempted, then reverted: frozen behavior pins in `test/onboarding_screen_test.dart` assert the Latin `N/S/E/W` letters. The keys currently have no code usage. Recommendation: owner rules whether the pin or the localization wins.
6. Audio download initial-host trust (A2). The catalog writer already filters servers and playback refuses untrusted servers. A downloader-level guard was implemented and reverted because transfer-mechanics tests legitimately use a local HTTP server; production reachability requires a legacy or edited DB row. Recommendation: owner decides whether defense-in-depth at the cubit entry justifies new test doubles.
7. Notifications N1 (live-alarm probe samples first 2 upcoming alarms; documented tradeoff) and N3 (prayer-config saved before `PrayerTimesCubit.start()` replans only at next boot/background task). Both low severity, recorded, not changed.
8. Backup feeling-string validation (B3 remainder). Unknown or empty feeling strings in a crafted backup are stored and read back mapped to `FeelingKey.qalaq`. Low severity, recorded, not changed in this wave (tasbih clamp was fixed).

## Test evidence

Scoped runs during the wave (each ending `All tests passed!`): feelings subtree plus saved-verses tests `+39`; adhan picker files `+12`; version wire plus backup regressions plus version gate `+26`; backup merger files `+43`; audio/downloads/wird files `+40`; hadith/ramadan/countdown/splash/reader/bookmarks files `+29` and `+13`; onboarding plus bookmarks `+13` after the hemisphere revert; notifications binding files `+30`; playback trust `+2` after the pin update.

Full suite, first run at `2b6dc430`: command `cmd /c "flutter test --coverage > C:\Users\ASUS\AppData\Local\Temp\opencode\full_test_backend_ui.log 2>&1"`, exit 1, tail `17:18 +2154 -1: Some tests failed.` with the single failure `test/playback_server_trust_test.dart: an untrusted stored server neither plays nor downloads`. That Class A pin asserted the old silent `PlaybackState.initial()`; it was updated to assert the surfaced failure state while keeping the neither-plays-nor-downloads assertions (`447d7194`). This is a disclosed deviation from the run-full-suite-once plan, forced by the intentional behavior change.

Full suite, final run at `447d7194`: command `cmd /c "flutter test --coverage > C:\Users\ASUS\AppData\Local\Temp\opencode\full_test_backend_ui2.log 2>&1"`, exit 0, tail `11:49 +2155: All tests passed!`. Test count delta against the prior campaign baseline of 2141 is +14, matching the new tests added here (feelings failure 5, adhan preview/locale 2, version wire 3, backup regressions 4).

Coverage from the final run artifact `coverage/lcov.info`, recomputed by summing `LF:`/`LH:` lines: LF=19083, LH=14892, pct=78.04.

Analyze at final code HEAD `447d7194`: `flutter analyze` printed `No issues found! (ran in 97.6s)`. (An earlier analyze at `9830b757` found one info, an unnecessary import in the new backup regression test, fixed in `2b6dc430`.)

Regression spot-checks for prior fixes (P-008 signed-manifest infrastructure, P-017 pack downloader scope, P-022 library pack policy, P-023/P-024/P-025 file splits, migrations, backup, audio) are covered by the final full suite passing at 2155 tests; no prior-campaign test was edited except the one disclosed playback trust pin.

## Most important fix

The update-gate live fetch (`693fcfe7`): with Dio's default JSON response type, a standards-compliant `application/json` policy endpoint could never be fetched, verified, or cached, so the force-update gate silently depended on stale cache only. One-line response-type change plus parse hardening, proven by a JSON-content-type adapter test that the old code failed.

## Remaining owner items (top 3)

1. Play licensing sign-off (P-026) still blocks the store listing; the in-app licenses screen already exists.
2. Publish `web/public/version.json` to Cloudflare Pages so the now-working live policy fetch has a production endpoint (P-015 residual, plus the docs-branch push P-013).
3. Decide the eight owner decisions above, starting with the countdown extra-lost recovery and the onboarding hemisphere pin-versus-localization ruling.
