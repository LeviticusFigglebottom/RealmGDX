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

After is `claude/cloud-u-all` `5ed819da`, all six presets, all inside the bands:

| Preset | met/km | road | wayside | animals | Y encounters | kinds | evenness | longest empty m | frame ms mean / p95 | bands |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| old_empire | 29.2 | 16.3 | 5.1 | 6.3 | 1.4 | 29 | 0.86 | 223 | 11.4 / 33.7 | inside |
| dark_age | 32.3 | 18.1 | 5.8 | 6.8 | 1.4 | 29 | 0.83 | 223 | 11.8 / 29.7 | inside |
| free_cities | 28.9 | 14.8 | 5.6 | 7.0 | 1.4 | 30 | 0.86 | 223 | 11.9 / 30.6 | inside |
| frontier_colonies | 30.1 | 16.5 | 6.0 | 6.1 | 1.4 | 31 | 0.85 | 223 | 11.1 / 35.9 | inside |
| shattered_provinces | 35.0 | 21.9 | 5.2 | 6.6 | 1.3 | 23 | 0.77 | 223 | 11.6 / 36.0 | inside |
| daggerfall_classic | 32.7 | 20.1 | 4.6 | 6.5 | 1.5 | 23 | 0.79 | 231 | 12.3 / 36.5 | inside |

Results: 17/17 checks, 0 SCRIPT ERROR.

## Notes and limits

- **Repeat meetings:** the valley has only 1.2 km of road, so the laps meet the same abstract parties again. The
  counts measure density along the road, not how many different people you meet.
- **Caravans:** shattered_provinces and daggerfall_classic meet many Chronicle caravans (202 and 162 meetings). The
  Chronicle has more caravans in transit there, and each stands at its true place on a road that is ridden over and
  over. With a real region road this would be fewer, each met once.
- **The longest empty stretch** is 223 m in every preset. It is the same quiet stretch each time (the far ends of the
  quarry road and the switchback, which run past part 1's keep-outs), and it is inside the 250 m band.
- **Region off only:** the ride does not run with `REALM_REGION=1`. Parts 1-3 build region roads (part 1) or read only
  the valley's (parts 2, 3), and no part has driven a region road end to end. That is the next step for this harness:
  `ride(preset, km)` with the region on, along the region plan's roads.
