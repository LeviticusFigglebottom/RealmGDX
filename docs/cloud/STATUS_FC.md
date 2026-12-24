# STATUS FC: the far city

| | |
|---|---|
| Branch | `claude/cloud-fc-plan` 9d19ca5fe (on `claude/pc-country-pt3` 8eddb64ec) |
| **True now** | A new journey has a real town and a real, far city on a ring of roads. By keys, mounted: along the road, in at the city's gate to its middle without a stop, saved there, loaded at the same spot in the same country with the same houses. 511 people, 39 of them out of doors at noon. An old journey keeps the near country |
| The lead's six points | 1 places by area: done. 2 fewer, larger lands that agree: done. 3 pad by outline: WORLDGEN's. 4 the words where there is no city: done, nine voices (U looks). 5 planned while he makes his character: done, the journey reads the plan in 96 ms (`test_country_ahead`); **what he sees when he comes too fast is not done**. 6 map: answered |
| The lead's look (16:20 ET) | woods back, shrine, mill, gallows, bending roads: done. Landmarks, closeness, square, suburb: WORLDGEN has taken them |
| (d) and (e) | N's since 17:25 ET, on this branch. Mine there: a siege's camp outside the far place's own walls, a city laid waste stands in ruins (`test_city_state`, 7 of 7) |
| (f) posts | a road that leaves the country names the place of the Chronicle it leads to (8 of 8 in two worlds); so a village left out is named |
| Open | the suburb's and the terraces' ground once WORLDGEN names its sha; landmarks' far form before the houses (waits for `landmark: true`); PERF's word on `_want_ahead` |

## Green and red, each with its sha
- `test_wide_journey` on 8084f1428's code: all green but the ride out of the gate (WJ6), where my driver had mounted beside a market stall and rode at it; mended, runs again. The other red row was a time measured on a loaded machine (the city's houses had not all grown 111 s after he came within reach): it is a printed figure now, and the rule has its own test, `test_houses_ahead`, **whose first run is not through**.
- `test_region_plan` on 9d19ca5fe: rc 0, the goldens unmoved. `test_far_words` 27 of 27.
- **Running now on 9d19ca5fe:** the full sweep (3 presets, 10 seeds, 3 climates), 40 seeds of places, PERF's `test_no_unseen_wall`, every way ridden, region and siege neighbours. The older plan of 85e3ffb62 had 180 of 180.
- `test_wild_country_places` is **red on this branch** (WC2, WC4): its seed 5 was chosen because three places lay on its first road; in the wide country that road has one. I look for a seed by the same rule, no row is loosened.
- `test_every_place_stands` on 428dc5ab4: rc 1 by two rows, the stable and a garden plot at home find no clear ground (seeds 7 and 55120011): WORLDGEN's finders, named by the lead at 16:32 ET.

## What it costs (4 cores, headless, shared)
Plan 6 to 12 s once, then 40 ms from disk or the save (about 200 KB with the journey). Engine memory after the build: 1369 MB near, 1416 MB wide. Far ground from the city: about 0.8 million vertices instead of 3.2. The lands' look map: 44 s before, about 22 now, same bytes; on 4 threads, and the load waits for it: **PERF, please measure it on the PC.** The city's 146 kinds of house part, 115 of them its own: 54 s for one grower on an empty disk (mean 0.47 s, worst 1.7 s). Along the roads 2.05 places a km within 90 m (near country 2.57); the longest stretch with nothing within 160 m is 703 m (near 916 m).

**Seen, not mine:** a ride of 3840 m took ten hours of the day, and the road post offers farther places in "1.0 h". Riding oneself costs much more of the day than the post. (lead, W)

## Log
- 19:37 UTC started. 20:09 plan holds town and city, design pushed. 20:41 the city reached by keys. 21:50 first sight, bending roads, words. 22:20 saved and loaded in the city. 22:40 PERF's fence merged, in at the gate without a stop.
