extends "res://world/settlement/tools/settlement_photos.gd"
## A long ride as a player makes it, in a window: a new journey from the menu, then his horse under him and the keys held, at the
## gallop along the country's roads for `minutes`. A line a minute: the longest frame, the longest time the ground 12 m before the
## horse was not there yet, the memory, and where he was. Every frame over `long` ms by name: what the pager did in it, and whether a clock
## on a thread of its own, which touches nothing but the time, stood still with it (then the machine held it, not the game).
## POPPED: a place that came to stand out of nothing, no silhouette before it. NEAR: one whose houses came nearer than `near` m before him.
## Before a cart that comes the other way he turns out, right, then left; only then is he set down further on (HELPED, what stood there, a picture).
## He rides as one who minds his horse: she is let breathe at a trot before she is blown.
## tour=1 (2: the other way round): from Belorgard's square by the roads to the smallest village, a middling town, the largest place and home, over again until
## the time is out; LEG lines give each way's frame times, the card's, the memory of game and card, and with shots=1 a picture of each
## place as he comes in (what the picture costs is not counted). Without it he takes the road ridden least.
## parts=1: a frame over `long` ms names whose turn it was. An unseen child behind every node that works each frame looks at the time;
## what lies between two looks is the later one's (and the engine's own nodes before it), or the drawing's, the physics', the wait's.
## plant=1 proves the instrument: at 20 s the game's own thread stands still for 300 ms, at 40 s a place near him is taken for one
## that did not stand. The run says at its end whether both were told.
##   REALM_REGION=1 godot --path game --script res://tools/perf/long_ride.gd -- normalprio out=<dir> --saves-root=<dir> --prefs-dir=<dir> [minutes=60] [long=50] [near=140] [tour=1] [parts=1] [shots=1] [pid=<file>] [plant=1]

const AHEAD_M := 14.0
const REIN_M := 7.0
const STUCK_S := 6.0

const PART_US := 1000                    # a turn shorter than this is not written down

var _parts: Array = []                    # this frame's turns: [us, whose]
var _mark_at := 0
var _new: Array[Node] = []
var _marks := 0


class Mark extends Node:
	var host: Object = null
	var whose := ""

	func _process(_dt: float) -> void:
		host.call(&"_turn", whose)

	func _physics_process(_dt: float) -> void:
		host.call(&"_turn", whose + " (step)")


func _turn(whose: String) -> void:
	var now := Time.get_ticks_usec()
	var w: Variant = _who.get(whose)
	if w == null:
		_who[whose] = [now - _mark_at, 1]
	else:
		w[0] += now - _mark_at
		w[1] += 1
	if now - _mark_at >= PART_US:
		_parts.append([now - _mark_at, whose])
	_mark_at = now


func _came(n: Node) -> void:
	if n.get_script() != null and not n is Mark and (n.has_method(&"_process") or n.has_method(&"_physics_process")):
		_new.append(n)


func _mark_new() -> void:
	for n: Variant in _new:
		if not is_instance_valid(n) or not (n as Node).is_inside_tree():
			continue
		var nd := n as Node
		var mk := Mark.new()
		mk.host = self
		mk.whose = (nd.get_script() as Script).resource_path.get_file()
		if mk.whose == "":
			mk.whose = String(nd.name)
		mk.process_priority = nd.process_priority
		mk.process_physics_priority = nd.process_physics_priority
		nd.add_child(mk, false, Node.INTERNAL_MODE_FRONT)       # the game's own code does not see it among the children
		_marks += 1
	_new.clear()


func _mark_all() -> void:
	for n: Node in root.find_children("*", "", true, false):
		_came(n)
	node_added.connect(_came)
	for last: bool in [false, true]:                            # before every node's turn and after it
		var mk := Mark.new()
		mk.host = self
		mk.whose = "the engine's nodes at the end" if last else "the engine before the nodes"
		mk.process_priority = (1 << 20) if last else -(1 << 20)
		mk.process_physics_priority = mk.process_priority
		root.add_child(mk)
	physics_frame.connect(func() -> void: _turn("between the picture and the step (the wait for the screen, input)"))
	process_frame.connect(func() -> void: _turn("the physics' own step, or the wait"))
	RenderingServer.frame_pre_draw.connect(func() -> void: _turn("calls put off to the frame's end, timers, tweens"))
	RenderingServer.frame_post_draw.connect(func() -> void: _turn("drawing"))


## [whose, ms] of a frame's turns, each name once, the longest first.
var _who := {}                              # whose -> [us of all its turns, how many turns]
var _who_us := 0.0
var _who_n := 0
var _mon := {}                              # what the engine says of itself, summed over the looks
var _mon_n := 0
const MONITORS := {"the frame's scripts and nodes, ms": Performance.TIME_PROCESS, "physics, ms a step": Performance.TIME_PHYSICS_PROCESS,
	"ways, ms": Performance.TIME_NAVIGATION_PROCESS, "nodes": Performance.OBJECT_NODE_COUNT, "objects": Performance.OBJECT_COUNT,
	"bodies awake": Performance.PHYSICS_3D_ACTIVE_OBJECTS, "body pairs": Performance.PHYSICS_3D_COLLISION_PAIRS,
	"drawn things": Performance.RENDER_TOTAL_OBJECTS_IN_FRAME, "draw calls": Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
	"triangles": Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME, "ways' agents": Performance.NAVIGATION_AGENT_COUNT,
	"drawing's own ms on the processor": -1, "drawing's preparation, ms": -2}


## Every frame of the ride, not only the long ones: whose turns they were made of. This table goes with every batch.
func _count_frame(us: int) -> void:
	_who_us += us
	_who_n += 1
	if _who_n % 30 == 0:
		_mon_n += 1
		for k: String in MONITORS:
			var id: int = MONITORS[k]
			var v := 0.0
			if id >= 0:
				v = Performance.get_monitor(id as Performance.Monitor) * (1000.0 if k.contains("ms") else 1.0)
			elif id == -1:
				v = RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
			else:
				v = RenderingServer.get_frame_setup_time_cpu()
			_mon[k] = float(_mon.get(k, 0.0)) + v


func _tell_who() -> void:
	var ks := _who.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return _who[a][0] > _who[b][0])
	var named := 0.0
	for k: String in ks:
		named += _who[k][0]
	var n := maxf(_who_n, 1.0)
	print("WHO %d frames, %.2f ms each: %.2f ms of them told below" % [_who_n, _who_us / n / 1000.0, named / n / 1000.0])
	for k: String in ks.slice(0, 70):
		print("WHO %7.3f ms a frame, %6.2f turns a frame  %s" % [_who[k][0] / n / 1000.0, _who[k][1] / n, k])
	Lap.tell(n)
	for k: String in _mon:
		print("MON %12.2f  %s" % [_mon[k] / maxf(_mon_n, 1.0), k])


func _whose(parts: Array) -> Array:
	var by := {}
	for t: Array in parts:
		by[t[1]] = int(by.get(t[1], 0)) + int(t[0])
	var out: Array = by.keys().map(func(k: String) -> Array: return [k, by[k] / 1000.0])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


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


## What stands before the horse where she could not go on: every body in a box as wide as she is, 3 m ahead of her.
func _in_the_way(hb: HorseBody, ahead: Vector2) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 1.5, 3.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 0xFFFFFFFF
	var d := Vector3(ahead.x, 0.0, ahead.y).normalized()
	q.transform = Transform3D(Basis.looking_at(d), hb.global_position + d * 2.2 + Vector3.UP * 1.25)
	for hit: Dictionary in hb.get_world_3d().direct_space_state.intersect_shape(q, 12):
		var n := hit["collider"] as Node3D
		if n != null:
			print("IN THE WAY %s (%s) at %s, layer %d; she stands at %s, refuses '%s'" % [n.get_path(), n.get_class(), n.global_position.snapped(Vector3.ONE * 0.1), int(n.get(&"collision_layer")),
				hb.global_position.snapped(Vector3.ONE * 0.1), hb.refusal])


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _run() -> void:
	var opt := {"minutes": 60.0, "long": 50.0, "near": 140.0, "plant": 0.0, "tour": 0.0, "parts": 0.0, "shots": 0.0, "skip": 0.0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_float()
		elif a.begins_with("pid="):                              # for a clock in a process of its own
			var pf := FileAccess.open(a.trim_prefix("pid="), FileAccess.WRITE)
			pf.store_string(str(OS.get_process_id()))
			pf.close()
	DirAccess.make_dir_recursive_absolute(_out)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	_menu().call("launch_new_world")
	await _until(func() -> bool: return _valley() != null, 90.0)
	await _until(func() -> bool: return not bool(_launcher.call(&"is_veiled")), 300.0)      # the loading card is down, as for a player
	await _seconds(8.0)
	var lv := _valley() as LivingValley
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	if opt["skip"] > 0.0:                    # so many hours pass before he sets out: what begins on the second day only is in the ride
		var ck := lv.living_clock as LivingClock
		ck.advance_minutes(roundi(opt["skip"] * 60.0))
		await _until(func() -> bool: return ck.pending_jobs().is_empty() and not ck.passing(), 60.0)
		ck.rig.set_hour(posmod(ck._tick(), 1440) / 60.0, false)       # the sky to the Chronicle's minute, and both run on from here
		ck._last_run_minutes = ck.rig.get_run_minutes()
		ck.settle(0)
		await _seconds(4.0)
		print("LATER %.0f hours on, it is day %d, %.2f h" % [opt["skip"], ck._tick() / 1440, ck.rig.get_hour()])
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
	var tour := _tour(rg, opt["tour"] == 2.0) if opt["tour"] > 0.0 else []
	var leg := 0
	var way: PackedVector2Array = tour[0]["way"] if not tour.is_empty() else _next(roads, Vector2.ZERO)
	for tl: Dictionary in tour:
		print("TOUR %s, %.0f m" % [tl["to"], SettlementPlanner.poly_len(tl["way"])])
	var from: Vector2 = way[0]
	lv.world.teleport_player(lv.player_actor, Vector3(from.x, float(lv.world.ground_y_at(from.x, from.y)) + 0.1, from.y))
	# (ground_live_at: Belorgard's own ground is no page of the pager's, whose collision_live says no there for ever)
	var t_ground := Time.get_ticks_msec()
	await _until(func() -> bool: return lv.world.held_points().is_empty() and lv.world.ground_live_at(from.x, from.y), 180.0)
	print("GROUND under the start after %.1f s" % ((Time.get_ticks_msec() - t_ground) / 1000.0))
	await _seconds(2.0)
	_saddle(lv, vm, hb, slot, from, way[1])
	await _seconds(2.0)
	if not vm.is_mounted(slot):
		print("LONG RIDE FAIL he is not in the saddle: %s" % [vm.can_mount(slot, "bramble")])
		quit(1)
		return
	var vr := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	if opt["parts"] > 0.0:
		_mark_all()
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
	var ms_all := PackedFloat32Array()       # this leg's frames, their time on the card, and the same of the whole ride
	var gpu_all := PackedFloat32Array()
	var ms_ride := PackedFloat32Array()
	var leg_from := t0
	var own := PackedFloat32Array()          # ms of this tool's own work
	var tool_from := t0
	var card_most := 0
	var worst := {}                          # whose turn -> [times over `long`, ms together, the longest, where]
	var unhorsed := 0
	Lap.us.clear()
	print("RIDE BEGINS %.3f" % Time.get_unix_time_from_system())
	while Time.get_ticks_usec() - t0 < int(opt["minutes"] * 60.0e6):
		own.append((Time.get_ticks_usec() - tool_from) / 1000.0)
		prev = Time.get_ticks_usec()           # a frame is what lies between this tool's own work, which is left out and told by itself
		_mark_at = prev
		await process_frame
		var now := Time.get_ticks_usec()
		tool_from = now
		var parts := _parts
		_parts = []
		_mark_new()
		_count_frame(now - prev)
		var ms := (now - prev) / 1000
		ms_all.append((now - prev) / 1000.0)
		gpu_all.append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
		var here := _xz(hb.global_position)
		if ms > int(opt["long"]):
			var held := _stood(prev, now)
			var top: Array = rg._frame_top.duplicate()
			if plants["stop"] == 2 and ms >= 300 and held < ms / 2:
				plants["stop"] = 3
			var whose := _whose(parts)
			print("LONG at %.1f s %d ms, the other clock stood %d ms; pager %d us, %s; at %s; unix %.3f; %s" % [(now - t0) / 1.0e6, ms, held, rg.frame_us, top, here.round(),
				Time.get_unix_time_from_system() - (Time.get_ticks_usec() - prev) / 1.0e6, "; ".join(whose.slice(0, 9).map(func(w: Array) -> String: return "%s %.0f" % w))])
			if held < ms / 2 and not whose.is_empty():
				var w0: Array = worst.get_or_add(whose[0][0], [0, 0.0, 0.0, Vector2.ZERO])
				w0[0] += 1
				w0[1] += whose[0][1]
				if whose[0][1] > w0[2]:
					w0[2] = whose[0][1]
					w0[3] = here.round()
			minute["over"] += 1
			minute["ours"] = maxi(minute["ours"], ms - held)
		if ms > int(minute["long"]):
			minute["long"] = ms
			minute["at"] = here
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
		for run in rg.site_runs if ms_all.size() % 4 == 0 else []:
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
			create_timer(0.0).timeout.connect(func() -> void: OS.delay_msec(300))     # in the game's time, not in this tool's
		# ---- the reins
		var wind := hb.stamina / MountData.rf("stamina_max", 100.0)
		if spare != (wind < (0.75 if spare else 0.15)):
			spare = not spare
			if spare:
				Input.action_release(&"sprint")
			else:
				Input.action_press(&"sprint")
		var pts: PackedVector2Array = way
		while i < pts.size() - 1 and _passed(pts, i, here):
			i += 1
		if i >= pts.size() - 1 and here.distance_to(pts[-1]) < AHEAD_M:
			i = 1
			if tour.is_empty():
				way = _next(roads, here)
				continue
			card_most = maxi(card_most, _leg(tour[leg % tour.size()], ms_all, gpu_all, (now - leg_from) / 1.0e6))
			ms_ride.append_array(ms_all)
			ms_all.clear()
			gpu_all.clear()
			if opt["shots"] > 0.0 and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_out.path_join("leg_%02d_%s.png" % [leg, String(tour[leg % tour.size()]["to"]).validate_filename()]))
			leg += 1
			way = tour[leg % tour.size()]["way"]
			_parts = []
			leg_from = Time.get_ticks_usec()
			continue
		var aim := _ahead(pts, i, here) - here
		if stuck_ms > 1500:                           # a cart comes the other way: round it, first by the right, then by the left
			aim = aim.normalized().rotated(1.1 if stuck_ms < 3700 else -1.1)
		lv.player_ctrl.cam_yaw = atan2(aim.x, aim.y) + PI
		if not vm.is_mounted(slot):                    # thrown, or down: on again where she stands
			unhorsed += 1
			print("UNHORSED at %.1f s at %s" % [(now - t0) / 1.0e6, here.round()])
			await _seconds(3.0)
			_saddle(lv, vm, hb, slot, here, pts[i])
			await _seconds(1.0)
			_parts = []
			stuck_ms = 0
			continue
		if here.distance_to(stuck_at) > 3.0:
			stuck_at = here
			stuck_ms = 0
		elif stuck_ms > int(STUCK_S * 1000.0):
			if there:                                 # the ground is there and he does not get on: that is the way's fault, and told
				helped += 1
				print("HELPED at %.1f s: no way on at %s, set down %s further on; mounted %s" % [(now - t0) / 1.0e6, here.round(), pts[i].round(), vm.is_mounted(slot)])
				_in_the_way(hb, _xz(hb.forward()))
				root.get_texture().get_image().save_png(_out.path_join("helped_%02d.png" % helped))
				_saddle(lv, vm, hb, slot, pts[i], pts[mini(i + 1, pts.size() - 1)])
			stuck_ms = 0
		if (now - t0) / 60.0e6 > int(minute["n"]) + 1:
			print("MINUTE %d | longest frame %d ms at %s (not the machine's %d) | %d over %d ms | longest wait for ground %d ms | memory %d MB | at %s, %d m" % [
				int(minute["n"]) + 1, minute["long"], (minute["at"] as Vector2).round(), minute["ours"], minute["over"], opt["long"], minute["wait"],
				OS.get_static_memory_usage() >> 20, here.round(), minute["m"]])
			minute = {"n": int(minute["n"]) + 1, "long": 0, "ours": 0, "wait": 0, "at": here, "over": 0, "m": 0.0}
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	print("RIDE ENDS %.3f" % Time.get_unix_time_from_system())
	card_most = maxi(card_most, _leg({"to": "(the time is out)"} if not tour.is_empty() else {"to": "the whole ride"}, ms_all, gpu_all, (Time.get_ticks_usec() - leg_from) / 1.0e6))
	ms_ride.append_array(ms_all)
	_leg({"to": "ALL"}, ms_ride, PackedFloat32Array([0.0]), (Time.get_ticks_usec() - t0) / 1.0e6)
	_tell_who()
	var names := worst.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return worst[a][2] > worst[b][2])
	for nm: String in names.slice(0, 20):
		print("SLOWEST %s: longest %.0f ms at %s; %d frames over %d ms led by it, %.0f ms together" % [nm, worst[nm][2], worst[nm][3], worst[nm][0], opt["long"], worst[nm][1]])
	own.sort()
	print("RIDE looked at %d nodes' turns; unhorsed %d times; the card held %d MB at most; this tool's own work, left out: middle %.1f, 99th %.1f ms a frame" % [_marks, unhorsed, card_most, own[own.size() / 2], own[int(own.size() * 0.99)]])
	_stop = true
	th.wait_to_finish()
	await _seconds(20.0)
	if opt["plant"] > 0.0:
		print("LONG RIDE planted: the stop %s, the place %s" % ["told as ours" if plants["stop"] == 3 else "NOT TOLD", "told" if plants["place"] == 3 else "NOT TOLD"])
	print("LONG RIDE END %.1f km, helped %d times, %d places out of nothing, memory at rest %d MB (highest %d)" % [far / 1000.0, helped, popped, OS.get_static_memory_usage() >> 20, OS.get_static_memory_peak_usage() >> 20])
	quit(0)


## One way's line; what the card holds now, in MB.
func _leg(tl: Dictionary, ms: PackedFloat32Array, gpu: PackedFloat32Array, s: float) -> int:
	var card := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) >> 20
	if ms.is_empty() or gpu.is_empty():
		return card
	var a := ms.duplicate()
	a.sort()
	var g := gpu.duplicate()
	g.sort()
	var n := a.size()
	var over := [0, 0, 0]
	for v in a:
		for k in 3:
			over[k] += int(v > [33.4, 50.0, 100.0][k])
	print("LEG to %s, %.0f s, %d frames: middle %.1f, 99th %.1f, 99.9th %.1f, longest %.0f ms; over 33 / 50 / 100 ms: %d / %d / %d; the card middle %.1f, 99th %.1f ms; memory %d MB, card %d MB" % [
		tl["to"], s, n, a[n / 2], a[int(n * 0.99)], a[int(n * 0.999)], a[n - 1], over[0], over[1], over[2], g[g.size() / 2], g[int(g.size() * 0.99)], OS.get_static_memory_usage() >> 20, card])
	return card


## Home, the smallest village, a middling place, the largest, home: [{to, way}] by the plan's roads.
func _tour(rg: RegionPager, other_way: bool) -> Array:
	var at := {}                                  # node -> where its roads end
	var out_of := {}                              # node -> [[other node, way]]
	for rd: Dictionary in rg.design.plan["roads"]:
		var pts: PackedVector2Array = rd["points"]
		var ab := [String(rd["from"]), String(rd["to"])]
		var back := pts.duplicate()
		back.reverse()
		for k in 2:
			if ab[k] == "" or ab[1 - k] == "":     # a road that ends nowhere joins nothing
				continue
			(out_of.get_or_add(ab[k], []) as Array).append([ab[1 - k], back if k == 1 else pts])
			at[ab[k]] = pts[0] if k == 0 else pts[-1]
	var home := ""                                # Belorgard's square: the end of a road nearest the middle of the world
	for n: String in at:
		if home == "" or (at[n] as Vector2).length() < (at[home] as Vector2).length():
			home = n
	var houses := {}
	for run in rg.site_runs:
		var id := String(run.st["id"])
		if id.begins_with("settlement_"):
			var h := id.trim_prefix("settlement_").get_slice("_", 0) + "_" + id.trim_prefix("settlement_").get_slice("_", 1)
			houses[h] = int(houses.get(h, 0)) + (run.st["parts"] as Array).filter(func(q: Dictionary) -> bool: return String(q.get("kind", "")) == "structure").size()
	var towns: Array = (rg.design.plan["hamlets"] as Array).filter(func(h: Dictionary) -> bool: return at.has(String(h["node"])) and String(h["node"]) != home)
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(houses.get(String(a["id"]), 0)) < int(houses.get(String(b["id"]), 0)))
	if towns.is_empty():
		return []
	var stops: Array = [towns[0]]
	if towns.size() > 2:
		stops.append(towns[towns.size() / 2])
	if towns.size() > 1:
		stops.append(towns[-1])
	if other_way:
		stops.reverse()
	var out: Array = []
	var here := home
	for h: Dictionary in stops:
		out.append({"to": "%s (%d houses)" % [h["id"], houses.get(String(h["id"]), 0)], "way": _way(out_of, here, String(h["node"]))})
		here = String(h["node"])
	out.append({"to": "Belorgard", "way": _way(out_of, here, home)})
	return out.filter(func(tl: Dictionary) -> bool: return (tl["way"] as PackedVector2Array).size() > 1)


## The shortest way by road from node `a` to node `b`.
func _way(out_of: Dictionary, a: String, b: String) -> PackedVector2Array:
	var cost := {a: 0.0}
	var ways := {a: PackedVector2Array()}
	var done := {}
	while true:
		var n := ""
		for k: String in cost:
			if not done.has(k) and (n == "" or cost[k] < cost[n]):
				n = k
		if n == "" or n == b:
			break
		done[n] = true
		for e: Array in out_of.get(n, []):
			var c: float = cost[n] + SettlementPlanner.poly_len(e[1])
			if not cost.has(e[0]) or c < cost[e[0]]:
				cost[e[0]] = c
				var w: PackedVector2Array = (ways[n] as PackedVector2Array).duplicate()
				w.append_array(e[1])
				ways[e[0]] = w
	return ways.get(b, PackedVector2Array())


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
## He keeps to the road round its bends: he looks REIN_M ahead ALONG the line from where he is beside it. Aiming at the next point itself cut
## the corner by Belorgard's mill and took him down the bank (24 Dec).
func _ahead(pts: PackedVector2Array, i: int, here: Vector2) -> Vector2:
	var at := Geometry2D.get_closest_point_to_segment(here, pts[i - 1], pts[i])
	var left := REIN_M
	for k in range(i, pts.size()):
		var step := at.distance_to(pts[k])
		if step >= left:
			return at.move_toward(pts[k], left)
		left -= step
		at = pts[k]
	return at


func _passed(pts: PackedVector2Array, i: int, here: Vector2) -> bool:
	var on := Geometry2D.get_closest_point_to_segment(here, pts[i - 1], pts[i])
	var next := Geometry2D.get_closest_point_to_segment(here, pts[i], pts[i + 1])
	return on.distance_to(pts[i]) < 0.5 or here.distance_to(next) < here.distance_to(on)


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
