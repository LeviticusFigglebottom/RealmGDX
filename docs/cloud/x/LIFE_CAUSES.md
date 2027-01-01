# What is really true on the first morning of each of the seven lives

X, 1 January, for QUESTS' `life_*.json`. **Read in the code of `claude/cloud-x-morning`, not run;** how often a thing is so is reckoned from the rules, not counted, where it says "about".

## For every life
- The start town's people stand in two lists: Belorgard's fixed cast (the people's store) and the Chronicle's notables. They are not the same persons. One sentence must not mix them.
- The journey opens two days before the first great holiday; weeks can pass before it with him in the world. In a land at war it opens at once.
- The Chronicle's own matters (`get_active_situations(sid)`: feud, debt, somebody missing, a cart missing, a threat) are there on about one morning in a hundred each; a want of bread often where there is hunger.

## The cause to take, life by life
| Life | Draft | Is it so? | **Take instead, or keep** | Where it stands |
|---|---|---|---|---|
| **Ruler** | a petition; a neighbour's envoy; an empty treasury | No petition exists. An embassy is sent only on the first of a month: none at the beginning. The treasury is always a number (in crowns), "empty" is ours to define | **The bench: two cases every day that he may judge himself**, in his power and today. Second: the neighbour who thinks worst of him, and what he wants | `ValleyCourt.docket(sid)` (id, plaintiff, charge, fine), `judge()`; `chronicle.envoys(pid)` (realm, ruler, opinion, wants) |
| **Noble** | the ledger: a debt in his house | Nobody has a debt on the first morning. The Chronicle's debts between others: about one morning in a hundred; the board has made-up ones oftener | **A case at the bench (he may judge too), "an unpaid debt to X" where it is among them;** second: the realm's collector, who comes tomorrow where the realm's law tithes | the same; `RealmCollectors` (`anchor_day`) |
| **Priest** | a death nobody will speak of | A notable's death in sixty days: a few in a hundred, with a cause only for plague and battle. A common man's death is no event. "Nobody speaks of it" would be made up | **The feast, mostly two days off:** how it is kept (rich, plain, not at all) and why. The death only when there is one | `TownFeast.at(session)` (name, days, kept, why); `events_since` kind Death, `why_events` |
| **Guard** | a complaint on his own beat | **Yes**, always in Belorgard: a brawl before the Flagon, a loose pig, short weight, poaching. He can hear or fetch, not judge | keep it; the day's order of his sergeant stays his work | the same `docket()`; `TownDuty` |
| **Merchant** | a late load | **Often:** a cart delayed, with its cause (weather, robbers, beasts, mud, snow), where from, how many days, what it carries. It is the town's cart, not his. Not every morning: then Tessa's cart, robbed five days ago, always true in Belorgard. A debtor of his: never | keep it | `events_since` kind CaravanDelayed; `view().party(id)`; `get_active_caravans()`; `valley_cast.json` `road_raid` |
| **Artisan** | an order with a day to it | None in Belorgard on the first days; in a country town neighbours order raw goods the same day | **The feast is the day.** The order itself the line has to make as a thing of its own, with who wants it. Dear iron or cloth where the market says so | `TownFeast`; `get_settlement_prices(sid)` (band, trend) |
| **Beggar** | a place to sleep, and somebody who would use him | No place to sleep is modelled: a wish, not a fact. **Somebody who would use him: yes,** the hooded man behind the Flagon has a parcel to be carried, from dusk | the parcel, tonight | `ValleyLaw.take_job` (reward), his hours 19 to 5 |

Ruler, noble and guard draw on the same day's sheet: two cases. So that no two lives in a town get the same: the ruler decides one, the guard brings one in, and the noble gets the collector when both are taken.

## Pitfalls
- The court sits from seven to eighteen, and not in a siege or a fire. Some of its cases are six stock charges drawn for the day, others are real deeds (`source`).
- A late cart lands, a case lapses after three days: keep its id in the run, and ask again when he says yes.
- `StoryEngine.requires` knows none of these yet (events, carts, prices, the docket, the feast, a life).
- All but the feast, the prices, the carts and the neighbours' opinion are Belorgard's alone today.
