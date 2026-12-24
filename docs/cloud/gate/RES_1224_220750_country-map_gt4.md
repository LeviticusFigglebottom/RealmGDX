# Result 1224_220750_country-map_gt4 (part, 23:04 UTC, 2 to come)
- branch: claude/prod-ui-country-map; run on b29f773c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 0 not green; SCRIPT ERROR 0

**No suite of the name test_l10n is in the tree; its two l10n suites run instead: test_l10n_runtime_leak_audit and test_l10n_locale_pack_override.** WJ11 of test_wild_places_journey is a known red of the trunk (GT7, 24 Dec 18:11 UTC).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 133 | 2.4 | 0 | - | b29f773c |
| test_l10n_runtime_leak_audit | - | PASS | 49 | 2.4 | 0 | - | b29f773c |
| test_l10n_locale_pack_override | - | PASS | 39 | 2.4 | 0 | - | b29f773c |
| test_pages_ahead | - | PASS | 185 | 3.7 | 0 | 371 | b29f773c |
| test_rumours_journey | - | PASS | 252 | 3.9 | 0 | 371 | b29f773c |

To come: test_wild_places_journey, test_controls_remap_journey
