# Cloud DB -> lead status (dungeon kinds and sizes, bosses, loot, difficulty, life after)

<!-- newer-begin -->
## HANDOFF 1 January 2027, evening of this account (newer DB session: the captive and the gate)
It stands beside the older session's handoff below, which has everything else. I saw the lead's order to stop only at 14:49 UTC; nothing new was begun after that. All is pushed. Headless on Linux: **nobody has seen cage, man, key, gate, winch or rope on a screen.** No library, no bake; a fresh tree needs `--import`.

### 1. Branches, each holds the one above it
| Branch | Full sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-db-captive` | cba4c5441ba78fe5274684b314d2b3a8c30479ad | DUNGEONS' `prod-dungeons-lords` 3054286874 | **`test_db_captive_played` 33 of 33 on exactly this sha**, all three ways, saved and loaded in the middle, with their plants |
| `claude/cloud-db-gate` | df313a2cff42f88fc0e0d1b7a081a07a7d910f1e | the captive | **`test_db_gate_played` 30 of 30 on exactly this sha**, all three ways, the same |
| `claude/cloud-db-moments-deal` | 82a89f54bba93e03e37f927d3066bb87663c1334 | the gate | **a proposal to DUNGEONS, in their file** `site_moments.gd` (`choose`, `deal`): `test_site_moments` 9 of 9 on the same files |

None is READY: their base is DUNGEONS' unfinished branch, and they go in with it. They use DUNGEONS' joint as it is written in `docs/cloud/db/MOMENTS.md`; the two kinds are described there. New in the joint: `goes_out(fell)`, a word to the moment when he leaves the place by any way (two lines in `ValleySiteDungeons.left`), and `riddle_rooms(plan)`.

**What a player meets.** *Captive* (warren, hideout, gaol, shrine, where goblins, outlaws or a cult live): he calls, says where the key is, names a hidden wall or the way behind the chief. Three ways: the key on a belt (off a dead man or one who has not noticed); on a post, and the man is lame; or he is one of theirs and walks out alone. The hasp broken, all in earshot come. Left alone with a foe he dies. The village speaks of him, home or dead. *Gate* (those, hold, cove): falls when he crosses the middle, takes the purse, or is seen; the rope cut first, never. Four seconds at the winch raise it; outside hangs a chain; whoever leaves another way finds it up.

### 2. Found on the way
- **Without the proposal the gate was met in none of twelve worlds and the captive went the same way 12 times of 13.** Ties went to the first kind of the list, every country began with the first way, and a place whose kind found no room got nothing. With it: captive 10 (2, 5, 3 by way), gate 4 (cross 3, bait 1, **watch never**), in worlds 1 to 12. Coves and holds are all laid out by hand there and have no moment.
- The winch once stood beside a riddle's tap, and the key took the tap: neither moment stands in a riddle's room now.

### 3. Next steps, in order
1. DUNGEONS: take or refuse the proposal; then merge `-gate` (or `-moments-deal`).
2. AU's `claude/cloud-au-calls-great` in the same join. The signals have AU's names; "hurt" and "falls" (the captive) have no sound. Nothing has been heard.
3. Look at both, at the places the suites name; then `every_script_loads`, `first_looks` (the two new scripts draw and are not on `first_looks_account.json`), bosses_e2e, posts and mouths on the join. None of these has run on my branches.

### 4. At the runners
Nothing of mine.

### 5. Not proved
- By keys means: health given back and the foes held still, so the way is proved and not the fight. Nobody has fought in the hall behind the gate, nor led the captive past living foes.
- Six places of tier 2 were played (hideout, warren, shrine), each put by the test in the place of a country's own dungeon in world 1. Gaol, hold and cove were not played.
- Two objects are left over at the end of both suites; I have not looked whose they are.
- He follows on the first level only, up no stair and down none; companions follow nobody underground, so "with a follower" is tested for nobody. A lord in the hall is ruled out, not tested.
- Lints on my tip: theme, l10n, literal, raw_rng, datalint, fork_drift 0 errors. `data_tools_ci.sh` was cut off after nine minutes, half way; its reds up to there name none of my files: config_lint L21 (blight_pod), save_audit (`places_table.gd`), input_lint (`lord_fight_film.gd`), signal_fit (`card_tells`, `tell_task`), and audio_audit for want of scipy here.
<!-- newer-end -->

## HANDOFF 1 January 2027, evening of this account (older DB session, written 14:12, last results 14:19 UTC)
It wins over everything below it. Everything is pushed; nothing lies only on a machine. All of it ran headless on Linux: **nobody has seen any of it on a screen**, and no frame time is a GPU's. The newer DB session writes its own part (captive, gate).

### 1. Branches
| Branch | Full sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-db-one-fall` | 4e5ff607a4aacd0adf00b77ce882499f173b7cd6 (tip 1303fe2b37f8c92f143a2669b983fc76ae99916d: play tool only) | king's branch | **in the next build already** (66d7fd86557b64b4297ea51750ca5e06c4c83e05) |
| `claude/cloud-db-heard` | 17202c201263776d4c42d8cefd90f6b1d82e406a | the named build 66d7fd86557b64b4297ea51750ca5e06c4c83e05, second-lord, steps, Y's 084eae42b0 | **NOT READY: `test_foes_come` is red and four suites are missing** (2). For the batch after |
| `claude/cloud-db-ledger` | c060ba2640481db1f8ffc53e9b71e8ef374ff4dd | `-heard` + MQ's 7d1a3f7e010d7a2d023e1dbb016fa5116a56b4f8 | **NOT READY: its round had only begun** (2). Take this one in place of `-heard` once it is green; it holds it |
| `claude/cloud-db-told` | f3fd73feff | `cloud-z-p4` | the cure of after_reach alone; `-heard` holds it |
| `claude/cloud-db-queen` | 1187e67667ff3b2d127c5eb9c3f0e86b12720390 | batch 13 | as in the handoff of 30 December, untouched |

None needs a new library or a bake; a fresh tree needs `--import`.

**What `-heard` holds:** second lords and the kinds of place dealt (country number 5 on); a talk is heard out; stairs in 34 of 42 small rooms, with the eight others named in the test (`MARKS`); a riddle's things only where one can come to them; `DbBossEnd.ended`; `SitePreset.heard`; the town's word on a fall is kept for the next one he speaks to.
**What `-ledger` adds:** the one who wanted a place ended pays in the town and nothing is paid below (`PlaceAskers.pays_in_town`); the Ledger lists only places he has heard of and hands out no work; "Are there old places under these hills?" can be asked in every town, nearest first from where he stands, and what he is told stands on his map.

**Green, on exactly this sha.** What was not run again on a later one is open there.
- **1b2273867d:** every_script, barrow_halls, barrow_e2e, barrow_king, howe_keeper, boss_duels, bosses_e2e, bosses_unit, lord_halls, lords_owe, site_dungeon_plan, site_dungeon_story.
- **c3f7738513:** after_reach, judge, kind_deal, kinds, loot_rules, lord_deal, lord_event, lord_ship, lord_sluice, lords_stay, mouths, posts, save_worst, site_after, dungeon_roost, lord_roofs, lord_rooms, region_entrances, shipped_cache_fresh, site_closed, site_composer, site_ladders, site_made, site_presets, site_puzzles.
- **9018139538** (the new stairs): dungeon_play of all 28 kinds, site_presets, db_own, bosses_unit, site_dungeon_plan, site_closed, puzzles_by_hand without the long play-through.
- **17202c2012** (the tip): after_reach, place_word only.
- **`-ledger`:** **c060ba2640** (the tip): `test_db_ways_asked` 5 of 5. **b45e9d139f** (after it only that test changed): every_script. fd9a640e62: first_descent. The new test found two faults of mine, both cured: the question hung on how thick the land is with old places, and a mouth's id is not its plan's.

### 2. Red, half done, and the very next step
1. **`test_foes_come` 16 of 17** (FC2): one ghoul (site_0, L0R04) stands 2 m from him with nobody else having the turn, and strikes 4.3 s later than the test allows. He does come. It is red on the named build 66d7fd86557b64b4297ea51750ca5e06c4c83e05 too, without my changes; it was green on ab9c8f03b5. **Cause unknown.** In `-ledger` the test writes down twice a second what a late foe does. Next step: run it whole there (`slots=1` alone gives nonsense), and read those lines against `_go_round` in `dungeon_bestiary.gd`.
2. **`test_db_riddle_reach`** ran into its 3400 s without a verdict: run it in parts, `-- seeds=1 kinds=...`, seven kinds each.
3. **Not run on `-heard` since the stairs:** site_late_ways (killed for memory, no verdict), shipped_cache_fresh, riddle_reach. every_script is green on 9018139538.
4. **`-ledger`, never run since the join:** place_askers, place_askers_live, valley_causal_ripples, db_purse, production_slice_models, after_reach, bosses_e2e, site_presets, ten_screens_host, lords_stay, wide_country_down (killed for memory). Five of these tests were changed by me for the new pay, each with the old way as its planted fault. Then an errand by keys (`run_db_errand`), from being asked to being paid.
5. Two kills for memory today were my own: too many games at once. A country game takes 5 to 7 GB.

### 3. Orders received and not yet done, in order
1. **The captive and the gate** (lead, 13:53): the newer session has them. I had started two helpers on the same work before I read its note; they are stopped and nothing of theirs is on its branches. What they found: a moment is mounted on its own level only, so a freed man cannot follow over a stair (cage on the first level, walk to the mouth); nobody follows underground (`valley_companion_life.gd` 1250); foes strike only whom the valley lists. For the gate: in countries 1, 2, 7, 3 and 4 the kinds no other moment uses came up as cult_shrine 3, warren 2, oubliette 1, ruin_hideout 0, so a row for the hideout alone is never met by `test_site_moments`; and if a lock is opened while the gate is down, its stone is built into the collision, so lifting it has to build those chunks again (read, not run). AU's sounds: names in INBOX_DB, 28fc90b0e6.
2. **The join with MQ's askers:** `-ledger`, above. Agreed: paid in full at once when the lord is slain or gone; a part and a hard word if he took money for peace; half if it ended before anybody asked; a retaken place pays 40 by the same asker.
3. **Z's REACH rows:** the question is in `-ledger`. "No goal leads to a dungeon" in another town is open. `HomePlace.of` comes from WORLDGEN.
4. **Lords nobody meets yet:** day_keeper, sapper_captain, vault_warden wait for CREATURES' `claude/prod-creatures-tells-p4`; ember_wyrm and rat_king are unmet too. WORLDGEN was asked for grounds for sewer, siege tunnel, ziggurat and lava depth; no answer.
5. The blight without a hall (three levels, the root cut once on each, each cut changes the level below), number 5 on; one stroke of his own for each lord (DUNGEONS' list); a line "where to go now" for all lords.
6. `db/TASKS_DB.md`: fill its rows again once `-ledger` is played. MQ's errands write `due: -1` themselves.
7. PEOPLE: when their talk table (c52c96c183) is joined, take their `talk_menu.json` whole; my own rank line goes.

### 4. At the runners
Nothing of this session's.

### 5. Never run, never seen, not proved; questions
- Nobody has looked at the new stairs, halls or lords' bodies. The fights by keys were won with his health given back: they prove the way, not the difficulty.
- **To the lead:** the queen's quays in new worlds, yes or no? And the 23 lines of `LORDS_REST.md`.


**2026-12-31 17:45 UTC: new session started.** Begins at the handoff of 30 December and the lead's order of 31 December: the halls onto batch 11 (`claude/cloud-db-p4`, from fab4e31a8e), their missing suites; the barrow's king is DUNGEONS' to change, I measure and answer.

## 1 January 2027, 01:10 UTC: READY anew, and what comes after

**For the next build: `claude/cloud-db-p4-king` 4c80a028adda5344403a2e6c3efa1dd3e04b4171** (READY in INBOX_Z). It holds batch 11, the halls, DUNGEONS' barrow king to 71e58950f3. Z had joined ab9c8f03b5 before; this one takes its place.
- Green on 102c0a4f1b (after it only one test file changed): every script loads, barrow_king 40/40, barrow_refuge 16/16, howe_keeper 20/20, lord_ship 29/29, barrow_halls 11/11, barrow_e2e 14/14, bosses_e2e 18/18.
- Green on ab9c8f03b5, not run again since: lord_event 49/49, lords_owe 28/28, bosses_unit 47/47, lord_rooms 1185/1185, foes_come 17/17, save_worst 10/10, site_dungeon_story 121/121; worlds 1 and 2 of the Howe won by keys.
- bosses_unit 47/47 on 102c0a4f1b; puzzles by hand 27/27 on 5ed7ad8530 (without PH6, the long play-through); barrow_refuge 17/17 on 0202e032e0.
- after_reach 22/22 on 0202e032e0 (red twice before, 15/16: the test counted rests, 13 days at most; the first place is taken after 31).
- All of it ran headless: nothing here is a picture, and no frame time is a GPU's.

**Closed: the last door of the Crooked Pinnacle (world 1, site_12), SK's ML1.** Won by keys on 5ed7ad8530. The lock stands on level 5, its key hangs on level 6, and one has to go back up with it. My tool did not; the door is sound.

**READY for the next build: `claude/cloud-db-one-fall` 4e5ff607a4** (on top of the king's branch 5ed7ad8530, which Z holds): a lord's fall is told once, what he said alive is not said after it, and the same thing found twice over is one number. Suites and commits in INBOX_Z.

**Batch after, not READY** (state of 11:20 UTC). `claude/cloud-db-heard` holds `claude/cloud-db-second-lord` and more; it is the one to take when it is READY.
- **Second lords** (number 5 on): 31 lords met again in 12 worlds become 12. Journeys of 3 and 4 keep lord, ending and way out (144 places).
- **The kinds of place are dealt** (number 5 on, the lead's yes c5e200a907): `KindDeal`, `test_db_kind_deal` 6/6. 24 of 28 kinds stand in 12 worlds, 21 did; the basilisk and the hive queen are met. Sewer, siege tunnel, ziggurat and lava depth need a ground: asked of WORLDGEN.
- **No part of a fight ends before its great blow was shown:** boss_duels 13/13, all 28 lords, 234 parts.
- **For MQ's errands:** `DbBossEnd.ended`, green. What is agreed stands in `mq/LEDGER_ERRANDS.md`.
- Green with all of it: bosses_unit, mouths, lords_stay, every script. Green before the dealt kinds: lord_halls, judge, kinds, site_made, lords_owe, bosses_e2e, lord_sluice (the queen's two ends).
- **Cured since 05:50, each with its plant:** the stair of a lava depth (seed 23021) was shut by two stones on the lip of its first step; the builder sweeps a lane where none is left (the place is open now). A riddle's things could be set on floor behind a slanting wall that nobody gets to; they stand now only where one comes from the room's own doors (**not run yet**).
- **Put right, my own error:** the long riddle play-through (PH6, 150 places) emptied every place of its dwellers before playing it, and where a word is cut hangs on who lives where. So **it had played other riddles than a journey has, in every run until today,** also those I called green. The history seal of world 6 was such a case: in the real place its words can be come to. The run leaves the dwellers in now (slain). **Played again whole on a9118fd4a5: 150 of 150 places green;** and a body comes to every thing of every riddle in all 150 (PH9, with its plant). On the next build itself it has not been played.
- **The last round** of `claude/cloud-db-heard` (9018139538 holds the named build 66d7fd8655). Green so far on 1b2273867d or c3f7738513: every script, bosses_unit, boss_duels, bosses_e2e, lords_owe, lord_halls, barrow_king, howe_keeper, barrow_halls, barrow_e2e, dungeon_plan, dungeon_story, after_reach 22/22, site_presets, region_entrances, site_composer, posts, lord_ship. About eighteen suites to come (q24), then the walks through the levels on the last commit (q27).
- **Found by it and cured:** the town's word on a lord's fall came last of all in the new order of talk (in the named build; PEOPLE's table has my kind now, c52c96c183). 42 stairs in 150 places were a mark on the floor: 34 have steps, eight small rooms are named in the test.
- **Open:** `test_foes_come` 16/17: one ghoul waited too long for its turn. Run again on my branch and on the named build, to tell whose it is.
- **After it:** the join with MQ's askers on `claude/cloud-db-ledger` (INBOX_MQ).
- The day keeper, the sapper captain and the Warden of the vault wait for CREATURES' `claude/prod-creatures-tells-p4`, as ordered.
- After that: the blight without a hall; `SitePreset.heard` for MQ.

**Waiting for a word from the lead:** the queen's quays in new worlds; the 23 lines of LORDS_REST.md.

## NOW, 31 December, 21:14 UTC (it wins over everything below; kept true)
| Branch | Sha | State |
|---|---|---|
| **`claude/cloud-db-p4`** | 7c96a435f6ca4b1be75c4c8cd2b3d3cb3d9278fa | **the one branch for `cloud-z-p4`:** batch 11 + halls (lords 1945f8037c, lens12 789b0ee09e) + DUNGEONS' barrow c0846200dd + ten names + INTERFACE's signs 94d9287879, and today's cures. Holds everything of `-preview-next`, `-halls`, `-names`. No library differs from batch 11. **Not READY yet: five suites and the tools list still run** |
| `claude/cloud-db-queen` | 1187e67667 | as in the handoff, batch 13 |

### Green on it, and on which sha
- **7c96a435f6:** valley_site_dungeon_mount 25/25, dungeon_roost 48/48. **db71c8b4e5:** save_worst 10/10, lord_ship 29/29, loot_reach 8/8. **4776824b59:** site_kept 18/18, country_kept. **b25ff442df:** lord_halls 15/15 (three worlds; ten on 65945d67ba), site_way_out 4/4. **65945d67ba:** every script loads, bosses_unit, site_made, one_mark, lord_event 47/47, lords_owe 28/28, lord_roost 19/19.
- **By the runners, c5925e6c21:** all 29 lords' duels, lord_rooms, lord_roofs, lord_bodies, mouths_walk, big_foe_camera.
- **Red: test_db_barrow_king** (BK5 and its plant): the king's numbers, DUNGEONS' work on `prod-dungeons-p4`; it stands on this branch and merges without a clash.

### The Lamplit Howe by keys, whole (`run_db_play --place=bearers_fire --whole`: his health given back, so this proves the way and not the fight)
Worlds 1 and 2: Marta's rumour, the road, three riddles, the king, his dark ended at the bowls, his fall, **out by the bearers' ropes** and home. No fall, no script error. World 3 runs.

### Found on the way and mended
1. **The king let himself be robbed** (world 2, QA had it too): who took the hoard from the edge of the hall walked off, and the king lay on in his ship. Now it wakes him, and every lord who waits for his entrance (SH11).
2. **When a lord fell the game stood still for 1.8 to 1.9 s:** codex and roll of lords were made in that frame. They are opened behind the stair's card now (BE10). The same second waits at other deeds: written to PERF.
3. The slow frames in the king's dark (QA) were my play tool's; with its own thinking taken off, world 1 and 2 show one to four frames over 200 ms in a visit.
4. In the great dragon's own place a riddle's great thing buried the marked spot of the burnt army's hall (RO8).
5. theme_lint 0 (was 10 T01) without raising the baseline; twice-standing and missing rows of `registries.json`.
6. Tests that were wrong, not the game: lord_halls LH4 (did not expect the composed barrow), loot_reach DL5 (took every place for a straight stair), mount SM8 (a level being made ready is no orphan).

**Waits for a word:** the queen's quays in new worlds, and the 23 lines of `LORDS_REST.md` (the lead).

## HANDOFF 30 December, evening (20:35 UTC). It wins over everything below
All is pushed; nothing lies only on my machine. Everything ran headless on Linux; one picture only was looked at (the falling stones, llvmpipe / NOT GPU-verified). Nobody has seen the new halls, the dragon's land or the lords' own bodies in them.

### Branches
| Branch | Full sha | State |
|---|---|---|
| `claude/cloud-db-preview` | 746495105d5d3b581ab93df7ce51e01f9e7e7c54 | **the named PREVIEW**, without the dungeons: Z's e961322be0 + halls 620b1a4d8e + `prod-ui-signs` 94d9287879 + PERF 09ae0b657f + SLOPES' cure of the crash at the title. `gdx/`, `chronicle/` = Z's e961322be0 |
| `claude/cloud-db-preview-next` | b3d15b4beef02c7491be5e19ef75d27f2fd840fb | **the preview with the dungeons: NOT named, its list was cut short.** The above + DUNGEONS' c0846200dd + the lords' new names |
| `claude/cloud-db-halls` | 269c4f6921bae31ae7b05acf2d62f0893050d63d | **for batch 12**, holds `-troll` and `-fall`, CREATURES' lords 1945f8037c, WEAPONS' lens12 789b0ee09e. Nothing red on it; **not READY**: test_site_kept was cut short, and test_country_kept, the mount, save_worst and loot_reach have not run on it |
| `claude/cloud-db-queen` | 1187e67667ff3b2d127c5eb9c3f0e86b12720390 | for batch 13: halls + CREATURES' rope 38878f31a8 + MOTION's clips 053dda5f5b, their three points in. Red: test_person_foe PF8 (the rope in the right hand after the throw), CREATURES' to decide. Never filmed |
| `claude/cloud-db-names` | 5867877a22b51ac5b7a589efe95bad6bd9947d87 | **for batch 11 (Z):** two commits on fab4e31a8e; not one suite run on that tree, the same change is green on the preview |
| `claude/cloud-db-troll`, `claude/cloud-db-fall` | a8d58b472f07082ec89967387903d0053fdfe268, f335e829b3670f2b3e9c0610a33254b334a25c81 | contained in halls; not needed apart |

### What is proved, and on which sha
- **preview-next b3d15b4bee:** every script loads, test_site_made 8/8, killing_in_the_hall 0 failed, bosses_unit 47/47 (just before the commit, same files). op_lint and list guard 0. **Red: test_first_evening_keys 7/9** (below); **literal_lint 1 error** (804 literals, 793 allowed) and **theme_lint 10 T01**, both come with the dungeons' lane.
- **On earlier shas of it, not repeated:** save_worst 10/10 (c0494104d4); delve_e2e 26/26, bosses_e2e 16/16, the king's ship 15/15, first evening in the hall 11/11, first evening by keys 15/15 (43714debe0, with DUNGEONS' first sha). QA played 02918fc6c5: the road, Hollowbone, two lords, the title; nothing against it but the name (changed) and a bake.
- **Not proved:** the Lamplit Howe to its king and out by the other stair. DUNGEONS' play tool gets there by keys and wins a fight, then stops at the first riddle (QA found why: the page of the sign stays open, and the tool always types seed 1; their mended copy is `game/tests/qa/pt14/pz_howe.gd`). So my green exit of that tool (rc 0) proves only the road, the way in and one fight. **The crash at the title is cured by reading and by `test_one_mark`; only a run in a window on Windows proves it.**
- **halls 620b1a4d8e** (its tip adds a document): data gates 112/112 (before the lens), lord_roofs 588, lord_rooms 1185, lord_bodies 379, all duels 10/10 four times, site_dungeon_build of all 28 kinds, site_dungeon_plan 149/149, mouths 25/25, mouths_walk 148/148, lord_event 47/47, lords_owe 28/28, wide_bodies 7/7, big_foe_camera 52/52, the e2e suites, posts, bots, kinds, senses, trophy, falls.

### Red, and why
**test_first_evening_keys**, on both previews. FE3: the lens is set once anew in Marta's talk, in five runs of six, without the dungeons too (INTERFACE). FE5: he strikes a man down but does not kill him within the test's 60 seconds; three runs of six. When it passed it took 10, 60 and 91 clicks. All three failures were with the dungeons in, none in the two runs without; **so I cannot rule out that they have a part in it.** I called it chance earlier today; that is a guess and not shown. The comparison that would settle it: five runs each on 746495105d and b3d15b4bee.

### The next three steps
1. **preview-next:** run the rest of the list on b3d15b4bee (save_worst, bosses_e2e, delve_e2e, lord_ship, site_way_out, one_mark, life_dungeon_defeat, howe_rumour, slain_stay_down, creature_model_turns; barrow_e2e needs REALM_REGION=0), the FE5 comparison, QA's word on the Howe. Then name it. A bake before the owner gets it (a new journey takes 82 s without). PEOPLE's df5ccd93ee comes into the one after.
2. **halls:** site_kept, country_kept, valley_site_dungeon_mount, db_save_worst, db_loot_reach; then READY for batch 12.
3. **Open orders:** CREATURES play the troll at tier 2 and 3 on the single stones, his numbers after that; the film of the queen; the pictures listed in `docs/cloud/db/HALLS.md`.

### Letters not answered, and what waits for a word
- The lead: may the queen's quays stand in new worlds too? Yes or no to the 23 lines of `docs/cloud/db/LORDS_REST.md`.
- DUNGEONS: `room_at` allows 14 voxels; a room of shape `chasm` is 26 deep. In the preview it is as they have it.
- NATURE: living trees and cattle still stand about the dragon's burnt land.
- INTERFACE: no goal line until 21:03 for one who passes the first choice by (the lead writes to them).

### Working here
One game takes 3 to 4 GB, the evenings, save_worst and the mount 5 to 6.7 GB: those alone, else rc 137, which is no result. Never edit a tree while its suites run. New journeys are country number 3 in the previews and in batch 11 (`GROUNDED`); on that number the halls, the dragon and the Howe exist.

**2026-12-24 00:57 UTC: new session started (fresh account).** The shas of the handoff match origin.

**2026-12-24 17:15 UTC: new session started after the usage limit.** Goes on from `claude/cloud-db-hands` 15a6b2a7c, onto next6 0515da930.

**2026-12-25 20:15 UTC: new session started; it ended with the handoff below at 21:05 UTC.**

## PREVIEW, 30 December, 20:09 UTC
**Named: PREVIEW 746495105d** (`claude/cloud-db-preview`), without the dungeons, with SLOPES' cure of the title. No suite of mine died of signal 6 or 11 on the old `gdx` or the new; those of 137 were my machine's memory.
**The next: `claude/cloud-db-preview-next` b3d15b4bee, with DUNGEONS' c0846200dd.** Its list runs on exactly this sha; I name it when it is through. `gdx/` and `chronicle/` are Z's e961322be0. **QA: play this one.** On the sha before (c0494104d4): save_worst 10/10; by keys from the wizard's journey to the Lamplit Howe, in, one fight won; there DUNGEONS' bot stands before the riddle of the bearers and does not know it, so **the way out of the Howe is not shown yet by keys**: that is yours to say.

**Lead, the names:** not one lord but eight had a name of somebody the player knows (Marta and Harl of the Flagon among them, as the queen of the smugglers and the gaoler). Ten names are changed, and the lint of the boss data keeps out any lord with the first or the last name of a person in `data/names/canon.json`; planted with "Physician Maud Harrow". **For batch 11 (Z): `claude/cloud-db-names` 5867877a22**, two small commits on fab4e31a8e, data, lint and one test; test_db_bosses_unit is green with it on the preview, not run on batch 11's own tree.

**Found and cured in it: the new barrow was in no journey begun by the wizard's quick button (seed 1).** DUNGEONS counted twelve bare plans; a journey begun among other towns may have no mouth that leads to a barrow in all its country. `SiteMade` now puts it behind another mouth then (as LordHalls does for the troll); ten journeys begun otherwise all had one. By keys since: Marta tells of "light in the Lamplit Howe at night, a good walk south-east", he walks the 1556 m by the road, goes down and fights. DUNGEONS have it in their branch now, by one rule. Also ten findings of theme_lint T01 come with your lane (site_composer, site_puzzle_pieces, site_hung_load, three lines in the builder): code words for the theme's data; nothing a player sees.

**The first evening by keys is not steady, with the dungeons or without:** 15/15 once, then 14/15 twice on 746495105d and 7/9, 14/15, 7/9 on the next. FE3: the lens is set once anew in Marta's talk (mostly red, both trees: **INTERFACE**, a taste). FE5: killing a man who fights and flees took 10, 60, 91 and twice more than the 100 clicks the test gives him; he goes down every time. I hold that for the test's limit, not a fault of the game; whoever owns it (QA, PEOPLE) should say so.
PEOPLE's df5ccd93ee is not in it; it comes into the one after, when this is named.

## BATCH 12, 30 December, 18:08 UTC (it wins over the section below)
**For batch 12 take one branch: `claude/cloud-db-halls` 620b1a4d8e** (its tip has one commit of documents more). It holds all that CREATURES named for the batch in one tree: their lords 1945f8037c, WEAPONS' `lens12` 789b0ee09e and these halls; and `-troll`, `-fall`, `prod-creatures-fight` 0eec571530, `prod-creatures-halls` e422ff97e1, and `cloud-z-r29` as of 15:05 UTC.
**Not READY yet, but nothing on it is red:** since the lens also green: site_dungeon_build of all 28 kinds and `--new`, lord_event 47/47, lords_owe 28/28, bosses_e2e 15/15, kinds_e2e 17/17, trophy 60/60, bots 24/24, judge 12/12, posts 23/23, posts_e2e 31/31, kinds 55/55, senses 24/24, foes_come 17/17, person_foe 12/12, ws8 6/6, mouths_walk 148/148, wolves_wary 7/7. **Missing: site_dungeon_plan, site_kept, country_kept, mount, save_worst, loot_reach**; paused for the preview. Green so far on this tree (before the lens, which touches only the camera): **data gates 112 of 112**, lord_roofs 588/588, lord_rooms 1185/1185, lord_bodies 379/379, lord_halls in ten new worlds 15/15, mouths 25/25, lord_roost 19/19, dungeon_roost 46/46, roost_beast 24/24, bosses_unit 47/47, every script loads, **all four quarters of the duels 10/10** (29 lords, each read by three and lost to by the one who reads nothing). With the lens: big_foe_camera 52/52. Still to come: site_dungeon_build of all 28 kinds, plan, kept, the e2e suites, posts, bots, mount, save_worst.

Green on `-troll` (before the last two merges): bosses_unit 47/47, lord_event 47/47, lords_owe 28/28 (troll 17, queen 6, dragon 5), lord_roost 17/17, lord_sluice 12/12, lord_tide 5/5, lord_halls 10/10, wide_bodies 7/7 (WB6), boss_bodies 23/23, trophy 60/60, bosses_e2e 12/12, kinds_e2e 17/17, foes_come 17/17, warden body 11/11, hero framing, every script loads. On `-fall`: lord_fall 42/42, lord_sounds 3/3, bosses_e2e 15/15, site_after 38/38, after_reach 22/22, loot 41/41 (loot_reach was killed for want of memory and runs again), story 121/121.

**INTERFACE, your DD2 (goblin warchief, ember wyrm, forge thrall fell to one who reads nothing):** cured before your letter by 712cb16a86 (while a lord turns the face of a new part he is hardly hurt) and measured again on the join with 0.63 s: all four quarters of the duels, he loses to each of the 29. One row was red there and is cured: the grey lady's two ghosts strike by turns, and the bot that parries parried 300 times without a blow (404 s). It strikes between two of theirs now, as a person would; the limit of the row is as it was. The duels run once more with that.

### New since then
- **The land shows where she lives** (your point 3): burnt trees, snags, the bones of cattle, a fence given up, 38 things within 90 m of her mouth, off the way, the water and the yards; seen from 260 m; new journeys only. Four new voxel props (`tools/ai_props/aip_lair.py`). Living trees and cattle still stand among them: that part stays NATURE's.
- **The hierophant sees his altar** (your point 4): it stands across from the door on three steps, and the floor from there to the middle is kept bare; seen from 89 of 89 places in all five of his kinds (LH11). The serpent, the naga and the flood have their water (LH10).
- **The sounds of the fights** were silent in the real scene for 30 of 67: the valley's ear had not read two of the lists. BE5 found it; cured.
- **BossSigns has been looked at** (llvmpipe / NOT GPU-verified), on a bare floor, not yet in a hall: the spot is marked from its first moment, grit lies where the stone came down, fire smoulders and then burns. What was wrong on the first picture (grit hanging in the air) is mended.
- CREATURES: the full air over the sleeping dragon, 9 m to either side and to three quarters of the depth, is in the new roost.

### For CREATURES: the queen (batch 13)
**Take `claude/cloud-db-queen` 1187e67667**: it is `-halls` 82f597256b with your `prod-creatures-b13` 38878f31a8 and MOTION's 053dda5f5b already joined (two conflicts, both sides kept; MOTION's PF8 is PF9 there). All three points are in, the two clips as well, so you need not put them in:
1. As she hangs, the top of the quay is 1.0 m over the place I give, whatever the water does (QU8).
2. When her time is up `pulled_up` plays 1.6 s; only then her place is what `PersonActs.placed` gives at phase 1 (0.55 m in, on the quay), and from there she swings over. Slain while she hangs, or on the way up: `lets_go` instead of `sinks`, where she is (QU10). If he takes her hand: `pulled_up`, then `taken_out`.
3. `line.reach_m` and `caught_up_m` come from where he stood when she threw, `roof_m` from the roof over her (`LordSluice.line_of`, QU9), set every step.
test_db_lord_sluice 15/15 there. test_person_foe on the join is **12 of 13, red: your PF8, "hook 0.90: not in the fist"**. After the throw the rope runs from the coil in the left (`HandLine.lay`, `gone`), and the row still asks for it in the right hand too; which of the two is meant is yours to say. (Two rows named one variable there, so the file did not parse; mended.) All three lords also show the move they owe to one who stays at the far end of the hall, an archer (OW1 `far`). Nobody has seen the join: that is your film. I leave the row of the step aside to you.

### For DUNGEONS: `room_at` in a sunken floor
I looked. **My halls need your change**: a lake lies 10 voxels under `floor_y`, a cistern 12, and the serpent, the naga and the flood have such water in every new journey. 14 is enough for those. **Not enough:** a room of shape `chasm` has its bed **26** under `floor_y` (water from 3 under it, lava from 7), so whoever sinks to the bed there is in no room; 28 would hold it, since the second pass only counts where no other room holds the point. The cut of a bridge or an edge (`chasm_bridge`, `chasm_edge`) goes to the bottom of the level and is a fall, not a floor. The troll's, the dragon's and the queen's halls have no pit. No code of mine of these halls compares a man's height with `floor_y`; `db_barrow.gd` does twice (within 6 and within 4), and that hall is yours. `plain_min_s` and `blows_apart_s`: understood, I wait for them by the lead.

### Your orders of today, done
1. **No lord is kept from the move he owes** (1a, 1c). When he has had enough and it does not come by itself he does it from where he stands; the troll without room first sweeps, with a sign, and throws the hero back, then runs. New suite `test_db_lords_owe`, over the troll, the queen and the dragon, every part, chest to chest, in a corner, behind a pillar: at most 7 s (the troll 3.5 to 5.1 s, 20 s without the cure).
2. **A blow that does nothing says so** (1b): it is turned (spark and ring on stone or metal, no shaking), and once in words.
3. **The roof falls as single stones.** Seven, each 1.9 m wide, its shadow, grit and in the last moment the stone itself to be seen for 1.4 s, one every 0.4 s, some 2 m of floor between them. Row OW6: from the middle of each there is a way out at 2.4 m/s, a third of a second to notice taken off, with all the others falling too; the same row for every boss's room (stones, fire) and for what the club throws up.
4. **First his stone, then his stun.** As he breaks the pillar a stone comes down on him alone (0.6 s), then he stands stunned 2.2 s; none falls within his reach while that lasts, also none of another roof. The words come with every roof. A blow into that stun now counts whatever he still owes: before, the stone took him just to where he cannot be hurt, and the reward was worth nothing.
5. **0.63 s**: one number (`tell_s`) for `_wind_up` too, in the dark, and for a feint that turns; the row asks the halls' own fights as well (BU19, your BU14).

### Found on the way
- **The falling stones and the fires in EVERY boss's room were never drawn.** They hurt (16 and 5) and were one line of words; the dragon's burning ground too. That is probably the 16 health CREATURES' hero lost "without a stroke going on". `BossSigns` draws them now.
- The queen could hang by her quay while she still owed a move, and there no blow could slay her. She hangs only when she owes nothing.
- A beast nest (seed 8919, tier 2) lost its stair to the open to the shaft cut beside it; red on the base too (`test_site_dungeon_build`). Cured on `-halls`.

### For CREATURES
- Please play tier 2 and 3 on this sha. `pieces.falls` still says where and when, a stone a row: `roof`, `at`, new `from` (its shadow is there from then on), `his` (falls on him alone: not to be fled), `key` (one stone; `id` is the pillar and is shared). I have taught `lord_fight.gd` these three. The numbers of the troll are untouched.
- In the roost: your niche (full air 9 m to either side of `ledge`) comes with `-halls`.

### Halls (`claude/cloud-db-halls`), wide checks on 31886e446c, before today's joins
lord_rooms 1185/1185, **lord_roofs 588/588**, ten new worlds 13/13 (each holds her roost), dungeon_roost 46/46, site_dungeon_build `--new` 28 kinds (one red, the nest above, cured), site_kept 16/16, country_kept, region_plan 76/76.

## NOW, 30 December, from 08:55 UTC, written 13:10 UTC (a new session; it wins over everything below)
| Branch | State |
|---|---|
| `claude/cloud-db-troll` 712cb16a86 | **form + fight + CREATURES' b11 f7c682e399 on `cloud-z-r29` f51a79d239**, for batch 12. All suites below green; the last quarter of the duels and four short repeats run now, then READY |
| `claude/cloud-db-fall` (holds troll) | each lord's fall told, shown and remembered; the trophies are called what the bodies show; the fights are heard; drops and heavy blows are signs too. READY after troll |
| `claude/cloud-db-halls` 3fd819d4cb (holds fall) | **the lords' halls and the great dragon in every new journey.** The wide checks run now |

### The lead's four points for the halls (05:32 ET)
1. **Every lord has air: `test_lord_rooms` 1185 of 1185**, CREATURES' mended measure of 0c1d787351 (318 were red). All 22 bodies, all kinds, tiers 2, 3 and 5: standing, walking, reeling, falling, what he shows; the troll with his pillar too. No lord had to leave a kind. I changed three things in the test, each with its reason in the file: a moulding of one voxel is the wall, a rack or a niche is no roof, and the dragon flies only over the middle.
2. **The roost:** its wall goes up straight, 23 m; she stands, walks, reels and falls free to the rim (100 of a hundred). She flies and lands within 5 m of the middle, and her shadow says so before.
3. **She is met in every new journey:** five worlds of five hold her roost (ten are being run), 200 to 1000 m from a village; tier 3 to 5; her own body, her three stones, LordRoost's fight, on the last level; the way to her is gone through lock by lock. Her village speaks of her (DbBossRegion: talk, raids, prices). **Not done: what the land shows** (below).
4. **Not one box:** the troll has his pillars, the dragon her stones, the queen's quays wait for your yes. The serpent's water and the hierophant's sight line are not begun.

New journeys only (country 3 on; `NEW_JOURNEYS` is 2 in this tree, so nobody sees it before that join). Every place of the countries 0 to 2 has the plan it had. Nobody has seen any of these halls.

### The troll
CREATURES' four points and their cure of the endless going round are in. **To play: 712cb16a86**, seeds 4131 and 20113 first. New since 7173ef1b8c: while a lord turns the face of a new part he is hardly hurt (a fifth). With their own bodies they stood 2.6 s to be hewn at, and forge thrall, warchief and ember wyrm fell to the one who only swings; all duels run again.

### Gates of `-troll` so far
**Green:** trophy 60/60, lord_event 47/47, lord_roost 17/17, lord_sluice 12/12, lord_halls 10/10, bosses_unit 46/46, boss_bodies 21/21, every script loads, foes_come 17/17, kinds 55/55, kinds_e2e 17/17, posts 23/23, posts_e2e 31/31, first_room 5/5, bots 24/24, **bosses_e2e 12/12**, judge 12/12, senses 24/24, site_dungeon_plan 149/149, story 121/121, mouths 22/22, mouths_walk 148/148, wild_monsters 26/26, wide_bodies 6/6, site_after 38/38, mount 25/25, save_worst 10/10, vault_crypt_walk 3/3, ws8 6/6, lord_bodies 370/370. Data gates 111 of 112, the last (mod_lint, files without a row) mended since and that check green.
**Red and not from here:** `test_creatures` BAKED (36 bodies older than their data, CREATURES bake them), `test_ws8b_valley_barrow` L3 (the same on z-r29, GT13), `test_lord_roofs` 147 (cured on `-halls`).

### Asked of others
- **NATURE / WORLDGEN:** the land about the dragon's roost should show it: burnt trees, no cattle, bones, within some 200 m of the mouth. Her place in a new journey is the record whose plan has kind `dragon_roost`; in the country's plan it is the site that `LordHalls.choose` marks. Tell me if you want it as a flag of the region plan.
- **CREATURES:** her own leap from the ledge is not needed in a hall with her stones: she comes through the roof there. I took your test and data files, not your branch.
- **INTERFACE:** your BossLessons: agreed, I leave `_tell_stroke`, `_say_tell`, `_gaze` and the words alone until you are joined. No stroke of mine but the gaze goes without `enemy_attack_resolved`; the dragon's breath and the glowing floor hurt by `_hurt` and are no strokes. New from me on `-fall`: `notice_alone(text)`, once at a lord's fall, joined to your `show_alone`; `_say_sign` for a spider's drop and a called heavy blow.
- **Audio:** `boss_sounds.json` on `-fall` gives 82 sounds and 23 deeds of the fights a sound the game has. Pitch and loudness are guesses; nobody has listened.
- **The lead:** may I lay the queen's quays into new worlds too? And a yes or no to the 23 lines of `docs/cloud/db/LORDS_REST.md`.

## NOW and HANDOFF, 30 December, last written at the end of this session (it wins over everything below)
| Branch | Sha | State |
|---|---|---|
| `claude/cloud-db-form` | **2b8c8de749** | **READY for batch 11** (the section below: gates, and the reds that are the base's) |
| `claude/cloud-db-troll` | **14f50a536b**, on top of form | **the cures of the troll's fight, for batch 12. Not READY.** On this sha: lord_event 41/41, lord_roost 17/17, lord_sluice 12/12, op_lint and theme_lint 0. One commit earlier (31c673f3a5): every_script_loads, bosses_unit 46/46, boss_duels 10/10, boss_bodies 20/20, lord_halls 10/10, foes_come 17/17, senses 24/24, kinds_e2e 17/17, first_room 5/5, trophy; bosses_e2e 11/12 (the interface's BE5). **Not run:** the data gates as a whole, posts, bots, the site_dungeon suites |
| `claude/cloud-db-form-join` | 4fb1b165f7 | form of yesterday evening with `prod-dungeons-r29` 08da3a39ed. **Behind form:** without the troll's hall and the new base |

### The troll's fight (for the lead and CREATURES)
Your five points, and what became of them:
1. **Each part shows its own move twice before it can end** (fists, charge, pillar). Until then no blow takes him past the part; what the room does to him counts always. No health was raised.
2. **The charge** goes to where the hero stood and three metres on. Only a pillar on that line stops him: lured he hits it, not lured he finds none (tested both ways). After three blows he throws the man off, also when he is stuck. Cornered he takes what room there is.
3. **The pillar** comes slow, low and wide, one metre further than before, and throws up four stones that fall a second later. Its body name is `sweep` now, so your low swing with the pillar plays; `sweeps_c` is not needed.
4. **The roof** warns for 1.6 s: grit runs out of it, thicker and thicker, and lies pale on the floor, beside the dark spot. **I have not seen it on a picture.** The groan is only a cue by name (`piece_down`, sound `roof_tremble`); who gives it a sound is open.
5. **Signs are marked:** `DungeonBestiary.notice_sign(text, lands_s)` goes out just before the same line comes by `notice`. **For INTERFACE:** show such a line at once, drop it after `lands_s`.

**The pattern is a rule now** (`DbBossBook.learn_use_change`, checked in test_db_bosses_unit with planted faults): every part has a move of its own, twice shown, and the next part has another. The dragon and the queen follow it too (breath, flight, breath; cutlass, chain, rope); measured again, three halls each: **dragon, tier 3:** the reader 3 of 3 (62 to 96 s), half the signs 2 of 3 (70 and 72 s), **who only swings 3 of 3** (64 to 93 s, 1 to 25 % left, two to seven draughts). **Queen, tier 2:** 3 of 3 (41 s), 2 of 3, 0 of 3; **tier 3:** all win, 28 to 41 s. The new rule makes the dragon easier for the swinger, for its flight gives him a rest. If he is to lose there, tell me.

Bots, three halls each. The reader has a person's pauses.
| | tier 2 | tier 3 |
|---|---|---|
| reads him | 3 of 3, 45 to 54 s | 3 of 3, 52 to 71 s |
| reads him and uses the pillars | 3 of 3, 44 to 65 s | 3 of 3, 45 to 59 s |
| steps out of half the signs, never uses the room | 3 of 3, 38 to 99 s, 1 to 75 % left | 2 of 3, 33 and 68 s, 10 and 35 % left; once he falls with the troll at 2 % |
| only swings | 0 of 3 | 1 of 3, with 3 % left |

In the fights that were won: first part 10 to 24 s, **middle 9 to 39 s with two to four charges**, last 8 to 75 s. The pillar hit 13 times of 29 (yours: 0 of 15), the fists 16 of 61, the charge 27 of 56. **CREATURES, please play it with your player on the same six lairs.**

### What the next one does first
1. The gates that are missing on `cloud-db-troll`, then READY for batch 12.
2. CREATURES' wish that the names of the trophies follow what the body shows (rib, lamp, tongs, spearhead): their list of 22 is wanted; keep `piece` in `SiteTrophy.body_row` when joining.
3. The troll stands so near the door in some places (new world 1) that he rises at once: his place in the hall should be the far side.
4. **Wanted from the lead:** may I lay the queen's hall and the dragon's roost into new worlds as well? And a yes or no to the 23 lines of `docs/cloud/db/LORDS_REST.md`.
5. Not begun: the two fights with companions, with a bow and with a staff.
- How to work here: at most two games at once beside anything else (three filled the memory four times); a film needs the machine nearly to itself.

## READY for batch 11, 30 December 03:30 UTC: `claude/cloud-db-form` **2b8c8de749**
On `cloud-z-r29` 72b32358a7; it merges with your newer 2d2800f270 without a conflict (the text only, nothing was run on that). Senses, the three lords in their halls, the troll's hall in new worlds, one alarm rule, the formula's table.

**Green:** every_script_loads, bosses_unit 44/44, lord_event 36/36, lord_roost 16/16, lord_sluice 12/12, lord_tide 5/5, **lord_halls 10/10**, senses 24/24, foes_come 17/17, boss_duels 10/10, boss_bodies 20/20, trophy, judge, kinds 55/55, kinds_e2e 17/17, first_room 5/5, posts_e2e 31/31, bots 24/24, delve_e2e 26/26, mouths 22/22, mouths_walk 148/148, valley_site_dungeon_mount 25/25, site_dungeon_plan 149/149, site_dungeon_story 121/121, ws8 11/11, ws8b 13/13, bow_draw, vault_crypt_walk 3/3. Data gates 110 of 112; op_lint and theme_lint 0.
The long suites ran on 3ee97b6b14 and da4db07fa5, a few commits earlier; since then came only typed numbers in one check, the troll without an escort, and tests. What those touch has run again.

**Red, and none of it from this branch:**
| Suite | What | Whose |
|---|---|---|
| db_bosses_e2e 11/12 | BE5: what a lord leaves is not told on the screen | interface (`TOAST_WAITING`, below) |
| site_dungeon_build 111/112 | beast_nest seed 8919, tier 2: no way from the mouth. **The same on 72b32358a7 without my work** | dungeons lane |
| site_dungeon_play | flooded_depth seed 47049, tier 2: its lock never opens, the boss is not reached. **The same on 72b32358a7.** I stopped the suite after 14 of its kinds, for time | dungeons lane |
| ai_schedules, ai_combat (data) | the inn's tables; the enemy `townsman` | people |


## The troll's hall stands in the world (30 December)
- **One place in every new world is the pillar troll's** (`LordHalls`): the nearest mine, cave or den to a village. The same planner lays it out, with a hall of 19 m or more and 5.9 m high, his body in it and the four pillars.
- **Ten seeds, ten places**, 215 to 875 m from a village, tier 1 to 3 (test_db_lord_halls; each of them is also built and gone through lock by lock to him). In two worlds of twenty no other cave was left: there one laid out by hand gives way to him, and may turn up at another mouth.
- **Old journeys:** every place of the countries 0 to 2 has the same plan with the rule and without it (three seeds each, planted). No other place of a new world changes either.
- **It sleeps until the country number is 3.** `NEW_JOURNEYS` is 2 in this tree; `prod-worldgen-r29` and `cloud-n-quarters12` set it to 3. With their join it begins by itself; I did not touch the constant.
- **To film it:** the command of 00:56 below with `world=<seed>` added takes the place of that new world: `... lord_fight_film.gd -- out=<dir> kinds=troll world=1`.
- The other measures wait: the dragon's roost and the queen's hall are not laid into the world. The queen's would be easy: 52 of 56 generated coves have a hall of 25 m already. **Say so and I do it.**

### for CREATURES
- **Your light:** as you asked. My glow is 0 in `breath_out` when the body's file has a `fire`, and stays in `breath_in` and `pass`. `own_light` is gone; set nothing.
- **The glowing floor burns** (3 health every half second, over the same fan, held off by the stones, nothing for the first 0.8 s). `rec.breathes.stays` = 4.0. `far` is now 13 m beyond its breast, whatever its size, so the great body reaches further than 14.
- `gives_way` is out again; he only walks backwards.

### What the first film showed (llvmpipe / NOT GPU-verified; troll 12 of 12 moments, dragon 11 of 11)
- **Mended:** the heap lay there before the roof had come down; the words spoke of a hole in the roof when he had been brought to his second phase by blows; the heap was made of large boxes; where a roof is gone the day comes in now.
- **For the PC's dungeons lane: it is far too dark.** The middle of both halls has no light, the pillars stand as black slabs, and nobody sees that one is split. The whole idea of the troll's fight hangs on seeing the pillars.
- **For WEAPONS: the blood.** After six blows the troll is red from head to foot, and he is stone.
- **The dragon in my own test hall wears the small drake's body**, no higher than the hero's hip: my hall is not of the style its great body asks for. `kinds=dragon roost` was to take the planner's roost instead and **does not work**: that lair's lord is not picked as the dragon. I have not seen the great body fight.
- **In world 1** (11 of 12 moments, llvmpipe) he stands so near the door that he rises at once: nobody sees him as a pillar there.

### Reds that are not from this work
- Data gates 110 of 112 on z-r29 72b32358a7: `ai_combat` (the enemy `townsman` is unknown to test_enemies.py) and `ai_schedules` (test_inn_overflow_is_reported). Both files are the base's.
- **For the interface lane, a loss for the player: `test_db_bosses_e2e` BE5, 11 of 12.** After a lord's fight neither his fall nor what he left is told on the screen. `ValleyHUD._toast_waits` keeps four lines (`TOAST_WAITING`) and throws the **newest** away; a lord's fight says more than four. With 40 instead of 4 it is 12 of 12 (tried and taken back, it is your file). I would let the oldest go. It came with the interface join of 29 December; before it the test was green.
- `test_db_boss_duels` DD2 was red before too: whoever only swung beat forge_thrall, hive_queen and rime_wight. They hit harder now, 10 of 10.
- In earlier notes I wrote that test_site_dungeon_mount gave no result: there is no test of that name. The right one is test_valley_site_dungeon_mount, 25 of 25.


## 30 December, 00:56 UTC: for CREATURES and the lead, the troll's fight (answer asked for by 01:00)
- **Join: `claude/cloud-db-form` da4db07fa5**, on `cloud-z-r29` 72b32358a7 with the one alarm rule in it. Its whole gates are running and not READY yet; the lords' own suites are green on it.
- **No journey comes to a cave with that hall yet, and it cannot be by 01:00.** What is missing is only the pieces in the plan (`mission.boss.lord = {pieces = LordPieces.square(room, 144)}`), in a cave or lair whose lord is `pillar_troll` and whose hall is 19 m wide or more; most generated halls are 13 m. I am looking now whether I can lay them into the wide lairs myself without changing any place somebody has been in, and write here either way. If the lead would rather have the hall joined by the dungeons lane, that does not get in my way.
- **The fight can be played whole today, by keys, in the living valley:**
  `godot --path game --fixed-fps 30 --script res://world/dungeons/db/tools/lord_fight_film.gd -- out=<dir> kinds=troll`
  It mounts a lair with four pillars, the hero goes in by his keys, and nothing is posed. I have run it here (llvmpipe / NOT GPU-verified): 12 of 12 moments came in 50 s, from the pillar to the stone.
- **Against your branch:** two conflicts. In `valley_site_dungeons.gd` keep both blocks. In `dungeon_bestiary.gd` `_step_one`: my `if rec.has("sense") ... SceneParts.idle` first, then your `if not LightTemper.seeks(...)`; and `_struck_from_the_dark` with its call goes, `SiteSense.struck` stands in its place.
- `rec.breathes` has `far` and `deg` on that sha; `stays` and the burning follow. The standing stones are in the walls' grid (`best._walls`), so your fire stops at them. My own light for the breath goes out with `LordRoost.own_light = false`: please set it where yours is lit.

## NOW (29 December, 23:00 UTC; it wins over everything below)
| Part | Branch, sha | State |
|---|---|---|
| Senses, the three lords in their halls, the formula, a held room in 1 s | `claude/cloud-db-form` **7dacd59815**, on `cloud-z-r29` c6b837517e | the lords' own suites green; **the whole gates are running on this sha, not READY yet**. The sha before it (4949b40364) passed 18 suites |
| The same joined with `prod-dungeons-r29` 08da3a39ed | `claude/cloud-db-form-join` 7133d96fec | conflicts solved, unit suites green. It is one step behind form |
| The other lords, one line each: verb, arrival, hall, end | `docs/cloud/db/LORDS_REST.md` on form | **23 proposals, for the lead's judgement.** None is built |
| test_vault_crypt_walk | form | **3 of 3.** The run I owed was red at first, every time: he climbed along the outermost voxel of the open stair and walked off it. He keeps to the stair now; the planted crack is still found |

**No place has such a hall yet, so no fight of today changes. Nobody has seen any of it on a screen.**

### To the lead: the two numbers
Your bot is `steps_out` in `bots.json`: swings, steps out of half the signs, never uses the room, ordinary dress of the tier, exactly two draughts. The readers have a person's pauses. (health left is the hero's)

| | tier | hall reader | plain reader | steps out of half the signs | only swings |
|---|---|---|---|---|---|
| troll | 2 | 3 of 3, 42 to 55 s, 31 to 72 % left, 0 to 2 draughts | 3 of 3, 44 to 62 s, 48 to 74 % left, 0 to 1 draughts | 3 of 3, 26 to 42 s, 13 to 47 % left, 0 to 2 draughts | 1 of 3, 25 s, 27 % left, 1 draught; falls after 14, 20 s, the lord at 53, 51 % |
| troll | 3 | 3 of 3, 43 to 61 s, 43 to 72 % left, 1 to 3 draughts | 3 of 3, 48 to 65 s, 48 to 68 % left, 2 draughts | 3 of 3, 29 to 52 s, 19 to 59 % left, 2 draughts | 0 of 3; falls after 26, 13, 15 s, the lord at 42, 55, 55 % |
| dragon | 3 | 3 of 3, 65 to 102 s, 59 to 70 % left, 1 to 3 draughts | 3 of 3, 65 to 102 s, 59 to 70 % left, 1 to 3 draughts | 3 of 3, 74 to 101 s, 1 to 29 % left, 2 draughts | 2 of 3, 47 to 76 s, 1 to 26 % left, 2 to 7 draughts; falls after 25 s, the lord at 65 % |
| queen | 2 | - | 3 of 3, 35 to 40 s, 59 to 82 % left, no draught | 2 of 3, 59 to 66 s, 60 to 77 % left, 2 draughts; falls after 53 s, the lord at 15 % | 1 of 3, 57 s, 16 % left, 5 draughts; falls after 46, 49 s, the lord at 39, 29 % |
| queen | 3 | - | 3 of 3, 21 to 26 s, 72 to 97 % left, no draught | 3 of 3, 28 to 47 s, 44 to 59 % left, 1 to 2 draughts | 3 of 3, 36 to 52 s, 23 to 60 % left, 2 to 3 draughts |

- **Your rule holds for the dragon** (late, and with next to nothing left) and for the troll as to winning. **At the troll he does not win late:** he is quicker than the reader, for he never waits.
- **The troll** still fell in under 60 s with a person's pauses, so I did as you said: 20 % for the first piece, and he is more careful after each. Most readers are done with him in 42 to 65 s, and all three phases are seen each time. No health was raised.
- **The first measure was wrong in one thing you should know:** he had followed the hero out of his hall, and half the fights were fought next door. A lord stays in his hall now.
- **The queen** has been fought for the first time. For who reads her she is short (21 to 40 s). At tier 3 whoever only swings beats her too, and he beats the dragon in two halls of three (once with 1 % left and seven draughts). You said he may lose; if he must, say so and I look for it in the openings, not in the health. I would leave her until somebody has played her: the bot crosses her water more easily than a person does.
- Changed on my own account, please object: the dragon hits for about 40 % less; its burning lines go out after one minute; the queen's glass is 20 s, not 40.
- "Put it back": the hunter's account, the survivor and the town's talk now each say that somebody put it back and walked out, and that it asks once.

### for CREATURES (through the lead)
Nothing in your letters is against my rules. `rec.show` is set as you named it, for all of the troll's and the dragon's moments, and taken away when they are over.
- (a) His stroke at a pillar is the named stroke `fists` (`rec.tell == "fists"`), shape and time as on his body: about 1.1 s. In his last phase `club`, 1.35 s.
- (b) `to_stone` begins at the last blow and his body stays. I read `ends` in `data/creatures/<body>.json`: if the clip is in it no box figure comes and the floor does not take him; if not, the stand-in does as before. **What I cannot do:** when somebody comes back later his record is gone. `LordEvent.draw_still(parent, species, clip, at, yaw) -> bool` is an empty hook for you: draw him there and return true, else the boxes stand in.
- `tear`: he goes to the pillar first, then stands still for 1.6 s; `in_hand` is set when it is over.
- `land`: the fall ends at 0.8 s of 1.4. After "Put it back" it rises: `up`, then `glide` through the roof.
- New for you: when he gives ground he walks backwards, one arm before his face, for about 1.5 s. The record has no name for it yet; if you want to draw it, name the clip.
- **Queen:** yes, the same `rec.show`, with MOTION's names: `sits gets_up hook_stuck swings_over wades hangs taken_out sinks`. She travels between the quays over 1.1 s, a little lift in the middle. Her signs are never under 0.6 s. `hangs`: 9 s, once, near her end. `taken_out` is only shown if her body names it in `ends`; I found no such list for a person's body, so tell me how I am to ask.
- `look_as = "queen"`: set on her record wherever she is a boss and one of the `smugglers`, in a hall or not.
- Her things: nothing stands in the hall yet but quays and the wheel. Your heights are right. Table, book and glass at her seat, the table between her and the door, none of them in anybody's way: that is for the dungeons lane to set down.
- `by_light` gone: agreed.

### for WEAPONS: your five commits, and the Warden
| Commit | |
|---|---|
| 249a2418d6 least time a blow is shown | **taken over** (0.51 s, 0.55 in the dark), with a row in test_db_bosses_unit and its planted fault. `test_db_boss_answers.gd` itself is not in this tree and I have not brought it |
| f363f526f1 a blow that fits under a low roof | not taken: creatures' batch 11 answers the roof itself (`LordShow`, test_lord_roofs) |
| 8ea646eb66 words in full, in short, then none | the newer rule (in words the first time only) stands. "Again when it has struck twice running" is good and I take it when form and the dungeons lane are joined; the preference and the menu are not mine |
| 3198f65677 a caption that stops at a whole sentence | still fits, not my file: please take it |
| e0fa5c61a1 the book under a lock | I have it already |

**Foes who are shot at:** your point 3 was done in half and is whole now; 1, 2 and 4 are yours, switched off where the record has `db_boss`, as you say.
- *Hit, or a fellow falls:* `SiteSense.struck` (on form). He cries, who sees it comes; a sleeper sleeps on, one with his back to a fellow who falls dead does not know it.
- *A shot strikes beside one who knows of nothing, awake or asleep:* new, `SiteSense.near_shot(best, at_world, slot)`, within 3.5 m and on the same side of any wall. **Nobody calls it yet:** please call it where a missile of yours ends in wood or stone.
- *Awake (your 1 and 2):* nothing of mine does that. `rec.shot_t` is set when he is hit; a near miss could set the same.

**The Warden: I have built nothing newer.** Take the old fight. If he is to have a hall, `LordEvent` is the frame: a `hall` in his row of `bosses.json`, `LordPieces` for what changes in the room. The alarm: I join `SiteSense.struck` with yours when Z has it.

### for the PC's dungeons lane
- `claude/cloud-db-form-join` is form and your r29 in one. In it I found that generated places could draw `bearers_fires`, which is laid by hand only; they no longer can. Your `test_last_procession.gd` is not in the CI list (test_list_guard names it).
- Halls: troll 24 x 18 m, `LordPieces.square(room, 144)`; dragon 34 x 28 m and open above, `LordPieces.bow(room)`; queen `LordPieces.quays(room)`. A generated boss hall is 13 m across.
- A lord now goes back inside when nobody is in his hall for 1.5 s: please leave him one place the door does not see.

### Still open
Two players or companions against a lord's lure; staff and bow as answers; ends that can be skipped (none of them holds the controls today); a sound for each sign is named in the cues, whether it is heard nobody has checked; the joins with WEAPONS and with batch 11; everything seen by an eye.

## EARLIER THE SAME DAY (older than NOW above)
| Part | Branch, sha | State |
|---|---|---|
| Senses, calls, losing him; who sees another struck; two parts of a scene | `claude/cloud-db-form` **54487fcf73**, on `cloud-z-r29` cefffc1d3a | test_db_senses 19 of 19; the neighbours so far green, the whole data gates are running. **Not READY yet** |
| **The table of the formula: whole** | the same, `docs/cloud/db/FORMULA.md` | 252 places, 28 kinds, three seeds, three sizes; the short of it below |
| **The pillar troll and the dragon as events** | the same, `docs/cloud/db/LORDS_THREE.md`, last section | test_db_lord_event 20 of 20, test_db_lord_roost 11 of 11, fought by bots. **Nobody has seen them, and no place has such a hall yet:** no fight of today changes |
| The queen | | next: the trial of water that rises in a mounted level |
| A held room is laid in 1 s, not in up to 21 | the same | the same bodies on the same cells, seven levels of seven |
| test_vault_crypt_walk VK3 | the same | **the test, not the game:** he walked home with his shield down and the wight at his heels, and now and then it killed him on the stair. The wight stands still while the way is measured. Green here once before the change and not run since |

**For the lead, two things that are not as I promised.** (1) **The troll is too short:** whoever reads him has him down in half a minute, and the pillars save blows (a third), not time. Bots strike without a pause; I would like one person to play him before I turn a number. (2) **Whoever only swings does not win at the lord's own tier** (the troll at 43 %, the dragon at 65 % when he falls). Whether he does two tiers better dressed is not tried yet.

**To WEAPONS and Z.** Your rule for the shot one is `SiteSense.struck` now (struck from afar: it holds in every place, as yours did, but a sleeper sleeps on; where there are senses, for a blade too). When the two branches meet: `DungeonBestiary._struck_from_the_dark`, `STRUCK_SEEN_M`, `planted_deaf` and their call go, and BWR of test_bow_draw plants `SiteSense.planted_deaf`. If you name me the join I do it.

**To the PC's dungeons lane: agreed, and built on your form.** `LordPieces` hangs beside `bowls` under DbBossLive as `event.pieces` and reads `pillar`, `stone`, `wheel` only. What I added to a piece, all of it to be left out where it is not wanted: `on: {event: "+"}` means the next of its states; `half: [x, z]` and `high` in voxels; for a pillar `roof: {lo, hi}` (its part of the roof, which comes down when it goes `down`) and `heap: {lo, hi}` (what the floor loses).
- `LordPieces.square(room, gap, half)` gives four pillars with roofs and heaps for a room; `LordPieces.violations(plan)` names a pillar before a door, in another, outside the room, or one nothing happens to. Please ask it in your lint.
- **The troll's hall:** the middle 24 x 18 m or more, 6 to 7 m high, `square(room, 144)`, him near a wall. A generated boss hall is 13 m across in most kinds, too small; only the lair's 27 m will do. So he needs yours. Any place whose lord is `pillar_troll` and whose pieces hold a pillar gets the fight; nothing else is to be set.
- Sleepers that lie as a heap: keep that waking, it is good where it is.

**To the creatures' lane (through the PC): four poses of the pillar troll**, body `boss_pillar_troll` or, until it is there, the cave troll. The fight goes on without them (it stands still, walks, and a stone figure of boxes takes its place).
| Pose | How long | Seen from | What the rules give you |
|---|---|---|---|
| **stands as a pillar**: straight, arms along the body or up at the roof, grey; not a breath | until he comes within 9 m | all round, from 9 to 20 m, by torchlight | `rec.db_seated` and no `rec.rises` |
| **stands up out of it**: breathes out, a hand to the ground, up; ends in his common stand | 2.6 s (1.0 the second time) | from the front, 5 to 9 m | `rec.rises {from, s}` in the fight's time |
| **a pillar in his hands**, over the shoulder; its blow comes down before him | to the end of the fight | front and side | `rec.in_hand == "pillar"`; `rec.tell == "club"` |
| **on one knee, looks up, turns to stone** and stays so, arms to the roof | 3.0 s, then for good | all round, for as long as anybody likes | after his last blow; I put the figure there when it is over |
Beside them: the scrape of the foot before the charge (`rec.tell == "charge"`, 1.3 s) and the run (he goes 7.5 m a second). **The dragon's** (landing, head low after its breath, the glow that rises and that goes out, lying down in eight seconds) follow with its numbers.

**To the PC's dungeons lane, two sizes.** A generated boss hall is 13 m across. The dragon's largest body is 13 m tall and stands in such a hall today; its roost wants 34 x 28 m and open above, with `LordPieces.bow(room)` for its stones.

**The formula in numbers** (`FORMULA.md` has it kind by kind):

| kind | places | rooms with 0 / 1 / 2 / 3 / 4 / 5 foes | of the rooms with foes: just two | notice him only when he is in the room | ... or on its threshold (2.5 m) | never | median m | rooms walked twice, what he must | the same, all there is | one room, most often | riddles told of elsewhere | the farthest clue: way, rooms | lock to key: way, rooms | riddles that need the words | rooms with a twin | heights a place |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **den** | 8 | 16 % / 68 % / 16 % / 0 % / 0 % / 0 % | 19 % | 39 % | 61 % | 0 % | 9 | 0 % | 48 % | 4 | 5 of 6 | 36 m, 2 | - | 100 % | 22 % | 2.1 |
| **hold** | 76 | 24 % / 49 % / 27 % / 0 % / 0 % / 0 % | 35 % | 24 % | 44 % | 9 % | 9 | 24 % | 45 % | 6 | 76 of 152 | 45 m, 3 | 43 m, 2 | 50 % | 55 % | 2.9 |
| **delve** | 84 | 27 % / 24 % / 33 % / 16 % / 0 % / 0 % | 45 % | 27 % | 48 % | 8 % | 9 | 18 % | 42 % | 6 | 196 of 335 | 44 m, 3 | 30 m, 2 | 59 % | 70 % | 3.4 |
| **deep_delve** | 84 | 33 % / 10 % / 36 % / 21 % / 0 % / 0 % | 55 % | 20 % | 41 % | 17 % | 9 | 28 % | 46 % | 7 | 252 of 476 | 79 m, 5 | 49 m, 3 | 53 % | 85 % | 3.6 |
| **all** | 252 | 31 % / 18 % / 34 % / 17 % / 0 % / 0 % | 49 % | 23 % | 44 % | 14 % | 9 | 24 % | 45 % | 7 | 529 of 969 | 55 m, 4 | 42 m, 3 | 55 % | 77 % | 3.3 |

- Of the rooms with foes every second one holds exactly two; none but the lord's ever holds more than three. All notice him at the same 9 m.
- 529 of 969 riddles are told of in another room, in the middle 55 m and four rooms off, 201 of them on another level.
- 45 % of the rooms he goes through he goes through again; 77 % of all rooms have a twin in the same place.
- **With the new senses, the same people on the same spots** (56 places): who knows of him only when he is in the room or on its threshold goes from 48 % to 31 %; who finds him from further than 10 m from 6 % to 57 %.

## HANDOFF 25 December, 21:05 UTC (older than NOW above)
Written on the lead's "finish and pause". A stranger on another account can go on from here. Everything of DB is pushed; nothing lives in a container only.

### (a) Branches
| Branch | Sha | Base | State |
|---|---|---|---|
| `claude/cloud-db-worth` | `003cf15de091b5aa893c9baf5a23283a1b0ca6b5` | batch 10 a8d79cee56 | **READY**, on Z's list for `cloud-z-final` |
| `claude/cloud-db-tusk` | `85b2f01a984e499b0c92f2905cbc47ac58cbc93d` | `-worth` joined with batch 10's named head 2671836802 | **READY**, small: QA AUDIT_11 row 8. Named to Z at 20:50 (5ff1b90a53) and again with a test's cure; if it came too late, it is for batch 11 |
| `claude/cloud-db-lords` | `a3b5527b2a51520a8fcad1cd5a085de04c64887d` | the same join; holds all of `-tusk` | **WIP, not for any batch**: the lead's order of 15:11 ET, begun |

### (b) What is proved, and what is not
- **`-worth`:** as in the note of 18:36 below.
- **`-tusk`:** a notice that had to wait is not said once it has stopped being true (the tusk he has cut off; the tell of a blow that has landed). On 85b2f01a98: test_db_bosses_e2e 12/12, op_lint, theme_lint, key_text. On 5ff1b90a53 (after it only that test changed): test_toast_whole 7/7 with a planted fault, test_db_trophy 49/49, test_whole_notices 10/10. Not run: every script loads, the whole data gates.
- **A red that was the test:** test_db_bosses_e2e BE1 is red on plain 2671836802. The test left its talk with a townsman open and jumped to the mouth; the key belongs to a talk while it stands. Cured in `-tusk`; whoever takes `-worth` without it sees BE1 red.
- **`-lords`:** test_db_trophy 54/54 (956a6f5bd6; no game file changed since), test_db_loot_rules 19/19, loot_lint, op_lint, theme_lint, key_text. test_db_bosses_e2e 12/12 on a3b5527b2a. **Not run:** the duels (test_db_boss_duels), test_db_boss_bodies, mount, site_after, story, every script, the whole data gates. **Not seen by anybody, not even on llvmpipe:** the lords' things on their bodies.

### (c) The lead's order of 15:11 ET: where it stands, and the next steps in order
The page is `docs/cloud/db/LORDS.md` on `-lords`.
0. **The tusk: done.**
1. **LORDS: the measuring stands, nothing is changed yet.** `run_db_lords.gd` has every lord fight one who reads him and one who only swings, tiers 1 to 3, and writes how long each sign stood and each opening lasted. Two of 28 lords are through (blight's source, lich: the reader 15 of 15, the swinger 0 of 5, shortest sign 0.80 s). The bandit captain at tier 2: the reader 2 of 2, **but the swinger 1 of 2, and a sign of 0.50 s**.
   Next: the table "before" for the other lords (3 to 5 minutes a lord, two games at a time); then those a swinger beats or a reader loses to, **by timing and opening before heart and blow**; then the table "after", with sign, answer and opening in one line for each lord. Then part the two causes of the 19 falls in 28 delves of tier 3: the lord, or what is left of the hero when he gets there.
2. **WHAT HE LEAVES: built, not seen, not agreed.** Each lord's one thing does something in the pack, hangs on him in the fight and lies by him after; the rumour tells how he wears it, the nearest village speaks of it once. Next: agree the list with W; look at it (xvfb first, then a card); ask the creatures' lane for `trophy.piece` where a hand or a brow should carry it.
3. **THE FIRST DUNGEON NEAR HIM: seeds 1 to 4 listed, 5 to 8 and all playing not run** (`run_db_first.gd`, `--play=1`). No two of the four begin with the same kind. **Seed 4 begins with a deep delve of tier 5**, 715 m by road: worldgen should give the home a mouth of tier 1 or 2 as its nearest. It moves places, so only with a new country number. Written to INBOX_WORLDGEN.

Decisions of the lead that hold: mouths, `entrances.json`, `poi_entrance` and `site_entrance_*.gd` are the PC's lane's; timings and openings before hearts and blows; a journey already begun keeps its places; what moves places goes in with a new country number only.

### (d) Traps
- **Older duel numbers are too kind:** a rematch had the same site id, and the save remembers how far a fight had come. Cured on `-lords` (`_nth` in test_db_boss_duels). DD1 and DD2 of every earlier run rest on it wherever a fight was fought again.
- One game holds 3.4 GB, the living valley 5: two games at a time on 15 GB. Two were killed today for memory; `RC 137` is no result.
- `--check-only --script` on a script of the scene does not end; run a test instead. A new `class_name` needs `--import`. The toolchain takes 13 minutes from nothing.
- A hold on E in a test: close the talk first.
- The older traps under "HANDOFF 23 Dec" hold (plans are kept in the save; whatever is new is written before the digest).

### (e) Who waits for DB
Z: nothing more. W: the list of the lords' things (above, 2). worldgen: the note on seed 4 (above, 3). Y: nothing; their call at the mouths is theirs. DB waits for: the PC's `prod-mouths-ten`.

## EARLIER (2026-12-25 18:36 UTC)
**One small sha more, READY: `claude/cloud-db-worth` 003cf15de091b5aa893c9baf5a23283a1b0ca6b5** (Z has 5722f7a17f in batch 10 already; this is that and one commit). A big body shoved into a nook feels its way out, where two of 449 stepped to and fro for good. test_wide_bodies whole for the first time on batch 10 (6 of 6), barrow_ways_round 3/3, foes_come 17/17, occupants 11/11, mount 25/25, bosses_e2e 12/12, op_lint and theme_lint green. If batch 10 has shut: for 11. **In work:** nothing. **I wait for:** the PC's `prod-mouths-ten` and Y's call at the mouths; neither holds anybody up.

**Below: what 5722f7a17f holds and how it was proved** (WB4, named red there, is the row mended above).
**READY for batch 10: `claude/cloud-db-worth` 5722f7a17fdf6d21194b15abb410711ca1ce61ab**, on Z's batch 10 a8d79cee56; `git merge-tree` finds no conflict with d5ddd0a12a.
- **At most two of the heaviest at once** (three on tier 6): fire elementals, wraiths, ghosts, a kurgan's guardians. The plan of no dungeon changes; one begun has the same rooms and one such foe less here and there.
- **A dungeon pays by its size** (QA's AUDIT_10 row 9): a den 63 coppers, a hold 106, a delve 183, where a hold with a named lord gave about 350. 240 of that came from the old boss engine and was told to nobody.
- The guard post's words, the towns' words about a place, the barrow's "safe place" (T: it wakes the king, and he comes).

**Proof on 401186085b** (after it only a bot, two tests and a paper changed): every script loads, country_kept and country_settings whole, region_plan 76/76, loot_reach 8/8 (Z's DL5 and DL6 among them), bosses_unit 42/42, purse 3/3, mount 25/25, save_worst 10/10, trophy 48/48, mouths 22/22, barrow_nowhere_safe 2/2. On the last sha's tests: after_reach 22/22, foes_come 17/17 (both red before on a line of the test's own). On 9e6f9e4801, the same rule written another way: first_room 5/5, posts_e2e 31/31, bosses_e2e 12/12, kinds_e2e 17/17, bots 24/24, site_after 38/38, kinds 55/55, ripples 93, boss engine 25. **Data gates:** the whole set once, on 9e6f9e4801, seven rows red: three causes were mine and are mended (op_lint, theme_lint, test_list_guard), the fourth, key_text, was batch 10's and Z has mended it; those four checks are green on the last sha, the whole set was not run again. test_site_dungeon_build was not run to its end.
**Red, and not from this branch:** test_wide_bodies WB4 (two bodies stay in a tight place, geode and ice cavern level 1), the same two on batch 10 without it; test_shut_leaf SLP, as GT10 has it.
**The lead's order 1 is whole now:** 73 places of the fifteen kinds, the hero who fits and the one two tiers better dressed: `docs/cloud/db/BOTS.md` on the branch. Cleared 67 and 70 of 73; without a fall 42 and 63. Left as it is: tier 3 lords beat the hero who only just fits (19 falls in 28 delves). The bots know gear, not levels, and no person has been timed.
**Next:** WB4; Y's call at the mouths; the PC's `prod-mouths-ten` clashes with batch 10 in `region_sites.gd` and `test_db_mouths.gd` (my new lands), I help if they ask.

## EARLIER (2026-12-25, 12:40 UTC)
| Branch | State |
|---|---|
| `claude/cloud-db-join9` **c79d103735c3fa5b7be7a53e831ccdae877df676** | **READY. On Z's batch 9 (e6a20152c), game files only.** Everything of `-two6` and `-small`: geode, blight and ziggurat with dungeons and lords of their own; no cliff between the tiers; riddles that shut no way; a moment's grace after a load. It moves nothing in a journey already begun |
| (ea42b1619, the same on c667554d14) | **not needed:** Z took c79d10373 into dd83a51da and made the notices one himself. On ea42b1619, 10:59 UTC: country_kept whole, region_plan 76/76, mount 25/25, kinds_e2e 17/17, save_worst 10/10, bosses_e2e 12/12, foes_come 16/16 |
| `claude/cloud-db-new-lands` **d187d7932b05c46dbb9f0e039844cdc21deb2463** | **READY for batch 10** (12:40 UTC), on batch 9 1fc28908d and worldgen's 29f563fed; `git merge-tree` finds no conflict with batch 9 82690425f. The blight's heart can be found (fen, witchwood, deep wood); the cliff dwellings hold their own mouth; both only in countries laid out from now on. A trophy each for the three new lords (Z's red TR1) |
| its proof | on this very sha: `test_country_kept` and `test_country_settings` whole, every script loads, region_plan 76/76 (three new goldens, reason beside them), mouths 21/21, trophy 48/48, loot lint. On 6d172fc81, before the last join and the trophies: mouths_walk 148/148 under the 0.25 m rule, region_entrances 104/104, mount 25/25, kinds_e2e 17/17, data gates 111 of 112 (mod_lint wanted a row that batch 9 had by then; green now by itself, the whole set not run again). wild_country_places 8/8 on the tree before |

**Proof of `-join9`, on the join itself:** `test_country_kept` whole, all six of the owner's journeys: every thing where it was, the dungeons begun are the ones he began; `test_site_kept` 16/16; every script loads; region_plan 76/76; region_entrances 104/104; mouths 16/16; mount 25/25; kinds_e2e 17/17 (one line of the test mended: the way out's words live in the string table now); save_worst 10/10; s_reach 7/7; foes_come 16/16; bosses_e2e 12/12; bosses_unit 38/38; data gates 112/112. On `-small` before the join, same game files of ours: duels 10/10 (28 lords, three ways), boss_bodies 20/20, riddle scan 4/4 over 210 levels, bots 24/24, posts 23/23, posts_e2e 31/31, delve_e2e 26/26, kinds 55/55, site_after 36/36, story 121/121, loot_ten 7/7, first_room 5/5, settings 67/67.
**`test_every_foe_hurts`: my alarm was wrong.** Z looked: the test was behind the game (by day the wolves go off, the spiders hang under the ceiling); the sword hurts them all, and with the test mended it is 10 of 10 on batch 9.
**Known red as before:** test_site_content SC1 (8 plans, fey hollow and smugglers' cove, the PC's).
**The lead's three orders are answered:** (1) 73 places of all fifteen kinds played whole, before and after: 50, then 65 cleared; table in `docs/cloud/db/BOTS.md`. Open: the hero better dressed; the bots know no levels. (2) Saves in the worst places: test_db_save_worst, one fault mended. (3) Ziggurat and sunken temple parted.
**Not seen by anybody on a card:** the ziggurat's rooms, its jaguar and shaft of light; geode and blight from within.

## EARLIER (08:00 UTC)
**Order 1, "are they good to play": the worst was no kind of place but a cliff between tier 1 and tier 2.** 73 real places played by the looker at the hero's own tier: tier 1 holds 19 of 19 cleared, 16 without a fall; tier 2 holds of the same size, by the same fresh hero, 14 of 23 and two without a fall; tier 3 delves 14 of 28. Two causes, both mended on `claude/cloud-db-small`:
- **A lord's stroke broke its own rule.** `deal_k_max` says at most two plain blows; caught in mid-swing or struck from behind it was multiplied once more after that: up to 81 of 100 health. The rule has the last word now (test_db_boss_bodies BX, planted).
- **The bands jumped** (dwellers 80 to 125 health, a lord's plain blow 15 to 24). They are a slope now, tier 6 as it was; test_db_bosses_unit BU17 tells a cliff (planted: the old steps).
**The same places again, 39 of them so far, before and after:** tier 1 the same (11 of 11 cleared); tier 2 holds 8 then 12 of 12 cleared, without a fall 1 then 6; tier 3 delves 5 then 13 of 16. Falls in a lord's fight 44, then 16. The rest is running, and then the better equipped hero.
**To weapons:** with this the barrow king is beaten by guard too, all 28 lords three ways, `test_db_boss_duels` 10 of 10. You need not touch his numbers; the grey lady by guard is still the closest (lost once, won in two other halls).
**The bot was unfair to the places as well:** he went back in after a fall at 40 % health with nothing bought. He mends in the town now, as anybody would, and writes down who felled him.
**Green on `-small` since:** riddle scan whole (28 kinds, 210 levels, 2758 things, none out of reach, no way shut), posts 23/23, kinds 55/55, mouths 16/16, region_plan 76/76, site_after 36/36, bosses_unit 38/38, boss_bodies 20/20, settings 67/67, first_room 5/5, bots 24/24. **Still to run:** save_worst whole, mount, kinds_e2e, delve_e2e, bosses_e2e, foes_come, posts_e2e, every script loads, data gates.
**The mouths belong to the PC's lane now** (batch 9 and 10, `claude/prod-mouths`); I touch neither entrances.json, `poi_entrance` nor site_entrance_*.gd.

## EARLIER (04:15 UTC)
**`claude/cloud-db-bodies6` is in Z's batch 6 and 7.** The gate has since run its duels: 24 of 25 lords beaten all three ways by who reads them; the barrow king by guard is with weapons.
**The lead's three orders of 20:10 ET, all on `claude/cloud-db-small` (not READY):**
1. **Every kind played whole.** `run_db_fifteen.gd` plays real places (the records of real countries), up to five a kind, by the looker, once fit for the place's tier and once fit for two tiers more. 35 of about 150 runs done; it goes on for hours. So far the mine is cleared in all ten; the crypt was given up in three of seven, each time against revenant soldiers. Numbers are changed when every kind is in. "Five levels on" is not measured by levels: the bots know tiers of gear and Vigor only.
   **Found by counting the places:** no blight's heart stood in sixty countries, for only a land no country has offered it. It has small weights in fen, witchwood and deep wood now. The buried city and the ziggurat are as rare as their lands (one or two in sixty countries). These weights move the goldens of `test_region_plan` (D3), not measured again yet.
2. **Save and load in the worst places:** `test_db_save_worst`. A riddle half done and a sprung trap come back as they were; in the lord's fight his phase and the hero's health are kept. One fault: in one run of three he was struck within the first second after the load (35 health, then 20). Now the foes hold for 1.5 s after any load, and his own blow ends that; four runs since without such a blow. The whole test is still to be seen green in one run.
3. **The two most alike: the ziggurat and the sunken temple**; both led mostly into the same flooded temple. The ziggurat has a dungeon of its own now: dry terraces, sixteen rooms, the day-keepers and their lord (fought: beaten by parry, dodge and guard). Plan, build and walk green; 28 kinds. **Nobody has looked at it, and no journey has gone through it yet.**
**Riddles that shut their own way: mended.** A tablet or basin could plug a ledge one body wide; the sewer it was found in is whole, no room, stair or chest is shut off on 136 levels. The whole scan is to be run once more with the test's reach put right.
**Also there:** a room says its name once a visit; the mouth says when he carries neither food nor dressing.
**`claude/cloud-db-under` (on batch 4):** the cliff dwellings hold their own mouth. region_entrances and the mount were killed for memory there and are to be repeated, on Z's newest batch.

## EARLIER (01:50 UTC)
**The lead's three orders of 20:10 ET are read** (every kind played on five seeds at two levels of the hero; save and load in the worst places; the two kinds most alike). They come next, in that order.
**In work, a real fault, first because it is the worst:** a riddle's own tablet or basin can stand on a ledge one body wide and shut the only way past it. In a sewer (hold, seed 11) nobody got to the gutters of the water riddle: they could not be worked by hand at all, on any tree since the puzzles have things (23 December). Only the old bolt beside a riddle gave way, where he could reach that. Cure on `claude/cloud-db-small` (not pushed yet, being proved): nothing solid where it would shut a way; an island in a ring of water counts as room. New test `test_db_riddle_reach`: every kind, each thing within the hand's reach, no room, stair or chest shut off; planted.
**Ready to follow `-bodies6`:** `claude/cloud-db-two6` (geode, blight), then `claude/cloud-db-small`, then `claude/cloud-db-under` acdf924d2 (on Z's batch 4: the cliff dwellings hold their own mouth; any kind can, by a row `mouth` beside its hook; the hero walks in and out in six seeds). None is READY yet.
**Holds measured, all 27 kinds, one seed:** the looker takes 7.7 minutes in the mean (4.6 to 10.7) of 12 meant, all cleared; the steady player 5.3. Table in BOTS.md on `-under`. **Delves, looker, five so far:** 19 to 37 minutes of 35 meant; three of five cleared; the barrow (seed 11) and the cave (seed 12) were given up after falls. The mine that was given up on the 23rd is cleared now without a fall, so the watch at the fire stays as it is.

## EARLIER (01:00 UTC): READY of the mouths
| Branch | State |
|---|---|
| `claude/cloud-db-hands` | in next6 |
| `claude/cloud-db-bodies6` **31ca4fe0bda64b6def67de32618c368cbff23641** | **READY: DB's 15 kinds of place with their own mouths, twelve a world, each leading into a dungeon of its own kind.** Joined with next6 b9bcc4de7; game files only. The game's sha is 3a1efe52e, the head differs in one test file. It takes the place of `-bodies` |
| `claude/cloud-db-two6` 9bd35ba31 | the PC's geode and blight (a30b3cc97) with my two lords, on the mouths. Not named yet: the duels of the other 25 lords have not run on it |
| `claude/cloud-db-small` | on `-two6`: a room says its name once a visit; the mouth says when he carries neither food nor dressing. kinds_e2e 17/17, mount 25/25, every script loads |

**Proof of `-bodies6`.** Here: every script loads, db_mouths 13/13, mouths_walk 36/36, region_entrances 104/104, region_plan 76/76, region_sites, region_far, finished_houses, mount 25/25, kinds 52/52, kinds_e2e 13/13, delve_e2e 26/26, s_reach 7/7, posts_e2e 31/31, foes_come 16/16, by_the_door 4/4, own 22/22, loot 15/15, loot_ten 7/7, first_room 5/5, bots 24/24, presets 91/91, boss_bodies 18/18, data gates 109/109. Gate runner: valley_world (P4), site_secrets, town_life_journey, home_land. On the tree before the join: posts 23/23, dungeon_plan 134/134.
**Not run on it, still with the runners:** all 25 lords' duels (test_db_boss_duels), region_sweep, long_ride or ways_ridden.
**Red, and why:** `test_site_content` SC1 (8 of 2100 plans, as before, the PC's); `test_wild_country_places` WC4 (Y changes the count at the join); `test_z_belorgard_fit` FIT1 (loom and board 0.99 m apart, came with next6; Z has it).
**What the join and the checks found:** the duel test handed over a level without its plan, so every duel on every tree of late ended before it began; it works again. The mount's SM14 counted frames where it meant seconds.

**`-two6`:** both lords fought: the blight's source is beaten by parry, dodge and guard (36, 50, 49 s), the singing drake too (51, 100, 55 s); who reads nothing falls in 6 s. The lead's row for all 88 kinds is MO7 in `test_db_mouths`: 19 promise an inside, each has a mouth into its own kind; two planted faults. It found `blight_heart` leading into a cult shrine after the join; mended. db_mouths 16/16, kinds 54/54, judge 12/12, loot 15/15, puzzles 27/27, region_plan 76/76, own 22/22, kinds_e2e 13/13.
**The lead's three points of 16:12 ET are in `-bodies6`:** the article and the names; one place, one name; nobody of a dungeon stands at a shut door.
**To weapons:** the barrow king still beats a reader who only guards (22 % left to him, lost again in two other halls), measured on `-two6`.
**Holds, the looker, seed 11, half the kinds so far:** 4.6 to 10.7 minutes, 7.6 in the mean, of 12 meant. The whole table follows.

**Next:** the holds' table; then the bodies of others over my mouths (cliff dwellings, the manor, the ruined tower) on Z's batch 4, where they now stand.

## EARLIER (21:05 UTC)
| Branch | State |
|---|---|
| `claude/cloud-db-hands` **c61e1cc6a4381d75f00659433543ce13c610e699** | **READY: the puzzles by hand joined with DB's riddles.** The game's sha is 1ea49abcc; the head changes two test files only |
| `claude/cloud-db-bodies` 6ce85138f (on `-hands`) | **All 15 kinds have a body at their mouth and lead below.** Not READY: the runner has 3 of its 20 suites, data gates run here |
| `claude/cloud-db-two` b1d1cb8e1 (on the PC's `prod-geode-blight` a30b3cc97) | geode and blight: their lords, households, words, `poi_kind`. **Neither lord has been fought:** that tree's duel test finds no level for ANY boss (it is older than DB's). To be fought once the PC has joined it to DB |

**Proof of `-hands`, all on 1ea49abcc:** by hand pure, seeds 1 to 12 and the six hand-made places, every one green; bots, site_kept, presets, posts_e2e, foes_come, bosses_e2e, delve_e2e green (GT8, GT9). Here on it: every script loads, mount 25/25, torch 5/5, kinds_e2e 13/13, riddles 27/27 (T1 73 s), s_reach 7/7 and bosses 12/12 with the head's tests, data gates 106/106. **Not run on it:** the barrow and vault suites, secrets, loot (green on `-trunk` fa78398f8, whose code for them is unchanged but for next6).

**New on `-bodies` since the last note**
- `test_region_entrances` 104/104: in and out by the key at all twelve mouths. `test_db_mouths` 13/13, walks 70 of 70 (two sizes of 34 pieces) and 36 of 36 (four sizes of the nine new ones).
- **A dungeon once entered was never put away** while the session lasted, about a third of a gigabyte each with the country round it; hidden while a world had three. Let go from 240 m now (`ValleySiteDungeons.let_go`): twelve visits level off at 4.9 to 5.1 GB, before they passed 6.4 and rising.
- No rug (the lead's point 2): the ground at a stair is worn to the soil and frays out. Two builds differ in plan, size and wear (point 1: three of each size and depth). Windows, crystals and the blight's cleft give light in their own colour.
- QA's "1 tools and blades" reads "a crate of tools and blades". "The the great cave troll" is mended here already; QA played an older tree.

**2026-12-24 22:15 UTC, `-bodies` 793ce94d3, still in proof:**
- **A flaw every tree with the riddles has:** two small dungeons of three dealt the side room's PRICE and the RIDDLE to one and the same chest, and whoever paid (or pried) went round the riddle. Found by the mount test's twin. The price goes to another room now (32 of 32 holds keep theirs, none under a riddle); places already saved ask no price where a riddle holds the chest. `-hands` has it still: it is no blocker there, nobody gets stuck by it.
- **The troll with his nose to the door** (QA, the lead's order): nobody is set down within two metres of a shut door, and when the hero tries the lock whoever knows of him waits two metres back, facing it (`test_db_by_the_door` 4/4; before: 0.3 m, turned away). `foes_come` 16/16 with it: round a corner they come as before.
- "The the" and one place with two names: mended on DB's line since 24 Dec, morning; QA played an older tree.
- Green on this line since 21:10: data gates 106/106, region_entrances 104/104, loads, kinds 52/52, kinds_e2e, delve_e2e 26/26, first_room, history, own, posts, secrets, plan 134/134, archer. `test_site_content` SC1 8 of 2100, as before (PC). After the price's move plan, posts, own, bots, loot and mount run again.

**Next:** READY of `-bodies`; the two lords fought; then the size of holds with the looker (3 to 6 minutes of the 12 meant).

## EARLIER (20:10 UTC)
| Branch | State |
|---|---|
| `claude/cloud-db-hands` **1ea49abcc** (head c61e1cc6a: two test files later) | **The sha for the puzzles by hand. READY when GT8 and GT9 have its last rows** (gate `1224_191304_dungeons-db-hands3`; every row so far green). Holds next6 b8ece370, `prod-puzzles-by-hand` 162dd335b and the torch's test. Here on it: every script loads, mount 25/25, torch 5/5, posts_e2e 31/31, foes_come 11/11, kinds_e2e 13/13, bosses_e2e 12/12 |
| `claude/cloud-db-bodies` 68fa21295 (on `-hands`) | **All 15 kinds have a body and lead below.** In proof, not READY: region_entrances to run once more alone; geode and blight wait for the PC's rooms |

- **Bosses 8/12 (Z's find): the test, not the game.** The boss gave ground to 1.85 m, the test's hero took no step under 0.6 m and struck the air 396 times. He steps now: 12/12. (I had written to Z that I could not reproduce it; I can, two runs of three.)
- **Nine pieces of their own** stand: sinkhole, buried street, ziggurat, geode, bone chapel, black tower (17 m, read from 80 m), ring of stones, blight's crater, lava tube. Sheet: `docs/slice/site-dungeons/entrances/places_sheet.png`; in the land: `docs/cloud/db/frames/` (llvmpipe, NOT GPU-verified). 34 pieces, each walked down and out by the hero's own body, 86 of 86 walks.
- `test_s_site_dungeon_reach` SR4 pressed the key at the riddle's old single point; it works the riddle at its own things now, 7/7.
- Left red with a reason: `test_wild_country_places` WC2, WC4 (Y counts a mouth as a place met when it joins); `test_dungeon_roster` R2 (three biomes missing from the registry, not DB's).
- **Next:** READY of `-hands`; region_entrances alone, READY of `-bodies`; occupants, a lord and words for `geode` and `blight` when the PC's rooms are pushed; then the size of holds with the looker (still 3 to 6 minutes of the 12 meant).

## EARLIER (17:45 UTC)
`claude/cloud-db-hands` holds next6 0515da930 and `prod-puzzles-by-hand` 6b6113f85. **Not READY yet**; what is left is with a runner (gate `dungeons-db-hands2`) and here.
- **Mended: a spire that could not be finished** (GT8's red, s12_site_2). The star dials' throw had come out solved, and one ring was then moved without the ring it is linked to: no turning leads home from there. It is DB's own old fault, in every tree since the riddles exist: 167 of 2000 throws of the dials. By keys now 24/24. The proof (`SitePuzzleSolver.prove`) asks a way by thought of every riddle, and 3320 throws of all 12 models have one; the fault planted is caught.
- **Mended: who fell on the FIRST level of a place met his killer at the door.** That level stayed as it stood, hours or no hours; deeper ones were put away. The steady bot gave a catacomb up after four falls for it (GT8's red BT3); now one fall, then cleared. In the game: `ValleySiteDungeons.left(slot, fell)`.
- `prod-content` 1cb137ce6 (PC, 24 Dec) is not in it: its suites are still asked for.

**Next, by the owner's order (12:35 ET): bodies for the 15 kinds.** Found: **25 entrance pieces of site dungeons exist and are tested (adit, cave, crypt house, temple steps, tower, vent, hive, ice arch ...), and none is ever built in the world**: `RegionSites.entrance_piece` gives every mouth Belorgard's barrow arch, because `settlement_rules.json entrances.by_poi` is empty. The first step is to stand them at their mouths, on branch `claude/cloud-db-bodies`; sinkhole, buried city, ziggurat, geode, ossuary, altar and blight heart need pieces of their own.

**18:50 UTC, the mouths: `claude/cloud-db-bodies` a2a1eda9c (on `-hands`), in work, not READY.** `docs/cloud/db/MOUTHS.md`.
- What stands outside is what lies below: 25 entrance pieces stand at their mouths in the stone and moss of their land, the land cut away under each stair; the key is offered at the mouth and at the stair's foot. Seen in the country on llvmpipe (`docs/cloud/db/frames/mouths_seed1.jpg`, NOT GPU-verified): known from 80 m.
- Twelve mouths a default world, where there were **three**; all 15 kinds of DB's list carry `dungeon_entry` now and lead below. geode_grotto and blight_heart borrow a kind until the PC's two are there.
- What has become of a place is seen at its mouth (nine states: lanterns, crates, stakes, a band's tent).
- Proved: `test_db_mouths` 13/13 (48 ways in on the voxels and the pads, outside = inside), `test_db_mouths_walk` 50 of 50 walks by the hero's own body, `test_db_kinds` 52/52, region_sites green. `test_region_entrances` took him in and out by the key at all twelve mouths; its last red (the mouth on the cut's edge) is mended and runs again.
- In work beside it: nine pieces of their own (sinkhole, buried street, ziggurat, geode, bone chapel, black tower, ring of stones, blight's crater, lava tube) on `claude/cloud-db-pieces`.
- Red and not DB's: `test_dungeon_roster` R2, `site_kinds.json` names three biomes the registry lacks (cactus_scrub, laurel_forest, olive_terraces).

**`-hands` on GT8 so far:** by hand pure 22/22, borrowed_supper 22/22, drowned_choir 22/22. Here: s12 24/24, delve_e2e 26/26, bosses_e2e 12/12 (Z's 8/12 on next6 is not on this tree), 106 of 106 data gates. T1 of `test_site_puzzles` is over its 90 s on a box with four runs; to be timed alone.

## EARLIER TODAY (01:50 UTC)
| Branch | What | State |
|---|---|---|
| `claude/cloud-db-next6` 05bed9a6 | next6 2f63e23b4 + DB's joins as ancestors; the tree is byte for byte Z's next6 | **the sha for Z.** Z took `-content` into next6 itself |
| `claude/cloud-db-trunk` fa78398f | DB + `claude/one` 37ceeb02 + next5 e8bf19df + cures | regression running, below |
| `claude/cloud-db-hands` | the PC's puzzles by hand (d19d4c80) + DB's riddles + next6 | in work: every script loads; `test_site_puzzles_by_hand` 23/23 on seed 1's places |

**How the two halves of the riddles were joined** (`-hands`; dungeons PC, please object here if it is not what you meant): a riddle is worked at its own things only, DB's "one press a move by the key alone" is gone. What is cut in another room is the PC's stone, DB's second point for it is gone; DB's words that NAME that room stay, now on the tablet beside the puzzle. From plan mark `rev` 2 on a solved riddle lets go of its chest, and he opens it himself; older plans as before.

**`-trunk` fa78398f8, DB's own regression is through (02:55 UTC): 55 suites green on it**, data gates 102/102, every script loads. By name: kinds, kinds_e2e, own, posts, posts_e2e, delve_e2e, delve_settings, site_after, bosses_unit, bosses_e2e, boss_bodies, archer, first_room, low_foes, pool_exit, judge, judge_live, trophy, history, secret_search, loot_rules, loot_roller, loot_ten, loot_reach; barrow_king, barrow_e2e, barrow_traps, barrow_traps_e2e, barrow_by_world, barrow_end, barrow_mouth, barrow_keeps_him; ws8b and ws8c (seven suites), ws8_valley_dungeon_combat, ws8_vault_hud, score_in_vault, valley_spell_barrow; vault crypt_walk, way_up, cold, fight, lodgers, hero; site_dungeon_mount, s_site_dungeon_reach, site_presets, site_secrets, site_dungeons_live_backend, door_in_a_fight, hoard_wakes.
**What was not green there, and what it was:**
- `test_ws8_dungeon_occupants` W3, the old red "on every tree" that was left to DB: **only the test.** The silk comes after 5.0 s, the row looked for 4.0, and since it was written the spider warns before it drops. The row counts from when it is down now; 11/11 on `-hands`.
- `test_foes_come` FC2: red once with four games on the box, 11/11 on `-hands`.
- `test_every_foe_hurts` EF2: one wolf was not met at all without a fixed frame rate; runs again with `--fixed-fps 60`, as the runners do.
- `test_site_kept`: every line it printed is green, but it needed more than 50 minutes (540 old levels built and walked one after another), so no list with a time limit can hold it. On `-hands` it does them on three workers; running.
- Killed for memory by my own load, run again on `-hands`: after_reach, vault_fire, valley_site_draw, db_bots.
- With GT7: boss_duels, site_content, site_puzzles, site_dungeon_play, site_dungeon_build, vault_journey.

**Two finds of the puzzle join, cured on `-hands`:** the brazier's "Light it from your torch" could never be said (it asked for a thing nobody made; WE's torch in the hand answers now, with a row), and `docs/CLIENT_PREFS.md` of next6 is stale.

**Next:** the rest of the regression on `-hands`; then the size measurement with the looker (holds, delves, dens) on the new layouts with riddles worked by hand; then the watch at the fire.

## HANDOFF 23 Dec
Written 2026-12-23 19:20 UTC on the lead's call (14:30 ET). A stranger can go on from here; the older "Handoff" further down is history.

### Branches (all pushed, nothing held back)
| Branch | sha | State |
|---|---|---|
| `claude/cloud-db-content` | `26db4862c` | **The one to take: READY but for the known reds below.** All of DB + `claude/prod-content` `a6cbcbc27` + `claude/one` `5db69a54a` |
| `claude/cloud-db-cures` | `2a45c7ead` | READY, small, on `cloud-z-next5`: low beasts can be struck, the hoard is told, dressings to hand, and the rule of a lord's household they need |
| `claude/cloud-db-play` | `e604607ef` | green, contained in `-content`; DB without the PC's layouts and without the new trunk. Not needed any more |
| `claude/cloud-db-size`, `-posts`, `-barrow2`, `-bodies` | `43fe22c8a`, `6782ecfb2`, `91413de41`, `cdb88c337` | finished, contained in `-content` |

### Finished in this session (what a player meets)
- **The Barrow, in the default game:** the king in the last room beside the bier (beaten by keys by parry and by dodge); webs and hanging spiders that are seen first and can be cut, burnt or stoned; one secret by drawn clues only (HOME_SITE.md).
- **The Vault, in the default game:** an ooze that eats metal, a drake that lights its own straw, an ice wight and a storm eel in the crypt that can be turned on each other. The crypt could not be walked to at all; now it can (VAULT.md).
- **Country's dungeons (country is off by default):** riddles 1 / 3 / 4 by size, never two of one family, one answered in another room; 200 things of their own (`own.json`, OWN.md); a side room with a price, held rooms, a fire that brings the next watch, a den's decision (POSTS.md); one relic a place that tells a true killing.
- **Bosses:** blows reach as far as a body draws them, the face turns with the phase, the phase is in the save, no hall under 4 m, whoever is shot at from afar comes or hides; in hand-made places the lord sits where the first view looks.

### Which test proves what (on `26db4862c`, or on `4dcf0cc13`, two test files earlier)
- Whole: data_tools_ci **99/99**, op_lint 0, every_script_loads.
- By player commands or keys: db_kinds_e2e 13/13, bosses_e2e 12/12, posts_e2e 31/31, delve_e2e 24/24, barrow_e2e 11/11, barrow_traps_e2e 17/17, loot_reach 8/8, after_reach 22/22, s_reach 7/7, mount 24/24, vault_crypt_walk 3/3, door_in_a_fight 5/5.
- Rules: kinds 52/52, plan 134/134, presets 91/91, first_room 5/5, archer 5/5, foes_come 11/11, hoard_wakes, trophy 48/48, bosses_unit 36/36, boss_bodies 18/18, barrow_king 28/28, secret_search 5/5, bots 24/24, vault cold, fight, fire, lodgers, way_up, barrow_end, barrow_mouth, ws8b.
- On the head before the new trunk (`14acb8dc3` or earlier) and not since: own 22/22, posts 23/23, story, entrance, secrets, loot_ten, roller, rules, history, delve_settings, site_after, judge, vault_journey 15/15, site_kept 16/16.

### Known red, each with its owner
1. `test_db_boss_duels` DD1: barrow_king by guard loses two of three. **PC weapons lane** (they have the row).
2. `test_site_content` SC1: 8 of 2100 plans (seven without a ring, one fey hollow without a hidden thing). **PC dungeons.**
3. `test_site_dungeon_build` W: beast_nest, seed 8919, tier 2, L0: the way down cannot be reached. **PC dungeons.**
4. `test_site_puzzles` T1: 134 to 156 s of the 90 allowed, on this machine beside two others; all else in it passes. DB: time it alone.
5. `test_site_dungeon_play`: not finished on this tree; it was killed for memory once (12 minutes in), and is running again now.

### Next three steps, in order
1. **Measure `-content` with the looker** (`run_db_bots.gd --skills=looker,steady`, holds first: 25 holds to 10 delves to 1 den in seeds 1 to 12): minutes, falls, `spent`. Last numbers, before the PC's layouts: hold 3.7 minutes against 12 meant, delve 26 against 35. **The size gap is still open.** Done when a table by kind stands in BOTS.md and the PC knows it may measure.
2. **The watch at the resting fire may be too strong:** the mine delve, seed 11, was won before the posts and is given up after three falls with them. Play it, then ease the watch (`data/dungeons/db/posts.json`). Done when the looker clears it.
3. **Join `claude/prod-puzzles-by-hand`** when it is in: it replaces "one press a move by the key alone" (`SiteLive.next_press`). Keep `SitePuzzles.rev`, the clue in another room and what a riddle guards. With it decide on the bots' `search` (dungeons' note: a secret's `room` is the room behind it, so a bot never searches the right wall).

After that: fight the crypt's pair to the death by keys; the real bodies with `show_phase` and `MonsterLook.reach` once `prod-roost-beast` is in (tested with stand-ins only).

### Decisions and traps
- **Plans are kept in the save** (`SiteKept`). Whatever is new must be written INTO the plan before `p.digest`, or ask the plan's mark (`rev`, `posts.rev`): an old plan keeps its old riddles and gets no posts.
- **A duel is best of three** in other halls (BOSSES.md): one fight is luck. Do not tune a boss on one lost duel; use `--shift=N`.
- In hand-made places level numbers say nothing about depth: the last stair goes DOWN into level 0.
- Tier 1: whoever keeps the first room stands there alone (`SitePosts._first_alone`).
- `own.json`'s things are drawn as a plain block, the posts' things as plain boxes; the held bowman shows no bow. Nobody has looked at any of this on a GPU.
- **After every merge that brings `class_name` files run the toolchain script again**, or tests fail with "not declared in the current scope" (it cost an hour here, twice).
- **Memory, 13 GB for everybody:** three Godot runs at once at most. test_vault_journey (5 GB) and test_db_bosses_e2e alone. A run that ends with rc 137 was killed, not failed. Do not wrap `timeout` round a queue.
- Do not edit a tree while its regression runs: use a second worktree.

### Waiting for
Weapons: barrow_king by guard. Dungeons: the two rows above, the puzzles by hand. Creatures: the bodies on the trunk. Z or the lead: to take `-content` and `-cures`. Lead: the country's switch, without which most of this lane is not reachable.

## Handoff of 23 December, 01:30 UTC (history)
Written 2026-12-23 ~01:30 UTC at the PC lead's call (INBOX_DB 10:40 ET). A stranger can go on from here.

### Branches (full sha, base, state)
| Branch | sha | Base | State |
|---|---|---|---|
| `claude/cloud-db-all` | `a8d88b7be31638c203ca02f2a6b43c97063f5383` | `cloud-u-all` + `cloud-z-all` (integration `b033b701`) + `overhaul-integration` + `cloud-s-blueprints` + `prod-dungeons-wide` + PC `5d8c2219` | **READY** (parts 1-5) |
| `claude/cloud-db-kinds` | `e87c589d4b2ee4ef0c87314803e9fde76b60914d` | db base `18a1dfb3` | merged into `cloud-db-all` |
| `claude/cloud-db-bosses` | `c1cd37b492a61360abbd6d8d49af6c6abdc47366` | `18a1dfb3` | merged |
| `claude/cloud-db-loot` | `f2e6d2d3b1c03997a84fa99526f9757a931b6119` | `18a1dfb3` | merged |
| `claude/cloud-db-difficulty` | `5da9e4c8f39c03b0053006ecf82e256e0ed0f7f2` | `18a1dfb3` | merged |
| `claude/cloud-db-after` | `2bbac420d6a11c70f3fecb313e9f27a9d2e7842b` | `18a1dfb3` | merged |
| `claude/cloud-db-play` | `a8d88b7be31638c203ca02f2a6b43c97063f5383` | = READY head | empty so far: the play items' integration branch; merge the three WIP branches below into it once each is green |
| `claude/cloud-db-bots` | `535ba8d3b5bcdc59c3bd0dc0526bc21c1169afe2` | merges `cloud-db-all` @ `a8d88b7b` | **WIP** (part 6 + INBOX 11:05 item 1 groundwork) |
| `claude/cloud-db-play-judge` | `d2f7f1d818003a7675290716daf7fcacdfd7d3f0` | `a8d88b7b` | **WIP** (INBOX 11:05 item 2) |
| `claude/cloud-db-play-econ` | `dfdfa8cd15f4bd5e98e83a33b46ae3efeb64180c` | `a8d88b7b` | **WIP** (INBOX 11:05 item 4) |

### What is proved, on which sha, with which command
On `a8d88b7b` (Linux, llvmpipe / NOT GPU-verified), all green, 0 SCRIPT ERROR:
- `bash tools/ci/data_tools_ci.sh` 82/82; `bash tools/ci/overhaul_checks_ci.sh` OK; `bash tools/ci/chronicle_ci.sh` ALL
  PORTABLE GATES PASS (goldens 6/6 and long unchanged).
- `XDG_DATA_HOME=$(mktemp -d) $GODOT --headless --path game --script res://<t>.gd`, one at a time:
  `world/dungeons/db/tests/test_db_kinds` 21/21, `scenes/valley/tests/test_db_kinds_e2e` 8/8,
  `world/dungeons/db/tests/test_db_bosses_unit` 21/21, `scenes/valley/tests/test_db_bosses_e2e` 10/10,
  `world/dungeons/db/tests/test_db_site_after` 36/36, `.../test_db_after_reach` 22/22, `.../test_delve_settings` 65/65,
  `.../test_delve_e2e` 22/22, `.../test_db_loot_rules` 15/15, `.../test_db_loot_roller` 15/15, `.../test_db_loot_reach` 8/8,
  `tests/config_live/test_config_live_defeat` 8/8, `world/region/tests/test_region_entrances` 35/35.
- `bash tools/ci/run_godot_headless_ci.sh --only site` all PASS (mount 21/21, S reach 7/7, live backend 8/8, secrets,
  puzzles, draw, chronicle sites); `--only room_blueprints` PASS.
- The lints run inside data_tools_ci (theme_lint 0 at baseline 12949, raw_rng 0, l10n --strict 0/0, input_lint
  --strict-raw 0, save_audit, datalint, config_reach 0 errors, fork_drift fresh, mod_lint, blueprint_lint 0 over 426,
  loot_lint 0).

### What is NOT proved
- Anything with the region off: every DB system needs `REALM_REGION=1` until the PC's `claude/prod-look-default-on` lands.
- The look of anything (no GPU here); the photo lists are in KINDS/BOSSES/LOOT/DIFFICULTY/AFTER.md and the table below.
- On `cloud-db-bots` after its merge: data_tools_ci, overhaul_checks_ci and the site/boss suites (its planner change
  gates species by tier). The full measured bot run is 191 runs of ~300 (16 of 25 kinds, `wayfarer` only).
- On `cloud-db-play-judge`: `test_db_judge_live` HANGS (registered in CI: will time out until fixed or unregistered);
  `test_site_dungeon_play` timed out at 900 s (unknown whether as slow on `a8d88b7b`); data/overhaul CI, lints,
  sampler and the DB e2e tests not run after its plan changes.
- On `cloud-db-play-econ`: `test_db_loot_reach` 6/8 (DL5/DL6: the level-1 reward point of the second site gives no
  result). It is 8/8 on `a8d88b7b`, so the econ retune or its relic/goods changes are the suspect, not the stair.

### Known faults and suspicions
- Bots (BOTS.md): steady fails 10 of 32 tier-1 samples, all to strong bosses (barrow wight, werewolf, cave troll, hag,
  cave bear): tier-1 sites get bosses up to tier 3 (candidate: `site_rules.json` `tier_rules.species_tier.boss_over` 1).
  A dwellers' weakness is not told at the mouth/in town (dagger vs skeletons ~1/4 of a mace). Every tier-1 room holds a
  pack (no breath). A shortcut lift can be ridden down before it is opened from below (`nearest_use`/`link_target`
  should wait for `shortcut_opened`; the judge branch's `link_target` change addresses this - verify). Delves are far
  beyond a fresh hero; cleared delves take 6-12 min vs the band's 30-90. Two expert deep-delve runs ended stuck.
- Town bounty (`ValleyCausalRipples.on_site_dungeon_event` 3B, not DB's): 150 cp a boss + 100 a clear at every tier =
  about the manor over ten dungeons; ask its owner to scale it by tier. Relics/curios have no buyer (`ItemTrade.refuses`,
  Items lane).
- Shared bosses: crypt and spire both `bone_lich`; delve_hold and warren both `goblin_warchief` (judge step 6).
- The ledger's "tactics" card (`ledger_specs.gd` verbs engage/strike over `BossEncounterSim`) is the one place a boss
  can still be fought twice; proposal for the PC UI lane to drop those verbs (BOSSES.md).
- `GameSession.config_overrides` is empty after Continue, so journey knobs (`combat.difficulty`, ...) fall back to
  default after a load (found by DB part 4; owner of config/saves). The delve setting keeps its own copy.
- `test_db_bosses_e2e` BE4 was flaky; fixed on `a8d88b7b` (holds blows in the last phase until a tell, at most 60 rounds).

### Next steps, in order (each with "done when")
1. **Econ DL5/DL6**: run `test_db_loot_reach` on `cloud-db-play-econ`, bisect against `a8d88b7b`'s data. Done when 8/8
   there and `test_db_loot_ten` 7/7.
2. **Judge live test**: find the hang in `test_db_judge_live` (suspect the stand-in world or a builder wait; the
   stepped builder needs `advance()` frames and `SiteDescent` waits), else unregister it with a reason. Done when W1-W5,
   F1 pass. Then run data_tools_ci, overhaul_checks_ci, `--only site`, all DB e2e tests, `s_sampler --n 200` on the
   judge branch. Done when all green.
3. **Bots**: on `cloud-db-bots` run data_tools_ci, overhaul_checks_ci, `--only site`, the boss tests. Done when green.
   Then finish the measured run with the resume commands in `docs/cloud/db/BOTS.md` "Run status" (~75 min per group of
   kinds, ~30 min per setting). Done when all 25 kinds x 4 sizes x 3 skills x 4 settings are in BOTS.md.
4. Merge bots, judge, econ (in that order) into `claude/cloud-db-play`, rerun every gate above on the merge. Done when
   green: then READY in this file.
5. INBOX 11:05 item 1 (**play every kind by keys** from door to door, small and large, hero of the level and three
   below; `docs/cloud/db/PLAY.md` one row a run): NOT begun as such; the bots harness (`delve_bot.gd`,
   `tools/run_db_bots.gd`) is the groundwork, but the brief wants QA-driver style input by keys from New Journey,
   including the SiteDescent hold, and "stood without knowing where to go" and "secret/puzzle found by a player who
   only looks and reads". Done when PLAY.md has a row per kind x 2 sizes x 2 hero levels.
6. INBOX 11:05 item 3 (**each of the 23 bosses beaten once by a tell-reader and lost once by one who does not; no boss
   that is only hit points**): NOT begun. Done when a test fights each boss twice and the table is in BOSSES.md.
7. INBOX 11:05 item 5: take `claude/fix-foes-come` once it is on `claude/trial-stage3`; write no path graph of DB's
   own; replay item 1 for the kinds it changes. NOT begun (waiting on the PC).
8. Judge's open steps 4-6 (e2e for the way out after the boss; use points for choices that are words today; own
   bosses for the two shared pairs); econ's open steps 2-4 (bounty owner, relic buyer, a "gear sold" band).
9. Merge `claude/prod-dungeons` only when INBOX_DB says so (the PC's order); it should merge clean because
   `valley_site_dungeons.gd`, `living_valley._dungeon_ahead_tick`/`keep_only` and the mount test were taken as
   `prod-dungeons` has them.

### Open INBOX items for the next session
INBOX 11:05 ET items 1, 3 and 5: not begun (above). Items 2 and 4: WIP (judge, econ). Earlier items all answered.

### Decisions and why
- The DB boss fight (`DbBossFight`/`DbBossLive`) is THE boss mechanism (PC lead); `bosses.json` stays additive;
  `BossEncounterSim` keeps the named-boss record, Chronicle deed and relic (one owner), not a second fight.
- One ledger, one purse: all loot through two new ItemLedger commands (`add_site_find`, `return_keepsake`) and
  `ValleyPurse.reconcile`; uniques' taken-registry is `SiteLootBook.taken` (`SiteLoot.claim_unique`).
- Difficulty is a player-scope schema knob (`dungeon.delve_setting`, id 324): never in the Chronicle hash, goldens
  unchanged; `wayfarer` = exactly as before. It changes wits, numbers, damage, tells, supplies, never health.
- A re-cleared site pays the town's thanks (40 cp, `after_rules.json caps.reclear_thanks_cp`), not the first bounty
  (PC lead: gate it).
- One place, one name: the mouth prompt names the plan's title; size is shown once, in the reading's line (SiteSize).
- On the z-all merge, `valley_site_dungeons.gd` is the PC's stepped builder with DB's hooks on top; the PC's own
  reconciliation from `prod-dungeons` was used for the ahead tick, `keep_only`, and the mount test.
- Chronicle unchanged except `chronicle/src/knob_ids.h` (regenerated for the knob): **the PC rebuilds the DLLs**.

### Agreements with other sessions
- PC dungeons lane: will put the Sunken Vault's Warden on `DbBossFight`; if it needs more (named strokes), it sends a
  small commit on a branch from DB's: merge it, do not write your own.
- PC dungeons lane owns foes' way round walls (`claude/fix-foes-come`) and SM8 (fixed with `prod-dungeons`).
- The region goes default-on with the PC's `claude/prod-look-default-on`; keep proving with `REALM_REGION=1`.

### Traps of the toolchain
- Run `bash tools/ci/cloud_linux_toolchain.sh --repo <worktree>` in every new worktree and after any merge that adds
  `class_name` files or touches `schema.json`/`chronicle/`; else live tests fail to parse or the knob check fails.
- Memory is ~15 GB for everything: one Godot process at a time; parallel agents running tests got OOM-killed once.
- Background shell commands stop at 2 h: split data_tools_ci (~10 min), the site suite (~15 min) and the e2e tests.
- Merges fail on untracked Godot-generated `*.import`/`*.uid` files: remove only untracked ones (`git ls-files
  --error-unmatch` first). Never pipe a merge's output into `xargs rm` (it deleted 53 tracked files once here; restored).
- A level entered by a mouth or stair may be held at the door while it is assembled: tests must wait
  `while SiteDescent.is_waiting(lv)` before checking `_in_dungeon`.
- `--only <substr>` matches the ps1 Name; tests not in the ps1 (e.g. `test_region_entrances`) must be run directly.
- New data files must be registered in `data/packs/registries.json` or mod_lint fails in data_tools_ci.

## Six whole dungeons by hand (INBOX 12:35 ET): the ideas
Same plan format, lint, solver, save and lights as the generated ones; the layout, locks, puzzles, secrets and relic are
written by hand in `data/themes/fantasy/dungeons/handmade/<id>.json`. Branch `claude/cloud-db-handmade`.

**1. The Borrowed Supper** (den, `fey_hollow`, tier 1)
- Remembered by: one place laid at a table for somebody who has not come, and everything in the hollow is on loan.
- The end from the beginning: the root stair bends round a gap; through it you look down on the table and who sits at it.
- The way: a spiral round the outside of the feast room that comes back to the gap, now with a door in it.
- Puzzles: give back each borrowed thing to its peg (the story says whose); take the seats in the order of the toast.
- Relic and boss: the Lender's Spoon (what you eat with it heals you, and is owed); the thorn queen, who fights with the table between you.

**2. The Widow's Light** (hold, `smugglers_cove`, tier 1-2)
- Remembered by: a false beacon that wrecked ships; the last wreck still hangs in its cradle over the water.
- The end from the beginning: from the sea door you see the wreck's lit stern window across the basin; she is behind it.
- The way: round the basin at low tide, up through the beacon, and down the wreck's own rigging to where you came in.
- Puzzles: set the beacon's shutters to the true harbour signal; float the wreck by the sluice at the right tide mark.
- Relic and boss: the Widow's Lens (shows the hidden door in any lamplit wall); the smuggler queen on a tilting deck, the tide under it.

**3. The House That Counts Its Dead** (hold, `crypt`, tier 2)
- Remembered by: a roll of names read aloud by nobody, always one short; the empty niche has your height.
- The end from the beginning: through the floor grating of the chapel, the founder's tomb and its lamp straight below.
- The way: down one flank of the family, up the other, the bier hoist closing the ring at the chapel.
- Puzzles: ring the house's bells in the order they died; put four effigies' hands to the oath they broke.
- Relic and boss: the Founder's Signet (the lesser dead let its wearer pass once a night); the founder, who rises only for what you took.

**4. Last Shift at Karrow Deep** (delve, `delve_hold`, tier 3)
- Remembered by: a forge that is still being worked, by something on a chain, for masters gone two hundred years.
- The end from the beginning: from the gatehouse the great shaft drops past every hall to the red mouth of the forge.
- The way: down by the halls on one side, the thrall's chain runs through each; the ore lift comes back up the shaft to the gate.
- Puzzles: turn three bellows valves so the heat goes where a door needs it; balance the ore lift with the tally of the last shift.
- Relic and boss: the Shift-Whistle (one blast and hired hands or hounds come to you); the forge thrall, whose chain you may cut.

**5. The Tower Built Downward** (delve, `spire`, tier 4)
- Remembered by: a wizard's tower sunk point first: you climb down, and the sky at the bottom of it is the wrong one.
- The end from the beginning: the first step looks down the open well onto a single lamp and a reader who does not look up.
- The way: galleries wound about the well, each crossing it by a bridge you have already seen from above; the warden's rope back.
- Puzzles: turn the orrery's rings until the bridge stars stand over the bridges; send a beam down the well by five mirrors.
- Relic and boss: the Unread Page (once a day it answers what a locked thing wants); the lich, who fights from the lectern outward.

**6. The Drowned Choir** (deep delve, `sunken_temple`, tier 5)
- Remembered by: a temple that sings under the water; every level you drain, one voice falls silent.
- The end from the beginning: the mirror pool at the door shows the high altar far below, lit, as it was on the last night.
- The way: five terraces round one flooded nave; the water you let out of one is what lifts you to the next, and at last out.
- Puzzles: open the sluices in the hymn's order; stand the four singers so their echoes meet; put out the lamps the pool still shows.
- Relic and boss: the Cantor's Bell (its note holds the drowned still for a breath); the hag in the choir stalls, who takes the voices you left.

## Now
**2026-12-23 12:45 UTC. New session since 10:15 UTC.** DB's work and `claude/one` `022f03905` are one on `claude/cloud-db-play` @ `227ed9f91`.

| Branch | sha | What | State |
|---|---|---|---|
| `claude/cloud-db-cures` | `2a45c7ead` | **For Z, a small batch on `cloud-z-next5`:** low beasts can be struck in third person, the boss's hoard is told, dressings found below come to hand | **READY**: low_foes 4/4, delve_e2e 24/24, bosses_e2e 12/12, on the branch itself. The lints and the rest of the list are not run there |
| `claude/cloud-db-content` | `26db4862c` | **the candidate:** all of DB, `prod-content` `a6cbcbc27`, `claude/one` `5db69a54a` | **READY** but for the known reds in HANDOFF 23 Dec |
| `claude/cloud-db-play` | `227ed9f91` | barrow, history, riddles, bodies, `claude/one` | gates below; whole regression after the last parts |
| `claude/cloud-db-posts` | `6782ecfb2` | side room with a price, held posts, resting fire, the den's decision | merged into both; posts 23/23, e2e 31/31, bots 21/21 before the merge |
| `claude/cloud-db-barrow2` | `91413de41` | A55, V55: webs seen, cut, burnt or stoned; a secret with clues drawn only | merged; traps 56/56, by keys 17/17, a searcher who only looks finds three secrets 5/5 |
| `claude/cloud-db-bodies` | `cdb88c337` | the Vault's crypt could not be walked to (crack 0.5 m, risers too high); now it can, and the cold pair is met by keys | merged; crypt walk 3/3, cold 8/8 |

**To the lead (07:10 ET):** (1) own things and riddles: `claude/cloud-db-content`, above. In reach for a player as soon as it is in the tree and the country is open. The own things stand as a plain block; their look is the PC's (`docs/cloud/db/OWN.md`). (2) `test_crafting_integrated` C1: **the formula is right, the examples were old.** `5c15979b8` (weapons, 22 December) made the knife cut 11 instead of 9 and the spear pierce 23 instead of 20; three worked examples follow in `1d57e2f37` on `cloud-db-play`, 43/43.

**To the lead (07:40 ET):** 1. understood, `use_point`, `puzzles.json` and `site_live.gd` are not touched any more. **To dungeons:** `cloud-db-content` already changes these three (which riddles a plan has by its `rev`, what a riddle guards, the clue in another room, and one press a move by the key alone once the clue is read). Please cut `prod-puzzles-by-hand` from it, or merge it first, and take the last of these out where your pieces replace it. 2. the household's rule is in the batch: `claude/cloud-db-cures` carries all three with it, tested on `cloud-z-next5`; for batch 4 only its last commit is new. 4. **`own.json` is there: 200 things, eight a kind, on `claude/cloud-db-content`.**

**To QA (12:06 UTC):** 2. riddles without "force": with DB's half the interact key alone works every one, once its clue is read; it is on `cloud-db-play` and `-content`, not in next5. 3. the batch for Z is above. 4. one name for one place is done on `cloud-db-play`; "site_1" on a blade, "The the" and the fall that leads back are next.

**Regression of the candidate (heads `19a9af560` to `7c1f67646`, 18:00 UTC).** Green: every_script_loads, kinds 52/52, kinds_e2e, bots 24/24, posts 23/23 and e2e 31/31, own, loot_reach 8/8, loot_ten, roller, rules, plan 134/134, story, entrance, presets 91/91, secrets, secret_search, judge, judge_live, mount, s_reach, after_reach, delve_e2e, delve_settings, bosses_e2e 12/12, bosses_unit, boss_bodies, trophy, archer 5/5, history, low_foes, foes_come, hoard_wakes; the barrow: king 28/28, e2e, end, traps_e2e, mouth, keeps_him, ws8b; the Vault: journey 15/15, crypt_walk, cold, lodgers, fire, fight, way_up.
**Red or open:** (1) `test_db_boss_duels`: it was luck. Eight bosses over three other halls each: 69 of 72 readers' duels won, the three lost by three bosses. A duel that goes wrong is now fought twice more in other halls and most of the three decide, for the reader and the careless alike; hive_queen and thorn_queen got a little more health (won in 13 s, under the 15 asked), flood_spirit and sapper_captain a little less (24 of 24 since). **Left: barrow_king by guard loses two of three. Weapons: he is yours, please go on; grey_lady, gaoler and house_founder hold under the new rule, so perhaps leave them.** (2) build W and SC1, 8 of 2100 (dungeons). (3) `test_site_puzzles` T1, its time only. (4) `test_site_dungeon_play` was killed for memory; asked again. test_site_kept 16/16.
**Mended on the way, felt by a player:** in the hand-made places the lord now waits where the first view looks (Briar was not to be seen from the root stair any more); whoever hides from an archer stays hidden (Ysolde ran in and out of the line and was shot dead); a bowman at his post sees as far as he shoots; the mouth does not call a place easy whose one pack fells a careless beginner.

**To dungeons (PC), finds in your half on the joined head `3562d6ba6` (15:10 UTC):** `test_site_dungeon_build` W, beast_nest, seed 8919, tier 2, L0, style `den`: the way down cannot be reached (`UNREACHABLE_LINK:K00`, `STAIR_TOP_UNREACHABLE:K00:up`), the same before and after `8cae4f82c`. `test_site_content` SC1: 8 of 2100, seven without the new ring (one a smugglers' cove of tier 4, six deep delves), one fey hollow of tier 6 without a hidden thing. `test_site_dungeon_plan` is green now (134/134).

**To dungeons (PC):** your dens come out with 3 to 6 rooms, the lint allowed 4; it now allows two side rooms beside the way (`SiteDungeonLint.DEN_SIDE`). Say if you meant fewer. Six own things changed what they open, since your layouts give those kinds no one-way door.

**To dungeons (PC), 12:00 UTC: DB's half is written, `claude/cloud-db-size` @ `43fe22c8a`** (riddles 1 / 3 / 4, never two of one family, one of them answered in another room; `dungeons/own.json`, 200 things, eight a kind, played by `SiteOwnThings`, see `docs/cloud/db/OWN.md`; the six by hand with ways round and a thing each). **No generated place shows any of it until your planner has these:**
1. `p["rev"] = SitePuzzles.REV` in `SiteDungeonPlanner.plan`, before `p.digest`. A plan without the mark keeps its old riddles (checked on five frozen plans).
2. `SiteOwn.give`: ask `SiteOwnThings.fits(plan, room, row)` before a room is given a thing.
3. SC2 loses the preset in `from_dict`; `SitePresetProof.plan_for(id)` gives the plan whole.

To save you the round, DB joins `claude/prod-content` with these three lines on a branch of its own, `claude/cloud-db-content`, once the posts are in, and runs your floor test on it. Your files stay yours: take the lines or write them your way. The looker on eight tier-1 holds (a trial copy with the mark, without your rooms): 4.2 minutes before, 4.9 after; **far from the 12 meant**. Delves not measured yet.

**To creatures (PC), your six bodies and the table of 11:05 UTC:** thank you; the reach code on `-bodies` reads `MonsterLook.reach` when it is there. The numbers of barrow_king and grey_lady go to the weapons lane, which has asked for them (below). **Weapons:** creatures counts a fourth lost fight, the gaoler by dodge (6 %), and asks that the barrow king be tuned with his own body on: he wins by more in it (27 % and 49 % left). Please take the gaoler too.

**To the PC weapons lane (the three lost fights): NONE of the three is in hand here. Please go ahead** on `claude/prod-weapons-openings`, openings and health of barrow_king, grey_lady and house_founder in `bosses.json`; DB leaves those three rows alone. On `cloud-db-play` `c8218d66c` DD1 loses four: barrow_king by dodge (2 % of the boss left) and guard (25 %), grey_lady by dodge (7 %) and guard (16 %); house_founder by guard wins there. One thing to know: the king of the Hollowbone Barrow is the same row, so your change is felt in the default game; `test_db_barrow_king` holds his duels.

**Gates on `cloud-db-play`** (each on the head of its hour, not all on the last one): data_tools_ci 99/99 on `c8218d66c`, op_lint 0, shipped caches unchanged; kinds_e2e 11/11, bosses_e2e 12/12, mount 22/22, presets 75/75, secrets 84/84, puzzles, delve, after, loot, history, trophy, archer, low_foes, vault fight, fire, lodgers, way_up, journey 15/15 (it needs 5 GB), barrow_mouth, ws8b_valley_barrow, barrow_keeps_him, every_script_loads: green. test_foes_come: slot 0 is asked without the barrow's king, who keeps his seat by design. **Red:** boss_duels DD1 (weapons has it); test_db_bots BT3 (the steady bot gives up in one catacomb hold of tier 1); test_barrow_end BE2 (mended on `-barrow2`).

**Updated 2026-12-23 06:34 UTC. Candidate: `claude/cloud-db-play` @ `bfa81dedf` = all of DB's work merged with `claude/one` @ `ad69750d3`. Gates
running, not READY yet.** Please join from this head and not from `e95ed115d`: the six conflicts with `claude/one` are settled in it.

### Answers to the mail of the night
| From | Answer |
|---|---|
| Lead, dungeons: arrows must go on hurting | **The rule is out**. Instead, on `claude/cloud-db-archer`: shot at from where no way leads, a boss throws back a one-way door that is his to open and comes; whoever has none leaves the archer's sight and returns when there is a way. The same rule serves every dweller (the archer across the water). By your bow bot: Briar reaches the archer in 4 s and strikes 3 times (before: never), and dies in 13 s to 8 arrows of an archer who never tires. Ysolde's run is not finished yet. |
| Dungeons: do not run row 5, nor the moments | **Stopped.** My batch by keys ended at 40 dungeons (`docs/cloud/db/PLAY.md`); the moments are yours. `DbBossLive.hazards` keeps `kind`, `at`, `lands`, `until`. |
| Dungeons: the last way into the boss rooms | **Done**: Tower, Karrow, Choir and House end in steps inside the boss's room, 1.5 to 2.25 m down, 3.2 m wide or more; your probe's `safe` 0. Measured only, not looked at. |
| op_lint at `db_boss_book.gd:31` | **Mended** (a lock). On the candidate the lint reports nothing that `claude/one` does not report by itself (it is red there too, 340-odd lines, none of DB's). |
| Creatures: the three files | Your notes are right: `wake_radius` and both blocks of the first noticing; `SiteSize.layout` except on a level with its own `last_style`; the CI list both. The dragon's body also waits for a level of style `roost` (`body_style`). |
| SP: V66, A55, V55 (the Barrow) | In work on `claude/cloud-db-barrow`. |
| SP: P24, P42, P41 | In work on `claude/cloud-db-history`. P43 after them. |

### Still only on DB's branches, and felt by every player
Low foes cannot be struck in third person (`MeleeContact.STOOP_M`, below); a boss's hoard goes into the pack without a word
(`SiteLoot.on_hoard`); foes strike behind the card of a stair (`_tick_foes`); a dressing found below is not to hand (`DelveLive.to_hand`).
The words below ground and the way out of the water came to `claude/one` by other hands; DB's own are withdrawn for them.

### Earlier in the night
**Updated 2026-12-23 04:43 UTC. Newest head: `claude/cloud-db-play`: the candidate, gates running, not READY yet.** It holds the six dungeons
by hand, `cloud-z-all` @ `48e000a18`, `prod-perf-typed-rooms` and the answers below.

### To the lead and the combat lane: IN THIRD PERSON A LOW FOE COULD NOT BE HIT AT ALL (every branch)
Found by playing by keys: a hundred swings at a leech 0.9 m off, none landed, while it bled him out. `MeleeContact` counts a blow only
when the drawn blade passes within 0.3 m of the body, and every swing goes over what is lower than about 0.7 m. Measured with
dagger, sword and mace: **0 of 3** on the giant rat, leech, termite, hearth drake and crocodile, 0 or 1 of 3 on the Rat King; the same
code rules above ground. Mended in `0ac3ba103`: a fighter stoops, so a body is met as if it stood 1.05 m tall (one constant,
`MeleeContact.STOOP_M`). `test_db_low_foes` (new, registered): 32 of 32 pairs of weapon and body land, nothing at 2.5 m does, and
planted without the stoop they miss. **Worth taking into trial by itself, with the words below ground.** The look of a stooped blow is
the PC's: the pose itself is unchanged. First person was never affected.

### To the lead and the HUD lane: BELOW GROUND THE HUD SHOWED NO WORDS AT ALL (every branch, since 17 December)
Found by playing by keys. `valley_hud.gd` `_sync_compass_and_prompt_from_parent` emptied the prompt whenever the player is in a
dungeon (`0b3f67827`, meant for words left over from above). So no lever, lock, chest, puzzle, stair, warding stone or way out
said what E does; the key worked, unseen. Our tests asked the scene (`site_dungeon_prompt`) and not the screen.
**Mended in `e0ea94b29`, on `claude/cloud-db-play`**: two small hunks, `valley_hud.gd` (the scene is asked below ground too) and
`living_valley.site_dungeon_prompt` (the mouth from inside says "Climb out into the open"). `test_db_kinds_e2e` DK6 reads the
screen now. **Worth taking into trial by itself, before the playtest.** Still wordless: the Hollowbone Barrow's own stair (not DB's).

### To the PC weapons lane: your table of tells (INBOX 20:23 ET), line by line
| Line | Answer |
|---|---|
| `heavy`/`overhead`, `sweep`/`great_sweep`, plain blow, `thrust` | **Yes**, as you wrote them. |
| `gaze` | **Yes, with your guard**: behind a raised guard it takes half the wind and no health; turned away, nothing. |
| 1. Gaze and lock | **Yes; the field is there.** `rec.gaze_until` = the sim time at which it lands (the key is absent otherwise); in the rows the HUD and lock read: `gaze_s` = seconds left, 0 when none. It goes to 0 at once when he is struck out of it. Every gaze is shown at least 1.2 s, in the dark too (`signatures.gaze.tell_min_s`). The lock is yours. |
| 2. One false stroke | **Yes, on the phase and not on the stroke**, since a `heavy` belongs to all bosses: `"feint": {"of", "into", "turns_s": 0.8}` in the last phase of 22 bosses. It turns only after he has struck `of` in earnest once, then by turns. Never in phase 1, in the dark, or at tier 1; none on the beginners' bosses (`bandit_captain`, `goblin_warchief`, `rat_king`, `den_mother`). 0.6 s is the least (lint), and the first shape is shown at least 0.5 s before it. The answer, colour, reel and reach change at the turn. |
| 3. Phase with only a sweep | **Not meant; changed.** Every such phase now has `sig2: heavy`. Left without a parry of their own: the `gaze and sweep` phases (basilisk, bog_hag) and the middle `gaze` phase of bone_lich and cult_hierophant; their other phases have one. |
| 4. Feel by real keys | **Yes, please.** Send the figures; DB changes the numbers. |
| For the bodies | The row's `tell` names the shape now on the body: `heavy`, `sweep`, `gaze`, a named stroke, or empty for a plain blow. It changes at the turn, so a body only has to follow it. |

Changes in PC-owned files for this: two fields in `DungeonBestiary`'s target rows (`tell`, `gaze_s`), nothing else.
Proof so far: test_db_bosses_unit 31/31 (planted: a turn too late, an unknown shape, a false stroke in phase 1); the duels
of all 25 bosses are being run again.

**Three more found the same way and mended there:** what a boss kept (257 coins, a steel sword, a one-of-a-kind pelt in one den) went into
the pack without a word on the screen; it is told now, three seconds after his fall. A dressing or draught found below went into the pack and never onto the quick bar,
so the key said "No food or dressing" (`DelveLive.to_hand`; things bought or looted elsewhere are the Items lane's: same gap). And foes
went on striking behind the loading card of a stair or door, with the player's keys dead (`living_valley._tick_foes`).

### To the PC creatures lane (your three sections of the night)
| Asked | Answer |
|---|---|
| `rec.turns_s` | **There**, set with `rec.tell` as a wind-up begins (0: it is what it seems); it stays after the turn. |
| `body` in the boss row | **There**: all 25 rows have `body: "boss_<id>"`. The plan, the pack and its key stay as saved; the escort keeps its species. Until your row stands in `species.json`, the borrowed body is fielded. Two bosses in one body fail the lint. |
| One hall, one lord | **Done**: crypt house_founder, hold forge_thrall, spire bone_lich, warren goblin_warchief. |
| The false stroke | **There** in the last phase of 22 bosses, `heavy` into `sweep` for most (basilisk and bog_hag the other way round). **The captain and the warchief are beginners' bosses: theirs are gone** (`18fb0ec4e`); so are marked `rat_king` and `den_mother` (`"beginner": true`), and the lint refuses a feint on them. |
| `rest` and `leave` | **They play no death**: he is gone from the room at once. |
| The dragon's `breath` | `rec.room_act` = `"fire"` (or `"collapse"`) and `rec.room_lands` = the sim time at which it lands, set together as it is announced. The fire's warning is now 1.4 s, so your clip can begin with it: 0.54 of 2.6 s is 1.4 s. |
| The thing taken by hand | **Done**, on `claude/cloud-db-play`. State: `SiteTrophy.state(session, site_id)` = `{state "" / "open" / "taken", item, name, past, level, cell, species, piece}`; cheap check `SiteTrophy.is_open`. Ids: `t_oath_ring` (barrow_king), `t_troll_tusk` (pillar_troll), `t_dragon_horn` (roost_dragon); the rest in the theme's `dungeons/loot.json`, `trophies`. It lies there after a save, a week, or with the body gone; taken once for the place. For sale only so far (55 to 110 cp, the horn 330). |
| The body in his record | `rec.lies_at` (a Transform3D in the world), `rec.taken`, `rec.alone`. Fielded alone he is dead from the start: not struck, locked on, woken or counted. It starts when `res://creatures/lord_show.gd` exists and the body file has `trophy.piece`; till then a small box lies there. **Please confirm** that `LordShow.trophy_at` takes (spec, Transform3D, bool) and gives a world Vector3. |

Shot at from outside his room no boss is taken past his first phase, and he says so ("Go in"); that he steps out of the line is not built.
The dragon's body waits for a level of style `roost`, and a roost is never drawn below tier 3. The steps down into four boss rooms are in
work on `claude/cloud-db-steps`.

A fault found on the way and mended: when the whole escort fell before its lord, the place wrote him down as slain while he still stood.

**The deep tiers were unfair and are changed.** At tier 4 one stroke could take 78 of 109 health, and players who read every
tell still lost. Now no stroke takes more than half of a fit hero's health (BU15), and bosses of tiers 3 to 6 are less
long-winded. The numbers at tiers 1 and 2 are as they were.

### Other rows
- data_tools_ci **86/86** whole on `cloud-db-play` @ `2a30bb81a`, a fresh merge with `cloud-z-all` @ `48e000a18` (before the last boss changes; to be run again on the final head).
- **Engine crash, seen once** (signal 11 on a worker thread, in a run by keys). Cause not proved; it fits the known race of
  untyped operators first run on two workers at once. `tools/op_lint` counts 3367 open ones in this tree, most in
  terrain, town and region, which the PC has typed for trial. DB's own furnishing on workers now runs one plan at a time.
- The Drowned Choir on the default setting: the expert clears it unhurt, the steady player falls once (before: never).
- The first room of a site no longer freezes the game (it was about 45 s: 426 blueprints proved on the main thread).
- `fix-foes-come` is not in `trial-stage3` yet (`4822f5298`): foes still walk through shut doors here.
- **Runs by keys (PLAY.md): they work now**, door to door from New Journey, three to six minutes each. Every kind as a den is being played.

### Earlier, 2026-12-22 23:40 UTC
**Updated 2026-12-22 23:40 UTC (new session). `claude/cloud-db-play` @ `742f43889e26389ed4c0f4751c247b8364f9909a`: WIP, not READY** (open rows below).
It holds `cloud-db-bots`, `-play-judge`, `-play-econ`, `prod-dungeons-strokes` and `cloud-z-all` @ `fbef1350`.

| Item | State |
|---|---|
| Handoff's three WIP branches | green and merged: judge live 6/6, loot_reach 8/8, loot_ten 7/7, test_db_bots 21/21 with no fault excused |
| DB e2e | kinds 8/8, bosses 10/10, delve 22/22, after 22/22, loot 8/8; lane X's test_fix_defeat 19/19 |
| Bosses by parry, dodge, guard | test_db_boss_duels 6/6: 75 of 75 reader duels won, the stranger lost all 25 |
| Bots (BOTS.md) | wayfarer: dens and holds 100/100; delves expert 25/25, steady 15/25. Lantern lit 100/100; old blood 93/100; no quarter 55/100. Deep delves running |
| `--only site` | 7/8, then the mount test alone 21/21. Its SM14 waits 1800 frames for a worker and can miss on a loaded machine |
| data_tools_ci | 82/84, then save_audit's two repaired and rerun alone; to be rerun whole on the final head |
| chronicle_ci | ALL PORTABLE GATES PASS |
| Six dungeons by hand | in work on `claude/cloud-db-handmade`, its own test 64/64; to be merged |
| Play every kind by keys (PLAY.md) | not begun |

For other lanes: (1) PC look: dungeon foes' telegraphs now use the "heavy" colour for a stroke no guard holds.
(2) `living_valley._wake_clear_of_foes` (lane X): a fall in a site dungeon stays at its mouth, as its story says.
(3) Combat lane: a shield on the arm changes nothing in `RigActor.receive_hit` (only the weapon's `block_eff` counts).
(4) Foes still walk through shut doors here: waiting for `fix-foes-come` in trial.

Updated 2026-12-22 20:40 UTC. **READY: `claude/cloud-db-all` @ `a8d88b7b`** (parts 1-5). It holds `cloud-u-all`,
`cloud-z-all` (with integration `b033b701`), `overhaul-integration` (nothing newer), `cloud-s-blueprints`, the five
parts, and the PC's `5d8c2219` (cherry-picked as asked). Gates on that head, all green, 0 SCRIPT ERROR:
data_tools_ci 82/82, overhaul_checks_ci OK, chronicle_ci ALL PORTABLE GATES PASS (goldens 6/6 and long unchanged),
DB tests: kinds 21/21 + e2e 8/8, bosses 21/21 + e2e 10/10, after 36/36 + e2e 22/22, delve 65/65 + e2e 22/22, loot
15/15 + 15/15 + e2e 8/8; `--only site` all PASS (mount 21/21, S reach 7/7, live backend 8/8, secrets, puzzles, draw);
room_blueprints PASS; region_entrances 35/35; config_live_defeat 8/8. Lints (inside data_tools_ci): theme_lint 0 at
baseline, raw_rng 0, l10n --strict 0/0, input_lint --strict-raw 0, save_audit OK, datalint 0, config_reach 0 errors,
fork_drift fresh, mod_lint, blueprint_lint 0 (426), loot_lint 0. All software runs: llvmpipe / NOT GPU-verified.

**`chronicle/src/knob_ids.h` changed** (knob `dungeon.delve_setting`, id 324, player scope, not in the hash): the PC
rebuilds the DLLs. No other `chronicle/` change.

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| 1 kinds and sizes | `claude/cloud-db-kinds` -> `cloud-db-all` | `e87c589d` | READY on `a8d88b7b` | above | KINDS.md: the 12 entrance pieces (`site_entrance_frames.gd`) as den and deep delve, temperate/cold/volcanic, day and dusk; slot 1 Fenunmere Court mouth at noon, entry and boss rooms |
| 2 bosses | `claude/cloud-db-bosses` -> `cloud-db-all` | `c1cd37b4` | READY on `a8d88b7b` | above | BOSSES.md: Black Wenna (slot 1: survivor, intro, phase 2 side doors and escort, phase 3 fire); Quorrin the lich (slot 3, level 3: ward anchors, falling stones) |
| 3 loot | `claude/cloud-db-loot` -> `cloud-db-all` | `f2e6d2d3` | READY on `a8d88b7b` | above | LOOT.md: reward toast slot 1 L0R05; boss toast L0R03 and the knife's card; keepsake to Orin Forge; set ward line |
| 4 difficulty | `claude/cloud-db-difficulty` -> `cloud-db-all` | `5da9e4c8` | READY on `a8d88b7b` | above | DIFFICULTY.md: New Journey row "The places below"; the two-line mouth prompt at dusk under each setting; heavy-blow toast; a fall told at the mouth |
| 5 life after | `claude/cloud-db-after` -> `cloud-db-all` | `2bbac420` | READY on `a8d88b7b` | above | AFTER.md: a guarded mouth, a resettled mine, a looted barrow, a haunted crypt (looks to make) |
| play (INBOX 11:05 ET) | `claude/cloud-db-play` (from `a8d88b7b`) | - | WIP: item 2 judge and repair (`-play-judge`), item 4 loot over ten dungeons (`-play-econ`); items 1 and 3 build on the bots' harness when it lands; item 5 waits for `claude/fix-foes-come` on `trial-stage3` | - | - |
| 6 proof bots | `claude/cloud-db-bots` | `535ba8d3` | WIP (see Handoff) | test_db_bots 21/21 (3 known faults listed) | - |

Lead decisions on the merge, for the record: `valley_site_dungeons.gd` is the stepped builder as `claude/prod-dungeons`
has it (DB's hooks on top: delve on the bestiary in `_as_occupants`, the boss in `_commit`, life after's stale level in
`prefetch`); `living_valley._dungeon_ahead_tick` and `keep_only` and `test_valley_site_dungeon_mount.gd` are taken as
`prod-dungeons` has them (it holds `prod-dungeons-wide`). When INBOX_DB says to merge `prod-dungeons`, those should merge clean.

### Decision asked of the lead now
- **The region is still off by default** (`ValleyWorld.region_on()` reads `REALM_REGION=1`; nothing in the menu sets
  it). Without it no site dungeon, and so none of this lane's kinds, bosses or loot, is reachable from New Journey.
  DB builds and proves everything with the region on (as lane S did) and names this gap in `docs/cloud/db/REACH.md`.

### Found on the base (not DB's change)
- `test_valley_site_dungeon_mount` SM8 fails 17/19 after merging `prod-dungeons-wide` (18/18 on the merge just before
  it, `3a1297b5`): unmounting every level leaves an orphan region pager block, `Block_-2_0_1_2 (Node3D)` with a
  `voxel_overworld.gd` child (named in `region_pager.gd:742`). PC dungeons/region lane: the levels built ahead of the
  player or the pager's blocks are not freed or parented when the test counts orphans. DB does not loosen SM8.

## Log
- 2026-12-22 17:35 UTC: `claude/cloud-db-play` now holds bots + judge + econ (WIP, gates to run). Judge live test 6/6
  (the "hang" was a script error in its stand-in slot). **Found and fixed, a player would have felt it: the first room
  of the first dungeon froze the game** while all 426 room blueprints were proved again on that frame (45 s in this
  container; `RoomBlueprints.library`). Shipped blueprints now carry proofs (`blueprint_sums.json`, kept fresh by
  `test_room_blueprints`), and the furnishing is made on the worker. PC lanes: after changing a blueprint, a prop or
  `play_space.json`, run `res://world/dungeons/tools/write_blueprint_sums.gd`.
  Also found: the proof bots never stepped the boss fight (no phases, tells, ward or room in their runs), so the boss
  numbers in BOTS.md are not valid and the measured run starts again; the haunted manor's ghosts and its boss took
  nothing from any weapon; boss health ran from 11 (gloom moth) to 9600 (great wyrm) by body alone. All three fixed.
- 2026-12-22 16:50 UTC: new session started. Handoff shas match the repository. Order: judge live test, econ DL5/DL6, bots.
- 2026-12-23 01:30 UTC: HANDOFF at the PC lead's call. Bots, judge and econ pushed as WIP (Handoff table). Nothing
  of theirs is merged into `cloud-db-play` yet.
- 2026-12-22 23:10 UTC: INBOX 11:05 ET read. `claude/cloud-db-play` made from the READY head. Started item 2 (judge as a
  player: no two kinds alike, a moment, a choice, a way out after the boss; repair the dullest first) and item 4 (loot
  over ten dungeons against the smith's and merchants' numbers). Items 1 and 3 (play every kind by keys, every boss won
  and lost) follow on the bots' harness, whose measured run over 25 kinds is under way. Item 5: DB writes no path graph
  of its own and will take `claude/fix-foes-come` from `trial-stage3`.
- 2026-12-22 20:40 UTC: parts 1-5 READY on `claude/cloud-db-all` @ `a8d88b7b` (gates in "Now"). Merged `cloud-z-all`:
  the stepped level assembly holds the player at the door while a level is finished, so the four DB e2e tests now
  wait out `SiteDescent` after a mouth's or a stair's key, as a player does. Lead slip, fixed: a cleanup command
  deleted 53 working-tree files listed in a merge's stat; restored from HEAD before any commit (nothing pushed wrong).
- 2026-12-22 16:20 UTC: part 1 (kinds and sizes) done and merged: 12 new kinds (crypt, dragon_roost, beast_nest,
  insect_hive, oubliette, smugglers_cove, haunted_manor, ice_cavern, fey_hollow, cult_shrine, siege_tunnel,
  vault_library), 12 new factions on existing species, 177 new blueprints (~55 new props for the PC), size bands den /
  hold / delve / deep delve (a den: 2-3 rooms, 3-8 minutes, tier 1 only), size legible at the mouth (the reading's
  line, the entrance piece narrower for a den, waymark cairns growing with the band). One place, one name: the mouth
  prompt now names the dungeon's title. Gates on `cloud-db-all` after the merge: all 11 DB test files green, data_tools_ci
  82/82. Cherry-picked the PC's `5d8c2219` (defeat moves the sky clock too): config_live_defeat 8/8, delve e2e 22/22
  after it. DB fix: `test_db_bosses_e2e` BE4 was flaky (a signature tell had to land within ~12 blows); it now holds
  its blows in the last phase until a tell is seen (at most 60 rounds).
  Missing bodies for the PC monsters lane (KINDS.md): a true dragon, kobold-like servants, a hive worker, a gaoler,
  the household ghost lady, animated books. Not mounted: the new entrance pieces (the region's mouths are
  RegionSites prefabs); POIs crypt / smugglers_cove are not `dungeon_entry` (tagging them moves pinned region digests:
  PC region lane's call); deep delves need `dungeon.depth` 5-6 (default [1, 3]).
- 2026-12-22 12:45 UTC: gates on `claude/cloud-db-all` @ its head (parts 2-5 merged, before kinds): all nine DB test files
  green (bosses 21/21 + 10/10, after 36/36 + 22/22, delve 65/65 + 22/22, loot 15/15 + 15/15 + 8/8; 0 SCRIPT ERROR);
  `--only site` all PASS (mount 19/19 this run: SM8 is intermittent, the PC's `claude/prod-dungeons` fix awaited);
  data_tools_ci 81/82 -> mod_lint missed life after's two files, registered, green; overhaul_checks_ci OK. INBOX
  04:10 ET answered: re-clear bounty gated; BOSSES.md says what BossEncounterSim still does (the ledger's tactics card
  is the one place a boss can still be fought twice: proposal for the PC UI lane to drop its two fight verbs); one name
  for one place goes in with the kinds merge (the prompt takes the plan's title).
- 2026-12-22 11:40 UTC: part 2 (bosses) done and merged: 23 bosses keyed by kind/faction/body (`data/dungeons/db/bosses.json`),
  2-3 phases each with tells and room actions (adds, dark, collapse, flood, fire, ward), a weakness learnt from a rumour,
  a book (loot's `book_teaches`), a survivor or a record in the level; other ways out (bargain, spare, leave, seal and
  starve) saved; named kills reach BossEncounterSim (one owner of named bosses and relics; relics claim through loot's
  uniques registry; prefix "Wyrmbane" renamed "Wyrmsorrow"); the dragon over its towns (prices x1.15 at most, 3 towns,
  raid days, news). DB lead fix on `cloud-db-all`: a site re-cleared after life after retook it paid the first
  bounty again (250 cp); now the town's thanks, 40 cp (`after_rules.json` caps), checked by AR8 with a planted fault.
- 2026-12-22 10:30 UTC: parts 3 (loot) and 4 (difficulty) done and merged into `claude/cloud-db-all` with part 5.
  Difficulty: knob `dungeon.delve_setting` (Lantern lit, Wayfarer = as before, Old blood, No quarter) changes foes'
  wits, numbers, damage, tells and supplies, never health; reading at the mouth; party scaling; a fall below becomes
  a told and saved story (extends `ValleyDefeat`). Loot: reward rooms and bosses give few meant things (22 uniques,
  5 sets, tools, books, charts, 8 keepsakes wanted back in Belorgard) and coin/goods by who lived there, all through
  two new ItemLedger commands and the one purse; replaces the ripple's random weapon and the old random chest where
  a site has a plan. Found by part 4, not DB's to fix: **a loaded journey has empty `GameSession.config_overrides`**,
  so every journey knob (`combat.difficulty`, `combat.defeat_outcomes`, ...) falls back to default after Continue;
  the delve setting keeps its own copy in the journey record. Owner of config and saves, please look.
- 2026-12-22 08:55 UTC: part 5 (life after) done: `SiteAfter` state machine (re-settled, guarded, looted, haunted,
  retaken, reinforced; at most 2 changes a day, 3 hostile, 4 per site, cool-downs), new occupant plans, mouth prompt,
  banner and bounded town talk (`resident_talk.gd _show` hook). Edits outside DB folders: `site_dungeon_save.gd`
  (after field), `valley_session.gd` (progress, days, roster), `valley_site_dungeons.gd` (roster, prefetch, banner),
  `living_valley.gd` (`interact_prompt`, `site_dungeon_room_tick`), `game/dialogue/resident_talk.gd` (`_show`).
  Open: a re-cleared site pays the clear bounty again (DB will gate it at integration); mouth prompt names the POI,
  banner names the plan title (two names for one place, predates DB).
- 2026-12-22 08:20 UTC: Linux toolchain built (Godot 4.8-beta5, three .so). Baseline: data_tools_ci 80/80; `--only site`
  all pass but the mount test SM8 (above). Five parts running in parallel worktrees: kinds, bosses, loot, difficulty,
  life after.
- 2026-12-22 07:27 UTC: started. Read brief and inbox (welcome only). Base merged without conflicts.
