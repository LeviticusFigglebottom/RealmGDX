# Lane N: the wishes of the second month (30 December 2026)

Order: INBOX_N 30 December, 12:55 UTC, 1. PR's plan: when his purse first passes a price, somebody tells him of the thing (PR). Here: each of the
six can be bought, entered, worked and lost by keys, in Belorgard and in a village of the country.

| Wish | In Belorgard, before | In a village, before | In a village, now |
| --- | --- | --- | --- |
| **House** (180, by size and wealth) | bought, entered, lived in; shut for upkeep. Never sold | bought; **no room behind the door**: a card | He walks in. The room is read from the house's own floor (`CountryRoom`): its hearth where its builder has one, its bed, else a bed set at a wall, and a chest; every people's house. Bed, chest, hearth, furniture as in Belorgard. New in both: **sold back to the town** (60 of 100) |
| **Workshop and counter** | the homestead's shop; a frontage or a keeper's shop (`TownOwn`) | a frontage or a shop, no test had walked it | walked: rented, kept by a hired hand, sold up |
| **Manor or stead** (240, 620, 1450) | a deed on paper at the exchequer's stone: **no house, no sale, no end to a debt** | **nowhere** | At the house that keeps the place's papers (duty `deeds`). In both: an empty house of the town goes with it, its own deed opens the books, the week's count is answered there; four weeks in the red and the exchequer takes it, told each week; or he sells it |
| **A hand** | the bench by the strip | in his shop, or in service on his estate | the same, and one in his wood |
| **A share in a cart** (his goods, or coin) | Tessa's cart, the town's caravan | **nowhere** (a venture at a bank, where there is one) | the town's carter (duty `carter`): every fourth day, to the three nearest towns by turns; he may go with it and is paid there |
| **The pines** (240) | Halungard, a scene of its own | **nowhere** | a wood beyond the last houses of every town (`CountryPines`): asked for at the papers, sold to who has a roof there; the same hand, thieves, lords and dearths |

## For PR (who tells him)
Prices and places, read from the live world: house `TownDuties.homes_of(lv, sid)` (`row.price`, `door`); estate `ValleyManor.live_cfg().tiers`,
asked at `TownDuties.at(tl, lv, sid, "deeds")`; cart at duty `carter`; wood `ValleyUpland.rule("price_cp")`, `CountryPines.whereabouts(lv, rec)`; shop
`TownOwn.sale_price`, a frontage at the town's host house. Whether he has it: `ValleyHomes.homes_of(slot)`, `ValleyManor.estates_of(slot)`,
`CountryPines.town_of(land, slot)`, `TownOwn` record `owned`.

`ValleyHoldings.holdings(session, slot)` gives the same for INTERFACE's page of what he owns (houses, estates, wood, loads, hands outside a shop): only reading.
What it does not have: the homestead's shop has no week's end of its own (`week` {}); a wood's till only on the day he stood there; a sheet of an estate from
before 30 December does not say when it was.

## Faults of the game found on the way, cured
- The week's dues set an estate's debt to nothing (`ValleyManorDues.begin`), and raiders who came to an estate in debt paid it off (`resolve_night_raid`): no estate
  could ever be lost.
- A deed bought and sold the same hour gained 20 coppers (the 80 in a new estate's treasury): the clerk pays 55 of 100 now, so it always loses.

## Proof
HARNESS in all of them: set down before a door or along a line, the purse filled, the days passed by code, a debt set. By keys: E, the cards' buttons, F5, F9;
in the room of the village house also every step, with W.

| Test | What | Result |
| --- | --- | --- |
| `test_n_wishes` | rules: deeds, debt, sale, cart's bound, saves, who asks for work; 2 planted | 11 of 11 |
| `test_n_wish_house_e2e` | a village house from the sale to its loss, and the room in every empty house of that country | seeds 1 and 3, 7 of 7; seed 2, 6 of 6 before the page and the steps with W |
| `test_n_wishes_e2e` | estate, cart, ride, wood, shop in a village | seed 1 all; seed 2 estate, cart, ride |
| `test_n_estate_home_e2e` | the estate and a sale in Belorgard | seed 1, 4 of 4 |
| Planted, each red | `paper`, `never_lost`, `anyone`, `forgets`, `bare` | 5 of 5 |

## Not done, not seen
- A bed is set down where the builder does not name one. Whether such a house shows a bed of its own beside it, **only a picture tells**.
- Hands for hire in a village are those of a shop, an estate or the wood; there is no strip of land to rent there.
- The village's cart is not seen on its road, nor the carter with it. Nobody tells him of any of this yet: that is PR's.
- Never on a GPU, never on Windows.

## For the PC to photograph
1. Seed 1, Belabrook, Fletcher House (30, 605), bought: the room by day. Bed and chest at the wall: do they stand right, is there another bed? The same in a
   roundhouse (seed 3, Toromund, Dunbrae House) and a boat longhouse (seed 1, Gulling House).
2. The wood by Belabrook (95, 640), by day, with a hand: stake, stack and hand on open ground, clear of trees?
3. The estate's card at the stone in Belorgard with all its rows, at 16:9 and at the largest text.
