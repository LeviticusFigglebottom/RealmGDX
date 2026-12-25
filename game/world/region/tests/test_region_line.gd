extends SceneTree
## The order in which the country's main-thread work is done, and how often the pager looks for more (RegionPager
## _next_block, _must_look):
##   L1 on a ride with turns, every frame that leaves the look out would have found nothing, and most frames leave it out;
##      planted: the distances forgotten, and the same ride finds blocks that were missed;
##   L2 after a jump the ground round him is live sooner than with the country left behind in the same line;
##   L3 one who never stops cannot pile up what is to be let go; planted: no bound, and it piles up;
##   L4 at rest every block in reach is live, no other is held, and nothing is left in the line.
## godot --headless --path game --script res://world/region/tests/test_region_line.gd

var fails := 0
var passes := 0
var rg: RegionPager = null
var at := [Vector3.ZERO]
var one_stay := 0                         # the most blocks let go of from one of the later jumps to the next
var row := []                             # after each jump: [still owed, let go of since the last]
var slow := 0                             # ms every frame is held up: a slow machine


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	process_frame.connect(func() -> void:
		if slow > 0:
			OS.delay_msec(slow))
	_run.call_deferred()


func _within(m: float) -> bool:
	for b in rg._all_blocks:
		if RegionGrid.rect_distance(b.rect, at[0].x, at[0].z) < m and b.state != RegionPager.LIVE:
			return false
	return true


func _quiet() -> bool:
	return rg._commit.is_empty() and rg._misc_steps.is_empty() and rg._grow.is_empty() and _within(rg.load_m)


func _until(what: Callable, ms := 240000) -> bool:
	var t0 := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t0 > ms:
			return false
		await process_frame
	return true


## Along a figure of eight round `c`, `secs` long at `speed` m/s.
func _ride(c: Vector3, secs: float, speed: float, each := Callable()) -> void:
	var t0 := Time.get_ticks_usec()
	while true:
		var s := (Time.get_ticks_usec() - t0) / 1.0e6
		if s > secs:
			return
		var w := s * speed / 300.0
		at[0] = c + Vector3(sin(w) * 300.0, 0, sin(w * 2.0) * 150.0)
		if each.is_valid():
			each.call()
		await process_frame


## From place to place without a rest, from a place that stands whole: the blocks that still wait to be let go.
func _never_still(places: Array, rounds: int) -> int:
	at[0] = places[places.size() - 1]
	slow = 0
	rg.frame_budget_us = 1000
	await _until(_quiet)
	slow = 12
	rg.frame_budget_us = 50
	rg.stats["owed_most"] = 0
	one_stay = 0
	row = []
	for k in rounds:
		var before := _owed() + int(rg.stats["unloaded"])
		at[0] = places[k % places.size()]
		await process_frame
		await process_frame
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000:
			await process_frame
		row.append([_owed(), _owed() + int(rg.stats["unloaded"]) - before])
		if k > 1:                          # the first lets go of a whole place
			one_stay = maxi(one_stay, int(row[k][1]))
	return _owed()


func _owed() -> int:
	return rg._commit.filter(func(b: RegionPager.Block) -> bool: return b.state == RegionPager.FREEING).size()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	rg = vw.region
	if rg == null:
		_ok(false, "region opened")
		quit(1)
		return
	var ext := rg.design.playable()
	var mid := ext.get_center()
	var places := []
	for f: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3)]:
		places.append(Vector3(mid.x + ext.size.x * f.x, 5.0, mid.y + ext.size.y * f.y))
	at[0] = places[0]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	_ok(await _until(func() -> bool: return rg.far_ready() and rg.far_sites_ready() and _quiet(), 600000), "the country stands")
	# L1
	rg.look_check = true
	rg.stats.erase("looks")
	await _ride(places[0], 60.0, 28.0)
	var n: Array = rg.stats["looks"]
	_ok((rg.stats.get("look_missed", {}) as Dictionary).is_empty() and int(n[1]) * 3 < int(n[0]), "L1 %d frames of a ride, %d looked; the others missed %s" % [n[0], n[1], rg.stats.get("look_missed", {})])
	await _ride(places[0], 30.0, 28.0, func() -> void: rg._slack = INF)
	_ok(not (rg.stats.get("look_missed", {}) as Dictionary).is_empty(), "L1 planted, the distances forgotten: missed %s" % [rg.stats.get("look_missed", {})])
	rg.look_check = false
	rg.stats.erase("look_missed")
	# L2
	var budget := rg.frame_budget_us
	var took := {true: [], false: []}
	var k := 0
	for near: bool in [false, true, false, true]:
		k += 1
		at[0] = places[0]
		slow = 0
		rg.frame_budget_us = budget
		await _until(_quiet)
		slow = 12
		rg.frame_budget_us = 50
		rg.near_first = near
		at[0] = places[1]
		var f0 := Engine.get_process_frames()
		var t0 := Time.get_ticks_msec()
		await _until(func() -> bool: return _within(RegionPager.GROUND_FIRST_M))
		(took[near] as Array).append([Engine.get_process_frames() - f0, Time.get_ticks_msec() - t0])
	rg.near_first = true
	var best := func(a: Array) -> int: return mini(int(a[0][0]), int(a[1][0]))
	_ok(int(best.call(took[true])) < int(best.call(took[false])), "L2 the ground round him after a jump, [frames, ms]: the nearest first %s, as the tasks came %s" % [took[true], took[false]])
	# L3
	# To let a block go takes tens of steps, and here a frame has time for one: the first jump's blocks last for many stays.
	rg.most_owed = 32
	var held := await _never_still(places, 18)
	var first := int(rg.stats["owed_most"])
	print("     owed and let go, jump by jump: %s" % [row])
	var bound := rg.most_owed + one_stay * 2      # from the bound on they go as fast as they come: a stay's worth over it, and one under way
	_ok(first > bound and held <= bound, "L3 on a slow machine %d blocks were owed after the first of 18 jumps, after the last %d (bound %d)" % [first, held, bound])
	rg.most_owed = 1 << 30
	var piled := await _never_still(places, 18)
	print("     owed and let go, jump by jump: %s" % [row])
	_ok(piled > bound, "L3 planted, no bound: %d" % piled)
	slow = 0
	rg.frame_budget_us = budget
	rg.most_owed = 192
	# L4
	at[0] = places[0]
	_ok(await _until(_quiet), "L4 at rest every block within %d m is live and the line is empty" % rg.load_m)
	var far := rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return b.state != RegionPager.IDLE and RegionGrid.rect_distance(b.rect, at[0].x, at[0].z) > rg.unload_m)
	_ok(far.is_empty(), "L4 no block beyond %d m is held (%d)" % [rg.unload_m, far.size()])
	var steps: Dictionary = rg.stats["steps"]
	for w: String in ["_want_sites", "_want_pages", "_want_blocks", "_must_look"]:
		if steps.has(w):
			print("     %s %.3f ms a frame" % [w, float(steps[w][2]) / float(steps[w][0]) / 1000.0])
	vw.queue_free()
	await process_frame
	await process_frame
	print("REGION LINE: %s (%d checks)" % ["PASS" if fails == 0 else "%d FAILED" % fails, passes + fails])
	quit(0 if fails == 0 else 1)
