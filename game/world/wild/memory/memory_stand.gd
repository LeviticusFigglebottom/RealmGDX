class_name MemoryStand
extends ScenicStand
## The forms of the two places the past has left (ValleyMemory), standing in the valley as the scenic places' do: shaped on a
## worker when he comes near, let go when he leaves, walls without a display. One whose tale changes is shaped again, and the old
## form stands until the new one is ready.

const Dark := preload("res://world/wild/places/scenic_forms_dark.gd")


## Sets a place down, or changes it: `r` a plan row with form, pos and yaw; `spec` what it is shaped from.
func show_as(r: Dictionary, spec: Dictionary, key: int) -> void:
	var sig := hash(spec) ^ hash(String(r["form"]))
	for q in rows:
		if String(q["id"]) != String(r["id"]):
			continue
		if int(q["sig"]) == sig and (q["at"] as Vector3).is_equal_approx(r["pos"]):
			return
		q.merge({"form": String(r["form"]), "at": r["pos"], "yaw": float(r["yaw"]), "spec": spec, "sig": sig}, true)
		if is_up(String(q["id"])) or _busy.has(String(q["id"])):      # (one still in the making was set down where it had been begun: another journey's spot)
			_start(q)
		return
	rows.append({"id": String(r["id"]), "form": String(r["form"]), "at": r["pos"], "yaw": float(r["yaw"]), "key": (hash(String(r["id"])) ^ key) & 0xFFFFF,
		"road": Vector2.INF, "spec": spec, "sig": sig, "sure": true, "mid": Vector3.ZERO})


func keep_only(ids: Array) -> void:
	for q in rows.duplicate():
		if not ids.has(String(q["id"])):
			if is_up(String(q["id"])):
				_drop(String(q["id"]))
			if _busy.has(String(q["id"])):
				WorkerThreadPool.wait_for_task_completion(int((_busy[String(q["id"])] as Dictionary)["task"]))
				_busy.erase(String(q["id"]))
			rows.erase(q)


func _start(r: Dictionary) -> void:
	var id := String(r["id"])
	if _busy.has(id):                                # an older shape is still in the making: it is not wanted any more
		WorkerThreadPool.wait_for_task_completion(int((_busy[id] as Dictionary)["task"]))
		_busy.erase(id)
	var yaw := float(r["yaw"])
	var mid := (r["at"] as Vector3) - ((Dark.DARK[r["form"]] as Dictionary)["spot"] as Vector3).rotated(Vector3.UP, yaw)
	var y0 := float(world.call(&"ground_y_at", mid.x, mid.z))
	var g := PackedFloat32Array()
	g.resize(Forms.GRID * Forms.GRID)
	for j in Forms.GRID:
		for i in Forms.GRID:
			var q := Vector3((float(i) / float(Forms.GRID - 1) * 2.0 - 1.0) * Forms.GRID_M, 0.0, (float(j) / float(Forms.GRID - 1) * 2.0 - 1.0) * Forms.GRID_M).rotated(Vector3.UP, yaw)
			g[j * Forms.GRID + i] = float(world.call(&"ground_y_at", mid.x + q.x, mid.z + q.z)) - y0
	r["mid"] = Vector3(mid.x, y0, mid.z)
	r["sure"] = true
	var out: Array = [{}]
	_busy[id] = {"task": WorkerThreadPool.add_task(_shape_dark.bind(String(r["form"]), int(r["key"]), g, r["spec"], out), false, "a place the past left"), "row": r, "out": out}


static func _shape_dark(form: String, key: int, g: PackedFloat32Array, spec: Dictionary, out: Array) -> void:
	var t0 := Time.get_ticks_usec()
	var made := Dark.make_dark(form, key, g, spec)
	made["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	out[0] = made
