# STATUS FC: the far city

| | |
|---|---|
| Branch | `claude/cloud-fc-plan` 8b2e028cf (on `claude/pc-country-ground` da4f449c8; f78f54926 is merged next) |
| **True now** | A new journey has a real town and a real, far city on a ring of roads, and a rider reaches the city by keys. On 9af87e9da it had 507 people, 35 of them out of doors at noon |
| The lead's six points | 1 places by area: done, see below. 2 fewer, larger lands that agree: done. 3 pad by outline: WORLDGEN's; I ask for relief instead of level ground. 4 the words where there is no city: done, on the post and in the inn, by who rules (nine voices): **U, please read `world.far.*` in `dialogue/world.json` and `great_*` in `road_travel_live.json`**. 5 planned while he makes his character: built; not shown to work by a test yet. 6 map: answered |
| The lead's look (16:20 ET) | first sight: woods stand back from wall and road, shrine, mill and gallows on the way in: done. Roads bend: done (longest straight 671 m before, 226 to 302 m now in 8 worlds). Landmarks, closeness, square: asked of WORLDGEN (INBOX_WORLDGEN) |
| In work | the journey by keys with a save in the city: **not green yet** (below) |
| Not begun | (e) a siege, a fire, a new lord in the city; the merge onto f78f54926 |

## Green and red, each with its sha
- `test_wide_country` on 8b2e028cf's plan: 8 worlds, and the 8 planted rows. **The full sweep (6 presets, 10 seeds, 3 climates) has not run on this plan**; the older plan of 85e3ffb62 had 180 of 180.
- `test_wide_places` on 8b2e028cf: 3 worlds green. On 428dc5ab4 the first 30 seeds of Old Empire had a few at 709 to 731 m instead of 700; mended since (a place of the next land may stand where a wide land has no kind left). **40 seeds on the new code: still to run.**
- `test_wide_far` 5 of 5, `test_far_words` 26 of 26.
- Neighbours on 428dc5ab4: region_far, region_safety, region_lands (400 worlds), land_of, journey_experiences: rc 0. On 7539a976e: region_plan (goldens unmoved), region_lay, region_places, region_sites, wild_country_nests, wild_country_data: rc 0.
- **Not run to an end:** `test_country_holds`, `test_wild_country_places` (killed for memory, by my own load), `test_every_place_stands` (over 20 minutes). They run again.
- `test_wide_journey` on 9af87e9da: the road's ground came all 4332 m; through the gate by keys; the city awake; an old journey keeps the near country. Red: he was on foot (my driver took no horse from the stable), something stopped him 35 m short of the square, and the save and load were hidden behind a page my driver had opened. The driver is mended; it runs again.

## What it costs (4 cores, headless, shared)
Plan 6 to 12 s once, then 40 ms from disk or the save (about 200 KB with the journey). Engine memory after the build: 1369 MB near, 1416 MB wide. Far ground from the city: about 0.8 million vertices instead of 3.2. The lands' look map: 44 s before, about 22 now, same bytes; on 4 threads, and the load waits for it: **PERF, please measure it on the PC.**

**Seen, not mine:** a ride of 3840 m took ten hours of the day, and the road post offers farther places in "1.0 h". Riding oneself costs much more of the day than the post. (lead, W)

## Log
- 19:37 UTC started. 20:09 plan holds town and city, design pushed. 20:41 the city reached by keys. 21:50 first sight, bending roads, words.
