class_name StallComers
extends Node
## Cloud W: the bodies of those who come to the stall he keeps himself (TownStand holds the day, this only what is seen of it). Three are
## there at a time: one before the table, the next behind them, one on the way; whoever is served walks off. They come into being out of his
## sight and go round the houses (WalkRound); the way they are drawn is the road's own (RoadLifeView). Nothing here decides anything and
## nothing is saved. Without a display there are none.

const NODE_NAME := "StallComers"
const FROM_M := 34.0
const WALK_MPS := 1.45
const GONE_M := 38.0
const HERE := 3
const REPATH_S := 1.5

var host: Node = null
var wanted := false
var people: Array[Dictionary] = []       # {id, pos, yaw, state ("come" | "go"), goal, path, path_t, still}
var _at := Vector3.ZERO
var _out := Vector3.ZERO
var _n := 0
var _view: RoadLifeView = null


static func of(lv: Node) -> StallComers:
	var n := lv.get_node_or_null(NODE_NAME)
	if n is StallComers:
		return n as StallComers
	var c := StallComers.new()
	c.name = NODE_NAME
	c.host = lv
	lv.add_child(c)
	return c


func begin(at: Vector3, out: Vector3) -> void:
	_at = at
	_out = out


## Whoever stands at the table has their answer.
func serve() -> void:
	for p: Dictionary in people:
		if p["state"] == "come":
			p["state"] = "go"
			p["path_t"] = 0.0
			return


func home() -> void:
	wanted = false
	for p: Dictionary in people:
		p["state"] = "go"
		p["path_t"] = 0.0


func _ground(p: Vector3) -> Vector3:
	return StandIns.low_ground(host.get(&"world"), p)


func _process(dt: float) -> void:
	var a: Variant = host.get(&"player_actor") if is_instance_valid(host) else null
	if not (a is Node3D) or not is_instance_valid(a) or (people.is_empty() and not wanted):
		return
	var coming := people.filter(func(p: Dictionary) -> bool: return p["state"] == "come").size()
	if wanted and coming < HERE:
		_set_out(a as Node3D)
	var i := 0
	for p: Dictionary in people.duplicate():
		if p["state"] == "come":
			var side := Vector3(_out.z, 0.0, -_out.x)
			_walk(p, _at + _out * (1.3 if i == 0 else 2.6 + 0.5 * i) + side * (0.0 if i == 0 else (1.4 if i == 1 else -1.6)), dt)
			i += 1
		else:
			_walk(p, p["home"], dt)
			if (p["pos"] as Vector3).distance_to(_at) > GONE_M or (p["pos"] as Vector3).distance_to(p["home"]) < 1.5:
				people.erase(p)
	_draw(dt, a as Node3D)


## A place some way off where nobody sees anybody begin.
func _set_out(a: Node3D) -> void:
	var fwd := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
	var best := Vector3.INF
	var best_s := INF
	for k in 16:
		var ang := TAU * float(k) / 16.0 + 0.7 * _n
		var p := _at + Vector3(sin(ang), 0.0, cos(ang)) * FROM_M
		if WalkRound.nav(Vector2(p.x, p.z)).box_index_at(Vector2(p.x, p.z)) >= 0:
			continue
		var s := (p - a.global_position).normalized().dot(fwd) * 10.0 + float(posmod(hash(_n * 31 + k), 100)) * 0.12
		if s < best_s:
			best_s = s
			best = p
	_n += 1
	var roles: Array = StallDay.cfg("stand").get("comers", ["commoner"])
	if best.is_finite():
		var at := _ground(best)
		people.append({"id": _n, "role": String(roles[posmod(hash(_n * 131), roles.size())]), "pos": at, "yaw": atan2(_at.x - at.x, _at.z - at.z), "state": "come", "home": at, "path": PackedVector2Array(), "path_t": 0.0, "still": false})


func _walk(p: Dictionary, goal: Vector3, dt: float) -> void:
	var here := Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
	var to_goal := Vector2(goal.x, goal.z) - here
	p["still"] = to_goal.length() < 0.35
	if p["still"]:
		p["yaw"] = lerp_angle(float(p["yaw"]), atan2(-_out.x, -_out.z), minf(1.0, dt * 6.0))
		return
	p["path_t"] = float(p["path_t"]) - dt
	if float(p["path_t"]) <= 0.0 or (p["path"] as PackedVector2Array).is_empty():
		p["path"] = WalkRound.nav(here).find_path(here, Vector2(goal.x, goal.z))
		p["path_t"] = REPATH_S
	var path: PackedVector2Array = p["path"]
	while path.size() > 1 and here.distance_to(path[0]) < 0.5:
		path.remove_at(0)
	p["path"] = path
	if path.is_empty():
		return
	var to := path[0] - here
	var go := to.limit_length(WALK_MPS * dt)
	p["yaw"] = lerp_angle(float(p["yaw"]), atan2(to.x, to.y), minf(1.0, dt * 8.0))
	p["pos"] = _ground(Vector3(here.x + go.x, 0.0, here.y + go.y))


func _draw(dt: float, a: Node3D) -> void:
	if not StandIns.shown():
		return
	var ad: Variant = host.get(&"ai_director")
	if _view == null or not is_instance_valid(_view):
		if not (ad is AiDirector) or not is_instance_valid(ad) or (ad as AiDirector).rigs == null:
			return
		var w: Variant = host.get(&"world")
		_view = RoadLifeView.new()
		(ad as AiDirector).add_child(_view)
		_view.setup((ad as AiDirector).rigs, {"world_seed": (ad as AiDirector).world_seed, "culture": String(w.get(&"culture_id")) if w is Object else "hearthfolk",
			"npc_mat": w.get(&"_npc_mat") if w is Object else null, "npc_glow": w.get(&"_npc_glow") if w is Object else null,
			"ground": func(x: float, z: float) -> float: return _ground(Vector3(x, 0.0, z)).y})
	var rows: Array = people.map(func(p: Dictionary) -> Dictionary:
		return {"sid": "stall%d" % int(p["id"]), "id": 92000 + posmod(hash(int(p["id"]) * 7919), 90000), "kind": "courier", "role": p["role"], "names": [""], "people": 1, "pos": p["pos"], "yaw": p["yaw"],
			"state": "halt" if p["still"] else "moving", "speed_mps": WALK_MPS, "night": false, "lantern": false})
	_view.update(dt, rows, a.global_position, Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y)))


func _exit_tree() -> void:
	if _view != null and is_instance_valid(_view):
		_view.queue_free()
