# One price, one writer (cloud W, 29 December)

PERF compared saves of old and new code over four days: grain at 3161 where 3593 was due, meat 4286 for 4512. The season came off twice.

**The cause.** Three hands wrote the home market's `price_mult_bp`, and each read it back to learn "the board's price":
`RealmCollectors.apply_market` (the refugees' mouths), `ValleyLordWorks._apply_prices` (a decree's tax; PERF had not named it) and `ValleyLand._apply_market` (the season, then the player's own trade). Whoever came after another took his number for the board's and laid his own on it again. Without refugees and without a decree the prices were right.

**The rule now.** `ValleySurfaces.settle_prices` alone writes. It starts from the board every time and asks everybody else:

| Step | Who says it | Kept |
| --- | --- | --- |
| the board | `ValleySession._sync_market_prices_from_chronicle`: the Chronicle under the law, a siege, quarrels, stories, a guild master, a dragon; it ends in `set_board` | `board_bp`, saved as `ECON.market.board_bp` |
| a cause while it lasts | `price_terms`: `refugees` (`RealmCollectors.food_term`), `decree` (`ValleyLordWorks.decree_term`) | with its owner |
| the season, then the glut of his own trade | `own_trade` (`ValleyLand.season_and_glut`) | with its owner |

- Asked as often as one likes, in any order, the price is the same.
- **A new cause that comes and goes** gets a line in `price_terms`. One that is known at the price sync goes there, before `set_board`. Nobody else writes `price_mult_bp`.
- Whoever sets a price by hand (`set_price_mult`, a test) sets the board: a number `settle_prices` did not write is taken for one.
- `mean_bp(good, without)` and `price_bp(good, without)` answer what a price would be without one cause; the tax notice's "was" reads it.
- **Old saves** hold no `board_bp`. At the first settling the Chronicle is asked for the board (`ask_board`), the stalls' stock stays as it is.
- **The country's markets** always had one writer, `SettlementServices.open_market`. One caller forgot to bring the season (`ValleyLand._town_board_bp`, the orders of a country town): looking at the orders there took the season off that town's stalls until the next look at the stall. It brings it now.

**The test:** `game/tests/w_travel/test_w_one_price.gd`, a year of days, all eight goods, every hand twice a day in a turning order; the old hand planted is caught.
