# Reach audit: encounters, villains and places outside towns (cloud Y, 2026-12-21)

How this was checked: the code was read on `origin/claude/trial-stage3` (`c416fbbc`) plus `claude/cloud-x-reach`
(`e0cb6679`), following real input from the title screen. Each part's end-to-end test (listed at the end) proves its
row once the part is done; the "after" column is filled in when it is.

Key: **W** reached in the world by walking up and pressing a prompt; **P** a panel or menu only; **H** headless or
test only; **D** a debug key only; **-** missing.

## The path in

- **New Journey:** `MainMenu.launch_new_world()` (`game/scenes/menu/main_menu.gd`) -> `RealmLauncher._on_menu_start_world`
  -> `start_world_from_config` -> `scenes/valley/living_valley.tscn`. State lives in `ValleySession`.
- **The walked world:** Belorgard and its valley (`ValleyWorld`), with roads from `valley_landscape_builder.gd`
  (`west_bridge_mill`, `east_caravan_highroad`, `north_quarry_road`, `south_watchtower_switchback`, lanes and trails)
  that `RoadTraffic` already walks. The region (other towns and the country between them) is off by default
  (`REALM_REGION=1`).
- **Between towns:** the map screen or the hamlet key calls `_travel_to_hamlet`; the Ledger atlas calls
  `ValleySession.travel_to_settlement`, which advances the Chronicle by days. Its road encounter is a roll on a flat list
  of five words (`caravan_merchant, patrol_watch, road_bandits, pilgrim_news, broken_wagon`) whose only effect is a
  journal line and a notice: nothing is met, nothing is chosen.
- **Input:** `interact` -> `LivingValley.interact_candidates/interact_prompt/use_interact_target`; cards are
  `InteractionCard`. Cloud X's `ValleyLife` hook lets a provider add candidates without editing those functions; Y
  registers its providers there.
- **The Chronicle from GDScript:** `session.chronicle` (GDExtension): `get_realms` (wars, enemies, claimants),
  `get_settlements` (famine, besieged, ruined, fire, unrest, prosperity, garrison), `get_parties` (army, caravan,
  warband), `get_notables` (name, role, traits, office), `get_sites("lair")` (occupant, threat, history),
  `get_poi_events`, `events_since`, `submit_deed`.

## 1. Encounters on the road and in the wild

| What | Before | Where |
| --- | --- | --- |
| Caravans on the road, met, escorted or raided | W | `valley_caravan_parties.gd` binds `RoadTraffic` carts to the Chronicle's caravans |
| Salt caravan, road patrol, minstrel | - in default play | `valley_road_encounters.gd`: candidates only when `show_legacy_kiosk_props` (default false) |
| Bandit camp, wolf pack, stags, training yard | W (fixed) | `valley_combat_encounters.gd`: four hand-placed anchors, 3 hard-coded bandits, no Chronicle read, not saved |
| Road traffic (travellers, carts, mules) | W (ambient) | `road_traffic.gd`: a function of time; `bandits_cleared` always false |
| Encounters drawn from wars, famine, sieges, caravans, lairs, season, hour, weather, standing | - | the only director that couples to the Chronicle (`road_encounter_director.gd`) is mounted only for the dev console |
| Highwaymen, deserters, refugees, pilgrims, hunters, a duel, a broken cart, a beast on a kill, a ghost at a crossroads, each talk / avoid / help / rob / fight | - | |
| A trace others remember | - | |
| Pacing: quiet stretches, no repeats, density by settings | - | `travel.encounter_rate` is read only by the fast-travel roll |
| Fast travel encounter | H (a word in the journal) | `valley_session.gd travel_to_settlement` |

## 2. Villains with a life

| What | Before | Where |
| --- | --- | --- |
| Bandit chief, robber baron, cult leader, usurper, tyrant as Chronicle people | - | `FK_BANDIT`/`FK_CULT` exist in `core_tokens.h` but nothing uses them; `PF_OUTLAW` is set by exile |
| Claimants and revolts | H / heralds | `sys_politics.cpp` (session R), surfaced by `RealmWatch` as notices |
| Plots (usurp, assassinate) among notables | H | `notables_v2_sim.gd` |
| Named bosses | H | `boss_encounter_sim.gd` |
| Killing a bandit captain | D | `DS_KILL_BANDIT_CAPTAIN` via `quest_director.deed_kill_bandit_captain`, a debug key only |
| Lairs | H | Chronicle lair sites (`get_sites("lair")`) feed site dungeons; `LairSim` has two abstract lairs, drawn nowhere |
| A villain grows if ignored, bargains, holds a grudge; exposed, joined, ransomed, overthrown, slain | - | |
| A tyrant felt in the town (taxes, patrols, fear, resistance) | - | |

## 3. Places outside towns

| What | Before | Where |
| --- | --- | --- |
| 88 POI types in `data/biomes/_pois.json` | data only | 58 `planned:*` builders; no occupant or interaction field |
| POIs placed in the region | W (entrances only, region on) | `region_planner._pick_poi` picks dungeon POIs; `RegionSites` builds farmsteads and entrances |
| Set pieces for 18 kinds | H (branch) | `claude/duet-l-all-wired` (`PoiSetpieceGrammar`), needs the PC's `realm_voxel` DLL rebuild and GPU review |
| Wayside shrine | W (ambient) | a road-traffic hook pilgrims kneel at; the player has no prompt there |
| A reason to go (occupant, story from history, ritual, reward) | - | |

## 4. Hunting grounds and nests

| What | Before | Where |
| --- | --- | --- |
| Wildlife | W (look only) | `wildlife_herds.gd`: graze, wary, flee; no kill, no season, no save |
| Wolves and stags to fight | W (fixed) | `valley_combat_encounters.gd` |
| Wolf den | - | a keep-out circle in `data/ai/wildlife.json` |
| Seasons, broods, nests moving with the world and the player | H | `WildlifeEcologySim`, `FaunaEcologySim`, `LairSim` (abstract) |

## After (all four parts, merged on `claude/cloud-y-all`)

Details, bounds and photo lists: `ENCOUNTERS.md`, `VILLAINS.md`, `PLACES.md` in this folder. Every W row is proven by
an end-to-end test from New Journey that uses player commands only (walk, face, press `interact`, press a card button).

| What | Before | After | Proof |
| --- | --- | --- | --- |
| Encounters drawn from the live world and `data/monsters`, not a flat table | - | W | `test_wild_director` 35/35, `test_wild_encounters_journey` 22/22 |
| Highwaymen, deserters, refugees, pilgrims, hunters, patrol, duel, broken cart, beast on a kill, ghost, looters, cultists | - | W (people fights: real bodies; beasts and ghosts: by odds) | same |
| Talk / avoid / help / rob / fight, a trace others remember (deed told to a named townsperson, rumour, journal, slot log) | - | W | same |
| Pacing: quiet stretches, 4-kind memory, density by `travel.encounter_rate` | - | W | same |
| Fast-travel encounter | H (a word) | P (the director's kind and an outcome text in the atlas and journal) | `test_wild_director` WD fast-travel checks |
| Villains as Chronicle people (tyrant, usurper, bandit chief, robber baron, cult leader) | - | W | `test_villain_roll` 18/18, `test_villains_journey` 16/16 |
| Grow if ignored, bargain, grudge; expose, join, ransom, overthrow, slay | - | W (overthrow: R's plot desk when present, else a bounded abstract rising that does not depose in the Chronicle) | same |
| A tyrant felt in town (levy, patrol, fear in `TownPressure`, resistance contact) | - | W | same |
| Killing a bandit captain | D | W (a real fighter; the person dies in the Chronicle) | same |
| 88 POI types with a reason to go | data only | W in Belorgard's valley / H all 88 resolved | `test_wild_places_data` 8/8, `test_wild_places_journey` 13/13 |
| Discovery (toast, journal, map pin per slot); places that answer back | - | W | same |
| Hunting grounds (stalk, track, snares) | - | W | `test_wild_nests` 10/10, `test_wild_places_journey` |
| Nests (wolf den wakes the real pack; boar wallow by card), seasons and broods, LairSim lairs tied in | - / H | W | same |
| Villains and nests feeding the encounter director (`encounter_hooks`, `on_encounter_outcome`) | - | W | `test_wild_director` WD9, `test_wild_places_journey` WJ10 |

Still missing: the region's country (`REALM_REGION=1`) carries no Y places yet (its walk-in encounters fit the ground since INBOX_Y 2026-12-22 #3: `ENCOUNTERS.md` "Country", `test_wild_country_encounters`); set pieces
(duet-l) attach later by POI id; beasts and ghosts have no bodies to fight (the beast spawner is inside the PC-owned
`valley_combat_encounters.gd`); the live encounter on the road is not saved across a load (it wanders off); blessings
other than healing have no effect yet; Chronicle lairs report `occupant: ""` in old_empire.

## Species the PC monsters lane should build first (merged order)

1. `wolf` (road beasts on a kill, the wolf den, the deepwood pack)
2. `dire_boar` (boar wallow nest)
3. `black_dog` (crossroads at night)
4. `barrow_wight` (ghost kind near graves)
5. `red_deer` (Stag Hollow hunting ground)
6. `werewolf` (beast on a kill at night)
7. `draugr`
8. `rabbit`, `wildfowl`, `crow_murder`, `carrion_hound`
