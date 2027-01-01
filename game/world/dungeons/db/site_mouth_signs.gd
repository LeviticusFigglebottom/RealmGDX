class_name SiteMouthSigns
extends Node3D
## What has become of a dungeon is seen at its mouth before anybody asks (docs/cloud/db/MOUTHS.md): the lantern of those who
## hold it now, the crates of those who looted it, the stakes of a band that has taken it back. Which things, by the state the
## place is in (SiteAfter): data/dungeons/db/mouth_signs.json. Nothing here is a state of its own: it is read off the save.
##
##   tick(valley, pos)       LivingValley._dungeon_ahead_tick, twice a second in the open country: sets up what is near `pos`,
##                           takes down what is far, and changes what stands where a place's state has changed
##   land(kind, e, ground, bare)   what the country about a great lord's mouth shows: trees burnt standing, the bones of the herd
##   warned(state, band, id) what stands there besides when the place is beyond him: the post with the scratched board and the last who
##                           tried, whose gear was better than his and is broken (mouth_signs.json `warned`)
##   plan(state, e, ground)  where each thing of a state stands about the mouth of entrance `e` (pure)

const NODE_NAME := "SiteMouthSigns"
const DATA_REL := "dungeons/db/mouth_signs.json"

static var _data: Dictionary = {}

var standing: Dictionary = {}          # entrance id -> {state, band, node}
var lands: Dictionary = {}             # entrance id -> Node3D, null where the country about it shows nothing


static func data() -> Dictionary:
	if _data.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_data = v if v is Dictionary else {"states": {}}
	return _data


## The state a mouth shows: SiteAfter's, or "new" where nobody has changed anything.
static func state_of(session: Object, site_id: String) -> String:
	var r := SiteAfterLive.row(session, site_id)
	var s := String(r.get("state", ""))
	return s if s != "" else "new"


## The rows that warn him at the mouth `id` of a place in `state` that reads as danger band `band` for him; [] where nothing does.
static func warned(state: String, band: int, id: String) -> Array:
	var W: Dictionary = data().get("warned", {})
	var sets: Array = (W.get("bands", {}) as Dictionary).get(str(band), [])
	if sets.is_empty() or RegionSwitch.number() < int(W.get("from", 0)) or not (W.get("in", []) as Array).has(state):
		return []
	return sets[posmod(hash("warned:%s" % id), sets.size())]


## [{model, xf: Transform3D, light, solid}] for the things of `state` about entrance `e`, and of `band` (warned); `ground` (x, z) -> height.
static func plan(state: String, e: Dictionary, ground: Callable, band := -1) -> Array:
	var out: Array = []
	var m: Vector2 = e["mouth"]
	var o: Vector2 = e["out"]
	var side := Vector2(-o.y, o.x)
	var face := atan2(o.x, o.y)
	for t: Dictionary in (data().get("states", {}) as Dictionary).get(state, []) + warned(state, band, String(e.get("plan_site", ""))):
		var at: Array = t.at
		var p := m + side * float(at[0]) + o * float(at[1])
		var b := Basis(Vector3.UP, face + deg_to_rad(float(t.get("yaw", 0))))
		if bool(t.get("lies", false)):
			b = _as_it_lies(p, ground) * b
		out.append({"model": String(t.model), "light": t.get("light", {}), "solid": t.get("solid", []),
			"xf": Transform3D(b, Vector3(p.x, float(ground.call(p.x, p.y)), p.y))})
	return out


## The turn that lays a flat thing down on the ground about `p`, twenty degrees at most.
static func _as_it_lies(p: Vector2, ground: Callable) -> Basis:
	var n := Vector3(float(ground.call(p.x - 0.8, p.y)) - float(ground.call(p.x + 0.8, p.y)), 1.6,
		float(ground.call(p.x, p.y - 0.8)) - float(ground.call(p.x, p.y + 0.8))).normalized()
	var a := Vector3.UP.angle_to(n)
	return Basis.IDENTITY if a < 0.01 else Basis(Vector3.UP.cross(n).normalized(), minf(a, deg_to_rad(20.0)))


## [{model, xf}] for the country about a mouth of kind `kind`, the same at every visit. `bare` (x, z) -> bool: nothing of anybody's there,
## no way and no water. What finds no place is left out.
static func land(kind: String, e: Dictionary, ground: Callable, bare: Callable) -> Array:
	var L: Dictionary = data().get("land", {})
	var out: Array = []
	var taken: Array[Vector2] = []
	var m: Vector2 = e["mouth"]
	var o: Vector2 = e["out"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("land:%s" % String(e.get("plan_site", e.get("id", ""))))
	for t: Dictionary in (L.get("kinds", {}) as Dictionary).get(kind, []):
		var size := AiVoxelModels.size_m(String(t.model))
		var half := maxf(size.x, size.z) * 0.5
		for _n in int(t.many):
			for _try in 12:
				var a := rng.randf() * TAU
				var r := lerpf(float(t.from_m), float(t.to_m), sqrt(rng.randf()))
				var turn := rng.randf() * TAU
				var p := m + Vector2(cos(a), sin(a)) * r
				if absf(o.angle_to(p - m)) < deg_to_rad(float(L.get("way_deg", 14.0))) or not bool(bare.call(p.x, p.y)) or taken.any(func(q: Vector2) -> bool: return q.distance_to(p) < 3.0):
					continue
				var y := float(ground.call(p.x, p.y))
				var lo := y
				var hi := y
				for c: Vector2 in [Vector2(half, 0), Vector2(-half, 0), Vector2(0, half), Vector2(0, -half)]:
					var h := float(ground.call(p.x + c.x, p.y + c.y))
					lo = minf(lo, h)
					hi = maxf(hi, h)
				if hi - lo > float(L.get("steep_m", 0.7)):
					continue
				taken.append(p)
				out.append({"model": String(t.model), "xf": Transform3D(Basis(Vector3.UP, turn), Vector3(p.x, lo, p.y))})
				break
	return out


static func tick(valley: Node, pos: Vector3) -> void:
	var w: Object = valley.get(&"world")
	var session: Object = valley.get(&"session")
	if not (w is Node3D) or session == null:
		return
	var n: SiteMouthSigns = (w as Node3D).get_node_or_null(NODE_NAME)
	var ents := SettlementEntrances.entrances_of(valley)
	if n == null:
		if ents.is_empty():
			return
		n = SiteMouthSigns.new()
		n.name = NODE_NAME
		(w as Node3D).add_child(n)
	n.refresh(ents, pos, session, func(x: float, z: float) -> float: return float(w.call(&"ground_y_at", x, z)),
		func(x: float, z: float) -> bool: return float(w.call(&"road_edge_at", x, z)) > 2.0 and float(w.call(&"river_edge_at", x, z)) > 2.5 and (w.get(&"region") == null or int((w.get(&"region") as Object).get(&"design").call(&"pads_mat", x, z)) < 0),
		func(e: Dictionary) -> int: return int(DelveLive.reading_at(valley, e).get("band", -1)))


func refresh(ents: Array, pos: Vector3, session: Object, ground: Callable, bare := Callable(), reads := Callable()) -> void:
	if bare.is_valid():
		_lands_about(ents, pos, session, ground, bare)
	var see := float(data().get("see_m", 140.0))
	var drop := float(data().get("drop_m", 170.0))
	for e: Dictionary in ents:
		var id := String(e["id"])
		var d := Vector2(pos.x, pos.z).distance_to(e["mouth"] as Vector2)
		var have: Dictionary = standing.get(id, {})
		if d > drop:
			_down(id)
			continue
		if d > see and have.is_empty():
			continue
		var state := state_of(session, String(e.get("plan_site", "")))
		if String(have.get("state", "")) == state:
			continue
		var band := int(have.get("band", int(reads.call(e)) if reads.is_valid() else -1))      # (as it was when he came: nothing goes before his eyes)
		_down(id)
		standing[id] = {"state": state, "band": band, "node": _raise(state, e, ground, band)}


func _lands_about(ents: Array, pos: Vector3, session: Object, ground: Callable, bare: Callable) -> void:
	var L: Dictionary = data().get("land", {})
	for e: Dictionary in ents:
		var id := String(e["id"])
		var d := Vector2(pos.x, pos.z).distance_to(e["mouth"] as Vector2)
		if d > float(L.get("drop_m", 300.0)):
			if lands.get(id) is Node3D:
				(lands[id] as Node3D).queue_free()
			lands.erase(id)
			continue
		if lands.has(id) or d > float(L.get("see_m", 260.0)):
			continue
		var p := SiteAfterLive.base_plan(SiteAfterLive._roster(session), String(e.get("plan_site", "")))
		lands[id] = null
		if not LordHalls.hers(p):
			continue
		var root := Node3D.new()
		root.name = "Land_%s" % id
		add_child(root)
		for t: Dictionary in land(String(p.kind), e, ground, bare):
			var mi := AiVoxelModels.make(String(t.model), true)
			if mi == null:
				continue
			mi.transform = (t.xf as Transform3D) * mi.transform
			mi.visibility_range_end = float(L.get("drop_m", 300.0))
			root.add_child(mi)
		lands[id] = root


func _down(id: String) -> void:
	var n: Variant = (standing.get(id, {}) as Dictionary).get("node", null)
	if n is Node3D and is_instance_valid(n):
		(n as Node3D).queue_free()
	standing.erase(id)


func _raise(state: String, e: Dictionary, ground: Callable, band := -1) -> Node3D:
	var root := Node3D.new()
	root.name = "Mouth_%s" % String(e["id"])
	add_child(root)
	for t: Dictionary in plan(state, e, ground, band):
		var mi := AiVoxelModels.make(String(t.model), true)
		if mi == null:
			continue
		mi.transform = (t.xf as Transform3D) * mi.transform
		mi.visibility_range_end = float(data().get("drop_m", 170.0))
		root.add_child(mi)
		var solid: Array = t.solid
		if not solid.is_empty():
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(float(solid[0]), float(solid[1]), float(solid[2]))
			cs.shape = box
			cs.position.y = box.size.y * 0.5
			body.add_child(cs)
			body.transform = t.xf
			root.add_child(body)
		var l: Dictionary = t.light
		if not l.is_empty():
			var ol := OmniLight3D.new()
			ol.light_color = Color.html(String(l.color))
			ol.light_energy = float(l.energy)
			ol.omni_range = float(l.range)
			ol.shadow_enabled = false
			ol.distance_fade_enabled = true
			ol.distance_fade_begin = 60.0
			ol.distance_fade_length = 10.0
			ol.position = (t.xf as Transform3D).origin + Vector3(0.0, float(l.height), 0.0)
			root.add_child(ol)
	return root
