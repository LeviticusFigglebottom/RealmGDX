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

**One of your tests is red because of this, and I have not touched it:** `test_w_fix_luxury_live` L6 (8 of 9 pass). It buys luxuries in
Wilimere and sells them at home, seed 11; Wilimere now pays more for them than home does, so the route loses about 190 coppers a day
(nets -98, -236, -242). The upper bound holds; "the first day pays" does not, on that route. A trader now has to look for what pays:
from the first town at year 5 there is a run of 1.5 times or better in 19 or 20 of 20 seeds in every preset, in another good each time
(iron, fish, grain, timber most often; the median best run is about 4 times, where it was about 6). `test_w_fix_forge_live` F2 fails
too, but it fails the same way on `claude/one` without my work.

**Yours to decide:** how L6 should choose its good (the waystone's own prices would do), and whether a day's stall stock should follow the Chronicle's stock of the town now that it is seldom zero.
