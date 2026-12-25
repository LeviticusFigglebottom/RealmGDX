# DG: the common ground of a village and a town

The lead's order of 25 December 20:08 UTC: no random cobbles, no clutter; every thing comes with its reason. Branch `claude/cloud-dg-commons`, on `claude/cloud-dg-forms` f49f8c94e0. For number 4. **Nothing lays it yet:** that is worldgen's planner.

| What | Where |
|---|---|
| nineteen things | `game/world/structures/common_things.gd` (`CommonThings`), ids in `CultureForms.THING_SIZES`, contract of [THINGS.md](THINGS.md): front to +Z, places of work, a light, a foot for falling ground |
| the rules as data | `data/themes/fantasy/lands/common_things.json`; its `doc` explains every key |
| who reads them | `CommonRules` (`common_rules.gd`): `wants(place)`: what a place has cause for, the first in rank first; `faults(place, ground, laid)`: every broken rule in words |
| the paving | `SquarePaving` (`game/world/settlement/square_paving.gd`): `lay(ground, size, wealth, height)` |

![village](common_1.jpg)

![town](common_2.jpg)

![a green and a market laid by the rules, from above](common_plan.jpg)

*Drawn from the voxels by `tools/form_sheet.py` and `tools/common_plan.py`: no engine, no game light. **NOT GPU-verified.** The two grounds are laid by hand in `test_common_rules.gd`, not by the planner. Brown boxes are houses, red ones stalls.*

## The things and their rules
| Thing | What for | Beside what | Room | At most | In place of |
|---|---|---|---|---|---|
| `village_cross` | bargains are sworn and news is cried at it; it marks the ground where market is held | ways meet, middle, 0 to 9 m | 3 m before; 2.5 m round | village 1 | market_cross |
| `bench_tree` | shade, and the seat where the old men sit; the place grew round it | middle, 0 to 7 m | 2 m before; 2 m round | village 1 | tree_ring, bench |
| `well_house` | water for whoever has no well of his own; everybody comes here twice a day | ways meet, way, 0.5 to 6 m | 2.5 m before; 1.2 m round | village 1 | village_well, roadside_well |
| `notice_post` | what is wanted, forbidden and offered; read out for those who cannot | hall, inn, ways meet, 0.6 to 7 m | 2.5 m before; 0.6 m round | village 1 | notice_board |
| `wash_stage` | linen is beaten on its stones, below the place where water is drawn | water, 0 to 1.5 m | 2 m before; 1 m round | village 1 | washing_line |
| `common_oven` | bread for all homes from one fire; it stands apart, for sparks | edge, homes, 0 to 8 m | 3 m before; 3 m round; 6 m from thatch | village 1 |  |
| `stray_pound` | strayed beasts stand here till their owner has paid; carts and herds pass it | way in, edge, 0.5 to 14 m | 3 m before; 1.5 m round; not within 12 m of the middle | village 1 |  |
| `village_stocks` | a small wrong is paid for in everybody's sight | hall, village cross, 1 to 9 m | 3 m before; 1.5 m round | village 1 |  |
| `corner_stone` | keeps wheels off a house's corner; a rein is tied to its ring | house corner, 0 to 0.6 m | 6 m from the next | village 2, town 8, city 14, seat 14 |  |
| `bier_house` | a dead man lies his last night in it; it belongs to the shrine | shrine, 1 to 10 m | 3 m before; 1 m round; not within 10 m of the middle | village 1 |  |
| `charcoal_clamp` | wood becomes coal in it for a week, and somebody watches it | middle, 0 to 6 m | 3 m before; 3 m round; 8 m from thatch | hamlet 2 |  |
| `conduit_house` | the town's water, brought in pipes; pails are filled on three sides | ways meet, middle, 0 to 12 m | 3 m before; 3 m round; 90 m from the next | town 1, city 2, seat 2 | market_fountain, village_well, roadside_well |
| `arcade` | buyers stand dry before the shops; it joins the fronts along one side of the market | shop fronts, 0 to 0.4 m | 2.5 m before | town 2, city 5, seat 5 |  |
| `weigh_beam` | goods are weighed with weights nobody else may own | stalls, hall, 2 to 8 m | 3 m before; 1.2 m round | town 1, city 1, seat 1 | town_scales |
| `guild_boards` | which trades are worked here and may be asked for | hall, guild, way in, 0.6 to 6 m | 2.5 m before; 0.6 m round | town 1, city 1, seat 1 |  |
| `toll_court` | what comes in is counted and pays; who has to wait has a bench | gate, 2 to 9 m | 60 m from the next | town 1, city 2, seat 2 |  |
| `gutter_mouth` | rain and slops leave the paving here; it stands at the lowest point | low point, 0 to 1.2 m | 0.6 m before; 16 m from the next | town 2, city 4, seat 4 |  |
| `wall_lamp` | light where a way comes in or bends, on a wall, so that no post stands in the street | way in, corner, 0 to 5 m | 11 m from the next | town 8, city 14, seat 16 | lamp_post |
| `old_steps` | the short way up a bank too steep for a cart | bank, 0 to 1 m | 2 m before; 20 m from the next | town 2, city 4, seat 4 |  |
| `terrace_garden` | herbs, beans and a vine on a plot too small for a house | old steps, garden plot, 0 to 12 m | 1.5 m before; 8 m from the next | town 3, city 6, seat 8 |  |

Besides: a village has the cross **or** the tree (by its trade: grain, cloth and trade have the cross); the wash place lies below the well; the clamp is CT's wish for the charcoal burners. `common_oven` was there already (HOUSES.md): it only gets its rule.
**Of one common ground:** at most 6 loose things in a village, 7 in a town, 9 in a city; 60 and 55 of 100 of it stay free; before every stall a cart's way of 3 m. What leans on a wall, the arcade, the toll court over its way and the gardens do not count.

## For whoever lays them
- `wall_lamp` and `corner_stone` stand with their back (-Z) to a house; `arcade` stands side by side with its back to the shops' fronts, its back is open for their doors.
- `old_steps`: the ground behind is 1.5 m higher, the ground before it level with its foot. `toll_court`: laid across the way, a loaded cart goes through its middle.
- `wash_stage`: its back to the water. `bench_tree`: `bodies` holds the crown (3.85 m); at the ground it needs 2.2 m (`CommonRules.half`).
- The numbers in the table are my proposal; no planner has tried them.

## Paving
1. Stone lies in one piece under the wheels: the ways through the ground and 0.4 m (village) or 0.6 m (town) beside them. A piece smaller than 12 or 20 m2 is not laid at all.
2. A kerb (`KERB`) parts wheels from feet: in a town from wealth 1, in a village only when it is rich.
3. The gutter runs along the longest way's lower side and falls to its mouth; a dip deeper than 0.08 m has a mouth of its own (`mouths`: where, and which way the thing `gutter_mouth` faces).
4. Beside the stone 1 m of worn earth, then the land's own ground. What the feet get is by size and wealth in the table.

`rects` cover the ground once: rectangle, material (a name of `VoxelTerrainField.Mat`), reason. `height` is a question to the ground, which is not moved. Slopes and worldgen decide how a kerb of 0.5 m and a gutter are drawn; none of it has been in the field yet.

## A fault cured on the way: smoke from a saw
`VoxelCraft._chimney_top` takes a building's highest voxels for a chimney when they are few. For a thing that is the tip of a saw, a mast, a lamp: laid in a dressed place it would have smoked. Things say it themselves now (`meta.smoke`): the smokehouse, the salt pans, the first dye vat, the beggar's pot, the wash copper and the clamp smoke, nothing else. Houses are as before.
