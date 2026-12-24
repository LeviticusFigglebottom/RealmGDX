extends "res://world/settlement/tools/settlement_photos.gd"
## A long ride as a player makes it, in a window: a new journey from the menu, then his horse under him and the keys held, at the
## gallop along the country's roads for `minutes`. A line a minute: the longest frame, the longest time the ground 12 m before the
## horse was not there yet, the memory, and where he was. Every frame over `long` ms by name: what the pager did in it, and whether a clock
## on a thread of its own, which touches nothing but the time, stood still with it (then the machine held it, not the game).
## POPPED: a place that came to stand out of nothing, no silhouette before it. NEAR: one whose houses came nearer than `near` m before him.
## He rides as one who minds his horse: she is let breathe at a trot before she is blown.
## plant=1 proves the instrument: at 20 s the game's own thread stands still for 300 ms, at 40 s a place near him is taken for one
## that did not stand. The run says at its end whether both were told.
##   REALM_REGION=1 godot --path game --script res://tools/perf/long_ride.gd -- normalprio out=<dir> --saves-root=<dir> --prefs-dir=<dir> [minutes=60] [long=50] [near=140] [plant=1]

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


## How long the thread's clock stood still between two moments, its pauses over 15 ms together.
func _stood(from: int, to: int) -> int:
	OS.delay_msec(6)                      # it looks once more, so that a gap still open is closed
	var n := _clock_n
	var out := 0
	for i in range(maxi(1, n - 4000), n):
		var a := _clock_t[(i - 1) % 4096]
		var b := _clock_t[i % 4096]
		if b > from and a < to:
			if b - a > 15000.0:
				out += int(minf(b, to) - maxf(a, from))
	return out / 1000


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _run() -> void:
	var opt := {"minutes": 60.0, "long": 50.0, "near": 140.0, "plant": 0.0}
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
	if not rg.visuals:
		print("LONG RIDE no silhouettes are made without a window: what POPPED tells is worth nothing in this run")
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
	var stuck_ms := 0                     # frames, each for 100 ms at most: a pause of the machine is no wall
	var stood := {}
	for run in rg.site_runs:
		stood[run] = 2 if run.state == RegionPager.LIVE else int(rg.far_sites.has(run.block.page.id))
	var plants := {"stop": int(opt["plant"]), "place": int(opt["plant"])}      # 1 to come, 2 done, 3 told
	var popped := 0
	var spare := false
	while Time.get_ticks_usec() - t0 < int(opt["minutes"] * 60.0e6):
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - prev) / 1000
		var here := _xz(hb.global_position)
		if ms > int(opt["long"]):
			var held := _stood(prev, now)
			var top: Array = rg._frame_top.duplicate()
			if plants["stop"] == 2 and ms >= 300 and held < ms / 2:
				plants["stop"] = 3
			print("LONG at %.1f s %d ms, the other clock stood %d ms; pager %d us, %s; at %s" % [(now - t0) / 1.0e6, ms, held, rg.frame_us, top, here.round()])
			minute["over"] += 1
			minute["ours"] = maxi(minute["ours"], ms - held)
			now = Time.get_ticks_usec()
		if ms > int(minute["long"]):
			minute["long"] = ms
			minute["at"] = here
		prev = now
		stuck_ms += mini(ms, 100)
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
		var cam := root.get_camera_3d()
		var sees := minf(rg.load_m, cam.far if cam != null else INF)
		for run in rg.site_runs:
			var how := 2 if run.state == RegionPager.LIVE else int(rg.far_sites.has(run.block.page.id))      # nothing, its silhouette, whole
			var had := int(stood.get(run, 0))
			if how > had:
				var d := RegionGrid.rect_distance(run.rect, here.x, here.y)
				if (had == 0 and d < sees) or d < float(opt["near"]):
					popped += int(had == 0)
					if had == 0 and plants["place"] == 2:
						plants["place"] = 3
					print("%s at %.1f s %s came to stand %.0f m off, %s him" % ["POPPED" if had == 0 else "NEAR", (now - t0) / 1.0e6, String(run.st.get("id", "?")), d, "before" if (run.rect.get_center() - here).dot(_xz(hb.forward())) > 0.0 else "behind"])
			stood[run] = how
		if plants["place"] == 1 and now - t0 > 40000000:
			plants["place"] = 2
			var best: RegionPager.SiteRun = null
			for run2 in rg.site_runs:
				if int(stood[run2]) > 0 and (best == null or RegionGrid.rect_distance(run2.rect, here.x, here.y) < RegionGrid.rect_distance(best.rect, here.x, here.y)):
					best = run2
			if best != null:
				stood[best] = 0
		if plants["stop"] == 1 and now - t0 > 20000000:
			plants["stop"] = 2
			OS.delay_msec(300)
		# ---- the reins
		var wind := hb.stamina / MountData.rf("stamina_max", 100.0)
		if spare != (wind < (0.75 if spare else 0.15)):
			spare = not spare
			if spare:
				Input.action_release(&"sprint")
			else:
				Input.action_press(&"sprint")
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
			stuck_ms = 0
		elif stuck_ms > int(STUCK_S * 1000.0):
			if there:                                 # the ground is there and he does not get on: that is the way's fault, and told
				helped += 1
				print("HELPED at %.1f s: no way on at %s, set down %s further on; mounted %s" % [(now - t0) / 1.0e6, here.round(), pts[i].round(), vm.is_mounted(slot)])
				_saddle(lv, vm, hb, slot, pts[i], pts[mini(i + 1, pts.size() - 1)])
			stuck_ms = 0
		if (now - t0) / 60.0e6 > int(minute["n"]) + 1:
			print("MINUTE %d | longest frame %d ms at %s (not the machine's %d) | %d over %d ms | longest wait for ground %d ms | memory %d MB | at %s, %d m" % [
				int(minute["n"]) + 1, minute["long"], (minute["at"] as Vector2).round(), minute["ours"], minute["over"], opt["long"], minute["wait"],
				OS.get_static_memory_usage() >> 20, here.round(), minute["m"]])
			minute = {"n": int(minute["n"]) + 1, "long": 0, "ours": 0, "wait": 0, "at": here, "over": 0, "m": 0.0}
			prev = Time.get_ticks_usec()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	_stop = true
	th.wait_to_finish()
	await _seconds(20.0)
	if opt["plant"] > 0.0:
		print("LONG RIDE planted: the stop %s, the place %s" % ["told as ours" if plants["stop"] == 3 else "NOT TOLD", "told" if plants["place"] == 3 else "NOT TOLD"])
	print("LONG RIDE END %.1f km, helped %d times, %d places out of nothing, memory at rest %d MB (highest %d)" % [far / 1000.0, helped, popped, OS.get_static_memory_usage() >> 20, OS.get_static_memory_peak_usage() >> 20])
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
