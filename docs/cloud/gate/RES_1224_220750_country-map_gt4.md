# Result 1224_220750_country-map_gt4 (final)
- branch: claude/prod-ui-country-map; run on b29f773c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 2 not green; SCRIPT ERROR 0

**No suite of the name test_l10n is in the tree; its two l10n suites run instead: test_l10n_runtime_leak_audit and test_l10n_locale_pack_override.** WJ11 of test_wild_places_journey is a known red of the trunk (GT7, 24 Dec 18:11 UTC).

**test_controls_remap_journey J8 (both rows) is not this branch's:** it is the join of claude/pc-country-pt3 (bff5aa4f), green on both its parents; GT6 has traced it (the focus lands on Default beside Jump's pad button), see the hub's line of 22:03 UTC. Everything else on this list is green but WJ11, the trunk's.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 133 | 2.4 | 0 | - | b29f773c |
| test_l10n_runtime_leak_audit | - | PASS | 49 | 2.4 | 0 | - | b29f773c |
| test_l10n_locale_pack_override | - | PASS | 39 | 2.4 | 0 | - | b29f773c |
| test_pages_ahead | - | PASS | 185 | 3.7 | 0 | 371 | b29f773c |
| test_rumours_journey | - | PASS | 252 | 3.9 | 0 | 371 | b29f773c |
| test_wild_places_journey | - | RED (exit 1) | 240 | 4.0 | 0 | 371 | b29f773c |
| test_controls_remap_journey | - | RED (exit 2) | 192 | 3.8 | 0 | 371 | b29f773c |

test_wild_places_journey, the failing lines:
```
FAIL WJ11 at the den: scout it, drive the pack off, and the roads are quiet of it  [[] |  | ]
WILD PLACES JOURNEY: 12/13 passed
```

test_controls_remap_journey, the failing lines:
```
  FAIL: J8 by pad on the pause menu's page: Jump's pad button takes Y (Swap with the stance cycle) (reached false, swap focus false, jump JOY_BUTTON_A, focus Reset_jump, msg 'Jump / Mantle is already as at first.')
  FAIL: J8 in the world pad Y jumps (false); pad A no longer does (true)
CONTROLS_REMAP_JOURNEY_SUMMARY: passed=30 failed=2
```
