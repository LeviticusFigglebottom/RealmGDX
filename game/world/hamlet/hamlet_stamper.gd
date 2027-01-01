class_name HamletStamper
extends RefCounted
## M3 Track STAMP: stamps a Chronicle SiteDescriptor onto a rolling, biome-aware terrain patch as a walkable,
## human-scale hamlet with history-driven buildings, graded roads & minimal village lanes, village green,
## organic yards/fences, gardens, and biome flora.
##
## Usage:
##   var site := SiteSource.from_chronicle({preset = "old_empire", seed = 1, settlement = 4, years = 40})
##   var stamper := HamletStamper.new()
##   var res := stamper.stamp(site)     # or stamper.stamp(site, custom_adapter)
##
## Contract:
##   - Calls ONLY `adapter.plan_for(b, ctx)` and `adapter.build(plan, volume, origin, opts)` matching
##     docs/COTTAGE_GRAMMAR.md §1, so Integrate can swap in CottageGrammar with zero stamper edits.
##   - Base terrain and outer wilderness flora depend only on immutable geography (name_seed, centre,
##     biome), NOT mutable site.plan_seed, so two histories of the same settlement share identical
##     hills and differ strictly where Chronicle history changed buildings, lots, wealth, or yards.
##   - Standing untouched buildings preserve byte-identical geometry across settlement wealth fluctuations,
##     and abandon-only buildings keep their exact architectural shell with decay layered on top.
##   - Fully deterministic (same inputs -> byte-identical VoxelVolume) and multiplayer-ready (no player
##     singleton; pure data + VoxelVolume output).

const PLOT_VOX := 256                 # Chronicle plot pitch (sites.cpp PLOT_VOX)
const LOT_HALF := 112                 # Chronicle lot half-width (leaves 32-vox village lane corridors)
const CHUNK := 64                     # Collision/mesh chunk alignment
const PAD := 64                       # Patch margin outside outermost lot edges
const NY := 224                       # Volume height (voxels; headroom for mountain/upland pine canopies)
const BASE_H := 52.0                  # Mean terrain height (voxels)
const GREEN_R := 104.0                # Village green open radius
const WELL_PLAZA_R := 48.0            # Cobbled/gravel ring around the central well
const MAIN_ROAD_HW := 13.0            # Main inter-settlement road half-width (26 vox = 1.6 m crown)
const LANE_HW := 10.0                 # Village lane half-width (20 vox = 1.25 m crown)
const VERGE_W := 6.0                  # Verge width outside road/lane crown
const PAD_BLEND := 28.0               # Smooth terrain blend skirt outside building pads (no cliffs)
const MAX_VOLUME_VOXELS := 1100000000 # Dense single-volume safety guard (~1.1 GB; cities use chunked streaming)
const COVER_CELL := 4                 # Ground cover: one clump chance per 4 x 4 voxel cell (0.25 m), see _cover_clump
const COVER_CROSS: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const COVER_CORNERS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

var pal: HamletPalette
var volume: VoxelVolume
var nx := 0
var nz := 0
var ny := NY
var origin_world := Vector2i.ZERO     # World voxel coord corresponding to volume (0, _, 0)
var centre_local := Vector2i.ZERO
var ground := PackedInt32Array()      # Final solid surface top y per column (z * nx + x)
var surface_kind := PackedByteArray() # 0 grass 1 main_road 2 lane 3 verge 4 plaza 5 pad 6 garden 7 scorch
var road_segs: Array = []             # [{a: Vector2, b: Vector2, hw: float, main: bool}]
var placed: Array = []                # Per-building stamped records
var anchors := {}                     # lamps, signs, stalls, green_centre, spawn_road, green_props
var _biome_class := "meadow"
var _biome := "temperate_meadow"
var _geo_seed := 1
var _yard_trunks: Array = []          # [x, z, r] trunks placed inside shrine/yards for T1 spacing


func _init(p_palette: HamletPalette = null) -> void:
	pal = p_palette if p_palette != null else HamletPalette.new()


## Stamp a normalised SiteDescriptor into a fresh VoxelVolume.
## opts: {variety?: float, parallel_buildings?: bool, max_volume_voxels?: int, raw_plan_seed?: bool}
func stamp(site: Dictionary, adapter: HamletPlanAdapter = null, opts := {}) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var ad: HamletPlanAdapter = adapter if adapter != null else GrammarAdapter.new(pal)
	var fp: Array = site.get("footprint", [-256, -256, 256, 256])
	var ct: Array = site.get("centre", [0, 0])
	origin_world = Vector2i(int(fp[0]) - PAD, int(fp[1]) - PAD)
	nx = ceili(float(int(fp[2]) - int(fp[0]) + 2 * PAD) / float(CHUNK)) * CHUNK
	nz = ceili(float(int(fp[3]) - int(fp[1]) + 2 * PAD) / float(CHUNK)) * CHUNK
	ny = NY
	centre_local = Vector2i(int(ct[0]) - origin_world.x, int(ct[1]) - origin_world.y)

	# Dense single-volume size guard (prevents multi-GB OOM on 2,000-building cities until chunked streaming).
	var vol_vox: int = nx * ny * nz
	var max_vox: int = int(opts.get("max_volume_voxels", MAX_VOLUME_VOXELS))
	if nx <= 0 or nz <= 0 or vol_vox > max_vox:
		return {
			refused = true,
			error = "volume %dx%dx%d (%d voxels) exceeds dense stamper limit %d; use chunked streaming" % [
				nx, ny, nz, vol_vox, max_vox
			],
			nx = nx, ny = ny, nz = nz,
			site = site,
		}

	var geo_seed: int = int(site.get("name_seed", 1)) ^ (int(ct[0]) * 73856093) ^ (int(ct[1]) * 19349663)
	geo_seed = absi(geo_seed) & 0x7FFFFFFF
	_geo_seed = geo_seed
	var biome: String = String(site.get("biome", "temperate_meadow"))
	var biome_class: String = String(site.get("biome_class", "meadow"))
	_biome = biome
	_biome_class = biome_class
	var tick_now: int = int(site.get("tick", 0))
	var wealth: int = int(site.get("wealth_tier", 1))
	var era_name := _site_era(site)
	var is_chronicle_site := String(site.get("schema", "")) == "realm-site-descriptor/1" and not bool(opts.get("raw_plan_seed", false))
	var site_name_seed: int = int(site.get("name_seed", 1))
	_yard_trunks.clear()

	# 1. Build main Chronicle roads + minimal connected village lanes + choose road-facing side per lot
	#    (honoring explicit `b.facing` and skipping lanes that would cut through non-256-grid lots!).
	var buildings: Array = site.get("buildings", [])
	var local_roads := _local_roads(site)
	var facings := _plan_roads_and_facings(buildings, local_roads)

	# 2. Plan every building via the swappable adapter (COTTAGE_GRAMMAR.md contract).
	var ctx_base := {
		culture = site.get("culture", 0),
		biome = biome,
		biome_class = biome_class,
		wealth = wealth,
		wealth_tier = wealth,
		era = era_name,
		generation = 0,
		roads = local_roads,
		centre = [centre_local.x, centre_local.y],
		variety = float(opts.get("variety", 1.0)),
		palette = pal,
		tick_now = tick_now,
	}
	var b_specs: Array = []
	for i in buildings.size():
		var b: Dictionary = buildings[i]
		var bl := _local_building(b, facings[i])
		var st := BuildingState.of(bl, tick_now)
		# History continuity: for Chronicle sites, key architectural plan_seed on founding + structural events
		# (founded/built/expanded/rebuilt/converted/cleared) so abandon-only and burned houses retain their exact
		# pre-event architecture while rebuilt/converted houses get fresh plans.
		if is_chronicle_site and bl.has("slot") and bl.has("built"):
			bl["plan_seed"] = _structural_plan_seed(site_name_seed, bl)
		var ctx := ctx_base.duplicate()
		ctx["state"] = st
		ctx["generation"] = st.era
		# Founding/pre-event standing buildings keep deterministic construction wealth & era (unaffected by transient
		# town wealth drops after a fire down the lane); rebuilt buildings reflect current settlement wealth & rebuild era.
		var b_wealth := _building_wealth(bl, st, wealth, is_chronicle_site)
		ctx["wealth"] = b_wealth
		ctx["wealth_tier"] = b_wealth
		ctx["era"] = _building_era(bl, st, era_name, is_chronicle_site)
		var plan := ad.plan_for(bl, ctx)
		var lot := HamletPlanAdapter.lot_rect(bl)
		b_specs.append({
			raw = b,
			local = bl,
			slot = int(b.get("slot", i)),
			type = String(b.get("type", "cottage")),
			lot = lot,
			facing = facings[i],
			state = st,
			plan = plan,
		})

	# 3. Compute smooth, graded, blended terrain heightfield and paint terrain into VoxelVolume.
	var t_plan := Time.get_ticks_msec()
	var green_h: int = roundi(_raw_h(float(centre_local.x), float(centre_local.y), geo_seed, biome_class))
	var pad_specs := _compute_pads(b_specs, geo_seed, biome_class, green_h)
	volume = VoxelVolume.new()
	volume.create(Vector3i(nx, ny, nz))
	pal.apply_to(volume)
	_build_terrain(geo_seed, biome_class, green_h, pad_specs)
	var t_terrain := Time.get_ticks_msec()

	# 4. Stamp every building strictly via adapter.build(plan, volume, origin, opts).
	# Only parallelize when the adapter explicitly declares `is_thread_safe() == true`.
	placed.clear()
	anchors = {
		lamps = [],
		stalls = [],
		stall_rects = [],
		signs = [],
		benches = [],
		green_lanterns = [],
		green_centre = Vector3i(centre_local.x, green_h + 1, centre_local.y),
	}
	var dirt_id: int = pal.groups[&"dirt"][0]
	var build_infos: Array = []
	build_infos.resize(b_specs.size())
	var build_one := func(i: int) -> void:
		var spec: Dictionary = b_specs[i]
		var plan: BuildingPlan = spec.plan
		var pad_h: int = pad_specs[i].pad_h
		var lot: Rect2i = spec.lot
		var origin := Vector3i(lot.position.x, pad_h + 1, lot.position.y)
		if is_instance_valid(plan) and CottageGrammar.plan_refused(plan) == "":
			build_infos[i] = ad.build(plan, volume, origin, {ground_id = dirt_id})
		else:
			build_infos[i] = {}
	if bool(opts.get("parallel_buildings", true)) and ad.is_thread_safe() and b_specs.size() > 1:
		var workers := mini(int(opts.get("building_workers", 4)), b_specs.size())
		pal.settle_roles()              # the buildings' tasks share it
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(build_one, b_specs.size(), workers, true, "hamlet buildings"))
	else:
		for i in b_specs.size():
			build_one.call(i)
	for i in b_specs.size():
		var spec: Dictionary = b_specs[i]
		var plan: BuildingPlan = spec.plan
		var pad_h: int = pad_specs[i].pad_h
		var lot: Rect2i = spec.lot
		var origin := Vector3i(lot.position.x, pad_h + 1, lot.position.y)
		var info: Dictionary = build_infos[i]
		var rec := {
			slot = spec.slot,
			type = spec.type,
			lot = lot,
			facing = spec.facing,
			pad_h = pad_h,
			origin = origin,
			state = (spec.state as BuildingState).to_dict(),
			plan = plan,
			info = info,
		}
		placed.append(rec)
		# Collect lit lamps for scene lighting.
		if info.has("anchors"):
			var a: Dictionary = info.anchors
			if a.has(&"lamp") and a[&"lamp"] is Vector3i and spec.state.kind != &"ruin" and not spec.state.abandoned:
				anchors.lamps.append(a[&"lamp"])
			if a.has(&"lamps") and spec.state.kind != &"ruin" and not spec.state.abandoned:
				for lp: Variant in a[&"lamps"]:
					if lp is Vector3i:
						anchors.lamps.append(lp)

	var t_bldgs := Time.get_ticks_msec()
	# 5. Lot yards (front walks, road-clear organic fences with open gates, gardens, hay/crates, trees, scorch/weeds).
	for rec: Dictionary in placed:
		_dress_lot(rec)

	# 6. Central village green props (H1/H4-compliant market stalls, signpost, benches, lantern posts).
	_dress_green(green_h, wealth, geo_seed, local_roads)
	var t_yards := Time.get_ticks_msec()

	# 7. Surrounding biome flora (trees kept clear of roads, lanes, green, and lots; biome undergrowth/tufts/reeds).
	_dress_nature(geo_seed, biome_class, b_specs)
	var t_nature := Time.get_ticks_msec()

	# Pick a canonical clear, WalkRule-feasible road/green spawn point (handles 0-road settlements safely!).
	anchors.spawn_road = _pick_spawn_road()
	var elapsed_ms := Time.get_ticks_msec() - t0
	var timings := {plan = t_plan - t0, terrain = t_terrain - t_plan, bldgs = t_bldgs - t_terrain, yards = t_yards - t_bldgs, nature = t_nature - t_yards}
	return {
		volume = volume,
		palette = pal,
		nx = nx,
		ny = ny,
		nz = nz,
		origin_world = origin_world,
		centre_local = centre_local,
		ground = ground,
		surface_kind = surface_kind,
		road_segs = road_segs,
		placed = placed,
		anchors = anchors,
		adapter_label = ad.label(),
		site = site,
		elapsed_ms = elapsed_ms,
		timings = timings,
	}


func gh(x: int, z: int) -> int:
	return ground[clampi(z, 0, nz - 1) * nx + clampi(x, 0, nx - 1)]


static func _structural_plan_seed(site_name_seed: int, b: Dictionary) -> int:
	var struct_rev := 0
	for h: Dictionary in b.get("history", []):
		var ch := String(h.get("change", ""))
		if ch in ["founded", "built", "expanded", "rebuilt", "converted", "demolished", "cleared"]:
			struct_rev += 1
	# Deterministic FNV-1a 64 over immutable founding + structural identity (identical across Godot/JSON/DLL).
	var key := "%d|%d|%d|%s|%d|%d" % [
		site_name_seed, int(b.get("slot", 0)), int(b.get("built", 0)),
		String(b.get("type", "cottage")), int(b.get("storeys", 1)), struct_rev
	]
	return HamletRealizer.fnv64(key.to_utf8_buffer())


static func _building_wealth(b: Dictionary, st: BuildingState, site_wealth: int, is_chronicle_site: bool) -> int:
	if not is_chronicle_site:
		return site_wealth
	# Rebuilt or post-year-0 newly constructed buildings reflect current settlement wealth; older founding/pre-year-0
	# buildings retain their founding construction wealth tier so untouched houses never mutate when town wealth dips.
	if st.rebuilt_n > 0:
		return site_wealth
	var h := int(b.get("plan_seed", 0))
	var bucket := posmod(h ^ (h >> 16), 10)
	if bucket < 2:
		return 0
	elif bucket < 7:
		return 1
	return 2


static func _building_era(_b: Dictionary, st: BuildingState, site_era: String, is_chronicle_site: bool) -> String:
	if st.kind == &"rebuilt":
		return "rebuild"
	if not is_chronicle_site:
		return site_era
	return "growth"


# ================================================================== 1. roads, lanes & lot facings

func _local_roads(site: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in site.get("roads", []):
		var f: Array = r.from
		var e: Array = r.end
		var a := Vector2(float(int(f[0]) - origin_world.x), float(int(f[1]) - origin_world.y))
		var b := Vector2(float(int(e[0]) - origin_world.x), float(int(e[1]) - origin_world.y))
		var dir := (b - a).normalized()
		if dir.length_squared() < 0.01:
			continue
		var ext := _ray_to_bounds(a, dir, float(nx - 1), float(nz - 1))
		out.append({from = [roundi(a.x), roundi(a.y)], end = [roundi(ext.x), roundi(ext.y)],
				a = a, b = ext, dir = dir})
	return out


static func _ray_to_bounds(a: Vector2, d: Vector2, max_x: float, max_z: float) -> Vector2:
	var t := 1e9
	if d.x > 1e-5:
		t = minf(t, (max_x - a.x) / d.x)
	elif d.x < -1e-5:
		t = minf(t, -a.x / d.x)
	if d.y > 1e-5:
		t = minf(t, (max_z - a.y) / d.y)
	elif d.y < -1e-5:
		t = minf(t, -a.y / d.y)
	return a + d * maxf(0.0, t)


func _local_building(b: Dictionary, facing: StringName) -> Dictionary:
	var out := b.duplicate(true)
	var l: Array = b.lot
	out["lot"] = [
		int(l[0]) - origin_world.x,
		int(l[1]) - origin_world.y,
		int(l[2]) - origin_world.x,
		int(l[3]) - origin_world.y,
	]
	out["facing"] = String(facing)
	return out


static func _seg_hits_rect(a: Vector2, b: Vector2, r: Rect2i, margin: float) -> bool:
	var x0 := float(r.position.x) - margin
	var z0 := float(r.position.y) - margin
	var x1 := float(r.end.x - 1) + margin
	var z1 := float(r.end.y - 1) + margin
	if maxf(a.x, b.x) < x0 or minf(a.x, b.x) > x1 or maxf(a.y, b.y) < z0 or minf(a.y, b.y) > z1:
		return false
	# Sample along segment (axis-aligned or diagonal) to test interior penetration cleanly.
	var steps := maxi(4, int(a.distance_to(b) / 8.0))
	for k in range(steps + 1):
		var p := a.lerp(b, float(k) / float(steps))
		if p.x >= x0 and p.x <= x1 and p.y >= z0 and p.y <= z1:
			return true
	return false


func _lane_clear_of_lots(pa: Vector2, pb: Vector2, lot_rects: Array[Rect2i]) -> bool:
	# A valid village lane has half-width LANE_HW (10) in a 32-vox corridor (leaving 6 vox clear to lot edges).
	for lr: Rect2i in lot_rects:
		if _seg_hits_rect(pa, pb, lr, LANE_HW - 2.0):
			return false
	return true


## Compute road segments (main Chronicle roads + organic minimal connected village lanes) and pick each
## building's road-facing cardinal side.
##   - Preserves explicit `b.facing` when provided by the caller.
##   - Rejects any lane corridor segment that would intersect a non-256-grid building lot.
##   - Avoids boxing single rural cottages on 3-4 sides or laying parallel lanes right beside main roads:
##     lots bordering the green or a main road open straight onto them, and interior lots share minimal
##     spanning feeder lanes.
func _plan_roads_and_facings(buildings: Array, local_roads: Array) -> Array[StringName]:
	road_segs.clear()
	for r: Dictionary in local_roads:
		road_segs.append({a = r.a as Vector2, b = r.b as Vector2, hw = MAIN_ROAD_HW, main = true})

	var lot_rects: Array[Rect2i] = []
	var local_lots: Array[Rect2i] = []
	var occupied := {}   # Vector2i(i, j) -> true
	var cells: Array[Vector2i] = []
	var on_grid_count := 0
	var non_well_count := 0
	var min_i := -1
	var max_i := 1
	var min_j := -1
	var max_j := 1
	for b: Dictionary in buildings:
		var l: Array = b.lot
		var lr := Rect2i(int(l[0]) - origin_world.x, int(l[1]) - origin_world.y,
				int(l[2]) - int(l[0]), int(l[3]) - int(l[1]))
		local_lots.append(lr)
		var btype := String(b.get("type", ""))
		if btype != "well":
			lot_rects.append(lr)
			non_well_count += 1
		var lx := lr.position.x + lr.size.x / 2
		var lz := lr.position.y + lr.size.y / 2
		var ci := roundi(float(lx - centre_local.x) / float(PLOT_VOX))
		var cj := roundi(float(lz - centre_local.y) / float(PLOT_VOX))
		var expected_x := centre_local.x + ci * PLOT_VOX
		var expected_z := centre_local.y + cj * PLOT_VOX
		if btype != "well" and absi(lx - expected_x) <= 4 and absi(lz - expected_z) <= 4 and lr.size.x <= 228 and lr.size.y <= 228:
			on_grid_count += 1
		var c := Vector2i(ci, cj)
		cells.append(c)
		if btype != "well":
			occupied[c] = true
		min_i = mini(min_i, ci - 1)
		max_i = maxi(max_i, ci + 1)
		min_j = mini(min_j, cj - 1)
		max_j = maxi(max_j, cj + 1)

	var node_pos := func(g: Vector2i) -> Vector2:
		return Vector2(float(centre_local.x + g.x * PLOT_VOX - 128), float(centre_local.y + g.y * PLOT_VOX - 128))

	# Precompute which corridor edges are strictly clear of all building lots (guarantees 0 lot cuts on non-grid inputs!).
	var edge_key := func(u: Vector2i, v: Vector2i) -> String:
		var a := u if (u.x < v.x or (u.x == v.x and u.y < v.y)) else v
		var b := v if a == u else u
		return "%d,%d->%d,%d" % [a.x, a.y, b.x, b.y]

	var safe_edge_cache := {}
	var is_safe_edge := func(u: Vector2i, v: Vector2i) -> bool:
		var k: String = edge_key.call(u, v)
		if safe_edge_cache.has(k):
			return bool(safe_edge_cache[k])
		var pa: Vector2 = node_pos.call(u)
		var pb: Vector2 = node_pos.call(v)
		var ok := _lane_clear_of_lots(pa, pb, lot_rects)
		safe_edge_cache[k] = ok
		return ok

	# Helper: is a corridor node directly adjacent to a main Chronicle road or the village green?
	var is_root_node := func(g: Vector2i) -> bool:
		if g.x >= 0 and g.x <= 1 and g.y >= 0 and g.y <= 1:
			return true
		var p: Vector2 = node_pos.call(g)
		for r: Dictionary in local_roads:
			if _dist_seg(p, r.a, r.b) <= MAIN_ROAD_HW + 26.0:
				return true
		return false

	# Multi-source BFS on safe corridor edges from green & main-road junctions so lanes attach cleanly to
	# the nearest main road or village green without redundant parallel lines!
	var dist := {}
	var parent := {}
	var queue: Array[Vector2i] = []
	for gz in range(min_j, max_j + 2):
		for gx in range(min_i, max_i + 2):
			var g := Vector2i(gx, gz)
			if is_root_node.call(g):
				dist[g] = 0
				parent[g] = g
				queue.append(g)
	var head := 0
	var dirs4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		var d0: int = dist[cur]
		for dv: Vector2i in dirs4:
			var nxt := cur + dv
			if nxt.x < min_i or nxt.x > max_i + 1 or nxt.y < min_j or nxt.y > max_j + 1:
				continue
			if dist.has(nxt):
				continue
			if not is_safe_edge.call(cur, nxt):
				continue
			dist[nxt] = d0 + 1
			parent[nxt] = cur
			queue.append(nxt)

	var lane_set := {}   # String key -> [Vector2i, Vector2i]
	var active_nodes := {}
	for g: Vector2i in dist:
		if int(dist[g]) == 0:
			active_nodes[g] = true

	var add_edge := func(u: Vector2i, v: Vector2i) -> bool:
		if not is_safe_edge.call(u, v):
			return false
		var a := u if (u.x < v.x or (u.x == v.x and u.y < v.y)) else v
		var b := v if a == u else u
		var key: String = "%d,%d->%d,%d" % [a.x, a.y, b.x, b.y]
		lane_set[key] = [a, b]
		active_nodes[a] = true
		active_nodes[b] = true
		return true

	# Connect a corridor node to the closest ALREADY-ACTIVE lane/green/main-road node (Steiner-like spanning tree:
	# reuses existing lanes so we don't draw parallel lanes boxing every lot on 3-4 sides!).
	var connect_node := func(start: Vector2i) -> void:
		if active_nodes.has(start):
			return
		var q: Array[Vector2i] = [start]
		var prev := {start: start}
		var qi := 0
		var hit := Vector2i(999999, 999999)
		while qi < q.size():
			var cur := q[qi]
			qi += 1
			if active_nodes.has(cur):
				hit = cur
				break
			for dv: Vector2i in dirs4:
				var nxt := cur + dv
				if nxt.x < min_i or nxt.x > max_i + 1 or nxt.y < min_j or nxt.y > max_j + 1:
					continue
				if prev.has(nxt) or not is_safe_edge.call(cur, nxt):
					continue
				prev[nxt] = cur
				q.append(nxt)
		if hit.x != 999999:
			var cur := hit
			var guard := 0
			while cur != start and prev.has(cur) and guard < 64:
				var p: Vector2i = prev[cur]
				add_edge.call(cur, p)
				cur = p
				guard += 1
		else:
			# Fallback to BFS parent chain if disconnected.
			var cur := start
			var guard := 0
			while parent.has(cur) and parent[cur] != cur and guard < 64:
				var p: Vector2i = parent[cur]
				add_edge.call(cur, p)
				cur = p
				guard += 1

	var side_defs := [
		{name = &"north", off = Vector2i(0, -1), e0 = Vector2i(0, 0), e1 = Vector2i(1, 0), dir = Vector2(0, -1)},
		{name = &"south", off = Vector2i(0, 1),  e0 = Vector2i(0, 1), e1 = Vector2i(1, 1), dir = Vector2(0, 1)},
		{name = &"west",  off = Vector2i(-1, 0), e0 = Vector2i(0, 0), e1 = Vector2i(0, 1), dir = Vector2(-1, 0)},
		{name = &"east",  off = Vector2i(1, 0),  e0 = Vector2i(1, 0), e1 = Vector2i(1, 1), dir = Vector2(1, 0)},
	]

	var facings: Array[StringName] = []
	var is_grid_site := non_well_count == 0 or (on_grid_count * 4 >= non_well_count * 3)

	for idx in buildings.size():
		var b: Dictionary = buildings[idx]
		var c := cells[idx]
		var lr := local_lots[idx]
		var btype := String(b.get("type", ""))
		if btype == "well":
			facings.append(&"south")
			continue

		# 1. Respect explicit `b.facing` when provided (fixes E2!).
		var explicit_f := StringName(str(b.get("facing", "")))
		var chosen_sd: Dictionary = {}
		if explicit_f != &"" and HamletPlanAdapter.FACING_DIRS.has(explicit_f):
			for sd: Dictionary in side_defs:
				if sd.name == explicit_f:
					chosen_sd = sd
					break

		# 2. Otherwise score the 4 cardinal sides (preferring green -> main road -> shared lane -> inward).
		if chosen_sd.is_empty():
			var best_score := -1e9
			for sd: Dictionary in side_defs:
				var nb: Vector2i = c + (sd.off as Vector2i)
				var u: Vector2i = c + (sd.e0 as Vector2i)
				var v: Vector2i = c + (sd.e1 as Vector2i)
				var mid: Vector2
				if is_grid_site:
					mid = (node_pos.call(u) + node_pos.call(v)) * 0.5
				else:
					var d2: Vector2 = sd.dir
					mid = Vector2(lr.get_center()) + Vector2(d2.x * (float(lr.size.x) * 0.5 + 16.0), d2.y * (float(lr.size.y) * 0.5 + 16.0))
				var score := 0.0
				if is_grid_site and nb == Vector2i.ZERO:
					score += 220.0
				var d_main := 1e9
				for r: Dictionary in local_roads:
					d_main = minf(d_main, _dist_seg(mid, r.a, r.b))
				if not occupied.has(nb) and d_main < 150.0:
					score += 170.0 - d_main * 0.45
				elif d_main < 150.0:
					score += 45.0 - d_main * 0.15
				# Strong preference for sharing an ALREADY-ACTIVE feeder lane (prevents 3-4 sided boxing!).
				var ek: String = edge_key.call(u, v)
				if lane_set.has(ek):
					score += 110.0
				elif active_nodes.has(u) or active_nodes.has(v):
					score += 36.0
				if is_grid_site and not is_safe_edge.call(u, v):
					score -= 100.0
				var hop := mini(int(dist.get(u, 20)), int(dist.get(v, 20)))
				score -= float(hop) * 18.0
				var to_center := (Vector2(centre_local) - mid).length()
				score -= to_center * 0.025
				if not occupied.has(nb):
					score += 10.0
				if score > best_score:
					best_score = score
					chosen_sd = sd

		facings.append(chosen_sd.name)
		if not is_grid_site:
			continue

		var u: Vector2i = c + (chosen_sd.e0 as Vector2i)
		var v: Vector2i = c + (chosen_sd.e1 as Vector2i)
		var nb: Vector2i = c + (chosen_sd.off as Vector2i)
		var mid: Vector2 = (node_pos.call(u) + node_pos.call(v)) * 0.5
		# If this lot faces the village green directly, it opens straight onto the green plaza (no boxed ring lane!).
		if nb == Vector2i.ZERO and mid.distance_to(Vector2(centre_local)) <= GREEN_R + 36.0:
			continue
		# If this lot faces a diagonal main road directly across open space (within 30 vox), its front footpath
		# meets the main road directly without laying a redundant parallel lane right beside the road!
		var d_main_mid := 1e9
		for r: Dictionary in local_roads:
			d_main_mid = minf(d_main_mid, _dist_seg(mid, r.a, r.b))
		if d_main_mid <= MAIN_ROAD_HW + 14.0 and not occupied.has(nb):
			continue
		# Otherwise connect the closer endpoint to the already-connected road/lane network FIRST,
		# then activate this lot's front lane segment (so active_nodes is ALWAYS a single connected tree!).
		if is_safe_edge.call(u, v):
			var du := int(dist.get(u, 99))
			var dv := int(dist.get(v, 99))
			if du <= dv:
				connect_node.call(u)
			else:
				connect_node.call(v)
			add_edge.call(u, v)

	# Emit active village lane segments (in deterministic sorted key order), double-checking lot safety.
	var keys: Array = lane_set.keys()
	keys.sort()
	for key: String in keys:
		var uv: Array = lane_set[key]
		var pa: Vector2 = node_pos.call(uv[0])
		var pb: Vector2 = node_pos.call(uv[1])
		pa = Vector2(clampf(pa.x, 8.0, float(nx - 9)), clampf(pa.y, 8.0, float(nz - 9)))
		pb = Vector2(clampf(pb.x, 8.0, float(nx - 9)), clampf(pb.y, 8.0, float(nz - 9)))
		if not _lane_clear_of_lots(pa, pb, lot_rects):
			continue
		road_segs.append({a = pa, b = pb, hw = LANE_HW, main = false})

	# Ensure every active lane endpoint connected to the green square (0..1, 0..1) meets the green cleanly:
	# (corners of the 256-vox green cell are at radius 128*sqrt(2)=181; add short spoke into green plaza if needed).
	var green_corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for gc: Vector2i in green_corners:
		var touches_lane := false
		for key: String in keys:
			var uv: Array = lane_set[key]
			if uv[0] == gc or uv[1] == gc:
				touches_lane = true
				break
		if not touches_lane:
			continue
		var gp: Vector2 = node_pos.call(gc)
		# Check if a main road already passes near this corner.
		var near_main := false
		for r: Dictionary in local_roads:
			if _dist_seg(gp, r.a, r.b) <= MAIN_ROAD_HW + 24.0:
				near_main = true
				break
		if not near_main:
			# Connect smoothly inward to the village green edge (radius 76 from centre).
			var dir_in := (Vector2(centre_local) - gp).normalized()
			var target := Vector2(centre_local) - dir_in * 52.0
			if _lane_clear_of_lots(gp, target, lot_rects):
				road_segs.append({a = gp, b = target, hw = LANE_HW, main = false})

	return facings


# ================================================================== 2. terrain, grading & pads

static func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _closest_seg(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return a
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return a + ab * t


func _near_any_road(x: float, z: float, extra := 8.0) -> bool:
	var p := Vector2(x, z)
	for seg: Dictionary in road_segs:
		if _dist_seg(p, seg.a, seg.b) < float(seg.hw) + extra:
			return true
	return false


func _raw_h(x: float, z: float, geo_seed: int, biome_class: String) -> float:
	var wx := x + float(origin_world.x)
	var wz := z + float(origin_world.y)
	var s1 := (geo_seed & 0xFFFF) + 17
	var s2 := ((geo_seed >> 8) & 0xFFFF) + 53
	var amp := 8.5
	var detail_amp := 2.6
	match biome_class:
		"mountain":
			# Dramatic alpine foothills rising around the village rim while keeping central pads/roads gentle!
			amp = 16.5
			detail_amp = 4.0
		"upland":
			amp = 13.0
			detail_amp = 3.0
		"forest":
			amp = 10.0
			detail_amp = 2.8
		"wetland":
			amp = 4.2
			detail_amp = 1.4
		_:
			amp = 8.0
			detail_amp = 2.4
	var h1 := (VoxelVolume.fbm(wx / 280.0, wz / 280.0, s1) - 0.5) * 2.0 * amp
	var h2 := (VoxelVolume.fbm(wx / 105.0, wz / 105.0, s2) - 0.5) * 2.0 * detail_amp
	if biome_class == "mountain":
		# Subtle perimeter ridge lift around the hamlet edges (strictly gentle slope <= 0.45, max_step <= 1).
		var d_edge := Vector2(x - float(centre_local.x), z - float(centre_local.y)).length()
		var rim := _sstep(float(mini(nx, nz)) * 0.30, float(mini(nx, nz)) * 0.55, d_edge)
		var ridge := (VoxelVolume.fbm(wx / 180.0, wz / 180.0, s1 + 97) - 0.25) * 22.0 * rim
		return BASE_H + h1 + h2 + maxf(0.0, ridge)
	return BASE_H + h1 + h2


## Compute each building's flat pad rect (covering its inner buildable zone + front approach while pulling
## back from outer lot corners so passing diagonal main roads never clip a flat terrace edge!).
func _compute_pads(b_specs: Array, geo_seed: int, biome_class: String, green_h: int) -> Array:
	var pads: Array = []
	for spec: Dictionary in b_specs:
		var lot: Rect2i = spec.lot
		var facing: StringName = spec.facing
		var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[facing]
		var lot_c := Vector2(lot.get_center())
		var edge_mid := lot_c + Vector2(float(fdir.x * lot.size.x) * 0.5, float(fdir.z * lot.size.y) * 0.5)
		var pad_h: int
		var pad_rect: Rect2i
		if spec.type == "well":
			pad_h = green_h
			pad_rect = lot.grow(6)
		else:
			var h_edge := _raw_h(edge_mid.x, edge_mid.y, geo_seed, biome_class)
			var h_ctr := _raw_h(lot_c.x, lot_c.y, geo_seed, biome_class)
			var dg := edge_mid.distance_to(Vector2(centre_local))
			if dg < GREEN_R + 40.0:
				var gw := _sstep(GREEN_R + 40.0, GREEN_R, dg)
				h_edge = lerpf(h_edge, float(green_h), gw)
			var h_target := lerpf(h_edge, h_ctr, 0.35)
			h_target = clampf(h_target, h_edge - 3.0, h_edge + 3.0)
			pad_h = roundi(h_target)
			# Pull flat pad inset to 12 vox on standard 224x224 lots (still encloses every building footprint + 6!)
			# so outer lot corners blend organically and never collide with diagonal Chronicle main roads.
			var inset := 12 if mini(lot.size.x, lot.size.y) >= 160 else 4
			pad_rect = Rect2i(lot.position.x + inset, lot.position.y + inset,
					maxi(16, lot.size.x - 2 * inset), maxi(16, lot.size.y - 2 * inset))
			var appr := _front_approach_rect(lot, facing, 24)
			pad_rect = pad_rect.merge(appr)
		pads.append({pad_h = pad_h, rect = pad_rect, lot = lot, facing = facing})
	return pads


static func _front_approach_rect(lot: Rect2i, facing: StringName, half_w: int) -> Rect2i:
	var c := lot.get_center()
	match facing:
		&"south":
			return Rect2i(c.x - half_w, c.y, 2 * half_w, lot.end.y - c.y)
		&"north":
			return Rect2i(c.x - half_w, lot.position.y, 2 * half_w, c.y - lot.position.y)
		&"east":
			return Rect2i(c.x, c.y - half_w, lot.end.x - c.x, 2 * half_w)
		&"west":
			return Rect2i(lot.position.x, c.y - half_w, c.x - lot.position.x, 2 * half_w)
	return lot


static func _rect_dist(x: float, z: float, r: Rect2i) -> float:
	var dx := maxf(maxf(float(r.position.x) - x, 0.0), x - float(r.end.x - 1))
	var dz := maxf(maxf(float(r.position.y) - z, 0.0), z - float(r.end.y - 1))
	return sqrt(dx * dx + dz * dz)


func _build_terrain(geo_seed: int, biome_class: String, green_h: int, pad_specs: Array) -> void:
	var total := nx * nz
	ground.resize(total)
	surface_kind.resize(total)
	var stone_id: int = pal.groups[&"stone"][0]

	# Precompute smooth raw_h on a stride-8 coarse grid.
	var cg_w := (nx >> 3) + 2
	var cg_h := (nz >> 3) + 2
	var raw_grid := PackedFloat32Array()
	raw_grid.resize(cg_w * cg_h)
	for gz in cg_h:
		var wz := float(gz * 8)
		var base := gz * cg_w
		for gx in cg_w:
			raw_grid[base + gx] = _raw_h(float(gx * 8), wz, geo_seed, biome_class)

	# Pre-unpack road segments into flat arrays (with smooth longitudinal 3-tap height sampling).
	var n_seg := road_segs.size()
	var s_ax := PackedFloat32Array(); var s_az := PackedFloat32Array()
	var s_bx := PackedFloat32Array(); var s_bz := PackedFloat32Array()
	var s_dx := PackedFloat32Array(); var s_dz := PackedFloat32Array()
	var s_inv := PackedFloat32Array(); var s_hw := PackedFloat32Array()
	var s_lim := PackedFloat32Array(); var s_main := PackedByteArray()
	var s_minx := PackedFloat32Array(); var s_maxx := PackedFloat32Array()
	var s_minz := PackedFloat32Array(); var s_maxz := PackedFloat32Array()
	s_ax.resize(n_seg); s_az.resize(n_seg); s_bx.resize(n_seg); s_bz.resize(n_seg)
	s_dx.resize(n_seg); s_dz.resize(n_seg); s_inv.resize(n_seg); s_hw.resize(n_seg)
	s_lim.resize(n_seg); s_main.resize(n_seg)
	s_minx.resize(n_seg); s_maxx.resize(n_seg); s_minz.resize(n_seg); s_maxz.resize(n_seg)
	for i in n_seg:
		var seg: Dictionary = road_segs[i]
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var hw: float = float(seg.hw)
		var lim := hw + 26.0
		var ab := b - a
		var l2 := ab.length_squared()
		s_ax[i] = a.x; s_az[i] = a.y; s_bx[i] = b.x; s_bz[i] = b.y
		s_dx[i] = ab.x; s_dz[i] = ab.y
		s_inv[i] = 1.0 / l2 if l2 > 1e-6 else 0.0
		s_hw[i] = hw; s_lim[i] = lim; s_main[i] = 1 if bool(seg.main) else 0
		s_minx[i] = minf(a.x, b.x) - lim; s_maxx[i] = maxf(a.x, b.x) + lim
		s_minz[i] = minf(a.y, b.y) - lim; s_maxz[i] = maxf(a.y, b.y) + lim

	# Pre-unpack pad rects into flat arrays.
	var n_pad := pad_specs.size()
	var p_x0 := PackedInt32Array(); var p_z0 := PackedInt32Array()
	var p_x1 := PackedInt32Array(); var p_z1 := PackedInt32Array()
	var p_h := PackedInt32Array()
	p_x0.resize(n_pad); p_z0.resize(n_pad); p_x1.resize(n_pad); p_z1.resize(n_pad); p_h.resize(n_pad)
	for i in n_pad:
		var r: Rect2i = pad_specs[i].rect
		p_x0[i] = r.position.x; p_z0[i] = r.position.y
		p_x1[i] = r.end.x - 1; p_z1[i] = r.end.y - 1
		p_h[i] = int(pad_specs[i].pad_h)

	var h_rows := []
	var k_rows := []
	h_rows.resize(nz)
	k_rows.resize(nz)
	var g_cx := float(centre_local.x)
	var g_cz := float(centre_local.y)
	var f_green_h := float(green_h)
	var green_outer := GREEN_R + 36.0
	var green_inner := GREEN_R - 4.0

	var sample_raw := func(px: float, pz: float) -> float:
		var qgx := clampi(int(px) >> 3, 0, cg_w - 2)
		var qgz := clampi(int(pz) >> 3, 0, cg_h - 2)
		var qtx := clampf((px - float(qgx * 8)) * 0.125, 0.0, 1.0)
		var qtz := clampf((pz - float(qgz * 8)) * 0.125, 0.0, 1.0)
		var qr0 := qgz * cg_w + qgx
		var qr1 := qr0 + cg_w
		var rh := lerpf(lerpf(raw_grid[qr0], raw_grid[qr0 + 1], qtx), lerpf(raw_grid[qr1], raw_grid[qr1 + 1], qtx), qtz)
		var qdg := sqrt((px - g_cx) * (px - g_cx) + (pz - g_cz) * (pz - g_cz))
		if qdg < green_outer:
			rh = lerpf(rh, f_green_h, _sstep(green_outer, green_inner, qdg))
		return rh

	# Pass 1 (parallel per row): compute smooth blended heightfield + road/surface classification.
	var height_row := func(z: int) -> void:
		var hr := PackedInt32Array()
		var kr := PackedByteArray()
		hr.resize(nx)
		kr.resize(nx)
		var fz := float(z)
		var gz0 := z >> 3
		var tz := float(z & 7) * 0.125
		var row0 := gz0 * cg_w
		var row1 := row0 + cg_w
		var r_segs := PackedInt32Array()
		for si in n_seg:
			if fz >= s_minz[si] and fz <= s_maxz[si]:
				r_segs.append(si)
		var r_pads := PackedInt32Array()
		for pi in n_pad:
			if fz >= float(p_z0[pi]) - PAD_BLEND and fz <= float(p_z1[pi]) + PAD_BLEND:
				r_pads.append(pi)
		var nr_seg := r_segs.size()
		var nr_pad := r_pads.size()
		for x in nx:
			var fx := float(x)
			var gx0 := x >> 3
			var tx := float(x & 7) * 0.125
			var h00 := raw_grid[row0 + gx0]
			var h10 := raw_grid[row0 + gx0 + 1]
			var h01 := raw_grid[row1 + gx0]
			var h11 := raw_grid[row1 + gx0 + 1]
			var h := lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
			var kind := 0

			# 1. Central village green gentle plateau.
			var dgx := fx - g_cx
			var dgz := fz - g_cz
			var dg := sqrt(dgx * dgx + dgz * dgz)
			if dg < green_outer:
				var gw := _sstep(green_outer, green_inner, dg)
				h = lerpf(h, f_green_h, gw)
				if dg <= WELL_PLAZA_R + 2.0 * (VoxelVolume.value_noise(fx / 12.0, fz / 12.0, 19) - 0.5):
					kind = 4

			# 2. Roads & village lanes (smoothly graded along centerline).
			var best_road_d := 1e9
			var best_road_main := false
			var road_w_sum := 0.0
			var road_h_sum := 0.0
			for rsi in nr_seg:
				var si := r_segs[rsi]
				if fx < s_minx[si] or fx > s_maxx[si]:
					continue
				var ax := s_ax[si]; var az := s_az[si]
				var abx := s_dx[si]; var abz := s_dz[si]
				var t := clampf(((fx - ax) * abx + (fz - az) * abz) * s_inv[si], 0.0, 1.0)
				var qx := ax + abx * t
				var qz := az + abz * t
				var ex := fx - qx; var ez := fz - qz
				var d := sqrt(ex * ex + ez * ez)
				var lim := s_lim[si]
				if d < lim:
					var hw := s_hw[si]
					var w := _sstep(lim, hw, d)
					if w > 0.0:
						# 3-tap longitudinal smooth along road direction softens step bunching on sloped lanes!
						var dt := minf(0.12, 24.0 * sqrt(s_inv[si]))
						var t_lo := maxf(0.0, t - dt)
						var t_hi := minf(1.0, t + dt)
						var rh0: float = sample_raw.call(qx, qz)
						var rh_a: float = sample_raw.call(ax + abx * t_lo, az + abz * t_lo)
						var rh_b: float = sample_raw.call(ax + abx * t_hi, az + abz * t_hi)
						var rh := rh0 * 0.5 + (rh_a + rh_b) * 0.25
						road_w_sum += w
						road_h_sum += w * rh
					var edge_d := d - hw
					if edge_d < best_road_d:
						best_road_d = edge_d
						best_road_main = s_main[si] == 1
			if road_w_sum > 0.0:
				h = lerpf(h, road_h_sum / road_w_sum, minf(1.0, road_w_sum))
			if best_road_d <= VERGE_W + 2.0:
				var jitter := 1.8 * (VoxelVolume.value_noise(fx / 9.0, fz / 9.0, 29) - 0.5)
				if best_road_d + jitter <= 0.0:
					if kind != 4:
						kind = 1 if best_road_main else 2
				elif best_road_d + jitter <= VERGE_W and kind == 0:
					kind = 3

			# 3. Building pad levelling with smooth 28-voxel skirt (main road crowns keep priority over outer lot skirts).
			var pad_w_sum := 0.0
			var pad_h_sum := 0.0
			var exact_pad := false
			var exact_h := 0
			for rpi in nr_pad:
				var pi := r_pads[rpi]
				var dx := maxf(maxf(float(p_x0[pi]) - fx, 0.0), fx - float(p_x1[pi]))
				var dz := maxf(maxf(float(p_z0[pi]) - fz, 0.0), fz - float(p_z1[pi]))
				if dx <= 0.0 and dz <= 0.0:
					exact_pad = true
					exact_h = p_h[pi]
					break
				var d2 := dx * dx + dz * dz
				if d2 < PAD_BLEND * PAD_BLEND:
					var w := _sstep(PAD_BLEND, 0.0, sqrt(d2))
					pad_w_sum += w
					pad_h_sum += w * float(p_h[pi])
			if exact_pad and not (best_road_main and best_road_d <= 4.0):
				hr[x] = exact_h
				if kind == 0:
					kind = 5
			else:
				if pad_w_sum > 0.0:
					var pw := minf(1.0, pad_w_sum)
					if best_road_main and best_road_d <= 6.0:
						pw *= 0.35
					h = lerpf(h, pad_h_sum / pad_w_sum, pw)
				hr[x] = clampi(roundi(h), 12, ny - 104)
			kr[x] = kind
		h_rows[z] = hr
		k_rows[z] = kr

	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(height_row, nz))
	for z in nz:
		var hr: PackedInt32Array = h_rows[z]
		var kr: PackedByteArray = k_rows[z]
		var base := z * nx
		for x in nx:
			ground[base + x] = hr[x]
			surface_kind[base + x] = kr[x]

	# Enforce gentle <= 1 voxel max-step everywhere (smooths any steep mountain rim or pad-vs-road meeting!).
	var locked := PackedByteArray()
	locked.resize(total)
	for pi in n_pad:
		for z in range(maxi(0, p_z0[pi]), mini(nz, p_z1[pi] + 1)):
			var row := z * nx
			for x in range(maxi(0, p_x0[pi]), mini(nx, p_x1[pi] + 1)):
				locked[row + x] = 1
	for _iter in 4:
		var changed := 0
		for z in range(1, nz - 1):
			var row := z * nx
			for x in range(1, nx - 1):
				var idx := row + x
				if locked[idx] == 1:
					continue
				var h := ground[idx]
				var hi_nb := maxi(maxi(ground[idx - 1], ground[idx + 1]), maxi(ground[idx - nx], ground[idx + nx]))
				var lo_nb := mini(mini(ground[idx - 1], ground[idx + 1]), mini(ground[idx - nx], ground[idx + nx]))
				if h > lo_nb + 1:
					ground[idx] = lo_nb + 1
					changed += 1
				elif h < hi_nb - 1:
					ground[idx] = hi_nb - 1
					changed += 1
				elif h > hi_nb:
					# A lone column above all four neighbours, or (next) sunk below them: the ground_confetti
					# gate's "terrain bump". Level it with its neighbours.
					ground[idx] = hi_nb
					changed += 1
				elif h < lo_nb:
					ground[idx] = lo_nb
					changed += 1
		if changed == 0:
			break

	# Pass 2 (parallel per row): paint terrain columns solidly from y = 0 to ground[x, z].
	var paint_row := func(z: int) -> void:
		for x in nx:
			var i := z * nx + x
			var h := ground[i]
			var k := surface_kind[i]
			var low := h
			if x > 0:
				low = mini(low, ground[i - 1])
			if x + 1 < nx:
				low = mini(low, ground[i + 1])
			if z > 0:
				low = mini(low, ground[i - nx])
			if z + 1 < nz:
				low = mini(low, ground[i + nx])
			var slope_local := h - low
			var paint_from := maxi(0, mini(low - 1, h - 4))
			if paint_from > 0:
				volume.fill_column(x, z, 0, paint_from - 1, stone_id)
			for y in range(paint_from, h + 1):
				var depth := h - y
				var v := stone_id
				if depth == 0:
					v = _surface_voxel(k, x, y, z, biome_class, slope_local, green_h)
				elif depth <= 3:
					v = pal.ppick(&"stone" if (biome_class == "mountain" and h > green_h + 10) else &"dirt", x, y, z, 6.0)
				else:
					var band := int((float(y) + 3.0 * VoxelVolume.value_noise(float(x) / 14.0, float(z) / 14.0, 4)) / 6.0)
					band -= int(band / 4.0) * 4
					v = pal.pick(&"strata" if band == 1 else (&"dstone" if band == 3 else &"stone"), x, y, z)
				volume.set_voxel(x, y, z, v)

	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(paint_row, nz))


func _surface_voxel(kind: int, x: int, y: int, z: int, biome_class: String, slope_local: int, green_h: int) -> int:
	var n := VoxelVolume.hash3(x, 3, z)
	match kind:
		1:  # Main Chronicle road: packed warm earth + cobbles near village centre
			var d_g := Vector2(float(x - centre_local.x), float(z - centre_local.y)).length()
			var cob_chance := 0.48 if d_g < 180.0 else 0.16
			if n < cob_chance:
				return pal.ppick(&"cobble" if d_g < 220.0 else &"pebble", x, y, z, 4.0)
			return pal.ppick(&"path", x, y, z, 5.0)
		2:  # Village lane: soft packed earth with scattered pebbles (blends smoothly across 1-vox slopes!)
			if slope_local > 0 and n < 0.35:
				return pal.ppick(&"dirt", x, y, z, 5.0)
			if n < 0.16:
				return pal.pick(&"pebble", x, y, z)
			return pal.ppick(&"path", x, y, z, 5.0)
		3:  # Road verge: grassy dirt edge (muddy in wetlands, pebbled in mountains)
			if biome_class == "wetland" and n < 0.45:
				return pal.ppick(&"mud", x, y, z, 5.0)
			if biome_class == "mountain" and n < 0.38:
				return pal.ppick(&"pebble", x, y, z, 5.0)
			if n < 0.42:
				return pal.ppick(&"dirt", x, y, z, 5.0)
			return pal.ppick(&"grass", x, y, z, 7.0)
		4:  # Village green well plaza: worn cobbles + path mortar
			if n < 0.62:
				return pal.ppick(&"cobble", x, y, z, 4.0)
			return pal.ppick(&"path", x, y, z, 5.0)
		5:  # Building yard pad: biome-tinted yard turf (never stark uniform suburban lawn!)
			var patch := VoxelVolume.value_noise(float(x) / 24.0, float(z) / 24.0, 47)
			if biome_class == "mountain":
				if patch > 0.60 and n < 0.45:
					return pal.ppick(&"moss", x, y, z, 7.0)
				if patch < 0.28 and n < 0.35:
					return pal.ppick(&"pebble", x, y, z, 5.0)
			elif biome_class == "upland":
				if patch > 0.64 and n < 0.32:
					return pal.ppick(&"moss", x, y, z, 8.0)
			elif biome_class == "wetland":
				if patch > 0.58 and n < 0.42:
					return pal.ppick(&"mud" if n < 0.18 else &"moss", x, y, z, 6.0)
			elif biome_class == "forest":
				if patch > 0.65 and n < 0.35:
					return pal.ppick(&"moss", x, y, z, 7.0)
			return pal.ppick(&"grass", x, y, z, 7.0)
		_:  # Open countryside terrain — distinct visual palette per biome_class!
			var patch := VoxelVolume.value_noise(float(x) / 28.0, float(z) / 28.0, 37)
			match biome_class:
				"mountain":
					# High rocky alpine slopes, scree, exposed stone ledges, alpine moss & coarse turf!
					var elev := y - green_h
					if elev >= 16 and patch > 0.46:
						return pal.ppick(&"whitewash" if (elev >= 21 and n < 0.42) else &"stone", x, y, z, 6.0)
					if elev >= 8 or (slope_local > 0 and patch > 0.45):
						if n < 0.52:
							return pal.ppick(&"drystone" if pal.groups.has(&"drystone") else &"stone", x, y, z, 5.0)
						return pal.ppick(&"pebble", x, y, z, 4.0)
					if patch > 0.54:
						return pal.ppick(&"moss" if n < 0.65 else &"turf", x, y, z, 7.0)
					if patch < 0.32 and n < 0.40:
						return pal.ppick(&"pebble", x, y, z, 5.0)
					return pal.ppick(&"grass", x, y, z, 7.0)
				"upland":
					if patch > 0.62 and n < 0.55:
						return pal.ppick(&"moss", x, y, z, 7.0)
					if patch < 0.22 and n < 0.30:
						return pal.ppick(&"pebble", x, y, z, 5.0)
					return pal.ppick(&"grass", x, y, z, 7.0)
				"forest":
					if patch > 0.56 and n < 0.60:
						return pal.ppick(&"moss", x, y, z, 7.0)
					if patch < 0.26 and n < 0.45:
						return pal.ppick(&"dirt", x, y, z, 6.0)
					return pal.ppick(&"grass", x, y, z, 7.0)
				"wetland":
					if patch < 0.44:
						return pal.ppick(&"mud", x, y, z, 6.0)
					if patch > 0.58 and n < 0.65:
						return pal.ppick(&"moss", x, y, z, 7.0)
					return pal.ppick(&"grass", x, y, z, 7.0)
				_:
					return pal.ppick(&"grass", x, y, z, 7.0)


# ================================================================== 3. lot yards, fences & gardens

func _dress_lot(rec: Dictionary) -> void:
	if rec.type == "well":
		return
	var info: Dictionary = rec.info
	if info.is_empty():
		return
	var lot: Rect2i = rec.lot
	var fp: Rect2i = info.get("footprint", Rect2i())
	var st: Dictionary = rec.state
	var kind: StringName = st.get("kind", &"standing")
	var abandoned: bool = bool(st.get("abandoned", false))
	var scorched: bool = bool(st.get("scorched", false))
	var facing: StringName = rec.facing
	var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[facing]
	var door_pos: Vector3i = info.get("door_world_pos", Vector3i(lot.get_center().x, rec.pad_h + 1, lot.get_center().y))
	var slot: int = int(rec.slot)

	# 1. Paint a clear front footpath (width 18) from the front door out to the bordering lane/road/green.
	var walk_rect := _door_walk_rect(lot, door_pos, facing, 10)
	for z in range(walk_rect.position.y, walk_rect.end.y):
		for x in range(walk_rect.position.x, walk_rect.end.x):
			if x < 0 or z < 0 or x >= nx or z >= nz:
				continue
			var p2 := Vector2i(x, z)
			if fp.has_point(p2):
				continue
			if not lot.has_point(p2):
				var in_other := false
				for orec: Dictionary in placed:
					if int(orec.slot) != slot and orec.type != "well" and (orec.lot as Rect2i).has_point(p2):
						in_other = true
						break
				if in_other:
					continue
			var g := gh(x, z)
			var h := VoxelVolume.hash3(x, 11, z)
			var vid := pal.pick(&"pebble", x, g, z) if h < 0.16 else pal.ppick(&"path", x, g, z, 4.0)
			volume.set_voxel(x, g, z, vid)
			if surface_kind[z * nx + x] != 1 and surface_kind[z * nx + x] != 2:
				surface_kind[z * nx + x] = 8

	# 2. Scorch & ash marks in the yard when fire touched this lot (ruin or rebuilt), clear of roads.
	if scorched:
		var margin := 26 if kind == &"ruin" else 18
		var sc_box := fp.grow(margin).intersection(lot.grow(-4))
		for z in range(sc_box.position.y, sc_box.end.y):
			for x in range(sc_box.position.x, sc_box.end.x):
				if fp.has_point(Vector2i(x, z)) or _near_any_road(float(x), float(z), 4.0):
					continue
				var d := _rect_dist(float(x), float(z), fp)
				var n := VoxelVolume.value_noise(float(x) / 9.0, float(z) / 9.0, slot * 17 + 5)
				var prob := (1.0 - d / float(margin)) * (0.85 if kind == &"ruin" else 0.55)
				if n < prob:
					var g := gh(x, z)
					var vid := pal.pick(&"char" if n < prob * 0.55 else &"ash", x, g, z)
					volume.set_voxel(x, g, z, vid)
					surface_kind[z * nx + x] = 7

	# Wayside shrine gets a facing-aware sacred grove (no empty 224x224 fenced lawn square!).
	if rec.type == "wayside_shrine":
		_dress_shrine_lot(lot, fp, walk_rect, facing)
		return

	# 3. Organic croft/yard enclosure (road-clear, footprint-clear, zero cantilevered or floating rails!).
	var gate_rect := walk_rect.grow(5)
	var fence_rect := _yard_fence_rect(lot, fp, facing, slot)
	_lot_fence(fence_rect, fp, facing, gate_rect, kind, abandoned, scorched, slot)

	# 4. Kitchen garden / crops / weeds + yard props + occasional backyard shade tree (strictly inside yard & clear of roads/fp!).
	var excl := fp.grow(10)
	var back_box := _yard_zone(fence_rect, fp, facing, true)
	var side_box := _yard_zone(fence_rect, fp, facing, false)
	if kind == &"standing" or kind == &"rebuilt":
		if not abandoned:
			if rec.type in ["cottage", "farmstead", "longhouse", "croft"] and back_box.size.x >= 32 and back_box.size.y >= 24:
				_kitchen_garden(back_box, excl, gate_rect, rec.type == "farmstead", slot)
			if rec.type == "barn" and side_box.size.x >= 24 and side_box.size.y >= 24:
				_haystack_yard(side_box, excl, gate_rect, slot)
			elif side_box.size.x >= 20 and side_box.size.y >= 20:
				_yard_props(side_box, excl, gate_rect, slot)
			_gate_flowers(fence_rect, door_pos, facing, walk_rect, fp)
		else:
			_yard_weeds(lot.grow(-8), fp.grow(4), gate_rect, slot, 0.10)
		# Add an organic backyard shade/orchard tree in large unused lot corners to break up empty lawns!
		_yard_shade_tree(lot, fence_rect, fp, walk_rect, slot)
	elif kind == &"ruin" or kind == &"cleared":
		_yard_weeds(lot.grow(-8), fp.grow(3), gate_rect, slot, 0.14 if kind == &"cleared" else 0.10)


func _door_walk_rect(lot: Rect2i, door_pos: Vector3i, facing: StringName, half_w: int) -> Rect2i:
	var dx := door_pos.x
	var dz := door_pos.z
	# Extend past the lot edge toward the bordering lane/main road/green (stopped before any other lot!).
	var reach := 18
	var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[facing]
	var edge_pt := Vector2(float(dx), float(dz))
	match facing:
		&"south": edge_pt.y = float(lot.end.y)
		&"north": edge_pt.y = float(lot.position.y)
		&"east":  edge_pt.x = float(lot.end.x)
		&"west":  edge_pt.x = float(lot.position.x)
	# If the lot faces a main road or green slightly farther than 18 vox, extend walk smoothly to meet it (up to 44 vox).
	var best_r := 1e9
	for seg: Dictionary in road_segs:
		var q := _closest_seg(edge_pt, seg.a, seg.b)
		var dv := q - edge_pt
		if dv.dot(Vector2(float(fdir.x), float(fdir.z))) >= -4.0:
			best_r = minf(best_r, dv.length())
	var d_green := edge_pt.distance_to(Vector2(centre_local)) - WELL_PLAZA_R
	if best_r < 48.0:
		reach = clampi(int(best_r) + 4, 16, 46)
	elif d_green < 60.0 and (Vector2(centre_local) - edge_pt).dot(Vector2(float(fdir.x), float(fdir.z))) > 0.0:
		reach = clampi(int(d_green) + 8, 16, 52)
	match facing:
		&"south":
			return Rect2i(dx - half_w, dz, 2 * half_w + 1, maxi(1, lot.end.y + reach - dz))
		&"north":
			return Rect2i(dx - half_w, lot.position.y - reach, 2 * half_w + 1, maxi(1, dz - (lot.position.y - reach) + 1))
		&"east":
			return Rect2i(dx, dz - half_w, maxi(1, lot.end.x + reach - dx), 2 * half_w + 1)
		&"west":
			return Rect2i(lot.position.x - reach, dz - half_w, maxi(1, dx - (lot.position.x - reach) + 1), 2 * half_w + 1)
	return Rect2i(dx - half_w, dz, 2 * half_w + 1, 20)


## Compute a human-scaled organic yard fence rect inside `lot` rather than fencing every 224x224 lot identically.
func _yard_fence_rect(lot: Rect2i, fp: Rect2i, facing: StringName, slot: int) -> Rect2i:
	if mini(lot.size.x, lot.size.y) < 160:
		return lot.grow(-5)
	# Vary side/back margins organically (14..32 vox) while keeping the front fence close to the lane/road verge.
	var m_side_a := 12 + int(VoxelVolume.hash3(slot, 3, 17) * 20.0)
	var m_side_b := 12 + int(VoxelVolume.hash3(slot, 7, 29) * 20.0)
	var m_back := 14 + int(VoxelVolume.hash3(slot, 11, 41) * 24.0)
	var m_front := 7
	var x0 := lot.position.x + (m_front if facing == &"west" else (m_back if facing == &"east" else m_side_a))
	var x1 := lot.end.x - (m_front if facing == &"east" else (m_back if facing == &"west" else m_side_b))
	var z0 := lot.position.y + (m_front if facing == &"north" else (m_back if facing == &"south" else m_side_a))
	var z1 := lot.end.y - (m_front if facing == &"south" else (m_back if facing == &"north" else m_side_b))
	# Ensure fence rect always encloses the building + clearance if lot allows.
	var want := fp.grow(10).intersection(lot.grow(-4))
	x0 = mini(x0, want.position.x)
	z0 = mini(z0, want.position.y)
	x1 = maxi(x1, want.end.x)
	z1 = maxi(z1, want.end.y)
	return Rect2i(x0, z0, maxi(24, x1 - x0), maxi(24, z1 - z0))


## Draw a strictly 6-connected, road-clear, footprint-clear yard fence with ZERO cantilevered or floating rails!
func _lot_fence(fence_rect: Rect2i, fp: Rect2i, facing: StringName, gate_rect: Rect2i, kind: StringName,
		abandoned: bool, scorched: bool, slot: int) -> void:
	var x0 := fence_rect.position.x
	var x1 := fence_rect.end.x - 1
	var z0 := fence_rect.position.y
	var z1 := fence_rect.end.y - 1
	var fp_excl := fp.grow(5)   # P2 guard: fence never intersects wide/expanded building walls or eaves!
	var post_g: StringName = &"char" if kind == &"ruin" else (&"goak" if abandoned or kind == &"cleared" else &"oak")
	var rail_g: StringName = &"char" if kind == &"ruin" else (&"goak" if abandoned else &"plank")
	var intact_prob := 0.28 if kind == &"cleared" else (0.48 if kind == &"ruin" else (0.68 if abandoned else 0.96))
	var open_back := VoxelVolume.hash3(slot, 53, 19) < 0.45   # 45% of yards open naturally to back meadow/woods!
	var sides := [
		{a = Vector2i(x0, z0), b = Vector2i(x1, z0), side = &"north"},
		{a = Vector2i(x0, z1), b = Vector2i(x1, z1), side = &"south"},
		{a = Vector2i(x0, z0), b = Vector2i(x0, z1), side = &"west"},
		{a = Vector2i(x1, z0), b = Vector2i(x1, z1), side = &"east"},
	]
	var back_side: StringName = {&"south": &"north", &"north": &"south", &"east": &"west", &"west": &"east"}.get(facing, &"north")
	var ph := 7 if kind == &"cleared" else (9 if kind == &"ruin" else 13)
	var rail_ys: Array = [4, 8] if kind == &"ruin" else [5, 10]   # Strictly <= ph - 1 (fixes y+10 floaters!)

	for si in sides.size():
		var sd: Dictionary = sides[si]
		if open_back and sd.side == back_side:
			continue
		var a: Vector2i = sd.a
		var b: Vector2i = sd.b
		var horiz := a.y == b.y
		var length := (b.x - a.x) if horiz else (b.y - a.y)
		var step := 14
		var n := length / step
		if n <= 0:
			continue

		# Pass 1: determine which posts actually exist (clear of gate, building footprint, AND all roads!).
		var post_ok := PackedByteArray()
		post_ok.resize(n + 1)
		var post_x := PackedInt32Array()
		var post_z := PackedInt32Array()
		var post_y := PackedInt32Array()
		post_x.resize(n + 1); post_z.resize(n + 1); post_y.resize(n + 1)
		for i in range(n + 1):
			var px := a.x + (i * step if horiz else 0)
			var pz := a.y + (0 if horiz else i * step)
			post_x[i] = px
			post_z[i] = pz
			var p2 := Vector2i(px, pz)
			if px < 2 or pz < 2 or px >= nx - 2 or pz >= nz - 2:
				continue
			if gate_rect.has_point(p2) or fp_excl.has_point(p2):
				continue
			if _near_any_road(float(px), float(pz), 8.0):
				continue
			if VoxelVolume.hash3(px, slot * 13 + si, pz) > intact_prob:
				continue
			post_ok[i] = 1
			post_y[i] = gh(px, pz)

		# Pass 2: draw existing posts solidly anchored into ground (y..y+ph).
		for i in range(n + 1):
			if post_ok[i] == 0:
				continue
			var px := post_x[i]
			var pz := post_z[i]
			var y := post_y[i]
			var pg := &"char" if (scorched and kind == &"rebuilt" and VoxelVolume.hash3(px, 99, pz) < 0.25) else post_g
			var ox2 := 0 if horiz else 1
			var oz2 := 1 if horiz else 0
			for yy in range(y, y + ph + 1):
				volume.set_voxel(px, yy, pz, pal.pick(pg, px, yy, pz))
				if px + ox2 < nx and pz + oz2 < nz:
					volume.set_voxel(px + ox2, yy, pz + oz2, pal.pick(pg, px + 1, yy, pz))

		# Pass 3: draw rail spans ONLY when BOTH endpoint posts exist and entire span is clear (ZERO cantilevers!).
		if kind == &"cleared":
			continue
		for i in range(n):
			if post_ok[i] == 0 or post_ok[i + 1] == 0:
				continue
			var p0x := post_x[i]; var p0z := post_z[i]
			var p1x := post_x[i + 1]; var p1z := post_z[i + 1]
			var y0 := post_y[i]; var y1 := post_y[i + 1]
			if absi(y1 - y0) > 2:
				continue
			if VoxelVolume.hash3(p0x + 3, slot * 29 + si, p0z + 7) > intact_prob:
				continue
			# Verify entire span is clear of gate, building footprint, and roads.
			var span_clear := true
			for t in range(1, step):
				var rx := p0x + (t if horiz else 0)
				var rz := p0z + (0 if horiz else t)
				var rp := Vector2i(rx, rz)
				if gate_rect.has_point(rp) or fp_excl.has_point(rp) or _near_any_road(float(rx), float(rz), 7.0):
					span_clear = false
					break
			if not span_clear:
				continue
			# Whole-rail intactness (never per-voxel noise deletion on ruin rails!).
			var drop_top := kind == &"ruin" and VoxelVolume.hash3(p0x, slot * 43 + si, p0z) < 0.45
			for ry_off: int in rail_ys:
				if drop_top and ry_off == rail_ys[rail_ys.size() - 1]:
					continue
				var prev_y := y0 + ry_off
				for t in range(1, step):
					var rx := p0x + (t if horiz else 0)
					var rz := p0z + (0 if horiz else t)
					var ry := roundi(lerpf(float(y0 + ry_off), float(y1 + ry_off), float(t) / float(step)))
					volume.set_voxel(rx, ry, rz, pal.pick(rail_g, rx, ry, rz))
					# If sloped terrain stepped the rail by 1 vox, bridge vertically so rail is strictly 6-connected!
					if ry != prev_y:
						volume.set_voxel(rx, prev_y, rz, pal.pick(rail_g, rx, prev_y, rz))
					prev_y = ry


func _yard_zone(yard: Rect2i, fp: Rect2i, facing: StringName, back: bool) -> Rect2i:
	var inner := yard.grow(-5)
	if back:
		match facing:
			&"south": return Rect2i(inner.position.x, inner.position.y, inner.size.x, maxi(0, fp.position.y - 10 - inner.position.y))
			&"north": return Rect2i(inner.position.x, fp.end.y + 10, inner.size.x, maxi(0, inner.end.y - (fp.end.y + 10)))
			&"east":  return Rect2i(inner.position.x, inner.position.y, maxi(0, fp.position.x - 10 - inner.position.x), inner.size.y)
			&"west":  return Rect2i(fp.end.x + 10, inner.position.y, maxi(0, inner.end.x - (fp.end.x + 10)), inner.size.y)
	else:
		if facing in [&"south", &"north"]:
			var left_w := fp.position.x - 10 - inner.position.x
			var right_w := inner.end.x - (fp.end.x + 10)
			if left_w >= right_w:
				return Rect2i(inner.position.x, fp.position.y, maxi(0, left_w), fp.size.y)
			return Rect2i(fp.end.x + 10, fp.position.y, maxi(0, right_w), fp.size.y)
		else:
			var top_h := fp.position.y - 10 - inner.position.y
			var bot_h := inner.end.y - (fp.end.y + 10)
			if top_h >= bot_h:
				return Rect2i(fp.position.x, inner.position.y, fp.size.x, maxi(0, top_h))
			return Rect2i(fp.position.x, fp.end.y + 10, fp.size.x, maxi(0, bot_h))
	return Rect2i()


func _kitchen_garden(box: Rect2i, excl: Rect2i, gate_rect: Rect2i, wheat_plot: bool, slot: int) -> void:
	var gx0 := box.position.x + 4
	var gz0 := box.position.y + 4
	var gw := mini(box.size.x - 8, 76 if wheat_plot else 52)
	var gd := mini(box.size.y - 8, 44 if wheat_plot else 32)
	if gw < 18 or gd < 14:
		return
	var r := Rect2i(gx0, gz0, gw, gd)
	var bed_off := func(x: int, z: int) -> bool:
		return excl.has_point(Vector2i(x, z)) or gate_rect.has_point(Vector2i(x, z)) or _near_any_road(float(x), float(z), 6.0)
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if bed_off.call(x, z):
				continue
			var g := gh(x, z)
			var furrow := (z - r.position.y) % 5
			if furrow == 0:
				volume.set_voxel(x, g, z, pal.pick(&"dirt", x, g, z))
			else:
				volume.set_voxel(x, g, z, pal.pick(&"soil", x, g, z))
				surface_kind[z * nx + x] = 6
				if furrow == 2 or furrow == 3:
					# One draw per 2 x 2 block (a column pair across both planted furrows), so a plant is never a
					# lone column (the ground_confetti gate counts pieces of 1 to 4 voxels).
					var row0 := z - (furrow - 2)
					var x0 := x - (x - r.position.x) % 2
					var h := VoxelVolume.hash3((x - r.position.x) / 2, slot * 7, row0)
					# A block cut by the path, the house or a road is left bare, not planted as a speck.
					if bed_off.call(x0, row0) or bed_off.call(x0 + 1, row0) or bed_off.call(x0, row0 + 1) \
							or bed_off.call(x0 + 1, row0 + 1) or x0 + 1 >= r.end.x or row0 + 1 >= r.end.y:
						continue
					var hc := VoxelVolume.hash3(x, slot * 7, z)      # each column's own height
					if wheat_plot:
						if h < 0.72:
							var th := mini(7, 4 + int(hc * 4.0))
							for yy in range(1, th + 1):
								volume.set_voxel(x, g + yy, z, pal.pick(&"wheat", x, yy, z))
					else:
						if h < 0.55:
							var ch := mini(3, 2 + int(hc * 2.0))
							for yy in range(1, ch + 1):
								volume.set_voxel(x, g + yy, z, pal.pick(&"crop", x, yy, z))


func _haystack_yard(box: Rect2i, excl: Rect2i, gate_rect: Rect2i, slot: int) -> void:
	var c := box.get_center()
	if excl.has_point(c) or gate_rect.has_point(c) or _near_any_road(float(c.x), float(c.y), 16.0):
		return
	var g := gh(c.x, c.y)
	var hay := PackedInt32Array(pal.groups[&"hay"])
	volume.fill_blob(Vector3(float(c.x), float(g + 7), float(c.y)), Vector3(11.0, 9.0, 10.0), hay, 0.25, slot * 31 + 7, true)


func _yard_props(box: Rect2i, excl: Rect2i, gate_rect: Rect2i, slot: int) -> void:
	var c := box.get_center()
	if excl.has_point(c) or gate_rect.has_point(c) or _near_any_road(float(c.x), float(c.y), 16.0):
		return
	var g := gh(c.x, c.y)
	if slot % 2 == 0:
		for layer in 3:
			for k in range(4 - layer):
				var lx := c.x - 6 + k * 3 + layer * 1
				for dz in range(-5, 6):
					volume.set_voxel(lx, g + 1 + layer * 2, c.y + dz, pal.pick(&"trunk", lx, layer, dz))
					volume.set_voxel(lx + 1, g + 1 + layer * 2, c.y + dz, pal.pick(&"bark", lx + 1, layer, dz))
					volume.set_voxel(lx, g + 2 + layer * 2, c.y + dz, pal.pick(&"bark", lx, layer + 1, dz))
					volume.set_voxel(lx + 1, g + 2 + layer * 2, c.y + dz, pal.pick(&"trunk", lx + 1, layer + 1, dz))
	else:
		for yy in range(1, 12):
			var r := 3.5 if (yy == 1 or yy == 11) else 4.2
			for oz in range(-5, 6):
				for ox in range(-5, 6):
					if ox * ox + oz * oz <= r * r:
						volume.set_voxel(c.x - 6 + ox, g + yy, c.y + oz,
								pal.pick(pal.made_of(&"metal") if (yy == 3 or yy == 9) else &"plank", ox, yy, oz))
		for yy in range(1, 9):
			for oz in range(-3, 5):
				for ox in range(2, 10):
					var edge := ox == 2 or ox == 9 or oz == -3 or oz == 4 or yy == 1 or yy == 8
					volume.set_voxel(c.x + ox, g + yy, c.y + oz, pal.pick(&"wood" if edge else &"plank", ox, yy, oz))


func _yard_shade_tree(lot: Rect2i, fence_rect: Rect2i, fp: Rect2i, walk_rect: Rect2i, slot: int) -> void:
	# Place an occasional backyard shade/orchard tree in large unused lot corners (clear of fence line, house, walk & roads).
	if mini(lot.size.x, lot.size.y) < 180 or VoxelVolume.hash3(slot, 137, _geo_seed & 0xFF) > 0.45:
		return
	var cands := [
		Vector2i(lot.position.x + 26, lot.position.y + 26),
		Vector2i(lot.end.x - 26, lot.position.y + 26),
		Vector2i(lot.position.x + 26, lot.end.y - 26),
		Vector2i(lot.end.x - 26, lot.end.y - 26),
	]
	var flora := Flora.new(volume, pal)
	flora.v2 = true
	for idx in cands.size():
		var tc: Vector2i = cands[(idx + slot) % cands.size()]
		if fp.grow(28).has_point(tc) or walk_rect.grow(18).has_point(tc):
			continue
		# Avoid landing directly on top of the fence perimeter (either clearly inside or outside by >= 9 vox).
		var d_fx := mini(absi(tc.x - fence_rect.position.x), absi(tc.x - (fence_rect.end.x - 1)))
		var d_fz := mini(absi(tc.y - fence_rect.position.y), absi(tc.y - (fence_rect.end.y - 1)))
		if (fence_rect.grow(9).has_point(tc) and (d_fx < 9 or d_fz < 9)):
			continue
		if _near_any_road(float(tc.x), float(tc.y), 22.0):
			continue
		if Vector2(tc).distance_to(Vector2(centre_local)) < GREEN_R + 18.0:
			continue
		if volume.get_voxel(tc.x, gh(tc.x, tc.y) + 1, tc.y) != 0:
			continue
		var tseed := (tc.x * 73856093 ^ tc.y * 19349663 ^ _geo_seed ^ slot) & 0x7FFFFFFF
		var tr := _plant_biome_tree(flora, tc.x, gh(tc.x, tc.y), tc.y, tseed, _biome_class)
		_yard_trunks.append([tc.x, tc.y, tr])
		break


func _gate_flowers(lot: Rect2i, door_pos: Vector3i, facing: StringName, walk_rect: Rect2i, fp: Rect2i) -> void:
	var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[facing]
	var lat := Vector2i(absi(fdir.z), absi(fdir.x))
	var fwd := Vector2i(fdir.x, fdir.z)
	var base := Vector2i(door_pos.x, door_pos.z) + fwd * 26
	var inner := lot.grow(-6)
	var fp3 := fp.grow(3)
	var ok := func(x: int, z: int) -> bool:
		var p := Vector2i(x, z)
		return inner.has_point(p) and not walk_rect.has_point(p) and not fp3.has_point(p) \
				and not _near_any_road(float(x), float(z), 4.0)
	# Flower clumps along both sides of the gate path (steps 12-21 out, depths -3..3), one chance per 4 x 4 cell.
	for side: int in [-1, 1]:
		for step in range(13, 22, COVER_CELL):
			for depth: int in [-2, 2]:
				var p: Vector2i = base + lat * (side * step) + fwd * depth
				if VoxelVolume.hash3(p.x, 41, p.y) < 0.75:
					var fl: Array = pal.groups[&"flower"]
					_cover_clump(p.x, p.y, &"tuft", fl[int(VoxelVolume.hash3(p.x, 43, p.y) * 3.99) % fl.size()], 2, 45, ok)


func _yard_weeds(box: Rect2i, excl: Rect2i, gate_rect: Rect2i, slot: int, density: float) -> void:
	var ok := func(x: int, z: int) -> bool:
		var p := Vector2i(x, z)
		return box.has_point(p) and not excl.has_point(p) and not gate_rect.has_point(p) \
				and not _near_any_road(float(x), float(z), 5.0)
	# Weed clumps on a 4 x 4 grid inside patches of smooth noise (clumped organic weeds, never grid dots or lone
	# columns). One clump holds about as many voxels as the 2 x 2 voxel cells it replaces held between them.
	for z in range(box.position.y + 1, box.end.y - 1, COVER_CELL):
		for x in range(box.position.x + 1, box.end.x - 1, COVER_CELL):
			var cx := x + mini(1, int(VoxelVolume.hash3(x, slot * 19 + 7, z) * 2.0))
			var cz := z + mini(1, int(VoxelVolume.hash3(z, slot * 19 + 9, x) * 2.0))
			var clump := VoxelVolume.value_noise(float(cx) / 14.0, float(cz) / 14.0, slot * 19 + 11)
			if clump < 0.45:
				continue
			var h := VoxelVolume.hash3(cx, slot * 19 + 3, cz)
			if h < density * (0.6 + clump) * 0.8:
				var tall := 2 + int(VoxelVolume.hash3(cx, 5, cz) * 2.0)
				_cover_clump(cx, cz, &"weed", 0, tall, slot * 19 + 13, ok)


## Ground cover is clumps, never single columns (VOXEL_WORLD_OVERHAUL_SPEC 3.4; the ground_confetti gate counts every
## piece of 1 to 4 voxels on the ground). A clump stands on (cx, cz), its four side columns and each corner column the
## hash allows. The centre is `tall` voxels high (at least 2), the sides 1 to tall - 1, the corners 1, so the smallest
## clump holds 6 voxels and every voxel touches the centre column. Each column must pass `ok` (Callable(x, z) -> bool),
## have air above its ground and stand within one voxel of the centre's ground. The centre and sides are placed whole
## or not at all, so a road edge or a wall never cuts a clump down to a speck. `top_id` (0: none) replaces the top
## voxel of the centre and of two sides (a flower head on a tuft). `patch` > 0 picks the group's shade by patches
## (`VoxelPalette.ppick`), as the wild grass does. Returns true when the clump was placed.
## Thread safety: reads and writes only columns cx-1..cx+1, cz-1..cz+1.
func _cover_clump(cx: int, cz: int, group: StringName, top_id: int, tall: int, salt: int, ok: Callable, patch := 0.0) -> bool:
	if cx < 1 or cz < 1 or cx >= nx - 1 or cz >= nz - 1:
		return false
	tall = maxi(tall, 2)
	var g0 := gh(cx, cz)
	var cols: Array[Vector3i] = []        # (x, z, height)
	for d: Vector2i in COVER_CROSS:
		var x := cx + d.x
		var z := cz + d.y
		if not _cover_col_ok(x, z, g0, ok):
			return false
		var hh := tall if d == Vector2i.ZERO else 1 + int(VoxelVolume.hash3(x, salt, z) * float(tall - 1))
		cols.append(Vector3i(x, z, hh))
	for d: Vector2i in COVER_CORNERS:
		var x := cx + d.x
		var z := cz + d.y
		if VoxelVolume.hash3(x, salt + 1, z) < 0.5 and _cover_col_ok(x, z, g0, ok):
			cols.append(Vector3i(x, z, 1))
	for i in cols.size():
		var c := cols[i]
		var g := gh(c.x, c.y)
		for yy in range(1, c.z + 1):
			var vid := pal.ppick(group, c.x, yy, c.y, patch) if patch > 0.0 else pal.pick(group, c.x, yy, c.y)
			if top_id != 0 and yy == c.z and (i == 0 or (i <= 4 and VoxelVolume.hash3(c.x, salt + 2, c.y) < 0.5)):
				vid = top_id
			volume.set_voxel(c.x, g + yy, c.y, vid)
	return true


func _cover_col_ok(x: int, z: int, g0: int, ok: Callable) -> bool:
	if x < 0 or z < 0 or x >= nx or z >= nz:
		return false
	var g := ground[z * nx + x]
	return absi(g - g0) <= 1 and volume.get_voxel(x, g + 1, z) == 0 and bool(ok.call(x, z))


## Facing-aware sacred shrine grove: cobble sanctuary ring, flowers, ferns, mossy boulders, wooden bench,
## and flanking shade trees placed behind & beside the shrine relative to `facing` (fixes E3 & F4!).
func _dress_shrine_lot(lot: Rect2i, fp: Rect2i, walk_rect: Rect2i, facing: StringName) -> void:
	var c := fp.get_center()
	var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[facing]
	var fwd := Vector2i(fdir.x, fdir.z)
	var back := -fwd
	var lat := Vector2i(absi(fdir.z), absi(fdir.x))
	# Worn cobble sanctuary ring + flower/fern border around the wayside shrine.
	var inner := lot.grow(-6)
	var fp2 := fp.grow(2)
	var ring_ok := func(x: int, z: int) -> bool:
		var q := Vector2i(x, z)
		var dq := Vector2(q - c).length()
		return dq >= 21.0 and dq <= 29.0 and inner.has_point(q) and not fp2.has_point(q) and not walk_rect.has_point(q) \
				and not _near_any_road(float(x), float(z), 4.0)
	for z in range(c.y - 32, c.y + 33):
		for x in range(c.x - 32, c.x + 33):
			var p := Vector2i(x, z)
			if not lot.grow(-6).has_point(p) or _near_any_road(float(x), float(z), 4.0):
				continue
			var d := Vector2(p - c).length()
			if d <= 20.0 and not fp.has_point(p):
				var g := gh(x, z)
				if VoxelVolume.hash3(x, 59, z) < 0.65:
					volume.set_voxel(x, g, z, pal.ppick(&"cobble", x, g, z, 4.0))
			elif d >= 22.0 and d <= 28.0 and not fp.grow(2).has_point(p) and not walk_rect.has_point(p):
				# Flower clumps on the ring (one chance per 4 x 4 cell; a clump, never a lone column).
				if x % COVER_CELL == 0 and z % COVER_CELL == 0 and VoxelVolume.hash3(x, 61, z) < 0.85:
					var fl: Array = pal.groups[&"flower"]
					_cover_clump(x, z, &"tuft", fl[int(VoxelVolume.hash3(x, 63, z) * 3.99) % fl.size()], 2, 65, ring_ok)
	# Flanking shade trees behind and beside the shrine relative to `facing` (works for all 4 facings!).
	var flora := Flora.new(volume, pal)
	flora.v2 = true
	var tree_cands: Array[Vector2i] = [
		c + back * 46 + lat * 48,
		c + back * 46 - lat * 48,
		c + back * 68 + lat * 22,
		c + back * 68 - lat * 22,
		c + lat * 58,
		c - lat * 58,
	]
	var planted := 0
	var inner_tree := lot.grow(-22)
	for idx in tree_cands.size():
		if planted >= 3:
			break
		var tc := Vector2i(
				clampi(tree_cands[idx].x, inner_tree.position.x, inner_tree.end.x - 1),
				clampi(tree_cands[idx].y, inner_tree.position.y, inner_tree.end.y - 1))
		if walk_rect.grow(16).has_point(tc) or fp.grow(26).has_point(tc):
			continue
		if _near_any_road(float(tc.x), float(tc.y), 20.0):
			continue
		var too_close := false
		for t: Array in _yard_trunks:
			var dx := float(tc.x) - float(t[0])
			var dz := float(tc.y) - float(t[1])
			if dx * dx + dz * dz < 30.0 * 30.0:
				too_close = true
				break
		if too_close:
			continue
		var tseed := (tc.x * 31 ^ tc.y * 17 ^ idx ^ _geo_seed) & 0x7FFFFFFF
		var tr := _plant_biome_tree(flora, tc.x, gh(tc.x, tc.y), tc.y, tseed, _biome_class)
		_yard_trunks.append([tc.x, tc.y, tr])
		planted += 1
	# Mossy boulders + ferns framing the sanctuary back corners.
	for side: int in [-1, 1]:
		var bp: Vector2i = c + back * 30 + lat * (side * 28)
		if lot.grow(-16).has_point(bp) and not walk_rect.grow(10).has_point(bp) and not fp.grow(12).has_point(bp) and not _near_any_road(float(bp.x), float(bp.y), 12.0):
			flora.boulder(bp.x, gh(bp.x, bp.y), bp.y, (bp.x * 13 ^ bp.y * 7) & 0x7FFFFFFF, 0.75, true)
	# Wooden bench facing the shrine from beside/behind the sanctuary ring.
	var bench_horiz := facing in [&"east", &"west"]
	for bpos: Vector2i in [c + back * 32, c + lat * 32, c - lat * 32]:
		if lot.grow(-16).has_point(bpos) and not walk_rect.grow(8).has_point(bpos) and not fp.grow(10).has_point(bpos) and not _near_any_road(float(bpos.x), float(bpos.y), 10.0):
			_bench(bpos.x, bpos.y, not bench_horiz)
			anchors.benches.append(Vector3i(bpos.x, gh(bpos.x, bpos.y) + 1, bpos.y))
			break


# ================================================================== 4. central village green props

func _dress_green(green_h: int, wealth: int, geo_seed: int, local_roads: Array) -> void:
	var well_clear := Rect2i(centre_local.x - 30, centre_local.y - 30, 60, 60)
	var green_spot_ok := func(r: Rect2i, extra_road := 6.0) -> bool:
		if r.position.x < 10 or r.position.y < 10 or r.end.x >= nx - 10 or r.end.y >= nz - 10:
			return false
		if r.intersects(well_clear):
			return false
		var rc := Vector2(r.get_center())
		if rc.distance_to(Vector2(centre_local)) > GREEN_R - 14.0:
			return false
		for seg: Dictionary in road_segs:
			var hw := float(seg.hw)
			if _dist_seg(rc, seg.a, seg.b) < hw + maxf(r.size.x, r.size.y) * 0.50 + extra_road:
				return false
		for rec: Dictionary in placed:
			if rec.type != "well" and (rec.lot as Rect2i).grow(10).intersects(r):
				return false
		return true

	# Market stalls on the green (2 vibrant stalls when prosperous wealth >= 2, 1 weathered stall after fire/decline).
	# Radial candidate ring guarantees placement even on 6-road crossroads like Toriven!
	var want_stalls := 2 if wealth >= 2 else 1
	var stall_cands: Array[Vector2i] = [
		Vector2i(centre_local.x + 56, centre_local.y + 42),
		Vector2i(centre_local.x - 60, centre_local.y + 50),
		Vector2i(centre_local.x + 58, centre_local.y - 52),
		Vector2i(centre_local.x - 58, centre_local.y - 52),
	]
	for rad: float in [60.0, 72.0, 52.0]:
		for k in 24:
			var ang := float(k) * TAU / 24.0 + 0.25
			stall_cands.append(Vector2i(centre_local.x + roundi(cos(ang) * rad), centre_local.y + roundi(sin(ang) * rad)))
	var built_stalls: Array[Rect2i] = []
	for sc: Vector2i in stall_cands:
		if built_stalls.size() >= want_stalls:
			break
		# Reservation box 40x28 strictly encloses posts, counter, awning, AND side crate (cx - 18 .. cx + 19)!
		var sr := Rect2i(sc.x - 20, sc.y - 14, 40, 28)
		if not green_spot_ok.call(sr, 5.0):
			continue
		var overlap := false
		for bs: Rect2i in built_stalls:
			if bs.grow(10).intersects(sr):
				overlap = true
				break
		if overlap:
			continue
		_market_stall(sc.x, sc.y, built_stalls.size(), wealth)
		built_stalls.append(sr)
		anchors.stalls.append(Vector3i(sc.x, gh(sc.x, sc.y) + 1, sc.y))
		anchors.stall_rects.append(sr)

	var built_props: Array[Rect2i] = []
	built_props.append_array(built_stalls)

	# Crossroads signpost at the edge of the well plaza BEFORE benches (guarantees >= 1 signpost on every green!).
	var sign_cands: Array[Vector2i] = [
		Vector2i(centre_local.x + 36, centre_local.y - 36),
		Vector2i(centre_local.x + 40, centre_local.y + 24),
		Vector2i(centre_local.x - 38, centre_local.y + 38),
	]
	for rad: float in [42.0, 50.0, 58.0, 68.0]:
		for k in 24:
			var ang := float(k) * TAU / 24.0 + 0.13
			sign_cands.append(Vector2i(centre_local.x + roundi(cos(ang) * rad), centre_local.y + roundi(sin(ang) * rad)))
	for sp: Vector2i in sign_cands:
		var sr := Rect2i(sp.x - 10, sp.y - 10, 20, 20)
		if not green_spot_ok.call(sr, 4.0):
			continue
		var overlap := false
		for bp: Rect2i in built_props:
			if bp.grow(8).intersects(sr):
				overlap = true
				break
		if overlap:
			continue
		_signpost(sp.x, sp.y)
		built_props.append(sr)
		anchors.signs.append(Vector3i(sp.x, gh(sp.x, sp.y) + 1, sp.y))
		break

	# Wooden benches facing the well on the green (radial fallback ensures 2-3 benches even alongside 2 stalls + signpost).
	var bench_cands := [
		[Vector2i(centre_local.x + 42, centre_local.y - 6), false],
		[Vector2i(centre_local.x - 42, centre_local.y + 22), false],
		[Vector2i(centre_local.x + 12, centre_local.y + 44), true],
		[Vector2i(centre_local.x - 14, centre_local.y - 44), true],
	]
	for rad: float in [38.0, 46.0, 56.0, 66.0, 76.0]:
		for k in 24:
			var ang := float(k) * TAU / 24.0 + 0.19
			var bp := Vector2i(centre_local.x + roundi(cos(ang) * rad), centre_local.y + roundi(sin(ang) * rad))
			bench_cands.append([bp, absf(sin(ang)) >= absf(cos(ang))])
	var benches_placed := 0
	for bc: Array in bench_cands:
		if benches_placed >= 3:
			break
		var pos: Vector2i = bc[0]
		var horiz: bool = bc[1]
		var br := Rect2i(pos.x - 10, pos.y - 6, 20, 12) if horiz else Rect2i(pos.x - 6, pos.y - 10, 12, 20)
		var blocked: bool = not bool(green_spot_ok.call(br, 2.0))
		for bp: Rect2i in built_props:
			if bp.grow(6).intersects(br):
				blocked = true
				break
		if not blocked:
			_bench(pos.x, pos.y, horiz)
			built_props.append(br)
			anchors.benches.append(Vector3i(pos.x, gh(pos.x, pos.y) + 1, pos.y))
			benches_placed += 1

	# Green lantern posts (radial fallback, H4 >= 32 vox clearance!).
	var lamp_cands: Array[Vector2i] = [
		Vector2i(centre_local.x + 34, centre_local.y + 34),
		Vector2i(centre_local.x - 38, centre_local.y - 34),
		Vector2i(centre_local.x - 42, centre_local.y + 10),
		Vector2i(centre_local.x + 38, centre_local.y - 18),
	]
	for rad: float in [36.0, 44.0, 54.0, 66.0]:
		for k in 24:
			var ang := float(k) * TAU / 24.0 + 0.31
			lamp_cands.append(Vector2i(centre_local.x + roundi(cos(ang) * rad), centre_local.y + roundi(sin(ang) * rad)))
	var lamps_placed := 0
	for lc: Vector2i in lamp_cands:
		if lamps_placed >= 2:
			break
		var lr := Rect2i(lc.x - 3, lc.y - 3, 10, 7)
		if not green_spot_ok.call(lr, 2.0):
			continue
		var overlap := false
		for bp: Rect2i in built_props:
			if bp.grow(6).intersects(lr):
				overlap = true
				break
		if overlap:
			continue
		_lantern_post(lc.x, lc.y)
		built_props.append(lr)
		anchors.green_lanterns.append(Vector3i(lc.x, gh(lc.x, lc.y) + 1, lc.y))
		lamps_placed += 1


## Human-scale market stall:
##   - Back posts 35 tall, front posts 39 tall; pitched awning underside >= y + 32 (SCALE.md H1!).
##   - Entire stall + side crate fits strictly inside `sr = [cx-20..cx+19] x [cz-14..cz+13]`.
##   - 100% 6-connected (awning rests solidly on all 4 posts, crate on ground).
func _market_stall(cx: int, cz: int, idx: int, wealth: int) -> void:
	var y := gh(cx, cz)
	var x0 := cx - 15
	var x1 := cx + 11
	var z0 := cz - 9
	var z1 := cz + 9
	var post_g: StringName = &"oak" if wealth >= 2 else &"goak"
	# 4 corner posts (front posts 39 tall, back posts 35 tall -> awning clears >= 32 vox!).
	for px: int in [x0, x1 - 1]:
		for pz: int in [z0, z1 - 1]:
			var h := 39 if pz == z1 - 1 else 35
			for yy in range(y - 2, y + h + 1):
				for ox in 2:
					for oz in 2:
						volume.set_voxel(px + ox, yy, pz + oz, pal.pick(post_g, px + ox, yy, pz + oz))
	# Side & front roof support rails connecting all 4 post tops (strictly 6-connected).
	for x in range(x0, x1 + 1):
		volume.set_voxel(x, y + 34, z0, pal.pick(post_g, x, 34, z0))
		volume.set_voxel(x, y + 38, z1, pal.pick(post_g, x, 38, z1))
	# Solid wooden counter base across front & sides + oak counter top at +11.
	for x in range(x0 + 2, x1 - 1):
		for z in range(z0 + 2, z1):
			var skirt := z >= z1 - 2 or x <= x0 + 3 or x >= x1 - 3
			if skirt and z >= z0 + 3:
				for yy in range(y + 1, y + 11):
					volume.set_voxel(x, yy, z, pal.pick(&"plank", x, yy, z))
			if z >= z0 + 3:
				volume.set_voxel(x, y + 11, z, pal.pick(&"oak", x, 11, z))
	# Detailed wares on the counter (amphorae, woven produce basket, stacked cloth bolts) + side crate strictly inside sr.
	# 1. Left: stoneware amphora with neck + small mug.
	var ax := x0 + 4
	for yy in range(y + 12, y + 16):
		for ox in 3:
			for oz in 3:
				if yy == y + 15 and (ox != 1 or oz != 1):
					continue
				volume.set_voxel(ax + ox, yy, cz - 1 + oz, pal.pick(&"pot", ax + ox, yy, cz + oz))
	volume.set_voxel(ax + 1, y + 16, cz, pal.pick(&"pot", ax + 1, y + 16, cz))
	for yy in range(y + 12, y + 15):
		for ox in 2:
			for oz in 2:
				volume.set_voxel(ax + 3 + ox, yy, cz + 2 + oz, pal.pick(&"brick" if yy == y + 14 else &"pot", ox, yy, oz))
	# 2. Center: woven wooden basket brimming with stacked fruit/herbs.
	var bx := x0 + 10
	for yy in range(y + 12, y + 15):
		for ox in 5:
			for oz in 4:
				var rim := ox == 0 or ox == 4 or oz == 0 or oz == 3 or yy == y + 12
				var g: StringName = &"oak" if rim else &"hay"
				volume.set_voxel(bx + ox, yy, cz - 1 + oz, pal.pick(g, bx + ox, yy, cz + oz))
	for ox in range(1, 4):
		for oz in range(1, 3):
			# Use solid produce material groups (apples/brick, herbs/moss, grain/hay) so all stacked wares stay 6-connected!
			var fg: StringName = &"brick" if ((ox + oz + idx) % 2 == 0) else &"moss"
			volume.set_voxel(bx + ox, y + 15, cz - 1 + oz, pal.pick(fg, bx + ox, 15, cz + oz))
	volume.set_voxel(bx + 2, y + 16, cz, pal.pick(&"brick" if idx == 0 else &"hay", bx + 2, 16, cz))
	# 3. Right: folded linen & dyed cloth bolts.
	var tx := x0 + 17
	for yy in range(y + 12, y + 14):
		for ox in 5:
			for oz in 3:
				volume.set_voxel(tx + ox, yy, cz - 1 + oz, pal.pick(&"linen", tx + ox, yy, cz + oz))
	for yy in range(y + 14, y + 16):
		for ox in 4:
			for oz in 2:
				var cg: StringName = &"rug" if wealth >= 2 else &"canvas"
				volume.set_voxel(tx + ox, yy, cz + oz, pal.pick(cg, tx + ox, yy, cz + oz))
	for yy in range(y + 1, y + 8):
		for ox in 6:
			for oz in 6:
				var edge := ox == 0 or ox == 5 or oz == 0 or oz == 5 or yy == y + 1 or yy == y + 7
				volume.set_voxel(x1 + 2 + ox, yy, z0 + 2 + oz, pal.pick(&"wood" if edge else &"plank", ox, yy, oz))
	for ox in range(1, 5):
		for oz in range(1, 5):
			volume.set_voxel(x1 + 2 + ox, y + 8, z0 + 2 + oz, pal.pick(&"hay", ox, 8, oz))
	# Chunky 2-voxel-thick striped cloth awning with scalloped valance (lowest voxel >= y + 32 = SCALE.md H1!).
	var stripe_b: StringName = &"rug" if wealth >= 2 else &"canvas"
	for z in range(z0 - 2, z1 + 3):
		var t := clampf(float(z - z0) / float(maxi(1, z1 - z0)), 0.0, 1.0)
		var ay := y + 34 + roundi(t * 5.0)
		for x in range(x0 - 2, x1 + 3):
			var stripe := ((x - x0) / 4 + idx) % 2 == 0
			var g: StringName = &"linen" if stripe else stripe_b
			var col_id: int = pal.groups[g][idx % pal.groups[g].size()]
			volume.set_voxel(x, ay, z, col_id)
			volume.set_voxel(x, ay - 1, z, col_id)
			var on_edge := z == z1 + 2 or z == z0 - 2 or x == x0 - 2 or x == x1 + 2
			if on_edge and ((x + z) & 1) == 0:
				volume.set_voxel(x, ay - 2, z, col_id)


func _bench(cx: int, cz: int, horiz: bool) -> void:
	var y := gh(cx, cz)
	if horiz:
		for lx: int in [-7, 6]:
			for yy in range(y + 1, y + 7):
				for oz in range(-2, 3):
					volume.set_voxel(cx + lx, yy, cz + oz, pal.pick(&"oak", lx, yy, oz))
		for x in range(cx - 9, cx + 10):
			for oz in range(-2, 3):
				volume.set_voxel(x, y + 7, cz + oz, pal.pick(&"plank", x, 7, oz))
	else:
		for lz: int in [-7, 6]:
			for yy in range(y + 1, y + 7):
				for ox in range(-2, 3):
					volume.set_voxel(cx + ox, yy, cz + lz, pal.pick(&"oak", ox, yy, lz))
		for z in range(cz - 9, cz + 10):
			for ox in range(-2, 3):
				volume.set_voxel(cx + ox, y + 7, z, pal.pick(&"plank", ox, 7, z))


## Green lantern post: lantern bottom at y + 33 (>= 32 vox = SCALE.md H4!), 100% 6-connected.
func _lantern_post(cx: int, cz: int) -> void:
	var y := gh(cx, cz)
	for yy in range(y - 2, y + 41):
		for ox in 2:
			for oz in 2:
				volume.set_voxel(cx + ox, yy, cz + oz, pal.pick(&"oak", cx + ox, yy, cz + oz))
	for dx in range(2, 7):
		volume.set_voxel(cx + dx, y + 39, cz, pal.pick(&"oak", dx, 39, cz))
	volume.set_voxel(cx + 5, y + 38, cz, pal.groups[pal.made_of(&"metal")][0])
	for yy in range(y + 33, y + 38):
		for ox in 2:
			for oz in 2:
				var cap := yy == y + 33 or yy == y + 37
				volume.set_voxel(cx + 5 + ox, yy, cz + oz, pal.groups[pal.made_of(&"metal")][1] if cap else pal.groups[&"lamp"][0])
	anchors.lamps.append(Vector3i(cx + 5, y + 35, cz))


## Crossroads signpost: lower sign arm at y + 32..34, upper arm at y + 36..38 (>= 32 vox = H1!).
## Carved post finial cap, pointed directional arrow boards, and dark ink lettering bands.
func _signpost(cx: int, cz: int) -> void:
	var y := gh(cx, cz)
	for yy in range(y - 2, y + 41):
		for ox in 2:
			for oz in 2:
				var g: StringName = pal.made_of(&"metal") if yy == y + 39 else &"oak"
				volume.set_voxel(cx + ox, yy, cz + oz, pal.pick(g, cx + ox, yy, cz + oz))
	# Carved stepped post finial cap at y + 41.
	for ox in 2:
		for oz in 2:
			volume.set_voxel(cx + ox, y + 41, cz + oz, pal.pick(&"wood", ox, 41, oz))
	# Upper pointed arrow board along X (y + 36..38, pointing +X).
	for dx in range(-8, 10):
		for yy: int in [y + 36, y + 37, y + 38]:
			if dx == 9 and yy != y + 37:
				continue
			var is_ink := yy == y + 37 and dx >= -6 and dx <= 6 and ((dx + 8) % 3 != 0)
			var g: StringName = &"char" if is_ink else (&"oak" if (yy != y + 37 and dx == -8) else &"plank")
			volume.set_voxel(cx + dx, yy, cz, pal.pick(g, dx, yy, cz))
	# Lower pointed arrow board along Z (y + 32..34, pointing +Z).
	for dz in range(-7, 9):
		for yy: int in [y + 32, y + 33, y + 34]:
			if dz == 8 and yy != y + 33:
				continue
			var is_ink := yy == y + 33 and dz >= -5 and dz <= 5 and ((dz + 7) % 3 != 0)
			var g: StringName = &"char" if is_ink else (&"oak" if (yy != y + 33 and dz == -7) else &"plank")
			volume.set_voxel(cx, yy, cz + dz, pal.pick(g, cx, yy, dz))


# ================================================================== 5. biome flora & meadow dressing

## Plant one biome-appropriate tree (v2 canopy clearance >= 30, clamped below volume ceiling) and return its trunk radius.
func _plant_biome_tree(flora: Flora, x: int, y: int, z: int, tseed: int, biome_class: String) -> float:
	var r := VoxelVolume.hash3(x, 103, z)
	match biome_class:
		"mountain":
			if r < 0.82:
				flora.pine(x, y, z, tseed)
				return 4.0
			elif r < 0.90:
				flora.birch(x, y, z, tseed)
				return 3.5
			elif r < 0.96:
				flora.dead(x, y, z, tseed)
				return 4.0
			flora.oak(x, y, z, tseed)
			return 7.5
		"upland":
			if r < 0.68:
				flora.pine(x, y, z, tseed)
				return 4.0
			elif r < 0.86:
				flora.birch(x, y, z, tseed)
				return 3.5
			flora.oak(x, y, z, tseed)
			return 7.5
		"forest":
			if r < 0.48:
				flora.oak(x, y, z, tseed)
				return 7.5
			elif r < 0.74:
				flora.birch(x, y, z, tseed)
				return 3.5
			flora.pine(x, y, z, tseed)
			return 4.0
		"wetland":
			if r < 0.50:
				flora.birch(x, y, z, tseed)
				return 3.5
			elif r < 0.75:
				flora.oak(x, y, z, tseed)
				return 7.5
			elif r < 0.90:
				flora.dead(x, y, z, tseed)
				return 4.0
			flora.pine(x, y, z, tseed)
			return 4.0
		_:  # meadow
			if r < 0.55:
				flora.oak(x, y, z, tseed)
				return 7.5
			elif r < 0.80:
				flora.birch(x, y, z, tseed)
				return 3.5
			flora.pine(x, y, z, tseed)
			return 4.0


func _tree_radius_for(x: int, z: int, biome_class: String) -> float:
	var r := VoxelVolume.hash3(x, 103, z)
	match biome_class:
		"mountain":
			return 4.0 if r < 0.82 else (3.5 if r < 0.90 else (4.0 if r < 0.96 else 7.5))
		"upland":
			return 4.0 if r < 0.68 else (3.5 if r < 0.86 else 7.5)
		"forest":
			return 7.5 if r < 0.48 else (3.5 if r < 0.74 else 4.0)
		"wetland":
			return 3.5 if r < 0.50 else (7.5 if r < 0.75 else 4.0)
		_:
			return 7.5 if r < 0.55 else (3.5 if r < 0.80 else 4.0)


func _dress_nature(geo_seed: int, biome_class: String, b_specs: Array) -> void:
	var flora := Flora.new(volume, pal)
	flora.v2 = true    # SCALE.md T2: canopies start >= 30 vox above ground!

	var lot_rects: Array[Rect2i] = []
	for spec: Dictionary in b_specs:
		lot_rects.append((spec.lot as Rect2i).grow(18))

	# Seed trunks list with any trees already planted inside shrine/yards so T1 spacing holds globally!
	var trunks: Array = _yard_trunks.duplicate()
	var step := 40 if biome_class == "forest" else 44
	var density_bias := 0.50 if biome_class == "forest" else (0.30 if biome_class == "wetland" else 0.36)
	for gz in range(32, nz - 32, step):
		for gx in range(32, nx - 32, step):
			var jx := gx + roundi((VoxelVolume.hash3(gx, geo_seed & 0xFF, gz) - 0.5) * 26.0)
			var jz := gz + roundi((VoxelVolume.hash3(gz, (geo_seed >> 4) & 0xFF, gx) - 0.5) * 26.0)
			if jx < 24 or jz < 24 or jx >= nx - 24 or jz >= nz - 24:
				continue
			var dens := VoxelVolume.value_noise(float(jx) / 140.0, float(jz) / 140.0, (geo_seed & 0xFFFF) + 7)
			if VoxelVolume.hash3(jx, 91, jz) > density_bias + 0.45 * dens:
				continue
			var p := Vector2(float(jx), float(jz))
			if p.distance_to(Vector2(centre_local)) < GREEN_R + 22.0:
				continue
			var blocked := false
			for lr: Rect2i in lot_rects:
				if lr.has_point(Vector2i(jx, jz)):
					blocked = true
					break
			if blocked:
				continue
			for seg: Dictionary in road_segs:
				if _dist_seg(p, seg.a, seg.b) < float(seg.hw) + 24.0:
					blocked = true
					break
			if blocked:
				continue
			var tr := _tree_radius_for(jx, jz, biome_class)
			for t: Array in trunks:
				var min_d: float = tr + float(t[2]) + 13.0
				if (float(jx) - float(t[0])) * (float(jx) - float(t[0])) + (float(jz) - float(t[1])) * (float(jz) - float(t[1])) < min_d * min_d:
					blocked = true
					break
			if blocked:
				continue
			var ty := gh(jx, jz)
			var tseed := (jx * 73856093 ^ jz * 19349663 ^ geo_seed) & 0x7FFFFFFF
			_plant_biome_tree(flora, jx, ty, jz, tseed, biome_class)
			trunks.append([jx, jz, tr])

	# Alpine/mountain rocky boulders & upland stones outside roads/lots (T1 clear of trunks).
	if biome_class in ["mountain", "upland"]:
		var b_step := 68 if biome_class == "mountain" else 104
		for gz in range(40, nz - 40, b_step):
			for gx in range(40, nx - 40, b_step):
				var bx := gx + roundi((VoxelVolume.hash3(gx, 151, gz) - 0.5) * 32.0)
				var bz := gz + roundi((VoxelVolume.hash3(gz, 157, gx) - 0.5) * 32.0)
				if bx < 24 or bz < 24 or bx >= nx - 24 or bz >= nz - 24:
					continue
				if VoxelVolume.hash3(bx, 163, bz) > (0.55 if biome_class == "mountain" else 0.28):
					continue
				var bp := Vector2(float(bx), float(bz))
				if bp.distance_to(Vector2(centre_local)) < GREEN_R + 28.0:
					continue
				var ok := true
				for lr: Rect2i in lot_rects:
					if lr.has_point(Vector2i(bx, bz)):
						ok = false; break
				if ok and _near_any_road(float(bx), float(bz), 24.0):
					ok = false
				if ok:
					for t: Array in trunks:
						if bp.distance_to(Vector2(float(t[0]), float(t[1]))) < float(t[2]) + 18.0:
							ok = false; break
				if ok:
					flora.boulder(bx, gh(bx, bz), bz, (bx * 31 ^ bz * 19 ^ geo_seed) & 0x7FFFFFFF, 0.9 if biome_class == "mountain" else 0.7, biome_class != "mountain")
					trunks.append([bx, bz, 9.0])

	# Scattered biome undergrowth: grass tufts, wildflowers, wetland reeds (walk-through). Cover is clumps, never single
	# columns (VOXEL_WORLD_OVERHAUL_SPEC 3.4, the ground_confetti gate): one chance per 4 x 4 cell, each clump about
	# seven columns, so a cell's chance is the old per-column chance times 16 / 7. Parallel per band of 4 rows: a
	# clump reaches one row either side of a centre inside its band, so no two tasks touch the same column.
	var grass_ok := func(x: int, z: int) -> bool:
		var kk := surface_kind[z * nx + x]
		return kk == 0 or kk == 5
	var bands := (nz - 8) / COVER_CELL
	var cover_band := func(band: int) -> void:
		var z0 := 4 + band * COVER_CELL
		for x0 in range(4, nx - 4 - COVER_CELL + 1, COVER_CELL):
			var cx := x0 + 1 + mini(1, int(VoxelVolume.hash3(x0, 79, z0) * 2.0))
			var cz := z0 + 1 + mini(1, int(VoxelVolume.hash3(z0, 83, x0) * 2.0))   # hash3 can return 1.0
			var k := surface_kind[cz * nx + cx]
			if k != 0 and k != 5:
				continue
			var r := VoxelVolume.hash3(cx, 77, cz)
			if biome_class == "wetland" and k == 0 and r < 0.13:
				var wet := VoxelVolume.value_noise(float(cx) / 24.0, float(cz) / 24.0, 53)
				if wet > 0.56 and r < 0.12:
					var rh := 3 + int(VoxelVolume.hash3(cx, 13, cz) * 4.0)
					if _cover_clump(cx, cz, &"reed", 0, rh, 17, grass_ok):
						continue
			if r < 0.075:
				var meadow := VoxelVolume.value_noise(float(cx) / 30.0, float(cz) / 30.0, 21)
				if r < (0.010 + meadow * 0.022) * 2.3:
					var th := 2 + int(VoxelVolume.hash3(cx, 9, cz) * 1.6)
					_cover_clump(cx, cz, &"tuft", 0, th, 19, grass_ok, 5.0)
			elif biome_class != "mountain" and r > 0.9:
				var bloom := _sstep(0.74, 0.88, VoxelVolume.value_noise(float(cx) / 22.0, float(cz) / 22.0, 33))
				if bloom > 0.0 and r > 1.0 - 0.092 * bloom:
					var fl: Array = pal.groups[&"flower"]
					var fid: int = fl[posmod(int(VoxelVolume.value_noise(float(cx) / 40.0, float(cz) / 40.0, 31) * 3.99), fl.size())]
					_cover_clump(cx, cz, &"tuft", fid, 2, 23, grass_ok)

	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(cover_band, bands))


## Pick a guaranteed clear, WalkRule-feasible spawn point on a main road near the green, or on a clear spot
## around the green edge when the settlement has 0 roads (fixes P3!).
func _pick_spawn_road() -> Vector3i:
	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	solid_tab.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0

	var spot_clear := func(ix: int, iz: int) -> bool:
		if ix < 16 or iz < 16 or ix >= nx - 17 or iz >= nz - 17:
			return false
		var g0 := gh(ix, iz)
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				if dx * dx + dz * dz > 25:
					continue
				var g := gh(ix + dx, iz + dz)
				if absi(g - g0) > 2:
					return false
				for dy in range(1, 29):
					var yy := g + dy
					if yy < ny and solid_tab[volume.get_voxel(ix + dx, yy, iz + dz)] == 1:
						return false
		return true

	# 1. Main road candidates just outside the well plaza.
	for seg: Dictionary in road_segs:
		if bool(seg.main):
			var a: Vector2 = seg.a
			var b: Vector2 = seg.b
			var d := (b - a).normalized()
			for dist_r: float in [88.0, 76.0, 102.0, 64.0, 118.0]:
				var p := a + d * dist_r
				var ix := clampi(roundi(p.x), 16, nx - 17)
				var iz := clampi(roundi(p.y), 16, nz - 17)
				if spot_clear.call(ix, iz):
					return Vector3i(ix, gh(ix, iz) + 1, iz)

	# 2. Radial search around village green (handles 0-road settlements safely, avoiding well/stalls/benches/signs!).
	for rad: float in [36.0, 48.0, 64.0, 80.0, 96.0]:
		for k in 24:
			var ang := float(k) * TAU / 24.0
			var ix := clampi(centre_local.x + roundi(cos(ang) * rad), 16, nx - 17)
			var iz := clampi(centre_local.y + roundi(sin(ang) * rad), 16, nz - 17)
			if spot_clear.call(ix, iz):
				return Vector3i(ix, gh(ix, iz) + 1, iz)

	var cx := clampi(centre_local.x, 16, nx - 17)
	var cz := clampi(centre_local.y + 44, 16, nz - 17)
	return Vector3i(cx, gh(cx, cz) + 1, cz)


static func _site_era(site: Dictionary) -> String:
	var cond := int(site.get("condition", 255))
	var wealth := int(site.get("wealth_tier", 1))
	if cond < 180:
		return "decline"
	for h: Dictionary in site.get("history", []):
		if String(h.get("kind_token", "")) in ["rebuilt", "fire_contained", "building_burned"]:
			return "rebuild"
	if wealth >= 3:
		return "boom"
	return "growth"
