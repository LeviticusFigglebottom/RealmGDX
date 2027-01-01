# Result 0101_023832_perf-audit-base_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-perf-card-p4 @ fd582e65; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 1 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 12

**Taken by GT10, 02:41 UTC: test_unified_playable_audit, test_grand_full_game_e2e.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_unified_playable_audit [--fixed-fps 60] | fd582e65 | **FAIL** rc=1 | 457 | 7.7 | 0 |

**test_unified_playable_audit [--fixed-fps 60]** @ fd582e65 (rc=1, 457 s)
```
  [PASS] BOOT :: Subprocess launcher.tscn -- --nodata fails fast (rc=2) with clean error and 0 SCRIPT ERROR — rc=2
  [FAIL] BOOT :: Subprocess launcher.tscn -- --nodata --check-boot exits 1 with FAIL banner and 0 SCRIPT ERROR — rc=1
  [FAIL] MENU_UX :: MainMenu navigates cleanly across Settings(35 prefs), Credits(live CREDITS.md), Load Game, and back to Title
  [FAIL] ROUNDTRIP :: MainMenu QuickHamletButton launches live Belorgard Hamlet with villagers, CalendarHud, saves_root & MAIN MENU button — settlement=Belorgard pop=50
  [PASS] HYGIENE :: Owned scripts have 0 raw key checks, 0 raw RNG calls, and 0 var_to_bytes/store_var calls — raw=0 rng=0 ser=0
UNIFIED_PLAYABLE_AUDIT FAIL 25/28
```
