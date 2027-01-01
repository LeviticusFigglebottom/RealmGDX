extends SceneTree
## Gates for the paged valley (docs/slice/b1/PAGING.md, docs/slice/b1/PLAN_WORLD.md):
##   0 Belorgard is frozen: its field digest with the region on is the one it has with the region off;
##   1 the native kernels give the GDScript's design grids (every float bit), cells, meshes and collision heights;
##   2 seams: every open page's cells along all four sides and at all four corners equal the strips its neighbours
##     compute without it; the design on a border line is the same from both sides; the collision floors of every
##     pair of neighbours meet exactly, Belorgard's four sides and four corners included; roads and the river cross
##     page borders without a step;
##   3 the plan is honoured: hamlet pads are level, the river never rises downstream, its water never floats above its
##     bed nor stands above its banks, the bounds are closed by a rise and every highroad leaves through a pass;
##   4 in a live valley: the fence holds until the ground is live, blocks load, unload and load again, nothing leaks.
## godot --headless --path game --script res://world/region/tests/test_region_pages.gd [-- quick=1]
## quick=1 builds Belorgard's eight neighbours and four outer pages instead of every page (the default without the kernel).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const D := preload("res://world/region/region_design.gd")
const Water := preload("res://world/region/region_water.gd")
const SIDES: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]

var fails := 0
var rg: RegionPager
var bel: VoxelTerrainField
var _strips := {}                       # [page, side] -> a lone strip


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## The strip of `page`'s own cells along `side`, computed without building the page (cached).
func _lone(page: Vector2i, side: Vector2i) -> Array:
	var key := [page, side]
	if not _strips.has(key):
		if page == Vector2i.ZERO:
			_strips[key] = RegionPager._strip_of(bel, side)
		else:
			var f := RegionPageField.new()
			f.setup_page(rg.design, page, rg.seed_val, rg.use_native)
			f.high_priority = true
			_strips[key] = f.border_strip(side)
	return _strips[key]


func _page_with_borders(p: Vector2i, use_native: bool) -> RegionPageField:
	var f := RegionPageField.new()
	f.setup_page(rg.design, p, rg.seed_val, use_native)
	f.high_priority = true
	for side in SIDES:
		var q := p + side
		if q == Vector2i.ZERO or q in rg.open_pages:
			f.border[side] = _lone(q, -side)
	RegionPager.close_corners(f.border)
	return f


static func _bytes(a: Variant) -> PackedByteArray:
	return (a as PackedFloat32Array).to_byte_array() if a is PackedFloat32Array else (a as PackedByteArray)


func _run() -> void:
	var quick := false
	for a: String in OS.get_cmdline_user_args():
		if a == "quick=1":
			quick = true
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	rg = vw.region
	_ok(rg != null, "region opened")
	if rg == null:
		quit(1)
		return
	bel = vw.landscape.voxel_field
	var design := rg.design
	print("     prepare %d ms (design %d ms), plan half %.0f m, pages %d..%d, %d open, playable %s, native %s" % [int(rg.stats["prepare_ms"]), design.setup_ms, design.half, design.page_min, design.page_max, rg.open_pages.size(), design.playable(), design.native != null])
	# ---- 0 Belorgard frozen
	# Belorgard prepared again on its own, no region: the same field, cell for cell. (A fixed golden value went stale
	# each time integration changed Belorgard's landscape; load_digest_probe against integration is the outside check.)
	var alone := ValleyLandscapeBuilder.new()
	alone.prepare(rg.seed_val, vw.landscape.biome_id, true)
	_ok(alone.voxel_field != null and bel.digest() == alone.voxel_field.digest(), "Belorgard's field digest with the region on equals Belorgard built alone (%s)" % bel.digest())
	# The field cache shipped in the package (core/shipped_cache.gd) is keyed by what the field holds: with the region
	# on and off Belorgard names the same shipped file, and its cells are the ones a fresh build computes. A user cache
	# left by an earlier run is read before the shipped file (VoxelTerrainField.build), so whether this run READ the
	# shipped copy depends on the machine; the check therefore reads the shipped file itself and compares its cells.
	var shipped_on := bool(bel.build_steps.get("shipped", false))
	var shipped_off := bool(alone.voxel_field.build_steps.get("shipped", false))
	var had_nf := OS.get_environment("REALM_NO_FIELD_CACHE")
	var had_ns := OS.get_environment("REALM_NO_SHIPPED_CACHE")
	OS.set_environment("REALM_NO_FIELD_CACHE", "1")
	OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
	var fresh := ValleyLandscapeBuilder.new()
	fresh.prepare(rg.seed_val, vw.landscape.biome_id, true)
	OS.set_environment("REALM_NO_FIELD_CACHE", had_nf)
	OS.set_environment("REALM_NO_SHIPPED_CACHE", had_ns)
	var want_ship := had_nf == "" and had_ns == "" and FileAccess.file_exists("res://shipped_cache/manifest.json") and rg.seed_val == 1
	var ship_path := (preload("res://core/shipped_cache.gd")).find("field", bel.ship_identity) if want_ship else ""
	var ship_digest := "-"
	if ship_path != "":
		var probe := VoxelTerrainField.new()
		if probe._cache_read(ship_path):
			ship_digest = probe.digest()
	var fresh_digest := fresh.voxel_field.digest() if fresh.voxel_field != null else "-"
	var same_id := bel.ship_identity != "" and bel.ship_identity == alone.voxel_field.ship_identity
	_ok(fresh.voxel_field != null and fresh_digest == bel.digest() and not bool(fresh.voxel_field.build_steps.get("shipped", false)) and (not want_ship or (same_id and ship_digest == fresh_digest)),
		"Belorgard's shipped field cache is the one named with the region on and off (%s), and its cells equal the field built fresh (%s; shipped %s; read this run: on %s, off %s, %s and %s)" % [same_id, fresh_digest, ship_digest, shipped_on, shipped_off, bel.source_key, alone.voxel_field.source_key])
	fresh = null
	alone = null
	var n_side := design.page_max - design.page_min + 1
	_ok(rg.open_pages.size() == n_side * n_side - 1 and vw.world_bounds == design.playable() and design.extent().encloses(design.playable()), "every page of the plan's bounds is open (%d) and the world's bounds are the plan's with the first rise (%s)" % [rg.open_pages.size(), vw.world_bounds])
	M.ensure_tables()
	# ---- 1 parity
	var have_native := design.native != null
	if have_native:
		_parity(design)
	else:
		print("skip native parity: no matching RegionKernel in this build (GDScript runs)")
		quick = true
	# ---- 2 seams, 3 plan
	var todo: Array[Vector2i] = []
	if quick:
		for side in SIDES:
			todo.append(side)
		for p: Vector2i in [Vector2i(design.page_max, 0), Vector2i(0, design.page_min), Vector2i(design.page_min, design.page_max), Vector2i(design.page_max, 1)]:
			if not p in todo:
				todo.append(p)
	else:
		todo = rg.open_pages.duplicate()
	var edges := {}                     # [page, side] -> PackedFloat32Array of the page's collision nodes along that side
	var lines := {}                     # [page, side] -> the design grids' bytes on that border line
	var strip_bad := 0
	var strips_n := 0
	var pad_bad := 0
	var pad_cells := 0
	var road_step := 0.0
	var river_step := 0.0
	var crossings := 0
	var float_bad := 0
	var bank_bad := 0
	var wet_cells := 0
	var mid_n := 0
	var mid_bad := 0
	var mid_min := INF
	var skirt_n := 0
	var skirt_dry := 0
	var t_pages := 0
	var stage := {"design_ms": 0, "cells_ms": 0, "bumps_ms": 0}
	for p in todo:
		var f := _page_with_borders(p, rg.use_native)
		var t := Time.get_ticks_msec()
		f.build_page()
		t_pages += Time.get_ticks_msec() - t
		for k: String in stage:
			stage[k] += int(f.timings[k])
		# its own cells against the strips its neighbours hold
		for side in SIDES:
			var ls: Array = _lone(p, side)
			var own: Array = RegionPager._strip_of(f, side)
			strips_n += 1
			if ls[0] != own[0] or ls[1] != own[1]:
				strip_bad += 1
				print("     strip differs: page %s side %s" % [p, side])
		for side: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			edges[[p, side]] = _edge_nodes(f, side)
			lines[[p, side]] = _border_line(f, side)
		var cr := _crossing_steps(f, design)
		road_step = maxf(road_step, cr.x)
		river_step = maxf(river_step, cr.y)
		crossings += int(cr.z)
		var pd := _pad_check(f, design)
		pad_bad += pd.x
		pad_cells += pd.y
		var wt := _water_check(f)
		float_bad += wt.x
		bank_bad += wt.y
		wet_cells += wt.z
		# the middle of the river, every 2 m of its course inside this page
		var pr := RegionGrid.page_rect(p)
		var rp := design.river_spline
		for q in rp.size() - 1:
			for k in 8:
				var mp := rp[q].lerp(rp[q + 1], float(k) / 8.0)
				if not pr.has_point(mp):
					continue
				# Over the skirt north of Belorgard too: the river comes in at the level of Belorgard's own bed there.
				if maxf(absf(mp.x), absf(mp.y)) < 256.0 + design.skirt and mp.y < 0.0:
					skirt_n += 1
					if f.water_at(mp.x, mp.y) - f.height_at(mp.x, mp.y) < 0.5:
						skirt_dry += 1
				mid_n += 1
				var dep := f.water_at(mp.x, mp.y) - f.height_at(mp.x, mp.y)
				mid_min = minf(mid_min, dep)
				if dep < 0.5 or Water.top(f, int(floor((mp.x - f.x0) * 2.0)), int(floor((mp.y - f.z0) * 2.0))) < -999.0:
					mid_bad += 1
					if mid_bad <= 4:
						print("     river middle at %s: water %.2f, ground %.2f, river edge %.2f, road edge %.2f" % [mp, f.water_at(mp.x, mp.y), f.height_at(mp.x, mp.y), f.river_edge_at(mp.x, mp.y), f.road_edge_at(mp.x, mp.y)])
	print("     %d pages built in %d ms (%d ms a page): %s" % [todo.size(), t_pages, t_pages / maxi(todo.size(), 1), stage])
	_ok(strip_bad == 0, "every page's border cells equal the strips its neighbours compute without it (%d of %d strips differ: 4 sides and 4 corners of %d pages)" % [strip_bad, strips_n, todo.size()])
	# Belorgard's own strips of its eight neighbours are those pages' cells (the lone strips just proved equal).
	var bel_bad := 0
	for side in SIDES:
		var st: Array = bel.border.get(side, [])
		var ls: Array = _lone(side, -side)
		if st.is_empty() or st[0] != ls[0] or st[1] != ls[1]:
			bel_bad += 1
	_ok(bel_bad == 0, "Belorgard holds the strips of all eight neighbours (%d differ)" % bel_bad)
	# collision floors and the design, pair by pair
	var bh := bel.collision_heights()
	for side: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var e := PackedFloat32Array()
		e.resize(1025)
		for k in 1025:
			var ni := (1024 if side.x > 0 else 0) if side.x != 0 else k
			var nj := (1024 if side.y > 0 else 0) if side.y != 0 else k
			e[k] = bh[nj * 1025 + ni]
		edges[[Vector2i.ZERO, side]] = e
	var pairs := 0
	var floor_bad := 0
	var line_bad := 0
	for key: Array in edges:
		var p: Vector2i = key[0]
		var side: Vector2i = key[1]
		if side.x < 0 or side.y < 0:
			continue
		var other := [p + side, -side]
		if not edges.has(other):
			continue
		pairs += 1
		var a: PackedFloat32Array = edges[key]
		var b: PackedFloat32Array = edges[other]
		for k in 1025:
			if a[k] != b[k]:
				floor_bad += 1
		if lines.has(key) and lines.has(other) and lines[key] != lines[other]:
			line_bad += 1
			print("     design differs on the border of %s and %s" % [p, p + side])
	_ok(floor_bad == 0 and pairs > 0, "collision floors meet exactly on every shared border, corners included (%d nodes differ over %d pairs of pages, Belorgard's four sides among them)" % [floor_bad, pairs])
	_ok(line_bad == 0, "the design on a border line (height, road bed, river edge, water level, ground cover) is the same from both pages (%d of %d pairs differ)" % [line_bad, pairs])
	_ok(crossings > 0 and road_step <= 0.25 and river_step <= 0.5, "roads and the river cross page borders without a step: %d crossings, tallest step on a road %.2f m, on the river bed %.2f m" % [crossings, road_step, river_step])
	# ---- 3 the plan
	_ok(pad_bad == 0 and (pad_cells > 0 or quick), "hamlet pads are level (%d of %d cells off their pad's height)" % [pad_bad, pad_cells])
	_ok(float_bad == 0 and bank_bad == 0 and wet_cells > 0 and mid_bad == 0 and mid_n > 0, "water lies in its bed: %d wet cells, %d with no ground under the water, %d standing more than 0.5 m over a dry neighbour; along the river's middle the water is %.2f m deep at least (%d of %d places dry or under 0.5 m)" % [wet_cells, float_bad, bank_bad, mid_min, mid_bad, mid_n])
	_ok(skirt_n > 0 and skirt_dry == 0, "north of Belorgard the river runs wet to Belorgard's border: over the skirt its middle is under 0.5 m deep at %d of %d places" % [skirt_dry, skirt_n])
	_bel_reach(design)
	_river_and_edge(design)
	_wall_walk(design)
	_other_sizes(vw.landscape)
	_pads(vw.landscape)
	# ---- 4 streaming
	await _streaming(vw)
	print("REGION PAGES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


# ------------------------------------------------------------------ 1 parity

func _parity(design: RegionDesign) -> void:
	var bad := 0
	var nodes := 0
	var t_n := 0
	var t_g := 0
	var pm := design.page_max
	var names := ["h", "road", "bed", "river", "slope", "hw", "forest", "water", "dry", "rock", "moss"]
	# Pages chosen to cover every branch: the skirt and a gate, a diagonal skirt corner, the river with its bridge, a
	# hamlet pad, the north gorge, a pass, an outer corner.
	var pages: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(0, -pm), Vector2i(pm, 1), Vector2i(-pm, pm)]
	for h: Dictionary in design.hamlets:
		var hp := RegionGrid.page_at((h["pos"] as Vector2).x, (h["pos"] as Vector2).y)
		if not hp in pages:
			pages.append(hp)
			break
	for p in pages:
		var a := RegionPageField.new()
		a.setup_page(design, p, rg.seed_val, true)
		a.high_priority = true
		var t := Time.get_ticks_usec()
		a._build_design_grids()
		t_n += Time.get_ticks_usec() - t
		var b := RegionPageField.new()
		b.setup_page(design, p, rg.seed_val, true)
		b.native_design = false
		b.high_priority = true
		t = Time.get_ticks_usec()
		b._build_design_grids()
		t_g += Time.get_ticks_usec() - t
		nodes += a.dg * a.dg
		var ga := a._float_grids()
		var gb := b._float_grids()
		for q in ga.size():
			if _bytes(ga[q]) != _bytes(gb[q]):
				bad += 1
				var first := -1
				for k in (ga[q] as PackedFloat32Array).size():
					if (ga[q] as PackedFloat32Array)[k] != (gb[q] as PackedFloat32Array)[k]:
						first = k
						break
				print("     design grid %s differs on page %s (first at node %d: %s / %s)" % [names[q], p, first, (ga[q] as PackedFloat32Array)[maxi(first, 0)], (gb[q] as PackedFloat32Array)[maxi(first, 0)]])
		if a.d_kind != b.d_kind or a.d_dir != b.d_dir:
			bad += 1
			print("     design road kind or direction differs on page %s" % p)
	_ok(bad == 0, "native design grids equal GDScript's in every bit: %d pages, 11 float grids and 2 byte grids, %d nodes (native %d ms, GDScript %d ms a page)" % [pages.size(), nodes, t_n / 1000 / pages.size(), t_g / 1000 / pages.size()])
	# single nodes anywhere, the far ring's reach included
	bad = 0
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for k in 4000:
		var x := (ValleyLandscapeBuilder._hash2(k, 1, 77) - 0.5) * (design.ext + 700.0) * 2.0
		var z := (ValleyLandscapeBuilder._hash2(k, 2, 77) - 0.5) * (design.ext + 700.0) * 2.0
		if maxf(absf(x), absf(z)) <= 256.0:
			continue
		xs.append(x)
		zs.append(z)
		var h := design.node(x, z, o)
		var nv: PackedFloat64Array = design.native.call(&"node_values", x, z)
		if nv[0] != h:
			bad += 1
		for q in D.O_N:
			if nv[q + 1] != o[q]:
				bad += 1
	var hs: PackedFloat64Array = design.native.call(&"heights", xs, zs)
	for k in xs.size():
		if hs[k] != design.design_height(xs[k], zs[k]):     # the kernel's heights are the design's, without site pads (cloud F)
			bad += 1
	_ok(bad == 0, "native design nodes equal GDScript's as doubles at %d points out to %.0f m (%d numbers differ)" % [xs.size(), design.ext + 700.0, bad])
	# cells, meshes, collision heights
	var page := _page_with_borders(Vector2i(-1, 1), true)
	page.build_page()
	var n: Object = page.native
	bad = 0
	var tn := 0
	var tg := 0
	for tile: int in [0, 1, 25, 33, 36, 59, 63]:
		var ci := tile % F.TILES * F.TILE
		var cj := tile / F.TILES * F.TILE
		var t1 := Time.get_ticks_usec()
		var a: Array = n.call(&"cells", ci, cj, F.TILE, F.TILE)
		var t2 := Time.get_ticks_usec()
		var b: Array = page._cells_gd(ci, cj, F.TILE, F.TILE, [])
		tn += t2 - t1
		tg += Time.get_ticks_usec() - t2
		for k in 3:
			if a[k] != b[k]:
				bad += 1
				print("     cells differ: tile %d part %d" % [tile, k])
	_ok(bad == 0, "native cells equal GDScript's (7 tiles of the river page: native %.1f ms, GDScript %.0f ms a tile)" % [tn / 7000.0, tg / 7000.0])
	var page_b := _page_with_borders(Vector2i(-1, 1), true)
	page_b.native_bumps = false
	page_b.build_page()
	_ok(page.digest() == page_b.digest(), "the native bump scan leaves the page the GDScript's does (%s; scan and fix %d ms native, %d ms GDScript)" % [page.digest(), int(page.timings["bumps_ms"]), int(page_b.timings["bumps_ms"])])
	var tables := {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
	bad = 0
	for who: Array in [[bel, [0, 7, 18, 27, 31, 36, 39, 63]], [page, [0, 24, 32, 36, 40, 7]]]:
		var f: F = who[0]
		var fd := f.kernel_dict()
		if f is RegionPageField:
			fd["lip"] = (f as RegionPageField).lip
		for tile: int in who[1]:
			var t1 := Time.get_ticks_usec()
			var na: Array = (n.call(&"mesh_tiles", fd, tables, PackedInt32Array([tile])) as Array)[0]
			var t2 := Time.get_ticks_usec()
			var gd: Array = M.build_tile_gd(f, tile)
			var t3 := Time.get_ticks_usec()
			for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
				if na[k] != gd[k]:
					bad += 1
					print("     mesh differs: x0 %d tile %d array %d (%d / %d)" % [int(f.x0), tile, k, na[k].size(), gd[k].size()])
			if tile == 36:
				print("     mesh tile 36: native %.1f ms, GDScript %.1f ms" % [(t2 - t1) / 1000.0, (t3 - t2) / 1000.0])
	_ok(bad == 0, "native meshes equal GDScript's, Belorgard's (all eight strips round it) included")
	bad = 0
	var on_bend := 0
	for f2: F in [bel, page]:
		for q in 6000:
			var ci2 := posmod(q * 7919, F.N)
			var cj2 := posmod(q * 104729 + 13, F.N)
			bad += int(f2.bent.size() != F.N * F.N or f2.cell_bends(ci2, cj2) != f2.cell_bends_gd(ci2, cj2))
			on_bend += int(f2.cell_bends_gd(ci2, cj2))
	_ok(bad == 0 and on_bend > 500, "the kernel's table of bending cells says what the script's rule says (12000 cells, %d of them bend, %d differ)" % [on_bend, bad])
	var nh: PackedFloat32Array = n.call(&"node_heights", page.kernel_dict(), 0, 256, 257, 257, 2.0)
	bad = 0
	for j in 257:
		for i in 257:
			if absf(nh[j * 257 + i] - page.node_height(i, 256 + j) * 2.0) > 0.0001:
				bad += 1
	_ok(bad == 0, "native collision heights equal GDScript's")


# ------------------------------------------------------------------ 2 seams

## The page's collision nodes (0.5 m) along one side, as the pager's blocks compute them.
static func _edge_nodes(f: RegionPageField, side: Vector2i) -> PackedFloat32Array:
	var e := PackedFloat32Array()
	e.resize(1025)
	for k in 1025:
		var ni := (1024 if side.x > 0 else 0) if side.x != 0 else k
		var nj := (1024 if side.y > 0 else 0) if side.y != 0 else k
		e[k] = f.node_height(ni, nj)
	return e


## Every design grid's values on the world line of one border (the nodes both pages hold), as bytes.
static func _border_line(f: RegionPageField, side: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	var a := RegionPageField.DESIGN_APRON
	for g: PackedFloat32Array in f._float_grids():
		var line := PackedFloat32Array()
		line.resize(513)
		for k in 513:
			var i := (a + 512 if side.x > 0 else a) if side.x != 0 else a + k
			var j := (a + 512 if side.y > 0 else a) if side.y != 0 else a + k
			line[k] = g[j * f.dg + i]
		out.append_array(line.to_byte_array())
	return out


## Where a road or the river leaves this page by its east or south side: the step between the last cell inside and
## the first cell of the neighbour (read through the strip). Returns (tallest road step, tallest river step, count).
func _crossing_steps(f: RegionPageField, design: RegionDesign) -> Vector3:
	var road := 0.0
	var river := 0.0
	var n := 0
	var r := RegionGrid.page_rect(f.page)
	var lists: Array = []
	for id in design.road_ids:
		lists.append([design.road_splines[id], false])
	lists.append([design.river_spline, true])
	for rec: Array in lists:
		var poly: PackedVector2Array = rec[0]
		for q in poly.size() - 1:
			var a := poly[q]
			var b := poly[q + 1]
			for axis in 2:
				var line := r.end.x if axis == 0 else r.end.y
				var va := a.x if axis == 0 else a.y
				var vb := b.x if axis == 0 else b.y
				if (va - line) * (vb - line) > 0.0 or va == vb:
					continue
				var hit := a.lerp(b, (line - va) / (vb - va))
				var along := hit.y if axis == 0 else hit.x
				var lo := r.position.y if axis == 0 else r.position.x
				if along < lo + 2.0 or along > lo + 510.0 or not (f.page + (Vector2i(1, 0) if axis == 0 else Vector2i(0, 1))) in rg.open_pages:
					continue
				n += 1
				for off in range(-4, 5):
					var c := clampi(int(floor((along - lo) * 4.0)) + off, 0, F.N - 1)
					var inside := f.cell_h(F.N - 1, c) if axis == 0 else f.cell_h(c, F.N - 1)
					var beyond := f.cell_h(F.N, c) if axis == 0 else f.cell_h(c, F.N)
					var step := absf(float(inside - beyond)) * 0.25
					if bool(rec[1]):
						river = maxf(river, step)
					else:
						road = maxf(road, step)
	return Vector3(road, river, n)


## Cells of this page within a hamlet's pad (2 m in from its rim) that are not at the pad's height.
func _pad_check(f: RegionPageField, design: RegionDesign) -> Vector2i:
	var bad := 0
	var n := 0
	var r := RegionGrid.page_rect(f.page)
	# A place of quarters follows its land; level is the ground of each of its houses.
	var laid := {}
	for rec: Dictionary in design.settlement_recs:
		if (rec.get("quarters", []) as Array).is_empty():
			continue
		laid[String(rec["hamlet_id"])] = true
		for b: Dictionary in rec["buildings"]:
			var at: Vector2 = b["pos"]
			var half := SettlementPlanner.own_half(b) - Vector2(0.75, 0.75)
			if RegionGrid.rect_distance(r, at.x, at.y) > half.length():
				continue
			var y := int(round(float(b["y"]) * 4.0))
			var reach := half.length()
			for hj in range(int(floor((at.y - reach - r.position.y) * 4.0)), int(ceil((at.y + reach - r.position.y) * 4.0))):
				for hi in range(int(floor((at.x - reach - r.position.x) * 4.0)), int(ceil((at.x + reach - r.position.x) * 4.0))):
					if hi < 0 or hj < 0 or hi >= F.N or hj >= F.N:
						continue
					var d2 := Vector2((float(hi) + 0.5) * 0.25 + r.position.x, (float(hj) + 0.5) * 0.25 + r.position.y) - at
					if absf(d2.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) > half.x or absf(d2.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) > half.y:
						continue
					n += 1
					bad += int(f.cell_h(hi, hj) != y)
	for h: Dictionary in design.hamlets:
		if laid.has(String(h["id"])):
			continue
		var c: Vector2 = h["pos"]
		var rad := float(h["radius_m"]) - 2.0
		if RegionGrid.rect_distance(r, c.x, c.y) > rad:
			continue
		var want := int(round(float(h["ground_y"]) * 4.0))
		for cj in range(int(floor((c.y - rad - r.position.y) * 4.0)), int(ceil((c.y + rad - r.position.y) * 4.0))):
			for ci in range(int(floor((c.x - rad - r.position.x) * 4.0)), int(ceil((c.x + rad - r.position.x) * 4.0))):
				if ci < 0 or cj < 0 or ci >= F.N or cj >= F.N:
					continue
				var x := (float(ci) + 0.5) * 0.25 + r.position.x
				var z := (float(cj) + 0.5) * 0.25 + r.position.y
				if Vector2(x - c.x, z - c.y).length() > rad:
					continue
				n += 1
				if f.cell_h(ci, cj) != want:
					bad += 1
	return Vector2i(bad, n)


## Wet lattice cells of the page: (cells whose water has no ground 0.1 m under it, cells whose water stands more than
## 0.5 m over a dry neighbour's ground, wet cells).
func _water_check(f: RegionPageField) -> Vector3i:
	var floaty := 0
	var bank := 0
	var wet := 0
	var any := false
	for k in range(0, f.d_water.size(), 7):
		if f.d_water[k] > -999.0:
			any = true
			break
	if not any:
		return Vector3i.ZERO
	for lj in range(0, 1024):
		for li in range(0, 1024):
			if f.d_water[(lj / 2 + 6) * f.dg + li / 2 + 6] < -999.0:
				continue
			var w := Water.top(f, li, lj)
			if w < -999.0:
				continue
			wet += 1
			var lo := 1 << 30
			for dj in 2:
				for di in 2:
					lo = mini(lo, f.cell_h(li * 2 + di, lj * 2 + dj))
			if w - float(lo) * 0.25 < 0.1:
				floaty += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if Water.top(f, li + d.x, lj + d.y) > -999.0:
					continue
				var hi := -(1 << 30)
				for dj in 2:
					for di in 2:
						hi = maxi(hi, f.cell_h((li + d.x) * 2 + di, (lj + d.y) * 2 + dj))
				if w - float(hi) * 0.25 > 0.5:
					if not _at_falls(f, li, lj):     # a falls' lip pours over its face (landforms): meant
						bank += 1
						if bank <= 4:
							print("     water %.2f m over a dry neighbour at (%.1f, %.1f)" % [w - float(hi) * 0.25, float(f.page.x) * RegionGrid.PAGE_M - RegionGrid.HALF + li * 0.5, float(f.page.y) * RegionGrid.PAGE_M - RegionGrid.HALF + lj * 0.5])
	return Vector3i(floaty, bank, wet)


## Whether water cell (li, lj) of page field f lies at a falls' lip (within the river's half width and 8 m of it),
## where the water stands over the gorge's dry bank by design (RegionDesign.falls, docs/cloud/l/LANDFORMS.md).
func _at_falls(f: RegionPageField, li: int, lj: int) -> bool:
	var p := Vector2(float(f.page.x) * RegionGrid.PAGE_M - RegionGrid.HALF + li * 0.5 + 0.25,
		float(f.page.y) * RegionGrid.PAGE_M - RegionGrid.HALF + lj * 0.5 + 0.25)
	for fa: Dictionary in rg.design.falls:
		if p.distance_to(fa["pos"]) <= float(fa["half_width"]) + 8.0:
			return true
	return false


# ------------------------------------------------------------------ 3 the plan

## The river through Belorgard's own upper channel (RegionDesign.bel_reach): it enters at the level the region brings
## it to the border, only falls, covers the middle of the bed all the way, and ends where Belorgard's own water
## begins. Belorgard's cells are read here, and the digest check above says none changed.
func _bel_reach(design: RegionDesign) -> void:
	var r := design.bel_reach
	if r.is_empty():
		_ok(design._up_base == VoxelOverworld.UPPER_WATER_Y, "Belorgard has no dry upper reach: the river comes in at its own upper level")
		return
	var sx: PackedFloat64Array = r["x"]
	var sz: PackedFloat64Array = r["z"]
	var lv: PackedFloat64Array = r["level"]
	var rises := 0
	var shallow := 0
	var dry := 0
	var least := INF
	for k in sx.size():
		if k > 0 and lv[k] > lv[k - 1] + 0.0001:
			rises += 1
		var dep := lv[k] - bel.height_at(sx[k], sz[k])
		least = minf(least, dep)
		if dep < 0.5:
			shallow += 1
		if Water.reach_top(design, bel, int(floor((sx[k] - bel.x0) * 2.0)), int(floor((sz[k] - bel.z0) * 2.0))) < -999.0:
			dry += 1
	# Just outside the border, in the middle of the river, the page's water is at the reach's top level.
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var out_x := sx[0] + (sx[0] - sx[1]) * 4.0
	var out_z := sz[0] + (sz[0] - sz[1]) * 4.0
	var outside := design.water_at(out_x, out_z)
	var foot := lv[lv.size() - 1] - VoxelOverworld.UPPER_WATER_Y
	var arrays := Water.reach(design, bel)
	var verts := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if not arrays.is_empty() else 0
	_ok(rises == 0 and shallow == 0 and dry == 0 and absf(outside - float(r["top"])) < 0.001 and foot > 0.0 and verts > 0,
		"the river runs on through Belorgard's upper channel: %d stations from %.2f m at the border (the page's water there %.2f m) down to %.2f m, %.2f m over Belorgard's own water at the lip; %d rises, %d of them under 0.5 m deep (least %.2f m), %d dry; %d vertices" % [sx.size(), float(r["top"]), outside, lv[lv.size() - 1], foot, rises, shallow, least, dry, verts])


## Walks to the unseen wall. The design's ground on a 2 m grid out to the wall; a place is too steep to walk where
## its slope over 4 m is more than 0.42 (where the field cuts 1 m terraces: the measure of its `d_slope`). From
## Belorgard, over every place that is not too steep, to wherever that leads: the wall may be reached only inside a
## pass or a gorge (RegionDesign.pass_at), where a road or the river leaves and the wall alone ends the way.
func _wall_walk(design: RegionDesign) -> void:
	var lim := design.half + D.WALL_M
	var c := 2.0
	var n := int(lim * 2.0 / c)
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var at := PackedInt32Array()
	for j in range(-2, n + 2):
		var z := -lim + (float(j) + 0.5) * c
		for i in range(-2, n + 2):
			var x := -lim + (float(i) + 0.5) * c
			if maxf(absf(x), absf(z)) > 258.0:
				xs.append(x)
				zs.append(z)
				at.append((j + 2) * (n + 4) + i + 2)
	var hs := design.design_heights(xs, zs)
	var w := n + 4
	var h := PackedFloat32Array()
	h.resize(w * w)
	for k in at.size():
		h[at[k]] = hs[k]
	var open := PackedByteArray()          # 1: can be walked, 2: reached
	open.resize(w * w)
	for j in range(2, n + 2):
		for i in range(2, n + 2):
			var k := j * w + i
			var x := -lim + (float(i - 2) + 0.5) * c
			var z := -lim + (float(j - 2) + 0.5) * c
			if maxf(absf(x), absf(z)) < 262.0:
				open[k] = 1                    # Belorgard and its border: its own ground
				continue
			var gx := (h[k + 1] - h[k - 1]) / (2.0 * c)
			var gz := (h[k + w] - h[k - w]) / (2.0 * c)
			if gx * gx + gz * gz <= 0.42 * 0.42:
				open[k] = 1
	var queue := PackedInt32Array([(n / 2 + 2) * w + n / 2 + 2])
	open[queue[0]] = 2
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		for d: int in [1, -1, w, -w]:
			if open[k + d] == 1:
				open[k + d] = 2
				queue.append(k + d)
	var in_pass := 0
	var leaks := 0
	var first_leak := Vector2.ZERO
	var by_gap := {}
	for j in range(2, n + 2):
		for i in range(2, n + 2):
			if open[j * w + i] != 2 or (i > 2 and i < n + 1 and j > 2 and j < n + 1):
				continue
			var x := -lim + (float(i - 2) + 0.5) * c
			var z := -lim + (float(j - 2) + 0.5) * c
			if design.pass_at(x, z) > 0.0:
				in_pass += 1
				var best := -1
				var bd := INF
				for g in range(0, design._gaps.size(), 7):
					var dd := Vector2(x, z).distance_to(Vector2(design._gaps[g], design._gaps[g + 1]))
					if dd < bd:
						bd = dd
						best = g / 7
				by_gap[best] = int(by_gap.get(best, 0)) + 1
			else:
				leaks += 1
				if leaks == 1:
					first_leak = Vector2(x, z)
	var widths: Array[String] = []
	for g: int in by_gap:
		widths.append("%d m at the gap from (%.0f, %.0f)" % [int(by_gap[g]) * 2, design._gaps[g * 7], design._gaps[g * 7 + 1]])
	_ok(leaks == 0 and in_pass > 0, "the unseen wall is reached on foot only inside a pass or gorge: of %d places walked to from Belorgard (2 m grid, %d of them the wall's own line), %d m of the wall lie outside every pass and gorge (the first at %s); inside them: %s" % [queue.size(), in_pass + leaks, leaks * 2, first_leak, ", ".join(widths)])


## The steepest 2 m of the climb to the bounds in the country of seed `sv`, every 32 m round it.
func _rim_step(sv: int) -> float:
	var d := D.new()
	var land := ValleyLandscapeBuilder.new()
	land.prepare(1)
	d.setup(land, sv, D.make_plan(sv, [], 0, {}), true)
	var worst := 0.0
	for side in 4:
		for k in range(-int(d.half) + 8, int(d.half), 32):
			var dir := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][side] as Vector2
			var base := dir * d.half + Vector2(dir.y, dir.x).abs() * float(k)
			var gap := false
			for g in range(0, d._gaps.size(), 7):
				gap = gap or base.distance_to(Vector2(d._gaps[g], d._gaps[g + 1])) < 170.0
			if gap:
				continue
			var was := INF
			for m in range(-int(D.FOOT_MAX_M + 112.0), int(D.WALL_M) + 1, 2):
				var q := base + dir * float(m)
				if d._rise(q.x, q.y) <= 0.0:
					was = INF
					continue
				var h := d.sample_height(q.x, q.y)
				if was != INF:
					worst = maxf(worst, absf(h - was))
				was = h
	return worst


func _river_and_edge(design: RegionDesign) -> void:
	# The river's level along its course (north to south is downstream), every 2 m.
	var rises := 0
	var prev := INF
	var top := -INF
	var bottom := INF
	var steps := 0
	var pts := design.river_spline
	for q in pts.size() - 1:
		for k in 8:
			var p := pts[q].lerp(pts[q + 1], float(k) / 8.0)
			if maxf(absf(p.x), absf(p.y)) <= 256.0:
				continue
			var w := design.water_at(p.x, p.y)
			if w < -999.0:
				continue
			if w > prev + 0.0001:
				rises += 1
			if prev != INF and w < prev - 0.0001:
				steps += 1
			prev = w
			top = maxf(top, w)
			bottom = minf(bottom, w)
	_ok(rises == 0 and steps > 4, "the river never rises going downstream: from %.2f m down to %.2f m in %d steps (%d rises)" % [top, bottom, steps, rises])
	# The bounds: all round, somewhere between the mountains' foot and the unseen wall the ground climbs too steeply to
	# walk (0.42 over 12 m: 1 m terraces), except in a pass, the river's gorge or a blind side valley, which the wall
	# alone closes; and it climbs as a slope, never as one wall of blocks. The foot is where the design's rise begins on
	# the way out: by the bounds, or up to FOOT_MAX_M inside them where a shoulder stands (the plan's own slopes inside
	# the foot do not count).
	var half := design.half
	var open_ways := 0
	var n := 0
	var in_gap := 0
	var worst_step := 0.0
	var worst_at := Vector2.ZERO
	var climb_sum := 0.0
	var foot_in := 0.0
	var foot_sum := 0.0
	var foot_n := 0
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var from := -int(D.FOOT_MAX_M + 112.0)
	for side in 4:
		for k in range(-int(half) + 8, int(half), 16):
			var dir := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][side] as Vector2
			var base := dir * half + Vector2(dir.y, dir.x).abs() * float(k)
			var gap := false
			for g in range(0, design._gaps.size(), 7):
				if base.distance_to(Vector2(design._gaps[g], design._gaps[g + 1])) < 170.0:
					gap = true
			if gap:
				in_gap += 1
				continue
			n += 1
			var hs: Array[float] = []
			var foot := -1
			for d in range(from, int(D.WALL_M) + 13, 2):
				var q := base + dir * float(d)
				hs.append(design.sample_height(q.x, q.y))
				if foot < 0:
					design.node(q.x, q.y, o)
					if o[D.O_RISE] > 0.0:
						foot = hs.size() - 1
						if absi(k) <= int(half) - 420:        # clear of the corners, where the ray runs along the next side's rise
							foot_in = maxf(foot_in, -float(d))
							foot_sum += -float(d)
							foot_n += 1
			foot = maxi(foot - 6, 0) if foot >= 0 else hs.size()
			var steep := 0.0
			for q in range(foot, hs.size() - 6):
				steep = maxf(steep, (hs[q + 6] - hs[q]) / 12.0)
				if absf(hs[q + 1] - hs[q]) > worst_step:
					worst_step = absf(hs[q + 1] - hs[q])
					worst_at = base + dir * float(from + q * 2)
			if steep < 0.42:
				open_ways += 1
			climb_sum += hs[hs.size() - 7] - hs[mini(foot, hs.size() - 7)]
	# The same slope in other countries, where shoulders stop short of other roads. Planted: as they once ended, they are walls.
	var rims: Array = []
	for sv: int in [2, 4, 5, 6, 7, 8]:
		rims.append(snappedf(_rim_step(sv), 0.1))
	D.tool_sheer_foot = true
	var sheer := _rim_step(4)
	D.tool_sheer_foot = false
	_ok(rims.all(func(r0: float) -> bool: return r0 < 6.0) and sheer > 6.0, "the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb %s m; shoulders that end sheer are found (%.1f m)" % [str(rims), sheer])
	_ok(open_ways * 25 <= n and worst_step < 6.0 and in_gap > 0, "the bounds are closed by a rise: at %d of %d places round them (%d more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands %.0f m inside the bounds on average and up to %.0f m; mean climb from the foot to the wall %.0f m; steepest 2 m climbs %.1f m at %s in %s (a slope, not a wall of blocks)" % [open_ways, n, in_gap, foot_sum / float(maxi(foot_n, 1)), foot_in, climb_sum / float(maxi(n, 1)), worst_step, worst_at, design.biome_at(worst_at.x, worst_at.y)])
	# Each highroad that leaves the valley climbs a pass: its bed rises past the bounds and stays rideable.
	var passes := 0
	var steep := 0.0
	var climb_min := INF
	for id in design.road_ids:
		var poly: PackedVector2Array = design.road_splines[id]
		var beds: PackedFloat64Array = design.road_beds[id]
		var first_out := -1
		for q in poly.size():
			if maxf(absf(poly[q].x), absf(poly[q].y)) > half + 1.0:
				first_out = q
				break
		if first_out <= 0:
			# the road may have been reversed: look from the other end
			continue
		passes += 1
		var last := mini(first_out + 20, poly.size() - 1)
		climb_min = minf(climb_min, beds[last] - beds[first_out - 1])
		for q in range(first_out, last):
			steep = maxf(steep, absf(beds[q + 1] - beds[q]) / maxf(poly[q].distance_to(poly[q + 1]), 0.1))
	var edge_nodes := 0
	for nd: Dictionary in design.plan["nodes"]:
		if String(nd["id"]).begins_with("edge_"):
			edge_nodes += 1
	_ok(passes >= edge_nodes and edge_nodes > 0 and steep < 0.3 and climb_min > 1.0, "each of the %d highroads that leave the valley runs up a pass: the bed climbs at least %.1f m in its first 120 m past the bounds, never steeper than %.0f%%" % [edge_nodes, climb_min, steep * 100.0])


## The smallest and the largest valley the plan can ask for: pages follow the bounds, borders still agree.
func _other_sizes(landscape: ValleyLandscapeBuilder) -> void:
	for size: String in ["tiny", "huge"]:
		var plan := D.make_plan(rg.seed_val, [], 0, {"world.size": size})
		var d := RegionDesign.new()
		d.setup(landscape, rg.seed_val, plan, rg.use_native)
		var open := d.open_pages()
		var bad := 0
		var n := 0
		for p: Vector2i in [Vector2i(d.page_max, d.page_max), Vector2i(d.page_min, 0), Vector2i(1, d.page_min)]:
			var f := RegionPageField.new()
			f.setup_page(d, p, rg.seed_val, rg.use_native)
			f.high_priority = true
			for side in SIDES:
				if (p + side) in open:
					var nf := RegionPageField.new()
					nf.setup_page(d, p + side, rg.seed_val, rg.use_native)
					nf.high_priority = true
					f.border[side] = nf.border_strip(-side)
			RegionPager.close_corners(f.border)
			f.build_page()
			for side in SIDES:
				var lone := RegionPageField.new()
				lone.setup_page(d, p, rg.seed_val, rg.use_native)
				lone.high_priority = true
				var ls: Array = lone.border_strip(side)
				var own: Array = RegionPager._strip_of(f, side)
				n += 1
				if ls[0] != own[0] or ls[1] != own[1]:
					bad += 1
		var rises := 0
		var prev := INF
		for q in d.river_spline.size():
			var pt := d.river_spline[q]
			if maxf(absf(pt.x), absf(pt.y)) <= 256.0:
				continue
			var w := d.water_at(pt.x, pt.y)
			if w > prev + 0.0001:
				rises += 1
			prev = w
		var side_n := d.page_max - d.page_min + 1
		_ok(bad == 0 and rises == 0 and open.size() == side_n * side_n - 1 and d.ext >= d.half + D.EDGE_MARGIN_M, "a %s valley (%.0f m): pages %d..%d, open to %.0f m; %d of %d strips of three outer pages differ; the river rises %d times" % [size, d.half * 2.0, d.page_min, d.page_max, d.ext, bad, n, rises])


# ------------------------------------------------------------------ 5 pads (docs/slice/b1/PADS.md)

## Seeded draws in sequence (RealmRng: the same pads on every machine).
class _Draw:
	var world_seed := 1
	var n := 0
	func randf() -> float:
		n += 1
		return RealmRng.draw_f01(world_seed, 4101, 7, 0, n)
	func randf_range(a: float, b: float) -> float:
		return a + (b - a) * randf()
	func randi_range(a: int, b: int) -> int:
		return mini(a + int(randf() * float(b - a + 1)), b)


## A world pad record: [x, z, radius, height, material or -1, half x, half z, apron].
static func _pad(x: float, z: float, r: float, h: float, mat: int, hx := 0.0, hz := 0.0, apron := 3.0) -> PackedFloat64Array:
	return PackedFloat64Array([x, z, r, h, float(mat), hx, hz, apron])


## Level pads as world data: the kernel cuts them as the GDScript does, and a pad on a page border, or on a corner
## where four pages meet, gives the same cells from every side.
func _pads(landscape: ValleyLandscapeBuilder) -> void:
	var d := RegionDesign.new()
	d.setup(landscape, rg.seed_val, rg.design.plan, rg.use_native)
	var acc: Array = []                 # the pads' numbers (an Array: the lambda below appends to it)
	var rng := _Draw.new()
	rng.world_seed = rg.seed_val
	var pa := Vector2i(1, 0)
	var r := RegionGrid.page_rect(pa)
	var mats: Array[int] = [-1, F.Mat.YARD, F.Mat.DIRT, F.Mat.FLAG, F.Mat.SOIL, F.Mat.COBBLE]
	var add := func(x: float, z: float) -> void:
		# The ground's own height, or up to 3 m off it (a pad cut into a slope or banked out of it).
		var h := snappedf(d.sample_height(x, z) + rng.randf_range(-3.0, 3.0) * (1.0 if rng.randf() < 0.4 else 0.0), 0.25)
		var m: int = mats[rng.randi_range(0, mats.size() - 1)]
		if rng.randf() < 0.5:
			acc.append_array(_pad(x, z, rng.randf_range(1.0, 9.0), h, m, 0.0, 0.0, rng.randf_range(0.5, 4.0)))
		else:
			acc.append_array(_pad(x, z, 0.0, h, m, snappedf(rng.randf_range(1.0, 8.0), 0.25), snappedf(rng.randf_range(1.0, 8.0), 0.25), rng.randf_range(0.5, 4.0)))
	# On the border of pages (1, 0) and (2, 0), on the corners where they meet (1, 1) and (2, 1) and (1, -1) and
	# (2, -1), on tile corners and tile edges inside the page, overlapping pairs, and anywhere (slopes among them).
	for k in 10:
		add.call(r.end.x + rng.randf_range(-4.0, 4.0), r.position.y + rng.randf_range(20.0, 492.0))
	for k in 6:
		add.call(r.position.x + rng.randf_range(40.0, 470.0), r.end.y + rng.randf_range(-4.0, 4.0))
	for c: Vector2 in [Vector2(r.end.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		add.call(c.x + rng.randf_range(-1.0, 1.0), c.y + rng.randf_range(-1.0, 1.0))
		add.call(c.x + rng.randf_range(-6.0, 6.0), c.y + rng.randf_range(-6.0, 6.0))
	for k in 8:
		add.call(r.position.x + 64.0 * float(rng.randi_range(1, 7)) + rng.randf_range(-2.0, 2.0), r.position.y + 64.0 * float(rng.randi_range(1, 7)) + rng.randf_range(-2.0, 2.0))
	for k in 8:
		var x := r.position.x + rng.randf_range(40.0, 470.0)
		var z := r.position.y + rng.randf_range(20.0, 492.0)
		add.call(x, z)
		add.call(x + rng.randf_range(-5.0, 5.0), z + rng.randf_range(-5.0, 5.0))
	# ... and along the roads of the page (a road keeps its bed across a pad).
	for id in d.road_ids:
		var poly: PackedVector2Array = d.road_splines[id]
		for q in range(0, poly.size(), 9):
			if r.grow(-30.0).has_point(poly[q]):
				add.call(poly[q].x + rng.randf_range(-6.0, 6.0), poly[q].y + rng.randf_range(-6.0, 6.0))
	var pads := PackedFloat64Array(acc)
	var n_pads := pads.size() / 8
	d.site_pads = pads
	var open := d.open_pages()
	var make := func(p: Vector2i, native_pads: bool) -> RegionPageField:
		var f := RegionPageField.new()
		f.setup_page(d, p, rg.seed_val, rg.use_native)
		f.native_pads = native_pads
		f.high_priority = true
		for side in SIDES:
			var q := p + side
			if q == Vector2i.ZERO:
				f.border[side] = RegionPager._strip_of(bel, -side)
			elif q in open:
				var nf := RegionPageField.new()
				nf.setup_page(d, q, rg.seed_val, rg.use_native)
				nf.high_priority = true
				f.border[side] = nf.border_strip(-side)
		RegionPager.close_corners(f.border)
		f.build_page()
		return f
	var built := {}
	var quad: Array[Vector2i] = [pa, pa + Vector2i(1, 0), pa + Vector2i(0, 1), pa + Vector2i(1, 1), pa + Vector2i(0, -1), pa + Vector2i(1, -1)]
	for p in quad:
		built[p] = make.call(p, true)
	var fa: RegionPageField = built[pa]
	# How much of the page the pads changed, and that they are level.
	var plain := RegionDesign.new()
	plain.setup(landscape, rg.seed_val, rg.design.plan, rg.use_native)
	plain.site_pads = PackedFloat64Array()        # the bare ground: no seeded pads and no site's (RegionSites.plan)
	var f0 := RegionPageField.new()
	f0.setup_page(plain, pa, rg.seed_val, rg.use_native)
	f0.high_priority = true
	f0.build_page()
	var padded_tiles: Array[int] = []
	for t in F.TILES * F.TILES:
		if fa.tiles_h[t] != f0.tiles_h[t] or fa.tiles_m[t] != f0.tiles_m[t]:
			padded_tiles.append(t)
	# The last pad laid over a cell (2 cells in from its rim, off the roads) has that cell at its height.
	var level_n := 0
	var level_bad := 0
	for p in range(0, pads.size(), 8):
		var hx := pads[p + 5] if pads[p + 5] > 0.0 else pads[p + 2] * 0.7
		var hz := pads[p + 6] if pads[p + 5] > 0.0 else pads[p + 2] * 0.7
		for dz: float in [-1.0, 0.0, 1.0]:
			for dx: float in [-1.0, 0.0, 1.0]:
				var x := pads[p] + dx * maxf(hx - 0.6, 0.0)
				var z := pads[p + 1] + dz * maxf(hz - 0.6, 0.0)
				if not r.grow(-0.3).has_point(Vector2(x, z)) or fa.road_edge_at(x, z) < 2.0:
					continue
				var later := false
				for q in range(p + 8, pads.size(), 8):
					if Vector2(x - pads[q], z - pads[q + 1]).length() < maxf(pads[q + 2], Vector2(pads[q + 5], pads[q + 6]).length()) + pads[q + 7] + 1.0:
						later = true
				if later:
					continue
				level_n += 1
				if absf(fa.height_at(x, z) - pads[p + 3]) > 0.001:
					level_bad += 1
	_ok(padded_tiles.size() >= 20 and level_bad == 0 and level_n > 100, "pads: %d seeded pads (circles and rectangles, on borders, corners, tile corners, slopes, roads, overlapping) change %d tiles of page %s; %d of %d places on a pad are off its height" % [n_pads, padded_tiles.size(), pa, level_bad, level_n])
	# The kernel against the GDScript, tile by tile and as whole pages (bump fixing included).
	if fa.native != null and RegionPageField.kernel_pads_ok():
		var bad := 0
		var tn := 0
		var tg := 0
		var some: Array[int] = []
		for k in padded_tiles.size():
			if k % maxi(padded_tiles.size() / 10, 1) == 0:
				some.append(padded_tiles[k])
		for tile in some:
			var ci := tile % F.TILES * F.TILE
			var cj := tile / F.TILES * F.TILE
			var pd := RegionPageField.pads_in(fa.world_pads, fa.x0 + float(ci) * 0.25, fa.z0 + float(cj) * 0.25, fa.x0 + float(ci + F.TILE) * 0.25, fa.z0 + float(cj + F.TILE) * 0.25)
			var t1 := Time.get_ticks_usec()
			var a: Array = fa.native.call(&"cells_padded", ci, cj, F.TILE, F.TILE, pd)
			var t2 := Time.get_ticks_usec()
			var b: Array = fa._cells_gd(ci, cj, F.TILE, F.TILE, pd)
			tn += t2 - t1
			tg += Time.get_ticks_usec() - t2
			# ... and the whole world's list gives what the tile's own list gives (leaving a pad out of reach changes nothing).
			var c: Array = fa.native.call(&"cells_padded", ci, cj, F.TILE, F.TILE, pads)
			for k in 3:
				if a[k] != b[k] or a[k] != c[k]:
					bad += 1
					print("     padded cells differ: tile %d part %d" % [tile, k])
		_ok(bad == 0, "native padded cells equal GDScript's, and the world's pad list gives what a tile's own list gives (%d tiles: native %.1f ms, GDScript %.0f ms a tile)" % [some.size(), tn / 1000.0 / float(some.size()), tg / 1000.0 / float(some.size())])
		var dig_bad := 0
		for p: Vector2i in [pa, pa + Vector2i(1, 1)]:
			var g: RegionPageField = make.call(p, false)
			if g.digest() != (built[p] as RegionPageField).digest():
				dig_bad += 1
		_ok(dig_bad == 0, "two padded pages built with the kernel's pads equal the same pages with GDScript's padded tiles (page %s digest %s)" % [pa, fa.digest()])
	else:
		print("skip native pad parity: this library's RegionKernel has no cells_padded (padded tiles are cut by the GDScript)")
	# Seams: each built page's border cells against the strips computed without it, and the collision floors of
	# every pair of neighbours.
	var strip_bad := 0
	var strips := 0
	var cell_bad := 0
	for p in quad:
		var f: RegionPageField = built[p]
		for side in SIDES:
			if not (p + side) in open and (p + side) != Vector2i.ZERO:
				continue
			var lone := RegionPageField.new()
			lone.setup_page(d, p, rg.seed_val, rg.use_native)
			lone.high_priority = true
			var ls: Array = lone.border_strip(side)
			var own: Array = RegionPager._strip_of(f, side)
			strips += 1
			if ls[0] != own[0] or ls[1] != own[1]:
				strip_bad += 1
				for k in (ls[0] as PackedInt32Array).size():
					if (ls[0] as PackedInt32Array)[k] != (own[0] as PackedInt32Array)[k]:
						cell_bad += 1
	var floor_bad := 0
	var pairs := 0
	for p in quad:
		for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if not built.has(p + side):
				continue
			pairs += 1
			var a := _edge_nodes(built[p], side)
			var b := _edge_nodes(built[p + side], -side)
			for k in 1025:
				if a[k] != b[k]:
					floor_bad += 1
	_ok(strip_bad == 0 and floor_bad == 0 and pairs >= 6, "pads across borders: %d differing border cells in %d strips of six padded pages (%d strips differ); %d collision nodes differ over %d shared borders" % [cell_bad, strips, strip_bad, floor_bad, pairs])
	# A pad may not reach Belorgard's frozen cells: the site rule refuses it.
	_ok(not RegionSites.pad_allowed(d, _pad(259.0, 40.0, 3.0, 5.0, -1)) and RegionSites.pad_allowed(d, _pad(300.0, 40.0, 3.0, 5.0, -1)), "a pad that would reach Belorgard's frozen cells is refused, one clear of it allowed")


# ------------------------------------------------------------------ 4 streaming

func _streaming(vw: ValleyWorld) -> void:
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	await process_frame
	var space := vw.get_world_3d().direct_space_state
	await physics_frame
	_ok(_blocked(space, Vector3(250, 30, -18), Vector3(262, 30, -18)), "fence stands while the country is not loaded")
	_ok(vw.out_of_world(Vector3(300, 30, 0)) != "", "unloaded country is out of the world")
	var before := _count_nodes(rg)
	var t := 0
	for cycle in 2:
		at[0] = Vector3(250, 5, -18)
		t = Time.get_ticks_msec()
		var want := rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return RegionGrid.rect_distance(b.rect, 250.0, -18.0) < rg.load_m).size()
		while Time.get_ticks_msec() - t < 600000 and int(rg.stats["blocks_live"]) < want:
			await process_frame
		_ok(int(rg.stats["blocks_live"]) == want, "cycle %d: %d blocks live after %d ms" % [cycle, want, Time.get_ticks_msec() - t])
		await physics_frame
		await physics_frame
		if cycle == 0:
			_ok(not _blocked(space, Vector3(250, 30, -18), Vector3(262, 30, -18)), "the way east is open")
			var miss := 0
			var off := 0.0
			for k in 400:
				var x := 246.0 + float(k % 40) * 0.5 + 0.13
				var z := -240.0 + float(k) * 1.19
				var hit := _ground_hit(space, PhysicsRayQueryParameters3D.create(Vector3(x, 90, z), Vector3(x, -30, z), 1))
				if hit == INF:
					miss += 1
				else:
					off = maxf(off, absf(hit - vw.ground_y_at(x, z)))
			# ... and round a corner where four pages meet (Belorgard's north-east corner).
			for k in 400:
				var x := 236.0 + float(k % 20) * 2.0 + 0.13
				var z := -276.0 + float(k / 20) * 2.0 + 0.21
				var hit := _ground_hit(space, PhysicsRayQueryParameters3D.create(Vector3(x, 90, z), Vector3(x, -30, z), 1))
				if hit == INF:
					miss += 1
					if miss <= 3:
						var seen: Array = []
						var ex: Array[RID] = []
						for _q in 6:
							var qq := PhysicsRayQueryParameters3D.create(Vector3(x, 90, z), Vector3(x, -30, z), 1)
							qq.exclude = ex
							var rr := space.intersect_ray(qq)
							if rr.is_empty():
								break
							seen.append("%s@%.1f" % [(rr["collider"] as Node).name, (rr["position"] as Vector3).y])
							ex.append(rr["rid"])
						print("     no floor under (%.2f, %.2f); cells there %.2f m; live %s; the ray meets %s" % [x, z, vw.ground_y_at(x, z), rg.ground_live(x, z), str(seen)])
				else:
					off = maxf(off, absf(hit - vw.ground_y_at(x, z)))
			_ok(miss == 0, "no hole in the floor along the east border nor round the corner where four pages meet (%d of 800 rays); largest gap to the cells %.2f m" % [miss, off])
			_ok(vw.out_of_world(Vector3(300, vw.ground_y_at(300, 0) + 1.0, 0)) == "", "loaded country is in the world")
		at[0] = Vector3(1.0e6, 5, 0)
		while Time.get_ticks_msec() - t < 900000 and (int(rg.stats["blocks_live"]) > 0 or rg.pages.values().any(func(pg: RegionPager.Page) -> bool: return pg.field != null)):
			await process_frame
		await process_frame
		_ok(int(rg.stats["blocks_live"]) == 0 and _count_nodes(rg) == before, "cycle %d: let go; nodes %d, at first %d; static memory %.0f MB" % [cycle, _count_nodes(rg), before, OS.get_static_memory_usage() / 1048576.0])
	await physics_frame
	await physics_frame
	_ok(_blocked(space, Vector3(250, 30, -18), Vector3(262, 30, -18)), "the fence is back")
	# The unseen wall behind the first rise, on all four sides.
	var half := rg.design.half + D.WALL_M
	var walls := 0
	for dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		if _blocked(space, dir * (half - 3.0) + Vector3(0, 150, 0), dir * (half + 3.0) + Vector3(0, 150, 0)):
			walls += 1
	_ok(walls == 4, "the unseen wall stands on all four sides, %.0f m past the plan's bounds (%d of 4)" % [D.WALL_M, walls])
	for l in rg.log_lines:
		if l.contains("page"):
			print("     " + l)
	print("     worst main-thread step %d us (%s)" % [rg.stats["commit_us_max"], rg.stats["step_max"]])
	at[0] = Vector3(250, 5, -18)            # leave with work in flight: teardown must wait for it
	for _k in 30:
		await process_frame
	vw.queue_free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(orphans == 0, "orphan nodes after teardown: %d" % orphans)


static func _count_nodes(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		if not k.is_queued_for_deletion():
			c += _count_nodes(k)
	return c


static func _blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


## Ground height under a ray, looking through the trees' boxes.
static func _ground_hit(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D) -> float:
	var skip: Array[RID] = []
	for _k in 12:
		q.exclude = skip
		var r := space.intersect_ray(q)
		if r.is_empty():
			return INF
		var nm := str((r["collider"] as Node).name)
		if nm.begins_with("Ground") or nm == "ValleyTerrainCollision":
			return (r["position"] as Vector3).y
		skip.append(r["rid"])
	return INF
