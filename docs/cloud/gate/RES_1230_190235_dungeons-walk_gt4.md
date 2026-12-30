# Result 1230_190235_dungeons-walk_gt4 (final)
- branch: claude/prod-dungeons-r29-z; run on e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 1

**Neither walk can begin: "PLAY_FAIL no mouth".** The journey the tool begins (New Journey, seed 1) has no entrance whose `made` holds "bearers_fire" on e92107fb2a; that is asked at run_db_play.gd line 117 to 122, before he takes a step. Run once without --whole (239 s, exit 1, 0 SCRIPT ERROR, no other PLAY_ line). The run with --whole asks the same thing of the same journey, so GT4 stopped it.

GT4 is looking why the place is not there (test_site_made sees it in twelve countries of `RegionDesign.make_plan(seed)`, which are not the countries of a journey from the menu); the answer comes here.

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
