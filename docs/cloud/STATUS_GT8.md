# STATUS GT8 (cloud test runner: dungeons*, then weapons*, then any)

## HANDOFF 31 Dec and 1 Jan (kept true as I go; last 19:55 UTC, 2 January)
GT8 has no game code. Every verdict, with its reading, stands in `gate/RES_1231_*_gt8.md` and `gate/RES_0101_*_gt8.md`; the scripts are on `claude/cloud-gt8-tools` f377557e28, `docs/cloud/gt8/jan01/` (README there).

**News since 08:32 UTC (newest first):**
- **19:55 UTC, 2 January: part 7 is through (51 suites, 43 green; page RES_0102_idle_sk-after-sweep7_gt8). Every suite of CI's list now has a result on SK's join 070e4a28, by one runner or another.** New for the GAME beside 9 and 10 below:
  11. The season's song can sing the Chronicle's ledger: "Kelunbrook is now tier 2." (theme.cpp:244, no words for it in `PeopleTies.news_words`; MQ or PEOPLE).
  12. Laying the faces of steep rock takes up to 2.7 ms in one step, 2 allowed (SLOPES; small; on the named head too).
  One more suite that wants GT4's cure in the join: test_plot_warned.
  Running: 19 suites from outside CI's list, to see which could go into it (RES_0102_idle_sk-after-unlisted_gt8).
- **15:58 UTC, 2 January: part 6 is through (70 suites, 59 green), part 7 is running** (51 suites, the last of CI's list without a result on SK's join; RES_0102_idle_sk-after-sweep7_gt8). New and for the GAME:
  8. **A grain errand for another town shows no mark and no reason while the roads are open** (QUESTS; quest_where.gd:62; test_every_aim_has_a_place AP1, page of part 6).
  9. **Lines on the screen are lost unread** (INTERFACE; on the named head too): what steps back from a full stack is dropped when more than five of the world's minutes have gone by, and that is about 7 seconds of play (`NEWS_MINUTES`, valley_hud.gd `_next_waiting`). Seen with the words on a mod that is off; proved with `ValleyHUD.planted_long_ago`. Page of part 7.
  10. Belorgard's name still jumps on a small map as more of it is known (INTERFACE, known, mostly cured). Page of part 7.
  New for the TESTS: in a life taken over the heir (`own_life_caller`) opens a talk of his own accord, and a test that waits for somebody else stands still behind it. Shut it and test_war_small_matter is green whole and the embassy of test_envoys too. A new journey has no separate inn any more: `REALM_ROOMS=0` for a test of it.
- **12:33 UTC, 2 January: part 5 is through (50 suites, 33 green, one red the game's: number 7 below), part 6 is running** (70 suites of CI's list that no page of the join named; RES_0102_idle_sk-after-sweep6_gt8). Why tests go red on this join, each proved with its switch or cure on the pages of parts 4 to 6:
  - a stall opens its window without a card: `ValleyDeedsPresenter.stall_straight = false`;
  - Belorgard's inn answers at the Flagon's bar, its old door is silent: `TownLife.planted = "two_bars"`;
  - a life taken over begins at 06:00, not at 15:00: put the clock on before the first stall (GT6 found it first);
  - Charm and its like stand in a talk only at a stake: `TalkMenu.planted = "all"`;
  - the town leaves a newcomer alone for two days: `OneVoice.planted_crowd = true`;
  - somebody comes and begins a talk, and the test stands still behind it: two suites, who comes is not known.
  GT6 sweeps the same commit: look at RES_0101_idle_sk-after-sweep_gt6 on the live hub before choosing suites.
- **06:45 UTC, 2 January: four parts of the sweep on SK's join 070e4a28 are through, 190 suites** (RES_0101_idle_sk-after-sweep, -sweep2, -sweep3, RES_0102_idle_sk-after-sweep4). test_w_fix_luxury_live has run whole since: its two reds are the test's (page of sweep3).  New and for the GAME, beside the list of 01:25 below:
  6. **Nobody is in the water in Belorgard's fountain any more**, on the named head 66d7fd8655 too: 8126f7c5a2 (27 December, perf) gave `ValleyWorld.query_water_y` a short way that does not ask the built basins. Four lines cure it, tried, test_built_waters_weather 10 of 10 (the lines are on the page of part 4; their cost in time was not measured).
  7. **In a large city open houses stand empty at seven in the evening** (temple, hospital, tower), NATURE's 46b6dc2882, proved by that commit alone on the named head; half a cure on RES_0102_idle_sk-after-sweep5_gt8. Also in claude/cloud-n-drill.
  For the TESTS on that join: a stall opens its trade window at once, without a card. Red by it: test_pad_pages, test_town_givers, test_key_as_told_country, each with its cure on the page of part 4.
- **A wrong page of GT8's, put right 06:05:** RES_0101_044939_interface-heard3-p4_gt8 had shown 25 runs of other commits as its own since 1 January 15:44. Its own two suites were and are green.
- **01:25 UTC, 2 January: no request since 14:15 the day before. GT8 has swept 90 played suites on SK's join 070e4a28** (RES_0101_idle_sk-after-sweep_gt8 and -sweep2_gt8; every red has its cause there, most are the tests' own). **What touches the game:**
  1. **The town's word on a story is ticked off and not said** (1 of 7 heard; MQ and PEOPLE; the named head has the same two rules). test_story_play_*, P8.
  2. **The barrow every journey has breaks the map's list of readings** once he has read something there (2 script errors, site_readings.gd; DUNGEONS; on the named head too).
  3. **A world's own first meeting can be lost to a beast** (WE's fear; dark_age, seed 11: a bear 16 m from her, she runs, no prompt ever comes). SK's join only.
  4. **E acts on the words on the screen** (SK's join): right for a player, but tests that press at once lose the press: TL9, angling, wave5; a hundred test files read `interact_prompt()`. One cure in the helpers: `v.hud.ask_prompt_now()` and a frame. To sort such reds: `LivingValley.planted_unsaid = true`.
  5. Not watched any more, for the tests stand still: a house built by hand (a plant on the plot), election day (no way to bed), the fog's hint before stealing.
- **The container was restarted at 01:08;** nothing was lost, two runs were begun again.
- **test_at_ease: five rows red since WEAPONS' 277c4c8e24** (scabbard beside a tall board); its parent and the named head are green. In SK's join too.
- **SK's join 070e4a28:** GT8's 13 suites green but at_ease (above) and siege_asked_live LA7 (the town's own realm has no host in the field in that world, so the siege never ends).
- **PEOPLE's cast, c134ac1e:** the old-saves suite, with a cure for its E key, 69 of 75: the three playtests of 18 to 23 December keep five old surnames in the store (Orin Forge ...); today's two preview journeys (branch claude/cloud-gt8-preview-saves) are whole.
- **The lens, cc2a68c7:** TF1 2 % out; RP2 and RP6 in the delve since the settle was cured (his own eyes 8 %, 5 allowed).
- **TL9 on SK's join is the test's:** E acts on the words already on the screen; the test presses four frames too soon.
- **Number 5 (WORLDGEN):** all twenty journeys of test_towns_whole green on one sha, fdab99e1, no fault, no FAIL line (0101_121419).
- **The lens under a roof (WEAPONS), 081c7f1d:** two rows left: TF1 (a 2.1 m foe's crest 6 % out in the corner) and RP8 (between settle and window, one look of twelve, the same in two runs). b456e151 is running.
- **My runner left out `--fixed-fps` when a suite's head names it after `--path`:** mended 12:35. Void by it: three verdicts of test_room_lens_places (marked on their pages).
- **The tests', not the game's:** test_player_words PW11 (Ser Aldric's hours are 08:00 to 17:30 since 6c633770); test_life_regard RG10 (reads the journal before the notice had its turn on the screen); test_valley_matters_3 VM21 (Marta has the slate first); test_talk_menu MU22 on SK's join (three new lines wait for a reader); test_talk_stays ST5 (one run of two, the first picture came late); test_msaa_told MS2 (thing_stage.gd is missing in OWN).
- PEOPLE's c52c96c1, a5ad306e, 8e9f1725: what GT8 ran is green but for the above.

**Since 18:45 UTC on 31 December: 75 requests answered whole or in part, the lead's list and T's lists first.** What matters and is not cured as far as I know:
- **PEOPLE's a5ad306e (claude/prod-people-p5), the newest I know:** 6 of GT8's 7 green; test_sk_teachers_live is the test's (one press of `menu:more` is missing, proved by two probes).
- **QUESTS' bd5ad0cb / 5eb1be25:** GT8's ten green. test_text_fit_world_cards is green without measuring its longest card (it reads `offer`, which orientation.json has no more).
- **The shield off his back (the owner's complaint):** measured on 08fcbad2, kite and heater stand 25 and 28 cm off at the foot with nothing under them, 10 allowed (0101_061248). WEAPONS has newer commits. What hung behind him on a ride came from his body drawn anew at speed and is cured on 678aacd2 (0101_055731).
- **test_great_water** (SLOPES, f74803d8): at seed 1, medium land, one island has fewer than two landings. test_great_water_dry is green in all 20 seeds there.
- **weapons, the whole gear table** (927d8ee8): 53 of 975 red; bow_and_kite, halberd, spear_heater, the short sword under the cloaks. test_ride_smooth on ecc11f25: two rows at 60 and two at 144 a second.
- **The test's, not the game's:** test_killing_in_the_hall KH9 and KH11 (the cries moved to the HUD's say_over); test_errands_walked (no errands while the guided line is open, meant so); test_life_lines LN7 in the new hall (two more lines are said between the count and the save).

**Cured after a row of mine:** the bed at the bar that Marta's prompt hid (eb1142ca), the photo mode's button in a headless run (f4826e53), the hurt hint after a fight, the companions' suite, the sitting man's bow (d7e3cd2a).

**Traps of this night:** a test that meets a script error often never ends and holds the box (stop it, rc 143). Two runners in the same minute: once both stepped back and a suite ran nowhere; who is named by the lead runs it. Claim only what begins at once: SLOPES waited two hours for a claim of mine. Read both rows whole before saying "the same red".

## HANDOFF 29 and 30 Dec (kept true as I go; last 30 Dec 16:46 UTC)
GT8 has no game code. Every verdict stands in `gate/RES_1229_*_gt8.md`; this is the short of it.

**The full round on claude/cloud-z-r29 6cde8006 (1229_222413), part 6:** 112 suites by GT8, 70 by GT13. Three NEW against 86ae59887d: test_town_at_peace T5 (red on fed5ee5cde too, so from the ten commits), test_valley_deeds_live and test_sk_magic_law ML12 (green on fed5ee5cde, so from lanes joined after). **On the newer head 11fb704d all are green;** the last two were tests that looked too early. A fourth, test_wild_country_places WC6, was the test's too (a73f4df054: the words are read when he stands). So of the four only T5 was the game. Everything else red is old or turns by chance: `RES_1229_222413_lead-core_gt8.md`, "In short".

**The audit of the ten commits (86ae59887d..fed5ee5cde), GT8's first parts (gem-f, gem-g): nothing found against them; the full round later found one, T5 above.** gem-f and gem-g are all green on fed5ee5cde; the old test_bout_and_guard on the new code too.

**30 December, what matters of it:**
- **cloud-z-r29 needs the other half of SLOPES' cure** (five lines of memory_stand.gd, 606c77eb), proved: RES_1230_idle_z-r29-tip-944c2e58_gt8. The tip d972e8f9 lacked it at 16:45 UTC.
- worldgen, number 5 (a66afba4): test_journey_countries judges number 3 unless REV=5 is set; with it 22 faults, 9 of them new against number 4 (RES_1230_161035_worldgen_gt8).
- the join of worldgen and slopes (7d0542fe, 5877ce1b): old journeys and saves all green.
- GT8 is a reserve: it takes what nobody has named after five minutes, and cloud-z-r29 at once.

**Old faults, red on 86ae59887d as well, not to be chased as new:**
- test_orientation_live OQ11: the test asks for the saddle in the same frame, getting on takes about 100 ticks now. The mend is written in RES_1229_153535_people_gt8 (OQ11b needs the same).
- test_rig `stairs` (green on claude/prod-motion-r29 cde09a0d).
- test_world_key_receivers KR3, `dig_tool`.
- test_closed_in_the_valley CV3, its own plant.
- test_site_dungeon_build beast_nest seed 8919 tier 2, stair K00: red on fed5ee5cde too, and on 23 December on another branch.
- test_db_barrow_e2e BE1: it wants the open country off, which is on by default since 25 December (RES_1229_204721).
- PH1 `s3_site_12 plate4` on branches without 9c8ba4b5.

**Red and of the branch, open when I last ran them:**
- claude/prod-dungeons-r29 6079cd95 (and f4f250df): the new puzzle model "train" (43 SCRIPT ERRORs, P1, S1).
- claude/prod-rooms-r29 ff9efc99: the hall of older journeys is changed (green on people 0eef296b); 79 of 319 rooms in the audit.
- claude/prod-worldgen-r29 95ae770b (and before): test_settlement_doors, 30 of 39 doorways in seed 2, stilt houses.
- claude/prod-people-r29 0eef296b: test_struck_people SP9, 0 of 50 blows land; test_life_sentence LS1b turned from run to run on 1cddf234.
- claude/prod-slopes-r29 4498dd1c: RC1, one corner of 7569.
- test_town_every_house EHc2 on claude/cloud-z-r29 820c11a0: a stall 0.45 m before a warehouse door in Keliawyn takes the key (measured, RES_1230_idle_z-r29-full_gt8).
- Tests that turn by chance: test_riding_growers RG2 and its plant; test_tpose_detector's plant "thrown as before"; test_valley_mounts PERF and SOUND.

**Traps:** three games side by side fill 15 GB, a suite of the inn's keys for 15 minutes grows past its first peak; test_settlement_doors 6.5 GB; test_closed_in_the_valley alone. Look at the hub again right before a claim: six runners take a new request within a minute.

## HANDOFF 25 Dec
(GT8, written 20:42 UTC, brought up to date 22:05 UTC, for a session on another account. The box goes with the session; what counts stands in `docs/cloud/gate/RES_*_gt8.md` and on the two branches below. This part replaces the handoff of 23 Dec further down.)

**22:26 UTC: everything asked of GT8 is answered or marked FREE; nothing runs; GT8 has stopped.**

**(a) Branches.** GT8 has no game code and nothing for Z to take.
- `claude/cloud-gt8-tools` 27c29d58a0be95d0d9ce901c70960cc253c1143d: the runner's scripts; the newest are in `docs/cloud/gt8/dec25/`, with a README on how to use them. READY.
- `claude/cloud-gt8-mouth-pieces` 34177d4cf69d72114b4e713a324217c91fb378c6: the dungeons lane's 81b27633 and one file on top, `data/themes/fantasy/dungeons/mouth_pieces.json`, as bake_mouths.gd wrote it (1225_201536). It is the lane's to take; WIP with their mouths.

**(b0) The last merge, claude/cloud-z-final: GT8's parts are answered whole, nothing against the build.**
- 1225_205117_final-f (4efd5919): ten suites green; test_bout_and_guard's row BT2 `and is on his guard for it` was red once with others beside, green in GT5's five runs alone and in one of mine on 2671836802.
- 1225_210112_final-j, the horse (d2183722): all six green but PERF of test_valley_mounts on a full box.
- Of 1225_205117_final-a (86ae5988): test_country_settings and test_quit_while_loading green; test_closed_in_the_valley red only at its own plant CV3.
- Motion's getting down 2a08af3e (1225_203928): all six green, and the horse starts again with forward held.

**(b) What was proved today, the newest of each lane** (request, commit; the whole list is in the RES files):
- Batch 10, 23883a83 (1225_182733): test_we_horse_e2e, test_quick_save_behind_play, test_we_snow_seen green; test_plant_bodies red only at its own plant PB6 (green on nature's 3618d396).
- The owner's version 8858bd92 (1225_165552): seeds 8 to 12 of the dungeons are played to the end with the keys. s1_site_12 (the spire) was the test player's fault, not a shut door: green with the mended bot (1d5fb96a, 5b306523), and so are test_db_bots and seeds 5, 9, 12 (1225_175653).
- Mouths 81b27633 with the baked file (1225_201536): in and out of all 66; 24 rows of MW7 (over the hill) and the plant MW3 red.
- Loading (1225_152212, 1225_161323): old 36 to 42 s, new 71 to 78 s, the room search on batch 9 itself (cc78263d) 42 to 43 s.
- Motion: seats d4102a4a green (1225_185954); mount 70b9dff0 (1225_193216): the left hand 0.36 m off the saddle at 0.38; with forward held while he mounts she does not start (0.05 m).
- Weapons: test_shot_as_drawn green on 1f265cc6 (1225_201929).
- River 2569310a (1225_170450): test_we_water_unit green again; test_region_callers was red, 285 of 340 points. The lane's 8f9047e5 (1225_183853) means to cure it: not run by GT8.
- Towns 34aef738 (1225_192158): a bench 0.4 m into the way of settlement_hamlet_2_b1, seed 1; wells in the way of stalls in three hamlets (seed 5); seed 9 hamlet_2, a lamp in a doorway. No overlapping houses in the three presets that ran.

**(c) What is left, in this order:** 1225_195109 (cave walls cut anew, 8bb2d443): parts 1 to 3 of the build are green, 18 kinds, a level takes about a fifth longer to build than on f35150f8; free are the kinds barrow, sunken_temple, flooded_depth, beast_nest, ice_cavern, catacomb, delve_hold, lava_depth, insect_hive and fey_hollow (parts 4 and 5), test_lord_halls and test_wide_bodies. Then every list of mine that says FREE: 1225_184102, 184316, 183853 (asked again as 203822), 183119 (as 203845), 161918, 133916, 204139 (four suites) and three presets of 192158. Look first whether the lane has a newer commit.

**Decisions of the lead that hold:** claim only what begins within ten minutes; a claim without a verdict after 40 minutes is free; a newer request of a lane for the same branch replaces the older; what a change cannot reach is not run again (`docs/cloud/gate/seen.py`).

**(d) Traps.**
- 15 GB: a valley suite takes 3.5 to 5.5 GB, a city 6.5, the new cave walls 4.3. rc 137 is no verdict. Three beside each other is the most that holds; late in the day two. test_closed_in_the_valley (7.5 GB) and test_quit_while_loading start games of their own: alone on the box, or their children are killed and it looks like a red.
- One worktree, one commit: check out another only when no job of the old one waits. One label, one request: today a label used twice mixed eight result pages for some hours (mended 15:27 UTC).
- Known reds, not to be chased: test_region_pages (Belorgard's shipped field cache is not in the tree), LB2 `something was tested`, PH1 `s3_site_12 plate4` on commits before 9c8ba4b5, PERF in test_valley_mounts beside other jobs, OW8 (1 to 4 of 54 places).
- The film suites (test_*_film) print numbers as FAIL lines; without a window they make no picture.
- test_settlement_doors prints only its first six lines, and shut doorways fill them: the one that matters may not show (mended on 34aef738).

**(e) Waits for GT8:** the dungeons lane, for parts 4 and 5 of 1225_195109, the lord's halls and the wide bodies. Nobody else.

## HANDOFF 23 Dec
(GT8, written 19:28 UTC. The box and everything on it goes with the session; what counts stands in the RES files.)

**Branches.** GT8 has no game code. `claude/cloud-gt8-tools` bc2868c4b: the runner scripts and how to use them (docs/cloud/gt8/README.md), used all day. Nothing else is held back.

**Finished:** every RES whose first line says "final, by GT8". The last big one: playtest rows 382 to 419 (`RES_1223_155637_one-playtest3_e.md`), 37 green, 1 red that the trunk has too.

**In work, all begun or queued on the box, in this order:**
1. `185006` (the other suites of claude/prod-puzzles-by-hand a78b5417). All twelve seeds by hand are green (`184442`, `184903`, `184709`, `184723`, `190843`).
2. `114207`: only build, play_2seeds_b and entrance on claude/prod-moments-one 7ebcd06d are left. `113102`: only test_s_site_dungeon_reach on a6cbcbc2 is left (SR3 was red at 9d3e7139).
3. ROW 5 on claude/prod-bow-probe 49da8971: `051943` (wayfarer; rows of 10 kinds are in, barrow to flooded_depth, the other 15 kinds not) and `052006` (by keys, claimed, not begun). `051957` is nobody's. `052001` I have not begun.

**Next three steps for a stranger:** read QUEUE.md and INBOX_GT8.md; build the toolchain (Handoff of STATUS_GT3.md); take the list above from the top, newest commit of each branch only.

**Known red, not to be chased again:**
- test_db_boss_duels DD1: five lost fights (barrow king, house founder, grey lady), the same on the trunk 818bd4e4.
- test_journey_card, test_continue_there: the map's button asks for a trip by road since 35f788ec4 (`RES_1223_154425_look-trunk.md`).
- test_crafting_integrated C1 (three light_damage numbers of examples.json).
- test_site_content SC1, SC2 on claude/prod-content: they wait for another branch (own.json, riddles, families).

**Open findings of the lanes, as last seen:**
- claude/prod-moments-one 7ebcd06d: a spire (hold 1) cannot be finished, the piece shuts the way; `[E]` in words twice, global random twice, one line of SAVES.md (`RES_1223_142639`, `RES_1223_114207`).
- claude/prod-content a6cbcbc2: test_db_bots BT5, the same seed does not play the same run; beast_nest seed 8919 tier 2, a stair out of reach (`RES_1223_113102`).
- claude/prod-ladders 0b08a929: all green, nothing open (`RES_1223_192503`).
- claude/prod-weapons-horse ea19c5f8: HB12, the wolf's spring at a rider does not land on the horse (`RES_1223_185140_horse14`).

**Traps:**
- 15 GB: with four valley suites side by side the kernel kills one now and then. rc 137, or "Killed" in the log, is no verdict: run it again nearly alone.
- Claim before you run, and only where no RES stands: twice today two runners had the same request.
- test_site_kept needs over 40 minutes, test_site_dungeon_play at its own 8 seeds about two hours (`--seeds 2` was used), build and entrance go in parts by `--kinds` and `--id`.
- test_site_puzzles_by_hand: REALM_PZ_QUICK=1 beside REALM_PZ_ONLY=sN_, or each process first builds twelve valleys.
- A request of the dungeons lane may name another branch in its text than in its header: the text counts.
- A red is the branch's only when the base was run: more than once the first guess was wrong today.

**Waits for:** nobody.

## Log
- 2026-12-23 06:57 UTC: GT8 session started (4 cores, 15 GB). Building the Linux toolchain next.
- 2026-12-23 06:58 UTC: GT8 takes 1223_051943_dungeons (toolchain building).
- 2026-12-23 06:59 UTC: GT8 takes 1223_065742_dungeons (small, first; the toolchain is still building).
- heartbeat 2026-12-23 07:16 UTC: running bow 1223_051943_dungeons.steady_1; 20 parts waiting
- 2026-12-23 07:17 UTC: toolchain built. GT8 takes 1223_071447_dungeons. The ROW 5 requests 051948, 051952, 051957, 052006 are free for any idle runner; GT8 begins them only after 051943.
- heartbeat 2026-12-23 07:30 UTC: running momone 1223_071447_dungeons.mo_smugglers_cove;momone 1223_071447_dungeons.mo_crypt;momone 1223_071447_dungeons.mo_ruin_hideout;momone 1223_071447_dungeons.mo_warren; 28 parts waiting
- 2026-12-23 09:58 UTC: new GT8 session started (4 cores, 15 GB); the earlier one stopped after 07:30. Building the Linux toolchain next, then its unfinished requests.
- 2026-12-23 09:59 UTC: GT8 goes on with 1223_071447_dungeons (9 parts), then 1223_051943_dungeons (begun again from the start; its rows were lost with the old box). 051948, 051952, 051957, 052001 and 052006 are free for any idle runner until GT8 claims them in a RES.
- heartbeat 2026-12-23 10:28 UTC: running mo.test_site_dungeon_build mo.test_site_dungeon_entrance mo.test_site_dungeon_play wf.1; 3 parts waiting
- 2026-12-23 10:28 UTC: GT8 wrote a claim over GT5's of 051948 (10:28) by mistake; GT5's file is put back, GT5 keeps the request, GT8 ran nothing of it.
- heartbeat 2026-12-23 11:30 UTC: running li.data_tools mo.entrance_rest_a mo.entrance_rest_b wf.1; 8 parts waiting
- heartbeat 2026-12-23 12:01 UTC: running c2.kept m2.again_siege_tunnel m2.mine_plant_harsh m2.moments_barrow m2.moments_smugglers_cove; 83 parts waiting
- heartbeat 2026-12-23 12:18 UTC: running b3.test_settlement_reasons b3.test_walk_smooth ct.test_site_dungeon_plan ct.test_site_dungeon_story l2.data_tools; 51 parts waiting
- heartbeat 2026-12-23 12:34 UTC: running b3.test_walk_smooth ct.BASE_test_s_site_dungeon_reach ct.BASE_test_site_dungeon_plan ct.NEWER_0e2da5ad_test_db_kinds ct.NEWER_0e2da5ad_test_site_dungeon_plan; 44 parts waiting
- heartbeat 2026-12-23 12:49 UTC: running ct.data_tools ct.test_db_bots n1.moments_ice_cavern n1.moments_mine n1.moments_siege_tunnel; 33 parts waiting
- heartbeat 2026-12-23 13:06 UTC: running cp.test_living_valley_integrated cp.test_overhaul_p6b_live_combat cp.test_ui_safe_zone cp.test_valley_polish; 50 parts waiting
- heartbeat 2026-12-23 13:22 UTC: running b3.walk_smooth_hamlet_alone cp.BASE_test_valley_polish hp.test_site_puzzles; 37 parts waiting
- 2026-12-23 13:35 UTC: 1223_132446_weapons-slopes4 ran at GT7 and GT8 at once; GT7 is further and keeps it, GT8 stopped its copy. GT8's own numbers so far agree: test_valley_mounts 110 of 112 (STABLE 8.3 m, PERF 102.6 us), test_n_home_unit 22 of 22.
- heartbeat 2026-12-23 13:39 UTC: running ct.BASE_test_save_memory ct.again_test_save_memory h2.byhand_s1 h2.byhand_s2; 48 parts waiting
- heartbeat 2026-12-23 13:55 UTC: running h2.byhand_s1 h2.byhand_s2 ld.build_sewer_fey_hollow ld.ladders; 77 parts waiting
- heartbeat 2026-12-23 14:11 UTC: running c3.test_site_kept e9.moments_beast_nest e9.moments_sewer e9.moments_siege_tunnel; 59 parts waiting
- heartbeat 2026-12-23 14:27 UTC: running c3.test_site_kept s6.test_another_ground s6.test_n_water_e2e s6.test_out_of_the_water; 80 parts waiting
- heartbeat 2026-12-23 14:43 UTC: running h3.op_lint s6.test_every_place_stands s6.test_every_place_stands_b s6.test_every_place_stands_c; 95 parts waiting
- heartbeat 2026-12-23 15:01 UTC: running c5.test_db_judge c5.test_db_kinds h3.test_site_closed s6.test_every_place_stands_c; 88 parts waiting
- heartbeat 2026-12-23 15:18 UTC: running l6.growth_by_kind l6.growth_by_kind_plant_same sn.test_home_land sn.test_out_of_the_water; 105 parts waiting
- heartbeat 2026-12-23 15:34 UTC: running cm.test_journey_card cm.test_region_places cm.test_ws7_economy cm.test_z_audit2; 122 parts waiting
- heartbeat 2026-12-23 15:52 UTC: running l6.op_lint l6.test_carried_light l6.test_site_dungeon_plan l6.test_site_presets; 98 parts waiting
- heartbeat 2026-12-23 16:10 UTC: running c6.test_site_kept e9.moments_cult_shrine e9.moments_fey_hollow e9.moments_lair; 85 parts waiting
- heartbeat 2026-12-23 16:26 UTC: running c6.test_site_kept cq.test_living_valley_integrated cq.test_region_places m7.moments_smugglers_cove; 79 parts waiting
- heartbeat 2026-12-23 16:43 UTC: running h5.closed_1 h5.closed_2 h5.closed_3 h5.closed_4; 58 parts waiting
- heartbeat 2026-12-23 16:59 UTC: running h5.byhand_drowned h5.byhand_last h5.byhand_pure h5.closed_5; 50 parts waiting
- heartbeat 2026-12-23 17:15 UTC: running h5.byhand_again_s5_site_2 h5.byhand_s12 h5.test_site_puzzles h5.test_valley_site_dungeon_mount; 34 parts waiting
- 2026-12-23 17:29 UTC: GT8 takes 052006 (ROW 5 by keys, 2 of 2) after its open suites; 052001 (1 of 2) and 051957 stay free for any idle runner.
- heartbeat 2026-12-23 17:32 UTC: running ct.again_test_db_bots ct.build_a ct.build_b ct.play_2seeds_a; 39 parts waiting
- heartbeat 2026-12-23 17:47 UTC: running ct.BASE_test_db_bots ct.build_a ct.build_b ct.play_2seeds_b; 38 parts waiting
- heartbeat 2026-12-23 18:03 UTC: running ct.entrance_0 ct.entrance_1 ct.entrance_2 m2.test_barrow_halls; 32 parts waiting
- heartbeat 2026-12-23 18:19 UTC: running m2.build_a m2.build_b m2.data_tools m2.play_2seeds_a; 25 parts waiting
- heartbeat 2026-12-23 18:35 UTC: running ho.data_tools pt.404_test_settlement_doors pt.405_test_settlement_actors pt.406_test_street_net; 43 parts waiting
- heartbeat 2026-12-23 18:53 UTC: running pt.393_test_draw_call_count_on_5ab9c11b pt.418_test_db_boss_duels; 41 parts waiting
- heartbeat 2026-12-23 19:10 UTC: running h8.byhand_s7_ k5.byhand_s5_ k5.byhand_s6_ pt.418_BASE_818bd4e4_test_db_boss_duels; 52 parts waiting
- heartbeat 2026-12-23 19:29 UTC: running h9.byhand_s12_ k6.byhand_borrowed_supper k6.byhand_drowned_choir k6.byhand_pure; 43 parts waiting
- heartbeat 2026-12-23 19:46 UTC: running k6.test_door_in_a_fight k6.test_s_site_dungeon_reach k6.test_valley_site_dungeon_mount t1.test_sellsword_muster_journey; 36 parts waiting
- 2026-12-24 00:34 UTC: new GT8 session started on a fresh box (4 cores, 15 GB). Building the Linux toolchain next, then the open parts of 1223_185006.
- 2026-12-24 00:47 UTC: toolchain built without errors (native smoke OK). GT8 runs the READY gate of claude/prod-puzzles-by-hand d19d4c80: 1223_194935, 195013, 195234, 195350, 195618. 1223_185006 is closed, its open parts run in 194935.
- heartbeat 2026-12-24 00:51 UTC: running k7.byhand_pure k7.play_2seeds_a k7.play_2seeds_b k7.test_db_bots; 27 parts waiting
- heartbeat 2026-12-24 01:06 UTC: running k7.test_site_presets k8.byhand_s1 k8.byhand_s2 k8.byhand_s3; 9 parts waiting
- 2026-12-24 01:11 UTC: **1223_194935 final: the READY gate of claude/prod-puzzles-by-hand d19d4c80 is green, 20 of 20 parts;** its twelve seeds by hand are running (195013, 195234, 195350, 195618). Queued behind them: the open parts of 114207 (7ebcd06d), 113102 (a6cbcbc2), 051943 and 052006 (49da8971). 1223_051957 is still free.
- heartbeat 2026-12-24 01:22 UTC: running kb.byhand_s10 kb.byhand_s11 q1.build_0; 39 parts waiting
- heartbeat 2026-12-24 01:38 UTC: running l7.test_barrow_keeps_him l7.test_valley_saddle q1.build_3 v1.test_enlist_serve; 55 parts waiting
- heartbeat 2026-12-24 01:53 UTC: running m2.test_site_kept n5.test_lord_halls n5.test_lord_roofs v1.test_enlist_serve; 74 parts waiting
- 2026-12-24 01:54 UTC: **claude/prod-puzzles-by-hand d19d4c80: the whole READY gate is green (20 parts in 1223_194935 and all twelve seeds by hand).** claude/prod-ladders 4d40e5dd: 1224_012534 all 11 green. claude/prod-content 98de7669: test_lord_halls LH3 red, loose rock in the air of lair 2, lair 5, beast_nest 2, beast_nest 5 (1224_013708).
- heartbeat 2026-12-24 02:09 UTC: running m1.test_site_presets m2.test_site_dungeon_plan m2.test_site_kept v1.test_enlist_serve; 67 parts waiting
- 2026-12-24 02:19 UTC: GT8 takes 1224_023000_dungeons-db-hands. claude/prod-lord-probe2 ea15457d (1224_014500): test_lord_roofs 8 red of 561 (0 was the condition), test_dungeon_roost RO2 seed 0 red, the rest green but LH3 of prod-content. claude/cloud-u-next6: test_enlist_serve stood still once at the inn and passed the second time (1224_013003). 1223_051957 is still free for any idle runner.
- heartbeat 2026-12-24 02:25 UTC: running m2.test_site_kept m3.byhand_widows_light m3.op_lint v1.test_enlist_serve; 84 parts waiting
- heartbeat 2026-12-24 02:41 UTC: running h1.byhand_pure h1.test_db_bots h1.test_site_closed x3.trace_mount; 71 parts waiting
- 2026-12-24 02:47 UTC: For the dungeons lane: SM14 of test_valley_site_dungeon_mount tests nothing (its stair leads to the level he is on); with a real stair it is red, traced in 1224_022051. claude/prod-content 98de7669: test_site_presets P2b, tower_downward 40 of 48 (1224_013708). For DB: byhand_pure PH1 red on claude/cloud-db-hands 065849e5, s12_site_2 star_dials (1224_023000).
- heartbeat 2026-12-24 02:59 UTC: running m5.test_lord_halls m5.test_site_kept m5.test_site_presets n6.test_lord_halls; 73 parts waiting
- 2026-12-24 03:00 UTC: **For the dungeons lane, first of all: 6536a63e5 (claude/prod-content, and f92df76b on prod-lord-probe2) has a script error in site_dungeon_builder.gd _skin_room, the typed line `var ways`: no skin in rooms that are not round. The mend stands in 1224_024736;** the suites run on with it as REPAIRED_COPY. For DB: 1224_023000, star_dials shuts s12_site_2 for a player with keys only, and the steady bot gives up in a tier-1 catacomb.
- 2026-12-24 17:10 UTC: new GT8 session started on a fresh box (4 cores, 15 GB). Building the Linux toolchain next; then the parts that ran when the limit struck (1224_024736, 024644, 023000, 013003, 013002).
- heartbeat 2026-12-24 17:29 UTC: running dh.toolchain l9.test_lord_halls l9.test_lord_roofs l9.test_roost_beast; 76 parts waiting
- heartbeat 2026-12-24 17:46 UTC: running p2.byhand_widows_light p2.test_db_bots p2.test_db_loot_reach p2.test_door_in_a_fight; 82 parts waiting
- 2026-12-24 17:59 UTC: **the READY gate of claude/prod-puzzles-by-hand 6b6113f8, GT8's share is all green:** 1224_173057 whole (18 parts) and s7_, s8_, s9_ of 1224_172929; 0 SCRIPT ERROR. GT6 has the pure part and the other seeds. claude/prod-lord-probe2 cc31a322 all green (1224_171922: LORD ROOFS 561 checks, 0 failed). Running now: claude/prod-hands-ladders 9a5358f8 (174729), then claude/cloud-db-hands 9b092b2a (173611), claude/prod-content 1cb137ce (171936), U's two, the older dungeons rows. 1223_051957 is free.
- heartbeat 2026-12-24 18:02 UTC: running h2.byhand_borrowed_supper h2.byhand_pure l1.test_barrow_keeps_him l1.test_barrow_mouth; 79 parts waiting
- heartbeat 2026-12-24 18:19 UTC: running p3.byhand_s9_ p4.byhand_drowned_choir p4.byhand_house_that_counts p4.byhand_last_shift; 85 parts waiting
- heartbeat 2026-12-24 18:35 UTC: running p4.test_site_presets p4.test_valley_site_dungeon_mount p4.test_vault_interior_cut t2.byhand_pure; 72 parts waiting
- 2026-12-24 18:45 UTC: **claude/prod-puzzles-by-hand 162dd335: GT8's share of the READY gate is all green** (1224_180501: s7_ to s12_; 1224_180637: 17 parts), 0 SCRIPT ERROR; GT6 has 1224_180301. claude/prod-hands-torch a7a073fd: all green (1224_181952, test_torch_at_brazier 5 of 5). Now claude/cloud-db-hands 9b092b2a (173611), then claude/prod-content 1cb137ce (171936).
- heartbeat 2026-12-24 18:52 UTC: running h2.byhand_s3_ h2.byhand_s4_ h2.byhand_s5_ h2.byhand_s6_; 63 parts waiting
- heartbeat 2026-12-24 19:07 UTC: running c8.test_site_content h2.test_db_bots h2.test_site_kept h2.test_site_presets; 53 parts waiting
- 2026-12-24 19:09 UTC: the new QUEUE is read. GT8 takes eight suites of 1224_174114_nature (RES_1224_174114_nature_gt8.md). **Free for whoever is idle:** U's 1224_013002 and 1224_013003, 1223_114207, 1223_051943, 1223_051957, 1223_052006. **For DB:** test_valley_site_dungeon_mount does not parse on claude/cloud-db-hands (9b092b2a and 993981a7): `stays` twice in one function, lines 447 and 462.
- heartbeat 2026-12-24 19:24 UTC: running h3.byhand_pure v2.build_1 v2.build_2; 55 parts waiting
- heartbeat 2026-12-24 19:40 UTC: running g1.test_biome_flora g1.test_home_land h3.byhand_s2_ h3.byhand_s3_; 44 parts waiting
- heartbeat 2026-12-24 19:56 UTC: running g1.test_home_land h3.byhand_s6_ h3.byhand_tower_downward h3.byhand_widows_light; 37 parts waiting
- heartbeat 2026-12-24 20:12 UTC: running h3.byhand_s8_ h3.byhand_s9_ h3.test_db_bosses_e2e h3.test_db_bots; 29 parts waiting
- 2026-12-24 20:22 UTC: **claude/cloud-db-hands 1ea49abc: all puzzles by hand are green on ONE sha** (1224_191304: pure, s1_ to s12_, the six places by name; 19 parts, 0 SCRIPT ERROR), test_db_bosses_e2e too. Still to come: test_db_bots, test_foes_come, test_db_posts_e2e, test_delve_e2e (the last two were killed for memory once, no verdict). claude/look-ground 3144d7e6: GT8's five suites green. Then claude/prod-words-whole and claude/prod-cave-walls. 1224_201330_dungeons is free.
- heartbeat 2026-12-24 20:28 UTC: running h3.test_db_bots h3.test_db_posts_e2e; 27 parts waiting
- heartbeat 2026-12-24 20:43 UTC: running v2.build_3 v2.build_4 v2.test_site_kept w1.test_room_blueprints; 19 parts waiting
- heartbeat 2026-12-24 21:00 UTC: running e1.test_site_puzzles q2.test_country_holds v2.test_site_kept; 15 parts waiting
- heartbeat 2026-12-24 21:18 UTC: running h3.test_valley_site_dungeon_mount v2.again_alone_test_site_puzzles v2.test_site_kept yb.toolchain; 14 parts waiting
- 2026-12-24 21:21 UTC: **1224_191304 is through: claude/cloud-db-hands 1ea49abc is all green** at GT8 (28 parts: every puzzle by hand on one sha, test_valley_site_dungeon_mount 25 of 25, bots, posts, foes, bosses, delve) and at GT9 (presets, kept); 0 SCRIPT ERROR. For the dungeons lane: claude/prod-cave-walls 0f9df624 has three reds from the content branch (beast_nest seed 8919, tower_downward 40 of 48, SC1 and SC2) and test_site_puzzles takes 113 s ALONE where other branches take 57 to 65; claude/prod-geode-blight a30b3cc9: who 'prospectors' has no text (1224_201330). Now: four suites of the bodies in the country (1224_210459).
- heartbeat 2026-12-24 21:35 UTC: running c2.test_biome_flora g2.test_biome_flora v2.play_2seeds_1 v2.test_wide_bodies; 13 parts waiting
- heartbeat 2026-12-24 21:52 UTC: running p5.test_text_fit_largest r1.test_n_water_e2e r1.test_ride_beats_running; 11 parts waiting
- heartbeat 2026-12-24 22:07 UTC: running v2.play_2seeds_2 v2.play_2seeds_3 v2.play_2seeds_4; 15 parts waiting
- heartbeat 2026-12-24 22:24 UTC: running q4.test_sellsword_muster_journey s1.test_hud_layout w1.test_z_long_play; 17 parts waiting
- heartbeat 2026-12-24 22:41 UTC: running q4.BASE_147930b4_before_next6_test_sellsword_muster_journey q4.test_region_line; 19 parts waiting
- heartbeat 2026-12-24 22:59 UTC: running mq.toolchain s1.test_told_spell_keys w1.BASE_147930b4_test_text_fit_in_world; 9 parts waiting
- heartbeat 2026-12-24 23:14 UTC: running lw.toolchain s1.again_quiet_test_told_spell_keys; 11 parts waiting
- heartbeat 2026-12-24 23:32 UTC: running d2.test_z_belorgard_fit w3.test_place_ground w3.test_place_room; 22 parts waiting
- heartbeat 2026-12-24 23:49 UTC: running sb.BASE_REGION_0_test_camp_days_e2e sb.BASE_REGION_0_test_camp_pay_e2e sb.test_every_place_page_inn; 13 parts waiting
- 2026-12-25 23:59 UTC: GT8 is on the rehearsal of the switch (first-b, 17 suites; 7 ended, **no red that the switch makes**: the reds of both camp journeys are the same with REALM_REGION=0) and on four suites of 1224_235524_joinec5. Closed since 21:21: the rides 212733, 222820, 224715, the map 215139, the chart survey 214914, the places 232142, living waters 231412 (GT8's parts). Not GT8's any more, free: test_ways_ridden of 1224_230524.
- heartbeat 2026-12-25 00:06 UTC: running j5.test_region_safety j5.test_yard_lessons_near j5.test_z_first_hour; 11 parts waiting
- heartbeat 2026-12-25 00:24 UTC: running sc.test_sk_magic_saves sd.test_crime_seen sd.test_fix_companions; 11 parts waiting
- heartbeat 2026-12-25 00:42 UTC: running sd.test_laws_journey sd.test_life_bond sd.test_life_companions; 46 parts waiting
- heartbeat 2026-12-25 00:57 UTC: running sd.test_life_factions sd.test_life_regard sd.test_life_regard_station; 39 parts waiting
- heartbeat 2026-12-25 01:13 UTC: running sd.test_life_regard sd.test_stop_and_ask_tithe sd.test_stop_and_ask_toll; 32 parts waiting
- heartbeat 2026-12-25 01:28 UTC: running se.test_sk_magic_core se.test_sk_magic_foes; 16 parts waiting
- heartbeat 2026-12-25 01:44 UTC: running se.test_sk_points se.test_sk_presence se.test_sk_reach_player; 4 parts waiting
- heartbeat 2026-12-25 02:00 UTC: running sf.BASE_REGION_0_test_story_anchor_reach sf.test_story_bots sf.test_story_play_crown; 9 parts waiting
- heartbeat 2026-12-25 02:16 UTC: running sf.BASE_REGION_0_test_story_play_crown sf.again_test_story_play_faith; 8 parts waiting
- heartbeat 2026-12-25 02:32 UTC: running y2.test_db_posts_e2e y2.test_delve_e2e y2.test_door_in_a_fight; 8 parts waiting
- heartbeat 2026-12-25 02:48 UTC: running sf.again_test_story_play_war sf.test_story_play_wild; 25 parts waiting
- heartbeat 2026-12-25 03:04 UTC: running sf.again_test_story_play_wild v5.build_1; 20 parts waiting
- 2026-12-25 03:07 UTC: **the rehearsal of the switch is through at GT8 but for one story (test_story_play_wild, killed for memory once, running again):** first-b, life, sk, the lower half of mixed-2 and six of switch-country. **No red of GT8's is the switch's.** The tree's own reds stand in t/SWITCH.md. Now 1225_015909 (claude/prod-places e523e50c).
- heartbeat 2026-12-25 03:19 UTC: running sf.again_test_story_play_wild v5.build_3; 18 parts waiting
- heartbeat 2026-12-25 03:35 UTC: running sf.BASE_REGION_0_test_story_play_wild v5.build_5 v5.test_lord_halls; 14 parts waiting
- heartbeat 2026-12-25 03:51 UTC: running v5.test_barrow_ways_round v5.test_db_judge v5.test_site_dungeon_plan v5.test_wide_bodies; 7 parts waiting
- heartbeat 2026-12-25 04:06 UTC: running nc.test_n_roles_e2e v5.test_dungeon_space v5.test_site_closed; 13 parts waiting
- heartbeat 2026-12-25 04:22 UTC: running v5.test_dungeon_space v5.test_site_closed v5.test_site_kept wq.test_owned_places; 13 parts waiting
- heartbeat 2026-12-25 04:37 UTC: running v5.test_dungeon_space v5.test_site_kept wq.test_region_switch_released; 10 parts waiting
- heartbeat 2026-12-25 04:53 UTC: running nc.test_town_city_walk v5.test_site_kept wq.test_wild_country_places; 6 parts waiting
- heartbeat 2026-12-25 05:09 UTC: running nc.test_town_city_walk nc.test_town_every_house v5.test_site_kept; 5 parts waiting
- heartbeat 2026-12-25 05:25 UTC: running nc.test_town_city_walk nc.test_town_every_house_only_b nc.test_town_every_house_only_c; 4 parts waiting
- heartbeat 2026-12-25 05:42 UTC: running nc.test_town_city_walk v6.build_1 v6.build_2; 21 parts waiting
- heartbeat 2026-12-25 05:57 UTC: running nc.test_town_city_walk v6.build_3 v6.build_4; 19 parts waiting
- heartbeat 2026-12-25 06:13 UTC: running v6.test_lord_halls v6.test_wide_bodies zb.test_country_rumours; 11 parts waiting
- heartbeat 2026-12-25 06:30 UTC: running v6.build_4 v6.build_5; 7 parts waiting
- heartbeat 2026-12-25 06:47 UTC: running lk.test_kept_ground_newer nc.test_town_towns_journey; 5 parts waiting
- 2026-12-25 07:00 UTC: closed since 03:07: 1225_015909 and 1225_053104 (claude/prod-places; on 3a3adedd 26 of 27 kinds walk clean, left are one geode spot and the blight's hall by 2), 1225_040745 (the kept country's saves, green but the old WC0), Z's batch 9 roads (7 of 7), 1225_063750 (3 of 3), people-joined (3 of 3). Now 1224_235500 (N's city): 6 of 9 ended, the reds are not N's; its suites need up to 6.5 GB each, two at a time.
- heartbeat 2026-12-25 07:03 UTC: running nc.test_town_towns_journey nc.test_wide_journey; 3 parts waiting
- heartbeat 2026-12-25 07:19 UTC: running nc.test_town_every_house_only_a nc.test_town_towns_journey; 2 parts waiting
- heartbeat 2026-12-25 07:35 UTC: running nc.test_town_every_house_only_b nc.test_town_every_house_only_c; 9 parts waiting
- heartbeat 2026-12-25 07:50 UTC: running nc.test_town_every_house_only_c we.test_life_law; 7 parts waiting
- heartbeat 2026-12-25 08:06 UTC: running we.test_n_needs_e2e we.test_n_waking_e2e we.test_n_week_e2e; 1 parts waiting
- heartbeat 2026-12-25 08:21 UTC: running we.alone_test_valley_mounts we.test_n_week_e2e; 11 parts waiting
- heartbeat 2026-12-25 08:38 UTC: running mw.entrance_1 mw.entrance_2 mw.entrance_3 mw.entrance_4; 11 parts waiting
- heartbeat 2026-12-25 08:54 UTC: running mw.test_country_kept_seed_1 mw.test_region_entrances; 10 parts waiting
- heartbeat 2026-12-25 09:10 UTC: running mw.test_country_kept_seed_1 mw.test_country_kept_seed_2; 9 parts waiting
- heartbeat 2026-12-25 09:25 UTC: running mw.test_country_kept_seed_1 mw.test_country_kept_seed_2; 9 parts waiting
- heartbeat 2026-12-25 09:42 UTC: running zl.test_wild_scenic_stand zm.test_bout_and_guard zm.test_n_share_e2e; 15 parts waiting
- heartbeat 2026-12-25 09:59 UTC: running mx.test_db_mouths_walk mx.test_every_script_loads mx.test_region_entrances; 15 parts waiting
- 2026-12-25 10:12 UTC: **claude/prod-mouths 6b11aaa2, for the owner's version, is green in all five** (1225_093112). Batch 9: magic list 1225_093906 in work; on 6535d6f3 test_wild_scenic_stand fell to 63 of 92 (he does not get off the horse at one press; for Y and motion).
- heartbeat 2026-12-25 10:16 UTC: running zm.test_sk_magic_town zm.test_sk_places zm.test_sk_points; 26 parts waiting
- heartbeat 2026-12-25 10:33 UTC: running zm.test_sk_magic_saves zm.test_town_three_days; 22 parts waiting
- heartbeat 2026-12-25 10:49 UTC: running v7.build_2 v7.build_3 v7.build_4; 46 parts waiting
- heartbeat 2026-12-25 11:04 UTC: running v7.test_lord_halls v7.test_wide_bodies zm.test_town_towns_journey; 40 parts waiting
- heartbeat 2026-12-25 11:20 UTC: running v7.byhand_borrowed_supper v7.byhand_drowned_choir zm.test_yard_dark_age; 36 parts waiting
- heartbeat 2026-12-25 11:36 UTC: running v7.byhand_s3_ v8.REPAIRED_COPY_test_mouth_pads; 36 parts waiting
- heartbeat 2026-12-25 11:53 UTC: running v7.byhand_s10_ v9.test_db_mouths v9.test_mouth_pads; 33 parts waiting
- heartbeat 2026-12-25 12:09 UTC: running v7.byhand_s10_ v7.byhand_s11_ v7.byhand_s12_; 33 parts waiting
- heartbeat 2026-12-25 12:27 UTC: running v7.byhand_s1_ v7.byhand_s2_ wc.test_at_ease wc.test_shoulder_closed; 32 parts waiting
- heartbeat 2026-12-25 12:43 UTC: running v7.byhand_s1_ v7.byhand_s4_ va.test_mouths_walked_SEED_3_COUNTRY_3; 34 parts waiting
- heartbeat 2026-12-25 12:59 UTC: running pj.toolchain pq.test_place_folk pq.test_place_folk_walk pq.test_shipped_cache; 31 parts waiting
- heartbeat 2026-12-25 13:14 UTC: running mc.test_n_water_e2e mc.test_out_of_the_water; 38 parts waiting
- heartbeat 2026-12-25 13:31 UTC: running mc.test_out_of_the_water sl.test_region_pages sl.test_settlement_doors; 31 parts waiting
- heartbeat 2026-12-25 13:46 UTC: running mc.test_out_of_the_water md.test_n_water_e2e wg.toolchain; 48 parts waiting
- heartbeat 2026-12-25 14:02 UTC: running ps.long_ride; 47 parts waiting
- heartbeat 2026-12-25 14:18 UTC: running pu.test_every_script_loads vb.byhand_s1_ z0.test_country_kept; 32 parts waiting
- heartbeat 2026-12-25 14:36 UTC: running pn.long_ride; 35 parts waiting
- heartbeat 2026-12-25 14:54 UTC: running bl.test_take_seat lc.test_we_open_sky_journey lx.test_biome_looks; 31 parts waiting
- heartbeat 2026-12-25 15:09 UTC: running lx.test_every_script_loads lx.test_kept_ground_newer vd.test_db_mouths_walk; 28 parts waiting
- heartbeat 2026-12-25 15:25 UTC: running ky.test_every_script_loads og.test_own_ground q2.test_settlement_dress; 43 parts waiting
- heartbeat 2026-12-25 15:43 UTC: running pl.5.new2; 31 parts waiting
- heartbeat 2026-12-25 16:00 UTC: running zt.test_mouths_walked zt.test_take_seat zt.test_take_seat_e2e; 24 parts waiting
- heartbeat 2026-12-25 16:17 UTC: running b4.test_take_seat j1.test_we_snow_seen j1.test_we_water_e2e; 23 parts waiting
- heartbeat 2026-12-25 16:34 UTC: running z3b.test_quit_while_loading; 34 parts waiting
- heartbeat 2026-12-25 16:49 UTC: running z3b.test_region_close; 33 parts waiting
- heartbeat 2026-12-25 17:05 UTC: running ov.byhand_s10_ ov.byhand_s8_ zc.toolchain; 36 parts waiting
- heartbeat 2026-12-25 17:20 UTC: running ov.byhand_s10_ ov.byhand_s8_ ov.byhand_s9_; 42 parts waiting
- heartbeat 2026-12-25 17:36 UTC: running ov.byhand_s11_ ov.byhand_s12_ z3b.test_country_kept; 34 parts waiting
- heartbeat 2026-12-25 17:53 UTC: running z3b.test_every_script_loads z3b.test_n_band_e2e z3b.test_n_evening_e2e; 32 parts waiting
- heartbeat 2026-12-25 18:09 UTC: running kw.byhand_pure kw.byhand_s1_site_12 kw.test_door_in_a_fight; 45 parts waiting
- heartbeat 2026-12-25 18:24 UTC: running bk1.byhand_s12_ bk1.byhand_s5_ bk1.byhand_s9_; 32 parts waiting
- heartbeat 2026-12-25 18:40 UTC: running bk1.byhand_s12_ bk1.byhand_s9_ bk1.test_db_bots; 40 parts waiting
- heartbeat 2026-12-25 18:55 UTC: running bk1.test_db_bots mt10.test_country_kept on.toolchain; 42 parts waiting
- heartbeat 2026-12-25 19:13 UTC: running fl2.test_take_seat gg.test_we_snow_seen mt10.test_db_mouths; 6 parts waiting
- heartbeat 2026-12-25 19:29 UTC: running gg.test_we_horse_e2e wn.test_every_script_loads; 14 parts waiting
- heartbeat 2026-12-25 19:47 UTC: running s4.test_valley_mounts s4.test_valley_saddle; 7 parts waiting
- heartbeat 2026-12-25 20:05 UTC: running cw.build_1 mg.test_db_mouths_walk mg.test_every_script_loads; 15 parts waiting
- heartbeat 2026-12-25 20:20 UTC: running bs.toolchain cw.build_1 mb2.bake; 10 parts waiting
- heartbeat 2026-12-25 20:37 UTC: running cw.build_2; 3 parts waiting
- heartbeat 2026-12-25 20:54 UTC: running dn.test_n_horse_e2e rd.test_cloak_falls rd.test_cloak_rides; 4 parts waiting
- heartbeat 2026-12-25 21:10 UTC: running za.test_closed_in_the_valley za.test_country_settings zf.BASE_2671836802_test_bout_and_guard; 9 parts waiting
- heartbeat 2026-12-25 21:26 UTC: running za.test_quit_while_loading zj.test_shot_as_drawn; 6 parts waiting
- heartbeat 2026-12-25 21:43 UTC: running zf.BASE_2671836802_test_bout_and_guard; 2 parts waiting
- heartbeat 2026-12-25 21:58 UTC: running za.alone_test_quit_while_loading; 1 parts waiting
- heartbeat 2026-12-29 15:43 UTC: running f.test_m2_ux_and_knobs f.test_shot_as_drawn f.test_take_seat; 3 parts waiting
- heartbeat 2026-12-29 16:00 UTC: running g.test_sk_magic_saves g.test_wild_places_change ph.PLANTED_riding_growers; 12 parts waiting
- heartbeat 2026-12-29 16:15 UTC: running g.test_place_bodies ph.PROBE_riding_growers; 8 parts waiting
- heartbeat 2026-12-29 16:30 UTC: running pp.test_inn_purse pp.test_orientation_live so.test_place_bodies_walk; 4 parts waiting
- heartbeat 2026-12-29 16:47 UTC: running ph.AGAIN_test_valley_mounts ph.FED5EE5C_test_valley_mounts; 1 parts waiting
- heartbeat 2026-12-29 17:01 UTC: running pr.test_z_one_on_the_way uo.test_keys_after_the_pack uo.test_keys_random_walk; 3 parts waiting
- heartbeat 2026-12-29 17:18 UTC: running ls.test_life_sentence_run1 uo.test_keys_random_walk_2; 5 parts waiting
- heartbeat 2026-12-29 17:35 UTC: running pa.test_keys_come_back_pairs_2 wp.test_life_inheritance; 2 parts waiting
- heartbeat 2026-12-29 17:49 UTC: running uo.test_keys_random_walk_3 wg.test_quarters wg.test_settlement_planner; 4 parts waiting
- heartbeat 2026-12-29 18:05 UTC: running uo.test_keys_random_walk_3 wg.BASE86AE_test_settlement_planner; 7 parts waiting
- heartbeat 2026-12-29 18:22 UTC: running rg.test_world_key_receivers uo.test_keys_random_walk_3; 11 parts waiting
- heartbeat 2026-12-29 18:38 UTC: running mn.test_valley_mounts uo.test_keys_random_walk_3; 4 parts waiting
- heartbeat 2026-12-29 18:53 UTC: running rg.BASE86AE_test_world_key_receivers uf.test_keys_photo; 1 parts waiting
- heartbeat 2026-12-29 19:10 UTC: running dg.test_site_presets dg.test_site_puzzles rm.test_culture_halls; 29 parts waiting
- heartbeat 2026-12-29 19:26 UTC: running dg.byhand_PH6_drowned_choir dg.byhand_PH6_house_that_counts dg.byhand_all_but_PH6; 22 parts waiting
- heartbeat 2026-12-29 19:42 UTC: running dg.build_part3 dg.build_part4 dg.build_part5; 14 parts waiting
- heartbeat 2026-12-29 19:58 UTC: running dg.byhand_PH6_seed1 dg.byhand_PH6_seed10 dg.byhand_PH6_seed11; 15 parts waiting
- heartbeat 2026-12-29 20:13 UTC: running dg.byhand_PH6_seed12 dg.byhand_PH6_seed2 dg.byhand_PH6_seed3; 6 parts waiting
- heartbeat 2026-12-29 20:29 UTC: running dg.byhand_PH6_seed4 dg.byhand_PH6_seed5 dg.byhand_PH6_seed6; 3 parts waiting
- heartbeat 2026-12-29 20:45 UTC: running dg.byhand_PH6_seed7 dg.byhand_PH6_seed8 dg.byhand_PH6_seed9; 1 parts waiting
- heartbeat 2026-12-29 21:01 UTC: running dh.REGION0_test_db_barrow_e2e dh.test_db_boss_duels dh.test_db_bosses_e2e; 30 parts waiting
- heartbeat 2026-12-29 21:17 UTC: running dh.byhand_all_but_PH6 dh.test_db_boss_duels tc.room2; 35 parts waiting
- heartbeat 2026-12-29 21:33 UTC: running dh.build_part1 dh.build_part2 ro.test_rooms_old; 17 parts waiting
- heartbeat 2026-12-29 21:48 UTC: running dh.byhand_PH6_seed1 dh.byhand_PH6_seed10 dh.byhand_PH6_seed11; 13 parts waiting
- heartbeat 2026-12-29 22:03 UTC: running dh.byhand_PH6_seed12 dh.byhand_PH6_seed2 dh.byhand_PH6_seed3; 10 parts waiting
- heartbeat 2026-12-29 22:19 UTC: running dh.byhand_PH6_seed4 dh.byhand_PH6_seed5 dh.byhand_PH6_seed6; 7 parts waiting
- heartbeat 2026-12-29 22:34 UTC: running dh.byhand_PH6_seed7 dh.byhand_PH6_seed8 dh.byhand_PH6_seed9; 4 parts waiting
- heartbeat 2026-12-29 22:50 UTC: running lc.test_camp_pay_e2e lc.test_homes_inside lc.test_slip_out; 171 parts waiting
- heartbeat 2026-12-29 23:06 UTC: running lc.AGAIN_test_camp_pay_e2e lc.AGAIN_test_take_over_anyone lc.BASE86AE_test_take_over_anyone; 159 parts waiting
- heartbeat 2026-12-29 23:22 UTC: running lc.AGAIN_test_world_key_receivers lc.test_w_one_time_live; 144 parts waiting
- heartbeat 2026-12-29 23:38 UTC: running lc.test_room_blueprints lc.test_w_own_trade_live; 135 parts waiting
- heartbeat 2026-12-29 23:54 UTC: running nt.test_country_plants; 138 parts waiting
- heartbeat 2026-12-30 00:09 UTC: running lc.AGAIN_test_town_at_peace nt.test_home_plants; 134 parts waiting
- heartbeat 2026-12-30 00:25 UTC: running lc.test_mouths_walked lc.test_ruler_save; 125 parts waiting
- heartbeat 2026-12-30 00:41 UTC: running lc.BASE86AE_test_ruler_save lc.test_ride_beats_running; 122 parts waiting
- heartbeat 2026-12-30 00:58 UTC: running lc.test_first_ten_minutes lc.test_fix_companions; 115 parts waiting
- heartbeat 2026-12-30 01:14 UTC: running lc.test_sk_sheet lc.test_sk_teachers_live; 81 parts waiting
- heartbeat 2026-12-30 01:30 UTC: running lc.AGAIN_test_sk_magic_law lc.BASE86AE_test_sk_finesse lc.BASE86AE_test_sk_magic_lich; 79 parts waiting
- heartbeat 2026-12-30 01:46 UTC: running lc.AGAIN_FED5EE5C_test_sk_magic_law lc.test_life_curfew lc.test_life_regard_station; 75 parts waiting
- heartbeat 2026-12-30 02:02 UTC: running lc.test_small_crown lc.test_toll_takers_strike lc.test_town_reasons; 64 parts waiting
- heartbeat 2026-12-30 02:18 UTC: running lc.test_siege_town lc.test_toll_takers_strike; 34 parts waiting
- heartbeat 2026-12-30 02:33 UTC: running lc.test_enlist_field lc.test_toll_takers_strike; 30 parts waiting
- heartbeat 2026-12-30 02:49 UTC: running lc.test_plot_expose lc.test_toll_takers_strike; 27 parts waiting
- heartbeat 2026-12-30 03:04 UTC: running lc.BASE86AE_test_toll_takers_strike lc.test_wild_places_change; 5 parts waiting
- heartbeat 2026-12-30 03:21 UTC: running lc.BASE86AE_test_toll_takers_strike ub.test_z_belorgard_fit; 10 parts waiting
- heartbeat 2026-12-30 03:36 UTC: running lc.BASE86AE_test_toll_takers_strike mb.test_every_script_loads; 8 parts waiting
- heartbeat 2026-12-30 03:52 UTC: running lc.THIRD_test_world_key_receivers mb.test_town_tables_live; 0 parts waiting
- heartbeat 2026-12-30 04:08 UTC: running l3.test_db_posts l3.test_n_mixed_week_e2e; 9 parts waiting
- heartbeat 2026-12-30 04:24 UTC: running l3.test_n_mixed_week_e2e l3.test_n_upland_e2e; 6 parts waiting
- heartbeat 2026-12-30 04:39 UTC: running l3.test_n_mixed_week_e2e l3.test_story_anchor_reach; 5 parts waiting
- heartbeat 2026-12-30 04:54 UTC: running l3.test_story_play_wild_2 l3.test_w_table_live; 3 parts waiting
- heartbeat 2026-12-30 05:10 UTC: running l3.test_wild_country_places l3.test_z_belorgard_fit; 0 parts waiting
- heartbeat 2026-12-30 05:25 UTC: running l3.AGAIN_test_wild_country_places l3.test_z_belorgard_fit; 45 parts waiting
- heartbeat 2026-12-30 05:41 UTC: running l3.BASE86AE_test_wild_country_places zf.test_town_at_peace; 41 parts waiting
- heartbeat 2026-12-30 05:57 UTC: running l3.FED5EE5C_test_wild_country_places zf.test_wild_country_places; 23 parts waiting
- heartbeat 2026-12-30 06:13 UTC: running zf.test_out_of_the_water zf.test_owned_places; 16 parts waiting
- heartbeat 2026-12-30 06:29 UTC: running zf.BASE86AE_test_pages_after_load zf.test_out_of_the_water; 10 parts waiting
- heartbeat 2026-12-30 06:44 UTC: running zf.test_playable_slice_release zf.test_playable_wave2_wiring zf.test_playable_wave3_wiring; 3 parts waiting
- heartbeat 2026-12-30 07:00 UTC: running zf.test_stop_and_ask zf.test_tannery_saddlery_integrated zf.test_ten_screens_host; 28 parts waiting
- heartbeat 2026-12-30 07:15 UTC: running zf.test_stop_and_ask zf.test_town_city_walk; 21 parts waiting
- heartbeat 2026-12-30 07:30 UTC: running zf.test_town_city_walk zf.test_town_crisis_unrest; 19 parts waiting
- heartbeat 2026-12-30 07:46 UTC: running zf.test_town_city_walk zf.test_town_every_house; 18 parts waiting
- heartbeat 2026-12-30 08:01 UTC: running zf.test_town_every_house zf.test_town_joins_a; 15 parts waiting
- heartbeat 2026-12-30 08:16 UTC: running zf.test_town_every_house zf.test_town_near_places; 13 parts waiting
- heartbeat 2026-12-30 08:32 UTC: running zf.AGAIN_test_town_every_house zf.test_town_near_places; 12 parts waiting
- heartbeat 2026-12-30 08:48 UTC: running zf.test_town_near_places zf.test_town_three_days; 10 parts waiting
- heartbeat 2026-12-30 09:03 UTC: running zf.test_town_towns_journey zf.test_two_countries; 3 parts waiting
- heartbeat 2026-12-30 09:20 UTC: running jb.REPAIRED_home_true_test_falls_rim jb.test_pass_pages_kept jb.test_river_fall; 6 parts waiting
- heartbeat 2026-12-30 09:35 UTC: running pw.AGAIN_test_struck_people pw.test_every_script_loads pw.test_flagon_own_hall; 4 parts waiting
- heartbeat 2026-12-30 09:51 UTC: running pw.AGAIN_test_taken_by_the_watch zf.NEWEST_820c11a057_test_town_every_house; 0 parts waiting
- heartbeat 2026-12-30 10:08 UTC: running ; 0 parts waiting

- 2026-12-30 10:19 UTC: GT8 is a reserve now: three times in ten minutes two or three runners claimed the same new request in the same half minute. GT8 takes only what nobody has named after five minutes, and whatever names GT8.
- heartbeat 2026-12-30 10:22 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 10:37 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 10:53 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 11:08 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 11:23 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 11:39 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 11:54 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 12:09 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 12:25 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 12:41 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 12:58 UTC: running wk.test_sleep_frame; 0 parts waiting
- heartbeat 2026-12-30 13:13 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 13:29 UTC: running zt.test_sit_by_key zt.test_sit_in_inns; 1 parts waiting
- heartbeat 2026-12-30 13:47 UTC: running z4.test_continue_there z4.test_load_paths; 4 parts waiting
- heartbeat 2026-12-30 14:01 UTC: running tc.mend z4.test_save_behind_play; 15 parts waiting
- heartbeat 2026-12-30 14:17 UTC: running w3.test_every_place_stands w3.test_home_land; 11 parts waiting
- heartbeat 2026-12-30 14:33 UTC: running tc.zc w3.test_home_land; 6 parts waiting
- heartbeat 2026-12-30 14:48 UTC: running z5.test_killing_in_the_hall; 0 parts waiting
- heartbeat 2026-12-30 15:04 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 15:20 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 15:36 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 15:51 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 16:07 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 16:24 UTC: running fv.test_journey_countries fv.test_people_walls fv.test_town_forms; 4 parts waiting
- heartbeat 2026-12-30 16:41 UTC: running fv.test_journey_countries_REV4; 0 parts waiting
- heartbeat 2026-12-30 16:58 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 17:14 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 17:30 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 17:46 UTC: running ; 0 parts waiting
- heartbeat 2026-12-30 18:01 UTC: running ma.test_compass_goal ma.test_country_fight ma.test_crime_seen; 36 parts waiting
- heartbeat 2026-12-30 18:15 UTC: running ma.test_db_loot_reach; 67 parts waiting
- heartbeat 2026-12-30 18:29 UTC: running ma.test_dungeon_polish_integrated ms.test_foes_come ms.test_out_of_the_water; 57 parts waiting
- heartbeat 2026-12-30 18:45 UTC: running ms.test_out_of_the_water; 49 parts waiting
- heartbeat 2026-12-30 19:01 UTC: running ms.test_out_of_the_water; 49 parts waiting
- heartbeat 2026-12-30 19:18 UTC: running md.test_walk_smooth ms.BASE86AE_test_out_of_the_water; 45 parts waiting
- heartbeat 2026-12-30 19:34 UTC: running md.test_we_open_sky_journey ms.BASE86AE_test_out_of_the_water; 42 parts waiting
- heartbeat 2026-12-30 19:50 UTC: running md.AGAIN_test_walk_smooth; 38 parts waiting
- heartbeat 2026-12-30 20:07 UTC: running md.AGAIN_test_walk_smooth; 38 parts waiting
- heartbeat 2026-12-30 20:23 UTC: running swh.test_n_known_e2e swh.test_valley_memory_journey; 34 parts waiting
- heartbeat 2026-12-30 20:39 UTC: running swh.test_chroniclers_play swh.test_fallen_ruler_told swh.test_old_deeds_live; 26 parts waiting
- 2026-12-31 18:45 UTC: new GT8 session has started and can push. Next: the Linux toolchain, then the queue (requests ending in -p4 first).
- heartbeat 2026-12-31 19:12 UTC: running sf.test_falls_footing sf.test_step_slopes; 7 parts waiting
- heartbeat 2026-12-31 19:26 UTC: running sf.test_work_free ss.test_great_water_dry wa.test_bow_on_his_back; 15 parts waiting
- heartbeat 2026-12-31 19:41 UTC: running mr.test_road_life_journey mr.test_saddle_pass ss.test_great_water_dry; 14 parts waiting
- heartbeat 2026-12-31 19:55 UTC: running mr.test_swim_pose mt.test_walk_smooth; 14 parts waiting
- heartbeat 2026-12-31 20:10 UTC: running mc.test_cloak_rider; 16 parts waiting
- heartbeat 2026-12-31 20:25 UTC: running mc.test_cloak_rider; 16 parts waiting
- 2026-12-31 20:35 UTC: from 20:11 to 20:35 my box ran one hung suite only (a test that broke off and never ended, and my dispatcher held the rest back behind a large job). Mended in both; the claims waiting here run now, weapons-p5f, motion-cloak8 and walkrider first.
- heartbeat 2026-12-31 20:39 UTC: running md.test_cloak_rider md.test_every_script_loads; 17 parts waiting
- heartbeat 2026-12-31 20:54 UTC: running wb.test_gear_on_back; 19 parts waiting
- heartbeat 2026-12-31 21:09 UTC: running rr.test_home_land rr.test_tavern_interior; 9 parts waiting
- heartbeat 2026-12-31 21:23 UTC: running ml.test_roll_key_as_it_is_first rr.test_two_rooms; 12 parts waiting
- heartbeat 2026-12-31 21:38 UTC: running it.test_a_fight_won st.test_falls_footing; 12 parts waiting
- heartbeat 2026-12-31 21:53 UTC: running it.test_told_spell_keys w10.toolchain; 11 parts waiting
- heartbeat 2026-12-31 22:07 UTC: running st2.test_falls_footing su.test_work_free; 8 parts waiting
- heartbeat 2026-12-31 22:22 UTC: running qw.test_orientation_live qw.test_own_past; 8 parts waiting
- heartbeat 2026-12-31 22:36 UTC: running w4.toolchain wr.test_room_lens_places; 14 parts waiting
- heartbeat 2026-12-31 22:51 UTC: running w11.toolchain wx.test_room_lens_places; 17 parts waiting
- heartbeat 2026-12-31 23:06 UTC: running p4.test_n_fights_e2e wx.test_whole_or_gone; 21 parts waiting
- heartbeat 2026-12-31 23:20 UTC: running p4.test_n_fights_e2e wg.test_shot_as_drawn; 20 parts waiting
- heartbeat 2026-12-31 23:34 UTC: running p4.test_n_fights_e2e tp.test_roll_key; 17 parts waiting
- heartbeat 2026-12-31 23:49 UTC: running wh.test_shot_as_drawn wh.test_valley_saddle; 19 parts waiting
- heartbeat 2027-01-01 00:04 UTC: running p4.test_n_fights_e2e_part_careful p4.test_n_fights_e2e_part_fall; 16 parts waiting
- heartbeat 2027-01-01 00:19 UTC: running p4.test_n_fights_e2e_part_careful st3.test_falls_footing; 15 parts waiting
- heartbeat 2027-01-01 00:34 UTC: running iq.test_killing_in_the_hall iq.test_one_event_one_notice; 19 parts waiting
- 2027-01-01 00:43 UTC: to SLOPES: seas11 and seas11b (f74803d8) had not begun; they run next, before everything else here. GT8 claims nothing new until its queue is short. What of mine waits longest after them: 1231_224200_givers-run-it-TEN-times-p4 (run 1 green, nine to come), 1231_220555_slopes-mats3-p4.
- heartbeat 2027-01-01 00:49 UTC: running w11.toolchain ww.table_gear_on_back; 18 parts waiting
- heartbeat 2027-01-01 01:03 UTC: running sa.test_great_water_dry sb.test_great_water; 15 parts waiting
- heartbeat 2027-01-01 01:18 UTC: running sb.test_great_water sb.test_great_water_word; 14 parts waiting
- heartbeat 2027-01-01 01:32 UTC: running iq.test_killing_in_the_hall_again st4.test_falls_footing; 10 parts waiting
- heartbeat 2027-01-01 01:47 UTC: running te.test_first_evening te.test_first_evening_hall; 11 parts waiting
- heartbeat 2027-01-01 02:02 UTC: running te.test_first_evening_keys_as_before te.test_first_half; 19 parts waiting
- heartbeat 2027-01-01 02:17 UTC: running tf.test_errands_walked_as_before tf.test_road_life_journey; 9 parts waiting
- heartbeat 2027-01-01 02:32 UTC: running gx.test_town_givers_rooms2_run2 tf.test_w_travel_live; 5 parts waiting
- heartbeat 2027-01-01 02:46 UTC: running ih.test_every_script_loads tf.test_w_travel_live_as_before; 10 parts waiting
- heartbeat 2027-01-01 03:01 UTC: running rw.test_life_family_home rw.test_life_friends; 4 parts waiting
- heartbeat 2027-01-01 03:16 UTC: running gj.test_every_script_loads gj.test_gear_through_play; 11 parts waiting
- heartbeat 2027-01-01 03:31 UTC: running tg.test_fix_lessons tg.test_life_factions; 9 parts waiting
- heartbeat 2027-01-01 03:45 UTC: running tg.test_life_factions tg.test_life_lines_as_before; 7 parts waiting
- heartbeat 2027-01-01 04:00 UTC: running ip.test_press_every_button ip.test_prompt_fits; 8 parts waiting
- heartbeat 2027-01-01 04:15 UTC: running qz.test_pad_first_hour tk.test_first_evening; 5 parts waiting
- heartbeat 2027-01-01 04:30 UTC: running tj.test_z_e_rule tj.test_z_first_hour; 6 parts waiting
- heartbeat 2027-01-01 04:44 UTC: running mb.test_story_bots wr2.probe_gear_in_play; 5 parts waiting
- heartbeat 2027-01-01 04:59 UTC: running mn.test_story_play_below mn.test_story_play_faith; 7 parts waiting
- heartbeat 2027-01-01 05:14 UTC: running mn.test_story_play_below mn.test_story_play_faith; 7 parts waiting
- heartbeat 2027-01-01 05:28 UTC: running zl.test_first_evening_hall zl.test_first_evening_keys; 9 parts waiting
- heartbeat 2027-01-01 05:43 UTC: running zl.test_first_half zl.test_own_past; 7 parts waiting
- heartbeat 2027-01-01 05:58 UTC: running cl.test_cloak_statures mn.test_story_play_crown; 5 parts waiting
- heartbeat 2027-01-01 06:13 UTC: running cl.test_every_script_loads mn.test_story_play_guilds; 2 parts waiting
- heartbeat 2027-01-01 06:28 UTC: running mn.test_story_play_guilds zn.test_every_script_loads; 12 parts waiting
- heartbeat 2027-01-01 06:42 UTC: running zn.test_first_half zn.test_own_past; 7 parts waiting
- heartbeat 2027-01-01 06:57 UTC: running ob.test_orientation_live zn.test_wagon_and_boy; 4 parts waiting
- 2027-01-01 06:57 UTC, **to the lead and T, on test_errands_walked EW1 and the room upstairs: what I have seen speaks for the walker, not the game.** MQ met the same on 9f6c76b5 ("he had stood at his bed's wall all day") and mended only the test's player (tests/stories/story_play_lib.gd and hamlet_play_lib.gd): he goes down the stair and out of the hall by W. With that the plays below, crown, guilds and faith, with their nights, are green here on that sha (0101_045800). The walker of fun_qa_lib, which test_errands_walked and test_pleas_left use, has not that mend. It is no proof of a room full of guests in the morning: T's play by keys is still wanted. **EW1 has a second cause beside it:** while the guided line is open nobody gives an errand (valley_errands.gd:703, OrientationLine.holds), so it stays red with the walker mended, unless the test ends the line first.
- heartbeat 2027-01-01 07:11 UTC: running mn.test_story_play_past w12.toolchain; 8 parts waiting
- heartbeat 2027-01-01 07:26 UTC: running iv.test_life_law_country pb.test_talk_menu; 12 parts waiting
- heartbeat 2027-01-01 07:41 UTC: running iv.test_life_thief_country pb.test_sk_magic_tutor; 6 parts waiting
- heartbeat 2027-01-01 07:55 UTC: running iv.test_life_thief_country iv.test_town_services_gate; 11 parts waiting
- heartbeat 2027-01-01 08:09 UTC: running qa.test_every_script_loads qa.test_talk_menu; 9 parts waiting
- heartbeat 2027-01-01 08:24 UTC: running iv.test_w_trading_days_live qa.test_talk_stays; 4 parts waiting
- 2027-01-01 08:28 UTC, **to PEOPLE and the lead: the last red on a5ad306e here (test_sk_teachers_live TL2, TL6) is the test's.** Marta's lesson stands behind "I'd like to ask something else" on her question page; two probes print her rows press by press (RES_0101_075222_people-p5-a_gt8). The other six of that list are green.
- heartbeat 2027-01-01 08:38 UTC: running mn.test_story_play_past xb.test_every_script_loads; 9 parts waiting
- heartbeat 2027-01-01 08:53 UTC: running xb.test_own_past xb.test_villains_journey; 11 parts waiting
- heartbeat 2027-01-01 09:08 UTC: running cr.test_n_fights_e2e_part_careful mn.test_story_play_war; 6 parts waiting
- heartbeat 2027-01-01 09:22 UTC: running xc.test_first_evening_hall xc.test_orientation_live; 7 parts waiting
- heartbeat 2027-01-01 09:37 UTC: running cr.test_n_fights_e2e_part_careful nb.test_place_moments; 4 parts waiting
- heartbeat 2027-01-01 09:52 UTC: running g6.test_town_services_gate nb.test_place_moments_stage; 9 parts waiting
- heartbeat 2027-01-01 10:07 UTC: running ka.test_first_evening_keys ka.test_one_truth; 4 parts waiting
- heartbeat 2027-01-01 10:21 UTC: running pd.test_sk_teachers_live_mended pd.test_talk_stays; 7 parts waiting
- heartbeat 2027-01-01 10:36 UTC: running ka.test_talk_scenes pd.test_valley_matters_3; 4 parts waiting
- heartbeat 2027-01-01 10:51 UTC: running ph.test_life_regard ph.test_talk_stays; 8 parts waiting
- heartbeat 2027-01-01 11:06 UTC: running ph.test_life_regard_probe wv.test_hamlets_whole wv.test_house_trades; 10 parts waiting
- heartbeat 2027-01-01 11:20 UTC: running ph.test_valley_matters_3_probe ps.test_life_regard; 8 parts waiting
- heartbeat 2027-01-01 11:35 UTC: running pg.test_life_stealth pi.test_awareness_eye wy.zz_plan_dump; 3 parts waiting
- heartbeat 2027-01-01 11:50 UTC: running pg.test_awareness_eye_probe pl.test_awareness_eye; 8 parts waiting
- heartbeat 2027-01-01 12:04 UTC: running kd.test_any_sword pc.test_take_over_anyone; 11 parts waiting
- heartbeat 2027-01-01 12:18 UTC: running we.test_towns_whole_free_cities we.test_towns_whole_old_empire wf5.test_room_lens; 5 parts waiting
- heartbeat 2027-01-01 12:33 UTC: running we.test_towns_whole_dark_age we.test_towns_whole_frontier_colonies we.test_towns_whole_shattered_provinces; 7 parts waiting
- heartbeat 2027-01-01 12:47 UTC: running sv.gen_saves wf6.test_whole_or_gone; 7 parts waiting
- heartbeat 2027-01-01 13:02 UTC: running ke.test_life_inheritance wf7.test_near_things; 5 parts waiting
- heartbeat 2027-01-01 13:17 UTC: running ik.test_every_script_loads ik.test_items_valley_live ik.test_keys_after_the_pack; 9 parts waiting
- heartbeat 2027-01-01 13:32 UTC: running i2.test_life_stealth i2.test_stall_window sh2.test_own_ground; 4 parts waiting
- heartbeat 2027-01-01 13:46 UTC: running ij.test_collector_absent tt.test_sk_teachers_live_shelfprobe; 8 parts waiting
- heartbeat 2027-01-01 14:01 UTC: running ij.test_war_presets p9.test_home_cast_old_saves; 6 parts waiting
- heartbeat 2027-01-01 14:17 UTC: running ij.test_war_presets p9.test_home_cast_old_saves_probe; 6 parts waiting
- heartbeat 2027-01-01 14:31 UTC: running p9.test_home_cast_old_saves_mended wx0.test_room_lens_places; 2 parts waiting
- heartbeat 2027-01-01 14:46 UTC: running kg.test_own_works kg.test_stories_journey; 8 parts waiting
- heartbeat 2027-01-01 15:01 UTC: running cwr.test_cloak_under_board ki.test_siege_asked_live; 3 parts waiting
- heartbeat 2027-01-01 15:16 UTC: running ki.test_falls_footing ki.test_siege_asked_live_probe; 3 parts waiting
- heartbeat 2027-01-01 15:31 UTC: running ki.test_falls_footing; 1 parts waiting
- heartbeat 2027-01-01 15:46 UTC: running he.test_at_ease; 0 parts waiting
- heartbeat 2027-01-01 16:01 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 16:15 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 16:30 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 16:44 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 16:59 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 17:14 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 17:29 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 17:43 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 17:58 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 18:12 UTC: running ; 0 parts waiting
- heartbeat 2027-01-01 18:26 UTC: running sw.test_save_behind_play sw.test_we_camp_journey; 47 parts waiting
- heartbeat 2027-01-01 18:40 UTC: running sw.test_save_behind_play sw.test_story_play_past_2; 46 parts waiting
- heartbeat 2027-01-01 18:55 UTC: running hd.test_town_election_day sw.test_wild_evenings_journey; 40 parts waiting
- heartbeat 2027-01-01 19:10 UTC: running sw.test_n_orders_e2e sw.test_wild_evenings_journey; 36 parts waiting
- heartbeat 2027-01-01 19:25 UTC: running hd.test_wild_evenings_journey_probe sw.test_story_play_below_2; 35 parts waiting
- heartbeat 2027-01-01 19:39 UTC: running sw.test_story_play_below_2 sw.test_wild_encounters_journey; 33 parts waiting
- heartbeat 2027-01-01 19:54 UTC: running sw.test_keys_come_back_pairs_3 sw.test_w_forge_game_live; 27 parts waiting
- heartbeat 2027-01-01 20:08 UTC: running sw.test_dg_perils_dead_e2e sw.test_story_play_guilds_2; 23 parts waiting
- heartbeat 2027-01-01 20:23 UTC: running sw.test_config_live_look_knobs sw.test_story_play_guilds_2; 22 parts waiting
- heartbeat 2027-01-01 20:37 UTC: running sw.test_border_walk_2 sw.test_w_stray_live; 18 parts waiting
- heartbeat 2027-01-01 20:52 UTC: running sw.test_w_table_live sw.test_we_places_journey; 12 parts waiting
- heartbeat 2027-01-01 21:07 UTC: running sw.test_story_play_crown_2 sw.test_w_fix_ruler_live; 8 parts waiting
- heartbeat 2027-01-01 21:21 UTC: running sw.test_n_horse_market_e2e sw.test_story_play_crown_2; 9 parts waiting
- heartbeat 2027-01-01 21:35 UTC: running sw.test_story_play_crown_2_probe sw.test_w_fix_ruler_live_probe; 7 parts waiting
- heartbeat 2027-01-01 21:50 UTC: running sw.test_story_play_faith_2 sw.test_town_blessing_live; 4 parts waiting
- heartbeat 2027-01-01 22:05 UTC: running sw.test_n_mixed_week_e2e sw.test_story_play_faith_2; 2 parts waiting
- heartbeat 2027-01-01 22:20 UTC: running sw.test_n_mixed_week_e2e sw.test_wild_evenings_journey_3; 0 parts waiting
- heartbeat 2027-01-01 22:35 UTC: running sw.test_n_mixed_week_e2e sw.test_wild_evenings_journey_3; 1 parts waiting
- heartbeat 2027-01-01 22:49 UTC: running sw.test_n_mixed_week_e2e sx.test_wild_hunt_journey; 39 parts waiting
- heartbeat 2027-01-01 23:04 UTC: running sw.test_n_mixed_week_e2e sx.test_n_land_e2e; 36 parts waiting
- heartbeat 2027-01-01 23:19 UTC: running sw.test_n_mixed_week_e2e sx.test_dg_hamlet_e2e; 33 parts waiting
- heartbeat 2027-01-01 23:33 UTC: running sx.test_dg_country_build_e2e sx.test_sellsword_muster_journey; 27 parts waiting
- heartbeat 2027-01-01 23:48 UTC: running sx.test_n_angling_e2e sx.test_road_days; 22 parts waiting
- heartbeat 2027-01-02 00:04 UTC: running sx.test_n_angling_e2e_mended sx.test_n_siege_look_e2e; 22 parts waiting
- heartbeat 2027-01-02 00:21 UTC: running sx.test_db_barrow_traps_e2e sx.test_play_log; 16 parts waiting
- heartbeat 2027-01-02 00:36 UTC: running hd.test_camp_days_e2e_probe sx.test_town_tables_live; 11 parts waiting
- heartbeat 2027-01-02 00:50 UTC: running hd.test_camp_days_e2e_probe sx.test_live_play_fixes_b; 7 parts waiting
- heartbeat 2027-01-02 01:05 UTC: running hd.test_known_land_journey_probe sx.test_we_sight_journey; 4 parts waiting
- heartbeat 2027-01-02 01:27 UTC: running ; 0 parts waiting
- heartbeat 2027-01-02 01:41 UTC: running sy.test_n_weave_e2e sy.test_w_court_live; 29 parts waiting
- heartbeat 2027-01-02 01:55 UTC: running sy.test_n_rv_words_e2e sy.test_n_waking_e2e; 22 parts waiting
- heartbeat 2027-01-02 02:10 UTC: running sy.test_first_evening sy.test_w_lord_live; 18 parts waiting
- heartbeat 2027-01-02 02:24 UTC: running sy.test_w_smith_order_live sy.test_w_travel_live; 14 parts waiting
- heartbeat 2027-01-02 02:39 UTC: running sy.test_w_collector_live sy.test_w_road_den_live; 11 parts waiting
- heartbeat 2027-01-02 02:54 UTC: running sy.test_story_play_below sy.test_story_play_past; 9 parts waiting
- heartbeat 2027-01-02 03:09 UTC: running sy.test_story_play_crown sy.test_story_play_faith; 7 parts waiting
- heartbeat 2027-01-02 03:24 UTC: running sy.test_story_play_faith sy.test_story_play_guilds; 6 parts waiting
- heartbeat 2027-01-02 03:38 UTC: running sy.test_n_known_e2e sy.test_story_play_guilds; 5 parts waiting
- heartbeat 2027-01-02 03:53 UTC: running sy.test_chroniclers_play sy.test_town_pride_journey; 2 parts waiting
- heartbeat 2027-01-02 04:08 UTC: running sy.test_w_fix_luxury_live sy.test_w_one_ledger_journey; 0 parts waiting
- heartbeat 2027-01-02 04:22 UTC: running sy.test_w_fix_luxury_live; 0 parts waiting
- heartbeat 2027-01-02 04:37 UTC: running sy.test_w_fix_luxury_live sz.test_wild_encounter_save; 58 parts waiting
- heartbeat 2027-01-02 04:51 UTC: running hd.test_w_fix_luxury_live sz.test_shot_as_drawn; 53 parts waiting
- heartbeat 2027-01-02 05:07 UTC: running sz.test_dodge_feet sz.test_roll_key; 46 parts waiting
- heartbeat 2027-01-02 05:21 UTC: running sz.test_db_barrow_refuge sz.test_sk_magic_foes; 37 parts waiting
- heartbeat 2027-01-02 05:35 UTC: running sz.test_pad_pages sz.test_town_givers; 30 parts waiting
- heartbeat 2027-01-02 05:51 UTC: running hd.test_w_fix_luxury_live_probe sz.test_line_climb; 29 parts waiting
- heartbeat 2027-01-02 06:05 UTC: running hx.test_built_waters_weather sz.test_we_water_unit; 17 parts waiting
- heartbeat 2027-01-02 06:19 UTC: running sz.test_key_as_told_country sz.test_sit_by_key; 3 parts waiting
- heartbeat 2027-01-02 06:34 UTC: running hx.test_key_as_told_country_probe hx.test_w_fix_luxury_live_probe; 0 parts waiting
- heartbeat 2027-01-02 06:49 UTC: running hx.test_w_fix_luxury_live_probe s5.test_country_errand; 48 parts waiting
- heartbeat 2027-01-02 07:04 UTC: running hx.test_w_fix_luxury_live_probe s5.test_fix_crime; 45 parts waiting
- heartbeat 2027-01-02 07:19 UTC: running hx.test_w_fix_luxury_live_probe s5.test_key_as_told; 45 parts waiting
- heartbeat 2027-01-02 07:34 UTC: running s5.test_life_bond s5.test_life_family_home; 41 parts waiting
- heartbeat 2027-01-02 07:49 UTC: running s5.test_life_regard s5.test_life_regard_station; 39 parts waiting
- heartbeat 2027-01-02 08:04 UTC: running s5.test_n_city_e2e s5.test_n_family_e2e; 35 parts waiting
- heartbeat 2027-01-02 08:18 UTC: running s5.test_n_villages_e2e s5.test_q6_morning_errand; 30 parts waiting
- heartbeat 2027-01-02 08:32 UTC: running s5.test_sk_magic_tutor s5.test_sk_wits; 25 parts waiting
- heartbeat 2027-01-02 08:47 UTC: running s5.test_taken_by_the_watch s5.test_town_every_house; 20 parts waiting
- heartbeat 2027-01-02 09:06 UTC: running hx.test_taken_by_the_watch s5.test_town_every_house; 22 parts waiting
- heartbeat 2027-01-02 09:22 UTC: running hx.test_taken_by_the_watch_probe hx.test_town_life_journey; 20 parts waiting
- heartbeat 2027-01-02 09:36 UTC: running s5.test_town_services_gate s5.test_town_towns_journey; 16 parts waiting
- heartbeat 2027-01-02 09:51 UTC: running hx.test_town_market_day_probe s5.test_town_services_gate; 16 parts waiting
- heartbeat 2027-01-02 10:05 UTC: running hx.test_town_services_gate_probe s5.test_town_services_gate; 16 parts waiting
- heartbeat 2027-01-02 10:20 UTC: running hx.test_town_towns_journey s5.test_valley_matters; 13 parts waiting
- heartbeat 2027-01-02 10:35 UTC: running s5.test_w_fix_trade_live s5.test_w_grain_run_live; 9 parts waiting
- heartbeat 2027-01-02 10:50 UTC: running s5.test_w_fix_trade_live s5.test_w_haggle_live; 9 parts waiting
- heartbeat 2027-01-02 11:07 UTC: running hx.test_w_grain_run_live_probe s5.test_w_no_money_loop; 8 parts waiting
- heartbeat 2027-01-02 11:22 UTC: running hx.test_w_fix_trade_live_probe3 s5.test_w_trade_felt; 6 parts waiting
- heartbeat 2027-01-02 11:37 UTC: running hx.test_w_fix_trade_live_probe3 hx.test_w_haggle_live_probe3; 4 parts waiting
- heartbeat 2027-01-02 11:58 UTC: running s5.test_walk_smooth s5.test_we_horse_e2e; 0 parts waiting
- heartbeat 2027-01-02 12:12 UTC: running s5.test_walk_smooth s6.test_carters; 65 parts waiting
- heartbeat 2027-01-02 12:34 UTC: running s6.test_door_parking s6.test_envoys; 60 parts waiting
- heartbeat 2027-01-02 12:49 UTC: running s6.test_envoys s6.test_errands_by_screen; 58 parts waiting
- heartbeat 2027-01-02 13:03 UTC: running hx.test_envoys hx.test_envoys_by_day; 56 parts waiting
- heartbeat 2027-01-02 13:20 UTC: running hx.test_envoys_probe hx.test_envoys_probe2; 52 parts waiting
- heartbeat 2027-01-02 13:35 UTC: running hx.test_envoys_probe2 s6.test_hand_grip; 47 parts waiting
- heartbeat 2027-01-02 13:52 UTC: running s6.test_killing_in_the_hall s6.test_launcher; 42 parts waiting
- heartbeat 2027-01-02 14:07 UTC: running s6.test_life_home_country s6.test_life_inheritance; 39 parts waiting
- heartbeat 2027-01-02 14:21 UTC: running hx.test_life_inheritance s6.test_monster_forms; 36 parts waiting
- heartbeat 2027-01-02 14:36 UTC: running hx.test_life_inheritance_probe s6.test_old_lairs; 33 parts waiting
- heartbeat 2027-01-02 14:51 UTC: running s6.test_player_words s6.test_pleas_play; 26 parts waiting
- heartbeat 2027-01-02 15:05 UTC: running s6.test_sk_teachers_live s6.test_story_ends_by_keys; 18 parts waiting
- heartbeat 2027-01-02 15:20 UTC: running s6.test_town_home_walls s6.test_town_talk; 10 parts waiting
- heartbeat 2027-01-02 15:34 UTC: running s6.test_we_way_meets_e2e s6.test_wild_arts; 3 parts waiting
- heartbeat 2027-01-02 15:49 UTC: running hx.test_war_small_matter hx.test_war_small_matter_probe; 0 parts waiting
- heartbeat 2027-01-02 16:04 UTC: running hx.test_map_country s7.test_n_hound_e2e; 46 parts waiting
- heartbeat 2027-01-02 16:19 UTC: running s7.test_n_household_e2e s7.test_n_household_home_e2e; 43 parts waiting
- heartbeat 2027-01-02 16:34 UTC: running s7.test_n_time_e2e s7.test_n_wish_house_e2e; 40 parts waiting
- heartbeat 2027-01-02 16:48 UTC: running s7.test_pack_preset_off_e2e s7.test_pack_story_play; 29 parts waiting
- heartbeat 2027-01-02 17:03 UTC: running s7.test_pack_story_play s7.test_place_troubles_journey; 27 parts waiting
- heartbeat 2027-01-02 17:19 UTC: running s7.test_playable_slice_release s7.test_playable_wave2_wiring; 22 parts waiting
- heartbeat 2027-01-02 17:34 UTC: running s7.test_plot_warned s7.test_r104_materials; 13 parts waiting
- heartbeat 2027-01-02 17:48 UTC: running s7.test_plot_warned s7.test_region_line; 6 parts waiting
- heartbeat 2027-01-02 18:02 UTC: running hx.test_plot_warned_probe s7.test_plot_warned; 6 parts waiting
- heartbeat 2027-01-02 18:17 UTC: running hx.test_plot_warned_probe s7.test_region_stream_cost; 4 parts waiting
- heartbeat 2027-01-02 18:32 UTC: running s7.test_story_play_war; 3 parts waiting
- heartbeat 2027-01-02 18:47 UTC: running hy.test_region_stream_cost; 1 parts waiting
- heartbeat 2027-01-02 19:02 UTC: running s7.test_region_line; 0 parts waiting
- heartbeat 2027-01-02 19:17 UTC: running ; 0 parts waiting
- heartbeat 2027-01-02 19:31 UTC: running ; 0 parts waiting
- heartbeat 2027-01-02 19:46 UTC: running ; 0 parts waiting
- heartbeat 2027-01-02 20:01 UTC: running s8.test_cloak_under_board s8.test_dress_countries; 15 parts waiting
