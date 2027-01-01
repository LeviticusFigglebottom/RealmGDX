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
const RAGGED := 0.5                      # how far beyond half_m a tongue of the way reaches at the most (trodden_way.gdshader)
const STEP_M := 0.45                     # ground that rises more than this over a piece is a step and no slope
const WET_M := 1.0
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
var _ways: Dictionary = {}               # id -> MultiMeshInstance3D
var _skies: Dictionary = {}              # id -> Node3D

static var _doc: Dictionary = {}
static var _way_mat: ShaderMaterial = null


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
		if _in_tilled(t, p) or t.pool_at(p):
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
			var way := PackedVector2Array()
			var dry := true
			for i in n + 1:
				var f2 := float(i) / float(n)
				var p2 := a.lerp(to, f2) + side * sin(f2 * PI)
				if way.size() > 0 or t.road_edge(p2.x, p2.y) > -0.3:
					way.append(p2)
				if t.pool_at(p2):
					dry = false
					break
			if dry:
				least = cost
				best = way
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


## Trodden earth: a piece on each half-metre of ground the way touches, laid with the slope. Each piece knows how far its corners are from the
## way's middle; the edge, the tufts and the stones are the shader's (trodden_way.gdshader).
func _lay(way: PackedVector2Array, salt: int) -> MultiMeshInstance3D:
	var half := float(part("way").get("half_m", 0.6))
	var rim := half + RAGGED
	var corners: Dictionary[Vector2i, float] = {}             # corner of the half-metre lattice -> metres from the middle of the way
	for i in range(1, way.size()):
		var a := way[i - 1]
		var b := way[i]
		var lo := Vector2i(((a.min(b) - Vector2.ONE * (rim + CELL)) / CELL).floor())
		var hi := Vector2i(((a.max(b) + Vector2.ONE * (rim + CELL)) / CELL).ceil())
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var q := Vector2(x, z) * CELL
				var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))
				if d < rim + CELL:
					corners[Vector2i(x, z)] = minf(d, corners.get(Vector2i(x, z), INF))
	var keys: Array[Vector2i] = []
	for c in corners:
		if corners.has(c + Vector2i(1, 0)) and corners.has(c + Vector2i(0, 1)) and corners.has(c + Vector2i.ONE) \
			and minf(minf(corners[c], corners[c + Vector2i(1, 0)]), minf(corners[c + Vector2i(0, 1)], corners[c + Vector2i.ONE])) < rim:
			keys.append(c)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * CELL
	if _way_mat == null:
		_way_mat = ShaderMaterial.new()
		_way_mat.shader = load("res://world/wild/places/trodden_way.gdshader")
		_way_mat.set_shader_parameter(&"half_m", half)
	quad.material = _way_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = keys.size()
	var earth := _earth(way[way.size() / 2]) * (0.94 + 0.1 * VoxelVolume.hash3(salt, 1, 2))
	var pieces := PackedVector3Array()
	var high: Dictionary[Vector2i, float] = {}
	for i in keys.size():
		var c := keys[i]
		var y := PackedFloat32Array()
		for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
			if not high.has(c + o):
				high[c + o] = float(world.call(&"ground_y_at", float(c.x + o.x) * CELL, float(c.y + o.y) * CELL))
			y.append(high[c + o])
		var mid := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
		var east := Vector3(1.0, (y[1] + y[3] - y[0] - y[2]) * 0.5 / CELL, 0.0)
		var south := Vector3(0.0, (y[2] + y[3] - y[0] - y[1]) * 0.5 / CELL, 1.0)
		var turn := Basis(east, south.cross(east).normalized(), south)          # (its middle column only turns the light)
		var h := (y[0] + y[1] + y[2] + y[3]) * 0.25
		if maxf(maxf(y[0], y[1]), maxf(y[2], y[3])) - minf(minf(y[0], y[1]), minf(y[2], y[3])) > STEP_M:      # a step in the ground: flat on it, as one treads
			h = float(world.call(&"ground_y_at", mid.x, mid.y))
			turn = Basis.IDENTITY
		pieces.append(Vector3(mid.x, h + 0.015, mid.y))
		mm.set_instance_transform(i, Transform3D(turn, pieces[i]))
		mm.set_instance_color(i, earth)
		mm.set_instance_custom_data(i, Color(corners[c], corners[c + Vector2i(1, 0)], corners[c + Vector2i(0, 1)], corners[c + Vector2i.ONE]))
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
