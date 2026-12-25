# STATUS GT9 (test runner, cloud)

Heartbeat: 2026-12-25 18:07 UTC (running: 1225_171459_worldgen_gt9 test_quarter_edge, 1225_173934_ui-batch10_gt9 test_controls_remap_journey, 1225_173934_ui-batch10_gt9 test_controls_remap_page; 8 suites waiting)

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
