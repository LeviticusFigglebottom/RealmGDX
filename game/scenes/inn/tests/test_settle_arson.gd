extends SceneTree
## Gate: extreme multi-zone arson scaling for the debris settle queue (matter/settle_queue.gd).
## Reproduces the M2 verifier's 8-zone conflagration stress scenario (strongroom door, guest doors 1-2, stair,
## balcony deck, and ground-floor timber burning simultaneously with 100-200+ settle spots):
##   1. Settle tick wall time stays within release limits (p99 <= 15 ms, worst <= 30 ms);
##   2. `note_bricks()` stays bounded (throttled & staggered away from `hot_spots(64)`, work deducted from `step()`);
##   3. Fair scheduling + expiring drain priority prevent stage-0/stage-2 starvation (LIVE spots actually drop stubs
##      and expiring spots drain cleanly via `spot_done()` with 0 forced evictions of busy spots).
## Control `nofairsched` (old unbudgeted `note_bricks` + strict stage-0 + single `_rr` thrashing) must FAIL.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_settle_arson.gd -- [nofairsched]
## Exit code = failed checks.

var sc
var b
var region: MatterRegion
var sim: Object
var fails := 0
var checks := 0
var nofairsched := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + msg)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _wood_near(c: Vector3i, r_xz := 24, r_y := 12) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var bd := 1 << 30
	for y in range(c.y - r_y, c.y + r_y + 1, 2):
		for z in range(c.z - r_xz, c.z + r_xz + 1, 2):
			for x in range(c.x - r_xz, c.x + r_xz + 1, 2):
				var p := Vector3i(x, y, z)
				if not region.inside_cell(p):
					continue
				var m: int = sim.get_cell(p)
				if m != 0 and sim.get_material_name(m) == "wood":
					var d := p.distance_squared_to(c)
					if d < bd:
						bd = d
						best = p
	return best


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	nofairsched = "nofairsched" in args
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.set("auto_local_player", false)
	root.add_child(sc)
	b = sc.bubble
	b.settle_no_fair_sched = nofairsched
	b.fire.mode = &"none"     # let all 8 ignition zones build a full multi-room conflagration
	region = b.region
	sim = region.sim
	b.join_player(0, "Arson", "a grey hood", sc._mat_voxel, sc._mat_glow)
	await frames(30)
	while not sc.mview.stream.complete():
		await frames(10)

	# 8 ignition targets across strongroom door, guest doors 1-2, stair, balcony deck, and ground-floor timber
	var o: Dictionary = b.watch.openings[&"strongroom_door"]
	var door_c := Vector3i((o.from.x + o.to.x) / 2, o.from.y + 4, (o.from.z + o.to.z) / 2)
	var deck_c := region.cell_of(b.stair_top) + Vector3i(0, -1, 0)
	var stair_c := region.cell_of((b.stair_foot + b.stair_top) * 0.5)
	var floor_c := region.cell_of(b.door_at)
	var candidates := [
		door_c,
		Vector3i(InnRooms.DOOR_X[0] + 10 - sc.REGION_LO.x, DungeonInn.DECK_Y + 6 - sc.REGION_LO.y, DungeonInn.HI.z - 2 - sc.REGION_LO.z),
		Vector3i(InnRooms.DOOR_X[1] + 10 - sc.REGION_LO.x, DungeonInn.DECK_Y + 6 - sc.REGION_LO.y, DungeonInn.HI.z - 2 - sc.REGION_LO.z),
		stair_c,
		deck_c,
		deck_c + Vector3i(-40, 0, 12),
		floor_c + Vector3i(40, 8, 60),
		floor_c + Vector3i(-36, 8, 56),
	]
	var targets: Array[Vector3i] = []
	for cand: Vector3i in candidates:
		var w := _wood_near(cand, 20, 12)
		if w.x >= 0:
			targets.append(w)
	print("test_settle_arson: %d ignition targets (nofairsched=%s): %s" % [targets.size(), nofairsched, targets])

	# Burn phase: ignite all 8 targets and keep heating the first 4 s so all 8 catch; douse half at t=28 s so
	# expiring spots overlap active fire spread across t=58..80 s (exercising retirement & forced-eviction pressure).
	var peak_spots := 0
	var peak_bricks := 0
	var min_box_ratio := 1.0
	var live_seen := 0
	var sim_ticks := 0
	var total_s := 80.0
	var total_frames := int(total_s * 60.0)
	var doused := false
	for f in total_frames:
		var t_s := f / 60.0
		if f < 240 and f % 30 == 0:
			for c: Vector3i in targets:
				region.add_heat(0, region.cell_to_world(Vector3(c) + Vector3(0.5, 0.5, 0.5)), 4.0, 900.0)
		if not doused and t_s >= 28.0:
			doused = true
			for i in mini(4, targets.size()):
				var wp := region.cell_to_world(Vector3(targets[i]) + Vector3(0.5, 0.5, 0.5))
				region.paint(0, wp + Vector3(0, 0.5, 0), 10.0, "water", false, false)
		await physics_frame
		if f % 60 == 0 and b.settle_q != null:
			var bl: Dictionary = b.settle_q.backlog()
			var sp_n := int(bl.spots)
			peak_spots = maxi(peak_spots, sp_n)
			peak_bricks = maxi(peak_bricks, int(bl.bricks))
			if sp_n >= 40:
				var live_n := sp_n - int(bl.in_box_pass)
				live_seen = maxi(live_seen, live_n)
				min_box_ratio = minf(min_box_ratio, float(bl.in_box_pass) / float(sp_n))
			if f > 0 and f % 1200 == 0:
				print("  t=%.0fs spots=%d live=%d bricks=%d stubs=%d forced_evicts=%d" % [t_s, sp_n, sp_n - int(bl.in_box_pass), int(bl.bricks), b.stubs_dropped, b.settle_forced_evicts])
		sim_ticks = region.tick

	var ts: Array = Array(b.settle_times)
	ts.sort()
	var med := float(ts[ts.size() / 2]) if not ts.is_empty() else 0.0
	var p99 := float(ts[mini(ts.size() - 1, int(ts.size() * 0.99))]) if not ts.is_empty() else 0.0
	var worst := float(ts[-1]) if not ts.is_empty() else 0.0
	var note_max_ms := (float(b.settle_q.note_max_us) / 1000.0) if b.settle_q != null else 0.0
	var bl_end: Dictionary = b.settle_q.backlog() if b.settle_q != null else {}
	var umax: Dictionary = b.settle_q.unit_max if b.settle_q != null else {}
	print("  summary: calls=%d med=%.1f p99=%.1f worst=%.1f ms; note_max=%.2f ms; peak_spots=%d peak_bricks=%d; stubs=%d settled=%d; forced_evicts=%d; live_peak=%d; end_backlog=%s; unit_max=%s" % [
		ts.size(), med, p99, worst, note_max_ms, peak_spots, peak_bricks, b.stubs_dropped, b.settled, b.settle_forced_evicts, live_seen, bl_end, umax])

	check(peak_spots >= 60, "multi-zone arson reached >= 60 simultaneous fire spots (peak %d, bricks %d)" % [peak_spots, peak_bricks])
	check(p99 <= 15.0 and worst <= 30.0, "settle timings within 15 / 30 ms limits (med %.1f, p99 %.1f, worst %.1f ms)" % [med, p99, worst])
	check(note_max_ms <= 5.0, "note_bricks() stays <= 5.0 ms even at %d bricks (worst %.2f ms)" % [peak_bricks, note_max_ms])
	check(b.settle_forced_evicts == 0, "zero busy spots forcibly evicted before finishing their own work (forced_evicts %d)" % b.settle_forced_evicts)
	check(b.stubs_dropped >= 300, "LIVE stub passes are not starved under multi-zone arson (%d stubs dropped, live peak %d)" % [b.stubs_dropped, live_seen])
	check(live_seen >= 20, "spots graduate through stage 2 to LIVE instead of stalling in_box_pass (live peak %d, end %s)" % [live_seen, bl_end])

	print("SETTLE ARSON: %s (%d/%d passed) in %.1f s%s" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks, (Time.get_ticks_msec() - t0) / 1000.0, " [control nofairsched]" if nofairsched else ""])
	quit(fails)
