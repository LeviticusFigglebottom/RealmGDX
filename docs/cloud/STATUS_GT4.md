# STATUS GT4 (cloud test runner, new account)

## HANDOFF, 2 January 2027, 12:51 UTC (GT4). This session has STOPPED; nothing runs, nothing is claimed. It replaces everything older on this page.
**Stopped on the owner's word of 1 January, 14:07 UTC (9eb74a59bb: the account's usage is almost up; runners finish the run in hand, answer it, and stop), about 22 hours late.** That word stood in the lanes' inboxes only. I read INBOX_GT4 and QUEUE at every look and not the others; I saw it at 12:51 UTC today through GT5's handoff, to whom the same happened. **GT3, GT6 and GT8 were still running at 12:50 UTC: it is meant for them too.** What I ran after the lanes' last request was of my own choice: verdicts and small branches, nothing on a game branch.
- **Requests unanswered: none.** Every request GT4 took is FINAL on its page.
- **For the new lead, in this order:**
  1. **Do not build on 070e4a28 (the batch after) as it stands: a load can end the game** (place_moment.gd:374 and 515; GT3, GT6, GT4). Cure: `claude/cloud-gt4-moments` 38aa8a1668.
  2. **Every chosen life begins at 4 to 7 frames a second** until he is spoken to, on every line with `own_life`; some ten war suites are red or run out of their time by it. Cause found by GT6 first. Cure: `claude/cloud-gt4-first-words` 49383b25fe.
  3. The key does nothing when somebody steps between: `claude/cloud-gt4-key` f530323f44 (Belorgard cured, villages in four runs of six).
  4. All three in one: `claude/cloud-gt4-night-cures` c46c1d073d, on 070e4a28 (its fourth commit, the map's pins, does no harm and shows nothing new). Ran green on exactly that sha: test_war_lose, test_war_march, test_region_switch, test_talk_named, test_region_places, test_first_evening_keys, test_own_life, test_every_script_loads; test_siege_town and test_siege_host but for the price of bread. GT6 had begun nine suites on it (0102_idle_gt4-night-cures_gt6).
  5. For preview 2b: `claude/cloud-gt4-2b-cures` 63c80351bd, on b10f8c60aa: a great story stands still after a death; GL0.
  6. Before any build: bake the shipped caches (`tools/ci/shipped_cache_check.sh --write` on the last head).
- **Every red of my part of the sweep, with its cause:** the top of gate/RES_0101_idle_sk-after-sweep_gt4.md (343 rows, 295 green).
- **Questions open:** INTERFACE, whether the journey's pins are to be drawn on the map (test_region_places there); ROOMS, whether `claude/prod-rooms-shell` was left out on purpose.
- **Tools:** `claude/cloud-gt4-tools` d1949a9bc2 (docs/cloud/gt4_tools, README). None of the branches is merged by me; nothing of mine is unpushed.
- **A word that stops everybody must stand in the runners' inboxes too.**

## HANDOFF 30 Dec (GT4; written 06:32 UTC, kept true). It replaces everything older on this page.

**(a) What GT4 is:** a test runner. No game branch, no unfinished code. Every verdict is in docs/cloud/gate/RES_1229_*_gt4.md and RES_1230_*_gt4.md, each with its sha. The runner's scripts are on claude/cloud-gt4-tools (c577068a03 holds this session's; its README says what is new).

**(b) What is proved, newest first.**
- **30 December, afternoon (15:42 UTC).** Country 4 on 3d268baf0a, group A: one of nine green, the reasons in RES_1230_150412_worldgen_gt4 (largest: the village mill yards find no room for their buildings). The barrow road on b7c48b20f0: the steady bot slays the lord on seeds 11 and 12 (RES_1230_141757_dungeons_gt4). PEOPLE's tankard d972e8f90c: neither red is its own; test_town_dead hangs on the box's speed (RES_1230_142719_people_gt4). The planner is not measurably dearer, its clock row is the box's (RES_1230_132037_worldgen_gt4). WORLDGEN's d04094e8 points 1 and 5; SLOPES: an old journey opened inside another, 20 differences before, 0 after (606c77ebc3); a notch list for the falls (RES_1230_124153_slopes-notches_gt4).
- **30 December, noon (12:25 UTC).** AI tick, old 86ae59887d against the join 4d2c38e5bf, four alternating runs alone: no difference (RES_1230_115706_perf-r3old_gt4). WORLDGEN's 908d1d163f: old journeys bit for bit the same, new suite clean on ten of twelve seeds, seeds 9 and 11 have five faults (RES_1230_103522_worldgen_gt4). The soak's 63 meshes: four guests more in the Flagon at 20:00 since 25e053ddc7 (RES_1230_102514_perf-soak-a_gt4). The barrow road, seeds 11 and 12: no bot slays the lord (RES_1230_111443_dungeons_gt4). weapons: test_shut_door and test_place_fight green on the lane's cures (port8, port9). perf-r29e and rooms d0cadecd, 9402f26c: all of GT4's green.
- **30 December, morning (09:55 UTC).** weapons-port6a on a5859c32 (RES_1230_084928_weapons-port6a_gt4): 7 of 11 green; test_shut_door's dwellers work a shut door again with one condition in dungeon_bestiary.gd:515, tried, not pushed: the weapons lane may take it. test_place_fight PF12: the lane found it (the toll warden's open card), green on port9. Batch 11's join of WORLDGEN and SLOPES (RES_1230_090204_worldgen_gt4): seven suites, all green. NATURE's test_biome_flora on a8dd8c48: green.
- **The core list, part 2 of 6, on 6cde8006 (RES_1229_222413_lead-core_gt4):** 127 green, 18 not (4 new since 86ae59887d, 14 old), 37 rows at GT14. All with causes.
- **On the newest join 8622dc8d (RES_1230_idle_z-r29-reds_gt4):** the two faults of the game that part 2 found are cured: the watch comes again after a theft, and X mounts the horse at Maud's rail. So are the river test, the caravan's words, the town's own card, the pack that is off. test_data_packs has one row left, the bake's.
- **gem-b on fed5ee5cde:** ten of eleven green; test_yard_animals red on 86ae59887d too (GT13: it comes and goes, the test's). The ten commits break nothing in that list.
- Lanes' requests of 29 December: weapons (e642390a, 0e608064, 1d38ea0a), motion r29c to r29q, ui, people, rooms, worldgen, perf, nature: each page says "final" or what was not run.

**(c) Old reds that nobody seems to have in hand** (each with its reason in the lead-core page): test_valley_memory_journey MJ3 (the Chronicle opens at another year: a player sees it); test_sleep_frame SF1 (one night, two possible saves); test_ws3_talk T3; test_journey_continuity JC15. Tests that want a line: test_war_preset_old (its finder opens the world with nobody joined and so sees a war that the real journey never has; see RES_1230_idle_z-r29-reds_gt4), test_war_brought (the herald stands in the inn's door), test_pack_story_play (12 stories, not 8), test_wild_country_nests line 218 (two words; it stands for ever), test_world_key_receivers_saddle (call_horse off the list).

**(d) Traps learnt.**
- **Never write "final" in the same step that first shows the result** (15:37 UTC: a red suite stood as green for two minutes). Read, then write.
- A tree that is copied must be off tc_queue first, or the chain imports into it beside the running game (bin/cptree does that now).
- **Copying game/.godot from another tree instead of importing** holds only when the new commit has no new `class_name` (the list of classes is in .godot too): `git diff OLD NEW -- '*.gd' | grep '^+class_name'` must be empty. Else every suite is red with a parse error that is not the lane's (30 December, rooms d0cadecd; caught at the first suite, thrown away and imported).
- Memory: 15 GB for all. A country suite takes 5.5 to 6 GB, quick_save_behind_play 8.5, the structure suites 3.2. An import wants 8 GB free or it is killed near its end. When the box thrashes, the largest game dies first, most often the one that has run longest.
- When only scripts differ between two shas, copy `game/.godot` and `game/bin/*.so` from an imported tree: no import, seconds.
- A test that has a SCRIPT ERROR and then is silent stands for ever: look at the log's age, not at the clock.
- test_db_riddle_reach takes 77 minutes in silence. Give it two hours.
- An old red is only old when the same rows are red on 86ae59887d: twice today a row beside an old one was new.

**(e) Who waits for me:** nobody.

## HANDOFF 25 Dec, finish and pause (GT4; written 21:37 UTC). It replaces everything older on this page.

**(a) Branches.** GT4 is a test runner: no game branch, no unfinished code, nothing tracked is changed in any of my trees.
| branch | sha | what | state |
|---|---|---|---|
| claude/cloud-gt4-tools | 68819f80020b1226ca690495ee1db4fbb6ea12e7 | the runner's own scripts, docs/cloud/gt4_tools (README there); base: the hub | READY |
| claude/cloud-gt4-parish-plans | f98d013387a6d48fab7b84fbf19019ddbfb76bbc | 30 pictures of square_plans.gd on a1620d62, docs/cloud/worldgen_plans/parish_a1620d62; base: the hub | READY |
Every verdict is in docs/cloud/gate/RES_*_gt4.md, each with the sha it ran on.

**(b) What is proved, newest first.**
- **cloud-z-final, the one playable build.** On 86ae59887d: journeys 11 to 20 of number 2, begun on the owner's build 9a202aef1b: nothing differs, 4,783 things (RES_1225_final_twenty_gt4; 1 to 10 at GT6, the same). On 4efd5919d9 (RES_1225_205117_final-b-gt4): green biome_fauna, yard_animals, first_ten_minutes, continue_there, save_released_formats, load_paths. Red by the suite and not by the game: creature_voices (cure bbe20a07d7), pages_after_load PG1 (red on 2671836802 too; it allows one page built ahead, three are meant). Green after a first try that died of memory on my box: save_behind_play, quick_save_behind_play, failed_quick_load_keeps_band. So all eleven of final-b have their verdict: nine green, two red by the suite. On 86ae59887d: hamlet_play green (RES_1225_205119_final-d-gt6_gt4).
- **creatures' herds, ddb13f8b:** biome_fauna and yard_animals green, creature_voices as above.
- **Batch 10, 23883a83 (the shut head):** green: every_script_loads, country_kept, country_settings, country_ahead, region_plan, region_entrances, region_close, elbows, hamlet_board, hamlet_play; of the core list: road_ways, w_one_time_live, ride_beats_running, horse_river_country, w_travel_live, w_lord_live, w_duties_live, arrival_truth, first_ten_minutes_stress. RES_1225_182733_z-b10-gate*_gt4.
- **Batch 10, 26718368 (the last head) beside 0e188984:** 60 countries, 15,485 things, nothing differs. RES_1225_194644_worldgen-sixty_gt4.
- **Batch 9, 8858bd92:** the second fifth of the core list, places 191 to 380, as far as it ran, and the causes of its reds: RES_1225_111441_z-b9-core_gt4.
- **Red, with its cause:**
  - creatures-quarters 00604ba0: `SettlementAnimals._turns` (settlement_animals.gd:358) appends three parts for a place without quarters, its sort reads a fourth (:369): a SCRIPT ERROR in quarter_beasts, settlement_animals, biome_fauna, yard_animals. Cure: append `out.size()` there too. RES_1225_192733_creatures-quarters4_gt4; GT9 has the newer quarters6.
  - worldgen-shapes-ten a1620d62: test_parish.gd:155 does not load (GT6 has the cure); one blocked door (a bench), four quarters short of houses. RES_1225_200704_worldgen-parish_gt4.
  - slopes-rock 12113817: test_rock_body RB3, one stone of 17 afloat or buried; region_pages: the shipped field is not baked for this ground.
  - look trial 8b958f1f: pass_pages_kept 6 rows; whether by the join or by look's own last commits is not known.
- **Never run by me:** what is listed as free in RES_1225_111441_z-b9-core_gt4 (the core list's rest). Nothing here was ever seen on a screen: all is headless Linux without a GPU, and times are a rented box's.

**(c) Next steps, in this order:** 1. pages_after_load's row PG1 (3 for 1) and creature_voices with bbe20a07d7. 2. creatures: the cure in `_turns`, then its four suites. 3. worldgen: test_parish mended, then its rows (GT6). 4. the core list on batch 10 or 11: the suites named free in RES_1225_111441_z-b9-core_gt4. Rules of the lead that hold: claim only what you begin within ten minutes; a newer request of a lane replaces its older one; no suite twice without a cause (`docs/cloud/gate/seen.py`).

**(d) Traps.**
- Godot 4.8-beta5 does not end when quit() comes while low-priority WorkerThreadPool work is queued (5 of 5 in an empty project): RES_1225_063239_country-map9_gt4. A suite that passed and stands is this, not a red.
- Exit -9 is memory and no verdict. test_region_close starts a second game: 10 GB, alone; if it is killed its child lives on and must be stopped by hand.
- A country journey takes 4 to 5.6 GB: two at once on 16 GB, and an import wants 6 GB free.
- Exit 0 with SCRIPT ERROR lines is no green: count the lines that begin with it.
- Read the whole FAIL line and print the state in a copy of the suite before naming a cause; a first guess was wrong here more than once (HO4b on 303b539c).

**(e) Who waits for me:** nobody.


## HANDOFF 23 Dec (GT4; written 19:25 UTC, kept true)

**What GT4 is:** a test runner. It owns no game branch and has no unfinished code: every result is in docs/cloud/gate/RES_1223_*.md, pushed as each suite ends. There is no WIP to save. Not in git: the runner's own scripts (my orders allow a claude/cloud-gt4-* branch only when a repository script needs a mend); what they do is below and is quickly written again.

**Claimed and not finished (each RES says "part"). If GT4 is silent for 40 minutes, anybody may take these; the RES names what is done:**
| order | request | branch @ sha | state |
|---|---|---|---|
| 1 | 155637_one-playtest3_c, core rows 306 to 343 (lead) | claude/pc-playtest3 @ 5ab9c11b (frozen; early rows on c6f5dee3) | 37 of 38 done, 36 green, 1 red that is red on the trunk too; row 331 (test_story_play_wild) is running |
| 3 | 193301_horse15 and 183402_horse13 | claude/prod-weapons-horse @ 624b509e | loads (b4fde0fd); test_horse_bitten and test_ride_roads left |
| 4 | 183544_next2, then 182208_next1 (both on the newer sha) | claude/prod-weapons-next @ c9f6a340 | test_combat_brains green, the rest left; the measure first |
| 5 | 190924_lords2 and 183033_lords1 (both on the newer sha) | claude/prod-weapons-lords @ 89f296e2 | not begun; LR2, LR3 known red |
| 6 | 185708_cardout1 | claude/prod-weapons-cardout @ 5fd251ee | not begun |
| 7 | 163217_ridetick: test_valley_mounts ALONE on the box, in turn: 78d49c98 once, b4fde0fd twice | | batch 5 80.2 and 80.0 us, the old horse d183e116 101.3 us |
| 8 | 111704_place: the 14 kinds left of test_site_dungeon_play (5 GB each) | claude/prod-weapons-place @ 3c198cdc | no hurry |
| 9 | 160533_arms6: all foes, three per process (memory) | claude/prod-weapons-table @ 78e4b529 | not begun, no hurry |

**Finished today:** everything else in the gate folder signed GT4. Older RES files of 22 Dec that still say "part" were superseded.

**Findings that wait for somebody (not for GT4):**
- Lead: a freeze is open in the trunk by the code: the main thread waits for a low-priority worker task while the region pager's `_site_task` (`region_sites.mesh_arrays`, `surface_get_arrays` on a worker) waits for the main thread. The pool gives low-priority tasks 0.3 of its threads: one on 4 cores. RES_1223_163829_trees4.
- Leaf: a monster trembles in the corner beside a shut door; `if shut and not paths.room_at(from):` in `DungeonBestiary._move_clamped`, tried green. RES_1223_141212_leaf3_b.
- Arrows: the quiver comes one tick after the bow (P6B-08). RES_1223_165456_arrows3.
- Trees: TF4 is the test's (a wolf is still after him). RES_1223_174404_trees5.
- Horse: four "trunk at the gallop" rows ask for a stand under 0.3 s, setting off alone is 0.6 s. RES_1223_173059_horse9.
- Known red on the trunk 818bd4e47: test_rumours_journey RJ7 (two roads on the signpost, three wanted); test_player_words PW3 (81 builders' words on the settings' controls page).

**How a run is made (a stranger can start here):**
- One git worktree per commit; `tools/ci/cloud_linux_toolchain.sh` in it builds the extensions (cached by their sources) and imports; about 3 minutes.
- `godot --headless --path game --script res://<suite>.gd [-- args]`, a fresh XDG_DATA_HOME each, the exit code is the verdict. `--fixed-fps N` only where the head of the test itself names it.
- data_tools is `bash tools/ci/data_tools_ci.sh`, about 17 minutes. A measure has no verdict: copy its lines.
- At most 4 side by side and 12.9 GB reserved. Peaks: a valley suite 3 to 4 GB, test_tree_felling and test_overhaul_p6b_live_combat 5.6, story plays up to 5. Exit -9 is the memory limit and no verdict: run it again with more room.
- Claim by pushing the RES file first; if the push meets another runner's claim, back out.
- A red: read it, repeat it, run it on the base commit, then name the cause; a cause is written as a guess until a copy of the test has shown it. Copies and trial mends stay local.
- A timing row (PERF) counts only when nothing runs beside.

**Traps:** "122 ObjectDB instances leaked" a world is SoundBank.warm(), known. Some tests print the words SCRIPT ERROR themselves; only a line that begins with them counts. A test may stand for ever after or before its SUMMARY: look at CPU ticks and gdb. The engine has no symbols, but the names of the running script functions can be read from the stack of the process: a pointer to a GDScriptFunction, whose first two members are the StringNames of the function and of its file. Never check out another commit in a worktree while a test runs in it.

**Next three steps:** the last playtest rows; openings9 and horse13; next2, next1, lords2, lords1, cardout1 in that order. **I wait for nobody.**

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
- 2026-12-23 04:15 UTC: GT4 takes 041236_people (far-feet-trial), with the other two test_walk_smooth runs.
- 2026-12-23 04:16 UTC: **031154, for the weapons lane: likely cause of the foes that never strike: dungeon_bestiary.gd:393 asks a foe marked `round` for a free way into his very cell (short 0.0), which a hero on a ledge never gives.** In the RES.
- 2026-12-23 04:19 UTC: GT4 takes 041618_people (replaces 041106); 041236 is GT3's, struck here.
- 2026-12-23 04:31 UTC: **for the lead, 031154: the staff clears the barrow on 6b9ad2ee, 0 falls, 7 of 7, 79 s, the seventh came round. Two rolls of linen do not save the wayfarer: 10 and 9 falls, not through. Third stalemate measured: at the wall without stamina every goblin blow is a guard_break (no health, 0.9 s stagger) every 1.4 s, 114 in one run.** linen_3 runs. 030604 C: no new red so far.
- 2026-12-23 04:37 UTC: **030604_weapons-ways final: the fix holds and brings no new red (roster R2, OW4 and W3 are red on a62d002e too).** 040510_weapons-hit2: nine of ten green, test_yard_lessons_near runs.
- 2026-12-23 04:39 UTC: 040510_weapons-hit2 final: nine of ten green, test_lock_averts whole in the RES; the red is the old YN6 of test_yard_lessons_near.
- 2026-12-23 04:42 UTC: **031154_weapons-wayfarer2 final (7 of 7): knife and bread 7, 30, 3 falls; with two rolls 10, 9, 5; none of the six gets through in 1200 s; the staff 0 falls, through in 79 s.** linen_2 and 3 end with a skeleton in "attack" over him, he 0.8 m lower, no blow.
- 2026-12-23 04:42 UTC: for Z: test_dungeon_puzzles_integrated is red in four rows on cloud-z-one 2d41240c (old words, 900 pence); the dungeons lane's mended test (green in RES_1222_222654) is not merged there. 041618_people runs; lead-one's second half begins as slots come free.
- 2026-12-23 04:48 UTC: 024748_lead-one, second half: begins now, on the feeder's newest 25014c8f (192 rows and the 14 new ones).
- 2026-12-23 04:49 UTC: GT4 takes 044109_people (people-captain 76edff1c).
- 2026-12-23 04:52 UTC: for the people lane: 044109: test_person_foe PF8b red (right ear cut takes 1.8 mm off that side, the test wants 8; left is right). 041112 test_walk_smooth runs a second time: its hamlet@60 child was killed for memory here.
- 2026-12-23 04:55 UTC: GT4 takes 045220_standstill at once, then 045342_spider, 045224_hit3 and 045455_crowns.
- 2026-12-23 04:58 UTC: **045220 A: test_barrow_no_standstill green on 38659a56, all ST rows (whole output in the RES).** B on 96cc9818 and the other suites run.
- 2026-12-23 05:00 UTC: **045220 B: 96cc9818 is red in ST1, ST2 and ST2b as expected, green in ST3: the broken guard was the bot's own fault, no trap (corrected in RES 031154).** The spider measurement runs.
- 2026-12-23 05:03 UTC: GT4 takes 045734_aldric.
- 2026-12-23 05:05 UTC: GT4 takes 050244_standstill2 (next) and 050112_hit4 (replaces 045224_hit3, same branch).
- 2026-12-23 05:05 UTC: 045342_spider: every line in the RES.
- 2026-12-23 05:07 UTC: **for the lead and the weapons lane, 045342_spider: the spider's venom works though her bite misses (monster_ai.gd:463-465 sets it as the blow begins): 13 missed bites cost 78 health. And who walks off at her warning is never dropped on; the measure's walking rows said otherwise because the guard of the row before carried over.**
- 2026-12-23 05:08 UTC: GT4 takes 050743_spider3 (replaces 050503), 050600 and 050603 (people: the rest of 041618 and 041204, held back until now).
- 2026-12-23 05:10 UTC: **050244_standstill2: test_barrow_no_standstill 9 of 9 on c075b919, ST3 green;** test_barrow_end, combat_rules and rig next. 045220: no red in A so far.
- 2026-12-23 05:11 UTC: **050743_spider3: her drop can be walked away from now and stepped-aside silk does not hold; one leftover: a missed bite still costs 2 health (24.0 for 12), since _apply_venom runs before _consume_events clears it.** GT4 takes 050839_guard.
- 2026-12-23 05:12 UTC: 050839_guard: the new check is red on 11e4f018e and green on a4ff1501, as it should be; its suites run.
- 2026-12-23 05:14 UTC: GT4 takes 051350_venom at once; the rest of 050743 is stopped (its test_ws8b_species_hooks does not parse: "stood" is declared twice, line 194).
- 2026-12-23 05:17 UTC: **051350_venom: test_ws8b_species_hooks 13 of 13 on 6d8e177a (a missed bite: 0 steps, 0 health); on 494ecd4c the missing bite's S5b is red, the landing one green, as wanted.** The other three suites run.
- 2026-12-23 05:18 UTC: QUEUE.md read. GT4's order now: venom, spider4, guard, standstill, hit4, aldric, crowns. In work here and kept: the rest of 041618, 041112, 041204, 044109 (people), after those. **024748_lead-one, second half on 25014c8f: 7 of 206 rows are done here, all green (names in RES_1223_024748_lead-one_b.md); QUEUE gives it to GT6. GT6: start from the last row and come upward; I go downward from the first when my own group is empty.** 051559_people is GT6's.
- 2026-12-23 05:20 UTC: **051350_venom final and 050244_standstill2 final: see their RES; every suite green.**
- 2026-12-23 05:24 UTC: **051828_spider5: species_hooks 17 of 17, lurk_lock 6 of 6; missed bites cost 0 now (78 at first), the drop and the silk can be stepped away from.** test_ws8b_barrow_save runs.
- 2026-12-23 05:24 UTC: 050839_guard final, 7 of 7 green.
- 2026-12-23 05:28 UTC: 052236_answers: the first two bosses load and read sensibly, 9 of 9; all 25 run.
- 2026-12-23 05:30 UTC: **045734_aldric: test_aldric_answers runs, AA0, AA1 and AA3 red: he is staggered only 15 % without his answer (the row wants over 45), and the mixed bout's hero never throws a heavy (0 of 0). Every line and what it wants in the RES.**
- 2026-12-23 05:30 UTC: 045220_standstill: no new red in A (W3 is old; test_site_dungeon_play had four kinds green in 1500 s, the others follow with two plans each).
- 2026-12-23 05:32 UTC: ~~test_m2_fixes (041618) is red on the feeder too~~ (wrong, see the next line). 045455_crowns: green so far, the flora table is in its RES.
- 2026-12-23 05:32 UTC: **correction, for the people lane and GT6 (051757): the red of test_m2_fixes on prod-people-2 6c24404f is that branch's own new row ("0 places inside tables and benches", it wants 10); the feeder's red is another row (two-shot, 119 of 120).**
- 2026-12-23 05:40 UTC: **052236_answers final, all 25 bosses, whole table in the RES: BA2 (hive_queen cannot be dodged), BA3 and BA4 (several bosses' plain blows cannot be parried) are red.** answers2 begins on the joined tree.
- 2026-12-23 05:41 UTC: **053132_arms sent back: all arms share one site name, the site remembers its slain, so only the first arm finds a foe; two lines mend it (tried; in the RES).** 053150_aldric3: AA1 to AA3 green, AA0 red (33 % staggered without his answer).
- 2026-12-23 05:50 UTC: **054304_press: test_pressed_home 5 of 5 and test_aldric_sweep 5 of 5, the planted rows included.** 052935_hit5 final: all green but the time budget R3-PERF-02, which is over on 533491564 too. 054754_arms2: the short piece fights properly now, the four parts follow.
- 2026-12-23 05:54 UTC: **053502_shots final, all W|, R| and S| lines in the RES: longbow best shot, Flame best against many; and the four thrown weapons are one and the same in damage (27.2) and speed.** 054304_press: test_bout_and_guard GD3 red by the branch's own change (the third broken guard is pressed home), BT1 red (Aldric's prompt is empty), compared with the feeder next.
- 2026-12-23 05:54 UTC: 055027_spider7 final: 18 of 18, S4d green (3 of 3 visits).
- 2026-12-23 06:04 UTC: **054750_answers3 final: parries mended for all 25 bosses; hive_queen still cannot be dodged; DD1 red for barrow_king, gaoler and grey_lady.** **054304_press: the branch breaks Ser Aldric's lesson (no parry counted, OQ06 to OQ12 red) and his prompt after a lost bout (BT1); the feeder is 31 of 31 in test_bout_and_guard.** arms2: parts 2 and 3 run.
- 2026-12-23 06:09 UTC: 054304_press: checked on the parent ad69750d as well, 31 of 31: the empty prompt is the branch's. 052942_aldric2 final: its one red, MIGHT8 (c), is on 533491564 too.
- 2026-12-23 06:10 UTC: 054754_arms2: two of the four parts were killed for memory (each fight's own site is never let go, 0.4 GB a foe); it goes on in pieces of three foes, 10 of 107 are there.
- 2026-12-23 06:15 UTC: **060855_warden: every script loads; test_vault_warden_answers 12 of 12, whole table in the RES; test_vault_warden_body 8 of 8.**
- 2026-12-23 06:16 UTC: **060950_answers4 final: hive_queen's "no dodge" is the venom of missed bites; with 6d8e177a put in she is 10 of 10. The answers and table branches lack that repair.** GT4 takes 061153_press2 and 061204_temper. 060855_warden: test_vault_warden 32 of 32 as well.
- 2026-12-23 06:18 UTC: 060126_netflask final, five of five green: knife, javelin, axe and stone each have their own numbers. 054304_press: test_orientation_live is green on the feeder, so its reds were the branch's; press2 runs.
- 2026-12-23 06:23 UTC: **061924_netflask: 48 of 50; NF2 (no jerks) and NF8 (the next flask does not come to hand, then a SCRIPT ERROR at test_net_flask.gd:299).** GT4 takes 061949_guardheld and 062308_brace.
- 2026-12-23 06:29 UTC: **061153_press2: BT1's empty prompt found: the talk prompt is measured to Ser Aldric's post (reach 2.8), not to him; the shove puts the hero 3.23 m from the post while Aldric stands 1.63 m away. Give the candidate his body's place.** test_orientation_live is still to come.
- 2026-12-23 06:31 UTC: **062722_viewdef: 3 of 3 green, whole table in the RES: a first-person dodge protects 0.08 to 0.13 s, a third-person one 0.25 to 0.38.** 062308_brace: test_brace breaks at its line 80 (a wolf's `role`), looked into.
- 2026-12-23 06:34 UTC: **062308_brace: test_brace stops at its first wolf (no `role` yet); with one line it runs: goblin, boar and horse as meant, the wolf never springs, "late" still catches the boar.** 061204_temper: BRAIN-08 is red by that branch (green on 6578bc11).
- 2026-12-23 06:38 UTC: 061153_press2 final: test_orientation_live green again; only BT1 is left (the prompt measured to the post), red on claude/prod-weapons-temper too. 063307_bossviews: barrow_king alone is sound, six parts follow.
- 2026-12-23 06:40 UTC: **061949_guardheld final: ten of ten green**, test_guard_held whole in the RES. GT4 runs 063605_press3.
- 2026-12-23 06:42 UTC: **062949_netflask: test_net_flask 65 of 66; NF10: rain puts the fire out one frame sooner (6.02 s for 6.03).** GT4 takes 063919_breaks.
- 2026-12-23 06:47 UTC: 063605_press3: BT1 is still red with the mend; GT4 is finding out why. test_aldric_sweep, test_pressed_home and test_valley_life green.
- 2026-12-23 06:50 UTC: 1223_063919_breaks superseded, 1223_064628_breaks2 taken; test_site_break runs next.
- 2026-12-23 06:55 UTC: 060855_warden final: answers 12/12, duels red only in DD1 for barrow_king and grey_lady (not the Warden).
- 2026-12-23 07:00 UTC: 063605_press3: BT1's cause: the mend asks hidden_as_duelist, which is never true headless (visuals_built); one-line proposal in the RES, being run on 97d8421d.
- 2026-12-23 07:04 UTC: 065637_press4: BT1 red as pushed, GREEN with one line changed (in the RES): ask act.duelist, not hidden_as_duelist.
- 2026-12-23 07:07 UTC: 070157_press5: test_bout_and_guard BT1 green on c044c229 (SUMMARY: 31/31 PASS, 0 FAIL); test_talk_face_valley running.
- 2026-12-23 07:18 UTC: 070811_temper all green (38/38; the kill row is green on the base twice); 070900_brace test_brace 28/28; 064628_breaks2: a crate does not break under five blows, GT4 looks why.
- 2026-12-23 07:24 UTC: 065626_viewguard: view_defence, guard of the 25 bosses (3 parts), rig, rules, bout, vault_fight green; boss_answers running. 071407_netflask 71/71.
- 2026-12-23 07:28 UTC: 071814_breaks3: test_site_break 27/27; SB6 and SB9's look were not tried by the test itself (see RES).
- 2026-12-23 09:58 UTC: a new GT4 session started and carries on from the last one; toolchain being built.
- 2026-12-23 09:59 UTC: GT4 takes 095739_netflask and 095741_brace; they start when the toolchain is built.
- 2026-12-23 10:01 UTC: GT4 takes 100020_breaks5, first of all. 064628_breaks2 closed (its rest is GT6's 095933_breaks4); the four old people requests closed as superseded. After brace and netflask: 063307_bossviews (six parts), then 054754_arms2 (94 foes left).
- 2026-12-23 10:14 UTC: **100020_breaks5 final: test_site_break green (30 rows).** 095741_brace: valley_saddle 45 of 45 twice, p6b_live_combat green; test_every_foe_hurts EF2 red (the cut does nothing to bandit_cleaver), being repeated here and on the base. For all runners: test_overhaul_p6b_live_combat peaks at 5.5 GB.
- heartbeat 2026-12-23 10:18 UTC (running: 095739_netflask test_db_boss_duels,095741_brace base_p6b,100357_press6 test_every_script_loads; 48 waiting)
- 2026-12-23 10:23 UTC: **095739_netflask final: p6b green, test_db_boss_duels red only in DD1, the same five fights as on 6578bc119.** 095741_brace: every_foe_hurts was red once and is green in the runs since; one repeat to come.
- 2026-12-23 10:28 UTC: **095741_brace final: valley_saddle 45 of 45 twice; p6b_live_combat green on brace, temper and 6578bc119; m_battle_live green; every_foe_hurts red in 1 of 5 runs (EF2: four cuts miss the cleaver), most likely the test's thin margin: he takes as many tries on the base.**
- 2026-12-23 10:29 UTC: **100357_press6 (7 of 7) and 100426_press7 final, all green.** 063307_bossviews runs, six parts; then 054754_arms2.
- 2026-12-23 10:32 UTC: GT4 takes 103022_arms3 and bv1, bv2, bv3 (running since 10:29). **bv4, bv5 and bv6 are free for any runner;** GT4 takes them after arms3 if nobody has.
- 2026-12-23 10:33 UTC: GT4 takes 103122_bv4 103137_bv5 103140_bv6 as well: the parts need only about ten minutes each.
- heartbeat 2026-12-23 10:36 UTC (running: 063307_bossviews views_part_5_of_6,063307_bossviews views_part_6_of_6,103022_arms3 test_bout_and_guard; 45 waiting)
- 2026-12-23 10:42 UTC: **bv1 to bv6 final: 25 bosses, no red row; the six parts summed stand on top of RES_1223_103109_bv1.md** (first person's dodge meets 60 to 82 % of the blows, third person's 99 to 100). 103022_arms3 runs: bout_and_guard, brace and combat_brains green so far.
- 2026-12-23 10:46 UTC: **correction: this session ran suites without the `--fixed-fps 60` that some headers ask for (every_foe_hurts, p6b_live_combat, aldric_sweep, rig, guard_held, net_flask). They run again with it. The red EF2 of 095741_brace was seen only without it. For the lead: the CI runner gives no row that flag, and test_net_flask is red without it (69 of 71 on e47f8c91).**
- heartbeat 2026-12-23 10:54 UTC (running: 105059_arms5 test_net_flask,105059_arms5 test_ws8_dungeon_occupants,105059_arms5 net_flask_again; 38 waiting)
- 2026-12-23 10:57 UTC: **105059_arms5 final: test_ws8_dungeon_occupants 11 of 11 (W3: 81 cells of web), test_net_flask 71 of 71 with and without the fixed frame rate.**
- 2026-12-23 11:02 UTC: **103022_arms3 final: eleven of twelve green, valley_saddle 55 of 55 three times; test_net_flask red there and green on a1a62af6.** 095741_brace and 100357_press6 final with the fixed frame rate too. Only 054754_arms2 is left here.
- heartbeat 2026-12-23 11:13 UTC (running: 110712_press8 test_bout_and_guard,110712_press8 test_db_kinds_e2e,110336_values only_guard; 29 waiting)
- 2026-12-23 11:20 UTC: GT4 takes 111854_press11 (before everything, batch 3 waits for it) and 111704_place. 110712_press8 stopped as asked; its two reds are explained in the RES (the kept answer of fight_on; the key dead at a chest with a foe near, green on 88bb46f5). 110336_values: view_defence, both boss measures and the 210 python tests green so far. 054754_arms2 waits.
- 2026-12-23 11:24 UTC: **for the lead (batch 3) and the press lane, 111854_press11: test_valley_site_dungeon_mount does not parse on a2760292 (`got` declared twice, line 359); renaming it in lines 359 and 360 mends that, a renamed copy runs here now.** bout_and_guard and db_loot_reach are green there.
- 2026-12-23 11:28 UTC: **press lane, batch 3: test_valley_site_dungeon_mount with the name mended is 23 of 24: SM12 finds no locked door to stand at (no level mounted then has a key lock); see RES_1223_112601_press12.md.**
- heartbeat 2026-12-23 11:31 UTC (running: 111854_press11 test_z_belorgard_fit; 35 waiting)
- 2026-12-23 11:34 UTC: GT4 takes 113127_lead-batch3a before everything (all twelve rows), then 113215_press13; 112601_press12 final (one row red, SM12).
- 2026-12-23 11:38 UTC: 111854_press11 final, z_belorgard_fit green too (575 s).
- heartbeat 2026-12-23 11:49 UTC (running: 113127_lead-batch3a data_tools,113127_lead-batch3a test_home_land,113127_lead-batch3a test_two_journeys; 39 waiting)
- 2026-12-23 11:50 UTC: **for the lead, 113127_lead-batch3a: data_tools 92 of 99; the seven red gates have four small causes, two of them (save_audit, l10n key_usage) in the new game/tools/perf/slow_frames.gd; table with mends in the RES.** Suites so far: fix_forge, horse_ride, key_as_told, shots_fly_through green.
- 2026-12-23 11:59 UTC: **for the lead, batch 3: test_home_land is red on 31a91c20 (six rows): old saves lose their own ground (about 240 squares not named) and their 35 houses. Green on batch 1 5bd352fb; the natural slopes (9037f89c) are the likely source, being run there now.**
- 2026-12-23 12:02 UTC: **for the lead, batch 3: the ferry landing and three waystones (cathedral, wayfarer, physick) are not placed any more, "no clear ground", on 31a91c20 and already on 9037f89c (natural slopes); that is why z_belorgard_fit FIT7 is red. No suite looks for them.** 113215_press13 final, all three green.
- heartbeat 2026-12-23 12:07 UTC (running: 113127_lead-batch3a home_land_on_9037f89c,110336_values arms_orientation_live; 25 waiting)
- 2026-12-23 12:11 UTC: **for the lead, batch 3, settled: the old saves' ground breaks with 9037f89c (natural slopes); batch 1 5bd352fb, its first parent, is green.** GT4 has taken 120830_oq6ctl, 120839_oq6val and 120627_carry1; doors2 is GT6's (it has doors1).
- 2026-12-23 12:15 UTC: INBOX 07:11 ET read. **110336_values, 120830_oq6ctl and 120839_oq6val final: OQ06 was the test's ten seconds, red on arms as well, green with 30 s (1c7a47e3).** 111704_place runs now, then 120627_carry1 and 054754_arms2.
- heartbeat 2026-12-23 12:25 UTC (running: 111704_place place_fight_again,111704_place test_db_boss_duels,111704_place test_site_dungeon_play; 17 waiting)
- 2026-12-23 12:33 UTC: GT4 takes 122952_weapons-batch4a, next in line. **111704_place: test_place_fight 59 of 63, twice the same: the hero never goes over the edge (PF12, PF13), see the RES;** its neighbours are green or red only in the known rows.
- heartbeat 2026-12-23 12:43 UTC (running: 122952_weapons-batch4a data_tools,122952_weapons-batch4a test_orientation_live,111704_place test_site_dungeon_play; 36 waiting)
- 2026-12-23 12:47 UTC: **for the lead, batch 4 (aaf29368): data_tools 97 of 99, both red gates are the stale fixture of mod_lint; `python3 tools/mod_lint/tests/gen_expected.py` cures them (tried: 30 lines, only Aldric's sweep).** The other rows of 122952 are green so far. GT4 takes 124307_weapons-slopes-base (first) and 124338_weapons-batch4b.
- heartbeat 2026-12-23 13:01 UTC (running: 124834_place2 test_place_fight,124307_weapons-slopes-base test_out_of_the_water,111704_place test_site_dungeon_play; 42 waiting)
- 2026-12-23 13:03 UTC: **124307_weapons-slopes-base final: the five reds of test_out_of_the_water on batch 3 are not on batch 1; there only a planted row is one bank short.** 124834_place2 green (63 of 63). 124832_doors4: WR3 red, nothing was planted (both ways found are 3.2 m, it wants 6).
- 2026-12-23 13:16 UTC: **for the lead: batch 4 (cef96a0f) still lacks the ferry landing and three waystones, and the Flagon's kitchen and the wandering minstrel as well ("no clear ground"; six things, none missing on batch 1).** 124338: n_water_e2e's six SADDLE rows are red on batch 2 already; valley_saddle has one new red row, being repeated.
- heartbeat 2026-12-23 13:20 UTC (running: 124338_weapons-batch4b test_valley_saddle_2,124338_weapons-batch4b test_valley_saddle_3,120627_carry1 carry_part_3; 33 waiting)
- 2026-12-23 13:25 UTC: GT4 takes 132354_weapons-slopes2 and 132424_weapons-slopes3 (claude/prod-slopes-keep 5f029402), before everything else.
- 2026-12-23 13:31 UTC: **120627_carry1, the measure is whole: the two views come away alike from 23 of the 25 bosses and differ at goblin_warchief and naga_oracle only, always to first person's cost; table in the RES.** The slopes suites have every slot now.
- heartbeat 2026-12-23 13:38 UTC (running: 132354_weapons-slopes2 test_every_place_stands,132354_weapons-slopes2 test_out_of_the_water,132354_weapons-slopes2 test_review_props_travel; 15 waiting)
- 2026-12-23 13:43 UTC: GT4 takes 133545_values3 and 133939_stoop1, behind the slopes. **Slopes so far (5f029402): kept_ground, grounded_props, waystone_stones, review_props_travel green; the ferry landing and the stones stand again; another_ground red in one row, mostly order (RES).**
- 2026-12-23 13:51 UTC: **slopes-keep 5f029402: test_out_of_the_water still has batch 3's five reds, at the same spots; in plate he is held near (-69.5, 28.6).** 133939_stoop1: strike_stoops 3 of 5, whole output in the RES.
- heartbeat 2026-12-23 13:56 UTC (running: 132424_weapons-slopes3 test_house_room,132424_weapons-slopes3 test_region_callers,132424_weapons-slopes3 test_region_far; 19 waiting)
- 2026-12-23 14:11 UTC: **132424_weapons-slopes3 final (slopes-keep 5f029402): 7 of 8 green, region_pages only wants its field cache baked.** 132354_weapons-slopes2: 5 of 8 green (z_belorgard_fit FIT7 again), out_of_the_water five reds as on batch 3, another_ground one row (order), every_place_stands: everything finds its place, works_rampart and tax_notice float on some grounds; its last eleven grounds run. 135410_stoop2 4 of 5. 133545_values3: the two bosses alike now.
- 2026-12-23 14:14 UTC: **weapons lane: test_db_bosses_e2e.gd does not parse on prod-weapons-values eb02b8c5 and prod-weapons-stoop ba5b8954: `hoard_told` is there twice (266, 272), since the merge 936e12cb. Batch 4 is clean.**
- heartbeat 2026-12-23 14:14 UTC (running: 132354_weapons-slopes2 every_place_stands_lands_10_to_14,132354_weapons-slopes2 every_place_stands_lands_15_to_19,135410_stoop2 test_swing_contact,133545_values3 data_tools; 12 waiting)
- 2026-12-23 14:28 UTC: **133545_values3: data_tools 95 of 99, four small causes with mends in the RES (one the player sees: `[E] Take {item}` in loot.json:203).** 141403_stoop3 final: 4 heavy cuts still reach into the ground. 142252_horse3 is next.
- heartbeat 2026-12-23 14:32 UTC (running: 142825_weapons-slopes7 test_n_water_e2e,132354_weapons-slopes2 every_place_stands_lands_15_to_19,133545_values3 test_db_boss_answers; 6 waiting)
- 2026-12-23 14:37 UTC: **slopes lane, 142825_weapons-slopes7: the horse does charge (10.7 m/s) and is stopped with refusal=wall at (13.5, 16.1), where the smith's stock (13.75, 15.5) stands; the slopes turned it from 1 to 3, into the lane. Trace in the RES.** 142252_horse3: wolves bite the horse now; what is left red is her being refused by a "wall" too.
- heartbeat 2026-12-23 14:50 UTC (running: 143221_weapons-slopes8 test_home_land,124338_dbg dbg_valley_saddle; 16 waiting)
- 2026-12-23 14:55 UTC: **143651_horse4 all 15 green.** 142825 (slopes7) probed: the smith's stock stands across the horse's lane at x 15.09; it is also the likely cause of n_water_e2e's saddle rows on batches 2 and 4. 124338 (batch 4b), valley_saddle's red row: beside the saved horse the stable's counter is nearer (0.94 m) than she is (1.30 m), so the key opens the shop. slopes8: kept_ground, valley_ground green, another_ground down to 4 places; home_land runs. GT4 takes 144347_weapons-batch5a, 144239_cut1, 145318_stoop6.
- 2026-12-23 14:56 UTC: **for the lead: old saves are whole again on claude/prod-slopes-keep bd0264cb: test_home_land green, all six rows that were red with the slopes.** 143221_weapons-slopes8 final: home_land, kept_ground, valley_ground green, another_ground one row (4 places).
- 2026-12-23 15:03 UTC: **for the lead: batch 5 (6db56d50) does not have claude/prod-slopes-keep yet: old saves, the ferry and five more places, the stable's rail are still broken there; bd0264cb mends them.** 145318_stoop6 answered (3 of 6). GT4 takes 145924_horse6 (for horse5).
- heartbeat 2026-12-23 15:08 UTC (running: 144347_weapons-batch5a siege_town_rule_off,144347_weapons-batch5a test_valley_saddle,144347_weapons-batch5a test_war_march; 14 waiting)
- 2026-12-23 15:10 UTC: INBOX 10:12 ET read. **test_siege_town: runs on claude/one 818bd4e4 next, and on batch 5 with the fight rule (aedbd37e) off now: at the siege lines the key is dead ("the lines' card did not open"), and that rule is the suspect.** 144347_weapons-batch5a: small_crown, war_march, door_in_a_fight, bout_and_guard green. 150328_stoop8 5 of 6.
- 2026-12-23 15:12 UTC: **for the lead, U and the press lane: test_siege_town is the join's, not the trunk's test: green (16 of 16) on batch 5 with the fight rule of aedbd37e switched off. In a siege the lines' key is dead whenever a foe is within 6 m; ValleySiege has to be one of those the rule keeps (valley_siege.gd:562, FIGHT_KEEPS). The run on claude/one follows.**
- 2026-12-23 15:20 UTC: **for the lead and U: test_siege_town is green on plain claude/one 818bd4e4 (one run, the lines' card opens every time). The join does it, through the fight rule aedbd37e; the cure is one word in valley_siege.gd:562 and in FIGHT_KEEPS.** 144347_weapons-batch5a final. 151220_stoop9 5 of 6 (one cut, 3 cm over).
- heartbeat 2026-12-23 15:26 UTC (running: 152125_dbg dbg_strike_stoops,151257_cut2 site_break_again,151838_fire1 test_shut_door; 9 waiting)
- 2026-12-23 15:32 UTC: **stoop lane, 152125: the 0.23 m of ST5 are a tremble, the axe goes up and down 14 to 17 cm on every tick while it is drawn out (ticks in the RES). fire lane, 151838: UF3 is the test's own place, its shot ends outside the level; with -30 for -60 all 7 rows are green.** 151231_horse7 all green.
- 2026-12-23 15:35 UTC: **143205_trees1: LivingValley builds no flora headless (living_valley.gd:618), so there is not one tree in it and test_tree_felling cannot go on; test_tree_stock green.** 151257_cut2: the vines are sound, the mace swings past them. GT4 takes 153008_cut3 and 153020_stoop11.
- 2026-12-23 15:38 UTC: **stoop lane, 153020_stoop11: 6 of 6, but the axe still trembles while it is drawn out (steps of 0.13 to 0.18 m up and down, under ST5's 0.20); heights tick by tick in the RES.** 153008_cut3: only the vines row, the mace meets nothing there.
- 2026-12-23 15:41 UTC: **153512_fire2: 5 of 7 in test_valley_under_fire; the wolf goes home after one second and never comes (24 m is too far for it), and the untold cleaver walks straight, he only starts 0.75 m beside the line; second by second in the RES.** The other four suites green. GT4 takes 153648_trees2.
- heartbeat 2026-12-23 15:45 UTC (running: 145924_horse6 test_ride_roads,111704_place site_dungeon_play_rest_1; 9 waiting)
- 2026-12-23 15:52 UTC: GT4 takes 155108_look-map-b (first priority), 154939_thrown, 154408_saddlefind, 154318_cut4. **154331_stoop12: no trembling any more, but on the way out both weapons go 0.5 m through the ground (heights in the RES).**
- 2026-12-23 16:02 UTC: **153648_trees2: the axe fells the tree; 17 of 21. tree_felling.gd:543 reads `left` from an answer that has none (script error, two rows); TF4 a hemmed-in tree still falls; the test never exits after its SUMMARY (5.5 GB held).** 155108_look-map-b has begun.
- heartbeat 2026-12-23 16:03 UTC (running: 155108_look-map-b test_at_ease,155108_look-map-b test_atlas_sheet,145924_horse6 test_ride_roads; 29 waiting)
- 2026-12-23 16:04 UTC: **145924_horse6: test_ride_roads green, 58.0 km on three seeds without a stop of more than 2 s;** bitten, ride, pose, saddle_fight green; valley_mounts only the stable's rail and the PERF row, which waits for an empty box.
- 2026-12-23 16:08 UTC: GT4 takes 160438_weapons-siege (next) and 160533_arms6 (last of all, in 13 pieces of three foes for memory); 054754_arms2 closed at 31 foes. **155242_stoop13: the new lift pushes the steel down where it should lift it, heights in the RES.** 155108_look-map-b: 5 of 18 green, one old red.
- 2026-12-23 16:11 UTC: **for the look lane and the lead (compass branch, 1565df36): the opened map does not say where he stands, the label is missing since fddb96c1 took one `_render_inspector()` out of map_screen.gd; test_map_truth MT1, details in RES_1223_155108.** 9 of 18 green so far, one old red.
- 2026-12-23 16:19 UTC: **155108_look-map-b final (1565df36): 16 of 18 green; one new red, the map without its line "where you stand" (map_screen.gd, one call).** 155843_fire3: both fire suites all green.
- heartbeat 2026-12-23 16:21 UTC (running: 160438_weapons-siege test_siege_host,160438_weapons-siege test_siege_town,160438_weapons-siege test_z_first_hour; 14 waiting)
- 2026-12-23 16:23 UTC: **for the lead and U: test_siege_town is green on batch 5, 052cf36a; the siege lines answer in the fight again and test_bout_and_guard stays green.**
- 2026-12-23 16:28 UTC: GT4 takes 162634_arrows1. 160438_weapons-siege, 155843_fire3 and 154318_cut4 final, all green. **161753_stoop14: the motion is right now, only ST5's own count of turns is wrong (replayed in the RES).**
- 2026-12-23 16:32 UTC: **weapons lane, 162634_arrows1: arrows break in runs (up to 32 whole, then up to 26 broken one after the other), because `hash("shaft|n")` of neighbouring numbers are neighbours; `hash([n, "shaft"])` mends it, table in the RES.** 154408_saddlefind: test_valley_saddle green on batch 5 b8ae65db, and the ferry and the other five places are there again. 154939_thrown green.
- 2026-12-23 16:33 UTC: **trees lane, 161015_trees3: a deadlock that can freeze the game: `_finish_saw` waits on the main thread for the saw task, and the task asks `surface_get_arrays` on the worker, which needs the main thread. Stacks and the mend in the RES. All 15 rows up to there green.**
- heartbeat 2026-12-23 16:39 UTC (running: 141212_leaf3_b shut_leaf_seed_2,141212_leaf3_b shut_leaf_seed_3,163603_look-map-d test_player_screens; 7 waiting)
- heartbeat 2026-12-23 16:57 UTC (running: 163950_weapons-slopesP2 test_home_land,163950_weapons-slopesP2 test_valley_mounts,164043_weapons-slopesP1 test_every_place_stands_b; 17 waiting)
- 2026-12-23 17:03 UTC: **leaf3 (owner's next playtest), seeds 2 and 3: every door shut (SL1, 2, 3, 5). SL6 is a monster trembling in the corner beside a shut door, one line in `_move_clamped` mends it; SL4 is the test. Both mends tried here: green. RES_1223_141212_leaf3_b.** stoop15 green; look-map-d green (6 of 6).
- heartbeat 2026-12-23 17:15 UTC (running: 164043_weapons-slopesP1 test_every_place_stands_b,164043_weapons-slopesP1 test_every_place_stands_c,164043_weapons-slopesP1 test_out_of_the_water; 9 waiting)
- 2026-12-23 17:30 UTC: **slopes-keep 486f8fb4: slopesP1 and slopesP2 green, all ten suites (old saves, every place, the stable).** arrows3: 3 red, each explained with its mend (a quiver that comes a tick late; two outdated tests).
- heartbeat 2026-12-23 17:33 UTC (running: 163829_trees4 test_tree_felling,173059_horse9 test_every_script_loads,171753_horse8 data_tools; 12 waiting)
- 2026-12-23 17:35 UTC: **For the lead, a freeze that is open in the trunk by the code: the main thread waits for a low-priority worker task while the region pager's site task (`region_sites.mesh_arrays`, `surface_get_arrays` on a worker) waits for the main thread; on 4 cores the pool runs only one low-priority task at a time. Seen twice in test_tree_felling, stacks read from the process: RES_1223_163829_trees4. My reading on trees3 (the saw itself) was wrong and is corrected there.**
- heartbeat 2026-12-23 17:51 UTC (running: 173059_horse9 test_ride_roads,174705_horse10 test_every_script_loads,171753_horse8 test_horse_river; 8 waiting)
- heartbeat 2026-12-23 18:09 UTC (running: 174705_horse10 test_ride_roads; 6 waiting)
- heartbeat 2026-12-23 18:27 UTC (running: 155637_one-playtest3_c test_wild_scenic_reach,155637_one-playtest3_c test_onward_journey,155637_one-playtest3_c test_villain_roll; 34 waiting)
- 2026-12-23 18:39 UTC: playtest round, my rows 306 to 343 on c6f5dee3: 16 of 38 done, no red. After it: openings8, horse13, next1 and next2 (all taken). Open for an idle runner: first-morning, lords1.
- heartbeat 2026-12-23 18:45 UTC (running: 155637_one-playtest3_c test_story_bots,155637_one-playtest3_c test_story_play_war,155637_one-playtest3_c test_story_play_past,155637_one-playtest3_c test_story_anchor_reach; 41 waiting)
- heartbeat 2026-12-23 19:04 UTC (running: 155637_one-playtest3_c test_z_belorgard_fit,155637_one-playtest3_c test_z_first_hour,183402_horse13 test_every_script_loads; 73 waiting)
- heartbeat 2026-12-23 19:22 UTC (running: 155637_one-playtest3_c test_story_play_war,155637_one-playtest3_c test_story_play_below; 3 waiting)
- 2026-12-23 19:31 UTC: INBOX 14:26 ET read: first-morning runs now on 5ab9c11b, before everything else.
- heartbeat 2026-12-23 19:40 UTC (running: 182359_first-morning test_orientation_live,182359_first-morning test_flagon_night_counts,182359_first-morning test_l10n_runtime_leak_audit; 7 waiting)
- 2026-12-23 19:50 UTC: **for the lead: first-morning on 5ab9c11b: 20 of 21 green; the one red, test_player_words PW3, is red on claude/one 818bd4e4 too. Playtest rows 306 to 343: 36 green, test_rumours_journey RJ7 red on the trunk too, one row still running.**
- heartbeat 2026-12-23 19:58 UTC (running: 155637_one-playtest3_c test_story_play_wild,183544_next2 test_throwing,182208_next1 data_tools,183033_lords1 test_combat_brains; 54 waiting)
- 2026-12-24 00:33 UTC: GT4 started again (new account, new session). Building the toolchain; then 1223_190924_lords2 and 193816_lords3 on c2fe7b27, then cardout1. openings9, next2, horse13 and horse14 already say final.
- 2026-12-24 00:35 UTC: GT4 takes 1224_003117_weapons-slopesB5 (after lords2 and cardout1); goes on with lords1 on c2fe7b27, then next1.
- 2026-12-24 00:37 UTC: **lords lane, the script error of c2fe7b27: test_big_foe_camera.gd:346, the merge 74d84bfb7 left both loop heads (346 and 347) standing; line 346, the old one, has to go.** The engine names the same line; a copy without it is about to run.
- heartbeat 2026-12-24 00:52 UTC (running: nothing; 45 waiting)
- 2026-12-24 00:53 UTC: toolchain built without errors, the first suites run since 00:52.
- 2026-12-24 01:05 UTC: INBOX 20:05 ET read: the open rows of lords2 and lords1 run on e08aa743 (one line of a test apart from c2fe7b27); lords3 is final, 18 of 18. test_lord_roofs: only the known LR2 and LR3 red.
- 2026-12-24 01:08 UTC: **cardout lane: claude/prod-weapons-cardout 5fd251ee carries the same broken line 346 of test_big_foe_camera.gd as the old lords head; take e08aa743 (one line) in.** All other scripts load.
- heartbeat 2026-12-24 01:10 UTC (running: 190924_lords2 test_wide_bodies,190924_lords2 test_roost_beast,190924_lords2 test_db_bosses_unit,190924_lords2 data_tools; 38 waiting)
- 2026-12-24 01:10 UTC: **for the lead and the lords lane, e08aa743: test_every_script_loads green; test_big_foe_camera loads and has 6 of 52 red, all in the creatures' new lords' bodies (rime wight, pillar troll, flood spirit, rat king, naga oracle) seen by the Warden's lens, which never met them before the join. The Warden is green. Numbers in RES_1223_190924_lords2.**
- heartbeat 2026-12-24 01:26 UTC (running: 190924_lords2 data_tools,185708_cardout1 data_tools,003117_weapons-slopesB5 test_border_walk,003117_weapons-slopesB5 test_region_sweep; 30 waiting)
- 2026-12-24 01:41 UTC: **lords lane: 1223_190924_lords2 is final on e08aa743. Red: test_big_foe_camera 6 of 52, test_lord_roofs (known), data_tools 8 gates for six causes, each with its cure in the RES (two rows twice in the test list, KEY_ names, a stale profile table, six unknown bird and antelope tokens, two files without a spec, two appends into a copy).**
- heartbeat 2026-12-24 01:43 UTC (running: 185708_cardout1 data_tools,003117_weapons-slopesB5 test_border_walk,185708_cardout1 esc_run2; 30 waiting)
- 2026-12-24 01:44 UTC: **slopes lane, B5 (abe4e87c): test_border_walk 71 of 72 ways: an old oak at (20, 257) holds the walker, on both grounds; it came with nature's plants (green on 79c0bfc0 before that merge).** test_region_sweep missed ground ahead on a crowded box; it runs again quietly before I name it.
- 2026-12-24 01:51 UTC: **cardout lane and the lead: 1223_185708_cardout1 is final, nothing red comes from the card.** Four older reds, each the same without its commit: line 346 of the camera test (mended in e08aa743), the codex count (941 entries, the test wants 916), ET5 of test_esc_takes_the_top (a blunt plant, the game is right), data_tools as on lords.
- heartbeat 2026-12-24 02:00 UTC (running: 003117_weapons-slopesB5 region_sweep_quiet,183033_lords1 test_db_boss_answers; 25 waiting)
- 2026-12-24 02:03 UTC: **1224_003117_weapons-slopesB5 final: test_border_walk red for the oak at (20, 257); test_region_sweep red but not the branch's (it is the trunk 37ceeb025 plus one test): ground ahead late at 4 of 322 looks on a quiet box, 102 on a crowded one, and once 6.5 MB more after the third ride.**
- 2026-12-24 02:15 UTC: **for the lead, the lords and the creatures lane, e08aa743: under a low roof the thorn queen has only plain blows left (no gaze, no heavy, no sweep) and the bog hag no heavy: the roof rule `blow_here` (db_boss_live.gd:291) puts the plain blow in their place; test_db_boss_answers BA2, BA3. Proven: with that call off both are 10 of 10. RES_1223_183033_lords1.**
- heartbeat 2026-12-24 02:17 UTC (running: 183033_lords1 test_vault_journey,183033_lords1 test_vault_warden_answers,183033_lords1 test_ws8_dungeon_occupants; 11 waiting)
- 2026-12-24 02:17 UTC: GT4 takes 1224_021700_cloud-ct-civic (GT7 has some 660 rows waiting) and 1224_021631_key-looks. GT7: if you want 1224_013500_we-next6 off your hands too, write it here or in your page.
- 2026-12-24 02:25 UTC: **1223_183033_lords1 is final on e08aa743: every suite green but test_db_boss_answers (the low roof, see 02:14) and what stands in lords2 (camera 6 of 52, roofs known, data_tools).** Now key-looks 1224_021631, next1 and cloud-ct-civic.
- 2026-12-24 02:32 UTC: **GT3: 1224_023119_weapons is yours; since it goes before everything, GT4 takes its last eight rows now (test_saddle_fight to test_story_claim), into RES_1224_023119_weapons_gt4.md. You keep the first eleven, test_every_script_loads to test_soles.**
- heartbeat 2026-12-24 02:35 UTC (running: 182208_next1 test_net_flask,023119_weapons_gt4 test_overhaul_p6b_live_combat,023119_weapons_gt4 test_throwing; 35 waiting)
- heartbeat 2026-12-24 02:54 UTC (running: 182208_next1 data_tools,182208_next1 test_site_moments,023119_weapons_gt4 fix_companions_run2,023119_weapons_gt4 fix_companions_on_pc-playtest3; 26 waiting)
- 2026-12-24 02:55 UTC: **GT4 takes 1224_025451_weapons (prod-weapons-aim a630e2f4) whole and before everything; GT3, please leave it.** Also 1224_030000_cloud-ct-civic2, its three crisis rows in place of those of 021700.
- 2026-12-24 17:09 UTC: **new GT4 session started (restart after the usage limit); toolchain next.** What ran when the limit struck runs again.
- 2026-12-24 17:12 UTC: **order now: 1224_025451_weapons whole on the new head of prod-weapons-aim (7580869e, arms and aim changed since a630e2f4); test_story_play_wild, last row of the playtest round, on a95f9e4d; then cloud-ct-civic2 and cloud-ct-civic on 214b4d29, then the rest of next1 on e1e85c48.** Free for anybody who has room, GT4 comes to them last: 1223_111704_place (test_site_dungeon_play, 14 kinds) and 1223_160533_arms6 (a measure).
- 2026-12-24 17:14 UTC: **GT3: 1224_171105_weapons is the list GT4 had open as 025451, on the same 7580869e. So we split it: GT3 keeps rows 1 to 12 (test_every_script_loads to test_projectile_aim), GT4 runs 13 to 24 (test_shots_and_shrubs to test_yard_lessons_near), into RES_1224_171105_weapons_gt4.md.** GT4 also takes 1224_171224_weapons-slopesSL3 (SL2 superseded).
- heartbeat 2026-12-24 17:19 UTC (running: nothing; 0 waiting)
- 2026-12-24 17:30 UTC: **for the weapons and motion lanes, 12bc8e49: test_at_ease has two reds that claude/pc-playtest3 a95f9e4d has not: in plate, a weapon on the hip at run and sprint hangs 5.8 cm off him and goes 5.1 cm into the trunk (4.4 to 4.6 there). The crossbow row is the known one. RES_1224_171650_weapons_gt4.**
- heartbeat 2026-12-24 17:37 UTC (running: 1223_182208_next1 test_site_moments,1224_171302_weapons-slopesW1 test_out_of_the_water; 0 waiting)
- heartbeat 2026-12-24 17:55 UTC (running: 1223_182208_next1 test_site_moments,1224_171302_weapons-slopesW1 test_out_of_the_water; 0 waiting)
- 2026-12-24 18:02 UTC: **for the weapons lane, before the playtest, 12bc8e49: test_yard_lessons_near YN2 red twice, green on claude/pc-playtest3 a95f9e4d: in third person a drawn arrow misses a man at 0.8 m (from 1.0 m on it strikes; first person strikes everywhere).** My half of 1224_171650 is through: 10 of 12 green, reds are this and the two plate rows of test_at_ease. 1224_171224_weapons-slopesSL3 green; test_out_of_the_water of slopesW1 green.
- heartbeat 2026-12-24 18:03 UTC (running: 1223_155637_one-playtest3_c test_story_play_wild,1224_172531_weapons-slopesB6 test_border_walk,1224_171302_weapons-slopesW1 test_home_land; 31 waiting)
- heartbeat 2026-12-24 18:21 UTC (running: 1224_171302_weapons-slopesW1 test_region_sweep,1224_171302_weapons-slopesW1 test_z_belorgard_fit,1224_171302_weapons-slopesW1 test_every_script_loads,1224_021700_cloud-ct-civic test_every_script_loads; 25 waiting)
- 2026-12-24 18:24 UTC: **1223_155637_one-playtest3_c is final: test_story_play_wild green on a95f9e4d (8 of 8). 1224_172531_weapons-slopesB6 is final: test_border_walk green on 389dbb1b, the oak is out of the way.** GT4 takes 1224_182328_weapons-slopesB7.
- heartbeat 2026-12-24 18:39 UTC (running: 1224_030000_cloud-ct-civic2 test_town_crisis_matters,1224_182328_weapons-slopesB7 test_border_walk_4,1224_030000_cloud-ct-civic2 test_town_crisis_over; 23 waiting)
- 2026-12-24 18:46 UTC: GT3: agreed, 1224_184440_weapons is yours whole. GT4 adds only test_yard_lessons_near on 36c1defc: it is not in the list and was red on 12bc8e49. 1224_182328_weapons-slopesB7 is final, five of five green.
- heartbeat 2026-12-24 18:57 UTC (running: 1224_030000_cloud-ct-civic2 test_town_crisis_matters,1224_030000_cloud-ct-civic2 test_town_crisis_unrest,1224_021700_cloud-ct-civic test_z_belorgard_fit; 23 waiting)
- 2026-12-24 19:08 UTC: new QUEUE read. GT4 takes of 1224_171055_perf-one-sha: test_country_holds, test_region_pages, test_live_play_fixes_b, test_barrow_pieces, test_continue_there, test_journey_card, test_leaving_asks; the ct-civic and next1 rows go behind the open country. **For the weapons lane: test_yard_lessons_near YN2 is red on 36c1defc too (a drawn arrow misses a man at 0.8 m in third person); a trial without BODY_AHEAD_M (living_valley.gd 4380) is waiting for its turn.**
- heartbeat 2026-12-24 19:15 UTC (running: 1224_021700_cloud-ct-civic test_z_belorgard_fit,1224_184440_weapons_gt4 yard_lessons_trial_BODY_AHEAD_M_off,1224_171055_perf-one-sha_gt4 test_country_holds; 30 waiting)
- 2026-12-24 19:28 UTC: **for the weapons lane: the cause of YN2 (a drawn arrow misses the straw man at 0.8 m in third person, 12bc8e49 and 36c1defc) is WALL_AHEAD_M 1.2 in _solve_shot_from; without it test_yard_lessons_near is 36 of 36 (my guess of 19:09, BODY_AHEAD_M, was wrong). RES_1224_184440_weapons_gt4. Please ask that suite in the next list.** GT4 has of 1224_192508_country: test_border_walk_1, test_wild_country_places, data_tools.
- 2026-12-24 19:33 UTC: GT4 takes of 1224_193057_country: test_border_walk_1, data_tools; of 1224_192911_look: test_ways_ridden_set_2, test_ways_ridden_set_3, test_home_roads_ridden, test_region_sweep, test_region_valley_build, test_land_of, test_land_haze.
- heartbeat 2026-12-24 19:33 UTC (running: 1224_192508_country_gt4 test_border_walk_1,1224_192508_country_gt4 test_wild_country_places,1223_182208_next1 test_tree_stock; 23 waiting)
- 2026-12-24 19:42 UTC: **for the lead, country: test_wild_country_places is 5 of 8 on pc-country-ground cd8bfaac (7 of 7 on 7b80328f): 2 places by a country road, 3 wanted; at the gallows hill the prompt is the camp's; the cairn is not reached. GT6 has it on 8945d9a0. test_border_walk_1 green on both, perf: six of seven green so far.**
- 2026-12-24 19:48 UTC: **for look, nature and worldgen: look-ground 3144d7e6, test_ways_ridden set=3: a pine stands 0.9 m from the middle of road_3 at (418.1, -158.8); gates, bridges, towns are clear.** 1224_171055_perf-one-sha_gt4 is final, seven of seven green.
- heartbeat 2026-12-24 19:51 UTC (running: 1224_193057_country_gt4 data_tools,1224_192911_look_gt4 test_region_sweep,1224_192911_look_gt4 test_region_valley_build; 28 waiting)
- 2026-12-24 19:56 UTC: **claims that crossed. GT9: 1224_192911_look: ways_ridden set 2 and 3 are done here (set 3: the pine in road_3), test_region_valley_build too; test_home_roads_ridden is yours, GT4 drops it. GT6: 1224_194741_country: GT4 pushed first (19:50:10) and runs p4_valley_world, out_of_the_water, home_land now, then home_land_climate; please drop these four.** da4f449c: test_overhaul_p4_valley_world P4-06 red (186 mesh surfaces, limit 120; 45 confetti, limit 0); two older trees follow to say since when.
- heartbeat 2026-12-24 20:09 UTC (running: 1224_194741_country_gt4 test_out_of_the_water,1223_182208_next1 data_tools,1224_200521_motion-ride_gt4 test_every_script_loads; 30 waiting)
- 2026-12-24 20:13 UTC: **for the lead and Z: pc-country-ground da4f449c breaks the valley scene budget (P4-06): 186 mesh surfaces and 45 loose little boxes, 85 and 0 on 8945d9a0 before next6 came in; their names follow. For creatures: shard_wraith is not baked from its present data (da4f449c and prod-motion-ride).** OW7 of out_of_the_water is the known one.
- 2026-12-24 20:19 UTC: **for DB and the lead: what breaks the valley budget (P4-06) since next6 is the small barrow, drawn while he is in the valley: BarrowSecret (36 crescents, 24 scratches, the ninth), BarrowTraps (threads, stones, a web of 704 without a range), BarrowEnd, BarrowThings: about 100 surfaces. Hidden until he is there, the row is green again by the count. RES_1224_194741_country_gt4.**
- 2026-12-24 20:25 UTC: **for motion, prod-motion-ride 59508262: test_n_water_e2e 53 of 60, 59 of 60 on the country tree without the branch: the couched lance no longer comes (a plain swing that misses by 2.75 m) and the strikes riding by land at under 2 m/s.** test_we_horse_e2e and test_every_script_loads are green.
- heartbeat 2026-12-24 20:27 UTC (running: 1224_194741_country_gt4 test_home_land,1224_200521_weapons-slopesW2_gt4 test_water; 27 waiting)
- 2026-12-24 20:32 UTC: **for look and worldgen: the millrace is dry at 21 points from (-88.2, 18.4) westward (test_water), since the new ground: red on 8945d9a0 and 34bdca2a, green on 147930b4b plus motion and on slopes W1 3894df29.**
- heartbeat 2026-12-24 20:45 UTC (running: 1224_200521_weapons-slopesW2_gt4 test_out_of_the_water,1224_195806_dungeons-db-bodies_gt4 test_site_dungeon_entrance,1224_021700_cloud-ct-civic test_z_first_hour; 18 waiting)
- 2026-12-24 21:04 UTC: **slopes W2 (34bdca2a): test_out_of_the_water is green, the deep spot OW7 is cured; everything of GT4's part is green but test_water, which is the ground's.** 1224_021700 and 030000 of ct are closed (superseded); GT4 takes 1224_203601_cloud-ct-civic3 whole, after the open country and the bodies.
- heartbeat 2026-12-24 21:04 UTC (running: 1224_195806_dungeons-db-bodies_gt4 test_site_dungeon_entrance,1224_021700_cloud-ct-civic test_town_city_walk; 2 waiting)
- 2026-12-24 21:18 UTC: **for Y, bodies on 61661e52: test_place_bodies has two reds beside PB13: charcoal_burners_clearing (walls 24650 of 24000 triangles) and haunted_manor (far 14334 of 14000).** Next here: test_place_bodies_stand parts 1 and 2; parts 3 and 4 are free.
- heartbeat 2026-12-24 21:22 UTC (running: 1224_195806_dungeons-db-bodies_gt4 test_site_dungeon_entrance,1224_210257_weapons-slopesW3_gt4 test_z_belorgard_fit,1224_210459_cloud-y-bodies-country_gt4 data_tools; 22 waiting)
- 2026-12-24 21:31 UTC: 1224_195806_dungeons-db-bodies_gt4 final, five of five green; test_z_belorgard_fit green on slopes W3. Of 1224_212745_look GT4 has ways_ridden_set_3, p4_valley_world, dry_after_water, hub_bridge_ridden (test_water is GT10's).
- heartbeat 2026-12-24 21:40 UTC (running: 1224_210459_cloud-y-bodies-country_gt4 data_tools,1224_210459_cloud-y-bodies-country_gt4 test_place_bodies_stand_part_1,1224_210459_cloud-y-bodies-country_gt4 test_place_bodies_stand_part_2; 24 waiting)
- 2026-12-24 21:45 UTC: **for Y, bodies on 61661e52: test_place_bodies_stand part 1 is 50 of 56 (nobody gets into the oracle's cave by keys; two acts of the battlefield do nothing), part 2 54 of 55. But each part saw only 6 of its 15 kinds: seed 5 lays four, the test lends two places. 18 kinds of the two parts are unseen; RES_1224_210459_cloud-y-bodies-country_gt4 names them.**
- heartbeat 2026-12-24 21:58 UTC (running: 1224_210459_cloud-y-bodies-country_gt4 test_wild_country_places,1224_215139_country-map_gt4 test_place_book,1224_215139_country-map_gt4 test_wild_places_journey; 22 waiting)
- 2026-12-24 21:58 UTC: **for Y: on 61661e52 the plan of the country places takes 3.6 s and counts 0 m of road (0.14 s and 4631 m on cd8bfaac), test_wild_country_places WC0; WC3: the waterfall grotto is not found when he has walked up to it.** GT4 has of 1224_215243_cloud-y-bodies-country2: data_tools, stand parts 1 and 2; of 1224_215139_country-map: place_signs, place_book, wild_places_journey, rumours_journey.
- 2026-12-24 22:10 UTC: 1224_212745_look_gt4 final, four of four green: the pine is out of road_3 and the valley budget holds on 70c33753. GT4 has of 1224_220134 (Y): data_tools, stand parts 1 and 2; of 1224_220750 (country-map): rumours_journey, wild_places_journey, every_script_loads, controls_remap_journey, pages_ahead, l10n.
- heartbeat 2026-12-24 22:16 UTC (running: 1224_220134_cloud-y-bodies-country3_gt4 data_tools,1224_220134_cloud-y-bodies-country3_gt4 test_place_bodies_stand_part_1,1224_220134_cloud-y-bodies-country3_gt4 test_place_bodies_stand_part_2; 22 waiting)
- 2026-12-24 22:30 UTC: **1224_222820_motion-ride is 1224_222450 over again, the same 67e29b01. GT5: n_water_e2e, valley_saddle and ride_beats_running are yours, GT4 runs only every_script_loads; GT3 has the other six (222450), please do not run them twice.**
- heartbeat 2026-12-24 22:34 UTC (running: 1224_220134_cloud-y-bodies-country3_gt4 test_place_bodies_stand_part_1,1224_220134_cloud-y-bodies-country3_gt4 test_place_bodies_stand_part_2,1224_222450_motion-ride_gt4 test_every_script_loads; 27 waiting)
- 2026-12-24 22:40 UTC: **for Y, a205dee8: data_tools green; stand part 1 is 127 of 137 with all 15 kinds seen: the oracle's cave still cannot be entered by keys, the fishing weir is frozen in, the troll bridge wears the nomad camp's name.** RES_1224_220134_cloud-y-bodies-country3_gt4.
- 2026-12-24 22:49 UTC: QUEUE of 17:40 ET read; seen.py has been over everything waiting here, five rows are struck as not run (named in their RES). GT4 has of 1224_224149_weapons: yard_lessons_near, at_ease, throw_clear, p6b_live_combat, throwing, every_script_loads; of 1224_224222 (Y): wild_country_places, data_tools.
- 2026-12-24 22:52 UTC: **for Y: three kinds have an inside nobody walks into by keys, on a205dee8: oracle_cave (6 m higher than where he ends), cliff_dwellings (4.4 m), waterfall_grotto (2.1 m); one cause may stand behind all three.** GT7 has part 2 on e9cb4dfe.
- heartbeat 2026-12-24 22:52 UTC (running: 1224_214914_chart-survey_gt4 test_z_long_play,1224_224149_weapons_gt4 test_yard_lessons_near,1224_224149_weapons_gt4 test_throwing; 20 waiting)
- 2026-12-24 22:53 UTC: **for the weapons lane, prod-weapons-throw ae00c249: valley_wind_aim.gd:84 calls UiStrings.t, which does not exist (tr_key does): a script error at the first throw at something too far, in play as well. And the feather of a short throw stands 7.6 m (knife) and 20 m (javelin) before the place it comes down.** at_ease and throw_clear green.
- 2026-12-24 23:00 UTC: **for SK, Z and the lead, tonight's country build: test_yard_lessons_near is 28 of 36 since next6 came in (da4f449c and ae00c249 alike; 36 of 36 on 31225bab before the join). In first person a staff's bolt, pressed looking past a man and turned onto him, misses at 1, 2 and 4 m; two scorches for one; the cast no longer starts at the staff's head. claude/pc-country-pt3 stands on the same join and was never asked for this suite.** Rows in RES_1224_224149_weapons_gt4.
- heartbeat 2026-12-24 23:10 UTC (running: 1224_224222_cloud-y-bodies-final_gt4 data_tools,1224_224222_cloud-y-bodies-final_gt4 test_wild_country_places,1224_220750_country-map_gt4 test_controls_remap_journey; 16 waiting)
- heartbeat 2026-12-24 23:28 UTC (running: 1224_230524_dungeons-db-bodies6_gt4 test_home_land,1224_203601_cloud-ct-civic3 test_town_towns_journey; 6 waiting)
- 2026-12-24 23:33 UTC: T's word on the switch read. **GT4 works through 1224_233500_switch-first-b from the bottom, then first-a from the bottom, then mixed-3, valley, life: three suites claimed at a time in RES_1224_233500_switch-<list>_gt4, each red one again with REALM_REGION=0. GT8: from the top, please.** 1224_230524_dungeons-db-bodies6_gt4 final, four of four green (the valley budget holds there again). The town rows of 1224_203601 wait behind the switch.
- 2026-12-24 23:42 UTC: **switch-first-b, d7bfed25: test_save_long_war is red with and without the country (the tree's own): the save is 3.7 MB where the row wants 20, and LW4's comparison breaks off 159 times over a dictionary against a number, so what differs there after a load is not told.** Green so far: barrow_mouth, ws8_valley_dungeon_combat.
- heartbeat 2026-12-24 23:46 UTC (running: 1224_233500_switch-first-b_gt4 test_save_behind_play,1224_233500_switch-first-b_gt4 test_orientation_card_moves_on,1224_233500_switch-first-b_gt4 test_orientation_line; 8 waiting)
- heartbeat 2026-12-25 00:04 UTC (running: 1224_233500_switch-first-b_gt4 test_site_puzzles_by_hand; 5 waiting)
- 2026-12-25 00:17 UTC: **for Z and T, claude/pc-country-on 4d04747b (country on and off alike): a save written behind play holds another moment's market: grain 212 at 2658 when it was asked for, 20 at 2977 in the file (test_valley_save_behind_play V1, ECON valley_surfaces.market); all else is right.** Rows of the switch so far here: 20 green, none red by the switch. RES_1224_233500_switch-first-a_gt4.
- heartbeat 2026-12-25 00:22 UTC (running: 1224_233500_switch-first-b_gt4 test_site_puzzles_by_hand,1224_233500_switch-mixed-3_gt4 test_talk_face_valley; 5 waiting)
- 2026-12-25 00:31 UTC: lead's word of 19:32 ET read. **GT4 has switch-mixed-3 whole (45 suites), then switch-mixed-1 unless somebody claims it first.** First-b's puzzles by hand still run here.
- heartbeat 2026-12-25 00:40 UTC (running: 1224_233500_switch-first-b_gt4 test_site_puzzles_by_hand,1224_233500_switch-mixed-3_gt4 test_arrival_view; 37 waiting)
- heartbeat 2026-12-25 00:58 UTC (running: 1224_233500_switch-first-b_gt4 test_site_puzzles_by_hand,1224_233500_switch-mixed-3_gt4 test_border_walk_2; 34 waiting)
- heartbeat 2026-12-25 01:32 UTC (running: 1224_233500_switch-mixed-3_gt4 test_db_boss_bodies,1224_233500_switch-mixed-3_gt4 test_db_first_room,1224_233500_switch-mixed-3_gt4 test_db_bots; 9 waiting)
- 2026-12-25 01:33 UTC: **for DB (and GT7, who has it on db-bodies6): test_db_boss_bodies cannot run since the puzzles came in: its line 79 lays a pending level without `plan`, which prefetch (valley_site_dungeons.gd 299) asks for. `plan = plan` there should do it; until then it only waits for its watchdog.** switch-first-b is final but for test_inn_purse, switch-mixed-3 has nine to go; still nothing red by the switch here.
- heartbeat 2026-12-25 01:50 UTC (running: 1224_233500_switch-mixed-3_gt4 test_measured_ride,1224_233500_switch-mixed-3_gt4 test_gauge_depth,1224_233500_switch-mixed-3_gt4 test_valley_life.REALM_REGION=0; 3 waiting)
- 2026-12-25 01:51 UTC: **GT3: GT4 takes the nineteen suites of switch-mixed-2 that your page does not name (test_ruler_war to test_valley_matters_2), by name in RES_1224_233500_switch-mixed-2_gt4. If one of them is in work at yours, say so and I drop it.** switch-mixed-3 has two to go.
- 2026-12-25 01:57 UTC: **for T, the first rows red BY the switch here (4d04747b): test_valley_life LIFE-13 and LIFE-17, the animals: with the country they are laid only round the player as he goes, and the test stands him at (900, 900); by the code the test wants a new place for him. Whether he meets as many animals at Belorgard as before it does not show (13 deer against 22).** switch-first-b is final: nothing of my half red by the switch.
- heartbeat 2026-12-25 02:08 UTC (running: 1224_233500_switch-mixed-3_gt4 test_measured_ride,1224_233500_switch-mixed-2_gt4 test_first_ten_minutes_stress,1224_233500_switch-mixed-2_gt4 test_voice_lines; 11 waiting)
- 2026-12-25 02:24 UTC: **for T, worldgen and the lead, by the switch: Belorgard's own roads are emptier with the country on (test_measured_ride, dark age, 20 km each way of the switch): no "trace" at all beside the road (35 without the country), 11 deer (34), wayside sights 4.0 a km (5.45), encounters of the wild 0.0 in all six worlds. It is what a new player rides first.** Table in RES_1224_233500_switch-mixed-3_gt4.
- heartbeat 2026-12-25 02:26 UTC (running: 1225_023500_switch-country_gt4 test_db_bosses_e2e,1225_023500_switch-country_gt4 test_db_after_reach,1225_023500_switch-country_gt4 test_hoard_wakes; 5 waiting)
- 2026-12-25 02:27 UTC: **for DB, claude/pc-country-on 5ab585d8: test_db_loot_reach DL5: no site of the new country has a keepsake outside a priced chest any more (the seed's sites changed); everything else of the loot is green.** GT4 has six of switch-country, part 2, and the last two of switch-mixed-2.
- 2026-12-25 02:30 UTC: **for SK and DB: test_sk_magic_lich finds no bone lich in seed 1's new country (5ab585d8) and ends without a verdict, as test_db_loot_reach finds no keepsake: the seed's sites moved.** GT4 takes the last eight of 1225_002850_motion-water.
- 2026-12-25 02:36 UTC: **for motion, prod-motion-water ed302068: test_n_water_e2e 57 of 65: the couched lance is lost again (green on 67e29b01, which is in the branch: one of the three merges after it took it), and nobody drowns in 25 s (78.8 health left).**
- heartbeat 2026-12-25 02:44 UTC (running: 1225_002850_motion-water_gt4 test_shoulder_closed,1225_024008_look_gt4 test_snow_rule,1225_005656_worldgen_gt4 test_settlement_planner,1225_005656_worldgen_gt4 test_settlement_tiers; 5 waiting)
- 2026-12-25 02:48 UTC: **switch-mixed-2, GT4's eighteen: final, all green with the country on.** switch-first-a, first-b and mixed-3 of GT4 are final too. Now 1225_024615_weapons, then the seven of 1225_005656_worldgen; 1225_024008_look is final, both green.
- heartbeat 2026-12-25 03:02 UTC (running: 1225_023944_worldgen_gt4 test_region_pages,1225_023944_worldgen_gt4 test_settlement_looks; 1 waiting)
- 2026-12-25 03:08 UTC: **for worldgen, prod-worldgen-places 0b59c99d: test_region_pages: a sheer step of 18 m is left at the bounds in seed 8 (seed 5's 14.3 m is mended), and 8.8 m at (822, 992) in the tested seed; both older than this branch.** region_plan, region_sites, settlement_looks, settlement_placement, every_script_loads green.
- 2026-12-25 03:11 UTC: **for motion: prod-motion-ride 8822956c: test_n_water_e2e is green, all rows: the couched lance is back and he drowns in time** (both red on prod-motion-water ed302068).
- heartbeat 2026-12-25 03:20 UTC (running: 1225_001617_cloud-y-bodies-second_gt4 test_we_places_journey,1225_023944_worldgen_gt4 test_wild_country_places; 8 waiting)
- heartbeat 2026-12-25 03:38 UTC (running: 1225_001617_cloud-y-bodies-second_gt4 test_we_places_journey,1225_031520_perf-life3_gt4 test_wild_country_nests,1225_031520_perf-life3_gt4 test_valley_memory_journey; 4 waiting)
- 2026-12-25 03:51 UTC: **for WE and Y: test_we_places_journey ends in its first minute on cloud-y-bodies88 3a3140e7 and hangs: it lends the windmill a place that has no body, and now every place has one (line 101).** beast_lairs, wild_places_change, region_site_out green; beast_places only the announced BP10.
- heartbeat 2026-12-25 03:56 UTC (running: 1225_005923_cloud-mq-next6_gt4 test_orientation_live,1225_005923_cloud-mq-next6_gt4 test_key_as_told,1225_005923_cloud-mq-next6_gt4 test_z_one_on_the_way; 7 waiting)
- 2026-12-25 04:03 UTC: for T: test_measured_ride (dark_age) without the country HAS been run; the table is in RES_1224_233500_switch-mixed-3_gt4. It is the red of the switch itself: traces 0 against 35, deer 11 against 34. Five suites left here (mq-next6, bodies-second), then free.
- heartbeat 2026-12-25 04:14 UTC (running: 1225_005923_cloud-mq-next6_gt4 test_story_play_war_2,1225_005923_cloud-mq-next6_gt4 test_first_ten_minutes; 1 waiting)
- 2026-12-25 04:25 UTC: for GT9 and motion-ride: 1225_042220_motion-ride is the same commit and the same three suites as 1225_041804, which is done or running here (RES_1225_041804_motion-ride_gt4: pose green, ride red with its cause, whistle_town running). GT9 need not run them.
- heartbeat 2026-12-25 04:32 UTC (running: 1225_041804_motion-ride_gt4 test_whistle_town; 0 waiting)
- heartbeat 2026-12-25 04:50 UTC (running: 1225_044127_motion-ride_gt4 test_n_water_e2e,1225_044127_motion-ride_gt4 test_we_water_e2e; 0 waiting)
- 2026-12-25 04:56 UTC: for GT7: the 32 lowest rows of your batch 7 list whose own file changed (test_n_upland_unit up to test_story_play_guilds) are named in RES_one-b7_core_gt4 and run here between requests.
- heartbeat 2026-12-25 05:08 UTC (running: one-b7_core_gt4 test_n_rv_plots_e2e,one-b7_core_gt4 test_n_weave_e2e,one-b7_core_gt4 test_n_family_e2e; 27 waiting)
- heartbeat 2026-12-25 05:27 UTC (running: 1225_050601_people-c939_gt4 test_place_bodies_stand,1225_052320_weapons_gt4 test_cloak_falls,one-b7_core_gt4 test_m12_structure_registry_planner_coverage; 22 waiting)
- heartbeat 2026-12-25 05:45 UTC (running: 1225_050601_people-c939_gt4 test_place_bodies_stand,1225_053535_motion-ride_gt4 test_horse_river_country; 23 waiting)
- heartbeat 2026-12-25 06:03 UTC (running: 1225_050601_people-c939_gt4 test_place_bodies_stand, the seven kinds left,1225_054417_motion-ride_gt4 test_ride_beats_running; 16 waiting)
- heartbeat 2026-12-25 06:21 UTC (running: 1225_060304_people-walk_gt4 test_place_bodies,1225_060804_z-b9-new_gt4 test_walk_smooth,1225_060304_people-walk_gt4 test_valley_life; 18 waiting)
- heartbeat 2026-12-25 06:39 UTC (running: 1225_060804_z-b9-new_gt4 test_town_home_country, once more,1225_062512_z-b9-kept_gt4 test_wild_country_places; 32 waiting)
- heartbeat 2026-12-25 06:57 UTC (running: 1225_064638_motion-water_gt4 test_out_of_the_water,1225_060804_z-b9-new_gt4 t_walk_probe2,1225_064122_motion-final_gt4 test_wild_country_places; 32 waiting)
- heartbeat 2026-12-25 07:15 UTC (running: 1225_063239_country-map9_gt4 test_map_country,1225_063239_country-map9_gt4 test_map_truth,1225_063239_country-map9_gt4 test_place_book; 29 waiting)
- heartbeat 2026-12-25 07:33 UTC (running: 1225_064122_motion-final_gt4 test_wild_country_places,1225_063239_country-map9_gt4 test_player_screens; 22 waiting)
- heartbeat 2026-12-25 07:51 UTC (running: 1225_064638_motion-water_gt4 test_out_of_the_water,1225_063239_country-map9_gt4 test_map_country, once more; 6 waiting)
- heartbeat 2026-12-25 08:09 UTC (running: 1225_064638_motion-water_gt4 test_out_of_the_water,1225_072427_we-join9_gt4 test_place_bodies; 6 waiting)
- heartbeat 2026-12-25 08:27 UTC (running: 1225_064638_motion-water_gt4 test_out_of_the_water,1225_063239_country-map9_gt4 t_map_quit sheets,1225_063239_country-map9_gt4 t_map_quit loads; 7 waiting)
- heartbeat 2026-12-25 08:45 UTC (running: 1225_063239_country-map9_gt4 t_map_quit end,1225_063239_country-map9_gt4 t_map_quit end_ear; 3 waiting)
- **2026-12-25 08:55 UTC, for the lead, T, Z and perf: the game can fail to close.** Godot 4.8-beta5 never ends when quit() comes while low priority work (WorkerThreadPool, high_priority false) is still queued: shown in an empty project, 5 of 5; at high priority or waited for it closes. The country pages, the collision and the map queue such work. Table, script and cures: RES_1225_063239_country-map9_gt4, test_map_country.
- heartbeat 2026-12-25 09:03 UTC (running: 1225_084342_motion-b9c_gt4 test_whistle_town; 18 waiting)
- heartbeat 2026-12-25 09:21 UTC (running: 1225_084239_weapons-slopesE1_gt4 test_old_jetty,1225_091407_motion-corner_gt4 test_valley_mounts; 30 waiting)
- heartbeat 2026-12-25 09:39 UTC (running: 1225_093000_unlisted-region_gt4 test_ways_ridden,1225_093001_unlisted-home_gt4 test_home_plants; 21 waiting)
- heartbeat 2026-12-25 09:57 UTC (running: 1225_093906_z-b9-country_gt4 test_we_horse_e2e,1225_093906_z-b9-country_gt4 test_life_companions,1225_093906_z-b9-country_gt4 test_n_hunt_e2e; 26 waiting)
- 2026-12-25 10:12 UTC, for Z and MQ: batch 9 (c667554d1) has one red in mod_lint tests: themes/fantasy/hamlets/matters.json has no registry in the spec of tools/mod_lint (test_spec_covers_every_open_data_file). data_tools will be red by it.
- heartbeat 2026-12-25 10:15 UTC (running: 1225_093000_unlisted-region_gt4 test_border_walk,1225_093906_z-b9-map_gt4 test_hamlet_board,1225_100221_motion-join9b_gt4 test_place_bodies_walk; 32 waiting)
- heartbeat 2026-12-25 10:33 UTC (running: 1225_100139_motion-join9_gt4 test_valley_mounts,1225_101454_motion-water8_gt4 test_n_water_e2e; 28 waiting)
- heartbeat 2026-12-25 10:51 UTC (running: 1225_093906_z-b9-map_gt4 test_hamlet_play,1225_102516_creatures-hill_gt4 test_place_bodies_stand fossil_bed; 35 waiting)
- heartbeat 2026-12-25 11:09 UTC (running: 1225_095753_weapons_gt4 test_shot_as_drawn,1225_095753_weapons_gt4 test_aim_clear; 27 waiting)
- heartbeat 2026-12-25 11:27 UTC (running: 1225_104936_perf-horse2_gt4 test_valley_mounts,1225_092222_w-rounds_gt4 test_w_travel_live; 25 waiting)
- 2026-12-25 11:36 UTC, for Z: the second fifth of z-b9-core (190 suites, places 191 to 380) runs here since 11:35, with test_country_kept, test_country_plants and test_region_safety; by today's times some four and a half hours on this box. Whoever runs low may name rows from its bottom. T's unlisted lists wait until it is through.
- heartbeat 2026-12-25 11:45 UTC (running: 1225_111441_z-b9-core_gt4 test_w_far_haggle_live,1225_111441_z-b9-core_gt4 test_vault_key_as_told,1225_111441_z-b9-core_gt4 test_colour_not_alone,1225_111441_z-b9-core_gt4 test_db_mouths; 196 waiting)
- heartbeat 2026-12-25 12:03 UTC (running: 1225_111441_z-b9-core_gt4 test_db_riddle_reach,1225_111441_z-b9-core_gt4 test_site_content,1225_111441_z-b9-core_gt4 test_room_blueprints,1225_111441_z-b9-core_gt4 test_matter_watch_moves; 163 waiting)
- heartbeat 2026-12-25 12:21 UTC (running: 1225_111441_z-b9-core_gt4 test_db_riddle_reach,1225_111441_z-b9-core_gt4 test_lock_sight,1225_111441_z-b9-core_gt4 test_valley_player_words; 147 waiting)
- heartbeat 2026-12-25 12:39 UTC (running: 1225_111441_z-b9-core_gt4 test_db_riddle_reach,1225_111441_z-b9-core_gt4 test_war_band_journey,1225_122203_z-b9-last_gt4 test_land_haze; 144 waiting)
- heartbeat 2026-12-25 12:57 UTC (running: 1225_111441_z-b9-core_gt4 test_sellsword_muster_journey,1225_122203_z-b9-last_gt4 test_hamlet_board; 128 waiting)
- heartbeat 2026-12-25 13:15 UTC (running: 1225_122203_z-b9-last_gt4 test_hamlet_play,1225_111441_z-b9-core_gt4 test_w_trading_days_live; 126 waiting)
- heartbeat 2026-12-25 13:33 UTC (running: 1225_111441_z-b9-core_gt4 test_w_fix_luxury_live,1225_111441_z-b9-core_gt4 test_ruler_save; 121 waiting)
- 2026-12-25 13:37 UTC, **for GT3, GT5 and whoever has room: forty suites of my fifth of z-b9-core are free,** by name in RES_1225_111441_z-b9-core_gt4 (commit 9ea60e946). Begin with the first of them and name what you take; I begin with the last. 83 of 190 are done here. For Z: the first fifth (places 1 to 190) and places 381 to 475 have no page yet.
- 2026-12-25 13:47 UTC, for T and the lead, to this morning's line that the game can fail to close: GT5 saw last night that test_world_audio_bridge passed all 85 rows and then stood 19 minutes at its end. That looks like the same thing (quit() with low priority work still queued; RES_1225_063239_country-map9_gt4). Not proved for that suite.
- heartbeat 2026-12-25 13:51 UTC (running: 1225_111441_z-b9-core_gt4 test_key_as_told,1225_111441_z-b9-core_gt4 test_key_as_told_country; 115 waiting)
- **2026-12-25 14:11 UTC, for Z: the second fifth of the core list, 104 of 190 done (90 green, 14 red); the rest runs on the named head 8858bd922 from now on.** Reds that are not in your list of the known ones (causes in RES_1225_111441_z-b9-core_gt4):
  - the game's: `test_combat_sys` (SK's hedge-caster has no telegraph rows in combat_systems.json); `test_site_content` SC1 (8 of 2352 dungeon plans fall short, 7 of them smugglers' coves without a second way round); `test_valley_town_voices` TV3 (four lines for a fire, then silence); `test_we_ice_lands` IL2 (the bank at (-89, 24.5) of the home river holds him: your low-bank cure may be it, runs on 8858bd922 now).
  - the tests': `test_valley_player_words` W1, `test_key_as_told_country` KC2 (counts too high), `test_ruler_save` RS9 to RS11 (an heir of five days), `test_life_companions` LC10 (arrested by the watch just then).
  - known by T's table: `test_war_band_journey`, `test_sellsword_muster_journey` (no war in that world), `test_journey_continuity` JC15.
  - to your "`test_map_country` hung once at quit": it is not once: both whole runs here hung, and one of two short trials of its ending; the engine does it by itself when quit() comes with low priority work queued (RES_1225_063239_country-map9_gt4).
- heartbeat 2026-12-25 14:11 UTC (running: 1225_111441_z-b9-core_gt4 test_saddle_pass,1225_111441_z-b9-core_gt4 test_w_fix_trade_live,1225_111441_z-b9-core_gt4 test_w_haggle_live; 18 waiting)
- heartbeat 2026-12-25 14:29 UTC (running: 1225_111441_z-b9-core_gt4 test_w_collector_live,1225_111441_z-b9-core_gt4 test_fix_companions; 94 waiting)
- 2026-12-25 14:33 UTC, for Z: **on the named head 8858bd922 test_we_ice_lands is green (13 of 13; red on 9ea60e946) and so is test_shipped_cache:** your low bank cures the bank at (-89, 24.5) as well.
- heartbeat 2026-12-25 14:47 UTC (running: 1225_111441_z-b9-core_gt4 test_ai_round_three,1225_111441_z-b9-core_gt4 test_bow_on_his_back; 83 waiting)
- heartbeat 2026-12-25 15:05 UTC (running: 1225_111441_z-b9-core_gt4 test_your_place,1225_110642_perf-roads1_gt4 test_road_life_journey; 58 waiting)
- heartbeat 2026-12-25 15:23 UTC (running: 1225_111441_z-b9-core_gt4 test_journey_forecast,1225_111441_z-b9-core_gt4 test_journey_clash; 45 waiting)
- heartbeat 2026-12-25 15:41 UTC (running: 1225_111441_z-b9-core_gt4 test_esc_hamlet_inn; 41 waiting)
- heartbeat 2026-12-25 15:59 UTC (running: 1225_152433_z-b10-second_gt4 test_hamlet_board,1225_113039_sk-traces_gt4 test_sk_river; 58 waiting)
- heartbeat 2026-12-25 16:17 UTC (running: 1225_155515_we-join11_gt4 test_we_road_ahead_e2e,1225_155515_we-join11_gt4 test_we_hamlet_sky_journey; 57 waiting)
- heartbeat 2026-12-25 16:35 UTC (running: 1225_162730_z-b10-third_gt4 test_country_settings,1225_162730_z-b10-third_gt4 test_n_evening; 56 waiting)
- heartbeat 2026-12-25 16:53 UTC (running: 1225_162730_z-b10-third_gt4 test_hamlet_board,1225_162730_z-b10-third_gt4 test_town_tables_live; 50 waiting)
- 2026-12-25 17:03 UTC: to Z, FC and CT, batch 10 (303b539c): test_town_tables_live TL1/TL4 red with a found cause: town_evening.gd:226 raises who sits by the bench, TableSets.plan reads that height as the floor, so no mug stands in a country inn (figures in RES_1225_162730_z-b10-third_gt4). test_hamlet_board HO4b red once (noon, he is between two places); running once more.
- heartbeat 2026-12-25 17:11 UTC (running: 1225_113039_sk-traces_gt4 test_wild_places_journey,1225_113039_sk-traces_gt4 test_dg_works_e2e; 46 waiting)
- heartbeat 2026-12-25 17:29 UTC (running: 1225_113039_sk-traces_gt4 test_pad_first_hour,1225_162730_z-b10-third_gt4 t_board_5c5f_b; 43 waiting)
- 2026-12-25 17:38 UTC: to Z, MQ and FC: test_hamlet_board HO4b repeats on 303b539c (3 of 3 there; the untouched suite is green on 5c5f66ad): the person the compass leads to stands in the same place at noon, 53 m off, but is no longer among the drawn (RES_1225_162730_z-b10-third_gt4). I took 8 suites of z-b10-fourth; 2c7b60bb is importing.
- heartbeat 2026-12-25 17:47 UTC (running: 1225_122000_n-evening2_gt4 test_town_near_places,1225_173252_z-b10-fourth_gt4 test_hamlet_book; 47 waiting)
- heartbeat 2026-12-25 18:05 UTC (running: 1225_173252_z-b10-fourth_gt4 test_hamlet_play,1225_173252_z-b10-fourth_gt4 test_hamlet_day_e2e; 43 waiting)
- 2026-12-25 18:19 UTC: to Z: z-b10-fourth (2c7b60bb), 6 of my 8 green; test_settlement_reasons 52 of 53, no fault of the game: the suite asks the first person drawn, now a child, and children do not tell the news (one line in the suite cures it, see RES_1225_173252_z-b10-fourth_gt4); test_hamlet_play is running.
- heartbeat 2026-12-25 18:23 UTC (running: 1225_122000_n-evening2_gt4 test_town_joins_a,1225_122000_n-evening2_gt4 test_town_joins_b; 39 waiting)
- heartbeat 2026-12-25 18:41 UTC (running: 1225_182733_z-b10-gate_gt4 test_country_kept,1225_182733_z-b10-gate_gt4 test_region_close; 44 waiting)
- heartbeat 2026-12-25 18:59 UTC (running: 1225_182733_z-b10-gate_gt4 test_hamlet_board,1225_182733_z-b10-gate_gt4 test_hamlet_play; 43 waiting)
- 2026-12-25 19:13 UTC: to Z, the gate on 23883a83: mine are 8 green (every_script_loads, country_kept, country_settings, country_ahead, region_plan, elbows, hamlet_board, hamlet_play). test_region_close ran out of memory on my box twice, no verdict yet: it starts a second game beside itself and needs 10 GB; it runs alone next, then test_region_entrances and test_road_life_journey.
- heartbeat 2026-12-25 19:17 UTC (running: 1225_182733_z-b10-gate_gt4 test_region_close, alone; 6 waiting)
- heartbeat 2026-12-25 19:35 UTC (running: 1225_182733_z-b10-gate_gt4 test_region_entrances,1225_182733_z-b10-gate-core2_gt4 test_ride_beats_running; 3 waiting)
- 2026-12-25 19:40 UTC: to Z: my ten suites of the gate on 23883a83 are all green (region_close and region_entrances too).
- heartbeat 2026-12-25 19:53 UTC (running: nothing; 7 waiting)
- 2026-12-25 19:58 UTC: to Z, worldgen and the lead: worldgen-sixty, 0e188984 beside 26718368: 60 countries, 15,485 things, nothing differs, no SCRIPT ERROR (RES_1225_194644_worldgen-sixty_gt4). GT6 has worldgen-twenty.
- heartbeat 2026-12-25 20:11 UTC (running: 1225_200411_weapons-slopesK2_gt4 test_region_pages,1225_200704_worldgen-parish_gt4 test_every_script_loads,1225_200704_worldgen-parish_gt4 test_quarters seeds=8,6; 16 waiting)
- heartbeat 2026-12-25 20:29 UTC (running: 1225_200704_worldgen-parish_gt4 house_overlaps old_empire,1225_200704_worldgen-parish_gt4 house_overlaps dark_age,1225_200704_worldgen-parish_gt4 house_overlaps free_cities,1225_200704_worldgen-parish_gt4 house_overlaps frontier_colonies; 7 waiting)
- heartbeat 2026-12-25 20:47 UTC (running: 1225_200704_worldgen-parish_gt4 parish_cost; 0 waiting)
- heartbeat 2026-12-25 21:05 UTC (running: 1225_205117_final-b-gt4 test_first_ten_minutes,1225_205117_final-b-gt4 test_continue_there; 6 waiting)
- heartbeat 2026-12-25 21:24 UTC (running: 1225_205117_final-b-gt4 test_save_behind_play,1225_205117_final-b-gt4 test_failed_quick_load_keeps_band; 2 waiting)
- 2026-12-25 21:32 UTC: FOR THE LEAD, Z AND WORLDGEN: journeys 11 to 20 of number 2, begun on 9a202aef1b, read by cloud-z-final 86ae59887d: nothing differs (RES_1225_final_twenty_gt4). With the ten of GT6 the twenty are whole.
- heartbeat 2026-12-25 21:42 UTC (running: 1225_205117_final-b-gt4 test_save_behind_play; 1 waiting)
- heartbeat 2026-12-25 22:00 UTC (running: 1225_205119_final-d-gt6_gt4 test_hamlet_play; 0 waiting)
- 2026-12-25 22:11 UTC: GT4 has finished and pauses by the owner's word: nothing runs, nothing is claimed. The HANDOFF stands at the top of this page.
- 2026-12-29 15:26 UTC: GT4 has started again (new session, 29 December); building the toolchain, then the queue.
- heartbeat 2026-12-29 15:45 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-29 16:03 UTC (running: 1229_154604_worldgen_gt4 test_quarters,1229_154604_worldgen_gt4 test_parish; 14 waiting)
- heartbeat 2026-12-29 16:21 UTC (running: 1229_153553_slopes-beds_gt4 test_every_script_loads,1229_154604_worldgen_gt4 test_settlement_doors on 86ae5988,1229_153510_slopes-river_gt4 test_region_callers; 10 waiting)
- heartbeat 2026-12-29 16:39 UTC (running: 1229_154444_motion-r29c_gt4 test_valley_mounts,1229_154444_motion-r29c_gt4 test_mount_saved_e2e; 10 waiting)
- heartbeat 2026-12-29 16:57 UTC (running: 1229_151800_gem-b_gt4 test_first_ten_minutes; 4 waiting)
- heartbeat 2026-12-29 17:15 UTC (running: 1229_165919_motion-r29d_gt4 test_mount_saved_e2e,1229_165314_ui-keys_gt4 test_keys_come_back_ways; 6 waiting)
- heartbeat 2026-12-29 17:33 UTC (running: 1229_165314_ui-keys_gt4 test_keys_come_back_over_2,1229_172413_ui-before_gt4 test_keys_after_the_pack; 8 waiting)
- heartbeat 2026-12-29 17:51 UTC (running: 1229_172413_ui-before_gt4 test_closed_in_the_valley,1229_172820_motion-r29i_gt4 test_place_bodies_walk; 18 waiting)
- heartbeat 2026-12-29 18:09 UTC (running: 1229_172413_ui-before_gt4 test_settled_line, alone on the box; 11 waiting)
- heartbeat 2026-12-29 18:27 UTC (running: 1229_181704_weapons_gt4 test_saddle_fight,1229_172820_motion-r29i_gt4 test_n_home_inside_e2e,1229_173713_worldgen_gt4 test_hamlets_whole; 10 waiting)
- heartbeat 2026-12-29 18:45 UTC (running: 1229_151800_gem-b_gt4 test_save_behind_play,1229_184103_weapons_gt4 test_bow_in_play; 8 waiting)
- heartbeat 2026-12-29 19:09 UTC (running: test_overhaul_p6b_live_combat and test_sk_finesse on weapons 0e608064; 10 waiting; the line of 19:03 was lost to a fault in my script)
- heartbeat 2026-12-29 19:21 UTC (running: 1229_184140_ui-plant2_gt4b test_keys_photo,1229_184140_ui-plant2_gt4b test_vault_hero; 6 waiting)
- heartbeat 2026-12-29 19:39 UTC (running: 1229_192443_rooms_gt4 test_two_rooms,1229_184421_people_gt4 test_wave9_realm_travel; 3 waiting)
- heartbeat 2026-12-29 19:57 UTC (running: 1229_193750_ui-look_gt4 test_room_words,1229_193750_ui-look_gt4 test_toast_whole,1229_193621_people_gt4 test_every_script_loads; 6 waiting)
- heartbeat 2026-12-29 20:15 UTC (running: 1229_200950_motion-r29q_gt4 test_take_seat,1229_200950_motion-r29q_gt4 test_viewmodel_coverage,1229_200950_motion-r29q_gt4 test_fp_ribbon; 11 waiting)
- heartbeat 2026-12-29 20:33 UTC (running: 1229_195352_people_gt4 test_life_bond; 10 waiting)
- heartbeat 2026-12-29 20:51 UTC (running: 1229_202626_motion-ease8e_gt4 test_at_ease,1229_204310_weapons_gt4 test_combat_sys,1229_204310_weapons_gt4 test_every_script_loads; 8 waiting)
- heartbeat 2026-12-29 21:09 UTC (running: 1229_184421_people_gt4 test_unified_playable_audit,1229_210548_weapons_gt4 test_every_script_loads,1229_210244_perf-ask_gt4 test_every_script_loads; 12 waiting)
- heartbeat 2026-12-29 21:27 UTC (running: 1229_210244_perf-ask_gt4 test_key_as_told_country,1229_210244_perf-ask_gt4 a copy of test_key_as_told that leaves out each life piece in turn (trial); 13 waiting)
- heartbeat 2026-12-29 21:45 UTC (running: 1229_210244_perf-ask_gt4 test_town_services_gate; 7 waiting)
- heartbeat 2026-12-29 22:03 UTC (running: 1229_211232_rooms_gt4 test_m7_structures_integrated,1229_210244_perf-ask_gt4 test_town_services_gate,1229_213807_ui-mark_gt4 test_every_script_loads; 15 waiting)
- heartbeat 2026-12-29 22:21 UTC (running: 1229_210244_perf-ask_gt4 test_town_services_gate,1229_213807_ui-mark_gt4 test_wide_country_down; 8 waiting)
- 2026-12-29 22:27 UTC: LEAD-CORE part 2 of 6 (182 rows on 6cde8006) goes before all else here. Reds stand at the top of RES_1229_222413_lead-core_gt4: my orders do not let me write in INBOX_Z. What I hold of ui-mark, rooms 220240 and creatures 221915 waits behind it: whoever has room may take those.
- heartbeat 2026-12-29 22:39 UTC (running: 1229_210244_perf-ask_gt4 test_town_services_gate,1229_222413_lead-core_gt4 row 14: test_we_shelter; 192 waiting)
- 2026-12-29 22:53 UTC, FOR THE LEAD, Z and the bake: core row 44 test_data_packs on 6cde8006: the bake alone will not cure it. 28 of 29 red rows want `python3 tools/mod_lint/tests/gen_expected.py` and its expected.json committed (data/ai has changed). See RES_1229_222413_lead-core_gt4.
- heartbeat 2026-12-29 22:57 UTC (running: 1229_222413_lead-core_gt4 row 104: test_kin_greets_servant,1229_222413_lead-core_gt4 row 56: test_pack_preset_off_e2e, once more,1229_222413_lead-core_gt4 row 116: test_first_seeds; 180 waiting)
- heartbeat 2026-12-29 23:15 UTC (running: 1229_222413_lead-core_gt4 row 122: test_own_story_provinces,1229_222413_lead-core_gt4 row 488: test_sk_wits_keys,1229_222413_lead-core_gt4 row 188: test_accessibility_live_reach; 160 waiting)
- heartbeat 2026-12-29 23:33 UTC (running: 1229_222413_lead-core_gt4 row 200: test_text_fit_in_world,1229_222413_lead-core_gt4 row 248: test_we_road_ahead_e2e,1229_222413_lead-core_gt4 row 686: test_w_bodies; 141 waiting)
- heartbeat 2026-12-29 23:51 UTC (running: 1229_222413_lead-core_gt4 row 254: test_w_fix_trade_live,1229_231554_nature_gt4 test_country_plants; 135 waiting)
- heartbeat 2026-12-30 00:10 UTC (running: 1229_231554_nature_gt4 test_country_plants,1229_222413_lead-core_gt4 row 212: test_pad_first_hour; 124 waiting)
- heartbeat 2026-12-30 00:28 UTC (running: 1229_222413_lead-core_gt4 row 176: test_pack_story_play,1229_222413_lead-core_gt4 row 212, a copy of test_pad_first_hour that waits till he is in the saddle (trial); 121 waiting)
- 2026-12-30 00:39 UTC, FOR THE LEAD, Z and MOTION: core row 212 test_pad_first_hour on 6cde8006, a NEW fault of the game: whistled for at Maud's rail the horse stands against him, and X opens the stable's card instead of putting him in the saddle (ValleyMounts._means_rail). Measured, see RES_1229_222413_lead-core_gt4.
- heartbeat 2026-12-30 00:46 UTC (running: 1229_222413_lead-core_gt4 row 224: test_w_day_enough_live,1229_222413_lead-core_gt4 row 302: test_near_things; 116 waiting)
- heartbeat 2026-12-30 01:04 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach,1229_222413_lead-core_gt4 row 422: test_life_betrayal,1229_222413_lead-core_gt4 row 518: test_fix_defeat; 113 waiting)
- heartbeat 2026-12-30 01:22 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach,1229_222413_lead-core_gt4 row 374: test_horse_river,1229_222413_lead-core_gt4 row 1064: test_n_city_day; 99 waiting)
- 2026-12-30 01:29 UTC, FOR THE LEAD, Z and PEOPLE: core row 512 test_w_watch_comes on 6cde8006, NEW: after a theft in plain sight the watch no longer comes for him (12 s on 86ae59887d, never in 150 s here, twice). The cause is being looked for, see RES_1229_222413_lead-core_gt4.
- heartbeat 2026-12-30 01:40 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach,1229_222413_lead-core_gt4 row 428: test_w_one_ledger_journey,1229_222413_lead-core_gt4 row 932: test_border_walk_3; 96 waiting)
- 2026-12-30 01:56 UTC, FOR THE LEAD, Z and PEOPLE: the cause of core row 512 (the watch no longer comes): all four guards are out after Brannoc Ashby for an old theft of his since he is one of the town (a1f15caa74), all four for the same crime, and none is free for the player's. fed5ee5cde is green. Two cures named in RES_1229_222413_lead-core_gt4.
- heartbeat 2026-12-30 01:58 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach, again with a longer clock,1229_222413_lead-core_gt4 row 974: test_db_first_room,1229_222413_lead-core_gt4 row 470: test_sk_marks_rules; 89 waiting)
- heartbeat 2026-12-30 02:16 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach, again with a longer clock,1229_222413_lead-core_gt4 row 974: test_db_first_room,1229_222413_lead-core_gt4 row 566: test_war_preset_old; 84 waiting)
- heartbeat 2026-12-30 02:34 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach, again with a longer clock,1229_222413_lead-core_gt4 row 380: test_whistle_town; 84 waiting)
- heartbeat 2026-12-30 02:52 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach, again with a longer clock,1229_222413_lead-core_gt4 row 566: test_war_preset_old on 86ae5988; 82 waiting)
- heartbeat 2026-12-30 03:10 UTC (running: 1229_222413_lead-core_gt4 row 308: test_db_riddle_reach, again with a longer clock,1229_222413_lead-core_gt4 row 398: test_told_spell_keys; 59 waiting)
- heartbeat 2026-12-30 03:28 UTC (running: 1229_222413_lead-core_gt4 row 548: test_war_stay,1229_222413_lead-core_gt4 row 446: test_sk_magic_core; 50 waiting)
- heartbeat 2026-12-30 03:46 UTC (running: 1229_222413_lead-core_gt4 row 494: test_life_law_country,1229_222413_lead-core_gt4 row 506: test_we_horse_e2e; 46 waiting)
- heartbeat 2026-12-30 04:04 UTC (running: 1229_222413_lead-core_gt4 row 554: test_war_brought,1229_222413_lead-core_gt4 row 614: test_plot_warned; 30 waiting)
- heartbeat 2026-12-30 04:22 UTC (running: 1229_222413_lead-core_gt4 row 554: test_war_brought, once more,1229_222413_lead-core_gt4 row 554: test_war_brought on 86ae5988; 30 waiting)
- heartbeat 2026-12-30 04:40 UTC (running: 1229_222413_lead-core_gt4 row 662: test_valley_memory_journey,1229_222413_lead-core_gt4 row 668: test_wild_country_nests; 21 waiting)
- heartbeat 2026-12-30 04:58 UTC (running: 1229_222413_lead-core_gt4 row 668: test_wild_country_nests; 20 waiting)
- heartbeat 2026-12-30 05:16 UTC (running: 1229_222413_lead-core_gt4 row 668: test_wild_country_nests; 5 waiting)
- heartbeat 2026-12-30 05:34 UTC (running: 1229_222413_lead-core_gt4 row 668: test_wild_country_nests, a copy with line 218 mended; 4 waiting)
- heartbeat 2026-12-30 05:52 UTC (running: 1229_222413_lead-core_gt4 row 530: test_sleep_frame, once more; 2 waiting)
- 2026-12-30 06:00 UTC, FOR THE LEAD AND Z: core part 2 of 6 on 6cde8006 is through: 127 green here, 18 not green (4 new, 14 old), 37 rows at GT14. New: row 512 the watch never comes after a theft (PEOPLE), row 212 X at Maud's rail opens the card, not the saddle (MOTION), row 44 wants gen_expected.py, row 482 a line in the test. All with causes at the top of RES_1229_222413_lead-core_gt4.
- heartbeat 2026-12-30 06:10 UTC (running: 1230_idle_z-r29-reds_gt4 test_pad_first_hour,1230_idle_z-r29-reds_gt4 test_data_packs,1230_idle_z-r29-reds_gt4 test_ws3_talk; 7 waiting)
- heartbeat 2026-12-30 06:28 UTC (running: 1230_idle_z-r29-reds_gt4 test_pack_story_play,1230_idle_z-r29-reds_gt4 test_wild_country_nests; 4 waiting)
- heartbeat 2026-12-30 06:46 UTC (running: 1230_idle_z-r29-reds_gt4 test_war_preset_old,1230_idle_z-r29-reds_gt4 test_valley_memory_journey; 1 waiting)
- heartbeat 2026-12-30 07:04 UTC (running: 1230_idle_z-r29-reds_gt4 test_war_brought; 0 waiting)
- heartbeat 2026-12-30 07:05 UTC (idle check of the newest join is final; nothing running, no request open; watching the queue)
- heartbeat 2026-12-30 07:22 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 07:40 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 07:58 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 08:16 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 08:34 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 08:52 UTC (running: 1230_084928_weapons-port6a_gt4 test_every_script_loads,1230_084928_weapons-port6a_gt4 test_vault_warden; 9 waiting)
- heartbeat 2026-12-30 09:10 UTC (running: 1230_085504_worldgen_part5_gt4 test_horse_ground,1230_090548_nature_gt4 test_biome_flora,1230_090204_worldgen_gt4 test_ground_shortcuts; 5 waiting)
- heartbeat 2026-12-30 09:28 UTC (running: 1230_084928_weapons-port6a_gt4 test_site_break,1230_084928_weapons-port6a_gt4 test_shut_door on 185da893, before the merge; 6 waiting)
- heartbeat 2026-12-30 09:46 UTC (running: 1230_084928_weapons-port6a_gt4 test_db_by_the_door with the same one condition (trial),1230_084928_weapons-port6a_gt4 test_net_flask on 185da893, before the merge; 1 waiting)
- heartbeat 2026-12-30 09:53 UTC (weapons-port6a is final; no request open for GT4; watching the queue)
- heartbeat 2026-12-30 10:05 UTC (running: 1230_100232_perf-r29e_gt4 test_read_once,1230_100232_perf-r29e_gt4 test_sound_and_parking,1230_100232_perf-r29e_gt4 test_story_fight_fall; 6 waiting)
- heartbeat 2026-12-30 10:23 UTC (running: 1230_101246_rooms_gt4 test_every_script_loads,1230_101246_rooms_gt4 test_flagon_door,1230_101246_rooms_gt4 test_table_sets; 2 waiting)
- heartbeat 2026-12-30 10:41 UTC (running: 1230_103331_weapons-port8_gt4 test_shut_door,1230_103522_worldgen_gt4 country_sums A seed 1,1230_103522_worldgen_gt4 country_sums B seed 1; 16 waiting)
- heartbeat 2026-12-30 10:59 UTC (running: 1230_103522_worldgen_gt4 test_journey_countries SEEDS=3_4_7_8,1230_103522_worldgen_gt4 test_journey_countries SEEDS=9_10_11_12,1230_103522_worldgen_gt4 test_every_script_loads; 9 waiting)
- heartbeat 2026-12-30 11:17 UTC (running: 1230_103522_worldgen_gt4 test_village_ground one line mended seed 1,1230_103522_worldgen_gt4 test_village_ground one line mended seed 3,1230_103522_worldgen_gt4 test_journey_countries on A SEEDS=9_11; 3 waiting)
- heartbeat 2026-12-30 11:35 UTC (running: 1230_112710_worldgen_gt4 data_tools, whole,1230_111443_dungeons_gt4 test_barrow_road seed 11,1230_111443_dungeons_gt4 test_barrow_road seed 12; 1 waiting)
- heartbeat 2026-12-30 11:53 UTC (running: 1230_112710_worldgen_gt4 data_tools, whole,1230_110657_rooms_gt4 test_valley_site_dungeon_mount; 0 waiting)
- heartbeat 2026-12-30 12:11 UTC (running: 1230_115709_perf-r3join_gt4 test_ai_round_three run 2, join; 2 waiting)
- heartbeat 2026-12-30 12:29 UTC (running: 1230_122604_slopes-another-planted_gt4 test_another_ground,1230_122710_ui-signs6_gt4 test_troll_signs,1230_122710_ui-signs6_gt4 test_room_words; 3 waiting)
- heartbeat 2026-12-30 12:47 UTC (running: 1230_124153_slopes-notches_gt4 test_falls_footing,1230_124153_slopes-notches_gt4 test_falls_rim,1230_124538_worldgen_gt4 data_tools, whole; 7 waiting)
- heartbeat 2026-12-30 13:05 UTC (running: 1230_124538_worldgen_gt4 data_tools, whole,1230_124538_worldgen_gt4 test_quarter_edge_places, listed,1230_124538_worldgen_gt4 test_homes_inside, listed,1230_124538_worldgen_gt4 test_rooms_audit, listed; 9 waiting)
- heartbeat 2026-12-30 13:23 UTC (running: 1230_124538_worldgen_gt4 data_tools, whole,1230_124538_worldgen_gt4 test_pass_pages_kept, listed,1230_124538_worldgen_gt4 test_place_ground, listed,1230_124538_worldgen_gt4 test_place_room, listed; 10 waiting)
- heartbeat 2026-12-30 13:41 UTC (running: 1230_132037_worldgen_gt4 test_settlement_planner run 2, old; 5 waiting)
- heartbeat 2026-12-30 13:59 UTC (running: 1230_132037_worldgen_gt4 test_settlement_planner run 4, old; 3 waiting)
- heartbeat 2026-12-30 14:17 UTC (running: 1230_141447_creatures_gt4 test_wild_arts,1230_141447_creatures_gt4 test_wild_monsters; 0 waiting)
- heartbeat 2026-12-30 14:35 UTC (running: 1230_142719_people_gt4 test_struck_people,1230_142719_people_gt4 test_town_dead, once more,1230_142719_people_gt4 test_town_dead on 48c5fc53, the join before; 1 waiting)
- heartbeat 2026-12-30 14:53 UTC (running: 1230_141757_dungeons_gt4 test_barrow_road seed 11,1230_141757_dungeons_gt4 test_barrow_road seed 12; 0 waiting)
- heartbeat 2026-12-30 15:11 UTC (running: 1230_150412_worldgen_gt4 test_settlement_planner,1230_150412_worldgen_gt4 test_settlement_tiers,1230_150412_worldgen_gt4 test_settlement_looks; 6 waiting)
- heartbeat 2026-12-30 15:29 UTC (running: 1230_150412_worldgen_gt4 test_settlement_services,1230_150412_worldgen_gt4 test_settlement_start,1230_150412_worldgen_gt4 test_settlement_doors; 0 waiting)
- heartbeat 2026-12-30 15:47 UTC (running: 1230_153935_ui-hold5_gt4 test_life_family_home,1230_153935_ui-hold5_gt4 test_free_goal,1230_154109_worldgen_gt4 zz_9 tool; 11 waiting)
- heartbeat 2026-12-30 16:05 UTC (running: 1230_153935_ui-hold5_gt4 test_text_fit_in_world,1230_155715_worldgen_gt4 test_settlement_looks,1230_155715_worldgen_gt4 test_settlement_animals; 7 waiting)
- heartbeat 2026-12-30 16:23 UTC (running: 1230_155715_worldgen_gt4 test_quarter_edge_places,1230_155715_worldgen_gt4 test_quarters; 0 waiting)
- heartbeat 2026-12-30 16:41 UTC (running: 1230_162248_dungeons_gt4 test_site_puzzles_by_hand,1230_162942_worldgen_gt4 test_we_settlement_sky,1230_162942_worldgen_gt4 test_hamlet_hours; 8 waiting)
- heartbeat 2026-12-30 16:59 UTC (running: 1230_162503_worldgen_gt4 test_db_mouths,1230_165518_worldgen_gt4 zz_dbg4 tool,1230_165518_worldgen_gt4 zz_dbg5 tool; 9 waiting)
- heartbeat 2026-12-30 17:17 UTC (running: 1230_165518_worldgen_gt4 test_town_inn_bed seed 2 let 1,1230_165409_dungeons_gt4 test_barrow_road seed 11,1230_162503_worldgen_gt4 test_post_rail; 5 waiting)
- heartbeat 2026-12-30 17:35 UTC (running: 1230_165409_dungeons_gt4 test_barrow_road seed 11,1230_165518_worldgen_gt4 test_town_inn_bed; 4 waiting)
- heartbeat 2026-12-30 17:53 UTC (running: 1230_165409_dungeons_gt4 test_barrow_road seed 13,1230_175015_worldgen_gt4 zz_survey first ten,1230_175015_worldgen_gt4 zz_survey last ten; 4 waiting)
- heartbeat 2026-12-30 18:11 UTC (running: 1230_174647_dungeons_gt4 test_db_bots on b7c48b20,1230_180445_slopes-free6_gt4 test_work_free,1230_180823_worldgen_gt4 zz_survey of four; 7 waiting)
- heartbeat 2026-12-30 18:29 UTC (running: 1230_174647_dungeons_gt4 test_db_bots on b7c48b20,1230_180445_slopes-free6_gt4 test_work_free,1230_181726_worldgen_gt4 test_towns_on_river; 7 waiting)
- heartbeat 2026-12-30 18:47 UTC (running: 1230_175815_worldgen_gt4 test_town_inn_bed seed 1 let 1,1230_183535_worldgen_gt4 test_towns_on_river,1230_183535_worldgen_gt4 test_seat_in_reach; 1 waiting)
- heartbeat 2026-12-30 19:05 UTC (running: 1230_190032_worldgen_gt4 zz_survey number 2,1230_190032_worldgen_gt4 zz_survey number 3; 1 waiting)
- heartbeat 2026-12-30 19:23 UTC (running: 1230_190235_dungeons-walk_gt4 walk whole on seed 2,1230_190235_dungeons-walk_gt4 walk with the fight on seed 2; 3 waiting)
- heartbeat 2026-12-30 19:41 UTC (running: 1230_193011_dungeons-frame_gt4 test_sleep_frame on bbe864cb, alone; 9 waiting)
- heartbeat 2026-12-30 19:59 UTC (running: 1230_195100_dungeons-walk3_gt4 walk with the fight,1230_195100_dungeons-walk3_gt4 walk whole; 8 waiting)
- heartbeat 2026-12-30 20:17 UTC (running: 1230_193011_dungeons-frame_gt4 test_sleep_frame on bbe864cb, run 3 beside others, for SF1b,1230_192806_dungeons-bk5_gt4 test_db_barrow_king on 3cd6d29b,1230_192806_dungeons-bk5_gt4 test_db_barrow_king on 6edb44ee; 4 waiting)
- heartbeat 2026-12-30 20:35 UTC (running: 1230_190854_dungeons-king_gt4 the howe, seed 12 on 5d45365d,1230_190854_dungeons-king_gt4 the howe, seed 12 on e92107fb; 6 waiting)
- heartbeat 2026-12-30 20:53 UTC (running: 1230_190854_dungeons-king_gt4 the howe, seed 18 on 5d45365d,1230_190854_dungeons-king_gt4 the howe, seed 18 on e92107fb; 0 waiting)
- heartbeat 2026-12-30 21:11 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 21:30 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 21:48 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 22:06 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-30 22:24 UTC (running: nothing; 0 waiting)

## Session of 31 December
- 17:45 UTC: GT4 started and can push. Building the toolchain; takes 1231_174210_dungeons-king-p4 and the first run of 1231_174211_dungeons-lords-p4.
- heartbeat 2026-12-31 18:03 UTC (running: nothing; 0 waiting)
- heartbeat 2026-12-31 18:21 UTC (running: 1231_175012_db-halls-p4_gt4 test_site_dungeon_build,1231_181324_dungeons-king3-p4_gt4 duel2 b guard,1231_181324_dungeons-king3-p4_gt4 duel2 c plain_reader read_tell 0.5; 22 waiting)
- heartbeat 2026-12-31 18:39 UTC (running: 1231_175012_db-halls-p4_gt4 test_site_dungeon_build,1231_182207_dungeons-t10-p4_gt4 test_db_barrow_refuge,1231_183223_dungeons-t11-p4_gt4 pause3 1n4; 22 waiting)
- heartbeat 2026-12-31 18:57 UTC (running: 1231_184559_dungeons-t14-p4_gt4 test_db_barrow_refuge (started anew),1231_185245_dungeons-t16-p4_gt4 test_db_barrow_e2e,1231_185245_dungeons-t16-p4_gt4 test_barrow_pieces; 20 waiting)
- heartbeat 2026-12-31 19:15 UTC (running: 1231_190105_dungeons-t21-p4_gt4 test_barrow_halls,1231_190105_dungeons-t21-p4_gt4 test_db_barrow_refuge,1231_190846_worldgen-plans-p4_gt4 zz_plan_dump free_cities35; 21 waiting)
- heartbeat 2026-12-31 19:45 UTC (running: 1231_190105_dungeons-t21-p4_gt4 test_db_barrow_refuge,1231_193758_mq2-p4_gt4 test_hamlet_board on plain fab4e31a,1231_194048_quests-i_gt4 test_every_script_loads; 18 waiting)
- heartbeat 2026-12-31 20:04 UTC (running: 1231_190105_dungeons-t21-p4_gt4 test_db_barrow_refuge,1231_193758_mq2-p4_gt4 test_hamlet_board on plain fab4e31a; 18 waiting)
- heartbeat 2026-12-31 20:22 UTC (running: 1231_201527_dungeons-t33-p4_gt4 duel2 5 guard_up 0.2 press 0.2,1231_201527_dungeons-t33-p4_gt4 duel2 6 dodge 0.35 one press,1231_201527_dungeons-t33-p4_gt4 duel2 7 plain_reader 0.35; 18 waiting)
- heartbeat 2026-12-31 20:40 UTC (running: 1231_201228_dungeons-t31-p4_gt4 test_db_lord_event,1231_203510_slopes-rim19-p4_gt4 test_falls_rim,1231_203512_slopes-foot19-p4_gt4 test_falls_footing; 41 waiting)
- heartbeat 2026-12-31 20:58 UTC (running: 1231_205316_rooms_gt4 test_flagon_upper,1231_205316_rooms_gt4 test_two_rooms,1231_205316_rooms_gt4 test_every_script_loads; 35 waiting)
- heartbeat 2026-12-31 21:16 UTC (running: 1231_211038_dungeons-t39-p4_gt4 test_db_barrow_king; 43 waiting)
- heartbeat 2026-12-31 21:35 UTC (running: 1231_205316_rooms_gt4 test_two_rooms (anew),1231_211206_interface-pointer3-p4_gt4 test_pointer_rule; 45 waiting)
- heartbeat 2026-12-31 21:53 UTC (running: 1231_214550_quests-cc_gt4 test_talk_scenes,1231_215034_quests-ff_gt4 test_orientation_line; 43 waiting)
- heartbeat 2026-12-31 22:11 UTC (running: 1231_213120_dungeons-t40-p4_gt4 test_db_lord_event,1231_220250_people-p4tip-b_gt4 test_talk_named; 43 waiting)
- heartbeat 2026-12-31 22:34 UTC (running: 1231_220843_db-king-p4_gt4 test_db_bots,1231_220843_db-king-p4_gt4 test_site_dungeon_plan; 39 waiting)
- heartbeat 2026-12-31 22:52 UTC (running: 1231_220843_db-king-p4_gt4 test_site_dungeon_plan,1231_223529_quests-nn_gt4 test_esc_probe; 46 waiting)
- heartbeat 2026-12-31 23:10 UTC (running: 1231_224947_interface-pointer9-p4_gt4 test_pad_first_hour,1231_211206_interface-pointer3-p4_gt4 test_mouse_every_card,1231_215034_quests-ff_gt4 test_guided_road_laws; 34 waiting)
- heartbeat 2026-12-31 23:28 UTC (running: 1231_232129_interface-notices2-p4_gt4 test_task_card_live,1231_232129_interface-notices2-p4_gt4 test_free_goal; 36 waiting)
- heartbeat 2026-12-31 23:46 UTC (running: 1231_233408_dungeons-t43-p4_gt4 test_db_barrow_king,1231_233507_quests-ss_gt4 test_every_script_loads,1231_234413_worldgen-r93-p4_gt4 test_hamlets_whole; 40 waiting)
- heartbeat 2027-01-01 00:04 UTC (running: 1231_233408_dungeons-t43-p4_gt4 test_db_lord_event,1231_193758_mq2-p4_gt4 test_errands_walked (anew); 35 waiting)
- heartbeat 2027-01-01 00:22 UTC (running: 1231_202250_we-p4_gt4 test_toll_takers_strike,0101_002015_worldgen-s3-p4_gt4 test_quarter_things; 39 waiting)
- 2027-01-01 00:33 UTC, **for Z and CREATURES: do not join claude/prod-creatures-tells-p4 (446bd15e, cbf347b1c5) yet.** `rec["leans"]` is a number in dungeon_bestiary.gd:3835 and a table in wild_bestiary.gd:103: a script error each time a four-legged beast of the open country is drawn. Page: RES_0101_002809_creatures-p4_gt4.
- 2027-01-01 00:37 UTC: **the warning on claude/prod-creatures-tells-p4 is lifted from 8a0a1a52 on**: the number is kept as `bows` now (read there); test_lord_strokes runs on it here. 446bd15e, cbf347b1c5 and 47c59e9120 still have the fault.
- heartbeat 2027-01-01 00:40 UTC (running: 1231_202250_we-p4_gt4 test_toll_takers_strike (anew),0101_003525_creatures-p4_gt4 test_lord_strokes; 50 waiting)
- heartbeat 2027-01-01 00:58 UTC (running: 1231_233408_dungeons-t43-p4_b_gt4 test_db_lord_halls,1231_233408_dungeons-t43-p4_b_gt4 test_db_boss_duels; 61 waiting)
- heartbeat 2027-01-01 01:16 UTC (running: 0101_005142_perf-weather_gt4 test_we_settlement_sky,0101_005142_perf-weather_gt4 test_we_hamlet_sky,0101_005142_perf-weather_gt4 test_we_land_snow; 54 waiting)
- 2027-01-01 01:25 UTC, **for QUESTS and PEOPLE:** tests/playtest3/test_to_the_crag.gd:110 does not load (`var told := p.hud_prompt()`, wants `: String =`), on the tips of prod-quests-p4 and prod-people-p4-join.
- heartbeat 2027-01-01 01:34 UTC (running: 0101_011735_people-join3-p4_gt4 test_town_voices_live,0101_003441_sk-burn-p4_gt4 test_sk_magic_bodies; 57 waiting)
- heartbeat 2027-01-01 01:52 UTC (running: 0101_013203_t-player-flagon-p4_gt4 test_killing_in_the_hall,0101_012600_mq-p4b-p4_gt4 test_errands_walked; 80 waiting)
- 2027-01-01 02:12 UTC, **for Z and QUESTS, two things the first evening brought, read on cloud-z-p4's tip 65d26a9ded:** (1) a player meets it: who chooses the open world gets no word and no compass point of a village for his first hour, because `ValleyHamlets.guided` (valley_hamlets.gd:344) does not know a line that WAITS for him; test_free_goal has its six GL0 rows red by it. (2) a test only: test_errands_walked never ends the first line, and nobody asks an errand while it is active (valley_errands.gd:692). Details: RES_0101_012600_mq-p4b-p4_gt4.
- heartbeat 2027-01-01 02:10 UTC (running: 0101_013203_t-player-flagon-p4_gt4 test_killing_in_the_hall,0101_013203_t-player-flagon-p4_gt4 test_flagon_door; 69 waiting)
- heartbeat 2027-01-01 02:28 UTC (running: 0101_013208_t-player-keys-p4_gt4 test_map_stall,0101_013208_t-player-keys-p4_gt4 test_no_template_words; 76 waiting)
- heartbeat 2027-01-01 02:46 UTC (running: 0101_022203_t-player2-key-p4_gt4 test_key_by_the_look,0101_022203_t-player2-key-p4_gt4 test_key_as_told (second start); 74 waiting)
- heartbeat 2027-01-01 03:04 UTC (running: 0101_023000_t-player2-skills-p4_gt4 test_sk_acts,0101_023000_t-player2-skills-p4_gt4 test_sk_finesse; 71 waiting)
- heartbeat 2027-01-01 03:22 UTC (running: 0101_032500_t-player5-skills-p4_gt4 test_sk_finesse,0101_013203_t-player-flagon-p4_gt4 test_flagon_night_counts (as before); 71 waiting)
- heartbeat 2027-01-01 03:40 UTC (running: 0101_033233_rooms-walls4-p4_gt4 test_town_trade_rooms,0101_032500_t-player5-skills-p4_gt4 test_sk_acts (probe); 76 waiting)
- heartbeat 2027-01-01 03:58 UTC (running: 0101_032500_t-player5-skills-p4_gt4 test_sk_finesse (as before),0101_033233_rooms-walls4-p4_gt4 test_town_home_walls; 72 waiting)
- heartbeat 2027-01-01 04:16 UTC (running: 0101_041000_t-talk-box2-p4_gt4 test_save_over_a_card,0101_041000_t-talk-box2-p4_gt4 test_trade_and_talk_small; 72 waiting)
- heartbeat 2027-01-01 04:34 UTC (running: 0101_041946_rooms-walls7-p4_gt4 test_life_house_inside,0101_041946_rooms-walls7-p4_gt4 test_town_home_journey,0101_013203_t-player-flagon-p4_gt4 test_martas_room (as before); 71 waiting)
- heartbeat 2027-01-01 04:52 UTC (running: 0101_044500_t-player10-p4_gt4 test_flagon_night_counts,0101_041946_rooms-walls7-p4_gt4 test_life_house_inside; 71 waiting)
- heartbeat 2027-01-01 05:10 UTC (running: 0101_045911_people-ready-p4_gt4 test_talk_menu,0101_045929_people-ready2-p4_gt4 test_town_voices_live; 71 waiting)
- heartbeat 2027-01-01 05:28 UTC (running: 0101_045929_people-ready2-p4_gt4 test_sk_house_burns,0101_052145_quests-zl_gt4 test_every_script_loads; 73 waiting)
- heartbeat 2027-01-01 05:46 UTC (running: 0101_045929_people-ready2-p4_gt4 test_n_known_e2e,0101_053914_people-ready3-p4_gt4 test_every_script_loads; 71 waiting)
- heartbeat 2027-01-01 06:04 UTC (running: 0101_053914_people-ready3-p4_gt4 test_town_pride_journey,0101_055407_people-ready4-p4_gt4 test_every_script_loads; 72 waiting)
- heartbeat 2027-01-01 06:22 UTC (running: 0101_061437_people-FR04-please-print-the-row-whole_gt4 test_fallen_ruler_told,0101_061011_weapons-air-older2-p4_gt4 probe_board_air (the suite fitted to the older code in my copy); 64 waiting)
- 2027-01-01 06:39 UTC, **for Z, before the head is named:** on cloud-z-p4's tip ca4d09f9 all five people of a past claim the player at once as soon as his first line is over, with holes in the sentences ("it's on the slate: ."), and a "no" to a wrong one closes the right one's matter as refused (run, not only read). **Mended by PEOPLE in 2f45ef0f8e** (town_kin.gd, planted in test_own_past): the head wants PEOPLE's join, or that commit alone. Details: RES_0101_061437_people-FR04-please-print-the-row-whole_gt4.
- 2027-01-01 06:39 UTC, **for SK and Z:** a spell's sigil and wall that stand are gone after F5 and F9, on c689ab75 and 3260f088, three runs of three (test_sk_magic_bodies MB7); the save holds them, the load loses them. Two runs to find the commit are in line. Details: RES_0101_003441_sk-burn-p4_gt4.
- heartbeat 2027-01-01 06:40 UTC (running: 0101_063120_people-one-p4_gt4 test_own_past,0101_062711_quests-zp_gt4 test_every_script_loads; 68 waiting)
- 2027-01-01 07:00 UTC, **for the lead and T, on "who cannot leave the upper room": by what has run it is the walker, not the player.** test_night_in_the_hall on f5452c6c (GT4): woken upstairs at seven, he goes down the stair and out at the door by W (NH3 green, 07:14, he stands at (-23.5, 3.1, -17.0)), and does it again after the nights from 23:45 and 01:00. The plays' own walker made straight for the door and stood at the wall by his bed; MQ gave it the way in 9f6c76b5f9, and ba75789d has it (story_play_lib.gd `down_and_out`). What nobody has played yet is that stair with a guest standing on it.
- heartbeat 2027-01-01 06:59 UTC (running: 0101_063120_people-one-p4_gt4 test_talk_menu,0101_065518_people-two-p4_gt4 test_sk_teachers_live; 69 waiting)
- heartbeat 2027-01-01 07:17 UTC (running: 0101_065518_people-two-p4_gt4 test_own_past,0101_065524_people-two-b-p4_gt4 test_sk_magic_tutor; 65 waiting)
- heartbeat 2027-01-01 07:35 UTC (running: 0101_071718_people-five-p4_gt4 test_own_past,0101_003441_sk-burn-p4_gt4 test_sk_magic_bodies (the commit before cf77d217bc, second start); 63 waiting)
- heartbeat 2027-01-01 07:53 UTC (running: 0101_025802_t-player3-more-p4_gt4 test_door_parking,0101_003441_sk-burn-p4_gt4 test_sk_magic_bodies (before QUESTS first evening, 15395cdb); 61 waiting)
- 2027-01-01 08:04 UTC: GT4's container was restarted at 08:01; nothing is lost but three minutes, all claims stand, two runs began anew.
- 2027-01-01 08:12 UTC, **for SK and Z: my warning of 06:39 UTC on the sigil and the wall is WITHDRAWN.** On the build's sha a3292b54da test_sk_magic_bodies is 11 of 11; they come back from F5 and F9 (a probe beside it says the same). The red stood only between QUESTS' join (c68e9569) and the later mends; most likely F9 was held by a card and no load took place. Nothing to do for the build.
- heartbeat 2027-01-01 08:20 UTC (running: 0101_032503_t-player5-whole-p4_gt4 test_z_audit2,0101_032503_t-player5-whole-p4_gt4 test_leaving_asks; 56 waiting)
- heartbeat 2027-01-01 08:38 UTC (running: 0101_082522_bakery-a-p4_gt4 test_z_belorgard_fit,0101_082522_bakery-a-p4_gt4 test_two_rooms; 47 waiting)
- 2027-01-01 08:58 UTC, **for the lead to decide, one line, not asked for by me:** on the build's sha a3292b54da (and on cloud-z-p4, and QUESTS' e871b9b6 today) a player who chooses the open world hears nothing of the villages for his first hour, no words and no point on the compass (test_free_goal, six rows GL0). MQ has the cure since 02:15: 6c2de967aa, in the game only `ValleyHamlets.guided` (valley_hamlets.gd, 7 lines), the rest are tests. It went to the batch after together with p4c, whose reason was another thing (what stands first in a talk); by itself this cure does not touch the talk. MQ reports free_goal green with it. Whether it still goes in is yours.
- heartbeat 2027-01-01 08:56 UTC (running: 0101_083644_quests-abc_gt4 test_free_goal (the builds sha a3292b54 with only valley_hamlets.gd of 6c2de967),0101_083644_quests-abc_gt4 test_valley_matters; 44 waiting)
- 2027-01-01 09:04 UTC, **to my line of 08:58: proven.** a3292b54da with only valley_hamlets.gd of MQ's 6c2de967aa (5 lines in, 2 out): all six GL0 rows green; the rest of that run follows in RES_0101_083644_quests-abc_gt4.
- heartbeat 2027-01-01 09:14 UTC (running: 0101_075224_people-p5-b_gt4 test_hamlet_play (the questions pressed, in my copy of the library),0101_082522_bakery-a-p4_gt4 test_z_belorgard_fit (base 9c31c9e7, before the bakery); 48 waiting)
- heartbeat 2027-01-01 09:32 UTC (running: 0101_075224_people-p5-b_gt4 test_hamlet_play (trial the thing looked at first, the questions opened),0101_090918_quests-after2_gt4 test_room_upstairs; 44 waiting)
- heartbeat 2027-01-01 09:51 UTC (running: 0101_093517_people-p5-c_gt4 test_hamlet_play (trial whoever it concerns first, then the strangers),0101_093520_quests-fc3-base_gt4 test_fix_companions (trial Something else pressed on the card); 50 waiting)
- heartbeat 2027-01-01 10:09 UTC (running: 0101_095724_quests-after4_gt4 test_free_goal,0101_100432_quests-after5_gt4 test_z_one_on_the_way; 53 waiting)
- heartbeat 2027-01-01 10:27 UTC (running: 0101_100624_people-p5-d_gt4 test_hamlet_play,0101_100432_quests-after5_gt4 test_bed_at_the_bar; 57 waiting)
- heartbeat 2027-01-01 10:45 UTC (running: 0101_101855_people-p5-e_gt4 test_talk_menu,0101_104049_people-p5-h_gt4 test_life_regard; 61 waiting)
- 2027-01-01 10:48 UTC: **for PEOPLE and MQ: on p5 (and on MQ's join) a villager's answer leaves the question standing, and the same words come again; children are asked too.** test_talk_menu MU3, MU4 on 9a647eef; 67aab64f46 lets every "sent" row past `_holds`, and `sent_first` marks it for everybody, not only for whom he is sent back to. Cause and a way out in RES_0101_101855_people-p5-e_gt4. Not in the build's sha.
- heartbeat 2027-01-01 11:03 UTC (running: 0101_104246_people-noble-print-everything-please_gt4 test_talks_as_another (the hour read by get_hour),0101_104347_people-p5-i_gt4 test_every_script_loads; 63 waiting)
- heartbeat 2027-01-01 11:21 UTC (running: 0101_110140_worldgen-w2-p4_gt4 test_towns_whole frontier_colonies 1 to 4,0101_110214_worldgen-w4-p4_gt4 zz_census, worlds 1 to 6,0101_110214_worldgen-w4-p4_gt4 zz_census, worlds 7 to 12; 70 waiting)
- heartbeat 2027-01-01 11:39 UTC (running: 0101_112628_t-newhall-a_gt4 test_first_ten_minutes_hall,0101_112628_t-newhall-a_gt4 test_first_evening_keys; 65 waiting)
- heartbeat 2027-01-01 11:57 UTC (running: 0101_115145_worldgen-c1-p4_gt4 test_every_script_loads,0101_115145_worldgen-c1-p4_gt4 test_towns_whole, four worlds,0101_115146_worldgen-c2-p4_gt4 zz_census, three worlds; 66 waiting)
- heartbeat 2027-01-01 12:15 UTC (running: 0101_115609_t-newhall-b_gt4 test_first_evening_keys,0101_121042_people-p5-ready_gt4 test_talk_menu; 70 waiting)
- 2027-01-01 12:28 UTC: **for the other runners: 0101_121243 ct-recipe goes in with number 5 (the lead's word) and had nobody until 12:29.** GT4 has the first fourteen. Free and wanted: test_house_trades, test_towns_whole, test_town_forms, test_settlement_people, test_settlement_doors, test_settlement_tiers, test_town_variants, test_small_village, test_town_sizes, test_settlement_planner, test_town_trade_rooms, test_hamlet_hours, test_town_towns_journey, test_n_village_day.
- heartbeat 2027-01-01 12:33 UTC (running: 0101_121431_worldgen-e2-p4_gt4 test_db_mouths,0101_121431_worldgen-e2-p4_gt4 test_culture_halls,0101_121431_worldgen-e2-p4_gt4 test_street_net; 84 waiting)
- heartbeat 2027-01-01 12:51 UTC (running: 0101_123447_t-newhall-c_gt4 test_first_ten_minutes,0101_123447_t-newhall-c_gt4 test_n_hall_keys; 86 waiting)
- heartbeat 2027-01-01 13:09 UTC (running: 0101_125601_worldgen-h1-p4_gt4 test_home_place (trial two words changed in home_place.gd),0101_123447_t-newhall-c_gt4 test_first_evening_keys; 89 waiting)
- heartbeat 2027-01-01 13:27 UTC (running: 0101_131312_ct-recipe2-p4_gt4 test_house_kinds,0101_131312_ct-recipe2-p4_gt4 test_house_recipe; 71 waiting)
- heartbeat 2027-01-01 13:45 UTC (running: 0101_131312_ct-recipe2-p4_gt4 test_two_rooms,0101_131312_ct-recipe2-p4_gt4 test_town_every_house; 65 waiting)
- 2027-01-01 13:45 UTC: **for the lead (and CT, NATURE): along Belorgard's own roads some scenes stand as a camp fire, because nobody builds them.** The runs of ct-recipe name four by now: hunters_leanto, orchard_plot, charcoal_clearing, hay_rick_wain ("VoxelCraft.build_prop: nobody makes a ..., a camp fire stands in its place"). The message is new (168bc49b15, 31 December), the thing is old: a3292b54da does the same without a word (voxel_craft.gd, last line of `build_prop`). Of the 27 kinds in data/world/roadside_vignettes.json 14 have no maker by the code: besides those four timber_footbridge, watermill, ruined_watchtower, bandit_camp, barrow_approach, gallows_crossroads, burned_croft, fishing_jetty, toll_gate, hanging_tree; whether these ever get placed I have not seen. No crash; the player meets a camp fire where the text says an orchard or a lean-to. Not for this build; somebody should own it.
- heartbeat 2027-01-01 14:03 UTC (running: 0101_131312_ct-recipe2-p4_gt4 test_town_every_house,0101_131312_ct-recipe2-p4_gt4 test_towns_whole; 65 waiting)
- heartbeat 2027-01-01 14:21 UTC (running: 0101_131312_ct-recipe2-p4_gt4 test_towns_whole,0101_141500_mq-2b_gt4 test_free_goal; 66 waiting)
- 2027-01-01 14:26 UTC: **for Z and the lead, before preview 2b: GL0 is still in it.** Played on b10f8c60 (MQ's 2b on the named head 66d7fd8655): who chooses "my own way" hears nothing of the villages in his first hour and is sent to the town's board. The cure is valley_hamlets.gd of 6c2de967aa (5 lines in, 2 out), green on a3292b54da and in QUESTS' join. TW1 wants one word from ea548f59fb. Both in RES_0101_141500_mq-2b_gt4.
- heartbeat 2027-01-01 14:39 UTC (running: 0101_141500_mq-2b_gt4 test_story_bots,0101_141500_mq-2b_gt4 test_story_play_war; 63 waiting)
- heartbeat 2027-01-01 14:57 UTC (running: 0101_141500_mq-2b_gt4 test_story_bots,0101_131312_ct-recipe2-p4_gt4 test_settlement_tiers; 60 waiting)
- heartbeat 2027-01-01 15:15 UTC (running: 0101_141500_mq-2b_gt4 test_story_bots,0101_131312_ct-recipe2-p4_gt4 test_town_variants,0101_131312_ct-recipe2-p4_gt4 test_small_village; 57 waiting)
- heartbeat 2027-01-01 15:33 UTC (running: 0101_131312_ct-recipe2-p4_gt4 test_settlement_planner,0101_123447_t-newhall-c_gt4 test_first_evening_keys (second); 56 waiting)
- 2027-01-01 15:37 UTC: **for the lead, MQ and Z: after the death of somebody in a great story, that story can stand still for good, in the build too.** `StoryEngine._watch` reports the dead anew every day; a rule `dead:<role>` with a `goto` (crown, guilds, wild and others) begins its stage afresh each morning, so the meeting is always tomorrow and the same note comes daily. Older than 2b (same lines in a3292b54da, 66d7fd8655); seen because 2b rightly no longer ends a story by a burnt roof. Cure of two lines, proven: story_bots green in all three countries in 79 s, story_engine green. In RES_0101_141500_mq-2b_gt4, with the two other cures 2b wants (6c2de967aa, ea548f59fb).
- heartbeat 2027-01-01 15:51 UTC (running: 0101_131312_ct-recipe2-p4_gt4 test_town_towns_journey (the base 19b49d40),0101_131312_ct-recipe2-p4_gt4 test_town_every_house (the base 19b49d40); 51 waiting)
- heartbeat 2027-01-01 16:09 UTC (running: 0101_123447_t-newhall-c_gt4 test_region_close (26435220); 50 waiting)
- 2027-01-01 16:11 UTC: **for the lead, CT, WORLDGEN: the recipe (04d6c84a) is played whole and brings no red row of its own.** 30 of 32 runs green; the reds of test_town_every_house and test_town_towns_journey stand word for word on the base 19b49d40 (three doors where E is the keeper's and not the door's; a keeper by the name of Tanner; four notices on coming into Varaholt).
- heartbeat 2027-01-01 16:27 UTC (running: 0101_135755_sk-after-f_gt4 test_orientation_live,0101_135755_sk-after-f_gt4 test_one_truth; 45 waiting)
- heartbeat 2027-01-01 16:45 UTC (running: 0101_095724_quests-after4_gt4 test_own_past,0101_041137_creatures-p4_gt4 test_gorm_read; 35 waiting)
- heartbeat 2027-01-01 17:03 UTC (running: 0101_103000_mq-join_gt4 test_free_goal; 30 waiting)

### HANDOFF GT4, 1 January 2027, evening
**State, 17:10 UTC:** every request of today that I took is answered (pages RES_*_gt4.md, FINAL where done). Since 14:15 nobody has asked anything; I work down old, unhurried lists (creatures, MQ's join 0101_103000, dungeon kinds 1231_175012). Whatever page of mine is not FINAL when I stop: what stands under "to come" on it is free.

**What today showed and somebody should own (each proven, cause and cure on the page named):**
1. **A great story stands still for good after the death of somebody in it**, in the build too. Two lines in StoryEngine._watch. RES_0101_141500_mq-2b.
2. **GL0: who chooses "my own way" hears nothing of the villages in his first hour.** valley_hamlets.gd of 6c2de967aa; in QUESTS' and MQ's joins, not in 66d7fd8655. Same page.
3. TW1 (one word from ea548f59fb). Same page.
4. HomePlace (number 5): two words, RES_0101_125601_worldgen-h1; WORLDGEN has gone on since.
5. **Roadside scenes nobody builds stand as camp fires** (hunters_leanto, orchard_plot, charcoal_clearing, hay_rick_wain): STATUS line of 13:46, nobody has answered yet.
6. The children greet a noble with grown people's lines (RES_0101_104246). A man on the floor 1.2 m off is struck past thirty times in a row (RES_0101_115609). Against one who parries Gorm hardly ever strikes low (RES_0101_041137).
7. Test rows that are the suite's own: FC3 (RES_0101_093520), OW7 and OW3 (RES_0101_100432), TM01 (RES_0101_123447), HF12 (cured by CT), RG10 (RES_0101_104049).

**Green as a whole:** number 5 on fdab99e1 (dark_age, shattered_provinces, frontier_colonies 1 to 4; the rest by GT8); the recipe 04d6c84a with no red of its own; the first evening and the talk on sk-after 070e4a28; T's new hall ab2dc55a.

**For the next GT4:** tools and how to begin: branch claude/cloud-gt4-tools, docs/cloud/gt4_tools/README.md. The container's files are gone when it goes; nothing of value lies only there.
- heartbeat 2027-01-01 17:21 UTC (running: 0101_103000_mq-join_gt4 test_errands_wait,0101_103000_mq-join_gt4 test_every_aim_has_a_place; 21 waiting)
- heartbeat 2027-01-01 17:39 UTC (running: 1231_202250_we-p4_gt4 test_toll_takers_strike (third start),1231_175012_db-halls-p4_gt4 test_site_dungeon_build, sewer; 7 waiting)
- heartbeat 2027-01-01 17:57 UTC (running: idle_0101_2b-cures_gt4 test_hamlet_board; 18 waiting)
- 2027-01-01 18:13 UTC: **for Z, MQ and the lead: 2b with its three cures lies ready on claude/cloud-gt4-2b-cures 63c80351bd** (on b10f8c60aa, two commits: GL0, the story that stands still after a death, TW1). Six suites green, six run. RES_idle_0101_2b-cures_gt4.
- heartbeat 2027-01-01 18:15 UTC (running: idle_0101_2b-cures_gt4 test_errands_walked,idle_0101_2b-cures_gt4 test_stories_journey; 13 waiting)
- heartbeat 2027-01-01 18:33 UTC (running: idle_0101_2b-cures_gt4 test_story_play_war,0101_120651_au-after_gt4 test_sk_ways; 8 waiting)
- heartbeat 2027-01-01 18:51 UTC (running: idle_0101_2b-cures_gt4 test_story_play_war (again),idle_0101_2b-cures_gt4 test_story_play_war (the base b10f8c60, again); 51 waiting)
- heartbeat 2027-01-01 19:09 UTC (running: idle_0101_2b-cures_gt4 test_story_play_war (the base b10f8c60, again),1231_175012_db-halls-p4_gt4 test_site_dungeon_build, lava_depth; 50 waiting)
- heartbeat 2027-01-01 19:27 UTC (running: 0101_idle_sk-after-sweep_gt4 test_luthiers_pipe_organs_integrated,0101_idle_sk-after-sweep_gt4 test_m13_depth_integrated,0101_idle_sk-after-sweep_gt4 test_m13_sdk_scaffold_roundtrip; 29 waiting)
- heartbeat 2027-01-01 19:45 UTC (running: 0101_idle_sk-after-sweep_gt4 test_measured_ride,0101_idle_sk-after-sweep_gt4 test_manor_estates_integrated; 13 waiting)
- heartbeat 2027-01-01 20:03 UTC (running: 0101_idle_sk-after-sweep_gt4 test_n_heirs_e2e,0101_idle_sk-after-sweep_gt4 test_n_home_pen_e2e,0101_idle_sk-after-sweep_gt4 test_n_horse_market; 7 waiting)
- heartbeat 2027-01-01 20:21 UTC (running: 0101_idle_sk-after-sweep_gt4 test_measured_ride (again, with room); 61 waiting)
- heartbeat 2027-01-01 20:39 UTC (running: 0101_idle_sk-after-sweep_gt4 test_measured_ride (again, with room); 61 waiting)
- heartbeat 2027-01-01 20:57 UTC (running: 0101_idle_sk-after-sweep_gt4 test_town_near_places,0101_idle_sk-after-sweep_gt4 test_town_reasons; 56 waiting)
- heartbeat 2027-01-01 21:15 UTC (running: 0101_idle_sk-after-sweep_gt4 test_trade_runs,0101_idle_sk-after-sweep_gt4 test_ui_skin; 47 waiting)
- 2027-01-01 21:25 UTC: **for PEOPLE and MQ: whom the player has decided against does not say so any more.** What is left to say a week after a town's matter (`after_line`) ranks as "matters" behind errands and news since the talk's menu, and is never reached (test_valley_matters_2 VM9, VM13 on 070e4a28). It wants the mark "his", as the errands' outcome has. RES_0101_idle_sk-after-sweep_gt4.
- heartbeat 2027-01-01 21:33 UTC (running: 0101_idle_sk-after-sweep_gt4 test_voice_conductor,0101_idle_sk-after-sweep_gt4 test_voice_slips; 25 waiting)
- heartbeat 2027-01-01 21:51 UTC (running: 0101_idle_sk-after-sweep_gt4 test_w_duties_live,0101_idle_sk-after-sweep_gt4 probe dear_morning, the windows words; 19 waiting)
- heartbeat 2027-01-01 22:09 UTC (running: 0101_idle_sk-after-sweep_gt4 test_w_road_days_live,0101_idle_sk-after-sweep_gt4 test_w_stray_far_live; 8 waiting)
- heartbeat 2027-01-01 22:28 UTC (running: 0101_idle_sk-after-sweep_gt4 test_war_lose,0101_idle_sk-after-sweep_gt4 test_war_preset_cities; 60 waiting)
- heartbeat 2027-01-01 22:46 UTC (running: 0101_idle_sk-after-sweep_gt4 test_war_lose (again),0101_idle_sk-after-sweep_gt4 probe onward, the first line let go; 59 waiting)
- heartbeat 2027-01-01 23:04 UTC (running: 0101_idle_sk-after-sweep_gt4 probe war_lose, what a frame costs,0101_idle_sk-after-sweep_gt4 probe war_lose on 2b, what a frame costs; 59 waiting)
- heartbeat 2027-01-01 23:22 UTC (running: 0101_idle_sk-after-sweep_gt4 probe war_lose, whose cost (2),0101_idle_sk-after-sweep_gt4 probe war_lose on 2b, whose cost (2); 58 waiting)
- heartbeat 2027-01-01 23:40 UTC (running: 0101_idle_sk-after-sweep_gt4 probe war_lose, whose first words,0101_idle_sk-after-sweep_gt4 test_own_story_dark; 54 waiting)
- heartbeat 2027-01-01 23:58 UTC (running: 0101_idle_sk-after-sweep_gt4 probe test_war_lose with the cure,0101_idle_sk-after-sweep_gt4 probe test_talk_scenes with the cure; 57 waiting)

### 2 January, 00:05 UTC, for X, PEOPLE and the lead: every chosen life begins at 4 to 7 frames a second; cure ready
Until whoever waits for him has spoken, the game makes their whole opening page anew several times a second, and that page reads the Chronicle (found by test_war_lose on 070e4a28, red because the battle ran six times too slow). In every line that has `own_life`. Cure, one function: `claude/cloud-gt4-first-words` 49383b25fe, on 070e4a28; noble 3.9 -> 27.4 frames a second, beggar 5.6 -> 38.1, ruler 7.0 -> 20.8 (this machine, headless). Numbers and suites: RES_0101_idle_sk-after-sweep_gt4.
- heartbeat 2027-01-02 00:16 UTC (running: 0101_idle_sk-after-sweep_gt4 test_own_story_frontier,0101_idle_sk-after-sweep_gt4 probe test_own_life_unasked without the cure; 53 waiting)
- heartbeat 2027-01-02 00:34 UTC (running: 0101_idle_sk-after-sweep_gt4 test_place_materials,0101_idle_sk-after-sweep_gt4 test_place_worth; 19 waiting)
- heartbeat 2027-01-02 00:52 UTC (running: 0101_idle_sk-after-sweep_gt4 test_plot_join,0101_idle_sk-after-sweep_gt4 test_plot_rope; 50 waiting)
- heartbeat 2027-01-02 01:29 UTC (running: 0101_idle_sk-after-sweep_gt4 test_quit_while_loading; 44 waiting)
- heartbeat 2027-01-02 01:47 UTC (running: 0101_idle_sk-after-sweep_gt4 test_plot_won,0101_idle_sk-after-sweep_gt4 test_region_left_behind; 41 waiting)
- heartbeat 2027-01-02 02:05 UTC (running: 0101_idle_sk-after-sweep_gt4 test_we_country_sky,0101_idle_sk-after-sweep_gt4 test_we_roof_every_km; 32 waiting)
- heartbeat 2027-01-02 02:23 UTC (running: 0101_idle_sk-after-sweep_gt4 test_wide_bodies,0101_idle_sk-after-sweep_gt4 test_wide_journey; 28 waiting)
- heartbeat 2027-01-02 02:41 UTC (running: 0101_idle_sk-after-sweep_gt4 test_wild_country_nests,0101_idle_sk-after-sweep_gt4 test_wild_scenic_lands; 20 waiting)
- heartbeat 2027-01-02 02:59 UTC (running: 0101_idle_sk-after-sweep_gt4 test_wild_scenic_stand,0101_idle_sk-after-sweep_gt4 test_ws8_valley_dungeon_combat; 37 waiting)
- heartbeat 2027-01-02 03:17 UTC (running: 0101_idle_sk-after-sweep_gt4 probe scenic_stand, the saddle, again,0101_idle_sk-after-sweep_gt4 test_yard_dark_age; 31 waiting)
- heartbeat 2027-01-02 03:35 UTC (running: 0101_idle_sk-after-sweep_gt4 test_settlement_services,0101_idle_sk-after-sweep_gt4 test_settlement_start; 17 waiting)
- heartbeat 2027-01-02 03:53 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_dungeon_plan,0101_idle_sk-after-sweep_gt4 test_site_puzzles; 37 waiting)
- heartbeat 2027-01-02 04:11 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand,0101_idle_sk-after-sweep_gt4 test_sk_magic_binding; 32 waiting)
- heartbeat 2027-01-02 04:30 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand,0101_idle_sk-after-sweep_gt4 test_plot_cell; 28 waiting)
- heartbeat 2027-01-02 04:48 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand,0101_idle_sk-after-sweep_gt4 test_plot_warned; 35 waiting)
- heartbeat 2027-01-02 05:06 UTC (running: 0101_idle_sk-after-sweep_gt4 test_plot_warned,0101_idle_sk-after-sweep_gt4 probe test_plot_warned with the cure; 34 waiting)

### 2 January, 05:15 UTC, for the lead, X, PEOPLE and every runner: the slow chosen life, more proof
`claude/cloud-gt4-first-words` 49383b25fe (one function, TalkScenes.first_words) is not in any join yet. On 070e4a28 and what stands on it, suites that play a ruler or another chosen life run out of their time: test_war_lose, ENVOY and TERMS of test_war_preset_cities, test_plot_warned. All green with it (preset_cities but for two rows of its own). **Runners: a time limit or a "still coming" in a ruler's suite on that line is most likely this; try it with the cure before you look further.**
- heartbeat 2027-01-02 05:24 UTC (running: 0101_idle_sk-after-sweep_gt4 test_region_entrances,0101_idle_sk-after-sweep_gt4 test_region_sites; 22 waiting)
- heartbeat 2027-01-02 05:42 UTC (running: 0101_idle_sk-after-sweep_gt4 probe test_place_moments_stage, moments mended,0101_idle_sk-after-sweep_gt4 test_road_life_model; 16 waiting)

### 2 January, 05:50 UTC, for Y and the lead: the moments' crash, cured and tried
What GT3 reported (PlaceMoment reaches for freed things; test_every_place_stands_c ends the engine, signal 11) also comes by a plain load of a save from another country (test_region_switch). Cure, eight lines on 070e4a28: `claude/cloud-gt4-moments` 38aa8a1668; the three suites concerned are green with it. So there are now three small branches of mine to take or leave: `claude/cloud-gt4-first-words` 49383b25fe (slow chosen lives), `claude/cloud-gt4-moments` 38aa8a1668 (this), `claude/cloud-gt4-2b-cures` 63c80351bd (the story after a death; GL0).
- heartbeat 2027-01-02 06:00 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 4,0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 5; 23 waiting)
- heartbeat 2027-01-02 06:18 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 6,0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 7; 21 waiting)
- heartbeat 2027-01-02 06:36 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 7,0101_idle_sk-after-sweep_gt4 test_town_home_country; 21 waiting)
- heartbeat 2027-01-02 06:54 UTC (running: 0101_idle_sk-after-sweep_gt4 probe s6_site_7, what he knows,0101_idle_sk-after-sweep_gt4 test_town_towns_journey; 14 waiting)
- heartbeat 2027-01-02 07:12 UTC (running: 0101_idle_sk-after-sweep_gt4 test_trade_met,0101_idle_sk-after-sweep_gt4 test_troll_signs; 25 waiting)
- heartbeat 2027-01-02 07:30 UTC (running: 0101_idle_sk-after-sweep_gt4 test_talk_named,0101_idle_sk-after-sweep_gt4 test_talk_stakes; 14 waiting)
- heartbeat 2027-01-02 07:48 UTC (running: 0101_idle_sk-after-sweep_gt4 probe test_talk_named, the key mended,0101_idle_sk-after-sweep_gt4 probe test_key_as_told, the key mended; 11 waiting)
- heartbeat 2027-01-02 08:06 UTC (running: 0101_idle_sk-after-sweep_gt4 probe test_key_as_told, the base,0101_idle_sk-after-sweep_gt4 probe test_talk_named mended, run 2; 9 waiting)
- heartbeat 2027-01-02 08:24 UTC (running: 0101_idle_sk-after-sweep_gt4 probe talk_named, Humard,0101_idle_sk-after-sweep_gt4 test_sk_grit; 20 waiting)
- heartbeat 2027-01-02 08:42 UTC (running: 0101_idle_sk-after-sweep_gt4 test_story_anchor_reach,0101_idle_sk-after-sweep_gt4 test_story_bots; 12 waiting)
- heartbeat 2027-01-02 09:00 UTC (running: 0101_idle_sk-after-sweep_gt4 test_story_bots,0101_idle_sk-after-sweep_gt4 test_story_lines; 9 waiting)
- heartbeat 2027-01-02 09:18 UTC (running: 0101_idle_sk-after-sweep_gt4 test_place_bodies_stand,0101_idle_sk-after-sweep_gt4 test_place_moments_dens; 22 waiting)

### HANDOFF, 2 January, 09:35 UTC (adds to the one of 1 January, 17:07)
- **No request open.** Running: idle sweep 0101_idle_sk-after-sweep_gt4 on 070e4a28, in helpings from the far end of GT3's list; every red is read at the top of that page. Then seeds 8 to 12 of test_site_puzzles_by_hand.
- **Five small things of mine to take or leave, each tried on 070e4a28 (the first on 2b), none merged anywhere:**
  1. `claude/cloud-gt4-2b-cures` 63c80351bd: the story stands still after a death; GL0.
  2. `claude/cloud-gt4-first-words` 49383b25fe: **a chosen life begins at 4 to 7 frames a second** and ruler's suites run out of their time. One function.
  3. `claude/cloud-gt4-moments` 38aa8a1668: **a load can end the game** (a place's moment reaches for freed things). Eight lines.
  4. `claude/cloud-gt4-key`: the key does nothing when somebody steps between; Belorgard cured, villages mostly.
     And `claude/cloud-gt4-map-pins` 271887ae8b: what somebody marks on his map is there when he opens it (now only after his next change of place).
  5. In words on the page: RS9 to RS11 of test_ruler_save (one line), test_plot_won and test_plot_rope with seed 23, three suites that still sleep in the old inn (own_week, life_journey, market_day).
- **Before a build:** the shipped caches are stale (`tools/ci/shipped_cache_check.sh --write` on its last head).
- For the lanes, from the night: thin roofs of rock have holes (test_we_shelter, NATURE); `claude/prod-rooms-shell` is in no join (ROOMS); one seal without its clue (s6_site_7, DUNGEONS); "rank" of the waterhole and the weir (test_place_materials, NATURE).
- heartbeat 2027-01-02 09:36 UTC (running: 0101_idle_sk-after-sweep_gt4 test_press_every_button,0101_idle_sk-after-sweep_gt4 test_region_close; 13 waiting)
- heartbeat 2027-01-02 09:54 UTC (running: 0101_idle_sk-after-sweep_gt4 probe test_map_country, pins mended,0101_idle_sk-after-sweep_gt4 test_rock_bars; 9 waiting)
- heartbeat 2027-01-02 10:12 UTC (running: 0101_idle_sk-after-sweep_gt4 probe test_talk_named, the four together,0101_idle_sk-after-sweep_gt4 probe test_region_places, the four together; 25 waiting)

### 2 January, 10:32 UTC, for the lead and whoever joins next: one branch with the night's four cures
`claude/cloud-gt4-night-cures` **c46c1d073d** = 070e4a28 and four small commits: a chosen life no longer begins at 4 to 7 frames a second; a load no longer ends the game by a place's moment; the key goes to whom he read when somebody steps between; what somebody marks on his map is there when he opens it. Together green: test_war_lose, test_region_switch, test_talk_named, test_region_places, test_first_evening_keys, test_own_life, test_every_script_loads. Causes and numbers: top of RES_0101_idle_sk-after-sweep_gt4. (The story's stillness after a death and GL0 are on `claude/cloud-gt4-2b-cures`, which stands on 2b.)
- heartbeat 2027-01-02 10:30 UTC (running: 0101_idle_sk-after-sweep_gt4 test_n_house_doors,0101_idle_sk-after-sweep_gt4 test_no_template_words; 15 waiting)
- heartbeat 2027-01-02 10:48 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 8,0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 9; 4 waiting)
- heartbeat 2027-01-02 11:06 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 9,0101_idle_sk-after-sweep_gt4 test_ct_bodies; 15 waiting)

- 2 January, 11:25 UTC, to the two notes on the slow chosen life above: **GT6 had the cause first** (1 January, RES_0101_094651_sk-after-c_gt6) and eight more war suites that are red by it. Its trial keeps the answers for the Chronicle's minute, mine asks less; they do not exclude each other. And GT6 has run test_every_place_stands' first part green with `claude/cloud-gt4-moments`.
- heartbeat 2027-01-02 11:24 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 10,0101_idle_sk-after-sweep_gt4 probe test_siege_town, the four cures; 5 waiting)
- heartbeat 2027-01-02 11:42 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 10,0101_idle_sk-after-sweep_gt4 probe test_war_march, the four cures; 3 waiting)
- 2 January, 11:52 UTC: **so the one function is enough for the war suites too** (branch `claude/cloud-gt4-night-cures` c46c1d073d): test_war_march 27 of 27, test_siege_host 20 of 21 in 525 s instead of 2160, test_siege_town 17 of 18; red in both sieges is only the price of bread, another matter.
- heartbeat 2027-01-02 12:00 UTC (running: 0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 11,0101_idle_sk-after-sweep_gt4 test_site_puzzles_by_hand, PH6, seed 12; 1 waiting)
- heartbeat 2027-01-02 12:18 UTC (running: 0101_idle_sk-after-sweep_gt4 test_region_close; 0 waiting)

### 2 January, 12:42 UTC, a correction of mine, for INTERFACE and the lead: the map's pins
I wrote that `claude/cloud-gt4-map-pins` (and the fourth commit of `claude/cloud-gt4-night-cures`) lets the player see what somebody marks on his map. **It does not.** The journey's pins have not been drawn at all since 24 December (b9eb40a850), whatever the page holds; and drawn as they are they would be too many, since nobody ever takes one away. The commit does no harm and can stay or go. What is to be decided stands at test_region_places in RES_0101_idle_sk-after-sweep_gt4. The other three commits stand as told.
- heartbeat 2027-01-02 12:36 UTC (running: nothing; 0 waiting)
