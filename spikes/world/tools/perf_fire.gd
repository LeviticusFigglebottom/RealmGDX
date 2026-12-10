extends SceneTree
## M2 perf harness: the M0/M1 house fire (perf_c.gd cottage128 heavy) made deterministic, for A/B runs.
##   godot --headless --fixed-fps 30 --path spikes/world --script res://tools/perf_fire.gd -- out=<json> [key=value ...]
## What differs from perf_c: the 20 actors follow SCRIPTED paths (a pure function of actor index and tick, on the
## initial terrain), and everything the sim sees from them (arsonist heat, samples, probes, the remesh focus) uses
## those scripted positions, never physics results. So the simulation input is identical run to run and between
## A/B variants, and `state_md5` (cells + temperatures after the last tick) must match across runs.
## Options:
##   mode=legacy|batch   legacy: per chunk VoxelVolume.build_mesh + build_collision and MatterSim.build_liquid_mesh +
##                       build_gas_mesh on the main thread (the M1 path); batch: MatterRemesher (worker threads).
##   budget=N            voxel chunks remeshed per tick (0 = all dirty)            [default 2]
##   fbudget=N           fluid/gas chunks remeshed per tick (0 = all)              [default 0]
##   mover=body|voxel|none  body: 20 CharacterBody3D move_and_slide on the bubble trimesh (M1);
##                       voxel: VoxelMover.move_batch on the volume; none: no movement cost   [default body]
##   collision=1|0       build voxel collision faces for remeshed chunks           [default 1]
##   inc=0|1, wcommit=0|1  batch only: incremental per-layer voxel meshing; ArrayMesh commit on the workers [1, 1]
##   verify=1            also run the legacy builders on every chunk the batch path built and compare the arrays
##                       (outside the timed sections); reports mismatches and a mesh digest
##   ticks=N             scenario ticks (default 300; 60 settle ticks before)

const PC := preload("res://tools/perf_common.gd")
const SETTLE := 60
const ACTORS := 20

var R := {}
var out_path := "res://results/perf_fire.json"
var opt := {mode = "legacy", budget = 2, fbudget = 0, mover = "body", collision = 1, verify = 0, ticks = 300, inc = 1, wcommit = 1}
var m: Object
var rem: Object
var mover: Object
var vol: VoxelVolume
var pal: VoxelPalette
var cs := 1.0 / 16.0
var chunk := 32
var size := Vector3i()
var ground := PackedInt32Array()   # initial column tops (actor paths are laid on these)
var bodies: Array[CharacterBody3D] = []
var vpos := PackedVector3Array()   # voxel mover state (metres)
var vvel := PackedVector3Array()
var paths := []                    # per actor: [cx, cz, radius, phase, omega]
var rng := RandomNumberGenerator.new()
var tick := 0
var T := {}
var dirty_n := []
var fluid_n := []
var backlog := []
var fbacklog := []
var verify_bad := 0
var verify_checked := 0
var mesh_hash := HashingContext.new()
var ids := {}
var roof := Vector3()
var on_floor_frac := []
var work_us := []     # batch: summed worker time per tick
var commit_us := []   # batch: main-thread ArrayMesh/packed commit per tick
var kind_us := {}     # batch: per item kind, summed worker time per tick
var kind_max_us := {} # batch: per item kind, the slowest single item per tick


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() != 2:
			continue
		if kv[0] == "out":
			out_path = kv[1]
		elif opt.has(kv[0]):
			opt[kv[0]] = kv[1] if typeof(opt[kv[0]]) == TYPE_STRING else int(kv[1])
	R.options = opt.duplicate()
	R.physics_engine = str(ProjectSettings.get_setting("physics/3d/physics_engine"))
	rng.seed = 7
	Engine.physics_ticks_per_second = 30
	mesh_hash.start(HashingContext.HASH_MD5)
	var t0 := Time.get_ticks_usec()
	_setup()
	R.setup_ms = (Time.get_ticks_usec() - t0) / 1000.0
	for k in ["actors_move", "actors_sample", "sim_step", "events", "remesh_voxel", "remesh_fluid", "lights", "tick_total"]:
		T[k] = []


func _setup() -> void:
	var full := VoxelVolume.new()
	full.create(Vector3i(RegionBuilder.RX, RegionBuilder.RY, RegionBuilder.RZ))
	full.set_data(FileAccess.get_file_as_bytes("res://cache/region.bin"))
	var fs := full.get_size()
	var fdata := full.get_data()
	pal = VoxelPalette.new()
	size = Vector3i(128, 96, 128)
	var hc := Vector2i(172, 142)
	var ground_c := full.get_column_top(SliceBuilder.HOUSE.x0 - 14, hc.y)
	var origin := Vector3i(hc.x - size.x / 2, maxi(ground_c - 16, 0), hc.y - size.z / 2)
	origin.x = clampi(origin.x, 0, fs.x - size.x)
	origin.z = clampi(origin.z, 0, fs.z - size.z)
	R.origin = str(origin)
	var buf := PackedByteArray()
	for y in size.y:
		for z in size.z:
			var base := fs.x * ((origin.z + z) + fs.z * (origin.y + y)) + origin.x
			buf.append_array(fdata.slice(base, base + size.x))
	fdata = PackedByteArray()
	full = null
	R.input_md5 = _md5(buf)
	vol = VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	vol.set_data(buf)
	m = ClassDB.instantiate("MatterSim")
	m.create(size, cs)
	m.set_ambient(18.0)
	_materials()
	var p2m := PackedInt32Array()
	p2m.resize(256)
	p2m.fill(ids.stone)
	p2m[0] = 0
	var map := {
		wood = ["wood", "plank", "oak", "trunk", "bark", "pinebark", "birch", "deadwood", "ligger", "paint", "belt", "boot", "char"],
		thatch = ["thatch", "straw", "ridge", "hay", "wheat", "canvas", "rope"],
		foliage = ["leaf", "autumn", "oakleaf", "birchleaf", "pine", "bush", "reed", "flower", "lily", "grass", "tuft", "crop", "fern", "moss", "litter"],
		dirt = ["dirt", "path", "sand", "soil", "mud", "silt"],
		plaster = ["plast"],
		iron = ["iron", "lead"],
		glass = ["glass", "pane", "lamp"],
	}
	for matname in map:
		for g in map[matname]:
			if pal.groups.has(StringName(g)):
				for pid in pal.groups[StringName(g)]:
					p2m[pid] = ids[matname]
	m.import_volume(vol, p2m)
	m.set_target(vol, chunk)
	m.set_step_rate(30.0)
	m.set_focus(Vector3(size) * 0.5, 4000.0)
	if opt.mode == "batch":
		rem = ClassDB.instantiate("MatterRemesher")
		rem.set_incremental(opt.inc == 1)
		rem.set_commit_on_workers(opt.wcommit == 1)
	# initial terrain heights for the scripted paths
	ground.resize(size.x * size.z)
	for z in size.z:
		for x in size.x:
			ground[z * size.x + x] = vol.get_column_top(x, z)
	var t := Time.get_ticks_usec()
	var faces := vol.build_collision(Vector2i.ZERO, Vector2i(size.x, size.z), cs, Vector3.ZERO)
	R.initial_collision_ms = (Time.get_ticks_usec() - t) / 1000.0
	R.collision_triangles = faces.size() / 3
	var cx := size.x / 2
	var cz := size.z / 2
	roof = Vector3(cx, vol.get_column_top(cx, cz), cz)
	R.roof_cell = str(roof)
	# scripted paths: circles of 6..20 cells radius around random centres, walking at ~1.4 m/s
	for i in ACTORS:
		var c := Vector2(rng.randi_range(24, size.x - 25), rng.randi_range(24, size.z - 25))
		var r := rng.randf_range(6.0, 20.0)
		paths.append([c.x, c.y, r, rng.randf_range(0.0, TAU), (1.4 / cs / 30.0) / r * (1.0 if i % 2 == 0 else -1.0)])
	if opt.mover == "body":
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var sb := StaticBody3D.new()
		var csn := CollisionShape3D.new()
		csn.shape = shape
		sb.add_child(csn)
		root.add_child(sb)
		var cap := CapsuleShape3D.new()
		cap.radius = 0.25
		cap.height = 1.6
		for i in ACTORS:
			var a := CharacterBody3D.new()
			var col := CollisionShape3D.new()
			col.shape = cap
			a.add_child(col)
			a.position = _scripted(i, 0)
			root.add_child(a)
			bodies.append(a)
	elif opt.mover == "voxel":
		mover = ClassDB.instantiate("VoxelMover")
		mover.configure(0.25, 1.6, 0.4, cs)
		for i in ACTORS:
			vpos.append(_scripted(i, 0))
			vvel.append(Vector3.ZERO)


## Scripted actor position (metres; capsule centre 0.9 m above the initial ground). Pure function of (i, tick).
func _scripted(i: int, t: int) -> Vector3:
	var p: Array = paths[i]
	var a: float = p[3] + p[4] * t
	var x := clampi(int(p[0] + cos(a) * p[2]), 1, size.x - 2)
	var z := clampi(int(p[1] + sin(a) * p[2]), 1, size.z - 2)
	var fx: float = p[0] + cos(a) * p[2]
	var fz: float = p[1] + sin(a) * p[2]
	return Vector3(fx, ground[z * size.x + x] + 1, fz) * cs + Vector3(0, 0.9, 0)


func _materials() -> void:
	var d := func(def: Dictionary) -> void: m.define_material(def)
	d.call({name = "air", phase = "gas", density = 0.0012, heat_capacity = 1.0, conductivity = 0.05, oxidizer = 1.0})
	d.call({name = "stone", phase = "solid", density = 2.6, heat_capacity = 0.8, conductivity = 2.5, melt = 1100.0, melt_into = "lava", hardness = 0.9})
	d.call({name = "dirt", phase = "solid", density = 1.5, heat_capacity = 1.0, conductivity = 0.4, porosity = 0.4, hardness = 0.5})
	d.call({name = "plaster", phase = "solid", density = 1.4, conductivity = 0.3, porosity = 0.3, brittle = 0.4, shatter_into = "sand", hardness = 0.4})
	d.call({name = "wood", phase = "solid", density = 0.6, heat_capacity = 1.7, conductivity = 0.15, ignite = 250.0, fuel = 1.5, burn_temp = 800.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.5, porosity = 0.6, hardness = 0.4})
	d.call({name = "thatch", phase = "solid", density = 0.2, heat_capacity = 1.3, conductivity = 0.08, ignite = 200.0, fuel = 1.0, burn_temp = 750.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.7, porosity = 0.8, hardness = 0.2})
	d.call({name = "foliage", phase = "solid", density = 0.3, heat_capacity = 2.0, conductivity = 0.1, ignite = 230.0, fuel = 1.5, burn_temp = 650.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.6, porosity = 0.5, hardness = 0.1})
	d.call({name = "iron", phase = "solid", density = 7.8, heat_capacity = 0.45, conductivity = 8.0, electric = 1.0, melt = 1500.0, melt_into = "lava", glow_temp = 500.0})
	d.call({name = "glass", phase = "solid", density = 2.5, brittle = 0.8, shatter_into = "sand"})
	d.call({name = "water", phase = "liquid", density = 1.0, viscosity = 0.1, heat_capacity = 4.2, conductivity = 0.6, freeze = 0.0, freeze_into = "ice", boil = 100.0, boil_into = "steam", electric = 0.3, style = 3})
	d.call({name = "ice", phase = "solid", density = 0.92, melt = 0.0, melt_into = "water"})
	d.call({name = "steam", phase = "gas", density = 0.0006, condense = 90.0, condense_into = "water", lifetime = 3.0, decay_into = "air"})
	d.call({name = "lava", phase = "liquid", density = 3.0, viscosity = 0.9, spawn_temp = 1200.0, emit_temp = 1200.0, freeze = 900.0, freeze_into = "stone", glow_temp = 600.0, emission = 2.0})
	d.call({name = "ash", phase = "powder", density = 0.5, slide = 0.7})
	d.call({name = "sand", phase = "powder", density = 1.6, slide = 0.4})
	d.call({name = "fire", phase = "gas", density = 0.0003, spawn_temp = 900.0, emit_temp = 900.0, lifetime = 0.5, decay_into = "smoke", glow_temp = 500.0, emission = 3.0, style = 1})
	d.call({name = "smoke", phase = "gas", density = 0.0008, lifetime = 2.0, decay_into = "air"})
	m.link_materials()
	for n in ["air", "stone", "dirt", "plaster", "wood", "thatch", "foliage", "iron", "glass", "water", "ash", "fire", "smoke"]:
		ids[n] = m.get_material_id(n)
	if pal.groups.has(&"ash"):
		m.set_hot_shades(PackedInt32Array(pal.groups[&"ash"]))


func _process(_delta: float) -> bool:
	if tick >= SETTLE + opt.ticks:
		_finish()
		return true
	var t_all := Time.get_ticks_usec()
	var s := tick - SETTLE
	var t := Time.get_ticks_usec()
	if s == 0:   # heavy: ignite the roof, the whole roof volume and the four corner posts
		for o in [Vector3(-6, 0, 0), Vector3(6, -2, 3), Vector3(0, -3, -6)]:
			m.add_heat(roof + o, 4.0, 800.0)
		m.add_heat(roof - Vector3(0, 12, 0), 36.0, 700.0)
		for o in [Vector3(-34, -50, -26), Vector3(34, -50, -26), Vector3(-34, -50, 26), Vector3(34, -50, 26)]:
			m.add_heat(roof + o, 5.0, 700.0)
	if s >= 30 and s % 15 == 0:
		for k in 2:
			m.add_heat(_scripted(k, tick) / cs, 2.0, 400.0)
	if s == 90:
		var lo := Vector3i(int(size.x * 0.15), int(roof.y) - 10, int(size.z * 0.15))
		var hi := lo + Vector3i(int(size.x * 0.25), 8, int(size.z * 0.25))
		m.paint_box(lo, hi, ids.water, false)
	if s >= 120 and s % 6 == 0:   # bucket chain; offsets from a seeded stream that only this uses
		m.paint(roof + Vector3(rng.randf_range(-8, 8), 6, rng.randf_range(-8, 8)), 2.0, ids.water)
	if s in [150, 200, 250]:
		m.discharge(roof + Vector3(0, 2, 0), 150.0, 0.3)
	T.events.append(Time.get_ticks_usec() - t)
	# actors read the sim at their scripted positions
	t = Time.get_ticks_usec()
	for i in ACTORS:
		var c := _scripted(i, tick) / cs
		m.sample(c, 0.5 / cs)
		m.probe(Vector3i(c))
	T.actors_sample.append(Time.get_ticks_usec() - t)
	# actors move toward their next scripted position (cost only; the sim never sees the result)
	t = Time.get_ticks_usec()
	_move_actors()
	T.actors_move.append(Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	m.step_once()
	T.sim_step.append(Time.get_ticks_usec() - t)
	# remesh
	var focus := PackedVector3Array([_scripted(0, tick) / cs])
	t = Time.get_ticks_usec()
	var dirty: PackedInt32Array
	var fluid: PackedInt32Array
	var g: Vector2i = m.get_chunk_grid()
	if opt.mode == "batch":
		dirty = rem.take_chunks(m, 0, opt.budget, focus)
		fluid = rem.take_chunks(m, 1, opt.fbudget, focus)
		var flags := 1 | 4 | 8 | (2 if opt.collision == 1 else 0)
		var res: Dictionary = rem.build(m, dirty, fluid, cs, Vector3.ZERO, flags)
		var tm: Dictionary = rem.get_last_timing()
		work_us.append(tm.work_usec)
		for kk in ["mesh", "collision", "liquid", "gas"]:
			if not kind_us.has(kk):
				kind_us[kk] = []
				kind_max_us[kk] = []
			kind_us[kk].append(tm[kk + "_usec"])
			kind_max_us[kk].append(tm[kk + "_max_usec"])
		commit_us.append(tm.commit_usec)
		T.remesh_voxel.append(Time.get_ticks_usec() - t)   # one parallel build covers both; split below
		T.remesh_fluid.append(0)
		if opt.verify == 1:
			_verify(res, g)
	else:
		dirty = m.take_dirty_chunks() if opt.budget <= 0 else m.take_dirty_chunks_budget(opt.budget, focus[0])
		for c in dirty:
			var a := Vector2i((c % g.x) * chunk, (c / g.x) * chunk)
			var mesh: ArrayMesh = vol.build_mesh(a, a + Vector2i(chunk, chunk), cs, Vector3.ZERO)
			if opt.collision == 1:
				var f := vol.build_collision(a, a + Vector2i(chunk, chunk), cs, Vector3.ZERO)
		T.remesh_voxel.append(Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
		fluid = m.take_fluid_chunks()
		if opt.fbudget > 0 and fluid.size() > opt.fbudget:
			fluid = fluid.slice(0, opt.fbudget)   # (legacy path has no fluid budget; slicing drops the rest)
		for c in fluid:
			m.build_liquid_mesh(c, cs, Vector3.ZERO)
			m.build_gas_mesh(c, cs, Vector3.ZERO)
		T.remesh_fluid.append(Time.get_ticks_usec() - t)
	dirty_n.append(dirty.size())
	fluid_n.append(fluid.size())
	t = Time.get_ticks_usec()
	m.get_lights(8)
	m.get_arcs()
	T.lights.append(Time.get_ticks_usec() - t)
	var vt: int = 0
	if opt.verify == 1:
		vt = _verify_cost
		_verify_cost = 0
	T.tick_total.append(Time.get_ticks_usec() - t_all - vt)
	if opt.mode == "batch":
		backlog.append(rem.pending(m, 0))
		fbacklog.append(rem.pending(m, 1))
	tick += 1
	return false


var _verify_cost := 0


func _verify(res: Dictionary, g: Vector2i) -> void:
	var t := Time.get_ticks_usec()
	for d: Dictionary in res.voxel:
		var c: int = d.chunk
		var a := Vector2i((c % g.x) * chunk, (c / g.x) * chunk)
		var ref: ArrayMesh = vol.build_mesh(a, a + Vector2i(chunk, chunk), cs, Vector3.ZERO)
		verify_checked += 1
		if not _same_mesh(ref, d.mesh):
			verify_bad += 1
		if d.has("faces"):
			var rf := vol.build_collision(a, a + Vector2i(chunk, chunk), cs, Vector3.ZERO)
			if rf != d.faces:
				verify_bad += 1
			mesh_hash.update(d.faces.to_byte_array())
		_hash_mesh(d.mesh)
	for d: Dictionary in res.fluid:
		var c: int = d.chunk
		verify_checked += 1
		if not _same_mesh(m.build_liquid_mesh(c, cs, Vector3.ZERO), d.liquid):
			verify_bad += 1
		if not _same_mesh(m.build_gas_mesh(c, cs, Vector3.ZERO), d.gas):
			verify_bad += 1
		_hash_mesh(d.liquid)
		_hash_mesh(d.gas)
	_verify_cost += Time.get_ticks_usec() - t


func _same_mesh(a: ArrayMesh, b: ArrayMesh) -> bool:
	if a.get_surface_count() != b.get_surface_count():
		return false
	for s in a.get_surface_count():
		if a.surface_get_name(s) != b.surface_get_name(s):
			return false
		var x := a.surface_get_arrays(s)
		var y := b.surface_get_arrays(s)
		for k in x.size():
			if x[k] != y[k]:
				return false
	return true


func _hash_mesh(a: ArrayMesh) -> void:
	for s in a.get_surface_count():
		var arr := a.surface_get_arrays(s)
		mesh_hash.update(var_to_bytes(arr))


func _move_actors() -> void:
	if opt.mover == "body":
		for i in ACTORS:
			var a := bodies[i]
			var h := _steer(_scripted(i, tick + 1) - a.position)
			a.velocity = Vector3(h.x, a.velocity.y - 9.8 / 30.0, h.z)
			a.move_and_slide()
	elif opt.mover == "voxel":
		for i in ACTORS:
			var h := _steer(_scripted(i, tick + 1) - vpos[i])
			vvel[i] = Vector3(h.x, vvel[i].y - 9.8 / 30.0, h.z)
		var r: Dictionary = mover.move_batch(vol, vpos, vvel, 1.0 / 30.0)
		vpos = r.positions
		vvel = r.velocities
		var fl: PackedByteArray = r.on_floor
		var n := 0
		for b in fl:
			n += b
		on_floor_frac.append(float(n) / ACTORS)


## Horizontal velocity toward the scripted point, capped at 2.8 m/s (twice the path speed, so a mover that was
## blocked catches up but never gets a runaway velocity).
func _steer(to: Vector3) -> Vector3:
	var h := Vector3(to.x, 0, to.z) * 30.0
	return h.limit_length(2.8)


func _md5(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish().hex_encode()


func _finish() -> void:
	var scenario := {}
	for k in T:
		scenario[k] = PC.stats(T[k].slice(SETTLE))
	R.scenario_ticks = scenario
	R.settle_tick_total = PC.stats(T.tick_total.slice(0, SETTLE))
	var cnt := func(a: Array) -> Dictionary:
		var b := a.slice(SETTLE)
		var mx := 0
		var tot := 0
		for v in b:
			mx = maxi(mx, v)
			tot += v
		return {max = mx, mean = snappedf(float(tot) / maxi(b.size(), 1), 0.01)}
	R.dirty_per_tick = cnt.call(dirty_n)
	R.fluid_per_tick = cnt.call(fluid_n)
	if not backlog.is_empty():
		R.voxel_backlog = cnt.call(backlog)
		R.fluid_backlog = cnt.call(fbacklog)
	if not work_us.is_empty():
		R.batch_worker_sum = PC.stats(work_us.slice(SETTLE))
		R.batch_commit = PC.stats(commit_us.slice(SETTLE))
		var kd := {}
		for kk in kind_us:
			kd[kk] = {sum = PC.stats(kind_us[kk].slice(SETTLE)), slowest_item = PC.stats(kind_max_us[kk].slice(SETTLE))}
		R.batch_kinds = kd
	if not on_floor_frac.is_empty():
		var s := 0.0
		for v in on_floor_frac:
			s += v
		R.voxel_mover_on_floor_mean = snappedf(s / on_floor_frac.size(), 0.001)
	# state digest: every cell id and temperature after the last tick
	var sz: Vector3i = m.get_size()
	var cells := PackedByteArray()
	cells.resize(sz.x * sz.y * sz.z)
	var temps := PackedFloat32Array()
	temps.resize(sz.x * sz.y * sz.z)
	var i := 0
	var mats := {}
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				var c := Vector3i(x, y, z)
				var id: int = m.get_cell(c)
				cells[i] = id
				temps[i] = m.get_temperature(c)
				mats[id] = mats.get(id, 0) + 1
				i += 1
	R.state_md5 = _md5(cells + temps.to_byte_array())
	R.voxels_md5 = _md5(vol.get_data())
	var census := {}
	for id in mats:
		census[m.get_material_name(id)] = mats[id]
	R.census_end = census
	if opt.verify == 1:
		R.verify = {checked = verify_checked, mismatches = verify_bad, mesh_md5 = mesh_hash.finish().hex_encode()}
	PC.save_json(out_path, R)
	print("PERF_FIRE done -> ", out_path)
	print(JSON.stringify({options = opt, tick = scenario.tick_total, state_md5 = R.state_md5, verify = R.get("verify", {})}))
