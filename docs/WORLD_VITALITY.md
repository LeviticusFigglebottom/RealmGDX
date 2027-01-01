# World vitality (Stage 3, 2026-12-21)

Runs of `tools/world_vitality/world_vitality.py` on `chronicle_cli` built from `claude/duet-stage3` (Linux), 6 presets x 10 seeds x 300 years, each with small causes at year 5 (two in runs A to C; runs D to H add a player's first year of deeds and a ruler's war). Bands and what they mean: `docs/VISION.md` section 4.

| Run | Knobs | Presets within every band |
| --- | --- | ---: |
| A. Before Stage 3: what New Journey made | `world.generator = classic`, `politics.model = auto` | 0 of 6 |
| B. The v2 map | `world.generator = v2` | 1 of 6 before the stores; **3 of 6** with the living stores (old_empire, free_cities, daggerfall_classic) |
| C. Living politics, the economy as it was | `world.generator = classic`, `politics.model = living` | 6 of 6 (before the markets band) |
| D. What New Journey made after C21 | `world.generator = classic`, `politics.model = living`, `economy.model = living` | 6 of 6 (markets band included) |
| E. Before C23 (C22) | the same; burnt towns rebuild by hand; a ruler's war held to the extremes bands | 6 of 6, with the Rise and fall table |
| F. C23, cloud R: the roads up | the same; a small realm's roads up and their loops back (leagues, momentum, able rulers, claims and unions by marriage, hired swords, breakaways); the per-realm rise measure | **6 of 6**; a rise in 2-10 of 10 runs by preset (target met in 2 of 6) |
| G. cloud R, plots alone (before the roads up): plots against a ruler | the same, with the claimant probe (a lord backs a claimant at year 5, SIM_CONTRACT §20.12) held to the extremes bands | **6 of 6** |
| H. What New Journey made before cloud Z (cloud R, F and G together) | the roads up and plots against a ruler, with the claimant probe | **6 of 6**; rise target met in 2 of 6 (run H) |
| I. **The v2 map with living politics and economy** (cloud V, before R merged) | `world.generator = v2`, `politics.model = living`, `economy.model = living` | 3 of 6 before; **6 of 6** after |
| Z. The merged tree (cloud Z, `claude/cloud-z-all`) | R + V + P + X + Y + W + N + T merged, living politics and economy, with a feared realm's peace (`160c803b`); classic and v2 | classic **5 of 6**, v2 **5 of 6** (see run Z) |
| AA. **Now: cloud PR** | the ceiling as a band; presets that differ in what they lack; a feared crown nobody joins | classic **5 of 6** (free_cities, one probe, 0.064 against 0.060), held-out seeds 11-20 **6 of 6** (see run AA) |
| U. The history with coups, sieges that are events, free cities that plot (cloud U, `claude/cloud-u-ready`, 2026-12-23) | `world.generator = v2`, `politics.model = living`, `economy.model = living` | **6 of 6** (run U at the end) |
| UA. The same on `cloud-z-next5` (cloud PR's presets, feasts and feared crowns; `claude/cloud-u-next`) | the same | **5 of 6**: shattered_provinces misses one probe of the small causes (the fire's shift of effective realms, over two standard errors). On seeds 11-20 that probe is inside and another misses (the player's shift of the top share); PR's history without U misses none there. No band of the long run is missed |
| UB. UA's one miss counted on more seeds (cloud PR, 2026-12-24, `claude/cloud-pr-six`) | shattered_provinces, year 100, seeds 1 to 100, the three small causes | **Noise.** The fire's shift of effective realms is +2.03 standard errors on seeds 1 to 10 (limit 2.0) and +0.74 on all hundred; paired by seed t = 0.89. Of the ten blocks of ten seeds only the first misses anything. The player's shift of the top share, missed by UA on seeds 11 to 20, is +1.24 on all hundred (paired t = 1.28). Nine such figures are tested in each preset, so one chance miss in six presets is what to expect. No rule changed |
| UC. The whole lane PR with U, W and WE on one tree (cloud PR, 2026-12-24, `claude/cloud-pr-six` 7bec67662) | all six, seeds 1 to 10, 300 years, living politics and economy, all probes | **6 of 6 within every band.** Effective realms at year 100 / 300 (median): old_empire 1.37 / 4.22 (counted from year 200, its premise), dark_age 2.52 / 2.78, frontier_colonies 3.84 / 4.02, free_cities 2.73 / 3.12, shattered_provinces 5.36 / 5.22, daggerfall_classic 4.80 / 5.47. A small realm rose in 5, 4, 3, 7, 1 and 0 runs of 10. `world_events.py`, 60 histories: longest famine 4.1 years; plots in a hundred years 0, 2, 1, 1, 11, 112 (median); no plot within them in 6 of 10 seeds of old_empire; coups by year 300 20, 0, 0, 0, 3, 27 |
| UD. The history keeps to the world's own rule, and a ruler feeds a hungry town (cloud PR, 2026-12-24, `claude/cloud-pr-true`; SIM_CONTRACT 20.20, 20.21) | all six, seeds 1 to 10, 300 years, living politics and economy, all probes | **5 of 6 within every band.** The greatest realm's share at year 100 / 300 (median): dark_age 0.40 / 0.40, frontier_colonies 0.18 / 0.18, free_cities 0.29 / 0.29, shattered_provinces 0.10 / 0.10 with 14 realms, daggerfall_classic 0.23 / 0.28, old_empire 0.84 / 0.31. A small realm rose (marks by the world's rule) in 9, 7, 10, 10, 2 and 5 runs of 10. Towns captured in 300 years: 56, 23, 22, 94, 1,604, 424; the bounded small worlds move less than before (UC: 88, 43, 41, 286) and more than with the rule alone (32, 10, 14, 54). **daggerfall_classic misses two:** the fire's shift of the top share is chance (seeds 61 to 160: -0.04 standard errors, effective realms +0.42); **prices at the ceiling in the opening years are open:** over 0.40 in seeds 7 and 9, on 60 seeds in 8, before this change in 6 of the same 60. A journey there begins at year 100, where the share is about 0.06. Longest famine 3.4 years. Plots within a hundred years are rare in frontier_colonies (1 seed of 10): its colonies are small |
| UE. In one vast realm a lord plots for a wrong of his own (cloud PR, 2026-12-25, `claude/cloud-pr-plots`; SIM_CONTRACT 20.22) | all six, seeds 1 to 10, 300 years, living politics and economy, all probes | **5 of 6 within every band.** Only old_empire changed. A plot against a newcomer's ruler that lasts two weeks: 11 worlds of 60, before 3 (seeds 1 to 240: 39, before 13). Its greatest realm's share at year 100 / 300 (median) 0.85 / 0.29, before 0.84 / 0.31; effective realms 1.37 / 5.38, before 1.41 / 4.88; in 300 years 620 wars (656), 395 towns captured (423), 120 successions (117), 96 plots revealed (102): the plots come earlier, not more often in all. A small realm rose in 3 runs of 10, before 5. The other five are byte for byte what they were (20 seeds, 300 years; daggerfall_classic also with every probe to year 100). **daggerfall_classic** misses three, the same without this change: the fire's and the player's shift of the top share, and prices at the ceiling in the opening years (seeds 7 and 9, see UD) |
| UF. Younger lords and weddings, hungry towns rise, and whoever spoke for them is tried (cloud PR, 2027-01-01, `claude/cloud-pr-trial` 441f72457d; SIM_CONTRACT 20.23 to 20.30) | all six, seeds 1 to 10, 300 years, living politics and economy, all probes | **6 of 6 within every band.** The greatest realm's share at year 100 / 300 (median): dark_age 0.40 / 0.40, frontier_colonies 0.18 / 0.18, free_cities 0.29 / 0.29, shattered_provinces 0.10 / 0.10 with 14 realms, daggerfall_classic 0.30 / 0.31, old_empire 0.86 / 0.34. A small realm rose in 7, 7, 10, 9, 5 and 3 runs of 10. Towns captured in 300 years (median): 58, 25, 20.5, 93, 1,537.5, 360.5. **daggerfall_classic** is within its bands by the luck of these ten: on seeds 1 to 60 prices at the ceiling are over 0.40 in the opening years in 7 (UD: 8, and 6 before it), six of them in year 2 only. Still open, and far from play: a journey there begins at year 100, where the median is 0.05 |

Regenerate:

```
make -C chronicle build/linux/chronicle_cli
python3 tools/world_vitality/world_vitality.py --set politics.model=living --set economy.model=living --out /tmp/now.md
python3 tools/world_vitality/world_vitality.py --set politics.model=living --set economy.model=living --no-probes --out /tmp/rise_fall.md   # Rise and fall only, faster
python3 tools/world_vitality/world_vitality.py --set politics.model=living --out /tmp/living.md
python3 tools/world_vitality/world_vitality.py --set world.generator=classic --out /tmp/classic.md
python3 tools/world_vitality/world_vitality.py --set world.generator=v2 --out /tmp/v2.md
python3 tools/world_vitality/world_vitality.py --set world.generator=v2 --set politics.model=living --set economy.model=living --out /tmp/v2_living.md   # run I
```


## AA. The price ceiling, presets that differ, and a feared crown nobody joins (cloud PR, 2026-12-23)

Before (tree `cb5c70ed0`, the same tool without the ceiling): 5 of 6; frontier_colonies missed effective realms at year 200
(seeds 6 and 10: 1.44 and 1.35). About half of all prices stood at the ceiling in years 2 to 10 in every preset, which no band saw.

Now, classic map, living politics and economy, seeds 1 to 10, every probe: **5 of 6**. free_cities misses one band by a little:
the small fire moves the top realm's share at year 100 by 0.064 against a limit of 0.060. On 79 seeds that shift is
+0.020 (standard error 0.010), without the first ten +0.014 (0.011); the band is left as it is and the miss stands. **Seeds 11 to
20, not used for tuning, base runs only: 6 of 6.**

What changed in `chronicle/`, under the living models only (classic and auto goldens byte-identical, none blessed):

- *Prices* (`worldgen.cpp`, `sys_economy.cpp`, `sys_people.cpp`): founding hands by use over yield; no hamlet without a trade its size
  should have; smiths and luxury makers work to the want; caravans sell over a fair store and bring up to a month's wares; trades weighed
  against ordinary land; woods and fields that last a town's growth. Not the cause, tried on the old build: opening stores doubled
  (0.54 stays 0.54 at year 2), a flat 30-day store (0.41).
- *Presets*: `politics.government_mix` on the classic map (not for a realm holding half the towns); war frequency, guilds, wilderness,
  climate and `monsters.pressure` reach the trades, the woodpile and the fields; realms and people are named by the world's make-up,
  and only a first realm with half the towns is an Empire. Older saves keep their names (`tests/old_names.sh`).
- *Convergence* (`sys_politics.cpp`): a realm over 0.40 of the towns can no longer annex or take fealty in peace. frontier_colonies, 40
  seeds, under 1.6 effective realms from year 200: 2 before, 0 now; at year 100: 3 before, 3 now.

Same seed and same deeds, same history: `chronicle/tests/same_history.sh`.

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players world_vitality_deeds.txt`, ruler `--players world_vitality_ruler.txt`, claimant `--players world_vitality_claimant.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) | Claimant's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 10.5 | 1.23 / 2.12 | 0.68 / 0.90 | 1.00 | 222 | 10.0 | - | - | - | 0.14 / 0.21 | 0.00 | - | - | - |
| `old_empire` | 50 | 5.5 | 1.16 / 3.33 | 0.43 / 0.93 | 1.19 | 282 | 50.0 | 1.00 | 0.72 / 0.97 | 0.02 / 1.34 / 0.12 | 0.22 / 0.26 | 0.00 | 0.96 / 0.36 / 0.00 | 1.00 / 0.60 / 0.01 | 0.94 / 0.64 / 0.02 |
| `old_empire` | 100 | 6 | 1.11 / 2.94 | 0.53 / 0.95 | 1.18 | 309 | 14.0 | 1.00 | 0.86 / 1.00 | 0.05 / 2.12 / 0.24 | 0.21 / 0.27 | 0.00 | 1.00 / 0.50 / 0.02 | 1.00 / 0.76 / 0.03 | 1.00 / 0.73 / 0.03 |
| `old_empire` | 200 | 5.5 | 3.19 / 3.92 | 0.35 / 0.42 | 1.11 | 313 | 205.0 | 1.00 | 0.95 / 1.00 | 0.08 / 1.64 / 0.11 | 0.17 / 0.23 | 0.00 | 1.00 / 0.81 / 0.07 | 1.00 / 0.90 / 0.04 | 1.00 / 0.85 / 0.05 |
| `old_empire` | 300 | 6.5 | 2.69 / 4.06 | 0.35 / 0.45 | 0.97 | 318 | 197.0 | 1.00 | 1.00 / 1.00 | 0.16 / 1.49 / 0.14 | 0.17 / 0.22 | 0.00 | 1.00 / 0.91 / 0.07 | 1.00 / 1.00 / 0.07 | 1.00 / 0.85 / 0.05 |
| `dark_age` | 10 | 4 | 1.92 / 2.96 | 0.43 / 0.60 | 1.00 | 149 | 20.0 | - | - | - | 0.11 / 0.16 | 0.00 | - | - | - |
| `dark_age` | 50 | 3.5 | 2.06 / 2.52 | 0.55 / 0.60 | 1.07 | 128 | 17.5 | 1.00 | 0.23 / 0.60 | 0.03 / 0.49 / 0.10 | 0.21 / 0.24 | 0.00 | 0.68 / 0.08 / 0.02 | 1.00 / 0.15 / 0.01 | 0.50 / 0.10 / 0.01 |
| `dark_age` | 100 | 4.5 | 1.92 / 2.67 | 0.47 / 0.60 | 0.95 | 139 | 26.0 | 1.00 | 0.38 / 0.90 | 0.06 / 0.41 / 0.10 | 0.19 / 0.23 | 0.00 | 1.00 / 0.20 / 0.03 | 1.00 / 0.23 / 0.01 | 1.00 / 0.15 / 0.03 |
| `dark_age` | 200 | 4 | 2.41 / 2.67 | 0.45 / 0.50 | 0.82 | 131 | 17.0 | 1.00 | 0.60 / 1.00 | 0.10 / 0.79 / 0.10 | 0.19 / 0.23 | 0.00 | 1.00 / 0.30 / 0.06 | 1.00 / 0.43 / 0.03 | 1.00 / 0.25 / 0.07 |
| `dark_age` | 300 | 3.5 | 2.41 / 2.69 | 0.45 / 0.50 | 0.67 | 128 | 16.0 | 1.00 | 0.70 / 1.00 | 0.13 / 0.79 / 0.10 | 0.18 / 0.22 | 0.00 | 1.00 / 0.55 / 0.06 | 1.00 / 0.38 / 0.06 | 1.00 / 0.45 / 0.06 |
| `frontier_colonies` | 10 | 5 | 3.17 / 3.68 | 0.39 / 0.43 | 1.00 | 136 | 0.0 | - | - | - | 0.14 / 0.21 | 0.00 | - | - | - |
| `frontier_colonies` | 50 | 3 | 1.84 / 2.18 | 0.59 / 0.68 | 1.20 | 158 | 45.0 | 0.89 | 0.38 / 0.79 | 0.02 / 0.77 / 0.14 | 0.21 / 0.29 | 0.00 | 0.46 / 0.14 / 0.01 | 0.64 / 0.28 / 0.01 | 0.46 / 0.27 / 0.01 |
| `frontier_colonies` | 100 | 4 | 1.68 / 2.51 | 0.55 / 0.75 | 1.08 | 182 | 12.0 | 1.00 | 0.82 / 0.96 | 0.05 / 1.46 / 0.29 | 0.17 / 0.24 | 0.00 | 1.00 / 0.54 / 0.03 | 1.00 / 0.79 / 0.02 | 1.00 / 0.61 / 0.03 |
| `frontier_colonies` | 200 | 4 | 2.24 / 2.78 | 0.48 / 0.57 | 0.91 | 181 | 54.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.59 / 0.21 | 0.19 / 0.23 | 0.00 | 1.00 / 0.64 / 0.04 | 1.00 / 0.79 / 0.04 | 1.00 / 0.80 / 0.07 |
| `frontier_colonies` | 300 | 5 | 2.12 / 3.51 | 0.43 / 0.54 | 0.92 | 169 | 38.0 | 1.00 | 1.00 / 1.00 | 0.14 / 1.42 / 0.14 | 0.18 / 0.22 | 0.00 | 1.00 / 1.00 / 0.06 | 1.00 / 0.91 / 0.07 | 1.00 / 0.86 / 0.12 |
| `free_cities` | 10 | 4 | 2.33 / 2.97 | 0.43 / 0.57 | 1.00 | 108 | 50.0 | - | - | - | 0.17 / 0.23 | 0.00 | - | - | - |
| `free_cities` | 50 | 4 | 2.00 / 2.97 | 0.43 / 0.57 | 1.23 | 95 | 17.5 | 0.93 | 0.36 / 0.57 | 0.02 / 0.65 / 0.07 | 0.26 / 0.30 | 0.00 | 0.43 / 0.07 / 0.00 | 0.71 / 0.36 / 0.01 | 0.57 / 0.07 / 0.01 |
| `free_cities` | 100 | 4 | 2.28 / 2.93 | 0.46 / 0.50 | 1.30 | 96 | 20.0 | 1.00 | 0.36 / 0.50 | 0.03 / 0.77 / 0.14 | 0.19 / 0.27 | 0.00 | 1.00 / 0.18 / 0.01 | 1.00 / 0.36 / 0.02 | 1.00 / 0.14 / 0.01 |
| `free_cities` | 200 | 3.5 | 2.00 / 2.97 | 0.46 / 0.64 | 1.22 | 100 | 11.0 | 1.00 | 0.46 / 0.64 | 0.07 / 0.94 / 0.14 | 0.18 / 0.23 | 0.00 | 1.00 / 0.21 / 0.03 | 1.00 / 0.32 / 0.02 | 1.00 / 0.29 / 0.03 |
| `free_cities` | 300 | 3.5 | 2.51 / 2.97 | 0.43 / 0.50 | 1.22 | 100 | 10.0 | 1.00 | 0.54 / 0.71 | 0.08 / 0.66 / 0.14 | 0.18 / 0.21 | 0.00 | 1.00 / 0.43 / 0.06 | 1.00 / 0.39 / 0.02 | 1.00 / 0.39 / 0.04 |
| `shattered_provinces` | 10 | 6.5 | 3.79 / 4.53 | 0.30 / 0.38 | 1.00 | 529 | 450.0 | - | - | - | 0.15 / 0.18 | 0.00 | - | - | - |
| `shattered_provinces` | 50 | 7 | 3.08 / 3.81 | 0.36 / 0.48 | 1.20 | 354 | 82.5 | 0.85 | 0.43 / 0.77 | 0.02 / 0.88 / 0.10 | 0.23 / 0.26 | 0.00 | 0.69 / 0.28 / 0.00 | 0.70 / 0.36 / 0.01 | 0.70 / 0.26 / 0.01 |
| `shattered_provinces` | 100 | 8.5 | 2.90 / 4.15 | 0.35 / 0.52 | 1.16 | 372 | 82.0 | 1.00 | 0.75 / 1.00 | 0.03 / 1.16 / 0.10 | 0.20 / 0.23 | 0.00 | 1.00 / 0.54 / 0.01 | 1.00 / 0.62 / 0.02 | 1.00 / 0.50 / 0.02 |
| `shattered_provinces` | 200 | 6.5 | 3.31 / 4.42 | 0.32 / 0.42 | 0.90 | 386 | 152.0 | 1.00 | 0.97 / 1.00 | 0.07 / 1.13 / 0.09 | 0.18 / 0.21 | 0.00 | 1.00 / 0.94 / 0.03 | 1.00 / 0.85 / 0.02 | 1.00 / 0.83 / 0.03 |
| `shattered_provinces` | 300 | 8.5 | 3.65 / 3.99 | 0.31 / 0.42 | 0.75 | 374 | 129.0 | 1.00 | 1.00 / 1.00 | 0.08 / 1.10 / 0.10 | 0.18 / 0.20 | 0.00 | 1.00 / 1.00 / 0.05 | 1.00 / 1.00 / 0.05 | 1.00 / 1.00 / 0.05 |
| `daggerfall_classic` | 10 | 6 | 2.92 / 4.01 | 0.34 / 0.48 | 1.00 | 881 | 210.0 | - | - | - | 0.12 / 0.15 | 0.00 | - | - | - |
| `daggerfall_classic` | 50 | 7.5 | 3.28 / 4.78 | 0.31 / 0.50 | 1.17 | 948 | 252.5 | 1.00 | 0.76 / 0.99 | 0.02 / 1.77 / 0.13 | 0.21 / 0.23 | 0.00 | 1.00 / 0.65 / 0.01 | 1.00 / 0.69 / 0.02 | 1.00 / 0.58 / 0.01 |
| `daggerfall_classic` | 100 | 8 | 1.50 / 4.57 | 0.30 / 0.81 | 1.11 | 1034 | 94.0 | 1.00 | 0.89 / 1.00 | 0.05 / 2.46 / 0.13 | 0.16 / 0.20 | 0.00 | 1.00 / 0.74 / 0.03 | 1.00 / 0.74 / 0.03 | 1.00 / 0.68 / 0.03 |
| `daggerfall_classic` | 200 | 9 | 3.84 / 4.43 | 0.32 / 0.43 | 1.00 | 930 | 396.0 | 1.00 | 1.00 / 1.00 | 0.09 / 2.54 / 0.15 | 0.17 / 0.19 | 0.00 | 1.00 / 0.91 / 0.05 | 1.00 / 0.97 / 0.05 | 1.00 / 0.94 / 0.05 |
| `daggerfall_classic` | 300 | 8.5 | 3.60 / 4.76 | 0.28 / 0.47 | 0.88 | 928 | 444.0 | 1.00 | 1.00 / 1.00 | 0.10 / 2.49 / 0.13 | 0.18 / 0.21 | 0.00 | 1.00 / 0.98 / 0.05 | 1.00 / 1.00 / 0.07 | 1.00 / 1.00 / 0.03 |

### The ceiling

Share of all (town, good) prices at 3.7 times the good's base or more (the ceiling is economy.price_band), median and worst seed; then, for each good, the share of towns there (mean over seeds). Bands: at most 0.40 up to year 10, 0.25 from year 100, and no good in more than 0.50 of the towns from year 100.

| Preset | Year | At the ceiling (median / max) | Seeds over a band | cloth | grain | iron | luxury | meat_fish | stone | timber | tools_weapons |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 2 | 0.17 / 0.34 | 0 | 0.17 | 0.01 | 0.23 | 0.26 | 0.28 | 0.19 | 0.25 | 0.19 |
| `old_empire` | 6 | 0.09 / 0.21 | 0 | 0.06 | 0.03 | 0.18 | 0.21 | 0.21 | 0.02 | 0.11 | 0.05 |
| `old_empire` | 10 | 0.12 / 0.26 | 0 | 0.04 | 0.06 | 0.29 | 0.23 | 0.21 | 0.01 | 0.04 | 0.12 |
| `old_empire` | 50 | 0.04 / 0.06 | 0 | 0.01 | 0.03 | 0.05 | 0.04 | 0.18 | 0.00 | 0.00 | 0.00 |
| `old_empire` | 100 | 0.03 / 0.05 | 0 | 0.01 | 0.03 | 0.01 | 0.02 | 0.16 | 0.00 | 0.00 | 0.00 |
| `old_empire` | 200 | 0.05 / 0.10 | 0 | 0.02 | 0.08 | 0.01 | 0.04 | 0.20 | 0.01 | 0.02 | 0.01 |
| `old_empire` | 300 | 0.07 / 0.17 | 0 | 0.06 | 0.08 | 0.02 | 0.07 | 0.24 | 0.03 | 0.04 | 0.07 |
| `dark_age` | 2 | 0.16 / 0.35 | 0 | 0.08 | 0.06 | 0.15 | 0.21 | 0.30 | 0.17 | 0.35 | 0.10 |
| `dark_age` | 6 | 0.18 / 0.40 | 0 | 0.09 | 0.11 | 0.29 | 0.24 | 0.30 | 0.06 | 0.24 | 0.23 |
| `dark_age` | 10 | 0.10 / 0.40 | 0 | 0.02 | 0.16 | 0.17 | 0.18 | 0.30 | 0.03 | 0.18 | 0.12 |
| `dark_age` | 50 | 0.02 / 0.05 | 0 | 0.01 | 0.03 | 0.00 | 0.04 | 0.12 | 0.00 | 0.00 | 0.00 |
| `dark_age` | 100 | 0.03 / 0.09 | 0 | 0.03 | 0.07 | 0.00 | 0.03 | 0.12 | 0.00 | 0.04 | 0.01 |
| `dark_age` | 200 | 0.02 / 0.07 | 0 | 0.00 | 0.04 | 0.00 | 0.01 | 0.15 | 0.01 | 0.04 | 0.00 |
| `dark_age` | 300 | 0.04 / 0.12 | 0 | 0.00 | 0.10 | 0.00 | 0.03 | 0.17 | 0.01 | 0.07 | 0.00 |
| `frontier_colonies` | 2 | 0.23 / 0.40 | 0 | 0.34 | 0.02 | 0.19 | 0.35 | 0.32 | 0.26 | 0.29 | 0.20 |
| `frontier_colonies` | 6 | 0.15 / 0.50 | 1 | 0.13 | 0.07 | 0.31 | 0.33 | 0.32 | 0.14 | 0.19 | 0.23 |
| `frontier_colonies` | 10 | 0.14 / 0.34 | 0 | 0.07 | 0.08 | 0.24 | 0.26 | 0.29 | 0.05 | 0.11 | 0.18 |
| `frontier_colonies` | 50 | 0.04 / 0.09 | 0 | 0.02 | 0.01 | 0.06 | 0.02 | 0.20 | 0.00 | 0.00 | 0.02 |
| `frontier_colonies` | 100 | 0.03 / 0.14 | 0 | 0.01 | 0.05 | 0.01 | 0.04 | 0.17 | 0.01 | 0.00 | 0.04 |
| `frontier_colonies` | 200 | 0.04 / 0.08 | 0 | 0.01 | 0.07 | 0.02 | 0.04 | 0.16 | 0.00 | 0.00 | 0.02 |
| `frontier_colonies` | 300 | 0.02 / 0.32 | 1 | 0.05 | 0.11 | 0.00 | 0.05 | 0.15 | 0.03 | 0.02 | 0.06 |
| `free_cities` | 2 | 0.22 / 0.36 | 0 | 0.03 | 0.01 | 0.24 | 0.24 | 0.38 | 0.39 | 0.31 | 0.18 |
| `free_cities` | 6 | 0.13 / 0.33 | 0 | 0.01 | 0.01 | 0.28 | 0.26 | 0.31 | 0.09 | 0.20 | 0.17 |
| `free_cities` | 10 | 0.07 / 0.18 | 0 | 0.01 | 0.04 | 0.13 | 0.11 | 0.22 | 0.02 | 0.05 | 0.04 |
| `free_cities` | 50 | 0.03 / 0.05 | 0 | 0.00 | 0.01 | 0.01 | 0.01 | 0.21 | 0.01 | 0.00 | 0.00 |
| `free_cities` | 100 | 0.03 / 0.04 | 0 | 0.01 | 0.00 | 0.01 | 0.02 | 0.16 | 0.01 | 0.00 | 0.00 |
| `free_cities` | 200 | 0.04 / 0.05 | 0 | 0.00 | 0.01 | 0.00 | 0.02 | 0.23 | 0.01 | 0.01 | 0.00 |
| `free_cities` | 300 | 0.04 / 0.11 | 0 | 0.01 | 0.02 | 0.01 | 0.05 | 0.21 | 0.06 | 0.01 | 0.01 |
| `shattered_provinces` | 2 | 0.30 / 0.36 | 0 | 0.21 | 0.06 | 0.29 | 0.34 | 0.45 | 0.36 | 0.37 | 0.20 |
| `shattered_provinces` | 6 | 0.17 / 0.31 | 0 | 0.09 | 0.10 | 0.27 | 0.29 | 0.32 | 0.06 | 0.19 | 0.15 |
| `shattered_provinces` | 10 | 0.10 / 0.24 | 0 | 0.04 | 0.07 | 0.16 | 0.21 | 0.28 | 0.02 | 0.10 | 0.08 |
| `shattered_provinces` | 50 | 0.04 / 0.09 | 0 | 0.00 | 0.04 | 0.04 | 0.03 | 0.24 | 0.00 | 0.00 | 0.00 |
| `shattered_provinces` | 100 | 0.03 / 0.07 | 0 | 0.00 | 0.05 | 0.00 | 0.02 | 0.19 | 0.00 | 0.00 | 0.00 |
| `shattered_provinces` | 200 | 0.04 / 0.10 | 0 | 0.02 | 0.07 | 0.01 | 0.05 | 0.17 | 0.00 | 0.01 | 0.00 |
| `shattered_provinces` | 300 | 0.04 / 0.09 | 0 | 0.02 | 0.07 | 0.00 | 0.05 | 0.21 | 0.01 | 0.01 | 0.00 |
| `daggerfall_classic` | 2 | 0.31 / 0.40 | 0 | 0.03 | 0.06 | 0.40 | 0.33 | 0.49 | 0.33 | 0.43 | 0.37 |
| `daggerfall_classic` | 6 | 0.25 / 0.41 | 1 | 0.05 | 0.09 | 0.43 | 0.36 | 0.44 | 0.10 | 0.30 | 0.33 |
| `daggerfall_classic` | 10 | 0.24 / 0.31 | 0 | 0.03 | 0.08 | 0.39 | 0.32 | 0.40 | 0.04 | 0.20 | 0.31 |
| `daggerfall_classic` | 50 | 0.06 / 0.13 | 0 | 0.01 | 0.04 | 0.10 | 0.09 | 0.27 | 0.00 | 0.00 | 0.03 |
| `daggerfall_classic` | 100 | 0.05 / 0.11 | 0 | 0.01 | 0.07 | 0.05 | 0.04 | 0.27 | 0.00 | 0.00 | 0.04 |
| `daggerfall_classic` | 200 | 0.04 / 0.11 | 0 | 0.01 | 0.07 | 0.01 | 0.02 | 0.20 | 0.01 | 0.00 | 0.03 |
| `daggerfall_classic` | 300 | 0.05 / 0.15 | 0 | 0.02 | 0.13 | 0.01 | 0.03 | 0.23 | 0.02 | 0.02 | 0.04 |

### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

One rose (realm) follows each realm by name through every decade: it held settlements but under 0.25 of them at some decade and over 0.40 at 2 decades running later; rose to the top: under 0.25, later the single largest realm (2 decades running). Presets with enough realms (median realms at year 10 >= 4) aim for a rise in 25% to 50% of runs (`world_vitality.py` RISE_*).

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 of 10 | 0 of 10 | 6 of 10 | 10 of 10 | yes | 6.5 | 1.30 | 572.5 | 128 | 446.5 | 50 | 90 | 25.5 | 588 | 424 (98%) |
| `dark_age` | 1 of 10 | 0 of 10 | 1 of 10 | 3 of 10 | yes | 2 | 1.30 | 115 | 25.5 | 54.5 | 12 | 49.5 | 0 | 287.5 | 202 (99%) |
| `frontier_colonies` | 3 of 10 | 0 of 10 | 10 of 10 | 10 of 10 | yes | 3 | 1.33 | 215 | 37.5 | 149 | 13 | 48.5 | 8 | 332 | 219.5 (97%) |
| `free_cities` | 0 of 10 | 0 of 10 | 2 of 10 | 3 of 10 | yes | 2 | 1.62 | 89.5 | 16.5 | 34.5 | 8 | 43 | 0 | 126.5 | 135.5 (100%) |
| `shattered_provinces` | 0 of 10 | 0 of 10 | 3 of 10 | 10 of 10 | yes | 5 | 1.28 | 497.5 | 147 | 395 | 56.5 | 98 | 29 | 734.5 | 478 (98%) |
| `daggerfall_classic` | 2 of 10 | 1 of 10 | 2 of 10 | 10 of 10 | yes | 4.5 | 1.28 | 1365 | 231 | 1700 | 86.5 | 165 | 68.5 | 1471.5 | 1112.5 (98%) |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: **MISSES** butterfly_blowup_fire_top_share (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

Rise target (a small realm rose in 25% to 50% of runs; presets with enough realms):

- `old_empire`: 6 of 10, over
- `dark_age`: 1 of 10, under
- `frontier_colonies`: 10 of 10, over
- `free_cities`: 2 of 10, under
- `shattered_provinces`: 3 of 10, met
- `daggerfall_classic`: 2 of 10, under

### Seeds 11 to 20, base runs

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band


## Z. The merged tree (cloud Z, 2026-12-22)

`claude/cloud-z-all` (all of today's lanes) with `160c803b` (a feared realm sues for peace more readily, living
politics only), 6 presets x 10 seeds x 300 years, every probe (temper, fire, player, ruler, claimant), living politics
and economy. Before `160c803b` the same tree gave classic 6 of 6 and v2 4 of 6: on v2 shattered_provinces missed the
player probe's top share in every seed (seed 1: a league wore down the leading realm, the second took it whole over
four years and held 0.81 at year 100; V alone and V + R's plots pass, V + R's roads up miss) and frontier_colonies
missed eff_realms in seeds 1 and 8.

With `160c803b`: classic 5 of 6 (frontier_colonies eff_realms in seeds 6 and 10, 1.44 and 1.35 at year 200, back to
2.6-3.0 by 300; seeds 11-20 within band with and without the change); v2 5 of 6 (dark_age's butterfly bands: the
probes' shifts are the size they were before, 0.07 vs 0.05 in top share, but the base runs are steadier, so the band's
limit, built from the base runs' spread alone, fell from 0.119 to 0.046). Open for the PC and the owner: rise rates
are the owner's call (R), and the butterfly bands' limit ignores the probe runs' own spread.

Regenerate: `python3 tools/world_vitality/world_vitality.py --set world.generator=classic|v2 --set politics.model=living --set economy.model=living`.

### Z1. Classic map


Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`, claimant `--players /tmp/world_vitality_claimant.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `world.generator=classic`, `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) | Claimant's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 10.5 | 1.23 / 2.06 | 0.69 / 0.90 | 1.00 | 251 | 10.0 | - | - | - | 0.12 / 0.14 | 0.00 | - | - | - |
| `old_empire` | 50 | 6 | 1.17 / 2.80 | 0.54 / 0.93 | 1.13 | 255 | 47.5 | 1.00 | 0.68 / 0.97 | 0.02 / 1.73 / 0.16 | 0.15 / 0.17 | 0.00 | 0.97 / 0.29 / 0.01 | 0.97 / 0.53 / 0.01 | 0.85 / 0.51 / 0.01 |
| `old_empire` | 100 | 6.5 | 1.17 / 3.46 | 0.40 / 0.93 | 1.12 | 286 | 32.0 | 1.00 | 0.78 / 1.00 | 0.03 / 1.59 / 0.15 | 0.13 / 0.21 | 0.00 | 1.00 / 0.65 / 0.01 | 1.00 / 0.70 / 0.02 | 1.00 / 0.60 / 0.01 |
| `old_empire` | 200 | 6.5 | 3.24 / 4.57 | 0.30 / 0.40 | 0.99 | 319 | 208.0 | 1.00 | 1.00 / 1.00 | 0.07 / 1.60 / 0.14 | 0.13 / 0.23 | 0.00 | 1.00 / 0.85 / 0.03 | 1.00 / 0.84 / 0.04 | 1.00 / 0.76 / 0.02 |
| `old_empire` | 300 | 6 | 2.81 / 3.73 | 0.38 / 0.50 | 0.89 | 301 | 207.0 | 1.00 | 1.00 / 1.00 | 0.12 / 1.95 / 0.14 | 0.17 / 0.22 | 0.00 | 1.00 / 0.99 / 0.08 | 1.00 / 0.91 / 0.05 | 1.00 / 0.82 / 0.04 |
| `dark_age` | 10 | 4 | 1.92 / 2.96 | 0.40 / 0.60 | 1.00 | 121 | 20.0 | - | - | - | 0.13 / 0.16 | 0.00 | - | - | - |
| `dark_age` | 50 | 4 | 1.92 / 2.90 | 0.43 / 0.60 | 1.13 | 104 | 20.0 | 0.95 | 0.15 / 0.40 | 0.02 / 0.50 / 0.10 | 0.17 / 0.26 | 0.00 | 0.78 / 0.12 / 0.01 | 0.60 / 0.12 / 0.00 | 0.45 / 0.10 / 0.01 |
| `dark_age` | 100 | 4 | 1.98 / 2.88 | 0.43 / 0.55 | 1.12 | 119 | 12.0 | 1.00 | 0.35 / 0.65 | 0.05 / 0.49 / 0.10 | 0.16 / 0.21 | 0.00 | 1.00 / 0.18 / 0.04 | 1.00 / 0.33 / 0.01 | 1.00 / 0.15 / 0.03 |
| `dark_age` | 200 | 4 | 2.60 / 3.08 | 0.40 / 0.50 | 1.00 | 136 | 14.0 | 1.00 | 0.60 / 1.00 | 0.11 / 0.57 / 0.10 | 0.18 / 0.25 | 0.00 | 1.00 / 0.43 / 0.07 | 1.00 / 0.35 / 0.05 | 1.00 / 0.55 / 0.04 |
| `dark_age` | 300 | 4 | 2.41 / 2.99 | 0.40 / 0.50 | 0.93 | 128 | 11.0 | 1.00 | 0.80 / 1.00 | 0.12 / 1.04 / 0.15 | 0.20 / 0.25 | 0.00 | 1.00 / 0.70 / 0.10 | 1.00 / 0.57 / 0.07 | 1.00 / 0.55 / 0.09 |
| `frontier_colonies` | 10 | 5 | 2.43 / 3.59 | 0.40 / 0.53 | 1.00 | 147 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `frontier_colonies` | 50 | 3.5 | 1.91 / 2.65 | 0.46 / 0.61 | 1.18 | 147 | 45.0 | 0.88 | 0.46 / 0.82 | 0.01 / 0.73 / 0.13 | 0.17 / 0.21 | 0.00 | 0.70 / 0.16 / 0.01 | 0.84 / 0.45 / 0.01 | 0.52 / 0.18 / 0.01 |
| `frontier_colonies` | 100 | 4 | 2.25 / 2.69 | 0.46 / 0.54 | 1.21 | 164 | 32.0 | 1.00 | 0.68 / 1.00 | 0.04 / 1.02 / 0.14 | 0.16 / 0.19 | 0.00 | 1.00 / 0.45 / 0.02 | 1.00 / 0.66 / 0.03 | 1.00 / 0.45 / 0.03 |
| `frontier_colonies` | 200 | 4 | 1.35 / 2.45 | 0.52 / 0.86 | 1.15 | 170 | 42.0 | 1.00 | 1.00 / 1.00 | 0.09 / 1.98 / 0.27 | 0.16 / 0.20 | 0.00 | 1.00 / 0.75 / 0.04 | 1.00 / 0.89 / 0.05 | 1.00 / 0.86 / 0.04 |
| `frontier_colonies` | 300 | 4 | 2.60 / 2.94 | 0.41 / 0.50 | 1.09 | 166 | 42.0 | 1.00 | 1.00 / 1.00 | 0.12 / 1.04 / 0.14 | 0.20 / 0.24 | 0.00 | 1.00 / 1.00 / 0.06 | 1.00 / 1.00 / 0.08 | 1.00 / 1.00 / 0.04 |
| `free_cities` | 10 | 4.5 | 2.88 / 3.45 | 0.39 / 0.43 | 1.00 | 120 | 50.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `free_cities` | 50 | 4.5 | 2.51 / 3.17 | 0.43 / 0.57 | 1.05 | 105 | 32.5 | 1.00 | 0.36 / 0.50 | 0.02 / 0.78 / 0.11 | 0.14 / 0.21 | 0.00 | 0.50 / 0.11 / 0.01 | 0.93 / 0.32 / 0.01 | 0.57 / 0.14 / 0.01 |
| `free_cities` | 100 | 4 | 2.00 / 2.93 | 0.46 / 0.64 | 0.97 | 110 | 12.0 | 1.00 | 0.39 / 0.64 | 0.05 / 0.80 / 0.14 | 0.08 / 0.18 | 0.00 | 1.00 / 0.21 / 0.04 | 1.00 / 0.36 / 0.03 | 1.00 / 0.29 / 0.02 |
| `free_cities` | 200 | 3.5 | 2.28 / 2.58 | 0.50 / 0.57 | 0.91 | 108 | 21.0 | 1.00 | 0.54 / 0.71 | 0.07 / 0.93 / 0.14 | 0.13 / 0.17 | 0.00 | 1.00 / 0.36 / 0.04 | 1.00 / 0.46 / 0.04 | 1.00 / 0.25 / 0.02 |
| `free_cities` | 300 | 4 | 2.18 / 2.97 | 0.43 / 0.57 | 0.87 | 98 | 10.0 | 1.00 | 0.61 / 0.79 | 0.07 / 0.72 / 0.14 | 0.17 / 0.24 | 0.00 | 1.00 / 0.39 / 0.06 | 1.00 / 0.54 / 0.05 | 1.00 / 0.32 / 0.06 |
| `shattered_provinces` | 10 | 8 | 3.83 / 4.88 | 0.31 / 0.35 | 1.00 | 501 | 520.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `shattered_provinces` | 50 | 7.5 | 2.96 / 4.00 | 0.31 / 0.48 | 1.15 | 346 | 130.0 | 1.00 | 0.43 / 0.71 | 0.01 / 0.74 / 0.06 | 0.16 / 0.20 | 0.00 | 0.73 / 0.31 / 0.01 | 0.71 / 0.35 / 0.01 | 0.67 / 0.28 / 0.01 |
| `shattered_provinces` | 100 | 6.5 | 2.21 / 3.71 | 0.38 / 0.60 | 1.12 | 395 | 78.0 | 1.00 | 0.74 / 0.85 | 0.04 / 0.95 / 0.08 | 0.15 / 0.18 | 0.00 | 1.00 / 0.56 / 0.02 | 1.00 / 0.69 / 0.03 | 1.00 / 0.53 / 0.02 |
| `shattered_provinces` | 200 | 8 | 3.46 / 4.57 | 0.31 / 0.38 | 0.99 | 414 | 228.0 | 1.00 | 0.99 / 1.00 | 0.06 / 0.97 / 0.06 | 0.18 / 0.24 | 0.00 | 1.00 / 0.74 / 0.04 | 1.00 / 0.79 / 0.02 | 1.00 / 0.76 / 0.02 |
| `shattered_provinces` | 300 | 8 | 3.33 / 4.35 | 0.33 / 0.38 | 0.86 | 388 | 216.0 | 1.00 | 1.00 / 1.00 | 0.08 / 1.23 / 0.08 | 0.21 / 0.26 | 0.00 | 1.00 / 0.99 / 0.04 | 1.00 / 0.94 / 0.04 | 1.00 / 0.82 / 0.01 |
| `daggerfall_classic` | 10 | 7 | 3.07 / 4.26 | 0.34 / 0.42 | 1.00 | 930 | 200.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `daggerfall_classic` | 50 | 8.5 | 4.05 / 4.82 | 0.32 / 0.42 | 1.14 | 931 | 290.0 | 1.00 | 0.67 / 0.91 | 0.02 / 1.97 / 0.16 | 0.14 / 0.18 | 0.00 | 1.00 / 0.56 / 0.01 | 1.00 / 0.52 / 0.00 | 0.93 / 0.61 / 0.01 |
| `daggerfall_classic` | 100 | 8 | 1.29 / 4.62 | 0.32 / 0.88 | 1.08 | 982 | 204.0 | 1.00 | 0.85 / 1.00 | 0.04 / 2.05 / 0.14 | 0.12 / 0.14 | 0.00 | 1.00 / 0.72 / 0.02 | 1.00 / 0.76 / 0.02 | 1.00 / 0.76 / 0.02 |
| `daggerfall_classic` | 200 | 9 | 3.45 / 4.62 | 0.29 / 0.48 | 0.96 | 956 | 376.0 | 1.00 | 0.99 / 1.00 | 0.08 / 2.96 / 0.17 | 0.13 / 0.18 | 0.00 | 1.00 / 0.94 / 0.04 | 1.00 / 0.97 / 0.04 | 1.00 / 0.93 / 0.03 |
| `daggerfall_classic` | 300 | 9.5 | 2.90 / 5.63 | 0.27 / 0.39 | 0.87 | 892 | 490.0 | 1.00 | 1.00 / 1.00 | 0.08 / 2.50 / 0.15 | 0.18 / 0.20 | 0.00 | 1.00 / 0.99 / 0.07 | 1.00 / 1.00 / 0.05 | 1.00 / 1.00 / 0.03 |

#### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

One rose (realm) follows each realm by name through every decade: it held settlements but under 0.25 of them at some decade and over 0.40 at 2 decades running later; rose to the top: under 0.25, later the single largest realm (2 decades running). Presets with enough realms (median realms at year 10 >= 4) aim for a rise in 25% to 50% of runs (`world_vitality.py` RISE_*).

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 of 10 | 1 of 10 | 7 of 10 | 10 of 10 | yes | 7 | 1.35 | 542.5 | 116.5 | 443.5 | 48.5 | 84.5 | 30.5 | 576.5 | 416 (97%) |
| `dark_age` | 0 of 10 | 0 of 10 | 3 of 10 | 4 of 10 | yes | 1 | 1.33 | 126.5 | 32.5 | 48.5 | 16 | 46 | 1 | 245.5 | 204.5 (98%) |
| `frontier_colonies` | 2 of 10 | 0 of 10 | 10 of 10 | 10 of 10 | yes | 2.5 | 1.41 | 247.5 | 43 | 148.5 | 18 | 48.5 | 9.5 | 301 | 221.5 (97%) |
| `free_cities` | 0 of 10 | 0 of 10 | 6 of 10 | 5 of 10 | yes | 2 | 1.42 | 81 | 15.5 | 29 | 6 | 44 | 0 | 134 | 140.5 (97%) |
| `shattered_provinces` | 1 of 10 | 0 of 10 | 2 of 10 | 10 of 10 | yes | 4 | 1.29 | 616.5 | 162.5 | 442 | 57.5 | 101.5 | 28.5 | 740.5 | 479 (97%) |
| `daggerfall_classic` | 3 of 10 | 2 of 10 | 3 of 10 | 10 of 10 | yes | 4.5 | 1.27 | 1263.5 | 216 | 1535.5 | 85 | 144.5 | 60.5 | 1496.5 | 1068 (97%) |

#### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: **MISSES** eff_realms (seeds [6, 10])
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

Rise target (a small realm rose in 25% to 50% of runs; presets with enough realms):

- `old_empire`: 7 of 10, over
- `dark_age`: 3 of 10, met
- `frontier_colonies`: 10 of 10, over
- `free_cities`: 6 of 10, over
- `shattered_provinces`: 2 of 10, under
- `daggerfall_classic`: 3 of 10, met


### Z2. The v2 map


Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`, claimant `--players /tmp/world_vitality_claimant.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `world.generator=v2`, `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) | Claimant's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 10 | 1.29 / 1.99 | 0.70 / 0.88 | 1.00 | 170 | 10.0 | - | - | - | 0.11 / 0.16 | 0.00 | - | - | - |
| `old_empire` | 50 | 5.5 | 1.37 / 2.85 | 0.46 / 0.85 | 1.22 | 229 | 35.0 | 1.00 | 0.68 / 0.95 | 0.01 / 1.40 / 0.11 | 0.18 / 0.22 | 0.00 | 0.95 / 0.33 / 0.00 | 0.97 / 0.41 / 0.01 | 0.68 / 0.36 / 0.01 |
| `old_empire` | 100 | 6 | 1.29 / 3.38 | 0.41 / 0.88 | 1.25 | 260 | 26.0 | 1.00 | 0.79 / 1.00 | 0.04 / 1.76 / 0.17 | 0.16 / 0.18 | 0.00 | 1.00 / 0.61 / 0.02 | 1.00 / 0.57 / 0.03 | 0.94 / 0.59 / 0.02 |
| `old_empire` | 200 | 7 | 3.32 / 4.35 | 0.31 / 0.40 | 1.21 | 274 | 128.0 | 1.00 | 1.00 / 1.00 | 0.07 / 1.76 / 0.14 | 0.16 / 0.17 | 0.00 | 1.00 / 0.75 / 0.03 | 1.00 / 0.75 / 0.05 | 1.00 / 0.70 / 0.03 |
| `old_empire` | 300 | 5.5 | 2.44 / 3.66 | 0.40 / 0.50 | 1.19 | 272 | 158.0 | 1.00 | 1.00 / 1.00 | 0.09 / 1.25 / 0.11 | 0.16 / 0.21 | 0.00 | 1.00 / 0.78 / 0.03 | 1.00 / 0.88 / 0.07 | 1.00 / 0.80 / 0.05 |
| `dark_age` | 10 | 4.5 | 1.98 / 3.23 | 0.43 / 0.55 | 1.00 | 94 | 30.0 | - | - | - | 0.10 / 0.14 | 0.00 | - | - | - |
| `dark_age` | 50 | 3.5 | 1.98 / 2.41 | 0.55 / 0.60 | 1.18 | 102 | 37.5 | 0.88 | 0.15 / 0.30 | 0.01 / 0.39 / 0.08 | 0.20 / 0.24 | 0.00 | 0.88 / 0.05 / 0.01 | 0.60 / 0.10 / 0.01 | 0.65 / 0.05 / 0.01 |
| `dark_age` | 100 | 4 | 2.15 / 2.80 | 0.47 / 0.55 | 1.23 | 105 | 16.0 | 1.00 | 0.32 / 0.60 | 0.04 / 0.56 / 0.10 | 0.17 / 0.22 | 0.00 | 1.00 / 0.22 / 0.02 | 1.00 / 0.25 / 0.03 | 1.00 / 0.25 / 0.02 |
| `dark_age` | 200 | 4 | 2.41 / 2.74 | 0.45 / 0.55 | 1.19 | 107 | 30.0 | 1.00 | 0.53 / 1.00 | 0.09 / 0.66 / 0.13 | 0.17 / 0.24 | 0.00 | 1.00 / 0.50 / 0.05 | 1.00 / 0.38 / 0.05 | 1.00 / 0.38 / 0.05 |
| `dark_age` | 300 | 4 | 2.20 / 2.74 | 0.47 / 0.55 | 1.20 | 111 | 21.0 | 1.00 | 0.52 / 1.00 | 0.12 / 0.68 / 0.10 | 0.21 / 0.24 | 0.00 | 1.00 / 0.40 / 0.07 | 1.00 / 0.45 / 0.03 | 1.00 / 0.47 / 0.09 |
| `frontier_colonies` | 10 | 3 | 1.66 / 2.58 | 0.50 / 0.73 | 1.00 | 74 | 0.0 | - | - | - | 0.11 / 0.18 | 0.00 | - | - | - |
| `frontier_colonies` | 50 | 2 | 1.49 / 1.96 | 0.57 / 0.81 | 1.22 | 83 | 5.0 | 0.55 | 0.05 / 0.33 | 0.01 / 0.11 / 0.02 | 0.19 / 0.26 | 0.00 | 0.50 / 0.02 / 0.01 | 0.52 / 0.02 / 0.01 | 0.10 / 0.00 / 0.01 |
| `frontier_colonies` | 100 | 3 | 1.96 / 2.12 | 0.55 / 0.62 | 1.28 | 94 | 6.0 | 1.00 | 0.29 / 0.71 | 0.03 / 0.84 / 0.14 | 0.17 / 0.23 | 0.00 | 1.00 / 0.19 / 0.02 | 1.00 / 0.19 / 0.02 | 1.00 / 0.17 / 0.02 |
| `frontier_colonies` | 200 | 3 | 1.89 / 2.17 | 0.52 / 0.62 | 1.21 | 103 | 18.0 | 1.00 | 0.88 / 1.00 | 0.06 / 1.04 / 0.24 | 0.18 / 0.23 | 0.00 | 1.00 / 0.52 / 0.04 | 1.00 / 0.43 / 0.04 | 1.00 / 0.52 / 0.04 |
| `frontier_colonies` | 300 | 4 | 1.21 / 2.27 | 0.52 / 0.90 | 1.22 | 103 | 29.0 | 1.00 | 1.00 / 1.00 | 0.15 / 1.02 / 0.19 | 0.19 / 0.24 | 0.00 | 1.00 / 0.64 / 0.06 | 1.00 / 0.79 / 0.06 | 1.00 / 0.88 / 0.07 |
| `free_cities` | 10 | 4 | 2.28 / 3.16 | 0.43 / 0.57 | 1.00 | 88 | 70.0 | - | - | - | 0.12 / 0.16 | 0.00 | - | - | - |
| `free_cities` | 50 | 4 | 1.85 / 2.61 | 0.50 / 0.64 | 1.25 | 85 | 32.5 | 1.00 | 0.18 / 0.50 | 0.01 / 0.55 / 0.07 | 0.15 / 0.21 | 0.00 | 0.64 / 0.07 / 0.00 | 0.61 / 0.14 / 0.01 | 0.96 / 0.14 / 0.00 |
| `free_cities` | 100 | 4 | 2.18 / 2.84 | 0.50 / 0.57 | 1.27 | 96 | 12.0 | 1.00 | 0.32 / 0.50 | 0.04 / 0.41 / 0.07 | 0.16 / 0.20 | 0.00 | 1.00 / 0.21 / 0.01 | 1.00 / 0.25 / 0.02 | 1.00 / 0.21 / 0.02 |
| `free_cities` | 200 | 4 | 2.51 / 2.65 | 0.46 / 0.57 | 1.33 | 94 | 26.0 | 1.00 | 0.50 / 0.64 | 0.07 / 0.61 / 0.07 | 0.13 / 0.18 | 0.00 | 1.00 / 0.39 / 0.03 | 1.00 / 0.32 / 0.05 | 1.00 / 0.29 / 0.04 |
| `free_cities` | 300 | 3 | 2.39 / 2.65 | 0.50 / 0.57 | 1.34 | 100 | 27.0 | 1.00 | 0.64 / 0.86 | 0.11 / 0.53 / 0.11 | 0.12 / 0.21 | 0.00 | 1.00 / 0.39 / 0.05 | 1.00 / 0.57 / 0.05 | 1.00 / 0.36 / 0.05 |
| `shattered_provinces` | 10 | 8.5 | 3.31 / 4.84 | 0.29 / 0.48 | 1.00 | 304 | 410.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `shattered_provinces` | 50 | 6 | 3.32 / 3.77 | 0.34 / 0.44 | 1.23 | 291 | 97.5 | 0.92 | 0.34 / 0.65 | 0.01 / 0.75 / 0.05 | 0.18 / 0.23 | 0.00 | 0.75 / 0.20 / 0.01 | 0.77 / 0.26 / 0.00 | 0.88 / 0.30 / 0.00 |
| `shattered_provinces` | 100 | 7 | 2.94 / 3.81 | 0.36 / 0.52 | 1.22 | 339 | 110.0 | 1.00 | 0.53 / 0.73 | 0.03 / 1.60 / 0.11 | 0.17 / 0.21 | 0.00 | 1.00 / 0.41 / 0.02 | 1.00 / 0.49 / 0.02 | 1.00 / 0.42 / 0.02 |
| `shattered_provinces` | 200 | 5.5 | 3.46 / 4.00 | 0.35 / 0.40 | 1.26 | 336 | 113.0 | 1.00 | 0.78 / 1.00 | 0.04 / 1.23 / 0.10 | 0.19 / 0.22 | 0.00 | 1.00 / 0.58 / 0.03 | 1.00 / 0.72 / 0.03 | 1.00 / 0.72 / 0.03 |
| `shattered_provinces` | 300 | 8 | 2.46 / 4.07 | 0.32 / 0.60 | 1.20 | 340 | 116.0 | 1.00 | 1.00 / 1.00 | 0.07 / 1.21 / 0.10 | 0.21 / 0.22 | 0.00 | 1.00 / 0.77 / 0.05 | 1.00 / 0.82 / 0.05 | 1.00 / 0.92 / 0.04 |
| `daggerfall_classic` | 10 | 7 | 2.92 / 3.62 | 0.40 / 0.43 | 1.00 | 570 | 210.0 | - | - | - | 0.11 / 0.13 | 0.00 | - | - | - |
| `daggerfall_classic` | 50 | 7 | 3.50 / 4.38 | 0.35 / 0.44 | 1.20 | 729 | 192.5 | 1.00 | 0.57 / 0.87 | 0.02 / 1.52 / 0.13 | 0.15 / 0.20 | 0.00 | 0.93 / 0.42 / 0.01 | 0.95 / 0.54 / 0.01 | 0.81 / 0.51 / 0.01 |
| `daggerfall_classic` | 100 | 8 | 2.17 / 4.24 | 0.39 / 0.59 | 1.18 | 781 | 136.0 | 1.00 | 0.79 / 1.00 | 0.03 / 1.54 / 0.18 | 0.13 / 0.15 | 0.00 | 1.00 / 0.76 / 0.02 | 1.00 / 0.69 / 0.02 | 1.00 / 0.58 / 0.01 |
| `daggerfall_classic` | 200 | 8 | 3.43 / 4.57 | 0.33 / 0.43 | 1.16 | 815 | 293.0 | 1.00 | 1.00 / 1.00 | 0.04 / 2.15 / 0.14 | 0.13 / 0.17 | 0.00 | 1.00 / 0.96 / 0.02 | 1.00 / 0.89 / 0.03 | 1.00 / 0.95 / 0.02 |
| `daggerfall_classic` | 300 | 9 | 2.96 / 4.73 | 0.33 / 0.48 | 1.18 | 802 | 369.0 | 1.00 | 1.00 / 1.00 | 0.05 / 2.16 / 0.14 | 0.16 / 0.18 | 0.00 | 1.00 / 1.00 / 0.04 | 1.00 / 0.92 / 0.03 | 1.00 / 0.99 / 0.02 |

#### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

One rose (realm) follows each realm by name through every decade: it held settlements but under 0.25 of them at some decade and over 0.40 at 2 decades running later; rose to the top: under 0.25, later the single largest realm (2 decades running). Presets with enough realms (median realms at year 10 >= 4) aim for a rise in 25% to 50% of runs (`world_vitality.py` RISE_*).

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 of 10 | 0 of 10 | 7 of 10 | 10 of 10 | yes | 5 | 1.42 | 470 | 108.5 | 322 | 42 | 86 | 22.5 | 458 | 371 (96%) |
| `dark_age` | 0 of 10 | 0 of 10 | 3 of 10 | 3 of 10 | yes | 2 | 1.40 | 119.5 | 27.5 | 41 | 10 | 47 | 0 | 210.5 | 175.5 (98%) |
| `frontier_colonies` | 3 of 10 | 0 of 10 | 6 of 10 | 6 of 10 | no | 1.5 | 1.42 | 111 | 14.5 | 33.5 | 6.5 | 40.5 | 3.5 | 164.5 | 132 (93%) |
| `free_cities` | 0 of 10 | 0 of 10 | 5 of 10 | 4 of 10 | yes | 2 | 1.52 | 98 | 17 | 34.5 | 7 | 46 | 0 | 120 | 134 (98%) |
| `shattered_provinces` | 1 of 10 | 0 of 10 | 4 of 10 | 10 of 10 | yes | 4.5 | 1.36 | 487.5 | 134.5 | 349 | 47.5 | 96.5 | 19.5 | 584 | 420.5 (96%) |
| `daggerfall_classic` | 1 of 10 | 1 of 10 | 2 of 10 | 10 of 10 | yes | 5 | 1.37 | 957.5 | 173.5 | 1128.5 | 63.5 | 155 | 52 | 1118.5 | 939 (97%) |

#### Verdict

- `old_empire`: within every band
- `dark_age`: **MISSES** butterfly_blowup_fire_eff_realms (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]); butterfly_blowup_player_top_share (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

Rise target (a small realm rose in 25% to 50% of runs; presets with enough realms):

- `old_empire`: 7 of 10, over
- `dark_age`: 3 of 10, met
- `frontier_colonies`: 6 of 10, not held (too few realms)
- `free_cities`: 5 of 10, met
- `shattered_provinces`: 4 of 10, met
- `daggerfall_classic`: 2 of 10, under


## H. Before cloud Z: what New Journey made (cloud R: the roads up and plots against a ruler together)

Run 2026-12-22 on `claude/cloud-r-all` (runs F and G merged), `--set politics.model=living --set economy.model=living`,
6 presets x 10 seeds x 300 years, all five causes (temper, fire, player, ruler, claimant; ruler and claimant held to
the extremes bands), 19 min 41 s on 4 cores. **All 6 presets within every band.** The per-realm rise is the same as
run F (the claimant probe does not touch the untouched runs the table reads): met in dark_age and
shattered_provinces (3 of 10), over in old_empire (8), frontier_colonies (10) and free_cities (6), under in
daggerfall_classic (2). Run F explains why the old "One rose" column (3 of 60) undercounted, and that old_empire and
frontier_colonies were already over the target before the roads up.

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`, claimant `--players /tmp/world_vitality_claimant.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) | Claimant's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 9.5 | 1.23 / 2.08 | 0.69 / 0.90 | 1.00 | 248 | 10.0 | - | - | - | 0.12 / 0.15 | 0.00 | - | - | - |
| `old_empire` | 50 | 5 | 1.05 / 2.59 | 0.46 / 0.97 | 1.13 | 255 | 27.5 | 1.00 | 0.69 / 1.00 | 0.02 / 1.69 / 0.11 | 0.15 / 0.19 | 0.00 | 0.96 / 0.38 / 0.01 | 1.00 / 0.50 / 0.01 | 1.00 / 0.60 / 0.01 |
| `old_empire` | 100 | 5.5 | 1.11 / 3.51 | 0.40 / 0.95 | 1.05 | 315 | 16.0 | 1.00 | 0.93 / 1.00 | 0.07 / 1.56 / 0.10 | 0.14 / 0.19 | 0.00 | 1.00 / 0.78 / 0.04 | 1.00 / 0.84 / 0.04 | 1.00 / 0.75 / 0.04 |
| `old_empire` | 200 | 6 | 1.95 / 3.55 | 0.41 / 0.68 | 0.95 | 317 | 228.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.86 / 0.17 | 0.15 / 0.20 | 0.00 | 1.00 / 0.99 / 0.07 | 1.00 / 0.91 / 0.06 | 1.00 / 0.98 / 0.03 |
| `old_empire` | 300 | 6.5 | 1.92 / 4.37 | 0.34 / 0.68 | 0.86 | 307 | 191.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.61 / 0.15 | 0.17 / 0.24 | 0.00 | 1.00 / 1.00 / 0.04 | 1.00 / 0.86 / 0.07 | 1.00 / 1.00 / 0.03 |
| `dark_age` | 10 | 4 | 1.83 / 2.92 | 0.45 / 0.65 | 1.00 | 124 | 20.0 | - | - | - | 0.13 / 0.17 | 0.00 | - | - | - |
| `dark_age` | 50 | 3.5 | 1.92 / 2.44 | 0.47 / 0.60 | 1.10 | 106 | 10.0 | 0.97 | 0.15 / 0.55 | 0.02 / 0.47 / 0.10 | 0.18 / 0.23 | 0.00 | 0.80 / 0.05 / 0.01 | 0.60 / 0.12 / 0.01 | 0.93 / 0.12 / 0.01 |
| `dark_age` | 100 | 3 | 1.83 / 2.63 | 0.50 / 0.65 | 1.09 | 122 | 18.0 | 1.00 | 0.43 / 0.75 | 0.05 / 0.61 / 0.10 | 0.15 / 0.22 | 0.00 | 1.00 / 0.20 / 0.02 | 1.00 / 0.30 / 0.03 | 1.00 / 0.33 / 0.03 |
| `dark_age` | 200 | 3 | 2.15 / 2.94 | 0.40 / 0.60 | 0.93 | 130 | 23.0 | 1.00 | 0.68 / 1.00 | 0.10 / 0.95 / 0.15 | 0.16 / 0.28 | 0.00 | 1.00 / 0.55 / 0.09 | 1.00 / 0.50 / 0.06 | 1.00 / 0.55 / 0.02 |
| `dark_age` | 300 | 3 | 1.92 / 2.90 | 0.40 / 0.60 | 0.89 | 128 | 11.0 | 1.00 | 0.88 / 1.00 | 0.11 / 0.85 / 0.15 | 0.21 / 0.28 | 0.00 | 1.00 / 0.68 / 0.09 | 1.00 / 0.70 / 0.07 | 1.00 / 0.70 / 0.07 |
| `frontier_colonies` | 10 | 5 | 2.43 / 3.59 | 0.40 / 0.53 | 1.00 | 149 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `frontier_colonies` | 50 | 3 | 1.85 / 2.30 | 0.55 / 0.68 | 1.20 | 153 | 35.0 | 1.00 | 0.38 / 0.89 | 0.02 / 0.90 / 0.18 | 0.18 / 0.23 | 0.00 | 0.64 / 0.18 / 0.01 | 0.95 / 0.36 / 0.01 | 0.57 / 0.23 / 0.02 |
| `frontier_colonies` | 100 | 3.5 | 1.69 / 2.57 | 0.54 / 0.71 | 1.16 | 181 | 32.0 | 1.00 | 0.62 / 1.00 | 0.06 / 1.36 / 0.20 | 0.17 / 0.21 | 0.00 | 1.00 / 0.52 / 0.03 | 1.00 / 0.54 / 0.04 | 1.00 / 0.59 / 0.05 |
| `frontier_colonies` | 200 | 4 | 1.69 / 2.87 | 0.45 / 0.71 | 1.04 | 174 | 16.0 | 1.00 | 1.00 / 1.00 | 0.11 / 1.45 / 0.23 | 0.16 / 0.25 | 0.00 | 1.00 / 0.80 / 0.05 | 1.00 / 0.91 / 0.03 | 1.00 / 0.57 / 0.06 |
| `frontier_colonies` | 300 | 4 | 1.77 / 2.75 | 0.46 / 0.68 | 0.89 | 175 | 44.0 | 1.00 | 1.00 / 1.00 | 0.12 / 1.03 / 0.18 | 0.20 / 0.22 | 0.00 | 1.00 / 1.00 / 0.06 | 1.00 / 1.00 / 0.07 | 1.00 / 0.88 / 0.07 |
| `free_cities` | 10 | 4.5 | 2.88 / 3.32 | 0.39 / 0.43 | 1.00 | 120 | 50.0 | - | - | - | 0.12 / 0.13 | 0.00 | - | - | - |
| `free_cities` | 50 | 4 | 2.33 / 3.16 | 0.43 / 0.57 | 1.06 | 104 | 40.0 | 1.00 | 0.36 / 0.64 | 0.02 / 0.81 / 0.07 | 0.15 / 0.18 | 0.00 | 0.68 / 0.14 / 0.01 | 0.82 / 0.32 / 0.02 | 0.96 / 0.14 / 0.01 |
| `free_cities` | 100 | 4 | 2.00 / 2.84 | 0.46 / 0.64 | 0.96 | 112 | 16.0 | 1.00 | 0.50 / 0.79 | 0.04 / 0.84 / 0.14 | 0.10 / 0.15 | 0.00 | 1.00 / 0.29 / 0.02 | 1.00 / 0.39 / 0.02 | 1.00 / 0.29 / 0.01 |
| `free_cities` | 200 | 4 | 1.85 / 2.80 | 0.43 / 0.64 | 0.90 | 105 | 17.0 | 1.00 | 0.61 / 0.86 | 0.12 / 1.03 / 0.14 | 0.13 / 0.19 | 0.00 | 1.00 / 0.29 / 0.05 | 1.00 / 0.57 / 0.07 | 1.00 / 0.46 / 0.05 |
| `free_cities` | 300 | 3.5 | 2.09 / 2.80 | 0.46 / 0.64 | 0.91 | 102 | 13.0 | 1.00 | 0.71 / 1.00 | 0.11 / 0.73 / 0.14 | 0.17 / 0.22 | 0.00 | 1.00 / 0.46 / 0.06 | 1.00 / 0.64 / 0.06 | 1.00 / 0.57 / 0.05 |
| `shattered_provinces` | 10 | 8 | 3.83 / 4.88 | 0.31 / 0.35 | 1.00 | 501 | 520.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `shattered_provinces` | 50 | 7 | 2.64 / 4.00 | 0.32 / 0.52 | 1.15 | 346 | 130.0 | 1.00 | 0.42 / 0.60 | 0.01 / 0.80 / 0.07 | 0.16 / 0.20 | 0.00 | 0.73 / 0.32 / 0.01 | 0.74 / 0.35 / 0.01 | 0.73 / 0.25 / 0.01 |
| `shattered_provinces` | 100 | 6.5 | 1.94 / 3.78 | 0.36 / 0.62 | 1.12 | 386 | 78.0 | 1.00 | 0.75 / 0.90 | 0.05 / 0.92 / 0.08 | 0.15 / 0.17 | 0.00 | 1.00 / 0.56 / 0.02 | 1.00 / 0.65 / 0.03 | 1.00 / 0.53 / 0.03 |
| `shattered_provinces` | 200 | 8.5 | 3.78 / 4.66 | 0.32 / 0.38 | 0.99 | 417 | 244.0 | 1.00 | 0.94 / 1.00 | 0.06 / 1.75 / 0.08 | 0.18 / 0.21 | 0.00 | 1.00 / 0.77 / 0.03 | 1.00 / 0.75 / 0.03 | 1.00 / 0.76 / 0.02 |
| `shattered_provinces` | 300 | 7 | 3.36 / 4.35 | 0.33 / 0.44 | 0.83 | 386 | 211.0 | 1.00 | 1.00 / 1.00 | 0.09 / 1.56 / 0.09 | 0.20 / 0.22 | 0.00 | 1.00 / 0.93 / 0.05 | 1.00 / 0.86 / 0.03 | 1.00 / 0.82 / 0.05 |
| `daggerfall_classic` | 10 | 7 | 2.88 / 4.26 | 0.34 / 0.49 | 1.00 | 929 | 200.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `daggerfall_classic` | 50 | 9 | 3.36 / 4.17 | 0.37 / 0.42 | 1.13 | 952 | 320.0 | 1.00 | 0.67 / 1.00 | 0.01 / 1.85 / 0.13 | 0.15 / 0.19 | 0.00 | 0.97 / 0.51 / 0.01 | 1.00 / 0.61 / 0.01 | 0.98 / 0.55 / 0.01 |
| `daggerfall_classic` | 100 | 11 | 2.49 / 5.47 | 0.29 / 0.59 | 1.08 | 1072 | 234.0 | 1.00 | 0.91 / 1.00 | 0.04 / 2.26 / 0.17 | 0.12 / 0.14 | 0.00 | 1.00 / 0.66 / 0.03 | 1.00 / 0.77 / 0.02 | 1.00 / 0.74 / 0.02 |
| `daggerfall_classic` | 200 | 8 | 3.56 / 5.23 | 0.26 / 0.42 | 0.89 | 954 | 333.0 | 1.00 | 1.00 / 1.00 | 0.06 / 2.25 / 0.13 | 0.15 / 0.17 | 0.00 | 1.00 / 0.89 / 0.05 | 1.00 / 0.99 / 0.03 | 1.00 / 0.97 / 0.04 |
| `daggerfall_classic` | 300 | 8.5 | 2.21 / 5.20 | 0.32 / 0.61 | 0.75 | 887 | 478.0 | 1.00 | 1.00 / 1.00 | 0.07 / 2.05 / 0.14 | 0.18 / 0.20 | 0.00 | 1.00 / 0.99 / 0.05 | 1.00 / 0.99 / 0.04 | 1.00 / 0.98 / 0.04 |

### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

One rose (realm) follows each realm by name through every decade: it held settlements but under 0.25 of them at some decade and over 0.40 at 2 decades running later; rose to the top: under 0.25, later the single largest realm (2 decades running). Presets with enough realms (median realms at year 10 >= 4) aim for a rise in 25% to 50% of runs (`world_vitality.py` RISE_*).

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 9 of 10 | 0 of 10 | 8 of 10 | 10 of 10 | yes | 5.5 | 1.33 | 576 | 121 | 486.5 | 52.5 | 91.5 | 23.5 | 607.5 | 422.5 (97%) |
| `dark_age` | 2 of 10 | 0 of 10 | 3 of 10 | 6 of 10 | yes | 2 | 1.31 | 113 | 39.5 | 74.5 | 16 | 42.5 | 2 | 271 | 211.5 (97%) |
| `frontier_colonies` | 4 of 10 | 0 of 10 | 10 of 10 | 10 of 10 | yes | 3 | 1.35 | 223 | 45.5 | 186.5 | 15.5 | 50.5 | 7 | 319.5 | 232.5 (96%) |
| `free_cities` | 0 of 10 | 0 of 10 | 6 of 10 | 6 of 10 | yes | 2 | 1.42 | 78 | 20.5 | 35.5 | 7 | 45.5 | 0 | 147.5 | 142.5 (97%) |
| `shattered_provinces` | 1 of 10 | 0 of 10 | 3 of 10 | 10 of 10 | yes | 4 | 1.28 | 620 | 165 | 427 | 64 | 101.5 | 31.5 | 769 | 471 (97%) |
| `daggerfall_classic` | 2 of 10 | 1 of 10 | 2 of 10 | 10 of 10 | yes | 5 | 1.26 | 1293.5 | 201 | 1549 | 77.5 | 151 | 62 | 1559 | 1054.5 (97%) |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

Rise target (a small realm rose in 25% to 50% of runs; presets with enough realms):

- `old_empire`: 8 of 10, over
- `dark_age`: 3 of 10, met
- `frontier_colonies`: 10 of 10, over
- `free_cities`: 6 of 10, over
- `shattered_provinces`: 3 of 10, met
- `daggerfall_classic`: 2 of 10, under

## I. The v2 map, ready to be the default (cloud V, 2026-12-21): v2 + living politics and economy, with the probes

`world.generator = v2`, `politics.model = living`, `economy.model = living`, built from `claude/cloud-v-work` (the v2
map of `claude/cloud-v-map` merged in). **6 of 6 presets within every band.** Before (the same knobs on
`claude/duet-stage3` 032c6256): 3 of 6:

- `old_empire`: within every band
- `dark_age`: **MISSES** event_rate (seeds [5, 7]); pop (seeds [5, 7])
- `frontier_colonies`: **MISSES** butterfly_blowup_player_top_share (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]); eff_realms (seeds [2, 5, 6]); event_rate (seeds [2, 7]); pop (seeds [2, 5]); top_share (seeds [2, 6])
- `free_cities`: within every band
- `shattered_provinces`: **MISSES** butterfly_blowup_player_top_share (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
- `daggerfall_classic`: within every band

What changed (all v2-only, classic worlds and goldens byte-identical):

- **Cold presets keep their people** (`chronicle/src/worldgen.cpp`, `sys_people.cpp`). On v2 a low staple yield lowered
  every farmer's output, so a cold town had no size at which it could feed itself (classic towns are held by land
  saturation instead), and new households chose trades by price x yield, drifting out of farming while the town went
  hungry. dark_age seed 5 fell from 9246 to 5048 people by year 300 with 431 famines (classic map: 243); with v2's
  yields lifted to classic levels the same world kept 14.7k. Now a field or pasture under 0.9 keeps three quarters of
  its shortfall as land (a smaller founding town, fewer hands the land holds) and a quarter in the yield, so a poor
  harvest and a drought still bite harder there; poor land draws households to food trades by 1 / yield; and a hungry
  town's new households weigh the land's trades up to 4x (1 + 3 x the shortfall of a month's food). Cold lands stay
  different: at year 100 over 10 seeds, towns under 4 C average 540 people against 650 in warmer land (dark_age) and
  226 against 327 (frontier_colonies), with a larger share of households on the land.
- **Shattered provinces**: with the living economy (burnt towns rebuild by hand, C22) the burnt-hamlet probe stays in
  band (mean top-share shift 0.006-0.008 against a 2 SE limit of 0.045-0.061); it missed only with the old auto
  economy (0.056 vs 0.055), where a burnt town could not rebuild. The stage3 miss under living models was the player's
  year (top share in every seed); on the new map it is within band (shift 0.027, limit 0.048).
- **The map** (`map_v2.cpp`, roads and cultures in `worldgen.cpp`): see `docs/prod/worldgen/AUDIT.md`, "Map v2,
  organic and distinct". It moves settlement siting, so these tables are measured on it.

Watch: `frontier_colonies` comes closest to convergence (effective realms min 1.21 and top share max 0.90 at year 100,
one seed; the band allows one).

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `world.generator=v2`, `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4.5 | 1.29 / 1.36 | 0.85 / 0.88 | 1.00 | 153 | 10.0 | - | - | - | 0.11 / 0.14 | 0.00 | - | - |
| `old_empire` | 50 | 8 | 1.29 / 3.34 | 0.50 / 0.88 | 1.24 | 210 | 22.5 | 1.00 | 0.41 / 0.78 | 0.01 / 1.28 / 0.12 | 0.18 / 0.21 | 0.00 | 0.97 / 0.25 / 0.00 | 1.00 / 0.39 / 0.01 |
| `old_empire` | 100 | 5 | 1.29 / 3.62 | 0.41 / 0.88 | 1.25 | 239 | 24.0 | 1.00 | 0.62 / 0.90 | 0.03 / 1.40 / 0.09 | 0.16 / 0.17 | 0.00 | 1.00 / 0.45 / 0.01 | 1.00 / 0.61 / 0.02 |
| `old_empire` | 200 | 7 | 2.84 / 4.15 | 0.38 / 0.55 | 1.17 | 256 | 91.0 | 1.00 | 0.80 / 1.00 | 0.06 / 1.70 / 0.15 | 0.14 / 0.18 | 0.00 | 1.00 / 0.76 / 0.04 | 1.00 / 0.74 / 0.01 |
| `old_empire` | 300 | 8 | 3.36 / 4.47 | 0.34 / 0.42 | 1.17 | 273 | 90.0 | 1.00 | 0.95 / 1.00 | 0.09 / 1.38 / 0.12 | 0.18 / 0.20 | 0.00 | 1.00 / 0.85 / 0.07 | 1.00 / 0.84 / 0.03 |
| `dark_age` | 10 | 4 | 1.98 / 3.31 | 0.40 / 0.55 | 1.00 | 95 | 20.0 | - | - | - | 0.10 / 0.15 | 0.00 | - | - |
| `dark_age` | 50 | 3 | 1.98 / 2.38 | 0.53 / 0.65 | 1.19 | 99 | 30.0 | 0.80 | 0.08 / 0.40 | 0.01 / 0.26 / 0.05 | 0.18 / 0.23 | 0.00 | 0.80 / 0.05 / 0.01 | 0.65 / 0.05 / 0.01 |
| `dark_age` | 100 | 4 | 1.72 / 2.60 | 0.50 / 0.70 | 1.19 | 106 | 12.0 | 1.00 | 0.25 / 0.55 | 0.03 / 0.49 / 0.10 | 0.16 / 0.23 | 0.00 | 1.00 / 0.23 / 0.03 | 1.00 / 0.23 / 0.02 |
| `dark_age` | 200 | 5 | 1.92 / 2.76 | 0.47 / 0.60 | 1.15 | 115 | 27.0 | 1.00 | 0.43 / 1.00 | 0.06 / 0.52 / 0.13 | 0.18 / 0.24 | 0.00 | 1.00 / 0.40 / 0.03 | 1.00 / 0.40 / 0.04 |
| `dark_age` | 300 | 5 | 2.33 / 2.69 | 0.50 / 0.60 | 1.11 | 114 | 41.0 | 1.00 | 0.65 / 1.00 | 0.10 / 0.89 / 0.15 | 0.22 / 0.31 | 0.00 | 1.00 / 0.42 / 0.06 | 1.00 / 0.45 / 0.01 |
| `frontier_colonies` | 10 | 2.5 | 1.66 / 2.26 | 0.51 / 0.73 | 1.00 | 74 | 0.0 | - | - | - | 0.11 / 0.18 | 0.00 | - | - |
| `frontier_colonies` | 50 | 2 | 1.21 / 1.85 | 0.64 / 0.90 | 1.23 | 84 | 5.0 | 0.40 | 0.05 / 0.14 | 0.01 / 0.09 / 0.05 | 0.20 / 0.26 | 0.00 | 0.36 / 0.00 / 0.00 | 0.36 / 0.00 / 0.01 |
| `frontier_colonies` | 100 | 3 | 1.21 / 2.51 | 0.50 / 0.90 | 1.24 | 103 | 6.0 | 1.00 | 0.31 / 0.76 | 0.02 / 0.86 / 0.19 | 0.18 / 0.24 | 0.00 | 1.00 / 0.19 / 0.02 | 1.00 / 0.24 / 0.02 |
| `frontier_colonies` | 200 | 3 | 1.49 / 2.47 | 0.52 / 0.81 | 1.27 | 99 | 13.0 | 1.00 | 0.43 / 1.00 | 0.05 / 0.67 / 0.14 | 0.20 / 0.26 | 0.00 | 1.00 / 0.36 / 0.04 | 1.00 / 0.31 / 0.04 |
| `frontier_colonies` | 300 | 3 | 2.17 / 2.67 | 0.45 / 0.52 | 1.20 | 92 | 8.0 | 1.00 | 1.00 / 1.00 | 0.10 / 0.74 / 0.14 | 0.20 / 0.22 | 0.00 | 1.00 / 0.55 / 0.05 | 1.00 / 0.36 / 0.04 |
| `free_cities` | 10 | 3.5 | 2.00 / 2.88 | 0.43 / 0.57 | 1.00 | 82 | 60.0 | - | - | - | 0.13 / 0.16 | 0.00 | - | - |
| `free_cities` | 50 | 3.5 | 2.28 / 2.58 | 0.50 / 0.57 | 1.20 | 85 | 15.0 | 0.82 | 0.14 / 0.43 | 0.02 / 0.35 / 0.07 | 0.15 / 0.18 | 0.00 | 0.46 / 0.04 / 0.01 | 0.82 / 0.14 / 0.01 |
| `free_cities` | 100 | 4 | 2.28 / 2.58 | 0.50 / 0.57 | 1.25 | 87 | 18.0 | 1.00 | 0.21 / 0.43 | 0.03 / 0.36 / 0.07 | 0.14 / 0.18 | 0.00 | 1.00 / 0.14 / 0.01 | 1.00 / 0.14 / 0.01 |
| `free_cities` | 200 | 4 | 1.85 / 2.52 | 0.54 / 0.71 | 1.31 | 90 | 12.0 | 1.00 | 0.29 / 0.57 | 0.04 / 0.76 / 0.14 | 0.13 / 0.19 | 0.00 | 1.00 / 0.25 / 0.03 | 1.00 / 0.21 / 0.03 |
| `free_cities` | 300 | 4 | 2.28 / 2.93 | 0.50 / 0.57 | 1.28 | 95 | 16.0 | 1.00 | 0.32 / 0.57 | 0.05 / 0.75 / 0.11 | 0.13 / 0.17 | 0.00 | 1.00 / 0.32 / 0.03 | 1.00 / 0.29 / 0.03 |
| `shattered_provinces` | 10 | 8 | 3.81 / 5.30 | 0.29 / 0.40 | 1.00 | 299 | 340.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `shattered_provinces` | 50 | 7 | 3.25 / 4.09 | 0.32 / 0.48 | 1.23 | 282 | 77.5 | 0.84 | 0.25 / 0.69 | 0.01 / 0.64 / 0.06 | 0.20 / 0.26 | 0.00 | 0.77 / 0.19 / 0.01 | 0.70 / 0.25 / 0.01 |
| `shattered_provinces` | 100 | 7.5 | 3.37 / 4.33 | 0.31 / 0.38 | 1.22 | 319 | 66.0 | 1.00 | 0.51 / 0.73 | 0.03 / 1.14 / 0.10 | 0.15 / 0.21 | 0.00 | 1.00 / 0.48 / 0.01 | 1.00 / 0.49 / 0.01 |
| `shattered_provinces` | 200 | 9 | 4.06 / 4.53 | 0.29 / 0.38 | 1.24 | 345 | 77.0 | 1.00 | 0.67 / 0.92 | 0.05 / 1.49 / 0.07 | 0.18 / 0.23 | 0.00 | 1.00 / 0.53 / 0.03 | 1.00 / 0.60 / 0.05 |
| `shattered_provinces` | 300 | 7 | 3.18 / 4.84 | 0.29 / 0.48 | 1.14 | 364 | 173.0 | 1.00 | 0.79 / 0.98 | 0.08 / 2.19 / 0.15 | 0.21 / 0.26 | 0.00 | 1.00 / 0.70 / 0.03 | 1.00 / 0.73 / 0.04 |
| `daggerfall_classic` | 10 | 6.5 | 2.61 / 3.70 | 0.37 / 0.49 | 1.00 | 582 | 150.0 | - | - | - | 0.11 / 0.13 | 0.00 | - | - |
| `daggerfall_classic` | 50 | 8 | 3.08 / 4.28 | 0.33 / 0.51 | 1.24 | 729 | 275.0 | 1.00 | 0.49 / 0.83 | 0.01 / 1.75 / 0.10 | 0.15 / 0.20 | 0.00 | 0.94 / 0.36 / 0.01 | 0.93 / 0.42 / 0.01 |
| `daggerfall_classic` | 100 | 9 | 2.87 / 4.90 | 0.33 / 0.54 | 1.21 | 830 | 150.0 | 1.00 | 0.71 / 1.00 | 0.03 / 2.66 / 0.13 | 0.14 / 0.16 | 0.00 | 1.00 / 0.67 / 0.01 | 1.00 / 0.66 / 0.02 |
| `daggerfall_classic` | 200 | 11 | 4.72 / 5.76 | 0.31 / 0.39 | 1.20 | 822 | 314.0 | 1.00 | 0.89 / 1.00 | 0.05 / 2.48 / 0.12 | 0.14 / 0.16 | 0.00 | 1.00 / 0.80 / 0.04 | 1.00 / 0.82 / 0.02 |
| `daggerfall_classic` | 300 | 9.5 | 4.20 / 5.78 | 0.26 / 0.33 | 1.21 | 827 | 436.0 | 1.00 | 0.99 / 1.00 | 0.07 / 2.46 / 0.13 | 0.16 / 0.18 | 0.00 | 1.00 / 0.87 / 0.07 | 1.00 / 0.88 / 0.02 |

### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

| Preset | Great realm broke | One rose | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 of 10 | 0 of 10 | 4.5 | 1.42 | 363 | 81 | 238 | 36 | 88.5 | 34.5 | 432 | 356 (96%) |
| `dark_age` | 2 of 10 | 0 of 10 | 2 | 1.36 | 109 | 24 | 45.5 | 9 | 46.5 | 2 | 214 | 172.5 (99%) |
| `frontier_colonies` | 4 of 10 | 0 of 10 | 2 | 1.43 | 51 | 12.5 | 43 | 4.5 | 30.5 | 1.5 | 157 | 129 (93%) |
| `free_cities` | 0 of 10 | 0 of 10 | 2 | 1.55 | 40.5 | 9.5 | 19 | 5 | 45 | 0 | 116 | 130.5 (98%) |
| `shattered_provinces` | 0 of 10 | 2 of 10 | 5 | 1.34 | 551.5 | 127 | 307.5 | 52 | 105 | 22.5 | 613.5 | 424.5 (96%) |
| `daggerfall_classic` | 2 of 10 | 0 of 10 | 5.5 | 1.34 | 1092.5 | 176 | 1082 | 64.5 | 179.5 | 62.5 | 1179 | 922.5 (97%) |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

## F. C23, cloud R: a small realm's roads up, with the per-realm Rise and fall measure

**What changed in the measure.** Run E's "One rose" column reads only the world's top share at years 10, 50, 100,
200 and 300 going from under 0.25 to over 0.4, so it cannot see a realm that replaces a larger one (a three-realm
world, an old empire's successor) or a rise that peaks between two checkpoints. The new column **One rose (realm)**
(`world_vitality.py` `realm_rises`, `RISE_*`) follows each realm by name through every decade of the same year-300
run (`chronicle_cli --realms-every`, output only, no extra simulation): a realm rose when it held towns but under
0.25 of all held towns at some decade and over 0.40 at two decades running later (dominance held for at least ten
years, so a one-decade flash does not count). The denser checkpoints are used for this table only. "Rose to the
top" is the looser reading (under 0.25, later the single largest realm for two decades). A preset has **enough
realms** for the target when its median realm count at year 10 is at least 4: with four or more realms an even split
gives each at most a quarter, so "under 0.25" is an ordinary realm and "over 0.4" a real climb; with three, a realm
under a quarter is already a marked underdog (reported, not held). The count is read from the run itself, so a
preset near the line (dark_age: 3 in run E, 4 in some runs since) can change side. The old column is kept.

**Before (run E's code, the new measure; `--no-probes`, 237 s on 4 cores).** By this measure small realms already
rose often: old_empire 8, dark_age 2, frontier_colonies 9, free_cities 4, shattered_provinces 6, daggerfall_classic
4 of 10. Nearly all of it came from two roads: an old empire breaking into successors, and a colony gathering the
frontier's free holds and its neighbours by conquest; nothing pulled a riser back except breaking up. Run E's "3 of
60" was the checkpoint measure's blind spot, not the world.

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms |
| --- | ---: | ---: | ---: | ---: | :---: |
| `old_empire` | 10 of 10 | 0 of 10 | 8 of 10 | 10 of 10 | yes |
| `dark_age` | 2 of 10 | 0 of 10 | 2 of 10 | 2 of 10 | no |
| `frontier_colonies` | 5 of 10 | 0 of 10 | 9 of 10 | 9 of 10 | yes |
| `free_cities` | 1 of 10 | 0 of 10 | 4 of 10 | 4 of 10 | yes |
| `shattered_provinces` | 1 of 10 | 1 of 10 | 6 of 10 | 10 of 10 | yes |
| `daggerfall_classic` | 4 of 10 | 2 of 10 | 4 of 10 | 10 of 10 | yes |

**The roads up and their loops back** (`politics.model = living` only, `Params::politics_living`; classic and v2
goldens byte-identical; `chronicle/src/sys_politics.cpp` "Roads up", `apply.cpp` `apply_league`, `OP_SIEGE`,
`OP_SUCCEED`, `OP_MAKE_PEACE`):

1. **Leagues against the strongest.** When a neighbour holds over 40% of the world's towns (`kLeagueFear`) and twice
   this realm's share, its ruler may call a league with another of the threat's smaller neighbours (6% a month for an
   ordinary temper; Bold, Hot and Ambitious rulers sooner, Kind ones later; a grudge against the threat's ruler
   doubles it). `OP_LEAGUE` binds every member to every other (`TK_LEAGUE` treaties) and records `EK_ALLIANCE_CALL`
   naming the threat and its share, caused by the threat's latest war. Members send men to each other's walls when
   the threat besieges one of them (up to three times the defence), weigh their joint people when they make war on
   it (twice as likely), deter it from attacking them, and answer a partner's war on it once together they
   outnumber it (the war's cause is the league). *Loop back:* a league forms against whoever grows, the riser
   included; it disbands under 30% (`kLeagueEase`); and a realm over 40% (`kResentShare`) sees its own towns rise
   more often, by twice the square of its share over 0.40 (spared: the strong imperial court, as it is spared most
   uprisings).
2. **A conquest's momentum.** A capture moves the town's share of the loser's treasury to the victor (it pays the
   next host) and lifts the victor's legitimacy by 0.02, tapering to nothing at 40% of the world's towns
   (`kMomentumLift`, `kMomentumCeiling`); legitimacy widens the court and, through 3, makes war likelier. *Loop
   back:* every town adds admin load, an overstretched court frays and its far towns rise. (Lifting cohesion too
   shielded great realms from their uprisings and cost the convergence band.)
3. **An able or beloved ruler.** `ruler_standing` (wits and presence above the ordinary, half the court's opinion,
   legitimacy above a half; -0.5..1) widens the court's capacity by up to half again and scales war odds by
   1 + standing. *Loop back:* rulers die; a succession costs legitimacy.
4. **Claims by marriage, and unions.** When a ruler dies, a realm bound by a marriage pact whose ruler (or the
   ruler's spouse) is the late ruler's child gains a claim (`EK_INHERITANCE` claim, caused by the succession and the
   pact; wars three times as likely); with no heir of the blood at home it takes the realm whole (`EK_INHERITANCE`
   union), unless the union would give it over 40% of the world (then only the claim). *Loop back:* a claim is spent
   at the peace that ends a war between the two; foreign towns are twice the work to rule; leagues.
5. **Rich towns hire swords.** A prosperous (0.6+) trading town (tier 2+, with caravans) of a realm not yet feared
   adds up to half its own levy again, at its own cost. *Loop back:* upkeep drains the treasury; a feared realm's
   towns stop paying.
6. **A breakaway that keeps going.** A realm that rose against another and takes a town from it gains twice the
   momentum and a claim on its old lord. *Loop back:* as 1, 2 and 4.

Every road is shown firing with its cause in `chronicle/tests/rise_test.cpp` (`tests/rise.sh`, run_m1 section
(4h)); in the living world it checks (daggerfall_classic seed 1, 300 years: 70 leagues formed, 161 wars declared
for a league, 2 claims and 2 unions by marriage), for example:

```
#36681 WAR       the Duchy of Corunias declares war on the Empire of Zanilstead
#34430 LEAGUE    the Free League of Bramidor and the Duchy of Corunias league against the Empire of Zanilstead, who holds 43% of the towns (2 realms)
```

and a union in free_cities seed 2 (`chronicle_cli --why e26752`):

```
#26752 [y265 m01] UNION     the Principality of Fenunven inherits the Empire of Caeliias (3 settlements) through Brana of Morumund, child of Cedric of Yregard
#26751 [y265 m01] DEATH     Cedric of Yregard (ruler) dies aged 61 at Elorthas
```

**Tuning, in short** (quick soaks of 20 seeds, year 300 only): a league that formed at 0.30-0.35 stopped most
rises before they happened (15-30%) and, when its members marched on a stronger threat, fed it their towns (calls
to arms now wait until the league outnumbers the threat, and respect the share cap); momentum on cohesion and
whole-levy hired swords let great realms keep everything (convergence misses); resentment at 0.45-0.50 let a
frontier colony or a dark-age kingdom hold 0.8 of the world for a century. Ten seeds swing a preset's rise count
by about two either way; 20-seed checks of the final rules gave old_empire 75%, dark_age 55%, frontier_colonies
90%, free_cities 60%, shattered_provinces 20%, daggerfall_classic 20%.

**After (this branch; full soak with the four small and big causes, 729 s on 4 cores).** All six presets stay
within every band of section 4.2. One rose (realm): old_empire 8, dark_age 3, frontier_colonies 10, free_cities 6,
shattered_provinces 3, daggerfall_classic 2 of 10. Against the target (a rise in a quarter to a half of runs where
there are enough realms) dark_age and shattered_provinces are in it; free_cities is just over (6); old_empire and
frontier_colonies were over before and stay over (their rises are an empire's successors and a colony's conquests,
which the new loops pull back down but do not prevent); daggerfall_classic is under (2; 20 seeds of the same rules
gave 20%). **The target is not met in every preset.** Rises now come with named causes, and every riser meets a
loop back: wars rose by a fifth to three quarters and captures by a sixth to four fifths in the four presets with
few realms (unchanged in shattered_provinces and daggerfall_classic), and no preset converges.

Old Empire opens differently: an empire without the strong court (two worlds in three) is resented from the start
and breaks within its first decade (year 10: median 9.5 realms, top share 0.69, against 4 and 0.82 in run E); run E
had most of them broken by year 50. The strong court is spared (`strong`, as it is spared most uprisings). If the
owner wants every old empire to rule its first century, spare the opening map's first realm within
`kImperialMandateTicks` as well (tried: daggerfall's first realm then ran away in one seed of twenty).

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 9.5 | 1.23 / 2.08 | 0.69 / 0.90 | 1.00 | 248 | 10.0 | - | - | - | 0.12 / 0.15 | 0.00 | - | - |
| `old_empire` | 50 | 5 | 1.05 / 2.59 | 0.46 / 0.97 | 1.13 | 255 | 27.5 | 1.00 | 0.54 / 1.00 | 0.01 / 1.34 / 0.11 | 0.15 / 0.19 | 0.00 | 0.96 / 0.38 / 0.01 | 1.00 / 0.50 / 0.01 |
| `old_empire` | 100 | 5.5 | 1.11 / 3.51 | 0.40 / 0.95 | 1.05 | 315 | 16.0 | 1.00 | 0.89 / 1.00 | 0.07 / 1.56 / 0.10 | 0.14 / 0.19 | 0.00 | 1.00 / 0.78 / 0.04 | 1.00 / 0.84 / 0.04 |
| `old_empire` | 200 | 6 | 1.95 / 3.55 | 0.41 / 0.68 | 0.95 | 317 | 228.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.30 / 0.14 | 0.15 / 0.20 | 0.00 | 1.00 / 0.99 / 0.07 | 1.00 / 0.91 / 0.06 |
| `old_empire` | 300 | 6.5 | 1.92 / 4.37 | 0.34 / 0.68 | 0.86 | 307 | 191.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.29 / 0.15 | 0.17 / 0.24 | 0.00 | 1.00 / 1.00 / 0.04 | 1.00 / 0.86 / 0.07 |
| `dark_age` | 10 | 4 | 1.83 / 2.92 | 0.45 / 0.65 | 1.00 | 124 | 20.0 | - | - | - | 0.13 / 0.17 | 0.00 | - | - |
| `dark_age` | 50 | 3.5 | 1.92 / 2.44 | 0.47 / 0.60 | 1.10 | 106 | 10.0 | 0.93 | 0.15 / 0.35 | 0.01 / 0.47 / 0.10 | 0.18 / 0.23 | 0.00 | 0.80 / 0.05 / 0.01 | 0.60 / 0.12 / 0.01 |
| `dark_age` | 100 | 3 | 1.83 / 2.63 | 0.50 / 0.65 | 1.09 | 122 | 18.0 | 1.00 | 0.38 / 0.75 | 0.04 / 0.53 / 0.08 | 0.15 / 0.22 | 0.00 | 1.00 / 0.20 / 0.02 | 1.00 / 0.30 / 0.03 |
| `dark_age` | 200 | 3 | 2.15 / 2.94 | 0.40 / 0.60 | 0.93 | 130 | 23.0 | 1.00 | 0.68 / 1.00 | 0.10 / 0.81 / 0.15 | 0.16 / 0.28 | 0.00 | 1.00 / 0.55 / 0.09 | 1.00 / 0.50 / 0.06 |
| `dark_age` | 300 | 3 | 1.92 / 2.90 | 0.40 / 0.60 | 0.89 | 128 | 11.0 | 1.00 | 0.88 / 1.00 | 0.10 / 0.81 / 0.10 | 0.21 / 0.28 | 0.00 | 1.00 / 0.68 / 0.09 | 1.00 / 0.70 / 0.07 |
| `frontier_colonies` | 10 | 5 | 2.43 / 3.59 | 0.40 / 0.53 | 1.00 | 149 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `frontier_colonies` | 50 | 3 | 1.85 / 2.30 | 0.55 / 0.68 | 1.20 | 153 | 35.0 | 0.95 | 0.36 / 0.82 | 0.01 / 0.66 / 0.18 | 0.18 / 0.23 | 0.00 | 0.64 / 0.18 / 0.01 | 0.95 / 0.36 / 0.01 |
| `frontier_colonies` | 100 | 3.5 | 1.69 / 2.57 | 0.54 / 0.71 | 1.16 | 181 | 32.0 | 1.00 | 0.68 / 1.00 | 0.05 / 1.15 / 0.20 | 0.17 / 0.21 | 0.00 | 1.00 / 0.59 / 0.03 | 1.00 / 0.54 / 0.04 |
| `frontier_colonies` | 200 | 4 | 1.69 / 2.87 | 0.45 / 0.71 | 1.04 | 174 | 16.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.29 / 0.25 | 0.16 / 0.25 | 0.00 | 1.00 / 0.82 / 0.05 | 1.00 / 0.91 / 0.03 |
| `frontier_colonies` | 300 | 4 | 1.77 / 2.75 | 0.46 / 0.68 | 0.89 | 175 | 44.0 | 1.00 | 1.00 / 1.00 | 0.12 / 1.03 / 0.18 | 0.20 / 0.22 | 0.00 | 1.00 / 1.00 / 0.06 | 1.00 / 1.00 / 0.07 |
| `free_cities` | 10 | 4.5 | 2.88 / 3.32 | 0.39 / 0.43 | 1.00 | 120 | 50.0 | - | - | - | 0.12 / 0.13 | 0.00 | - | - |
| `free_cities` | 50 | 4 | 2.33 / 3.16 | 0.43 / 0.57 | 1.06 | 104 | 40.0 | 1.00 | 0.36 / 0.64 | 0.02 / 0.81 / 0.07 | 0.15 / 0.18 | 0.00 | 0.68 / 0.14 / 0.01 | 0.82 / 0.32 / 0.02 |
| `free_cities` | 100 | 4 | 2.00 / 2.84 | 0.46 / 0.64 | 0.96 | 112 | 16.0 | 1.00 | 0.50 / 0.71 | 0.03 / 0.84 / 0.14 | 0.10 / 0.15 | 0.00 | 1.00 / 0.29 / 0.02 | 1.00 / 0.39 / 0.02 |
| `free_cities` | 200 | 4 | 1.85 / 2.80 | 0.43 / 0.64 | 0.90 | 105 | 17.0 | 1.00 | 0.57 / 0.86 | 0.11 / 0.79 / 0.11 | 0.13 / 0.19 | 0.00 | 1.00 / 0.29 / 0.05 | 1.00 / 0.57 / 0.07 |
| `free_cities` | 300 | 3.5 | 2.09 / 2.80 | 0.46 / 0.64 | 0.91 | 102 | 13.0 | 1.00 | 0.71 / 0.93 | 0.11 / 0.67 / 0.14 | 0.17 / 0.22 | 0.00 | 1.00 / 0.46 / 0.06 | 1.00 / 0.64 / 0.06 |
| `shattered_provinces` | 10 | 8 | 3.83 / 4.88 | 0.31 / 0.35 | 1.00 | 501 | 520.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `shattered_provinces` | 50 | 7 | 2.64 / 4.00 | 0.32 / 0.52 | 1.15 | 346 | 130.0 | 0.99 | 0.39 / 0.60 | 0.01 / 0.62 / 0.07 | 0.16 / 0.20 | 0.00 | 0.73 / 0.32 / 0.01 | 0.74 / 0.35 / 0.01 |
| `shattered_provinces` | 100 | 6.5 | 1.94 / 3.78 | 0.36 / 0.62 | 1.12 | 386 | 78.0 | 1.00 | 0.74 / 0.83 | 0.04 / 0.81 / 0.07 | 0.15 / 0.17 | 0.00 | 1.00 / 0.56 / 0.02 | 1.00 / 0.65 / 0.03 |
| `shattered_provinces` | 200 | 8.5 | 3.78 / 4.66 | 0.32 / 0.38 | 0.99 | 417 | 244.0 | 1.00 | 0.94 / 1.00 | 0.06 / 1.36 / 0.08 | 0.18 / 0.21 | 0.00 | 1.00 / 0.77 / 0.03 | 1.00 / 0.75 / 0.03 |
| `shattered_provinces` | 300 | 7 | 3.36 / 4.35 | 0.33 / 0.44 | 0.83 | 386 | 211.0 | 1.00 | 1.00 / 1.00 | 0.09 / 1.56 / 0.09 | 0.20 / 0.22 | 0.00 | 1.00 / 0.93 / 0.05 | 1.00 / 0.86 / 0.03 |
| `daggerfall_classic` | 10 | 7 | 2.88 / 4.26 | 0.34 / 0.49 | 1.00 | 929 | 200.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `daggerfall_classic` | 50 | 9 | 3.36 / 4.17 | 0.37 / 0.42 | 1.13 | 952 | 320.0 | 1.00 | 0.67 / 1.00 | 0.01 / 1.85 / 0.13 | 0.15 / 0.19 | 0.00 | 0.97 / 0.51 / 0.01 | 1.00 / 0.61 / 0.01 |
| `daggerfall_classic` | 100 | 11 | 2.49 / 5.47 | 0.29 / 0.59 | 1.08 | 1072 | 234.0 | 1.00 | 0.91 / 1.00 | 0.04 / 2.13 / 0.14 | 0.12 / 0.14 | 0.00 | 1.00 / 0.66 / 0.03 | 1.00 / 0.77 / 0.02 |
| `daggerfall_classic` | 200 | 8 | 3.56 / 5.23 | 0.26 / 0.42 | 0.89 | 954 | 333.0 | 1.00 | 1.00 / 1.00 | 0.06 / 2.09 / 0.13 | 0.15 / 0.17 | 0.00 | 1.00 / 0.89 / 0.05 | 1.00 / 0.99 / 0.03 |
| `daggerfall_classic` | 300 | 8.5 | 2.21 / 5.20 | 0.32 / 0.61 | 0.75 | 887 | 478.0 | 1.00 | 1.00 / 1.00 | 0.07 / 1.40 / 0.10 | 0.18 / 0.20 | 0.00 | 1.00 / 0.99 / 0.05 | 1.00 / 0.99 / 0.04 |

### Rise and fall


Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

One rose (realm) follows each realm by name through every decade: it held settlements but under 0.25 of them at some decade and over 0.40 at 2 decades running later; rose to the top: under 0.25, later the single largest realm (2 decades running). Presets with enough realms (median realms at year 10 >= 4) aim for a rise in 25% to 50% of runs (`world_vitality.py` RISE_*).

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 9 of 10 | 0 of 10 | 8 of 10 | 10 of 10 | yes | 5.5 | 1.33 | 576 | 121 | 486.5 | 52.5 | 91.5 | 23.5 | 607.5 | 422.5 (97%) |
| `dark_age` | 2 of 10 | 0 of 10 | 3 of 10 | 6 of 10 | yes | 2 | 1.31 | 113 | 39.5 | 74.5 | 16 | 42.5 | 2 | 271 | 211.5 (97%) |
| `frontier_colonies` | 4 of 10 | 0 of 10 | 10 of 10 | 10 of 10 | yes | 3 | 1.35 | 223 | 45.5 | 186.5 | 15.5 | 50.5 | 7 | 319.5 | 232.5 (96%) |
| `free_cities` | 0 of 10 | 0 of 10 | 6 of 10 | 6 of 10 | yes | 2 | 1.42 | 78 | 20.5 | 35.5 | 7 | 45.5 | 0 | 147.5 | 142.5 (97%) |
| `shattered_provinces` | 1 of 10 | 0 of 10 | 3 of 10 | 10 of 10 | yes | 4 | 1.28 | 620 | 165 | 427 | 64 | 101.5 | 31.5 | 769 | 471 (97%) |
| `daggerfall_classic` | 2 of 10 | 1 of 10 | 2 of 10 | 10 of 10 | yes | 5 | 1.26 | 1293.5 | 201 | 1549 | 77.5 | 151 | 62 | 1559 | 1054.5 (97%) |

### Verdict


## G. cloud R, plots alone (before the roads up): the claimant probe, a plot against a ruler at year 5

Run 2026-12-21 on this branch, `--set politics.model=living --set economy.model=living`, 6 presets x 10 seeds x 300
years. New since run E: `OP_P_PLOT` (SIM_CONTRACT §20.12) and a fifth cause, the claimant probe
(`CLAIMANT_SCRIPT` in the tool): at year 5 the first town's realm's most famous office holder is taken over
(`lord_s1`), backs the claimant most willing to stand (`claimant_s1`), tries to win four of the court (two by
persuasion, two with a gift of 2000 cp; `court_s1` names the most willing), strikes for the seat half a year later,
else calls a rising, and leaves at year 6. A plot that overturns a ruler is a big cause, so the probe is listed in
`BIG_PROBES` and held to the extremes as the ruler probe is (at year 100 the ensemble keeps at least 1.6 effective
realms, stays under 0.85 top share, and population moves by no more than a quarter).

Verdict: **all 6 presets within every band**, the claimant probe included. At year 100 the claimant's year has changed
who rules in every preset (median 1.00 of the realms by towns held) and moved 14-75% of the realm map (median by
preset: old_empire 0.62, dark_age 0.22, frontier_colonies 0.70, free_cities 0.14, shattered_provinces 0.46,
daggerfall_classic 0.75), while population moves 1.4-2.8% (median); the ensemble's mean effective realms with the
probe stay within 0.4 of the untouched run's (old_empire 3.09 vs 3.06, frontier_colonies 2.83 vs 2.44, the largest
move) and the top share within 0.1.

What the probe's lord met at years 5-6 (`chronicle_cli --years 7 --min-importance 0`, the same 10 seeds; "other": no
strike or rising came of it, and an unrelated rising elsewhere shows in the window): a lord of standing 2 with a
handful of friends does not take a cohesive realm's seat; most strikes are crushed and the lord goes to prison for a
year, a few are betrayed by someone they sounded out, and once a cruel ruler hanged the plot's leader. A coup needs
the court (PL2 in `game/world/realm/tests/test_plot_live.gd` wins one in a small realm; `plots_test` with a weakened
realm). No probe run in this soak ended in a coup.

```
old_empire {'crushed / prison': 5, 'no strike (refused or plot still standing)': 2, 'other': 3}
dark_age {'crushed / prison': 4, 'betrayed / prison': 2, 'no strike (refused or plot still standing)': 2, 'other': 1, 'betrayed / gallows': 1}
frontier_colonies {'no strike (refused or plot still standing)': 6, 'betrayed / prison': 1, 'other': 2, 'crushed / prison': 1}
free_cities {'crushed / prison': 2, 'no strike (refused or plot still standing)': 7, 'betrayed / prison': 1}
shattered_provinces {'no strike (refused or plot still standing)': 3, 'betrayed / prison': 2, 'crushed / prison': 3, 'other': 1, 'uncovered by the court / prison': 1}
daggerfall_classic {'crushed / prison': 7, 'betrayed / prison': 2, 'uncovered by the court / prison': 1}
```

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`, claimant `--players /tmp/world_vitality_claimant.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) | Claimant's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4 | 1.23 / 1.44 | 0.82 / 0.90 | 1.00 | 220 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `old_empire` | 50 | 6.5 | 1.16 / 4.24 | 0.38 / 0.93 | 1.13 | 245 | 20.0 | 1.00 | 0.61 / 0.85 | 0.02 / 1.83 / 0.11 | 0.16 / 0.18 | 0.00 | 0.95 / 0.42 / 0.01 | 0.97 / 0.39 / 0.01 | 0.70 / 0.35 / 0.01 |
| `old_empire` | 100 | 5 | 1.16 / 3.25 | 0.45 / 0.93 | 1.09 | 295 | 18.0 | 1.00 | 0.81 / 1.00 | 0.04 / 1.27 / 0.10 | 0.15 / 0.16 | 0.00 | 1.00 / 0.69 / 0.02 | 1.00 / 0.56 / 0.03 | 1.00 / 0.62 / 0.02 |
| `old_empire` | 200 | 6.5 | 2.93 / 4.45 | 0.35 / 0.45 | 0.93 | 318 | 109.0 | 1.00 | 0.97 / 1.00 | 0.08 / 2.03 / 0.23 | 0.16 / 0.19 | 0.00 | 1.00 / 0.81 / 0.03 | 1.00 / 0.71 / 0.04 | 1.00 / 0.81 / 0.05 |
| `old_empire` | 300 | 6.5 | 3.21 / 3.67 | 0.40 / 0.47 | 0.87 | 308 | 149.0 | 1.00 | 1.00 / 1.00 | 0.14 / 2.12 / 0.23 | 0.19 / 0.20 | 0.00 | 1.00 / 0.89 / 0.09 | 1.00 / 0.94 / 0.09 | 1.00 / 1.00 / 0.06 |
| `dark_age` | 10 | 3 | 1.83 / 2.80 | 0.45 / 0.65 | 1.00 | 120 | 0.0 | - | - | - | 0.13 / 0.15 | 0.00 | - | - | - |
| `dark_age` | 50 | 3 | 1.83 / 2.37 | 0.50 / 0.65 | 1.12 | 101 | 7.5 | 0.97 | 0.15 / 0.40 | 0.01 / 0.34 / 0.10 | 0.18 / 0.20 | 0.00 | 0.60 / 0.08 / 0.01 | 0.47 / 0.15 / 0.00 | 0.60 / 0.05 / 0.01 |
| `dark_age` | 100 | 3 | 2.06 / 2.53 | 0.45 / 0.60 | 1.08 | 120 | 12.0 | 1.00 | 0.30 / 0.75 | 0.04 / 0.55 / 0.10 | 0.17 / 0.20 | 0.00 | 1.00 / 0.10 / 0.02 | 1.00 / 0.28 / 0.02 | 1.00 / 0.22 / 0.01 |
| `dark_age` | 200 | 5 | 2.56 / 2.96 | 0.45 / 0.55 | 0.95 | 136 | 14.0 | 1.00 | 0.57 / 0.90 | 0.11 / 0.65 / 0.12 | 0.18 / 0.26 | 0.00 | 1.00 / 0.28 / 0.05 | 1.00 / 0.40 / 0.05 | 1.00 / 0.33 / 0.05 |
| `dark_age` | 300 | 4.5 | 2.27 / 3.10 | 0.45 / 0.60 | 0.85 | 126 | 12.0 | 1.00 | 0.70 / 1.00 | 0.14 / 0.86 / 0.17 | 0.20 / 0.28 | 0.00 | 1.00 / 0.38 / 0.05 | 1.00 / 0.57 / 0.11 | 1.00 / 0.50 / 0.05 |
| `frontier_colonies` | 10 | 5 | 2.43 / 3.63 | 0.40 / 0.53 | 1.00 | 144 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - | - |
| `frontier_colonies` | 50 | 4 | 1.15 / 2.37 | 0.57 / 0.93 | 1.19 | 146 | 30.0 | 0.88 | 0.45 / 0.86 | 0.01 / 1.14 / 0.21 | 0.17 / 0.20 | 0.00 | 0.62 / 0.27 / 0.01 | 0.71 / 0.38 / 0.01 | 0.43 / 0.27 / 0.00 |
| `frontier_colonies` | 100 | 3 | 1.24 / 2.52 | 0.52 / 0.89 | 1.19 | 184 | 40.0 | 1.00 | 0.88 / 1.00 | 0.05 / 1.12 / 0.21 | 0.17 / 0.21 | 0.00 | 1.00 / 0.82 / 0.04 | 1.00 / 0.70 / 0.04 | 1.00 / 0.70 / 0.03 |
| `frontier_colonies` | 200 | 3 | 1.84 / 2.64 | 0.48 / 0.68 | 1.05 | 186 | 15.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.24 / 0.20 | 0.17 / 0.24 | 0.00 | 1.00 / 0.73 / 0.08 | 1.00 / 0.95 / 0.05 | 1.00 / 0.62 / 0.05 |
| `frontier_colonies` | 300 | 3.5 | 1.85 / 2.83 | 0.46 / 0.64 | 1.02 | 158 | 17.0 | 1.00 | 1.00 / 1.00 | 0.13 / 1.00 / 0.16 | 0.19 / 0.26 | 0.00 | 1.00 / 0.82 / 0.08 | 1.00 / 0.98 / 0.06 | 1.00 / 0.62 / 0.10 |
| `free_cities` | 10 | 4 | 2.33 / 3.02 | 0.43 / 0.57 | 1.00 | 109 | 50.0 | - | - | - | 0.12 / 0.16 | 0.00 | - | - | - |
| `free_cities` | 50 | 4 | 1.88 / 2.84 | 0.50 / 0.71 | 1.11 | 97 | 17.5 | 0.64 | 0.21 / 0.29 | 0.01 / 0.34 / 0.07 | 0.14 / 0.15 | 0.00 | 0.25 / 0.00 / 0.01 | 0.64 / 0.21 / 0.01 | 0.36 / 0.00 / 0.00 |
| `free_cities` | 100 | 4 | 1.88 / 2.69 | 0.46 / 0.71 | 1.13 | 102 | 12.0 | 1.00 | 0.32 / 0.43 | 0.03 / 0.65 / 0.14 | 0.10 / 0.20 | 0.00 | 1.00 / 0.21 / 0.01 | 1.00 / 0.25 / 0.02 | 1.00 / 0.14 / 0.03 |
| `free_cities` | 200 | 4 | 2.58 / 3.02 | 0.43 / 0.50 | 1.23 | 103 | 19.0 | 1.00 | 0.39 / 0.57 | 0.08 / 0.86 / 0.11 | 0.10 / 0.17 | 0.00 | 1.00 / 0.25 / 0.05 | 1.00 / 0.36 / 0.06 | 1.00 / 0.18 / 0.02 |
| `free_cities` | 300 | 4 | 2.58 / 2.97 | 0.43 / 0.50 | 1.16 | 104 | 15.0 | 1.00 | 0.32 / 0.57 | 0.06 / 0.67 / 0.14 | 0.17 / 0.21 | 0.00 | 1.00 / 0.29 / 0.03 | 1.00 / 0.32 / 0.04 | 1.00 / 0.21 / 0.03 |
| `shattered_provinces` | 10 | 9 | 4.65 / 5.70 | 0.27 / 0.31 | 1.00 | 484 | 550.0 | - | - | - | 0.11 / 0.13 | 0.00 | - | - | - |
| `shattered_provinces` | 50 | 6 | 3.31 / 3.89 | 0.34 / 0.42 | 1.13 | 372 | 162.5 | 1.00 | 0.40 / 0.62 | 0.02 / 0.95 / 0.08 | 0.17 / 0.18 | 0.00 | 0.99 / 0.23 / 0.01 | 0.77 / 0.32 / 0.01 | 0.90 / 0.28 / 0.01 |
| `shattered_provinces` | 100 | 8.5 | 1.50 / 3.92 | 0.35 / 0.81 | 1.04 | 395 | 140.0 | 1.00 | 0.62 / 0.85 | 0.03 / 1.66 / 0.11 | 0.14 / 0.19 | 0.00 | 1.00 / 0.42 / 0.01 | 1.00 / 0.48 / 0.02 | 1.00 / 0.46 / 0.03 |
| `shattered_provinces` | 200 | 8 | 3.22 / 4.44 | 0.33 / 0.48 | 0.92 | 436 | 199.0 | 1.00 | 0.73 / 1.00 | 0.08 / 1.62 / 0.12 | 0.19 / 0.20 | 0.00 | 1.00 / 0.73 / 0.05 | 1.00 / 0.73 / 0.05 | 1.00 / 0.72 / 0.01 |
| `shattered_provinces` | 300 | 7 | 3.99 / 4.84 | 0.30 / 0.33 | 0.85 | 394 | 196.0 | 1.00 | 0.89 / 1.00 | 0.13 / 1.23 / 0.09 | 0.20 / 0.26 | 0.00 | 1.00 / 0.88 / 0.09 | 1.00 / 0.78 / 0.05 | 1.00 / 0.79 / 0.04 |
| `daggerfall_classic` | 10 | 6.5 | 3.13 / 3.88 | 0.34 / 0.44 | 1.00 | 861 | 210.0 | - | - | - | 0.12 / 0.15 | 0.00 | - | - | - |
| `daggerfall_classic` | 50 | 7.5 | 2.25 / 4.50 | 0.33 / 0.63 | 1.12 | 943 | 332.5 | 1.00 | 0.52 / 0.76 | 0.01 / 1.58 / 0.11 | 0.14 / 0.17 | 0.00 | 0.92 / 0.43 / 0.00 | 1.00 / 0.43 / 0.01 | 0.82 / 0.48 / 0.01 |
| `daggerfall_classic` | 100 | 10 | 1.35 / 5.20 | 0.29 / 0.86 | 1.07 | 1015 | 104.0 | 1.00 | 0.84 / 1.00 | 0.03 / 3.06 / 0.21 | 0.13 / 0.15 | 0.00 | 1.00 / 0.71 / 0.01 | 1.00 / 0.76 / 0.02 | 1.00 / 0.75 / 0.03 |
| `daggerfall_classic` | 200 | 11 | 4.27 / 6.15 | 0.25 / 0.40 | 0.94 | 944 | 333.0 | 1.00 | 0.98 / 1.00 | 0.06 / 2.60 / 0.21 | 0.15 / 0.17 | 0.00 | 1.00 / 0.88 / 0.03 | 1.00 / 0.93 / 0.01 | 1.00 / 0.88 / 0.03 |
| `daggerfall_classic` | 300 | 11 | 3.10 / 6.28 | 0.26 / 0.53 | 0.83 | 892 | 371.0 | 1.00 | 1.00 / 1.00 | 0.07 / 3.56 / 0.21 | 0.17 / 0.21 | 0.00 | 1.00 / 0.98 / 0.04 | 1.00 / 0.97 / 0.03 | 1.00 / 1.00 / 0.05 |

### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

| Preset | Great realm broke | One rose | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 of 10 | 0 of 10 | 4 | 1.31 | 438.5 | 105 | 325.5 | 51 | 92 | 51.5 | 575.5 | 389.5 (97%) |
| `dark_age` | 2 of 10 | 0 of 10 | 2.5 | 1.37 | 88.5 | 23.5 | 50.5 | 11.5 | 49 | 3.5 | 238 | 205 (98%) |
| `frontier_colonies` | 5 of 10 | 0 of 10 | 3 | 1.36 | 184.5 | 39.5 | 156.5 | 14 | 52 | 9.5 | 280.5 | 225.5 (97%) |
| `free_cities` | 1 of 10 | 0 of 10 | 1 | 1.47 | 45 | 10.5 | 19 | 4.5 | 44 | 0 | 132.5 | 138 (98%) |
| `shattered_provinces` | 1 of 10 | 1 of 10 | 4 | 1.26 | 666 | 149.5 | 437 | 52.5 | 108.5 | 33.5 | 748.5 | 497 (97%) |
| `daggerfall_classic` | 4 of 10 | 2 of 10 | 6 | 1.30 | 1306 | 198.5 | 1368 | 80.5 | 166 | 91 | 1552 | 1009.5 (97%) |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

Rise target (a small realm rose in 25% to 50% of runs; presets with enough realms):

- `old_empire`: 8 of 10, over
- `dark_age`: 3 of 10, met
- `frontier_colonies`: 10 of 10, over
- `free_cities`: 6 of 10, over
- `shattered_provinces`: 3 of 10, met
- `daggerfall_classic`: 2 of 10, under

## E. Before (C22): classic map, living politics and economy, with the player and ruler probes and the Rise and fall table

Since run D: in the living economy a town with no timber or fuel to buy rebuilds its burnt houses by hand (97-98% of
fire-burned streets rebuilt by year 300 in every preset), and the ruler probe (a ruler's war decree at year 5) is a
big cause. Owner direction 2026-12-21 says a ruler's choices may make kingdoms rise and fall, so the ruler probe is no
longer held to the small-cause blow-up band; it is held to the extremes (at year 100 the ensemble keeps at least 1.6
effective realms, stays under 0.85 top share, and population moves by no more than a quarter). Under the old rule
`frontier_colonies` would have missed: its ruler's war moved the mean effective realms at year 100 by +0.62
(3.06 against 2.44, 2.1 standard errors; run D had +0.34, 1.2 SE). All 6 presets pass the extremes.

Rise and fall reads: kingdoms fall and break often (a great realm broke in 23 of 60 runs; hundreds of wars, captures,
breakaways and successions per preset), towns recover from fire, but a small realm rarely grows into a dominant one
(3 of 60 runs). That way up is an open design gap (`docs/PC_HANDOFF.md` section 5).

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4 | 1.23 / 1.44 | 0.82 / 0.90 | 1.00 | 220 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `old_empire` | 50 | 6.5 | 1.16 / 4.24 | 0.38 / 0.93 | 1.13 | 245 | 20.0 | 1.00 | 0.61 / 0.85 | 0.02 / 1.70 / 0.10 | 0.16 / 0.18 | 0.00 | 0.95 / 0.42 / 0.01 | 0.97 / 0.39 / 0.01 |
| `old_empire` | 100 | 5 | 1.16 / 3.25 | 0.45 / 0.93 | 1.09 | 295 | 18.0 | 1.00 | 0.80 / 1.00 | 0.04 / 1.19 / 0.10 | 0.15 / 0.16 | 0.00 | 1.00 / 0.69 / 0.02 | 1.00 / 0.56 / 0.03 |
| `old_empire` | 200 | 6.5 | 2.93 / 4.45 | 0.35 / 0.45 | 0.93 | 318 | 109.0 | 1.00 | 0.90 / 1.00 | 0.07 / 2.03 / 0.21 | 0.16 / 0.19 | 0.00 | 1.00 / 0.81 / 0.03 | 1.00 / 0.71 / 0.04 |
| `old_empire` | 300 | 6.5 | 3.21 / 3.67 | 0.40 / 0.47 | 0.87 | 308 | 149.0 | 1.00 | 1.00 / 1.00 | 0.13 / 1.93 / 0.23 | 0.19 / 0.20 | 0.00 | 1.00 / 0.89 / 0.09 | 1.00 / 0.94 / 0.09 |
| `dark_age` | 10 | 3 | 1.83 / 2.80 | 0.45 / 0.65 | 1.00 | 120 | 0.0 | - | - | - | 0.13 / 0.15 | 0.00 | - | - |
| `dark_age` | 50 | 3 | 1.83 / 2.37 | 0.50 / 0.65 | 1.12 | 101 | 7.5 | 0.85 | 0.15 / 0.40 | 0.01 / 0.34 / 0.07 | 0.18 / 0.20 | 0.00 | 0.60 / 0.08 / 0.01 | 0.47 / 0.15 / 0.00 |
| `dark_age` | 100 | 3 | 2.06 / 2.53 | 0.45 / 0.60 | 1.08 | 120 | 12.0 | 1.00 | 0.30 / 0.75 | 0.04 / 0.50 / 0.10 | 0.17 / 0.20 | 0.00 | 1.00 / 0.10 / 0.02 | 1.00 / 0.28 / 0.02 |
| `dark_age` | 200 | 5 | 2.56 / 2.96 | 0.45 / 0.55 | 0.95 | 136 | 14.0 | 1.00 | 0.55 / 0.90 | 0.11 / 0.65 / 0.12 | 0.18 / 0.26 | 0.00 | 1.00 / 0.28 / 0.05 | 1.00 / 0.40 / 0.05 |
| `dark_age` | 300 | 4.5 | 2.27 / 3.10 | 0.45 / 0.60 | 0.85 | 126 | 12.0 | 1.00 | 0.60 / 1.00 | 0.14 / 0.76 / 0.15 | 0.20 / 0.28 | 0.00 | 1.00 / 0.38 / 0.05 | 1.00 / 0.57 / 0.11 |
| `frontier_colonies` | 10 | 5 | 2.43 / 3.63 | 0.40 / 0.53 | 1.00 | 144 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `frontier_colonies` | 50 | 4 | 1.15 / 2.37 | 0.57 / 0.93 | 1.19 | 146 | 30.0 | 0.88 | 0.45 / 0.86 | 0.01 / 1.14 / 0.21 | 0.17 / 0.20 | 0.00 | 0.62 / 0.27 / 0.01 | 0.71 / 0.38 / 0.01 |
| `frontier_colonies` | 100 | 3 | 1.24 / 2.52 | 0.52 / 0.89 | 1.19 | 184 | 40.0 | 1.00 | 0.88 / 1.00 | 0.05 / 0.89 / 0.21 | 0.17 / 0.21 | 0.00 | 1.00 / 0.82 / 0.04 | 1.00 / 0.70 / 0.04 |
| `frontier_colonies` | 200 | 3 | 1.84 / 2.64 | 0.48 / 0.68 | 1.05 | 186 | 15.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.24 / 0.16 | 0.17 / 0.24 | 0.00 | 1.00 / 0.73 / 0.08 | 1.00 / 0.95 / 0.05 |
| `frontier_colonies` | 300 | 3.5 | 1.85 / 2.83 | 0.46 / 0.64 | 1.02 | 158 | 17.0 | 1.00 | 1.00 / 1.00 | 0.11 / 0.97 / 0.16 | 0.19 / 0.26 | 0.00 | 1.00 / 0.82 / 0.08 | 1.00 / 0.98 / 0.06 |
| `free_cities` | 10 | 4 | 2.33 / 3.02 | 0.43 / 0.57 | 1.00 | 109 | 50.0 | - | - | - | 0.12 / 0.16 | 0.00 | - | - |
| `free_cities` | 50 | 4 | 1.88 / 2.84 | 0.50 / 0.71 | 1.11 | 97 | 17.5 | 0.64 | 0.21 / 0.29 | 0.01 / 0.34 / 0.07 | 0.14 / 0.15 | 0.00 | 0.25 / 0.00 / 0.01 | 0.64 / 0.21 / 0.01 |
| `free_cities` | 100 | 4 | 1.88 / 2.69 | 0.46 / 0.71 | 1.13 | 102 | 12.0 | 1.00 | 0.32 / 0.43 | 0.03 / 0.55 / 0.14 | 0.10 / 0.20 | 0.00 | 1.00 / 0.21 / 0.01 | 1.00 / 0.25 / 0.02 |
| `free_cities` | 200 | 4 | 2.58 / 3.02 | 0.43 / 0.50 | 1.23 | 103 | 19.0 | 1.00 | 0.39 / 0.57 | 0.08 / 0.70 / 0.11 | 0.10 / 0.17 | 0.00 | 1.00 / 0.25 / 0.05 | 1.00 / 0.36 / 0.06 |
| `free_cities` | 300 | 4 | 2.58 / 2.97 | 0.43 / 0.50 | 1.16 | 104 | 15.0 | 1.00 | 0.32 / 0.57 | 0.05 / 0.67 / 0.14 | 0.17 / 0.21 | 0.00 | 1.00 / 0.29 / 0.03 | 1.00 / 0.32 / 0.04 |
| `shattered_provinces` | 10 | 9 | 4.65 / 5.70 | 0.27 / 0.31 | 1.00 | 484 | 550.0 | - | - | - | 0.11 / 0.13 | 0.00 | - | - |
| `shattered_provinces` | 50 | 6 | 3.31 / 3.89 | 0.34 / 0.42 | 1.13 | 372 | 162.5 | 1.00 | 0.38 / 0.62 | 0.02 / 0.95 / 0.08 | 0.17 / 0.18 | 0.00 | 0.99 / 0.23 / 0.01 | 0.77 / 0.32 / 0.01 |
| `shattered_provinces` | 100 | 8.5 | 1.50 / 3.92 | 0.35 / 0.81 | 1.04 | 395 | 140.0 | 1.00 | 0.60 / 0.85 | 0.02 / 1.47 / 0.09 | 0.14 / 0.19 | 0.00 | 1.00 / 0.42 / 0.01 | 1.00 / 0.48 / 0.02 |
| `shattered_provinces` | 200 | 8 | 3.22 / 4.44 | 0.33 / 0.48 | 0.92 | 436 | 199.0 | 1.00 | 0.73 / 1.00 | 0.08 / 1.43 / 0.11 | 0.19 / 0.20 | 0.00 | 1.00 / 0.73 / 0.05 | 1.00 / 0.73 / 0.05 |
| `shattered_provinces` | 300 | 7 | 3.99 / 4.84 | 0.30 / 0.33 | 0.85 | 394 | 196.0 | 1.00 | 0.89 / 1.00 | 0.13 / 1.19 / 0.09 | 0.20 / 0.26 | 0.00 | 1.00 / 0.88 / 0.09 | 1.00 / 0.78 / 0.05 |
| `daggerfall_classic` | 10 | 6.5 | 3.13 / 3.88 | 0.34 / 0.44 | 1.00 | 861 | 210.0 | - | - | - | 0.12 / 0.15 | 0.00 | - | - |
| `daggerfall_classic` | 50 | 7.5 | 2.25 / 4.50 | 0.33 / 0.63 | 1.12 | 943 | 332.5 | 1.00 | 0.52 / 0.76 | 0.01 / 1.58 / 0.11 | 0.14 / 0.17 | 0.00 | 0.92 / 0.43 / 0.00 | 1.00 / 0.43 / 0.01 |
| `daggerfall_classic` | 100 | 10 | 1.35 / 5.20 | 0.29 / 0.86 | 1.07 | 1015 | 104.0 | 1.00 | 0.78 / 1.00 | 0.03 / 3.06 / 0.21 | 0.13 / 0.15 | 0.00 | 1.00 / 0.71 / 0.01 | 1.00 / 0.76 / 0.02 |
| `daggerfall_classic` | 200 | 11 | 4.27 / 6.15 | 0.25 / 0.40 | 0.94 | 944 | 333.0 | 1.00 | 0.98 / 1.00 | 0.05 / 2.41 / 0.19 | 0.15 / 0.17 | 0.00 | 1.00 / 0.88 / 0.03 | 1.00 / 0.93 / 0.01 |
| `daggerfall_classic` | 300 | 11 | 3.10 / 6.28 | 0.26 / 0.53 | 0.83 | 892 | 371.0 | 1.00 | 1.00 / 1.00 | 0.07 / 3.41 / 0.17 | 0.17 / 0.21 | 0.00 | 1.00 / 0.98 / 0.04 | 1.00 / 0.97 / 0.03 |

### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

| Preset | Great realm broke | One rose | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 of 10 | 0 of 10 | 4 | 1.31 | 438.5 | 105 | 325.5 | 51 | 92 | 51.5 | 575.5 | 389.5 (97%) |
| `dark_age` | 2 of 10 | 0 of 10 | 2.5 | 1.37 | 88.5 | 23.5 | 50.5 | 11.5 | 49 | 3.5 | 238 | 205 (98%) |
| `frontier_colonies` | 5 of 10 | 0 of 10 | 3 | 1.36 | 184.5 | 39.5 | 156.5 | 14 | 52 | 9.5 | 280.5 | 225.5 (97%) |
| `free_cities` | 1 of 10 | 0 of 10 | 1 | 1.47 | 45 | 10.5 | 19 | 4.5 | 44 | 0 | 132.5 | 138 (98%) |
| `shattered_provinces` | 1 of 10 | 1 of 10 | 4 | 1.26 | 666 | 149.5 | 437 | 52.5 | 108.5 | 33.5 | 748.5 | 497 (97%) |
| `daggerfall_classic` | 4 of 10 | 2 of 10 | 6 | 1.30 | 1306 | 198.5 | 1368 | 80.5 | 166 | 91 | 1552 | 1009.5 (97%) |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

## D. After C21: classic map, living politics and economy (New Journey default), with the player and ruler probes

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`, player `--players /tmp/world_vitality_deeds.txt`, ruler `--players /tmp/world_vitality_ruler.txt`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`, `economy.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4 | 1.23 / 1.44 | 0.82 / 0.90 | 1.00 | 220 | 10.0 | - | - | - | 0.12 / 0.14 | 0.00 | - | - |
| `old_empire` | 50 | 6.5 | 1.16 / 4.34 | 0.34 / 0.93 | 1.13 | 251 | 17.5 | 1.00 | 0.55 / 0.83 | 0.01 / 1.07 / 0.09 | 0.15 / 0.18 | 0.00 | 0.89 / 0.39 / 0.00 | 1.00 / 0.45 / 0.00 |
| `old_empire` | 100 | 7 | 1.17 / 4.36 | 0.35 / 0.93 | 1.15 | 280 | 16.0 | 1.00 | 0.70 / 1.00 | 0.04 / 1.48 / 0.15 | 0.14 / 0.16 | 0.00 | 1.00 / 0.45 / 0.01 | 1.00 / 0.65 / 0.02 |
| `old_empire` | 200 | 7 | 2.47 / 3.75 | 0.40 / 0.57 | 1.04 | 325 | 162.0 | 1.00 | 0.91 / 1.00 | 0.08 / 1.86 / 0.15 | 0.14 / 0.17 | 0.00 | 1.00 / 0.75 / 0.06 | 1.00 / 0.78 / 0.01 |
| `old_empire` | 300 | 7 | 3.19 / 4.36 | 0.35 / 0.45 | 0.95 | 305 | 160.0 | 1.00 | 1.00 / 1.00 | 0.11 / 2.23 / 0.19 | 0.19 / 0.23 | 0.00 | 1.00 / 0.97 / 0.06 | 1.00 / 0.91 / 0.03 |
| `dark_age` | 10 | 3 | 1.83 / 2.80 | 0.45 / 0.65 | 1.00 | 120 | 0.0 | - | - | - | 0.13 / 0.16 | 0.00 | - | - |
| `dark_age` | 50 | 3 | 1.83 / 2.35 | 0.50 / 0.65 | 1.11 | 105 | 7.5 | 0.68 | 0.13 / 0.50 | 0.02 / 0.23 / 0.08 | 0.18 / 0.21 | 0.00 | 0.60 / 0.08 / 0.01 | 0.55 / 0.10 / 0.01 |
| `dark_age` | 100 | 3.5 | 1.83 / 2.67 | 0.50 / 0.65 | 1.07 | 121 | 14.0 | 1.00 | 0.28 / 0.75 | 0.06 / 0.48 / 0.10 | 0.13 / 0.21 | 0.00 | 1.00 / 0.13 / 0.03 | 1.00 / 0.17 / 0.04 |
| `dark_age` | 200 | 4 | 2.60 / 3.01 | 0.43 / 0.50 | 0.70 | 148 | 12.0 | 1.00 | 0.55 / 0.90 | 0.14 / 0.84 / 0.12 | 0.16 / 0.24 | 0.00 | 1.00 / 0.40 / 0.04 | 1.00 / 0.47 / 0.04 |
| `dark_age` | 300 | 4 | 2.67 / 3.01 | 0.38 / 0.50 | 0.66 | 126 | 13.0 | 1.00 | 0.68 / 0.95 | 0.18 / 0.65 / 0.10 | 0.19 / 0.29 | 0.00 | 1.00 / 0.47 / 0.05 | 1.00 / 0.42 / 0.07 |
| `frontier_colonies` | 10 | 5 | 2.43 / 3.63 | 0.40 / 0.53 | 1.00 | 143 | 10.0 | - | - | - | 0.11 / 0.15 | 0.00 | - | - |
| `frontier_colonies` | 50 | 3 | 1.34 / 2.13 | 0.57 / 0.86 | 1.18 | 144 | 30.0 | 1.00 | 0.38 / 0.68 | 0.01 / 0.97 / 0.12 | 0.18 / 0.21 | 0.00 | 0.89 / 0.14 / 0.01 | 0.86 / 0.38 / 0.01 |
| `frontier_colonies` | 100 | 3.5 | 1.24 / 2.16 | 0.62 / 0.89 | 1.13 | 182 | 40.0 | 1.00 | 0.75 / 1.00 | 0.05 / 1.28 / 0.25 | 0.15 / 0.20 | 0.00 | 1.00 / 0.55 / 0.04 | 1.00 / 0.62 / 0.03 |
| `frontier_colonies` | 200 | 3.5 | 1.99 / 2.83 | 0.45 / 0.61 | 0.99 | 191 | 26.0 | 1.00 | 1.00 / 1.00 | 0.10 / 1.36 / 0.20 | 0.17 / 0.23 | 0.00 | 1.00 / 0.91 / 0.05 | 1.00 / 0.88 / 0.06 |
| `frontier_colonies` | 300 | 4 | 1.60 / 2.87 | 0.50 / 0.75 | 0.92 | 160 | 15.0 | 1.00 | 1.00 / 1.00 | 0.13 / 1.58 / 0.27 | 0.19 / 0.26 | 0.00 | 1.00 / 1.00 / 0.06 | 1.00 / 0.84 / 0.08 |
| `free_cities` | 10 | 4 | 2.33 / 3.02 | 0.43 / 0.57 | 1.00 | 109 | 50.0 | - | - | - | 0.12 / 0.18 | 0.00 | - | - |
| `free_cities` | 50 | 4 | 1.88 / 2.72 | 0.46 / 0.71 | 1.11 | 101 | 17.5 | 0.86 | 0.21 / 0.36 | 0.01 / 0.47 / 0.07 | 0.14 / 0.16 | 0.00 | 0.36 / 0.00 / 0.00 | 0.86 / 0.21 / 0.01 |
| `free_cities` | 100 | 4 | 1.78 / 2.84 | 0.46 / 0.71 | 1.13 | 106 | 14.0 | 1.00 | 0.36 / 0.50 | 0.04 / 0.68 / 0.11 | 0.10 / 0.20 | 0.00 | 1.00 / 0.14 / 0.02 | 1.00 / 0.32 / 0.02 |
| `free_cities` | 200 | 4 | 2.18 / 2.58 | 0.50 / 0.57 | 1.15 | 105 | 10.0 | 1.00 | 0.46 / 0.79 | 0.12 / 0.83 / 0.11 | 0.13 / 0.20 | 0.00 | 1.00 / 0.21 / 0.06 | 1.00 / 0.39 / 0.07 |
| `free_cities` | 300 | 4 | 2.18 / 2.80 | 0.43 / 0.64 | 1.02 | 94 | 16.0 | 1.00 | 0.57 / 0.86 | 0.16 / 1.13 / 0.14 | 0.13 / 0.25 | 0.00 | 1.00 / 0.32 / 0.07 | 1.00 / 0.50 / 0.09 |
| `shattered_provinces` | 10 | 9 | 4.38 / 5.76 | 0.29 / 0.35 | 1.00 | 490 | 550.0 | - | - | - | 0.10 / 0.14 | 0.00 | - | - |
| `shattered_provinces` | 50 | 7 | 2.87 / 4.10 | 0.31 / 0.50 | 1.11 | 357 | 155.0 | 1.00 | 0.36 / 0.60 | 0.02 / 1.11 / 0.08 | 0.15 / 0.20 | 0.00 | 0.91 / 0.23 / 0.01 | 0.77 / 0.24 / 0.02 |
| `shattered_provinces` | 100 | 7.5 | 3.09 / 4.26 | 0.32 / 0.52 | 1.07 | 403 | 106.0 | 1.00 | 0.55 / 0.88 | 0.05 / 1.25 / 0.09 | 0.13 / 0.17 | 0.00 | 1.00 / 0.50 / 0.03 | 1.00 / 0.54 / 0.02 |
| `shattered_provinces` | 200 | 7 | 3.21 / 4.24 | 0.31 / 0.48 | 0.94 | 422 | 147.0 | 1.00 | 0.75 / 1.00 | 0.09 / 1.17 / 0.09 | 0.18 / 0.23 | 0.00 | 1.00 / 0.66 / 0.07 | 1.00 / 0.64 / 0.06 |
| `shattered_provinces` | 300 | 8 | 4.01 / 4.60 | 0.29 / 0.44 | 0.82 | 393 | 216.0 | 1.00 | 0.85 / 1.00 | 0.12 / 1.46 / 0.08 | 0.22 / 0.27 | 0.00 | 1.00 / 0.79 / 0.06 | 1.00 / 0.76 / 0.08 |
| `daggerfall_classic` | 10 | 6.5 | 2.95 / 3.94 | 0.35 / 0.44 | 1.00 | 858 | 220.0 | - | - | - | 0.12 / 0.16 | 0.00 | - | - |
| `daggerfall_classic` | 50 | 10 | 2.16 / 5.36 | 0.27 / 0.64 | 1.16 | 955 | 287.5 | 1.00 | 0.62 / 0.92 | 0.02 / 2.14 / 0.13 | 0.14 / 0.15 | 0.00 | 0.93 / 0.42 / 0.01 | 0.94 / 0.52 / 0.01 |
| `daggerfall_classic` | 100 | 10 | 2.04 / 4.94 | 0.33 / 0.69 | 1.06 | 1046 | 118.0 | 1.00 | 0.83 / 1.00 | 0.04 / 3.10 / 0.16 | 0.11 / 0.14 | 0.00 | 1.00 / 0.76 / 0.02 | 1.00 / 0.77 / 0.03 |
| `daggerfall_classic` | 200 | 10.5 | 3.24 / 6.14 | 0.28 / 0.43 | 0.87 | 977 | 314.0 | 1.00 | 0.97 / 1.00 | 0.08 / 2.69 / 0.12 | 0.16 / 0.17 | 0.00 | 1.00 / 0.86 / 0.03 | 1.00 / 0.85 / 0.07 |
| `daggerfall_classic` | 300 | 11 | 3.25 / 6.17 | 0.28 / 0.47 | 0.71 | 922 | 447.0 | 1.00 | 1.00 / 1.00 | 0.13 / 2.86 / 0.11 | 0.17 / 0.21 | 0.00 | 1.00 / 1.00 / 0.06 | 1.00 / 0.99 / 0.06 |

## Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

## C. Classic map, living politics, the economy as it was (before the markets band)

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `politics.model=living`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4.5 | 1.23 / 1.49 | 0.81 / 0.90 | 1.00 | 223 | 10.0 | - | - | - |
| `old_empire` | 50 | 7 | 1.16 / 4.45 | 0.36 / 0.93 | 1.24 | 232 | 20.0 | 0.82 | 0.50 / 0.72 | 0.01 / 0.66 / 0.04 |
| `old_empire` | 100 | 6.5 | 1.16 / 3.88 | 0.36 / 0.93 | 1.30 | 249 | 16.0 | 1.00 | 0.57 / 0.82 | 0.01 / 1.26 / 0.10 |
| `old_empire` | 200 | 7 | 2.74 / 3.97 | 0.38 / 0.55 | 1.14 | 278 | 133.0 | 1.00 | 0.82 / 1.00 | 0.04 / 1.09 / 0.10 |
| `old_empire` | 300 | 7 | 2.93 / 3.94 | 0.38 / 0.53 | 1.13 | 283 | 181.0 | 1.00 | 0.90 / 1.00 | 0.05 / 2.16 / 0.12 |
| `dark_age` | 10 | 3 | 1.72 / 2.80 | 0.45 / 0.70 | 1.00 | 102 | 0.0 | - | - | - |
| `dark_age` | 50 | 3 | 1.47 / 2.17 | 0.55 / 0.80 | 1.19 | 103 | 10.0 | 0.03 | 0.05 / 0.40 | 0.01 / 0.19 / 0.02 |
| `dark_age` | 100 | 3 | 1.23 / 2.82 | 0.45 / 0.90 | 1.16 | 109 | 16.0 | 0.88 | 0.25 / 0.55 | 0.03 / 0.25 / 0.05 |
| `dark_age` | 200 | 4.5 | 1.74 / 3.34 | 0.40 / 0.75 | 0.99 | 118 | 10.0 | 1.00 | 0.45 / 1.00 | 0.05 / 0.69 / 0.10 |
| `dark_age` | 300 | 4.5 | 2.33 / 3.01 | 0.45 / 0.60 | 0.96 | 123 | 13.0 | 1.00 | 0.62 / 1.00 | 0.06 / 0.47 / 0.10 |
| `frontier_colonies` | 10 | 5 | 3.14 / 3.63 | 0.39 / 0.46 | 1.00 | 149 | 10.0 | - | - | - |
| `frontier_colonies` | 50 | 3.5 | 1.51 / 2.46 | 0.55 / 0.79 | 1.25 | 134 | 32.5 | 0.54 | 0.23 / 0.57 | 0.01 / 0.25 / 0.04 |
| `frontier_colonies` | 100 | 3 | 1.32 / 2.79 | 0.43 / 0.86 | 1.29 | 144 | 14.0 | 1.00 | 0.61 / 0.86 | 0.01 / 1.10 / 0.16 |
| `frontier_colonies` | 200 | 4 | 1.89 / 2.73 | 0.52 / 0.68 | 1.31 | 149 | 32.0 | 1.00 | 0.95 / 1.00 | 0.03 / 1.07 / 0.23 |
| `frontier_colonies` | 300 | 3.5 | 2.01 / 3.24 | 0.39 / 0.61 | 1.36 | 163 | 36.0 | 1.00 | 1.00 / 1.00 | 0.07 / 0.95 / 0.12 |
| `free_cities` | 10 | 4 | 2.33 / 3.02 | 0.39 / 0.57 | 1.00 | 101 | 50.0 | - | - | - |
| `free_cities` | 50 | 4 | 1.88 / 2.72 | 0.50 / 0.71 | 1.17 | 93 | 20.0 | 0.14 | 0.00 / 0.14 | 0.01 / 0.00 / 0.00 |
| `free_cities` | 100 | 5 | 1.88 / 2.61 | 0.54 / 0.71 | 1.27 | 96 | 14.0 | 0.96 | 0.07 / 0.29 | 0.02 / 0.38 / 0.04 |
| `free_cities` | 200 | 4 | 2.09 / 2.90 | 0.43 / 0.64 | 1.17 | 102 | 17.0 | 1.00 | 0.21 / 0.71 | 0.02 / 0.18 / 0.07 |
| `free_cities` | 300 | 4 | 2.13 / 2.88 | 0.46 / 0.64 | 0.95 | 99 | 17.0 | 1.00 | 0.25 / 0.86 | 0.06 / 0.53 / 0.04 |
| `shattered_provinces` | 10 | 9 | 4.24 / 5.82 | 0.29 / 0.38 | 1.00 | 450 | 550.0 | - | - | - |
| `shattered_provinces` | 50 | 7.5 | 3.40 / 3.96 | 0.33 / 0.38 | 1.20 | 334 | 130.0 | 0.95 | 0.35 / 0.58 | 0.01 / 0.62 / 0.06 |
| `shattered_provinces` | 100 | 6.5 | 3.50 / 4.29 | 0.32 / 0.40 | 1.21 | 346 | 132.0 | 1.00 | 0.51 / 0.81 | 0.01 / 0.56 / 0.05 |
| `shattered_provinces` | 200 | 8.5 | 3.58 / 4.43 | 0.34 / 0.40 | 1.11 | 383 | 243.0 | 1.00 | 0.65 / 0.98 | 0.04 / 0.88 / 0.05 |
| `shattered_provinces` | 300 | 9 | 3.63 / 4.57 | 0.31 / 0.46 | 1.10 | 386 | 288.0 | 1.00 | 0.83 / 0.98 | 0.06 / 1.01 / 0.06 |
| `daggerfall_classic` | 10 | 6.5 | 2.89 / 3.99 | 0.37 / 0.44 | 1.00 | 824 | 250.0 | - | - | - |
| `daggerfall_classic` | 50 | 10 | 1.99 / 4.88 | 0.36 / 0.68 | 1.15 | 816 | 117.5 | 0.92 | 0.54 / 0.84 | 0.01 / 1.70 / 0.09 |
| `daggerfall_classic` | 100 | 10 | 1.54 / 5.92 | 0.28 / 0.80 | 1.19 | 841 | 92.0 | 1.00 | 0.76 / 1.00 | 0.03 / 1.60 / 0.09 |
| `daggerfall_classic` | 200 | 10.5 | 4.10 / 6.00 | 0.27 / 0.43 | 1.06 | 837 | 282.0 | 1.00 | 0.93 / 1.00 | 0.06 / 1.87 / 0.08 |
| `daggerfall_classic` | 300 | 9 | 2.95 / 5.20 | 0.30 / 0.54 | 1.05 | 851 | 528.0 | 1.00 | 0.99 / 1.00 | 0.05 / 1.90 / 0.13 |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

## A. Before: classic map, classic politics

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `world.generator=classic`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 2 | 1.00 / 1.16 | 0.93 / 1.00 | 1.00 | 220 | 0.0 | - | - | - |
| `old_empire` | 50 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.27 | 183 | 7.5 | 0.00 | 0.00 / 0.03 | 0.00 / 0.00 / 0.00 |
| `old_empire` | 100 | 2 | 1.00 / 1.13 | 0.94 / 1.00 | 1.29 | 219 | 2.0 | 1.00 | 0.15 / 0.35 | 0.01 / 0.29 / 0.12 |
| `old_empire` | 200 | 3 | 1.00 / 1.87 | 0.66 / 1.00 | 1.26 | 248 | 12.0 | 1.00 | 0.70 / 1.00 | 0.06 / 0.52 / 0.19 |
| `old_empire` | 300 | 2 | 1.00 / 1.88 | 0.64 / 1.00 | 1.17 | 216 | 4.0 | 1.00 | 0.90 / 1.00 | 0.04 / 0.64 / 0.23 |
| `dark_age` | 10 | 2 | 1.00 / 1.69 | 0.72 / 1.00 | 1.00 | 110 | 20.0 | - | - | - |
| `dark_age` | 50 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.15 | 101 | 2.5 | 0.00 | 0.00 / 0.55 | 0.01 / 0.00 / 0.00 |
| `dark_age` | 100 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.22 | 103 | 0.0 | 1.00 | 0.00 / 1.00 | 0.03 / 0.00 / 0.00 |
| `dark_age` | 200 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.04 | 103 | 1.0 | 1.00 | 0.00 / 1.00 | 0.07 / 0.00 / 0.00 |
| `dark_age` | 300 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 0.98 | 99 | 2.0 | 1.00 | 0.00 / 1.00 | 0.06 / 0.00 / 0.00 |
| `frontier_colonies` | 10 | 4.5 | 1.57 / 3.35 | 0.43 / 0.79 | 1.00 | 150 | 10.0 | - | - | - |
| `frontier_colonies` | 50 | 2 | 1.00 / 1.33 | 0.86 / 1.00 | 1.23 | 123 | 17.5 | 0.00 | 0.00 / 0.46 | 0.00 / 0.00 / 0.00 |
| `frontier_colonies` | 100 | 1.5 | 1.00 / 1.16 | 0.93 / 1.00 | 1.30 | 115 | 0.0 | 0.00 | 0.02 / 1.00 | 0.02 / 0.04 / 0.02 |
| `frontier_colonies` | 200 | 2 | 1.00 / 1.43 | 0.82 / 1.00 | 1.41 | 110 | 2.0 | 1.00 | 0.07 / 1.00 | 0.02 / 0.16 / 0.07 |
| `frontier_colonies` | 300 | 1.5 | 1.00 / 1.17 | 0.93 / 1.00 | 1.48 | 105 | 3.0 | 1.00 | 0.29 / 1.00 | 0.02 / 0.20 / 0.09 |
| `free_cities` | 10 | 2 | 1.00 / 1.90 | 0.64 / 1.00 | 1.00 | 110 | 80.0 | - | - | - |
| `free_cities` | 50 | 1.5 | 1.00 / 1.25 | 0.89 / 1.00 | 1.14 | 91 | 7.5 | 0.00 | 0.00 / 0.29 | 0.00 / 0.00 / 0.00 |
| `free_cities` | 100 | 1.5 | 1.00 / 1.25 | 0.89 / 1.00 | 1.12 | 94 | 2.0 | 0.29 | 0.00 / 0.29 | 0.02 / 0.00 / 0.00 |
| `free_cities` | 200 | 1.5 | 1.00 / 1.25 | 0.89 / 1.00 | 1.22 | 92 | 3.0 | 1.00 | 0.00 / 0.29 | 0.04 / 0.00 / 0.00 |
| `free_cities` | 300 | 1.5 | 1.00 / 1.25 | 0.89 / 1.00 | 1.20 | 93 | 2.0 | 1.00 | 0.00 / 0.29 | 0.10 / 0.00 / 0.00 |
| `shattered_provinces` | 10 | 5 | 2.20 / 2.93 | 0.43 / 0.65 | 1.00 | 466 | 400.0 | - | - | - |
| `shattered_provinces` | 50 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.19 | 311 | 47.5 | 0.94 | 0.10 / 1.00 | 0.01 / 0.11 / 0.05 |
| `shattered_provinces` | 100 | 2.5 | 1.00 / 1.81 | 0.70 / 1.00 | 1.22 | 331 | 2.0 | 1.00 | 0.45 / 1.00 | 0.03 / 0.91 / 0.31 |
| `shattered_provinces` | 200 | 2 | 1.04 / 1.88 | 0.66 / 0.98 | 1.15 | 318 | 10.0 | 1.00 | 1.00 / 1.00 | 0.07 / 0.52 / 0.18 |
| `shattered_provinces` | 300 | 2 | 1.04 / 1.96 | 0.58 / 0.98 | 1.12 | 291 | 5.0 | 1.00 | 1.00 / 1.00 | 0.09 / 0.57 / 0.20 |
| `daggerfall_classic` | 10 | 4 | 1.63 / 3.01 | 0.43 / 0.77 | 1.00 | 882 | 160.0 | - | - | - |
| `daggerfall_classic` | 50 | 2 | 1.00 / 1.34 | 0.86 / 1.00 | 1.22 | 708 | 37.5 | 0.66 | 0.22 / 0.72 | 0.01 / 0.54 / 0.22 |
| `daggerfall_classic` | 100 | 3.5 | 1.47 / 2.80 | 0.44 / 0.80 | 1.19 | 821 | 6.0 | 1.00 | 0.62 / 0.96 | 0.03 / 1.02 / 0.14 |
| `daggerfall_classic` | 200 | 4 | 2.32 / 3.21 | 0.41 / 0.53 | 1.06 | 768 | 81.0 | 1.00 | 1.00 / 1.00 | 0.06 / 1.29 / 0.24 |
| `daggerfall_classic` | 300 | 3.5 | 2.61 / 2.79 | 0.42 / 0.58 | 0.96 | 733 | 19.0 | 1.00 | 1.00 / 1.00 | 0.07 / 1.42 / 0.22 |

### Verdict

- `old_empire`: **MISSES** butterfly_blowup_fire_eff_realms (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]); butterfly_blowup_fire_top_share (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]); eff_realms (seeds [1, 2, 4, 5, 6]); realms (seeds [1, 2, 3, 4, 6, 7, 8, 9])
- `dark_age`: **MISSES** eff_realms (seeds [1, 2, 3, 4, 5, 6, 7, 9, 10]); realms (seeds [1, 2, 3, 4, 5, 6, 7, 9, 10]); top_share (seeds [1, 2, 3, 4, 5, 6, 7, 9, 10])
- `frontier_colonies`: **MISSES** eff_realms (seeds [3, 4, 5, 6, 7, 8, 9, 10]); realms (seeds [4, 5, 7, 8, 9, 10]); top_share (seeds [3, 4, 5, 7, 9, 10])
- `free_cities`: **MISSES** eff_realms (seeds [1, 2, 7, 8, 9, 10]); realms (seeds [1, 2, 8, 9, 10]); top_share (seeds [1, 2, 8, 9, 10])
- `shattered_provinces`: **MISSES** eff_realms (seeds [3, 4, 5, 6, 9]); realms (seeds [2, 4, 5, 6, 7, 8, 10])
- `daggerfall_classic`: **MISSES** eff_realms (seeds [3, 9]); realms (seeds [1, 7, 9, 10])

## B2. The v2 map with the living stores (after C16)

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `world.generator=v2`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4.5 | 1.16 / 1.41 | 0.84 / 0.93 | 1.00 | 368 | 10.0 | - | - | - | 0.11 / 0.16 | 0.00 |
| `old_empire` | 50 | 7.5 | 1.16 / 3.54 | 0.44 / 0.93 | 1.02 | 319 | 17.5 | 0.97 | 0.49 / 0.72 | 0.02 / 0.94 / 0.05 | 0.14 / 0.17 | 0.00 |
| `old_empire` | 100 | 5.5 | 1.23 / 3.76 | 0.39 / 0.90 | 0.77 | 333 | 18.0 | 1.00 | 0.69 / 1.00 | 0.03 / 0.97 / 0.12 | 0.15 / 0.21 | 0.00 |
| `old_empire` | 200 | 5.5 | 2.29 / 3.24 | 0.41 / 0.57 | 0.58 | 327 | 70.0 | 1.00 | 0.83 / 1.00 | 0.07 / 1.68 / 0.17 | 0.17 / 0.23 | 0.00 |
| `old_empire` | 300 | 6 | 2.19 / 3.62 | 0.38 / 0.60 | 0.48 | 266 | 95.0 | 1.00 | 0.89 / 1.00 | 0.08 / 1.51 / 0.08 | 0.17 / 0.27 | 0.00 |
| `dark_age` | 10 | 3.5 | 1.98 / 3.01 | 0.43 / 0.55 | 1.00 | 299 | 0.0 | - | - | - | 0.08 / 0.17 | 0.00 |
| `dark_age` | 50 | 3 | 1.65 / 2.63 | 0.50 / 0.75 | 0.77 | 179 | 10.0 | 0.50 | 0.10 / 0.70 | 0.03 / 0.21 / 0.02 | 0.12 / 0.18 | 0.00 |
| `dark_age` | 100 | 3.5 | 1.94 / 2.53 | 0.50 / 0.65 | 0.54 | 180 | 14.0 | 1.00 | 0.25 / 0.95 | 0.04 / 0.38 / 0.10 | 0.17 / 0.21 | 0.00 |
| `dark_age` | 200 | 4 | 1.90 / 2.72 | 0.47 / 0.70 | 0.33 | 120 | 15.0 | 1.00 | 0.50 / 1.00 | 0.08 / 0.49 / 0.10 | 0.21 / 0.26 | 0.00 |
| `dark_age` | 300 | 4.5 | 1.68 / 2.86 | 0.47 / 0.75 | 0.24 | 83 | 10.0 | 1.00 | 0.50 / 1.00 | 0.07 / 0.58 / 0.13 | 0.23 / 0.30 | 0.00 |
| `frontier_colonies` | 10 | 3.5 | 1.94 / 2.44 | 0.52 / 0.62 | 1.00 | 249 | 0.0 | - | - | - | 0.10 / 0.17 | 0.00 |
| `frontier_colonies` | 50 | 3.5 | 1.65 / 2.52 | 0.52 / 0.76 | 0.82 | 148 | 15.0 | 0.52 | 0.17 / 0.43 | 0.03 / 0.28 / 0.10 | 0.16 / 0.20 | 0.00 |
| `frontier_colonies` | 100 | 3 | 1.10 / 2.21 | 0.55 / 0.95 | 0.59 | 136 | 10.0 | 1.00 | 0.17 / 1.00 | 0.03 / 0.49 / 0.10 | 0.15 / 0.24 | 0.00 |
| `frontier_colonies` | 200 | 3 | 1.89 / 2.25 | 0.55 / 0.62 | 0.30 | 117 | 6.0 | 1.00 | 0.40 / 1.00 | 0.14 / 0.44 / 0.10 | 0.16 / 0.21 | 0.00 |
| `frontier_colonies` | 300 | 3 | 1.89 / 2.64 | 0.48 / 0.62 | 0.17 | 77 | 6.0 | 1.00 | 0.38 / 1.00 | 0.22 / 0.72 / 0.10 | 0.14 / 0.24 | 0.00 |
| `free_cities` | 10 | 4.5 | 2.33 / 3.70 | 0.36 / 0.57 | 1.00 | 138 | 20.0 | - | - | - | 0.11 / 0.13 | 0.00 |
| `free_cities` | 50 | 4 | 1.32 / 2.72 | 0.50 / 0.86 | 0.96 | 106 | 20.0 | 0.46 | 0.00 / 0.07 | 0.00 / 0.00 / 0.00 | 0.16 / 0.20 | 0.00 |
| `free_cities` | 100 | 4 | 1.32 / 2.58 | 0.50 / 0.86 | 0.84 | 108 | 8.0 | 0.89 | 0.11 / 0.21 | 0.01 / 0.19 / 0.00 | 0.13 / 0.17 | 0.00 |
| `free_cities` | 200 | 4 | 1.34 / 2.61 | 0.54 / 0.86 | 0.79 | 115 | 12.0 | 1.00 | 0.25 / 0.57 | 0.08 / 0.43 / 0.07 | 0.12 / 0.16 | 0.00 |
| `free_cities` | 300 | 4 | 1.34 / 2.72 | 0.50 / 0.86 | 0.67 | 103 | 11.0 | 1.00 | 0.29 / 0.79 | 0.06 / 0.40 / 0.07 | 0.18 / 0.26 | 0.00 |
| `shattered_provinces` | 10 | 8 | 3.39 / 4.92 | 0.30 / 0.40 | 1.00 | 742 | 450.0 | - | - | - | 0.11 / 0.15 | 0.00 |
| `shattered_provinces` | 50 | 7.5 | 2.94 / 3.86 | 0.36 / 0.44 | 1.03 | 426 | 122.5 | 0.74 | 0.22 / 0.67 | 0.01 / 0.55 / 0.05 | 0.16 / 0.23 | 0.00 |
| `shattered_provinces` | 100 | 7 | 3.16 / 3.55 | 0.40 / 0.48 | 0.76 | 459 | 110.0 | 1.00 | 0.58 / 0.88 | 0.04 / 0.85 / 0.10 | 0.16 / 0.21 | 0.00 |
| `shattered_provinces` | 200 | 7.5 | 2.96 / 4.03 | 0.40 / 0.52 | 0.55 | 363 | 184.0 | 1.00 | 0.83 / 1.00 | 0.09 / 0.79 / 0.09 | 0.20 / 0.24 | 0.00 |
| `shattered_provinces` | 300 | 8.5 | 3.11 / 4.24 | 0.34 / 0.46 | 0.49 | 320 | 77.0 | 1.00 | 0.82 / 1.00 | 0.06 / 1.02 / 0.09 | 0.20 / 0.25 | 0.00 |
| `daggerfall_classic` | 10 | 7 | 2.60 / 3.85 | 0.35 / 0.56 | 1.00 | 1461 | 230.0 | - | - | - | 0.08 / 0.14 | 0.00 |
| `daggerfall_classic` | 50 | 8.5 | 1.29 / 5.58 | 0.30 / 0.88 | 0.98 | 1197 | 92.5 | 1.00 | 0.58 / 0.77 | 0.02 / 1.08 / 0.08 | 0.13 / 0.17 | 0.00 |
| `daggerfall_classic` | 100 | 9.5 | 2.17 / 5.71 | 0.28 / 0.66 | 0.80 | 1132 | 66.0 | 1.00 | 0.74 / 0.98 | 0.04 / 1.50 / 0.17 | 0.14 / 0.17 | 0.00 |
| `daggerfall_classic` | 200 | 10.5 | 3.86 / 5.46 | 0.31 / 0.38 | 0.61 | 991 | 205.0 | 1.00 | 0.87 / 1.00 | 0.07 / 2.27 / 0.12 | 0.17 / 0.18 | 0.00 |
| `daggerfall_classic` | 300 | 9 | 3.53 / 4.75 | 0.34 / 0.46 | 0.49 | 770 | 163.0 | 1.00 | 1.00 / 1.00 | 0.11 / 1.47 / 0.13 | 0.18 / 0.23 | 0.00 |

## Verdict

- `old_empire`: within every band
- `dark_age`: **MISSES** event_rate (seeds [5, 7, 9]); pop (seeds [1, 5, 7])
- `frontier_colonies`: **MISSES** eff_realms (seeds [3, 7]); event_rate (seeds [2, 3, 5, 7]); pop (seeds [2, 5, 7])
- `free_cities`: within every band
- `shattered_provinces`: **MISSES** butterfly_blowup_fire_top_share (seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
- `daggerfall_classic`: within every band

## B. The v2 map (before the stores)

Realms stay varied, but people die out over centuries (`dark_age` to well under half of year 10 in most seeds) and the event rate falls with them. Open: `docs/VISION.md` section 5, P9.

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite hamlet@y5`. Seeds [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]. Knobs: `world.generator=v2`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 4.5 | 1.16 / 1.41 | 0.84 / 0.93 | 1.00 | 401 | 10.0 | - | - | - |
| `old_empire` | 50 | 5.5 | 1.16 / 3.46 | 0.42 / 0.93 | 0.97 | 309 | 17.5 | 0.72 | 0.38 / 0.68 | 0.02 / 0.37 / 0.05 |
| `old_empire` | 100 | 5.5 | 1.23 / 2.84 | 0.51 / 0.90 | 0.64 | 308 | 20.0 | 1.00 | 0.51 / 0.90 | 0.03 / 0.67 / 0.13 |
| `old_empire` | 200 | 5 | 2.32 / 3.46 | 0.41 / 0.60 | 0.34 | 323 | 68.0 | 1.00 | 0.88 / 1.00 | 0.12 / 1.27 / 0.15 |
| `old_empire` | 300 | 4 | 1.78 / 2.97 | 0.44 / 0.68 | 0.31 | 230 | 26.0 | 1.00 | 1.00 / 1.00 | 0.24 / 1.42 / 0.12 |
| `dark_age` | 10 | 3.5 | 2.00 / 2.80 | 0.47 / 0.60 | 1.00 | 390 | 10.0 | - | - | - |
| `dark_age` | 50 | 4 | 1.80 / 2.42 | 0.50 / 0.70 | 0.71 | 224 | 17.5 | 0.68 | 0.10 / 0.40 | 0.04 / 0.28 / 0.05 |
| `dark_age` | 100 | 3.5 | 1.92 / 2.42 | 0.53 / 0.60 | 0.38 | 223 | 16.0 | 1.00 | 0.20 / 0.90 | 0.08 / 0.31 / 0.05 |
| `dark_age` | 200 | 4 | 2.13 / 2.65 | 0.45 / 0.65 | 0.17 | 121 | 12.0 | 1.00 | 0.25 / 1.00 | 0.13 / 0.29 / 0.05 |
| `dark_age` | 300 | 4 | 1.36 / 2.63 | 0.47 / 0.85 | 0.07 | 75 | 16.0 | 1.00 | 0.33 / 1.00 | 0.32 / 0.28 / 0.05 |
| `frontier_colonies` | 10 | 3.5 | 1.94 / 2.54 | 0.52 / 0.60 | 1.00 | 298 | 0.0 | - | - | - |
| `frontier_colonies` | 50 | 3 | 1.76 / 2.40 | 0.52 / 0.71 | 0.77 | 169 | 15.0 | 0.07 | 0.05 / 0.29 | 0.02 / 0.10 / 0.05 |
| `frontier_colonies` | 100 | 3 | 1.21 / 1.93 | 0.62 / 0.90 | 0.50 | 139 | 28.0 | 1.00 | 0.36 / 0.95 | 0.07 / 0.46 / 0.17 |
| `frontier_colonies` | 200 | 3 | 1.80 / 2.17 | 0.57 / 0.67 | 0.27 | 94 | 11.0 | 1.00 | 0.38 / 1.00 | 0.15 / 0.46 / 0.14 |
| `frontier_colonies` | 300 | 3 | 1.32 / 2.18 | 0.52 / 0.86 | 0.17 | 77 | 6.0 | 1.00 | 0.50 / 1.00 | 0.24 / 0.47 / 0.10 |
| `free_cities` | 10 | 4.5 | 2.51 / 3.70 | 0.36 / 0.50 | 1.00 | 139 | 20.0 | - | - | - |
| `free_cities` | 50 | 5 | 2.18 / 3.38 | 0.43 / 0.64 | 0.94 | 116 | 20.0 | 0.39 | 0.04 / 0.14 | 0.01 / 0.00 / 0.00 |
| `free_cities` | 100 | 5 | 2.18 / 3.21 | 0.43 / 0.64 | 0.75 | 114 | 22.0 | 1.00 | 0.11 / 0.57 | 0.03 / 0.33 / 0.00 |
| `free_cities` | 200 | 4.5 | 2.18 / 3.16 | 0.43 / 0.64 | 0.56 | 115 | 10.0 | 1.00 | 0.25 / 0.57 | 0.09 / 0.23 / 0.00 |
| `free_cities` | 300 | 4.5 | 1.85 / 3.23 | 0.43 / 0.71 | 0.42 | 98 | 14.0 | 1.00 | 0.39 / 1.00 | 0.10 / 0.54 / 0.04 |
| `shattered_provinces` | 10 | 8 | 3.58 / 5.21 | 0.29 / 0.42 | 1.00 | 773 | 450.0 | - | - | - |
| `shattered_provinces` | 50 | 6 | 3.25 / 3.88 | 0.36 / 0.44 | 0.93 | 462 | 150.0 | 0.75 | 0.28 / 0.67 | 0.03 / 0.49 / 0.04 |
| `shattered_provinces` | 100 | 7.5 | 3.11 / 4.24 | 0.32 / 0.48 | 0.66 | 447 | 88.0 | 1.00 | 0.59 / 0.96 | 0.06 / 0.63 / 0.06 |
| `shattered_provinces` | 200 | 8.5 | 2.99 / 4.47 | 0.32 / 0.52 | 0.41 | 422 | 115.0 | 1.00 | 0.84 / 1.00 | 0.10 / 1.12 / 0.07 |
| `shattered_provinces` | 300 | 7.5 | 3.08 / 3.89 | 0.35 / 0.46 | 0.38 | 287 | 95.0 | 1.00 | 1.00 / 1.00 | 0.16 / 0.88 / 0.04 |
| `daggerfall_classic` | 10 | 7.5 | 2.70 / 3.64 | 0.37 / 0.56 | 1.00 | 1713 | 210.0 | - | - | - |
| `daggerfall_classic` | 50 | 8.5 | 1.46 / 5.72 | 0.28 / 0.82 | 0.91 | 1317 | 122.5 | 0.96 | 0.55 / 0.87 | 0.01 / 1.80 / 0.09 |
| `daggerfall_classic` | 100 | 9.5 | 1.62 / 6.45 | 0.23 / 0.78 | 0.64 | 1186 | 44.0 | 1.00 | 0.75 / 0.92 | 0.04 / 1.89 / 0.10 |
| `daggerfall_classic` | 200 | 8.5 | 2.40 / 5.57 | 0.28 / 0.59 | 0.41 | 908 | 303.0 | 1.00 | 0.90 / 1.00 | 0.12 / 1.17 / 0.06 |
| `daggerfall_classic` | 300 | 9 | 4.27 / 4.86 | 0.29 / 0.33 | 0.32 | 687 | 271.0 | 1.00 | 1.00 / 1.00 | 0.14 / 1.96 / 0.12 |

### Verdict

- `old_empire`: **MISSES** pop (seeds [5, 6])
- `dark_age`: **MISSES** event_rate (seeds [2, 5, 6, 7, 9]); pop (seeds [1, 2, 3, 5, 6, 7, 8, 9, 10])
- `frontier_colonies`: **MISSES** eff_realms (seeds [3, 8]); event_rate (seeds [2, 5, 7, 10]); pop (seeds [2, 5, 7])
- `free_cities`: within every band
- `shattered_provinces`: **MISSES** event_rate (seeds [5, 7]); pop (seeds [5, 6, 10])
- `daggerfall_classic`: **MISSES** event_rate (seeds [4, 6, 9, 10]); pop (seeds [6, 7, 8, 9, 10])

## P1. The walked town acts on its crisis (cloud P part 2, 2026-12-21)

`game/people/tests/test_town_acts.gd` (36 checks, a planted fault for every reason). Both schedules read the
TownPressure reasons (`PersonStore.town_reasons`), from data only: `activities.json` `town` weights (and a `quarrel`
activity open only in famine or hunger) for the PersonStore, `town_acts` in `data/ai/belorgard_residents.json` for the
drawn residents (a fixed share of residents moved per rule, chosen by one deterministic draw each, the watch kept on
its posts). A calm town schedules exactly as before (3024 person-hours compared hour by hour, and the drawn plans
minute by minute).

PersonStore, share of person-hours over 7 days, percentage points against the calm town (calm: away 36.5%, asleep
10.6%, drinking 4.1%, talking 10.8%, dice 7.1%, quarrelling 0%):

| Reason | Shift |
|---|---|
| siege | away +28.6, asleep -9.3 (+19.3 at home); drinking -4.1 (to zero), talking -9.4, dice -5.1 (the Flagon -18.6) |
| fire | away +21.4 (out at the fire), asleep -9.2, drinking -3.5, talking -3.6, dice -4.4 |
| ruins | away +15.4, asleep -8.4, drinking -2.5, talking -2.5, dice -1.5 |
| famine | quarrelling +6.7, dice -5.1, drinking -2.5 |
| hunger | quarrelling +2.2, dice -3.8 |
| plenty | drinking +11.1, talking -5.3, away -16.3, asleep +10.8 (the Flagon +5.5) |

Drawn residents, minutes over one ordinary and one market day (calm: market 9360, homes 21780, granary 840, the
Flagon's tables 5400):

| Reason | Shift |
|---|---|
| siege | market -6720 (-72%), indoors at home +13680, the Flagon's tables -3600 |
| fire | a crowd at the burning home +14520, market -6210, the Flagon's tables -3360 |
| ruins | rebuilding +4710, market -2250 |
| famine | the granary queue +2580, quarrels on the square +2220, market -1740 |
| hunger | the granary queue +2280, quarrels +1200 |
| plenty | the Flagon's tables +1500, market browsing +690, homes -1320 |

Open: the spots (the granary queue, the quarrel pairs, the crowd before the ruin) are placed from data and need a GPU
look; the ruin is always `cottage_s` (`ruin_lot`), because the Chronicle does not say which dwelling burned.

## Run AB: the parts of lane PR on one tree (2026-12-23)
Feasts and the famine that ends, living lairs, prophets, the standstill guard, who governs, realm caps, a century before a journey and the
memory of fallen rulers were each soaked alone and each held. Together three of six presets missed a band. `world_vitality.py --set
politics.model=living --set economy.model=living`, seeds 1 to 10, 300 years, all probes.

| Missed on the joined tree | Cause | Now |
| --- | --- | --- |
| Prices at the ceiling up to year 10 (dark_age, daggerfall_classic: 2 seeds of 10) | in any famine, also one of three months, half the craft households went to the plough for good. Found by switching the famine's nine levers off one by one: only this one mattered (0.206 to 0.161, se 0.014) | only where the hands on the land would grow under two thirds of what is eaten, or the famine has seen two turns of the year. Dark Age, 40 unseen seeds (11 to 50): 0 over the band at year 10 (4 before) |
| A small fire moves the realm map (free_cities, daggerfall_classic) | chance: on 39 and 20 unseen seeds the shift of the effective realms is 0.00 (se 0.10) and -0.02 (se 0.35) | no change, no band moved |

A gentler switch alone (one household in five) held the prices but left one famine in 3,000 over five years, the longest 14 years; hence the
two turns of the year (`SF_FAMINE_LONG`). Longest famine now 1,130 days in 7,682 (three presets, six seeds, 150 years).

**The final soak**

| Preset | Realms, year 10 / 100 / 300 (median) | Top realm's share | People, year 300 to 10 | Prices at the ceiling, worst opening year (median) | Verdict |
| --- | --- | --- | ---: | ---: | --- |
| `old_empire` | 3.5 / 5 / 7.5 | 0.85 / 0.85 / 0.38 | 1.13 | 0.16 | within every band |
| `dark_age` | 4 / 3.5 / 3.5 | 0.45 / 0.50 / 0.47 | 1.02 | 0.21 | within every band |
| `frontier_colonies` | 5 / 5 / 6.5 | 0.28 / 0.36 / 0.36 | 1.08 | 0.23 | within every band |
| `free_cities` | 4 / 4 / 4 | 0.43 / 0.43 / 0.50 | 1.62 | 0.16 | within every band |
| `shattered_provinces` | 10 / 10 / 11 | 0.22 / 0.29 / 0.29 | 0.98 | 0.23 | within every band |
| `daggerfall_classic` | 6.5 / 8 / 9.5 | 0.33 / 0.37 / 0.31 | 0.93 | 0.30 | within every band |

Free Cities were soaked again with `world.climate` warm: within every band.

And again without a monarchy in `politics.government_mix` (free_city 0.75, council 0.25, monarchy 0; 2026-12-23, seeds 1 to 10, 300 years,
all probes): within every band. Realms 4 / 4.5 / 4, top realm's share 0.43 / 0.43 / 0.46, people 1.11, ceiling in the opening years 0.12;
a small realm rose in 7 of 10 runs, over the target of a half. The 0 must be written out: a mix that leaves the monarchy out counts it as 1.

**Still open.** The rise target (a small realm rises in 25 to 50 % of runs) is met by dark_age alone: frontier_colonies 2 of 10, daggerfall_classic
1, shattered_provinces 0, free_cities 9 (7 when warm). Up to year 6 a Dark Age still has 2 of 40 unseen seeds over the opening band; a Dark Age journey begins at year 150 unless the
player asks for less, and by then the share is about 0.05.

## P2. The walked valley over a year (Cloud P soak, 2026-12-21)

Sections A to E measure the Chronicle's world over centuries. This one measures the layer the player walks in:
Belorgard (`ValleySession` with `politics.model = living` and `economy.model = living`, what New Journey makes), its
people (`ValleyDeeds` and the `PersonStore`, 15 residents and three crag outlaws, the people sim), its market (the
Chronicle's price board through `ValleySurfaces`) and the player's place in the realm (`ValleyRankVerbs`,
`ValleyManor`), over one year of play at the live time scale, compressed. Pillars P9 and P10 (VISION section 3).

Two runs of the same seed (42): **quiet**, nobody plays; **player**, a scripted player lives there: buys grain every
other day and sells some back, talks to a neighbour every day, stands the watch unpaid and then takes the paid shift
daily, asks for promotion weekly, buys the cheapest manor once Sworn and collects its treasury, gives a small gift
weekly, carries grain to the granary monthly, joins the bucket line when the town burns, pays the watch's fine when it
comes, and lifts coin from a stall about every 40 days (365 talks, 358 paid shifts, 182 purchases, 73 sales, 52 gifts,
12 grain deliveries, 9 thefts and 9 fines in the year). In both runs the Chronicle's own fire burns Belorgard on day
30 (`debug_ignite`, as `test_valley_town_crisis`): the disruption probe.

```
# the year (both runs, the report; ~4 min)
godot --headless --path game --script res://tests/world/valley_soak_year.gd -- --days=365 --fire=30 [--only=quiet|player] [--every=30]
# the CI form: a quarter-year, bands pinned, a planted fault per band (~2 min; run_godot_headless_ci test_walked_valley_soak)
godot --headless --path game --script res://tests/world/test_walked_valley_soak.gd
```

**What runs, and what is compressed.** `game/tests/world/valley_soak.gd` drives the session through the real
`LivingClock` (headless, no sky rig): the Chronicle steps an hour at a time, 24 steps a day, the people follow on
`chronicle_advanced` (their hourly and nightly passes at full fidelity), the P5 day (rank verbs, manor, world days)
runs on `day_rolled`, and the clock's refresh jobs (news, prices, quests with `skip_settled_closed`, map) run each step.
Compressed: no frames and no scene (no drawn residents, no scene day jobs; witnesses come from the schedule table as in
the headless crime tests), the bark director gets the day's frames in one `update(120 s)`, and the player acts once a
day at 11:00. A year costs 0.25-0.4 s of wall time a day, about 100-150 s a run.

**Sampled each day:** `town_pressure`, `town_mood` and `town_reasons`; the residents' moods (mean, spread, share at the
clamp); the price index of the eight goods; the player's realm standing, trust and rank, their purse, fame, and the
residents' opinions of them; relationship rows and the spread of residents' opinions of each other; Info rows (count,
age, facts in circulation, fresh facts), the event table, the people's journal, warrants dealt with, dirty rows; the
living, the dead and the born. Every 30 days: the size of the people's save (`ValleyPeopleSave.capture_people`, the
`CRIM` chunk), the PersonStore snapshot, the valley's extended saves (`ValleyExtendedSave.snapshot_all`), the notice
feed and quest log of the slot, the one purse (`ValleySurfaces`), the process's static memory; and the cost of one
`ValleySession.sync_all` at the start and the end.

**Recalibrated 2026-12-22 (Z), on the clock that runs once a day.** The numbers below were taken while the Chronicle ran two
days for every day played; the clock was mended later and three bands missed in the quarter form (seed 42). Two were the
check's own: S9 judged the run's last day alone as a 30-day window (now: no dry spell of 30 days anywhere, which is
stricter; the longest is 16 days in the quiet run), S4 read only the second evening (now: the lowest of the two days its words name, 7.5 to
-20.5). S11 is a changed measure: a deed's warmth fades half as fast on the right clock, so a player who joins the
bucket line on both days of the fire lifts the town by 22.2 on the second evening, 14.2, 2.3 and 0.9 on the next. The
band allows 25 on those four days and keeps 15 on every other (measured: 7.1). The mean mood outside a crisis is now 7 to
35, not 31 to 46. The year form has not been run again.

### Bands

Each band has a planted fault in `test_walked_valley_soak.gd` that it catches (`P-S1` to `P-S17`); two are real sim faults
(the people's schedules cut, so the needs loop is gone: S1 and S3 miss; a journal that leaks 400 rows a day: S7
misses). Before = the first year run, after = with this section's fixes (year form, seed 42).

| Band | Lens | Band | Why | Quiet: before / after | Player: before / after |
| --- | --- | --- | --- | --- | --- |
| S1 | regulated | outside a crisis the town's mean mood stays within -40..60 and its people differ (sd >= 5) | a town frozen at one mood, or everyone alike, is no living town (VISION 2.1 rule 1) | ok / ok: mean 31-46 outside crises, sd 19-22 | ok / ok: mean 33-48, sd 20-25 |
| S2 | bounded | at most a quarter of residents at a mood clamp (\|mood\| >= 95) on any day, crisis included | a pinned clamp means the mood loop lost its pull-back | ok / ok: none | ok / ok: at most 7% (one person, one day) |
| S3 | no stall | the mean mood moves by 0.25+ on a third of the days | a mood that never moves is a stalled town (VV2 over a year) | ok / ok: 261 of 364 days | ok / ok: 322 of 364 |
| S4 | disruptable | the town's fire drops `town_mood` by 10+ and the mean mood by 5+ within two days | a disruption must be felt (rule 2) | ok / ok: 50 to -260, 36 to 3 | ok / ok: 50 to -260, 36 to 11 (the bucket line lifts it) |
| S5 | regulated | after the fire the pressure comes back within 8 of before (year form) | the loop pulls the town back on its own time (rules 1 and 6) | ok / ok: 5, lowest -28 on day 45 (ruins), 6 by day 90, 3 at the end | ok / ok: the same |
| S6 | markets move | every price index within 0.25..4.0, one good moves 5%+ | pinned or runaway prices make trade meaningless (4.2, P8) | ok / ok: stone 1.2..4.0 | ok / ok |
| S6e | markets move | at most half the goods at a band edge (index <= 0.3 or >= 3.7) on more than half the days | a market at its floor and ceiling is flat, whatever the numbers say | **MISS / MISS: 365 of 365 days** | **MISS / MISS** |
| S7 | bounded | Info and relationship caps hold; journal, events, warrants and dirty rows grow no faster late than early (1.5x), at most 40 events or journal rows a day | a table without a bound is a save and memory blow-up | ok / ok: events 48, Info at cap 480 | ok / ok: events 86 to 81, journal 449 to 65 |
| S8 | bounded | the slot's save (people, notices, purse, quest log) grows by at most 400 B a day in the year's last third (1500 in the quarter form while the capped tables fill), under 1 MB | save size must not run away with play time | about 110 B/day, the notice feed alone (no band then) / ok: 255 KB, 177 B/day | about 1.4 KB/day, 700 KB at the year's end (no band then) / ok: 445 KB, 277 B/day |
| S9 | no stall | some fact learned in every 30 days; facts in circulation never under half the start | a town whose gossip has run dry has stalled (VV3 over a year) | **MISS: one fact all year, nothing new after the first night** / ok: 48 facts | ok / ok: 76 facts |
| S10 | you matter | half the residents hold an opinion of the player, positive for a helper; standing up 100+ | your deeds have real, felt effects (VISION 2, P10) | - | ok / ok: all 15, mean 201 permille at the end (peak 534); standing 60 to 450 |
| S11 | no blow-up | a player's year moves the mean mood by at most 15 from the quiet town, the pressure by at most 10 | one person changes a street, not the town's character (rule 3) | - | ok / ok: 14.7 and 0 |
| S12 | bounded | standing within -1000..1000, purse within 0..100000 | runaway numbers make office and trade meaningless | - | ok / ok: purse 120 to 5953 |
| S13 | no collapse | 90% of the residents alive at the end | a dying town is a stalled town | ok / ok: 15 of 15 | ok / ok |
| S14 | bounded | standing and trust at their 1000 clamp on at most a tenth of the days; no Elder by routine play within a quarter | a Councillor made by a watch a day is a hero by a snap of the fingers (VISION 2) | - | **MISS: Elder on day 30, Councillor by day 60, standing and trust at 1000 for 335 days** / ok: standing 450 from day 60, Warden (rank 3) from day 90, never Elder |
| S15 | bounded | one `sync_all` at the end costs at most twice its first day's + 0.1 s | a call that slows with the journey's age is a growing hitch | **MISS: 0.29 s a call on day 1, ~0.6 s by day 180, ~1.5 s by day 300** / ok: 41 ms to 80 ms | **MISS** / ok: 43 to 85 ms |
| S16 | bounded | process memory grows by at most 128 KB a day late in the run | a leak that grows with play ends a long game | 48 KB/day / ok: 310 to 326 MB | 55 KB/day / ok: 313 to 332 MB |
| S17 | bounded | the town's mean opinion of the player at or above 950 on at most a tenth of the days | a town that loves the player at the clamp no longer answers what they do | - | **MISS: 989-1000 from day 165 to ~200** / ok: highest 534 |

### What converged, stalled or blew up

- **Converged, as it should.** Moods live in the band all year and spread (sd about 20); nobody sits at a clamp. The
  fire lands within a day (`town_mood` 50 to -260) and the town comes back as it rebuilds (pressure -28 at the worst
  of the ruins on day 45, back to +6 by day 90); a war of the realm (days ~260-300, reason `war`) dips it again by
  about 12 and lifts. The player's year moves the town's mood by at most 15 from the quiet town: the particulars, not
  the character. Info rows reach their caps (12 per resident, 32 per notable) and stay there; relationships settle at
  82 (quiet) and 118 (player) rows; residents' opinions of each other hold their spread.
- **Stalled, fixed: the quiet town's gossip.** With nobody acting, Belorgard's people learned one fact (the seeded
  one) on the first night and nothing for the rest of the year: the store makes facts only from deeds. Now the
  Chronicle's own news of Belorgard and its realm's weightier news (importance 0.3+) reach one or two residents a day
  at most, second-hand, and gossip spreads them (`ValleyDeeds.take_town_news`, living models only): 48 facts in the
  quiet year.
- **Blew up, fixed: standing and trust.** A watch a day (`civic_service`, about +60 standing each) made the newcomer an
  Elder on day 30 and the realm's Councillor by day 60, and pinned standing and trust at 1000 for the rest of the year.
  Routine duty now earns standing only up to Warden (450) and less the nearer it gets
  (`ValleyRankVerbs.ROUTINE_STANDING_CEILING`); past that a realm raises you for deeds that matter.
- **Blew up, fixed: the player loved at the clamp.** Once the town's memories filled (day ~150), a fact pushed out of
  one memory and told again was judged again on every return (`PersonStore.add_info`), and each return also held off
  the fading: the town's mean opinion of the helper climbed from 430 to 1000 in three weeks and stayed there. A deed is
  now news for a month (`PersonStore.is_news`, `OPINION_NEWS_TICKS`): heard of later it no longer moves an opinion or
  holds off its fading. The opinion now peaks at 534 and fades to about 200 at the year's end while the player's
  weekly kindness and the odd theft keep it moving.
- **Blew up, fixed: `sync_all` (travel, deeds, sleep).** `ValleySession.sync_all` rebuilt every closed quest on each
  call: 0.29 s on day 1, about 1.5 s a call by day 300. It now skips quests settled on earlier syncs, as the living
  clock and the deeds already did (41-85 ms all year).
- **Blew up, fixed: unbounded tables.** The people's journal (the replay source; nothing reads it) grew a row per
  command and deed, 117 KB of save in a year; the deed log 120 KB (each record carries its Chronicle consequences);
  the event table one row per deed and fact forever; the notice feed's toasts, boards, waiting news and journal without
  limit (115 KB in the player's year). Now: the journal keeps its newest 64-127 entries, the deed log its newest 32
  (each with its `seq`), events nobody remembers are forgotten after 60 days (`PersonStore.forget_events`, nightly,
  with the watch's marks for them), and the notice feed keeps 64 toasts, 32 notices a board, 48 waiting items a place
  and 200 journal lines. The player's save is flat at about 320 KB from day 120 (was 546 KB and rising 1 KB a day).
- **Still open: the market is pinned at its band edges** (S6e; chronicle/ is another lane's, so the CI form reports
  it as KNOWN OPEN with its reason and still checks its planted fault). Belorgard's Chronicle settlement is a tier-0
  hamlet of 93 with no caravans of its own: grain sits at the floor (0.25) and the other seven goods at or near the
  ceiling (3.9-4.0) every day of the year, with stone the only good that moves (1.2 to 4.0, the fire's rebuilding).
  The market screen's prices follow (`ValleySurfaces` multipliers at their clamps). For the Chronicle lane: imports
  into a hamlet the player lives in, or the valley anchored to a settlement with a market.
- **Closed (V129, cloud X, docs/cloud/x/lives.md): births and deaths.** The walked town was a fixed cast of 15
  (`valley_cast.json`): nobody was born and nobody died but by the player's hand, while the Chronicle's hamlet lived
  its own demography. The Chronicle's toll by age, hunger and plague now falls on the walked people by their own ages
  (`TownLives`), an heir takes the empty post within days, and children are born. `test_lives_rules` holds the band.
- **Still open: memory grows about 16-19 MB a year** (static memory 310 to 326 MB quiet, 313 to 332 MB with the
  player, 48-55 KB a day, linear). None of the saves measured grows at that rate; not yet attributed (the Chronicle's
  event history, the quest director's closed quests and the notice feed's waiting news per place are the candidates).
  S16 holds it to 128 KB a day.
- **Noted, by design:** the player's purse runs up linearly (120 to 5953 coppers: the paid shift, the manor) with
  little to spend it on in the valley; the slot's own journal (`ValleySurfaces`, what the player reads) grows about
  100 B a day; the notice feed's waiting news is bounded per place, not in total.

### Verdict

Before: the quiet town stalled (one fact all year), the player's standing, trust and the town's love for them blew up
to their clamps, `sync_all` slowed fivefold within a year, and the people's save grew a kilobyte a day without bound.
After: every band but S6e holds over the year with and without the player; S6e (the market at its band edges) is the
Chronicle's, reported for its lane.

## U. Crowns taken by force, sieges remembered (cloud U, 2026-12-23): v2 + living politics and economy, with the probes

Plotters strike by a player's odds (`OP_STRIKE`), sieges are laid and lifted as events, a war names its grievance. 6 presets x 10 seeds x 300 years.
Before (run Z) 5 of 6; now every preset is within every band. The rise target stays where it was: met in 2, over in 2, under in 1, not held in 1.

### Rise and fall

Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year 300, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt.

One rose (realm) follows each realm by name through every decade: it held settlements but under 0.25 of them at some decade and over 0.40 at 2 decades running later; rose to the top: under 0.25, later the single largest realm (2 decades running). Presets with enough realms (median realms at year 10 >= 4) aim for a rise in 25% to 50% of runs (`world_vitality.py` RISE_*).

| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 9 of 10 | 0 of 10 | 7 of 10 | 10 of 10 | yes | 5.5 | 1.36 | 684.5 | 132.5 | 412.5 | 58 | 120.5 | 58.5 | 516 | 394.5 (97%) |
| `dark_age` | 0 of 10 | 0 of 10 | 4 of 10 | 4 of 10 | yes | 2 | 1.36 | 109.5 | 27.5 | 50.5 | 11 | 47 | 6.5 | 216 | 173.5 (99%) |
| `frontier_colonies` | 3 of 10 | 0 of 10 | 5 of 10 | 4 of 10 | no | 2 | 1.41 | 137 | 24 | 45.5 | 7.5 | 41.5 | 5.5 | 164 | 133 (93%) |
| `free_cities` | 0 of 10 | 0 of 10 | 6 of 10 | 6 of 10 | yes | 1.5 | 1.51 | 114.5 | 19 | 42 | 9 | 52 | 0 | 142.5 | 138.5 (97%) |
| `shattered_provinces` | 1 of 10 | 1 of 10 | 4 of 10 | 10 of 10 | yes | 5 | 1.30 | 808.5 | 199.5 | 468.5 | 69.5 | 138.5 | 47 | 643 | 471.5 (97%) |
| `daggerfall_classic` | 2 of 10 | 0 of 10 | 2 of 10 | 10 of 10 | yes | 5 | 1.30 | 1290.5 | 230.5 | 1384.5 | 94.5 | 216 | 139.5 | 1193.5 | 966.5 (97%) |

### Verdict

- `old_empire`: within every band
- `dark_age`: within every band
- `frontier_colonies`: within every band
- `free_cities`: within every band
- `shattered_provinces`: within every band
- `daggerfall_classic`: within every band

Rise target (a small realm rose in 25% to 50% of runs; presets with enough realms):

- `old_empire`: 7 of 10, over
- `dark_age`: 4 of 10, met
- `frontier_colonies`: 5 of 10, not held (too few realms)
- `free_cities`: 6 of 10, over
- `shattered_provinces`: 4 of 10, met
- `daggerfall_classic`: 2 of 10, under
