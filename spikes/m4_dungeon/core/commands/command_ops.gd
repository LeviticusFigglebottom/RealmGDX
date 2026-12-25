class_name CommandOps
extends RefCounted
## The op registry for GameCommands: name -> route + argument shape. Append-only, like `chronicle/ops.h`.
## SIM ops mirror SIM_CONTRACT §17.3 names (Chronicle.submit); BUBBLE ops are executed by the host Bubble's
## actors (RigActor.execute) and never touch Chronicle state except through Deeds.
##
## Other agents add ops with CommandOps.register(name, route, required_args) at load time (no file edit
## needed), or ask the commands owner to append them here.

enum Route { SIM, BUBBLE }

## Built-in ops. "req" = required arg keys, "types" = optional {key: Variant.Type} checks.
const BUILTIN := {
	# --- Bubble: movement and stance (continuous inputs are sent as state commands each physics tick) ---
	&"move":        {"route": Route.BUBBLE, "req": ["dir"], "types": {"dir": TYPE_VECTOR3}},     # args: dir (world, y=0, len<=1), speed (m/s, optional), sprint, crouch
	&"look":        {"route": Route.BUBBLE, "req": ["yaw", "pitch"]},                           # facing yaw (rad), aim pitch (rad)
	&"jump":        {"route": Route.BUBBLE, "req": []},
	&"crouch":      {"route": Route.BUBBLE, "req": ["on"]},
	&"sit":         {"route": Route.BUBBLE, "req": ["pose"]},                                   # pose: &"" stand, &"sit_ground", &"sit_bench"
	&"swim":        {"route": Route.BUBBLE, "req": ["vertical"]},                               # vertical: -1 dive .. +1 surface (GAPS G-12)
	# --- Bubble: combat (COMBAT.md; same FSM for players and NPCs) ---
	&"attack_press":   {"route": Route.BUBBLE, "req": ["dir"]},     # dir: right/left/overhead/thrust; starts a charging windup
	&"attack_release": {"route": Route.BUBBLE, "req": []},          # releases a held windup (light if < hold_t, else heavy)
	&"attack_retarget":{"route": Route.BUBBLE, "req": ["dir"]},     # simple style: held swing turns into overhead
	&"block":       {"route": Route.BUBBLE, "req": ["on"]},
	&"dodge":       {"route": Route.BUBBLE, "req": ["dir"], "types": {"dir": TYPE_VECTOR3}},
	&"shove":       {"route": Route.BUBBLE, "req": []},
	&"stance":      {"route": Route.BUBBLE, "req": ["stance"]},     # guard / flow / press (data/combat/stances.json)
	&"equip":       {"route": Route.BUBBLE, "req": ["family"]},     # weapon family: blade / heavy / "" (unarmed)
	&"prefs":       {"route": Route.BUBBLE, "req": ["style"]},      # player-scope prefs the actor's rules read (combat.style)
	&"yield":       {"route": Route.BUBBLE, "req": []},             # COMBAT §defeat: ask for quarter
	&"spare":       {"route": Route.BUBBLE, "req": ["target"]},     # finisher choice on a downed foe
	&"finish":      {"route": Route.BUBBLE, "req": ["target"]},
	&"cast":        {"route": Route.BUBBLE, "req": ["spell"]},
	# --- Sim (journaled; SIM_CONTRACT §17.3) ---
	&"craft":       {"route": Route.SIM, "req": ["recipe"]},
	&"eat":         {"route": Route.SIM, "req": ["item"]},
	&"dig":         {"route": Route.BUBBLE, "req": ["cell", "amount"]},   # voxel edit in the Bubble; Deed Dig on protected ground
	&"build_piece": {"route": Route.BUBBLE, "req": ["piece", "pos", "rot"]},
	&"buy":         {"route": Route.SIM, "req": ["item"]},
	&"sell":        {"route": Route.SIM, "req": ["item"]},
	&"pay":         {"route": Route.SIM, "req": ["to", "amount"]},
	&"give_item":   {"route": Route.SIM, "req": ["to", "item"]},
	&"take_item":   {"route": Route.SIM, "req": ["from", "item"]},
	&"accept_quest":{"route": Route.SIM, "req": ["quest"]},
	&"join_faction":{"route": Route.SIM, "req": ["faction"]},
	&"set_directive":{"route": Route.SIM, "req": ["directive"]},
	&"rest":        {"route": Route.SIM, "req": []},
	&"travel_to":   {"route": Route.SIM, "req": ["place"]},
	&"dialogue_choice": {"route": Route.SIM, "req": ["npc", "choice"]},
	&"request_compression": {"route": Route.SIM, "req": ["factor"]},
}

static var _extra: Dictionary = {}


## Adds an op at runtime (other systems). Returns false if the name exists with a different route.
static func register(name: StringName, route: Route, req: Array = [], types: Dictionary = {}) -> bool:
	var cur := spec(name)
	if not cur.is_empty():
		return int(cur["route"]) == route
	_extra[name] = {"route": route, "req": req, "types": types}
	return true


static func spec(name: StringName) -> Dictionary:
	if BUILTIN.has(name):
		return BUILTIN[name]
	return _extra.get(name, {})


static func has(name: StringName) -> bool:
	return not spec(name).is_empty()


static func route(name: StringName) -> int:
	return int(spec(name).get("route", -1))


## "" when the args satisfy the op's shape, else a reason.
static func check_args(name: StringName, args: Dictionary) -> String:
	var s := spec(name)
	if s.is_empty():
		return "unknown op %s" % name
	for k: String in s.get("req", []):
		if not args.has(k):
			return "%s: missing arg %s" % [name, k]
	var types: Dictionary = s.get("types", {})
	for k: String in types:
		if args.has(k) and typeof(args[k]) != int(types[k]):
			return "%s: arg %s has type %d, want %d" % [name, k, typeof(args[k]), int(types[k])]
	for k in args:
		if not _plain(args[k]):
			return "%s: arg %s is not plain data" % [name, k]
	return ""


static func _plain(v: Variant) -> bool:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			for e in v:
				if not _plain(e):
					return false
		TYPE_DICTIONARY:
			for e in (v as Dictionary).values():
				if not _plain(e):
					return false
	return true
