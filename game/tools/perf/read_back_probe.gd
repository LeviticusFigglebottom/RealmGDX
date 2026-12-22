extends SceneTree
## RegionSites.ask_raw against RenderingServer.mesh_get_surface, in a window: the same bytes, and what each costs the main thread.
##   godot --path game --script res://tools/perf/read_back_probe.gd [-- n=24]

var _bad := 0
var _in := 0


func _initialize() -> void:
	_run.call_deferred()


func _mesh(quads: int, rng: RandomNumberGenerator) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for q in quads:
		var at := Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 12), rng.randf_range(-20, 20))
		var nn := Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized()
		for k in 4:
			v.append(at + Vector3(k & 1, k >> 1, 0) * 0.05)
			nr.append(nn)
			c.append(Color(rng.randf(), rng.randf(), rng.randf()))
			uv.append(Vector2(rng.randf(), rng.randf()))
			uv2.append(Vector2(rng.randf(), rng.randf()))
		ix.append_array([q * 4, q * 4 + 1, q * 4 + 2, q * 4 + 2, q * 4 + 1, q * 4 + 3])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _run() -> void:
	var n := 24
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = a.substr(2).to_int()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var meshes: Array[ArrayMesh] = []
	for i in n:
		meshes.append(_mesh([40, 3000, 15000, 60000, 90000][i % 5], rng))       # to 17 MB, 16-bit and 32-bit indices
	await create_timer(1.0).timeout
	var got: Array = []
	got.resize(n)
	var worst := 0.0
	var sum := 0.0
	for i in n:
		var t0 := Time.get_ticks_usec()
		var ok := RegionSites.ask_raw(meshes[i], 0, func(raw: Dictionary) -> void:
			got[i] = raw
			_in += 1)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		worst = maxf(worst, ms)
		sum += ms
		if not ok:
			print("READ mesh %d refused" % i)
			_bad += 1
	print("READ asked for %d surfaces in %.1f ms, the slowest %.1f ms" % [n, sum, worst])
	var frames := 0
	var longest := 0.0
	while _in < n and frames < 600:
		var t1 := Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - t1) / 1000.0)
		frames += 1
	print("READ %d of %d in after %d frames, the longest frame %.1f ms" % [_in, n, frames, longest])
	worst = 0.0
	sum = 0.0
	var bytes := 0
	for i in n:
		var t2 := Time.get_ticks_usec()
		var raw := RenderingServer.mesh_get_surface(meshes[i].get_rid(), 0)
		var ms2 := (Time.get_ticks_usec() - t2) / 1000.0
		worst = maxf(worst, ms2)
		sum += ms2
		if not (got[i] is Dictionary):
			_bad += 1
			continue
		var mine: Dictionary = got[i]
		for k: String in ["vertex_count", "index_count", "vertex_data", "attribute_data", "index_data", "primitive"]:
			if raw.get(k) != mine.get(k):
				_bad += 1
				print("READ mesh %d: %s differs (%s / %s)" % [i, k, str((raw[k] as PackedByteArray).size()) if raw.get(k) is PackedByteArray else str(raw.get(k)), str((mine[k] as PackedByteArray).size()) if mine.get(k) is PackedByteArray else str(mine.get(k))])
			elif raw[k] is PackedByteArray:
				bytes += (raw[k] as PackedByteArray).size()
		if hash(RegionSites.decode_raw(raw)) != hash(RegionSites.decode_raw(mine)):
			_bad += 1
			print("READ mesh %d: decodes to other arrays" % i)
	print("READ the old way: %.1f ms, the slowest %.1f ms; %.0f MB the same" % [sum, worst, bytes / 1048576.0])
	print("READ BACK: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(1 if _bad > 0 else 0)
