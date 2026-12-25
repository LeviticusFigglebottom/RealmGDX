extends SceneTree
## M0 perf spike (b): GDScript content builders. Usage:
##   godot --headless --path spikes/perf --script res://tools/perf_b.gd -- <out.json> [reps=5] [parts=all|region|dungeon|chars]
## Times: one CottageBuilder house, SliceBuilder / RegionBuilder totals (+ a step breakdown whose output is
## checked against the normal build by hashing the voxels), DungeonBuilder total (+ breakdown), each
## character/prop builder, and memory of the dense 640 x 256 x 700 dungeon volume.

const PC := preload("res://tools/perf_common.gd")
const S := 1.0 / 16.0

var R := {}
var reps := 5


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "res://results/b.json"
	reps = int(args[1]) if args.size() > 1 else 5
	var parts: String = args[2] if args.size() > 2 else "all"
	R.reps = reps
	R.mem_start = PC.proc_mem()
	if parts in ["all", "region"]:
		_cottage()
		_slice()
		_region()
	if parts in ["all", "dungeon", "chars"]:
		_dungeon(parts != "chars")
	PC.save_json(out_path, R)
	print("PERF_B done -> ", out_path)
	print(JSON.stringify(R))
	quit()


func _time(c: Callable) -> int:
	var t := Time.get_ticks_usec()
	c.call()
	return Time.get_ticks_usec() - t


# ---------------- cottage ----------------

func _cottage() -> void:
	var pal := VoxelPalette.new()
	var us := []
	var fresh := []
	for rep in reps + 2:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(SliceBuilder.NX, SliceBuilder.NY, SliceBuilder.NZ))
		pal.apply_to(vol)
		var cb := CottageBuilder.new(vol, pal, SliceBuilder.HOUSE, 41)
		us.append(_time(cb.build))
	R.cottage_build = PC.stats(us)
	# Same house built into the full region (what slice/region does; volume size shouldn't matter).
	var vol2 := VoxelVolume.new()
	vol2.create(Vector3i(RegionBuilder.RX, RegionBuilder.RY, RegionBuilder.RZ))
	pal.apply_to(vol2)
	for rep in reps:
		fresh.append(_time(CottageBuilder.new(vol2, pal, SliceBuilder.HOUSE, 41).build))
	R.cottage_build_in_region_volume = PC.stats(fresh)
	# Also: a VoxelVolume method-call microbenchmark, to express the cottage in "calls".
	var vv := VoxelVolume.new()
	vv.create(Vector3i(64, 64, 64))
	var t := Time.get_ticks_usec()
	for i in 200000:
		vv.set_voxel(i & 63, (i >> 6) & 63, (i >> 12) & 63, 3)
	R.set_voxel_call_ns = (Time.get_ticks_usec() - t) * 1000.0 / 200000.0
	t = Time.get_ticks_usec()
	for i in 200000:
		pal.pick(&"plank", i & 63, (i >> 6) & 63, (i >> 12) & 63)
	R.pal_pick_call_ns = (Time.get_ticks_usec() - t) * 1000.0 / 200000.0


# ---------------- slice / region ----------------

func _slice() -> void:
	var us := []
	for rep in reps:
		var b := SliceBuilder.new()
		us.append(_time(b.build))
	R.slice_build_total = PC.stats(us)


func _region() -> void:
	var us := []
	var ref_hash := 0
	for rep in reps:
		var b := RegionBuilder.new()
		us.append(_time(b.build))
		if rep == 0:
			ref_hash = hash(b.volume.get_data())
		elif rep == 1:
			R.region_build_repeatable = hash(b.volume.get_data()) == ref_hash
	R.region_build_total = PC.stats(us)
	R.region_build_per_rep_ms = us.map(func(v: int) -> float: return v / 1000.0)
	R.mem_after_region_reps = PC.proc_mem()
	# Breakdown (replicates RegionBuilder.build + SliceBuilder.build step by step).
	var steps := {}
	for rep in reps:
		var b := RegionBuilder.new()
		var lap := func(name: String, c: Callable) -> void:
			var t := Time.get_ticks_usec()
			c.call()
			if not steps.has(name):
				steps[name] = []
			steps[name].append(Time.get_ticks_usec() - t)
		lap.call("0_prelude_stream", func() -> void:
			b.farm_h = roundi(SliceBuilder.base_h(RegionBuilder.FARM.get_center().x, RegionBuilder.FARM.get_center().y))
			b.stones_h = roundi(SliceBuilder.base_h(RegionBuilder.STONES.x, RegionBuilder.STONES.y) + SliceBuilder.cliff_h(RegionBuilder.STONES.x, RegionBuilder.STONES.y))
			b._trace_stream())
		lap.call("1_create_palette", func() -> void:
			b.volume.create(Vector3i(b.nx, b.ny, b.nz))
			b.pal.apply_to(b.volume))
		lap.call("2_terrain", b._terrain)
		lap.call("3_cottage", b._house)
		lap.call("4_tile_trees_rocks", func() -> void:
			for tr in [[52, 104, 52, &"leaf"], [262, 128, 46, &"autumn"], [284, 262, 50, &"leaf"], [34, 286, 44, &"leaf"], [232, 44, 48, &"leaf"], [80, 36, 40, &"leaf"]]:
				b._tree(tr[0], tr[1], tr[2], tr[3])
			for r in [[120, 150, 9], [220, 190, 7], [60, 200, 11], [290, 180, 8], [150, 40, 10], [30, 150, 6], [205, 290, 9]]:
				b._blob(r[0], b.gh(r[0], r[1]) + r[2] * 0.35, r[1], r[2] * 1.2, r[2] * 0.8, r[2], &"stone", 0.4))
		lap.call("5_fence_camp_dressing", func() -> void:
			b._fence()
			b._camp_props()
			b._dressing())
		var st := RegionStructures.new(b)
		lap.call("6_structures", func() -> void:
			b.flora = Flora.new(b.volume, b.pal)
			st.build())
		lap.call("7_forest", b._forest)
		lap.call("8_shore", b._shore)
		lap.call("9_water_levels", func() -> void: b._water_levels(st.dry_cells))
		if rep == 0:
			R.region_breakdown_matches_build = hash(b.volume.get_data()) == ref_hash
	var bd := {}
	for k in steps:
		bd[k] = PC.stats(steps[k])
		bd[k].per_rep_ms = steps[k].map(func(v: int) -> float: return v / 1000.0)
	R.region_build_breakdown = bd
	R.mem_after_region_breakdown = PC.proc_mem()


# ---------------- dungeon + characters ----------------

func _dungeon(full: bool) -> void:
	var us := []
	var ref_hash := 0
	var keep: DungeonBuilder
	var mem := {}
	for rep in (reps if full else 1):
		var b := DungeonBuilder.new()
		if rep == 0:
			mem.before_create = PC.proc_mem()
			b.volume.create(Vector3i(DungeonBuilder.NX, DungeonBuilder.NY, DungeonBuilder.NZ))
			mem.after_create_empty = PC.proc_mem()
		us.append(_time(b.build))
		if rep == 0:
			mem.after_build = PC.proc_mem()
			var t := Time.get_ticks_usec()
			b.volume.bake_sky()
			R.dungeon_bake_sky_whole_ms = (Time.get_ticks_usec() - t) / 1000.0
			var d := b.volume.get_data()
			mem.after_get_data_copy = PC.proc_mem()
			ref_hash = hash(d)
			var solid := d.size() - d.count(0)
			mem.voxels = d.size()
			mem.solid_voxels = solid
			d = PackedByteArray()
			# Meshing the whole dungeon (threaded build_chunks, 80-voxel chunks as the scene does).
			t = Time.get_ticks_usec()
			var ch := b.volume.build_chunks(80, S, Vector3.ZERO, true)
			R.dungeon_build_chunks80_ms = (Time.get_ticks_usec() - t) / 1000.0
			var verts := 0
			var idx := 0
			var coll := 0
			for e: Dictionary in ch:
				var m: ArrayMesh = e.mesh
				for s in m.get_surface_count():
					verts += m.surface_get_array_len(s)
					idx += m.surface_get_array_index_len(s)
				coll += (e.faces as PackedVector3Array).size()
			mem.after_build_chunks = PC.proc_mem()
			# vertex: pos 12 + normal 12 + color 16 + uv 8 + uv2 8 = 56 B uncompressed; index 4 B; collision 12 B/vertex
			mem.mesh = {chunks = ch.size(), vertices = verts, indices = idx, collision_vertices = coll,
				est_mesh_mib_uncompressed = snappedf((verts * 56.0 + idx * 4.0) / 1048576.0, 0.1),
				est_collision_mib = snappedf(coll * 12.0 / 1048576.0, 0.1)}
			ch.clear()
			keep = b
	R.dungeon_build_total = PC.stats(us)
	R.dense_volume_memory = mem
	if full:
		_dungeon_breakdown(ref_hash)
	_characters(keep)


func _dungeon_breakdown(ref_hash: int) -> void:
	var steps := {}
	for rep in reps:
		var b := DungeonBuilder.new()
		var lap := func(name: String, c: Callable) -> void:
			var t := Time.get_ticks_usec()
			c.call()
			if not steps.has(name):
				steps[name] = []
			steps[name].append(Time.get_ticks_usec() - t)
		lap.call("00_create_fill", func() -> void:
			b.volume.create(Vector3i(DungeonBuilder.NX, DungeonBuilder.NY, DungeonBuilder.NZ))
			b.pal.apply_to(b.volume)
			b.volume.fill_box(Vector3i.ZERO, Vector3i(DungeonBuilder.NX - 1, DungeonBuilder.NY - 1, DungeonBuilder.NZ - 1), b.pal.groups[&"drock"][1]))
		lap.call("01_carve_dress", func() -> void:
			for r: Dictionary in [DungeonBuilder.HALL, DungeonBuilder.TUNNEL_A, DungeonBuilder.TUNNEL_B, DungeonBuilder.TUNNEL_C, DungeonBuilder.TUNNEL_B2, DungeonBuilder.APPROACH]:
				b.carve(r.lo, r.hi)
			b._shaft()
			b.dress(DungeonBuilder.HALL, &"flag", &"rock")
			b.dress(DungeonBuilder.TUNNEL_A, &"dirt", &"plank")
			b.dress(DungeonBuilder.TUNNEL_B, &"dirt", &"plank")
			b.dress(DungeonBuilder.TUNNEL_C, &"dirt", &"plank")
			b.dress(DungeonBuilder.TUNNEL_B2, &"dirt", &"plank")
			b.dress(DungeonBuilder.APPROACH, &"flag", &"rock")
			b._dress_shaft())
		lap.call("02_stalactites_pillars", func() -> void:
			b._stalactites()
			b._pillar(Vector2i(236, 196))
			b._pillar(Vector2i(330, 196)))
		lap.call("03_tunnel_frames", func() -> void:
			b._tunnel_frames(DungeonBuilder.TUNNEL_A, 0)
			b._tunnel_frames(DungeonBuilder.TUNNEL_B, 2)
			b._tunnel_frames(DungeonBuilder.TUNNEL_C, 2)
			b._tunnel_frames(DungeonBuilder.TUNNEL_B2, 1)
			b._tunnel_frames({lo = DungeonBuilder.APPROACH.lo, hi = Vector3i(404, DungeonBuilder.APPROACH.hi.y, DungeonBuilder.APPROACH.hi.z)}, 0))
		lap.call("04_gallery_door_cavein_hall", func() -> void:
			b._gallery()
			b._door()
			b._cave_in()
			b._hall_dressing()
			b._gaol_arch()
			b._crawl()
			b._high_route())
		lap.call("05_chapel", DungeonChapel.new(b).build)
		lap.call("06_shop", DungeonShop.new(b).build)
		lap.call("07_inn", DungeonInn.new(b).build)
		var prison := DungeonPrison.new(b)
		lap.call("08_prison", prison.build)
		lap.call("09_undercroft", DungeonUndercroft.new(b).build)
		lap.call("10_grates_floorhole", func() -> void:
			prison.open_grates()
			b._floor_hole())
		lap.call("11_life", DungeonLife.new(b).build)
		if rep == 0:
			R.dungeon_breakdown_matches_build = hash(b.volume.get_data()) == ref_hash
	var bd := {}
	for k in steps:
		bd[k] = PC.stats(steps[k])
	R.dungeon_build_breakdown = bd


func _characters(b: DungeonBuilder) -> void:
	var n := maxi(reps * 4, 20)
	var pal := b.pal
	var c := {}
	var run := func(name: String, f: Callable) -> void:
		var us := []
		for i in n:
			us.append(_time(f))
		c[name] = PC.stats(us)
	run.call("villager", func() -> void: VillagerBuilder.new(pal).build())
	run.call("trader", func() -> void:
		var t := TraderBuilder.new(pal)
		t.build()
		t.parts())
	run.call("innkeeper", func() -> void:
		var t := InnkeeperBuilder.new(pal)
		t.build()
		t.parts())
	run.call("prisoner", func() -> void:
		var t := PrisonerBuilder.new(pal)
		t.build()
		t.parts())
	run.call("goblin_priest", func() -> void:
		var t := GoblinPriestBuilder.new(pal)
		t.build()
		t.parts())
	var pi := 0
	for spot: Dictionary in b.anchors.get("patrons", []):
		var recipe: Dictionary = spot.recipe
		run.call("patron_%02d" % pi, func() -> void:
			var p := PatronBuilder.new(recipe)
			p.build()
			p.parts())
		pi += 1
	var si := 0
	for spot: Dictionary in b.anchors.get("skeletons", []):
		var pose: StringName = spot.pose
		run.call("skeleton_%02d_%s" % [si, pose], func() -> void:
			var p := SkeletonBuilder.new(pose)
			p.build()
			p.parts())
		si += 1
	var db := DoorBuilder.new(pal)
	var doors: Array = b.anchors.doors
	run.call("door_all_%d" % doors.size(), func() -> void:
		for spot: Dictionary in doors:
			db.build(spot.w, spot.h - 1, spot.get("number", 0), spot.get("style", &"plain"), false))
	# Mesh cost of one character volume (what an NPC assembler adds on top of the builder).
	var vol := VillagerBuilder.new(pal).build()
	var sz := vol.get_size()
	var us := []
	for i in n:
		var t := Time.get_ticks_usec()
		vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
		us.append(Time.get_ticks_usec() - t)
	c.villager_build_mesh = PC.stats(us)
	c.villager_size = str(sz)
	R.characters = c
