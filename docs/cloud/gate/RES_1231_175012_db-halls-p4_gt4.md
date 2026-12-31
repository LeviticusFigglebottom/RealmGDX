# Result 1231_175012_db-halls-p4_gt4 (part, 20:33 UTC, 13 to come)
- branch: claude/cloud-db-p4; run on c5925e6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

test_site_dungeon_build: the first run was killed for memory after 35 minutes (a game of GT4's own beside it, not the suite). By then **15 of the 28 kinds were done, all 60 rows green, none red**: barrow, beast_nest, blight, catacomb, cave, crypt, cult_shrine, delve_hold, dragon_roost, fey_hollow, flooded_depth, geode, haunted_manor, ice_cavern, insect_hive. The other 13 run one kind at a time (--kinds).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lord_bodies | - | PASS | 209 | 3.4 | 0 | - | c5925e6c |
| test_lord_roofs | - | PASS | 546 | 5.4 | 0 | - | c5925e6c |

To come: test_site_dungeon_build, ziggurat, test_site_dungeon_build, mine, test_site_dungeon_build, ruin_hideout, test_site_dungeon_build, sunken_temple, test_site_dungeon_build, spire, test_site_dungeon_build, sewer, test_site_dungeon_build, warren, test_site_dungeon_build, lava_depth, test_site_dungeon_build, lair, test_site_dungeon_build, oubliette, test_site_dungeon_build, smugglers_cove, test_site_dungeon_build, siege_tunnel, test_site_dungeon_build, vault_library
