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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd of:84")
	if n is ValleyGroundedProps:
		return n as ValleyGroundedProps
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd of:86")
	var nb := ValleyGroundedProps.new()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd of:87")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd of:88")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd of:89")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd of:90")
	return nb


## Where a mechanic's prop is used from (on the ground), or null when it is not placed.
static func use_point_of(p_host: Node, prop_id: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_point_of:96")
	if not (n is ValleyGroundedProps):
		return null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_point_of:98")
	var rec: Dictionary = (n as ValleyGroundedProps).placed.get(prop_id, {})
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_point_of:99")
	return rec.get("use", null)


# ------------------------------------------------------------------ building

## Places every prop on `p_world` (idempotent: the same world keeps its props).
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null or p_world.landscape.voxel_field == null:
		return
	# Travel and a quick load rebuild the same ValleyWorld in place with a new landscape (each hamlet has its own
	# terrain): the props are placed again on it.
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:110")
	if p_world == world and not placed.is_empty() and p_world.landscape.get_instance_id() == _landscape_id:
		return
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:112")
	clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:113")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:114")
	_landscape_id = p_world.landscape.get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:115")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:116")
	_gather_keepouts()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd build:117")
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
	var zzt := Time.get_ticks_usec()
	for c in get_children():
		remove_child(c)
		c.free()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:136")
	placed.clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:137")
	wrecks.clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:138")
	pennant = null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:139")
	pennant_tid = 0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:140")
	_keep.clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:141")
	_near_cells.clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:142")
	_keep_rects.clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd clear:143")
	_legs.clear()


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	clear()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _exit_tree:148")
	world = null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _exit_tree:149")
	host = null


## The prop's models (the `placed` table) as [{model, xf}] in the prop's own frame.
static func parts_of(prop: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var doc := AiVoxelModels.doc()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd parts_of:155")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd parts_of:156")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd parts_of:168")
	return out


## The prop's footprint on the ground plane, in its own frame (metres): the union of its parts' boxes.
static func footprint_of(prop: String) -> Rect2:
	var zzt := Time.get_ticks_usec()
	var r := Rect2()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd footprint_of:174")
	var first := true
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd footprint_of:175")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd footprint_of:189")
	return r


## The model's `use` marker (or its origin) through the prop's first part, in the prop's frame (metres).
static func use_local(prop: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var parts := parts_of(prop)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_local:195")
	if parts.is_empty():
		return Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_local:197")
	var p: Dictionary = parts[0]
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_local:198")
	var mk: Dictionary = AiVoxelModels.model(String(p["model"])).get("markers", {})
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_local:199")
	var u: Array = mk.get("use", [0, 0, 0])
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd use_local:200")
	return (p["xf"] as Transform3D) * (Vector3(float(u[0]), 0.0, float(u[2])) * S)


## The prop's voxel bounds in its own frame (metres): the union of its parts' model boxes, height included.
static func bounds_of(prop: String) -> AABB:
	var zzt := Time.get_ticks_usec()
	var r := AABB()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd bounds_of:206")
	var first := true
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd bounds_of:207")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd bounds_of:221")
	return r


## polish-r4 (PC lead): a prop is solid. One static box from its voxel bounds, on the world layer (1) the
## actors collide with; built with or without visuals (headless too), so a player cannot walk through it.
func _make_body(node_name: String, prop: String, xf: Transform3D) -> StaticBody3D:
	var zzt := Time.get_ticks_usec()
	var boxes: Array[AABB] = []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:228")
	if prop in COMPOUND_PROPS:
		boxes = boxes_of(prop)
	else:
		boxes.append(bounds_of(prop))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:232")
	if boxes.is_empty() or boxes[0].size == Vector3.ZERO:
		return null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:234")
	var body := StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:235")
	body.name = node_name
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:236")
	body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:237")
	body.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:238")
	body.transform = xf
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:239")
	for i in boxes.size():
		var cs := CollisionShape3D.new()
		cs.name = "Box%d" % i
		var box := BoxShape3D.new()
		box.size = boxes[i].size
		cs.shape = box
		cs.position = boxes[i].get_center()
		body.add_child(cs)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:247")
	add_child(body)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_body:248")
	return body


## Compound collision for a prop with an open interior: its standing voxels (everything above the one-voxel ground
## layer it lays on the terrain, which stays walkable) grouped in columns of SEGMENT_VOX x SEGMENT_VOX voxels, one box
## over each column's voxels: a post, a run of rope or rail, the pell. Prop frame, metres; sorted for determinism.
static func boxes_of(prop: String) -> Array[AABB]:
	var zzt := Time.get_ticks_usec()
	var by_cell: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:256")
	var half := Vector3.ONE * (S * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:257")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:269")
	var keys := by_cell.keys()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:270")
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:271")
	var out: Array[AABB] = []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:272")
	for k: Vector2i in keys:
		var a: AABB = by_cell[k]
		out.append(AABB(Vector3(a.position.x, 0.0, a.position.z), Vector3(a.size.x, a.end.y, a.size.z)))   # down to the ground
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd boxes_of:275")
	return out


func _make_node(node_name: String, prop: String, xf: Transform3D) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var me := AiVoxelModels.merged(parts_of(prop))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:280")
	if me == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:282")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:283")
	mi.name = node_name
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:284")
	mi.mesh = me
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:285")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:286")
	mi.transform = xf
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:287")
	add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _make_node:288")
	return mi


# ------------------------------------------------------------------ where things may stand

func _gather_keepouts() -> void:
	var zzt := Time.get_ticks_usec()
	var ls := world.landscape
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:295")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:310")
	for k: String in ls.combat_anchors:
		var a: Dictionary = ls.combat_anchors[k]
		var c3: Vector3 = a["center"]
		_keep.append(Vector3(c3.x, c3.z, minf(float(a.get("radius", 8.0)), 12.0)))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:314")
	for k2: String in ls.landmarks:
		var l3: Vector3 = ls.landmarks[k2]
		_keep.append(Vector3(l3.x, l3.z, 2.5))
	# The notice board and the wanted post beside it: who reads there does not stand at a craftsman's prop (test_z_belorgard_fit FIT1).
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:318")
	for post: Vector3 in [ValleyDeeds.NOTICE_BOARD_POS, ValleyVillains.WANTED_POS]:
		_keep.append(Vector3(post.x, post.z, 2.5))
	# The residents' places (seats, tables, work spots) and the watch's patrol legs (data/ai/belorgard_places.json).
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:321")
	var places := AiData.load_doc("belorgard_places")
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:322")
	var zones: Dictionary = places.get("zones", {})
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:323")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _gather_keepouts:352")
	for lp_v: Variant in (places.get("patrol_loops", {}) as Dictionary).values():
		var posts: Array = (lp_v as Dictionary).get("posts", [])
		for i in posts.size():
			var a2: Array = posts[i]
			var b2: Array = posts[(i + 1) % posts.size()]
			_legs.append([Vector2(float(a2[0]), float(a2[1])), Vector2(float(b2[0]), float(b2[1]))])


func _tree_near(x: float, z: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var ow: Variant = world.overworld
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _tree_near:362")
	if ow == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _tree_near:364")
	var cells: Dictionary = (ow as Object).get("_tree_cells")
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _tree_near:365")
	var c := Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0)))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _tree_near:366")
	return cells.has(c)


## Why a world point cannot be under a prop ("" when it can).
func _blocked(p: Vector2, spec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not world.world_bounds.grow(-6.0).has_point(p):
		return "edge"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:373")
	var road := world.road_edge_at(p.x, p.y)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:374")
	if road < float(spec.get("road_min", 2.0)):
		return "road"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:376")
	if world.river_edge_at(p.x, p.y) < 2.0 or world.terrain_y_at(p.x, p.y) < world.water_level_at(p.x, p.y) + 0.4:
		return "water"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:378")
	var near := _kept_near(p)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:379")
	for k: Vector3 in near[0]:
		if (p.x - k.x) * (p.x - k.x) + (p.y - k.y) * (p.y - k.y) < k.z * k.z:
			return "site"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:382")
	for r: Rect2 in near[1]:
		if r.grow(0.5).has_point(p):
			return "lot"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:385")
	for leg: Array in near[2]:
		if Geometry2D.get_closest_point_to_segment(p, leg[0], leg[1]).distance_to(p) < 1.4:
			return "patrol"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:388")
	if _tree_near(p.x, p.y):
		return "tree"
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:390")
	if world.overworld != null and world.overworld.plant_within(p.x, p.y, 1.0):
		return "plant"                                   # a shrub, a stone or a fallen trunk
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _blocked:392")
	return ""


const NEAR_CELL_M := 4.0
var _near_cells: Dictionary = {}       # Vector2i -> [circles, lots, patrol legs] that reach into the cell: a finder asks some 100,000 points
var _near_n := Vector3i.ZERO           # how many of each there were when the cells were made


func _kept_near(p: Vector2) -> Array:
	var zzt := Time.get_ticks_usec()
	var n := Vector3i(_keep.size(), _keep_rects.size(), _legs.size())
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:402")
	if n != _near_n:
		_near_cells.clear()
		_near_n = n
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:405")
	var c := Vector2i((p / NEAR_CELL_M).floor())
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:406")
	var had: Variant = _near_cells.get(c)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:407")
	if had != null:
		return had
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:409")
	var box := Rect2(Vector2(c) * NEAR_CELL_M, Vector2.ONE * NEAR_CELL_M).grow(0.01)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:410")
	var mid := box.get_center()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:411")
	var out_r := box.size.length() * 0.5
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:412")
	var out := [_keep.filter(func(k: Vector3) -> bool: return Vector2(k.x, k.y).distance_to(mid) < k.z + out_r),
		_keep_rects.filter(func(r: Rect2) -> bool: return r.grow(0.5).intersects(box, true)),
		_legs.filter(func(leg: Array) -> bool: return Geometry2D.get_closest_point_to_segment(mid, leg[0], leg[1]).distance_to(mid) < 1.4 + out_r)]
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:415")
	_near_cells[c] = out
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _kept_near:416")
	return out


func _yaw_for(spec: Dictionary, at: Vector2) -> float:
	var zzt := Time.get_ticks_usec()
	var target := at + Vector2(0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _yaw_for:421")
	match String(spec["face"]):
		"point":
			target = spec["face_at"]
		"anchor":
			var a: Dictionary = world.landscape.combat_anchors.get(String(spec["anchor"]), {})
			var c: Vector3 = a.get("center", Vector3(at.x, 0.0, at.y + 1.0))
			target = Vector2(c.x, c.z)
		"road":
			target = at + _toward_road(at)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _yaw_for:430")
	var d := target - at
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _yaw_for:431")
	return atan2(d.x, d.y) if d.length() > 0.01 else 0.0


## The direction (unit) toward the nearest road from `at`, by the road-edge field's slope.
func _toward_road(at: Vector2) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var e := 0.75
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _toward_road:437")
	var g := Vector2(world.road_edge_at(at.x + e, at.y) - world.road_edge_at(at.x - e, at.y), world.road_edge_at(at.x, at.y + e) - world.road_edge_at(at.x, at.y - e))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _toward_road:438")
	return -g.normalized() if g.length() > 1e-4 else Vector2(0.0, 1.0)


## World sample points of a footprint (local Rect2, m) at `at`, turned by `yaw`.
static func _samples(fp: Rect2, at: Vector2, yaw: float) -> Array[Vector2]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _samples:444")
	var nx := maxi(1, int(ceil(fp.size.x / SAMPLE_M)))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _samples:445")
	var nz := maxi(1, int(ceil(fp.size.y / SAMPLE_M)))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _samples:446")
	var b := Basis(Vector3.UP, yaw)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _samples:447")
	for i in nx + 1:
		for j in nz + 1:
			var lx := fp.position.x + fp.size.x * float(i) / float(nx)
			var lz := fp.position.y + fp.size.y * float(j) / float(nz)
			var w := b * Vector3(lx, 0.0, lz)
			out.append(at + Vector2(w.x, w.z))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _samples:453")
	return out


## Is a corner or the middle of a footprint blocked, or do they lie more than `rise` apart? Then it cannot stand there, and its
## some hundred samples need not be looked at.
func _corner_blocked(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, rise: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var lo := INF
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _corner_blocked:460")
	var hi := -INF
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _corner_blocked:461")
	for l: Vector2 in [fp.get_center(), fp.position, fp.end, Vector2(fp.position.x, fp.end.y), Vector2(fp.end.x, fp.position.y)]:
		var w := Basis(Vector3.UP, yaw) * Vector3(l.x, 0.0, l.y)
		var p := at + Vector2(w.x, w.z)
		var h := world.terrain_y_at(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
		if hi - lo > rise or _blocked(p, spec) != "":
			return true
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _corner_blocked:469")
	return false


## Tries `at`: {} when the prop cannot stand there, else {y, flat, low_share}.
func _fit(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, use_l: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if spec.has("road_max"):
		var u := at + Vector2((Basis(Vector3.UP, yaw) * use_l).x, (Basis(Vector3.UP, yaw) * use_l).z)
		if world.road_edge_at(u.x, u.y) > float(spec["road_max"]):
			return {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:478")
	if _corner_blocked(spec, fp, at, yaw, STEP_M + 0.001):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:480")
	var pts := _samples(fp, at, yaw)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:481")
	var lo := INF
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:482")
	var hi := -INF
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:483")
	for p in pts:
		if _blocked(p, spec) != "":
			return {}
		var h := world.terrain_y_at(p.x, p.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:489")
	if hi - lo > STEP_M + 0.001:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:491")
	var low := 0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:492")
	for p in pts:
		if world.terrain_y_at(p.x, p.y) <= lo + LEVEL_M:
			low += 1
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:495")
	var u2 := Basis(Vector3.UP, yaw) * use_l
	# It stands at the lowest ground under it, so nothing floats, and that is the ground at its origin and its use point, to LEVEL_M.
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:497")
	if world.terrain_y_at(at.x, at.y) > lo + LEVEL_M or world.terrain_y_at(at.x + u2.x, at.y + u2.z) > lo + LEVEL_M:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _fit:499")
	return {"y": lo, "flat": hi - lo <= LEVEL_M, "most_level": float(low) / float(pts.size()) >= 0.8 or hi - lo <= LEVEL_M * 2.0}


func _place(spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var reach := float(spec.get("search", 10.0))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place:504")
	var rec := _place_within(spec, reach)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place:505")
	var on: Variant = spec.get("further", [])
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place:506")
	for further: float in (on if on is Array else [on]):         # wider only where nothing nearer is clear: what stood keeps its place
		if not rec.is_empty():
			break
		rec = _place_within(spec, further, reach)
		reach = further
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place:511")
	return rec


## The rings within `reach`; those within `from` were looked at before.
func _place_within(spec: Dictionary, reach: float, from := -1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prop := String(spec["id"])
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:517")
	var fp := footprint_of(prop)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:518")
	if fp.size == Vector2.ZERO:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:520")
	var use_l := use_local(prop)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:521")
	var want: Vector2 = spec["want"]
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:522")
	var best: Dictionary = {}
	# Rings of candidates outward from the wanted spot; the first fully level spot wins, else the nearest spot
	# that is level under most of the prop (one 0.25 m step at most, under its edge; or a slope that rises twice LEVEL_M across it,
	# which its foot goes into on the high side).
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:526")
	var grain := SAMPLE_M if from < 0.0 else FAR_GRAIN_M
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:527")
	var n := int(ceil(reach / grain))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:528")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:548")
	if best.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _place_within:550")
	return _record(spec, fp, best["at"], float(best["yaw"]), best["fit"], use_l)


func _record(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, fit: Dictionary, use_l: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pos := Vector3(at.x, float(fit["y"]), at.y)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _record:555")
	var b := Basis(Vector3.UP, yaw)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _record:556")
	var samples: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _record:557")
	for p in _samples(fp, at, yaw):
		samples.append(Vector3(p.x, world.terrain_y_at(p.x, p.y), p.y))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _record:559")
	return {"id": String(spec["id"]), "kind": String(spec["kind"]), "mech": String(spec["mech"]), "prop": String(spec["prop"]),
		"pos": pos, "yaw": yaw, "use": pos + b * use_l, "footprint": fp, "samples": samples,
		"moved_m": at.distance_to(spec["want"] as Vector2), "flat": bool(fit["flat"])}


# ------------------------------------------------------------------ caravans: the raided cart and the pennant

func _econ() -> ValleyEconomyBinding:
	var zzt := Time.get_ticks_usec()
	var n := host.get_node_or_null(ValleyEconomyBinding.NODE_NAME) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _econ:568")
	return n as ValleyEconomyBinding


func _traffic() -> RoadTraffic:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _traffic:573")
	if ai is AiDirector and (ai as AiDirector).traffic != null and is_instance_valid((ai as AiDirector).traffic):
		return (ai as AiDirector).traffic
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _traffic:575")
	return null


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _process:580")
	if _accum < TICK_S or world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _process:582")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _process:583")
	if is_instance_valid(world) and world.landscape != null and is_instance_valid(world.landscape) \
			and world.landscape.get_instance_id() != _landscape_id:
		build(world, visuals)   # the world was rebuilt for another hamlet (travel, quick load)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _process:586")
	sync_caravans()


## Parks every raided cart as a wreck by the verge and flies the pennant on the cart the local slot escorts.
func sync_caravans() -> void:
	var zzt := Time.get_ticks_usec()
	var econ := _econ()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:592")
	if econ == null or econ.caravans == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:594")
	var cv := econ.caravans
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:595")
	var traffic := _traffic()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:596")
	var raw: Array = traffic.roster() if traffic != null else []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:597")
	var raided := {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:598")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:614")
	for tid2: int in wrecks.keys():
		if not raided.has(tid2):
			_drop_wreck(tid2, traffic)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd sync_caravans:617")
	_sync_pennant(econ, raw)


## Two wreck notes name the same place (a save's JSON turns the whole millimetres into floats).
static func _same_note(a: Dictionary, b: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	for k: String in ["x_mm", "y_mm", "z_mm", "yaw_mrad"]:
		if roundi(float(a.get(k, 0))) != roundi(float(b.get(k, 0))):
			return false
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _same_note:625")
	return true


func _drop_wreck(tid: int, traffic: RoadTraffic) -> void:
	var zzt := Time.get_ticks_usec()
	for key: String in ["node", "body"]:
		var n: Variant = (wrecks[tid] as Dictionary).get(key, null)
		if n is Node and is_instance_valid(n):
			remove_child(n as Node)
			(n as Node).free()
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _drop_wreck:634")
	wrecks.erase(tid)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _drop_wreck:635")
	if traffic != null:
		traffic.parked.erase(tid)


func _wreck_spot(p: Dictionary, raw: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var at: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:641")
	var yaw := 0.0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:642")
	for r: Dictionary in raw:
		if int(r["id"]) == int(p["traffic_id"]):
			at = r["pos"]
			yaw = float(r.get("yaw", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:646")
	var a2 := Vector2(at.x, at.z)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:647")
	var out := _toward_road(a2) * -1.0                   # away from the road's middle, toward its nearer verge
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:648")
	var e := world.road_edge_at(a2.x, a2.y)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:649")
	var spot := a2 + out * maxf(0.0, -e + VERGE_M)
	# The cart lies along the road with its spill (local -x) on the side away from the road.
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:651")
	var fwd := Vector2(sin(yaw), cos(yaw))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:652")
	var right := Vector2(cos(yaw), -sin(yaw))         # Basis(UP, yaw) * +x
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:653")
	if right.dot(out) < 0.0:
		yaw += PI
		fwd = -fwd
	# Along the verge (up to 8 m either way, a little further out) the nearest spot whose ground is level under
	# the wreck, else one where the axle stands on the lowest ground under it (nothing floats either way).
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:658")
	var fp := footprint_of("cart_raided")
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:659")
	var best := spot
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:660")
	var best_lo := INF
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:661")
	var found := false
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:662")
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
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:685")
	if not is_finite(best_lo):
		best_lo = INF
		for sp2 in _samples(fp, spot, yaw):
			best_lo = minf(best_lo, world.terrain_y_at(sp2.x, sp2.y))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _wreck_spot:689")
	return {"x_mm": roundi(best.x * 1000.0), "y_mm": roundi(best_lo * 1000.0), "z_mm": roundi(best.y * 1000.0), "yaw_mrad": roundi(fposmod(yaw, TAU) * 1000.0)}


func _add_wreck(tid: int, note: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pos := Vector3(roundi(float(note.get("x_mm", 0))), roundi(float(note.get("y_mm", 0))), roundi(float(note.get("z_mm", 0)))) / 1000.0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _add_wreck:694")
	if world.ground_moved_since(pos.x, pos.z):
		pos.y = world.terrain_y_at(pos.x, pos.z)      # the verge it lay on has changed since the save
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _add_wreck:696")
	var yaw := float(note.get("yaw_mrad", 0)) / 1000.0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _add_wreck:697")
	var rec := {"pos": pos, "yaw": yaw, "use": pos + Basis(Vector3.UP, yaw) * use_local("cart_raided"), "node": null, "note": note.duplicate()}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _add_wreck:698")
	rec["body"] = _make_body("RaidedCartBody_%d" % tid, "cart_raided", Transform3D(Basis(Vector3.UP, yaw), pos))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _add_wreck:699")
	if visuals:
		rec["node"] = _make_node("RaidedCart_%d" % tid, "cart_raided", Transform3D(Basis(Vector3.UP, yaw), pos))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _add_wreck:701")
	wrecks[tid] = rec


## The caravans' roster with each wrecked cart where its wreck stands (ValleyEconomyBinding._traffic_roster).
func fix_roster(roster: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	if wrecks.is_empty():
		return roster
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd fix_roster:708")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd fix_roster:709")
	for r_v: Variant in roster:
		var r := r_v as Dictionary
		if wrecks.has(int(r.get("id", 0))):
			r = r.duplicate()
			r["pos"] = (wrecks[int(r["id"])] as Dictionary)["pos"]
			r["moving"] = false
			r["wreck"] = true   # placed by the verge: ValleyCaravanParties.nearest still lets it be met
		out.append(r)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd fix_roster:717")
	return out


func _sync_pennant(econ: ValleyEconomyBinding, raw: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(host.get("local_slot")) if host != null and host.get("local_slot") != null else 0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:722")
	var esc := econ.caravans.escort_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:723")
	var tid := int(esc.get("traffic_id", 0)) if not esc.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:724")
	var entry: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:725")
	for r: Dictionary in raw:
		if int(r["id"]) == tid:
			entry = r
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:728")
	pennant_tid = tid if not entry.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:729")
	if pennant_tid == 0 or not visuals or not bool(entry.get("drawn", false)):
		if pennant != null:
			pennant.visible = false
		return
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:733")
	if pennant == null:
		pennant = AiVoxelModels.make("cart_pennant")
		if pennant == null:
			return
		pennant.name = "EscortPennant"
		add_child(pennant)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:739")
	pennant.visible = true
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd _sync_pennant:740")
	pennant.transform = pennant_xf(entry)


## Where the pennant stands on a roster cart: the cart's transform as RoadTraffic draws it, then the mount.
func pennant_xf(entry: Dictionary) -> Transform3D:
	var zzt := Time.get_ticks_usec()
	var wagon := bool(entry.get("wagon", false))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:746")
	var yaw := float(entry.get("yaw", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:747")
	var gp: Vector3 = entry["pos"]
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:748")
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:749")
	var behind := RoadTraffic.WAGON_BEHIND_M if wagon else RoadTraffic.CART_BEHIND_M
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:750")
	var cp := gp - fwd * behind
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:751")
	cp.y = world.ground_y_at(cp.x, cp.z)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:752")
	var tilt := -atan2(gp.y - cp.y, behind)
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:753")
	var cb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(tilt, -0.3, 0.3))
	zzt = LoadTrace.zz(zzt, "valley_grounded_props.gd pennant_xf:754")
	return Transform3D(cb, cp + cb * ((PENNANT_WAGON if wagon else PENNANT_CART) * S))
