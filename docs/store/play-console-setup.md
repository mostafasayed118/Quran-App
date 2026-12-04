# Play Console Setup — Quran Yahdi v1.0.0

> Owner-run runbook for the first Google Play submission. Every value here is copied from a
> verified in-repo source; anything that can only be answered inside Play Console is marked
> `PLAY-CONSOLE-ONLY`. Nothing in this document is a Play policy claim that was not checked
> against the console at submission time.

Last updated: 2026-12-04 · Android only for this submission (no iOS/web listing).

## 1. App identity

| Field | Value | Source |
|---|---|---|
| Package name | `com.mostafasayed.quranyahdi` | `android/app/build.gradle:49` |
| Version name | `1.0.0` | `pubspec.yaml` (`version: 1.0.0+9`) |
| Version code | `9` | `pubspec.yaml` (`version: 1.0.0+9`) — exceeds the locally installed `2008` arm64 split (base `8` + ABI offset) and every earlier build; a higher code is always accepted |
| minSdk | `24` | `docs/campaign-ledger.md:878` |
| targetSdk | `36` | `docs/campaign-ledger.md:878` |
| Release AAB path | `build/app/outputs/bundle/release/app-release.aab` | Gradle output |
| **Current verification build (2026-12-04, `+9`, R8 on)** | AAB `97,724,901 B` · SHA-256 `1065EB551640E7C5C014DFCF1439E667D15916DFCB2DE63F1AD8D9B71D8A7AF9` · versionCode `9` · `keytool -printcert -jarfile` → `CN=Mostafa Sayed, OU=Quran Yahdi, O=Quran Yahdi, L=Cairo, ST=Cairo, C=EG`, SHA-256 `DB:7F:FE:…:46:85` · `zipalign -c -P 16 -v 4` → `Verification successful` | `tools/build_release.ps1` at `519c5639` with `PUBLISH_RELEASE=true`. A second run from the same commit produced the same SHA-256. **Rebuild if any `lib/`, `assets/`, `android/` or `pubspec.yaml` commit lands before upload.** |
| Device-verified arm64 split (2026-12-04, `519c5639`, `+9`) | `app-arm64-v8a-release.apk` `49,927,924 B` · SHA-256 `5C63E93F36AA18E1CC0CEF9023521E786C6E27CB7F3920A111E2E4FC734EE4B9` · split versionCode `2009` (base `9` + ABI offset) · `apksigner verify --print-certs` → `CN=Mostafa Sayed` / `DB:7F:FE:…:46:85` · `zipalign -c -P 16` passes · the single `res/raw/*_clip.m4a` the tree ships is present (`keep.xml` still guards `@raw/*_clip`) | Installed with `adb install -r` over the `2008` release on the Infinix X6882; `firstInstallTime` unchanged, `run-as` refused (not debuggable). Byte-identical to the artifact rebuilt from `519c5639` |
| Historical verification build (2026-11-05, `+4`, **R8 on**) | AAB `89,355,228 B` · SHA-256 `5DBE838FDA03FB16D6CB7361F97A976ECE8722C1782772E3123CDF5B8AFF7D5F` · versionCode `4` · `keytool -printcert -jarfile` → `CN=Mostafa Sayed, OU=Quran Yahdi, O=Quran Yahdi, L=Cairo, ST=Cairo, C=EG`, SHA-256 `DB:7F:FE:…:46:85` · `SHA384withRSA` · `jarsigner -verify` → `jar verified` | Built from `e3a879d` (the adhan `keep.xml` fix) with `PUBLISH_RELEASE=true`; superseded by the `+9` build. |
| 16 KB alignment (2026-11-05 `+4` build) | `zipalign -c -P 16 -v 4` on the final AAB → `Verification successful` | D12 closed on the store artifact |
| Device-verified release APK (2026-11-05, `e3a879d`) | `app-release.apk` `44,684,626 B` · SHA-256 `054BD0882195623C4E46D93F2996608D3DCE1AEF52BBAD68F4396D06E1DD77E6` · all 9 `res/raw/*_clip` present · installed on the Infinix X6882 | `flutter build apk --release --target-platform android-arm64`; used for the 2026-11-05 device smoke (55 alarms, live azkar notification + tap routing) |
| Historical Arm64 APK (2026-11-05, `2c8b126`) | `app-arm64-v8a-release.apk` `42,635,084 B` · SHA-256 `37D7355BA0AFA16A250000704AF0C21EAA629F59CD1CB554AA1BC3808D95FDB7` · split versionCode `2004` (base `4` + ABI offset) | `flutter build apk --release --split-per-abi`; superseded by the review round |
| Historical (2026-11-01, `+3`, **R8 on**) | AAB `70,780,498 B` · SHA-256 `8546727A3109C31FB615FB054FCF6D0C77A34F530B8106CEC887F7B38239FD23` · versionCode `3` · `keytool -printcert -jarfile` → `CN=Mostafa Sayed, OU=Quran Yahdi, O=Quran Yahdi, L=Cairo, ST=Cairo, C=EG`, SHA-256 `DB:7F:FE:…:46:85` · signature `SHA384withRSA` (`META-INF/QURAN_YA.RSA`) |
| R8 mapping (current `+9` build) | `build/app/outputs/mapping/release/mapping.txt` `29,531,291 B` · SHA-256 `3AF35DB89F329199EA6A33A01B8C36F2DBA25FA4614E9DCDD5C190C13AEE1BB3` · written 2026-12-04 and reused by the `519c5639` bundle (R8 inputs unchanged) | Gradle `bundleRelease` |
| R8 size delta (historical `+3` measurement) | AAB `73,292,322 B` without minify → `70,780,498 B` with R8 + resource shrinking (**−2.4 MB, −3.4 %**) |
| Historical (2026-10-28, `+3`, pre-R8) | AAB `68,892,199 B` · SHA-256 `AFAFD398…F0588` · versionCode `3` · same owner cert (`SHA-256 DB:7F:FE:F4…46:85`) | Built from `76da2d7` with `PUBLISH_RELEASE=true`; superseded by the R8 build above |
| Signed APK from the same tree (2026-10-28, `+3`) | `app-release.apk` `27,279,615 B` · SHA-256 `2A0E8E2C…73E423` · versionCode `3` · same cert · used for the emulator screenshot pass | `flutter build apk --release --target-platform android-x64` |
| Screenshot-pass build (2026-11-12, `+4`) | AAB `96,864,213 B` · SHA-256 `9E83C43A…2F0FB5` · APK `98,865,103 B` · SHA-256 `E9FD364B…70BE0` · versionCode `4` · owner cert `DB:7F:FE:…:46:85` · Ed25519 policy key verified inside `base/lib/arm64-v8a/libapp.so` · `zipalign -c -P 16` passes | `tools/build_release.ps1` at `388b50d`; used for the 2026-11-12 emulator screenshot pass |
| Historical (2026-10-24, `+2`) | AAB `68,195,926 B` · SHA-256 `90745181…CB713` · APK `69,497,234 B` · SHA-256 `61C95D0D…B63987` · versionCode `2` | Superseded; never published |
| Keystore | `C:\Users\ASUS\keystores\quran-yahdi-release.jks` (`android/key.properties` is gitignored) | `docs/campaign-ledger.md:877` |

> The `+9` build above is the current verification artifact (size, SHA-256, `jarsigner`, versionCode `9`, 16 KB alignment). It was built from `519c5639` with `PUBLISH_RELEASE=true`, and a second build from the same commit produced the same SHA-256 byte for byte; the arm64 split installed on the Infinix is that artifact. **Rebuild it before upload** if any `lib/`, `assets/`, `android/` or `pubspec.yaml` commit lands. Docs-only commits do not change the artifact. The `+4` row is historical: its AAB was `18,574,730 B` larger than `+3` (`89,355,228` vs `70,780,498 B`) — 12.9 MB of adhan assets, 1.8 MB of raw clips and the normal build delta — after the `keep.xml` fix restored the `res/raw/*_clip.m4a` notification sounds that `shrinkResources` had stripped from the earlier `87,550,694 B` build (`ED1CE05D…222F36`). The tree now ships a single `_clip` (`madinah_ejaz215_x125_clip.m4a`) and `keep.xml` still guards `@raw/*_clip`.

- [x] Package name confirmed against the build script, not the store listing.
- [ ] Confirm the AAB was built after the latest code change (`git log -1` at build time).
- [ ] Keep the keystore + passwords in a password manager and on an offline USB (owner-owed, `docs/campaign-ledger.md:877`).

## 2. Store listing

| Console field | Value / source |
|---|---|
| App name | `docs/store/listing-en.md` (EN) · `docs/store/listing-ar.md` (AR) — title blocks, char-counted |
| Short description | `docs/store/listing-en.md` / `listing-ar.md` — short-description blocks |
| Full description | `docs/store/listing-en.md` / `listing-ar.md` — full-description blocks |
| Support email | `mustafasayed20002@gmail.com` |
| Privacy policy (AR) | https://quranyahdi.pages.dev/privacy/ |
| Privacy policy (EN) | https://quranyahdi.pages.dev/en/privacy/ |
| Category | `Books & Reference` (alternative: `Education`) |
| Tags | Quran, recitations, prayer times, qibla, adhkar, duas, offline, Islamic |
| Contact website (optional) | https://quranyahdi.pages.dev/ |
| Default language | Arabic (`ar`), with the English listing as a second locale (suggestion — owner choice) |

- [x] Both privacy URLs return HTTP 200 (owner-verified).
- [ ] Re-check both URLs *after* the next web deploy, since the pages render `PRIVACY.md` / `PRIVACY.en.md` at build time.

## 3. Declarations

| Declaration | Answer | Note |
|---|---|---|
| App access | **All features available without login** | No credentials to provide to reviewers; no account system exists. |
| Ads | **No ads** | No ads SDK in the dependency set. |
| Content rating questionnaire | **Everyone / PEGI 3 — religious reference content** | Expected outcome; the actual rating is issued by IARC after the questionnaire. No violence, gambling, user-generated content, or purchases. |
| Target audience | **General audience; not child-directed** | Do not opt into the Families / Designed for Families program. |
| News app | **No** | No news content or news-style publishing. |
| Government app | **No** | Not affiliated with any government entity. |
| Health app | **No** | No health features, sensors, or health data. |
| Financial features | **No** | The zakat calculator is informational only: no transactions, no payments, no financial advice, no financial data. |
| Exact alarms | **No Play declaration required** | The manifest declares `SCHEDULE_EXACT_ALARM` (`android/app/src/main/AndroidManifest.xml:9`), a user-granted special access the user enables in system settings. `USE_EXACT_ALARM` is **not** declared. |

- [ ] Enter the declarations above in Play Console (`PLAY-CONSOLE-ONLY` — cannot be set from the repo).
- [ ] Re-read the exact-alarm row before submitting: if a future build adds `USE_EXACT_ALARM`, this answer changes.

## 4. Data safety

Primary source: `docs/store/data-safety-form-answers.md` (permission census + line-by-line answers).

| Section | Answer |
|---|---|
| Does the app collect or share required user data types? | **No** |
| Data shared with third parties | **None** |
| Data stored remotely | **None** — everything stays on device |
| Data encrypted in transit | N/A — nothing is transmitted |
| Deletion | Uninstalling the app deletes all local data; no remote copy exists |
| Account deletion URL | N/A — no accounts |

- [x] Answers already derived from `PRIVACY.md` / `PRIVACY.en.md` and the live manifest census.
- [ ] Paste the answers into the console form (`PLAY-CONSOLE-ONLY`).

## 5. Assets checklist

| Asset | Requirement | Status |
|---|---|---|
| Phone screenshots | 2–8 per type | **11 captured**, 1080×2160, at `docs/store/screenshots/` (`01-home` … `11-settings`) — pick 2–8 and order them by the priority in `listing-en.md` / `listing-ar.md` |
| App icon | 512×512 PNG | `docs/store/app-icon-512.png` — 512×512, resized from `tools/brand/logo_master.png` (2026-11-10, brand refresh) |
| Feature graphic | 1024×500 PNG/JPG | `docs/store/feature-graphic-1024x500.png` — 1024×500, built from the real app icon + Cairo type |
| Tablet screenshots | 7"/10" | **None** — not planned for this submission (optional on Play) |
| Localized screenshot sets | per locale | **None** — one phone set serves both `ar` and `en` |

- [ ] Pick and order the 2–8 screenshots (owner decision; first slot should be `01-home.png`).
- [x] `05-ayah-sheet.png` — re-shot on 2026-11-12 from the signed `1.0.0+4` build as part of the 11-capture set: it shows only the installed pane (translation) with the Siraj text, no dead tafsir tab.
- [x] Land `docs/store/feature-graphic-1024x500.png` before uploading (present, 1024×500).

## 6. Release checklist

- [ ] Build the store artifact with `tools\build_release.ps1 -Target appbundle` — it sets `PUBLISH_RELEASE=true` itself (or set the flag yourself with `-PpublishRelease=true`). Without it the Gradle build stays debug-signed by design; with it and no keystore the build **fails** instead of shipping a debug-signed artifact.
- [ ] Build the bundle: `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab`.
- [ ] Verify the signer before upload: `keytool -printcert -jarfile app-release.aab` on the AAB; expect `CN=Mostafa Sayed, OU=Quran Yahdi, O=Quran Yahdi, L=Cairo, ST=Cairo, C=EG` and `SHA256 DB:7F:FE:…:46:85`. (`jarsigner -verify` reports "not signed in JarInputStream" on these bundles — a known JAR-stream quirk, not an unsigned bundle; the `META-INF/*.RSA` + `keytool` output is the reliable check.) and record the certificate SHA-256.
- [ ] Confirm the versionCode rule: the uploaded code **must exceed every versionCode previously uploaded to any track**. Current build is `1.0.0+9` → versionCode `9`; the locally installed arm64 split is `2009` (base `9` + ABI offset), and `+3`/`+2`/`+1` builds may already sit on a track — **re-check the highest versionCode in Play Console before every upload** and bump `pubspec.yaml` again if `9` is not strictly greater.
- [ ] Upload to an internal/staging track first and install from Play on a real device (smoke: launch, open a surah, play a recitation, prayer times, qibla).
- [ ] Closed testing: new personal developer accounts require **12 testers for 14 continuous days** before production access — **verify the current policy in Play Console** (`PLAY-CONSOLE-ONLY`, rules change).
- [ ] Promote to production and complete the staged rollout.
- [ ] Never commit the keystore or `android/key.properties` (both gitignored).

## 7. Open blockers

All licensing items are `OPEN-FOR-OWNER` — recorded in `docs/store/licensing-matrix.md`, **not resolved here**.

> **Distribution model decided (2026-12-03):** the app ships **free and ad-free**, with no
> IAP or subscriptions (`docs/decisions/2026-12-03-distribution-model.md`). This satisfies
> the non-commercial prong of items 1 and 3; the written redistribution / attribution terms
> below remain open.

| # | Blocker (source: `licensing-matrix.md` → OPEN-FOR-OWNER) | Verified status (2026-12-04) |
|---|---|---|
| 1 | `HafsSmart_08.ttf` + `me_quran.ttf` mushaf font licenses | **AMBER** — HafsSmart EULA permits use/copy/distribute (shipped in-app + attribution); `me_quran` is non-commercial only, and the app is free/ad-free. Owner sign-off remains |
| 2 | quranenc.com text terms for `ara-sirajtafseer` | **AMBER** — republish allowed with attribution, version and no modification. Edition source re-confirmed from the pinned listing (`https://quranenc.com`); attribution + pinned version now ship on the in-app Licenses screen and in `PRIVACY.md`. Owner sign-off remains |
| 3 | Saheeh International `eng-safiurrahmanalm` publisher terms | **AMBER** — Tanzil: non-commercial only; replaced in the app catalog by Pickthall (`eng-mohammedmarmadu`) on 2026-10-24, same Tanzil clause (satisfied while free/ad-free) |
| 4 | The Clear Quran `eng-mustafakhattabg` | **RED** — publisher requires prior written consent for any reproduction |
| 5 | Bukhari EN translator license for `eng-bukhari` | **RED** — no license grant (Muhsin Khan; upstream `source` empty) |
| 6 | Tafsir data provenance for the `spa5k/tafsir_api` packs | **RED** — QF terms require a commercial license for content packages |
| 7 | mp3quran.net terms for streaming/downloading | **AMBER/GREEN** — use/copy allowed with attribution; reciter rights remain |
| 8 | `eng-muslim` (Abdul Hamid Siddiqui) | **RED/UNVERIFIED** — no license grant |

Full quotes and the per-pack verdict: `docs/store/licensing-verification-2026-10-24.md`.

**App catalog:** the six RED packs were withdrawn on 2026-10-24 (catalog v1.2 ships 3
packs: `ara-sirajtafseer`, `eng-mohammedmarmadu` (Pickthall), `ara-bukhari`). **Web:**
`web/src/lib/content-packs.ts` ships only the two licensed translations; the six were
withdrawn there too. The `HafsSmart` EULA + attribution are shipped in-app (Settings →
Licenses & sources).

Play-Console-only items (cannot be completed from the repo):

- Data safety form submission, content rating questionnaire, target-audience selection, and the ads declaration must be entered in the console (`PLAY-CONSOLE-ONLY`).
- Closed-testing policy (testers/days) must be re-read in the console at submission time (`PLAY-CONSOLE-ONLY`).
- The feature graphic is present (`docs/store/feature-graphic-1024x500.png`, 1024×500).
