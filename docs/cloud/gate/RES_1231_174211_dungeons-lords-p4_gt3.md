# Result 1231_174211_dungeons-lords-p4_gt3 (FINAL, 18:34 UTC, by GT3)
- branch: claude/prod-dungeons-trial-p4 @ 141b356d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE barrow_king { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE grey_lady { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE thorn_queen { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE sapper_captain { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
TABLE cult_hierophant { "old/dodge": 4, "new/dodge": 4, "out1/dodge": 4, "out2/dodge": 4 }
```

**No rule changes who wins: four of these five lords are beaten 5 of 5 by the good dodger under all four, the hierophant 4 of 5 under all four** (he falls in hall 0 each time). What the rule changes is the length and how much of him is left (mean over five halls: seconds, health left):

| lord | old | new | out1 | out2 |
|---|---|---|---|---|
| barrow_king | 69 s, 72 % | 100 s, 68 % | 74 s, 62 % | 100 s, 68 % |
| grey_lady | 51 s, 83 % | 64 s, 83 % | 53 s, 81 % | 64 s, 83 % |
| thorn_queen | 61 s, 76 % | 65 s, 75 % | 58 s, 66 % | 65 s, 75 % |
| sapper_captain | 45 s, 92 % | 66 s, 89 % | 48 s, 93 % | 66 s, 89 % |
| cult_hierophant | 77 s, 75 % | 96 s, 73 % | 85 s, 72 % | 96 s, 73 % |

**`new` and `out2` are the same fights, line for line, in all 25 pairs:** every lord here has an escort of [1, 2], so a limit of two at once never bites. In this tool only out1 is a rule of its own.

**No measure for the king of the first barrow:** here he is 5 of 5 also under the rules (`new`) under which duel2's king beats every dodger 10 of 10 on the preview. This tool's king has two at most, that one three rowers.

**Every line, whole, of the runs that have ended:**

lords2_c
```
DUEL barrow_king old/dodge hall 0 escort [1, 2]: won 60 s boss 0% hero 76% kit 0 taken 31
DUEL barrow_king new/dodge hall 0 escort [1, 2]: won 63 s boss 0% hero 95% kit 0 taken 30
DUEL barrow_king out1/dodge hall 0 escort [1, 2]: won 64 s boss 0% hero 68% kit 0 taken 33
DUEL barrow_king out2/dodge hall 0 escort [1, 2]: won 63 s boss 0% hero 95% kit 0 taken 30
DUEL barrow_king old/dodge hall 1 escort [1, 2]: won 75 s boss 0% hero 70% kit 2 taken 56
DUEL barrow_king new/dodge hall 1 escort [1, 2]: won 184 s boss 0% hero 45% kit 3 taken 153
DUEL barrow_king out1/dodge hall 1 escort [1, 2]: won 86 s boss 0% hero 54% kit 0 taken 55
DUEL barrow_king out2/dodge hall 1 escort [1, 2]: won 184 s boss 0% hero 45% kit 3 taken 153
DUEL barrow_king old/dodge hall 2 escort [1, 2]: won 76 s boss 0% hero 65% kit 2 taken 54
DUEL barrow_king new/dodge hall 2 escort [1, 2]: won 89 s boss 0% hero 54% kit 2 taken 67
DUEL barrow_king out1/dodge hall 2 escort [1, 2]: won 63 s boss 0% hero 62% kit 1 taken 35
DUEL barrow_king out2/dodge hall 2 escort [1, 2]: won 89 s boss 0% hero 54% kit 2 taken 67
DUEL barrow_king old/dodge hall 3 escort [1, 2]: won 63 s boss 0% hero 71% kit 0 taken 42
DUEL barrow_king new/dodge hall 3 escort [1, 2]: won 95 s boss 0% hero 65% kit 0 taken 66
DUEL barrow_king out1/dodge hall 3 escort [1, 2]: won 95 s boss 0% hero 65% kit 0 taken 66
DUEL barrow_king out2/dodge hall 3 escort [1, 2]: won 95 s boss 0% hero 65% kit 0 taken 66
DUEL barrow_king old/dodge hall 4 escort [1, 2]: won 70 s boss 0% hero 79% kit 0 taken 43
DUEL barrow_king new/dodge hall 4 escort [1, 2]: won 70 s boss 0% hero 79% kit 0 taken 43
DUEL barrow_king out1/dodge hall 4 escort [1, 2]: won 63 s boss 0% hero 59% kit 0 taken 37
DUEL barrow_king out2/dodge hall 4 escort [1, 2]: won 70 s boss 0% hero 79% kit 0 taken 43
TABLE barrow_king { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
DUEL grey_lady old/dodge hall 0 escort [1, 2]: won 68 s boss 0% hero 68% kit 1 taken 54
DUEL grey_lady new/dodge hall 0 escort [1, 2]: won 121 s boss 0% hero 74% kit 1 taken 93
DUEL grey_lady out1/dodge hall 0 escort [1, 2]: won 74 s boss 0% hero 47% kit 0 taken 46
DUEL grey_lady out2/dodge hall 0 escort [1, 2]: won 121 s boss 0% hero 74% kit 1 taken 93
DUEL grey_lady old/dodge hall 1 escort [1, 2]: won 50 s boss 0% hero 74% kit 0 taken 25
DUEL grey_lady new/dodge hall 1 escort [1, 2]: won 50 s boss 0% hero 74% kit 0 taken 25
DUEL grey_lady out1/dodge hall 1 escort [1, 2]: won 49 s boss 0% hero 83% kit 0 taken 24
DUEL grey_lady out2/dodge hall 1 escort [1, 2]: won 50 s boss 0% hero 74% kit 0 taken 25
DUEL grey_lady old/dodge hall 2 escort [1, 2]: won 45 s boss 0% hero 100% kit 0 taken 18
DUEL grey_lady new/dodge hall 2 escort [1, 2]: won 50 s boss 0% hero 95% kit 0 taken 22
DUEL grey_lady out1/dodge hall 2 escort [1, 2]: won 44 s boss 0% hero 100% kit 0 taken 19
DUEL grey_lady out2/dodge hall 2 escort [1, 2]: won 50 s boss 0% hero 95% kit 0 taken 22
DUEL grey_lady old/dodge hall 3 escort [1, 2]: won 41 s boss 0% hero 84% kit 0 taken 17
DUEL grey_lady new/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 83% kit 0 taken 19
DUEL grey_lady out1/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 83% kit 0 taken 19
DUEL grey_lady out2/dodge hall 3 escort [1, 2]: won 44 s boss 0% hero 83% kit 0 taken 19
DUEL grey_lady old/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 91% kit 0 taken 27
DUEL grey_lady new/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 91% kit 0 taken 27
DUEL grey_lady out1/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 91% kit 0 taken 27
DUEL grey_lady out2/dodge hall 4 escort [1, 2]: won 53 s boss 0% hero 91% kit 0 taken 27
TABLE grey_lady { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
DUEL thorn_queen old/dodge hall 0 escort [1, 2]: won 61 s boss 0% hero 82% kit 0 taken 28
DUEL thorn_queen new/dodge hall 0 escort [1, 2]: won 66 s boss 0% hero 86% kit 1 taken 28
DUEL thorn_queen out1/dodge hall 0 escort [1, 2]: won 53 s boss 0% hero 57% kit 0 taken 24
DUEL thorn_queen out2/dodge hall 0 escort [1, 2]: won 66 s boss 0% hero 86% kit 1 taken 28
DUEL thorn_queen old/dodge hall 1 escort [1, 2]: won 76 s boss 0% hero 58% kit 0 taken 41
DUEL thorn_queen new/dodge hall 1 escort [1, 2]: won 92 s boss 0% hero 86% kit 1 taken 52
DUEL thorn_queen out1/dodge hall 1 escort [1, 2]: won 73 s boss 0% hero 72% kit 0 taken 38
DUEL thorn_queen out2/dodge hall 1 escort [1, 2]: won 92 s boss 0% hero 86% kit 1 taken 52
DUEL thorn_queen old/dodge hall 2 escort [1, 2]: won 63 s boss 0% hero 73% kit 0 taken 25
DUEL thorn_queen new/dodge hall 2 escort [1, 2]: won 62 s boss 0% hero 54% kit 0 taken 27
DUEL thorn_queen out1/dodge hall 2 escort [1, 2]: won 64 s boss 0% hero 73% kit 1 taken 31
DUEL thorn_queen out2/dodge hall 2 escort [1, 2]: won 62 s boss 0% hero 54% kit 0 taken 27
DUEL thorn_queen old/dodge hall 3 escort [1, 2]: won 41 s boss 0% hero 93% kit 0 taken 16
DUEL thorn_queen new/dodge hall 3 escort [1, 2]: won 42 s boss 0% hero 77% kit 0 taken 16
DUEL thorn_queen out1/dodge hall 3 escort [1, 2]: won 42 s boss 0% hero 77% kit 0 taken 16
DUEL thorn_queen out2/dodge hall 3 escort [1, 2]: won 42 s boss 0% hero 77% kit 0 taken 16
DUEL thorn_queen old/dodge hall 4 escort [1, 2]: won 63 s boss 0% hero 74% kit 1 taken 30
DUEL thorn_queen new/dodge hall 4 escort [1, 2]: won 65 s boss 0% hero 74% kit 1 taken 30
DUEL thorn_queen out1/dodge hall 4 escort [1, 2]: won 60 s boss 0% hero 53% kit 1 taken 31
DUEL thorn_queen out2/dodge hall 4 escort [1, 2]: won 65 s boss 0% hero 74% kit 1 taken 30
TABLE thorn_queen { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
DUEL sapper_captain old/dodge hall 0 escort [1, 2]: won 39 s boss 0% hero 80% kit 0 taken 30
DUEL sapper_captain new/dodge hall 0 escort [1, 2]: won 105 s boss 0% hero 83% kit 1 taken 85
DUEL sapper_captain out1/dodge hall 0 escort [1, 2]: won 50 s boss 0% hero 71% kit 0 taken 28
DUEL sapper_captain out2/dodge hall 0 escort [1, 2]: won 105 s boss 0% hero 83% kit 1 taken 85
DUEL sapper_captain old/dodge hall 1 escort [1, 2]: won 48 s boss 0% hero 100% kit 0 taken 32
DUEL sapper_captain new/dodge hall 1 escort [1, 2]: won 48 s boss 0% hero 100% kit 0 taken 32
DUEL sapper_captain out1/dodge hall 1 escort [1, 2]: won 51 s boss 0% hero 97% kit 0 taken 26
DUEL sapper_captain out2/dodge hall 1 escort [1, 2]: won 48 s boss 0% hero 100% kit 0 taken 32
DUEL sapper_captain old/dodge hall 2 escort [1, 2]: won 49 s boss 0% hero 78% kit 0 taken 26
DUEL sapper_captain new/dodge hall 2 escort [1, 2]: won 52 s boss 0% hero 79% kit 0 taken 28
DUEL sapper_captain out1/dodge hall 2 escort [1, 2]: won 49 s boss 0% hero 100% kit 0 taken 24
DUEL sapper_captain out2/dodge hall 2 escort [1, 2]: won 52 s boss 0% hero 79% kit 0 taken 28
DUEL sapper_captain old/dodge hall 3 escort [1, 2]: won 48 s boss 0% hero 100% kit 0 taken 23
DUEL sapper_captain new/dodge hall 3 escort [1, 2]: won 47 s boss 0% hero 100% kit 0 taken 29
DUEL sapper_captain out1/dodge hall 3 escort [1, 2]: won 47 s boss 0% hero 100% kit 0 taken 29
DUEL sapper_captain out2/dodge hall 3 escort [1, 2]: won 47 s boss 0% hero 100% kit 0 taken 29
DUEL sapper_captain old/dodge hall 4 escort [1, 2]: won 41 s boss 0% hero 100% kit 0 taken 24
DUEL sapper_captain new/dodge hall 4 escort [1, 2]: won 80 s boss 0% hero 84% kit 0 taken 57
DUEL sapper_captain out1/dodge hall 4 escort [1, 2]: won 44 s boss 0% hero 98% kit 0 taken 22
DUEL sapper_captain out2/dodge hall 4 escort [1, 2]: won 80 s boss 0% hero 84% kit 0 taken 57
TABLE sapper_captain { "old/dodge": 5, "new/dodge": 5, "out1/dodge": 5, "out2/dodge": 5 }
DUEL cult_hierophant old/dodge hall 0 escort [1, 2]: fell 168 s boss 14% hero 0% kit 5 taken 135
DUEL cult_hierophant new/dodge hall 0 escort [1, 2]: fell 221 s boss 19% hero 0% kit 5 taken 183
DUEL cult_hierophant out1/dodge hall 0 escort [1, 2]: fell 195 s boss 6% hero 0% kit 5 taken 128
DUEL cult_hierophant out2/dodge hall 0 escort [1, 2]: fell 221 s boss 19% hero 0% kit 5 taken 183
DUEL cult_hierophant old/dodge hall 1 escort [1, 2]: won 41 s boss 0% hero 100% kit 0 taken 14
DUEL cult_hierophant new/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 92% kit 0 taken 20
DUEL cult_hierophant out1/dodge hall 1 escort [1, 2]: won 49 s boss 0% hero 94% kit 0 taken 18
DUEL cult_hierophant out2/dodge hall 1 escort [1, 2]: won 53 s boss 0% hero 92% kit 0 taken 20
DUEL cult_hierophant old/dodge hall 2 escort [1, 2]: won 62 s boss 0% hero 100% kit 0 taken 29
DUEL cult_hierophant new/dodge hall 2 escort [1, 2]: won 62 s boss 0% hero 100% kit 0 taken 28
DUEL cult_hierophant out1/dodge hall 2 escort [1, 2]: won 59 s boss 0% hero 100% kit 0 taken 25
DUEL cult_hierophant out2/dodge hall 2 escort [1, 2]: won 62 s boss 0% hero 100% kit 0 taken 28
DUEL cult_hierophant old/dodge hall 3 escort [1, 2]: won 54 s boss 0% hero 96% kit 0 taken 18
DUEL cult_hierophant new/dodge hall 3 escort [1, 2]: won 54 s boss 0% hero 96% kit 0 taken 18
DUEL cult_hierophant out1/dodge hall 3 escort [1, 2]: won 54 s boss 0% hero 96% kit 0 taken 18
DUEL cult_hierophant out2/dodge hall 3 escort [1, 2]: won 54 s boss 0% hero 96% kit 0 taken 18
DUEL cult_hierophant old/dodge hall 4 escort [1, 2]: won 62 s boss 0% hero 79% kit 0 taken 34
DUEL cult_hierophant new/dodge hall 4 escort [1, 2]: won 90 s boss 0% hero 75% kit 1 taken 64
DUEL cult_hierophant out1/dodge hall 4 escort [1, 2]: won 66 s boss 0% hero 70% kit 0 taken 38
DUEL cult_hierophant out2/dodge hall 4 escort [1, 2]: won 90 s boss 0% hero 75% kit 1 taken 64
TABLE cult_hierophant { "old/dodge": 4, "new/dodge": 4, "out1/dodge": 4, "out2/dodge": 4 }
```

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| lords2_c | PASS | 833 | 4.5 | 1 |
