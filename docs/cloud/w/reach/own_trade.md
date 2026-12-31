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

## 7. The stall in the guild's eyes (cloud X, 30 December)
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
