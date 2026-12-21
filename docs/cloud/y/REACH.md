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

## After (filled in per part)

See the part docs in this folder and `docs/cloud/STATUS_Y.md` on `claude/cloud-hub`. Parts 3 and 4 (places outside
towns, hunting grounds and nests): `PLACES.md`, section "REACH after rows".
