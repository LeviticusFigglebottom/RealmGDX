extends SceneTree
## No worker of the country asks the renderer for what it made: only the main thread answers that, between its frames, and a
## main thread that waits for a low task while the low threads all stand in such reads waits for ever.
##   NR1 towns, places of interest, the roadside and bridges are built from nothing on two low threads while the main
##       thread answers nobody;
##   NR2 planted: two workers that read a mesh back hold both threads, the next task does not begin, and all goes on when
##       the main thread answers (RegionPager._join).
## godot --headless --path game --script res://world/region/tests/test_no_read_back.gd

const LONGEST_S := 400
const SettlementDress := preload("res://world/settlement/dress/settlement_dress.gd")

var fails := 0
var _hold := Semaphore.new()
var _begun := [0]
var _mutex := Mutex.new()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _held() -> void:
	_mutex.lock()
	_begun[0] = int(_begun[0]) + 1
	_mutex.unlock()
	_hold.wait()


## Every low thread of the pool but `free` (all, when it has fewer): the tasks that hold them.
func _keep_free(free: int) -> Array[int]:
	var ids: Array[int] = []
	for _k in OS.get_processor_count():
		ids.append(WorkerThreadPool.add_task(_held, false, "held"))
	OS.delay_msec(1000)
	_mutex.lock()
	var low: int = _begun[0]
	_mutex.unlock()
	for _k2 in ids.size() - low + mini(free, low):       # those that never began pass through, and `free` threads are given back
		_hold.post()
	OS.delay_msec(300)
	print("     the pool has %d low threads, %d of them free" % [low, mini(free, low)])
	return ids


## The names of the tasks not done after `ms` in which the main thread answers nobody.
func _standing(tasks: Dictionary, ms: int) -> Array[String]:
	var t0 := Time.get_ticks_msec()
	var out: Array[String] = []
	while true:
		out.clear()
		for k: String in tasks:
			if not WorkerThreadPool.is_task_completed(int(tasks[k])):
				out.append(k)
		if out.is_empty() or Time.get_ticks_msec() - t0 > ms:
			return out
		OS.delay_msec(5)
	return out


func _site(kit: RegionSites, st: Dictionary, got: Dictionary) -> void:
	for p: Dictionary in st["parts"]:
		kit.prefab(p)
		kit.mark_key_ready(RegionSites.part_key(p))
	var res := kit.build(st, true, null, null, true)
	_mutex.lock()
	got[String(st["id"])] = res["node"]
	_mutex.unlock()


func _roadside(rs: RegionRoadside, r: Rect2, got: Dictionary) -> void:
	var res := rs.build_block(r, func(_x: float, _z: float) -> float: return 0.0, true, null, null)
	_mutex.lock()
	got["roadside"] = res["node"]
	_mutex.unlock()


func _bridge(got: Dictionary) -> void:
	var m := RegionPager.bridge_mesh(RegionBridge.parts("planted", 6.0, 2.0, 3.0))
	_mutex.lock()
	got["bridge"] = m
	_mutex.unlock()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	var towns: Array = rg.design.sites.filter(func(s: Dictionary) -> bool: return s.has("dress"))
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["parts"] as Array).size() > (b["parts"] as Array).size())      # a town lies in several blocks: its fullest
	# The other is the block with the most furniture of the towns' own kinds (DressProps): the two fullest may have none of it.
	var own := func(s: Dictionary) -> int: return (s["dress"]["props"] as Array).filter(func(p: Dictionary) -> bool: return SettlementDress.DressProps.has(String(p["type"]))).size()
	var with_own: Array = towns.slice(1)
	with_own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return own.call(a) > own.call(b))
	towns = [towns[0], with_own[0]]
	var pois: Array = rg.design.sites.filter(func(s: Dictionary) -> bool: return s.has("poi"))
	var todo: Array = towns.slice(0, 2) + pois.slice(0, 3)
	for t: Dictionary in towns.slice(0, 2):
		print("     %s: %d parts, %d pieces of furniture, %d of them the towns' own kinds" % [t["id"], (t["parts"] as Array).size(), (t["dress"]["props"] as Array).size(), own.call(t)])
	_ok(own.call(towns[1]) > 0, "NR1 the country has a town with furniture of its own kinds")
	var ids := _keep_free(2)
	SettlementDress._prefabs.clear()
	var kit := RegionSites.new()
	kit.drop_meshes = true
	kit._src_hash = "read back %d" % Time.get_ticks_usec()       # nothing from the disk: all of it grows here
	var got := {}
	var tasks := {}
	for st: Dictionary in todo:
		tasks[String(st["id"])] = WorkerThreadPool.add_task(_site.bind(kit, st, got), false, "site")
	var p0: Vector2 = rg.roadside.items[0]["pos"]
	rg.roadside.kit = null
	tasks["roadside"] = WorkerThreadPool.add_task(_roadside.bind(rg.roadside, Rect2(p0 - Vector2(64, 64), Vector2(128, 128)), got), false, "roadside")
	tasks["bridge"] = WorkerThreadPool.add_task(_bridge.bind(got), false, "bridge")
	var t0 := Time.get_ticks_msec()
	var left := _standing(tasks, LONGEST_S * 1000)
	_ok(left.is_empty() and todo.size() == 5 and got.size() == tasks.size(), "NR1 %d towns, %d places, the roadside and a bridge built in %.1f s with nobody answering; still standing: %s" % [
		towns.slice(0, 2).size(), pois.slice(0, 3).size(), (Time.get_ticks_msec() - t0) / 1000.0, left])
	for k: String in tasks:
		RegionPager._join(int(tasks[k]))
	var grown: Array = kit.grow_ms.values()
	_ok(grown.size() >= 10 and not SettlementDress._prefabs.is_empty(), "NR1 grown for it: %d kinds in %.1f s of work, %d of the towns' own furniture" % [
		grown.size(), grown.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 1000.0, SettlementDress._prefabs.size()])
	var tris := {}
	for k2: String in got:
		tris[k2] = _surfaces_in(got[k2])
		if got[k2] is Node:
			(got[k2] as Node).free()
	_ok(not tris.values().has(0), "NR1 and each has something to show: %s" % tris)
	var part := [Vector3(1, 2, 3), Vector3(0.4, 0.2, 3.0), Color.RED]
	var bm := BoxMesh.new()
	bm.size = part[1]
	var want := bm.get_mesh_arrays()
	var have := RegionPager.bridge_mesh([part]).surface_get_arrays(0)
	var off := 0.0
	for k6 in 24:
		off = maxf(off, (have[Mesh.ARRAY_VERTEX][k6] - part[0] - want[Mesh.ARRAY_VERTEX][k6]).length())
		off = maxf(off, (have[Mesh.ARRAY_NORMAL][k6] - want[Mesh.ARRAY_NORMAL][k6]).length())
	_ok(off < 0.0002 and have[Mesh.ARRAY_INDEX] == want[Mesh.ARRAY_INDEX], "NR3 a bridge's plank is BoxMesh's box, corner for corner (most %.6f off)" % off)
	# ---- planted
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _corner())
	var reads := {}
	for k3 in 2:
		reads["read %d" % k3] = WorkerThreadPool.add_task(func() -> void: m.surface_get_arrays(0), false, "planted read")
	OS.delay_msec(200)
	reads["next"] = WorkerThreadPool.add_task(func() -> void: OS.delay_usec(1), false, "next")
	var stood := _standing(reads, 1500)
	_ok(stood.size() == 3, "NR2 planted, workers that read a mesh back: they stand, and what comes after them does not begin (%s)" % [stood])
	for k4: String in reads:
		RegionPager._join(int(reads[k4]))
	_ok(true, "NR2 and all goes on once the main thread answers")
	for _k5 in ids.size():
		_hold.post()
	for id in ids:
		WorkerThreadPool.wait_for_task_completion(id)
	print("NO READ BACK: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(0 if fails == 0 else 1)


static func _corner() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	return a


static func _surfaces_in(o: Object) -> int:
	if o is ArrayMesh:
		return (o as ArrayMesh).get_surface_count()
	var n := 0
	for mi: MeshInstance3D in (o as Node).find_children("*", "MeshInstance3D", true, false):
		n += mi.mesh.get_surface_count() if mi.mesh != null else 0
	return n
