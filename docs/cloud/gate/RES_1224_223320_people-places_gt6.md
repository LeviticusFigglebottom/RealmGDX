# Result 1224_223320_people-places_gt6 (complete, by GT6)
- branch: claude/prod-people-places @ 092281ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

Taken by GT6, 22:36 UTC: test_place_folk, test_place_folk_walk, test_land_dress, test_place_bodies_walk.

**Not run: test_place_bodies and test_place_bodies_stand** (QUEUE of 17:40 ET). The bodies on this branch are older than those of a205dee8, where both ran today, and of e9cb4dfe, where they run now (1224_224222): 69 files of bodies differ. They would test what is replaced already. After the join with Y the people of the places want one stand part; name the kinds then. This is no pass.

**test_place_folk, 109 of 111,** green on 498bbdf0, so new. Both PF8, seed 2, the keeper cannot walk between his two spots:
- `floodgate`: neither `person:keeper` nor `front` has a place to stand nearby (both ways fail at the start or goal itself);
- `toll_bridge`: both spots stand well, but there is no way from one to the other.
Seed 1 is green for both.

**test_place_folk_walk, 17 of 20,** no SCRIPT ERROR: FW3 ("he goes about his work on foot") at `spore_shrine`, `sulfur_vent` and `windmill`: 0.0 m walked. In all three the row names a single spot in use (`person:keeper`, `work`, `person:miller`), so he had nowhere else to go while he was watched.
**test_place_bodies_walk and test_land_dress are green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_folk | 092281ee | **FAIL** rc=1 | 108 | 2.6 | 0 |
| test_land_dress | 092281ee | pass | 44 | 2.6 | 0 |
| test_place_folk_walk | 092281ee | **FAIL** rc=1 | 1039 | 4.4 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | 092281ee | pass | 364 | 2.6 | 0 |

**test_place_folk** @ 092281ee (rc=1, 108 s)
```
FAIL PF8 floodgate 2: on foot between its 2 spots  [96 ms; without: ; no way: person:keeper to front (start has no stand nearby), front to person:keeper (goal has no stand nearby)]
FAIL PF8 toll_bridge 2: on foot between its 2 spots  [125 ms; without: ; no way: person:keeper to front (goal not reachable), front to person:keeper (goal not reachable)]
```

**test_place_folk_walk** @ 092281ee (rc=1, 1039 s)
```
FAIL FW3 spore_shrine he goes about his work on foot  [0.0 m walked, longest step 0.00 m, spots ["person:keeper"]]
FAIL FW3 sulfur_vent he goes about his work on foot  [0.0 m walked, longest step 0.00 m, spots ["work"]]
FAIL FW3 windmill he goes about his work on foot  [0.0 m walked, longest step 0.00 m, spots ["person:miller"]]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 14, "dropped": 12, "make_ms_max": 3966.497, "set_ms_max": 100.754, "faces": 30304 }]
```
