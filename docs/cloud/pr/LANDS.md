# What should differ by land (for step 2: the Chronicle knows the real land)

From lane PR, 2026-12-23, on the lead's order. Each number is a factor on the Chronicle's **ordinary yield** of that good for a town on
that land (1.0 = as today's mean site). "Dear" and "cheap" are what the player should read on the price board without being told why.

| Land | Grain | Meat, fish | Timber | Stone | Iron | Cloth (wool, flax) | Dear here | Cheap here |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |
| Meadow (the measure) | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | nothing for long | nothing for long |
| Old deep forest (`deepwood`) | 0.6 | 1.2 | 2.0 | 0.7 | 0.8 | 0.6 | bread, cloth | timber, game |
| Upland and moor (`highland_moor`) | 0.5 | 1.0 | 0.4 | 1.8 | 1.8 | 1.6 | bread, timber | iron, stone, wool |
| Steppe (`steppe`) | 0.8 | 1.6 | 0.2 | 0.6 | 0.5 | 1.4 | timber, tools | meat, wool |
| Cold forest (`taiga`) | 0.4 | 1.2 | 1.8 | 0.9 | 1.2 | 0.5 | bread, cloth | timber, furs |
| Birch hills (`birch_hills`) | 0.7 | 1.0 | 1.4 | 1.2 | 1.1 | 0.9 | bread in a bad year | timber |
| Olive terraces (`olive_terraces`) | 0.9 | 0.9 | 0.6 | 1.3 | 0.7 | 1.2 | iron, timber | wine and oil (luxuries x 1.8) |
| Laurel forest (`laurel_forest`) | 0.8 | 1.1 | 1.5 | 0.8 | 0.6 | 0.8 | iron, tools | timber, luxuries (x 1.3) |
| Savanna (`savanna`) | 0.6 | 1.5 | 0.5 | 0.7 | 0.8 | 0.9 | timber, bread in a drought | meat |
| Dry scrub (`cactus_scrub`) | 0.3 | 0.6 | 0.2 | 1.4 | 1.3 | 0.5 | bread, timber, water | stone, ore |

## What each world's market should then say at the start (home valley, median over seeds)
| World | Cheapest | Dearest | Today |
| --- | --- | --- | --- |
| The Old Empire | grain | luxuries | as wanted |
| Dark Age (cold) | timber | bread, tools | iron is cheapest: wrong for a land that lives in fear and wants blades |
| Frontier Colonies (deepwood) | timber, game | cloth, bread | like the Empire's |
| Shattered Provinces (moor) | iron, stone | bread | like the Empire's; war already asks for iron |
| Free Cities (warm) | bread, luxuries | iron | bread is cheap (`world.resource_richness` 1.3) |
| The Wide Country (steppe) | meat, wool | timber | like the Empire's |

## Three more that should follow the land
1. **Drought**: twice as likely on steppe, savanna, scrub and olive land, half as likely in taiga, birch and laurel. Today every province has the same chance.
2. **Firewood**: by the warmth of the place, not of the world (`hearth`, 0.5 to 2.0 a head).
3. **What hunts there**: beasts a den holds (`keep_of`, `lairs.cpp`) by 1.4 in deep forest and taiga, 0.6 on farmed meadow and olive land.

## What must not break (measured on this lane's trees; please test against it)
- **The bands of VISION 4.2** over ten seeds and 300 years: at most 40 % of prices at the ceiling up to year 10, 25 % from year 100.
- **Poor land empties a world.** In the Dark Age, `world.resource_richness` 0.7 left 39 % of the people after 300 years, and at 0.85 the
  small-cause bands broke. So a world's mean should stay near 1.0: what one land lacks the next has, and carts carry it. A home valley under
  0.6 in grain needs a grain town within two roads.
- **Hands at the founding** follow the yield (`worldgen.cpp`, `hands`); if yields change after that step, prices open at the ceiling again.
- Factors under 0.3 give a good nobody works at all; a hamlet then has none of it from the first day.

These are wishes, not measurements: only "Today" and the last section are measured.
