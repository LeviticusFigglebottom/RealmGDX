class_name PoiBodyStand
extends Node3D
## The bodies of the kinds of place (PoiBody) standing in the world. ValleyPlaces owns it: `setup` once a world, `set_rows` when its
## places are planned anew, `tend` twice a second. A body is grown on a worker when a player comes within its `seen` (what a card did,
## the weather of its state and the ground under it are in its spec, so a change grows it again and it is exchanged in one frame);
## near by its own mesh is drawn, past NEAR_M the half-metre one, past `seen` none. It is solid within SOLID_M, with or without a
## display. What moves turns with the wind or while somebody works there; its people keep their hours.

const Green := preload("res://world/pois/bodies/poi_green.gd")
const NEAR_M := 110.0
const FADE_M := 12.0
const SOLID_M := 160.0
const PAST_M := 50.0                     # it is let go this far past its sight
const PARTS_M := 260.0                   # its wheels and sails turn within this
const LIGHT_M := 60.0
const PEOPLE_M := 90.0
const ACT_M := 1.7                       # an `act` hook takes the key this near
const LIFT_M := 0.03                     # a floor lies this much over the ground: the two never flicker
const MOVED_M := 0.06                    # the ground under a body is another than it was grown on
const WIND_CALM := 0.6                   # before any weather is told

var world: Object = null                 # ground_y_at(x, z)
var terrain: WildPlaces.Terrain = null   # what the bodies are laid on (PoiBody.site)
var visuals := true
var key := 0
var rows: Dictionary = {}                # place id -> {id, kind, pos, biome, culture, lie: PoiBody.site, spec_at: hash}
var stats := {"built": 0, "dropped": 0, "make_ms_max": 0.0, "set_ms_max": 0.0, "faces": 0}
var sky_of := Callable()                 # (place id) -> PoiSky.of: the weather that lies there
var _skies := {}                         # place id -> its sky at the last look
var state_of := Callable()               # (place id) -> {state, marks, facts}: ValleyPlaces.body_state
var _up: Dictionary = {}                 # id -> {node, body, made, parts: [{node, p, ang}], lights: [{light, energy}], people}
var _busy: Dictionary = {}               # id -> {task, out: Array, sig}
var _people: StandIns = null
var elsewhere: Dictionary = {}           # "<id>/<hook>" -> msec until: a moment (PlaceMoment) has them somewhere else just now
var fright := StayingFright.new()       # cloud WE: who of them runs from a beast of the wild
var _night := 0.0
var _hour := 12.0
var _wind := WIND_CALM
var _t := 0.0


func setup(p_world: Object, p_terrain: WildPlaces.Terrain, p_key: int, p_visuals: bool) -> void:
	world = p_world
	terrain = p_terrain
	key = p_key
	visuals = p_visuals
	PoiBody.warm()


## `list`: rows of ValleyPlaces.plan_list ({id, poi, pos, ...}). Those whose kind has a body are kept; what is no longer planned goes.
func set_rows(list: Array, culture_at := Callable(), biome_at := Callable()) -> void:
	var now := {}
	for r: Dictionary in list:
		var kind := String(r["poi"])
		if not PoiBody.stands(r):
			continue
		var id := String(r["id"])
		var old: Dictionary = rows.get(id, {})
		if not old.is_empty() and old["kind"] == kind and (old["pos"] as Vector3).distance_to(r["pos"]) < 0.01:
			now[id] = old
			continue
		var lie := lie_of(terrain, r)
		var at: Vector3 = r["pos"]
		now[id] = {"id": id, "kind": kind, "pos": at, "lie": lie, "seed": seed_of(key, id), "row": r,
			"biome": String(biome_at.call(at.x, at.z)) if biome_at.is_valid() else "temperate_meadow",      # land: ok, only where nobody can be asked (a stand set up alone)
			"culture": String(culture_at.call(at.x, at.z)) if culture_at.is_valid() else "hearthfolk"}
		var other: String = {CampRounds.OLD: CampRounds.KIND, CampRounds.KIND: CampRounds.OLD}.get(kind, "") if r.has("camp") or (r.get("rounds", []) as Array).size() > 1 else ""
		if other != "":                                  # a camp comes back to this ground, and lies on it otherwise than its cold hearths do
			var q := r.duplicate()
			q["poi"] = other
			now[id]["also"] = {"kind": other, "lie": lie_of(terrain, q)}
	for id: String in _up.keys():
		if not now.has(id) or now[id] != rows.get(id):
			_drop(id)
	rows = now


static func seed_of(world_key: int, id: String) -> int:
	return (hash(id) ^ world_key) & 0xFFFFF


## The circles (x, z, radius) of ground the place `r` of `rows` holds, in every season: nobody builds there.
static func held(r: Dictionary) -> Array[Vector3]:
	var at := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
	var out: Array[Vector3] = []
	for b: Dictionary in ([r, r["also"]] if r.has("also") else [r]):
		if (b.get("lie", {}) as Dictionary).has("mid"):
			out.append_array(PoiBody.keep_of(String(b["kind"]), b["lie"], at)["keep_clear"])
	return out


static func lie_of(t: WildPlaces.Terrain, r: Dictionary) -> Dictionary:
	return PoiBody.site(t, String(r["poi"]), r)


## The ground bodies stand on, for the woods to keep out of: [circles (x, z, radius), floors [centre, yaw, half extents]].
static func ground_held(t: WildPlaces.Terrain, list: Array) -> Array:
	var circles: Array[Vector3] = []
	var floors: Array = []
	for r: Dictionary in list:
		var kind := String(r["poi"])
		if not PoiBody.stands(r):
			if not kind.contains(":"):                        # its body is still to come: what marks it keeps its few steps
				circles.append(Vector3((r["pos"] as Vector3).x, (r["pos"] as Vector3).z, 5.0))
			continue
		var lie := lie_of(t, r)
		var half := PoiBody.half_of(kind)
		var mid: Vector2 = lie["mid"]
		circles.append_array(PoiBody.keep_of(kind, lie, Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z))["keep_clear"])
		var level := String(PoiBody.row(kind).get("lay", "level")) == "level"
		var f: Array = [mid, float(lie["yaw"]), half * (1.0 if level else 0.85)]      # no blade stands in it, high grass begins at its edge
		if not level:
			f.append(true)                                    # ... but on open land short tufts do, in patches (no lawn of the bare ground's green)
		floors.append(f)
	return [circles, floors]


func is_up(id: String) -> bool:
	return _up.has(id)


## Does it stand as it will stay: grown on the ground itself, not on the plan of a page still to come, and not being grown anew?
func is_settled(id: String) -> bool:
	return _up.has(id) and not _busy.has(id) and bool((rows[id] as Dictionary).get("settled", false))


func node_of(id: String) -> Node3D:
	return (_up[id] as Dictionary)["node"] as Node3D if _up.has(id) else null


func made_of(id: String) -> Dictionary:
	return (_up[id] as Dictionary)["made"] if _up.has(id) else {}


## The hooks of a standing body of one kind ("" all): [{kind, pos (world), yaw (world)}]. "act" finds "act:help" as well.
func hooks_of(id: String, kind := "") -> Array:
	var out: Array = []
	if not _up.has(id):
		return out
	var n := node_of(id)
	var yaw := float((rows[id]["lie"] as Dictionary)["yaw"])
	for h: Dictionary in made_of(id)["hooks"]:
		if kind == "" or String(h["kind"]) == kind or String(h["kind"]).begins_with(kind + ":"):
			out.append({"kind": String(h["kind"]), "pos": n.global_transform * (h["pos"] as Vector3), "yaw": yaw + float(h.get("yaw", 0.0))})
	return out


## The acts of its card that can be done at the thing itself, near `pos`: [{id, choice, pos}].
func acts_near(pos: Vector3) -> Array:
	var out: Array = []
	for id: String in _up:
		if Vector2(pos.x, pos.z).distance_to((rows[id]["lie"] as Dictionary)["mid"]) > PoiBody.half_of(String(rows[id]["kind"])).length() + ACT_M:
			continue
		for h: Dictionary in hooks_of(id, "act"):
			var hp: Vector3 = h["pos"]
			if Vector2(hp.x - pos.x, hp.z - pos.z).length() <= ACT_M and absf(hp.y - pos.y) < 2.2:
				out.append({"id": id, "choice": String(h["kind"]).get_slice(":", 1), "pos": hp})
	return out


## Tests only: all that are to be grown are begun in one call, as before.
static var planted_all_at_once := false


func tend(eyes: Array[Vector3], hour: float, night: float) -> void:
	_night = night
	_hour = hour
	_wind = wind_now()
	var next := ""                                    # the nearest that is to be grown, now or anew
	var next_sp := {}
	var next_d := INF
	for id: String in rows:
		var r: Dictionary = rows[id]
		var d := _far_from(eyes, r["pos"])
		var seen := maxf(PoiBody.seen_m(String(r["kind"])), SOLID_M)
		if d > seen + PAST_M:
			if _up.has(id):
				_drop(id)
			continue
		if d < seen and not _busy.has(id):
			var sp := spec_for(id)
			if _up.has(id) and d < SOLID_M and int(_up[id]["sig"]) == _sig(sp) and not r.has("moved") and _ground_moved(r):
				r["moved"] = true                         # kept: `_ground_moved` says some of it a single time
			if (d < next_d or planted_all_at_once) and (not _up.has(id) or int(_up[id]["sig"]) != _sig(sp) or r.has("moved")):
				next = id
				next_sp = sp
				next_d = d
				if planted_all_at_once:
					_start(id, sp)
		if _up.has(id):
			_tend_one(id, d)
	if next != "" and not planted_all_at_once:
		_start(next, next_sp)                         # one a call, as one is set down a call: the ground and the colours are read for it here, up to 15 ms
	for id: String in _busy.keys():
		var b: Dictionary = _busy[id]
		if bool(b.get("done", false)) or WorkerThreadPool.is_task_completed(int(b["task"])):
			if not bool(b.get("done", false)):
				WorkerThreadPool.wait_for_task_completion(int(b["task"]))
				b["done"] = true
			if rows.has(id) and _would_shut_in(id, (b["out"] as Array)[0], eyes):
				continue                                 # when he has stepped out of it
			_busy.erase(id)
			if rows.has(id) and is_same(rows[id], b["row"]):      # it may have moved while it grew (CampRounds)
				_set_down(id, (b["out"] as Array)[0], int(b["sig"]))
			break                                     # one a call


## A body that comes and goes with the hour (row `bands`) is not exchanged round somebody who stands in it: its walls would close on him.
## (What an act changes is exchanged under his eyes: it is drawn so that he has room at the thing, PB4.)
func _would_shut_in(id: String, made: Dictionary, eyes: Array[Vector3]) -> bool:
	if not _up.has(id) or int((_up[id]["made"] as Dictionary).get("band", -1)) == int(made.get("band", -1)):
		return false
	var lie: Dictionary = rows[id]["lie"]
	var half := PoiBody.half_of(String(rows[id]["kind"]))
	for e in eyes:
		var q := PoiBody.turn(Vector2(e.x, e.z) - (lie["mid"] as Vector2), -float(lie["yaw"]))
		if absf(q.x) <= half.x and absf(q.y) <= half.y:
			return true
	return false


static func _far_from(eyes: Array[Vector3], at: Vector3) -> float:
	var d := INF
	for e in eyes:
		d = minf(d, Vector2(e.x - at.x, e.z - at.z).length())
	return d


## How the wind blows, 0 to 2.8 (AtmosphereRig tells the shaders; it leaves the number here as well).
static func wind_now() -> float:
	return float(Engine.get_meta(&"wind_strength", WIND_CALM))


## The weather over a place at the last look.
func sky_at(id: String) -> Dictionary:
	return _skies.get(id, PoiSky.MILD)


## What the body of a place is grown from as things stand (without its ground, which `_start` reads).
func spec_for(id: String) -> Dictionary:
	var r: Dictionary = rows[id]
	var more: Dictionary = state_of.call(id) if state_of.is_valid() else {}
	more["band"] = PoiBody.band_at(String(r["kind"]), _hour)
	more["story"] = id                                        # a den whose words say what it is dug under (BeastBody)
	more["sky"] = sky_of.call(id) if sky_of.is_valid() else PoiSky.MILD
	_skies[id] = more["sky"]
	more.merge(PoiBody.told(PoiBody.planned(r["row"])), true)
	var region: Variant = world.get(&"region") if is_instance_valid(world) else null
	if is_instance_valid(region) and is_instance_valid(region.design):       # what stands in the way of somebody's old journey is not set there
		more["rev"] = int(region.design.country_rev)
	return PoiBody.spec_of(String(r["kind"]), int(r["seed"]), String(r["biome"]), String(r["culture"]), more)


static func _sig(spec: Dictionary) -> int:
	var m: Dictionary = (spec["marks"] as Dictionary).duplicate()
	m["did"] = (m["did"] as Dictionary).keys()                    # that it was done, not how long ago
	return hash([spec["state"], m, spec["facts"], spec["cause"], spec["band"], PoiSky.sig(String(spec["kind"]), spec["sky"])])


func _y(x: float, z: float) -> float:
	if is_instance_valid(world) and world.has_method(&"natural_y_at"):       # DG: as the land was made: a body does not sink into the hole somebody dug beside it
		return float(world.call(&"natural_y_at", x, z))
	return float(world.call(&"ground_y_at", x, z)) if is_instance_valid(world) and world.has_method(&"ground_y_at") else terrain.height(x, z)


## Its floor, on the ground as it lies now: worldgen's own where it planned one, else PoiBody.floor_of (level) or the land at its middle (open).
func _floor(r: Dictionary) -> float:
	var lie: Dictionary = r["lie"]
	var row: Dictionary = r["row"]
	if not PoiBody.planned(row).is_empty():
		return float(PoiBody.planned(row)["y"])
	var mid: Vector2 = lie["mid"]
	if String(PoiBody.row(String(r["kind"])).get("lay", "level")) != "level":
		return _y(mid.x, mid.y)
	var half := PoiBody.half_of(String(r["kind"]))
	var hs := PackedFloat32Array()
	for j in 5:
		for i in 5:
			var q := mid + PoiBody.turn(Vector2((float(i) * 0.5 - 1.0) * half.x, (float(j) * 0.5 - 1.0) * half.y), float(lie["yaw"]))
			hs.append(_y(q.x, q.y))
	return PoiBody.floor_of(hs)


func _ground_moved(r: Dictionary) -> bool:
	if absf(_floor(r) - float(r.get("floor", INF))) > MOVED_M:
		return true
	# ... and the land round it: grown from afar its rim lay on a page still to come, read from the plan. Once all of it is there it is read
	# again, a single time, and grown anew where it differs (CT: after a load the hermit's bank was another than before).
	if bool(r.get("settled", false)) or not _all_live(r):
		return false
	r["settled"] = true
	var lie: Dictionary = r["lie"]
	var now := PoiBody.relief(String(r["kind"]), lie["mid"], float(lie["yaw"]), float(r["floor"]), _y)
	var then: PackedFloat32Array = r.get("relief", PackedFloat32Array())
	for i in now.size():
		if i >= then.size() or absf(now[i] - then[i]) > 0.001:
			return true
	# Its colours too: from afar the woods' floor is not known yet, only that there is ground.
	return visuals and _other_land(_tints(r), r.get("tint", PackedColorArray()))


## Is the land of another colour than the body was grown with? A shade's difference is not worth growing it again.
static func _other_land(a: PackedColorArray, b: PackedColorArray) -> bool:
	if a.size() != b.size():
		return true
	var d := 0.0
	for i in a.size():
		d += absf(a[i].r - b[i].r) + absf(a[i].g - b[i].g) + absf(a[i].b - b[i].b)
	return not a.is_empty() and d / float(a.size()) > 0.02


## Is the ground itself there under all of a body and its bank, not only its plan?
func _all_live(r: Dictionary) -> bool:
	if not is_instance_valid(world) or not world.has_method(&"ground_live_at"):
		return true
	var lie: Dictionary = r["lie"]
	var h := PoiBody.half_of(String(r["kind"])) + Vector2.ONE * PoiBody.RELIEF_PAST_M
	for q: Vector2 in [Vector2.ZERO, h, -h, Vector2(h.x, -h.y), Vector2(-h.x, h.y)]:
		var w := (lie["mid"] as Vector2) + PoiBody.turn(q, float(lie["yaw"]))
		if not bool(world.call(&"ground_live_at", w.x, w.y)):
			return false
	return true


func _start(id: String, spec: Dictionary) -> void:
	var r: Dictionary = rows[id]
	r.erase("moved")
	var lie: Dictionary = r["lie"]
	r["floor"] = _floor(r)
	var sig := _sig(spec)
	spec["relief"] = PoiBody.relief(String(r["kind"]), lie["mid"], float(lie["yaw"]), float(r["floor"]), _y)
	if visuals:
		spec["tint"] = _tints(r)
	spec["land_mat"] = _land_mat(r)
	if visuals and bool(PoiBody.row(String(r["kind"])).get("rock", false)):
		PoiBody.RockBody.M.ensure_tables()
		spec["yaw"] = float(lie["yaw"])
		spec["country_rock"] = _ground_material(lie["mid"]) != null
	r["relief"] = spec["relief"]
	r["tint"] = spec.get("tint", PackedColorArray())
	r["settled"] = _all_live(r)
	var out: Array = [{}]
	_busy[id] = {"task": WorkerThreadPool.add_task(_grow.bind(spec, visuals, out), false, "place body"), "out": out, "sig": sig, "row": r}


## What the land is made of round a body (VoxelTerrainField.Mat): what most of its rim lies on, ways and yards aside.
func _land_mat(r: Dictionary) -> int:
	if not is_instance_valid(world) or not world.has_method(&"natural_mat_at"):
		return 0
	var lie: Dictionary = r["lie"]
	var h := PoiBody.half_of(String(r["kind"])) + Vector2.ONE * 3.0
	var n := {}
	var best := 0
	for k in 16:
		var a := Vector2.from_angle(TAU * float(k) / 16.0)
		var q := (lie["mid"] as Vector2) + PoiBody.turn(Vector2(clampf(a.x * 1.5, -1.0, 1.0) * h.x, clampf(a.y * 1.5, -1.0, 1.0) * h.y), float(lie["yaw"]))
		var mt := int(world.call(&"natural_mat_at", q.x, q.y))
		if mt in [0, 1, 2, 3, VoxelTerrainField.Mat.SAND, VoxelTerrainField.Mat.MOSS, VoxelTerrainField.Mat.SCREE, VoxelTerrainField.Mat.GRAVEL]:
			n[mt] = int(n.get(mt, 0)) + 1
			if int(n[mt]) > int(n.get(best, 0)):
				best = mt
	return best


## The colours the country draws its ground in there (none where the world has no such look: Belorgard, a stage).
func _tints(r: Dictionary) -> PackedColorArray:
	if not is_instance_valid(world) or not world.has_method(&"ground_mat_at"):
		return PackedColorArray()
	var region: Variant = world.get(&"region")
	var look: RegionBiomeLook = (region as Object).get(&"look") if is_instance_valid(region) else null
	if not is_instance_valid(look):
		return PackedColorArray()
	return PoiBody.tints(String(r["kind"]), r["lie"]["mid"], float(r["lie"]["yaw"]), func(x: float, z: float) -> Color:
		return look.ground_colour(x, _y(x, z), z, int(world.call(&"natural_mat_at" if world.has_method(&"natural_mat_at") else &"ground_mat_at", x, z)) * 4 + 1, false))


static func _grow(spec: Dictionary, p_visuals: bool, out: Array) -> void:
	spec["cover"] = true
	var made := PoiBody.make(spec, p_visuals)
	made["shape"] = shape_of(made["faces"])
	for p: Dictionary in made["parts"]:
		p["shape"] = shape_of(p["faces"])
	out[0] = made


static func shape_of(faces: PackedVector3Array) -> ConcavePolygonShape3D:
	if faces.is_empty():
		return null
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	return s


func _set_down(id: String, made: Dictionary, sig: int) -> void:
	var t0 := Time.get_ticks_usec()
	var turned := {}
	if _up.has(id):
		for p: Dictionary in _up[id]["parts"]:
			turned[p["id"]] = {"ang": p["ang"], "toll": p.get("toll", 0.0)}
		_drop(id)
	var r: Dictionary = rows[id]
	var lie: Dictionary = r["lie"]
	var mid: Vector2 = lie["mid"]
	var mats := _mats()
	var u := build(made, visuals, mats[0], mats[1], PoiBody.seen_m(String(r["kind"])), mats[2])
	var node: Node3D = u["node"]
	node.name = "Body_%s" % String(r["kind"])
	add_child(node)
	node.global_transform = Transform3D(Basis(Vector3.UP, float(lie["yaw"])), Vector3(mid.x, float(r["floor"]) + LIFT_M, mid.y))
	var free: OwnGround = made.get("free")
	if free != null:                                             # no ground of its own: only where the grass may come up beside it
		free.mid = mid
		free.yaw = float(lie["yaw"])
		OwnGround.lay(id, free)
	var own: OwnGround = made.get("own")
	if own != null:
		own.mid = mid
		own.yaw = float(lie["yaw"])
		own.floor_y = float(r["floor"]) + LIFT_M
		OwnGround.lay(id, own)
		_out_of_the_ground(own)
		var sm: ArrayMesh = made.get("skin")
		if sm != null:
			var mi := MeshInstance3D.new()
			mi.name = "OwnGround"
			mi.mesh = sm
			mi.material_override = _ground_material(mid)
			mi.visibility_range_end = maxf(PoiBody.seen_m(String(r["kind"])), NEAR_M)
			node.add_child(mi)
	for q in (made.get("rock", []) as Array).size():             # its living rock: the hill's stone (the mesh lies in the world's axes)
		var rm: ArrayMesh = made["rock"][q]
		if rm == null:
			continue
		var ri := MeshInstance3D.new()
		ri.name = "Rock" if q == 0 else "RockFar"
		ri.mesh = rm
		ri.material_override = _ground_material(mid)
		ri.basis = Basis(Vector3.UP, -float(lie["yaw"]))
		if q == 0:
			ri.visibility_range_end = NEAR_M
			ri.visibility_range_end_margin = FADE_M
		else:
			ri.visibility_range_begin = NEAR_M
			ri.visibility_range_begin_margin = FADE_M
			ri.visibility_range_end = maxf(PoiBody.seen_m(String(r["kind"])), NEAR_M + 1.0)
			ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ri)
	for p: Dictionary in u["parts"]:
		p["ang"] = float((turned.get(p["id"], {}) as Dictionary).get("ang", 0.0))
		p["toll"] = float((turned.get(p["id"], {}) as Dictionary).get("toll", 0.0))
	if visuals and made.has("sod"):                             # the country's grass grows on it
		var g: Dictionary = made["sod"]
		var xf := node.global_transform
		var rect := Rect2(Vector2(xf.origin.x, xf.origin.z), Vector2.ZERO)
		var a: Vector2 = g["at"]
		for q: Vector2 in [a, -a, Vector2(a.x, -a.y), Vector2(-a.x, a.y)]:
			var w := xf * Vector3(q.x, 0.0, q.y)
			rect = rect.expand(Vector2(w.x, w.z))
		GroundCarpet.sods[id] = {"rect": rect, "inverse": xf.affine_inverse(), "grid": g}
		GroundCarpet.sods_n += 1
	var bs: Array = PoiBody.row(String(r["kind"])).get("beasts", [])
	if visuals and not bs.is_empty():
		var si := StandIns.make(self, "Beasts")
		si.host = get_parent()
		si.reparent(node, false)
		for b: Dictionary in bs:
			for h: Dictionary in made["hooks"]:
				if String(h["kind"]) == String(b["hook"]):
					si.beast(String(b["species"]), node.global_transform * (h["pos"] as Vector3), float(lie["yaw"]) + float(h.get("yaw", 0.0)), String(b.get("clip", "stand")), absi(hash(h["pos"])))
	u["made"] = made
	u["sig"] = sig
	u["people"] = []
	u["spots"] = {}
	_up[id] = u
	stats["built"] = int(stats["built"]) + 1
	stats["faces"] = maxi(int(stats["faces"]), (made["faces"] as PackedVector3Array).size() / 3)
	stats["make_ms_max"] = maxf(float(stats["make_ms_max"]), float(made["ms"]))
	stats["set_ms_max"] = maxf(float(stats["set_ms_max"]), float(Time.get_ticks_usec() - t0) / 1000.0)


func _mats() -> Array:
	var ow: Variant = world.get(&"overworld") if is_instance_valid(world) else null
	if visuals and ow is Object and is_instance_valid(ow):
		return [(ow as Object).call(&"material"), (ow as Object).call(&"glow_material"), (ow as Object).call(&"tree_material")]
	return [null, null, null]


## Whoever stood on the bare land where a place's ground now lies (a journey just loaded, a horse left there, a beast) stands on it.
func _out_of_the_ground(own: OwnGround, land := _y) -> void:
	var r := own.rect()
	var box := BoxShape3D.new()
	box.size = Vector3(r.size.x, 12.0, r.size.y)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, Vector3(own.mid.x, own.floor_y, own.mid.y))
	q.collision_mask = 0xFFFFFFFF
	for a: Node3D in get_tree().get_nodes_in_group(&"rig_actors"):
		_lift(a, own, land)
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 256):
		if hit["collider"] is CharacterBody3D:
			_lift(hit["collider"], own, land)


func _lift(a: Node3D, own: OwnGround, land: Callable) -> void:
	if not a.is_inside_tree() or a.get_world_3d() != get_world_3d():
		return
	var at := a.global_position
	var y := own.world_y(at.x, at.z)
	if not own.world_under(at) and at.y < y - 0.02 and at.y > float(land.call(at.x, at.z)) - 0.6:
		a.global_position.y = y + 0.03
		stats["lifted"] = int(stats.get("lifted", 0)) + 1


## The ground's own material where a body stands: the country's, or Belorgard's.
func _ground_material(at: Vector2) -> Material:
	var ow: Variant = world.get(&"overworld") if is_instance_valid(world) else null
	var region: Variant = world.get(&"region") if is_instance_valid(world) else null
	if is_instance_valid(region) and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(at):
		var pm: Variant = (region as Object).get(&"_page_mat")
		if pm is Material:
			return pm as Material
	return (ow as Object).call(&"home_ground_material") if ow is Object and is_instance_valid(ow) else null


## The node of a grown body: near and far mesh, walls, parts, lamps. The studio builds with it too.
static func build(made: Dictionary, p_visuals: bool, mat: Material, glow: Material, seen: float, fine: Material = null) -> Dictionary:
	var node := Node3D.new()
	var out := {"node": node, "parts": [], "lights": [], "flames": [], "body": null}
	var body := StaticBody3D.new()
	body.name = "Walls"
	node.add_child(body)
	out["body"] = body
	_wall(body, made, Transform3D.IDENTITY)
	Green.stand(node, made.get("plants", []), made.get("ribbons", []), fine, p_visuals, seen)
	if p_visuals:
		_meshes(node, made, fine if bool(made.get("fine", false)) and fine != null else mat, glow, seen)
		for what: String in AIR:
			var at := PackedVector3Array()
			for h: Dictionary in made["hooks"]:
				if String(h["kind"]) == what or String(h["kind"]).begins_with(what + ":"):
					at.append(h["pos"])
			if not at.is_empty():
				node.add_child(air(what, at, seen))
		for f: Dictionary in made["flames"]:                    # PoiCanvas.flame: a fire burns, it does not only light (DG)
			var fl := VoxelFlame.new()
			fl.size = float(f["size"])
			fl.position = f["pos"]
			fl.visibility_range_end = FLAME_M
			node.add_child(fl)
			(out["flames"] as Array).append(fl)
		for l: Dictionary in made["lights"]:
			var om := OmniLight3D.new()
			om.light_color = l["color"]
			om.omni_range = float(l["range"])
			om.light_energy = 0.0
			om.visible = false
			om.distance_fade_enabled = true
			om.distance_fade_begin = light_seen(float(l["range"]))
			om.distance_fade_length = 15.0
			node.add_child(om)
			om.position = l["pos"]
			(out["lights"] as Array).append({"light": om, "energy": float(l["energy"]), "seen": light_seen(float(l["range"]))})
	for p: Dictionary in made["parts"]:
		var hub := Node3D.new()
		hub.name = "Part_" + String(p["id"])
		node.add_child(hub)
		hub.transform = part_rest(p)
		var spin := Node3D.new()
		hub.add_child(spin)
		if p_visuals and bool(p.get("node", false)):
			var made_node: Variant = (p["script"] as GDScript).call(&"node_part", String(p["id"]), p["spec"])
			if made_node is Node3D:
				spin.add_child(made_node as Node3D)
		elif p_visuals:
			_meshes(spin, p, mat, glow, seen)
		_wall(body, p, part_rest(p))
		(out["parts"] as Array).append({"node": spin, "id": String(p["id"]), "p": p, "ang": 0.0})
	return out


## What rises there, at the hooks of these names: how high (metres), its shade (less or more than the sky's own light).
const FLAME_M := 90.0                    # beyond it the light of a fire says enough
const AIR := {"smoke": [7.0, 0.66], "steam": [4.5, 0.93]}
const PUFFS := 22

## The game's own chimney smoke (voxel_smoke.gdshader: it leans with the wind, opens and thins) for all of one body's fires or vents.
static func air(what: String, at: PackedVector3Array, seen: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/grammar/voxel_smoke.gdshader")
	var g := float(AIR[what][1])
	sm.set_shader_parameter(&"rise", float(AIR[what][0]))
	sm.set_shader_parameter(&"tint", Color(g, g, g))
	quad.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = at.size() * PUFFS
	for i in mm.instance_count:
		var k := i % PUFFS
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i / PUFFS]))
		mm.set_instance_custom_data(i, Color(float(k) / float(PUFFS) + VoxelVolume.hash3(i, 5, 1) * 0.1, 0.8 + 0.4 * VoxelVolume.hash3(i, 9, 1), VoxelVolume.hash3(i, 13, 1), VoxelVolume.hash3(k, i, 17)))
	var mi := MultiMeshInstance3D.new()
	mi.name = what.capitalize()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 30, 60))
	mi.visibility_range_end = seen
	return mi


## How far off a lamp still lights what is round it: a candle LIGHT_M, a lighthouse's fire as far as its body is drawn near.
static func light_seen(reach: float) -> float:
	return clampf(reach * 9.0, LIGHT_M, 420.0)


static func part_rest(p: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(p.get("yaw", 0.0))), p["at"])


static func _wall(body: StaticBody3D, made: Dictionary, x: Transform3D) -> void:
	var sh: Shape3D = made.get("shape", null)
	if sh == null and not (made["faces"] as PackedVector3Array).is_empty():
		sh = shape_of(made["faces"])
	if sh != null:
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.transform = x
		body.add_child(cs)


static func _meshes(node: Node3D, made: Dictionary, mat: Material, glow: Material, seen: float) -> void:
	for w: String in ["mesh", "far"]:
		var m: ArrayMesh = made[w]
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Near" if w == "mesh" else "Far"
		mi.mesh = m
		for si in m.get_surface_count():
			var named := m.surface_get_name(si)
			mi.set_surface_override_material(si, glow if named == "glow" else (PoiBody.Water.material() if named == "water" else mat))
		if bool(made.get("fine", false)):
			mi.set_instance_shader_parameter(&"tree_like", 2.0)      # nature's own pieces: the woods' material, no crown to cut
		if w == "mesh":
			mi.visibility_range_end = NEAR_M
			mi.visibility_range_end_margin = FADE_M
		else:
			mi.visibility_range_begin = NEAR_M
			mi.visibility_range_begin_margin = FADE_M
			mi.visibility_range_end = maxf(seen, NEAR_M + 1.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)


# ------------------------------------------------------------------ what lives there

func _tend_one(id: String, d: float) -> void:
	var u: Dictionary = _up[id]
	var on := d < SOLID_M
	var body: StaticBody3D = u["body"]
	if (body.collision_layer != 0) != on:
		body.collision_layer = 1 if on else 0
	var dead := _tend_flames(id, u) if on else []
	for l: Dictionary in u["lights"]:
		var om: OmniLight3D = l["light"]
		om.visible = _night > 0.02 and d < float(l["seen"]) + 20.0 and not _out_of_fire(om, dead)
		om.light_energy = float(l["energy"]) * _night
	_tend_people(id, u, d)


## Cloud WE: an open fire of the place goes down while rain or snow falls on it, and burns again after it. One under a roof burns on, and so does
## one that is somebody's duty (a lighthouse: the row's `stays`). Returns those that are out: their light goes with them (_out_of_fire).
func _tend_flames(id: String, u: Dictionary) -> Array:
	var out: Array = []
	var sky := sky_at(id)
	var burns := not bool(sky["acts"]) or bool(PoiSky.row(String(rows[id]["kind"])).get("stays", false)) or WeShelter.fire_burns(String(sky["state"]))
	u["stood"] = int(u.get("stood", 0)) + 1              # its walls are in the physics a look or two after they are set down: asked at once, every roof was none
	for fl: Node3D in u["flames"]:
		if not burns and not fl.has_meta(&"dry"):
			if not fl.is_inside_tree() or int(u["stood"]) < 4:
				continue
			fl.set_meta(&"dry", WeShelter.over(fl.get_world_3d().direct_space_state, fl.global_position + Vector3(0.0, 0.1 - WeShelter.HEAD_M + 0.6, 0.0)))
		fl.visible = burns or bool(fl.get_meta(&"dry"))
		if not fl.visible:
			out.append(fl)
	return out


## Whether light `om` is the light of one of these fires.
static func _out_of_fire(om: OmniLight3D, dead: Array) -> bool:
	return dead.any(func(f: Node3D) -> bool: return f.position.distance_to(om.position) < 1.6)


## Somebody is at work there: an hour of its people's, and it is no ruin.
func working(id: String) -> bool:
	return _hour >= 6.0 and _hour < 19.5 and String((_up[id]["made"] as Dictionary).get("state", "intact")) not in ["ruined", "abandoned"]


## Whoever belongs to a place wears what is worn in that people's land, not in the town he last walked in.
static func dressed(look: Dictionary, people: String) -> Dictionary:
	return look if look.has("culture") or people in ["", "goblin_warren"] else look.merged({"culture": StringName(people)})      # theme-lint: ok (a palette role, or the name of a form)


func _tend_people(id: String, u: Dictionary, d: float) -> void:
	var r: Dictionary = rows[id]
	var made: Dictionary = u["made"]
	for w: Dictionary in PoiBody.row(String(r["kind"])).get("people", []):
		var pid := "%s/%s" % [id, String(w["hook"])]
		var hs: Array = w.get("hours", [6.0, 19.5])
		var here := d < PEOPLE_M and not PoiSky.gone_in(String(r["kind"]), sky_at(id)) and hour_in(_hour, float(hs[0]), float(hs[1])) and String(made.get("state", "intact")) in (w.get("states", ["intact", "occupied"]) as Array) \
				and (not w.has("mark") or bool((made.get("marks", {}) as Dictionary).get(String(w["mark"]), false))) \
				and int(elsewhere.get(pid, 0)) < Time.get_ticks_msec()
		if here and not (u["people"] as Array).has(pid):
			var at := hooks_of(id, String(w["hook"]))
			if at.is_empty():
				continue
			if _people == null:
				_people = StandIns.make(self, "BodyPeople")
				_people.host = get_parent()
			_people.person(pid, dressed(w.get("look", {}), String(r.get("culture", ""))), at[0]["pos"], float(at[0]["yaw"]), StringName(String(w.get("does", "idle_look"))), StringName(String(w.get("holds", ""))))
			(u["people"] as Array).append(pid)
			(u["spots"] as Dictionary)[pid] = {"pos": at[0]["pos"], "yaw": float(at[0]["yaw"]), "role": String((w.get("look", {}) as Dictionary).get("role", "")),
				"age": String((w.get("look", {}) as Dictionary).get("age_band", "adult")), "still": String(w.get("does", "")) in ["sleep", "lie", "doze"]}
		elif not here and (u["people"] as Array).has(pid):
			_people.drop_person(pid)
			(u["people"] as Array).erase(pid)
			(u["spots"] as Dictionary).erase(pid)
			fright.drop(pid)


## All who stand there have run from a beast: nobody to call on.
func deserted(id: String) -> bool:
	var spots: Dictionary = _up[id]["spots"] if _up.has(id) else {}
	return not spots.is_empty() and spots.keys().all(func(pid: String) -> bool: return fright.away(pid))


## Cloud WE: each of them minds the beasts of the wild for himself (StayingFright), and comes back to his work.
func _tend_fright(dt: float) -> void:
	if _people == null:
		return
	fright.lv = get_parent()
	fright.tick(dt)
	var held := fright.lv.has_method(&"_is_any_modal_open") and bool(fright.lv.call(&"_is_any_modal_open"))
	for id: String in _up:
		var spots: Dictionary = _up[id]["spots"]
		for pid: String in spots:
			var s: Dictionary = spots[pid]
			fright.mind(pid, [s], held)
			_people.lead(pid, fright.at(pid, 0), s["pos"], float(s["yaw"]))


## Is `h` in the hours from `a` to `b` (past midnight when b is less)?
static func hour_in(h: float, a: float, b: float) -> bool:
	return h >= a and h < b if a <= b else h >= a or h < b


## Who stands there now: the ids of its people (tests).
func people_of(id: String) -> Array:
	return (_up[id]["people"] as Array) if _up.has(id) else []


func _process(dt: float) -> void:
	_t += dt
	_tend_fright(dt)
	for id: String in _up:
		var parts: Array = _up[id]["parts"]
		if not parts.is_empty():
			move_parts(parts, dt, _t, _wind, _hour, working(id), PoiSky.still(String(rows[id]["kind"]), sky_at(id)))


## An act was just done at `id`: what is to answer it does (a bell tolls and dies away; a gate goes to its new place when the body is
## grown again with the act in its spec).
func answer(id: String, choice: String) -> void:
	for q: Dictionary in (_up[id]["parts"] as Array) if _up.has(id) else []:
		if String((q["p"] as Dictionary).get("on", "")) == choice and String((q["p"] as Dictionary).get("motion", "")) == "toll":
			q["toll"] = 1.0


static func move_parts(parts: Array, dt: float, t: float, wind: float, hour: float, at_work: bool, held := false) -> void:
	for q: Dictionary in parts:
		var p: Dictionary = q["p"]
		var day := hour_in(DayLight.sun_hour(hour), 6.0, 19.5)
		var when := String(p.get("when", "always"))
		var on := when == "always" or (when == "day" and day) or (when == "night" and not day) or (when == "work" and at_work)
		if held and String(p.get("motion", "still")) in ["wind", "turn"]:       # tied down, or frozen in
			on = false
		var rate := float(p.get("rate", 1.0))
		var n: Node3D = q["node"]
		var axis: Vector3 = (p.get("axis", Vector3.UP) as Vector3).normalized()
		if p.has("shown"):                                     # lights that are only there by night, steam only by day
			n.visible = day if String(p["shown"]) == "day" else not day
		match String(p.get("motion", "still")):
			"wind":
				q["speed"] = move_toward(float(q.get("speed", 0.0)), rate * wind if on else 0.0, dt * 0.35)       # heavy: it gathers and it runs down
				q["ang"] = wrapf(float(q["ang"]) + float(q["speed"]) * dt, -PI, PI)
				n.basis = Basis(axis, float(q["ang"]))
			"turn":
				if on:
					q["ang"] = wrapf(float(q["ang"]) + rate * dt, -PI, PI)
				n.basis = Basis(axis, float(q["ang"]))
			"sway":
				n.basis = Basis(axis, float(p.get("amp", 0.1)) * minf(wind, 1.6) * sin(t * rate) if on else 0.0)
			"toll":                                            # swings when its act is done, and dies away in some twenty seconds
				q["toll"] = maxf(float(q.get("toll", 0.0)) - dt / 20.0, 0.0)
				n.basis = Basis(axis, float(p.get("amp", 0.5)) * float(q["toll"]) * sin(t * rate * 2.6))
			"gate":                                            # goes `travel` metres along its axis while `open`
				q["ang"] = move_toward(float(q["ang"]), float(p.get("travel", 1.0)) if bool(p.get("open", false)) else 0.0, dt * 0.4 * maxf(rate, 0.1))
				n.position = axis * float(q["ang"])
			"flow":                                            # runs along its axis and begins again: `travel` is where its pattern repeats
				q["ang"] = fposmod(float(q["ang"]) + (rate * dt if on else 0.0), maxf(float(p.get("travel", 1.0)), 0.01))
				n.position = axis * float(q["ang"])
			"bob":
				n.position = axis * (float(p.get("amp", 0.1)) * sin(t * rate) if on else 0.0)


func _drop(id: String) -> void:
	var u: Dictionary = _up[id]
	for pid: String in u["people"]:
		_people.drop_person(pid)
		fright.drop(pid)
	OwnGround.lift(id)
	(u["node"] as Node).queue_free()
	_up.erase(id)
	if GroundCarpet.sods.erase(id):
		GroundCarpet.sods_n += 1
	stats["dropped"] = int(stats["dropped"]) + 1


func _exit_tree() -> void:
	for up: String in _up:
		OwnGround.lift(up)
	for id: String in _busy:
		if not bool((_busy[id] as Dictionary).get("done", false)):
			WorkerThreadPool.wait_for_task_completion(int((_busy[id] as Dictionary)["task"]))
	_busy.clear()
