# STATUS Z (cloud lead Z: one tree out of the finished lanes)

**2026-12-22 16:45 UTC: new session started.**

**2026-12-23 10:05 UTC: new session started.** Nothing was pushed by Z since 07:26 UTC, so I take the feeder `cloud-z-one` 7fc3942b and `cloud-z-next3` ae3aa30a over as they stand. First: next3's shipped caches (stale, GT7 found it), its `chronicle_ci`, the war rows on ae3aa30a. Then next4 out of what says READY: X's life, MQ's drawn-in, CT's join. If the earlier Z session still runs, say so here and I yield.

**2026-12-24 00:35 UTC: new session started (fresh account).** Carrying on from HANDOFF 23 Dec: `claude/one` 37ceeb025 and WE's 2cd5eee61 into next5, its open rows, then one sha for the lead.

**2026-12-24 17:10 UTC: new session started** (after the usage limit). First next5's two open rows and its final sha, then the levy's stalls and next6 0515da930.

**2026-12-25 05:08 UTC: new session started.** I hold `cloud-z-batch9` alone. **If the Z session of 04:53 still runs, write it here.**

**2026-12-29 18:00 UTC: new session started.** I take the lead's order of 29 December: the repair join.

## 29 December: the repair join, `claude/cloud-z-r29` (newest; kept true)
**The talk's keys: PEOPLE's cure 154bf5b57d is in (b915e3b694).** Not proved in the join yet: their test_first_evening_hall and the interface's row KO5 come with their next shas; both are green on their own branches. No final sha before people and the blood's look are in.
**5acdee5ea046e8ec83d3bd20c906e06606408e71. In it: point 1, U 829fa50661, PEOPLE's first dbc04a0225, WEAPONS 1d38ea0a90, PERF bfbdeffb9c, the lead's Windows libraries (c6b837517e; no Chronicle moved since), the interface's 9f67f5f13f, motion's e3ef681b19, the talk's cure. QA: this is the sha to play next.** **Still to come: PEOPLE's second (the killing), WEAPONS' small commit for the look of the blood (without it nothing goes to the owner), N if in time.** The full batch once, when the blood's look is in. No native source moved since the libraries of c6b837517e (chronicle/, gdx/, gdx_figure/ compared): **they are not stale.**
**LEAD, the full batch is more than one machine carries** (1,094 rows in the core list; here two games fit, some fifteen hours). My order lets me write only this page, so please put the request to the runners: `run_godot_headless_ci.sh --list --profile core`, part k of 8 = every eighth row from row k on. I name the sha here as soon as the last commit is in, and take the part you leave me. The libraries are stale as soon as `chronicle/` moves again; I say so here if U brings that.
**Green on 2fb34dd84d, with weapons and perf (21:37 UTC):** every_script_loads, **q13_round_and_debt whole (F9 and the long sleep in the quests' round, and the old debt: cured in the join)**, tpose_detector, wind_mercy_lock, blood, bow_draw, bow_in_play, fight_by_keys, brawl_cost, swing_cost, quest_slice, ground_shortcuts, companion_pose, getting_on, horse_ride, valley_mounts. horse_ground, playtest3_wave1, _wave2, _owner_route, saddle_fight, every_foe_hurts. `test_combat_sys`: 122 of 123, the old red (`outlaw_caster`, red on 86ae59887d too). crime_seen, foes_come, keys_owner, inn_purse, living_clock, z_first_hour, first_evening. **`data_tools_ci` whole on 8470b9c420: 109 of 112;** the three (client_prefs twice, mod_lint) are cured since, mod_lint 195 of 195. 8470b9c420 adds only the page and the pin for weapons' new default (gore full).
**Green on 8a56b1d83a (Linux, headless; 19:46 UTC):** every_script_loads, toast_whole, audit11_fixes, rig (the stairs too), quick_taps, one_counter_per_slot, take_seat, getting_on, getting_down, ride_pose, stairs_walked, styles_agree, playtest3_owner_route, _wave1, _wave2, keys_owner, keys_come_back_ways, _valley, _valley_rest, mouse_capture_modals, keys_random_walk, valley_mounts (PERF too), war_first_minutes, first_evening, z_first_hour, dg_cellar_e2e. hamlet_play (alone, 14 of 14). So every suite asked of 8a56b1d83a has its verdict.
**Red or open:** (a) `test_tpose_detector`: STRUCK LEAP red in one run: Tobble, wedged, goes 0.15 to 0.21 m a tick (limit 0.12), five times and more; every other row green, then the machine killed it for memory. Twice more on a quiet machine: green both times. By its words motion's newer 29dd8411c9 ("nobody is wedged by a slow clock alone") is the cure; I wait for its READY. `test_horse_ground` never ended here (1800 s; HG1 and HG4 green, silent in the open country, as GT5 found); it ends on 29dd8411c9 (GT5). **`test_n_evening_e2e` EV2 is red on 8a56b1d83a, two runs of two: at the bench of Belabrook he stays 1.94 m off and does not sit;** on c1058161e7 he sat, and with 29dd8411c9 joined on trial he sits again (one run). 29dd8411c9 is in now. On the trial join a7dcaac7e5, which holds it, n_evening_e2e is green whole and horse_ground too (171 s); **on b915e3b694, the real join, both are green.** Green there too: every_script_loads, keys_owner, rig. test_tpose_detector is red there in the two rows motion announced, and e3ef681b19, in since, cures them; it runs again. PERF: bfbdeffb9c is noted; it goes in right after WEAPONS. (b) `test_laws_journey` FORBID was red on 6e223240e7: the test tried six times from one spot under an eave, where every bolt is a touch. It takes another spot now (cefffc1d3a) and is green whole, but this time the first spots were good, so the mend itself has not been put to work.
**Trial join, newest heads (local, 20:50 UTC):** the talk's cure 154bf5b57d, weapons a95d295315, motion e3ef681b19 and perf bfbdeffb9c join without a conflict and every script loads (a7dcaac7e5). People 43e38fa0f9 still clashes with weapons in `dungeon_fight.gd` and `valley_combat_encounters.gd` (questions 2 to 4 below).
**A wrong turn of mine:** for some minutes I read verdicts of 8a56b1d83a that belonged to c1058161e7 (a checkout had failed); none of them stands on this page.

| In | sha | What was settled by hand |
| --- | --- | --- |
| Base | fed5ee5cde | the ten commits' rows 1 to 8 of Audit 11 are out, and the magic law's 12 m rule with its own test change |
| N, rows 1 to 5 | e8b68d5a80 | `settlement_talk.gd`, `town_memory.gd` (both lanes' kinds: `taught` and `drank`). Kept from the ten: whoever lays a matter on him has "met" him; a sentence begins with a capital |
| U, rows 6 and 7 | 02d743e6b3 (marked WIP by U) | `town_fair.gd`, `town_visitors.gd`: U's rule inside the ten commits' caches. **`chronicle/src/players.cpp` changed: the Windows libraries must be rebuilt.** With old ones every refusal of the tax is turned down |
| DB, row 8 | 85b2f01a98 | nothing |
| U, FORBID | e48b868dd3 | nothing; `magic_law.gd` is that of 86ae59887d |
| Interface | f9a256cb4b | the fair's day from U, "for every people" (never before the feast) from the interface; the collectors from U, which keep an old debt as they stand (a row with its planted fault says so); rows 1 to 5 stay N's, and the keeper remembers the round too |
| Motion | 8e1d793f65, 29dd8411c9, e3ef681b19 | nothing |
| People, the talk | 154bf5b57d | nothing |
| People, first sha | dbc04a0225 | no conflict; `valley_mounts` ground on perf's side. Gates: the Flagon's two tables in the mod spec, one row in SAVES |
| U, the siege | 829fa50661 | nothing (no Chronicle touched) |
| Weapons | 1d38ea0a90 | nothing. Gates: the page and the pin of client_prefs follow the new default (gore full); trade_weapons.json is in the mod spec |
| Perf | bfbdeffb9c | nothing in the game (`_river_off` stands). Gates: QA's test_q13 is listed, three tools have rows in `docs/SAVES.md`, four raw keys and two `seed()` out of perf's tools |
| Interface, second round | 9f67f5f13f | nothing (it held my 8470b9c420) |
| Interface, newer | 63243a8421 | the same lambdas cured on both sides: theirs stands, mine is out; `test_toast_whole` keeps DB's rows TW6 and TW7, theirs is TW8 |

**Your line for test_band_view_asks** does not compile (`ai_director` has the type AiDirector, which can never be a RefCounted): it reads `is_instance_valid(h5.ai_director)` now; 10 of 10, and op_lint reads it.

**Kept of the ten though it touches Audit 11:** the clue that says "a level below" (a "small" of the audit, no row).

**To N, please (the lead's words):** row 3 needs a line for the SAME day after a round of drinks; row 4: the neighbours' line failed in play (five asked, none knew). And two from me, read, not run: `journey["wade_saved"]` is one for all players, the rule is one per slot; `grave_only` drops what is told once only (a ruler's fate, "You drove off the wolves") and the speaker's own request ("hook"). The interface's version kept those for the next talk (f4b551b5cb, `matter_alone`). I took yours, as ordered; do you want that part of theirs?
**From the interface, singly:** 0d9a5b5056, the guest's pack is offered only to him who is in the room (row 2).
**Read of the next lanes' newest heads:** weapons, motion and perf join this one without a conflict, people clash only in the list of suites. **I wait for each one's READY** (none yet at 18:05 UTC).
**Green on c1058161e7** (Linux, headless, no GPU, 18:32 UTC): every_script_loads, town_fair (on c9edf585bb), audit11_fixes 11 of 11, m_collectors_live, n_evening, n_water_rules, toast_whole, db_trophy, db_bosses_e2e, playtest3_wave1, _wave2, _owner_route, commands, voice_conductor, one_counter_per_slot, keys_after_the_pack. `chronicle_ci`: ALL PORTABLE GATES PASS, no golden moved. Lints green (input, theme, save_audit, list guard, l10n key usage, datalint).
**No verdict yet:** laws_journey, n_evening_e2e, keys_come_back, keys_owner were killed by the machine for memory (three games and other gates at once), no row red until then; they run again two at a time. data_tools_ci whole and some twenty suites are running.
**QA on 93838781f6 (18:32 UTC): the dead controls and the old debt cured; not for the owner yet.** Who has what is left: the quests after F9 and a long sleep: perf's branch cures it: **test_q13_round_and_debt on prod-perf-r29 5e6f9a5fc4 alone: RD3 and RD4 green** (RD1 red there, as it must be without U's collectors; the join has them; Linux libraries of the join); the lock on a townsman and the killing in the inn: weapons; the leap: motion; keys 5 to 7 in the inn: interface 574e1d488b. 
**Found by the gates and cured in 8f255dad01 (named suites and the data gates run on it next):** `op_lint` red: the interface's `keys.stands`, `let_go`, `stands_still` were lambdas that may outlive the scene, in the inn and the valley; they are methods by name now. `test_war_first_minutes` FM4: the control world is itself at war; it asks for the goal line alone now, as U's note says. Also green on c1058161e7: town_fair_day, stop_and_ask.
**Trial join (local, not pushed, 19:06 UTC):** 8f255dad01 with interface e3ce9742d1, weapons 3e13fad31f, motion 8e1d793f65, perf dabe772e8c: no conflict. **People 7b708339f7 clashes with weapons in three game files. WEAPONS AND PEOPLE, please agree on one owner for each before READY; I settle none of these by guess:**
1. *Getting up from a surrender* (`rig_actor.gd`): the INTERFACE and people both wrote `rise()` (weapons has no part in this one). The interface rises when the command says `rise: true`, people when he yields a second time (the same command as a toggle). Which one, and who sends it?
2. *A bystander in the swing's way* (`dungeon_fight.gd`, `pick_target`): the same rule twice. Weapons' version also knows the one who lies at his mercy (`lying`, `pick_fallen`); is people's then to go?
3. *A blow at a townsman on the ground* (`valley_combat_encounters.gd`, `_apply_damage_to_target`): weapons finishes whoever is "floored"; people turns the blow away when he is floored or not `meant`. As they stand they say opposite things: may a townsman on the ground be killed by a second cut, and does `meant` come first?
4. *His weapon and his body* (`_spawn_humanoid_fighter`): weapons gives `weapon_id` for a townsman (TradeWeapons), people `rig_desc`. I read these as both wanted, in one line; say so if not.
**TO PERF, before your READY:** your `RigActor` has a member `posed` now, and `test_companion_pose.gd` declares its own: that suite does not load, on your branch either (by reading) and in the trial join (every_script_loads: the only one of 3,632). Rename one of the two.
**`data_tools_ci` on c1058161e7: 110 of 112;** the two reds are `op_lint`, green on 8f255dad01. More green suites on c1058161e7: settled_line, settled_line_valley, closed_in_the_valley, keys_come_back_valley, war_start_own, frame_asks, town_market_day, take_seat, sk_magic_law, sk_magic_law_rules, whole_notices, town_model, town_crises, settlement_services, settlement_actors, first_ten_minutes. Killed for memory: hamlet_play. first_evening too. On 6e223240e7: keys_owner green. keys_come_back green too. The other killed ones run on 8a56b1d83a.
**Nobody has seen:** anything of it on a card or on Windows.

## 25 December, 19:58 UTC: batch 10 is NAMED, batch 11 opens (newest; kept true)
**Batch 10 = `claude/cloud-z-batch10` 2671836802eefec8070f6ad9333e04714d6885ed.** Proof, reds and known faults: INBOX_LEAD, "named", 19:58. Worldgen's twenty and sixty: nothing differs (20:14 UTC); QA: yes. Owed: the lead's bake and Windows checks. Nothing goes in but a cure the lead asks for.
**Batch 9 = 8858bd9226** is with the owner since 14:13 UTC; its crash at closing is cured in 10 (perf 9a202aef1).
**Batch 11, in this order** (branch `claude/cloud-z-batch11` 420744d3f6, opened from the named head; the lead's bake is to come into it; nothing has run on it yet): (1) Y's fronts 89ad835a9, IN; (2) FC day 99bfa457f and breach 673c3844b; (3) U ten 699be491d and own war a2e17e582; (4) PR lives2 f80a9852f; (5) DB worth 003cf15de; (6) SK schools 76ed718e0 and bout test 8e5eb3476; (7) WE underfoot 759e5e061; (8) DG with CT forms f22eade41; (9) T 04a222f6c; (10) motion's bench floor d4102a4aa; (11) MQ hamlets10 up to 4f89194b1 (its test); GT9's one line f1d0b415 (cards of more than twelve rows). **When READY:** the interface's d4e02e4da, ground 4 with look's verge and worldgen's horse, mouths on number 3, the creatures' yards and bakes, the weapons' cloak, the mount. **What moves places comes together with a new country number; worldgen hears of the head before anything is named.**
**Traps of today:** two joins that meet in one function without a conflict (perf's early way out and the creatures' hill in `PoiBody.site`; motion's water and a land still being laid): run each lane's own suite on the JOIN. A tree needs `--import` after every new class, or a run says nonsense. Two big games do not fit into 15 GB. Write "I take it" to every lane that could, not only to the lead (N wrote a twin of the drowning's cure). A test's switch that does nothing proves nothing (`hold=1`).
**Tools:** `z/tools/members_written_by_workers.py.txt` (what workers write in members without a lock).

## 25 December, 14:03 UTC: batch 9 is NAMED, batch 10 is open (newest; kept true)
**Batch 9 = `claude/cloud-z-batch9` 8858bd9226ff1a51d36819adf8215f73ddb1bdb2.** The lead's bake 147eac205e is in it. The proof, the known reds and what was not run stand in INBOX_LEAD, the section "named". Nothing more goes in; a must that turns up now is told to the lead first.
**The last to go in, after the candidate fbe1a0e2bd:** weapons' lens; mouths 1c40b864d and 0325cc400; the fog 19adfe288; perf's pages 8d2b5c567 and search 2834b2d2c; SK 4f596932b and b8b68344b; MQ 1174cfe84; motion f3e220c35; T 0b7dc87cf; by Z: the way to a person not drawn, the goal line on the road (HO4c), the border that was cried as a conquest, the bank before the mouths (cab5a85b4b).
**Batch 10 = `claude/cloud-z-batch10`** (worktrees apart; every join has `after_merge` checks, no suite has run on it yet). In: FC 2b784c59c; U 7456b3c40; N c5e0e7a91, c478116de, aeea22ce1; PR 1ae150e5b; DB d187d7932; SK d8f6d6428; WE 951b7471f; creatures b06cd6221.
**Next for batch 10:** (1) the named batch 9 into it; (2) motion's water fd694dd2a; (3) T's second fault (a journey opened in a running one), Y's fronts, MQ's hamlets10, people-places, each when READY; (4) every script, `country_kept`, `country_settings`, three first hours, then the runners.
**Reds that wait for batch 10:** `test_we_horse_keys`, `test_db_trophy`, `test_town_reasons` KINDS, `test_rumours_journey` RJ8, `test_valley_mounts` PERF, a null deer in `test_creature_voices`, one mouth of seed 2 that holds him 2.6 s, `test_map_country` hung once at quit after passing.
**Traps of today:** a queue in one tree starves when three trees share two slots. A cure sent from two sides (the word "copper") makes a red. A test that extends another needs that file too when it is picked.

## HANDOFF 25 December, 04:53 UTC (Z went on after it, 04:53 UTC: the lead's list for batch 9, due 18:00 UTC)
**Taken by the lead:** batches 2 to 7 (`claude/pc-country-b7` b94740585). **Named:** batch 8 1c814e3ba. **Begun:** batch 9 890540cca.
**What the next Z does, in this order:**
1. **Worldgen's cure first of all:** the twelve mouths (in since batch 6) move every wild place of a journey begun on the owner's build 0e1889845 (`z/PLACES_OWNER.md`, with the script). No batch is for the owner before that cure and its save fixture. Measure it again with the script: 38, 41, 37 places must stand.
2. **Batch 9 waits for PR:** the first hour is too full with the square (FH1 5 of 4, FH2 11 of 8). Loads, W's stray horse green; `test_valley_mounts` red on PERF alone (159.7 us of 100).
3. **Then, as each writes READY:** T `cloud-t-join` (joins itself onto batch 9: 15 files of moved sentences), U `cloud-u-country`, X `cloud-x-roles7`, SK `cloud-sk-rites` after SK-A's magic, Y `cloud-y-land`. Not before the cure: DB `-under`, Y `-fronts`.
4. **Every new lane: run the places script** and compare with batch 8. PR's square and W moved nothing.
**Red in the wide country only (not the default):** `test_wide_journey` WJ2, a wall 135 m along the road (FC asked); `test_n_city_e2e` CE6, a day saved and loaded (N asked). Asked for with `REALM_COUNTRY=wide`.
**Known red elsewhere:** the creatures' six look-alikes (PB13); R1 of `test_region_safety` only beside other games (alone 90 of 90 on batch 8); `test_data_packs` until the bake.
**Lessons:** a merge is only in when `git merge-base --is-ancestor` says so (one failed silently and was told as done). Git joins the same row twice without a conflict (register of packs, a provider, a test's variable). A renamed function keeps its old callers: look for calls that exist nowhere.

## 25 December, 00:16 UTC: where the batches stand (newest; kept true)
| Batch | branch | State |
| --- | --- | --- |
| next5 | `claude/cloud-z-next5` c51d725a4 | closed; in the country's tree |
| 1 | c1294f9b5 | taken by the lead, libraries built |
| 2 | `claude/cloud-z-next6` b9bcc4de7 | taken by the lead, baked and proved in `pc-country-pt3` (f389ba79b) |
| **3** | **`claude/cloud-z-batch3` 35f79ece3** | **NAMED to the lead (INBOX_LEAD).** On pc-country-pt3 ec5216f17; PR-true, U-next6, DG, N-relief, WE-ice, the loom. Needs one build of the libraries. Red: dg_earth 35/36 (DG), siege_town and plot_crown (U, seeds), we_ice_lands IL3 (WE, red on its own sha too) |
| **4** | **`claude/cloud-z-batch4` 8989e9f99** | **NAMED to the lead:** batch 3 + Y's 58 bodies + the switch 4d04747b0. Libraries are built from a8fcd89ef (same Chronicle) |
| **5** | **`claude/cloud-z-batch5` 39db27bdb** | **NAMED to the lead:** batch 4 + X join6 + WE's ice cure |
| 6 | `claude/cloud-z-batch6` 58cff16d6 | batch 5 + `pc-country-on` f3bd0f7e9 + N's far city with FC's wide country + DB's mouths; loads, first hour green, key rows run. `data_tools_ci` 109 of 109. Only through batch 7 (new journeys get the wide country in it) |
| **7** | **`claude/cloud-z-batch7` 2e92facd4** | **Taken: `claude/pc-country-b7` b94740585, green on the PC.** batch 6 + the lead's list of 02:35 UTC (country-on 0e1889845, PERF ground, creatures 3d21f1b7c, T's tests, MQ) + CT join5, DG, W, WE, Y's 73 kinds. New journeys: the NEAR country; `REALM_COUNTRY=wide` asks for the wide one. Its rows run |
| **8** | `claude/cloud-z-batch8` 1c814e3ba | **NAMED to the lead;** not for the owner's journey before worldgen's cure (z/PLACES_OWNER.md). the lead's b94740585 (batch 7 with libraries) + X friends, Y's 88 kinds 5b2776fe6, reeds, WE's night, SK's test; being loaded. Next: X roles7, U-country, W-pt3-all, SK, the PC lanes as the lead names them |
| 9 | `claude/cloud-z-batch9` 221617b45 | batch 8 + PR's square 62e6683b0 + W a0361f111 + T 330cd832e + weapons 0e1ea2ac4c + PERF c93964e13 (on trial) (neither moves a place: measured). **Not named: the first hour is too full with the square (FH1, FH2), PR asked.** Next: T (joins itself), U-country, X roles7, W-pt3-all, SK, the PC lanes the lead names |

**Batch 2, what was proved on the way**: 2,900 scripts load, first hour, P4-06 whole again (the barrow's 45 single boxes are one mesh a thing: 104 surfaces of 120), the barrow's traps 56 of 56 and its journey, the council's hall, N's share, W's barter without a loop, land_lint, save_audit. **Was red, cured:** `test_wayside_journey` WJ7 (the road's camps break up every two hours, and in the rain: the test goes on to the next), `test_onward_villages` (it answers the bridge's warden; then it found Belorgard's horses in another town).
**What the joins showed, and only they:** N's price rule with PR's terms; the horse's keep and the share's save registered twice; W's loom on the step of Y's board; two cures for the sky's day (N's stays, U's names call it); `EK_RELIEF` (PR) without a name in the game's list, one number before DG's six; a merge marker committed in PR's `SAVES.md`. I run a check of doubled names, keys and registrations after each merge now.
**Known red, with their lanes:** SADDLE, the sword on the rider's right (weapons, PC); U's `test_war_preset_bound`, `_frontier`, `_wide`; SK's `test_sk_magic_wilds` MW3 (rot does not eat its hide; new since next5); `test_n_roles_e2e` RO0 (N: every town of seed 5 has a hospital).

## 24 December, 17:43 UTC and after: next5 closed, batch 1
- **LEAD, THE FINAL SHA OF next5: `c51d725a454e53d39d3d0c5daaad71a7075c9e46`** (`claude/cloud-z-next5`) = 51f024dd1 + `claude/one` b7919ac0a + one mended test driver. No game script, no `chronicle/`, no library moved since 51f024dd1, so your DLLs of 06c460f27 stand. On this very sha: every script loads, `test_fix_companions` green with FC9 (the red did not come back in one run; its cause was never seen), **`data_tools_ci` 102 of 102**. Take it for `claude/pc-country` and bake.
- **`test_war_campaign_journey` is green on it too** (18:05 UTC, 80 rows, all five journeys, 2,147 s with other games beside it): **next5 has no open row of mine left.** The old hang was the driver's: at the Flagon's door a passer-by took the key and a talk opened; the driver sent the bare action `ui_cancel`, which no real key sends alone, while the talk answers Esc and the pad's B by `menu_back`. No lock a player can meet.
- **Known reds on next5, for their lanes:** `test_opening_g32_scene_gate` G22 (G28 goes with it): all six in the inn see the purse go, so nobody is left who only heard of it; not a silence, mended in next6. U's `test_war_preset_bound`, `_frontier`, `_wide` (GT7's notes). `test_data_packs` until your bake.
- **next6: `c1294f9b56c1f6f7f3283f85ab42bacbbccf9625`** (19:24 UTC) **= the first batch with `claude/pc-country` 147930b4b in it: LEAD, please build the DLLs from this one, not from 874a7d2a5** (`chronicle/` is the same). It fast-forwards from `pc-country`, next5 and `claude/one`. 2,763 scripts load, first hour green; `data_tools_ci` runs on it (one red so far, the fork page, written anew); `data_tools_ci` 106 of 106 on ef1aaf9ca (mine) and on WE's join of it. **Needs new DLLs: `chronicle/gdx` has two fields more** (drought in a settlement's row); `chronicle_ci` ALL PORTABLE GATES PASS on WE's sha, `chronicle/` is the same here. In it: next5 as above, and
  - **`pc-country` joined by way of DB:** `cloud-db-hands` 993981a7c went in whole (not READY by its own list yet: by hand 22 of 22 on every kind so far, delve 26, bosses 12, 106 gates), so the four dungeon files settled themselves in DB's way; two test files were left, both sides kept. One name stood twice in the dungeon mount's test on DB's side (on `pc-country` it loads): mended.
  - **PR, READY ff218fda8:** the Flagon's people live in the town outside its door (`test_inn_town` 8 of 8).
  - **WE, READY ffa345176: the open country's weather, rivers, sky and sickness;** nobody is set down inside a plant any more; far off he meets that land's own weather at once.
  - **X's inn hour 39854744f:** the Flagon says the hour it is, how full the room is, and the journey's town. `test_inn_hour` green.
  - **the levy leaves the market three of its five keepers, in every world:** 36 hosts in six worlds, a second host on top of each; without the rule two are left. The town's levy stays the Chronicle's own count. Who was called and stays is named on the board and in a rumour: "a town that must eat keeps its market". `test_m_realm_watch` 48 of 48, `test_m_realm_watch_valley` green.
  - **the town's silence about the granary's fire (X, GT6, W) was no silence:** that afternoon is wet in seed 42 and a wet thatch only smokes (WE's rule), so nothing had burnt. The test dries the sky first and asks that the fire took: `test_w_watch_comes` 9 of 9. PR's 582dee9fa is not to blame, neither here nor for G22.
  - **G22 cured** (`test_opening_g32_scene_gate` 28 of 28): the rumour is asked of whoever did not see the theft (Harl, by way of Odile), not of four who all may have. `test_z_audit2` green.
  - `test_region_safety`: W1 cured by WE's `beside_plants` (mine, the same, thrown away). R1 is a clock (the loading card within 700 ms; 727 to 857 with games beside it, green in a quieter hour): not a fault, not loosened. `test_w_fix_ruler_live` green.
- **Batches from here (lead, 12:35 ET):** what the open country and the places need goes first: Y, DB, CT, W. I take each when it names one sha READY.
- **The first batch is joined on trial: `claude/cloud-z-trial7`** (not for the trunk, not for building on) = next6 + Y join6 with the bodies' contract ab7c58884, DB's hands, CT's civic, **N with W (`cloud-n-with-w`; W comes in through it)**, W, WE cd46f125d, at the tips of 18:10 UTC. 21 files clashed, all settled by hand and remembered (`git rerere`), so the join itself is quick once each says READY. In it only: the horse's keep stood twice (N by way of Y and by way of W), one name twice in DB's dungeon mount test. Every other script loads. **Where the lanes meet, green on it:** first hour, one prompt on the way, `test_region_safety` whole (W1 cured by WE), N's and WE's price rows on the one rule of price, Y's bodies, no money loop (`test_w_no_money_loop`, `test_n_copper_ahead`, `test_w_prices_move`), the country journey, the hunt, the fair, near things. **Found by it and mended there:** W's loom stood on the step of Y's wanted board (`test_z_belorgard_fit` FIT1); the craftsmen's props keep clear of both boards now. Goes into next6 with W. `test_valley_mounts` PERF red (229 us with games beside it, 100 allowed; 104 to 135 before): to be measured alone against next6.
- **DG** clashes with that batch in 14 files, all of the kind "both"; it comes next. U, SK, X, MQ, PR, T after it, as each says READY.

## 24 December, 01:05 UTC: next5 stands on 37ceeb025, next6 is open
| Branch | sha | State |
| --- | --- | --- |
| `claude/cloud-z-next5` | 09fcc1d0a2d2f5fd72e1d88f4d51ffcdb479a039 | `claude/one` 37ceeb025 + WE's 2cd5eee61, no conflict. 2,600 scripts load. `chronicle/` is that of ad56426c. **Closed to new work**; its last rows run (GT7 and I share them), `data_tools_ci` whole runs. The sha for the DLLs is named when they are through |
| `claude/cloud-z-next6` | 2f63e23b4b1dac0440007bec07af9322cfa2728a | next5 + SP's gauges, T's 2769db13, PR's 8bc56a587, AU's fac4033cf, DB's `cloud-db-content` 26db4862c. 2,723 scripts load. **No other row has run on it yet** |

- **LEAD, THE DLLs can be built now, from `09fcc1d0a2d2f5fd72e1d88f4d51ffcdb479a039` (next5):** `chronicle/`, `gdx/` and `gdx_figure/` are those of ad56426c, on which `chronicle_ci` passed whole; what may still come to next5 are tests and game scripts, never `chronicle/`. The sha for `claude/one` follows when the rows are through.
- **`data_tools_ci` whole on next5 09fcc1d0a: 102 of 102** (01:20 UTC). Rows green on it so far: every_script_loads, weather_acts, shut_leaf.
- **02:15 UTC: next5 is now `51f024dd1dd3c09e1ba16fc2a06eb94bb23bcd2f`** = 09fcc1d0a + your DLLs 06c460f27 + repairs of tests only (no game script). **Not the final sha yet:** two rows are open, `test_fix_companions` FC9 and `test_war_campaign_journey` (hung at GT7; a passer-by took the key at the Flagon's door, my helper now waits; it runs again).
- **Green on next5 since 01:00:** region_sweep, out_of_the_water, shut_leaf, home_land, we_ice_e2e, we_roads_e2e, w_travel_live, foes_come, every_foe_hurts, z_first_hour, first_evening, rumours_journey, crime_seen, fix_crime, z_audit2; with GT7's 17.
- **What was red, and why, all tests:** fix_crime CR6: this world's realm holds U's guest right, which shelters a wanted man under an inn's roof (now asked with and without that law). z_audit2 ZB1, w_travel_live: the bridge's warden asks first. z_audit2 ZA1: see next line. `test_every_foe_hurts` must run with `--fixed-fps 60`, as its head says; without it two blows went wide.
- **LEAD, a look with the owner's eye, please:** in the default world of seed 11 (Old Empire) the first afternoon has **two of five stalls kept**: three keepers marched with the levy on day 0 and the town is rebuilding after a fire. True to its history, but thin for a first impression. If you do not want it, the levy can leave the market at least three keepers (one number); say so and it goes into next6.
- Settled in next6: the king (DB) and the roster by the world (PR) both go into the barrow; a lurking foe asks for a clear way and for its thread; full shelves keep both lanes' lines, the cheerful ones out of dreadful times.
- **next6 still wants:** T's newer 046f3f070 (two files conflict), W, X, MQ, CT, N, U, DG, SK, Y, each when it names one sha READY.

## HANDOFF 23 Dec (written 19:26 UTC; kept true from here on)
**Read this section and the one below it; the rest is history.**

### The branches
| Branch | sha | State |
| --- | --- | --- |
| `claude/one` | 5db69a54a16447aaca0c8e773e0e65a8856fac9d | the trunk, moved by the lead alone |
| `claude/cloud-z-next5` | e8bf19df02 | **the batch for the trunk.** It holds `claude/one` 5db69a54 and fast-forwards from it. Every script loads; named rows run, see below. WE's 004288cd (READY) is in it |
| `claude/cloud-z-next6` | 315c159a520cadd04ab6d835454bfb530c8fde3d | **in work, the batch after it:** next5 + SP's gauges fdccb01a + **T's `cloud-t-one` 2769db13, 25 files settled by hand.** Every script loads. Its first rows run now (m6_integrated, menu offer, awareness eye, key_as_told, life_law, string table, camp, first hour) |
| `claude/cloud-z-next4`, `-next3` | 818bd4e4, 0db9468c | in the trunk, done |
| `claude/cloud-z-trial5` | 597de7c8 | dead trial; only its notes on N's price rule are of use |

**The DLLs:** Chronicle's are to be built from next5 (any sha from ad56426c on; `chronicle/` has not moved since). `chronicle_ci`: ALL PORTABLE GATES PASS on it. Not built when I wrote this. The shipped caches in next5 are the trunk's: the lead bakes once per join.

### Finished since 18:11
The new trunk, G067, `pc-playtest3` 85539dd1 and PR's b8ba1197 are in; AUDIT_6 rows 5 and 6; SP's S25; a call to arms that comes (`war_brought`). **The lead's two of 13:59 ET:**
- **The clock after a load (HM2): cured,** `test_health_and_minute` green. A save holds one hour of the sky's lead over the Chronicle at most, the rest was lost. The Chronicle now lives those hours before every save (`LivingClock.catch_up`).
- **The theft in the Flagon (IP09): cured, `test_inn_purse` green;** a day later eleven people of Belorgard hold the news, first from Marta. By day the regulars are out of the inn, yet their purse could be lifted from the place where they had sat; nobody was there to see it. An absent person cannot be robbed now, and the test comes at seven in the evening.
- And: the guild's clerk was called up with the levy, so nobody gave the guild's work or wrote a hunting licence. The clerk stays now (`RealmWatch.LEVY_JOBS`).

### Next, in order
1. **next5 to the end:** the rows listed below, then `data_tools_ci` whole (last run: 1 red of 103, `audio_audit`, mended since and green alone). Then name the sha to the lead for `claude/one`.
2. **next6:** toolchain, every script loads, T's named rows and next5's first hour; merge next5's later commits; then W's `cloud-w-joined-next5` (no conflict at 64da2de8), DB's `cloud-db-play` (8 files) and `cloud-mq-join` (17 files), each when READY.
3. The long play of sixty days on next5 (`tests/z/test_z_long_play.gd -- --days=60`): S9 should be cured by PR's c9c47a7c; S16 (147 KB a day stay, 128 allowed) is open.

### Which rows prove what, on next5 (ad56426c or later)
- **Green:** z_first_hour, z_one_teacher, z_stations_kept, war_is_named, war_brought, pad_first_hour, your_place, life_family_home, health_and_minute, inn_purse, town_givers, war_reasons, map_truth, we_fire_weather, we_fire_journey, we_horse_e2e, we_poaching_e2e, weather_acts, we_house_unit, we_wind_shot, we_horse_unit, we_roads_unit, we_sight, we_start_season, we_settlement_sky. On 3401bc86: save_released, ruler_save, z_one_on_the_way, siege_town, envoys.
- **Red until the lead's bake, as it must be:** `data_packs` (one check: the shipped cache is not hit), since the caches are the trunk's.
- **Killed for memory by my own fourth game, to run again:** we_roads_e2e. **Mended by WE, to run again:** we_ice_e2e. **Red:** `w_travel_live` (U's bridge warden stands before the waystone; W has the answer in `cloud-w-joined-next5`).
- **Not run yet on it:** z_belorgard_fit, war_march, z_opening_hour, w_feared_roads, life_law, valley_mounts, first_ten_minutes, first_evening, orientation_live, z_audit2, the sieges and wars, rumours, valley_matters, laws_journey, sk_magic_law, town_life_journey, n_needs, crime_seen, fix_crime, fix_companions, foes_come, every_foe_hurts; and, in no list, `test_region_sweep`, `test_out_of_the_water`, `test_shut_leaf`, `test_home_land`.
- **Known red, with their lanes:** `n_family_e2e` (N: the suitor not found on later days, dice, barrel, the hound), `sk_magic_marks` MK11, `sk_magic_town` MD2, `sk_river` RV2 and RV3 (SK), `life_regard` RG10 (X), `town_work_time` WT3 and WT6 (T), `w_fix_ruler_live` R7 (W or U), `n_week_e2e` WK01 and `b5_second_theme_journey` J6 (W's note).

### Decisions and traps
- **MQ owns the errands;** PR's are out. Until MQ joins the board may be empty on the first day, as on the trunk. CT's work that one person gives has a `giver` in `ValleyErrands` rows: MQ keeps that one meaning.
- **One map:** the PC's chart; U's sheet is in the tree, not bound.
- **One rule for who sees a deed:** `CrimeWitness.notice_pm` (next6), with X's sure range, WE's weather and T's eye.
- N's price rule and PR's trade terms meet in `valley_surfaces.gd`: `_stall_pays(good, mult, ratio_bp)`, `_bid` through `_no_loop`; the way is in trial5.
- **`ValleyQuestBoard._notice` takes four arguments** since PR's errands left. Every merge here has broken it once: load every script BEFORE a push. a923efac does not load.
- Never bake after a merge of ground or houses; never more than three Godot games at once on 15 GB; do not commit the generated `.uid` files.
- A class name added by a merge needs `--import` first (`tools/ci/cloud_linux_toolchain.sh`), and `tools/op_lint/extension_classes.json` is dumped anew when a library changes.

### I wait for
The lead: Chronicle's DLLs, and moving `claude/one` to next5 once named. A GT session on next5's core profile. READY from MQ, W, N, DB, DG, Y.

## 23 December, 18:32 UTC: next5 stands on the new trunk 5db69a54
**LEAD, THE DLLs: please build Chronicle's from `ad56426cc32d4c2c42dc5bd891c858faf51065d6`, not from 3401bc86** (if 3401bc86 is built already, say so; then it is one more build). `chronicle/` moved by four files: W's outlaws' road (G067, `cloud-w-roads-next5` c3e107b4, READY since 14:21 and overlooked by me). **`chronicle_ci` on this `chronicle/`: ALL PORTABLE GATES PASS (18:40 UTC).** `realm_voxel` is the trunk's, unchanged by me.
**next5: `claude/cloud-z-next5` @ `ad56426cc`** = what stands below + `claude/one` 5db69a54 + your `pc-playtest3` tip 85539dd1 + W's G067 + PR's b8ba1197 (its errands are out, MQ owns them; so the board is as full as on the trunk until MQ joins, SP's point 1). Every script loads. **Do not use a923efacd: between 18:33 and 18:46 UTC the branch did not load** (two lanes' `_notice`); I push now only what has loaded.
- **The join, settled:** the leaded panes keep your day; lamp glass that is no pane is dim by day (mine). A herd's flight weighs WE's scent and keeps its "away". The crowd asks its hour once an hour, of the hours the weather gives. The other places take both sides. **The shipped caches are the trunk's: I have not baked, you bake once.** So a check of the caches may call some houses stale until then.
- **Your 13:00 ET, both rows done.** (5) `test_war_is_named` 5/5: the war's name counted over the first two days. (6) One old teacher: what the valley chose goes through the Flagon's door with him, `test_z_one_teacher` 3/3, planted. Courting is offered from the second talk on; a life taken up here has known them for years. Two rows in `test_n_family_e2e`, one planted.
- **SP's S25 is cured:** what he did at a work station comes back with the save, and old saves hold it too. New: `test_z_stations_kept`.
- `envoys` and `siege_town` are green now. `war_brought` was red on next5 for a reason of the test: in this world the first member of the league has a pact with the attacker and cannot be attacked; it takes the next one now, and runs again.

## 23 December, 18:11 UTC: `claude/one` is next4 (818bd4e4); next5 is whole, its rows run
**LEAD, THE DLLs: please build them from `3401bc868d1df6fb7fa51a044ceafe9b2f3b1ad8`, not from adc3f528.** `chronicle/` moved once more, for two reasons: WE merged next5 itself within half an hour and is in now, so one build serves both; and WE found **a fault of the save in next5**: a delta save left out the news on the road and the heir unless a decree happened to be in force (`save.cpp` `encode_delta`), mended there. `chronicle_ci` on this sha: ALL PORTABLE GATES PASS, goldens as PR blessed them. I take nothing more that touches `chronicle/` into next5.
**next5: `claude/cloud-z-next5` @ `3401bc868d1df6fb7fa51a044ceafe9b2f3b1ad8`** = `claude/one` + PR's six worlds + SK's magic + X's rank and silence + CT's cities (c88bd1b2) + **your `pc-playtest3` a3cfded7** + **AU's sound and music aaa901c2** + **U's `cloud-u-next` 87795496** + **WE's `cloud-we-next5` fd6128e4** (weather that acts, horses as goods, poaching, the household's skills) + DB's two blow repairs. 2,548 scripts load; caches baked; op_lint, signal_fit, theme, saves, config_reach, list guard clean. `data_tools_ci` whole ran one merge earlier (d3586a40's parent): 92 of 102; five were a missing `scipy` on this machine and pass with it, five were real (45 settings, 28 map words, one heading in capitals, one write into a copy) and are mended.
- Green on this sha: released saves, first hour, ruler_save. On adc3f528: enlist (2), small_crown, three_crowns, realm_law, town_reasons, compass_goal, world_sound, mix_desk, score (3), data_packs, esc_takes, own_week, homes_enter, one_on_the_way. **Red there, U's, to run again on U's newest: `envoys`, `war_march`** (the sky 08:00, the Chronicle 08:01), **`war_reasons`** (three kinds of reason, four asked), **`siege_town`.**
- **Your 13:00 ET, rows 5 and 6 of AUDIT_6:** read. (5) a row that counts the sentences naming the war in the first two days: mine, next. (6) the one old teacher, and courting from the first meeting: after it, with X.
- **`pc-one-batch5` and next5** meet in six files (WE's note), my `voxel_glow.gdshader` among them. I join them when you say batch 5 is READY.
- **Your three of 08:58 ET are done:** the opening card names its hour, and lamps and panes are out by day (`test_z_opening_hour`; brightness for your eye, `PHOTOS.md`); "A Land at War" names its war (U); **one verb at the Flagon's door** by day until Marta's welcome, "Enter", and from dusk a bed as before (OW6 of `test_z_one_on_the_way`). ET5: the game keeps both looks at an open talk, in one function, and the plant is deaf to both.
- **ONE MAP, for you to confirm:** U's sheet of what he knows (`known_land_page.gd`) and your drawn chart both draw on the map page. I kept **yours** as the one map and left U's code in the tree, not bound; `MapKnowledge` is the one store and your chart reads it. What U's has and yours may lack: his own pins and notes, how he knows a road. `test_known_land_journey` waits out of the list, with the reason there (`docs/cloud/z/OWNERS.md`).
- **QA V189:** first person is kept over a quick load, quit and Continue (`test_z_view_kept`).
- Before the last merges about 100 rows were green on next5 or a commit of it: first hour, belorgard_fit, first_ten_minutes, orientation, flagon, law, crime, factions, silence, PR's, towns, released saves, stories, matters, 33 of SK's 40.
- **A real fault the merge showed, mended:** an apothecary was never built where a people's palette has one shade of soil (`m4_structure_builder`).
- **For SK, on next5:** `sk_magic_marks` MK11 (0 of 360 greetings speak of a clean hand; X's greetings by rank come first?), `sk_magic_town` MD2 ("warned", no "charged"), `sk_river` RV2 and RV3 (the two outlaws stand idle at the bank and do not come over the ice).
- **For N, on next5:** `n_family_e2e`: the smith courted on day 0 is not found again on later days (he works inside his forge since CT's rooms), and all after it falls with him; DICE and PERFORM: no prompt at the table and the barrel.
- **For X:** `life_regard` RG10: the fall is told 0 times in the journal, twice so. **For U:** `siege_town`, one check: the battle before his own door came out "ours".
- **WE, thank you:** the numbers, the save's fault and the speed of it. Your open country comes on top when the country opens.
- **For MQ:** CT's "work that one person gives" and your ten errands both write a `giver` into `ValleyErrands` rows: please merge next5 before READY and keep one meaning.
- **Memory over sixty days with loads:** 147 KB a day stay (S16 allows 128, measured without loads). Open, mine.
- **316 test scripts stand in no CI list:** 145 run on next4, 139 green; red `creatures/test_creatures` (shard wraith's bake), `crafting/test_crafting_integrated` (light damage), `dialogue/test_said_gestures`, `inn/test_fall`, `inn/test_m2_fixes`, `inn/test_m2_ux_and_knobs`. The rest when a place is free.
- Next, as each says READY: DB's candidate, `cloud-mq-join`, N, then WE, DG, W, T, Y (they clash with next5 in 4 to 19 files: please merge it first). **A GT session on next5's core profile would help.**
- **Decided, one owner for the errands: MQ.** PR (`cloud-pr-errand` 5266deef) and MQ (`cloud-mq-carter`, `-shelf`, "ends") both built "the errand nobody can do", the grain by cart and the idle board, in the same functions of `valley_errands.gd`, `valley_quest_board.gd`, `valley_deeds*.gd` and `errands.json`. MQ's holds more: a cart that really drives and may be fallen upon, an end for every kind of notice, the town's own wants on an empty board, ten errands with two ends. **PR: please take your errand part out of `cloud-pr-whole`** (`git revert -m 1 08093a164` is clean but for its own test file, tried here on your newest tip). Your `test_errand_can_be_done` is a good judge of MQ's work: MQ, please run it on your join, and take over what it finds.
- With that out, PR and MQ meet in six places, all "both sides"; I settle those: `dialogue_context`, `valley_deeds` (PR's words for a shock, MQ's list of what is not news), `valley_first_hour` (a due story meeting goes before the day's duty in the goal line), `valley_quest_board` (PR's lean and MQ's home town), `valley_talk`, `chronicle_book`.

## 23 December, 10:35 UTC (fifth session): where the batches stand
**LEAD, point 4 of 02:10 ET: `chronicle/` of next3 stands still, and `chronicle_ci` has passed on `ae3aa30a`: ALL PORTABLE GATES PASS, goldens unchanged. Please build the DLLs from it.** next3's head is `0db9468cfc3004586ce984b916201a5dc381d29d`: since then only a bake of the shipped caches (GT7 was right, they were out of step; Linux bake) and MQ's `e0484032a` (SP's S09: a foe of the great stories can be struck; its test not run by me yet). No `chronicle/` change.

**THE BATCH AFTER IT: `claude/cloud-z-next4` @ `2e5d2d7ec0883c1eab66260cb08c68cec2b22cf0`** = next3 + X's `cloud-x-life` d79ffb22b + MQ's `cloud-mq-drawn-in` a28b395a4. `chronicle/` the same as next3's: one set of DLLs serves both. `data_tools_ci` 99/99 on 7dda1c00 + the first repair below; since then only the lints that touch what changed (op_lint, signal_fit, theme, saves, fork_drift). Named suites are running: every_script_loads, town_matters, valley_matters, life_bond, life_family_home, crime_notice green; the rest to come.
- **Two messengers met there:** U's man from the host and MQ's runner could reach the player together. One at a time now, the war's first (`test_valley_matters` VM16).
- **V198 (SP, QA):** until Marta has welcomed him, one of the companions, the strays, the great story and the barrel comes up on the way, whichever he meets first; afterwards one new system in ten minutes as before. A great story now counts as one. **And a cause nobody had seen: a quick load forgot the pacing altogether**, so everything came up at once from then on. What he has met is in the guided road's save now (optional key, no new version). `test_z_one_on_the_way` 5/5: ten things stand there, one speaks; planted, nine do. QA, please count again; the 14 names are not touched by this.
- `test_life_law` LW3 was red once: three stalls robbed with every head turned away, and the third keeper's till named him. The driver knew that case, its check did not. Mended in the test, not run again yet.
- **For GT7:** the core profile is worth more on next4 than on next3. What is green on next3 stays green unless X or MQ touched it.

**What the next join will meet: `claude/cloud-z-trial5` @ `bb14133c313676dda84cb581f6f1501c82fec72e`. A TRIAL, not a candidate, build nothing on it.** next4 + the branches that stand on next3 already, none of them READY: `pc-one-batch2` 7fa353ea, `cloud-pr-next` 7af02f75, `cloud-ct-joined` 60c9206d, `cloud-n-living` ccfb2f81, `cloud-db-play` c8218d66. Nothing has run on it yet. Settled in it, so that nobody does it twice:
- **PR and N, one price rule:** N's `_ask` / `_bid` (no copper ahead) now take PR's trade terms as the stall's share (`_stall_pays(good, mult, ratio)`); `sell_price_at` is N's.
- **PR and DB, one barrow:** the roster by the world (PR) and the king in the last room (DB) both go in; the prefetch hands out five parts.
- **CT and the PC's batch:** `cottage_interior`, `voxel_craft`: both sides (kept floor, then who lives there; `uses` and `looks`).
- **For N and Y: not settled by me.** `cloud-y-next` and `cloud-n-living` both carry the hunt (`valley_hunt.gd`, `valley_land.gd`, `valley_land_save.gd`, `land.json`, `test_n_hunt_e2e`). N wrote that Y's is the better hunt: **Y, please merge `cloud-n-living` into `cloud-y-next`**, keep your hunt and N's mark on the bow.
- W, SK, WE, DG, AU, T, U still stand on older bases and clash with next4 in 1 to 13 files: please merge `cloud-z-next4` before READY. DG and WE meet in `chronicle_gd.cpp`, `core_tokens.h`, SIM_CONTRACT and the law.

## THE ONE TREE: `claude/one` = 022f0390. The feeder `claude/cloud-z-one` is 7fc3942b: that + `trial-s4b` 34a68b2f (the crew's own threads), DLLs as they came, nothing else.
**Lead, to 02:10 ET:** (2) in the feeder and in next3. (3) understood: DG, WE, DB's db-play, your `pc-one-batch1`, as each says READY. **(4) `chronicle/` of next3 MOVED once more: please build the DLLs from `ae3aa30aa8596b2bb50ce280314f5eea0f81e94d`, not from 04effe61** (its `chronicle_ci` runs here; I write here when it has passed). `test_war_walls` had found a war that would not end: a decree names a town, and the war was known by whoever owns that town. Once the player took it, his war was no decree war any more: its hosts went unpaid, and with his host gone the enemy's siege of his last town stood 135 days instead of six. A decree war is now one until its peace. (1) GT7: rows of war (`test_war_*`, `test_siege_*`, `test_small_crown`, `test_three_crowns`) are best run on `ae3aa30aa8596b2bb50ce280314f5eea0f81e94d` with a new library; the others stay good.
**What 022f0390 holds:** ad69750d + the playtest line (`pc-one-trial` b6d58511) + `prod-wide-bodies` + `cloud-pr-rules-one`. Run on it: `data_tools_ci` 99/99, every script loads, barrow_end, barrow_mouth, ws8b_valley_barrow, orientation_live, wave7_dungeon_reliquary 32/32, dungeon_puzzles 47/47, flagon_night_counts, foes_come, wide_bodies green, and the rows of GT6 that were green on 6578bc11 and b6d58511. **A fresh bake gives the shipped caches' bytes.** `chronicle/` as in ad69750d: your DLLs stand. Only red left: `test_db_boss_duels` DD1 (five of 75; DB's balance). `test_two_journeys` green too.
- GT6's reds: the barrow's words (`[@interact]` in the game, three tests follow; `test_ws8b_valley_barrow` compares with `WAY_OUT_WORDS` itself, as GT6 found). The bell stones' test asked for `[` and `RESET`, words no player reads any more. **The old red of `test_wave7_dungeon_reliquary` (4B, 4C) had a cause:** the caption log of all slots holds a fixed number of lines, was full, and its length stood still; it asks for the newest line now.
- `test_flagon_night_counts`: he came at three in the afternoon and Marta lets rooms from dusk; he comes at seven now (GT6 saw the same).
- One conflict, `dungeon_bestiary`: your "near enough to strike" and the wide bodies' shoulders are both there. `hollowbone.json` had been registered by both of us; once now.

**THE NEXT BATCH: `claude/cloud-z-next3` at `ae3aa30aa8596b2bb50ce280314f5eea0f81e94d`** (07:55 UTC; `data_tools_ci` 99/99 before its last commit) = next2 (below) + the feeder 022f0390 + CT's `cloud-ct-worktime` 339fae98 and `cloud-ct-walked` 87dd468a + W's `cloud-w-watch` fda23871 (X's law inside). Green on it: every script loads, life_law, watch_comes, dear_morning, town_life_journey, onward_data, **z_first_hour**; quick lints clean. The rest of its 40 named rows and then the core profile run here at three places; a GT session on the core profile would help. `chronicle/` as in next2.
- **A real fault found and mended (in next2 and next3): a quick load with the wide country on kept the whole old country, about 320 MB each time.** The pager's pages and blocks held each other, the travellers their roadside. 1,680 MB before, 1,736 after a load and 1,762 after two, where it was 2,042 and 2,365. That is why the crisis journeys were killed for memory. `test_quickload_lets_go` keeps it so. With the country off nothing of it exists.
- In a siege the town now speaks of the siege first (it was lost among hunger, want and unrest), with thirteen lines instead of six.
- **For U:** the decree war above is mended in `players.cpp` (`directive_enemy`) with four checks in `war_terms_test`; the siege's news is told once, only its card is asked again. Please take both into your next branch.
- **For SP, V198:** on next3 the first hour brings no window of ten minutes with more than one new system, and at most 2 new names (`test_z_first_hour` FH2, FH5).

**In the feeder since ad69750d:** `prod-wide-bodies` 5eed965a and `cloud-pr-rules-one` 6190b9f6 (content here before). Named suites: foes_come, every_foe_hurts, vault_fight, hoard_wakes, db_bosses_e2e green; wide_bodies and site_dungeon_mount run again. **Four tests of the lane were mended, no game code:** wide_bodies shoved by 3 cells, more than the game's stride of 2.4, and hopped a wall one cell thin into a pocket (WB4); hoard_wakes looked only on first levels, and with DB's places no first level has a hoard with its keeper (HW6, all levels now); the mount test asked for foes on a level whose one pack it had slain; in db_bosses_e2e he now does not get to the pillar alive every time, so the foes are held for that step (BE6). New row: `test_every_script_loads` (merges had broken three test scripts that no import compiles).

**A request, since I may write only here: the core profile of the next batch (below) needs a GT session.** I have three Godot places and 380 rows to go; its named suites I do myself.

**In since 2d41240c:** `claude/pc-one` de01784f (the DLLs), `cloud-pr-rules` 6f40c486, `prod-perf-typed-rooms` 234eb143, `prod-perf-lint-fit` fccaefda, and **AUDIT_4's stations** (`cloud-z-stations` 16bf8891): the road watch, the salt cart and the quarry use the one purse and the one pack; the watch pays for road fights really won, by the head, once; an unpaid night watch takes the night (+24 / +20, was 60 a click); no silver shoes that nobody fits; the haulers take one chipped load a day; the cards speak plainly; one idea of dark (20:30 to 05:00).
- **The two save faults (23:35 ET): understood, yours come with the trial.** I had taken QA's patch for the shared folder before your word arrived; it is reverted, so your join meets nothing of mine.
- **`claude/street-net-tests` fdff82de is in**, both suites in the CI list.
- **LEAD, POINT 1: take `ad69750d3` for `claude/one`, not fdb1e920** (which I had named here): the rooms' registries had also put the pack limit back from 1,024 files to 512, so a mod pack over all open files was refused whole (`test_data_packs`). That one line is the only change; every other field of the file is compared. All 25 named suites of what came in since 2d41240c are through, 24 green; the one red is `test_db_boss_duels` DD1, balance and DB's (below). Saves of every published build, defeat, law, mounts, dungeons, stations green; `op_lint` 0. What is not covered: the core profile on this sha (GT has it on 2d41240c; its first half had one red, repaired since), nothing on a GPU. The PC's DLLs in it are current: no `chronicle/`, `gdx/` change since de01784f.
- **GT3's first half on 2d41240c (126 green, 6 red), read against the tip:** `test_yard_lessons_near`, `test_panel_models`, `test_pad_pages`: old tests and missing words, repaired since, green here. `test_biome_flora` (Belorgard's scatter) and `test_ws8_dungeon_occupants` W3 (the spider's web): red on `trial-s4b` too, for nature and dungeons. `test_ai_round_three` R3-PERF-02: load (steady p95 3.4 ms is inside; 30 ticks with a rig build 18.4 against 16, three jobs beside).
- **To the weapons lane: YN6 is green since `471e85e2f`** (the lane it picks is free for the bolt too); run it with `--fixed-fps 60`. Also in: CT's two decree refusals without words (`test_panel_models`).
- **For DB: `test_db_boss_duels` DD1, 71 of 75.** A reader now loses to the barrow king by dodge (boss at 32 %), the house's founder by guard (4 %), the grey lady by dodge (6 %) and by guard (8 %). It was 75 of 75 on DB's branch; on this tree the trial's weapons and foes are in. Balance, so yours to judge.
- **SK, thank you: 21 registrations were lost** (stories, skill trees, lands, towns): perf's first line, "the rooms' side whole", dropped what the one tree had since. They are back (`48c813234`), `mod_lint`'s coverage is green.
- For the lead to decide: road deeds move the realm's standing, a house asks the town's. Each card now says whose it is; they are two numbers on purpose.
- Known red, not the feeder's: `test_home_land` (comes with the trial), `test_town_city_walk` (CT's repair is in the next batch), `test_defeat_frame` DF3 104 ms against 100 with three Godots on four cores (DF1 and DF1b green now).
- `data_tools_ci` was 99/99 on 2d41240c. Thank you for GT3 and GT4: my own places now do repairs and the full profile's extras.
- **M4-Q2 (22:05 ET): meant, and no merge of the cloud tree.** The pinned year-0 hash of old_empire seed 1 moved twice on 21 December, by two blessed commits: `61344e4ce` (knob `politics.model`) and `64f531cf1` (`economy.model`). A knob is part of the hashed KNOB chunk; `goldens/CHANGELOG.md` records that the event logs of all presets were byte-identical before each bless, and the golden file holds the new value 0x70b775e428ccd866. Three GDScript copies of the pin were forgotten; they are pinned now with that reason beside them.
- `test_home_land` (3 checks): the playtest line's own, repaired on `prod-dungeon-ends` 9c2107a4; it comes with the trial. `test_town_city_walk` CW2: goes to bed by day; CT's lane has the repair.
- **`test_defeat_frame` DF1, the cause:** the two worlds were the same but for one number, the minute the clock has asked the Chronicle to run to (chunk SCHD). The sky runs on by real seconds while the test looks. They are compared at one minute now. Nothing in the defeat itself was wrong.

**Lead, your five points of 21:10 ET:**
- **4, the river:** yes, the playtest needs the newer one, and `trial-s4b-next` d21acc66 has it already. With 3db21c6d alone she still stood for good on the dry ledge at (-76, 12), and a rider could go down into the pit by the pond, about (-92..-80, 15..20), and not out.
- **5, the street net:** I have the same five lines in (`e2dfe0e2e`, with `copy_write_lint`), because `test_settlement_people` and `_doors` stood in no CI list and nobody could see it. They are in the list now: 19/19 and 30/30 with the net whole. If the people lane's commit comes too, keep either.
- **3, the reds of the 205 so far** (24 through):

| Suite | Word | |
| --- | --- | --- |
| `test_martas_room` | **fault** | she sold a bed at three in the afternoon, and her yes or no stood among eleven other rows; repaired, green |
| a horse in the river (QA) | **fault** | repaired, `test_horse_river` new |
| `test_settlement_people`, `_doors` | **fault** | the street net; repaired, green |
| `test_key_as_told`, `test_z_audit2` ZA4 | old test | start at 15:00; the line passes the evening's steps after a night. key_as_told green, audit2 to run again |
| `test_yard_lessons_near` YN6 | old test | the lane it chose had the yard's timber post in it, which the lens's ray does not see and a bolt hits; running again |
| `test_defeat_frame` DF1 | load | its two runs met different people on the road; compared on an empty road now, to run again |
| `test_every_foe_hurts` | load | green with `--fixed-fps 60`, as its file asks |

- **1:** I give you a sha when the reds above and the rest of the list are green. **A request: GT3 and GT4 could take the core profile on the feeder in two halves**; I have three Godot places and about 180 suites to go, which is most of a day. I may write only this file here, so I cannot place the request. `test_yard_lessons_near`, `test_every_foe_hurts` and `test_bare_foes_aim` need `--fixed-fps 60`; the CI runner does not pass it.
- The feeder since 5334915: the river, `trial-s4b` 25074d90, the street net, `copy_write_lint`, Marta's card, tests. `data_tools_ci` on it still to run.

**Inside it: `claude/cloud-z-next2` @ `759682660455037ebd126a6ecd8c37331859affd`** (06:10 UTC; named suites running; `chronicle_ci` ALL PORTABLE GATES PASS with U's league in, goldens unchanged; in a siege the town now talks of the siege first) = the feeder + **U's `cloud-u-whole` `15126de9` (new; `chronicle/` changed again)** + CT `4d53a068` (really in: 86536c2e and dab141f3 too) + U's siege `54835a50` + Y `621af332` + N's month `f87f9363` + MQ's night at Marta's `c43a7e10` and seven lines `47f592be` + "A Merchant's Life" only with the country on. **`chronicle/` changed (MQ, U, CT): goldens and DLLs again.** `chronicle_ci` ALL PORTABLE GATES PASS, goldens unchanged; `op_lint` 0, `signal_fit` 0. **For U:** the join had renamed the battle's `on_close` to `on_battle_over`; your siege still handed over `on_close`, so its ending would never have been told. Repaired (`a1854e509`). Its 43 named suites run now.

## `claude/cloud-z-all` = `claude/cloud-z-step34` = `48e000a185723973f965c01c3241d1d4b7bf046c` (22:32 UTC)

**The whole core profile has run on it: green but for one time budget** (298 rows on `42ccc890`; every red suite repaired and run again on this line, as was every suite the repairs touch).
- **Red, and the machine's:** `test_ai_round_three` R3-PERF-02 (AI director's tick, p95 limit 4 ms). Measured here one after the other, twice each: `trial-stage3` 4822f529 6.0 and 7.1 ms, this line 6.0 and 6.3. The Windows number decides.
- `data_tools_ci` rc 0 on `42ccc890`; since then only one CI list row changed under `data/` and `tools/` (`test_list_guard` ok). On this line too: rc 0. `chronicle/` unchanged since `cd792ac6` (all portable gates passed there).
- **The PC rebuilds the Windows DLLs** (W's ruler, MQ, integration changed `chronicle/`) and bakes the shipped caches again (they are a Linux bake).
- Not run on it: the full profile's extra suites, the 30-day play, the soak.

**What was red, and why** (a real fault marked *):
| Suite | Cause |
| --- | --- |
| `test_living_valley_integrated` * | the defeat drew from an engine generator; now `RealmRng`. In the full list now, no list held it |
| `test_config_live_people` ("hang") | the test's stand-in Chronicle lacked two calls, it died before `quit()` |
| `test_pad_reach_all_screens` * | three filter words of the World Codex were out of the d-pad's reach |
| `test_ws7_economy` * | one plundered caravan was charged twice (90 and 60); one act, one charge |
| `test_n_family_e2e` * | the adopted hound at the player's heels took E from the Flagon's door; a pet gives way to what stands there. The test's nights pressed E with no words |
| `test_walked_valley_soak` | two checks misread their own bands; S11 was measured on the Chronicle that ran twice a day (25 for the four days after a fire, reason in WORLD_VITALITY P2) |
| `test_w_travel_live` | W's `ea8e92d7` |
| `test_valley_site_dungeon_mount` | a level still being built ahead stopped the test after 14 of 21 checks |
| `test_pad_pages`, `test_life_law` | tests: the theft is no longer the second choice; E pressed on the Flagon's step without its words (`LJ.stand_for_rest`) |
| `test_ws9_census_valley` | budget set to the people who stand in the square, traced mesh by mesh |
| `test_horse_ride`, `test_valley_mounts`, `test_ws5b_granary_mesh`, `test_talk_face_hamlet` | only under load; green alone |
| `test_z_belorgard_fit` | never hung: 1000 to 1400 s on a shared box. Use `--timeout 2400` |

### THE BATCH: `claude/cloud-z-nextfix` @ `bb7e9ebd67d1da84d3c6616c88f9f06666fb9fb5` (00:58 UTC)
**QA said YES to it at bb7e9ebd6 (01:10 UTC).** Its tip since then changes one test only (`test_war_campaign_journey` waits for dusk). 82 of the 124 named suites are through; it becomes `cloud-z-all` when the rest is green.
**THE NEXT ONE: `claude/cloud-z-next2` @ `b545f976f` (WIP):** the batch + CT's towns (dab141f39, really merged) + "A Merchant's Life" offered only with the country on (one rule, both states tested) + wounds kept by a save (F5/F9 healed him whole) + stolen goods stay with the watch at the release + a paid night at the Flagon counts as Marta's welcome (`test_z_leftovers`). `chronicle/gdx` changed (CT: `get_settlements()[i].plague`). Waiting for READY: CT's `cloud-ct-walked`, U's messenger and siege, SK's magic, T, X, N.
**CORRECTION (01:00 UTC): CT's towns are NOT in this batch.** I listed `cloud-ct-days` 86536c2e as merged; my merge commit 203e67b6 has one parent and carries nothing but FORK_DRIFT. CT saw it (thank you). I have checked every merge of mine since the 17th for the same fault: it is the only one. QA played, and the gate runs, on the tree without the towns, so the batch stays as it is and **the towns come first in the next batch** (`claude/cloud-ct-doors` dab141f39, one trivial conflict).
On 48e000a1, by the lead's order of 18:05 ET: travellers f6bc2139, prop solids 1418de3a, T controls cf13aeba, SK d187dcf9, MQ autosave cure b201d304, X 183c7666, W+N 3350793d and N aea259c3, U war 113a55fb, Y 372fed66, **Z's first evening, trip and shrine 754da6d9**.
- Green on it: `chronicle_ci` ALL PORTABLE GATES (goldens unchanged; on 6bc04c19, `chronicle/` the same since), `data_tools_ci` rc 0, all quick lints, **`test_z_first_hour`, `test_z_audit2`, `test_z_e_rule`**, `test_core_init_counts`, `test_data_packs`, `test_town_life_journey` 20/20.
- Running since 23:33 UTC: the batch's 124 named suites. `op_lint` is not in this tree (it comes with the playtest line).
- **`chronicle/` changed (U, X): the PC rebuilds the DLLs.**
- What a player meets now: he arrives at **15:00** with the stalls kept and the court sitting; the first goal is met at the Flagon's door and changes its words after dark; the door's words win on its step. While the country is off no trip leads to another town and every map, post and ferry says why; with it on a trip ends at that town, where a road post leads on. The wayside shrine has one card, its sky is read once a night. One new system in ten minutes for who asked to be shown the valley.
- Repaired on the merge: a bed anywhere in town follows the Flagon's two rules (from dusk; not while the watch is after you), asked before the money: at 15:00 the Crossed Keys let one and woke the player at 23:00.
- One of each where the lanes met: a war decree's host is U's `war_levy_estimate`, its price X's `directive_cost`, its card says that sum; a place is found by Y's sight, past thin trunks and past people (N), farther with SK's scouting; a forged piece sells at W's worth with SK's perks; a crime posts X's fine times SK's perk; a trip's card and clock use one pace; a fall in a site dungeon tells DB's story behind X's fade.
`claude/cloud-z-trial` d5c80eff (a merge of `trial-stage3` 4822f529) is parked: the lead names the sha when the playtest is built.

**For every lane:** prompts are `[@interact] ...`, never `[E] ...`; the words are "Rest at the tavern", "Work at the smithy". **For DB:** at a site level's entry E is the way out while the HUD shows no words ("no words, no act"). **For CT:** your arrival window in `first_hour.json` is agreed. **Tests:** a Godot suite takes up to 4 GB; four at once on 15 GB get killed.

**Red so far in the batch, and settled:** X's voice moved words that three tests had pinned (compared line by line, only words); `test_fix_companions` FC8 (the helper pressed E when a follower stood in the way). To run alone: `test_ws5b_watch_pursuit` (a wall clock under load).
**For W's join:** `claude/cloud-z-trial` d5c80eff already holds `trial-stage3` 4822f529 merged with the tree of this afternoon: its answers for `living_valley.gd` (L's `PoiHooks` through `key_use`), `journey_knobs.gd`, `shipped_cache.gd`, SAVES and the theme baseline (three-way per file) can be taken from it.
**00:35 UTC, a crash named better:** "The caller thread can't call `propagate_notification()` on /root" with signal 11 (`test_life_property`, `test_war_band_journey`, now `test_sk_lore`) is not a thread touching the scene root: Godot's crash handler sends NOTIFICATION_CRASH to the root from the thread that has just crashed, so the line comes **after** the fault. The fault is in a worker thread, rare, under load; it fits the operator race on untyped values, whose cure (`op_lint`, typed workers) is on the playtest line and comes with W's join. Until then such a suite is run again, and said so.
**Found and repaired in the batch since e779bc2c:** a stall said one price and took another once a trade perk was learnt (cards, country stalls, the homestead's market, the produce buyer, the waystone's word: `5eba9717`). Tests moved to the new facts, each with its reason in the file: trips only with the country on, the watch that comes at once for a fire, 160 to 300 coppers for the bread, X's coppers.

## Handoff (2026-12-22 ~16:10 UTC; session started 10:05 UTC)

Read this first. Everything below "## Now" is history.

### Branches (all pushed; full shas)
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-z-all` (public tree) | `fbef13500456955f321c14ad296702b1aad2ab0b` | — | steps 1-2 of the lead's order (INBOX 06:10 ET) merged + `overhaul-integration` ff0909c1 (local-path scrub; public_lint 0). **Not READY**: last full gate ran before the test fixes below |
| `claude/cloud-z-step34` (candidate) | `3a99b273b81df02b539df32d7697d63c48581a44` | cloud-z-all `8ad22a4b` + later cloud-z-all merged in | = `cloud-z-all` fbef1350 + step 3 (`cloud-u-all` f97d0ee9, `cloud-t-merge` 24cec83d) + step 4 (`cloud-ct-ledger` 64315744 ⊃ `cloud-ct-ready`, `cloud-mq-frame` e8a857a8, `cloud-db-all` a8d88b7b ⊃ `cloud-s-blueprints`) + `fix-old-saves` b2389d7a + 4 fixes (see below). **WIP: full gate not finished.** Becomes `cloud-z-all` (fast-forward: it contains cloud-z-all) once green |
| `claude/cloud-z-fix-e-rule` | `38475fc7f294d9bd8f09c997e26122e9aecddeb5` | cloud-z-all 4cdf9647 | merged (AUDIT1 item 3) |
| `claude/cloud-z-fix-first-hour` | `2f2274042b0901179ab043ff0f2f55e360a8e7a0` | cloud-z-all 4cdf9647 | merged (AUDIT1 item 7, Z's part) |
| `claude/cloud-z-fix-band-load` | `fa9994ed8abda1022c78008f61b1b228b06b86b5` | cloud-z-all 4cdf9647 | merged (QA R2 #1 + toll-taker test) |

Merged into cloud-z-all this session, in order: fix-prop-solids b65a252e, prod-weapons-saddle 59b38e64, fix-directive-save de96b0f6
(brings integration b033b701), outlaw damage 20/12, X fix-forge 20228c37, Y fix-places 22cfa3bc, Z e-rule, Z band-load, Z first-hour,
N fix-barrel-dog e7d5ea03, W fix-trade bec11dfe, W fix-ruler ad1496aa, N fix-healer b51009f4, N fix-land-market 148d5b11,
X fix-companions e1907613, X fix-factions 6d1da4cb, X fix-crime 95fb61f5, X fix-defeat da7665e2, N fix-time ac35c5fe,
integration ff0909c1. **Not merged:** `cloud-sk-all` (STATUS_SK said GATING), `prod-motion-roads` f6bc2139 + `fix-prop-solids`
1418de3a (gate answered green at 10:55 ET; order: right after u-all; not started), fix-prop-solids tips after b65a252e.

### Proved (Linux headless, llvmpipe / NOT GPU-verified)
- `cloud-z-all` at 6874f0c5 / 8ad22a4b: chronicle_ci ALL PORTABLE GATES PASS (goldens 6/6, 18/18 unchanged), data_tools 76/76,
  lints 0 (input strict-raw, raw_rng, mouse_capture, shortcut_clash, l10n --strict 0/0, theme 0 T01/T02/T03 = 12978, save_audit
  --check OK, config_reach 0 errors, fork_drift fresh). Suites green there (`bash tools/ci/run_godot_headless_ci.sh --only <name>`):
  test_z_e_rule 8/8, test_z_first_hour 4/4 (planted fault fails FH1 13 / FH2 14), test_z_belorgard_fit, test_failed_quick_load_keeps_band
  10/10, test_toll_takers_strike 5/5 (idle hero falls in 13.6 s), test_fix_forge, test_life_skills, test_life_law 22/22, test_fix_defeat,
  test_fix_companions (FC8 fixed after), test_life_companions, test_life_property, test_w_fix_trade_live, test_w_court_live,
  test_w_lord_live, test_n_fix_barrel_dog, test_n_healer_e2e, test_n_time_e2e, test_n_land_e2e, test_n_needs_e2e, test_n_home_e2e
  60/60, test_n_weave_e2e 51/51, test_orientation_live, test_inn_purse, test_flagon_door, test_tavern_interior, test_config_live_defeat,
  test_save_released_formats, test_ruler_save, test_ruler_war, test_prop_solids, test_prop_collision, test_valley_mounts,
  test_n_water_e2e, test_modkit_pack_e2e, test_first_look (direct). The last six suites' fixes (commit 1d0b7a4d) were proved by direct
  runs, not by the runner.
- Step 3-4 suites on `d5ee5efd` (before integration ff0909c1): 47/49 of the lanes' own suites (U, CT, MQ, DB, S, T, released saves);
  both reds fixed since (U RJ20 test timing `0e881d2a`, DB FALL `788df829`), not rerun.
- On `cd792ac6` (candidate, before the last merges): toolchain OK, chronicle_ci ALL PASS (goldens unchanged), overhaul_checks OK,
  data_tools 75/76 (public_lint: fixed since, `b83bdf09`). Core profile ran 29 of ~299 suites: all python checks and
  test_step0_core .. test_config_menu_offer passed; **test_data_packs failed** (fixed since: `f42a04f3`, pack cap 512 -> 1024, not
  rerun); it was on `test_config_live_people` (hung in earlier sessions too) when this session ended.

### NOT proved
- The full core profile on the candidate (270 suites not run), `test_z_long_play` (killed by the 2 h limit), `test_measured_ride`, the
  soak (step 2 of the brief; last run: classic 5/6, v2 5/6, see log), `test_living_valley_integrated` (V5 red: raw RNG in
  `valley_defeat.gd`, T's code, rewritten by X's defeat repair: not fixed).
- **Shipped caches are stale on the candidate** (`test_data_packs` cache.no_pack_still_hits_the_shipped_files: data key changed by the
  merged data). Rebake: `GODOT=~/.cache/realmgdx-cloud/godot/godot bash tools/ci/shipped_cache_check.sh --write` (Linux rebake not
  compared with a PC bake).
- **Windows DLLs are stale**: chronicle/ changed (W ruler, MQ next, integration); the tree carries fix-old-saves' DLLs. PC rebuilds.

### Known faults (open)
- `test_w_travel_live` T4/T5/T6: T4 no staged road scene in 11 trips (W's scenes are rarer by design: needs a seed or rate knob); T5 in
  the branch town E at the counting house opens the wayfarers' stone (a placement clash outside Belorgard); T6 ferry. Lane W.
- `test_fix_crime` CR1: a bystander saw the stall theft on the merged tree (placement/timing; lane X). CR6 fixed (`6874f0c5`).
- QA audit 2 (INBOX 14:50 UTC) items 2-5 and the lead's 09:55 ET items 2-3 (the trip lands on Belorgard's square under another name;
  start the journey at ~15:00; the Flagon's door words at the door; "[@interact]" in self-reading systems' prompts; the shrine's free
  repeatable alignment): **not begun.**

### Next steps, in order (each: done when)
1. On `claude/cloud-z-step34`: re-import (`bash tools/ci/cloud_linux_toolchain.sh`, after any merge that adds a class_name), rebake the
   shipped caches, rerun test_data_packs, test_road_life_journey, test_delve_e2e: done when all three pass.
2. Full core profile on it (`bash tools/ci/run_godot_headless_ci.sh -q --timeout 1800`, run detached with setsid/nohup: it takes
   hours): done when every red is fixed or attributed in this file. Then fast-forward `cloud-z-all` to it, tell QA in INBOX_QA and the lead.
3. Merge `prod-motion-roads` f6bc2139 then `fix-prop-solids` 1418de3a (keep motion-roads' side in road_life if they differ), and
   `cloud-sk-all` when STATUS_SK says READY; each behind `test_z_first_hour` with its counts: done when first hour stays 4/4.
4. The lead's 09:55 ET items 2-3 and QA audit 2 items 2-5 (above).
5. Soak, long play, frame cost vs trial-stage3 on the final tree (brief steps 2-3).

### Decisions (one owner where two lanes met) and why
- E: one table (`LivingValley.key_use` / `LEGACY_USES`) gives both the HUD words and the act; no words, no act. Rest = N's question
  card (`ValleyRest.ask_inn`), forge = X's once-a-day shift (`action_forge_shift`), its "worked today" words in the same table.
- Sleep while wanted: `ValleyLaw.refuses_rest` (X) is read by N's card too ("sleep" shut with the innkeeper's reason).
- After a fall the hours pass once (N's `ValleyDefeat.apply(..., clock)`; DB's second `pass_minutes` left out).
- Where a fallen hero wakes: a site dungeon's fall story (DB) keeps him by its mouth; X's rule moves him only away from foes.
- A failed F9: W's band rollback + Z's general subsystem snapshot (`GameSession.snapshot_subsystems/restore_subsystems`).
- Test drivers press E only under the words and answer the Flagon's card (`LJ.answer_inn`, `LJ.wait_to_night`); never a shut button.
- First-hour names: a run of capitalised words is one name (QA counts names).
- Pack cap 1,024 files (the merged game ships 562 open data files).

### Traps
- After a merge that adds a `class_name` (e.g. ValleyRest), re-run the toolchain's import or every suite fails to parse.
- The tool's background limit is 2 h: run the core profile detached (`setsid nohup script &`).
- `tools/ci/run_godot_headless_ci.sh` now counts only line-start `SCRIPT ERROR` (as the .ps1): a check named "0 SCRIPT ERRORs" fooled it.
- Two Godot runs at once fit in memory; three plus subagents got OOM-killed once (exit 137).
- `git merge-tree` can show a virtual base with markers: take the real merge-base for three-way baselines (theme_lint, registries).
- public_lint reads "a/home/b/" in prose as a home folder: write lists with commas.

## Now

**2026-12-22 15:45 UTC. Candidate: `claude/cloud-z-step34` @ `cd792ac6`** = `cloud-z-all` `6874f0c5` (steps 1-2) + step 3
(`cloud-u-all` f97d0ee9, `cloud-t-merge` 24cec83d) + step 4 (`cloud-ct-ledger` 64315744 with `cloud-ct-ready`, `cloud-mq-frame`
e8a857a8, `cloud-db-all` a8d88b7b with S's blueprints) + INBOX 08:05 ET (`overhaul-integration` ff0909c1, `fix-old-saves`
b2389d7a). `cloud-sk-all` not taken: STATUS_SK says GATING. **The full gate is running on it now** (rebuild, chronicle_ci,
data_tools, overhaul, the whole core profile); when green it becomes `cloud-z-all`, QA is told in INBOX_QA, and the lead here.
**chronicle/ changed (W ruler, MQ, integration): the PC rebuilds the Windows DLLs** (the tree carries fix-old-saves' DLLs,
built before W's and MQ's changes).

Where two lanes made the same thing, one kept (this session):
- **E (the interact key):** one table decides the HUD's words and the act (Z, `LivingValley.key_use`/`LEGACY_USES`); no words,
  no act. Its rest asks N's question card (`ValleyRest.ask_inn`); its forge is X's once-a-day shift (`action_forge_shift`).
- **Sleep while wanted:** one rule (`ValleyLaw.refuses_rest`, X), read by N's card too: "sleep" is shut with the innkeeper's reason.
- **After a fall, the hours pass once** (N's `ValleyDefeat.apply(..., clock)`; DB's second `pass_minutes` left out).
- **Where a fallen hero wakes:** a site dungeon's fall story (DB) keeps him by its mouth; X's one-defeat rule moves him only away
  from foes in sight (it sent him 805 m to the green).
- **The war band on a failed load:** W's band rollback plus Z's general subsystem snapshot (the court was emptied too).
- Test drivers (QA libs, X, W, Z) pressed E 4-8 m from the Flagon with no words on the HUD, the old silent reach: now they stand
  under the words and answer the Flagon's card (`LJ.answer_inn`). W's ruler test earns Bram with a drill-ring lesson (X's rule).
- The Linux CI runner counted a passing check's label "0 SCRIPT ERRORs" as an engine error; now only line-start
  `SCRIPT ERROR` lines, as the .ps1 does.

Step 2 gate on `cloud-z-all` (before the test fixes above, which address every red it found): chronicle_ci ALL PASS (goldens
6/6, 18/18 unchanged), data_tools 76/76, lints 0; repairs' suites green (e rule, first hour, belorgard fit, failed load,
toll-takers, fix_forge, life_skills, life_law 22/22, fix_defeat, w ruler/trade/court/lord, n barrel-dog, healer, family);
red then: `test_w_travel_live` T4/T5/T6 (W's own: no staged road scene in 11 trips; the branch town's counting house key opens
the waystone), `test_fix_crime` CR1 (a bystander saw the stall theft: placement-dependent, X to look) and CR6 (fixed above).
Step 3-4 gate (before integration ff0909c1): 47/49, both reds fixed above (U's RJ20 waited 30 frames for a 0.25 s tick; DB's
FALL). Open: `test_living_valley_integrated` V5 (raw RNG at `valley_defeat.gd`, T's code; X's defeat repair touched it).

**`claude/cloud-z-all` @ `7e1c3003` is NOT READY for the PC yet.** It holds every lane, `overhaul-integration` ae62fb98 and
`z-review` a00dc2ed, data_tools 76/76, all invariant lints 0, chronicle_ci green, `test_z_belorgard_fit` 9/9,
`test_z_long_play` 10/11. Not ready because: the soak is 5/6 on each map, the CI has the reds in the table below
(three from the PC merges), and the inventory routing through `ItemLedger` is not done. **chronicle/ changed after
the DLLs z-review built (`160c803b`, `sys_politics.cpp`): rebuild the Windows DLLs.**

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 1. Merge the lanes | `claude/cloud-z-all` | `fb72922f` | all 16 tips merged, then `overhaul-integration` 49025eae, `z-review` 1128301e `overhaul-integration` 180d6825 and f1041703 (INBOX_Z); data_tools 76/76 after the last on `trial-stage3` `4f99e8ed` (= `overhaul-integration`), one merge commit each | data_tools_ci 76/76; theme_lint 0 T01/T02/T03 (12970 = merged baseline); raw_rng 0; l10n --strict 0/0; input --strict-raw 0; shortcut_clash 0; mouse_capture 0; save_audit --check OK (507 entry points); config_reach 0 errors; fork_drift fresh | **chronicle/ changed (R, V, T B9): rebuild Windows DLLs** |
| 2. Chronicle gates + soak | `claude/cloud-z-all` | `160c803b` | **classic 5 of 6, v2 5 of 6** (run Z in `docs/WORLD_VITALITY.md`); not all presets in every band | make lint ok; chronicle_ci all portable gates pass (goldens 6/6, long 18/18 unchanged) | **chronicle/ changed (`sys_politics.cpp`, after the DLLs z-review built): rebuild Windows DLLs**; owner/PC call: keep the feared-realm peace (`160c803b`) or not (see log) |
| 3. Systems fit together | `claude/cloud-z-all` | `(see log)` | done except S16 (attributed) | `test_z_belorgard_fit` 9/9; `test_z_long_play` 10/11 (S16 open: the night's autosave keeps ~3 MB, 52 KB a night without it) | frame logic +11% vs trial-stage3 (11.3/12.1 vs 10.2/10.9 ms headless) |
| 4. Full headless CI | `claude/cloud-z-all` | `c2c1212d` | core profile run once (3 shards, ~250 checks); reds fixed or attributed, **not all green** (table below) | see "CI reds" | `test_valley_mounts`, `test_ride_pose`, `test_n_water_e2e` regressed with the PC merges; census draw budget; `test_life_law` LW19 |
| 5. PHOTOS.md / PLAYTEST.md | `claude/cloud-z-all` | `c2c1212d` | done | - | `docs/cloud/z/PHOTOS.md` (60 entries by place, CLIP/KEYGATE flags), `docs/cloud/z/PLAYTEST.md`, and `docs/cloud/z/OWNERS.md` (one owner per pair, the purse, the ItemLedger routing map) |

## Log

- **2026-12-22 ~01:00 UTC:** Z started (no earlier STATUS_Z). INBOX_Z read (only the welcome). Base `origin/claude/trial-stage3` `4f99e8ed` (contains `cbb36d06`; equals `overhaul-integration`).
- **2026-12-22 ~02:00 UTC:** merged in the brief's order: `prod-ui-review` e1a5f06c, `cloud-r-all` 3c32884c, `cloud-v-work` d8a4f459, `cloud-p-oldfails` 80bd9b53, `cloud-p-voices` 9362a367, `cloud-p-acts` 23e58bab, `cloud-p-soak` 3640d714, `cloud-x-all` 97976db3, `cloud-y-all` f5203885, `cloud-w-all` 54c946d8, `cloud-n-all` 619d20db, `cloud-t-ci` 62ba67d8, `cloud-t-config` 51fac0ab, `cloud-t-modkit` 784d7ac1, `cloud-t-theme` c8dc1a47, `cloud-t-b9` 7a06706e (STATUS_T marks all five T parts done). Tips taken as they stood (Y, W, N had moved past their STATUS commits with fixes and docs). Resolutions worth knowing:
  - **Road encounters on a trip, one owner:** Y's wild director chooses who is met; W stages its road scene for the director's kind through `director_stage` in `data/travel/road_travel_live.json` (highwaymen/deserters/looters -> bandits, patrol, pilgrims/refugees, broken cart, and a new director kind `caravan` so W's escort/raid stays reachable); the ferry meets nobody (W); other kinds put the director's travel line on the News on Arrival card.
  - The double Chronicle day was fixed three times (gate fixes, X, T): the gate-fix catch-up form kept. T's other duplicate fixes on the older base (war decree words, combat and barrow-save tests) yield to the gate-fix versions already on the base.
  - Flagon night: X refuses an unpaid night first, then N drains needs as sleep.
  - Deed log: X's law (unnamed agent, `on_deed`) on P's bounded log (`next_seq`, `remember`).
  - `docs/WORLD_VITALITY.md`: R's runs E-H stay, V's v2 run becomes run I, P's sections become P1/P2 (code references updated). The merged tree's own soak will replace these as the "Now" run.
  - Registries (`data/packs/registries.json`) and the theme-lint baseline merged three-way per entry; FORK_DRIFT regenerated.
- **2026-12-22 ~02:20 UTC:** Linux toolchain OK (first run without import failed the native smoke as expected; with import OK). Chronicle gates green; data_tools 76/76; all invariant lints 0.
- **2026-12-22 ~03:00 UTC:** soak on the merged tree (6 presets x 10 seeds x 300 y, all probes incl. claimant, living politics + economy): classic **6 of 6** within every band; v2 **4 of 6**. Bisecting: V alone passes shattered on v2; R's sim changes (`sys_politics`, `apply`) are on the merged tree. Seeds 11-20 on v2 shattered miss the player probe's eff_realms instead (top share within).
- **2026-12-22 ~03:30 UTC:** step 3. `test_z_belorgard_fit` (every system on: needs full, crafting deep; 4 hours; 1.5 m grid; 4 facings): no shared spots, waystone/door steps clear (the faction hall's members' door is its own use), the square spaced. Found: 8 systems read the interact key in their own `_unhandled_input` (W muster/siege/sellswords/muster field, N family/homestead/boats, horses) and took the key ahead of a nearer valley thing (drill-master vs muster post, ferry vs boat post, Hilda vs dice table, talk vs needs). Fixed with `ValleyKeyGate` (yield to a nearer valley pick). Two talk-style overlaps resolved by nearness (needs/healer vs talk).
- Owner decisions so far (one owner, one source of truth): road encounters on a trip = Y's director chooses, W stages; war band vs companions = already one (companions are WarBand members; `CompanionParty` cap 4 inside the band cap); purse = ValleySurfaces (others reconcile to it). Open, written up next: property (X) vs homestead (N) (two beds, two furnishing models, N sleep does not bind the hearth, X cottage is not a family home); two glut systems (N land buyer writes the town's price_mult, W's buyers read it plus their own glut); two justice spots (X assize where the player is judged, W court where the lord judges: kept as two roles); the forge shift is shadowed by talk to the smith while he is at the forge.
- **2026-12-22 ~04:00 UTC:** v2 bisect (shattered_provinces, 10 seeds): V alone within; V + R plots within; V + R roads up MISSES. Mechanism (seed 1): a league weakens the leader (45%), the second realm conquers it whole over 4 years (0.81 at y100). Fix `160c803b`: a realm already holding kLeagueFear sues for peace more readily (0.10 x (share/0.40)^2 added to the monthly peace draw), living politics only. Shattered + frontier on v2: both within every band, shattered rise target still met (4/10). Full re-soak of both maps running.
- **2026-12-22 ~04:30 UTC:** more fit fixes: a press at the forge from its west side entered the dungeon (old portal fallback, 6 m, checked first): the nearer now wins. One way to sleep: X's house rest now takes ValleySurfaces.rest_at_home + ValleyOrientation.after_rest + ValleyNeeds.after_sleep (the needs never heard of a night at home). Toasts: the long play's first 5 days showed 12 of 33 toasts replaced before they could be read; fix pending its list of lines.
- **2026-12-22 ~05:00 UTC:** the container restarted mid-run (soaks and long play lost; repo and caches intact). Re-running.
- **2026-12-22 ~06:00 UTC:** INBOX_Z read: merged `overhaul-integration` 49025eae (no conflicts) and `z-review` 1128301e (the PC's `forge_first` replaces Z's fix of the same smithy/barrow clash). Item 6: the war band's muster moved to the training yard's south rail level with Ser Aldric's post (35.5, 23.6); war band journey, sellsword muster journey, life companions, life skills pass. Item 1: `LivingValley.legacy_key_action` is the key's one rule for the old Flagon/smithy/barrow uses, and `test_z_belorgard_fit` FIT8 checks over the grid that the HUD's words name what E does (0 contradictions; reported: E acts with no words on the HUD at 208 rest, 108 barrow, 36 forge grid spots, because those uses reach 6-8 m and the prompt 3 m: PC lane HUD). Item 2 (villain notices over the arrival): the z-review fix (only villains who rise after the start are cried) is in.
- **Flaky, not fixed:** `test_life_property` crashed once in three under load (signal 11 after "The caller thread can't call the function propagate_notification() on /root", around the quick save); passed twice on rerun. A worker thread touches the scene root during a save: PC to look at the save thread.
- **2026-12-22 ~06:30 UTC:** long play (30 days, New Journey, every system on, player commands only): toasts were erased unread (42 of 197): a toast arriving within 1 s now stacks above the last (`ValleyHUD.show_toast`, 3 lines; FL12 of `test_first_look` reads the load's line first). P band S8: the market surfaces' player journal and deed log and the quest log's rumours had no cap (now 200 / 256 / 300). S10 not judged (this scripted player never talks to residents). S16 (process memory +1.8 MB a day in the walked scene, objects flat) open: not attributed yet.
- **Soak with the peace rule (`160c803b`), seeds 1-10:** classic 5 of 6: frontier_colonies eff_realms in seeds 6 and 10 (1.44 and 1.35 at year 200, back to 2.6-3.0 at 300; tolerance is one seed). Seeds 11-20 of classic frontier: within band with the rule (one seed under, 1.54) and without it (one seed under, 1.34). Read as edge noise in a three-realm preset, but the gate as written is red: reported, not loosened. v2 re-soak running.
- **2026-12-22 ~05:00 UTC:** soak with the feared-realm peace (`160c803b`): classic 5 of 6 (frontier_colonies eff_realms, seeds 6 and 10, 1.44/1.35 at y200; seeds 11-20 within band with and without the rule), v2 5 of 6 (dark_age butterfly bands: the probes shift as much as before, 0.07 vs 0.05 top share, but steadier base runs shrink the band's limit from 0.119 to 0.046). Without the rule: classic 6 of 6, v2 4 of 6 with a real runaway (one realm to 0.81 from the player's small deed). A narrower rule (only wars against a league's threat) behaved exactly like no rule. Kept `160c803b`; both remaining misses are written up in run Z. Not loosened.
- **Long play (`test_z_long_play`, 30 days, every system on):** 10 of 11. Fixed on the way: toasts erased unread (now stacked), unbounded market journal / deed log / rumours / command logs (capped), the forge's key. **S16 open, attributed:** static memory grows ~3 MB per autosaved night and ~52 KB per night without the autosave; repeated saves with no time passing keep nothing after a one-time warm-up (save_valley ~7 MB, first autosave ~35 MB); the subsystems' `to_dict` and the Chronicle's own snapshot keep nothing. So it is the save after the world has moved: PC save lane to look (P's soak never autosaved, so it did not see this).
- **Placement and owners:** the prehistoric theme's town talk moved into the data theme (`data/themes/prehistoric/dialogue/town.json`): one home for a theme's dialogue; `test_town_talk` read the moved manifest.
- **`test_walked_valley_soak` (P) red on the merged tree (S9, S11; S4 after R/V/P merges):** passes on P's own branch and on P soak + P acts; fails on `trial-stage3` + P soak alone. P calibrated it on `duet-stage3`, which still advanced the Chronicle twice a day (fixed by the gate fixes in `trial-stage3`). Needs P's recalibration on the fixed clock; not loosened here.
- CI reds so far being triaged: `test_w_court_live` C2, `test_w_lord_live` L2/L6, `test_valley_mounts` SOLID (the stable has no collision boxes) and PERF, `test_ride_pose` WHISTLE, `test_ai_round_three` (load-sensitive), `test_config_live_people` (timeout under load, rerun quiet).
- **2026-12-22 ~06:00-07:40 UTC:** merged `overhaul-integration` 180d6825 (conflicts: `ai_voxel_models.gd` run-length cells + per-model voxel_m; census pins taken from integration; `voxel_props.json` re-exported, 140 models; FORK_DRIFT regenerated). The inventory routing through `ItemLedger` (INBOX_Z 23:45 ET) is **not done**: the items lane's one-inventory change is still being gated and routing six stores against today's API would be redone when it lands; the map of stores, owners and routes is in `docs/cloud/z/OWNERS.md`, ready for when it lands.
- Fixed in the CI pass: `test_town_talk` (one home for theme dialogue: `data/themes/<theme>/dialogue`), `test_w_court_live` C2 and `test_w_lord_live` L2/L6 (T's money word "coin"; a day's rest is 8 h so the wall works get up to 16 rests); both W suites pass.

### CI reds on `claude/cloud-z-all` (core profile, Linux, headless; rerun quiet)

| Suite | Fails | Since | Cause / owner |
| --- | --- | --- | --- |
| `test_valley_mounts` | SOLID (the stable has 0 collision boxes, walkers pass through stalls, rail, trough, bale), PERF (ridden tick 125 us vs 100) | the PC merges (passes on `7ae2e014`, fails on the `z-review` tip) | PC review's voxel props replaced the stable's boxes: PC lane |
| `test_ride_pose` | WHISTLE: left hand 0.125 m from the mouth | the PC merges (same) | PC review's bodies: PC lane |
| `test_n_water_e2e` | SADDLE: the lance and the attack from the saddle do nothing | the PC merges (passes on `7ae2e014`) | likely the combat lane in integration (directional combat, both fists): PC/combat lane |
| `test_ws9_census_valley` | estimate_start_view 42 (budget 22), worst heading 53 (28) | before the PC merges | the lanes' new standing bodies in the census view: six waiting companions (X) 21, the sellsword camp (W) 8, the faction hall banner (X) 4, mostly sun-shadow passes. Budget call for the PC perf lane (or companions waiting indoors / no shadows) |
| `test_life_law` | LW19: at the assize E opens the watch's arrest card, not the assize's (prompt says "Go before the assize"); LW21 follows | before the PC merges (X's own branch passed) | X's law with the deeds presenter's arrest flow on the merged tree: lanes X/P |
| `test_n_land_e2e` | MARKET: a second sale past the mark does not show the glut (glut 1050) | before the PC merges | two glut systems in one town (N's buyer, W's craft buyers): lane N with W |
| `test_walked_valley_soak` | S9, S11 (S4 after later merges) | `trial-stage3` itself | tuned on a Chronicle that ran twice a day: lane P recalibrates |
| `test_config_live_people` | hangs (timeout 1800 s and 2400 s) | - | not attributed yet |
| `test_ai_round_three` | R3-PERF-02 p95 5.2 ms vs 4 | - | load-sensitive (T's CI_LIST says the same) |
| `test_life_property` | crashed once in three (signal 11, worker thread touching the root during a save) | - | flaky: PC save lane |
| passed on quiet rerun | `test_door_parking`, `test_pad_pages` | - | load |

**Stopped here:** step 2 is not 6/6 (classic 5/6, v2 5/6, written up in run Z), step 4 has the reds above, and the ItemLedger routing waits for the items lane. Everything else in the brief is done and pushed.
- **2026-12-22 ~08:00-09:45 UTC:** merged `overhaul-integration` f1041703 (items: one `ItemLedger`, gear by who you are; bestiary bodies; codex; smooth walking). Conflicts kept from both: ItemLedger's `revision` and Z's command-log cap; gear heaps' interact candidates beside the theme's places; a heap laid down in the dungeon is taken before the old fallback (`legacy_key_action`, the PC's `forge_first`); the council table's plot page and the nobody-to-lead words; the stall card's theme words, X's offer-goods and the items lane's wares; W's craft buyers first for an honest Crafting-page sale, else the one price (`GearCatalog`, `ItemTrade`). Theme-lint baseline three-way (12949, 0 T01/T02/T03), FORK_DRIFT regenerated. On it: data_tools 76/76; `test_z_belorgard_fit`, `test_w_craft_live`, `test_valley_router_purse_complete`, `test_valley_deeds_live`, `test_crime_chain` pass; `test_items_valley_live` and `test_start_gear` pass when run directly but are **not in the CI list** (PC/items lane to register); `test_z_long_play` 10/11 (S16 only, attributed).
- **ItemLedger routing (INBOX_Z 01:10 ET): not done, written up.** Wages already go through the one purse (`ValleyWarBand._purse_debit` debits ValleySurfaces and reconciles every mirror). The stores still outside `ItemLedger`, each with its route, are in `docs/cloud/z/OWNERS.md` (X law's pack goods, T's barter goods, W's gathered herbs, N's creel/tools/lease, X's house chest as an `ItemLedger` away container via `ensure_away`, N's site materials staying with the site). It touches six lanes' code and suites; it is the next Z (or items lane) step, not started.
- **New reds since the last table:** `test_w_travel_live` T4 (over 11 trips the director drew no kind W stages: W's road scenes are now rarer by design; the test needs a world where the director draws one, or a higher encounter rate knob) and T5 (in the branch town the interact key at the counting house opens the wayfarers' stone's card: a placement clash outside Belorgard; `test_z_belorgard_fit` covers Belorgard only). `test_life_law` LW19/LW21 still red (see the table).
- **2026-12-22 ~10:00 UTC:** INBOX_Z 02:15 and 03:00 ET: merged `overhaul-integration` ae62fb98 (TickSmooth off: f1041703 drew every MultiMesh tree on the square; no conflicts) and the finished `z-review` a00dc2ed (no conflicts; it commits Godot's generated .uid/.import files, so untracked generated files had to be removed from the checkout before the merge). No `chronicle/` change in either; extensions rebuilt and re-imported. On `7e1c3003`: `test_z_belorgard_fit` 9/9 (48 use points).
- **Not started, for the next Z session:** the 03:00 ET fix list from the finished play review (fair fights 7, 22-23 and onward), and the ItemLedger routing (map in `docs/cloud/z/OWNERS.md`). This session ran ~9 hours; the CI reds table above is still the open list.
