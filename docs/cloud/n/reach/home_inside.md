# Lane N, V118: inside the player's own homestead

Branch `claude/cloud-n-home-inside`. The house the player has built on his plot (`home.md`) is walked into. Before, its
finished walls were one solid box and "inside" was a card at the door.

## What a player meets

1. **The door.** A leaf hangs in the front doorway, shut and solid. On the step E is "Go in": it opens, he walks through,
   and it falls shut behind him. Where the plot's ground lies lower than the doorstep, a tread or two of the same stone
   lead up to it, so nothing on the way is higher than he climbs. Two strides off the step E is "See to your house": the old card (furnish, open a shop,
   sleep), with "Go in" as its first row. Inside at the door E is "Go out".
2. **The rooms.** The town grammar's own house for the plan (hall, stairs and upper floor or wing), without a stranger's
   furniture. Every slot of the plan (bed, hearth, chest, workbench, shelves) has a place that can be reached on foot. An
   empty one is pegged out on the boards; E there says what could stand in it and opens the card that sells it.
3. **Setting the furniture.** The joiner sets a piece in its first place. Where the house has room for it, bed, chest,
   workbench and shelves have a second place, at another wall or on another floor: he stands there, E is "Set your bed
   here", and that is where it stands from then on. All places are kept free together, so no mix of them blocks a way.
4. **Using it.** Bed: "Lie down in your bed", the night as at the old card. Chest: goods, things and money put away and
   taken out, a row each. Hearth: half an hour dries and warms; with Needs on, a supper of his own meat, fish or grain.
   The bench or the shelves: the counter of the shop that needs them, once it is open.
5. **The family.** The spouse stands in the hall at the hours the day's schedule has them indoors, the children too. E
   speaks with them as with anybody. When he leaves they are behind their door again and the schedule is theirs.
6. **The roof.** No rain wets him inside, and his own fire counts as one.

Pets are not shown inside (the hound waits where `ValleyFamily` keeps him).

## How it is kept

- `HomesteadRooms` (extends `CottageInterior`) finds the places on the worker thread that builds the house. The walls'
  collision is the voxels' own faces, built there too.
- `ValleyHouseInside` (one node under LivingValley) hangs the door, stands the pieces, holds the family, and is the
  ValleyLife provider `homestead`. It reuses `InteriorView` for the camera and `PropertyDeeds`' stash commands for the chest.
- The chest is a container of the session's one `ItemLedger`, `chest.homestead.<settlement>`, saved with the ledger. Which
  piece stands in its second place is `places` in the slot's `valley_homestead` record (TRVL), written only when he moved
  something, and checked on load. Whether he is inside is where he stands. Nothing else is saved.
- `ValleyHomestead.of(host)`, `state`, `stage(slot)` and `sites[i].pos` keep their names and meaning (lane DG reads them).

## The town's houses (lanes X and CT)

Lane CT's homes (`HomeVisits`, `claude/cloud-ct-homes`, not on this tree) are entered through the town world's
`home_inside` and an open doorway, and only looked at. This house is in no town plan, so that table does not reach it. Shared
with them: `CottageInterior`, `InteriorView`, the ValleyLife provider. At the merge the one thing
to check is `CottageInterior`: they add trades and natures to it, this branch extends the class (`HomesteadRooms`
overrides `_hearth`, `_fire`, `_furnish` and `_rescan`).

## Proof

`game/scenes/valley/n/tests/test_n_home_inside_e2e.gd`, from New Journey, by the interact and movement keys, the card's
buttons, F5, F9 and Continue. Coin, the stuff on site, the spouse and the child are given by code (other tests earn and court
them).

| Check | What is measured |
|---|---|
| HI01, HI02 | the shut door stops a walker; no step to the sill over 0.25 m; E leads him in, on his own floor; the old card still answers two strides off |
| HI03, HI11 | every place reached on foot from the door with the held movement key; an empty one sells its piece; each piece set in its second place (up the stairs in the townhouse), solid there and gone from the first |
| HI04, HI05, HI10 | grain, money and a thing into the chest and out; dry and fed at the hearth; dry in a storm |
| HI06 | the spouse in at their hours and not at others; spouse and child spoken to |
| HI07 | F5 inside, then money and grain moved and the furniture shifted, F9: he, the pieces (their nodes in the world), chest, purse and pack as at F5, nothing lost or doubled |
| HI12 | F5, the title, Continue: the same again |
| HI08, HI09 | a night in the bed; out by E, on his feet, the family behind the door |

Shopfront 47 of 47 (building by nights, 6 min on a quiet box). With `N_INSIDE_FAST=1` (the four stages delivered by the sim's own
op) the cottage 45 of 45 and the workshop 46 of 46 (`N_INSIDE_PLAN`).

Planted faults, each red (`N_INSIDE_PLANT`): `box` (one solid house again: HI01, HI03, HI11), `nohold` (the spouse left outside:
HI06), `nochest` (a measure lost from the chest: HI07), `twochest` (the chest outside the save, so goods moved after F5 are lost
and doubled: HI07, HI12), `unset` (the save forgets where the furniture was set: HI07), `stay` (no way out: HI09).
`test_n_home_unit` refuses three planted bad `places` records and checks that who moved nothing keeps his old bytes.

## Shared files touched

| File | What |
|---|---|
| `game/world/cottage_builder.gd` | one line: a plan's `interior.rooms` may name the script that furnishes it |
| `game/scenes/valley/living_valley.gd` | the rain's shelter box, and no wetting under his roof |
| `game/scenes/valley/valley_life.gd` | the provider `homestead` |
| `game/scenes/valley/n/valley_needs.gd`, `valley_weave.gd` | dry and by a fire under his roof; "out of the house" is the plot's front, not the line from its middle to the door |
| `game/scenes/valley/valley_economy_binding.gd` | the node is built after `ValleyHomestead` |
| `data/progression/homestead_live.json` | words, `hearth` numbers |

## Bounds

One house a slot, two places a piece at most, five spots for the household, no RNG. Only the local slot's house is hung with a
door and furnished.

## For the PC to photograph (headless draws nothing here)

The plot is by the road south of Belorgard past Harrow's Stable, about (15, 2.25, 55).

1. By day, the finished house from the road, door shut, then on the step with "Go in" on the HUD, then with the leaf open.
   The steps at the door: same stone, no gap. The drawn house now stands where its walls are (its mesh was about 3 m beside them before this branch).
2. Inside the hall before anything is bought: the pegged places. Then with everything bought, the fire lit, by night.
3. The bed in its first and in its second place, the upper floor, and the way up the stairs.
4. With a spouse and a child in the hall around 20:00. Look for: nobody in a wall or in the furniture, the camera in a corner,
   the walls between camera and player cut away.
5. Rain outside the window and none inside.

## Not done

- He chooses between two places a piece, not any spot on the floor.
- The house while it is being built is still a solid box.
- Pets, and other player slots' houses, are not shown inside.
