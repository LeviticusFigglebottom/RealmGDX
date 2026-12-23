# Result 1223_105754_look-batch2b (final, 16:55 UTC, by GT5; 18 of 18)
- taken by GT5, 2026-12-23 10:59 UTC
- branch: claude/pc-one-batch2 @ 9f1d60db; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_look | PASS | 158 | 3.1 | 0 | 1 |
| test_settlement_dress | PASS | 87 | 1.9 | 0 | 0 |
| test_settlement_looks | PASS | 69 | 1.9 | 0 | 0 |
| test_shots_fly_through | PASS | 112 | 2.8 | 0 | 0 |
| test_voxel_threads | PASS | 1 | 0.0 | 0 | 0 |
| test_muted_music | PASS | 1 | 0.0 | 0 | 1 |
| test_herds_unseen | PASS | 62 | 1.9 | 0 | 0 |
| test_biome_fauna | PASS | 115 | 2.7 | 0 | 1 |
| test_valley_site_dungeon_mount | PASS | 359 | 4.2 | 0 | 3 |
| test_stealth_gather_integrated | PASS | 3 | 0.2 | 0 | 0 |
| test_settlement_actors | **red** (exit 1) | 53 | 1.9 | 0 | 0 |
| test_wild_keep_out | PASS | 45 | 1.9 | 0 | 0 |
| test_wildlife_ecology_integrated | PASS | 4 | 0.2 | 0 | 1 |
| test_horse_ride | PASS | 46 | 1.9 | 0 | 1 |
| test_out_of_the_water | **red** (exit 5) | 1120 | 2.9 | 0 | 1 |
| test_settlement_reasons | PASS | 196 | 3.8 | 0 | 1 |
| test_nature | PASS | 155 | 4.5 | 0 | 0 |
| test_walk_smooth | **red** (exit 4) | 1187 | 6.9 | 0 | 0 |



### test_settlement_actors: failing lines
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
```

### test_out_of_the_water: failing lines
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-54, 43), 45 kg: held, at (-69.54, -4.27, 28.56); at ten seconds (-69.54, -4.27, 28.56): the edge lies 0.60 over the water, within his reach and yet refused
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 1 places, 0 at most
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 40 leaps
OUT OF THE WATER: 5 FAILED
```

### test_walk_smooth: failing lines
```
  [FAIL] crowds@30 settlement at a gallop 60-125 m feet -- the standing foot moves at 1.38 of the body's speed, 30 frames a foot jumps
  [FAIL] crowds@60 settlement at a gallop 60-125 m feet -- the standing foot moves at 1.62 of the body's speed, 148 frames a foot jumps
  [FAIL] crowds@144 settlement at a gallop 60-125 m feet -- the standing foot moves at 1.76 of the body's speed, 193 frames a foot jumps
  [FAIL] load@60 settlement at a gallop 60-125 m feet -- the standing foot moves at 1.23 of the body's speed, 11 frames a foot jumps
```

## Notes
- test_settlement_actors: the red row is the test's planted fault, not the game: 0 legs astray as wanted, but with the links taken out seed 4 finds 0 astray too. The same on batch 4 (cef96a0f); green on 6b9b2aab, the fauna branch by itself, so the joined ground or settlements of batch 1 or 2 give a hamlet where the links are not needed. The test needs another seed or settlement for its planted row.
- test_out_of_the_water is a known red of every tree it ran on (claude/one a62d002e, batch 3); here five rows, listed above.
- **test_walk_smooth: 478 rows green, 4 red, all one thing: people 60 to 125 m away seen from a gallop skate, the standing foot moves at 1.2 to 1.8 of the body's speed.** Green on the fauna branch 6b9b2aab today. claude/far-feet (523da77d, 'feet of far people on the ground at 30 and 144 fps'), merged into batch 3, is made for this; not run here.
