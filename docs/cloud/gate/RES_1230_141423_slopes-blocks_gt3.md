# Result 1230_141423_slopes-blocks_gt3 (final, 14:27 UTC, by GT3)
- branch: claude/prod-slopes-falls @ b6401ba07; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FF1: the eleven blocks alone still hold a man at 10 of 62,727 places; FF2 and FF3 green, the plants told.** They are place for place the ten that test_falls_solve found in its round 0 on 832ae2f261 (the same eleven blocks). In its round 1, with six more, nobody was held (RES_1230_135920_slopes-solve3_gt3). The six, ready for NOTCHES:
```
	Vector4(-95.0, 14.41, -177.5, 0.75),
	Vector4(-68.5, 11.17, -174.0, 0.75),
	Vector4(-68.0, 11.29, -173.5, 0.75),
	Vector4(-67.0, 12.19, -173.0, 0.75),
	Vector4(-98.5, 7.81, -168.0, 0.75),
	Vector4(-66.5, 2.38, -163.75, 0.75),
```
The commit before, 7c6925fa08 with its nineteen smaller stones, is green (RES_1230_134857_slopes-footing_gt7), so there is one good state already.


0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_falls_footing

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_falls_footing | **red** | 482 | 4.9 | 2 |

test_falls_footing:
```
FAIL FF1 10 of 62727 places round the falls hold a man [(-95.0, 14.40825, -177.5), (-68.5, 11.16745, -174.0), (-68.5, 10.90069, -173.75), (-68.25, 11.21697, -173.75), (-68.25, 11.00037, -173.5), (-68.0, 11.28896, -173.5), (-68.0, 11.0707, -173.25), (-67.0, 12.19123, -173.0), (-98.5, 7.813282, -168.0), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```
