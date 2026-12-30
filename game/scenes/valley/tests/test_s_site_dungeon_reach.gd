extends SceneTree
## Cloud S live reach (docs/cloud/s/REACH.md): in the living valley with the region on (seed 1), by player commands
## only (teleport to stand, the mouth's interact key, the interact key on points):
##   SR1 the mouth's key takes the player into a site level
##   SR2 the entry banner names what the room was built as (and what it is used for now) and the dungeon's story
##   SR3 every clue, lore note and shortcut mark of level 0 is in reach of where it stands, prompts, and reading it
##       goes over the CommandBus into the save (clues_read for that player)
##   SR4 a puzzle of level 0 with a force way gives under the interact key alone: first press looks, then each press
##       strikes until it is solved; the save holds it solved for everyone; what it guarded is given
##   SR5 the save round-trips the new sets; a save without them is byte-equal to the old shape
## [NEEDS PC GPU REVIEW] nothing here is a look.
## godot --headless --path game --script res://scenes/valley/tests/test_s_site_dungeon_reach.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 300000

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("s_reach_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	var vw: ValleyWorld = lv.world
	if vw == null or vw.region == null:
		_ok(false, "SR1 the valley is up with the region on")
		_end()
		return
	vw.arrival_timeout_s = 280.0
	# pick the first mouth whose level 0 has clue points and a forceable puzzle, else the first with clue points
	var ents: Array = vw.region.design.entrances
	var e_pick: Dictionary = {}
	var slot := -1
	for e: Dictionary in ents:
		var s := int(e["slot"])
		var spec: Variant = vw.roster_spec(s)
		vw.ensure_dungeon(s, spec)
		var st: Dictionary = vw.site_dungeons.state(s) if vw.site_dungeons != null else {}
		if st.is_empty():
			continue
		var pts := SiteLive.points(st.plan, int(st.level))
		var has_clue := false
		var has_force := false
		for id: String in pts:
			if String(pts[id].kind) in ["clue", "lore", "mark"]:
				has_clue = true
			if String(pts[id].kind) == "puzzle" and (SiteLive.puzzle_of(st.plan, String(pts[id].ref)).get("alts", {}) as Dictionary).has("force"):
				has_force = true
		if has_clue and (slot < 0 or (has_force and not bool(e_pick.get("_force", false)))):
			e_pick = e.duplicate()
			e_pick["_force"] = has_force
			slot = s
	_ok(slot >= 0, "SR0 a mouth whose level 0 has lane S points (slot %d, forceable puzzle %s)" % [slot, e_pick.get("_force", false)])
	if slot < 0:
		_end(lv)
		return
	var sd: ValleySiteDungeons = vw.site_dungeons
	# SR1: in by the mouth's key
	var entry := vw.dungeon_entry(slot).origin
	var m: Vector2 = e_pick["mouth"]
	var to_arch := ((e_pick["pos"] as Vector2) - m).normalized()
	vw.teleport_player(lv.player_actor, Vector3(m.x - to_arch.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to_arch.y * 0.5))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	lv.player_actor.face_yaw = atan2(to_arch.x, to_arch.y)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.action_context_interact()
	await _frames(20)
	var inside := lv.player_actor.global_position
	_ok(lv._in_dungeon and ValleyWorld.dungeon_slot_at(inside) == slot and inside.distance_to(entry) < 2.0, "SR1 the mouth's key takes the player into slot %d" % slot)
	# SR2: the banner
	var st0 := sd.state(slot)
	var entry_room := String((st0.built as Dictionary).get("entry", ""))
	var b := sd.banner(slot, entry_room, lv.local_slot)
	print("     banner: %s | %s | %s" % [b.get("room_label", ""), b.get("purpose_label", ""), b.get("story_line", "")])
	_ok(String(b.get("purpose_label", "")) != "" and String(b.get("story_line", "")).length() > 20, "SR2 the entry banner names the room's purpose and the dungeon's story")
	# (nobody at him from here on: with a foe at his side the key reads no clue, ValleyKeyGate, test_bout_and_guard)
	lv.player_ctrl.lock.providers.clear()
	# SR3: clues by the interact key
	var save := SiteDungeonSave.of(lv.session)
	var sid := String(st0.site_id)
	var pts := SiteLive.points(st0.plan, int(st0.level))
	var ids := pts.keys()
	ids.sort()
	var tried := 0
	var read := 0
	var prompts_ok := 0
	var notes := 0
	var opened := 0
	for id: String in ids:
		var p: Dictionary = pts[id]
		if not (String(p.kind) in ["clue", "lore", "mark"]):
			continue
		tried += 1
		vw.teleport_player(lv.player_actor, sd._stand_world(slot, p.pos as Vector3i))
		await _frames(3)
		var u := sd.nearest_use(slot, lv.player_actor.global_position)
		if String(u.get("id", "")) == "s|" + id and lv.site_dungeon_prompt() != "":
			prompts_ok += 1
		if lv.site_dungeon_interact() and save.has_read(lv.local_slot, sid, String(p.ref)):
			read += 1
			if String(p.kind) != "mark":
				notes += 1
				opened += int(lv.readings.is_open())
			lv.readings.close()
		else:
			print("     not read: %s (nearest %s)" % [id, u.get("id", "")])
	_ok(tried > 0 and read == tried and prompts_ok == tried, "SR3 %d of %d clues, notes and marks prompt and are read into the save (%d prompted)" % [read, tried, prompts_ok])
	_ok(opened == notes, "SR3 each of the %d clues and notes opens a page (%d)" % [notes, opened])
	# SR4: a riddle, worked at its own things (its tablet is only read)
	var pz_id := ""
	for id: String in ids:
		if String(pts[id].kind) == "puzzle" and String(SiteLive.puzzle_of(st0.plan, String(pts[id].ref)).get("model", "")) != "push":
			pz_id = id
			break
	if pz_id != "":
		var p: Dictionary = pts[pz_id]
		var stage := sd.puzzle_stage(slot)
		var presses := 0
		for step: Array in (SitePuzzleHands.way_from(SiteLive.puzzle_of(st0.plan, String(p.ref)), stage.state_of(String(p.ref))) if stage != null else []):
			if save.is_puzzle_solved(sid, String(p.ref)) or not bool(sd.use_point(slot, "h|%s/%s" % [p.ref, step[0]], lv.local_slot).get("ok", false)):
				break
			presses += 1
			await _frames(1)
		var pz := SiteLive.puzzle_of(st0.plan, String(p.ref))
		var op: Dictionary = pz.get("opens", {})
		var given := true
		match String(op.get("kind", "")):
			"key": given = save.has_key(lv.local_slot, sid, String(op.lock))
			"lever": given = save.is_lock_open(sid, String(op.lock))
		_ok(save.is_puzzle_solved(sid, String(p.ref)) and given, "SR4 puzzle %s (%s) is solved by %d turns at its own things; what it guarded (%s) is given" % [p.ref, pz.get("family", ""), presses, op.get("kind", "")])
	else:
		# no force way here: the puzzle panel's calls (use_s_point with the verbs), the solver's own path
		for id: String in ids:
			if String(pts[id].kind) == "puzzle":
				pz_id = id
				break
		if pz_id != "":
			var p: Dictionary = pts[pz_id]
			var pz := SiteLive.puzzle_of(st0.plan, String(p.ref))
			var sol := SitePuzzleSolver.solve(pz)
			var r0 := sd.use_s_point(slot, pz_id, lv.local_slot, "")
			for v: Variant in sol.get("path", []):
				sd.use_s_point(slot, pz_id, lv.local_slot, String(v))
			_ok(String(r0.text) != "" and save.is_puzzle_solved(sid, String(p.ref)), "SR4 puzzle %s (%s) solved by its %d moves through the live API" % [p.ref, pz.get("family", ""), (sol.get("path", []) as Array).size()])
		else:
			print("     no puzzle on this level: SR4 skipped")
	# SR5: save round trip
	var d := save.to_dict(lv.local_slot)
	var sh := save.save_shared_dict()
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(sh)
	twin.from_dict(lv.local_slot, d)
	_ok(twin.state_hash() == save.state_hash() and JSON.stringify(d).contains("clues_read"), "SR5 the save round-trips clues read and puzzles solved")
	var blank := SiteDungeonSave.new()
	blank.visit_level(0, "x", 0)
	_ok(not JSON.stringify(blank.to_dict(0)).contains("clues_read") and not JSON.stringify(blank.save_shared_dict()).contains("puzzles"), "SR5 a save without them keeps the old shape")
	_end(lv)


func _end(lv: LivingValley = null) -> void:
	if lv != null and is_instance_valid(lv):
		root.remove_child(lv)
		lv.free()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
