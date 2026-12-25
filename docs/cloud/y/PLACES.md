# Cloud Y parts 3 and 4: places outside towns, hunting grounds and nests

Branch `claude/cloud-y-places`. Every one of the 88 point-of-interest types in `data/biomes/_pois.json` now has a
reason to go: someone or something there, a story from the Chronicle, a small ritual or a reward. The walked valley
round Belorgard carries a bounded set of them, plus two nests and three hunting grounds whose beasts live, breed,
roam and recover with the seasons, the world and the player. All of it is reached from New Journey by walking up and
pressing E.

## What the player meets

| Where | Prompt | What it does |
| --- | --- | --- |
| A wild place (11 in the old_empire seed 11 valley, at most 14) | `[E] Kneel at the wayside shrine`, `[E] Walk among the standing stones`, `[E] Look up at the gibbet`... | A card: who is there now (pilgrims, looters, a ghost at night, outlaws, nobody), the place's line, its state (tended or neglected, fresh, picked clean, at rest, empty for now), and 3-5 choices from its template (below). Found the first time you come within 16 m: a toast, a journal line and a map pin. |
| A hunting ground (Stag Hollow, the hedge-bank warren, the millpond reeds) | `[E] Hunt in Stag Hollow` | Stalk (a chance from how thick the game is and the hour; dawn and dusk best; better after reading the sign), read the sign (how many, the season), set snares and take them the next day (warren, reeds). Meat, hides and fowl go into the pack (the item ledger's goods). Two stalks a ground a day. |
| A nest (the wolf den under the fallen oak, the boar wallow in the alders) | `[E] Creep up to the wolf den` | Watch it (its stage: a sign / a few / settled / many / overflowing, the season, whether it raids), fight (the wolf den wakes the valley's own wolf pack, and every wolf killed is one fewer in the den; the wallow is fought on the card: beasts killed, a wound taken, tusks and meat), drive them off with fire and noise (no kill; the roads are quiet of them for 10 days; refused when there are too many or in a hungry winter). Clearing a nest stops its raids and clears its LairSim lair (and LairSim's Chronicle deed). |

Templates (all words in `data/surfacing/wild_places.json`):

| Template | Places (of 88) | Choices |
| --- | --- | --- |
| shrine | wayshrine, ice_shrine, spore_shrine | an offering (2 copper: half your hurts healed, a blessing for the day, the shrine tended for 5 days and talked of in town), a prayer (what the place remembers), go on |
| wonder | standing_stones, fairy_ring, giant_tree, wishing_well, waterfall_grotto, chalk_figure, tor, natural_arch, slot_canyon, glass_garden, resonance_spire, skyshard_isle, inverted_waterfall, mirage_pool, mirage_shrine, sulfur_vent | the place's own small rite (some only at dusk or after dark: "Touch the tallest stone as the sun goes down", "Leave a crust of bread inside the ring and walk away without looking back"), rest a while (heal, once a day), take it in (lore), go on |
| spring | hot_spring | bathe (full heal, warm bones), listen to the bathers (news), go |
| dweller | hermit_cottage, shepherd_hut, oracle_cave, lighthouse, nomad_camp, caravanserai, mushroom_hollow, leper_colony, witch_hut, hunting_lodge | talk (the valley's history), a gift for a day's advice, news on the roads, leave |
| work | windmill, beehive_garden, woodcutters_camp, charcoal_burners_clearing, fishing_weir, salt_pans, peat_cuttings, waterhole, obsidian_quarry | lend a hand by day (pay), buy what they make (into the pack), news, go on |
| bridge | toll_bridge, troll_bridge, floodgate | pay the toll (safe passage two days), talk, turn back |
| ruin | ruined_tower, hillfort, drowned_village, stilt_village_ruin, cliff_dwellings, shipwreck, frozen_ship, sand_swallowed_caravan | search (salvage; picked clean for 8 days), climb for the view, read what is left, leave |
| entrance | abandoned_mine, cave_mouth, ice_cave, lava_tube, sinkhole, buried_city, sunken_temple, overgrown_ziggurat, geode_grotto | peer in (who lives there, from the Chronicle's lairs), mark it on the map, leave it |
| camp | bandit_camp, smugglers_cove, wreckers_light | count them from cover, pay for passage, raid at night (spoil, a cut, the camp empty 12 days; the crag camp is empty while none of the valley's own outlaws stands), slip away |
| battle | battlefield, plague_pit | read the names (the Chronicle battle: dead, year, sides, its story), bury the dead (at rest 20 days), drive the looters off (they come back after 6 days), search the dead (refused while the looters are there), walk on |
| grave | crypt, ossuary, barrow, kurgan, mausoleum_row, giant_grave, bog_body_site, mammoth_graveyard, fossil_bed, dragon_skeleton | pay respects, read the stones, dig for grave goods (an ill omen), leave them |
| haunt | gallows_hill, gibbet_cage, hanging_tree, execution_block, pirate_gibbets, plague_village, haunted_manor, sacrificial_altar, necromancer_tower, blight_heart | wait and listen (at night the dead talk: an event of this town's history), lay them to rest (a candle), take what is left (bad luck), hurry on |
| nest | wolf_den, monster_lair, termite_cathedral, bone_pit | the nest card (part 4) |

Every entry carries `setpiece` (the kind on `claude/duet-l-all-wired`'s `_rules.json` chronicle_pois, where one
exists) so a set piece can be attached by POI id when that branch lands; nothing here depends on it at runtime.

## Model

- **Data:** `data/surfacing/wild_places.json` (one entry per POI id; templates; boons; item names; lore lines; the
  valley's placement rules) and `data/surfacing/wild_nests.json` (the nests and grounds, the population model).
- **Planner** (`game/world/wild/places/wild_places.gd`, `WildPlaces.plan`, pure): anchors first (the valley's own
  landmarks: the wayside shrine at the `road_traffic.json` shrine hook, the standing stones, the foot of the falls,
  below the crag camp), then the nests and grounds are reserved, then biome-native places drawn by weight from the
  POI lists of the biomes the valley's districts stand for (Deepwood -> deepwood, the pine uplands -> pine_upland,
  the river bend -> lakeland, the farmlands -> temperate_meadow, the crag -> chalk_downs), each kind at most once,
  then up to 4 of the Chronicle's own sites near Belorgard (`get_sites`, `near` = the valley's settlement), set on
  the bearing the Chronicle gives (a battle recorded south of the town is south in the valley). Natives come before
  the Chronicle's sites, so a new battle never moves an old place. Ground: outside the town (72 m), off the water,
  6 m off the roads (or 3-12 m beside one for a roadside kind), clear of buildings, the combat grounds and the
  barrow, mill, farmstead and quarry, gentle slope; spacing is the POI's `min_spacing_km` x 22 valley metres per
  km, never under 36 m. Deterministic: seed + Chronicle -> the same valley.
- **State** (`WildPlacesStore`, a GameSession subsystem): shared per place tended / laid / looted / cleared until
  a day; per slot discoveries, today's uses, boons. `WildPlaces.states_of` turns those, the hour and the world
  (prosperity, the battle's age, the crag's outlaws) into states; `WildPlaces.resolve` turns a choice into an
  outcome (pure); `ValleyPlaces` applies it (purse, body, pack, boons, rumour, map pin).
- **Nests** (`game/world/wild/places/wild_nests.gd`, `WildNests`, pure) and the provider (`valley_places.gd`,
  `ValleyPlaces`, ValleyLife "places").

### Mean, loop, bounds (VISION 2.1)

| System | Mean | Loop back | Disruptions (causes) | Bounds (named) |
| --- | --- | --- | --- | --- |
| A ground's game / a nest's brood | K_eff, the land's keep | `RECOVERY_LOGISTIC`: dN/day = r x season_growth x N x (1 - N/K_eff) | spring brood pulse (x2), winter no breeding and a thinning (0.4%/day) and wider roaming (x1.6), famine brings poachers (K x0.75), war takes the hunters (K x1.15), the player's hunting, clearing a nest | `K_BAND` 0.6-1.2 K; N <= K_eff; `FLOOR_PAIRS` (a ground never hunted below 2 pairs); a cleared nest resettles once, after resettle_days, never in winter; 2 stalks a ground a slot a day |
| A shrine | tended while the town prospers (prosperity >= 0.35) | an offering tends it 5 days | a poor town lets the lamp go out | once a day per slot |
| A battlefield | quiet mounds | looters come back `looters_return_days` (6) after they were driven off | a battle the Chronicle records near the town makes it fresh (6 years) | burying lays it 20 days |
| A camp | occupied | raided camps fill again after 12 days | the valley's own outlaws killed empty it | raid only at night |

Measured in `test_wild_nests` NN7: ten years at Stag Hollow (K 14) hunted every three weeks swings 3.6-11.9, mean
8.9; hunted every day it sinks to its hidden pairs (2.9-5.0, mean 4.3) and never to nothing; it recovers from the
floor to 70% of K in 45 days of spring.

## Saves

`WildPlacesStore` (`game/world/wild/places/wild_places_store.gd`), subsystem `wild_places` in chunk `LAIR` (mixed):
section 255 the places' states, the nests' populations and the day they were lived to, a short log; each slot's
section its discoveries, uses, boons, snares, hunts and tracking. Canonical JSON, no `var_to_bytes`. The plan is not
saved (derived from the seed and the Chronicle). Rows in `docs/SAVES.md` section 5. Registered in
`ValleySession._register_session_subsystems` (one line).

## The roads (contract with parts 1 and 2)

`ValleyPlaces.encounter_hooks(lv, pos)` (within 140 m): `beast_on_kill` near a nest pressing on the roads
(weight = 2 x N/K x roam(season) x activity(hour), up to 3; none while the nest is cleared or driven off),
`looters` near a fresh battlefield, `pilgrims` toward a shrine or the stones (more when tended), `highwaymen` near an
occupied camp, `ghost` (or `cultists` at the altar) at a haunt by night. `on_encounter_outcome`: a beast killed
there is one fewer in its nest (the last clears it); looters or highwaymen beaten stay away 6 days; pilgrims helped
tend their shrine 3 days; a ghost helped is laid 10 days.

## Tests (registered in `tools/ci/run_godot_headless_ci.ps1` after `test_valley_life_hook`)

| Test | Checks | Planted faults |
| --- | --- | --- |
| `game/tests/wild/test_wild_places_data.gd` | 8/8: all 88 resolve; choices, boons, items exist; the shrine's offering; looters; the planner bounded, spaced, outside town, deterministic, a Chronicle battle on its bearing | a POI removed is named (WD2); two places sharing a line (WD3); two places 4 m apart fail the spacing check (WD8) |
| `game/tests/wild/test_wild_nests.gd` | 10/10: seasons, recovery on the logistic, the floor, famine and war within the band, resettling once, roaming and the hour, a ten-year soak | growth off: no recovery (NN8); no floor pairs: hunted out (NN9) |
| `game/tests/wild/test_wild_places_journey.gd` | 13/13 from New Journey by walk / face / E / card buttons / quick save / quick load: the shrine found (toast, journal, pin), its prompt, its card, the offering (paid, healed, blessed, tended, a rumour), once a day; Stag Hollow's card, a tracked stalk (meat and a hide in the pack, one fewer deer); quick save, a second stalk, quick load restores; the den's beasts on the roads and one killed there; at the den: scout, drive off, the roads quiet | a forged candidate for a place that does not exist is refused (WJ12) |

## Photo list (PC, old_empire seed 11 New Journey; valley x, z in metres; New Journey starts at 18:00)

1. The wayside shrine at (88, -14), 18:00-19:00, from the east highroad at (96, -20) facing west: the prompt
   `[E] Kneel at the wayside shrine`, then the card after E (offer / pray / go on), then the notice after "offer".
2. The standing stones at (136, 145), dusk (17:00-21:00), from (136, 132) facing south: the card's ritual line
   "Touch the tallest stone as the sun goes down"; press it at dusk and again at noon (refused: "until dusk").
3. The foot of the falls at (-73, -155), morning, from the rock spit facing north.
4. Stag Hollow at (140, 94) at dawn (05:00-09:00) from (130, 90): the marker post (green), the hunting card, and the
   pack after a stalk (2 x fresh meat, a hide).
5. The wolf den at (112, 147) at dusk from (118, 138): the marker post (brown), the den card; "Fight them" and the
   pack coming out of the trees.
6. The boar wallow at (-140, 100) by day, across the river from the mill side.
7. The gibbet cage at (-144, 48) after 21:00 (who is there: "the caged one, talking to the road"), and the
   sacrificial altar at (-204, 204) at night.
8. The crag camp marker at (-28, 150) at night: the camp card ("Raid the camp while they sleep").
9. The map and the journal after walking out to the shrine: the pin "The wayside shrine" and "Found the wayside shrine".
10. Any marker post (beige: a place; grey: a dark place) from 30 m, to judge whether placeholder posts read at all.

## Species needing 3D bodies most (in order)

1. **dire_boar** (the alder wallow: a nest with no body at all; the card fight stands in for it).
2. **wolf** (the den's pack has the procedural wolves of `valley_combat_encounters.gd`; a real body is the next step,
   and `beast_on_kill` encounters will want them on the roads).
3. **red_deer** (Stag Hollow; today the procedural stags and `wildlife_herds` deer).
4. **rabbit** (the warren's snares and stalks).
5. **wildfowl** (duck/goose at the millpond reeds).
6. **crow_murder** (battlefield, gallows and gibbet occupants: crows on the beam).
7. **carrion_hound** (the bone pit, a nest kind not yet placed in the valley).

## REACH "after" rows (section 3 and 4)

| What | After | Where |
| --- | --- | --- |
| 88 POI types with a reason to go | W (in the valley: the ones that fit it) / H (all 88 resolved) | `data/surfacing/wild_places.json`; test_wild_places_data |
| Wild places in the walked valley | W | `ValleyPlaces` ("places" provider): prompt, card, ritual, reward |
| A reason to go (occupant, story from history, ritual, reward) | W | occupants by state, Chronicle battle/lair/events as lore, boons, heal, pack goods, pay |
| Wayside shrine | W | the road-traffic shrine hook now has the player's own prompt and offering |
| Discovery named in the journal and on the map | W | toast + `add_journal` + `add_map_pin` (ValleySurfaces) |
| Places answer back (looters return, a tended shrine talked of) | W | `WildPlacesStore` states; quest_log rumour |
| Hunting grounds | W | Stag Hollow, the warren, the reeds: stalk / track / snares; meat into the item ledger |
| Wolf den | W | a nest: scout / fight (the live pack) / drive off; replaces "a keep-out circle" |
| Seasons, broods, nests moving with the world and the player | W (felt) / H (soak) | `WildNests`; test_wild_nests |
| LairSim's two abstract lairs | W (tied) | lair_ref 101 (wolf den) and 102 (wallow): clearing a nest clears the lair; populations mirrored daily |
| Encounters from places and nests | H (hooks ready) | `encounter_hooks` / `on_encounter_outcome` for the "wild" director (part 1) |
| Set pieces for the places | - (by POI id later) | `setpiece` field per entry; the duet-l branch is not merged |

Not done: the region (other towns' country) does not yet carry these places (the planner is the valley's; the
region's `RegionSites` could call `WildPlaces` with a region Terrain later); placeholder posts only (no set pieces);
the wallow fight is a card, not a live fight; boons other than healing are named blessings without a mechanical
effect yet.

## After QA audit 1 (item 10, 2026-12-22): every place has an act with a consequence, where a player stands

Branch `claude/cloud-y-fix-places`. The explorer (PLAY_1, player 2) stood 6-13 m from the shrine, Stag Hollow, the
standing stones, the wolf den and the crag camp and had nothing to press; pray, look and scout gave words only.
Reproduced by `game/tests/wild/test_wild_places_reach.gd`: New Journey by clicks (every rule on), then QA's own
hands (`game/tests/qa/qa_play_lib.gd`, copied verbatim from `claude/cloud-qa-play1`: W held with the camera turned,
E, card buttons clicked, Esc), the explorer's spots in his order. On `cloud-z-all` 7e1c3003: 3/9 (no prompt at any of
the six). With the repair: 9/9.

| Cause | Repair |
| --- | --- |
| A place's prompt was offered only within 2.6 m of its post | A place is an area: `valley.reach_m` (default 6 m; shrine 8, wonder 8, camp 10, battle 9, ruin 7; the standing stones 13, the falls 9) and `reach_m` on each nest and ground (den 15, wallow 12, Stag Hollow 14, warren and reeds 10) |
| The bandit lookout had nothing when no chief was cast | A vantage there (`valley.vantages`): `[E] Look out over the valley` marks every place, nest and ground within 230 m not yet found, once a day; a chief standing there still takes the key first (`bias_deg` -15) |
| Pray, look, talk, news, read, peer, count from cover, read the names, listen: words only | Once a day a place tells of the nearest place you have not found: it is found, pinned and in the journal ("You learn of {the place}, about {n} m {direction} of here. It is on your map now.") The card's hint says so while something is left to find |
| Boons other than healing did nothing | Each boon `does` one thing, said on the card and in the result: **reveal** (far sight, a shepherd's eye, a hunter's tip, road news...: places within 160 m are marked), **ward** (safe passage, guest right, a witch's charm, the shrine's grace...: the road's hostile kinds x0.35), **luck** (+0.15 on a stalk; a nest fight hurts x0.6), **omen** (ill omen: hostile kinds x1.6). Ward and omen reach the road director as scaling hooks (`mult`), never staged themselves |
| The wallow's and den's "watch" was words only | Watching from cover marks the nest watched today: a fight there hurts x0.6 and a drive works up to 95% of the den's keep (85% otherwise) |
| The den's wolves bit before anything said a den was there | Nests and grounds are found like places (journal, pin); a nest's toast warns "{Name} is close: wolves about." |
| Found places reached the map only after a sleep | The pin and journal commands were queued on the command bus and never flushed; `discover` flushes |
| "The caravan you passed ... have moved on" for people never seen | Told only for an encounter whose card the player opened (AUDIT_2 #9; it was: came within 35 m): "No sign now of the {who} you met on {road}." |

Check: `WildPlaces.consequence_gaps` (test_wild_places_data WD9): every one of the 88 POI types has, at 02:00, 06:30,
12:00 and 19:00, at least one free act that heals, pays, gives, blesses, marks, points on or changes the place;
planted fault WD10 (a prayer that only talks is caught for all three shrines at all four hours). Director WD1w: a
ward scales after every add and is never the hook staged (planted fault: a ward that only adds).

Photos for the PC (llvmpipe / NOT GPU-verified; none taken): seed 11 old_empire, the explorer's spots at the hours the
test reached them: shrine from (94,-17) at 18:20; Stag Hollow from (131,90) at 18:45; the stones from (136,133) at
19:00 (dusk light); the wolf den from (120,137) at 19:00 with the pack up; the crag camp from (-29,145) at 19:30; the
switchback lookout from (-58,148) at 19:40 looking south-east over the valley.


## After QA audit 2 (2026-12-22): no act that only talks, no raw line

QA found every place, but the wolf den and the boar wallow (when not fought) and the grotto changed only words, and four
lines read wrong. Now:

| Place | Act | What changes |
|---|---|---|
| wolf den | watch from cover | a hide they dragged in, into the pack, once in 6 days (`wild_nests.json` `find`); a fight or drive today still goes better |
| wolf den | drive them off | fresh meat from their kill (`left`); for 10 days the valley's own pack lies low: it breaks off and starts on nobody who walks by (a blow still wakes it), and the roads see fewer beasts. Too many of them: the drive fails and costs 12 % of your health |
| boar wallow | watch from cover | a broken tusk, once in 9 days |
| boar wallow | drive them off | the miller's lad pays six copper; raids pause; the same price for failing |
| either, while driven off | drive again | refused: they have not come back yet (no pay twice) |
| waterfall grotto | reach behind the water | a river pearl, once in 9 days (`more`: an act only this place has) |
| waterfall grotto | the spray | also quenches thirst (`also`: what a template's act does besides, here) |

Words: goods carry their own article ("You pay and stow a sack of flour."), and a Chronicle line is told as a sentence
(`ValleyPlaces.told`, through `ChronicleFormat.prose`): "SITUATION threat opens in Pellaemund" is told as "A threat troubles
Pellaemund.", and the "ARMY" tag is dropped. Running past a place (over 3.6 m/s) its words come only within 3 m of it
(`valley.reach_m.running`); slow down or stop and the whole area offers them as before.

Tests: `test_wild_places_change` (New Journey by clicks, keys and card buttons only) and `test_wild_places_data` WD12, WD13
with planted faults. PC-lane edit, function-scoped: `game/scenes/valley/valley_combat_encounters.gd` (`wolves_lie_low`,
`set_wolves_lie_low`, one term in `_tick_wolf`).

## Two places the past has left (SP orders A96 and G143, 2026-12-23)

Two places near home, 84 to 215 m from the middle of the town and 9 to 38 m off a road, that this world's own history puts there. Which event,
and so what stands there, is read from the Chronicle; no two worlds need have the same.

**The picture stone.** A slab in what is left of a wall. Its face is one low relief of the event that touched this town most: twenty kinds of
event, twenty pictures, put together from marks (figures, towers, flames, the realms' own arms), with the season in its sky, more dead where
more fell, and the year in strokes. E: kneel and read it (picture, year, the Chronicle's own sentence); find the year in the Chronicle (the
book opens at the leaf where the same event stands); scrape the moss off (45 minutes, the old red shows, candles stand there from the next
day); or prise the bronze out (9 copper, a face goes with it, a theft by day). A stone never changes its mind: its event is kept with the save.

**The dark place.** One of four, by what happened here lately:

| What happened | What stands there | Who is there | Who in town takes the word |
| --- | --- | --- | --- |
| a battle or a taking in a war not yet over | a field, its dead under cloaks | a sister who looks for her brother | Sister Odile Vane |
| a hanging | a gibbet and its board | somebody who brings flowers at dusk | Captain Torwald Reed |
| hunger or sickness | a lime pit, a bell on a post | the man with the cart | Matron Edyth Barrow |
| a sack, raiders or a fire | a burnt farm | the farmer and a chest | Old Wendel Marsh |

He puts it right with his own hands (hours, by day the law may see him at the gibbet), carries word to the one person who can (they go out that night),
robs it (some copper, a theft, an ill omen, and it shows), or goes by. Each end leaves another form, another card and other talk in town for five days.

| Rule | Mean | What disturbs it | Bound |
| --- | --- | --- | --- |
| The cause | the heaviest fresh event, by kind, nearness and age | a peace, a newer event, an end | one place; none without a cause |
| How long | until put right; 14 days after that the next cause may take it | the player's hand, word carried | left alone it is put right after 45 days, a field 3 days after the peace |
| The road beside an uncleared field | looters at weight 1.2 | beaten there, they stay away | the encounter director's own pace |

Nothing gratuitous: no face, no wound, no blood; the dead are cloaks, a coat and hood, stakes with ribbons.

Files: `data/surfacing/dark_places.json` (every word, number and mark), `game/world/wild/memory/`, `game/world/wild/places/scenic_forms_dark.gd` (the five forms,
shades in the theme's `scenic_palette.json`). Tests: `test_valley_memory_data`, `test_valley_memory_journey` (`-- preset=x seed=n short=1` for another world).
Pictures: `docs/cloud/y/scenic/dark_forms.jpg`, `dark_stone.jpg` (llvmpipe / NOT GPU-verified; the crows are white pegs there, the ground is a plain sheet).

### Photo list (PC; valley x, z in metres; an "act" is done at the card)

1. old_empire seed 11, the picture stone at (48, 72), a peace of year 2: at 10:00 from 6 m, moss on; again after "Scrape the moss off it"; again the next day (candles).
   Does the relief read at eye height, and does the red show from the road?
2. old_empire seed 11, the burnt farm at (-24, 84), raiders in year 5: 16:00; again after "Rake it out with him, and stand a post" (new posts).
3. old_empire seed 1, the gibbet at (-120, 12): 18:30 (whoever brings the flowers is there from 17:00 to 21:00), against the evening sky; does the chain swing?
4. old_empire seed 1, the picture stone at (12, 96), hunger in year 4: 10:00.
5. free_cities seed 5: the gibbet at (72, 84), 18:30; the picture stone at (-24, 108) tells a peace of the year 0 (a ring instead of strokes).

## Country (REALM_REGION=1) (owner's order 2026-12-22 07:05 ET, item 2)

Branch `claude/cloud-y-country-places`. Every place has an act with a consequence where the player stands; with the
region on, the places plan covers the wide country and not only Belorgard's +-228 m; no place is found while it is out
of sight; the region's farmstead has a small act; and the PC nature lane's set pieces of the ten kinds that invite a
hand get one each, the other fifteen kinds none. Region off: the valley plans exactly as before (the country rows are
only added when `world.region` exists), and only discovery changed (sight, below).

### What changed

| What | Where | How |
| --- | --- | --- |
| Country places | `game/world/wild/places/wild_country.gd` (`WildCountry`, pure of a `CountryTerrain`; `RegionTerrain` reads the region's design, never a loaded page, so the plan is the same whatever is streamed) | Along every region road (not the basin's) places at uneven gaps drawn from `country.road_gaps_m` (300, 600, 900 or 1300 m; mean about 770 m: now two close together, now a long quiet stretch), the first at 120 m plus a seeded shift; beside the road (3-8 m from its edge for a roadside kind, else 8-18 m); one on a ring 70-120 m past each outlying hamlet's pad; one in each open page with nothing within 260 m of its middle; the farmstead. Never on Belorgard's page (+24 m), within a hamlet's radius + 70 m, within 60 m of a dungeon mouth (its own act is not duplicated) or 45 m of the farmstead, on water, a pad, a slope over 0.6, or within 40 m of the edge. Kind drawn by `region.design.biome_at` from `data/biomes/<biome>.json` pois (no nests, bridges or entrances); the same kind never twice within 4 km (the whole country), nor one that stands in Belorgard's own valley; 150 m apart; at most 40. Seeded (`RealmRng` STREAM_WG_POI); planned once a world (8-40 ms on the real country, measured in WC0), cached by world and seed, then added to `plan_list`: the same prompt, card, choices, found, pin, map and road-director hooks as a valley place. A country place is seen from 32 m and its prompt reaches 3 m further (a rider on the road). Rules: `data/surfacing/wild_places.json` `country`. |
| The farmstead | `nature_acts.json` `places["site:farmstead"]` (template `work`) | `[E] Call at the farmstead`, called from the lane where its track meets the road: lend a hand by day (5 copper), buy a dozen eggs (4 copper, into the pack), ask for news (points to a place you have not found), go on. |
| No place found out of sight | `game/world/wild/places/wild_sight.gd` (`WildSight`, pure) and `ValleyPlaces.sees` | Found only within sight (valley 16 m, country 32 m, a nest its reach + 6 m), inside the cone the camera faces (75 degrees either side), and with a clear line from the eye (1.6 m) to one of the post's heights (0.8 / 1.6 / 2.6 m): the ground between (`world.ground_y_at` every 1.5 m, 0.25 m clearance) and a physics ray (walls; a hit within 2.5 m of the post is the place's own marker). Within 3 m it is found whatever the way you face; opening a card on a place or nest finds it (you are looking at it). Rules: `wild_places.json` `valley.sight`. Told places (a prayer's reveal, a vantage, far sight) are still marked: that is being told, not seeing. |
| Nature set pieces | `ValleyPlaces.nature_api` / `nature_near` (duck-typed: `region.places` or `region.nature_places` with `items_in(Rect2)`; a test may set `nature_source`); words and numbers in `data/surfacing/nature_acts.json` (registered in `data/packs/registries.json`) | Ten kinds, each a card of `wild_places.json` shape, resolved by `WildPlaces.resolve` (the files are joined by `WildPlaces.with_acts`): **old_well** draw water (thirst through `ValleyNeeds.drink`), wish (1 copper, small luck); **shrine** the shrine template (offering: 2 copper, half your hurts, wayfarer's grace, tended 5 days; prayer: lore and a place you have not found); **standing_stones** touch (far sight: places within 160 m on your map), walk the ring (a place you have not found); **dolmen** a coin (ancestors' nod; 25 % the coin slides into the dark: an ill omen), look in (lore, a place); **cairn** add a stone (careful step, luck); **fallen_giant** reach in (tinder fungus into the pack; 30 % an adder: hurt, nothing), rest; **blossom_ring** lie down (60 % of your hurts; 40 % the fey's price: an ill omen), a gift (1 copper, fey luck); **glow_ring** step in (fey luck and a little healing; 35 %: bruised and an ill omen), walk round it (a place); **hives** honey into the pack (50 % stung); **camp_ashes** read the ashes (who camped here: highwaymen, deserters, refugees, pilgrims or hunters; the road director is offered that kind within 420 m for 2 days through `encounter_hooks`, and meeting them spends the trace), rest. Every act once a day per kind and player except drinking (thirst is its own limit); a luck boon held makes a risk rarer (x0.6). Set pieces are not "found" or pinned (170 pins would bury the map). The fifteen others (`quiet`) have no button. |
| New effect keys | `WildPlaces.resolve` | `drink`, `risk {p, hurt, heal, boon, item, text}` (drawn in `ValleyPlaces._strike_risk` from RealmRng: the piece, the act, the day, the slot), `trace`. |
| Saves | `WildPlacesStore` unchanged in shape | Country places, set-piece acts and traces are new keys in the existing maps (`docs/SAVES.md` row updated); old saves load unchanged. |

### Density (seed 11, old_empire, measured by test_wild_country_places WC0)

The real country of seed 11 (2 km across, 4.6 km of region road, three outlying hamlets) holds 29 country places: the
farmstead, 9 by the roads, 1 round a hamlet, 18 in otherwise empty pages; one per 513 m of road (the 320 m step loses
steps to towns, mouths, the basin and spacing) and one per 0.13 km2 of country; planned in 7-40 ms. At a run (5 m/s) a
road place comes about every 1.7 min, at a walk (2.8 m/s) about every 3 min; every one has an act (template cards; none
is words-only, `consequence_gaps` WD9). With the nature lane merged (scratch run) the same seed held 27 country places,
and a set piece stands on about every 94 m glade, a share of them of the ten kinds.

### Gates

| Test | Checks | Planted faults | Fails on the base |
| --- | --- | --- | --- |
| `game/tests/wild/test_wild_country_data.gd` (seconds) | CD1-CD7: sight over a rise, through a wall, the cone; the ten kinds act and the fifteen are quiet, each act has a free consequence at every hour; the adapter gives the ten kinds only and nothing without the API; the planner bounded, deterministic, clear of towns, mouths, basin and edge, a place every road step, the farmstead; risk, drink, trace reach the outcome | ground ignored (CD1), no ray (CD2), no cone (CD3), a talking hive (CD4), a quiet kind slipped in (CD5), no town clearing (CD6) | all (no such classes or data) |
| `game/tests/wild/test_wild_country_places.gd` (about 8-10 min; REALM_REGION=1 set by the test) | WC0-WC7 by New Journey clicks and keys out of Belorgard by its roads, to the farmstead's lane and back, on to the nearest other hamlet (seed 11: Halafell): plan covers the country; plan rules; places found in sight; a place behind a rise not found from there; places met: prompt, card, a change; the farmstead's act; a nature set piece (SKIP without the API, counted as skipped); no errors, no teleport, no fall | a press that changes nothing (WC4); ground ignored (WC3) | WC0-WC5 (no country places, no farmstead act) |
| `game/tests/wild/test_wild_places_reach.gd` (valley, unchanged) | 9/9 with the sight rule on (QA's explorer route) | - | - |
| `game/tests/wild/test_wild_places_journey.gd`, `_data`, `test_wild_nests` (unchanged) | 13/13, 11/11, 10/10 | - | - |

Results on this branch (seed 11, shared 4-core box): test_wild_country_data 7/7; test_wild_country_places 6/7 passed,
1 skipped (WC6: no nature API on this base), **WC3 fails**: on seed 11 no place near the walked roads stands behind a
rise from them (the country there is gentle: the only place a rise hides within its sight range is the valley's crag
camp, and the way to that spot passes it in plain sight, so it is found first, as it should be). The rule itself is
proved by CD1-CD3 with planted faults and by the valley tests above; WC3 also looks, at every waypoint, for any place in
range and faced that the ground hides (and that ignoring the ground would have found). A seed or route with relief will
pass it; the gate stays as it is rather than be bent to pass.

**Proved only in a local scratch merge with `claude/prod-nature`** (worktree `/home/user/wt-y-scratch-nature`, local
branch `scratch-nature-test`, deleted afterwards, never pushed; prod-nature's natives rebuilt; `REALM_FINE_FLORA` unset,
which is on): `RegionPager.places` is a `NaturePlaces` whose `items_in` answers; ValleyPlaces finds it duck-typed; WC6:
walking by keys to a dolmen by the east road (`nat:dolmen:440833`), `[E] Stoop at the dolmen`, its card, "Lay a coin"
took 1 copper and (the 25 % risk struck) laid an ill omen; WC5 (the farmstead) passed there too. In that merge the walk
fell through the country's floor (FallNet, see below) in one of two runs, and its plan differs (27 places).

**Found on the way (region lane, not Y):** walking by keys in the country headless, the body fell through the floor
(FallNet sent it back to Belorgard) in about half the runs: at (561, -18) and (550, -16) inside the farmstead's yard, at
(537, -25) and (519, -80) near it, at (531, 158) off road_8, at (368, -268) and (383, -227) by road_3, at (401, -61) and
(413, -77) on road_5 (scratch merge), each 5-16 m under `ground_y_at`, sometimes where `ground_live_at` had said the
floor was in. The farmstead's place is called from its lane, not its yard, for that reason. The test waits for
`ground_live_at` and a floor ray before each leg and fails WC7 on any fall.

Both are registered in `tools/ci/run_godot_headless_ci.ps1` after `test_wild_places_reach`.

### Photo list for the PC (llvmpipe / NOT GPU-verified; no photo taken here)

New Journey old_empire seed 11 with `REALM_REGION=1` (and, for 5-6, the nature lane merged with `REALM_FINE_FLORA` not
`0`); New Journey starts at 18:00, the times are those the test reached.

1. The farmstead's lane at (542, -10), about 19:45, from the road at (541, -18) facing north: `[E] Call at the farmstead`,
   then its card (help by day, buy eggs, news) and the notice after "buy".
2. The granite tor by road_3 near (366, -277) (seed 11; its exact point is printed by WC0 as `wc:tor:...`), about 20:30,
   from the road facing west: the marker, `[E] Climb the tor`, the card, the far-sight notice and the new pins.
3. The country map after the walk: the pins "The farmstead", "The granite tor" and whatever far sight marked.
4. A country place in an empty page from 30 m on a moor (e.g. `wc:peat_cuttings` in highland_moor; WC0 prints them all)
   at noon, to judge whether a placeholder marker reads at all in the open country.
5. (nature lane merged) The dolmen by the east highroad's spur (`nat:dolmen:440833`, scratch run) at dusk: `[E] Stoop at
   the dolmen`, the card, and the ill-omen notice when the coin slides off.
6. (nature lane merged) A cold camp (`camp_ashes`): the card's "Read the ashes" line, then the road ahead for the kind it
   names (the road director's weight for it is up for two days).

## Country nests (REALM_REGION=1): the wide country's own dens and hunting grounds

Branch `claude/cloud-y-nests`. The basin's two nests and three grounds are fixed; the country beyond Belorgard's page had
none. Now each world has 3 to 5 of its own (4 to 7 until the count showed them crowding the road places), on the same rules (`WildNests`), cards and consequences. Region off: the
basin is as it was, but for the sight past a trunk (below).

| What | How |
| --- | --- |
| How many | `country.count` [4, 7], drawn by the seed; at most 4 nests and 4 grounds, 2 to a biome; each kind and each beast at most once a country (`like`: great and wild boar count as one), so no two cards in a world read alike |
| Where | `WildCountryNests` (`game/world/wild/places/wild_country_nests.gd`, pure of a `CountryTerrain`): 25-45 m from a region road's edge (bends may bring it to 51 m), with no rise between it and the road (`seen_from_road`), at least 500 m apart, 260 m from any country place, 60 m from a live lair of the open country (`WildMonsters.plan`), 130 m past a town's edge, and only where a country place could stand (not on the basin's page, by a dungeon mouth, the farmstead, water, a pad, a steep slope, the edge). Those the roads have no room for stand out in the pages, away from every road, for whoever leaves it |
| What | 27 nests and 22 grounds in `data/surfacing/wild_nests.json` `country`. A nest stands only in a biome its species lives in (`data/monsters/species.json` `habitat` / `suggest_biomes`), a ground where the biome's `fauna` has its animal: read, not written twice. `biomes` narrows a kind to where its words are true; `fit: waterside` asks for a bank within 34 m |
| Words | each kind has its own name, prompt, sign and (`words.say`) its own way of telling a stalk, a fight, a clearing, a drive, a find and what is left behind; test NN11 refuses a line used twice |
| Found | in sight only, from up to 48 m (`country.sight_m`): a toast (a nest warns), a journal line, a pin |
| On the road | `encounter_hooks` within 140 m offers `beast_on_kill` with the den's species and name by its pressure; driven off or cleared: none; a beast killed on the road is one fewer in the den. It turns the director's choice of kind, never how often it speaks |
| Fight | on the card (`"fight": "card"`); only the basin's wolves are a live pack |

**Sight past a trunk** (`wild_places.json` `valley.sight` `thin_m` 1.25, `trunks` 3; all places): the first walk to a
country ground stood 29, 21 and 19 m from it, faced, on open ground, and did not find it: one old tree (a box 1.7 m
across) stopped the ray to all three of the post's heights, though `WildSight` says trees are thin.
`ValleyPlaces._wall_ray` now looks past up to three things no more than 2.5 m across; a wall, a house, a rise or a thick
wood hides a place as before (WN7).

### Mean, loop, bounds (VISION 2.1)

The same as the basin's table above: mean K_eff; loop `RECOVERY_LOGISTIC`; disruptions season, famine, war, the player's
hunting and clearing; bounds `K_BAND`, `FLOOR_PAIRS`, N <= K_eff, one resettling a clearing (never in winter), two stalks
a ground a day. A find comes back after its own `days` (5-14), so watching a den is not a purse. The number of dens is a
fixed rule (`country.count`): a cleared den is resettled where it was, never replaced elsewhere.

### Biomes with none of a kind

No nest: archipelago, desert_dunes, lakeland, oasis, salt_marsh (their species are people, spirits or sea beasts). No
ground: blighted_land, necropolis_plain, warscar (no game lives there). Neither: crystal_barrens, obsidian_fields,
skyshard_reach.

### Saves

`WildPlacesStore` is unchanged in shape: the country's dens are new keys `country_<kind>` in `nests` (and in the slot's
`discovered`, `tracked`, `hunts`, `snares`). The id is the kind, not the position. An old save loads without them and they
begin that day; a state whose den is not in this world stays in the store and does nothing.

### Measured

Ten real regions (seeds 1, 2, 3, 5, 7, 11, 13, 17, 23, 42): 5, 7, 6, 4, 6, 7, 5, 6, 5, 5 dens and grounds, every rule kept,
planned in at most 107 ms on a loaded 4-core box, once a world (there without the live lairs). In New Journey, seed 11, with
the lairs: 7 (4 nests, 3 grounds) in 100-240 ms. Beasts by the road stand 26-44 m from its edge; the ones out in the pages
250-750 m from it.

### Tests

| Test | Checks | Planted faults |
| --- | --- | --- |
| `test_wild_nests` NN10, NN11 | all 49 kinds recover, keep their floor, clear, resettle once, stay under K; the data: habitat, goods named, models exist, every line there and none twice | two that do not breed; a stolen line; a lion on the moor |
| `test_wild_country_data` CD8-CD10 | a made-up country over 20 seeds and the real regions of three (`Y_NEST_SEEDS=1,2,...` for others; about half a minute each): count, determinism, spacing, towns, places, lairs, habitat, sight from the road; the store and an old save | each rule switched off in turn; a den on the road; a save that forgot them |
| `test_wild_country_nests` WN0-WN7 (5-7 min) | New Journey with the country on, by keys to the nearest den or ground: found in sight, prompt, card, the pack changed, its beasts on the road and gone when driven off, quick save and load | no press, no change; nothing thin, a trunk hides |

`Y_NEST_KIND=nest` walks to the nearest den instead (seed 11: the bear's hole, 672 m by road): run by hand, not in CI,
where the nearest is the roe coppice.

### Not proved

- Nothing was looked at: headless only. What stands at each is a stand-in model (`prop`: den, wallow, warren, reed_hide,
  waycairn, mine_mouth).
- A winter, a famine and a resettling in the country were not lived through in a journey, only in the pure tests.
- The dens and the live lairs of `WildMonsters` do not know of each other beyond keeping 60 m apart: killing a live pack
  does not thin a den.

### Species without a scene of their own (for the monsters lane)

Every nest names a species of `species.json`: basilisk, bat_swarm, blight_hound, canyon_wyvern, carrion_hound, cave_bear,
crocodile, crow_murder, dire_boar, ettercap, giant_leech, giant_rat, giant_serpent, giant_spider, giant_termite,
gloom_moth, griffin, harpy, hedge_goblin, lion, moor_hound, salamander_drake, swamp_croc, wasp_queen, wolf, yeti. Most often
met on the ten seeds: wolf, dire_boar, hedge_goblin, gloom_moth, moor_hound, giant_spider. Grounds: red deer, roe deer,
hare, rabbit, elk, reindeer, grouse, capercaillie, snipe, otter, wild boar, ibex, goat, bighorn, antelope, oryx, saiga,
water buffalo, tapir, arctic fox, cave deer, ibis.
