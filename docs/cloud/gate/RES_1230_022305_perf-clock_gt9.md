# Result 1230_022305_perf-clock_gt9 (complete, by GT9)
- branch: claude/prod-perf-r29c @ 7c2fe4a9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 05:34 UTC: test_we_sickness_journey, test_we_country_e2e, test_villains_journey, test_we_snow_seen, test_life_law_country.** What is not named here is free. **GT11b: these are from the END of your list of 05:20 UTC (you took it whole, ten had not begun). Please leave them out;** if one runs already, both rows count.
- test_we_country_e2e CW4, one row red: after F9 the weather is "rain" at once, while the turn to it (tick 2875420) is still to come. Green on 6cde8006 by GT3 (197 s). Once more here and on 6cde8006 in this box, next.
- **test_we_country_e2e CW4: REAL, this branch's, and proved with a print in a scratch copy** (red 3 of 3 here, the scratch copy's included; GT3 has 6cde8006 green). **After F9 the player gets other weather than he saved:** clear became rain, though the turn was still to come.
  - Why: while the save loads he stands for a moment at the start of the world. The print: `jump 475 m, dt 0.00 s, (299.9, 29.0, 368.9) -> (0.03, 3.3, 0.03), limit 60`. RegionWeatherCarry.set_down (region_weather_carry.gd:45) takes a way longer than 60 m + 25 m for each second since the last look for a waystone, and gives him that land's own weather at once.
  - `_carry_weather_biome` now measures those seconds by play_ms() (living_valley.gd), and a load is no play time, so they are 0. By the machine's clock the length of the load itself was added to the limit.
  - By that, the old way was right only because a load is slow: 475 m need some 17 s. On a quick PC the same jump could turn the weather on 6cde8006 as well. That is a conclusion from the formula, not seen.
  - A cure to consider (not tried): forget `_carry_at` (Vector3.INF; set_down then answers false) when a save is loaded, until he stands where the record puts him.
  - The base here: 6cde8006 PASS (346 s), same box, a planner beside it. So new, and this branch's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_sickness_journey | 7c2fe4a9 | pass | 381 | 4.8 | 0 |
| test_we_country_e2e | 7c2fe4a9 | **FAIL** rc=1 | 225 | 4.9 | 0 |
| test_villains_journey | 7c2fe4a9 | pass | 305 | 5.0 | 0 |
| test_we_snow_seen | 7c2fe4a9 | pass | 213 | 5.1 | 0 |
| test_life_law_country | 7c2fe4a9 | pass | 822 | 5.3 | 0 |
| test_we_country_e2e (again) | 7c2fe4a9 | **FAIL** rc=1 | 265 | 4.9 | 0 |
| test_we_country_e2e (base) | 6cde8006 | pass | 346 | 4.9 | 0 |

**test_we_country_e2e** @ 7c2fe4a9 (rc=1, 225 s)
```
FAIL CW4 F9 gives back the land, its ground and the turn to come  [["fen", "clear", 9555, 0, 749, 2875420] -> ["fen", "rain", 9555, 0, 749, 2875420]]
```

**test_we_country_e2e (again)** @ 7c2fe4a9 (rc=1, 265 s)
```
FAIL CW4 F9 gives back the land, its ground and the turn to come  [["fen", "clear", 9555, 0, 749, 2875420] -> ["fen", "rain", 9555, 0, 749, 2875420]]
```
