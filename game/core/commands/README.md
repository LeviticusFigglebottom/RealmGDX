# game/core/commands: the command bus (owner: player agent)

Binding sources: SIM_CONTRACT §8.4, §17.3, §20 and MULTIPLAYER_READY rules 1-2. **Every player action is a
command; there is no player singleton.** Read-only for other agents (ask the owner, or use `CommandOps.register`).

| Class | File | Role |
|---|---|---|
| `GameCommand` | `game_command.gd` | `{actor_id, slot, client_seq, op, args, arrival, flags}`; `make()`, `to_dict/from_dict`, `encode/decode` (bytes for journal/network), `order` = sort key `(arrival, slot, client_seq)` |
| `CommandOps` | `command_ops.gd` | op registry: `route(op)` = `SIM` (journaled to Chronicle) or `BUBBLE` (host Bubble actors), required args, plain-data check. `CommandOps.register(name, route, req, types)` adds ops at runtime |
| `PlayerSlots` | `player_slots.gd` | PlayerSlot table `{slot, person, joined, focus_province, last_client_seq, flags}`; `join/leave/players()/slot_of/person_of/accept_seq`; mirrors `Chronicle.players()` when bound |
| `CommandBus` | `command_bus.gd` | `submit(cmd) -> ""|reason` validates (op known, args plain, slot owns actor, seq = last+1; NPC issuers may not drive a player's actor), `flush()` sorts and dispatches: SIM -> `sim_sink` or `Chronicle.submit(actor_id, op, args, client_seq)`; BUBBLE -> the executor registered with `register_actor(actor_id, callable)`. `journal` (encoded), `journal_hash()` |
| `CommandSource` | `command_source.gd` | base for input sources: `send(op, args)` with its own client_seq counter (slot >= 0 player, -1 NPC brain) |

## Integrator wiring (one bus per world, on the host)
`ActorHost` (game/actors/player/actor_host.gd) does all of this; to do it by hand:
```gdscript
var slots := PlayerSlots.new()            # or slots.bind_chronicle(chronicle)
var bus := CommandBus.new(slots)          # bus.chronicle = chronicle once the binding exists
var s := slots.join(person_id)            # slot 0 = host
actor.slot = s                            # RigActor (shared with NPCs)
bus.register_actor(actor.actor_id, actor.execute)
var src := CommandSource.new(bus, actor.actor_id, s)   # scripted/network input, or:
controller.attach(actor, bus, s)          # PlayerController: keyboard/mouse -> commands for that actor
# each physics frame: controllers poll -> bus.step(frame) -> actors tick in actor_id order
```

## Ops (append-only)
BUBBLE: move, look, jump, crouch, sit, attack_press, attack_release, attack_retarget, block, dodge, shove, stance,
equip, prefs, yield, spare, finish, cast, dig, build_piece.
SIM: craft, eat, buy, sell, pay, give_item, take_item, accept_quest, join_faction, set_directive, rest, travel_to,
dialogue_choice, request_compression.
See `command_ops.gd` for each op's required args. Continuous inputs (move/look/block/crouch) are state commands sent
only when they change.

## Tests
`godot --headless --path game --script res://core/commands/tests/test_commands.gd` (exit code = failures).
