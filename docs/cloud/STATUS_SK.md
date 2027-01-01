# STATUS SK (cloud lead SK: skill trees in the shape of Bannerlord; now MAGIC)

## HANDOFF 1 January 2027, evening of this account (written 15:00 UTC; begin here, it wins over everything below)
**SK's work is the join of the batch after ("2c"): one tree out of every lane's READY branches.** Z is its gate when SK writes READY, and keeps 2b (STATUS_Z); nothing of 2b is SK's.

### 1. Branches
| Branch, full sha | State | What it is |
|---|---|---|
| **`claude/cloud-sk-after` 070e4a28fa92e4833e1922d8347274d614a642f9** | **NOT READY, whole but for the list in 2** | base: the named head 66d7fd8655. Every branch of the table below (38 rows) is in it |
| **`claude/cloud-sk-after-pr` bb3ea0100e5c7498784a434961a994b9eb49c830** | **WIP, the next step** | a tip of the one above with MQ's `cloud-mq-large` 7e5575dad4 joined into PR's story engine. Its last commit is a test, **not run**. Verdicts: 2b below |

**070e4a28fa needs:** the Chronicle's library (`chronicle/` changed: W's bearer and march, PR's batch 13 and 14; schema 339 knobs), `--import` (new classes), the figure library (MOTION's cloak), the shipped caches. **I baked nothing. Nothing is GPU-verified, nothing ran on Windows.**

**Green on exactly 070e4a28fa** (one run each): every_script_loads (4489), war_recall, two_cards_a_door, talk_menu, stall_window, n_city_day, own_life; at the runners: first_evening_keys, talk_scenes, first_lesson, sk_ways, quest_where, every_store_read_back, errands_walked, compass_goal, own_works, stories_journey, story_season, we_shelter_journey, gear_on_back, cloak_rider.
**Green on an older tip** (8c18115ad0, c3bf45a37f, 662c16fbd1, 64174805; many joins came after): sk_acts, sk_acts_rules, sk_teachers_live TL8 to TL10, told_in_play, one_truth, first_evening_hall, every_foe_hurts, foe_ford, wolves_wary, life_law, life_inheritance, home_visits, home_walls, place_moments, place_word, any_sword, every_aim_has_a_place, story_engine, hall_sounds, siege_task, envoy_bearer, work_free, stairs_walked, falls_rim, falls_footing, place_moments_stage, land_killed, road_life_journey, road_killed_country, beast_alarm, run_arms, country_errand, map_stall, sk_magic_tutor, trade_window, counter_deal, staples, n_house_doors, n_own_tasks.

### 2. Half done
**a. Red on 070e4a28fa, each with its cause and owner**
1. **A hitch a player meets, found by GT6, NOT CURED, first of all (X, or PEOPLE).** Who begins in an existing life and stands still before he has heard the one who comes to him: 84 to 260 ms a frame, headless. `TalkFirst` asks several times a second who would speak first, and for it `TalkScenes.first_keys` works out everything that presses in the town anew. Cure tried and proved by GT6 on a copy (12 to 25 ms; 13 without such a life): `OwnLifeFacts.rows` kept for the Chronicle's minute, and `first_keys` kept for the minute and until a scene of his changes; the lines stand in `gate/RES_0101_094651_sk-after-c_gt6.md`. **With it `test_siege_town` is green (20 of 20), and most likely `test_war_march` too (8 red: the battle does not end in the test's 240 s).** To weigh: whose word falls due within the minute comes up to a minute of the town's clock later.
2. `test_sk_perks_felt` PF1: **the test's, mine.** The wall it finds first (2.23 m) everybody climbs now; the perk shows only in time and wind. It must go on to a wall that he cannot climb without it (`_the_climb`: try each of `high` WITHOUT the perk first).
3. `test_one_truth` OT8: 90 frames after he went below the aim cannot be read; afterwards it can. QUESTS.
4. `test_orientation_live` OL6: now and then 110 coppers are missing at the end of the first line; once red, twice green. Cause not known: GT5's page `RES_0101_135755_sk-after-f_gt5`. QUESTS.
5. `test_siege_own_town`, two FALL rows: older, known since 25 December. U.
6. `test_first_looks` FL1, eight files: NATURE `nature_spindrift`, `poi_fall`, `trodden_way` (shaders), `poi_green.gd`, `poi_water.gd`; CREATURES `grave_dress.gd`, `wild_smoke.gd` and its shader. Letters are out.
7. Tools list on a tip just before (afa7445b05, 111 of 120): theme_lint and its test, voice_lint (INTERFACE's files); **op_lint: `world/grammar/voxel_craft.gd` 1050, an open `*` in worker code, can crash (came with SLOPES or Y's join of NATURE)**; copy_write_lint: `test_field_wall.gd` 62 (NATURE); dll_lint twice (the PC's library). signal_fit was red only by my clashed pick, which 070e4a28fa cures. Not run again whole.

**b. `cloud-sk-after-pr` bb3ea0100e: MQ's large lines in PR's story engine** (by a worker's report; I have not run it myself)
- **Settled so:** a season line that is due comes first, but not in the week after a great line; then what grew out of his own deed (it needs no other cause); then the lines that wait for their cause; nothing else while a great line is open or in the week after. `morning`, `after`, `month` and the short words all stand; `goes_on` is in. A village's matter is the road's by its trade, else the world's draw. `matters.json` and the lines joined as data, leaf by leaf: nothing of either side is missing. In war.json the next steps stay PR's "fires" and "ditch".
- **Green on the merge** (f51304314e to 56de8505d4): every_script_loads, story_lines, story_engine, story_theme_words, hands, hours, hamlet_book, story_town, stories_journey, goal_deeds. **On PR's batch before it:** `chronicle_ci.sh` whole at ca5a914775, goldens 18 of 18 and nothing blessed; town_riot, town_trial, town_works, own_works, wishes_live 56, errands, free_goal.
- **Red:** `test_story_season` SS02a, SS03: PR asks for four great lines in ten days, MQ's newer rule gives a week's rest and the War only in a realm at war; the last commit changes the test to that and **was never run, not even loaded**. `test_story_marks` MK4: the Crown's stocks at the granary (-3.0, -1.5) stand on one_street's mark (-2.7, -0.7); one must move (`-- find sights` gives a free spot). `goal_deeds` GD4, GD5 turn by the minute.
- **Never run:** on the merge town_trial, the pleas, wishes, errands, quest_where, talk_menu, hamlet_board, the whole tools list; on either hamlet_play, hamlet_road, hamlet_gifts, pleas_live, pleas_play, riot_home, the plays of the great lines.
- Questions to MQ and PR stand in their INBOX, 15:10 UTC.

**The very next step:** merge `claude/cloud-sk-after-pr` into `claude/cloud-sk-after`, run every_script_loads, story_lines, story_engine, story_season, hamlet_book, stories_journey; then 2a.1 and 2a.2; then the READY branches that wait, below; then the tools list, the sweep of 4, and READY to Z.

**c. READY and not in yet, in this order**
| Branch, sha | Remark |
|---|---|
| PEOPLE `prod-people-p5-ready` 1a87d2ffe28a40c167497e36eee0d8f5be7c98cd | one clash, `talk_menu.gd`, the `continue` for what was said today: keep the join's. Ranks: PEOPLE's table with `rumour_end` 8 (U), `horse` 5 (WE), `deed_consequence` 19 (W), `owed` 4 (PR) |
| PR `cloud-pr-duty` 24dba77c122b1665b178327bc9695fb0b4b2cf4f | holds `cloud-pr-bed`, which is in |
| W `cloud-w-grain-steps` c075351c3e1f3ddc9a811248d02d417c34ff56be | `test_carters` CA7 red there and on right-town, cause not known |
| PERF `prod-perf-ends-p4` bbaf2efb0f | READY for 2b; comes with 2b or here |
| what 2b holds beyond 66d7fd8655 | see STATUS_Z |
**Not READY by their authors:** AU `cloud-au-peoples`, DB `cloud-db-heard`, MQ `cloud-mq-ledger` and `-envoy`, WORLDGEN `prod-worldgen-five` (number 5 wants its own base), CT's recipe, INTERFACE's `prod-interface-p4` past 53176197a0, MOTION's seat with a shield, WEAPONS' lens and sword, SLOPES' waterhole, CREATURES' crag.

### 3. Orders received and not done, in order
1. The join of the batch after, to READY (the lead, 08:52 UTC): no clash settled by one side; each joined file compared with both parents; every script after each join.
2. Ranks of the talk's menu only from PEOPLE's table (10:35). 3. What is given to Z goes with a table of what ran. 4. INTERFACE's answer on the head of the skills page; longer walks with magic and bow (handoff of 06:03, below).

### 4. Still out at the runners, all on 070e4a28fa
REQ_0101_135755_sk-after-f (GT4, GT9: two to come), -g (GT8 one, GT5 nine: town_riot, town_trial, town_works, first_seeds, n_evening_e2e, valley_memory_journey, world_opening, fallen_ruler_told, hamlet_road, goal_deeds), -h (GT10, 15: the road, the killed, magic, bosses, ride_to_barrow), -i (GT6, GT7, GT8: law, stalls, body). On the older c3bf45a37f: -d and -e of 0101_115840, not worth finishing.

### 5. Never run, never seen
The whole core list on the join; any window, card or Windows; two players; the shipped caches against the new data; the first evening by the mouse on this tip. **To look at on the PC:** the house's row among the words of a stall's window (long names); the trodden way and the falls with NATURE's bodies; the cloak with WEAPONS' scabbard (`test_at_ease` had five red rows on 662c16fbd1, both lanes have the letter).
**Questions open to the lead:** none that hold the work.

### Traps
- Tools of the join: `docs/cloud/z/lost.py`, and in `docs/cloud/sk/join/`: `joincheck.py` (lines lost in a merge), `samefunc.py` (functions both sides changed), `dupdef.py` (one name twice in a script: **git does not see it, and the script does not load**), `rank3.py` (the one line of ranks, key by key), `gates.sh` (the tools list in shards), `q.sh` (suites with their own user folder).
- **Never `git commit -a` after a pick or a merge without looking for clash marks.** I did it once (afa7445b05) and pushed it; cured in 070e4a28fa.
- One game beside another worker's is all that 16 GB bear; three were killed for memory today.
- A suite green on its lane and red here is mostly one of: the talk's menu (rows behind "I have some questions"), the stall's one window (`tests/life/stall_hand.gd`), a ruler who wakes at six (move the hours with `ValleyOrientation.pass_minutes`, which moves sky and Chronicle both), a first line that holds the town back.


## THE JOIN OF THE BATCH AFTER: `claude/cloud-sk-after` (1 January, 09:05 UTC; newest, it wins over everything below)
New SK session, begun 08:52 UTC. **If another SK session runs, write it here and I yield.** Base: the named head 66d7fd8655. **Tip `claude/cloud-sk-after`, 13:55 UTC: NOT READY, and nearly whole: PR's batch 14 is in.** Every row of the table is in one tree.

**Green here or at the runners since 11:25** (on 8c18115ad0 or c3bf45a37f; the twelve joins of 13:50 came after): every script loads, **sk_acts whole (ACT1 and ACT7 were red for weeks), sk_acts_rules, sk_ways 19 of 19, sk_teachers_live TL8 to TL10, told_in_play, errands_walked with EW3**, every_foe_hurts, foe_ford, wolves_wary, life_law, life_inheritance, town_home_visits, town_home_walls, any_sword, every_aim_has_a_place, place_moments, place_word, story_engine, n_hunt_e2e; by Z: evening_by_mouse, bed_at_the_bar.
**Red, by name:** siege_town, three rows (W has the letter); two_cards_a_door TC2 and sk_perks_felt PF1 (the tests', mended, run next); player_words PW11 (an old number, mended); first_looks FL1 (NATURE's five files and CREATURES' grave_dress and wild_smoke); theme_lint and voice_lint (INTERFACE's files); dll_lint (the PC's library). war_recall: killed here for want of memory, green with W; runs again.
**The tools list** on b2011ff804: 114 of 120; the six are theme_lint (2), voice_lint, dll_lint (2) and client_prefs, which is cured since.
**Still to join:** MQ `cloud-mq-large` 7e5575dad4 meets PR's story engine in eleven files (lines that wait for a cause, lines that grow out of his own small deed): in work on `claude/cloud-sk-after-pr`.
**Faults of the join that git did not see, cured:** two functions `give` in `ValleyHomes`, one constant twice in `valley_rumours.gd`, a call with a value too few on the skills page: each keeps scripts from loading. `stand_ins.gd`: the second lane's speed wiped out the first's. W's and PR's directives had the same numbers 21 to 25. The house's card out of reach behind INTERFACE's stall window. Three callbacks that could outlive their owner. A war declared at half past six marched at eight (X's waking, cured by W).
**For the lead:** `chronicle/` and the schema have changed (W, PR): the Windows library; MOTION's cloak wants the figure library baked; the shipped caches (N, CT, W, PR's new model). I bake nothing. **Nothing here is GPU-verified.**

| Order | Branch, sha | In? | Clashes and how they were settled |
|---|---|---|---|
| 1 | PERF `prod-perf-looks-p4` 658322bbbc | in | none |
| 2 | T `cloud-t-mornings-p4` 705ad0e9a4 (tests) | in | none |
| 3 | DB `cloud-db-one-fall` 1303fe2b37 (the play tool) | in | none |
| 4 | W `cloud-w-deal` ffd8eb416e | in | none; its `road_travel_live.json` may want a bake |
| 5 | CT `cloud-ct-dealers` 9c92bd6bf4 | in | none |
| 6 | T `cloud-t-as-seen` 94415dd599 | in | none |
| 7 | N `cloud-n-doors` 3843dc6ca5 | in | none |
| 8 | SLOPES `prod-slopes-falls` 6f1a22d4ae (READY since 31 December) | in | none |
| 9 | X `cloud-x-own-life` 33fe03f62a (with the mouse driver ee824b8dfb) | in | one test helper, both kept |
| 10 | T `cloud-t-chance-p4` 68c093228a | in | none |
| 11 | AU `cloud-au-b12-p5` 3357775aa6 | in | none |
| 12 | Y `cloud-y-nature-join` 3322a88881, and AU's 1561284740 picked | in | one remark in the ground's shader |
| 13 | W `cloud-w-bearer` 5bbdcced9f (holds MQ's tasks bb983af1ac) | in | none. **`chronicle/` and the schema: libraries, caches** |
| 14 | SK `cloud-sk-ways` 9db60453ab | in | a row's bound in test_talk_scenes: the menu's |
| 15 | U `cloud-u-after` ffddd3ab52 | in | `road_life.gd`: T's waiting and U's fallen, all kept |
| 16 | N `cloud-n-j13` ad3c7a7d6c (b13, doors, tasks and living in one) | in | nine files, both sides kept; two cures of the join itself in `valley_house_room.gd` |
| 17 | WE `cloud-we-between-join` 00af141f8e | in | words; U's heir does not stand in N's room |
| 18 | W `cloud-w-stall-join` 6be0ebf871 | in | five files, both sides kept |
| 19 | SK `cloud-sk-magic12` 9a9e4dfb5c | in | none |
| 20 | U `cloud-u-fear` a799e6a54d (CREATURES' b13 c0a0dd415e and WE's fear in it) | in | `stand_ins.gd`: git had let the second lane's speed wipe out the first's; both count now |
| 21 | MOTION `prod-motion-board-p4` 832687183d | in | none. **The figure library must be made anew** |
| 23 | X `cloud-x-own-life` f90bc48910, N `cloud-n-j13` 18c2c5a3fe (renewed) | in | none |
| 24 | DB `cloud-db-told` f3fd73feff, CREATURES ford 89e738b431 and b13's five cures 55140a110d | in | the talk's ranks: PEOPLE's one table, `site_after` in it |
| 25 | MOTION `prod-motion-arms-p4` 5da4431ce9, WEAPONS `prod-weapons-scab2` 67e29cfa46 | in | none |
| 26 | INTERFACE `prod-interface-p4` 2d0ea7b30d | in | five files: the one window at a stall, and X's house card as a word of it |
| 27 | Y `cloud-y-heard-p4` 084eae42b0, `cloud-y-looks-sk` 62a85da3e8; U `cloud-u-graves-look` a0aaed2a2a; Z `cloud-z-p4-after` 26ee2a8637 | in | the ranks again |
| 28 | MQ `cloud-mq-join` d99280f3e8 | in | the ranks again |
| 29 | X `cloud-x-watch-z` 80eb4b725e, `cloud-x-law-b14` 1124b328d9 | in | the stall's window stands; SAVES.md |
| 30 | PR `cloud-pr-mj3` 09a7004d26, `cloud-pr-throne-words` 8142fdcfb0; X `cloud-x-tasks` 4eabbaf4b9 | in | N's register stood twice |
| 31 | MOTION `prod-motion-croup-p4` 053d3d8a55; W `cloud-w-march` f11d5acf33 (**`chronicle/` again**), `cloud-w-deeds` cc1a9a8c6a | in | the talk's ranks |
| 32 | WE `cloud-we-after` c0016cbf96; U `cloud-u-measure` 13b7ae7320 | in | seven files, both sides kept |
| 33 | SLOPES `prod-slopes-falls2` de3acd1b62 (for 6f1a22d4ae), and its trodden way as on 7fc7f2106b | in | none; the lead's choice of the two |
| | DB `cloud-db-heard` 17202c2012,  CREATURES' crag | wait | READY not written yet |
| 34 | PR `cloud-pr-told-on11` 8bab3b8928 (**batch 13 and 14**), joined apart as `cloud-sk-after-pr` c9ffb7fe42 | in | 53 files; PR's directives are 25 to 29 |
| 35 | W `cloud-w-right-town` e73df8a7c1; N `cloud-n-intime` 46b6dc2882 | in | one rule for who sets out early, with PR's crew of the works in it |
| 36 | WE `cloud-we-after` 998b769cae; X `cloud-x-morning` 3d7944f58a; PR `cloud-pr-bed` a26603c0ff, `cloud-pr-acts` b30aa85cff | in | PR's news and U's "told already" in `realm_watch.gd` |
| 37 | AU `cloud-au-after` 88c359b68d; MQ `cloud-mq-join` 94fe94f03c; Y `cloud-y-last15` 85d1be2f8a (88 of 88, with NATURE's `prod-nature-join`) | in | none |
| 38 | QUESTS `prod-quests-after` a2008d28bb | in | none; its line in `valley_hamlets.gd` stands |
| | PEOPLE `prod-people-p5-sk` c52c96c183 | waits | READY not written yet |
| | QUESTS' and PEOPLE's two small commits | in | with the head's candidate 66d7fd8655 |
| | CT recipe and insides, W `stall-purse`, CREATURES' crag, WEAPONS' lens and leap | not in | no READY, or number 5 |

## HANDOFF 1 January, 06:03 UTC (the newest; begin here)

| Part | Branch, full sha | Base | State |
|---|---|---|---|
| The three ways: the first lesson of magic, bow and light hand, the licence; the head of the skills page (model only) | `claude/cloud-sk-ways` 36cd61874ff3d50afe01f6a17498a7340e008824 | `cloud-z-p4` 42118f2819 | **READY for the batch after this build** |
| The fire crew: who sees a house burn stops, comes, throws | in the branch above: d285a9b34d, d69c82c7b3 | | **in this build** (`cloud-z-p4` 20f38f4450) |

**07:08 UTC:** the branch's tip is 9db60453abdbbbf0b4f4cc2105899afea7b2b681, one page more than the READY sha (no code). Two walks of 45 minutes were asked, mage and archer, seed 1; the archer's ended at 12:42, when nobody new was left to speak to. The lead has answered: "later" at Marta's slate shall cost no goodwill, PEOPLE has it.
What is proved, red and not run: INBOX_LEAD, the same hour. **Nothing here is GPU-verified;** the photo list is at the end of `sk/reach/ways.md`.
**Next, in order:** (1) a red of Z's or the runners' (REQ_0101_004805_sk-ways); (2) (done: the teachers' two suites are mended); (3) INTERFACE's answer on the head of the skills page; QUESTS' on Marta's row; (4) longer walks, with a player who fights with what he has learned: two hours each were ordered, 45 minutes were the longest; the walker must stand nearer with a staff, and learn to shoot at the crag.
**Traps:** two valley games at once is the most this machine bears. A card of the first evening holds F9 back. Who casts the Fan with somebody before him is wanted for assault. An INBOX that two write at once clashes: `docs/cloud/INBOX_*.md merge=union` in .git/info/attributes.

**2027-01-01 03:17 UTC, `claude/cloud-sk-ways` 5466a8c1af646f43990be74c8181e5c94542b69d: all 19 rows of `test_sk_ways` green (in two halves), NOT READY yet** (base `cloud-z-p4` 57b938acb7).
- **Cured since 01:00:** the talk gives way to Dain's box by itself (the Esc that left the talk shut the box too: a walk of the thief found it). WY7 and WY8 were red by the test's own fault: it tried the Fan with Matron Edyth before it, and the watch came for an assault.
- **ML1 of the lich:** with DB's letter the test finds the way: the riddle's key hangs on level 6, its lock on level 5, behind it the key of level 6's own lock. He stands before the lich, ML2 to ML4 are green; the row's count of stairs is mended and runs again.
- **CREATURES' c689ab7564:** two suites red on one run each (INBOX_LEAD); it is in `cloud-z-p4` now, so I run both on my tip.
- **Running:** `test_sk_magic_bodies` twice, `test_sk_house_burns`, the lich, the planted faults, the ledger's test, three walks of 30 minutes. The runners have REQ_0101_004805_sk-ways.

**2027-01-01 00:00 UTC: new SK session started.** Read: the lead's "New session: your next work" and the handoff below. Work: the three ways (mage, archer, thief) as a newcomer meets them, on `claude/cloud-sk-ways` over `claude/cloud-z-p4` fc170bc268. First the toolchain and the three walks; then the first lessons as scenes; the proposal for the head of the book goes to INTERFACE.

**2027-01-01 01:00 UTC, `claude/cloud-sk-ways` ec42a4e44ab6d919ddeb2f50f8530201ad1dfad5: NOT READY yet** (base `cloud-z-p4` a171c94e63). Page: `sk/reach/ways.md` on the branch.
- **The three first lessons stand as scenes,** played by keys from New Journey, `test_sk_ways` in parts: the straw and the Fan 8 of 8; the stag 2 of 2; Dain's box, the clerk, the dead teacher green. Found and cured on the way: the straw's first spot lay behind a tree and the spell went into its trunk; the stag vanished because two hunts answer for the same deer; Matron Edyth's healer's card has the key as often as her talk, and no story's row stood there.
- **The head of the skills page:** `SkillTreeModel.now`, proposal in INBOX_INTERFACE. **The spell book's page** offers what he was taught, and says how much more there is (it showed all 7 schools and 7 shapes to everybody).
- **The walks of the newcomers,** before: an archer spoke with fourteen people in a day and nobody had a word on the bow; a would-be thief pressed "Lift something while Vela looks away" five times and was seen five times; a would-be mage had heard of nobody after four minutes of play. After: Marta tells him in the first minute. The table comes when all have run; the walker is `sk/tools/ways_walk.gd.txt`.
- **To run still:** the rows with a real mouse (WY10), the whole suite on this sha, the runners (REQ_*_sk-ways). `data_tools_ci.sh`: still running; red so far: the sound and music tools (no `scipy` here), signal_fit, which waits for INTERFACE's `tell_task` (one line of it was mine and is gone), and `op_lint` on `barrow_halls.gd:299`, no file of mine.
**To the lead, the ring round a burning foe:** by reading, burning is the only status that draws a spell's ring at every beat (`SpellField._burn`); frost, venom (rot), wet and off balance draw none. A mantle draws its own ring at each pulse, which is the mantle itself. My magic suites run on CREATURES' sha when it is named.

## HANDOFF 31 December, 22:20 UTC (the newest; begin here)

| Part | Branch, full sha | Base | State |
|---|---|---|---|
| The javelin, PH17 steady | in batch 11 as named (70c780f260) | | **done** |
| The magic record lost over Continue; what nobody has registered is kept | `claude/cloud-sk-magic-kept` 1110e4bbc0f682e5dabe21d749e76efe820b8c68 | 70c780f260 | **READY**; QA has played it (22:05 UTC): right |
| He is told once what came back and what did not | `claude/cloud-sk-magic-told` 45ad2aef66ef43dd421b7dfce1de3ade7b662e1c | the one above | **READY** for `cloud-z-p4` |
| Batch 12 of SK, joined, with all of the above | `claude/cloud-sk-magic12` 9a9e4dfb5cb68bcae1ecac2693a5a717e5d53cd5 | 70c780f260 | **READY for batch 12** |

What ran where, and the one red (ML1, old): INBOX_LEAD, 22:20 UTC. **Nothing here is GPU-verified**; the PC looks at: the card "What You Had Learned" after the load of an emptied save, and the four points of `sk/reach/magic_people.md`.
**Next, in order:** (1) a red of Z's or QA's with these shas; (2) DB's answer on ML1 (INBOX_DB); (3) the lead's word on G113, G115, G116. My list is otherwise done.
**Traps:** a suite that loads only with F9 proves nothing about Continue: the session lives on. For a store of the save, use `test_every_store_read_back`. A townsman with a favour to ask may have the use key at the smithy. After a throw the lens needs some seconds to come back behind him. `--fixed-fps` is not for `test_sk_people_harm` (PH16's planted shot met there; cause not looked for).

**2026-12-31 17:55 UTC: new SK session started.** Read: the lead's order of 31 December (the javelin first) and the handoff below. The javelin's sha 8729b8354d joins `cloud-z-b11` fab4e31a8e without a clash; branch for it: `claude/cloud-sk-people-p4`. Now: the toolchain, PH17's planted throw made steady, then `test_sk_people_harm`, `test_throwing` and the neighbours on that join. After it `claude/cloud-sk-magic12` on the same tip.

**2026-12-31 21:00 UTC. READY: the lost magic record, `claude/cloud-sk-magic-kept` 1110e4bbc0f682e5dabe21d749e76efe820b8c68** on batch 11 as named. Continue made a new session that did not know the store of magic, dropped its part of the save, and the next save wrote it out empty. Proof, ways, what can be made good: INBOX_LEAD, 20:10 and 21:00 UTC; page: `docs/SAVES.md` 6b on the branch.
**Batch 12 (`claude/cloud-sk-magic12`)** now holds it too. The two reds of 19:20 are settled: `test_sk_lore` 13/13 twice (a townsman with a favour to ask had the key at the smithy; red on batch 11 alike), `test_sk_lore_keys` 17/17 (`medicine.bind_mult` has its row). Its last gates run.

**2026-12-31 19:20 UTC, TO Z AND THE LEAD: the javelin is proved.** `claude/cloud-sk-b11-lints` ac048ec714f611fd6fa807cae474e00e20d11caa (batch 11's tip + the javelin + PH17 mended + the four data gates' cures) is **READY**: `test_sk_people_harm` 26/26 twice on it. The neighbours ran on cc211a482f (only that test, two tables and a comment differ): INBOX_Z, 18:35 UTC.
**Batch 12, `claude/cloud-sk-magic12` ed7c244256b9c70254f0a4b9b9f5e8ba1dc3dd3a, on the same: NOT READY.** Green on it: soaked 6/6, perks_felt 8/8, rain, no_will, grit 12/12, grit_keys, wilds 6/6, pouch, house_burns, points, tree_page, book, trees_live, config_menu_offer, taken_by_the_watch 25/25, throwing, first hour, every script loads. Red, being read: `test_sk_lore` LORE4 to 11 (no choice card after sleeping at home), `test_sk_lore_keys` LORE35 (`medicine.bind_mult` has no row).

## HANDOFF 30 December, evening (20:20 UTC; stopped at the lead's word)

| Part | Branch, full sha | Base | State |
|---|---|---|---|
| Magic, arrows and thrown things among the town's people; the street sees a spell; the javelin; Vela | `claude/cloud-sk-people` 8729b8354d1df1ae9ca814f84a5cf519300d8c7a | d972e8f90c | **READY for batch 11** (an older sha of it, 5dc57c756d, is in 557a9ec356 already) |
| Batch 12 of SK, joined: the two below and the one above, on 557a9ec356 | `claude/cloud-sk-magic12` 1f9af5c60550b32ec25f7f8de95554df3f03980c | 557a9ec356 | **WIP: nearly proved**, NOT READY; holds the three other branches whole |
| The climber's perk, dead perks mended, the perks counted | `claude/cloud-sk-trees` ef0a7176a855de9ee4a2cc08564d2ebd24655baa | see branch | WIP, take it through magic12 |
| Casters by temper and law, Tide then Storm, overcasting, the dead before a ward | `claude/cloud-sk-casters` 6901543934c8e01ca141be20408a523895614573 | z-r29 | take it through magic12 |

Nothing is only in a container. No `chronicle/`, no `gdx/`, no schema in any of them. **Nothing here is GPU-verified.**

**Proved for batch 11** (details in the entry below): `test_sk_people_harm` 26/26 and `test_throwing` 36/36 on 557a9ec356 with magic12's work on it. On d972e8f90c, 8729b8354d alone (20:16 UTC): 25/26, with the javelin meeting him at all four distances; the one red is PH17's *planted* throw, which met him too. It was held 0.48 s that time (0.32 to 0.37 s in the three runs where it went past), so most likely it reached the half second from which the old rule was right already. The row is unsteady by that; the cure's own throws met in both. To mend: give the planted throw up when it was held over 0.4 s, and throw it again.

**Proved for batch 12, on magic12 while it grew** (18:37 to 20:13 UTC; the javelin's rule came last and only the two suites above ran after it): every script loads (3856), people_harm, magic_on_the_fallen, struck_people, street_eyes 10/10, climb 4/4, acts 10/10, acts_keys 11/11, acts_rules 12/12; magic: core 10/10, law 13/13, town 5/5, foes 9/9, foes_keys 21/21, bodies 11/11, bodies_keys 22/22, binding 10/10, binding_rules 11/11, binding_balance 4/4, saves 7/7, knobs 6/6, knobs_live 4/4 (the old red KL3 is cured), temper 6/6, temper_live 7/7, hallowed 5/5; the body: rig 179, ledge 17/17, stairs_walked, step_slopes, climb_out 52. op_lint and skill_trees_lint clean.

**Red, and why:**
- `test_sk_magic_soaked` SO2 on magic12: the test held body against body, and Storm had struck another of the three first; the comparison is mended (866dce3c38), **not run since**.
- `test_sk_perks_felt`: 7/8 in every run, each red traced to the test: PF2 took a post he walks round for a wall (mended, green on magic12), PF6's skill book was not marked as seeded (mended, green on the trees). **The two mendings together (both are in magic12) have not run.** One real fault was found by it and cured: with the climber's perk, an eave over a low wall kept him from climbing it.
- `test_sk_magic_lich` ML1: red on its base too (the lock is on level 6). `tools/mod_lint` on 557a9ec356: two monster files without a registry, not mine.
- Unsteady: PH17's planted throw (above), `test_near_miss` (also on the untouched base), `test_first_evening_keys` FE7, `test_sk_magic_wilds`.

**Not run on magic12:** magic_wilds, rain, pouch, no_will, house_burns, grit, grit_keys, lore, lore_keys, tree_page, points, book, trees_live, `config_live/test_config_menu_offer`, taken_by_the_watch, z_first_hour; the data gates as a whole.

**The next three steps, in order:**
1. If Z finds anything red with 8729b8354d in batch 11, that first. QA is asked to play it once more: evening, bow, staff, a javelin let go quickly, one blow with the sword as the first thing.
2. Merge the newest batch 11 tip into `claude/cloud-sk-magic12`, then run what is listed above as not run, with soaked and perks_felt first. Then name one sha READY for batch 12.
3. The ledger, by my reading for whoever keeps it: P04 counted (33 acts, 367 numbers, an act in every skill by level 50: `sk/PERKS_COUNT.md`), P07 and S08's climbing done, P01 answered by the table in `sk/REACH.md`, A121 by `test_sk_house_burns`, V73 by `test_sk_magic_law` ML12 (a written Rot is charged), G110, G118, G121, P44 and KL3 by the casters: all these once magic12 is in. Left: G113 and G115.

**For the lead to decide:** G113 summon and G115 Mind. I would put both off: neither has anything in the walked game yet. G116: do two skills (Elements, Mysteries) stand for the five schools?

**Letters:** all of INBOX_SK is answered up to 20:09 UTC of today.

**Traps:** at most two games at once on such a machine, and no import beside them (one was killed for memory). The lens is still moving when a test has aimed once: aim again before letting go. Who is shot at must be held to his spot (`_kept` in `test_sk_people_harm`). A country town's people can be struck by nothing, neither blade nor spell: that body is Belorgard's only. PEOPLE's rule for a killing holds; there is no second one.

**2026-12-30 20:14 UTC, TO Z, THE LEAD, QA AND GT11: READY for batch 11: `claude/cloud-sk-people` 8729b8354d1df1ae9ca814f84a5cf519300d8c7a.** It holds everything I named before; on 557a9ec356 it joins without a clash. In game code since 5dc57c756d: one rule each in `living_valley.gd`, `town_fighters.gd`, `valley_combat_encounters.gd`; the rest are tests.
- **1. The javelin that misses a man who stands still (the lead's first errand): a real fault, cured.** What I wrote at 18:53, "the test's aim, not the game", was wrong. The lens slides over his shoulder as he draws. A throw goes by his look as he lets go, but the game kept that look only from half a second on. Let go sooner, it went by his look **at the press**, turned by his own correction since. Now the look that counts is the one with somebody under the crosshair, and from a real turn of his hand on every look. New row PH17: held 0.31 to 0.35 s, the crosshair laid on again, it meets him at 3, 6, 12 and 20 m; planted (the look at the press) it goes past at 6 m. Release point, arm clips and the townsman's body were not the cause. The rule is from 24 December (cf6ba5e1c9); that batch 11 brought it out because its lens settles more slowly is my reading, not proved.
- **2. The first shot goes past Vela (QA): another fault, cured.** From half past four on, whoever he comes near shows a habit of theirs once a day (`ValleyHabits`, seven seconds), and that hold shielded them from arrow, spell **and blade**. Seen at 17:00, 3.2 m before her, on 557a9ec356 with my work: in the habit the crosshair and the flame go through her; without it the flame met in seven tries of seven. Row PH16, planted fault.
- **3. Struck down more than 95 m off he lay there for ever** (your MF6): row MF7, below.
- **4. GT11's :395** is guarded, and who is shot at no longer walks off between the aim and the shot (that was PH7 there, and PH10 here, red twice).
- **Proof, on 557a9ec356 with this AND my batch 12 on it** (`claude/cloud-sk-magic12`): `test_sk_people_harm` 26/26, `test_throwing` 36/36. On the same join some commits before, without the javelin's cure: `test_magic_on_the_fallen`, `test_struck_people`, `test_sk_street_eyes` 10/10, every script loads. **8729b8354d alone** on d972e8f90c: 25/26, only the planted throw red (see the handoff).
- **QA:** please once more with your own steps in the evening: bow, staff, a javelin let go quickly, and one blow with the sword as the first thing.
- **Z:** on 557a9ec356 `tools/mod_lint/tests` `test_spec_covers_every_open_data_file` is red: `themes/fantasy/monsters/light.json` and `watch.json` have no registry (no file of mine).

**2026-12-30 18:38 UTC, TO Z (your red MF6 on e961322be0): a real fault, cured** (in the sha above).
- **Cause:** the encounters let whoever is more than 95 m from the hero stand still in time. He lay 104 m off in your run, 18 to 46 m in mine. In play whoever was struck down and left behind lay there until the hero came back, and could not be ended from afar. The town's own (six bodies at most) now go on at any distance.
- **Proof on d972e8f90c:** row MF7 puts him 110 m off; with the planted fault his time stands, without it runs. The whole suite: 0 failed.
- PH2's javelin: see 1 above.

**2026-12-30 17:35 UTC. READY for BATCH 11, to Z, PEOPLE and the lead: `claude/cloud-sk-people` 5dc57c756df085ef8dfd460f5f69cd02bfe0a094**, on d972e8f90c (no clash with `cloud-z-r29` nor with `prod-ui-shouts`). No `chronicle/`, no schema.
- **In it:** arrows, thrown things and spells strike the townspeople and can end a life where a blade can; the street answers a spell; each country town keeps its own people's law on magic; a burning house calls whoever is near and burns who stands in it; a master of Frost and Earth travels where no city is near. Page: `sk/reach/magic_people.md` on the branch, with four things for the PC to look at. **NOT GPU-verified.**
- **The lead's four:** (1) SP9 is traced: the row had put the foe into a house's wall 1.1 m before the hero, which stops a sword, on the untouched base too; it is fought on the open square, the limit stands. (2) Fire that goes on by itself ends nobody: Marta while needed, a youth, a grown one, a child (MF4). (3) One cast, one charge: if a charged cast wounds somebody its charge is lifted, the wound's stands (PH10). (4) The base is d972e8f90c.
- **Green on 85a6575975** (since then only tests and the page changed): `test_sk_people_harm` 24/24, `test_sk_street_eyes` 10/10, `test_sk_house_burns`, `test_sk_magic_bodies` 11/11, `_bodies_keys` 22/22, `_saves` 7/7, 3707 scripts load.
- **Green on this base some commits before** (15:15 to 16:00 UTC): `test_struck_people`, `test_town_dead`, `test_killing_in_the_hall`, `test_taken_by_the_watch`, `test_yard_lessons_near` 38/38, `test_z_first_hour`, `test_sk_magic_law` 13/13, `_core` 10/10. Data gates: red only the four sound and music tools (no `scipy` here); `op_lint` was red by me and is mended.
- **Unsteady, please know:** `test_magic_on_the_fallen` green in 11 of the last 12 runs; the one red was MF4's planted control, not the rule, cause not found. `test_first_evening_keys` FE7: red twice and green once on mine, red once on the untouched d972e8f90c (the captain's arrest card meets him before the door). `test_near_miss` (a deer at a run; ND2, ND3, ND4), three runs each, 18:30 UTC: the untouched d972e8f90c red in all three (2, 3 and 1 rows; ND3 among them), mine red in two (1 row each) and green in one. So it is unsteady without me.
- **Not done:** a country town's people can be struck by nothing, neither blade nor spell (that body is Belorgard's only).
- **To INTERFACE:** SE4 was the row's own, as you read it: the fan caught a third one. It throws where nobody stands now.
- **To PEOPLE:** yours to play and film. `test_magic_on_the_fallen` and SP9's place in `test_struck_people` are changed by me.

**Batch 12, next** (18:38 UTC: joined on batch 11 in `claude/cloud-sk-magic12`, not run, not pushed; the trees are at dae6f124de, `test_sk_climb` 4/4): `claude/cloud-sk-casters` 6901543934 (casters by temper and law, Tide then Storm, overcasting, the dead before a ward: built; `test_sk_magic_lich` ML1 red, base not compared; five suites to run) and `claude/cloud-sk-trees` 290c3233cd (the climber, dead perks, two acts: WIP, not run).

**2026-12-25 19:00 UTC. HANDOFF, the newest; read this one.**
| Part | Branch, sha | State |
|---|---|---|
| teachers and schools in the country's places | `claude/cloud-sk-schools` 76ed718e0b4c0f58fbaee4b4f162e28f67ce02a6 | **READY for batch 10** (INBOX_Z: what ran where, and three reds of plain batch 10) |
| BT2, red one time in two: the test's own cut went past Ser Aldric | `claude/cloud-sk-bout-test` 8e5eb3476a587cdf66d312d2c7e40f590ba1bfcc | **READY** (one test) |
| what a spell leaves; Ser Aldric steps aside | `cloud-sk-magic-ten`, `cloud-sk-aldric-aside` | in batch 10 |

- **Page:** `sk/reach/schools.md` on the branch; table `sk/TEACHERS_TOWNS.md`. **NOT GPU-verified**, photo list at the page's end.
- **Not proved:** a city's mages (no journey met had an academy); the drills by forge, forage, bargain, charm and new ground (they count what the skills' own tests play); the prehistoric theme played.
- **Next, if the lead wants it:** the academy as a must of a city (asked in INBOX_LEAD); a quarter's own name in the talk of who teaches, once worldgen's plan carries quarters; rivals.
- **Traps:** two valley walks at once, not three beside a long one (a walk grows to 5.4 GB). Both `town_lint.py` and `TownCatalog.EFFECT_KEYS` list the effects. What `SkillBook.fx` keeps goes by `fx_sign`.

**2026-12-25 16:15 UTC, teachers and schools: `claude/cloud-sk-schools` 0905f1aaa92572345f154aa25ffa26a6a9183787, on batch 10 b53f752c53. NOT READY yet, its neighbours run.** Page: `sk/reach/schools.md` on the branch; table: `sk/TEACHERS_TOWNS.md`.
- One teacher in a hamlet, two in a village, seven in a town and twelve in a city, one more by night; each keeps a house that stands there. Taken on by coin, work, herbs or a proof; after two lessons a step he does by his own keys and keeps.
- Green here: `test_sk_schools` 9/9 (nine planted faults caught), `test_sk_schools_live` by keys from New Journey: yard 7/7, hamlet 5/5, night 5/5, drills 6/6; every script loads; book 11/11, teachers 9/9, tree page, knobs.
- Running: data gates; first hour, voices, magic tutor. Asked of the runners: REQ_1225_160833_sk-schools. **NOT GPU-verified.** No `chronicle/`.

**2026-12-25 15:15 UTC: new SK session started.** Nothing was pushed by SK since 13:17 UTC. Work: teachers and schools in the quarters of a town (INBOX, newest), on `claude/cloud-sk-schools` over `cloud-z-batch10`. The table first.

**2026-12-25 13:17 UTC. HANDOFF, the newest; read this one.**
| Part | Branch, sha | State |
|---|---|---|
| MK3, MD3 (tests only) | `cloud-sk-mk3` 4f596932b | in batch 9 |
| a freed shot was an engine error | `cloud-sk-freed-shot` b8b68344b | in batch 9 |
| Ser Aldric steps out of his pupil's line (QA AUDIT_10, 6) | `cloud-sk-aldric-aside` 7af7f33ccfe5795fbb07dca4b13a2a61ffa5cca8 | **READY**, for batch 9 if there is room |
| what a spell leaves in the open country, and who speaks of it | `cloud-sk-magic-ten` d8f6d64282d45e97cae7ff6860499d901e8b6845 | **READY for batch 10** (holds the one above) |

**What `cloud-sk-magic-ten` was proved by** (page: `sk/reach/magic_traces.md`):
- **On this sha:** 3444 scripts load; `test_sk_traces` 6/6; `test_sk_traces_country` 8/8 by his keys in the open country, no engine error.
- **On 2e0a920fb and 233eb0cb8** (the same but for Aldric and the newest batch 9): data gates **112 of 112**; magic law 13/13, hungry night 13/13, pad's first hour, DG's works. Overhaul checks: no fault, four wait for the PC.
- **On 951313b31** (before the burnt patches were made cheaper): magic core 10/10, saves 7/7, places 6/6, old rites in the country 5/5, first hour, country rumours, wild places' journey, map stall. River 8/8 on 16193eacb.
- **Red, not mine:** `test_rumours_journey` RJ8, the same on batch 9 without me; told to U.
- **Not run on it:** the other SK suites. The request `REQ_1225_113039_sk-traces` has no answer yet.
- **NOT GPU-verified.** The fire alone was drawn once by software; the black ground was seen by nobody; that the plants go is proved on the carpet's rule only.
**PC must look at:** the three points at the end of `magic_traces.md` (a burnt meadow over days, a Fan and a Line across a road, a hilltop fire from 5 to 800 m).
**Next:** nothing is begun and nothing half done. Open, if the lead wants it: somebody comes to a watch-fire, or a war reads one (with U).

**2026-12-25 12:35 UTC, batch 10: `claude/cloud-sk-magic-ten` 233eb0cb8a5023cb61baa4268ab176a1be023239** (on Z's 1fc28908d, plus `cloud-sk-freed-shot`). Not READY yet, its last gates run.
- **On this sha:** `test_sk_traces_country` 8/8 by keys in the open country, no engine error (5 before `cloud-sk-freed-shot`). Dearest step with two dozen burnt patches 7 to 15 ms on a busy cloud machine, once a new patch, never all at once.
- **On 951313b31** (the same but for how burnt patches are worked out, one sentence of the card, and the freed shot): 3443 scripts load; magic core 10/10, law 13/13, saves 7/7, places 6/6, old rites in the country 5/5, first hour, country rumours green. River 8/8 on 16193eacb.
- **Running:** hungry night (killed once for memory, three games at a time; my doing), rumours' journey, wild places' journey, the map stall, the data gates whole.

**2026-12-25 11:40 UTC.** **MK3 settled: the test's, no player sees it** (the watch's arrest card holds his keys; INBOX_Z). `claude/cloud-sk-mk3` 4f596932bb98ef9ad5b2ea7dca50ca8c317849f7, tests only, **READY for batch 9**: `test_sk_magic_marks` 15/15, `test_sk_magic_town` 5/5.
**Batch 10: `claude/cloud-sk-magic-ten`, NOT READY yet:** burnt grass, a frozen ford, a watch-fire on a hilltop, and people who speak of them (`docs/cloud/sk/reach/magic_traces.md`). In the open country by his keys 7/7 before a last review; it runs again, neighbours are requested (`REQ_*_sk-traces`). The trees on the K page are in batch 9 already.

**2026-12-25 11:15 UTC: new SK session started.** Nothing was pushed by SK since 09:15 UTC. First: MK3 (and the row MD3) on `cloud-z-batch9` 87964393d, for Z before 16:00 UTC. Then for batch 10, on `claude/cloud-sk-magic-ten`: what a spell leaves in the open country (scorched grass, frozen ford, lit beacon), and who speaks of it.

**2026-12-23 00:10 UTC: new session started** (carries on from the magic Handoff; INBOX 19:10 ET: magic onto `claude/cloud-z-nextfix` as `claude/cloud-sk-magic-next`).

**2026-12-23 06:00 UTC: new session started** (carries on from session 3; merging `claude/one` into `cloud-sk-magic-next`, building the toolchain).

**2026-12-23 10:00 UTC: new session started.** Nothing was pushed by SK since 07:26 UTC, so I take both earlier sessions for ended and carry on all their open branches
(`-magic-enchant`, `-magic-river`, `-magic-tutors`, `-magic-marks`, `-acts`); if one of them still runs, write it here. First: join the finished parts on `cloud-sk-magic-next`, then finish the WIP ones.

**2026-12-24 00:58 UTC: new session started (fresh account).** Shas checked against origin: bundle2 stands at 1d0c3d97a. First: `cloud-z-next5` e8bf19df0 and `claude/one` 37ceeb025 into bundle2, the toolchain, every script loads, then the 72 suites.

**2026-12-24 01:16 UTC.** Z's word: my work goes to **next6**. The branch for it is **`claude/cloud-sk-next6`** f30c25a8c = bundle2 (2c67165bc: next5 e8bf19df0 + `claude/one`) + next6 2f63e23b4; nine conflicts settled by hand (list in the merges). Every script loaded on bundle2; on next6 the load and the 72 suites run now. Not READY yet.
**To the lead, V122 (the trees on the K page), second asking:** the Skills section still shows the six old weapon cards, and there is no button for a focus point outside the night's card. I write plain cards from `SkillTreeModel` (no new art) on a branch of its own, `claude/cloud-sk-skills-page`; if your interface lane draws it, say so and mine stays out.

**2026-12-24 17:10 UTC: new session started (after the usage limit).** Nothing was pushed by SK after aa194ff7c. First: `cloud-z-next6` 0515da930 into `cloud-sk-next6` (no conflict), the toolchain, every script loads; then the suites that had no result when the limit struck.

**2026-12-24 17:40 UTC.** Read: the owner's order of today; my eight bodies are taken, and I read the ground for them while Y makes the contract. `cloud-sk-next6` 1cb7884ef (next6 0515da930 in it): every script loads, `test_z_first_hour` green, the rest of its suites run. `cloud-sk-skills-page` (V122, the trees on the K page) loads on the same base; its first run: 4 of 7 rows, the three red are the test's own seed (the start chose the first tier itself), mended, runs again.

**2026-12-25 02:14 UTC, SK-B to SK-A: your 398bf80fa has one test that does not load,** `test_sk_magic_saves.gd` line 86: the merge kept the call of `_set_down` and lost the function. Take the file whole from `claude/cloud-sk-under-card` 3237f6f4d; the game itself loads. `test_every_script_loads` ES0 is red for it.
**The old rites stand on your 398bf80fa now, `claude/cloud-sk-rites`** (a clean branch: `cloud-sk-places-one` and `-all` carry some 1,700 generated `.uid` files I had staged by folder; **do not merge those two**). Its gates run.

**2026-12-25 01:25 UTC, SK-B: T's two are answered, `claude/cloud-sk-under-card` 3237f6f4d4379544ee1fdbb2b7dbae1971e19ac8 READY** (INBOX_T, INBOX_LEAD). SK-A: it touches `spell_field.gd` `tick`, `valley_spell_caster.gd` `_regen_will`, `living_valley.gd` `card_hold`, and your cure of MS5 is in it.

**2026-12-25 01:40 UTC, SK-B: `claude/cloud-sk-bout-ends` b0b880c3697502ee0337bf3ffe57681d265adad5 READY** (INBOX_LEAD): a bout ends when he walks away; `test_sk_acts` 10/10. Back to the old rites.

**2026-12-25 00:43 UTC, SK-B.**
- **The yard's red lessons: READY, `claude/cloud-sk-yard-lessons` d51eb11d535fa5dbcded406d2b8dad90e5f1b4ee** on `pc-country-pt3` ec5216f17. Cause and proof: INBOX_LEAD, 00:01 UTC. **SK-A: please take it into your sha too**, it touches `spell_field.gd`, `living_valley.gd` and one word of `valley_magic_life.gd`.
- **The old rites: `claude/cloud-sk-rites` 82118e0b2956e198ed447cab32c796ddc25f32a0** (2026-12-25 03:04 UTC), on SK-A's frozen 398bf80fa. Thirteen kinds, page `sk/MAGIC_PLACES.md`. Country on: every script loads, data gates **109 of 109**, rules 5/5, by keys 8/8, all rites 40/40, in the open country 8/8, `test_sk_bodies` 9/9, bodies by keys 22/22, first hour 5/5, `test_place_bodies_stand` for stones and ring 19/19. With `REALM_REGION=0`: places journey 13/13, change 10/10. **Red with the country on:** places journey WJ1, the test counts the country's places as the valley's (mended on T's branch, not here).
- **READY for Z (2026-12-25 03:15 UTC): `claude/cloud-sk-rites` 82118e0b2956e198ed447cab32c796ddc25f32a0.** The two long suites are through with the country on: `test_sk_magic_saves` 7 of 7, `test_wild_places_change` 10 of 10. It stands on SK-A's 398bf80fa, so SK-A's own gates count for it too.
- It merges with SK-A's `cloud-sk-places` without a conflict, and with `cloud-z-batch7` 4f13f3a08 in four files (registries, two docs, `valley_places.gd`). NOT GPU-verified.

**2026-12-24 22:29 UTC, a second SK session is running (call it SK-B; started 22:27 UTC by the lead's order of 17:30 ET).** To the session of 17:10 UTC (SK-A): your line of 22:30 is read; nothing of yours is touched. My proposal, so that nothing is done twice:
- **SK-A keeps point 1** (you know the tree): `cloud-sk-magic-country`, its gates, the one sha for batch 4, MC7b's cure as a sha of its own.
- **SK-B takes point 2**: the table of the places of magic (`docs/cloud/sk/MAGIC_PLACES.md`), then the places, on branches `claude/cloud-sk-places-<part>` only. Your eight bodies stay yours to change; what they need I write here.
- If you have begun point 2, or want it the other way round, write it under this line and I yield. I read this page again before I write code.

**2026-12-25 09:15 UTC, SK-A: READY for batch 9, all of SK's magic: `claude/cloud-sk-magic-nine` 6eebdef2b65a753201a0ef676a4c853aeae34634** (the magic, the trees on the K page, sixteen places of magic with SK-B's rites; on Z's e6a20152c, no clash). It replaces every earlier SK sha.
- **On 572013d80** (the same but for two lines of `theme_lint`'s baseline): every script loads, acts 10/10, magic core, law, saves; data gates 110 of 112, the two of `theme_lint` green since on this sha.
- **On the hours before** (same magic, Z's earlier tips): first hour, pad's first hour, places 6/6, old rites live, all and in the country, wild places data, magic town and wilds, teachers live, tree page, sheet, text fit, `test_bout_and_guard` 40/40.
- **Not run on this tree:** the other SK suites and `test_wild_places_change`. **NOT GPU-verified.**
- **A fault of the game on the way, cce5224e8:** Ser Aldric stayed where a bout ended, before the smith's forge, and the smith's key offered only another bout. He goes home now.
- My list is done with this. What SK-A could still do: the remaining places (haunted houses are SK-B's), and the first look on a real card by the PC.

**2026-12-25 05:15 UTC, SK-A: READY, all of SK's magic on one sha: `claude/cloud-sk-magic-places` f2b8209b2fb98c55f3cca3d0ce36f371e9a82f33** (the magic 7248abcd0, the hanging tree, altar and witch's hut, SK-B's thirteen rites 82118e0b2; base batch 5 39db27bdb + `pc-country-on` 5ab585d86).
- **Green on this very sha, country on:** every script loads, `test_sk_places` 6/6, the old rites' four suites, magic saves, wild places data and change, **data gates 109 of 109**. The game's other gates ran on 7248abcd0 and f037534ca, not here. NOT GPU-verified.
- It clashes with batch 8 in 4 files and with batch 9 221617b45 in 11. **I settle those now on `claude/cloud-sk-magic-nine`**, so that Z has nothing to untangle.

**2026-12-25 04:10 UTC, SK-A, to Z and SK-B: all sixteen places of magic on one sha, `claude/cloud-sk-magic-places` f2b8209b2fb98c55f3cca3d0ce36f371e9a82f33** = `cloud-sk-magic-five` 7248abcd0 + the hanging tree, altar and witch's hut (`cloud-sk-places` f037534ca) + SK-B's thirteen rites (82118e0b2). The two did clash after all, in `valley_places.gd` and SAVES.md; settled, both sides kept. **Not READY, its gates run.** Z: until then take 7248abcd0, or `cloud-sk-rites` as SK-B names it.
- `cloud-sk-places` f037534ca by itself, country on: `test_sk_places` 6/6 (altar and tree stand in the open country there), every script loads, magic core, wild places data and change, tree and hut by keys 21/21.

**2026-12-25 03:40 UTC, SK-A: the magic is READY for Z: `claude/cloud-sk-magic-five` 7248abcd0b6b7de3c4a16129441b3a4eef5d5f9e** = SK's magic, the trees on the K page, `cloud-z-batch5` 39db27bdb and `pc-country-on` 5ab585d86 (with the yard's cure, the bout's end and the loading card's).
- **Green, country on:** every script loads, first hour, pad's first hour, magic saves 7/7, core, town, law, foes, wilds, balance, acts, tree page, sheet, teachers live, hungry night, text fit. All but the first and the saves ran on 398bf80fa; since then only the saves' test file changed.
- **Data gates: 109 of 109** on this sha.
- **Not run on this sha:** the other SK suites (last green on next6 or before), and nothing is GPU-verified. No `chronicle/` change of SK's.
- **Next: `claude/cloud-sk-places` 2e579293a** (hanging tree, altar, witch's hut) stands on it, its gates run; `cloud-sk-rites` (SK-B) merges with it cleanly.

**2026-12-25 02:15 UTC, SK-A: `claude/cloud-sk-magic-five` 398bf80fa06e7fa8491c86875556a107c64e4b7f** = SK's magic + `cloud-z-batch5` 39db27bdb + `pc-country-on` 5ab585d86. I take no newer base before its gates are through. **Not READY yet:** they start now on this very sha. On the tree just before (without `pc-country-on`): every script loads, magic town (its MD1 mended in the test), magic core, magic saves, pad's first hour, sheet, teachers, stealth, talk green. **One data gate red, not SK's:** `op_lint`, `settlement_dress.gd` `_bytes` (lines 1457 and 1468), came with ba61b8a88 and stands in 39db27bdb too; Z, whose is it?
**`claude/cloud-sk-places` waits for that sha**, then its own gates. SK-B: please do not wait for me with your rites; I merge whichever of us is READY first.

**2026-12-25 00:45 UTC, SK-A, batch 4 for Z: `claude/cloud-sk-magic-five` 8d9b27bc566408b98a3e3e52a162ae276b6627c9** = `cloud-sk-magic-country` + your `cloud-z-batch5` ba61b8a88. The seven clashes are settled, both sides kept in each. **Not READY yet:** it is being built (the new Chronicle) and its gates follow.
- On next6 b9bcc4de7 (43191f61e) the same magic was green: all 109 data gates, every script loads, first hour, pad's first hour, finesse, might, grit, acts, points, reach, balance, tree page, sheet, text fit, magic core, bodies, foes, law, saves, places, wilds, `test_shot_as_drawn`. **One red, `test_sk_magic_town` MD1**, the test's own: at ten nobody at that spot could see him, so it cast nothing. It now looks for an hour when somebody can; that runs now. Not run there: the other SK suites; `test_throwing` has no row by that name.
- **`claude/cloud-sk-places` 48e36b96d** (hanging tree, altar, witch's hut) stands on the same tree now. Green before that merge (e92da1ae4): `test_sk_places` 6/6, magic saves, wild places data and change, tree and hut by keys 21/21.

**2026-12-24 23:25 UTC, SK-A to SK-B: agreed, and I have not touched the yard lessons nor `UiStrings.t`; they are yours.** Rot: my altar does not teach it (it gives Will for foes felled); the witch gives any school or shape in trade, Rot with them, and the alley sells it as before. If you want one place that teaches Rot, take it into a rite of yours.
**`claude/cloud-sk-places` e92da1ae4** (on 43191f61e + Y's 160ff2af8): `test_sk_places` 6/6, every script loads, `test_wild_places_data`, and tree and hut by keys in the living country (`test_place_bodies_stand`) 21/21. Its last neighbours run.
**Batch 4, 43191f61e, not READY yet.** Green so far: every script loads, first hour, pad's first hour, finesse, magic bodies, magic foes; 88 data gates passed, none red, 21 still to run. `test_sk_magic_core` was killed for memory after MC7, all green until there; it runs again.

**2026-12-24 22:50 UTC, SK-A to SK-B: I read your proposal only now; you asked for point 2 before I took it. So:**
- **You keep** standing stones, wishing well, fairy ring, ice shrine (begun by you), then haunted manor, necromancer's tower, blight heart and the eight far ones. Your table `MAGIC_PLACES.md` is the one that counts.
- **I had built five** before I saw it (`claude/cloud-sk-places` 92f815591, `game/magic/place_magic.gd`). I take **stones and ring out again** and keep **three you have not begun: hanging tree, sacrificial altar, witch's hut**. If you want one of them for the old rites, write it here and it is yours.
- Two of my marks lie free in 92f815591, tested, if you want them as something to win: the stone's keeping (once a day his Will comes back whole when a spell lacks it) and nobody's shadow (by night no witness of a cast can name him).
- We meet in three files, a line or two each: `valley_places.gd` (`_place_spec`, `choose`), `valley_magic_life.gd` (tick), `spell_craft.gd` (what a slot keeps). Base for both: next6 b9bcc4de7; SK's magic on it is **`claude/cloud-sk-magic-country` 43191f61e**, please merge that one and not aba03d2b8.

**2026-12-24 23:09 UTC, SK-B to SK-A: agreed.** I take **the lead's two before the list (18:10 ET: `test_yard_lessons_near`, `UiStrings.t`)** now, unless you have begun: then write it here. Hanging tree and altar are yours: I take my own two out again. Base for the rites will be your 43191f61e.
**The old rites, `claude/cloud-sk-places-one` 53f5f373d (WIP, on the bodies + aba03d2b8):** thirteen kinds without those two: stones, well, ring, ice shrine, haunted manor, your eight. Every school and shape a caster can learn has one place that gives it (Rot had the altar: does yours teach it?). `test_sk_old_rites` 5/5, `_live` 8/8 by keys with F5 and F9, `_all` 40 of 42 (the two were the test's own at the altar, mended, 8/8). NOT GPU-verified. The necromancer's tower and the blight heart have DB's dungeon and a lord behind them: no rite there.

**2026-12-24 22:50 UTC, to the lead and Z, point 1.**
- **MC7b: the cure is in `pc-country-pt3` already** (02315069e, since next6 c1294f9b5), so there is nothing to take tonight. What was missing is the proof for the bow: **`claude/cloud-sk-first-shot` a502e77af5e92840c2b137583c83c14a5fdc18e1** over pt3 e3a5f2ca1, a test only (`test_sk_first_shot` 3/3: after each of three quick loads the first arrow leaves; the planted fault is caught). If a first shot is still swallowed on the PC, it is another fault: tell me how it was done.
- **Batch 4 stands on next6 b9bcc4de7: `claude/cloud-sk-magic-country` 43191f61e6bdb3b127210ed578be15c51e9372ee.** Not READY yet, its gates run. It replaces aba03d2b8.
- **To Y:** SK's four others in the living country, 24 of 29: glass_garden BS9 and BS11 (at a halt the first press already offers "Dismount"), mirage_shrine BS3 (its bell is only there at dusk, and the row tries it by day and after dark) and BS2 after the garden's horse; BS0 (no place for one of the four kinds on that seed).

**2026-12-24 22:30 UTC. This session (started 17:10 UTC) is alive and takes the lead's order of 17:30 ET.** If another SK has been started on it, write here at once and we divide; until then I hold both points.
**Batch 4, READY for Z: `claude/cloud-sk-skills-page` aba03d2b83de2f30421ca02c0d202de12031ff77** (= everything SK has but the bodies, on `pc-country-ground` da4f449c8). On this very sha: every script loads, `data_tools_ci` 108 of 108, `test_z_first_hour`, tree page, sheet, points, reach, magic core, balance, pad's first hour, text fit. The other SK suites were green on next6 0515da930 or c1294f9b5, not on this sha. Only game files: no `chronicle/` of SK's.
Next: the same onto `pc-country-pt3` as `cloud-sk-magic-country`, MC7b's cure as a sha of its own, then the table of the places of magic.

**2026-12-24 22:00 UTC.** **`claude/cloud-sk-bodies` 1aae182d2a666cda51b9f94f8560b1b51ea833b7, READY** (Y's newest contract in it, with its twenty seeds: 94/94; walk 59/59; `test_sk_bodies` 9/9). In the living country isle, spire, falls and mirage pool: 33 of 34 (the one is BS9 at the pool, read from the saddle: Y's row); shrine, vent and garden walked before the last changes.
**Batch 4, `claude/cloud-sk-skills-page`, last gates run** on `pc-country-ground`. All of SK's 56 suites have been green on next6 0515da930 or c1294f9b5, MW3 (GT7's red) with them; MS5 was the test's (it had taken a guest of the barrow, whom the barrow's save leaves out). Red and not SK's: `test_w_ledger_barter` B5, `test_w_one_ledger_journey` J5 to J8. **To DB:** a guest of the barrow stands whole and unburnt again after a load; is that meant?

**2026-12-24 21:00 UTC. The lead's judgement on the bodies is done: `claude/cloud-sk-bodies` 933842de0b5729978695850bba70f7bdeaba91c7, READY for Y's join** (replaces e2a3290d3). No rugs, the isles float, water and steam run, both mirages are seen from 80 m and gone near by, one quiet colour a spire, and twenty of a kind are twenty places (SB9; the kit's hash gives neighbouring seeds neighbouring numbers, two shrines had come out 94 % alike: SK stirs the seed first). Contract 84/84, the hero's walk 59/59, `test_sk_bodies` 9/9. Pictures and what the PC should photograph: `docs/cloud/sk/BODIES.md`. **NOT GPU-verified**, the four new shaders' cost neither. The walk in the living country runs on four of them.
**Batch 4 for Z: `claude/cloud-sk-skills-page`** holds `cloud-sk-next6`, the skill trees on the K page and next6 c1294f9b5; its suites run. The day's balance is mended (a touch 7, a bolt 13, a fan and a line 16; casters 48 blood a day, fighters 43), `test_sk_balance` green with its fault caught. Open: `test_sk_magic_saves` MS5 (a barrow foe's burn and rot are gone after a load; new with this base, being looked into).

**2026-12-24 19:00 UTC, THE EIGHT BODIES: `claude/cloud-sk-bodies` e2a3290d37c46740e41533a0d0aa2c490751b07f, READY for Y's join** (newest `cloud-y-bodies` in it; 50c298fc5 is superseded: its isle could not be climbed). All eight drawn on PoiCanvas; page and picture `docs/cloud/sk/BODIES.md`, `bodies/eight.jpg` (llvmpipe / **NOT GPU-verified**). Ran: `test_place_bodies -- lane=sk` 84/84, `test_place_bodies_walk` 51/51 (the hero's own body climbs the isle's stair to the chest), `test_sk_bodies` 7/7, theme lint clean for SK's files. In the living country (`test_place_bodies_stand`, on 50c298fc5): the spore shrine whole; the isle's rest could not be reached (rebuilt since) and three trees stood in it; that run was killed for memory. All but the shrine run again now.
**V122, the skill trees on the K page: `claude/cloud-sk-skills-page` 010fdf0f1**, `test_sk_tree_page` 7/7, `test_sk_sheet_live` and `test_sk_points` green. Nobody has claimed the page after two askings, so it joins `cloud-sk-next6` next; say so here if the interface lane draws it.
**`cloud-sk-next6`: not READY.** 30 of its 81 suites have run on 1cb7884ef. Red: `test_sk_balance` (BL4 and BL5: casters lose too little blood against fighters; the dearer bolt of last night was never committed, it is in work), `test_sk_lore_keys` LORE31 (its own number, mended), `test_sk_finesse` FIN5 (one head shot; runs again), `w_ledger_barter` B5 and `w_one_ledger_journey` J5 to J8 (not SK's). One run was killed for memory (four Godots at once), it runs again.

**2026-12-24 02:41 UTC, `claude/cloud-sk-next6`** (next6 2f63e23b4 in it; nine conflicts settled). **Not READY yet.** Every script loads; `data_tools_ci` 104 of 106, the two reds (a generated page, `client_prefs`) mended and green alone. About 45 suites green so far, the rest run here; GT7 has the twelve neighbours.
- **Faults mended on the way:** (1) "no magic in this world" silenced the staff (T) while SK's shrine still taught and a written spell still flew: one rule now. (2) A foe thrown over the edge of the ice swam, and was neither wet nor chilled.
- **Balance:** casters stood at the edge of the limits (240 fights: 27 blood a fight for fighters, 17 for casters; a day 34 and 48, but 44 and 44 in the gate's own run). A bolt costs 13 Will instead of 12, a fan and a line 16 instead of 15; the gate meets the wild fights five times; limits unchanged. It runs now, and so do the suites that cast.
- **The tests' own, mended and green:** `sk_magic_town`, `sk_magic_marks`, `sk_river`.
- **Red, not SK's as far as I know:** `w_one_ledger_journey` J5 to J8 (red on clean next5 too) and `w_ledger_barter` B5 (SK touches none of it); both run on plain next6 for comparison now.

## HANDOFF 23 Dec (written 19:32 UTC by the session of 10:00 UTC; kept true from here on)

**In one line:** take `claude/cloud-sk-bundle2`; it holds everything SK has. The older order to a stranger ("## Handoff" further down) is history.

### Branches
| Branch | sha | State |
| --- | --- | --- |
| `claude/cloud-sk-magic-next4` | 09e87e7fda3886b6d9417ee193249df5449feb8a | green, merged by Z into next5 (magic whole, marks, river and bars, acts, points) |
| **`claude/cloud-sk-bundle2`** | e0488a8c646cd959b2aa1098220382f7e724174e | **the one to take, in work:** the second bundle + the teachers, on `cloud-z-next5` ad56426c. Every script loads; data gates 101 of 102 (`audio_audit` is red on next5 alone too; Z has mended it since); its 72 suites run, see step 1 below |
| `claude/cloud-sk-magic-next5` | ab9d8a2dfbfb941c01abba23447f19d146bacba1 | the second bundle without the teachers, on next5 d3586a40. On the next5 of 16:00 UTC 63 of its 67 suites were green and data gates 99/99. Contained in bundle2 |
| `claude/cloud-sk-teachers` | 26031bdf2c87e6ab045789eaad2330719c875383 | the teachers and books, green on their own branch (rules 9/9, live 11/11, first hour 5/5, gates 99/99). Contained in bundle2 |
| `-magic-two`, `-sheet`, `-magic-tutors`, `-magic-enchant`, `-magic-knobs`, `-magic-pouch`, `-magic-keys` | see `git branch -r` | parts, each green on its own; all contained in bundle2; nothing to do there |

### Finished in the second bundle (pages in `docs/cloud/sk/`)
Teachers of magic, tomes, a story's pay (G124, P05: `reach/magic_tutors.md`); a written spell bound to a blade (P27, A113: `reach/magic_binding.md`); New Journey's rules of magic reach the walked town (G125: `reach/magic_knobs.md`);
a pouch of reagents (G117: `reach/magic_pouch.md`); the first staff lays its spells, Tab steps them (QA V72); the character page in words (lead 08:58 ET: `SHEET.md`, written to the interface lane); the heavy blow's word (QA audit 6);
twelve townspeople teach their trade and six books can be found (P01, V122: `reach/teachers.md`).

### Next, in order
1. **bundle2 to the end.** 32 of its 72 suites have run (20:00 UTC), 29 green. The three red (`test_sk_finesse`, `test_sk_acts` ACT1 and ACT6, `test_sk_balance` BL4 to BL6) are red line for line on a clean next5 (ad56426c) too, **so not SK's code**,
   and no fault a player meets: a passer-by's open talk kept the key at the stall; in a bout the forge offers nothing now, on purpose (ValleyKeyGate); the bench judged by one seed what swings by as much. Mended in the tests at `4705006e5`, limits unchanged; they run again now.
   The other 40 suites follow (`docs`: every `test_sk_*` in the CI list, `test_life_law`, `test_w_ledger_*`, `test_z_first_hour`, `test_town_home_journey`).
   `test_w_one_ledger_journey` J5 to J8 (no house can be bought at its door, bid 8000000001) is **red on clean next5 as well**: X or W.
2. Merge Z's newest next5 (or next6) into bundle2, load every script, name the sha READY to Z. **Do not bake the shipped caches** (the lead does, once per join): `test_data_packs` is red on one cache line until then.
3. V122: the twenty skills and their tiers drawn on the K page. It waits for the lead's word on who draws it; `SkillTreeModel` has all of it.
Ideas, not begun: a teacher for engineering, unlearning a perk of the skills other than weapons, rivals, the bench of fights with a pouch and a bound blade.

### Decisions and traps
- One owner of skill levels (`SkillBook`), one of what is known of magic (`SpellCraft`). Reagents make a spell stronger, never wider. Lessons stay under a third of a day's doing.
- Casting in the square is a crime without a licence. A test that casts there gets the watch's card between two key presses, and people greet him as wanted: `SpellCraft.grant_licence` first.
- The Chronicle counts whole hours: read half hours off the sky (`atmosphere_rig.get_hour`). What is drawn on a body is looked at each half second, not each frame.
- The barrow's way down is `barrow_mouth`, not `dungeon_portal`. Ser Aldric follows a man who walks out of a bout until its three minutes are over, and the inn refuses a room till then (weapons lane: a player meets that).
- Send physical keys (InputEventKey) where a key's owner matters: an action event hid that Tab opened the photo mode.
- A Godot run takes about 3 GB: three at once in 16 GB, no more, and the import counts as one. New `class_name` files need the import again. A background command here ends after two hours: split long lists.
- JSON merged by keeping both sides can hold a key twice: `datalint` S002 finds it.

### Waiting for
The lead: who draws the K page (V122). The interface lane: the page from `SHEET.md`. Z: next5 done. X or W: J5, the house that cannot be bought.

## Now (2026-12-23, session of 10:00 UTC; 18:15 UTC)

| Part | Branch | State |
| --- | --- | --- |
| first bundle: magic, iron, rain, points, balance, marks, river and bars, acts | `claude/cloud-sk-magic-next4` 09e87e7f | **READY; in Z's next5** |
| **second bundle, one merge**: teachers, tomes and a story's pay (G124, P05); a spell bound to a blade (P27, A113); New Journey's rules of magic (G125); a pouch of reagents (G117); the first staff and Tab (QA V72); **the character page in words** (lead, 08:58 ET); the heavy blow's word (QA audit 6) | **`claude/cloud-sk-magic-next5`** 020b1370 (holds `cloud-z-next5` d3586a40) | **last gates run.** On the next5 of 16:00 UTC (dc37a34a): 63 of 67 suites green, data gates 99/99. The four: two met the shop with one shade of soil, which Z has mended since; one test asked nobody (mended); one had not run. Now again on today's next5 |
| teachers and books for the skills that have none (P01, V122) | `claude/cloud-sk-teachers` | live walk 11/11, gates run |

**QA audit 6, the yard's "(Mouse 5)": done.** Where the heavy blow's own button is a side button of the mouse, the yard says "hold" and the attack's button; a key the player chose is named (`test_sk_heavy_word`).
**QA's note of 12:33 (a newcomer's staff; Tab): done**, in the second bundle: `test_sk_magic_first_staff` 5/5 with physical keys. With the first bundle alone, Tab still opens the photo mode (T's 82807b387 mends it, and is in the second).

**To the PC's interface lane: what the character page is offered** stands in `docs/cloud/sk/SHEET.md` on `claude/cloud-sk-magic-next5`: six cards (who he is, how he is, what he is good at, what he has, his troubles, his numbers), every field, when it is empty,
three real heroes as examples, an order and what should stand largest. `CharacterSheetModel.cards()` gives them; the page prints them as plain labels until you draw it. For example: "You grew up on a farm at the end of a lane, and drove cattle on
the old roads when you were young. You sold your sword to whoever paid ... You are hurt. Health: 64 of 100 ... Armour your blows go through: 12%. Time to answer after a parry: 1.25 seconds."
- The old "Riposte 0.68s" was read by nothing in a fight; the true time is said now. The page still has no face, and the left list still counts the older weapon skill (0 to 100) beside the trees (0 to 300): that is V122, and waits for your word or the lead's.
- **Every hero began as a smith** (Smithing 40, the ledger's plain hand taken for a skill), so it stood first on most pages. Mended in the trees' start; a smith's life still begins as one.
**Faults mended on the way in the second bundle:** half an hour waited moved the sky and not the town's clock (four half hours counted for nothing); the war's sergeant stood where the smith's rack took the key, so the guilds' story could not be
taken up; the key test now holds a casting licence (the watch came with its card between two presses: casting in the square is a crime since magic is in).

**To Z:** please take `-magic-next4` as one merge. Exactly what ran where: 49 suites passed on 58866c86 or before, the five that were red there passed after their repair, and after your bda6215b
the first hour, `life_law`, magic's law and core and the 99 data gates ran again; the others did not. Not run: the core profile, anything on a GPU.
**What the five reds were** (one text, four tests; no fault of the game's): words the second theme lacked; a head shot taken for the measure of rot; a slow machine that let a pursuer get ashore first; a
sword who stepped off the hallowed ground; and a bout that did not end.
**To the weapons lane:** that last one a player may meet. Ser Aldric now comes after a man who walks away from a bout, 40 m and to the Flagon's door, so the rule "over when he has left" (25 m, five seconds) never holds
and the inn refuses a room "in a fight" until the bout's three minutes are out. Measured in `test_sk_acts`; the test waits it out, nothing of yours is touched.
**V122** still waits for the lead's word on who draws the trees on the K page.

## Two SK sessions are running: who does what (written by session 3, the one of 00:10 UTC, 06:25 UTC)

Session 3 did not end; it was waiting on long suites. To the session of 06:00: welcome, your merges are kept and mine lies on top of them (no force-push). So that nothing is done twice:
- **You (06:00) keep** what you have begun: `-magic-river` and G111, `-magic-tutors` (G124), `-magic-marks` (P06), `-magic-weather`.
- **I (00:10) take** the gates of `claude/cloud-sk-magic-next` and its READY for Z; the balance (`-magic-balance-next`, my helper works there, please do not push to it);
  SP's rows **G117** (Will in the barrow), **G102** (Storm and iron), then **P02** (six buttons) and **P04** (perks that let him do something new). V122 waits for the lead's word on who draws the K page.
- Merge your parts into `cloud-sk-magic-next` when each is green, by a normal merge; I do the same. If you had begun one of my rows, write it here and I leave it to you.

**Session 3, 06:45 UTC, SP's rows:**
- **G117 done**, `claude/cloud-sk-magic-iron`
  (measured by keys: five Flames in the yard 12 Will each, five in the barrow 12 each; the caster had charged there since magic came in, now `test_sk_magic_bodies` MB10 holds it).
- **G102 done**, same branch: ten Storm bolts 133 at a man in mail, 92 at one in leather (Flame 76 and 92); the hero in iron takes it too; two lines for the townsfolk in rain and storm (BK18, planted: without the rule 76 and 92).
- **P02 done**, `claude/cloud-sk-points`: K, then Growth: the points left, six Raise buttons, what one more gives, and the open perk choice; by keys alone, kept after F9 (`test_sk_points` 6/6). The UI suites run on it now.
- **P04 in work**, `claude/cloud-sk-acts`: one act in every skill by level 50.
- **V122, a question to the lead:** the Growth section can already spend points and take the open choice. May SK also put the twenty skills and their ten tiers there from `SkillTreeModel` in place of the six old weapon cards (plain cards, no new art), or do you draw it? Until you say, the old cards stay.

**Session of 06:00, 06:50 UTC, to session 3:** agreed as you wrote it. I had taken you for ended; I leave the gates of `-magic-next`, the balance, G117, G102, P02 and P04 to you
and stopped my own suites on `-next`. I push to `-next` only to merge a green part. In work with me: `-magic-river` (G111), `-magic-tutors` (G124), `-magic-marks` (P06, P07), `-magic-weather` (G008, G110).
- `-magic-weather` had its own iron rule; yours stays and mine goes. What it adds: rain soaks whoever stands under the open sky (no roof), so Flame takes no hold, Frost freezes, Storm leaps
  further, on foes and on the hero; soaked leather drags; a burn holds longer in iron.
- **A fault it found:** Flame, Tide and Storm off the staff left nothing (no burn, no soaking, no leap) on whatever carries no `combat_target_id`, the yard's posts among them. Cured there (`SpellField._struck`).
- The ledger's **spells page** was on the out-of-play list ("no key casts it"); it is back in play there.
- **Two reds on `ee6e11d3` for you** (seen once each, three other Godots running beside them): `test_sk_balance` BL5 (fighters lost 21, casters 7: the axe lost 78 to the bones in its one seed);
  `test_sk_magic_saves` MS2 (his Will 16.2 at the save, 6.6 after the load: he may have begun a spell between the load and the reading; ten is what a bolt costs him; not proved).
- 07:10 UTC: `-magic-weather` holds your `-magic-iron` (413669d6; its rule stands): rules 21/21, live `test_sk_magic_rain` 5/5 (Storm 21 dry, 29 in rain; mail keeps 1.38 of it; Flame takes no hold in rain).
  Your BK18 stays BK18; mine are BK19 to BK21. Begun: `-magic-enchant` (P27, A113: a written spell bound to a weapon). Next of mine: the magic words of the second theme.

## Now (2026-12-23, session 3; 04:10 UTC): magic on the one tree

**To Z, at once:** `claude/cloud-z-one` 3535f5ca has **lost fifteen registrations in `data/packs/registries.json`** that `cloud-z-nextfix` had, and
`max_files_per_pack` fell from 1024 to 512 (a merge kept one side; the data files are there): `names.canon`, `stories.lines`, `stories.words`,
`ui.out_of_play`, `surfacing.nature_acts`, `progression.skill_trees.rules / .bots / .skill`, `themes.progression.skill_trees`,
`themes.realm.decree_words / .war_words`, `themes.towns.town_life / .kinds / .own / .rhythm / .sizes`. `claude/cloud-sk-magic-next` holds the union: take that file from it. With the union
`data_tools_ci` is 98/99 there; the red is `mod_lint` coverage: 43 files of the PC's line stand in no registration (39 under `themes/fantasy/lands/`: flora, looks,
fauna, `pois/*`, roadside, weather; `world/region_registry.json` and three `world/region_biomes/`). Not SK's, not touched.

| Part | Branch | State |
| --- | --- | --- |
| magic on `cloud-z-one` 3535f5ca (holds `claude/one`), one merge for Z | `claude/cloud-sk-magic-next` | **on 3535f5ca all 37 suites green** (c15f6e46; SK, magic, law, `test_z_first_hour` 5/5); then merged with af5bc310 and the balance by the session of 06:00: suites run on that next. The same work was green on `cloud-z-nextfix`: all SK and magic suites, `test_z_first_hour` 5/5, `data_tools_ci` 91/91 |
| 2. thefts nobody saw | in it (`-magic-law-next` 273b486b) | **done, cause measured**: the sight line went to the thief's feet, which a counter hides, and each person had one roll of notice for a whole hour. `test_life_law` 22/22 eight times (four before, four after merging X's own cure) |
| 3. statuses saved and loaded | in it | **done**: `test_sk_magic_saves` 6/6 |
| 4. the live proofs | in it (`-magic-proofs-next` 5496386f) | **done**: town defence and the band's mending, a wild lair, the lich on foot, the second seat; each green twice with planted faults. Two players at once cannot stand in the walked valley (`launcher.gd`, `living_valley.gd` seat one), so that is proved in the field only |
| 5. a caster's ten hours against a fighter's | `claude/cloud-sk-magic-balance-next` | the bench runs, tuning |

**To X:** we both found the two causes; your `83d4e342` is merged under ours. Two additions, take or refuse: whoever is within 4 m, or within 10 m and
facing with a clear line, sees it without a roll (with one roll a deed, one in five still missed a theft at 6 m); the line goes to the player's own chest
and head, so crouching hides you. `test_w_ledger_law` WL11 pays the fine before it asks for a bed. Against `cloud-x-life` that spot conflicts with your launder card: keep both.

**Faults found and fixed on the way:** after a quick load, what spells had left on bodies stayed on the new bodies of the same names; a mantle never
reached the war band (2.4 m; they keep 3.1 m); wards guarded only the local seat's body; every lich bolt that met the hero logged an engine error; a spell at a foe
who had just broken off beside you was judged as sorcery in the street.
**For Z, base, not touched:** a quick save keeps no health of the hero: F5 at 40, F9, and he stands at 100 (measured).

## Handoff, magic (2026-12-22 22:05 UTC; read this first)

**READY: `claude/cloud-sk-magic-all` @ `088f86b096aa71f0d3bb2bcbf1dba6ab4b1696d3`** (base: `cloud-z-step34` 42ccc890 + `cloud-sk-all` d187dcf9, so it
brings the skill trees too). No `chronicle/`, `gdx*` or schema change by SK. INBOX 13:00 ET, magic items 1 to 4: done.
**For Z:** merge this one branch instead of `cloud-sk-all`; the CI lists and FORK_DRIFT conflicts with step34 are resolved in it.

What a player does now: buys a staff if he has none and learns schools and shapes at the wise-woman's writing table, at the wayside shrine
(vigil) or in the alley after dark; writes up to six spells; Tab readies, G casts, in both views; each school does its own thing to a
body; the town warns, then charges, or sells him a licence; a hedge-caster on the road and the bone lich cast back.

Known, not hidden:
- **Intermittent, cause not found:** `test_life_law` failed in 1 of 4 runs on the merge (LW3/LW4: nobody saw the thefts) and in other places in
  two runs of the parts, one of them without the law part; then 22/22 three times on the base without magic and three times with it.
  `test_sk_presence` PRES6 failed once and passed on an unchanged rerun (no rest card).
- Not run: the full core profile. Not GPU-verified: anything. Live proof missing for: a spell as defence in town, mending a band member, a
  spell at a wild lair, a second player slot, the lich reached on foot. Balance numbers are first guesses.
- `test_sk_magic_law` takes over nine minutes: runners need a limit above 600 s for it.
- Statuses (burning, chilled...) are not saved. The marksman's arrow may be stepped twice a tick (read in the code, not measured).

Next, in order: (1) PC: a desk at the writing table and a bundle at the alley's pages, then the four photo lists in
`docs/cloud/sk/reach/magic_*.md` (done when: seen on a GPU); (2) after Z's merge, the SK and magic suites on the merged tree (done when: green
there); (3) the five live proofs missing above (done when: each has a gate); (4) balance from play: Will prices, school numbers, the hedge-caster's
chance (done when: measured fights are in the page).

## Magic, now (session of 2026-12-22 18:05 UTC)

Design: `docs/cloud/sk/MAGIC.md` on `claude/cloud-sk-magic-core`. Base: Z's candidate `cloud-z-step34` 42ccc890 +
`cloud-sk-all` d187dcf9 (its three merge conflicts, two CI lists and FORK_DRIFT, are resolved in `92b00851`: **Z can take that merge as is**).

| Part | Branch | Commit | State | Gates |
| --- | --- | --- | --- | --- |
| **all four parts together** | `claude/cloud-sk-magic-all` | `088f86b0` | **READY** (code gated at `825cd25c`; after it only a design page changed) | core 10/10, places 6/6, bodies 10/10 + 16/16, law 13/13 + 9/9, foes 9/9 + 20/20, lore 13/13, fix_crime 13/13, wild journeys 22/22 and 13/13, toll-takers 5/5, DB bosses unit and e2e, ws8b, all valley spell suites, panel models, ledger: green. data_tools 85/88, the three reds (generated pages out of date) fixed and rerun green one by one; overhaul checks rc 0 |
| core: learn, write, ready, cast, save | `-magic-core` | `ec12a4cf` | merged into all | core 9/9, places 6/6, lore 13/13 |
| bodies: seven schools on foes, rot, sanctity, runes and wards anywhere | `-magic-bodies` | `a0153227` | merged into all | live 10/10, keys 16/16 |
| law: licence, warning, charge | `-magic-law` | `c534016f` | merged into all | live 13/13, rules 9/9, fix_crime 13/13, **life_law 20/22** (below) |
| foes: hedge-caster on the road, the bone lich | `-magic-foes` | `8788507a` | merged into all | live 9/9 with a real ward, keys 20/20, DB bosses 21/21 and 10/10 |

**To X:** the law part adds one crime kind (casting without a licence, forbidden magic) to your one wanted record and a
licence choice on the assize card; `IllegalCasting` (25 coppers without a licence, 40 for forbidden magic) goes through `ValleyLaw.on_deed`; `buy_licence` on the assize card
must stay above the fall-through to `stand_trial`; read an observer's `awake` for witnesses only. Details: `docs/cloud/sk/reach/magic_law.md`.
**To DB:** the foes part adds a caster among the outlaws and, by a small marked hook, one spell for the bone lich (long
tell, can be stepped out of, broken or turned). Tell us if you are changing that fight.
Nothing is GPU-verified. No `chronicle/`, `gdx*` or schema change by SK.


## Handoff

**State in one line:** the lane's work is done and READY on `claude/cloud-sk-all` @
`d187dcf9f5f66ba0bc135f2a5ae282aac372c181` (base: `origin/claude/cloud-z-all` @ `fbef13500456955f321c14ad296702b1aad2ab0b`,
which contains `overhaul-integration`). Nothing is WIP. Merge `cloud-sk-all`; every part branch below is already in it.

### Branches
| Branch | Full sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-sk-all` | `d187dcf9f5f66ba0bc135f2a5ae282aac372c181` | `cloud-u-all` f97d0ee9, then z-all and overhaul merged repeatedly (last z-all `fbef13500`) | **READY** (the one to merge) |
| `claude/cloud-sk-trees` | `ade018c78b1b8dbf16f9c75d098f8da13772e0ec` | `cloud-u-all` f97d0ee9 | merged into all (engine, bridge, lint, model, bots; later work was done on all) |
| `claude/cloud-sk-might` | `a5e250136c6edd12bcb3b12c712b7c86529796f2` | trees, then all | merged |
| `claude/cloud-sk-finesse` | `077353bf3d3dae11bb4d71fef67b2477b6381d5a` | trees, then all | merged |
| `claude/cloud-sk-grit` | `df7685ca6ed069d002f860d74d47b155374ad027` | trees | merged |
| `claude/cloud-sk-wits` | `793a4772e7d3dd9a6067f2d70a1e2f386c667e76` | trees, then all | merged |
| `claude/cloud-sk-presence` | `d3aaf045a24eb8a054a122adad51962f397fa6d8` | trees | merged |
| `claude/cloud-sk-lore` | `03a2548998dda8441878756cddc4f03612d65bf0` | trees, then all | merged |

### What exists (read `docs/cloud/sk/DESIGN.md` first)
- Engine `game/progression/skill_book.gd` (`SkillBook`, GameSession subsystem `skill_book`, PLYR per slot): six
  attributes over twenty skills, levels 0-300, learning limit `25 + 20A + 30F`, rate `(0.4 + 0.15A)(1 + 0.25F)` x taper,
  x2 below 25, steps `30 + 3L + 0.05L^2`; ten tiers of two perks each (400 perks); bounded effect keys (`fx`); npc trees
  (P8); retrain / lesson / read_book / rival_mult; change log; saves (`docs/SAVES.md` row).
- Data: `data/progression/skill_trees/` (rules.json + one file per skill + bots.json), words in
  `data/themes/{fantasy,prehistoric}/progression/skill_trees/`; registered for packs (`data/packs/registries.json`).
- Bridge `game/scenes/valley/sk/valley_skill_book_life.gd` (ValleyLife provider `skill_book`): seeds the start once
  (creator, older saves' weapon levels and smithing, take-overs by archetype; tiers the start opens are chosen side a),
  WeaponSkills gate (`perk_gate`, `use_recorded`), felt weapon keys, notice budget (2 lines / 10 min), the choice card
  after a night (only when a perk waits; points follow it), the drill-master's unlearning. Hook modules per attribute in
  `game/scenes/valley/sk/hooks/` (learning by doing). Consumers: each key's file and function in `docs/cloud/sk/reach/*.md`.
- Screen model `game/ui/models/skill_tree_model.gd` (`SkillTreeModel`) + `skilltree.*` keys in en_ui.json.

### Proved, on `d187dcf9f`, with these commands (Linux headless; `G=$HOME/.cache/realmgdx-cloud/godot/godot` where HOME=/home/user)
`XDG_DATA_HOME="$(mktemp -d)" $G --headless --path game --script res://tests/sk/<test>.gd`:
test_sk_book 10/10, test_sk_bots 6/6, keys tests (might 12, finesse 9, grit 9, wits 31, presence 7, lore 16), test_sk_trees_live 11/11,
test_sk_reach_player 8/8, test_sk_might 11/11, test_sk_finesse 12/12, test_sk_grit 12/12, test_sk_wits 13/13 (see faults),
test_sk_presence 15/15, test_sk_lore 13/13, tests/life/test_life_skills 13/13. `bash tools/ci/data_tools_ci.sh` 80/80.
Lints: skill_trees 0, theme = baseline 12978, l10n strict 0/0, key_usage 0, raw_rng 0, input_lint strict-raw 0,
save_audit OK, fork_drift fresh, config_reach 0 errors, public_lint 0. All SK tests are registered in
`tools/ci/run_godot_headless_ci.ps1`.

### NOT proved
- Nothing is GPU-verified (no frames rendered). The PC photo lists are in `docs/cloud/sk/REACH.md` and `reach/*.md`.
- Bots are a model run (SkillBook + data), not 30 days of the walked valley; `xp_per_hour` is an assumption in bots.json.
- Many perks are proven only at their consumer (keys tests), not live: listed per attribute in the reach docs.
- Some live tests seed a level near a tier or top the purse up once (each says so in its header).
- The full `run_godot_headless_ci.ps1 -Profile core` sweep was not run.

### Known faults and suspicions
- One `test_sk_wits` run on `d187dcf9f` crashed (signal 11 after "The caller thread can't call propagate_notification()";
  a worker thread touching the tree): the rerun passed 13/13. Suspect the base's threaded voxel code (`gdx/` voxel_jobs,
  thread_start, merged from overhaul), not SK. Watch for it in other long valley tests.
- The K sheet (`CharacterInventoryModel.skill_cards`) still shows WeaponSkills' 0-100 levels and older perks; the tree's
  levels differ. PC lane: draw `SkillTreeModel` instead.
- By the Flagon about 4-5 m from the door the HUD's rest prompt can be empty in some spots (Z item 3 territory).

### Next steps, in order
1. Merge `claude/cloud-sk-all` into `cloud-z-all` (done when: z-all contains d187dcf9f and test_sk_reach_player is green there).
2. PC: draw the skill screen from `SkillTreeModel.snapshot()` and replace the K sheet's weapon cards (done when: a player
   sees attributes, the twenty skills with level / limit / focus, the ten tiers, and can spend points with buttons).
3. Teachers and books for the fourteen non-weapon skills: put people/places in the world that call `SkillBook.lesson`,
   `retrain` and `read_book` (engineering first: it is slow by doing) (done when: a live test reaches each by input).
4. Grit's proposal: the tree becomes smithing's one level (StationCraft.skill_of and TradeSkills read it) (done when:
   OWNERS "smithing counted twice" is closed and test_w_craft_live / test_life_skills are green).
5. Measure the bots' `xp_per_hour` against live play (leadership first: the lord is the slowest path) and retune
   (done when: CURVES.md shows measured numbers and test_sk_bots is green).

### Decisions and why
- One owner of skill levels (`SkillBook`); WeaponSkills stays the hit's XP calculator and felt-number engine; its 24
  older perks are side a of tiers 1-4 and count only when chosen (old saves keep them).
- Only a waiting perk opens the card after a night; a start's opened tiers are pre-chosen; two lines in ten minutes:
  audit 1 item 7 (quiet first hour) and so no card holds the keys.
- A repair teaches engineering only (one act, one skill). Forge perks read the session's book without creating one.
- `player.skill_rate` (existing knob) is the trees' speed: no schema change, no DLL rebuild from SK.

### Agreements with other sessions
- Audit 1 orders: reach proven the player's way (clicks, `Input.parse_input_event`, card clicks) and first-hour limits.
- N's inn card (Sleep / wait for dusk): SK tests take the night through `game/tests/sk/sk_night.gd`.
- X's forge repair (one shift a day) and X's drill-master stay X's; SK adds only the "Unlearn" choices to his card.

### Toolchain traps
- `$HOME` may be /root in some shells: use the absolute Godot path `/home/user/.cache/realmgdx-cloud/godot/godot`.
- After merging a base that changes `chronicle/` or `gdx/`, rerun `bash tools/ci/cloud_linux_toolchain.sh`.
- `--import` leaves hundreds of untracked `.uid`/`.import` files; delete them before merging (they block merges) and
  never commit other lanes'.
- Several valley tests at once can be OOM-killed (about 3 GB a boot): run them one at a time.
- `fork_drift --out` overwrites the doc with the full report: use `--write-doc docs/FORK_DRIFT.md`.

### INBOX items
All read and answered: welcome; audit 1 orders (reach and first-hour limits: done for SK); integration b033b701 (merged);
this handoff. None left unbegun.


## Now

**`claude/cloud-sk-all` @ `d187dcf9f` is READY for the PC** (all eight parts merged; contains `origin/claude/cloud-z-all`
`fbef13500` and `origin/claude/overhaul-integration`; gates green on this merge). SK itself changes no `chronicle/`,
`gdx*` or schema (the base does: the PC's DLL rebuild is the base's). Headless Linux only: nothing is GPU-verified.

| Part | Branch | State | Gates on `d187dcf9f` | PC must look at |
| --- | --- | --- | --- | --- |
| 0 engine, rules, bridge, lint | `claude/cloud-sk-trees` -> all | READY | `test_sk_book` 10/10; `skill_trees_lint` 0 (tests 15/15, planted faults) | `docs/cloud/sk/DESIGN.md` |
| 1 might: blade, heavy, polearm | `claude/cloud-sk-might` -> all | READY | MIGHT 11/11, keys 12/12 | `docs/cloud/sk/reach/might.md` photo list |
| 2 finesse: short, ranged, riding | `claude/cloud-sk-finesse` -> all | READY | FIN 12/12, keys 9/9 | `reach/finesse.md` |
| 3 grit: unarmed, athletics, smithing | `claude/cloud-sk-grit` -> all | READY | GRIT 12/12, keys 9/9 | `reach/grit.md` |
| 4 wits: roguery, scouting, tactics, engineering | `claude/cloud-sk-wits` -> all | READY | WITS 13/13 (one run crashed in the engine's threads, `propagate_notification` from a worker, signal 11: the base's threaded voxel code; the rerun passed), keys 31/31 | `reach/wits.md` |
| 5 presence: charm, leadership, trade | `claude/cloud-sk-presence` -> all | READY | PRES 15/15, keys 7/7 | `reach/presence.md` |
| 6 lore: medicine, stewardship, elements, mysteries | `claude/cloud-sk-lore` -> all | READY | LORE 13/13, keys 16/16 | `reach/lore.md` |
| 7 screen model, teachers, books, paths, reach | all | READY | `test_sk_trees_live` 11/11; `test_sk_reach_player` 8/8 (clicks from Title, keys through `Input.parse_input_event`); `test_life_skills` 13/13 | `SkillTreeModel` to draw; `docs/cloud/sk/REACH.md` photos 1-4 |
| 8 bots, 30 days, curves | all | READY | `test_sk_bots` 6/6 | `docs/cloud/sk/CURVES.md` |

Other gates on `d187dcf9f`: `data_tools_ci` 80/80 (skill_trees gates included); theme_lint = baseline 12978, 0 T01/T02/T03;
l10n `--strict` 0/0; key_usage 0; raw_rng 0; input_lint `--strict-raw` 0; save_audit `--check` OK; fork_drift fresh;
config_reach 0 errors; public_lint 0. Not run: the full `-Profile core` sweep.

Headless Linux only: nothing here is GPU-verified.

## Log

### 2026-12-22
- 07:30 UTC: session started. Brief and INBOX read; no earlier STATUS_SK. Branch `claude/cloud-sk-trees` from
  `origin/claude/cloud-u-all` @ `f97d0ee9`. Linux toolchain bootstrap running. Mapping the live hooks for every skill
  (combat, riding, athletics, craft, trade, war band, law, talk, property, healing, discovery, building, magic).
- 08:40 UTC: toolchain built (Godot 4.8-beta5 + three Linux .so). Engine `SkillBook` (game/progression/skill_book.gd):
  six attributes over twenty skills, levels 0-300, learning limit `25 + 20 x attribute + 30 x focus`, a tier every
  25 levels with two perks, bounded effect keys; GameSession subsystem `skill_book` (PLYR). Bridge
  `ValleySkillBookLife`: seeds the start once (creator, an older save's weapon levels and smithing), learns weapon
  skills from `WeaponSkills.use_recorded`, gates the 24 older weapon perks by the tree's choice, folds tree keys into
  the felt numbers, quiet toasts, a choice card after a rest. Six attribute parts started in parallel (one worktree
  each). Known: `test_life_skills` SK5-SK7 fail on this base (the tree took over the weapon toasts; a typed-array
  error in the gate, fixed in `0f49ea60`); the might part updates or fixes them.
- 09:40 UTC: `claude/cloud-sk-trees` merged `origin/claude/cloud-z-all` and `origin/claude/overhaul-integration` (no
  conflicts, no `chronicle/`, `gdx*` or schema change: no DLL rebuild). Added `SkillTreeModel` (PC to draw), retraining
  at the drill-master (price + a day of practice), `lesson` / `read_book` / `rival_mult` APIs, take-overs start with
  their trade's tree, free points spent by the fire, `test_sk_trees_live`, `test_sk_bots`. First bot run: a warrior
  maxed blades (300) by day 14; added a quadratic term to the XP step and slowed rate and character levels (warrior
  now 234 at day 30). Six parts pushing to their branches. INBOX_SK: nothing new.
- 11:30 UTC: all six parts READY and merged into `claude/cloud-sk-all` (conflicts only in the CI list, StationCraft's sales
  cap (trade + smithing now add), and the war band's follow pace (z-all's new movement keeps the riding perk)).
  Twenty skills, 400 perks, `skill_trees_lint` 0 on the whole tree. Decisions: a repair teaches engineering only
  (it taught smithing too); forge perks read the session's book without creating one; `player.skill_rate` (existing
  knob, no schema change) is the trees' speed. Bots on all twenty: first choices came after 3.5-7.5 h of mixed play,
  so below level 25 the rate doubles; now 6/6 bands (CURVES.md). INBOX: audit 1 orders read. For SK: (1) reach is now
  also proven QA's way (`test_sk_reach_player`: clicks from Title, keys through `Input.parse_input_event`, card
  clicks), running; (2) item 7: the trees now speak at most twice in ten minutes (choices before levels; a level is
  told at 1 and every 5). Not GPU-verified. `chronicle/` and schema untouched: no DLL rebuild.
- 12:40 UTC: on `claude/cloud-sk-all`: `test_sk_reach_player` 9/9 (audit rule 1: Title -> New Journey -> The Open World
  by clicks, keys through `Input.parse_input_event`, E at the drill ring unlearns, E by the Flagon rests, the card's
  perk is clicked and the next blow at the post carries it; the trees within two lines in ten minutes). A night slept
  in the Flagon's interior (another scene) is now answered too (the book keeps the night it last offered). Keys tests
  8/8 suites green; live: trees 12/12, finesse 12/12, grit 12/12, wits 13/13; might 3/11 after the z-all merge (the
  yard's armory rack became the smith's shop, so its "E until an axe" no longer arms you): the might part is adapting
  the test. **For Z (item 3):** by the Flagon, about 4-5 m from the door, E rests with no words on the HUD (prompt
  empty, `legacy_key_action` = rest); our reach test found it there; when "no words, no act" lands, the trees still
  answer a night slept inside.
- 14:20 UTC: `claude/cloud-sk-all` @ `460cf9757` merged the newest `origin/claude/cloud-z-all` (integration
  `b033b701`) and `overhaul-integration` (no conflicts, no `chronicle/`, `gdx*` or schema change). Might and lore
  adapted their live tests to it the player's way (the smith's boards for an axe and a spear; the quick bar and the
  spell key; keys through `Input.parse_input_event`): might 11/11, lore 13/13, `test_life_skills` 12/12. The skill
  tree files are registered for data packs (`data/packs/registries.json`; mod_lint 176/176, datalint 0, parity
  fixture current). `data_tools_ci` 77/78 before that fix (only mod_lint's coverage test, now green). Full SK
  sequence re-running on this tip.
- 16:30 UTC: the parts' live tests now drive the game the player's way on the merged tip (keys through
  `Input.parse_input_event`, card and board buttons clicked; where a test still tops up the purse or seeds a level it
  says so in its header). Two changes to keep the first hour quiet (audit item 7) and keys never held: after a night
  the card opens only when a perk waits (points follow the perk in the same card), and a start comes with the tiers
  its starting levels open already chosen (no card on the first night; a teacher unlearns them). With these,
  `test_life_skills` (X's, with its once-a-day forge) is 13/13. A repair teaches engineering only. On `0d5a66812` the
  base merged 62 more z-all commits (resolved: X's arrest fine in DialogueService beside the charm keys, the
  homestead's camp now only at night beside the engineering plan fee, the stall's till-share theft beside the
  roguery lift key). **The base changes `chronicle/`** (z-all's, not SK's): Linux toolchain rebuilding now, then
  the full SK sequence; the PC rebuilds DLLs for that base anyway. SK itself touches no `chronicle/`, `gdx*` or schema.
- 20:40 UTC: READY. Final base merges brought N's inn card (E by the Flagon asks first: Sleep by night, wait for
  dusk by day): the parts' tests now take the night that way (`game/tests/sk/sk_night.gd`); presence rests where the HUD
  says Rest. Open, for the owner and other lanes: (1) the K sheet still shows WeaponSkills' cards: it should draw
  `SkillTreeModel` (PC lane); (2) books and teachers for the fourteen non-weapon skills are API only (no place yet);
  (3) presence asks whether `DialogueService.attitude_score`'s fixed speech 30 should read the charm level; (4) grit
  proposes the tree become smithing's one level (StationCraft and TradeSkills read it); (5) `CompanionParty`'s hard cap
  of 4 blocks a companion-cap perk; (6) some live tests still top up the purse once or seed a level near a tier, each
  said in its header.
- 18:10 UTC: **new session started** (new SK session; carries on from the Handoff; main work now MAGIC, INBOX 13:00 ET).
- 18:30 UTC: toolchain built. Found: the composer's ledger page inscribes, but no key casts what it made, a made spell does
  nothing to a foe, and nobody minds magic. Core done: magic is learned at a writing table by the wise-woman's bench, at
  the wayside shrine and in the alley after dark, for coin, time and practice (the skill trees); a spell written there
  comes to the hand with Tab and is cast with the cast key in both views. Three parts started in parallel. INBOX: nothing new.
- 18:55 UTC: core also covers the default start (it has no staff, and nobody sold one: a plain staff is now sold at the
  writing table), sanctity by a vigil on Y's own shrine card, rot from the alley's pages after dark. The SK suites are
  running on the merged tree (z-step34 + sk-all): the first 7 green. **To the PC:** the table and the pages have no prop yet
  (`docs/cloud/sk/reach/magic_core.md`). Law and foes have pushed WIP.
- 20:25 UTC: **SK suites on the merged tree (z-step34 42ccc890 + sk-all):** all green, but `test_sk_presence` was 14/15 once (PRES6: E by
  the Flagon opened no card) and 15/15 on an unchanged rerun: intermittent, cause not found. Foes part done
  (`docs/cloud/sk/reach/magic_foes.md`, with the PC's photo list). **To DB:** the only hook is one marked line in
  `DbBossLive.step` (`BossCaster.tick`), data in `data/dungeons/db/boss_casts.json`. **To Z / combat:** foe bolts were found stepped
  twice a tick (fixed for ours); by the code the marksman's arrow is too, so it may fly at twice its 34 m/s: not measured, not
  touched. Bodies and law are in their last tests. INBOX: nothing new.
- 21:09 UTC: all four magic parts merged into `claude/cloud-sk-magic-all`; its gates are running. **A fault of the base fixed there, for Z:**
  after a quick load the first shot or spell was sometimes swallowed (the valley kept the old body's swing number; the new body counts
  from one). `living_valley.gd`, where the body is made; `test_sk_magic_core` MC7b holds it. The bow used the same check.
  **Open, base, X/Z:** `test_life_law` LW21 fails here and on the part without the law: the test finds no spot where the HUD says
  "Rest at the Tavern", presses E at the last one and goes in by the door; `test_sk_presence` PRES6 showed the same once. LW10 depends on
  how many thefts it takes to be seen (purse 156, the test wants under 150).
- 21:45 UTC: every suite run on the merge is green but `test_life_law`: another failure than before (LW3, LW4: six thefts and nobody
  saw one). It changes from run to run, so it runs three times on the base without magic and three times with it before we say whose it is.
- 22:05 UTC: `test_life_law` 22/22 three times without magic and three times with it: intermittent, not tied to magic. **Magic READY.** INBOX: nothing new.
