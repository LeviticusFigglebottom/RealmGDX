extends SceneTree
## MatterSim behaviour dump. Run on both engines with the same args, then compare_dumps.py.
##   godot --headless --path <proj> --script res://dump_matter.gd -- <out_dir>
## Steps with step_once() only (no wall-clock), and leaves timing fields (step_ms) out of the summary.

var out_dir := ""
var summary := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else "user://matter_dump"
	DirAccess.make_dir_recursive_absolute(out_dir)
	if not ClassDB.class_exists("MatterSim"):
		summary.error = "no MatterSim"
	else:
		_run()
	var f := FileAccess.open(out_dir.path_join("summary.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(summary, "  ", true))
	f.close()
	print("MATTER DUMP done -> ", out_dir)
	quit()


func _save(name: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func _clean(v):
	# Drop wall-clock fields so the summary is deterministic.
	if typeof(v) == TYPE_DICTIONARY:
		var o := {}
		for k in v:
			if str(k) == "step_ms":
				continue
			o[str(k)] = _clean(v[k])
		return o
	if typeof(v) == TYPE_ARRAY:
		var a := []
		for e in v:
			a.append(_clean(e))
		return a
	if v is Object:
		return "<%s>" % v.get_class()
	if typeof(v) == TYPE_FLOAT:
		# Exact bits: the two engines print some doubles differently (e.g. 1075.096923828125 -> ...812 vs ...813).
		return "f64:" + PackedFloat64Array([v]).to_byte_array().hex_encode()
	if typeof(v) in [TYPE_VECTOR3, TYPE_VECTOR2, TYPE_COLOR, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY]:
		return "%s|%s" % [type_string(typeof(v)), var_to_bytes(v).hex_encode()]
	return var_to_str(v) if typeof(v) in [TYPE_VECTOR3I, TYPE_VECTOR2I, TYPE_PACKED_INT32_ARRAY] else v


func _mats(m: Object) -> void:
	# A spread exercising every phase and transition key.
	m.define_material({name = "stone", phase = "solid", density = 2.6, heat_capacity = 0.8, conductivity = 2.5, melt = 1100.0, melt_into = "lava", hardness = 0.9, color = Color(0.5, 0.5, 0.55)})
	m.define_material({name = "sand", phase = "powder", density = 1.6, slide = 0.4, melt = 1500.0, melt_into = "glass", color = Color(0.85, 0.75, 0.5)})
	m.define_material({name = "glass", phase = "solid", density = 2.5, brittle = 0.8, shatter_into = "sand", color = Color(0.7, 0.9, 0.95, 0.4)})
	m.define_material({name = "water", phase = "liquid", density = 1.0, viscosity = 0.1, heat_capacity = 4.2, conductivity = 0.6, freeze = 0.0, freeze_into = "ice", boil = 100.0, boil_into = "steam", electric = 0.3, color = Color(0.2, 0.4, 0.8, 0.6)})
	m.define_material({name = "ice", phase = "solid", density = 0.92, melt = 0.0, melt_into = "water", color = Color(0.8, 0.9, 1.0)})
	m.define_material({name = "steam", phase = "gas", density = 0.0006, condense = 90.0, condense_into = "water", lifetime = 30.0, decay_into = "none", color = Color(0.9, 0.9, 0.9, 0.3)})
	m.define_material({name = "lava", phase = "liquid", density = 3.0, viscosity = 0.9, spawn_temp = 1200.0, emit_temp = 1200.0, freeze = 900.0, freeze_into = "stone", glow_temp = 600.0, emission = 2.0, color = Color(1.0, 0.4, 0.1)})
	m.define_material({name = "wood", phase = "solid", density = 0.6, heat_capacity = 1.7, conductivity = 0.15, ignite = 300.0, fuel = 8.0, burn_temp = 800.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.5, porosity = 0.6, color = Color(0.5, 0.33, 0.18)})
	m.define_material({name = "ash", phase = "powder", density = 0.5, slide = 0.7, color = Color(0.3, 0.3, 0.3)})
	m.define_material({name = "fire", phase = "gas", density = 0.0003, spawn_temp = 900.0, emit_temp = 900.0, lifetime = 1.5, decay_into = "smoke", glow_temp = 500.0, emission = 3.0, color = Color(1.0, 0.6, 0.2)})
	m.define_material({name = "smoke", phase = "gas", density = 0.0008, lifetime = 6.0, decay_into = "none", color = Color(0.2, 0.2, 0.2, 0.5)})
	m.define_material({name = "iron", phase = "solid", density = 7.8, conductivity = 50.0, electric = 1.0, melt = 1500.0, melt_into = "lava", corrode_into = "rust", resist = 0.2, color = Color(0.6, 0.6, 0.65)})
	m.define_material({name = "rust", phase = "powder", density = 3.0, color = Color(0.55, 0.25, 0.1)})
	m.define_material({name = "acid", phase = "liquid", density = 1.2, corrosive = 0.8, spent_into = "water", fumes = "smoke", oxidizer = 0.5, color = Color(0.5, 1.0, 0.2, 0.7)})
	m.define_material({name = "holy", phase = "solid", sanctity = 1.0, shades = PackedInt32Array([3, 4, 5]), style = 2})
	m.link_materials()


func _grid_dump(m: Object, tag: String) -> void:
	var s: Vector3i = m.get_size()
	var ids := PackedInt32Array()
	var temps := PackedFloat32Array()
	var ch := PackedInt32Array()
	for y in s.y:
		for z in s.z:
			for x in s.x:
				var c := Vector3i(x, y, z)
				ids.append(m.get_cell(c))
				temps.append(m.get_temperature(c))
				ch.append(m.get_charge(c))
	_save("%s_cells.bin" % tag, ids.to_byte_array())
	_save("%s_temp.bin" % tag, temps.to_byte_array())
	_save("%s_charge.bin" % tag, ch.to_byte_array())


func _mesh(name: String, mesh) -> Dictionary:
	if mesh == null:
		return {is_null = true}
	var d := {surfaces = mesh.get_surface_count(), aabb = str(mesh.get_aabb())}
	for s in mesh.get_surface_count():
		var arrs: Array = mesh.surface_get_arrays(s)
		d["s%d_name" % s] = mesh.surface_get_name(s)
		for a in arrs.size():
			var v = arrs[a]
			if v == null:
				continue
			_save("%s_s%d_a%d.bin" % [name, s, a], var_to_bytes(v))
	return d


func _run() -> void:
	var m: Object = ClassDB.instantiate("MatterSim")
	m.create(Vector3i(24, 20, 24), 0.25)
	summary.size = str(m.get_size())
	m.set_ambient(18.0)
	summary.ambient = _clean(m.get_ambient())
	_mats(m)
	summary.material_count = m.get_material_count()
	var mats := []
	for i in m.get_material_count():
		mats.append(_clean(m.get_material(i)))
	summary.materials = mats
	summary.ids = {stone = m.get_material_id("stone"), none = m.get_material_id("none"), nope = m.get_material_id("nope"), name3 = m.get_material_name(3)}
	m.set_hot_shades(PackedInt32Array([10, 11, 12, 13]))

	# A little world: stone floor and walls, sand pile, water pool, wood post, iron rod, acid puddle.
	var stone: int = m.get_material_id("stone")
	m.paint_box(Vector3i(0, 0, 0), Vector3i(23, 2, 23), stone, true)
	m.paint_box(Vector3i(0, 3, 0), Vector3i(23, 8, 0), stone, true)
	m.paint(Vector3(6, 10, 6), 3.0, m.get_material_id("sand"))
	m.paint_box(Vector3i(12, 3, 4), Vector3i(18, 5, 10), m.get_material_id("water"), false)
	m.paint_box(Vector3i(4, 3, 16), Vector3i(5, 9, 17), m.get_material_id("wood"), true)
	m.paint_box(Vector3i(16, 3, 16), Vector3i(16, 10, 16), m.get_material_id("iron"), true)
	m.paint(Vector3(10, 4, 18), 1.5, m.get_material_id("acid"))
	m.set_cell(Vector3i(20, 3, 20), m.get_material_id("ice"), false)
	m.set_cell(Vector3i(2, 3, 12), m.get_material_id("lava"), false)
	m.paint(Vector3(12, 12, 12), 2.0, stone, true, false)
	_grid_dump(m, "m0")
	var v0: Object = ClassDB.instantiate("VoxelVolume")
	v0.create(Vector3i(24, 20, 24))
	m.set_target(v0, 8)
	summary.chunk_grid = str(m.get_chunk_grid())

	var trace := []
	for i in 60:
		if i == 5:
			m.add_heat(Vector3(4.5, 6, 16.5), 2.0, 600.0)
		if i == 12:
			m.discharge(Vector3(16, 11, 16), 5.0, 0.5)
		if i == 20:
			m.set_temperature(Vector3i(20, 3, 20), 40.0)
		m.step_once()
		if i % 10 == 9:
			trace.append({i = i, stats = _clean(m.get_stats()), arcs = m.get_arcs().size(),
				probe_wood = _clean(m.probe(Vector3i(4, 5, 16))), probe_water = _clean(m.probe(Vector3i(15, 3, 7))),
				sample = _clean(m.sample(Vector3(12, 5, 12), 6.0)), dirty = str(m.take_dirty_chunks()), fluid = str(m.take_fluid_chunks())})
	summary.trace = trace
	_grid_dump(m, "m60")
	_save("m60_target_volume.bin", v0.get_data())
	_save("arcs.bin", m.get_arcs().to_byte_array())
	summary.lights = _clean(m.get_lights(8))
	summary.busy = _clean(m.get_busy_bricks())

	var meshes := {}
	var g: Vector2i = m.get_chunk_grid()
	for c in g.x * g.y:
		meshes["liquid%d" % c] = _mesh("liquid%d" % c, m.build_liquid_mesh(c, 0.25, Vector3()))
		meshes["gas%d" % c] = _mesh("gas%d" % c, m.build_gas_mesh(c, 0.25, Vector3()))
		meshes["field%d" % c] = _mesh("field%d" % c, m.build_field_mesh(c, 0, 0.25, Vector3()))
	summary.meshes = meshes

	# Target volume coupling.
	var v: Object = ClassDB.instantiate("VoxelVolume")
	v.create(Vector3i(24, 20, 24))
	var p2m := PackedInt32Array()
	p2m.resize(256)
	p2m.fill(0)
	p2m[1] = stone
	p2m[2] = m.get_material_id("sand")
	v.fill_box(Vector3i(0, 0, 0), Vector3i(23, 3, 23), 1)
	v.fill_box(Vector3i(8, 4, 8), Vector3i(10, 6, 10), 2)
	var m2: Object = ClassDB.instantiate("MatterSim")
	m2.create(Vector3i(24, 20, 24), 0.25)
	_mats(m2)
	m2.import_volume(v, p2m)
	m2.set_target(v, 8)
	m2.set_focus(Vector3(12, 6, 12), 10.0)
	m2.set_step_rate(30.0)
	for i in 10:
		m2.start_step(1.0 / 30.0)
		m2.finish_step()
	_grid_dump(m2, "m2")
	_save("m2_volume.bin", v.get_data())
	summary.m2_stats = _clean(m2.get_stats())
	_run_m3()


func _mats3(m: Object) -> void:
	# Material 0 is a breathable gas here, so liquid surfaces, gas volumes, fire, soaking and charge all engage.
	m.define_material({name = "air", phase = "gas", density = 0.0012, heat_capacity = 1.0, conductivity = 0.05, oxidizer = 1.0})
	m.define_material({name = "stone", phase = "solid", density = 2.6, heat_capacity = 0.8, conductivity = 2.5, melt = 1100.0, melt_into = "lava", hardness = 0.9, shades = PackedInt32Array([1, 2]), color = Color(0.5, 0.5, 0.55)})
	m.define_material({name = "water", phase = "liquid", density = 1.0, viscosity = 0.1, heat_capacity = 4.2, conductivity = 0.6, freeze = 0.0, freeze_into = "ice", boil = 100.0, boil_into = "steam", electric = 0.3, color = Color(0.2, 0.4, 0.8, 0.6), emission = 0.1, style = 3})
	m.define_material({name = "ice", phase = "solid", density = 0.92, melt = 0.0, melt_into = "water", brittle = 0.5, shatter_into = "water", color = Color(0.8, 0.9, 1.0)})
	m.define_material({name = "steam", phase = "gas", density = 0.0006, condense = 90.0, condense_into = "water", lifetime = 3.0, decay_into = "none", color = Color(0.9, 0.9, 0.9, 0.3)})
	m.define_material({name = "lava", phase = "liquid", density = 3.0, viscosity = 0.9, spawn_temp = 1200.0, emit_temp = 1200.0, freeze = 900.0, freeze_into = "stone", glow_temp = 600.0, emission = 2.0, color = Color(1.0, 0.4, 0.1)})
	m.define_material({name = "wood", phase = "solid", density = 0.6, heat_capacity = 1.7, conductivity = 0.15, ignite = 250.0, fuel = 2.0, burn_temp = 800.0, burn_into = "ash", flame = "fire", smoke = "smoke", smoke_rate = 0.5, porosity = 0.6, hardness = 0.4, color = Color(0.5, 0.33, 0.18)})
	m.define_material({name = "ash", phase = "powder", density = 0.5, slide = 0.7, color = Color(0.3, 0.3, 0.3), shades = PackedInt32Array([7])})
	m.define_material({name = "fire", phase = "gas", density = 0.0003, spawn_temp = 900.0, emit_temp = 900.0, lifetime = 0.5, decay_into = "smoke", glow_temp = 500.0, emission = 3.0, style = 1, color = Color(1.0, 0.6, 0.2)})
	m.define_material({name = "smoke", phase = "gas", density = 0.0008, lifetime = 2.0, decay_into = "air", color = Color(0.2, 0.2, 0.2, 0.5)})
	m.define_material({name = "iron", phase = "solid", density = 7.8, heat_capacity = 0.45, conductivity = 8.0, electric = 1.0, melt = 1500.0, melt_into = "lava", corrode_into = "rust", resist = 0.2, glow_temp = 500.0, color = Color(0.6, 0.6, 0.65)})
	m.define_material({name = "rust", phase = "powder", density = 3.0, slide = 0.2, color = Color(0.55, 0.25, 0.1)})
	m.define_material({name = "acid", phase = "liquid", density = 1.2, viscosity = 0.3, corrosive = 0.8, spent_into = "water", fumes = "smoke", electric = 0.5, color = Color(0.5, 1.0, 0.2, 0.7)})
	m.define_material({name = "oil", phase = "liquid", density = 0.9, viscosity = 0.5, ignite = 200.0, fuel = 3.0, burn_temp = 700.0, flame = "fire", smoke = "smoke", color = Color(0.2, 0.15, 0.05, 0.9)})
	m.define_material({name = "sponge", phase = "solid", density = 0.3, porosity = 0.9, hardness = 0.3, color = Color(0.9, 0.85, 0.3)})
	m.define_material({name = "battery", phase = "solid", density = 5.0, electric = 1.0, power = 200.0, color = Color(0.2, 0.2, 0.8)})
	m.define_material({name = "holy", phase = "solid", sanctity = 1.0, shades = PackedInt32Array([3, 4, 5]), style = 2})
	m.define_material({name = "cursed", phase = "solid", sanctity = -0.8, hardness = 0.5, color = Color(0.3, 0.0, 0.3)})
	m.define_material({name = "sand", phase = "powder", density = 1.6, slide = 0.4, color = Color(0.85, 0.75, 0.5)})
	m.link_materials()


func _run_m3() -> void:
	var m: Object = ClassDB.instantiate("MatterSim")
	m.create(Vector3i(20, 16, 20), 0.25)
	m.set_ambient(20.0)
	_mats3(m)
	m.set_hot_shades(PackedInt32Array([10, 11, 12, 13]))
	var id := func(n: String) -> int: return m.get_material_id(n)
	m.paint_box(Vector3i(0, 0, 0), Vector3i(19, 1, 19), id.call("stone"), true)
	m.paint_box(Vector3i(0, 2, 0), Vector3i(0, 6, 19), id.call("stone"), true)
	m.paint_box(Vector3i(2, 2, 2), Vector3i(9, 4, 9), id.call("water"), false)
	m.paint_box(Vector3i(2, 5, 2), Vector3i(4, 5, 4), id.call("ice"), false)
	m.paint_box(Vector3i(12, 2, 12), Vector3i(13, 7, 13), id.call("wood"), true)
	m.paint_box(Vector3i(11, 2, 11), Vector3i(14, 2, 14), id.call("oil"), false)
	m.paint_box(Vector3i(15, 2, 3), Vector3i(15, 9, 3), id.call("iron"), true)
	m.set_cell(Vector3i(15, 10, 3), id.call("battery"))
	m.paint_box(Vector3i(16, 2, 3), Vector3i(18, 2, 5), id.call("water"), false)
	m.paint_box(Vector3i(10, 2, 3), Vector3i(10, 6, 5), id.call("sponge"), true)
	m.paint(Vector3(5, 9, 15), 2.0, id.call("sand"))
	m.paint(Vector3(16, 3, 16), 1.5, id.call("acid"))
	m.paint_box(Vector3i(15, 2, 18), Vector3i(18, 2, 18), id.call("iron"), true)
	m.paint_box(Vector3i(6, 2, 17), Vector3i(8, 4, 17), id.call("holy"), true)
	m.paint_box(Vector3i(6, 2, 18), Vector3i(8, 4, 18), id.call("cursed"), true)
	m.paint(Vector3(3, 12, 10), 1.2, id.call("lava"))
	m.paint(Vector3(17, 8, 10), 1.0, id.call("steam"))
	var vol: Object = ClassDB.instantiate("VoxelVolume")
	vol.create(Vector3i(20, 16, 20))
	m.set_target(vol, 10)
	summary.m3_grid = str(m.get_chunk_grid())
	var trace := []
	var deltas := [1.0 / 60.0, 0.05, 0.001, 0.02]
	for i in 90:
		if i == 4:
			m.add_heat(Vector3(12.5, 5, 12.5), 2.5, 700.0)
		if i == 10:
			m.add_heat(Vector3(15.5, 6, 3.5), 2.0, 1100.0)
		if i == 15:
			m.discharge(Vector3(6, 6, 6), 120.0, 0.2)
		if i == 30:
			m.add_heat(Vector3(10.5, 4, 4), 2.0, 300.0)
		if i == 40:
			m.add_heat(Vector3(3, 6, 3), 3.0, -300.0)
		if i == 55:
			m.set_cell(Vector3i(15, 10, 3), id.call("air"), false)
		if i % 3 == 0:
			m.step(deltas[i % 4])
		elif i % 3 == 1:
			m.start_step(deltas[(i + 1) % 4])
			m.finish_step()
		else:
			m.step_once()
		if i % 15 == 14:
			trace.append(_clean({i = i, stats = m.get_stats(), arcs = m.get_arcs(), lights = m.get_lights(6), busy = m.get_busy_bricks(),
				wood = m.probe(Vector3i(12, 4, 12)), sponge = m.probe(Vector3i(10, 3, 4)), iron = m.probe(Vector3i(15, 6, 3)),
				s1 = m.sample(Vector3(12, 4, 12), 4.0), s2 = m.sample(Vector3(5, 3, 5), 5.0),
				dirty = m.take_dirty_chunks(), fluid = m.take_fluid_chunks()}))
	summary.m3_trace = trace
	_grid_dump(m, "m3")
	_save("m3_volume.bin", vol.get_data())
	var meshes := {}
	var g: Vector2i = m.get_chunk_grid()
	for c in g.x * g.y:
		meshes["liquid%d" % c] = _mesh("m3_liquid%d" % c, m.build_liquid_mesh(c, 0.5, Vector3(0.25, -1.0, 0.125)))
		meshes["gas%d" % c] = _mesh("m3_gas%d" % c, m.build_gas_mesh(c, 0.5, Vector3(0.25, -1.0, 0.125)))
		for f in 5:
			meshes["field%d_%d" % [c, f]] = _mesh("m3_field%d_%d" % [c, f], m.build_field_mesh(c, f, 0.5, Vector3(0.25, -1.0, 0.125)))
	summary.m3_meshes = meshes
