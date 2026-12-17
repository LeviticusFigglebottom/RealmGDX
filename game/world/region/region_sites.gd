class_name RegionSites
extends RefCounted
## The sites that stand in the country outside Belorgard, and their craft on a streamed page
## (docs/slice/b1/PADS.md).
##
## A site is world data, made once with the design (RegionDesign.setup calls `plan`), from the plan and the seed alone:
##   {id, kind, pos: Vector2 (world, on the 0.5 m lattice), rot (quarter turns; local +Z faces the way in), seed,
##    y (its yard's level, m), half: Vector2 (the yard pad's half extents, world axes),
##    parts: [{id, kind "structure" | "prop", type, pos, rot, seed, y}]  (ValleySitePlan's site records, world axes),
##    hedge: PackedVector2Array (0.5 m lattice cell centres, in chain order), posts: PackedVector2Array,
##    gate: Vector2, track: PackedVector2Array (gate to road), door: Vector2 (the house's front, mid wall),
##    keep_rects: [Rect2], keep_clear: [Vector3(x, z, r)], pads: PackedFloat64Array (8 numbers a pad), road: String}
## Its pads go into RegionDesign.site_pads, so every page field levels the same cells. Its craft is built by the
## block that holds `pos` (RegionPager), on that block's worker, and freed with it: a site on a border is whole and
## built once.
## An instance holds the prefabs grown so far (one per world: RegionPager.sites_kit), shared by the block tasks.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const BEL_HALF := 256.0

## The proof farmstead (the hamlet lane brings the rest): on page (1, 0), beside a lane.
const FARM_PAGE := Vector2i(1, 0)
const FARM_ENTITY := 4201              # RealmRng entity of the farmstead's draws
const FARM_HALF := Vector2(13.0, 10.0) # yard pad half extents, site axes (x across, z toward the way in)
const FARM_APRON := 4.0
const HEDGE_AT := Vector2(12.25, 9.25) # the hedge's cell centres, site axes
const GATE_HALF := 2.5                 # the gateway is 5 m wide: a rider passes
const TRACK_R := 1.5
const TRACK_APRON := 1.5
const TRACK_MAX_M := 40.0
const TRACK_GRADE := 0.16              # steepest the track may climb (16 %)
const YARD_RELIEF_M := 2.5             # most the ground under the yard may rise and fall before the pad levels it
const TRIES := 160                     # draws: the first half beside lanes, then beside any road
const ROAD_CLEAR_M := 3.0              # the yard and 2 m round it keep this far off a road's edge
## House seeds and their halves (cottage grammar, measured); the byre is a longhouse (house and byre under one roof).
const HOUSE_SEEDS: Array[int] = [21, 22, 23, 26]
const HOUSE_HALF := Vector2(3.1, 3.5)
const BYRE_SEEDS: Array[int] = [26, 31, 32]
const BYRE_HALF := Vector2(4.5, 2.3)
const HOUSE_AT := Vector2(-5.5, -5.0)
const BYRE_AT := Vector2(6.0, -5.5)

var _prefabs := {}                     # "kind|type|seed" -> prefab (VoxelCraft), shared by the block tasks
var _mutex := Mutex.new()
var _key_locks := {}                   # key -> Mutex held while that prefab grows
var _src_hash := "-"                   # the craft cache's source hash ("-": not read yet)
var grow_ms := {}                      # key -> worker ms it took to grow or read (PADS.md)


## How far a pad can change a cell from its centre along each axis (m): its extent, its apron, the cell pass's
## margin and one more metre.
static func pad_reach(pad: PackedFloat64Array, at := 0) -> Vector2:
	var reach := maxf(pad[at + 2], 0.0) + pad[at + 7] + float(F.MARGIN) * F.CELL + 1.0
	return Vector2(pad[at + 5] + reach, pad[at + 6] + reach)


## Belorgard's cells are frozen: a pad may not reach them, nor leave the open pages.
static func pad_allowed(design: RegionDesign, pad: PackedFloat64Array, at := 0) -> bool:
	var reach := pad_reach(pad, at)
	var x := pad[at]
	var z := pad[at + 1]
	if absf(x) - reach.x < BEL_HALF and absf(z) - reach.y < BEL_HALF:
		return false
	var e := design.extent()
	return x - reach.x > e.position.x and z - reach.y > e.position.y and x + reach.x < e.end.x and z + reach.y < e.end.y


# ------------------------------------------------------------------ the plan of sites (pure: design and seed)

## Fills design.sites and design.site_pads. Called at the end of RegionDesign.setup, before any page is built.
static func plan(design: RegionDesign) -> void:
	design.sites = []
	design.site_pads = PackedFloat64Array()
	var st := farmstead(design, FARM_PAGE)
	if not st.is_empty():
		design.sites.append(st)
		design.site_pads.append_array(st["pads"])
	# The outlying settlements (cloud F, docs/slice/b1/SETTLEMENTS.md): their sites and pads join the farmstead's.
	design.settlement_recs = SettlementPlanner.plan_all(design, design.settlement_facts, design.settlement_knobs)


## SHA-256 prefix of every site and pad: the same seed and plan give the same digest.
static func digest(design: RegionDesign) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(var_to_bytes(design.sites))
	c.update(design.site_pads.to_byte_array())
	return c.finish().hex_encode().substr(0, 16)


## Nearest road edge (m, negative on the carriageway) and the road's bed height there.
static func _road_at(design: RegionDesign, x: float, z: float) -> Vector2:
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	design._road(x, z, o)
	return Vector2(o[RegionDesign.O_ROAD], o[RegionDesign.O_BED])


## One small farmstead beside a lane of `page`, placed by the seed: a house, a byre, a woodpile, a trough and a hay
## rick round a yard, a hedge with a gateway, and a dirt track from the gateway to the road. {} when no spot passes.
static func farmstead(design: RegionDesign, page: Vector2i, why := {}) -> Dictionary:
	var s := design.seed_val
	var pr := RegionGrid.page_rect(page).grow(-48.0)
	var lanes: Array = []                   # [road id, point index] of the lanes and trails on the page
	var every: Array = []                   # ... and of every road on it (highroads too)
	for id in design.road_ids:
		var poly: PackedVector2Array = design.road_splines[id]
		for q in range(1, poly.size() - 1):
			if pr.has_point(poly[q]):
				every.append([id, q])
				if int(design.road_kinds.get(id, 0)) == 2:
					lanes.append([id, q])
	why["candidates"] = every.size()
	if every.is_empty():
		return {}
	for n in TRIES:
		var cands: Array = lanes if n < TRIES / 2 and not lanes.is_empty() else every
		var c: Array = cands[mini(int(RealmRng.draw_f01(s, FARM_ENTITY, 1, n, 0) * float(cands.size())), cands.size() - 1)]
		var side := 1.0 if RealmRng.draw_f01(s, FARM_ENTITY, 1, n, 1) < 0.5 else -1.0
		var gap := 7.0 + RealmRng.draw_f01(s, FARM_ENTITY, 1, n, 2) * 10.0
		var poly: PackedVector2Array = design.road_splines[String(c[0])]
		var q := int(c[1])
		var tg := (poly[q + 1] - poly[q - 1]).normalized()
		var nrm := Vector2(-tg.y, tg.x) * side
		var rot := SitePlan.quarter(-nrm)       # the way in (local +Z) faces the road
		var front := SitePlan.turn(rot, Vector2(0.0, 1.0))
		var centre := (poly[q] - front * (FARM_HALF.y + gap)).snapped(Vector2(0.5, 0.5))
		# A yard turned square to a slanting road comes nearer it at one corner: step back until it is clear.
		for _back in 8:
			var near := _road_clearance(design, centre, rot)
			if near >= ROAD_CLEAR_M:
				break
			centre = (centre - front * (ROAD_CLEAR_M - near + 0.5)).snapped(Vector2(0.5, 0.5))
		var st := _try_farm(design, centre, rot, s, n, why)
		if not st.is_empty():
			st["road"] = String(c[0])
			st["try"] = n
			return st
	return {}


## The least distance (m) from the yard (and 2 m round it) to a road's edge.
static func _road_clearance(design: RegionDesign, centre: Vector2, rot: int) -> float:
	var half := FARM_HALF if (rot & 1) == 0 else Vector2(FARM_HALF.y, FARM_HALF.x)
	var best := INF
	var x := centre.x - half.x - 2.0
	while x <= centre.x + half.x + 2.0:
		var z := centre.y - half.y - 2.0
		while z <= centre.y + half.y + 2.0:
			best = minf(best, _road_at(design, x, z).x)
			z += 2.0
		x += 2.0
	return best


static func _try_farm(design: RegionDesign, centre: Vector2, rot: int, s: int, n: int, why := {}) -> Dictionary:
	var half := FARM_HALF if (rot & 1) == 0 else Vector2(FARM_HALF.y, FARM_HALF.x)
	# The ground under the yard and round it: no road, no water, not too much relief; clear of hamlets and bridges.
	var lo := INF
	var hi := -INF
	var x := centre.x - half.x - 2.0
	while x <= centre.x + half.x + 2.0:
		var z := centre.y - half.y - 2.0
		while z <= centre.y + half.y + 2.0:
			if _road_at(design, x, z).x < ROAD_CLEAR_M:
				why["road"] = int(why.get("road", 0)) + 1
				return {}
			if design._query_river_info(x, z).x < 12.0 or design.water_at(x, z) > RegionDesign.NO_WATER:
				why["water"] = int(why.get("water", 0)) + 1
				return {}
			var h := design.sample_height(x, z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			z += 2.0
		x += 2.0
	if hi - lo > YARD_RELIEF_M:
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	for hm: Dictionary in design.hamlets:
		if (hm["pos"] as Vector2).distance_to(centre) < float(hm["radius_m"]) + 60.0:
			why["hamlet"] = int(why.get("hamlet", 0)) + 1
			return {}
	for bg: Dictionary in design.bridges:
		if (bg["pos"] as Vector2).distance_to(centre) < 50.0:
			return {}
	var y := snappedf((lo + hi) * 0.5, 0.25)
	var front := SitePlan.turn(rot, Vector2(0.0, 1.0))
	var gate := centre + front * FARM_HALF.y
	# The track: straight out of the gateway to the road, an even climb from the yard's level to the road's bed.
	var walk := 0.5
	var end_bed := NAN
	while walk <= TRACK_MAX_M:
		var p := gate + front * walk
		var ra := _road_at(design, p.x, p.y)
		if design._query_river_info(p.x, p.y).x < 4.0:
			return {}
		if ra.x < -0.5:
			end_bed = ra.y
			break
		walk += 0.5
	if is_nan(end_bed):
		why["track"] = int(why.get("track", 0)) + 1
		return {}
	var end_y := snappedf(design.sample_height(gate.x + front.x * walk, gate.y + front.y * walk), 0.25)
	if absf(end_y - y) > walk * TRACK_GRADE:
		why["grade"] = int(why.get("grade", 0)) + 1
		return {}
	var pads := PackedFloat64Array()
	var track := PackedVector2Array()
	var steps := int(ceil(walk / 1.0))
	for k in steps + 1:
		var t := float(k) / float(steps)
		var p2 := gate + front * (walk * t)
		track.append(p2)
		if k == 0:
			continue                          # the gateway itself lies on the yard pad
		pads.append_array(PackedFloat64Array([p2.x, p2.y, TRACK_R, snappedf(lerpf(y, end_y, t), 0.25), float(F.Mat.DIRT), 0.0, 0.0, TRACK_APRON]))
	# The yard pad last: it is laid over the track's first pads.
	pads.append_array(PackedFloat64Array([centre.x, centre.y, 0.0, y, float(F.Mat.YARD), half.x, half.y, FARM_APRON]))
	for p in range(0, pads.size(), 8):
		if not pad_allowed(design, pads, p):
			why["pad"] = int(why.get("pad", 0)) + 1
			return {}
	var house_seed := HOUSE_SEEDS[int(RealmRng.draw_f01(s, FARM_ENTITY, 2, n, 0) * HOUSE_SEEDS.size()) % HOUSE_SEEDS.size()]
	var byre_seed := BYRE_SEEDS[int(RealmRng.draw_f01(s, FARM_ENTITY, 2, n, 1) * BYRE_SEEDS.size()) % BYRE_SEEDS.size()]
	var mirror := RealmRng.draw_f01(s, FARM_ENTITY, 2, n, 2) < 0.5      # house left or right of the gateway
	var mx := -1.0 if mirror else 1.0
	var at := func(v: Vector2) -> Vector2: return centre + SitePlan.turn(rot, Vector2(v.x * mx, v.y))
	var id := "farmstead_%d_%d" % [int(centre.x), int(centre.y)]
	var parts: Array = []
	var part := func(pid: String, kind: String, type: String, local: Vector2, lrot: int, sd: int) -> void:
		parts.append({"id": id + "_" + pid, "kind": kind, "type": type, "pos": at.call(local), "rot": (rot + lrot) & 3, "seed": sd, "y": y})
	part.call("house", "structure", "cottage", HOUSE_AT, 0, house_seed)
	part.call("byre", "structure", "longhouse", BYRE_AT, 0, byre_seed)
	part.call("woodpile", "prop", "woodpile", Vector2(-10.25, -4.5), 1 if not mirror else 3, 81)
	part.call("trough", "prop", "water_trough", Vector2(9.0, 0.5), 0, 1)
	part.call("hay", "prop", "hay_rick_and_wain", Vector2(6.5, 6.0), 0 if not mirror else 2, 51)
	# The hedge round the yard (cell centres on the 0.5 m lattice, in chain order), open at the gateway, a post each side.
	var hedge := PackedVector2Array()
	var posts := PackedVector2Array()
	var ring: Array[Vector2] = []
	var k2 := -HEDGE_AT.x
	while k2 <= HEDGE_AT.x:
		ring.append(Vector2(k2, HEDGE_AT.y))
		k2 += 0.5
	k2 = HEDGE_AT.y - 0.5
	while k2 >= -HEDGE_AT.y:
		ring.append(Vector2(HEDGE_AT.x, k2))
		k2 -= 0.5
	k2 = HEDGE_AT.x - 0.5
	while k2 >= -HEDGE_AT.x:
		ring.append(Vector2(k2, -HEDGE_AT.y))
		k2 -= 0.5
	k2 = -HEDGE_AT.y + 0.5
	while k2 <= HEDGE_AT.y - 0.5:
		ring.append(Vector2(-HEDGE_AT.x, k2))
		k2 += 0.5
	for v: Vector2 in ring:
		var w := centre + SitePlan.turn(rot, v)
		if is_equal_approx(v.y, HEDGE_AT.y) and absf(v.x) < GATE_HALF + 0.5:
			if absf(v.x) > GATE_HALF:
				posts.append(w)
			continue
		hedge.append(w)
	var keep_clear: Array = []
	for p3 in track:
		keep_clear.append(Vector3(p3.x, p3.y, TRACK_R + 0.5))
	var door: Vector2 = at.call(HOUSE_AT + Vector2(0.0, HOUSE_HALF.y))
	return {"id": id, "kind": "farmstead", "pos": centre, "rot": rot, "seed": s, "y": y, "half": half, "parts": parts,
		"hedge": hedge, "posts": posts, "gate": gate, "track": track, "door": door,
		"keep_rects": [Rect2(centre - half, half * 2.0)], "keep_clear": keep_clear, "pads": pads, "road": ""}


## A site's footprint corners and its buildings' (world, for checks): [[label, Vector2]].
static func check_points(st: Dictionary) -> Array:
	var out: Array = []
	var c: Vector2 = st["pos"]
	var h: Vector2 = st["half"]
	for k in 4:
		out.append(["yard corner %d" % k, c + Vector2(h.x * (1.0 if (k & 1) != 0 else -1.0), h.y * (1.0 if (k & 2) != 0 else -1.0)) * 0.97])
	for p: Dictionary in st["parts"]:
		if String(p["kind"]) != "structure":
			continue
		var bh := HOUSE_HALF if String(p["type"]) == "cottage" else BYRE_HALF
		for k in 4:
			var lv := Vector2(bh.x * (1.0 if (k & 1) != 0 else -1.0), bh.y * (1.0 if (k & 2) != 0 else -1.0))
			out.append(["%s corner %d" % [p["type"], k], (p["pos"] as Vector2) + SitePlan.turn(int(p["rot"]), lv)])
	out.append(["house door", st["door"]])
	out.append(["gateway", st["gate"]])
	return out


# ------------------------------------------------------------------ keep-outs (the flora scatter's inputs)

## The keep-out rectangles and circles of every site that can reach `r` (a block's rectangle): VoxelOverworld's
## `keep_rects` and `keep_clear`, which its scatter and cover read.
static func keep_outs(sites: Array, r: Rect2) -> Array:
	var rects: Array = []
	var circles: Array = []
	var near := r.grow(8.0)
	for st: Dictionary in sites:
		for rc: Rect2 in st["keep_rects"]:
			if near.intersects(rc):
				rects.append(rc)
		for kc: Vector3 in st["keep_clear"]:
			if near.grow(kc.z).has_point(Vector2(kc.x, kc.y)):
				circles.append(kc)
	return [rects, circles]


# ------------------------------------------------------------------ craft (on a block's worker)

## The prefab of a part: grown once a world (from the craft job's disk cache when it has it) and shared. A second
## caller for the same prefab waits on its key's lock while the first grows it (the grower is already running, so
## the wait cannot hold up the pool).
func prefab(part: Dictionary) -> Dictionary:
	var key := CraftJob.key_of(part)
	_mutex.lock()
	var pf: Variant = _prefabs.get(key)
	if not _key_locks.has(key):
		_key_locks[key] = Mutex.new()
	var kl: Mutex = _key_locks[key]
	_mutex.unlock()
	if pf != null:
		return pf
	kl.lock()
	_mutex.lock()
	pf = _prefabs.get(key)
	var src := _src_hash
	_mutex.unlock()
	if pf != null:
		kl.unlock()
		return pf
	var t0 := Time.get_ticks_usec()
	if src == "-":
		src = CraftJob._sources_hash()
	var job := CraftJob.new()
	job.craft = Craft.new()
	job._src_hash = src
	job._specs = [part.duplicate(true)]
	job.built.resize(1)
	job._grow(0)
	var out: Dictionary = job.built[0]
	_mutex.lock()
	_src_hash = src
	_prefabs[key] = out
	grow_ms[key] = (Time.get_ticks_usec() - t0) / 1000.0
	_mutex.unlock()
	kl.unlock()
	return out


## Grows every prefab of `sites` (RegionPager.start runs it as one low-priority task, so a site's block finds its
## buildings ready instead of growing them while the rider waits at the fence).
func warm(sites: Array) -> void:
	for st: Dictionary in sites:
		for p: Dictionary in st["parts"]:
			prefab(p)


## Builds a site's craft off the tree: its meshes and lights under one node, and one static body with every solid of
## it (buildings, props, hedge and posts). Safe on a worker: it reads only the site, its prefabs and a craft of its
## own. Returns {node, body, tris, ms}; the caller hangs `node` under the block's root and commits `body` in a step.
func build(st: Dictionary, visuals: bool, mat: Material, glow_mat: Material) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var node := Node3D.new()
	node.name = "Site_%s" % String(st["id"])
	var faces := PackedVector3Array()
	for p: Dictionary in st["parts"]:
		var pf := prefab(p)
		if pf.is_empty():
			continue
		var pos: Vector2 = p["pos"]
		var xf := Transform3D(Basis(Vector3.UP, float(int(p["rot"])) * PI * 0.5), Vector3(pos.x, float(p["y"]), pos.y))
		var cf: PackedVector3Array = pf.get("col", PackedVector3Array())
		if not cf.is_empty():
			faces.append_array(xf * cf)
		if not visuals or not pf.has("mesh"):
			continue
		var msh: ArrayMesh = pf["mesh"]
		var mi := MeshInstance3D.new()
		mi.name = String(p["id"])
		mi.mesh = msh
		mi.transform = xf
		for si in msh.get_surface_count():
			mi.set_surface_override_material(si, glow_mat if msh.surface_get_name(si) == "glow" else mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if String(p["kind"]) == "structure" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		for l: Dictionary in pf.get("lights", []):
			var ol := OmniLight3D.new()
			ol.light_color = l["color"]
			ol.light_energy = float(l["energy"])
			ol.omni_range = float(l["range"])
			ol.shadow_enabled = false
			ol.distance_fade_enabled = true
			ol.distance_fade_begin = VoxelOverworld.LIGHT_FADE_M
			ol.distance_fade_length = 10.0
			ol.position = xf * (l["pos"] as Vector3)
			node.add_child(ol)
	# The hedge and the gateway's posts: Belorgard's boundary pieces, standing on the yard's level.
	var craft := Craft.new()
	var batch := Kit.Batch.new()
	var y := float(st["y"])
	var chain: Array[Vector2i] = []
	for w: Vector2 in st["hedge"]:
		chain.append(Vector2i(int(floor(w.x * 2.0)), int(floor(w.y * 2.0))))
	var s := int(st["seed"])
	for k in chain.size():
		var c2 := chain[k]
		var pick := VoxelOverworld.boundary_pick(craft, "hedge", chain, k, int(VoxelOverworld._h2(c2.x, c2.y, s + 77) * 1000.0))
		if pick.is_empty():
			continue
		var wx := (float(c2.x) + 0.5) * 0.5
		var wz := (float(c2.y) + 0.5) * 0.5
		if visuals:
			batch.add_arrays(pick[0], Transform3D(Basis(Vector3.UP, float(int(pick[1])) * PI * 0.5), Vector3(wx, y, wz)))
		VoxelOverworld._box_faces(faces, Vector3(wx - 0.25, y - 0.25, wz - 0.25), Vector3(wx + 0.25, y + float(pick[2]), wz + 0.25))
	for w2: Vector2 in st["posts"]:
		var c3 := Vector2i(int(floor(w2.x * 2.0)), int(floor(w2.y * 2.0)))
		var wx2 := (float(c3.x) + 0.5) * 0.5
		var wz2 := (float(c3.y) + 0.5) * 0.5
		if visuals:
			batch.add_arrays(craft.boundary_piece("fence_post", 0), Transform3D(Basis.IDENTITY, Vector3(wx2, y, wz2)))
		VoxelOverworld._box_faces(faces, Vector3(wx2 - 0.25, y - 0.25, wz2 - 0.25), Vector3(wx2 + 0.25, y + 0.9, wz2 + 0.25))
	if visuals and not batch.is_empty():
		var bmi := MeshInstance3D.new()
		bmi.name = "Hedge"
		bmi.mesh = batch.commit(mat, glow_mat)
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bmi.visibility_range_end = VoxelOverworld.BOUNDARY_RANGE_M
		bmi.visibility_range_end_margin = 10.0
		node.add_child(bmi)
	# One body for the whole site; its shape is made here, off the main thread (a step only adds the body).
	var body := StaticBody3D.new()
	body.name = "SiteCollision_%s" % String(st["id"])
	body.collision_layer = 1
	body.collision_mask = 0
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	return {"node": node, "body": body, "tris": faces.size() / 3, "ms": (Time.get_ticks_usec() - t0) / 1000.0}
