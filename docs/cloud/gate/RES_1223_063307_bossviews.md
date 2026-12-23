# Result 1223_063307_bossviews (closed: its parts are asked one by one now, 1223_103109_bv1 to 103140_bv6)
- branch: claude/prod-weapons-both-views @ ac0fc425; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

**1. The measure is sound:** barrow_king alone runs through; its rows are below, the six parts follow.

test_db_boss_answers:
```
| boss | phase | blow | shown s | stands | guards | parry, s before | dodge, s before | walks back | broken guard: free / next blow s | time s |
|---|---|---|---|---|---|---|---|---|---|---|
| barrow_king | 1 | plain | 0.75 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.72 |
| barrow_king | 1 | heavy | 1.27 | hit, 42% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.24 |
| barrow_king | 2 | plain | 0.69 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.66 |
| barrow_king | 2 | sweep | 1.04 | hit, 37% health, 0% wind | guard_break, 0% health, 46% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.65 | 1.01 |
| barrow_king | 2 | heavy | 1.17 | hit, 50% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.14 |
| barrow_king | 3 | plain (dark) | 0.55 | hit, 31% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| barrow_king | 3 | heavy (dark) | 0.98 | hit, 46% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.95 |
| barrow_king | 3 | heavy, turns to sweep | 0.78 | hit, 40% health, 0% wind | guard_break, 0% health, 52% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.55 | 0.75 |
  barrow_king: a draugr, rondel_dagger in the hero's hand, 8 kinds of blow, 28144 ms
| bone_lich | 1 | plain | 0.90 | hit, 18% health, 0% wind | blocked, 2% health, 8% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.87 |
| bone_lich | 1 | heavy | 1.53 | hit, 36% health, 0% wind | blocked, 3% health, 14% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.50 |
| bone_lich | 2 | plain | 0.85 | hit, 21% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.82 |
| bone_lich | 2 | gaze | 1.37 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.37 |
| bone_lich | 3 | plain | 0.79 | hit, 23% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.76 |
| bone_lich | 3 | sweep | 1.19 | hit, 32% health, 0% wind | guard_break, 0% health, 38% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.90 | 1.16 |
| bone_lich | 3 | heavy | 1.35 | hit, 45% health, 0% wind | blocked, 3% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.32 |
| bone_lich | 3 | heavy, turns to sweep | 0.80 | hit, 34% health, 0% wind | guard_break, 0% health, 41% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.95 | 0.77 |
  bone_lich: a lich, rondel_dagger in the hero's hand, 8 kinds of blow, 16539 ms
| bandit_captain | 1 | plain | 0.55 | hit, 16% health, 0% wind | blocked, 1% health, 6% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| bandit_captain | 1 | heavy | 0.94 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.91 |
| bandit_captain | 2 | plain | 0.51 | hit, 17% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 16% health, 0% wind | - | 0.48 |
| bandit_captain | 2 | sweep | 0.76 | hit, 21% health, 0% wind | guard_break, 0% health, 26% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.35 | 0.73 |
| bandit_captain | 2 | heavy | 0.86 | hit, 29% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.83 |
| bandit_captain | 3 | plain | 0.51 | hit, 18% health, 0% wind | blocked, 2% health, 8% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 18% health, 0% wind | - | 0.48 |
| bandit_captain | 3 | heavy | 0.79 | hit, 30% health, 0% wind | blocked, 3% health, 13% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.76 |
  bandit_captain: a bandit, rondel_dagger in the hero's hand, 7 kinds of blow, 17847 ms
| house_founder | 1 | plain | 0.94 | hit, 21% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.91 |
| house_founder | 1 | heavy | 1.59 | hit, 37% health, 0% wind | blocked, 3% health, 15% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.56 |
| house_founder | 2 | plain | 0.86 | hit, 24% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.83 |
| house_founder | 2 | sweep | 1.29 | hit, 30% health, 0% wind | guard_break, 0% health, 36% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.77 | 1.26 |
| house_founder | 2 | heavy | 1.47 | hit, 40% health, 0% wind | blocked, 3% health, 17% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.44 |
| house_founder | 3 | plain | 0.75 | hit, 24% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.72 |
| house_founder | 3 | heavy | 1.27 | hit, 47% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.24 |
| house_founder | 3 | heavy, turns to sweep | 0.78 | hit, 33% health, 0% wind | guard_break, 0% health, 41% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.65 | 0.75 |
  house_founder: a revenant_soldier, rondel_dagger in the hero's hand, 8 kinds of blow, 21692 ms
| forge_thrall | 1 | plain | 1.26 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.23 |
| forge_thrall | 1 | sweep | 1.89 | hit, 31% health, 0% wind | guard_break, 0% health, 39% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.97 | 1.86 |
| forge_thrall | 1 | heavy | 2.14 | hit, 45% health, 0% wind | blocked, 4% health, 18% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 2.11 |
| forge_thrall | 2 | plain | 1.14 | hit, 27% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.11 |
| forge_thrall | 2 | heavy | 1.94 | hit, 49% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.91 |
| forge_thrall | 3 | plain | 1.08 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.05 |
| forge_thrall | 3 | sweep | 1.62 | hit, 37% health, 0% wind | guard_break, 0% health, 48% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.75 | 1.59 |
| forge_thrall | 3 | heavy | 1.84 | hit, 47% health, 0% wind | blocked, 4% health, 18% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.81 |
| forge_thrall | 3 | heavy, turns to sweep | 0.79 | hit, 39% health, 0% wind | guard_break, 0% health, 45% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.73 | 0.76 |
  forge_thrall: a stone_giant, rondel_dagger in the hero's hand, 9 kinds of blow, 22043 ms
| smuggler_queen | 1 | plain | 0.55 | hit, 16% health, 0% wind | blocked, 1% health, 6% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| smuggler_queen | 1 | sweep | 0.83 | hit, 20% health, 0% wind | guard_break, 0% health, 25% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.43 | 0.80 |
| smuggler_queen | 1 | heavy | 0.94 | hit, 27% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.91 |
| smuggler_queen | 2 | plain | 0.51 | hit, 18% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.48 |
| smuggler_queen | 2 | heavy | 0.86 | hit, 29% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.83 |
| smuggler_queen | 3 | plain | 0.51 | hit, 18% health, 0% wind | blocked, 2% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.48 |
| smuggler_queen | 3 | sweep | 0.71 | hit, 25% health, 0% wind | guard_break, 0% health, 31% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.40 | 0.68 |
| smuggler_queen | 3 | heavy | 0.80 | hit, 31% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.77 |
| smuggler_queen | 3 | heavy, turns to sweep | 0.78 | hit, 24% health, 0% wind | guard_break, 0% health, 30% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.32 | 0.75 |
  smuggler_queen: a wreckers, rondel_dagger in the hero's hand, 9 kinds of blow, 28533 ms
| goblin_warchief | 1 | plain | 0.60 | hit, 17% health, 0% wind | blocked, 1% health, 6% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.57 |
| goblin_warchief | 1 | heavy | 1.02 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.99 |
| goblin_warchief | 2 | plain | 0.54 | hit, 17% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 18% health, 0% wind | - | 0.51 |
| goblin_warchief | 2 | sweep | 0.81 | hit, 25% health, 0% wind | guard_break, 0% health, 28% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.33 | 0.78 |
| goblin_warchief | 2 | heavy | 0.92 | hit, 33% health, 0% wind | blocked, 3% health, 13% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.89 |
| goblin_warchief | 3 | plain | 0.51 | hit, 20% health, 0% wind | blocked, 2% health, 8% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 20% health, 0% wind | - | 0.48 |
| goblin_warchief | 3 | heavy | 0.84 | hit, 31% health, 0% wind | blocked, 3% health, 13% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.81 |
  goblin_warchief: a goblin_tribe, rondel_dagger in the hero's hand, 7 kinds of blow, 18944 ms
| pillar_troll | 1 | plain | 0.90 | hit, 25% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.87 |
| pillar_troll | 1 | heavy | 1.53 | hit, 42% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.50 |
| pillar_troll | 2 | plain | 0.85 | hit, 26% health, 0% wind | blocked, 2% health, 10% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.82 |
| pillar_troll | 2 | heavy | 1.45 | hit, 49% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.42 |
| pillar_troll | 3 | plain | 0.81 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.78 |
| pillar_troll | 3 | sweep | 1.22 | hit, 37% health, 0% wind | guard_break, 0% health, 47% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.20 | 1.19 |
| pillar_troll | 3 | heavy | 1.38 | hit, 47% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.35 |
| pillar_troll | 3 | heavy, turns to sweep | 0.79 | hit, 40% health, 0% wind | guard_break, 0% health, 46% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.13 | 0.76 |
  pillar_troll: a cave_troll, rondel_dagger in the hero's hand, 8 kinds of blow, 19792 ms
| rat_king | 1 | plain | 0.51 | hit, 15% health, 0% wind | blocked, 1% health, 6% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.48 |
| rat_king | 1 | sweep | 0.75 | hit, 18% health, 0% wind | guard_break, 0% health, 23% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.27 | 0.72 |
| rat_king | 1 | heavy | 0.85 | hit, 26% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.82 |
| rat_king | 2 | plain (dark) | 0.55 | hit, 17% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| rat_king | 2 | heavy (dark) | 0.67 | hit, 28% health, 0% wind | blocked, 2% health, 12% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.64 |
  rat_king: a rat_king, rondel_dagger in the hero's hand, 5 kinds of blow, 20155 ms
| den_mother | 1 | plain | 0.75 | hit, 25% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.72 |
| den_mother | 1 | heavy | 1.27 | hit, 42% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.24 |
| den_mother | 2 | plain | 0.64 | hit, 31% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.61 |
| den_mother | 2 | sweep | 0.96 | hit, 44% health, 0% wind | guard_break, 0% health, 50% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.78 | 0.93 |
| den_mother | 2 | heavy | 1.08 | hit, 46% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.05 |
  den_mother: a cave_bear, rondel_dagger in the hero's hand, 5 kinds of blow, 19565 ms
| deep_serpent | 1 | plain | 0.65 | hit, 20% health, 0% wind | blocked, 2% health, 8% wind | 0.13 to 0.03 | 0.28 to 0.03 | hit, 20% health, 0% wind | - | 0.62 |
| deep_serpent | 1 | sweep | 0.98 | hit, 25% health, 0% wind | guard_break, 0% health, 31% wind | none | 0.28 to 0.03 | hit, 26% health, 0% wind | 0.90 / 1.77 | 0.95 |
| deep_serpent | 1 | heavy | 1.10 | hit, 34% health, 0% wind | blocked, 3% health, 14% wind | 0.10 to 0.03 | 0.28 to 0.03 | hit, 34% health, 0% wind | - | 1.07 |
| deep_serpent | 2 | plain | 0.60 | hit, 22% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.28 to 0.03 | hit, 22% health, 0% wind | - | 0.57 |
| deep_serpent | 2 | heavy | 1.02 | hit, 41% health, 0% wind | blocked, 3% health, 16% wind | 0.13 to 0.03 | 0.28 to 0.03 | hit, 38% health, 0% wind | - | 0.99 |
| deep_serpent | 3 | plain | 0.56 | hit, 23% health, 0% wind | blocked, 2% health, 10% wind | 0.10 to 0.03 | 0.28 to 0.03 | hit, 24% health, 0% wind | - | 0.53 |
| deep_serpent | 3 | sweep | 0.84 | hit, 33% health, 0% wind | guard_break, 0% health, 40% wind | none | 0.28 to 0.03 | hit, 31% health, 0% wind | 0.90 / 1.72 | 0.81 |
| deep_serpent | 3 | heavy | 0.95 | hit, 41% health, 0% wind | blocked, 4% health, 18% wind | 0.10 to 0.03 | 0.28 to 0.03 | hit, 44% health, 0% wind | - | 0.92 |
| deep_serpent | 3 | heavy, turns to sweep | 0.78 | hit, 33% health, 0% wind | guard_break, 0% health, 41% wind | none | 0.28 to 0.03 | hit, 32% health, 0% wind | 0.90 / 1.67 | 0.75 |
  deep_serpent: a giant_serpent, flanged_mace in the hero's hand, 9 kinds of blow, 27519 ms
| naga_oracle | 1 | plain | 0.65 | hit, 21% health, 0% wind | blocked, 2% health, 8% wind | 0.13 to 0.03 | 0.33 to 0.03 | hit, 21% health, 0% wind | - | 0.62 |
| naga_oracle | 1 | gaze | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.20 |
| naga_oracle | 1 | heavy | 1.10 | hit, 35% health, 0% wind | blocked, 3% health, 14% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.07 |
| naga_oracle | 2 | plain | 0.61 | hit, 22% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 23% health, 0% wind | - | 0.58 |
| naga_oracle | 2 | sweep | 0.92 | hit, 31% health, 0% wind | guard_break, 0% health, 36% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.60 | 0.89 |
| naga_oracle | 2 | heavy | 1.04 | hit, 40% health, 0% wind | blocked, 3% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.01 |
| naga_oracle | 3 | plain | 0.56 | hit, 24% health, 0% wind | blocked, 2% health, 10% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 25% health, 0% wind | - | 0.53 |
| naga_oracle | 3 | gaze | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.20 |
| naga_oracle | 3 | heavy | 0.95 | hit, 41% health, 0% wind | blocked, 3% health, 16% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.92 |
| naga_oracle | 3 | heavy, turns to sweep | 0.78 | hit, 31% health, 0% wind | guard_break, 0% health, 40% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.47 | 0.75 |
  naga_oracle: a naga, rondel_dagger in the hero's hand, 10 kinds of blow, 17896 ms
| flood_spirit | 1 | plain | 0.90 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.87 |
| flood_spirit | 1 | sweep | 1.35 | hit, 31% health, 0% wind | guard_break, 0% health, 39% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.25 | 1.32 |
| flood_spirit | 1 | heavy | 1.53 | hit, 43% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.50 |
| flood_spirit | 2 | plain (dark) | 0.71 | hit, 29% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.68 |
| flood_spirit | 2 | heavy (dark) | 1.28 | hit, 50% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.25 |
| flood_spirit | 2 | heavy, turns to sweep | 0.79 | hit, 36% health, 0% wind | guard_break, 0% health, 46% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.13 | 0.76 |
  flood_spirit: a flood_spirit, rondel_dagger in the hero's hand, 6 kinds of blow, 24236 ms
| obsidian_warden | 1 | plain | 0.90 | hit, 25% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.87 |
| obsidian_warden | 1 | heavy | 1.53 | hit, 42% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.50 |
| obsidian_warden | 2 | plain | 0.85 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.82 |
| obsidian_warden | 2 | sweep | 1.28 | hit, 39% health, 0% wind | guard_break, 0% health, 44% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.18 | 1.25 |
| obsidian_warden | 2 | heavy | 1.45 | hit, 46% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.42 |
| obsidian_warden | 3 | plain | 0.81 | hit, 29% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.78 |
| obsidian_warden | 3 | heavy | 1.38 | hit, 47% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.35 |
| obsidian_warden | 3 | heavy, turns to sweep | 0.79 | hit, 42% health, 0% wind | guard_break, 0% health, 48% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.13 | 0.76 |
  obsidian_warden: a obsidian_golem, rondel_dagger in the hero's hand, 8 kinds of blow, 16873 ms
| ember_wyrm | 1 | plain | 0.75 | hit, 21% health, 0% wind | blocked, 2% health, 8% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 21% health, 0% wind | - | 0.72 |
| ember_wyrm | 1 | sweep | 1.13 | hit, 26% health, 0% wind | guard_break, 0% health, 32% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.13 | 1.10 |
| ember_wyrm | 1 | heavy | 1.28 | hit, 37% health, 0% wind | blocked, 3% health, 14% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.25 |
| ember_wyrm | 2 | plain | 0.69 | hit, 23% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 22% health, 0% wind | - | 0.66 |
| ember_wyrm | 2 | heavy | 1.17 | hit, 41% health, 0% wind | blocked, 3% health, 16% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.14 |
| ember_wyrm | 3 | plain | 0.65 | hit, 24% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 26% health, 0% wind | - | 0.62 |
| ember_wyrm | 3 | sweep | 0.97 | hit, 32% health, 0% wind | guard_break, 0% health, 41% wind | none | 0.33 to 0.03 | hit, 34% health, 0% wind | 0.90 / 1.97 | 0.94 |
| ember_wyrm | 3 | heavy | 1.10 | hit, 39% health, 0% wind | blocked, 3% health, 15% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 38% health, 0% wind | - | 1.07 |
| ember_wyrm | 3 | heavy, turns to sweep | 0.78 | hit, 34% health, 0% wind | guard_break, 0% health, 39% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.95 | 0.75 |
  ember_wyrm: a salamander_drake, rondel_dagger in the hero's hand, 9 kinds of blow, 23823 ms
| basilisk | 1 | plain | 0.90 | hit, 21% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.33 to 0.03 | hit, 21% health, 0% wind | - | 0.87 |
| basilisk | 1 | heavy | 1.53 | hit, 35% health, 0% wind | blocked, 3% health, 15% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 36% health, 0% wind | - | 1.50 |
| basilisk | 2 | plain | 0.85 | hit, 23% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 23% health, 0% wind | - | 0.82 |
| basilisk | 2 | gaze | 1.37 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | hit, 20% health, 50% wind | - | 1.37 |
| basilisk | 2 | sweep | 1.28 | hit, 32% health, 0% wind | guard_break, 0% health, 37% wind | none | 0.33 to 0.03 | hit, 31% health, 0% wind | 0.90 / 2.18 | 1.25 |
| basilisk | 3 | plain | 0.81 | hit, 26% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 25% health, 0% wind | - | 0.78 |
| basilisk | 3 | gaze | 1.30 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | hit, 20% health, 50% wind | - | 1.30 |
| basilisk | 3 | sweep | 1.22 | hit, 34% health, 0% wind | guard_break, 0% health, 41% wind | none | 0.33 to 0.03 | hit, 36% health, 0% wind | 0.90 / 2.20 | 1.19 |
| basilisk | 3 | sweep, turns to heavy | 0.78 | hit, 47% health, 0% wind | blocked, 4% health, 19% wind | 0.13 to 0.03 | 0.33 to 0.03 | hit, 43% health, 0% wind | - | 0.75 |
  basilisk: a sand_wyrm, rondel_dagger in the hero's hand, 9 kinds of blow, 46076 ms
| bog_hag | 1 | plain | 0.80 | hit, 23% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.77 |
| bog_hag | 1 | gaze | 1.28 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.28 |
| bog_hag | 1 | sweep | 1.20 | hit, 29% health, 0% wind | guard_break, 0% health, 36% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.80 | 1.17 |
| bog_hag | 2 | plain (dark) | 0.64 | hit, 25% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.61 |
| bog_hag | 2 | heavy (dark) | 1.15 | hit, 44% health, 0% wind | blocked, 4% health, 18% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.12 |
| bog_hag | 3 | plain | 0.69 | hit, 26% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.66 |
| bog_hag | 3 | gaze | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.20 |
| bog_hag | 3 | sweep | 1.03 | hit, 36% health, 0% wind | guard_break, 0% health, 45% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.77 | 1.00 |
| bog_hag | 3 | sweep, turns to heavy | 0.78 | hit, 45% health, 0% wind | blocked, 4% health, 17% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.75 |
  bog_hag: a hag, rondel_dagger in the hero's hand, 9 kinds of blow, 27201 ms
| roost_dragon | 1 | plain | 0.95 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 0.92 |
| roost_dragon | 1 | sweep | 1.42 | hit, 31% health, 0% wind | guard_break, 0% health, 40% wind | none | 0.28 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.32 | 1.39 |
| roost_dragon | 1 | heavy | 1.61 | hit, 43% health, 0% wind | blocked, 3% health, 17% wind | 0.13 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 1.58 |
| roost_dragon | 2 | plain | 0.89 | hit, 29% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 0.86 |
| roost_dragon | 2 | heavy | 1.52 | hit, 47% health, 0% wind | blocked, 4% health, 18% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 1.49 |
| roost_dragon | 3 | plain (dark) | 0.74 | hit, 32% health, 0% wind | blocked, 3% health, 13% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 0.71 |
| roost_dragon | 3 | sweep (dark) | 1.15 | hit, 42% health, 0% wind | guard_break, 0% health, 50% wind | none | 0.28 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.08 | 1.12 |
| roost_dragon | 3 | heavy (dark) | 1.32 | hit, 47% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 1.29 |
| roost_dragon | 3 | heavy, turns to sweep | 0.79 | hit, 40% health, 0% wind | guard_break, 0% health, 51% wind | none | 0.28 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.22 | 0.76 |
  roost_dragon: a hearth_drake, flanged_mace in the hero's hand, 9 kinds of blow, 27675 ms
| hive_queen | 1 | plain | 0.51 | hit, 17% health, 0% wind | blocked, 1% health, 6% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.48 |
| hive_queen | 1 | sweep | 0.75 | hit, 21% health, 0% wind | guard_break, 0% health, 23% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.27 | 0.72 |
| hive_queen | 1 | heavy | 0.85 | hit, 28% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.82 |
| hive_queen | 2 | plain (dark) | 0.55 | hit, 19% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| hive_queen | 2 | heavy (dark) | 0.65 | hit, 29% health, 0% wind | blocked, 2% health, 11% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.62 |
| hive_queen | 2 | heavy, turns to sweep | 0.78 | hit, 25% health, 0% wind | guard_break, 0% health, 28% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.22 | 0.75 |
  hive_queen: a wasp_queen, rondel_dagger in the hero's hand, 6 kinds of blow, 20699 ms
| gaoler | 1 | plain | 0.75 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.72 |
| gaoler | 1 | heavy | 1.27 | hit, 44% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.24 |
| gaoler | 2 | plain | 0.69 | hit, 27% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.66 |
| gaoler | 2 | sweep | 1.04 | hit, 34% health, 0% wind | guard_break, 0% health, 42% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.65 | 1.01 |
| gaoler | 2 | heavy | 1.17 | hit, 48% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.14 |
| gaoler | 3 | plain (dark) | 0.55 | hit, 30% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| gaoler | 3 | heavy (dark) | 1.00 | hit, 47% health, 0% wind | blocked, 4% health, 19% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.97 |
| gaoler | 3 | heavy, turns to sweep | 0.78 | hit, 40% health, 0% wind | guard_break, 0% health, 47% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.55 | 0.75 |
  gaoler: a revenant_soldier, rondel_dagger in the hero's hand, 8 kinds of blow, 23461 ms
| grey_lady | 1 | plain | 0.75 | hit, 23% health, 0% wind | blocked, 2% health, 9% wind | 0.13 to 0.03 | 0.33 to 0.03 | hit, 21% health, 0% wind | - | 0.72 |
| grey_lady | 1 | gaze | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | hit, 20% health, 50% wind | - | 1.20 |
| grey_lady | 1 | heavy | 1.27 | hit, 37% health, 0% wind | blocked, 3% health, 16% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 37% health, 0% wind | - | 1.24 |
| grey_lady | 2 | plain (dark) | 0.59 | hit, 25% health, 0% wind | blocked, 2% health, 9% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 25% health, 0% wind | - | 0.56 |
| grey_lady | 2 | sweep (dark) | 0.94 | hit, 34% health, 0% wind | guard_break, 0% health, 37% wind | none | 0.33 to 0.03 | hit, 31% health, 0% wind | 0.90 / 1.55 | 0.91 |
| grey_lady | 2 | heavy (dark) | 1.07 | hit, 44% health, 0% wind | blocked, 4% health, 18% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 45% health, 0% wind | - | 1.04 |
| grey_lady | 3 | plain | 0.65 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 25% health, 0% wind | - | 0.61 |
| grey_lady | 3 | gaze | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | hit, 20% health, 50% wind | - | 1.20 |
| grey_lady | 3 | heavy | 1.10 | hit, 47% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 45% health, 0% wind | - | 1.07 |
| grey_lady | 3 | heavy, turns to sweep | 0.78 | hit, 35% health, 0% wind | guard_break, 0% health, 41% wind | none | 0.33 to 0.03 | hit, 33% health, 0% wind | 0.90 / 1.55 | 0.75 |
  grey_lady: a revenant_soldier, rondel_dagger in the hero's hand, 10 kinds of blow, 30420 ms
| rime_wight | 1 | plain | 1.20 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.17 |
| rime_wight | 1 | heavy | 2.04 | hit, 42% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 2.01 |
| rime_wight | 2 | plain | 1.10 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.07 |
| rime_wight | 2 | sweep | 1.66 | hit, 37% health, 0% wind | guard_break, 0% health, 46% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.75 | 1.63 |
| rime_wight | 2 | heavy | 1.88 | hit, 50% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.85 |
| rime_wight | 3 | plain (dark) | 0.93 | hit, 29% health, 0% wind | blocked, 2% health, 11% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.90 |
| rime_wight | 3 | heavy (dark) | 1.65 | hit, 46% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 1.62 |
| rime_wight | 3 | heavy, turns to sweep | 0.79 | hit, 39% health, 0% wind | guard_break, 0% health, 50% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.67 | 0.76 |
  rime_wight: a frost_giant, rondel_dagger in the hero's hand, 8 kinds of blow, 31613 ms
| thorn_queen | 1 | plain | 0.90 | hit, 25% health, 0% wind | blocked, 2% health, 10% wind | 0.13 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 0.87 |
| thorn_queen | 1 | gaze | 1.44 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.44 |
| thorn_queen | 1 | heavy | 1.53 | hit, 42% health, 0% wind | blocked, 4% health, 17% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 1.50 |
| thorn_queen | 2 | plain | 0.83 | hit, 27% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 0.80 |
| thorn_queen | 2 | sweep | 1.24 | hit, 37% health, 0% wind | guard_break, 0% health, 43% wind | none | 0.28 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.18 | 1.21 |
| thorn_queen | 2 | heavy | 1.41 | hit, 49% health, 0% wind | blocked, 4% health, 20% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 1.38 |
| thorn_queen | 3 | plain (dark) | 0.67 | hit, 28% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 0.64 |
| thorn_queen | 3 | gaze (dark) | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.20 |
| thorn_queen | 3 | heavy (dark) | 1.22 | hit, 50% health, 0% wind | blocked, 4% health, 20% wind | 0.13 to 0.03 | 0.28 to 0.03 | missed, 0% health, 0% wind | - | 1.19 |
| thorn_queen | 3 | heavy, turns to sweep | 0.80 | hit, 39% health, 0% wind | guard_break, 0% health, 50% wind | none | 0.28 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.17 | 0.77 |
  thorn_queen: a green_man, flanged_mace in the hero's hand, 10 kinds of blow, 27315 ms
| sapper_captain | 1 | plain | 0.55 | hit, 16% health, 0% wind | blocked, 1% health, 6% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| sapper_captain | 1 | heavy | 0.94 | hit, 28% health, 0% wind | blocked, 2% health, 11% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.91 |
| sapper_captain | 2 | plain | 0.51 | hit, 17% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 16% health, 0% wind | - | 0.48 |
| sapper_captain | 2 | sweep | 0.76 | hit, 21% health, 0% wind | guard_break, 0% health, 26% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.35 | 0.73 |
| sapper_captain | 2 | heavy | 0.86 | hit, 29% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.83 |
| sapper_captain | 3 | plain | 0.51 | hit, 17% health, 0% wind | blocked, 2% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | hit, 17% health, 0% wind | - | 0.48 |
| sapper_captain | 3 | heavy | 0.80 | hit, 30% health, 0% wind | blocked, 3% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.77 |
| sapper_captain | 3 | heavy, turns to sweep | 0.78 | hit, 25% health, 0% wind | guard_break, 0% health, 28% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.32 | 0.75 |
  sapper_captain: a tyrant_guard, rondel_dagger in the hero's hand, 8 kinds of blow, 18921 ms
| cult_hierophant | 1 | plain | 0.60 | hit, 17% health, 0% wind | blocked, 1% health, 6% wind | 0.13 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.57 |
| cult_hierophant | 1 | heavy | 1.02 | hit, 29% health, 0% wind | blocked, 2% health, 12% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.99 |
| cult_hierophant | 2 | plain | 0.55 | hit, 17% health, 0% wind | blocked, 1% health, 7% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| cult_hierophant | 2 | gaze | 1.20 | hit, 20% health, 50% wind | blocked, 0% health, 50% wind | no | hit, 0% health, 0% wind (turned) | missed, 20% health, 50% wind | - | 1.20 |
| cult_hierophant | 3 | plain (dark) | 0.55 | hit, 19% health, 0% wind | blocked, 2% health, 8% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.52 |
| cult_hierophant | 3 | sweep (dark) | 0.67 | hit, 27% health, 0% wind | guard_break, 0% health, 32% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.38 | 0.64 |
| cult_hierophant | 3 | heavy (dark) | 0.78 | hit, 32% health, 0% wind | blocked, 3% health, 13% wind | 0.10 to 0.03 | 0.33 to 0.03 | missed, 0% health, 0% wind | - | 0.75 |
| cult_hierophant | 3 | heavy, turns to sweep | 0.78 | hit, 27% health, 0% wind | guard_break, 0% health, 33% wind | none | 0.33 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.32 | 0.75 |
  cult_hierophant: a serpent_cult, rondel_dagger in the hero's hand, 8 kinds of blow, 26253 ms
  [PASS] BA0 every boss could be stood before (25 bosses, 201 kinds of blow) -- []
  [PASS] BA1 every blow hurts one who stands -- []
  [PASS] BA2 every blow can be dodged, a gaze turned from -- []
  [PASS] BA3 what is not shown as unguardable can be held and parried -- []
  [PASS] BA4 in every phase a parry, a dodge and a guard each answer something -- []
  [PASS] BA5 a broken guard is up again before the next blow lands -- []
  [PASS] BA6 every blow is seen 0.25 s before the last moment to answer it -- []
  [PASS] BA7 no blow is shown for less than 0.51 s, none in the dark for less than 0.55 -- []
  [PASS] BF1 planted: a boss no guard and no parry holds is named -- ["barrow_king/1: no parry", "barrow_king/1: no guard"]
  [PASS] BF2 planted: a boss who shows nothing is named -- ["barrow_king/1 plain: 0.07 s", "barrow_king/1 heavy: 0.07 s"]
SUMMARY: 10/10 PASS, 0 FAIL
```

test_vault_warden_answers_--player-session:
```
  [PASS] BA0 he is taken on
  [PASS] BA0 there is floor before him
| boss | phase | blow | shown s | stands | guards | parry, s before | dodge, s before | walks back | broken guard: free / next blow s | time s |
|---|---|---|---|---|---|---|---|---|---|---|
| vault_warden | 1 | overhead | 0.94 | hit, 19% health, 0% wind | blocked, 5% health, 8% wind | 0.08 to 0.03 | 0.13 to 0.03 | missed, 0% health, 0% wind | - | 0.91 |
| vault_warden | 1 | left_cut | 0.68 | hit, 13% health, 0% wind | blocked, 3% health, 5% wind | 0.08 to 0.03 | 0.13 to 0.03 | missed, 0% health, 0% wind | - | 0.65 |
| vault_warden | 1 | thrust | 0.79 | hit, 17% health, 0% wind | blocked, 4% health, 6% wind | 0.08 to 0.03 | 0.13 to 0.03 | hit, 16% health, 0% wind | - | 0.76 |
| vault_warden | 1 | right_cut | 0.68 | hit, 13% health, 0% wind | blocked, 3% health, 5% wind | 0.08 to 0.03 | 0.13 to 0.03 | missed, 0% health, 0% wind | - | 0.65 |
| vault_warden | 1 | great_sweep | 1.35 | hit, 24% health, 0% wind | guard_break, 0% health, 29% wind | none | 0.13 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.90 | 1.32 |
| vault_warden | 2 | great_sweep | 1.19 | hit, 26% health, 0% wind | guard_break, 0% health, 35% wind | none | 0.13 to 0.03 | missed, 0% health, 0% wind | 0.90 / 1.60 | 1.16 |
| vault_warden | 2 | thrust | 0.69 | hit, 19% health, 0% wind | blocked, 5% health, 8% wind | 0.08 to 0.03 | 0.13 to 0.03 | hit, 19% health, 0% wind | - | 0.66 |
| vault_warden | 2 | left_cut | 0.59 | hit, 15% health, 0% wind | blocked, 4% health, 6% wind | 0.08 to 0.03 | 0.13 to 0.03 | missed, 0% health, 0% wind | - | 0.56 |
| vault_warden | 2 | right_cut | 0.59 | hit, 14% health, 0% wind | blocked, 4% health, 6% wind | 0.08 to 0.03 | 0.13 to 0.03 | missed, 0% health, 0% wind | - | 0.56 |
| vault_warden | 2 | overhead | 0.83 | hit, 23% health, 0% wind | blocked, 6% health, 9% wind | 0.08 to 0.03 | 0.13 to 0.03 | missed, 0% health, 0% wind | - | 0.80 |
| vault_warden | 2 | overhead, turns to great_sweep | 0.78 | hit, 27% health, 0% wind | guard_break, 0% health, 32% wind | none | 0.13 to 0.03 | missed, 0% health, 0% wind | 0.90 / 2.10 | 0.75 |
  [PASS] BA1 every blow hurts one who stands (11 blows)
  [PASS] BA2 every blow can be dodged (11 blows)
  [PASS] BA3 what is not shown as unguardable can be held and parried (11 blows)
  [PASS] BA4 in every phase a parry, a dodge and a guard each answer something (11 blows)
  [PASS] BA5 a broken guard is up again before the next blow lands (11 blows)
  [PASS] BA6 every blow is seen in time to answer it (11 blows)
  [PASS] BA7 no blow is shown for less than 0.51 s (11 blows)
  [PASS] BP the false overhead is drawn as the great sweep once it has turned
  [PASS] BF1 planted: a Warden no guard and no parry holds is named
  [PASS] BF2 planted: a Warden who shows nothing is named
SUMMARY: 12/12 PASS, 0 FAIL
```

test_db_bots:
```
  [PASS] BT1 the full sample is every kind x every size band (25 x 4)
  [PASS] BT1 planted: a kind added to the data is sampled
  [PASS] BT1 planted: a den size band in the rules is sampled (the record asks for it)
  [PASS] BT1 the CI sample draws from the theme's kinds -- 8 rows
  [PASS] BT2 a clean result set keeps to every band
  [PASS] BT2 planted fault for B1 is caught (and only that band) -- { "B1": 1 }
  [PASS] BT2 planted fault for B2 is caught (and only that band) -- { "B2": 1 }
  [PASS] BT2 planted fault for B3 is caught (and only that band) -- { "B3": 1 }
  [PASS] BT2 planted fault for B4 is caught (and only that band) -- { "B4": 1 }
  [PASS] BT2 planted fault for B5 is caught (and only that band) -- { "B5": 1 }
  [PASS] BT2 planted fault for B6 is caught (and only that band) -- { "B6": 1 }
  [PASS] BT2 planted fault for B7 is caught (and only that band) -- { "B7": 1 }
  [PASS] BT2 planted fault for B8 is caught (and only that band) -- { "B8": 1 }
  [PASS] BT2 planted fault for B9 is caught (and only that band) -- { "B9": 1 }
  [PASS] BT2 planted: a known fault is listed for its own kind and still caught for any other -- [{ &"band": "B1", &"site_id": "x_steady", &"what": "steady did not clear a tier-1 sample (cleared)" }] / { "B1": 1 }
  [PASS] BT7 the guard's fall slays the guard's pack, not the boss's -- 0/R4/ghast / planted 0/R2/ghast
  [PASS] BT3 the CI sample was played: 8 samples x 3 skills
  [PASS] BT3 the sample keeps to the bands -- []
| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | den | 1 | novice | no (gave_up) | 0.8 | 4 | 0 | 3/3 | 0 (0) | 6/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 2 | 0 |
| barrow | den | 1 | steady | yes | 1.5 | 1 | 0 | 3/3 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| barrow | den | 1 | expert | yes | 1.2 | 0 | 0 | 2/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| barrow | hold | 1 | novice | no (gave_up) | 2.2 | 4 | 0 | 8/3 | 0 (0) | 16/6 | 0 | 0/0/0 of 0 | yes/no | 0 + 6 | 0 |
| barrow | hold | 1 | steady | yes | 3.6 | 0 | 1 | 8/3 | 0 (0) | 12/7 | 0 | 0/0/0 of 0 | yes/yes | 1 + 9 | 0 |
| barrow | hold | 1 | expert | yes | 2.5 | 0 | 0 | 3/3 | 0 (0) | 2/7 | 0 | 0/0/0 of 0 | yes/yes | 0 + 9 | 0 |
| beast_nest | den | 1 | novice | yes | 1.0 | 0 | 0 | 1/3 | 0 (0) | 2/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| beast_nest | den | 1 | steady | yes | 1.3 | 0 | 0 | 3/3 | 0 (0) | 2/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| beast_nest | den | 1 | expert | yes | 1.2 | 0 | 0 | 0/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| beast_nest | hold | 1 | novice | yes | 1.7 | 2 | 0 | 5/3 | 0 (0) | 6/4 | 0 | 0/0/0 of 0 | yes/yes | 3 + 4 | 0 |
| beast_nest | hold | 1 | steady | yes | 2.9 | 1 | 0 | 7/3 | 0 (0) | 4/5 | 0 | 1/0/0 of 1 | yes/yes | 3 + 4 | 0 |
| beast_nest | hold | 1 | expert | yes | 2.1 | 0 | 0 | 3/3 | 0 (0) | 2/4 | 0 | 0/0/0 of 0 | yes/yes | 2 + 4 | 0 |
| catacomb | den | 1 | novice | no (gave_up) | 0.6 | 4 | 0 | 3/3 | 0 (0) | 5/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| catacomb | den | 1 | steady | yes | 1.0 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| catacomb | den | 1 | expert | yes | 1.0 | 0 | 0 | 2/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| catacomb | hold | 1 | novice | no (gave_up) | 2.2 | 4 | 0 | 5/3 | 0 (0) | 23/5 | 0 | 0/0/1 of 1 | no/no | 1 + 5 | 0 |
| catacomb | hold | 1 | steady | yes | 2.5 | 0 | 0 | 4/3 | 0 (0) | 10/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| catacomb | hold | 1 | expert | yes | 2.5 | 0 | 0 | 2/3 | 0 (0) | 12/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| cave | den | 1 | novice | yes | 0.7 | 1 | 0 | 1/3 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| cave | den | 1 | steady | yes | 0.6 | 0 | 0 | 3/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| cave | den | 1 | expert | yes | 0.6 | 0 | 0 | 1/3 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| cave | hold | 1 | novice | yes | 2.4 | 1 | 0 | 8/3 | 0 (0) | 11/5 | 0 | 0/0/1 of 1 | yes/yes | 2 + 6 | 0 |
| cave | hold | 1 | steady | yes | 2.5 | 0 | 0 | 5/3 | 0 (0) | 2/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 6 | 0 |
| cave | hold | 1 | expert | yes | 2.4 | 0 | 0 | 2/3 | 0 (0) | 4/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 6 | 0 |
  [PASS] BT4 every run's progress is the save's own (over the CommandBus) -- []
  [PASS] BT5 the same sample, seed and skill play the same run -- []
  [PASS] BT6 every delve setting is a parameter the bots read (4)
SUMMARY: 21/21 PASS, 0 FAIL (371433 ms)
```

views_barrow_king:
```
V|barrow_king|1|plain|0.75|arming_sword|tp|0.192|0.025|0.308|0.025|93|100
V|barrow_king|1|plain|0.75|arming_sword|fp|0.142|0.025|0.125|0.025|82|76
V|barrow_king|1|plain|0.75|arming_sword|eq|0.192|0.025|0.308|0.025|93|100
V|barrow_king|1|plain|0.75|rondel_dagger|tp|0.175|0.025|0.392|0.025|90|100
V|barrow_king|1|plain|0.75|rondel_dagger|fp|0.142|0.025|0.142|0.025|82|82
V|barrow_king|1|plain|0.75|rondel_dagger|eq|0.175|0.025|0.392|0.025|90|100
V|barrow_king|1|plain|0.75|great_dane_axe|tp|0.125|0.025|0.275|0.025|76|99
V|barrow_king|1|plain|0.75|great_dane_axe|fp|0.092|0.025|0.092|0.025|60|60
V|barrow_king|1|plain|0.75|great_dane_axe|eq|0.125|0.025|0.275|0.025|76|99
V|barrow_king|1|plain|0.75|ash_spear|tp|0.142|0.025|0.292|0.025|82|100
V|barrow_king|1|plain|0.75|ash_spear|fp|0.092|0.025|0.125|0.025|60|76
V|barrow_king|1|plain|0.75|ash_spear|eq|0.142|0.025|0.292|0.025|82|100
V|barrow_king|1|heavy|1.27|arming_sword|tp|0.175|0.008|0.292|0.008|93|100
V|barrow_king|1|heavy|1.27|arming_sword|fp|0.125|0.008|0.108|0.008|82|76
V|barrow_king|1|heavy|1.27|arming_sword|eq|0.175|0.008|0.292|0.008|93|100
V|barrow_king|1|heavy|1.27|rondel_dagger|tp|0.158|0.008|0.375|0.008|90|100
V|barrow_king|1|heavy|1.27|rondel_dagger|fp|0.125|0.008|0.125|0.008|82|82
V|barrow_king|1|heavy|1.27|rondel_dagger|eq|0.158|0.008|0.375|0.008|90|100
V|barrow_king|1|heavy|1.27|great_dane_axe|tp|0.108|0.008|0.258|0.008|76|99
V|barrow_king|1|heavy|1.27|great_dane_axe|fp|0.075|0.008|0.075|0.008|60|60
V|barrow_king|1|heavy|1.27|great_dane_axe|eq|0.108|0.008|0.258|0.008|76|99
V|barrow_king|1|heavy|1.27|ash_spear|tp|0.125|0.008|0.275|0.008|82|100
V|barrow_king|1|heavy|1.27|ash_spear|fp|0.075|0.008|0.108|0.008|60|76
V|barrow_king|1|heavy|1.27|ash_spear|eq|0.125|0.008|0.275|0.008|82|100
V|barrow_king|2|plain|0.69|arming_sword|tp|0.175|0.008|0.292|0.008|93|100
V|barrow_king|2|plain|0.69|arming_sword|fp|0.125|0.008|0.108|0.008|82|76
V|barrow_king|2|plain|0.69|arming_sword|eq|0.175|0.008|0.292|0.008|93|100
V|barrow_king|2|plain|0.69|rondel_dagger|tp|0.158|0.008|0.375|0.008|90|100
V|barrow_king|2|plain|0.69|rondel_dagger|fp|0.125|0.008|0.125|0.008|82|82
V|barrow_king|2|plain|0.69|rondel_dagger|eq|0.158|0.008|0.375|0.008|90|100
V|barrow_king|2|plain|0.69|great_dane_axe|tp|0.108|0.008|0.258|0.008|76|99
V|barrow_king|2|plain|0.69|great_dane_axe|fp|0.075|0.008|0.075|0.008|60|60
V|barrow_king|2|plain|0.69|great_dane_axe|eq|0.108|0.008|0.258|0.008|76|99
V|barrow_king|2|plain|0.69|ash_spear|tp|0.125|0.008|0.275|0.008|82|100
V|barrow_king|2|plain|0.69|ash_spear|fp|0.075|0.008|0.108|0.008|60|76
V|barrow_king|2|plain|0.69|ash_spear|eq|0.125|0.008|0.275|0.008|82|100
V|barrow_king|2|sweep|1.04|arming_sword|tp|-|-|0.292|0.008|no guard|100
V|barrow_king|2|sweep|1.04|arming_sword|fp|-|-|0.108|0.008|no guard|76
V|barrow_king|2|sweep|1.04|arming_sword|eq|-|-|0.292|0.008|no guard|100
V|barrow_king|2|sweep|1.04|rondel_dagger|tp|-|-|0.375|0.008|no guard|100
V|barrow_king|2|sweep|1.04|rondel_dagger|fp|-|-|0.125|0.008|no guard|82
V|barrow_king|2|sweep|1.04|rondel_dagger|eq|-|-|0.375|0.008|no guard|100
V|barrow_king|2|sweep|1.04|great_dane_axe|tp|-|-|0.258|0.008|no guard|99
V|barrow_king|2|sweep|1.04|great_dane_axe|fp|-|-|0.075|0.008|no guard|60
V|barrow_king|2|sweep|1.04|great_dane_axe|eq|-|-|0.258|0.008|no guard|99
V|barrow_king|2|sweep|1.04|ash_spear|tp|-|-|0.275|0.008|no guard|100
V|barrow_king|2|sweep|1.04|ash_spear|fp|-|-|0.108|0.008|no guard|76
V|barrow_king|2|sweep|1.04|ash_spear|eq|-|-|0.275|0.008|no guard|100
V|barrow_king|2|heavy|1.17|arming_sword|tp|0.175|0.008|0.292|0.008|93|100
V|barrow_king|2|heavy|1.17|arming_sword|fp|0.125|0.008|0.108|0.008|82|76
V|barrow_king|2|heavy|1.17|arming_sword|eq|0.175|0.008|0.292|0.008|93|100
V|barrow_king|2|heavy|1.17|rondel_dagger|tp|0.158|0.008|0.375|0.008|90|100
V|barrow_king|2|heavy|1.17|rondel_dagger|fp|0.125|0.008|0.125|0.008|82|82
V|barrow_king|2|heavy|1.17|rondel_dagger|eq|0.158|0.008|0.375|0.008|90|100
V|barrow_king|2|heavy|1.17|great_dane_axe|tp|0.108|0.008|0.258|0.008|76|99
V|barrow_king|2|heavy|1.17|great_dane_axe|fp|0.075|0.008|0.075|0.008|60|60
V|barrow_king|2|heavy|1.17|great_dane_axe|eq|0.108|0.008|0.258|0.008|76|99
V|barrow_king|2|heavy|1.17|ash_spear|tp|0.125|0.008|0.275|0.008|82|100
V|barrow_king|2|heavy|1.17|ash_spear|fp|0.075|0.008|0.108|0.008|60|76
V|barrow_king|2|heavy|1.17|ash_spear|eq|0.125|0.008|0.275|0.008|82|100
V|barrow_king|3|plain (dark)|0.55|arming_sword|tp|0.175|0.008|0.292|0.008|93|100
V|barrow_king|3|plain (dark)|0.55|arming_sword|fp|0.125|0.008|0.108|0.008|82|76
V|barrow_king|3|plain (dark)|0.55|arming_sword|eq|0.175|0.008|0.292|0.008|93|100
V|barrow_king|3|plain (dark)|0.55|rondel_dagger|tp|0.158|0.008|0.375|0.008|90|100
V|barrow_king|3|plain (dark)|0.55|rondel_dagger|fp|0.125|0.008|0.125|0.008|82|82
V|barrow_king|3|plain (dark)|0.55|rondel_dagger|eq|0.158|0.008|0.375|0.008|90|100
V|barrow_king|3|plain (dark)|0.55|great_dane_axe|tp|0.108|0.008|0.258|0.008|76|99
V|barrow_king|3|plain (dark)|0.55|great_dane_axe|fp|0.075|0.008|0.075|0.008|60|60
V|barrow_king|3|plain (dark)|0.55|great_dane_axe|eq|0.108|0.008|0.258|0.008|76|99
V|barrow_king|3|plain (dark)|0.55|ash_spear|tp|0.125|0.008|0.275|0.008|82|100
V|barrow_king|3|plain (dark)|0.55|ash_spear|fp|0.075|0.008|0.108|0.008|60|76
V|barrow_king|3|plain (dark)|0.55|ash_spear|eq|0.125|0.008|0.275|0.008|82|100
V|barrow_king|3|heavy (dark)|0.98|arming_sword|tp|0.175|0.008|0.292|0.008|93|100
V|barrow_king|3|heavy (dark)|0.98|arming_sword|fp|0.125|0.008|0.108|0.008|82|76
V|barrow_king|3|heavy (dark)|0.98|arming_sword|eq|0.175|0.008|0.292|0.008|93|100
V|barrow_king|3|heavy (dark)|0.98|rondel_dagger|tp|0.158|0.008|0.375|0.008|90|100
V|barrow_king|3|heavy (dark)|0.98|rondel_dagger|fp|0.125|0.008|0.125|0.008|82|82
V|barrow_king|3|heavy (dark)|0.98|rondel_dagger|eq|0.158|0.008|0.375|0.008|90|100
V|barrow_king|3|heavy (dark)|0.98|great_dane_axe|tp|0.108|0.008|0.258|0.008|76|99
V|barrow_king|3|heavy (dark)|0.98|great_dane_axe|fp|0.075|0.008|0.075|0.008|60|60
V|barrow_king|3|heavy (dark)|0.98|great_dane_axe|eq|0.108|0.008|0.258|0.008|76|99
V|barrow_king|3|heavy (dark)|0.98|ash_spear|tp|0.125|0.008|0.275|0.008|82|100
V|barrow_king|3|heavy (dark)|0.98|ash_spear|fp|0.075|0.008|0.108|0.008|60|76
V|barrow_king|3|heavy (dark)|0.98|ash_spear|eq|0.125|0.008|0.275|0.008|82|100
V|barrow_king|3|heavy, turns to sweep|1.30|arming_sword|tp|-|-|0.308|0.025|no guard|100
V|barrow_king|3|heavy, turns to sweep|1.30|arming_sword|fp|-|-|0.125|0.025|no guard|76
V|barrow_king|3|heavy, turns to sweep|1.30|arming_sword|eq|-|-|0.308|0.025|no guard|100
V|barrow_king|3|heavy, turns to sweep|1.30|rondel_dagger|tp|-|-|0.392|0.025|no guard|100
V|barrow_king|3|heavy, turns to sweep|1.30|rondel_dagger|fp|-|-|0.142|0.025|no guard|82
V|barrow_king|3|heavy, turns to sweep|1.30|rondel_dagger|eq|-|-|0.392|0.025|no guard|100
V|barrow_king|3|heavy, turns to sweep|1.30|great_dane_axe|tp|-|-|0.275|0.025|no guard|99
V|barrow_king|3|heavy, turns to sweep|1.30|great_dane_axe|fp|-|-|0.092|0.025|no guard|60
V|barrow_king|3|heavy, turns to sweep|1.30|great_dane_axe|eq|-|-|0.275|0.025|no guard|99
V|barrow_king|3|heavy, turns to sweep|1.30|ash_spear|tp|-|-|0.292|0.025|no guard|100
V|barrow_king|3|heavy, turns to sweep|1.30|ash_spear|fp|-|-|0.125|0.025|no guard|76
V|barrow_king|3|heavy, turns to sweep|1.30|ash_spear|eq|-|-|0.292|0.025|no guard|100
  [PASS] BVF planted: a dodge that protects for no time is noticed
S|arming_sword|tp|blows 8|dodge met 100 %|parry met 93 %
S|arming_sword|fp|blows 8|dodge met 76 %|parry met 82 %
S|arming_sword|eq|blows 8|dodge met 100 %|parry met 93 %
S|rondel_dagger|tp|blows 8|dodge met 100 %|parry met 90 %
S|rondel_dagger|fp|blows 8|dodge met 82 %|parry met 82 %
S|rondel_dagger|eq|blows 8|dodge met 100 %|parry met 90 %
S|great_dane_axe|tp|blows 8|dodge met 99 %|parry met 76 %
S|great_dane_axe|fp|blows 8|dodge met 60 %|parry met 60 %
S|great_dane_axe|eq|blows 8|dodge met 99 %|parry met 76 %
S|ash_spear|tp|blows 8|dodge met 100 %|parry met 82 %
S|ash_spear|fp|blows 8|dodge met 76 %|parry met 60 %
S|ash_spear|eq|blows 8|dodge met 100 %|parry met 82 %
  [PASS] BV0 the bosses could be stood before (1) -- []
  [PASS] BV1 tp -- []
  [PASS] BV1 eq -- []
  [PASS] BV2 tp -- []
  [PASS] BV2 eq -- []
  [PASS] BV3 tp -- []
  [PASS] BV3 eq -- []
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_db_boss_answers | PASS | 642 | 2.3 |  |
| test_db_bots | PASS | 405 | 2.7 |  |
| test_vault_warden_answers:--player-session | PASS | 82 | 4.2 |  |
| views_barrow_king | PASS | 133 | 2.1 |  |

To come: views_part_1_of_6, views_part_2_of_6, views_part_3_of_6, views_part_4_of_6, views_part_5_of_6, views_part_6_of_6
