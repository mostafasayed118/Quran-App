# Content Licenses & Attribution Matrix (v1.0.0)

> Rule of this document: **EVIDENCE OR FLAG**. A license is stated only where it can be
> quoted (bundled file or fetched upstream document, date-pinned). Anything not quotable
> goes to `## OPEN-FOR-OWNER` at the bottom — never an invented license.
> Two classes matter: **BUNDLED** assets ship inside the store artifact;
> **DOWNLOAD-PACKS** are fetched on demand from pinned CDNs at runtime (not in the APK).
> Owner decision needed wherever the table says `FLAG → OPEN-FOR-OWNER <n>`.

Last updated: 2026-12-04 (editions metadata re-fetched live for the two AMBER provenance rows; in-app Siraj attribution now names the pinned version; the shipped catalog is the 3-pack shape: two translation packs + one Arabic hadith pack; the web ships only the two licensed translation packs, not the hadith pack)

> **Distribution model (owner decision 2026-12-03):** the app and the web companion ship
> **free and ad-free**, with no IAP or subscriptions — see
> `docs/decisions/2026-12-03-distribution-model.md`. This satisfies the non-commercial
> prong of row 2 and of the shipped Pickthall edition (OPEN-FOR-OWNER 3); it does **not**
> replace the written redistribution / embedding terms that are still flagged.

## The matrix

| # | Asset | Class | Source | License | Verification method | Risk |
|---|---|---|---|---|---|---|
| 1 | Quran text, Uthmani + Imlaei (114 surahs / 6,236 ayahs) — `assets/db/quran.sqlite` | BUNDLED | Legacy repo bundle, rebuilt in W1a via `tools/build_quran_db.dart` from repo-tracked `assets/json/hafs_smart_v8.json` (campaign ledger W1a) | Classical religious scripture text — public domain by its nature; this document does not assert any digitization copyright claim | Ledger W1a independent sqlite probe (114/6236) | Font licenses are SEPARATE (see 2) — flagged there |
| 2 | Mushaf typefaces `HafsSmart_08.ttf`, `me_quran.ttf` | BUNDLED | Quran typography publishers (upgrade source not tracked in-repo) | Written terms **are bundled**: `assets/licenses/HafsSmart-EULA.txt` and `assets/licenses/me_quran-terms.txt`, shipped in-app via `licenses_screen.dart`. Whether those terms permit the intended store distribution is still an owner decision (→ OPEN-FOR-OWNER 1). | Both licence files present in `assets/licenses/` and surfaced in the Licences screen; `Cairo-OFL.txt` remains in `assets/fonts/` for row 3 | **FLAG → OPEN-FOR-OWNER 1** (decision on distribution terms, not on file presence) |
| 3 | Cairo Regular/Bold | BUNDLED | Cairo Project — `assets/fonts/Cairo-OFL.txt:1`: "Copyright 2009 The Cairo Project Authors (https://github.com/Gue3bara/Cairo)" ; `:3`: "licensed under the SIL Open Font License, Version 1.1" | SIL OFL 1.1 — full text bundled as an app asset (required by the license) | OFL file in-repo + UX-FIX 2 ledger (Statics derived from upstream variable font via the OFL-sanctioned `fontTools.varLib.instancer` path) | None |
| 4 | Translation `ara-sirajtafseer` — المختصر في التفسير | DOWNLOAD-PACK | fawazahmed0/quran-api pinned `@1`; editions entry: `"author": "Siraj Tafseer", "source": "https://quranenc.com"` | quran-api REPO is Unlicense ("This is free and unencumbered software released into the public domain.", LICENSE fetched 2026-10-17); the TEXT's own terms live on quranenc.com — not re-quotable here | editions.json (branch `1`) fetched 2026-10-17 and re-fetched 2026-12-04 (`author: Siraj Tafseer`, `source: https://quranenc.com`, **no version field upstream** → the version we name is our pinned commit `47ca096b…`, shown in-app on the Licenses screen and in `PRIVACY.md`); fixture note `test/fixtures/ATTRIBUTION.md:16` | **FLAG → OPEN-FOR-OWNER 2** (owner confirmation of the quranenc terms; attribution + version + no-modification are now satisfied in-repo) |
| 5 | Translation `eng-safiurrahmanalm` — Saheeh International | DOWNLOAD-PACK | editions entry: `"author": "Safi Ur Rahman Al Mubarakpuri", "source": "http://tanzil.net"` | Not quotable from the listing (no license field); the translation historically carries publisher usage restrictions | editions.json fetched 2026-10-17 | **WITHDRAWN 2026-10-24** — not in `library_catalog.json` v1.2, kept for history. **FLAG → OPEN-FOR-OWNER 3** (verify publisher terms; PD fallback listed) |
| 6 | Translation `eng-mustafakhattabg` — The Clear Quran | DOWNLOAD-PACK | editions entry: `"author": "Mustafa Khattab God Edition", "source": ""` (**empty**) | **No license evidence obtainable from the listing**; the edition is widely documented as CC BY-NC-ND 4.0 — attribution required, **no derivatives, NON-COMMERCIAL** — but that claim is not quotable from the upstream listing and is NOT asserted here as verified | editions.json fetched 2026-10-17 (empty `source`) | **WITHDRAWN 2026-10-24** — not in `library_catalog.json` v1.2, kept for history. **FLAG → OPEN-FOR-OWNER 4** (highest-risk row: NC/ND terms would be incompatible with a paid/ads-integrated store distribution; PD fallback listed) |
| 7 | Hadith packs `ara-bukhari`, `eng-bukhari`, `eng-muslim` | DOWNLOAD-PACK | fawazahmed0/hadith-api pinned `@1` (catalog `library_catalog.json`); References.md (branch `1`, fetched 2026-10-17) cites `https://sunnah.com/` and `http://forhuman.free.fr/hadith/muslim/`; `test/fixtures/ATTRIBUTION.md:20-22`: "Sahih Muslim, English, Abdul Hamid Siddiqui translation — public domain per sunnah.com sources" | hadith-api repo Unlicense (GitHub API: `license=Unlicense`, branch `1`); classical hadith compilations public domain; the eng-muslim translation documented as public domain (fixture-cited) | References.md + GitHub API + ATTRIBUTION.md, all fetched 2026-10-17; editions metadata re-fetched 2026-12-04 confirms `ara-bukhari` = `"author": "Unknown", "source": ""` (no upstream provenance) | `eng-bukhari` + `eng-muslim` **WITHDRAWN 2026-10-24** — not in `library_catalog.json` v1.2 (only `ara-bukhari` remains shipped); kept for history. Bukhari EN translator license not traced per-edition → **FLAG → OPEN-FOR-OWNER 5** (light) |
| 8 | Tafsir packs `ar-tafsir-muyassar`, `ar-tafsir-al-jalalayn`, `en-tafisr-ibn-kathir` | DOWNLOAD-PACK | spa5k/tafsir_api pinned `@v1.2.2` (catalog URLTemplates, 114 files each); README sources the DATA to quran.com / qul.tarteel.ai via its source table | spa5k/tafsir_api REPO is MIT ("MIT License / Copyright (c) 2023 Spark / Permission is hereby granted, free of charge…" — LICENSE fetched 2026-10-17); the DATA's redistribution terms come from the upstream sources, not the MIT repo | GitHub LICENSE + README fetched 2026-10-17 | **WITHDRAWN 2026-10-24** — no tafsir-kind pack is in `library_catalog.json` v1.2, kept for history. **FLAG → OPEN-FOR-OWNER 6** (MIT covers the API repo; original publishers' policies — e.g. the King Fahd Complex for al-Muyassar — not quotable here) |
| 9 | Adhkar, duas, ruqyah, 99-names datasets — `assets/data/*.json` | BUNDLED | Classical compilations (Tirmidhi-ordering 99 names per ledger W4) | Classical public-domain religious texts compiled in-repo | `PRIVACY.md` / `PRIVACY.en.md` §"المحتوى ومصادره المفتوحة" / "Content and open-source attributions", the "الأذكار والأدعية والرقية" / "Adhkar, duas, and ruqyah" bullet: "compilations gathered from classical public collections, bundled offline" (wording already owner-ratified in REL-1) | None |
| 10 | `assets/data/cities.json` (156 cities) | BUNDLED | In-repo authored dataset (W3) | App-owned content | Ledger W3 probe (156/0-bad) | None |
| 11 | Recitation audio | CDN ONLY — nothing bundled | mp3quran.net free service (endpoint `lib/features/recitation/data/reciter_repository.dart`, `recitersApiEndpoint`) | Rights to recitations belong to the reciters/their owners (`PRIVACY.md` / `PRIVACY.en.md` §"المحتوى ومصادره المفتوحة" / "Content and open-source attributions", the "التلاوات الصوتية" / "Recitations" bullet) | Upstream attribution noted in PRIVACY.md; app streams/downloads only | **FLAG → OPEN-FOR-OWNER 7** (confirm mp3quran terms for listing) |
| 12 | App icon & branding (`assets/icons/`), code | BUNDLED | In-repo authored (owner) | App-owned | n/a | None |
| 13 | Surah metadata cache `tools/chapters_cache.json` (quran.com v4) | REPO-ONLY (build tooling input; NOT in APK) | quran.com v4 API, fetched 2026-10-15 (W1a) | Factual metadata (names/counts); used once to build the shipped sqlite | Ledger W1a | None (not distributed in the artifact) |
| 14 | Display typeface Amiri Regular/Bold | BUNDLED | The Amiri Project — `assets/fonts/Amiri-OFL.txt:1`: "Copyright 2010-2022 The Amiri Project Authors (https://github.com/aliftype/amiri)" ; `:3`: "licensed under the SIL Open Font License, Version 1.1" | SIL OFL 1.1 — full text bundled as an app asset (required by the license) | OFL file in-repo + surfaced in `licenses_screen.dart`; ledger 2026-12-02 (W1) | None |

## Ceiling verification quotes (for quick store review)

- `assets/fonts/Cairo-OFL.txt:3` — "This Font Software is licensed under the SIL Open
  Font License, Version 1.1." (full OFL text ships with the app asset).
- fawazahmed0/quran-api `LICENSE` (fetched 2026-10-17) — "This is free and unencumbered
  software released into the public domain."
- spa5k/tafsir_api `LICENSE` (fetched 2026-10-17) — "MIT License", "Copyright (c) 2023
  Spark".
- fawazahmed0/quran-api `References.md` (branch `1`, fetched 2026-10-17) —
  "- https://quranenc.com/en/home#transes" (translation-content provenance).

## OPEN-FOR-OWNER

> **Verified 2026-10-24:** primary-source quotes and a per-pack verdict are in
> `docs/store/licensing-verification-2026-10-24.md`. Six then-shipped packs were
> RED/UNVERIFIED (`eng-mustafakhattabg`, `eng-bukhari`, `eng-muslim`,
> `ar-tafsir-muyassar`, `ar-tafsir-al-jalalayn`, `en-tafisr-ibn-kathir`) and were
> withdrawn on 2026-10-24; the two fonts have embedded terms that must ship with the app. **Decision executed for the app catalog:** the six packs were
> withdrawn on 2026-10-24 (catalog v1.2 ships 3 packs). The web catalog
> (`web/src/lib/content-packs.ts`) ships only the two licensed translations; the six are
> withdrawn there too. The font EULA/terms and the content sources are shipped in-app
> (Settings → Licenses & sources).

1. **HafsSmart + me_quran font licenses** — bundle a written license/redistribution
   statement for both TTFs before store submission (the "الخطوط" / "Fonts" bullet of
   §"المحتوى ومصادره المفتوحة" / "Content and open-source attributions" already promises
   that the EULA ships with the app). Nothing else in-repo can stand in for it.
2. **quranenc text terms (ara-sirajtafseer)** — confirm the quranenc.com (مركز تفسير)
   terms for redistribution inside an app download-pack; attribution is expected.
3. **Saheeh International (eng-safiurrahmanalm)** — verify the publisher's usage terms.
   The app catalog switched the shipped translation to `eng-mohammedmarmadu` (Pickthall)
   on 2026-10-24; it carries the same Tanzil non-commercial clause.
   If restrictive, suggested freely-licensed alternatives available in the SAME editions
   listing (source `http://tanzil.net`, public-domain works): `eng-mohammedmarmadu`
   (Pickthall), `eng-abdullahyusufal` (Abdullah Yusuf Ali).
4. **The Clear Quran (eng-mustafakhattabg)** — the editions listing carries an EMPTY
   `source` field; verify the license at the publisher before keeping the pack
   (the CC BY-NC-ND claim was unverified; the publisher's copyright page requires prior
   written consent — see the verification doc). Same PD alternatives as 3 apply.
5. **Bukhari EN translator** — trace the per-edition translator license for
   `eng-bukhari` (the repo/tooling is Unlicense; per-translation terms untraced).
6. **Tafsir data provenance** — MIT covers the spa5k repo only; confirm the original
   publisher policies (e.g. King Fahd Complex for al-Muyassar) for runtime redistribution.
7. **mp3quran audio** — confirm mp3quran.net's terms for streaming/downloading recitation
   audio inside a store-listed app; recitation rights remain the reciters'.
8. **`eng-muslim` translation (Abdul Hamid Siddiqui)** — **WITHDRAWN 2026-10-24**
   (not in catalog v1.2); upstream metadata has no license/source. Kept here so the
   pack is not re-added without a licence.
