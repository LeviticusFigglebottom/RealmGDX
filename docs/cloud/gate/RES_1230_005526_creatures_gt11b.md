# Result 1230_005526_creatures_gt11b (whole, 05:36 UTC, by GT11's second session)
- branch: claude/prod-creatures-b11 @ 7a0e9e44eb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **7 pass, 5 not**; SCRIPT ERROR lines, all runs: 4

taken by GT11b, but for test_every_script_loads and test_lord_bodies, which GT13 runs on 22d835f6 (RES_1230_005526_creatures_gt13.md).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_hunt | 7a0e9e44eb | pass | 89 | 3.8 | 0 | 0 | 2 |
| test_creatures | 7a0e9e44eb | RED | 184 | 3.3 | 0 | 2 | 2 |
| test_creatures (run 2, beside 1) | 7a0e9e44eb | RED | 199 | 3.3 | 0 | 2 | 1 |
| test_db_boss_bodies | 7a0e9e44eb | RED | 49 | 3.3 | 0 | 0 | 2 |
| test_db_boss_bodies (run 2, beside 1) | 7a0e9e44eb | RED | 52 | 3.3 | 0 | 0 | 1 |
| test_db_boss_bodies~base6cde8006 | 6cde800646 | pass | 48 | 3.1 | 0 | 0 | 2 |
| test_vault_warden_body | 7a0e9e44eb | pass | 34 | 3.3 | 0 | 0 | 2 |
| test_dungeon_roost | 7a0e9e44eb | pass | 91 | 3.9 | 0 | 0 | 2 |
| test_wild_monsters | 7a0e9e44eb | RED (exit 0, but SCRIPT ERROR) | 70 | 3.3 | 2 | 0 | 2 |
| test_wild_monsters (run 2, alone) | 7a0e9e44eb | RED (exit 0, but SCRIPT ERROR) | 53 | 3.3 | 2 | 0 | 0 |
| test_vault_fire | 7a0e9e44eb | pass | 50 | 5.0 | 0 | 0 | 2 |
| test_wild_monsters~base6cde8006 | 6cde800646 | pass | 67 | 3.1 | 0 | 0 | 2 |
| test_creature_voices | 7a0e9e44eb | pass | 88 | 4.4 | 0 | 0 | 1 |
| test_lord_roofs | 7a0e9e44eb | RED | 235 | 5.1 | 0 | 0 | 1 |
| test_lord_roofs (run 2, alone) | 7a0e9e44eb | RED | 192 | 5.3 | 0 | 0 | 0 |
| test_lord_roofs~base6cde8006 | 6cde800646 | no such suite on this commit |  |  |  |  |  |

### test_creatures, run 1: RED (exit 1)
```
[FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant
--- last lines
  [PASS] BACK :: a horse at -0.8 m/s, turning 0.4: its planted feet stay where they are - a foot on the ground goes 0.05 m/s over it
  [PASS] BACK :: feet stepping the wrong way are seen - 1.60 m/s
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 1464/1465
```

### test_creatures, run 2: RED (exit 1)
```
[FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant
--- last lines
  [PASS] BACK :: a horse at -0.8 m/s, turning 0.4: its planted feet stay where they are - a foot on the ground goes 0.05 m/s over it
  [PASS] BACK :: feet stepping the wrong way are seen - 1.60 m/s
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 1464/1465
```

### test_db_boss_bodies, run 1: RED (exit 1)
```
[FAIL] [BB3] a body without faces is staggered ()
SUMMARY: 19/20 PASS, 1 FAIL
--- last lines
  [PASS] [BB4] who left the fight finds him whole
  [PASS] [BX] a stroke that finds him in mid-swing weighs 36, at most 36 (two plain blows)
  [PASS] [BX] planted: without the rule it weighs 58
SUMMARY: 19/20 PASS, 1 FAIL
```

### test_db_boss_bodies, run 2: RED (exit 1)
```
[FAIL] [BB3] a body without faces is staggered ()
SUMMARY: 19/20 PASS, 1 FAIL
--- last lines
  [PASS] [BB4] who left the fight finds him whole
  [PASS] [BX] a stroke that finds him in mid-swing weighs 36, at most 36 (two plain blows)
  [PASS] [BX] planted: without the rule it weighs 58
SUMMARY: 19/20 PASS, 1 FAIL
```

### test_wild_monsters, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Invalid access to property or key 'getting_on' on a base object of type 'Nil'.
at: RigActor.execute (res://actors/player/rig_actor.gd:495)
SCRIPT ERROR: Invalid access to property or key 'getting_on' on a base object of type 'Nil'.
at: RigActor.execute (res://actors/player/rig_actor.gd:495)
SUMMARY: 26/26 PASS, 0 FAIL
--- last lines
PASS: WILD-19 planted: with either gone from the data it is missed  (12 of 12)
PASS: WILD-24 on a hill beasts stand along it, two legs stand upright, and the dead lie along it  ([])
PASS: WILD-08 no lair without a region
SUMMARY: 26/26 PASS, 0 FAIL
```

### test_wild_monsters, run 2: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Invalid access to property or key 'getting_on' on a base object of type 'Nil'.
at: RigActor.execute (res://actors/player/rig_actor.gd:495)
SCRIPT ERROR: Invalid access to property or key 'getting_on' on a base object of type 'Nil'.
at: RigActor.execute (res://actors/player/rig_actor.gd:495)
SUMMARY: 26/26 PASS, 0 FAIL
--- last lines
PASS: WILD-19 planted: with either gone from the data it is missed  (12 of 12)
PASS: WILD-24 on a hill beasts stand along it, two legs stand upright, and the dead lie along it  ([])
PASS: WILD-08 no lair without a region
SUMMARY: 26/26 PASS, 0 FAIL
```

### test_lord_roofs, run 1: RED (exit 1)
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
[FAIL] LR2 :: boss_bandit_captain in mine tier 5: room to raise it in 91
[FAIL] LR2 :: boss_goblin_warchief in mine tier 5: room to raise it in 93
[FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 0
[FAIL] LR3 :: boss_pillar_troll in mine tier 5: a plain blow in 93
[FAIL] LR2 :: boss_goblin_warchief in warren tier 2: room to raise it in 93
[FAIL] LR2 :: boss_rat_king in warren tier 2: room to raise it in 91
[FAIL] LR2 :: boss_goblin_warchief in warren tier 3: room to raise it in 92
[FAIL] LR2 :: boss_rat_king in warren tier 3: room to raise it in 90
[FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 90
[FAIL] LR3 :: boss_goblin_warchief in warren tier 5: a plain blow in 93
[FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 88
[FAIL] LR2 :: boss_goblin_warchief in cave tier 2: room to raise it in 95
[FAIL] LR2 :: boss_pillar_troll in cave tier 2: room to raise it in 7
[FAIL] LR3 :: boss_pillar_troll in cave tier 2: a plain blow in 95
[FAIL] LR2 :: boss_den_mother in cave tier 2: room to raise it in 40
[FAIL] LR3 :: boss_den_mother in cave tier 2: a plain blow in 90
[FAIL] LR2 :: boss_deep_serpent in cave tier 2: room to raise it in 44
[FAIL] LR3 :: boss_deep_serpent in cave tier 2: a plain blow in 84
[FAIL] LR2 :: boss_pillar_troll in cave tier 3: room to raise it in 54
[FAIL] LR2 :: boss_den_mother in cave tier 3: room to raise it in 73
[FAIL] LR2 :: boss_deep_serpent in cave tier 3: room to raise it in 76
[FAIL] LR3 :: boss_deep_serpent in cave tier 3: a plain blow in 95
[FAIL] LR2 :: boss_goblin_warchief in cave tier 5: room to raise it in 94
[FAIL] LR2 :: boss_pillar_troll in cave tier 5: room to raise it in 0
... 107 more such lines
--- last lines
  [PASS] LR0 :: 195 halls asked for their lords
  [PASS] LR0 :: planted: without the choice he strikes through the roof in 43993 places
  [PASS] LR0 :: planted: a roof at 3 m has no room for the troll's pillar, and he strikes low
LORD ROOFS: 588 checks, 147 failed
```

### test_lord_roofs, run 2: RED (exit 1)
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
[FAIL] LR2 :: boss_bandit_captain in mine tier 5: room to raise it in 91
[FAIL] LR2 :: boss_goblin_warchief in mine tier 5: room to raise it in 93
[FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 0
[FAIL] LR3 :: boss_pillar_troll in mine tier 5: a plain blow in 93
[FAIL] LR2 :: boss_goblin_warchief in warren tier 2: room to raise it in 93
[FAIL] LR2 :: boss_rat_king in warren tier 2: room to raise it in 91
[FAIL] LR2 :: boss_goblin_warchief in warren tier 3: room to raise it in 92
[FAIL] LR2 :: boss_rat_king in warren tier 3: room to raise it in 90
[FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 90
[FAIL] LR3 :: boss_goblin_warchief in warren tier 5: a plain blow in 93
[FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 88
[FAIL] LR2 :: boss_goblin_warchief in cave tier 2: room to raise it in 95
[FAIL] LR2 :: boss_pillar_troll in cave tier 2: room to raise it in 7
[FAIL] LR3 :: boss_pillar_troll in cave tier 2: a plain blow in 95
[FAIL] LR2 :: boss_den_mother in cave tier 2: room to raise it in 40
[FAIL] LR3 :: boss_den_mother in cave tier 2: a plain blow in 90
[FAIL] LR2 :: boss_deep_serpent in cave tier 2: room to raise it in 44
[FAIL] LR3 :: boss_deep_serpent in cave tier 2: a plain blow in 84
[FAIL] LR2 :: boss_pillar_troll in cave tier 3: room to raise it in 54
[FAIL] LR2 :: boss_den_mother in cave tier 3: room to raise it in 73
[FAIL] LR2 :: boss_deep_serpent in cave tier 3: room to raise it in 76
[FAIL] LR3 :: boss_deep_serpent in cave tier 3: a plain blow in 95
[FAIL] LR2 :: boss_goblin_warchief in cave tier 5: room to raise it in 94
[FAIL] LR2 :: boss_pillar_troll in cave tier 5: room to raise it in 0
... 107 more such lines
--- last lines
  [PASS] LR0 :: 195 halls asked for their lords
  [PASS] LR0 :: planted: without the choice he strikes through the roof in 43993 places
  [PASS] LR0 :: planted: a roof at 3 m has no room for the troll's pillar, and he strikes low
LORD ROOFS: 588 checks, 147 failed
```

test_creatures BAKED: 36 of 168 baked creatures are older than their data on 7a0e9e44 (the FAIL line names them, the three new lords among them). tools/creatures/bake_creatures.gd run on this commit is what the row asks for.

On the base 6cde8006 (rows base6cde8006) test_db_boss_bodies and test_wild_monsters are green: both reds came with this branch.
- test_db_boss_bodies BB3: a body without faces is no longer staggered (on the base it is: "(staggered)", here "()").
- test_wild_monsters: its rows pass; two SCRIPT ERRORs, both by way of the test's own _felt (line 56): it attaches a player_controller to a RigActor whose `anim` is still null, and rig_actor.gd:495 asks anim.getting_on.
- test_lord_roofs is new on this branch, so there is no base row. 147 of 588 checks are red, the same 147 beside another game and alone: LR2 112 (the hall is lower than the blow he raises over too much of the floor), LR3 35 (a plain blow too). At nought in a hundred: the roost dragon in his own roost at every tier (LR2 and LR3), the hierophant and the bog hag in a blight, the naga oracle in a flooded depth.
