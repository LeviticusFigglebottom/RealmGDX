# Reach audit: roads, wayside life, animals, rumours and the map (cloud U, 2026-12-22)

How this was checked: the code was read on `origin/claude/cloud-z-all` (`80a2a866`) following real input from the
title screen; each part then traced its own systems (sections below, folded in from `REACH_<part>.md`). Each part's
end-to-end test (listed with its rows) proves the "after" column.

Key: **W** reached in the world by walking up and pressing a prompt; **P** a panel or menu only; **H** headless or
test only; **D** a debug key only; **-** missing.

## The path in

- **New Journey:** `MainMenu.launch_new_world()` -> `RealmLauncher.start_world_from_config` ->
  `scenes/valley/living_valley.tscn`; state in `ValleySession`. The region (other towns and the country between) is
  off by default (`REALM_REGION=1`, `ValleyWorld.region_on()`).
- **The walked roads (region off):** six roads in Belorgard's valley (`ValleyWorld.get_road_splines()`), measured at
  seed 11 old_empire: `west_bridge_mill` 265 m, `east_caravan_highroad` 255 m, `north_quarry_road` 210 m,
  `south_watchtower_switchback` 228 m, `east_farmland_lane` 117 m, `deepwood_glade_trail` 150 m (1.2 km in all).
- **Who is on them today:** `RoadTraffic` (`game/ai/road_traffic.gd`, mounted by `AiDirector`): 12 groups on the
  six roads at seed 11, a ping-pong conveyor at one slot per 300 m per direction, four walker kinds (traveller,
  mule train, pilgrim, hunter) and one cart per arterial road; their place is a function of valley time only; they
  stop at four kinds of wayside spot; they have names but no origin, destination or talk. Session Y's staged
  encounters (about one per 300 m) and wild places sit on top. That is the owner's "empty road".
- **Between towns:** fast travel (`ValleySession.travel_to_settlement`) advances days; nothing is met on the way
  except Y's director's one drawn encounter.
- **Input:** `interact` -> `LivingValley.interact_candidates` -> `ValleyLife` providers (cloud X hook); cards are
  `InteractionCard`. U registers its providers there.

## 1. Traffic on every road

(From `REACH_traffic.md`.)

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

## 2 and 3. Life beside the road; wild animals and herds

(From `REACH_wayside.md`.)

Checked by reading the code on `claude/cloud-u-base` (`50c4306f`) from the title screen, then proven by
`game/tests/wayside/test_wayside_journey.gd` from New Journey with player commands only.

Key: **W** walked to and met with a prompt; **P** a panel only; **H** headless or a test only; **D** a debug key only;
**-** missing.

### The path in

Title -> New Journey (`MainMenu.launch_new_world` -> `RealmLauncher` -> `living_valley.tscn`) -> Belorgard's valley.
The six roads (`west_bridge_mill`, `east_caravan_highroad`, `north_quarry_road`, `south_watchtower_switchback`,
`east_farmland_lane`, `deepwood_glade_trail`) leave the market cross; `WorldGrammar` (through
`ValleySitePlan.grammar`) places 17 roadside vignettes on them and the site plan builds their props. `RoadTraffic`
reads the vignette anchors as wayside stops for its walkers (campfire, shrine, milestone, signpost only).
`WildlifeHerds` (AI director) places deer, rabbits, birds, crows, boar and foxes per 64 m cell. Input: `interact`
-> `LivingValley` -> `ValleyLife` providers; cards are the shared `InteractionCardPresenter`.

### Before -> after

| What | Before | After | Where / proof |
| --- | --- | --- | --- |
| Roadside vignettes (props) | W (look only) | W | the grammar's props, unchanged |
| People at the vignettes | H/W only for traffic pausing at 4 kinds (campfire, shrine, milestone, signpost), no prompt | W: camps, woodcutters, charcoal burners, a shepherd, a beekeeper, pilgrims, water drawn, people resting at milestones, real crowd rigs posed | `WaysideLife`; WJ2-WJ6, WJ21 |
| People along the roads between vignettes (fields worked, washing at fords, bridges mended, children) | - | W (open sites every 40 m by the road's biome) | `WaysideModel.sites_for`; WM3-WM5 |
| Hour and season change who is there | - | W (fields by day in season, washing in the morning, camps lit at night, winter empty fields) | WM3-WM6 |
| A named density with bounds | H only (the grammar's placement check: a prop every 75 m) | W: a scene with people every 90 m / knob, max gap 160 m, min 28 m, 3 per 100 m, 64 people; measured 9 scenes over 576 m walked in the valley | WM2, WM12, WJ2 |
| Rest at a camp (time passes, heals, bounded) | - | W | WJ7-WJ8 |
| Ask the woodcutter / traveller (rumours) | - | W (part 4's `rumours.tell` when present, else the role's own line) | WJ6 |
| A fair | - (FestivalTourneySim exists but is not met on the road) | W on a fair day (every 10th day, spring-autumn, never in war) | WM8-WM9 |
| A funeral that names the dead | - | W when Belorgard's PersonStore records a death (6 days); H in the model test | WM10 |
| A hanging | - (Y's gibbet is a place with a card, no event) | W (an execution in the PersonStore, or a highwayman taken while outlaws are near; pinned facts in the test), announced, watched, told to rumours.hear_event and the rumour list | WJ9-WJ11 |
| Traces of what happened (Chronicle history) | P (the Chronicle book), Y's battlefield places | W: grave mounds, burned crofts, plague crosses... from `get_poi_events` / `get_sites` near the town, "[E] Read the grave marker" | WM14, WJ2 (3 traces in the valley at seed 11) |
| War empties a road | - | W: people go, burned camps and abandoned fields stay | WM7, WJ12 |
| Animals cross the road ahead | - (herds stay in their cells) | W: a herd placed ahead walks across, then grazes | WJ13-WJ14 |
| Animals by biome, hour and season | H (cells by seed only; shy animals at town edges by twilight) | W (species weights by road biome, dawn/dusk/night, rut, migration, winter herds, spring young) | WA1-WA3, WA7 |
| Animals flee from the player, riders, carts, noise | W (player gait, carts wary, arrows, combat) | W (and riders/parties on the road: `notify_noise`) | WJ17 |
| Watching animals; hunting | - / W (Y's hunting grounds) | W: "[E] Watch the deer" tells the season's sight and points to Y's ground for that beast (no duplicate hunting) | WJ15 |
| A sighting mean with a knob | - | W: one every ~254 m at knob 1 (floor 90 m), `travel.wildlife` 0..3 | WA4-WA5 |
| Saved per slot | - | W (PLYR `wayside`: once-a-day uses, log, sightings, pacing) | WM15, WJ19-WJ20 |
| Region on (`REALM_REGION=1`) | - | - for the region's own roads (the provider reads the valley's roads like Y's encounters; no vignette anchors there) | see WAYSIDE.md "Not done" |
| Knobs on the New Journey screen | - | - (journey overrides `travel.wayside_life`, `travel.wildlife` read; schema rows requested from the lead) | WAYSIDE.md |

## 4 and 5. Rumours that lead somewhere; the map

(From `REACH_rumours.md`.)

Key: **W** reached in the world by walking up / a prompt; **P** a panel only; **H** headless only; **D** debug only;
**-** missing. Path in: Title -> New Journey (`MainMenu.launch_new_world` -> `RealmLauncher.start_world_from_config`
-> `living_valley.tscn`, Belorgard's valley, region off) -> walk -> `interact` (E) -> `LivingValley`'s interact
candidates (ValleyTalk for residents, ValleyLife providers for the rest).

### Before (base `80a2a866`)

| What | Before | Where |
| --- | --- | --- |
| Rumours from residents | W (words only) | `DialogueService._topic_rumours`: deeds and Situations the speaker knows, as lines; nothing to follow, no place, no map |
| Rumour list per slot | H / P | `PlayerQuestLog.record_rumor` (Y's places and encounters write to it); shown in the journal, never on a map |
| Rumours about places, true / exaggerated / false by teller | - | |
| A direction, a landmark, a mark in the teller's words, confirmed on arrival | - | |
| Innkeeper (Marta) | W (talk) | ValleyTalk; the rumour topic as above |
| Signposts | W (look only) | RoadTraffic's travellers stop at junction signposts (none in seed 11); the town's waypost opens F7 travel, no reading |
| Maps for sale | - | `CartographySim.bind_trade_map` / `sell_trade_map` exist in the HUD's atlas model, unreached in the valley |
| Books that reveal | - | |
| High places reveal | H | `CartographySim` vantage bonus (atlas only, Chronicle tiles) |
| Fog of war for the walked valley | P (atlas) | `AtlasCompassOverlay` over `CartographySim` (64 m Chronicle tiles, not saved by the valley) |
| Roads by quality on the map | - | |
| Danger as last heard | - | |
| Player's own notes and pins | P | atlas pins (CartographySim); `add_map_pin` for the game's own pins |
| Map pins drawn in the default valley | - | `_map_world_pins` fed only with the region on |

### After (`claude/cloud-u-rumours`)

| What | After | Proof |
| --- | --- | --- |
| A resident tells of a real place: true / exaggerated / false by teller kind | W | `test_rumours_journey` RJ3-RJ4; teller table `test_rumours_model` RM1 |
| The way there (distance, bearing, the road) and a map mark in the teller's words | W | RJ4, RJ4b |
| Per teller per day; the slot's open rumours regulated about a mean | W / H (soak) | RJ5; RM4, PF2 |
| Walking there confirms or corrects it (journal, toast, mark reworded) | W | RJ6 |
| Unfollowed rumours fade; followed ones retire | H | RM5 |
| Innkeeper sells the valley's map (coin, roads and band revealed) and a book of tales | W | RJ8 |
| Reading a signpost names its roads and places, on the map | W | RJ7 |
| High places reveal around | W (on the frame; not in the journey test) | `ValleyRumours._look_out`; MK1 for the reveal |
| Fog revealed by walking; roads by class, known walked / told / sign / map | W | RJ2, RJ7, RJ8; MK1, MK3a |
| Danger as last heard, fading | W (written) / H (fading) | MK2, PF4 |
| Notes and pins of the player's own | H (API; no UI calls it) | MK3 |
| Filters and `snapshot` for the UI | H (the PC lane draws) | MK3 |
| Marks on the map screen (world pins), region on or off | P (drawn as plain pins today) | RJ9 |
| Saved per slot, corrupt saves refused | W (quick save / load) | RJ10; MK4, MK5 |
| Parts 1/2 tellers and sightings (`tell`, `hear_event`) | H (contract ready, their branches call it) | RM1b (innkeeper repeats sightings) |

### Region on (`REALM_REGION=1`)

Not tested end to end. What carries over: the provider reads roads from `ai_director.traffic.roads` and places from
Y's `ValleyPlaces` plan, both of which are the valley's (Y's places are not placed in the region's other country,
PLACES.md "Not done"), so with the region on rumours tell of the same Belorgard-valley places and the map works in
the same -1000..1000 m frame; other towns' country carries no subjects until Y's planner runs there. The map
screen's pins are fed in both modes.
