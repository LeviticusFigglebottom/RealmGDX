extends SceneTree
## The world closed soon after it was opened, at several moments: no node of it may be left without a parent. The pager's waiting
## steps bring a page's far ground and silhouettes in their hand; closed over them, the pager left them behind for good, and the
## engine fell over the first of them when the game closed (0xC0000374 after Continue, eight seconds and the title).
##   LB1  closed 2, 5, 8 and 15 s after the country began to stream: nothing is left
##   LB2  closed in the very frame such a step waits (what the seconds above may miss): nothing is left. Whether one is seen waiting
##        hangs on the machine; how many were is only told
##   LB3  closed over steps the test itself puts at the end of both queues, each with a node in its hand: nothing is left
## The planted fault (`-- --planted`): the steps are dropped as they were. LB3 must fail, on every machine.
##   godot --headless --path game --script res://world/region/tests/test_region_left_behind.gd [-- --planted]   (exit = failures)

const MOMENTS: Array[float] = [2.0, 5.0, 8.0, 15.0]

var _fails := 0


func _initialize() -> void:
	RegionPager.planted_left = OS.get_cmdline_user_args().has("--planted")
	_run.call_deferred()


func _check(ok: bool, what: String, more: Variant = "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", what, "" if ok else "  [%s]" % str(more)])
	_fails += int(not ok)


func _world() -> ValleyWorld:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	vw.region.focus_fn = func() -> Array[Vector3]: return [Vector3(0.0, 10.0, 0.0)] as Array[Vector3]
	return vw


## The nodes in the hands of steps that wait.
static func _in_hand(rg: RegionPager) -> int:
	var n := 0
	for step: Callable in rg._misc_steps + rg._late_steps.map(func(late: Array) -> Callable: return late[0]):
		for a: Variant in step.get_bound_arguments():
			if a is Dictionary:
				for k: String in ["node", "smoke"]:
					var nd: Variant = (a as Dictionary).get(k)
					n += int(is_instance_valid(nd) and nd is Node and (nd as Node).get_parent() == null)
	return n


## The parentless nodes that were not there before, by kind and name.
static func _left(before: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: int in Node.get_orphan_node_ids():
		var n := instance_from_id(id) as Node
		if not before.has(id) and n != null and n.get_parent() == null:
			out.append("%s %s" % [n.get_class(), n.name])
	return out


static func _now() -> Dictionary:
	var out := {}
	for id: int in Node.get_orphan_node_ids():
		out[id] = true
	return out


func _close(vw: ValleyWorld, before: Dictionary) -> Array[String]:
	vw.free()
	for _i in 4:
		await process_frame
	return _left(before)


func _run() -> void:
	_world().free()                            # what a first world makes once for the whole game is not counted
	for _i in 4:
		await process_frame
	for s: float in (([] as Array[float]) if RegionPager.planted_left else MOMENTS):
		var before := _now()
		var vw := _world()
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < int(s * 1000.0):
			await process_frame
		var held := _in_hand(vw.region)
		var left: Array[String] = await _close(vw, before)
		_check(left.is_empty(), "LB1 closed %.0f s after it began, %d nodes in the hands of waiting steps: nothing is left behind" % [s, held], "%d: %s" % [left.size(), left.slice(0, 6)])
	var met := 0
	for round in (0 if RegionPager.planted_left else 2):
		var before2 := _now()
		var vw2 := _world()
		var t2 := Time.get_ticks_msec()
		while _in_hand(vw2.region) == 0 and Time.get_ticks_msec() - t2 < 60000:
			await process_frame
		var held2 := _in_hand(vw2.region)
		met += int(held2 > 0)
		var left2: Array[String] = await _close(vw2, before2)
		_check(left2.is_empty(), "LB2 closed with %d nodes in the hands of waiting steps: nothing is left behind" % held2, "%d: %s" % [left2.size(), left2.slice(0, 6)])
	print("      LB2 met a waiting step in %d of 2 worlds" % met)
	var before3 := _now()
	var vw3 := _world()
	await process_frame
	var rg := vw3.region
	var far := Vector2i(99, 99)
	var brought: Array[Dictionary] = []
	for _i in 2:
		brought.append({"node": MeshInstance3D.new(), "smoke": Node3D.new()})
	rg._misc_steps.append(rg._step_far_ground.bind(brought[0], far))
	rg._late_steps.append([rg._step_far_sites.bind(brought[1], far), far])
	var held3 := _in_hand(rg)
	_check(held3 >= 4, "LB3 four nodes are in the hands of steps that wait", held3)
	var left3: Array[String] = await _close(vw3, before3)
	_check(left3.is_empty(), "LB3 closed over them: nothing is left behind", "%d: %s" % [left3.size(), left3.slice(0, 6)])
	print("REGION LEFT BEHIND: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	quit(_fails)
