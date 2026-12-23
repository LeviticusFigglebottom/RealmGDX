# The law, a house and the realm's hall in any town (cloud X, branch `claude/cloud-x-roles`)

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
