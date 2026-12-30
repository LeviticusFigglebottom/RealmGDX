# Result 1230_190235_dungeons-walk_gt5 (partial, 19:19 UTC, by GT5; 2 of 3)
- taken by GT5, 2026-12-30 19:05 UTC
- **NEITHER WALK BEGAN: 'PLAY_FAIL no mouth', and it is not the tool. In a real New Journey on e92107fb NO composed place stands at any mouth: no barrow, no mine, no cove.** Seen in the live journey (seed 1, country_rev 3, theme fantasy): 12 entrances, none with `made`; the two crypts (site_2, site_11) are free (no lord, no kind, no preset), and SiteMade.choose(rows, plan, 3) on the live plan still sets nothing, SiteMouths.heads names none.
  - On a bare plan (RegionDesign.make_plan(s, [], 0, {}), as test_site_made does) the barrow is placed in all twelve seeds, also after LordHalls.choose. So test_site_made can be green while a player never meets the barrow, and Marta's rumour of it has nowhere to point.
  - Why the live plan differs is not found yet: planted_nobody is false, the three ideas are in SiteComposer.data(), the sites have their pos as Vector2. One more probe runs.
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| run_db_play__place_bearers_fire_whole | **red** (exit 1) | 166 | 4.5 | 0 | 0 |
| run_db_play__place_bearers_fire | **red** (exit 1) | 151 | 4.5 | 0 | 0 |

Still to come: run_db_play__place_bearers_fire_whole_probe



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
