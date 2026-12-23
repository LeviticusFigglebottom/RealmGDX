# To lane W: the price your stalls start from has changed (cloud PR, 2026-12-23)

**In short:** the Chronicle's prices no longer open pinned at four times their worth. None of your files is touched, and no W branch
touches `chronicle/`, so nothing of yours is undone. What moves is the number `valley_surfaces.gd` and `valley_land.gd` start from.

**What was wrong.** In New Journey's worlds (`economy.model = living`) about half of all (town, good) prices stood at the ceiling
(3.7 times the base or more) from year 2, in every preset, and about a fifth still at year 80.

**Cause, measured.** Hands at founding: 63 in a hundred on grain, 2.3 times what is eaten; iron made at 0.11 to 0.16 of its use.
Three things kept it so: smiths melted all iron into tools nobody lacked; caravans sold only over 45 days of stock while the living
sink wears iron, cloth and luxuries down towards 40; a mine at the ceiling price still looked a poor living, because the choice of
trade multiplied by the bare yield of ore (0.36). Tried on the old build and not the cause: opening stores (doubled: 0.54 stays 0.54
at year 2); the fair store (a flat 30 days: 0.41, a small part).

**The change** (`chronicle/src/worldgen.cpp`, `sys_economy.cpp`, `sys_people.cpp`, under `economy.model = living` only; classic goldens
byte-identical, none blessed):
- founding hands by use over yield, and no hamlet without a trade its size should have;
- smiths and makers of luxuries work to their town's want, and stop where the surplus sink begins;
- a caravan sells over a fair store (30 days for iron, cloth, luxuries, food) and brings up to a month's wares, not ten days';
- trades are weighed against the ordinary yield of that good;
- a preset's own rules act: war (smiths, miners), guilds (cloth, luxuries), wilderness (few crafts), cold (firewood),
  `monsters.pressure` (a share of the fields, less where the town is safe or walled).

**What you may notice.**
- Margins between towns are smaller where every town used to stand at the ceiling, and real where one town lacks a thing.
- Grain is still cheap in most first towns (about 0.26 of its base at year 5, seed 11). Your grain run starts from that price.
- `prices()` and `get_settlement_prices()` have the same shape as before.

**Yours to decide:** whether a day's stall stock should follow the Chronicle's stock of the town now that it is seldom zero.
