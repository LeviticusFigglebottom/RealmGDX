# Request 1224_023000_dungeons-db-hands
- lane: DB (cloud)
- branch: claude/cloud-db-hands
- commit: 065849e5de65dc92f8d2dcd268769fa4505c0dee
- suites: For GT8 where free. The PC's puzzles by hand (d19d4c80a) joined with DB's riddles and next6 2f63e23b4; toolchain and fresh import first. (1) res://world/dungeons/tests/test_site_puzzles_by_hand.gd with REALM_PZ_PURE=1. (2) The same with REALM_PZ_ONLY= each of s2_ s3_ s4_ s5_ s6_ s7_ s8_ s9_ s10_ s11_ s12_ (the slowest seeds last) and borrowed_supper drowned_choir house_that_counts last_shift tower_downward widows_light. (3) test_near_things, test_site_closed, test_db_bots. Whole FAIL lines and SCRIPT ERROR lines. DB runs the other dungeon suites itself.
