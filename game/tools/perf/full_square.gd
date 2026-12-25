extends "res://tools/perf/square_perf.gd"
## What a full square costs, by how many people are seen in it (a window, a quiet PC). At a settlement's square its own people
## are stood on it, `full` of them by turns, every third one walking to and fro, and the crowd's cap is raised to hold them:
##   REALM_REGION=1 godot --path game --script res://tools/perf/full_square.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> hours=12 only=hamlet_1 tiers=3 full=28,44,60,90
## Prints FULL lines, the first count again at the end (a PC that got busier shows), and saves a picture of each count.
const SPREAD_M := 1.7

var _full: Array = [28, 44, 60, 90]
var _at := {}
var _t := 0.0


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("full="):
			_full = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
	_views.assign(["b_square"])
	await super()


func _save(name: String) -> void:
	if not name.ends_with("b_square"):
		return
	await _seconds(4.0)
	var dir: AiDirector = _valley().get("ai_director")
	var crowd: SettlementCrowd = dir.settlements
	var cam := root.get_viewport().get_camera_3d()
	var ahead := -Vector2(cam.global_basis.z.x, cam.global_basis.z.z).normalized()
	var mid := Vector2(cam.global_position.x, cam.global_position.z) + ahead * 15.0
	var people: Array = crowd._all.duplicate()
	people.sort_custom(func(x: Variant, y: Variant) -> bool: return x.pos2.distance_to(mid) < y.pos2.distance_to(mid))
	print("FULL at %s: %d people live, %d of them out of doors, %d drawn as it is" % [name, people.size(),
		people.filter(func(a: Variant) -> bool: return a.phase != SettlementCrowd.PH_INDOORS).size(), crowd._drawn.size()])
	var walk := func() -> void: _walk(crowd)
	process_frame.connect(walk)
	var first: Array = []
	for n: int in _full + [_full[0]]:
		if n > people.size():
			print("FULL %d: only %d people live here" % [n, people.size()])
			continue
		crowd.cap_b = maxi(0, n - SettlementCrowd.TIER_A_CAP)
		_at.clear()
		for i in people.size():
			var a: Variant = people[i]
			crowd.hold(a.key, true)
			var r := SPREAD_M * sqrt(float(i) + 0.5)
			var spot := mid + Vector2(r, 0.0).rotated(float(i) * 2.39996) if i < n else mid + ahead * 400.0
			_at[a] = [spot, i]
			a.pos2 = spot
			a.base = spot
		var t0 := Time.get_ticks_msec()
		while crowd.visuals and Time.get_ticks_msec() - t0 < 40000 and crowd._drawn.filter(func(a: Variant) -> bool: return a.drawn and a.rig != null).size() < n:
			await process_frame
		await _seconds(3.0)
		var got := await _phase("%d people" % n, dir, crowd)
		var seen: Array = crowd._drawn.filter(func(a: Variant) -> bool: return a.drawn and a.rig != null)
		if first.is_empty():
			first = got
		print("FULL %d: %d drawn; against the first count: frame %+.2f ms, process %+.2f, physics %+.2f, GPU %+.2f, draws %+d" % [n, seen.size(), got[0] - first[0], got[1] - first[1], got[2] - first[2], got[3] - first[3], got[4] - first[4]])
		await _picture("%s_%d" % [name, n])
	process_frame.disconnect(walk)
	_steps(crowd)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg(_out.path_join(name + ".jpg"), 0.92)


## Every third one goes to and fro over four metres at a stroll, posed and set down as a walker is.
func _walk(crowd: SettlementCrowd) -> void:
	_t += root.get_process_delta_time()
	for a: Variant in _at:
		if int(_at[a][1]) % 3 != 0 or not a.drawn:
			continue
		var w := _t * 0.55 + float(_at[a][1])
		var to := Vector2(1.0, 0.0).rotated(float(_at[a][1]))
		a.pos2 = (_at[a][0] as Vector2) + to * 2.0 * sin(w)
		a.speed_now = absf(1.1 * cos(w))
		a.yaw = atan2(to.x * signf(cos(w)), to.y * signf(cos(w)))
		a.vel = to * 1.1 * cos(w)
