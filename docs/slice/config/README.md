# Lane c-config: New Journey settings govern the live world

Branch `claude/cloud-c-config` (from `claude/overhaul-integration` @ `3dd7b6eb`; merged integration @ `73719551`,
`187b7e51`, `7006dbe1`, `a83b52c9`, `5b5e526d`, `e5dcbf03` (shipped world caches), `aa8059c2` and, last (fifth
session), @ `0df08346` (only
conflict each time `docs/FORK_DRIFT.md`, regenerated or taken from integration when `fork_drift --check` calls it fresh; the c-config hooks in `main_menu.gd`,
`living_valley.gd`, `rig_actor.gd` and `hamlet_demo.gd` re-checked after each merge, all still in place beside the PC
edits)). Nothing under `game/rig/`, `game/mounts/`, `game/actors/critters/`, `gdx/` or
`chronicle/` is edited. Cloud lead C. Rule from the PC lead: **a knob the menu offers must change what the player
gets, or it is not offered.**

## Sixth session (2026-12-18, in progress)

- Merged integration `abe8c832` (36ddb8bd) and `07954815` (c8b00820): no conflicts; the c-config hooks in `main_menu.gd`
  and `living_valley.gd` are still in place. Toolchain rebuilt for this worktree.
- WIP `e904a04a` (schema `reach_region` + `proof_region` for the 19 rules the region reads; lint R6/W2; the menu offers
  them when the region is on; `test_config_region_reach`): `config_reach check` 0 errors (43 live, 47 chronicle,
  185 pending; 88 offered, 101 with the region on, 19 region-live); config_reach pytest 15/15. Godot gates running.

## The five groups a player sees at once (PC lead, 13:31)

"Valley path" = what a New Journey's player meets in the Living Valley. *chronicle* = the knob changes the Chronicle
the journey grows and the valley adopts (`ValleySession._adopt_wizard_chronicle`: the book, map, people, prices, caravans,
the valley's hamlet names); proved by `test_config_chronicle_reach` (two Chronicles grown 20 years, one per value,
differ). *pending* = no row in the menu.

| group | live in the valley path (two values, two results: test) | chronicle only | pending (no row): what it waits for, who owns it |
|---|---|---|---|
| **biome mix** | none | none | `biomes.target_count`, `biomes.enabled`, `biomes.weights`, `biomes.patch_scale_km`, `biomes.climate_fidelity`, `biomes.edge_blend_m`: honoured by the region plan (`origin/claude/cloud-c-region`, `RegionPlan`), consumed by cloud D's paged world; region is off by default until the PC lead has seen it. Integration `0df08346`
has no `game/world/region/` and no reader of any `biomes.*` knob (checked by grep, fifth session). Today each place's ground biome comes from `ValleyMap`'s fixed slot table (hub `temperate_meadow`, then `mixed_forest`, `pine_upland`, `lakeland`, the `deepwood` sanctuary: the same for every journey and seed), so nothing in reach of this lane can vary the mix. `biomes.overlay_rate`, `biomes.quirk_intensity`, `biomes.dynamic_overlays`, `culture.biome_adaptation`, `weather.biome_specials`: no reader on any branch |
| **climate** | `world.climate` (frozen / cold / temperate / warm / hot: the valley's weather sim under tundra ... jungle, 20 days of frozen -10.1 C mean against 12.9 C temperate and 21.9 C hot; kept through weather refresh, auto, the hamlet's biome and the HUD; ground unchanged): `test_config_live_world` | `world.rainfall` (also honoured by region) | `world.climate_spread`, `world.climate_axis`: one valley has one climate; region honours both (c-region, then cloud D) |
| **density of settlements** | none | `settlement.density`, `settlement.size_distribution`, `settlement.max_tier`, `settlement.growth_rate`, `people.notable_density`, `economy.caravan_density`, `politics.realm_structure` (writes `realm_count` / `minor_realms` / `max_realm_share`) | The valley shows a fixed set of places (hub + 3 outlying hamlets + the barrow, `ValleyMap` slot table), so density cannot change how many places the player walks to. Region plan: `settlement.density` gives 4 outlying hamlets instead of 3; cloud F's settlements and cloud D's paged world consume it. `world.dungeon_density`, `world.size`, `world.size_km`: region (c-region) then cloud D (integration `0df08346` reads none of them in the valley; `world.size` reaches only Chronicle grows of tools, the co-op host and the codex). `start.place` (where the journey starts) exists only on `claude/cloud-f-settlements` as a raw override read when the region is on; it is no schema knob yet, so it has no row and no reach here: when F lands it, it needs a schema entry with `reach` and a proof in the core list. `settlement.walls_threshold`, `firebreak_density`, `rural_spread`, `district_contrast`, `seat_grandeur`, `identity_strength`: no reader in the valley (settlement builders, cloud F) |
| **chaos** | none | `sim.dynamism` (the menu's "How fast the world changes"), `politics.war_frequency`, `politics.war_curve`, `economy.volatility` | `politics.plot_rate`, `politics.succession_crisis_rate`, `politics.revolt_response`, `politics.diplomacy_rate`, `politics.law_harshness`: the Chronicle reads them but 20-25 years were identical (C++ draws, Chronicle owner); `politics.election_volatility` waits for `NotablesV2Sim` in a live scene |
| **start** | `history.start_mode` (watch: Next opens the History page; immerse: the origin page) and `history.epoch_years` (5 against 40 / 100 years of history; the row shows what the journey gets): `test_config_menu_offer`; `start.near_holiday_days` (days before a holiday the journey opens): `test_config_live_world` | none | `player.background_mode`: the origin page always passes a preset background (`valley_opening.gd`), never consulted; `world.seed` row: the Realm page's seed field is what grows the realm (row was a duplicate) |

**Seeds**: `test_config_seed_worlds` (new, core list): seeds 4 and 9 with the same settings grow two different
histories (state hashes 0x489fd3addbba364d against 0x62273cf6b8bf6090) and two different sets of valley hamlets
(Belenwick, Ashebrook, Bramidor, Eliador against Galorwick, Varador, Osildor, Halorias), and raise ground that differs
by more than half a metre at 1041 of 1681 points of the valley (max 4.8 m); the same seed twice gives the same realm
and the same ground. 6/6 checks (fifth session, on the `0df08346` merge).

**Made live this session**: none of the five groups beyond what was already live. What blocks the rest is the valley's
fixed layout (one biome, a fixed set of places), which the region plan replaces (c-region, off by default; cloud D
pages it, cloud F builds its settlements). For the chronicle-only groups (density, chaos) a valley-path proof would show
only that a different Chronicle names the hamlets differently; the player-visible effect they are meant to have
(more places, more turmoil on the map) needs the region plan or a valley notice feed that reports Chronicle events,
which is the PC HUD's.

**Fifth session** (decision): no knob newly made live. The only way to vary the biome mix or the number of places
inside reach would be a shim in `ValleyMap.HAMLET_SLOTS` (outlying hamlets' biomes from `biomes.enabled` /
`biomes.weights`); that table is what c-region's plan and cloud D replace, and a hamlet's biome feeds the field identity
the shipped caches key on, so the shim would be thrown away and would risk the caches. Left to the region plan.

## Hand-over (fifth session)

- **Where it stands (19:40 UTC)**: core list on the `0df08346` merge still running (about 60 of 121 suites done);
  integration moved to `292dada3` (cloud D's 2 km valley, off by default). Next: let the core list finish, merge
  `292dada3`, rebuild the toolchain, rerun data_tools / overhaul / config suites / shipped cache / a core delta, and set
  the paged-world knobs' `reach_waits_on` to what `292dada3` does: `RegionPlanInputs` reads `world.size`,
  `world.climate*`, `world.rainfall`, `world.dungeon_density`, `settlement.density` and `biomes.*`, but
  `ValleyWorld.build` builds the region only with `REALM_REGION=1` (or `opts.region`), which New Journey never sets.

- Branch tip: see `git log origin/claude/cloud-c-config` (this section is written in the commit that closes the
  session; integration `0df08346` merged at `5a786fd9`).
- INBOX 06:12 leftovers, all found done on the branch and rechecked: `politics.law_harshness` is `reach: pending`;
  `ValleySession.active_hamlet_biome()` returns the journey's climate biome before the hamlet's own;
  `test_config_live_quests` 11/11 and `test_config_live_people` 27/27.
- Paged-world knobs (`world.size`, `world.size_km`, `biomes.target_count`, `world.dungeon_density`,
  `world.climate_spread`): integration `0df08346` reads none of them in the valley (no `game/world/region/`,
  `ValleyMap` still has its fixed slots), so they stay `pending`; `reach_waits_on` now names c-region's plan, cloud D
  (paging) and cloud F (settlements).
- Gates: see "Gates (fifth session)" below. Knob table: "The five groups" above and "Knobs" below
  (43 live, 47 chronicle, 185 pending, 88 offered). Shared files edited: "Shared files edited" (unchanged this session:
  the merge left every c-config hook in place). Frames owed: "Frames owed" (unchanged).

## State

Done; gates in "Gates" (proven on `e41d16c5`, integration `e5dcbf03` merged). Everything below is on the branch.

1. **Default-fed stores wired** (one helper, `game/core/journey_knobs.gd`, one call per reader):
   - valley PersonStore (`ValleyDeeds.ensure`) gets the journey's overrides (`ValleyPeople.build(..., overrides)`),
     exactly as the inn's Bubble store does;
   - the valley's M5 director (`ValleyQuestBoard.ensure_density` -> `JourneyKnobs.apply_director`: `configure()`
     plus the two arrival fields);
   - the valley spell caster (`ValleySpellCaster.bind_session` -> `JourneyKnobs.apply_caster`, world-scope magic
     and fire-response knobs only; machine budgets stay the machine's);
   - every RigActor (`RigActor.setup` -> `JourneyKnobs.merge_combat`: the nearest ancestor with a `session` or
     `journey_overrides` meta; an actor set up outside the tree merges when it enters);
   - (third session) the valley's weapon skills (`ValleySession.boot` -> `JourneyKnobs.apply_progression`:
     `player.skill_rate`, `player.perk_pace`) and `magic.schools` on the valley spell caster (`CASTER_KEYS`).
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
     first weather refresh in the Living Valley put the meadow back. (Fourth session) the HUD's bind context
     (`LivingValley._bind_hud_orchestrator`, `"biome_id"`) names the climate's biome too
     (`ValleySession.surface_biome(world.biome_id)`), so the HUD's soundscape, herb patches and biome lines start
     under the climate instead of the meadow until the first weather refresh. The hamlet scene's own ambience biome
     (`hamlet_demo.gd` `_resolve_hamlet_biome_id`) is still the site's: the hamlet is a second settlement off the
     valley path;
   - the hamlet scene's `SiteSource` grows its Chronicle with the journey's rule sets (`create_with`);
   - `history.epoch_years` row: the menu starts it at the 5 years an untouched journey really opens on (it showed
     the schema's 100 while the journey opened on 5); `JourneyKnobs.prologue_years` returns exactly the row's value,
     so 100 chosen by the player now gives 100 (before, 100 under Old Empire equalled the preset baseline, was
     dropped from the overrides and gave 5);
   - `combat.permadeath` is shown as what it does in the valley: "Ironman saves" (one save, no quicksave); its row
     used to promise "death ends the character", which the valley does not do (see Decisions);
   - `content.whimsy` gets a player text that says what it changes in the valley (playful turns in folk's talk), not
     the schema note's flowers and bunting, which nothing in the valley reads.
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
- `history.epoch_years`: honoured whenever set (the player, or a preset: Frontier Colonies 40, Shattered Provinces
  80, Free Cities 120, Dark Age 150). Untouched (The Old Empire and Daggerfall Classic set none), the journey keeps
  the established 5-year prologue, because the default journey must not change and changing the schema default
  changes the Chronicle's KNOB hash. So that the menu never shows a number it does not honour, the menu starts that
  row at 5 (`M6SchemaConfig._menu_default`); the schema default stays 100 and an untouched journey still hands the
  Chronicle no `history.epoch_years` (checked in `test_config_menu_offer`), so no default digest moves. **Open for
  the PC lead**: keep this (an untouched journey shows and gets 5 years), or make 100 the real default (the schema's
  own value; New Journey then costs about 1 s more of Chronicle time and every default-journey digest moves).
- `combat.permadeath` is not merged into actors: the valley has no death screen, so a killed player would be stranded.
  The knob stays live as the ironman save policy (proved in `test_config_live_world`), and the menu now names it for
  that: "Ironman saves" (it promised "death ends the character").
- `camera.default` is not offered: Settings > Camera View owns the view, and its default (over the shoulder) differs
  from this row's (first person), so the row misled. `world.seed` is not offered: the Realm page's seed field grows the
  realm; this row was a dead duplicate.
- `world.climate` maps to a weather biome table in `journey_knobs.gd` (`CLIMATE_WEATHER`); the flora and ground stay
  the meadow's until lane L-BIOMES gives the valley biome palettes.

## Knobs

Counts (`config_reach.py check`): **43 live, 47 chronicle, 185 pending**; 88 rules offered in all; 0 errors, 35
warnings (W1: pending knobs with a reader somewhere, candidates). Before this lane every one of the 275 had a row.

| reach | offered (has a row) | hidden tier (never a row) | total |
|---|---|---|---|
| live (valley path, proof test in the core list) | 43 | 0 | 43 |
| chronicle (two grown Chronicles differ, `test_config_chronicle_reach`) | 45 | 2 (`perf.max_settlements`, `history.snapshot_interval_years`) | 47 |
| pending (no row) | 0 | 12 | 185 (173 + 12) |
| **all** | **88** | 14 | 275 |

The 45 offered chronicle rules include the menu slider `politics.realm_structure` (type macro, never read by the sim;
it writes `politics.realm_count`, `minor_realms` and `max_realm_share`, which the reach test does compare); the
other 44 are each grown twice by the reach test.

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
| history.epoch_years, history.start_mode | basic | years of history (the row shows what the journey gets); the History page first | test_config_menu_offer |
| magic.schools | adv | a journey without heat: the Flame bolt fizzles ("that art does not answer here") | test_config_live_magic |
| player.skill_rate, player.perk_pace | adv | weapon skill ten blows on a live foe earn (180 against 540 at 3.0); perks a skill-25 blade-hand has (1 against 0 at pace 2.0) | test_config_live_world |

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

## Shipped world caches (integration `e5dcbf03`)

The shipped caches (`core/shipped_cache.gd`) hold the default journey's voxel field (identity: seed, the valley
landscape's `biome_id`, the site plan's pads), craft prefabs (`kind|seed`, grown by `VoxelCraft.grow_structure(kind,
seed)` with no context) and the inn's dungeon volume (`DungeonSceneConfig.config_fingerprint`). No c-config knob
reaches any of them: `voxel_terrain_field.gd`, `valley_landscape_builder.gd`, `valley_site_plan.gd` (`compute(landscape,
world_seed)`), `voxel_craft_job.gd` and `dungeon.gd` read no journey override, and the valley's ground biome comes
from `ValleyMap`'s fixed slot table. `world.climate` moves the weather only: `test_config_live_world` now checks that
the valley's ground biome (the field identity's biome) is `temperate_meadow` under default, `frozen` and `hot`, so the
default's shipped field is the right one under any climate (no stale world, nothing to miss). The hamlet scene's
`SiteSource` overrides change the hamlet scene's Chronicle; that scene builds no voxel field, and any craft it grows is
keyed by its own kind and seed. Nothing this branch changes moves the default journey's generated output:
`tools/ci/shipped_cache_check.sh` rebakes byte-identical (see Gates); `CONTENT_VERSION` untouched.

## Gates (fifth session)

On this branch with integration `0df08346` merged (`5a786fd9`, plus the `reach_waits_on` text in `5f62ad36`); Linux
cloud box, Godot 4.8-beta5 through the shared slot limiter, 2026-12-17, other lanes running at the same time.

| gate | result |
|---|---|
| config suites alone (`--only tests/config_live/`) | **8/8** in 634 s: menu_offer 25/25, live_people 27/27, live_quests 11/11, live_magic 9/9, live_combat 11/11, live_world 22/22, chronicle_reach 50/50, seed_worlds 6/6 |
| `data_tools_ci.sh` (includes `config_reach` pytest + `check`) | **57/57**; `config_reach check`: 43 live, 47 chronicle, 185 pending, 88 offered, 0 errors, 35 warnings (W1) |
| `overhaul_checks_ci.sh` | exit 0; pytest 68/68; rig_scale PASS, road_vignettes PASS; gear_clearance / ground_confetti / perf_budget / ui_layout NEEDS_PC (by design) |
| `shipped_cache_check.sh` | **PASS**: 13 files, 5,817,699 bytes rebaked byte-identical (default settings still hit the shipped caches); `CONTENT_VERSION` untouched |
| core list (`run_godot_headless_ci.sh`, profile core) | CORE_RESULT |

## Gates (fourth session)

Measured on commit `5e2639f3` (this branch with integration `a83b52c9` merged, before the `e5dcbf03` / `aa8059c2`
merges and the seed-worlds test made by a second session working this lane at the same time); Linux cloud box, Godot
4.8-beta5, through `gslot`, 2026-12-17. **Not yet rerun on the branch tip**: the tip adds `test_config_seed_worlds`
and two integration merges, so these numbers do not cover them.

| gate | result |
|---|---|
| config suites (`game/tests/config_live/`, 7) | 7/7: menu_offer 25/25, live_people 27/27, live_quests 11/11, live_magic 9/9, live_combat 11/11, live_world 20/20, chronicle_reach 50/50 (46 knobs grown twice, 0 unchanged) |
| `tools/config_reach` pytest + `config_reach.py check` | 10/10; 43 live, 47 chronicle, 185 pending, 88 offered, 0 errors, 35 warnings (W1, candidates) |
| suites that drive the menu's schema config | `test_m6_integrated` PASS (before the merge; after it: see below), `test_journey_continuity` PASS, `test_flagon_door` PASS |
| default-journey digests | not moved: `test_journey_continuity`, `test_first_ten_minutes`, `test_first_ten_minutes_stress`, `test_zero_raw_rng_determinism`, `test_release_readiness` PASS in the core list; `schema.json` without `reach`/`proof`/`reach_waits_on` equals integration's key for key and in order (no default changed, so the Chronicle's KNOB hash is the same); nothing under `gdx/` or `chronicle/` touched |
| core list (`run_godot_headless_ci.sh`, profile core) | **120/121** in 4041 s. One failure: `test_hamlet_resident_lod` `[ratio] every resident's tick = 17.7 player ticks (max 16)`, a timing ratio under load (three Godot slots busy); rerun alone: PASS (15.3, 1/1). It passed on the baseline (`11bc98df`, 9/9). Not a c-config change (the lane does not touch the hamlet's resident ticking) |
| `data_tools_ci.sh` | **57/57** (baseline 55/55; +2 are this lane's config_reach gates) |
| `overhaul_checks_ci.sh` | exit 0; pytest 67/67; rig_scale PASS, road_vignettes PASS, ui_layout static clean; gear_clearance / ground_confetti / perf_budget NEEDS_PC (by design, as on the baseline) |

## Shared files edited (for the PC lead's merge)

| file | function | lines (this branch) | change |
|---|---|---|---|
| `game/scenes/menu/main_menu.gd` | consts | 38 | `const JourneyKnobsT := preload("res://core/journey_knobs.gd")` |
| `game/scenes/menu/main_menu.gd` | `prepare_spawn_picker` | 848, 850 | `or JourneyKnobsT.watch_world_stale(...)`; `start_watch_world(JourneyKnobsT.prologue_years(schema_config))` |
| `game/scenes/menu/main_menu.gd` | `launch_new_world` | 870, 872 | same two |
| `game/scenes/menu/main_menu.gd` | `_build_new_game_view` (Next button) | 1900 | `set_wizard_step(STEP_HISTORY if JourneyKnobsT.watches_history(...) and ... else STEP_ORIGIN)` |
| `game/scenes/menu/main_menu.gd` | `_rebuild_advanced_body` | 2412, 2415 | stale check in `needs_boot`; `start_watch_world(prologue_years)` |
| `game/scenes/valley/living_valley.gd` | `_ready` | 490 | `preload("res://core/journey_knobs.gd").apply_player_prefs(prefs_store, local_slot, safe_world_ov)` |
| `game/scenes/valley/living_valley.gd` | `_bind_hud_orchestrator` (ctx `"biome_id"`) | 1235 | `String(world.biome_id)` -> `session.surface_biome(String(world.biome_id))` (unchanged when the journey sets no climate) |
| `game/actors/player/rig_actor.gd` (not `game/rig/`; CRLF kept) | consts; `setup` | 29, 176 | preload; `_JourneyKnobs.merge_combat(self)` after `config = ...` |
| `game/scenes/hamlet/hamlet_demo.gd` | member vars | 66 | `var hamlet_overrides: Dictionary = {}` |
| `game/scenes/hamlet/hamlet_demo.gd` | `apply_session_config` | 416, 417 | keep `cfg["overrides"]` in `hamlet_overrides` |
| `game/scenes/hamlet/hamlet_demo.gd` | `load_history` (SiteSource cfg) | 584 | `sets = preload("res://core/journey_knobs.gd").chronicle_sets(hamlet_overrides),` |

Against integration `e5dcbf03` these four PC-owned files differ by 17 insertions and 8 deletions in all (`git diff
origin/claude/overhaul-integration --stat`). Line numbers are on this branch after the `e5dcbf03` merge. Lane-owned edits (not on the PC lanes' list):
`valley_deeds.gd` (`ensure`), `valley_quest_board.gd` (`ensure_density`), `valley_spell_caster.gd` (`bind_session`),
`valley_session.gd` (`boot`: `apply_climate` at 493 and `apply_progression` at 506; new `surface_biome`;
`active_hamlet_biome` and `sync_weather_to_world`: the journey's climate), `site_source.gd` (`from_chronicle`: `create_with` when sets are
given), `schema_config.gd` (`is_offered`, `offered_keys`, `build_ui` and `apply_ui_filter` counts, `_menu_default`
for the history row, the `combat.permadeath` label and doc, a `content.whimsy` doc), `test_m6_integrated.gd`
(widget count = offered count), `data/config/schema.json` (only `reach`, `proof`, `reach_waits_on` added: with those
three stripped it equals integration's `e5dcbf03` schema key for key and in order), `tools/ci/data_tools_ci.sh` and
`run_godot_headless_ci.ps1` (the new gates).

## For c-packs

- Schema format: every knob gains `reach` (required by `config_reach`), live knobs `proof` (list of `res://` tests),
  pending knobs optionally `reach_waits_on` (text). No existing field changed; `gen_knob_ids.py --check` is unchanged
  (the fingerprint covers key/type/scope/validation only) and the C++ ignores the new fields.
- A pack that adds knobs must give them `reach`; a layered resolver should carry the three fields through. A knob a pack
  registers at run time through `register_dynamic_knob` is offered.

## Frames owed (PC lead to eyeball)

- Title > New Journey > Advanced (the button under the realm page) > tab "World Rules" > filter "Every rule (88)":
  88 rows, and none for World size, World size km, Biome target count, Dungeon density, Climate spread, Law
  harshness, Seed or Camera default; the count under the list reads "88 of 88 shown". "Years of history before you"
  reads 5 with The Old Empire, 150 after picking Dark Age; "Ironman saves" stands where "Death is final" stood. Then "Common rules": every row
  there is one the valley reads (Climate, Difficulty, Combat style, Gore, History years / start, Fire response,
  Quest density ...).
- Valley at dusk on day one, New Journey with `world.climate = frozen`, then `hot` (Advanced > World Rules >
  Climate), standing on the green: the weather (snow, rain, haze) under the meadow's flora, and still so after
  saving and continuing, and after a trip into the dungeon and back; temperate looks as before.
- New Journey with `history.start_mode = watch`: Next on the realm page opens the History page.

## What remains

- (Done in the fourth session: the HUD's bind context names the climate's biome; see State 2.)
- `combat.permadeath` as a death (needs a death / defeat screen in the valley: PC combat lane).
- The 16 inert Chronicle knobs need C++ draws; the bound-not-drawn set (`monsters.pressure`, `magic.prevalence`, ...)
  needs Chronicle systems that draw on them.
- Inn-only `time.rest_compression` works in the inn but has no valley reader or core-list proof; pending.
  (`magic.schools` is now live in the valley.)
- Pending with a GDScript reader that a later pass could wire: `magic.npc_casters`, `player.morphology`,
  `crafting.complexity` (the M9 systems `ValleySession.boot` already configures with the journey's overrides, but no
  valley scene shows them to the player yet), `player.companion_cap`, `player.property_upkeep` (progression systems
  with no journey hook). Each needs a valley-path proof before it is offered.
- `NotablesV2Sim` could be configured from the journey (`politics.election_volatility`, `systems.plots`, ...) once a
  live scene runs it.
