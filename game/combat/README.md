# game/combat: combat rules, FSM and data access (owner: player agent)

COMBAT.md systems on the design data in `data/combat/*.json` (read through `CombatData`; numbers are never
hard-coded in code paths that have data). No nodes except `Hurtbox` / `WeaponKit` geometry.

| Class | File | Role |
|---|---|---|
| `CombatData` | `combat_data.gd` | cached JSON access: `move/timing(family, dir)`, `simple_chain/simple_heavy`, `heavy_mods`, `family_heavy`, `shove`, `dodge`, `weapon_for(family)`, `weapon_damage`, `stance(id)/stance_ids/stance_switch_time`, `vitals`, `zone/zone_mult`, `input_mode(style)`, `direction_bias`, `defeat`, `knob_defaults()/knob_value(key, v)` (data/config/schema.json) |
| `ActionFSM` | `action_fsm.gd` | IDLE/WINDUP/ACTIVE/RECOVER/BLOCK/DODGE/SHOVE/HITSTUN/STAGGER/DEAD/DOWNED/YIELDED; clip time, `clip_t_prev` (swing sub-steps), hit-stop, `speed` (stance), `next_windup` (guard counter), `hyper_armour()`, `snapshot()` |
| `Vitals` | `vitals.gd` | hp / stamina (regen delay, winded) / poise (stagger, knockdown) / limp / daze; `spend`, `tick`, `poise_hit` |
| `CombatRules` | `combat_rules.gd` | pure formulas: `damage()` (weapon x move x heavy x stance x direction bias x zone x back x difficulty x variance), `attack_stamina`, `poise_damage`, `block_cost` (simple vs directional), `parry_window`, `npc_falls` (defeat.json dead-or-downed), `read_delay` (NPC directional reads) |
| `CombatInput` | `combat_input.gd` | mouse/button state -> `[op, args]` commands for `combat.style` simple or directional (player-scope pref) |
| `CombatDeeds` | `combat_deeds.gd` | SIM_CONTRACT §10.1 Deed dicts (Assault once per pair, Kill/Defeat/Yield/Spared), per-slot `bubble_seq`, `sink` Callable -> Chronicle, `slot_of` Callable |
| `DefeatRules` | `defeat_rules.gd` | defeat.json: `weights(victor_kind, traits, enabled)`, `situation_kind(outcome)`, `preview()` (local draw for UI/tests; the sim decides) |
| `HitSweeper` / `Hurtbox` / `WeaponKit` | | swept-capsule hits (`contact()` returns the earliest time), zone boxes per bone, weapon meshes with Base/Tip hitting segment (the axe's runs across its head) |

## Defeat -> situation hook
At 0 hp the actor emits through `CombatDeeds`: player -> `Defeat` deed (subkind = victor kind, payload
`[yielded, overkill]`) and `RigActor.downed(info)` with `info.preview = DefeatRules.preview(...)`
(outcome + `situation_kind`); NPC -> `Kill` (lethal blow per defeat.json, DamageShare instruments) or `Defeat`.
The integrator sets `host.deeds.sink = func(d): chronicle.submit_deed(d)`; the sim opens the situation.

## Tests
`godot --headless --path game --script res://combat/tests/test_combat_rules.gd`
