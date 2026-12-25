class_name ValleyGroundedProps
extends Node3D
## Grounded voxel props for the mechanics WS7 left without one (docs/slice/props/README.md): the sparring ring, the
## guild strongbox, the war-council map table and the hunter's trailhead (activity stations), the herbalist's
## glade and the hunter's blind (wilderness sites), the road watch's checkpoint and the wandering minstrel's stop
## (road encounters), and the caravan looks: a raided cart left by the verge and the pennant an escorted cart flies.
##
## Every prop is voxel data from data/ai/voxel_props.json (tools/ai_props/aip_stations.py, the `placed` table)
## drawn as ONE merged mesh with the rig material (AiVoxelModels.merged): one draw call each, no shadow.
## Each stands on the ground at a spot found deterministically near its wanted spot: clear of roads (by its role),
## the river and water, the site plan's buildings and vignettes, the residents' places and patrol legs, combat
## grounds, trees and the other props; on ground that is level under the prop, set at the lowest ground under its
## footprint so no part of it floats. ValleyEconomyBinding.REHOSTS opens each mechanic from its prop's use point.
## Per player slot where it matters (the escort pennant follows the local slot's escort); no singletons.

const NODE_NAME := "ValleyGroundedProps"
const S := 1.0 / 16.0
const STEP_M := 0.25                 # VoxelTerrainField cell: laid ground and an old journey's come in 0.25 m steps
const LEVEL_M := 0.1                 # natural ground bends: a rise no greater than this under a thing's foot is level. On stepped ground: none at all
const SAMPLE_M := 0.5                # footprint sampling
const FAR_GRAIN_M := 1.0             # between the spots tried beyond a thing's usual reach
const TICK_S := 0.25
## Props with an open interior or spread pieces get one box per post or rail segment (boxes_of), not one box
## over their bounds: the drill ring (walked into through its opening; WS lesson in the yard) and the road watch's
## checkpoint (barrier, lantern pole and banner apart along the verge). Every other prop is one solid box.
const COMPOUND_PROPS: Array[String] = ["sparring_ring", "road_patrol"]
const SEGMENT_VOX := 6                # compound collision: the prop's standing voxels in columns of 6 x 6 voxels
const VERGE_M := 0.9                 # the raided cart stands this far past the road's edge (its body half width)
const PENNANT_CART := Vector3(10.0, 14.0, 17.0)    # voxels: outside the cart's front right stave (cart_escorted)
const PENNANT_WAGON := Vector3(12.0, 14.0, 18.0)   # voxels: by the wagon's seat

## The props. want: the spot asked for (m); search: how far it may move (m), further: how far when nothing is clear so near; face: what local +z turns toward
## ("point" at face_at, "road" the nearest road, "anchor" a combat anchor's centre); road_min / road_max: the
## distance from the road's edge every footprint sample keeps (road_max only for props that belong on the verge).
## mech: the mechanic it opens (kind station | site | encounter, id as the legacy systems name it).
const SPECS: Array[Dictionary] = [
	{"id": "sparring_ring", "kind": "station", "mech": "sparring_ring", "prop": "the drill ring's tilting pell",
		"want": Vector2(46.0, 18.0), "search": 14.0, "face": "point", "face_at": Vector2(34.75, 16.5), "road_min": 3.0},
	{"id": "guild_strongbox", "kind": "station", "mech": "guild_strongbox", "prop": "the guild's practice strongbox",
		"want": Vector2(29.5, -24.0), "search": 10.0, "face": "point", "face_at": Vector2(0.5, -7.0), "road_min": 1.5},
	{"id": "war_council_table", "kind": "station", "mech": "war_council_table", "prop": "the retinue's map table",
		"want": Vector2(-33.5, -24.0), "search": 10.0, "face": "point", "face_at": Vector2(-14.5, -14.5), "road_min": 1.5},
	{"id": "hunters_trailhead", "kind": "station", "mech": "hunters_trailhead", "prop": "the hunter's spoor post",
		"want": Vector2(38.0, 88.0), "search": 12.0, "face": "road", "road_min": 0.6, "road_max": 3.5},
	{"id": "herbalist_glade", "kind": "site", "mech": "herbalist_glade", "prop": "the herbalist's beds",
		"want": Vector2(72.0, 116.0), "search": 18.0, "face": "road", "road_min": 3.0},
	{"id": "hunters_blind", "kind": "site", "mech": "wildlife_tracking_blind", "prop": "the hunter's blind",
		"want": Vector2(182.0, 100.0), "search": 18.0, "face": "anchor", "anchor": "woodland_stags", "road_min": 3.0},
	{"id": "road_patrol", "kind": "encounter", "mech": "road_patrol", "prop": "the road watch's checkpoint",
		"want": Vector2(56.0, -10.0), "search": 14.0, "face": "road", "road_min": 0.3, "road_max": 2.0},
	{"id": "wandering_minstrel", "kind": "encounter", "mech": "wandering_minstrel", "prop": "the minstrel's stool",
		"want": Vector2(-36.0, 9.5), "search": 12.0, "further": 24.0, "face": "road", "road_min": 0.6, "road_max": 3.0},
	# Cloud W craft: crafting stations that had no place in the town (ValleyCraftStations opens them).
	{"id": "flagon_kitchen", "kind": "craft", "mech": "kitchen", "prop": "the Flagon's yard kitchen",
		"want": Vector2(-16.5, -22.0), "search": 7.0, "face": "point", "face_at": Vector2(-14.5, -14.5), "road_min": 1.0},
	{"id": "wise_bench", "kind": "craft", "mech": "bench", "prop": "the wise-woman's bench",
		"want": Vector2(-22.0, 15.0), "search": 9.0, "face": "point", "face_at": Vector2(-8.5, 6.5), "road_min": 1.5},
	# W crafts two: the weaver's loom by her door, the potter's wheel and kiln by the south cottage.
	{"id": "weavers_loom", "kind": "craft", "mech": "loom", "prop": "the weaver's loom",  # l10n: ok (the station's words are valley_economy_binding's)
		"want": Vector2(4.0, -30.0), "search": 11.0, "further": 20.0, "face": "point", "face_at": Vector2(-6.0, -22.0), "road_min": 1.0},
	{"id": "potters_yard", "kind": "craft", "mech": "wheel", "prop": "the potter's wheel",  # l10n: ok (the station's words are valley_economy_binding's)
		"want": Vector2(-10.0, 26.0), "search": 12.0, "face": "point", "face_at": Vector2(-8.5, 6.5), "road_min": 1.0},
]

var host: Node = null
var world: ValleyWorld = null
var visuals := true
## id -> {id, kind, mech, prop, pos: Vector3 (ground origin), yaw, use: Vector3, footprint: Rect2 (local m),
##        samples: Array[Vector3] (world, at each sample's own ground), moved_m, flat: bool, node}
var placed: Dictionary = {}
var wrecks: Dictionary = {}          # traffic id -> {pos: Vector3, yaw: float, node}
var pennant: MeshInstance3D = null
var pennant_tid := 0
var _accum := 0.0
var _keep: Array = []                # [Vector3(x, z, r)] circles props keep out of
var _keep_rects: Array = []          # [Rect2] (world) lots and yards
var _legs: Array = []                # [[Vector2, Vector2]] resident patrol legs
var _landscape_id := 0               # the landscape the props were placed on


## The node under `p_host` (a LivingValley), created on first use.
static func of(p_host: Node) -> ValleyGroundedProps:
	var _qt := ValleyLife.QB()
	var _qr: ValleyGroundedProps = of_q75(p_host)
	ValleyLife.QE("valley_grounded_props.of", _qt)
	return _qr


static func of_q75(p_host: Node) -> ValleyGroundedProps:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyGroundedProps:
		return n as ValleyGroundedProps
	var nb := ValleyGroundedProps.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


## Where a mechanic's prop is used from (on the ground), or null when it is not placed.
static func use_point_of(p_host: Node, prop_id: String) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = use_point_of_q75(p_host, prop_id)
	ValleyLife.QE("valley_grounded_props.use_point_of", _qt)
	return _qr


static func use_point_of_q75(p_host: Node, prop_id: String) -> Variant:
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	if not (n is ValleyGroundedProps):
		return null
	var rec: Dictionary = (n as ValleyGroundedProps).placed.get(prop_id, {})
	return rec.get("use", null)


# ------------------------------------------------------------------ building

## Places every prop on `p_world` (idempotent: the same world keeps its props).
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var _qt := ValleyLife.QB()
	build_q75(p_world, p_visuals)
	ValleyLife.QE("valley_grounded_props.build", _qt)


func build_q75(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null or p_world.landscape.voxel_field == null:
		return
	# Travel and a quick load rebuild the same ValleyWorld in place with a new landscape (each hamlet has its own
	# terrain): the props are placed again on it.
	if p_world == world and not placed.is_empty() and p_world.landscape.get_instance_id() == _landscape_id:
		return
	clear()
	world = p_world
	_landscape_id = p_world.landscape.get_instance_id()
	visuals = p_visuals
	_gather_keepouts()
	for spec: Dictionary in SPECS:
		var rec := _place(spec)
		if rec.is_empty():
			push_warning("ValleyGroundedProps: no clear ground for %s near %s" % [spec["id"], spec["want"]])
			continue
		placed[String(spec["id"])] = rec
		var fp: Rect2 = rec["footprint"]
		var c := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
		_keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.5))
		var pxf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
		rec["body"] = _make_body("PropBody_" + String(spec["id"]), String(spec["id"]), pxf)   # polish-r4: one box each
		if visuals:
			rec["node"] = _make_node("Prop_" + String(spec["id"]), String(spec["id"]), pxf)


func clear() -> void:
	var _qt := ValleyLife.QB()
	clear_q75()
	ValleyLife.QE("valley_grounded_props.clear", _qt)


func clear_q75() -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	placed.clear()
	wrecks.clear()
	pennant = null
	pennant_tid = 0
	_keep.clear()
	_near_cells.clear()
	_keep_rects.clear()
	_legs.clear()


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q75()
	ValleyLife.QE("valley_grounded_props._exit_tree", _qt)


func _exit_tree_q75() -> void:
	clear()
	world = null
	host = null


## The prop's models (the `placed` table) as [{model, xf}] in the prop's own frame.
static func parts_of(prop: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = parts_of_q75(prop)
	ValleyLife.QE("valley_grounded_props.parts_of", _qt)
	return _qr


static func parts_of_q75(prop: String) -> Array:
	var doc := AiVoxelModels.doc()
	var out: Array = []
	for p_v: Variant in ((doc.get("placed", {}) as Dictionary).get(prop, []) as Array):
		var p := p_v as Dictionary
		var at: Array = p["at"]
		var xf := Transform3D(Basis(Vector3.UP, float(int(p.get("turn", 0))) * PI * 0.5), Vector3(float(at[0]), float(at[1]), float(at[2])) * S)
		var m := String(p["model"])
		if m.begins_with("@"):
			for a_v: Variant in ((doc.get("assemblies", {}) as Dictionary).get(m.substr(1), []) as Array):
				var a := a_v as Dictionary
				var aat: Array = a["at"]
				out.append({"model": String(a["model"]), "xf": xf * Transform3D(Basis.IDENTITY, Vector3(float(aat[0]), float(aat[1]), float(aat[2])) * S)})
		else:
			out.append({"model": m, "xf": xf})
	return out


## The prop's footprint on the ground plane, in its own frame (metres): the union of its parts' boxes.
static func footprint_of(prop: String) -> Rect2:
	var _qt := ValleyLife.QB()
	var _qr: Rect2 = footprint_of_q75(prop)
	ValleyLife.QE("valley_grounded_props.footprint_of", _qt)
	return _qr


static func footprint_of_q75(prop: String) -> Rect2:
	var r := Rect2()
	var first := true
	for p: Dictionary in parts_of(prop):
		var m := AiVoxelModels.model(String(p["model"]))
		var sz: Array = m.get("size", [1, 1, 1])
		var o: Array = m.get("origin", [0, 0, 0])
		var xf: Transform3D = p["xf"]
		for cx: float in [-float(o[0]), float(sz[0]) - float(o[0])]:
			for cz: float in [-float(o[2]), float(sz[2]) - float(o[2])]:
				var w := xf * (Vector3(cx, 0.0, cz) * S)
				var pt := Vector2(w.x, w.z)
				if first:
					r = Rect2(pt, Vector2.ZERO)
					first = false
				else:
					r = r.expand(pt)
	return r


## The model's `use` marker (or its origin) through the prop's first part, in the prop's frame (metres).
static func use_local(prop: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = use_local_q75(prop)
	ValleyLife.QE("valley_grounded_props.use_local", _qt)
	return _qr


static func use_local_q75(prop: String) -> Vector3:
	var parts := parts_of(prop)
	if parts.is_empty():
		return Vector3.ZERO
	var p: Dictionary = parts[0]
	var mk: Dictionary = AiVoxelModels.model(String(p["model"])).get("markers", {})
	var u: Array = mk.get("use", [0, 0, 0])
	return (p["xf"] as Transform3D) * (Vector3(float(u[0]), 0.0, float(u[2])) * S)


## The prop's voxel bounds in its own frame (metres): the union of its parts' model boxes, height included.
static func bounds_of(prop: String) -> AABB:
	var _qt := ValleyLife.QB()
	var _qr: AABB = bounds_of_q75(prop)
	ValleyLife.QE("valley_grounded_props.bounds_of", _qt)
	return _qr


static func bounds_of_q75(prop: String) -> AABB:
	var r := AABB()
	var first := true
	for p: Dictionary in parts_of(prop):
		var m := AiVoxelModels.model(String(p["model"]))
		var sz: Array = m.get("size", [1, 1, 1])
		var o: Array = m.get("origin", [0, 0, 0])
		var xf: Transform3D = p["xf"]
		for cx: float in [-float(o[0]), float(sz[0]) - float(o[0])]:
			for cy: float in [-float(o[1]), float(sz[1]) - float(o[1])]:
				for cz: float in [-float(o[2]), float(sz[2]) - float(o[2])]:
					var w := xf * (Vector3(cx, cy, cz) * S)
					if first:
						r = AABB(w, Vector3.ZERO)
						first = false
					else:
						r = r.expand(w)
	return r


## polish-r4 (PC lead): a prop is solid. One static box from its voxel bounds, on the world layer (1) the
## actors collide with; built with or without visuals (headless too), so a player cannot walk through it.
func _make_body(node_name: String, prop: String, xf: Transform3D) -> StaticBody3D:
	var _qt := ValleyLife.QB()
	var _qr: StaticBody3D = _make_body_q75(node_name, prop, xf)
	ValleyLife.QE("valley_grounded_props._make_body", _qt)
	return _qr


func _make_body_q75(node_name: String, prop: String, xf: Transform3D) -> StaticBody3D:
	var boxes: Array[AABB] = []
	if prop in COMPOUND_PROPS:
		boxes = boxes_of(prop)
	else:
		boxes.append(bounds_of(prop))
	if boxes.is_empty() or boxes[0].size == Vector3.ZERO:
		return null
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = xf
	for i in boxes.size():
		var cs := CollisionShape3D.new()
		cs.name = "Box%d" % i
		var box := BoxShape3D.new()
		box.size = boxes[i].size
		cs.shape = box
		cs.position = boxes[i].get_center()
		body.add_child(cs)
	add_child(body)
	return body


## Compound collision for a prop with an open interior: its standing voxels (everything above the one-voxel ground
## layer it lays on the terrain, which stays walkable) grouped in columns of SEGMENT_VOX x SEGMENT_VOX voxels, one box
## over each column's voxels: a post, a run of rope or rail, the pell. Prop frame, metres; sorted for determinism.
static func boxes_of(prop: String) -> Array[AABB]:
	var _qt := ValleyLife.QB()
	var _qr: Array[AABB] = boxes_of_q75(prop)
	ValleyLife.QE("valley_grounded_props.boxes_of", _qt)
	return _qr


static func boxes_of_q75(prop: String) -> Array[AABB]:
	var by_cell: Dictionary = {}
	var half := Vector3.ONE * (S * 0.5)
	for p: Dictionary in parts_of(prop):
		var m := AiVoxelModels.model(String(p["model"]))
		var o: Array = m.get("origin", [0, 0, 0])
		var xf: Transform3D = p["xf"]
		for v_v: Variant in AiVoxelModels.cells_of(String(p["model"])):
			var v: Array = v_v
			var c := xf * (Vector3(float(v[0]) - float(o[0]) + 0.5, float(v[1]) - float(o[1]) + 0.5, float(v[2]) - float(o[2]) + 0.5) * S)
			if c.y < S:
				continue
			var key := Vector2i(floori(c.x / (S * SEGMENT_VOX)), floori(c.z / (S * SEGMENT_VOX)))
			var cube := AABB(c - half, half * 2.0)
			by_cell[key] = (by_cell[key] as AABB).merge(cube) if by_cell.has(key) else cube
	var keys := by_cell.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var out: Array[AABB] = []
	for k: Vector2i in keys:
		var a: AABB = by_cell[k]
		out.append(AABB(Vector3(a.position.x, 0.0, a.position.z), Vector3(a.size.x, a.end.y, a.size.z)))   # down to the ground
	return out


func _make_node(node_name: String, prop: String, xf: Transform3D) -> MeshInstance3D:
	var _qt := ValleyLife.QB()
	var _qr: MeshInstance3D = _make_node_q75(node_name, prop, xf)
	ValleyLife.QE("valley_grounded_props._make_node", _qt)
	return _qr


func _make_node_q75(node_name: String, prop: String, xf: Transform3D) -> MeshInstance3D:
	var me := AiVoxelModels.merged(parts_of(prop))
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = xf
	add_child(mi)
	return mi


# ------------------------------------------------------------------ where things may stand

func _gather_keepouts() -> void:
	var _qt := ValleyLife.QB()
	_gather_keepouts_q75()
	ValleyLife.QE("valley_grounded_props._gather_keepouts", _qt)


func _gather_keepouts_q75() -> void:
	var ls := world.landscape
	if ls.site_plan != null:
		for st: Dictionary in ls.site_plan.sites:
			var p: Vector2 = st["pos"]
			var half: Vector2 = st.get("half", Vector2.ZERO)
			if half != Vector2.ZERO:
				_keep_rects.append(Rect2(p - half, half * 2.0))
			else:
				_keep.append(Vector3(p.x, p.y, maxf(float(st.get("radius", 0.0)), 1.5) + 0.5))
		for ep: Array in ls.site_plan.extra_pads:
			var c: Vector2 = ep[0]
			var h: Vector2 = ep[4] if ep.size() > 4 else Vector2.ZERO
			if h != Vector2.ZERO:
				_keep_rects.append(Rect2(c - h, h * 2.0))
			elif float(ep[1]) > 0.0:
				_keep.append(Vector3(c.x, c.y, float(ep[1])))
	for k: String in ls.combat_anchors:
		var a: Dictionary = ls.combat_anchors[k]
		var c3: Vector3 = a["center"]
		_keep.append(Vector3(c3.x, c3.z, minf(float(a.get("radius", 8.0)), 12.0)))
	for k2: String in ls.landmarks:
		var l3: Vector3 = ls.landmarks[k2]
		_keep.append(Vector3(l3.x, l3.z, 2.5))
	# The notice board and the wanted post beside it: who reads there does not stand at a craftsman's prop (test_z_belorgard_fit FIT1).
	for post: Vector3 in [ValleyDeeds.NOTICE_BOARD_POS, ValleyVillains.WANTED_POS]:
		_keep.append(Vector3(post.x, post.z, 2.5))
	# The residents' places (seats, tables, work spots) and the watch's patrol legs (data/ai/belorgard_places.json).
	var places := AiData.load_doc("belorgard_places")
	var zones: Dictionary = places.get("zones", {})
	for zk: String in zones:
		var z: Dictionary = zones[zk]
		for d_v: Variant in (z.get("fallback_doors", {}) as Dictionary).values():
			if d_v is Array and (d_v as Array).size() == 2:
				_keep.append(Vector3(float((d_v as Array)[0]), float((d_v as Array)[1]), 2.0))     # doors and doorstep seats
		if not (z.get("pos") is Array):
			continue
		var zp: Array = z["pos"]
		var origin := Vector2(float(zp[0]), float(zp[1]))
		var yaw := float(z.get("frame_yaw_rad", 0.0))
		var spots: Array = []
		for an_v: Variant in (z.get("anchors", {}) as Dictionary).values():
			if an_v is Array:
				for pt_v: Variant in (an_v as Array):
					if pt_v is Array and (pt_v as Array).size() == 2 and (pt_v as Array)[0] is Array:
						spots.append_array(pt_v as Array)        # a row: its two ends
					else:
						spots.append(pt_v)
		for s_v: Variant in (z.get("seats", []) as Array):
			spots.append((s_v as Dictionary).get("offset", [0, 0]))
		for t_v: Variant in (z.get("tables", []) as Array):
			spots.append((t_v as Dictionary).get("offset", [0, 0]))
		_keep.append(Vector3(origin.x, origin.y, 2.0))
		for o_v: Variant in spots:
			if not (o_v is Array) or (o_v as Array).size() != 2 or not ((o_v as Array)[0] is float or (o_v as Array)[0] is int):
				continue
			var o: Array = o_v
			var w := Basis(Vector3.UP, yaw) * Vector3(float(o[0]), 0.0, float(o[1]))
			_keep.append(Vector3(origin.x + w.x, origin.y + w.z, 1.6))
	for lp_v: Variant in (places.get("patrol_loops", {}) as Dictionary).values():
		var posts: Array = (lp_v as Dictionary).get("posts", [])
		for i in posts.size():
			var a2: Array = posts[i]
			var b2: Array = posts[(i + 1) % posts.size()]
			_legs.append([Vector2(float(a2[0]), float(a2[1])), Vector2(float(b2[0]), float(b2[1]))])


func _tree_near(x: float, z: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _tree_near_q75(x, z)
	ValleyLife.QE("valley_grounded_props._tree_near", _qt)
	return _qr


func _tree_near_q75(x: float, z: float) -> bool:
	var ow: Variant = world.overworld
	if ow == null:
		return false
	var cells: Dictionary = (ow as Object).get("_tree_cells")
	var c := Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0)))
	return cells.has(c)


## Why a world point cannot be under a prop ("" when it can).
func _blocked(p: Vector2, spec: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _blocked_q75(p, spec)
	ValleyLife.QE("valley_grounded_props._blocked", _qt)
	return _qr


func _blocked_q75(p: Vector2, spec: Dictionary) -> String:
	if not world.world_bounds.grow(-6.0).has_point(p):
		return "edge"
	var road := world.road_edge_at(p.x, p.y)
	if road < float(spec.get("road_min", 2.0)):
		return "road"
	if world.river_edge_at(p.x, p.y) < 2.0 or world.terrain_y_at(p.x, p.y) < world.water_level_at(p.x, p.y) + 0.4:
		return "water"
	var near := _kept_near(p)
	for k: Vector3 in near[0]:
		if (p.x - k.x) * (p.x - k.x) + (p.y - k.y) * (p.y - k.y) < k.z * k.z:
			return "site"
	for r: Rect2 in near[1]:
		if r.grow(0.5).has_point(p):
			return "lot"
	for leg: Array in near[2]:
		if Geometry2D.get_closest_point_to_segment(p, leg[0], leg[1]).distance_to(p) < 1.4:
			return "patrol"
	if _tree_near(p.x, p.y):
		return "tree"
	if world.overworld != null and world.overworld.plant_within(p.x, p.y, 1.0):
		return "plant"                                   # a shrub, a stone or a fallen trunk
	return ""


const NEAR_CELL_M := 4.0
var _near_cells: Dictionary = {}       # Vector2i -> [circles, lots, patrol legs] that reach into the cell: a finder asks some 100,000 points
var _near_n := Vector3i.ZERO           # how many of each there were when the cells were made


func _kept_near(p: Vector2) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _kept_near_q75(p)
	ValleyLife.QE("valley_grounded_props._kept_near", _qt)
	return _qr


func _kept_near_q75(p: Vector2) -> Array:
	var n := Vector3i(_keep.size(), _keep_rects.size(), _legs.size())
	if n != _near_n:
		_near_cells.clear()
		_near_n = n
	var c := Vector2i((p / NEAR_CELL_M).floor())
	var had: Variant = _near_cells.get(c)
	if had != null:
		return had
	var box := Rect2(Vector2(c) * NEAR_CELL_M, Vector2.ONE * NEAR_CELL_M).grow(0.01)
	var mid := box.get_center()
	var out_r := box.size.length() * 0.5
	var out := [_keep.filter(func(k: Vector3) -> bool: return Vector2(k.x, k.y).distance_to(mid) < k.z + out_r),
		_keep_rects.filter(func(r: Rect2) -> bool: return r.grow(0.5).intersects(box, true)),
		_legs.filter(func(leg: Array) -> bool: return Geometry2D.get_closest_point_to_segment(mid, leg[0], leg[1]).distance_to(mid) < 1.4 + out_r)]
	_near_cells[c] = out
	return out


func _yaw_for(spec: Dictionary, at: Vector2) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _yaw_for_q75(spec, at)
	ValleyLife.QE("valley_grounded_props._yaw_for", _qt)
	return _qr


func _yaw_for_q75(spec: Dictionary, at: Vector2) -> float:
	var target := at + Vector2(0.0, 1.0)
	match String(spec["face"]):
		"point":
			target = spec["face_at"]
		"anchor":
			var a: Dictionary = world.landscape.combat_anchors.get(String(spec["anchor"]), {})
			var c: Vector3 = a.get("center", Vector3(at.x, 0.0, at.y + 1.0))
			target = Vector2(c.x, c.z)
		"road":
			target = at + _toward_road(at)
	var d := target - at
	return atan2(d.x, d.y) if d.length() > 0.01 else 0.0


## The direction (unit) toward the nearest road from `at`, by the road-edge field's slope.
func _toward_road(at: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _toward_road_q75(at)
	ValleyLife.QE("valley_grounded_props._toward_road", _qt)
	return _qr


func _toward_road_q75(at: Vector2) -> Vector2:
	var e := 0.75
	var g := Vector2(world.road_edge_at(at.x + e, at.y) - world.road_edge_at(at.x - e, at.y), world.road_edge_at(at.x, at.y + e) - world.road_edge_at(at.x, at.y - e))
	return -g.normalized() if g.length() > 1e-4 else Vector2(0.0, 1.0)


## World sample points of a footprint (local Rect2, m) at `at`, turned by `yaw`.
static func _samples(fp: Rect2, at: Vector2, yaw: float) -> Array[Vector2]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector2] = _samples_q75(fp, at, yaw)
	ValleyLife.QE("valley_grounded_props._samples", _qt)
	return _qr


static func _samples_q75(fp: Rect2, at: Vector2, yaw: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var nx := maxi(1, int(ceil(fp.size.x / SAMPLE_M)))
	var nz := maxi(1, int(ceil(fp.size.y / SAMPLE_M)))
	var b := Basis(Vector3.UP, yaw)
	for i in nx + 1:
		for j in nz + 1:
			var lx := fp.position.x + fp.size.x * float(i) / float(nx)
			var lz := fp.position.y + fp.size.y * float(j) / float(nz)
			var w := b * Vector3(lx, 0.0, lz)
			out.append(at + Vector2(w.x, w.z))
	return out


## Is a corner or the middle of a footprint blocked, or do they lie more than `rise` apart? Then it cannot stand there, and its
## some hundred samples need not be looked at.
func _corner_blocked(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, rise: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _corner_blocked_q75(spec, fp, at, yaw, rise)
	ValleyLife.QE("valley_grounded_props._corner_blocked", _qt)
	return _qr


func _corner_blocked_q75(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, rise: float) -> bool:
	var lo := INF
	var hi := -INF
	for l: Vector2 in [fp.get_center(), fp.position, fp.end, Vector2(fp.position.x, fp.end.y), Vector2(fp.end.x, fp.position.y)]:
		var w := Basis(Vector3.UP, yaw) * Vector3(l.x, 0.0, l.y)
		var p := at + Vector2(w.x, w.z)
		var h := world.terrain_y_at(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
		if hi - lo > rise or _blocked(p, spec) != "":
			return true
	return false


## Tries `at`: {} when the prop cannot stand there, else {y, flat, low_share}.
func _fit(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, use_l: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _fit_q75(spec, fp, at, yaw, use_l)
	ValleyLife.QE("valley_grounded_props._fit", _qt)
	return _qr


func _fit_q75(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, use_l: Vector3) -> Dictionary:
	if spec.has("road_max"):
		var u := at + Vector2((Basis(Vector3.UP, yaw) * use_l).x, (Basis(Vector3.UP, yaw) * use_l).z)
		if world.road_edge_at(u.x, u.y) > float(spec["road_max"]):
			return {}
	if _corner_blocked(spec, fp, at, yaw, STEP_M + 0.001):
		return {}
	var pts := _samples(fp, at, yaw)
	var lo := INF
	var hi := -INF
	for p in pts:
		if _blocked(p, spec) != "":
			return {}
		var h := world.terrain_y_at(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	if hi - lo > STEP_M + 0.001:
		return {}
	var low := 0
	for p in pts:
		if world.terrain_y_at(p.x, p.y) <= lo + LEVEL_M:
			low += 1
	var u2 := Basis(Vector3.UP, yaw) * use_l
	# It stands at the lowest ground under it, so nothing floats, and that is the ground at its origin and its use point, to LEVEL_M.
	if world.terrain_y_at(at.x, at.y) > lo + LEVEL_M or world.terrain_y_at(at.x + u2.x, at.y + u2.z) > lo + LEVEL_M:
		return {}
	return {"y": lo, "flat": hi - lo <= LEVEL_M, "most_level": float(low) / float(pts.size()) >= 0.8 or hi - lo <= LEVEL_M * 2.0}


func _place(spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _place_q75(spec)
	ValleyLife.QE("valley_grounded_props._place", _qt)
	return _qr


func _place_q75(spec: Dictionary) -> Dictionary:
	var reach := float(spec.get("search", 10.0))
	var rec := _place_within(spec, reach)
	var on: Variant = spec.get("further", [])
	for further: float in (on if on is Array else [on]):         # wider only where nothing nearer is clear: what stood keeps its place
		if not rec.is_empty():
			break
		rec = _place_within(spec, further, reach)
		reach = further
	return rec


## The rings within `reach`; those within `from` were looked at before.
func _place_within(spec: Dictionary, reach: float, from := -1.0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _place_within_q75(spec, reach, from)
	ValleyLife.QE("valley_grounded_props._place_within", _qt)
	return _qr


func _place_within_q75(spec: Dictionary, reach: float, from := -1.0) -> Dictionary:
	var prop := String(spec["id"])
	var fp := footprint_of(prop)
	if fp.size == Vector2.ZERO:
		return {}
	var use_l := use_local(prop)
	var want: Vector2 = spec["want"]
	var best: Dictionary = {}
	# Rings of candidates outward from the wanted spot; the first fully level spot wins, else the nearest spot
	# that is level under most of the prop (one 0.25 m step at most, under its edge; or a slope that rises twice LEVEL_M across it,
	# which its foot goes into on the high side).
	var grain := SAMPLE_M if from < 0.0 else FAR_GRAIN_M
	var n := int(ceil(reach / grain))
	for ring in range(int(ceil(from / grain)) if from >= 0.0 else 0, n + 1):
		var cands: Array[Vector2] = []
		if ring == 0:
			cands.append(want)
		else:
			var steps := ring * 8
			for k in steps:
				var a := TAU * float(k) / float(steps)
				cands.append(want + Vector2(cos(a), sin(a)) * float(ring) * grain)
		for at: Vector2 in cands:
			var yaw := _yaw_for(spec, at)
			var fit := _fit(spec, fp, at, yaw, use_l)
			if fit.is_empty():
				continue
			if bool(fit["flat"]):
				return _record(spec, fp, at, yaw, fit, use_l)
			if best.is_empty() and bool(fit["most_level"]):
				best = {"at": at, "yaw": yaw, "fit": fit}
		if not best.is_empty() and ring * grain >= 2.0 + (best["at"] as Vector2).distance_to(want):
			break
	if best.is_empty():
		return {}
	return _record(spec, fp, best["at"], float(best["yaw"]), best["fit"], use_l)


func _record(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, fit: Dictionary, use_l: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _record_q75(spec, fp, at, yaw, fit, use_l)
	ValleyLife.QE("valley_grounded_props._record", _qt)
	return _qr


func _record_q75(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, fit: Dictionary, use_l: Vector3) -> Dictionary:
	var pos := Vector3(at.x, float(fit["y"]), at.y)
	var b := Basis(Vector3.UP, yaw)
	var samples: Array[Vector3] = []
	for p in _samples(fp, at, yaw):
		samples.append(Vector3(p.x, world.terrain_y_at(p.x, p.y), p.y))
	return {"id": String(spec["id"]), "kind": String(spec["kind"]), "mech": String(spec["mech"]), "prop": String(spec["prop"]),
		"pos": pos, "yaw": yaw, "use": pos + b * use_l, "footprint": fp, "samples": samples,
		"moved_m": at.distance_to(spec["want"] as Vector2), "flat": bool(fit["flat"])}


# ------------------------------------------------------------------ caravans: the raided cart and the pennant

func _econ() -> ValleyEconomyBinding:
	var _qt := ValleyLife.QB()
	var _qr: ValleyEconomyBinding = _econ_q75()
	ValleyLife.QE("valley_grounded_props._econ", _qt)
	return _qr


func _econ_q75() -> ValleyEconomyBinding:
	var n := host.get_node_or_null(ValleyEconomyBinding.NODE_NAME) if host != null else null
	return n as ValleyEconomyBinding


func _traffic() -> RoadTraffic:
	var _qt := ValleyLife.QB()
	var _qr: RoadTraffic = _traffic_q75()
	ValleyLife.QE("valley_grounded_props._traffic", _qt)
	return _qr


func _traffic_q75() -> RoadTraffic:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).traffic != null and is_instance_valid((ai as AiDirector).traffic):
		return (ai as AiDirector).traffic
	return null


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q75(dt)
	ValleyLife.QE("valley_grounded_props._process", _qt)


func _process_q75(dt: float) -> void:
	_accum += dt
	if _accum < TICK_S or world == null:
		return
	_accum = 0.0
	if is_instance_valid(world) and world.landscape != null and is_instance_valid(world.landscape) \
			and world.landscape.get_instance_id() != _landscape_id:
		build(world, visuals)   # the world was rebuilt for another hamlet (travel, quick load)
	sync_caravans()


## Parks every raided cart as a wreck by the verge and flies the pennant on the cart the local slot escorts.
func sync_caravans() -> void:
	var _qt := ValleyLife.QB()
	sync_caravans_q75()
	ValleyLife.QE("valley_grounded_props.sync_caravans", _qt)


func sync_caravans_q75() -> void:
	var econ := _econ()
	if econ == null or econ.caravans == null:
		return
	var cv := econ.caravans
	var traffic := _traffic()
	var raw: Array = traffic.roster() if traffic != null else []
	var raided := {}
	for p: Dictionary in cv.parties():
		var tid := int(p["traffic_id"])
		if String(p["status"]) != "raided":
			continue
		raided[tid] = true
		var note: Dictionary = cv.noted(tid).get("wreck", {})
		if note.is_empty():
			note = _wreck_spot(p, raw)
			cv.note(tid, "wreck", note)
		if wrecks.has(tid) and not _same_note((wrecks[tid] as Dictionary).get("note", {}), note):
			_drop_wreck(tid, traffic)             # a load put it somewhere else
		if not wrecks.has(tid):
			_add_wreck(tid, note)
		if traffic != null:
			traffic.parked[tid] = true
	# A load can bring back a cart that was not yet raided: its wreck goes and it rolls again.
	for tid2: int in wrecks.keys():
		if not raided.has(tid2):
			_drop_wreck(tid2, traffic)
	_sync_pennant(econ, raw)


## Two wreck notes name the same place (a save's JSON turns the whole millimetres into floats).
static func _same_note(a: Dictionary, b: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _same_note_q75(a, b)
	ValleyLife.QE("valley_grounded_props._same_note", _qt)
	return _qr


static func _same_note_q75(a: Dictionary, b: Dictionary) -> bool:
	for k: String in ["x_mm", "y_mm", "z_mm", "yaw_mrad"]:
		if roundi(float(a.get(k, 0))) != roundi(float(b.get(k, 0))):
			return false
	return true


func _drop_wreck(tid: int, traffic: RoadTraffic) -> void:
	var _qt := ValleyLife.QB()
	_drop_wreck_q75(tid, traffic)
	ValleyLife.QE("valley_grounded_props._drop_wreck", _qt)


func _drop_wreck_q75(tid: int, traffic: RoadTraffic) -> void:
	for key: String in ["node", "body"]:
		var n: Variant = (wrecks[tid] as Dictionary).get(key, null)
		if n is Node and is_instance_valid(n):
			remove_child(n as Node)
			(n as Node).free()
	wrecks.erase(tid)
	if traffic != null:
		traffic.parked.erase(tid)


func _wreck_spot(p: Dictionary, raw: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _wreck_spot_q75(p, raw)
	ValleyLife.QE("valley_grounded_props._wreck_spot", _qt)
	return _qr


func _wreck_spot_q75(p: Dictionary, raw: Array) -> Dictionary:
	var at: Vector3 = p["pos"]
	var yaw := 0.0
	for r: Dictionary in raw:
		if int(r["id"]) == int(p["traffic_id"]):
			at = r["pos"]
			yaw = float(r.get("yaw", 0.0))
	var a2 := Vector2(at.x, at.z)
	var out := _toward_road(a2) * -1.0                   # away from the road's middle, toward its nearer verge
	var e := world.road_edge_at(a2.x, a2.y)
	var spot := a2 + out * maxf(0.0, -e + VERGE_M)
	# The cart lies along the road with its spill (local -x) on the side away from the road.
	var fwd := Vector2(sin(yaw), cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))         # Basis(UP, yaw) * +x
	if right.dot(out) < 0.0:
		yaw += PI
		fwd = -fwd
	# Along the verge (up to 8 m either way, a little further out) the nearest spot whose ground is level under
	# the wreck, else one where the axle stands on the lowest ground under it (nothing floats either way).
	var fp := footprint_of("cart_raided")
	var best := spot
	var best_lo := INF
	var found := false
	for k in 33:
		var along := float((k + 1) / 2) * 0.5 * (1.0 if k % 2 == 0 else -1.0)
		for o: float in [0.0, 0.5, 1.0]:
			var c := spot + fwd * along + out * o
			if world.road_edge_at(c.x, c.y) < VERGE_M - 0.3:
				continue
			var lo := INF
			var hi := -INF
			for sp in _samples(fp, c, yaw):
				var h := world.terrain_y_at(sp.x, sp.y)
				lo = minf(lo, h)
				hi = maxf(hi, h)
			var at_low := world.terrain_y_at(c.x, c.y) <= lo + LEVEL_M
			if at_low and hi - lo <= LEVEL_M:
				best = c
				best_lo = lo
				found = true
				break
			if at_low and not is_finite(best_lo):
				best = c
				best_lo = lo
		if found:
			break
	if not is_finite(best_lo):
		best_lo = INF
		for sp2 in _samples(fp, spot, yaw):
			best_lo = minf(best_lo, world.terrain_y_at(sp2.x, sp2.y))
	return {"x_mm": roundi(best.x * 1000.0), "y_mm": roundi(best_lo * 1000.0), "z_mm": roundi(best.y * 1000.0), "yaw_mrad": roundi(fposmod(yaw, TAU) * 1000.0)}


func _add_wreck(tid: int, note: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_add_wreck_q75(tid, note)
	ValleyLife.QE("valley_grounded_props._add_wreck", _qt)


func _add_wreck_q75(tid: int, note: Dictionary) -> void:
	var pos := Vector3(roundi(float(note.get("x_mm", 0))), roundi(float(note.get("y_mm", 0))), roundi(float(note.get("z_mm", 0)))) / 1000.0
	if world.ground_moved_since(pos.x, pos.z):
		pos.y = world.terrain_y_at(pos.x, pos.z)      # the verge it lay on has changed since the save
	var yaw := float(note.get("yaw_mrad", 0)) / 1000.0
	var rec := {"pos": pos, "yaw": yaw, "use": pos + Basis(Vector3.UP, yaw) * use_local("cart_raided"), "node": null, "note": note.duplicate()}
	rec["body"] = _make_body("RaidedCartBody_%d" % tid, "cart_raided", Transform3D(Basis(Vector3.UP, yaw), pos))
	if visuals:
		rec["node"] = _make_node("RaidedCart_%d" % tid, "cart_raided", Transform3D(Basis(Vector3.UP, yaw), pos))
	wrecks[tid] = rec


## The caravans' roster with each wrecked cart where its wreck stands (ValleyEconomyBinding._traffic_roster).
func fix_roster(roster: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = fix_roster_q75(roster)
	ValleyLife.QE("valley_grounded_props.fix_roster", _qt)
	return _qr


func fix_roster_q75(roster: Array) -> Array:
	if wrecks.is_empty():
		return roster
	var out: Array = []
	for r_v: Variant in roster:
		var r := r_v as Dictionary
		if wrecks.has(int(r.get("id", 0))):
			r = r.duplicate()
			r["pos"] = (wrecks[int(r["id"])] as Dictionary)["pos"]
			r["moving"] = false
			r["wreck"] = true   # placed by the verge: ValleyCaravanParties.nearest still lets it be met
		out.append(r)
	return out


func _sync_pennant(econ: ValleyEconomyBinding, raw: Array) -> void:
	var _qt := ValleyLife.QB()
	_sync_pennant_q75(econ, raw)
	ValleyLife.QE("valley_grounded_props._sync_pennant", _qt)


func _sync_pennant_q75(econ: ValleyEconomyBinding, raw: Array) -> void:
	var slot := int(host.get("local_slot")) if host != null and host.get("local_slot") != null else 0
	var esc := econ.caravans.escort_of(slot)
	var tid := int(esc.get("traffic_id", 0)) if not esc.is_empty() else 0
	var entry: Dictionary = {}
	for r: Dictionary in raw:
		if int(r["id"]) == tid:
			entry = r
	pennant_tid = tid if not entry.is_empty() else 0
	if pennant_tid == 0 or not visuals or not bool(entry.get("drawn", false)):
		if pennant != null:
			pennant.visible = false
		return
	if pennant == null:
		pennant = AiVoxelModels.make("cart_pennant")
		if pennant == null:
			return
		pennant.name = "EscortPennant"
		add_child(pennant)
	pennant.visible = true
	pennant.transform = pennant_xf(entry)


## Where the pennant stands on a roster cart: the cart's transform as RoadTraffic draws it, then the mount.
func pennant_xf(entry: Dictionary) -> Transform3D:
	var _qt := ValleyLife.QB()
	var _qr: Transform3D = pennant_xf_q75(entry)
	ValleyLife.QE("valley_grounded_props.pennant_xf", _qt)
	return _qr


func pennant_xf_q75(entry: Dictionary) -> Transform3D:
	var wagon := bool(entry.get("wagon", false))
	var yaw := float(entry.get("yaw", 0.0))
	var gp: Vector3 = entry["pos"]
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var behind := RoadTraffic.WAGON_BEHIND_M if wagon else RoadTraffic.CART_BEHIND_M
	var cp := gp - fwd * behind
	cp.y = world.ground_y_at(cp.x, cp.z)
	var tilt := -atan2(gp.y - cp.y, behind)
	var cb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(tilt, -0.3, 0.3))
	return Transform3D(cb, cp + cb * ((PENNANT_WAGON if wagon else PENNANT_CART) * S))
