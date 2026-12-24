# The far city: how the open country grows (FC, 24 December 2026)

Tree: `claude/cloud-fc-plan` (base `claude/pc-country-ground` da4f449c8). Pictures: `plan_old_empire_1.png`, `plan_dark_age_5.png` (yellow ring = a place, thick line = highroad, red = dungeon).
**Step (a) below already runs.** All numbers are from a 4-core cloud box, headless, two or three programs at once: a scale, not a budget.

## 1. The country a new journey gets
- **Home and its hamlets as they were:** the 3 or 4 nearest places, now only those below a town, in home's own 2 km (by the size setting).
- **Always the nearest real town and the nearest real city**, by the Chronicle's own tier, at their true bearing. The nearer of the two stands at 1.2 to 1.8 km, the farther at 2.5 to 3.5 km; in a medium world about 1.7 and 3.35 km, 1.8 to 5.2 km by road. If the city is the nearer one (seen in Dark Age 4), it takes the near band: their order is kept.
- **A world without a town or a city** sends its greatest place in that part and the plan says so (`stats.far_stands_in`); its tier stays the true one, nothing is invented. That is common: of the 18 worlds I counted in three presets, 6 have no city. *Lead: the player's words for it are still to be written.*
- **Up to nine villages** of the Chronicle, at their bearings; their distance is laid between their neighbours', so the order by distance holds for them too. They stand at least 780 m apart (by `settlement.density`).
- **The square** is as small as holds town and city with 420 m behind them: 5.8 to 7.6 km. The rest is wild land with roads through it: 14 to 16 lands instead of 8, dungeons up to 32 instead of 12.
- **Several ways:** each gate's highroad runs on through the town or the city, or one through both when that is no great way round; the two never touch. Then (next commit) **a second way** by lanes and villages, town to city or city to home, so that home, town, city, home is a ring of some 10 km: at QA's 5.1 m/s 34 minutes in the saddle, with stops about an hour. In the city the evening has come: the night is spent there or at a village inn on the way.

## 2. What it costs, and how it is kept
| | near (2 km) | wide (5.8 to 7.3 km) | what I do about it |
|---|---|---|---|
| Plan | 0.6 s | 7 to 15 s (was 15 to 24 s) | same answer, asked cheaper: dungeon search 11.4 to 1.5 s, lands 5.4 to 3.5 s, roads sought toward their goal. Then kept on disk by the digest of its inputs, so only the first start pays |
| Design with its places | 3.6 s | 5.5 to 16.5 s | nearly all of it lays out towns and places. Next: which town costs what, and the same disk |
| Memory of plan and design | 47 MB | 59 MB | nothing |
| Far ground, a mesh a 512 m page | 24 pages, 0.4 million vertices | 168 to 224 pages, 2.8 to 3.7 million | **by distance:** 8 m cells near, 16 and 32 m far off, made finer long before a rider is there. PERF judges the distances |
| Near ground (blocks within 416 m, at most 9 fields) | as today | the same | nothing: it does not grow |
| Frames, video memory, a city's waking time | - | **not measured** | needs step (c) and the PC |

Never a smaller country, never a poorer near ground.

## 3. Road posts, bounds, far view
- **Road posts** list every place of this country: town and city are then real places one can ride to, and the trip from the post ends in them. Towns beyond the bounds stay lines on the post.
- **Bounds:** the mountains' foot, passes and the unseen wall hang on the plan's `half` and move out with it. No change to the kernel.
- **Far view:** the ring and its rim move out likewise. The dungeons' slots begin at x = 8192 m; the ring ends below 5.4 km, so they stay apart.
- **Map and compass:** the interface lane makes the map ready for 6.4 km. It needs **8 km** (the widest plan seen is 7.6). I write to them.

## 4. Journeys already begun
`TRVL.country_rev`: a save without it is of the near country (0), a new journey is of the wide one (1), and it keeps its number for life, also over a journey into another scene. What changed in the rules is one file laid over the old ones, `data/themes/fantasy/lands/wide_country.json`; the near country's rules are untouched. **The three goldens of `test_region_plan` have not moved** (76 of 76). The new file lies outside `data/world`, so the shipped caches stay valid.

## 5. Order of work
(a) plan: done, then the second way; (b) ground, gates and roads of town and city over many seeds, ridden by `test_ways_ridden`; (c) pager and far ground in time for a gallop; (d) people, market, watch, life; (e) the Chronicle's state: siege, fire, a new lord; (f) map, compass, posts; then the journey by keys, with a save in the city.

## 6. The rules, for WORLDGEN to judge
1. `far.bands_m`, `band_by_km`: the two bands and where in them, by `world.size`.
2. A pad of up to 100 m for a town, 125 m for a city, 140 m for a metropolis (`radius_max_by_tier`), eased out over 0.8 of its radius. In three worlds the houses reached 109 to 176 m, past the pad: is that right for you, or shall the pad follow the city's own outline?
3. A town or a city always finds ground: first within 260 m of its spot and by the usual slope; then wider and steeper; last, the most level there is. A village that finds none is left out and counted (`far_unplaced`).
4. The lands' count and the climate's ends grow with the length of a side (`auto_count` to 16, `ends_by_km` to 2.9).
