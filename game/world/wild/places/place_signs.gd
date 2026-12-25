class_name PlaceSigns
extends Node3D
## What leads a rider to a place of the open country (the lead's ride, 25 December: from the road he saw no sign of the giant tree, the
## oracle's cave, the gallows). Data: data/surfacing/place_signs.json. Two things, both only to be seen (nothing solid, no card):
##   the way   a trodden way from the road to the spot of every place that lies a little off it. Where it runs hangs on the design and
##             the place alone (way_of), so the grass is told of it before it is sown (floors_of, ValleyPlaces.hold_country);
##   the sky   crows over the places of the dead and in the great tree's crown, a tall smoke where somebody lives alone.
## ValleyPlaces owns it: `setup` once a world, `tend` twice a second.

const REL := "surfacing/place_signs.json"
const SEG_M := 5.0                       # a piece of the way as the grass is told of it (under the size that counts as a place's yard)
const CELL := 0.5
const WET_M := 1.0
const FADE_M := 12.0
const LIVED: Array[String] = ["intact", "occupied"]

var world: Object = null
var visuals := true
var state_of := Callable()               # (place id) -> {state, ...}; a site of the land's plan has none and is lived in
var rows: Dictionary = {}                # id -> {pos, way: PackedVector2Array, sign: {} or {sign, m}, seed}
var _ways: Dictionary = {}               # id -> MultiMeshInstance3D
var _skies: Dictionary = {}              # id -> Node3D

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "place_signs.gd doc:31")
	return _doc


static func part(name: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(name, {})


## The way from the nearest road to a place's spot, a point a metre, road first; empty where there is none to lay (too near, too far, a
## river between). It bends a little to one side.
static func way_of(t: WildCountry.CountryTerrain, roads: Array, at: Vector3, salt: int) -> PackedVector2Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:42")
	var to := Vector2(at.x, at.z)
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:43")
	var from := Vector2.INF
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:44")
	var best := float(part("way").get("to_m", 75.0))
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:45")
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["points"]
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(to, pts[i - 1], pts[i])
			if q.distance_to(to) < best:
				best = q.distance_to(to)
				from = q
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:52")
	if not from.is_finite() or best < float(part("way").get("from_m", 6.0)):
		return out
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:54")
	var side := (to - from).orthogonal() * (0.16 * (VoxelVolume.hash3(salt, 3, 7) * 2.0 - 1.0))
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:55")
	var n := int(ceilf(best))
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:56")
	for i in n + 1:
		var f := float(i) / float(n)
		var p := from.lerp(to, f) + side * sin(f * PI)
		if t.river_edge(p.x, p.y) < WET_M:
			return PackedVector2Array()
		if t.road_edge(p.x, p.y) > -0.3:
			out.append(p)
	zzt = LoadTrace.zz(zzt, "place_signs.gd way_of:63")
	return out


## The same as floors without a blade, as NaturePlaces.hold takes them: [middle, yaw, half extents].
static func floors_of(way: PackedVector2Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors_of:69")
	var half := float(part("way").get("half_m", 0.6))
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors_of:70")
	var step := int(SEG_M)
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors_of:71")
	for i in range(0, way.size() - 1, step):
		var a := way[i]
		var b := way[mini(i + step, way.size() - 1)]
		out.append([(a + b) * 0.5, atan2(b.x - a.x, b.y - a.y), Vector2(half, a.distance_to(b) * 0.5 + 0.2)])
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors_of:75")
	return out


static func salt_of(id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return hash(id) & 0xFFFF


## All ways of these places' floors, for the grass.
static func floors(t: WildCountry.CountryTerrain, list: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors:85")
	var roads := t.roads()
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors:86")
	for r: Dictionary in list:
		if _has_way(r):
			out.append_array(floors_of(way_of(t, roads, r["pos"], salt_of(String(r["id"])))))
	zzt = LoadTrace.zz(zzt, "place_signs.gd floors:89")
	return out


## Bridges stand on the road, the farm has its own track, a camp that moved leaves no way behind.
static func _has_way(r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not String(r["poi"]).begins_with("site:") and not String(r["poi"]).ends_with("_bridge") and not String(r["id"]).contains(":ground:")


func setup(p_world: Object, t: WildCountry.CountryTerrain, list: Array, sites: Array, p_visuals: bool) -> void:
	var zzt := Time.get_ticks_usec()
	world = p_world
	zzt = LoadTrace.zz(zzt, "place_signs.gd setup:99")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "place_signs.gd setup:100")
	rows.clear()
	zzt = LoadTrace.zz(zzt, "place_signs.gd setup:101")
	var roads := t.roads()
	zzt = LoadTrace.zz(zzt, "place_signs.gd setup:102")
	for r: Dictionary in list:
		var id := String(r["id"])
		rows[id] = {"pos": r["pos"], "way": way_of(t, roads, r["pos"], salt_of(id)) if _has_way(r) else PackedVector2Array(), "sign": part("kinds").get(String(r["poi"]), {}), "seed": salt_of(id)}
	zzt = LoadTrace.zz(zzt, "place_signs.gd setup:105")
	for s: Dictionary in sites:
		for k: String in part("sites"):
			if String(s["id"]).begins_with("poi_" + k):
				var q: Vector2 = s["pos"]
				rows[String(s["id"])] = {"pos": Vector3(q.x, t.height(q.x, q.y), q.y), "way": PackedVector2Array(), "sign": part("sites")[k], "seed": salt_of(String(s["id"])), "site": String((s.get("poi", {}) as Dictionary).get("state", "intact"))}


## `eyes`: where the players are. One way or one sky is made a call at the most.
func tend(eyes: Array[Vector3], hour: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not visuals or world == null:
		return
	zzt = LoadTrace.zz(zzt, "place_signs.gd tend:116")
	var seen := float(part("way").get("seen_m", 110.0))
	zzt = LoadTrace.zz(zzt, "place_signs.gd tend:117")
	var made := false
	zzt = LoadTrace.zz(zzt, "place_signs.gd tend:118")
	for id: String in rows:
		var r: Dictionary = rows[id]
		var at: Vector3 = r["pos"]
		var d := INF
		for e in eyes:
			d = minf(d, Vector2(e.x - at.x, e.z - at.z).length())
		if not (r["way"] as PackedVector2Array).is_empty():
			if d < seen + 75.0 and not _ways.has(id) and not made and _live(r["way"]):
				_ways[id] = _lay(r["way"], int(r["seed"]))
				add_child(_ways[id])
				made = true
			elif d > seen + 130.0 and _ways.has(id):
				(_ways[id] as Node).queue_free()
				_ways.erase(id)
		var sg: Dictionary = r["sign"]
		if sg.is_empty():
			continue
		var what := _what(id, r, hour) if d < float(sg["m"]) + 40.0 else ""
		if _skies.has(id) and what != String((_skies[id] as Node).get_meta(&"what")):
			(_skies[id] as Node).queue_free()
			_skies.erase(id)
		if what != "" and not _skies.has(id) and not made:
			_skies[id] = _sky(what, at, float(sg["m"]), int(r["seed"]))
			(_skies[id] as Node).set_meta(&"what", what)
			add_child(_skies[id])
			made = true


## What stands over it now: its smoke while somebody lives there, else the crows have it, by day.
func _what(id: String, r: Dictionary, hour: float) -> String:
	var zzt := Time.get_ticks_usec()
	if String(r["sign"]["sign"]) == "smoke" and _lived(id, r):
		return "smoke"
	zzt = LoadTrace.zz(zzt, "place_signs.gd _what:150")
	return "birds" if hour >= float(part("birds").get("from_h", 5.5)) and hour < float(part("birds").get("to_h", 20.0)) else ""


func _lived(id: String, r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if r.has("site"):
		return String(r["site"]) in LIVED
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lived:156")
	return not state_of.is_valid() or String((state_of.call(id) as Dictionary).get("state", "intact")) in LIVED


func _live(way: PackedVector2Array) -> bool:
	var zzt := Time.get_ticks_usec()
	if not world.has_method(&"ground_live_at"):
		return true
	zzt = LoadTrace.zz(zzt, "place_signs.gd _live:162")
	for i in range(0, way.size(), 6):
		if not bool(world.call(&"ground_live_at", way[i].x, way[i].y)):
			return false
	zzt = LoadTrace.zz(zzt, "place_signs.gd _live:165")
	return bool(world.call(&"ground_live_at", way[-1].x, way[-1].y))


## Trodden earth, a flat piece on the top of each half-metre of ground he would step on; its edge is ragged and it is broken here and there.
func _lay(way: PackedVector2Array, salt: int) -> MultiMeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var half := float(part("way").get("half_m", 0.6))
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:171")
	var cells := {}
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:172")
	for p in way:
		var c0 := Vector2i(int(floorf(p.x / CELL)), int(floorf(p.y / CELL)))
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var c := c0 + Vector2i(dx, dz)
				var mid := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
				if mid.distance_to(p) < half * (0.65 + 0.7 * VoxelVolume.hash3(c.x, c.y, salt)):
					cells[c] = mid
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:180")
	var keys: Array = cells.keys().filter(func(c: Vector2i) -> bool: return VoxelVolume.hash3(c.x, c.y, salt + 1) > 0.08)
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:181")
	var quad := PlaneMesh.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:182")
	quad.size = Vector2.ONE * CELL
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:183")
	var mat := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:184")
	mat.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:185")
	mat.roughness = 1.0
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:186")
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:187")
	quad.material = mat
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:188")
	var mm := MultiMesh.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:189")
	mm.transform_format = MultiMesh.TRANSFORM_3D
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:190")
	mm.use_colors = true
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:191")
	mm.mesh = quad
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:192")
	mm.instance_count = keys.size()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:193")
	var earth := _earth(way[way.size() / 2])
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:194")
	var pieces := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:195")
	for i in keys.size():
		var q: Vector2 = cells[keys[i]]
		pieces.append(Vector3(q.x, float(world.call(&"ground_y_at", q.x, q.y)) + 0.015, q.y))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pieces[i]))
		mm.set_instance_color(i, earth * (0.86 + 0.24 * VoxelVolume.hash3((keys[i] as Vector2i).x, (keys[i] as Vector2i).y, salt + 2)))
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:200")
	var mi := MultiMeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:201")
	mi.name = "Way"
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:202")
	mi.set_meta(&"pieces", pieces)                            # without a screen a MultiMesh forgets where it put them
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:203")
	mi.multimesh = mm
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:204")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:205")
	mi.visibility_range_end = float(part("way").get("seen_m", 110.0)) + 40.0
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:206")
	mi.visibility_range_end_margin = FADE_M
	zzt = LoadTrace.zz(zzt, "place_signs.gd _lay:207")
	return mi


## The colour of this land's bare earth, as its ground is drawn (linear).
func _earth(p: Vector2) -> Color:
	var zzt := Time.get_ticks_usec()
	var region: Variant = world.get(&"region")
	zzt = LoadTrace.zz(zzt, "place_signs.gd _earth:213")
	var look: RegionBiomeLook = (region as Object).get(&"look") if is_instance_valid(region) else null
	zzt = LoadTrace.zz(zzt, "place_signs.gd _earth:214")
	if not is_instance_valid(look):
		var e: Array = part("way")["earth"]      # (a world without its land's looks: a bare test)
		return Color(float(e[0]), float(e[1]), float(e[2]))
	zzt = LoadTrace.zz(zzt, "place_signs.gd _earth:217")
	var c := look.ground_colour(p.x, float(world.call(&"ground_y_at", p.x, p.y)), p.y, VoxelTerrainField.Mat.DIRT * 4 + 1, false)
	zzt = LoadTrace.zz(zzt, "place_signs.gd _earth:218")
	return Color(c.r, c.g, c.b)


static func _sky(what: String, at: Vector3, seen: float, salt: int) -> Node3D:
	var zzt := Time.get_ticks_usec()
	if what == "smoke":
		var conf := part("smoke")
		var sm := PoiBodyStand.air("smoke", PackedVector3Array([Vector3.ZERO]), seen)
		((sm.multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"rise", float(conf.get("rise", 20.0)) / float(conf.get("scale", 1.6)))
		sm.scale = Vector3.ONE * float(conf.get("scale", 1.6))
		sm.position = at + Vector3(0.0, 3.0, 0.0)
		return sm
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:229")
	var b := part("birds")
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:230")
	var ra: Array = b.get("radius_m", [9.0, 17.0])
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:231")
	var ov: Array = b.get("over_m", [15.0, 24.0])
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:232")
	var mm := MultiMesh.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:233")
	mm.transform_format = MultiMesh.TRANSFORM_3D
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:234")
	mm.use_custom_data = true
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:235")
	mm.mesh = _crow()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:236")
	mm.instance_count = int(b.get("count", 7))
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:237")
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		var r := lerpf(float(ra[0]), float(ra[1]), VoxelVolume.hash3(i, salt, 1))
		mm.set_instance_custom_data(i, Color(VoxelVolume.hash3(i, salt, 2), r, lerpf(float(ov[0]), float(ov[1]), VoxelVolume.hash3(i, salt, 3)), 5.5 / r))
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:241")
	var mi := MultiMeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:242")
	mi.name = "Birds"
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:243")
	mi.multimesh = mm
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:244")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:245")
	var reach := float(ra[1]) * 1.3
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:246")
	mi.custom_aabb = AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, float(ov[1]) + 6.0, reach * 2.0))
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:247")
	mi.visibility_range_end = seen
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:248")
	mi.position = at
	zzt = LoadTrace.zz(zzt, "place_signs.gd _sky:249")
	return mi


static var _crow_mesh: ArrayMesh = null


## Two wings and a body, flying along +Z.
static func _crow() -> ArrayMesh:
	var zzt := Time.get_ticks_usec()
	if _crow_mesh != null:
		return _crow_mesh
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:259")
	var v := PackedVector3Array([
		Vector3(0, 0, 0.16), Vector3(0.72, 0, -0.10), Vector3(0, 0, -0.16), Vector3(0, 0, 0.16), Vector3(0, 0, -0.16), Vector3(-0.72, 0, -0.10),
		Vector3(-0.07, 0, 0.0), Vector3(0, 0, 0.38), Vector3(0.07, 0, 0.0), Vector3(-0.10, 0, -0.46), Vector3(0, 0, 0.05), Vector3(0.10, 0, -0.46)])
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:262")
	var a := []
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:263")
	a.resize(Mesh.ARRAY_MAX)
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:264")
	a[Mesh.ARRAY_VERTEX] = v
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:265")
	var nn := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:266")
	nn.resize(v.size())
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:267")
	nn.fill(Vector3.UP)
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:268")
	a[Mesh.ARRAY_NORMAL] = nn
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:269")
	_crow_mesh = ArrayMesh.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:270")
	_crow_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:271")
	var m := ShaderMaterial.new()
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:272")
	m.shader = load("res://world/wild/places/crows_over.gdshader")
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:273")
	_crow_mesh.surface_set_material(0, m)
	zzt = LoadTrace.zz(zzt, "place_signs.gd _crow:274")
	return _crow_mesh


func ways_up() -> int:
	var zzt := Time.get_ticks_usec()
	return _ways.size()


func skies_up() -> int:
	var zzt := Time.get_ticks_usec()
	return _skies.size()
