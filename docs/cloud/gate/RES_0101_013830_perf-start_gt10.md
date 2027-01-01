# Result 0101_013830_perf-start_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-perf-start-p4 @ da5cc68a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 2 red at the first run, 1 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 46

**Taken by GT10, 01:45 UTC: test_first_page, test_release_readiness, test_unified_playable_audit, test_grand_full_game_e2e, test_launcher, test_every_script_loads.** What is not named here is free.
test_launcher and test_every_script_loads go on with 3baf074f71 (0101_025359_perf-start2). The same two long suites run on the base fd582e65f4 in RES_0101_023832_perf-audit-base_gt10.md.
test_unified_playable_audit (BOOT, MENU_UX, ROUNDTRIP): the same three rows are red on the base fd582e65f4: not this branch's.
test_grand_full_game_e2e: the same six rows (G02, G23, G29, G30, G34, G35) are red on the base fd582e65f4: not this branch's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_page | da5cc68a | pass | 44 | 3.4 | 0 |
| test_release_readiness | da5cc68a | pass | 261 | 5.8 | 0 |
| test_unified_playable_audit [--fixed-fps 60] | da5cc68a | **FAIL** rc=1 | 490 | 7.4 | 0 |
| test_grand_full_game_e2e | da5cc68a | **FAIL** rc=1 | 415 | 7.2 | 0 |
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

**test_grand_full_game_e2e** @ da5cc68a (rc=1, 415 s)
```
  [FAIL] [G02] MainMenu 3-Theme Wizard (Fantasy / Prehistoric / Steampunk), Victorian Brass skin & upright layout -- themes=["fantasy", "prehistoric", "steampunk"] ground=#181512 hashes_distinct=true
  [FAIL] [G23] PostM14Session + Steampunk Pack #3 (3 themes, their ops, live steam torque) + M13 Depth (2P isolated) -- themes=3 ops=51 torque=113166 tax_err=0
  [FAIL] [G29] Wave 5 ValleyPillarHub: 5 Waystones on grounded standing stones in the default LivingValley dispatch canonical `interact` -> NoticeFeed + Codex -- waystones=5 grounded=true interact=false s1_clean=true
  [FAIL] [G30] Wave 5 CalendarSeasonHud (G-48): zero-overlap, 4-season/storm/Blood-Moon sync & Pause/PhotoMode hiding -- overlap_ok=false seasons=["Spring", "Summer", "Autumn", "Winter"] modal_ok=true
  [FAIL] [G34] G-32 Onboarding & Inn Polish: 5-preset OpeningArrivalDirector, 2P isolation, lossless $i64 & Marta portrait cam -- presets=false iso=true i64=true inn_cam=2.25m orphans=0 inn=false (dark true/true hearth true well true thatch true facing true wall true head 0.04 tie true) line=Hold up, stranger — I know that face. A hundred and twenty c
  [FAIL] [G35] Windows Release Readiness: export_presets.cfg (x86_64), 7/7 scenes, DataRoot (46 prefs, every action) & bootable launcher.tscn -- main=res://scenes/first_page.tscn preset=true scenes=7/7 boot=true orphans=0
```
