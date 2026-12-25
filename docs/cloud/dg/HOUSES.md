# DG: the houses a community is known by

Six houses, each in the form of three peoples: eighteen forms in `game/world/structures/culture_halls.gd` (`CultureHalls`), on the same strokes and the same contract as `CultureForms`,
whose `LOT_SIZES` hold their lots and whose `grow()` makes them. So the planner, the craft job, the cache and the town's collision know them by name already.
**Nothing lays them yet:** which place gets which is CT's list (`docs/cloud/ct/BUILDINGS.md` section 7, journeys of country number 3 only). An older journey keeps its towns to the last house.

![drawn from the voxels, whole and cut open](houses.jpg)

*Drawn by a script from the voxel volumes: no engine, no light. **NOT GPU-verified**, and not what the game's camera shows.*

| House | Hearthfolk | Clanfolk | Fjordfolk | Imperial | Fenfolk | Wellfolk | Steppe | Canopy kin |
|---|---|---|---|---|---|---|---|---|
| chief's hall | | `chief_blackhouse` | `chief_mead_hall` | | | `water_court` | | |
| where a village meets | `village_hall` | | | | `polder_hall` | | | `council_longhouse` |
| bank | `bank_house` | | | `argentaria` | | `money_court` | | |
| general store | `general_store` | `clan_store` | | | `stilt_store` | | | |
| stable | `stable_yard` | `clan_stable` | | | | | `horse_lines` | |
| rich farm | `manor_farm` | | `fjord_farm` | `villa_farm` | | | | |

**What each is for, inside.** Chief: a high seat, hearth, benches; the clan's has the cattle end behind a hurdle and a loft for the men. Meeting: the reeve's table and rows of benches; the
polder hall has its flood marks on the doorpost and the map of the waters; forty sit round the council's fire. Bank: a counter with a grille and scales, and behind a wall the strongroom with
coffers and an iron door; iron before every window. Store: a counter, shelves, a hatch to the street. Stable: five boxes with mangers and a bed for the ostler, or two lines with troughs.
Farm: house, byre and barn (press and jars, a storehouse on stones) round a yard with a gate.

**From the street, without letters:** three gilt balls (bank), scales (store), a horseshoe (stable). CT's own fronts can hang over them; `meta.sign` says where the board is.

## For whoever lays them
- Kind ids as in the table; half their ground in metres is in `settlement_rules.json` `bodies`. The farms take 16 by 16 m, the stables 12 by 12.
- `meta.front_door` is the house's door, for the farms and stables the one across the yard; the gate stands on the same line, so a street that ends before the lot ends right.
- `meta.uses` names what the house is for and where one stands to it (counter, strongroom, high seat, boxes ...): `HouseRoom` measures the ways, and a business can take its places from it.
- A chief's hall is not a bank: CT's rule is that the clan's silver lies with the chief before there is a city.

## Proofs
| Suite | Result |
|---|---|
| `test_culture_halls` | 60 of 60, every row with a planted fault: ways to all uses, the way from the street, the strongroom's one door, iron at the windows, boxes, signs, footprints, no two alike |
| `test_culture_forms` | passes with all old forms and these |
| `test_house_entries` (these eighteen, two seeds) | the player's body and a resident go in and out of all 36 |

## Not proved, or not there
- No picture from the game, day or night; no judgement of the colours under its light.
- No town was laid with them; the gate is wide enough for a cart (2.9 m), no cart was driven through.
- The bank's coffers are voxels: nothing in them can be taken until CT or T binds them. The stable's boxes hold no horses yet.
- The other peoples' stores (CT's list wants nine) and the basilica, the ziggurat court, the oven and the wash house are not made.
