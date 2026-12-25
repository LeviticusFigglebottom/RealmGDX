class_name KinCaller
extends Node
## Cloud PR part `kin`: the body of the one who comes (TownKin holds who they are and what they want). It comes into being
## out of the player's sight on the side of the road in, walks round the houses (TownNav) to wherever the player is, stands
## before them and calls their name; or it waits by the well; or it walks off and is gone. The way it goes is WarMessenger's.
## Per valley, the local slot's. Not saved: after a load it comes from TownKin's record again. No draws.

const NODE_NAME := "KinCaller"
const SPAWN_M := 42.0
const HASTE_MPS := 2.6
const WALK_MPS := 1.4
const STOP_M := 1.9
const AWAY_M := 90.0
const REPATH_S := 1.5

var host: Node = null
var state := ""                     # "" | walking | here (before the player) | spot (at its place) | leaving
var pos := Vector3.ZERO
var yaw := 0.0
var called_s := 0.0                 # how long it has been after the player, unheard
var party := {}                     # {id, role, name}: how it looks (RoadLifeView)
var _path := PackedVector2Array()
var _path_t := 0.0
var _view: RoadLifeView = null


static func of(lv: Node) -> KinCaller:
	var n := lv.get_node_or_null(NODE_NAME)
	if n is KinCaller:
		return n as KinCaller
	var k := KinCaller.new()
	k.name = NODE_NAME
	k.host = lv
	lv.add_child(k)
	return k


func player() -> Node3D:
	var a: Variant = host.get(&"player_actor")
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


## One frame. `want`: "come" (to the player), "spot" (to `spot`), "" (away).
func step(dt: float, want: String, spot: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var a := player()
	zzt = LoadTrace.zz(zzt, "kin_caller.gd step:46")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "kin_caller.gd step:48")
	if want == "":
		if state != "" and state != "leaving":
			state = "leaving"
			_path_t = 0.0
	elif state == "":
		_set_out(a, want, spot)
	elif state == "leaving" or (want == "spot" and state == "here") or (want == "come" and state == "spot"):
		state = "walking"
		_path_t = 0.0
	zzt = LoadTrace.zz(zzt, "kin_caller.gd step:57")
	if state != "":
		_walk(dt, a, want, spot)
	zzt = LoadTrace.zz(zzt, "kin_caller.gd step:59")
	_draw(dt, a)


func gone() -> void:
	state = ""
	called_s = 0.0


func _set_out(a: Node3D, want: String, spot: Vector3) -> void:
	var me := a.global_position
	_path_t = 0.0
	if want == "spot":
		if spot.is_finite():
			pos = _on_ground(spot)
			yaw = atan2(me.x - pos.x, me.z - pos.z)
			state = "spot"
		return
	var fwd := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
	var road := _road_in()
	var best := Vector3.INF
	var best_s := INF
	for i in 16:
		var ang := TAU * float(i) / 16.0
		var p := me + Vector3(sin(ang), 0.0, cos(ang)) * SPAWN_M
		if WalkRound.nav().box_index_at(Vector2(p.x, p.z)) >= 0 or not _stands(p):
			continue
		var s := Vector2(p.x - road.x, p.z - road.z).length() + (60.0 if (p - me).normalized().dot(fwd) > 0.2 else 0.0)
		if s < best_s:
			best_s = s
			best = p
	if best.is_finite():
		pos = _on_ground(best)
		yaw = atan2(me.x - pos.x, me.z - pos.z)
		state = "walking"


func _road_in() -> Vector3:
	var stone: Variant = ValleyWaystoneStones.stone_of(host, ValleyRoadTravel.TRAVEL_WAYSTONE)
	return stone if stone is Vector3 else Vector3.ZERO


func _stands(p: Vector3) -> bool:
	var w: Variant = host.get(&"world")
	if not (w is Object) or not is_instance_valid(w):
		return true
	if (w as Object).has_method(&"river_edge_at") and float((w as Object).call(&"river_edge_at", p.x, p.z)) < 1.5:
		return false
	return not (w as Object).has_method(&"is_walkable") or bool((w as Object).call(&"is_walkable", _on_ground(p)))


func _on_ground(p: Vector3) -> Vector3:
	var w: Variant = host.get(&"world")
	return Vector3(p.x, float((w as Object).call(&"ground_y_at", p.x, p.z)), p.z) if w is Object and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at") else p


func _walk(dt: float, a: Node3D, want: String, spot: Vector3) -> void:
	var me := a.global_position
	var goal := me
	if state == "leaving":
		goal = _road_in()
		if pos.distance_to(goal) < 2.0 or pos.distance_to(me) > AWAY_M:
			gone()
			return
	elif want == "spot":
		if not spot.is_finite():
			return
		goal = spot
	else:
		called_s += dt
	var d := Vector2(goal.x - pos.x, goal.z - pos.z).length()
	if state != "leaving" and d <= (STOP_M if want == "come" else 0.4):
		state = "here" if want == "come" else "spot"
	if state == "here" or state == "spot":
		if state == "here" and d > STOP_M + 1.0:
			state = "walking"
			_path_t = 0.0
		else:
			if Vector2(me.x - pos.x, me.z - pos.z).length() < 6.0:
				yaw = lerp_angle(yaw, atan2(me.x - pos.x, me.z - pos.z), minf(1.0, dt * 6.0))
			return
	_path_t -= dt
	if _path_t <= 0.0 or _path.is_empty():
		_path = WalkRound.nav().find_path(Vector2(pos.x, pos.z), Vector2(goal.x, goal.z))
		_path_t = REPATH_S
	var here := Vector2(pos.x, pos.z)
	while _path.size() > 1 and here.distance_to(_path[0]) < 0.6:
		_path.remove_at(0)
	if _path.is_empty():
		return
	var to := _path[0] - here
	var go := to.limit_length(speed_now(want, d) * dt)
	yaw = lerp_angle(yaw, atan2(to.x, to.y), minf(1.0, dt * 8.0))
	pos = _on_ground(Vector3(pos.x + go.x, pos.y, pos.z + go.y))


func speed_now(want: String, d: float) -> float:
	return HASTE_MPS if want == "come" and d > 8.0 and state == "walking" else WALK_MPS


## The body: one party of one, by the road's own view (a gait, a lantern at night, no popping up in view).
func _draw(dt: float, a: Node3D) -> void:
	if not StandIns.shown():
		return
	if _view == null or not is_instance_valid(_view):
		var ad: Variant = host.get(&"ai_director")
		if state == "" or not (ad is AiDirector) or not is_instance_valid(ad) or (ad as AiDirector).rigs == null:
			return
		var w: Variant = host.get(&"world")
		_view = RoadLifeView.new()
		(ad as AiDirector).add_child(_view)
		_view.setup((ad as AiDirector).rigs, {"world_seed": (ad as AiDirector).world_seed, "culture": String(w.get(&"culture_id")) if w is Object else "hearthfolk",
			"npc_mat": w.get(&"_npc_mat") if w is Object else null, "npc_glow": w.get(&"_npc_glow") if w is Object else null,
			"ground": func(x: float, z: float) -> float: return _on_ground(Vector3(x, 0.0, z)).y})
	var hour := TownLife.hour_of(host)
	var still := state == "here" or state == "spot"
	var rows: Array = [] if state == "" else [{"sid": "kin%d" % int(party.get("id", 0)), "id": 91000 + int(party.get("id", 0)), "kind": "courier",
		"role": String(party.get("role", "commoner")), "names": [String(party.get("name", ""))], "people": 1, "pos": pos, "yaw": yaw,
		"state": "halt" if still else "moving", "speed_mps": speed_now("come" if state == "walking" else "", 99.0), "night": hour < 6.0 or hour >= 19.0, "lantern": true}]
	_view.update(dt, rows, a.global_position, Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y)))


func _exit_tree() -> void:
	if _view != null and is_instance_valid(_view):
		_view.queue_free()
