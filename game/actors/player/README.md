# game/actors/player: actors, input sources, host (owner: player agent)

MULTIPLAYER_READY: no player singleton; every player action is a `GameCommand` (game/core/commands) for an
actor id; the actor (shared with NPCs) executes; presentation (cameras, viewmodel, FOV, view mode) is per
player and never writes actor state.

| Class | File | Role |
|---|---|---|
| `RigActor` | `rig_actor.gd` | CharacterBody3D + rig + FSM + Vitals. `execute(cmd)` for every BUBBLE op (`handlers[op]` to extend); `tick(dt)` (host-ordered, or standalone). Swings are sub-stepped between ticks and frozen at the exact contact pose for the hit-stop. Block/parry/riposte/guard break, poise, zones (limp/daze/disarm), stamina, stances, dodge i-frames, shove. Defeat -> deeds (see game/combat/README.md). `snapshot()`, `encode_delta/apply_delta` (STATE_VERSION 1), `state_hash()`. Signals `hit_taken`, `hit_dealt`, `downed(info)`, `died`, `noise`, `executed` |
| `NpcDummy` | `npc_dummy.gd` | NPC brain issuing the same commands (bus source slot -1, or direct): patrol, react/always/manual guard, directional reads after `CombatRules.read_delay`, retaliation, respawn |
| `PlayerController` | `player_controller.gd` | input source for one slot: InputMap actions -> commands; fp/tp cameras + ViewModel; V view, B style (prefs op), R/1/2/3 stance, hold Y yield, Q swap, X sit |
| `ActorHost` | `actor_host.gd` | Bubble-side host: `PlayerSlots`, `CommandBus`, shared `CombatDeeds`; `join_player`, `add_actor`, `add_controller(actor, slot, cameras, prefs)`, `source_for(slot)`; `step(dt)` = controllers poll -> bus flush -> actors tick in actor_id order; `state_hash()` |
| `RigVillage` | `rig_village.gd` | the rig in the reference slice (instances scenes/slice/slice.tscn read-only) with the fall-through fix |

## Integrator wiring
```gdscript
var host := ActorHost.new(); world.add_child(host)
host.deeds.sink = func(d: Dictionary) -> void: chronicle.submit_deed(d)
var body := RigWorld.spawn_actor(world, pos, yaw, mat, glow, RigParts.villager(look), &"blade", person_id)
var s := host.join_player(body)                       # slot 0 = host player
host.add_controller(body, s, true, {"combat.style": prefs.style})
body.downed.connect(func(info): situations.open(info.deed, info.preview))
```

## Tests (exit code = failures)
- `--fixed-fps 60 ... res://actors/player/tests/test_rig.gd` (39 tests incl. contact_freeze, stances, stamina, parry, directional NPC guard, player downed, yield/spare, commands_only)
- `--fixed-fps 60 ... res://actors/player/tests/test_two_players.gd` (2 PlayerSlots on scripted commands, determinism)
- `--fixed-fps 60 ... res://actors/player/tests/test_village.gd`
- `res://actors/player/tests/lint_player_singleton.gd` (grep lint for player-singleton patterns)
