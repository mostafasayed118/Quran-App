# W5 audit — Stitch secondary screens (Q08–Q46)

**Date:** 2026-12-03 · **HEAD:** `e7471b94` (`main`) · **Mode:** read-only.
**Stitch project:** `5864467827885013565` — «Quran Yahdi — قرآن يهدي».

## 1. Method and limits

- **Authority rule (carried from the plan):** Light frames are the structural reference.
  Dark frames are historical and were not used. Flutter theme tokens remain authoritative
  for colour and dark-mode behaviour.
- **What was compared:** the visible text of each Light frame, extracted through the Stitch
  API (`download_file` → HTML), against the implemented Flutter surface, read at source.
  This is a **content/composition** audit, not a pixel diff; per-screen visual parity is
  still a wave-by-wave job.
- **Classification:**
  - **A — aligned:** the design's intent is present; only copy or mock data differs.
  - **B — partial:** the core is present, but a design section or affordance is missing.
  - **C — material:** the design's core purpose has no app equivalent on that surface.
  - **D — deferred:** closing it needs new content, a licence, a package, or a new feature
    decision. It is not an alignment edit.
- **Limit on design copy:** the designs contain illustrative data («٢٤٠+ قارئاً»,
  «١٨ كتاباً», «٤٥ دقيقة رقية», live gold prices, 2008-era dates). Those numbers must not be
  copied into the app; the app must show its true counts, and any new religious text needs
  a verified source. The audit treats mock values as composition, not as content truth.
- **Frozen pins:** every wave below must re-check the relevant suites before editing. The
  high-risk pins are `quran_search_screen_test`, `bookmarks_screen_test`,
  `folder_bookmarks_screen_test`, `prayer_times_screen_test`, `prayer_month_screen_test`,
  `verse_share_sheet_test`, `verse_card_test`, and `hadith` suites.

## 2. Verdict summary

| Verdict | Screens |
|---|---|
| **A — aligned** | 5 (Q23, Q38, Q41, Q43, Q44) |
| **B — partial** | 28 |
| **C — material** | 4 (Q08, Q09, Q10, Q24) |
| **D — deferred** | 2 (Q33, Q37) |

Q37 is not a gap at all: its own frame says «تصميم مقترح — ليس شاشة حالية» and
«مسار /worship يفتح حالياً شاشة المتابعة (Q31)». It is a proposal, not a reference screen.

## 3. Per-screen table

| Q | Design surface | App surface (source) | Verdict | Missing / note |
|---|---|---|---|---|
| Q08 | Ayah bottom sheet: virtue chip, reciter row, repeat, tafsir/listen/copy/bookmark/share | `library/presentation/ayah_sheet/library_sheet.dart` (tafsir/translation tabs only) | **C** | The sheet is a tafsir reader, not an ayah-options sheet: no reciter, quality, repeat, or virtue. Actions live in the reader row instead. |
| Q09 | Share card: 3 themes, 23 px size, diacritics toggle, save image, quick share | `reader/verse_share_sheet.dart` (fixed card + 2 buttons) | **C** | No theme, font-size, or diacritics control. `VerseCard` is used only here and in its own tests, so customization is contained. |
| Q10 | Search: tabs (آيات/سور/تفسير), scope filters, exact match, mic | `quran/presentation/search/quran_search_screen.dart` (one field, one ayah list) | **C** | No tabs, scope filters, exact-match toggle, or mic. Translation search exists as a separate screen (`library/.../translation_search_screen.dart`). |
| Q11 | Bookmarks: آيات/صفحات/مجلدات counts + folder grid | `quran/.../bookmarks/bookmarks_body.dart` + `bookmarks_folder_chips.dart` | B | Folders, notes, rename, delete exist. No header counts, no page bookmarks, no folder colours. |
| Q12 | Folder detail: colour, export, created date, estimated listening, sequential play | `bookmarks/folder_bookmarks_screen.dart` (plain list + notes) | B | Rename/delete are on the chip's long-press, not here. No colour, export, date, or sequential play. |
| Q13 | Reciters: 240+ count, مرتل/مجود filters, downloaded section, sort | `recitation/.../reciters/reciters_screen.dart` (search only) | B | No style filter, downloaded section, or sort. True count must come from the shipped catalog. |
| Q14 | Reciter surahs: duration, quality, download-all, downloaded-only | `reciter_surahs/reciter_surahs_screen.dart` (download-all present) | B | No duration/quality labels; no downloaded-only filter. |
| Q15 | Packs: storage pie, free-space estimate, surah packs | `packs/reciter_packs_screen.dart` | B | No storage summary on the packs surface. |
| Q16 | Downloads: storage breakdown, per-reciter usage | `downloads/downloads_screen.dart` (`_SummaryHeader`: total bytes + count) | B | Total exists; no per-reciter breakdown or pie. |
| Q17 | Player: current ayah, tafsir, share, remaining time, speed | `playback/player_sheet*.dart` (speed, repeat, sleep timer) | B | No tafsir or share entry point; no remaining-time row. |
| Q18 | Library: category counts, continue reading, sectioned shelves | `library/presentation/library_screen.dart` (kind tabs + pack cards) | B | No counts, no continue-reading card, no per-kind section headers. |
| Q19 | Hadith: font-size control, sanad block, verified badge | `library/presentation/hadith/hadith_screen.dart` (pager + bookmarks) | B | No font-size control; sanad/verification depend on the pack's content shape. |
| Q20 | Library search: category filters + counts | `library/.../search/translation_search_screen.dart` | B | No category filter or result counts. |
| Q21 | Prayer times: next-prayer hero, sunrise/asr, qibla + azkar shortcuts | `prayer/presentation/prayer_times/*` (next + countdown + all times + forbidden windows) | B | No qibla or azkar shortcut on this surface. |
| Q22 | Countdown: clock, «سماع الأذان» | `prayer/.../countdown/next_prayer_countdown_screen.dart` | B | No adhan playback action. |
| Q23 | Prayer settings: method, angles, coordinates | `prayer/.../prayer_config/prayer_config_screen.dart` (method, madhab, per-prayer adjustments) | **A** | Coordinates are not surfaced anywhere; the decision surface itself is complete. |
| Q24 | Month: PDF, add-to-calendar, print, Hijri label | `prayer/.../prayer_month/prayer_month_screen.dart` (read-only list) | **C** | The design's purpose is an exportable timetable; the app only displays it. |
| Q25 | City picker: GPS, search, coordinates, reference | `prayer/.../city_picker/city_picker_screen.dart` | B | GPS + search exist; preset chips are the already-deferred W5 item; coordinate/reference block is absent. |
| Q26 | Qibla: alignment, bearing, distance to Kaaba, accuracy | `qibla/presentation/qibla_screen.dart` (dial, bearing, tolerance) | B | No distance or accuracy label. |
| Q27 | Azkar browse: daily wird progress, tasbih/ruqyah shortcuts | `azkar/presentation/azkar_browse.dart` | B | No daily progress (2/4) and no shortcut row. |
| Q28 | Azkar recite: font size, audio, virtue | `azkar_recite.dart` (counter + virtue + reference at `:67-71`) | B | Virtue is present; no font-size control, no audio. |
| Q29 | Tasbih: phrase choices, daily total, haptics | `tasbih/presentation/tasbih_screen.dart` (numeric targets, haptics) | B | No dhikr phrase selection; no daily total across sessions. |
| Q30 | Duas: categories, full ruqyah audio (45 min) | `duas/presentation/duas_screen.dart` (text categories + ruqyah text) | B | No audio. The design's 45-minute file is content/licensing, not UI. |
| Q31 | Tracker: streak, quote, overall completion | `tracker/presentation/tracker_screen.dart` (streak, today, last-7, khatma) | B | No hadith quote (content) and no overall percentage. |
| Q32 | Ramadan: imsak/iftar, khatma card, iftar dua | `ramadan/presentation/ramadan_screen.dart` (imsak/iftar + timetable) | B | No khatma card; iftar dua is content. |
| Q33 | Qada: missed **prayers**, 42 remaining, full-day entry, calculator | `/qada` → `ramadan/presentation/qada_screen.dart` + `qada_source.dart:1` («missed fast») | **D** | The app's qada is missed **fasts**. The design asks for a prayer-debt tracker: a new feature, not a reskin. |
| Q34 | Zakat: cash, gold/silver, trade goods, crops, live nisab price | `zakat/presentation/zakat_screen.dart` (cash, gold, silver, nisab) | B | No trade-goods or crops inputs; the «محدث لحظياً» gold price needs a network price source (D). |
| Q35 | Hijri: today, month grid, white days, events | `hijri/presentation/hijri_screen.dart` (today + month grid) | B | No white-days section or event list. White days are computable; events need content. |
| Q36 | Asma: 99 names, categories, favourites, progress, hadith | `asma/presentation/asma_screen.dart` (99 grid + detail sheet) | B | No categories, favourites, progress, or hadith block. |
| Q37 | Worship Hub | design itself: proposed, not a current screen | **D** | Not a gap; `/worship` currently opens the tracker (Q31). Do not build without a product decision. |
| Q38 | Settings: theme, prayer skin, language | `settings/presentation/settings_screen.dart` (theme, skin, language) | **A** | Aligned. |
| Q39 | Adhan: library, volume test, durations | `settings/presentation/adhan_picker_screen.dart` (previews) | B | No volume slider or duration labels. |
| Q40 | Principles: five pillars (no account/ads/tracking) | `settings/presentation/principles_screen.dart` (free, no account, attribution, future paid) | B | Copy differs from the design's five-pillar framing; the ad-free claim is now in the distribution ADR. |
| Q41 | Licenses: package list + licences | `settings/presentation/licenses_screen.dart` (`LicenseRegistry`) | **A** | Aligned; the list is the real dependency set, not the design's mock 7. |
| Q42 | Update gate: changelog, size, current/new version | `update/presentation/update_gate_screen.dart` (title/body/CTA) | B | No changelog or size; the policy would need those fields. Gate is dormant until `version.json` is published. |
| Q43 | Feelings: 8 feelings, hero verse | `feelings/presentation/feelings_screen.dart` (8 feelings + hero) | **A** | Aligned. |
| Q44 | Feeling verses: 2 verses, next feeling | `feeling_verses_screen.dart` | **A** | Aligned. |
| Q45 | Verse detail: tadabbur, save, share, listen, copy, next | `verse_detail_screen.dart` (save/share/listen/copy/next) | B | No tafsir action. |
| Q46 | Saved verses: count, sort, search, empty state | `saved_verses_screen.dart` (list, feeling, date, delete, empty) | B | No sort or search. |

## 4. The four material gaps

### C1 — Q08: the ayah sheet is a tafsir pane, not an ayah-options sheet

**Evidence:** `library_sheet.dart:145-168` builds a `DefaultTabController` with only
`ayahSheetTafsir` / `ayahSheetTranslation`; `:212-270` renders the entry list. There is no
reciter row, quality label, repeat control, or virtue chip.

**Why it matters:** listening is a primary use of an ayah, and the design puts it one tap
from the verse. Today the reader row opens the player separately (`reader_verses.dart`).

**Smallest honest fix:** add a compact listen row to the sheet header (reciter name + play),
reusing the existing playback route. Do **not** add a virtue chip: «سيدة آي القرآن» for
Ayat al-Kursi needs a verified hadith source (same rule as W4's surah virtues).

### C2 — Q09: the share card has no customization

**Evidence:** `verse_share_sheet.dart:159-185` renders one `VerseCard` and two buttons
(share image / share text); `_capture` at `:137-147` rasterizes the boundary. There is no
theme, font-size, or diacritics state.

**Why it matters:** the share card is the app's organic growth surface; the design makes it
a small studio (3 palettes, size 23, diacritics). `VerseCard` is used only by this sheet and
its tests, so the change is contained.

**Guardrail:** the generated card must keep the current default when no choice is made, so
`verse_card_test` and `verse_card_export_test` remain valid without weakening.

### C3 — Q10: search is one list, not a scoped search surface

**Evidence:** `quran_search_screen.dart:56-97` = one `SearchField` + one results list;
`:169-197` renders ayah hits only. The design adds tabs for ayahs/surah names/tafsir,
scope chips (all/makki/madani), an exact-match toggle, and a mic.

**Why it matters:** users search for a surah name as often as a phrase; today the surah index
has its own filter and search is ayah-only. Translation search is a second screen, so the
app's search is split where the design unifies it.

**Split:** surah-name results and the exact-match toggle are feasible against the existing
index. The mic needs a speech package (owner grant). Tafsir search needs an index over the
installed packs (larger).

### C4 — Q24: the month timetable cannot leave the app

**Evidence:** `prayer_month_screen.dart:28-42` has only previous/next month actions;
`:88-139` is a read-only list.

**Why it matters:** a monthly timetable is the one prayer surface people print or share.
`share_plus` is already a dependency, so a text/CSV share is possible without a new package;
PDF/print/calendar need a package grant (owner decision).

## 5. Safe additive queue (no new content, no new packages)

These are the B items that can land without a licence, a new dependency, or a frozen-pin
change. Each still needs its tests and the normal gates.

| Item | Scope | Risk |
|---|---|---|
| Q26 distance | Compute great-circle distance from the selected city to the Kaaba; show km under the bearing. | Low; pure function + one label. |
| Q11 counts | Header counts for saved ayahs / folders. | Low; read-only. |
| Q12 folder colour | Persist a colour per folder; default unchanged. | Low; storage key + migration-free default. |
| Q17 player rows | Add tafsir + share entry points to the player sheet. | Low; routes exist. |
| Q21 shortcuts | Add qibla + azkar rows to the prayer times surface. | Low; routes exist. |
| Q45 tafsir | Add the tafsir action to the feelings verse detail. | Low; sheet exists. |
| Q46 sort | Newest / surah order toggle on saved verses. | Low; local sort. |
| Q19 font size | A three-step text-size control on the hadith reader. | Medium; must not break textScale 2.0. |
| Q14 downloaded-only | Filter chip on reciter surahs. | Low; downloads state exists. |
| Q24 share text | Share the month as text/CSV via `share_plus`. | Low; no new package. |

## 6. Owner-gated items (do not code yet)

| Item | Why it is gated |
|---|---|
| Q33 prayer qada | A new feature and a new data model. The app currently tracks missed **fasts**. Needs a product decision, not a reskin. |
| Q37 Worship Hub | The frame itself says it is a proposal. Needs a product decision. |
| Q10 mic | A speech-to-text package and a permission rationale. |
| Q24 PDF / print / calendar | New packages (`pdf`, `printing`, calendar). |
| Q30 / Q28 audio | Licensed audio files and attribution; the 45-minute ruqyah is content, not UI. |
| Q34 live gold price | A network price source and a freshness policy; the app is offline-first by design. |
| Q13 style filters / durations | Reciter metadata (style, duration) is not in the shipped catalog. |
| Q19 sanad block | Depends on the hadith pack's content shape and a verified source. |
| Q35 event list | Religious event content needs a verified source and dates. |
| Q32 khatma card | Needs a decision on whether the tracker's khatma is the same object. |
| Q02 preset city chips | Already deferred to W5; needs a `CitySource` quick-pick widening. |

## 7. Recommended wave split

| Wave | Scope | Gates |
|---|---|---|
| **W5-A** | The safe additive queue above (Q26, Q11, Q12, Q17, Q21, Q45, Q46, Q19, Q14, Q24-share) | format 0 · analyze 0 · targeted suites · full suite with exact counts |
| **W5-B** | Persistence items: Q36 favourites, Q29 phrase selection + daily total, Q27 daily progress, Q12 folder colour if not in A | same, plus migration/backup inventory check |
| **W5-C** | Owner-gated product decisions: Q33, Q37, Q10 tabs/mic, Q24 PDF, Q30 audio | owner ruling first; then the same gates |

**Ordering rationale:** W5-A improves the surfaces users already touch (share, listen,
qibla, prayer times) without touching a frozen behaviour pin. W5-B adds state and therefore
needs backup-inventory and migration checks. W5-C is not alignment work; it is product work
and must not be bundled into an alignment wave.

## 8. Screens with no action

- **Q23** prayer settings: method, madhab, and per-prayer adjustments are complete.
- **Q38** settings: theme, prayer skin, and language are present.
- **Q41** licenses: renders the real `LicenseRegistry`.
- **Q43/Q44** feelings: 8 feelings, hero verse, two verses per feeling, detail route.
- **Q37** is a proposal, not a screen; do not treat it as a missing route.

## 9. What this audit does not claim

- It does not claim visual parity. Type, spacing, and dark-mode parity were audited in
  W1–W4 and the 2026-11-13 UI/UX audit; this pass is content and composition only.
- It does not treat design copy as canonical. Several design strings are editorial or mock
  data; the app keeps its own voice unless the owner approves a copy change.
- It does not reopen the deferred design-token items (per-screen spacing, radii, muted ink).
  Those remain maintenance, not UX, per the 2026-11-13 audit.
