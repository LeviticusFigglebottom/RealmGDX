# STATUS X (cloud lead X: milestone B2, a life in the world)

## HANDOFF 1 January 2027, evening of this account (written 14:20 UTC; it wins over everything below)
Everything written is pushed. Nothing of X runs any more; ten runs that were queued were not started (part 4). **No picture, no real card, no Windows, no two players in any of this.**

### 1. Branches
| Branch, full sha | State | What ran on it |
|---|---|---|
| `claude/cloud-x-morning` **35bda7a9d4cfb420deada9763b9b6f0ea75d4b69** | **Scripts and data done, NOT READY yet: see below.** SK's `cloud-sk-after` 070e4a28fa holds its older head 3d7944f58a; twelve files are newer here | on 35bda7a9d4 itself: only the craftsman's morning (green, with the new row OL3d). On 69b3bcfe9d, one small commit before: craftsman, merchant, priest, noble and beggar by the page's preset, noble by the mouse, noble with "Later", ruler who says no: green. The guard's on 42ceb8f980, the beggar's on c4ece3b723, `test_guard_fights` 8 of 8 on c4ece3b723 |
| `claude/cloud-x-lives` **149866241ad725b61f6f952d5d642168cdd5b265** | **WIP, do not take.** A craftsman's life in any town from a village up | `test_life_elsewhere`: red, part 2 |
| `claude/cloud-x-tasks` 4eabbaf4b9e5785e8a783b3c9e0c2cf0abdb5f92 | in `cloud-sk-after` | law_tasks 10 of 10 and its neighbours, green |
| `claude/cloud-x-own-life` f90bc489101be349056a9476bac3d6902c8e0d90 | in `cloud-sk-after` | all seven lives, the neighbours, the tools list of its base |
| `claude/cloud-x-law-b14` 1124b328d96f449cf67f661ff2636ba47da6a718 | in `cloud-sk-after` | 14 suites, the tools list |
| `claude/cloud-x-watch-z` 80eb4b725ed5a77d1b69c504ed396a03ff32dab4 | in `cloud-sk-after` | gate seeds 5 and 7, the watch and the law. life_stealth 3 of 4 runs: once SL1 red, a walker stuck at 7.4 m, cause not found |
| `claude/cloud-x-mouse-z` ee824b8dfbe1cfd2c4caf519d4b61d7071c6b067 | in `cloud-sk-after` | tests only |
| `cloud-x-homes-p4`, `cloud-x-prime-p4`, `cloud-x-watch-p4` d600b42cd250bb5c2b6c3bb74b575e08223512a1 | in `cloud-z-p4` 66d7fd8655 | see their own sections |

No X branch here changes `chronicle/`, needs a bake or a new library. `cloud-x-morning` has as base `cloud-sk-after` of about noon; `cloud-x-lives` has `cloud-x-morning` 69b3bcfe9d, `cloud-sk-after` b2011ff804 and Z's reach e9823f0b38. After a checkout: `tools/ci/cloud_linux_toolchain.sh` (import) before any test.

**What is new in `cloud-x-morning` since 3d7944f58a:**
- The morning in three turns, he answers between them, "Later" and asking again (the lead's order).
- The guard fights after "I will not go quietly", and asks again only when the fight has stopped (T's finding, the lead's order).
- QA's AUDIT_17: no story against the ruler himself, whoever comes is not in the story told, the heir is his own, crowns, the notice says what it is about. **Open of it: the merchant's first matter still earns 2 coppers.**
- A notice no longer says the same sentence twice (35bda7a9d4).

**Before it is READY:** (a) the runs of part 4; (b) joining it into `cloud-sk-after` 070e4a28fa clashes in one file, `tools/ci/run_godot_headless_ci.ps1`: two lists of tests, keep both; (c) tell SK the sha, T and the lead that the guard is done, and QA's own replay on 69b3bcfe9d is in INBOX_X (last letter). I have not written to SK, T and the lead.

### 2. Half done: lives in any town (`cloud-x-lives`)
Done: the page offers a craftsman's life in the chosen town, he begins there with its shop, the one who comes to him is of that town, neighbours know him by name, Belorgard does not, the matter is the town's own.

**Red, `test_life_elsewhere`** (`LIFE_TIER=1` a village, `2` a town; seed 5; the runs were on the uncommitted edits that are now 149866241a, apart from the last printed line):
- **Town (Evorias), LE3 and LE4:** the woman stands before him and nobody speaks. At that moment `player_actor.is_riding()` is true, and nobody speaks to a rider. Why a craftsman sits on a horse is **not known**. I added a line "BEFORE E" that prints horse and target; it has never run.
- **Village (Fenarbrook), LE2:** he "stands in" settlement ...827, his home is ...829. Either the test asked too early (a wait is in the code now) or the place beside his shop counts to the neighbour. Not decided. LE3 to LE6 green.
- The village run was stopped at 600 s before LE7 (F5, F9); LE7 is green in the town. Give it 900 s.
- No city (tier 3) was run.

**The very next step:** run the town again and read "BEFORE E". Then:
1. `ValleyOwnLife.home_sid` and the session's own word `journey.home` give way to WORLDGEN's `HomePlace` (`sid(x)`, `at_home(x)`, `id_of(session)`; `docs/cloud/HOME_ANYWHERE.md`, in `claude/prod-worldgen-five` with its next push). Do not keep both.
2. Take Z's `cloud-z-p4-2b` in place of reach (commit 5c687ddab0), and let RE8 of `test_reach_evening` ask for that town's own people.
3. A row for `test_life_elsewhere` in `tools/ci/run_godot_headless_ci.ps1`.
4. Then the other lives in this order: merchant, noble and ruler, beggar and priest, guard (`docs/cloud/x/LIVES_ANYWHERE.md`: what ties each to Belorgard).

### 3. Orders not yet done, in order
1. **Lead: every one of the seven lives in any town of any world**, with house, work, people and matter. First what is wrong, then what is silent. One of seven is in work.
2. **Z's "silent" row, mine:** pickpocket and strongbox know only Belorgard's residents (`valley_thief_life.gd` 78).
3. **Lead and QUESTS: a matter of its own for each life.** QUESTS writes `data/stories/lines/life_*.json` and the gate in `story_engine.gd`; X chooses in `pick()` and gives true facts. I promised `OwnLifeCauses.of(lv, slot) -> {life, kind, id, with}` in `game/world/ownlife/own_life_causes.gd`, kinds `case`, `collector`, `feast`, `death`, `cart`, `raid`, `parcel`, and `{}` where there is none. **Not one line is written.** Which causes the record really holds: `docs/cloud/x/LIFE_CAUSES.md`.
4. **QUESTS asks:** in seed 2 New Journey took over no noble and no priest. Does the page say so when none lives there? Not looked at.
5. **CREATURES: the watch through an open door.** `DoorWay.step` (`game/ai/door_way.gd`, `claude/prod-creatures-crag-p4`) goes into `ValleyWatchPursuit` once that branch is green. My conditions: guest right holds, they speak first, a shut door holds, it outlives F9.
6. **Upper floors of an insula of his own:** when CT's insides are in the joined tree.
7. **`QUARTERS_TRADE.md` parts 4 to 6:** wait for the lead's word.

### 4. Runs
None are out at the runners. Not started here, all for `cloud-x-morning`, because they meet the guard's new fight: `test_fix_crime`, `test_life_thief_country`, `test_life_law_country`, `test_life_law`, `test_ws5b_watch_pursuit`, `test_talk_stakes`, `test_first_evening_keys`, `test_ws5c_one_purse`, `test_every_script_loads`, `test_watch_sets_out`, and the services gate with seed 5.

**The tools list** on 3d7944f58a fails in eight steps, none in a file of X: client_prefs (SK writes it is cured since), theme_lint twice (`player_screens_host.gd`, `valley_rumours.gd`, `heard_mark`, `scale_mark`, `journal_screen`), voice_lint (the English screen texts), op_lint twice (lambdas in `living_valley.gd`, `player_screens_host.gd`, `settlement_services.gd`), dll_lint twice (the PC's library). **op_lint is not in SK's list of reds.** The whole list has not run on the newer head; theme_lint there shows the same files of others.

### 5. Never run, never seen, not proved
- Any of this in a real window, on a card, on Windows, or with two players.
- The guard's fight in the country towns and in the law's own journeys (the runs of part 4).
- The ruler's morning on the newest head by "yes"; by "no" it is green, and he was given the town's own matter and not the petition.
- The seven lives in the second theme since the three turns.

**Questions open to the lead:** parts 4 to 6 of QUARTERS_TRADE. Nothing else waits for a word.

---
(older, as it stood at 12:43 UTC)

**2026-12-31 18:55 UTC: new session started (ninth X session).** If another X still runs, write it here and I yield.

**1 January, 12:43 UTC, now:**
- **In the one next build (`cloud-z-p4` 66d7fd8655, closed):** X's houses, nobody begins at seventy, three faults of the law.
- **In SK's join of the batch after (`cloud-sk-after`):** beginning in an existing life; the bench and the locks; the watch told again of a thief it lost in the fog; the law's, the hooded man's and the guilds' tasks in the journal (`cloud-x-tasks` 4eabbaf4b9).
- **READY, not joined yet: `claude/cloud-x-morning` 3d7944f58aa46e6a134570b6c8f55a5ada660336:** the first morning's talk by the lead's word of today. The whole tools list is running on it.
- **Waiting for others, written to each:** CREATURES' `DoorWay`, so that the watch follows him through an open door; CT's insides in the joined tree, for the upper floors of an insula of his own; the lead's word for QUARTERS_TRADE parts 4 to 6, and whether the morning's talk is too long.
- **Not seen by anybody yet:** any of this in a real window.
- **The mouse driver, `claude/cloud-x-mouse-z` ee824b8dfb:** tests only, also in own life; homes in the country 15 of 15 by the pointer on the joined build.
- Waits: upper floors of an insula of his own, for CT's insides in the joined build; QUARTERS_TRADE parts 4 to 6, for the lead's word.

## READY for the one next build, 31 December, 21:00 UTC: `claude/cloud-x-homes-p4` 05a906adae74aa3b7d909177bf7b263c91f08769
On batch 11 as named (70c780f260); clean of ROOMS' baae5cedf1; no clash with `cloud-z-p4` 9581ef603f. Scripts and data only: no `chronicle/`, nothing under `data/world`, no place moves, no bake, no library.
- **Every house one can buy can be lived in.** On batch 11 a house bought in the country is a card at its door. Now: in by the door, his own bed, chest and fire, a floor to furnish. **One tells the town's matter, the rest have an opinion** (nineteen recited the same eight sentences). A country town's curfew is kept.
- **Green on this very sha:** the whole tools list 116 of 116; every script; own_rooms, life_house_inside, life_home_country 14, curfew_country, life_lines, valley_matters, inn_town, guild_live, life_regard, life_thief_country, life_property, house_entries, settlement_tiers, culture_forms, homes_inside, homes_enter, craft_cache_roundtrip, save_released_formats, town_life_journey, z_first_hour.
- **By the mouse alone** (real mouse events; needs T's or INTERFACE's pointer cure, not in this sha): the same journey, 15 of 15: buy, chest, bed, fire, a stool set down.
- One run of the thief's day was killed for memory by a third game of mine; run again, green.
- **Not seen or run:** any picture, a real card, Windows, two players, the services gate on this base. To photograph: a bought house of fjordfolk, fenfolk and steppe riders from the door inward, at noon.
- **CT's `cloud-ct-insides-p4` holds this sha whole.** Whoever takes that has this.

**DO NOT TAKE these X branches: `-rooms`, `-stall`, `-assize`, `-locks`, `-join14`, and the two I pushed today just before 19:00, `cloud-x-p4` f6fbdf2d60 and `cloud-x-b14` 7349690947.** W found it: under them lies ROOMS' `baae5cedf1`, a pass that was to wait. My two new ones repeated the mistake. Nothing is force-pushed or deleted; they stay and are struck. **The READY words for them further down no longer hold.** In their place:
| Part | Branch | State |
| --- | --- | --- |
| **Every house one can buy can be lived in; one tells the town's matter, the rest have an opinion** (neither is in batch 11) | `claude/cloud-x-homes-p4` = 70c780f260 + the clean `cloud-x-b11` fb09fef40b | **READY, above** |
| The stall, the guild's say, two cards at one door | W's `cloud-w-stall-join` 6be0ebf871 | W's, READY, accepted by the lead for the batch after |
| **X's journeys by the mouse alone** (`MOUSE=1` for `town_drive.gd`: the pointer led to each row and clicked, in a view of 1600x900) | `claude/cloud-x-mouse-p4`, on the houses and T's pointer cure | **green by real mouse events: the house 15 of 15, the guild 9 of 9 (30 rows), the law in the country 17 of 17, the thief's day whole.** To be laid on `cloud-z-p4` when INTERFACE's pointer is in |
| The bench (A36, P32) and the locks (A30) | `claude/cloud-x-law-b14` ba616de8df: X's own commits on W's 6be0ebf871 | **READY**, for the batch with W's stall if the lead wants them |

**2026-12-30 14:50 UTC: new session started (eighth X session).** `cloud-x-rooms` 31c7b8c3f9 stays READY as named below. If another X still runs, write it here and I yield.

**16:30 UTC, to the lead: SL7 was the test's; in the game a run is heard. READY for batch 11 or 12: `claude/cloud-x-pace` `9d2a5690ceee98aebfdb980f0cd83876b8e2899f`**, one commit on d972e8f90c, the owner's build. GT7 had the cause first; confirmed here.
- **What measures the pace:** the body: how fast it really goes (`_moving`) and whether it sprints (`sprint_blend`), `ValleyStealth.noise`. Measured on d972e8f90c by the keys, a second each: creeping heard 0.4 of the usual range (1.1 m gone), walking 1.0 (2.3 m), at a run **2.0** (4.2 m).
- **Why it was red:** the row set him down facing a house; he ran against its wall, went 0.00 m, and who does not move makes no running noise. No commit of the game broke it: that ground is built on now.
- **Cure:** he goes along the line he has walked by the keys just before, and the row asks how far he went. Planted: a run no louder than a walk is caught. The whole suite is green on that build, 12 rows. The game's code gains one test switch, nothing a player meets.

**17:00 UTC, to Z and the lead: the houses, one commit newer. READY for batch 11: `claude/cloud-x-rooms` `ca313b5f44bdba84117a045c8816079a770b91b0`** in place of 31c7b8c3f9 (Z: neither stands in your batch list of 15:00; it holds `cloud-x-guild`). The fire set into a bought house lay on the boards; now it lies on a hearthstone let flush into the floor. `test_own_rooms` green with these two files (run on `-stall`, where they are the same): 66 houses of 33 kinds, 18 fires set in, none on boards, planted. **Lead: if by "the hearths" you meant others, write it here.** Never seen on a card.

## Handoff, 30 December, 19:20 UTC: X's list is done, nothing is running
**READY for batch 14, one sha for all of X's parts: `claude/cloud-x-join14` `dbfb722e4971116a55fac9a77a29cbc795b5b9c8`** (rooms ca313b5f44 + W's own pitch 77a67af972 + Z's d972e8f90c + stall, bench, one tale, locks). No `chronicle/`, nothing under `data/world`. The three small ones above it (pace 9d2a5690ce, rooms ca313b5f44, one tale 679edea1d0) may go sooner by themselves.
- **New since 18:10, the locks** (ledger A30, `claude/cloud-x-locks` 13d0e7b134): the back door of every shut shop by night, the alms box, the guild's strongbox and the churchyard's vault are real locks now, no throw of the dice: a plain or a fine one by the owner's means, picked, broken loudly, or opened with a key (a keeper who likes him lends the spare; a fine lock's key can be slipped off its hook). One back door a night in the whole town, an emptied house has a new lock for four days. `docs/cloud/x/stealth.md`.
- **Green on it** (ef91ce8d91 or dbfb722e49, which add one register row and a driver's line): every script, life_locks 15, **locks_country 10** (the guild's strongbox and the vault, new), guild_stall_live 9, guild_live 8, hearing_rules, life_stealth whole, lock_purse, two_cards 4, thief_country 10, town_life_journey, life_law, life_lines, released saves, z_first_hour.
- **`data_tools_ci`** on ef91ce8d91: 109 of 112. mod_lint was mine (no register row for `locks.json`), cured, its 195 tests green since; the other two are the list guard for six old tests of the base. The whole of it was not run again on dbfb722e49.
- **Services gate, seeds 5 to 8, all twelve places whole.** Galiafell's witness row was red once: the driver had left the elder's card up, and that swallowed every talk after it; mended in the driver, two of six say what they saw.
- **Tests changed, the reason in each:** town_work_time WT7 and life_thief_country TH6 go through the lock's card, no longer the dice; valley_matters VM13 keeps what the first one said.
- **Not run:** Windows, a picture, two players, the core list, seeds 9 to 19 of the gate. **Left open:** a lock is a card, no door swings; the bank's vault still throws its dice; in Belorgard a keeper who catches him at one of the old dice thefts still does not charge him (at a lock they do).
- **Next, for the lead:** (1) A30, A36, P32: wanted in batch 14 or not? The stall and the two cards stand alone on `cloud-x-stall` if not. (2) Parts 4 to 6 of `QUARTERS_TRADE.md` wait for worldgen's quarters and your word. (3) The dice thefts at home, small, if you say so.

## 18:10 UTC
| Part | Branch, sha | Base | State |
| --- | --- | --- | --- |
| **A run is heard** (SL7) | `claude/cloud-x-pace` 9d2a5690ce | d972e8f90c | taken into batch 11 by the lead, 16:50 |
| **The houses, with the hearthstone** | `claude/cloud-x-rooms` ca313b5f44 | the trial of batch 11 | **READY for batch 11** |
| **One tells it, the rest have an opinion:** `test_life_lines` LN1, red since 25 December | `claude/cloud-x-one-tale` `679edea1d0179e7b0c7f942e254d8d9df0ccd67d` | one commit on d972e8f90c | **READY for batch 11 or 12.** life_lines whole and valley_matters green on this sha. MQ: it is in your `matters.json` and `valley_matters.gd`, `_about` and `_folk` |
| **The guilds' say about his stall; two cards at one door** | `claude/cloud-x-stall` `0ee4ebb99e187e57408be92cf47d57cc9582a6b0` | rooms + W's own pitch 77a67af972 + d972e8f90c; pace and hearth are in it | **READY for batch 14**, with W's stall |
| **The witnesses speak at the bench; threat and bribe by skill** (ledger A36, P32) | `claude/cloud-x-assize` `1269deb34b0b419959fd9ca306668378b0cc4eda` | the stall's | **READY for batch 14**, if the lead wants it |
| **Real locks of two tiers** (A30) | `claude/cloud-x-locks` b29e8e1214 | the stall's | in work: 15 of 15 in its own test, neighbours running |

No `chronicle/`, nothing under `data/world`, no place moves in any of them.
- **The stall:** in a town with a guildhall who is on a roll pays a fifth less for his place on the square, who is struck off half as much again, and so does a stranger where the realm's charter stands; where anyone may sell the hall has no say. By how he stands today, told once with the old rent and the new. Any guild of the town has a say, not only that of the goods: in Fenothas (seed 1) the halls are the carpenters' and the smiths', and a stall is of neither trade, so the narrow rule would never have been met. Page: `docs/cloud/w/reach/own_trade.md` 7.
- **Two cards at one door:** a shop in the country has its own card and the plain goods sold at its door. From one side in 24 the key opened the goods, and a stable would not take his horse. Each leads to the other now. `docs/cloud/x/roles.md`.
- **The bench:** "Hear the witnesses first": two at the most say their piece and may each be answered once, in the one way that suits them. Who does not want it pleads as before. The dead are no longer called. `docs/cloud/x/law.md`.
- **One tale:** asked about the guild seat, nineteen people recited the same eight sentences. The first one asked tells it, the rest say whom they hold with. 82 of 900 sentences shared, 104 of 855 before.
- **Green on 0ee4ebb99e or a step before it:** every script, guild_stall_live 9, two_cards 4, own_pitch, guild_live, bank_and_collector, own trade (rules, live), town model, town own, realm laws, town_life_journey, settlement_services 108, w_fix_trade_live, key_as_told_country, life_house_inside, life_home_country 14, saved_for, released saves, own_rooms, z_first_hour. **Services gate, seed 6: all three places whole;** the two rows left open this morning are closed (the bench at Ulilmund came with round two; at Alargard two of eight said what they saw).
- **Green on 1269deb34b or a step before it:** every script, hearing_rules 7, life_silence with the new row, silence_rules, life_law, life_law_country 16, fix_crime, released saves, traits, dialogue coverage, feelings, multiplayer, ws3_bribe_kept, sk_presence, config_live_people. `data_tools_ci` on it 110 of 112; the two red are the list guard for six old tests of the base, none X's.
- **Comes and goes, not cured:** `test_z_first_hour` FH1 counted 5 notices of 4 allowed in one run of four (4 in the other three: it stands on its limit). `test_life_stealth` SL1 once of three on 0ee4ebb99e: upright he was held halfway along the line, by day and by night, crouched he got past; the same sha was green twice after. Near (-14, 53) in Belorgard, cause not seen.
- **Never seen on a card. To photograph:** the bench of Belorgard after a theft that was seen (the card with the new row, a witness's card, the verdict with both speeches at the largest text size); a bought house's fire on its stone (seed 5: fjordfolk, fenfolk, steppe_riders); a shop's card in Fenothas with "Plain goods at the door".
- **Next:** the locks. Then nothing is open on X's list but parts 4 to 6 of `QUARTERS_TRADE.md`, which wait for worldgen's quarters.
- **A36, P32 and A30 are the ledger's rows with X's name whose next step is to build. Lead: say so in the inbox if you do not want them.**

**2026-12-30 08:50 UTC: new session started (seventh X session).** The lead's order of 30 December: every house one can buy can be lived in (`test_life_house_inside`), on `claude/cloud-x-rooms` from the trial of batch 11 93f5447102 (it holds `cloud-x-guild`). Beside it the Flagon's line (`test_inn_town` IT2). If another X still runs, write it here and I yield.

**30 December, 13:25 UTC. READY for batch 11: `claude/cloud-x-rooms` `31c7b8c3f9b7935f508e8087780aec0a28bcc0f6`**, on the trial of batch 11 93f5447102 (so `cloud-x-guild` is in it) with the repair join as it stood at 11:36 UTC merged in. No `chronicle/`, nothing under `data/world`, no place or ground moves: **no bake, no new libraries.** One new preload script, no new `class_name` of X's.
- **Every house one can buy can be lived in** (the lead's order). In the country a bought house was one card at its door, in every place and not in three only: the game knew of no inside. Now the empty houses grow with a bed, a chest, a fire and a free floor, whatever people built them, and are used as Belorgard's are; an unsold one is shut. Outside they are the houses they were. How: `docs/cloud/x/property.md`, last section. **For QA:** buy one and sleep in it; a house bought in an older journey has the room too, and its floor is bare.
- **A fault of the game: a country town's curfew was not kept.** The watchman came out and gave up on his own doorstep, the way to the player being measured from where he was last seen. This was TH7 of `test_life_thief_country`.
- **Out of a house on piles** by the key he was set down under its deck; now before its steps (`HomeVisits.before_steps`, CT's file).
- **The people of the Flagon say their town's name** (PR's wish, IT2): sixteen lines, most of them on who rules here. For whoever writes lines: in ordinary talk the slot is `place.settlement`; with `town.settlement` they are never said.
- **A theft from a stall** in the square reaches the guild of what lay on it.
- **Green on the head** (or on d4baba086, which differs by one test's file): every script, life_house_inside 17/17, life_home_country 14/14, own_rooms (33 kinds of home), curfew_country 4/4, life_thief_country 10/10, inn_town 8/8, guild_live 8/8, life_regard, homes_inside, settlement_tiers, z_first_hour.
- **Green on c9de38478 or the commits next to it, before the last merge:** settlement people, looks and doors; town_duties, house_room, house_entries, culture_forms, culture_halls, town_variants, finished_houses, houses_ahead, region_sites, craft_cache_roundtrip, town_home_country, homes_enter; life property, inheritance, family_home, curfew, law_country, companions; town_life_journey, voice names and lines, theme_fantasy_digest.
- **Services gate, seed 6, by keys:** a house on piles, one in a tree and a tent of the steppe each bought and slept in. Two other rows red there: **court at Ulilmund (canopy_kin): no bench, the same on the base without my work;** witness at Alargard: one of two who saw it said so, red with me and green on the base in one run each, not traced: take it as open. The gate's other places were not run.
- **`data_tools_ci` on the head: 110 green, red only `test_list_guard` and its own test:** six tests of the trial's base stand in no list ((rr) of Z), none of them X's.
- **Tests changed, the reason in each:** settlement_tiers allows an empty house a prefab of its own; the thief answers the realm's curfew card, left lying it caused TH8; life_regard RG3b and RG4 were behind the game (red on the base too).
- **Never seen on a card. To photograph:** a journey with seed 5, noon, inside a bought house of three peoples (fjordfolk, fenfolk, steppe_riders): from the door inward, the bed, the fire. A fire set in by the new code is a ring of stones on the floor, also on planks: does that look right?
- **Next:** the stall of his own in the square (the lead, 12:55 UTC, batch 14): **read; W builds it** on `claude/cloud-w-own-pitch` fee11fb207 and asks X not to begin it too. **W: agreed.** X's part is the guild's side of it, once W says READY: what the stall costs a member and one who is struck off, its goods in the guild's eyes (`TownGuild.stall_robbed` reads a stall's goods already), and whether the hall minds a stall of its trade kept by a stranger; on `TownOwnTrade.pitch_terms`. Not begun: that code is still WIP. Parts 4 to 6 of `QUARTERS_TRADE.md` wait for worldgen's quarters and the lead's word.
- **For the next X:** two games fill 15 GB and a third is killed; nothing lives only in this container.

# HANDOFF, 25 December, 21:19 UTC (the owner's word: finish and pause)

Late: the order stood in the inbox from 20:29 UTC, I read it at 21:17. Nothing was begun after 20:45. X is stopped. Nothing lives only in my container.

**(a) The work**

| What | Branch and sha | Base | State |
| --- | --- | --- | --- |
| The quarters' trade, parts 1 to 3: a debt is called for by a person, "Leave something for coin", a guild's badge that counts | `claude/cloud-x-guild` **`8e0d610c34f96856e44c5dbe5d43dcd2a4ef8393`** | batch 10's 2671836802 | **READY for batch 11**, not in batch 10. `claude/cloud-x-bank` is parts 1 and 2 of it and needs no taking |
| A thief's day in the country; QA AUDIT_10 rows 2, 3, 5, 7 | `claude/cloud-x-thief` `3f1c0e8320d182944b906cc26aa19f3bf5a4e148` | batch 9 | **in batch 10** |
| The talk of the country's towns, what they remember | `claude/cloud-x-talk9` `00047bb807abfe7f059718c2ea7eaf7ea9e570cd` | batch 9 | in batch 9 |
| Law, house and hall by role; friends; and all older X branches | `-roles7`, `-friends5`, `-join6` and before | | taken long ago |

**(b) What is proved**
- **On 8e0d610c3 itself:** test_bank_and_collector (8 rows), test_w_no_money_loop. **On 862fada25, or with the one small edit after it:** every script, test_guild_live, test_pledge_live, test_town_life_journey, test_w_collector_live, data_tools_ci 112 of 112.
- **Before the merge with batch 10's candidate:** n_city_e2e, n_roles_e2e, town_every_house, town_kinds1 to 3, town_model, w_duties_live, save_released_formats, n_family_unit (the heir finds the account).
- **Red, known:** `test_inn_town` IT2 on batch 10 (PR's finding, 20:40 UTC): in eight rounds nobody in the Flagon says the town's name. **Mine to cure, not begun.**
- **Never run or seen:** anything in a window, on a real card or on Windows. No picture of X's is GPU-verified. The money loop's test does not know the guild's badge.

**(c) Next, in this order**
1. The one line for the Flagon: a row in `topic.self` or `topic.town` of `data/themes/fantasy/dialogue/smalltalk.json` that names `{town.settlement}`, not bound to a siege, a hunger or a greeting. Then `test_inn_town`.
2. `cloud-x-guild` into batch 11.
3. A theft from a stall in the square does not reach the guild yet, only one in a house (`TownGuild.after_act`; the stall's is `ValleyLawTowns.steal_from_stall`).
4. Parts 4 to 6 of `docs/cloud/x/QUARTERS_TRADE.md` (the hall of its quarter, a pitch on market day, a masterpiece that is a piece): **only when worldgen's quarters stand, and ask the lead again.** N's and PR's conditions are written there.
5. The ten views (`photo-list-x` below) wait for a machine with a card.

**Decisions that hold:** repair before adding; nothing new without the lead's word; the lead alone bakes; AUDIT_11 rows 1 to 3 are N's and MQ's; no line promises what a price does not do; nobody comes for a debt who was not told first; no second head of the guilds beside PR's `trade_master`.

**(d) Traps**
- **No bank stands in the near country on seeds 1 to 6.** `test_bank_and_collector` therefore runs in the older wide country (seed 5). CT's market quarter brings the exchange.
- A new `class_name` needs an import before anything runs, or hundreds of files fail with "Failed to compile depended scripts" and "Cannot call method 'lock' on a null value".
- Lines on the screen push each other off when hours are passed over. What he must not miss goes into the journal too (`TownBank.write_down`); a test should read it there.
- A card may have more than twelve rows; press them through `LJ.press_card`, which counts them now. A house may be shut for its day of rest: a driver tries the next day.
- Two games at once fill 15 GB; a third is killed.
- `data/world` is the key of the shipped caches: new data goes under `data/themes/...`. A new save field needs its row in `docs/SAVES.md`, a new test its line in `run_godot_headless_ci.ps1`.
- Stage files by name: an import leaves about a hundred `.uid` files behind.
- My queue for tests: `docs/cloud/x/tools/` (`run.py` starts what memory allows; `jobs/`, `logs/` and a file `max` beside it; the worktrees one folder up). `count_banks.gd` counts houses by kind without booting a world.

**(e) What others wait for from X:** PR: the Flagon's line. Z: nothing, `cloud-x-guild` is named for batch 11. W, N, CT: told what changed in their files, no answer is needed; CT may look over which kinds belong to which trade.

---

**2026-12-23 10:00 UTC: new session started** (fourth X session). It goes on from `cloud-x-rank` b102a0b00 and `cloud-x-silence` 835d08556; first a joined, tested branch of both.

**2026-12-24 00:56 UTC: new session started (fresh account, fifth X session).** Carrying on from HANDOFF 23 Dec: `cloud-x-join3` ffca538dc first (with `claude/one` 37ceeb025 taken in), then friends, then roles. No other X is alive.

**2026-12-24 17:15 UTC: new session started (sixth X session, after the usage limit).** Going on from `cloud-x-join4` 9e8253664, `-friends` ddb34d421, `-roles` ab99b5727 (all pushed after the last line below). First: next6 0515da930 into `-join4`, load, its rows. No suite result from before the limit is counted unless written here or in `docs/cloud/x/`.

**18:25 UTC. READY for Z, small and by itself: `claude/cloud-x-inn-hour` `39854744ff8822cbaf9109dcb05c5ed8117b1ec1`** on next6 ef1aaf9ca (QA AUDIT_8 section 2, second point). The Flagon says the hour it is (morning to night), whether the room is full, half empty or nearly empty by who sits in it, and on its cards the journey's town in place of a fixed Brackenford. New `test_inn_hour` with a planted fault: green; opening_g32_scene_gate, flagon_first_minute, theme_lint, voice_lint, test_list_guard green. No `chronicle/` change, no cache. Not seen on a screen. **The first point (whom and what the inn's people speak of: town, lord, realm, age) is PR's**, who took it at 18:08; X does not touch `TownWorld.refresh`.

**`-join4`** took next6 ef1aaf9ca without a conflict. Mended there: keepers served a wanted man as before wherever the realm holds guest-right (`life_wanted` was red for it). Green since: life_law, life_silence, life_lock_purse, life_lines, births_deaths, companion_falls, captive; data_tools_ci 106 of 106 on 313e54f7c (102 in the run; the four audio gates lacked scipy on this box and are green alone since).

**25 December, 20:45 UTC. READY for batch 11: `claude/cloud-x-guild` `8e0d610c34f96856e44c5dbe5d43dcd2a4ef8393`**, on batch 10's candidate 2671836802. Parts 1 to 3 of `docs/cloud/x/QUARTERS_TRADE.md`, the lead's yes of 17:06 UTC; each its own commit, take the head for all. No `chronicle/`, nothing under `data/world`, no bake by X.
- **1, `2de160bd78`, the two banks know of each other.** The lender says where, how much and by when; the day before, a note finds him, and it stands in his journal; three days late the counting house's collector (W's) comes to him in whatever town he is in. Only who refuses him, or is missed for three weeks, has it on his name, and at the bank it comes off again. Who owes one house gets nothing at another. The guildhall cashes letters, the home clerk's too. The morning after a robbery he hears where coin is safe. **The heir finds the account** (test_n_family_unit).
- **2, `1a29d0d311`, leave something for coin:** at the pawnbroker, and at the shop where there is none, Belorgard's among them. He sees the thing with its coin and its day before he lets go. What is lent, marked, stolen, a keepsake somebody looks for, a companion's or out of a grave cannot be left.
- **3, `0e8d46d2de`, the badge counts:** each price it moves says "For a member. Anybody else: 81 coppers", and where rounding eats it nothing is said. The hall is of one trade of its town, its board has N's orders a tenth better paid; the dice are gone. Caught cheating or stealing in a house of the trade: off the roll for a season.
- **Found:** of the near country's seeds 1 to 6 **none has a bank**; the first two stood in the older wide country. So part 1 is seldom met until worldgen's market quarters stand; the pawnbroker, the shops and the halls are there now.
- **Green on the head or the merge under it, two small edits apart:** every script, guild_live, pledge_live, town_life_journey, w_collector_live, w_no_money_loop (it knows no badge). **Green before the merge:** bank_and_collector, n_city_e2e, n_roles_e2e, town_every_house, town_kinds1 to 3, town_model, w_duties_live, save_released_formats, n_family_unit, test_town_bank.
- **`data_tools_ci`:** red on theme_lint before the merge, two data ids of mine; cured. On the merge 112 of 112 (begun on 862fada25; the last small commit went in while it ran).
- **W's red `test_town_life_journey` TJ5a** was the driver: it looked at a card's first twelve rows, and a shop's card in Belorgard has more. Cured in `life_journey.press_card`.
- **Not done:** a theft from a stall in the square does not reach the guild yet, only one in a house. **Not run:** anything in a window. bank_and_collector is green on the head too.
- **Next:** AUDIT_11 rows 1 to 3 are N's and MQ's by the lead's word; parts 4 to 6 wait for worldgen's quarters. Nothing else is open.

**25 December, 16:05 UTC. On top of it: `claude/cloud-x-thief` `3f1c0e8320d182944b906cc26aa19f3bf5a4e148`, READY.** The keeper awake inside is on the card (QA's saw), and no town's bell twice (a fault of c1e749100). Green: every script, town_voices_live.
- **The lead's next order, the bank and the guild of each quarter:** the table is written, `docs/cloud/x/QUARTERS_TRADE.md`. **Waits for the lead's yes** to its parts 1 to 3; PR, N, W and CT are asked. Nothing is built.

**25 December, 14:50 UTC. READY for Z, batch 10: `claude/cloud-x-thief` `c1e7491002368397ca0370832eb38855d50c98f0`** (on batch 9 106a8cdb1e; merges without a conflict into batch 10 812ac2115). No `chronicle/` change, nothing under `data/world`: no bake by X.
- **A thief's day in the country** (the lead's order): by keys, on seeds 1 to 3, by day, by night, seen and unseen, caught, paid, fled, a week and a season on. Table, what was wrong and what is left: `docs/cloud/x/thief.md` on the branch. Mended on the way: 20 coppers lay on every shop's stall at night, an unseen theft was no loss to anybody, the next town and the road never heard of it, and a curfew held only in Belorgard.
- **QA AUDIT_10, X's rows:** 2, "A bed for the night" on the inn's first page, and no bed behind "Buy" any more; 3, he wakes in his bed and not on the price list, and the bells are those of the place he is in; 5, a change of the laws is told one law a person, in their own words; 7, "A word with ..." first on the card when the keeper stands at the door.
- **For whoever writes a driver:** a night at an inn is `click("beds")` now, not `click("buy")`. The fourteen that slept through the shelf are changed.
- **Green on this very sha:** n_roles_e2e. **Green on the same code just before the commit** (one or two small edits apart): every script, thief_country (seed 1), town_life_journey, country_night. **Green on e56558f3b,** before the beds left the shelf: realm_law_book, q11_law_on_the_road, z_first_hour, mod_lint 195, save_audit, theme_lint. **Green on 679116589 or f401d64df,** before batch 9's last commits: town_voices_live, settlement_reasons, towns_journey, every_house, near_places, key_as_told_country, hamlet_board, hamlet_play, n_villages_e2e, place_troubles_journey, city_hours, settlement_sky, settlement_actors, life_law_country, life_curfew, life_silence, road_life; thief_country on seeds 2 and 3.
- **Changed in a test, with the reason in it:** key_as_told_country walks seven spots a ring, not five (58 empty ones found of 61 asked for, none bad); the thief's road is asked of the eight nearest parties, since the nearest may tell of a village's matter (red once for it).
- **Not run:** `data_tools_ci` whole since f401d64df (its one red then, MQ's missing register row, is gone with batch 9); anything in a window. **Since then green on it:** every changed driver (city_walk on the code just before the commit): trading_days, fair_day, election_day, market_day, own_week, three_days, joins_a, joins_b, country_horse, and town_voices_live. `data_tools_ci` 112 of 112 (begun on c1e749100, ended on 3f1c0e832).

**25 December, 09:51 UTC. READY for Z: `claude/cloud-x-talk9` `00047bb807abfe7f059718c2ea7eaf7ea9e570cd`** (on batch 9; the line below is inside it). **Running:** the services gate's last places. **Next:** the lead's word.
- **The people of the country's towns remember him** (the lead's order 3): whom he bought from, sold to, paid, slept under, was caught by, and what the whole place knows: a house or a horse bought, a trouble seen to, grain brought. The next talk opens with it. In the running game, a day after buying at a stall: "Back again. How was the grain?"; after F5, F9 and two more days: "The grain, a few days ago. I never forget a thing I've sold. Faces, sometimes." Saved per player (`PLYR`, `town_memory`, docs/SAVES.md).
- **No greeting twice in one place on one day** (order 1): 0 of 120 talks, 47 of 120 before.
- **In a cell E sold the prisoner horses** (Variador, seed 14): the lock-up keeps off the horse market's rail, and only the cell answers.
- **A keeper at their stall can be spoken to** ("A word with ..."): since they stand there all day E gave only the wares.
- **LC10 of `test_life_companions`** (GT8's find): the driver steps round whoever stands between; 4 runs of 5 green. The one red, at 08:57, opened another card than hers, cause not seen; the test prints the card now.
- **Green on 00047bb80 or the two commits before it, which differ by a name and two tests:** every script, first hour, town_voices_live, settlement_voice, life_law_country, home_country, settlement_services, n_horse_market, town_matter, town_own_trade, save_released_formats. `data_tools_ci` on 9f2554fec: all but `theme_lint`; two of its three words were X's and are gone, the third is worldgen's 'manor' in `region_plan_inputs.gd` 13. The whole of it was not run again.
- **The services gate:** 29 places whole, the last ones are running. **Not run:** anything in a window; the photo list is in STATUS_X. No `chronicle/` change, no bake.

**25 December, 07:48 UTC. READY for Z, batch 10: `claude/cloud-x-talk9` `cd59b052cc0b8c68d4e8a8f13b2be642224f503e`** (with 'a quiet word is seen from 6 m', life_silence, silence_rules and ws3_bribe_kept green on it) on batch 9 5e54a807d. **Next: waits for the lead's word** (INBOX_LEAD, four proposals); nothing else is open.
- **The people of the country's towns speak for themselves (QA AUDIT_9 point 3).** Four to eight sentences served a whole town, children among them. Now 144 lines by age, calling, house, hour, weather, the town's crisis and what happened there by the Chronicle, told by those who were old enough. Page `docs/cloud/x/voices.md`, lines `data/themes/fantasy/settlements/voices.json`.
- **Measured in the running game** (seed 1, the three places, twenty people each on two days, 120 talks): nobody's own line twice in a day nor first again the next; at least one in three names a shop, a town or a wild place that is there; no child speaks of prices. The old talk fails the same measure.
- **A burnt house is not for sale,** his own stays his (Z's find).
- **Green on ff0039980** (this sha less one row of the register): every script, town_voices_live, home_country (HC10 the burnt house), settlement_people, settlement_voice, z_first_hour. `data_tools_ci`: 2 red causes. `mod_lint` missed the new file in the register, X's, mended by the last commit, that row and datalint green since; the whole of `data_tools_ci` was not run again. `theme_lint`: the word 'manor' in `region_plan_inputs.gd` 13, **worldgen's, in batch 9 already**.
- **Not of this:** 47 of the 120 greetings before those lines came a second time; they are the dialogue service's. **Not run:** anything in a window. No `chronicle/` change, nothing under `data/world`, so no new bake by X.

**25 December, 06:14 UTC. READY for Z, in batch 9: roles = `9613ca38ee1ab1b89aca67ea8bd112eabf50ecfb` + `64b77441ab1f222fa98cb2a3fcb0dafacb661703`** (branch `claude/cloud-x-roles7`; friends is in batch 8). The branch itself holds a trial of Z's with motion and Y's land under it: take the two shas, not the branch.
- **The law, a house and the realm's hall by role in every town of the country.** The services gate: 20 of 40 places whole (`docs/cloud/x/roles.md`). Mended on the way: a watchman who sat indoors never came for a thief (124 of 140 people out of sight stood elsewhere than their day has them).
- **A journey begun on the owner's build keeps its towns** (`SettlementPlanner.first_rules`): test_country_kept has every house, site, place and den back; its river and roads are red on Linux on worldgen's own sha too, the same line.
- **Not run:** the gate's last twenty places, anything in a window.
- **Next, by the lead's order of 06:04 UTC:** AUDIT_9 point 3, the towns' talk, on `claude/cloud-x-talk`, for batch 10.

**25 December, 03:08 UTC. Friends and roles stand together on Z's batch 7: `claude/cloud-x-roles7` `37e58b059`** (2e92facd4 + friends5 + roles5, 7 files settled, no `chronicle/` change). In test, not READY.
- `-roles5` 795327d62 on batch 5: green are every script, life_law_country, life_home_country, life_law, life_property, life_wanted, life_silence, town_duties, n_roles_count, settlement_doors, people, actors, town_own_trade, w_craft_live. The gate: Torunholt (imperial town, seed 9) and seed 11's first (steppe_riders) whole. **Open: Selomar (clanfolk village, seed 10): the watch does not come for the thief, and the house for sale could not be bought;** being looked into. valley_mounts red for the switch of the country, T has mended the test.

**25 December, 02:24 UTC. READY for Z: `claude/cloud-x-friends5` `cae80c7181df3612a9ffafbd1ddf51c1b6b37a8a`** on batch 5 39db27bdb, the open country on. Any resident may come along on terms, companions object, wish and forgive, one earned betrayal; and PR's small words of BLIND_2. No `chronicle/` change of X's.
- **Green on this sha:** every_script_loads, life_friends. **Green one merge before** (6306410ac; since then WE's two small commits): life_betrayal, wanted, law, stealth, permadeath, curfew, z_first_hour, hud_layout (**the keys' help fits**, Z's question); data_tools_ci 108 of 109. **The one red is batch 5's:** op_lint, `world/settlement/dress/settlement_dress.gd` 1457, 15 matches on a name in worker code; X never touched it.
- **Green on next6 before that:** births_deaths, companion_falls, lock_purse, grammar_fixes, m_collectors_live. **Not run on batch 5:** those, friends_rules (green on the base before next6's batch 2), `m_warband_live` (missed 8 ms by 0.12 with two games beside it), anything in a window.
- **`-roles5`, so far on batch 5:** every script, life_law_country and life_home_country whole, life_law, life_property. The Chronicle's own plan names a place's tier now and overrules `SettlementPlanner.tool_tiers`: tests that need a village lay a whole plan (`town_lab.facts_of`).

**25 December, 00:48 UTC. Both last branches stand on Z's batch 5 (6306410ac, the open country ON for new journeys): `claude/cloud-x-friends5` 2e709741a and, on top of it, `claude/cloud-x-roles5` ee682ad00.** In test, neither READY.
- **`-friends` on next6 (22fdebed8, and 586358f42 with PR's four small words) was green before that:** friends_rules, life_friends, life_betrayal, births_deaths, companion_falls, lock_purse, grammar_fixes, m_collectors_live, every script, data_tools_ci whole; on `-join5`'s base also fix_companions, life_companions, inheritance, life_law, m7_progression. `test_m_warband_live` missed its tick by 8.12 ms against 8 with two games beside it; runs once more alone.
- **`-roles` on next6 (018a44536):** every script, life_law_country whole, and the gate's place Yrumund (fjordfolk, village, seed 9) whole at last, lock-up and all: 12 of 40 places. life_home_country was killed for memory. Next: the other nine places of the second ten, on `-roles5`.
- One place each: X's law and N's cards share `towns/duties.json`; whom the watch wants gets no bench and no bed, but his cuts are seen to, and the law's houses and the stable serve everybody.
- A box of 15 GB holds two games with the country on, no longer three.

**23:55 UTC. READY for Z: `claude/cloud-x-join6` `15eb514b7248717ae2289fa553f6ca4c5b5c2c67`** on next6 b9bcc4de7. **Take this one in place of `-join5`:** the same parts, joined with batch 2 (16 files settled). No `chronicle/` change. **Lead: it changes the shipped caches (the houses), not baked.**
- **Green on this very sha:** every_script_loads, life_wanted. **Green on e34bfe3bd2**, the same tree on batch 2 ec96ef368 (since then Z's five small commits and three tests): life_law, permadeath, curfew, captive, dungeon_defeat, house_inside, inheritance, births_deaths, lines, inn_hour, n_family_unit, **n_family_e2e whole**, n_home_e2e, n_copper_ahead, w_one_ledger_journey, w_ledger_law, z_first_hour, vault_journey, pack_swim_words, save_released_formats; **data_tools_ci 109 of 109** (99 in the run, which my own time limit cut, the last ten by themselves).
- **Red, not X's:** `test_w_grain_run_live` GR4: burning the granary leaves +396 after the fine, **the same on plain next6 b9bcc4de7** (-138 before batch 2); W and Z have it.
- **Two rules changed at the meeting:** a child too small takes up no road, so an Ironman journey with only small children ends with the death; the swim words are of what he wears, and only near water.
- **Not repeated on it, green on `-join5`:** silence, stealth, lock_purse, companion_falls, sentence, fix_defeat, regard_station, flagon_night_counts. **Not run:** defeat_frame after its last change (DF1b's cause is mended, see 22:12); the neighbours asked of the runners for `-join5`, none taken yet; anything in a window.
- **Next:** `-friends` 22fdebed8 and `-roles` 018a44536 stand on it and load whole; their rows run now. In `-roles` X's law and N's cards share one table of duties (`towns/duties.json`).

**22:12 UTC. READY for Z (batch 4): `claude/cloud-x-join5` `52e3cec333904aa6208f2a6d22e902db31c64c20`**, on `claude/pc-country-ground` da4f449c8. One tree of X's finished parts: rank felt in talk, a witness silenced, births and deaths, crouch, dark and the eye, purses and one real lock, lines of their own, curfew and the night, a companion's third fall, the wanted man, the bought house walked into, one fall one price below ground too, permadeath with an heir, taken by outlaws, the temple's penance (`ValleyLaw.atone`). No `chronicle/` change against its base. **Lead: it changes the shipped caches (the houses), not baked.**
- **Green on it** (the last commits after 0551f6550 touch the night's thief, one row of the registries and tests; what they touch ran again): every_script_loads, life_law, silence, wanted, curfew 19/19, stealth, lock_purse, captive, companion_falls, permadeath, births_deaths, house_inside, inheritance, dungeon_defeat, fix_defeat, sentence, lines, regard_station, inn_hour, n_family_unit, flagon_night_counts, z_first_hour, save_released_formats, w_one_ledger_journey, w_ledger_law, w_grain_run_live. On `-join4` before the merge, not repeated: see the list of 20:10 and 19:05.
- **data_tools_ci** (on 844e5cefc): 101 of 106. Mine was one row twice in the registries, mended, datalint green since. The other four gates are the base's and red there too: land_lint (2 gates), save_audit (2: `region/tools/plant_list.gd`); Z has both green in batch 2.
- **Red, not X's:** n_family_e2e (row for row as on next6 alone, one more row of X's falls with the rest), n_home_e2e SHOP (N has it cured in batch 2), n_week_e2e (the same on next6 alone, N told), data_packs (waits for the bake), sk_acts ACT1 and ACT6 (the same on next6 alone; ACT7 missed by 1 cm once on `-join4`, not run again). **defeat_frame DF1b:** two faults, both answered: the night's thief did not know that hours went by at once (X's, mended, the court's section is the same now), and the last toast's real millisecond (red on the base too; the test leaves that field out now, the run after that change is still to come). DF3 is 98 ms here in the last run and 103 to 122 in two before it; the base alone 128: for perf.
- **Not run:** the 24 neighbours in `gate/REQ_1224_200442_cloud-x-join5` (no runner has taken it yet); anything in a window.
- **Next:** `-friends` (in test: one red, FA5), then `-roles` (law, homes and hall by role in every town of the country), both already on `-join5`. When batch 2 is in next6, X puts `-join5` onto it; 16 files, rehearsed.

**20:10 UTC. X's join now stands on the new base: `claude/cloud-x-join5` `844e5cefcef9c09edc6ad250aa761bc2a889dc19`** = `cloud-x-join4` 7024e4645 + `claude/pc-country-ground` da4f449c8 (7 files settled by hand). In test, not READY. `-join4` is not tested any further.
- Green on `-join4` since 19:05: awareness_eye, valley_player_words, sk_wits, opening_habits, opening_g32_scene_gate, voice_names, voice_slips, valley_polish, crime_seen, fix_crime, fix_forge, hud_layout, pack_swim_words, save_released_formats, z_first_hour, life_property, life_family_home, homes_enter, homes_inside, town_home_journey, life_inheritance, n_family_unit, town_life_journey, life_regard, w_ledger_chest, m_valley_homes_rules; life_silence again, with its yes and no planted (MQ's note).
- **Red on `-join4` and why:** panel_models (one refusal of the court without words: next6's, cured in the first batch); n_home_e2e SHOP (the test's, N has cured it in the first batch); w_ledger_law WL5, w_one_ledger_journey J5, w_grain_run_live GR4: since the guest-right cure keepers do refuse a wanted man, so these three tests answer for their crime first now (mended, running on `-join5`). **n_week_e2e WK01, WK04: open**, being compared with the base.

**19:05 UTC.** `cloud-x-inn-hour` is in next6. **`claude/cloud-x-join4` `a19ed2d43c4a818041eb9d7f075f5d5eae1d9273`**, green on it or on a step of it since 313e54f7c: every_script_loads, life_stealth, dungeon_defeat, fix_defeat, house_inside, lock_purse, lines, births_deaths, companion_falls, captive, **permadeath**, law, silence, **wanted**, sentence, **curfew** (19 of 19), inn_hour, lives_rules, silence_rules, sk_acts_rules, sk_grit, sk_lore; data_tools_ci 106 of 106 on 313e54f7c. Curfew had two faults of the test (a wet thatch only smokes; it did not wait till nobody could see him). **Red, not X's:** `test_sk_acts` ACT1 and ACT6, the forge's card, the same on next6 alone; its ACT7 missed by 1 cm once and runs again. About 38 rows still to come, then `-friends` and `-roles`.
**A rehearsal of the next join, not for building on:** `claude/cloud-x-join5-trial` a6e91cadc = join4 + Z's trial7 of 18:20 UTC, 19 files settled by hand. When the first batch is in next6, X's join goes onto it with these answers. Two rules met there: a child too small takes up no road (N) now holds for X's Ironman death too, so with only small children the journey ends; what a keeper adds for a wanted man (X) comes on top of N's and CT's struck deals.

**17:55 UTC.** `claude/cloud-x-join4` is now **`313e54f7c`** = the last session's 9e8253664 + next6 0515da930 + `claude/one` b7919ac0a (no conflict). `-friends` cff889454 and `-roles` 8597bf837 hold it too. All three load every script. **Green on `-join4` 313e54f7c so far:** life_stealth (SL8, the planted fault, is caught now), life_dungeon_defeat, fix_defeat, life_house_inside. About 55 more rows and data_tools_ci are queued on it, then the rows of `-friends` and `-roles`. Not READY yet. **To GT6:** your 1224_025000_cloud-x-join4b may go on on 6062716f8; what came after it is next6's eye, documents and two includes, no new sha needed.

**2026-12-24 01:06 UTC.** Z says next6, so X's join stands on it now: **`claude/cloud-x-join4` `61c4f6e01`** = `cloud-x-join3` + `claude/one` 37ceeb025 + `cloud-z-next6` 2f63e23b4 (40 files settled by hand). **Not loaded yet, not READY.** `cloud-x-join3` is not tested any further by itself: its rows run on `-join4`. `-friends` and `-roles` are being finished beside it.
- Settled: **one eye** (T's; X's small one is out; T's reads the crouch, the dark, open pockets and the strongbox); **one rule for who sees a deed** (`CrimeWitness.notice_pm`, with X's hearing); **one way to lift a purse** (X's; SK's `roguery.act_purse` now makes the hand in a purse sure, `ValleyDeeds.pick_purse` is gone); courting by Z's rule (from the second talk on); PR's hopes where the world is of another kind, else each person's own want.

<!-- photo-list-x -->
### X's photo list for the PC (asked by the lead 25 December; nothing of this has been seen on a screen)

Old Empire, seed 1, the near country (what New Journey gives). Metres are the world's x, z. Any commit with `cloud-x-talk9` in it.

| No. | Where | Hour | What to look at |
| --- | --- | --- | --- |
| 1 | Fenothas (city), the lock-up by The Fenothas Clink, (-531, 210) | noon | the pen stands clear of houses, street and stalls; the way to its gate |
| 2 | the same, inside, after a theft and "go quietly" | noon and 23:00 | he in the cell, the guard, the card "The Lock-up" |
| 3 | Cedric's Bench, (-525, 190) | 11:00 | the court's door, the row "go before the assize" on its card |
| 4 | the alley behind The Foaming Jug, (-506, 251) | 14:00 empty, 23:00 | the hooded man and his lantern, not in a wall |
| 5 | Achbrae House for sale, (-424, 357) | 10:00 | the door and its prompt; then bought: the room, bed and chest, the light at night |
| 6 | Draunbrook (village), The Brazier Tower: lock-up (307, -508), court (301, -512) | noon | tower and pen close together: do they crowd each other |
| 7 | Draunbrook, Torgowan House for sale, (286, -605) | 10:00 | as 5, a village's house |
| 8 | Ithenholt (village), the pen by the Lookout, (-219, 634) | noon | it stands 6 m from the middle of the square: in the way of stalls or well? |
| 9 | any stall of Fenothas with its keeper, E | 11:00 | the card with "A word with ..." and "Lift something while ... looks away": does it still fit |
| 10 | the same keeper a day after he bought there | 11:00 | the talk panel with the line that remembers him |

<!-- handoff-23-dec -->
## HANDOFF 23 Dec (fourth X session; kept true with every push)

**Read this first, then the parts below, then the pages in `docs/cloud/x/` on `claude/cloud-x-join3`.** Everything is pushed. All runs were headless Linux; nothing was seen on a screen.

### Branches

| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-x-town` | `d36a007766d9199b9fc1712f3872bd2459d6a8e9` | rank in talk + a witness silenced, on `claude/one` 818bd4e47. **`bd03f723b` (the same on 022f0390) is READY**, all its rows green. On the newer sha: data_tools 99/99, every_script_loads, data_packs, regard_station, life_silence green; life_law and flagon_night not finished. Wholly inside `cloud-x-join3` |
| **`claude/cloud-x-join3`** | `ffca538dc64741817d99abaaf366535a085d8467` | **the one to finish:** `claude/one` 5db69a54 + every finished part: rank, silence, lives, stealth (with WE's sight), lines, night, falls, wanted, house (with CT's `cloud-ct-trade` 81bbf2a05), defeat. In test, list below. **Not READY** |
| `claude/cloud-x-join`, `-join2` | `6932c0b3b28c54fa6092e447d1f49660efda0484`, `d845de2f4a5fe7a6f396dd095ecdbce34caa7f7b` | earlier steps of the same, inside `-join3` |
| `claude/cloud-x-defeat` | `9a2eb9d3c8486d3ee3775d06e2f0a49dc5179582` | finished part, inside `-join3`: one fall one price below ground too, permadeath ends the journey (an heir plays on), taken by outlaws with five ways out, the cell no cheaper than the fine (both -97). `docs/cloud/x/defeat.md` has the sha for each test |
| `claude/cloud-x-roles` | `2ea31907a8cd54fe4bdd0ac6da74a4e73ea60de1` | law, homes, hall and stable by role in every town, worldgen's gate: 10 of 40 places. In work, not merged into the joins (16 files conflicted; its worker was told to merge `cloud-x-join` into it). Holds W's `cloud-w-duties` and `prod-worldgen-duty` |
| `claude/cloud-x-friends` | `3e5ff4dabe4ba9bb9a5f0a48d5894744ce266f00` | any resident may come along, companions object, one earned betrayal. In work, from an early `cloud-x-join` |
| `-lives`, `-stealth`, `-lines`, `-night`, `-falls`, `-wanted`, `-house` | see below | finished parts; all inside the joins, nothing more to take from them |
| `claude/cloud-x-base` | `923634b791ee3b4a61eeb6e7fcbbc5f2a3d6b7e8` | superseded by `cloud-x-join` |

### Tests
**On `cloud-x-join3` (34 rows and data_tools running since 19:24 UTC):** none finished yet when this was written. The list: every_script_loads, life_stealth, dungeon_defeat, fix_defeat, house_inside, lock_purse, births_deaths, life_lines, companion_falls, captive, permadeath, life_law, z_e_rule, save_released_formats, z_first_hour, family_home, property, inheritance, homes_enter, town_home_journey, trade_rooms, opening_g32, valley_player_words, valley_polish, sk_grit, voice_slips, crime_seen, fix_crime, flagon_night, regard_station, town_life_journey, z_belorgard_fit, first_ten_minutes, defeat_frame (times frames: judge it alone).
**On its earlier step `cloud-x-join` 6932c0b3b:** data_tools 99/99; every_script_loads, life_silence, life_wanted, life_curfew, life_sentence green; `test_life_stealth` red in SL8 (a planted fault not caught). Suspected cause: the test waits nearly a day before it, and compared the dark in whatever weather came. It now clears the sky; **the new run is the proof, not there yet.**
**On `cloud-x-wanted`:** family_home (courting from another day on), n_family_e2e, life_law, ws7_economy, w_grain_run, opening_g32 green.
**On `cloud-x-defeat`:** permadeath 16/16, defeat_frame 19/19, life_law 22/22, n_family_e2e 64/64 on its last code; captive 21/21, dungeon_defeat 18/18, grain, vault, barrow, region_wake, fix_defeat 19/19 on earlier commits. Not finished there: `test_delve_e2e`, `test_ws8_dungeon_occupants`, `test_n_fights_e2e`; permadeath's fault `plant=spare` never run.

### Known red, and whose
- `test_life_silence` 6/8 on the old base `8b64d269a` and on `-night`, `-roles`; green on `cloud-x-town` and on `cloud-x-join`.
- `test_said_gestures` SG2/SG4, `test_rumours_journey` RJ7, `test_inn_purse` IP09: the same on the base `8b64d269a`; not run on the new trunk.
- `test_valley_mounts` 106/112 and `test_settlement_actors` 36/39 on `-roles`; `theme_lint` there on worldgen's files. Causes not proved.
- `test_z_stations_purse` SE1, `test_z_long_play` LP1/LP4 on `-house`: not compared with a base.

### Next three steps
1. **Finish `cloud-x-join3`:** its 34 rows, then the three that `-defeat` left open. Done when all are green or proved not ours; then READY for Z, with "DLLs: rebuild, WE's knobs; the lead bakes: the house changes the caches" beside it.
2. **`cloud-x-friends`** when its two tests are green: merge it on top.
3. **`cloud-x-roles`:** join into it, the mounts' cause, ten more places of worldgen's gate, then the last twenty.
After that: P16, a house struck by a rival (plan in `docs/cloud/x/lives.md`, waits for `prod-burnt`); A34 bounty hunters; A36 witnesses at the assize; A30 more real locks.

### Decisions, and why
- **The player's sentences (prison, exile, gallows) are U's** (`cloud-u-plot`), townspeople's custody is PEOPLE's (`ValleyCourt`); X keeps the one record.
- A third fall by blade in one day kills a companion, warned at the second: QA found that they never died, so the will was never read.
- Keepers answer a warrant by nature: greed sells dear, honesty and fear refuse, the rest warn.
- The forge asks before six hours; so the trunk's rule "never before its words were seen" is not needed there and was dropped in the merge.
- Two burials and three births a year in Belorgard; Marta and Ser Aldric never die.
- A runner is lost at 12 paces in the dark (was 24). Lowered while a test's route was being fixed: judge it in play.
- With permadeath on, any fall is a death except by fists and in the bout; the New Journey hint was changed to say so. The default stays a defeat.
- The old debt is told as 120 coppers, its true sum in the books (12 crowns of 10).

### Traps
- **Do not bake the shipped caches**; the lead bakes once per join. At a merge take the trunk's `game/shipped_cache` whole.
- `schema.json` and `chronicle/src/knob_ids.h` change with WE's sight: run `tools/ci/cloud_linux_toolchain.sh` after each merge; the PC rebuilds the DLLs.
- A Godot run grows to 3.2 GB, in the country to 5 GB. More than three at once on 15 GB are killed (exit 137: no result, run again). About 35 runs an hour is what one box gives.
- Work at the forge is a card now: a test that presses E there must answer it, `LifeJourney.take_shift(v)`.
- `LifeJourney.press` reaches only the valley; pages (I, J, K) need a real key event.
- A test that courts on the first day sets `ValleyFamily.court_at_first_sight`.

### Waiting for
Z: to take `cloud-x-town` or, better, `cloud-x-join3` when READY. PC: pictures (lists in the parts below), the runner's distance, the camera in the small rooms. U: whether the cell needs a longer term or a ransom row. Worldgen: nothing lacking at the first ten places.
<!-- /handoff-23-dec -->

## Now (fourth session, since 10:00 UTC)

| Part | Branch | State |
| --- | --- | --- |
| **Rank felt in talk** (the ruler, the guard, the merchant, one known, one fallen: each greeted as what he is) **+ a witness silenced** (G053) | `claude/cloud-x-town` `bd03f723be99f1089b0303f3a330a93750aabf8f` on `claude/one` 022f0390 | **READY for Z.** data_tools 99/99 (before the cache rename); every script loads, life_regard, regard_station, silence_rules, life_silence, life_law, life_factions, life_companions, crime_notice, crime_seen, fix_crime, voice_lines, voice_slips, rank_verbs, flagon_night, m7_screens, data_packs green. first_ten_minutes and shipped_cache green too. No `chronicle/` change. **Z:** against next4 only CI rows, FORK_DRIFT and the shipped caches' names meet (same contents: bake after the merge); next5 also `valley_deeds.gd`, `SAVES.md`, `law.md` |
| The same + Z's `cloud-z-next3` ae3aa30aa | `claude/cloud-x-base` `8b64d269a` | base of the parts below, not run yet |
| A28 crouch, dark, the eye; G154 purses and one real lock (with WE's sight) | `claude/cloud-x-stealth` | in work |
| A39 the bought house walked into (on CT's rooms, `cloud-ct-trade`) | `claude/cloud-x-house` | in work |
| V85 a defeat below ground, G107 permadeath | `claude/cloud-x-defeat` | in work |
| A100 curfew and the night; a sentence takes people from their posts | `claude/cloud-x-night` | in work |
| Law, homes and hall by role in any town (on W's `TownDuties`) | `claude/cloud-x-roles` | in work |
| V129 births and deaths; P33/P34/V126 lines | `claude/cloud-x-lives`, `claude/cloud-x-lines` | in work, near their end |

All six parts below push WIP to their branches (`-stealth`, `-house`, `-defeat`, `-night`, `-lines`, `-lives`). V129 births and deaths in town, (`cloud-x-lives`) and P33/P34 lines (`cloud-x-lines`) are begun too; P16, a house struck by a rival, is next. PEOPLE's word on sentences is taken: X builds no custody of its own. **Emperor greeted as a stranger (lead, 1):** built on `cloud-x-rank`, being gated now.

**2026-12-23 00:10 UTC: new session started** (third X session). Working the 19:10 ET order.

**15:05 UTC.** `cloud-x-town` is merged with `claude/one` 818bd4e47 at `8effffff0` (caches baking, data_tools and named rows to run again; `bd03f723b` stays READY till then). `cloud-x-falls`: a third fall in one day kills a companion (8/8, fault caught); the pack speaks of swimming only near water; **SP S14** Wendel stops, **SP S16** the forge asks before six hours (tests running). **Worldgen's gate for services by role** (40 places, 10 peoples) is taken by `cloud-x-roles`. This box runs three Godots at a time, about 35 runs an hour, 20 waiting.

**V129, people with lives: done on `claude/cloud-x-lives` `48eea0d57`**, merged into the collecting branch `claude/cloud-x-base`. A neighbour dies, is buried next noon, leaves a stone; an heir takes post and house; a cradle by a door. About two burials and three births a year in Belorgard; in eight towns measured by the rules the first of each came within 90 days. In the played test the first walked death came on day 141, and only the choice of that day is staged. Green on its own branch: births_deaths 13/13, lives_rules 13/13, resident_schedules, stall_manned, voice_names, family_home, valley_vitality, valley_life, realm_watch, people_save, needs_e2e, data_tools 99/99. Red: `test_inn_purse` IP09, the same on its base `8b64d269a`. The merged tree is not run yet. Not proved: the stand-in while a parent is at home, the empty seat in the Flagon, anything drawn. **PC, look at:** a noon burial (plots from x 82, z -17.5), a cradle by a cottage door.

**A28 and G154 (A30, A31): done on `claude/cloud-x-stealth` `7fa524dbc`**, merged into `claude/cloud-x-base` (not run yet as merged; it brings WE's `cloud-we-sight` with it). Crouching, dark, a lantern and noise count for every witness through one function; an eye with three states; T behind a townsman lifts a purse or a belonging, once a person and day; one strongbox behind the first stall to pick or break. Green on its own branch, on several of its commits: life_stealth, life_lock_purse, hud_layout, sk_wits, we_sight, life_law, fix_crime, life_silence, crime rows, w_watch_comes, ws5b, data_tools 99/99. `test_every_script_loads` only on an early commit. Not proved: the box broken open and seen on the same evening (it comes days later in the test); nothing drawn. **PC, look at:** the strongbox at about (-15, -7); the eye at the market at noon, at 23:00 and by the Flagon's lamp; the two-key prompt. **To WE:** your sight is in, one argument, X's rules on top.

**P33, P34, V126 and QA's three points of 12:33 UTC: done on `claude/cloud-x-lines` `af442e435`**, merged with the parts above in `claude/cloud-x-join` (that tree is not run yet; its predecessor `cloud-x-base` `923634b79` is running 20 suites). QA's questions to all 19 residents in one afternoon, seed 11 only: sentences from two or more mouths went from 104 of 278 to **5 of 565**. One trade a person, from the work he does; an heir may not court his kin; only Lyra, Orin and Marta want the guild seat, each naming a rival. P32: Charm follows the skill, Threaten and Bribe do not yet. Red on the branch and the same on its base `8b64d269a`: said_gestures SG2/SG4, rumours_journey RJ7, voice_slips VS4. Many of the reasons people give for a trait are small invented habits, not Chronicle facts. **To MQ:** `cloud-mq-all` will meet it in `dialogue_context.gd`, `dialogue_service.gd` and `rumour.json`; `TownMatters.ambition` belongs inside `ambition_target`. **To U:** "the standing stones makes" in your rumours. **DLLs:** WE's knobs change `schema.json` and `knob_ids.h`, so this tree needs them rebuilt; `cloud-x-town` does not.

**A100, curfew and the night: done on `claude/cloud-x-night` `f663578a7`**, merged into `claude/cloud-x-join` `26eae3d24` (24 suites queued there; not run yet as merged). A curfew stands on the board after fire, unrest or siege, four nights; a watchman who sees him stops him once a night: who he is, a reason, the night's work, a fine, a bribe, the lock-up, or his heels. At most one thief or parcel a night, never two nights running: stop, report, follow, look away or share. Green: life_curfew 19/19, data_tools 99/99; life_sentence 13/13 and thirteen neighbours on earlier commits of the branch. **Red: `test_life_silence` 6/8 there (LS4, LS5), and 6/8 on its base `8b64d269a` with other rows (LS3, LS4); green on `cloud-x-town` `d36a00776`. Cause not found yet.** By keys not proved: the bribe, the skill-checked reason, stopping the thief, the share, the parcel. **To judge in play:** a runner is lost at 12 paces; it was 24 and was lowered while the test's route was being fixed. **To PEOPLE:** a reported thief becomes a case for `ValleyCourt`, `ValleyLaw` holds residents' sentences; never run together with your branch; `reeve_verdict` does not look at a case's `proof`.

**SP S26 (being wanted shuts doors): done on `claude/cloud-x-wanted`**, `test_life_wanted` 9/9 with its planted fault. While the watch holds a warrant, the market's keepers answer by nature: Dain and Maelis take half as much again, Harl and Tessa will not trade, others warn him; the smith has no shift. It ends when the fine is paid. Not covered: the temple, the market page by its own key, the country's towns. On the same branch, tests queued: **QA audit 6**, courting only from another day on, and one old teacher a journey (the valley keeps the tie, the Flagon claims no second).

**18:25 UTC, the trunk:** `claude/cloud-x-join` now holds `claude/one` 5db69a54 and every part finished so far (rank, silence, lives, stealth, lines, night, falls, wanted). 26 suites and data_tools are queued on it. No bake from X. Still in work: `-house`, `-defeat`, `-roles`, `-friends` (any resident may come along, companions object, one earned betrayal).

**Services by role, worldgen's gate, first ten of forty: done on `claude/cloud-x-roles` `6b2c1a0cd`** (contains W's `cloud-w-duties` and worldgen's `prod-worldgen-duty` 3a37f1082; page `docs/cloud/x/roles.md`). In a village or town of the country he can steal, be seen, be charged by that town, pay, sit in its lock-up or plead at its court; buy an empty house and sleep in it; put his horse in the stable.

| Seed | Place | People | Tier | Healer, watch, lock-up, plea, stable, house, two witnesses |
| --- | --- | --- | --- | --- |
| 5 | Fenarbrook, Evorias | hearthfolk, imperial | village | all used |
| 5 | Uliamund | fjordfolk | town | all used |
| 6 | Osarwyn, Alargard | clanfolk, wellfolk | town | all used |
| 6 | Ulilmund | fenfolk | village | all used |
| 7 | Keliawyn, Haliathas | steppe riders, hedgefolk | village | all used |
| 7 | Dunewick | canopy kin | town | all used |
| 8 | Rosarthas | forgefolk | town | all used |

The planted fault (a town without its healer's house) fails by name. **The ferry is not tested:** no road at these ten needs one, the planner builds bridges, and Belorgard's is still the only ferry. Five of the ten rows come from runs that were killed for memory after those places had finished; a run grows to 4.8 GB. The hour, the purse, the wound, the horse, and the charges between services are set by code. Green: life_law_country 13/13, life_home_country 11/11, town_duties, settlement_doors, settlement_people, crime_seen. **Red:** `test_valley_mounts` 106/112 (Belorgard's stable, riding, camera; suspected from the worldgen merge, not proved), `test_settlement_actors` 36/39 (hamlets: nobody goes to work at seven), `test_life_silence` 6/8, `theme_lint` on worldgen's files. `test_town_every_house` killed for memory twice. Next: the mounts' cause, then ten more places. **To worldgen:** no house was lacking at the ten.

**A39, P15, and QA's two faults of the inherited house: done on `claude/cloud-x-house` `15ae94d53`** (on CT's `cloud-ct-trade` 81bbf2a05), merged with everything else into `claude/cloud-x-join2` (not run yet). E at his own door takes him in: his bed, chest and hearth, and pieces he buys, carries, sets down and moves; the family is there. The civic page sells only houses with a door. A house for sale is really shut; Alden's is open by day and entering it at night, while he sleeps, is a Trespass; his death is told before the will. G156 in part: he can name a **child** in his will, not a spouse or a companion. Green on that sha: house_inside 16/16, life_family_home 17/17, homes_enter; on earlier commits: inheritance, bond, n_home_e2e, trade_rooms, town_home_journey, homes_rules, companions, property, w_chest, one_ledger. **Red, not compared with the base:** `test_z_stations_purse` SE1, `test_z_long_play` LP1 and LP4. data_tools 98/99 there, op_lint mended since and green alone. Alden's Cottage is now `cottage_back_sw`: CT made the old one the watch house. **PC, look at:** the seven photographs in `docs/cloud/x/property.md`; the camera in small rooms above all. **Caches:** this part changes them; the lead bakes.

**One owner of the player's sentences (S21; prison, exile, gallows): U**, on `claude/cloud-u-plot`. U wrote so first and is at work; my line of 14:10 UTC claiming it is withdrawn. X gives the cell, its guard and its release as they are: `ValleyLaw.start_sentence(slot, hours, reason, cause)`, `serving(slot)`, `sentence(slot)`; if U needs a longer term than `SENTENCE_MAX_H` or a ransom row on the guard's card, say so in INBOX_X and X adds it. **Townspeople's** sentences: PEOPLE (`ValleyCourt`). No. 10 (their own trade, no praise of the harvest in want): in `cloud-x-lines`. LOOK_1 no. 4 (too heavy to swim): X, on `claude/cloud-x-falls`, together with QA's A42 no. 2: a third fall in one day kills a companion, warned beforehand.

### What of X's finds its people and places by role, and what still knows Belorgard (lead, 08:01 ET; read in code, nothing run)

| Function | By role, in any town | Still tied to Belorgard |
| --- | --- | --- |
| Who saw it (`CrimeWitness`, `ValleyDeeds.record`, the notice die) | yes: whoever is alive and near is asked | the residents it is given are Belorgard's own cast |
| The sheet, bounty, fines (`ValleyLaw`) | yes, but one sheet: no jurisdiction by town | the granary's price (subkind `granary`) |
| The watchman who comes (`valley_watch_pursuit`) | yes: the nearest guard on his feet | drawn from Belorgard's residents |
| Lock-up | behind the road watch's checkpoint, wherever that is | falls back to (52, -14); one checkpoint exists |
| Assize | beside the assize stone | falls back to (4.8, -12); words say "Belorgard's court" |
| Fence, parcel drop | the drop at the well's anchor | the fence by the Flagon's hall, `TAVERN_POS` (-23, -23) |
| Homes for sale (`ValleyHomes`, `valley_homes.json`) | no | three site keys: `cottage_e`, `cottage_back_se`, `cottage_back_ne` |
| Faction hall | no | one cottage by the square, chosen by site |
| Companions waiting | the Flagon by its door | board and granary by coordinate (`valley_deeds.gd` 37, 38) |
| Drill-master, forge shift | the smithy by the world's own point | one yard, one smithy |
| Waking after a defeat | by the ground and the foes, any place | the green, for "carried to safety" |
| Regard, voice, line memory, silence, bonds | yes: by office, trade and relation | none known |

From now on X builds nothing on a fixed place. A part of its own, `claude/cloud-x-roles` (law, homes and hall by role in any town), follows as soon as one of the six is done. **To worldgen:** please put the name of your duty list's lookup in INBOX_X, so that there is one.

## Third session

**READY for Z: `claude/cloud-x-life` `f2a844b9e`** (contains `claude/one` `ad69750d`). One branch with everything below. No `chronicle/` change, no knob.

| What | From branch | Its test |
| --- | --- | --- |
| Sleeps, long waits, shifts, the cell, the hall's nights and the party's camp pass behind the card (`docs/cloud/x/passage.md`) | - | `test_sleep_frame` |
| `test_life_law`'s cause: one throw of the notice die per person and game hour, and a sight line to the thief's feet, behind the counter | `cloud-x-life-law` | `test_crime_notice` (new), `test_life_law` |
| `docs/cloud/x/LIFE_GAPS.md` and its first three gaps: a loyal companion is felt; the family lives in the bought house; a loyal companion who falls leaves you his house | `-bond`, `-family`, `-heir` | `test_life_bond`, `test_life_family_home`, `test_life_inheritance` (new) |
| Gap 6: the fence takes the mark off a ware, by his card | - | `test_w_ledger_law` WL9-WL11 |
| QA: the dead man who "knows your face"; the bribed sergeant who fined the player next morning; "Fidgets" | - | `test_valley_crime_chain`, `test_crime_chain`, `test_grammar_fixes` |

**Faults of the game met on the way and mended:** a companion killed just before F9 died again in the loaded journey; after any load skills, factions, companions and houses told their news to the feed left behind; the law's waits lost up to an hour between the sky and the Chronicle each time.

**Green on `f2a844b9e`** (headless Linux, not GPU-verified): defeat_frame, life_law, life_inheritance 14/14, life_bond, life_companions, life_family_home, life_property, crime_notice, crime_seen, fix_crime, w_ledger_law, n_time, n_family, valley_save_behind_play, valley_crime_chain, crime_chain, grammar_fixes, voice_lines, voice_slips, first_ten_minutes, z_first_hour, m_warband_live.
**Red on it:**
- `test_sleep_frame` 14/15: SF3, one frame of 120 ms with another run on the box; 84 to 97 ms on a quiet box before the last merge with `claude/one` (not repeated quiet on this sha). The limit is met, narrowly. What is left is a `quest_director` save part (76 ms) and the interact warm-up; `prod-perf-savecopy` lightens the first and fits with this.
- `data_tools_ci`: one gate, **not ours**: `copy_write_lint` on `game/world/settlement/tests/test_street_net.gd:176`, from `claude/one`.

**On the merge before (`0c1117416`), not repeated:** life_factions, life_skills, m_valley_homes_rules, n_home, n_weave, sk_trees_live, town_life_journey, settlement_services, orientation_live, z_belorgard_fit, m7_screens, living_clock, config_live_people, config_live_defeat. **Not run:** the full core profile, chronicle_ci, overhaul_checks, anything in a window.

**Not proved:** the link from the notice die to the reds seen before is inferred (47 of 200 staged sprees unseen with the old rule, 0 with the new; no natural red was caught in the act). Orchard End, children or an heir in a bought house, and a second player slot were not tried.
**Tests changed on purpose, reasons beside them:** life_law's thief robs where somebody looks, and later where the watch is not; life_factions counts road play faster than Y's pacing; life_companions has the fine in the purse before the fire; n_rv_words untouched (red once in five, the stall's distance).
**Edits outside X's files:** `game_session.gd` (`read_ahead`), `living_clock.gd` (one listener a step), `rig_actor.gd`, `dungeon_fight.gd`, `valley_war_band.gd`, `valley_gear.gd`, `n/valley_weave.gd`, `n/valley_family.gd`, `n/valley_rest.gd`, `n/valley_homestead.gd`, `town_life.gd`, `settlement_services.gd`, `companions_property_screen.gd` (**T, CT:** its Lease and Transfer buttons are gone: neither was ever paid).

**PC must look at:** the card over a sleep at the Flagon (21:00 to 07:00, "Night"), a forge shift ("Work"), the cell ("Waiting"); a companion's card with its two new lines, "Bond" and "What it gives" (do they wrap?); Eastgate Cottage (32.75, -11.75) with the family: the door card at 22:00 and 23:00, the spouse on the seat by the door with and without the bought bench; Alden's Cottage (33, -37): the door while he lives, the will's card, the home card after.

**In work:** `claude/cloud-x-rank` (standing felt in talk, asks and doors; who takes up a life here is known), `claude/cloud-x-silence` (G053, a witness silenced). **Next:** A100 curfew and the night, V129 people born and dying in town, then P16 and G107.
**To WE:** no horse-theft or trespass deed exists on X's branches; use `ValleyDeeds.record`. `CrimeWitness.witnesses` has changed here (the notice die counts deeds within a tick), so put your sight argument on top of `cloud-x-life`.

**QA's 2 to 9 s waking frames:** yes, the autosave, but the sleep's own, not a held-back one. Headless it is written inside the wake's frame (3.1 and 3.7 s measured, 1.6 to 1.8 s of CPU). In a window a worker writes it, and the hitch was the reading of the session: 280 to 430 ms, on top of 160 to 220 ms for the hours. Now both go in small parts behind the card.

## Handoff 2 (2026-12-22, second X session): the 13:35 ET order is done

**READY for Z: `claude/cloud-x-next` `183c7666e13d5169ca58c0749c8031cfe028ba68`.** One branch with all four items: crime, the defeat frame, lessons and words, the voice. It contains `cloud-z-all` `fbef1350`, the tip when this was written. **`chronicle/` changed: the PC rebuilds the DLLs** (goldens unchanged; decree cards show no sum until then).

**Green on that sha (headless Linux, not GPU-verified):** data_tools 80/80; overhaul_checks OK (report-only); defeat_frame 19/19 (run alone: it times frames); life_law 22/22, fix_defeat 19/19, life_companions 11/11, first_ten_minutes 9/9, crime_seen 9/9, fix_crime 13/13, fix_lessons, ws5b_watch_pursuit, ws5c_one_purse, valley_deeds_live, config_live_defeat 7/7, living_clock 21/21, valley_save_behind_play, voice_lines, voice_names, valley_crime_chain, m4_proof; input_lint `--scan game --strict-raw` 0.
**On its earlier merge `d97748d50`, not repeated:** life_skills, voice_slips.
**Red on the base too:** unified_playable_audit MENU_UX and player_words PW3 (on plain `fbef1350`); w_travel_live T4/T5, theme_fantasy_digest m4/m5, theme_data contest prize, quests_integrated M4-Q2, playable_wave3_wiring 1F (on `aa5df794`).
**Not run:** the full core profile, the full chronicle_ci, anything in a window.

**The defeat's frame.** The four hours were not the cause (about 10 ms, 0.1-0.3 s over midnight). It was the **autosave** the fight held back, written inside the wake's frame when headless: 3.4 and 12.4 s measured on the base with a save waiting; 7.3 s itself was not reproduced. In a window a worker writes the save, so a player's hitch was nearer 0.35 s. Now the hours pass behind the loading card (`valley_passage.gd`) and autosaves wait for the end of the 8 s grace.
- Longest frame: midnight defeat 59-99 ms (was 118-268), barrow with a save waiting 72-86 ms. Main-thread CPU time, best of up to three tries; under load the same work passed 0.1 s. The biggest single step is `day_rolled`, 40-50 ms quiet and up to 129 ms seen under load.
- Same Chronicle hash as the base after defeats from 18:00, 22:00 and 02:00 (seed 11).
- A second defeat is ignored; a save finishes the hours first; a load or leaving to the title drops the defeat.
- **Still there:** headless, that multi-second save frame now falls just after the grace. Sleep still runs in one call; QA's 2-9 s waking frames may be the same autosave (not measured).

**Known, not solved:** one signal 11 at boot in a scratch copy, on a worker in `voxel_craft_job.gd` `_native_stamp`, seen once, before any of our code ran. For whoever owns that job.

**PC must look at** (besides the lists below): the defeat's card fading in and out, its words "Darkness" / "The hours go by without you."; the tree is paused during it (matters for co-op); hub pages refresh over four frames at a door.
**Edits outside X's files, defeat part:** `living_valley.gd` (defeat, save/load/exit, autosave and page-refresh functions), `living_clock.gd`, `game_session.gd` (`before_save`), `valley_orientation.gd`, `valley_session.gd`, `game/ui/world_hud_orchestrator.gd` (`set_culture_context`).

**Next, if X goes on:** 1. what a burnt household is owed, once `claude/prod-burnt` (`TownMarks`, `valley_fire_alarm.gd`) is merged; 2. sleep's long frame, measured first, then through `valley_passage.gd`; 3. the follow-ups in `docs/cloud/x/law.md`.

### This session, part by part

| Part | Branch | State |
| --- | --- | --- |
| Voice | `claude/cloud-x-voice` `aa5df794e` | **READY for Z.** Already contains `cloud-z-all` `fbef1350`. Two suites are red and **not ours, proved on plain `fbef1350`**: `test_unified_playable_audit` 27/28 (MENU_UX "navigates cleanly", the same check) and `test_player_words` 10/11 (PW3, the same check) |
| Crime (QA audit 2 #4, lead 10:15 item 1) | `claude/cloud-x-crime2` `455120362` (on the voice) | **READY for Z.** Gates below |
| Defeat frame | `claude/cloud-x-defeat-frame` `b6888fff9` | READY, merged in `cloud-x-next` `183c7666e` |
| Lessons + AUDIT_2 #9 words | `claude/cloud-x-lessons` `c278f1be5` (on the voice) | **READY**, merged below |
| **All of the above in one** | **`claude/cloud-x-next` `d97748d50`** = voice + crime + lessons | superseded by `183c7666e` (top of this file). On this sha: data_tools 80/80; crime_seen 9/9, fix_crime 13/13, fix_lessons, voice_slips, life_law 22/22, life_skills 13/13, ws5c_one_purse exit 0; voice/theme lint at baseline, save_audit OK, input_lint `--scan game --strict-raw` 0 in 1216 files |

**`chronicle/` changed (lessons part): the PC rebuilds the DLLs.** A refactor plus two read-only fields (`directive_cost` both charges and quotes a decree); goldens 6/6 and 18/18 unchanged. Until the rebuild decree cards show the old words without a sum.

**Lessons:** an hour each, one a day across all weapons, "after dawn (06:00)". **Words:** the doubled article, "SITUATION", "ARMY", the trip card's date, "No sign now of...", decree sums are fixed (`docs/cloud/x/VOICE.md` section 8). "[@interact]" at the five places is a **QA reading artefact**: the screen shows the key cap, QA's driver reads `prompt_text()`. **For N:** the healer who only talks is offered only with `player.needs` = full; N's fix is on `claude/cloud-n-rv-audit2` `987998bc0`.
**Red on the base `aa5df794` too, not ours:** `test_w_travel_live` (T4, T5: 6 checks), `test_theme_fantasy_digest` (m4, m5), `test_theme_data` (contest prize), `test_player_words` PW3, `test_quests_integrated` M4-Q2.
**Trap:** `input_lint --strict-raw` without `--scan game` scans 0 files and proves nothing.
**Not run:** overhaul_checks_ci, the full chronicle_ci, the full core profile.
**PC must look at (lessons, words):** the drill ring (x43.5 z17.4), a lesson and the sky an hour on; the decrees page's longer price lines; the arrival card after a trip; the prompt cap with interact on a mouse button.
**PC-lane files (small):** `game/ui/kit/ui_keycap.gd`, `ui/models/civic_cards_model.gd`, `ui/strings/en_ui.json`, `scenes/menu/menu_format.gd`.

**Crime, what changed** (`docs/cloud/x/law.md`, last section): an arsonist seen in the 20 s a fire takes to catch is charged there and then; unseen is uncharged (the absent keeper no longer names you at night; the PC dungeons lane's note is followed: who only comes to the fire is no witness of the hand). A burnt granary costs its bread, 160..300 (300 measured in both test journeys), on top of the petty cap of 120; a plea does not halve it. The guard told takes the warrant at once and catches a walking player (8 s in the test); a sprint gets away. A robbed keeper counts the till on the hour and tells the captain. The assize shelters you 30 s, not for ever. Its card shows the whole sheet before the plea. The stocks take their two hours. Crimes answered in the cells are not charged again.

**Crime gates (headless Linux):** `test_crime_seen` 9/9 (new, in CI; run before the last commits, which touch only the two tests named next), `test_fix_crime` 13/13, `test_life_law` 22/22 on `455120362`; `data_tools_ci` 80/80 (run while that commit's test edits were being made); ws5b_watch_pursuit, valley_crime_chain, ws5c_one_purse, m4_proof, m4_proof_live_clock, m_deeds_live, valley_deeds_live, ws5b_people_save, spell_granary, town_voices exit 0, the last seven on earlier commits of this branch.
**Tests changed on purpose:** ws5b_watch_pursuit and ws5c_one_purse now tell the keeper who did it (they relied on his knowing an unseen arsonist); one_purse's purse covers the new fine; fix_crime CR7/CR10 and life_law LW10/LW16/LW19 fit the new fine, the watch coming mid-spree and the stocks served at once.
**Not done:** what a burnt household is owed (`TownMarks` is on `claude/prod-burnt`, not in this tree).
**PC must look at:** granary (x24 z-20) at 18:00, burn it and stay: who cries out, and the guard's stride as he follows you round the square.

## Handoff 1 (the session before; its next steps 1-5 are done, see above)

Written 2026-12-22 ~17:45 UTC at the lead's HANDOFF order (INBOX 10:40 ET). A stranger can go on from here.

### Branches (full sha, base, state)

| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-x-voice` | `aa5df794e391ccf339ac60cb2d87f8791f11b253` | `cloud-z-all` `c43a2c12`, then merged `cloud-z-all` `1c1b1a158` | **WIP, all gates below green except two noted; not marked READY** (`cloud-z-all` has since moved to `fbef1350`: merge it first) |
| `claude/cloud-x-voice-lint` | `161fe983bc7b12f287d94d134117758aa6ef375d` | `cloud-x-voice` `b7233447` | merged into `cloud-x-voice` |
| `claude/cloud-x-voice-names` | `7dc6fbfbd43456a49fde7be8578425acfbdb836e` | same | merged |
| `claude/cloud-x-voice-lines` | `973b02e22910135fffcba9f5a715010fd246a6a2` | same + lint | merged |
| `claude/cloud-x-voice-text-valley` | `8d621f3fe57dfda4d16e7304adc1637625ac049f` | same + lint | merged |
| `claude/cloud-x-voice-text-wide` | `3263aa6e122f0d8454cb3c49f1b4a7b357f14606` | same + lint | merged |
| `claude/cloud-x-fix-forge` / `-fix-companions` / `-fix-crime` / `-fix-factions` / `-fix-defeat` | `20228c37` / `e1907613` / `95fb61f5` / `6d1da4cb` / `da7665e2` | `cloud-z-all` | READY, **all contained in `cloud-z-all`** (checked with `git merge-base --is-ancestor`) |
| `claude/cloud-x-all` and parts 0-5 (`-reach`, `-skills`, `-factions`, `-companions`, `-property`, `-law`) | see the table below | trial-stage3 | merged earlier |

### What the voice branch holds (INBOX 08:15 ET items 1-5)
1. `docs/cloud/x/VOICE.md`: the style sheet (one rule, tone, never, one word per thing, kinds of text, names, the lint).
2. `game/text/voice_words.gd` `VoiceWords.money/unit/count/fill`: money is one word per theme read from the lexicon (`data/themes/fantasy/dialogue/lexicon.json` `currency.major` now copper/coppers; a barter theme's `theme.json` unit). Text passes on the valley (`-text-valley`: `{price|money}` templates, every prompt `[@interact]`) and outside it (`-text-wide`: creator, items, hamlet, inn, dungeons, codex, quests). CT-hidden sims left alone.
3. Names: `data/names/canon.json` (`realm-names-canon/1`), `game/people/valley_names.gd` filters every drawn pool; renames listed in `-voice-names`' commits (Orin Forge -> Orin Hartley, Torin Blackbow -> Torin Fairley, Hilda Hearthguard -> Hilda Brennick, Warden Aldric -> Warden Godwin, watchman Bram -> Ansel ...); ids unchanged; Belongard -> Belorgard (one stored id kept: `belongard_road_salt_escort`).
4. Lines: `game/text/line_memory.gd` `LineMemory` (saved as PLYR `line_memory`, row in docs/SAVES.md): no line twice to the player in a game day, picked by weather, hour, mood, what just happened, speaker; companions have 8 pools x 6 in `data/progression/companion_life.json` `lines`; a companion says one `joined` line over their head when taken on, and talk stays shut until a deed (the audit 1 item 7 rule kept at the merge).
5. `tools/voice_lint` (V01-V07, baseline only goes down, 13 planted-fault self tests) in data_tools_ci: 731 findings at the start, **350** now.

### Proved (on `cloud-x-voice` `aa5df794`, headless Linux, llvmpipe / NOT GPU-verified)
- `bash tools/ci/data_tools_ci.sh`: 80/80 on `e82ddd53` (the z-all merge plus the needs-prompt fix); the two later commits touch GDScript only, voice_lint re-checked 0 on `aa5df794`.
- theme_lint 0 at 12968; save_audit --check OK; input_lint --strict-raw 0; fork_drift fresh; config_reach 0 errors; voice_lint 0.
- Godot, each `XDG_DATA_HOME="$(mktemp -d)" $GODOT --headless --path game --script res://<test>`: test_voice_names 9/9, test_voice_lines 9/9, life_skills, life_factions, life_property, life_companions, valley_life_hook, **life_law 22/22**, fix_forge 9/9, **fix_crime 13/13**, fix_companions, fix_defeat, first_ten_minutes, valley_deeds_live, valley_crime_chain, ws5c_one_purse, ws5b_watch_pursuit, character_creator, all_31_models, z_belorgard_fit, flagon_door, inn_purse, n_fix_barrel_dog, n_needs_e2e, w_court_live, **w_fix_trade_live 9/9**: exit 0.

### NOT proved / known faults
- `test_unified_playable_audit` 27/28: MENU_UX "navigates cleanly" fails (`settings_widget_registry.size() == 43`). Our menu edits are text only; suspected not ours, **not checked on plain `cloud-z-all`**.
- `tests/ui/test_player_words` PW3 (10/11: title pages' "Slot N" words): fails on the base too (seen by both text parts).
- `test_config_live_people` hangs: its fake chronicle has no `event_count` (unchanged line in `valley_deeds.gd`); not ours.
- `test_wave10_codex_and_guide` (917 vs 916 entries) and `test_ui_strings` (one plural) fail on the base too (wide part).
- QA AUDIT_2: "[@interact]" printed raw in five self-reading systems (muster, sellswords, stable, land, Maud). The valley HUD swaps the marker (`valley_hud._apply_prompt` via `UiKeycap.marker_cap`); `prompt_text()` returns the raw marker by design. Suspect: QA read `prompt_text()`, or those systems draw their own label/WorldHudOrchestrator path. Check before changing anything.
- U's road_life ("bound for Uloholt" twice) is not in this tree; for U.

### Next steps, in order
1. Merge `origin/claude/cloud-z-all` (now `fbef1350`) into `claude/cloud-x-voice`; rebuild .so if `gdx/`, `chronicle/` or schema changed; re-run the gates above. **Done when** data_tools 80/80 and the listed suites green on the merge; then mark the voice READY here.
2. **Crime (lead 10:15 ET item 1, QA AUDIT_2 items 1-4), not begun:** a burnt granary charged when it is seen, not at the night report (`valley_deeds` record -> `valley_law` warrant at the moment of the witness); the fine a hungry town would ask (arson cost 20 coppers); the confession names only what is on the sheet (`valley_law` `charge_words` vs the plea line); the watch comes to a moving wanted player (watch pursuit target follows the player); recheck a fresh Arson an hour after a cells sentence. **Done when** a player-driven test (New Journey, keys, cards; model `tests/life/test_fix_crime.gd`) shows each.
3. **Defeat frame (lead 10:15 ET item 2), not begun:** `_wake_from_defeat` / `ValleyDefeat` runs four hours in one 7.3 s frame. Measure, then spread behind the fade as sleep does; same Chronicle hash before/after; no player-side frame over 0.1 s; a second defeat, save or quit during the fade safe. **Done when** a test pins the hash and the max frame time.
4. **Drill-master lessons take their hour (QA AUDIT_2 #5), not begun:** two lessons in one game minute; bound like the forge shift (`ValleySkillLessons`). **Done when** a second lesson inside the hour is refused and the clock moves.
5. **Voice sweep of AUDIT_2 #9, not begun:** Y's "stow the a sack", "SITUATION threat opens", "ARMY      the Empire..."; W's "No sign now of the ghost..." for parties never met; decree prices in words; the healer who is only a talk; the "[@interact]" question above. **Done when** voice_lint stays 0 and each line is fixed or handed to its lane in writing.

### Decisions and why
- One money word, **copper/coppers**, because the walked valley's one purse already counts coppers; crowns and pennies (creator, lexicon) were a second system. The word comes from the theme's lexicon, so a theme can rename it without code.
- Prompts use the action marker `[@interact]`, not a literal key, so a rebind shows the right key.
- The lint's baseline can only go down, and fewer findings only print a note (parallel parts reduce counts); drawn name pools are checked for twins, not against the canon (canon lists hand-written people only).
- At the z-all merge the audit 1 item 7 rule (no talk before a deed) won over the voice part's "talk right after joining"; the joined line is said once over the companion's head instead, with no extra notice (notice budget).

### Agreements with other sessions
- Z merges READY X branches into `cloud-z-all`; X puts later fixes on its own branches in small commits.
- CT's hide list `data/ui/out_of_play.json` (on `cloud-ct-ledger`) decides what the voice does not polish; `tools/voice_lint/scope.json` holds a snapshot and the lint reads the real file once it lands.

### Toolchain traps
- `bash tools/ci/cloud_linux_toolchain.sh` once per container; again after merging anything touching `gdx/`, `chronicle/`, `data/config/schema.json` or new `class_name` files (a stale class cache gives "Identifier X not declared": `$GODOT --headless --path game --import`).
- Never commit the ~800 generated `.import`/`.uid` files the import leaves (commit a `.uid` only for a script you added).
- Several Godot runs at once on this container get killed for memory: run two at a time.
- Counting "SCRIPT ERROR" with grep also matches the tests' own "0 SCRIPT ERROR" PASS lines.
- Tests that look for prompt words must not depend on case (`containsn`): the voice changes capitals.

### Open INBOX items not begun (stay in force)
- 10:15 ET item 1 (crime: QA AUDIT_2 items 1-4) and item 2 (the 7.3 s defeat frame).
- QA 14:50 UTC items 5 (drill-master lessons) and 6 (AUDIT_2 #9 slips, raw "[@interact]").

## Now

**Voice (INBOX 08:15 ET): all five parts merged on `claude/cloud-x-voice` `aa5df794` (contains `cloud-z-all` `1c1b1a15`). WIP, not READY: see the Handoff above for what is proved and the next merge.**

| Part | Branch | Commit | State | Gates |
| --- | --- | --- | --- | --- |
| style sheet + one money word | `claude/cloud-x-voice` | `b7233447` | merged | `docs/cloud/x/VOICE.md`; `VoiceWords.money/count` read the theme lexicon (fantasy: copper/coppers, was crown/penny) |
| voice lint (item 5) | `-voice-lint` | `161fe983` | merged | `tools/voice_lint` V01-V07 in data_tools_ci 78/78, 13 planted-fault self tests; baseline 731 -> **474** now (can only go down) |
| repeated lines (item 4) | `-voice-lines` | `973b02e2` | merged | `LineMemory` (saved, PLYR `line_memory`): no line twice a day, picked by weather, time, mood, what just happened; companions 8 pools x 6; road lines name the real road; thin pools filled (V07 74 -> 0); `test_voice_lines` 9/9 with two planted faults |
| names (item 3) | `-voice-names` | `7dc6fbfb` | merged | `data/names/canon.json`, `ValleyNames` filter on every drawn pool; no first name twice (Bram, Hilda, Aldric, Marta...); job-pun names gone; Belongard -> Belorgard; `test_voice_names` 9/9 with planted twin |
| text pass, wide (item 2) | `-voice-text-wide` | `3263aa6e` | merged | creator, items, hamlet, inn, dungeons, codex, quests: one money word, no caps/ids/units/(s)/[E]; creator 31/31, all_31_models 25/25, first_ten_minutes 9/9, inn/hamlet/reliquary suites green |
| text pass, valley (item 2) | `-voice-text-valley` | `8d621f3f` | merged | the walked valley: `VoiceWords.fill` (`{price\|money}`, `{days\|day}`) in the word tables, every prompt `[@interact]` (the HUD shows the bound key), sums in coppers, no caps/ids/degrees; tests that read the old words updated (life_skills, fix_forge, z_e_rule, flagon_door...) |

**PC must look at:** New Journey summary line (coppers, not crowns); the inn's bounty board card (sentence case); a companion's talk across a day (no repeats); guard barks in rain. PC-lane files touched (strings only): `game/ui/{items/exchange_window, screens/inventory_screen, screens/journal_screen, screens/chronicle_viewer_screen, chronicle_book, notice_toast_bar, models/character_inventory_model, models/crafting_workshop_model, codex/world_codex_model, codex/codex_words}.gd`, `en_ui.json`, menu `main_menu, spawn_picker, watch_mode, schema_config, creator/character_creator`, dungeon `dungeon_reliquary_bridge, dungeon_alchemy_alcove, dungeon_hazards_warden, puzzles/dungeon_puzzle_engine`. Not ours, seen: `test_config_live_people` hangs (fake chronicle lacks `event_count`, unchanged line); `test_player_words` PW3, `test_wave10_codex_and_guide`, `test_ui_strings` plural fail on the base too. Left for U: "bound for Uloholt" lines live in U's `road_life`, not in this tree.

### Repairs after QA audit 1 (all READY, merged or with Z)

**Repairs after QA audit 1 (AUDIT1_ORDERS items 4, 7, 9, round 2 #2/#3/#8/#10): all five READY for Z (forge already merged by Z in `a4d441fb`).** Base `origin/claude/cloud-z-all` `7e1c3003`.
Each repair is its own branch; none is READY yet.

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| fix 4: forge shift, skills, horse bond (+ R2 #11 lessons, timber post) | `claude/cloud-x-fix-forge` | `20228c37` | **READY** (contains `cloud-z-all` `4cdf9647`; re-run on that merge: fix_forge 9/9, life_skills 13/13, data_tools 76/76, save_audit OK, fork_drift fresh, input 0) | `test_fix_forge` 9/9 (6/9 fail before the fix), life_skills 13/13, life_property 15/15, hook 5/5, z_belorgard_fit 9/9, N home/weave/family e2e green; data_tools 76/76, lints 0, save_audit OK | forge (x22 z16) ~18:00: E -> '6-hour shift' toast, clock +6 h; E again -> 'after dawn (06:00)'; prompt '[E] Work at the Smithy: worked today, again after dawn (06:00)'. Farrier anvil groom once (+1 h), then disabled. Timber post (31.4, 13.3) 'taught all it can' toast at level 15. Lessons 10+2/level. Small edits outside: `scenes/valley/valley_hud.gd` `_smithy_prompt`, `valley_activity_stations.gd` (U's stables), `valley_sim_command_router.gd` |
| fix 7: companions earned, one free at most | `claude/cloud-x-fix-companions` | `e1907613` | **READY** (contains `cloud-z-all` `4cdf9647`; on that merge: fix_companions 11/11, life_companions 11/11 twice after an LC10 timing fix in the test, data_tools 76/76, save_audit OK, fork_drift fresh, input 0) | `test_fix_companions` 11/11 (3/11 before), life_companions 11/11, warband_live 40/40, m7_progression 32/32, full_world 50/50; data_tools 76/76, lints 0, save_audit OK | E on each companion at dusk: Maren's join open and first (the one free follower); Bram (a drill lesson), Alden (a good deed), Vespera ('Hear her out', third answer), Hilda (300), Torin (standing 25): join greyed last with the reason. Talk greyed until a deed. No PC-lane files |
| fix 9: crime charged, resist costs, fine clears, one record (+ round 2 #8 loan default on the one record) | `claude/cloud-x-fix-crime` | `95fb61f5` | **READY** (contains `cloud-z-all` `4cdf9647`; on that merge: fix_crime 13/13, life_law 22/22, data_tools 76/76, save_audit OK, fork_drift fresh, input 0) | `test_fix_crime` 13/13 (2/13 before), **life_law 22/22 (LW19 fixed at the cause)**, watch_pursuit, crime_chain 50/50, deeds_live, one_purse (one honest test fix), stall_manned green; data_tools 76/76, lints 0 | stall theft 07:30-17:00, then granary (x24 z-20) thatch with someone in view: arrest card 'Charged with: arson and theft'; Resist: hp -15, +30 bounty, card returns in 4 s, Flagon refuses a room; assize (x1.3 z-12) plead guilty: 'You confess to...', next morning no arrest, U shows Bounty 0. `living_valley.gd` `action_rest_tavern` small edit; no `game/ui` |
| fix: `test_life_factions` red on cloud-z-all (F5, F7, F9-F13) | `claude/cloud-x-fix-factions` | `6d1da4cb` | **READY** (test only; contains `cloud-z-all` `b274da63`, rebuilt .so for its chronicle change; on that merge: life_factions 17/17, data_tools 76/76, save_audit OK, fork_drift fresh) | `test_life_factions` 17/17 (8/15 before); data_tools 76/76, lints 0 | a commoner's daily watch stops near 450 (Warden); helping travellers on the road lifts standing to 650, then Elder at the hall by `cottage_ne` and a motion. **For Z (item 3):** 3-8 m before the Flagon door, E pays a room and sleeps with no prompt (4.0/3.2/3.0 m) or the barrel's '[@interact] Step up...' (6 m); the prompt agrees only within 3 m |
| fix R2 #2/#3/#10: one defeat one consequence, promised outcomes delivered, permadeath words | `claude/cloud-x-fix-defeat` | `da7665e2` | **READY** (contains `cloud-z-all` `4cdf9647`; on that merge: fix_defeat 17/17 with DF7/DW6/DB1 SKIP as written, config_live_defeat 7/7, data_tools 76/76, save_audit OK, fork_drift fresh). DF7/DW6 become hard checks once N's `cloud-n-fix-time` is merged (18/18 with it) | `test_fix_defeat` 17/17 (8/16 before), 18/18 with N's `cloud-n-fix-time` merged (its clock checks DF7/DW6 SKIP until N's `pass_minutes` is in the tree); config_live_defeat, life suites green; data_tools 76/76, lints 0 | bandit camp (-42,172) ~18:40, stand still: wake near (-34,122) 'dumped well clear', half the purse, bandits walk home; wolf den (108,136): wake on the green 'carried you to safety'; barrow: wake at the stair; New Journey > Advanced: the Ironman hint. Edits: `living_valley.gd` `_wake_clear_of_foes`, `valley_combat_encounters.gd` `stand_down`/victor kinds, `valley_defeat.gd` words, `schema_config.gd` one string (lane T's file) |

### Before the audit (kept for reference)

**`claude/cloud-x-all` @ `97976db3` is READY for the PC** (all five parts merged; contains `origin/claude/trial-stage3`
`c416fbbc` and `origin/claude/overhaul-integration` `29f4c86d`; gates green on this merge). `chronicle/` and
`data/config/schema.json` untouched: no DLL rebuild needed, goldens unchanged. Headless Linux only: nothing is
GPU-verified.

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0 reach audit + ValleyLife hook | `claude/cloud-x-reach` | `e0cb6679` | READY (in all) | `test_valley_life_hook` 5/5 | `docs/cloud/x/REACH.md` (before and after tables); 7-line hook in `living_valley.gd` (candidates, prompt, use, frame) |
| 1 skills and perks | `claude/cloud-x-skills` | `113948e6` | READY (in all) | `test_life_skills` 12/12 | `docs/cloud/x/skills.md` photos 1-5: post swings (stamina groove), skill toast, drill-master card (~x43.5 z17.4), forge-shift toast, K sheet card lengths. Outside: `actors/player/rig_actor.gd` (stamina mult), `combat/action_fsm.gd` (draw speed), `combat/dungeon_fight.gd` (reach/poise/pierce); **PC lane** `ui/models/character_inventory_model.gd` + 12 `en_ui.json` keys |
| 2 factions | `claude/cloud-x-factions` | `1b96bfec` | READY (in all) | `test_life_factions` 15/15 | `docs/cloud/x/factions.md` photos 1-8: banner at the hall (moved at the merge to `cottage_ne`, centre x10.5 z-31.5), join/door refusals, members' rooms, crier toast + notice board, cheaper stall. Outside: `valley_rank_verbs._watch_shift`, `surfaces/valley_surfaces.gd` buy_price relief, `FactionLedger.lapse_policy` |
| 3 companions | `claude/cloud-x-companions` | `1e9a69b4` | READY (in all) | `test_life_companions` 11/11 | `docs/cloud/x/companions.md` photos 1-7 (Hilda and Alden now 6 m either side of the Flagon door, 2 m out). Outside: `combat/warband/valley_war_band.gd` (`_member_fell` + 3 funcs), `CompanionParty` gear/camp_rest |
| 4 property | `claude/cloud-x-property` | `aee9dbbf` | READY (in all) | `test_life_property` 15/15, `test_m_valley_homes_rules` 7/7 | `docs/cloud/x/property.md` photos 1-8: Eastgate Cottage (x32.75 z-11.75) for sale, furnishing props (bench, planter, lamp post, barrel). **Behaviour fix:** `valley_session.advance_world_days` moved the Chronicle twice a day roll (a night cost two days); now once |
| 5 law | `claude/cloud-x-law` | `a7d9a3e8` | READY (in all, with the merge fix) | `test_life_law` 22/22 (twice on the merge) | `docs/cloud/x/law.md` photos 1-5: lock-up pen (~x56 z-10), the hooded fence behind the Flagon 19:00-05:00 (~x-28 z-29; **his body was not built headless: check it renders**), assize 3.5 m W of the waystone, well drop, honest stall refusing. Outside: `valley_deeds.gd` record/steal, `valley_deeds_presenter.gd`, `TrialSim`/`DisguiseSim`/`CrimeWitness` small additions; `docs/FORK_DRIFT.md` regenerated |

**Gates on the merge (`claude/cloud-x-all`):** data_tools_ci 70/70; overhaul_checks OK (report-only, 2 PASS / 4
NEEDS_PC); save_audit `--check` OK (481 entry points, 228 rows); theme_lint 13067 = baseline, 0 T01/T02; raw_rng 0;
l10n `--strict` 0/0; input_lint `--strict-raw` 0; config_reach 0 errors; fork_drift fresh. All seven life suites
green (registered in `run_godot_headless_ci.ps1`; `test_life_law` takes ~12 min, mostly real-time waits). Wider:
first_ten_minutes 8/9 (TM04, known), unified_playable_audit 28/28, rank_verbs_live, manor_live, town_crisis,
valley_vitality, warband_live, extended_wiring_save, ws7_economy, valley_deeds_live, p6b_live_combat, ws5b
watch_pursuit, valley_crime_chain, ws5c one_purse, valley_polish 21/21, player_words 4/4 all green. Not run: the
full `-Profile core` sweep.

**Pre-existing, not ours (seen on the base `e0cb6679`):** `ui/models/tests/test_all_31_models_multi_theme_and_l10n`
20/25: missing `directive.kind/hint.declare_war:<id>` strings in `CivicCardsModel` (Stage 3 C21; PC lane `game/ui`).

**Fixed at the merge:** the realm's hall and the house for sale both used `cottage_e` (hall moved to `cottage_ne`);
an unpaid Flagon rest told the player they slept (now it names the room price, `living_valley.action_rest_tavern`);
`test_life_law` was flaky when a theft lifted one ware (now earns its room money at the forge first).

**Follow-ups (not built):** a perk unlocking during play (code path shared with the level toast); perk verbs and the
riposte window in combat; a drill-master body; `declare_truce`/`charter_guild` effects and watch bodies for
fund_watch; the K sheet promote button still skips the hall's dues (PC lane `game/ui`); a death in a real fight and a
walk-out at broken staged end-to-end; inheritance (`record_notable_death` has no live caller); escaping the lock-up,
laundering, the heist sim, more assize defences; voxel structures for the assize and lock-up. `test_life_factions`
calls `action_rest_tavern()` after walking to the Flagon's rest point instead of pressing E there.

## Log

- **2026-12-21 ~20:55 UTC:** Session start. Base `origin/claude/trial-stage3` (`c416fbbc`) per INBOX_X. Linux toolchain bootstrap running; reach audit (`docs/cloud/x/REACH.md`) in progress.
- **2026-12-21 ~21:35 UTC:** Linux toolchain OK (Godot 4.8-beta5, 3 .so built, import clean). Reach audit pushed (`docs/cloud/x/REACH.md`): XP from hits, rank verbs at two cards, war band bodies, the estate at the waystone and witnessed theft/arrest are reachable; perks have no effect in play, recruiting/joining/promotion/trials are panel-only, motions never resolve, no reputation-gated door, no house in town, no world stash, no prison time, disguise unread, fences and syndicates headless-only. Added `ValleyLife` (a provider hook on the interact key) and `tests/life/life_journey.gd` (New Journey + walk/press/card helpers). Five parts started in parallel worktrees.
- **2026-12-21 ~22:35 UTC:** Part 3 companions done (`1e9a69b4`): six companions wait in town with terms; four join and follow as war-band bodies; approval spoken after deeds; camp at night; lent weapons change the body's family; parting and death with words. Wired but not staged end-to-end: a death in a real fight, a walk-out at broken.
- **2026-12-21 ~23:30 UTC:** Parts 1 skills, 2 factions, 4 property done on their branches; merged with 3 companions into `claude/cloud-x-all` (`bf803612`). Clash fixed at the merge: factions' hall and property's sale both used `cottage_e`; the hall moved to `cottage_ne`. Law still in progress. Not READY yet: needs the law part, the full life suite on the merge, the wider valley suites against the `advance_world_days` fix, and a re-merge of `claude/overhaul-integration` when it moves (still `29f4c86d`).
- **2026-12-21 ~23:45 UTC:** All four merged parts green together on `claude/cloud-x-all`; wider valley suites green against the `advance_world_days` fix (only the known TM04). Found pre-existing on the base: `test_all_31_models` 20/25 (C21 declare_war strings). Integration still `29f4c86d`.
- **2026-12-22 ~00:10 UTC:** Part 5 law done on its branch (22/22) and merged (`16511ec9`). On the merge: data_tools 70/70, overhaul OK, all lints 0/baseline, save_audit OK; skills 12/12, factions 15/15, companions 11/11, property 15/15, homes 7/7, hook 5/5, watch_pursuit, valley_crime_chain, deeds_live, one_purse, unified audit 28/28 green; first_ten_minutes only TM04 (known). `test_life_law` 15/22 on the merge: the night rest after buying the disguise does not happen (the fence's card stays open). Moved Hilda and Alden off the Flagon's rest step (not the cause); probing.
- **2026-12-22 ~00:50 UTC:** Law failing on the merge was a flaky test (one lifted ware left 2 coppers, too little for a room, and the rest failed silently). Fixed the test, and the game's misleading rest toast; law 22/22 twice. REACH.md after-table added. `claude/cloud-x-all` `97976db3` READY.
- **2026-12-22 ~09:35 UTC:** New session. INBOX_X read (QA audit 1, AUDIT1_ORDERS: X owns items 4, 7, 9). Linux toolchain OK on `cloud-z-all` `7e1c3003` (Godot 4.8-beta5, 3 .so, native smoke OK). Three repairs started in parallel worktrees, one branch each, each reproduced first by player input as QA did.
- **2026-12-22 ~10:15 UTC:** INBOX_X round 2 read. Added to fix-crime: the loan default on the one wanted record. Added to fix-forge: drill-master lesson jumps, timber post that never teaches (if small). New branch `claude/cloud-x-fix-defeat` for round 2 #2, #3, #10. Round 2 #7 (striking townsfolk) is an owner decision: not built, the crime repair will say what it takes.
- **2026-12-22 ~11:45 UTC:** fix-forge done (`e66f68b1`): one bound for the shift and the grooming in `ValleySkillLessons` (saved, once until the next 06:00), every route through `_handle_day_labour`, time paid on the living clock. Lessons 10+2/level; the post says it teaches only to 15. Four tests that farmed the forge (life_property PR4, N home/weave/family) now work one shift and credit other days by code, commented. Seen on the unfixed base too: `test_life_law` LW19/LW21 red (fix-crime takes them). `cloud-z-all` moved to `4cdf9647` (tracks `.import` files now): building a verify tree to re-run every fix on the fresh merge.
- **2026-12-22 ~12:30 UTC:** fix-forge merged with `cloud-z-all` `4cdf9647` (clean) and pushed (`20228c37`): READY for Z. Cosmetic seen: a refused second shift within 1 s of the first stacks the success toast under the refusal (Z's stacking), harmless.
- **2026-12-22 ~13:00 UTC:** fix-companions and fix-crime done on their branches (reports in the table). Striking townsfolk (R2 #7, owner decision) not built: it needs residents as melee targets, an Assault/Wound deed on a hit through `ValleyDeeds.record`, and the resident's reaction. Old saves: fines posted before the crime fix join the one record only when paid. Found: X's own `test_life_factions` is 8/15 on cloud-z-all (same on the unmodified tree, once SIGABRT): new branch `claude/cloud-x-fix-factions` started from `4cdf9647`.
- **2026-12-22 ~13:20 UTC:** fix-defeat done on its branch. QA R2 #10 was half right: in the walked valley Ironman never kills (the body's kill path is not in `COMBAT_KEYS`); it means one save and, with an heir, the heir takes over. The hint now says that. Left, not X's: wolves can rob (victor `environment`); a debt defeat with an empty purse takes nothing; with an heir under Ironman the robbery lands 0.2 s before the heir succeeds. Fresh-merge check of companions: `test_life_companions` LC10 (parting) red on the merge with `4cdf9647`, back with its agent.
- **2026-12-22 ~14:10 UTC:** fix-crime READY (`95fb61f5`, merged with `4cdf9647`, all green). fix-companions READY (`e1907613`): LC10 was a timing flake (two checks hang on valley time read after a fixed 40 frames); the test now reads the walking-off count 3 frames after dismiss and waits up to 300 frames for the waiting body, and prints each condition. No game change.
- **2026-12-22 ~14:40 UTC:** fix-defeat READY (`da7665e2`). Its clock checks skip with their numbers until N's clock path is merged (sky 2 min vs Chronicle 120 min on this tree: the R2 #8 drift, N's fix).
- **2026-12-22 ~15:00 UTC:** Z merged fix-forge (`a4d441fb`). fix-factions done: the game was right, the test stale. P's soak capped routine watch standing at 450 (`ROUTINE_STANDING_CEILING`, WORLD_VITALITY P2 S14, on purpose), so 14 watches no longer make an Elder. The test now earns the rest by helping on the road (E, 'help'; `travel.encounter_rate` 3 for the walk, as Y's wild-encounter test does), rests by a real E at the Flagon, and saves/loads by F5/F9 key events. SIGABRT not reproduced in 4 runs. Found for Z: E rests 3-8 m from the Flagon door with no or wrong words (table above).
- **2026-12-22 ~16:00 UTC:** fix-factions READY (`6d1da4cb`). Every X repair from audit 1 and round 2 is READY. Open, not X's: the Flagon E range (Z, item 3); the defeat's clock (N's `cloud-n-fix-time`); wolves robbing (victor kinds); striking townsfolk (owner decision).
- **2026-12-22 ~13:20 UTC:** New session. INBOX_X 08:15 ET read: next job the game's voice on `claude/cloud-x-voice` (from `cloud-z-all` `c43a2c12`). VOICE.md and `VoiceWords` pushed (`b7233447`); fantasy lexicon currency now copper/coppers (was crown/penny, which the character creator showed). CT's hide list (`data/ui/out_of_play.json`) is on `cloud-ct-ledger`, not yet in `cloud-z-all`: the lint reads it when present. Toolchain building.
- **2026-12-22 ~13:55 UTC:** Voice lint merged into `claude/cloud-x-voice`. It found twin first names Bram (companion vs a watchman) and Hilda (companion vs a road name); the names part takes them. `cloud-z-all` moved to `8ad22a4b`: re-merge before READY.
- **2026-12-22 ~14:45 UTC:** lines, names and the wide text pass merged into `claude/cloud-x-voice` (`795a0c04`); voice_lint 474 findings (from 731). The lint now checks drawn name pools for twins only (canon lists hand-written people).
- **2026-12-22 ~16:10 UTC:** valley text pass merged; `cloud-z-all` `1c1b1a15` merged in (10 conflicts: companions keep the repair's rule, no talk before a deed, then LineMemory's pools; crime/law/needs keep VoiceWords; the warden duel takes the other lane's new words). gdx changed in z-all: .so rebuilt. data_tools 80/80 after N's new needs prompts moved to `[@interact]`; theme_lint 12968 = baseline, save_audit OK, input 0, fork_drift fresh, config_reach 0 errors. voice_lint 731 -> 350.

- **2026-12-22 ~17:45 UTC:** HANDOFF order read. Voice merged with `cloud-z-all` `1c1b1a15`; suites green on `aa5df794` except unified audit MENU_UX (suspected not ours) and PW3 (base). Handoff written at the top.
