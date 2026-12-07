# Audit Remediation Waves Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `executing-plans` (native) or `subagent-driven-development` (one fresh subagent per task). Steps use checkbox (`- [ ]`) syntax. Every task starts by verifying its finding at source; a finding that does not reproduce is recorded DISPROVED and skipped, never "fixed".

**Goal:** Close the verified findings of the 2026-12-07 five-dimension audit (overall 8.05/10) in gated waves without regressing the 2066-test baseline, the architecture guard, or the frozen-test policy.

**Architecture:** One branch per wave, `wave/audit-<kebab-name>`, cut from `main` at `c8380d61`. Tasks inside a wave commit onto that branch (never a branch per task). Each wave ends with `flutter analyze` = 0, the full `flutter test` at a new exact count, and `dart format` clean. Structural work that rewrites frozen-test surfaces is isolated in owner-gated waves and never mixed with behaviour fixes. Commits and pushes happen only on explicit owner GO.

**Tech Stack:** Flutter 3.47.5 / Dart 3.13.4 · flutter_bloc + freezed · drift · get_it · go_router · dio · just_audio · `cryptography` · Astro site under `web/`.

**Spec:** the audit report produced in the 2026-12-07 session (per-dimension scores, file:line findings, subagent corrections). The inventory below is its normalized, de-duplicated form.

## Global Constraints

- `AGENTS.md` hard rules apply: dependency direction `app → features → core → packages`; `core/` never imports a feature; presentation never imports another feature's data; cross-feature needs go through `core/domain/` ports; l10n additive and symmetric (AR template → EN mirror, generated files committed); explicit-pathspec commits, never `git add -A`; **no commit or push without explicit owner approval**.
- Baseline at `c8380d61`: `flutter analyze` **0 issues**; full `flutter test` **2066 passed / 0 failed**; `dart format --set-exit-if-changed lib test` clean (989 files).
- Frozen tests: Class A = behaviour pins (never edited in a wave; a need = STOP and report); Class B = inventory pins (editable only when additive/deliberate, intent preserved, delta recorded). Registry: `docs/decisions/2026-11-02-frozen-test-policy.md`.
- No new dependency without an explicit owner grant.
- Every task verifies its finding at source before editing. The qibla "unused import" finding is already DISPROVED (`qibla_screen.dart` is a part-library; its parts use `heading_service.dart`; `dart analyze` clean).
- One behaviour per test; every bugfix ships a test that fails before and passes after.
- Widget tests use bounded pumps (`pump()`), never `pumpAndSettle` when drift is loading.
- Gates per wave, run from the repo root:
  - `flutter analyze --no-pub` → expect `No issues found!`
  - `flutter test --no-pub` → record the exact count; it must be `2066 + added tests` with 0 failures
  - `dart format --output=none --set-exit-if-changed lib test` → 0 changed
- Working tree already carries docs-only debris (`docs/store/licensing-matrix.md` modified; `docs/internal/`, `docs/previews/`, `docs/store/licensing-signoff-2026-12-05.md` untracked). Never stage or commit it.

## Review Focus

The failure modes most likely to bite a user, in order. Each is pinned by a test in the task that owns the code.

1. **SavedVerses error path** — a failing watch must render a localized error with retry, never an endless spinner (`saved_verses_screen.dart` casts `as SavedVersesReady`).
2. **English locale** — no Arabic month name or Arabic-Indic digit may appear on an English screen; one tile must not mix digit systems.
3. **Reader position** — fast scrolling must never persist an older verse after a newer one (unordered fire-and-forget writes).
4. **Corrupt persisted JSON** — data loss must be logged, never silent (qada fasts, azkar counters/favorites).
5. **Download queue** — extracting the duplicated dedupe guard must not double-queue, skip, or drop a row.
6. **Frozen tests** — no Class A assertion may be edited without an owner ruling recorded in the ledger.
7. **Architecture guard** — after any port change, `allowedFeatureEdges` must still equal the live edge set (the guard test enforces exact equality).

---

## Finding Inventory

Legend: **V** = verified by the orchestrator at source · **S** = verified only by the dimension subagent (re-verify at task start) · **GO** = needs an owner ruling before the fix.

| ID | Finding | Dim | Ver | Wave |
|---|---|---|---|---|
| F01 | `SavedVersesState` has no failed arm; cubit only logs; screen casts | MQ | V | W1 |
| F02 | Silent decode→empty in `qada_repository.dart:56-58`, `azkar_saved_state_repository.dart:97-99,111` | CQ | V | W1 |
| F03 | English UI shows Arabic date; mixed digits on saved-verse tile | CQ | V | W1 |
| F04 | Reader last-read writes unordered / fire-and-forget per verse crossing | PF | V | W1 |
| F05 | Home reload uncoalesced fan-out on resume/pop | PF | V | W1 |
| F06 | Duplicated 14-line queue-dedupe guard in `downloads_cubit.dart:188-206` vs `:222-241` | CQ | V | W1 |
| F07 | README says 2012 tests (actual 2066); ARB parity comment says 440 keys (actual 539) | MQ | V | W1 |
| F08 | `SearchField` bypassed by raw `TextField` in hadith + translation search | MQ | V | W2 |
| F09 | Palette status tokens repeated 12× (48 literals → 2 sources) | CQ | V | W2 |
| F10 | Three date-key implementations, two formats | CQ | S | W2 |
| F11 | Hand-rolled `mm:ss` formatter next to shared duration helpers | CQ | S | W2 |
| F12 | Dead `Feeling.nameAr` label source | MQ | V | W2 |
| F13 | Four dead l10n keys (`continueReading`, `onboardingIntro`, `zakatFootnote`, `stopAction`) | CQ | V | W2 |
| F14 | Five `_FakeCdn`, four `_FakeSource`, three `_FakeUthmani` copies despite `test/support/` | MQ | V | W2 |
| F15 | `LifecycleTicker` bypassed by a 48-line copy; four hand-rolled resume hooks | MQ | V | W2 |
| F16 | `FeelingsRepository` imports quran `data/` directly, bypassing the documented port | AR | V | W3 |
| F17 | Ports typed on drift rows; legacy row members enforced by comment only | AR | V | W3 |
| F18 | Composition root calls `PackDownloader.trimReadCache()` directly (no port) | AR | V | W3 |
| F19 | `library_sheet` falls back to `GetIt.instance<PackDownloader>()`; both call sites omit it; registration conditional | AR | V | W3 |
| F20 | Data↔presentation test seams (2 files) not pinned by the drift guard | AR | V | W3 |
| F21 | `LibraryPackKind` policy spread over 6 switches / 3 layers | AR | V | W3 |
| F22 | Cross-feature playback wired ad hoc in `feelings_routes` instead of a port | AR | V | W3 |
| F23 | `ReaderCubit` SRP: 8+ deps, 4 jobs, 10 settings methods | AR | V | W3-GO |
| F24 | DIP only half applied: 13 cubits take concrete repositories | AR | V | W3-GO |
| F25 | Debug builds accept an unsigned remote update policy | SEC | V | W4a |
| F26 | Web headers: no COOP/CORP; HSTS lacks `includeSubDomains` | SEC | V | W4a-GO |
| F27 | Plaintext backup export is the primary action | SEC | V | W4b-GO |
| F28 | Reciter catalog unsigned; whole table replaced | SEC | V | W4b-GO |
| F29 | Recitation audio has no integrity pin | SEC | V | W4b-GO |
| F30 | User tables unencrypted at rest | SEC | S | W8-GO |
| F31 | Beta/0.x plugins in the release artifact | SEC | V | W8-GO |
| F32 | Month screens compute 28–31 adhan days synchronously | PF | V | W5 |
| F33 | Reminder re-plan recomputes a 7-day horizon | PF | S | W5 |
| F34 | Search total `COUNT(*)` per signature with a one-entry memo | PF | V | W5 |
| F35 | Ayah sheet reads every installed pack; 2-entry/24 MiB cache | PF | V | W5 |
| F36 | Hadith search is leading-wildcard `LIKE` with OFFSET paging | PF | V | W5 |
| F37 | ~10 executor statements in `beforeOpen` | PF | V | W5 |
| F38 | Qibla emits a state per magnetometer sample | PF | S | W5 |
| F39 | Mushaf page TextSpan rebuilt in `build` | PF | S | W5 |
| F40 | Frozen-test shims live in production state classes; six `message` pins are tautologies | MQ | V | W6-GO |
| F41 | `pumpAndSettle` in 79 test files that construct a real DB (322 calls / 113 files) | CQ | V | W6-GO |
| F42 | Flat test root (521 of 530 files directly in `test/`) | MQ | V | W8 |
| F43 | `assetlinks.json` carries the local release fingerprint; Play App Signing fingerprint is unknown | SEC | V | W8 (ops) |
| F44 | Exported widget receiver without a permission guard (forced redraw only; no data flows in) | SEC | V | W8 (docs) |

Count check: 44 findings. 32 land in no-gate waves (W1 7 · W2 8 · W3 core 7 · W4a 1 · W5 8 · W8 docs 1), 12 need an owner ruling or an ops step (F23, F24, F26, F27, F28, F29, F30, F31, F40, F41, F42, F43).

---

## W1 — Reliability & correctness

**Branch:** `wave/audit-reliability` · **No owner gate** · Exit: F01–F07 closed, gates green.

### Task 1.1 (F01) SavedVerses failure arm

**Files:** Modify `lib/features/feelings/presentation/feelings_state.dart`, `lib/features/feelings/presentation/saved_verses_cubit.dart`, `lib/features/feelings/presentation/saved_verses_screen.dart`; Create `test/features/feelings/saved_verses_failure_test.dart`.
**Interfaces:** Produces `SavedVersesFailed`, `SavedVersesCubit.retry()`.

- [ ] **Step 1: Failing test.** In `saved_verses_failure_test.dart`, build the cubit with a `FeelingsRepository` double whose `watchSaved()` returns `Stream.error(StateError('boom'))`. Assert `cubit.stream.first` is `SavedVersesFailed`; then make the double return a valid stream, call `retry()`, and assert a `SavedVersesReady` arrives.
- [ ] **Step 2: Run it.** `flutter test test/features/feelings/saved_verses_failure_test.dart` → FAIL (no `failed` factory).
- [ ] **Step 3: Implement.** Add `const factory SavedVersesState.failed() = SavedVersesFailed;`. In `start()`, `onError`: if `isClosed` return; `_started = false; _sub = null; emit(const SavedVersesFailed());`. Add `Future<void> retry() => start();`. In the screen's `BlocBuilder`, switch: `SavedVersesLoading` → `LoadingView()`, `SavedVersesFailed` → `ErrorPane(onRetry: cubit.retry)`, `SavedVersesReady` → existing body (no cast), empty → `EmptyState`. Use the shared views' real constructors (read `lib/core/widgets/error_pane.dart` and `loading_and_error_views.dart` first).
- [ ] **Step 4: Run it.** Same command → PASS. Also run `flutter test test/features/feelings/`.
- [ ] **Step 5: Gate.** `flutter analyze --no-pub`; commit on GO: `fix(feelings): surface a saved-verses failure with retry`.

### Task 1.2 (F02) Log silent decode failures

**Files:** Modify `lib/features/ramadan/data/qada_repository.dart`, `lib/features/azkar/data/azkar_saved_state_repository.dart`; Test `test/qada_repository_test.dart` / `test/azkar_saved_state_test.dart` (create if absent).
**Interfaces:** Consumes `appLog(String, {name, error, stackTrace})` from `core/utils/app_log.dart`.

- [ ] **Step 1: Test.** Corrupt persisted value (`'not json'`) → the reader returns its documented empty result and does not throw. (Log capture is not asserted; the log call is verified by reading.)
- [ ] **Step 2: Verify RED only if the reader currently throws**; otherwise this is a behaviour-preserving hardening: keep the test as the pin.
- [ ] **Step 3: Implement.** In each catch: `appLog('<area> decode failed', name: 'quran_yahdi/<area>', error: error.runtimeType, stackTrace: stackTrace);` then return the same empty value. Never log the payload or exception object (it may embed user content).
- [ ] **Step 4: Gate.** Targeted tests, then the full suite in the wave gate.

### Task 1.3 (F03) Locale-aware date + digits

**Files:** Modify `lib/core/utils/arabic_date.dart`, `lib/features/feelings/presentation/saved_verses_screen.dart`; Test `test/arabic_date_test.dart` (create) + `test/features/feelings/saved_verses_screen_test.dart` (extend).
**Interfaces:** Produces `String formatLocalizedDate(AppLocalizations loc, DateTime date)` (or an equivalent signature matching how `loc` exposes month names/digits; inspect `lib/l10n/app_localizations.dart` and `core/l10n/app_localizations_digits.dart` first).

- [ ] **Step 1: Verify callers.** `rg -n "formatArabicDate" lib test`; if other screens use it, list them in the task report and migrate all or keep both with a doc note.
- [ ] **Step 2: Failing test.** With an `en` localizations instance, `formatLocalizedDate(loc, DateTime(2026, 11, 26))` contains `November` and Western digits `26`/`2026` and contains no Arabic-Indic digit. With `ar`, it equals the current Arabic output. Pin the tile label too: subtitle digits match the title's digit system.
- [ ] **Step 3: RED.** `flutter test test/arabic_date_test.dart` → FAIL.
- [ ] **Step 4: Implement.** Choose month names from the localization (a `hijriMonths`-style table if one exists, otherwise add `monthNames` to both ARBs as a 12-item list or reuse an existing date API such as `MaterialLocalizations.formatMonthYear`); route every number through `loc.digits(...)`.
- [ ] **Step 5: GREEN + gate.** Targeted tests, then wave gates.

### Task 1.4 (F04) Serialize reader position writes

**Files:** Modify `lib/features/quran/presentation/reader/reader_cubit.dart`; Test `test/features/quran/reader_position_queue_test.dart` (create).
**Interfaces:** Produces a latest-wins write queue; public behaviour of `onVisibleAyah(int)` unchanged (still awaits the drain).

- [ ] **Step 1: Failing test.** A `LastReadSource` double records write order and completes writes via per-call `Completer`s. Call `onVisibleAyah(1)` (not awaited), then `2`, then `3`; complete 1, 2, 3 in that order; assert the recorded final stored value is `3` and the recorded writes are monotonic (`1,3` or `1,2,3`, never `…,1` after `3`). With the current code, the test fails or the order assertion fails.
- [ ] **Step 2: RED.** Run it.
- [ ] **Step 3: Implement.** Fields `Future<void>? _persistInFlight; int? _pendingAyah;`. `onVisibleAyah(id)`: if `id <= 0 || id == _lastVisibleAyahId` return; set `_lastVisibleAyahId = id; _currentAyahId = id; _pendingAyah = id;` if `_persistInFlight == null` start `_drainPersist()`, else return `_persistInFlight!`. `_drainPersist()` loops while `_pendingAyah != null`: take it, await `_saveLastRead`, await the wird sink for that ayah, clear if unchanged. Keep errors logged exactly as now.
- [ ] **Step 4: GREEN** plus `flutter test test/features/quran/`.
- [ ] **Step 5: Gate.**

### Task 1.5 (F05) Coalesce home reloads

**Files:** Modify `lib/features/home/presentation/home_cubit.dart`; Test `test/home_reload_coalescing_test.dart` (create).

- [ ] **Step 1: Failing test.** A slow `LastReadSource` (Completer) counts calls. Trigger `reload()` three times while the first is pending; complete it; assert the data layer saw **2** loads at most (first + one coalesced), the final state is ready, and `_reloadSeq` semantics still discard a stale result (a second scenario: slow first, fast second → final state reflects the second).
- [ ] **Step 2: RED.**
- [ ] **Step 3: Implement.** Keep `_reloadSeq`. Add `Future<void>? _inFlight; bool _queued = false;`. `reload()`: if `_inFlight != null` { `_queued = true; return _inFlight!;` } `_inFlight = _run(); try { await _inFlight; } finally { _inFlight = null; if (_queued) { _queued = false; unawaited(reload()); } }`. `_run()` is the current body.
- [ ] **Step 4: GREEN** plus `flutter test test/home*`.
- [ ] **Step 5: Gate.**

### Task 1.6 (F06) Extract the downloads dedupe guard

**Files:** Modify `lib/features/recitation/presentation/downloads/downloads_cubit.dart`; gate on the existing `test/downloads_cubit_test.dart` / `downloads_screen_test.dart`.

- [ ] **Step 1: Baseline.** Run the existing downloads tests → record green.
- [ ] **Step 2: Implement (behaviour-identical).** Private `bool _isPending(String rowId, int surahNumber)` reproducing the three checks (state item queued/downloading/done; `_queue.any`; `_active` tuple). `enqueue` uses `if (_isPending(...)) return;`; `enqueueAll` uses `if (_isPending(...)) continue;`.
- [ ] **Step 3: GREEN.** Same tests pass unchanged. Optionally add one test pinning that an active row is skipped by `enqueueAll`.
- [ ] **Step 4: Gate.**

### Task 1.7 (F07) Docs truth pass

**Files:** Modify `README.md:63` (`2012 اختبار` → `2066 اختبار` or replace with "the exact count is in `docs/campaign-ledger.md`"), `test/arb_key_parity_test.dart:6` comment (440 → 539).

- [ ] **Step 1:** Re-measure before editing: count ARB keys (539/539 verified 2026-12-07) and confirm the suite count from this wave's run.
- [ ] **Step 2:** Edit the two lines; no code change.
- [ ] **Step 3:** `flutter test test/arb_key_parity_test.dart` → green.

**W1 gate:** `flutter analyze --no-pub` 0 · full suite `2066 + N` passed / 0 failed · format clean · report each finding CLOSED or DISPROVED with file:line.

---

## W2 — Deduplication & shared primitives

**Branch:** `wave/audit-dedupe` · **No owner gate except F13 (Class B l10n pin)** · Exit: F08–F15 closed.

### Task 2.1 (F08) Adopt `SearchField`
**Files:** `lib/features/library/presentation/hadith/hadith_screen.dart:109`, `lib/features/library/presentation/search/translation_search_screen.dart:101`; Tests: the two existing screen tests.
- [ ] Read `lib/core/widgets/search_field.dart` first; if it lacks a clear callback, add optional `VoidCallback? onClear` (additive).
- [ ] Failing widget test: `expect(find.byType(SearchField), findsOneWidget)` in each screen.
- [ ] Replace both raw `TextField`s; delete local clear `setState` hacks.
- [ ] Existing screen tests + the new assertions green; gate.

### Task 2.2 (F09) Collapse palette status literals
**Files:** `lib/core/theme/prayer_palette.dart`; Test: extend `test/wcag_contrast_test.dart` or a new `prayer_palette_test.dart`.
- [ ] Failing test: collect every light `PrayerPalette` instance and assert a single distinct `success`/`error`/`info`/`goldText` value across them (and likewise for dark). It fails today only if literals drifted; if they are already identical, the test pins the invariant for the future.
- [ ] Introduce `class _StatusColors { const _StatusColors({...}); static const light = …; static const dark = …; }` and reference `_StatusColors.light.success` etc. in each palette. Zero visual change.
- [ ] Test green; gate.

### Task 2.3 (F10) One padded date key
**Files:** `lib/core/utils/date_only.dart`, `lib/features/azkar/presentation/azkar_cubit.dart:308-312`, `lib/features/ramadan/data/qada_repository.dart:61-65`; Test `test/date_only_test.dart`.
- [ ] Failing test: `paddedDayKey(DateTime(2026, 1, 5)) == '2026-01-05'` and `dayKey(DateTime(2026, 1, 5)) == '2026-1-5'` (unchanged persisted format).
- [ ] Add `paddedDayKey`, replace both local implementations, keep persisted strings byte-identical (assert in the qada/azkar tests).
- [ ] Gate.

### Task 2.4 (F11) Shared duration formatter
**Files:** `lib/core/utils/arabic_numbers.dart`, `lib/features/recitation/presentation/playback/player_sheet.dart:89-97`.
- [ ] Read the existing `formatDurationHm/Hms` and write the exact expected strings for `mm:ss` first (`formatDurationMs`).
- [ ] Failing unit test for `formatDurationMs` (e.g. 0 → `00:00`, 65 s → `01:05`, 3 600 s → `60:00`), then replace `_clock`.
- [ ] Player sheet tests green; gate.

### Task 2.5 (F12) Delete the dead feeling label source
**Files:** `lib/features/feelings/domain/feeling.dart:15,60`.
- [ ] Verify with `rg -n 'nameAr' lib test` that `Feeling.nameAr` and `FeelingKey.nameAr` are unread (2026-12-07: only definitions + an unrelated `surah.nameAr`).
- [ ] Delete the getter/field; if the constructor takes it, remove the argument at all 8 enum members and the catalog.
- [ ] `flutter test test/features/feelings/` + full gate.

### Task 2.6 (F13) Remove four dead l10n keys *(Class B inventory update)*
**Files:** `lib/l10n/app_ar.arb`, `lib/l10n/app_en.arb`, regenerated `lib/l10n/app_localizations*.dart`, and any pinned key inventory in `test/`.
- [ ] Re-verify each key is unreferenced in `lib/` and `test/` outside generated files: `rg -n '\bcontinueReading\b|\bonboardingIntro\b|\bzakatFootnote\b|\bstopAction\b' lib test`.
- [ ] Delete the 4 AR/EN pairs; `flutter gen-l10n`.
- [ ] Update the l10n inventory pin (Class B) with the exact delta `−4 keys`; record it in the wave report.
- [ ] `flutter test test/arb_key_parity_test.dart` + full gate.

### Task 2.7 (F14) Shared test fakes
**Files:** `test/support/fakes.dart` (extend), 5 `_FakeCdn` files, 4 `_FakeSource` files, 3 `_FakeUthmani` files.
- [ ] Read all copies; note differences (some record `requested`). Design one parameterized `FakeCdn({bool recordRequests = false})`, `FakePrayerConfigSource`, `StubUthmani`.
- [ ] Replace copies; assertions unchanged.
- [ ] Full suite green (this is test-only but large: run the affected files first, then the full gate).

### Task 2.8 (F15) One lifecycle ticker
**Files:** `lib/core/widgets/lifecycle_ticker.dart`, `lib/features/prayer/presentation/prayer_times/prayer_times_list.dart`, `home_screen.dart:143-147`, `qibla_screen.dart:92`, `settings_reminders.dart:59-62`.
- [ ] Extend `LifecycleTicker` with an `onTick` callback (additive) or extract a `LifecycleObserver` mixin.
- [ ] Failing test: the prayer times list ticks only in the foreground and cancels on pause (there is already `qibla_inactive_pause_test` precedent).
- [ ] Replace the 48-line copy; migrate the other resume hooks only where behaviour is identical.
- [ ] Gate.

**W2 gate:** analyze 0 · full suite at the new count · format clean · the l10n inventory delta recorded.

---

## W3 — Architecture boundaries

**Branch:** `wave/audit-architecture` · F16–F22 no gate; F23–F24 need GO · Exit: guard still exact.

### Task 3.1 (F16) Route feelings through ports
**Files:** `lib/features/feelings/data/feelings_repository.dart:4-5`, `lib/core/domain/ayah_lookup.dart`, new `lib/core/domain/verse_text_source.dart`, `lib/features/quran/data/uthmani_text_source.dart`, `lib/app/di/injector_feature_registrations.dart`, `test/architecture_guard_test.dart`.
- [ ] Read the whole feelings repository; list every quran symbol it uses.
- [ ] Add the missing domain-typed members (e.g. `Future<AyahRef?> ayahRefBySurahAndNumber(int surah, int number)` to `AyahLookup` via its extension/interface, and `abstract interface class VerseTextSource { Future<String?> uthmaniForAyah(int surah, int ayah); }` in `core/domain`).
- [ ] Implement them in the quran data layer; register the port in DI.
- [ ] Change `FeelingsRepository` to take the ports; delete the two imports.
- [ ] Update `allowedFeatureEdges` by removing `feelings->quran` (the exact-set test forces this), or keep it if quran→other edges still need it (it is a separate edge; remove only `feelings->quran`).
- [ ] `flutter test test/architecture_guard_test.dart` + feelings tests; gate.

### Task 3.2 (F17) Row-typed port guard
**Files:** new `test/architecture_port_rows_test.dart`.
- [ ] Read `core/domain/ayah_lookup.dart`; the legacy members are `ayahById`, `surahById`, `ayahsForRange`.
- [ ] Test: scan `lib/features/**` (excluding `features/quran/data/**`) and `lib/app/**` for `.ayahById(`/`.surahById(`/`.ayahsForRange(` and assert zero hits; allow the port definition and `test/`.
- [ ] No production change unless a hit appears; fix any hit by using the `AyahLookupRefs` accessors.
- [ ] Gate.

### Task 3.3 (F18) Read-cache trimmer port
**Files:** new `lib/core/domain/read_cache_trimmer.dart`, `lib/app/app.dart:107-108`, `lib/features/library/data/pack_downloader.dart`, DI.
- [ ] Define `abstract interface class ReadCacheTrimmer { void trimReadCache(); }`; `PackDownloader implements ReadCacheTrimmer` (method already exists).
- [ ] Register it when the downloader is registered; `app.dart` asks `getIt<ReadCacheTrimmer?>()` (isRegistered guard stays).
- [ ] Existing app tests green; gate.

### Task 3.4 (F19) Pass the downloader, drop the locator fallback
**Files:** `lib/features/library/presentation/ayah_sheet/library_sheet.dart:56`, `lib/features/home/presentation/home_cards.dart:544-548`, `lib/features/quran/presentation/reader/reader_verses.dart:556-560`.
- [ ] Failing test: open the ayah sheet from home with a stub downloader and assert no `GetIt` access (or that the sheet shows "translation unavailable" when the downloader is absent).
- [ ] Pass `downloader:` from both call sites (they can read it from the DI through their cubit/screen wiring); if absent, render a localized unavailable state instead of constructing the cubit.
- [ ] Delete the `GetIt.instance` fallback.
- [ ] Gate.

### Task 3.5 (F20) Pin the data→presentation seams
**Files:** `test/architecture_presentation_drift_test.dart`.
- [ ] Read the existing detector at `:45`.
- [ ] Add `dataImportsPresentation()` scanning `lib/features/*/data/**` for imports of `../presentation/`; pin the two known files (`playback_row_entry.dart`, `mushaf_page_block_rows.dart`) with reasons, mirroring `featureDataFlutterAllowlist`.
- [ ] Test green (it must fail if a third file appears); gate.

### Task 3.6 (F21) PackKind policy object
**Files:** `lib/features/library/domain/library_pack.dart:140`, `data/library_catalog.dart:29`, `data/pack_downloader_sniff.dart:84`, `data/pack_installer.dart:97,350`, `presentation/library_screen.dart:180`.
- [ ] Map each switch's cases to policy methods: `validate(pack)`, `sniffFile(...)`, `installStrategy`, `label(loc)`, `tabFor(kind)`.
- [ ] Failing test: a table-driven test over `LibraryPackKind.values` asserting every policy method is exhaustive and matches today's per-kind behaviour (capture today's outcomes first).
- [ ] Implement `PackKindPolicy` in `library/domain`; delegate the six switches.
- [ ] Gate.

### Task 3.7 (F22) Playback port for "play surah"
**Files:** `lib/core/domain/media_playback_control.dart`, the recitation adapter, `lib/app/routes/feelings_routes.dart:76-77`.
- [ ] Read the port and its adapter; add `Future<void> playSurah({required int surah, String? surahName});` if not present.
- [ ] Failing test: the feelings route calls the port, not `PlaybackCubit` (assert via a fake port and `verify`-style recording).
- [ ] Wire the adapter to `PlaybackCubit`; change the route.
- [ ] Gate.

### Task 3.8 (F23) Split `ReaderSettingsCubit` *(GO — large)*
**Files:** `lib/features/quran/presentation/reader/reader_cubit.dart:265-384`, new `reader_settings_cubit.dart` + state, `reader_screen.dart`, DI/route scope, `test/` reader settings tests.
- [ ] Before editing: capture the baseline `flutter test test/reader*` count and list every test touching font scale/line height.
- [ ] Move the 10 settings methods and `ReaderSettingsSource`/`ReaderLayoutSource` dependencies into the new cubit (own freezed state); provide it beside the reader cubit in the route scope.
- [ ] Existing behaviour tests must pass unchanged; only wiring/constructor edits allowed (Class A assertions untouched).
- [ ] Gate. **STOP if any frozen assertion must change.**

### Task 3.9 (F24) DIP for concrete cubit dependencies *(GO)*
- [ ] Owner ruling first: this touches constructors used by frozen tests. If approved, do it one feature per commit, declare `XSource` interfaces in each feature's `domain/`, and keep every existing test assertion untouched.
- [ ] Deferred until the ruling; list the 13 cubits in the report.

**W3 gate:** architecture guard tests green with exact edge equality · analyze 0 · full suite · format.

---

## W4a — Security hardening (safe)

**Branch:** `wave/audit-security-safe` · F25 no gate; F26 needs GO for HSTS.

### Task 4.1 (F25) Debug policy opt-in
**Files:** `lib/features/update/data/version_policy_service.dart:198,214`; Test `test/version_policy_service_test.dart`.
- [ ] Failing test: in a non-release instance with an empty public key, an unsigned policy is rejected unless `allowUnsignedPolicy: true` is explicitly passed.
- [ ] Add a constructor flag defaulting to false, read from `const bool.fromEnvironment('QURAN_ALLOW_UNSIGNED_POLICY')`; keep release fail-closed regardless.
- [ ] Update the existing debug tests with the explicit flag (assertions unchanged otherwise).
- [ ] Gate.

### Task 4.2 (F26) Web header hardening *(GO for HSTS includeSubDomains)*
**Files:** `web/public/_headers`.
- [ ] Add `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Resource-Policy: same-origin`; on owner approval append `; includeSubDomains` to HSTS.
- [ ] `npm run budget` (or `npm run gates`) under `web/` → green; the CSP hash gate must still pass.

---

## W4b — Security design decisions *(GO)*

These are not mechanical fixes; each needs an owner decision before code.

### Task 4.3 (F27) Encrypted backup by default
Options: (A) swap the two tiles so the encrypted export is primary and plaintext sits behind an explicit acknowledgement dialog; (B) keep the order and strengthen copy only. **Recommend A.** Files: `backup_section.dart`, ARB (additive), tests.

### Task 4.4 (F28) Reciter catalog authenticity
Options: (A) merge-only refresh: ship the catalog snapshot as an asset, allow upstream to add reciters, never let it rename/rewrite an existing reciter's name or server; (B) sign the catalog with the existing Ed25519 tooling (needs a signing step and key custody); (C) pin a digest of `(id → server, surah_list)`, which breaks on every legit upstream edit. **Recommend A** (offline, no new keys), with length caps. Files: `reciter_repository.dart`, `assets/data/`, tests.

### Task 4.5 (F29) Audio integrity
Options: (A) signed manifest for all reciters (240×114 files; requires hashing ~tens of GB); (B) manifest for the 9 featured reciters only (1026 files) generated by a new `tools/build_audio_manifest.dart`; (C) accept the risk and document it in `PRIVACY.md`/SECURITY notes; (D) verify structure only (MP3 header, duration plausibility, content-length). **Recommend B + D** for the first cut. Files: `audio_downloader*.dart`, new tool, a manifest asset, tests.

---

## W5 — Performance

**Branch:** `wave/audit-performance` · No owner gate. Measure before/after with Dart unit benchmarks (`Stopwatch`) where possible; never claim a frame-time win without a measurement.

### Task 5.1 (F32) Month screens off the hot loop
**Files:** `prayer_month_cubit.dart:43-51`, `ramadan_cubit.dart:52-70`, `prayer_calculator.dart`.
- [ ] Micro-benchmark test (pure Dart, 31 days × N iterations) to record the baseline.
- [ ] Prefer `Isolate.run` if every input is sendable (coordinates + primitives); otherwise memoize `getParameters()` once per month and yield every N days (`await Future<void>.delayed(Duration.zero)`).
- [ ] Re-run the benchmark; keep the change only if it wins; existing month/ramadan tests green.
- [ ] Gate.

### Task 5.2 (F33) Reminder horizon memo
- [ ] Read `reminder_planner.dart:28,42,56,113` + `reminder_scheduling.dart:109-117`; compute the 7-day times once and pass them down.
- [ ] Existing reminder tests green (they pin the schedule); add a test that the calculator is called once per plan.
- [ ] Gate.

### Task 5.3 (F34) Small LRU for search totals
- [ ] Replace the single `_entry` with an 8-entry LRU (`LinkedHashMap`); unit test: backspace then retype reuses the cached total (count the DB calls with a fake).
- [ ] Gate.

### Task 5.4 (F35) Ayah-sheet pack reads
- [ ] Read `ayah_sheet_cubit.dart:42-96` and `pack_reader.dart`: determine whether all installed packs are really needed for one ayah.
- [ ] If only the packs pinned to that surah matter, filter before decoding; otherwise raise the cache to 4 entries / keep bytes bounded. Benchmark with a fake pack reader counting decodes.
- [ ] Gate.

### Task 5.5 (F36) Hadith search index
- [ ] Decide after reading `hadith_store.dart`: build an FTS5 table over normalized bodies at install time, use `MATCH` for tokens ≥ 3 (same trigram fallback rule as Quran search), keep `LIKE` for short tokens and OFFSET paging as the fallback.
- [ ] Tests: same results for a fixture pack before/after; paging stable; migration for installed packs (rebuild index on open when missing).
- [ ] Gate. If the migration is not safe offline, downgrade to prefix-index (`norm LIKE 'term%'` when the query has no leading wildcard need) and document.

### Task 5.6 (F37) beforeOpen probe cost
- [ ] Move index/table creation to the migration that owns the schema version, keeping `IF NOT EXISTS` guards only for the bundled-seed path; verify the db-drift CI job (`tools/build_quran_db.dart` output) stays byte-identical.
- [ ] Existing DB tests green; gate.

### Task 5.7 (F38/F39) Small rebuild fixes
- [ ] Qibla: emit only when the rounded heading changes (or when calibration/availability changes); extend `qibla_inactive_pause_test` with an emission-count assertion.
- [ ] Mushaf: cache the page's `TextSpan` list in the page state keyed by page + settings; widget test that scrolling away and back does not rebuild the spans (count via a spy or a `buildCount`).
- [ ] Gate.

**W5 gate:** all benchmarks recorded before/after · analyze 0 · full suite · format.

---

## W6 — Test hygiene *(GO: edits frozen tests)*

**Branch:** `wave/audit-test-hygiene` · Owner ruling required before any edit.

### Task 6.1 (F40) Move frozen-test shims out of production
- [ ] Ruling first (owner decides whether 6 Class A tests may be migrated).
- [ ] If approved: create `test/support/frozen_state_compat.dart` with the typedefs/extensions; update only imports in the 6 tests; delete the shims from `lib/`; no assertion changed.
- [ ] Record the ruling in `docs/campaign-ledger.md` (PM-owned) and in the wave report.
- [ ] Gate.

### Task 6.2 (F41) Bounded pumps in DB-backed widget tests
- [ ] Ruling first (79 files).
- [ ] Pilot 3 files; prove identical outcomes; then batch in groups of ~10 with the full suite after each group.
- [ ] Pin the remaining `pumpAndSettle` count in `test_harness_guard_test.dart` as a shrinking allow-list.
- [ ] Gate.

---

## W7 — Docs truth

Covered by Task 1.7 (README test count, ARB comment). Optional follow-ups, no gate: `downloads_cubit.dart:15-19` doc re-point (F-doc), `@Default(null)` consistency note. Keep this wave inside W1 to reduce overhead.

---

## W8 — Deferred / owner decisions

| ID | Item | Why deferred | Owner question |
|---|---|---|---|
| F30 | SQLCipher / user-table encryption | New dependency; rooted-device threat only; backup already excluded | Grant the package or accept-and-document? |
| F31 | Beta/0.x plugins (`just_audio_background`, `workmanager`, `home_widget`) | Migration is its own project | Migrate to stable `audio_service` now or after v1? |
| F42 | Flat test root → `test/features/<f>/` | Pure churn over 521 files | Do it in a quiet window or drop it? |
| F23/F24 | Reader split / DIP wave | Large, frozen-test-adjacent | Approve scope and timing? |
| F43 | `assetlinks.json` fingerprint | Play App Signing fingerprint only exists after the Play Console setup | Ops step (owner), not a code fix |
| F44 | Widget receiver export | Verified forced-redraw only; no data crosses the boundary | Document in the release notes; no code fix |

---

## Owner Decisions Needed Before Execution

1. **D1 (F27):** swap the backup tiles (encrypted first) or keep the order with stronger copy?
2. **D2 (F40):** may the 6 tautological `message` pins be migrated so the shims leave `lib/`?
3. **D3 (F41):** approve the bounded-pump migration of the 79 DB-backed test files?
4. **D4 (F29):** which audio-integrity scope: featured reciters manifest, structure checks, or both?
5. **D5 (F28):** merge-only catalog refresh, signed catalog, or pin a digest?
6. **D6 (F26):** add `includeSubDomains` to HSTS?
7. **D7 (F23/F24):** execute the Reader split and DIP waves now or defer?
8. **D8 (F30/F31):** grant SQLCipher / plugin migration, or accept and document?

## Execution Protocol

1. Owner reviews this plan and answers D1–D8 (or says "do the safe waves first").
2. For each approved wave: `git switch -c wave/audit-<name> main` (no push), execute tasks in order, run the wave gate, report exact counts.
3. Commit only on explicit GO, with explicit pathspecs, one commit per task or logical group.
4. STOP and report on: a frozen Class A test needing an edit, a gate failure that is not obviously caused by the wave, or a finding that does not reproduce.

## Dispositions (2026-12-07, end of the pairing session)

- **F41 — CLOSED, measured:** 322 `pumpAndSettle` calls across 113 files; 317 already pass a timeout, only 5 were unbounded (two feelings test files). Those are bounded now and `test/pump_settle_bounded_test.dart` forbids a new bare call. The 79-file migration is not needed for the hang risk it was meant to remove.
- **F24 — ACCEPTED RISK:** DIP for 13 cubits is churn with no user value; the ports that matter (prayer, reminders, playback, version, library, search) already exist.
- **F30 — ACCEPTED RISK:** SQLCipher adds a dependency, native size, key management and a migration for a threat (rooted/ADB device) already bounded by the sandbox and the full backup exclusion.
- **F23 — DONE (`021b7a78`):** `ReaderSettingsCubit` now owns font scale and line height (clamp, preview, commit, persist); `ReaderCubit` keeps load, bookmarks and position. The four affected test files were migrated with every assertion preserved.
- **F29 — PARTIAL (`5f6522c7`):** a text/HTML/JSON payload labelled `audio/mpeg` is now rejected and discarded before promotion. A positive MP3 digest manifest (the only way to catch a binary impostor) remains an owner decision: it needs a hashing pipeline or a signed manifest.
- **Landed:** W1, W2, W3 core, the three owner-ruled pin migrations, P1 (F27/F28/F31), P2 (F41), F23, F29.
