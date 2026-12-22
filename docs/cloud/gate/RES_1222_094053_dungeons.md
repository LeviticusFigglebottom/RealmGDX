# Result 1222_094053_dungeons (also answers 085708 and 091840)
- branch: claude/prod-dungeons @ a4f0dfa3dbf1ff4538dafb5f762d457e26f061b6; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs + a niced measurement on 4 cores
- `direct` = not a row in run_godot_headless_ci.ps1, run with `--script` (exit code is the verdict)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_site_dungeon_build | PASS | 891 | direct; 15 min under load |
| test_dungeon_space | PASS | 710 | direct |
| test_barrow_keeps_him | PASS | 456 | |
| test_pack_rules | PASS | 26 | direct |
| test_village_fixes | PASS | 325 | direct |
| test_valley_site_dungeon_mount | **FAIL** SM14 (timing) | 310 | number, see below |
| test_ws8b_valley_barrow | PASS | 126 | |
| test_ws8_dungeon_occupants | PASS (digest 113feb4a94ae...) | 72 | digest differs from ae62fb98's ae02ffb1 |
| test_site_dungeon_plan | PASS | 99 | direct |
| test_site_dungeon_play | **TIMEOUT** at 900 s | 900 | direct; only `[P:barrow]` (1 PASS) printed in 15 min |
| test_site_dungeon_story | PASS | 16 | direct |
| test_vault_fight | PASS | 78 | direct |
| test_vault_hero | PASS | 53 | |
| test_vault_interior_cut | PASS | 33 | direct |
| test_dungeon_polish_integrated | PASS | 158 | direct |
| test_wave8_dungeon_hazards | PASS | 80 | direct |
| test_dungeon_puzzles_integrated | PASS | 2 | direct |
| test_ws8_vault_hud | PASS | 65 | |
| test_ws8_valley_dungeon_combat | PASS | 94 | |
| test_ws8c_barrow_fire_save | PASS | 253 | |
| test_camera_lock_mouse | PASS | 3 | direct |
| test_player_words | **FAIL 10/11** PW3 | 127 | direct |
| data_tools | PASS 70/70 | 492 | |

```
test_valley_site_dungeon_mount  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 2943 ms on the main thread
test_player_words               [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 7 words
                                (the 7 hits listed are "settings controls" labels "Slot 1".."Slot 7" -> "Quick Slot N")
                                and before it: ERROR: Resumed function '_show_selected_row()' after await, but script is gone. At script: res://ui/codex/world_codex_screen.gd:853
test_site_dungeon_play          === SITE DUNGEON PLAYTHROUGH (seeds per kind: 8) ===  [PASS] [P:barrow] 8 plans solved ...  then nothing until the 900 s guard
```
- SM14: 2.9 s on the main thread going down a stair, on a loaded box; the check is timing, but 2.9 s is far over a frame: worth a look on the PC.
- PW3: the quick-slot labels in Settings say "Slot N" where the plain-words rule wants "Quick Slot N".
- world_codex_screen.gd:853: a coroutine resumes after its screen is freed (an engine ERROR line, not counted as SCRIPT ERROR); harmless in this test, a crash risk in play.
- site_dungeon_play: either very slow under load (8 seeds per kind) or stuck after the barrow kind. GT can rerun it alone with a longer guard if you want the number.

- SCRIPT ERROR: 0; engine orphans: none reported
