# The money and the trades of a town's quarters: what lives, what is joined, what is missing (cloud X, 25 December 2026)

For the lead, before anything is built. Read from the code on `claude/cloud-x-thief` 3f1c0e832 (batch 9 in it) and CT's quarters (`cloud-ct-buildings` 3924fa7b0). The first column is what the lead asked for.

**In one line:** nearly all of it is there and hardly any of it holds together. There are two banks that do not know of each other, a guild whose badge nothing reads, and no lender at all where he is poor.

**Parts 1 to 3 are built** (`claude/cloud-x-guild` 8e0d610c34, 25 December, for batch 11). The table below is how it was before.

## 1. The table

| Asked | Lives today | What is wrong with it | Proposal |
| --- | --- | --- | --- |
| **Money safe from the thief and his own death** | `TownBank` (kind `bank`): an account in each town, 0.5 % a week, a vault that can be robbed (a quarter gone, more often in war; a paid guarantee covers it). A defeat takes from the purse only | Nobody tells him: he wakes robbed of half his purse and hears nothing of a bank. Whether an heir finds the account is not tested | **Join:** one line on the morning after a robbery, where a bank is near; a check that the heir has the account |
| **Loans, with interest and a named consequence** | Two lenders. `TownBank`: 20 to 400 by wealth and name, 10 % fee, 14 days, 10 % a week late, after 28 days it becomes the charge "theft". The **clerk's table** on Belorgard's market (M8's counting house): 200 for 7 days, then **a collector by name** comes looking for him | They do not know of each other: he can owe both. At `TownBank` nobody ever comes; one day the watch wants him for theft | **Join:** `TownBank`'s debts get the same collector, who is there already, before any charge. Who owes one house gets nothing at the other |
| **Changing money** | `money_changer`: marks at a rate by town and day, the weighing game | Stood in 3 of 20 towns and cities | Leave. It is a game for who wants it |
| **Letters of credit from town to town** | Both banks write them; `TownBank`'s are cashed in another town | Need a bank at both ends, and it stood in 7 of 20 | **Join:** the guildhall cashes a letter too (20 of 20) |
| **Small places: a moneylender or none** | None: 0 of 10 villages have any lender. The pawnbroker (15 of 20 towns and cities) says it "lends on anything that can be carried", and **has no row that lends** | The poor newcomer, whom it is for, cannot use it | **New, the one new thing:** "Leave something for coin": a thing out of his pack, half its worth, fourteen days, then it hangs in the shop for sale. No interest, no book. At the pawnbroker, and in a village at the general shop |
| **Market days** | One in seven, in every place from a village up, wider hours, stalls by size, villagers come in, visiting traders, the fair four times a year | Works | Leave |
| **Stall fees** | His own stall by lease, **only in Belorgard** (`TownOwnTrade.stall_site`). Elsewhere on a market day he can work the keeper's stall for 4 to 14 coppers | Away from home he can only sell to the stalls | **Join, small:** on a market day a pitch for a few coppers: an hour, his own goods out of the pack, at the price a buyer pays and not the one a stall pays. The realm's Guild Charter shuts it to who is no member, the Open Fair makes it free |
| **A hall for each trade quarter** | `guildhall` stood in 20 of 20 towns and cities, one to a town, whatever the trade. CT's quarters give it to the craft lanes, the old town, the market, the looms and the foreigners' quarter | It is "the guild" of nothing in particular | **Join:** the hall takes the trade of the quarter it stands in (smiths, weavers, masons ...), in its name, its words and its work |
| **It gives work** | "Take a commission": a throw of the dice for 35 or 8 coppers. Beside it live N's neighbours' orders, W's smith orders and the board, which ask for real goods | The guild's own work is the only one that is dice | **Join:** the hall's board shows N's and W's orders of its trade; the dice row goes |
| **It sets prices** | "Members are cheaper to deal with", says the card | **Not true: nothing reads the membership** (`guild_member`, `guild_journeyman`, `guild_master`) | **Join:** a member pays less and gets more at the shops of that trade in that town. A few per cent, inside the bounds the prices have |
| **It shuts out who cheats** | "Sell without the guild's leave": dice, a fine of 12 | The hall's "long memory" is 10 points of regard at the hall and nowhere else | **Join:** caught cheating (clipped coin, false weight, selling outside the charter, or stealing from a member), he is off the roll for a season and that trade's shops ask more. By `TownMemory`, which is in batch 10 |
| **Rising in it** | Masterpiece: 25 coppers and 30 in 100, **with no piece in his hand** | Dice in place of the one thing smiths, cooks and weavers can really do here | **Join, last:** a thing he made himself, of good quality, is what the wardens look at |

## 2. What stays out
- `CraftGuildSim` (six companies with charters, apprentices and dues by the week): runs in the institutions' hub only, nobody meets it in the walked world. It is a second guild with books to keep. I would not join it.
- No bank statement, no dues that fall due by themselves, no list of members. What he must remember is said to him by a person.

## 3. In this order, each part by itself
1. **The two banks know of each other, and a person comes before the watch does.** Nothing new to learn; mends an unfair consequence.
2. **Leave something for coin.** The smallest, and for the first evening the most useful.
3. **The badge counts:** prices, orders in place of dice, shut out for a season.
4. **The hall is of its quarter's trade.** Waits for worldgen's and CT's quarters; today's one hall a town takes the town's first trade until then.
5. **A pitch on market day.** With N.
6. **The masterpiece is a piece.** With SK and W.

I would build 1 to 3 now and ask again.

## 4. Questions
- **PR, answered 16:25 UTC: yes,** whoever holds the council's guild seat counts as a member. No second head of the guilds beside the villains' `trade_master` (VillainRoll). A hall reads the names of the two quarrelling guilds where the story has them (`TownWorld` facts `quarrel*`).
- **N, answered 16:15 UTC: yes to both, X builds them.** The pitch only where nobody keeps the stall (`tw.keeps`) and on the market day; the row "join" at the guildhall stays (`test_n_city_e2e` CE3).
- **W:** may a debt at `TownBank` go through `ValleyDebtCollector`? It would need one more place to read debts from.
- **CT:** the commission, the masterpiece and the "members are cheaper" line are your words in `guildhall.json`; I would change those rows and leave the rest.

## 5. How it was counted
Ten seeds laid out by the planner, no world booted; each with one village, one town and one city **by my own setting**, so the numbers say which houses such a place gets, not how many towns a journey has. Banks: 2 of 10 towns, 5 of 10 cities. Not played by keys: this is read and counted, no walk.
