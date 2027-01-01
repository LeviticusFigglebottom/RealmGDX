# Result 0101_011735_people-join3-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on c12d109c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 3 not green; SCRIPT ERROR 1

**test_every_script_loads on c12d109c: one script of 4004 does not load: tests/playtest3/test_to_the_crag.gd:110, `var told := p.hud_prompt()`** (the type cannot be inferred). `var told: String = p.hud_prompt()` loads. The branch's tip e62a25980e still has the line, and it comes with the quests lane's test: **claude/prod-quests-p4 has the same line at its tip (looked at 01:25 UTC), so its test_to_the_crag will not run either.** No script of the game itself is among them.

**test_town_voices_live on c12d109c: 9 of 10, TV1 red for 2 talks of 120.** Both open with the line that remembers him and bring no word of the person's own beside it: Draunbrook day 0, Ceita Balross ("The meat & fish, earlier today. I never forget a thing I've sold."), and Fenothas day 1, Juta of Wilaebrook ("You were here yesterday. I said you'd be back."). Both lines have the kind `remember`. TV2 to TV5 and the rest are green.

**test_fallen_ruler_told on c12d109c: 7 of 8, the second FR04 red: of 7 who had news for him, the question for it stood with 1.** Named: Marta Quillfeather, Thirza Marsh, Odile Vane, Torwald Reed, Kit Marsh, Goodwife Berta Lowe. Your join6 (cf9840d2) explains it (the town's trouble is the first answer of that one row) and mends both: the newer commits are asked for and named on the pages of join6 and join7.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | RED (exit 1) | 197 | 3.5 | 1 | - | c12d109c |
| test_followups | --fixed-fps 60 | PASS | 97 | 5.3 | 0 | - | c12d109c |
| test_fallen_ruler_told | - | RED (exit 1) | 321 | 5.1 | 0 | - | c12d109c |
| test_talk_stakes | - | PASS | 182 | 4.7 | 0 | - | c12d109c |
| test_story_lines | - | PASS | 57 | 3.3 | 0 | - | c12d109c |
| test_town_voices_live | - | RED (exit 1) | 901 | 5.8 | 0 | 2 | c12d109c |

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "told" variable because the value doesn't have a set type.
FAIL ES0 4004 scripts load  [res://tests/playtest3/test_to_the_crag.gd]
```

test_fallen_ruler_told, the failing lines:
```
CHECK FAIL FR04 while there is news the question stands there [7, 1]
```

test_town_voices_live, the failing lines:
```
FAIL TV1 in 3 places each says a thing of their own, once a day  [["Draunbrook day 0: Ceita Balross: ", "Fenothas day 1: Juta of Wilaebrook: "]]
SUMMARY 9/10
```
