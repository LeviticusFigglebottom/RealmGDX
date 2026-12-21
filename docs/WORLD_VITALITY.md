# World vitality (Stage 3, 2026-12-21)

Runs of `tools/world_vitality/world_vitality.py` on `chronicle_cli` built from `claude/duet-stage3` (Linux), 6 presets x 10 seeds x 300 years, each with small causes at year 5 (two in runs A to C; run D adds a player's first year of deeds and a ruler's war). Bands and what they mean: `docs/VISION.md` section 4.

| Run | Knobs | Presets within every band |
| --- | --- | ---: |
| A. Before Stage 3: what New Journey made | `world.generator = classic`, `politics.model = auto` | 0 of 6 |
| B. The v2 map | `world.generator = v2` | 1 of 6 before the stores; **3 of 6** with the living stores (old_empire, free_cities, daggerfall_classic) |
| C. Living politics, the economy as it was | `world.generator = classic`, `politics.model = living` | 6 of 6 (before the markets band) |
| D. **Now: what New Journey makes** | `world.generator = classic`, `politics.model = living`, `economy.model = living` | **6 of 6** (markets band included) |

Regenerate:

```
make -C chronicle build/linux/chronicle_cli
python3 tools/world_vitality/world_vitality.py --set politics.model=living --set economy.model=living --out /tmp/now.md
python3 tools/world_vitality/world_vitality.py --set politics.model=living --out /tmp/living.md
python3 tools/world_vitality/world_vitality.py --set world.generator=classic --out /tmp/classic.md
python3 tools/world_vitality/world_vitality.py --set world.generator=v2 --out /tmp/v2.md
```

## D. Now: classic map, living politics and economy (New Journey default), with the player and ruler probes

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
