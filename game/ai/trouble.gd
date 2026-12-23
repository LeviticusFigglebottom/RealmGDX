class_name Trouble
extends RefCounted
## Something terrible is happening here: a fire, a fight, somebody dead on the ground. While it is so nobody within earshot or
## sight of it makes small talk, whistles, whittles or adjusts their hair; they stand and look that way, and what they say is
## about it. Whoever makes the trouble tells of it, whoever has ordinary things to say asks `near` first (BarkDirector,
## ValleyResidents, RoadTraffic, SaidGestures, IdleManners). A bout in the yard is none. Nothing is saved: a loaded fire burns
## on and tells again, a body that lies there is seen again.

const FIRE := &"fire"
const FIGHT := &"fight"
const CORPSE := &"corpse"
const REACH_M := {FIRE: 45.0, FIGHT: 22.0, CORPSE: 11.0}     # heard and seen this far; a body is only seen close by
const FLOOR_M := 3.4                                          # and not through a ceiling, a fire's smoke and cries but for it
const RANK := {FIRE: 3, FIGHT: 2, CORPSE: 1}
const FIGHT_S := 9.0               # so long after the last blow they still talk of nothing else

static var _told := {}             # key -> {kind, at, until (ms)}
static var _bodies := {}           # instance id -> true: actors that died, for as long as they lie in the world


## `key`: whose it is; telling again moves it and makes it last. `secs` from now.
static func tell(kind: StringName, key: Variant, at: Vector3, secs := FIGHT_S) -> void:
	_told[[kind, key]] = {kind = kind, at = at, until = Time.get_ticks_msec() + int(secs * 1000.0)}


static func over(kind: StringName, key: Variant) -> void:
	_told.erase([kind, key])


## A person who died (`dead` true while he lies there): trouble until the body is gone.
static func body(actor: Node3D) -> void:
	_bodies[actor.get_instance_id()] = true


static func any() -> bool:
	return not (_told.is_empty() and _bodies.is_empty())


## The worst that can be seen or heard from `p`: {kind, at}, or {}.
static func near(p: Vector3) -> Dictionary:
	if _told.is_empty() and _bodies.is_empty():
		return {}
	var out := {}
	var now := Time.get_ticks_msec()
	for k: Array in _told.keys():
		var t: Dictionary = _told[k]
		if now > int(t.until):
			_told.erase(k)
		elif _worse(t, out, p):
			out = t
	for id: int in _bodies.keys():
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_inside_tree() or not bool(n.get(&"dead")):
			_bodies.erase(id)
			continue
		var t := {kind = CORPSE, at = n.global_position}
		if n.is_visible_in_tree() and _worse(t, out, p):
			out = t
	return out


static func _worse(t: Dictionary, than: Dictionary, p: Vector3) -> bool:
	var at: Vector3 = t.at
	if t.kind != FIRE and absf(at.y - p.y) > FLOOR_M:
		return false
	var d := Vector2(at.x - p.x, at.z - p.z).length()
	if d > float(REACH_M[t.kind]):
		return false
	if than.is_empty() or int(RANK[t.kind]) != int(RANK[than.kind]):
		return than.is_empty() or int(RANK[t.kind]) > int(RANK[than.kind])
	return d < Vector2((than.at as Vector3).x - p.x, (than.at as Vector3).z - p.z).length()


## Another world, or a test's next case.
static func clear() -> void:
	_told.clear()
	_bodies.clear()
