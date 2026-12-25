# Ten trading days between the near country's places (cloud W, 25 December)

The lead's order: the three country towns as markets, what each sells cheap and buys dear out of its own land, learned by asking, and a round
between them that feeds a man and his horse, but is not better than a good errand. Prices by the land are CT's (`NEAR_PLACES.md`); this is the
round on them. Played by `game/tests/w_travel/test_w_trading_days_live.gd`: New Journey as it stands, 225 copper in the purse. Headless; nothing here was
seen on a card.

## What it brings
| Country | Began | After ten days | Clear a day, after bed and board | Before the change | A trader who knows every price |
| --- | --- | --- | --- | --- | --- |
| seed 1 | 225 | 637 | **+41** | +21 | +40 |
| seed 2 | 225 | 431 | **+21** | +3 | +31 |
| seed 3 | 225 | 246 | **+2** | -20 | +2 |

The last column is the check for a way to get rich: he reads every town's prices without going there, and fills his purse's worth with whatever pays.
A good errand or an honest day at the forge brings 75. So the round is a living, no fortune, and seed 3's is a thin one: its iron town lies nine hours from
the grain town, and Belorgard pays little there.

## What was wrong, and what stands now
- **Who only read the road post, and took the first bed offered, lost money** (3 to 16 copper a day, seeds 1 and 2): it names what is worth carrying *from here*. The keepers' "What sells where" names what is worth
  *bringing*, and there lies the living: a place holds thirty pieces of what it lives by at half price, and four of anything else, one more a day.
- **A place sends for what its neighbours live by** (`LandWorth.wants`): such a good never costs under 1.35 of the usual there. Before, a grain town asked less for fish than the usual.
- **It goes by the cartload:** a good a place lives by, or sends for, moves its price half as far for each piece (`LandWorth.load_share`, `ValleyLand.market_for`), both ways alike,
  so to and fro on the spot still gains nothing. Fine things keep their steep steps.
- **He can learn it by asking:** one line more under "What sells where": "They send for iron, timber here and take it by the cartload".
- **A bed one can pay:** a rich inn had dropped its common bed, so in a village with that one inn a night cost 35 to 45. It keeps a loft with the grooms now (7 at usual prices).
- **The way takes the hours of the ground** (`w/reach/travel.md`, "One measure of time"): two or three legs a day, where it was eight.

## Said plainly
The horse is given by the harness, the evening is waited for by the wait's own rule, and he stands at doors and stalls rather than walking there. He trades by the
cards' buttons, travels by the post and sleeps by the inn's card. "What sells where" is read from the same function the keepers speak from; `test_town_near_places` asks it by keys.
The trader is no clever one: he looks one leg ahead, and lets a day pass with an empty cart when he knows of nothing.

## The purse each evening
"to sell" is what he still carries.

### The Old Empire, seed 1: Belorgard, Draunbrook (grain), Ithenholt (fish), Fenothas (timber, a city)

| Day | Evening in | What he did | Bed and board | Purse | The day | To sell |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Belorgard | Belorgard to Ithenholt, 8.1 to 11.6 h: 5 timber for 37, sold for 49; Ithenholt to Belorgard, 11.7 to 15.2 h: 12 meat & fish for 129, sold for 350 | 16 | 442 | +217 | 0 |
| 2 | Belorgard | Belorgard to Ithenholt, 8.1 to 11.6 h: 1 timber for 7, sold for 9; Ithenholt to Belorgard, 11.6 to 15.1 h: 7 meat & fish for 81, sold for 156 | 16 | 503 | +61 | 0 |
| 3 | Belorgard | Belorgard to Ithenholt, 8.0 to 12.5 h: 3 timber for 21, sold for 27; Ithenholt to Belorgard, 12.6 to 16.6 h: 7 meat & fish for 94, sold for 156 | 16 | 555 | +52 | 0 |
| 4 | Belorgard | Belorgard to Ithenholt, 8.0 to 12.1 h: 2 timber for 14, sold for 18; Ithenholt to Belorgard, 12.1 to 16.1 h: 5 meat & fish for 77, sold for 112 | 16 | 578 | +23 | 0 |
| 5 | Ithenholt | Belorgard to Fenothas, 8.1 to 10.6 h: 2 iron for 40, sold for 51; Fenothas to Ithenholt, 10.7 to 14.2 h: 6 timber for 36, sold for 51 | 19 | 585 | +7 | 0 |
| 6 | Draunbrook | Ithenholt to Belorgard, 8.0 to 11.5 h: 6 meat & fish for 97, sold for 141; Belorgard to Draunbrook, 11.6 to 15.1 h: 2 iron for 42, sold for 47 | 19 | 615 | +30 | 0 |
| 7 | Ithenholt | Draunbrook to Fenothas, 8.0 to 13.5 h: 11 grain for 74, sold for 50; Fenothas to Ithenholt, 13.6 to 17.1 h: 2 grain for 14, 5 timber for 31, sold for 63 | 19 | 590 | -25 | 0 |
| 8 | Belorgard | Ithenholt to Belorgard, 8.0 to 11.5 h: 6 meat & fish for 95, sold for 141; Belorgard to Fenothas, 11.6 to 14.6 h: 2 iron for 43, sold for 49; Fenothas to Belorgard, 14.6 to 17.1 h: empty | 16 | 626 | +36 | 0 |
| 9 | Belorgard | Belorgard to Ithenholt, 8.1 to 11.6 h: 3 timber for 21, sold for 26; Ithenholt to Belorgard, 11.6 to 15.1 h: 5 meat & fish for 83, sold for 112 | 16 | 644 | +18 | 0 |
| 10 | Fenothas | Belorgard to Draunbrook, 8.1 to 11.6 h: 1 timber for 7, 2 iron for 43, sold for 58; Draunbrook to Belorgard, 11.6 to 14.6 h: empty; Belorgard to Fenothas, 14.7 to 17.2 h: 1 iron for 22, 1 tools & weapons for 42, sold for 68 | 19 | 637 | -7 | 0 |

### Seed 2: Belorgard, Keluthas (timber), Yrorwick (fish), Draarwyn (grain)

| Day | Evening in | What he did | Bed and board | Purse | The day | To sell |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Yrorwick | Belorgard to Keluthas, 8.0 to 11.1 h: empty; Keluthas to Belorgard, 11.1 to 14.1 h: 4 iron for 142, sold for 236; Belorgard to Yrorwick, 14.1 to 17.1 h: empty | 29 | 290 | +65 | 0 |
| 2 | Draarwyn | Yrorwick to Belorgard, 8.0 to 11.0 h: 10 meat & fish for 89, 1 tools & weapons for 92, sold for 271; Belorgard to Keluthas, 11.1 to 14.1 h: 3 meat & fish for 54, sold for 69; Keluthas to Draarwyn, 14.2 to 16.2 h: 14 timber for 98, sold for 157 | 29 | 425 | +135 | 0 |
| 3 | Belorgard | Draarwyn to Keluthas, 8.0 to 10.6 h: 1 grain for 8, sold for 10; Keluthas to Belorgard, 10.6 to 14.2 h: 2 iron for 77, sold for 114 | 21 | 443 | +18 | 0 |
| 4 | Belorgard | Belorgard to Yrorwick, 8.0 to 11.1 h: empty; Yrorwick to Belorgard, 11.1 to 14.6 h: 9 meat & fish for 86, 1 tools & weapons for 95, sold for 257 | 21 | 498 | +55 | 0 |
| 5 | Yrorwick | Belorgard to Yrorwick, 8.0 to 11.1 h: empty; Yrorwick to Belorgard, 11.1 to 14.1 h: 5 meat & fish for 52, 1 iron for 61, sold for 135; Belorgard to Yrorwick, 14.1 to 17.1 h: empty | 29 | 491 | -7 | 0 |
| 6 | Belorgard | Yrorwick to Belorgard, 8.0 to 11.1 h: 5 meat & fish for 53, 1 tools & weapons for 94, 2 iron for 118, sold for 291; Belorgard to Yrorwick, 11.1 to 14.1 h: empty; Yrorwick to Belorgard, 14.1 to 17.1 h: 2 meat & fish for 23, sold for 26 | 21 | 499 | +8 | 0 |
| 7 | Belorgard | Belorgard to Yrorwick, 8.0 to 11.1 h: empty; met the watch; Yrorwick to Belorgard, 11.1 to 14.6 h: 2 meat & fish for 22, 1 tools & weapons for 98, 1 iron for 61, sold for 181 | 21 | 478 | -21 | 0 |
| 8 | Belorgard | Belorgard to Yrorwick, 8.0 to 11.0 h: empty; Yrorwick to Belorgard, 11.1 to 14.6 h: 3 meat & fish for 32, 1 iron for 62, sold for 99 | 21 | 462 | -16 | 0 |
| 9 | Belorgard | Belorgard to Yrorwick, 8.0 to 11.0 h: empty; Yrorwick to Belorgard, 11.1 to 14.6 h: 4 meat & fish for 44, 1 tools & weapons for 97, 1 iron for 63, sold for 215 | 21 | 452 | -10 | 0 |
| 10 | Belorgard | Belorgard to Yrorwick, 8.0 to 11.0 h: empty; Yrorwick to Belorgard, 11.1 to 14.1 h: 2 meat & fish for 22, 1 iron for 65, sold for 87 | 21 | 431 | -21 | 0 |

### Seed 3: Belorgard, Rosenfell (grain), Evilfell (timber), Draagard (iron)

| Day | Evening in | What he did | Bed and board | Purse | The day | To sell |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Evilfell | Belorgard to Rosenfell, 8.0 to 11.1 h: 5 timber for 39, sold for 49; Rosenfell to Evilfell, 11.1 to 15.6 h: 11 grain for 63, sold for 109 | 22 | 259 | +34 | 0 |
| 2 | Draagard | Evilfell to Belorgard, 8.0 to 12.5 h: empty; Belorgard to Draagard, 12.6 to 16.6 h: 3 timber for 24, sold for 30 | 26 | 239 | -20 | 0 |
| 3 | Rosenfell | Draagard to Rosenfell, 8.0 to 17.0 h: 8 iron for 107, sold for 154 | 22 | 264 | +25 | 0 |
| 4 | Rosenfell | Rosenfell to Evilfell, 8.0 to 12.1 h: 9 grain for 52, sold for 75; Evilfell to Rosenfell, 12.1 to 16.1 h: 13 timber for 77, sold for 112 | 22 | 300 | +36 | 0 |
| 5 | Belorgard | Rosenfell to Evilfell, 8.0 to 12.1 h: 4 grain for 24, sold for 29; Evilfell to Belorgard, 12.1 to 16.6 h: empty | 16 | 289 | -11 | 0 |
| 6 | Belorgard | Belorgard to Evilfell, 8.0 to 13.0 h: 1 stone for 13, 1 tools & weapons for 41, sold for 56; met a broken wagon; Evilfell to Belorgard, 13.1 to 17.1 h: empty | 16 | 285 | -4 | 0 |
| 7 | Belorgard | Belorgard to Evilfell, 8.0 to 12.0 h: empty; Evilfell to Belorgard, 12.1 to 16.1 h: empty | 16 | 269 | -16 | 0 |
| 8 | Evilfell | Belorgard to Rosenfell, 8.0 to 11.0 h: 5 timber for 38, sold for 46; Rosenfell to Evilfell, 11.1 to 15.1 h: 8 grain for 47, sold for 60 | 22 | 268 | -1 | 0 |
| 9 | Evilfell | Evilfell to Rosenfell, 8.0 to 12.6 h: 10 timber for 60, sold for 79; Rosenfell to Evilfell, 12.6 to 16.6 h: 1 grain for 6, sold for 7 | 22 | 266 | -2 | 0 |
| 10 | Draagard | Evilfell to Belorgard, 8.0 to 12.0 h: empty; Belorgard to Draagard, 12.1 to 16.1 h: 3 timber for 24, sold for 30 | 26 | 246 | -20 | 0 |
