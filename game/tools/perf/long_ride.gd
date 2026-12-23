extends "res://world/settlement/tools/settlement_photos.gd"
## A long ride as a player makes it, in a window: a new journey from the menu, then his horse under him and the keys held, at the
## gallop along the country's roads for `minutes`. A line a minute: the longest frame, the longest time the ground 12 m before the
## horse was not there yet, the memory, and where he was. Every frame over `long` ms by name: what the pager did in it, and whether a clock
## on a thread of its own, which touches nothing but the time, stood still with it (then the machine held it, not the game).
## Every site and every piece of ground that comes to stand nearer than `near` m before him is told too.
##   REALM_REGION=1 godot --path game --script res://tools/perf/long_ride.gd -- normalprio out=<dir> --saves-root=<dir> --prefs-dir=<dir> [minutes=60] [long=50] [near=140]

const AHEAD_M := 14.0
const STUCK_S := 6.0

var _clock_t := PackedFloat64Array()      # the ring of the thread's last looks, by whom it is written alone
var _clock_n := 0
var _stop := false


func _clock() -> void:
	while not _stop:
		OS.delay_msec(4)
		_clock_t[_clock_n % 4096] = Time.get_ticks_usec()
		_clock_n += 1


## The longest the thread's clock stood still between two moments.
func _stood(from: int, to: int) -> int:
	OS.delay_msec(6)                      # it looks once more, so that a gap still open is closed
	var n := _clock_n
	var out := 0
	for i in range(maxi(1, n - 4000), n):
		var a := _clock_t[(i - 1) % 4096]
		var b := _clock_t[i % 4096]
		if b > from and a < to:
			out = maxi(out, int(minf(b, to) - maxf(a, from)))
	return out / 1000


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _run() -> void:
	var opt := {"minutes": 60.0, "long": 50.0, "near": 140.0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_float()
	DirAccess.make_dir_recursive_absolute(_out)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	_menu().call("launch_new_world")
	await _until(func() -> bool: return _valley() != null, 90.0)
	await _seconds(8.0)
	var lv := _valley() as LivingValley
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	var rg: RegionPager = lv.world.region
	var vm := ValleyMounts.of(lv)
	var slot := lv.local_slot
	var roads: Array = []
	for rd: Dictionary in rg.design.plan["roads"]:
		var pts: PackedVector2Array = rd["points"]
		if pts.size() > 1 and SettlementPlanner.poly_len(pts) > 60.0:
			roads.append({"id": String(rd["id"]), "pts": pts, "n": 0})
	roads.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	print("LONG RIDE seed %d, %d roads, %.0f minutes" % [rg.design.seed_val, roads.size(), opt["minutes"]])
	vm.grant_horse(slot, "bramble", "earned")
	var hb: HorseBody = vm.body(slot, "bramble")
	# ---- he is set down at the first road's start outside Belorgard, and gets into the saddle
	var way := _next(roads, Vector2.ZERO)
	var from: Vector2 = way[0]
	lv.world.teleport_player(lv.player_actor, Vector3(from.x, float(lv.world.ground_y_at(from.x, from.y)) + 0.1, from.y))
	await _until(func() -> bool: return lv.world.held_points().is_empty() and rg.collision_live(from.x, from.y), 180.0)
	await _seconds(2.0)
	_saddle(lv, vm, hb, slot, from, way[1])
	await _seconds(2.0)
	if not vm.is_mounted(slot):
		print("LONG RIDE FAIL he is not in the saddle: %s" % [vm.can_mount(slot, "bramble")])
		quit(1)
		return
	_clock_t.resize(4096)
	var th := Thread.new()
	th.start(_clock)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var t0 := Time.get_ticks_usec()
	var prev := t0
	var minute := {"n": 0, "long": 0, "ours": 0, "wait": 0, "at": Vector2.ZERO, "over": 0, "m": 0.0}
	var wait_from := -1
	var i := 1
	var helped := 0
	var far := 0.0
	var last := _xz(hb.global_position)
	var stuck_at := last
	var stuck_from := t0
	var stood := {}
	for run in rg.site_runs:
		stood[run] = run.state == RegionPager.LIVE
	while Time.get_ticks_usec() - t0 < int(opt["minutes"] * 60.0e6):
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - prev) / 1000
		var here := _xz(hb.global_position)
		if ms > int(opt["long"]):
			var held := _stood(prev, now)
			var top: Array = rg._frame_top.duplicate()
			print("LONG at %.1f s %d ms, the other clock stood %d ms; pager %d us, %s; at %s" % [(now - t0) / 1.0e6, ms, held, rg.frame_us, top, here.round()])
			minute["over"] += 1
			if held < ms / 2:
				minute["ours"] = maxi(minute["ours"], ms)
			now = Time.get_ticks_usec()
		if ms > int(minute["long"]):
			minute["long"] = ms
			minute["at"] = here
		prev = now
		var step := here.distance_to(last)
		far += step
		minute["m"] += step
		last = here
		# ---- the ground before the horse
		var ahead := here + _xz(hb.forward()) * 12.0
		var there := maxf(absf(ahead.x), absf(ahead.y)) < RegionDesign.HALF_B or rg.collision_live(ahead.x, ahead.y)
		if there:
			wait_from = -1
		elif wait_from < 0:
			wait_from = now
		else:
			minute["wait"] = maxi(minute["wait"], (now - wait_from) / 1000)
		# ---- what comes to stand before his eyes
		for run in rg.site_runs:
			var live := run.state == RegionPager.LIVE
			if live and not bool(stood.get(run, false)):
				var d := RegionGrid.rect_distance(run.rect, here.x, here.y)
				if d < float(opt["near"]):
					print("NEAR at %.1f s %s came to stand %.0f m off, %s him" % [(now - t0) / 1.0e6, String(run.st.get("id", "?")), d, "before" if (run.rect.get_center() - here).dot(_xz(hb.forward())) > 0.0 else "behind"])
			stood[run] = live
		# ---- the reins
		var pts: PackedVector2Array = way
		while i < pts.size() - 1 and here.distance_to(pts[i]) < AHEAD_M:
			i += 1
		if i >= pts.size() - 1 and here.distance_to(pts[-1]) < AHEAD_M:
			way = _next(roads, here)
			i = 1
			continue
		var aim := pts[i] - here
		lv.player_ctrl.cam_yaw = atan2(aim.x, aim.y) + PI
		if here.distance_to(stuck_at) > 3.0:
			stuck_at = here
			stuck_from = now
		elif now - stuck_from > int(STUCK_S * 1.0e6):
			if there:                                 # the ground is there and he does not get on: that is the way's fault, and told
				helped += 1
				print("HELPED at %.1f s: no way on at %s, set down %s further on; mounted %s" % [(now - t0) / 1.0e6, here.round(), pts[i].round(), vm.is_mounted(slot)])
				_saddle(lv, vm, hb, slot, pts[i], pts[mini(i + 1, pts.size() - 1)])
			stuck_from = now
		if (now - t0) / 60.0e6 > int(minute["n"]) + 1:
			print("MINUTE %d | longest frame %d ms at %s (ours alone %d) | %d over %d ms | longest wait for ground %d ms | memory %d MB | at %s, %d m" % [
				int(minute["n"]) + 1, minute["long"], (minute["at"] as Vector2).round(), minute["ours"], minute["over"], opt["long"], minute["wait"],
				OS.get_static_memory_usage() >> 20, here.round(), minute["m"]])
			minute = {"n": int(minute["n"]) + 1, "long": 0, "ours": 0, "wait": 0, "at": here, "over": 0, "m": 0.0}
			prev = Time.get_ticks_usec()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	_stop = true
	th.wait_to_finish()
	await _seconds(20.0)
	print("LONG RIDE END %.1f km, helped %d times, memory at rest %d MB (highest %d)" % [far / 1000.0, helped, OS.get_static_memory_usage() >> 20, OS.get_static_memory_peak_usage() >> 20])
	quit(0)


## Him and his horse at `p`, facing `to`, he in the saddle.
func _saddle(lv: LivingValley, vm: ValleyMounts, hb: HorseBody, slot: int, p: Vector2, to: Vector2) -> void:
	if vm.is_mounted(slot):
		vm.dismount(slot, true)
	var yaw := atan2(to.x - p.x, to.y - p.y)
	var y := float(lv.world.ground_y_at(p.x, p.y)) + 0.05
	hb.mode = &"idle"
	hb.place(Vector3(p.x, y, p.y), yaw)
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.y) + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.2)
	lv.player_ctrl.cam_yaw = yaw + PI
	vm.mount(slot, "bramble")


## The road ridden least that begins or ends nearest, from the end that lies nearer: its points in that order.
func _next(roads: Array, from: Vector2) -> PackedVector2Array:
	var best := {}
	var best_d := INF
	for rd: Dictionary in roads:
		var pts: PackedVector2Array = rd["pts"]
		var d := minf(pts[0].distance_to(from), pts[-1].distance_to(from)) + float(rd["n"]) * 5000.0
		if d < best_d:
			best_d = d
			best = rd
	best["n"] += 1
	var out: PackedVector2Array = (best["pts"] as PackedVector2Array).duplicate()
	if out[-1].distance_to(from) < out[0].distance_to(from):
		out.reverse()
	return out
