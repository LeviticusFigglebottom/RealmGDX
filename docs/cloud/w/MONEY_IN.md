# Every way coin enters the purse in the walked valley, and what bounds it

Row 10 of the slice plan: no run beats honest work beyond about twice. The search that keeps it so is
`game/tests/w_travel/test_w_no_money_loop.gd` (no valley, about two minutes for three worlds; `NL_SEEDS`, `NL_YEARS` pick others).
The last column names its check; "bound" means a cap in data or code that needs no search. Paths are under `game/`.

An honest day, derived there from the game's own works at the town's own prices: 16 waking hours filled with the best paid
first, a forge shift with a beginner's hand and what the race, the quarry face and the wood give back in a day, sold to the
produce buyer: 168 to 205 copper in the three worlds of the test (166 a day measured in a played week).

| Way | Where | Bound a day | Seen by |
|---|---|---|---|
| Forge shift (`day_labour`) | `surfaces/valley_surfaces.gd:657`, bonus `scenes/valley/valley_skills_life.gd:331` | 24 (+12 at most, + smithing) for 6 hours | the honest day |
| Watch shift | `scenes/valley/valley_rank_verbs.gd:375` | 18, twice that in war; one a day, 6 hours | bound |
| Fish, stone, game, eggs sold to the produce buyer | `scenes/valley/n/valley_land.gd:1713` | the places' `regen_per_day`; the good's glut; the market's purse | the honest day |
| A crop of the rented strip | `scenes/valley/n/valley_land.gd` `harvest` | 5 to 10 days a crop; 12 bunches of moonleaf or 5 of flax to a measure, the rest hangs over | NL12 |
| Any good sold at a stall, the buyer or the Market page | `surfaces/valley_surfaces.gd` `trade_total`, `scenes/valley/n/valley_land.gd:836` | each unit at the price it leaves; purse 1000, +160 a day; the Chronicle's own price (`ValleyTradeFlow`) | NL1 NL2 NL4 |
| Goods sold at a country town's stall | `world/settlement/settlement_services.gd:290` | the same glut, by town; that seller's purse (300 to 2400), refilled by 8% a day | NL3 |
| Goods sold to a town's shop | `world/townlife/town_life.gd:533` | the shop's till; the sale gluts the town | NL7 |
| Market goods off a shop's shelf | `world/townlife/town_life.gd:478` | never under the stalls' price; the shelf refills by a third a day | NL7 |
| Own forge, kitchen and bench work | `crafting/station_craft.gd:836` | 3 pieces (more with perks), falling price, the buyer's day purse (:48) | NL5 |
| Own weaving and pottery | `crafting/station_craft.gd` `hand_work_cp`, `quote`; numbers in `data/themes/fantasy/crafting/town_stations.json` | 3 pieces, the buyer's day purse; the stuff paid back at best, the hours at 14 coppers, less with his shelf full | NL5, `test_w_crafts_two_pays` |
| Gear at the smith's and the market's boards | `items/item_trade.gd:163` | 0.55 of the worth, metal's index at most 1.3; own work out of the station buyer's purse | NL5 NL6 |
| Things on the Market and Crafting pages | `scenes/valley/valley_economy_binding.gd:297`, `scenes/valley/valley_sim_command_router.gd:1080` | never more than the boards pay | NL6 |
| Homestead's shop | `livelihoods/homestead_business.gd:633` | customers, stock put there by hand | NL10 |
| A bought town business | `world/townlife/parts/town_own.gd:378` | the week's `takings_cap` (90 to 900 a week), price 200 to 6000 | bound |
| Rent of a house, a manor's treasury | `scenes/valley/valley_homes.gd:532`, `scenes/valley/valley_manor.gd:296` | by the week, less upkeep; must be bought | not searched |
| Counting house: interest, letters, a loan | `travel/m8_economy_siege.gd:22`, `scenes/valley/valley_road_travel.gd:1440` | 0.2% a day; a letter costs 3%; one loan of 200, none after a default | NL8 NL11 |
| The changer's marks | `world/townlife/parts/town_bank.gd:396` | 20 marks carried, 4% each way | NL8 |
| Escort, a mended wheel, a won road fight | `scenes/valley/valley_caravan_parties.gd:301`, `scenes/valley/valley_road_travel.gd:1100`, `:1201`, `:1316` | 30, 10 (an hour) and 25, only as the road brings them | bound |
| Wild meetings, wayside work, places | `world/wild/wild_encounters.gd:787`, `world/wayside/wayside_life.gd:554`, `world/wild/places/valley_places.gd:1099` | 4 to 25 each; work once a day a place | bound |
| Stage, dice | `scenes/valley/n/valley_family.gd:1420`, `:1334` | tips 14, once a day; stakes 100 a day | bound |
| Acts at the town's businesses | `data/themes/fantasy/towns/kinds/*.json` | 3 to 45, once a day each; every game one may repeat loses on the mean, a friend's luck counted | bound |
| Board errands, first steps, stories | `quests/valley_errands.gd:161`, `quests/orientation/orientation_line.gd:783`, `world/stories/valley_stories.gd:406` | once each | bound |
| Villains: bounty, ransom | `world/wild/villains/valley_villains.gd:433` | 100, 120, once a villain, after a fight | bound |
| Dungeons: hoard, boss, cleared | `scenes/valley/valley_causal_ripples.gd:643` | 40 to 120, 150, 100, once a place (40 when cleared again) | bound |
| The bench of justice | `scenes/valley/valley_court.gd:452` | half of a fine of 60 at most, or a pardon of 40, a case | bound |
| War: assault pay | `scenes/valley/valley_siege.gd:452` | 60 (x perks) an assault, one a day of siege | reported, lane U |
| Stall theft, the fence | `scenes/valley/valley_deeds.gd:652`, `scenes/valley/valley_law.gd:1188` | 20 a grab from a till that does not refill, the fence's heat; fines, cell | NL11 |
| The syndicate's job | `scenes/valley/valley_law.gd:1332` | 20 to 40 (+20 with perks), one a night | NL11 |
| Caravan raid | `scenes/valley/valley_road_travel.gd` `raid`, `scenes/valley/valley_caravan_parties.gd` | a wreck's hoard, 60 on his name | NL11 |
| The granary fire with grain bought before | `scenes/valley/valley_deeds.gd:683` | 20 measures the first day, 10 the next; fine 160 to 300 | NL9 NL11 |

Not searched: what one player gives another, and the older hub pages (ships, estates of the far realm) that the walked valley
does not open.
