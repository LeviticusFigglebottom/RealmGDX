# WS5: deeds, crime and quests in the valley (the M4 proof)

Lane `ws5-deeds`, branch `claude/cloud-ws5-deeds` (from `claude/overhaul-integration` + `claude/cloud-toolchain`).
Plan: `VERTICAL_SLICE_PLAN.md` R16 to R19, WS5. Source docs: `GAME_PLAN.md` M2, M4 (proof at :762) and M5,
`OPENING.md` (the next-day consequence), `STYLE_RULES.md` §8 (fire damage), `UI_STYLE.md`.

## What was built

A player in the valley can now do the M4 deeds with no dev shortcut and no console, and the valley answers.

| Player act (live UI) | Deed in Belorgard's people (PersonStore) | Chronicle deed (no time skip) |
|---|---|---|
| Interact key at the tithe granary: **Set the thatch alight** | Arson against Old Wendel (who keeps the tithe barn), witnesses by sight line | `DEED_BURN_BUILDING` (prices, a shortage Situation, `granary_burned`) |
| Interact key at the granary: **Give your grain to the granary** (grain bought at a stall) | Gift | `DEED_DELIVER_GOODS` (stock, prices, the shortage's predicate) |
| Interact key at a working market stall: **Lift something while the keeper looks away** | Theft from the stall-keeper, coin to the player | none (a town matter) |
| A crag bandit falls (combat hook) | Kill of an outlaw (no crime); the captain's death is told to Captain Torwald | the captain: `DEED_KILL_BANDIT_CAPTAIN` (`bandits_cleared`) |
| A MatterDeeds record (WS6's spell fire) through `ValleyDeedsPresenter.on_matter_deed` | Arson / Vandalism / Extinguish ..., fire at the granary is the granary deed | as above for the granary |
| Interact key at the notice board: **Take on: ...** | | the canonical `accept_quest` command (`accept_quest_via_bus`), or the M5 director's accept |

Then, as the Chronicle's days pass: witnesses shout (crime barks), rumours spread at the Flagon and in the nightly
mingling with named sources, one guard of the watch takes the warrant and the arrest card opens when the player meets
them (pay, go quietly, resist), townsfolk who were not there bring the deed up second-hand ("they're saying at the
inn the fire at the tithe granary was your doing"), the price board moves, Belorgard's map marker changes, and the
granary's voxels take the STYLE_RULES §8 damage pass (burnt, then scorched after the relief grain).

Quests: the notice board lists the Chronicle's Situations (QuestDirector) and the M5 beat quests
(SituationDensityDirector + M5BeatEngine, now stepped on the Chronicle's days from `ValleySession.sync_all`), each with
its clock in words ("3 days left; it is coming to the boil"). Taking one writes it into the journal (PlayerQuestLog,
the journal screen's source) and pins it on the player's map. A quest that closes by its predicate or goes moot posts a
dated proclamation in the giver's words on the board ("Let it be known in Uliias: "Have You Seen Leofric of
Halilbrook?" is answered, and by other hands than yours. Leofric of Halilbrook walked in at supper like nothing had
happened."), a toast, and a map pin.

### New files
- `game/people/data/valley_cast.json`: Belorgard's 15 residents (keys = `data/ai/belorgard_residents.json` keys) and the
  three crag outlaws, their bonds and one past event.
- `game/people/valley_people.gd` (`ValleyPeople`): builds the PersonStore on the Chronicle's tick; CrimeWitness observer
  rows from the drawn residents (scene) or from the schedule table (headless); the stall-keeper lookup.
- `game/scenes/valley/valley_deeds.gd` (`ValleyDeeds`): the port of `inn_bubble.gd _deed`. `record()`, `burn_granary()`,
  `deliver_grain()`, `steal_from_stall()`, `bandit_slain()`, `opener()` (what a resident says), `second_hand_holders()`,
  `arrest_goal()`, `arrest_choice()`, `granary_voxels()`, `advance_days()` / `advance_to_hour()` / `advance_minutes()`.
- `game/scenes/valley/valley_quest_board.gd` (`ValleyQuestBoard`): `notices()`, `accept()`, `accept_from_hook()`,
  `journal()`, `proclamations`, `clock_text()`, the M5 director wiring (`on_sync`).
- `game/scenes/valley/valley_deeds_presenter.gd` (`ValleyDeedsPresenter`): the scene glue (interaction cards, combat
  hook, `on_matter_deed`, crime barks to toasts, the arrest card, proclamation toasts).
- `game/world/structures/fire_damage_pass.gd` (`FireDamagePass`): STYLE_RULES §8 scorched / burnt as a pass over a
  finished building's VoxelVolume, by material (frame kept as char, infill and thatch gone, ash floor).
- Tests: `game/scenes/valley/tests/test_m4_proof.gd`, `test_valley_crime_chain.gd`, `test_valley_quest_board.gd`,
  `test_valley_deeds_live.gd`.

## Decisions (one line each)
- The valley's people are a PersonStore (the inn's model), not the Chronicle's notables: dialogue, rumours, the watch and CrimeWitness all run on it; the Chronicle carries prices, map, buildings and Situations.
- The store starts on the Chronicle's tick. `ValleySession.sync_all` brings it up to date, and so do `ValleyDeeds.bind_clock(clock)` (ws4's `chronicle_advanced` / `day_rolled`) and the presenter's own poll of the Chronicle tick. A jump back (a load) rebuilds the store from that day; a jump of more than 10 days skips the older days.
- The bandit captain is `bandit_cleaver` ("Ironhand Cleaver", Gorm Ironhand in the cast): his death is the M4 deed; the other two crag bandits are plain Kill deeds.
- Outlaws are no crime victims (`PeopleSim`): nobody reports a blow against one and the watch does not act; they keep no town schedule.
- With three guards in town, one guard takes the warrant for a crime and a fine or an arrest closes it for the whole watch (the inn's single guard behaves as before).
- A deed with no witness that the player reports (the captain's death, told to Torwald) stops being a secret.
- Arson at the granary is against Old Wendel (the tithe barn's keeper) so the town has a victim to grieve with; the relief grain is a Gift to him.
- Grain relief needs grain in the pack (bought at a stall card); coin and grain move by direct pack edit plus a journaled `add_journal` line, because no CommandOps op says "give to the granary" or "lift from a stall" yet.
- A Chronicle deed applies at its next tick, so the deed path runs the Chronicle one minute on (no day skip, unlike the dev `action_perform_deed`).
- The board shows Chronicle and M5 quests together, local ones first, then by days left; Chronicle ones accept through `accept_quest_via_bus`, M5 ones through `SituationDensityDirector.accept_quest` and are also written to the journal.
- Proclamations use the quest's own giver lines (`giver_moot`, `giver_thanks`), not QuestDirector's cause summary, which can read like a developer note ("without player intervention").
- The granary's voxel condition is proved on the same `M4StructureBuilder` granary the town crafts (`VoxelCraft.grow_structure("granary", 13)`) with the damage pass; swapping it into the live town mesh is left to the world owner (below).
- The arrest card opens when the player comes within 3 m of the wanted guard; residents do not walk up to the player yet.
- ws4's clock is **merged** (`origin/claude/cloud-ws4-clock` at `cb00bf5`, after the lead said it had landed). The only conflict was `docs/FORK_DRIFT.md`, which was regenerated. The M4 proof also runs on the live clock: `test_m4_proof_live_clock` carries two days with the sky clock's own frames. `LivingValley._ready` binds the clock with `session.deeds.bind_clock(living_clock)`.
- The deed path turns on ws4's `QuestDirector.skip_settled_closed` for its two syncs and restores it afterwards. Quests closed on earlier syncs are not rebuilt, and transitions out of active are still seen. `test_valley_quest_board` checks that 937 settled quests keep their state and that the flag comes back off; the whole relief deed takes about 400 ms.

## Edits to shared files (for the PC lead's merge)
- `game/scenes/valley/living_valley.gd`
  - new `var deeds_presenter: ValleyDeedsPresenter` and `func _deeds_presenter()` (builds the presenter as a child on first use).
  - `_process`: `_deeds_presenter().tick(dt)` when not in the dungeon (barks, the watch, proclamations).
  - `action_context_interact`: one line before the tavern / smithy / "buy grain" fallback: `if not _in_dungeon and _deeds_presenter().try_interact(pos): return`.
  - `_on_combat_hit`: first line `_deeds_presenter().on_combat_hit(hit_info)` (bandit kills become deeds).
  - `_ready`: `session.deeds.bind_clock(living_clock)` right after ws4's `_ValleyClockHooks.mount(self)`.
- `game/scenes/valley/valley_session.gd`
  - new `var deeds: ValleyDeeds` and `var quest_board: ValleyQuestBoard`, created in `boot()`.
  - `sync_all()`: after `QuestDirector.sync`, `quest_board.on_sync(q_sync)` (proclamations, M5 director days) and `deeds.sync()` (the people to the Chronicle tick).
- `game/people/people_sim.gd`: outlaws out of `_npc_active`; `_is_crime_event(ev, s)` false for an outlaw victim; `_warrant_holder` / `_close_warrant` (one warrant per crime). This file has a copy in `spikes/hamlet`, so `docs/FORK_DRIFT.md` was refreshed.
- `tools/ci/run_godot_headless_ci.ps1`: core list gains `test_m4_proof`, `test_valley_crime_chain`, `test_valley_quest_board`, `test_valley_deeds_live`, `test_m4_proof_live_clock`, and the people gates `test_crime_chain`, `test_next_day`, `test_opening`.
- Not edited: `world_hud_orchestrator.gd` (the cards go through its existing `open_interaction_card`), `crime_witness.gd`, `deed_judge.gd` (used as they are).

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain .so)
Each test: `godot --headless --path game --script <res path>`.

| Gate | Result |
|---|---|
| `res://scenes/valley/tests/test_m4_proof.gd`: price, second-hand line with a named source, map marker, granary voxels all differ from a same-seed control; two deeds (granary + captain) and the relief run; determinism | PASS 21/21 |
| `res://scenes/valley/tests/test_valley_crime_chain.gd`: crime, witness, rumour, guard, fine; outlaw kill brings no arrest; determinism | PASS 28/28 |
| `res://scenes/valley/tests/test_valley_quest_board.gd`: board with clocks, accept via `accept_quest_via_bus` into the journal, predicate resolution, moot with a dated proclamation and a pin, M5 director | PASS 24/24 (after the ws4 merge; 23/23 before) |
| `res://scenes/valley/tests/test_valley_deeds_live.gd`: the real LivingValley, the interact key at the granary and the board, the combat hook, a MatterDeeds record; 0 errors, 0 orphans | PASS 16/16 |
| `res://scenes/valley/tests/test_m4_proof_live_clock.gd` (after the ws4 merge): two days on the sky clock's frames; price, second-hand line, map, voxels differ from control | PASS 6/6 |
| ws4's `res://tests/world/test_living_clock.gd` / `test_living_clock_valley.gd` on the merged branch | PASS 21/21, 11/11 |
| `res://people/tests/test_crime_chain.gd` | PASS 50/50 |
| `res://dialogue/tests/test_next_day.gd` | PASS 9/9 |
| `res://people/tests/test_opening.gd` | PASS 55/55 |
| `bash tools/ci/data_tools_ci.sh` | PASS 55/55 |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0; `road_vignettes` FAIL (5/6 roads, 166 m bare) is pre-existing and not touched by this lane; 4 checks NEED_PC |
| `python -I -B tools/input_lint/input_lint.py --strict-raw` | 0 raw-key matches |
| `python -I -B tools/determinism_lint/raw_rng_lint.py check` | 0 errors |
| `bash tools/ci/run_godot_headless_ci.sh` (core list) | see "Core list" below |

### Core list
`bash tools/ci/run_godot_headless_ci.sh -q` on this branch: every one of the 30 entries (5 Python checks + 25 Godot
suites) logged PASS: input_lint, raw_rng_lint, mouse_capture_lint, shortcut_clash_lint, verify_release_readiness,
lint_player_singleton, test_step0_core 508/508, test_commands 21/21, test_zero_raw_rng_determinism 12/12,
test_world_grammar, test_day_clock, test_config_validator_and_calendar_hud, test_audio_bank, test_audio_pack_146,
test_world_audio_bridge 83/83, test_ui_skin, test_ui_safe_zone, test_hub_window_rule 32/32, test_phase_r0_ui_triage 8/8,
test_release_readiness 24/24, test_freed_arrow_regression, test_resident_schedules, test_combat_brains, and the seven
WS5 / people suites above.
Caveat: the runner's own summary line never printed. The runner died after `test_release_readiness` had printed
`RELEASE_SMOKE_SUMMARY: passed=24 failed=0`, and a solo rerun of that suite was SIGKILLed (exit 137) after 439 s.
The machine has 15 GB, no swap, and up to 31 Godot processes from other lanes, so this looks like the OOM killer and
not this lane. Rerun `--only test_release_readiness` on a quiet machine to confirm.

## Frames owed (PC lead renders; live flow through `launcher.tscn`, New Journey, Belorgard)
1. **The granary before.** Game time 11:00 on the first day. Camera at world (17.0, ground + 3.0, -13.5) looking at
   the granary centre (24.25, ground + 2.5, -19.75). Visible: the intact tithe granary with its thatch, the yard.
2. **The granary card.** Player standing at (19.25, ground, -18.75), interact key: the right-side card "The Tithe
   Granary" with "Give your grain to the granary" (disabled, hint "You carry no grain") and "Set the thatch alight".
3. **The granary after.** Choose "Set the thatch alight"; the same camera as frame 1, then again one in-game day later
   (sleep at the Flagon). Visible today: the fire light over the granary and the toast naming who saw it. The burnt
   voxels (charred frame, no thatch, ash floor) show only after the PC action "live granary voxels" below; until then
   say so in the review.
4. **The journal with an accepted quest.** Walk to the notice board (stand at (6.5, ground, -20.5) facing -Z, board
   at (6.5, -22.5)), interact, take the first notice; open the journal screen: the quest's title, objective and clock.
   Also a frame of the board card itself with "Accepted: ..." and the clock words.
5. **A moot proclamation.** With several notices taken, let days pass (the living clock, or sleep at the Flagon) until a
   toast "A proclamation is nailed to the notice board: ..." appears (seed 1, year 8: about 3 days). Interact at the
   board: the card's notice panel "Proclamation, Day N of <month>, Year Y" with the giver's words, and the map screen
   with the "Settled: ..." pin.
6. **The next day.** After the granary burns, sleep one night, talk to Marta Quillfeather at the Flagon (WS3's talk
   panel; until then the line is in `ValleyDeeds.opener`): a second-hand deed line naming who told her.

## PC-lead actions
- **Live granary voxels (world owner).** The town's granary is one prefab inside a merged 64 m cell
  (`VoxelOverworld._build_dressing`, site `granary`, seed 13). When `granary_burned` (or `granary_condition` < 80),
  apply `FireDamagePass.apply(vol, vol.get_meta(&"m4_palette"), FireDamagePass.groups_for(M4BiomeData.profile(&"temperate_meadow", &"hearthfolk").materials, pal), FireDamagePass.state_for(burned, condition), 13)`
  to that prefab's volume before meshing, and re-merge that one cell from `ValleyWorld.apply_deed_voxel_update`.
  `ValleyDeeds.granary_voxels()` shows the whole recipe.
- **WS3 (talk).** Valley residents' conversations should run on `session.deeds.dialogue` (a DialogueService on
  Belorgard's PersonStore; `session.deeds.store.person_by_key(<resident key>)` gives the NPC id and
  `session.deeds.join_slot(slot)` the player's). That is what carries the deed lines and the arrest flow. The
  dialogue `request.hook` accept is one line: `session.quest_board.accept_from_hook(slot, giver_person_id, giver_name)`.
  The market stall card already offers "Buy a measure of grain", so the silent E fallback can go.
- **WS6 (magic).** Bind `matter_deeds.sink = deeds_presenter.on_matter_deed` (via `LivingValley._deeds_presenter()`);
  fire at the granary becomes the granary's arson deed, other fire an Arson deed with witnesses by sight line.
- **ws4 (clock).** Merged and wired (`bind_clock` in `LivingValley._ready`). Sleeping and waiting should go through
  `living_clock.advance_minutes()` so the people and the board follow on the same frame.
- **AI.** A wanted player is approached only by walking up to the guard; a "walk to the wanted player" goal in
  `ValleyResidents` would let the watch come to them (`session.deeds.arrest_goal(slot)` names the guard key).
- **Saves.** Belorgard's PersonStore, the board's proclamations and the M5 director are not in the save envelope yet;
  after a load the people start again from that day (no crash, the deed memories are lost).

## Known gaps
- The interaction cards' text is English only (no l10n keys yet), like the other valley cards.
- `test_valley_deeds_live` takes about 90 s (it boots the whole valley).
