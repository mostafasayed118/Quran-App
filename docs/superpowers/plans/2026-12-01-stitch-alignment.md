# Stitch Design Alignment — Plan (2026-12-01)

Repo: `E:\old_flutter\Quran-App-master` (Flutter, `quran_yahdi`).
Stitch project: `5864467827885013565` — «Quran Yahdi — قرآن يهدي».

## 1. Canvas state (done 2026-12-01)

- Inventory: **92 screens** = 46 designs × (Light + Dark). Q01–Q46, no gaps in the numbering.
- Extras removed from the canvas:
  - 2 stale hidden instances of Q22 (ids `08285f4a…`, `f4d129d8…`) that were not in the current screen list.
- Canvas instances now: **94** = 92 screens + 1 design-system instance + 1 hidden→visible warning text.
- Layout: RTL grid, 8 columns; **46 Light screens** on the first band (authoritative), **46 Dark screens** on a separate historical band below; 0 overlaps; old Q22 gone.
- Authority rule carried from the project warning and preserved:
  - **Light frames are the structural reference.**
  - **Dark frames are historical/invalid references** — never use their colors/layout as a dark-theme spec.
  - **Flutter theme definitions are authoritative for colors and dark-mode behavior.**

## 2. Comparison method

Compared each design's visible content (HTML text extracted from the Stitch API) against the implemented Flutter surface (routes, screens, widgets, ARB copy). This plan records what is proven today; per-screen visual parity is audited wave by wave, never assumed.

Global facts verified at source:

- Palette: app `AppColors.emerald = #3E6B58` and `gold = #E3A53E` match the design tokens.
- Type: design uses **Amiri** for display/mushaf and **Cairo** for UI. App uses **Cairo** for UI and **HafsSmart / me_quran** for Quran text; Amiri is not shipped.
- All 46 design screens have a corresponding feature/screen in the app (no missing feature screen). The gaps are composition, content and type — not missing routes.
- Existing frozen pins that any layout wave must respect:
  - `test/onboarding_screen_test.dart` pins the two-step flow and its copy.
  - `test/home_dashboard_visual_test.dart` + `test/home_quality_probe_test.dart` pin the three home sections and 16 `ServiceTile`s.
  - Reader, qada, azkar, duas, tasbih, zakat and settings suites pin their current behavior.

## 3. Gap register (evidence-based)

### G1 — Typography (global)
Design: Amiri display/mushaf + Cairo UI. App: Cairo + HafsSmart/me_quran. Adding a new Quran face is a product decision (authenticity vs mockup); display-only Amiri is the safer scope. Blocks: visual parity on every headline and the mushaf mockups.

### G2 — Onboarding (Q02) — partial
Design has a welcome/features screen (4 value rows: mushaf, audio, prayer times, city) followed by a city + calculation-method step with preset city chips, GPS and coordinates.
App has a single two-step setup (city + reminders), title «البداية», no welcome/features block and no calculation-method choice. The required change would edit a frozen behavior test → **owner ruling required**.

### G3 — Home (Q03) — major structural gap
Design: hijri date chip, greeting, next-prayer hero + full times strip, last-recitation progress card, a curated 4-item «الوصول السريع» (surah index, azkar, qibla, khatma), an ayah-of-the-day editorial card with tafsir CTA, and a 4-tab bottom bar.
App: next-prayer hero, continue-reading card, and a **16-tile uniform service grid** under three section headers. The design deliberately replaces the uniform grid with a curated hierarchy. Changing this edits two frozen home pins → **owner ruling required**.

### G4 — Reader (Q06/Q07) — partial
Design: surah intro card (makki/madani, ayah count, order), virtues section, single action row (tafsir/listen/copy/bookmark/share).
App: reader exists in both modes with the U-1 collapsed action row and the bookmark flow; it lacks the surah intro/virtues block. Virtues content is not in the assets; adding it needs an owner-approved content source.

### G5 — Secondary screens (Q08–Q46) — content parity not yet audited
All screens exist. The design HTML shows richer sectioning/copy than some app screens (e.g., Q30 duas is a 6286 px editorial page; Q18 library and Q19 hadith are long-form). These need a per-screen audit before code changes.

## 4. Waves

| Wave | Scope | Gates | Blocker |
|---|---|---|---|
| W0 | Canvas cleanup + this plan | none (done) | — |
| W1 | Typography decision + display-only Amiri (if approved) | format, analyze, full suite, typography guard | owner decision on Amiri vs HafsSmart |
| W2 | Onboarding welcome/features + city/calculation step (Q02) | **done 2026-12-01** — analyze 0 · 24/24 targeted · 2018/2018 full | owner ruling received (ledger 2026-12-01) |
| W3 | Home editorial hierarchy (Q03) | **done 2026-12-01 (additive)** — analyze 0 · 37/37 home · 2022/2022 full | — |
| W4 | Reader intro card + action model (Q06/Q07) | **intro done 2026-12-01** — analyze 0 · 28/28 reader · 2022/2022 full | virtues content source still pending |
| W5 | Secondary screens audit then targeted waves (Q08–Q46) | **audit done 2026-12-03** — 5 aligned · 28 partial · 4 material · 2 deferred; see `docs/superpowers/audits/2026-12-03-stitch-w5-secondary-screens.md` | W5-A/B/C targeted waves pending owner GO; Q33/Q37 need a product ruling |

## 5. Recommended first code wave

Start with **W2 (onboarding)** because it is the first surface every user sees and the gap is proven from the design text; it requires one explicit owner ruling on the frozen onboarding test. W3 (home) is the largest visual win but needs two frozen pins changed and a content decision for the ayah-of-the-day card.

## 6. W2 execution record (2026-12-01)

**Owner ruling:** explicit approval of the two-step wizard and of the Class A edit to `test/onboarding_screen_test.dart`; recorded in `docs/campaign-ledger.md` (2026-12-01 entry).

**Implemented**

- `lib/features/onboarding/presentation/onboarding_screen.dart` — two steps:
  - welcome: step indicator, Q02 eyebrow/title/body, four feature rows, «متابعة»;
  - setup: city card (section title, «دقة فلكية» badge, body, selected city + coordinates, picker route), calculation-method card (bottom sheet with the nine shipped methods), existing reminder card, «ابدأ الاستخدام», settings footnote;
  - back action on step 2 (`loc.backTooltip`), skip on both steps, all copy from ARB.
- `onboarding_cubit.dart` — `PrayerConfigSource` dependency, `next()`, `back()`, `setMethod()` (persist; failed write keeps the stored method), method read on `start()`.
- `onboarding_state.dart` (+ regenerated freezed) — `step`, `city`, `method`.
- `lib/core/l10n/prayer_methods.dart` — shared method label; `prayer_config_screen.dart` now uses it.
- ARB AR/EN additions (welcome, features, step labels, city badge, change, coordinates with placeholders, footnote) + regenerated localizations.

**Frozen-test delta**

| Old | New |
|---|---|
| `the flow shows both steps and the start button` | `the welcome step leads to the setup step` |
| picker / start / selected-city / reminder / 320 dp tests | same assertions, now reach step 2 through «متابعة» |
| — | `the method card opens the sheet and persists the selection` (new) |

The old `البداية` AppBar-title finder was replaced in the first test by the step-1 welcome-title assertion; the AppBar title itself is unchanged. No assertion was weakened or deleted to hide a defect.

**Verification**

- `flutter analyze` → No issues found.
- `dart format` on all changed Dart files → 0 changed.
- `flutter gen-l10n` + `dart run build_runner build` → regenerated.
- Targeted onboarding suites → 24/24.
- Full `flutter test` → **2018 passed / 0 failed**, exit 0 (log: `qy_w2_full_test_final2.log`).
- Disk note: the first final-suite attempt died at 0 bytes free on `E:`; 5.72 GB of regenerable `.dart_tool/flutter_build` was removed from the master worktree and the suite was rerun on the untouched final tree.

**Deferred to W5:** Q02's preset city chips and inline city search (needs a `CitySource` search/quick-pick widening).

## 7. W3 execution record (2026-12-01)

**Scope decision:** the Q03 mockup replaces the uniform grid with a curated hierarchy. The implementation keeps both: a curated top block (greeting, prayer strip, four shortcuts) above the existing three-section 16-tile grid. This delivers the design's reading order without editing a frozen home pin.

**Implemented**

- `home_cards.dart` — `_GreetingHeader` (Hijri + city, blessed-day eyebrow, greeting, blessing line), `_PrayerTimesStrip` (six times, next highlighted; each cell is one `RichText` so the hero's plain-text prayer name stays a single finder match), `_QuickAccess` (surah index, daily adhkar, qibla, khatmas).
- `home_cubit.dart` / `home_state.dart` — `todayPrayers` + `hijri`; `PrayerTimesPort.today`; a `RamadanCalendar` built per load from the saved offset; a failed build or conversion hides the date instead of failing the dashboard.
- `lib/core/l10n/hijri_months.dart` — AR/EN month names.
- `router.dart` — injects a per-Home `HijriService` built from `HijriOffsetSource.loadOffsetDays`.
- ARB AR/EN additions + regenerated files.
- `test/home_header_test.dart` (4 tests) + the shared fake's default `today` schedule.

**Frozen pins:** none edited. `home_dashboard_visual_test` and `home_quality_probe_test` pass unchanged.

**Gates:** analyze 0 · home suites 37/37 · full `flutter test` 2022/2022.

**Deferred:** ayah-of-the-day (needs a content source and an installed tafsir pack), last-recitation progress (no persisted playback progress; the continue-reading card is retained), and the design's bottom-tab label mapping (Mushaf/Juz vs the shipped Home/Quran/Prayer/Azkar tabs).

## 8. W4 execution record (2026-12-01)

**Owner choice:** variant A from the HTML preview — the surah intro scrolls with the verses, and the basmala sits below it.

**Implemented**

- `ReaderReady.ayahCount` / `revelationType`, read from the already-loading `Surahs` row.
- `_VersesList`: item 0 = `_SurahIntroHeader` (cartouche + basmala), `itemCount + 1`; a fresh open starts on the intro, a deep link starts on its ayah; `_reportFirstVisible` remaps list indices to ayah indices.
- `ReaderView`: the fixed basmala remains for the mushaf pager only.
- AR/EN copy for the title and the two metadata counters; generated localizations refreshed.
- Tokens: `AppType.badgeTracking` added; `AppAlphas` / `AppIconSize` reused (the residual-literal guard stays green).

**Test adaptation:** `test/ayah_number_size_test.dart` `ensureVisible`s the first verse before tapping its action row, because the approved intro header now sits above it. The assertions are unchanged.

**Gates:** analyze 0 · all 28 reader files · full `flutter test` 2022/2022.

**Deferred:** the virtues section (content source still pending) and any rework of the reader action model beyond the shipped collapsed row.

## 9. Review-fix pass (2026-12-01)

Owner approved the four end-of-work review findings.

- **F1** (Home double-applied the Hijri offset) → Home gets a per-load `HijriService` built from the saved offset; the shared singleton is no longer involved.
- **F2** (reader lost its anchor on a mode switch) → the verse list starts from `currentAyahId` and shows the intro only on a fresh open.
- **F3** (coordinates hard-coded N/E) → the hemispheres are derived from the sign.
- **F5** (docs claim a failed offset read hides the date) → the docs now match the per-load/failed-build behaviour.

Gates: analyze 0 · reader 57/57 · full suite 2026/2026.
