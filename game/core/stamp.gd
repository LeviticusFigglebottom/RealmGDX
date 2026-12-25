## Diagnosis only, never merged: every read of a mesh and every wait, told when it lasts over 100 ms.
static var _n := [0, 0, 0]
static var _m := Mutex.new()


static func _told(k: int, what: String, t0: int) -> void:
	var us := Time.get_ticks_usec() - t0
	_m.lock()
	_n[k] = int(_n[k]) + 1
	_m.unlock()
	if us > 100000:
		print("STAMP %.3f %d ms %s on %s" % [Time.get_unix_time_from_system() - us / 1.0e6, us / 1000, what, "main" if OS.get_thread_caller_id() == OS.get_main_thread_id() else "a worker"])


static func counts() -> String:
	return "reads on main %d, on workers %d, waits %d" % [_n[0], _n[1], _n[2]]


static func read(m: Mesh, si: int) -> Array:
	var t0 := Time.get_ticks_usec()
	var a := m.surface_get_arrays(si)
	_told(0 if OS.get_thread_caller_id() == OS.get_main_thread_id() else 1, "read of a mesh", t0)
	return a


static func box(m: PrimitiveMesh) -> Array:
	var t0 := Time.get_ticks_usec()
	var a := m.get_mesh_arrays()
	_told(0 if OS.get_thread_caller_id() == OS.get_main_thread_id() else 1, "read of a box", t0)
	return a


static func wait(id: int) -> void:
	var t0 := Time.get_ticks_usec()
	WorkerThreadPool.wait_for_task_completion(id)
	_told(2, "wait for a task", t0)


static func group(id: int) -> void:
	var t0 := Time.get_ticks_usec()
	WorkerThreadPool.wait_for_group_task_completion(id)
	_told(2, "wait for a group", t0)
