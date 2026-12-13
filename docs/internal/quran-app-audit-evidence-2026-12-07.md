# Audit evidence, 2026-12-07 (for the reviewers)

Read-only evidence bundle for the three audit reports. Nothing here changes code. This file is untracked and local-only.

Repo: `E:\old_flutter\Quran-App-master`
HEAD at collection: `cb1ee830` (`docs/audit-closeout-2026-12-07`, three commits above `aaeb6e91`)
Main HEAD: `aaeb6e91`
Toolchain: Flutter 3.47.5 / Dart 3.13.4

Quoting rule: where a source line contains the U+2014 character, it is written here as `\u2014` because this bundle must not contain the literal em dash.

---

## Item 1: the eight Phase 1 counts

Copied from `docs/internal/quran-app-master-report-2026-12-07.md` section 7. Every count reproduced unchanged on 2026-12-08.

### 7.1 Features: 20

```
CMD: (Get-ChildItem lib/features -Directory).Count
20

CMD: Get-ChildItem lib/features -Directory | Select-Object -ExpandProperty Name
asma, azkar, backup, duas, feelings, hijri, home, library, notifications, onboarding, prayer, qibla, quran, ramadan, recitation, settings, tasbih, tracker, update, zakat
```

### 7.2 Dart files: 451 total, 37 generated, 414 handwritten

```
CMD: $lib=Get-ChildItem lib -Recurse -Filter *.dart; $gen=$lib | Where-Object { $_.Name -match '\.(g|freezed)\.dart$' }; "lib_dart=$($lib.Count) generated=$($gen.Count) handwritten=$($lib.Count-$gen.Count)"
lib_dart=451 generated=37 handwritten=414
```

### 7.3 Dart lines: 72,808

```
CMD: $n=0; foreach($f in $lib){ $n += [IO.File]::ReadAllLines($f.FullName).Count }; "lib_lines=$n"
lib_lines=72808
```

### 7.4 Tests: 564 test files and 5 integration_test files

```
CMD: (Get-ChildItem test -Recurse -Filter *.dart).Count
564

CMD: (Get-ChildItem integration_test -Recurse -Filter *.dart).Count
5
```

The five integration_test files are `app_harness.dart`, `azkar_journey_test.dart`, `prayer_city_journey_test.dart`, `quran_search_journey_test.dart`, `reader_journey_test.dart` (4 journeys plus the harness).

### 7.5 Cubits: 40 files and 39 classes

```
CMD: (rg -l 'extends Cubit<' lib | Measure-Object).Count
40

CMD: (rg -n 'class \w+Cubit extends (Cubit|Bloc)' lib | Measure-Object).Count
39
```

The one-file difference is a helper or extension file around a single class; the source is the `*_cubit.dart` file list.

### 7.6 Screens: 43 files and 43 classes

```
CMD: (Get-ChildItem lib -Recurse -Filter '*_screen.dart' | Measure-Object).Count
43

CMD: (rg -n 'class \w+Screen extends' lib | Measure-Object).Count
43
```

### 7.7 Assets: 18.0 MB in 145 files

```
CMD: $a=Get-ChildItem assets -Recurse -File; "{0:N1} MB / {1} files" -f (($a | Measure-Object Length -Sum).Sum/1MB), $a.Count
18.0 MB / 145 files
```

### 7.8 Catalog: v1.2 and 3 packs (one tafsir, one translation, one hadith)

```
CMD: $c=Get-Content assets/data/library_catalog.json -Raw | ConvertFrom-Json; "catalogVersion=$($c.catalogVersion) packs=$($c.packs.Count)"; $c.packs | ForEach-Object { "$($_.id) kind=$($_.kind)" }
catalogVersion=1.2 packs=3
ara-sirajtafseer kind=tafsir
eng-mohammedmarmadu kind=translation
ara-bukhari kind=hadith
```

### 7.9 Counts that cannot be re-measured

`240+ reciters` (mp3quran live API) and the line coverage percentage (no coverage tool enabled) are **UNVERIFIED**. The runtime test count 2091 comes from the `flutter test` run at `4dc4ca10`; `git rev-list --count 4dc4ca10..HEAD -- lib test integration_test` = 0 proves no code or tests changed after it.

---

## Item 2: 83/47 numstat reconciliation

```
CMD: git show --stat 6c730920
6c730920 fix(countdown): size each digit box from its scaled glyph
 .../countdown/next_prayer_countdown_screen.dart    | 123 ++++++++++++++-------
 1 file changed, 81 insertions(+), 42 deletions(-)
```

```
CMD: git diff --numstat aaeb6e91 6c730920 -- lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart
83	47	lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart
```

```
CMD: git diff 6c730920^ aaeb6e91 -- lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart
diff --git a/lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart b/lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart
index 54c44d56..09917873 100644
--- a/lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart
+++ b/lib/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart
@@ -208,8 +208,11 @@ class _MissingFocus extends StatelessWidget {
     final colors = Theme.of(context).colorScheme;
     return Column(
       children: [
-        Icon(Icons.schedule,
-            size: AppIconSize.hero, color: colors.onSurfaceVariant),
+        Icon(
+          Icons.schedule,
+          size: AppIconSize.hero,
+          color: colors.onSurfaceVariant,
+        ),
         const SizedBox(height: AppSpacing.md),
         Text(
           message,
```

**Reconciliation in one line:** 81/42 plus 2 added and 5 removed (the parent-to-main 5/2 delta applied in reverse, because the main-to-commit diff runs the other way) equals 83/47.

---

## Item 3: the two commit-3 lines

File: `test/adhan_picker_semantics_test.dart` (commit `225bebd8`).

Line 1: `tester.getSemantics(find.text(track.nameAr).first).getSemanticsData();`
Line 2: `expect(row.flagsCollection.isSelected, Tristate.isTrue,`

Strict-measure output (exact, trimmed, whitespace-collapsed) from the presence script:

```
SHA 225bebd8 added=90 blank=4 exact=78 trimmed=3 reflowed=3 absent=2
  ABSENT:
   - test/adhan_picker_semantics_test.dart: tester.getSemantics(find.text(track.nameAr).first).getSemanticsData();
   - test/adhan_picker_semantics_test.dart: expect(row.flagsCollection.isSelected, Tristate.isTrue,
```

Token-normalized output (all whitespace stripped):

```
line_tokens=tester.getSemantics(find.text(track.nameAr).first).getSemanticsData();
present_token_normalized=True
line_tokens=expect(row.flagsCollection.isSelected,Tristate.isTrue,
present_token_normalized=True
```

So the strict count is 84/86 (78 exact + 3 trimmed + 3 reflowed) and the token-normalized count is 86/86. Both lines are on main, split across lines.

---

## Item 4: audit-doc lines

File: `docs/audit/2026-11-15-defect-audit.md` (at `aaeb6e91`).

Line 18, full text (the source has U+2014 between `closed` and `not reproducible`, written here as `\u2014`):

`| 4 | Countdown digit boxes are 34 dp vs 44 sp text | medium (latent) | B | **closed \u2014 not reproducible**: with Cairo at 2.0 the glyph is 26.5 px inside a 34 dp box at both 320 and 360; the 28/29 px came from the widget-test font. Reopen only if the font or the supported scale changes |`

Line 226, full text:

`proposed box/FittedBox change was reverted rather than shipped as a fix for a`

The sentence ends at line 227: `defect that does not reproduce.`
Line 225 reads: `360, the row fits, and the before/after renders are pixel-identical. The`

**Explicit statement:** if the owner deliberately reverted that approach, `UNIQUE` is a fact about the branch, NOT a recommendation to merge. The owner decides.

---

## Item 5: version.json hashes and verification

`cmp` is not available on this Windows host (`Get-Command cmp` returns nothing), so the byte comparison is Windows `fc /b`.

```
SHA-256 tools/version-policy/version.json:
B153B560C14B2677C54B3883567F2AE91A4D7430352C0CF43C054F10CF9A3D56

SHA-256 web/public/version.json:
B153B560C14B2677C54B3883567F2AE91A4D7430352C0CF43C054F10CF9A3D56
```

```
CMD: cmd /c fc /b "tools\version-policy\version.json" "web\public\version.json"
Comparing files TOOLS\VERSION-POLICY\version.json and WEB\PUBLIC\VERSION.JSON
FC: no differences encountered
```

```
CMD: dart run tools/version_policy_key.dart verify "web/public/version.json" <public key from tools/version-policy-public.txt>
valid
```

`dart run` also prints `Running build hooks...` on stderr, which is why its process exit code is 1 even though the verification printed `valid`.

**Byte-identical: YES** (same SHA-256 and `fc /b` reports no differences). **Signature verifies: YES** (`valid`).

---

## Item 6: commit stats

```
CMD: git show --stat 8918b602
8918b602 docs: correct stale claims in PRIVACY and licensing matrix

 PRIVACY.md                     | 2 +-
 docs/store/licensing-matrix.md | 2 +-
 2 files changed, 2 insertions(+), 2 deletions(-)
```

```
CMD: git show --stat cb1ee830
cb1ee830 docs(update): stage the signed version policy for the web deploy

 web/public/version.json | 6 ++++++
 1 file changed, 6 insertions(+)
```

The owner's uncommitted licensing note is in neither commit; it remains a working-tree change (`git status` shows `M docs/store/licensing-matrix.md` with 4 insertions after the commits).

---

## Item 7: licensing matrix rows 1, 2, 3, 7

File: `docs/store/licensing-matrix.md` (working tree, at HEAD `cb1ee830`). Em dashes in the source are written as `\u2014`.

Row 1 (line 22):

`| 1 | Quran text, Uthmani + Imlaei (114 surahs / 6,236 ayahs) \u2014 assets/db/quran.sqlite | BUNDLED | Legacy repo bundle, rebuilt in W1a via tools/build_quran_db.dart from repo-tracked assets/json/hafs_smart_v8.json (campaign ledger W1a) | Classical religious scripture text \u2014 public domain by its nature; this document does not assert any digitization copyright claim | Ledger W1a independent sqlite probe (114/6236) | Font licenses are SEPARATE (see 2) \u2014 flagged there |`

Row 2 (line 23):

`| 2 | Mushaf typefaces HafsSmart_08.ttf, me_quran.ttf | BUNDLED | Quran typography publishers (upgrade source not tracked in-repo) | Written terms are bundled: assets/licenses/HafsSmart-EULA.txt and assets/licenses/me_quran-terms.txt, shipped in-app via licenses_screen.dart. Whether those terms permit the intended store distribution is still an owner decision (to OPEN-FOR-OWNER 1). | Both licence files present in assets/licenses/ and surfaced in the Licences screen; Cairo-OFL.txt remains in assets/fonts/ for row 3 | FLAG to OPEN-FOR-OWNER 1 (decision on distribution terms, not on file presence) |`

Row 3 (line 24):

`| 3 | Cairo Regular/Bold | BUNDLED | Cairo Project \u2014 assets/fonts/Cairo-OFL.txt:1: "Copyright 2009 The Cairo Project Authors (https://github.com/Gue3bara/Cairo)" ; :3: "licensed under the SIL Open Font License, Version 1.1" | SIL OFL 1.1 \u2014 full text bundled as an app asset (required by the license) | OFL file in-repo + UX-FIX 2 ledger (Statics derived from upstream variable font via the OFL-sanctioned fontTools.varLib.instancer path) | None |`

Row 7 (line 28):

`| 7 | Hadith packs ara-bukhari, eng-bukhari, eng-muslim | DOWNLOAD-PACK | fawazahmed0/hadith-api pinned @1 (catalog library_catalog.json); References.md (branch 1, fetched 2026-10-17) cites https://sunnah.com/ and http://forhuman.free.fr/hadith/muslim/; test/fixtures/ATTRIBUTION.md:20-22: "Sahih Muslim, English, Abdul Hamid Siddiqui translation \u2014 public domain per sunnah.com sources" | hadith-api repo Unlicense (GitHub API: license=Unlicense, branch 1); classical hadith compilations public domain; the eng-muslim translation documented as public domain (fixture-cited) | References.md + GitHub API + ATTRIBUTION.md, all fetched 2026-10-17; editions metadata re-fetched 2026-12-04 confirms ara-bukhari = "author": "Unknown", "source": "" (no upstream provenance) | eng-bukhari + eng-muslim WITHDRAWN 2026-10-24 \u2014 not in library_catalog.json v1.2 (only ara-bukhari remains shipped); kept for history. Bukhari EN translator license not traced per-edition to FLAG to OPEN-FOR-OWNER 5 (light) |`

(Backticks and bold markers are omitted in this plain-text copy; the full formatted text is in the file at the cited lines. Owner items 1, 2, 3 and 7 remain open decisions, and the referenced files all exist, so the rows were verified correct and left unchanged.)

---

## Item 8: version.json serving path

- The gate fetches `https://quranyahdi.pages.dev/version.json` (`lib/features/update/data/version_policy_service.dart:22`).
- The site origin is `https://quranyahdi.pages.dev` (`web/astro.config.mjs:5`).
- `web/public/` is copied to the built site root. Evidence: `web/public/_headers` exists and `web/dist/_headers` exists, and `web/public/.well-known/assetlinks.json` exists and `web/dist/.well-known/assetlinks.json` exists. So `web/public/version.json` is served at `/version.json`.
- Deployment is an owner step: `docs/version-policy-signing.md` section 5 says to copy the signed file to `web/public/version.json` and deploy the web app.
