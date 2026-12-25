# Result 1225_053556_worldgen_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-kept @ 3b0d1ee1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_country_kept, test_wild_country_nests, test_wild_country_places, 05:39 UTC. **What is not named here is free.**
The row of the roads and the river in test_country_kept will be red here again by the halves (RES_1225_052511_worldgen_gt6.md); what counts is that no other line is.

**test_country_kept on 3b0d1ee1: 66 lines green, 6 red, and all red ones are the row of the halves,** with the same river hashes as on 7b17fec7 and, for seeds 1 and 2, as the build of the saves gives on Linux (seed 3 I did not run on it). Nothing else is red; no script error.

**test_wild_country_nests, 7 of 8: WN1, the same as on c93964e1 (perf-life8), so batch 8's and not this change's.** `country_saiga_flats` at (-103, -388) lies 107.5 m from `wc:nomad_camp:-401_75:ground:1`, where the felt tents stand in another season; its rule wants 260 m from a place. The dens are planned before the camps' other grounds come into the list (traced there, RES_1225_043721_perf-life8_gt6.md). **It matters more here, by reading:** this branch keeps the plan of places and dens with the journey, so a journey begun on this version would keep the den there even when the planner is mended later. If the planner is to respect a camp's grounds, better before the version goes out than after. `CampRounds.all_grounds(list)` is already used for the bodies; the dens' plan could take the same list.
**test_wild_country_places on 3b0d1ee1: 8 of 8,** WC0 too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept | 3b0d1ee1 | **FAIL** rc=1 | 331 | 4.8 | 0 |
| test_wild_country_nests | 3b0d1ee1 | **FAIL** rc=1 | 439 | 4.8 | 0 |
| test_wild_country_places | 3b0d1ee1 | pass | 939 | 5.0 | 0 |

**test_country_kept** @ 3b0d1ee1 (rc=1, 331 s)
```
FAIL seed 1, opened: all 278 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 15, "wayside": 2 }, { "river": [[245, "1fcc55b62dca"], [245.0, "b6eda0d3485f"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_10": [[30, "8ac4de0be408"], [30.0, "7209dd4883a1"]] }]
FAIL seed 1, saved by today's game and opened again: all 278 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 15, "wayside": 2 }, { "river": [[245, "1fcc55b62dca"], [245.0, "b6eda0d3485f"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_10": [[30, "8ac4de0be408"], [30.0, "7209dd4883a1"]] }]
FAIL seed 2, opened: all 247 things of the country he knows are where they were, 4 are new [{ "river": 1, "road": 15, "wayside": 4 }, { "river": [[245, "015cd9896c45"], [245.0, "f7ff736c7aa3"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[131, "f2deda70ce97"], [131.0, "54255e5c4910"]] }]
FAIL seed 2, saved by today's game and opened again: all 247 things of the country he knows are where they were, 4 are new [{ "river": 1, "road": 15, "wayside": 4 }, { "river": [[245, "015cd9896c45"], [245.0, "f7ff736c7aa3"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[131, "f2deda70ce97"], [131.0, "54255e5c4910"]] }]
FAIL seed 3, opened: all 395 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 17, "wayside": 2 }, { "river": [[253, "8cebf76eb3bb"], [253.0, "e146ea9a7049"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[134, "ed98d857748a"], [134.0, "e3ba4b1e82d9"]] }]
FAIL seed 3, saved by today's game and opened again: all 395 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 17, "wayside": 2 }, { "river": [[253, "8cebf76eb3bb"], [253.0, "e146ea9a7049"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[134, "ed98d857748a"], [134.0, "e3ba4b1e82d9"]] }]
COUNTRY_KEPT: FAIL 6
```

**test_wild_country_nests** @ 3b0d1ee1 (rc=1, 439 s)
```
FAIL WN1 they keep their rules on the real country  [live lairs known true, faults ["country_saiga_flats: place"]]
PASS WN6 no SCRIPT ERROR; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 63, "step": 0, "tp": 0, "code": 0 } | FallNet respawns 0]
```
