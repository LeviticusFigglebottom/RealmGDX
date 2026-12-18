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
	# The dungeon roster (docs/slice/dungeon-roster/PROPOSAL.md step 1): one spec and one dungeon slot per dungeon site.
	# Its mouths (plan_mouths) are planned first thing in SettlementPlanner.plan_all, before the settlements.
	design.dungeon_roster = roster_of(design)
	# The outlying settlements (cloud F, docs/slice/b1/SETTLEMENTS.md): their sites and pads join the farmstead's. They
	# plan on the design's own heights (the pad index is still empty), and are indexed with the farmstead below.
	design.settlement_recs = SettlementPlanner.plan_all(design, design.settlement_facts, design.settlement_knobs)
	SettlementDress.plan_all(design)          # what stands round them (settlement/dress): yards, props, worn ground
	design.index_site_pads()


# ------------------------------------------------------------------ dungeon mouths (docs/slice/b1/ENTRANCES.md)

const MOUTH_RELIEF_M := 8.0            # most the ground under a mouth's pad may rise and fall before a calmer spot is sought
const MOUTH_SEEK_M := 24.0             # how far from the site a calmer spot is sought
const MOUTH_SEEK_STEP_M := 4.0


## The dungeon roster of a design: DungeonRoster.plan over the plan's sites, the world seed and the default dungeon
## knobs. {} when the plan has no sites.
static func roster_of(design: RegionDesign) -> Dictionary:
	var sites: Array = design.plan.get("sites", []) if design.plan is Dictionary else []
	if sites.is_empty():
		return {}
	return DungeonRoster.plan(sites, design.seed_val, DungeonRoster.resolve_knobs(), DungeonRoster.load_kinds())


## The piece that stands at a dungeon's mouth: {type (a VoxelCraft prop), half: Vector2 (its pad's half extents, site
## axes), forecourt_m, seed}. ONE function chooses it, so the dungeon thread's entrance pieces by site kind fill this
## in (by spec.poi, spec.origin_story, spec.biome, spec.seed). Until then every mouth is the barrow arch Belorgard's
## own portal is (the settlement rules' `entrances` give its size), on one seed so it is one prefab grown once.
static func entrance_piece(spec: Dictionary) -> Dictionary:
	var er: Dictionary = SettlementPlanner.rules().get("entrances", {})
	var def: Dictionary = {"type": "barrow_arch", "half": [6.5, 6.8], "forecourt_m": 5.0}
	var row: Dictionary = (er.get("by_poi", {}) as Dictionary).get(String(spec.get("poi", "")), er.get("default", def))
	var hv: Array = row.get("half", def["half"])
	return {"type": String(row.get("type", def["type"])), "half": Vector2(float(hv[0]), float(hv[1])),
		"forecourt_m": float(row.get("forecourt_m", def["forecourt_m"])), "seed": int(row.get("seed", 59))}


## One mouth per dungeon of the roster (every dungeon site of the plan), each a site of kind "entrance" in
## design.sites (its piece built by the block that holds it, like any site's craft) with its pads in design.site_pads.
## The piece stands on its site, its way in turned to the site's trail; ground too rough is levelled by its pad, and
## where even that is too much the calmest spot within MOUTH_SEEK_M is taken. Returns the records
## [{id, plan_site, poi, slot, pos, rot, y, mouth: Vector2, out: Vector2 (the way out, unit), seed, piece}].
static func plan_mouths(design: RegionDesign) -> Array:
	var out: Array = []
	var specs: Array = design.dungeon_roster.get("specs", [])
	var by_id := {}
	for ps: Dictionary in design.plan.get("sites", []):
		by_id[String(ps.get("id", ""))] = ps
	for spec: Dictionary in specs:
		var ps: Dictionary = by_id.get(String(spec.id), {})
		if ps.is_empty():
			continue
		var piece := entrance_piece(spec)
		var site_c: Vector2 = (ps["pos"] as Vector2).snapped(Vector2(0.5, 0.5))
		# The way in faces the trail (the road that ends at the site's node), else +Z.
		var face := Vector2(0, 1)
		for rd: Dictionary in design.plan.get("roads", []):
			if String(ps.get("node", "")) != "" and (String(rd.get("from", "")) == String(ps["node"]) or String(rd.get("to", "")) == String(ps["node"])):
				var pts: PackedVector2Array = rd["points"]
				var near := pts[1] if pts[0].distance_to(site_c) < pts[pts.size() - 1].distance_to(site_c) else pts[pts.size() - 2]
				face = (near - site_c).normalized()
				break
		var rot := SitePlan.quarter(face)
		var best: Dictionary = {}
		var ring := 0.0
		while ring <= MOUTH_SEEK_M and (best.is_empty() or float(best["relief"]) > MOUTH_RELIEF_M):
			var n := 1 if ring == 0.0 else int(ceil(TAU * ring / MOUTH_SEEK_STEP_M))
			for k in n:
				var a := TAU * float(k) / float(n)
				var c := (site_c + Vector2(cos(a), sin(a)) * ring).snapped(Vector2(0.5, 0.5))
				var m := _mouth_at(design, c, rot, piece)
				if not m.is_empty() and (best.is_empty() or float(m["relief"]) < float(best["relief"])):
					best = m
			ring += MOUTH_SEEK_STEP_M
		if best.is_empty():
			continue
		var c2: Vector2 = best["pos"]
		var mouth: Vector2 = best["mouth"]
		var y := float(best["y"])
		var half: Vector2 = best["half"]
		var fm := float(piece["forecourt_m"])
		var id := "entrance_%s" % String(spec.id)
		var sd := int(spec.get("seed", 0)) & 0x7fffffff
		var part := {"id": id + "_arch", "kind": "prop", "type": String(piece["type"]), "pos": c2, "rot": rot, "seed": int(piece["seed"]), "y": y}
		design.sites.append({"id": id, "kind": "entrance", "pos": c2, "rot": rot, "seed": sd, "y": y, "half": half,
			"parts": [part], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": mouth,
			"track": PackedVector2Array(), "door": mouth, "keep_rects": [Rect2(c2 - half - Vector2(1, 1), half * 2.0 + Vector2(2, 2))],
			"keep_clear": [Vector3(mouth.x, mouth.y, fm)], "pads": best["pads"], "road": "", "reach": half.length() + fm})
		design.site_pads.append_array(best["pads"])
		out.append({"id": id, "plan_site": String(spec.id), "poi": String(spec.get("poi", "")), "slot": int(spec.slot), "pos": c2,
			"rot": rot, "y": y, "mouth": mouth, "out": SitePlan.turn(rot, Vector2(0, 1)), "seed": sd, "piece": String(piece["type"])})
	return out


## A mouth's piece standing at `c` turned `rot`: {pos, mouth, y, half, relief, pads}; {} when its pads may not lie there.
static func _mouth_at(design: RegionDesign, c: Vector2, rot: int, piece: Dictionary) -> Dictionary:
	var hp: Vector2 = piece["half"]
	var half := hp if (rot & 1) == 0 else Vector2(hp.y, hp.x)
	var front := SitePlan.turn(rot, Vector2(0, 1))
	var fm := float(piece["forecourt_m"])
	var lo := INF
	var hi := -INF
	for v: Vector2 in [c, c + half, c - half, c + Vector2(half.x, -half.y), c + Vector2(-half.x, half.y), c + front * (half.y + fm)]:
		var h := design.sample_height(v.x, v.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	var y := snappedf((lo + hi) * 0.5, 0.25)
	var mouth := c + front * (half.y + fm * 0.5)
	var apron := maxf(3.0, (hi - lo) * 0.75)
	var pads := PackedFloat64Array([c.x, c.y, 0.0, y, -1.0, half.x, half.y, apron,
		mouth.x, mouth.y, fm * 0.6, y, float(F.Mat.DIRT), 0.0, 0.0, maxf(2.0, apron * 0.75)])
	for p in range(0, pads.size(), 8):
		if not pad_allowed(design, pads, p):
			return {}
	return {"pos": c, "mouth": mouth, "y": y, "half": half, "relief": hi - lo, "pads": pads}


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
	var clear := {}                         # Vector3(centre, rot) -> _road_clearance, for this search
	var refused := {}                       # spots _try_farm refused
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
			var key := Vector3(centre.x, centre.y, float(rot))
			if not clear.has(key):
				clear[key] = _road_clearance(design, centre, rot)
			var near: float = clear[key]
			if near >= ROAD_CLEAR_M:
				break
			centre = (centre - front * (ROAD_CLEAR_M - near + 0.5)).snapped(Vector2(0.5, 0.5))
		# A spot already refused is refused again (whether it passes depends on the spot alone, not on the draw).
		var spot := Vector3(centre.x, centre.y, float(rot))
		if refused.has(spot):
			why["again"] = int(why.get("again", 0)) + 1
			continue
		var st := _try_farm(design, centre, rot, s, n, why)
		if st.is_empty():
			refused[spot] = true
		if not st.is_empty():
			st["road"] = String(c[0])
			st["try"] = n
			return st
	return {}


## The least distance (m) from the yard (and 2 m round it, on a 2 m grid) to a road's edge: exactly what the least of
## RegionDesign._road over those points is when that is under ROAD_CLEAR_M, else some value of at least ROAD_CLEAR_M
## (INF with no road near). The same per-segment arithmetic as `_road`, over only the segments that can come within
## ROAD_CLEAR_M of the grid: a segment that near a point is in that point's bucket (a bucket holds every segment
## within its half width + 14 m), and one in no bucket of the grid is more than 14 m off every point of it. So the
## site search takes the same steps as when it asked `_road` at every point, at a fraction of the cost (PADS.md 9).
static func _road_clearance(design: RegionDesign, centre: Vector2, rot: int) -> float:
	var half := FARM_HALF if (rot & 1) == 0 else Vector2(FARM_HALF.y, FARM_HALF.x)
	var x0 := centre.x - half.x - 2.0
	var z0 := centre.y - half.y - 2.0
	var x1 := centre.x + half.x + 2.0
	var z1 := centre.y + half.y + 2.0
	var segs := _segments_near(design, x0, z0, x1, z1, ROAD_CLEAR_M)
	if segs.is_empty():
		return INF
	var sax := design._sax
	var saz := design._saz
	var sbx := design._sbx
	var sbz := design._sbz
	var shw := design._shw
	var gx := _walk(x0, x1)
	var gz := _walk(z0, z1)
	var ni := gx.size() - 1
	var nj := gz.size() - 1
	var best := INF
	for i in segs:
		var ax := sax[i]
		var az := saz[i]
		var abx := sbx[i] - ax
		var abz := sbz[i] - az
		var ll := maxf(abx * abx + abz * abz, 0.000001)
		var hw := shw[i]
		# Only a grid point nearer the segment's line than its half width + ROAD_CLEAR_M matters, and only one nearer
		# than the best so far (the grid point next to the segment's middle is counted first): all inside the segment's box
		# grown by the least of those distances.
		var m := hw + minf(ROAD_CLEAR_M, best)
		var mx := ax + abx * 0.5
		var mz := az + abz * 0.5
		var px := gx[clampi(int(roundf((mx - x0) / 2.0)), 0, ni)]
		var pz := gz[clampi(int(roundf((mz - z0) / 2.0)), 0, nj)]
		var tm := clampf(((px - ax) * abx + (pz - az) * abz) / ll, 0.0, 1.0)
		var dmx := px - (ax + abx * tm)
		var dmz := pz - (az + abz * tm)
		var dm := sqrt(dmx * dmx + dmz * dmz)
		if dm - hw < best:
			best = dm - hw
		m = minf(m, dm)
		var i0 := maxi(int(ceil((minf(ax, sbx[i]) - m - x0) / 2.0)), 0)
		var i1 := mini(int(floor((maxf(ax, sbx[i]) + m - x0) / 2.0)), ni)
		var j0 := maxi(int(ceil((minf(az, sbz[i]) - m - z0) / 2.0)), 0)
		var j1 := mini(int(floor((maxf(az, sbz[i]) + m - z0) / 2.0)), nj)
		for gi in range(i0, i1 + 1):
			var x := gx[gi]
			for gj in range(j0, j1 + 1):
				var z := gz[gj]
				var t := clampf(((x - ax) * abx + (z - az) * abz) / ll, 0.0, 1.0)
				var dx := x - (ax + abx * t)
				var dz := z - (az + abz * t)
				var edge := sqrt(dx * dx + dz * dz) - hw
				if edge < best:
					best = edge
	return best


## The points a walk from `a` to `b` in steps of 2 m takes (`a`, `a + 2.0`, ... while not past `b`), bit for bit.
static func _walk(a: float, b: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var v := a
	while v <= b:
		out.append(v)
		v += 2.0
	return out


## The road segments of the design's buckets over the rectangle whose bed can come within `within` m of it.
static func _segments_near(design: RegionDesign, x0: float, z0: float, x1: float, z1: float, within: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var start := design._sb_start
	var items := design._sb_items
	var sax := design._sax
	var saz := design._saz
	var sbx := design._sbx
	var sbz := design._sbz
	var shw := design._shw
	for bz in range(design._bucket(z0), design._bucket(z1) + 1):
		for bx in range(design._bucket(x0), design._bucket(x1) + 1):
			var key := bz * design._bkn + bx
			for q in range(start[key], start[key + 1]):
				var i := items[q]
				var m := shw[i] + within
				if minf(sax[i], sbx[i]) - m <= x1 and maxf(sax[i], sbx[i]) + m >= x0 \
						and minf(saz[i], sbz[i]) - m <= z1 and maxf(saz[i], sbz[i]) + m >= z0 and not out.has(i):
					out.append(i)
	return out


static func _try_farm(design: RegionDesign, centre: Vector2, rot: int, s: int, n: int, why := {}) -> Dictionary:
	var half := FARM_HALF if (rot & 1) == 0 else Vector2(FARM_HALF.y, FARM_HALF.x)
	# Clear of hamlets and bridges; the ground under the yard and round it: not too much relief, no road, no water.
	# Every one of these must pass, so they are asked cheapest first (what fails most, the relief, is one kernel call).
	for hm: Dictionary in design.hamlets:
		if (hm["pos"] as Vector2).distance_to(centre) < float(hm["radius_m"]) + 60.0:
			why["hamlet"] = int(why.get("hamlet", 0)) + 1
			return {}
	for bg: Dictionary in design.bridges:
		if (bg["pos"] as Vector2).distance_to(centre) < 50.0:
			return {}
	var gx := _walk(centre.x - half.x - 2.0, centre.x + half.x + 2.0)
	var gz := _walk(centre.y - half.y - 2.0, centre.y + half.y + 2.0)
	# The relief on nine of the grid's points first (its corners, the middles of its sides and its middle): when they
	# already rise and fall too much, so do all of them.
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for i in [0, gx.size() / 2, gx.size() - 1]:
		for j in [0, gz.size() / 2, gz.size() - 1]:
			xs.append(gx[i])
			zs.append(gz[j])
	var hs := design.design_heights(xs, zs)
	var lo := INF
	var hi := -INF
	for h in hs:
		lo = minf(lo, h)
		hi = maxf(hi, h)
	if hi - lo <= YARD_RELIEF_M:
		xs.resize(0)
		zs.resize(0)
		for x in gx:
			for z in gz:
				xs.append(x)
				zs.append(z)
		hs = design.design_heights(xs, zs)
		lo = INF
		hi = -INF
		for h in hs:
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if hi - lo > YARD_RELIEF_M:
		why["relief"] = int(why.get("relief", 0)) + 1
		return {}
	if _road_clearance(design, centre, rot) < ROAD_CLEAR_M:
		why["road"] = int(why.get("road", 0)) + 1
		return {}
	for k in xs.size():
		# (The river's water reaches 12 m from its edge: the edge test holds the water test too.)
		if design._query_river_info(xs[k], zs[k]).x < 12.0:
			why["water"] = int(why.get("water", 0)) + 1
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
	var end_y := snappedf(design.design_height(gate.x + front.x * walk, gate.y + front.y * walk), 0.25)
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
	if part.has("look"):                 # the dressing's materials for this building (SettlementDress._styles)
		part = part.duplicate()
		part["style"] = part["look"]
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
	job.keys = [key]                     # _grow reads the prefab cache by key (since the perf lane's user cache)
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
	var dressed := st.has("dress")       # a dressed settlement site: its small props join the dress mesh (one draw)
	var dbatch := Kit.Batch.new()
	var sbatch := Kit.Batch.new()        # and its buildings one mesh that casts shadows (one draw a pass, not one a house)
	var chimneys := PackedVector3Array()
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
		if dressed and String(p["kind"]) == "structure" and (pf.get("top", Vector3.INF) as Vector3) != Vector3.INF:
			chimneys.append(xf * (pf["top"] as Vector3))
		if dressed:
			(sbatch if String(p["kind"]) == "structure" else dbatch).add_mesh(msh, xf)
		else:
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
	if dressed and not sbatch.is_empty():
		var smi := MeshInstance3D.new()
		smi.name = "Structures"
		smi.mesh = sbatch.commit(mat, glow_mat)
		node.add_child(smi)
	if dressed:
		faces = SettlementDress.build(st, self, node, faces, visuals, mat, glow_mat, craft, dbatch, chimneys)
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
