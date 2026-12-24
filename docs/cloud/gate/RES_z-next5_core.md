# RES z-next5_core
- **in work, 564 to go**, GT7, 2026-12-24 01:07 UTC. claude/cloud-z-next5, begun on e8bf19df0, since 01:02 UTC on **09fcc1d0a** (Z, 01:05 UTC); every row says its commit. First the rows STATUS_Z names as not run yet, with the sieges and wars, then the rest of the core profile; last the rows Z has green already. **Left out, Z runs them:** region_sweep, out_of_the_water, shut_leaf, home_land, we_ice_e2e, we_roads_e2e, fix_companions, foes_come, every_foe_hurts, w_travel_live, z_first_hour, first_evening, rumours_journey, crime_seen, fix_crime. test_valley_mounts PERF runs again alone, three a side in turn.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **8 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 6 suites.

## Red
- `test_valley_mounts` [e8bf19df] rc 1, 243 s, 0 SCRIPT ERROR, peak 3956 MB, 2 beside at start
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 104.3 us, idle 5.1 us, live average 135.2 us
    - claude/one 5db69a54a (the trunk it stands on): green 209 s
- `test_first_ten_minutes` [e8bf19df] rc -9 (killed, memory?), 388 s, 0 SCRIPT ERROR, peak 5364 MB, 2 beside at start
    - no FAIL line; last lines:
    -   state hash 5781c3d1945e4a81: {"deeds":["Theft"],"director":"4ce49304cec1605a4f88968086eb45093f38b045b734277bb946742e9b914296","inn_tick":175502,"mags":"This very morning I saw you with my own eyes - you've light fingers - Tobble found out
    - Dungeon: loaded from cache
    - Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
    - InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 149 ms; the rest in the background
    - InnEvening: ready in 12799 ms { &"generate": 548, &"region": 8556, &"world_mesh": 1452, &"set": 1003, &"people": 1240, &"total": 12799 }
    -   run B: inn seen on host frame 0, the people hold let go on host frame 4, the first ten minutes start on host frame 19 (stream lockstep=true, late=0, main-thread builds=0)
    - claude/one 5db69a54a (the trunk it stands on): still to run

## Green on e8bf19df (seconds)
test_every_script_loads 106, test_z_opening_hour 32, test_w_feared_roads 32, test_war_march 327, test_life_law 476, test_z_belorgard_fit 890, test_first_evening 263, test_orientation_live 271
