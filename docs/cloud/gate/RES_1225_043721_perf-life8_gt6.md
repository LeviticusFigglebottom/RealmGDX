# Result 1225_043721_perf-life8_gt6 (complete, by GT6)
- branch: claude/prod-perf-life8 @ c93964e1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_every_script_loads, test_wild_country_places, test_wild_country_nests, test_places_apart, test_wild_places_data, 04:39 UTC. **What is not named here is free.**

**test_wild_places_data, 18 of 19, a line of text and not perf's:** WD19 (new in batch 8, 3a3140e7) wants every loss of money on the road to name the sum. One of 14 does not: `data/surfacing/wild_encounters.json:107`, "talk", `lose`, `"money": "-duty"`: "He shows you all of them, one by one, slowly. Every one is good. You pay the duty and have lost the time." It came with the Free Cities' guild quarrel (0f81cdc8, 23 December). "You pay {duty}, ..." cures it. For Z, whose batch joins the two.
**test_wild_country_nests, 7 of 8, new on this tree:** WN1, `country_saiga_flats` at (-103, -388) stands nearer to one of the country's places than its own rule allows (`place_clear_m`, 260 m). Green on 0e188984, 5ab585d8, 0b59c99d, dd142609 and 8f9e60ba; the dens lie elsewhere on this tree.
  **Named by a trace: it is a camp's other ground.** 107.5 m off lies `wc:nomad_camp:-401_75:ground:1` (`site:camp_ground`, the trodden ring where the felt tents stand in another season), at (-145.5, -487.1). It is in `country_list` but not in the base list. `ValleyPlaces` plans the dens against the base (`country_nests = wcn.plan(..., country_list)`), and only afterwards `CampRounds.as_of` puts the season's grounds and old rings in; no other place lies within 110 m (I did not list those between 110 and 260 m; the base places are kept at 260 by the plan itself). So the dens do not know a camp's rounds, and in the season when it stands there the tents are 107 m from the saiga. The rounds came with c2abf92a and 9079d432, which none of the green shas has. Two ways: the den's plan keeps clear of every ground in a camp's `rounds`, or the rule leaves old rings out (then the season with the tents still wants the first). For the wild places' lane; perf's change has no part in it that I can see.
**test_wild_country_places, 8 of 8: WC0, long red, is mended on this tree:** 9 places by 7130 m of country road (0 m and 2 places on 0e188984). test_places_apart 4 of 4.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c93964e1 | pass | 114 | 3.0 | 0 |
| test_wild_country_places | c93964e1 | pass | 917 | 4.8 | 0 |
| test_wild_country_nests | c93964e1 | **FAIL** rc=1 | 411 | 4.9 | 0 |
| test_places_apart | c93964e1 | pass | 143 | 3.2 | 0 |
| test_wild_places_data | c93964e1 | **FAIL** rc=1 | 32 | 3.1 | 0 |
| test_wild_country_nests (traced_to_WN1) | c93964e1 | **FAIL** rc=1 | 108 | 4.1 | 0 |

**test_wild_country_nests** @ c93964e1 (rc=1, 411 s)
```
FAIL WN1 they keep their rules on the real country  [live lairs known true, faults ["country_saiga_flats: place"]]
PASS WN6 no SCRIPT ERROR; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 63, "step": 0, "tp": 0, "code": 0 } | FallNet respawns 0]
```

**test_wild_places_data** @ c93964e1 (rc=1, 32 s)
```
FAIL WD19 whoever takes his money on the road names the sum (planted: a line that does not)  [14 takings, silent ["talk lose: He shows you all of them, one by one, slowly. Every one is good. You pay the duty and have lost the time."]]
```

**test_wild_country_nests (traced_to_WN1)** @ c93964e1 (rc=1, 108 s)
```
FAIL WN1 they keep their rules on the real country  [live lairs known true, faults ["country_saiga_flats: place"]]
```

test_wild_country_nests (traced_to_WN1) @ c93964e1, lines asked for:
```
  COUNTRY ground country_elk_shallows at (516, -886) biome pine_upland, 43 m off the road, n 6.0
  COUNTRY nest country_bear_scree at (-754, -544) biome pine_upland, 42 m off the road, n 3.0
  COUNTRY ground country_saiga_flats at (-103, -388) biome steppe, 44 m off the road, n 13.0
  GT6 near country_saiga_flats wc:nomad_camp:-401_75:ground:1 site:camp_ground now (-145.5005, 22.82977, -487.0899) base none 107.5 m season autumn
FAIL WN1 they keep their rules on the real country  [live lairs known true, faults ["country_saiga_flats: place"]]
```
