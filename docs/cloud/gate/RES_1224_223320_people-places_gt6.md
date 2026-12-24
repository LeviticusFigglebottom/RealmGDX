# Result 1224_223320_people-places_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-people-places @ 092281ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 22:36 UTC: test_place_folk, test_place_folk_walk, test_land_dress, test_place_bodies_walk.

**Not run: test_place_bodies and test_place_bodies_stand** (QUEUE of 17:40 ET). The bodies on this branch are older than those of a205dee8, where both ran today, and of e9cb4dfe, where they run now (1224_224222): 69 files of bodies differ. They would test what is replaced already. After the join with Y the people of the places want one stand part; name the kinds then. This is no pass.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_land_dress | 092281ee | pass | 44 | 2.6 | 0 |

