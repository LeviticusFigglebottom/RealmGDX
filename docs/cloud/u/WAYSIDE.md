# Cloud U parts 2 and 3: life beside the road, and animals that cross it

Branch `claude/cloud-u-wayside`. Reach before/after: `docs/cloud/u/REACH_wayside.md`.

The owner rode between places and met "an empty road with no people, no caravans, no random events, no anything".
The world grammar already stood 17 roadside vignettes (camp fires, milestones, a shrine, woodcutters' camps, a well,
a fold, a scarecrow field...) along Belorgard's roads, but nobody was ever at them except road traffic pausing at
four kinds. Wildlife grazed in 64 m cells but never crossed a road, knew no season and saved nothing. This part
puts people at those places and along the roads between them, by hour, season, war, a fair and the Chronicle, and
sends herds across the road ahead of the player.

## What the player meets

| Scene | Where | When | People (poses) | Prompt | Choices |
| --- | --- | --- | --- | --- | --- |
| camp | roadside campfire, cart rest, hunter's lean-to, open sites | always; lit and busier at night | 2-4 travellers (sit_talk, sit_drink; warm_hands, crouch_fire at night; a fire light) | `[E] Rest at the camp` | rest an hour (sky and Chronicle move 60 min, 25% of hurts mend, once a day per camp), talk, walk on |
| traveller_rest | milestones, signposts, towers, toll gates, any open site (the gap filler) | always | 1-2 (lean_rest, sit, idle_look) | `[E] Talk with the traveller` | talk, walk on |
| shrine_prayer | the wayside shrine, standing stones | 08-18 | 1-3 pilgrims (kneel) | `[E] Kneel with the pilgrims` | pray (10 min, a little heal, once a day), talk |
| well_draw | roadside well | 06-11 | 1-2 (carry, stand_drink) | `[E] Drink at the well` | drink, talk |
| washing | within 22 m of water (fords, bridges, the mill, a jetty, a well) | 06-11, not winter | 2-3 (kneel, tend, carry) | `[E] Watch the washing` | talk |
| woodcutters | woodcutters' camp, fallen tree, open sites in forest/hills/deepwood | 07-19 | 1-3 (hammer, carry) | `[E] Ask the woodcutter` | ask, lend a hand (2 h, 6 coins, once a day) |
| charcoal | charcoal clearing, open sites in forest/deepwood | day and night (the clamp glows) | 1-2 collier (stoke, sit) | `[E] Ask the charcoal burner` | ask, help |
| field_work | scarecrow corner, hay rick, orchard, mill, open meadow sites | 07-19, spring/summer/autumn | 2-4 (spring hoe, summer mow, autumn carry) | `[E] Lend a hand in the field` | help, talk |
| bridge_mending | bridges and fords | 07-19, not winter | 2-3 (hammer, carry) | `[E] Ask the bridge menders` | help, ask |
| shepherd, beekeeper | the fold, the bee garden, open hill/meadow sites | day | 1-2 (tend, lean_rest) | `[E] Ask the shepherd` | ask |
| children | sites within 190 m of the town, fields, the well | 08-18, not winter | 2-4 children (run_play) | `[E] Watch the children play` | talk |
| fair | the junction signpost (else a junction, else near town) | a fair day: every 10th day (day 3, 13...) in spring-autumn, never in war | 7-10 pedlars, buyers, children (hawk, talk, tally, run_play) | `[E] Walk round the fair` | browse (an hour), talk |
| funeral | the shrine or the barrow approach, else near town | 08-18, for a death in the last 6 days | 4-6 mourners (kneel) | `[E] Pay your respects` | stand with them (names the dead), ask |
| hanging | the gallows crossroads or hanging tree, else a junction | 08-18, for an execution in the last 4 days, or every 12th day while outlaws haunt the roads near | 4-6 (guard, idle_look) | `[E] Watch the hanging` | watch (names the condemned and the crime), turn away |
| trace | open sites | always | nobody | `[E] Read the grave marker`, `[E] Look at the burned croft`... | look |

Every scene's words are in `data/surfacing/wayside_life.json`. "talk"/"ask" goes to the `rumours` provider's
`tell(lv, teller)` (part 4, duck-typed; teller kinds traveller, pilgrim, hunter, child, pedlar, guard by scene),
else the role's own line from the data. A fair, a funeral or a hanging within 45 m is announced by a toast once a day;
a funeral or hanging seen and a hanging watched go into the slot's rumour list (`PlayerQuestLog.record_rumor`) and to
`rumours.hear_event(lv, {kind, what, pos, text, id, tick, source})`, once. The first time a scene is opened its text
goes into the journal (kind road).

**Who is dead and who is hanged come from the world.** Deaths and executions of the valley's own people are read from
Belorgard's PersonStore (`Death`, `Execution` events, the person's display name). A hanging without one: while
`WildWorldRead` sees outlaw lairs near the town, every 12th day a named highwayman (data list) is "taken on the roads".
**Traces** come from the Chronicle: `get_poi_events()` rows of kind battle, settlement_captured, sacked,
fire_started, building_burned, famine, plague, monster_raid, caravan_lost or flood at the home settlement or within
60 km, the last 40 years, and `get_sites()` battlefields, mass graves and plague pits near it; newest first, at most
3, each on its own open site ("Here, in the year 31, ..." with the event's own text). War adds its own traces where
people would have been: a burned camp, an abandoned field.

### Animals (part 3)

Every 20 m walked outside the town is one check (`WaysideAnimals.due`); when one comes up, a herd of the species the
road's biome, the hour and the season favour (`WaysideAnimals.draw`) is placed 22-34 m ahead on the road the player
walks and 8 m to one side, and walks across to the other side (`WildlifeHerds.add_crossing`). From then on it is a
herd of WildlifeHerds like any other: it grazes, lifts its head, flees from the player by gait (sneak 6 m ... sprint
21 m for deer), from carts, combat, arrows, and now from riders and parties on the road (RoadTraffic's moving groups
and part 1's `parties_near`, sent as `WildlifeHerds.notify_noise`). It is let go after 120 s or 110 m behind.

| Species (body) | Favours | Season |
| --- | --- | --- |
| deer | forest > deepwood > hills > meadow; dawn and dusk x2.2 | autumn rut x1.4 ("a stag belling"), winter x1.3 and +2 head (winter herds near the road), spring +1 (young at heel) |
| boar | deepwood, forest; dusk, night | autumn mast x1.5, spring sow and piglets (+2) |
| fox | everywhere; night x1.8, dusk | winter brush |
| rabbit | meadow, hills; dawn, dusk | spring x1.4 (+1 young), winter x0.5 |
| birds | meadow; never at night | spring and autumn x1.6 and +4: migrating skeins going over |
| crow | meadow, fields by day | sown strips in spring, stubble in autumn |

Owls and bats are not drawn: WildlifeHerds has no body for them (the creature library has `bat`, but WildlifeHerds
has no frames for it; adding a species there is a PC-lane look decision). `[E] Watch the deer` (reach 30 m, facing)
gives the season's line ("The rut: a stag belling from the wood edge...") and, for deer and rabbits, where Y's hunting
ground for them lies ("Stag Hollow is the place to hunt them: north-east."). Nothing here hunts: stalking and snares
stay Y's (`ValleyPlaces`), so they are not duplicated.

## Mean, loop back, bounds, knobs (VISION 2.1)

| System | Named mean | Loop back | Disruptions | Hard bounds | Knob |
| --- | --- | --- | --- | --- | --- |
| Scenes beside the road | a scene with people every `mean_gap_m` / knob (90 m) of road outside the town; traces come on top; measured in the valley at 18:00 in autumn: **9 scenes over 576 m walked, one every 64 m** (6 with people, 3 traces) | the regulator: a target count per road from its length outside town; scenes beyond it are not placed, gaps over `max_gap_m` (160 m) get the best site in them | night x0.7 people scenes (camps get night weight 3); war: up to 65% of the peaceful scenes go and leave burned camps / abandoned fields; a fair x1.6 and the fair itself; winter: no fields, washing, children, bees, bridge work | min 28 m between two scenes; at most 3 in any 100 m of a road; at most 64 people; at most 3 traces; one fair, one funeral, one hanging at a time; rest/help/pray/drink once a day a site per slot; rest heals 25%, never above max | `travel.wayside_life` (journey override, 0..3; 0 = no scenes) |
| Animal sightings | one every `quiet_m + extra_m / (knob x activity)` walked outside town: **254 m measured over 20 km** at knob 1 (`test_wayside_model` WA4), 131 m at knob 3 | the quiet stretch restarts at each sighting | dawn/dusk, season and biome move *which* species and the activity (0.4..1.6, winter x1.3) | never closer than `floor_m` (90 m; measured min 100 m); at most 2 crossing herds live per slot; 1-16 animals a herd; let go after 120 s or 110 m | `travel.wildlife` (journey override, 0..3; 0 = none) |

Both knobs are read through `JourneyKnobs.overrides_of(session)` like Y's `travel.encounter_rate`, but they are **not
yet in `data/config/schema.json`** (the New Journey screen does not offer them): appending a schema knob regenerates
knob ids, docs and count pins and touches the Chronicle's knob table, which this part does not touch. Request to the
lead: append `travel.wayside_life` and `travel.wildlife` (float 0..3, default 1) at the end of the schema.

## Files

| File | What |
| --- | --- |
| `data/surfacing/wayside_life.json` | every word and number: density, hours, zones (road biome -> open-site kinds), vignette type -> kinds, 15 kinds, uniques, traces, choices, words, animals (6 species) |
| `game/world/wayside/wayside_model.gd` (`WaysideModel`) | pure: `sites_for`, `scenes`, `density`, `traces_from`, `fill` |
| `game/world/wayside/wayside_animals.gd` (`WaysideAnimals`) | pure: `weights`, `activity`, `due`, `draw` |
| `game/world/wayside/wayside_log.gd` (`WaysideLog`) | per-slot saved state (GameSession subsystem `wayside`, PLYR, slot) |
| `game/world/wayside/wayside_life.gd` (`WaysideLife`) | the ValleyLife provider `"wayside"`: facts from the world, scenes, rigs, prompts, card, choices, rumours, crossings, `features_near`, `animals_near` (one row per herd or flock: `id` "herd:N", `kind` = species, `pos`, `count`) |

Randomness: RealmRng only (`STREAM_TRV_ENCOUNTER` for scenes keyed by a salted hash of the site and the 2-hour block;
`STREAM_MON_SPAWN` for animals keyed by the slot's check counter and sighting id). Determinism: the same seed, day and
hour give the same road (WM11), the same walk passes the same animals (WA6).

## Edits outside my new files

| File | Edit |
| --- | --- |
| `game/scenes/valley/valley_life.gd` | one line in `register_all`: `add_provider("wayside", WaysideLife.new())` |
| `game/scenes/valley/valley_session.gd` | one line in `_register_session_subsystems`: `WaysideLog.register(self)` |
| `game/ai/wildlife_herds.gd` (AI, not a PC lane) | four new public functions, nothing existing changed: `notify_noise(at, radius)`, `add_crossing(species, n, from, to, speed) -> herd`, `remove_herd(herd)`, `herd_members(herd)`. Crossing animals carry `cell = -1` so region streaming never drops them; a noise counts in the existing `arrow_scares` telemetry |
| `tools/ci/run_godot_headless_ci.ps1` | two tests registered after `test_villains_journey` |
| `docs/SAVES.md` | one row (`wayside_log.gd`, PLYR, slot) |

No PC-lane file (`game/rig/`, `game/ui/`, menus, settlement, region, dungeons, spells) was edited.

## Tests

- `game/tests/wayside/test_wayside_model.gd` (pure, seconds): **30/30**, 7 of them planted faults. A test valley of four
  roads (1.6 km outside town): WM2 a scene every 80 m by day (max gap 160) / fault: the regulator off leaves the road
  empty; WM3-WM4 fields by day not by night, fewer people at night, camps lit, washing in the morning / fault: fields'
  hours lost; WM5-WM6 no fields or children in winter, hoe in spring, mow in summer, the winter road still has no
  gap over 160 m; WM7 war: people 43 -> 17, 6 war marks / fault: `war_people_mult` 1 keeps everyone; WM8-WM9 a fair:
  20 -> 28 scenes, 43 -> 64 people (the people cap), no fair in war; WM10 a funeral names the Chronicle's dead, a
  hanging stands at the gallows / fault: none without a death or condemned; WM11 determinism; WM12-WM13 knob 3 denser
  but spaced and capped, knob 0 none, the knob clamped / fault: no spacing and no cap; WM14 traces from history
  (newest first, kinds with words, far/old left out); WA1-WA3 species by hour, season, biome; WA4-WA5 a sighting
  every 254 m at knob 1 (min 100 m), 131 m at knob 3, none at 0 / fault: no floor; WA6 determinism; WA7 winter
  activity higher; WM15 save round trip / fault: a corrupt section is refused.
- `game/tests/wayside/test_wayside_journey.gd` (New Journey, 5-10 min on a shared 4-core box): **25/25**, 4 planted
  faults. WJ2 walking every road out of town (576 m): 9 scenes, one every 64 m, 14 people (3 of them traces); WJ3-WJ6
  walk up to people, the prompt, interact, the card's choices, a choice the card lacks refused, asking them goes to
  the rumours provider's `tell` (a fake provider stands in for part 4); WJ7-WJ8 rest at a camp: 60 minutes, the sky
  moves one hour, hp 40% -> 65%, a second rest refused, a forged id refused; WJ9-WJ11 a condemned outlaw (pinned
  facts): a hanging with a crowd, the toast, `[E] Watch the hanging`, watching: the rumour list +1 and
  `hear_event({kind: hanging, pos})`; WJ12 war: 7 scenes, people 14 -> 5, 5 traces (burned camps, abandoned
  fields); WJ13-WJ18 at dawn in autumn with `travel.wildlife` 3, after 18 m a flock crosses 28 m ahead, moves across
  the road, `[E] Watch the crows` tells "Crows on the stubble after the harvest.", `animals_near` lists the herd,
  walking at them they flee, the sighting is logged; WJ19-WJ20 save and load keep the log / a corrupt section is
  refused; WJ21 with the AI stack's bodies mounted, the fair's people are crowd rigs. 0 SCRIPT ERROR.

## Photo list (PC; `llvmpipe / NOT GPU-verified` for any software render)

Old Empire seed 11 New Journey (starts 18:00, day 0). Valley x, z in metres.

1. **A camp at night.** Walk the deepwood trail out of town to about (38, 76) after 20:00: the campfire vignette with
   2-4 travellers round it (warm_hands, crouch_fire), the fire's light. Photo from the road at 6 m, then the card
   after `[E] Rest at the camp`.
2. **Woodcutters or the charcoal burner by day.** West along the mill road past the last houses (about (-95, 15) to
   (-200, 48)): the charcoal clearing or woodcutters' camp with people stoking / chopping (07-19).
3. **Fields worked.** The farmland lane east of the highroad junction (88, -6), 08-18 in spring or summer: farmhands
   hoeing (spring) or mowing (summer) by the scarecrow corner.
4. **A fair.** Day 3 (or 13, 23...) in spring-autumn, the junction signpost: 7-10 people, pedlars hawking, children
   running. Photo wide from 15 m.
5. **A hanging.** Pin it with the dev facts (`wayside_facts` meta: `condemned`) or wait for a day the outlaws are
   near: the gallows crossroads / farmland-lane junction about (122, 43), 08-18: the watch round the beam and a crowd.
6. **War.** With the realm at war: a burned camp marker (dark low box) where the camp was, the abandoned field.
   Placeholder markers only: they want real props (PC look lane).
7. **Deer crossing.** Walk the mill road or the switchback at dawn (05-08) in autumn with `travel.wildlife` 3: a herd
   trots across 25-30 m ahead; walk at them and they bolt.

## Look spec for the PC (owner's note: voxels are the base, not a limit)

Built here, cheap and in lane: a fire light (warm OmniLight3D, 7 m) at every camp lit at night and at the charcoal
clamp; a smoke column (one CPUParticles3D of 10-24 billboard quads, colour from `looks.smoke`) over charcoal clamps
(thick, slow), lit camps (thin) and burned camps; people in real crowd rigs with different poses per person (never two
neighbours in the same pose: poses cycle through each kind's list, offsets and facings differ by a seeded jitter);
crossing animals trot at their own species' speed (deer 3.2-4.4 m/s in a staggered file, boar 2.6-3.6, rabbits
zig-zag, birds and crows lift and fly over), and once across they amble and graze with WildlifeHerds' own per-species
gaits. Everything else is for the PC's look lanes:

- **Trace markers** are placeholder boxes. Wanted: grave mounds (smoothed earth, a split shield on a post, a few
  crows), a burned croft (charred posts with finer cells, ash ground, one beam still smoking for a fresh raid), a
  plague cross cut in a gatepost (lime-white threshold), torn fences, a broken wagon half in the ditch, a flood line on
  stones. Detail by distance: mound silhouettes from 90 m, the shield and post from 20 m, the carved year at 3 m.
- **The camp fire**: flames as a few animated emissive quads with flicker on the light (energy 1.2-1.8, 6-9 Hz noise),
  embers drifting up; by day a cold ring of stones with a thin thread of smoke.
- **The charcoal clamp**: a turf-covered dome (smoothed mesh, not cubes), smoke leaking from vents at its foot, a glow
  through cracks at night. The collier's rake.
- **Field work**: tools in hand (hoe, scythe, sheaf) as rig props; stooks in autumn, cut swathes in summer, furrows in
  spring as a ground decal.
- **Washing at a ford**: linen on the stones (cloth with a little sway), a wet sheen on the flat rocks, a basket.
- **The fair**: trestle stalls with awnings of different cloths (no two neighbours alike), a fiddler on a barrel,
  bunting, a cart; FestivalVoxelBuilder's `harvest_maypole_square` could stand at the fair's junction on fair days.
- **The hanging**: a cart under the gallows beam (the gallows vignette already stands), a rope with secondary motion,
  the crowd facing it; at dusk the body is gone and a crow sits on the beam.
- **Animals**: a stag with antlers in the autumn rut (WildlifeHerds draws `deer` only; the creature library has `stag`),
  fawns smaller than hinds in spring (no per-animal scale yet), a winter coat; songbird flocks in migration as a long
  ragged skein high up. Owls and bats need bodies (the library has `bat`; WildlifeHerds needs its frames).
- **Cost**: per scene within 95 m: its rigs (1-10, built one a frame by the shared factory), one light at night, one
  particle emitter; at most 64 people in the valley at once and only those within 95 m are built.

## Not done / limits

- Scenes stand only on roads RoadTraffic (or the landscape's splines) knows. With `REALM_REGION=1` the provider uses
  the same road source as Y's `WildEncounters` (`ai_director.traffic.roads`), which is the valley's roads; the
  region's own roads between towns are not walked here yet (no vignette anchors exist there either). Open sites
  would place themselves on any road handed to `WaysideModel.sites_for`.
- Trace markers, the fair's stalls and the gallows cart are placeholders (a box) or the vignette prop already there;
  the people are real rigs. Fire is a light only.
- People do not move between places within a scene (they hold their pose); scenes change every 2 game hours and
  bodies are rebuilt then (out of sight beyond 95-115 m, but a change in view can pop).
- Children use the `run_play` pose but stand still (no running path).
- The knobs are journey overrides, not yet schema knobs (see above).
- No owls or bats (no WildlifeHerds body). Animal sightings are not saved as live herds (a load lets them go).
