# What of the wild stands beside an outlying hamlet, and what keeps away (cloud Y, 25 December)

For worldgen, on the lead's order. `hamlet` is a key of CT's `quarters.json`; `place` is an id of `data/biomes/_pois.json`. **I place nothing: you lay them.**
Every distance is flat, in metres, from the **edge of the hamlet's `radius`** to the **middle of the place**. Read from data and code, not yet walked: no hamlet of this kind stands in a batch.

**Rules for reading**
1. At most **one** place beside a hamlet, at most **two** round a whole parish (core and hamlets together), never two of one kind in a parish. No place at all is a good answer for one hamlet in three.
2. `share` is how often a hamlet of this kind has it when the ground allows, in a hundred. Go down a hamlet's rows in order, draw once for each, take the first that is drawn and fits.
3. Table B wins over table A. Where the ground of `where` is not there, leave the place out; do not put it on other ground.
4. The place's middle must be its own half and 6 m off any path, house, plot and field strip (`half` in the body's row, `data/surfacing/bodies/*.json`; the largest here is the floodgate at 13 m), and its open side looks to the path or to the hamlet.
5. A place takes the hamlet's thing away from the common: where CT's `common` or a `must` house is already the same thing, the place is not laid (the last column of A says which).

## A. Belongs beside

| hamlet | place | from_m | to_m | share | where | why, and what he sees | not when |
|---|---|---|---|---|---|---|---|
| saw_yard | charcoal_burners_clearing | 70 | 150 | 45 | in the wood, away from the village's side | the sawyers' tops and slabs go to the clamps; its smoke shows from the yard | a `charcoal_camp` house stands in the hamlet |
| saw_yard | giant_tree | 90 | 200 | 15 | in the wood, on the way out | the one they never felled | - |
| saw_yard | hunting_lodge | 120 | 220 | 15 | deeper in the wood than the yard | the foresters live past the last stump | a `hunting_lodge` house stands in the hamlet |
| fold | shepherd_hut | 60 | 160 | 45 | open pasture, up the slope | the flock is out there, the wool comes in here | - |
| fold | waterhole | 50 | 130 | 30 | the lowest ground, dry lands only | the flock drinks at evening, and so does what follows it | the land has a stream within 100 m |
| fold | chalk_figure | 120 | 300 | 10 | a steep chalk slope in sight of the fold | the sheep keep it cut | - |
| farmyard | beehive_garden | 30 | 80 | 40 | meadow or orchard edge, downwind of the yard | the skeps stand where the clover is | - |
| farmyard | hermit_cottage | 180 | 300 | 10 | out of sight of every roof | he sells them eggs and does not stay | - |
| farmyard | wishing_well | 60 | 140 | 10 | a glade or a field's corner | the old farm's well; the farm is gone | - |
| mill_yard | windmill | 40 | 110 | 35 | a rise, open to the wind | the mill stands in the wind and the houses out of it | the hamlet has its own `windmill` (for most peoples it has: then nothing) |
| mill_yard | floodgate | 40 | 120 | 30 | on the stream above the mill | the miller holds the water; those below talk about it | the mill is a windmill |
| landing | fishing_weir | 40 | 140 | 50 | in the river, upstream of the jetty | the traps are lifted before the boats go out | still water |
| landing | salt_pans | 80 | 200 | 25 | tidal flat, sea landings only | what the boats bring in is salted here | a `salt_works` house stands in the hamlet |
| landing | lighthouse | 120 | 300 | 15 | headland, sea landings only | its light is for these boats | a `lighthouse` or `beacon` house stands in the hamlet |
| landing | stilt_village_ruin | 150 | 300 | 10 | the marsh beyond the last dry ground | where their grandfathers lived | - |
| pit_head | tor | 100 | 300 | 25 | the summit over the pit | the stone they do not cut | - |
| pit_head | obsidian_quarry | 60 | 160 | 25 | volcanic land only | the knappers work the seam's end | - |
| pit_head | fossil_bed | 80 | 200 | 15 | eroded slope or clay | what turned up behind the stone | - |
| forge_yard | peat_cuttings | 90 | 220 | 30 | bog or moor | the fuel when the wood is gone | a saw_yard belongs to the same parish |
| forge_yard | charcoal_burners_clearing | 90 | 200 | 35 | in the wood | the forge eats what the clamps give | the saw_yard of the parish has it, or a `charcoal_camp` house stands here |
| posting_yard | wayshrine | 30 | 90 | 45 | at the road, on the side one leaves by | a copper before the road and one after | a shrine of the village stands at that road |
| posting_yard | toll_bridge | 60 | 250 | 25 | only where the plan has a bridge of the road there | the booth and the horses live off the same carts | a `toll_house` stands in the hamlet |
| posting_yard | gibbet_cage | 150 | 250 | 10 | the crossroads, out of sight of the houses | for whoever thinks of the horses | - |
| posting_yard | caravanserai | 150 | 300 | 10 | a trade road in dry land | the caravans that are too large for the yard | the people's inn is a `caravanserai` already |

**Not one of the 88:** a ferry post. A landing has its jetty and a fishing weir; a ferry would be a new thing, wanted from W or CT first.
**For `heart` and the other kinds** of a village's core nothing is named: inside the core there is no wild place.

## B. Must keep its distance

Least distance to the edge of **any** record, village, hamlet or lone farm. Where today's rule asks for more (`town_clear_m` 70, a den's 60 beyond a town, `keep_out_m`), the larger counts.

| place | least_m | why |
|---|---|---|
| wolf_den, monster_lair, bone_pit, termite_cathedral | 300 | the beasts range 260 m; nearer, they walk through a yard every night. A den may well lie on the way out beyond the hamlet: that is a tale; in its garden it is a fault |
| bandit_camp | 350 | nobody lives next to them and says nothing |
| smugglers_cove, wreckers_light | 250 | the same, by the water; and from a landing it must not be in sight |
| plague_pit, mausoleum_row | 200 | one buries outside; the pit is not dug above a well: never uphill of a hamlet within 300 |
| plague_village, leper_colony, drowned_village | 400 | a second village in sight of the first is read as part of it |
| gallows_hill, execution_block | 150 | seen from the hamlet, not stood beside; the block belongs to a town's square and to no hamlet |
| gibbet_cage, hanging_tree | 150 | a cage at the end of one's garden is a joke. Only a posting yard has one, and out of sight |
| pirate_gibbets | 200 | at the harbour's mouth, not at the jetty |
| haunted_manor | 250 | an empty house in a full hamlet is a house to let |
| necromancer_tower, sacrificial_altar, blight_heart | 500 | the hamlet would be gone |
| witch_hut | 200 | they go to her; she does not come to them |
| hermit_cottage | 180 | he left people |
| oracle_cave | 200 | one goes there on purpose |
| battlefield, kurgan, giant_grave, dragon_skeleton, mammoth_graveyard | 150 | large, bare, and not farmed: they need their empty ground round them |
| standing_stones, fairy_ring | 120 | children keep out of them, and houses did first |
| hillfort, ruined_tower | 120 | fine to look up at; nearer, the stone would be in the hamlet's walls by now |
| nomad_camp | 150 | they pitch away from fields |
| crypt, barrow, ossuary, cave_mouth, abandoned_mine, sinkhole and every other mouth of a dungeon | 150 | what comes up must have a way to come. **One exception:** an abandoned_mine may lie 90 off a `pit_head`, as the old shaft |
| mirage_pool, mirage_shrine, skyshard_isle, inverted_waterfall, resonance_spire, glass_garden, spore_shrine | 250 | wonders are wonders where nobody hangs out washing |
| every other place not named in A for this hamlet | 120 | so that a hamlet does not become a fair |

## C. The path between hamlet and village

**What the game does there by itself, from the data as it stands**
- **No meeting of the road** (highwaymen, pilgrims, the broken cart, the beast on its kill): `wild_encounters.json` keeps 85 m from a town and 20 m more in the country. A path of 80 to 250 m between two records lies wholly inside that. This is right: it is their own ground. Please keep each hamlet a record of its own with its true `radius`, or the rule will not know.
- **No camp, well or shrine of the wayside** either (`wayside_life.json` keeps 85 m).
- **Travellers only if the path is a road of the plan.** Laid as a `lane` it has 4.4 parties a km at midday, so on 200 m he meets somebody about every time he goes by day, and after nine at night nobody (0.15 a km). As a `trail`: 2 a km by day, none at night. Laid as a mere trodden line it has nobody, ever. **I ask for `lane` to a farmyard, mill_yard, landing, posting_yard and forge_yard, `trail` to a saw_yard, fold and pit_head.**

**What he should meet, and who has it**

| hours | who | on the path to | in the game today |
|---|---|---|---|
| 5 to 8 | a farmer with a pack, a carter with the mill's sacks | farmyard, mill_yard | `farmer`, `carter` of `road_life.json`, on a lane |
| 6 to 11 | women to the water and back with full pails | fold, landing | only as a camp of the wayside (`washing`, `well_draw`), which keeps away here: **missing on the path** |
| 7 to 9, 16 to 18 | the flock out, the flock home, one shepherd and the dog | fold | `shepherd` on a trail |
| 7 and 18 | the men to the yard and home again, in twos, tools on the shoulder | saw_yard, pit_head, forge_yard | **missing:** nobody walks to work between two records of one parish. N's or people's: a resident whose home is in one record and whose work is in the other |
| 8 to 18 | children who should be elsewhere | any | `children` of the wayside, not here: **missing** |
| 17 to 21 | whoever goes to the inn: the only one stands in the core | all | **missing**, the same as the men above; they come home after ten with a lantern, louder than they went |
| 21 to 5 | nobody, and that is meant. A lamp at each end, a dog that hears him in the hamlet | all | lamps by the `space`; the dog: creatures |
| 21 to 5, one night in some | a fox or a stag on the path, off at once | saw_yard, fold | `wayside_animals`: it keeps `town_clear_m` 85, so not here |
| after dark in wild_kingdoms, or in a hard winter | wolves heard, not met | saw_yard, fold | the dens' own prowl (`wild_nests.json`), if one lies within reach |

**By night he must be able to walk it safely in every preset but the wild one.** Danger begins beyond the last hamlet.

**The one thing I would like laid on the path itself:** half way, where it is longer than 150 m, something to stop at that is not a place with a card: a stile, a plank over the ditch, a stone to set a load on. CT's `bench` or `woodpile` will do.

## For the eye
Nothing to film yet. When the first village with its hamlets stands, tell me seed and hamlet kind; I will then walk the path by day and by night in a test and say here what he met.
