# Result 1230_190235_dungeons-walk_gt5 (final, 19:35 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-30 19:05 UTC
- **NEITHER WALK BEGAN: 'PLAY_FAIL no mouth', and it is not the tool. In a real New Journey on e92107fb NO composed place stands at any mouth: no barrow, no mine, no cove.** Seen in the live journey (seed 1, country_rev 3, theme fantasy): 12 entrances, none with `made`; the two crypts (site_2, site_11) are free (no lord, no kind, no preset), and SiteMade.choose(rows, plan, 3) on the live plan still sets nothing, SiteMouths.heads names none.
  - On a bare plan (RegionDesign.make_plan(s, [], 0, {}), as test_site_made does) the barrow is placed in all twelve seeds, also after LordHalls.choose. So test_site_made can be green while a player never meets the barrow, and Marta's rumour of it has nowhere to point.
  - Why the live plan differs is not found yet: planted_nobody is false, the three ideas are in SiteComposer.data(), the sites have their pos as Vector2. One more probe runs.
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| run_db_play__place_bearers_fire_whole | **red** (exit 1) | 166 | 4.5 | 0 | 0 |
| run_db_play__place_bearers_fire | **red** (exit 1) | 151 | 4.5 | 0 | 0 |
| run_db_play__place_bearers_fire_whole_probe | **red** (exit 1) | 161 | 4.5 | 0 | 0 |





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

### run_db_play__place_bearers_fire_whole_probe: 10 lines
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

### run_db_play__place_bearers_fire_whole_probe: failing lines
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
