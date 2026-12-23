# Cloud U part 1: reach of road traffic (before / after)

Legend: W walked / prompt (reached by walking and the interact key from New Journey), P panel only, H headless only,
D debug only, - missing. Path traced: Title -> New Journey (wizard, seed 11, old_empire) -> Belorgard's valley ->
walk out of the market cross on any of the six roads (region off). Proof: `game/tests/roadlife/test_road_life_journey.gd`.

| What | Before | After | Where / how |
| --- | --- | --- | --- |
| People on the valley's roads | W (RoadTraffic: a 220-400 m ping-pong conveyor of four walker types and carts, greet barks only) | W | RoadTraffic kept; `RoadLife` adds 13 everyday kinds on the same six roads, from the world's state |
| Real origin and destination of a traveller | - | W | the prompt and the card: "bound for Beliaias", "from Belorgard"; valley-map hamlets, Chronicle settlement by bearing, landmarks (`places.valley_roads`) |
| The Chronicle's caravans as parties on the road | W (RoadTraffic carts bound by ValleyCaravanParties: meet, escort, raid) | W | unchanged, plus in-transit caravans and armies at their true distance from the market cross on the road that bears their way (`RoadParties.chronicle_on_road`); met in the test (a caravan on the highroad, seed 11) |
| Armies as parties | - | W (when within the road's reach) / H | rare in the valley (a road is ~250 m); war and armies near thin the roads and bring the watch and the levy through the mix (H: model test RL4) |
| Traffic by hour, season, weather, wealth, danger | - (hour only: share moving) | W / H | `RoadLifeMix`: bands by hour, war, armies, famine, refugees, fair, market day, storm, winter, danger reported (model test RL1-RL10) |
| Farmers to market and home again, shepherds with flocks, pedlars, pilgrims, couriers, riders, hunters, brothers of the road, minstrels, families moving, the watch, the levy | - (traveller, mule train, pilgrim, hunter) | W | kinds in `road_life.json`; bodies with `CreatureCrowd` sheep, dog, mules, a horse under a rider |
| Talk to a traveller | - (a bark when passing) | W | `[E] Talk to <name>, <kind> bound for <place>` -> card: greet, news, the way, farewell (RJ6-RJ10) |
| News from a traveller | - | W | the `"rumours"` provider's `tell` when present (part 4, duck-typed), else this lane's lines from the facts |
| Trade with a pedlar | - | W | "See the wares" -> buy through the one purse; the pack remembers (RJ11-RJ13) |
| Help / harm a party, remembered | - | W | share food (standing, a Gift), threaten (they flee, standing, a Theft, the road grows dangerous); on meeting again they know the player (RJ14-RJ17) |
| Give way, stop to talk | W (carts slow, walkers step aside) | W | parties halt while talked to or when the player stands in their path (RJ8) |
| Camp at night | P (a share of RoadTraffic groups simply vanish at night) | W / H | campers stand by the road in a ring from 21:00 to 05:00 (model RL6; photo item 3) |
| Shelter from rain | - | H (W when it rains) | the kinds that shelter stand at the verge while it rains (model RL7); the weather sim's rain/storm drives it |
| Flee from danger | - | W | toll-takers, deserters, a beast on its kill, the dead (cloud Y's live encounter) within 70 m: travellers run back; danger noted, road thins, rumours hear (RJ20, model RL8/RL9) |
| Memory per slot, saved | - | W | `RoadLifeLog` (`road_life`, PLYR slot); save/load keeps it (RJ16) |
| Cheap at a distance, no pop-in | P (RoadTraffic: spawn ring) | W | abstract parties; bodies within 150 m; nothing appears or vanishes in view (RJ5: popped 0) |
| Region roads (REALM_REGION=1) | - (RoadTraffic reads only the six valley road ids) | H-path (not driven) | `RoadLife._region_roads`: every region plan road, named from its nodes; same model, view, card. Not run end to end in this lane |
| A density knob | - | W (journey overrides) | `travel.traffic_density` as a data value read from the journey's overrides; no schema knob (chronicle knob_ids.h is read-only here; request in TRAFFIC.md), no menu row |
| Fast travel meets traffic | - | - | not in this part (fast travel keeps cloud Y's encounter roll) |
