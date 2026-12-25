# Reach: life beside the road and animals (cloud U parts 2 and 3)

Checked by reading the code on `claude/cloud-u-base` (`50c4306f`) from the title screen, then proven by
`game/tests/wayside/test_wayside_journey.gd` from New Journey with player commands only.

Key: **W** walked to and met with a prompt; **P** a panel only; **H** headless or a test only; **D** a debug key only;
**-** missing.

## The path in

Title -> New Journey (`MainMenu.launch_new_world` -> `RealmLauncher` -> `living_valley.tscn`) -> Belorgard's valley.
The six roads (`west_bridge_mill`, `east_caravan_highroad`, `north_quarry_road`, `south_watchtower_switchback`,
`east_farmland_lane`, `deepwood_glade_trail`) leave the market cross; `WorldGrammar` (through
`ValleySitePlan.grammar`) places 17 roadside vignettes on them and the site plan builds their props. `RoadTraffic`
reads the vignette anchors as wayside stops for its walkers (campfire, shrine, milestone, signpost only).
`WildlifeHerds` (AI director) places deer, rabbits, birds, crows, boar and foxes per 64 m cell. Input: `interact`
-> `LivingValley` -> `ValleyLife` providers; cards are the shared `InteractionCardPresenter`.

## Before -> after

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
