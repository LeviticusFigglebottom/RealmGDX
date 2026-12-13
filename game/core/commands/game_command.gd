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


## Stable, Godot-version-independent bytes for journaling / network / hashing (lossless canonical JSON
## with `$i64` int64 preservation and typed tags for StringName/Vector2/Vector3; ZERO var_to_bytes).
func encode() -> PackedByteArray:
	var tagged: Variant = _tag_variant(to_dict(), 0)
	var res := RealmRng.canonical_json_checked(tagged, false)
	if not bool(res["ok"]):
		return PackedByteArray()
	return String(res["text"]).to_utf8_buffer()


static func decode(b: PackedByteArray) -> GameCommand:
	if b.is_empty() or not SaveGame.is_valid_utf8(b, true):
		return GameCommand.new()
	var parsed := RealmRng.parse_json_safe(b.get_string_from_utf8())
	if not bool(parsed["ok"]) or not (parsed["value"] is Dictionary):
		return GameCommand.new()
	var raw: Variant = _untag_variant(parsed["value"], 0)
	if not (raw is Dictionary):
		return GameCommand.new()
	return from_dict(raw as Dictionary)


static func _tag_variant(v: Variant, depth: int) -> Variant:
	if depth > 64:
		return null
	match typeof(v):
		TYPE_STRING_NAME:
			return {"$sn": String(v)}
		TYPE_VECTOR2:
			var v2: Vector2 = v
			return {"$v2": [v2.x, v2.y]}
		TYPE_VECTOR3:
			var v3: Vector3 = v
			return {"$v3": [v3.x, v3.y, v3.z]}
		TYPE_VECTOR2I:
			var v2i: Vector2i = v
			return {"$v2i": [v2i.x, v2i.y]}
		TYPE_VECTOR3I:
			var v3i: Vector3i = v
			return {"$v3i": [v3i.x, v3i.y, v3i.z]}
		TYPE_ARRAY:
			var out_a: Array = []
			for item in (v as Array):
				out_a.append(_tag_variant(item, depth + 1))
			return out_a
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var out_d: Dictionary = {}
			for k in d.keys():
				out_d[String(k)] = _tag_variant(d[k], depth + 1)
			return out_d
		_:
			return v


static func _untag_variant(v: Variant, depth: int) -> Variant:
	if depth > 64:
		return null
	if v is Array:
		var out_a: Array = []
		for item in (v as Array):
			out_a.append(_untag_variant(item, depth + 1))
		return out_a
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1:
			if d.has("$sn") and d["$sn"] is String:
				return StringName(String(d["$sn"]))
			if d.has("$v2") and d["$v2"] is Array and (d["$v2"] as Array).size() == 2:
				var a2: Array = d["$v2"]
				return Vector2(float(a2[0]), float(a2[1]))
			if d.has("$v3") and d["$v3"] is Array and (d["$v3"] as Array).size() == 3:
				var a3: Array = d["$v3"]
				return Vector3(float(a3[0]), float(a3[1]), float(a3[2]))
			if d.has("$v2i") and d["$v2i"] is Array and (d["$v2i"] as Array).size() == 2:
				var i2: Array = d["$v2i"]
				return Vector2i(int(i2[0]), int(i2[1]))
			if d.has("$v3i") and d["$v3i"] is Array and (d["$v3i"] as Array).size() == 3:
				var i3: Array = d["$v3i"]
				return Vector3i(int(i3[0]), int(i3[1]), int(i3[2]))
		var out_d: Dictionary = {}
		for k in d.keys():
			out_d[String(k)] = _untag_variant(d[k], depth + 1)
		return out_d
	return v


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
