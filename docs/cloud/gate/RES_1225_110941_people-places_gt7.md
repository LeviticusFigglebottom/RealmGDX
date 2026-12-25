# RES 1225_110941_people-places_gt7
- **FINAL**, GT7, 2026-12-25 20:34 UTC. claude/prod-people-places 8faaa7444. **Taken by GT7, 11:20 UTC: test_every_script_loads, test_place_looks, test_said_gestures, test_court_day, test_court_day_keys, test_assembly, test_in_stocks, test_trouble, test_greetings, test_hamlet_people_names, test_seats, test_skirts, test_m2_fixes, test_grammar_fixes, test_place_folk, test_elbows, test_arm_clear, test_home_land, test_shipped_cache, test_npc_kits.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **18 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 5 suites.

- **`test_shipped_cache`, for people and Z: more than the missing bake. The mark of the sources is empty** ("the scripts say ''"; on the people branch GT10 had at 04:02 it still read 7aab7e7fe7f0d36b). `room_mark.gd` follows every script the builder names, and gives nothing as soon as one cannot be read. Traced here from the sources: `dungeon_builder` -> `voxel_palette` -> `theme_data` -> **`theme_wording`**, and that names 1,275 scripts, half the game, three of them not there: `creatures/lord_show.gd` (a string in `site_trophy.gd`), and the two patterns `themes/%s/%s_%s.gd` (`theme_registry.gd`) and `world/pois/bodies/%s/%s.gd` (`poi_body.gd`).
  - What it does in the game: `current()` takes an empty mark for "cannot be judged" and says yes, so **a stale shipped room is no longer refused** (SC08 is red for that), and the houses' key falls back to the constant.
  - Likely mend, not tried: end the chain at `theme_wording.gd` (or `theme_data.gd`), as `NOT_FOLLOWED` does for the houses; the room's own chain has no such list. The houses' mark is empty too; its way was not traced.
  - SC07 and the STALE rows are the bake that is due anyway.
- `test_court_day` D1: "called, moved 0.64, card false" with one game beside; the keys' suite `test_court_day_keys` is green.
- Every other suite of the twenty is green, `test_home_land` with them.

## Red
- `test_court_day` rc 1, 225 s, 0 SCRIPT ERROR, peak 4378 MB, 1 beside at start
    - [FAIL] [D1] a case chosen at the bench is called; nobody stands there yet, nothing can be judged -- called, moved 0.64, card false
- `test_shipped_cache` rc 1, 89 s, 0 SCRIPT ERROR, peak 3219 MB, 1 beside at start
    - [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
    - [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 6984f645 -> 959f8d70
    - [FAIL] [SC09] the inn that ships is of this generator -- mark none, the scripts say , file ''; STALE, rebake with tools/ci/shipped_cache_check.sh --write
    - [FAIL] [SC08] a room of another generator is refused -- taken [true, false, false]; one line more in dungeon_inn.gd gives , a comment more ; one more in the voxel library , other line endings  (37 library files)
    - [FAIL] [SC10] the houses that ship are of these builders -- mark none, the scripts say , 0 houses, 17 of other builders; STALE, rebake with tools/ci/shipped_cache_check.sh --write
    - [FAIL] [SC11] the houses' mark moves with what builds them and with nothing else -- ; moved ["", "", "", "", ""], still ["", "", "", "", ""]
    - [FAIL] [SC11] the tools of every theme's buildings count -- ["res://themes/prehistoric/prehistoric_ops.gd", "res://themes/steampunk/steampunk_ops.gd"]
    - [FAIL] [SC11] no builder takes from a script the mark leaves out -- 0 scripts; []; planted: ["planted: SettlementCity.wall_height"]
    - [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_9d0042ad0557f74d002b0e17.bin, built in 9.7 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 8faaa7444 | pass | 163 | 3.1 | 0 |
| test_place_looks | 8faaa7444 | pass | 129 | 3.0 | 0 |
| test_said_gestures | 8faaa7444 | pass | 50 | 3.1 | 0 |
| test_assembly | 8faaa7444 | pass | 58 | 3.1 | 0 |
| test_in_stocks | 8faaa7444 | pass | 52 | 3.1 | 0 |
| test_court_day_keys | 8faaa7444 | pass | 455 | 4.8 | yes |
| test_greetings | 8faaa7444 | pass | 56 | 3.1 | 0 |
| test_hamlet_people_names | 8faaa7444 | pass | 50 | 3.1 | 0 |
| test_seats | 8faaa7444 | pass | 73 | 3.1 | 0 |
| test_trouble | 8faaa7444 | pass | 145 | 4.2 | yes |
| test_grammar_fixes | 8faaa7444 | pass | 52 | 3.1 | 0 |
| test_skirts | 8faaa7444 | pass | 143 | 3.1 | 0 |
| test_elbows | 8faaa7444 | pass | 119 | 3.2 | 0 |
| test_place_folk | 8faaa7444 | pass | 147 | 3.1 | 0 |
| test_arm_clear | 8faaa7444 | pass | 66 | 3.1 | 0 |
| test_m2_fixes | 8faaa7444 | pass | 363 | 5.3 | yes |
| test_npc_kits | 8faaa7444 | pass | 48 | 3.1 | 0 |
| test_home_land | 8faaa7444 | pass | 1097 | 5.1 | yes |
