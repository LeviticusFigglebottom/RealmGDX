# Result 0101_023832_perf-audit-base_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-perf-card-p4 @ fd582e65; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 30

**Taken by GT10, 02:41 UTC: test_unified_playable_audit, test_grand_full_game_e2e.** What is not named here is free.
test_grand_full_game_e2e: the same six rows (G02, G23, G29, G30, G34, G35) are red on the base fd582e65f4: not this branch's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_unified_playable_audit [--fixed-fps 60] | fd582e65 | **FAIL** rc=1 | 457 | 7.7 | 0 |
| test_grand_full_game_e2e | fd582e65 | **FAIL** rc=1 | 385 | 7.3 | 0 |

**test_unified_playable_audit [--fixed-fps 60]** @ fd582e65 (rc=1, 457 s)
```
  [PASS] BOOT :: Subprocess launcher.tscn -- --nodata fails fast (rc=2) with clean error and 0 SCRIPT ERROR — rc=2
  [FAIL] BOOT :: Subprocess launcher.tscn -- --nodata --check-boot exits 1 with FAIL banner and 0 SCRIPT ERROR — rc=1
  [FAIL] MENU_UX :: MainMenu navigates cleanly across Settings(35 prefs), Credits(live CREDITS.md), Load Game, and back to Title
  [FAIL] ROUNDTRIP :: MainMenu QuickHamletButton launches live Belorgard Hamlet with villagers, CalendarHud, saves_root & MAIN MENU button — settlement=Belorgard pop=50
  [PASS] HYGIENE :: Owned scripts have 0 raw key checks, 0 raw RNG calls, and 0 var_to_bytes/store_var calls — raw=0 rng=0 ser=0
UNIFIED_PLAYABLE_AUDIT FAIL 25/28
```

**test_grand_full_game_e2e** @ fd582e65 (rc=1, 385 s)
```
  [FAIL] [G02] MainMenu 3-Theme Wizard (Fantasy / Prehistoric / Steampunk), Victorian Brass skin & upright layout -- themes=["fantasy", "prehistoric", "steampunk"] ground=#181512 hashes_distinct=true
  [FAIL] [G23] PostM14Session + Steampunk Pack #3 (3 themes, their ops, live steam torque) + M13 Depth (2P isolated) -- themes=3 ops=51 torque=113166 tax_err=0
  [FAIL] [G29] Wave 5 ValleyPillarHub: 5 Waystones on grounded standing stones in the default LivingValley dispatch canonical `interact` -> NoticeFeed + Codex -- waystones=5 grounded=true interact=false s1_clean=true
  [FAIL] [G30] Wave 5 CalendarSeasonHud (G-48): zero-overlap, 4-season/storm/Blood-Moon sync & Pause/PhotoMode hiding -- overlap_ok=false seasons=["Spring", "Summer", "Autumn", "Winter"] modal_ok=true
  [FAIL] [G34] G-32 Onboarding & Inn Polish: 5-preset OpeningArrivalDirector, 2P isolation, lossless $i64 & Marta portrait cam -- presets=false iso=true i64=true inn_cam=2.25m orphans=0 inn=false (dark true/true hearth true well true thatch true facing true wall true head 0.05 tie true) line=Hold up, stranger — I know that face. A hundred and twenty c
  [FAIL] [G35] Windows Release Readiness: export_presets.cfg (x86_64), 7/7 scenes, DataRoot (46 prefs, every action) & bootable launcher.tscn -- main=res://scenes/launcher.tscn preset=true scenes=7/7 boot=true orphans=0
```
