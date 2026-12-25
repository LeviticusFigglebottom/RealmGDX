# b-combat-sys: combat systems logic (cloud B, under P3)

Branch `claude/cloud-b-combat-sys`, based on `claude/overhaul-integration` `f82d09c`. This lane is the rules layer
under P3 combat-feel and P2 combat-anim. It covers parry windows, poise and stagger, stamina costs and attack rhythm,
combo chains as data, enemy telegraph timings as data, and AI reactions to the player's block and dodge. It is
deterministic: the clock is a 60 Hz tick, every chance is a RealmRng draw, there is no wall-clock time, and state is
kept per `player_slot`. The PC lanes tune the numbers and attach the feel, VFX, audio and animation to the hooks below.

## Files

| file | role |
|---|---|
| `data/combat/combat_systems.json` | all tuning: `parry`, `poise`, `stamina`, `rhythm`, `combos`, `telegraphs`, `ai_reactions` (listed in `data/combat/_index.json`) |
| `game/combat/systems/combat_sys_data.gd` | `CombatSysData`: cached access, per-weapon numbers from `profiles.json` (never copied), `validate()` |
| `game/combat/systems/combat_sys_fighter.gd` | `CombatSysFighter`: one fighter's tick state (stamina, poise, stagger, guard, parry, dodge, chain) |
| `game/combat/systems/combat_sys.gd` | `CombatSys`: the systems, the 16 hook signals, `step()`, `digest()` |
| `game/combat/systems/combat_sys_reactions.gd` | `CombatSysReactions`: per-enemy, per-slot memory of the player's answers, and the rule walk |
| `game/combat/systems/combat_sys_live_bridge.gd` | `CombatSysLiveBridge`: five static calls that feed the live valley and barrow into `CombatSys` |
| `game/combat/systems/tests/test_combat_sys.gd` | the headless gate (core list: `test_combat_sys`) |

## Data formats (`data/combat/combat_systems.json`)

Every duration is in **ticks**: 60 per second, the same frames `profiles.json` counts in. A key ending in `_f` is a
whole number of ticks.

- `parry`: the window is `profiles.json families.<f>.tp.parry_f x archetype parry_mult x shared.stance_parry_scale[stance]`,
  at least `min_f` (3). It opens on the tick the guard goes up. A guard raised again within `regrab_lockout_f` (18)
  of being lowered opens no window, so mashing the guard does not parry. The first `perfect_f` (3) ticks are a
  perfect parry, which breaks the attacker's poise. A plain parry takes `attacker_poise_frac` (0.5) of the
  attacker's max poise. Either way the attacker staggers `attacker_stagger_f` (72) and the defender may riposte for
  `riposte_f` (36) at `riposte_dmg_mult` (1.5).
- `poise`: `max` per fighter kind (`player` 58 = Vitals 30 + 0.4 x 70; `default` 50; one row per enemy). Regen is
  `regen_per_tick` (0.5) after `regen_delay_f` (90). A hit worth more than `knockdown_frac` (0.6) of max poise
  knocks down for `knockdown_f` (84). Poise at 0 is a break: stagger `break_stagger_f` (36), and poise resets to
  `reset_frac` (0.5). A heavy that lands flinches for `hit_stagger_f` (17). A broken guard staggers
  `guard_break_stagger_f` (54). Kinds in `hyper_armour` take poise / `hyper_armour_mult` (2) while their blow is active.
- `stamina`: `max` 100, regen `regen_per_tick` 0.4 (24/s) after `regen_delay_f` 36, x `guard_regen_scale` 0.5 with
  the guard up. Reaching 0 winds the fighter for `winded_f` (72): no attack or dodge. An action starts only with
  `gate_share` (0.5) of its cost in hand. Costs come from `profiles.json`: attack `tp.stamina.light|heavy` x step
  `stamina_mult` x rhythm, dodge `shared.tp.dodge_stamina` (18, cooldown i-frames + 15), and block
  `tp.block.stamina` (x `heavy_block_mult` 1.8 against a heavy). A block without the stamina for the blow breaks the guard.
- `rhythm`: the chain window opens `chain_from_f` (profiles.json) into the recover and closes `grace_f` (12) after
  it. A press in the first `on_beat_f` (8) ticks is on the beat and costs `on_beat_stamina_mult` (0.8). A press up to
  `buffer_f` (10) before the window is buffered and fires when the window opens (not on the beat). An earlier press
  is dropped. If the window passes, the chain resets.
- `combos.archetypes.<archetype>.steps[]`: `{id, name, dir, kind, dmg_mult, stamina_mult, poise_mult, reach_mult}`.
  This mirrors `WeaponLoadoutController._archetype_spec`, and the test fails on any drift. There are 11 archetypes
  and 32 steps; the bow has no chain. A heavy uses the profile's heavy timings and ends the chain.
- `telegraphs.enemies.<kind>.attacks.<id>`: `{windup_f, active_f, recover_f, cue, cue_lead_f, parryable,
  blockable, guard_break, heavy, ranged, poise}`. No `windup_f` may be under `floor_f` (24 = 0.40 s). `cue` fires
  `cue_lead_f` before the blow; this is the "now" tell. The valley rows are `data/ai/combat_enemies.json` seconds x
  60, rounded up, and the test checks this. The barrow rows (`skeleton`, `giant_spider`, `goblin_tribe`) come from
  `data/monsters/archetypes.json`. An unknown attack still telegraphs for the floor.
- `ai_reactions`: `memory_f` (300) and ordered `rules[]`, each `{id, when: blocks|dodges|parries|stamina_below,
  at_least | frac, do: guard_break|back_off|delay|press, chance, cooldown_f, delay_f?, back_off_f?}`. The counts
  are kept per enemy per slot, in a row: a landed hit clears the block and dodge counts. The first rule that is
  met, off cooldown and drawn applies. `enemies.<kind>.guard_break_attack` names the attack used against a turtling
  player; `""` means the enemy never guard-breaks (Ser Aldric).

| rule | when | does | chance | cooldown |
|---|---|---|---|---|
| `break_the_turtle` | 2 blocks in a row | next attack breaks the guard (skirmisher buckler bash, cleaver overhead, marksman kick, skeleton grab-bite) | 0.85 | 180 |
| `wary_of_the_parry` | 1 parry | backs off 45 ticks instead of winding up | 0.75 | 150 |
| `catch_the_roll` | 2 dodges in a row | wind-up held 14 ticks longer, so an early roll ends before the blow lands | 0.70 | 150 |
| `press_the_winded` | target stamina < 25 % | presses: the host skips its ring wait | 0.60 | 120 |

## Hooks (signals on `CombatSys`)

Each hook's info Dictionary carries `tick` and `hook`. Connect them on `living_valley.combat_sys` (live) or on any
`CombatSys` you build (headless). `CombatSys.events` keeps the last 512 events in order.

| signal | fires when | fields |
|---|---|---|
| `parry_success` | a blow meets an open parry window | `defender_id, slot, attacker_id, attack_id, perfect, window_tick, riposte_until` (+`reported` when live) |
| `guard_hit` | a blow meets a guard | `defender_id, slot, attacker_id, attack_id, result: blocked or guard_broken, stamina_cost` |
| `dodge_success` | a blow passes through dodge i-frames | `defender_id, slot, attacker_id, attack_id, iframe_tick` |
| `strike_landed` | a blow hits flesh | `defender_id, slot, attacker_id, attack_id, poise_damage, poise_result` |
| `stagger_started` | a stagger begins | `fighter_id, slot, cause: hit, poise_break, knockdown, parried or guard_break, ticks, until` |
| `stagger_ended` | the stagger's last tick | `fighter_id, slot, cause` |
| `poise_broken` | poise hits 0, or a perfect parry | `fighter_id, slot, damage, knockdown` (+`cause: perfect_parry`) |
| `telegraph_started` | an enemy wind-up begins | `attacker_id, kind, attack_id, target_slot, windup_f, active_f, recover_f, strike_tick, cue, cue_tick, cue_lead_f, parryable, blockable, guard_break, heavy, ranged, poise, reaction` (+`live`) |
| `telegraph_cue` | `cue_lead_f` before the blow | same as `telegraph_started` |
| `telegraph_struck` | the active frame | same, plus `result` and `perfect` when auto-resolved |
| `telegraph_ended` | recover over, or cancelled by a stagger or parry | `attacker_id, attack_id, cancelled` |
| `combo_step` | a chain step starts | `fighter_id, slot, archetype, step_index, step_id, step_name, dir, heavy, on_beat, buffered, stamina_cost, dmg_mult, poise_mult, riposte, finisher, windup_f, active_f, recover_f, swing_seq, mirror` |
| `combo_reset` | the chain starts over | `fighter_id, slot, reason: window_missed, heavy, staggered or weapon` |
| `stamina_gated` | an action is refused for stamina | `fighter_id, slot, action, cost, stamina, winded` |
| `winded` | stamina reaches 0 | `fighter_id, slot, until` |
| `ai_reaction` | an enemy chooses an answer | `attacker_id, kind, slot, rule, do, attack_id, delay_f, back_off_f` |

The API: `add_player(slot, archetype, stance, profile)`, `add_enemy(id, kind)`, `set_guard(slot, up)`,
`parry_open(slot)`, `parry_ticks_left(slot)`, `dodge(slot, mirror)`, `attack(slot, heavy, step_override, mirror)`,
`begin_telegraph(attacker_id, attack_id, target_slot, {auto_resolve, react})`, `note_live_telegraph(...)`,
`resolve_strike(attacker_id, defender_id, blow)`, `report_blow(attacker_id, slot, result, info)`,
`apply_poise(id, amount, cause)`, `stagger(id, ticks, cause)`, `step(n)`, `snapshot()`, `digest()`.

### Mapping to the PC lanes

- P2 `anim_event` (docs/prod/combat-anim/README.md, branch `claude/prod-combat-anim`) is the rig's frame-accurate
  beat. `CombatSys` hooks are the rule outcomes, and the two pair up as follows. `combo_step` gives the step's `dir`
  and `on_beat` ahead of `windup_start`. `stagger_started.ticks >= 72` matches the rig's `knockdown` length
  threshold (1.2 s). `parry_success.perfect` can pick a bigger `block_impact` kick. `telegraph_cue` is when the enemy
  rig should hit its "hang" pose.
- P3 `CombatFeelHooks` (branch `claude/prod-combat-feel`): `on_enemy_windup(row)` and `on_enemy_strike(row)` can be
  driven by `telegraph_started` and `telegraph_struck`. `riposte_window_open()` can read `CombatSys.player(slot).riposte_until > tick`.
  `on_enemy_blow` stays on `enemy_attack_resolved`; the same event also reaches `report_blow`, so hooks that need the
  parry's `perfect` or `window_tick` read `parry_success`. The P3 README was not on its branch at the last check. If
  P3 names different hooks there, the names here can be aliased without changing behaviour.

## Live integration (shared-file edits, all small)

- `game/scenes/valley/living_valley.gd`:
  - new vars `combat_sys`, `_combat_sys_accum`.
  - `_mount_combat_stack()` creates `CombatSys.new(valley_seed)`, and `prepare_for_teardown()` clears it.
  - In `_tick_live_combat()`, the parry window lines (`_parry_window_t` from `CombatProfiles.parry_window_sec`,
    decremented by dt) are replaced by `CombatSysLiveBridge.feed(...)` plus
    `_parry_window_t = CombatSysLiveBridge.parry_left_sec(...)`. `_parry_window_t` stays as the mirror the encounters read.
  - `action_perform_melee_swing()` calls `CombatSysLiveBridge.swing(...)` after `advance_combo()`.
  - `_tick_combat_feedback()` calls `CombatSysLiveBridge.telegraph(...)` once per wind-up, next to the audio tell.
  - `_on_enemy_attack_resolved()` calls `CombatSysLiveBridge.report(...)`.
- `game/scenes/valley/valley_combat_encounters.gd`:
  - `_report_blow()` counts `player_dodges` beside `player_blocks`.
  - `_brain_select_attack()` calls the new `_brain_react(f)`. That applies `break_the_turtle` to every enemy except
    the skirmisher, whose buckler bash stays CombatBrain's, and Ser Aldric, who never guard-breaks. It also applies
    `catch_the_roll` by adding `delay_f / 60` to `windup_sec`.
- `game/monsters/monster_ai.gd`:
  - new vars `reactions`, `ticks_per_step` (6), `pending_reaction` and `back_off_steps`. This is combat memory: it
    is not saved and is not in `state_hash()`.
  - New functions `note_player_defence(slot, result)`, `_react(slot)` and `_reaction_id()`.
  - `step_tick()` backs off after a parry and loads the reaction as a telegraph begins.
  - `_execute_attack()` tags `attack_hit` with `guard_break` and `attack_id` only when a reaction asks for it.
    Otherwise the event log is unchanged.
- `game/world/dungeons/dungeon_bestiary.gd`:
  - In `_ai_step()`, it sets `stamina_frac` on the actor row and adds the reaction's `delay_f` to `hold_t` on a telegraph.
  - `_consume_events()` passes `guard_break` to `_blow()`.
  - `_blow(rec, target, dmg, guard_break := false)` sets `info.guard_break` and reports the result to `MonsterAI.note_player_defence`.

The live game stays the authority for its own outcomes. `RigActor.receive_hit` decides blocks, parries and dodges,
and Vitals holds stamina. The bridge mirrors those values in with `mirror`, `report_blow` and `note_live_telegraph`.
The one rule it hands back is the parry window: 60 Hz ticks, the stance scale and the no-mash lockout.

## Tuning numbers at a glance (arming sword, third person, Guard stance)

- Parry: 10 ticks (167 ms), of which 3 are perfect. Press stance gives 4; the longsword gets 12; the bow cannot parry.
- Light attack: 16/6/20 ticks, 14 stamina (11.2 on the beat). Heavy: 30/7/28 ticks, 30 stamina.
- Chain: the window is open from tick 8 into the recover until tick 32, the beat is ticks 8 to 15, and a buffered
  press counts from 10 ticks before the window.
- Roll: 18 i-frames, 18 stamina, next roll after 33 ticks.
- Enemy telegraphs: skirmisher slash 27/9/30 (cue at -10), buckler bash 30 (unparryable, guard-break), cleaver
  overhead 51, wolf lunge 30, Aldric strike 33, skeleton grab-bite 54 (unblockable).

## Gates

| gate | result |
|---|---|
| `test_combat_sys` (new, core list) | see the lead report (122+ checks, 0 failed) |
| combat tests (`test_swing_contact`, `test_ws8_dungeon_occupants`, `test_ws8_valley_dungeon_combat`, `test_combat_feedback_vfx`, `test_windup_pose_face`, `test_combat_brains`, `test_combat_rules`) | see the lead report |
| core list, `data_tools_ci.sh`, `overhaul_checks_ci.sh` | see the lead report |
| `raw_rng_lint.py check` | 0 errors |
| `input_lint.py --strict-raw` | clean |
| `lint_player_singleton.gd` | clean |

## Decisions

- D1: One rules object (`CombatSys`) and one bridge, not edits through every live file. The live outcomes stay where
  they are (`receive_hit`, Vitals, the encounters' FSMs). The systems mirror them and supply the parry window, the
  reactions and the hooks. A later pass can move more authority over, one rule at a time, behind the same hooks.
- D2: Ticks, not seconds. `profiles.json` already counts 60 fps frames, so the parry, chain and i-frame numbers are
  used as-is, with no float drift. Seconds sources (`combat_enemies.json`) are converted by rounding up, so a
  telegraph is never shorter than its data.
- D3: Combo steps are a copy of the loadout's, with a drift test, so `WeaponLoadoutController` keeps working unchanged.
  The valley passes its own step counter to `attack(step_override)`.
- D4: Reaction draws use the existing `STREAM_MON_RESPONSE` (no `rng.gd` change). They are keyed by the attacker
  id hash, the tick and the rule index.
- D5: Reaction memory is not saved: a fight does not survive Continue, and the WS8b byte-exact barrow save is unchanged.

## Frames owed (PC lead)

All of these are third person, the default follow camera behind the hero, at 30 fps strips, with the clock at 18:00
on a New Journey.

1. Ser Aldric's training yard: raise the guard about 5 ticks before his strike lands. Take frames from
   `telegraph_started` to `stagger_ended`: the parry spark, his reel and the riposte.
2. The bandit outpost: block the skirmisher twice. The third telegraph is the buckler bash; take frames at
   `telegraph_cue` and `telegraph_struck` (guard break).
3. The bandit outpost: roll the cleaver's overhead twice. The third wind-up is held 14 ticks; take frames on the
   early roll and on the blow catching its end.
4. The Hollowbone Barrow, hero room: block a skeleton twice. Take frames of the grab-bite through the guard.
5. Any open ground: a three-step arming-sword chain on the beat. Take one strip in first person and one in third.
