# G0 physical device capture manifest - 2026-12-15

Device: Infinix X6882, serial 13372704AR007777, display 1080x2460 at density 480.
Build: release APK built from main head 3d40682861d1cddd3ad3601431957fe08981fa54
and installed with `adb install -r`. Deviation: the plain release versionCode 9
failed with INSTALL_FAILED_VERSION_DOWNGRADE against the installed 2009 build, so
the APK was rebuilt with `--build-number=2010` as sideload metadata only; the code
in the build is unchanged main-head code. Release signing uses the owner
keystore (`android/key.properties` present on this machine).
Method: device-side `screencap` plus `adb pull`; wake by keyevent 224 only; no
emulator used. Dark captures taken after `cmd uimode night yes`; expanded captures
taken at a `wm size 2600x2900` override (866 dp wide at density 480, above the
840 dp expanded breakpoint); textScale captures taken at system font_scale 2.0.
All overrides were restored afterwards (`wm size reset`, font_scale 1.0,
night no) and verified on device.

Verdicts use the MP16 meaning: MATCH means the designed structure and content
intent are present on device, never pixel parity.

| Capture | Q row | Verdict | Evidence |
|---|---|---|---|
| q01-splash-light-1.png | Q01 | MATCH | Splash brand frame renders before home in light mode. |
| q01-splash-dark-1.png | Q01 | MATCH | Same splash brand frame renders in dark mode. |
| q04-surah-index-light.png | Q04 | MATCH | Surah index list with search field renders in light mode. |
| q04-surah-index-dark.png | Q04 | MATCH | Surah index list with search field renders in dark mode. |
| q05-juz-index-light.png | Q05 | MATCH | Juz index list renders in light mode. |
| q05-juz-index-dark.png | Q05 | MATCH | Juz index list renders in dark mode. |
| q06-reader-verse-light.png | Q06 | MATCH | Verse-card reader renders Al-Fatiha cards in light mode. |
| q06-reader-verse-dark.png | Q06 | MATCH | Verse-card reader renders Al-Fatiha cards in dark mode. |
| q07-reader-mushaf-light.png | Q07 | MATCH | Mushaf page mode renders the Al-Fatiha page flow in light mode. |
| q07-reader-mushaf-dark.png | Q07 | MATCH | Mushaf page mode renders the Al-Fatiha page flow in dark mode. |
| q21-prayer-times-light.png | Q21 | MATCH | Prayer times screen with next-prayer summary renders in light mode. |
| q21-prayer-times-dark.png | Q21 | MATCH | Prayer times screen with next-prayer summary renders in dark mode. |
| q23-prayer-settings-light.png | Q23 | MATCH | Calculation-method and Asr-school settings list renders in light mode. |
| q23-prayer-settings-dark.png | Q23 | MATCH | Calculation-method and Asr-school settings list renders in dark mode. |
| q38-settings-light.png | Q38 | MATCH | Settings list (language, appearance, reminders) renders in light mode. |
| q38-settings-dark.png | Q38 | MATCH | Settings list renders in dark mode; appearance follows system. |
| q41-licenses-light.png | Q41 | MATCH | Licenses and sources list renders in light mode. |
| q41-licenses-dark.png | Q41 | MATCH | Licenses and sources list renders in dark mode. |
| q43-feel-picker-light.png | Q43 | MATCH | Feeling picker grid renders in light mode. |
| q43-feel-picker-dark.png | Q43 | MATCH | Feeling picker grid renders in dark mode. |
| q44-feeling-verses-light.png | Q44 | MATCH | Feeling verses list renders for the picked feeling in light mode. |
| q44-feeling-verses-dark.png | Q44 | MATCH | Feeling verses list renders for the picked feeling in dark mode. |
| q46-saved-verses-light.png | Q46 | MATCH | Saved verses screen renders its empty state (0 saved verses on device). |
| q46-saved-verses-dark.png | Q46 | MATCH | Saved verses screen renders its empty state in dark mode. |
| p007-workspace-expanded-dark.png | P-007 | MATCH | Quran workspace mounts two panes at 866 dp: master tabs plus empty reader prompt. |
| p007-workspace-reader-expanded-dark.png | P-007 | MATCH | Selecting Al-Fatiha loads the reader pane beside the master pane. |
| p007-home-expanded-dark.png | P-007 | MATCH | Home renders with the navigation rail at expanded width, no overflow. |
| p007-home-textscale20-dark.png | P-007 | MATCH | At font_scale 2.0 home text wraps to two lines; no overflow stripes visible. |
| p007-reader-textscale20-dark.png | P-007 | MATCH | At font_scale 2.0 the reader chrome scales and verse cards show no overflow. |
| home-prechange-light.png | Q03 | DRIFT | Pre-G1 home: curated top block present, service grid not yet restyled to design hierarchy. |

Count: 30 captures. MATCH rows re-verified on device: 12 of 12 (Q01, Q04, Q05,
Q06, Q07, Q21, Q23, Q38, Q41, Q43, Q44, Q46), each in light and dark. Q46 was
captured in its on-device empty state because no verses were saved; no on-device
data was mutated to stage content. P-007 expanded and textScale 2.0 checks pass
with the notes above; the reader verse glyph size follows reader display
settings rather than the system font scale, which is by design.
