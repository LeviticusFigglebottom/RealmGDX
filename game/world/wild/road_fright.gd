class_name RoadFright
extends RefCounted
## Cloud WE (docs/cloud/we/fear.md): the fright of those whose place on the road is reckoned from the clock (RoadTraffic on Belorgard's own roads,
## RoadsideTravellerView out in the country). It keeps who is afraid, of what and for how long; the keeper takes `way` and `phase` from it and
## reckons the time they lose, so that they go on from where they are when it is over. Nothing is saved, as nothing of those people is.

const LOOK_S := 0.25

var lv: Node = null                    # the valley; without one nobody is afraid (bare tests)
var looks := 0                         # how often BeastFear was asked (telemetry, tests)
var _of: Dictionary = {}               # id -> {look, since, calm, beast, phase, way}
var _t := 0.0


func tick(dt: float) -> void:
	_t += dt


## What `id` at `pos`, going along `dir`, does now: {} nothing, or {phase: "startled" | "stand" | "run", way: +1 on, -1 back, 0 on the spot, beast}.
## `wheels`: a cart does not turn on the spot: it is driven on, or held.
func of(id: int, pos: Vector3, dir: Vector3, role: String, wheels := false) -> Dictionary:
	if lv == null or not is_instance_valid(lv):
		return {}
	if not _of.has(id):
		_of[id] = {"look": _t + LOOK_S * float(posmod(id, 8)) / 8.0, "phase": "", "way": 0.0, "since": 0.0, "calm": 0.0, "beast": {}}
	var f: Dictionary = _of[id]
	if _t >= float(f["look"]):
		f["look"] = _t + LOOK_S
		_look(f, pos, dir, role, wheels)
	return f if String(f["phase"]) != "" else {}


func _look(f: Dictionary, pos: Vector3, dir: Vector3, role: String, wheels: bool) -> void:
	looks += 1
	if String(f["phase"]) == "":
		var b := BeastFear.near(lv, pos)
		if not b.is_empty():
			f.merge({"phase": "startled", "since": _t, "calm": 0.0, "beast": b, "way": 0.0}, true)
		return
	var still := BeastFear.near(lv, pos, BeastFear.num("clear_m"), true)
	if not still.is_empty():
		f["beast"] = still
	f["calm"] = float(f["calm"]) + LOOK_S if still.is_empty() else 0.0
	if float(f["calm"]) >= BeastFear.num("clear_s"):
		if String(f["phase"]) == "run":
			BeastFear.got_away(lv, pos, String((f["beast"] as Dictionary)["species"]))
		f.merge({"phase": "", "way": 0.0}, true)
	elif String(f["phase"]) == "startled" and _t - float(f["since"]) >= BeastFear.num("startled_s"):
		var way := BeastFear.away(pos, dir, (f["beast"] as Dictionary)["pos"])
		var stands := BeastFear.answer(role) == BeastFear.STAND or wheels and way < 0.0
		f.merge({"phase": "stand" if stands else "run", "way": 0.0 if stands else way}, true)


## Which way one at `pos` looks when it does not run.
static func faces(f: Dictionary, pos: Vector3) -> float:
	var it: Vector3 = (f["beast"] as Dictionary)["pos"]
	return atan2(it.x - pos.x, it.z - pos.z)
