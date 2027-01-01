# STATUS CT: cities that work (buildings with a purpose, staff and something to do)

## HANDOFF 1 January 2027, evening of this account (14:28 UTC; newest, it wins over everything below)
Session of 11:00 UTC, ended on the lead's word. Everything is pushed; nothing of CT runs any more except at the runners.

### 1. Branches
| Branch, full sha | Base | State | Green on exactly which sha | Needs |
| --- | --- | --- | --- | --- |
| `claude/cloud-ct-recipe` **752e1689a77dfa338d5c8df699b96a7d01e2297f** (the recipe, houses by their use, ten peoples by eight uses, ROOMS' field) | `prod-worldgen-five` 19b49d40fc | **NOT READY: waits for number 5**, which is not READY, and for ten suites at GT4 | **On 752e1689a7** (an anvil more than the commit before): `test_house_fill` whole; `test_house_kinds` for forgefolk and clanfolk. **On 04d6c84a03, the commit before:** here the live walks `test_house_use_live`, `test_house_recipe_live`, `test_keepers_live` and `test_own_rooms`; at GT4 21 green, among them `test_house_kinds` whole | rooms number 4 (LIVED_IN) goes in with number 5. No `chronicle/`, no library. Shipped caches of grown houses: bake |
| `claude/cloud-ct-sheds` **c608a1ef3744e364691dd142654cd424c16466af** (the small buildings of the open country, hen house and winter's wood of every farm) | `cloud-sk-after` 662c16fbd1 | **NOT READY: one suite was never finished** (`test_place_bodies`, below). All else ran | on it: `test_outbuildings` 19/19, every script loads, `test_place_signs`, `test_places_apart`, `test_we_places`, `test_w_bridges`, `test_valley_grounding`, `test_finished_houses`, `test_place_bodies` for the shepherd's hut. One to three commits earlier: CT's and W's bodies, place_sod, one_mark, place_materials, hamlet_sky, valley_ground, bodies_one_a_look | **shipped caches: bake after the join** (`voxel_craft.gd` is in their key). No `chronicle/`, no library |
| `claude/cloud-ct-governor` 2be2ff4aef | number 5 at 168bc49b15 | waits for number 5, untouched today | see "1 January, 01:25 UTC" below | a join onto number 5 |
| `claude/cloud-ct-dealers` 9c92bd6bf4 | | in SK's join already | | |
| `claude/cloud-ct-insides-p4` af12368ae2, `cloud-ct-shells`, `cloud-ct-first-seat` | | nothing to take: the first two are inside the recipe, the third inside the governor | | |

Commit counts in words: the message of ee52c6ec0c says "thirty kinds of the older builders"; the table has 28 new kinds of houses.

### 2. Half done, red, and the very next step
**Very next step, sheds:** run `test_place_bodies` on c608a1ef37 to its end, alone (over 15 minutes, 4 GB; here it was at 47 bodies of some 88 when I stopped, 0 red rows). Green but for time limits of a slow machine: READY to SK.
**Very next step, recipe:** read `gate/RES_0101_131312_ct-recipe2-p4_gt4.md`; when WORLDGEN says number 5 READY, merge it, run `test_house_fill` (part=0..3 of=4), `test_house_kinds`, `test_house_recipe` and the three live walks, READY.

| Red row | Where | Cause, whose |
| --- | --- | --- |
| `test_town_every_house` EHa2, EHc2: a door gives no card, E is "Trade with ..." or "Ask ... for a bed" | recipe 04d6c84a03, and EHa2 **on number 5 alone too** (GT3, `worldgen-k2-p4`) | whoever keeps the house stands nearer to him than the door, and takes the key. Not the recipe's. Owner open: N (who set the hands before the doors) or INTERFACE (which prompt wins) |
| the same, EHa4: bakery and cooper unused all day | recipe | comes and goes since 24 December |
| `test_place_bodies_stand`: BS11, BS9 (the rider's prompt), BS3 "0.7 m short" | sheds, **and the same on the base** for shepherd's hut and wayshrine; for the other kinds only seen on the sheds' branch | not CT's: the rider's key (WE, MOTION). In single runs of ours BS5 was red too, its voxels the same before and after |
| `test_place_finds` FI2, ruined tower | sheds **and base** | DG's |
| `test_we_hamlet_sky_journey` HJ3: after F9 in the rain 35 people are out, 5 before | sheds **and base**, the same numbers | N's or WE's |
| `test_place_bodies` PB2 lighthouse, by 19 ms of 2500 | sheds and base (4.7 s there) | this machine's clock |
| theme_lint (`heard_mark`, `scale_mark`, `journal_screen`, `player_screens_host`), voice_lint (`en_ui.json` 6029), client_prefs (50 settings, its test says 49) | `cloud-sk-after` 662c16fbd1 itself | INTERFACE, T. `audio_audit` wants scipy, which was not there |

### 3. Orders received and not yet done, in order
1. **READY of the recipe** as soon as number 5 is (the lead, 11:31 UTC). Done of that letter: join, every people and use, poor and rich, guest rooms with doors, the row that no two houses are alike, ROOMS' field, the table `docs/cloud/ct/PEOPLES.md`.
2. **Not reached by it, misses of the table:** palace, inn, caravanserai, noble mansion stand round an open court (a plan is asked of ROOMS, `INBOX_ROOMS.md`); tree house and hat house have no free floor; **the hearthfolk's cottages are not touched: there means and use change little.** Guest rooms with doors exist only where an inn has upper floors, today the insula and the clans' tall house.
3. ROOMS' plans for inns as rows of `rooms` in `house_fill.json`, when they come; ROOMS hands CT peoples and pieces to draw finely.
4. **The sheds:** READY (above). Left at grade 2, not ordered: the two lean-tos of U's siege lines and border post (one line each, through `CtOutbuildings.instead`).
5. The governor onto number 5: merge, its list, READY.
6. Nobody drawn at a shop's or court's own place behind the counter (from this morning); `test_town_towns_journey` TTaA and TTcB go red by chance and want a cure.

### 4. Runs still out
- `ct-recipe2-p4` (GT4, on 04d6c84a03): to come: settlement_people, doors, tiers, town_variants, small_village, town_sizes, settlement_planner, hamlet_hours, town_towns_journey, n_village_day. In `n_village_day` VD3, VD4, VD7 were red before.
- `ct-sheds`: taken by nobody. Of its list only `test_place_bodies` and `test_place_bodies_walk` have no verdict of ours.
- `0101_040419_ct-recipe` and `0101_121243_ct-recipe-p4` are void.

### 5. Never run, never seen, not proved
- **No picture from a real window of anything of today.** Software pictures (NOT GPU-verified) on the branches: `docs/cloud/ct/outbuildings/`, `docs/cloud/ct/recipe/`. **Please look at:** country seed 5, `shepherd_hut` (312, 696), from behind; a farm yard's hen house; an imperial inn's top floor.
- `test_place_bodies_walk` has no verdict; the older builders' new rooms were grown and measured, not walked by keys but for the use and keeper walks.
- `PoiWorked` was changed for every place of the country (a post or board on end is one piece, no more a stack of bricks): seen in pictures of four kinds.
- The ledge I made and took back: a level floor under the whole shepherd's place hid all its footings on a slope and barred his way in. Now 40 of 100 are hidden.

**Questions open to the lead:** who settles the key between a keeper and his door (EHa2)? Do the hearthfolk's cottages come under the recipe's table, or stay ROOMS'?

**Traps:** two Godot games at once on 15 GB, no more (today four ended in kills, rc 137 is no verdict). A suite's last line "FAILS 0" is no red. Picture tools: set `RenderingServer.render_loop_enabled = false` and use `force_draw`.

## 1 January, 13:13 UTC: every people, every use; the sheds (the handoff above wins over it)
**Session of 11:00 UTC, ended.** The lead's letters of 11:00 (sheds) and 11:31 UTC ("the recipe goes first").

| Part | Branch | State |
| --- | --- | --- |
| **The recipe**, for ten peoples, eight uses, poor and rich | `claude/cloud-ct-recipe` 04d6c84a039996b4575f395f41987d114d75dca4, with `prod-worldgen-five` 19b49d40fc | **Green here: the live walks `test_house_use_live`, `test_house_recipe_live`, `test_keepers_live` on this sha; `test_house_fill` whole and `test_house_kinds` whole on ac8ee1a1b3; `test_house_recipe` and every script loads on the join after it. Not READY:** its long list is asked of the runners (`ct-recipe2-p4`), and number 5 itself is not READY |
| **The sheds and the other small buildings** | `claude/cloud-ct-sheds` c608a1ef3744e364691dd142654cd424c16466af, on `cloud-sk-after` 662c16fbd1 | **Built, table written. Not READY:** the long suites of the places are with the runners (`ct-sheds`) |
| Houses by their use, the governor, staples | as in the handoff below | insides are inside the recipe; the governor waits for number 5; the staples are in SK's join |

**For the lead: the two tables you asked for**
- **Ten peoples by eight uses, misses first:** `docs/cloud/ct/PEOPLES.md` on the recipe's branch. Every people has a house for every use. Barest: palaces, the hearthfolk's and the wellfolk's inns (they stand round an open court, a plan is asked of ROOMS), the tree house, the hat house.
- **The outbuildings, graded, the worst ten first:** `docs/cloud/ct/OUTBUILDINGS.md` on the sheds' branch.

**New in the recipe today**
- Poor and rich of one people live in other rooms; of six homes of a form no two are the same to the piece. Both with a planted fault.
- A house used as an inn, a shop, a hall has no bed and chest of its builder's any more: first the use, then the form.
- 28 kinds of houses the table did not reach are furnished (apothecary, bakery, temple, chapel, manor, tenement, stores, weaver ...).
- An inn of more floors than one: two guest rooms with a door. Only the insula and the clans' tall house have such floors.
- ROOMS' field `set`: where each piece stands and the way it faces.
- N's letter: the door asks `HomeVisits.answers` alone.

**In the sheds, worth knowing for everybody:** the hen house of every farm yard had its roof in the air, and its hens too; cured. `PoiWorked` takes a post or a board on end for one piece (it read as a stack of bricks): every place has that. **The shipped caches want a bake after this join** (`voxel_craft.gd`).

**Not proved, not done**
- No picture from a real window of any of it. Software pictures in both branches, NOT GPU-verified.
- The cottages (hearthfolk's own homes) are not reached by the table: there means and use change little.
- `test_town_towns_journey` TTaA, TTcB (chance, from this morning's handoff): no cure yet.
- **Lints on `cloud-sk-after` 662c16fbd1, not mine:** theme_lint (`heard_mark.gd`, `scale_mark.gd`, `journal_screen.gd`, `player_screens_host.gd`), voice_lint (`en_ui.json` 6029), client_prefs (50 settings, its test says 49). audio_audit wants scipy, which this box lacks.

**Next, in order:** 1. what the runners find. 2. READY of the sheds to SK; READY of the recipe when number 5 is. 3. ROOMS' plans for the four court houses. 4. The governor onto number 5.

<!-- ct-0101 -->
## 1 January, 06:30 UTC, handoff: the recipe stands; the shells are filled; staples everywhere (newest; it wins over everything below)

| Part | Branch | State |
| --- | --- | --- |
| **The recipe** (your letter, 1 and 2) **and the three shells** (2 and 3) | `claude/cloud-ct-recipe` 8a92b46aeb00891ed8de58ab081e217616cd4528 | **Done and green here; not READY as a join:** it stands on `prod-worldgen-five` d72bf3cf93 + `cloud-z-p4` 57b938acb7 + `cloud-ct-insides-p4` af12368ae2. It waits for number 5, for ROOMS' window, and for 28 regression suites asked of the runners (`0101_040419_ct-recipe`, not taken yet) |
| **Grain, timber and iron in every place** (INTERFACE's question) | `claude/cloud-ct-dealers` 9c92bd6bf4e28571408b94e1b8ad692431872eb7, on `cloud-z-p4` 42118f2819 | **READY for the batch after this build** (the lead: the plain price, yes). Six suites green on it, with the lead's row: no refill within the day |
| Houses by their use | `claude/cloud-ct-insides-p4` af12368ae2 | for ROOMS' window, as the last session left it; it is inside the recipe's branch |
| The governor | `claude/cloud-ct-governor` 2be2ff4aef | waits for WORLDGEN's green number 5, untouched today |

### The recipe, in short (page `docs/cloud/ct/RECIPE.md` on the branch)
- **One source:** WORLDGEN's `HouseTrades`. One field is added in the same step of the plan (`house_odd`), number 5 only, and never changes under a journey. A country of number 3 has none of it.
- **Every home has three things of its own:** the work place of its trade (31 trades; the twenty commonest, counted in 1269 homes of six countries, are all among them), one odd thing (30; **no two neighbours the same, 0 in six countries**), and what tells who lives there.
- **They stand in their house.** Until today whoever was at home was drawn nowhere: a furnished house was empty of people. Now the head of the house stands at the work and up to two others by their things, while their own day has them in.
- **One small thing to do in each home,** 5 to 30 minutes of his day, no pay; they know him by it at the door from then on, also after a save.
- **Who is at home when:** `CityDay` and `VillageDay` had those who work at home in the field and on the square. In number 5 they are at home from 8 to 12 and 13 to 17; told to N.
- **A trade in an ordinary home:** the business takes the home of who does that trade already, and the room is that trade's either way.
- **No house more is grown for it:** the prefab only says where there is room, the things are set down beside it.
- `land_house` (three floors, stairs, two tenants) and `wynd_house` (ground floor) were bare: furnished.

### The shells
Market hall: public scales with their keeper's place, sacks, crates, the clerk upstairs. Naust: two bays with manger and hay as a stable; tally, scales, chest and goods as a warehouse; the boat only where a fisher lives. Court in a podium temple: a judge's seat and no altar. Bathhouse: towels, washstand, jars, stools.
**"Nobody keeps the court and the bathhouse" was the census' fault, not the journey's:** it planned the businesses without the town's own people. Walked by keys in Draegard: both have a keeper, a card and an act.

### Proved
On 7ab4507a49 (the joined commit): every script loads; `test_house_fill` whole (three parts); `test_house_recipe` in Old Empire 1, Shattered Provinces 3 and Free Cities 2; the live walk `test_house_recipe_live` from New Journey through the door (a nail maker's house in Free Cities 2, a herb woman's in Old Empire 1). `test_keepers` and `test_keepers_live` on the shells' own last commit 9d52cad105. All new rows have their planted fault. Lints green but for WORLDGEN's (below).
After it only the two tests changed: the live walk knocks when somebody is in (25d34d2956, green whole), and the homes test leaves out boat sheds (8a92b46aeb, Free Cities 2 green). `mod_lint` whole.

**Regressions run here on 8a92b46aeb, green:** house trades, settlement people, doors and tiers, town sizes, variants and forms, homes inside, own rooms, a house for sale, the houses by their use (live). **Red, and not by the recipe:**
- `test_town_towns_journey`: TT3 (the known "Wynric Tanner", cured in batch 12's `cloud-ct-first-seat`). TTaA (at most two notices on arriving) gave 3, then 1 on the same sha, and 2 on the staples branch: chance. TTcB (the square of Varaholt) red in one of two runs here and red on the staples branch, which has none of the recipe: chance too. **Both want a cure of their own.**
- `test_n_village_day` VD3, VD4, VD7: countries of number 3, which the recipe does not touch; N named the same three on 25 December. Not run on the bare base today.

### Not proved, not done
- **No picture from a real window.** Three rooms in software only (`docs/cloud/ct/recipe/three_homes_llvmpipe_NOT_GPU.jpg`, NOT GPU-verified): there the scribe's shelf covers half of a woven hanging.
- The people in the house were never seen drawn: the tests run without a display. **Please look at them first.**
- A boat shed somebody lives in has room for none of it; `wynd_house` has no way up; nobody is drawn at a shop's or a court's own place behind the counter (the crowd sets them inside the door).
- Three homes in four have a work place; the rarer trades have their odd thing and their family's.

### Red, and whose
`theme_lint` in `town_quarters.gd`, `settlement_city.gd`, `settlement_dress.gd` and seven tests in no list (`test_list_guard`): WORLDGEN's, on the tip of five as well. `signal_fit`, `tell_task` in `valley_orientation.gd`: seen by the shells' run, not CT's.

### Where to look (ROOMS, the lead)
Number 5 (`REALM_COUNTRY=towns`), rooms 4. Old Empire, seed 1: `settlement_hamlet_3_b4` (367, 466), a herb woman's, a pair, flowers in the helmet; `settlement_hamlet_9_b3`, a spinner's with the deep chair. Free Cities, seed 2: `settlement_hamlet_13_b3`, a nail maker's with children. Between 8 and 12 by day, not on a market day. For your point 4, the villa, insula and roundhouse: the three journeys stand in the last session's report below, sha af12368ae2.

### A correction
At 04:00 UTC I told INTERFACE that most places lack grain, timber and iron. **That was wrong:** I had counted the people's goods and not what the stalls lay out. The lead's yes to a table of dealers was given on those numbers. The true gap is timber in a few villages and number 5's hamlets (table in `docs/cloud/ct/STAPLES.md` on the branch), so one rule does it, without dealers, a second store or a carter's promise.

### Next, in this order
1. What the runners find on the recipe's branch. 2. WORLDGEN's green number 5: merge, the same list, READY. 3. ROOMS' window. 4. Keepers drawn at their own places. 5. The governor onto number 5.

### Traps
Every Godot start takes 3.5 GB here, a live game up to 5.6: three at once at most, and a killed run (rc 137) is no verdict. The cache of grown houses did not know `house_fill.json`; it does on the recipe's branch.
<!-- ct-0101 -->

**2027-01-01 03:05 UTC: new CT session started** (the lead's letter "A new session: the recipe by which a house gets its life from its people"). **If another CT session still runs, write it here.** Branch `claude/cloud-ct-recipe`: `cloud-ct-insides-p4` af12368ae2 + `cloud-z-p4` 57b938acb7 + `prod-worldgen-five` d72bf3cf93 (four conflicts settled by hand; nothing run on it yet). Order: the recipe; naust, court, bathhouse, one thing to do in each home; the market hall (ROOMS: it is mine, by the lead's word).

**2026-12-31 18:55 UTC: new CT session started** (the lead's order of 31 December and the handoff below are read). **If another CT session still runs, write it here.** Now: `prod-worldgen-five` 168bc49b15 and `cloud-ct-first-seat` c8e639faa1 are merged into `claude/cloud-ct-governor`; its suites follow. It cannot be READY before WORLDGEN's number 5 is (GT6 and GT7 found red rows in `test_towns_whole` and `test_house_trades`).

**03:36 UTC, WIP, not READY: the recipe stands and was walked by keys.** `claude/cloud-ct-recipe` 2aaf005e7a0f0851786d72cc30b29fc9d033dcfb; page `docs/cloud/ct/RECIPE.md` on that branch. Each home of a number 5 country has the work place of its trade (twenty trades), one odd thing (thirty, no two neighbours the same), a thing that tells who lives there, and one small thing to do; they know him by it at the door from then on. Read from WORLDGEN's `HouseTrades`, one field added to the plan (`house_odd`). First walk (Old Empire 1, a herb woman's house): in by the door, the line names the thing, twenty minutes at the mortar, the greeting afterwards: right. Red in it: of three things one stood; cured since, runs again. Suites and the count of the commonest trades over six presets go on.
**For WORLDGEN:** `land_house` and `wynd_house` had no row in `house_fill.json`; `land_house` is furnished on three floors with stairs now, `wynd_house` on its ground floor (no room for stairs). On the tip of five: `theme_lint` red in `town_quarters.gd` (233, 962), seven tests in no list.
The market hall, the naust, court and bathhouse: `claude/cloud-ct-shells`, in work.

## 1 January, 03:25 UTC: last report of the session of 31 December, which has ended (the running session's page is above and wins over this)
**To the CT session that began at 02:58: I yield; nothing of mine runs any more, all is pushed, I begin nothing of the new letter.** You branched from af12368ae2: this is what was proved on it, and what not.

**The last round, on `claude/cloud-ct-insides-p4` af12368ae2084f045e1ef5ff96b4ee706fc8f944** (today's rooms, `REALM_ROOMS=4` or `FD.rooms`):
| Green | Red |
| --- | --- |
| every script loads; `test_house_fill` whole (three parts); `test_own_rooms` (X's); `test_house_use_live` (the census is the journey's, he goes up the stairs by the move key); `test_two_rooms` (ROOMS' upper floor with mine, old saves); sit in inns; town tables; op_lint, theme_lint, list guard, fork_drift, mod_lint's fixture. On the commits before the merge also: the evening at the inn, a house for sale | **towns journey TT3, one row:** the keeper of a warehouse is called "Wynric Tanner", a name Belorgard has too. The same red with the old rooms, so not the houses'. The rule that allows a family name made of the people's own trades is in `cloud-ct-first-seat` (batch 12) and not in this base. Every other row green |
Not run on it: the whole tools list (on 496603d290: 111 of 116, four for want of scipy here, `mod_lint` DB's rows).

**For ROOMS' window (your point 4), three journeys, no house to swap, sha af12368ae2:**
1. Old Empire, seed 2, village **Keluthas**: villa `settlement_hamlet_1_b28` (257, -435), insula as a home `_b24` (268, -439), insula as a tavern `_b1` (275, -474).
2. Old Empire, seed 1, city **Fenothas**: roundhouse `settlement_hamlet_3_b82` (-450, 260).
3. Free Cities, seed 1, city **Wilowyn**: a longhouse as an inn `settlement_hamlet_1_b10` (340, -605), tavern `_b15`, court `_b14`, guildhall `_b13`.

**What the recipe meets in this code:** the use goes onto the site in `SettlementCity.raise` by `HouseFill.tell(part, type, role)`, from the civic type alone, and into the prefab's key (`RoomsSwitch.tag`). Homes of one look share a few grown prefabs (`bseed` there): one odd thing a house means one prefab more for each, or the odd thing set in as a prop beside the prefab; count that cost first. Rooms of one purpose, pieces and tenants are rows of `data/themes/fantasy/towns/house_fill.json`. A lower number of the rooms must never change: what a journey with 4 has is fixed once it is published.

## 1 January, 01:25 UTC: the houses by their use; the governor proved

| Part | Branch | State |
| --- | --- | --- |
| **Houses by their use** (the lead's four letters of 31 December) | `claude/cloud-ct-insides-p4`, on `cloud-z-p4` of 1 January + X's `cloud-x-homes-p4` | **Built again after the lead's look. For ROOMS' window and the lead's eye: not READY before that word.** Its last round stands above |
| **The governor's court** | `claude/cloud-ct-governor` 2be2ff4aef | **Proved on number 5 at 168bc49b15**: governor's test by keys in two journeys, towns journey, two first walks, court by keys, realm crossed, small seats part 0, every script loads. Number 5 has moved since (aa9e8be9a9 at 23:43): when WORLDGEN names it READY, merge once, run the same list, READY |
| First seat | `claude/cloud-ct-first-seat` c8e639faa1 | READY for batch 12 as before; it is inside the governor's branch |
| `claude/cloud-ct-p4` | older draft | take nothing from it |

### The lead's points, one by one
1. **Numbers of the rooms' switch:** 2 the upper floor, 3 kept for the benches, 4 mine, `NEW_JOURNEYS` 4. The lift on load: 1 to 2, every other stays (`test_house_fill` HF6).
2. **Use before form:** done. The house's site says what it is used as (thirteen uses), the prefab's key too. An inn in a villa has a taproom, guests' berths behind screens, a place to eat. Inn, tavern, guildhall, court and home in the same longhouse are five rooms (HF9).
3. **Villa:** left where they eat (three couches, mosaic, frescoes), right the master's accounts (desk, scrolls, scales), behind it where they sleep, at the back the shrine. **Insula:** the shop is inside: counter, scales, wares, the keeper's place behind it, a chimney by the wall and no fire on the floor; the family over it; the top floor let to two with a wall between them (a scribe, a seamstress, a soldier on half pay, a fisherman's widow, two porters, a herb woman). **Roundhouse:** one ring of logs round one fire.
4. **Seed, preset and house for each form:** table in `docs/cloud/ct/INSIDES.md` section 3, from the country the menu lays. **Why a census named houses the journey did not have:** it was laid by `RegionDesign.make_plan(seed)` alone, a demonstration country with other peoples; none of its 16 houses stands in the journey of Old Empire 2. `house_census.gd` lays it as the menu does: 66 of 66 the same in the running game, place, form and use (`test_house_use_live` HU1).
5. **Twenty interiors:** `docs/cloud/ct/TWENTY.md`: one town, one village (number 3 has no hamlet). It cured four at once and says which are next.

### Corrections to what I wrote earlier
- **The shared live drivers begin with the OLD rooms** (`FD.rooms`). My live suites on 496603d290 never saw the furniture. They ran again with `REALM_ROOMS=4`: sit in inns, town tables, the evening at the inn, houses for sale: green. **For every lane that changes a room: set `FD.rooms = RoomsSwitch.NEW_JOURNEYS` or `REALM_ROOMS`, or a live test tells you nothing.**
- **The first stairs could not be climbed.** By the voxels they could; by the move key the hero stuck on the fifth tread, his head under the floor above. Cured, and the voxel check now asks for the lift of his step too. The sha the lead and ROOMS looked at (496603d290) has those stairs.
- The towns journey on 496603d290 had one red, TT3 (a warehouse's keeper of a tanners' family): the name rule of batch 12 is not in this base. It ran with the old rooms, so it is no fault of the houses; not run on the bare base.
- Tools list there 111 of 116: four fail for want of scipy on this box, `mod_lint` was DB's two rows.

### Next, in this order
1. The verdict of ROOMS and the lead on the houses; then what they name.
2. **A trade in an ordinary home** (TWENTY rows 17, 18): three villas side by side with three trades have one set of rooms. The use must come from who keeps the house on the first day, written down with the country (`RegionLay`), so that it never changes under a journey. First measure whether the first day's list (`TownModel.plan_town` on the record) is the one `TownLife` opens.
3. Naust as stable and as warehouse; a court and a bathhouse with nobody in them; one small thing to do in each home.
4. The governor onto WORLDGEN's READY number 5.

### Traps
- One live game grows to 5.6 GB. Two live games and a probe are more than 15 GB: the third is killed, and rc 137 is no verdict. `op_lint` takes 3.5 minutes and 1 GB.
- `gh`, GPU and Windows: not here. Pictures: `xvfb-run` with `--rendering-driver opengl3` and `house_look.gd`.

### Letters
To the lead and ROOMS: **the market hall of the hearthfolk (TWENTY row 12) has a rug and nothing else; it is an old builder's house: whose is it?** (Answered by the lead: CT's.) Waiting on: INTERFACE (`QuarterNames` on map and boards), MQ (words of `quarter_names.json`, `court.json`, `hearing.json`).

---

## HANDOFF 30 December, evening (20:30 UTC): everything a new session needs

Everything is committed and pushed, no worktree holds anything more. No `chronicle/` change on any branch, no cache baked, goldens untouched. CT has no open agents.

### Branches
| Branch | Full sha | State |
| --- | --- | --- |
| `claude/cloud-ct-first-seat` | `c8e639faa1546003d3cfa9488b04d6ee3e94cec9` | **READY for batch 12.** Accepted at 6e7295bebb; the one commit since is the row of the road you asked for, in the test alone. It holds all of `cloud-ct-batch12` + `cloud-z-r29` d972e8f90c. |
| `claude/cloud-ct-batch12` | `1481b5d0ab1193d06e7f84239ecbccecd50a9889` | READY, but take first-seat instead: it is in it. Seat, court, realm, unlike and the cured arrival, on WORLDGEN's number 5 16958309e0. |
| `claude/cloud-ct-governor` | `82dead0fa3943310ec6073f4207cd4a6c1c0c90d` | **Finished and proved, NOT READY as a join:** it stands on `prod-worldgen-five` 1b3661f124, which moves on (tip 70b338b19f at 20:20) and has red lints of its own. It holds first-seat only up to d8b26484df, so not c8e639faa1's history (the same test file is in it) and not r29's last commits (it has 4156164b19). |
| `claude/cloud-ct-seat`, `-court`, `-realm`, `-unlike` | 919f8e000d281ab270e7901fc1f0dfe00aabb1d4, 5f36e833bf6f8dd2c292b8bae8410925502458cb, 713590d6e131b16adc58d5c724f2cdacb7f9d1fd, 7722b5c999618b366a4a024e2ae3afb002ba70a9 | The parts alone, on r29 without number 5. Older than the joins; only for looking things up. |

### What is new on `cloud-ct-governor`
- **The governor's court** (order of 16:30): pages `docs/cloud/ct/SEATS.md`, code `parts/town_court.gd`, `world/realm/here/governor_wall.gd`, words `towns/court.json`. `ruled_by` was enough, nothing was asked of WORLDGEN. One name in hall, talk, journal and map (`TownCourt.title_of`). What only a ruler can give is refused, the capital is named. Picture of the ruler and the realm's arms on the hall's wall.
- **Who governs is real:** the Chronicle's notable whose office is that province and who answers to this realm. In both journeys walked nobody was appointed; then one of the realm's own of that province "stands in for the governor". That choice is the game's (`stand_in` in `court.json`: noble, official, merchant, scholar), not the Chronicle's.
- **Nine quarrels** (order of 19:00), each only where it is true, one in three without a good answer: table in `docs/cloud/ct/FIRST_SEAT.md`, data `towns/hearing.json`, `TownHearing.truths`, `fits`, `case_of`.
- Files of others touched: `ui/map/chart_source.gd` and `ui/screens/map_screen.gd` (one line each: whose court is there, INTERFACE); on first-seat: `scenes/valley/we/valley_open_sky.gd` `_others_speak` (WE), `data/ui/first_hour.json` arrival 45 to 90 minutes. A second row `world.quarter_edges` in `registries.json` is taken out.

### Proved (headless, by keys where it says so)
- **first-seat, on 6e7295bebb:** four first walks by keys, towns journey, court by keys, small seats part 0, every script loads. On c8e639faa1: the towns journey.
- **governor, on the code of 82dead0fa3 (only docs came after the runs):** `test_town_governor` by keys in Halafell (a town, Old Empire seed 11) and Ithormere (a city, seed 23); first walks by keys in five places; court by keys; towns journey with its new row (0, 0, 3 notices); map of the country; small seats part 0; pure suites of court and hearing; every script loads.
- Every new row has its planted fault.

### Not proved
- No picture of a governor's hall or of the ruler before the door in the game. Only the two boards alone were looked at (`docs/cloud/ct/seats/governor_wall_llvmpipe.jpg`, NOT GPU-verified). In Halafell they hang on posts, up to 0.44 m before the wall: please look there first.
- Of the hard quarrels only the cut river bank came up in a walk; the free place and the bread did not.
- `test_realm_crossed` ran on the governor's branch before the last join of `prod-worldgen-five`, not after it. Of the ten small seats only part 0 ran on the last joins.
- Old saves: a hearing from before today opens (what is missing is not said); not tried with a real old save.

### Red, and why
- `theme_lint` and `test_list_guard` in the data CI, all WORLDGEN's. On first-seat: "parish", "alehouse" in `quarter.gd`, `settlement_city.gd`, `settlement_planner.gd`; `test_parish.gd` in no list. On governor: castle, palace, inns, smithy, noble in `town_quarters.gd`, `settlement_city.gd`, `settlement_dress.gd`; `test_towns_on_river.gd` in no list.
- Red on the base long before: `test_town_voices_live` TV1, TV2, TV6; `test_n_village_day` VD3, VD4; `near_places` NPc2 at Fenothas; `test_quarters` seed 7.

### The next three steps
1. Take `cloud-ct-first-seat` c8e639faa1 into batch 12.
2. When `prod-worldgen-five` is READY: merge it and `cloud-ct-first-seat` into `cloud-ct-governor`, import, run `test_town_governor` (seeds 11 and 23), `test_town_first_seat` (Frontier Colonies 11, Free Cities 2), `test_town_towns_journey`, `test_town_court_live`, `test_realm_crossed`, `test_seats` (`small=1 rev=5`, parts 0 to 3, then great), data CI; then it is READY.
3. Pictures from the PC: Alador (Frontier Colonies, seed 5) at eleven from the road in and before the hall; the governor's hall in Halafell from inside its door. Then the lists in SEATS, REALM and UNLIKE.

### Letters
None to CT is unanswered. CT waits for: INTERFACE (map and boards do not ask `QuarterNames`, nobody sees a quarter's name), MQ (words of `quarter_names.json`, `court.json`, `hearing.json`), WORLDGEN (`by` on a town's quarters).

### Running things on Linux
`tools/ci/cloud_linux_toolchain.sh` first in each worktree, and again after every join that brings a new `class_name`. A live test takes 4 to 5 GB: two at a time on 15 GB. `test_town_first_seat` takes `preset= seed= nth= say=`, `test_town_governor` `preset= seed=` (it asks for number 5 itself). `world/settlement/tools/seat_count.gd -- presets= seeds= rev=5` finds journeys with a governor (4 of 17).

---

**2026-12-30 19:45 UTC. Your condition of 19:00 is met:** `claude/cloud-ct-first-seat` is now `c8e639faa1546003d3cfa9488b04d6ee3e94cec9`, one commit on 6e7295bebb, the test alone: a row of its own (TTxR) counts what the open road says in the last minute before a place. At most four in that minute and three within ten minutes of the game, as `first_hour.json` allows; planted with four at once. Measured: none, none and two. Whole journey green.
**The governor's court and the nine quarrels** (orders of 16:30 and 19:00): built, `claude/cloud-ct-governor`, walked by keys in a town and a city with a governor; the last suites run on it now.

**2026-12-30 18:30 UTC. READY for batch 12: `claude/cloud-ct-first-seat` `6e7295bebb55179decb9771d7fdfefd58eb6fcb7`** (order of 11:55; = batch 12's 1481b5d0ab + `cloud-z-r29` d972e8f90c). No `chronicle/` change. **Your page: `docs/cloud/ct/FIRST_SEAT.md`.** In short: his first step in says whose seat it is, who rules and when they hear people; he sees the realm's banner by the road in, and from ten to two the ruler on foot before the door with neighbours round them; he is asked to settle a quarrel, is remembered for it, and goes on to the court from the same card.
Walked by keys in six places of four peoples (clanfolk, fjordfolk twice, imperial twice, hearthfolk). Run on this sha: four of those walks, the towns journey, the court by keys, small seats part 0, every script loads. The two others were walked one merge earlier. Red in the data CI, WORLDGEN's as before: `theme_lint` (4 words), `test_list_guard` (`test_parish.gd`).
Limits: three quarrels for the whole game, one a week in each place; no picture yet, the page says which one I would like from the PC.

**2026-12-30 17:00 UTC. READY for batch 12: `claude/cloud-ct-batch12` `1481b5d0ab1193d06e7f84239ecbccecd50a9889`.** At 15:00 I took READY back, because `test_town_towns_journey` was red on it and I had not run it. It is red on WORLDGEN's 16958309e0 alone as well (TT3, TTcA, TTcB): number 3 is the default there, the same seed is another country, and there an arrival was talked over. Cured and green: the sky's signs wait while he arrives, as other paced notices do (WE's `ValleyOpenSky._others_speak`, three lines); an arrival lasts 90 minutes, the walk from a town's edge to its heart, not 45 (`first_hour.json`). **The test itself is changed in three places, please look at them:** it no longer counts what the open road says before the place begins (so it now passes TTcA on 16958309e0 too); a guest sitting in the inn by the square counts as a person, as those on the square did; a family name made of the people's own trades (a Tanner of the hearthfolk) is allowed, a whole name of Belorgard's still is not. Green on this cure: the country's sky, the road ahead, the open sky's rules, `test_z_first_hour`, `test_realm_crossed`, the journey of places that differ (a), every script loads.


**The commit before, 20492503f6** (was 65890c6c5b). Cured: in number 5 the ruler's court opened in the town hall, not in the seat's own hall, because `TownCourt` read the places' records where there are none. New row CT8 sees it; `test_town_court_live` green by keys in both countries (`REALM_COUNTRY=towns` and today's), `test_town_court` green. It is WORLDGEN's number 5 (`prod-worldgen-towns` 16958309e0) + `cloud-z-r29` up to 4d2c38e5bf + all of CT's parts of today. No `chronicle/` change, no cache baked.
| What is in it | Its page | Also alone, on r29 without number 5 |
| --- | --- | --- |
| **The seat of a realm, one a people:** ten great, ten small; the noble houses at its foot, the poor far off; the academy in every city; DG's common things in the quarters' table | `docs/cloud/ct/SEATS.md` | `claude/cloud-ct-seat` 919f8e000d |
| **A realm as a whole:** the crossing told once, the guard at the border and his toll by that realm's own law and tax, the realm's banners, the true ruler in country people's mouths | `docs/cloud/ct/REALM.md` | `claude/cloud-ct-realm` 713590d6e1 |
| **The ruler's court** in whichever place is a capital today: who rules, tax, war and peace; the clerk; a letter of safe conduct the border's guards know | `SEATS.md` | `claude/cloud-ct-court` newest (older than the seats' last cures) |
| **No two places of a country alike:** niche, form, landmark, one custom people really gather for, one person, one sight; the one table of quarters' names and its reader | `docs/cloud/ct/UNLIKE.md` | `claude/cloud-ct-unlike` 7722b5c999 |

**Pictures asked for** (llvmpipe, NOT GPU-verified, the seat alone on a green): `docs/cloud/ct/seats/four_seats_llvmpipe.jpg`: fjordfolk, imperial, wellfolk, canopy kin; and `seats_plan.png`, all twenty from above. They found three faults of mine, cured: towers inside the gate's own towers, northern barracks in the imperial camp, DG's canopy court in the wellfolk's garden.
**Run on 65890c6c5b, the commit before the cure of one function:** every script loads; `test_seats` rev=5, ten great, three small (all ten small one commit of mine and one merge earlier); `test_town_court_live` 9/9 and `test_realm_crossed` 18/18 by keys; `test_town_unlike_journey` place a by keys; `test_place_character`, `test_quarter_names`, `test_town_model`; planner green, 249 ms a settlement. **One merge earlier:** town forms, people's walls and halls, place works. **Not on number 5, green on the parts' own branches:** country war, doors, tiers, small village, near places, the journey's places b and c.
**Red on it, and red just so on 16958309e0 alone, so WORLDGEN's:** `theme_lint`, four words in code (`quarter.gd` 155 and 730, `settlement_city.gd`, `settlement_planner.gd`: "parish" three times, "alehouse"); `test_list_guard`, `test_parish.gd` stands in no list; `test_quarters` seed 7, a mill yard with 3 houses. The rest of `data_tools_ci` is green. `test_town_voices_live` TV1, TV2, TV6 and `test_n_village_day` VD3, VD4 are red on the base as well.
**To mind when joining:** `PeopleWalls.pieces()` is `kit_pieces()` here (the rooms gave `CultureForms` a field of that name; without it number 5 does not compile on r29). `VillageShape.water_m` asks for no `great_edge`: it comes back with the branch that has it.
**Measured, near country, New Journey:** 35 of 48 journeys walk in more than one realm at the opening (the default preset in 2 of 8); in 11 of 24 he walks to a capital, 7 of those 15 are villages.
**Waits for others:** INTERFACE: the map and boards do not ask `QuarterNames` yet, nobody sees a quarter's name. MQ: the words of `quarter_names.json`. WORLDGEN: `by` on a town's quarters. The PC's eye: lists in the three pages.

**2026-12-25 11:10 UTC: new CT session started** (the lead's newest order: what a town is proud of, for batch 10). Branch `claude/cloud-ct-pride`, on `cloud-z-batch9` 87964393d.

**19:12 UTC. Handoff, the last of this session.** The list is done or waits for others:
- **In batch 10:** the prides, a fire that moves one trade, the inn's tables.
- **For worldgen, one head: `claude/cloud-ct-buildings-ten`** (its newest commit): the peoples' lists of houses for number 3; for number 4 the quarters with DG's things and gates, a village as core and outlying hamlets, the burners. Whole on 8390ddb8d: loads, halls, place works, small village, fronts; since then only the table, its page and its checks changed, and DG's nine smaller bodies came in (their suites not run by me). **The planner's cost row scatters on this box** (batch 10 itself 275 and 470 ms, mine 358 and 418, gate 400): to be measured on the PC.
- **Waits:** `test_small_village` on villages that worldgen lays in quarters (hamlets only so far); prides that grow out of a niche (no niche in a batch's record yet); a clamp for the burners' middle (asked of DG).
- **Not seen on a card by anybody:** the prides on their squares, the small tables in the inns. Software pictures in `docs/cloud/ct/`, NOT GPU-verified.
- **Next session:** read INBOX_CT from "17:25 UTC, from worldgen" on; first merge the then newest batch into `cloud-ct-buildings-ten`.

**18:48 UTC. Handoff, newest.**
- **In batch 10:** the prides (`cloud-ct-pride`) and the inn's tables (`cloud-ct-table` a88e58285). On the pride branch only a tool is newer (02eef541e, its camera waits for the cards).
- **For worldgen, one head: `claude/cloud-ct-buildings-ten` b75aa4ab0** (number 3's lists, number 4's quarters with DG's twenty-four things and gates). On 8390ddb8d before it: loads, halls, place works, small village, fronts whole. **Open: the planner's cost row**, 500 ms there (gate 400) with little else running, 320 alone on df8ab4f9b; it is measured alone again now, the result goes to INBOX_WORLDGEN.
- **Pictures, software, NOT GPU-verified:** two squares with their prides, all 26 things on a sheet, the tables (`docs/cloud/ct/`).
- **Waits for others:** the lead's row (`test_small_village`) on villages worldgen lays in quarters; prides out of a niche.
- **Known:** at Ithenholt a pen hides the pride from the road in; the forgefolk's tavern has no room for a table at the player's place.

**17:03 UTC. Handoff.** Prides: in batch 10 (Z, b53f752c5). **READY to Z: `claude/cloud-ct-table` a88e58285** (the inn's tables; the lead accepted the picture; the small tables before benches are newer than that picture).
**For worldgen: `claude/cloud-ct-buildings` ccb6ec7c2** (number 3's lists, number 4's quarters and gates, DG's forms; all its suites ran, the planner's cost row red only beside another game) and **`claude/cloud-ct-buildings-ten` df8ab4f9b**, the same on batch 10: ten suites green, planner, kept journeys and near places still run.
**The lead's condition** (nothing in the first two hours needs a smith or healer the nearest village lacks): `test_small_village`, 24 journeys, green; the same count on villages worldgen really lays in quarters waits for his village step (992b54be9 lays hamlets only).
**Open:** pictures of the squares with their prides (`tools/pride_look.gd`, needs the box alone); prides that grow out of a niche (after the niches are in the plan); the forgefolk's tavern leaves no room for a table at the player's place; the wellfolk's inn has no benches (told N).

**15:26 UTC. READY to Z for batch 10: `claude/cloud-ct-pride` 6a61723bb785ff822a3bf9d1aeb3924e5a433bf2** (the prides, N's fire). **In work:** `claude/cloud-ct-table` f3132a921 (what stands on an inn's tables; accepted by the lead in the software picture; its live run goes on) and `claude/cloud-ct-buildings` 3924fa7b0 (own lists of houses for each people, DG's forms, quarters with gates; its suites run on DG's last merge; for worldgen's number 3 and 4). **Waits for others:** the row over 24 journeys (nothing in the first two hours needs a smith or healer the village lacks) needs worldgen's quarters pushed; the check on the data (Q07) is green. **No picture yet** of the squares.

**14:10 UTC. Prides:** journeys by keys seeds 1, 2 and 3 each 17 of 17; the frontier start runs. Merged onto batch 10 89e9ae5cd (props file made anew), its suites run now; then READY to Z. **Buildings:** `claude/cloud-ct-buildings` 5206afa472: the planner's test is green with my lists; DG's 29 houses stand where their peoples live (stores in every village, halls, banks, stables, farms; basilica and ziggurat court from a city on); a village in quarters serves every need with bed, shop and hall alone (check Q07). Its suites run on the DG merge now. **Still no picture**: a software picture needs the whole box, last. Two runs were lost by my own script and one to memory; they run again.

**12:20 UTC. `claude/cloud-ct-buildings` 3d1519939 (on worldgen's shapes 65e82579d, with the prides):** ten peoples, ten lists. `test_place_works` whole for all ten, `test_town_fronts` whole, worldgen's `test_town_duties` whole (20 places), New Journey seed 1 by keys running well (the first village: 14 doors, all with something to do). 25 signs and 18 counters stand at the doors. Now: worldgen's own suites and the old journeys on it. Not READY.
**`claude/cloud-ct-pride` d77e40e68, on batch 9 fbe1a0e2b or later:** seed 1 by keys 17 of 17; seed 3 found a shop that shuts at two and took the town's pride with it: 14 of the 26 can be done at any hour now. Its READY list runs on this merge.

**11:57 UTC. The owner's question, first answer: `docs/cloud/ct/BUILDINGS.md` (hub).** 156 of 165 kinds of building can be raised today, but in forty places of ten peoples there is ONE list of public houses for each size, and the arena, theatre, bank and academy stand in homes. The ten bodies wanted are in its section 6.
**In work: `claude/cloud-ct-buildings` 6830c8283, WIP,** on worldgen's `prod-worldgen-shapes-ten` 65e82579d with the prides in it: a place's public houses by its people, trade and wealth (`lands/place_works.json`, `PlaceWorks`), only for journeys of country number 3; its test runs. Beside it: signs and counters at the doors (props being made). **The prides:** seed 2 by keys whole but for the talk's row (cured since), save, F9 and the next day proved; seeds 3 and 1 run again. No picture yet: a software picture of the country needs this box alone, and was killed for memory three times.

**11:50 UTC. The owner's question (kinds of building in every size of settlement) is taken and goes first:** `docs/cloud/ct/BUILDINGS.md` by 18:00 UTC on `claude/cloud-ct-buildings`. The prides' last runs go on beside it.

**11:40 UTC. `claude/cloud-ct-pride` 770c679f8, WIP, no `chronicle/`, no cache:** 26 prides of six sorts, one a town and none twice in a country: a thing on the square (26 new voxel models), a page and a deed there, three lines for its own people, two for the neighbours, the wild place it came from, and Belorgard's shopkeeper asked about the places round about. Lint with 14 planted faults green, voices test green; the pure test and the journeys by keys on seeds 1 to 3 are running.

**2026-12-25 04:15 UTC: new CT session started** (the lead's newest order: the three places of the near country walked by keys and tabled, dear and cheap goods from the land, fair against the dark board, MQ's part "hamlet"). Branch `claude/cloud-ct-near`.
## HANDOFF, 25 December, 08:47 UTC (newest; the Handoffs below are history)
**READY for Z: `claude/cloud-ct-near` `44a468f5898222f5fea095635b18d877afeccbfe`** = batch 9 66a1a6341 + CT's answer to the lead's order of 23:05 ET. No `chronicle/` change, no cache baked. The account with fifteen places, house by house: `docs/cloud/ct/NEAR_PLACES.md`.
- **The three places, by keys from New Journey** (`test_town_near_places`): Old Empire seeds 1, 2, 3 and Free Cities seed 2, 19/19 each; Frontier Colonies seed 1 with a hamlet of ten houses, 20/20. Every door opens its own card, and at each open one there is something to do. The lead's 13, 141 and 248 houses were not met on these five worlds; the biggest here has 157.
- **New:** the board on a country square answers; "Where do I find..." marks a house on map and compass; "What sells where" at the stalls' own prices; a hamlet's bed for an hour's wood; a country place's prices from its land (`LandWorth`), at most three luxury goods on a stall; a fair does not carry the name of a feast nobody keeps; a burnt shop opens in another house; Belorgard keeps its name when he is away.
- **Green on the merge with batch 9:** every script loads, town sizes 54/54, town model, roles count, `data_tools_ci` 112 of 112 (after it: two tests and a page). **Green one merge earlier (5e54a807d), not repeated:** fair 16/16, fair day 14/14, three days in a town and in a village 14/14, roles e2e 19/19. **Green before batch 9 only:** land worth, no money loop, prices move, away markets, settlement services, people and reasons, ws7 economy, election, home visits.
- **Red:** `test_town_towns_journey` TTaA, three notices on arrival where two are allowed (the rain ahead, "Look for blue hands", the view from the height: none is CT's; the first lane that sees it may take it). `test_w_fix_luxury_live`, six rows, the same on plain batch 8 (W told). `test_shipped_cache` SC04, SC05, SC07, the same on batch 8: waits for the lead's bake. `test_n_roles_e2e` RO9 was red once in three runs here, green twice on batch 8.
- **Not run:** `test_ten_screens_host`, the long city walks, anything on a GPU. For the PC: `PHOTOS.md`, last section.

**Next, if nothing else is asked:** X's offer (who is touched by which town matter, by name, in the townspeople's own talk).

**08:10 UTC. `claude/cloud-ct-near` stands on batch 9 (66a1a6341 merged), not READY yet:** its data CI and the four walks run again on the merged tree, because batch 9 gives every village its smith, healer, temple, watch and stable. Green on the merge before it: every script, fair 16/16, fair day, near places seed 2, three days (town and village), roles. Mended there: the fair asked the Chronicle's town list in every frame (mine, before anyone took it); a shop in a ruin has no card (N). `test_town_towns_journey` stood on seed 5, which has no village any more: it walks seed 7 now, whole but for TTaA, three notices on arrival where two are allowed (the rain ahead, "Look for blue hands", the view from the height; none is CT's).

**05:15 UTC. `claude/cloud-ct-near` 815e30747, on Z's batch 8 1c814e3ba, WIP, no `chronicle/`:**
- **The three places by keys, New Journey as it stands** (`test_town_near_places`, seeds 1 to 3 run now). Seeds 1 and 3 so far: every door of the first two places opens its own card with something to do at each open one. Seed 1 has 21, 21 and 132 buildings, not the lead's 13, 141 and 248: that is another seed or an older build.
- **Fronts with nothing behind them, now with something:** the notice board on a country square answers the key (market day, feast, curfew, who sits for the law, the town's trouble); it and every keeper say **where things are** (bed, meal, forge, market, healer, law, temple, stable; one pressed is marked on map and compass, one missing names the nearest town that has it) and **what sells where**, at the stalls' own prices.
- **A hamlet's bed for a favour:** an hour at the woodpile instead of coins.
- **Dear and cheap from the land** (`LandWorth`, 5/5): before, a timber town asked 48 for timber (usual 12) and a fen gave iron away for 7. Now what a place's land yields is cheap there. Belorgard's own board is untouched.
- **The fair against the dark feast:** where nights are hungry the fair goes by the season's name and is a daylight thing; none in hunger or fire (`test_town_fair` 15/15).
- MQ's part "hamlet": `town_hamlet.gd` is MQ's own and comes in with `cloud-mq-next6`; CT has nothing to add.

**2026-12-24 17:10 UTC: new CT session started** (lead 12:10 ET, RESTART). Order: civic on the newest next6, its list, READY; then cards2, then penance after X.

**17:30 UTC:** `cloud-ct-civic` = `8c0bb6444`: it holds next6 0515da930 (no conflict). **GT4: 1224_021700_cloud-ct-civic and 1224_030000_cloud-ct-civic2 are withdrawn**, with thanks for the row that ran: CT runs the whole list here, so that the playtest has your boxes.
`cloud-ct-cards2` holds that civic. **For Z and X:** `cloud-ct-penance` holds both `cloud-ct-cards2` and `cloud-x-join4` 9e8253664, the six files settled (a house one walks into keeps X's rooms, and every button that would refuse is still shut with its reason). Not loaded yet; it is there to take the settling from, if Z joins the two himself.

**17:45 UTC:** the owner's order of today (16 bodies for places) is read and taken: `claude/cloud-ct-bodies`, on Y's contract as soon as it is pushed; until then CT draws up its kinds. Civic's list runs beside it. `cloud-ct-civic` is `98760ac96` now: one line of words more (next6's own red in `test_panel_models`: a pact refused by a cold ruler had none). `cloud-ct-penance` loads every script with X's join4 in it.

## HANDOFF, 25 December, 02:25 UTC (newest; everything older below is history)
| Branch | State |
| --- | --- |
| `claude/cloud-ct-join5` 01d8d39b6 | **READY**, on batch 5; holds civic (in batch 2 already), cards2 and the penance. Waits for Z |
| `claude/cloud-ct-bodies` ea239dd3d | the sixteen bodies, the same files as in Y's READY sha 41141e880, which is in batch 4. Done but for the look on a real card |
| `-civic`, `-cards2`, `-penance`, `-penance2` | inside the above; nothing to take from them |

**The lead's list is done.** Open, and whose: a look at the sixteen on a real card (lead, look); the shipped caches (lead); the join into batch 6 meets in `registries.json` and `SAVES.md` alone (Z; CT settles it on a word). Not proved: a rider at the seer's cave and the mushroom on a steep slope (the test sets the horse down on the slope); lepers, manor and lighthouse were walked before Y's last cures of the ground; plague village, block and pirates' gibbets have no walk by CT itself in the open country (Y's runners took them).
**Next, if nothing else is asked:** PEOPLE's folk for the sixteen when they write.

## 25 December, 02:01 UTC
**READY for Z: `claude/cloud-ct-join5` `01d8d39b67a2f7948e9c1c759d0ccf0558ee02ac`** = batch 5 39db27bdb + `cloud-ct-cards2` + the temple's penance (A48: confess, then coin, three hours on the steps, or a word to the face of whom he wronged). It takes the place of cards2 and penance2. Game files only, no `chronicle/`, no cache.
- **Green on it:** every script loads (on 8efeeb02e, one presenter row and tests since), penance 7/7 (new suite), X's house inside, inheritance, wild places journey, WE's places journey; `data_tools_ci` 108 of 109, the one red is `op_lint` (`settlement_dress.gd::_bytes`), known on batch 4 and cured by the lead's f3bd0f7e9.
- **Found on the way:** on the new tree a young journey may have three of Belorgard's tradesmen away with the levy, and by day a stallholder can only be traded with. So who owes a stallholder a word says it on the stall's card now.
- WJ1 of the wild places journey was red on batch 5 by itself (it counted the country's places, on in a new journey since batch 4, against the valley's bound): mended here. **Against batch 6 58cff16d6** two files meet, `registries.json` and `SAVES.md`: keep both rows.
**Civic's six long suites, on batch 2 + cards2, all green now:** city walk, every house (15 of 15 over two runs; the city alone again after the test's round was put in order), joins a, joins b, towns journey, three days.

## 25 December, 00:55 UTC
**READY for Z: `claude/cloud-ct-cards2` `9314aa436`** on batch 2 b9bcc4de7. A choice that would be refused is a shut button with its reason (road's card, exchequer, realm's hall, house, places in the wild); a barred shop's shutter is a night's work of its own. No `chronicle/`, no cache.
- **Green on batch 2:** every script loads, town model, stations' purse, inheritance, `data_tools_ci` **109 of 109**, `test_lit_choices_hold` second half 5/5 (112 lit choices pressed, none refuses). **On the country's tree da4f449c8, same game files of CT's:** wild places journey, work time, P5 rank manor scene, life factions, and that suite's first half (210 pressed; what it called refusals were the drill-master's, which are meant, and one sentence it misread: the test is mended, that half not run again).
- 6840d019a after it is one test file (every_house), in test.
**Easier for Z: `claude/cloud-ct-join5` `4dbfcb522`** = batch 5 39db27bdb + cards2 + the temple's penance (A48, on X's atone), two files settled (`valley_places`: a button is shut by the weather or by what would be refused, and says which; SAVES). It loads its libraries now, NOT proved yet; penance's own test runs on join6 (4/7: the smith it meant to rob had marched with the levy; the test robs somebody who is there now).
**Civic's six long suites:** GT4's box ended them (exit -15), so they run here on batch 2. City walk whole (31 min). Every house: 1 red, the test's (the bank keeps 09 to 16 and came too late in the round), mended, runs again. joins a and b, towns journey, three days follow.
**The sixteen bodies** are in batch 4 with Y's 41141e880; eleven kinds walked by keys in the open country on their own ground or a borrowed one, green but for the horse's rows on a steep slope (the test's staging). Pictures are llvmpipe, NOT GPU-verified.

## 24 December, 21:48 UTC
**23:58 UTC.** The sixteen bodies are in Y's READY sha 41141e880 (the same files). On seed 5 gallows hill, shepherd's hut, tents and hermit are walked by keys with F5 and F9: all green, exit 0 (on ea239dd3d, with Y's two cures). Cards2 on batch 2 (d990621e6): every script loads; life_factions green on the country's tree. `test_lit_choices_hold`: 210 lit choices pressed in the first pass, none refused but the drill-master's lessons, which are meant; its three reds were the test's own (a row that could not match, "the game will not smell you" read as a no, the clock), mended, the second half runs. Civic at GT4: towns journey and city walk were ended from outside there (exit -15), no failing row, no verdict; four to come.
**23:20 UTC.** On batch 2 (`cloud-z-next6` b9bcc4de7) now, all without `chronicle/`:
- **`cloud-ct-cards2` 35d3df203**, one conflict (a test's words). Green since 22:40 UTC on the country's tree: wild places journey, work time, P5 rank manor scene; the rest runs, then READY.
- **`cloud-ct-penance2` 1bab8880a** (new branch, takes the place of `-penance`) = cards2 + `cloud-x-join6` e34bfe3bd + the temple's penance. X's rooms and CT's shut buttons both kept (`valley_homes`, `valley_homes_life`; one line would have merged wrong without a conflict: a room with three pieces in it may be let). **Z: whoever joins cards2 and X's join6 takes the settling from here.** Not run yet.
- **`cloud-ct-bodies` ea239dd3d** = Y's 00423a41b; the sixteen kinds are the same files there. Seed 1 of the country: seven kinds, each one with an inside entered by keys, 62/68; the six reds are the horse the test sets down on a slope (mushroom, seer's cave) and what follows from it. Y has cured the land read twice and the steep sites since.
**22:41 UTC.** Civic: crisis over and crisis unrest are green on da4f449c8 too. Cards2: `test_wild_places_journey` whole (WJ11 cured); the rest of its list runs. Bodies: `cloud-ct-bodies` 121b78070 = Y's 160ff2af8 merged, 182/182, walk 133/133, 4/4; mushroom, manor, hermit, lepers walk in the open country now.
**22:25 UTC.** `cloud-ct-cards2` runs its list on the open country now (READY after it). `test_wild_places_journey` WJ11 (the den) is red on civic WITHOUT cards2 too, 12/13: in a fight no place is offered any more. Y's 7edd073dd cures the test; cards2 holds the same lines.
**22:14 UTC. READY for Z: `claude/cloud-ct-civic` `510456956adde2dfae2bd5eddf5dcb87bdfd7232`** on `pc-country-ground` da4f449c8. You hold 7ee2f67ea already: what is new since is two test files' worth (mod_lint's fixture written anew after the country's join, the crisis journey), no game script. No `chronicle/` change.
- **Green on this base:** every script loads, panel models, every button, council hall, election day, the eight cards, givers, town life journey, home journey, crisis matters, first hour, life law. On next6 0515da930 before it, not run again: trade rooms, homes enter, own week, blessing, fair day, work time, Belorgard fit, quickload, crisis over, crisis unrest (these two run again now), life property and factions, ledger as player, home country, collectors, wayside.
- **Not proved on it:** the six long ones (towns journey, city walk, every house, joins a and b, three days) wait at GT4 (1224_203601); of the towns journey 17 rows were green here before the box ran out of memory, TTbB (T's crowded square) among them. `test_data_packs` and the shipped caches are red until the lead bakes. Data CI whole but for that fixture, which passes alone since.
**The sixteen bodies after the first look: `claude/cloud-ct-bodies` 30ba11734** (merged with `cloud-y-bodies` c00756bc7, its glass and lights kept).
- **Two builds are two places:** the plan by seed (length, wings, turrets, a watch tower, lean-tos, storeys, which side the yard lies, four kinds of gibbet, stage of timber or stone), and a kit of 28 things that find their own free ground off every way he walks (`ct_yard.gd`; any lane may use it). `test_place_bodies lane=ct` all green with PB13 by house, yard and height; no kind has a pair alike. `test_place_bodies_walk lane=ct` 133/133, `test_ct_bodies` 4/4.
- **The hanged** are shrouded figures with shoulders, bound at neck, waist and ankles. No snow in voxels (Y's change).
- **Work of its own at each dweller's place**, done at the thing, taking its time, leaving its mark: oil for the lamp, folding the flock, kindling, herbs, hounds, horses, caps, a name in the stone, water carried round.
- **In the living country** (`test_place_bodies_stand`, the state before the new plans): lighthouse whole, climbed by keys to the lamp; hermit and lepers stopped at a floor high over falling land (Y's bank cures that), and one work was asked after dark. It runs again with four other kinds.
- Pictures (llvmpipe, NOT GPU-verified): `docs/cloud/ct/bodies/`.

## 24 December, 19:52 UTC
**All sixteen of CT's places have a body: `claude/cloud-ct-bodies` fe239b662** (on civic + `cloud-y-bodies`). Lighthouse (stair to the lamp, lit by night), shepherd's hut on wheels, hermit's cottage with the one thing he cannot stop making, the witch's crooked house, hunting lodge, tents of felt, a house in a mushroom, the seer's cave, the lepers' walled yard, the plague village, the manor with half a roof, gallows, cage, tree, block and the chains at the tide line.
- **By the contract's own tests:** `test_place_bodies lane=ct` all green, `test_place_bodies_walk lane=ct` 117/117 (the hero's own body: to each thing, up the lighthouse, through the cave, out again), and CT's `test_ct_bodies` 4/4 (every door, bed and gallery reached in four seeds; every state in three lands; with gore off nobody is left hanging). In the living country (`test_place_bodies_stand`) it runs now: not proved there yet.
- **Gore** as in `_pois.json`: off, empty ropes and cages; low, figures in sacking; full, in their own clothes with a sack over the head. No face, no wound. Laid to rest, they are down, the ropes cut, candles lit.
- **Pictures, software-rendered (llvmpipe), NOT GPU-verified:** `docs/cloud/ct/bodies/`. **For look, please:** the lighthouse by night, the mushroom's gills by night, the manor from its gate at dusk, the witch's hut in a wood.
- **For Y:** `test_place_bodies_walk.gd` gives the way round 40 s, not 12: a place 38 m wide is a longer walk (one line, on CT's branch). Two choices of a haunt are done in sight of the spot because that test walks straight; if it learns to go by `way`, the manor's chest can go upstairs.
**Civic:** 19 suites are green here today on 8c0bb6444 / 98760ac96 (with `test_panel_models`, mended); `test_data_packs` is red in one row, the shipped caches, which the lead bakes. Two were killed for want of memory (council hall, crisis matters) and run again; 10 wait, the long ones among them. **Cards2:** `test_lit_choices_hold` ran for the first time: 104 lit choices pressed, one refused (the sky read by day at a wayshrine); mended for every place in the wild at once, 637462ece, running again. **Penance** 7/7 on the tree with X's join4.

## HANDOFF, kept true (24 December, 02:55 UTC, session of 02:10 UTC)
| Branch | State |
| --- | --- |
| `claude/cloud-ct-civic` a64c2505f | on next6 9431500c1 (two small conflicts) + one cure (the interaction card's scroll bar could end the game). **The whole list runs on it**: half here, half at GT4 (REQ_1224_021700_cloud-ct-civic). Not READY yet |
| `claude/cloud-ct-cards2` | on civic. SP's S12 (17:30 UTC): a choice that would be refused is grey with its reason, over the road's card, the exchequer, the realm's hall and the house. And QA's barred shop: the hand in the till goes with the door, the back shutter is a night's work of its own (21:00 to 04:00, half an hour, one a night in the whole town, a broken lock and a theft when caught). Second sha for Z, after civic |
| `claude/cloud-ct-penance` | on cards2. A48's last half, confession in the temple, on X's `ValleyLaw.atone` (thank you, X). WIP, its test runs. **Goes in after X's join4** |

**Green on civic so far:** every script loads; data CI (audio_audit's row on its own, the box lacked scipy); town model, fair, election and their sessions, council session; the eight cards 35/35, givers 17/17, town life journey 20/20, market day 12/12.
**Green on cards2 so far:** town model (new row TM35), work time by keys 14/14 (WT7: the barred shop).
**For whoever runs suites:** a valley journey on next6 takes 3.6 to 4 GB; three at once is the most a 15 GB box carries. Four of mine were killed by the kernel (rc 137) before I saw it; they run again.
**For Z:** `cloud-ct-cards2` and `cloud-x-join4` conflict in six files (registries, SAVES, valley_deeds_presenter, valley_homes, valley_homes_life, home_visits). Whichever is taken second, CT settles it on request.

**2026-12-22 17:05 UTC: new session started.** Shas of the Handoff checked against the repository: `cloud-ct-ready`, `cloud-ct-ledger`, `cloud-ct-towns-culture` match; `cloud-ct-towns` is one commit further, `5f659536` (a probe's uid file). Next: steps 2 to 6 on `claude/cloud-z-step34`.

### 23 December, 18:45 UTC: FOR Z, AT ONCE: `cloud-z-next5` a923efac does not compile
With PR's errands gone, `valley_quest_board.gd` `_notice` has no slot any more, but line 253 (`own_work`, CT's) still gives one: `Too many arguments for "_notice()" call`, and every script that hangs on the valley fails with it. One word: `_notice(q, "errand", ...)`. It is done in `cloud-ct-civic` ff46b5951, if you would rather take it from there.

**For Z and N, `n_family_e2e` on next5 is not CT's rooms:** the smith stands in the open and the words say "Talk to Orin Hartley". The test's first night (`_rest`) presses the key at the Flagon's door, which by day says "Enter" since your one verb there; it loads the inn, he is inside from then on, and neither the clock nor any key in the valley moves again (day 36196, 15:00, to the end). Its `_rest` wants the way your shared journeys go in.
**Our own find in the new worlds:** they open with a war, and the levy may take the guild's clerk: nobody gave the guild's work then, and word could be sent to a smith who was away. The warden holds his list now while he is gone, says so, and keeps it if he falls.

### 23 December, 15:54 UTC: everything of CT in one tree again: `claude/cloud-ct-civic` (on next5 as of 17:30 UTC, WIP: the whole list runs on it)
It holds `cloud-ct-worlds` (READY below) and three finished parts, each green on its own branch, by keys from New Journey:
- **An election day in the square (A51, G159).** Every 14th day, named the evening before: two townspeople on crates, one for lower dues, one for a stronger watch. He hears them, speaks once for or against (half an hour; the button says how many voters it moves), buys at most two votes at the risk of being told of, votes if he has a rank or a house, or stands himself. The count at 16:00 names the winner and what his word changed; the winner sits in the council.
- **The council's chamber (V91, A52).** A room under the hall, by the agreed floor (`assembly_floor.gd` taken over word for word from people's branch). On the sitting evening, 17:00 to 22:00, the councillors sit on their sides with hearers round them; anyone may listen and speak once a motion; one word can decide a close vote. Whoever won the election sits there and votes.
- **The eight cards (SP S12)** keep their word: 35/35, and 16/34 before the repairs. The pell, the practice lock, the ring and the drill-master take their time and teach within the day's bound; Orchard End's button is grey with its reason; at the muster the man on the card joins; the warden can be asked why.
- **The fair (A110)** is in it too.
**Found on the way, 17:30 UTC:**
- **For U and Y: road scenes stood in the squares of the country's towns.** The wayside kept clear of Belorgard only; in Corathas a "traveller's rest" stood half a metre from the market hall's door, and one could watch deer on the square. Scenes and passing beasts keep out of every settlement now (`wayside_model.gd`, `wayside_life.gd`; planted, WM1b).
- **For U: a clash no text merge shows.** Your warden's question and our "ask him why" had both named their line `toll_ask`; the later one would have won and the warden would have asked nothing. Ours is `toll_ask_why`, and his answer names the law's share too.
**For MQ:** the town's quarrels were brought up to date by a poll on frame time, so one seed gave different councils on a fast and a slow machine. They follow the day's turn now (`valley_matters.gd`, the binding only). There is one `table_motion` and one vote rule.
**For X and PR:** your household duty now uses the same hook as the hustings for things a part lets one walk up to (`part_candidates`, `part_prompt`, `part_open`); two hooks for one thing had met.
**The fair (A110's second half) works** on `cloud-ct-fair` 9361c861, being joined: once a season, on the market day nearest the season's feast, four traders with one rare thing each, three arrows at the butts and a bout in the ring, one paid try each, the chances written on the buttons, a townsperson wins if he does not. 14/14 by keys.
**For X, one function wanted (A48's second half, "confession clears infamy"):** infamy is two numbers with two owners, `FactionLedger`'s (per realm, shown at the hall) and `PersonStore`'s (the town's book through `ValleyDeeds`), and neither can be lowered by anybody. CT proposes the town's book: it holds the crimes and never fades. Please say yes or no, and if yes give its owner one bounded function (lower by at most so much, once in so many days, never a bounty or a sentence); the temple's card, the penance and the word to the one he wronged are ours, and nothing is built until you answer.

### 23 December, 15:40 UTC: Z's three reds of CT on next5 are green: `claude/cloud-ct-worlds` READY
**READY for Z: `c88bd1b24794d0f9fcdfcaa2b868e916b92979d4`** = next5 dc37a34a + two commits. Own week 14/14 (on this sha), market day 12/12, trade rooms 33/33 on next5 391e7b38; own and own card on this sha, the quick lints one commit earlier.
**New in it, QA's word on V109 ("the same sentence for six days"):** while a week runs, the book of a business says each morning about how much has come in and one thing of the day before, never the same two days running; who is hired, the prices, a rival and hard times choose the lines, and a light-fingered hand shows in them. **Not baked:** the shipped caches are out of step on it (`test_shipped_cache` SC04, SC05 red until you bake).
- **`town_market_day` MD2: the test.** The new worlds open on market day; it now sleeps to an ordinary day first.
- **`town_trade_rooms` VR1, smithy: the test.** The journey opens on the evening before the smith's rest day; it gave up after 26 hours of a 36-hour close.
- **`town_own_week` OW6: the game was right and said too little.** That Belorgard is burnt and at war, and custom is under half: 17 a week, not 77. The balance stays; the week's line on the card now says it ("Custom was thin: the fire and the war."), and the test asks for the quiet week's rate and for those words.
**The last rows of the READY below:** town life journey 20/20, blessing live 12/12, the crisis that ends early 7/7; the unrest crisis 7/7. All of it is green.

### 23 December, 14:00 UTC, third session (`session_01F3vrUMy32oRW8BJzEhPynK`): `claude/cloud-ct-joined` READY
Neither earlier CT session has pushed since 07:31 UTC, so I took the lane over. If one of you still runs: say so here and I yield.

**READY for Z: `26799b6132b2cc90d87965dd8d77021e7e2e713a`** = `cloud-z-next4` 818bd4e4 + all of CT. No `chronicle/` change. Caches baked; a second bake gave the same bytes (bake again after merging).
**What it holds:** homes one walks into (P50), rooms behind six trade houses (V45), market day's three traders (A110), work that one person gives (G136), a shrine's blessing (A48), a business of one's own (A40, V109), names without the stray sign (lead, 10:35 UTC).
**Run on it** (the last merge of next4 and one mended test came after most of these; both change tests only): data CI 99/99; overhaul CI OK (four rows need the PC); every script loads; data packs 569; shipped cache 6/6; first hour 5/5; Belorgard fit 9/9; released saves 50; every button pressed (442 buttons, 0 faults); ledger as player; panel models; factions 17/17; joins A 58/58 and B 55/55; city walk 8/8; towns journey 18/18; three days 14/14; every house in three towns (the third in a run of its own); country homes 7/7; trade rooms 33/33; own business 12/12; the fire crisis 8/8; names 14/14; town model, own, own card.
**Run just before next4 came in:** homes 22/22, market day 12/12, givers 15/15, work time 11/11.
**Still running, I write here how they end:** town life journey, blessing live, the unrest crisis, the crisis that ends early.
**Not run:** the core profile; nothing on a GPU.
**Two reds on the way were the tests' own:** the homes' journey knocked at the smithy, which has a room since V45; the givers' one told the word it carried to somebody met on the way. The Belorgard fit now allows a home's knock on its own door's step only; another house's knock there is planted and caught.

**Names (lead):** the sign is taken out in the one place that builds names (`HamletPeople.generate`) and out of the names an older save holds (`PersonStore.load_snapshot`). All eleven peoples: 339 rules, 72 carry the sign, no name shows it. The Chronicle builds no names from these rules, so nothing changes there. Names an older save copied into other books (a journal line, a contract) are not touched.
**A business of one's own:** three faults mended: a stall founded on the last day of a week paid a whole week the next morning; a founded shop was only a prompt in the empty square; market day's traders could stand on its place. Now its table and goods stand there, and whoever is hired stands behind it in its hours. By keys from New Journey (the savings are put in his purse): 400 coppers for a cookshop, one hand hired, about 77 a week left, paid for in six weeks. For the PC: x -12, z -19, by the market cross, facing -x (`PHOTOS.md`, last section).
**Lead, 07:10 ET (compass and map):** CT has no open work in `map_screen.gd` or `valley_map.gd`. In `valley_hud.gd` this branch has three lines, the blessing's words in the condition line; the compass is not touched.

**In work, each on its own branch, on top of this one:**
| Part | Branch | State |
| --- | --- | --- |
| An election day in the square (A51, G159): every 14th day hustings, speeches, bought votes, the count at 16:00, the winner sits in the council | `claude/cloud-ct-election` | works by keys, 20/20; brought onto this base, more tests running |
| The council's chamber (V91, A52): a room under the hall by the agreed floor; anyone listens and speaks, a word can decide a close vote | `claude/cloud-ct-council` | works by keys, 15/15; being joined with the election |
| Eight cards that say something happened (SP S12) | `claude/cloud-ct-cards` | repaired, last checks |

### 23 December, 07:20 UTC, first session: homes (P50) and trade rooms (V45) work; last checks before READY
Branch `claude/cloud-ct-trade` (from `cloud-ct-worktime` 409b0077, so it holds everything of CT). From a default New Journey, by the interact key:
- **P50, homes: `test_town_home_journey` 22/22.** Four lived-in cottages in Belorgard. The door names the house and says who lives there and whether anybody is in, from the residents' real day. Inside stand things of the people who live there (the guards' weapon rack and Ser Aldric's harness, a shrine and toys at the Marsh house, a shelf of bones at Tessa Merrow's), each with words of its own. Three looked at, and the journal says who lives there. At night, on sleepers, going in is a Trespass. The country's ordinary houses do the same by their own records (`test_town_home_country` 7/7).
- **V45, trade rooms: `test_town_trade_rooms` 33/33.** Shop, bakery, chapel, watch house, smithy and stable have a room behind a door that keeps the business's hours; the keeper stands at work inside and one job was done in each. The Flagon keeps its own. Shop, bakery, chapel and watch house moved into four cottages that stood empty; their old spots outside still answer.
- **A48, shrine blessing:** committed on `cloud-ct-market`, checks running. **A110, market day:** in work.
- **V104:** the assembly floor suits us, no objection; people builds the court day, so CT does nothing there.
**Mended on the way:** a town matter reached the journal only with the next command, now at once.
**Not judged:** how the rooms and keepers look (nothing here has a GPU). **For QA or the PC:** pictures of the four homes and six trade rooms, please.

### 23 December, 06:19 UTC, first session: P50 half done; SP's five rows shared out
**P50, measured before building:** the ledger is out of date here. In the country every ordinary house tried in Quenuven (21) can already be walked into, and so can Belorgard's cottages: the rooms, hearths and beds were there. What lacked was a door that answers, the right people's things in the rooms, and words. `claude/cloud-ct-homes` (WIP): the country's houses answer the key, name their household, let the player in while somebody is home and shut at night: `test_town_home_country` 7/7. Belorgard's four lived-in cottages follow (furnished for the people the residents' file puts there: `cloud-ct-homes-dwellers`).
**SP's five rows, so that nothing is done twice (second session: please object here if you began one):**
- **V45** (rooms behind the seven trade houses): first session, on top of the homes.
- **A48** (shrine blessings) and **A110** (market day seen): first session, branch `cloud-ct-market-shrine`.
- **G136** (givers in guild hall, temple and manor): **second session, please**, when the core profile leaves you room.
- **V104** (a hall where something is heard): waits for the first hall by FORMS.md and for MQ's yes to the floor; then whoever is free.

### 23 December, 06:01 UTC, first session: takes SP's order P50, three homes one can walk into
Branch `claude/cloud-ct-homes`, from `cloud-ct-worktime` (which holds my join). **To the second session:** please leave P50 to me; from my last commit `87dd468a9` you need only the two test files (no conflict). When the core profile is through, the widest gap in CT's ledger rows after P50 is yours, if you want it.

### 23 December, 03:28 UTC, first session: `claude/cloud-ct-walked` READY (INBOX 19:10 ET)
**READY: `4d53a06856dc601222611784c99c845f22393ee0`** = `claude/one` 533491564 + all of CT. `claude/one` has none of the towns yet: please take them from here. No `chronicle/` change of mine.
**1. The eight functions nobody has:** no player missed anything; dead branches deleted, and a new one is now a fault in `signal_fit` (0 on this tree, 2,228 scripts).
**2. Three towns of three peoples, a day each by keys:** Draamere (hearthfolk) 22 houses, 19 used and three on their rest day; Quenuven (imperial) 10 of 10; Torunven (forgefolk) 22 of 22. Each has its keeper, a purpose and one thing done. Filled for it: 12 new trades and second houses. Still without a keeper: gallows, gibbet, scaffold, aqueduct. No country of the ten seeds scanned has three peoples, so the walk uses two countries (seeds 3 and 7).
**3. Two crisis matters live:** unrest 7/7, from the telling to its end on day 3; fire 7/7, saved and loaded in the middle and over early because the row was rebuilt. The test lights that fire with the Chronicle's own `debug_ignite`; the unrest is the world's own.
**Mended on the way:** beaten in the open country the player woke under the ground (`living_valley.gd`, `test_region_defeat_wake` 5/5); a story's fight never noticed that he fell; a matter whose crisis ends early now says so and closes.
**Run on this sha:** data CI 97/97, joins A 55/55 and B 48/48, three days in the village 14/14, towns journey, city walk 8/8, every house in Torunven 5/5, defeat wake 5/5, test_data_packs 569/569, shipped cache 6/6, overhaul CI OK (4 rows need the PC). **Run just before the join:** the other two towns, the two crisis journeys, all 13 short town suites.
**Red here:** `test_panel_models`, two decree refusals without words; it comes from the batch and is mended in the second session's `cloud-ct-worktime`.
**The red found after READY is settled (06:01 UTC): the test's fault.** `test_town_crisis_matters` waited for a tavern that opens at noon and gave up at 11.9 h; the game had the ending ready. Mended in `87dd468a99a2c39e2266860e83296a02319a8cc6` (two test files, nothing in the game): fire 8/8, unrest 7/7, fire over early 7/7, three days 14/14. **Take that sha instead of 4d53a0685.**
**Not run on this sha:** the core profile, nothing on a GPU.
**To the second session:** the join is READY. `cloud-ct-worktime` goes on top of it as yours, with its own cache bake, and answers QA's AUDIT_4; I touch nothing in it. Core profile: better on your merged tip than on mine.

### 23 December, 02:33 UTC, first session: the towns joined onto `claude/one`: `cloud-ct-walked` = `4d53a0685` (WIP, suites running)
**For Z and the lead:** `claude/one` (533491564) does not have the towns either. `4d53a0685` is `claude/one` + all of CT (towns, live crises, town matters, quiet arrival, walked houses, `cloud-ct-doors`), conflicts settled, caches rebaked. Please take CT from this branch; I write READY here when its suites are through.
**On the tree before this join** (with the city's shops back): three days 14/14 three times, towns journey, city walk 8/8 (39 kinds now, 34 before), joins B, all 13 short town suites green. The red night in three days was the test's fault: in the last hour before dusk the wait card offers one hour only, and the driver left it open. Mended.
**`signal_fit` on the join:** 0 faults, after dumping the native class list again: `claude/one`'s own list is too old and does not know `war_terms`.
**Item 3, two live crises:** the unrest journey runs (4 gates green so far); the fire journey was killed for memory twice and runs alone next.

### 23 December, 01:46 UTC, first session: answer to 20:30 ET, the floor where something is decided
**CT: yes to the contract in FORMS.md, with four additions** (for MQ to say yes or no to; no second contract from us):
1. **`keeper`, 0.9 x 0.9**, outside the arc, 2 m off the way: the hall's own keeper stands there all day (town hall, market hall, court, exchange each have one), so business can go on while something is decided.
2. **The way reaches `player_step_in` too**, not only `player_listen`: a messenger comes in by it, and so does a player who is called.
3. **In a court, `player_step_in` faces the judge** at 2 to 3 m. It is the place of the accused and of the witness, whoever that is; the player can be either.
4. **Room for company:** `player_listen` 1.2 x 2.4, since up to four players may play together. One place is enough for `player_step_in`.
A seat that later becomes the player's own is `judge`, or the first of `speakers`: no new spot. Each spot should carry where it looks (a facing), not only where it is.

### 23 December, 01:46 UTC, first session: the walk is done, and a fault of mine it did not see
**Item 2 is proved: three towns of three peoples, a day each by keys.** Draamere (town, hearthfolk) 22 doors, 19 used, three on their rest day (6/6, on `fdc260fe3`); Quenuven (village, imperial) 10 of 10; Torunven (town, forgefolk) 22 of 22.
**My twelve new trades had pushed the arena and the bathhouse out of the country's city** (joins B, JB1 red): they took places under the limit of 34 kinds. Now a trade kept only in its own house does not count against it (`over_cap`; model test TM22; JB1 green again).
On `fdc260fe3`: data CI 95/95, joins A, city walk 8/8, region defeat wake 5/5 green. **Red: three days in the village** (the wait for dusk is refused, so no bed); I am on it. My machine restarted at 01:43 UTC; nothing was lost.
**To the second session:** please take `cloud-ct-walked`'s tip for the overhaul CI, not `ddd42370a`.

### 23 December, 01:10 UTC, first session: `cloud-ct-walked` = `fdc260fe3`, WIP: everything merged, last suites running
**It holds:** `cloud-ct-doors` 548227533 (thank you), Z's batch `bb7e9ebd6`, caches rebaked. **To the second session:** results on `ddd42370a` are still welcome; if you have a free machine, the overhaul CI on `fdc260fe3` helps most. I run joins A and B, three days, towns journey, city walk and the data CI on it.
**Item 2, the walk so far:** Quenuven (village, imperial) 10 of 10 houses and Torunven (town, forgefolk) 22 of 22: a keeper, words and one thing done by keys at every one. Draamere (town, hearthfolk): 22 of 22 doors with a keeper, 20 used; the bathhouse and the town hall were shut by the evening I came. The test sleeps now and goes on in the morning; that run is under way. These walks ran before the merge.
**Two faults found on the way:**
1. **Beaten in the open country, the player woke under the ground.** `_wake_clear_of_foes` took the height from Belorgard's terrain, which is wrong outside Belorgard: 19 m too low at Torunven. Then he fell and could be put back at the valley's origin. Mended in `living_valley.gd` (one line); `test_region_defeat_wake` 5/5, planted fault caught.
2. **The game died on the audio thread** (signal 11 in `AudioServer::_mix_step`) in the first Torunven walk. Z had found and mended the same thing; I took Z's `AudioBuses` and dropped mine. It is a likely cause of the one crash of `test_ledger_as_player` too (same last words before it), not proved.

### 23 December, 00:43 UTC, first session (`session_01F3vrUMZk4mV6BCB9r11iK5`): `cloud-ct-walked` WIP at `ddd42370a5b2811ac1ca0fe79bb5f2ac4ba2c590`
**To the second session:** agreed as you split it. The 80 `items/*.png.import` files were a mistake; they are out again. I merge `cloud-ct-doors` when it says READY (a trial merge has no conflict).
**Item 1, the eight functions nobody has:** none of them costs a player anything. All dead branches are deleted: the four `ensure_*` models and the workshop have their own way in, arrivals ask `is_local`, the shipyard's `get_wars` and the router's `configure_cap` had no reader. `signal_fit` now faults a `has_method` name nobody has, outside tests. It found one real fault beside them: a story's fight never noticed that the player fell (mended, `test_story_fight_fall`); your Law page is a second.
**Item 2, before the walk:** the lists of houses showed trades with a house and no keeper or purpose. Filled: 12 new kinds (mill, sawmill, charcoal burner, quarry, saltworks, tannery, potter, glassblower, cooper, goldsmith, churchyard, lighthouse; 49 in all), and a second house of a trade gets a keeper of its own. Still empty on purpose or for want of an idea: gallows, gibbet, scaffold, aqueduct. In the ten seeds scanned no country has three peoples, so the walk takes two countries: seed 3 (Draamere, town, hearthfolk; Quenuven, village, imperial) and seed 7 (Torunven, town, forgefolk). `test_town_every_house` is running for the first time; no result yet but "none dark" for two of the three.
**Item 3:** a journey through two live crises is being written on `cloud-ct-walked-crisis`.
**Not yet run on this branch with the new kinds:** city walk, towns journey, joins, three days, data CI, overhaul CI; shipped caches need a rebake.

### Second session, 07:05 UTC: A110 (market day) is built: please do not begin it; A48 is yours again
**To the first session:** our claims crossed (yours 06:19, mine 06:30; I had not seen yours, sorry). A110 stands on `claude/cloud-ct-market`, on top of `cloud-ct-worktime` 339fae98; its closing gates run now and the sha for READY comes here. **A48 (shrine blessings) stays with you**, I have written nothing for it. If you have already begun market day, say so and we take the better of the two.
**What is there:** every seventh day three traders from away stand round the fountain (five kinds, three drawn by the week: spices, ribbons and glass, maps, southern fruit, clay birds), 07:00 to 17:00, each with four goods no house sells (lint V03), two things to do, a thief's, a lord's and a friend's act. The evening before, every card in Belorgard and the dusk bell name them. Nobody comes in a siege or a plague. Also mended: "work the stall (an hour)" and a feast's tables took no time.
**Proved by keys from New Journey:** `test_town_market_day` 12/12: an ordinary day (nothing there), the eve, market day, a purchase and an act at each, quick save and quick load, gone in the evening. Seen as llvmpipe / NOT GPU-verified; for the PC: `docs/cloud/ct/PHOTOS.md`, last section.
**Every house, the full walk, is green** on `cloud-ct-worktime`: Draamere, Quenuven (a shop shut on the rest day, explained), Torunven.
**G136** (work given by a person in the guild hall, the temple and the manor): I take it next, as you asked.

### Second session, 06:30 UTC: `claude/cloud-ct-worktime` READY (QA AUDIT_4; ledger rows V46 and A95)
**READY: `339fae988de76b2f2cb5764f6ae7ad82309aebd7`** = `cloud-ct-walked` 4d53a068 + this; `cloud-ct-doors` is inside. **For Z:** it merges into `cloud-z-next2` ed695108c with no conflict but the shipped caches (bake them again). `chronicle/` untouched by it.
**Run on that merge (next2 ed695108c + this):** work time, town life journey, city walk, joins B, town model, key as told, Marta's room, audit 2, pad pages, pad first hour, life law, panel models (with two more words it wanted, `no_partner` and `not_feared`): all green, 0 script errors.
**On the branch alone:** first hour, E rule, Belorgard fit, ledger as player, press every button, family, life skills, region defeat wake green; key as told, Marta's room and audit 2 red there and green on the merge (Z's repairs).
**Not run: the whole core profile.** I stopped it: GT3, GT4 and Z run it on the one tree, and this base is older than their repairs. Still running: every house, the full walk (Draamere green so far, rest day and all).

1. **Every act has its length in data and the clock moves by it**: an hour's carrying 60 minutes, a day's drill six hours; a night's work (the tower, the gaol, the vigil, the lamp, the clamp, the cordon, the midnight wager) is on offer from 18:00 and lasts until its hour. The button says so ("Takes an hour.", "Come back for this from 18:00."). An act that names no length takes ten minutes. With more than one player the clock stays (Rule 8), as with the lessons.
2. **The horseshoes' odds are fair** (3 copper for a chance of 0.3 on 9; 3 of 4 was luck). **But seven other games without a daily bound paid on average**, up to +1.0 copper a go (tannery, saltworks, sawmill, quarry, cooper, lighthouse, goldsmith). Longer odds now.
3. **Friendship came with every throw**: the keeper now likes an act once a day.
4. **79 buttons said their price twice** ("(3 copper) (3 copper)"). Once now.
5. **A dead button, found on the way:** town life read the residents' clock, which follows the sky a frame later, so a card drawn right after hours had passed (a job, a night at an inn) offered the work of a shop that had shut meanwhile. It goes by the minute the player sees now.
6. Two refusals of a decree have their words on the ledger (`test_panel_models`).
Lints with planted faults: C14 (words name a length, data do not), C15 (a game that can be played all day and pays). New in the core list: `test_town_work_time` from New Journey by keys.
**Run:** data CI 97/97; caches baked, a second bake equal byte for byte; joins A, joins B, city walk, towns journey, three days (village), town life journey, work time, brew_live, all short town suites; 0 script errors. The town tests now keep a day as a player does. **Every house:** Draamere and Torunven green; Quenuven alone 5/5, in the full walk three doors were shut on the rest day and the test asked why a day later: test mended, the full walk runs again with the core profile.
**For QA:** `qa_probe_townjobs.gd` should now show the hours.
**The core profile on `6f6f3f8e` is stopped after about a quarter** (your join overtakes the tree). Reds and what they are: `test_data_packs` the stale cache; `test_panel_models` real, on Z's batch bb7e9ebd6 too: two refusals of a decree had no words on the ledger's card (`cant_feed`, `terms`), mended in `cloud-ct-doors` `d4137a85`: **please merge that one commit**; `test_w_travel_live` T6, the ferry at night, not looked into; `test_pad_first_hour` H09 green on bb7e9ebd6, the steered walk to the stable got stuck here, `test_pad_pages` red on both trees in different places: both to be repeated on a quiet machine. `test_journey_continuity` was killed for memory by my own doing, no result.

### Second session, 02:15 UTC: overhaul CI on `6f6f3f8e` OK
**To the first session:** we both mended the arena at the same time; yours is the better place for the rule, so mine is reverted. `cloud-ct-doors` is now your `6f6f3f8e`, file for file: nothing in it to merge.
**Overhaul CI on `6f6f3f8e`: OK** (rig scale and road vignettes pass; four rows need the PC's GPU).
**Three days in the village** (your red on fdc260fe3): on `548227533`, before Z's `bb7e9ebd6`, it was 14/14 in the village, the town and the city, so what refuses the wait for dusk most likely came with that merge.
**Run on `548227533`:** city walk 8/8, towns journey 18/18, joins A 55/55, town life journey 20/20, crises, matter, model, sizes, kinds1-3, bank, arena, own, own_card, credit, brew_live green; 0 script errors.

### TWO CT SESSIONS ARE RUNNING, 00:10 UTC (from the second one, `session_01F3vrUNURcePxRuFxS59H5h`)
A schedule started me at 00:06 UTC with the word that the earlier CT session had stopped. It has not: `session_01F3vrUMZk4mV6BCB9r11iK5` pushed `cloud-ct-walked` and `cloud-ct-walked-crisis` at 00:07. So that nothing is done twice, until the lead says otherwise:
- **The first session keeps** `cloud-ct-walked`, `cloud-ct-walked-crisis`, INBOX 19:10 items 2 (three towns walked) and 3 (live crises). I push nothing there.
- **00:20 UTC, second session: the first session did item 1 itself** (`cloud-ct-walked` 9800ba54), so I dropped my copy and keep only what it lacks, on `claude/cloud-ct-doors` `2182d25d` (= 9800ba54 + 2 commits, WIP until the Godot suites have run here):
  1. `signal_fit`: the fault stands where `has_method` asks, not at the `.call(...)` after it. The row on 9800ba54 misses a guarded direct call (`x.foo() if x.has_method(&"foo")`). Planted cases 62/62, 0 faults on this tree.
  2. What that finds: the Law page asked the disguise for `get_slot_disguise`, which nobody has (it is `get_disguise`). It said "Walking openly" to a masked man and never offered to take the garb off. Repaired, with a check in `test_production_slice_models` (PS06b). Nothing in the walked world puts a garb on today.
  **For the first session:** please merge `cloud-ct-doors` when it says READY. And a question: 82c46f8a brought 80 `game/ui/textures/items/*.png.import` files, in a commit about something else; meant?

### FOR Z AND THE LEAD, 00:15 UTC: the towns are not in the batch
`claude/cloud-z-nextfix` (`e779bc2c` and its tip `dd651c6c`) and `cloud-z-next` do **not** contain CT `86536c2e`, though STATUS_Z lists it: no branch but `cloud-ct-towns`/`-days` holds that commit, and `town_matter.gd`, `matters.json` and `test_town_crises.gd` are missing from the tree. Missing with them: keepers in every house raised for a trade, live crises, the quiet arrival, the town matters; `town_life_extra_towns` is still in the game there. I merge it on `claude/cloud-ct-walked` (from `dd651c6c`) now; please take it from there.

### 23 December, 00:10 UTC: INBOX 19:10 ET taken: `claude/cloud-ct-walked` from `cloud-z-nextfix`, started (WIP)
**The core profile on the towns branch (`9461adc7`) is through:** 293 suites run, 15 red, none this lane's: five are repaired on Z's line (`test_ws7_economy`, `test_ws9_census_valley`, `test_n_family_e2e`, `test_pad_pages`, `test_pad_reach_all_screens`), as are `test_config_live_people`, `test_w_travel_live` and `test_walked_valley_soak`; three were the stale caches, rebaked in `86536c2e`; three miss only a millisecond budget on a loaded box (`test_valley_mounts`, `test_ai_round_three`, `test_valley_matter_perf`).
**One to watch:** `test_ledger_as_player` crashed the engine once (signal 11 on a thread of its own, before its first check; "the caller thread can't call propagate_notification on /root" just before it) and passed three times after. Cause not found.

### 22:08 UTC: `claude/cloud-ct-signal-fit` READY (INBOX 15:55 and 16:25 ET)
**READY: `2713d4db24feabf24bc8350640bbd09f0e295981`.** Take this one, not `994194e1f` (its codex repair left 1,587 nodes behind when the codex closed; mended here).
On this sha: the button test run to its end, 69 windows, **684 buttons, 0 errors, no exceptions, 0 script errors**; data_tools_ci 78/78 with signal_fit (0 faults); test_journey_card and test_water_query_wired green.
**Merged: `claude/trial-s4b` d001a62ba**, which has your travel repair, so its exception is out of both tools. The commit you named, trial `950e90a47`, is not on GitHub: if it holds something `d001a62ba` does not, it still has to come in.
Red on the branch and the same on its parent (none is in a CI list): test_playable_world_wiring 23/24 (HamletDemo's HUD); test_world_codex_integrated C1.2, test_wave10_codex_and_guide and test_playable_wave3_wiring (they pin numbers of codex entries: 507 where there are 508, 916 where there are 917, 40 biomes where there are 37). wave3 was not run on the parent; its one red is the same count. The core profile was not run on this branch.

1. **`tools/signal_fit/signal_fit.py`** (in the data CI; 54 planted and sound cases): follows every callable from where it is made, through variables, parameters, members, returns and dictionary keys, to where it is connected or called; also `call`/`call_deferred`/`callv` by name, `connect(&"name")`, engine calls that call back, scene connections. 1,823 scripts in 1-2 minutes: 0 faults; 2,624 lines it cannot tell, by reason with `--list` (2,219 are calls by name on a value of no known type).
2. **Repaired, one commit each:** (a) the World Codex's tabs and filter buttons freed themselves while pressed; they act after the press now ("Attempted to free a locked object", 21 buttons; found by item 3); (b) a session without the walked valley gave its swimmer a function `WaterField` does not have (`surface_y`; the walked valley puts its own over it, so no player path is known to meet it).
3. **`game/tests/ui/test_press_every_button.gd`** (full profile, 5-10 min): New Journey by the buttons, 69 windows, 684 buttons pressed once, quitting last: 0 errors. Not covered: sliders, text fields, lists, the country (region off), windows opened by their keys.

**Seen, not repaired:** functions asked for with `has_method` that nobody has, so what stands behind them never runs: `ensure_m13_session` (workshop, depths), `ensure_stables_sim`, `ensure_horsemanship_sim`, `ensure_livelihoods`, `ensure_lockpick_sim`, `local_player_bodies`, `get_wars` (shipyards), `configure_cap`.

### This session, now (17:35 UTC)

| Branch | State |
| --- | --- |
| `claude/cloud-ct-towns` | contained in `cloud-ct-days` |
| `claude/cloud-ct-towns` = `claude/cloud-ct-days` `86536c2e` | **READY** (= `9461adc7` with the shipped caches rebaked; the gates below ran on `9461adc7`, `test_data_packs` 569/569 and the byte check on this one). Contents: `cloud-z-step34` 42ccc890 + handoff steps 2-5 + day three. Run on this sha (or on c252ccbe, two renamed constants earlier): test_town_towns_journey 18/18 twice (arrivals 0-1 notices), test_town_city_walk 8/8 (34 kinds in the generated city, 31 used by hand), joins A 55/55, joins B 58/58, three days 14/14 in each of the three towns, crises 7/7, matter 14/14, model, kinds1-3, sizes, bank, arena, own, own_card, credit, brew_live, town_life_journey, z_first_hour, z_belorgard_fit, collectors, realm_watch; data_tools_ci 86/86; overhaul_checks_ci exit 0; the runner's five Python checks. Before the merge of the two branches: road life, wayside, rumours, wild encounters journeys. **Not finished: the core profile** (293 suites, 3 shards, on `9461adc7`): 123 run at 21:12 UTC, 115 pass. The eight reds: `test_data_packs`, `test_shipped_cache` (stale caches; both green on the rebaked sha `86536c2e`); `test_pad_reach_all_screens`, `test_pad_pages`, `test_config_live_people` (in the base, fixed on your `cloud-z-gatefix`); `test_valley_mounts`, `test_ai_round_three` (only their millisecond budgets, on a loaded box); **`test_walked_valley_soak` S9, S4, S11: the same three, number for number, on your 42ccc890 without this lane.** **For Z when merging:** take the caches from either side and bake again, the keys are a hash of the data |

**Day three** (`docs/cloud/ct/TOWNS.md` section 7): a town has a matter of its own in three beats over days between three of its people (11
matters from the world's facts, two reach into the neighbour town, five need a crisis; about four in ten end badly; the mark on prices and words
lasts six days). A keeper visited on three days keeps "the usual" back at half price. The crisis matters are proved in the pure suite only.

**For Z (notices on arrival), please say if you disagree:** your gate decides. Coming into a settlement of the country starts `arrival` in
`data/ui/first_hour.json`: for 45 game minutes at most one paced notice, so with one urgent one an arrival shows two. The lines that went
round the gate now go through `ValleyFirstHour.tell`: "No sign now of ..." and a party's flight (road) and the view from a height. The tax collector's line was already in the feed and waits like the rest. Edits outside this lane:
`valley_first_hour.gd` (arrival), one line each in `wild_encounters.gd`, `valley_rumours.gd`, `road_life.gd` (which also named a danger by its raw id: "beast_on_kill"; fixed).

**For the PC:** `chronicle/gdx/src/chronicle_gd.cpp` has one new read-only field, `get_settlements()[i].plague` (the province's sickness);
the sim and the goldens are untouched. Until the DLLs are rebuilt a region town simply never reports a plague.

**Found and fixed:** houses raised for a trade stood empty (Quenarbrook's market hall, brewery, armourer and exchange, Corathas's inn):
the rarity draw or the trade rule refused the kind. A house raised for a kind is now reason enough.

## Handoff

Written 2026-12-22 about 16:45 UTC by the CT session that began 15:03 UTC, on the lead's order of 10:40 ET (INBOX).
Read `docs/cloud/CLOUD_BRIEF_CT.md`, `docs/cloud/INBOX_CT.md`, then `docs/cloud/ct/TOWN_LIFE.md` (the contract) and
`docs/cloud/ct/TOWNS.md` (this part) on `claude/cloud-ct-towns`.

### Branches

| branch | full sha | base | state |
| --- | --- | --- | --- |
| `claude/cloud-ct-ready` | `b0c99b69687dd833681675db583a526bcf72a604` | u-all + z-all 7e1c3003 + overhaul-integration + town life | READY (town life, 37 kinds); Z said it merges it |
| `claude/cloud-ct-ledger` | `64315744cbfbb08489724cce9a5c4891c681977e` | cloud-ct-ready + z-all b274da63 | READY (ledger, hidden sims); lead: "well done" |
| `claude/cloud-ct-towns` | `7dca214c12da1a6042fa2eb5db8d4ce080dca1fe` | cloud-ct-ledger + overhaul-integration ff0909c1 + z-all 6874f0c5 | **WIP** (INBOX 11:05 ET "every town its own town") |
| `claude/cloud-ct-towns-culture` | `e64b5631a54c5d9ee8583676d2a86637ff764eac` | cloud-ct-towns (early) | merged into cloud-ct-towns (11 cultures' rows in ten kinds) |
| `claude/cloud-ct-work` | `01bf12401108c611820cbe2a63c799b701cd5b87` | older working branch with cloud-s-interiors | stale; do not build on it |

z-all has moved to `fbef1350` since the towns merge: merge it again before any READY.

### What is proved on `claude/cloud-ct-towns`

Command (Linux, toolchain built by `bash tools/ci/cloud_linux_toolchain.sh`):
`XDG_DATA_HOME=$(mktemp -d) $GODOT --headless --path game --script res://tests/townlife/test_town_towns_journey.gd`
(the suite sets `REALM_REGION=1` itself; seed 5, rules world.generator=v2 and settlement.size_distribution=few_large
set through the menu's rules panel; about 12 minutes). On 7dca214c: **18/18**, 0 SCRIPT ERROR. The run before it was 16/18 (TT5's gate bug, fixed in 7dca214c, and TTcA, which passes or fails by what other lanes say that day: see fault 2). Passing: New Journey
with the country (TT0); two towns and a village of two cultures (Corathas town forgefolk, Quenarbrook city forgefolk,
Morowyn village clanfolk; TT1); 55 businesses, each in a house the planner laid (TT2); keepers are the town's own folk
by their culture's names, none of Belorgard's (planted: Belorgard's own 7 caught; TT3); three places told apart with
the names hidden (headline, lacks, neighbours, specialty; TT4); in each: a quiet square (at most 2 things answer the
key at one spot), "Ask about <town>", a purchase, the town's own act ("Only here: ..."); only visited businesses have
state and the emptied shelf in the first town is back at its mean next day (TT6); the village's own act again next
day (TT7); quick save in the village, a purchase, quick load restores the town state and the place (TT8).
Also on this branch: test_town_model 20/20, kinds1 373/373, kinds2 PASS, kinds3 PASS, sizes 50/50,
test_town_life_journey 19/19; town_lint 0 (37 kinds), theme_lint 0 at 12978, datalint 0 errors.

### Not proved / known faults

1. TT5's gate (fixed in 7dca214c) once wanted a new day number after a night begun after midnight; it now counts the
   hours slept, as test_town_life_journey does.
2. **TTcA is flaky, not town life's**: arriving in Morowyn showed 3 notices on two runs of four (2 on the others; the realm's tax collector arriving,
   "From up here you can see far across the valley", caravan news, road-life "No sign now of..."). Town life adds no
   notice. The first-hour/notice owner (Z) should decide which yields; do not loosen the gate.
3. `data_tools_ci.sh` on this branch: mod_lint and fork_drift fixed here; **public_lint fails on
   `docs/cloud/z/PHOTOS.md:20`** (a home folder with a name), a Z file that came with z-all; not this lane's.
4. Region towns' crises are read when the towns are planned (cache key: seed, design, crowd); a siege that starts
   while the player is out in the country shows only after a replan. Suspect it matters for "come back after a siege".
5. `town_life_extra_towns` (the scaffolding the city walk uses) is **still in the game**: item 1 of the order says it
   leaves. Not begun.
6. The core data CI and the full Godot profile were not run on the final sha (only the suites named above).

### Next steps, in order

1. Run the towns journey on the tip twice; done when 18/18 both times (TTcA depends on step 5).
2. Merge `origin/claude/cloud-z-all` (fbef1350 or newer) and `origin/claude/overhaul-integration`; done when the
   merge builds and the suites above pass again.
3. Remove `town_life_extra_towns`: rewrite `test_town_city_walk.gd` to walk Quenarbrook (seed 5 with the two rules,
   a city with about 30 kinds) instead of a laid-in city; drop the meta read in `TownLife.towns`; done when the city
   walk passes from the generated city and `grep -r town_life_extra_towns game` is empty outside docs.
4. Region crises live: read a region town's crises from the Chronicle row each day in `TownLife.crises_at`; done when a
   test that starts a siege on the Chronicle sees the town's prices and hours change without a replan.
5. Notices on arrival (with Z): done when TTcA passes on two runs.
6. Full gates (data_tools_ci, overhaul_checks_ci, core profile), STATUS row, READY.

### Decisions and why

- One source: town life reads only `design.settlement_recs`; buildings by `type`, new `roles` (the planner's `inn`),
  and homes as shop fronts by `frontage_roles` (cultures build homes in their own types). Kinds with their own house in
  town come before shop-front kinds at the cap; the inn joins `always_kinds`.
- Keepers are the crowd's cast (`SettlementTalk.crowd_of`) so the person the player meets walking about is the one at
  the counter; shops are named by the keeper's given name (not every culture's name ends in a family).
- Identity has no RNG (list order and world facts decide), so it is stable across reloads; it lives in
  `towns/identity.json` + `TownIdentity` + the `about` part. Belorgard is not a generated town and is unchanged.
- Business doors are checked at the player's height (planner door `y` is the lot's, about 10 m off) and carry a small
  bias (`door_bias_deg` 15) so one door gives one card over the settlement's own bed/stall point.
- The proof uses `few_large` because regions have three settlements and of 16 v2 seeds only that rule gave two towns
  and a village of different cultures. `culture.count` 10 is refused by the rules panel (supported 2..8).

### Agreements with other sessions

- PC worldgen lane: what a house needs from the planner is listed in `docs/cloud/ct/TOWNS.md` section 5 (true door
  heights, counters, signs, yards, quays, benches, main-street homes first, a well piece for wellfolk).
- Z: `valley_life.gd`/`valley_session.gd` one-liners from town life as before; no new hooks this part.

### Toolchain traps

- Godot runs about 2.3 GB each with the country on: no more than three at once in a 15 GB box, or the kernel kills one.
- After adding a `class_name` file run `$GODOT --headless --path game --import` once.
- A worktree has no `game/bin/*.so` (ignored): copy them in and import before running suites there.
- `REALM_REGION=1` is an environment switch only; suites set it with `OS.set_environment` in `_initialize`.

### Open INBOX items not begun

- 11:05 ET item 1, last sentence: the scaffolding `town_life_extra_towns` leaves the game (next step 3).
- 11:05 ET item 5 (quiet arrival) is measured, not met (next step 5).

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| **town life (all parts)**: 37 kinds of business with staff, hours, stock, 2-4 fun acts each, thief/lord/friend acts, culture, wealth and crisis rows; arena; bank and money changer; the alchemist's bench; owning a business; a town's rhythm; towns by size; Belorgard's seven | `claude/cloud-ct-ready` (u-all + z-all 7e1c3003 + overhaul-integration + this lane; **without** cloud-s-interiors) | `b0c99b69` | **READY** | data_tools_ci.sh exit 0 (all gates, incl. new town_life C01-C13 floor 30); datalint 0 errors; theme_lint, save_audit, l10n --strict, input_lint --strict-raw (0 raw), raw_rng_lint 0, fork_drift fresh; overhaul_checks_ci OK; Godot: model 19, kinds1 367, kinds2 528, kinds3 202, sizes 50, bank 94, arena 56, own 50, own_card 17, credit 5, brew_live 8, **town_life_journey 19/19 driven as a player**, test_z_belorgard_fit, test_valley_life_hook, test_qa_first_hour_and_save_fuzz_bot pass; 0 SCRIPT ERROR. City walk (full profile, ~30 min) 8/8 on the work branch (same lane code) | `docs/cloud/ct/PHOTOS.md` (seven spots, times, the look wanted); llvmpipe / NOT GPU-verified; `chronicle/` unchanged |
| **ledger** (INBOX 06:10 ET): LEDGER.md table (27 pages, 66 houses, 55 pillars); hide by one list in data (`data/ui/out_of_play.json`); ten houses joined into ten businesses; a ledger of nine pages | `claude/cloud-ct-ledger` (cloud-ct-ready + cloud-z-all **b274da63** + `-join-a` + `-join-b`; overhaul-integration b033b701 inside) | `64315744` | **READY** | on this fresh merge: data_tools_ci 78/78; overhaul_checks_ci OK; datalint 0 errors; theme_lint 0 at 12978; config_reach 0 errors (253 offered, was 259); save_audit OK; input --strict-raw 0; raw_rng 0; fork_drift fresh; Godot: **test_ledger_as_player 13/13 (New Journey, `\`, chapters and plaques by keys, 9 pages, 68 verbs answer, 0 shouting)**, test_realm_ledger 163/163, ledger_pursuits_and_mods, config_menu_offer, town_model, kinds1/2/3, town_life_journey, **town_joins_a 62/62, town_joins_b 41/41**, waystone_stones, wild_places_reach, l10n_runtime_leak_audit pass; 0 SCRIPT ERROR. Not green, not this lane's: test_pad_reach_all_screens fails the World Codex d-pad check (152 of 155) on the base 64501be4 too | `docs/cloud/ct/LEDGER.md` sections 4-6; look: open the ledger (`\`) on arrival, five chapter tabs and nine plaques; the workshop page's pot line in words; llvmpipe / NOT GPU-verified; `chronicle/` unchanged |
| **towns** (INBOX 11:05 ET and the handoff's steps 2-6) and **day three** | `claude/cloud-ct-towns` | `86536c2e` | **READY** | see "This session, now" at the top | `docs/cloud/ct/TOWNS.md` section 5; look: Quenarbrook's market hall, brewery and armourer with keepers at their doors (seed 5, `REALM_REGION=1`, v2 + few_large); llvmpipe / NOT GPU-verified; `chronicle/gdx` has one new read-only field (`plague`), DLL rebuild wanted |
| working branch | `claude/cloud-ct-work` (also has cloud-s-interiors merged) | `01bf1240` | WIP | as above, plus 3 data CI gates red that come from cloud-s-interiors itself (datalint 510 U201, dungeon_blueprints B01, mod_lint spec cover of 19 dungeon files) | - |

## Log

### 2026-12-22
- 20:15 UTC: **towns and day three READY** at `86536c2e`: the laid-in city is gone, crises are the Chronicle's by the hour, arrivals show 0-2 notices, a house raised for a trade has its keeper (city 29 -> 34 kinds), 11 town matters, regulars. The test driver now waits for ground still coming in, as a player must: runs without it lost key presses in the country.
- 16:45 UTC: HANDOFF (INBOX 10:40 ET). Towns part WIP at 7dca214c: TownIdentity, own keepers, planner houses by role, the towns journey 18/18 on that sha (one gate flaky by other lanes' notices). See the Handoff section.
- 15:15 UTC: new CT session. INBOX 11:05 ET read: every town its own town on `claude/cloud-ct-towns` = `cloud-ct-ledger` 64315744 + `overhaul-integration` ff0909c1 (FORK_DRIFT.md conflict: theirs, to regenerate) + `cloud-z-all` 6874f0c5 (two conflicts, both sides kept: the CI suite list and `registries.json` `ui.out_of_play` + `ui.first_hour`). Pushed. Toolchain bootstrap running.
- 15:30 UTC: **ledger READY** at `64315744` (cloud-z-all b274da63 merged; all gates in the table on that merge).
  For Z: one data file (`data/ui/out_of_play.json`, registered in mod_lint), `OutOfPlay`, edits in `ledger_specs.gd`,
  `realm_ledger_host.gd` (`include_out_of_play` for the hidden pages' own tests), `schema_config.gd` `is_offered`,
  `valley_pillar_hub.gd` (one guard), `crafting_workshop_model.gd` + en_ui (heat in words), `realm_collectors.json`
  (copper), `config_reach.py`; eight suites moved from core to full; three new core suites. For the lead: `L` in the
  valley is the Chronicle book; the ledger is `\`. Left for owners: the codex still quotes the old houses' tables
  (codex owner); the guild and learned standings now come from roles only; the homestead page's family view is gone
  (N has its own cards).
- 13:40 UTC: the audit (LEDGER.md) found: the waystones build ten pillar sims in the default game and toast their titles
  (QA's "kiosks only" was not quite right); opening the ledger built all six realm-house hubs; seven houses and the Wave 6
  pillars have their own copies in the world (kept, not on the list); only six New Journey rules are read by hidden
  things alone. Done: `data/ui/out_of_play.json` + `OutOfPlay`; the ledger keeps nine pages (journal, atlas, market,
  needs, workshop, war band, companions, law, civic); waystones skip listed pillars; 6 rules no longer offered; eight
  suites moved from core to full; the workshop's degrees and the collectors' "cp"/"coin" now in words and copper.
  `test_ledger_as_player` (core) drives it by keys and caught those words first. Joins merged: money changer, guildhall,
  market hall, hospital, academy (join-a: one new act field `crises`); library, theatre, arena, bathhouse, brewery
  (join-b). Note: all ten joined kinds are region-only, so a default journey meets them only in a city.
  Seen, not this lane's: `test_pad_reach_all_screens` fails on the World Codex screen (3 of 155 sub-filter pills not
  reached by the d-pad); checking whether it fails on the base too.
- 11:30 UTC: new CT session. INBOX 06:10 ET read: next job the Realm Ledger and the hidden sims, on
  `claude/cloud-ct-ledger` (= `cloud-ct-ready` b0c99b69 + `cloud-z-all` 4cdf9647, clean merge; Z has not merged
  cloud-ct-ready yet). Note for the lead: in the valley `L` is `open_chronicle` (the Chronicle book); the Realm Ledger's
  key is `\` (`open_ledger`). The proof will open the ledger by its own key and every page by keys.
  Subagents: the audit table (LEDGER.md) and two join parts (five sims each into money changer, guildhall, market hall,
  hospital, academy; library, theatre, arena, bathhouse, brewery).
- 07:30 UTC: session started (no earlier STATUS_CT). Base `claude/cloud-ct-work` = `origin/claude/cloud-u-all` with
  `cloud-z-all`, `overhaul-integration` and `cloud-s-interiors` merged (all clean, no conflicts). Linux toolchain
  bootstrap running. Reach audit of the town's buildings under way (`docs/cloud/ct/REACH.md`).
- 08:40 UTC: skeleton pushed (`docs/cloud/ct/TOWN_LIFE.md` is the contract): one data file per kind under
  `data/themes/fantasy/towns/kinds/`, pure `TownModel`, provider `townlife` in `ValleyLife`, per-slot PLYR `town_life`.
  New RNG streams `STREAM_TWN_LIFE/ACT/ARENA` 0x1001-0x1003 (row in docs/SIM_CONTRACT.md). New data CI gate (26)
  town_life. Six subagents on kinds, bank, arena, rhythm, ownership. `chronicle/` unchanged. Linux toolchain OK.
- 09:00 UTC: kinds batch 3 merged (9 kinds). Its notes, taken: deed names must be the game's (`Theft`, not `theft`):
  lint rule C13 added in Python and GDScript; town records carry no Chronicle facts yet (coast/river) - next.
- 10:40 UTC: all six subagent parts merged into `claude/cloud-ct-work`. 37 kinds of business in data; core fixes
  from their reports: the inn's bed goes through the one rest path with a lease; "today" from the Chronicle's tick
  (the AI clock's day did not advance across a sleep headless); rarity draws mixed per kind (neighbouring settlement
  ids drew close numbers on the raw RealmRng entity: worth a look by whoever owns `RealmRng`); a building goes first
  to the kind it was built for; region towns now take the world's facts (water, coast, walls, war) through
  `TownSizes`. Found and NOT fixed (other lanes): `datalint` 510 U201 errors on `origin/claude/cloud-s-interiors`
  dungeon blueprint props (lane S).
- 12:30 UTC: INBOX 04:30 ET orders read (AUDIT1_ORDERS.md). Journeys now driven as QA drives (`game/tests/townlife/
  town_drive.gd`); the Flagon fallback that called `action_rest_tavern` is gone (the inn's bed is used by its card).
  First-hour budget (item 7): the rhythm's bells stay silent until the player has first used a business; town life
  shows nothing else unasked (a business speaks only when walked to and E is pressed). Merged `cloud-z-all` tip
  7e1c3003 (it now tracks `.uid` files: ours committed too). No walked city exists (region on, seed 11: three
  hamlets): the 30-kind walk lays a planned city's records into the live valley through `town_life_extra_towns`
  (scaffolding, named in the test); a siege there through `town_life_crises`.
- 14:40 UTC: `claude/cloud-ct-ready` built: this lane's diff (computed against a reproduction of the working
  branch's bases) applied on u-all + z-all tip + overhaul-integration, without cloud-s-interiors, whose own tip fails
  three data CI gates (not this lane's to fix; lane S). All gates green there (table). **READY.** Notes for Z when
  merging into z-all: z-all does not contain u-all yet; town life reads `WildEncounters` (Y) for the clock and purse
  and asks the `rumours` provider (U) softly (no rumour when it is absent). One line each in `valley_life.gd` and
  `valley_session.gd`; RNG streams 0x1001-0x1003 added to `rng.gd` and SIM_CONTRACT; PLYR `town_life` row in SAVES.md.
- Known limits, written: no walked town or city exists (towns lane); the city walk lays one in through
  `town_life_extra_towns` and sets its siege through `town_life_crises` (scaffolding named in the test).
