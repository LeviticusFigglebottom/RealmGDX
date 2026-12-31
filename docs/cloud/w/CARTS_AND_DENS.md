# Carts lost near dens: what is true, and what he can do (cloud W, 31 December)

The lead's order, from PR's `BANDS_WITH_A_PLAYER.md`: he should be able to see it and do something. Measured first, so that nobody in
the game says what is not so.

**Measured:** three presets, seeds 1 to 6, two years of history, then he joins a town with a den of its own, 93 towns in all; twin years
from the same save, once with the den left, once emptied by his own deed on day 20. Per town and year:

| | Old Empire | Dark Age | Frontier Colonies |
| --- | ---: | ---: | ---: |
| Dens within 4 km of the town | 5.5 | 13 | 12 |
| **As it was:** carts held up by beasts, den left / emptied | 9.2 / **10.6** | 23.9 / **24.4** | 16.8 / **17.0** |
| carts lost to beasts, left / emptied | 0.77 / 0.77 | 1.50 / 1.50 | 1.14 / 1.09 |
| **Now:** held up, left / emptied | 10.9 / **0.05** | 22.0 / **6.2** | 16.5 / **3.8** |
| lost, left / emptied | 0.68 / **0** | 1.31 / **0.56** | 1.37 / **0.26** |
| bread, emptied against left, now | the same | 4 % cheaper | 4 % cheaper |

- **The fault:** to empty the town's den changed nothing on its roads. The rule took the strongest of ALL dens within 4 km, and there are
  a dozen. Whoever cleared one had done nothing for the carts.
- **The cure** (`chronicle/src/sys_economy.cpp road_danger`): beasts on a road are those of the den of the town it is near. That den now
  weighs whole and not half, which keeps the rate about where the lead left it (table: "left", before and now).
- **What is not so:** that bread becomes cheap. It is four in a hundred over a year, nothing in the first month. So nobody promises it.
- **What a player meets in his first thirty days:** one cart held up in every second or third town with a den; one lost in every tenth.

**`chronicle/` changed: the DLLs want a rebuild.** Goldens 6 of 6 unchanged (the hazards run only while a player is joined).
`lairs_test` [7] is new, with a planted fault (another town's den emptied: 44 carts held up, 44 after; the right one: 0).
**Not run:** the 300-year bands with a player on this rule.
