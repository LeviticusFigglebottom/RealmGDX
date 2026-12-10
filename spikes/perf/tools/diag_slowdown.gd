extends SceneTree
## Diagnostic: does a RegionBuilder build make later GDScript work slower in the same process?
## cottage x3 -> region -> idle CPU check -> cottage x3 -> region -> cottage x3.

const PC := preload("res://tools/perf_common.gd")


func _cpu() -> Vector2:
	var out := []
	var cmd := "$p = Get-Process -Id %d; '{0} {1}' -f $p.UserProcessorTime.TotalSeconds, $p.PrivilegedProcessorTime.TotalSeconds" % OS.get_process_id()
	OS.execute("powershell", ["-NoProfile", "-Command", cmd], out)
	var p := str(out[0]).strip_edges().replace(",", ".").split(" ")
	return Vector2(float(p[0]), float(p[1]))


func _cottages(tag: String, R: Dictionary) -> void:
	var pal := VoxelPalette.new()
	var a := []
	for i in 3:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(320, 200, 320))
		pal.apply_to(vol)
		var t := Time.get_ticks_usec()
		CottageBuilder.new(vol, pal, SliceBuilder.HOUSE, 41).build()
		a.append((Time.get_ticks_usec() - t) / 1000.0)
	R[tag] = a


func _initialize() -> void:
	var R := {}
	_cottages("cottage_fresh", R)
	var t := Time.get_ticks_usec()
	var b := RegionBuilder.new()
	b.build()
	R.region1_ms = (Time.get_ticks_usec() - t) / 1000.0
	b = null
	var c0 := _cpu()
	OS.delay_msec(3000)
	var c1 := _cpu()
	R.idle_3s_cpu_seconds_after_region = {user = c1.x - c0.x, kernel = c1.y - c0.y}
	_cottages("cottage_after_region1", R)
	t = Time.get_ticks_usec()
	b = RegionBuilder.new()
	b.build()
	R.region2_ms = (Time.get_ticks_usec() - t) / 1000.0
	b = null
	_cottages("cottage_after_region2", R)
	PC.save_json(OS.get_cmdline_user_args()[0], R)
	print(JSON.stringify(R))
	quit()
