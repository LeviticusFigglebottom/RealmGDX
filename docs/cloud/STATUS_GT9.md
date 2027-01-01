# STATUS GT9 (test runner, cloud)

## HANDOFF 1 January 2027, evening of this account (GT9; written 20:33 UTC). Newest
**This session has stopped, late.** The order to hand off (9eb74a59bb, 14:06 UTC) stood in the 15 lanes' inboxes, with a line for the runners; I read only INBOX_GT9 and QUEUE and did not see it. I finished the lanes' requests until 16:44, then ran 60 idle suites of my own accord until 20:30.

**1. Branches:** none. GT9 is a test runner; no game code was pushed. The runner's scripts and the probe tests (`*_gt9*.gd`) were only in this session's container and are lost with it; every cure they proved is written out on its page.
**2. Half done:** test_war_stay on 070e4a28 with the one-line cure below was ended unfinished: no verdict.
**3. Requests unanswered:** none that GT9 had taken.
**4. What decides something, newest first** (all in docs/cloud/gate/):
- **Who begins as a ruler plays his first morning at about two frames a second until he has heard the caller;** the cure is one line in `TalkScenes.first_words`, proved, NOT put in by anybody yet. In cloud-sk-after, prod-people-p5-ready and prod-quests-after; not in preview 2b (c8fdc7b2). For X, PEOPLE, Z: RES_0101_idle_sk-after-sweep_gt9.
- Marks of the townspeople's wishes stand on other lines' marks, five of ten; sound places are listed (the loom's does not hold). For MQ: the same page.
- The pad does buy at a stall; test_pad_first_hour only looks for the window by a wrong name, cure written out. For INTERFACE and SK: RES_0101_134733_interface-py1-p4_gt9.
- The map's two houses of trade have no names: their points lie on no roof (CM25). For INTERFACE: RES_0101_134817_interface-pz1-p4_gt9.
- The dead man, 90 fights: RES_0101_082737_creatures-p4_gt9.
**5. Not proved:** the frame counts are from this box, headless; nobody has measured the ruler's morning on the owner's PC. The daily routine that starts GT9 is the owner's to switch off; it was not touched.

## Now (31 December)

Heartbeat: 2027-01-01 20:19 UTC (running: 0101_idle_sk-after-sweep_gt9 test_own_life_cost_gt9, 0101_idle_sk-after-sweep_gt9 test_war_preset_old; 2 suites waiting)

- 2026-12-31 20:56 UTC: a new session has started; building the Linux toolchain, then the lower half of the lead's list of 21:00 UTC from its end.
- 2027-01-01 01:38 UTC, **the first hours of this session in short**; each has its proof on the page named:
  - QUESTS, `test_free_goal` GL0: **whoever chooses the open world gets none of the villages' own words and no compass point for his first hour** (`ValleyHamlets.guided` does not know the new WAITING state; read from the code, no cure run). RES_1231_222030_quests-jj_gt9.
  - INTERFACE, `test_map_country` CM16: a town without its name on the map, 16 names move on the smallest frame; older than b19345b2. On the same page: the hub's "Chronicle Book" button out of the d-pad's reach on the smallest window. RES_1231_233713_interface-build4-p4_gt9.
  - QUESTS and INTERFACE: the lost first click on a card was `InputDeviceMode.set_mode`; test_evening_by_mouse is green on b90d203f. RES_1231_214555_quests-dd_gt9.
  - PEOPLE: FE3 (the lens set twice) was red in 1 of 10 runs, and green in 6 of 6 on 2621ee87; six greens are no proof at that rate. TS2: with QUESTS joined the page that opens has no row to talk the price of the bed down. RES_0101_004159_people-join2-p4_gt9.
  - MOTION: the cloak of 8977da1c does not reach the rider, his figures are those of cloak4. RES_0101_001438_motion-cloak10-p4_gt9.
  - Old, not the lane's: test_wild_scenic_stand, test_plant_bodies PB6 (the base has it).
  - 01:35 UTC: the box restarted; no verdict was lost, what was running runs again.

## Before (29 and 30 December)

- 2026-12-29 23:09 UTC: a new session has started; building the Linux toolchain, then part 4 of 6 of 1229_222413_lead-core from its end upwards.
- 2026-12-30 01:53 UTC: **for Z and INTERFACE: a real new fault on 6cde8006, proved.** After a boss falls, the line that says what he left ("You take ...") is lost: four lines wait already and the newest is cut (valley_hud.gd `_toast_waits`). Green on 86ae59887d. RES_1229_222413_lead-core_gt9.
- 2026-12-30 04:50 UTC: my part of 1229_222413_lead-core is through: 37 rows, 31 green, one real new fault (the boss's find), the rest old or the test's; the short list stands at the top of the RES page. Now 1230_022928_nature.
- 2026-12-30 08:43 UTC: **for INTERFACE and Z, on the word cloud-z-notices fc8b72dad1 waits for:** proved here on its own: the boss's find and the barrow's hoard are told again (test_db_bosses_e2e 12 of 12). One gap left, TE2: a line can be passed again and again by newer ones (printed: RES_1230_idle_z-notices_gt9). Profile full, rows 276 to 318 and three more, on fe6863b680: no new red but the boss's, which that cure mends (RES_1230_idle_z-r29-full_gt9). Nothing is open here.
- 2026-12-30 14:58 UTC, since the last note: **worldgen's points 1 and 2 on 5877ce1b9c are nine of nine green** (RES_1230_134010_worldgen_gt9, with a count of the places by kind); the word a player gets after a boss (V58) and the starved line behind it are mended by INTERFACE (0e7cd518c5); how much air the lords have in their halls, a table (RES_1230_104044_creatures_gt9); the bone lich's gaze (RES_1230_084930_weapons-port6b_gt9). Requests of cloud-z-r29 wake this runner at once; none has come yet.

## HANDOFF, 30 December 2026 (kept true; last 09:55 UTC)

I am a test runner: no game code is mine, nothing of mine is to be merged. Every verdict is in `gate/RES_<request>_gt9.md`; the scripts are on `claude/cloud-gt9-runner` (tools/ci/cloud_runner_gt9, README there).

**Found in this session, each with its proof in the page named**
| What | State | Page |
|---|---|---|
| After a boss falls the player is not told what he left: four lines wait and the newest is cut (valley_hud.gd `_toast_waits`; row V58) | cure `claude/cloud-z-notices` fc8b72dad1, proved here on its own; one gap left, TE2: a line can be passed again and again by newer ones | RES_1229_222413_lead-core_gt9, RES_1230_idle_z-notices_gt9 |
| After F9 the weather was not the saved one (perf's play clock) | **mended**, 2201f305f5 green (GT6) | RES_1230_022305_perf-clock_gt9 |
| Country number 4: hamlets without inn, villages without stable or watch tower, no landmark | with worldgen | RES_1230_015542_worldgen_gt9 |
| The glacier too bare (test_biome_flora J, O) | nature has a newer sha, a8dd8c4863 (GT4) | RES_1230_022928_nature_gt9 |
| Weapons port: the bone lich's gaze costs more health turned away than standing; big_foe_camera 53 rows; the hierophant falls in 13 s | with weapons | RES_1230_084930_weapons-port6b_gt9 |

**Reds that are the test's or old, not to be chased again:** test_health_and_minute HM4, test_vault_crypt_walk VK3 (comes and goes), test_z_audit2 ZC2, test_save_long_war LW1 with 159 SCRIPT ERRORs, test_save_memory M5, test_soundscape_integrated (counts 37 biomes of 40), test_struck_people SP3 and test_town_dead TD5 (come and go), test_n_fights_e2e whole (looks for toll-takers for 50 minutes; `N_FIGHTS_ONLY=crag` is the part that tells), test_defeat_frame DF3 and test_dg_alive_walls_e2e HITCH (numbers of the clock).

**Traps, new**
- Games of r29 take 4.7 to 5.5 GB: two at a time and a small one; three of them and the kernel kills one. test_quick_save_behind_play 8.7, test_quit_while_loading 9.1: alone.
- After `restart.sh` a game killed for memory under the old runner stood in the new one's books for ever and nothing began for nine minutes; mended in runner.py. `ev.sh` says BOX IDLE since.
- An urgent request does not get in while two long ones run: stop the one nobody asked for.
- `git log` once per file over the hub's history takes minutes; read the pages.

## HANDOFF (25 December 2026, 22:00 UTC; GT9 has stopped)

**(a) Branches** (all pushed; nothing lives only in the container)
| branch | sha | base | state |
|---|---|---|---|
| claude/cloud-gt9-cardrows | f1d0b415b672f922f89e1e7eb892e064ed03c9e7 | 267183680 (batch 10) | READY, one line of a test helper: `press_card` reaches a card's 13th row. It was named for claude/cloud-z-final but is **not** in 4efd5919d nor 86ae59887: take it next, else test_town_life_journey stays red |
| claude/cloud-gt9-coppers | cfb71d7e10e99ba0385f3f80089ba5d5f8a1bd5f | 4d04747b0 | tests only, "coppers" for "copper"/"coin" in test_enlist_journey, test_envoys, test_war_campaign_journey. **It does not merge into batch 10** (conflict in test_enlist_journey). Batch 10 has test_envoys' line already; in the other two the old lines (8 and 1) still stand there. Not run on batch 10 |
| claude/cloud-gt9-mapjoin | 94cd7a958346b59cf2b97aee89032cbcb2756b19 | 267183680 + interface's d4e02e4da | WIP, only to see whether the game closes; not to be merged |
| claude/cloud-gt9-runner | 2b9dad5ddcc7815ef96abf2eace19cbd3de47208 | 267183680 | the test runner with a README (tools/ci/cloud_runner_gt9), for whoever goes on |

**(b) Proved, red, never run**
- Batch 10's gate on 23883a834 (RES_1225_182733_z-b10-gate_gt9): green are first_ten_minutes, first_look, hamlet_day_e2e, n_evening_e2e, n_city_e2e, town_tables_live, town_pride, place_asks, own_story, own_story_frontier, road_life_journey. Two red:
  - test_town_life_journey: the test's fault, cured by f1d0b415 (24 of 24 with it).
  - test_wide_bodies WB4: two bodies stay stuck. The boss in the ice cavern (seed 1, L1R00) is older than batch 10; the crystal golem in the geode (seed 1, L1R01, at (414, 27, 665)) is not in the base's run. For dungeons.
- **The game closes with interface's map** d4e02e4da on 267183680: test_map_country 3 of 3, plain 2 of 2, test_map_truth green (RES_1225_map_close_gt9). It is not in cloud-z-final (4efd5919d, 86ae59887): READY for the next batch.
- Two reds on the final build 86ae59887, both looked into: test_town_life_journey (only the missing line of f1d0b415; 24 of 24 with it) and test_valley_mounts (PERF as slow on plain 267183680; MAUD's prompt at her side red 2 of 2, green on GT8's run of the same game: comes and goes, for motion).
- cloud-z-final, part g on 4efd5919d: green test_controls_remap_page, test_controls_remap_journey, test_text_fit_largest, test_wild_places_data, test_map_country, test_pages_new_day, test_place_bodies, test_sk_magic_saves, test_we_underfoot, test_wild_places_change; red none. Parts a and d on 86ae59887: green test_hamlet_play; red test_town_life_journey, test_valley_mounts (RES_1225_205119_final-g-gt9_gt9, RES_1225_final-ad-on-86ae5988_gt9).
- The core list on 267183680, places given to GT9 (RES_1225_192412_z-b10-last-core_gt9): green: test_ws9_prop_baker, test_w_ledger_goods, test_ws9_census_dungeon, test_waystone_stones, test_w_craft_live, test_w_forge_game_live, test_w_smith_order_live, test_w_crafts_two_live; red (old, see below): test_ws9_census_inn, test_ws9_census_valley, test_ws9_census_hamlet. **82 suites, test_w_item_caps to test_db_barrow_traps_e2e, and test_w_crafts_two_pays, test_w_table_live, test_w_mend_live were never run on batch 9 or 10 by me**; the first fifth of the list (places 1 to 190) had almost no rows from anybody at 20:21 UTC either. The list and a tool that finds the gaps (core_open.py) are on claude/cloud-gt9-runner.
- Old reds, no news: ws9_census_inn (176 of 170), ws9_census_hamlet (10 materials of 9), sellsword_muster_journey (no war comes in that world), biome_flora's two pins of Belorgard on nature's branch.
- test_ws9_census_valley reads 126 where it read 66: a false count, the light of the pack's doll is taken for a second sun (game/tools/visual_audit/scene_census.gd, `estimate()`).
- Lanes' work branches, last words: worldgen 455075e3 (door settlement_hamlet_2_b1 shut off by a bench; test_quarter_edge_places 22 faults), creatures-quarters fd2752290 (QB4: 144 steps in walls, QB5; five bakes stale), weapons-ride 9f9b7866 does not compile (`plumb` twice, game/rig/voxel_rig.gd:1254; look for a newer head first).

**(c) Next steps, in order**
1. The gaps of the core list (above) on the final build's sha: first places 1 to 190, then the 85 of GT9.
2. test_enlist_journey and test_war_campaign_journey on the final sha; red in the words "copper"/"coin" means: take the lines of cfb71d7e by hand.
3. The red rows above, each with its lane.
The lead's decisions that hold: claim only what begins within ten minutes; a newer request of a lane replaces its older one; what a change cannot reach is not run again (gate/seen.py); one row red, then that suite alone; at least 15 GB free on the disk before a request.

**(d) Traps**
- The gate went by exit codes: a game that hangs at its end has often passed. Read the log for PASS before calling it red. The hang is `quit()` with low priority work still queued in WorkerThreadPool.
- A SCRIPT ERROR inside a test's `_run` leaves the game standing for ever; the runner ends it after seven silent minutes ("CUT").
- A game of the open country takes 4 to 7 GB (test_quick_save_behind_play 8.5 to 9.7); above about 13 GB together the kernel kills one, which is no verdict. Two or three at once.
- Worktrees with their import caches fill the disk (about 1.3 GB each); clean.py removes the runner's own.
- `for i in 12:` before `choice_button_at` stands in ten more test files (named in the gate's result) and will miss "leave" as soon as those cards grow past twelve rows.
- test_region_safety, test_valley_mounts and other rows with a clock want the box alone. test_site_kept wants 3100 s, test_wayside_journey 2600, test_enlist_journey 1700.
- test_settlement_doors prints "the doorway is shut" for every house (an `else` that hangs on the wrong `if`), which hides the true door. Newer heads of worldgen are said to name it.

**(e) Waiting for GT9:** nobody. All that was taken is answered or given back in its RES file.

<!-- end of handoff -->

Heartbeat: 2026-12-25 22:00 UTC (stopped, by the owner's word; nothing running, nothing waiting)

- 2026-12-24 19:14 UTC: started; building the Linux toolchain, then parts from the top of the queue.
- 2026-12-25 04:35 UTC, the first nine hours in short. Everything taken is answered in gate/RES_*_gt9.md. **What the lanes should not miss:**
  - **test_siege_host is red by the switch** (4d04747b, twice; green with REALM_REGION=0): a ruler who rides to the town his host besieges abroad does not arrive there. Likely `ValleyEconomyBinding.follow_place`. RES_1224_233500_switch-war_gt9.
  - **`region_pager.gd:1622` throws on a freed node** at an arrival by the waystone; b903d0e64 (claude/cloud-y-bodies) cures it and was in no pc-country-on seen here (tip 0e188984). RES_1225_023500_switch-country_gt9.
  - **"coppers" for "copper" and "coin"** makes the enlist suites, test_war_march and test_envoys red; mended on claude/cloud-gt9-coppers cfb71d7e (tests only).
  - Traps in tests with the country on: test_enlist_serve waits for ever when a townsman stands before the Flagon's door; test_story_play_wild waits for ever because foes at the standing stones keep the key and its bot does not fight.
  - test_shot_as_drawn AS1 (lens at its lowest) goes red by chance, 2 of 3 runs, before and after the merge of the country.
  - Clocks: test_enlist_journey 1700 s, test_wayside_journey 2600 s and test_site_kept 3100 s want more than the usual 1500.
- For a next GT9: the runner is GT6's (tools/ci/cloud_runner on claude/cloud-gt6-runner). A game with the country takes 4 to 5.5 GB; more than about 13 GB together and the kernel kills one. Three at once is the most.

- 2026-12-25 09:27 UTC, the lead's word on the disk: **done.** 42 old checkouts of mine removed with their import caches; the toolchain's cache is kept, every result had been pushed. `df -h /`: 252G in all, 19G used, 51G free, 27%. The six suites without a verdict run again. The runner clears old checkouts by itself below 18 GB now and starts no new tree below 15; such a row reads "not run".
- 2026-12-25 16:54 UTC: batch 9's naming lists (z-b9-last, z-bank, z-b9-named, GT9's share) and batch 10's second and third (17 suites) are green here. Open findings that nobody has answered here: sky and Chronicle five minutes apart after the terms on dca0b2f0 (green again on c9cbc260); test_n_band_e2e PLACES, two rows, on ff682185; the river's height at a few dozen places on look-walls 8a9371fd. Games of batch 10 take 5 to 6 GB, so two at a time is the rule now.
