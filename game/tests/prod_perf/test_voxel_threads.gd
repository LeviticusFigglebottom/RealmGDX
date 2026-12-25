extends SceneTree
## A machine with no more threads to give (Windows: seen with 2.4 GB free) refuses a std::thread by throwing, which closed
## the game. Every thread of the voxel extension starts through gdx/src/thread_start.h: refused, the work is done by the
## thread that asked. Here the starts are refused by the same throw (all of them, then all but one) and each threaded
## builder must give the bytes it gives with every thread it wants.
##   godot --headless --path game --script res://tests/prod_perf/test_voxel_threads.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _volume() -> VoxelVolume:
	var v := VoxelVolume.new()
	v.create(Vector3i(96, 88, 96))
	for id in range(1, 6):
		v.set_palette_entry(id, Color(0.15 * id, 0.5, 0.9 - 0.1 * id), 0.0, false)
	for k in 60:
		var a := Vector3i(int(VoxelVolume.hash3(k, 1, 5) * 80.0), int(VoxelVolume.hash3(k, 2, 5) * 70.0), int(VoxelVolume.hash3(k, 3, 5) * 80.0))
		v.fill_box(a, a + Vector3i(3 + k % 11, 2 + k % 17, 4 + k % 9), 1 + k % 5)
	return v


func _bytes(m: ArrayMesh) -> PackedByteArray:
	var out := PackedByteArray()
	for s in m.get_surface_count():
		out.append_array(var_to_bytes(m.surface_get_arrays(s)))
	return out


func _all(v: VoxelVolume) -> Array:
	var out: Array = [_bytes(v.build_mesh_merged(Vector2i.ZERO, Vector2i(96, 96), 0.0625, Vector3.ZERO))]
	var ch := PackedByteArray()
	for d: Dictionary in v.build_chunks(32, 0.0625, Vector3.ZERO, true):
		ch.append_array(_bytes(d["mesh"] as ArrayMesh))
		ch.append_array((d["faces"] as PackedVector3Array).to_byte_array())
	out.append(ch)
	var job := VoxelCollisionJob.new()
	job.start(v, Vector2i.ZERO, Vector2i(96, 96), 32, 0.0625, Vector3.ZERO)
	var cb := PackedByteArray()
	for d2: Dictionary in job.take_results():
		cb.append_array((d2["faces"] as PackedVector3Array).to_byte_array())
	out.append(cb)
	return out


func _run() -> void:
	var names := ["merged mesh", "chunks and their collision", "collision job"]
	var v := _volume()
	VoxelVolume.refuse_threads_after(-1)
	var want := _all(v)
	for n in 3:
		_ok((want[n] as PackedByteArray).size() > 1000, "%s: %d bytes with every thread" % [names[n], (want[n] as PackedByteArray).size()])
	for left: int in [0, 1, 2]:
		for n in 3:
			VoxelVolume.refuse_threads_after(left)
			var got := _all(v)
			_ok(got[n] == want[n], "%s: the same bytes when the machine gives %d thread%s" % [names[n], left, "" if left == 1 else "s"])
	VoxelVolume.refuse_threads_after(-1)
	print("VOXEL THREADS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
