class_name PoiBodyStand
extends Node3D
## The bodies of the kinds of place (PoiBody) standing in the world. ValleyPlaces owns it: `setup` once a world, `set_rows` when its
## places are planned anew, `tend` twice a second. A body is grown on a worker when a player comes within its `seen` (what a card did,
## the weather of its state and the ground under it are in its spec, so a change grows it again and it is exchanged in one frame);
## near by its own mesh is drawn, past NEAR_M the half-metre one, past `seen` none. It is solid within SOLID_M, with or without a
## display. What moves turns with the wind or while somebody works there; its people keep their hours.

const PlaceFolk := preload("res://people/place_folk.gd")
const PlaceWays := preload("res://world/pois/bodies/place_ways.gd")
const PlaceHerd := preload("res://world/pois/bodies/place_herd.gd")

const NEAR_M := 110.0
const FADE_M := 12.0
const SOLID_M := 160.0
const PAST_M := 50.0                     # it is let go this far past its sight
const PARTS_M := 260.0                   # its wheels and sails turn within this
const LIGHT_M := 60.0
const PEOPLE_M := 90.0
const UNSEEN_M := 30.0                   # nobody appears or is gone nearer than this to a player's eyes
const TALK_M := 2.8                      # as in town (ResidentTalk.TALK_REACH_M); the test holds the two together
const LEAP_H := 0.4                      # the hour went further than this between two looks: they are where they would be by now
const ACT_M := 1.7                       # an `act` hook takes the key this near
const FRONT := "front"                   # the spot every body has: where one comes onto its ground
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
var folk_of := Callable()                # (place id) -> {day, folk: what happened to its people}: ValleyPlaces.body_folk
var _up: Dictionary = {}                 # id -> {node, body, made, parts: [{node, p, ang}], lights: [{light, energy}], people}
var _busy: Dictionary = {}               # id -> {task, out: Array, sig}
var _people: StandIns = null
var _night := 0.0
var _hour := 12.0
var _eyes: Array[Vector3] = []
var _leapt := false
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
	if kind == FRONT:
		return [{"kind": FRONT, "pos": n.global_transform * (made_of(id)["ways"] as PlaceWays).front, "yaw": yaw}]
	for h: Dictionary in made_of(id)["hooks"]:
		if kind == "" or String(h["kind"]) == kind or String(h["kind"]).begins_with(kind + ":"):
			out.append({"kind": String(h["kind"]), "pos": n.global_transform * (h["pos"] as Vector3), "yaw": yaw + float(h.get("yaw", 0.0))})
	return out


## Its beasts as they stand now: [{hook, pos, yaw, clip}].
func beasts_of(id: String) -> Array:
	return (_up[id] as Dictionary).get("beasts", []) if _up.has(id) else []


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


func tend(eyes: Array[Vector3], hour: float, night: float) -> void:
	_night = night
	_leapt = absf(wrapf(hour - _hour, -12.0, 12.0)) > LEAP_H
	_hour = hour
	_eyes = eyes
	_wind = wind_now()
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
			if not _up.has(id) or int(_up[id]["sig"]) != _sig(sp) or (d < SOLID_M and _ground_moved(r)):
				_start(id, sp)
		if _up.has(id):
			_tend_one(id, d)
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
	var lie: Dictionary = r["lie"]
	r["floor"] = _floor(r)
	var sig := _sig(spec)
	spec["relief"] = PoiBody.relief(String(r["kind"]), lie["mid"], float(lie["yaw"]), float(r["floor"]), _y)
	if visuals:
		spec["tint"] = _tints(r)
	r["relief"] = spec["relief"]
	r["tint"] = spec.get("tint", PackedColorArray())
	r["settled"] = _all_live(r)
	var out: Array = [{}]
	_busy[id] = {"task": WorkerThreadPool.add_task(_grow.bind(spec, visuals, out), false, "place body"), "out": out, "sig": sig, "row": r}


## The colours the country draws its ground in there (none where the world has no such look: Belorgard, a stage).
func _tints(r: Dictionary) -> PackedColorArray:
	if not is_instance_valid(world) or not world.has_method(&"ground_mat_at"):
		return PackedColorArray()
	var region: Variant = world.get(&"region")
	var look: RegionBiomeLook = (region as Object).get(&"look") if is_instance_valid(region) else null
	if not is_instance_valid(look):
		return PackedColorArray()
	return PoiBody.tints(String(r["kind"]), r["lie"]["mid"], float(r["lie"]["yaw"]), func(x: float, z: float) -> Color:
		return look.ground_colour(x, _y(x, z), z, int(world.call(&"ground_mat_at", x, z)) * 4 + 1, false))


static func _grow(spec: Dictionary, p_visuals: bool, out: Array) -> void:
	spec["cover"] = true
	spec["keep_canvas"] = true
	var made := PoiBody.make(spec, p_visuals)
	var beasts := not (PoiBody.row(String(spec["kind"])).get("beasts", []) as Array).is_empty()
	if beasts or PlaceFolk.has_people(String(spec["kind"])):
		PlaceWays.settle(made["canvas"], made["land"], made["hooks"])
	if PlaceFolk.has_people(String(spec["kind"])):
		made["ways"] = PlaceWays.new(String(spec["kind"]), made["canvas"], made["land"])       # the canvas is his from here on
	made.erase("canvas")
	made.erase("land")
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
	var had := {}
	var had_herd: PlaceHerd = _up[id].get("herd") if _up.has(id) else null
	if _up.has(id):
		had = {"people": _up[id]["people"], "folk": _up[id]["folk"], "met": _up[id].get("met", false)}
		if PlaceFolk.has_kind(String(rows[id]["kind"])):
			_up[id]["people"] = []                               # its people stay when it is grown again round them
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
	for p: Dictionary in u["parts"]:
		p["ang"] = float((turned.get(p["id"], {}) as Dictionary).get("ang", 0.0))
		p["toll"] = float((turned.get(p["id"], {}) as Dictionary).get("toll", 0.0))
	var bs: Array = PoiBody.row(String(r["kind"])).get("beasts", [])
	var herd: PlaceHerd = null
	if PlaceHerd.wanted(bs):
		if String(made.get("state", "intact")) in ["ruined", "abandoned"]:
			bs = []                                              # nobody is left who kept them
		else:
			herd = PlaceHerd.new()
			herd.mid = mid
			herd.yaw = float(lie["yaw"])
			herd.half = PoiBody.half_of(String(r["kind"]))
			herd.floor_y = node.global_position.y
			herd.terrain = terrain
			if made.get("ways") != null:
				herd.floor_of = (made["ways"] as PlaceWays).floor_at
			herd.way_of = _way_at.bind(id)
			u["herd"] = herd
	u["beasts"] = []
	if not bs.is_empty():
		var si: StandIns = null
		if visuals:
			si = StandIns.make(self, "Beasts")
			si.host = get_parent()
			si.reparent(node, false)
		for b: Dictionary in bs:
			for h: Dictionary in made["hooks"]:
				if String(h["kind"]) == String(b["hook"]):
					var bp := node.global_transform * (h["pos"] as Vector3)
					if h.get("on_land", false):
						bp.y = _y(bp.x, bp.z)
					var by := float(lie["yaw"]) + float(h.get("yaw", 0.0))
					var rec := si.beast(String(b["species"]), bp, by, String(b.get("clip", "stand")), absi(hash(h["pos"]))) if si != null else {}
					if rec.is_empty():
						rec = {"pos": bp, "at": bp, "yaw": by, "clip": String(b.get("clip", "stand"))}
					rec["hook"] = String(h["kind"])
					(u["beasts"] as Array).append(rec)
					if herd != null:
						herd.add(b, bp, by, rec)
	u["made"] = made
	u["sig"] = sig
	u["people"] = []
	u["folk"] = {}
	if PlaceFolk.has_kind(String(r["kind"])):
		u.merge(had, true)
	_up[id] = u
	if herd != null:
		for b: Dictionary in bs:
			var g := String((b.get("out", {}) as Dictionary).get("gate", ""))
			if g != "" and not hooks_of(id, g).is_empty():
				herd.gate = hooks_of(id, g)[0]["pos"]
		if made.get("ways") != null:
			herd.front = hooks_of(id, FRONT)[0]["pos"]
		herd.take_over(had_herd)
	stats["built"] = int(stats["built"]) + 1
	stats["faces"] = maxi(int(stats["faces"]), (made["faces"] as PackedVector3Array).size() / 3)
	stats["make_ms_max"] = maxf(float(stats["make_ms_max"]), float(made["ms"]))
	stats["set_ms_max"] = maxf(float(stats["set_ms_max"]), float(Time.get_ticks_usec() - t0) / 1000.0)


func _mats() -> Array:
	var ow: Variant = world.get(&"overworld") if is_instance_valid(world) else null
	if visuals and ow is Object and is_instance_valid(ow):
		return [(ow as Object).call(&"material"), (ow as Object).call(&"glow_material"), (ow as Object).call(&"tree_material")]
	return [null, null, null]


## The node of a grown body: near and far mesh, walls, parts, lamps. The studio builds with it too.
static func build(made: Dictionary, p_visuals: bool, mat: Material, glow: Material, seen: float, fine: Material = null) -> Dictionary:
	var node := Node3D.new()
	var out := {"node": node, "parts": [], "lights": [], "flames": [], "body": null}
	var body := StaticBody3D.new()
	body.name = "Walls"
	node.add_child(body)
	out["body"] = body
	_wall(body, made, Transform3D.IDENTITY)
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
			mi.set_surface_override_material(si, glow if m.surface_get_name(si) == "glow" else mat)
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
	if u.has("herd") and d < SOLID_M:
		var herd: PlaceHerd = u["herd"]
		herd.tend(_hour, _leapt or d > PEOPLE_M, func(kind: String) -> Array: return hooks_of(id, kind),
			((u["made"] as Dictionary).get("marks", {}) as Dictionary).get("did", {}))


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


func _tend_people(id: String, u: Dictionary, d: float) -> void:
	var r: Dictionary = rows[id]
	var made: Dictionary = u["made"]
	if PlaceFolk.has_kind(String(r["kind"])):
		_tend_folk(id, u, d)
		return
	for w: Dictionary in PoiBody.row(String(r["kind"])).get("people", []):
		var pid := "%s/%s" % [id, String(w["hook"])]
		var hs: Array = w.get("hours", [6.0, 19.5])
		var here := d < PEOPLE_M and not PoiSky.gone_in(String(r["kind"]), sky_at(id)) and hour_in(_hour, float(hs[0]), float(hs[1])) and String(made.get("state", "intact")) in (w.get("states", ["intact", "occupied"]) as Array) \
				and (not w.has("mark") or bool((made.get("marks", {}) as Dictionary).get(String(w["mark"]), false)))
		if here and not (u["people"] as Array).has(pid):
			var at := hooks_of(id, String(w["hook"]))
			if at.is_empty():
				continue
			if _people == null:
				_people = StandIns.make(self, "BodyPeople")
				_people.host = get_parent()
			_people.person(pid, w.get("look", {}), at[0]["pos"], float(at[0]["yaw"]), StringName(String(w.get("does", "idle_look"))), StringName(String(w.get("holds", ""))))
			(u["people"] as Array).append(pid)
		elif not here and (u["people"] as Array).has(pid):
			_people.drop_person(pid)
			(u["people"] as Array).erase(pid)


## The folk of the place (PlaceFolk) at their hour's spots. Whoever comes up finds them where they are by now; while he looks on they
## walk from one to the next, and go in or away where he does not see them end.
func _tend_folk(id: String, u: Dictionary, d: float) -> void:
	var r: Dictionary = rows[id]
	var made: Dictionary = u["made"]
	var folk: Dictionary = u["folk"]                       # person id -> {spot, now, leaves}
	if d >= PEOPLE_M:
		for pid: String in folk:
			_people.drop_person(pid)
		folk.clear()
		(u["people"] as Array).clear()
		u["met"] = false
		return
	var told: Dictionary = folk_of.call(id) if folk_of.is_valid() else {}
	var spots: Array = (made["hooks"] as Array).map(func(h: Dictionary) -> String: return String(h["kind"]))
	var straight: bool = _leapt or not bool(u.get("met", false))
	u["met"] = true
	var due := {}
	for p: Dictionary in PlaceFolk.of({"id": id, "kind": r["kind"], "key": key, "day": int(told.get("day", 0)), "culture": r["culture"], "biome": r["biome"], "sky": sky_at(id),
			"state": made["state"], "folk": told.get("folk", {})}):
		var now := PlaceFolk.at_hour(p, _hour, sky_at(id), spots)
		if String(now["spot"]) != "" and String(now["spot"]) in spots:
			due[p["id"]] = [p, now]
	if _people == null and not due.is_empty():
		_people = StandIns.make(self, "BodyPeople")
		_people.host = get_parent()
	for pid: String in folk.keys():
		if _spoken.has(pid):
			continue
		var f: Dictionary = folk[pid]
		if due.has(pid):
			f["leaves"] = false
			var now: Dictionary = due[pid][1]
			if f["spot"] == now["spot"]:
				_people.set_task(pid, StringName(String(now["does"])), StringName(String(now["holds"])))
			else:
				if straight:
					folk.erase(pid)                             # set down anew below
					_people.drop_person(pid)
				else:
					_send(id, u, pid, due[pid][1])
		elif straight or (bool(f["leaves"]) and not _people.on_way(pid) and _unseen(_people.pos_of(pid))):
			_people.drop_person(pid)
			folk.erase(pid)
		elif not bool(f["leaves"]):
			_send(id, u, pid, {"spot": _out_by(spots, pid), "does": "idle_look", "holds": ""})
			f["leaves"] = true                                # from a post nobody walks down from he is gone when nobody looks
	for pid: String in due:
		if folk.has(pid):
			continue
		var now: Dictionary = due[pid][1]
		var to := hooks_of(id, String(now["spot"]))[0] as Dictionary
		var from := to if straight else hooks_of(id, _out_by(spots, pid))[0] as Dictionary
		var walks := not straight and _way(u, from["pos"], to["pos"]).size() > 1
		if not walks:
			from = to
		if not straight and not _unseen(from["pos"]):
			continue                                          # he comes when nobody stares at where he comes from
		_people.person(pid, due[pid][0]["who"], from["pos"], float(from["yaw"]), StringName(String(now["does"])), StringName(String(now["holds"])))
		folk[pid] = {"spot": "" if walks else String(now["spot"]), "leaves": false,
			"title": String((PlaceFolk.doc()["callings"][due[pid][0]["calling"]] as Dictionary).get("title", ""))}
		if walks:
			_send(id, u, pid, now)
	u["people"] = folk.keys()


## Those of its people one can speak to from `pos`: [{id, person, title, pos}]. Whoever is going away is let go.
func folk_near(pos: Vector3) -> Array:
	var out: Array = []
	for id: String in _up:
		for pid: String in _up[id]["folk"]:
			var at := _people.pos_of(pid)
			if not bool(_up[id]["folk"][pid]["leaves"]) and at.distance_to(pos) <= TALK_M and _people.task_of(pid) != StandIns.LIES:      # (who sleeps is let sleep)
				out.append({"id": id, "person": pid, "title": String(_up[id]["folk"][pid]["title"]), "pos": at})
	return out


## Somebody of its people: who he is (StandIns.person), where he stands (INF: not there), his drawn body (null without a display).
func folk_person(pid: String) -> Dictionary:
	return _people.person_of(pid) if _people != null else {}


func folk_pos(pid: String) -> Vector3:
	return _people.pos_of(pid) if _people != null else Vector3.INF


func folk_rig(pid: String) -> CrowdRig:
	return _people.rig_of(pid) if _people != null else null


var _spoken := {}                            # person id -> how he stood before he was spoken to: he stays while one speaks with him


## Holds somebody still for a talk, turned to `to`; and lets him go back to his work.
func hold_folk(pid: String, to: Vector3) -> bool:
	if _people == null or not _people.has_person(pid):
		return false
	if not _spoken.has(pid):
		_spoken[pid] = _people.yaw_of(pid)
	_people.stand_still(pid, true)
	if _people.stands(pid):
		_people.turn(pid, StandIns.yaw_to(_people.pos_of(pid), to))
	return true


## Which way he stands or will stand to somebody at `to`.
func folk_faces(pid: String, to: Vector3) -> float:
	return StandIns.yaw_to(_people.pos_of(pid), to) if _people.stands(pid) else _people.yaw_of(pid)


func let_folk(pid: String) -> void:
	if _spoken.has(pid) and _people != null and _people.has_person(pid):
		_people.stand_still(pid, false)
		_people.look(pid, NAN)
		if _people.stands(pid):
			_people.turn(pid, float(_spoken[pid]))
	_spoken.erase(pid)


func folk_looks(pid: String, yaw: float) -> void:
	if _people != null:
		_people.look(pid, yaw)


## Who of its people is about at `id` now, by title: what a place says of "who is here" when it has no words of its own for it.
func folk_about(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for pid: String in (_up[id]["folk"] if _up.has(id) else {}):
		if not bool(_up[id]["folk"][pid]["leaves"]):
			out.append(String(_up[id]["folk"][pid]["title"]))
	return out


func _unseen(at: Vector3) -> bool:
	return _far_from(_eyes, at) > UNSEEN_M


## Where somebody goes in or away: into the house of the one who lives there, else by the front.
static func _out_by(spots: Array, pid: String) -> String:
	return "inside" if "inside" in spots and not pid.contains("@") else FRONT


## The way round what stands at the place `id`, for its herd.
func _way_at(from: Vector3, to: Vector3, id: String) -> PackedVector3Array:
	return _way(_up[id], from, to) if _up.has(id) else PackedVector3Array()


func _way(u: Dictionary, from: Vector3, to: Vector3) -> PackedVector3Array:
	var ways: PlaceWays = (u["made"] as Dictionary).get("ways")
	if ways == null:
		return PackedVector3Array()
	var x := (u["node"] as Node3D).global_transform
	var way := ways.way(x.affine_inverse() * from, x.affine_inverse() * to)
	for i in way.size():
		way[i] = x * way[i]
	return way


## On foot from where he is to a spot. False when there is no way (then he stays where he is).
func _send(id: String, u: Dictionary, pid: String, now: Dictionary) -> bool:
	var to := hooks_of(id, String(now["spot"]))
	var way := _way(u, _people.pos_of(pid), to[0]["pos"]) if not to.is_empty() else PackedVector3Array()
	if way.size() < 2:
		return false
	way[0] = _people.pos_of(pid)
	_people.send(pid, way, float(to[0]["yaw"]), StringName(String(now["does"])), StringName(String(now["holds"])), StringName(String(now.get("brings", ""))))
	(u["folk"][pid] as Dictionary)["spot"] = String(now["spot"])
	return true


## Is `h` in the hours from `a` to `b` (past midnight when b is less)?
static func hour_in(h: float, a: float, b: float) -> bool:
	return h >= a and h < b if a <= b else h >= a or h < b


## Who stands there now: the ids of its people (tests).
func people_of(id: String) -> Array:
	return (_up[id]["people"] as Array) if _up.has(id) else []


func _process(dt: float) -> void:
	_t += dt
	for id: String in _up:
		var parts: Array = _up[id]["parts"]
		if not parts.is_empty():
			move_parts(parts, dt, _t, _wind, _hour, working(id), PoiSky.still(String(rows[id]["kind"]), sky_at(id)))
		if _up[id].has("herd"):
			(_up[id]["herd"] as PlaceHerd).step(dt)


## An act was just done at `id`: what is to answer it does (a bell tolls and dies away; a gate goes to its new place when the body is
## grown again with the act in its spec).
func answer(id: String, choice: String) -> void:
	for q: Dictionary in (_up[id]["parts"] as Array) if _up.has(id) else []:
		if String((q["p"] as Dictionary).get("on", "")) == choice and String((q["p"] as Dictionary).get("motion", "")) == "toll":
			q["toll"] = 1.0


static func move_parts(parts: Array, dt: float, t: float, wind: float, hour: float, at_work: bool, held := false) -> void:
	for q: Dictionary in parts:
		var p: Dictionary = q["p"]
		var day := hour_in(hour, 6.0, 19.5)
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
	(u["node"] as Node).queue_free()
	_up.erase(id)
	stats["dropped"] = int(stats["dropped"]) + 1


func _exit_tree() -> void:
	for id: String in _busy:
		if not bool((_busy[id] as Dictionary).get("done", false)):
			WorkerThreadPool.wait_for_task_completion(int((_busy[id] as Dictionary)["task"]))
	_busy.clear()
