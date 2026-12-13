# Licensing signoff - 2026-12-13

Companion to `docs/store/licensing-matrix.md` (15 rows, revised 2026-12-13).
Branch: `fix/quran-licensing-zero-ambiguity-2026-12-13`, draft PR to main, no merge yet.

**Unsigned residual risks block store upload.** The owner signs by ticking each
checkbox and writing the acceptance date on its line. This file does not replace the
2026-12-05 signoff (`docs/store/licensing-signoff-2026-12-05.md`), which is untouched.

## Font verdict summary (matrix row 2, evidence quoted there)

- HafsSmart (`assets/licenses/HafsSmart-EULA.txt` lines 7 and 9, read in full
  2026-12-13): **PERMITS** free store distribution of the unmodified font in this free
  app (Use/Copy/Distribute granted free of cost; no-sale or modification conditions
  both hold). Font kept, no replacement, no codepoint probe needed.
- me_quran (`assets/licenses/me_quran-terms.txt` line 3, read in full 2026-12-13):
  **PERMITS** non-commercial use; the app is free and ad-free with no IAP
  (distribution decision 2026-12-03), verified again 2026-12-13. Font kept.
  Any future monetization (ads, paid app, IAP, subscription) reopens both verdicts.

## Residual risks - owner acceptance

- [ ] **R1 - Siraj version currency (matrix row 4, QuranEnc condition 6).**
  The shipped pack is pinned at quran-api commit `47ca096b...` (sync commit dated
  2026-09-12). Whether QuranEnc has since issued a newer version of this text could
  not be established from the pages fetched 2026-12-13.
  Owner action: before store upload, recheck the current version at
  https://quranenc.com/en/home (terms modal) and, if newer, repin with
  `dart run tools/pin_library_packs.dart` after updating the catalog URL.
  Accepted: __________  Date: __________
- [ ] **R2 - Siraj notify duty (matrix row 4, QuranEnc condition 5).**
  If a note on the Siraj translation is ever issued, QuranEnc.com must be notified.
  No notes exist as of 2026-12-13.
  Owner action: notify QuranEnc.com of any future note on this translation.
  Accepted: __________  Date: __________
- [ ] **R3 - Recitation audio terms and hosting (matrix row 11).**
  No written terms/license text was found at https://mp3quran.net/eng/api or
  https://mp3quran.net/eng/about (fetched 2026-12-13; /agreement, /eng/agreement and
  /terms return 404). Playback also depends on mp3quran.net continuing to host the
  audio the app streams and downloads; recitation rights remain with the reciters.
  Owner action: accept CDN-only streaming with attribution as-is, and recheck the
  two URLs above before store upload.
  Accepted: __________  Date: __________
- [ ] **R4 - ara-bukhari digital provenance (matrix row 7).**
  The classical Arabic text is public domain, but the upstream record for the shipped
  digital edition is `author: "Unknown", source: ""` (hadith-api editions.json at the
  pinned commit, re-fetched 2026-12-13). The unknown link is documented in the matrix,
  not invented. Download-pack only; nothing new is bundled.
  Owner action: accept the PD basis with the unknown digital-edition link, or
  re-source the pack from a documented edition before upload.
  Accepted: __________  Date: __________
- [ ] **R5 - Pickthall copy lineage (matrix row 15).**
  The replacement edition was extracted 2026-12-13 from Project Gutenberg eBook
  #16955. PG states the underlying file's "origins we don't know" (re-proofed against
  paper copies). The public-domain basis therefore rests on the dated facts
  (published 1930; translator died 19 May 1936), not on PG copy lineage. 71 ayahs
  differ in wording from the previous Tanzil-sourced pack (listed in matrix row 15).
  Owner action: accept the PD basis and the listed edition-variance wording.
  Accepted: __________  Date: __________
