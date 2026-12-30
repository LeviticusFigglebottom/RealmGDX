# Result 1230_190235_dungeons-walk_gt4 (part, 19:20 UTC, 2 to come)
- branch: claude/prod-dungeons-r29-z; run on e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 1

**Neither walk can begin as asked: "PLAY_FAIL no mouth". The journey of seed 1 has no barrow, and run_db_play.gd always types seed 1** (line 63 of the copy of QA's boot, `value = 1`).

- **Why:** SiteMade.choose gives the bearers' fire to a mouth whose place of interest can lead to a barrow. The menu's journey of seed 1 (old_empire, number 3) has twelve mouths, and none can (two crypts, no barrow). Its one mine and its one sinkhole are taken by the places laid out by hand (last_shift, widows_light), so seed 1 has none of the three made places.
- **The other five looked at have it:** seeds 2, 3, 4, 5 and 6 each get made_bearers_fire_1; seed 2 has the pumps too, seed 3 the undermining. So one journey in six is without the barrow.
- **SM1 of test_site_made ("the barrow stands in every one of twelve new worlds") does not see this:** it asks `RegionDesign.make_plan(seed, [], 0, {})`, a country with people of its own, not the one the menu begins.
- **GT4 runs both walks now with a copy of the tool that types seed 2,** nothing else changed; their PLAY_ lines come here. For the preview: whoever plays seed 1 will not find that barrow.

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

To come: walk whole on seed 2, walk with the fight on seed 2
