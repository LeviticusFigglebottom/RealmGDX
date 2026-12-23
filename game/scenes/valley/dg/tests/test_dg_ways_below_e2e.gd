extends SceneTree
## Lane DG ways, underground, in the walked valley with the region on (seed 1): down a mouth by the interact key, and
## every press the interact key's. (The rules, the measures and the load's faults of the cell: test_dg_ways_below.)
##   ME1  down into a generated mine: the gallery he came by falls in behind him
##   ME2  a pick clears the real heap in one press, a spade in two, from both sides; it ends with the dungeons lane's own
##        tag `dug`, by their bus command, and nothing of it is written anywhere else
##   ME3  with nothing in his pack their four pulls still do it, and it says their words
##   ME4  the walk, a man's body and the occupants' ways: shut while the heap lies, through when it is dug
##   ME5  saved, loaded, gone in again by the mouth: it stands open and there is nothing to dig
##   CE1  down into a gaol: with a pick, from its cell, by the key alone, he comes out in another room; saved and loaded it is there
## A mine or gaol the region does not have is planned by the planner for one of its mouths (said so in the log).
## Planted (`-- --plant=<name>`), each must turn it red: `blunt` (a tool is worth one pull) ME2; `forget` (the row is lost
## after the load) ME5, CE1; `rubber` (their last pull writes nothing) ME2, ME3.
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_below_e2e.gd [-- --only=mine|cell]

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const Below := preload("res://scenes/valley/dg/tests/test_dg_ways_below.gd")

var _passed := 0
var _failed := 0
var _plant := ""
var _only := ""
var _dir := ""
var lv: LivingValley = null
var sd: ValleySiteDungeons = null
var _swapped := {}                 # site id -> the plan set at its mouth


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			_plant = a.substr(8)
		elif a.begins_with("--only="):
			_only = a.substr(7)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func ok(gate: String, what: String, cond: bool, detail := "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, what, "  (%s)" % detail if detail != "" else ""])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame


func press_e() -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_E
		ev.physical_keycode = KEY_E
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(3)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	_dir = OS.get_user_data_dir().path_join("dg_below")
	DirAccess.make_dir_recursive_absolute(_dir)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _dir.path_join("saves")
	lv.prefs_dir = _dir.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _dir.path_join("quick.rlmsav")
	root.add_child(lv)
	await frames(6)
	if lv.world == null or lv.world.region == null:
		ok("ME1", "the valley is up with the region on", false)
		quit(1)
		return
	lv.world.arrival_timeout_s = 280.0
	if _only != "cell":
		await _mine()
	sd = lv.world.site_dungeons
	await _leave()
	if _only != "mine":
		await _cell()
	root.remove_child(lv)
	lv.free()
	OS.move_to_trash(_dir)
	print("SUMMARY test_dg_ways_below_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ the way down

## A mouth whose site `fits`, else the last mouth with a plan of the planner's own set at it: {ent, slot, plan}.
func _mouth(kind: String, fits: Callable, own: Dictionary) -> Dictionary:
	var reader: ValleySiteDungeons = lv.world.site_dungeons if lv.world.site_dungeons != null else ValleySiteDungeons.new(lv.world)
	var last := {}
	var kinds: Array[String] = []
	for e: Dictionary in lv.world.region.design.entrances:
		var site := reader.site_for_slot(int(e["slot"]))
		if site.is_empty():
			continue
		kinds.append(String(site.plan.kind))
		if String(site.plan.kind) == kind and bool(fits.call(site.plan)):
			print("     the region's own %s at slot %d (%s)" % [kind, int(e["slot"]), site.plan.size])
			return {ent = e, slot = int(e["slot"]), plan = site.plan}
		if not String(site.plan.kind) in ["mine", "oubliette"]:
			last = {ent = e, slot = int(e["slot"]), sid = String(site.site_id)}
	var rec := own.duplicate()
	var plan: Dictionary = (own.make as Callable).call(String(last.sid))
	rec.erase("make")
	print("     the region has %s; a planned %s is set at slot %d" % [str(kinds), kind, int(last.slot)])
	_swapped[String(last.sid)] = plan
	_swap()
	return {ent = last.ent, slot = last.slot, plan = plan}


func _swap() -> void:
	ValleySiteDungeons.new(lv.world).roster()
	for sid: String in _swapped:
		(lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = _swapped[sid]


## In by the mouth with the key, and down by the stairs' keys to `level`.
func _go_down(at: Dictionary, level: int) -> bool:
	var e: Dictionary = at.ent
	var m: Vector2 = e["mouth"]
	var to := ((e["pos"] as Vector2) - m).normalized()
	lv.world.teleport_player(lv.player_actor, Vector3(m.x - to.x * 0.5, lv.world.ground_y_at(m.x, m.y) + 0.4, m.y - to.y * 0.5))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 280000 and lv.world.is_held(lv.player_actor):
		await physics_frame
	await frames(20)
	lv.player_actor.face_yaw = atan2(to.x, to.y)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_actor.vitals.max_hp = 1.0e6
	lv.player_actor.vitals.hp = 1.0e6
	await frames(4)
	await press_e()
	await _wait_down()
	sd = lv.world.site_dungeons
	var slot := int(at.slot)
	for _i in 6:
		if lv.site_dungeon_slot_here() != slot or int(sd.state(slot).level) == level:
			break
		var lps: Dictionary = sd.state(slot).built.link_points
		for id: String in lps:
			if int(sd.link_target(slot, id).get("level", -1)) > int(sd.state(slot).level):
				_calm(slot)
				await _stand(sd._stand_world(slot, lps[id] as Vector3i))
				await press_e()
				await _wait_down()
				break
	_calm(slot)
	print("     down: %s, slot %d, level %s; prompt \"%s\", he is at %s" % [lv._in_dungeon, lv.site_dungeon_slot_here(), str(sd.state(slot).get("level", "-")) if sd != null else "none", lv.interact_prompt(), lv.player_actor.global_position])
	return lv.site_dungeon_slot_here() == slot and int(sd.state(slot).level) == level


## Up and out by the key at the mouth's inside.
func _leave() -> void:
	var slot := lv.site_dungeon_slot_here()
	if slot < 0:
		return
	if int(sd.state(slot).level) != 0:
		sd.mount(slot, sd.state(slot).root as Node3D, sd.state(slot).rel as Vector3, 0)
	_calm(slot)
	await _stand(sd.entry_world(slot))
	await press_e()
	await frames(20)


func _wait_down() -> void:
	var t0 := Time.get_ticks_msec()
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t0 < 180000:
		await physics_frame
	await frames(12)


## Those who live there are held still: this is about the ground.
func _calm(slot: int) -> void:
	var best: Variant = sd.state(slot).get("bestiary", null) if sd != null else null
	if best is DungeonBestiary and is_instance_valid(best):
		for rec: Dictionary in (best as DungeonBestiary).occupants:
			rec.hold_t = 1.0e9


func _stand(p: Vector3) -> void:
	lv.player_actor.global_position = p + Vector3(0.0, 0.06, 0.0)
	lv.player_actor.velocity = Vector3.ZERO
	await frames(3)


## The world's own frame sets the chunks down that a worker made.
func _settle(slot: int) -> void:
	var t := 0
	while EarthWaysHole.is_remaking(sd, slot) and t < 600:
		t += 1
		await physics_frame


func _pack(tool: String) -> void:
	Below.bare(lv.session, lv.local_slot)
	if tool != "":
		Below.give(lv.session, lv.local_slot, tool)


## Places of `path` (cells) where a man's body does not fit into the collision.
func _stuck(slot: int, path: Array) -> int:
	await frames(2)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [lv.player_actor.get_rid()]
	var n := 0
	for p: Vector3i in path:
		q.transform = Transform3D(Basis.IDENTITY, sd._stand_world(slot, p) + Vector3(0.0, 0.75 + 0.28, 0.0))
		n += 0 if lv.player_actor.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else 1
	return n


func _walks(slot: int, path: Array) -> bool:
	var st := sd.state(slot)
	var closed := SiteDungeonPlay.closed_blockers(SiteDungeonSave.of(lv.session), String(st.site_id), st.built)
	var reach: Dictionary = SiteDungeonWalk.lint(st.built, st.plan, int(st.level), {keep_reach = true, closed = closed, from = [path[0]]}).reach
	return EarthWaysHole.walked({path = path}, (st.built as Dictionary).get("origin", Vector3i.ZERO), reach)


func _through(slot: int, path: Array) -> bool:
	var paths: DungeonPaths = (sd.state(slot).bestiary as DungeonBestiary).paths
	var w := paths.way(Vector3(path[0] as Vector3i), Vector3(path[-1] as Vector3i))
	return not w.is_empty() and w[-1].distance_to(Vector3(path[-1] as Vector3i)) < 14.0 and DungeonPaths.length_of(w) < Vector3(path[0] as Vector3i).distance_to(Vector3(path[-1] as Vector3i)) * 2.0 + 16.0


# ------------------------------------------------------------------ the mine

func _mine_plan(sid: String) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = 7000, kind = "mine", tier = 1, size = "hold"})
	rec["size"] = "hold"
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


func _mine() -> void:
	var at := _mouth("mine", func(p: Dictionary) -> bool: return not SiteMoments.row(p).is_empty() and not ((p.mission as Dictionary).get("moment", {}) as Dictionary).is_empty(), {make = _mine_plan})
	var slot := int(at.slot)
	var plan: Dictionary = at.plan
	var sid := String(plan.site_id)
	var level := int(plan.mission.moment.level)
	var down := await _go_down(at, level)
	var stage: SiteStage = sd.state(slot).get("stage", null) if down else null
	ok("ME1", "down into the %s, to the level of its gallery" % plan.kind, down and stage != null, "%s, level %d, room %s" % [sid, level, plan.mission.moment.room])
	if stage == null:
		return
	var ground := JSON.stringify([EarthWaysSave.state_of(lv.session).save_shared_dict(), EarthWaysSave.state_of(lv.session).to_dict(lv.local_slot)])
	var reach: Dictionary = SiteDungeonWalk.lint(sd.state(slot).built, plan, level, {keep_reach = true}).reach
	var gate := stage._way_at(0)
	var best := Vector3.INF
	var err := INF
	for c: Vector3i in reach:
		var w := sd._stand_world(slot, c)
		var e := absf(w.distance_to(gate) - 3.4)
		if e < err and sd.room_at(slot, w + Vector3(0.0, 0.1, 0.0)) == String(stage.m.room) and absf(w.y - gate.y) < 1.0:
			err = e
			best = w
	await _stand(best)
	for _i in 60 * 20:
		await physics_frame
		if stage.phase == "done":
			break
	var heap := EarthWaysHeap.heap_of(sd.state(slot).built, sd.state(slot).cleared)
	ok("ME1", "the way he came by has fallen in behind him", stage.phase == "done" and not heap.is_empty(), "way %d, %d stones' cells" % [stage.way, (heap.get("cells", []) as Array).size()])
	if heap.is_empty():
		return
	if _plant == "blunt":
		(EarthWays.cfg("cave").pulls as Dictionary).merge({"pick": 1, "spade": 1}, true)
	var begun := "begun:%d" % stage.way
	var first := true
	for row: Array in [["pick", -1.0, 1], ["pick", 1.0, 1], ["spade", -1.0, 2], ["spade", 1.0, 2], ["", 1.0, 4]]:
		if not first:                    # setup: it lies there again, as after a load
			SiteDungeonSave.of(lv.session).shared[sid]["moment"] = [begun]
			var root3: Node3D = sd.state(slot).root
			var rel: Vector3 = sd.state(slot).rel
			sd.unmount(slot)
			sd.mount(slot, root3, rel, level)
			_calm(slot)
			stage = sd.state(slot).stage
		first = false
		var way: Dictionary = (stage.m.ways as Array)[stage.way]
		var out: Vector3i = way.out
		var foot := Vector3i(((way.lo as Vector3i) + (way.hi as Vector3i)) / 2)
		foot.y = (way.lo as Vector3i).y
		var o: Vector3i = (sd.state(slot).built as Dictionary).origin
		var path: Array = []
		for k in range(-20, 21, 4):
			path.append(foot + o + out * k)
		_pack(String(row[0]))
		var u := {}
		for step in 9:
			await _stand(stage._way_at(stage.way) + Vector3(out) * (1.5 - 0.1 * step) * float(row[1]))
			u = sd.nearest_use(slot, lv.player_actor.global_position)
			if String(u.get("id", "")) == "m|dig":
				break
		var said := lv.interact_prompt()
		var before := [await _stuck(slot, path) > 0, not _walks(slot, path), not _through(slot, path)]
		var n := 0
		if _plant == "rubber":
			stage.site_id = "nowhere"
		while n < 6 and String(sd.nearest_use(slot, lv.player_actor.global_position).get("id", "")) == "m|dig":
			n += 1
			await press_e()
		await _settle(slot)
		var tags := SiteDungeonSave.of(lv.session).moment_tags(sid)
		var tool := String(row[0])
		var gate_id := "ME2" if tool != "" else "ME3"
		var words := EarthWays.word("cave_prompt_" + tool) if tool != "" else String((stage.row.dig as Dictionary).prompt)
		ok(gate_id, "%s, from %s: %d %s" % [tool if tool != "" else "bare hands", "within" if float(row[1]) < 0.0 else "without", int(row[2]), "press" if int(row[2]) == 1 else "presses"],
			n == int(row[2]) and tags == [begun, "dug"] and said.contains(words), "%d, %s, \"%s\", at %.1f m" % [n, str(tags), said, lv.player_actor.global_position.distance_to(stage._way_at(stage.way))])
		ok("ME4", "a body, the walk and those who live there: shut before, through after", not before.has(false) and await _stuck(slot, path) == 0 and _walks(slot, path) and _through(slot, path), "shut before %s; after: %d places shut, walk %s, theirs %s" % [str(before), await _stuck(slot, path), _walks(slot, path), _through(slot, path)])
	ok("ME2", "nothing is written of it but their tag", JSON.stringify([EarthWaysSave.state_of(lv.session).save_shared_dict(), EarthWaysSave.state_of(lv.session).to_dict(lv.local_slot)]) == ground)

	# ---- saved below, loaded, and in again by the mouth
	var again := await _save_load_in(at, level)
	if not again:
		ok("ME5", "saved, loaded and down again", false)
		return
	stage = sd.state(slot).stage
	var way2: Dictionary = (stage.m.ways as Array)[stage.way]
	var foot2 := Vector3i(((way2.lo as Vector3i) + (way2.hi as Vector3i)) / 2)
	foot2.y = (way2.lo as Vector3i).y
	var path2: Array = []
	for k2 in range(-20, 21, 4):
		path2.append(foot2 + ((sd.state(slot).built as Dictionary).origin as Vector3i) + (way2.out as Vector3i) * k2)
	ok("ME5", "saved, loaded, gone in again: it stands open to all three and there is nothing to dig", await _stuck(slot, path2) == 0 and _walks(slot, path2) and _through(slot, path2) and stage.points().is_empty(), "%s" % str(SiteDungeonSave.of(lv.session).moment_tags(sid)))


func _save_load_in(at: Dictionary, level: int) -> bool:
	var sv: Dictionary = lv.action_quick_save(true)
	SiteDungeonSave.of(lv.session).shared.erase(String(at.plan.site_id))       # (what is there afterwards is the file's)
	var ld: Dictionary = lv.action_quick_load(true)
	print("     saved %s, loaded %s" % [sv.get("ok"), ld.get("ok")])
	await frames(60)
	await _wait_down()
	if _plant == "forget":
		SiteDungeonSave.of(lv.session).shared.erase(String(at.plan.site_id))
	sd = lv.world.site_dungeons
	print("     after the load: below %s, slot %d, level %s" % [lv._in_dungeon, lv.site_dungeon_slot_here(), str(sd.state(int(at.slot)).get("level", "-")) if sd != null else "none"])
	await _leave()
	_swap()
	if sd != null:
		sd.clear()
	return bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and await _go_down(at, level)


# ------------------------------------------------------------------ the gaol

func _gaol_plan(sid: String) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = 7393, kind = "oubliette", tier = 5, size = "deep_delve"})
	rec["size"] = "deep_delve"
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


func _cell() -> void:
	var at := _mouth("oubliette", func(p: Dictionary) -> bool: return not EarthWaysHole.rooms_of(p, 0).is_empty(), {make = _gaol_plan})
	var slot := int(at.slot)
	var plan: Dictionary = at.plan
	var down := await _go_down(at, 0)
	var b := {}
	if down:
		for bk: Dictionary in (sd.state(slot).built as Dictionary).blockers:
			if String(bk.id).begins_with(EarthWaysHole.ID) and bool(EarthWaysHole._judge(sd, slot, bk).ok) and b.is_empty():
				b = bk
	ok("CE1", "down into the gaol, and a cell with a soft place in its wall", not b.is_empty(), "%s" % plan.kind)
	if b.is_empty():
		return
	_pack("")
	await _stand(sd._stand_world(slot, b.at as Vector3i))
	var said := lv.interact_prompt()
	await press_e()
	ok("CE1", "with nothing in his hands it says what it would take", said.contains(EarthWays.word("hole_prompt_look")) and SiteDungeonSave.of(lv.session).moment_tags(String(plan.site_id)).is_empty(), said)
	_pack("pick")
	var before := await _stuck(slot, b.path)
	var n := 0
	while n < 20 and not (sd.state(slot).cleared as Dictionary).has(String(b.id)):
		n += 1
		await press_e()
	await _settle(slot)
	ok("CE1", "the pick goes through, by the key alone", n == EarthWaysHole.presses(b, "pick") and before > 0 and await _stuck(slot, b.path) == 0, "%d presses, %s to %s; worst frame: shapes %s, meshes %s" % [n, b.room, b.to, sd.step_ms.get("hole shape"), sd.step_ms.get("hole mesh")])
	# he goes through it on his own feet
	var from := sd.room_at(slot, lv.player_actor.global_position)
	var got := false
	for p: Vector3i in b.path:
		var w := sd._stand_world(slot, p)
		for _i in 30:
			var to := w - lv.player_actor.global_position
			to.y = 0.0
			if to.length() < 0.12:
				break
			lv.player_actor.move_and_collide(to.limit_length(0.06))
			if _i % 10 == 9:
				await physics_frame
		got = lv.player_actor.global_position.distance_to(w) < 0.6
	ok("CE1", "and he comes out on the other side on his own feet", got, "%s, then %s" % [from, sd.room_at(slot, lv.player_actor.global_position)])
	var path: Array = b.path
	var again := await _save_load_in(at, 0)
	ok("CE1", "saved, loaded, gone in again: the hole is there, for all three", again and await _stuck(slot, path) == 0 and _walks(slot, path) and _through(slot, path), "%s" % str(SiteDungeonSave.of(lv.session).moment_tags(String(plan.site_id))))
