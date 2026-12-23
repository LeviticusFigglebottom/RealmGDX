# DG centuries: a player's place over 100 to 300 years

**Work in progress.** Branch `claude/cloud-dg-centuries`, base `claude/cloud-dg-next5`. Linux headless; only `chronicle/`.
No rule of the place has been changed yet; the tool below is written, the measuring has only begun.

## The tool
`make places_centuries_test`, then in `chronicle/`:
`./build/linux/places_centuries_test --survey PRESET SEED YEARS SCENE HOMES FOOD FENCE`
One line a decade: the place, the world with it / the same seed without it, the neighbour towns, seconds a year.
Scenes: `stay` (the founder plays on), `gone` (leaves after ten years), `killed` (dies after twenty), `heir` (hands on every thirty).
Politics and economy are `living`, as New Journey sets them. It checks for dangling ids once a year.

## Read in the code, not yet measured
- A place's safety has two owners: `place_day` (a tenth a day toward its own target) and `caravan_hazards` (4 % of what is
  missing from 0.6, every ten days, while a player is in the world). The first is much the stronger. To settle: leave places out of the second.
- `lair_raid` finds its town by the map's `nearest`, made with the world, so a den cannot raid a place that way; the den reaches the
  place only as the danger `maybe_raided` reads. To confirm with numbers.
- An empty place grows no food and its store rots, so it may never fill again by itself.
- A realm that loses all else may keep its court in a hamlet, even an empty one.

## Next, in order
1. Survey: 6 presets, several seeds, 100 to 300 years, all scenes; name the flaws.
2. Mend them (safety first), keep SIM_CONTRACT 20.19 true.
3. `tests/places_centuries.sh` with `--plant` faults, about a minute; wire into `run_m1.sh` after `places`.
4. `make lint`, `places.sh`, `goldens.sh`, and `goldens_long.sh` once (files outside `places.cpp` are touched).
5. Results as tables here.

## Traps
- Never bless goldens. A world without a place must stay bit for bit the same.
- `World::person`, `settlement` and `faction` references die when their table grows.
- 4 cores are shared: 2 jobs at most.
