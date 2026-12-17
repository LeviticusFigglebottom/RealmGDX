extends SceneTree
## B1 S0 gates for region pages (docs/slice/b1/PAGING.md):
##   1 the native kernel gives the GDScript's cells, meshes and collision heights bit for bit (skipped without it);
##   2 a page's border cells equal the strips its neighbours compute without it, on both sides of the seam;
##   3 the collision floors of Belorgard and the page meet exactly;
##   4 in a live valley: the fence holds until the ground is live, blocks load, unload and load again, nothing leaks.
## godot --headless --path game --script res://world/region/tests/test_region_pages.gd

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg := vw.region
	_ok(rg != null, "region opened; prepare %d ms" % int(rg.stats["prepare_ms"]))
	if rg == null:
		quit(1)
		return
	var bel := vw.landscape.voxel_field
	var pad := StaticBody3D.new()
	pad.free()
	# ---- a page built on its own
	var page := RegionPageField.new()
	page.setup_page(rg.design, Vector2i(1, 0), rg.seed_val)
	page.border[Vector2i(-1, 0)] = RegionPager._strip_of(bel, Vector2i(1, 0))
	var t := Time.get_ticks_msec()
	page.build_page()
	print("     page build %d ms, native %s, %s" % [Time.get_ticks_msec() - t, page.native != null, page.timings])
	# ---- 1 parity
	M.ensure_tables()
	if page.native != null:
		var n: Object = page.native
		var bad := 0
		for tile: int in [0, 1, 25, 33, 36, 59]:
			var ci := tile % F.TILES * F.TILE
			var cj := tile / F.TILES * F.TILE
			var a: Array = n.call(&"cells", ci, cj, F.TILE, F.TILE)
			page.native = null
			var b: Array = page.cells_of(ci, cj, F.TILE, F.TILE, [])
			page.native = n
			for k in 3:
				if a[k] != b[k]:
					bad += 1
					print("     cells differ: tile %d part %d" % [tile, k])
		_ok(bad == 0, "native cells equal GDScript's")
		var tables := {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
		bad = 0
		for who: Array in [[bel, [0, 7, 18, 27, 31, 36, 39, 63]], [page, [0, 24, 32, 36, 40, 7]]]:
			var f: F = who[0]
			var fd := {"tiles_h": f.tiles_h, "tiles_r": f.tiles_r, "tiles_m": f.tiles_m, "border": f.border, "x0": f.x0, "z0": f.z0}
			for tile: int in who[1]:
				var t1 := Time.get_ticks_usec()
				var na: Array = (n.call(&"mesh_tiles", fd, tables, PackedInt32Array([tile])) as Array)[0]
				var t2 := Time.get_ticks_usec()
				var gd: Array = M.build_tile(f, tile)
				var t3 := Time.get_ticks_usec()
				for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
					if na[k] != gd[k]:
						bad += 1
						print("     mesh differs: x0 %d tile %d array %d (%d / %d)" % [int(f.x0), tile, k, na[k].size(), gd[k].size()])
				if tile == 36:
					print("     mesh tile 36: native %.1f ms, GDScript %.1f ms" % [(t2 - t1) / 1000.0, (t3 - t2) / 1000.0])
		_ok(bad == 0, "native meshes equal GDScript's, Belorgard's included")
		var nh: PackedFloat32Array = n.call(&"node_heights", {"tiles_h": page.tiles_h, "tiles_r": page.tiles_r, "tiles_m": page.tiles_m, "border": page.border}, 0, 256, 257, 257, 2.0)
		bad = 0
		for j in 257:
			for i in 257:
				if nh[j * 257 + i] != page.node_height(i, 256 + j) * 2.0:
					bad += 1
		_ok(bad == 0, "native collision heights equal GDScript's")
	else:
		print("skip native parity: no RegionKernel in this build")
	# ---- 2 strips
	var st: Array = bel.border[Vector2i(1, 0)]
	var bad2 := 0
	for j in F.N:
		for i in F.APRON:
			if (st[0] as PackedInt32Array)[j * F.APRON + i] != page.cell_h(i, j) or (st[1] as PackedByteArray)[j * F.APRON + i] != page.cell_r(i, j):
				bad2 += 1
	_ok(bad2 == 0, "Belorgard's strip of the page equals the page (%d of %d cells differ)" % [bad2, F.N * F.APRON])
	for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var lone := RegionPageField.new()
		lone.setup_page(rg.design, Vector2i(1, 0), rg.seed_val)
		var ls: Array = lone.border_strip(side)
		var rs: Array = RegionPager._strip_of(page, side)
		_ok(ls[0] == rs[0] and ls[1] == rs[1], "strip %s without the page equals the page's own cells" % side)
	# ---- 3 the two floors
	var bh := bel.collision_heights()
	bad2 = 0
	var step_max := 0.0
	for j in 1025:
		if j > 0 and j < 1024 and bh[j * 1025 + 1024] != page.node_height(0, j):
			bad2 += 1
		step_max = maxf(step_max, absf(float(bel.cell_h(F.N - 1, mini(j * 2, F.N - 1)) - page.cell_h(0, mini(j * 2, F.N - 1))) * 0.25))
	_ok(bad2 == 0, "collision floors meet at the border (%d nodes differ); tallest step over it %.2f m" % [bad2, step_max])
	# ---- 4 streaming
	var at := [Vector3(0, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	await process_frame
	var space := vw.get_world_3d().direct_space_state
	await physics_frame
	_ok(_blocked(space, Vector3(250, 30, -18), Vector3(262, 30, -18)), "fence stands while the country is not loaded")
	_ok(vw.out_of_world(Vector3(300, 30, 0)) != "", "unloaded country is out of the world")
	var before := _count_nodes(rg)
	for cycle in 2:
		at[0] = Vector3(250, 5, -18)
		t = Time.get_ticks_msec()
		var want := rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return RegionGrid.rect_distance(b.rect, 250.0, -18.0) < RegionPager.LOAD_M).size()
		while Time.get_ticks_msec() - t < 240000 and int(rg.stats["blocks_live"]) < want:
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
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -30, z), 1)
				var hit := _ground_hit(space, q)
				if hit == INF:
					miss += 1
				else:
					off = maxf(off, absf(hit - vw.ground_y_at(x, z)))
			_ok(miss == 0, "no hole in the floor round the border (%d of 400 rays); largest gap to the cells %.2f m" % [miss, off])
			_ok(vw.out_of_world(Vector3(300, vw.ground_y_at(300, 0) + 1.0, 0)) == "", "loaded country is in the world")
		at[0] = Vector3(-1000, 5, 0)
		while Time.get_ticks_msec() - t < 400000 and (int(rg.stats["blocks_live"]) > 0 or (rg.pages[Vector2i(1, 0)] as RegionPager.Page).field != null):
			await process_frame
		await process_frame
		_ok(int(rg.stats["blocks_live"]) == 0 and _count_nodes(rg) == before, "cycle %d: let go; nodes %d, at first %d; static memory %.0f MB" % [cycle, _count_nodes(rg), before, OS.get_static_memory_usage() / 1048576.0])
	await physics_frame
	await physics_frame
	_ok(_blocked(space, Vector3(250, 30, -18), Vector3(262, 30, -18)), "the fence is back")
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
	print("REGION PAGES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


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
