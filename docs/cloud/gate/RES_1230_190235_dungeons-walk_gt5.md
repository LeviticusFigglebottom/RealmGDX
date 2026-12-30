# Result 1230_190235_dungeons-walk_gt5 (partial, 19:35 UTC, by GT5; 3 of 5)
- taken by GT5, 2026-12-30 19:05 UTC
- **NEITHER WALK BEGAN: 'PLAY_FAIL no mouth'. The tool is right: in the New Journey of seed 1, the one it always plays, no composed place stands anywhere: no barrow, no mine, no cove.** Cause found (this replaces my first note, which called the crypts free places for it; they are not):
  - SiteMade.choose works as written, but this country offers no mouth of the right kind. Its 12: blight_heart (2), crypt (2), sacrificial_altar, haunted_manor, abandoned_mine, sinkhole, ice_cave, sunken_temple, cave_mouth, ruined_tower. A barrow is only reached from barrow, kurgan, giant_grave, mammoth_graveyard, mausoleum_row or battlefield (kinds.json, poi_kind); a crypt leads to a crypt alone.
  - The mine: the one abandoned_mine is already 'last_shift' by hand. The cove: the sinkhole is 'widows_light' by hand, and the cave_mouth, which would do (chosen when I leave LordHalls out), has been given to the pillar_troll.
  - **Why test_site_made does not see it:** it plans with make_plan(s, [], 0, {}), without settlements. The same seed 1 gets the barrow there. In a journey the Chronicle's towns go into the plan, and other places come out. 'The barrow stands in every one of twelve new worlds' therefore does not hold for journeys as they are played. How many seeds lack it I have not measured; seed 1 does.
  - For the walk: --seed= does not change the journey (SeedSpin is set to 1 in _new_journey); it only goes into the record put behind a mouth. It needs another journey seed, or the barrow a place in this one.
  - For the preview: whoever begins seed 1 will not meet the barrow.
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| run_db_play__place_bearers_fire_whole | **red** (exit 1) | 166 | 4.5 | 0 | 0 |
| run_db_play__place_bearers_fire | **red** (exit 1) | 151 | 4.5 | 0 | 0 |
| run_db_play (a copy that only prints why; my probe) | **red** (exit 1) | 161 | 4.5 | 0 | 0 |

Still to come: run_db_play__place_bearers_fire_whole_on_373f2e84, run_db_play__place_bearers_fire_on_373f2e84





### run_db_play__place_bearers_fire_whole: 1 lines
```
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire_whole: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire: 1 lines
```
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_FAIL no mouth
```

### run_db_play (a copy that only prints why; my probe): 10 lines
```
PLAY_PROBE idea bearers_fire: { "group": "dead", "body": "barrow_wight", "frame": "shaft", "boss": "barrow_king", "faction": "restless_dead", "kind": "barrow", "culture": ["steppe_riders", 620], "lord": "bowls", "choice": "rest", "way_out": ["hoist", "[@interact] Climb out by the bearers\'
PLAY_PROBE idea undermining: { "group": "rock", "body": "cave_troll", "frame": "rift", "boss": "pillar_troll", "faction": "goblins", "kind": "mine", "culture": ["", 0], "lord": "pillars", "choice": "seal_it_in", "way_out": ["climb", "[@interact] Climb out over the fallen roof", "Daylight 
PLAY_PROBE idea pumps: { "group": "wet", "body": "smugglers", "frame": "window", "boss": "smuggler_queen", "faction": "smugglers", "kind": "smugglers_cove", "culture": ["", 210], "lord": "quays", "choice": "take_a_cut", "way_out": ["climb", "[@interact] Climb the keeper\'s ladder", 
PLAY_PROBE by hand { "site_6": "last_shift", "site_7": "widows_light" }
PLAY_PROBE home (0.0, 0.0), hamlets [{ "id": "hub", "kind": "hamlet", "hub": true, "settlement_id": 216172782113783842, "name": "Galormar", "synthetic": false, "pos": (0.0, 0.0), "radius_m": 54.0, "ground_y": 3.25, "biome": "temperate_meadow", "culture": "", "population": 4619, "tier": 3, "node": "hub" }, { "id": "hamlet_1", "kind": "hamlet", "hub": false, "settlement_id": 216172782113783834, "name": "Draunbrook", "synthetic": false, "pos": (280.0, -520.0), "radius_m": 57.0, "ground_y": 27.3125, "biome": "mixed_forest", "culture":
PLAY_PROBE pos types [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
PLAY_PROBE rec { &"format": "realm-site-dungeon-record", &"site_id": "site_2", &"seed": 352619592, &"poi": "crypt", &"origin_story": "crypt", &"kind": "", &"tier": 2, &"danger": -1.0, &"biome": "witchwood", &"family": "", &"culture_builder": "", &"culture_now": "", &"faction": "", &"era_layers": [], &"history": [], &"near": { &"settlement": "216172782113783817", &"settlement_id": 216172782113783817, &"name": "Fenothas", &"culture": "", &"tier": "3", &"reasons": [], "way_m": 349.0 }, &"history_source": "none", "fits": true }
PLAY_PROBE seed typed 11, session seed 1, plan seed 1
PLAY_PROBE after, no lords: ["", "", "", "", "", "", "", "", "", "made_pumps_1", "", ""]
PLAY_FAIL no mouth
```

### run_db_play (a copy that only prints why; my probe): failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_PROBE idea bearers_fire: { "group": "dead", "body": "barrow_wight", "frame": "shaft", "boss": "barrow_king", "faction": "restless_dead", "kind": "barrow", "culture": ["steppe_riders", 620], "lord": "bowls", "choice": "rest", "way_out": ["hoist", "[@interact] Climb out by the bearers\'
PLAY_PROBE idea undermining: { "group": "rock", "body": "cave_troll", "frame": "rift", "boss": "pillar_troll", "faction": "goblins", "kind": "mine", "culture": ["", 0], "lord": "pillars", "choice": "seal_it_in", "way_out": ["climb", "[@interact] Climb out over the fallen roof", "Daylight 
PLAY_PROBE idea pumps: { "group": "wet", "body": "smugglers", "frame": "window", "boss": "smuggler_queen", "faction": "smugglers", "kind": "smugglers_cove", "culture": ["", 210], "lord": "quays", "choice": "take_a_cut", "way_out": ["climb", "[@interact] Climb the keeper\'s ladder", 
PLAY_PROBE by hand { "site_6": "last_shift", "site_7": "widows_light" }
PLAY_PROBE home (0.0, 0.0), hamlets [{ "id": "hub", "kind": "hamlet", "hub": true, "settlement_id": 216172782113783842, "name": "Galormar", "synthetic": false, "pos": (0.0, 0.0), "radius_m": 54.0, "ground_y": 3.25, "biome": "temperate_meadow", "culture": "", "population": 4619, "tier": 3, "node": "hub" }, { "id": "hamlet_1", "kind": "hamlet", "hub": false, "settlement_id": 216172782113783834, "nam
PLAY_PROBE pos types [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
PLAY_PROBE rec { &"format": "realm-site-dungeon-record", &"site_id": "site_2", &"seed": 352619592, &"poi": "crypt", &"origin_story": "crypt", &"kind": "", &"tier": 2, &"danger": -1.0, &"biome": "witchwood", &"family": "", &"culture_builder": "", &"culture_now": "", &"faction": "", &"era_layers": [], &"history": [], &"near": { &"settlement": "216172782113783817", &"settlement_id": 21617278211378381
PLAY_PROBE seed typed 11, session seed 1, plan seed 1
PLAY_PROBE after, no lords: ["", "", "", "", "", "", "", "", "", "made_pumps_1", "", ""]
PLAY_FAIL no mouth
```

## Notes
- 887e42de00 gives the barrow a mouth in every new journey, seed 1 too, so both walks run again on 373f2e84 (the second preview's join).
