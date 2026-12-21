# STATUS Y (cloud lead Y: encounters, villains, places worth finding)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| all (merge of 1-4) | `claude/cloud-y-all` | `d47362e8` | merging (villains pending) | see log | - |
| 0 reach audit | `claude/cloud-y-encounters` | `f05eff86` | done | - | `docs/cloud/y/REACH.md` |
| 1 road and wild encounters | `claude/cloud-y-encounters` | `5bdd7fb2` | done on its branch | `test_wild_director` 35/35, `test_wild_encounters_journey` 22/22, data_tools 70/70, overhaul OK, lints 0 | `docs/cloud/y/ENCOUNTERS.md` photo list (5 shots: mill road afternoon (-95,15)->(-200,48), highroad morning, farmland junction (88,-6) after 20:00 ghost, deepwood trail dusk, a fight mid-swing). PC-lane edits: `game/ui/strings/en_ui.json` (+10 `atlas.encounter.*`), `game/ui/models/atlas_travel_model.gd` (1 line: warning tone). `valley_session.gd`: fast-travel roll uses the director; `WildEncounterLog` subsystem line |
| 2 villains | `claude/cloud-y-villains` | - | in progress | - | - |
| 3 places outside towns | `claude/cloud-y-places` | `f25cf55e` | done on its branch (not yet merged with parts 1-2) | `test_wild_places_data` 8/8, `test_wild_places_journey` 13/13 (re-run by the lead), data_tools 70/70, overhaul OK, lints 0 | `docs/cloud/y/PLACES.md` photo list (10 shots: shrine (88,-14) at 18:00, stones (136,145) at dusk, falls, Stag Hollow at dawn, wolf den at dusk, gibbet and altar at night, crag camp, map pin, a marker post at 30 m); placeholder marker posts only. No PC-lane edits; one line in `valley_session.gd` (`WildPlacesStore` subsystem) |
| 4 hunting grounds and nests | `claude/cloud-y-places` | `f25cf55e` | done on its branch | `test_wild_nests` 10/10 | see part 3 |

## Log

- **2026-12-21 ~22:00 UTC:** Session start (scheduled run). Base `origin/claude/trial-stage3` (`c416fbbc`) per INBOX_Y,
  plus `claude/cloud-x-reach` (`e0cb6679`, fast-forward) to reuse X's `ValleyLife` interact hook and the New Journey test
  helpers (`tests/life/life_journey.gd`) instead of a second hook in `living_valley.gd`. Linux toolchain bootstrap
  running; reach audit (`docs/cloud/y/REACH.md`) in progress.
- **2026-12-21 ~22:35 UTC:** Reach audit pushed (`docs/cloud/y/REACH.md`, `f05eff86`): road encounters other than the
  Chronicle-bound caravans are fixed anchors or hidden behind `show_legacy_kiosk_props`; the fast-travel encounter is a
  flat five-word roll with a journal line; no villain is a Chronicle person in play (bandit captain kill is a debug key);
  POIs other than dungeon mouths have no occupant or interaction; wildlife is look-only. Three parts started in parallel
  worktrees (encounters; villains; places + hunting grounds), composing through `ValleyLife` providers and an
  `encounter_hooks` contract (villains and nests feed the encounter director). Chronicle is read only, not edited.
- **2026-12-21 ~23:25 UTC:** Baseline on the base commit: data_tools 70/70, overhaul_checks 69/69 (report-only).
- **2026-12-21 ~23:40 UTC:** Parts 3 and 4 done on `claude/cloud-y-places` (`f25cf55e`). All 88 POI types resolve to a reason
  to go (`data/surfacing/wild_places.json`: occupant by state, story from Chronicle history, ritual, reward, choices; a
  `setpiece` field so duet-l's set pieces attach by POI id later). The valley's countryside gets up to 14 places (11 for
  old_empire seed 11), found within 16 m (toast, journal, map pin per slot); shrine offerings, looters who come back
  after 6 days, neglect from low prosperity. Hunting grounds (stalk, track, snares: meat and hides into the pack) and two
  nests (wolf den wakes the valley's real wolf pack; boar wallow is a card fight) on a seasonal logistic with a
  breeding floor and bounded resettling, tied to LairSim lairs 101/102. Limits: region towns' country not covered;
  blessings other than healing have no effect yet; wolf den calls a private `_alert_wolf_pack` (guarded).
  Species needing 3D bodies most (places): dire_boar, wolf, red_deer, rabbit, wildfowl, crow_murder, carrion_hound.
- **2026-12-21 ~23:55 UTC:** Part 1 done on `claude/cloud-y-encounters` (`5bdd7fb2`). Walk out of Belorgard and something
  waits ahead on the road, drawn from the live world (wars and armies, famine and sieges, refugee heralds, caravans,
  unrest and garrison, lairs, hour, season, weather, biome, money, fame, infamy, the slot's own past traces) and from
  `data/monsters` species by habitat, lair and night; ten kinds (highwaymen, deserters, refugees, pilgrims, hunters,
  patrol, duel, broken cart, beast on a kill, ghost) with talk/avoid/help/rob/fight choices; money, time, health, goods,
  standing, a law deed told to a named Belorgard person, a rumour, a journal line and a slot log. Pacing: about 300 m
  between encounters at rate 1, quiet stretch 150 m and 20 min, 4-kind memory, rate 0-3 (0 = none), never closer than
  60 m / 8 min. Fights with people spawn real bodies (`ValleyCombatEncounters.spawn_battle_fighter`); beasts and
  ghosts are resolved by odds (no beast spawner outside the PC-owned combat file). Fast travel now draws the director's
  kind. Not yet: the live encounter is not saved across a load (it wanders off), region roads, a duel yield rule.
  Species needing 3D bodies most (encounters): wolf, black_dog, barrow_wight, werewolf, draugr.
- **2026-12-22 ~00:05 UTC:** `claude/cloud-y-all` = encounters + places (conflicts only in the one-line lists:
  `valley_life.gd` register_all, CI rows, `registries.json`). Added `looters` and `cultists` kinds (hook-only) so the
  places provider's hooks are staged instead of dropped. `test_wild_director` 35/35 on the merge.
