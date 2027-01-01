# RES 1231_174211_dungeons-lords-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:57 UTC. claude/prod-dungeons-trial-p4 141b356d2. **Taken by GT7, 17:45 UTC: lords2:--only=blight_source,day_keeper,bandit_captain,house_founder,smuggler_queen,goblin_warchief, --games=old,new,out1,out2, --style=dodge, --halls=5, lords2:--only=rat_king,den_mother,bog_hag,hive_queen,gaoler, --games=old,new,out1,out2, --style=dodge, --halls=5.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## In short
Both lists are through: **all eleven lords fall to the dodger in 5 of 5 halls under every one of the four rules** (220 duels). So the count of wins cannot tell the rules apart; seconds, health left and blows taken can:

- **`out2` is the same duel as `new`, line for line, in 55 of 55 pairs (lord and hall).** The limit of two called ones at a time changes nothing for these lords; I have not looked into why.
- `out1` does bite: it equals `new` in only 17 of 55 pairs.

Mean over five halls: seconds / hero health left % / kit used / taken
| lord | old | new | out1 | out2 |
|---|---|---|---|---|
| rat_king | 67 / 83 / 0.0 / 41 | 74 / 74 / 0.0 / 45 | 63 / 78 / 0.0 / 39 | 74 / 74 / 0.0 / 45 |
| den_mother | 60 / 64 / 0.6 / 34 | 60 / 75 / 0.8 / 33 | 58 / 75 / 0.2 / 31 | 60 / 75 / 0.8 / 33 |
| bog_hag | 56 / 70 / 0.2 / 29 | 58 / 67 / 0.4 / 30 | 56 / 66 / 0.2 / 27 | 58 / 67 / 0.4 / 30 |
| hive_queen | 59 / 63 / 0.0 / 36 | 58 / 81 / 0.6 / 34 | 48 / 75 / 0.2 / 28 | 58 / 81 / 0.6 / 34 |
| gaoler | 54 / 80 / 0.2 / 33 | 86 / 79 / 0.4 / 62 | 53 / 78 / 0.2 / 31 | 86 / 79 / 0.4 / 62 |
| blight_source | 51 / 86 / 0.2 / 24 | 55 / 76 / 0.0 / 27 | 49 / 82 / 0.0 / 21 | 55 / 76 / 0.0 / 27 |
| day_keeper | 53 / 81 / 0.0 / 29 | 54 / 89 / 0.0 / 29 | 51 / 88 / 0.0 / 26 | 54 / 89 / 0.0 / 29 |
| bandit_captain | 45 / 86 / 0.0 / 28 | 45 / 84 / 0.0 / 28 | 44 / 90 / 0.0 / 26 | 45 / 84 / 0.0 / 28 |
| house_founder | 78 / 96 / 0.0 / 22 | 88 / 96 / 0.0 / 27 | 48 / 94 / 0.0 / 22 | 88 / 96 / 0.0 / 27 |
| smuggler_queen | 36 / 61 / 0.4 / 20 | 37 / 59 / 0.4 / 20 | 33 / 63 / 0.2 / 17 | 37 / 59 / 0.4 / 20 |
| goblin_warchief | 49 / 68 / 0.0 / 27 | 59 / 68 / 0.0 / 28 | 45 / 85 / 0.0 / 25 | 59 / 68 / 0.0 / 28 |

## Lines asked for

`lords2:--only=blight_source,day_keeper,bandit_captain,house_founder,smuggler_queen,goblin_warchief --games=old,new,out1,out2 --style=dodge --halls=5`
```
TABLE blight_source { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE day_keeper { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE bandit_captain { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE house_founder { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE smuggler_queen { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE goblin_warchief { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }

DUEL blight_source old/dodge hall 0 escort [1, 2]: won 41 s boss 0% hero 91% kit 0 taken 15
DUEL blight_source new/dodge hall 0 escort [1, 2]: won 43 s boss 0% hero 91% kit 0 taken 16
DUEL blight_source out1/dodge hall 0 escort [1, 2]: won 44 s boss 0% hero 76% kit 0 taken 17
DUEL blight_source out2/dodge hall 0 escort [1, 2]: won 43 s boss 0% hero 91% kit 0 taken 16
DUEL blight_source old/dodge hall 1 escort [1, 2]: won 51 s boss 0% hero 73% kit 0 taken 21
DUEL blight_source new/dodge hall 1 escort [1, 2]: won 51 s boss 0% hero 73% kit 0 taken 21
DUEL blight_source out1/dodge hall 1 escort [1, 2]: won 47 s boss 0% hero 91% kit 0 taken 18
DUEL blight_source out2/dodge hall 1 escort [1, 2]: won 51 s boss 0% hero 73% kit 0 taken 21
DUEL blight_source old/dodge hall 2 escort [1, 2]: won 56 s boss 0% hero 91% kit 0 taken 28
DUEL blight_source new/dodge hall 2 escort [1, 2]: won 58 s boss 0% hero 84% kit 0 taken 30
DUEL blight_source out1/dodge hall 2 escort [1, 2]: won 51 s boss 0% hero 100% kit 0 taken 23
DUEL blight_source out2/dodge hall 2 escort [1, 2]: won 58 s boss 0% hero 84% kit 0 taken 30
DUEL blight_source old/dodge hall 3 escort [1, 2]: won 48 s boss 0% hero 82% kit 1 taken 22
DUEL blight_source new/dodge hall 3 escort [1, 2]: won 48 s boss 0% hero 56% kit 0 taken 22
DUEL blight_source out1/dodge hall 3 escort [1, 2]: won 48 s boss 0% hero 56% kit 0 taken 22
DUEL blight_source out2/dodge hall 3 escort [1, 2]: won 48 s boss 0% hero 56% kit 0 taken 22
DUEL blight_source old/dodge hall 4 escort [1, 2]: won 60 s boss 0% hero 91% kit 0 taken 34
DUEL blight_source new/dodge hall 4 escort [1, 2]: won 73 s boss 0% hero 77% kit 0 taken 44
DUEL blight_source out1/dodge hall 4 escort [1, 2]: won 55 s boss 0% hero 89% kit 0 taken 25
DUEL blight_source out2/dodge hall 4 escort [1, 2]: won 73 s boss 0% hero 77% kit 0 taken 44
DUEL day_keeper old/dodge hall 0 escort [1, 2]: won 50 s boss 0% hero 62% kit 0 taken 25
DUEL day_keeper new/dodge hall 0 escort [1, 2]: won 53 s boss 0% hero 78% kit 0 taken 25
DUEL day_keeper out1/dodge hall 0 escort [1, 2]: won 55 s boss 0% hero 83% kit 0 taken 24
DUEL day_keeper out2/dodge hall 0 escort [1, 2]: won 53 s boss 0% hero 78% kit 0 taken 25
DUEL day_keeper old/dodge hall 1 escort [1, 2]: won 54 s boss 0% hero 54% kit 0 taken 33
DUEL day_keeper new/dodge hall 1 escort [1, 2]: won 56 s boss 0% hero 78% kit 0 taken 35
DUEL day_keeper out1/dodge hall 1 escort [1, 2]: won 52 s boss 0% hero 84% kit 0 taken 29
DUEL day_keeper out2/dodge hall 1 escort [1, 2]: won 56 s boss 0% hero 78% kit 0 taken 35
DUEL day_keeper old/dodge hall 2 escort [1, 2]: won 54 s boss 0% hero 100% kit 0 taken 29
DUEL day_keeper new/dodge hall 2 escort [1, 2]: won 54 s boss 0% hero 100% kit 0 taken 29
DUEL day_keeper out1/dodge hall 2 escort [1, 2]: won 53 s boss 0% hero 100% kit 0 taken 28
DUEL day_keeper out2/dodge hall 2 escort [1, 2]: won 54 s boss 0% hero 100% kit 0 taken 29
DUEL day_keeper old/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 90% kit 0 taken 27
DUEL day_keeper new/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 90% kit 0 taken 27
DUEL day_keeper out1/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 90% kit 0 taken 27
DUEL day_keeper out2/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 90% kit 0 taken 27
DUEL day_keeper old/dodge hall 4 escort [1, 2]: won 56 s boss 0% hero 100% kit 0 taken 29
DUEL day_keeper new/dodge hall 4 escort [1, 2]: won 56 s boss 0% hero 100% kit 0 taken 29
DUEL day_keeper out1/dodge hall 4 escort [1, 2]: won 46 s boss 0% hero 83% kit 0 taken 22
DUEL day_keeper out2/dodge hall 4 escort [1, 2]: won 56 s boss 0% hero 100% kit 0 taken 29
DUEL bandit_captain old/dodge hall 0 escort [1, 2]: won 47 s boss 0% hero 89% kit 0 taken 29
DUEL bandit_captain new/dodge hall 0 escort [1, 2]: won 51 s boss 0% hero 80% kit 0 taken 33
DUEL bandit_captain out1/dodge hall 0 escort [1, 2]: won 41 s boss 0% hero 83% kit 0 taken 25
DUEL bandit_captain out2/dodge hall 0 escort [1, 2]: won 51 s boss 0% hero 80% kit 0 taken 33
DUEL bandit_captain old/dodge hall 1 escort [1, 2]: won 46 s boss 0% hero 86% kit 0 taken 31
DUEL bandit_captain new/dodge hall 1 escort [1, 2]: won 43 s boss 0% hero 89% kit 0 taken 27
DUEL bandit_captain out1/dodge hall 1 escort [1, 2]: won 44 s boss 0% hero 82% kit 0 taken 25
DUEL bandit_captain out2/dodge hall 1 escort [1, 2]: won 43 s boss 0% hero 89% kit 0 taken 27
DUEL bandit_captain old/dodge hall 2 escort [1, 2]: won 53 s boss 0% hero 90% kit 0 taken 33
DUEL bandit_captain new/dodge hall 2 escort [1, 2]: won 53 s boss 0% hero 90% kit 0 taken 33
DUEL bandit_captain out1/dodge hall 2 escort [1, 2]: won 48 s boss 0% hero 89% kit 0 taken 28
DUEL bandit_captain out2/dodge hall 2 escort [1, 2]: won 53 s boss 0% hero 90% kit 0 taken 33
DUEL bandit_captain old/dodge hall 3 escort [1, 2]: won 45 s boss 0% hero 98% kit 0 taken 27
DUEL bandit_captain new/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 98% kit 0 taken 27
DUEL bandit_captain out1/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 98% kit 0 taken 27
DUEL bandit_captain out2/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 98% kit 0 taken 27
DUEL bandit_captain old/dodge hall 4 escort [1, 2]: won 34 s boss 0% hero 65% kit 0 taken 22
DUEL bandit_captain new/dodge hall 4 escort [1, 2]: won 34 s boss 0% hero 65% kit 0 taken 20
DUEL bandit_captain out1/dodge hall 4 escort [1, 2]: won 44 s boss 0% hero 100% kit 0 taken 25
DUEL bandit_captain out2/dodge hall 4 escort [1, 2]: won 34 s boss 0% hero 65% kit 0 taken 20
DUEL house_founder old/dodge hall 0 escort [1, 2]: won 193 s boss 0% hero 100% kit 0 taken 11
DUEL house_founder new/dodge hall 0 escort [1, 2]: won 193 s boss 0% hero 100% kit 0 taken 11
DUEL house_founder out1/dodge hall 0 escort [1, 2]: won 52 s boss 0% hero 97% kit 0 taken 20
DUEL house_founder out2/dodge hall 0 escort [1, 2]: won 193 s boss 0% hero 100% kit 0 taken 11
DUEL house_founder old/dodge hall 1 escort [1, 2]: won 47 s boss 0% hero 100% kit 0 taken 26
DUEL house_founder new/dodge hall 1 escort [1, 2]: won 62 s boss 0% hero 94% kit 0 taken 35
DUEL house_founder out1/dodge hall 1 escort [1, 2]: won 62 s boss 0% hero 94% kit 0 taken 35
DUEL house_founder out2/dodge hall 1 escort [1, 2]: won 62 s boss 0% hero 94% kit 0 taken 35
DUEL house_founder old/dodge hall 2 escort [1, 2]: won 47 s boss 0% hero 100% kit 0 taken 24
DUEL house_founder new/dodge hall 2 escort [1, 2]: won 47 s boss 0% hero 95% kit 0 taken 21
DUEL house_founder out1/dodge hall 2 escort [1, 2]: won 41 s boss 0% hero 100% kit 0 taken 16
DUEL house_founder out2/dodge hall 2 escort [1, 2]: won 47 s boss 0% hero 95% kit 0 taken 21
DUEL house_founder old/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 100% kit 0 taken 20
DUEL house_founder new/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 100% kit 0 taken 20
DUEL house_founder out1/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 100% kit 0 taken 20
DUEL house_founder out2/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 100% kit 0 taken 20
DUEL house_founder old/dodge hall 4 escort [1, 2]: won 60 s boss 0% hero 82% kit 0 taken 28
DUEL house_founder new/dodge hall 4 escort [1, 2]: won 95 s boss 0% hero 93% kit 0 taken 46
DUEL house_founder out1/dodge hall 4 escort [1, 2]: won 41 s boss 0% hero 80% kit 0 taken 17
DUEL house_founder out2/dodge hall 4 escort [1, 2]: won 95 s boss 0% hero 93% kit 0 taken 46
DUEL smuggler_queen old/dodge hall 0 escort [1, 2]: won 48 s boss 0% hero 63% kit 1 taken 29
DUEL smuggler_queen new/dodge hall 0 escort [1, 2]: won 48 s boss 0% hero 63% kit 1 taken 29
DUEL smuggler_queen out1/dodge hall 0 escort [1, 2]: won 35 s boss 0% hero 74% kit 0 taken 18
DUEL smuggler_queen out2/dodge hall 0 escort [1, 2]: won 48 s boss 0% hero 63% kit 1 taken 29
DUEL smuggler_queen old/dodge hall 1 escort [1, 2]: won 35 s boss 0% hero 54% kit 0 taken 17
DUEL smuggler_queen new/dodge hall 1 escort [1, 2]: won 35 s boss 0% hero 54% kit 0 taken 17
DUEL smuggler_queen out1/dodge hall 1 escort [1, 2]: won 35 s boss 0% hero 54% kit 0 taken 17
DUEL smuggler_queen out2/dodge hall 1 escort [1, 2]: won 35 s boss 0% hero 54% kit 0 taken 17
DUEL smuggler_queen old/dodge hall 2 escort [1, 2]: won 33 s boss 0% hero 63% kit 0 taken 18
DUEL smuggler_queen new/dodge hall 2 escort [1, 2]: won 39 s boss 0% hero 54% kit 0 taken 22
DUEL smuggler_queen out1/dodge hall 2 escort [1, 2]: won 33 s boss 0% hero 63% kit 0 taken 18
DUEL smuggler_queen out2/dodge hall 2 escort [1, 2]: won 39 s boss 0% hero 54% kit 0 taken 22
DUEL smuggler_queen old/dodge hall 3 escort [1, 2]: won 26 s boss 0% hero 69% kit 0 taken 14
DUEL smuggler_queen new/dodge hall 3 escort [1, 2]: won 26 s boss 0% hero 69% kit 0 taken 14
DUEL smuggler_queen out1/dodge hall 3 escort [1, 2]: won 26 s boss 0% hero 69% kit 0 taken 14
DUEL smuggler_queen out2/dodge hall 3 escort [1, 2]: won 26 s boss 0% hero 69% kit 0 taken 14
DUEL smuggler_queen old/dodge hall 4 escort [1, 2]: won 36 s boss 0% hero 56% kit 1 taken 20
DUEL smuggler_queen new/dodge hall 4 escort [1, 2]: won 36 s boss 0% hero 56% kit 1 taken 20
DUEL smuggler_queen out1/dodge hall 4 escort [1, 2]: won 36 s boss 0% hero 56% kit 1 taken 20
DUEL smuggler_queen out2/dodge hall 4 escort [1, 2]: won 36 s boss 0% hero 56% kit 1 taken 20
DUEL goblin_warchief old/dodge hall 0 escort [1, 2]: won 45 s boss 0% hero 60% kit 0 taken 25
DUEL goblin_warchief new/dodge hall 0 escort [1, 2]: won 45 s boss 0% hero 76% kit 0 taken 19
DUEL goblin_warchief out1/dodge hall 0 escort [1, 2]: won 44 s boss 0% hero 76% kit 0 taken 23
DUEL goblin_warchief out2/dodge hall 0 escort [1, 2]: won 45 s boss 0% hero 76% kit 0 taken 19
DUEL goblin_warchief old/dodge hall 1 escort [1, 2]: won 39 s boss 0% hero 67% kit 0 taken 22
DUEL goblin_warchief new/dodge hall 1 escort [1, 2]: won 40 s boss 0% hero 67% kit 0 taken 23
DUEL goblin_warchief out1/dodge hall 1 escort [1, 2]: won 40 s boss 0% hero 67% kit 0 taken 23
DUEL goblin_warchief out2/dodge hall 1 escort [1, 2]: won 40 s boss 0% hero 67% kit 0 taken 23
DUEL goblin_warchief old/dodge hall 2 escort [1, 2]: won 57 s boss 0% hero 68% kit 0 taken 28
DUEL goblin_warchief new/dodge hall 2 escort [1, 2]: won 86 s boss 0% hero 66% kit 0 taken 31
DUEL goblin_warchief out1/dodge hall 2 escort [1, 2]: won 45 s boss 0% hero 98% kit 0 taken 26
DUEL goblin_warchief out2/dodge hall 2 escort [1, 2]: won 86 s boss 0% hero 66% kit 0 taken 31
DUEL goblin_warchief old/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 82% kit 0 taken 31
DUEL goblin_warchief new/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 82% kit 0 taken 31
DUEL goblin_warchief out1/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 82% kit 0 taken 31
DUEL goblin_warchief out2/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 82% kit 0 taken 31
DUEL goblin_warchief old/dodge hall 4 escort [1, 2]: won 47 s boss 0% hero 61% kit 0 taken 28
DUEL goblin_warchief new/dodge hall 4 escort [1, 2]: won 68 s boss 0% hero 50% kit 0 taken 38
DUEL goblin_warchief out1/dodge hall 4 escort [1, 2]: won 40 s boss 0% hero 100% kit 0 taken 22
DUEL goblin_warchief out2/dodge hall 4 escort [1, 2]: won 68 s boss 0% hero 50% kit 0 taken 38
```

`lords2:--only=rat_king,den_mother,bog_hag,hive_queen,gaoler --games=old,new,out1,out2 --style=dodge --halls=5`
```
TABLE rat_king { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE den_mother { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE bog_hag { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE hive_queen { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE gaoler { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }

DUEL rat_king old/dodge hall 0 escort [1, 2]: won 80 s boss 0% hero 100% kit 0 taken 48
DUEL rat_king new/dodge hall 0 escort [1, 2]: won 89 s boss 0% hero 79% kit 0 taken 53
DUEL rat_king out1/dodge hall 0 escort [1, 2]: won 82 s boss 0% hero 80% kit 0 taken 49
DUEL rat_king out2/dodge hall 0 escort [1, 2]: won 89 s boss 0% hero 79% kit 0 taken 53
DUEL rat_king old/dodge hall 1 escort [1, 2]: won 86 s boss 0% hero 82% kit 0 taken 48
DUEL rat_king new/dodge hall 1 escort [1, 2]: won 92 s boss 0% hero 68% kit 0 taken 56
DUEL rat_king out1/dodge hall 1 escort [1, 2]: won 84 s boss 0% hero 55% kit 0 taken 51
DUEL rat_king out2/dodge hall 1 escort [1, 2]: won 92 s boss 0% hero 68% kit 0 taken 56
DUEL rat_king old/dodge hall 2 escort [1, 2]: won 42 s boss 0% hero 78% kit 0 taken 32
DUEL rat_king new/dodge hall 2 escort [1, 2]: won 57 s boss 0% hero 79% kit 0 taken 37
DUEL rat_king out1/dodge hall 2 escort [1, 2]: won 48 s boss 0% hero 98% kit 0 taken 30
DUEL rat_king out2/dodge hall 2 escort [1, 2]: won 57 s boss 0% hero 79% kit 0 taken 37
DUEL rat_king old/dodge hall 3 escort [1, 2]: won 47 s boss 0% hero 68% kit 0 taken 29
DUEL rat_king new/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 72% kit 0 taken 32
DUEL rat_king out1/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 72% kit 0 taken 32
DUEL rat_king out2/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 72% kit 0 taken 32
DUEL rat_king old/dodge hall 4 escort [1, 2]: won 79 s boss 0% hero 85% kit 0 taken 47
DUEL rat_king new/dodge hall 4 escort [1, 2]: won 84 s boss 0% hero 70% kit 0 taken 48
DUEL rat_king out1/dodge hall 4 escort [1, 2]: won 51 s boss 0% hero 86% kit 0 taken 34
DUEL rat_king out2/dodge hall 4 escort [1, 2]: won 84 s boss 0% hero 70% kit 0 taken 48
DUEL den_mother old/dodge hall 0 escort [1, 2]: won 73 s boss 0% hero 63% kit 0 taken 42
DUEL den_mother new/dodge hall 0 escort [1, 2]: won 65 s boss 0% hero 91% kit 0 taken 36
DUEL den_mother out1/dodge hall 0 escort [1, 2]: won 65 s boss 0% hero 91% kit 0 taken 36
DUEL den_mother out2/dodge hall 0 escort [1, 2]: won 65 s boss 0% hero 91% kit 0 taken 36
DUEL den_mother old/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 61% kit 1 taken 29
DUEL den_mother new/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 50% kit 1 taken 28
DUEL den_mother out1/dodge hall 1 escort [1, 2]: won 51 s boss 0% hero 47% kit 0 taken 26
DUEL den_mother out2/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 50% kit 1 taken 28
DUEL den_mother old/dodge hall 2 escort [1, 2]: won 55 s boss 0% hero 48% kit 2 taken 31
DUEL den_mother new/dodge hall 2 escort [1, 2]: won 58 s boss 0% hero 62% kit 2 taken 33
DUEL den_mother out1/dodge hall 2 escort [1, 2]: won 55 s boss 0% hero 83% kit 1 taken 30
DUEL den_mother out2/dodge hall 2 escort [1, 2]: won 58 s boss 0% hero 62% kit 2 taken 33
DUEL den_mother old/dodge hall 3 escort [1, 2]: won 65 s boss 0% hero 100% kit 0 taken 37
DUEL den_mother new/dodge hall 3 escort [1, 2]: won 66 s boss 0% hero 97% kit 0 taken 36
DUEL den_mother out1/dodge hall 3 escort [1, 2]: won 66 s boss 0% hero 97% kit 0 taken 36
DUEL den_mother out2/dodge hall 3 escort [1, 2]: won 66 s boss 0% hero 97% kit 0 taken 36
DUEL den_mother old/dodge hall 4 escort [1, 2]: won 56 s boss 0% hero 47% kit 0 taken 32
DUEL den_mother new/dodge hall 4 escort [1, 2]: won 59 s boss 0% hero 74% kit 1 taken 34
DUEL den_mother out1/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 55% kit 0 taken 29
DUEL den_mother out2/dodge hall 4 escort [1, 2]: won 59 s boss 0% hero 74% kit 1 taken 34
DUEL bog_hag old/dodge hall 0 escort [1, 2]: won 56 s boss 0% hero 82% kit 0 taken 26
DUEL bog_hag new/dodge hall 0 escort [1, 2]: won 56 s boss 0% hero 82% kit 0 taken 26
DUEL bog_hag out1/dodge hall 0 escort [1, 2]: won 56 s boss 0% hero 61% kit 0 taken 26
DUEL bog_hag out2/dodge hall 0 escort [1, 2]: won 56 s boss 0% hero 82% kit 0 taken 26
DUEL bog_hag old/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 80% kit 0 taken 23
DUEL bog_hag new/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 80% kit 0 taken 23
DUEL bog_hag out1/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 80% kit 0 taken 23
DUEL bog_hag out2/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 80% kit 0 taken 23
DUEL bog_hag old/dodge hall 2 escort [1, 2]: won 68 s boss 0% hero 73% kit 0 taken 44
DUEL bog_hag new/dodge hall 2 escort [1, 2]: won 76 s boss 0% hero 62% kit 1 taken 49
DUEL bog_hag out1/dodge hall 2 escort [1, 2]: won 69 s boss 0% hero 68% kit 0 taken 39
DUEL bog_hag out2/dodge hall 2 escort [1, 2]: won 76 s boss 0% hero 62% kit 1 taken 49
DUEL bog_hag old/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 61% kit 0 taken 23
DUEL bog_hag new/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 61% kit 0 taken 23
DUEL bog_hag out1/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 61% kit 0 taken 23
DUEL bog_hag out2/dodge hall 3 escort [1, 2]: won 50 s boss 0% hero 61% kit 0 taken 23
DUEL bog_hag old/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 52% kit 1 taken 27
DUEL bog_hag new/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 52% kit 1 taken 27
DUEL bog_hag out1/dodge hall 4 escort [1, 2]: won 50 s boss 0% hero 61% kit 1 taken 25
DUEL bog_hag out2/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 52% kit 1 taken 27
DUEL hive_queen old/dodge hall 0 escort [1, 2]: won 51 s boss 0% hero 68% kit 0 taken 30
DUEL hive_queen new/dodge hall 0 escort [1, 2]: won 51 s boss 0% hero 68% kit 0 taken 30
DUEL hive_queen out1/dodge hall 0 escort [1, 2]: won 46 s boss 0% hero 72% kit 0 taken 26
DUEL hive_queen out2/dodge hall 0 escort [1, 2]: won 51 s boss 0% hero 68% kit 0 taken 30
DUEL hive_queen old/dodge hall 1 escort [1, 2]: won 64 s boss 0% hero 67% kit 0 taken 39
DUEL hive_queen new/dodge hall 1 escort [1, 2]: won 56 s boss 0% hero 85% kit 0 taken 33
DUEL hive_queen out1/dodge hall 1 escort [1, 2]: won 50 s boss 0% hero 65% kit 0 taken 29
DUEL hive_queen out2/dodge hall 1 escort [1, 2]: won 56 s boss 0% hero 85% kit 0 taken 33
DUEL hive_queen old/dodge hall 2 escort [1, 2]: won 81 s boss 0% hero 53% kit 0 taken 52
DUEL hive_queen new/dodge hall 2 escort [1, 2]: won 86 s boss 0% hero 84% kit 2 taken 50
DUEL hive_queen out1/dodge hall 2 escort [1, 2]: won 60 s boss 0% hero 70% kit 0 taken 37
DUEL hive_queen out2/dodge hall 2 escort [1, 2]: won 86 s boss 0% hero 84% kit 2 taken 50
DUEL hive_queen old/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 46% kit 0 taken 35
DUEL hive_queen new/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 88% kit 1 taken 34
DUEL hive_queen out1/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 88% kit 1 taken 34
DUEL hive_queen out2/dodge hall 3 escort [1, 2]: won 55 s boss 0% hero 88% kit 1 taken 34
DUEL hive_queen old/dodge hall 4 escort [1, 2]: won 44 s boss 0% hero 81% kit 0 taken 23
DUEL hive_queen new/dodge hall 4 escort [1, 2]: won 44 s boss 0% hero 81% kit 0 taken 23
DUEL hive_queen out1/dodge hall 4 escort [1, 2]: won 27 s boss 0% hero 80% kit 0 taken 15
DUEL hive_queen out2/dodge hall 4 escort [1, 2]: won 44 s boss 0% hero 81% kit 0 taken 23
DUEL gaoler old/dodge hall 0 escort [1, 2]: won 64 s boss 0% hero 100% kit 0 taken 34
DUEL gaoler new/dodge hall 0 escort [1, 2]: won 59 s boss 0% hero 98% kit 0 taken 39
DUEL gaoler out1/dodge hall 0 escort [1, 2]: won 60 s boss 0% hero 96% kit 0 taken 30
DUEL gaoler out2/dodge hall 0 escort [1, 2]: won 59 s boss 0% hero 98% kit 0 taken 39
DUEL gaoler old/dodge hall 1 escort [1, 2]: won 63 s boss 0% hero 79% kit 0 taken 33
DUEL gaoler new/dodge hall 1 escort [1, 2]: won 157 s boss 0% hero 60% kit 0 taken 114
DUEL gaoler out1/dodge hall 1 escort [1, 2]: won 61 s boss 0% hero 73% kit 0 taken 31
DUEL gaoler out2/dodge hall 1 escort [1, 2]: won 157 s boss 0% hero 60% kit 0 taken 114
DUEL gaoler old/dodge hall 2 escort [1, 2]: won 44 s boss 0% hero 84% kit 0 taken 24
DUEL gaoler new/dodge hall 2 escort [1, 2]: won 40 s boss 0% hero 83% kit 0 taken 21
DUEL gaoler out1/dodge hall 2 escort [1, 2]: won 39 s boss 0% hero 73% kit 0 taken 21
DUEL gaoler out2/dodge hall 2 escort [1, 2]: won 40 s boss 0% hero 83% kit 0 taken 21
DUEL gaoler old/dodge hall 3 escort [1, 2]: won 57 s boss 0% hero 83% kit 0 taken 38
DUEL gaoler new/dodge hall 3 escort [1, 2]: won 65 s boss 0% hero 81% kit 0 taken 44
DUEL gaoler out1/dodge hall 3 escort [1, 2]: won 65 s boss 0% hero 81% kit 0 taken 44
DUEL gaoler out2/dodge hall 3 escort [1, 2]: won 65 s boss 0% hero 81% kit 0 taken 44
DUEL gaoler old/dodge hall 4 escort [1, 2]: won 42 s boss 0% hero 54% kit 1 taken 35
DUEL gaoler new/dodge hall 4 escort [1, 2]: won 109 s boss 0% hero 75% kit 2 taken 93
DUEL gaoler out1/dodge hall 4 escort [1, 2]: won 42 s boss 0% hero 65% kit 1 taken 30
DUEL gaoler out2/dodge hall 4 escort [1, 2]: won 109 s boss 0% hero 75% kit 2 taken 93
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| lords2 -- --only=rat_king,den_mother,bog_hag,hive_queen,gaoler --games=old,new,out1,out2 --style=dodge --halls=5 | 141b356d2 | pass | 716 | 4.0 | 0 |
| lords2 -- --only=blight_source,day_keeper,bandit_captain,house_founder,smuggler_queen,goblin_warchief --games=old,new,out1,out2 --style=dodge --halls=5 | 141b356d2 | pass | 923 | 5.0 | 0 |
