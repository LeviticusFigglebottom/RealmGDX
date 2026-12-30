# What the road post earns, over the peoples' starts (cloud W, 30 December)

**PR's find:** in Free Cities, seed 2, who does what the road post says earned 242, 188, 132, 96, 201 and 224 copper on six road days. The bound is 75 clear a day on the mean, a good errand.

## The cause
A place of the open country is priced by its land (`LandWorth`: 0.55 to 1.7 times the usual, what it lives by 0.6 at most). **The home town was not:** it showed the Chronicle's bare ratio, and that stands at its ceiling, four times the usual, for months.
Free Cities, seed 2, first morning: iron 4.00 and fine things 4.00 at home, fine things 0.58 in Draarwyn, an hour and a half off. One cart there and back: 3 luxury goods and 2 iron bought for 230, sold for 505.

**Why nobody saw it:** the ten trading days of 25 December were played on seeds 1 to 3 of The Old Empire only, and the search for loops (`test_w_no_money_loop`) has no open country in it.

## The rule now
A town is not much dearer for long than the way to the next place that has the thing. In `LandWorth.by_the_road`, one place for stalls, road post, map and keepers:
- top = 1.35 x what the cheapest land of the country asks for the good (a stall pays three quarters, so at 1.35 a load from there earns nothing);
- over the top the Chronicle keeps the fourth root of its say, so a shortage is still seen and still pays, but not fourfold;
- bread and stone are left alone: a town in want of them pays its price for the first measures only already, and hunger must be seen;
- a siege, a law, a quarrel, a dragon come on top as before. A far town and a journey without the open country keep the Chronicle's price.

Numbers: `near_over`, `near_history`, `near_not` in `data/world/settlement_rules.json` `land_worth`. Nothing is saved; an old save shows the new prices at the next look.

## Measured
`game/tests/w_travel/probe_w_road_post.gd`: New Journey's own worlds, ten days, 225 copper in the purse, a horse, 19 a day for bed and board taken off, by the game's own words, prices and trades. No valley, no meeting on the road, no walking to the stalls, so it is the kinder side.
**post** does what the card says and no more (PR's trader). **all** knows every price of every town: nobody can play that, it is the ceiling.

Clear a day on the mean of ten, copper (seeds 1, 2, 3; then 4, 5, 6, which the numbers were not tuned on):

| World | post, before | **post, now** | seeds 4 to 6 | all, before | all, now | seeds 4 to 6 |
| --- | --- | --- | --- | --- | --- | --- |
| The Old Empire | 24, 82, 28 | **-3, 53, 8** | 15, 33, 15 | 54, 115, 65 | 27, 62, 30 | 54, 57, 35 |
| Free Cities | 42, 84, 31 | **20, 21, 29** | 5, 20, 10 | 95, 106, 46 | 72, 31, 46 | 46, 50, 63 |
| Dark Age | 6, 35, 47 | **7, 27, 46** | 25, 11, 35 | 39, 32, 67 | 21, 37, 69 | 46, 28, 51 |
| Frontier Colonies | 35, 37, 38 | **5, 33, 5** | 8, 17, 22 | 62, 39, 43 | 34, 42, 30 | 35, 34, 31 |
| Shattered Provinces | 99, 30, 67 | **58, 19, 34** | 24, 50, 44 | 134, 84, 96 | 89, 65, 57 | 77, 63, 30 |
| The Wide Country | 37, 47, 125 | **38, 34, 39** | 11, 6, 30 | 71, 103, 168 | 66, 50, 87 | 50, 48, 111 |

Over 75: post 4 of 18 before, 0 of 36 now (highest 58, lowest -3); all 8 of 18 before, 4 of 36 now (highest 111). Best single day of the post: 329 before, 181 now.

**Played by keys**, New Journey to the tenth evening, a trader who reads the posts and asks the keepers, beds and suppers paid (`test_w_trading_days_live`):

| World | Clear a day | |
| --- | --- | --- |
| Free Cities, seed 2 | **+15** | its first day alone brought +289 before the cure |
| The Old Empire, seed 1 | **+23** | was +59 on 25 December |
| The Old Empire, seed 3 | **+27** | was +45 |
| Shattered Provinces, seed 1 | **+55** | |
| The Wide Country, seed 3 | **+28** | before the cure the highest of the post's table |

So trade is a thinner living than it was: a part of the +59 and +45 was the home's ceiling. It feeds him and his horse everywhere he was played. If the lead wants it fatter, `near_over` is the number (1.6 instead of 1.35: post 66 at most on the first 18 worlds, all 100).

## Found on the way
- **The post sent him with a load to a town under siege.** The Wide Country, seed 3: "Worth carrying there: timber, 17 coppers there", and Seloric's market was shut, its stalls refused him, day after day. The post says now "Word from there: the town is under siege. Do not count on its market.", names no load, and the keepers' "What sells where" leaves such a town out. (`test_w_road_post_pays` RP3, planted.)
- The news and the keepers' "it wants iron" were reckoned on the bare ratio, so "3.9 times its fair price" could stand beside a price that was not. They ask the board now.
- For X and N, known from QA: a country inn has two keys at one door, half a step apart, and either card lets a bed.

## Held by
| Test | What |
| --- | --- |
| `test_w_road_post_pays` | the six peoples' starts on the seeds their cards offer; the old home planted is over the bound again; the siege |
| `test_land_worth` LW6 | the rule, pure; planted |
| `test_w_trading_days_live` | by keys; new: `preset=free_cities` |

## Left as it is
- A single day may still bring more than 75, above all the long carts' day (every fifth, told of beforehand). The bound is on the mean.
- Meat and fish at four times the usual on the first morning (PR, for W and N) was the same cause: on The Old Empire's seed 1 meat and fish stood at 4.00 and stand under 1.4 now. What a first day at the mill race brings since was not played again.
