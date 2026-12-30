# Result 1230_084930_weapons-port6b_gt9 (complete, by GT9)
- branch: claude/prod-weapons-port-1229 @ a5859c32; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

1 name(s) not on the branch, not run.

**Taken by GT9, 08:50 UTC: test_big_foe_camera, test_brace, test_db_boss_answers, test_db_bosses_unit, test_quarter, test_throwing, test_under_fire, test_ws8b_species_hooks.** What is not named here is free.

- **test_big_foe_camera: still 53 of 58 red, the same count as on 9bdfbfca** (GT12, twice, 1230_030317), so nothing since has moved it. 51 are BC1, one BC3, one BC5 ("he is gone: 0.00, then 0.00, turn 0.00"). What fails is nearly always the same: the foe's left hand (`weapon_l`) in his `rear` and `rear2` poses is hidden from the lens at 0.6 to 1.0 m. Such figures 53 times over speak for one cause, the new rear poses or the lens itself, and not for 53. The suite is not on cloud-z-r29, so there is no base to compare with.
  - BC3 is the test's: it holds a shoulder of 0.00000000000032 against 0.0. `is_equal_approx` ends it.
- test_db_bosses_unit BU12: as on 185da8937a, the test is behind your change of the Warden's two halves; why, and what would mend the row, stands in RES_1230_084331_weapons-port5_gt9. The base run beside it is on cloud-z-r29 fe6863b680.
test_valley_under_fire runs on your newer de995b3856 instead (1230_091105_weapons-port7, taken here).
- **test_db_boss_answers, 8 of 9: its first run that says something** (on 9bdfbfca it set up no boss, GT12; your cure of the job's `plan` holds, 0 SCRIPT ERROR). **BA2 finds one blow without a full answer: the bone lich's gaze in his second phase.** Whoever turns away keeps his wind (0 %) but loses 26 % of his health, more than one who stands and looks (20 % and half his wind).
  - The other twelve gaze rows of the table (singing drake, naga oracle, basilisk, bog hag, grey lady, thorn queen, hierophant) all read "0% health, 0% wind (turned)". So the rule works; this one boss falls out of it.
  - 26 % is what his heavy blow takes in the first phase. Whether that blow comes along with the gaze or right behind it I have not traced.
  - His guard holds it at least (0 % health, 50 % wind).
  - 1119 s beside other games; the suite is not on cloud-z-r29, no base.

- **test_db_boss_duels DD4, 14 of 15:** cult_hierophant against the one who parries, won in 13 s where 15 is the least: the same as on 9bdfbfca (GT12, twice), so no chance. On 6cde8006 the suite was green here (1196 s, 29 December). GT13 has it green on the join a73f4df054 as well (1230_092134), so the shorter fight is your branch's; his blows differ too, a gaze here and heavy and sweep there. His rows: here `| cult_hierophant | serpent_cult | 2 | won 13 s, 66% left, 0 used | won 26 s, 77% left, 0 used | won 17 s, 53% left, 0 used | 3/3 | gaze | ward adds dark | 1 | fell 7 s, boss 54% |`; on 6cde8006 `| cult_hierophant | serpent_cult | 2 | won 19 s, 100% left, 0 used | won 39 s, 58% left, 0 used | won 21 s, 51% left, 0 used | 3/3 | heavy sweep | ward adds dark | 1 | fell 9 s, boss 54% |`.
- **In all: 6 of 9 green.** Red: test_big_foe_camera (new test, 53 rows), test_db_bosses_unit BU12 (the row is behind your change), test_db_boss_answers BA2 (the lich's gaze), test_db_boss_duels DD4.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_big_foe_camera | a5859c32 | **FAIL** rc=53 | 78 | 3.2 | 0 |
| test_brace | a5859c32 | pass | 86 | 3.3 | 0 |
| test_db_boss_answers | a5859c32 | **FAIL** rc=1 | 1119 | 3.9 | 0 |
| test_db_boss_duels | a5859c32 | **FAIL** rc=1 | 1013 | 5.5 | 0 |
| test_db_bosses_unit | a5859c32 | **FAIL** rc=1 | 66 | 3.5 | 0 |
| test_quarter | a5859c32 | pass | 48 | 3.5 | 0 |
| test_throwing [--fixed-fps 60] | a5859c32 | pass | 151 | 4.6 | 0 |
| test_under_fire | a5859c32 | pass | 110 | 3.9 | 0 |
| test_ws8b_species_hooks | a5859c32 | pass | 110 | 3.9 | 0 |
| test_db_bosses_unit (base fe6863b6) | fe6863b6 | pass | 56 | 3.2 | 0 |
| test_db_boss_answers (base fe6863b6) | fe6863b6 | **NOT RUN** | 0 |  | 0 |

**test_big_foe_camera** @ a5859c32 (rc=53, 78 s)
```
  [FAIL] BC1 :: barrow_wight x1.35 (barrow_king), 2.55 m, open: hidden 1 (a moment 2), outside 0 of 216 locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side 1 hidden at 1.7 m; looks up rear2 weapon_l 0.8 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: kurgan_guardian x1.00 (barrow_king), 2.34 m, open: hidden 12 (a moment 17), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; free rear weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: bandit x1.35 (sapper_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: deserters x1.35 (sapper_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: raiders x1.35 (sapper_captain), 2.34 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: grave_robbers x1.35 (bandit_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: revenant_soldier x1.35 (sapper_captain), 2.31 m, open: hidden 3 (a moment 4), outside 0 of 216 locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; locked rear2 weapon_l 0.8 side -1 hidden at 0.8 m; locked rear2 weapon_l 1.0 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: hill_troll x1.35 (pillar_troll), 3.23 m, open: hidden 0 (a moment 0), outside 1 of 216 free rear weapon_r 0.6 side 0 outside at 0.8 m; 
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 2 (a moment 6), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: wreckers x1.35 (smuggler_queen), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: pirates x1.35 (smuggler_queen), 2.32 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: cave_troll x1.35 (pillar_troll), 2.58 m, open: hidden 0 (a moment 0), outside 2 of 216 free rear weapon_r 0.6 side 1 outside at 0.8 m; free rear weapon_r 0.8 side 1 outside at 0.8 m; 
  [FAIL] BC1 :: rat_king x1.35 (rat_king), 0.58 m, open: hidden 12 (a moment 12), outside 0 of 108 free rear head 0.6 side -1 hidden at 0.8 m; free rear head 0.8 side -1 hidden at 0.8 m; free rear head 1.0 side -1 hidden at 0.8 m; free rear head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: dire_boar x1.35 (den_mother), 2.32 m, open: hidden 12 (a moment 12), outside 0 of 108 free rear head 0.6 side 0 hidden at 0.8 m; free rear head 0.8 side 0 hidden at 0.8 m; free rear head 1.0 side 0 hidden at 0.8 m; free rear2 head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: werewolf x1.00 (den_mother), 2.24 m, open: hidden 10 (a moment 10), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; free rear2 weapon_r 0.8 side 1 hidden at 0.8 m; free rear2 weapon_r 1.0 side 1 hidden at 0.8 m; looks up rear2 head 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: werewolf x1.35 (den_mother), 3.02 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; looks up rear2 weapon_r 0.6 side 1 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: siren x1.35 (naga_oracle), 2.15 m, open: hidden 1 (a moment 1), outside 0 of 108 looks up rear2 head 0.6 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: nixie x1.35 (flood_spirit), 2.20 m, open: hidden 1 (a moment 1), outside 0 of 216 looks up rear2 head 0.6 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: kelpie x1.35 (flood_spirit), 3.25 m, open: hidden 0 (a moment 0), outside 3 of 108 free rear2 head 0.6 side 0 outside at 0.8 m; free rear2 head 0.8 side 0 outside at 0.8 m; free rear2 head 1.0 side 0 outside at 0.8 m; 
  [FAIL] BC1 :: crystal_golem x1.00 (obsidian_warden), 2.57 m, open: hidden 1 (a moment 3), outside 0 of 216 looks up rear2 weapon_l 0.6 side 1 hidden at 1.7 m; looks up rear2 weapon_l 0.8 side 1 hidden at 1.7 m; looks up rear2 weapon_l 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: wasp_queen x1.35 (hive_queen), 2.25 m, open: hidden 3 (a moment 3), outside 0 of 108 looks up rear head 1.0 side 1 hidden at 0.8 m; looks up rear head 0.6 side 0 hidden at 1.7 m; looks up rear head 0.8 side 0 hidden at 1.7 m; looks up rear head 1.0 side 0 hidden at 1.7 m; 
  [FAIL] BC1 :: giant_spider x1.35 (hive_queen), 2.29 m, open: hidden 9 (a moment 9), outside 0 of 54 free rear head 0.6 side -1 hidden at 0.8 m; free rear head 0.8 side -1 hidden at 0.8 m; free rear head 1.0 side -1 hidden at 0.8 m; free rear head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: ettercap x1.35 (hive_queen), 2.21 m, open: hidden 9 (a moment 11), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; free rear2 weapon_r 0.8 side 1 hidden at 0.8 m; free rear2 weapon_r 1.0 side 1 hidden at 0.8 m; looks up rear2 head 1.0 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: gloom_moth x1.35 (hive_queen), 2.59 m, open: hidden 2 (a moment 2), outside 0 of 108 looks up rear2 head 0.6 side 0 hidden at 1.7 m; looks up rear2 head 0.8 side 0 hidden at 1.7 m; looks up rear2 head 1.0 side 0 hidden at 1.7 m; looks up rear2 head 0.6 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: tyrant_guard x1.35 (sapper_captain), 2.36 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear2 weapon_l 0.6 side 1 hidden at 0.8 m; free rear2 weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear2 weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: shard_wraith x1.00 (grey_lady), 2.18 m, open: hidden 5 (a moment 5), outside 0 of 216 looks up rear head 0.6 side 1 hidden at 0.8 m; looks up rear head 0.8 side 1 hidden at 0.8 m; looks up rear head 1.0 side 1 hidden at 0.8 m; looks up rear head 0.6 side 0 hidden at 1.7 m; 
  [FAIL] BC1 :: echo_spirit x1.00 (grey_lady), 2.27 m, open: hidden 4 (a moment 4), outside 0 of 216 looks up rear2 head 0.6 side 1 hidden at 0.8 m; looks up rear2 head 0.8 side 1 hidden at 0.8 m; looks up rear2 head 1.0 side 1 hidden at 0.8 m; looks up rear head 0.6 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: yeti x1.35 (rime_wight), 3.54 m, open: hidden 0 (a moment 0), outside 5 of 216 free rear weapon_r 0.6 side 0 outside at 0.8 m; free rear weapon_r 0.6 side 1 outside at 0.8 m; free rear weapon_r 0.8 side 1 outside at 0.8 m; free rear weapon_r 1.0 side 1 outside at 0.8 m; 
  [FAIL] BC1 :: woodwose x1.35 (thorn_queen), 2.54 m, open: hidden 2 (a moment 4), outside 0 of 216 looks up rear2 weapon_l 0.8 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; locked rear2 weapon_l 0.8 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: pixie_swarm x1.35 (thorn_queen), 2.20 m, open: hidden 2 (a moment 2), outside 0 of 108 looks up rear head 0.8 side 1 hidden at 1.7 m; looks up rear head 1.0 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: vault_warden x1.00 (vault_warden), 2.44 m, open: hidden 4 (a moment 7), outside 0 of 324 locked thrust halberd_edge 0.3 side 0 hidden at 0.8 m; locked thrust halberd_edge 0.4 side 0 hidden at 0.8 m; locked thrust halberd_edge 0.5 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: vault_warden_bare x1.00 (vault_warden), 2.44 m, open: hidden 4 (a moment 7), outside 0 of 324 locked thrust halberd_edge 0.3 side 0 hidden at 0.8 m; locked thrust halberd_edge 0.4 side 0 hidden at 0.8 m; locked thrust halberd_edge 0.5 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: kurgan_guardian x1.00 (barrow_king), 2.34 m, hall: hidden 4 (a moment 10), outside 0 of 216 free rear weapon_l 1.0 side -1 hidden at 0.8 m; free rear weapon_l 0.6 side 0 hidden at 0.8 m; looks up rear weapon_l 0.6 side -1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: bandit x1.35 (sapper_captain), 2.32 m, hall: hidden 6 (a moment 8), outside 0 of 216 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: deserters x1.35 (sapper_captain), 2.32 m, hall: hidden 6 (a moment 8), outside 0 of 216 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: raiders x1.35 (sapper_captain), 2.34 m, hall: hidden 4 (a moment 8), outside 0 of 216 free rear weapon_l 0.8 side -1 hidden at 0.8 m; free rear weapon_l 0.6 side 0 hidden at 0.8 m; free rear weapon_l 0.8 side 0 hidden at 0.8 m; looks up rear weapon_l 1.0 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: grave_robbers x1.35 (bandit_captain), 2.32 m, hall: hidden 6 (a moment 8), outside 0 of 216 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: revenant_soldier x1.35 (sapper_captain), 2.31 m, hall: hidden 7 (a moment 8), outside 0 of 216 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, hall: hidden 7 (a moment 8), outside 0 of 216 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: wreckers x1.35 (smuggler_queen), 2.32 m, hall: hidden 6 (a moment 8), outside 0 of 216 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 0.6 side 0 hidden at 0.8 m; 
```

**test_db_boss_answers** @ a5859c32 (rc=1, 1119 s)
```
  [FAIL] BA2 every blow can be dodged, a gaze turned from -- ["bone_lich/2 gaze"]
SUMMARY: 8/9 PASS, 1 FAIL
```

**test_db_boss_duels** @ a5859c32 (rc=1, 1013 s)
```
  [FAIL] DD4 a won fight lasts 15 to 240 s -- ["cult_hierophant/parry:13"]
SUMMARY: 14/15 PASS, 1 FAIL
```

**test_db_bosses_unit** @ a5859c32 (rc=1, 66 s)
```
  [FAIL] BU12 named strokes: 4 shown in one round, the sweep longest (0.00 s, known 0.72, lit 0.92) and through a guard, the thrust 26 degrees wide; phase two opens with great_sweep
SUMMARY: 41/42 PASS, 1 FAIL
```

**test_db_boss_answers (base fe6863b6)** @ fe6863b6 (rc=-2, 0 s)
```
no such suite on this commit
```
