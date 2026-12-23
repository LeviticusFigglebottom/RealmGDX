# Result 1223_103048_oldbodies (complete, by GT6)
- branch: claude/prod-lord-probe-oldbodies @ bc460726; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

test_db_boss_duels ran through: 10 of 11, DD1 red. The reader loses barrow_king by dodge (boss 2 %) and by guard (25 %), gaoler by dodge (6 %), grey_lady by dodge (7 %) and by guard (16 %). The whole table is below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_boss_duels | bc460726 | **FAIL** rc=1 | 1245 | 3.8 | 0 |

**test_db_boss_duels** @ bc460726 (rc=1, 1245 s)
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 2%", "barrow_king/guard:fell boss 25%", "gaoler/dodge:fell boss 6%", "grey_lady/dodge:fell boss 7%", "grey_lady/guard:fell boss 16%"]
SUMMARY: 10/11 PASS, 1 FAIL
```

test_db_boss_duels @ bc460726, lines asked for:
```
| boss | body | tier | parry | dodge | guard | phases | signatures | room | ways out | stranger |
|---|---|---|---|---|---|---|---|---|---|---|
| barrow_king | draugr | 2 | won 36 s, 62% left, 0 used | fell 127 s, 0% left, 5 used | fell 59 s, 0% left, 1 used | 3/3 | heavy sweep | adds dark | 1 | fell 5 s, boss 84% |
| bone_lich | lich | 2 | won 30 s, 64% left, 0 used | won 46 s, 100% left, 0 used | won 33 s, 83% left, 0 used | 3/3 | heavy gaze sweep | ward collapse | 1 | fell 6 s, boss 74% |
| bandit_captain | bandit | 2 | won 77 s, 81% left, 1 used | won 57 s, 77% left, 1 used | won 56 s, 57% left, 2 used | 3/3 | heavy | adds fire | 2 | fell 9 s, boss 50% |
| house_founder | revenant_soldier | 2 | won 30 s, 80% left, 1 used | won 46 s, 74% left, 2 used | won 31 s, 55% left, 1 used | 3/3 | heavy sweep | ward adds | 1 | fell 6 s, boss 70% |
| forge_thrall | stone_giant | 2 | won 30 s, 100% left, 0 used | won 44 s, 75% left, 1 used | won 38 s, 79% left, 2 used | 3/3 | sweep heavy | fire collapse | 1 | fell 8 s, boss 65% |
| smuggler_queen | wreckers | 2 | won 98 s, 59% left, 3 used | won 58 s, 50% left, 1 used | won 34 s, 45% left, 3 used | 3/3 | sweep heavy | flood adds | 1 | fell 10 s, boss 46% |
| goblin_warchief | goblin_tribe | 2 | won 23 s, 100% left, 0 used | won 41 s, 83% left, 0 used | won 26 s, 77% left, 0 used | 3/3 | heavy | adds fire | 1 | fell 7 s, boss 65% |
| pillar_troll | cave_troll | 2 | won 39 s, 97% left, 0 used | won 68 s, 100% left, 0 used | won 46 s, 63% left, 0 used | 3/3 | heavy sweep | collapse | 2 | fell 6 s, boss 76% |
| rat_king | rat_king | 2 | won 54 s, 86% left, 1 used | won 85 s, 69% left, 0 used | won 57 s, 71% left, 2 used | 2/2 | sweep heavy | adds dark | 1 | fell 11 s, boss 39% |
| den_mother | cave_bear | 2 | won 34 s, 100% left, 0 used | won 68 s, 61% left, 0 used | won 47 s, 79% left, 1 used | 2/2 | heavy sweep | adds | 1 | fell 5 s, boss 79% |
| deep_serpent | giant_serpent | 2 | won 32 s, 65% left, 0 used | won 57 s, 79% left, 2 used | won 44 s, 67% left, 2 used | 3/3 | sweep heavy | flood | 1 | fell 13 s, boss 47% |
| naga_oracle | naga | 2 | won 27 s, 97% left, 0 used | won 48 s, 85% left, 0 used | won 32 s, 49% left, 0 used | 3/3 | gaze heavy | ward flood | 1 | fell 10 s, boss 65% |
| flood_spirit | flood_spirit | 2 | won 31 s, 60% left, 0 used | won 59 s, 83% left, 0 used | won 36 s, 59% left, 2 used | 2/2 | sweep heavy | flood dark | 1 | fell 5 s, boss 83% |
| obsidian_warden | obsidian_golem | 2 | won 65 s, 72% left, 1 used | won 83 s, 62% left, 0 used | won 95 s, 75% left, 1 used | 3/3 | heavy sweep | fire collapse | 1 | fell 7 s, boss 88% |
| ember_wyrm | salamander_drake | 2 | won 31 s, 73% left, 0 used | won 48 s, 78% left, 0 used | won 37 s, 55% left, 0 used | 3/3 | sweep heavy | fire collapse | 1 | fell 12 s, boss 65% |
| basilisk | sand_wyrm | 2 | won 56 s, 71% left, 2 used | won 65 s, 80% left, 0 used | won 50 s, 78% left, 1 used | 3/3 | heavy sweep gaze | collapse | 1 | fell 6 s, boss 81% |
| bog_hag | hag | 2 | won 36 s, 89% left, 0 used | won 62 s, 48% left, 1 used | won 53 s, 55% left, 0 used | 3/3 | gaze heavy sweep | dark adds | 1 | fell 9 s, boss 65% |
| roost_dragon | hearth_drake | 2 | won 40 s, 100% left, 0 used | won 38 s, 62% left, 0 used | won 66 s, 82% left, 0 used | 3/3 | sweep heavy | fire collapse dark | 1 | fell 7 s, boss 73% |
| hive_queen | wasp_queen | 2 | won 16 s, 76% left, 0 used | won 39 s, 60% left, 5 used | won 21 s, 61% left, 0 used | 2/2 | sweep heavy | adds dark | 1 | fell 7 s, boss 56% |
| gaoler | revenant_soldier | 2 | won 32 s, 58% left, 1 used | fell 108 s, 0% left, 5 used | won 72 s, 47% left, 3 used | 3/3 | heavy | adds dark | 1 | fell 5 s, boss 83% |
| grey_lady | revenant_soldier | 2 | won 29 s, 53% left, 0 used | fell 40 s, 0% left, 1 used | fell 85 s, 0% left, 5 used | 3/3 | gaze heavy | dark adds | 1 | fell 9 s, boss 61% |
| rime_wight | frost_giant | 2 | won 28 s, 100% left, 0 used | won 42 s, 100% left, 0 used | won 31 s, 81% left, 0 used | 3/3 | heavy | collapse dark | 1 | fell 8 s, boss 74% |
| thorn_queen | green_man | 2 | won 36 s, 72% left, 0 used | won 84 s, 80% left, 2 used | won 44 s, 64% left, 1 used | 3/3 | gaze heavy sweep | adds dark | 1 | fell 12 s, boss 49% |
| sapper_captain | tyrant_guard | 2 | won 39 s, 100% left, 0 used | won 65 s, 71% left, 0 used | won 43 s, 61% left, 0 used | 3/3 | heavy sweep | collapse adds | 1 | fell 7 s, boss 65% |
| cult_hierophant | serpent_cult | 2 | won 34 s, 100% left, 0 used | won 52 s, 73% left, 0 used | won 50 s, 61% left, 5 used | 3/3 | heavy gaze sweep | ward adds dark | 1 | fell 6 s, boss 79% |
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 2%", "barrow_king/guard:fell boss 25%", "gaoler/dodge:fell boss 6%", "grey_lady/dodge:fell boss 7%", "grey_lady/guard:fell boss 16%"]
  [PASS] DD2 the one who does not loses to every boss -- []
  [PASS] DD3 no boss is only a number: every phase, a signature, its room or a way out -- []
  [PASS] DD4 a won fight lasts 15 to 240 s -- []
  [PASS] DD5 false strokes come in the fights (46 in the duels of 21 bosses that have one)
  [PASS] DD6 a gaze (7 bosses): met openly it hurts, a raised guard gives up wind and no health, a turned face nothing -- []
  [PASS] DF3 planted: a gaze that hurts through the guard is named
  [PASS] DD7 forty shots from outside his room do not take him past his first phase, and he says so; once he has been met they do -- { &"afar": 0.67, &"phase": 0, &"alive": true, &"said": true, "near": 0.0 }
  [PASS] DF4 planted: a boss shot dead from a window is named
  [PASS] DF1 planted: a boss whose blows weigh nothing does not fell the stranger (DD2 would name it) -- won
  [PASS] DF2 planted: one phase, no room, no way out is only a number
SUMMARY: 10/11 PASS, 1 FAIL
```
