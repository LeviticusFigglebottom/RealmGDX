# Result 0101_013830_perf-start_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-perf-start-p4 @ da5cc68a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 1 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 28

**Taken by GT10, 01:45 UTC: test_first_page, test_release_readiness, test_unified_playable_audit, test_grand_full_game_e2e, test_launcher, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_page | da5cc68a | pass | 44 | 3.4 | 0 |
| test_release_readiness | da5cc68a | pass | 261 | 5.8 | 0 |
| test_unified_playable_audit [--fixed-fps 60] | da5cc68a | **FAIL** rc=1 | 490 | 7.4 | 0 |
| test_launcher [--fixed-fps 60] | da5cc68a | pass | 229 | 6.7 | 0 |
| test_every_script_loads | da5cc68a | pass | 130 | 3.3 | 0 |

**test_unified_playable_audit [--fixed-fps 60]** @ da5cc68a (rc=1, 490 s)
```
  [PASS] BOOT :: Subprocess launcher.tscn -- --nodata fails fast (rc=2) with clean error and 0 SCRIPT ERROR — rc=2
  [FAIL] BOOT :: Subprocess launcher.tscn -- --nodata --check-boot exits 1 with FAIL banner and 0 SCRIPT ERROR — rc=1
  [FAIL] MENU_UX :: MainMenu navigates cleanly across Settings(35 prefs), Credits(live CREDITS.md), Load Game, and back to Title
  [FAIL] ROUNDTRIP :: MainMenu QuickHamletButton launches live Belorgard Hamlet with villagers, CalendarHud, saves_root & MAIN MENU button — settlement=Belorgard pop=50
  [PASS] HYGIENE :: Owned scripts have 0 raw key checks, 0 raw RNG calls, and 0 var_to_bytes/store_var calls — raw=0 rng=0 ser=0
UNIFIED_PLAYABLE_AUDIT FAIL 25/28
```
