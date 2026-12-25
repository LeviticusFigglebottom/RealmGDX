# Trade on the roads: places that need each other

The lead's order of 25 December: a village makes one thing and lacks another; on the roads this must be seen and told.

**Who brings what.** `TradeRuns.pairs` (`game/world/roadlife/trade_runs.gd`, pure) reads each place's niche (cloud W, on the settlement's record: `makes`, `wares`, `lacks`).
Every maker and the buyer who sends to it have one carter of their own. He goes out in the morning, arrives, and goes home the next day, with what the other place makes
if his own lacks it, else empty. The journey's home has no niche: it sells flour and sends for what its two nearest neighbours live by (`home` in the data).
A place without a niche record has no carters, so nothing changes in a country that knows none.

**Where he is** follows from the seed and the minute, as for all travellers. Nothing is saved but that the player has met him. He is the same person every trip, so he is known by the third.

**What stops him** is true: a siege, sickness, hunger, unrest or a fire in the town that makes it, a siege or sickness in the town that waits (`TownLife.crises_at`), and the river in flood
(`WeatherActs.river_state`) where his way crosses a bridge. Who is under way already goes on.

**What he says.** His load and for whom. Asked for news, first of the trade: why a load does not come, or that it is dear, by the board the stalls themselves sell from. The road's everyday
carters carry the goods of the place they come from, and say so where the other end lacks them.

**What it is good for.** `trade_dear` and `trade_shut` are subjects of the rumours: a trader, an innkeeper or a traveller tells of them, the mark lies on that town, and is settled there by what is so on arrival.
A load bought off the mules costs more than either town pays for it, so nobody lives by standing at the roadside.

| File | What |
| --- | --- |
| `data/surfacing/road_trade.json` | every number and word |
| `data/surfacing/rumours.json` | the two topics, who tells them |
| `game/world/roadlife/trade_runs.gd` | the rule, pure |
| `game/world/roadlife/road_life.gd` | the carters on the roads, the card, the news |
| `test_trade_runs`, `test_trade_met` | the rule; one met and followed in the running game |

**For the PC to look at:** a mule train at about 10:00 on the road between two places of the country. Every load looks like the same pack today: planks, sacks, salt baskets, ore and bales are wanted (`party["load"]`, `party["trade"]["good"]`).
