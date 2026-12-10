class_name GameCommand
extends RefCounted
## One player (or NPC-brain) action, SIM_CONTRACT §20.2 `PlayerCommand {actor_id, slot, client_seq, op, args}`.
##
## Every player action is a GameCommand (MULTIPLAYER_READY rule 2). An input source (PlayerController, a
## network peer, a test script, an NPC brain) *produces* commands for an actor id; the bus validates and
## routes them; the actor (shared with NPCs) *executes* them. Presentation never mutates sim state directly.
##
## Routing (CommandOps.route):
##   SIM    -> journaled, applied by Chronicle in P0 via Chronicle.submit(actor_id, op, args, client_seq)
##   BUBBLE -> the host's Bubble (movement, swings, casting, digging, building pieces); consequences reach the
##             sim only as Deeds stamped with the slot.
##
## Args hold only plain Variant data (int/float/bool/String/StringName/Vector2/Vector3/arrays/dicts of those),
## never Node references, so a command can be serialised, journaled and sent over a network unchanged.

var actor_id: int = 0          # 64-bit EntityId of the Person / actor that performs it (never a node path)
var slot: int = -1             # PlayerSlot that issued it; -1 = not a player (NPC brain, script)
var client_seq: int = 0        # +1 per command per slot (validated by CommandBus); NPC sources use their own counter
var op: StringName = &""       # CommandOps name
var args: Dictionary = {}
var arrival: int = 0           # set by the bus: the tick / physics frame it was accepted on
var flags: int = 0             # FLAG_* below

const FLAG_PLAYER := 2         # matches SIM_CONTRACT §8.4 Command.flags PLAYER
const FLAG_PREDICTED := 64     # executed locally ahead of host confirmation (own movement / swing feel only)


static func make(p_actor: int, p_op: StringName, p_args: Dictionary = {}, p_slot: int = -1, p_seq: int = 0) -> GameCommand:
	var c := GameCommand.new()
	c.actor_id = p_actor
	c.op = p_op
	c.args = p_args
	c.slot = p_slot
	c.client_seq = p_seq
	if p_slot >= 0:
		c.flags |= FLAG_PLAYER
	return c


func to_dict() -> Dictionary:
	return {"actor_id": actor_id, "slot": slot, "client_seq": client_seq, "op": String(op),
		"args": args, "arrival": arrival, "flags": flags}


static func from_dict(d: Dictionary) -> GameCommand:
	var c := GameCommand.new()
	c.actor_id = int(d.get("actor_id", 0))
	c.slot = int(d.get("slot", -1))
	c.client_seq = int(d.get("client_seq", 0))
	c.op = StringName(str(d.get("op", "")))
	c.args = d.get("args", {})
	c.arrival = int(d.get("arrival", 0))
	c.flags = int(d.get("flags", 0))
	return c


## Stable bytes for journaling / network / hashing (var_to_bytes is versioned by Godot; the journal stores
## the engine version alongside).
func encode() -> PackedByteArray:
	return var_to_bytes(to_dict())


static func decode(b: PackedByteArray) -> GameCommand:
	return from_dict(bytes_to_var(b))


## Sort key used for apply order: (arrival, slot, client_seq) per SIM_CONTRACT §20.2.
static func order(a: GameCommand, b: GameCommand) -> bool:
	if a.arrival != b.arrival:
		return a.arrival < b.arrival
	if a.slot != b.slot:
		return a.slot < b.slot
	if a.client_seq != b.client_seq:
		return a.client_seq < b.client_seq
	return a.actor_id < b.actor_id


func _to_string() -> String:
	return "Cmd(%d s%d #%d %s %s)" % [actor_id, slot, client_seq, op, args]
