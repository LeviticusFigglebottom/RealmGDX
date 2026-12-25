extends SceneTree
## B1 safety gates (docs/slice/b1/SAFETY.md): nobody falls out of the world, old saves load.
##   W   a ValleyWorld with the region on: an arrival over ground that is not there is held (no fall, no walking, no
##       net) and set down when the block is live, whether or not the page's field exists yet; a rider's mount is held
##       with him; a body written straight into unloaded country is held too; a place with no ground is corrected;
##       ground that never comes times out to live ground; two bodies far apart are both served; hamlets are places;
##       `in_dungeon`; the player record's migration.
##   R   the whole Living Valley with the region on: a save made out in the country loads there, held until live;
##       a roster hamlet is a place exactly when the plan has its settlement, and travel to one does not rebuild the world; a schema 1 record made in the barrow (x = 1400)
##       is read as the same place in the barrow and loads there (ValleyEconomyBinding.restore_into_dungeon, on).
##       R5: the hamlet the player is at (active settlement, his slot's place, prices) follows where he stands.
##   O   the whole Living Valley with the region off: teleport, the barrow's door and a load behave as they did, and
##       the hamlet does not follow the position.
## godot --headless --path game --script res://world/region/tests/test_region_safety.gd      (two to four minutes)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 150000

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	_units()
	await _world_gates()
	await _valley_gates(true)
	await _valley_gates(false)
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("REGION SAFETY: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passes, fails])
	quit(0 if fails == 0 else 1)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("region_safety_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


# ------------------------------------------------------------------ pure checks

func _units() -> void:
	var o := ValleyWorld.DUNGEON_WORLD_OFFSET
	_ok(o == Vector3(8192, 0, 0) and ValleyWorld.dungeon_origin(0) == o and ValleyWorld.dungeon_origin(3) == o + Vector3(0, 0, 1536),
		"the barrow is slot 0 at x = 8192; slots step 512 m along z")
	_ok(ValleyWorld.in_dungeon(o) and ValleyWorld.in_dungeon(o + Vector3(-200, 3, 180)) and ValleyWorld.in_dungeon(ValleyWorld.dungeon_origin(5) + Vector3(250, -2, -250)),
		"in_dungeon is true in the slots")
	_ok(not ValleyWorld.in_dungeon(Vector3.ZERO) and not ValleyWorld.in_dungeon(Vector3(1023.9, 0, 0)) and not ValleyWorld.in_dungeon(Vector3(1535, 40, -1535))
			and not ValleyWorld.in_dungeon(Vector3(1400, 1, 0)) and not ValleyWorld.in_dungeon(Vector3(-9000, 0, 0)) and not ValleyWorld.in_dungeon(Vector3(NAN, 0, 0)),
		"in_dungeon is false over the country, its mountain ring and where the barrow used to stand")
	_ok(ValleyWorld.dungeon_slot_at(o + Vector3(3, 0, -40)) == 0 and ValleyWorld.dungeon_slot_at(ValleyWorld.dungeon_origin(2) + Vector3(0, 0, 200)) == 2 and ValleyWorld.dungeon_slot_at(Vector3(100, 0, 600)) == -1,
		"dungeon_slot_at names the slot, -1 in the country")
	# A schema 1 record made in the barrow.
	var v1 := {"schema_version": 1, "pos_mm": [1403250, 1500, -7125], "yaw_mrad": 314, "hamlet_idx": 0, "in_dungeon": true, "loadout": {}}
	var ad := ValleyEconomySave.PlayerAdapter.new()
	var r: Dictionary = ad.from_dict(0, JSON.parse_string(JSON.stringify(v1)))
	var got := ad.take_restored_slot(0)
	_ok(bool(r["ok"]) and int(got["schema_version"]) == ValleyEconomySave.PLAYER_SCHEMA_VERSION and got["pos_mm"] == [8195250, 1500, -7125] and String(got["frame"]) == "valley",
		"a schema 1 record from the barrow migrates to the same dungeon-local place, to the millimetre (%s)" % str(got.get("pos_mm")))
	_ok(ValleyEconomySave.player_pos(got).distance_to(o + Vector3(3.25, 1.5, -7.125)) < 0.002 and ValleyWorld.in_dungeon(ValleyEconomySave.player_pos(got)),
		"... and is in the dungeon")
	_ok(ValleyEconomySave.migrate_player_slot(got) == got, "migration leaves today's record as it is")
	var s1 := {"schema_version": 1, "pos_mm": [12500, 9100, -30250], "yaw_mrad": 0, "hamlet_idx": 2, "in_dungeon": false, "loadout": {}}
	var s2 := ValleyEconomySave.migrate_player_slot(s1)
	_ok(s2["pos_mm"] == [12500, 9100, -30250] and int(s2["hamlet_idx"]) == 2 and s2["in_dungeon"] == false and String(s2["frame"]) == "valley",
		"a schema 1 record from the surface keeps its position and its hamlet")
	_ok(ValleyEconomySave.validate_player_slot(s2) == "" and ValleyEconomySave.validate_player_slot(ValleyEconomySave.make_player_slot(Vector3(600, 9, 100), 0.0, 1, false, {}, "country")) == ""
			and ValleyEconomySave.validate_player_slot({"pos_mm": [0, 0, 0], "frame": "moon"}) != "",
		"records validate; an unknown frame is refused")
	# Plan hamlets name roster hamlets by settlement id only (PLAN_FORMAT.md section 8): a synthetic hamlet (id 0) or
	# one whose settlement is not in the roster is no hamlet of the session and is left out, whatever its index.
	var src := [{"id": "hub", "settlement_id": 9, "pos": Vector2.ZERO, "radius_m": 60.0}, {"id": "hamlet_1", "settlement_id": 77, "pos": Vector2(620, -140), "radius_m": 40.0},
		{"id": "hamlet_2", "settlement_id": 0, "pos": Vector2(-700, 300), "radius_m": 40.0}, {"id": "hamlet_3", "settlement_id": 1234, "pos": Vector2(100, 700), "radius_m": 40.0}]
	var places := RegionPlaces.hamlet_places(src, [{"settlement_id": 5}, {"settlement_id": 9}, {"settlement_id": 77}, {"settlement_id": 31}])
	_ok(places.size() == 2 and int(places[0]["idx"]) == 1 and int(places[1]["idx"]) == 2 and int(RegionPlaces.nearest(places, 500, -100)["idx"]) == 2 and int(RegionPlaces.nearest(places, 200, 0)["idx"]) == 1,
		"plan hamlets map to the roster by settlement id; the nearest is found from a position")
	_ok(RegionPlaces.by_idx(places, 0).is_empty() and RegionPlaces.by_idx(places, 3).is_empty() and int(RegionPlaces.nearest(places, -700, 300)["idx"]) != 3,
		"a synthetic plan hamlet and one whose settlement is not in the roster are left out, not named after the roster hamlet at their index")
	var own := RegionPlaces.hamlet_places(src, [])
	_ok(own.size() == 4 and int(own[2]["idx"]) == 2 and int(own[3]["idx"]) == 3, "with no roster (no session) the plan is its own roster")
	_ok(int(RegionPlaces.containing(places, 610, -130).get("idx", -1)) == 2 and RegionPlaces.containing(places, 500, -100).is_empty(),
		"containing: the hamlet whose pad holds a position, none between pads")


# ------------------------------------------------------------------ a ValleyWorld with the region on

class Watch extends RefCounted:
	var margin := INF        # least height over the design's ground while held
	var drift := 0.0         # most the body moved in the plane while held
	var frames := 0
	var released := false
	var ms := 0
	var card_ms := -1        # when the loading card (ui/arrival_card.gd) was first up, ms into the hold


func _actor(vw: ValleyWorld, id: int) -> RigActor:
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(vw, vw.player_spawn + Vector3(float(id - 9000) * 1.5, 0.4, 0.0), 0.0, mat, mat, RigParts.villager(), &"", id)
	vw.add_player_body(a)
	return a


## Runs frames until `bodies` are all set down (or WAIT_MS), pushing every one of them to walk and jump meanwhile.
func _watch(vw: ValleyWorld, bodies: Array) -> Array:
	var ws: Array = []
	var at0: Array = []
	for b: Node3D in bodies:
		ws.append(Watch.new())
		at0.append(b.global_position)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS:
		var waiting := false
		for i in bodies.size():
			var b: Node3D = bodies[i]
			var w: Watch = ws[i]
			if w.released:
				continue
			if not vw.is_held(b):
				w.released = true
				w.ms = Time.get_ticks_msec() - t0
				var r: Variant = b.get(&"rider")
				if r is RigActor:
					(r as RigActor).move_dir = Vector3.ZERO   # set down: the rider lets go of the reins (the others may wait on)
				continue
			waiting = true
			w.frames += 1
			var p := b.global_position
			# Against the ground the body meets: the page's cells once built (on a slope they step up to 0.25 m under
			# the design's smooth height), the design's own before.
			w.margin = minf(w.margin, p.y - vw.region.ground_y(p.x, p.z))
			w.drift = maxf(w.drift, Vector2(p.x - (at0[i] as Vector3).x, p.z - (at0[i] as Vector3).z).length())
			if b is RigActor:
				(b as RigActor).move_dir = Vector3(1, 0, 0)
				(b as RigActor).sprint = true
				(b as RigActor).want_jump = true
		if not waiting:
			break
		await physics_frame
	for b: Node3D in bodies:
		if b is RigActor:
			(b as RigActor).move_dir = Vector3.ZERO
			(b as RigActor).sprint = false
	return ws


func _stands(vw: ValleyWorld, a: Node3D) -> bool:
	var p := a.global_position
	return vw.ground_live_at(p.x, p.z) and absf(p.y - vw.ground_y_at(p.x, p.z)) < 0.6 and vw.out_of_world(p) == ""


func _world_gates() -> void:
	print("--- W: ValleyWorld, region on")
	var cam := Camera3D.new()            # one camera over the crossroads: a body out in the country is not where it looks
	root.add_child(cam)
	cam.global_position = Vector3(0, 40, 0)
	cam.make_current()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	# The real plan world: the design plans the valley from the seed (no session, so the plan is its own hamlet roster).
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg := vw.region
	_ok(rg != null, "the region is on")
	if rg == null:
		vw.queue_free()
		return
	var a := _actor(vw, 9001)
	var b := _actor(vw, 9002)
	var c := _actor(vw, 9003)
	# Home is Belorgard's middle. The plan world has open pages on every side, so the country near home stays live, but
	# the blocks at the places below (512 m or more from home) are beyond the pager's reach (480 m) and are let go,
	# while their pages' fields (inside 700 m) stay.
	var home := func(k: int) -> Vector3: return Vector3(vw.player_spawn.x + float(k) * 2.0, vw.ground_y_at(vw.player_spawn.x + float(k) * 2.0, vw.player_spawn.z) + 0.3, vw.player_spawn.z)
	var p2 := Vector3(-600.0, vw.ground_y_at(-600.0, -150.0) + 0.3, -150.0)
	var p3 := Vector3(650.0, vw.ground_y_at(650.0, 30.0) + 0.3, 30.0)

	# W1: the page's field is not built yet (nothing has run a frame): only the design knows the height.
	var p1 := Vector3(600.0, vw.ground_y_at(600.0, 100.0) + 0.3, 100.0)
	var no_field := rg.page_field(p1.x, p1.z) == null
	var res := vw.arrive(a, p1)
	_ok(no_field and bool(res["held"]) and vw.is_held(a) and not vw.ground_live_at(p1.x, p1.z), "W1 an arrival where no page field exists yet is held")
	_ok(vw.held_points().size() == 1 and vw._region_focus_points().has(vw.held_points()[0]), "W1 the place it waits at is a focus point of the pager")
	var w: Watch = (await _watch(vw, [a]))[0]
	_ok(w.released and w.frames > 0, "W1 it is set down after %d ms (%d frames held)" % [w.ms, w.frames])
	_ok(w.margin >= -0.02 and w.drift < 0.01, "W1 while held it never dropped under the design's ground (least %.3f m over it) nor moved (%.3f m), though told to run and jump" % [w.margin, w.drift])
	var first_live := ""
	var lives: Array[String] = []
	for l in rg.log_lines:
		if l.contains(" live: "):
			if first_live == "":
				first_live = l
			if lives.size() < 3:
				lives.append(l.left(260))
	print("W1 diag: first lives: %s" % "\n  ".join(lives))
	_ok(first_live.contains("block (1, 0) (2, 2) live"), "W1 the block under it was the first to come (%s)" % first_live.get_slice(" live:", 0))
	await _frames(90)
	# A plant of the country may stand on the very place (since nature's plants a bush does here): then beside it.
	var bound := vw.beside_plants(p1)
	var aside := Vector2(bound.x - p1.x, bound.z - p1.z).length()
	_ok(_stands(vw, a) and a.is_on_floor() and Vector2(a.global_position.x - bound.x, a.global_position.z - bound.z).length() < 0.05 and aside <= ValleyWorld.PLANT_ASIDE_M,
		"W1 it stands on live ground where it was bound, or beside the plant that stands there (%s, %.2f m aside)" % [a.global_position, aside])
	_ok(vw.beside_plants(a.global_position) == a.global_position, "W1 and in no plant")
	var x0 := a.global_position.x
	a.move_dir = Vector3(1, 0, 0)
	await _frames(40)
	a.move_dir = Vector3.ZERO
	_ok(a.global_position.x > x0 + 0.5, "W1 and walks again (%.2f m in 40 frames)" % (a.global_position.x - x0))
	_ok(vw.respawns == 0, "W1 the net caught nobody")

	# W2: the field is built, the blocks are gone. A teleport, a rider on her horse, and a body written straight there.
	vw.arrive(a, home.call(0))
	vw.arrive(b, home.call(1))
	vw.arrive(c, home.call(2))
	cam.global_position = Vector3(vw.player_spawn.x, 40, vw.player_spawn.z)
	var gone := func() -> bool:
		for q: Vector3 in [p1, p2, p3]:
			if rg.collision_live(q.x, q.z) or rg.page_field(q.x, q.z) == null:
				return false
		return true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and not gone.call():
		await physics_frame
	_ok(gone.call(), "W2 back home the country 500 m out lets go (the blocks at three places east and west); its fields stay")
	var hb := HorseBody.new()
	vw.add_child(hb)
	hb.setup("bramble", HorseTerrain.new(vw), false)
	hb.place(home.call(1), 0.0)
	b.carrier = hb
	hb.rider = b
	hb.mode = &"ridden"
	vw.teleport_player(a, p1)
	var rb := vw.arrive(b, p2)
	c.global_position = p3               # no call at all: the world must notice
	await _frames(2)
	_ok(vw.is_held(a) and bool(rb["held"]) and vw.is_held(b) and vw.is_held(hb) and not hb.is_physics_processing(), "W2 a teleport is held, and a rider with the horse under him")
	_ok(vw.is_held(c) and vw.respawns == 0, "W2 a body written straight into unloaded country is held, not thrown back by the net")
	b.move_dir = Vector3(0, 0, 1)
	var ws: Array = await _watch(vw, [a, hb, c])
	var all := true
	var least := INF
	var most := 0.0
	for k: Watch in ws:
		all = all and k.released
		least = minf(least, k.margin)
		most = maxf(most, k.drift)
	_ok(all, "W2 all three are set down (%d, %d, %d ms)" % [(ws[0] as Watch).ms, (ws[1] as Watch).ms, (ws[2] as Watch).ms])
	_ok(least >= -0.02 and most < 0.3, "W2 none dropped under the ground (least %.3f m) or was moved (%.3f m)" % [least, most])
	b.move_dir = Vector3.ZERO
	await _frames(90)
	_ok(_stands(vw, a) and _stands(vw, c) and a.is_on_floor() and c.is_on_floor(), "W2 the two on foot stand on live ground (%s, %s)" % [a.global_position, c.global_position])
	if not (_stands(vw, a) and _stands(vw, c) and a.is_on_floor() and c.is_on_floor()):
		for q: RigActor in [a, c]:
			var qp := q.global_position
			print("W2 diag: %s held %s live %s floor %s y-ground %.2f" % [q.name, vw.is_held(q), vw.ground_live_at(qp.x, qp.z), q.is_on_floor(), qp.y - vw.ground_y_at(qp.x, qp.z)])
		for l in rg.log_lines.slice(-40):
			print("W2 diag log: " + l.left(220))
	_ok(hb.is_physics_processing() and b.carrier == hb and absf(hb.global_position.y - vw.ground_y_at(hb.global_position.x, hb.global_position.z)) < 0.05
			and Vector2(hb.global_position.x - p2.x, hb.global_position.z - p2.z).length() < 1.0, "W2 the horse stands on the ground with her rider, free to go (%s)" % hb.global_position)
	_ok(vw.respawns == 0, "W2 the net caught nobody")
	b.carrier = null
	hb.rider = null
	hb.mode = &"idle"

	# W3: places with no ground.
	var lines := vw.arrival_log.size()
	var r3 := vw.arrive(a, Vector3(3000, 5, 40))
	var at3: Vector3 = r3["at"]
	_ok(bool(r3["corrected"]) and vw.ground_can_be_at(at3.x, at3.z) and not vw.ground_can_be_at(at3.x + 4.0, at3.z) and at3.x < 3000.0 and absf(at3.z - 40.0) < 0.01 and vw.arrival_log.size() > lines,
		"W3 a place beyond the country is corrected to the nearest ground, at the edge of the playable country (%s), and logged" % at3)
	await _watch(vw, [a])
	await _frames(60)
	_ok(_stands(vw, a), "W3 and the body stands there")
	var r4 := vw.arrive(a, Vector3(NAN, 0, 0))
	_ok(bool(r4["corrected"]) and (r4["at"] as Vector3).is_finite() and a.global_position.is_finite(), "W3 a place that is not a number is corrected")
	var r5 := vw.arrive(a, Vector3(100, 5, -4000))
	var at5: Vector3 = r5["at"]
	_ok(bool(r5["corrected"]) and absf(at5.x - 100.0) < 0.01 and vw.ground_can_be_at(at5.x, at5.z) and not vw.ground_can_be_at(at5.x, at5.z - 4.0),
		"W3 a place far north of the country is corrected straight south, onto the edge of the playable country (%s)" % at5)
	await _frames(30)
	_ok(vw.respawns == 0, "W3 the net caught nobody")

	# W4: two bodies as far apart as the page allows, one camera over neither.
	vw.arrive(a, Vector3(764.0, vw.ground_y_at(764.0, 250.0) + 0.3, 250.0))
	vw.arrive(b, Vector3(260.0, vw.ground_y_at(260.0, -250.0) + 0.3, -250.0))
	vw.arrive(c, home.call(2))
	await _watch(vw, [a, b])
	var served := true
	for _i in 420:
		await physics_frame
		served = served and vw.ground_live_at(a.global_position.x, a.global_position.z) and vw.ground_live_at(b.global_position.x, b.global_position.z) and not vw.is_held(a) and not vw.is_held(b)
	_ok(served and _stands(vw, a) and _stands(vw, b) and a.global_position.distance_to(b.global_position) > 690.0 and vw.respawns == 0,
		"W4 two bodies %.0f m apart both keep live ground for seven seconds (camera %.0f m from the far one)" % [a.global_position.distance_to(b.global_position), cam.global_position.distance_to(a.global_position)])

	# W4b: the pool's low-priority lane is full of jobs that do not end (silhouettes, stores): his ground comes all the same. Planted: as it
	# was, his block in that lane too: he hangs there until the lane is free.
	for plant: bool in [false, true]:
		vw.arrive(a, home.call(0))
		vw.arrive(b, home.call(1))
		vw.arrive(c, home.call(2))
		cam.global_position = Vector3(vw.player_spawn.x, 40, vw.player_spawn.z)
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < WAIT_MS and not gone.call():
			await physics_frame
		var gate := Semaphore.new()
		var full: Array[int] = []
		for _i in OS.get_processor_count() + 8:
			full.append(WorkerThreadPool.add_task(func() -> void: gate.wait(), false, "test: a full lane"))
		rg.held_ahead = not plant
		vw.arrive(a, p1)
		t0 = Time.get_ticks_msec()
		while vw.is_held(a) and Time.get_ticks_msec() - t0 < (8000 if plant else 50000):
			await physics_frame
		var took := Time.get_ticks_msec() - t0
		var held := vw.is_held(a)
		for _t in full:
			gate.post()
		for t: int in full:
			WorkerThreadPool.wait_for_task_completion(t)
		rg.held_ahead = true
		if plant:
			_ok(held, "W4b planted: with his block in the full lane he is still held after %d ms" % took)
			await _watch(vw, [a])
		else:
			_ok(not held and rg.collision_live(p1.x, p1.z), "W4b his ground comes past a full lane of scenery jobs (%d ms)" % took)

	# W5: ground that never comes.
	vw.arrive(a, home.call(0))
	vw.arrive(b, home.call(1))
	vw.arrive(c, home.call(2))
	cam.global_position = Vector3(vw.player_spawn.x, 40, vw.player_spawn.z)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and not gone.call():
		await physics_frame
	rg.set_process(false)
	vw.arrival_timeout_s = 1.0
	lines = vw.arrival_log.size()
	vw.arrive(a, p1)
	var w5: Watch = (await _watch(vw, [a]))[0]
	await _frames(60)
	_ok(w5.released and w5.ms >= 900 and w5.ms < 5000 and w5.margin >= -0.02, "W5 with the pager stopped the hold gives up after its time (%d ms), never having dropped" % w5.ms)
	_ok(_stands(vw, a) and not rg.collision_live(p1.x, p1.z) and Vector2(a.global_position.x - p1.x, a.global_position.z - p1.z).length() > 1.0 and vw.arrival_log.size() >= lines + 3,
		"W5 the body is set down on the nearest live ground (%s), not where it was bound, and that is logged" % a.global_position)
	# W5b: ground that comes slowly, a step in 0.4 s, far longer in all than the limit: he waits, and stands where he was bound. Planted: with
	# the count of the work deaf the same ground is taken for stuck, and he is moved.
	var moves: Array = []
	vw.arrival_moved.connect(func(who: Node3D, wanted: Vector3, to: Vector3, why: StringName) -> void: moves.append([who, wanted, to, why]))
	var alone := rg.held_alone
	var budget := rg.frame_budget_us
	for deaf: bool in [true, false]:
		rg.set_process(true)
		vw.arrive(a, home.call(0))
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < WAIT_MS and not gone.call():
			await physics_frame
		moves.clear()
		rg.set_process(false)
		rg.held_alone = false
		rg.frame_budget_us = 0
		rg.count_work = not deaf
		vw.arrival_timeout_s = 6.0
		vw.arrive(a, p1)
		t0 = Time.get_ticks_msec()
		var last := 0
		while vw.is_held(a) and Time.get_ticks_msec() - t0 < WAIT_MS:
			if Time.get_ticks_msec() - last >= 400:
				last = Time.get_ticks_msec()
				rg._process(0.0)
			await physics_frame
		var slow_ms := Time.get_ticks_msec() - t0
		if deaf:
			_ok(moves.size() == 1 and moves[0][3] == &"stuck" and not vw.is_held(a), "W5b planted: with the work unseen, slow ground is taken for stuck and he is moved (%d ms)" % slow_ms)
		else:
			await _frames(30)
			_ok(moves.is_empty() and slow_ms > 6000 and rg.collision_live(p1.x, p1.z) and Vector2(a.global_position.x - p1.x, a.global_position.z - p1.z).length() < 4.0,
				"W5b slow ground is waited for past the limit (%d ms, limit 6000) and he stands where he was bound (%s)" % [slow_ms, a.global_position])
	rg.count_work = true
	rg.held_alone = alone
	rg.frame_budget_us = budget
	rg.set_process(true)
	vw.arrival_timeout_s = 60.0
	# W5c: the build of his very ground breaks off, twice: he does not wait the minute, he is set down close by, on firm ground, and it is told why.
	vw.arrive(a, home.call(0))
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and not gone.call():
		await physics_frame
	moves.clear()
	var his: RegionPager.Block = rg.block_at(p1.x, p1.z)
	rg.fail_rect = his.rect.grow(-1.0)
	vw.arrive(a, p1)
	var w5c: Watch = (await _watch(vw, [a]))[0]
	await _frames(60)
	var off := Vector2(a.global_position.x - p1.x, a.global_position.z - p1.z).length()
	_ok(w5c.released and w5c.margin >= -0.02 and moves.size() == 1 and moves[0][3] == &"failed" and (moves[0][1] as Vector3).distance_to(p1) < 5.0,
		"W5c ground that was given up: he is moved after %d ms, and the world says so (%s)" % [w5c.ms, moves])
	_ok(_stands(vw, a) and off > 1.0 and off <= 175.0, "W5c he stands on firm ground %.0f m from where he was bound" % off)
	rg.fail_rect = Rect2()
	his.failed = 0

	# W6: hamlets are places: the plan's own hamlets (no session: the plan is the roster, so idx is the plan's index).
	var ph: Array = rg.design.plan["hamlets"]
	var idx_ok := vw.hamlet_places.size() == ph.size() and vw.hamlet_index_at(Vector3(10, 9, 10)) == 0 and vw.hamlet_index_at(ValleyWorld.DUNGEON_WORLD_OFFSET) == 0
	var places_ok := true
	var far := 1                             # the plan hamlet farthest from the hub
	for i in ph.size():
		var hp: Vector2 = (ph[i] as Dictionary)["pos"]
		idx_ok = idx_ok and vw.hamlet_index_at(Vector3(hp.x + 3.0, 9.0, hp.y - 2.0)) == i
		var arr := vw.hamlet_arrival(i)           # the hub's arrival is Belorgard's spawn; another hamlet's, its centre
		# cloud F: where a settlement stands, the arrival is on its road just inside the plan pad (SETTLEMENTS.md 3).
		places_ok = places_ok and vw.hamlet_in_country(i) and (arr.is_finite() if i == 0 else Vector2(arr.x - hp.x, arr.z - hp.y).length() < float((ph[i] as Dictionary)["radius_m"]))
		if hp.length() > ((ph[far] as Dictionary)["pos"] as Vector2).length():
			far = i
	_ok(idx_ok, "W6 the hamlet is read off the world position (%d plan hamlets)" % ph.size())
	_ok(places_ok and not vw.hamlet_in_country(ph.size() + 3) and vw.hamlet_arrival(ph.size() + 3) == Vector3.INF,
		"W6 every plan hamlet is a place in the open country to arrive at; an index that is no hamlet of the country is not")
	var fpos: Vector2 = (ph[far] as Dictionary)["pos"]
	var pf := Vector3(fpos.x + 5.0, vw.ground_y_at(fpos.x + 5.0, fpos.y) + 0.3, fpos.y)
	var rec := ValleyEconomySave.make_player_slot(pf, 1.0, vw.hamlet_index_at(pf), false, {}, "country")
	var pl := vw.restore_place(rec, 0)
	_ok(bool(pl["ok"]) and (pl["pos"] as Vector3).distance_to(pf) < 0.002 and int(rec["hamlet_idx"]) == far, "W6 a record made in the country restores at its world position whatever hamlet the scene holds")
	var old1 := ValleyEconomySave.migrate_player_slot({"schema_version": 1, "pos_mm": [12000, 9000, 3000], "yaw_mrad": 0, "hamlet_idx": far, "in_dungeon": false, "loadout": {}})
	var pl1 := vw.restore_place(old1, far)
	var pl2 := vw.restore_place(ValleyEconomySave.migrate_player_slot({"schema_version": 1, "pos_mm": [12000, 9000, 3000], "yaw_mrad": 0, "hamlet_idx": ph.size() + 3, "in_dungeon": false, "loadout": {}}), ph.size() + 3)
	var pl0 := vw.restore_place(ValleyEconomySave.migrate_player_slot({"schema_version": 1, "pos_mm": [12000, 9000, 3000], "yaw_mrad": 0, "hamlet_idx": 0, "in_dungeon": false, "loadout": {}}), 0)
	_ok(bool(pl0["ok"]) and (pl0["pos"] as Vector3).distance_to(Vector3(12, 9, 3)) < 0.002, "W6 an old record from Belorgard restores where it was")
	_ok(bool(pl1["ok"]) and Vector2((pl1["pos"] as Vector3).x - fpos.x, (pl1["pos"] as Vector3).z - fpos.y).length() < float((ph[far] as Dictionary)["radius_m"]) and not bool(pl2["ok"]),
		"W6 an old record from another hamlet's own valley goes to that hamlet's place in the country, or keeps the spawn when it is no hamlet of the country")

	vw.queue_free()
	cam.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ the whole Living Valley

func _boot(tag: String) -> LivingValley:
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = _tmp(tag + "_saves")
	lv.prefs_dir = _tmp(tag + "_prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp(tag + "_quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	return lv


func _held_out(lv: LivingValley) -> Watch:
	var w := Watch.new()
	var t0 := Time.get_ticks_msec()
	var card: Node = lv.get_node_or_null("ArrivalCard")
	while Time.get_ticks_msec() - t0 < WAIT_MS and lv.world.is_held(lv.player_actor):
		var p := lv.player_actor.global_position
		if w.card_ms < 0 and card != null and bool(card.call(&"is_showing")):
			w.card_ms = Time.get_ticks_msec() - t0
		w.frames += 1
		w.margin = minf(w.margin, p.y - lv.world.region.design.sample_height(p.x, p.z))
		await physics_frame
	w.released = not lv.world.is_held(lv.player_actor)
	w.ms = Time.get_ticks_msec() - t0
	return w


func _valley_gates(region_on: bool) -> void:
	var g := "R" if region_on else "O"
	print("--- %s: Living Valley, region %s" % [g, "on" if region_on else "off"])
	OS.set_environment("REALM_REGION", "1" if region_on else "0")
	var lv := await _boot("on" if region_on else "off")
	var vw: ValleyWorld = lv.world
	_ok(vw != null and (vw.region != null) == region_on and not vw.dungeon_built.is_empty(), "%s0 the valley is up, region %s, the barrow built" % [g, "on" if region_on else "off"])
	if vw == null:
		return
	var slot := lv.local_slot
	if region_on:
		# R1: a save made out in the country, loaded again into a world that has none of it yet.
		var p := Vector3(600.0, vw.ground_y_at(600.0, 100.0) + 0.3, 100.0)
		vw.teleport_player(lv.player_actor, p)
		var w0 := await _held_out(lv)
		await _frames(90)
		var stood := lv.player_actor.global_position
		_ok(w0.frames > 0 and w0.released and w0.margin >= -0.02 and absf(stood.y - vw.ground_y_at(stood.x, stood.z)) < 0.6 and vw.respawns == 0,
			"R1 a teleport into the country is held (%d frames, least %.3f m over the design) and set down on live ground (%s)" % [w0.frames, w0.margin, stood])
		var card: Node = lv.get_node_or_null("ArrivalCard")
		_ok(card != null and (w0.ms < 450 or (w0.card_ms >= 380 and w0.card_ms < 700)) and not bool(card.call(&"is_showing")),
			"R1 the loading card came up %d ms into the %d ms hold and is gone once he is set down" % [w0.card_ms, w0.ms])
		var sv := lv.action_quick_save(true)
		var rec: Dictionary = lv.session.player_save.to_dict(slot)
		_ok(bool(sv.get("ok", false)) and String(rec.get("frame", "")) == "country" and int(rec.get("schema_version", 0)) == 2 and ValleyEconomySave.player_pos(rec).distance_to(stood) < 0.002,
			"R1 the save holds the world position, in the country's frame")
		vw.teleport_player(lv.player_actor, Vector3(4.0, vw.ground_y_at(4.0, 4.0) + 0.3, 4.0))
		await _frames(5)
		var ld := lv.action_quick_load(true)
		vw = lv.world
		_ok(bool(ld.get("ok", false)) and vw.region != null and vw.is_held(lv.player_actor) and vw.region.page_field(stood.x, stood.z) == null,
			"R1 the load holds the player at the saved place in a world whose page is not built")
		var w1 := await _held_out(lv)
		await _frames(90)
		var back := lv.player_actor.global_position
		_ok(w1.released and w1.margin >= -0.02 and Vector2(back.x - stood.x, back.z - stood.z).length() < 0.05 and absf(back.y - stood.y) < 0.3 and vw.respawns == 0,
			"R1 and sets him down where he saved (%.3f m off, after %d ms, least %.3f m over the design, no rescue)" % [back.distance_to(stood), w1.ms, w1.margin])
		# R2: a hamlet in the country is a place. The plan's hamlets are the Chronicle settlements nearest the hub, the
		# roster's the lowest ids: only those in both are places (matched by settlement id, never by index).
		var roster_ids: Array = lv.session.valley_map.hamlets.map(func(h: Dictionary) -> int: return int(h["settlement_id"]))
		var plan_ids: Array = (vw.region.design.plan["hamlets"] as Array).map(func(h: Dictionary) -> int: return int(h["settlement_id"]))
		print("     roster settlements %s; plan settlements %s; places (roster idx) %s" % [roster_ids, plan_ids, vw.hamlet_places.map(func(pl: Dictionary) -> int: return int(pl["idx"]))])
		var by_id := true
		for k in roster_ids.size():
			by_id = by_id and vw.hamlet_in_country(k) == plan_ids.has(roster_ids[k])
		_ok(by_id and vw.hamlet_in_country(0), "R2 a roster hamlet is a place in the country exactly when the plan has its settlement (%d of %d here); the rest rebuild the world on travel, as before"
			% [vw.hamlet_places.size(), roster_ids.size()])
		# The travel itself, with a roster hamlet the plan has (what a roster built from plan.inputs.settlement_ids gives;
		# this Chronicle's roster shares only the hub with the plan, so roster hamlet 1 is given plan hamlet 1's settlement).
		var to := 1
		var old_sid := int(lv.session.valley_map.hamlets[to]["settlement_id"])
		lv.session.valley_map.hamlets[to]["settlement_id"] = plan_ids[1]
		vw.hamlet_places = vw._region_hamlet_places({})
		_ok(int(RegionPlaces.by_idx(vw.hamlet_places, to).get("settlement_id", 0)) == int(plan_ids[1]), "R2 that roster hamlet is now a place, under its own settlement id")
		var ow_id := vw.overworld.get_instance_id()
		var actor_id := lv.player_actor.get_instance_id()
		var in_country := vw.hamlet_in_country(to)
		lv._travel_to_hamlet(to)
		var w2 := await _held_out(lv)
		await _frames(60)
		var hp := lv.player_actor.global_position
		_ok(in_country and lv.world == vw and vw.overworld.get_instance_id() == ow_id and lv.player_actor.get_instance_id() == actor_id and lv._hamlet_idx == to,
			"R2 travel to a hamlet in the open country does not rebuild the world")
		_ok(w2.released and vw.hamlet_index_at(hp) == to and hp.distance_to(vw.hamlet_arrival(to)) < 3.0 and absf(hp.y - vw.ground_y_at(hp.x, hp.z)) < 0.6 and vw.respawns == 0,
			"R2 the player arrives there (%s) and the world says that is hamlet %d" % [hp, to])
		rec = lv.session.player_save.to_dict(slot)
		_ok(int(rec.get("hamlet_idx", -1)) == to and String(rec.get("frame", "")) == "country", "R2 a save there names the hamlet read off the position")
		lv._travel_to_hamlet(0)
		await _held_out(lv)
		await _frames(30)
		_ok(lv.world == vw and vw.overworld.get_instance_id() == ow_id and vw.hamlet_index_at(lv.player_actor.global_position) == 0, "R2 and back to Belorgard, the same world still")
		# R5: the hamlet the player is at, and its prices, follow where he stands (no travel).
		var hub_sid := int(lv.session.valley_map.hamlets[0]["settlement_id"])
		var bind := ValleyEconomyBinding.of(lv)
		bind.follow_place({slot: lv.player_actor.global_position})
		_ok(lv.session.active_settlement_id == hub_sid and int(lv.session.slot_locations.get(slot, 0)) == hub_sid, "R5 on Belorgard the player is at the hub")
		vw.teleport_player(lv.player_actor, vw.hamlet_arrival(to) + Vector3(4.0, 0.0, 3.0))
		await _held_out(lv)
		await _frames(30)                    # the binding's own tick (0.25 s) does it, nobody calls it here
		_ok(vw.hamlet_containing(lv.player_actor.global_position) == to and lv.session.active_settlement_id == int(plan_ids[1])
				and int(lv.session.slot_locations.get(slot, 0)) == int(plan_ids[1]) and int(lv.session.price_board().get("settlement_id", 0)) == int(plan_ids[1]),
			"R5 walked onto hamlet %d's pad, the player is at it: active settlement, his slot's place and the price board follow" % to)
		var hpad: Dictionary = RegionPlaces.by_idx(vw.hamlet_places, to)
		var between := (hpad["pos"] as Vector2) * 0.5      # halfway home: on no pad and off Belorgard's page
		if absf(between.x) < 300.0 and absf(between.y) < 300.0:
			between = (hpad["pos"] as Vector2).normalized() * ((hpad["pos"] as Vector2).length() - float(hpad["radius_m"]) - 30.0)
		var bp := Vector3(between.x, vw.ground_y_at(between.x, between.y) + 0.3, between.y)
		var ch := bind.follow_place({slot: bp})
		_ok(vw.hamlet_containing(bp) == -1 and ch.is_empty() and lv.session.active_settlement_id == int(plan_ids[1]), "R5 between hamlets (%s) he is still at the last one" % bp)
		var ch2 := bind.follow_place({slot: Vector3(10.0, 5.0, 10.0), 3: Vector3((hpad["pos"] as Vector2).x, 9.0, (hpad["pos"] as Vector2).y)})
		_ok(int(ch2.get(slot, 0)) == hub_sid and lv.session.active_settlement_id == hub_sid and int(ch2.get(3, 0)) == int(plan_ids[1]) and int(lv.session.slot_locations.get(3, 0)) == int(plan_ids[1]),
			"R5 back on Belorgard he is at the hub again; another slot's place follows its own position and leaves the session's hamlet alone")
		lv.session.slot_locations.erase(3)
		vw.teleport_player(lv.player_actor, vw.hamlet_arrival(0))
		await _frames(10)
		lv.session.valley_map.hamlets[to]["settlement_id"] = old_sid
		vw.hamlet_places = vw._region_hamlet_places({})
	else:
		# O1: teleport is the plain teleport.
		var p := Vector3(20.0, vw.ground_y_at(20.0, 30.0) + 0.3, 30.0)
		lv.player_actor.velocity = Vector3(3, 0, 0)
		vw.teleport_player(lv.player_actor, p)
		_ok(lv.player_actor.global_position == p and lv.player_actor.velocity == Vector3.ZERO and not vw.is_held(lv.player_actor) and vw.held_points().is_empty(), "O1 a teleport sets the body there at once")
		var far := Vector3(300.0, 12.0, 0.0)
		var rr := vw.arrive(lv.player_actor, far)
		_ok(lv.player_actor.global_position == far and not bool(rr["held"]) and not bool(rr["corrected"]), "O1 and does not judge the place (the net does, as before)")
		vw.teleport_player(lv.player_actor, p)
		await _frames(60)
		var stood := lv.player_actor.global_position
		_ok(not vw.hamlet_in_country(1) and vw.hamlet_index_at(stood) == lv._hamlet_idx and vw.hamlet_arrival(1) == Vector3.INF, "O1 no hamlet is a place in this world: travel still rebuilds it")
		# O2: a load puts the player back.
		var sv := lv.action_quick_save(true)
		var rec: Dictionary = lv.session.player_save.to_dict(slot)
		_ok(bool(sv.get("ok", false)) and String(rec.get("frame", "")) == "valley" and int(rec.get("hamlet_idx", -1)) == lv._hamlet_idx and rec.get("in_dungeon") == false,
			"O2 the save names the valley and its hamlet, as before")
		vw.teleport_player(lv.player_actor, Vector3(-30.0, vw.ground_y_at(-30.0, -20.0) + 0.3, -20.0))
		await _frames(5)
		var ld := lv.action_quick_load(true)
		vw = lv.world
		var at := lv.player_actor.global_position
		_ok(bool(ld.get("ok", false)) and at.distance_to(stood) < 0.002 and not vw.is_held(lv.player_actor), "O2 the load puts the player where he saved, at once (%.4f m off)" % at.distance_to(stood))
		await _frames(60)
		_ok(lv.player_actor.global_position.distance_to(stood) < 0.3 and vw.respawns == 0, "O2 and he stands there")
		# O5: with the region off where the player stands changes no hamlet, as before.
		var sid0 := lv.session.active_settlement_id
		var loc0: Variant = lv.session.slot_locations.get(slot)
		var ch := ValleyEconomyBinding.of(lv).follow_place({slot: Vector3(300.0, 12.0, 0.0)})
		vw.teleport_player(lv.player_actor, Vector3(-60.0, vw.ground_y_at(-60.0, 40.0) + 0.3, 40.0))
		await _frames(30)
		_ok(ch.is_empty() and vw.hamlet_containing(lv.player_actor.global_position) == -1 and lv.session.active_settlement_id == sid0 and lv.session.slot_locations.get(slot) == loc0,
			"O5 the hamlet and its prices do not follow the position")
		vw.teleport_player(lv.player_actor, stood)
		await _frames(10)
	# The barrow's door, and a schema 1 record made inside (both modes).
	var surface := lv.player_actor.global_position
	lv.action_toggle_dungeon()
	var ent := vw.dungeon_entrance_world()
	_ok(lv._in_dungeon and lv.player_actor.global_position == ent and ValleyWorld.in_dungeon(ent) and ent.distance_to(ValleyWorld.DUNGEON_WORLD_OFFSET) < 200.0 and not vw.is_held(lv.player_actor),
		"%s3 through the door the player is at the barrow's entrance (%s), in the dungeon" % [g, ent])
	await _frames(90)
	var in_p := lv.player_actor.global_position
	_ok(ValleyWorld.in_dungeon(in_p) and in_p.y > ent.y - 1.0 and vw.out_of_world(in_p) == "" and lv.player_actor.is_on_floor(), "%s3 and stands on its floor (%s)" % [g, in_p])
	_ok(is_finite(vw.query_water_y(vw.dungeon_reliquary_water_world())) or vw.dungeon_water_field == null, "%s3 the barrow's water answers at its new place" % g)
	lv.action_toggle_dungeon()
	await _frames(30)
	var out_p := lv.player_actor.global_position
	_ok(not lv._in_dungeon and not ValleyWorld.in_dungeon(out_p) and out_p.distance_to(vw.barrow_way_up()["pos"]) < 1.0, "%s3 and back out at the barrow's mouth" % g)
	# A record of schema 1, made 2 m inside the entrance when the barrow stood at x = 1400.
	var local := in_p - ValleyWorld.DUNGEON_WORLD_OFFSET
	var oldp := ValleyWorld.DUNGEON_WORLD_OFFSET_V1 + local
	var v1 := {"schema_version": 1, "pos_mm": [roundi(oldp.x * 1000.0), roundi(oldp.y * 1000.0), roundi(oldp.z * 1000.0)], "yaw_mrad": 0, "hamlet_idx": lv._hamlet_idx, "in_dungeon": true, "loadout": {}}
	lv.session.player_save.begin_staged_load()
	var fr0: Dictionary = lv.session.player_save.from_dict(slot, JSON.parse_string(JSON.stringify(v1)))
	var stage: Dictionary = (lv.session.player_save.restored_slots.get(slot, {}) as Dictionary).duplicate(true)
	ValleyEconomyBinding.restore_into_dungeon = false              # the old behaviour, still there for tools
	var ap0 := ValleyEconomyBinding.of(lv).apply_restored()
	ValleyEconomyBinding.restore_into_dungeon = true
	_ok(bool(fr0["ok"]) and (ValleyEconomySave.player_pos(stage) - ValleyWorld.DUNGEON_WORLD_OFFSET).distance_to(local) < 0.003 and bool(vw.restore_place(stage, lv._hamlet_idx)["in_dungeon"])
			and not bool(ap0["position"]) and not lv._in_dungeon and lv.player_actor.global_position.distance_to(out_p) < 0.5,
		"%s4 a schema 1 record made in the barrow is read as the same dungeon-local place; with restore_into_dungeon off the load leaves the player at the hamlet" % g)
	lv.session.player_save.begin_staged_load()
	var fr: Dictionary = lv.session.player_save.from_dict(slot, JSON.parse_string(JSON.stringify(v1)))
	var ap := ValleyEconomyBinding.of(lv).apply_restored()           # the default now: he wakes inside
	var got := lv.player_actor.global_position
	_ok(bool(fr["ok"]) and bool(ap["position"]) and lv._in_dungeon and (got - ValleyWorld.DUNGEON_WORLD_OFFSET).distance_to(local) < 0.003,
		"%s4 by default (restore_into_dungeon) the same record sets him down at that place in the barrow (%.4f m off)" % [g, (got - ValleyWorld.DUNGEON_WORLD_OFFSET).distance_to(local)])
	await _frames(60)
	_ok(ValleyWorld.in_dungeon(lv.player_actor.global_position) and lv.player_actor.global_position.distance_to(got) < 0.5 and lv.player_actor.is_on_floor(), "%s4 and the player stands there" % g)
	lv.action_toggle_dungeon()
	await _frames(10)
	_ok(not lv._in_dungeon and not ValleyWorld.in_dungeon(lv.player_actor.global_position), "%s4 and can leave by the door" % g)
	var _unused := surface
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for _i in 4:
		await process_frame
