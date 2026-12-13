# Distribution model - free and ad-free (2026-12-03)

> **Status:** owner decision, standing for the current Android release line (`1.0.0+9`)
> and the `quranyahdi.pages.dev` web companion.
> **Scope:** product distribution terms only. It does not approve a Play upload, a commit,
> or a push, and it does not replace any written permission listed in
> `docs/store/licensing-matrix.md`.

## Decision

The app and its web companion ship **free of charge, with no advertising, no in-app
purchases, no subscriptions, and no paid feature tiers**. No ads SDK is added. The privacy
promise ("no ads, no tracking") stays true.

## Why this is also a licensing decision

Several shipped assets are licensed on non-commercial terms. The free/ad-free model is the
factual condition that keeps them usable:

| Asset | Term that depends on it |
|---|---|
| `me_quran.ttf` | "Free for non commercial use. Other use, contact …" (`licensing-verification-2026-10-24.md` §1) |
| Pickthall `eng-mohammedmarmadu` | Re-sourced 2026-12-13 from Project Gutenberg (public domain: published 1930, translator died 1936); the Tanzil-sourced edition is no longer shipped - see licensing-matrix row 15 (§5 recorded the old basis) |
| `ara-sirajtafseer` | QuranEnc terms include "Inappropriate advertisements must not be included" (§4) |
| Recitation audio (mp3quran) | Free-use grant with attribution (§7) |

## What this decision does NOT clear

It does not substitute for the written redistribution/embedding terms still flagged in the
matrix:

- **HafsSmart + me_quran** (OPEN-FOR-OWNER 1): the EULA/terms ship in-app, but store
  distribution is still the owner's decision; `me_quran` remains non-commercial only.
- **quranenc text** (OPEN-FOR-OWNER 2): attribution + version + no modification must stay;
  written confirmation is still preferred.
- **mp3quran** (OPEN-FOR-OWNER 7): attribution stays; reciter rights remain.
- **`ara-bukhari`**: the provenance note stays; the digital edition is still unverified.

## Review triggers

Any one of these reopens every non-commercial row:

- ads of any kind, sponsored content, or an ads SDK;
- a paid app, IAP, subscription, or paid tier;
- any other commercial monetization of the app or its content.

Before shipping under a trigger, replace the non-commercial assets first (`me_quran`; the Tanzil
Pickthall edition was already replaced on 2026-12-13), then re-run the licensing matrix.

## Enforcement points

- `lib/features/settings/presentation/licenses_screen.dart`, `PRIVACY.md`, and
  `PRIVACY.en.md` keep the attribution text.
- `docs/store/play-console-setup.md` §7 records this decision; the Play listing stays
  **Free**.
- No ads dependency is added to `pubspec.yaml`; a change that adds one must link back to
  this decision.
