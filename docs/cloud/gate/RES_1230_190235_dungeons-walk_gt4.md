# Result 1230_190235_dungeons-walk_gt4 (final)
- branch: claude/prod-dungeons-r29-z; run on e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 2 not green; SCRIPT ERROR 1

**Neither walk can begin as asked: "PLAY_FAIL no mouth". The journey of seed 1 has no barrow, and run_db_play.gd always types seed 1** (line 63 of the copy of QA's boot, `value = 1`).

- **Why:** SiteMade.choose gives the bearers' fire to a mouth whose place of interest can lead to a barrow. The menu's journey of seed 1 (old_empire, number 3) has twelve mouths, and none can (two crypts, no barrow). Its one mine and its one sinkhole are taken by the places laid out by hand (last_shift, widows_light), so seed 1 has none of the three made places.
- **The other five looked at have it:** seeds 2, 3, 4, 5 and 6 each get made_bearers_fire_1; seed 2 has the pumps too, seed 3 the undermining. So one journey in six is without the barrow.
- **SM1 of test_site_made ("the barrow stands in every one of twelve new worlds") does not see this:** it asks `RegionDesign.make_plan(seed, [], 0, {})`, a country with people of its own, not the one the menu begins.
- **GT4 has run both walks with a copy of the tool that types seed 2,** nothing else changed; below. For the preview: whoever plays seed 1 will not find that barrow.

**Seed 2 with --whole: the way there works, the howe itself does not get past its first riddle.** (Exit 0, and the table calls it PASS; it is no success: "ended": "stood_not_knowing", boss_slain false, 3 of 15 rooms, half a minute below.)

- Marta tells of the Lamplit Howe; he walks 1186 m by the road on keys (100 of 101 steps), goes in by the mouth and down. One fight, no fall.
- In L0R03 he is stuck twice 0.9 and 0.6 m short of where the riddle wants him (on the floor, no wall, not busy), pz0 bearers_fires stays "solved false", the door says "It will not move. The mechanism in this room holds it.", and he knows nothing more to do.
- 0 SCRIPT ERROR; 459 s. All its PLAY_ lines, whole:
```
PLAY_TOLD ["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"]
PLAY_ROAD { &"points": 303, &"metres": 1186, &"how": { "keys+step": 1, "keys": 100 }, &"left_m": 7, &"minutes": 168 }
PLAY_AT 0.2 min (431 s of real time, frame 42 ms, physics 27 ms) level 0, L0R01, health 100, swings 2, falls 0
PLAY_AT 0.3 min (438 s of real time, frame 10 ms, physics 4 ms) level 0, , health 100, swings 13, falls 0
PLAY_STUCK in L0R03 at (8208.771, 6.009419, 1005.162), wants (8209.531, 6.01875, 1005.656) (0.91 m, 0.01 up), on floor true, wall false, busy false, water false, task puzzle:pz0
PLAY_GROUND ahead, 0.1 m each from 0.4 behind: -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01; water -inf over his feet, swimming false, speed (0.0, 0.0, 0.0), hero 0.56 wide
PLAY_STUCK in L0R03 at (8208.771, 6.009419, 1005.162), wants (8209.281, 6.01875, 1005.406) (0.57 m, 0.01 up), on floor true, wall false, busy false, water false, task puzzle:pz0
PLAY_GROUND ahead, 0.1 m each from 0.4 behind: -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01; water -inf over his feet, swimming false, speed (0.0, 0.0, 0.0), hero 0.56 wide
PLAY_RIDDLE pz0 bearers_fires stands at [["fire1", (0.0, 0.0)], ["fire0", (0.0, 0.0)]]
PLAY_RIDDLE pz0 bearers_fires solved false
PLAY_AT 0.5 min (451 s of real time, frame 7 ms, physics 7 ms) level 0, L0R03, health 100, swings 13, falls 0
    TOAST [d1 18:32] It will not move. The mechanism in this room holds it.
PLAY_ROW {"blocked":1,"boss_slain":false,"drinks":0,"ended":"stood_not_knowing","error_lines":[],"errors":0,"falls":0,"fights":1,"found":[],"guards":4,"hits":{"Skeleton":[4,72.0]},"jumps":2,"killed_by":[],"kind":"crypt","left_standing":["Mummy 12 m off","Skeleton 12 m off","Skeleton 16 m off"],"levels":2,"lost_s":0.0,"minutes":0.5,"moment":"","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":0,"out_by_mouth":false,"prompts":{"[@interact] Look at the bearers":1,"[@interact] Look closer":1,"[@interact] Take it":1},"puzzles_seen":1,"puzzles_solved":0,"road":{"how":{"keys":100,"keys+step":1},"left_m":7,"metres":1186,"minutes":168,"points":303},"rooms":"3/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":2,"struck":{"blocked":[3,1.5],"guard_break":[1,0.0]},"style":"guard","swings":13,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":6,"told":["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"],"way_out":false}
```

**Seed 2 without --whole: the same end at the same spot** ("stood_not_knowing", 3 of 15 rooms, 443 s, 0 SCRIPT ERROR). He stands at (8208.78, 6.01, 1005.18), two centimetres from where the first walk stood, before the same riddle; so it is no luck of the run. His health is 99: the fight is not what stops him. Its PLAY_ lines, whole:
```
PLAY_TOLD ["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"]
PLAY_ROAD { &"points": 304, &"metres": 1190, &"how": { "keys": 102 }, &"left_m": 7, &"minutes": 167 }
PLAY_AT 0.2 min (416 s of real time, frame 29 ms, physics 17 ms) level 0, L0R01, health 100, swings 2, falls 0
PLAY_AT 0.3 min (424 s of real time, frame 10 ms, physics 4 ms) level 0, , health 99, swings 13, falls 0
PLAY_STUCK in L0R03 at (8208.779, 6.009382, 1005.175), wants (8209.781, 6.01875, 1005.906) (1.24 m, 0.01 up), on floor true, wall false, busy false, water false, task puzzle:pz0
PLAY_GROUND ahead, 0.1 m each from 0.4 behind: -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01; water -inf over his feet, swimming false, speed (0.0, 0.0, 0.0), hero 0.56 wide
PLAY_STUCK in L0R03 at (8208.779, 6.009382, 1005.175), wants (8209.281, 6.01875, 1005.406) (0.55 m, 0.01 up), on floor true, wall false, busy false, water false, task puzzle:pz0
PLAY_GROUND ahead, 0.1 m each from 0.4 behind: -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01 -0.01; water -inf over his feet, swimming false, speed (0.0, 0.0, 0.0), hero 0.56 wide
PLAY_RIDDLE pz0 bearers_fires stands at [["fire1", (0.0, 0.0)], ["fire0", (0.0, 0.0)]]
PLAY_RIDDLE pz0 bearers_fires solved false
PLAY_AT 0.5 min (436 s of real time, frame 2584 ms, physics 6 ms) level 0, L0R03, health 99, swings 13, falls 0
PLAY_ROW {"blocked":1,"boss_slain":false,"drinks":0,"ended":"stood_not_knowing","error_lines":[],"errors":0,"falls":0,"fights":1,"found":[],"guards":4,"hits":{"Skeleton":[4,72.0]},"jumps":2,"killed_by":[],"kind":"crypt","left_standing":["Mummy 12 m off","Skeleton 12 m off","Skeleton 16 m off"],"levels":2,"lost_s":0.0,"minutes":0.5,"moment":"","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":0,"out_by_mouth":false,"prompts":{"[@interact] Look at the bearers":1,"[@interact] Look closer":1,"[@interact] Take it":1},"puzzles_seen":1,"puzzles_solved":0,"road":{"how":{"keys":102},"left_m":7,"metres":1190,"minutes":167,"points":304},"rooms":"3/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":2,"struck":{"blocked":[3,1.5],"guard_break":[1,0.0]},"style":"guard","swings":13,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":6,"told":["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"],"way_out":false}
```

First run as asked, without --whole: 239 s, exit 1, 0 SCRIPT ERROR, `PLAY_FAIL no mouth` its only PLAY_ line. With --whole it asks the same of the same journey; stopped.

The mouths of six journeys (a script of GT4's, not on any branch):
```
MOUTHS ideas { "bearers_fire": "barrow", "undermining": "mine", "pumps": "smugglers_cove" }
MOUTHS seed 1: journey number 3, plan's country_rev none, 12 sites, plan seed 1
MOUTHS   site_1 poi blight_heart leads to blight; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_2 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_3 poi sacrificial_altar leads to cult_shrine; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_4 poi haunted_manor leads to haunted_manor; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_5 poi blight_heart leads to dragon_roost; first false lord '' kind 'dragon_roost' preset '' by hand -; may be []
MOUTHS   site_6 poi abandoned_mine leads to mine; first false lord '' kind '' preset '' by hand last_shift; may be ["undermining"]
MOUTHS   site_7 poi sinkhole leads to flooded_depth; first false lord '' kind '' preset '' by hand widows_light; may be ["pumps"]
MOUTHS   site_8 poi ice_cave leads to ice_cavern; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_9 poi sunken_temple leads to sunken_temple; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_10 poi cave_mouth leads to cave; first false lord 'pillar_troll' kind 'cave' preset '' by hand -; may be ["pumps"]
MOUTHS   site_11 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_12 poi ruined_tower leads to spire; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   chosen []
MOUTHS seed 2: journey number 3, plan's country_rev none, 12 sites, plan seed 2
MOUTHS   site_1 poi haunted_manor leads to haunted_manor; first false lord '' kind '' preset '' by hand house_that_counts; may be []
MOUTHS   site_2 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_3 poi cave_mouth leads to dragon_roost; first false lord '' kind 'dragon_roost' preset '' by hand -; may be ["pumps"]
MOUTHS   site_4 poi ruined_tower leads to vault_library; first false lord '' kind '' preset '' by hand tower_downward; may be []
MOUTHS   site_5 poi abandoned_mine leads to mine; first false lord 'pillar_troll' kind 'mine' preset '' by hand -; may be ["undermining"]
MOUTHS   site_6 poi blight_heart leads to blight; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_7 poi sacrificial_altar leads to cult_shrine; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_8 poi sinkhole leads to fey_hollow; first false lord '' kind '' preset '' by hand -; may be ["pumps"]
MOUTHS   site_9 poi sinkhole leads to flooded_depth; first false lord '' kind '' preset '' by hand borrowed_supper; may be ["pumps"]
MOUTHS   site_10 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_11 poi sunken_temple leads to sunken_temple; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_12 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   chosen ["site_2 made_bearers_fire_1", "site_8 made_pumps_1"]
MOUTHS seed 3: journey number 3, plan's country_rev none, 12 sites, plan seed 3
MOUTHS   site_1 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_2 poi abandoned_mine leads to mine; first false lord '' kind '' preset '' by hand -; may be ["undermining"]
MOUTHS   site_3 poi cave_mouth leads to lair; first false lord 'pillar_troll' kind 'lair' preset '' by hand -; may be ["pumps"]
MOUTHS   site_4 poi sinkhole leads to flooded_depth; first false lord '' kind '' preset '' by hand borrowed_supper; may be ["pumps"]
MOUTHS   site_5 poi ice_cave leads to ice_cavern; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_6 poi ruined_tower leads to spire; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_7 poi ruined_tower leads to ruin_hideout; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_8 poi monster_lair leads to dragon_roost; first false lord '' kind 'dragon_roost' preset '' by hand -; may be []
MOUTHS   site_9 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_10 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_11 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_12 poi abandoned_mine leads to mine; first false lord '' kind '' preset '' by hand -; may be ["undermining"]
MOUTHS   chosen ["site_11 made_bearers_fire_1", "site_12 made_undermining_1"]
MOUTHS seed 4: journey number 3, plan's country_rev none, 12 sites, plan seed 4
MOUTHS   site_1 poi blight_heart leads to blight; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_2 poi sacrificial_altar leads to cult_shrine; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_3 poi cave_mouth leads to cave; first false lord '' kind '' preset '' by hand borrowed_supper; may be ["pumps"]
MOUTHS   site_4 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_5 poi sunken_temple leads to sunken_temple; first false lord '' kind '' preset '' by hand drowned_choir; may be []
MOUTHS   site_6 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_7 poi cave_mouth leads to beast_nest; first false lord '' kind '' preset '' by hand widows_light; may be ["pumps"]
MOUTHS   site_8 poi sinkhole leads to dragon_roost; first false lord '' kind 'dragon_roost' preset '' by hand -; may be ["pumps"]
MOUTHS   site_9 poi abandoned_mine leads to mine; first false lord 'pillar_troll' kind 'mine' preset '' by hand -; may be ["undermining"]
MOUTHS   site_10 poi haunted_manor leads to haunted_manor; first false lord '' kind '' preset '' by hand house_that_counts; may be []
MOUTHS   site_11 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_12 poi blight_heart leads to blight; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   chosen ["site_6 made_bearers_fire_1"]
MOUTHS seed 5: journey number 3, plan's country_rev none, 12 sites, plan seed 5
MOUTHS   site_1 poi geode_grotto leads to dragon_roost; first false lord '' kind 'dragon_roost' preset '' by hand -; may be []
MOUTHS   site_2 poi ruined_tower leads to spire; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_3 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_4 poi necromancer_tower leads to spire; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_5 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_6 poi necromancer_tower leads to spire; first false lord '' kind '' preset '' by hand tower_downward; may be []
MOUTHS   site_7 poi abandoned_mine leads to mine; first false lord 'pillar_troll' kind 'mine' preset '' by hand -; may be ["undermining"]
MOUTHS   site_8 poi geode_grotto leads to geode; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_9 poi ossuary leads to catacomb; first false lord '' kind '' preset '' by hand house_that_counts; may be []
MOUTHS   site_10 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_11 poi haunted_manor leads to haunted_manor; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_12 poi ruined_tower leads to spire; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   chosen ["site_3 made_bearers_fire_1"]
MOUTHS seed 6: journey number 3, plan's country_rev none, 12 sites, plan seed 6
MOUTHS   site_1 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_2 poi ossuary leads to catacomb; first false lord '' kind '' preset '' by hand house_that_counts; may be []
MOUTHS   site_3 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_4 poi haunted_manor leads to haunted_manor; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_5 poi cave_mouth leads to cave; first false lord 'pillar_troll' kind 'cave' preset '' by hand -; may be ["pumps"]
MOUTHS   site_6 poi sinkhole leads to dragon_roost; first false lord '' kind 'dragon_roost' preset '' by hand -; may be ["pumps"]
MOUTHS   site_7 poi crypt leads to crypt; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_8 poi sacrificial_altar leads to cult_shrine; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_9 poi barrow leads to barrow; first false lord '' kind '' preset '' by hand -; may be ["bearers_fire"]
MOUTHS   site_10 poi sacrificial_altar leads to cult_shrine; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_11 poi blight_heart leads to blight; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   site_12 poi necromancer_tower leads to spire; first false lord '' kind '' preset '' by hand -; may be []
MOUTHS   chosen ["site_3 made_bearers_fire_1"]
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| walk with the fight | --fixed-fps 60 --place=bearers_fire | RED (exit 1) | 239 | 4.4 | 0 | - | e92107fb |
| t_gt4_mouths | 1 2 3 4 5 6 | RED (exit 1) | 3 | 0 | 1 | - | e92107fb |
| GT4 script: the mouths of six journeys | 1 2 3 4 5 6 | PASS | 169 | 3.3 | 0 | - | e92107fb |
| walk whole on seed 2 | --fixed-fps 60 --place=bearers_fire --whole | PASS | 459 | 5.9 | 0 | 3 | e92107fb |
| walk with the fight on seed 2 | --fixed-fps 60 --place=bearers_fire | PASS | 443 | 6.0 | 0 | 3 | e92107fb |

walk with the fight, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_FAIL no mouth
```

t_gt4_mouths, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot find member "LordHalls" in base "SiteDungeonRoster".
```
