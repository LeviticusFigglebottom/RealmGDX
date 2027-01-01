# STATUS WE: weather that acts, seasons, horses as goods, poaching, household skills

Base: `origin/claude/one` `ad69750d3`. Headless Linux only; any render is `llvmpipe / NOT GPU-verified`. The toolchain script works here (12 minutes from nothing).

## HANDOFF 1 January 2027, evening of this account (session of 13:55 UTC; it wins over everything below)
Every library and the import were built here from nothing; nothing below needs a new DLL or a bake. New classes, so `--import`.

| Branch | Full sha | Base | State |
|---|---|---|---|
| `claude/cloud-we-stables`: horses in every town | `5f94853e31b72d1249b6c9c7cba69df4a474c7a8` | `cloud-sk-after` 070e4a28fa | **WIP, NOT READY.** It can be played; what is missing is in 2. Page on the branch: `docs/cloud/we/stables.md` |
| `claude/cloud-we-peoples`: seasons of ten peoples | `dccf407fb9feb58539c424f67201d7c2e86aac3f` | `cloud-sk-after` **afa7445b05, which does not compile** | **WIP, proved by nothing.** Table, words, reader, test are written. Page: `docs/cloud/we/peoples_seasons.md` |
| `claude/cloud-we-after` (READY, earlier) | `998b769cae83b78fbc0be8139e12e7a83bff834b` | see below | is in `cloud-sk-after` |

**A trap for everybody on `cloud-sk-after` afa7445b05:** that commit holds conflict marks in `road_choice_panel.gd` and `test_pad_first_hour.gd`; any run that reaches ValleyOrientation is red. Cured in 070e4a28fa.

**1. What ran, `cloud-we-stables`.**
- On 58d90e0dc2 with the journey's file added (the code is that of 5f94853e31; after it only the page, SAVES.md and a CI row changed): `test_we_stables_e2e` 5 of 5, once (by keys: horses stand by the stable's door, one is bought, left in care and led out, one borrowed and given back, F5 and F9).
- While the last small edits were made (lint marks in `town_stables.gd`, a CI row, one word in a test): `test_every_script_loads` 4492 scripts, `test_n_horse_unit` 24 of 24.
- Before those edits: `test_we_stables_unit` 13 of 13 with planted faults.
- Lints: signal_fit, public_lint, l10n_lint, config_lint green. theme_lint has nothing of ours; before our cure it was red in `player_screens_host.gd` and `valley_rumours.gd` too, and voice_lint in `en_ui.json`: others' files.

**2. Half done or red, `cloud-we-stables`.**
- **op_lint is red and I do not know why:** it takes over 100 seconds here and I never saw which file it names. Look at this first.
- `test_we_horse_unit` was 25 of 26 on one line: the word "{stable}" was new to its list. I added it to the list (ValleyMounts fills it); **not run again**.
- `test_n_horse_e2e` has no result: once killed for want of memory, once cut off by my limit of 100 s. Run it alone.
- **It clashes with N's `claude/cloud-n-home`** (ecfc60e39c, WIP), which cures the same two things: where a hungry horse walks, and shoes at any stable. Git finds conflicts in `mounts.json`, `valley_mounts.gd`, `hamlet_book.gd`, `settlement_crowd.gd`. Proposal: a horse's own `home` (where bought, or last left in care) goes first; without one, N's `home_yard` from HomePlace in the place of Harrow's. One row for shoes, not two.
- Not played: the hamlet's mare, a loan that is late, selling, shoeing, walking home to another town's stable, a levy. Not run since my edits: `test_n_horse_market` and its e2e, `test_we_horse_e2e`, `test_valley_mounts`, `test_mount_saved_e2e`, `test_w_stray_far_live`, `test_town_services_gate`, `test_two_cards_a_door`, `test_w_no_money_loop`, `data_tools_ci` whole.
- With the wide country off, the other towns on the valley's ground have no yard.

**3. Half done, `cloud-we-peoples`.** `test_we_peoples_seasons` 1 of 3, once, on the base that does not compile; it says nothing about the work. `test_town_fair` has no result, and **two of its comparisons were changed** (a people's own fair name in place of the shared one): please read them. Never run: test_town_model, test_town_kinds1 to 3, we_settlement_sky, we_sight, town_fair_day, audit11_fixes, `town_life --check`, datalint, mod_lint.
Found: what a people eats, wears and fears by season was missing for all ten, the five of today too.

**4. Next, in order.** (1) op_lint and the suites of 2. (2) Join with N's home. (3) Play what was not played; then READY. (4) `cloud-we-peoples` onto 070e4a28fa or newer, its test, test_town_fair, the never-run list. (5) Pictures of a yard on a card. (6) The lists "Next" of the two sections below.
**Orders not done:** the lead's row of 13:53 UTC (INBOX_WE, "horses in every town"; "seasons of ten peoples"), both as above. Nothing newer.
**At the runners:** nothing asked by this session. The answers to 0101_100418_we-has and 0101_100423_we-fear2 I have not read.
**Never seen:** no frame was drawn of any of it.
**Open to the lead:** nine breeds share one body: does CREATURES give them their own?

## HANDOFF 1 January, afternoon (the session of 09:05 UTC; it wins over everything below)
| Piece | Branch, full sha | Base | State |
|---|---|---|---|
| **all of it in one tree, for SK's join** | `claude/cloud-we-after` `998b769cae83b78fbc0be8139e12e7a83bff834b` | `cloud-sk-after` b2011ff804, which holds all of it up to c0016cbf96; one line is new | **READY, the batch after** |
| (1) no word speaks of a thing he does not have | `claude/cloud-we-has` `6269a6498ea362ac860d9d2399a4ff40a51da7d2` | `cloud-z-p4` 66d7fd8655 | READY, is in the one above. Page `we/has.md` |
| (2) the scenes beside the road and the people of places run from a beast and come back | `claude/cloud-we-fear2` `0a75a422f96b121fc86522105fbe07cf98d241ca` | U's `cloud-u-fear` a799e6a54d and `cloud-z-p4` 66d7fd8655 | READY, is in the one above. Page `we/fear.md`, pictures `we/stay_worker.jpg`, `we/stay_scene.jpg` (the second on the join; llvmpipe, NOT GPU-verified) |
| the camp's smoke behind the loading card | `claude/cloud-we-smoke-look` `4fa26099969e813c8cf2e4a14243ffed4d395f1c` | `cloud-sk-after` 662c16fbd1 | is in the one above |

No `chronicle/`, no DLL, no bake, nothing new in a save. A new class (`StayingFright`), so `--import`.
**Also in it:** QA's barred door out in the country; short lines for the journal (the night 12, the weather's meetings 12, a hanging, a burial, a taken deer); who comes in out of the rain stands in the room and not under the eaves.
**Proved, Linux headless, on `cloud-we-after`:** every script loads, we_has_it 14/14, we_staying_fright 20/20, we_shelter_journey 16/16. **On it before SK's last commits were merged:** we_front_e2e, we_beast_fear_e2e 20/20, wayside_journey, beast_alarm. **On the two branches or the step between:** hungry_night, we_wood_night 12/12 (before the short lines), n_waking e2e and unit, we_poaching_e2e, encounters_journey, encounter_save, poi_setpieces, road_life model and journey, road_killed_wayside, way_meets e2e 23/23 and unit. U's reds in beast_fear_e2e did not come again in three runs on `cloud-we-fear2`.
**Cured on `cloud-we-after` only:** the owner of a stolen horse says again that she wants it back (`horse` ranks before the talk of the theft; GT5 found it, red on `cloud-we-has` too, and older than it): `test_we_horse_e2e` whole and test_talk_menu 48 green.
**Tests whose bound I changed, with the reason in them:** `test_we_front_e2e` FJ4c (looser: see INBOX_SK), `test_hungry_night` HN04 and `test_we_wood_night` WN3 (other words out of hearing of the houses).
**Not proved:** a card (GPU). `data_tools_ci` whole was not run, its lints one by one: on `cloud-we-has` and `cloud-we-fear2` all I ran are green; on the join theme_lint, voice_lint and op_lint are red in files of others (list in INBOX_SK). The place's person (woodcutter) was filmed only until away: the run was ended for want of memory.
**Gate:** requests 0101_100418_we-has and 0101_100423_we-fear2; one red so far, test_we_horse_e2e, cured as said above; not all in at the time of writing.
**Next, in order:** (1) what the gate says. (2) Whoever stands in the other lanes' own scenes (`StandIns`) does not run; `StandIns.lead` does it in one line for whoever wants it. (3) Short lines for the road's ordinary meetings are Y's words.
**Traps:** a film with a window beside two journeys ends for want of memory; run it alone. `bodies` of ValleyMounts holds the horse for sale: ask `his_near`.

## HANDOFF 1 January, 03:10 UTC (this session ends here; it wins over everything below)
| Piece | Branch, full sha | Base | State |
|---|---|---|---|
| **the road between places, by weather and hour** | `claude/cloud-we-between-join` `00af141f8ec7e7bda4f60d9fe3587c8b2ae6055e` | batch 11 70c780f260, with afar 9d59c3c9b8 and daylight 24b1c73a88 | **READY, batch 13** |
| riders meet people; the weather's notices once a day | `claude/cloud-we-p4` `56fd1eed42234d02bfd2a99d2816bf63c1fa2925` | fab4e31a8e | **READY, the one next build; f23d09a00e of it is in `cloud-z-p4` by Z's page**, the last commit is one line of a test (both cures are in the branch above too) |
| **nobody runs from a beast, the road's half** (the lead, 31 December 19:22 ET) | `claude/cloud-we-fear` `f36f2227b3aa30afa83d5b9353323e165ff88dc7` | CREATURES' `prod-creatures-b13` 6e7ac136a0 | **READY, the batch after this build, with or after b13.** Page `we/fear.md` |

No `chronicle/`, no DLL, no bake, no ground moves; new classes, so `--import`. Page `we/between.md`, pictures `we/between.jpg`, `we/between_fire.jpg` (llvmpipe, NOT GPU-verified).
**What this session found:** the saddle's line "Dismount" counted as somebody's words, so nobody was ever set on the road before a rider; a meeting under a tree or off the road wrote down the ground of another spot (CE4); the fire's flame burned unseen inside its own logs, and a waystone stood in the fire; the weather's meetings came before the world's own first one. All cured, each with a row.
**Proved, headless, on the joined branch (each on the newest code that touches it):** `data_tools_ci` 116/116 and every script loads, both on e392a12091 (since then one line of a driver); `test_we_way_meets_e2e` 23/23, unit 19/19, `test_wild_evenings_journey` 20/20 (4a26b9508b); front e2e, front, daylight, open_sky_journey, road_ahead_e2e, signs_quiet (e392a12091). **Before the last touches:** wild_country_encounters 8/8, encounter_save, encounters_journey, toll_takers_strike, we_wood_night, every_card, wayside_journey, config_live_wilds, first_evening, we_horse_e2e. wild_road_party ran on cloud-we-p4 only.
**Once red, not explained:** in the first whole run of the way-meets journey the carter's card did not open after F9 (WJ3); with three programs beside it. Green in the five runs since; the test prints where he stood if it comes again.
**Not proved:** a card (GPU), a sound heard by anybody. The thin-ice fisher is taken out: no ice within 40 m of any road on seeds 3, 7, 11.
**Proved on the fear branch:** on its last sha beast_fear 7/7, beast_fear_e2e 20/20, road_meet, road_breaks, roadside, country_sky, hungry_night, we_wood_night, every script loads. Before its last part (Belorgard's traffic and the country's travellers): road_life_model, road_life_journey, encounters_journey, encounter_save, country_encounters, toll_takers_strike.
**Red there, and red on 6e7ac136a0 without us, run or read:** `test_wild_road_party` RP1 (run on both, the same words); in `data_tools_ci`, of which I saw no end, config_lint (seven new species spawn nowhere by the table), signal_fit, theme_lint and its tests (each names files we did not touch). For CREATURES and whoever joins b13.
**Seen once, by Z, not explained:** open_sky_journey OJ10 on 57b938acb7 (he stood still in the gale); 20 of 20 twice on `cloud-z-p4` c1b8b455dd with our line for OJ8.
**Next, in order:** (1) the scenes beside the road (`WaysideLife`) and the people of places (`PoiPeopleView`) do not run from a beast yet. (2) What GT's runners say: 1231_202250_we-between-b13 has no verdict at all, we-p4 only in part (the suites were run here instead). (3) The picture of the fright on a card.
**Traps:** `git add` of a folder takes some 700 generated `.uid` files with it; it happened to me twice, both cured: name the files. A new `class_name` wants `--import` before the first run. A beast raised in a test needs its ground in first.

**For the lead to decide:** may the ordinary road meetings wait less on ways of about a kilometre (110 s after words, 380 m before a town)? They are Y's numbers. True fords, and a lake that bears: do you want them of WORLDGEN and SLOPES?

## HANDOFF 30 December, evening (20:25 UTC): usage runs out, this session stops; read this one first
| Piece | Branch, full sha | Base | State |
|---|---|---|---|
| **the road between places, by weather and hour** | `claude/cloud-we-between` `4691bbddc5dd910f4d8e6018a618a2a716b860e5` | `cloud-z-b11` 9c3435618a | **WIP, batch 13.** Its last commit is not played |
| the same, joined with batch 11's tip c565be89d5, afar, mud and daylight | `claude/cloud-we-between-join` `77376fded4f838486d2b3aacc8d593aa0c26c496` | the sha above | **WIP, batch 13; go on here.** Its last merge is not played |
| weather one can read from afar | `claude/cloud-we-afar` `9d59c3c9b8a66f0906accef89579771f5880cd57` | `cloud-z-r29` 7a313a310e | READY, batch 12, unchanged |
| the day's length, the light's half | `claude/cloud-we-daylight-next` `24b1c73a88ebba8fd600177bbfaa3882b624c9f0` | the sha above | READY, batch 12, unchanged; the people's half is N's |

Nothing under `chronicle/`, no DLL, no bake, no place, road or ground moves. New classes (`RoadWeather`, `ValleyWayMeets`), so `--import`. Page: `we/between.md` (the measure for the lead stands at its top), picture `we/between.jpg`.

**Proved** (Linux headless):
- the measure: twelve ways by keys, six on foot and six ridden, `tests/we/we_between.gd`.
- `test_we_way_meets_e2e` by keys, F5 and F9, planted: 20 of 20 in one journey on `eca7621fc5` and again on the join `d38618273c`. `test_we_way_meets_unit` 16 of 16 on the last commit too.
- on the join `d38618273c`: `test_we_front_e2e` 18 of 18, `test_we_front` 21 of 21, all 3877 scripts load.
- 17 lints clean on the last commit of `cloud-we-between`; none run on the join.
- neighbours, request 1230_191732_we-between on `624d1026de` (an earlier commit): five green so far (wild_director, wild_evenings, road_quiet, card_first_focus, config_live_wilds); **eleven had no verdict yet at 20:13 UTC**, look into `gate/RES_1230_191732_we-between_*`.

**Not proved:**
- `4691bbddc5` and the last merge in play: a rider's distances (`_farther`, `_ahead`), the 8 s after words, the fire's clear spot (`_clear`). **No ride has met anybody yet.**
- **the fire's flame is not seen in the picture**, cause unknown: `we_way_film.gd` prints now where the fire stands and whether it shows; that run was stopped. The tinker stood in a milestone, `_clear` is meant to cure that.
- thin ice (`sky_ice`) has stood in no run at all: its rule is only written. The lone tree in thunder and the tree in rain stood by trees the test planted; in the film the tree in rain was a real one.
- `data_tools_ci` whole, the core list, a card, a sound heard by anybody.

**Red:** nothing known.

**Next three steps**
1. On the join: `test_we_way_meets_e2e` whole, then `we_between.gd` with `how=horse` for `seed=5 from=2 sky=fog`, `seed=11 from=1 sky=rain`, `seed=11 from=3 sky=night`: a rider must meet somebody on at least two of the three.
2. `we_way_film.gd kinds=sky_fire m=5` under `xvfb-run`, alone on the box: the flame, the room beside the tinker. Then `sky_ice` where a bridge has shore ice, in deep winter; if it never stands, take the row out.
3. Read the runners' rows, `data_tools_ci` whole, then name the join READY for batch 13.

**For the lead to decide:** (a) may the ordinary road meetings (Y's) wait less too? On ways of 0.8 to 1.4 km their holds leave them almost no room; I touched only the weather's own. (b) The wide country has no ford, and no ice that bears: does he want true ones, from WORLDGEN and SLOPES? I made a man whose ford is gone, and one who trusts thin ice. Of seven countries counted, six have one bridge on their roads and one has none, so both are rare.

**Letters:** NATURE's of 14:05 ET is answered in its inbox (what a rider really meets beside the road; nothing of mine in `wayside_life.gd`). None open.

**Traps:** a journey takes 4.5 to 5 GB, two at once and nothing beside them: `op_lint` alone takes 1.7 GB and killed three runs today; a film with a window wants the box alone. `test_we_way_meets_e2e` plays seed 7 because 5 has no bridge in play; `part=mud|fog|spots`, `only=river` and `seed=` run pieces of it. To push the hub fetch only `claude/cloud-hub` by name, then rebase and push, several tries. No scheduled wake-up of mine is set.

**25 Dec 00:15 UTC, new session, started.** Order of 24 Dec 19:12 ET. Working on Z's `cloud-z-batch3` 35f79ece3 (it holds pt3 ec5216f17, WE's ice, PR's hungry night, U's next6). First IL3 (`claude/cloud-we-ice`), beside it the night of the open country (`claude/cloud-we-night`), then the meeting on the road.

**25 Dec 04:15 UTC, new session, started.** The lead's order of 04:06 UTC (shelter, the road in the weather, the hamlets' answer, ten rides). Base: `cloud-z-batch8` 1c814e3ba, WE's night is in it. Branch: `claude/cloud-we-shelter`.

**25 Dec 12:55 UTC, the session of 04:15 ends here.** Two WE sessions ran side by side; all of this one (`cloud-we-join9`, `-seasons`, `-batch10` 61a4936c3) is pushed and inside `claude/cloud-we-join10`, whose session names the one sha for batch 10. 552a1bc80 below is replaced by it.

**25 Dec 15:15 UTC, new session, started; this one carries on.** The lead's order of 15:08 UTC: `cloud-z-batch10` (WE's join10 is in it) with `look-weather` 373164fcdd and `look-land-cap` 7ca677b33f, one sha for Z. Branch: `claude/cloud-we-join11`. If the session of 09:07 is still awake: please start nothing, and write here what is not pushed.

**25 Dec 15:35 UTC.** Joined, runs going, not READY yet. Two faults of look's branch mended in it (a colour in the code, an open operator on a worker). The table on sleet, thaw and mud: `we/underfoot.md`; its point 1 (mud on 35 to 58 of 100 hours) is the lead's to decide.

**25 Dec 20:15 UTC, new session, started; this one carries on.** The lead's decisions of 20:08 UTC. (1) mud later, sleet and thaw by name: `claude/cloud-we-mud`, on batch 10 as named (2671836802) with `cloud-we-underfoot` 759e5e061 in it. (2) the day's length by the season: `claude/cloud-we-daylight`, the list of readers first, `we/daylight.md`. If another WE session is awake: please write it here and start nothing.

**30 Dec 10:30 UTC, new session, started; this one carries on.** The lead's order of 30 December: weather one can read from afar. Branch: `claude/cloud-we-afar`, on `cloud-z-r29` 297a483dfb. If another WE session is awake: please write it here and start nothing.

**30 Dec 17:55 UTC, new session, started; this one carries on.** The lead's order of 17:50 UTC: the road between places by weather and hour. Branch: `claude/cloud-we-between`, on `cloud-z-b11` 9c3435618a. The measure first, then what is built. If another WE session is awake: please push, write its sha here and start nothing.

**31 Dec 18:50 UTC, new session, started; this one carries on.** The lead's letter of 31 December (go on with your own page's next steps): the handoff's three steps. Branch: `claude/cloud-we-between-join`, `cloud-z-b11` 968a66c23a merged in. If another WE session is awake: please push, write its sha here and start nothing.

**31 Dec 20:25 UTC.** For the next build: `claude/cloud-we-p4` f0f183c9e3 (on fab4e31a8e): whoever rides meets people on the road, see INBOX_Z; at the gate. The road between places goes on on `claude/cloud-we-between-join` 259b475ee4 (batch 11's 70c780f260 in it): three rides of three now meet somebody, the fire's flame is seen, the man on thin ice is taken out (no ice within 40 m of any road on seeds 3, 7, 11). Its whole suites run.

## Now (30 Dec)
| Part | Branch, sha | State |
|---|---|---|
| **the road between places, by weather and hour** | `claude/cloud-we-between` (its tip), on `cloud-z-b11` 9c3435618a | **WIP, batch 13; see the handoff at the top.** Nothing under `chronicle/`, no DLL, no bake; new classes, so `--import` |
| **weather one can read from afar** | `claude/cloud-we-afar` `9d59c3c9b8a66f0906accef89579771f5880cd57`, on `cloud-z-r29` 7a313a310e | **READY, batch 12** (nothing under `chronicle/`, no DLL, no bake, nothing saved; new classes, so `--import`). Page `we/afar.md`, picture `we/afar_storm.jpg` (llvmpipe, NOT GPU-verified) |
| **the day's length by the season, the light's half** | `claude/cloud-we-daylight-next` `24b1c73a88ebba8fd600177bbfaa3882b624c9f0`, on the sha above; it holds mud and `cloud-we-daylight` | **READY, batch 12.** The people's half is N's (`we/daylight.md`, list C). No DLL, no bake |

**LEAD, the measure in three lines (30 Dec, 19:20 UTC):** no two minutes with nothing on any of the twelve ways, he passes 6 to 24 people on each; but on foot up to five minutes and a quarter with nothing that asks him for anything, and not one road meeting stood in 12 km. The director's holds (110 s after any word, a town 380 m ahead, 210 s of quiet) leave almost nothing of ways of 0.8 to 1.4 km. The weather's own meetings have shorter ones now, two a day at most; the ordinary ones are as they were. **Do you want those shorter too?** That is Y's pacing, I did not touch it.
**Two things of your order do not exist in the wide country:** a ford (roads cross rivers only on bridges, and in the seven countries counted there was one bridge or none on them), and a lake whose ice bears. I made of them a man whose ford is gone, and a fisher who trusts thin ice. True ones would be WORLDGEN's and SLOPES' ground: do you want them?
**Y, U:** I take the nine rows of `we/between.md` (tree in rain, lone tree in thunder, cart in the mud, river up, bell in the fog, fire off the road, thin ice, and the two who come again by name). Nothing of yours is changed.

**What it is:** harder weather stands on the horizon on the side its wind will blow from, a wide deck with rain or snow under it, comes on and is over him in the hour the sim takes it; the light goes over in 12 s, no switch.
Lands within 1600 m show their own weather, and walking into one that same bank is the front. People with a roof go in 30 to 45 minutes before. `we_land_cap` is gone.
**Proved on the joined tip:** `test_we_front` 21/21, `test_we_front_e2e` 13/13 and 5/5 (part=front, part=lands: two halves, for memory), every script loads, theme, voice, literal, signal_fit, list guard, public, overhaul checks.
**Before the last join and the last touches to the drawing:** `data_tools_ci` 112/112, open sky journey 20/20, country 14/14, roads 21/21, shelter journey 16/16, hamlet sky journey 12/12, wayside 25/25 and 32/32, sight and its journey, settlement sky, open sky 22/22, weather climate 1133, weather lands 24/24, day clock 22/22, living clock 26 and in the valley 11.
**One test changed:** open sky journey OJ7 asked for the old cap; it asks for the new bank, and passes.
**For the PC:** frames of a storm, snow and sand front at 95, 55, 20, 2 minutes before and 12 after (`tests/we/we_front_film.gd`), and what it costs on a card: a front far off covers four tenths of the picture. **Not judged in the game by anybody:** sand, blizzard, dust, lightning, fog.
**For PEOPLE:** Odile Vane, sent to the Flagon by a storm, walks on the spot one metre from her seat (`test_we_front_e2e` FJ4c names her).

**Proved on the day's length (30 Dec, 13:55 UTC):** `test_we_daylight` 11/11, underfoot 16/16, front 21/21 and 13/13, hungry night to its end, winter's and the common day (`w_day_enough` 8/8, 5/5), n_time 13/13, first morning, captive 21/21, day clock 22/22,
first look 15/15, mounts, open sky journey 20/20 and 22/22, country 14/14, sight, every script loads (after the last code but for one test's line). `data_tools_ci` 111 of 112; the last, `audio_synth kit tests`, is cured since and its file is 398 of 398; not run whole again.
**Tests changed, and why:** `test_z_stations_purse` SF1 asks its tuned hours on a day of no season, and a new SF0 asks for one dark on the season's day; open sky journey OJ8 knows sleet by its name; the planted land without hours in `test_place_sounds` loses the sun's hours too (it caught nothing any more).
**Red, not ours:** `test_z_stations_purse` SA3: the watch pays for `hungry_night`, which the road's data never writes (N's bounty, by reading; not run without us).
**For the PC:** the four pictures of `we/daylight.jpg` again on a card. In them Belorgard's trees are in autumn leaf and its grass green in midwinter (the valley without the country): NATURE.
**Next here:** nothing begun. WE waits for the lead's look at both, and for N's half.

## HANDOFF 25 Dec, 21:00 UTC: FINISH AND PAUSE (newest; for a new session on another account, read this one first)
| Piece | Branch, sha | Base | State |
|---|---|---|---|
| mud later, sleet foretold, the thaw truly heard | `claude/cloud-we-mud` `46a2b6a00f1e26f9afee2227a1c786034924ff13` | batch 10 as named, 2671836802; `cloud-we-underfoot` 759e5e061 is in it and nobody needs that any more | **READY**, batch 11; small |
| the day's length by the season | `claude/cloud-we-daylight` `36c8bd689548a5feac5f435cb70f64d80eacaa3f` | the sha above | WIP: **the light's half is done and green but for one test; not READY for a build by itself:** the people's half (N) and the pictures are out. Batch 12 |

Neither moves a place, a road or the ground; no `chronicle/`, no DLL, no bake; new class `DayLight`, so `--import`. All on Linux headless, **nothing drawn, nothing heard, NOT GPU-verified**. Pages: `we/underfoot.md` (table before and after), `we/daylight.md` (the list of every reader of a fixed hour, what is built, what is open).

**Proved on the mud sha:** `test_we_underfoot` 16/16 (rules and by keys, planted), roads journey `test_we_roads_e2e`, road ahead, roads unit, weather acts, weather lands, sight, people's voice. `data_tools_ci`: 88 of 112 gates green, then my time limit stopped it at "audio_synth kit tests"; what stands after that gate did not run. One red, `audio_audit tests`, for want of `scipy` in the box; with it 25 of 25 (run on the daylight branch).
**Proved on the daylight branch** (its last commits add only the join with mud, a line in the test list and one test's hour; the suites marked * ran before the join): every script loads; `test_we_daylight` 11/11 * (a New Journey in winter, dark at 17:30 with the stalls kept, F5 and F9, summer light at 20:30, planted); day clock, first look, opening hour, open sky unit, land haze, world sound, calendar, waking unit, wild keep out *; table sets, spell traces, beast places; lints op, theme, voice, literal, land, public, copy, raw rng.
**Tests changed:** road ahead C (the wet of its clay case 5000 to 6000, for wet earth is no mud so soon now); day clock START takes "Early Dawn" too and ARC runs without a day of the year; first look asks at the sun's hours, for its journey opens in autumn.
**Red, and red without the daylight branch too:** `test_story_hours` SH6, `test_yard_animals` LEVEL, `test_places_voice` (six places without a recipe: olive_terraces, laurel_forest, cactus_scrub, geode, ziggurat, blight; for AU).
**Red without it as well, compared:** `test_fauna_ecology_integrated` F2.1 (40 lands, it wants 37), `test_backlog_pois_integrated` P9 (`var_to_bytes` in `test_dg_bodies_steep.gd`, DG's).
**Red by the daylight branch:** `test_hungry_night` HN11: it waited for 20:35 by the clock, and in autumn that is not dark any more. The last commit makes it wait for the season's own dark; **HN01, 02, 03 and 10 are green since, HN11 and what follows were not reached in 170 s.** `test_live_play_fixes_b` ARCH (133 mesh surfaces of 120): not compared, it has nothing of light in it.
**Never run on daylight:** `data_tools_ci` whole, `test_w_day_enough_winter_live` (I expect DE4 red: home before dark), `test_n_time_e2e`, `test_z_stations_purse`, `test_first_morning`, captives, wayside, the core list, any frame.

**Next, in order**
1. The daylight branch: `test_hungry_night` to its end (give it 15 minutes), then the list "never run".
2. With N: the wait card ("first light" is 07:00 and in midwinter the sun comes at 08:00; 13 hours do not span a winter night), the texts "from dusk (18:00)", watch, camps, companions. `we/daylight.md` names each.
3. Frames for the lead: Belorgard at 17:30 and 08:15 in midwinter, 20:45 and 04:50 in midsummer; the sun's height and shadows there.
4. Sleet as it is drawn (look). The roof on every kilometre is only a row, `test_we_roof_every_km`; it asks from country number 3 on.

**Decisions of the lead that hold (20:08 UTC):** the wet of the ground is one number, only what he feels as mud begins later; laid roads and yards are never mud; sleet by name and before he is cold; midsummer light 04:45 to 21:15, midwinter 08:00 to 16:15; people keep their clocks of work; old journeys may have it too.
**Traps:** whoever asks about light uses `DayLight.sun_hour(h)` and keeps his own numbers; whoever asks about work does not. `DayLight.today` is NAN with no world, then both are the same: a test that wants a season sets it and puts NAN back. `WeatherActs.lies` is the one answer for what lies under foot. Three games at once are the box's limit. The hub's inboxes clash when two append: `docs/cloud/INBOX_*.md merge=union` in `.git/info/attributes`. `scipy` is not in the box and `audio_audit tests` wants it (25 of 25 with it).
**Others wait for from WE:** N for `DayLight` (it stands, `rise_h`, `set_h`, `sun_hour`); Z for nothing more.

## HANDOFF 25 Dec, 17:15 UTC (batch 10 with look's snow; read this one)
**READY for Z, batch 10: `claude/cloud-we-join11` `a3c6a1506f2b19caefdaf225ba7fb6a97427360a`**, on `cloud-z-batch10` a8d79cee56. In it: `look-weather` 373164fcdd and `look-land-cap` 7ca677b33f, conflicts settled. No `chronicle/`, no DLL, no bake; `--import`.

| What | Proof (Linux headless, NOT GPU-verified) |
|---|---|
| **The snow he sees is the snow that lies**, at home and in another land: it comes by degrees, holds over F9, thaws | `test_we_snow_seen` 8/8 (new), planted; `test_snow_weather` 21/21, `test_we_land_snow` 9/9 |
| Two faults of look's branch mended: a colour in the code (now `home_snow` in `biome_looks.json`), an open operator in worker code | theme_lint, op_lint clean |
| The land he stands in is told to the look first | in the first row |
| Whoever shelters at a place was found two metres off after a load: they sat down before the place stood on its own ground | `test_we_shelter_journey` 16/16 |
| **A roof on every kilometre of road: the row** (`test_we_roof_every_km`, ten seeds). Asked from country number 3 on; of number 2 it only measures: 82 km of road, 6.6 km farther than half a kilometre from any roof, seed 11 worst (2.9 km) | 30 rows, planted |

**Ran on this very sha:** every script loads, the three snow suites, 17 lints. **On the commits before the last merges:** `data_tools_ci` 112 of 112 (begun on e6047f39e, ended after a merge of batch 10), hamlet journey 12/12, hamlet unit, settlement actors, shelter 22/22, country 14/14, biome looks 329, poaching 46/46 twice. Before those: open sky journey 20/20, country sky 14/14, horse keys. **By the runners on e6047f39e, green:** ice twice, water, roads, road ahead, places, sickness, wood night, settlement sky, home land climate, region readers, far water, day clock.
**Tests changed:** poaching HUNGER was red on two runners and here: he shot before he had been told whose deer they are, and is then warned and not charged, which is the rule; the test waits for the word. Shelter SJ7 allowed the horse 60 of 100 wind, it is 80 and her word now: she gets it back in real time.
**One red not explained:** GT4 had `test_we_hamlet_sky_journey` HJ3 red once and ended it; green on GT9 and here.
**Back since, on this very sha, green:** region line, valley life 19/19, hungry night, boles, magic rain, voice lines 9/9. **Red, and red on batch 10 a8d79cee56 without WE too (run side by side):** `test_country_ahead` CA2 (the journey does not read the plan the menu made: worldgen or perf) and `test_plant_bodies` PB6 planted (one shut in is not seen to be held: nature or motion). **Not run:** region far, stream cost, the core list as a whole. **Not proved:** any frame.
**For the photographs:** `we/photos.md`, 15 places with hours, coordinates out of the journeys themselves; soonest worth it 1, 3, 4, 8, 11.
**Sleet, thaw and mud:** table in `we/underfoot.md`. What follows from it is **READY for batch 11: `claude/cloud-we-underfoot` `759e5e0615bbc3f41dfeeb349906c7e4a4d49ac4`** (the sha above and this alone; every script loads, roads 21/21, open sky journey 20/20, climate 1133; its lints ran before the last merge): sleet has its name and a word, thawing snow its word on foot and in the saddle and a wet step; `test_we_underfoot` 9/9. **For the lead:** mud lies on 35 to 58 of 100 hours in meadow, moor and fen. Too much? I changed nothing there.

**18:20 UTC:** the sha is in batch 10. This session ends here; next: sleet as it is drawn (look), the lead's word on mud, the roof row when number 3 comes.

## HANDOFF 25 Dec, 13:33 UTC (older)
**READY for Z, batch 10: `claude/cloud-we-join10` `951b7471fe077af87b8fb69120b612412fe75b0c`**, on `claude/cloud-z-batch10` 973ce317e. **It replaces `cloud-we-join9` 552a1bc80**, which it holds whole, with `cloud-we-batch10` 61a4936c3, `-seasons`, `-shelter`, `-road-sky` and `-hamlet-sky`: nobody needs those any more. Game files, data and tests only: no `chronicle/`, no DLL, no bake; new class names, so `--import`.
Two sessions of this lane ran the order of 09:06 side by side (04:15 and 09:07) and found each other at 12:20; both halves are in this one sha, and the one of 04:15 has laid down its pen.

| Order | What it is now | Proof (Linux headless, NOT GPU-verified) |
|---|---|---|
| shelter, the road in the weather, the hamlets' answer, ten rides (04:06) | as in the handoff of 10:45 below | shelter 22/22, its journey 16/16; road 17/17; hamlet journey 12/12 |
| **batch 10: a day in each season, home to the second village, by keys** | five seeds, 24 days ridden: `we/country_days.md` (seeds 1, 2, 3; the mends, soonest met first) and `we/seasons.md` (seeds 1, 5, 15; the village in it and after it) | `test_we_country_sky` 14/14, planted 7 red |
| perf's winter that never came | farmers' and shepherds' multiplier named rightly, no other is misnamed; winter roads a quarter fewer, never empty | `test_road_life_model` 50/50, planted |
| Z's three rows of `test_we_horse_keys` | mended | green |

**Mended:** in home's own fields no roof was told and no fire allowed (the whole valley counted as town); in a storm deer, birds and boar go under the trees, drovers and wayfarers wait at the verge; beasts of the lands no longer vanish as it turns; open fires by the road and at places go out in the rain, one rule with his own; one front is foretold once; one fog over four lands told once.
**Ran on this very code:** every script loads, country sky, shelter journey, places journey 14/14, hamlet unit; lints: op, theme, voice, literal, public, signal, land, copy, save audit, test list.
**On the same work, on batch 9 19c9d7cf (before batch 10's head came in):** `data_tools_ci` 110 of 112, the two red are one: `test_mouths_walked.gd` stood in no list there, it does now; horse keys, open sky journey 20/20, places 255/255, poaching, wild hunt journey 13/13 (it has a licence now: the watch takes in who shoots the lord's second deer), road ahead, hamlet journey. **Earlier today:** valley_life 18/18, wayside journey 25/25, wood night 12/12, sight, camp, near miss, n_hunt, roadside, fauna.
**Red, and batch 9's own (seen there without WE):** `test_yard_animals` LEVEL and `test_creature_voices` line 174 (no wild herd stands before somebody walks), `test_settlement_actors` "opens with the settlement's own talk" twice; and the three the handoff of 10:45 names. `test_ai_round_three` PERF-02 red on this box: not compared with batch 9.
**Not run:** the core list as a whole; `data_tools_ci` whole on the very sha; `test_country_kept` (no place, road or house is moved); presets other than old_empire. **Not proved:** any frame; wild herds under real trees (headless grows none, the test plants them); a way round by keys.
**Next:** (1) `claude/look-weather` 35fa2a317 draws the weather's snow on ground, road, roof and tree and is in no batch; when it is in: a walk through a winter's coming, card, ground and feet saying the same. (2) Nothing new without the lead's word.
**Traps:** two valleys at once on 16 GB, a third is killed. The weather's ground steps on the full hour in play, a save brings it to the minute: after F9 the numbers differ by an hour, that is no fault. **Before you begin: look at the dates of ALL `cloud-we-*` branches, not only at this page.**

### Pictures for the lead (old_empire; the list of `seasons.md`, seed 15, comes on top)
| Seed, place | Hour | What to look for |
|---|---|---|
| 1, road at (-240, 355) and north of it | 10:00, a storm set while watching | deer walk in under trees and stand, songbirds fly there; no herd in one another |
| 3, home to Toromund, a drover | 10:00, storm | he and his beasts at the verge, 2.6 m off the way; not in a bank or hedge |
| 1, the camp by the quarry road, 170 m along | 23:00, rain, then clear | fire and smoke out, then lit again |
| bandit camp, nomad camp, salt pans; lighthouse | 22:00, rain | open fires and their light out; the lighthouse's burns on |
| 1, Belabrook's square (20, 660) | 11:00, storm | shutters, washing, roofs in the pens |
| 2, home to Yrorwick: hermit's cottage, woodcutters' camp | 10:00, winter, snow | snow on roof, road and trees alike (only once `look-weather` is in) |

## HANDOFF 25 Dec, 10:45 UTC (older)
**READY for Z, batch 10: `claude/cloud-we-join9` `552a1bc80b9584b8d957c0be4d4593a80cde8d44`**, on `claude/cloud-z-batch9` e6a20152c9. (The small sha `0693d442f` is in batch 9.) The code is that of b310f6699; only the rides' page came after.
| Order of 04:06 UTC | What it is now | Proof (Linux headless, NOT GPU-verified) |
|---|---|---|
| 1. shelter | one rule for every roof, no list (rays where he stands, voxels where a place is grown); dry, out of the wind, milder in a room; the wait key's card says how he and his horse would sit and waits until it has gone by; hours in the open wet and chill him; a small fire; a roof he can see is told; somebody may be there already, and still is after F9. `we/shelter.md` | `test_we_shelter` (all 74 kinds; 18/18 on two of them after the last mend), its journey 16/16, `test_n_cold_e2e` 8/8 |
| 2. the road | **no ford anywhere:** 81 roads, 37,414 points, none under water off a bridge. River bank and next bridge, mud and clay, deep snow, morning mist, told up to 640 m before, with a way round or the hour. `we/road_ahead.md` | 53/53, journey 17/17 |
| 3. the hamlets | washing in, shutters to, beasts under a roof, nobody at the well; after F9 a country hamlet has its animals again. `we/hamlet_sky.md` | 29/29, journey 12/12; its planted fault goes red in both |
| ten rides | `we/rides.md`: four roofs told and gone into, one waited out, six words of the road, no health lost | a driver, no gate |
| mended on the way | **poaching:** a deer of the kept herd shot with the bow was no deed; it is one again, once, over a save too. A country tree that had lost its name was a roof. The places' journey found no place for its mill | `test_we_poaching_e2e` 45/45, `test_we_horse_keys` 30/30, `test_we_places_journey` 14/14 |

**Also green on it:** 3358 scripts load; open sky, water, sickness, wild hunt, horse ride, swim and needs (GT6, GT9). On d7810a80f, the join before the last mends: country, fire, wild places, first hour, place bodies and their walk, companions, law, HUD, N's battle rest, home, needs, waking, week. Lints clean on the final code: public, signal, theme, land, literal, save audit.
**Red, and red on batch 9 without WE too:** `test_yard_animals` LEVEL (no wild beast near), `test_n_home_inside_e2e` HI09, `test_ws5b_granary_mesh` (9 rows, number for number), `test_ws9_census_valley` (66 of 35 and three more, the same numbers). `test_valley_mounts` PERF: 107.9 us of 100, red for long; not compared with this base.
**Not run on it:** `data_tools_ci` whole since the last mends (108 of 112 before; the four were theme_lint of batch 9 and literal_lint, both clean now); settlement people, realm laws, camp; country kept and site kept are with GT4.
**Not proved:** any frame, any frame time; no way round was walked by keys; snow, clay and mist on the road by rule only; rain drawn inside a roofed place.
**PC must look at:** the lists in `we/shelter.md`, `we/road_ahead.md`, `we/hamlet_sky.md`.
**Next (the lead, 09:06 UTC):** the seasons as he meets them out in the country: three seeds, four seasons, by keys from Belorgard to the second village. T's horse at an inn's door (`cloud-t-country2`) is noted.
**Traps:** a game with the country takes 4.5 GB, two at once here; an import beside two games is killed. A name does not tell a tree (`SoundFacts.NO_ROOM` does). In a driver close a card by its choice, not by `LJ.press`.

## HANDOFF 25 Dec (the lead's order of 24 Dec 19:12 ET and the one of 20:15 ET are done; read this one)
**READY for Z: `claude/cloud-we-night` `d4e0266aaf559217c84c73b3d962d0d4ccd09610`**, on batch 3 35f79ece3. It holds `claude/cloud-we-ice` whole. Game files, data and tests only: no DLL, no bake. Page: `docs/cloud/we/night.md`.

| Order | What it is now | Proof (Linux headless, NOT GPU-verified) |
|---|---|---|
| 1. IL3 | the bank dips under the water before the ice; wet feet for one frame were taken for a swimmer's | `test_we_ice_lands` 13/13, `test_we_ice_e2e` 22/22 |
| 2. the night | one thing awake in a wood, on PR's hungry night: told, heard, seen, then let by or not; light, fire, horse, lamps, doors. Families: U did them, farmers and lights as well at my asking; the valley's own walkers are half as many by night, with lanterns | `test_we_wood_night` 12/12 by keys; `test_hungry_night` 13/13; **ten nights ridden by keys, 29 km: something in 8, two in none, no health lost** |
| 3. head on | a cart turns out to its right, slows, does not stop, says a word; it goes round one who stands there | `test_road_meet` 13/13, `test_we_road_meet_e2e` 4/4 on foot and mounted, nose to nose planted |
| two greetings | the place first and whole, the land's word after it | `test_region_entrances` 49/49, `test_we_open_sky_journey` 20/20 |
| T's SJ9, N's SS11 | a tree's crown was a roof: no snow, mud or lightning under a tree; SS11's draw | `test_we_sickness_journey` 30/30 with the country on; the SS11 rows green |

**Also green:** 3044 scripts load, valley_life 17/17, first_evening, z_first_hour, wild_evenings_journey, wild_encounter_save, item_loop, sk_might, road_breaks, voice_lines, realm_watch_valley, we_roads_e2e, hud_layout 136, p1_ui_detox 20.
**Which sha:** the wood, the scripts and `data_tools_ci` ran on the last code; the others on commits of this branch before it. Only the wood's two numbers (how often) and the HUD's keeping of a place's name came after most of them.
**Red, and not this branch's:** `data_tools_ci` 108 of 109, op_lint on `settlement_dress.gd::_bytes`, the same on batch 3 without WE; `test_ai_round_three` PERF-02, the same numbers on batch 3 side by side.
**Not settled:** `test_n_fights_e2e` (N's). Its row "PARLEY, the camp's men see him" was red in both whole runs here and green in the one on batch 3; its part alone, side by side, is green on both. In the whole run it is dark by then and he passes them at 14.9 m. I hold it for the dark and not for this branch, and have not proved it. "CAMP, planted" is red now and then on both.
**Not run:** the core list as a whole; `test_z_long_play`; a second seed of the ten nights; ten nights on foot.
**Next:** (1) when look draws from `lk_pal(slot, 155)`: a walk through a winter's coming, card, ground and feet saying the same; (2) nothing new without the lead's word.
**PC must look at:** the list in `we/night.md` (eyes beside the road at 13 m, beasts among trunks, the cart turning out).
**Traps:** a country journey takes 4 to 5 GB, two at once are safe on 15 GB, three were killed three times tonight. A test that empties `config_overrides` gets the wood's night now: `HungryNight.wood_on = false`.

## HANDOFF 24 Dec, older (22:50 UTC; the tables below it are older)
| Branch | Commit | What | State |
|---|---|---|---|
| `claude/cloud-we-next6` | `ffa345176` | the open country's weather, rivers, sky, sickness | in next6 |
| `claude/cloud-we-places2` | `8ee1a94db` | the weather at the 88 places; the camp that moves (A115) | joined by Y |
| `claude/cloud-we-four` | `e9cb4dfeb` | Y's four bodies in the weather; the camp on worldgen's grounds; on Y's 7e1bd8c15 or newer | **READY** for Y |
| `claude/cloud-we-fixes` | `6e0a67360` | the horse and the flood, the horses of home, the snow's numbers (`WeLandSnow`) | **READY** for Z, on next6 c1294f9b5 |
| `claude/cloud-we-ice` | `6a8616208` | one rule and one voice for all ice, on the lead's f78f54926, `cloud-we-fixes` in it | **READY** |
`cloud-we-places`, `-country*`, `-sickness`, `-next5` and older: nobody needs them.
**Next, in order:** (1) done; (2) when look draws from `lk_pal(slot, 155)`: a walk through a winter's coming, card, ground and feet saying the same; (3) nothing new without the lead's word.
**Traps:** the import's `.uid` files block a merge, delete the untracked ones first. Two games beside each other are well, three are the box's limit. A new `class_name` wants `--import` before the first run. `test_valley_mounts` stands before a house wall now and then, on the base too.
**Not proved anywhere:** a frame on a GPU.

## Now
| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| **the weather at the 88 places, and the camp that moves with the season (A115): READY for Y's join** | `claude/cloud-we-places2` | `8ee1a94db34602320ef8b4f0540813caf286d8f5` | **READY** | see the log of 21:25 UTC | `docs/cloud/we/places.md`, `camp.md` |
| **the open country's weather, rivers, sky and sickness on Z's next6 ef1aaf9ca: READY** | `claude/cloud-we-next6` | `ffa34517623e496e3398771965e76e0e1e8dcb52` | in next6 | see the log of 18:55 UTC, with what is red and what did not run | the lists in `docs/cloud/we/country.md`, `sky.md`, `water.md`, `sickness.md`; needs its own DLL (two fields in a settlement's row; without it no drought is ever seen, nothing breaks) |
| **WE on `cloud-z-next5` ad56426cc (trunk 5db69a54a in it): READY** | `claude/cloud-we-next5` | `2cd5eee611bed6f2806a2a334d3a19f9b0da45cc` | READY | `chronicle_ci` ALL PORTABLE GATES PASS, goldens as next5 has them; WE's units and journeys green (weather, season, roads, sight 17/17, fire 24/24, horses, poaching, house); neighbours: quest board, watch pursuit, settlement sky, realm laws 31/31. Red: `test_valley_mounts` PERF only (106 us of 100 on this box, red on `claude/one` too); more neighbours still running | needs its own DLLs; frames: the list under this table |
| **the open country, core: each land its own ground and weather, rivers that rise, droughts of the history in the sky, one hard condition at a time** (on next4 + pc-one-batch5) | `claude/cloud-we-country` | see branch | in work, runs | test_weather_lands 19/19, test_we_country_e2e all green (New Journey, W over a border, F5/F9) | later |
| rivers: up 0.32 m, brown and 1.7 times as fast after two days of rain, low again after two dry ones; the horse swims the narrow river in low water and refuses a flood | `claude/cloud-we-country-water` 9e62a2325, joined into `cloud-we-country` | joined | in | water unit 22/22, journey 19/19, horse river, n_water 60/60, far water | the flood's colour, the brim at half height, the 60 m before Belorgard where the change begins, far water (keeps its old look), the swimming horse |
| heat, storm on open heights, dawn mist, gale, signs of the land ahead, shelter on the road | `claude/cloud-we-country-sky` 36e578d5f, joined into `cloud-we-country` | joined | in, its joined run goes on | test_we_open_sky 22/22, test_we_open_sky_journey 17/17 (keys, F5/F9) | the cloud cap over the land ahead; dawn mist 4 to 10; the bolt; cattle lying down |
| sickness: the history's plague in the walked town, seen and spoken of; winter fever told first | `claude/cloud-we-sickness` c8838bffd, joined into `cloud-we-country` | joined | in | journey 28/28, unit 28/28, needs, healer, crisis, town model and acts green | a sick resident and the sick hero: stoop, fist to mouth, pallor; first person must stay still; cloths over shut stalls |
| **all eight parts, on `claude/one` 022f0390: READY** | `claude/cloud-we-crowd` | `8c3f98fe2731b2ba910073c189da8a6e9ee2bf0b` | READY | `data_tools_ci` 99/99 (two test files changed since), every script loads, WE tests all green, Chronicle goldens 6/6 and 18/18 | the list under this table |
| **the same with Z's next4 `818bd4e47` in it: READY** | `claude/cloud-we-next4` | `289dc97a1049f075010c4aa7eabcef4cb611cfab` | READY | WE's 18 tests, 16 neighbours of the settled conflicts (law, crime, talk, claim, service, saves, mounts), `data_tools_ci` 99/99 (98 in the run, signal_fit mended after), `chronicle_ci` ALL PASS | - |

`claude/cloud-we-join`, `-core`, `-fire`, `-sight`, `-roads`, `-horse`, `-house` and `-next3` are inside these: nobody needs them any more.

**`chronicle/` changed** (opcode, `RWTH` chunk and its bounds, a knob): the PC builds the DLL. Goldens 6/6 and 18/18 unchanged. Without it passes never shut and caravans keep the old dice; nothing breaks.

**Green on the tip or on the commits it adds only tests and pages to:** weather_acts, start_season, wind_shot, roads unit, horse unit, house unit, sight, sight journey 17/17, settlement_sky 19/19, horses e2e 64/64, horses by keys 30/30, poaching, fire weather, fire journey 24/24, roads e2e, ice, house e2e; the bot's week, month and save; its planted fault caught. About 70 neighbour suites.
**Red here and just as red on `claude/one`:** `n_land_e2e` (PEN), `n_needs_e2e` (NE07), `valley_deeds_live`, `m_deeds_live`, `life_companions` LC10, `health_and_minute` HM2, `unified_playable_audit` (menu), `walk_smooth` (far feet, the same 1.38), `valley_mounts` PERF (100.5 us there, 104.5 here).

**What the PC must look at (nothing was drawn here):** market square in a storm at 10:00, cloths over stalls, people under the eaves; torch and lantern at 23:00, both views; low flocks before rain; sparks from roof to roof and the bolt; the feather by the crosshair, both views; three hitching rails, five coats, the post at Stag Hollow, the forester; the millpond in frost, thin and thick; the waystone card with a shut pass (four lines). Exact places in `docs/cloud/we/*.md` on the branch.

**Not proved:** any frame; frame times on the PC; the slow-box runs of `valley_mounts` once met a wall on the open road (639 refusals), not again in the one rerun; other player slots than the local one are kept apart in the state but not played.

## HANDOFF 23 Dec
Written 19:35 UTC for a stranger. The lane is WE: weather that acts, seasons, horses as goods, poaching, household skills. Its pages: `docs/cloud/we/` here and on the branches (`country.md`, `sky.md`, `water.md`, `sickness.md`, and the older ones).

**Branches**
| Branch | Commit | What | State |
|---|---|---|---|
| `claude/cloud-we-next5` | `2cd5eee611bed6f2806a2a334d3a19f9b0da45cc` | the eight parts of the brief on Z's next5 ad56426cc (trunk 5db69a54a in it) | **READY**, for Z; needs its own DLLs; `chronicle_ci` ALL PORTABLE GATES PASS on the merge with ad56426cc |
| `claude/cloud-we-country-next5` | `14b374a516c4d486f647a54dc07d139eddd200cb` | both of the others in one: the open country on WE's next5 | joined 20:15 UTC, being built; nothing run on it yet |
| `claude/cloud-we-country` | `8f9a2134feaf7cd432fcad65c9cda2d74f495a0d` | the open country on `claude/one` 5db69a54a, whole: core, open sky, sickness, rivers | all parts joined 19:50 UTC; **the joined run goes on; `test_out_of_the_water` is green with and without the rivers, number for number** |
| `claude/cloud-we-country-water` 9e62a2325 | | inside `cloud-we-country` | nobody needs it any more |
| `claude/cloud-we-country-sky` 36e578d5f, `claude/cloud-we-sickness` c8838bffd | | inside `cloud-we-country` | nobody needs them any more |
| `claude/cloud-we-next4`, `-crowd` and older | | inside `cloud-we-next5` | nobody needs them any more |

**Finished:** the brief's parts 1 to 8; the lead's order of 10:55 ET points 1 (but for rivers) and 3; of point 2 the rows A98, A59, the drought in the sky, rain on the fields, one season for beasts and talk.

**Next three steps** (of 23 Dec: 1 and 2 are done, of 3 the bot; A115 waits for worldgen)
1. On `cloud-we-country` (all parts joined), after `--import`, run whole: `test_every_script_loads`, `test_weather_lands`, `test_weather_acts`, `test_we_country_e2e`, `test_we_open_sky` and its journey, the two sickness tests, the water tests, `test_horse_river`, `test_n_water_e2e`, `test_out_of_the_water`, `test_region_safety`, `data_tools_ci`.
2. Bring it onto next5: merge `cloud-we-next5` and `cloud-we-country`. Both hold the trunk now, so the clash of batch5 with next5 is Z's work already done. Expect conflicts in `dialogue_context.gd`, `person_store.gd`, `SAVES.md`, `valley_deeds_presenter.gd`. Then READY for Z.
3. The bot (brief, 8) once through a stormy week in the open country; then ledger row A115 (the steppe camp moves with the season) with worldgen's word.

**What proves what** (country branch): `world/weather/tests/test_weather_lands` 23/23 each land's ground, weather, rivers, one hard condition, fields; `tests/we/test_we_country_e2e` a border by W, F5/F9, drought; `test_we_open_sky` 22/22 and `test_we_open_sky_journey` 17/17 heat, lightning, mist, gale; `test_we_sickness_unit` and `_journey` 28/28 each; `test_we_ice_e2e`, `test_we_sight_journey` 17/17, `test_we_fire_journey` 24/24, `test_we_roads_e2e`, `test_region_safety` 83/83 (before the trunk's last ten commits), `data_tools_ci` 99/99 (before sky and sickness).
**Known red:** `test_valley_mounts` PERF (100 to 110 us of 100, on `claude/one` too); on next5 without WE: `test_w_travel_live` (the bridge warden stops the test's traveller), `client_prefs`, `copy_write_lint`, `l10n key_usage`, `voice_lint` V01; `test_life_companions` LC9 now and then.

**Decisions and traps**
- One source: a rule asks `WeatherActs`, never `weather_state`. A land's own weather is `WeatherClimateSim.land_states`: pure of seed, land and calendar; do not give it memory.
- A season is asked of the sim (`season_on_day`, `season_shift_days`): a journey may begin in any season, and day 0 is not spring.
- `field_days` hands the farm numbers; a bare `true` for rain waters nothing.
- Tests: fire, night and trade want a dry sky first (`LJ.dry_sky`); wait while `world.is_held(player)` after a far move; near the bridge the warden (next5) must be paid; a line in a talk may be followed by a story's own.
- A journey in the country takes 4 to 5 GB of memory: at most three Godots on a 16 GB box, or the kernel kills one without a word.
- The import writes `.uid` and `.import` files that block a merge: delete the untracked ones first, never commit them. Do not bake caches: the lead does.
- Ledger row A50 waits for a deeper past: a new world's history is five years long.

**Waiting for:** Z to take `cloud-we-next5`; the PC for its DLLs and for every frame (the lists in this file and in the pages); N's word, if any, on sickness.

## The ledger's rows of weather, seasons, harvest, fire and sickness: WE's order
| # | Row | What is missing | WE |
|---|---|---|---|
| 1 | A98 weather acts | the open country | in work (`cloud-we-country` and parts) |
| 2 | not in the ledger: **the history's drought never showed in the sky.** The Chronicle cut a harvest by drought while it rained on the player | one source | done on `cloud-we-country`: rain stays away, the ground dries, rivers fall, people say so, a line in the row (`get_settlements().drought`, DLL) |
| 3 | A59 sickness in stages, seen and said | and the Chronicle's plague is felt in no walked town but by numbers | begun, N told |
| 4 | A45 schedules, "weather overrides" | done on `cloud-we-next4` (people go in, stalls covered): QA can look | done |
| 5 | A97 seasons seen | prices, feasts, start season, millpond ice done; snow on roofs is a picture | roof snow: nature with the PC, WE gives `WeatherActs.snow01` |
| 6 | A09 farming by season and wetness | **rain never watered a field**: the session said "true" where the farm reads a number, and one midnight's sky stood for every day of a trip. Mended: each day gives what fell; a dry spring brings less than half the growth (0.45 against 1.0 in six days) | done on `cloud-we-country`; the stages by keys are N's |
| 7 | A115 the steppe camp moves with the season | no caller | after 1 to 3, with worldgen's word |
| 8 | A50 "I grew up in the hungry years" | **cannot be true yet: a new world's history is five years deep** (year 5 at the start in old_empire, dark_age and free_cities, seed 15), so no grown person has a childhood in it. I built the talk line, found 0 of 19 people with one in each of the three, and took it out again. It needs a deeper past first | PR or MQ: a past before year 0, then the line is an hour's work |
| - | S06, G032 (causes of plague and drought, flood), P41, P43, P51, G065, G120 | history's odds; monsters; burnt houses | with PR/U, DB, worldgen: not touched |

## Log
**2026-12-24 23:05 UTC. READY: `claude/cloud-we-four` `e9cb4dfebee990bb6544792027a17e39a85aed6f`** on Y's repaired tree: every script loads, `test_we_places` 201 rows, `test_we_camp`, the journeys of the places and of the camp by keys, all green there. **WE's list is done.** It waits for: Z (`cloud-we-ice`), Y (`cloud-we-four`), look (the drawing of the snow's numbers), the lead's next word.
**2026-12-24 22:50 UTC. READY: `claude/cloud-we-ice` `6a86162088a7289afe8db90b9ac3717410fe64a2`** (on `claude/pc-country-ground` f78f54926; `cloud-we-fixes` in it). `test_we_ice_lands` 13/13 (a frozen world, W: the home river's slab, its thin shelf, the country's shore ice; planted), `test_we_ice_e2e` 22/22, `test_sk_river`, `test_sk_river_keys`, `test_home_land_climate`, `test_we_water_unit`, `test_we_country_e2e`, every script loads; fifteen lints clean. After the first six of these only the ice's own file, its words and its test changed. The thin shelf was drawn and let him fall through without a word; it cracks and says so now, everywhere the same.
**2026-12-24 21:25 UTC. READY for Y: `claude/cloud-we-places2` `8ee1a94db34602320ef8b4f0540813caf286d8f5`**, on Y's b5d6c5833 with next6 merged in.
- **What it is:** each of the 88 kinds says how it is in this weather; ice in frost; its people go in from a storm; work the weather forbids is refused with its reason; W's mill, pans, weir and gates drawn as the weather has them. The camp of felt tents has two or three grounds and stands where the season says; its people, its tracks and travellers tell where.
- **Ran:** `test_we_places` 170/170, `test_we_camp` 31/31, both journeys by keys with F5 and F9 across the turn of a season (14/14, 11/11), `test_w_bodies`, `test_wild_country_data`, every script loads. `data_tools_ci`: 3 rows red in the whole run; `mod_lint` and its fixture were mine and are mended (191/191 since); `datalint` S002 is next6's own: `biome_looks.json` has `snow` twice in `witchwood` (look).
- **Red and not mine:** `test_place_bodies` PB13 (twenty seeds are twenty places, Y's new row) for 30 kinds, and PB2, PB8 of `haunted_manor`, the same on b5d6c5833 without WE. `test_data_packs`: one line, the shipped cache, until the bake.
- **Not run:** `test_place_bodies_stand` and `_walk`; no frame on a GPU.
- The READY sha of 18:55 besides: ice, roads, fire, poaching and horse journeys green on it; `test_we_horse_keys` red once (its own steering), green the next time and on next6 alone.
**Next:** `test_we_water_unit` H (the lead's note of 15:42 ET), the home people's horses that stand in another town (Y's note), the numbers of the snow for the shaders, then Y's four bodies when they are free.
**2026-12-24 19:10 UTC. The lead's answer is here; begun:** (1) what snow, rain, frost, flood, drought, wind and storm do to each of the 88 kinds of place and its people, through Y's contract; (2) A115, the camp that moves with the season. Added to the READY sha: the country bot's planted fault is caught (KB3), ice and roads journeys green on it; fire, poaching and horses run.
**2026-12-24 18:55 UTC. READY: `claude/cloud-we-next6` `ffa34517623e496e3398771965e76e0e1e8dcb52`**, on next6 ef1aaf9ca, everything of WE in it.
- **Ran on the joined tree:** `chronicle_ci` ALL PORTABLE GATES PASS; every script loads; open sky journey 18/18, sight journey, settlement sky, `test_w_travel_live`; the country bot 11/11 (six lands, a stormy autumn week; its planted fault runs now).
- **Ran just before ef1aaf9ca was merged in** (that merge brought tests, the levy and the DLLs): start season, weather lands, weather acts, weather carry, country journey, water journey 19/19, sickness journey 29/29, home plants, life companions, `data_tools_ci` 106 of 106. The data gates were whole before the last mend (weather carry); after it twelve of the lints ran again, `op_lint` too, all clean.
- **Red, and red on next6 without WE too:** `test_n_water_e2e` SADDLE (the steel is in him); `test_region_safety` R1 (the loading card after 749 ms, next6 alone 727, 700 allowed, on this shared box). W1 of the same suite is green here.
- **Not run by me on this sha:** fire, horses, poaching, roads and ice journeys (green on 649a1a048 or older), the 63 neighbours GT7 has (asked on 0dad8b5a6), any frame.
- Planted and caught today: the drought's news, dry under a roof, the gale told.
Next: the lead is asked for WE's part of the country (INBOX_LEAD).
**2026-12-24 18:30 UTC.** `claude/cloud-we-next6` b3d2a86b6 holds Z's ef1aaf9ca (no conflict). A bot lived a stormy week in six lands of the open country and found one fault, mended: set down far off he kept the last land's weather for forty minutes though the signs had told the new land's. Green on the tree before that merge: sickness 29/29, open sky 18/18, water 19/19, country, home plants, life companions, every script; `data_tools_ci` 106 of 106 (105 in the run; `audio_audit` wanted scipy on this box and is green since). `test_region_safety` 83 of 84: R1, the loading card up after 749 ms where 700 are allowed; next6 without WE runs now for comparison. The last runs on the joined tree go on; then READY.
**2026-12-24 17:55 UTC.** `claude/cloud-we-next6` cd46f125d holds Z's next6 0515da930. `test_region_safety` W1 cured: a bush of nature's grew where he is set down; he is put beside it now (`ValleyWorld.beside_plants`). The three mends that had no planted fault have one each, and each goes red: drought news (`test_we_roads_unit` D), dry under a roof (sickness journey SJ9), the gale told beside a stabled horse (open sky journey OJ10). Green so far: start season, weather lands, weather acts, life companions, region safety but R1 (the card up after 707 ms of 700, three games beside it: runs again alone). `test_n_water_e2e` SADDLE is red on next6 without WE. Running: water, open sky, sickness, home plants, every script, data gates, and a new bot for a stormy week in the open country (`game/tests/we/bot_we_country.gd`).
**2026-12-24 17:10 UTC. New session started on the lead's RESTART of 12:10 ET.** Newest of WE on origin: `claude/cloud-we-next6` 649a1a048. First: Z's newest next6 0515da930 into it, toolchain, then the open rows (`test_region_safety` W1, the neighbours) and one sha.
**2026-12-24 02:05 UTC.** On next6: country journey, water journey, horse river, ice, sight journey green; open sky journey 18/18 on the mend's branch (a new row OJ10: the gale is told). Three of the mends were taken out on purpose and their rows went red (another land's own weather; the trip's days; home's sky); the gale, roof and drought rows have not been planted so. Mended besides: the mod linter did not know the two sickness files; the prefs page was stale on next6; `test_we_wind_shot` measured a thunderstorm by a gale's numbers, though under thunder the archer bears half of it since the lead's rule of one hard condition: gale and storm have a row each now, the gale's numbers are the old ones. **Red, open:** `test_region_safety` W1 (put down at (600, 100) he is shoved 0.2 m and cannot walk; perhaps a plant stands there): next6 alone runs it now. Several journeys were killed by this box's memory (3.7 GB each, four at once is one too many) and run again. GT7 has the 63 neighbours (REQ_1224_013500_we-next6).
**2026-12-24 01:15 UTC. next6 taken in, eight faults mended.** Z's word: next5 is closed (2cd5eee61 is in it), the open country goes to next6. A cold review of the country's code found, and I confirmed by reading: (1) after a trip the strip got the days BEFORE it a second time and never the trip's own; (2) it drank the weather of whatever hamlet he was in at midnight; (3) set down in another land, or after a long hold on a border, he met a random sky and not the one seen from afar; (4) the word that a gale holds him back was never told, the horse in the stable overwrote it; (5) "the long drought is broken" when he only walked to another town; (6) chilled through while dry under a roof; (7) with the seasons off, talk and nests went on through the year; (8) the ground's plants counted seasons in nineties. All eight are mended; their tests are being run. The joined tree needs Z's count of sounds (red on the trunk without it), which next6 has.
**2026-12-24 00:58 UTC. New session on the lead's order of 19:55 ET, started.** Shas of the handoff checked against origin: `cloud-we-next5` 2cd5eee61, `cloud-we-country` 463ddb114 (one commit past the 8f9a2134f named below: line endings of two files), `cloud-we-country-next5` 14b374a51 with all of it inside. First: toolchain, then the trunk 37ceeb025 into the joined country tree and its whole run.
**2026-12-23 20:15 UTC.** `cloud-we-next5` moved to `2cd5eee61` (still READY): PR taught the sky the length of a season (`time.days_per_season`), and WE's ground and forecast went on counting in nineties, so with thirty-day seasons the signs told wrong. Mended, C5 of `test_weather_acts` red before and green after, 34/34. `cloud-we-country-next5` joins the open country with it: this is what Z gets next, when it has been run.
**2026-12-23 19:50 UTC.** Rivers joined: every part of the open country is in `cloud-we-country`. There are no fords in the country (1372 cross-sections over 5 worlds, some 2.25 m deep), so a river is crossed by a bridge, by swimming, or on a horse where it is narrow; shallow places would be worldgen's. Two of the five worlds had no country bridge at all.
**2026-12-23 19:35 UTC. `claude/cloud-we-next5` is READY again, the three reds explained.** (1) Ice journey: U's bridge warden stops whoever comes in his sight and waits for an answer; the pond's bank is in it. The test pays him: 22/22. (2) `test_w_travel_live` T1 to T7: the same warden, **red on next5 without WE too**; the test has to answer him (Z or W). (3) `test_life_companions` LC9, two orphan nodes: seen once on next5 without WE and once with it, green the next time: it comes and goes, cause not found. `chronicle_ci` was run on the merge before the last two of Z's; those changed one file of `chronicle/`, and I have not run it again.
**The country branch** has sickness in it now: the history's plague is met in the walked town, the sick are seen and spoken of, a winter fever is told before it comes (28/28 and 28/28 on its own branch; the joined run goes on). Rivers still to come.
**2026-12-23 19:10 UTC. READY of 18:50 taken back.** I said it before the last neighbours were through: `test_we_ice_e2e` (he does not get down to the pond), `test_w_travel_live` T1 (a card "pay, refuse, leave" stands where the waystone's should) and `test_life_companions` LC9 (2 orphan nodes) are red on `cloud-we-next5`. Z's newest a923efacd is merged in without a conflict; the three run now on it, on next5 alone, and the ice on the country tree. The country branch holds the new trunk 5db69a54a, every script loads.
**2026-12-23 18:50 UTC. `claude/cloud-we-next5` is READY.** Data gates on it: 8 of 99 red, none in a file of WE's: `client_prefs` (45 prefs, the test says 44), `copy_write_lint` (`test_compass_goal.gd:344`), `l10n key_usage` (28 allow-listed map keys that are used now), `voice_lint` (`en_ui.json:2972`, capitals), each twice where test and check are separate; the first three seen red on next5 itself. The sound tools only wanted scipy here. J4 of the sight journey is explained: the first hour's story adds Marta's own line behind any answer, and the test read the last line only; it hears all of them now, 17/17.
**2026-12-23 18:05 UTC.** The open sky is in the country branch: above 27 C heat gathers by hour, work, shade, water and clothes and costs wind, never health; lightning seeks the one who stands highest or under a lone tree, warns about ten seconds before (the air hums, the horse shies) and is escaped by going down or crouching; still mornings bring mist where the land's data names one; hard weather keeps the road's people at the verge. Open: `test_we_sight_journey` J4 gave another line than the weather's once in three runs, cause not found; dry lands stood in none of the three seeds looked at, so heat there is proved by rule, not walked.
**2026-12-23 17:45 UTC. For Z:** next5 adc3f5284 is being merged into WE's next4 on `claude/cloud-we-next5` (23 files settled: U's ops, chunks and knobs 335, 336 keep their numbers; mine come after: `OP_ROAD_WEATHER` last, `weather.consequences` 337, chunk `RWTH` after `HEIR`, SIM_CONTRACT 20.18). The Chronicle's gates run on it now. Core of the open country (`cloud-we-country`): data tools 99/99, region safety 83/83, country journey, roads, sight 17/17, fire 24/24, land 45/45 green. Mended besides: the dens' year and the people's talk ignored the season the journey began in. `test_w_travel_live` T6 pressed E while the ferry's arrival was still held (red on a busy box): it waits now, nothing loosened.
**2026-12-23 16:35 UTC.** `cloud-we-country`: border crossed, land's own weather, F5/F9, home again: green from New Journey. Found and mended on the way: rain never watered a field; the history's droughts were never in the sky; `world.climate` set every land of the country to one sky; a load on a border started the land over. Water, sky and sickness parts run beside it. One country journey takes 4 GB of memory: three at a time on this box.
**2026-12-23 16:05 UTC. New session, begun on the lead's order of 10:55 ET:** `claude/cloud-we-country` = `claude/cloud-we-next4` with `claude/pc-one-batch5` b8ae65db5 taken in; on it each land's own weather in the open country, then the ledger's rows.
**2026-12-23 14:40 UTC. READY for Z, in its turn (after PR, MQ, CT, N, DB, DG):** take `claude/cloud-we-next4` if `claude/one` has become next4, else `claude/cloud-we-crowd`. The core profile as a whole has not run on either. `tools/op_lint/extension_classes.json` is a dump: after a merge that touches the Chronicle's binding, dump it anew.
**2026-12-23 13:50 UTC.** One more fault mended on the way: rain fell at two below zero. The arson suites (`crime_seen`, `ws5b_watch_pursuit`, `ws5c_one_purse`, `valley_quest_board`, `life_companions`) now ask for a dry sky first (`LJ.dry_sky`): a wet thatch only smokes. A lane whose test lights a fire will want the same.
**2026-12-23 11:55 UTC.** Tip `claude/cloud-we-crowd`. **Two faults a player meets, found by the bot and mended:** "Season you begin in" was never kept (all four seasons missed: a chosen winter opened at 28 degrees; it is in `claude/one` too); the season's prices did not hold at the other settlements' stalls. Weather that turned while he slept is now taken in before he wakes. Horses by keys 30/30, horses e2e 64/64, sight 17/17, ice, roads, house, poaching, fire (weather) green.
**For Z: `claude/cloud-we-next3` = this branch with your `cloud-z-next3` ae3aa30a taken in** (13 conflicts settled: your opcodes and knobs first, mine after; the road weather is SIM_CONTRACT 20.14 there). `chronicle_ci` on it: ALL PORTABLE GATES PASS. Its game suites have not run.
**Red on `claude/one` as well, not mine:** `test_n_land_e2e` PEN (eggs not offered at that hour), `test_n_needs_e2e` NE07 (the Flagon's room by the hatch's card), `test_valley_mounts` PERF (100.5 us there, 104.5 here, limit 100, on this box).
**Tests changed:** arson tests (`test_crime_seen`, `test_ws5b_watch_pursuit`, `test_ws5c_one_purse`) set a dry sky first: in their world it rains that day and the thatch only smokes.
**2026-12-23 10:35 UTC.** Newest tree: `claude/cloud-we-crowd` `8ebf7e33a` = the join on `claude/one` 022f0390, and on top of it: people of the other settlements go in from rain and storm and can be asked about the weather (`test_we_settlement_sky` 19/19, planted), and nine faults a cold review found, mended (a bought horse could be stolen from himself; the hole in the ice outlived F9; a deer shot from afar was a crime nobody had told him of; two charges for one horse; a crafted `RWTH` chunk could write past an array; and four smaller). **`chronicle/` changed once more (the reader's bounds): build the DLL from this tree.** Green so far: Chronicle goldens 6/6 and 18/18, all quick lints, op_lint, every script loads, WE's units, horses e2e 64/64, poaching e2e. Running: the rest of WE's journeys, the bot, 62 neighbour suites.
**2026-12-23 10:10 UTC.** New session. The late commits of fire, horse and roads and `claude/one` 022f03905 are in the join (`d350414d1`; two small conflicts, both sides kept). Toolchain building; then the whole list of WE's own and the neighbour suites on that sha.
**2026-12-23 07:00 UTC.** All parts built and joined once. For X to decide: one crime's fine is clamped to 40 coppers, so a stolen horse worth 280 costs no more than a purse. For N: more than one horse now; ask `active_horse(slot)`. `hunting_rights` has no reader in the Chronicle: the kept ground is valley data until a decree carries it.
**2026-12-23 06:40 UTC.** My first core commit (`e68ffbd0c`) broke all six Chronicle goldens: the knob's row was not marked staged and went into every state hash. The roads part found it; mended in `7e9fe3e8e`, goldens 6/6 again. Nobody should take a WE branch from before it. The base's `copy_write_lint` red (`test_street_net.gd:176`) is Z's, known.
**2026-12-23 07:20 UTC.** Core pushed; four parts started side by side. Notes written to N and X before touching the horse and the law.
**2026-12-23 05:50 UTC.** First session started. Brief, plan and inbox read.
