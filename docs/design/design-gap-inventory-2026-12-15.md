# Design versus app gap inventory (2026-12-15)

Audit session, docs only. No app code, theme, test, Stitch, signoff, or licensing
change was made for this inventory. Base: `origin/main`
`77dbdf8c7aff29788867d75584e7e58dd263c8c2` (PR #97 merge commit, main CI green on
first attempt). Branch: `docs/quran-design-gap-inventory-2026-12-15`. This document
is the measured replacement for any earlier design-coverage percentage; earlier
figures are stale and are not quoted as current anywhere below.

## 1. Design facts carried (owner-supplied, not re-derived)

- Stitch project `5864467827885013565` ("Quran Yahdi"), 96 screenInstances,
  95 frames, Q01-Q46 in Light and Dark equals 92 frames, one design board, and
  two hidden Q22 frames of unknown provenance.
- The two hidden Q22 frames are EXCLUDED-HIDDEN. They were never opened, used,
  or classified in this inventory. Q22 is addressed by its visible screen IDs
  (Light and Dark Next-prayer Countdown) only.
- Q37 (Worship Hub) is proposal-only. The KEEP decision stands; it is never
  counted as a missing screen.
- F1 dark theme is closed under Option C. These 12 Dark frames are never to be
  modified: Q05, Q12, Q21, Q28, Q31, Q36, Q37, Q38, Q43, Q44, Q45, Q46. This
  session modified no Stitch frame at all.
- Authority split: Light frames are authoritative for structure. Flutter theme
  code is authoritative for colors.
- Open divergence items placed in this map, not assumed closed: P-001 to P-005
  and tablet layout P-007 (see section 6). None has physical-device verification
  yet.
- Signing residual risks R1-R5 are a separate owner step and are not part of
  this inventory. The signoff file was not touched.

## 2. Sources used, with dates

Design side, live this session:

- Stitch `list_screens` read-only call on 2026-12-15 for project
  `5864467827885013565`: returned 92 DESIGN screens, Q01-Q46 each in Light and
  Dark, all MOBILE. Frame names below are the English short names from those
  live titles. Stitch was live and readable; nothing was edited.

In-repo records (read at source, then re-verified against current code):

- `docs/superpowers/plans/2026-12-01-stitch-alignment.md` (file date 2026-12-03):
  canvas state, authority rule, W2/W3/W4 execution records.
- `docs/superpowers/audits/2026-12-03-stitch-w5-secondary-screens.md`
  (2026-12-03): per-screen Q08-Q46 content audit (5 aligned, 28 partial,
  4 material, 2 deferred at that date). Treated as a dated record, not as
  current truth: waves W1, W5-A (PR #92), and the surah-virtues/share wave
  landed after it, so every row below was re-probed in current code.
- `docs/internal/quran-app-full-check-report-2026-12-08.md` and
  `docs/internal/quran-app-full-check-fix-report-2026-12-08.md` (2026-12-08):
  definitions and owner-decision status of P-001 to P-026.
- `docs/design/design-tokens.md` (2026-11-15): token record.
- `docs/superpowers/plans/2026-11-05-v1.1-feature-gaps.md` (2026-11-06):
  background feature-gap history.
- App code at `77dbdf8c` as the implementation source (section 3).

Mock-data rule carried from the W5 audit: design frames contain illustrative
numbers and dates. Those are composition, not content truth, and are never
copied into gap claims as required app values.

## 3. Enumeration methods (re-runnable)

App side (from code, at `77dbdf8c`):

1. Route table: every `GoRoute` in `lib/app/router.dart` and its part files
   `lib/app/routes/*.dart`, with literal paths resolved from
   `lib/core/utils/app_routes.dart`. Result: 39 GoRoutes.
2. Screen units: every public widget class whose name ends in Screen, Sheet,
   or Page under `lib/features`, `lib/app`, and `lib/core`, excluding generated
   files. Result: 43 Screen classes and 2 public Sheet classes.
3. Player surface: the private `_PlayerSheet` class at
   `lib/features/recitation/presentation/playback/player_sheet.dart:78` plus
   `MiniPlayerBar` at `mini_player_bar.dart:36`, counted as one unit (Q17).
   Total app units: 43 + 2 + 1 = 46.
4. Dialogs have no dedicated Dialog widget classes in this codebase. Inline
   `showDialog` presentation call sites were located (12 sites, for example
   `lib/app/app.dart:197`, `lib/core/widgets/confirm_delete_dialog.dart:14`,
   several in `lib/features/quran/presentation/bookmarks/*` and
   `lib/features/backup/presentation/backup_section.dart`). They are entry
   points inside mapped screens, not separate units, and are not counted.

Design side: the live `list_screens` result above. 92 frames = 46 pairs
(Q01-Q46, Light+Dark). The design board instance and the two hidden Q22
instances are excluded from frame-pair counting (2 EXCLUDED-HIDDEN instances,
listed in section 7, never classified further).

Classification scheme (exactly one per row): MATCH (structure implemented as
designed), DIFFERENT (screen exists, structure or components diverge),
MISSING (designed, not implemented), APP-ONLY (implemented, no design frame),
UNVERIFIED-NEEDS-DEVICE (cannot settle without physical-device screenshots),
PROPOSAL-ONLY (Q37). Structural presence or absence was settled from code.
Visual parity (spacing, type rendering, dark-mode appearance) was never
claimed from code reading; the Device column flags where a physical-device
screenshot pass is still required. No emulator was used in this session.

## 4. The map

One row per design frame pair (Light and Dark together; Light is the structural
reference, Dark frames are historical per the F1 Option C closure). Columns:
design frame, app screen with file and line evidence, classification,
one-sentence gap, severity, effort, and device flag. Severity values are
`blocks daily use`, `visible polish`, or `minor`. Effort values are S, M, or L
with a short reason. Device = Yes means a physical-device screenshot pass is
still owed before any visual-parity claim; Device = No means the gap is proven
from code alone and no screenshot can change the classification. MATCH means
the designed structure and content intent are present at code level; it never
means pixel parity, which this session did not measure.

| Q | Design frame | App screen evidence | Class | Gap | Severity | Effort | Device |
|---|---|---|---|---|---|---|---|
| Q01 | Splash | `SplashScreen` at `lib/app/splash_screen.dart:23` | MATCH | Structure present; localized splash brand shipped, visual check still owed. | minor | S, exists | Yes |
| Q02 | Onboarding | `OnboardingScreen` at `lib/features/onboarding/presentation/onboarding_screen.dart:28`; welcome at `:22`, steps at `:20` | MATCH | Welcome step and calculation-method choice landed in W2; preset city chips and inline city search landed in G1 on the widened `CitySource` port (`search`/`presets` in `lib/core/domain/city.dart`, sharing the `CityRepository` selection path) and are widget-verified in `test/onboarding_city_quickpick_test.dart`. | visible polish | S, exists | Yes |
| Q03 | Home | `HomeScreen` at `lib/features/home/presentation/home_screen.dart:53`; greeting `:190`, prayer strip `:220`, quick access `:227`, daily ayah card at `home_aux_cards.dart:9` | DIFFERENT | The curated top block and daily ayah card stay first; the retained 16-tile grid was restyled in G1 to the design tile hierarchy and spacing (12 dp grid gap, taller tiles) and the last-recitation entry renders only with a saved position, both widget-verified in `test/home_q03_hierarchy_test.dart`; the design bottom-tab mapping (Mushaf/Juz vs the shipped Home/Quran/Prayer/Azkar tabs at `lib/app/app_shell.dart:61`) remains deferred and no destination was invented. | visible polish | M, tab mapping needs an owner ruling | Yes |
| Q04 | Surah Index | `SurahIndexScreen` at `lib/features/quran/presentation/index/surah_index_screen.dart:13` | MATCH | Structure present; no content gap recorded in the 2026-12-01 alignment plan. | minor | S, exists | Yes |
| Q05 | Juz Index | `JuzIndexScreen` at `lib/features/quran/presentation/index/juz_index_screen.dart:10` | MATCH | Structure present; no content gap recorded. | minor | S, exists | Yes |
| Q06 | Reader Verse Mode | `ReaderScreen` at `lib/features/quran/presentation/reader/reader_screen.dart:44`; virtues item at `reader_verses.dart:134` | MATCH | Verse-mode structure present, including the surah intro header from W4 and the verified virtues card from the surah-virtues wave. | visible polish | S, exists | Yes |
| Q07 | Reader Mushaf Mode | `ReaderScreen` mushaf pager at `lib/features/quran/presentation/reader/reader_screen.dart:44` | MATCH | Mushaf-mode structure present in the same reader unit; no content gap recorded. | visible polish | S, exists | Yes |
| Q08 | Ayah Bottom Sheet | `AyahSheet` at `lib/features/library/presentation/ayah_sheet/library_sheet.dart:28`; tafsir and translation tabs only via `DefaultTabController` at `:154` | DIFFERENT | The sheet is a tafsir and translation reader, not the designed ayah-options sheet: no reciter row, quality label, repeat control, listen, copy, bookmark, share, or virtue chip on this surface (P-001, owner decision). | blocks daily use | M, new listen row reusing the playback route, plus tests | No |
| Q09 | Ayah Share Card | `VerseShareSheet` at `lib/features/quran/presentation/reader/verse_share_sheet.dart:43`; fixed `VerseCard` at `:164` | DIFFERENT | The share sheet renders one fixed card with share actions but no theme palette choice, font-size control, or diacritics toggle (no palette or diacritic state in the file) (P-002, owner decision). | visible polish | M, contained to the share sheet and card tests | No |
| Q10 | Quran Search | `QuranSearchScreen` at `lib/features/quran/presentation/search/quran_search_screen.dart:20`; single `SearchField` at `:66` | DIFFERENT | Search is one ayah-only list with no ayahs, surahs, and tafsir tabs, no scope filters, no exact-match toggle, and no mic; translation search remains a separate screen (P-003, owner decision). | blocks daily use | L, search index work, mic needs a package grant | No |
| Q11 | Bookmarks | `BookmarksScreen` at `lib/features/quran/presentation/bookmarks/bookmarks_screen.dart:10`; header count at `bookmarks_body.dart:93` | DIFFERENT | Header counts landed in W5-A, but page bookmarks and folder colours are absent (no colour or page-bookmark code in the bookmarks body). | minor | M, page-bookmark persistence plus backup inventory | No |
| Q12 | Bookmark Folder | `FolderBookmarksScreen` at `lib/features/quran/presentation/bookmarks/folder_bookmarks_screen.dart:17` | DIFFERENT | The folder surface is a plain list with notes; folder colour, export, created date, and sequential play are absent (no colour, export, date, or play code in the file). | minor | M, folder metadata plus tests | No |
| Q13 | Reciters | `RecitersScreen` at `lib/features/recitation/presentation/reciters/reciters_screen.dart:25` | DIFFERENT | The list has search only; style filters, a downloaded section, and sorting are absent (no downloaded or sort code in the file), and style metadata is not in the shipped catalog. | visible polish | M, catalog metadata decision first | No |
| Q14 | Reciter Surahs | `ReciterSurahsScreen` at `lib/features/recitation/presentation/reciter_surahs/reciter_surahs_screen.dart:30`; downloaded-only filter at `:38` | DIFFERENT | The downloaded-only filter landed in W5-A, but duration and quality labels are absent (no duration or quality code in the file). | minor | S, labels once catalog data exists | No |
| Q15 | Reciter Packs | `ReciterPacksScreen` at `lib/features/recitation/presentation/packs/reciter_packs_screen.dart:21` | DIFFERENT | Packs are listed without the designed storage summary (no storage or free-space code in the file). | minor | S, summary from existing download state | No |
| Q16 | Downloads | `DownloadsScreen` at `lib/features/recitation/presentation/downloads/downloads_screen.dart:24`; `_SummaryHeader` at `:166` | DIFFERENT | A total-bytes summary exists, but there is no per-reciter breakdown (no per-reciter code in the file). | minor | S, grouping over existing rows | No |
| Q17 | Player Sheet | `_PlayerSheet` at `lib/features/recitation/presentation/playback/player_sheet.dart:78` with `MiniPlayerBar` at `mini_player_bar.dart:36`; speed present at `player_sheet_rows.dart:54` | DIFFERENT | Speed, repeat, and sleep timer exist, but there is no tafsir entry point, no share entry point, and no remaining-time row (no tafsir, share, or remaining code in the player rows). | visible polish | S, routes already exist | No |
| Q18 | Library | `LibraryScreen` at `lib/features/library/presentation/library_screen.dart:24` | DIFFERENT | Kind tabs and pack cards exist, but there is no continue-reading card and no per-kind section headers (no continue-reading code in the file). | visible polish | M, continue-reading state plus layout | Yes |
| Q19 | Hadith | `HadithScreen` at `lib/features/library/presentation/hadith/hadith_screen.dart:17`; static text styles at `:250` and `:261` | DIFFERENT | Pager and bookmarks exist, but there is no reader font-size control (only fixed styles) and no sanad block (no sanad code in the file). | visible polish | M, size control must survive textScale 2.0 | Yes |
| Q20 | Library Search | `TranslationSearchScreen` at `lib/features/library/presentation/search/translation_search_screen.dart:20` | DIFFERENT | Translation search exists without category filters or result counts (no category or count code in the file). | minor | S, filter chips over existing results | No |
| Q21 | Prayer Times | `PrayerTimesScreen` at `lib/features/prayer/presentation/prayer_times/prayer_times_screen.dart:33`; qibla shortcut at `prayer_times_list.dart:42`, azkar shortcut at `:47` | MATCH | Structure present including the qibla and azkar shortcuts landed in W5-A. | visible polish | S, exists | Yes |
| Q22 | Next-prayer Countdown | `NextPrayerCountdownScreen` at `lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart:26` | DIFFERENT | The countdown clock exists, but the designed listen-to-adhan action is absent (no adhan playback code in the file); the two hidden Q22 instances are excluded and never used. | visible polish | S, adhan player exists elsewhere | No |
| Q23 | Prayer Settings | `PrayerConfigScreen` at `lib/features/prayer/presentation/prayer_config/prayer_config_screen.dart:24` | MATCH | Method, madhab, and per-prayer adjustments present; rated aligned in the 2026-12-03 W5 audit. | minor | S, exists | Yes |
| Q24 | Prayer Month | `PrayerMonthScreen` at `lib/features/prayer/presentation/prayer_month/prayer_month_screen.dart:22`; text share at `:41` and `SharePlus` share at `:95` | DIFFERENT | Text share of the month landed in W5-A, but PDF export, print, and add-to-calendar are absent (no pdf code in the file); these need package grants (P-004, owner decision). | visible polish | L, new packages gated by owner grant | No |
| Q25 | City Picker | `CityPickerScreen` at `lib/features/prayer/presentation/city_picker/city_picker_screen.dart:17`; search field at `:11` | DIFFERENT | GPS and search exist, but preset city chips and the coordinate and reference block are absent (no preset or coordinate code in the file); the G1 `CitySource` widening now exposes `presets()` for the picker, and adding its chips is recorded as a G3 remainder. | visible polish | S, port exists; picker chips UI only | Yes |
| Q26 | Qibla Compass | `QiblaScreen` at `lib/features/qibla/presentation/qibla_screen.dart:85`; bearing at `:40`, great-circle distance at `:53` | DIFFERENT | Distance landed in W5-A, but an accuracy label is absent (no accuracy code in the file). | minor | S, one label from sensor state | Yes |
| Q27 | Azkar Browse | `AzkarScreen` at `lib/features/azkar/presentation/azkar_screen.dart:40` with browse and recite parts in the same feature | DIFFERENT | The browse surface has no daily wird progress display and no tasbih or ruqyah shortcut row (no progress, tasbih, or ruqyah code in the screen file). | visible polish | S, progress state exists in the cubit layer | Yes |
| Q28 | Azkar Recite | Recite part in `lib/features/azkar/presentation/azkar_recite.dart`; virtue present there | DIFFERENT | Counter and virtue exist, but there is no font-size control and no audio (no font-size control or audio code in the recite part). | visible polish | M, audio needs licensed content | Yes |
| Q29 | Tasbih | `TasbihScreen` at `lib/features/tasbih/presentation/tasbih_screen.dart:17` | DIFFERENT | Numeric targets and haptics exist, but dhikr phrase selection and a daily total across sessions are absent (no phrase or daily-total code in the file). | visible polish | M, persistence plus backup inventory | Yes |
| Q30 | Duas and Ruqyah | `DuasScreen` at `lib/features/duas/presentation/duas_screen.dart:17` | DIFFERENT | Text categories and ruqyah text exist, but there is no ruqyah audio (no audio playback code in the duas files); the designed long audio file is licensed content, not UI. | visible polish | L, licensed audio plus attribution decision | No |
| Q31 | Worship Tracker | `TrackerScreen` at `lib/features/tracker/presentation/tracker_screen.dart:29`; streak at `:27` | DIFFERENT | Streak, today, last-seven-days, and khatma exist, but there is no hadith quote and no overall completion percentage (no quote or percent code in the file). | minor | S, percentage is local; quote needs verified content | Yes |
| Q32 | Ramadan | `RamadanScreen` at `lib/features/ramadan/presentation/ramadan_screen.dart:19`; imsak and iftar at `:151` | DIFFERENT | Imsak, iftar, and the timetable exist, but there is no khatma card on this surface and the iftar dua is content (no khatma code in the file). | minor | S, surface the existing tracker khatma | Yes |
| Q33 | Qada Log | `QadaScreen` at `lib/features/ramadan/presentation/qada_screen.dart:18`; missed-fast source at `lib/features/ramadan/data/qada_source.dart:1` | DIFFERENT | The app tracks missed fasts while the design specifies a missed-prayer debt log with a remaining count; this is a different feature and data model, not a reskin, and needs a product decision. | blocks daily use | L, new feature and data model, owner-gated | No |
| Q34 | Zakat Calculator | `ZakatScreen` at `lib/features/zakat/presentation/zakat_screen.dart:32`; gold at `:47` | DIFFERENT | Cash, gold, silver, and nisab exist, but trade-goods and crops inputs are absent and there is no live price source (no trade, crop, or live-price code in the file). | visible polish | L, inputs are local but a live price needs a network source decision | No |
| Q35 | Hijri Calendar | `HijriScreen` at `lib/features/hijri/presentation/hijri_screen.dart:20`; month grid at `:37` | DIFFERENT | Today and the month grid exist, but there is no white-days section and no event list (no white-days or event code in the file); white days are computable, events need verified content. | minor | S for white days, content decision for events | Yes |
| Q36 | Asma Al-Husna | `AsmaScreen` at `lib/features/asma/presentation/asma_screen.dart:42` | DIFFERENT | The 99-name grid and detail sheet exist, but categories, favourites, progress, and a hadith block are absent (no category, favourite, progress, or hadith code in the file). | visible polish | M, favourites need persistence plus backup inventory | Yes |
| Q37 | Worship Hub | No app screen; route `/worship` opens the tracker at `lib/app/routes/worship_routes.dart:86` | PROPOSAL-ONLY | The frame itself declares a proposed design, not a current screen; the KEEP decision stands and it is never counted as missing. | minor | S, decision only, no build without a product ruling | No |
| Q38 | Settings | `SettingsScreen` at `lib/features/settings/presentation/settings_screen.dart:39`; theme at `:11`, skin at `:12`, language at `:54` | MATCH | Theme, prayer skin, language, and backup sections present; rated aligned in the 2026-12-03 W5 audit. | minor | S, exists | Yes |
| Q39 | Adhan Picker | `AdhanPickerScreen` at `lib/features/settings/presentation/adhan_picker_screen.dart:18` | DIFFERENT | Adhan previews exist, but there is no volume slider and no duration labels (no volume or duration code in the file). | visible polish | S, player controls over existing tracks | No |
| Q40 | Principles Privacy | `PrinciplesScreen` at `lib/features/settings/presentation/principles_screen.dart:14` | DIFFERENT | The screen exists with free, no-account, and attribution copy, but its framing differs from the designed five-pillar layout (copy-level divergence recorded in the W5 audit). | minor | S, copy and layout only | Yes |
| Q41 | Licenses | `LicensesScreen` at `lib/features/settings/presentation/licenses_screen.dart:17` | MATCH | Renders the real license registry; rated aligned in the W5 audit, and mock counts in the design are not copied. | minor | S, exists | Yes |
| Q42 | Update Gate | `UpdateGateScreen` at `lib/features/update/presentation/update_gate_screen.dart:33`; version at `:13` | DIFFERENT | Title, body, and call to action exist, but there is no changelog and no download size (no changelog code in the file); the signed policy would need those fields and the gate stays dormant until a policy is published. | minor | M, policy schema decision first | No |
| Q43 | Feel Picker | `FeelingsScreen` at `lib/features/feelings/presentation/feelings_screen.dart:20`; hero at `:41` | MATCH | Eight feelings and the hero verse present; rated aligned in the W5 audit. | minor | S, exists | Yes |
| Q44 | Feeling Verses | `FeelingVersesScreen` at `lib/features/feelings/presentation/feeling_verses_screen.dart:18` | MATCH | Two verses per feeling with the next-feeling flow present; rated aligned in the W5 audit. | minor | S, exists | Yes |
| Q45 | Verse Detail | `VerseDetailScreen` at `lib/features/feelings/presentation/verse_detail_screen.dart:22`; save, share, listen, and copy present, tafsir absent | DIFFERENT | Save, share, listen, copy, and next exist, but there is no tafsir action (no tafsir code in the file) although the tafsir sheet exists elsewhere. | visible polish | S, route to the existing sheet | No |
| Q46 | Saved Verses | `SavedVersesScreen` at `lib/features/feelings/presentation/saved_verses_screen.dart:24`; search at `:15`, sort at `:40` | MATCH | Search and ordering landed in W5-A with the saved-count wave behind them; structure present. | minor | S, exists | Yes |

### App-only rows

These implemented units have no design frame. They are counted in the app-side
reconciliation and are not gaps against any frame.

| App unit | Evidence | Class | Note |
|---|---|---|---|
| `PlaceholderScreen` | `lib/core/widgets/placeholder_screen.dart:6`, used as the unknown-route fallback at `lib/app/router.dart:196` | APP-ONLY | Not-found scaffold; no design frame is expected. |
| `QuranTabScreen` | `lib/features/quran/presentation/workspace/quran_tab_screen.dart:18` | APP-ONLY | Breakpoint chooser: below the expanded breakpoint it mounts the surah index, from 840 dp it mounts the workspace; the chooser itself has no mobile design frame. |
| `QuranWorkspaceScreen` | `lib/features/quran/presentation/workspace/quran_workspace_screen.dart:20` | APP-ONLY | Expanded two-pane Quran workspace; relates to open item P-007 and needs the tablet device pass in section 6. |

## 5. Reconciliations and measured coverage

Frame-pair reconciliation (46 pairs total):

- MATCH: 13 (Q01, Q02, Q04, Q05, Q06, Q07, Q21, Q23, Q38, Q41, Q43, Q44, Q46)
- DIFFERENT: 32 (Q03, Q08, Q09, Q10, Q11, Q12, Q13, Q14, Q15, Q16, Q17,
  Q18, Q19, Q20, Q22, Q24, Q25, Q26, Q27, Q28, Q29, Q30, Q31, Q32, Q33, Q34,
  Q35, Q36, Q39, Q40, Q42, Q45)
- MISSING: 0
- UNVERIFIED-NEEDS-DEVICE (primary classification): 0
- PROPOSAL-ONLY: 1 (Q37)
- Total: 13 + 32 + 0 + 0 + 1 = 46 frame pairs, which equals Q01-Q46.

Measured coverage = MATCH / total frame pairs = 13 / 46 = 28.3 percent. This
counts only rows whose designed structure and content intent are present at
code level. It is not a visual-parity score: every MATCH row still carries
Device = Yes, and P-005 below keeps all visual claims unverified until the
physical-device pass. No earlier coverage percentage is quoted as current.
G1 recount basis: Q02 moved DIFFERENT to MATCH on widget-measured post-change
evidence (`test/onboarding_city_quickpick_test.dart`); Q03 stays DIFFERENT
with the gap narrowed to the bottom-tab mapping. The G0 device pass and its
manifest are recorded under `docs/design/captures/g0-2026-12-15/manifest.md`.

App-side reconciliation (46 app units total):

- Screen classes: 43. Sheet classes: 2 (`AyahSheet`, `VerseShareSheet`).
  Player surface: 1 unit (`_PlayerSheet` plus `MiniPlayerBar`, Q17).
  Total: 43 + 2 + 1 = 46 app units.
- Mapped units: 43 (40 mapped screens, 2 sheets, 1 player unit). The reader
  unit serves Q06 and Q07 and the azkar unit serves Q27 and Q28, so 43 mapped
  units cover 45 frame pairs; Q37 is proposal-only with no app unit.
- APP-ONLY units: 3 (`PlaceholderScreen`, `QuranTabScreen`,
  `QuranWorkspaceScreen`).
- Total: 43 mapped + 3 APP-ONLY = 46 app units.
- Routes: 39 `GoRoute` entries serve these units (several screens are nested
  or tab hosts rather than direct route children); dialogs are inline
  presentation sites inside mapped screens and are not separate units.

## 6. Open items and the explicit UNVERIFIED list

Owner-decision divergences placed in the map, not assumed closed:

- P-001 (Q08), P-002 (Q09), P-003 (Q10), P-004 (Q24): each has two recorded
  options in `docs/internal/quran-app-full-check-fix-report-2026-12-08.md`
  (build the designed surface, or formally accept the shipped divergence and
  update the design reference). No screen was changed for this inventory.

UNVERIFIED items (never settled from code reading):

- P-005: per-screen visual parity on the physical Infinix X6882. The G0 pass
  (2026-12-15) discharged the pre-G1 MATCH set: all 12 rows captured in light
  and dark at phone width, manifest at
  `docs/design/captures/g0-2026-12-15/manifest.md`. Still UNVERIFIED: the
  visual side of every DIFFERENT row, the post-G1 Q02 onboarding and Q03 home
  surfaces on device, and any pixel-parity claim.
- P-007: wide-screen and tablet layout at two widths and textScale 2.0,
  including the `QuranWorkspaceScreen` two-pane behaviour. Discharged by the
  G0 captures at 866 dp expanded width (workspace two-pane and home rail) and
  at system font_scale 2.0; see the same manifest.
- Pixel parity, spacing, type rendering, and dark-mode appearance: G0
  verified structure and content intent on device for the captured rows; it
  did not measure pixel parity. No emulator was used.

## 7. Waves plan (plan only, nothing implemented here)

Waves are ordered by daily-use value: home and reader first, then prayer and
recitation, then library and secondary surfaces, then settings. Each wave is
one agent session. DIFFERENT rows are partitioned across waves with no row in
two waves: 2 + 4 + 4 + 5 + 5 + 8 + 4 + 1 = 33.

| Wave | Rows | Files touched (expected) | Device checks | Dependencies |
|---|---|---|---|---|
| G0 device pass (first) | P-005 and P-007 overlays, all MATCH rows | None (screenshots only, PM-owned) | Infinix X6882 captures at phone width, expanded width, and textScale 2.0 | None; blocks all visual-parity claims |
| G1 home and onboarding | Q02, Q03 (2) | `lib/features/onboarding/presentation/*`, `lib/features/home/presentation/*`, prayer `CitySource` | Onboarding flow and home hierarchy captures | Owner ruling for frozen home and onboarding pins; CitySource widening shared with G3 |
| G2 reader core | Q08, Q09, Q10, Q45 (4) | `library_sheet.dart`, `verse_share_sheet.dart`, `quran_search_screen.dart`, `verse_detail_screen.dart` | Reader actions, share card, search tabs captures | Owner decisions P-001, P-002, P-003 before code |
| G3 prayer | Q22, Q24, Q25, Q26 (4) | `next_prayer_countdown_screen.dart`, `prayer_month_screen.dart`, `city_picker_screen.dart`, `qibla_screen.dart` | Countdown, month share, picker, compass captures | P-004 ruling for PDF, print, calendar packages; CitySource widening from G1 |
| G4 recitation | Q13, Q14, Q15, Q16, Q17 (5) | `reciters_screen.dart`, `reciter_surahs_screen.dart`, `reciter_packs_screen.dart`, `downloads_screen.dart`, `player_sheet*` | Reciter list, packs storage, player rows captures | Catalog metadata decision for style, duration, quality labels |
| G5 library and bookmarks | Q11, Q12, Q18, Q19, Q20 (5) | `bookmarks/*`, `library_screen.dart`, `hadith_screen.dart`, `translation_search_screen.dart` | Bookmarks, library shelves, hadith reader captures | Backup inventory for page bookmarks; pack content shape for sanad |
| G6 daily worship | Q27, Q28, Q29, Q30, Q31, Q32, Q35, Q36 (8) | `azkar/*`, `tasbih_screen.dart`, `duas_screen.dart`, `tracker_screen.dart`, `ramadan_screen.dart`, `hijri_screen.dart`, `asma_screen.dart` | Each surface at phone width; tasbih and tracker state checks | Persistence plus backup inventory for daily totals and favourites; licensed audio decision for Q28 and Q30; verified content for Q31 quote, Q35 events |
| G7 secondary and settings | Q34, Q39, Q40, Q42 (4) | `zakat_screen.dart`, `adhan_picker_screen.dart`, `principles_screen.dart`, `update_gate_screen.dart` | Zakat inputs, adhan picker, update gate captures | Network price-source decision for Q34 live nisab; policy schema decision for Q42 |
| G8 owner-gated product | Q33 (1); Q37 proposal-only, no build | New prayer-qada feature files only after a ruling | Full surface captures after build | Explicit product ruling; Q37 stays unbuilt without one |

Inter-wave dependencies: G0 precedes any parity claim. P-001 to P-004 rulings
precede G2 and the gated half of G3. The CitySource widening is shared by G1
and G3 and should land once. Persistence waves (G5 page bookmarks, G6 daily
totals and favourites) each need the backup-inventory check before merging.
Audio items in G6 and any live price source in G7 need content or licensing
decisions outside a design-alignment wave.

## 8. Frame index (live Stitch read, 2026-12-15)

Source: read-only `list_screens` call for project `5864467827885013565` in
this session, which returned 92 DESIGN screens, all MOBILE. Screen IDs below
are the trailing identifiers of each `projects/5864467827885013565/screens/`
resource name. English names are the short names from the live titles.

- Q01 Splash: Light `212d8e94ada24fdabf57bf9e2bb06232`, Dark `8538dc7974234f2cb4365462d4b57c30`
- Q02 Onboarding: Light `5f25b9aaad2146d79d2e1556e9640c8f`, Dark `9a421acfe063439d81281b792ed71f47`
- Q03 Home: Light `e8bdb5934e0b4140bd63020d49a3cbcb`, Dark `b0ad36f2babc46d8bad534be3b197621`
- Q04 Surah Index: Light `283d62d2dd794e56b6d3ae19f3004c45`, Dark `9274f330749d4ff585a18fa62af240a1`
- Q05 Juz Index: Light `16a049a188fe4471a537f1b3f0ee8944`, Dark `78fc159c0df1483c9249ddd78c2adadf`
- Q06 Reader Verse Mode: Light `5a9ef01907b348a3bff7e057274df040`, Dark `30596ba617da4a3cadac15e790f85405`
- Q07 Reader Mushaf Mode: Light `7b32070523824dd6a4ec2f7ecaef2c6e`, Dark `7408c474224d47c4be187eb00ff2179c`
- Q08 Ayah Bottom Sheet: Light `e101a3ccda5048c9adf1726814b7a7cf`, Dark `b106fbfa605746e78de07be614cac608`
- Q09 Ayah Share Card: Light `3e11b9003ca74f4aa1d6eb0cb28d8142`, Dark `cb983c3e1b7747c0bb1bf4167245a117`
- Q10 Quran Search: Light `e9632ab9fbb54f44b8eedd0d97d79592`, Dark `a701a9d72e114a72aa5a222ecb82bf92`
- Q11 Bookmarks: Light `aa1f2e0aa81d46189327632a9d733c65`, Dark `aad03a78f7944477b4de0991b02703c4`
- Q12 Bookmark Folder: Light `33b030cf4d374fa0b423bfc08cbbd6a9`, Dark `4e837deb156d4a8d9037008ca273ac68`
- Q13 Reciters: Light `9d6b57dcb59546d18bc40cff8263cba1`, Dark `b57ba1ca508b47feb4c22633fb8cbb30`
- Q14 Reciter Surahs: Light `9c45b3222d2a4cd1b366418f178d7502`, Dark `63f021aa2247442ca290de8446c0227e`
- Q15 Reciter Packs: Light `bbd88817bd7547c28766a0a92f1a8245`, Dark `23f7be664a2546f69e17fcbf82c4378a`
- Q16 Downloads: Light `0d8860a4a520457790d61877c5d5b310`, Dark `ae499cd09aa041e1b3e38028e19bdd23`
- Q17 Player Sheet: Light `6163ec8d8a394ea88608dda6ab0d74b2`, Dark `9d5040eb891e4b92b22d95e245bf095a`
- Q18 Library: Light `d1c9484aa14c49e8909bf73376cf6d82`, Dark `d6a0eedd74644889a32a460dd9516e22`
- Q19 Hadith: Light `9afbe2613a7c447596e87813d2c33734`, Dark `e7f5d6b544d84ee69d4466471931761b`
- Q20 Library Search: Light `76be80c848a54d9b989b146207214485`, Dark `2b7a5fa746d542ca883b47bd066f4398`
- Q21 Prayer Times: Light `a746308d6eb2448e925d5085a4a691b9`, Dark `4d96d87ba25b4c8ea139ba8ed0b2247e`
- Q22 Next-prayer Countdown: Light `92e3ca596a654b83946740c5fc435c3c`, Dark `fcaee1e5a7e043f6a3badb76329d99f9`
- Q23 Prayer Settings: Light `c4d36255124748368bc2fee197bee748`, Dark `0fa55084863c4379b382af860e7471e0`
- Q24 Prayer Month: Light `afbe47e121464cb38a178ef9625a54ac`, Dark `d71ee3f2d0604c32a318b84a8673fe56`
- Q25 City Picker: Light `521e144899e14e6ba6f46adf7a6c6ca7`, Dark `42861a0dd3664b0fb68201b8f687f458`
- Q26 Qibla Compass: Light `638d0c087fe9491883708267fde3e2f2`, Dark `deafb409200242f8a9be4aa1bf2aa9d3`
- Q27 Azkar Browse: Light `155757d9c0324beeab8bd787ac3a507c`, Dark `dba1f984592f4938ae55fc8e672ad6cb`
- Q28 Azkar Recite: Light `3cb36c7d48bd41f099d5f77160343630`, Dark `d3bd1fd903f64bbf843de9f1e6aa7628`
- Q29 Tasbih: Light `276a87541b2d4315ad6178755506ad11`, Dark `dd4ddc6c2cd942868637e7a7b1e80a11`
- Q30 Duas and Ruqyah: Light `64b1216cca0b4d27b3ff0f22b0dca5cf`, Dark `e7a9b32898d84df0b1954936d6e6c032`
- Q31 Worship Tracker: Light `f9697d5a920448b39b325222c3cd595f`, Dark `9d87f733fff249d69419c24cbe588f3e`
- Q32 Ramadan: Light `64a642f7ed314fe888d60eb2530351db`, Dark `3ff7ef09d560438db5c96eae5dce93ea`
- Q33 Qada Log: Light `1298e0eb46e14066aa860ce44c370939`, Dark `63627f62069149a594d7fad24e941c6b`
- Q34 Zakat Calculator: Light `bf54acf32b424c0a86827ac8c84202c7`, Dark `70d61b049c0a4b738cf8836903157f08`
- Q35 Hijri Calendar: Light `c197b71c4da24e4b88fa2099331b269c`, Dark `62bf78c5a9b148448e257c5460d830ae`
- Q36 Asma Al-Husna: Light `8361bed592fd413cae77ee7606940347`, Dark `21ca066583d64b3ca1bc3f8f7f0a3a17`
- Q37 Worship Hub: Light `91638caca42f47bca1c1347b78e2403c`, Dark `b4d00f95a7dc4bf88d6899d7d8809b0c`
- Q38 Settings: Light `2b8cff4dad9c479ca83b11bbf8432409`, Dark `2f5303723a294dba8302d9991312fe98`
- Q39 Adhan Picker: Light `d66bc0b476ed4469ae07ea74c9d09579`, Dark `4f312e28d55f4d73a728e33ad3d83470`
- Q40 Principles Privacy: Light `9b971b0a028c44bb9cbc2eac3bf964e9`, Dark `271207cefb7a45dab51d8fedbdef6135`
- Q41 Licenses: Light `c763c666f1404b878d2f56fc66c33ac8`, Dark `27ec7b380691479f9fba44f3fa3fa3f9f26`
- Q42 Update Gate: Light `e10fb15b4002474dad869a5b13d2b998`, Dark `92002ff054f64d60a04973543ac01112`
- Q43 Feel Picker: Light `d6de38ace4cd4d2fa7303c5305d92cec`, Dark `e0ab63c839c546e5a1c2d330d2e9ac9f`
- Q44 Feeling Verses: Light `116aaf23a44e422185e3b4a1070ec5cc`, Dark `3e71c2ea3e7a477ca068126ae88409c1`
- Q45 Verse Detail: Light `2b027b6b450c4a27ae9792c609e4b32e`, Dark `5532688e27874c8688b555d3aebeb1bd`
- Q46 Saved Verses: Light `83fcbd9de09c422a9eeb05680a8dcb52`, Dark `becadf604a4545ae8fcab95956b69035`

Excluded from frame-pair counting: the design-system board instance and the
hidden warning text instance recorded in the 2026-12-01 plan, plus the two
hidden Q22 instances. Those two hidden Q22 instances are EXCLUDED-HIDDEN:
never opened beyond their recorded existence, never used as a source, and
never classified further. Q22 above references only the visible Light and
Dark countdown screens listed here.

Screen-instance arithmetic carried from the owner-supplied facts and the
2026-12-01 plan: 96 screenInstances and 95 frames on the canvas, of which
Q01-Q46 in Light and Dark are 92 frames forming the 46 pairs counted above.
The 2026-12-01 canvas cleanup removed the two stale hidden Q22 instances
from the visible list and left 94 canvas instances (92 screens, one design
system instance, one warning text instance). No Stitch frame was modified in
this session, and none of the 12 F1 Option C Dark frames was touched.

## 9. Method notes and limits

- Every DIFFERENT row cites the design source (live Stitch titles read this
  session, or the dated in-repo records in section 2) and the app file with
  line evidence, or the file searched with no matching code for the absent
  element. Rows whose visual side cannot be settled remain flagged in the
  Device column and in section 6 instead of being guessed.
- App enumeration is re-runnable from `lib/app/router.dart`,
  `lib/app/routes/*.dart`, `lib/core/utils/app_routes.dart`, and the widget
  classes under `lib/features`, `lib/app`, and `lib/core` described in
  section 3, at base commit `77dbdf8c`.
- Mock values inside design frames (counts, prices, dates, durations) were
  treated as composition, never as required app values, following the W5
  audit rule.
- This inventory plans waves only. No wave in section 7 was started, and no
  classification here authorizes a code, theme, test, Stitch, signoff, or
  licensing change.