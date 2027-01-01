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
const RIM_M := 0.35                      # so far beyond its half breadth its rim may fray
const LIE_M := 0.025                     # over the ground
const FADE_M := 12.0
const FORK_M := 25.0                     # how far apart the spots are where a far way may leave its road
const FORKS := 24
const FAR_STEP := 6
const STEEP := 0.75                      # rise over run a far way climbs at the most
const PIECE := 60                        # metres of a far way that are laid at a time
const LIVED: Array[String] = ["intact", "occupied"]

var world: Object = null
var visuals := true
var state_of := Callable()               # (place id) -> {state, ...}; a site of the land's plan has none and is lived in
var rows: Dictionary = {}                # id -> {pos, way: PackedVector2Array, sign: {} or {sign, m}, seed}
var _ways: Dictionary = {}               # id -> GeometryInstance3D
var _skies: Dictionary = {}              # id -> Node3D

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = v if v is Dictionary else {}
	return _doc


static func part(name: String) -> Dictionary:
	return doc().get(name, {})


## The way from the nearest road to a place's spot, a point a metre, road first; empty where there is none to lay (too near, too far, a
## river between). It bends a little to one side.
static func way_of(t: WildCountry.CountryTerrain, roads: Array, at: Vector3, salt: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var to := Vector2(at.x, at.z)
	var from := Vector2.INF
	var best := float(part("way").get("to_m", 75.0))
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["points"]
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(to, pts[i - 1], pts[i])
			if q.distance_to(to) < best:
				best = q.distance_to(to)
				from = q
	if not from.is_finite():
		return _far_way(t, roads, to, salt)
	if best < float(part("way").get("from_m", 6.0)):
		return out
	var side := (to - from).orthogonal() * (0.16 * (VoxelVolume.hash3(salt, 3, 7) * 2.0 - 1.0))
	var n := int(ceilf(best))
	for i in n + 1:
		var f := float(i) / float(n)
		var p := from.lerp(to, f) + side * sin(f * PI)
		if _in_tilled(t, p):
			return _far_way(t, roads, to, salt)
		if t.river_edge(p.x, p.y) < WET_M:
			return PackedVector2Array()
		if t.road_edge(p.x, p.y) > -0.3:
			out.append(p)
	return out


## Whether p lies in a place made of quarters or its fields: nobody treads a way to the wild through a neighbour's corn. Such a way leaves
## the road outside the place.
static func _in_tilled(t: WildCountry.CountryTerrain, p: Vector2) -> bool:
	return t.tilled().any(func(g: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, g))


## The way to a place farther off than that, so that it too has something by the road that says there is one: of the roads' nearest spots
## the one from which it climbs least, dry and nowhere steeper than one walks; empty where the land lets none through.
static func _far_way(t: WildCountry.CountryTerrain, roads: Array, to: Vector2, salt: int) -> PackedVector2Array:
	var far := float(part("way").get("far_m", 850.0))
	var from: Array = []                       # [metres, spot]
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["points"]
		var last := Vector2.INF
		for q in pts:
			var m := q.distance_to(to)
			if m < far and (last == Vector2.INF or q.distance_to(last) > FORK_M) and not _in_tilled(t, q):
				from.append([m, q])
				last = q
	from.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var best := PackedVector2Array()
	var least := INF
	for c: Array in from.slice(0, FORKS):
		if float(c[0]) >= least:                # it can only be dearer: the way costs its metres at the least
			break
		var a: Vector2 = c[1]
		var n := int(ceilf(float(c[0])))
		var side := (to - a).orthogonal() * (0.16 * (VoxelVolume.hash3(salt, 3, 7) * 2.0 - 1.0))
		var cost := 0.0
		var y := t.height(a.x, a.y)
		for i in range(FAR_STEP, n + FAR_STEP, FAR_STEP):
			var f := minf(1.0, float(i) / float(n))
			var p := a.lerp(to, f) + side * sin(f * PI)
			var h := t.height(p.x, p.y)
			if absf(h - y) > float(FAR_STEP) * STEEP or t.river_edge(p.x, p.y) < WET_M or _in_tilled(t, p):
				cost = INF
				break
			cost += float(FAR_STEP) + absf(h - y) * 4.0
			y = h
		if cost < least:
			least = cost
			best = PackedVector2Array()
			for i in n + 1:
				var f2 := float(i) / float(n)
				var p2 := a.lerp(to, f2) + side * sin(f2 * PI)
				if best.size() > 0 or t.road_edge(p2.x, p2.y) > -0.3:
					best.append(p2)
	return best


## The same as floors without a blade, as NaturePlaces.hold takes them: [middle, yaw, half extents].
static func floors_of(way: PackedVector2Array) -> Array:
	var out: Array = []
	var half := float(part("way").get("half_m", 0.6))
	var step := int(SEG_M)
	for i in range(0, way.size() - 1, step):
		var a := way[i]
		var b := way[mini(i + step, way.size() - 1)]
		out.append([(a + b) * 0.5, atan2(b.x - a.x, b.y - a.y), Vector2(half, a.distance_to(b) * 0.5 + 0.2)])
	return out


static func salt_of(id: String) -> int:
	return hash(id) & 0xFFFF


## All ways of these places' floors, for the grass.
static func floors(t: WildCountry.CountryTerrain, list: Array) -> Array:
	var out: Array = []
	var roads := t.roads()
	for r: Dictionary in list:
		if _has_way(r):
			out.append_array(floors_of(way_of(t, roads, r["pos"], salt_of(String(r["id"])))))
	return out


## Bridges stand on the road, the farm has its own track, a camp that moved leaves no way behind.
static func _has_way(r: Dictionary) -> bool:
	return not String(r["poi"]).begins_with("site:") and not String(r["poi"]).ends_with("_bridge") and not String(r["id"]).contains(":ground:")


## `mouths`: the country's dungeon mouths (RegionDesign.entrances): the low ones have their crows too, by `kinds`.
func setup(p_world: Object, t: WildCountry.CountryTerrain, list: Array, sites: Array, mouths: Array, p_visuals: bool) -> void:
	world = p_world
	visuals = p_visuals
	rows.clear()
	var roads := t.roads()
	for r: Dictionary in list:
		var id := String(r["id"])
		var way := way_of(t, roads, r["pos"], salt_of(id)) if _has_way(r) else PackedVector2Array()
		var k := 0
		while way.size() > PIECE + PIECE / 2:              # a far way piece by piece, each a row of its own; the last leads to the spot
			var piece := way.slice(0, PIECE + 1)
			rows["%s~%d" % [id, k]] = {"pos": Vector3(piece[PIECE / 2].x, 0.0, piece[PIECE / 2].y), "way": piece, "sign": {}, "seed": salt_of(id) + k + 1}
			way = way.slice(PIECE)
			k += 1
		rows[id] = {"pos": r["pos"], "way": way, "sign": part("kinds").get(String(r["poi"]), {}), "seed": salt_of(id)}
	for e: Dictionary in mouths:
		if part("kinds").has(String(e["poi"])):
			var m: Vector2 = e["mouth"]
			rows[String(e["id"])] = {"pos": Vector3(m.x, float(e["y"]), m.y), "way": PackedVector2Array(), "sign": part("kinds")[String(e["poi"])], "seed": salt_of(String(e["id"])), "site": "ruined"}
	for s: Dictionary in sites:
		for k: String in part("sites"):
			if String(s["id"]).begins_with("poi_" + k):
				var q: Vector2 = s["pos"]
				rows[String(s["id"])] = {"pos": Vector3(q.x, t.height(q.x, q.y), q.y), "way": PackedVector2Array(), "sign": part("sites")[k], "seed": salt_of(String(s["id"])), "site": String((s.get("poi", {}) as Dictionary).get("state", "intact"))}


## `eyes`: where the players are. One way or one sky is made a call at the most.
func tend(eyes: Array[Vector3], hour: float) -> void:
	if not visuals or world == null:
		return
	var seen := float(part("way").get("seen_m", 110.0))
	var made := false
	for id: String in rows:
		var r: Dictionary = rows[id]
		var at: Vector3 = r["pos"]
		var d := INF
		for e in eyes:
			d = minf(d, Vector2(e.x - at.x, e.z - at.z).length())
		if not (r["way"] as PackedVector2Array).is_empty():
			if d < seen + 75.0 and not _ways.has(id) and not made and _live(r["way"]):
				_ways[id] = _lay_worn(r["way"]) if _new_ground() else _lay(r["way"], int(r["seed"]))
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
	if String(r["sign"]["sign"]) == "smoke" and _lived(id, r):
		return "smoke"
	hour = DayLight.sun_hour(hour)
	return "birds" if hour >= float(part("birds").get("from_h", 5.5)) and hour < float(part("birds").get("to_h", 20.0)) else ""


func _lived(id: String, r: Dictionary) -> bool:
	if r.has("site"):
		return String(r["site"]) in LIVED
	return not state_of.is_valid() or String((state_of.call(id) as Dictionary).get("state", "intact")) in LIVED


func _live(way: PackedVector2Array) -> bool:
	if not world.has_method(&"ground_live_at"):
		return true
	for i in range(0, way.size(), 6):
		if not bool(world.call(&"ground_live_at", way[i].x, way[i].y)):
			return false
	return bool(world.call(&"ground_live_at", way[-1].x, way[-1].y))


## Ground 4 lies in slopes, and a way on it is one skin that follows them.
func _new_ground() -> bool:
	var land: Variant = world.get(&"landscape")
	return land is ValleyLandscapeBuilder and (land as ValleyLandscapeBuilder).land_rev >= VoxelTerrainField.SPRAY_REV


## Trodden earth as one skin over the ground's own nodes of half a metre; its rim frays out in the shader (trodden_way.gdshader). It was
## laid of flat squares, and from the road they were brown tiles on the grass.
func _lay_worn(way: PackedVector2Array) -> MeshInstance3D:
	var half := float(part("way").get("half_m", 0.6))
	var near := {}                                   # node -> Vector3(metres off the line, metres to its left, metres along)
	var along := 0.0
	for i in way.size() - 1:
		var a := way[i]
		var b := way[i + 1]
		var long := a.distance_to(b)
		if long < 0.001:
			continue
		var d := (b - a) / long
		var reach := half + RIM_M
		for z in range(floori((minf(a.y, b.y) - reach) / CELL), ceili((maxf(a.y, b.y) + reach) / CELL) + 1):
			for x in range(floori((minf(a.x, b.x) - reach) / CELL), ceili((maxf(a.x, b.x) + reach) / CELL) + 1):
				var to := Vector2(x, z) * CELL - a
				var t := clampf(to.dot(d), 0.0, long)
				var off := to.distance_to(d * t)
				var key := Vector2i(x, z)
				if off <= reach + CELL and (not near.has(key) or (near[key] as Vector3).x > off):
					near[key] = Vector3(off, off * (1.0 if d.cross(to) >= 0.0 else -1.0), along + t)
		along += long
	var high := {}
	for key: Vector2i in near:
		high[key] = float(world.call(&"ground_y_at", key.x * CELL, key.y * CELL))
	var earth := _earth(way[way.size() / 2])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces := PackedVector3Array()
	for key: Vector2i in near:
		var four: Array[Vector2i] = [key, key + Vector2i(1, 0), key + Vector2i(1, 1), key + Vector2i(0, 1)]
		var low := INF
		var top := -INF
		var least := INF
		for k in four:
			if not near.has(k):
				least = INF
				break
			low = minf(low, high[k])
			top = maxf(top, high[k])
			least = minf(least, (near[k] as Vector3).x)
		if least > half + RIM_M or top - low > CELL * 1.5:      # (over an edge no foot goes)
			continue
		for k: int in [0, 1, 2, 0, 2, 3]:
			var at := four[k]
			var h: float = high[at]
			st.set_color(earth)
			st.set_uv(Vector2((near[at] as Vector3).y, (near[at] as Vector3).z))
			st.set_normal(Vector3(h - float(high.get(at + Vector2i(1, 0), h)), CELL, h - float(high.get(at + Vector2i(0, 1), h))).normalized())
			st.add_vertex(Vector3(at.x * CELL, h + LIE_M, at.y * CELL))
		pieces.append(Vector3(key.x * CELL, float(high[key]) + LIE_M, key.y * CELL))
	var mi := MeshInstance3D.new()
	mi.name = "Way"
	mi.set_meta(&"pieces", pieces)
	if not pieces.is_empty():
		mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/wild/places/trodden_way.gdshader")
	mat.set_shader_parameter(&"half_m", half)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(part("way").get("seen_m", 110.0)) + 40.0
	mi.visibility_range_end_margin = FADE_M
	return mi


## Trodden earth, a flat piece on the top of each half-metre of ground he would step on; its edge is ragged and it is broken here and there.
func _lay(way: PackedVector2Array, salt: int) -> MultiMeshInstance3D:
	var half := float(part("way").get("half_m", 0.6))
	var cells := {}
	for p in way:
		var c0 := Vector2i(int(floorf(p.x / CELL)), int(floorf(p.y / CELL)))
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var c := c0 + Vector2i(dx, dz)
				var mid := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
				if mid.distance_to(p) < half * (0.65 + 0.7 * VoxelVolume.hash3(c.x, c.y, salt)):
					cells[c] = mid
	var keys: Array = cells.keys().filter(func(c: Vector2i) -> bool: return VoxelVolume.hash3(c.x, c.y, salt + 1) > 0.08)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * CELL
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = keys.size()
	var earth := _earth(way[way.size() / 2])
	var pieces := PackedVector3Array()
	for i in keys.size():
		var q: Vector2 = cells[keys[i]]
		pieces.append(Vector3(q.x, float(world.call(&"ground_y_at", q.x, q.y)) + 0.015, q.y))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pieces[i]))
		mm.set_instance_color(i, earth * (0.86 + 0.24 * VoxelVolume.hash3((keys[i] as Vector2i).x, (keys[i] as Vector2i).y, salt + 2)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Way"
	mi.set_meta(&"pieces", pieces)                            # without a screen a MultiMesh forgets where it put them
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(part("way").get("seen_m", 110.0)) + 40.0
	mi.visibility_range_end_margin = FADE_M
	return mi


## The colour of this land's bare earth, as its ground is drawn (linear).
func _earth(p: Vector2) -> Color:
	var region: Variant = world.get(&"region")
	var look: RegionBiomeLook = (region as Object).get(&"look") if is_instance_valid(region) else null
	if not is_instance_valid(look):
		var e: Array = part("way")["earth"]      # (a world without its land's looks: a bare test)
		return Color(float(e[0]), float(e[1]), float(e[2]))
	var c := look.ground_colour(p.x, float(world.call(&"ground_y_at", p.x, p.y)), p.y, VoxelTerrainField.Mat.DIRT * 4 + 1, false)
	return Color(c.r, c.g, c.b) * VoxelOverworld.ALBEDO_GAIN      # as the ground is lit: without it the way lay on dark earth like chalk


static func _sky(what: String, at: Vector3, seen: float, salt: int) -> Node3D:
	if what == "smoke":
		var conf := part("smoke")
		var sm := PoiBodyStand.air("smoke", PackedVector3Array([Vector3.ZERO]), seen)
		((sm.multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"rise", float(conf.get("rise", 20.0)) / float(conf.get("scale", 1.6)))
		sm.scale = Vector3.ONE * float(conf.get("scale", 1.6))
		sm.position = at + Vector3(0.0, 3.0, 0.0)
		return sm
	var b := part("birds")
	var ra: Array = b.get("radius_m", [9.0, 17.0])
	var ov: Array = b.get("over_m", [15.0, 24.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _crow()
	mm.instance_count = int(b.get("count", 7))
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		var r := lerpf(float(ra[0]), float(ra[1]), VoxelVolume.hash3(i, salt, 1))
		mm.set_instance_custom_data(i, Color(VoxelVolume.hash3(i, salt, 2), r, lerpf(float(ov[0]), float(ov[1]), VoxelVolume.hash3(i, salt, 3)), 5.5 / r))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Birds"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := float(ra[1]) * 1.3
	mi.custom_aabb = AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, float(ov[1]) + 6.0, reach * 2.0))
	mi.visibility_range_end = seen
	mi.position = at
	return mi


static var _crow_mesh: ArrayMesh = null


## Two wings and a body, flying along +Z.
static func _crow() -> ArrayMesh:
	if _crow_mesh != null:
		return _crow_mesh
	var v := PackedVector3Array([
		Vector3(0, 0, 0.16), Vector3(0.72, 0, -0.10), Vector3(0, 0, -0.16), Vector3(0, 0, 0.16), Vector3(0, 0, -0.16), Vector3(-0.72, 0, -0.10),
		Vector3(-0.07, 0, 0.0), Vector3(0, 0, 0.38), Vector3(0.07, 0, 0.0), Vector3(-0.10, 0, -0.46), Vector3(0, 0, 0.05), Vector3(0.10, 0, -0.46)])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var nn := PackedVector3Array()
	nn.resize(v.size())
	nn.fill(Vector3.UP)
	a[Mesh.ARRAY_NORMAL] = nn
	_crow_mesh = ArrayMesh.new()
	_crow_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/wild/places/crows_over.gdshader")
	_crow_mesh.surface_set_material(0, m)
	return _crow_mesh


func ways_up() -> int:
	return _ways.size()


func skies_up() -> int:
	return _skies.size()
