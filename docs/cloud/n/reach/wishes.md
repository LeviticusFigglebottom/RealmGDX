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
