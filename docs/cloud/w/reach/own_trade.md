# Reach: own businesses in the walked world

Cloud W, branch `claude/cloud-w-own-trade` (row 10 of the slice plan, "trades and own businesses"). Read by code and played
headless on Linux; NOT GPU-verified for any look.

## 1. What a player could own and run before this part

Path: Title -> New Journey (`MainMenu.launch_new_world`) -> Belorgard; E goes through `LivingValley.interact_candidates`.

| Piece | Where | Walked world, panel or model? |
|---|---|---|
| A town business bought from its keeper, or founded on a rented frontage: three price levels, staff with traits, a rival, the levy, a till to fetch, a buyer after four bad weeks | `TownOwn` (`game/world/townlife/parts/town_own.gd`), choices on the shop's card (`town_life.gd` `_present_main`), registered in `town_parts.gd` | **Walked.** Buying asks a friend (30), hard times or a seeded wish to sell, and about 1290 copper for the general shop. Holes: see section 2 |
| The homestead's shop: goods from the pack on the counter, price within the town's band, daily sales by the Chronicle's demand, a till | `HomesteadBusinessSim` (`game/livelihoods/homestead_business.gd`) through `ValleyHomestead` (`game/scenes/valley/n/valley_homestead.gd:909-945`) | **Walked**, after a plot and a finished house (about day 19 in lane N's month). Its hands (`business_hire`) are **panel only** (`game/ui/models/homestead_family_model.gd:742`) |
| `PropertyDeeds` (`game/progression/property_deeds.gd`) | `ValleyHomes` / `ValleyHomesLife` | **Walked**: town houses, no trade in them. The chest's "stolen wares" (`valley_homes_life.gd:257`) are goods kept in the ledger, not stock for sale |
| `ValleyManor` (`game/scenes/valley/valley_manor.gd`) | the deeds office at the exchequer waystone (`valley_pillar_hub.gd:528`) | **Walked by card**: an estate with rent and raids; nothing is sold over a counter |
| Caravans | a venture staked at a bank (`town_bank.gd`); the carts on the road (`valley_caravan_parties.gd`); one's own load between towns | Ventures only in a town with a bank (none walked with the region off). No caravan of one's own |
| Crafting stations | `StationCraft.sell_item` (`game/crafting/station_craft.gd:445`) | **Walked**: one's own work sold to a town buyer, no shop |
| Hirelings | companions, sellswords (`valley_sellswords.gd`), the band | **Walked**, for the road and for war, never for a counter |

## 2. The widest gap, and what was added

A town business stood beside the town's economy instead of in it, and most newcomers could neither get one nor be rid of it.
New code: `game/world/townlife/parts/town_own_trade.gd` (`TownOwnTrade`); hooks in `town_own.gd`; numbers and words in
`data/themes/fantasy/towns/own.json` (`trade`, `lease`, `resale`, `neglect`).

| Before | Now |
|---|---|
| Out of a newcomer's reach (150 copper) | **Lease**: a keeper who has traded with him a little (friendship 8) lets the shop for four weeks' rent down (about 112), then about 28 a week out of the till. Rent missed three weeks running: he takes it back |
| Takings from catalogue prices only | **The town's own people and prices**: custom follows the Chronicle's population since the day he came, and thins as the goods the shop deals in grow dearer on the board than they were then |
| Nothing could be stocked | **The storeroom**: goods from the pack, five at a time, forty at most, only what the shop deals in. An `ItemLedger` away container (`own_shop:<business>`): a move, not a copy. They sell in place of goods the shop would buy in, at what the stalls pay a seller |
| Seven shops, seven times the takings | **One town, one purse**: all he owns in a town takes at most `town_cap` a week (240 in Belorgard) |
| A shop bought on the last day of a week took a whole week | The first week runs from the day he came |
| Could not be sold | **Sell up** after four weeks: three quarters of the lesser of what he paid and today's price; or hand a lease back. The till and his goods come with him |
| Could not be lost | **Neglect**: books unread for more than three weeks, slack work; twelve, and it is let to somebody else, with what lies in it. A till of 150 or more draws **thieves**, more for an absent owner and in bad times |
| A founded shop was an unmarked spot by the market cross | **A stall** (table, basket, crate) on clear ground near it, solid, there again after a load |
| The words of a sale or a refusal were lost when the card went back | They stand on the keeper's card |

He hears of it: one line on the HUD at each week's end (the till, the thieves, the warning, the loss). A loss is said once
more at the next door he opens in that town.

## 3. Proof

- `game/world/townlife/tests/test_town_own_trade.gd`: the pure rules, with planted faults.
- `game/tests/w_travel/test_w_own_trade_live.gd`: from New Journey, "The Open World", seed 11, E and clicks, F5 and F9. The days
  between visits are passed with the living clock by the test, and the 1200 copper of savings for the stall are given by it.
  `W_OWN_PLANT=1` must fail OT5 and OT10.
- Measured (seed 11): the leased general shop leaves 102 a week after wages and levy, 74 after rent; an honest day is about 75.
- On a trial merge with `claude/cloud-pr-differ` 83a9930a7 (no conflict) this journey and `test_merchant_shop` both pass. Both lanes
  change `town_own.gd`, `docs/SAVES.md` and the CI list.

## 4. To photograph (PC)

New Journey -> The Open World, seed 11, about 10:00.
1. The general shop's card, 6.5 m east of the market cross: "Ask to run it on lease" (buy a little, haggle and do the odd job first).
2. Its page after signing, then "The storeroom" with grain in the pack.
3. The founded stall by the market cross ("Rent a frontage", needs about 400 copper): does it rest on the ground, does it face
   the road, is it clear of Vela's and Maelis's stalls? By day and at 21:00.
4. The page after two weeks: do the week's lines fit the card at the largest text size?

## 5. Open

- Nobody stands behind the founded stall, and customers are counted, not seen.
- The buying page of one's own shop still sells to its owner at the common price.
- With the region off only Belorgard's seven businesses and the one frontage can be had.
- A caravan of one's own is missing everywhere.

## 6. A stall of his own on the square, by the week (30 December, the lead's order for the second month)
**Why:** the leased shop asks a keeper's friendship and about 112 copper down, a founded one about 400. A newcomer could have neither. Now the same card that lets a frontage ("Rent a frontage to open a business of your own", at the
town hall, else at the general shop) begins with a stall on the square: two weeks' rent down, then the rent out of the till.

| | Where it stands in `own.json` `pitch` |
| --- | --- |
| 12, 18, 28 or 40 a week by the town's wealth, two weeks down (36 in Belorgard) | `rent_by_wealth`, `down_weeks` |
| general goods, cookshop, tailor, bakery; one stall to a town and owner | `kinds` |
| sells six tenths of what a shop with a door does; with nobody hired behind it, less than half of that again | `custom_bp`, `staff.none_bp` |
| the rent missed two weeks running: the place goes to another, and he is told | `late_max` |
| what a week leaves after rent, wage and levy: 14 to 47 in a village (`test_town_own_trade`) | under an honest day's 75 |

- **In Belorgard** it stands by the market cross, where a founded stall would; **in a place of the country** on a free spot of the square beside those of the long carts, its counter to the middle. His hired hand stands behind it in its hours.
- All the rest is the owned shop's: prices, hands, the rival, the storeroom (what he carries home from a trading round sells over its counter), thieves, the week's book, F5 and F9.
- **For PR and MQ, second month:** `TownOwnTrade.pitch_in(rec, sid)` is the stall's business id in a town ("" for none), `TownOwnTrade.pitch_terms(wealth)["down"]` the price the wish waits for, `late` of its entry the weeks the rent is owed.
- **The guild's side (cloud X):** section 7.
- **Proof:** `test_w_own_pitch_live` (New Journey, seed 11, by keys: taken, manned, saved, three weeks, given up; in a country place where he is set down; lost by the rent), `test_town_own_trade` (a stall that sells like four shops is planted).
- **Room:** all 57 places of eighteen countries (six peoples, seeds 1 to 3) have a free spot for it.
- **To look at (PC):** the stall by the cross and the one on a country square, by day with the hand behind it and at night without; not seen on a card.

## 7. The stall he keeps himself, for a day (the lead, 30 December, 16:50 UTC)
Whoever lets the frontages (town hall, else general shop) has the row "Stand behind a stall yourself today", from 7 to 16 o'clock, for 2 to 9 coppers by the town's wealth, half as much again on a market day; whoever has the stall by the week (6) pays nothing. The same place, so nothing on the square moves.

| | |
| --- | --- |
| Laying out | up to four goods from the pack, twelve of each, and a price: a little under the stalls, theirs, or over. The card says what the stalls ask and would pay him, and what they asked for in vain the last time he stood here |
| The day | 1.3 people an hour, a third more on a market day, spread over what is left of the day. They come for what the place lacks. What they say tells whether they are keen, doubtful or cool, and that is what they will really give. Hold, come down, take their offer, let them go; talkers, cooks and builders stay for one word more |
| Between | a hand under the cloth (a grown one or a child's), the neighbour (undercut, they come over; else they ask him to mind their table and says what is wanted here), the market's warden (weights; in hunger or a siege the just price of bread and meat; stolen goods), rain when it rains |
| Evening | the count: sold, what the stalls would have given for the same, rent, fines, what went without coin, what was asked for in vain |
| Goods | stay in the pack until they are sold: a load, a fight or a fire in the middle of the day costs the day and nothing else. Twelve metres off for a second and a half, and it is packed up |
| The town | each piece sold makes the next cheaper at its stalls too (`sold_aside`); yesterday's customers do not come (half the next day, three quarters the day after); what he took over the stalls' price counts against the week the town has for his shops (`trade.town_cap`) |

**What it pays** (`test_stall_day`, 240 days each, rent and fines taken off, over selling the same load to the stalls):

| How he stands there | the load | a day | best |
| --- | --- | --- | --- |
| reads the people | what the place lacks | **43** | 66 |
| always holds his price | the same | 36 | 66 |
| always a little under the stalls | the same | 39 | 66 |
| over the stalls, and holds | the same | 26 | 66 |
| takes every offer | the same | 18 | 66 |
| reads the people | what the place makes itself | 24 | 66 |
| reads the people | the same in a rich town on market day | 56 | 67 |
| buys at the stalls there and sells beside them | | -10 | 17 |

**Over the six peoples' starts** (`test_w_stall_pays`: the game's own boards, the home and every near place, twenty days each, who reads the people): 48 to 54 a day on the mean with what the place lacks, 39 with what it makes itself (31 December, on batch 11's country), 67 at the best, of 1000 days. Seven days running in one town come to the 240 it spends with him, and leave nothing for his shops there.

- **Files:** `game/world/townlife/stall_day.gd` (the rules, pure), `parts/town_stand.gd` (place, cards, purse and pack), `parts/stall_comers.gd` (the bodies), `data/themes/fantasy/towns/stand.json` (numbers and words). Saved: `parts.stand`, `docs/SAVES.md`.
- **What one sees:** beside the table stands a prop for each good that still lies there. Three people at a time: one at the table, one behind, one on the way; they set out out of his sight, are of different trades, and walk off when they are served. Whoever has the stall by the week finds it without the hired hand that day.
- **Looked at by software** (640 x 360, llvmpipe / NOT GPU-verified; `game/tests/w_travel/shot_w_stall_day.gd`): the cards, the table, the people before it. Two faults only the picture showed, both cured: the card swallows what stands in square brackets, so he could not read which good was wanted; a wine jug for finery stood as tall as a man. The basket that took its place was one of loaves, the iron a crate of cabbages, and the sack of grain stood to its middle in the paving: since 31 December each good has a thing of its own (`grain_sack`, `cloth_bolts`, `iron_bars`, `tool_box`, `finery_box`; sheet `goods_stall` of `tools/ai_props`).
- **For the PC, to photograph:** ten in the morning, Belorgard, by the market cross with three goods laid out: from behind him, and from the fountain; the same on a country square; a customer walking off; rain with the goods covered (while it rains a cloth lies over what rain would spoil, `goods_cover`, if he has covered it).
- **Proof:** `test_stall_day` (the rules, planted), `test_w_stall_pays` (six peoples), `test_w_stall_day_live` (15 rows by keys: New Journey, seed 11, F5 and F9 in the middle of the day; HARNESS: days passed by the clock, cloth given for the second day, set down in the country town, the stolen pieces and the warden's coming).
- **Seen again by software, 31 December** (`docs/cloud/w/pics/stall_day_llvmpipe.jpg`, llvmpipe / NOT GPU-verified; the last picture with the rain and the cloths): the goods can be told apart, three lie under a cloth, the iron does not. **Open:** somebody with twelve coppers on them may bargain for a piece of ninety; it reads oddly.
- **By mouse alone:** `test_w_stall_mouse_live` (31 December): from the reeve's card to the count, every row brought into view and pressed by real mouse events, planted. That the pointer comes free on a card at all is lane T's cure (`cloud-t-p4`).
- **Not in it:** single crafted pieces; animals; two players at one table.

## 8. The stall in the guild's eyes (cloud X, 30 December)
The square is all the guilds': in a town with a guildhall (Belorgard has none) the rent of the place
goes by how he stands with them (one that struck him off comes first, then one whose roll he is on) and by what the realm's trade law says (its own words: "only guildsmen may sell in the square", "anyone may set up a stall"):

| He is | No trade law | The charter stands | The open market stands |
| --- | --- | --- | --- |
| on the roll | a fifth less | a fifth less | plain |
| on no roll | plain, and the row says what a member pays | half as much again: the warden looks at the pigeons | plain |
| struck off | half as much again | half as much again | plain |

- **It goes by how he stands today:** joining, a year on the roll that ends, a theft from a stall of a guild's goods, a new law of the realm each move the rent from the next day on. He is told once, with the old rent and the new, and it stands in his journal.
- The guildhall's card names his stall and what it pays, when the guild has a say in it.
- **Nobody is shut out of the square.** The charter's words would allow it; a newcomer's first stall would be gone with the next ruler, so it costs him instead.
- Numbers and words: the `guild` object of `guildhall.json` (`pitch_less_bp`, `pitch_more_bp`, `pitch_*`). The entry keeps `guild` (docs/SAVES.md); an older stall is told at its first day.
- **Proof:** `game/tests/life/test_guild_stall_live.gd`.
