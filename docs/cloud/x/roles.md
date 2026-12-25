# The law, a house and the realm's hall in any town (cloud X, branch `claude/cloud-x-roles`)

## State (2026-12-25, `claude/cloud-x-roles7` on Z's batch 7)

**The gate: 20 of its 40 places whole, every service used.** The first ten (one of each people: seeds 5, 6, 7 and seed 8's first) before the join; the second
ten on batch 5 and batch 7: Gwyniford (hearthfolk, town) and Yrumund (fjordfolk, village) of seed 9, and:

| Seed | Place | People | Tier | healer | watch | gaol | court | stable | homes | river | witness |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 9 | Torunholt settlement_hamlet_3 | imperial | town | The Hospital of Torunholt, healed | The Crow's Perch | The Debtors' Hole, served | The Torunholt Assize, plea heard | The Posting Yard, in and out | bought, slept in | - | 2 of 8 say so |
| 9 | Torunholt settlement_hamlet_3 | imperial | town | The Hospital of Torunholt, healed | The Crow's Perch | The Debtors' Hole, served | The Torunholt Assize, plea heard | The Posting Yard, in and out | bought, slept in | - | 2 of 8 say so |
| 10 | Selomar settlement_hamlet_1 | clanfolk | village | Edda's Physic, healed | The Selomar Lookout | The Debtors' Hole, served | The Selomar Lookout, plea heard | The Posting Yard, in and out | bought, slept in | - | 2 of 8 say so |
| 10 | Selomar settlement_hamlet_1 | clanfolk | village | Edda's Physic, healed | The Selomar Lookout | The Debtors' Hole, served | The Selomar Lookout, plea heard | The Posting Yard, in and out | bought, slept in | - | 2 of 8 say so |
| 10 | Belilric settlement_hamlet_2 | fenfolk | town | The Hospital of Belilric, healed | The Brazier Tower | The Keys of Belilric, served | Fema's Bench, plea heard | The Hay and Halter, in and out | bought, slept in | - | 2 of 9 say so |
| 10 | Belilric settlement_hamlet_2 | fenfolk | town | The Hospital of Belilric, healed | The Brazier Tower | The Keys of Belilric, served | Fema's Bench, plea heard | The Hay and Halter, in and out | bought, slept in | - | 2 of 9 say so |
| 10 | Drailwick settlement_hamlet_3 | wellfolk | village | The Green Jar, healed | The Long Watch | The Debtors' Hole, served | The Long Watch, plea heard | The Painted Mare, in and out | bought, slept in | - | 2 of 6 say so |
| 10 | Drailwick settlement_hamlet_3 | wellfolk | village | The Green Jar, healed | The Long Watch | The Debtors' Hole, served | The Long Watch, plea heard | The Painted Mare, in and out | bought, slept in | - | 2 of 6 say so |
| 11 | Belunford settlement_hamlet_2 | canopy_kin | village | The Willow Leaf, healed | The Brazier Tower | The Stone Jug, served | The Brazier Tower, plea heard | The Posting Yard, in and out | bought, slept in | - | 2 of 6 say so |
| 11 | Belunford settlement_hamlet_2 | canopy_kin | village | The Willow Leaf, healed | The Brazier Tower | The Stone Jug, served | The Brazier Tower, plea heard | The Posting Yard, in and out | bought, slept in | - | 2 of 6 say so |
| 11 | Beliawyn settlement_hamlet_3 | hedgefolk | town | The Hospice of the Open Hand, healed | The Crow's Perch | The Debtors' Hole, served | Bramble's Bench, plea heard | The Hay and Halter, in and out | bought, slept in | - | 2 of 6 say so |
| 11 | Beliawyn settlement_hamlet_3 | hedgefolk | town | The Hospice of the Open Hand, healed | The Crow's Perch | The Debtors' Hole, served | Bramble's Bench, plea heard | The Hay and Halter, in and out | bought, slept in | - | 2 of 6 say so |
| 12 | Yraholt settlement_hamlet_1 | forgefolk | village | The Green Jar, healed | Wynn's Tower | Korrim's Lockhouse, served | Wynn's Tower, plea heard | The Horseshoe Yard, in and out | bought, slept in | - | 2 of 8 say so |
| 12 | Yraholt settlement_hamlet_1 | forgefolk | village | The Green Jar, healed | Wynn's Tower | Korrim's Lockhouse, served | Wynn's Tower, plea heard | The Horseshoe Yard, in and out | bought, slept in | - | 2 of 8 say so |

Parts 3 and 4 of `GATE_PART` (the last twenty) have not been run.

**What the second ten found:** a watchman who sat indoors and had never been drawn had their body at the map's middle, so the pursuit gave up at once and nobody
came for the thief (Selomar). In Corathas 124 of 140 people out of sight stood somewhere else than their day has them. `SettlementCrowd.stand` sets them; `LC1b` holds it.

**Traps**
- One place a run: three places with their F5/F9 grow to 4.8 GB and are killed (RC=137). Each row is printed as its place is done.
- People of the country have an id below 0 in `ValleyDeedsPresenter.observers()` until `ValleyDeeds.enter_guests` writes them down. Whoever reads those rows
  must not look such an id up in the store; whoever goes through `store.persons` for Belorgard must skip `store.is_visitor(id)`.
- A new `class_name` needs an import before the first test.
- `SettlementPlanner.tool_facts` and `tool_tiers` are statics: the gate sets them before the boot and clears them at its end.
- The river column counts bridges in the plan; no ferry of the country exists or is tested.

A new world begins in a village of the country. Whoever has never seen Belorgard lives under the same law there, and can
own a house. Nothing here knows a coordinate, a site key or a name: every place is asked for by role and town.

## The one lookup

`TownDuties.at(tl, lv, settlement_id, duty)` (cloud W, `game/world/townlife/parts/town_duties.gd`), rows in
`data/themes/<theme>/towns/duties.json`. X's rows:

| Duty | Who does it, in this order | In the home valley |
| --- | --- | --- |
| `watch` | watch tower, barracks, gaol, gatehouse, town hall, ... at last the inn, shop or smith | by the lock-up |
| `gaol` | gaol, then watch tower, barracks, gatehouse, ... | the pen behind the road watch's checkpoint |
| `court` | courthouse, then watch tower, town hall, gaol, ... | beside the assize stone |
| `fence` | tavern, gaming house, slum lodging, inn, ... | behind the Sunken Flagon |
| `hall` | town hall, guildhall, noble house; a town without one has none | the cottage by the square |
| `healer` | apothecary, hospital | none |
| `stable` | stable | Harrow's Stable answers by itself |
| `homes` | `TownDuties.homes_of(lv, sid)`: the empty houses | Eastgate Cottage, Orchard End, Alden's Cottage |

The watch house answers "Ask what the watch holds against you". A town's stable keeps the player's horse for 4 coppers
(`ValleyMounts.put_up`, `lead_out`): she stands there till she is led out, after a load too, and Harrow's Stable does not have her.

The last kinds of `watch`, `gaol` and `court` are for a place where worldgen has raised no tower yet.
Belorgard's places come out of the same call, at the coordinates they had (`ValleyLawLife.home_places`).

## The law (`ValleyLawTowns`, `game/scenes/valley/valley_law_towns.gd`)

- **A theft.** Every stall card of the country has "Lift something while ... looks away". The thief's act on a shop's card
  counts too: caught, the keeper cries out; come off, it is for the street to have seen it.
- **Who sees.** The town's own people out of doors, through `CrimeWitness` (range, facing, sight line, the notice die).
- **One sheet.** The deed's event lies at its town's place in the people's store; each charge reads `sid` and `town` from it.
- **Whose watch asks.** The town it was done in, at once. Another town of the same realm (Belorgard too) a day later
  (`ValleyLaw.WORD_TICKS`). Another realm never: its charge stays on the sheet and wears off by the day as before.
  The warrant changes hands as he travels (`carry_warrant`): one guard at a time.
- **The arrest card, the cell, the court** are that town's and name it. The cell is a pen on free ground by the gaol's door. The court is
  the row "Go before the court" on the card of its house, there only for whoever has something to answer. A plea answers only
  what is asked for there.
- **The alley** behind the town's tavern: the hooded man after dark, as in Belorgard.

- **A witness says so.** Spoken to, whoever saw the deed himself says it to the player's face (`settlement_talk.json` `witness`), and
  that it is paid once it is answered.

- **A wanted man at the counter.** The stalls, shops and smiths of a town whose watch holds a warrant for him answer by their keeper's nature, through the
  one rule `ValleyRegard.keeper_manner` (SP S26): shut, half as dear again, or a warning. The watch, the lock-up and the court serve everybody.

**Bounds.** At most `GUESTS_MAX` (48) of the country's people are written in the one store; who holds no warrant and knows of
no open charge goes first. They are visitors there (`PersonStore.is_visitor`): no evening at the Flagon, no gossip with
Belorgard, and they report to their own watch only. Fines, caps, sentences and the daily wear are the law's own.

## A house (`ValleyHomesCountry`, `game/scenes/valley/valley_homes_country.gd`)

- **Which.** `SettlementPeople.vacant_homes`: a hamlet or village has one empty house, a town two, a city three, if at least three
  homes are left lived in (`data/world/settlement_people.json` `vacant`). Nobody lives there and no trade opens there.
- **What it costs.** By size, wealth and trouble (`data/progression/valley_homes.json` `country`), looked at again each day while unsold.
- **One way to own a house.** The rows have the shape of Belorgard's three; buying, the bed, the chest, the lodger, the weekly upkeep
  and the notice on the door are `ValleyHomes` and `PropertyDeeds` as they were. Only houses of a town he has come near enter the
  deed roll. A house's number is made of its settlement id and its house id, so it is the same after a load.

## Saves

`PLYR.valley_law` sentence: `sid`, the country town that holds him (0 and in older saves: the home valley). The rest needs no new
field: the store's people and places, the deed roll and `PLYR.valley_homes` are saved whole already. Older saves load: every
older deed lies in the home valley.

## For the lead at the merge with `claude/cloud-x-house`

`HomeVisits` answers at every house of the country; it must leave the empty ones (`SettlementPeople.vacant_homes(rec)`) to the sale card. A
country house has no `ValleyHouseRoom` frame, so its card carries bed, chest and the rest.

## Tests

- `game/tests/life/test_life_law_country.gd` (LC0 to LC11): New Journey, seed 5, a village and a town. Planted: a town whose people are blind.
- `game/tests/life/test_life_home_country.gd` (HC0 to HC7): a house bought in a village and one in a town. Planted: no vacancy, no sale.
- `game/tests/townlife/test_town_services_gate.gd`: the gate. `GATE_PART=1..4` (40 places of ten peoples), or `GATE_BOOTS`; `GATE_USE=0`
  for reach only. It prints the table place by service and a NOTE for each thing missing. Planted: a town without its healer's house.
- What is staged by code (hours passed, the purse filled, the realms of LC10) is said in the tests' headers.
