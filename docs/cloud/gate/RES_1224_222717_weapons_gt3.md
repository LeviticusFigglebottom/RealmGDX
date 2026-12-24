# Result 1224_222717_weapons_gt3 (final, 22:49 UTC, by GT3)
- branch: claude/prod-weapons-throw @ bed54f79a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**A script error in the game, on bed54f79 and still in ae00c249: valley_wind_aim.gd:84 calls `UiStrings.new().t("notice.throw_too_far")`, and UiStrings has no `t`; it is `tr_key(key)`.** It comes the first time a throw held falls short (`_told_far` is set before the call, so once a journey): the toast is not shown, and the rest of that tick is lost.

AS10 is red in 8 of 10 rows as on 04cdc90d (18 to 24 degrees back, 16 allowed; RES_1224_215813_weapons_gt3.md); the next commit ae00c249 is about just that and is asked in 1224_224149.

0 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: test_shot_as_drawn

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_shot_as_drawn | **red** | 350 | 3.8 | 1 |

test_shot_as_drawn:
```
SCRIPT ERROR: Invalid call. Nonexistent function 't' in base 'RefCounted (UiStrings)'.
  [FAIL] AS10 a javelin, level, held back: his trunk leans 24 degrees back from the mark
  [FAIL] AS10 planted, bent for as a bow's shot: 27 degrees back
  [FAIL] AS10 a javelin, walking to his left, held back: his trunk leans 23 degrees back from the mark
  [FAIL] AS10 a javelin, walking back, held back: his trunk leans 24 degrees back from the mark
  [FAIL] AS10 a knife, level, held back: his trunk leans 22 degrees back from the mark
  [FAIL] AS10 planted, bent for as a bow's shot: 24 degrees back
  [FAIL] AS10 a knife, walking to his left, held back: his trunk leans 18 degrees back from the mark
  [FAIL] AS10 a knife, walking back, held back: his trunk leans 21 degrees back from the mark
```
