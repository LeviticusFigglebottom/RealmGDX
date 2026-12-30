# Result 1230_155715_worldgen_gt4 (part, 16:16 UTC, 3 to come)
- branch: claude/prod-worldgen-four-try3; run on be583258; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 4 not green; SCRIPT ERROR 0

**GT4 has eight: test_quarter_edge, test_settlement_looks, test_settlement_animals, test_settlement_voice, test_quarter_edge_places, test_biome_looks, test_hamlets_whole, test_quarters. In work.** The rest is GT11b's.

- test_quarter_edge: green (100 s).
- **test_settlement_animals: 52 of 53. Both rows that were red on try1 are cured:** seed 1's hamlet_5 (grain; its centre is a green now, no fold) has a cow, and nobody stands in a wall in hamlet_4. Red is one of the same kind elsewhere: seed 2, settlement_hamlet_5, worst 0.00 m past the fence, so one stands in a wall.
- **test_settlement_looks: red as on try1, the same 33 faults (the first twelve word for word), now all printed below. All 33 are an inn: "inn grows FORM, variant V".** They go over twelve forms (roundhouse 8, villa 8, burrow 4, yurt 4, townhouse 3, ...) and three variants, so it is no single form: 33 of the 40 or so inns of eight seeds do not pass the row's pairing.
  The row (test_settlement_looks.gd:98) lets an inn have the variant's own model or the one that `SettlementCity.culture_rules(rules, culture, tier).swap[type]` names. So for these 33 that swap is empty or another: by reading, not tried, the place takes its inn's form from its people by another road than `swap` for its tier (hamlets and villages of quarters), or it asks with another tier than `rec.tier`.
- **test_settlement_voice: VO4 red, and wider than on try1:** seed 1, days 3 and 4, told in 3 ways, has come to seed 3, days 3 and 4, told in 2 ways.

Every FAIL line uncut, with the indented lines before it:

### test_settlement_animals
```
FAIL seed 2: settlement_hamlet_5: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
FAILED (1)
```

### test_settlement_looks
```
       seed 1 settlement_hamlet_1: inn grows roundhouse, variant coaching_inn
       seed 1 settlement_hamlet_2: inn grows roundhouse, variant wayside_inn
       seed 1 settlement_hamlet_3: inn grows villa, variant inn_house
       seed 1 settlement_hamlet_4: inn grows burrow, variant alehouse
       seed 1 settlement_hamlet_5: inn grows burrow, variant alehouse
       seed 2 settlement_hamlet_1: inn grows burrow, variant inn_house
       seed 2 settlement_hamlet_3: inn grows roundhouse, variant alehouse
       seed 2 settlement_hamlet_4: inn grows roundhouse, variant wayside_inn
       seed 2 settlement_hamlet_5: inn grows roundhouse, variant wayside_inn
       seed 3 settlement_hamlet_1: inn grows villa, variant inn_house
       seed 3 settlement_hamlet_2: inn grows vent_house, variant wayside_inn
       seed 3 settlement_hamlet_3: inn grows roundhouse, variant alehouse
       seed 3 settlement_hamlet_4: inn grows townhouse, variant coaching_inn
       seed 3 settlement_hamlet_5: inn grows roundhouse, variant alehouse
       seed 4 settlement_hamlet_1: inn grows yurt, variant alehouse
       seed 4 settlement_hamlet_3: inn grows burrow, variant inn_house
       seed 4 settlement_hamlet_4: inn grows villa, variant coaching_inn
       seed 4 settlement_hamlet_5: inn grows townhouse, variant alehouse
       seed 5 settlement_hamlet_1: inn grows yurt, variant alehouse
       seed 5 settlement_hamlet_2: inn grows stabbur, variant inn_house
       seed 5 settlement_hamlet_3: inn grows stilt_house, variant wayside_inn
       seed 5 settlement_hamlet_5: inn grows vent_house, variant coaching_inn
       seed 6 settlement_hamlet_1: inn grows yurt, variant coaching_inn
       seed 6 settlement_hamlet_2: inn grows villa, variant alehouse
       seed 6 settlement_hamlet_4: inn grows wind_house, variant wayside_inn
       seed 6 settlement_hamlet_5: inn grows villa, variant wayside_inn
       seed 7 settlement_hamlet_1: inn grows stilt_house, variant alehouse
       seed 7 settlement_hamlet_3: inn grows yurt, variant wayside_inn
       seed 7 settlement_hamlet_4: inn grows villa, variant inn_house
       seed 7 settlement_hamlet_5: inn grows villa, variant alehouse
       seed 8 settlement_hamlet_1: inn grows townhouse, variant alehouse
       seed 8 settlement_hamlet_3: inn grows roundhouse, variant wayside_inn
       seed 8 settlement_hamlet_5: inn grows villa, variant alehouse
FAIL plots_of: 234 plots, every one sound (33 faults)
```

### test_settlement_voice
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 1 day 3: 3 in 3 ways", " of seed 1 day 4: 3 in 3 ways", " of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
```

### test_settlement_animals, its flock lines
```
  seed 1 settlement_hamlet_1 (trade, market, tavern, posting_house, trading_post, roundhouse, blackhouse, blackhouse): cat x1, cockerel x1, dog x1, hen x6, horse x2, mule x1
  seed 1 settlement_hamlet_2 (iron, forge_yard, tavern, smithy, armourer, roundhouse, blackhouse, blackhouse): cat x1, dog x1, hen x7, horse x2
  seed 1 settlement_hamlet_3 (grain, well_square, tavern, watermill, granary, villa, insula, insula): cat x2, cockerel x1, cow x5, dog x1, hen x6, horse x2, mule x1, pig x1
  seed 1 settlement_hamlet_4 (timber, timber_yard, tavern, sawmill, burrow_long, hat_house, hat_house): cat x1, cockerel x1, dog x1, goat x2, hen x7, horse x2, mule x2, pig x1
  seed 1 settlement_hamlet_5 (grain, green, tavern, brewery, barn, burrow_long, burrow): cockerel x1, cow x1, dog x1, hen x8, horse x2, mule x1, pig x1
  seed 1: slowest steady tick of the director with the crowd and animals 47.10 ms
  seed 2 settlement_hamlet_1 (timber, timber_yard, tavern, sawmill, burrow_long, hat_house, hat_house): cockerel x1, dog x1, goat x2, hen x8, horse x2, mule x3, pig x2
  seed 2 settlement_hamlet_2 (grain, well_square, tavern, windmill, stabbur, stilt_long, stilt_house, stilt_house): cat x1, cockerel x1, cow x2, dog x1, hen x7, horse x2, mule x1, pig x2
  seed 2 settlement_hamlet_3 (cloth, fold, tavern, chapel, weaver, roundhouse, blackhouse, blackhouse, blackhouse): cat x1, dog x1, goat x2, hen x7, horse x1, sheep x6
  seed 2 settlement_hamlet_4 (fish, fold, tavern, watchtower, farmstead, barn, roundhouse, blackhouse, blackhouse): cockerel x1, dog x1, hen x6, horse x2, mule x1, pig x2, sheep x5
  seed 2 settlement_hamlet_5 (iron, well_square, tavern, mine_head, kiln_works, roundhouse, blackhouse, blackhouse): cat x1, cockerel x1, dog x1, hen x8, horse x2, mule x2
  seed 2: slowest steady tick of the director with the crowd and animals 12.70 ms
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_edge | - | PASS | 100 | 3.0 | 0 | - | be583258 |
| test_settlement_animals | - | RED (exit 1) | 249 | 3.2 | 0 | - | be583258 |
| test_settlement_looks | - | RED (exit 1) | 458 | 3.2 | 0 | - | be583258 |
| test_settlement_voice | - | RED (exit 1) | 241 | 3.2 | 0 | - | be583258 |
| test_biome_looks | - | RED (exit 1) | 426 | 3.2 | 0 | - | be583258 |

test_settlement_animals, the failing lines:
```
FAIL seed 2: settlement_hamlet_5: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
SUMMARY 52/53
```

test_settlement_looks, the failing lines:
```
FAIL plots_of: 234 plots, every one sound (33 faults)
SUMMARY 13/14
```

test_settlement_voice, the failing lines:
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 1 day 3: 3 in 3 ways", " of seed 1 day 4: 3 in 3 ways", " of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
```

test_biome_looks, the failing lines:
```
FAIL the map builds on workers in 69183 ms
FAIL every border changes colour over >= 20 m ([10, 14, 15, 16, 17, 18, 22, 25, 33, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

To come: test_quarter_edge_places, test_hamlets_whole, test_quarters
