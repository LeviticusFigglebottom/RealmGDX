# Result 1230_155715_worldgen_gt4 (final)
- branch: claude/prod-worldgen-four-try3; run on be583258; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 7 not green; SCRIPT ERROR 0

**GT4 has eight: test_quarter_edge, test_settlement_looks, test_settlement_animals, test_settlement_voice, test_quarter_edge_places, test_biome_looks, test_hamlets_whole, test_quarters. In work.** The rest is GT11b's.

- test_quarter_edge: green (100 s).
- **test_settlement_animals: 52 of 53. Both rows that were red on try1 are cured:** seed 1's hamlet_5 (grain; its centre is a green now, no fold) has a cow, and nobody stands in a wall in hamlet_4. Red is one of the same kind elsewhere: seed 2, settlement_hamlet_5, worst 0.00 m past the fence, so one stands in a wall.
- **test_settlement_looks: red as on try1, the same 33 faults (the first twelve word for word), now all printed below. All 33 are an inn: "inn grows FORM, variant V".** They go over twelve forms (roundhouse 8, villa 8, burrow 4, yurt 4, townhouse 3, ...) and three variants, so it is no single form: 33 of the 40 or so inns of eight seeds do not pass the row's pairing.
  The row (test_settlement_looks.gd:98) lets an inn have the variant's own model or the one that `SettlementCity.culture_rules(rules, culture, tier).swap[type]` names. So for these 33 that swap is empty or another: by reading, not tried, the place takes its inn's form from its people by another road than `swap` for its tier (hamlets and villages of quarters), or it asks with another tier than `rec.tier`.
- **test_settlement_voice: VO4 red, and wider than on try1:** seed 1, days 3 and 4, told in 3 ways, has come to seed 3, days 3 and 4, told in 2 ways.
- **test_biome_looks: 354 of 356, two rows red** (corrected 16:20 UTC: at first this said one row and all borders ok, which was wrong).
  - **"every border changes colour over >= 20 m": six of 54 are narrower: 10, 14, 15, 16, 17 and 18 m.** **All six are one stretch of one border: birch_hills to pine_upland from (-471, 167) to (-486, 119), some fifty metres long;** there the steps back are larger too, 5 to 17 %. Their lines are in the list at the end. The three other rows of each border (step, monotone, patchy) are all ok.
  - The clock's: the map took 69.2 s to build on workers, with two other games on the four cores (earlier rounds, other boxes: 29.7 to 44.9 s). start() on the main thread 12.8 ms.
- **test_hamlets_whole: one row red, two faults in it, both in seed 4 on hot ground:** hamlet_2, a field lies 1.06 m off its land at (431.2, 60.9); hamlet_4, quarter q0 pens, its middle is a water_trough and not its great_pens.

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

### test_biome_looks
```
FAIL the map builds on workers in 69183 ms
FAIL every border changes colour over >= 20 m ([10, 14, 15, 16, 17, 18, 22, 25, 33, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

### test_hamlets_whole
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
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

### test_biome_looks, map and borders
```
     seed 1 biomes ["alpine", "birch_hills", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"], extent [P: (-4352.0, -4352.0), S: (8704.0, 8704.0)]
     map 2176 x 2176 texels at 4.0 m, start (main thread) 12.8 ms, worker build 69183 ms
     border highland_moor -> alpine at (1020, 0): change 0.188, 10-90 % width 41 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 30, a third land 0.00
     border highland_moor -> deepwood at (474, 399): change 0.189, 10-90 % width 37 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 32, a third land 0.00
     border blossom_vale -> highland_moor at (92, 532): change 0.272, 10-90 % width 48 m, biggest 1 m step 4 %, worst step back 1 %, patchy metres 35, a third land 0.00
     border temperate_meadow -> blossom_vale at (-434, 742): change 0.134, 10-90 % width 36 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 21, a third land 0.00
     border birch_hills -> pine_upland at (-471, 167): change 0.239, 10-90 % width 16 m, biggest 1 m step 7 %, worst step back 9 %, patchy metres 15, a third land 0.20
     border birch_hills -> pine_upland at (-468, -175): change 0.234, 10-90 % width 41 m, biggest 1 m step 4 %, worst step back 12 %, patchy metres 52, a third land 0.00
     border birch_hills -> pine_upland at (-441, -784): change 0.263, 10-90 % width 34 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 24, a third land 0.00
     border highland_moor -> alpine at (760, -619): change 0.188, 10-90 % width 66 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 30, a third land 0.00
     border highland_moor -> alpine at (1020, 17): change 0.188, 10-90 % width 43 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 41, a third land 0.00
     border highland_moor -> deepwood at (498, 434): change 0.189, 10-90 % width 79 m, biggest 1 m step 3 %, worst step back 19 %, patchy metres 38, a third land 0.00
     border blossom_vale -> highland_moor at (83, 534): change 0.272, 10-90 % width 45 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 29, a third land 0.00
     border temperate_meadow -> blossom_vale at (-447, 735): change 0.134, 10-90 % width 25 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 20, a third land 0.00
     border birch_hills -> pine_upland at (-474, 160): change 0.225, 10-90 % width 10 m, biggest 1 m step 12 %, worst step back 17 %, patchy metres 7, a third land 0.14
     border birch_hills -> pine_upland at (-502, -198): change 0.263, 10-90 % width 108 m, biggest 1 m step 4 %, worst step back 13 %, patchy metres 49, a third land 0.00
     border birch_hills -> pine_upland at (-428, -792): change 0.263, 10-90 % width 47 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 29, a third land 0.00
     border highland_moor -> alpine at (770, -606): change 0.188, 10-90 % width 120 m, biggest 1 m step 4 %, worst step back 15 %, patchy metres 42, a third land 0.00
     border highland_moor -> alpine at (1019, 34): change 0.188, 10-90 % width 49 m, biggest 1 m step 8 %, worst step back 0 %, patchy metres 34, a third land 0.00
     border highland_moor -> deepwood at (490, 442): change 0.189, 10-90 % width 80 m, biggest 1 m step 3 %, worst step back 19 %, patchy metres 45, a third land 0.00
     border blossom_vale -> highland_moor at (74, 535): change 0.272, 10-90 % width 48 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 31, a third land 0.00
     border temperate_meadow -> blossom_vale at (-459, 727): change 0.134, 10-90 % width 33 m, biggest 1 m step 5 %, worst step back 0 %, patchy metres 22, a third land 0.00
     border birch_hills -> pine_upland at (-476, 152): change 0.226, 10-90 % width 15 m, biggest 1 m step 13 %, worst step back 16 %, patchy metres 7, a third land 0.07
     border birch_hills -> pine_upland at (-499, -206): change 0.263, 10-90 % width 119 m, biggest 1 m step 3 %, worst step back 15 %, patchy metres 56, a third land 0.00
     border birch_hills -> pine_upland at (-415, -799): change 0.263, 10-90 % width 49 m, biggest 1 m step 7 %, worst step back 1 %, patchy metres 27, a third land 0.00
     border highland_moor -> alpine at (780, -593): change 0.188, 10-90 % width 90 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 37, a third land 0.00
     border highland_moor -> alpine at (1019, 51): change 0.188, 10-90 % width 54 m, biggest 1 m step 6 %, worst step back 4 %, patchy metres 37, a third land 0.01
     border highland_moor -> deepwood at (483, 450): change 0.189, 10-90 % width 78 m, biggest 1 m step 3 %, worst step back 16 %, patchy metres 46, a third land 0.00
     border blossom_vale -> highland_moor at (65, 536): change 0.272, 10-90 % width 73 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 50, a third land 0.00
     border temperate_meadow -> blossom_vale at (-471, 720): change 0.134, 10-90 % width 58 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 23, a third land 0.00
     border birch_hills -> pine_upland at (-479, 144): change 0.228, 10-90 % width 14 m, biggest 1 m step 8 %, worst step back 15 %, patchy metres 13, a third land 0.03
     border birch_hills -> pine_upland at (-532, -231): change 0.263, 10-90 % width 113 m, biggest 1 m step 3 %, worst step back 16 %, patchy metres 71, a third land 0.00
     border birch_hills -> pine_upland at (-401, -806): change 0.263, 10-90 % width 50 m, biggest 1 m step 6 %, worst step back 0 %, patchy metres 34, a third land 0.00
     border highland_moor -> alpine at (758, -556): change 0.188, 10-90 % width 104 m, biggest 1 m step 4 %, worst step back 24 %, patchy metres 56, a third land 0.00
     border highland_moor -> alpine at (1018, 69): change 0.188, 10-90 % width 45 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 28, a third land 0.11
     border highland_moor -> deepwood at (475, 458): change 0.189, 10-90 % width 64 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 43, a third land 0.00
     border blossom_vale -> highland_moor at (56, 537): change 0.272, 10-90 % width 82 m, biggest 1 m step 4 %, worst step back 17 %, patchy metres 46, a third land 0.00
     border temperate_meadow -> blossom_vale at (-483, 712): change 0.134, 10-90 % width 61 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 41, a third land 0.00
     border birch_hills -> pine_upland at (-481, 135): change 0.238, 10-90 % width 17 m, biggest 1 m step 6 %, worst step back 10 %, patchy metres 18, a third land 0.00
     border birch_hills -> pine_upland at (-528, -239): change 0.263, 10-90 % width 120 m, biggest 1 m step 2 %, worst step back 21 %, patchy metres 69, a third land 0.00
     border birch_hills -> pine_upland at (-388, -812): change 0.263, 10-90 % width 52 m, biggest 1 m step 6 %, worst step back 9 %, patchy metres 38, a third land 0.00
     border highland_moor -> alpine at (767, -543): change 0.188, 10-90 % width 122 m, biggest 1 m step 5 %, worst step back 16 %, patchy metres 69, a third land 0.00
     border highland_moor -> deepwood at (467, 466): change 0.188, 10-90 % width 52 m, biggest 1 m step 2 %, worst step back 1 %, patchy metres 43, a third land 0.00
     border blossom_vale -> highland_moor at (47, 538): change 0.272, 10-90 % width 83 m, biggest 1 m step 3 %, worst step back 22 %, patchy metres 45, a third land 0.00
     border temperate_meadow -> blossom_vale at (-495, 703): change 0.134, 10-90 % width 63 m, biggest 1 m step 4 %, worst step back 11 %, patchy metres 39, a third land 0.00
     border birch_hills -> pine_upland at (-484, 127): change 0.248, 10-90 % width 22 m, biggest 1 m step 7 %, worst step back 6 %, patchy metres 20, a third land 0.00
     border birch_hills -> pine_upland at (-524, -248): change 0.263, 10-90 % width 105 m, biggest 1 m step 3 %, worst step back 11 %, patchy metres 72, a third land 0.00
     border birch_hills -> pine_upland at (-390, -855): change 0.263, 10-90 % width 71 m, biggest 1 m step 6 %, worst step back 26 %, patchy metres 39, a third land 0.00
     border highland_moor -> alpine at (743, -508): change 0.188, 10-90 % width 107 m, biggest 1 m step 5 %, worst step back 17 %, patchy metres 65, a third land 0.00
     border highland_moor -> deepwood at (459, 474): change 0.189, 10-90 % width 79 m, biggest 1 m step 5 %, worst step back 4 %, patchy metres 41, a third land 0.00
     border blossom_vale -> highland_moor at (38, 539): change 0.272, 10-90 % width 70 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 50, a third land 0.00
     border temperate_meadow -> blossom_vale at (-507, 695): change 0.134, 10-90 % width 49 m, biggest 1 m step 9 %, worst step back 8 %, patchy metres 18, a third land 0.00
     border birch_hills -> pine_upland at (-486, 119): change 0.250, 10-90 % width 18 m, biggest 1 m step 7 %, worst step back 5 %, patchy metres 10, a third land 0.00
     border birch_hills -> pine_upland at (-520, -257): change 0.263, 10-90 % width 111 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 66, a third land 0.00
     border birch_hills -> pine_upland at (-376, -862): change 0.263, 10-90 % width 68 m, biggest 1 m step 11 %, worst step back 18 %, patchy metres 49, a third land 0.00
     border highland_moor -> alpine at (752, -495): change 0.188, 10-90 % width 81 m, biggest 1 m step 3 %, worst step back 7 %, patchy metres 47, a third land 0.00
     border fen -> deepwood at (460, 0): change 0.178, 10-90 % width 47 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 44, a third land 0.00
     border deepwood -> pine_upland at (750, 631): change 0.157, 10-90 % width 62 m, biggest 1 m step 4 %, worst step back 4 %, patchy metres 50, a third land 0.00
     border fen -> deepwood at (-596, 1019): change 0.188, 10-90 % width 60 m, biggest 1 m step 4 %, worst step back 4 %, patchy metres 32, a third land 0.00
     border fen -> deepwood at (-584, 208): change 0.188, 10-90 % width 49 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 28, a third land 0.00
     border deepwood -> temperate_meadow at (-955, -358): change 0.154, 10-90 % width 68 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 42, a third land 0.00
     border highland_moor -> pine_upland at (123, -648): change 0.171, 10-90 % width 35 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 23, a third land 0.00
     border highland_moor -> pine_upland at (481, -391): change 0.171, 10-90 % width 48 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 16, a third land 0.00
     border fen -> deepwood at (460, 8): change 0.177, 10-90 % width 51 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 36, a third land 0.00
     border deepwood -> pine_upland at (739, 644): change 0.153, 10-90 % width 105 m, biggest 1 m step 3 %, worst step back 13 %, patchy metres 67, a third land 0.00
     border fen -> deepwood at (-613, 1008): change 0.188, 10-90 % width 58 m, biggest 1 m step 5 %, worst step back 1 %, patchy metres 34, a third land 0.00
     border fen -> deepwood at (-588, 198): change 0.188, 10-90 % width 51 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 26, a third land 0.00
     border deepwood -> temperate_meadow at (-949, -374): change 0.154, 10-90 % width 63 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 43, a third land 0.00
     border fen -> highland_moor at (-238, -440): change 0.154, 10-90 % width 65 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 25, a third land 0.01
     border highland_moor -> pine_upland at (134, -646): change 0.171, 10-90 % width 31 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 19, a third land 0.00
     border highland_moor -> pine_upland at (487, -383): change 0.171, 10-90 % width 50 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 16, a third land 0.00
     border fen -> deepwood at (460, 15): change 0.171, 10-90 % width 51 m, biggest 1 m step 4 %, worst step back 10 %, patchy metres 35, a third land 0.00
     border deepwood -> pine_upland at (758, 683): change 0.157, 10-90 % width 80 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 56, a third land 0.00
     border fen -> deepwood at (-630, 998): change 0.188, 10-90 % width 39 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 39, a third land 0.00
     border fen -> deepwood at (-591, 188): change 0.188, 10-90 % width 56 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 33, a third land 0.00
     border deepwood -> temperate_meadow at (-943, -390): change 0.154, 10-90 % width 71 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 41, a third land 0.00
     border fen -> highland_moor at (-230, -444): change 0.153, 10-90 % width 57 m, biggest 1 m step 3 %, worst step back 3 %, patchy metres 34, a third land 0.00
     border highland_moor -> pine_upland at (145, -644): change 0.171, 10-90 % width 46 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 27, a third land 0.00
     border highland_moor -> pine_upland at (494, -375): change 0.171, 10-90 % width 44 m, biggest 1 m step 5 %, worst step back 0 %, patchy metres 25, a third land 0.00
     border fen -> deepwood at (459, 23): change 0.162, 10-90 % width 35 m, biggest 1 m step 6 %, worst step back 16 %, patchy metres 39, a third land 0.00
     border deepwood -> pine_upland at (805, 750): change 0.157, 10-90 % width 54 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 35, a third land 0.00
     border fen -> deepwood at (-646, 987): change 0.188, 10-90 % width 36 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 26, a third land 0.00
     border fen -> deepwood at (-632, 189): change 0.188, 10-90 % width 75 m, biggest 1 m step 3 %, worst step back 6 %, patchy metres 44, a third land 0.00
     border deepwood -> temperate_meadow at (-936, -406): change 0.154, 10-90 % width 66 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 38, a third land 0.00
     border fen -> highland_moor at (-223, -448): change 0.152, 10-90 % width 65 m, biggest 1 m step 7 %, worst step back 4 %, patchy metres 36, a third land 0.00
     border highland_moor -> pine_upland at (146, -603): change 0.171, 10-90 % width 60 m, biggest 1 m step 3 %, worst step back 0 %, patchy metres 24, a third land 0.00
     border highland_moor -> pine_upland at (532, -390): change 0.171, 10-90 % width 47 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 25, a third land 0.00
     border fen -> deepwood at (459, 31): change 0.163, 10-90 % width 37 m, biggest 1 m step 4 %, worst step back 15 %, patchy metres 34, a third land 0.00
     border deepwood -> pine_upland at (792, 764): change 0.157, 10-90 % width 46 m, biggest 1 m step 5 %, worst step back 3 %, patchy metres 35, a third land 0.00
     border fen -> deepwood at (-663, 976): change 0.188, 10-90 % width 27 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 18, a third land 0.00
     border fen -> deepwood at (-635, 179): change 0.188, 10-90 % width 76 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 41, a third land 0.00
     border deepwood -> temperate_meadow at (-929, -421): change 0.154, 10-90 % width 66 m, biggest 1 m step 4 %, worst step back 1 %, patchy metres 38, a third land 0.00
     border fen -> highland_moor at (-215, -451): change 0.151, 10-90 % width 58 m, biggest 1 m step 9 %, worst step back 7 %, patchy metres 29, a third land 0.00
     border highland_moor -> pine_upland at (156, -600): change 0.171, 10-90 % width 65 m, biggest 1 m step 4 %, worst step back 2 %, patchy metres 33, a third land 0.00
     border highland_moor -> pine_upland at (539, -381): change 0.171, 10-90 % width 50 m, biggest 1 m step 3 %, worst step back 2 %, patchy metres 33, a third land 0.00
     border fen -> deepwood at (458, 39): change 0.163, 10-90 % width 35 m, biggest 1 m step 3 %, worst step back 15 %, patchy metres 22, a third land 0.00
     border deepwood -> pine_upland at (807, 805): change 0.157, 10-90 % width 57 m, biggest 1 m step 5 %, worst step back 3 %, patchy metres 35, a third land 0.00
     border fen -> deepwood at (-679, 965): change 0.188, 10-90 % width 26 m, biggest 1 m step 6 %, worst step back 2 %, patchy metres 18, a third land 0.00
     border fen -> deepwood at (-638, 168): change 0.188, 10-90 % width 72 m, biggest 1 m step 4 %, worst step back 6 %, patchy metres 34, a third land 0.00
     border deepwood -> temperate_meadow at (-886, -420): change 0.154, 10-90 % width 71 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 39, a third land 0.00
     border fen -> highland_moor at (-208, -455): change 0.149, 10-90 % width 57 m, biggest 1 m step 10 %, worst step back 10 %, patchy metres 31, a third land 0.00
     border highland_moor -> pine_upland at (166, -597): change 0.171, 10-90 % width 60 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 35, a third land 0.00
     border highland_moor -> pine_upland at (545, -372): change 0.171, 10-90 % width 35 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 26, a third land 0.00
     border fen -> deepwood at (458, 46): change 0.161, 10-90 % width 31 m, biggest 1 m step 3 %, worst step back 17 %, patchy metres 33, a third land 0.00
     border deepwood -> pine_upland at (821, 847): change 0.157, 10-90 % width 67 m, biggest 1 m step 3 %, worst step back 5 %, patchy metres 49, a third land 0.00
     border fen -> deepwood at (-695, 953): change 0.188, 10-90 % width 48 m, biggest 1 m step 4 %, worst step back 9 %, patchy metres 24, a third land 0.00
     border fen -> deepwood at (-641, 157): change 0.188, 10-90 % width 64 m, biggest 1 m step 4 %, worst step back 7 %, patchy metres 30, a third land 0.00
     border deepwood -> temperate_meadow at (-914, -452): change 0.154, 10-90 % width 65 m, biggest 1 m step 4 %, worst step back 3 %, patchy metres 41, a third land 0.00
     border fen -> highland_moor at (-200, -458): change 0.149, 10-90 % width 60 m, biggest 1 m step 11 %, worst step back 7 %, patchy metres 25, a third land 0.00
     border highland_moor -> pine_upland at (176, -594): change 0.171, 10-90 % width 46 m, biggest 1 m step 4 %, worst step back 0 %, patchy metres 29, a third land 0.00
     border highland_moor -> pine_upland at (551, -363): change 0.171, 10-90 % width 33 m, biggest 1 m step 3 %, worst step back 1 %, patchy metres 27, a third land 0.00
     border fen -> deepwood at (457, 54): change 0.159, 10-90 % width 37 m, biggest 1 m step 3 %, worst step back 18 %, patchy metres 41, a third land 0.00
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_edge | - | PASS | 100 | 3.0 | 0 | - | be583258 |
| test_settlement_animals | - | RED (exit 1) | 249 | 3.2 | 0 | - | be583258 |
| test_settlement_looks | - | RED (exit 1) | 458 | 3.2 | 0 | - | be583258 |
| test_settlement_voice | - | RED (exit 1) | 241 | 3.2 | 0 | - | be583258 |
| test_biome_looks | - | RED (exit 1) | 426 | 3.2 | 0 | - | be583258 |
| test_hamlets_whole | - | RED (exit 1) | 662 | 3.2 | 0 | - | be583258 |
| test_quarter_edge_places | - | RED (exit -15) | 1040 | 3.2 | 0 | - | be583258 |
| test_quarters | - | RED (exit -15) | 367 | 3.2 | 0 | - | be583258 |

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

test_hamlets_whole, the failing lines:
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
SUMMARY 1 FAILED
```

test_quarter_edge_places, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

test_quarters, the failing lines:
```
FAIL seed 1 hamlet_5 is one quarter: []
FAIL seed 1 hamlet_9: no fault ["hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
```
