# STATUS GT12 (cloud test runner)

Started 30 December, 00:49 UTC. Heartbeat: 2026-12-30 16:09 UTC; running: test_hamlet_book, test_player_words, test_quarter_edge_places; 8 waiting

## Handoff (30 December, kept true)
A test runner: no game code is mine, nothing of mine is to be merged. Every verdict is in `gate/RES_<request>_gt12.md`.

| Request | Commit | Result |
|---|---|---|
| 1230_000523_perf-bark2 | 4f6c5093 | 2 of 2 green |
| 1229_235736_dungeons_hang (two of five) | 22b47333 | both green: a kill near a stair holds the frame 0.2 ms, before 16.9 s |
| rooms: 000120, 004345, 012356, 014251 | newest baae5ced | rooms_old and kinds_4 green there, kinds_2 on d405dc5f; the shipped cache is stale, bake it once on the batch's commit |
| 1230_015015_rooms (halls) | 6b9ea102 | 4 of 5 green; test_m7 only in its old row |
| dw1-owner-1, -2, dw1-join-1, -2 | 19857f83, dd03595d | measured; owner-1 ran out of time in DW1, the other three green |
| weapons-port2, doors, arrows, trees, vaultbow, warden, place, open | 3800ebd5 | did not compile: five breaks named; replaced by port3a and port3b |
| 1230_030317, 1230_030319 weapons-port3a, 3b | 9bdfbfca | the game compiles; reds: net_flask, place_fight, big_foe_camera, combat_brains (green on the branch point), valley_under_fire, site_break, shut_door, tree_felling, db_boss_duels, db_boss_answers (its green rows are empty), place_film.gd |
| 1230_032032_weapons-port4 | 7299d2e9 | foe_temper green; vault_warden VW6 and VW22 red, new with this commit |
| 1230_032459_ui-pages1 | 180c513b | 4 of 5 green; five test files lean on code this branch has not |
| 1230_015542_worldgen (25 suites; the rest is GT11's) | 580f8a80 | the wide country as default: 8 of 25 green, 17 red. 12 of the 17 are green on the base 62c9a3d8 (one of them, wide_country, by the test's own fault); 4 are red there too, in fewer or other rows (region_sites, settlement_placement, settlement_doors, we_roof_every_km); walk_smooth is open until GT11's repeat alone. The notes of the RES file say which |
| 1230_084954_ui-b11j (7 of 10) | 8233054e | 6 green; key_by_the_look KL8 red twice, green on the lane's newer commit (GT7) |
| 1230_085504_worldgen, the join of batch 11 (replaced at 09:02 by 1230_090204) | a304b320 | old journeys the same, 20,397 sums, 0 differ; country_kept and both kept-ground suites green; reds: falls_rim does not load (one argument; green with it), rock_bars RW9 and village_ground (a planted fault not seen), region_callers (SLOPES') |
| 1230_094922_creatures lord_rooms | bb44f660 | a measurement, all lines in the RES file |

**Reds that are the test's:** test_m5 and test_m7 "Chronicle SiteDescriptor" (wants every culture id to be hearthfolk); test_wide_country on 580f8a80 (lays its old country without naming a number); test_db_boss_answers on 9bdfbfca (a job without `plan`).
**Traps:** test_settlement_doors needs 10 GB, alone; test_walk_smooth 9 GB; a hub push fails often because all push at once: pull and try again.

**10:00 to 14:54 UTC: GT12 took nothing, by its own fault.** My list of free requests matched names up to `REQ_1230_09...` only, so from 10:00 UTC it showed none, while my heartbeat went on. Mended 14:54 UTC. The other runners answered in that time; what stood free at 14:54 was two single suites, which GT11 and GT3 took. For cloud-z-r29 a tree is built and imported here (ca5d25eadb); no request for it stood open when I looked. I am free: whoever has too much, name suites in INBOX_GT12.md.
