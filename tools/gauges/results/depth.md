# Gauge: depth

Measured 23 December 2026 on `claude/one` 022f03905 (branch `claude/cloud-sp-depth` adds only the gauge; the commit in the tables is this branch's). `claude/one` has moved on since. Headless Linux: nothing here is about looks.

    python3 tools/gauges/depth.py --jobs 2 --keep DIR        the whole walk: four to five hours of one Godot, half that with two
    python3 tools/gauges/depth.py --only 'home:|law:'        only the points whose name matches
    python3 tools/gauges/depth.py --walk siege --keep DIR    one part of the walk; join the parts with --from DIR
    python3 tools/gauges/depth.py --roles                    what a bystander, a servant and a lord can do in each event: half a minute
    python3 tools/gauges/depth.py --self-test                the planted faults: 4 to 8 minutes (--no-godot: half a minute)

How to read it:
- The gauge begins a journey by the menu's buttons, walks up to every point that answers the interact key, and takes each choice from the same saved start, with 2000 coppers in the purse. Then a week passes. The whole save and the Chronicle are compared with a run that opened the same card and walked away.
- A **moment** is a card with something to choose. It holds a **real decision** when at least two of its choices leave different worlds behind. "Take it or leave it" is one choice that does something. **Still different after a week**: at least two of its results still differ then. The column after it leaves out what any purchase changes: coin, things carried, a shop's stock and the practice of trading.
- "Still different" is the lowest bar there is: one point of a shopkeeper's friendship counts as much as a war.
- **Interrupted by**: which of the choices offered in the calm town at three in the afternoon are gone at two in the night, without a copper, after three thefts that were seen, a day after a great fire broke out, or under siege. **Put right**: how many are offered again a week and four weeks later when the player does nothing.
- *Thinly sampled* means at most one real decision among fewer than three choices tried. That says too little was tried, not that the system is shallow.

## What it says

In all 88 moments and 273 choices: 60 real decisions, 55 of them still different a week later, 42 of them beyond purse, pack, shop and practice.

1. **Rank decides how deep politics is.** A traveller who opens the map table finds "Realm decrees" and "Plots against the ruler" and behind both only the way back. A ruler has six decrees, and all six leave different worlds after a week, across nine other systems. His bench has five verdicts with five lasting results. There is nothing in between: no smaller say in either for a man without rank.
2. **Skills are a shop.** All 11 choices of the ring and the drill-master change practice and coin and nothing else, now or a week later. No lesson closes another one, and nobody remembers it.
3. **Being wanted shuts nothing.** After three witnessed thefts not one choice of the town is refused: every stall, the inn, the smith and the temple serve the thief as before, though the thefts stand in the law's book. The only new thing is the plea at the assize.
4. **Joining the besiegers against the town leaves no mark on law, standing or people.** The four answers to a siege do differ, but a week after the assault the attacker has coin, practice in tactics and a breach in the wall to show, the town's prices are 3 to 7% higher, and no crime, no lost standing and nobody's changed mind. The siege itself remembers the side he took.
5. **Fire is not put right within four weeks.** Two stalls and the smithy (17 offers) are shut a day after the fire and still shut four weeks later. What fire opens is new: the bakery, the shop, the smithy and the temple are up for sale. Night is put right by morning, everywhere.

Also:
- **Nature is the most frequent and the least chosen**: 17 moments, of which 9 are take it or leave it (rent the strip, buy the rod, dig). A hunt left nothing at all after a week in this run.
- **Eating, waiting and resting pass**: 2 of the 4 real decisions about needs are gone after a week.
- **Coin is the one gate**: without it 30 choices are shut in ten systems, and none comes back in four weeks by itself. The way out is work, theft or selling; the guard tower's watch, the inn's pots and the shop's odd job stay open.
- **Refused only after the click**: "Buy the house" at Orchard End (320 coppers) is offered as open to a man with 2000 coppers, and nothing happens: the house wants a standing of 10. The same with asking to join the realm in the hall, the paid guard shift, the bounty and the hilltop manor.
- **The best decisions** by what they touch: setting fire to the granary (ten other systems), a declaration of war (nine), the raid on a caravan (crime, standing, prices), taking on sellswords (seven), a bribe in a talk, which a week later is a matter for the watch.

Found on the way, in the game itself (not repaired here, this branch builds no features):
- **What was done at a work station is not loaded from a save.** `ValleyActivityStations.import_state_dict` answers `decode_failed:bare JSON integer 7349874591868649473 exceeds 2^53-1 (must be $i64)`: the loader has already decoded the state, and it is decoded a second time. The sparring ring, the stables, the trailhead and the strongbox therefore keep, after a quick load, what was done after the save, and a save's own state is refused. The gauge puts that state back by itself; without it one bout counted for the next choice.
- **A world at war is fourteen times as large.** The start of A Land at War, seed 9, flattens to 1,691,018 rows against 117,171 for The Old Empire, seed 11; 1,390,533 of them are the quest director's. An idle week with one comparison took about 150 s there against about 15 s.
- **A Land at War can be at peace.** At seed 11 the walked valley saw no foreign host in the field for its first 60 days. That is why the siege is measured at seed 9.

## What the numbers do not show

- **Not measured at all**: magic, combat and dungeons (no cards: they are played with the hand), family (its card did not open for a man without one; courting is counted under talk), companions (both who were asked show "Take ... on" shut).
- **Not opened**: the Flagon's door (another scene), the travel page, the family's card.
- **Seen, not measured (9)**: carts and walkers drive on while the start is put back. On two walkers "Threaten them", on one "See the wares" and "Share your food"; at the point of the second cart another walker stood, whose five answers were lost. The first cart was measured whole.
- **On the pages of the hub**: 52 buttons were not found the second time, because a page opens again where it was left. Most are rows of the forge's recipe list and the skill tree; one is "Buy" on the market page. Making and buying are measured at the forge and the stalls.
- **Left out as twins (22)**: 12 more talks, 4 companions, 1 cart, 4 stalls and 1 walker. Of a row of the same act (buy grain, buy iron, ...) only the first two were tried, and cards were followed three deep.
- **The lord** was walked only at the 12 points where rank matters, as the ruler of the great realm. **No servant was walked**; what he can do stands in the roles table, read from the code.
- **The siege** was laid by the test's own command: the Chronicle does not know of it, and it was still on after a week, so how a siege ends and what comes back is not measured. For decrees, plots and the siege's own card no disruption was tried.
- One seed for each world, one start hour. The fire is the test's own, of the greatest strength. One week: a harvest, a child or a loan's end lies beyond it.
- Two things done one after the other are not tried, nor whether a choice is hard, clear or fun.
- "Other systems touched" is read from the names of the changed rows, by a list of patterns in `depth.py`; a hired man counts under people's minds and family because his whole record is new.
- Two runs of the traveller's walk were killed when memory ran out, others were stopped by hand to repair the gauge. The point each one was at was thrown away and walked again; every point has a row from a run that reached it whole.

## The tables (written by `depth.py --write`)

Measured on 5d140d37a, 23 December 2026, seed 11, The Old Empire; the siege: A Land at War, seed 9.

| System | Moments with a choice | Choices tried | Real decisions (two or more different results) | Take it or leave it | Still different after a week | ... beyond purse, pack, shop and practice | Other systems touched | Interrupted by | Put right |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| trade | 8 | 36 | **7** | 1 | **7** | 4 | 9: purse, pack and gear, skills, roads and caravans, people's minds, crime and law, body and needs, mounts, standing | night shuts 17 of 57; no coin shuts 6 of 57; fire shuts 12 of 57; siege shuts 12 of 57 | night: of 17 back 17 in 7 days, 17 in 28 days; no coin: of 6 back 0 in 7 days, 0 in 28 days; fire: of 12 back 0 in 7 days, 0 in 28 days; siege: of 12 back 0 in 7 days |
| crafting | 6 | 29 | **5** | 1 | **5** | 2 | 6: shops and prices, purse, skills, people's minds, body and needs, magic | night shuts 5 of 16; no coin shuts 2 of 16; fire shuts 5 of 16 | night: of 5 back 5 in 7 days, 5 in 28 days; no coin: of 2 back 0 in 7 days, 0 in 28 days; fire: of 5 back 0 in 7 days, 0 in 28 days |
| day labour | 3 | 9 | **2** | 1 | **2** | 1 | 4: shops and prices, people's minds, purse, standing | no coin shuts 2 of 8 | no coin: of 2 back 0 in 7 days, 0 in 28 days |
| home | 8 | 18 | **4** | 3 | **4** | 3 | 5: purse, skills, pack and gear, body and needs, shops and prices | no coin shuts 1 of 18 | no coin: of 1 back 0 in 7 days, 0 in 28 days |
| needs | 4 | 11 | **4** | 0 | **2** | 2 | 5: people's minds, purse, shops and prices, roads and caravans, standing | night shuts 1 of 10; no coin shuts 1 of 10 | night: of 1 back 1 in 7 days, 1 in 28 days; no coin: of 1 back 0 in 7 days, 0 in 28 days |
| skills | 2 | 11 | **2** | 0 | **2** | 0 | 1: purse | no coin shuts 1 of 11 | no coin: of 1 back 0 in 7 days, 0 in 28 days |
| crime and law | 7 | 16 | **3** | 3 | **3** | 3 | 2: purse, people's minds | night shuts 1 of 6 | night: of 1 back 1 in 7 days, 1 in 28 days |
| standing and rank | 7 | 26 | **5** | 0 | **4** | 4 | 5: purse, home and land owned, roads and caravans, quests and stories, realm | nothing that was tried | - |
| mounts | 4 | 9 | **3** | 0 | **2** | 2 | 8: skills, people's minds, family, body and needs, standing, crime and law, pack and gear, purse | night shuts 1 of 5 | night: of 1 back 1 in 7 days, 1 in 28 days |
| quests (thinly sampled) | 1 | 2 | **1** | 0 | **1** | 1 | 0: none | nothing that was tried | - |
| war | 3 | 7 | **2** | 1 | **2** | 2 | 7: purse, skills, people's minds, body and needs, family, standing, crime and law | no coin shuts 4 of 6 | no coin: of 4 back 0 in 7 days, 0 in 28 days |
| politics and decrees | 1 | 6 | **1** | 0 | **1** | 1 | 9: nature, shops and prices, people's minds, quests and stories, mounts, standing, skills, roads and caravans, purse | not measured | - |
| plots (thinly sampled) | 1 | 1 | **0** | 0 | **0** | 0 | 0: none | not measured | - |
| economy | 2 | 10 | **1** | 1 | **1** | 1 | 10: roads and caravans, nature, buildings and ground, people's minds, body and needs, quests and stories, realm, purse, standing, crime and law | no coin shuts 2 of 4 | no coin: of 2 back 0 in 7 days, 0 in 28 days |
| crises (siege) | 1 | 4 | **1** | 0 | **1** | 1 | 5: skills, shops and prices, body and needs, people's minds, purse | not measured | - |
| nature and gathering | 17 | 34 | **8** | 9 | **8** | 6 | 7: purse, pack and gear, shops and prices, skills, quests and stories, roads and caravans, body and needs | night shuts 8 of 23; no coin shuts 8 of 23 | night: of 8 back 8 in 7 days, 8 in 28 days; no coin: of 8 back 0 in 7 days, 0 in 28 days |
| talk | 10 | 34 | **9** | 1 | **8** | 8 | 9: purse, quests and stories, roads and caravans, skills, crime and law, family, realm, standing, companions and band | nothing that was tried | - |
| faith | 2 | 9 | **2** | 0 | **2** | 1 | 4: people's minds, purse, standing, shops and prices | night shuts 6 of 8; no coin shuts 3 of 8 | night: of 6 back 6 in 7 days, 6 in 28 days; no coin: of 3 back 0 in 7 days, 0 in 28 days |
| travel (thinly sampled) | 1 | 1 | **0** | 0 | **0** | 0 | 0: none | nothing that was tried | - |
| **All** | 88 | 273 | **60** | 21 | **55** | 42 | | | |

Not measured:

- family: the family's card did not open for a man without one; courting stands on a talk's card and is counted there.
- companions: the two who were asked show 'Take ... on' shut and nothing else; no other choice to try.
- magic: the spell in hand is thrown by aim, not chosen on a card; no card or page of the walk offers one.
- combat: a fight is played with the mouse and the feet; the gauge has no hand for it.
- dungeon: below ground the key acts on rooms, not on cards; the gauge does not walk the levels.

Buttons on the hub's pages that only turned a page or marked a line, not counted above: open_character 19, open_companions 1, open_council 6, open_crafting 33, open_crime 6, open_journal 26, open_market 36.

Choices that changed nothing that lasts beyond the word on the card: a refusal, an answer, a setting (56):

`deeds:stall:72057594037927939 > wares`, `home:cottage_back_se > home_buy`, `land:fishing > buy:rod > cast > eat`, `places:wp:wayshrine > stars`, `stories:past > wait`, `rehost:prop:flagon_kitchen > mode:standard`, `rehost:prop:flagon_kitchen > mode:deep`, `rehost:prop:flagon_kitchen > cycle:recipe`, `rehost:prop:flagon_kitchen > cycle:material`, `rehost:prop:hunters_trailhead > check_wind_scent`, `rehost:prop:hunters_trailhead > survey_food_web`, `rehost:prop:sparring_ring > rank_requisition_gear`, `rehost:waystone:assize_exchequer_pillar > open_codex`, `rehost:waystone:assize_exchequer_pillar > manor_buy_hilltop_lord_manor`, `rehost:waystone:assize_exchequer_pillar > manor_buy_rustic_cottage > open_codex`, `rehost:waystone:assize_exchequer_pillar > manor_buy_rustic_cottage > manor_levy`, `town:valley:general_shop > sell`, `town:valley:general_shop > own:found:valley`, `town:valley:inn > sell`, `town:valley:temple > sell`, `roadlife:30607038000011 > greet`, `roadlife:30607038000011 > way`, `caravan:10583984 > meet`, `caravan:10583984 > trade > trade_valley_pelts`, `caravan:10583984 > trade > inspect_caravan_manifest`, `deeds:stall:72057594037927940 > wares`, `faction_hall > rank`, `home:cottage_e > home_buy > E > home_rest`, `places:millpond_reeds > stalk`, `rehost:craft:forge > mode:standard`, `rehost:craft:forge > mode:deep`, `rehost:craft:forge > cycle:recipe`, `rehost:craft:forge > cycle:material`, `rehost:prop:guild_strongbox > test_spool_tension`, `rehost:prop:road_patrol > predator_threat_report`, `rehost:prop:road_patrol > claim_bounty_stipend`, `rehost:prop:road_patrol > escort_rally_check`, `rehost:prop:road_patrol > rank_watch_shift`, `rehost:prop:wandering_minstrel > share_road_tale`, `rehost:prop:wise_bench > mode:standard`, `rehost:prop:wise_bench > mode:deep`, `rehost:prop:wise_bench > cycle:recipe`, `rehost:prop:wise_bench > cycle:material`, `rehost:waystone:admiralty_wayfarer_post > open_codex`, `rehost:waystone:grand_guild_post > open_codex`, `side:mounts > talk > maud:horse`, `side:mounts > talk > maud:road`, `town:valley:guard_tower > sell`, `town:valley:smith > sell`, `villains:board: > board:next`, `roadlife:4732080000012 > greet`, `roadlife:4732080000012 > way`, `faction_hall > motion > vote`, `faction_hall > door > records`, `lord:court_bench > case_2`, `rehost:prop:war_council_table > realm_plots > plots_page:blow`

Choices that changed something, of which nothing was left after a week (9):

`talk:children_0 > topic:people`, `wayside:o:west_bridge_mill:90:camp > talk`, `key:rest_wait > wait_hour`, `key:rest_wait > wait_dusk`, `land:hunt > buy:bow > hunt`, `law:fence > wait_dark`, `talk:baker > topic:people`, `faction_hall > door > sleep`, `law:court > E > E`

Choices with the same world a week later (5 groups):

`talk:children_0 > topic:people`: people:72057594037927947, people:72057594037927952, topic:menu; `town:valley:general_shop`: act:haggle, act:gossip; `home:cottage_e > home_buy > E > home_chest`: chest_more, chest_back; `talk:baker > topic:people`: people:72057594037927947, people:72057594037927952, topic:menu; `travel:counting_house`: bank_wd_50, bank_wd_200

Points the walk could not open (3): `door:flagon (leads to another scene)`, `page:open_travel`, `side:family`.

Choices seen that could not be measured (9): `caravan:12119232 > greet` (not there on the second visit), `caravan:12119232 > news` (not there on the second visit), `caravan:12119232 > way` (not there on the second visit), `caravan:12119232 > help` (not there on the second visit), `caravan:12119232 > threaten` (not there on the second visit), `roadlife:30607038000011 > trade` (not there on the second visit), `roadlife:30607038000011 > help` (not there on the second visit), `roadlife:30607038000011 > threaten` (not there on the second visit), `roadlife:4732080000012 > threaten` (not there on the second visit). On the hub's pages, which open again where they were left: open_character 6 buttons, open_crafting 43 buttons, open_market 3 buttons.

Points left out as the same card with another face (22): `caravan:4688768`, `comp:ask:comp_hilda`, `comp:ask:comp_maren`, `comp:ask:comp_torin`, `comp:ask:comp_vespera`, `deeds:stall:72057594037927941`, `deeds:stall:72057594037927942`, `deeds:stall_shut:2`, `deeds:stall_shut:3`, `roadlife:c432345564227567622`, `talk:children_1`, `talk:edyth_barrow`, `talk:garren_pike`, `talk:lyra_fenwick`, `talk:marta_quillfeather`, `talk:night_watch`, `talk:odile_vane`, `talk:orin_forge`, `talk:rowan_ash`, `talk:ser_aldric`, `talk:torwald_reed`, `talk:wendel_marsh`.

### How sure

- lord: 116925 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 292, masked. 82 restores, 12 compared whole with the start, 0 bad; 30 minutes.
- siege: 1691046 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 361, all masked; two seconds of standing elsewhere change 385, masked. 11 restores, 1 compared whole with the start, 0 bad; 25 minutes.
- traveller.1-2: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- traveller.1-3: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- traveller.1-4: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- traveller.1-5: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. 35 restores, 2 compared whole with the start, 0 bad; 11 minutes.
- traveller.1: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- traveller.2-2: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- traveller.2-3: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- traveller.2-4: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. 61 restores, 2 compared whole with the start, 0 bad; 15 minutes.
- traveller.2: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- variants-2: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. 9 restores, 0 compared whole with the start, 0 bad; 3 minutes.
- variants: 117171 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 206, all masked; two seconds of standing elsewhere change 291, masked. Stopped before its end; what it had not finished is in the next.
- wartime: 1691018 rows compared a run; two restores differ in 0; two weeks of doing nothing differ in 351, all masked; two seconds of standing elsewhere change 441, masked. 10 restores, 0 compared whole with the start, 0 bad; 22 minutes.

Faults: none.

### What each role can do in each event (`--roles`)

| Event | A bystander | A servant | A lord |
| --- | --- | --- | --- |
| wars | Meet deserters on the road: ask about the war, give bread money, report them, rob them, or leave (`data/surfacing/wild_encounters.json:264`)<br>Hire sellswords and a band with coin (`game/scenes/valley/valley_sellswords.gd:247`)<br>Sign the levy's roll, or put it off, in the story line The War (12 stages, 8 endings) (`data/stories/lines/war.json:34`) | March with the levy, and fight in the realm's battle (`game/combat/warband/valley_war_band.gd:1400`)<br>Take a paid guard shift (double pay in war) (`data/progression/rank_privileges.json:28`)<br>Shout orders to the band: follow, hold, charge, fall back (`data/input/actions.json:492`) | Declare war on a neighbour (`game/world/realm/directive_desk.gd:38`)<br>Muster the levies; raise or lower the taxes; seek peace (`game/world/realm/directive_desk.gd:36`)<br>Name terms: tribute, a town, or nothing; or fight on (`game/world/realm/directive_desk.gd:495`)<br>March with the host, or stay (`game/world/realm/valley_war_campaign.gd:477`)<br>Call the war off when the enemy's friends answer (`game/world/realm/directive_desk.gd:91`) |
| sieges | Man the walls against the next assault (`data/combat/walked_siege.json:26`)<br>Join the besiegers' assault for pay (`data/combat/walked_siege.json:27`)<br>Slip past the lines and bring back grain (`data/combat/walked_siege.json:28`)<br>Buy a truce of some days from the captain (`data/combat/walked_siege.json:29`) | The same four answers, with the hired band beside you on the walls (`game/combat/warband/valley_battle.gd:320`) | Raise the town walls (before it comes) (`game/world/realm/directive_desk.gd:37`)<br>End the war with terms: pay tribute or give up a town (`game/world/realm/directive_desk.gd:92`) |
| sacks | Hear the refugees' story on the green (a card to read, nothing to choose) (`game/world/realm/realm_collectors.gd:958`)<br>Meet refugees on the road: give money for bread, show the way to town, rob them, or walk past (`data/surfacing/wild_encounters.json:389`) | Storm the enemy's town, carry terms or spare it, in the story line The War (`data/stories/lines/war.json:149`) | nothing |
| famines | Give your grain to the granary (`game/scenes/valley/valley_deeds_presenter.gd:241`)<br>Set the granary's thatch alight (`game/scenes/valley/valley_deeds_presenter.gd:243`)<br>Give alms at the temple (`data/themes/fantasy/towns/kinds/temple.json:86`)<br>Take on the shortage's notice at the board (`game/scenes/valley/valley_quest_board.gd:208`) | Plead with the collector for relief, by rank (`game/world/realm/realm_collectors.gd:430`) | Lower the taxes (calms the towns; brings no bread) (`game/world/realm/directive_desk.gd:34`) |
| plagues | Buy a remedy from the healer, or have wounds dressed (`game/scenes/valley/n/valley_needs.gd:802`) | In a town with a hospital: work the wards, hold the plague cordon, burn sulphur (`data/themes/fantasy/towns/kinds/hospital.json:119`) | nothing |
| successions | Carry the petition, find the claimant or walk away, in the story line The Crown (12 stages, 6 endings) (`data/stories/lines/crown.json:34`) | Back a claimant in a plot (`game/world/realm/plot_desk.gd:157`)<br>Stand with the court or the claimant in The Crown (`data/stories/lines/crown.json:79`) | Hand your own life on to your heir (`game/scenes/valley/n/valley_family.gd:846`) |
| plots | Tell the ruler of a plot (`game/world/realm/plot_desk.gd:142`) | Start or join a plot, back a claimant, win people with words or 500 copper (`game/world/realm/plot_desk.gd:128`)<br>Strike for the seat, raise a rising, or leave the plot (`game/world/realm/plot_desk.gd:173`) | nothing |
| feuds | Take on the feud's notice at the board (there is no act that settles it) (`game/scenes/valley/valley_quest_board.gd:208`) | nothing | Judge the town's people from the bench: pardon, fine, stocks and more (the watch's cases, not the feud itself) (`game/scenes/valley/valley_court.gd:413`) |
| festivals | Walk round the fair's stalls, or talk (every tenth day outside the winter and war) (`data/surfacing/wayside_life.json:238`) | nothing | nothing |
| raids | Walk with a caravan, or fall on it (`game/scenes/valley/valley_economy_binding.gd:684`)<br>Kill the bandit captain on the crag (`game/scenes/valley/valley_deeds.gd:683`)<br>Meet highwaymen: pay, talk past, go round, or fight (`data/surfacing/wild_encounters.json:154`) | Stand a watch unpaid, or take a paid guard shift (`data/progression/rank_privileges.json:17`) | Call on the levy to garrison your estate (`game/scenes/valley/valley_manor.gd:311`)<br>Hire a watchman for your estate (`game/scenes/valley/valley_manor.gd:274`) |

Empty cells: 6 of 30: sacks (lord), plagues (lord), plots (lord), feuds (servant), festivals (servant), festivals (lord).

Built, but the game never calls it:

- feuds: Mediate a feud (the Chronicle's own deed): `game/quests/quest_director.gd:1200`
- debt (a notice of the board): Settle a debt: `game/quests/quest_director.gd:1207`
- a missing person (a notice of the board): Bring the missing home: `game/quests/quest_director.gd:1214`
- festivals: Enter a festival's tourney: `game/world/festivals/festival_tourney_sim.gd:816`

All 45 verbs have their place in the code and a caller outside tests.
