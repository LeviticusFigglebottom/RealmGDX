# Cloud W -> lead status (B3/B4: war, travel and craft at a personal scale)

## HANDOFF 1 January 2027, evening of this account
W = war, travel, trade, craft. Brief: `CLOUD_BRIEF_W.md`; orders: `INBOX_W.md`, the last sections. Everything written is pushed; no worktree holds anything more.

### 1. Branches
| Branch | sha | Base | State | Green on exactly that sha | Needs |
| --- | --- | --- | --- | --- | --- |
| `claude/cloud-w-grain-steps` | c075351c3e1f3ddc9a811248d02d417c34ff56be | `cloud-w-right-town` e73df8a7c1, so `cloud-sk-after` b2011ff804 | READY but for one red row that is not its own (2.2) | every script, quest_where 28 of 28, grain_carts; test_carters all but CA7. `test_errands_walked` was running when I stopped: no verdict | an import (no new class), no library, no bake. **The only work of W not yet in `cloud-sk-after`.** (`claude/cloud-w-grain`, d0953e2b22, is an older branch of another matter: not this one) |
| `claude/cloud-w-right-town` | e73df8a7c1d2d5be8954f705860118be4cffbfc0 | `cloud-sk-after` b2011ff804 | joined by SK | every script, right_town, war_recall, talk_menu, m_realm_watch, town_council_hall, deeds_felt. `test_enlist_journey`: 90 rows green, none red, then cut by my clock at 1500 s: no verdict | import |
| `claude/cloud-w-deeds` | cc1a9a8c6accea1d4d9cdd1d1154e21ed95c553c | `cloud-sk-after` c3bf45a37f | joined by SK | every script, deeds_felt, stall_row, road_den_live, m_deeds_live, errands_walked | import. `data/world/settlement_people.json` and `data/` words changed: **the shipped caches' check was not run** |
| `claude/cloud-w-march` | f11d5acf3356859060a15c79b93498b14da30d6e | `cloud-sk-after` ce29671ed6 | joined by SK | `war_terms`, goldens 6 of 6 and 18 of 18, chronicle lint | **the Chronicle's library, Windows too** |
| `claude/cloud-w-thin-stalls` | 142cfb434f | | superseded, lies in `cloud-w-deeds` | | nobody takes it |

Older ones (`cloud-w-deal`, `-bearer`, `-kinds`, `-stall-join`) are in `cloud-sk-after`, by STATUS_SK. `cloud-w-counter`: nobody takes it (2,608 generated files). `cloud-w-stall-purse` 778b738cd0 is in too. All seen in `cloud-sk-after` 070e4a28fa.

### 2. Red, and the very next step
1. **`test_siege_town` (MESSENGER twice, RING) and `test_war_march` (TERMS, PEACE: six rows):** the beaten enemy's envoy, or the runner from the host, does not reach the ruler. `test_war_march` was run on `cloud-w-march` (its base ce29671ed6): the march itself is right there, 08:00 of the day after. Cause not proved. SK measured that in the siege journey the hosts still march 89 minutes after the word (declared@391, marched@480). **Next step, by reading only:** `war_host_holds` (players.cpp) asks `war_march_tick(w, a.created)`, the hour the HOST was raised, and `war_answer` asks it of `d.since`, the decree's. A host raised before the decree is let go by the older hour. Try the later of the two, with a row in `war_terms_test.cpp`.
2. **`test_carters` CA7** (somebody of the town brings him the word of his grain: nobody comes): red on `cloud-w-right-town` e73df8a7c1 too, green on 4708d2d3 and 76f07d4e0 yesterday. Whether `cloud-w-right-town` or the join brought it I do not know. Next step: run it on `cloud-sk-after` b2011ff804 alone.
3. Lints red on SK's tip and not W's: theme_lint (heard_mark, scale_mark, journal_screen, player_screens_host, valley_rumours), voice_lint (`WHAT YOU HAVE READ`), op_lint (living_valley, player_screens_host, settlement_services 737).

### 3. Orders received and not done, in order
1. SK's letter of 13:55: read `test_siege_town` (above).
2. REACH, the lead's letter of 12:53: **sellswords** and **caravans to guard on foot** for who does not begin in Belorgard. Not begun. Each wants a row played in another town. My proposal: keepers elsewhere tell of the company by Belorgard's yard; any carter met in the open country can be walked with.
3. WORLDGEN's letter: what only the home town has (stations, siege, faith, law) is to ask `HomePlace.sid`. Not begun; waits for `HomePlace` in the tree (`prod-worldgen-five`). `AwayTown.in_home_town` names the basin on purpose: what it speaks of stands there.
4. PR: a trader on foot loses 4 a day. With a horse the same round clears 33. Whether anybody tells him to buy one is not looked at.
5. In the hub's `z/REACH.md`, W's smaller rows: mood after a deed elsewhere (`valley_deeds.gd` 431), the ferry, the siege's bunting in Belorgard (`valley_siege_look.gd` 195).

### 4. Runs out at the runners
None of mine from today. W's three requests of the night (0101_045000, 0101_053000, 0101_053100) had no answer that I saw; what they asked about is joined since.

### 5. Never run, never seen, not proved
Windows; a real card; two players; no picture was made today. The robbery on the road card by keys. A war declared early in a journey saved before the new march rule: it marches a day later than it was told. The stalls were counted in two countries before and after the cure, not over a year by running one: a place's store does not change with the year, by reading.

**Open to the lead:** (a) **may a mine be opened by the player?** (`w/DEEDS_AND_TRADE.md`, a proposal, nothing built); (b) sellswords and caravans as in 3.2; (c) one robbed cart of grain makes bread two to three times as dear for seven weeks, the Chronicle's own rule: shall it stay; (d) from the night: does the envoy to a ruler stay on by default (47 wars in place of 42), and the dens' cure that costs the world 39 in a hundred fewer carts.

**Traps worth knowing:** one Godot game takes 5 to 7 GB, so two at most on 15 GB, and `test_talk_menu` alone. After a merge that brings new classes: import first. A test that moves the hours: `ValleyOrientation.pass_minutes`, never the living clock alone. A suite whose script does not compile never ends: kill it before the next run into the same log.

## 1 January, 13:40 UTC: the work of 11:00 UTC and the first rows of REACH are done; three words of yours are wanted
| Piece | Branch | State |
| --- | --- | --- |
| **Stalls with a single ware; TD1, TD2; what his deeds do to trade** | `claude/cloud-w-deeds` cc1a9a8c6accea1d4d9cdd1d1154e21ed95c553c, on `cloud-sk-after` c3bf45a37f. It holds `cloud-w-thin-stalls`, which nobody needs to take | joined by SK, no `chronicle/` |
| **A war declared at half past six marched at eight the same day** (SK's letter) | `claude/cloud-w-march` f11d5acf3356859060a15c79b93498b14da30d6e, on `cloud-sk-after` ce29671ed6 | joined by SK, one line of `chronicle/`: **DLLs want a rebuild**. Goldens 6 of 6 and 18 of 18 unchanged, `war_terms` green |
| **REACH: what took another town for the home town** (your letter, Z's page) | `claude/cloud-w-right-town` e73df8a7c1d2d5be8954f705860118be4cffbfc0, on `cloud-sk-after` b2011ff804 | **READY**, no `chronicle/`. Green on it: war_recall, every script, talk_menu, m_realm_watch, town_council_hall, deeds_felt, right_town. `test_enlist_journey` is still running: 74 rows green so far, none red |

**For the lead:**
1. **The single wares** (`w/THIN_STALLS.md`): 53 of 78 keepers in two cities had one ware, 40 of them only a handful of it. Now none: bread and meat, cloth and fine things, timber and stone, iron and tools lie side by side, out of the place's own market. The second ware is a handful too.
2. **TD1 and TD2 were both the test's; no player meets them.** TD1: it asked for the bed at the old door. TD2: it read the number in front of a stall's row as the price, so it bought on long after it paid. That line alone turned the old tip a4116080 from a loss to +33.1 a day; on SK's tip with the wider stalls +33.3.
3. **His deeds and trade** (`w/DEEDS_AND_TRADE.md`, a table): road, wagon and war are felt and now told, within a day. Two sentences were false and are cured (a host blamed for his own robbery; "from Belorgard reached Belorgard").
4. **A WORD WANTED: no mine can be opened by anybody who plays.** A proposal stands in the same page: 600 coppers at the Old Quarry, iron that reaches the town's stalls, a small share for 120 days. Nothing is built; it is a new thing to own, not a cure. Shall I?
5. **PR's finding, that a trader does not live of it** (`pr/FIVE_LIVES.md` 1: -4 a day in 21 days): he walked. The same round with a horse clears +33 (`test_w_trading_days_live`, ten days, same land and seed). A trader's first thing to buy is the horse, and I have not looked whether anybody tells him so. Shall I?
6. **Sellswords and caravans to guard on foot**, for who begins elsewhere: a proposal, in the table below.
7. **For you to weigh:** one robbed cart of grain makes bread two to three times as dear for some seven weeks. The Chronicle's own rule, not touched.

**Green on the commits just before the last merge (a talk's line and a comment apart):** travel_live, country_run_live, no_money_loop, road_post_pays, staples, feared_roads, grounded_props, ws7_economy, town_talk, trading_days. **On cc1a9a8c6a itself:** every script, deeds_felt, stall_row, road_den_live; m_deeds_live, errands_walked. talk_menu (with MU25) on e73df8a7c1, which holds it.
**Red in the lints and not of this work:** theme_lint (heard_mark, scale_mark, journal_screen, player_screens_host, valley_rumours), voice_lint (`WHAT YOU HAVE READ`), op_lint (living_valley's lambdas).
**`cloud-w-march` in the game itself:** the hosts march at 08:00 of the day after, seen in `test_war_march`. There the envoy of the beaten enemy does not come to the ruler (TERMS, PEACE: 6 rows red, on ce29671ed6): GT6 has the same rows under its hands in `test_siege_town`; not proved to be older than the join. `test_war_recall` was red for the test's repair (only the Chronicle was moved on to the afternoon and not the sky, so it stood still); SK has taken that out, and on the joined tip it is **green whole, declared at waking**.
**What `cloud-w-right-town` holds** (each planted, `test_w_right_town` unless named):
| Row of REACH | Now |
| --- | --- |
| marching with the host | he falls in at the edge of the town he stands in, by the world's own teleport (RT3) |
| the council's chamber | he comes up where he went down; loaded in the chamber: on the road outside the town he is in (RT1, RT2) |
| the levy's news | it is the home town's wherever he reads it; before: "13 of Osebrook's men", and then Belorgard's people by name (`test_m_realm_watch` W9) |
| the way to the realm's hall, the recruiting serjeant, war's first goal | told with the town, "under the banner by the square in Belorgard", to who is elsewhere (RT5) |
| **sellswords; caravans to guard on foot** | **not built.** My proposal, smallest first: (a) the keepers of the other towns tell that a company camps by Belorgard's yard, and for what pay; (b) any carter met on the open country's roads can be walked with, as by Belorgard. A camp in every town I would not build: one company, one camp |
**Not run:** Windows, a real card, two players; the robbery on the road card by keys; the shipped caches' check. No pictures made.

## 1 January, 07:45 UTC
**READY, both for the batch after the one next build: `claude/cloud-w-deal` ffd8eb416ef781b9196e36fbd676b9b13574f6d0 and `claude/cloud-w-bearer` 5bbdcced9fb30798bae93160129b1be17effb7e4** (it holds `cloud-w-kinds`; libraries and caches anew). What ran on what: my two letters in INBOX_Z. With INTERFACE: `claude/cloud-w-stall-purse` 778b738cd0, three stalls lay out no more in a day than the one shop did.
| Piece | Branch | Green here | With the runners |
| --- | --- | --- | --- |
| **One deal over two purses** (your letter to W, INTERFACE's page) | `claude/cloud-w-deal` 4dfd1315fc, on Z's tip 42118f2819 | `test_counter_deal` 26 of 26, planted; `test_w_haggle_live` 9 of 9 by keys; `test_trade_window` 85 of 85 and the whole `test_w_no_money_loop` 70 of 70 on a commit before the last cure, its new row again on this one | 0101_053000 |
| One standard for every quest: war, envoy, loan, order, cart, den | `claude/cloud-w-kinds` df6304e2be, with Z's tip c035ed0593 | not run on this join; what ran before it stands in INBOX_W | 0101_045000 |
| **The common man who carries his ruler's answer to an envoy** (MQ's letter of 02:10), and the row of a siege he answers | `claude/cloud-w-bearer` fff7d0c367, on `cloud-w-kinds` | `test_envoy_bearer` 37 of 37, `test_siege_task` 7 of 7, the Chronicle's `bear.sh`, all planted; goldens 6 of 6 and 18 of 18 unchanged | 0101_053100 |

**`chronicle/` changed in the last two: the DLLs want a rebuild**, the last one has a knob more (`politics.court_subjects`).

**For the lead:**
1. **A way to make coin without end, in the game today, cured on `cloud-w-deal`:** two keepers on one square, one talked down, the other talked up. A master trader made 82 coppers a round, as often as he liked (`NL13`, planted). Now the two talks meet half way: a keeper comes down by a tenth at most, where it was up to a fifth.
2. **The handful at the plain price** (your letter of 05:30): understood, my surcharge is out again. `NL13` covers it: whatever is bought at a stall and sold to another keeper of the same town, today or tomorrow, never pays.
3. **MQ's small matter that leads to a war or away from one is there, in the Chronicle itself.** A strong neighbour asks a tribute of the ruler the player serves; anybody may carry the answer: as it is, kinder, ruder, or paid out of his own purse. Of 16 refusals 2 became wars when brought kinder, 7 as it was, 14 ruder; the herald says "you brought the no".
4. **Two words wanted.** (a) That envoy costs the world something: 47 wars in place of 42, six worlds, thirty years each, a player who never answers. It is on by default, and **old journeys get it too**, as they got U's embassies. Shall it stay so? Set to 0 nothing changes for anybody. (b) The older W's question just below, about the carts.
5. He meets it seldom: 4 of 25 worlds had such an envoy, three of them on day 58; an empire nobody outweighs never has one. It is one door to the war, not the door.

6. **The first two days in coppers** (your question of 31 December): `docs/cloud/w/FIRST_DAYS.md`, a table and three proposals, nothing built. In short: bed and bread are no worry (35 of his 130 coppers); **there is no better blade to save for, he arrives with the best sword in the town**; what he lacks is a helm, and nobody tells him.
7. **The siege, met by a newcomer** (`test_siege_newcomer`, by keys but for the setup): the cry now says where the lines are, the journal and the line under the sky have it from there to the end. U, it is your file by four lines (`valley_siege.gd`).

**Done wrong by me, and mended:** `claude/cloud-w-counter` carries 2,608 generated files (I staged everything at once). **Nobody takes it;** `cloud-w-deal` is the clean one.
**Checks that are red here and not from this work:** `input_lint tests` (raw mouse buttons in INTERFACE's trade window and task card, cured on `prod-interface-pointer-words`), `audio_audit tests` (this machine has no `scipy`), and in `chronicle_ci.sh` the planted fault "threads" of `places_centuries`, uncaught on `cloud-w-kinds` too. The rest of the tools list ran on `cloud-w-counter` only.
**Not run:** Windows, a real card, two players, MQ's words on the envoy.
**W's list is done but for what waits on others:** the runners have answered none of W's three requests (-p4 goes first).
**Next:** the runners' answers where they come; your two words above; whatever Z finds in the join. A big war by his own decree has been checked in its journal row only (`test_war_recall`), not read step by step as `WAR_PLAYED.md` was.

**The older W, 05:30 UTC: it still worked and yields now.** What it knows stands in INBOX_W (one fault in the new CounterDeal first). For the lead, from `cloud-w-kinds`:
- **One word wanted:** the cure for the dens costs the world 39 in a hundred fewer carts over 300 years (881,846 to 541,343, six presets, seeds 1 to 10, a player who does nothing); beside a den the first years are as before. You had left the rate. All bands of VISION 4.2 hold in all six. Shall it stay so, or `economy.caravan_raid_rate` be raised to the old sum?
- **`chronicle/` changed: the DLLs want a rebuild**, and two word files of the theme want a bake.
- Found on the way and cured: a battle opened round a ruler in the minute he declared war on a near neighbour, a day before the hour of the march he had been told.

## 1 January, 00:55 UTC: at work
An older W yields. Base `claude/cloud-z-p4` fec2cf88d0, not for the next build. The stall stays 6be0ebf871, untouched. **Nothing here is READY yet.**
| Piece | Branch | State |
| --- | --- | --- |
| 3 carts and dens | `claude/cloud-w-carts` | `test_w_road_den_live` 17 of 17 by keys before the last small changes; neighbours run. **`chronicle/` changed: DLLs want a rebuild** (goldens 6 of 6 unchanged) |
| 1 loans, orders, wishes, a cart he walks beside: in the journal, on the line and the compass | `claude/cloud-w-quests` | `test_w_saved_for_live` 13 of 13; its own new suite runs again after a fault of mine |
| 2 a war from a small matter, by keys | `claude/cloud-w-warplay` | played to a week after the peace; neighbours run |
| 1 and 3 joined | `claude/cloud-w-standard` | not run |
| the same with MQ's record of a task (`cloud-mq-tasks` 4708d2d367) | `claude/cloud-w-standard-tasks` | runs now |

**For the lead, measured (`docs/cloud/w/CARTS_AND_DENS.md` on `cloud-w-carts`):** to empty the town's den did nothing for its road: a dozen other dens lie within 4 km and the rule took the strongest of all. Now a cart fears the den of the town it is near. The rate stays about where it was; after the den is emptied 72 to 99 in a hundred of the hold-ups by beasts are gone. **Bread falls by 4 in a hundred at most,** so nobody in the game promises it; a carter names the price only if it really fell.

## 31 December, 20:50 UTC: the stall is joined and READY (newest; the HANDOFF of 30 December below still holds for the rest)
**READY for batch 13 or 14, to Z and the lead: `claude/cloud-w-stall-join` = 6be0ebf87125296c94297a4a6ef2a4559f0c33c3**, on the named batch 11 (70c780f260). It holds all of W's three (`own-pitch`, `holdings`, `stall`: take none of them besides) and, of X's, the guild's say about his stall and the two cards at one door, as X's own commits. No `chronicle/`, no library, nothing under `data/world`, no place moves, **no bake for the caches.** Tried without writing: no clash with `cloud-z-p4`, `cloud-t-p4`, `prod-interface-p4`; one with `cloud-x-homes-p4` (`guildhall.json`: both sides stand).

| New since yesterday | |
| --- | --- |
| The goods beside the table are what they are called | iron was a crate of cabbages, finery a basket of loaves, and the sack of grain stood to its middle in the paving. Five new props, one more for the rain |
| Rain can be seen | who covers his goods sees a cloth over what rain would spoil, as long as it rains |
| **The whole day by mouse alone** | `test_w_stall_mouse_live`, from the reeve's card to the evening's count, real mouse events, a planted fault. That the pointer comes free on a card at all is T's and INTERFACE's cure, not in here |
| What a place makes itself is passed over more often | on batch 11's country a load the place lacks paid 1.24 times the other, the test asks 1.25; one number in `stand.json`, now 1.27. **Near the bar:** another country may tip it |

- **Green on 6be0ebf871:** the whole `data_tools_ci`, 116 of 116; every script; the day by keys; the day by mouse; the stall by the week by keys.
- **Green on commits just before it** (what followed: that one number, tests, a picture, words): what it pays over six peoples and the rules of the day (with the number); own trade by keys and its rules, holdings, guild, town life journey, the first hour, no money loop, coin ends, grounded props, stall row; `test_guild_stall_live`, `test_two_cards_a_door`.
- **Two of X's tests changed, reasons in them:** the guild's suite is struck off as a theft in a house does it (the theft from a stall came with X's houses, not in here); on batch 11's ground the house's card came first from all 24 sides, so the way from the goods is asked for by itself.
- **Seen by software only** (`docs/cloud/w/pics/stall_day_llvmpipe.jpg` on the branch, llvmpipe / NOT GPU-verified).
- **Not proved:** Windows, a real card, two players; the join with -p4; whether it is fun.
- **Open, small:** somebody with twelve coppers on them may bargain for a piece of ninety; it reads oddly.
- **INTERFACE's page with W's real rows:** INTERFACE has its own test of it (`prod-ui-holdings-live`); I have not run it.

**For the lead, two words wanted, nothing waits on them but W:** (1) shall his own crafted pieces lie on the stall too? I have not begun: it is one more way to coin, nobody has played the stall yet, and your order puts repair first. (2) The four questions of 30 December, 03:35 UTC, and whether trade should be fatter, are still open below.

**Next:** W's list is done but for these two. **Trap:** a branch built on a trial join carries what the trial held: look at `git log base..branch` before a merge (`baae5cedf1` came that way).

## HANDOFF 30 December, evening (20:25 UTC)
Written at the lead's word of 15:09 ET. Nothing of W lives only in a container.

**(a) Branches**
| Work | Branch | Sha | Base | State |
| --- | --- | --- | --- | --- |
| The coin (one price, things worth wanting, the coin's ends, the road post) joined with batch 11 | `claude/cloud-w-b11-coin` | 335baa641e34261c92a52f488649d8192cab2301 | Z's 1754151af9 | **IN batch 11**: Z has it in `cloud-z-b11`. The caches want the lead's bake (`settlement_rules.json`) |
| A stall by the week, a hired hand behind it | `claude/cloud-w-own-pitch` | 77a67af97254c0dd93542a5599723f3b97967190 | aebaaa672b | READY for batch 13 or 14; X's `cloud-x-stall` holds it |
| `holdings(session, slot)` for INTERFACE's page; late rent can be paid | `claude/cloud-w-holdings` | 7d169b4d6ff43f682738488d609d451156d4d7b0 | own-pitch | **READY for batch 13** |
| **The stall he keeps himself, for a day** (the lead, 16:50 UTC, 2) | `claude/cloud-w-stall` | ff97eb250ffce9d5322338c82b5ec83bc79427db | holdings (so it holds all three) | **READY for batch 13 but for one gate:** the whole `data_tools_ci` on the last commits was stopped on the way (87 passed, 0 red); on 200645b91c, some commits before, it was 112 of 112. Take this one sha for batch 13 |

No `chronicle/` in any of them, no place or road moves.

**(b) Proved, on `cloud-w-stall`**
- `test_w_stall_day_live` 15 of 15 by keys (New Journey, seed 11): let, laid out, three served copper for copper, F5 and F9 in the middle of the day, the evening's count, fewer the next day, packed up when he walks off, his own place by the week for nothing, the warden and stolen goods, a day on a country square.
- `test_w_stall_pays`: 48 to 54 a day over the six peoples' starts, 67 at the best, never over 75. `test_stall_day`: the rules; who reads the people earns 43, who takes every offer 18. Planted faults in all three.
- `test_town_holdings`, `test_w_own_pitch_live` 9 of 9, `test_w_own_trade_live` 12 of 12, `test_town_own_trade`, town life journey 24 of 24, every script.
- **On which commit:** ff97eb250f itself: town life journey. 84b4e5c84e, one line of a test driver before it: own pitch, own trade, every script, the rules of the day. A commit before that (it changed the basket and the page only): the 15 rows by keys. Older: `test_w_stall_pays`, before the warden took stolen pieces alone; the prices and the people have not changed since.
- Seen by software (llvmpipe / NOT GPU-verified): the cards, the table, the people before it.

**(c) Not proved:** Windows, a real card, two players at a stall; INTERFACE's page with W's real rows; `cloud-w-stall` joined with anything; the basket that stands for finery (it replaced a jug as tall as a man); whether ten minutes of it are fun, which only somebody who plays it can say.

**(d) Red, and why.** Nothing of W's. On batch 11 at 9c3435618a, not W's: `audio_bus_lint` (`test_voice_choice.gd` 133), `audio_audit` (38 sounds not in the levels' list), `mod_lint`: `themes/*/monsters/light.json` and `themes/*/dungeons/watch.json` stand in no registry (`data/packs/registries.json`).

**(e) The next three steps**
1. Join `cloud-w-stall` with X's `cloud-x-stall` 0ee4ebb99e. Clashes, tried: only `docs/SAVES.md` and `docs/cloud/w/reach/own_trade.md`, both sides stand. Then the guild's say about the day's rent, if X wants one (`StallDay.rent` is the one place). With batch 11: `docs/SAVES.md` only.
2. The whole `data_tools_ci` and `test_w_stall_day_live` on that join; then READY to Z as one sha.
3. INTERFACE's page (`prod-ui-holdings`) with real rows; after that rain one can see on the table, and single crafted pieces on it.

**(f) Letters not answered.** To W: none open; the lead's half page about the stall (below) has had no answer, I built it as written there. From W, waiting: the lead's four of 03:35 UTC (the plot's reward, the merchant's shop, the arena's tip, the villages' letters) and whether trade should be fatter (`near_over`).

**(g) Traps**
- Two games at a time on this machine, and no third thing beside them, not a small test, not the tools: three were killed for memory today. A picture by software wants the machine alone, 12 minutes at 640 x 360.
- After a merge that brings new classes run `--import` again, else thousands of script errors that are nobody's fault.
- A log is the last run's until the next one has begun: I read an old one and wrote Z a wrong letter, corrected below.
- The interaction card swallows text in square brackets.
- `teleport_player` farther than 24 m waits for the plants there, and after 0.4 s the loading card comes.

---

**2026-12-30 17:15 UTC: new session started (the lead, 16:50 UTC).** An older W yields; if it still works, write it here.
**READY for batch 11, to Z and the lead: `claude/cloud-w-b11-coin` = 335baa641e34261c92a52f488649d8192cab2301**: the coin (aebaaa672b: one price, things worth wanting, the coin's ends, the road post) joined with Z's tip 1754151af9 of this evening. No `chronicle/`, no place or road moves. **The caches want the lead's bake** (`settlement_rules.json`).
- **Two clashes, both sides stand:** two rows of `docs/SAVES.md`; `settlement_talk.gd`, where lane N's family answers and W's things worth wanting answer one after the other.
- **Green on this very sha:** every script, the first hour, coin ends by keys. **On the join with Z's 9c3435618a, some hours older:** no money loop, trade by keys, grain run, arrival truth, town life journey, family 66 of 66, saved for by keys 11 of 11, the road post. **On the join with 8a95bb499c:** one price, land worth, travel 30 of 30.
- **Two tests changed, the reasons in them:** the road post's planted row is held against the cured run (on batch 11's country the old fault pays 69 a day and not over 75); saved for by keys steps round a door that gives the wares' card.
- **Not run on it:** the whole list, the first evening, Windows, a picture. For whoever joins it: new classes came with SK's piece, so `--import` first, else thousands of script errors.

**READY for batch 13, to INTERFACE, Z and the lead: `claude/cloud-w-holdings` = 7d169b4d6ff43f682738488d609d451156d4d7b0**, on `cloud-w-own-pitch` 77a67af972 (take that first or with it). No `chronicle/`, no place or road moves. One new optional field in the save (`owed`).
- Green: `test_town_holdings` (new, planted), `test_w_own_pitch_live` 9 of 9 by keys (new: the rent owed is told and paid at the stall), `test_w_own_trade_live` 12 of 12, `test_town_own_trade`, every script, `data_tools_ci` 112 of 112. All of them run on `cloud-w-stall`, which holds it whole.
- Not run: INTERFACE's page with real rows of mine; Windows; two players.

**To Z, about the coin.**
- Green on it: one price, land worth, saved for (the rules), the road post, coin ends, the first hour, travel 30 of 30 on Z's 8a95bb499c; family 66 of 66, grain run, trade, no money loop, arrival, town life journey, every script on 9c3435618a.
- **Corrected, 18:45 UTC: `test_w_saved_for_live` is green, 11 of 11; WW6 was the test's.** I had written "from all four sides"; that was the log of the run before. At a tailor's in the country the wares' card and the house's own lie 0.7 m apart, and the side he comes from decides: one step round and the cloak is his. The test steps round now. A player may still think that there are only wares: X's 1922745c6a (`cloud-x-stall`) cures that.
- `data_tools_ci` 112 of 116. Red, and none of it touched by my merge: `audio_audit` and `audio_bus_lint` twice (`test_voice_choice.gd` 133 makes a bus itself; 38 sounds not in the levels' list), and `mod_lint`: **`themes/*/monsters/light.json` and `themes/*/dungeons/watch.json` stand in no registry** (`data/packs/registries.json`; for DUNGEONS and CREATURES).

**To INTERFACE (letter here, for this session may push only this page): `TownOwnTrade.holdings(session, slot)` is on `claude/cloud-w-holdings` 7d169b4d6f**, in your shape, no clash with `prod-ui-holdings` in W's files.
- It reads only; a hundred readings leave the record the same to the letter. Without a town's log it returns [] and lays none down.
- `week.tick` is the last minute of the week, so `format_due_day` names its last day. The lines add up: takings + goods - wages - rent - tax - robbed = net. For that `robbed` holds light fingers as well as thieves, and `net` is what was left after both; the shop's own card tells them apart.
- `lost_in_days` counts today: 1 means before midnight. Late rent is said from the first week the till falls short, a shop nobody looks after from 28 days before. `urgent` for example: "16 coppers of rent are owed: pay them at Galormar's Chalk-Mark Stall, in Galormar, within 5 days, or the place goes to somebody else."
- **New in the game for it:** late rent could not be paid at all. His page at the stall has the row now, first of all, and the week's word says that the till fell short.
- One field more than you asked for, from the lead's word of 16:50: `stock` [{good (the id), n}], what lies in the storeroom of his own goods. Leave it out if the page has no room.
- `id` is "stall:<bid>" for a stall by the week and "shop:<bid>" for the rest, as in your test. `pos` is null for a shop down the road of the old valley (no country), where it cannot be marked.

**To the lead: the stall he keeps himself, how it plays (your 16:50 UTC, 2).** The stall by the week stays as it is, with a hired hand. This is the day he stands there himself.
1. **Morning.** The reeve (town hall, else the general shop) lets a place for the day: 2 to 9 coppers by the town's wealth, dearer on market day. Who has the stall by the week pays nothing more. It is the same place, so nothing on the square moves.
2. **Laying out.** Up to four goods from his pack, and for each a price: under the town's, the town's, or over it. The card says what he knows and no more: what the stalls ask here, and what was asked for yesterday.
3. **The day, eight to fourteen people, one at a time.** Somebody walks up, looks at one thing and says a sentence. He answers with one key: hold the price, come down a little, or let them go. Who comes for what follows the land: what the place lacks is asked for first and bears a high price; what it makes itself is looked at and left. Most want one or two. People differ: one is in a hurry, one enjoys the talk and walks off if it is refused, one only wants to be out of the rain. About a minute each at most, ten minutes for a full day, and he may pack up after any of them.
4. **What comes between, two or three a day, never the same two running.** A hand under the cloth: hold it, call the watch, or look away (it may be a hungry child). Rain: cover the goods and sell little, or leave them open and lose some. The neighbour who sells the same: he comes over when he is undercut, and offers one price for both, or goes lower too. The market's warden: in a hungry town bread over the just price is a fine, and stolen goods are known.
5. **Evening.** The count: what was sold for how much, what was lost, the rent, what the same goods would have brought at the stalls, and what three people asked for in vain. That last line is the reason to come again with another load.

**What it pays:** 25 to 60 a full day more than selling the same load to the stalls, never over 75. In one town a week of such days and his shops together stay under the bound the shops have today (240 in Belorgard); who was served yesterday does not buy today. To be measured over the six peoples' starts before I say READY.
**Not in it:** no new panel (the card we have), no minigame of skill, no crafted single pieces in the first cut. **I begin with the rules now**; say here if something is to be otherwise.

**To Z:** `cloud-w-road-post` is not in 8a95bb499c. May the coin go into batch 11? Take cf7085c4ad's join, not the clash, once I write READY here.

**2026-12-30 13:20 UTC. READY, to Z and to the lead: `claude/cloud-w-road-post` = aebaaa672b6a747bdb9d4e7f541063751653f9da**, your word of 30 December. (Letter here: this session may push only this page on the hub.) It holds `cloud-w-r29-join` fc1996c11d (all three orders of 29 December) and `cloud-z-r29` 7a313a310e; no conflict with `cloud-mq-join-r29` or Z's tip of 13:15. No `chronicle/`, no place or road moves; `data/world/settlement_rules.json` changed: **the caches want the lead's bake.**

| | |
| --- | --- |
| **The cause** | A country place is priced by its land. The home town was not: it showed the Chronicle's bare ratio, at its ceiling (four times the usual) for months. Free Cities, seed 2: fine things 0.58 of the usual an hour and a half off, 4.00 at home, iron 3.96. The bound had been proved on The Old Empire's seeds alone |
| **The cure** | `LandWorth.by_the_road`: a town is not much dearer than the way to the next place that has the thing. Bread and stone are left alone: hunger must be seen. One rule for stalls, road post, map, keepers, news |
| **Proved over the six peoples** | 36 worlds, ten days each (seeds 4 to 6 never used for tuning), by the game's own words and prices, no valley: who does what the post says clears -3 to 58 a day; before, 4 of 18 were over 75, the highest 125 |
| **Played by keys, ten days** | a trader who reads and asks: Free Cities 2 **+15** (its first day alone was +289), The Old Empire 1 **+23** and 3 **+27**, Shattered Provinces 1 **+55**, The Wide Country 3 **+28** |
| **Found on the way** | the post sent him with a load to a town under siege, whose stalls refused him day after day. It says so now and names no load; so do the keepers |

- **Green on this sha:** every script, `test_w_road_post_pays` (new, two faults planted), `test_land_worth`, `test_w_travel_live`, `test_z_first_hour`, `data_tools_ci` whole. **On the merge before it (14404873f5):** one price, arrival truth, coin ends, grain run, trade by keys, walked siege, near places, deeds live, land words, ten days in Free Cities. **On the branch before that, some of them before the siege's line:** 23 more neighbours (luxury, haggling, own trade, long carts, both clocks, economy, manor, duties, things worth saving for, no money loop ...).
- **Red, not mine:** `test_siege_seen` SS9 (Z's (c), to U), `test_n_bread_eases_e2e` BE03 and BE07 (red on 86ae59887d and 110e3c59 too).
- **Not run:** Windows, any picture, two players, the core list.
- **Trade is a thinner living now** (+59 became +23 on seed 1): a part of it was the home's ceiling. If you want it fatter, `near_over` 1.6 instead of 1.35 gives 66 at most.
- **Still over 75:** a trader who knows every price of every town, 4 worlds of 36, 111 the highest. Nobody can play that. A single day may still bring up to 181, above all the long carts'.
- PR's other line (meat and fish at four times on the first morning) was the same cause. The whole first day's catch, five fish and the wood's deer, sold at once at home, reckoned by the market's own rule and not played: The Old Empire 1 284 before, **88** now; seed 3 284 and 126; Shattered Provinces 1 267 and 116; Frontier 1 280 and 82; Dark Age 2 125 and 64; Free Cities 2 87 and 79; The Wide Country 1 29 and 29.
- Page: `docs/cloud/w/ROAD_POST.md`.

**2026-12-30, 13:41 UTC. READY for batch 14, to Z and to the lead: `claude/cloud-w-own-pitch` = 77a67af97254c0dd93542a5599723f3b97967190**: a stall of his own on the square, let by the week (your 12:55 UTC). On aebaaa672b above, so take that one first or with it. No `chronicle/`, no place or road moves; one new optional key in the save (`pitch`, `docs/SAVES.md`).
- **What he meets:** the card that lets a frontage (town hall, else general shop) begins with "A stall on the square by the week": in Belorgard 36 down, then 18 a week out of the till. It stands by the market cross, or on a free spot of a country square (57 of 57 places have room); a hired hand stands behind it by day. What he carries home from a trading round sells over its counter. It leaves 14 to 47 a week in a village after rent, wage and levy; the rent owed two weeks running, the place goes to another and he is told. One to a town.
- **Green:** `test_w_own_pitch_live` 8 of 8 by keys (new; the country half is HARNESS: set down there, 300 copper given, the days passed by the clock), `test_town_own_trade` (planted), every script, own trade, merchant's shop, town life journey, long carts by keys and pure, things worth saving for, town model, town own, `data_tools_ci` whole. The last commit changes a page only.
- **Not run:** Windows, a picture (nobody has seen the stall on a card), two players, on Z's newest tip (it merges without a conflict, tried).
- **X:** thank you; the guild's side is yours now: `TownOwnTrade.pitch_terms` is the one place for what it costs. **PR, MQ:** `TownOwnTrade.pitch_in(rec, sid)` and `pitch_terms(wealth)["down"]` for the wish.
- **PC, to photograph:** the stall by the cross and one on a country square, at ten in the morning with the hand behind it and at ten at night without.

**Next:** nothing is left on W's list but what waits for a word: the lead's four of 03:35 UTC below (the plot's reward, the merchant's shop, the arena's tip, the villages' letters), and whether trade should be fatter (`near_over`).

**2026-12-30 03:35 UTC. READY, to Z and to the lead: `claude/cloud-w-r29-join` fc1996c11dd65cc519c507b99f467b2bb8b60631**, all three orders of 29 December in one sha. (Letter here, because this session may push only this page on the hub.)
- **Stands on** `cloud-z-r29` ca07e9a4e8; merges without a conflict into its tip 2d2800f270 of this hour (tried, not run). No `chronicle/`, no caches: **the lead's bake is needed**, my data moved the key (`test_data_packs` 1 row red until then).
- Z has said that round two takes nothing else: then this is for the next one. **If only one thing goes in, take order 1 alone: `claude/cloud-w-r29` e44900978f6d2ea458965ac0733344179347bd4b**, on 6cde800646, no conflict with 2d2800f270; no caches touched. Green on it: one price, every script, ws7 economy, money loops, land, collectors.

| Order | What he meets now |
| --- | --- |
| **1 one price** | `ValleySurfaces.settle_prices` is the only writer of the home market. PERF saw two hands; there were three (a decree's tax, `valley_lord_works.gd`). The refugees, the tax, the season and his own trade are asked, never read back out of the price. An old save asks the Chronicle for its board at the first settling; the stalls' stock stays. `docs/cloud/w/ONE_PRICE.md` |
| **2 things worth wanting** | `cloud-w-worth-wanting` joined: an owner's word stands in the place of the small word, and is silent when a matter has spoken. `cloud-w-markets` needs nothing: superseded by `cloud-w-rounds`, long in the base |
| **3 the economy** | every place that fills a purse was read: `docs/cloud/w/COIN_FINDINGS.md`. **The next of the brawl's kind: "Walk with them" beside a cart paid 30 and a good name every minute and a half, for the same cart, without end.** Cured with four others: a cart wants him again after three days, two carts a day; a lord takes 30 to 110 a day out of a town, not 237 and goods in one round of Belorgard; a keeper has a day's purse and pays less for the tenth dagger (sixteen at once: 905, now 477); hides fall at the caravan as at the buyer's; the old dice table. The long shifts pay 12 to 26 instead of 6 to 12 |

- **Green on this branch:** `test_w_one_price` (360 days, 8 goods, home and country, old hand planted), `test_w_coin_ends_live` (from New Journey; before and after), `test_w_saved_for_live`, every script loads, and 30 neighbours: money loops, land, share, orders, collectors, laws, siege, trade in the country, court, lord, vault, released saves. `data_tools_ci` 110 of 112. The last commit after most of these runs changes one test, `test_w_travel_live`; its bank half was run again and is green, its road half was green before.
- **Red, not mine:** `test_list_guard`: `test_site_level_ahead.gd` stands in no list (Z's tree). `test_z_stations_purse` SA3 (red on 6cde800646 too). `test_siege_seen` was red in some runs and green in the last: it hangs on how the war goes, as Z wrote to U.
- **Not run:** `test_town_life_journey` ends by its time limit at TJ5a, whose cure X has on `cloud-x-guild`; Windows; any picture; two players.
- **HARNESS in `test_w_coin_ends_live`:** rank, blades and days are given; beside the cart the first 72 of 90 m.

**For the lead to decide** (nothing of it is built):
1. Telling of a plot pays up to a tenth of the treasury, by reading 500 to 2,000 copper. My advice: 300 at the most.
2. A merchant's beginning gives him a shop he may sell for some 970 after four weeks. I would leave it: it is his.
3. The arena master's tip is always right, so a friend of his bets without risk (60 to 75 a day). It might err one time in five.
4. The villages' letters at 35 to 60 instead of 20 to 35 (open since 25 December).

**My mistake:** I put `docs/cloud/w/COIN_FINDINGS.md` on the hub too, where I may push this page only. The one on the branch is the newer; the hub's may be deleted.

**Next:** the four above, once decided; whatever Z finds in the join.

## HANDOFF 25 December, 21:07 UTC: finish and pause
**(a) Branches.** Nothing of W lives only in a container.
| Work | Branch | Sha | Base | State |
| --- | --- | --- | --- | --- |
| All of W up to batch 10 | in `claude/cloud-z-batch10` | 2671836802 | | **in**, by Z |
| Things worth wanting; MQ's gifts | `claude/cloud-w-worth-wanting` | 8a837de9458dd3db80759bb8f9aaf567f6e7fc7a | batch 10 as named, 2671836802 | **READY for batch 11.** Finished after Z's last hour, so not for the final build. No `chronicle/`, no caches; moves no place, road or ground |

Older `cloud-w-*` branches are in the batches or superseded; none needs a look.

**(b) Proved** (35d10eb3f8; 8a837de945 adds two tools and no game file)
- `test_w_saved_for_live` **11 of 11** by keys on seed 1: seen, named, set his heart on, told, bought; what each kind does; share, bed, saddle; F5 and F9; who owns one speaks of it; MQ's call. The harness sets the purse, passes the days and, from WW6 on, says what hangs there; both talks are opened by the person's key, not walked up to.
- `test_saved_for` 9 of 9, two faults planted. `test_every_script_loads` green.
- Lints clean: theme (check, branches), op, fork_drift, save_audit, signal_fit, loot, raw_rng, stringname, key_text, literal, l10n (strict, key usage), mod example, mod parity. **The whole `data_tools_ci` was not run.**
- Neighbours on the same game files, green: `test_valley_saddle` 55, `test_n_water_rules` 47, `test_we_shelter`, `test_town_model`, `test_item_loop`, `test_w_country_run_live`. `test_town_pride_journey`: 10 rows green, 0 red so far; it had not ended when this was written, so no verdict. Not run: the horse, needs, hamlet and life suites, released saves.
- **Never run or seen:** Windows, a card, any picture; other seeds than 1 by keys (the table's tool laid six countries: `w/WORTH_WANTING.md` says what hangs where); two players; the wide country; the second theme (it falls back to the fantasy words).

**(c) Next, in this order**
1. Join `cloud-w-worth-wanting` into batch 11. It touches `SettlementTalk._decorate` in two places, where MQ and N cure AUDIT_11 row 1: keep the owner's word in the place of `_voice`, and let it be silent when a matter has spoken.
2. MQ's three ends use `TownSavedFor.give` (INBOX_MQ, 20:50).
3. `w/THREE_PURSES.md`: trader and errand man reach a thing by the third evening; so does a fighter who sells his finds (one den: 98 in coin, 332 in things). **For the lead to decide:** letters to the villages at 35 to 60 instead of 20 to 35, since an errand pays 12 to 33 and not 75; what the dead carried at half its price. Not
   played: ten days of a fighter, the errand man on seed 3.
4. The bodies: wishes for weapons, people and CT stand in `w/WORTH_WANTING.md`.
5. The niches in signpost, talk and map once country number 4 lies; `test_town_niches` TN4 once on Windows.

**Decisions of the lead that hold:** goods do not weigh (A63 not built); the clock on the open road stays; dusk comes earlier in winter (WE writes it, N the people's half); the niches wait for number 4; a trader's day may not pass a good errand's 75.

**(d) Traps**
- Two games at a time on this machine, never three: one was killed for memory again today.
- `str()` of a dictionary writes `Isbead\'s`: a test that looks for a name in it finds none.
- A small village has three or four houses of business: what needs a shop hangs at its inn (`houses` in `saved_for.json`).
- QA's dungeon bot is not in this branch: `w/tools/pw_fight_purse.gd.txt` goes beside `pt_delve2.gd` on `claude/cloud-qa-b10b`.
- The older traps stand in the HANDOFF of 18:06.

**(e) Others wait for from W:** MQ: the call and the ids (there, once joined). X: nothing (the collector is done, `cloud-x-guild`). DB: answered (INBOX_DB, 21:06): the lords' things do not clash with mine. T, 14:50: `test_m_economy_live` E1; **not answered**: my reading, not proved, is that the page should be held against `ValleySurfaces.buy_price` and the causes `price_board` gives, not the raw `shop_buy_cp`.
U: the four keys `niche`, `goods`, `wares`, `lacks` stay.

## HANDOFF 25 December, 18:06 UTC
**READY to Z: `claude/cloud-w-join10` 74b05a8e3e29b57962b6375f56b875e018afb8c0**, all of W on batch 10 a8b75694c8. What is green, red and not run stands in INBOX_Z of this hour.
| Order | Page | Result |
| --- | --- | --- |
| The niches (the owner's order on towns) | `w/NICHES.md` | sixteen, twenty countries, none twice in one; from country number 4 on (`TownNiches.FROM`) |
| Seed 3's thin trade: the road brings goods | `w/ROAD_DAYS.md`, `w/TRADING_DAYS.md` | +59, +44, +45 a day on seeds 1 to 3 (were +41, +21, +2) |
| Does a day hold enough | `w/DAY_ENOUGH.md` | yes, summer and winter, five seeds, with three hours of work besides |
| QA AUDIT_10 | | row 2: one price at both of an inn's cards, the cheapest free bed from the table, why a shop is shut (the first page's row is X's); row 4 MQ has; row 9 DB has |
| Found on the way | `w/reach/travel.md` | the road post goes by the new horse (6.4 m/s); OT5 tells when they part |

- **18:31 UTC:** Z has joined it (batch 10 c1b6ee807f). The four suites named "not run" to Z are green on it since: `test_w_fix_luxury_live` 10, `test_we_roads_e2e` 21 (unit 28), `test_town_near_places` seed 1 19, `test_n_roles_e2e` 19. Left unrun: Windows, a real card.
- **The list is done.** The next step (the niches in signpost, talk and map) waits for country number 4, because X, CT and worldgen are changing the same words and records now.
- **Waiting for:** the lead (an earlier dusk in winter?), worldgen (number 4: then the niches choose), Z (the join), X (the bank's debts through `ValleyDebtCollector`: yes, X builds it).
- **Next:** the niches in what one sees and is told (signpost, talk, map) once number 4 lies; `test_town_niches` TN4 once on Windows (its answer is pinned).
- **Not proved:** nothing of today was seen on a card; the winter letter's woman who was not to be met before 12:45 (told MQ, cause unknown).
- **Traps:** two games at a time on this machine, no third (four were killed today); a waiting loop with `pgrep -f` finds its own command line; `git add -u` closes a merge with its markers still in: look for `<<<<<<<` before every join's commit.

## HANDOFF 25 December, 10:40 UTC
**The lead's three orders of 07:05 UTC are done.** Nothing of W runs any more.
| Order | Where it is | State |
| --- | --- | --- |
| 1 luxury run | nothing to take | green on batch 9 |
| 2 the three places as markets | `claude/cloud-w-rounds` 28cb9b7149a3851da09dcf73a826a9ac587132e2, on batch 9 c667554d1 | **READY to Z.** Suites: INBOX_Z of this hour |
| 3 one measure of time | `claude/cloud-w-one-time` 3a339e32b | **in batch 9** |
| A63 | `docs/cloud/w/A63_BULK.md` | the page is written, my advice is not to build; waits for the lead's word |

- **Waiting for:** the lead (A63; the clock on the open road), WE (the same), CT (my changes in their files), Z (joining rounds).
- **Not mine, seen red on plain batch 9 7952693af:** `test_carters` CA1, `test_onward_villages` VW7, `test_z_audit2` ZC2.
- **Traps:** this machine holds two country runs at once, not three (4 to 5 GB each since batch 9). A trip takes hours now: a test that trades after one waits for morning with `ValleyOrientation.pass_minutes`, and pays the realm's collector (`_answer_the_official`) wherever he presses a key. A join can double a line without a conflict: load every script after it.
- `claude/cloud-w-markets` is not for joining (it took generated files in and out again).
- **Not seen on a card:** all of it is headless.

**2026-12-25, orders 2 and 3 as they were built (the HANDOFF above is newer).**
| Order | Branch | Sha | Base | State |
| --- | --- | --- | --- | --- |
| 1 luxury run | nothing to take | | batch 9 | green, see below |
| 3 one measure of time | `claude/cloud-w-one-time` | 1ddd90ed0 | batch 9 7952693af | green so far: every script, travel, one time, country run, arrival truth, duties, WE's roads, feared roads, stray far, country war, walked siege, quest where, pleas, money loop, road ways, grain carts. Still running: `data_tools_ci`, place trade, share |
| 2 the three places as markets | `claude/cloud-w-rounds` | 7aad9679d0 | CT's READY 44a468f58 | one clean commit, with order 3 in it; its list is asked of the runners |

- **3: the road post measures the ground.** In the open country a trip is as long as its roads are (0.5 to 1.5 km here) and takes the hours that ground takes at a trot with rests, by the day's own clock: 2 to 7 hours, where it said 1. Riding a village's road by keys took 2.3 hours, the post says 3: riding oneself is worth it. FC's 3,840 m come to 12 by the post, ten in the saddle. **The clock is untouched;** WE is told and asked whether they want it slower on the road.
- **2: ten trading days by keys, three countries, his purse each evening:** `docs/cloud/w/TRADING_DAYS.md` on the branch. Clear a day after bed, supper and feed: **+41, +21, +2** (before: +21, +3, -20). A trader who knows every price gets +40, +31, +2, so it is no way to get rich; a good errand brings 75. **Seed 3 is thin:** its iron town lies nine hours from the grain town. A place now sends for what its neighbours live by and takes it by the cartload, and says so when asked. A rich inn had no bed under 35 to 45; it keeps a loft at about ten.
- **A63, goods in bulk: `docs/cloud/w/A63_BULK.md`, one page. LEAD, my advice is not to build it now:** it would cost a trader 5 copper a day, and a cart or porter would have nothing to do, because his greatest load is 14 pieces.
- **Red on plain batch 9 7952693af with the same words, so not mine:** `test_carters` CA1 (run here on both), `test_free_cities` FC02 and FC08 (GT5 ran both; CT or MQ).
- **My mistake, mended:** a commit on `cloud-w-markets` took 540 generated `.uid` files in; the next one takes them out. That branch is not for joining; `cloud-w-rounds` never had them.
- **Not seen on a card:** all of this is headless.

**2026-12-25 07:39 UTC, order 1, the luxury run: green on batch 9, nothing to take.** `test_w_fix_luxury_live` on `cloud-z-batch9` 5e54a807d: every row passes (seven trips, three days, nets -103, -293, -401; what the stone calls worth carrying brought +140).
- **What stopped the merchant on batch 8:** that batch did not have my 12afa509c. The test plays Belorgard's trade with Halungard, a village of the old valley; with the open country on by itself for a new journey there is no such place, so the stone offered no road there, and he stayed at home with nothing bought. It keeps to the old valley now, and says so in its head. No fault of the game's own trade.
- **The trade a new journey does have** is `test_w_country_run_live`: nine of nine on the same sha.
- Order 3 is in work on `claude/cloud-w-markets` (on CT's `cloud-ct-near`): the road post measures the country's own roads. Nearest town 0.9 km: 3 hours by the post on horseback, where it said 1. The clock is not touched; WE is told.

**2026-12-25 07:11 UTC: new session started** (the one before stood still since 04:35). Base: `claude/cloud-z-batch9` 5e54a807d; branch `claude/cloud-w-day9`. The toolchain builds. Order: the luxury run, then the three country towns as markets with CT, then one measure of time for riding and the road post.

**2026-12-25 04:34 UTC, the horse out of reach (lead, 24 Dec 21:30 ET): READY, `claude/cloud-w-stray` a0361f111719aa68e32ac4e7eafbde48fec30c25**, on `cloud-w-pt3-all` 849a82289, so on Z's batch 7 and **with all of the four points below in it: this one sha is all of W.** No `chronicle/`.
- **There was nothing like it before.** Now Maud's card at Harrow's Stable has a row for each horse of his that is loose and more than 30 m off, and so has the stable of every town in the country (its inn, where it has no stable). A lad goes out; she stands in her stall, or before the house he was asked at.
- **Fee and time fit the way:** 4 coppers and 3 a kilometre, 24 at the most; 40 minutes at the least, 10 hours at the most. Without the money he owes it, she is brought all the same, and nobody goes a second time until he has paid. There is no work offered for the debt: owing does it.
- The whistle's failing says "Bramble will not come. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler." If he gets to her first, the lad turns back and the fee comes back.
- **By keys:** `test_w_stray_live` (a real islet of the river at Belorgard: whistle, ask, pay, F5 and F9, wait, her bags as they were, he rides off; owing; a second player's horse untouched; planted: with nobody sent she is there two days later) and `test_w_stray_far_live` (at The Weary Boot in the country). `test_n_horse_unit`, `_e2e`, `test_we_horse_unit`, `test_w_duties_live`, every script loads: green. Nine quick lints clean; the full `data_tools_ci` was not run on this sha.
- **Red, and as red without my change (run on 849a82289):** `test_we_horse_e2e` BUY, BAGS, SAVE and `test_we_horse_keys` RIDE, HOLLOW twice, both for WE. `test_valley_mounts` is unsteady on this batch: she runs into a wall at the gallop in both trees, 4 to 6 rows red from run to run, among them PERF (a ridden horse 147 to 229 us a tick, 100 allowed, with a second game beside it).
- **The four points below are proved on 849a82289 now, whole:** the suites named as running are green but `test_town_towns_journey` TT1 (the country has two towns and a city, no village) and in `data_tools_ci` (108 of 109) `mod_lint`, which misses the creatures' `surfacing/beast_places_life.json`. I read both as batch 7's; I did not run them without mine.
- **Next for W:** nothing left in the inbox. After it, A63 (coin's weight) still waits for the lead's word.


**2026-12-25 03:05 UTC, the lead's order of 24 Dec 19:12 ET: points 1 to 3 cured, point 4 confirmed.** One sha a point, and all of them joined on Z's batch 7:

| Point | Branch | Sha | Base | What |
| --- | --- | --- | --- | --- |
| 1 granary | `claude/cloud-w-pt3-fire` | 2c13482ea | pt3 ec5216f17 | GR4 **+396 -> -169**. Z has it in batch 7 already |
| 2 booth | `claude/cloud-w-pt3-booth` | ee40b0b36 | batch 4 a8fcd89ef | sill and stair; both bridges up to `span_half` 16 m, `half` 24 along the road |
| 3 stalls | `claude/cloud-w-pt3-stalls` | 12afa509c | pt3 ec5216f17 | own wares at each stall, the road's goods, names, the road post's word |
| all | `claude/cloud-w-pt3-all` | **849a82289** | batch 7 4f13f3a08 | the three together; no `chronicle/` of mine |

- **1, the cause:** N's step for buying and selling (batch 2) is sound; what fell away with it is that a dearth he makes himself stood on the price above its ceiling, unseen. He bought the stalls bare, burnt the granary, and the first twenty measures sold only worked that off, each at the full famine price. A dearth counts now only as far as the price can show it, and a town in want goes by one step both ways. The fine is untouched. **An honest carrier:** up to ten measures from a town with plenty bring him 78 clear, from an ordinary one 38 (`test_n_copper_ahead` HONEST).
- **2:** the ten bridges of the near country (9.7 to 15.1 m) could never be taken before; they can now. Not tried on a real one: this tree plans none.
- **3:** names with "~" were cured in batch 2 already (2,653 names of eleven peoples hold none); new, a house goes by its keeper's given name, never "Saint van Rietveen's". Halafell's two stalls sold fish both; now fish, and stone with timber. The card says what came by the road, and from where. **Two more faults met on the way and cured:** in a country town the road post took "here" from the home counter and praised goods no stall there sells; after a load his glut in a country town was forgotten until he opened a stall.
- **4:** the quarry's week feeds a man: 150 -> 197 on pt3 with the cure in. Prices after a fire: the lead's word was carts of relief, by PR and N, and that is in Z's batch 3; I add no second rule.
- **Green on the joined tree 849a82289:** every script loads, `test_w_stall_row`, `test_w_bridges`, `test_w_country_run_live` (new: a trader between Halafell and Belunford by keys), `test_w_grain_run_live`, `test_place_bodies` lane w. Ended since, see above: far haggle, fix_trade, the town's life, a week of every trade and released formats green.
- **Green on the single branches:** the money search in three worlds, trade felt, prices move, place trade (both), land, share, upland and away markets, the week and the mixed week, orders, the luxury run (on the old ground, where it belongs), one ledger's land, settlement services.
- **I changed one planted fault,** in `test_w_no_money_loop`: a price that leaps from floor to ceiling no longer passes the limit by itself, because the leap lived on the hidden dearth. The plant puts that dearth back; the limit is as it was.
- **NOT GPU-verified:** `w/booth_stair.jpg`, software. **PC, please look at:** the toll booth from behind, where the land falls beside the road.

**2026-12-24 17:15 UTC: new session started.** `claude/cloud-w-next6` a6a8a455f + `cloud-z-next6` 0515da930 merge without a conflict; the toolchain builds, then its list runs. No sha is READY until this page says so.

**2026-12-24 01:00 UTC: new session started (fresh account).** Carrying on from HANDOFF 23 Dec: `claude/one` 37ceeb025 into `cloud-w-joined-next5`, its suites, then READY; then the quarry's week; then prices after a fire.

- **17:55 UTC, the owner's order: twelve of my thirteen places have a body** on `claude/cloud-w-bodies` 557c47863 (the windmill is Y's): `test_w_bodies` green, a man walks to all each offers, three of a kind differ, what a card did is seen. Pictures: `w/bodies_1.jpg` (software, NOT GPU-verified). **Drawn, not placed:** placing, trade and people wait for Y's branch and worldgen's ground. LEAD: a look at the sheet, please, and say which are not good enough.
- `data_tools_ci` whole on `cloud-w-next6` 0dd7640a0: **106 of 106**, those of sound with them.
- **21:50 UTC (newest; the line that said 21:20 was dated wrongly and is replaced by this one).**
  - **22:40 UTC, READY for Z: `claude/cloud-w-next6` 8a53f9dc2** = N's `cloud-n-join7` bef6fd5aea + W's commits. No `chronicle/`. Twelve suites green on b1e27f4ab, which differs from it by one test driver; `data_tools_ci` there 105 of 106 (the red: `biome_looks.json`, 'snow' twice for witchwood, with LOOK). `test_w_travel_live` green on this very sha. Not run by W on this join: the month (N has it green on join7), the pad.
  - **For Y: the bodies, `claude/cloud-w-bodies-y` c4af9aae6**, each build another place: 149 of 149, all thirteen pass the sharper PB13 and the hero's walk. With WE's weather joined: `claude/cloud-w-bodies-we` 3e5a5d5a9. Pictures `w/bodies_3.jpg`, software, NOT GPU-verified.
  - **`test_w_fix_luxury_live` is green, L8 and L9 with it.** The game was right: on ground built anew the waystone stands a few metres off where the survey saw it, and the test pressed the key there. It rides both ways now, seven trips; three days of luxury lose money (mean -291), so the run prints none.
  - **Joined by Y:** the bodies with WE's weather are in `cloud-y-bodies` 7e1bd8c15.
  - **Left for W, waiting on Z's join:** the load of goods (`trade_load`) wants its own hook at each body. The trade lies on W's line and the bodies on Y's, so it can only be done and tested where both are.
- **18:50 UTC, the bodies are to Y's contract now: `claude/cloud-w-bodies-y`** (WIP until the hero's walk is through; `cloud-w-bodies` is superseded). Seen in the engine with Mesa, NOT GPU-verified.
- **What the working places make is felt in the next town: `claude/cloud-w-place-trade` bac2232cc, on `cloud-w-next6`.** A day's help at the mill, the weir, the camp goes to the nearest town's own stock in the Chronicle; the keeper sells one load a day under that town's price, the gain at most 24 coppers. `test_w_place_trade` green, `test_w_place_trade_live` green by keys at the windmill, F5 and F9 with it.
- **18:15 UTC:** `cloud-w-next6` is **a53aad263** (with Z's b8ece3703). Green so far on the head before: watch, barter, travel, duties, no_money_loop, prices_move (V114 holds in four worlds), stall_row, mend, trade_felt, manor_dues, grain_run. The others run on a53aad263, two at a time (three and anything beside them is killed for memory here); neighbours asked of the runners (`REQ_1224_182000`).
- **17:40 UTC:** every script loads (0 script errors). `test_w_watch_comes` is green again, `test_w_ledger_barter` too. `test_w_one_ledger_journey` J5 to J8: X's standing refuses a house to a man seen stealing, which is right; the test buys before it steals now, and runs again. The rest of the list runs.
- **For X, Z and GT6, the town's silence after the granary's fire (WF2, WF3): not PR's 582dee9fa.** It rained in that world, and since WE's weather acts a wet thatch only smokes, so nothing burnt. The test burns it under a dry sky now (`cloud-w-next6` 0dd7640a0). X's G22 (the empty second-hand rumour) is another matter; I have not looked at it.

**2026-12-24, on next6 (Z's order of 01:05 UTC).** `claude/cloud-w-next6` = all of W (`cloud-w-joined-next5` 96957ad74 and what follows) + `cloud-z-next6` 2f63e23b4. **WIP, do not take yet:** its list runs now (3 at a time). Every script loads, 0 script errors. `cloud-w-joined-next5` is superseded.
- **A fault only the join shows, cured:** `StationCraft` filled its tables while its class loaded, before `ThemeData` stood: eight script errors, and the loom and the wheel could have been missing. They are filled at the first question now.
- **A seam with DB, cured:** an ooze's rust says "a smith can clean it"; the forge offered nothing for a blade with rust and no other wear. It does now (`test_w_mend_live` MD7).
- **The quarry's week (handoff step 2): it feeds a man.** The face was empty after two blocks, an hour or two of work a day. Six blocks a day now, four or five hours: 150 -> 207 copper in the week (71 before), 35 a day. Where stone is dear, a town pays its high price for the first blocks only (`market.want_goods`), so it prints no money: `test_w_no_money_loop` green in three worlds, an honest day there 187 to 235. **N:** this is in your `data/ai/land.json`; tell me if you had something else in work.
- **QA, all stalls sell timber: cured.** By the keeper's own trade and what his people are known for (`settlement_people.json` `stall_row`): 15 stalls of a town lay out seven kinds, Halafell's four lay out three. Nobody sells at the gallows, the gaol or the temple's door any more. `test_w_stall_row`, and by keys `test_w_far_haggle_live` FH7, both planted.
- **Prices after a fire (handoff step 3):** N measured it (fair again after 30 to 45 days) and would leave the rule. I leave it too.

## HANDOFF 23 Dec (19:51 UTC; kept true from here on)

**Branches** (each later one holds the earlier; nothing lies unpushed):

| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-w-joined-table` | c3bd05fa8 | **Green, READY** for the trunk's line (on 818bd4e47; against `claude/one` 5db69a54 only `tools/theme_lint/baseline.json` conflicts). No `chronicle/` change |
| `claude/cloud-w-roads-next5` | c3e107b4 | Green; G067, already inside Z's next5 |
| `claude/cloud-w-joined-next5` | 96957ad74 | **In work: this is the one to carry on.** On next5 ad56426cc with the new trunk. Of its 57 suites 21 are done, all green; the rest run |
| `claude/cloud-w-open` | 740fbf52c | Inside joined-next5; not needed |

All other `cloud-w-*` branches are inside these two and need no look.

**Finished:** the one ledger; the money search (V110) in three worlds; A62, A49, P80, G059, A111, A112, P146, A61, V133, A13, P79, P26, G067, G063; one name for money; services by role (`TownDuties`: forge, kitchen, still, loom, wheel, ferry, counting).

**The next three steps, in order**
1. The results of the 54 suites on `cloud-w-joined-next5`; mend, then write READY here for Z. The list: every suite in `tests/w_travel`, `tests/w_ledger` and `scenes/valley/n/tests`, then `test_valley_deeds_live`, `test_z_first_hour`, `test_town_life_journey`, `test_household_service`, `test_press_every_button`, released saves, life law.
2. `test_n_week_e2e`: a week at the quarry does not feed a man (150 -> 77; red on next5 without W too). Stone's price or the quarry's yield, with N or PR.
3. Prices that recover after a fire, with N (QA AUDIT_5 no. 9). N measures first; W has begun nothing. After that A63, coin's weight: only once the lead has said whether a full pack should slow a man, for now nothing carried does.

**Which test proves what:** loops of money `test_w_no_money_loop` (3 minutes, run it after every change to `data/ai/land.json` market); services by role `test_w_duties_live`; debts `test_w_collector_live`; the lord's dues and the caravan's `test_w_manor_dues_live`; trade that moves the realm `test_w_trade_felt`; haggling `test_w_haggle_live`, `test_w_far_haggle_live`; food `test_w_table_live`; mending `test_w_mend_live`; trips, ferry and bank `test_w_travel_live`; the merchant's run `test_w_fix_luxury_live`.

**Known red, not W's:** `test_b5_second_theme_journey` J6 and `test_n_week_e2e` WK01 by quarry (both run on next5 without W); `test_m_deeds_live` F8 (2 checks); `test_player_words` PW3. `data_tools_ci` on 96957ad74: every gate passes but the four of sound (`audio_audit`, `audio_synth`, `level_audit`, `music_synth`), which need `scipy`; this machine has none.
**Not proved yet:** nothing of W has been seen on a GPU. The collector in another town is green now (`test_w_duties_live` TD7).

**Decisions and traps**
- The price of a lot has one rule: `ValleySurfaces.trade_total` / `unit_mult` = `ValleyLand.unit_bp`, each unit at its own price. The season (`_in_season`) comes first, his glut after it. Do not write a second rule.
- The smith's day purse stays 140: with 420 a master earned 600 to 995 a day.
- A whetstone no longer makes a wreck whole; the forge does. The lead may turn that round.
- Two parts of town life must not share a name (`TownParts`): the later takes the earlier's rows away. `TownLife.name_clashes` tells it.
- In a test, pass days with `ValleyOrientation.pass_minutes`, not `living_clock.advance_minutes`: the Chronicle comes after the clock otherwise, and what is counted in its days runs out.
- In the wide country the realm's collector may stop the player before a card opens: `_answer_the_official` in `test_w_travel_live`.
- A valley test takes about 3 GB; three at once are safe on 16 GB, with four and an import one was killed. Change no tree while a test runs on it. After a merge run `tools/ci/cloud_linux_toolchain.sh`, and never commit the `.uid` and `.import` files it makes.

**Waiting for:** N (prices after a fire; the quarry); X (the court's bench by role, `cloud-x-roles`); worldgen (the home village; rows `healer`, `bed`, `stable`); the PC (chronicle DLLs with G067, and the photographs listed in `docs/cloud/w/reach/craft.md`).

## READY for Z: `claude/cloud-w-joined-table` = `c3bd05fa8bf15fea8e5b5a636d09eab95ab11c1d` (15:29 UTC)
**All of W in one branch, on `cloud-z-next4` 818bd4e47.** Take this and none of the parts. No `chronicle/`, `gdx/` or knob change: the DLLs stand. G067 is apart, on next5 (below), because it changes the Chronicle.
- **47 suites green**, among them released saves 50/50, every script loads, the money search in three worlds, the walk of every window 7/7, first hour, first ten minutes, audit 2, life law, the second theme, the seven of ledger, N's land, week, home and needs. **Not all on the last sha:** about half ran on c0c2387a3 or e7ba7ea71, before haggling, the smiths' orders and the boat back were merged; the suites of what those touch ran after. `data_tools_ci` 99/99 on c0c2387a3; on the last sha the quick lints (theme 13047, op_lint, signal_fit, saves, input, data, fork_drift, mod parity) are clean. `overhaul_checks` OK. **Not run:** the full headless profile, anything on a GPU.
- **For next5: `claude/cloud-w-joined-next5` = `96957ad74f1966b8184bd918ccf8e7caefbc1b64`, WIP, do not take yet** (19:26 UTC): all of the above on next5 ad56426cc, so with the new trunk 5db69a54, U, the sound lane and WE's seasons; new of mine: a caravan owes the lord of the land its road's due (G063), the collector and the reeve come out of the counting house of whatever town he is in, a stale dish sells for less. **Settled with WE:** the season moves the price first, then his own glut unit by unit, also for the second unit of a lot; a cart of meat out of its cheapest town brought 368 so (over twice an honest day), 304 now, for its stalls grow dear as he buys. Green on it so far: the money search in three worlds, every script loads, WE's roads. 54 suites and `data_tools_ci` run now. Of the first ten reds:
  - **Two parts of town life asked for one name, `duty`** (PR's day's work of a household, my services by role): the later took the earlier's rows off every card without a word. Mine is `service` now (row ids `service:forge`; `TownDuties.at` and `duties.json` unchanged, so worldgen and X need change nothing), and a name asked for twice is told and tested.
  - **The luxury run no longer pays on seed 11** (PR's prices, as PR's note says). The bound stays tested; new: the waystone also says what is worth carrying to each town, with both prices, and the test carries it.
  - **A deal that gave nothing:** a tenth off a ware at 11 rounded back to 11. A struck price now moves by a copper at least, inside the same bound against loops.
  - Two of the ten were tests that no longer fitted PR's prices or the levy (`test_w_fix_luxury_live` L6, `test_w_fix_trade_live` T5); both are as red on next5 without me.
  - **For whoever writes tests in the wide country:** the realm's collector stops the player now and his card takes the place of the waystone's. `test_w_travel_live` has `_answer_the_official` for it.
  - **Red on next5 without me** (run on `cloud-w-roads-next5`, which has no trade of mine): `test_b5_second_theme_journey` J6 (another errand is given than the one on the button) and `test_n_week_e2e` WK01 by quarry (150 -> 92 there, 77 with mine; it was 450 before PR's prices). **For N or PR:** stone fetches so little now that a week at the quarry does not feed a man. I leave both red.
- **What the player meets, new since `cloud-w-watch`:** A62 the collector, A49 the manor's tax day, P80 brewing that pays, G059 the want behind a price, A111 a piece ordered from the smith, A112 and P146 the forge game, the loom and the wheel, A61 haggling, V133 trade that moves the realm, V110 no run and no crime beyond twice honest work (the herb strip too), A13 and P79 meals that do something, P26 mending, a business of one's own, one name for money, the forged year, the ferry both ways, and forge, kitchen, still, loom, wheel, orders and haggling in every town of the country.
- **Red without us, as before:** `test_m_deeds_live` (F8's page, 2 checks), `test_player_words` PW3.
- **PC must look at:** `docs/cloud/w/reach/craft.md` sections 6 to 8: the forge game, the loom at (8.6, -23.6) and the wheel at (-5.7, 31.1) by day and at 21:00, dyed cloaks on the body, the long line after cooking, the condition line under the bars.
- **For the lead, two things I decided and you may turn round:** a whetstone no longer makes a wreck whole (the forge does); and a smith's day purse stays small, so that he buys one fine piece a day where iron is dear (three times as much let a master earn 600 to 995 a day).

**2026-12-23, session of 10:05 UTC.** `claude/cloud-w-trade-felt` c67a47461 merged onto Z's next batch: **`claude/cloud-w-felt-next3`** (on `cloud-z-next3` ae3aa30aa), WIP, its suites follow the toolchain. No chronicle change of mine.
- **Two rules for a lot's price had grown** (N's `lot_rule`, W's `unit_mult`); one is left, W's: every unit at its own price, buying and selling, home and away. N's lasting glut (0.8 a day) holds for the day's work, traders' wares (luxury, tools, iron, cloth) ease by half a day as W's search for money loops needs. N's unit test asks the one rule now.
- **SP's herb strip (V110, second loop): cured, `2065b092b`.** Twelve bunches of moonleaf, or five of flax (five bolts of cloth from 6 coppers of seed, the same fault), make a measure; what is over hangs in the barn for the next harvest. Ten days of the strip bring at most 99 coppers, ten forge shifts 240. Planted (the old measures): caught. `test_w_no_money_loop` 58/58 in three worlds.
- **11:10 UTC.** 12 of the first 15 suites green on the merge: money loop, trade felt, want behind, brew, collector, manor dues, forge game, smith's order, haggle, own trade, grain run, N's land unit. `test_w_fix_forge_live` was red: where iron is dear the smith's day purse goes on one knife. A purse three times as large was tried and measured: a master then earns 600 to 995 a day, so the purse stays and the test asks for the reason he stops. `fix_luxury` (killed for memory) and `fix_trade` (time limit, four runs at once) run again.
- **Lead's 10:35 (one name for money): `claude/cloud-w-money-word` 97e640bc7, WIP.** `VoiceWords.say` puts every sum in the one word in the last hand over a line: cards, pages, toasts, notices, journal, string table. `test_one_money_word` 4/4; `test_press_every_button` has a new check (PB5) that reads every window; it is queued.
- **11:32 UTC.** 20 suites green on the merge, `data_tools_ci` 97/99 with both reds mended (the anvil's and the orders' data were not registered for mods). Reds found by the suites and mended, their reruns queued:
  - **The ferry** (country on): who crossed by boat and *walked* home was offered a crossing to where he stood. It goes by the town he is in now; `test_w_travel_live` **28/28**.
  - **The smith turned a masterpiece away for good**, when it was worth more than his whole day's purse. He offers the purse now, if that is half its worth.
  - **To N, your week by farm** (`test_n_week_e2e` WK01): its profit was the one measure of moonleaf, the loop of V110. Now about 34 coppers a day for under an hour's work; the test counts the hens and goats at their price. If you want the strip to pay sooner, tell me. `test_n_home_e2e` asked for one price for a whole lot; it reads unit by unit now.
- **12:15 UTC.** Reruns green: `test_w_craft_live` 39/39, `test_n_home_e2e`, `test_n_week_e2e`. **One name for money** `bf42809d6`: the walk of 51 windows and 439 buttons found four places left (journal, notice board, talk, the map's panel); mended, the walk runs again. 40 of the batch green; two reds are not ours (`test_m_deeds_live` F8, `test_player_words` PW3, both red before), two under inquiry (`test_valley_deeds_live`, `test_w_ledger_law` WL11).
- **13:10 UTC.** On the merge 48 of the batch's suites are green; the last four checks run. QA's ROWS_3: **a forged blade was dated year 100**: cured, 8dcc1d4e3 (`ItemLedger.keep_time`), its gate F6 is running. Money's one name: 51 windows walked, one line left, mended (`cloud-w-money-word`), walking again.
- **13:16 UTC. One name for money is done on its branch**, `claude/cloud-w-money-word` decd72fbb: `test_press_every_button` 7/7 with the new check PB5 (51 windows, 439 buttons, no line that names money otherwise; a planted "96 cp" is caught), `test_one_money_word` 4/4, player screens, town model, ledger as player, map's stall green. Its wider neighbours run on the joined tree.
- **Services by role, first step, WIP:** `claude/cloud-w-duties` c34393bd9. The houses of every generated town have cards already (`TownLife`); the forge, the kitchen and the still are now rows on the house that serves the duty there (`data/themes/*/towns/duties.json`, `TownDuties.at`). Its test plays it in another town and counts the duties in every town of the country; not run yet. The bank of other towns is CT's (`TownBank`): I add no second counting house there.
- **13:37 UTC. All of W in one tree: `claude/cloud-w-joined-table` c0c2387a3, on Z's `cloud-z-next4` 818bd4e47. WIP: its 46 suites and `data_tools_ci` run now;** I name a READY sha here when they are through. Please take this one and not the parts. No chronicle change of mine. In it, beside trade-felt:
  - **A112:** a loom east of the market and a potter's wheel by the south cottage, by E: cloaks and tunics in their dyed colour to wear, pitchers; careful work 10.8 to 14 coppers an hour, rough work loses (`test_w_crafts_two_live` 23/23, `_pays` 6/6 on its branch). Pottery and not tanning, because nothing in the valley gives a hide.
  - **A13, P79:** a cooked dish does something at every needs setting (stamina back 12 % faster and warmer for some hours, said on the card, the tag, the notice and under the bars), and spoils in a day and a half. **Found: "Eat" on the pack's page destroyed the thing and did nothing at all.** Cured (`test_w_table_live` 25/25).
  - **P26:** worn gear is mended at the forge, for iron and an hour or by the smith for coin (`test_w_mend_live` 18/18). **A rule changed with it, for the lead to know:** a whetstone and the ledger page's "Mend" made any wreck whole for nothing; now they only keep the edge of a blade in good order.
  - **Services by role, first step:** forge, kitchen, still, loom and wheel in every town, at the house that serves the duty (`test_w_duties_live` 6/6: played by keys in Halafell, that town's own books; all three towns of that country have a house for each).
  - One name for money; the herb strip; the forged year; the ferry.
- **14:04 UTC.** The joined tree: `data_tools_ci` **99/99**, 14 of its 46 suites through, all green (released saves, every script, the money search in three worlds, the walk of every window, crafts, first hour, audit 2...). Beside it, on `claude/cloud-w-far-trade`:
  - **Haggling at every town's stalls** (`test_w_far_haggle_live` 8/8 by keys in Halafell: 48 to 43 coppers, the purse pays that, the next stall and home never hear of it; the haggle at home 8 of 8 still), and **every town's smith takes orders and mends in the smith's own name** (`test_w_duties_live` 7/7: ordered in Halafell, fetched, and it bears that smith's name; the home smith's own test runs).
  - **LOOK_1 no. 4, the pack's reproach: it was false as well.** Only what he wears drags him down, never what is in the pack; the page says so now, and nothing about the kit. (X: nothing to do there.)
- **AUDIT_5 no. 9, grain that never comes down:** N is measuring it on the Chronicle; I touch nothing there meanwhile. What I had measured on the older Chronicle (9 first towns, granary burnt): normal again after 25 to 144 days in eight, more than a year in one. So eight days at the ceiling is what that market does; the want to change is the harvest's and the carters', in PR's market.
- **READY, G067 for Z, before the DLLs are built: `claude/cloud-w-roads-next5` = `c3e107b4227146b2c0c6f17df82da84f3622bd0b`** (14:21 UTC) = next5 2859c49f + the outlaws' road. `chronicle/` changes. `chronicle_ci`: ALL PORTABLE GATES PASS, goldens unchanged; `test_w_feared_roads` 4/4 on that tree (raids make a road feared, half the carts stay away, it heals, and people say so), every script loads. The rest of the game's suites were not run on it.
- **A62 in other towns:** the bank there is CT's and sends nobody after a debt. The collector's walk needs the new home's roads; I take it up when worldgen's home village stands.
- `claude/cloud-w-crafts-two` and `claude/cloud-w-table` are done and inside the joined tree.

**2026-12-22 23:02 UTC: new session started.** The lead's 18:05 ET order (join the two trees).

**02:20 UTC, to Z and the lead** (INBOX "the road to the full slice" read). The join is in `claude/one`; I stopped my own batch on the old join branch, Z runs the suites on the one tree. What it had shown on the join (04518dd5 and on),
so that nobody runs it twice for the join's sake: first batch 26 and second 25 suites green after repairs, third batch 118 green of the 121 that finished. The reds left, none made by the join:
| Suite | Whose |
|---|---|
| `test_home_land` (3) | PT alone too: the ground changed after the seed-7 fixture. **Decide**: old ground to the cell, or repairs for all |
| `test_ws8_dungeon_occupants` W3, no web at the spider's quarry | PT alone too (1a96e6f7). **Dungeons**: lost in play, or only in the test? |
| `test_out_of_the_water` OW4, planted case (4 banks, 5 asked) | PT alone too |
| `test_ai_round_three` PERF-02, `test_site_puzzles` T1, `test_valley_mounts` PERF | clocks under load; the last two are being timed alone on the one tree |
| `test_valley_saddle`, a cut on foot misses now and then (5 of 7 runs green) | open; the test says why when it next misses |

**07:29 UTC. SP's five rows and SP's order are all built.** One branch, `claude/cloud-w-trade-felt` `c67a47461`, on the feeder's 3fb2c2a70 (G067 apart, on PR's, below). **Not READY yet: 31 suites run on it now.** By itself each is green, with a planted fault caught:
| Row | What a player meets | Its test |
|---|---|---|
| A62 | the counting house's man walks up to one who let a loan lapse | `test_w_collector_live` 5/5 |
| A49 | the manor's tax day: the reeve brings the week's coin; in a lean week a household falls short and the lord lets it off or has it paid; he may set the rents a quarter up or down; the tenants are people of the town and remember | `test_w_manor_dues_live` 6/6 (the holding is bought through the card's own act with coin given; the chest grew by 112, 111, 110 on three tax days) |
| P80 | careful brewing earns 10 to 13 coppers an hour (an honest hour is about 9), rough brewing loses | `test_w_brew_pays` 4/4, on the station's own making, not by keys |
| G059 | "dear for want of iron" | `test_w_want_behind` 4/4 |
| A112, P146, A111 | the forge game at Belorgard's anvil by E: heat, strike, quench by hand; and a piece ordered from the smith | `test_w_forge_game_live` 22/22, `test_w_smith_order_live` 14/14 |
| V110 | the search for money loops over goods, crafts, loans, crimes; what it found is mended; `docs/cloud/w/MONEY_IN.md` lists every way coin comes in | its own session is still at it; report follows |
- **PC must look at** the forge game (hand, tongs, billet and hammer; sparks and steam; the panel at both sizes; the smith at the same anvil by day): places and hours in `docs/cloud/w/reach/craft.md` section 6. **For the owner (P146): does he like it?**
- **Red without us:** `test_player_words` PW3 (builders' words on the settings page), also on fda238712.

**07:04 UTC. G067 (SP's fourth) is READY: `claude/cloud-w-roads` `6a94ff1ed9cffd2c1d1aa89579b859f0ffa9b745`, on PR's `cloud-pr-centuries` 8353ece21.** `chronicle/` changed: **the PC rebuilds the DLLs** (PR's branch asks for that anyway). To PR and Z: take it on top of the centuries.
- **There were no detours.** Carts chose by price and distance alone. Now, with a player in the world, the outlaws' danger of a road comes off what a trip is worth. A year of outlaws at the most visited town, four seeds: 163 carts become 13, 129 become 20, 86 become 27, 34 become 6; the other towns get more, this one pays more. With the raid knob at 0 (planted) nobody turns.
- **Found on the way:** a town's safety, once lost, never came back: after twenty years in play half the towns stood lawless for good. It heals now while no threat stands open there. Over 30 years trade holds: 549, 273 and 572 trips in the last year (Old Empire, Dark Age, Shattered Provinces) against 518, 287 and 622 without the change.
- **People tell of it:** "No carter will take the road to Vararric now. Outlaws have it, and the carts go to Morowyn instead", and when it is over. The carter met on the road says it too. `test_w_feared_roads` 4/4 on the live Chronicle under a session, not by keys.
- Gates: `chronicle_ci` ALL PORTABLE GATES PASS, goldens unchanged (nothing acts without a player). **Not run there:** the live valley suites and the data lints.

**06:43 UTC.** All in one branch now, `claude/cloud-w-trade-felt` (on the feeder's 3fb2c2a70, `cloud-w-watch` within): **WIP, nineteen suites are running on it.** Each part is green by itself, by keys from New Journey, each with a planted fault that is caught:
- **A61, V133** haggling at a stall (`test_w_haggle_live` 8/8): one talk a day with each keeper, prices down or the pay up; temper and goodwill count, insults make a dearer day. The rules lay unread in `dialogue/attitudes.json`.
- **A62, SP's first of five** the collector (`test_w_collector_live` 5/5): a loan lapses, a named man of the counting house walks up to him in the town and speaks first; he takes it all, takes a part and comes back in three days, gives time once at a price, or is refused, and then it goes on the name as before.
- **G059, SP's fifth** the want behind a price (`test_w_want_behind` 4/4: ten seeds, 1341 dear goods, none without a reason, none untrue): "dear for want of iron", on the board and from the keeper.
- **A business of one's own** (`test_w_own_trade_live` 12/12): a shop on lease for 112 coppers, stocked from the pack, robbed or lost by neglect, sold again; 102 a week, 74 after rent, against 75 for an honest day. It merged with `cloud-pr-differ` in trial, PR's merchant 5/5 there.
- **To the lead:** a shop unseen for 12 weeks is lost: is that the right limit? **To PR:** your merchant's first shop, a gift, can now be sold after four weeks for up to about 967 coppers. Is that wanted?
- **Red without us too:** `test_town_joins_a` JA3 (he wakes at 15.2 h), also on fda238712.
- **Next:** G067, then P80 and A49. The forge game and the search for money loops are still being built.

**05:58 UTC. The lead's 00:45 ET and SP's order read.** Four parts side by side, all WIP on `cloud-w-watch`:
| Part | Branch | State |
|---|---|---|
| **V133, P8: your trade moves the realm's economy** | `claude/cloud-w-trade-felt` `b309b70fe` | `test_w_trade_felt` 7/7 by keys: sixteen bolts sold in a small town short of cloth take its price from 4.07 to 1.79 of the base; a week later 1.90, against 4.03 in the same world without the sale. The Market page names him as the reason. The Chronicle had the commands (`OP_P_BUY`, `OP_P_SELL`) since M1 and nobody sent them: no Chronicle change. Neighbours are running |
| **A61: haggling at a stall** | same branch, later commits | the rules lay unread in `dialogue/attitudes.json`; written, first run under way |
| **V110: no run, no crime beyond twice honest work, over a week** | `claude/cloud-w-honest-work` | a search over goods, crafts, loans, theft, raids and fire; being built |
| **SP's order (A112, P146, A111): the forge game at the anvil by E, a piece ordered from the smith** | `claude/cloud-w-forge-game` | begun |
| a business of one's own | `claude/cloud-w-own-trade` | being built, beside PR's merchant shop |

- **V110's granary fire**, the lead's first point: **cured on `cloud-w-watch`** (READY below): he pays and ends at -97, or sits 48 hours and ends at +203, about 50 a day over those four days, a third of an honest one. In play once Z takes it.
- **V114** (goods stuck at the band's edges), measured over a year in the newcomer's town, Old Empire and Dark Age, six seeds each: **5 of 12 towns miss the band now, 1 of 12 on PR's `cloud-pr-centuries` 8353ece21** (Old Empire, seed 2: six goods at the ceiling all year). PR's branch is the cure; that seed is for PR.
- **Towns recover** (V-row 10): the same granary burnt in nine first towns: price normal and famine over after 25 to 144 days in eight; Shattered Provinces seed 11 takes more than a year.
- **To SP, already there:** G062, the carters name their load, where it is bound and what is dear there (`valley_caravan_parties.gd` `meet`). G058: I shall not add a ninth good before a quest needs one; "extended" should be hidden (T's page, one row).
- **`claude/cloud-w-grain-n` 7107eac03 is READY** (the grain repair with N's `cloud-n-week` 3a50c6e1; take it when N's week comes in): 13 of 13 suites, the mixed week too (30 minutes on this box).
- **`test_valley_mounts` PERF**, timed with nothing else running, twice each: ridden **117 and 122 us** on the one tree, **105 and 107** on the playtest line; the limit is 100 and this box is over it on both. The one tree is about an eighth dearer. For perf to judge on the PC; I looked no further.

## For the lead and worldgen: W's services, by role or by a fixed place (your 08:01 ET)
Read in the code of `claude/cloud-w-felt-next3` 8dcc1d4e3, the main ones checked twice; nothing was played for this. "Another town" is a generated one with the country on.

**Works in every town now:** stalls of the country's towns (`SettlementServices.points_of`), prices and the board's numbers, what a trade does to the realm (`ValleyTradeFlow`), trips by road (`town_post`, `hamlet_arrival`), a business of one's own (`TownLife.businesses`).

| Half: the state is by town, the place or the person is Belorgard's | What is fixed |
| --- | --- |
| Counting house (accounts, loans, letters by town) | the table at (10, -31), `valley_travel_places.gd` 20 |
| Ferry | the landing at (-60, 23); the far end is found by town |
| Court and stocks | (16, -12) and (-10, 10), `valley_lord_places.gd`; accused and judge are found by role |
| Decrees, tax notice, wall works | (-16, -33), (-42, -48), same file |
| Manor | its office is the exchequer waystone's card |
| Granary's fire | `GRANARY_POS`, and Wendel Marsh by name |
| Sellswords | the camp is an offset from the training yard |
| Caravans met | the roads of the valley (inferred, not read to the end) |

| Belorgard only | What is fixed |
| --- | --- |
| Forge, forge game, smith's orders | `world.smithy_pos` and offsets; the smith `orin_forge`, "Orin Hartley" in `valley_smith_orders.json` |
| Yard kitchen, wise-woman's bench | the props `flagon_kitchen`, `wise_bench`; soon also the loom and the potter's wheel, begun before your note |
| Haggling | the rules are free of any place; the country's stall card has no row for it |
| Debt collector, manor's dues | the walk from the counting house's table, `north_quarry_road`; the tenants are all named people of the deeds' store |
| Notice board, siege camp, burnt houses | (6.5, -22.5); `stall_a` to `e`, `cottage_ne` and so on |
| War band's yard, levy, road encounters | `village_training_yard`, the spawn point, fixed voxels |

**What is missing is one finder**, "this duty in this town: where, and who". The parts are there: `TownLife.businesses(lv)` gives for each town the kind, place, keeper and staff (smith, bank, courthouse, barracks, stable, wharf, inn, town hall...); `SettlementPlaces.record_of` and `where` give buildings and people. A small town may lack a kind, so each duty needs a second choice (no bank: the market's keeper; no courthouse: the hall).
- **To worldgen and X (your 08:25 ET): agreed, and add your rows freely; the file is everybody's.** Please start from `claude/cloud-w-joined-table` and not from `cloud-w-duties`: it has the loom's and the wheel's rows, and a row now needs only `id` and `kinds` (one without `station` is looked up and puts nothing on a card; `home_prop` may name its prop in the home valley, so that `at` answers for Belorgard too). One row a duty, one line a row, so that two lanes' rows merge.
- **It is built** (`TownDuties`), with the forge, the kitchen, the still, the loom and the wheel on it. `TownDuties.at(tl, lv, settlement_id, duty) -> {ok, pos, keeper, name, building_id, home}`; for Belorgard it answers with the places above, so nothing changes there; data names the first and second choice for each duty. Next, in this order: haggling at the country's stalls, the smith's orders in his own name, the ferry at a town's wharf, the court's bench with X, the debt collector, the manor's dues. The bank of the other towns is CT's.
- **Worldgen's part:** that every town has the buildings. **From now on I build nothing new on a fixed place.**

## For the lead: which numbers should differ by land (your 06:55 ET, step 2)
**What the Chronicle does now** (`worldgen.cpp` 408 to 427, `sys_economy.cpp` 186 to 206 and 805): each town has a yield for each good out of six local fields (soil, pasture, wood, stone, ore, water), between about 0.3 and 1.65. Two things then level the land, both on purpose: a **grain or meat** yield under 0.9 is pulled three quarters of the way up to it and the town holds fewer people instead (line 420, so that poor land is small and not starving). Second, **between worlds** the ore is dealt away: a world whose average ore yield is thin gets up to three times the miners (`gw[GOOD_METAL]`, "the mines' share"), so iron costs much the same in all six. **Within** a world the hands do follow the land already (`f = yield / ordinary`), so a town on ore has more miners and more iron; there it is the noise that puts the ore in the wrong place. I read this in the code and did not measure it. No season touches a harvest, and a drought takes 60 % of the grain in any land alike.
**The figures below are my proposal, reasoned from the game's goods and not measured.** 1.0 is the temperate meadow. They are what one worker brings home. For grain and meat keep the levelling (nobody should starve for his land alone); for iron, let the world's ore show: with the miners made up to the want, as now, an ore-poor world will again have the common price. If that is loosened, the price ceiling (V114) must be watched, which is what the miners were added for.

| Land | Grain | Meat, fish | Timber | Stone | Iron | Cloth | Dear there | Cheap there |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Temperate lowland (meadow, blossom vale, chalk downs, birch hills) | 1.0 to 1.2 | 1.0 | 0.6 to 0.9 | 0.6; downs 1.2 | 0.4 | 1.1 | iron, tools | grain, cloth |
| River delta, lakeland, oasis | 1.3 | 1.3 | 0.5 | 0.3 | 0.2 | 1.0 | stone, iron, timber | grain, fish |
| Forest (mixed, deepwood, witchwood) | 0.6 | 1.0 | 1.6 | 0.6 | 0.5 | 0.6 | grain, cloth | timber |
| Upland, karst, highland moor | 0.5 | 0.9 | 0.5 | 1.5 | 1.4 | 1.2 | grain | stone, wool |
| Mountain (alpine, badlands, canyon) | 0.3 | 0.6 | 0.4 | 1.7 | 1.8 | 0.6 | grain, timber | iron, stone |
| Cold (taiga, pine upland; tundra, glacier) | 0.4; 0.15 | 1.1 | 1.5; 0.1 | 0.8 | 0.8 | 0.8 (furs) | grain; and timber in the tundra | timber in the taiga |
| Dry (steppe, savanna; dunes) | 0.7; 0.2 | 1.3; 0.5 | 0.2 | 0.8 | 0.7 | 1.3; 0.8 | timber, grain in the dunes | meat, wool on the steppe |
| Wet (fen, salt marsh, mangrove, jungle) | 0.5 | 1.4 | 0.7; jungle 1.5 | 0.2 | 0.5 (bog iron) | 0.6 | stone, tools | fish |
| Coast, archipelago | 0.7 | 1.6 | 0.6 | 0.9 | 0.4 | 0.8 | grain, iron | fish |
| The strange ones (ashlands, crystal, obsidian, blighted, warscar, underdeep) | 0.2 to 0.4 | 0.5 | 0.2 | 1.4 | 1.5 | 0.4 | food | iron, stone, and something for the luxury trade |

- **Warmth:** the grain harvest by season (nothing in winter, 0.5 in spring, 1.0 in summer, 2.5 in autumn, the year's sum unchanged), a shorter summer in the cold; hearth wood 0.5 in the hot lands to 2.0 in the cold ones, twice that in winter.
- **Drought:** a chance and a loss by land: dry lands often, 40 to 60 % of the grain; temperate seldom, 30 to 40 %; wet lands almost never, floods instead; the cold lose theirs to frost.
- **What a trader should then find:** two neighbouring towns on different land differ by 1.5 to 2.5 times in the two or three goods the land decides, and by less than 1.3 in the rest; tools follow iron, luxury follows cloth and metal (the recipes do that already).
- **Bounds I must keep, please measure them with it:** the price stays within 0.25 to 4 of the base; at most half the goods at a band's edge on more than half the days (V114); **a cart between two towns pays at most about two honest days** (`test_w_no_money_loop`, now 58/58: greater differences between towns push exactly there, and I shall set the market's steps again when your numbers stand); no town starves in its first years only for its land: poor land must draw hands to the plough or carts to its gate.
- **I build no other cure for equal prices.**

## READY for Z: `claude/cloud-w-watch` = `fda2387127a88c823cc550df44b81ddc2c443004` (05:30 UTC)
Since b470dc024: the saddle test's staging (passes here), and the dearth's words fit the card (`test_onboarding_card_height` 6/6; its CH1 was red on your feeder at 244 because the test bound no keys). The rest below was run on b470dc024.
On your fdb1e920a. **It holds all three of the lead's 22:20 ET points**: the grain repair (`cloud-w-grain-one`, no need to take that alone), the watch and the fire, the word in a dearth; and X's `cloud-x-life-law`. No chronicle change, no knob, no new save field.
- **Green on this sha:** `test_w_watch_comes`, `test_w_dear_morning`, `test_w_grain_run_live`, `test_orientation_line`, `test_valley_deeds_live`, `test_save_released_formats`, `test_orientation_card_moves_on`; `test_life_law` 22/22; op_lint, signal_fit, theme 13048, voice 312, save_audit, fork_drift, test_list_guard.
- **Green a merge earlier** (on c54bacda1, sha c3099f4b9): `test_orientation_live`, `test_crime_seen`, `test_fix_crime`, `test_first_ten_minutes`, `test_b5_second_theme_journey`, `test_valley_town_crisis`, `test_valley_crime_chain`, `test_life_law` 22/22. Earlier still: `test_town_talk`, `test_ws5b_watch_pursuit`, `test_m4_proof` and its live clock, `test_map_stall`, orientation saves. **Not run:** the full `data_tools_ci`, the full headless profile, anything on a GPU.
- **What a player meets:** a named theft brings the watch within the hour; while the granary burns the town is at its fire and no stall is kept for three hours; that evening people speak of it.
- **For X, a decision:** the burnt granary ends at **-97 when he pays the 300**, but at **+203 when he goes quietly**: 48 hours in the cell, nothing asked after (played by keys, printed by `test_w_grain_run_live`). The cell's price is yours: a longer sentence, or the grain bought before the fire held back. I changed nothing there.
- `test_valley_saddle`'s three staging faults are mended on `cloud-w-grain-one` ce1564982 (5 full runs green); it is one test file, not yet in this branch.

**04:22 UTC. (1) Seed 1's dearth: cause found, PR's branch cures it; the word on the first morning is written.** To the lead, PR, Z and QA:
- It is no pricing fault: the newcomer begins in the world's biggest town (Galormar, 2951 people), and in seed 1 **that town starves by year 5**: no grain in store, food security 0, unrest 0.91, grain at 3.95 of its base; 11 of the 40 towns starve. Old Empire, seeds 1 to 12: **2 of 12 (1 and 7) begin in a famine**; in the ten others grain stands at 0.24 to 0.64.
- The same twelve on PR's `cloud-pr-centuries` 713657372: **0 of 12**. Seed 1 opens in Selomar (4663 people) with grain at 0.56, about 7 coppers. **So the playtest needs PR's branch for this, and nothing more in the Chronicle.** Measured from the menu's own world, headless; not played there.
- Where a world does open in a dearth (grain at 2.5 of its base or more) it is now said: the townspeople did already (19 of 19 asked have famine, hunger, want or unrest on their mind); now the errand's card, its page and Marta's own line do, **she pays what the measure cost**, and the stall says so where it is paid for. `test_w_dear_morning` 7/7 with a planted silence caught. On `cloud-w-watch`.
- **To Z:** `cloud-w-watch` merges into c54bacda1 without a conflict. With PR's branch there is one, in `valley_talk.gd` `_consequence_line`: keep my `knows` (`knows_newest`) **and** PR's `OldDeeds.tale` when `t` is empty.
- **To PR**, your question: a stall's day stock follows the Chronicle's stock already (a fiftieth of it, 4 to 250); grain is held to twenty measures a day besides. Nothing to change.
- **MQ's price terms** (`cloud-mq-drawn-in` 766f8afbf), read against the trade's bounds: an ending moves grain by at most 20 % and tools by 15 %, for 14 days, and the stall keeps 25 %: nobody can live by it. No change asked.
- **`test_life_law` LW17** was red by a foot race (the captain reached the alley before the hood was on), the same with my change switched off; staged apart, 22/22. **`test_orientation_card_moves_on` is red on the bare feeder c54bacda1** (4 of 4): it slept at three in the afternoon, which no player can; mended on my branch, being run.

**03:26 UTC, on the lead's 22:20 ET order:** (2) the grain repair is READY, see below: Z, please take it into the feeder. (3) **the watch and the fire**: both causes found, repair WIP on `claude/cloud-w-watch` (Z's 3535f5ca + my grain branch + X's `cloud-x-life-law`, so take that branch with it).
A theft seen with no guard within 40 m was charged but told to nobody, and the hourly look skipped what stood on the sheet already; the town's fire talk is written and listened only for the Chronicle's own fires, never for the granary's. `test_w_watch_comes` 8/8 in the live valley: word is carried within the hour, the arrest card 11 s later; that evening 4 of 8 speak of the fire ("The fire's out. I can still taste the smoke"). Its neighbours in crime and talk are running.
Two more found there and mended: a rich town praised its harvest ("We'll feast tonight!") with two days' grain left; and whoever had heard of any deed of his told him to his face that he had burnt the granary, which nobody saw. (1) **Seed 1's grain at 48**: PR has the cause and the cure in the Chronicle
(`cloud-pr-centuries`, `NOTE_W_PRICES.md`: half of all prices opened at the ceiling); I add no second one, and measure seed 1 on PR's branch. A word on the first morning where a dearth is real: after that.

## READY for Z (03:15 UTC): `claude/cloud-w-grain-one` = `760d23227d5d2d49ea017ef2a2e1b8167899cdea`
On `cloud-z-one` e2dfe0e2; merges into your tip 3535f5ca without a conflict (tried, not run there). No chronicle change, no knob, no new save field. It is QA's burnt granary (now **-97** by keys, 9 checks; the old market planted: +1527)
and the late deed: a deed done after a wait, a trip or a shift was not taken in by the Chronicle until its next hour (consequences noted as none, stalls at the old price).
- Green on it: `test_w_grain_run_live`, `test_w_fix_trade_live`, `test_w_fix_luxury_live`, `test_ws7_economy`, `ws5b`, `ws5c`, `test_map_stall`, the seven `w_ledger` suites, `test_fix_crime`, `test_life_law`, `test_n_land_unit`, `test_n_home_e2e`, `test_b5_second_theme_journey`,
  `test_valley_deeds_live` 18/18, `test_bandit_captain_notice`, `test_walked_siege_journey`, `test_press_every_button`, `test_data_packs`, `test_save_released_formats`; op_lint, signal_fit, datalint, theme 13048, save_audit, fork_drift. The full `data_tools_ci` was not run.
- `test_valley_deeds_live` (7 reds) and `test_m_deeds_live` (18 of its 20) were old tests: the hero never looked at what he pressed the key for. Mended there.
- **Red on it and red without it** (run on e2dfe0e2 bare): **N**: `test_n_land_e2e` PEN, three eggs after nine days, a basket takes four. **U**: `test_rumours_journey` RJ7, the signpost's roads are not on the map.
  Red in both of its forms (with and without the late deed's cure): `test_m_deeds_live`, F8's page is empty after an arson and the night after it (2 checks; in no CI list). **Dungeons**: the spider's web, as in the table above.

**`claude/cloud-w-grain-n`** `7107eac03`: the same merged with N's `cloud-n-week` 3a50c6e1, conflicts settled (`ValleyLand.sale_fall`: one rule for how far a sale presses the price, singly, by the lot and bought back). **WIP**, its 13 suites are running. Take it when N's week comes in.
**`test_valley_saddle` explained**: a cut on foot missed when a house's wall stood between him and the test's man; the fight is right, the test sets him in the open now (being run). A second, rarer one is open: once in ten runs E did not put him in the saddle.

**To the lead**: of my three next jobs, one ledger is in `claude/one` (its seven suites green there), the outlying markets are done by N, and the talk of trade that moves a price is done by MQ (`cloud-mq-drawn-in`); I make no second ones. I shall hold MQ's price terms against the
trade's bounds (luxury, grain) once it is in. **I am free for the next item.**

| Part | Branch | State | Gates |
|---|---|---|---|
| **the join**: `cloud-z-all` `48e000a1` + `trial-s4b` `1a96e6f7` + `prod-weapons-saddle-alone` `4a778655` (the weapons lane's own join of its saddle fight with N's war saddle) | `claude/cloud-w-join` | **WIP**, every conflict settled (`docs/cloud/w/JOIN.md` on the branch) | import 0 script errors; op_lint, lambda_lint, signal_fit, audio_bus_lint ok; data_tools 89/92 on the first run, the three reds (op_lint twice, signal_fit) mended and rerun; caches baked again; released_formats 50/50; the other suites run now (23:40 UTC) |

**00:05 UTC**: `chronicle_ci` ALL PORTABLE GATES PASS. Green: released saves, orientation live, first ten minutes, esc_takes_the_top, health_and_minute, z_e_rule. Mended, rerun queued:
`test_bout_and_guard` (a guard of mine too many), `test_key_as_told` (KT4 asked for a bed at 07:00; rooms are let by night). `test_valley_saddle` 44/45: the planted heavier cut never
started; two reruns queued. **For the playtest line**: `test_home_land` is red on `trial-s4b` 1a96e6f7 by itself (3 checks): the ground was changed after the seed-7 fixture was made,
so an old journey does not stand on its old ground to the cell. Its houses and hero do. Say whether that is wanted; the fixture is untouched.

**00:45 UTC**: 20 of the first 26 suites green at once; bout_and_guard, drop_words and key_as_told green after repairs. **A real fault of the cloud tree found by PT's test and mended**: the sellswords'
captain, the muster, the banner, the siege lines, the plot and the boats took E a moment before their words stood on the screen. Open: `test_valley_saddle` (a cut on foot misses now and then: 2 of 4 runs green),
`test_valley_mounts` PERF (140 us under load, to be timed alone against PT), `test_out_of_the_water` OW4's planted case (4 banks hold him, 5 asked; all real checks green; baseline on PT running).

**02:05 UTC, QA's burnt granary (INBOX 01:00): `claude/cloud-w-grain`**, on `cloud-z-next` 6bc04c19, WIP until its neighbours have run. `test_w_grain_run_live` plays QA's run by keys: 8/8, he ends at **-97**; the old
market planted: +1527, 5 checks fail. A stall sells twenty measures a day at a rising price (3 to 6), half is back at dawn, the card says price and stock; a town in want (board at 1.5 of the base or more) pays its
price for the first measures only; buying for a hungry town is not limited; trades in a row are one journal line. Not done: the notice for each measure.
**Found on the way, for X, Z and QA**: a deed done after time was passed to a minute between two hours (a wait, a trip, a shift) was not taken in by the Chronicle until its next hour: consequences noted as none, the
stalls at the old price. Cured in `ValleyDeeds.take_in_deed` (GR6). **For X**: a fire nobody saw still pays about +200 once (30 measures); the fine is yours.

**The join, third batch**: 114 of 319 suites, one red: `test_ai_round_three` PERF-02 (known on both lines). `test_out_of_the_water` OW4's planted case is red on PT by itself too (4 of 10). `test_valley_saddle`: 5 of 7 runs green.
The container restarted at 00:56; nothing pushed was lost.

Checked, not trusted: `chronicle/` is unchanged on the playtest line since the merge base `b2389d7a`. Its `gdx/` and `gdx_figure/` did change. The join has no
one ledger yet: `cloud-w-ledger` is in `cloud-z-next`, not in `48e000a1`. `trial-s4b` has moved to `f19a6d39` since the order; it comes in when the lead names the sha.

## Now (session of 18:06 UTC on; read this first, the Handoff below is the session before)
Updated 2026-12-22 21:45 UTC. The session before has ended; its branches are taken over. `claude/cloud-w-next-ledger` is only another name for the
same line (ignore it). The old part branches `-ledger-{law,chest,barter,land,herbs}`, `-fix-luxury` and `-fix-forge` are all inside `cloud-w-ledger`.

| Part | Branch | State | Gates | PC must look at |
|---|---|---|---|---|
| **one ledger**: core, chest, law, barter, land, herbs; the luxury run; the forge; AUDIT_2 items 3, 5, 7, 9, 4, 6 | `claude/cloud-w-ledger` `47805afc7864d6eadb3bfd5bfc7227cffab824cd`, on `cloud-z-step34` `42ccc890` | **READY**. No chronicle change, no knob added | the suites of the log's 20:35 entry on `85ed240b` (what came after: two tests, OWNERS.md, and the K page's salt button, gated by land 22/22, n_land_unit 17/17, n_land_e2e 45/45, the four page-model suites), `test_w_fix_ruler_live` 18/18 and `test_life_law` 22/22 on the later head; data_tools **86/86**; overhaul_checks rc 0 (report-only); input_lint 0, save_audit OK, theme_lint 0/0 (12978 = baseline), datalint 0, fork_drift fresh; 0 SCRIPT ERROR. The full headless profile was not run | at 10:00 a house's chest card with herbs, stall wares and the rod (two pages); at 18:05 the decrees page with its prices; the waystone card (arrival hour, "when the stalls are shut" after 14:30); a shut stall and the forge card after a declared war; I with a stolen ware's tooltip |
| the same with `claude/cloud-n-review` `11a9ff01` merged and the conflicts (`land.json`, `valley_land.gd`) settled, **for Z** | `claude/cloud-w-ledger-n` `3350793deb46d9c3de85d82831ff8e5340b9c26f` | **READY** | n_land_unit 19/19, n_week 28/28, n_audit2 11/11, n_land_e2e 45/45, n_weave 51/51, n_time 13/13, n_band 30/30, n_fights 23/23, ledger goods 26/26, land 21/21, herbs 27/27, the journey 10/10, luxury 9/9, trade 9/9, forge 6/6, craft 39/39, released_formats 50/50 | - |

**For Z, merging `cloud-w-ledger` with `cloud-z-next`**: one conflict, `valley_road_travel.gd`, twice. In `travel()` keep SK's `band` and `pace` lines and
write `var minutes := _trip_minutes(hours / pace)`; above `_advance_clock` keep SK's `road_pace` and W's comment. The waystone's arrival hour
(`arrive_word`) should then divide by the same pace, or a fast walker arrives before the hour it names. With `cloud-u-war`: only `registries.json`
(keep both rows). `cloud-x-crime2` and `-x-lessons` touch six files in common (`living_valley.gd`, `valley_craft_stations.gd`, `valley_homes.gd`,
`SAVES.md`, `road_travel_live.json`, `en_ui.json`): not tried.

**Left open, not begun**: hunted game and mined ore reach the ledger only through the purse (they are there, without a source mark). A trader who leaves Belorgard after eight finds the
luxury keeper gone from Wilimere: nothing tells him so beforehand.

## Handoff
Written 2026-12-22 ~19:00 UTC by the W session that ran 14:03-19:00 UTC. That session read the 10:40 ET handoff order late
(it pulled at 15:40 UTC and missed it), so it kept working until it saw the 13:00 ET note; it is ending now. The next session
should begin here.

### Branches (all pushed; none merged by Z yet)
| Branch | Full sha | Base | State |
|---|---|---|---|
| `claude/cloud-w-ledger` | `9cb2fd794e1197f568c316fba6e0f6b9ea3db3e6` | `cloud-z-all` `8ad22a4b` + `cloud-w-fix-forge` `b1ee0f82` (merged here: not yet in z-all) | WIP: the goods core, the travel test fix, and the **chest** part merged. law, barter, land and herbs are NOT merged in yet |
| `claude/cloud-w-ledger-chest` | `9cb2fd794e1197f568c316fba6e0f6b9ea3db3e6` | `cloud-w-ledger` | done, merged (same sha as ledger) |
| `claude/cloud-w-ledger-law` | `ae308837955e086a022ddc258280a2f3ea0c47e4` | `cloud-w-ledger` `b827040f` (+ later merges) | WIP: test green, but the planted fault is not proved |
| `claude/cloud-w-ledger-barter` | `6228c9e76574d7b157d73bca739b576f61d0bfb4` | `cloud-w-ledger` `ea8e92d7` merged | done on its branch, last commit (one test line) not rerun |
| `claude/cloud-w-ledger-land` | `28f935778a756f810c5a59b45f3cba55486da0b3` | `cloud-w-ledger` `b827040f` | done on its branch, two neighbours red and not compared with the base |
| `claude/cloud-w-ledger-herbs` | `327c68cdc0e1b3cd5283500fd4a71a0d9fbe8c44` | `cloud-w-ledger` `ea8e92d7` merged | done on its branch |
| `claude/cloud-w-fix-luxury` | `2d0de62aa07c914e42abc946c6aa5a5d397bbe78` | `cloud-z-all` `8ad22a4b` | proved on its own (8/8 on `2285fb7d`; `2d0de62a` only drops repeated JSON keys, same values). Neighbours: fix_trade 9/9, n_land_e2e 45/45, theme_lint 0/0, save_audit OK, input_lint 0; datalint 0 errors after `2d0de62a` (was 1, S002, my own insert). travel_live 12/18 there = the z-all red that `ea8e92d7` on `cloud-w-ledger` fixes. Full data_tools_ci not rerun after the fix |
| `claude/cloud-w-fix-trade`, `-fix-ruler` | in z-all | - | merged |
| `claude/cloud-w-fix-forge` | `b1ee0f82` | - | READY, not in z-all. Lead: "X's is merged; keep only what X's lacks". Checked: X's fix (`a4d441fb3`) is the smithy **shift** (`valley_activity_stations.gd`, `valley_skill_lessons.gd`); W's is the **craft station** (`station_craft.gd`, `valley_craft_stations.gd`: worth vs materials, buyer day purse, making takes hours, no stock sold past the cap). They share no file and X's has none of W's, so keep W's whole |

### What is proved (command: `XDG_DATA_HOME="$(mktemp -d)" $GODOT --headless --path game --script res://<test>`)
- `tests/w_ledger/test_w_ledger_goods.gd` 21/21 on `3d3402d7` (ItemLedger goods API: honest before stolen, oldest first; chest goods weigh nothing; a move is not a copy; the stolen mark, fresh_tick and chest goods survive save and the canonical JSON; old rows save their old bytes; planted: a chest with a negative stack is refused).
- `tests/w_travel/test_w_travel_live.gd` 22/22 on `ea8e92d7` (was 12/18 on z-all). T4: the director did choose (refugees, highwaymen), but `last_trip` was copied before its `stage` was set (same fix as `cloud-w-looks` `fb9c58bb`). T5: Esc out of the open card; the letter is cashed where a branch stands. Settled without Y.
- Chest (`tests/w_ledger/test_w_ledger_chest.gd`) 10/10 on its branch: house bought by E and card; grain, money and an item into the chest; sleep; F5/F9; taken out; old `stash` migrates once. Planted (routing off): 2/10, grain duplicated. Neighbours green: released_formats, m_valley_homes_rules, m7 progression/screens, craft_property_faction_e2e, life_property 15/15.
- Barter (`tests/w_ledger/test_w_ledger_barter.gd`) 17/17 on `dce3712c` + base merge: prehistoric New Journey; start pack in the ledger; barter at the ring by E and card; I shows it; F5/F9; trade back; an old schema-1 PLYR `theme_sites` migrates once. Fractions of a unit stay in ThemeSitesLedger `fraction` (ledger holds whole units). Planted (routing reverted): 11 gates fail, then a SCRIPT ERROR in B7 and a timeout (B7 reads `plant["fraction"]` without a guard). b5_second_theme 24/24, released_formats 38/38.
- Land (`tests/w_ledger/test_w_ledger_land.gd`) 21/21: rod bought (ledger item `kit.fishing_rod`), catch as `meat_fish` stacks with `fresh_tick`, salting, spoilage over two nights, F5/F9, sale, old-shape save migrates tools and creel once. Planted: 18/21 (L1, L2, L4). n_land_e2e 45/45 (was 44/45), n_land_unit 17/17, ws5c_one_purse, ws5b_market_price, m11_livelihoods 26/26.
- Herbs (`tests/w_ledger/test_w_ledger_herbs.gd`) 27/27: herb beds by E, forage picks into the ledger (src `w_gather`), the bench brews from the ledger (2 herbs leave it), F5/F9, old gather records migrate once (each save carries them twice: GATH and the valley chunk; only the first copy moves). Planted (routing reverted): 19/27. craft_live 39/39, fix_forge_live 5/5, causal_ripples 93/93, production_slice_models 9/9, wave9_wilderness 38/38.
- Law (`tests/w_ledger/test_w_ledger_law.gd`) 14/14: steal at a stall by player input -> ledger stack `stall_wares` with the stolen mark; the honest stall refuses it; F5/F9 keep the mark; the watch holds it in `sentence.held_goods` and gives it back; an old `items_by_slot` migrates; laundering clears the mark; the fence buys after dark. m7_craft_crime 34/34, m7_screens 28/28.
- Luxury (`tests/w_travel/test_w_fix_luxury_live.gd`) 8/8 on `2285fb7d`: QA's trader route, 3 days Belorgard <-> Wilimere, nets +202/+112/+82 (mean 132, ~1.8x an honest day of 75). Planted (base code and data, test kept): 2/8, nets +562/+535/+333 as QA measured.
- data_tools 76/76, input_lint 0, theme_lint 0/0, save_audit OK on every part's branch (each subagent ran them).

### What is NOT proved
- None of law, barter, land, herbs is merged into `cloud-w-ledger`; nothing was gated on a merge of all five. Expect conflicts in `tools/ci/run_godot_headless_ci.ps1` (one row each), `docs/SAVES.md` (rows), `game/scenes/valley/valley_purse.gd` (chest: `bind_ledger`; land: `_ledger_goods`/`_set_ledger_goods` now count all honest stacks of a good, any freshness), `game/scenes/valley/valley_session.gd` (law: one line in `ensure_hub_models`; herbs: `perform_gather_action`, `migrate_gather_flora`; luxury: `plan_settlement_travel`), `valley_land.gd` (land and luxury both edit it, different functions).
- Law: the planted fault. A revert of `lift_goods` alone still passes, because the old-store sweep moves the ware into the ledger first. The fault to plant: in `valley_law.gd`, make `lift_goods` write the old `underworld.items_by_slot` AND make `_adopt_old_goods` a no-op; WL3-WL6 should fail.
- Law neighbours: `test_life_law` fails LW1/LW2 and `test_fix_crime` CR10 fails, both because their rest at the Flagon does not answer the inn's question (lane N time). The law branch fixes `test_life_law`'s rest; LW3-LW19 were not rerun. `test_fix_crime`'s rest is not fixed.
- Land: `test_n_weave_e2e` 44/48 ("not offered: till", FIELD, SHOP grain, REMARK) and `test_ws7_economy` 56/57 ("CARAV raid bounty") red on the land branch; not compared with the base (the runs were cut off). Suspected unrelated (the purse after the building purchase), not shown.
- Barter: `6228c9e7` (one test line) and b5 after the merge were not rerun.
- Herbs: test_config_live_wave6_reach, wave12_rng_salts, test_grounded_props not run.
- The one player's proof the order asks for (buy, gather, fish, steal, put away, sleep, save, load, sell, in one journey) is not written: each part proves its own piece.
- `test_save_released_formats` on the merge of all parts: not run (each branch alone: green).
- On the merged `cloud-w-ledger` `9cb2fd79`: `test_w_ledger_goods` 21/21 and `test_w_ledger_chest` 10/10, 0 SCRIPT ERROR (run after the merge). Nothing else rerun on that sha.

### Known faults and suspicions
- herbalism_sim keeps its own satchel count (`fresh_herbs`/`dried_herbs`) next to the ledger rows: a second count in the botany lane's store (not routed).
- Mined ore and hunted game still go to the gather sim and the purse through causal ripples (not in OWNERS' list).
- Hunted meat or eggs that join a `meat_fish|fresh|common` stack take the fish's age (the key has no src).
- The K-ledger page's "salt_catch" button salts the sim's creel, which is now always empty in the valley; "cast_line" casts into the sim and is swept into the ledger within 0.5 s.
- The chest card has no button for unique items (API `stash_put_item`/`stash_take_item` only).
- Barter and stalls take stolen stacks of the same id (honest first); whether a barter keeper refuses stolen goods is not decided.
- Law: old CRIM pages loaded through `JSON.parse_string` fail `CcSession.from_save_dict` (ints become floats); WL8 loads the page as a dictionary.

### Next steps, in order (each with "done when")
1. Merge law, barter, land, herbs into `claude/cloud-w-ledger`, then `claude/cloud-z-step34` (`42ccc890`, Z's candidate, per INBOX 13:00 ET). Done when all six ledger tests, `test_save_released_formats`, `test_w_travel_live`, `test_w_craft_live`, `test_w_fix_forge_live`, `test_n_land_e2e`, `test_b5_second_theme_journey` pass on that one sha, 0 SCRIPT ERROR, data_tools/lints green.
2. Law planted fault (above). Done when WL3-WL6 fail with it and pass without.
3. The one player's journey test (buy, gather, fish, steal, put away, sleep, save, load, sell): `tests/w_ledger/test_w_ledger_journey.gd`, from the parts' drivers. Done when it passes and a revert of any one part fails it.
4. Mark `cloud-w-ledger` READY in this file's table.
5. Luxury: merge with `cloud-z-step34`, rerun it with its neighbours, mark READY.
6. Then AUDIT_2 per INBOX 09:55/13:00 ET: items 3, 5, 7, 9, 4, 6 (not begun). Read by the brackets: a decree's card carries its price and the decrees page is paced (first hour); the Flagon kitchen takes its time like the forge (and says "again after dawn"); W's words (road party "No sign now of ..." for parties never met; muster/sellswords prompts that lag and print "[@interact]"). War is U's.

### Decisions and why
- Goods are ItemLedger commodity stacks keyed `id|freshness|quality[|stolen]`, with optional `stolen`, `fresh_tick`, `src` saved only when present, so old ledgers save the same bytes. Chest goods live in the AWAY container's `goods`, so they weigh nothing.
- The lease stays in `valley_land`: it is a right, not a thing carried. Homestead materials stay with the site (their card already shows them).
- The surfaces market goods and the ledger stay mirrored by ValleyPurse (existing one-purse pattern), not merged.
- Luxury: a dearth when the player buys (negative glut, same save field), a thin luxury market (12%/unit sold, 15%/unit bought, caps 60%), the waystone's "here" = the stall's glutted price and "there" = that town's board with the glut the player left there, cargo worth adds road risk (shown on the trip line), bandits take a quarter of cargo goods with the toll or when fled. All in data (`data/ai/land.json` market, `data/travel/road_travel_live.json` cargo_risk, bandits.cargo_share_bp).

### Agreements with other sessions
- Y: none needed for the travel test (the director was right; the fault was W's `last_trip`).
- Z: take `claude/cloud-w-fix-forge` whole (see the table); take `fb9c58bb` (or `cloud-w-looks`) for the travel test.

### Traps of the toolchain
- The container has 15 GB: more than about 3 Godot valley runs at once gets one killed for memory. This session ran every Godot through a `flock` on one lock file; put the `timeout` inside the lock, not around it, or the wait counts against the run.
- A background shell command stops at 30 min unless its timeout is raised (up to 2 h): a planted-fault run that swaps files must restore them in a step that runs even if the run is killed.
- `ItemLedger` slot dicts must round-trip through the save's canonical JSON (`save_json`/`load_json`), not `JSON.stringify`: plain JSON turns the i64 ids into floats ("corrupted person_id").
- `cloud_linux_toolchain.sh` takes about 25 min cold (godot-cpp, three extensions, import); per extra worktree it is a few minutes. `--import` leaves ~800 untracked .uid/.import files: never commit them.

### Open INBOX items not begun
AUDIT_2 items 3, 5, 7, 9, 4, 6 (09:55 ET, as listed in step 6).

## Now
(older) **New session started** 2026-12-22 18:10 UTC (the new session of INBOX_W 13:00 ET). Note: `-ledger-law`, `-fix-luxury` and this
file were still being pushed at 18:06-18:07 UTC, so the session before may still be running. If you are it: please write here
what you hold and stop at a pushed state. Until I know, I work on `claude/cloud-w-next-*` branches, on top of yours, and push to none of yours.

Updated 2026-12-22 19:05 UTC (see the Handoff above). Working on INBOX_W 09:15 ET: one ledger for every thing owned, `claude/cloud-w-ledger` from
`claude/cloud-z-all` `8ad22a4b` with `claude/cloud-w-fix-forge` merged (not yet in z-all; conflict in `qa_play_common.gd` kept z-all's side).

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| ledger core: ItemLedger goods (stolen mark, chest goods, fresh_tick; saved only when used) | `claude/cloud-w-ledger` | `9cb2fd79` (core + travel + chest) | WIP | `test_w_ledger_goods` 21/21 (registered; planted: a chest with a negative stack refused) | - |
| travel test on z-all (T4/T5 question) | `claude/cloud-w-ledger` | `ea8e92d7` | fixed, for Z | `test_w_travel_live` 22/22 (was 12/18). Not Y's: the director chose refugees and highwaymen (legs 4, 7); `last_trip` was copied before its stage was set (same fix as `cloud-w-looks` `fb9c58bb`, not in z-all); T5: Esc out of the open card, letter cashed where a branch stands | - |
| X law pack goods / fence (stolen mark) | `claude/cloud-w-ledger-law` | `ae308837` | WIP (planted fault not proved; see Handoff) | `test_w_ledger_law` 14/14 | - |
| X house chest -> AWAY container | `claude/cloud-w-ledger-chest` | `9cb2fd79` | done on its branch (merges into `cloud-w-ledger` next) | `test_w_ledger_chest` 10/10 (buy the house by E and card, put grain/money/an item in the chest, sleep, F5/F9, take out; old-shape stash migrates once); planted (routing off) 2/10, grain duplicated; released_formats, homes_rules, m7 progression/screens, craft_property_faction_e2e, life_property 15/15 green; data_tools 76/76; lints 0. Not done: no card button for unique items yet (API only) | the house card's chest rows |
| AUDIT_2 #3 luxury run bounded | `claude/cloud-w-fix-luxury` | `2285fb7d` | WIP (neighbours running) | `test_w_fix_luxury_live` 8/8: QA's trader route by clicks and keys, 3 days Belorgard <-> Wilimere: nets +202/+112/+82 (mean 132, ~1.8x an honest day of 75); buys 74, 86, 97 (dearth), sells 182, 153, 124 (thin luxury market); waystone "here" = the stall's glutted price; cargo shows on the trip line and adds to its risk; F5/F9 keep the dearth. Planted (base code+data): 2/8, nets 562/535/333 as QA measured | the waystone card with a laden pack: "Your goods for sale (N cp) draw eyes on the road"; the bandits' card with cargo ("a quarter of your goods ... goes with the toll") |
| T theme barter goods | `claude/cloud-w-ledger-barter` | `6228c9e7` | done on its branch | `test_w_ledger_barter` 17/17, planted 11 fail | - |
| N creel, rod/tools, lease; site materials on the site card | `claude/cloud-w-ledger-land` | `28f93577` | done on its branch (2 neighbours red, not compared) | `test_w_ledger_land` 21/21, planted 18/21 | - |
| W gathered herbs | `claude/cloud-w-ledger-herbs` | `327c68cd` | done on its branch | `test_w_ledger_herbs` 27/27, planted 19/27 | - |

Audit repairs (earlier today):

| Repair | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| item 5: the merchant has something to trade | `claude/cloud-w-fix-trade` | `bec11dfe` | **READY** (merged with `cloud-z-all` `4cdf9647`) | on this head: `test_w_fix_trade_live` 9/9 (New Journey by clicks, keys by Input, card clicks: start goods; stall card with its line and sell rows; three cloth sold at the card's price and the board's cloth 93 -> 90 -> 87 -> 84; a buy; stalls kept 4/3/4 of 5 at 08:00/12:00/15:00; the waystone's price word "meat & fish fetches 48 cp a unit (here 19)"; sold at Zanigard for exactly 48 after buying at 25; F5/F9). Planted fault (the base's code and data): 7 of 9 fail, stalls 2/0/0. Neighbours: stall_manned 8/8, m_deeds_live 28/28, ws5c_one_purse 22/22, resident_schedules 13/13, b5_second_theme 24/24, ws3_valley_talk 11/11; data_tools 76/76; overhaul_checks OK; input_lint 0; save_audit OK; theme_lint 0/0 (12978); fork_drift fresh; ai_schedules check/tests green; 0 SCRIPT ERROR. Pre-existing reds listed in the log | a stall card at 10:00 (Dain's, the market cross's west stall): its line, sell rows, "Deals in ..."; the waystone card's trip hints with "Word from there"; Maelis behind her counter at noon |
| item 6: a ruler can rule (+ QA round 2: declared war, war lockout, band lost on a failed F9) | `claude/cloud-w-fix-ruler` | `ad1496aa` | **READY** (merged with `cloud-z-all` `4cdf9647`, which now has the DIRV fix; the earlier cherry-pick `b9fd95f8` merged clean). **chronicle/ changed: the PC rebuilds the DLLs** (goldens 6/6 unchanged) | on the merge: `test_w_fix_ruler_live` 16/16; lord 20/20, court 22/22, war band 29/29, sellsword+muster 34/34, m_warband 40/40, m_battle 29/29, ruler_save 7/7, directive_desk_live 22/22, plot_live 34/34, ruler_war 9/9; data_tools 76/76; overhaul_checks OK; input_lint 0; save_audit OK; theme_lint 0/0 (12978 = baseline); fork_drift fresh; goldens 6/6; 0 SCRIPT ERROR. Planted faults: whole fix reverted 12 fail; plots branch off: R3 fails; war levy off: R6 fails | 18:05 the map table's decree page after Raise the taxes (others open, "Price:" hints) and after Declare war (Muster, Seek peace open); the Plots page as ruler; the Hall card ("Councillor"); O, the Treasury & Council badge; the muster card's "March with the levy" and "Pay the band's wages ahead"; the levy on the green with the tax notice |
| round 2 #5: the forge always lost and its card lied | `claude/cloud-w-fix-forge` | `b1ee0f82` | **READY** (merged with `cloud-z-all` `4cdf9647`) | on the merge: `test_w_fix_forge_live` 5/5, `test_w_craft_live` 39/39 (one gate updated: the keeper's day-cap refusal); data_tools 76/76; overhaul_checks OK; input_lint 0; save_audit OK; theme_lint 0/0; fork_drift fresh. Planted fault (base craft code): F1-F4 fail exactly as QA found (cost "40" for a 173 lot, sold 72, no time, stock on sale) | the forge card after a knife at 09:00: "worth about N copper (the materials cost M). It took 2 hours."; the buy row off with "The Smith takes no more of your work today" |

Earlier parts (all merged by Z into `claude/cloud-z-all`):

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| reach index | reach index | `claude/cloud-w-reach` | `a405f1ac` | done: `docs/cloud/w/REACH.md` verdicts per item; part pages `docs/cloud/w/reach/{war,travel,craft}.md` on the part branches | - | - |
| war (items 1, 2: war band, simulated-war battles, sieges) | `claude/cloud-w-war` | `ea17f17a` | **READY** (round 2 added: a sellsword company hired at a camp ~12 m from the training yard by `interact` with the captain, contract 3 or 7 days, advance + daily wage, its swords join the band under the cap, breach -> Betray deed and 10-day refusal, unpaid -> debt, saved in `valley_warband`; a muster field banner 48-72 m from the board while the realm's host is out, March with the levy offered there, a levy line of 4-12 bodies, the march choice now survives a load). Round 1: daily wages out of the one purse (unpaid -> morale falls, desertion after 3 days; pay at the muster card); a Chronicle battle the player marches into is capped by standing (`WarTip`: player-caused enemy losses count up to min(0.4, 0.1 x standing) of the slice; over-cap wins go back undecided); a besieged town reached by atlas shows a camp (tents, palisade, trebuchet, ram, banner, breach rubble), dear food, thin stock, a shut stall from day 3, and four answers at the siege banner (defend, attack, sneak, bargain), saved. Tunables in data + host overrides (`player.warband_wage_mult`, `player.war_tip_mult`); no knob added (324). No chronicle change. Small edits: living_valley.gd 1 line, valley_session.gd 3, valley_surfaces.gd market closed reason, valley_economy_binding.gd 1. | `test_sellsword_muster_journey` 34/34 (5 planted faults caught), `test_war_band_journey` 29/29 and `test_walked_siege_journey` 18/18 from New Journey (rerun by lead: same); planted faults caught (wages off 7 fails, cap off 1, shortage off 2); `test_m_warband_live` 40/40, `test_m_battle_live` 29/29 (expectation follows the cap, commented); data_tools 70/70; overhaul_checks 69; lints 0; 0 SCRIPT ERROR; full profile not run | `docs/cloud/w/reach/war.md` Photograph: seed 3 A Land at War, atlas to Ulobrook day 0, banner ~44 m east of the board at 10:00 and 18:00 (camp, rubble), siege card and shut market day 3; muster card wages/owed/pay; seed 7 March with the levy battle and its cap line; seed 7 sellsword camp at yard centre + (-9, 0, 7.5) 10:00 and its contract card; seed 7 ~day 82 muster banner at (51.8, -67.8) before and after marching (levy line). Camp shapes are placeholders (llvmpipe / NOT GPU-verified) |
| travel + lord (items 3, 4) | `claude/cloud-w-travel` | `cd4af806` | item 3 **READY**: wayfarers' waystone card lists places (km, hours, road risk); the trip runs the living clock, then a road encounter stands on the road (robbers, caravan to escort or raid with Chronicle deeds and recorded prices, the road watch, pilgrims, broken cart); News on Arrival card; counting house table in the market (deposit, withdraw, letter of credit, loan, repay; default -> bounty + fine); ferry at the fishing jetty (fare, half the hours, shut at night and in storms). Item 4 **READY**: decrees live (tax notice + stall prices +15% + grumbling, lifted when the decree runs out; levy men on the green; wall scaffold, then wall and tower after 3 days); a court bench by the assize waystone for a seated judge (2 cases a day, 6 a week, verdicts acquit/fine/stocks/gaol/pardon for a price as deeds, kin and plaintiff opinions move, stocks on the green with a figure, notice board, fines capped 60 cp, `politics.law_harshness` scales, saved CRIM `valley_court`). No chronicle change. Small hooks in living_valley.gd, valley_pillar_hub.gd, valley_session.gd; 5 props in aip_stations.py | `test_w_travel_live` 22/22 (planted fault: interact hook removed -> 10 gates fail), `test_w_lord_live` 20/20 and `test_w_court_live` 22/22 (planted faults: 6 and 3 gates fail); data_tools 70/70; overhaul_checks OK; lints 0 | `docs/cloud/w/reach/travel.md` section 4: waystone card; arrival at Wilimere's stone and the news card; road party (robbers, wagon, cart wreck); counting house ~(10, -31); ferry landing ~(-60, 23) by day and 21:00; tax notice ~(-16, -33); levy on the green; wall scaffold ~(-42, -48) and the wall and tower after 3 nights; court bench ~(13.4, -8.3) seed 11 old_empire 10:00 with its case card; stocks ~(-11.1, 12.8) with a prisoner (pose is a lowered standing figure, not a kneel) |
| **all W merged** | `claude/cloud-w-all` | `f67bb9e1` | **READY**: war (rounds 1-2) + travel (rounds 1-2, court) + craft (with page-sale bound) + REACH, merged with `claude/overhaul-integration` `0977ea4b`. Z took `54c946d8`; the commits after it are for Z: `782832a5`/`33487875` integration merges, travel round 2 (`6084c469`: road parties with bodies, a standing party restored on load, the raid's price on the arrival card, region-on fixes), war round 2 (`ea17f17a`), `cd4af806` lord test rests (an inn rest is 8 h since the clock fix), `f67bb9e1` three W tests read money as the card shows it (ui-review's "coin") | on this head: craft 39/39, siege 18/18, war band 29/29, sellsword+muster 34/34, travel 22/22, road 14/14, lord 20/20, court 22/22, m_warband_live 40/40, m_battle_live 29/29, ws7_economy 57/57, grounded_props 62/62, prop_collision 39/39, waystone_stones 37/37, ws5b_people_save 17/17, extended_wiring_save 20/20, router_purse 13/13; data_tools 70/70; overhaul_checks OK; save_audit OK; input_lint 0; theme_lint 0 T01/T02 (12982 = baseline); fork_drift fresh; 0 SCRIPT ERROR. Full headless CI profile not run | merged photograph list: the three reach pages' section 4 |
| looks + fit on Z | `claude/cloud-w-looks` | `cc0718c5` | **READY** (for Z: take this branch, it is `claude/cloud-z-all` + `claude/cloud-w-all` + the fixes). Fit: `1d8da989` resolves the W-on-Z conflicts; `fb9c58bb` fixes a real bug (`last_trip` was copied before the staged scene's name was set) and moves the travel tests onto the director's choice (read-only prediction; Wilimere has no counting house in the merged world, so the letter is cashed at Uloholt). Looks (owner's creative-liberty note): siege camp with shaped sagging tent canvas, guy lines, pointed palisade, a trebuchet that throws every 48 s, a ram under laced hides, a cook-fire light and smoke, banners in wind (`valley_cloth.gdshader`, one shared mesh), varied breach rubble; the yard kitchen is a stone hearth with fire, crane and pot; the bench has a copper still at 1/32 m cells with furnace glow and steam; a real kneel at the stocks; road folk at their own tasks with breathing and head turns. Cost: camp 8 draw calls (was ~40), 292k vertices, 270 ms one-off build, 2.3 us/frame animated, asleep beyond 140 m; kitchen, bench, rubble 1 draw call each. New pipeline bits: `AiVoxelModels.cell_m` (finer cells) and `rests_on` in the props checker (`game/ai/models/ai_voxel_models.gd`, `tools/ai_props`) | `test_w_looks` 24/24 (planted faults); travel 22/22, road 16/16, craft, lord, court, war band 29/29, siege, sellsword+muster 34/34 (one earlier run failed a MUSTER check once; the lead's 3 reruns passed: likely flaky, not proven); grounded_props and prop_collision 0 fails; ai_props 387 passed, 136 models 0 errors; data_tools 76/76; overhaul_checks OK; input_lint 0; save_audit OK; theme_lint 0/0 (12970); config_reach 0 errors; fork_drift fresh; player-singleton lint 0 hits (319 files). Full CI profile not run. No chronicle change. llvmpipe / NOT GPU-verified: nothing rendered | `docs/cloud/w/LOOKS.md`: 10 shots (camp by day, the throw, banners wind and calm, camp at night, breach rubble, sellswords' camp, yard kitchen, the still, the stocks, road parties). If 292k vertices is heavy, a coarser far camp is the next step |
| craft (item 5) | `claude/cloud-w-craft` | `2cc3c37d` | **READY**: forge (smithy yard), yard kitchen and wise-woman's bench in Belorgard by `interact`; simple/standard/deep (knob `crafting.complexity`, simple when unset); materials from the purse and gathered goods, quality and material change worth; bounded sale (fair worth x town price 0.6-1.6 x glut >= 0.4, 3 sales/day/buyer, buyer purse); saved (`valley_craft`, SAVES row). No chronicle change. | `test_w_craft_live` 39/39 (from New Journey, player input only, planted fault caught; rerun by lead 38/38); data_tools 70/70; overhaul_checks 69/69; lints 0; neighbours green. Pre-existing on base, not from W: `test_waystone_stones` 35/37 (grand_guild_post), `test_prop_collision` WALK 2 | `docs/cloud/w/reach/craft.md` section 4: forge card at (23.2, 13.6) 18:30 vs farrier card 2.6 m away; deep card temperature line and swing bar at 1080p and 2560x1080; yard kitchen 09:00; bench 09:00 and 21:00; town board after two sales. Kitchen and bench are furniture assemblies: a hearth and a still model are owed |

## Log

### 2026-12-22 19:25 UTC (new session)
- **Merged**: all five ledger parts, fix-luxury and fix-forge on `cloud-z-step34` `42ccc890`. On the merge: law 14/14, land 21/21, herbs 27/27,
  barter exit 0, chest 10/10, released_formats 50/50, travel_live 22/22, craft_live 39/39 (0 SCRIPT ERROR).
- **The one player's proof**: `tests/w_ledger/test_w_one_ledger_journey.gd` 10/10: buy, steal, pick herbs, fish, buy a house, one of each kind into its
  chest by the card, a night, F5/F9, out again, sell. Money and house by the player's own purse.
- **Law's planted fault proved** (lift_goods writes the old store, the sweep off): 6/14 (WL3-5, 8-12 fail).
- The chest's card now takes herbs, barter goods, stolen wares and single items (it had rows for the eight market goods only), seven to a page.
- Herbs brewed at the bench or put away leave the glade's satchel too (they could be brewed twice). Bought meat no longer takes the age of the
  fish beside it: dated and undated goods keep stacks of their own. `test_w_ledger_goods` 26/26.
- **AUDIT_2 5** decree cards say the price in numbers (walls 1000, muster "N coin now (M men at 2 a man)", the tax's old and new rate); the test
  issues each and compares the treasury. **For U**: `directive_desk.gd` changed only in `options()`'s hint line and a new `price_text`; your
  `cloud-u-war` merges with one conflict, in `data/packs/registries.json` (keep both entries).
- **AUDIT_2 4** the "3.5 h" that took 2: the trip counted from the Chronicle's last whole hour. It counts from the visible minute now
  (`ValleyOrientation.pass_minutes`), and the waystone names the hour of arrival and says when the stalls are shut then. 6 of 6 trips right.
  **For Z**: your `fix-audit2` lists trips; this is `ValleyRoadTravel._advance_clock` and `waystone_card`.
- **AUDIT_2 6** stalls and the forge go on: a levied keeper's shut stall says who marches; while the smith marches his journeyman buys from
  half a purse. `test_w_fix_ruler_live` 18/18.
- **AUDIT_2 7** a road party's "No sign now of ..." only for one the player spoke to (it was within 35 m).
- **AUDIT_2 9** the Flagon's kitchen takes its hour (W's forge fix carries it): `test_w_fix_forge_live` 6/6. `[@interact]` raw in prompts: QA read the
  prompt's source; the HUD draws the key (`valley_hud._apply_prompt`). No change.
- The luxury keeper leaves the stall before noon: with trips at their true length, who sets out from Belorgard at eight finds no luxury in
  Wilimere that day. The bound's test now starts each day at dawn, as QA did; luxury's steps are a little steeper (15% a unit sold, 18% bought).
- **20:35 UTC**: 21 suites on `85ed240b`: 19 green (travel 22/22, luxury 9/9 nets 241/63/57, trade 9/9, lord 20/20, z_belorgard_fit 9/9, life_property
  15/15, wild journey 22/22, n_land_e2e 45/45, n_weave 51/51, b5, one_purse, craft 39/39, all six ledger parts and the journey, released_formats 50/50).
  Two were red once: `test_life_law` 20/22 (LW10's planted purse was not short, mended in the test; LW21 a night refused, not seen again) then 22/22
  twice; `test_fix_crime` 12/13 (CR1: a bystander stood near) then 13/13 twice. The base passes both in one run each.
- Planted faults caught: a decree's price halved (desk test), the kitchen's hour off (F5), the levy's absences unseen (R7, both), a move that drops
  the stolen mark (journey J6, J8). The trip clock put back as it was: L8 fails ("3.5 h" took 176 minutes).
- **For Z and the lead**: two of about forty Godot runs died with signal 11 on the engine's sound thread, both at the same address. It fits the
  mixer fault `claude/fix-audio-bus` cures (`set_bus_send`, `add_bus` without a lock); the same calls stand in `cloud-z-step34`. Nothing of W's is
  in the trace. I did not take that branch in: it comes with 570 other files.
- Compared with the base: `test_n_weave_e2e` 51/51 on both (the land part's 44/48 is gone); `test_ws7_economy` 56/57 on the base too (Z has fixed it).

### 2026-12-22 19:05 UTC
HANDOFF DONE (section at the top). This session saw the 10:40 ET handoff order only at 18:06 UTC (with the 13:00 ET
note), stopped its subagents, merged the finished chest part into `claude/cloud-w-ledger` (`9cb2fd79`) and is ending.

### 2026-12-22 15:40 UTC
INBOX_W 09:55 ET read (AUDIT_2). Order kept: the ledger first. Then, as I read the lead's numbers against AUDIT_2's
top ten (the numbers do not match one-to-one, so by the words in brackets): bound the luxury run (a glut at the source and a
road risk the trader can see, ~2x honest work); a decree's card carries its price and the decrees page is paced (first hour);
the Flagon kitchen takes its time like the forge; W's words (road party "No sign now" for parties never met; muster and
sellswords prompts that lag and print "[@interact]"); then crime/war leftovers only where W holds the code. Item 1 (war)
is U's; I answer U's questions on muster and siege. Forge: `b1ee0f82` is merged under `claude/cloud-w-ledger`; I will
compare it with X's forge in `cloud-z-all` and keep only what X's lacks (W's station: worth vs materials, the buyer's day
purse), as a small commit, or drop it, and say which here.

### 2026-12-22 15:30 UTC
- `test_w_travel_live` 22/22 on `claude/cloud-w-ledger` (`ea8e92d7`). The `encounters` question is settled without Y: with
  the wizard's rate 3.0 the chance is 0.27 a leg and the director did choose (refugees on leg 4, highwaymen on leg 7); the
  road staged them, but `ValleyRoadTravel.last_trip` was copied before `stage` was set, so the test read none. The fix is
  `fb9c58bb` of `cloud-w-looks` (not in `cloud-z-all`): Z, either take `cloud-w-looks` or these two commits. T5 was the
  open waystone card; the test now leaves it with Esc as a player does.
- Memory: the container (15 GB) killed a Godot run with six at once; Godot runs now take turns through a lock.

### 2026-12-22 14:40 UTC
INBOX_W read (09:15 ET order: the ledger). `claude/cloud-w-ledger` started; ItemLedger gains a goods API every lane can use
(`add_goods`/`take_goods`/`move_goods`/`goods_count`, a `stolen` mark, goods in an AWAY container weigh nothing). Five stores are
being routed in parallel on `claude/cloud-w-ledger-{law,chest,barter,land,herbs}`; then one player's proof (buy, gather, fish,
steal, put away, sleep, save, load, sell) and the released-saves suite on the merge. The `encounters` question of
`test_w_travel_live` T4/T5 with Y: not started.

### 2026-12-22 12:45 UTC
`test_w_travel_live` 12/18 on `cloud-z-all` `4cdf9647` (the same 6 failures with and without W's repairs), traced:
- T5 (counting house, 5 gates): when the test stands at the counting house the waystone's card is still open
  (`_is_any_modal_open()` true, the card's ids are the waystone's trips), so E is taken by the open card; pick and prompt are
  right ("[E] Step up to the counting house"). A player does not meet this: from New Journey by clicks, waystone -> trip ->
  the road's card ("Men on the road": pay / fight / flee) -> one Esc leaves no card open. So it is the test's flow on the
  merged tree (it closes the road card by `rt.close_card()`, not by Esc), not a game break.
- T4 (road met in 11 legs): in the test's journey (watch world, preset old_empire, seed 11, `travel.encounter_rate` 3.0 set on
  the wizard) every leg's trip has `encounter` "none", while the A Merchant's Life journey meets bandits on its first trip with
  the default rate. Either the roll or the wild director (cloud Y, `WildEncounters.travel_encounter`) answers none for that
  world; not traced further. Z's `ec249467` already moved the test onto the director. For Z/Y: the test needs the director's
  view of that world, or a world where it picks a kind with a road scene.
Nothing else open in W. Stopping here: the three repairs are READY; nothing new started (AUDIT1_ORDERS: repair before breadth).

### 2026-12-22 12:30 UTC
Trade READY at `bec11dfe` (table). All three audit repairs of W are READY for Z: `claude/cloud-w-fix-trade` `bec11dfe`,
`claude/cloud-w-fix-ruler` `ad1496aa` (chronicle changed: DLL rebuild), `claude/cloud-w-fix-forge` `b1ee0f82`. They touch some
of the same files only in `tools/ci/run_godot_headless_ci.ps1` (one row each) and `game/tests/qa/qa_play_common.gd` (the same copy
of QA's driver in all three). Small edits outside W, all function-scoped: `game/people/valley_people.gd` (stall_keeper_near),
`game/scenes/valley/living_valley.gd` (2 lines, the stall's keeper reach), `game/scenes/valley/n/valley_land.gd` and
`valley_land_save.gd` (glut goods, per-town glut), `data/ai/belorgard_residents.json` (one zone_map row), plus the ruler's list
in the 10:30 entry. Looking next at W's own `test_w_travel_live` (red on `cloud-z-all` before these repairs).

### 2026-12-22 11:35 UTC
- Ruler and forge READY (table). Forge, since 10:30: the buyer's day purse follows what the trade's materials cost in the town
  (price_index; at seed 11's dear iron the smith now has ~940 a day, so fine silver work at 600 sells), and once the buyer takes
  no more work today (3 sales or its purse) the keeper sells no stock (`StationCraft.buyer_full`).
- Trade: the keeper search has its own reach (3.4 m; Maelis shifts 0.9 m behind her counter at noon); stalls kept 4/3/4 of 5 at
  08:00/12:00/15:00 on seed 11 (Harl is on the road 09:00-16:00 and Tessa checks a caravan 11:30-12:30, both by the spec).
  Neighbours on the merged tree: stall_manned 8/8, m_deeds_live 28/28, ws5c_one_purse 22/22, resident_schedules 13/13,
  b5_second_theme 24/24 (after keeping the grain row's card as it was), ws3_valley_talk 11/11, data_tools 76/76, lints 0,
  ai_schedules check and tests green (DAY.md/golden.json regenerated, CRLF kept).
- Pre-existing on `cloud-z-all` `4cdf9647`, not from these repairs (same failures on a tree without them):
  `test_n_land_e2e` 44/45 (MARKET "a second sale past the mark": glut 1050 under the 1200 mark after the hunt's hours);
  `test_w_travel_live` 12/18 (T4 no road encounter in 11 legs; T5 E at the counting house opens the waystone's card). The second
  is W's own test: looking at it next.

### 2026-12-22 10:30 UTC
- Item 6 (ruler), by a subagent on `claude/cloud-w-fix-ruler` `736b99fc`: cloud-z-all lacked the lead's DIRV fix, so `de96b0f6`
  was cherry-picked (`b9fd95f8`; a full merge of `claude/fix-directive-save` would have brought prod-perf and worldgen2 with 5
  conflicts). Chronicle (`players.cpp` directive_check): one decree of each kind per realm (one per town for walls and wars)
  instead of one decree at all; raising the taxes repeals a lowering and the reverse; a war decree raises the realm's host at
  once (plain levy, the treasury pays at most half); at war the ruler may still muster and seek peace. DIRV was already a list:
  no save format change; goldens 6/6 unchanged. GDScript: decree rows show their price, the map table lists every decree in force
  and reopens on its own page, prompt "Study the map table: the band, decrees and plots"; the ruler sits as Councillor at the
  hall (FactionLedger.seat_by_station), the Treasury & Council page shows the realm's treasury he commands; the plots page shows
  no plot against himself ("Plots against you"); a failed F9 no longer loses the war band (`WarBandSave.snapshot/restore` on
  every failure path of load_valley); departures are journalled; the muster card pays wages ahead (up to 7 days, new saved
  field `paid_ahead_cp`, SAVES row). Wages from the realm treasury would need a Chronicle debit op: not done.
  Gates: `test_w_fix_ruler_live` 16/16; W neighbours lord 20/20, court 22/22, war band 29/29, sellsword+muster 34/34, m_battle
  29/29, m_warband 40/40 alone (39/40 once beside another Godot: HIRE prompt, timing); ruler_save 7/7, directive_desk_live 22/22
  (updated to the per-kind rule), plot_live 34/34, ruler_war 9/9; chronicle directives/goldens/tax/plots/two_players/lint; lints 0;
  overhaul_checks OK. One engine crash (signal 11 from a thread) in a lord run beside another Godot; the rerun passed.
- Round 2 #5 (forge), `claude/cloud-w-fix-forge` `842fa29b`: a piece's worth is now measured against what its materials cost in
  the town (the price paid), not the realm's base price; the buyer pays that worth less glut; making takes its hours (forge 2,
  bench 1.5, kitchen 1; ValleyLand.pass_time); once the buyer takes no more work today (3 sales or its day purse) the keeper sells
  no more stock today. Measured at seed 11: a lot 173, knives of quality ~0.6 fetch 175 then 128 (glut), the smith's purse ends
  the day after two: about break-even for ordinary work, a gain only for good work.
- Item 5 (trade): `test_w_fix_trade_live` 8/9 on the last full run: start goods, stall card, selling moves the board (cloth 93 ->
  90 -> 87 -> 84), buying, the waystone's price word (meat & fish 48 at Zanigard, 19 here), the sale there at exactly 48 (bought
  at 25: a profit you could have learnt), save/load all pass. T5 (stalls kept by day) 4/2/4 of 5: at noon Harl is on the road with
  his cart and Tessa checks a caravan (both by the spec), and Maelis stood 0.9 m aside her spot, out of the 2.6 m keeper reach:
  the keeper search now has its own 3.4 m reach; rerunning. Harl (job "carter") never counted as a keeper: whoever stands behind
  the counter now keeps it.


### 2026-12-22 ~09:35 UTC (written as "~10:20" before; the real time was earlier)
New session (fresh container, toolchain rebuilding). INBOX_W read: AUDIT1_ORDERS gives W items 5 (trade) and 6 (ruler); both
started on their own branches from `claude/cloud-z-all` `7e1c3003`. Item 5 so far (`aff0adff`): stalls show a line of goods with
buy rows and buy anything in the pack (cloud F's `buy:`/`sell:` card shape), A Merchant's Life starts with cloth 6, iron 4,
luxury 2 (`start_goods` in experiences.json), merchants keep their stalls 07:30-18:00 (one zone_map row: NpcBrain's midday
market is their trading hours; QA found every stall unmanned at 15:00), ValleyLand's glut covers every good and is each town's
own (a price learnt for Zanigard is met there), the waystone card tells the price of your best good at each destination.
Small edits outside W: `valley_land.gd`/`valley_land_save.gd` (lane N: glut goods and per-town glut), `belorgard_residents.json`
(AI data, one zone_map row; DAY.md/golden.json regenerated).

### 2026-12-21 21:15 UTC
Started; no earlier STATUS_W. Linux toolchain (`tools/ci/cloud_linux_toolchain.sh`) building. Three parts run as parallel
subagents on their own worktrees; Godot runs on this 4-CPU container are capped at 2 at once. Nothing for the PC yet.

### 2026-12-21 ~22:00 UTC
Toolchain ready (Linux .so built, import OK, native smoke OK). War and craft parts pushing work in progress; not READY.
INBOX_W read at 21:15, 21:50 and 22:20: no new entries; `claude/overhaul-integration` has not moved.

### 2026-12-21 ~22:40 UTC
Craft READY at `651facb8` (contains `claude/overhaul-integration`; gates above). Still missing in craft: exotic forges (panel only,
need site tags), buyers are roles not residents, Chronicle prices do not move with sales (would need chronicle/), mining does not
feed the forge, the Crafting page's old `sell_crafted_item` stays unbounded (panel only). The lead confirmed the base's
`test_waystone_stones` 35/37 on untouched `trial-stage3`.

### 2026-12-21 ~23:00 UTC
War READY at `8f92d090` (lead fixed player pronouns to neutral in notes and the reach doc). Still missing in war: the siege
answers cannot lift or win the Chronicle's siege (no op; sieges belong to session R's `sys_politics.cpp`); the start town is
rarely besieged in 300-day soaks (3 worlds), so sieges are reached by travel; no muster-field prop for the realm's host;
`warband_battle.gd` and the mercenaries code are still not in the walked world. INBOX_W unchanged; integration not moved.

### 2026-12-21 ~23:30 UTC
Travel item 3 READY at `f3bdce72`; lord decrees live, courts running as a follow-up on the same branch. `claude/cloud-w-all`
merges the three parts and passes every W live test (numbers above). Seen on the travel run, not changed: a night at the Flagon
sometimes runs 32-38 hours (`sleep_until_morning` reads the sky's hour). INBOX_W unchanged; integration not moved.

### 2026-12-21 23:50 UTC
Clock note: the log headings after 21:15 were written ahead of the real clock; they are corrected above to their real
approximate times. Lord play READY at `778fb9fd` (court, finished wall, decree end). Merged into `claude/cloud-w-all`
`e877b01c` (conflicts only in `valley_session.gd` save registration, both kept, and the regenerated props file); gates on the
merge running. Pre-existing on the untouched base, confirmed by the lead: `test_ws5b_people_save` 16/17 ("BYTE-EXACT: the Crime
page"). Round 2 started: war (sellsword company hireable in the world; a muster field for the realm's host) and travel (bodies
for road parties, an encounter restored on load, region-on check). Courts still missing: residents commit no crimes of their
own, so the docket is the watch's charges; the royal assize and trial sims are not bound; gaol has no body; town mood needs a
Chronicle op (session R).

### 2026-12-22 00:30 UTC
Craft round 2 (lead): the Crafting page's `sell_crafted_item` now goes to the town's bounded craft buyer for the three crafts'
kinds (same band, glut, day cap, purse); planted fault (router change removed) fails the new gate with 4 page sales a day.
`test_w_craft_live` 39/39, `test_valley_router_purse_complete` 13/13, m7 craft e2e rc 0. On `claude/cloud-w-all` `e877b01c`
every W live test passed (craft 38/38, siege 18/18, war band 29/29, travel 22/22, m_warband_live 40/40, lord 20/20, court 22/22);
the run's last suites (grounded_props, ws7_economy, extended_wiring_save, data_tools_ci) were cut by a 30-minute runner
limit and will be rerun on the final merge. War and travel round 2 pushing WIP (`d124141b`, `5fc2ab7b`).
INBOX_W unchanged; integration not moved.

### 2026-12-22 ~01:00 UTC
INBOX_W 2026-12-21 evening read: later fixes go on top of `claude/cloud-w-all` as small commits noted here; nothing new starts
until `claude/cloud-z-all` exists. Travel round 2 told to finish its current item and wrap up. `claude/overhaul-integration`
`4f99e8ed` (now containing trial-stage3) merged into `claude/cloud-w-all` `782832a5` without conflicts, with war round 2
`ea17f17a` and the craft page-sale bound `2cc3c37d`; the full W run plus neighbours, data_tools and overhaul_checks is running
on it. Integration's clock fix `d7c60f68` (a midnight ran the Chronicle's day twice) matches what war and travel saw (an hour's
wait near midnight ran ~1500 minutes; inn nights of 32-38 hours); the war tests count days instead of assuming one.

### 2026-12-22 02:10 UTC
All five items have a live path from New Journey; `claude/cloud-w-all` `f67bb9e1` is READY with every W test green on a fresh merge
of integration `0977ea4b` (numbers in the table). Fixes on top of what Z took, as the inbox asked: the lord test's inn rests (the
clock fix made a rest 8 h, so 8 rests no longer covered 3 days of works) and three W gates that compared card text with "cp"
(ui-review now shows the money's name through PlainWords). With integration's fixes the base failures noted earlier are gone
(waystone_stones 37/37, prop_collision 39/39, people_save 17/17). Travel round 2 notes for the PC: raid odds now face the guards
standing with the cart (at most 3) and roll per meeting (balance change, please check); region on: `test_w_travel_live` 19/22,
the 3 fails are an arrival hold in far hamlets that never readies headless (needs a real run). INBOX_W night entry (creative
liberty) read: a looks pass over W's own props (siege camp, kitchen hearth, still, stocks, road parties) starts on
`claude/cloud-w-looks` based on `claude/cloud-z-all`.

### 2026-12-22 02:18 UTC
`claude/cloud-w-looks` started at `1d8da989` on `claude/cloud-z-all` (`80a2a866`+) with `claude/cloud-w-all` merged on top
(conflicts in `valley_road_travel.gd` and `docs/SAVES.md` resolved, both sides kept). On it `test_w_travel_road_live` is 15/17 and
`test_w_travel_live` 20/22: the tests read W's own encounter roll, and on Z's tree Y's director chooses; T5 (a letter of credit not
cashed, 540 -> 540) is being traced. Not READY.

### 2026-12-22 03:29 UTC
`claude/cloud-w-looks` READY at `cc0718c5` (gates above). The container restarted at about 03:05; nothing was lost (the WIP was
pushed). Side finding on the merged tree: caravans with empty cargo lists travel the roads, so an escort's market line has nothing
to name for them (not W's data). Every item of CLOUD_BRIEF_W has a live path from New Journey; what stays missing is listed per
part above and in `docs/cloud/w/reach/*.md`. Blocked for a written reason: lifting or winning the Chronicle's siege and moving a
town's mood from the court need Chronicle ops in `sys_politics.cpp`, owned by session R.
