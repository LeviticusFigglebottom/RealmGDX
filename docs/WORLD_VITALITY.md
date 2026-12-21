# World vitality baseline (Stage 3, 2026-12-21)

Two runs of `tools/world_vitality/world_vitality.py` on `chronicle_cli` built from `claude/duet-stage3` (Linux). The first is the shipped default (`world.generator = classic`, what New Journey uses today); the second is `world.generator = v2`. Bands and what they mean: `docs/VISION.md` section 4. Regenerate:

```
make -C chronicle build/linux/chronicle_cli
python3 tools/world_vitality/world_vitality.py --out /tmp/classic.md
python3 tools/world_vitality/world_vitality.py --set world.generator=v2 --out /tmp/v2.md
```

## A. Shipped default (`classic`)

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite s1@y5`. Seeds [1, 2, 3, 4, 5, 6]. Knobs: defaults. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 2 | 1.00 / 1.16 | 0.93 / 1.00 | 1.00 | 229 | 20.0 | - | - | - |
| `old_empire` | 50 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.27 | 179 | 7.5 | 0.00 | 0.00 / 0.00 | 0.01 / 0.00 / 0.00 |
| `old_empire` | 100 | 2 | 1.00 / 1.13 | 0.94 / 1.00 | 1.29 | 215 | 2.0 | 1.00 | 0.12 / 0.22 | 0.01 / 0.13 / 0.07 |
| `old_empire` | 200 | 2.5 | 1.00 / 1.52 | 0.79 / 1.00 | 1.26 | 261 | 17.0 | 1.00 | 0.88 / 1.00 | 0.07 / 0.35 / 0.24 |
| `old_empire` | 300 | 2 | 1.00 / 1.64 | 0.72 / 1.00 | 1.29 | 222 | 4.0 | 1.00 | 1.00 / 1.00 | 0.04 / 0.33 / 0.13 |
| `dark_age` | 10 | 2 | 1.00 / 1.69 | 0.72 / 1.00 | 1.00 | 109 | 20.0 | - | - | - |
| `dark_age` | 50 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.27 | 101 | 7.5 | 0.15 | 0.00 / 0.55 | 0.01 / 0.00 / 0.00 |
| `dark_age` | 100 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.22 | 108 | 0.0 | 0.50 | 0.00 / 1.00 | 0.05 / 0.00 / 0.00 |
| `dark_age` | 200 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.13 | 109 | 1.0 | 1.00 | 0.00 / 1.00 | 0.16 / 0.00 / 0.00 |
| `dark_age` | 300 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.04 | 94 | 2.0 | 1.00 | 0.00 / 1.00 | 0.10 / 0.00 / 0.00 |
| `frontier_colonies` | 10 | 5 | 1.57 / 3.35 | 0.42 / 0.79 | 1.00 | 144 | 10.0 | - | - | - |
| `frontier_colonies` | 50 | 2 | 1.15 / 1.77 | 0.71 / 0.93 | 1.26 | 114 | 17.5 | 0.00 | 0.00 / 0.18 | 0.01 / 0.00 / 0.00 |
| `frontier_colonies` | 100 | 2 | 1.00 / 1.43 | 0.82 / 1.00 | 1.36 | 115 | 6.0 | 0.50 | 0.07 / 1.00 | 0.01 / 0.04 / 0.07 |
| `frontier_colonies` | 200 | 2 | 1.00 / 1.60 | 0.75 / 1.00 | 1.43 | 107 | 3.0 | 1.00 | 0.07 / 1.00 | 0.01 / 0.03 / 0.00 |
| `frontier_colonies` | 300 | 2 | 1.00 / 1.43 | 0.82 / 1.00 | 1.48 | 115 | 4.0 | 1.00 | 0.07 / 1.00 | 0.02 / 0.04 / 0.07 |
| `free_cities` | 10 | 2.5 | 1.15 / 1.98 | 0.61 / 0.93 | 1.00 | 110 | 100.0 | - | - | - |
| `free_cities` | 50 | 2 | 1.00 / 1.82 | 0.64 / 1.00 | 1.24 | 94 | 10.0 | 0.04 | 0.07 / 0.29 | 0.01 / 0.04 / 0.07 |
| `free_cities` | 100 | 2 | 1.00 / 1.77 | 0.68 / 1.00 | 1.28 | 96 | 4.0 | 0.61 | 0.04 / 0.29 | 0.02 / 0.01 / 0.04 |
| `free_cities` | 200 | 2 | 1.00 / 1.77 | 0.68 / 1.00 | 1.33 | 92 | 3.0 | 1.00 | 0.04 / 0.29 | 0.04 / 0.01 / 0.04 |
| `free_cities` | 300 | 2 | 1.00 / 1.77 | 0.68 / 1.00 | 1.20 | 98 | 2.0 | 1.00 | 0.04 / 0.29 | 0.03 / 0.01 / 0.04 |
| `shattered_provinces` | 10 | 5 | 2.42 / 3.16 | 0.42 / 0.58 | 1.00 | 443 | 400.0 | - | - | - |
| `shattered_provinces` | 50 | 1 | 1.00 / 1.00 | 1.00 / 1.00 | 1.22 | 301 | 47.5 | 0.00 | 0.16 / 1.00 | 0.01 / 0.08 / 0.07 |
| `shattered_provinces` | 100 | 1.5 | 1.00 / 1.47 | 0.81 / 1.00 | 1.24 | 317 | 2.0 | 1.00 | 0.43 / 1.00 | 0.04 / 0.22 / 0.18 |
| `shattered_provinces` | 200 | 2.5 | 1.44 / 1.85 | 0.66 / 0.81 | 1.15 | 327 | 10.0 | 1.00 | 1.00 / 1.00 | 0.06 / 0.32 / 0.18 |
| `shattered_provinces` | 300 | 2.5 | 1.55 / 1.97 | 0.62 / 0.77 | 1.12 | 291 | 7.0 | 1.00 | 1.00 / 1.00 | 0.10 / 0.21 / 0.12 |
| `daggerfall_classic` | 10 | 4 | 1.92 / 3.01 | 0.43 / 0.60 | 1.00 | 802 | 160.0 | - | - | - |
| `daggerfall_classic` | 50 | 2 | 1.00 / 1.54 | 0.77 / 1.00 | 1.23 | 699 | 37.5 | 0.66 | 0.09 / 0.87 | 0.01 / 0.13 / 0.09 |
| `daggerfall_classic` | 100 | 3.5 | 1.56 / 2.66 | 0.48 / 0.77 | 1.19 | 811 | 6.0 | 1.00 | 0.68 / 0.96 | 0.04 / 0.29 / 0.14 |
| `daggerfall_classic` | 200 | 4.5 | 2.32 / 3.38 | 0.40 / 0.52 | 1.06 | 760 | 85.0 | 1.00 | 0.97 / 1.00 | 0.06 / 0.37 / 0.20 |
| `daggerfall_classic` | 300 | 4.5 | 2.68 / 2.98 | 0.39 / 0.57 | 0.96 | 715 | 19.0 | 1.00 | 0.99 / 1.00 | 0.09 / 0.41 / 0.22 |

### Verdict

- `old_empire`: **MISSES** eff_realms (seeds [1, 2, 3, 4, 5, 6]); realms (seeds [1, 2, 3, 4, 6])
- `dark_age`: **MISSES** eff_realms (seeds [1, 2, 3, 4, 5, 6]); realms (seeds [1, 2, 3, 4, 5, 6]); top_share (seeds [1, 2, 3, 4, 5, 6])
- `frontier_colonies`: **MISSES** eff_realms (seeds [3, 4, 5, 6]); realms (seeds [4, 5]); top_share (seeds [3, 4, 5])
- `free_cities`: **MISSES** eff_realms (seeds [1, 2]); realms (seeds [1, 2]); top_share (seeds [1, 2])
- `shattered_provinces`: **MISSES** eff_realms (seeds [3, 4, 5, 6]); realms (seeds [2, 4, 5, 6])
- `daggerfall_classic`: within every band

## B. `world.generator = v2`

Bands: `docs/VISION.md` section 4.2. Small causes at year 5: temper `--nudge ruler:ambitious:40@y5`, fire `--ignite s1@y5`. Seeds [1, 2, 3, 4, 5, 6]. Knobs: `world.generator=v2`. A preset fails a band when more than 1 seed(s) miss it.

| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 10 | 5 | 1.16 / 1.41 | 0.84 / 0.93 | 1.00 | 370 | 10.0 | - | - | - |
| `old_empire` | 50 | 5.5 | 1.16 / 3.46 | 0.42 / 0.93 | 0.97 | 307 | 17.5 | 0.89 | 0.46 / 0.70 | 0.01 / 0.16 / 0.06 |
| `old_empire` | 100 | 4.5 | 1.29 / 2.62 | 0.49 / 0.88 | 0.64 | 354 | 20.0 | 1.00 | 0.69 / 0.90 | 0.06 / 0.26 / 0.14 |
| `old_empire` | 200 | 4.5 | 1.23 / 3.03 | 0.44 / 0.90 | 0.34 | 306 | 46.0 | 1.00 | 0.80 / 1.00 | 0.12 / 0.23 / 0.09 |
| `old_empire` | 300 | 3 | 1.16 / 1.95 | 0.65 / 0.93 | 0.31 | 206 | 26.0 | 1.00 | 0.80 / 1.00 | 0.13 / 0.46 / 0.11 |
| `dark_age` | 10 | 3.5 | 2.20 / 2.80 | 0.47 / 0.60 | 1.00 | 375 | 10.0 | - | - | - |
| `dark_age` | 50 | 4 | 1.80 / 2.61 | 0.50 / 0.70 | 0.71 | 218 | 27.5 | 0.70 | 0.23 / 0.45 | 0.05 / 0.22 / 0.13 |
| `dark_age` | 100 | 3 | 1.92 / 2.35 | 0.55 / 0.60 | 0.39 | 223 | 20.0 | 1.00 | 0.45 / 0.90 | 0.16 / 0.29 / 0.17 |
| `dark_age` | 200 | 3.5 | 1.69 / 2.52 | 0.47 / 0.75 | 0.18 | 123 | 12.0 | 1.00 | 0.53 / 0.95 | 0.36 / 0.20 / 0.10 |
| `dark_age` | 300 | 4 | 1.92 / 2.73 | 0.45 / 0.70 | 0.09 | 72 | 16.0 | 1.00 | 0.62 / 0.95 | 0.64 / 0.24 / 0.15 |
| `frontier_colonies` | 10 | 3.5 | 1.94 / 2.45 | 0.53 / 0.60 | 1.00 | 298 | 0.0 | - | - | - |
| `frontier_colonies` | 50 | 2.5 | 1.80 / 2.16 | 0.55 / 0.67 | 0.98 | 169 | 15.0 | 0.00 | 0.05 / 0.19 | 0.03 / 0.03 / 0.05 |
| `frontier_colonies` | 100 | 3 | 1.62 / 2.11 | 0.60 / 0.76 | 0.68 | 147 | 32.0 | 1.00 | 0.31 / 0.67 | 0.07 / 0.19 / 0.12 |
| `frontier_colonies` | 200 | 2.5 | 1.80 / 1.96 | 0.64 / 0.67 | 0.27 | 94 | 11.0 | 1.00 | 0.36 / 0.62 | 0.22 / 0.24 / 0.14 |
| `frontier_colonies` | 300 | 3 | 1.32 / 2.14 | 0.55 / 0.86 | 0.17 | 85 | 6.0 | 1.00 | 0.36 / 1.00 | 0.14 / 0.19 / 0.12 |
| `free_cities` | 10 | 4.5 | 2.51 / 3.50 | 0.39 / 0.50 | 1.00 | 158 | 20.0 | - | - | - |
| `free_cities` | 50 | 5 | 2.18 / 3.22 | 0.43 / 0.64 | 0.94 | 116 | 20.0 | 0.14 | 0.00 / 0.21 | 0.00 / 0.00 / 0.00 |
| `free_cities` | 100 | 5 | 2.18 / 3.27 | 0.46 / 0.64 | 0.75 | 129 | 22.0 | 0.89 | 0.11 / 0.36 | 0.02 / 0.06 / 0.04 |
| `free_cities` | 200 | 4.5 | 2.18 / 3.27 | 0.43 / 0.64 | 0.56 | 125 | 10.0 | 1.00 | 0.29 / 0.50 | 0.21 / 0.11 / 0.04 |
| `free_cities` | 300 | 5 | 1.85 / 3.53 | 0.39 / 0.71 | 0.42 | 98 | 22.0 | 1.00 | 0.39 / 0.79 | 0.17 / 0.25 / 0.11 |
| `shattered_provinces` | 10 | 8 | 3.58 / 5.00 | 0.30 / 0.42 | 1.00 | 766 | 530.0 | - | - | - |
| `shattered_provinces` | 50 | 5.5 | 3.25 / 3.61 | 0.36 / 0.44 | 0.93 | 462 | 175.0 | 0.83 | 0.33 / 0.71 | 0.02 / 0.21 / 0.09 |
| `shattered_provinces` | 100 | 7.5 | 3.11 / 4.01 | 0.32 / 0.48 | 0.66 | 447 | 166.0 | 1.00 | 0.51 / 0.90 | 0.04 / 0.16 / 0.06 |
| `shattered_provinces` | 200 | 8 | 2.99 / 3.09 | 0.47 / 0.52 | 0.41 | 422 | 68.0 | 1.00 | 0.72 / 1.00 | 0.06 / 0.36 / 0.11 |
| `shattered_provinces` | 300 | 6 | 2.87 / 3.22 | 0.45 / 0.50 | 0.39 | 288 | 91.0 | 1.00 | 0.98 / 1.00 | 0.12 / 0.18 / 0.08 |
| `daggerfall_classic` | 10 | 8 | 2.70 / 3.64 | 0.37 / 0.56 | 1.00 | 1631 | 210.0 | - | - | - |
| `daggerfall_classic` | 50 | 9 | 1.46 / 5.75 | 0.28 / 0.82 | 0.91 | 1214 | 122.5 | 1.00 | 0.53 / 0.76 | 0.01 / 0.35 / 0.09 |
| `daggerfall_classic` | 100 | 8.5 | 1.75 / 5.76 | 0.24 / 0.74 | 0.67 | 1184 | 96.0 | 1.00 | 0.72 / 0.79 | 0.04 / 0.26 / 0.11 |
| `daggerfall_classic` | 200 | 8.5 | 2.38 / 5.27 | 0.28 / 0.62 | 0.51 | 871 | 293.0 | 1.00 | 0.75 / 0.86 | 0.08 / 0.25 / 0.08 |
| `daggerfall_classic` | 300 | 9 | 1.55 / 4.60 | 0.31 / 0.80 | 0.42 | 612 | 67.0 | 1.00 | 0.82 / 1.00 | 0.08 / 0.24 / 0.08 |

### Verdict

- `old_empire`: **MISSES** eff_realms (seeds [1, 3]); pop (seeds [5, 6]); top_share (seeds [1, 3])
- `dark_age`: **MISSES** event_rate (seeds [2, 5, 6]); pop (seeds [1, 2, 3, 5, 6])
- `frontier_colonies`: **MISSES** event_rate (seeds [2, 5]); pop (seeds [2, 5])
- `free_cities`: within every band
- `shattered_provinces`: **MISSES** pop (seeds [5, 6])
- `daggerfall_classic`: **MISSES** event_rate (seeds [4, 6])
