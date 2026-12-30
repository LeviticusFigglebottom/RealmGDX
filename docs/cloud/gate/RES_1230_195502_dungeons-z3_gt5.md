# Result 1230_195502_dungeons-z3_gt5 (final, 20:22 UTC, by GT5; 11 of 11)
- taken by GT5, 2026-12-30 19:56 UTC
- (Whether the roost of a real New Journey has the same fault is not looked at.)
- **RED, NEW, small, and not the barrow: test_valley_site_dungeon_mount SM1, 11 of 12.** Slot 11 of this test's own world (seed 1, but not laid out as the New Journey of seed 1, where site_11 is the barrow) is the great dragon's roost now (sinkhole, kind dragon_roost, delve, 3 levels, seed 95128562). Its first level has ONE walk fault: `UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)`: the set piece of room L0R04 cannot be walked up to. All six rooms of the level are reached, levels 1 and 2 have no fault, so he can go through. On 38f78855 and 86ae5988 all 12 were green, with another dungeon at slot 11.
- **The barrow stands:** in this test's world at slot 7, made_bearers_fire_1, kind barrow, walk ok; preset_check finds 0 faults. The eight other suites taken here, and the list guard, are green; SM8 too.
- The two rows _why_slot_11 and _why_slot_11b are my probe (a copy that lists the faults and stops), no verdicts; the first did not load by my own mistake.
- branch: claude/prod-dungeons-r29-z @ 373f2e84; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_country_rumours | PASS | 169 | 4.7 | 0 | 1 |
| test_valley_site_dungeon_mount | **red** (exit 1) | 347 | 6.6 | 0 | 3 |
| test_howe_rumour | PASS | 46 | 3.3 | 0 | 0 |
| test_wild_monsters | PASS | 90 | 3.3 | 0 | 0 |
| test_creature_model_turns | PASS | 67 | 3.3 | 0 | 0 |
| test_db_bosses_unit | PASS | 75 | 3.3 | 0 | 0 |
| test_lord_bodies | PASS | 157 | 3.4 | 0 | 0 |
| test_db_lord_ship | PASS | 127 | 4.1 | 0 | 0 |
| test_valley_site_dungeon_mount_why_slot_11 | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_life_dungeon_defeat | PASS | 484 | 5.7 | 0 | 1 |
| test_valley_site_dungeon_mount_why_slot_11b | PASS | 220 | 7.2 | 0 | 0 |



### test_valley_site_dungeon_mount: failing lines
```
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
```

### test_valley_site_dungeon_mount_why_slot_11: failing lines
```
SCRIPT ERROR: Parse Error: Static function "build()" not found in base "SiteDungeonBuilder".
```

## Notes
- test_site_made: GT3 claimed them first.
- test_list_guard (tools/ci/test_list_guard/test_list_guard.py, a Python check): exit 0 on 373f2e84.
