# Lane N part land: farming, fishing, quarry, hunting and livestock in the walked valley

Branch `claude/cloud-n-land`. Lane brief item 1. Code: `game/scenes/valley/n/valley_land.gd` (ValleyLand),
`game/scenes/valley/n/valley_land_save.gd` (ValleyLandSave), data `data/ai/land.json`.
Tests: `game/scenes/valley/n/tests/test_n_land_e2e.gd` (from New Journey), `test_n_land_unit.gd` (instant).

## (a) Before this part: what a player could reach

Path: Title -> New Journey (`scenes/menu/main_menu.gd:964` `launch_new_world`) -> Living Valley; the interact key goes
through `LivingValley._unhandled_input` -> `action_context_interact` (`scenes/valley/living_valley.gd:2809`) ->
InteractPick over `interact_candidates()` (`:2605`).

| System | Sim | Reachable in the world before | Only a panel | Missing |
|---|---|---|---|---|
| Farming | `livelihoods/farming_fishing.gd:277-548` (plots, crops, seasons, frost, blight, yield) | nothing: no plot, no place, no prompt | the HUD's homestead/family page (`ui/models/homestead_family_model.gd:143` `farm_cards`) | a field, a lease, tools, the days growing it, selling the yield |
| Fishing | `farming_fishing.gd:550` `cast_fishing`, `:660` freshness | nothing (swimming exists; no rod, no spot) | none found | a rod and seller, a spot by water, time and season, freshness, selling |
| Mining | `gather/dig_mine.gd:165` `strike_voxel` (voxel volume) | the quarry's "Old Quarry Ore Outcrop" wilderness site (`valley_economy_binding.gd:33`, rehost anchor `quarry`) is a lore card | the camp/gather page (`ui/models/camp_gather_model.gd`) | a face to work with a pick, output to the goods |
| Hunting | `gather/forage_hunt.gd:422` `attempt_hunt_shot` | the hunter's spoor post (`valley_activity_stations.gd:210`, `_exec_trailhead_action` `:1465`) reads spoor, wind and the food web: survey only, no game taken | camp/gather page | a hunt that costs time and takes meat from a wood that runs out |
| Livestock | `ai/yard_animals.gd:74`, `creatures/stock_pens.gd:28` (the farm's flocks and pens, ambient) | the animals are seen; nothing is owned | none | buying, feeding, collecting |
| Market | `surfaces/valley_surfaces.gd:645` canonical `sell` | the market stall card buys grain or steals (`valley_deeds_presenter.gd:249`); nothing sells | the Market page | a buyer in the square; any player sale moving the price (prices only followed the Chronicle board, `valley_session.gd:2247`) |

The livelihoods state already saved with the journey (ECON, `valley_session.gd` restored_livelihoods_json), but its
day never moved in the valley (`livelihoods_session.gd:40` `current_day` stayed 1, so the season was always spring).

## (b) Now: what is in the world (Belorgard, default New Journey)

Six places, each a fixed InteractPick candidate (`kind "land"`, hook `living_valley.gd:2651`, prompt `:2739`, use
`:2804`); each opens a card (the orchestrator's shared interaction card) whose buttons do the work. Positions from the
e2e run (seed of the default New Journey; the places are found from landmarks, so other worlds put them nearby):

| Place | Where | Needs | Work and cost | Output |
|---|---|---|---|---|
| The rented strip | farmland barn, (100.8, 32.0) | rent 20 (the hoe comes with it, 90 days) | turn the soil 60 min + 25 stamina; sow a crop the season allows (seed 3-10); water 15 min; bring in 45 min + 15 stamina | the crop's market good (grain, cloth, luxury) |
| The goat pen gate | farmland barn, (120.5, 22.0) | a hen 15, a goat 60 | feed: a measure of your grain or fodder 3; 15 min | eggs / milk each fed day (kept up to 3 days) as Meat & Fish |
| The mill race | below the watermill, (-99.1, 26.6), a bank 2 m from open water | a rod 12 (the miller's boy) | cast 20 min + 6 stamina; dawn and dusk bite best (`bite_by_hour`); the river's seasonal table | fish into the goods (Meat & Fish) and the creel (freshness; salt 1 a fish; cook and eat one) |
| The quarry face | old quarry, (15.5, -144.5) | a pick 30 (the foreman) | 45 min + 30 stamina | 1-2 stone, sometimes iron ore |
| The hunting ground | beside the hunter's spoor post, (41.1, 90.1) | a bow 45 (the warden) | 2 hours + 35 stamina; half the chance at night | 2-4 meat or nothing |
| The produce buyer | market cross, (-4.6, -18.4) | goods to sell | sells all of one good through the bus's canonical `sell` | money at the market's price |

Every work moves the valley's time through the living clock (`ValleyLand.pass_time`, the sleep's way: signals,
refresh jobs, the sky; short work adds up on the clock's carry). Days roll the crops (`ValleySession.advance_world_days`
on `LivingClock.day_rolled`), and ValleyLand keeps the livelihoods' day on the Chronicle's, in step with the calendar's
season, so seasons now matter: autumn offers turnip, wheat, rye, moon herb; winter only rye; frost kills tender crops.

**Bounded loops (VISION 2.1)**: every place's stock is a mean with a loop back and a cap: the race holds 8 fish (+3 a
day; under 3 the fish are wary; at 0 "fished out, give it a day or two"), the face 12 stone (+4 a day), the wood 6
deer (+1 a day). Every sale at Belorgard's market (this buyer's, or any other through the bus) gluts the good: 3% a
unit off the Chronicle board's own price, at most 30%, never outside `economy.price_band`; the glut halves each day so
the price returns to the board's mean (`glutted_bp`, `glut_after_sale`, `glut_after_day`). The player is told when a
good becomes cheap from their selling, and again when the market has taken up the slack. Fish spoil in the creel
(FarmingFishingSim freshness) and are thrown out of the goods unless salted or sold.

**Saves**: `valley_land` in ECON (docs/SAVES.md row): tools, lease, pen, counts and sales per slot; the stocks, the glut
and the board's mean shared. The strip's crop and the creel ride with the livelihoods.

**Not done (open)**: residents do not remark on the player's work yet (only toasts and the price); the Chronicle's
own economy does not see player sales (the glut is a bounded valley-side layer over the board); the voxel dig
(`DigMine.strike_voxel`) and stalking (`ForageHunt.attempt_hunt_shot`) are not used: mining and hunting are card
actions with their own stock; eggs and milk sell as Meat & Fish (the eight-good market has one animal food); no
hunting rights or poaching; one strip per slot; the places' props are a few voxel models (hoe, sack, pail, basket,
hammer, crate, spear) and no fence or furrows are drawn.

## (c) Proof

`test_n_land_e2e.gd`: launcher -> `launch_new_world` -> valley; stand at each place, face it, press `interact`
(InputEventAction), press the card's buttons; sleep with `ValleyOrientation.sleep_until_morning`; Save Journey ->
Return to Title -> Continue. Result: `N_LAND_E2E_SUMMARY: passed=45 failed=0`, 0 SCRIPT ERROR, 0 orphans (about 2 min).
`test_n_land_unit.gd`: bounds, loop, data, save round trip, prop models, and four planted faults each caught (17/17).

## For the PC to photograph (llvmpipe / NOT GPU-verified: no image was taken in the cloud)

1. New Journey, dusk (18:00): walk from the green west to the watermill; the mill race bank at about (-99, 27):
   pail and basket on the bank; press E: "The mill race" card; buy the rod, cast at dusk.
2. Daylight: the farmland barn; the strip at about (101, 32) (hoe and sack), the pen gate at about (120, 22) (pail).
3. The old quarry face at about (15, -144) (hammer and crate); the hunting ground beside the spoor post (spear).
4. The produce buyer at the market cross (-4.6, -18.4) (crate and basket of goods): sell fish, then reopen the card
   and see the price marked "glutted"; sleep two nights and see it come back.
