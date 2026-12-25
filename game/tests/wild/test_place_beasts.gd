extends "res://tests/wild/test_place_bodies_stand.gd"
## Every beast of every place stands on what is there (REALM_REGION=1, New Journey by clicks; each kind that keeps beasts is come near
## to, where the country has none of it another place wears it). Read off the walls and the land themselves, by rays.
##   PB1  by day each beast's foot is within 5 cm of ground, wall or perch under it
##   PB2  the hooks of its row are in the body: no beast is left out unsaid
##   PB3  planted: the same beasts on the height their yard was planned on, as before 25 December: some hang or sink, and it is seen
## Env: Y_COUNTRY_SEED (5), Y_BODIES=<kind,kind> (default: all that keep beasts)
## Run: godot --headless --path game --script res://tests/wild/test_place_beasts.gd

const NEAR_M := 0.05

var _hung := 0                                   # of the planted ones
var _told := 0


func _run() -> void:
	if OS.get_environment("Y_BODIES") == "":
		OS.set_environment("Y_BODIES", ",".join(PoiBody.rows().keys().filter(func(k: String) -> bool: return not (PoiBody.row(k).get("beasts", []) as Array).is_empty())))
	await super()


func _blessings(_p: Variant, _pl: ValleyPlaces) -> void:
	_gate("PB3", _hung > 0, "planted: on their yard's planned height some hang or sink", "%d of %d" % [_hung, _told])


## How far the foot is over (+) or in (-) the nearest thing one can stand on there; INF: nothing within a metre and a half.
func _over(v: LivingValley, foot: Vector3) -> float:
	var best := INF
	var space := v.player_actor.get_world_3d().direct_space_state
	for o: Vector2 in [Vector2.ZERO, Vector2(0.05, 0), Vector2(-0.05, 0), Vector2(0, 0.05), Vector2(0, -0.05)]:
		var q := PhysicsRayQueryParameters3D.create(foot + Vector3(o.x, 0.45, o.y), foot + Vector3(o.x, -1.5, o.y))
		q.exclude = [v.player_actor.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and absf(foot.y - hit.position.y) < absf(best):
			best = foot.y - hit.position.y
	return best


func _body(p: Variant, kind: String, id: String, _wear: Dictionary) -> void:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	if ValleyPlaces.hour(v) < 9.0 or ValleyPlaces.hour(v) > 16.0:
		await _clock(p, 11)
	var at: Vector3 = pl.plan_row(id)["pos"]
	var yaw := float((pl.bodies.rows[id]["lie"] as Dictionary)["yaw"])
	var ready := await _stand_near(p, at, yaw, 24.0)
	var up := await _up(p, pl, id)
	await p.frames(40)
	var rows: Array = PoiBody.row(kind)["beasts"]
	var there := pl.bodies.beasts_of(id)
	var state := String(pl.bodies.made_of(id).get("state", "intact")) if up else ""
	var left_out: Array = rows.filter(func(b: Dictionary) -> bool: return not there.any(func(r: Dictionary) -> bool: return r["hook"] == b["hook"])).map(func(b: Dictionary) -> String: return String(b["hook"]))
	var wrong: Array[String] = []
	for r: Dictionary in there:
		var foot: Vector3 = r["pos"]
		var gap := _over(v, foot)
		if absf(gap) > NEAR_M:
			wrong.append("%s %s %.2f m" % [r["hook"], str(foot.snappedf(0.1)), gap])
		var plan_y := pl.bodies.node_of(id).global_position.y
		if absf(foot.y - plan_y) < 1.2:                       # one on the ground, not on a perch
			_told += 1
			_hung += int(absf(_over(v, Vector3(foot.x, plan_y, foot.z))) > NEAR_M)
	_gate("PB1 " + kind, ready and up and wrong.is_empty(), "its beasts stand on what is there", "%d beasts, %s; %s" % [there.size(), state, ", ".join(wrong)])
	_gate("PB2 " + kind, up and (left_out.is_empty() or state in ["ruined", "abandoned"]), "every beast of its row is there", "%s without %s" % [state, ", ".join(left_out)] if not left_out.is_empty() else "")
