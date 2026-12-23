# Every town its own town (cloud CT, INBOX 2026-12-22 "every town its own town")

Branch `claude/cloud-ct-towns`. Contract additions to `TOWN_LIFE.md`; the proof is
`game/tests/townlife/test_town_towns_journey.gd` (full profile, about 12 minutes).

## 1. One source: the planner's records

With the country on (`REALM_REGION=1`), `TownLife.region_towns` reads `design.settlement_recs` (SettlementPlanner) and
nothing else: each business stands at a building the planner laid, at its `door`.

- A kind matches a building by `types` (as before) or, new, by the building's `role` (`roles` in a kind file: the inn
  and the tavern take the planner's `inn` building whatever its culture calls it).
- When no frontage type is free, a kind that may take a frontage takes a building of a `frontage_roles` role
  (`town_life.json`: `home`): generated towns build homes in their culture's own types (stilt house, naust, hold house),
  so the general shop stands in one of them. Old core first (the planner's order).
- At the cap, a kind whose own house stands in town (a chapel, a smithy, not a shop front) comes before kinds that need
  a shop front; the inn joins the general shop in `always_kinds`.
- Doors are met at the player's height (the record's `y` is the lot's), and a business's door answers before the
  settlement's own bed or stall at the same door (`door_bias_deg`, default 15): one card per door.

## 2. Its own people

`TownSizes.people_of(cast)` maps each building to the folk the settlement's cast puts there (workers first, then the
grown members of the household that lives there). The cast is the crowd's (`SettlementTalk.crowd_of`: the same people
the player meets walking about), else `SettlementPeople.cast(rec, design.seed_val)`. A region town is marked
`own_people`: `TownModel._make` takes keeper and staff from those names, more hands from the culture's own name rules,
and names the shop by the keeper's given name. Belorgard and synthetic test towns keep the old pool (their pins stand).
Culture rows (goods, food, prices, greetings) for all 11 cultures in the ten businesses a traveller uses most:
`claude/cloud-ct-towns-culture` (merged).

## 3. Told apart: `TownIdentity` and the `about` part

`data/themes/fantasy/towns/identity.json`, `game/world/townlife/town_identity.gd` (pure, no RNG: the list order and the
world's facts decide), `parts/town_about.gd`.

- **Known for**: marks by source (kinds worth a journey, trade, facts, culture); a town leads with its first mark no
  earlier town of the region leads with.
- **Lacks**: the first wanted kind (inn, smith, shop, temple, ...) with no keeper and no house of its type, and the
  nearest neighbour that has one; else the goods its trade does not make.
- **Neighbours**: rival (same trade), richer, poorer, another culture family, kin.
- **Of you**: trouble there (a keeper who bans you or dislikes you), fame there, else how the culture meets strangers.
- **Only here**: one specialty act per town, the most particular one it qualifies for that no other town of the region
  took (culture, family, trade, facts, then plain), hung on a business as `local_acts` (`TownModel.acts_for`), labelled
  "Only here: ...". Effects are the usual act effects (fame, friendship, coin, goods, buffs, a keepsake).
- Every business of a generated town offers "Ask about <town>" (`about:town`).

## 4. Near at full cost

No new ticking: a business's state is made the first time the player meets it (`TownLife.state_of`) and brought up to
today by the restock loop from the days since (the Chronicle's tick). The test checks that after a day in three places
only the visited businesses have state, and that a shelf the player emptied in the first town is back at its mean on
coming back the next day. A region town's crises are read from the Chronicle each hour (`TownLife._region_crises`),
so a siege that begins while the player is in the country is there when he arrives (`test_town_crises`).

## 5. What a house needs from the planner (for the PC worldgen lane)

| need | for | why |
|---|---|---|
| a `door` on every building, at the street side, and its ground height in world metres (today `y` is the lot's, not the ground's: the doors read 10 m under the street in Corathas) | every kind | the prompt is checked at the player's height; a true height lets the check be exact again |
| a counter or table inside the door of `work` and `inn` buildings, and a sign board over the door with room for a name | shops, inn, tavern, smith, cookshop, apothecary | the keeper stands at the counter in the open hours; the name on the card is the name on the board |
| a yard or a paddock beside the stable or the inn where a horse can stand | stable, inn (posting house) | the stable's acts and the arrival by horse |
| a quay edge or a strand beside `wharf` / `fishery` buildings | wharf, shipyard | the boat race, net mending |
| a bench or two by the inn's or tavern's door and one in the square | tavern, inn, the "tale night" | where the town's own thing is done in the evening |
| homes on the main street before back lanes (the old core first in `buildings`) | shop fronts in homes | a shop taken in a home should face the street people walk |
| a shrine or well piece in the square of wellfolk towns | wellfolk "oath at the well" | the oath is sworn at a well |

## 6. Known faults and findings (not this lane's to fix)

- Quiet arrival: coming into a settlement starts `arrival` in `data/ui/first_hour.json` (45 game minutes, one paced notice, counting the last 20 minutes of the road);
  the road's lines ("No sign now of ...", a party's flight) and a view from a height now go through Z's
  one gate (`ValleyFirstHour.tell`) instead of straight to the feedback line. What yields waits its turn or is let go.
- `culture.count` 10 is refused by the rules panel (supported 2..8); the proof uses the default.
- Regions have three settlements; of 16 seeds scanned (v2), two towns and a village of different cultures came only with
  `settlement.size_distribution = few_large` (seed 5: Quenarbrook city forgefolk, Corathas town forgefolk, Morowyn
  village clanfolk).

## 7. Day three: what is going on in the town (`matter`) and the regular's usual

The question was: what is there to do on day three that was not there on day one? Before this part, little: a kind's
acts are the same every day; market days, feasts and crises change the hours and the prices. Now, per town and per
player slot (`data/themes/fantasy/towns/matters.json`, `game/world/townlife/parts/town_matter.gd`):

- **One matter at a time**, from the world's facts: the town's live crisis first (famine or siege, plague, war, fire,
  unrest each have their own), else a rival neighbour, a lost cart, a trade the town lacks, or one of three that any town
  can have. A lot decides between those that fit about equally well. Never the last one again, and not one the slot has
  met last in another town while there is a choice.
- **Three beats between three people.** Day 1: "Ask about <town>" names a keeper with something on the mind; asked, that
  keeper tells it, and the player takes one of two sides or leaves it be. From the next day a second keeper (in two matters
  one in the nearest neighbour town) has two or three choices that cost coin, goods or hours. From the day after, a third
  tells how it came out: a chance moved by the side taken, between a third and a half ending badly.
- **A mark for six days**: prices of a kind or of the whole town (at most 20 % either way, inside the price band),
  emptied shelves (which refill by the usual loop), other keepers' friendship, a line in what keepers say, a journal line.
  Then three days' rest.
- **Left alone** for seven days it is settled without the player: a line about it if he had only taken a side, the
  outcome's mark without his share if he had done the second beat.
- **The regular**: a keeper visited on three different days says so once, and from then on keeps the usual back (the first
  thing on the shelf at half price, once a day). Fourteen days away and it begins again.

Bounds and quiet: at most one row for a matter and one for the usual on a card; no toast, no ticking (a town's record is
brought up to today when the player is there); at most 24 towns and 80 keepers remembered per slot. A town with fewer
than three keepers of the kinds a matter asks for has none. Lint rules M01-M10 (`tools/town_life/town_lint.py`).
A part may now also have `extra_body`, `price_bp` and `about_more` (see `town_parts.gd`).

Proof: `test_town_matter` (pure, core profile) and `test_town_three_days` (full profile: three days lived in a country
town by player commands, the offers of each day listed; `-- place=city` plays the matter whose second beat is in the
neighbour town). Not played by a player command suite: the crisis matters, and a matter left to settle by itself.
