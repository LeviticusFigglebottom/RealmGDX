# The days of the long carts (cloud W, 25 December)

The lead's order: seed 3's trade is thin; let the road bring goods, told of beforehand, so that every country has one good round.

**The rule.** Every fifth day carters from far off stand in one place of the country, from six till dusk. The places take turns, in an order the
seed draws. That day the stalls there pay well for two goods the *neighbours* live by, and sell cheap up to ten pieces each of two goods *nobody* in the
country makes. So one brings what lies cheap elsewhere, and carries off what is missing at home.

**He can know it.** From five days before, the road post, the notice board and every keeper ("What sells where", and asked about the town) say it: "The long
carts stand in Evilfell in 2 days. They pay well for timber and iron, and bring cloth from far off."

**He can see it.** Two wagons with their goods and a carter each stand on the square (not seen on a card yet). E there opens "The Long Carts", the place's own stall
card with their goods.

**One price.** `LandWorth` stays the one rule; it asks `RoadDays.price` last, so the stalls, the road post, the map and the keepers say one number. Nothing is saved but the day a market was
last filled (`markets[..].visit_day`), so that a load does not fill it twice.

**No way to get rich by waiting.** What they brought stays cheap in that place for three days after, and he cannot carry a price beyond the common steps. Fine things are never among it.

| File | What |
| --- | --- |
| `data/themes/fantasy/towns/road_days.json` | every number and word |
| `game/world/settlement/road_days.gd` | the rule, pure |
| `game/world/townlife/parts/town_road.gd` | the word and the wagons |
| `test_road_days`, `test_w_road_days_live` | the rule, and the day by keys |

**Played by keys** (`test_w_road_days_live`, 7 of 7; ten trading days on seeds 1 to 3, `TRADING_DAYS.md`): a thin country's trade went from +2 to +45 copper a day, the best country's to +59; nobody passes an errand's 75. The first draft
(1.9 of the usual price, fourteen pieces) brought 388 in one day on seed 3 and 72 a day on seed 2, too near the bar; now 1.7 and ten pieces.
