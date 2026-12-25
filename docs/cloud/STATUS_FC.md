# STATUS FC: the far city

| | |
|---|---|
| Branch | `claude/cloud-fc-plan` **a835b9df9** = `claude/cloud-z-batch8` 1c814e3ba + three tests of mine. No C++ or game code beyond the batch |
| **True now** | Asked for with `REALM_COUNTRY=wide`, a new journey has a real town and a real, far city on a ring of roads. By keys, mounted: 3.8 km there, in at the gate, the city awake (557 people, 52 out of doors), saved and loaded in it, 3.8 km home. New journeys get the near country until the lead has ridden the wide one on a real card |
| The lead's six points | done: places by area, larger lands that agree, the words where there is no city (nine voices, U looks), the plan while he makes his character with a card that goes on moving, the map answered. The pad by outline is WORLDGEN's |
| The lead's look (16:20 ET) | woods back, shrine, mill, gallows, bending roads: done. Landmarks, closeness, square, suburb: WORLDGEN has taken them |
| (d) and (e) | N's, ready and in the batch. Mine there: the siege's camp, the ruins (`test_city_state`) |
| (f) posts | a road that leaves the country names the place of the Chronicle it leads to |
| **Waits for others** | the ride on the PC (lead); WORLDGEN's sha with `landmark: true`, wall, suburb and terraces: then I plan the landmarks' far form before the houses and drop `radius_max_by_tier` |

## Green and red, each with its sha
- **a835b9df9 (batch 8):** `test_wide_journey` 9 of 9; `test_wild_country_places` every row, by itself on the machine; `test_arrival_view` 10 of 10 in the near country; `test_every_script_loads`: only two of QA's old drivers fail, which lie uncommitted in my tree. (The first three ran on 9dbbf8470 or with the same files uncommitted.)
- **1c389dd06 (batch 7):** `test_wide_journey -- whole=1`, the whole way there and home by keys, green; `test_region_plan`, `test_wide_country` (12 worlds), `test_wide_places` (4), `test_houses_ahead`, `test_country_ahead`, `test_far_words`, `test_region_far`, `test_city_state`, ways ridden parts 1, 6 and 8 of 8: rc 0. Red: `test_region_safety` R1, the loading card's clock on a shared machine (known, not mine); `test_poi_setpieces`, a clue's words and some set-piece columns floating by 0.5 m: **the same two kinds of row are red on 8eddb64ec, before the wide country** (nobody has taken them yet).
- **b0e385600 (the plan as it stands):** `test_wide_country` **360 of 360** (Old Empire, Dark Age, Frontier Colonies, seeds 1 to 10, temperate, frozen, hot); `test_wide_places` **seeds 1 to 40**; ways ridden parts 2, 3, 4, 5, 7; the three siege journeys, `test_region_lay`, `_sites`, `_places`, `test_no_unseen_wall`, `test_biome_looks`: rc 0. `test_region_pages` one row red, Belorgard's shipped field cache not found by its key: I changed no file of that key, but my comparison with the base did not get through.
- `op_lint`, `datalint` R101, theme, voice, land, l10n, raw_rng: ok on 9e4b77667, not run since the join.
- **Not measured by me:** anything on a real card: frames, the first load, how the city looks.

## What it costs (4 cores, headless, shared)
Plan 6 to 12 s once, then 40 ms from disk or the save (about 200 KB with the journey). Engine memory after the build: 1369 MB near, 1416 MB wide. Far ground from the city: about 0.8 million vertices instead of 3.2. The lands' look map: 44 s before, about 22 now, same bytes; on 4 threads, and the load waits for it: **PERF, please measure it on the PC.** The city's 146 kinds of house part, 115 of them its own: 54 s for one grower on an empty disk (mean 0.47 s, worst 1.7 s). Along the roads 2.05 places a km within 90 m (near country 2.57); the longest stretch with nothing within 160 m is 703 m (near 916 m).

**Seen, not mine:** a ride of 3840 m took ten hours of the day, and the road post offers farther places in "1.0 h". Riding oneself costs much more of the day than the post. (lead, W)

## Log
- 25 December: `claude/cloud-fc-hours` (WIP, on batch 9 c233796f3 + N's cc4cfb92e): set pieces 136 of 136; both countries kept, and a fault found and cured (a near journey opened inside a wide one kept the wide one's wild places); the city by the hour cured, its suites are running.
- 25 December, 07:08 UTC: new session started; base `claude/cloud-z-batch9`; next: set-piece rows, near and wide saves, the city by the hour.
- 19:37 UTC started. 20:09 plan holds town and city, design pushed. 20:41 the city reached by keys. 21:50 first sight, bending roads, words. 22:20 saved and loaded in the city. 22:40 PERF's fence merged, in at the gate without a stop. 23:40 the journey's test green, the first half of the sweep too. 00:50 the whole sweep and 40 seeds of places green on one sha. 25 December, 03:10 the way there and home by keys; joined with batches 7 and 8; 05:50 all of it green there.
