# Result 0101_045911_people-ready-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on c624268b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

**test_talk_menu on c624268b: one red row, all else green: MU21's first, its fourth part:** `["town!"]` where `["deed_consequence"]` is wanted. **By the code it is the suite's order, not the game's:** part three says a line of the kind `town` with `his`, so `_first_words` marks `said[who][HIS]` (talk_menu.gd:487); part four then finds that mark, and a `deed_consequence` counts as HIS only while there is none (line 446), so the fresh news of the granary goes before it. The suite clears `kept` between the parts but not `said`. To mend (test_talk_menu.gd:380): `talk.menus()._of(int(ctx["slot"]))["said"].erase(<who>)` there too, or ask part four before part three. Read from the code, not run. test_every_script_loads is green.

**test_fallen_ruler_told on c624268b: 7 of 8, the second FR04 red: 4 had news for him, with 1 the question stood.** The suite's own line says why: the other three (Marta Quillfeather, Damaris Marsh, Odile Vane) are in a SCENE of their own at that moment; the page has only its answers (`scene:row:pay/later/refuse/how`, `scene:row:accept/refuse/why`, `.../vow`) and Goodbye. That is the menu as it is meant (one matter at a time), so the row should count only whoever has no scene open (`String(talk.last_response.get("scene", "")) == ""`), or end the scene and ask in the next talk. What the player loses is small but real: with these three he hears the news only when their matter is settled. test_talk_scenes is green (319 s).
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 252 | 3.5 | 0 | - | c624268b |
| test_talk_menu | - | RED (exit 1) | 749 | 6.1 | 0 | 2 | c624268b |
| test_talk_scenes | - | PASS | 319 | 6.2 | 0 | - | c624268b |
| test_fallen_ruler_told | - | RED (exit 1) | 301 | 5.2 | 0 | - | c624268b |

test_talk_menu, the failing lines:
```
  [FAIL] MU21 :: what has just come over the place is said first; idle talk leaves the greeting its place -- [["place!"], ["greet", "news"], ["town"], ["town!"]]
SUMMARY 0/0
```

test_fallen_ruler_told, the failing lines:
```
CHECK FAIL FR04 while there is news the question stands there [4, 1]
```
