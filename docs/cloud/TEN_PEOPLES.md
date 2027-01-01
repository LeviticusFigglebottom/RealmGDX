# Ten peoples: who is whole

WORLDGEN, 1 January. Draft one, for the lead to send the lanes their rows.

Today every new journey has the same five peoples (hearthfolk, fjordfolk, imperial, clanfolk, fenfolk): the classic generator gives seat n
to row n of `data/cultures/_index.json`, and `culture.count` is 5. The other five are drawn in from a switch of their own, after number 5.

**How this table was made:** from the files: which table has a row for which people. It says what is WRITTEN, not how it looks or sounds.
Nobody has walked through a town of the last five in a journey for this page. A cell that says own still has to be seen once.

own = a row or file of its own; borrowed = it plays, with another people's; missing = nothing, or a plain name made by rule.

| what a player meets | the five of today | steppe riders | wellfolk | canopy kin | hedgefolk | forgefolk | where | lane |
|---|---|---|---|---|---|---|---|---|
| houses, hamlet to city | own | own | own | own | own | own | data/world/settlement_rules.json town_cultures | WORLDGEN |
| a country of them is laid | own | **was broken**, cure on test | on test | on test | on test | on test | test_every_people | WORLDGEN |
| seat of a ruler | own | own | own | own | own | own | lands/seats.json | WORLDGEN |
| town walls and gates | own | own | own | own | own | own | lands/quarters.json, quarter_ground.json (imperial: the common stone) | WORLDGEN |
| great houses of their own | own | stable only | chief's hall, bank | moot hall | **missing** | **missing** | game/world/structures/culture_halls.gd | WORLDGEN, ROOMS |
| rooms | not counted | not counted | not counted | not counted | not counted | not counted | | ROOMS |
| clothes | own | own | own | own | own | own | game/people/data/garb.json | PEOPLE |
| faces and hair | own | own | own | own | own | own | game/people/villagers/rosters.gd, npc_assembler.gd | PEOPLE |
| names, epithets, titles | own | own | own | own | own | own | data/themes/fantasy/cultures/*.json | PEOPLE |
| greetings, proverbs | own | own | own | own | own | own | the same files | PEOPLE |
| what strangers say of them | imperial own, four without | own | own | **missing** | own | own | towns/identity.json of_you.strangers | PEOPLE |
| voices | own | own | own | own | own | own | nine voices each (game/audio/sfx/vo_*) | SOUND |
| song and town music | own (hearthfolk have no town piece under their name) | own | own | own | own | own | game/audio/music | SOUND |
| food | own | own | own | own | own | own | data/crafting/cuisines.json, dishes.json | INTERFACE, W |
| trades in the houses, goods on a stall | own | own | own | own | own | own | house_trades.json, settlement_people.json stall_row | WORLDGEN |
| holidays, gods' names, customs of fire and death | own | own | own | own | own | own | data/cultures/*.json, themes/fantasy/cultures/*.json | W |
| the faith's leaning and its name | four own, **fenfolk missing** | **missing** | **missing** | **missing** | **missing** | **missing** | game/post_m14/religion_myths.gd 436, 476: no leaning, "Covenant of X" | W |
| law as written | own | own | own | own | own | own | data/cultures/*.json law | W |
| law as judged (crime, court) | own | **borrowed** | **borrowed** | **borrowed** | **borrowed** | **borrowed** | game/crime/cc_data.gd 11: loads five, others are judged as hearthfolk | W |
| names of the realm's laws | own | own | own | own | own | own | themes/fantasy/realm/law_words.json | W |
| how they meet in council | own | own | own | own | own | own | game/ai/assembly_floor.gd | W |
| flag and arms of a house | own | own | own | own | own | own | data/cultures/*.json heraldry | W |
| weapons and armour | common to all | common | common | common | common | common | only the riders' bow case is a people's own (npc_assembler.gd 1006) | ARMS |
| horses | four own, fenfolk borrow | own | **borrowed** | **borrowed** | **borrowed** | **borrowed** | data/ai/horse_goods.json: vale, runner, cob, courser, garron | CREATURES |
| origin in the character maker | own | own | own | own | own | own | spawn_picker.gd reads every people with `playable_origin` | X |
| look of the pages | own | own | own | own | own | own | themes/fantasy/ui/*.json | INTERFACE |
| world card | not by people | | | | | | the cards are by world preset; not looked at | X |
| wars and treaties | not counted | | | | | | no table by people found; to be measured (below) | W |

## What must be filled before the switch
1. Crime and court: read the `law` of all ten (the text is there; `CULTURE_IDS` names five). intrigue_network_sim.gd 1322 asks the same list.
2. Faith: a leaning and a name for six peoples (the fenfolk have none today either).
3. Great houses for hedgefolk and forgefolk.
4. What strangers say of the canopy kin (and of four of today's five).
Borrowed and named: horses of wellfolk, canopy kin, hedgefolk, forgefolk. Weapons and armour are common to all ten.

## How they will be drawn (not written yet)
- From the journey's seed and the land: steppe beside steppe, sea people at water, never always the same five. Kept with the journey.
- A save without the table has the old five, also one of number 5 begun before. The guided beginning in Belorgard keeps its peoples.
- Before the switch: load, memory and the years of history measured with other peoples in the seats; wars and prices over six worlds.
