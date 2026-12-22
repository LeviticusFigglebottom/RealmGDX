# Cloud U part 6: the measured ride

`game/tests/ride/test_measured_ride.gd` (registered in the `full` profile of `tools/ci/run_godot_headless_ci.ps1`,
about 35 min on Linux). A headless rider starts a New Journey (seed 11) in each of the six presets and rides
Belorgard's six valley roads out and back. The roads are 1.2 km in all, so 20 km is about eight laps. The valley
clock is moved as a 6 m/s rider would spend the time: 06:00 to about 00:30, set every 100 m. The rider is
space-sampled at 2 m per physics frame.

**What counts as met:** a thing is met once per approach, inside 30 m, and counts again only after it has been
more than 60 m away. The sources are:
- road parties: RoadTraffic's groups and `roadlife.parties_near`
- life beside the road: `wayside.features_near`
- herds and flocks: `wayside.animals_near`, else WildlifeHerds, one per herd
- session Y's encounters: `WildEncounterLog`
- rumours, counted on the side

**Cost:** wall time per physics frame, headless. That is llvmpipe / NOT GPU-verified, so it only guards against
regressions and is not a GPU budget.

## Bands (VISION 2.1: a named mean with bounds)

| Band | Value | Why |
| --- | --- | --- |
| met per km (all sources) | 12..80 | below: the owner's empty road; above: a crowd, not a road |
| road parties per km | at least 6 | the arterial midday mean of part 1 is about 8 |
| life beside the road per km | at least 4 | part 2's mean is a scene every 90 m |
| herds or flocks per km | 1..25 | part 3's mean is a sighting every 300 m |
| distinct kinds met | at least 8 | |
| distinct road kinds | at least 6 | the base had 4: traveller, hunter, cart, pilgrim |
| Shannon evenness of kinds | at least 0.45 | one kind everywhere is monotony |
| longest stretch with nothing met | at most 250 m | quiet stretches are rests, never emptiness |
| frame p95, headless | at most 120 ms | regression guard |

**Planted faults (all caught):**
- band judge: an empty road, a flood, one kind, people but nothing beside the road, a zoo, the same two kinds of
  traveller, a long bare gap, a costly frame (RB1-RB7)
- live: a 2 km ride with every source switched off fails 8 bands (RF1)

## Before and after (20 km, seed 11)

Before is the base `80a2a866`, old_empire only:
- 17.5 met per km: road 10.9 (4 kinds), wayside 0, animals 5.1, Y encounters 1.4
- 8 kinds in all, longest empty stretch 241 m, frame mean 16.2 ms / p95 28.8 ms
- FAILS the bands: no life beside the road, and only 4 road kinds

After is `claude/cloud-u-all` on z-all `3da67a6a`, all six presets, all inside the bands:

| Preset | met/km | road | wayside | animals | Y encounters | kinds | evenness | longest empty m | frame ms mean / p95 | bands |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| old_empire | 30.0 | 16.2 | 5.1 | 7.1 | 1.4 | 30 | 0.85 | 223 | 11.4 / 34.5 | inside |
| dark_age | 32.6 | 18.8 | 5.8 | 6.4 | 1.5 | 30 | 0.83 | 223 | 12.2 / 26.8 | inside |
| free_cities | 28.6 | 14.6 | 5.6 | 7.0 | 1.4 | 30 | 0.85 | 218 | 12.3 / 27.3 | inside |
| frontier_colonies | 31.1 | 16.7 | 6.0 | 6.9 | 1.5 | 31 | 0.85 | 223 | 11.2 / 34.1 | inside |
| shattered_provinces | 35.6 | 22.1 | 5.2 | 7.0 | 1.3 | 23 | 0.77 | 223 | 11.9 / 30.2 | inside |
| daggerfall_classic | 32.6 | 19.9 | 4.6 | 6.6 | 1.4 | 23 | 0.80 | 223 | 12.4 / 34.6 | inside |

Results: 17/17 checks, 0 SCRIPT ERROR.

## Notes and limits

- **Repeat meetings:** the valley has only 1.2 km of road, so the laps meet the same abstract parties again. The
  counts measure density along the road, not how many different people you meet.
- **Caravans:** shattered_provinces and daggerfall_classic meet many Chronicle caravans (203 and 159 meetings),
  likely because those Chronicles have more caravans in transit (not checked). Each caravan stands at its true place
  on a road that is ridden over and over, so it is met on every lap. On a real region road it would be met once.
- **The longest empty stretch** is 218-223 m in every preset, so it is likely the same piece of road each time.
  Where it lies is not yet located: the harness does not log the place. It is inside the 250 m band, but only just,
  and it is the next thing to look at.
- **Region off only:** the ride does not run with `REALM_REGION=1`. Parts 1-3 build region roads (part 1) or read only
  the valley's (parts 2, 3), and no part has driven a region road end to end. That is the next step for this harness:
  `ride(preset, km)` with the region on, along the region plan's roads.
