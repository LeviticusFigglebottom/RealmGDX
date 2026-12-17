# Lane c-config: New Journey settings govern the live world

Branch `claude/cloud-c-config` (from `claude/overhaul-integration` @ `3dd7b6eb`; merged `origin/claude/overhaul-integration` @ `73719551` (only conflict docs/FORK_DRIFT.md, regenerated) and @ `187b7e51` (no conflicts; main_menu.gd and living_valley.gd auto-merged with the PC edits and the c-config hooks both kept; FORK_DRIFT regenerated, unchanged) and @ `7006dbe1` (only conflict docs/FORK_DRIFT.md, regenerated; the c-config hooks in main_menu.gd, living_valley.gd, rig_actor.gd and hamlet_demo.gd re-checked, all still in place beside the PC edits)). Nothing under `game/rig/`, `game/mounts/` or `game/actors/critters/` is edited. Cloud lead C. Rule from the PC
lead: **a knob the menu offers must change what the player gets, or it is not offered.**

## State

Work in progress; see "Gates" for what has run. Everything below is on the branch.

1. **Default-fed stores wired** (one helper, `game/core/journey_knobs.gd`, one call per reader):
   - valley PersonStore (`ValleyDeeds.ensure`) gets the journey's overrides (`ValleyPeople.build(..., overrides)`),
     exactly as the inn's Bubble store does;
   - the valley's M5 director (`ValleyQuestBoard.ensure_density` -> `JourneyKnobs.apply_director`: `configure()`
     plus the two arrival fields);
   - the valley spell caster (`ValleySpellCaster.bind_session` -> `JourneyKnobs.apply_caster`, world-scope magic
     and fire-response knobs only; machine budgets stay the machine's);
   - every RigActor (`RigActor.setup` -> `JourneyKnobs.merge_combat`: the nearest ancestor with a `session` or
     `journey_overrides` meta; an actor set up outside the tree merges when it enters).
2. **Misleading knobs fixed**:
   - `history.epoch_years`: the menu's Watch Mode Chronicle (the one the journey adopts) is grown for the rules'
     years (`JourneyKnobs.prologue_years`) instead of a fixed 5;
   - `history.start_mode = watch`: New Journey's Next goes to the History page before the origin page;
   - the journey's Chronicle is grown again when a rule changed after the History page grew it (it was silently
     stale: the session got the new rules, the world was grown from the old ones);
   - `combat.difficulty` (and hit stop, directional assist, defeat outcomes) reach every actor in the valley;
   - `combat.style` and `content.gore` chosen in New Journey become the slot's prefs (`apply_player_prefs`, one line
     in `LivingValley._ready`);
   - `world.climate` puts the valley's WeatherClimateSim under a climate's biome (`frozen` tundra, `cold` taiga,
     `temperate` the meadow, `warm` river delta, `hot` jungle) in `ValleySession.boot`, and keeps it there:
     `ValleySession.active_hamlet_biome()` returns the climate's biome when the journey set one (so the starting kit,
     the market's biome, caravan parties and the weather after a load or on "auto" all follow it), and
     `sync_weather_to_world` puts any surface biome handed in (the Living Valley hands in the valley world's own,
     the meadow, on every weather refresh) under the climate; underground (`underdeep`) keeps its own. Before, the
     first weather refresh in the Living Valley put the meadow back. The hamlet scene's own ambience biome
     (`hamlet_demo.gd` `_resolve_hamlet_biome_id`) is still the site's: the hamlet is a second settlement off the
     valley path;
   - the hamlet scene's `SiteSource` grows its Chronicle with the journey's rule sets (`create_with`).
3. **Hidden until the paged world lands**: `world.size`, `world.size_km`, `biomes.target_count`,
   `world.dungeon_density` (and `world.climate_spread`): `reach: pending`, `reach_waits_on` names lane c-region.
4. **Schema `reach` per knob + lint**: `tools/config_reach/config_reach.py check` (pytest in
   `tools/config_reach/tests`, both wired into `tools/ci/data_tools_ci.sh`). The menu offers a rule only when
   `M6SchemaConfig.is_offered` (reach `live`/`chronicle`, tier not hidden); `test_config_menu_offer` checks the menu
   obeys it.
5. **Proof tests** (`game/tests/config_live/`, all in the core list of `tools/ci/run_godot_headless_ci.ps1`): each
   live knob is set alone against a journey without it, on the valley path, and the two must differ in something the
   player meets. `test_config_chronicle_reach` grows two Chronicles per `chronicle` knob (20 years) and requires
   them to differ in settlements, realms, notables, caravans, provinces, date or events; it demoted 16 knobs the C++
   reads but whose effect never showed (see "Audit claims").

## Decisions (made inside the lane)

- The schema flag is `reach` (live / chronicle / pending), not `live`: `live` already exists in the schema with a
  different meaning (may change during play, SIM_CONTRACT §13.1) and the C++ reads the schema.
- `chronicle` knobs stay offered: the player reads the Chronicle (book, map, people, prices), and the reach test
  proves each one changes it. Knobs whose two worlds were identical after 25 years are `pending`.
- A live knob needs a proof test in the core list; a pending knob may not claim one (lint R2/R5).
- Hidden-tier knobs are never offered (the schema's own tier doc says "not shown"); before, "Every rule" showed them.
- Rules registered at run time (`register_dynamic_knob`) are offered: they come from the system that reads them.
- A pending rule keeps its value and still travels with a journey (presets, imported configs); it just has no row.
- `history.epoch_years`: honoured when the realm's rules set it (the player, or a preset: Frontier Colonies 40,
  Shattered Provinces 80, Free Cities 120, Dark Age 150). Left at the schema default (100, The Old Empire), the
  journey keeps the established 5-year prologue, because the default journey must not change and changing the schema
  default changes the Chronicle's KNOB hash. **For the PC lead**: either accept that the untouched Old Empire shows
  100 and opens on 5, or approve a default-behaviour change (honour 100 always; New Journey then costs about 1 s more
  of Chronicle time and every default-journey digest moves).
- `combat.permadeath` is not merged into actors: the valley has no death screen, so a killed player would be stranded.
  The knob stays live as the ironman save policy (proved in `test_config_live_world`).
- `camera.default` is not offered: Settings > Camera View owns the view, and its default (over the shoulder) differs
  from this row's (first person), so the row misled. `world.seed` is not offered: the Realm page's seed field grows the
  realm; this row was a dead duplicate.
- `world.climate` maps to a weather biome table in `journey_knobs.gd` (`CLIMATE_WEATHER`); the flora and ground stay
  the meadow's until lane L-BIOMES gives the valley biome palettes.

## Knobs

Counts (`config_reach.py check`): **40 live, 47 chronicle (offered), 188 pending (not offered)**; 85 rules offered in
all (hidden tier excluded); 0 errors, 38 warnings (W1: pending knobs with a reader somewhere, candidates).
Before this lane every one of the 275 had a row.

### Made live (proof test)

| knob | tier | what the player gets | proof |
|---|---|---|---|
| people.rumor_speed, people.deceit_rate, people.opinion_volatility, people.schedule_jitter | adv | two days after a witnessed theft: who knows, how the tale grew, opinions, where folk are | test_config_live_people |
| dialogue.verbosity, dialogue.variety, dialogue.quirk_tics, dialogue.deed_talk, dialogue.persuasion_difficulty, content.whimsy | basic/adv | the same conversations with four residents read differently | test_config_live_people |
| dialogue.bark_rate | adv | barks heard in five minutes among residents | test_config_live_people |
| player.crime_witnesses | adv | who saw the same theft | test_config_live_people |
| quests.density, quests.director_strength, content.dark_events, quests.moot_enabled, quests.clock_speed, quests.twist_rate, quests.complication_rate, quests.opening_hook, quests.arrival_director_days | basic/adv | the work posted over 14 days | test_config_live_quests |
| magic.cost_scale, magic.will_regen, magic.backlash, magic.cast_variance | adv | Will per bolt, Will regained, lash-backs, where bolts fly | test_config_live_magic |
| sim.fire_response, sim.fire_response_delay_s | basic/adv | the cottage's fire response and its delay | test_config_live_magic |
| combat.difficulty, combat.hit_stop, combat.directional_assist, combat.defeat_outcomes | basic/adv | wound size, hit freeze, assisted parries, defeat outcomes | test_config_live_combat |
| combat.style, content.gore | basic | the slot's input style and gore pref | test_config_live_combat |
| world.climate | basic | the valley's weather climate (colder / warmer days), kept through every weather refresh, on "auto" and in the hamlet biome the kit and market read; underground keeps its own | test_config_live_world |
| history.epoch_years, history.start_mode | basic | years of history; the History page first | test_config_menu_offer |

Already live before, now proved and kept offered: `time.day_length_min`, `start.near_holiday_days`, `player.needs`,
`combat.permadeath` (ironman saves) in `test_config_live_world`.

### Hidden (pending), with what they wait for

- Paged world (lane c-region): `world.size`, `world.size_km`, `biomes.target_count`, `world.dungeon_density`;
  `world.climate_spread` (one valley has one climate).
- Read by the Chronicle, no effect in 25 years (reach test): `politics.law_harshness` (also handed to valley talk,
  no difference there), `world.wilderness_share`, `politics.plot_rate`,
  `politics.diplomacy_rate`, `politics.revolt_response`, `politics.succession_crisis_rate`,
  `politics.colony_founding`, `time.days_per_season`, `combat.autoresolve_variance`, `monsters.fauna_density`,
  `perf.notable_budget`, `rng.salt.mon`/`cnt`/`trv`/`mag`/`crf`/`plr`.
- Dead rows: `world.seed`, `camera.default`, `player.background_mode`, `content.dark_places` (see Decisions).
- Every knob the audit listed UNREAD, bound-not-drawn or headless-M9 (`tools/config_reach/config_reach.py report`
  prints the full table; warnings W1 list the pending knobs that do have a reader somewhere, as candidates).

## Audit claims found wrong (B1_AUDIT_KNOBS.md)

- `politics.election_volatility`, `systems.plots`, `systems.succession_crises` "LIVE-inn(store)": wrong.
  `NotablesV2Sim.configure` is never called with the journey's overrides outside tests; nothing live reads them.
- `politics.plot_rate`, `politics.succession_crisis_rate` "LIVE-inn(store)": same (`notables_v2_sim.gd`); the
  Chronicle binds them, but 25 years of history are identical either way.
- `world.seed` "LIVE (as the session seed)": the seed field is; the `world.seed` rule row never was.
- `content.dark_places` in the valley: `opening.gd:177` / `opening_director.gd:77` only record a gate flag; nothing
  hides a dark place.
- `player.background_mode`: on the New Journey path the origin page always passes a preset background, so the knob
  is never consulted (`valley_opening.gd:82`).
- Chronicle-sim (61 in the audit): 16 of the knobs the C++ reads did not change a 25-year history (list above);
  `settlement.size_distribution`, `settlement.max_tier`, `politics.succession_laws`, `sim.fire_lethality` only show
  with another value or more years than the first try (the test tries every edge).
- `politics.law_harshness`: in valley talk `DialogueContext` hands it to the grammar, but the same conversations
  read the same at 2.0 and 1.0 (test_config_live_people); in the Chronicle, two worlds grown 20 years apart in it
  (0.0 / 2.0 against 1.0) were the same in test_config_chronicle_reach, though `POL_Justice` lists it. Now
  `reach: pending` (not offered), waiting for a Chronicle system or valley talk that draws on it.
- `camera.default` "LIVE-inn / client-pref": the Settings pref is live; the New Journey row's default contradicts it.

## Proof checks that failed, and why (all fixed in the tests: each knob does act)

- `quests.complication_rate` (test_config_live_quests): the rate sets how soon a quest's complication breaks out
  (`M5BeatEngine._trigger_complication_if_ready`, chance 0.55 x rate per day past the midpoint); every quest always
  carries its three possible complications, and the proof only counted them. It now reads the complication that
  broke out and the tick it did (2.0 against 1.0: earlier outbreaks).
- `quests.moot_enabled` (same test): a moot (someone else settles the trouble) can only happen when a deadline runs
  out, at a 55 % draw; in the first 14 days the one expired deadline drew "failed" either way. Watched over 40 days,
  and the proof reads who settled each quest.
- `people.deceit_rate` (test_config_live_people): a teller embroiders only when deceitful (pole >= 30) and the first
  to tell. The proof's theft was seen by everyone in Belorgard (no one had anything to tell); with fixed sight rules
  the first tellers were the victim and honest witnesses, and the town's only active liar (the other three are
  outlaws, who keep out of the town's gossip) never told first. The proof now adds a second theft, unseen, from
  Belorgard's most deceitful active resident and reads how far that tale has grown three days on (distortion 69-81
  at 1.0, 6-18 at 0.0).
- `magic.cast_variance` (test_config_live_magic): the proof tried 3.0, outside the knob's range [0, 2], so the journey
  boot refused it. Now 2.0.

## Gates

GATES_PLACEHOLDER

## Shared files edited (for the PC lead's merge)

| file | function | lines (this branch) | change |
|---|---|---|---|
| `game/scenes/menu/main_menu.gd` | consts | 38 | `const JourneyKnobsT := preload("res://core/journey_knobs.gd")` |
| `game/scenes/menu/main_menu.gd` | `prepare_spawn_picker` | 848, 850 | `or JourneyKnobsT.watch_world_stale(...)`; `start_watch_world(JourneyKnobsT.prologue_years(schema_config))` |
| `game/scenes/menu/main_menu.gd` | `launch_new_world` | 870, 872 | same two |
| `game/scenes/menu/main_menu.gd` | `_build_new_game_view` (Next button) | 1900 | `set_wizard_step(STEP_HISTORY if JourneyKnobsT.watches_history(...) and ... else STEP_ORIGIN)` |
| `game/scenes/menu/main_menu.gd` | `_rebuild_advanced_body` | 2412, 2415 | stale check in `needs_boot`; `start_watch_world(prologue_years)` |
| `game/scenes/valley/living_valley.gd` | `_ready` | 490 | `preload("res://core/journey_knobs.gd").apply_player_prefs(prefs_store, local_slot, safe_world_ov)` |
| `game/actors/player/rig_actor.gd` (not `game/rig/`; CRLF kept) | consts; `setup` | 29, 176 | preload; `_JourneyKnobs.merge_combat(self)` after `config = ...` |

Line numbers are on this branch after the `7006dbe1` merge. Lane-owned edits (not on the PC lanes' list):
`valley_deeds.gd` (`ensure`), `valley_quest_board.gd` (`ensure_density`), `valley_spell_caster.gd` (`bind_session`),
`valley_session.gd` (`boot`: `apply_climate`; `active_hamlet_biome` and `sync_weather_to_world`: the journey's
climate),
`hamlet_demo.gd` (`hamlet_overrides`, `apply_session_config`, the SiteSource cfg), `site_source.gd`
(`from_chronicle`: `create_with` when sets are given), `schema_config.gd` (`is_offered`, `offered_keys`, `build_ui`
and `apply_ui_filter` counts), `test_m6_integrated.gd` (widget count = offered count).

## For c-packs

- Schema format: every knob gains `reach` (required by `config_reach`), live knobs `proof` (list of `res://` tests),
  pending knobs optionally `reach_waits_on` (text). No existing field changed; `gen_knob_ids.py --check` is unchanged
  (the fingerprint covers key/type/scope/validation only) and the C++ ignores the new fields.
- A pack that adds knobs must give them `reach`; a layered resolver should carry the three fields through. A knob a pack
  registers at run time through `register_dynamic_knob` is offered.

## Frames owed (PC lead to eyeball)

- Title > New Journey > Advanced (the button under the realm page) > tab "World Rules" > filter "Every rule (85)":
  85 rows, and none for World size, World size km, Biome target count, Dungeon density, Climate spread, Law
  harshness, Seed or Camera default; the count under the list reads "85 of 85 shown". Then "Common rules": every row
  there is one the valley reads (Climate, Difficulty, Combat style, Gore, History years / start, Fire response,
  Quest density ...).
- Valley at dusk on day one, New Journey with `world.climate = frozen`, then `hot` (Advanced > World Rules >
  Climate), standing on the green: the weather (snow, rain, haze) under the meadow's flora, and still so after
  saving and continuing, and after a trip into the dungeon and back; temperate looks as before.
- New Journey with `history.start_mode = watch`: Next on the realm page opens the History page.

## What remains

- `living_valley.gd` `_world_context` hands the HUD and needs the valley world's own `biome_id` (the meadow), not
  `session.active_hamlet_biome()`; with `world.climate` set, the weather is the climate's but that context's biome
  name is the meadow's. A one-word change in a PC-owned file (prefer `session.active_hamlet_biome()` when not in the
  dungeon); left to the PC lead.

- `combat.permadeath` as a death (needs a death / defeat screen in the valley: PC combat lane).
- The 16 inert Chronicle knobs need C++ draws; the bound-not-drawn set (`monsters.pressure`, `magic.prevalence`, ...)
  needs Chronicle systems that draw on them.
- Inn-only knobs (`time.rest_compression`, `magic.schools`) work in the inn but have no core-list proof; pending.
- `NotablesV2Sim` could be configured from the journey (`politics.election_volatility`, `systems.plots`, ...) once a
  live scene runs it.
