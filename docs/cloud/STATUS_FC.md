# STATUS FC: the far city

| | |
|---|---|
| Branch | `claude/cloud-fc-plan` 7539a976e (on `claude/pc-country-ground` da4f449c8) |
| **Now true** | A new journey's country has a real town at about 1.7 km and a real city at about 3.4 km, a ring of roads through both. **QA's driver rode from home into the city by keys:** 3840 m, no unseen wall, not once held for ground, 0 script errors, 41 parties met |
| Done of the lead's six points | 1 (nowhere over 700 m from something to find: one world of 40 seeds asked so far), 2 (about 20 pieces of land with a middle size of 0.9 to 2 km2, before 43 with 0.17), 5 (planned while he makes his character; not yet seen by keys) |
| In work | far ground by distance; the 40 seeds; neighbour suites; the pad that follows the town's outline (3); the words for a world without a city (4) |
| Not begun | (d) life in the city, (e) the Chronicle's state there, (f) posts; the journey by keys with a save in the city |

**Green**
- `test_wide_country`, seeds 1 to 10, temperate, frozen and hot, Old Empire, Dark Age and Frontier: 180 of 180, on 85e3ffb62, **before** points 1 and 2 changed the plan. On 7539a976e so far: 6 worlds and the planted faults. The sweep is run again.
- `test_region_plan` and `test_region_lay` on 7539a976e: rc 0, goldens unmoved.
- `test_ways_ridden` set 5 (New Journey, seed 1), parts 1 to 3 of 8: no place a cart would stop at. Also on the plan before points 1 and 2; to be ridden again.

**Known, not mine:** a frozen world has 3 to 5 lands and the validator asks for 6. The near country breaks that rule too (seeds 1, 2, 3, 6). WORLDGEN's to judge; my test tells it and goes on.

## The ride (seed 1 as the menu gives it, branch at 55695db61, 24 December)
Belorgard 15:17 to Evebrook 01:25 the next day, 3840 m by road at 4.4 m/s, 864 s. One stop, 20 m from the stable, with nothing before him: the driver set him 12 m on. 17 places within 150 m of the road, one bare stretch over 250 m (300 m).
**Not proved by it:** frames (headless, four other programs on four cores: 1182 frames over 100 ms, the worst 476), how anything looks, whether the city was awake (he came at 01:25), the way back.

**For the lead:** the town at 1.7 km and the city can be ridden to. You offered the quiet PC for that: `claude/cloud-fc-plan` 7539a976e, New Journey, seed 1, `REALM_REGION=1`. Worth looking at first: the first sight of the city from its road, and the frames of its waking.
**WORLDGEN:** DESIGN.md section 6, and the lead's point 3. **PERF:** far ground is 8 m cells within 1024 m, 16 m within 2048 m, 32 m beyond, each page made anew as he comes nearer; not pushed yet.

## Log
- 2026-12-24 19:37 UTC: started.
- 20:09 UTC: toolchain (about 14 minutes); the plan holds town and city; design pushed.
- 20:41 UTC: the lead's points 1, 2 and 5 built; the city reached by keys.
