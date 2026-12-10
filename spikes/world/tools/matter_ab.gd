extends SceneTree
## Threaded vs serial MatterSim A/B (M1 Track V, docs/M1_TRACK_V.md 2.5). Big enough that the checkerboard passes
## hold ~16 bricks (the threaded path needs >= 4; the run_matter gate's sims are <= 2x2x2 bricks and never take it).
##   godot --headless --path spikes/world --script res://tools/matter_ab.gd -- <out_dir>
## Run once normally and once with REALM_MATTER_SERIAL=1, then compare the dumps byte for byte.
## Adapted from the verifier's det.gd probe. Wall-clock goes to timing.txt, never into the compared files.

var out_dir := ""
var summary := {}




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


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var m: Object = ClassDB.instantiate("MatterSim")
	var N := Vector3i(128, 32, 128)
	m.create(N, 0.25)
	m.set_ambient(20.0)
	_mats3(m)
	m.set_hot_shades(PackedInt32Array([10, 11, 12, 13]))
	var id := func(n: String) -> int: return m.get_material_id(n)
	m.paint_box(Vector3i(0, 0, 0), Vector3i(127, 1, 127), id.call("stone"), true)
	for tz in 6:
		for tx in 6:
			var o := Vector3i(tx * 21 + 1, 0, tz * 21 + 1)
			m.paint_box(o + Vector3i(0, 2, 0), o + Vector3i(0, 6, 19), id.call("stone"), true)
			m.paint_box(o + Vector3i(2, 2, 2), o + Vector3i(9, 4, 9), id.call("water"), false)
			m.paint_box(o + Vector3i(12, 2, 12), o + Vector3i(13, 7, 13), id.call("wood"), true)
			m.paint_box(o + Vector3i(11, 2, 11), o + Vector3i(14, 2, 14), id.call("oil"), false)
			m.paint_box(o + Vector3i(15, 2, 3), o + Vector3i(15, 9, 3), id.call("iron"), true)
			m.set_cell(o + Vector3i(15, 10, 3), id.call("battery"))
			m.paint_box(o + Vector3i(16, 2, 3), o + Vector3i(18, 2, 5), id.call("water"), false)
			m.paint(Vector3(o) + Vector3(5, 9, 15), 2.0, id.call("sand"))
			m.paint(Vector3(o) + Vector3(16, 3, 16), 1.5, id.call("acid"))
			m.paint(Vector3(o) + Vector3(3, 12, 10), 1.2, id.call("lava"))
	m.set_focus(Vector3(64, 16, 64), 4000.0)
	var vol: Object = ClassDB.instantiate("VoxelVolume")
	vol.create(N)
	m.set_target(vol, 16)
	var trace := []
	var maxlist := 0
	var t0 := Time.get_ticks_usec()
	for i in 150:
		if i == 4 or i == 40:
			for tz in 6:
				for tx in 6:
					m.add_heat(Vector3(tx * 21 + 1 + 12.5, 5, tz * 21 + 1 + 12.5), 2.5, 700.0)
		if i == 15:
			m.discharge(Vector3(30, 6, 30), 120.0, 0.2)
		m.step_once()
		var st: Dictionary = m.get_stats()
		if i % 10 == 9:
			trace.append(_clean({i = i, stats = st, arcs = m.get_arcs(), lights = m.get_lights(8), busy = m.get_busy_bricks(), dirty = m.take_dirty_chunks(), fluid = m.take_fluid_chunks()}))
	var step_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var tf := FileAccess.open(out_dir.path_join("timing.txt"), FileAccess.WRITE)
	tf.store_string("steps 150 ms %.1f serial_env %s
" % [step_ms, OS.get_environment("REALM_MATTER_SERIAL")])
	tf.close()
	summary.trace = trace
	_grid_dump(m, "det")
	_save("det_volume.bin", vol.get_data())
	var f := FileAccess.open(out_dir.path_join("summary.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(summary, "  ", true))
	f.close()
	print("DET done ", trace[-1])
	quit()
