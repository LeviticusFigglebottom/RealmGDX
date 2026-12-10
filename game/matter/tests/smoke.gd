extends SceneTree
const FX := preload("res://matter/tests/fixture.gd")
func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	var fu := float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 5.0
	reg.rows.wood.fuel = fu
	var f := FX.new()
	f.build(reg)
	var r: MatterRegion = f.region
	print("cottage x ", f.cottage.x0, "..", f.cottage.x1, " z ", f.cottage.z0, "..", f.cottage.z1, " y0 ", f.cottage.y0)
	var cx := 64
	var cy := 39
	for z in range(62, 74):
		print(z, " ", r.sim.get_material_name(r.sim.get_cell(Vector3i(cx, cy, z))), " vox ", f.vol.get_voxel(cx, cy, z))
	var slot := r.begin_act(77, &"spell.test")
	r.add_heat(slot, f.door_centre(), 6, 550)
	for k in 12:
		f.run(300)
		var hist := {}
		for y in range(f.door.from.y, f.door.to.y + 1):
			for z in range(f.door.from.z, f.door.to.z + 1):
				for x in range(f.door.from.x, f.door.to.x + 1):
					var n: String = r.sim.get_material_name(r.sim.get_cell(Vector3i(x, y, z)))
					hist[n] = hist.get(n, 0) + 1
		print(k, " open ", f.watch.openings.values()[0].open, " ", f.watch.openings.values()[0].clear, " ", hist, " T ", r.sim.get_temperature(Vector3i(cx, cy, 68)), " ", r.sim.probe(Vector3i(cx, cy, 68)).cause)
	quit()
