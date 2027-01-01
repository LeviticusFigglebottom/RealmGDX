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
## Its pads go into RegionDesign.site_pads, so every page field levels the same cells. Its craft belongs to the block
## that holds `pos` (RegionPager): built by a task of its own once that block is live and the prefabs it needs have
## grown, committed in steps, freed with the block: a site on a border is whole and built once. From afar a page's
## sites are one stand-in mesh (far_arrays) built from the same prefabs.
## An instance holds the prefabs grown so far (one per world: RegionPager.sites_kit), shared by the site tasks, and
## their surfaces once read back (merging and stand-ins).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const PoiPlan := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")
const PoiGrammar := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")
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

## The far stand-in of a site (PADS.md section 9): a coloured height field of everything the site stands up, in cells
## of FAR_GRID m, from the parts' own tops down to FAR_BASE under the yard; its yard lies FAR_YARD_SINK under the
## yard's level, so that while the block is live and the site still to come it stays under the live yard.
const FAR_GRID := 0.5
const SHAPE_TRIS := 128                # a site's collision triangles per main-thread step (about 2 us each to build;
                                       # 256 made a 4.2-4.9 ms step on the PC)
const FAR_BASE := 7.0                  # the stand-in's sides reach this far under the yard (the far ground lies 2-6 m under it)
const FAR_YARD_SINK := 0.25
const FAR_PITCH := 1.1                 # neighbouring cells of a stand-in no further apart than this (m) are one roof
const FAR_BANK := 5.0                  # how far out the bank round a stand-in's yard runs while it falls to FAR_BASE
const FAR_TROD := 5                    # cells round what stands where the yard is bare earth; beyond, the country's own turf
const FAR_YARD := "#8c6e48"            # the YARD ground's second shade (voxel_terrain_mesher.gd), the stand-in's yard

var _prefabs := {}                     # "kind|type|seed" -> prefab (VoxelCraft), shared by the block tasks
var _mutex := Mutex.new()
var _key_locks := {}                   # key -> Mutex held while that prefab grows
var _src_hash := "-"                   # the craft cache's source hash ("-": not read yet)
var grow_ms := {}                      # key -> worker ms it took to grow or read (PADS.md)
var grow_delay_ms := 0                 # tests only: every growth takes this much longer
## The prefabs' surfaces as mesh arrays, read back once a world on the main thread (reading a mesh goes through the
## rendering server), one surface a step: key -> [[arrays, glow]]. Once every prefab of the plan is read (`_ready`),
## a block's task merges its sites per material and the far stand-ins can be built.
var _surfs := {}
var _used := {}                        # prefab key -> when its surfaces were last asked for (pack_idle)
var open_most := 192 * 1048576         # bytes of surfaces that stay open for the next site (_open_only); each opening takes a worker some 20 ms
var _open_bytes := {}                  # prefab key -> what its surfaces weigh open
var unpacked := 0                      # openings so far
var _zipped := {}                      # prefab key -> its surfaces compressed (_zip)
var _inst_mesh := {}                   # variant prefab key -> WeakRef of its shared mesh (_instance_layer)
var _props := {}                       # key -> part of the small props sites asked for (prop_surfaces), and those named for the disk
var _asked := {}
var decode_ms := {}                    # prefab key -> ms its raw surfaces took to decode (once, on a site's worker)
var drop_meshes := false               # let a prefab's own mesh go once read (when sites are merged, nothing draws it)
var as_arrays := true                  # what is grown here comes as arrays, not as a mesh to be read back from the card; a comparison switches it off
var _stored := {}                      # prefab keys written to disk by this process (stored)
var _ready := {}                       # key -> true once its surfaces are all read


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
	SettlementPlanner._Ctx.lap("last place joined")
	design._setup_clearings()                 # the woods stand back from a town, before anything is set among them
	LoadTrace.tick()
	SettlementPlanner._Ctx.lap("all: clearings")
	SettlementDress.plan_all(design)          # what stands round them (settlement/dress): yards, props, worn ground
	SettlementPlanner._Ctx.lap("all: dress")
	for rec: Dictionary in design.settlement_recs:
		SettlementPlanner.assign_variants(design, rec)
		var ruins := SettlementPlanner.ruin_marks(rec, float(design.ruined.get(int(rec.get("settlement_id", 0)), 0.0)), design.seed_val)
		if design.variant_of.is_valid() or not ruins.is_empty():
			SettlementPlanner.apply_marks(design, rec, func(sid: int, house: String) -> String:
				var own := String(design.variant_of.call(sid, house)) if design.variant_of.is_valid() else ""
				return own if own != "" else String(ruins.get(house, "")))
		_own_houses(design, rec)
	SettlementPlanner._Ctx.lap("all: variants, marks")
	var own: Array[PackedVector2Array] = []
	for rec2: Dictionary in design.settlement_recs:
		if (rec2.get("own_ground", PackedVector2Array()) as PackedVector2Array).size() > 2:
			own.append(rec2["own_ground"])
			_paving_last(design, rec2["own_ground"])
	var towns := own.size()
	var gates := _gates_of(design)
	for gt: Dictionary in gates:
		if not own.is_empty() and bool(gt["road"]):         # the road is the town's to a little way outside its gate
			own.append_array(gt["grounds"])
	LoadTrace.tick()
	if not own.is_empty():
		design.give_ground(own, towns)
	SettlementPlanner._Ctx.lap("all: gates, own ground")
	# The places of interest (cloud L pois, docs/cloud/l/POIS.md): set pieces with a story, clear of all the above.
	LoadTrace.tick()
	PoiPlan.plan_into(design)
	SettlementPlanner._Ctx.lap("all: places of interest")
	if design.country_rev >= RegionSwitch.TOWNED:      # where a dungeon lets him out that is not where he came in
		(load("res://world/region/second_mouths.gd") as GDScript).call(&"plan_into", design)
		for row: Dictionary in design.second_mouths:
			for its: Dictionary in design.sites:
				if String(its["id"]) == "second_%s" % row["site"]:
					its["parts"] = SiteSecondMouth.parts(row)
	# The 88 kinds of place, each on ground of its own (PlaceGround): last of all, clear of everything that stands.
	# A journey keeps the ones it has found; the first country had none that needed ground.
	if design.kept_places is Array:
		lay_places(design, WildCountry.with_ground(design.kept_places))
	elif design.country_rev >= RegionSwitch.GROUNDED:
		lay_places(design, WildCountry.design_rows(design, design.place_why))
	SettlementPlanner._Ctx.lap("all: wild places")
	design.index_site_pads()
	design.grounds()                                   # made here once: the blocks' workers only read it
	if not gates.is_empty():
		_ease_ways(design, _gate_ways(design, gates))
		design.index_site_pads()
	if design.country_rev >= RegionSwitch.TOWNED:      # when all is laid: the pits left in the towns' yards
		for rec3: Dictionary in design.settlement_recs:
			for _once_more in 3:
				var filled := TownQuarters.fill(design, rec3)
				if filled.is_empty():
					break
				design.site_pads.append_array(filled)
				design.index_site_pads()
	SettlementPlanner._Ctx.lap("all: pads indexed, gates' ways")


## Gives the rows of wild places their ground: their pads, and a site for a body made of craft. Before the first block is built.
static func lay_places(design: RegionDesign, rows: Array) -> void:
	design.places.append_array(rows)
	for row: Dictionary in rows:
		var gr: Dictionary = row.get("ground", {})
		if gr.is_empty():
			continue
		design.site_pads.append_array(gr["pads"])
		for sg: Dictionary in row.get("grounds", []):  # a camp's other seasons
			if String(sg["id"]) != String(gr["id"]):
				design.site_pads.append_array(sg["pads"])
		if not (gr["parts"] as Array).is_empty():      # a body made of craft is a site like any other: its block builds it
			design.sites.append(gr)


## Cloud X: the houses nobody lives in are for sale (ValleyHomesCountry), and grow with a room to own: a bed, a chest and a fire, the
## floor his to furnish (HomeDwellers `own`, OwnRoom). Outside they are the houses they were. None in a journey of the first country.
static func _own_houses(design: RegionDesign, rec: Dictionary) -> void:
	var empty := SettlementPeople.vacant_homes(rec)
	if empty.is_empty():
		return
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) == String(rec["id"]):
			for p: Dictionary in st["parts"]:
				if empty.has(String(p["id"])) and String(p["kind"]) == "structure":
					p["home"] = {"own": true, "household": 2}


const GATE_FLAT_M := 2.5               # to either side of a gate the way lies level with its floor
const GATE_RUN_M := 12.0                # and by here it has run into the street, or the road


## Every gate a way goes through: the way's points about it, and the road's bed there, asked before the road is given up.
static func _gates_of(design: RegionDesign) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	for rec: Dictionary in design.settlement_recs:
		var bare := (rec.get("own_ground", PackedVector2Array()) as PackedVector2Array).size() < 3      # a hamlet's street is the road itself
		for w: Dictionary in rec.get("walls", []):
			if not bool(w["gate"]) or String(w["side"]) != "gate":
				continue
			var p: Vector2 = w["pos"]
			var way := PackedVector2Array()
			var hw := 2.0
			var road := false
			var rid := ""
			for rd: Dictionary in design.plan.get("roads", []):
				if SettlementPlanner.poly_dist(p, rd["points"]) < 2.0:
					way = rd["points"]
					hw = float(rd["half_width"])
					road = true
					rid = String(rd["id"])
			if way.is_empty():
				for st: Dictionary in rec["streets"]:
					if SettlementPlanner.poly_dist(p, st["points"]) < 2.0:
						way = st["points"]
						hw = float(st["half_width"])
						break
			if way.is_empty():
				continue
			var k0 := SettlementCity.Build._along(way, p)
			var L := SettlementPlanner.poly_len(way)
			var at: Array = []
			for i in range(int(GATE_RUN_M + (ceilf(hw + RegionDesign.END_VERGE_M) if road else 0.0)), -1, -1):        # from both ends to the gate: the last laid lies on top
				for sg: float in ([1.0, -1.0] if i > 0 else [1.0]):
					var k := k0 + sg * float(i)
					if k < 0.0 or k > L:
						continue
					var q: Vector2 = SettlementPlanner.poly_at(way, k)[0]
					design._road(q.x, q.y, o)
					var own_bed := road and o[RegionDesign.O_ROAD] < 0.9
					if float(i) > GATE_RUN_M and not (own_bed and (bare or (q - p).dot(w["dir"]) > 0.0)):
						continue                                  # past the run only where the road comes to its point: the way beside it
					var outside := (q - p).dot(w["dir"]) > 0.0
					at.append([q, sg * float(i), o[RegionDesign.O_BED] if road and (outside or bare) and o[RegionDesign.O_ROAD] < 0.9 else INF, int(sg)])
			# A crossing nearer than that, outside or behind a hamlet's gate: the way runs on along each road that begins there, or their beds would stand cut off beside it.
			var grounds: Array[PackedVector2Array] = []
			var reach := GATE_RUN_M - 0.5                       # how far out the road gives up its strip
			var on := 1.0 if ((SettlementPlanner.poly_at(way, minf(k0 + 1.0, L))[0] as Vector2) - (SettlementPlanner.poly_at(way, maxf(k0 - 1.0, 0.0))[0] as Vector2)).dot(w["dir"] as Vector2) > 0.0 else -1.0
			var branch := 1
			var dn := L - k0 if on > 0.0 else k0
			var within := bare and dn >= GATE_RUN_M - 1.0 and L - dn < GATE_RUN_M - 1.0      # a hamlet's crossing just behind its gate
			if within:
				on = -on
				dn = L - dn
			if road and dn < GATE_RUN_M - 1.0:
				var node: Vector2 = way[way.size() - 1] if on > 0.0 else way[0]
				for rd2: Dictionary in design.plan.get("roads", []):
					var pts: PackedVector2Array = rd2["points"]
					if String(rd2["id"]) == rid or minf(pts[0].distance_to(node), pts[pts.size() - 1].distance_to(node)) > 0.1:
						continue
					branch += 1
					if pts[0].distance_to(node) > 0.1:
						pts = pts.duplicate()
						pts.reverse()
					var hw2 := float(rd2["half_width"])
					var far := minf(GATE_RUN_M - dn, SettlementPlanner.poly_len(pts))
					var arm: Array = []
					for i2 in range(int(far + ceilf(hw2 + RegionDesign.END_VERGE_M)), 0, -1):
						if float(i2) > SettlementPlanner.poly_len(pts):
							continue
						var q2: Vector2 = SettlementPlanner.poly_at(pts, float(i2))[0]
						design._road(q2.x, q2.y, o)
						if dn + float(i2) > GATE_RUN_M and o[RegionDesign.O_ROAD] >= 0.9:
							continue
						arm.append([q2, dn + float(i2), o[RegionDesign.O_BED] if o[RegionDesign.O_ROAD] < 0.9 else INF, branch])
					at = arm + at                               # the way through the gate itself is laid last
					var d2: Vector2 = ((SettlementPlanner.poly_at(pts, far)[0] as Vector2) - node).normalized()
					var s2 := Vector2(-d2.y, d2.x) * (hw2 + 2.0)
					grounds.append(PackedVector2Array([node - s2, node + s2, node + d2 * (far - 0.5) + s2, node + d2 * (far - 0.5) - s2]))
				if branch > 1 and not within:                   # (its own last bit goes with it)
					reach = dn + 0.5
			var dv: Vector2 = w["dir"]                          # what the road gives up: its own strip to where the way has met it
			var sv := Vector2(-dv.y, dv.x) * (hw + 2.0)
			var inner := k0 if (on > 0.0) != within else L - k0                  # how far within the gate this road begins
			var back := dv * ((dn + 0.5 if within and branch > 1 else GATE_RUN_M - 0.5) if bare else (inner + 0.5 if road and inner > 4.0 and inner < GATE_RUN_M else 4.0))        # within, a town's streets have it already, but not the last bit of a road that begins just there; a hamlet's street is the road
			var ground := PackedVector2Array([p - back - sv, p - back + sv, p + dv * reach + sv, p + dv * reach - sv])
			grounds.push_front(ground)
			out.append({"y": float(w["y"]), "at": at, "hw": hw, "road": road, "grounds": grounds, "on": int(on), "dn": dn if branch > 1 else INF})
	return out


## The way through each gate, laid over all else: one height with the gate's floor, then easing into what comes after it.
static func _gate_ways(design: RegionDesign, gates: Array[Dictionary]) -> PackedInt32Array:
	var add := PackedFloat64Array()
	var pins := PackedInt32Array()                      # the pads whose height stands: at the gate, and where the road takes over
	for gt: Dictionary in gates:
		var ends := {}                                      # side, or road past a crossing -> [how far the way was followed, its height there]
		for e: Array in gt["at"]:
			var side := int(e[3])
			if float(e[1]) != 0.0 and absf(float(e[1])) <= GATE_RUN_M and absf(float(e[1])) > float((ends.get(side, [0.0]) as Array)[0]):
				ends[side] = [absf(float(e[1])), float(e[2]) if is_finite(e[2]) else design.sample_height((e[0] as Vector2).x, (e[0] as Vector2).y)]
		# A crossing that near lies on the even slopes from the gate to where each road is itself again: their mean there.
		var dn := float(gt["dn"])
		var node_y := INF
		if is_finite(dn):
			var sum := 0.0
			var arms := 0
			for key: int in ends:
				if key > 1:
					var e2: Array = ends[key]
					sum += lerpf(float(gt["y"]), float(e2[1]), clampf((dn - GATE_FLAT_M) / maxf(float(e2[0]) - GATE_FLAT_M, 0.5), 0.0, 1.0))
					arms += 1
			node_y = sum / float(maxi(arms, 1))
		for a: Array in gt["at"]:
			var q: Vector2 = a[0]
			var mat := float(VoxelTerrainField.Mat.DIRT) + RegionPageField.WAY
			var hit := design._pads_at(q.x, q.y)
			for k in range(0, hit.size(), 3):
				if RegionPageField.is_way(design.site_pads, int(hit[k])):
					mat = design.site_pads[int(hit[k]) + 4]
			# One even slope from the gate's level to where the way has met the road or the street.
			var off := absf(float(a[1]))
			var y := float(gt["y"])
			if off > GATE_RUN_M:
				y = float(a[2])
			elif off > GATE_FLAT_M:
				var end: Array = ends[int(a[3])]
				if int(a[3]) > 1:                                    # past the crossing, from the height all its roads share
					y = lerpf(node_y, float(end[1]), clampf((off - dn) / maxf(float(end[0]) - dn, 0.5), 0.0, 1.0))
				else:
					if is_finite(node_y) and int(a[3]) == int(gt["on"]):
						end = [dn, node_y]
					y = lerpf(y, float(end[1]), (off - GATE_FLAT_M) / maxf(float(end[0]) - GATE_FLAT_M, 0.5))
			var pad := PackedFloat64Array([snappedf(q.x, 0.25), snappedf(q.y, 0.25), float(gt["hw"]) + 0.9, y, mat, 0.0, 0.0, 2.5])
			if pad_allowed(design, pad, 0):
				if off <= GATE_FLAT_M or (is_finite(a[2]) and off >= GATE_RUN_M):
					pins.append(design.site_pads.size() + add.size())
				add.append_array(pad)
	design.site_pads.append_array(add)
	return pins


const WAY_GRADE := 0.2                 # a town's street climbs no steeper, one in five: over a single metre the cells make a quarter of it

## No street steeper than a cart climbs: the way pads of all towns as one net, each held to WAY_GRADE from its neighbours, half
## by lowering what is high and half by raising what is low; `pins` keep their height. Pads on a gentler street stay as they were.
static func _ease_ways(design: RegionDesign, pins: PackedInt32Array) -> void:
	var pads := design.site_pads
	var at := PackedInt32Array()
	var cells := {}
	for p in range(0, pads.size(), 8):
		if RegionPageField.is_way(pads, p) and pads[p + 4] - floorf(pads[p + 4]) < 0.8:      # (not RegionPageField.LAND)
			(cells.get_or_add(Vector2i(floori(pads[p] / 6.5), floori(pads[p + 1] / 6.5)), []) as Array).append(at.size())
			at.append(p)
	var n := at.size()
	var near: Array[PackedInt32Array] = []
	var far: Array[PackedFloat64Array] = []
	var steep := false
	for i in n:
		var x := pads[at[i]]
		var z := pads[at[i] + 1]
		var c := Vector2i(floori(x / 6.5), floori(z / 6.5))
		var ni := PackedInt32Array()
		var fi := PackedFloat64Array()
		for a in range(-1, 2):
			for b in range(-1, 2):
				for j: int in cells.get(c + Vector2i(a, b), []):
					var d := Vector2(pads[at[j]] - x, pads[at[j] + 1] - z).length()
					if j == i or d > 6.5 or d >= pads[at[i] + 2] + pads[at[j] + 2]:
						continue
					var g := maxf(d, 0.25) * WAY_GRADE
					var dy := absf(pads[at[j] + 3] - pads[at[i] + 3])
					# The next along the street, and any other street whose surface this one's touches (one passed beside the great
					# street two and a half metres lower); far ones only where they matter, to keep the net small.
					if d <= 2.5 or dy > g * 0.5:
						ni.append(j)
						fi.append(g)
						steep = steep or dy > g
		near.append(ni)
		far.append(fi)
	if not steep:
		return
	var up := PackedFloat64Array()                      # the highest net under the streets, and the lowest over them
	var lo := PackedFloat64Array()
	var pu := PackedFloat64Array()                      # and what the pins allow
	var pl := PackedFloat64Array()
	for i in n:
		up.append(pads[at[i] + 3])
		lo.append(pads[at[i] + 3])
		pu.append(INF)
		pl.append(-INF)
	var pinned := {}
	for p in pins:
		pinned[p] = true
	for i in n:
		if pinned.has(at[i]):
			pu[i] = up[i]
			pl[i] = up[i]
	for turn in 60:
		var moved := false
		for s in n:
			var i := s if turn % 2 == 0 else n - 1 - s
			var ni := near[i]
			var fi := far[i]
			for k in ni.size():
				var j := ni[k]
				var g := fi[k]
				if up[j] + g < up[i] - 0.001:
					up[i] = up[j] + g
					moved = true
				if lo[j] - g > lo[i] + 0.001:
					lo[i] = lo[j] - g
					moved = true
				if pu[j] + g < pu[i] - 0.001:
					pu[i] = pu[j] + g
					moved = true
				if pl[j] - g > pl[i] + 0.001:
					pl[i] = pl[j] - g
					moved = true
		if not moved:
			break
	for i in n:
		if up[i] < lo[i] - 0.002 or pads[at[i] + 3] > pu[i] or pads[at[i] + 3] < pl[i]:
			pads[at[i] + 3] = maxf(minf((up[i] + lo[i]) * 0.5, pu[i]), pl[i])
	design.site_pads = pads


## A town's pads in two layers: the level ground under its houses first, then all that has a surface of its own, so no house's
## plot lays grass over the paving of a street that another of the town's sites holds.
static func _paving_last(design: RegionDesign, ground: PackedVector2Array) -> void:
	var all := design.site_pads
	var out := PackedFloat64Array()
	var top := PackedFloat64Array()
	var box := Rect2(ground[0], Vector2.ZERO)
	for q in ground:
		box = box.expand(q)
	for p in range(0, all.size(), 8):
		var at := Vector2(all[p], all[p + 1])
		if all[p + 4] >= 0.0 and box.has_point(at) and Geometry2D.is_point_in_polygon(at, ground):
			top.append_array(all.slice(p, p + 8))
		else:
			out.append_array(all.slice(p, p + 8))
	out.append_array(top)
	design.site_pads = out


# ------------------------------------------------------------------ dungeon mouths (docs/slice/b1/ENTRANCES.md)

const MOUTH_RELIEF_M := 8.0            # most the ground under a mouth's pad may rise and fall before a calmer spot is sought
const MOUTH_SEEK_M := 24.0             # how far from the site a calmer spot is sought
const MOUTH_SEEK_STEP_M := 2.0
const MOUTH_WALK_M := 4.0              # and its forecourt likes a walk of about this length, so that who stands there is not in the road
const VERGE_M := 1.0                   # so near a road's edge the road alone says how high the ground is
const WALK_MOST := 0.35                # number 5 on: the steepest that walk may be, whatever the hill does
const CUT_APRON := 0.5                 # the wall of a cut under a stair, hidden in the piece's own earth
const BODY_FORE_M := 4.0               # the forecourt before a body that holds a mouth
const MOUTH_OFF_M := 1.5               # its ground keeps this far from a road's edge


## The dungeon roster of a design: DungeonRoster.plan over the plan's sites, the world seed and the default dungeon
## knobs. {} when the plan has no sites.
static func roster_of(design: RegionDesign) -> Dictionary:
	var sites: Array = design.plan.get("sites", []) if design.plan is Dictionary else []
	if sites.is_empty():
		return {}
	return DungeonRoster.plan(sites, design.seed_val, DungeonRoster.resolve_knobs(), DungeonRoster.load_kinds())


## The piece that stands at a dungeon's mouth: {type (a VoxelCraft prop), half: Vector2 (its pad's half extents, site
## axes), forecourt_m, seed}. ONE function chooses it: the entrance piece of what lies below (`head`, SiteMouths.heads:
## a mine's adit, a temple's steps; its row also says where the mouth is and what ground is cut under its stair). Where the
## theme has no such pieces, Belorgard's barrow arch (the settlement rules' `entrances` give its size), one prefab for all.
static func entrance_piece(spec: Dictionary, head := {}) -> Dictionary:
	var poi := String(spec.get("poi", ""))
	if bool(spec.get("in_body", false)) and PoiBody.holds_mouth(poi):       # (the plan says it: RegionDesign.make_plan)
		# the place's own body has the mouth in it: nothing is built here, ValleyPlaces sets the body down
		var bh := PoiBody.half_of(poi)
		return {"type": "body/" + poi, "body": poi, "half": bh, "forecourt_m": BODY_FORE_M, "mouth_m": PoiBody.mouth_of(poi).y, "gate_m": bh.y + BODY_FORE_M * 0.5, "seed": 0}
	if not head.is_empty():
		var own := SiteMouths.piece(spec, head)
		if not own.is_empty():
			return own
	var er: Dictionary = SettlementPlanner.rules().get("entrances", {})
	var def: Dictionary = {"type": "barrow_arch", "half": [6.5, 6.8], "forecourt_m": 5.0}   # theme-lint: ok (a craft prop id, the fallback when settlement_rules.json has no entrances)
	var row: Dictionary = (er.get("by_poi", {}) as Dictionary).get(String(spec.get("poi", "")), er.get("default", def))
	var hv: Array = row.get("half", def["half"])
	return {"type": String(row.get("type", def["type"])), "half": Vector2(float(hv[0]), float(hv[1])),
		"forecourt_m": float(row.get("forecourt_m", def["forecourt_m"])), "seed": int(row.get("seed", 59))}


## One mouth per dungeon of the roster (every dungeon site of the plan), each a site of kind "entrance" in
## design.sites (its piece built by the block that holds it, like any site's craft) with its pads in design.site_pads.
## The piece stands beside the road at its site, its way in turned to it (_mouth_spot); rough ground is levelled by its pad. Returns the records
## [{id, plan_site, poi, slot, pos, rot, y, mouth: Vector2, out: Vector2 (the way out, unit), seed, piece}].
static func plan_mouths(design: RegionDesign) -> Array:
	var out: Array = []
	var specs: Array = design.dungeon_roster.get("specs", [])
	var by_id := {}
	for ps: Dictionary in design.plan.get("sites", []):
		by_id[String(ps.get("id", ""))] = ps
	var faces := {}                          # a mouth's face -> how many have it
	var heads := SiteMouths.heads(design.plan, design.dungeon_roster) if not specs.is_empty() and not RegionSwitch.first(design.country_rev) else {}      # the first country keeps its arches
	for spec: Dictionary in specs:
		var ps: Dictionary = by_id.get(String(spec.id), {})
		if ps.is_empty():
			continue
		if bool(ps.get("in_body", false)):
			spec = spec.merged({"in_body": true})
		var piece := entrance_piece(spec, heads.get(String(spec.id), {}))
		if design.country_rev >= RegionSwitch.TOWNED and piece.has("spec"):      # some forty mouths: no face more than twice
			for k in range(1, SiteMouths.KS):
				if int(faces.get(part_key(piece), 0)) < 2:
					break
				piece = entrance_piece(spec.merged({"another": k}), heads.get(String(spec.id), {}))
			faces[part_key(piece)] = int(faces.get(part_key(piece), 0)) + 1
		var site_c: Vector2 = (ps["pos"] as Vector2).snapped(Vector2(0.5, 0.5))
		var best := _mouth_spot(design, site_c, piece)
		if best.is_empty():
			continue
		var c2: Vector2 = best["pos"]
		var rot := int(best["rot"])
		var mouth: Vector2 = best["mouth"]
		var y := float(best["y"])
		var half: Vector2 = best["half"]
		var fm := float(piece["forecourt_m"])
		var id := "entrance_%s" % String(spec.id)
		var sd := int(spec.get("seed", 0)) & 0x7fffffff
		var part := {"id": id + "_arch", "kind": "prop", "type": String(piece["type"]), "pos": c2, "rot": rot, "seed": int(piece["seed"]), "y": y}
		if piece.has("spec"):
			part["kind"] = String(piece["kind"])
			part["spec"] = piece["spec"]
		var gate: Vector2 = best["gate"]
		var clear: Array = [Vector3(gate.x, gate.y, fm)]
		if gate != mouth:                       # the way through a body to the mouth in it
			clear.append(Vector3(mouth.x, mouth.y, fm))
		design.sites.append({"id": id, "kind": "entrance", "pos": c2, "rot": rot, "seed": sd, "y": y, "half": half,
			"parts": [] if piece.has("body") else [part], "hedge": PackedVector2Array(), "posts": PackedVector2Array(), "gate": gate,
			"track": PackedVector2Array(), "door": mouth, "keep_rects": [Rect2(c2 - half - Vector2(1, 1), half * 2.0 + Vector2(2, 2))],
			"keep_clear": clear + (best["walk"] as Array).map(func(w: Vector2) -> Vector3: return Vector3(w.x, w.y, TRACK_R + 0.5)), "pads": best["pads"], "road": "", "reach": half.length() + fm})
		design.site_pads.append_array(best["pads"])
		out.append({"id": id, "plan_site": String(spec.id), "poi": String(spec.get("poi", "")), "slot": int(spec.slot), "pos": c2,
			"rot": rot, "y": y, "mouth": mouth, "out": SitePlan.turn(rot, Vector2(0, 1)), "seed": sd, "piece": String(piece["type"])})
		var made := String((heads.get(String(spec.id), {}) as Dictionary).get("made", ""))
		if made != "":                          # a place SiteComposer laid out: people talk of it (ValleyRumours)
			(out[-1] as Dictionary)["made"] = made
		if design.country_rev >= RegionSwitch.TOWNED:      # what lies below it (second_mouths.gd)
			(out[-1] as Dictionary)["below"] = SiteSecondMouth.below(heads.get(String(spec.id), {}) as Dictionary)
			(out[-1] as Dictionary)["found"] = SiteFoundWay.found_kinds(heads.get(String(spec.id), {}) as Dictionary)      # and what other way in would suit it
		if piece.has("body"):
			(out[-1] as Dictionary)["body"] = String(piece["body"])
		if piece.has("door"):                    # the foot of its way in: the prompt is there too, for who walks down
			var dv: Vector3 = piece["door"]
			var dw := c2 + SitePlan.turn(rot, Vector2(dv.x, dv.z))
			(out[-1] as Dictionary)["door"] = Vector3(dw.x, y + dv.y, dw.y)
	return out


## The best place for a mouth near its site: beside the road, never on it. The piece looks at the nearest road, its ground keeps
## MOUTH_OFF_M from every road's edge, a short walk of its own joins its forecourt to the road; calm ground, near the site and
## with an easy walk is preferred. (It stood on the site's own point, which is a point of the road: a horse was stopped by it.)
static func _mouth_spot(design: RegionDesign, site_c: Vector2, piece: Dictionary) -> Dictionary:
	var roads: Array = []                    # [from, to, half width] of every stretch of road that matters here
	var far := MOUTH_SEEK_M + 40.0
	for i: int in _segments_near(design, site_c.x - far, site_c.y - far, site_c.x + far, site_c.y + far, 1.0):
		roads.append([Vector2(design._sax[i], design._saz[i]), Vector2(design._sbx[i], design._sbz[i]), float(design._shw[i])])
	var best := {}
	for dry: bool in [true, false]:
		var ring := 0.0
		while ring <= MOUTH_SEEK_M:
			var n := 1 if ring == 0.0 else int(ceil(TAU * ring / MOUTH_SEEK_STEP_M))
			for k in n:
				var c := (site_c + Vector2.from_angle(TAU * float(k) / float(n)) * ring).snapped(Vector2(0.5, 0.5))
				if not best.is_empty() and c.distance_to(site_c) * 0.3 > float(best["cost"]) + 0.01:      # no part of a cost is less than nothing: so far off it cannot be the better one
					continue
				var m := _mouth_at(design, c, piece, roads, dry)
				if m.is_empty():
					continue
				m["cost"] = float(m["cost"]) + c.distance_to(site_c) * 0.3
				if best.is_empty() or float(m["cost"]) < float(best["cost"]):
					best = m
			ring += MOUTH_SEEK_STEP_M
		if not best.is_empty():
			break
	return best


## The nearest point of `roads` to `p`: [point, distance to its edge]; [] without a road.
static func _road_point(roads: Array, p: Vector2) -> Array:
	var out: Array = []
	for r: Array in roads:
		var q := SettlementCity._near_pt(p, r[0], r[1])
		var e := q.distance_to(p) - float(r[2])
		if out.is_empty() or e < float(out[1]):
			out = [q, e]
	return out


## How far out of its middle a piece goes, toward its road.
static func half_out(piece: Dictionary) -> float:
	return maxf((piece["half"] as Vector2).y, float(piece.get("mouth_m", 0.0)))


static var planted_gate_within := false      # (test: the walk ends at the mouth itself, as in older countries)

## A mouth's piece standing at `c`, its way in to the nearest road: {pos, rot, mouth, y, half, relief, pads, walk, cost}; {} when it
## would stand in a road, in water (`dry`) or by a bridge, or its pads may not lie there.
static func _mouth_at(design: RegionDesign, c: Vector2, piece: Dictionary, roads: Array, dry: bool) -> Dictionary:
	var to := _road_point(roads, c)
	var look: Vector2 = ((to[0] as Vector2) - c).normalized() if not to.is_empty() and (to[0] as Vector2).distance_to(c) > 0.1 else Vector2(0, 1)
	var rot := SitePlan.quarter(look)
	var hp: Vector2 = piece["half"]
	var half := hp if (rot & 1) == 0 else Vector2(hp.y, hp.x)
	var body := Rect2(c - half, half * 2.0)
	for r: Array in roads:
		if SettlementCity.rect_seg_dist(body, r[0], r[1]) < float(r[2]) + MOUTH_OFF_M:
			return {}
	for bg: Dictionary in design.bridges:
		if (bg["pos"] as Vector2).distance_to(c) < float(bg["half_len"]) + half.length() + 6.0:
			return {}
	var front := SitePlan.turn(rot, Vector2(0, 1))
	var fm := float(piece["forecourt_m"])
	var lo := INF
	var hi := -INF
	for v: Vector2 in [c, c + half, c - half, c + Vector2(half.x, -half.y), c + Vector2(-half.x, half.y), c + front * (half.y + fm)]:
		if dry and design._query_river_info(v.x, v.y).x < 4.0:
			return {}
		var h := design.sample_height(v.x, v.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	var y := (lo + hi) * 0.5
	var mouth := c + front * (float(piece["mouth_m"]) if piece.has("mouth_m") else half.y + fm * 0.5)
	var gate := c + front * float(piece["gate_m"]) if piece.has("gate_m") else mouth      # where its walk ends: before the piece, or before the body the mouth is in
	if design.country_rev >= RegionSwitch.TOWNED and not piece.has("gate_m") and not planted_gate_within:
		gate = c + front * (half_out(piece) + fm * 0.5)      # a mouth lies within its level ground: the walk sank there, and that ground ended in a wall across it
	var graded := design.country_rev >= RegionSwitch.TOWNED and not planted_gate_within
	var level := fm * 0.6 if graded else 0.0             # of the walk so much lies in the level forecourt: the climb has only the rest ...
	var climb := 0.0                                     # ... up to the verge, where no pad applies any more (RegionDesign._pads_at)
	var near := _road_point(roads, gate)
	var walk: Array = []
	var cost := hi - lo + maxf(hi - lo - MOUTH_RELIEF_M, 0.0) * 10.0 + (1.0 - front.dot(look)) * 8.0
	var bed := 0.0
	var gap := 0.0
	if not near.is_empty():
		gap = maxf(float(near[1]), 0.0)
		bed = _road_at(design, (near[0] as Vector2).x, (near[0] as Vector2).y).y
		y = clampf(y, minf(bed - gap * TRACK_GRADE, hi), maxf(bed + gap * TRACK_GRADE, lo))      # as near the road's level as the ground lets it
		if graded:      # and never so far from it that the walk is a stair without steps; it starts beside the road, where the land does not lie as high as the crown
			var verge := gate + ((near[0] as Vector2) - gate).normalized() * maxf(gap - VERGE_M, 0.0)
			bed = design.design_height(verge.x, verge.y)
			climb = maxf(gap - VERGE_M - level, 0.0)
			y = clampf(y, bed - climb * WALK_MOST, bed + climb * WALK_MOST)
			cost += maxf(maxf(lo - y, y - hi), 0.0) * 10.0
			lo = minf(lo, y)
			hi = maxf(hi, y)
	y = snappedf(y, 0.25) if not graded or near.is_empty() else (floorf(y * 4.0) * 0.25 if y > bed else ceilf(y * 4.0) * 0.25)
	var apron := maxf(3.0, (hi - lo) * 0.75)
	var pads := PackedFloat64Array()
	if not near.is_empty():
		cost += absf(float(near[1]) - MOUTH_WALK_M - level) * 0.8 + maxf(absf(y - bed) - gap * TRACK_GRADE, 0.0) * 8.0
		var steps := int(ceil(gap))
		for k in range(steps, 0, -1):                       # the walk: an even slope from the road to the forecourt
			var t := float(k) / float(steps)
			var q := gate + ((near[0] as Vector2) - gate).normalized() * (gap * t)
			walk.append(q)
			pads.append_array(PackedFloat64Array([q.x, q.y, TRACK_R, snappedf(lerpf(y, bed, t if not graded else clampf((gap * t - level) / maxf(climb, 0.1), 0.0, 1.0)), 0.25), float(F.Mat.DIRT) + (RegionPageField.SOFT if graded else 0.0), 0.0, 0.0, TRACK_APRON]))
	pads.append_array(PackedFloat64Array([c.x, c.y, 0.0, y, -1.0, half.x, half.y, apron,
		gate.x, gate.y, fm * 0.6, y, float(F.Mat.DIRT), 0.0, 0.0, maxf(2.0, apron * 0.75)]))
	if (piece.get("dug", Rect2()) as Rect2).has_area():       # under its stair the land is cut away: the piece brings its own earth
		var dg: Rect2 = piece["dug"]
		var dm := c + SitePlan.turn(rot, dg.get_center())
		var dh := dg.size * 0.5 if (rot & 1) == 0 else Vector2(dg.size.y, dg.size.x) * 0.5
		pads.append_array(PackedFloat64Array([dm.x, dm.y, 0.0, y - snappedf(float(piece["depth_m"]) + 0.125, 0.25), -1.0, dh.x, dh.y, CUT_APRON]))
	for p in range(0, pads.size(), 8):
		if not pad_allowed(design, pads, p):
			return {}
	return {"pos": c, "rot": rot, "mouth": mouth, "gate": gate, "y": y, "half": half, "relief": hi - lo, "pads": pads, "walk": walk, "cost": cost}


## Every dungeon's mouth and farmstead that stands in a road's way, in words (none should: they belong beside it).
static func across_roads(design: RegionDesign) -> PackedStringArray:
	var out := PackedStringArray()
	for st: Dictionary in design.sites:
		if not ["entrance", "farmstead"].has(String(st["kind"])):
			continue
		var c: Vector2 = st["pos"]
		var h: Vector2 = st["half"]
		for rd: Dictionary in design.plan.get("roads", []):
			var pts: PackedVector2Array = rd["points"]
			for i in range(1, pts.size()):
				if SettlementCity.rect_seg_dist(Rect2(c - h, h * 2.0), pts[i - 1], pts[i]) < float(rd["half_width"]) + 0.5:
					out.append("%s at (%.1f, %.1f) stands in %s" % [st["id"], c.x, c.y, rd["id"]])
					break
	return out


## SHA-256 prefix of every site and pad: the same seed and plan give the same digest.
static func digest(design: RegionDesign) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(var_to_bytes(design.sites))
	c.update(var_to_bytes(design.places))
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
		if kind == "structure" and RoomsSwitch.for_site(type) != RoomsSwitch.OLD:
			parts[-1]["rooms"] = RoomsSwitch.for_site(type)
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


## Each building's own ground at a settlement's site: its footprint, half a metre in. The planner puts them first among what the site
## keeps clear, in the order of its parts and a metre out (SettlementPlanner); what follows there is yards, squares and fields.
static func own_ground(st: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if String(st["kind"]) != "settlement":
		return out
	var rects: Array = st["keep_rects"]
	for p: Dictionary in st["parts"]:
		if String(p["kind"]) == "structure" and out.size() < rects.size():
			var foot := (rects[out.size()] as Rect2).grow(-1.0)
			out.append(foot.grow(-minf(0.5, minf(foot.size.x, foot.size.y) * 0.25)))
	return out


# ------------------------------------------------------------------ craft (on a block's worker)

## The prefab of a part: grown once a world (from the craft job's disk cache when it has it) and shared. A second
## caller for the same prefab waits on its key's lock while the first grows it (the grower is already running, so
## the wait cannot hold up the pool).
## A part's prefab key: its `look` (the dressing's materials for a building, SettlementDress._styles) is its style.
## Every key of a part here and in RegionPager is this one.
static func part_key(part: Dictionary) -> String:
	if part.has("look"):
		var q := part.duplicate()
		q["style"] = q["look"]
		return CraftJob.key_of(q)
	return CraftJob.key_of(part)


func prefab(part: Dictionary) -> Dictionary:
	var key := part_key(part)
	if part.has("look"):                 # the dressing's materials for this building (SettlementDress._styles)
		part = part.duplicate()
		part["style"] = part["look"]
	_mutex.lock()
	var pf: Variant = _prefabs.get(key)
	if not _key_locks.has(key):
		_key_locks[key] = Mutex.new()
	var kl: Mutex = _key_locks[key]
	_mutex.unlock()
	if typeof(pf) != TYPE_NIL and not (pf as Dictionary).has("dropped"):
		return pf
	kl.lock()
	_mutex.lock()
	pf = _prefabs.get(key)
	var src := _src_hash
	_mutex.unlock()
	if typeof(pf) != TYPE_NIL and not (pf as Dictionary).has("dropped"):
		kl.unlock()
		return pf
	var t0 := Time.get_ticks_usec()
	var out := {}
	if String(part["kind"]) == "poi":
		# A place of interest grows from its own grammar (docs/cloud/l/POIS.md), not the craft job.
		if src == "-":
			src = CraftJob._sources_hash()
		var pj := CraftJob.new()
		pj._src_hash = src
		out = pj._pf_lookup(_disk_key(part))
		if out.is_empty():
			out = PoiGrammar.prefab(part["spec"], as_arrays)
	elif String(part["kind"]) in ["mouth", SiteSecondMouth.KIND]:
		# A dungeon's mouth: its entrance piece (SiteMouths, docs/cloud/db/MOUTHS.md).
		if src == "-":
			src = CraftJob._sources_hash()
		var mj := CraftJob.new()
		mj._src_hash = src
		out = mj._pf_lookup(_disk_key(part))
		if out.is_empty():
			out = SiteMouths.prefab(part, as_arrays) if String(part["kind"]) == "mouth" else SiteSecondMouth.prefab(part, as_arrays)
	else:
		if src == "-":
			src = CraftJob._sources_hash()
		var job := CraftJob.new()
		job.craft = Craft.new()
		job.craft.surfaces_only = as_arrays
		job._src_hash = src
		job._specs = [part.duplicate(true)]
		job.keys = [key]                     # its finished-prefab cache is keyed by this (CraftJob._grow)
		job.built.resize(1)
		job._grow(0)
		out = job.built[0]
	var on_disk: Array = out.get("surfaces", [])
	out.erase("surfaces")                    # held once, in _zipped, where they can be put away
	if not on_disk.is_empty():
		out["mesh"] = null                    # nothing goes to the card and nothing is read back; nobody draws it by itself (_mesh_of makes one)
		if not drop_meshes:
			var m := ArrayMesh.new()
			for sf: Array in on_disk:
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sf[0] as Array)
				if bool(sf[1]):
					m.surface_set_name(m.get_surface_count() - 1, "glow")
			out["mesh"] = m
	if grow_delay_ms > 0:
		OS.delay_msec(grow_delay_ms)      # tests: a slow growth (test_region_sites)
	# Put away on the worker that grew them: twenty megabytes a house as plain arrays, and a start grows a city's at once.
	# With a mesh made of them too (drop_meshes off), so that no worker ever asks the card for them.
	var packed: Array = _zip(on_disk) if not on_disk.is_empty() else []
	var packed_far: Array = []
	if out.get("coarse") is Array:
		var cs: Array = out["coarse"]
		packed_far = _zip([[cs[0], false], [cs[1], true]].filter(func(sf: Array) -> bool: return typeof(sf[0]) != TYPE_NIL))
	_mutex.lock()
	_src_hash = src
	_prefabs[key] = out
	if not on_disk.is_empty():
		# Read whole from the craft job's finished-prefab cache: its surfaces are here already, nothing to read back.
		_zipped[key] = packed
	if out.get("coarse") is Array:
		_zipped[key + "|coarse"] = packed_far
		_used[key + "|coarse"] = Time.get_ticks_msec()
		out["coarse"] = true                 # with the other surfaces, so they are packed away alike
	grow_ms[key] = (Time.get_ticks_usec() - t0) / 1000.0
	_mutex.unlock()
	kl.unlock()
	return out


## Grows every prefab of `sites` in plan order (tools and tests; RegionPager grows them one at a time by need,
## RegionPager._want_sites).
func warm(sites: Array) -> void:
	for st: Dictionary in sites:
		for p: Dictionary in st["parts"]:
			prefab(p)


## Surfaces of a grown prefab's mesh (0 when it has none): RegionPager reads each in a main-thread step.
func surface_count(key: String) -> int:
	_mutex.lock()
	var pf: Dictionary = _prefabs.get(key, {})
	var held := _surfs.has(key) or _zipped.has(key)      # grown as arrays: nothing to read
	_mutex.unlock()
	if pf.is_empty() or pf.get("mesh") == null or held:
		return 0
	return (pf["mesh"] as ArrayMesh).get_surface_count()


## Main thread only: reads one surface of a prefab back from the rendering server. Its cost is that of the prefab's
## size, once a world; nothing in it grows with a block or with the number of sites.
func read_surface(key: String, si: int) -> void:
	_mutex.lock()
	var pf: Dictionary = _prefabs.get(key, {})
	_mutex.unlock()
	if pf.is_empty() or pf.get("mesh") == null:
		return
	var msh: ArrayMesh = pf["mesh"]
	# The raw buffers only (a copy): a worker decodes them (decode_raw) for merging and reads them for the stand-ins.
	# Decoded here by the rendering server they cost the main thread 13 ms a surface on average, 87 ms at worst.
	var raw := RenderingServer.mesh_get_surface(msh.get_rid(), si)
	var rec := [{"raw": raw} if raw_decodable(raw) else msh.surface_get_arrays(si), msh.surface_get_name(si) == "glow"]
	_mutex.lock()
	if not _surfs.has(key):
		_surfs[key] = []
	(_surfs[key] as Array).append(rec)
	_mutex.unlock()


## What a part is called on disk: its key, and for a place of interest what it was told to grow.
static func _disk_key(part: Dictionary) -> String:
	return "%s|%s" % [part_key(part), var_to_str(part["spec"]).sha256_text()] if String(part["kind"]) == "poi" else part_key(part)


func from_disk(key: String) -> bool:
	_mutex.lock()
	var yes := bool((_prefabs.get(key, {}) as Dictionary).get("pf_cached", false))
	_mutex.unlock()
	return yes


## Low-priority worker (RegionPager, once a prefab is ready): a prefab grown here goes to disk finished, so that the next
## visit, or the next start, neither grows it nor asks the card for it. True when a file was written.
func store_finished(part: Dictionary) -> bool:
	var key := part_key(part)
	_mutex.lock()
	var pf: Dictionary = (_prefabs.get(key, {}) as Dictionary).duplicate()
	var src := _src_hash
	_mutex.unlock()
	if pf.is_empty() or pf.has("dropped") or bool(pf.get("pf_cached", false)) or src == "-" or src == "":
		return false
	var surfs: Array = []
	for sf: Array in _surfaces(key):
		surfs.append([decode_raw((sf[0] as Dictionary)["raw"]) if sf[0] is Dictionary else sf[0], sf[1]])
	if surfs.is_empty():
		return false
	var job := CraftJob.new()
	job._src_hash = src
	job.pf_store(_disk_key(part), pf, surfs, _surfaces(key + "|coarse") if pf.has("coarse") else [])
	if not job.pf_known(_disk_key(part)):
		return false                         # a full disk, or a kind the format does not keep: it is never let go
	_mutex.lock()
	_stored[key] = true
	_mutex.unlock()
	return true


## Main thread, after a prefab's last read: sites that need it may merge it from now on. Its own mesh is let go (its
## buffers on the card): every site merges from the surfaces read back, kept in memory for the next time a site's
## block comes (STREAMING.md).
func mark_key_ready(key: String, no_visuals := false) -> void:
	_mutex.lock()
	_ready[key] = true
	_used[key] = Time.get_ticks_msec()
	if _prefabs.has(key) and (no_visuals or (drop_meshes and (_surfs.has(key) or _zipped.has(key)))):    # nothing will draw it
		(_prefabs[key] as Dictionary)["mesh"] = null
	_mutex.unlock()


## A small prop for a site to merge by hand (SettlementDress; on the site's worker): {"pf", "arrays": [[arrays, glow]]}.
## Its surfaces are held once, no mesh stays, and RegionPager stores it and lets it go like a house (props_to_store,
## forget_idle_props).
func prop_surfaces(part: Dictionary) -> Dictionary:
	var key := part_key(part)
	_mutex.lock()
	_used[key] = Time.get_ticks_msec()        # before it is looked for: forget_idle_props leaves it alone from here on
	_props[key] = part
	_mutex.unlock()
	var pf := prefab(part)
	var arrays := _surface_arrays(key)
	mark_key_ready(key)
	return {"pf": pf, "arrays": arrays}


## Props grown here and not yet on disk, as parts for store_finished (each is named once).
func props_to_store() -> Array:
	var out: Array = []
	_mutex.lock()
	for key: String in _props:
		if _ready.has(key) and not _stored.has(key) and not _asked.has(key) and not bool((_prefabs.get(key, {}) as Dictionary).get("pf_cached", false)):
			_asked[key] = true
			out.append(_props[key])
	_mutex.unlock()
	return out


## Main thread: props on disk that no site asked for in `ms` go, looked at and let go under one lock (a site's worker may
## be about to ask).
func forget_idle_props(ms: int) -> int:
	var n := 0
	_mutex.lock()
	for key: String in _props.keys():
		if Time.get_ticks_msec() - int(_used.get(key, 0)) >= ms and (_stored.has(key) or bool((_prefabs.get(key, {}) as Dictionary).get("pf_cached", false))):
			_forget(key)
			_props.erase(key)
			_asked.erase(key)
			n += 1
	_mutex.unlock()
	return n


## A prefab's mesh: its own, or (once let go) one made again from its surfaces (the unmerged path only).
func _mesh_of(key: String, pf: Dictionary) -> ArrayMesh:
	if is_instance_valid(pf.get("mesh")):
		return pf["mesh"]
	var m := ArrayMesh.new()
	for sf: Array in _surface_arrays(key):
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sf[0] as Array)
		m.surface_set_name(m.get_surface_count() - 1, "glow" if bool(sf[1]) else "solid")
	return m


## From this far to the middle of a site's instances of one prefab, they are drawn in coarse voxels (VoxelCraft.coarse_arrays).
const COARSE_M := 140.0


## Building variants drawn as instances (settlement_rules.json "variants"); REALM_NO_VARIANTS=1 batches them (the A/B photos).
static func variants_on() -> bool:
	return OS.get_environment("REALM_NO_VARIANTS") == ""


## One prefab's variants in a site: a MultiMeshInstance3D of the prefab's one shared mesh, which every site in reach
## shares and which goes when the last of them does (_inst_mesh holds it weakly; its surfaces stay in memory for the
## next time). One surface, so one draw a pass. Returns the draws.
func _instance_layer(node: Node3D, key: String, g: Dictionary, mat: Material, glow_mat: Material, ups: Variant) -> int:
	var xfs: Array = g["xfs"]
	var buf := PackedFloat32Array()
	buf.resize(xfs.size() * 20)
	for i in xfs.size():
		var x: Transform3D = xfs[i]
		var c: Color = g["tints"][i]
		var o := i * 20
		for r in 3:
			buf[o + r * 4] = x.basis.x[r]
			buf[o + r * 4 + 1] = x.basis.y[r]
			buf[o + r * 4 + 2] = x.basis.z[r]
			buf[o + r * 4 + 3] = x.origin[r]
		buf[o + 12] = c.r
		buf[o + 13] = c.g
		buf[o + 14] = c.b
		buf[o + 15] = 1.0                 # the vertex colour's alpha is the sky openness: never tinted
		buf[o + 16] = float(g["wears"][i])
	var solid: Variant = (g["solid"] as Array)[0]
	if typeof(solid) == TYPE_NIL:
		return 0
	var coarse: Variant = null
	for cf: Array in g["coarse"]:
		if not bool(cf[1]):
			coarse = cf[0]
	var near := _instances(node, key, solid as Array, xfs.size(), buf, mat, ups)
	if typeof(coarse) == TYPE_NIL:
		return 1
	# Far off, the same houses in voxels twice the size: past COARSE_M the nearest of them is some 100 m from the eye,
	# where such a voxel is about a pixel. Only one of the two is ever drawn.
	near.visibility_range_end = COARSE_M
	var far := _instances(node, key + "|coarse", coarse as Array, xfs.size(), buf, mat, ups)
	far.visibility_range_begin = COARSE_M
	return 1


func _instances(node: Node3D, key: String, solid: Array, count: int, buf: PackedFloat32Array, mat: Material, ups: Variant) -> MultiMeshInstance3D:
	_mutex.lock()
	var wr: WeakRef = _inst_mesh.get(key)
	var mesh: ArrayMesh = wr.get_ref() if is_instance_valid(wr) else null
	if not is_instance_valid(mesh):
		mesh = ArrayMesh.new()
		_inst_mesh[key] = weakref(mesh)
	_mutex.unlock()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	# Every site hands the mesh's buffers over; the first upload fills it and the rest find it full.
	var up_mesh := [mesh, [solid], mat, RegionPager.arrays_bytes(solid as Array)]
	var up_inst := [mm, count, buf, mesh, buf.size() * 4]
	if typeof(ups) == TYPE_NIL:
		RegionPager.upload(up_mesh)
		RegionPager.upload(up_inst)
	else:
		(ups as Array).append(up_mesh)
		(ups as Array).append(up_inst)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Variants_%d" % node.get_child_count()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	node.add_child(mmi)
	return mmi


## A variant's surfaces as [solid arrays or null, lit arrays or null]: the mesher's solid and swaying surfaces share a
## material, so they are joined once and kept in the prefab's surfaces' place (merging and the stand-ins read them too).
func _variant_arrays(key: String) -> Array:
	var s := _surface_arrays(key)
	if s.size() > 2 or (s.size() == 2 and bool(s[0][1]) == bool(s[1][1])):
		var bt := Kit.Batch.new()
		for sf: Array in s:
			bt.add_arrays(sf[0] as Array, Transform3D.IDENTITY, bool(sf[1]))
		s = []
		for bs: Array in RegionPager.batch_surfaces(bt, null, null):
			s.append([bs[0], bs[2]])
		var packed := _zip(s)
		_mutex.lock()
		_surfs[key] = s
		_zipped[key] = packed
		_open_only(key)
		_mutex.unlock()
	var out: Array = [null, null]
	for sf2: Array in s:
		out[1 if bool(sf2[1]) else 0] = sf2[0]
	return out


## True when every prefab of `st` has grown and been read back.
func site_ready(st: Dictionary) -> bool:
	_mutex.lock()
	var r := true
	for p: Dictionary in st["parts"]:
		r = r and _ready.has(part_key(p))
	_mutex.unlock()
	return r


func _surfaces(key: String) -> Array:
	_mutex.lock()
	_used[key] = Time.get_ticks_msec()
	var s: Array = _surfs.get(key, [])
	var z: Variant = _zipped.get(key) if s.is_empty() else null
	_mutex.unlock()
	if typeof(z) == TYPE_NIL:
		return s
	s = _unzip(z as Array)                     # on the worker that asks: some 20 ms a house
	_mutex.lock()
	unpacked += 1
	if _zipped.has(key):                       # (let go meanwhile: his alone)
		_surfs[key] = s
		_open_only(key)
	_mutex.unlock()
	return s


## Under the lock: of the surfaces that are also held compressed no more stay open than OPEN_MB, the longest unused go first
## (never `key`, asked for just now). Whoever is merging them holds them himself.
func _open_only(key: String) -> void:
	if not _open_bytes.has(key):
		_open_bytes[key] = zip_bytes(_zipped[key])
	var all := 0
	var held: Array[String] = []
	for k: String in _surfs:
		if _open_bytes.has(k) and _zipped.has(k):
			all += int(_open_bytes[k])
			if k != key:
				held.append(k)
	if all <= open_most:
		return
	held.sort_custom(func(a: String, b: String) -> bool: return int(_used.get(a, 0)) < int(_used.get(b, 0)))
	for k2 in held:
		_surfs.erase(k2)
		all -= int(_open_bytes[k2])
		if all <= open_most:
			return


## What compressed surfaces weigh when they are open.
static func zip_bytes(z: Array) -> int:
	var n := 0
	for sf: Array in z:
		for v: Variant in (sf[0] as Array if sf[0] is Array else (sf[0] as Dictionary).values()):
			if v is Array and (v as Array).size() == 3:
				n += int(v[1])
	return n


## Low-priority worker (RegionPager, now and then): the surfaces no site has asked for in `idle_ms` are held compressed
## until one does. A grown house is about 20 MB of arrays, a city's prefabs near a gigabyte, and every town the player
## has passed stays grown; most of it is only wanted again when a block comes back. Returns how many were put away.
func pack_idle(idle_ms: int) -> int:
	var now := Time.get_ticks_msec()
	_mutex.lock()
	var keys: Array = _surfs.keys().filter(func(k: String) -> bool: return now - int(_used.get(k, now)) >= idle_ms and (_ready.has(k) or k.ends_with("|coarse")))
	_mutex.unlock()
	var saved := 0
	for key: String in keys:
		_mutex.lock()
		var s: Array = _surfs.get(key, [])
		var have := _zipped.has(key)
		_mutex.unlock()
		if not have:
			var z := _zip(s)
			_mutex.lock()
			_zipped[key] = z                   # kept from then on: the surfaces of a ready prefab never change
			_mutex.unlock()
		_mutex.lock()
		if now - int(_used.get(key, now)) >= idle_ms and is_same(_surfs.get(key), s):
			_surfs.erase(key)
			saved += 1
		_mutex.unlock()
	return saved


## Surfaces with every buffer compressed: [[slots or raw dictionary, glow]], a buffer as [type, bytes, zstd bytes].
static func _zip(s: Array) -> Array:
	var out: Array = []
	for sf: Array in s:
		if sf[0] is Dictionary:
			var raw: Dictionary = ((sf[0] as Dictionary)["raw"] as Dictionary).duplicate()
			for k: String in raw:
				if raw[k] is PackedByteArray:
					raw[k] = _zip_buffer(raw[k])
			out.append([raw, sf[1]])
		else:
			out.append([(sf[0] as Array).map(_zip_buffer), sf[1]])
	return out


static func _zip_buffer(v: Variant) -> Variant:
	var t := typeof(v)
	if t < TYPE_PACKED_BYTE_ARRAY:
		return v
	var b: PackedByteArray = v if t == TYPE_PACKED_BYTE_ARRAY else v.to_byte_array()
	return [t, b.size(), b.compress(FileAccess.COMPRESSION_ZSTD)] if not b.is_empty() else v


static func _unzip(z: Array) -> Array:
	var out: Array = []
	for sf: Array in z:
		if sf[0] is Dictionary:
			var raw: Dictionary = (sf[0] as Dictionary).duplicate()
			for k: String in raw:
				raw[k] = _unzip_buffer(raw[k])
			out.append([{"raw": raw}, sf[1]])
		else:
			out.append([(sf[0] as Array).map(_unzip_buffer), sf[1]])
	return out


static func _unzip_buffer(v: Variant) -> Variant:
	if not (v is Array) or (v as Array).size() != 3 or not (v[2] is PackedByteArray):
		return v
	var b: PackedByteArray = (v[2] as PackedByteArray).decompress(int(v[1]), FileAccess.COMPRESSION_ZSTD)
	var which: int = int(v[0])
	if which == TYPE_PACKED_VECTOR3_ARRAY: return b.to_vector3_array()
	elif which == TYPE_PACKED_VECTOR2_ARRAY: return b.to_vector2_array()
	elif which == TYPE_PACKED_COLOR_ARRAY: return b.to_color_array()
	elif which == TYPE_PACKED_INT32_ARRAY: return b.to_int32_array()
	elif which == TYPE_PACKED_FLOAT32_ARRAY: return b.to_float32_array()
	return b


## A prefab's surfaces as whole mesh arrays ([[arrays, glow]]), raw ones decoded once (on the worker that first asks)
## and kept in their place.
func _surface_arrays(key: String) -> Array:
	var s := _surfaces(key)
	var out: Array = []
	var changed := false
	for sf: Array in s:
		if sf[0] is Dictionary:
			var t0 := Time.get_ticks_usec()
			out.append([decode_raw((sf[0] as Dictionary)["raw"]), sf[1]])
			changed = true
			_mutex.lock()
			decode_ms[key] = float(decode_ms.get(key, 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0
			_mutex.unlock()
		else:
			out.append(sf)
	if changed:
		_mutex.lock()
		_surfs[key] = out
		_zipped.erase(key)                     # the decoded ones are what is packed away next time
		_mutex.unlock()
	return out


## True when a raw surface (RenderingServer.mesh_get_surface) has the plain layout decode_raw reads: 32-bit float
## positions, octahedral normals, 8-bit colours, float UVs, no compression, no skin.
static func raw_decodable(raw: Dictionary) -> bool:
	var fmt := int(raw.get("format", 0))
	var n := int(raw.get("vertex_count", 0))
	if n <= 0 or (fmt & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES) != 0 or (fmt & (Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS)) != 0:
		return false
	if (fmt & (Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3)) != 0:
		return false
	if int(raw.get("primitive", Mesh.PRIMITIVE_TRIANGLES)) != Mesh.PRIMITIVE_TRIANGLES:
		return false
	return RenderingServer.mesh_surface_get_format_vertex_stride(fmt, n) == 12 and (fmt & Mesh.ARRAY_FORMAT_NORMAL) != 0


static func _oct(vd: PackedByteArray, o: int) -> Vector3:
	var ox := float(vd.decode_u16(o)) / 65535.0 * 2.0 - 1.0
	var oy := float(vd.decode_u16(o + 2)) / 65535.0 * 2.0 - 1.0
	var nv := Vector3(ox, oy, 1.0 - absf(ox) - absf(oy))
	if nv.z < 0.0:
		nv = Vector3((1.0 - absf(oy)) * signf(ox), (1.0 - absf(ox)) * signf(oy), nv.z)
	return nv.normalized()


## A raw surface (raw_decodable) as mesh arrays, safe on a worker: the rendering server's own decoding
## (surface_get_arrays) runs on the main thread. Positions, normals, colours, UV, UV2 and indices; tangents are not
## kept (the voxel materials do not use them).
static func decode_raw(raw: Dictionary) -> Array:
	var n := int(raw["vertex_count"])
	var fmt := int(raw["format"])
	var vd: PackedByteArray = raw["vertex_data"]
	var ad: PackedByteArray = raw.get("attribute_data", PackedByteArray())
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var pos := vd.slice(0, n * 12).to_float32_array()
	var v := PackedVector3Array()
	v.resize(n)
	for i in n:
		v[i] = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])
	a[Mesh.ARRAY_VERTEX] = v
	var off_n := RenderingServer.mesh_surface_get_format_offset(fmt, n, Mesh.ARRAY_NORMAL)
	var nts := RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt, n)
	var nr := PackedVector3Array()
	nr.resize(n)
	for i2 in n:
		nr[i2] = _oct(vd, off_n + i2 * nts)
	a[Mesh.ARRAY_NORMAL] = nr
	var ast := RenderingServer.mesh_surface_get_format_attribute_stride(fmt, n)
	if (fmt & Mesh.ARRAY_FORMAT_COLOR) != 0:
		var off_c := RenderingServer.mesh_surface_get_format_offset(fmt, n, Mesh.ARRAY_COLOR)
		var cl := PackedColorArray()
		cl.resize(n)
		for i3 in n:
			var co := off_c + i3 * ast
			cl[i3] = Color(float(ad[co]) / 255.0, float(ad[co + 1]) / 255.0, float(ad[co + 2]) / 255.0, float(ad[co + 3]) / 255.0)
		a[Mesh.ARRAY_COLOR] = cl
	for slot: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var bit := Mesh.ARRAY_FORMAT_TEX_UV if slot == Mesh.ARRAY_TEX_UV else Mesh.ARRAY_FORMAT_TEX_UV2
		if (fmt & bit) == 0:
			continue
		var off_u := RenderingServer.mesh_surface_get_format_offset(fmt, n, slot)
		var uv := PackedVector2Array()
		uv.resize(n)
		for i4 in n:
			var uo := off_u + i4 * ast
			uv[i4] = Vector2(ad.decode_float(uo), ad.decode_float(uo + 4))
		a[slot] = uv
	var ic := int(raw.get("index_count", 0))
	if ic > 0:
		var idd: PackedByteArray = raw["index_data"]
		var wide := idd.size() >= ic * 4
		var ix := PackedInt32Array()
		ix.resize(ic)
		for i5 in ic:
			ix[i5] = idd.decode_u32(i5 * 4) if wide else idd.decode_u16(i5 * 2)
		a[Mesh.ARRAY_INDEX] = ix
	return a


static func part_xf(p: Dictionary) -> Transform3D:
	var pos: Vector2 = p["pos"]
	if p.has("dir"):
		# A town wall's run (SettlementCity): it faces `dir`, any way at all, stretched `sx` along the wall to meet the next.
		var f: Vector2 = p["dir"]
		return Transform3D(Basis(Vector3(f.y, 0.0, -f.x) * float(p.get("sx", 1.0)), Vector3.UP, Vector3(f.x, 0.0, f.y)), Vector3(pos.x, float(p["y"]), pos.y))
	# (A place of interest may turn freely: its part's yaw, docs/cloud/l/POIS.md.)
	var ang := float(p["yaw"]) if p.has("yaw") else float(int(p["rot"])) * PI * 0.5
	return Transform3D(Basis(Vector3.UP, ang), Vector3(pos.x, float(p["y"]), pos.y))


## A settlement building's door ramp (collision only, prefab space): from the sill down to the ground over its steps,
## about 30 degrees, a little wider than the doorway. The builders' door steps rise up to 0.44 m in risers a walker's
## step-up may not take on the trimesh (Fenothas' inn, round three: the walker stood at the foot of its steps), so the
## capsule walks up this instead; the steps stay what is seen. Empty when the door is at the ground.
static func door_ramp(pf: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	var dw := SettlementDoors.doorway_of(pf)
	if dw.is_empty():
		return out
	var at: Vector3 = dw["at"]
	if at.y < 0.12:
		return out
	var n: Vector3 = (dw["n"] as Vector3)
	n.y = 0.0
	n = n.normalized()
	var lat := Vector3(-n.z, 0.0, n.x) * (float(dw["w"]) * 0.5 + 0.15)
	var run := maxf(at.y * 1.8, 0.95)
	var top := Vector3(at.x, at.y, at.z) - n * 0.05
	var foot := Vector3(at.x, -0.02, at.z) + n * run
	var a := top - lat
	var b := top + lat
	var c := foot + lat
	var d := foot - lat
	out.append_array(PackedVector3Array([a, b, c, a, c, d, a, c, b, a, d, c]))     # both windings: either side is solid
	return out


## Builds a site's craft off the tree: its meshes and lights under one node, and one static body with every solid of
## it (buildings, props, hedge and posts). Safe on a worker: it reads only the site, its prefabs and a craft of its
## own. Returns {node, body, tris, ms, merged, draws}; the caller hangs `node` under the block's root and commits `body`
## in a step.
## Once the prefabs' surfaces are read (`site_ready`) and `merge` is on, every part and the hedge go into one mesh per
## material: "SiteMesh" (the voxel material, casting shadows) and "SiteGlow" (the glow material, no shadows), 2 draw
## calls a site whatever its size. Before that (a block wanted before the warm-up and its reads are done) each part is
## its own MeshInstance3D sharing the prefab's mesh, and the hedge one more, as before.
func build(st: Dictionary, visuals: bool, mat: Material, glow_mat: Material, merge := true, ups: Variant = null) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var node := Node3D.new()
	node.name = "Site_%s" % String(st["id"])
	var faces := PackedVector3Array()
	var merged := visuals and merge and drop_meshes and site_ready(st)
	var batch := Kit.Batch.new()
	# A dressed settlement site (cloud F, settlement/dress): its buildings one mesh that casts shadows ("Structures"),
	# its small props join the dress mesh (one draw), and the dress brings its own smoke.
	var dressed := st.has("dress")
	var dbatch := Kit.Batch.new()
	var sbatch := Kit.Batch.new()
	var inst := {}                       # prefab key -> {solid, xfs, tints, wears}: the variants (_instance_layer)
	var pbatch := Kit.Batch.new()        # the variants' panes at a site drawn part by part
	var fbatch := Kit.Batch.new()        # ... and the panes of their coarse forms, whose walls stand a little further out
	var chimneys := PackedVector3Array()
	var places: Array = []                # [prefab key, transform]: collision shared by its repeats
	var stall_craft := Craft.new() if visuals and dressed and (st["parts"] as Array).any(SettlementStall.is_stall) else null
	var wins: Array = []                  # cloud WE: its houses' windows, for the shutters (HamletSky)
	for p: Dictionary in st["parts"]:
		var pf := prefab(p)
		if pf.is_empty():
			continue
		var xf := part_xf(p)
		var cf: PackedVector3Array = pf.get("col", PackedVector3Array())
		if not cf.is_empty():
			if p.has("sx") and not is_equal_approx(float(p["sx"]), 1.0):
				# A run of town wall stretched to meet the next: its own block (a shape may not be stretched), as high as its walk.
				var bf := PackedVector3Array()
				VoxelOverworld._box_faces(bf, Vector3(-4.0, -0.5, -0.9), Vector3(4.0, 5.0, 0.9))
				faces.append_array(xf * bf)
			elif (p.has("variant") or (dressed and String(p["kind"]) == "structure")) and shared_shapes:
				# A repeated house or wall piece: its prefab's shapes, made once, set down where each stands (shape_places).
				places.append([part_key(p), xf])
			else:
				faces.append_array(xf * cf)
		if dressed and String(p["kind"]) == "structure":
			faces.append_array(xf * door_ramp(pf))
		if dressed and SettlementStall.is_stall(p):       # lane N: laid out and lit only while its keeper is behind it
			SettlementStall.stand(node, xf, int(p["seed"]), func(what: String, sd: int) -> Dictionary: return SettlementDress._prefab(self, stall_craft, what, sd), visuals, dbatch, mat, glow_mat, ups)
			continue
		if not visuals or not (pf.has("mesh") or pf.has("surfaces")):
			continue
		# A town's wall pieces (`wall`): their caps look like chimney tops to _chimney_top, and nothing burns under them.
		if dressed and String(p["kind"]) == "structure" and not p.has("wall") and (pf.get("top", Vector3.INF) as Vector3) != Vector3.INF:
			chimneys.append(xf * (pf["top"] as Vector3))
		if p.has("variant") and variants_on():
			# P1 perf: a variant is an instance of its prefab's one mesh (no vertices copied), with the plot's tint and
			# wear; grouped per prefab below.
			var ik := part_key(p)
			if not inst.has(ik):
				inst[ik] = {"solid": _variant_arrays(ik), "coarse": _surfaces(ik + "|coarse") if pf.has("coarse") else [], "xfs": [], "tints": [], "wears": []}
			var lit: Variant = (inst[ik]["solid"] as Array)[1]
			if typeof(lit) != TYPE_NIL:                     # its few lit panes join the site's one glow mesh, not a draw a house
				(sbatch if dressed else batch if merged else pbatch).add_arrays(lit as Array, xf, true)
				if dressed and String(p["kind"]) == "structure":
					HamletSky.set_at(HamletSky.windows_of(ik, [lit]), xf, wins)
			for cf2: Array in inst[ik]["coarse"]:
				if bool(cf2[1]):
					fbatch.add_arrays(cf2[0] as Array, xf, true)
			(inst[ik]["xfs"] as Array).append(xf)
			(inst[ik]["tints"] as Array).append(p.get("tint", Color.WHITE))
			(inst[ik]["wears"] as Array).append(float(p.get("wear", 0.0)))
		elif merged or dressed:
			var into := batch
			if dressed:
				into = sbatch if String(p["kind"]) == "structure" else dbatch
			var own := _surface_arrays(part_key(p))
			for sf: Array in own:
				into.add_arrays(sf[0] as Array, xf, bool(sf[1]))
			if dressed and String(p["kind"]) == "structure":
				HamletSky.set_at(HamletSky.learn(part_key(p), own), xf, wins)
		else:
			var msh := _mesh_of(part_key(p), pf)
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
			ol.add_to_group(VoxelOverworld.WINDOW_LIGHTS)   # first look r10: reaches further at night
			node.add_child(ol)
	# The hedge and the gateway's posts: Belorgard's boundary pieces, standing on the yard's level.
	var craft := Craft.new()
	var draws := 0
	for ik2: String in inst:
		draws += _instance_layer(node, ik2, inst[ik2], mat, glow_mat, ups)
	if not fbatch.is_empty():
		var fmi := MeshInstance3D.new()
		fmi.name = "PanesFar"
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.visibility_range_begin = COARSE_M
		RegionPager.pend_mesh(fmi, RegionPager.batch_surfaces(fbatch, mat, glow_mat), ups)
		draws += 1
		node.add_child(fmi)
	if not pbatch.is_empty():
		var pmi := MeshInstance3D.new()
		pmi.name = "Panes"
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		RegionPager.pend_mesh(pmi, RegionPager.batch_surfaces(pbatch, mat, glow_mat), ups)
		draws += 1
		node.add_child(pmi)
	if dressed and visuals and not sbatch.is_empty():
		var stmi := MeshInstance3D.new()
		stmi.name = "Structures"
		var ssurf := RegionPager.batch_surfaces(sbatch, mat, glow_mat)
		RegionPager.pend_mesh(stmi, ssurf, ups)
		draws += ssurf.size()
		node.add_child(stmi)
	if dressed:
		faces = SettlementDress.build(st, self, node, faces, visuals, mat, glow_mat, craft, dbatch, chimneys, ups)
		if visuals:
			HamletSky.mark(node, wins)
	var hedge := Kit.Batch.new() if not merged else batch
	_boundaries(st, craft, hedge if visuals else null, faces)
	if merged and not batch.is_empty():
		# Its buffers are made now, or (`ups`, RegionPager) in upload steps on the main thread.
		var surfs := RegionPager.batch_surfaces(batch, mat, glow_mat)
		for sf: Array in surfs:
			var glow: bool = sf[2]
			var smi := MeshInstance3D.new()
			smi.name = "SiteGlow" if glow else "SiteMesh"
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if glow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			RegionPager.pend_mesh(smi, [sf], ups)
			node.add_child(smi)
			draws += 1
	elif visuals and not hedge.is_empty():
		var bmi := MeshInstance3D.new()
		bmi.name = "Hedge"
		RegionPager.pend_mesh(bmi, RegionPager.batch_surfaces(hedge, mat, glow_mat), ups)
		draws += RegionPager.batch_surfaces(hedge, mat, glow_mat).size()
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bmi.visibility_range_end = VoxelOverworld.BOUNDARY_RANGE_M
		bmi.visibility_range_end_margin = 10.0
		node.add_child(bmi)
	for ch in node.get_children():
		if ch is MeshInstance3D and is_instance_valid((ch as MeshInstance3D).mesh):
			draws += ((ch as MeshInstance3D).mesh as ArrayMesh).get_surface_count()
	# One body for the whole site, without its shapes: a concave shape's tree is built where the physics server runs
	# (the main thread, whichever thread asks), so RegionPager adds the faces in steps of SHAPE_TRIS triangles.
	var body := StaticBody3D.new()
	body.name = "SiteCollision_%s" % String(st["id"])
	body.collision_layer = 1
	body.collision_mask = 0
	return {"node": node, "body": body, "faces": faces, "places": places, "tris": faces.size() / 3, "ms": (Time.get_ticks_usec() - t0) / 1000.0, "merged": merged, "draws": draws}


## The collision of a prefab many plots repeat: its faces cut into shapes of SHARED_TRIS triangles, each made once (its tree
## is built on the main thread, a step a shape) and then only set down, however many houses use it. A town of ninety houses
## cut into shapes of 128 triangles house by house was minutes of the pager's budget before a wall could be walked up to.
const SHARED_TRIS := 144
var shared_shapes := false               # RegionPager turns it on: it sets the places down; tools and tests read `faces`
var _shapes := {}                        # prefab key -> Array[ConcavePolygonShape3D]


## Main thread: makes the prefab's next shape; true when it has them all.
func grow_shape(key: String) -> bool:
	var have: Array = _shapes.get_or_add(key, [])
	_mutex.lock()
	var cf: PackedVector3Array = (_prefabs.get(key, {}) as Dictionary).get("col", PackedVector3Array())
	_mutex.unlock()
	var from := have.size() * SHARED_TRIS * 3
	if from < cf.size():
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(cf.slice(from, mini(from + SHARED_TRIS * 3, cf.size())))
		have.append(sh)
	return have.size() * SHARED_TRIS * 3 >= cf.size()


## Main thread: sets the prefab's shapes from `from` on down on a site's body where one plot stands, DOWN_A_STEP at a time.
## Returns where to go on, -1 when all are down.
const DOWN_A_STEP := 12

func set_down(body: StaticBody3D, key: String, xf: Transform3D, from := 0) -> int:
	var all: Array = _shapes.get(key, [])
	var o := body.create_shape_owner(body)
	body.shape_owner_set_transform(o, xf)
	var to := mini(from + DOWN_A_STEP, all.size())
	for k in range(from, to):
		body.shape_owner_add_shape(o, all[k])
	return to if to < all.size() else -1


## Main thread: one concave shape of `faces[from .. from + SHAPE_TRIS * 3)` on a site's body (its tree is built here).
static func add_shape(body: StaticBody3D, faces: PackedVector3Array, from: int) -> void:
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces.slice(from, mini(from + SHAPE_TRIS * 3, faces.size())))
	var o := body.create_shape_owner(body)
	body.shape_owner_add_shape(o, sh)


## The hedge (Belorgard's boundary pieces along `hedge`, its 1-in-23 gaps) and the gateway's posts, standing on the
## yard's level: their meshes into `batch` (when not null), their solid boxes into `faces`.
static func _boundaries(st: Dictionary, craft: Craft, batch: Kit.Batch, faces: PackedVector3Array) -> void:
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
		if is_instance_valid(batch):
			batch.add_arrays(pick[0], Transform3D(Basis(Vector3.UP, float(int(pick[1])) * PI * 0.5), Vector3(wx, y, wz)))
		VoxelOverworld._box_faces(faces, Vector3(wx - 0.25, y - 0.25, wz - 0.25), Vector3(wx + 0.25, y + float(pick[2]), wz + 0.25))
	for w2: Vector2 in st["posts"]:
		var c3 := Vector2i(int(floor(w2.x * 2.0)), int(floor(w2.y * 2.0)))
		var wx2 := (float(c3.x) + 0.5) * 0.5
		var wz2 := (float(c3.y) + 0.5) * 0.5
		if is_instance_valid(batch):
			batch.add_arrays(craft.boundary_piece("rail_post" if RegionSwitch.rails() else "fence_post", 0), Transform3D(Basis.IDENTITY, Vector3(wx2, y, wz2)))
		VoxelOverworld._box_faces(faces, Vector3(wx2 - 0.25, y - 0.25, wz2 - 0.25), Vector3(wx2 + 0.25, y + 0.9, wz2 + 0.25))


# ------------------------------------------------------------------ the far stand-in (on a page's far worker job)

## The far stand-ins of `sts` (one page's sites) as one set of mesh arrays: each site a coloured height field in
## FAR_GRID cells of everything it stands up (its parts' own faces and its hedge, read from their meshes: the top
## of each cell and its colour, the colour of the walls in it), its yard at the yard's level in the YARD ground's
## colour where people tread and in the far country's own colour there (`turf_of`) elsewhere, with a bank down to FAR_BASE. Any kind of site: it reads only the contract's parts, hedge,
## posts, pos, half and y. UV.x carries `bidx[i]`, site i's slot among its page's sites (0..127), for far_site.gdshader
## to fold the site away while it is live. Needs `site_ready` for every site; deterministic.
func far_arrays(sts: Array, bidx: PackedInt32Array) -> Array:
	var fars: Array = []
	for st: Dictionary in sts:
		var f := FarSite.new(st)
		for key: String in f.todo.duplicate():
			far_add(f, key)
		fars.append(far_end(f))
	return far_page(fars, bidx)


## The far country's own turf where a site stands: (site) -> Color (RegionPager sets it; pure, asked from workers). Without it
## the whole yard is bare earth.
var turf_of := Callable()

func _turf(st: Dictionary) -> Color:
	return turf_of.call(st) if turf_of.is_valid() else Color(FAR_YARD).srgb_to_linear()


## One site's silhouette at work: its columns so far, and the prefab keys still to be added, each once, in any number of
## steps. A site is made kind by kind so that no more than a few of its houses are ever held together for it.
class FarSite:
	var st: Dictionary
	var parts := {}                        # prefab key -> the parts that use it, by their place in the plan
	var todo: Array[String] = []
	var cells := {}                        # Vector2i -> index into the columns below
	var top := PackedFloat32Array()
	var tc := PackedColorArray()           # sum of the top faces' colours at the top (a = count)
	var sc := PackedColorArray()           # sum of the side faces' colours (a = count)
	var tops := {}                         # a part's place in the plan -> where its chimney smokes
	var kinds := {}                        # prefab key -> its light facts (RegionSites.light_of)

	func _init(site: Dictionary) -> void:
		st = site
		var ps: Array = site["parts"]
		for k in ps.size():
			var key := RegionSites.part_key(ps[k])
			if not parts.has(key):
				parts[key] = []
				todo.append(key)
			(parts[key] as Array).append(k)


## Adds every part of `f` that stands for the prefab `key` (a worker; the prefab grown and read).
func far_add(f: FarSite, key: String) -> void:
	for k: int in f.parts[key]:
		var p: Dictionary = f.st["parts"][k]
		var xf := part_xf(p)
		var pf := prefab(p)
		f.kinds[key] = light_of(pf)
		if String(p["kind"]) == "structure" and not p.has("wall") and (pf.get("top", Vector3.INF) as Vector3).is_finite():
			f.tops[k] = xf * (pf["top"] as Vector3)
		for sf: Array in _surfaces(key):
			if bool(sf[1]):
				continue
			if sf[0] is Dictionary:
				_rasterise_raw((sf[0] as Dictionary)["raw"], xf, f.cells, f.top, f.tc, f.sc)
			else:
				_rasterise(sf[0] as Array, xf, f.cells, f.top, f.tc, f.sc)
	f.todo.erase(key)


## The finished silhouette of a site: {arrays, tops, kinds}, its hedge and yard added.
func far_end(f: FarSite) -> Dictionary:
	var st := f.st
	var hb := Kit.Batch.new()
	_boundaries(st, Craft.new(), hb, PackedVector3Array())
	var ha: Array = []
	ha.resize(Mesh.ARRAY_MAX)
	ha[Mesh.ARRAY_VERTEX] = hb.v
	ha[Mesh.ARRAY_NORMAL] = hb.n
	ha[Mesh.ARRAY_COLOR] = hb.c
	_rasterise(ha, Transform3D.IDENTITY, f.cells, f.top, f.tc, f.sc)
	# The yard: its own level and colour wherever nothing stands taller.
	var y := float(st["y"])
	var c: Vector2 = st["pos"]
	var h: Vector2 = st["half"]
	var yard := Color(FAR_YARD).srgb_to_linear()
	var grass := _turf(st)
	# How far the yard's cells lie from what stands, in cells: bare earth near it, with a ragged edge.
	var trod := {}
	var ring: Array[Vector2i] = []
	for key: Vector2i in f.cells:
		if f.top[f.cells[key]] > y + 0.5:
			trod[key] = 0
			ring.append(key)
	for step in range(1, FAR_TROD + 1):
		var next: Array[Vector2i] = []
		for key: Vector2i in ring:
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not trod.has(key + o):
					trod[key + o] = step
					next.append(key + o)
		ring = next
	for j in range(int(floor((c.y - h.y) / FAR_GRID)), int(ceil((c.y + h.y) / FAR_GRID))):
		for i in range(int(floor((c.x - h.x) / FAR_GRID)), int(ceil((c.x + h.x) / FAR_GRID))):
			var key := Vector2i(i, j)
			var k: int = f.cells.get(key, -1)
			var bare := int(trod.get(key, 99)) <= FAR_TROD - int(VoxelVolume.hash3(i >> 1, j >> 1, 41) * 3.99)
			var gc := yard if bare else grass
			if k < 0:
				k = f.top.size()
				f.cells[key] = k
				f.top.append(y - FAR_YARD_SINK)
				f.tc.append(Color(gc.r, gc.g, gc.b, 1.0))
				f.sc.append(Color(0, 0, 0, 0))
			elif f.top[k] <= y + 0.05:
				f.top[k] = y - FAR_YARD_SINK
				f.tc[k] = Color(gc.r, gc.g, gc.b, 1.0)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	_far_mesh(f.cells, f.top, f.tc, f.sc, y, y - FAR_BASE, 0.0, v, nr, cl, uv, ix)
	_far_bank(((c - h) / FAR_GRID).floor() * FAR_GRID, ((c + h) / FAR_GRID).ceil() * FAR_GRID, y - FAR_YARD_SINK, y - FAR_BASE, _q(grass), 0.0, v, nr, cl, uv, ix)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_COLOR] = cl
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	var ks := f.tops.keys()
	ks.sort()
	return {"arrays": a, "tops": ks.map(func(k2: int) -> Vector3: return f.tops[k2]), "kinds": f.kinds}


## The silhouettes of one page's sites as one mesh, each with its slot in UV.x.
static func far_page(fars: Array, bidx: PackedInt32Array) -> Array:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in fars.size():
		var a: Array = (fars[k] as Dictionary)["arrays"]
		var at := v.size()
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ax: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		v.append_array(av)
		nr.append_array(a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		cl.append_array(a[Mesh.ARRAY_COLOR] as PackedColorArray)
		var tag := PackedVector2Array()
		tag.resize(av.size())
		tag.fill(Vector2(float(bidx[k]), 0.0))
		uv.append_array(tag)
		for i in ax.size():
			ax[i] += at
		ix.append_array(ax)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	arrays[Mesh.ARRAY_COLOR] = cl
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	return arrays


## A silhouette's name on disk: everything of the site it is made from. (The builders' and this script's own sources are in
## the cache's hash, as for a house.)
static func far_key(st: Dictionary, grass: Color) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes([st["parts"], st["hedge"], st["posts"], st["pos"], st["half"], st["y"], st["seed"], _q(grass)]))
	return "far|" + h.finish().hex_encode()


func _disk_job() -> CraftJob:
	_mutex.lock()
	var src := _src_hash
	_mutex.unlock()
	if src == "-":
		src = CraftJob._sources_hash()
		_mutex.lock()
		_src_hash = src
		_mutex.unlock()
	var job := CraftJob.new()
	job._src_hash = src
	return job


## Low-priority worker: the site's silhouette from disk ({} when it has none), and the kinds of it that are not on disk
## (`missing`, prefab keys). The kinds' light facts are known from then on, grown or not.
func far_find(st: Dictionary) -> Dictionary:
	var job := _disk_job()
	var missing: Array[String] = []
	var seen := {}
	for p: Dictionary in st["parts"]:
		var key := part_key(p)
		if not seen.has(key):
			seen[key] = true
			if not job.pf_known(_disk_key(p)):
				missing.append(key)
	var got := job._pf_lookup(far_key(st, _turf(st)))
	if got.is_empty() or (got["surfaces"] as Array).size() != 1:
		return {"missing": missing}
	var kinds: Dictionary = got["kinds"]
	_mutex.lock()
	for key2: String in kinds:
		if not _prefabs.has(key2):
			_prefabs[key2] = _dropped(kinds[key2])
	_mutex.unlock()
	return {"arrays": got["surfaces"][0][0], "tops": got["tops"], "kinds": kinds, "missing": missing}


func far_store(st: Dictionary, far: Dictionary) -> void:
	_disk_job().pf_store(far_key(st, _turf(st)), {"tops": far["tops"], "kinds": far["kinds"]}, [[far["arrays"], false]], [])


## What stays known of a prefab without its meshes and faces: its door, chimney, lamps, hooks and size.
static func light_of(pf: Dictionary) -> Dictionary:
	var out := {}
	for k: String in pf:
		if k not in CraftJob.PF_META_SKIP and k != "dropped" and CraftJob._pf_supported(pf[k]):
			out[k] = pf[k]
	return out


static func _dropped(light: Dictionary) -> Dictionary:
	var out := light.duplicate()
	out["dropped"] = true
	return out


## Main thread: a prefab let go, all but its light facts (SettlementDoors and the crowd ask for its door whenever they
## like). The next prefab() for it reads it from disk. What stands in the world keeps its own meshes and shapes.
func forget(key: String) -> void:
	_mutex.lock()
	_forget(key)
	_mutex.unlock()


func _forget(key: String) -> void:
	if _prefabs.has(key):
		_prefabs[key] = _dropped(light_of(_prefabs[key]))
	for d: Dictionary in [_surfs, _zipped, _used]:
		d.erase(key)
		d.erase(key + "|coarse")
	for d2: Dictionary in [_ready, _shapes, _stored]:
		d2.erase(key)


## True when the prefab is on disk, so that it can be let go.
func stored(key: String) -> bool:
	_mutex.lock()
	var yes := _stored.has(key) or bool((_prefabs.get(key, {}) as Dictionary).get("pf_cached", false))
	_mutex.unlock()
	return yes


## The prefabs held whole (not counting those of which only the light facts are left).
func held() -> int:
	_mutex.lock()
	var n := 0
	for pf: Dictionary in _prefabs.values():
		n += 0 if bool(pf.get("dropped", false)) else 1
	_mutex.unlock()
	return n


func idle_ms(key: String) -> int:
	_mutex.lock()
	var at := maxi(int(_used.get(key, 0)), int(_used.get(key + "|coarse", 0)))
	_mutex.unlock()
	return Time.get_ticks_msec() - at


## Every quad (four vertices, as the voxel meshers write them) of `a` placed by `xf` into the cells it covers: an
## upward face raises its cells' top (its colour counts at the top), a side face adds its colour to the cells behind it.
static func _rasterise(a: Array, xf: Transform3D, cells: Dictionary, top: PackedFloat32Array, tc: PackedColorArray, sc: PackedColorArray) -> void:
	var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if av == null or av.is_empty():
		return
	var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ac: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var wv := xf * av
	var inv := 1.0 / FAR_GRID
	for q in range(0, wv.size() - 3, 4):
		var n := xf.basis * an[q]
		if n.y < -0.5:
			continue
		# Sums of whole 1024ths, and heights on a grid of 1/64 m: the same whatever order the houses come in.
		var col := (ac[q] + ac[q + 1] + ac[q + 2] + ac[q + 3]) * 0.25
		col = Color(roundf(col.r * 1024.0) / 1024.0, roundf(col.g * 1024.0) / 1024.0, roundf(col.b * 1024.0) / 1024.0)
		var lo := wv[q]
		var hi := wv[q]
		for k in range(1, 4):
			lo = lo.min(wv[q + k])
			hi = hi.max(wv[q + k])
		var up := n.y > 0.5
		hi.y = roundf(hi.y * 64.0) / 64.0
		if not up:                         # a side face: the cells just behind it
			lo -= Vector3(n.x, 0.0, n.z) * 0.125
			hi -= Vector3(n.x, 0.0, n.z) * 0.125
		var i0 := int(floor(lo.x * inv + 0.01))
		var i1 := int(ceil(hi.x * inv - 0.01)) - 1
		var j0 := int(floor(lo.z * inv + 0.01))
		var j1 := int(ceil(hi.z * inv - 0.01)) - 1
		if i1 < i0:
			i0 = int(floor(lo.x * inv))
			i1 = i0
		if j1 < j0:
			j0 = int(floor(lo.z * inv))
			j1 = j0
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var key := Vector2i(i, j)
				var k: int = cells.get(key, -1)
				if k < 0:
					k = top.size()
					cells[key] = k
					top.append(-INF)
					tc.append(Color(0, 0, 0, 0))
					sc.append(Color(0, 0, 0, 0))
				if up:
					if hi.y > top[k] + 0.01:
						top[k] = hi.y
						tc[k] = Color(col.r, col.g, col.b, 1.0)
					elif hi.y > top[k] - 0.01:
						tc[k] += Color(col.r, col.g, col.b, 1.0)
				else:
					sc[k] += Color(col.r, col.g, col.b, 1.0)


## _rasterise from a surface's raw buffers (RenderingServer.mesh_get_surface): positions, the normal of each quad's
## first vertex (octahedral, 16 bits a component) and its corners' colours (RGBA8), at the offsets the renderer reports.
static func _rasterise_raw(raw: Dictionary, xf: Transform3D, cells: Dictionary, top: PackedFloat32Array, tc: PackedColorArray, sc: PackedColorArray) -> void:
	var n := int(raw["vertex_count"])
	var fmt := int(raw["format"])
	var vd: PackedByteArray = raw["vertex_data"]
	var ad: PackedByteArray = raw.get("attribute_data", PackedByteArray())
	var off_n := RenderingServer.mesh_surface_get_format_offset(fmt, n, Mesh.ARRAY_NORMAL)
	var nts := RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt, n)
	var vs := RenderingServer.mesh_surface_get_format_vertex_stride(fmt, n)
	var off_c := RenderingServer.mesh_surface_get_format_offset(fmt, n, Mesh.ARRAY_COLOR)
	var ast := RenderingServer.mesh_surface_get_format_attribute_stride(fmt, n)
	if vs != 12 or n < 4 or ad.is_empty():
		return                             # not the voxel meshers' layout: nothing to read
	var pos := vd.slice(0, n * 12).to_float32_array()
	var v := PackedVector3Array()
	v.resize(n)
	var nr := PackedVector3Array()
	nr.resize(n)
	var cl := PackedColorArray()
	cl.resize(n)
	for q in range(0, n - 3, 4):
		for k in 4:
			var i := (q + k) * 3
			v[q + k] = Vector3(pos[i], pos[i + 1], pos[i + 2])
		var o := off_n + q * nts
		var ox := float(vd.decode_u16(o)) / 65535.0 * 2.0 - 1.0
		var oy := float(vd.decode_u16(o + 2)) / 65535.0 * 2.0 - 1.0
		var nv := Vector3(ox, oy, 1.0 - absf(ox) - absf(oy))
		if nv.z < 0.0:
			nv = Vector3((1.0 - absf(oy)) * signf(ox), (1.0 - absf(ox)) * signf(oy), nv.z)
		nr[q] = nv.normalized()
		for k2 in 4:                       # each corner's own: a quad is shaded from corner to corner
			var co := off_c + (q + k2) * ast
			cl[q + k2] = Color(float(ad[co]) / 255.0, float(ad[co + 1]) / 255.0, float(ad[co + 2]) / 255.0, 1.0)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_COLOR] = cl
	_rasterise(a, xf, cells, top, tc, sc)


static func _q(c: Color) -> Color:
	return Color(snappedf(c.r, 1.0 / 128.0), snappedf(c.g, 1.0 / 128.0), snappedf(c.b, 1.0 / 128.0), 1.0)


## A site's cells as a mesh: the tops (runs of equal height and colour along x as one quad), roofs as slopes, and a side
## wherever a cell stands above its neighbour (or above `base` at the edge), in the colour of the walls in that cell.
static func _far_mesh(cells: Dictionary, top: PackedFloat32Array, tc: PackedColorArray, sc: PackedColorArray, yard: float, base: float, tag: float,
		v: PackedVector3Array, nr: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, ix: PackedInt32Array) -> void:
	if cells.is_empty():
		return
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-(1 << 30), -(1 << 30))
	for key: Vector2i in cells:
		lo = lo.min(key)
		hi = hi.max(key)
	var g := FAR_GRID
	var t := Vector2(tag, 0.0)
	var tops := {}                         # Vector2i -> [top, colour, side colour, corner heights] of the cells that stand (have a top)
	for key: Vector2i in cells:
		var k: int = cells[key]
		if top[k] == -INF:
			continue                       # side faces only (an overhang's wall): nothing to stand on
		var cc := tc[k]
		var top_c := _q(Color(cc.r / cc.a, cc.g / cc.a, cc.b / cc.a))
		var ss := sc[k]
		var side_c := _q(Color(ss.r / ss.a, ss.g / ss.a, ss.b / ss.a)) if ss.a > 0.0 else _q(top_c * 0.85)
		tops[key] = [top[k], top_c, side_c, Vector4.ZERO]
	# A roof is a slope, not a stair: a corner stands at the mean of the cells round it that belong to the same slope.
	for key: Vector2i in tops:
		var own := float(tops[key][0])
		var q := Vector4(own, own, own, own)      # at (0, 0), (1, 0), (1, 1), (0, 1)
		if own > yard + 0.5:
			for m in 4:
				var o: Vector2i = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(0, 0), Vector2i(-1, 0)][m]
				var sum := 0.0
				var cnt := 0
				for w: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var t2: Variant = tops.get(key + o + w)
					if t2 is Array and float(t2[0]) > yard + 0.5 and absf(float(t2[0]) - own) <= FAR_PITCH:
						sum += float(t2[0])
						cnt += 1
				q[m] = sum / float(maxi(cnt, 1))
		tops[key][3] = q
	for j in range(lo.y, hi.y + 1):
		var i := lo.x
		while i <= hi.x:
			var key := Vector2i(i, j)
			if not tops.has(key):
				i += 1
				continue
			var rec: Array = tops[key]
			var q: Vector4 = rec[3]
			var run := 1
			if q.x == q.y and q.z == q.w:
				while tops.has(Vector2i(i + run, j)) and (tops[Vector2i(i + run, j)][3] as Vector4) == q and (tops[Vector2i(i + run, j)][1] as Color) == (rec[1] as Color):
					run += 1
			var x0 := float(i) * g
			var x1 := float(i + run) * g
			var z0 := float(j) * g
			var z1 := z0 + g
			var up := Vector3((q.x + q.w - q.y - q.z) * 0.5 / (g * float(run)), 1.0, (q.x + q.y - q.z - q.w) * 0.5 / g).normalized()
			_far_side(v, nr, cl, uv, ix, [Vector3(x0, q.x, z0), Vector3(x1, q.y, z0), Vector3(x1, q.z, z1), Vector3(x0, q.w, z1)], up, rec[1], t)
			i += run
	var order := tops.keys()
	order.sort()                           # by place: the mesh is the same whatever order the houses came in
	for key: Vector2i in order:
		var rec: Array = tops[key]
		var q: Vector4 = rec[3]
		var stands := float(rec[0]) > yard + 0.5
		var x0 := float(key.x) * g
		var x1 := x0 + g
		var z0 := float(key.y) * g
		var z1 := z0 + g
		for s4 in 4:
			var nk: Vector2i = key + ([Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)][s4] as Vector2i)
			var nb: Variant = tops.get(nk)
			if not nb is Array and not stands:
				continue                   # the yard's edge goes down as a bank (_far_bank)
			var n4: Vector4 = nb[3] if nb is Array else Vector4(base, base, base, base)
			var a := Vector3.ZERO
			var b := Vector3.ZERO
			var ya := 0.0
			var yb := 0.0
			var sn := Vector3.ZERO
			match s4:
				0:
					a = Vector3(x0, q.x, z0)
					b = Vector3(x0, q.w, z1)
					ya = n4.y
					yb = n4.z
					sn = Vector3.LEFT
				1:
					a = Vector3(x1, q.z, z1)
					b = Vector3(x1, q.y, z0)
					ya = n4.w
					yb = n4.x
					sn = Vector3.RIGHT
				2:
					a = Vector3(x1, q.y, z0)
					b = Vector3(x0, q.x, z0)
					ya = n4.z
					yb = n4.w
					sn = Vector3.FORWARD
				3:
					a = Vector3(x0, q.w, z1)
					b = Vector3(x1, q.z, z1)
					ya = n4.x
					yb = n4.y
					sn = Vector3.BACK
			if a.y - ya < 0.02 and b.y - yb < 0.02:
				continue
			_far_side(v, nr, cl, uv, ix, [a, b, Vector3(b.x, minf(yb, b.y), b.z), Vector3(a.x, minf(ya, a.y), a.z)], sn, rec[2], t)


static func _far_side(v: PackedVector3Array, nr: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, ix: PackedInt32Array, q: Array, n: Vector3, c: Color, t: Vector2) -> void:
	var b := v.size()
	v.append_array(PackedVector3Array(q))
	nr.append_array(PackedVector3Array([n, n, n, n]))
	cl.append_array(PackedColorArray([c, c, c, c]))
	uv.append_array(PackedVector2Array([t, t, t, t]))
	ix.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))


## The yard's edge: a grassy bank from its rim down under the far ground, so a hamlet lies in its meadow and not on a slab.
static func _far_bank(lo: Vector2, hi: Vector2, y: float, base: float, c: Color, tag: float, v: PackedVector3Array, nr: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, ix: PackedInt32Array) -> void:
	var rim: Array[Vector2] = [Vector2(lo.x, lo.y), Vector2(hi.x, lo.y), Vector2(hi.x, hi.y), Vector2(lo.x, hi.y)]
	var out: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var m := posmod(k + 1, 4)
		var a := rim[k]
		var b := rim[m]
		var a2 := a + out[k] * FAR_BANK
		var b2 := b + out[m] * FAR_BANK
		var side := (out[k] + out[m]) * 0.5
		_far_side(v, nr, cl, uv, ix, [Vector3(a.x, y, a.y), Vector3(a2.x, base, a2.y), Vector3(b2.x, base, b2.y), Vector3(b.x, y, b.y)],
			Vector3(side.x * 0.3, 1.0, side.y * 0.3).normalized(), c, Vector2(tag, 0.0))
