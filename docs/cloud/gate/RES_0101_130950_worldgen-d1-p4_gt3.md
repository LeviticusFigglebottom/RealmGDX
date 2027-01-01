# Result 0101_130950_worldgen-d1-p4_gt3 (part, by GT3)

**GT3 has the whole of this list, on 958239458d. test_town_duties, test_house_trades, test_settlement_people GREEN; test_town_every_house runs on and throws SCRIPT ERRORS, word at 13:39 UTC:**

`Out of bounds get index '12878232' (on base: 'PackedByteArray')` at RegionBiomeLook._texel (region_biome_look.gd:683), from shore_ice (820), from valley_we_ice.gd kind_at (94), _lands (176), _physics_process (162); each is followed by `Out of bounds get index '3' (on base: 'Array')` in shore_ice:821. Hundreds of lines.

**What GT3 reads in the code (read, not proved by a run):** before, `_map_bytes` had its full length as soon as the map was begun (`resize(map_n * map_n * 4)`). Now that the kernel makes the map, it is an EMPTY array until `_strips` are joined at the end. `map_n` is set from the beginning, so the ice, which asks while the map is still being made, reads past the end. Before the change the same question was answered out of zeros, without an error.
