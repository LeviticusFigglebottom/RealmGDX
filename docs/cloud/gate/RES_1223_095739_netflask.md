# Result 1223_095739_netflask (final)
- branch: claude/prod-weapons-netflask @ 69aff63f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 0

**Both suites answered. test_overhaul_p6b_live_combat is green (10 of 10). test_db_boss_duels is 5 of 6: DD1 is red, and it is red on 6578bc119 too, so not this branch's.** GT6 ran it on 6578bc119 in 1223_053618_one-trial: the same five lost fights with the same boss health left (barrow_king by dodge 32 % and by guard 21 %, house_founder by guard 4 %, grey_lady by dodge 6 % and by guard 11 %). It was not run a second time on the base here.

test_db_boss_duels, the table:
```
| boss | body | tier | parry | dodge | guard | phases | signatures | room | ways out | stranger |
|---|---|---|---|---|---|---|---|---|---|---|
| barrow_king | draugr | 2 | won 44 s, 88% left, 0 used | fell 68 s, 0% left, 3 used | fell 74 s, 0% left, 5 used | 3/3 | heavy sweep | adds dark | 1 | fell 5 s, boss 84% |
| bone_lich | lich | 2 | won 31 s, 56% left, 0 used | won 44 s, 100% left, 0 used | won 38 s, 74% left, 0 used | 3/3 | heavy gaze sweep | ward collapse | 1 | fell 6 s, boss 74% |
| bandit_captain | bandit | 2 | won 30 s, 72% left, 0 used | won 49 s, 78% left, 0 used | won 34 s, 59% left, 1 used | 3/3 | heavy sweep | adds fire | 2 | fell 9 s, boss 50% |
| house_founder | revenant_soldier | 2 | won 29 s, 100% left, 0 used | won 84 s, 58% left, 0 used | fell 76 s, 0% left, 5 used | 3/3 | heavy sweep | ward adds | 1 | fell 5 s, boss 79% |
| forge_thrall | stone_giant | 2 | won 42 s, 90% left, 0 used | won 44 s, 47% left, 0 used | won 59 s, 53% left, 0 used | 3/3 | sweep heavy | fire collapse | 1 | fell 8 s, boss 68% |
| smuggler_queen | wreckers | 2 | won 27 s, 76% left, 1 used | won 44 s, 58% left, 0 used | won 25 s, 55% left, 1 used | 3/3 | sweep heavy | flood adds | 1 | fell 10 s, boss 46% |
| goblin_warchief | goblin_tribe | 2 | won 31 s, 100% left, 0 used | won 54 s, 76% left, 0 used | won 71 s, 45% left, 0 used | 3/3 | sweep heavy | adds fire | 1 | fell 6 s, boss 69% |
| pillar_troll | cave_troll | 2 | won 39 s, 97% left, 0 used | won 62 s, 100% left, 0 used | won 53 s, 55% left, 0 used | 3/3 | heavy sweep | collapse | 2 | fell 6 s, boss 79% |
| rat_king | rat_king | 2 | won 24 s, 88% left, 0 used | won 81 s, 58% left, 0 used | won 27 s, 56% left, 1 used | 2/2 | sweep heavy | adds dark | 1 | fell 8 s, boss 54% |
| den_mother | cave_bear | 2 | won 41 s, 97% left, 0 used | won 66 s, 69% left, 0 used | won 50 s, 56% left, 0 used | 2/2 | heavy sweep | adds | 1 | fell 6 s, boss 79% |
| deep_serpent | giant_serpent | 2 | won 32 s, 67% left, 0 used | won 69 s, 61% left, 4 used | won 35 s, 76% left, 2 used | 3/3 | sweep heavy | flood | 1 | fell 15 s, boss 40% |
| naga_oracle | naga | 2 | won 27 s, 97% left, 0 used | won 48 s, 85% left, 0 used | won 32 s, 68% left, 0 used | 3/3 | gaze sweep | ward flood | 1 | fell 10 s, boss 70% |
| flood_spirit | flood_spirit | 2 | won 30 s, 73% left, 0 used | won 47 s, 55% left, 0 used | won 37 s, 88% left, 1 used | 2/2 | sweep heavy | flood dark | 1 | fell 6 s, boss 78% |
| obsidian_warden | obsidian_golem | 2 | won 32 s, 100% left, 0 used | won 34 s, 100% left, 0 used | won 30 s, 62% left, 1 used | 3/3 | heavy sweep | fire collapse | 1 | fell 7 s, boss 70% |
| ember_wyrm | salamander_drake | 2 | won 31 s, 73% left, 0 used | won 43 s, 47% left, 0 used | won 38 s, 51% left, 0 used | 3/3 | sweep heavy | fire collapse | 1 | fell 14 s, boss 60% |
| basilisk | sand_wyrm | 2 | won 36 s, 72% left, 0 used | won 54 s, 100% left, 0 used | won 42 s, 68% left, 1 used | 3/3 | heavy sweep gaze | collapse | 1 | fell 6 s, boss 82% |
| bog_hag | hag | 2 | won 30 s, 88% left, 0 used | won 41 s, 51% left, 1 used | won 47 s, 79% left, 1 used | 3/3 | gaze heavy | dark adds | 1 | fell 9 s, boss 61% |
| roost_dragon | hearth_drake | 2 | won 34 s, 58% left, 0 used | won 36 s, 57% left, 0 used | won 37 s, 85% left, 1 used | 3/3 | sweep heavy | fire collapse dark | 1 | fell 7 s, boss 73% |
| hive_queen | wasp_queen | 2 | won 16 s, 100% left, 0 used | won 43 s, 51% left, 1 used | won 21 s, 84% left, 0 used | 2/2 | sweep heavy | adds dark | 1 | fell 7 s, boss 56% |
| gaoler | revenant_soldier | 2 | won 41 s, 47% left, 1 used | won 71 s, 71% left, 2 used | won 52 s, 64% left, 4 used | 3/3 | heavy sweep | adds dark | 1 | fell 5 s, boss 83% |
| grey_lady | revenant_soldier | 2 | won 43 s, 66% left, 1 used | fell 219 s, 0% left, 3 used | fell 62 s, 0% left, 5 used | 3/3 | gaze sweep heavy | dark adds | 1 | fell 11 s, boss 77% |
| rime_wight | frost_giant | 2 | won 29 s, 100% left, 0 used | won 48 s, 100% left, 0 used | won 30 s, 79% left, 0 used | 3/3 | heavy sweep | collapse dark | 1 | fell 8 s, boss 74% |
| thorn_queen | green_man | 2 | won 37 s, 71% left, 0 used | won 73 s, 57% left, 1 used | won 53 s, 70% left, 2 used | 3/3 | gaze sweep heavy | adds dark | 1 | fell 12 s, boss 49% |
| sapper_captain | tyrant_guard | 2 | won 37 s, 100% left, 0 used | won 77 s, 83% left, 0 used | won 46 s, 59% left, 1 used | 3/3 | heavy | collapse adds | 1 | fell 7 s, boss 65% |
| cult_hierophant | serpent_cult | 2 | won 18 s, 100% left, 0 used | won 33 s, 68% left, 0 used | won 25 s, 66% left, 1 used | 3/3 | heavy sweep | ward adds dark | 1 | fell 6 s, boss 69% |
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "barrow_king/guard:fell boss 21%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
  [PASS] DD2 the one who does not loses to every boss -- []
  [PASS] DD3 no boss is only a number: every phase, a signature, its room or a way out -- []
  [PASS] DD4 a won fight lasts 15 to 240 s -- []
  [PASS] DF1 planted: a boss whose blows weigh nothing does not fell the stranger (DD2 would name it) -- won
  [PASS] DF2 planted: one phase, no room, no way out is only a number
SUMMARY: 5/6 PASS, 1 FAIL
```

Suites whose header asks for `--fixed-fps 60` were first run without it; the rows ..._fps60 are the same with it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6b_live_combat | - | PASS | 125 | 5.5 | 0 | 122 | 69aff63f |
| test_db_boss_duels | - | RED (exit 1) | 506 | 4.3 | 0 | - | 69aff63f |
| p6b_fps60 | --fixed-fps 60 | PASS | 125 | 5.6 | 0 | 122 | 69aff63f |

test_db_boss_duels, the failing lines:
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "barrow_king/guard:fell boss 21%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
SUMMARY: 5/6 PASS, 1 FAIL
```
