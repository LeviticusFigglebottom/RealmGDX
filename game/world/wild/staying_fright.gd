class_name StayingFright
extends RefCounted
## Cloud WE (docs/cloud/we/fear.md): the fright of those who have a spot and no road: the scenes beside the road (WaysideLife), whoever a place is
## kept by (PoiPeopleView) and who works there (PoiBodyStand). The rule is BeastFear's. The keeper names its people as a group; here is where each
## of them is meanwhile: startled, then off to a door or away from the beast, where nothing stands in the way, or standing before it; and when it
## has gone they walk back, each the way they ran, to the spot and the work they left.
## Nothing is saved, as nothing of those people is: after a load they stand where they belong, and take fright again if it is still there.

const LOOK_S := 0.25
const LEG_M := 30.0                    # so far one runs at a time
const STEP_M := 2.0
const BACK_MPS := 1.5
const AGAIN_M := 18.0                  # the beast this near to one who has stopped: on
const ANGLES: Array[float] = [0.0, 0.45, -0.45, 0.9, -0.9, 1.3, -1.3]
const KNEE := Vector3(0.0, 0.7, 0.0)

static var planted_stay_away := false  # tests only: nobody comes back

var lv: Node = null                    # the valley; without one nobody is afraid (bare tests)
var looks := 0                         # how often BeastFear was asked (tests)
var _of: Dictionary = {}               # group -> {phase: "" | "startled" | "off" | "back", look, since, calm, beast, who: [{pos, home, yaw, at_yaw, does, trail, path, mps, fear}]}
var _t := 0.0


## Called by the keeper for every group near him, each tick. `people`: [{pos, yaw, role, age, still}], in a fixed order (`still`: asleep, or cannot
## run); `held`: nobody starts now (he talks to them). True while any of them is not at the spot: whoever asks for them finds nobody.
func mind(id: String, people: Array, held := false) -> bool:
	if lv == null or not is_instance_valid(lv) or people.is_empty():
		return false
	if not _of.has(id):
		_of[id] = {"phase": "", "look": _t + LOOK_S * float(absi(hash(id)) % 8) / 8.0, "since": 0.0, "calm": 0.0, "beast": {}, "who": []}
	var g: Dictionary = _of[id]
	if _t >= float(g["look"]):
		g["look"] = _t + LOOK_S
		_look(g, people, held)
	return String(g["phase"]) != ""


func away(id: String) -> bool:
	return String((_of.get(id, {}) as Dictionary).get("phase", "")) != ""


## Where the `i`-th of the group is now: {pos, yaw, mps, fear, inside}; {} when at the spot.
func at(id: String, i: int) -> Dictionary:
	var g: Dictionary = _of.get(id, {})
	if g.is_empty() or String(g["phase"]) == "" or i >= (g["who"] as Array).size():
		return {}
	return g["who"][i]


func phase(id: String) -> String:
	return String((_of.get(id, {}) as Dictionary).get("phase", ""))


func drop(id: String) -> void:
	_of.erase(id)


func clear() -> void:
	_of.clear()


func tick(dt: float) -> void:
	_t += dt
	for id: String in _of:
		var g: Dictionary = _of[id]
		if String(g["phase"]) not in ["off", "back"]:
			continue
		var busy := false
		for w: Dictionary in g["who"]:
			_step(w, dt)
			busy = busy or not (w["path"] as Array).is_empty()
		if String(g["phase"]) == "back" and not busy:
			g.merge({"phase": "", "calm": 0.0, "who": []}, true)


func _look(g: Dictionary, people: Array, held: bool) -> void:
	looks += 1
	var ph := String(g["phase"])
	if ph == "" or ph == "back":
		if held:
			return
		var b := {}
		for i in people.size():
			var from: Vector3 = (people[i] as Dictionary)["pos"] if ph == "" else ((g["who"] as Array)[i] as Dictionary)["pos"] if i < (g["who"] as Array).size() else Vector3.INF
			if from.is_finite() and not bool((people[i] as Dictionary).get("still", false)):
				b = BeastFear.near(lv, from)
				if not b.is_empty():
					break
		if b.is_empty():
			return
		if ph == "":
			g["who"] = people.map(_one)
		for w: Dictionary in g["who"]:
			if not bool(w["still"]):
				w.merge({"path": [], "fear": &"startled", "mps": 0.0, "yaw": _faces(w["pos"], b["pos"]), "inside": false}, true)
		g.merge({"phase": "startled", "since": _t, "calm": 0.0, "beast": b}, true)
		return
	var near := {}
	for w: Dictionary in g["who"]:
		var b := BeastFear.near(lv, w["pos"], BeastFear.num("clear_m"), true)
		if not b.is_empty() and (near.is_empty() or float(b["m"]) < float(near["m"])):
			near = b
	var old: Dictionary = g["beast"]
	if not near.is_empty():
		g["beast"] = near
	g["calm"] = float(g["calm"]) + LOOK_S if near.is_empty() else 0.0
	if ph == "startled":
		if _t - float(g["since"]) >= BeastFear.num("startled_s"):
			g["phase"] = "off"
			for w: Dictionary in g["who"]:
				_answer(w, g["beast"])
	elif float(g["calm"]) >= BeastFear.num("clear_s"):
		if planted_stay_away:
			return
		if (g["who"] as Array).any(func(w: Dictionary) -> bool: return not (w["trail"] as Array).is_empty()):
			BeastFear.got_away(lv, (g["who"][0] as Dictionary)["home"], String(old["species"]))
		g["phase"] = "back"
		for w: Dictionary in g["who"]:
			_home(w)
	elif not near.is_empty():
		for w: Dictionary in g["who"]:
			if bool(w["stands"]):
				w["yaw"] = _faces(w["pos"], near["pos"])
			elif not bool(w["still"]) and not bool(w["inside"]) and (w["path"] as Array).is_empty() and (w["pos"] as Vector3).distance_to(near["pos"]) < AGAIN_M:
				_run(w, near)


static func _one(p: Dictionary) -> Dictionary:
	return {"pos": p["pos"], "home": p["pos"], "yaw": float(p["yaw"]), "at_yaw": float(p["yaw"]), "role": String(p.get("role", "")), "age": String(p.get("age", "adult")),
		"still": bool(p.get("still", false)), "stands": false, "trail": [], "path": [], "mps": 0.0, "fear": &"", "inside": false, "door": false}


func _answer(w: Dictionary, beast: Dictionary) -> void:
	if bool(w["still"]):
		return
	if BeastFear.answer(String(w["role"]), String(w["age"])) == BeastFear.STAND:
		w.merge({"stands": true, "fear": &"", "yaw": _faces(w["pos"], beast["pos"])}, true)
		return
	_run(w, beast)


## To a door that is near and in sight, else the straightest way from it that one can go.
func _run(w: Dictionary, beast: Dictionary) -> void:
	var pos: Vector3 = w["pos"]
	var it: Vector3 = beast["pos"]
	var door := BeastFear.refuge(lv, pos, it)
	var to := Vector3.INF
	if not door.is_empty() and _clear(pos, door["pos"]) >= pos.distance_to(door["pos"]) - STEP_M * 1.5:
		to = door["pos"]
	w["door"] = to.is_finite()
	if not to.is_finite():
		var off := (pos - it) * Vector3(1.0, 0.0, 1.0)
		off = off.normalized() if off.length() > 0.1 else Vector3.BACK
		var far := 0.0
		for a: float in ANGLES:
			var dir := off.rotated(Vector3.UP, a)
			var m := _clear(pos, pos + dir * LEG_M)
			if m > far + 4.0:
				far = m
				to = pos + dir * m
			if far >= LEG_M - STEP_M:
				break
	if not to.is_finite():                 # hemmed in: where they are, and afraid
		w.merge({"fear": &"startled", "mps": 0.0, "yaw": _faces(pos, it)}, true)
		return
	(w["trail"] as Array).append(pos)
	w.merge({"path": [_ground(to)], "fear": &"flees", "mps": BeastFear.num("run_mps")}, true)


## Metres one can go from `a` toward `b`: walkable ground with no step in it, and nothing solid at the knee.
func _clear(a: Vector3, b: Vector3) -> float:
	var w := lv.get(&"world") as Node3D
	var flat := (b - a) * Vector3(1.0, 0.0, 1.0)
	var all := flat.length()
	if all < 0.1 or w == null or not w.has_method(&"ground_y_at"):
		return all
	var dir := flat / all
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state if w.is_inside_tree() else null
	var last := a
	var m := 0.0
	while m < all:
		m = minf(all, m + STEP_M)
		var q := _ground(a + dir * m)
		if not bool(w.call(&"is_walkable", q)) or absf(q.y - last.y) > STEP_M * 0.9:
			return maxf(0.0, m - STEP_M)
		if space != null and not space.intersect_ray(PhysicsRayQueryParameters3D.create(last + KNEE, q + KNEE, 1)).is_empty():
			return maxf(0.0, m - STEP_M)
		last = q
	return all


func _ground(p: Vector3) -> Vector3:
	var w := lv.get(&"world") as Node
	return Vector3(p.x, float(w.call(&"ground_y_at", p.x, p.z)), p.z) if w != null and w.has_method(&"ground_y_at") else p


## Back the way they ran.
static func _home(w: Dictionary) -> void:
	var back: Array = (w["trail"] as Array).duplicate()
	back.reverse()
	w.merge({"path": back, "trail": [], "fear": &"", "mps": BACK_MPS if not back.is_empty() else 0.0, "inside": false, "stands": false, "door": false}, true)
	if back.is_empty():
		w["yaw"] = w["at_yaw"]


func _step(w: Dictionary, dt: float) -> void:
	var path: Array = w["path"]
	if path.is_empty():
		return
	var pos: Vector3 = w["pos"]
	var to: Vector3 = path[0]
	var flat := (to - pos) * Vector3(1.0, 0.0, 1.0)
	var go := float(w["mps"]) * dt
	if flat.length() <= go:
		w["pos"] = to
		path.remove_at(0)
		if path.is_empty():
			w["mps"] = 0.0
			w["inside"] = bool(w["door"])
			if StringName(w["fear"]) == &"":
				w["yaw"] = w["at_yaw"]
			else:
				w["fear"] = &"startled"
				w["yaw"] = float(w["yaw"]) + PI          # they look back
		return
	w["pos"] = _ground(pos + flat.normalized() * go)
	w["yaw"] = atan2(flat.x, flat.z)


static func _faces(pos: Vector3, it: Vector3) -> float:
	return atan2(it.x - pos.x, it.z - pos.z)
