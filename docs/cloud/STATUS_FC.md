# STATUS FC: the far city

| | |
|---|---|
| Branch | `claude/cloud-fc-plan` 9e4b77667 (on `claude/pc-country-pt3` 8eddb64ec) |
| **True now** | A new journey has a real town and a real, far city on a ring of roads. By keys, mounted: along the road, in at the city's gate to its middle without a stop, saved there, loaded at the same spot in the same country with the same houses. 511 people, 39 of them out of doors at noon. An old journey keeps the near country |
| The lead's six points | 1 places by area: done. 2 fewer, larger lands that agree: done. 3 pad by outline: WORLDGEN's. 4 the words where there is no city: done, nine voices (U looks). 5 planned while he makes his character: done, the journey reads the plan in 96 ms (`test_country_ahead`); come too fast, the loading card goes on moving while the plan is made (never still for more than 6 ms; 7 s before). 6 map: answered |
| The lead's look (16:20 ET) | woods back, shrine, mill, gallows, bending roads: done. Landmarks, closeness, square, suburb: WORLDGEN has taken them |
| (d) and (e) | N's since 17:25 ET, on this branch. Mine there: a siege's camp outside the far place's own walls, a city laid waste stands in ruins (`test_city_state`, 7 of 7) |
| (f) posts | a road that leaves the country names the place of the Chronicle it leads to (8 of 8 in two worlds); so a village left out is named |
| Open | the suburb's and the terraces' ground once WORLDGEN names its sha; landmarks' far form before the houses (waits for `landmark: true`); PERF's word on `_want_ahead` |

## Green and red, each with its sha
**On b0e385600 (the plan as it stands now):**
- `test_wide_country`: Old Empire, Dark Age, Frontier Colonies, seeds 1 to 10, temperate, frozen and hot, **360 of 360**, planted rows among them.
- `test_wide_places`: Old Empire, **seeds 1 to 40, all green**: nowhere farther than 700 m from something to find, like places far apart, the woods back from the city.
- `test_wild_country_places`: rc 0 on seed 3, chosen by the old rule (three places on its first road; the test counts them itself with `Y_COUNTRY_COUNT=1`). WC3 is skipped there: no place hidden by a rise near that road.
- `test_region_plan` (goldens unmoved), `test_region_lay`, `test_region_sites`, PERF's `test_no_unseen_wall`: rc 0.
- `test_region_pages`: **one row red**, Belorgard's shipped field cache is not found by its key. I believe it is the base's (I changed no file of that key; the lead bakes); being compared with the base now.
- Running: the journey once more, every way ridden (8 parts), then siege and region neighbours, then the whole way there and home by keys.
**Before it:** `test_wide_journey` on ec43fc66a, 9 of 9 (home, mounted along the road, in at the gate, the city awake, saved and loaded there, out again; an old journey keeps the near country; the 4 km between in steps). `test_houses_ahead` d48031ddd green. `test_roadside` 9d19ca5fe green. `test_far_words` 27 of 27.
**On 9e4b77667:** `test_country_ahead` 5 of 5, `test_wide_far` 5 of 5, `op_lint` 0 open (N's third find, thank you), `datalint` without R101, theme, voice, land, l10n and raw_rng lint ok. `save_audit` still names `tools/perf/long_ride.gd` (PERF's); `datalint` R108 (22) is the base's.
- `test_every_place_stands` on 428dc5ab4: rc 1 by the stable and a garden plot at home (WORLDGEN's finders, named by the lead at 16:32 ET).

## What it costs (4 cores, headless, shared)
Plan 6 to 12 s once, then 40 ms from disk or the save (about 200 KB with the journey). Engine memory after the build: 1369 MB near, 1416 MB wide. Far ground from the city: about 0.8 million vertices instead of 3.2. The lands' look map: 44 s before, about 22 now, same bytes; on 4 threads, and the load waits for it: **PERF, please measure it on the PC.** The city's 146 kinds of house part, 115 of them its own: 54 s for one grower on an empty disk (mean 0.47 s, worst 1.7 s). Along the roads 2.05 places a km within 90 m (near country 2.57); the longest stretch with nothing within 160 m is 703 m (near 916 m).

**Seen, not mine:** a ride of 3840 m took ten hours of the day, and the road post offers farther places in "1.0 h". Riding oneself costs much more of the day than the post. (lead, W)

## Log
- 19:37 UTC started. 20:09 plan holds town and city, design pushed. 20:41 the city reached by keys. 21:50 first sight, bending roads, words. 22:20 saved and loaded in the city. 22:40 PERF's fence merged, in at the gate without a stop. 23:40 the journey's test green, the first half of the sweep too. 00:50 the whole sweep and 40 seeds of places green on one sha.
