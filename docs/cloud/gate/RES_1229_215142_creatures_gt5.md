# Result 1229_215142_creatures_gt5 (final, 22:56 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-29 21:59 UTC
- branch: claude/prod-creatures-b11 @ 509ab955; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_dungeon_roost | PASS | 126 | 3.9 | 0 | 0 |
| test_roost_beast | PASS | 86 | 4.0 | 0 | 0 |
| test_dungeon_watch | PASS | 586 | 4.5 | 0 | 0 |
| test_torch_at_brazier | PASS | 129 | 4.4 | 0 | 0 |
| test_lord_roofs | **red** (exit 1) | 295 | 5.1 | 0 | 0 |
| test_site_kept | PASS | 2389 | 3.8 | 0 | 0 |



### test_lord_roofs: failing lines
```
  [FAIL] LR2 :: boss_cult_hierophant in catacomb tier 2: room to raise it in 91
  [FAIL] LR2 :: boss_obsidian_warden in spire tier 2: room to raise it in 62
  [FAIL] LR2 :: boss_cult_hierophant in spire tier 2: room to raise it in 35
  [FAIL] LR2 :: boss_cult_hierophant in spire tier 3: room to raise it in 83
  [FAIL] LR2 :: boss_obsidian_warden in spire tier 5: room to raise it in 52
  [FAIL] LR2 :: boss_cult_hierophant in spire tier 5: room to raise it in 12
  [FAIL] LR2 :: boss_bone_lich in vault_library tier 3: room to raise it in 67
  [FAIL] LR2 :: boss_obsidian_warden in vault_library tier 3: room to raise it in 67
  [FAIL] LR2 :: boss_bog_hag in cult_shrine tier 2: room to raise it in 18
  [FAIL] LR2 :: boss_bog_hag in cult_shrine tier 5: room to raise it in 85
  [FAIL] LR2 :: boss_bandit_captain in siege_tunnel tier 2: room to raise it in 93
  [FAIL] LR2 :: boss_bandit_captain in siege_tunnel tier 3: room to raise it in 92
  [FAIL] LR2 :: boss_bandit_captain in siege_tunnel tier 5: room to raise it in 89
  [FAIL] LR2 :: boss_pillar_troll in mine tier 2: room to raise it in 89
  [FAIL] LR2 :: boss_bandit_captain in mine tier 3: room to raise it in 94
  [FAIL] LR2 :: boss_pillar_troll in mine tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_pillar_troll in mine tier 3: a plain blow in 50
  [FAIL] LR2 :: boss_bandit_captain in mine tier 5: room to raise it in 91
  [FAIL] LR2 :: boss_goblin_warchief in mine tier 5: room to raise it in 93
  [FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 0
  [FAIL] LR3 :: boss_pillar_troll in mine tier 5: a plain blow in 43
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 2: room to raise it in 93
  [FAIL] LR2 :: boss_rat_king in warren tier 2: room to raise it in 91
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 3: room to raise it in 92
  [FAIL] LR2 :: boss_rat_king in warren tier 3: room to raise it in 90
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 90
  [FAIL] LR3 :: boss_goblin_warchief in warren tier 5: a plain blow in 93
  [FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 88
  [FAIL] LR2 :: boss_goblin_warchief in cave tier 2: room to raise it in 95
  [FAIL] LR2 :: boss_pillar_troll in cave tier 2: room to raise it in 7
  [FAIL] LR3 :: boss_pillar_troll in cave tier 2: a plain blow in 52
  [FAIL] LR2 :: boss_den_mother in cave tier 2: room to raise it in 40
  [FAIL] LR3 :: boss_den_mother in cave tier 2: a plain blow in 90
  [FAIL] LR2 :: boss_deep_serpent in cave tier 2: room to raise it in 44
  [FAIL] LR3 :: boss_deep_serpent in cave tier 2: a plain blow in 84
  [FAIL] LR2 :: boss_pillar_troll in cave tier 3: room to raise it in 54
  [FAIL] LR3 :: boss_pillar_troll in cave tier 3: a plain blow in 79
  [FAIL] LR2 :: boss_den_mother in cave tier 3: room to raise it in 73
  [FAIL] LR2 :: boss_deep_serpent in cave tier 3: room to raise it in 76
  [FAIL] LR3 :: boss_deep_serpent in cave tier 3: a plain blow in 95
```

## Notes
- test_lord_roofs: LR0 (planted) and LR1 (195) all green, no lord strikes through a roof. Red are LR2 112 and LR3 42 times, the known kind (halls too low): on c2fe7b27 it was LR2 99 and LR3 36 times (23 December, 1223_190924_lords2), so there are more now; some at 0 of a hundred (basilisk in beast_nest tier 3, bog hag in blight). Not run on another commit today by me.
