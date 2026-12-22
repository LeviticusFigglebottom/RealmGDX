class_name MeshShelf
extends RefCounted
## Large voxel meshes a player cannot see lie on the card for nothing: the Sunken Flagon while he is out of doors (430 MB), the
## barrow under the valley (190 MB). A shelf knows how each was made, a piece of a VoxelVolume that stays in memory, takes it off
## the card when nobody is near and makes it again on the workers when somebody comes: the same faces, the same materials.
##   add(users, vol, from, to, scale, offset)   the MeshInstance3Ds that draw one piece (a tile and its shadow twin)
##   put_away() / bring_back()                  bring_back starts the workers; keep(delta-free) `poll()` hangs up what is done
##   finish()                                   waits for the rest: behind a door's card, before anybody looks

const CraftT := preload("res://world/grammar/voxel_craft.gd")

enum {OUT, AWAY, COMING}
var state := OUT
var last_ms := 0.0                       # how long the last coming back took, from the word to the last piece hung
var _items: Array = []                   # {users, vol, from, to, scale, offset, over, task, mesh}
var _t0 := 0


func add(users: Array, vol: VoxelVolume, from: Vector2i, to: Vector2i, scale: float, offset: Vector3) -> void:
	_items.append({"users": users, "vol": vol, "from": from, "to": to, "scale": scale, "offset": offset, "over": [], "task": -1, "out": []})


func is_empty() -> bool:
	return _items.is_empty()


func put_away() -> void:
	if state != OUT:
		return
	for it: Dictionary in _items:
		var over: Array = []
		for u: Variant in it["users"]:
			var mats: Array = []
			if is_instance_valid(u) and (u as MeshInstance3D).mesh != null:
				for si in (u as MeshInstance3D).mesh.get_surface_count():
					mats.append((u as MeshInstance3D).get_surface_override_material(si))
				(u as MeshInstance3D).mesh = null
			over.append(mats)
		it["over"] = over
	state = AWAY


func bring_back() -> void:
	if state != AWAY:
		return
	_t0 = Time.get_ticks_usec()
	for it: Dictionary in _items:
		var out: Array = [null]
		it["out"] = out
		it["task"] = WorkerThreadPool.add_task(_make.bind(it["vol"], it["from"], it["to"], it["scale"], it["offset"], out), true, "mesh shelf")
	state = COMING


static func _make(vol: VoxelVolume, from: Vector2i, to: Vector2i, scale: float, offset: Vector3, out: Array) -> void:
	out[0] = CraftT.mesh_of(vol, from, to, scale, offset)


## Hangs up at most one finished piece; true when all are out.
func poll() -> bool:
	if state != COMING:
		return state == OUT
	var left := false
	for it: Dictionary in _items:
		if int(it["task"]) < 0:
			continue
		if WorkerThreadPool.is_task_completed(int(it["task"])):
			_hang(it)
			return false
		left = true
	if not left:
		state = OUT
		last_ms = (Time.get_ticks_usec() - _t0) / 1000.0
	return state == OUT


func finish() -> void:
	bring_back()
	if state != COMING:
		return
	for it: Dictionary in _items:
		if int(it["task"]) >= 0:
			_hang(it)
	state = OUT
	last_ms = (Time.get_ticks_usec() - _t0) / 1000.0


## The owner goes: no worker may outlive it.
func drop() -> void:
	for it: Dictionary in _items:
		if int(it["task"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(it["task"]))
			it["task"] = -1
	_items.clear()


func _hang(it: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(int(it["task"]))
	it["task"] = -1
	var m: ArrayMesh = (it["out"] as Array)[0]
	it["out"] = []
	for k in (it["users"] as Array).size():
		var u: Variant = it["users"][k]
		if not is_instance_valid(u) or m == null:
			continue
		(u as MeshInstance3D).mesh = m
		var mats: Array = it["over"][k]
		for si in mini(mats.size(), m.get_surface_count()):
			(u as MeshInstance3D).set_surface_override_material(si, mats[si])


## Bytes on the card of what hangs now (tests, the buffer count).
func vertices() -> int:
	var n := 0
	for it: Dictionary in _items:
		for u: Variant in it["users"]:
			if is_instance_valid(u) and (u as MeshInstance3D).mesh != null:
				for si in (u as MeshInstance3D).mesh.get_surface_count():
					n += ((u as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(si)
				break
	return n
