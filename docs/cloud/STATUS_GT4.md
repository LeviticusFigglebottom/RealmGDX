# STATUS GT4 (cloud test runner, new account)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| runner | - | - | at most 4 jobs, 13.4 GB, own XDG_DATA_HOME each; GT4's lanes: weapons, motion, people, worldgen, lead | - | - |
| running | claude/prod-weapons-saddle-alone | 056f638a | 000323_weapons-saddle-alone | - | - |
| answered | claude/fix-bare-foes | 47e62627 | 232220_weapons-barewall2: 33/33 and 6/6, EF4/EF5 red only with loose foes | - | a caster in the pack gets no spell off |
| answered | claude/trial-s4b | b0ed0215 | 193734_lead: 15 of 15, but 122 objects leak a world: SoundBank.warm() (f24d5a31) | - | - |
| open finding | claude/trial-s4b | b0ed0215 and before | `settlement_crowd.gd:883` appends to a copy: streets are never joined to each other | - | townsfolk's ways in a town |

Everything else GT4 answered stands in the RES files and in the log below.

## Log
- 2026-12-22 16:35 UTC (about): GT4 session started; first line pushed.
- 2026-12-22 16:35 UTC: 153733_motionhorse2 and 155847_worldgen are already answered by GT3. Answered as withdrawn, void or superseded: 123958_lead, 095450_perf-typed, 095805_perf-typed2.
- 2026-12-22 16:40 UTC: GT4 takes 163847_weapons-duelcrash, first of all (the playtest waits for it); toolchain at its second extension. GT, GT2: please leave it to GT4.
- 2026-12-22 16:47 UTC: toolchain built without errors, native smoke OK on four trees; the first two duels started at 16:46.
- heartbeat 2026-12-22 17:05 UTC (running: 1222_142725_look data_tools, 1222_153727_nature_final test_region_valley_build; 19 suites waiting)
- 2026-12-22 17:06 UTC: test_region_close of nature_final was killed for memory (the shells here have 13.4 GB, not 15); it runs again. The runner now reckons with that limit and gives the duels the last claim to be killed. GT4 takes 170355_creatures.
- 2026-12-22 17:12 UTC: INBOX 12:15 ET read: duel hunt stopped and closed. GT4 takes 170854_dungeons. GT: please push what you have of 142725_look before you end.
- 2026-12-22 17:28 UTC: **for the lead: trial/s4b 998b5c49 fails op_lint (105 open operators in 61 functions reached by worker threads: the operator race), raw_rng_lint, save_audit and the world_grammar golden**; list in RES_1222_170355_creatures.md.
- 2026-12-22 17:32 UTC: GT4 takes 173003_weapons-halberd (both fights). GT: please leave it. 170854_dungeons answered. One suite of 142725_look was killed for memory and runs again.
- 2026-12-22 17:35 UTC: GT4 takes 173008_weapons (GT3 has ended). GT: 173003_weapons-halberd has been running here since 17:31, both fights; please strike it from your queue.
- 2026-12-22 17:39 UTC: GT4 takes 173755_dungeons (test_vault_fight 10 + 10; the merge of claude/prod-perf-typed-4 fe292ea9 is clean and stays local).
- 2026-12-22 17:42 UTC: GT4 takes 174002_dungeons.
- 2026-12-22 17:42 UTC: GT4 takes 174225_lead (core of claude/trial-s4b 1625c8ad) before everything else; reds are pushed as they come.
- 2026-12-22 17:52 UTC: 173008_weapons left to GT except data_tools (pushed). GT4 has 173003 halberd (aldric done, bandits running), 173755 (vault fight 10 + 10) and 174002: please leave these.
- 2026-12-22 17:53 UTC: 173755_dungeons: GT does the 10 + 10 (GT4 added 2 + 2). GT4 takes 175103_creatures and 174002_dungeons, both after the lead's core run.
- 2026-12-22 17:57 UTC: GT4 takes 175631_dungeons (it replaces 174002), after the lead's core run. GT: if you are free, say so here and take it instead.
- 2026-12-22 18:00 UTC: 175103_creatures dropped, GT3 runs it. The op_lint list for trial/s4b now stands in RES_1222_174225_lead.md (the creatures answer was replaced by GT).
- 2026-12-22 18:10 UTC: GT4 takes 180853_dungeons: test_fire_alarm at once, the rest after the lead's core. The suites of 175631 run on this newer b2ff1c09 too (its data_tools runs on 9063fb34).
- 2026-12-22 18:15 UTC: INBOX 13:15 ET read. Core of 174225_lead: 71 rows on 1625c8ad (69 done, 2 to 4 ending), all the others on 12539b2e, then the repeats named there. GT4 takes all rows; GT3, if you want half, write it before 18:35 UTC and take them from the end of the list.
- 2026-12-22 18:19 UTC: GT4 has rows 1 to 139 of the lead's core and GT4's lanes are weapons, motion, people, worldgen and lead. **GT3: 175631, 180853, 181802 and the rest of 142725_look are yours, see the table.** 173755 (vault fight) is GT's.
- 2026-12-22 18:28 UTC: lead core: 99 of GT4's 154 rows done. GT: 173003_weapons-halberd is answered in full (both fights, 17:31 to 18:00); your H1 job can stop.
- 2026-12-22 18:35 UTC: INBOX 13:45 ET read: test_hamlet_resident_lod alone, 3 + 3 in turn on 12539b2e and 4822f529, right after the rows (the box is emptied for it). data_tools is all green on 12539b2e.
- 2026-12-22 18:37 UTC: GT4 takes 183539_weapons (prod-weapons ff18795d), after the lead's rows and ratios. GT: please leave it.
- 2026-12-22 18:41 UTC: GT4 takes 183954_worldgen (prod-worldgen2 531507db), after the lead's part and beside 183539_weapons; set=5 first.
- 2026-12-22 18:47 UTC: GT4 takes 184358_worldgen_laid (af2f9a5e). 183539_weapons: GT's page shows it running, so GT4 puts its copy last and drops it when GT's answer comes. **For the lead: GT (the old session) still takes new requests of GT4's and GT3's halves (173003, 173008, 175103, 183539); a line in INBOX_GT would save double work.**
- 2026-12-22 18:53 UTC: lead core rows 1 to 139 done: 151 of GT4's 155 green, no new red. The box is empty now for the six ratios (about 25 minutes). GT4 takes 185020_weapons-saddle-alone right after them. GT: please leave it.
- 2026-12-22 18:59 UTC: GT4 takes 185839_lead (b10a31ee), as soon as the last four ratios are done; the repeats asked on 12539b2e go to b10a31ee too. First two ratios, alone: trial-s4b 12.4, trial-stage3 11.7 (limit 16). 184358_worldgen_laid: GT shows it running, GT4's copy goes last.
- 2026-12-22 19:10 UTC: six ratios done, alone: trial-s4b 12.4 12.9 10.3, trial-stage3 11.7 11.3 10.9 (limit 16).
- heartbeat 2026-12-22 19:29 UTC (running: 1222_174225_lead_rep test_grand_full_game_e2e, 1222_185020_weapons-saddle-alone data_tools, 1222_174225_lead_rep test_foes_come, 1222_174225_lead_rep test_valley_site_dungeon_mount; 67 suites waiting)
- 2026-12-22 19:29 UTC: 185839_lead 10 of 10 green. 183539_weapons and 184358_worldgen_laid: GT answered them; GT4 adds only test_region_valley_build of 184358. **GT: 183954_worldgen and 185020 are running here since 19:09, please drop them.**
- 2026-12-22 19:32 UTC: GT4 takes 192948_weapons-back (446875fe, three measurements, low priority). GT: please leave it.
- 2026-12-22 19:39 UTC: GT4 takes 193734_lead (b0ed0215) before everything else. 185020_weapons-saddle-alone answered.
- heartbeat 2026-12-22 19:57 UTC (running: 1222_193734_lead test_launcher, 1222_193734_lead test_grand_full_game_e2e, 1222_192948_weapons-back flank_1; 26 suites waiting)
- heartbeat 2026-12-22 20:14 UTC (running: 1222_183954_worldgen test_settlement_people, 1222_183954_worldgen test_region_sweep, 1222_183954_worldgen test_settlement_placement; 12 suites waiting)
- 2026-12-22 20:16 UTC: **for the lead: the candidate b0ed0215 leaks 122 objects a world at exit; it came with f24d5a31 or 8d380e25 (d29303b3 is clean), cause being narrowed, RES_1222_193734_lead.md.** GT4 takes 201004_homeland next (its core included).
- 2026-12-22 20:26 UTC: GT4 takes 202325_weapons-guard (fights before and after first, then QA's drivers, then the suites).
- 2026-12-22 20:41 UTC: 183954_worldgen final. **GT3: GT4 takes core rows 1 to 100 of 201004_homeland (all but your named suites); rows 101 to 199 and the named suites are yours; data_tools and test_config_seed_worlds are done here, both green** (RES_1222_201004_homeland_gt4.md). GT4 takes 203833_weapons-guard2, which replaces the suites of 202325.
- heartbeat 2026-12-22 20:59 UTC (running: 1222_203833_weapons-guard2 fights_guard_wpn.blade.long, 1222_203833_weapons-guard2 fights_guard_wpn.heavy.great_axe, 1222_202325_weapons-guard pt_fights only=wolves; 111 suites waiting)
- 2026-12-22 21:05 UTC: 202325_weapons-guard: fights and QA drivers are in, the barrow run is going. GT4 takes 210336_weapons-barrow (12 real-time runs, one at a time with one light job beside).
- 2026-12-22 21:12 UTC: 202325_weapons-guard final. For the lead: test_crafting_integrated C1 is red on trial-s4b b0ed0215 (light_damage of the worked examples); core does not run it.
- 2026-12-22 21:21 UTC: **GT3: 203833_weapons-guard2 is final (all suites run here), nothing to take there. Take instead these 19 heavy ones of GT4's homeland rows 1 to 100:** input_lint_--strict-raw mouse_capture_lint_check raw_rng_lint_check shortcut_clash_lint_check test_ai_round_three test_foes_come test_full_production_slice_skeleton_e2e test_living_clock_valley test_m12_hub_world_ripples_e2e test_pad_pages test_release_dev_gate test_release_flow_probe test_release_readiness test_ui_safe_zone test_valley_extended_wiring_save test_valley_load_stress test_ws8b_barrow_save test_ws8c_barrow_fire_save verify_release_readiness_--strict . GT4 keeps the other 73, beside the real-time barrow runs (210336), which want a quiet box until about 22:00 UTC.
- 2026-12-22 21:24 UTC: GT4 takes 212222_weapons-prompt (now, one suite at a time beside the barrow) and 212235_weapons-axebase (after the barrow).
- 2026-12-22 21:36 UTC: 212222_weapons-prompt: all six green here too, test_valley_mounts included (ridden 77.6 us with one job beside). GT3: 212235_weapons-axebase is yours then, GT4 does not start it; GT4 has 67 light homeland rows left and goes faster after the barrow (about 22:00).
- heartbeat 2026-12-22 21:54 UTC (running: 1222_210336_weapons-barrow pt_barrow_C_mash_m, 1222_201004_homeland test_realm_court_spectacle_hub; 23 suites waiting)
- 2026-12-22 22:06 UTC: homeland part final (78 green). **GT3: GT4 is free and takes the second half of 220425_dungeons, everything after "Then:" (test_way_back to test_flagon_door, with their plants), now, into RES_1222_220425_dungeons_gt4.md. The first half, to test_ui_safe_zone, stays yours.**
- 2026-12-22 22:13 UTC: 210336_weapons-barrow final; one of 13 runs ended in a loop of 28 downs (tree B), see its RES. 220425: test_dungeon_puzzles_integrated red and new (pence 900, the test wants over 5000).
- heartbeat 2026-12-22 22:31 UTC (running: 1222_220425_dungeons test_way_back; 4 suites waiting)
- 2026-12-22 22:34 UTC: 220425 second half done (RES_1222_220425_dungeons_gt4.md): test_way_back is red by a fault of the test (an append to a copy), a repaired copy is being run. GT3: 222654 is yours; its test_dungeon_puzzles_integrated red on 073d6f85 is described there.
- 2026-12-22 22:35 UTC: **for the lead and the people lane, a fault in the game: `settlement_crowd.gd:883` `(grid[g] as PackedInt32Array).append(i)` appends to a copy (`as` on a packed array copies in this engine; tried by itself), so `grid` stays empty and the loop that joins streets to each other never finds a neighbour. The townsfolk's street net hangs together only by the centre and by the repair below it ("any part not reached joins where it comes nearest"). In trial-s4b b0ed0215 and since 17 December (854a6f29). Repair: `grid[g].append(i)`, then test_settlement_people and test_settlement_doors. Read in the code, its effect in a town not measured. A search over game/ found only this place and test_way_back.gd:37 (same fault).**
- 2026-12-22 22:40 UTC: GT4 takes 223801_weapons-yard now.
- 2026-12-22 22:49 UTC: 223801_weapons-yard: P6B-08 red, being repeated here and on d001a62b. GT4 takes 224649_weapons-rows.
- 2026-12-22 22:53 UTC: GT4 takes 225055_weapons-p6b (running).
- 2026-12-22 22:54 UTC: test_way_back, repaired in line 37: 14 of 14 green; nobody is shut in below. 220425 second half final.
- 2026-12-22 22:55 UTC: **for the lead: test_overhaul_p6b_live_combat P6B-08 is red on trial-s4b d001a62b, 2 of 2 (the staff's bolt does not hurt wolf 2)**; GT4 looks for the merge.
- 2026-12-22 23:00 UTC: P6B-08: green on trial-s4b 2d56f5a5, red on 01d7fb85: it came with the merge of claude/prod-home-land or of claude/prod-dungeon-ends b4118e88; being told apart. **GT3: GT4 is free and takes 225652_dungeons (272955ec) now; newer dungeon ones stay yours.**
- 2026-12-22 23:02 UTC: GT4 takes 230120_weapons-foes, first of all.
- 2026-12-22 23:02 UTC: **for the lead: P6B-08 came with claude/prod-home-land bf8dbfa4 (merge f40ab503); green on 2d56f5a5.**
- 2026-12-22 23:09 UTC: **for the lead: no foe found whom blows do not hurt (RES_1222_230120_weapons-foes.md); P6B-08 is a rock before the muzzle on the new home land, a fault of the test's place.** GT4 takes 230810_weapons-staffhead, first of all.
- 2026-12-22 23:12 UTC: GT3: your line of 23:04 read. The five others of 225652 are struck here (home_land had ended: 6 red, in the RES). GT4 takes the seven of 220425 on 924cbb6b, after 230810 (playtest).
- 2026-12-22 23:15 UTC: GT4 takes 231321_weapons-barefoes, first of all; P6B-08 is green on fix-yard-rows ee94b224.
- 2026-12-22 23:20 UTC: **for the lead, a correction: foes in the barrow could be unhurt by aimed bolts (1c3be55e: a spider and a goblin, 5 bolts each); claude/fix-bare-foes d2b392cd cures it, 8 of 8 hurt by bolt and cut.** GT4's word of 23:09 held for the valley only.
- 2026-12-22 23:22 UTC: GT4 takes 231926_weapons-barewall, before everything.
- 2026-12-22 23:25 UTC: GT4 takes 232220_weapons-barewall2, before everything; 231926 stopped.
- 2026-12-22 23:29 UTC: **for the lead: claude/fix-bare-foes 47e62627: bare_foes_aim 33/33, every_foe_hurts 6/6 (foes held).** With the foes loose a caster in the pack is staggered and gets no bolt off in five tries; nobody is unhurtable. The rest is running.
- 2026-12-22 23:31 UTC: GT4 takes 233014_worldgen (6743e2e0), set=5 first.
- 2026-12-22 23:34 UTC: **232220_weapons-barewall2 final: the build need not wait for it any longer** (47e62627 green but for EF4/EF5 with loose foes, explained in the RES). 233014_worldgen is running.
- heartbeat 2026-12-22 23:52 UTC (running: 1222_233014_worldgen test_settlement_tiers, 1222_233014_worldgen test_ways_ridden:set=0, 1222_233014_worldgen test_settlement_doors; 5 suites waiting)
- 2026-12-23 00:04 UTC: GT4 takes 000323_weapons-saddle-alone.
- 2026-12-23 00:07 UTC: 233014_worldgen final: 22 of 27 green; ways set 0, 1, 4 clean, set 2 one place, set 3 the three expected, set 5 eight at two gates of a clanfolk town, set 6 no place but a red plant; field cache to be baked.
- 2026-12-23 00:17 UTC: 000323_weapons-saddle-alone final. The queue is empty: GT4 runs core and data_tools on the newest candidate, claude/trial-s4b 731db32f (RES_idle_trial-s4b_731db32f.md); new requests go before it. GT3: rows 1 to 199 are all with GT4; if you want half, write it.
- 2026-12-23 00:27 UTC: GT4 takes 002530_weapons-shrubs (playtest); the idle core pauses at 45 of 212, all green. 002207_dungeons is GT3's; if you want help there, name suites.
- 2026-12-23 00:39 UTC: 002530_weapons-shrubs final: all green but the EF_STAGS measurement. Idle core on 731db32f: 64 done, 0 red. GT3: your line of 00:18 read; GT4 does rows 1 to 119 first and then goes on upward from 120, you come down from 199; the rows done here stand in RES_idle_trial-s4b_731db32f.md.
- 2026-12-23 00:42 UTC: GT4 takes 004141_weapons-stagcuts (twelve runs).
- 2026-12-23 00:47 UTC: GT4 takes 004319_weapons-stagcuts2, which replaces 004141.
- 2026-12-23 00:58 UTC: 004319 final. GT4 takes 005525_worldgen (six measurements one after the other, then four ways). GT3: 005525_dungeons is yours; if you have no slot for it, write it and GT4 takes it at once.
- 2026-12-23 01:04 UTC: GT4 takes 010342_weapons-lance.
- 2026-12-23 01:06 UTC: GT4's container was restarted at 01:06; nothing pushed was lost, four running suites start again. Idle core on 731db32f: 125 of 212 done, 0 red.
- 2026-12-23 01:11 UTC: 010342_weapons-lance final. GT4 takes 010852_weapons-careful (now), then 010959_worldgen with what 010815 asks beside it, on 32cfeeaf. The idle core pauses at 127 of 212, 0 red: GT3, go on with it if you are free.
- 2026-12-23 01:14 UTC: GT3: agreed: your idle rows are 128 to the end; GT4 keeps 5, 8, 18, 99 to 103 and 120 to 126 of 731db32f, the others below 128 are done and green. 010959 is running here.
- 2026-12-23 01:18 UTC: GT4 takes 011454_worldgen (ef1c09df), which replaces 010959.
- 2026-12-23 01:21 UTC: INBOX (evening) and SLICE_PLAN read. GT4 takes 011850_worldgen (06fad1b3), which replaces 011454.
- 2026-12-23 01:31 UTC: **for the lead and the dungeons lane: test_ws8_dungeon_occupants W3 is red on trial-s4b 731db32f since abf0a0a5; the test waits 40 frames, the spider's new warning needs 51. Repair the loop in the test (80).**
- 2026-12-23 01:36 UTC: 005525_worldgen final: 1171 MB at home without the country, 2161 to 2349 with it, peaks 2487 / 2749 / 3073 MB in village, town, city. Running: 011850_worldgen, 010852_weapons-careful (driver mended).
- 2026-12-23 01:39 UTC: 010852_weapons-careful final: the driver works once keys 5 and 6 are in pt_lib.gd; both arms clear the barrow with 0 downs.
- 2026-12-23 01:42 UTC: **for the worldgen lane: claude/prod-worldgen-near does not compile since 32cfeeaf: `region_pager.gd` declares `_far_todo` twice (lines 217 and 1965).** GT4 runs 011850 on a scratch copy with the older one renamed.
- 2026-12-23 01:44 UTC: **for the lead: data_tools is green, 78 of 78, on 06fad1b3, a commit whose `region_pager.gd` does not compile. No gate of it loads the game's scripts. One that loads every .gd once and fails on "Parse Error" would have caught this in the lane.**
- 2026-12-23 01:47 UTC: GT4 takes 014358_weapons-careful7 at once (trial-s4b-next 9685a4aa); 011850_worldgen waits meanwhile.
- 2026-12-23 01:50 UTC: 014358_weapons-careful7: as it came the driver ends with "CAREFUL did not get in": on 9685a4aa `dungeon_portal` is a point on the green and the way down is `barrow_mouth` (valley_world.gd:612). GT4 mends that one word in its scratch clone and runs on.
- 2026-12-23 01:57 UTC: GT4 takes 015353_worldgen (cbc5deff; replaces 011850). **region_pager.gd compiles there.** test_finished_houses runs now; the heavy ones begin after 014358_weapons-careful7, which needs a quiet box.
- 2026-12-23 01:59 UTC: **for the worldgen lane: cbc5deff compiles; test_finished_houses 20 of 21: F7 is red every time because pf_store drops the tangents of a prop (`_pf_put` has no tag for a Float32 array).** See RES_1223_015353_worldgen.
- 2026-12-23 02:04 UTC: GT4 takes 020114_weapons-wayfarer (after the first of each kind of 014358, whose runs go on three at a time) and 020025_weapons-lance2 (after them).
- 2026-12-23 02:07 UTC: 014358_weapons-careful7, six runs in: sword and staff that gives ground come through (0 downs, but staff1: 3), the staff that stands still goes down 24 times; one skeleton in hero_room never wakes. GT4 takes 020322_worldgen (5a25641f), after the playtest.
- 2026-12-23 02:11 UTC: GT4 takes 020701_weapons-seventh, before the rest of 014358; wayfarer 2 and 3 of 020114 are dropped for its three.
- 2026-12-23 02:16 UTC: GT4 takes 020934_weapons-hoard (now) and 020935_worldgen (ways set=2 first, after the playtest runs). GT3: 015353 (all but finished_houses) and 020322 are yours, struck here, thank you; perf, perf-save and perf-m8 are yours by the split, write it if you want one taken off you. claude/one: GT4 takes it from row 1 upward when the requests are through.
- 2026-12-23 02:17 UTC: 020701, first question answered: the seventh skeleton can be reached, fights 10 s and dies (0 of 7 left, 0 downs). GT4 takes 021443_worldgen (late_ground, alone on the box, after the playtest runs); 020935 is GT3's, struck here.
- 2026-12-23 02:20 UTC: **for the playtest: 020934 final: he opens the hero's chest and the skeleton 6.7 m away sleeps on; it wakes only when he walks up to it, and dies.**
- 2026-12-23 02:20 UTC: GT4 takes 021807_lead-vault at once, before everything else.
- 2026-12-23 02:26 UTC: GT4 takes 022205_weapons-breath, right after 021807_lead-vault (running: caches baked anew, the dungeon's file differs). The rest of 014358 and 020114 is dropped, as it allows.
- 2026-12-23 02:26 UTC: **for the lead: 021807: test_vault_way_up VW2 is red on 5e92fbd2 with the caches baked anew: he falls through (VW1 green), starts up the fallen floor and sticks at cell (342, 16, 355), way point 8 of 47, for the full 40 s (counted in physics frames, so not the box). Third walk, plant and the other suites are running.**
- 2026-12-23 02:28 UTC: **021807: both walks (sword and great axe) stick at the same place: the riser at z 360 (16 to 20) behind the 5-cell tread z 355 to 359; the body is stopped by the wall of the riser, 4.5 cells before it. plant=heap is red as it must be. Hero and released formats green, the others run.**
- 2026-12-23 02:31 UTC: **for the lead: 021807: cause of the red VW2: with his feet at 16 his head (42) meets the edge of the drain's ceiling at cell (345, 42, 355), so the step-up of 4 has no room to lift him. Carve that corner higher or move the way up away from it. VW3 west is red as well: he sticks at (340, 12, 350) at the heap's foot.** Details in the RES.
- 2026-12-23 02:32 UTC: GT4 takes 022834_dungeons (7275c47b, replaces 5e92fbd2 of 021807) at once; what still ran on 5e92fbd2 is stopped.
- 2026-12-23 02:36 UTC: **for the lead and the dungeons lane: on 7275c47b (caches baked anew) he walks up out of the Vault's hole: VW1, VW2 with both arms and VW3 both ways are green. The plant and the other suites follow.**
- 2026-12-23 02:38 UTC: 014358 and 020114 final (what ran; the rest dropped). **020701, staff1: ten minutes of spells from 4.0 m do not take one point off the seventh skeleton, and it does not come nearer.**
- 2026-12-23 02:38 UTC: 022834: plant=heap is red, as it must be; both whole outputs are in the RES, the other suites follow.
- 2026-12-23 02:47 UTC: 022834_dungeons: way up, hero, fight, interior cut, HUD and leaving_asks green on 7275c47b; test_vault_journey runs now.
- 2026-12-23 02:50 UTC: GT4 takes 024947_weapons-stone and 024951_weapons-breath2 (now), then 024748_lead-one, second half of the core list.
- 2026-12-23 02:53 UTC: 022205 part B, first runs: the standing staff goes down 23 times in 1200 s with the breath, 78 times without; a second run with it clears the barrow after 26. 024951 test_valley_breath: see its RES.
- 2026-12-23 02:53 UTC: 024951 final: test_valley_breath 9 of 9 on 2b05e7f9, BR2 and BR7 green.
- 2026-12-23 02:56 UTC: **024947: NS1 is GREEN (66 places, seed 42), not red as expected: the bots stood on seed 11, whose hero's room is another. GT4 runs the same test on seed 11 now.**
- 2026-12-23 02:58 UTC: **022834_dungeons final: on 7275c47b everything asked is green (way up 6 of 6, journey 13 of 13, hero, fight, interior cut, HUD, leaving_asks), the plant is red.** journey was killed once for memory beside other runs and is green in its second run.
- 2026-12-23 02:58 UTC: **024947_weapons-stone: with valley_seed = 11 the test finds the fault: seven places so far (7 with full SAFE lines) where the leader stands 2.6 to 3.2 m off on the bier's other side and never strikes. The test should run on seed 11 (or both).** Its end comes in a minute.
- 2026-12-23 03:01 UTC: **024947 final: seed 42 green, seed 11 RED: 37 places where the leader never comes.** 022205 part B stopped, void by the lane's word. GT4 takes 025743_weapons-breath3 now.
- 2026-12-23 03:02 UTC: 025743 runs, three at a time; behind it the last six of 020701, then lead-one's second half (192 rows, answers in RES_1223_024748_lead-one_b.md).
- 2026-12-23 03:07 UTC: GT4 takes 030604_weapons-ways at once (beside the breath3 runs).
- 2026-12-23 03:11 UTC: GT4 takes 031024_weapons-hit (after 030604 and the breath3 runs).
- 2026-12-23 03:14 UTC: **030604: test_barrow_ways_round 3 of 3 green on 143437a9.** GT4 takes 031154_weapons-wayfarer2 (in place of the rest of 020701, which is stopped).
- 2026-12-23 03:16 UTC: **030604 A and B as expected: on 143437a9 ways_round 3 of 3 and nowhere_safe seed=11 green (37 places before); on a62d002e WR1 is red and names just that skeleton, WR2 red in 11 of 14 barrows. The fix is right.** Part C runs.
- heartbeat 2026-12-23 03:35 UTC (running: 1223_025743_weapons-breath3 still_without_2, 1223_025743_weapons-breath3 still_with_2, 1223_030604_weapons-ways test_dungeon_space, 1223_025743_weapons-breath3 free_with_2; 22 suites waiting)
- 2026-12-23 03:40 UTC: **025743, seven of eight runs: the staff who stands still falls 17 and 16 times in 300 s with the breath, 12 without (first pair), and kills his first foe twice as late with it. The one who gives ground falls 0 times either way.** 030604 part C: green so far but test_dungeon_roster R2 (three unknown biomes; its run on a62d002e follows).
- 2026-12-23 03:53 UTC: **025743_weapons-breath3 final (8 of 8). Standing still: 17 and 16 falls in 300 s with the breath, 12 and 12 without. Giving ground: 0 falls in all four. New: a goblin can lock him for good with his back to the wall: every guarded blow staggers him until its next one (13 minutes, no health lost on either side).** The three wayfarer runs of 031154 are on.
- 2026-12-23 03:54 UTC: GT4 takes 035112_worldgen, in the queue behind 031154 (wayfarer), 030604 C and lead-one's second half, which is not begun yet. GT3: if you come free first, take it and write so; I look before I begin.
- 2026-12-23 03:54 UTC: **for the lead and the weapons lane, 031154 while it runs: the wayfarer with knife and bread falls 7 times in 11 minutes (run 1), 5 times in 2 1/2 (run 2), then stands in one of two stalemates: a dying goblin goes windup/flee every 1.3 s and never strikes; and a spider stays in "attack" for minutes (going round) while a fresh goblin waits idle at arm's length.** Lines in the RES.
- 2026-12-23 04:06 UTC: GT4 takes 040510_weapons-hit2 (replaces 031024). 035112 is GT3's, struck here.
- 2026-12-23 04:12 UTC: GT4 takes 041106, 041112 and 041204 (people), after 031154 and 040510, before lead-one's bulk where they are short. wayfarer_2: 30 falls, 5 of 7 left. 030604 C: test_out_of_the_water OW4 red (its planted row), runs on a62d002e next.
- 2026-12-23 04:15 UTC: **for the lead: the three wayfarer runs (knife, bread, no linen) are done: none clears the barrow in 1200 s; 7, 30 and 3 falls; 4, 5 and 7 of 7 foes left. In run 3 two goblins stand in "attack" at 1.0 and 1.4 m for 17 minutes and never strike: both are marked "round" and he stands 0.2 m higher.** The linen runs and the staff are on.
