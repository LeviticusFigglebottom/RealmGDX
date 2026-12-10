extends SceneTree
## M0 perf spike (c): MatterSim fire + flood + shock with 20 kinematic actors, 30 Hz.
##   godot --headless --path spikes/perf --script res://tools/perf_c.gd -- <out.json> <scenario>
## scenario: cottage128 (128x96x128 cells at 1/16 m around the cottage, from the real region voxels),
##           street256 (256x128x256 at 1/16 m), region_q (whole region 192x64x176 at 1/4 m, downsampled).
## Needs res://cache/region.bin (written by perf_a). Timeline: 60 settle ticks (everything wakes on import),
## then 300 scenario ticks (10 s at 30 Hz): ignite the roof, arsonist actors, a flood surge, bucket-chain
## water, three lightning discharges. Each tick: actors move_and_slide on voxel collision and sample the sim,
## the sim steps once, and dirty chunks are remeshed (voxel mesh + collision, liquid + gas meshes).

const PC := preload("res://tools/perf_common.gd")
const SETTLE := 60
const TICKS := 300
const ACTORS := 20

var R := {}
var out_path := ""
var scen := ""
var m: Object
var vol: VoxelVolume
var pal: VoxelPalette
var cs := 1.0 / 16.0          # metres per cell
var chunk := 32
var size := Vector3i()
var actors: Array[CharacterBody3D] = []
var goals: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var static_body: StaticBody3D
var tick := 0
var T := {}                   # component -> Array of usec per tick
var dirty_mesh_us := []       # per dirty chunk: voxel mesh + collision
var fluid_mesh_us := []       # per fluid chunk: liquid + gas mesh
var counts := {dirty = [], fluid = [], awake = [], stepped = [], energized = []}
var ids := {}
var roof := Vector3()
var ground_c := 0
var heavy := false   # "heavy": the whole roof is set alight at once and fuels burn through ~3x faster
var budget := 0      # M1 V10: max dirty voxel chunks remeshed per tick (0 = all); args[3] = "budget=N"
var backlog := []    # dirty chunks left for later ticks, per tick


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_path = args[0] if args.size() > 0 else "res://results/c.json"
	scen = args[1] if args.size() > 1 else "cottage128"
	heavy = args.size() > 2 and args[2] == "heavy"
	for a in args:
		if a.begins_with("budget="):
			budget = int(a.substr(7))
	R.remesh_budget = budget
	R.scenario = scen
	R.intensity = "heavy" if heavy else "light"
	R.physics_engine = str(ProjectSettings.get_setting("physics/3d/physics_engine"))
	rng.seed = 7
	Engine.physics_ticks_per_second = 30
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
	var origin := Vector3i()
	var step := 1
	match scen:
		"cottage128":
			size = Vector3i(128, 96, 128)
		"street256":
			size = Vector3i(256, 128, 256)
		"region_q":
			size = Vector3i(192, 64, 176)
			step = 4
			cs = 0.25
			chunk = 16
	var hc := Vector2i(172, 142)   # cottage centre (SliceBuilder.HOUSE)
	ground_c = full.get_column_top(SliceBuilder.HOUSE.x0 - 14, hc.y)   # terrain just west of the house (not the roof)
	R.ground_y = ground_c
	if step == 1:
		origin = Vector3i(hc.x - size.x / 2, maxi(ground_c - 16, 0), hc.y - size.z / 2)
		origin.x = clampi(origin.x, 0, fs.x - size.x)
		origin.z = clampi(origin.z, 0, fs.z - size.z)
	R.size = str(size)
	R.cells = size.x * size.y * size.z
	R.cell_m = cs
	R.origin = str(origin)
	# Extract (or downsample) into the bubble volume.
	var buf := PackedByteArray()
	if step == 1:
		for y in size.y:
			for z in size.z:
				var base := fs.x * ((origin.z + z) + fs.z * (origin.y + y)) + origin.x
				buf.append_array(fdata.slice(base, base + size.x))
	else:
		buf.resize(size.x * size.y * size.z)
		var i := 0
		for y in size.y:
			for z in size.z:
				for x in size.x:
					buf[i] = fdata[(x * 4 + 2) + fs.x * ((z * 4 + 2) + fs.z * (y * 4 + 2))]
					i += 1
	fdata = PackedByteArray()
	full = null
	vol = VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	vol.set_data(buf)

	m = ClassDB.instantiate("MatterSim")
	var mem0 := PC.proc_mem()
	m.create(size, cs)
	R.mem_sim_create = {before = mem0, after = PC.proc_mem()}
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
	var t := Time.get_ticks_usec()
	m.import_volume(vol, p2m)
	R.import_volume_ms = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	m.set_target(vol, chunk)
	R.set_target_ms = (Time.get_ticks_usec() - t) / 1000.0
	R.chunk_grid = str(m.get_chunk_grid())
	R.chunk = chunk
	m.set_step_rate(30.0)
	m.set_focus(Vector3(size) * 0.5, 4000.0)
	# Ground collision for the actors (the whole bubble) + the initial voxel meshes.
	t = Time.get_ticks_usec()
	var faces := vol.build_collision(Vector2i.ZERO, Vector2i(size.x, size.z), cs, Vector3.ZERO)
	R.collision_triangles = faces.size() / 3
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	static_body = StaticBody3D.new()
	var csn := CollisionShape3D.new()
	csn.shape = shape
	static_body.add_child(csn)
	root.add_child(static_body)
	R.initial_collision_ms = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	vol.build_chunks(chunk, cs, Vector3.ZERO, false)
	R.initial_mesh_ms = (Time.get_ticks_usec() - t) / 1000.0
	# Roof point: the highest solid column near the bubble centre (cottage ridge for the 1/16 m scenes).
	var cx := size.x / 2
	var cz := size.z / 2
	roof = Vector3(cx, vol.get_column_top(cx, cz), cz)
	R.roof_cell = str(roof)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.25
	cap.height = 1.6
	for i in ACTORS:
		var a := CharacterBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = cap
		a.add_child(col)
		var p := _rand_cell()
		a.position = Vector3(p.x, vol.get_column_top(p.x, p.y) + 2, p.y) * cs + Vector3(0, 0.9, 0)
		root.add_child(a)
		actors.append(a)
		goals.append(_rand_goal())


func _rand_cell() -> Vector2i:
	return Vector2i(rng.randi_range(4, size.x - 5), rng.randi_range(4, size.z - 5))


func _rand_goal() -> Vector3:
	var c := _rand_cell()
	return Vector3(c.x, 0, c.y) * cs


func _materials() -> void:
	var d := func(def: Dictionary) -> void: m.define_material(def)
	d.call({name = "air", phase = "gas", density = 0.0012, heat_capacity = 1.0, conductivity = 0.05, oxidizer = 1.0})
	d.call({name = "stone", phase = "solid", density = 2.6, heat_capacity = 0.8, conductivity = 2.5, melt = 1100.0, melt_into = "lava", hardness = 0.9})
	d.call({name = "dirt", phase = "solid", density = 1.5, heat_capacity = 1.0, conductivity = 0.4, porosity = 0.4, hardness = 0.5})
	d.call({name = "plaster", phase = "solid", density = 1.4, conductivity = 0.3, porosity = 0.3, brittle = 0.4, shatter_into = "sand", hardness = 0.4})
	var fw := 1.5 if heavy else 5.0
	var ft := 1.0 if heavy else 3.0
	d.call({name = "wood", phase = "solid", density = 0.6, heat_capacity = 1.7, conductivity = 0.15, ignite = 250.0, fuel = fw, burn_temp = 800.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.5, porosity = 0.6, hardness = 0.4})
	d.call({name = "thatch", phase = "solid", density = 0.2, heat_capacity = 1.3, conductivity = 0.08, ignite = 200.0, fuel = ft, burn_temp = 750.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.7, porosity = 0.8, hardness = 0.2})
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
	if tick >= SETTLE + TICKS:
		_finish()
		return true
	var t_all := Time.get_ticks_usec()
	var s := tick - SETTLE
	# --- scripted events (scenario ticks only)
	var t := Time.get_ticks_usec()
	var unit := 1.0 / 16.0 / cs   # event radii are authored in 1/16 m cells
	if s == 0:
		for o in [Vector3(-6, 0, 0), Vector3(6, -2, 3), Vector3(0, -3, -6)]:
			m.add_heat(roof + o * unit, 4.0 * unit, 800.0)
		if heavy:   # fully involved: heat the whole roof volume and the four corner posts
			m.add_heat(roof - Vector3(0, 12, 0) * unit, 36.0 * unit, 700.0)
			for o in [Vector3(-34, -50, -26), Vector3(34, -50, -26), Vector3(-34, -50, 26), Vector3(34, -50, 26)]:
				m.add_heat(roof + o * unit, 5.0 * unit, 700.0)
	if s >= 30 and s % 15 == 0:   # two arsonists with torches
		for k in 2:
			m.add_heat(actors[k].position / cs, 2.0 * unit, 400.0)
	if s == 90:                    # flood surge: a slab of water dropped beside the house
		var lo := Vector3i(int(size.x * 0.15), int(roof.y) - int(10 * unit), int(size.z * 0.15))
		var hi := lo + Vector3i(int(size.x * 0.25), maxi(int(8 * unit), 2), int(size.z * 0.25))
		m.paint_box(lo, hi, ids.water, false)
	if s >= 120 and s % 6 == 0:    # bucket chain: a dollop of water onto the roof every 0.2 s
		m.paint(roof + Vector3(rng.randf_range(-8, 8), 6, rng.randf_range(-8, 8)) * unit, 2.0 * unit, ids.water)
	if s in [150, 200, 250]:       # lightning
		m.discharge(roof + Vector3(0, 2, 0), 150.0, 0.3)
	T.events.append(Time.get_ticks_usec() - t)
	# --- actors: kinematic walk on the voxel collision
	t = Time.get_ticks_usec()
	for i in actors.size():
		var a := actors[i]
		var to := goals[i] - Vector3(a.position.x, 0, a.position.z)
		if to.length() < 0.5:
			goals[i] = _rand_goal()
		var v := to.normalized() * 1.4
		a.velocity = Vector3(v.x, a.velocity.y - 9.8 / 30.0, v.z)
		a.move_and_slide()
	T.actors_move.append(Time.get_ticks_usec() - t)
	# --- actors read the sim (heat / wet / charge where they stand)
	t = Time.get_ticks_usec()
	for a in actors:
		var c := a.position / cs
		m.sample(c, 0.5 / cs)   # what's within 0.5 m of the actor
		m.probe(Vector3i(c))
	T.actors_sample.append(Time.get_ticks_usec() - t)
	# --- sim
	t = Time.get_ticks_usec()
	m.step_once()
	T.sim_step.append(Time.get_ticks_usec() - t)
	var st: Dictionary = m.get_stats()
	counts.awake.append(st.awake_bricks)
	counts.stepped.append(st.stepped_bricks)
	counts.energized.append(st.energized)
	# --- remesh what changed
	t = Time.get_ticks_usec()
	var dirty: PackedInt32Array = m.take_dirty_chunks() if budget <= 0 else m.take_dirty_chunks_budget(budget, actors[0].position / cs)
	backlog.append(0 if budget <= 0 else m.get_dirty_chunk_count())
	var g: Vector2i = m.get_chunk_grid()
	for c in dirty:
		var tc := Time.get_ticks_usec()
		var a := Vector2i((c % g.x) * chunk, (c / g.x) * chunk)
		vol.build_mesh(a, a + Vector2i(chunk, chunk), cs, Vector3.ZERO)
		vol.build_collision(a, a + Vector2i(chunk, chunk), cs, Vector3.ZERO)
		dirty_mesh_us.append(Time.get_ticks_usec() - tc)
	T.remesh_voxel.append(Time.get_ticks_usec() - t)
	counts.dirty.append(dirty.size())
	t = Time.get_ticks_usec()
	var fluid: PackedInt32Array = m.take_fluid_chunks()
	for c in fluid:
		var tc := Time.get_ticks_usec()
		m.build_liquid_mesh(c, cs, Vector3.ZERO)
		m.build_gas_mesh(c, cs, Vector3.ZERO)
		fluid_mesh_us.append(Time.get_ticks_usec() - tc)
	T.remesh_fluid.append(Time.get_ticks_usec() - t)
	counts.fluid.append(fluid.size())
	t = Time.get_ticks_usec()
	m.get_lights(8)
	m.get_arcs()
	T.lights.append(Time.get_ticks_usec() - t)
	T.tick_total.append(Time.get_ticks_usec() - t_all)
	tick += 1
	return false


func _finish() -> void:
	var settle := {}
	var scenario := {}
	for k in T:
		settle[k] = PC.stats(T[k].slice(0, SETTLE))
		scenario[k] = PC.stats(T[k].slice(SETTLE))
	R.settle_ticks = settle
	R.scenario_ticks = scenario
	# per 30-tick (1 s) window of the scenario: median sim step, to see the curve of the fire.
	var curve := []
	for w in TICKS / 30:
		var a: Array = T.sim_step.slice(SETTLE + w * 30, SETTLE + w * 30 + 30)
		curve.append(PC.stats(a).median_ms)
	R.sim_step_median_per_second = curve
	R.dirty_chunk_voxel_remesh = PC.stats(dirty_mesh_us)
	R.remesh_backlog_max = backlog.max() if not backlog.is_empty() else 0
	R.fluid_chunk_remesh = PC.stats(fluid_mesh_us)
	var cnt := {}
	for k in counts:
		var a: Array = counts[k].slice(SETTLE)
		var mx := 0
		var tot := 0
		for v in a:
			mx = maxi(mx, v)
			tot += v
		cnt[k] = {max = mx, mean = snappedf(float(tot) / maxi(a.size(), 1), 0.01)}
	R.counts_scenario = cnt
	var mats := {}
	var s: Vector3i = m.get_size()
	for n in ["fire", "smoke", "water", "ash", "steam"]:
		mats[n] = 0
	# Census on a coarse lattice (every 2nd cell) to show the scenario actually burned/flooded.
	for y in range(0, s.y, 2):
		for z in range(0, s.z, 2):
			for x in range(0, s.x, 2):
				var n: String = m.get_material_name(m.get_cell(Vector3i(x, y, z)))
				if mats.has(n):
					mats[n] += 8
	R.census_end_cells = mats
	R.bricks = (s.x + 15) / 16 * ((s.y + 15) / 16) * ((s.z + 15) / 16)
	R.mem_end = PC.proc_mem()
	PC.save_json(out_path, R)
	print("PERF_C done -> ", out_path)
	print(JSON.stringify(R))
