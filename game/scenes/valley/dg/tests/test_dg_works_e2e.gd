extends SceneTree
## Lane DG build, end to end (docs/cloud/dg/BUILD.md): from the title's New Journey, with the player's own keys (real
## key, mouse and pad events through Input.parse_input_event): the build key without a tool, the smith's mallet and saw,
## the choice card, a house of 4 x 4 m set piece by piece with the ghost under the look, what the land refuses, the door
## opened and walked through, the bed by day and by night, the fire, a piece taken down, and all of it after save, title
## and Continue. Every check is asked again with a fault planted (ValleyWorks.planted, or the thing itself undone) and
## must then fail.
## By code, not reached by play: the coin and what the market has not in stock; where the player stands (as a walk would
## end); which way he looks (the look axes are driven by writing cam_yaw / cam_pitch).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_works_e2e.gd

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _temp_root := ""
var _launcher: Node = null
var lv: LivingValley = null
var w: ValleyWorks = null
var slot := 0
var built: Array = []
var removed: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		_passed += 1
		print("  [PASS] %s :: %s; fault caught%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s (holds %s, with the fault %s)%s" % [gate, label, good, bad, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


static func _rm_tree(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for s in d.get_directories():
		_rm_tree(path.path_join(s))
	DirAccess.remove_absolute(path)


func _lv() -> LivingValley:
	var a: Variant = _launcher.get("active_world") if _launcher != null else null
	return a as LivingValley if (a is LivingValley and is_instance_valid(a) and (a as Node).is_inside_tree()) else null


func _wait_valley(timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		var v := _lv()
		if v != null and String(_launcher.get("active_scene_id")) == "valley" and bool(v.get("_ready_done")):
			return true
		await process_frame
	return false


func _wait_title(timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		var m: Variant = _launcher.get("menu_node")
		if _lv() == null and String(_launcher.get("active_scene_id")) == "menu" and m is Node and String((m as Node).get("current_screen")) == "title":
			return true
		await process_frame
	return false


# ------------------------------------------------------------------ the hands: real events

func _key(code: Key, frames := 2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(frames)


func _click() -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = Vector2(400, 300)
		Input.parse_input_event(ev)
		await _frames(2)


func _pad(button: JoyButton, down: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = down
	ev.pressure = 1.0 if down else 0.0
	Input.parse_input_event(ev)
	await _frames(2)


## Holds a key for `n` frames.
func _hold(code: Key, n: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(n)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	Input.parse_input_event(up)
	await _frames(3)


func _stand(p: Vector3) -> void:
	var a := lv.player_actor
	a.global_position = Vector3(p.x, lv.world.ground_y_at(p.x, p.z) + 0.05, p.z)
	a.velocity = Vector3.ZERO
	await _frames(4)


## Looks at a place on the ground (first person: the lens is at his eyes).
func _look(at: Vector3) -> void:
	var c := lv.player_ctrl
	var from := lv.player_actor.global_position + Vector3(0.0, 1.4, 0.0)
	for _k in 3:
		var d := at - from
		c.cam_yaw = atan2(-d.x, -d.z)
		c.cam_pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.45, 1.45)
		await _frames(6)
		from = c.aim_ray()["origin"]
	await _frames(8)


func _count(kind := "") -> int:
	var n := 0
	for r: Dictionary in w.works(slot):
		n += 1 if kind == "" or String(r["kind"]) == kind else 0
	return n


func _goods() -> int:
	return w.goods_of(slot, "timber") + w.goods_of(slot, "stone")


## Picks a piece on the build card, as its button does.
func _pick_up(piece: String) -> void:
	if w.active():
		await _key(KEY_BRACKETRIGHT)
	await _key(KEY_BRACKETRIGHT)
	w._card.choice_selected.emit("piece:" + piece)
	await _frames(3)


## Turns with the turn key until the ghost faces `rot`.
func _turn(rot: int) -> void:
	for _k in 4:
		if int(w.mode["rot"]) == rot:
			return
		await _key(KEY_R)


var _last := {}

## Sets `piece` looking at `at` turned `rot`, with the click or the interact key. True when it stands.
func _put(piece: String, at: Vector3, rot: int, by_click := true) -> bool:
	if not w.active() or String(w.mode["piece"]) != piece:
		await _pick_up(piece)
	await _turn(rot)
	await _look(at)
	var n := _count()
	_last = w.ghost.duplicate(true)
	if by_click:
		await _click()
	else:
		await _key(KEY_E)
	if _count() != n + 1:
		printerr("    not set: %s at %s rot %d: ghost %s toast '%s'" % [piece, at, rot, str(_last), w.last_toast])
	return _count() == n + 1


func _run() -> void:
	print("LANE DG BUILD -- E2E (New Journey, real keys)")
	_temp_root = ProjectSettings.globalize_path("user://dg_works_e2e_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_temp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_temp_root.path_join("prefs"))
	await _frames(2)
	var base_orphans := _orphans()
	_launcher = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	for kv: Array in [["parse_cli_on_ready", false], ["auto_quit_on_exit", false], ["enable_menu_backdrop", false], ["saves_root", _temp_root.path_join("saves")],
			["prefs_dir", _temp_root.path_join("prefs")], ["slot", 0]]:
		_launcher.set(kv[0], kv[1])
	root.add_child(_launcher)
	await _frames(6)
	var nj: Dictionary = (_launcher.get("menu_node") as Node).call(&"launch_new_world")
	var there := await _wait_valley(400.0)
	if not there:
		_ok("START", "New Journey reaches the valley", false, false, str(nj))
	else:
		await _play()
	ValleyWorks.planted = &""
	if _lv() != null:
		_lv().request_return_to_menu()
		await _wait_title(120.0)
	_launcher.queue_free()
	_launcher = null
	lv = null
	w = null
	await _frames(10)
	_rm_tree(_temp_root)
	var leaked := _orphans() - base_orphans
	var stray := Node.new()
	var with_stray := _orphans() - base_orphans
	stray.free()
	_ok("ORPHANS", "the whole of it leaves no orphan nodes", leaked == 0, with_stray == 0, "orphans=%d" % leaked)
	print("DG_WORKS_E2E_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


func _bind() -> void:
	lv = _lv()
	slot = lv.local_slot
	w = ValleyWorks.of(lv)
	lv.player_ctrl.set_view(&"fp")


func _play() -> void:
	_bind()
	w.work_built.connect(func(_s: int, r: Dictionary) -> void: built.append(int(r["id"])))
	w.work_removed.connect(func(_s: int, r: Dictionary) -> void: removed.append(int(r["id"])))
	await _tool()
	var o := _find_ground()
	if not o.is_finite():
		_ok("GROUND", "there is ground to build on near the town", false, false)
		return
	print("  building at %s, %.0f m from the crossroads" % [o, Vector2(o.x, o.z).length()])
	await _refusals(o)
	await _raise(o)
	await _use(o)
	await _undo(o)
	await _earth()
	await _save(o)


# ------------------------------------------------------------------ the tool and the card

func _tool() -> void:
	await _key(KEY_BRACKETRIGHT)
	var refused := not w.card_open() and w.last_toast == ValleyWorks.word("no_tool")
	ValleyWorks.planted = &"no_tool"
	await _key(KEY_BRACKETRIGHT)
	var opened := w.card_open()
	ValleyWorks.planted = &""
	if opened:
		w._card.dismiss()
		await _frames(2)
	_ok("TOOL", "without a mallet and a saw the build key says who sells them", refused, not opened, w.last_toast)
	var s := lv.session.surfaces
	s.credit_coin(slot, 1500)
	w._reconcile(slot)
	var cs := ValleyCraftStations.of(lv)
	var forge: Vector3 = ValleyCraftStations.anchor_of(lv, "forge")
	await _stand(forge)
	var c0 := s.coin_of(slot)
	await _key(KEY_E)
	if not cs.is_open() or cs.open_station != "forge":
		await _stand(forge + Vector3(-0.6, 0.0, 0.0))
		await _key(KEY_E)
	var row := {}
	for r: Dictionary in cs.choices("forge") if cs.is_open() else []:
		if String(r["id"]) == "works_tool":
			row = r
	cs.card.choice_selected.emit("works_tool")
	await _frames(2)
	var again := false
	for r2: Dictionary in cs.choices("forge"):
		again = again or String(r2["id"]) == "works_tool"
	_ok("TOOL", "the smith sells them over the forge's card, once, for coin; they are in the pack", not row.is_empty() and w.has_tool(slot)
		and s.coin_of(slot) == c0 - ValleyWorks.tool_price(), again, "purse %d -> %d" % [c0, s.coin_of(slot)])
	cs.close()
	await _frames(2)
	# the market's timber and stone, and by code what it has not
	for g: Array in [["timber", 40], ["stone", 8]]:
		s.submit(slot, &"buy", {source = &"market", good = StringName(String(g[0])), qty = mini(int(g[1]), int(s.market.stock.get(StringName(String(g[0])), 0)))})
		s.flush()
		w._reconcile(slot)
		var got := w.goods_of(slot, String(g[0]))
		print("  %d %s from the market, %d by code" % [got, g[0], maxi(0, int(g[1]) - got)])
		if got < int(g[1]):
			s.credit_goods(slot, StringName(String(g[0])), int(g[1]) - got)
	w._reconcile(slot)
	# the pad's way: LB held, the right stick pressed
	await _pad(JOY_BUTTON_LEFT_SHOULDER, true)
	await _pad(JOY_BUTTON_RIGHT_STICK, true)
	await _pad(JOY_BUTTON_RIGHT_STICK, false)
	await _pad(JOY_BUTTON_LEFT_SHOULDER, false)
	var by_pad := w.card_open()
	if by_pad:
		w._card.dismiss()
		await _frames(2)
	await _pad(JOY_BUTTON_RIGHT_STICK, true)
	await _pad(JOY_BUTTON_RIGHT_STICK, false)
	_ok("PAD", "LB and the right stick open the choice, the stick alone does not", by_pad, w.card_open())
	await _key(KEY_BRACKETRIGHT)
	var ids: Array = w.build_choices(slot).map(func(r: Dictionary) -> String: return String(r["id"]))
	var all := w.card_open()
	for k: String in ["wall", "door", "roof", "hearth", "fence", "bed"]:
		all = all and ids.has("piece:" + k)
	w._card.choice_selected.emit("leave")
	await _frames(2)
	_ok("CARD", "the card offers wall, door, roof, hearth, fence and bed", all, w.active() or w.card_open(), str(ids))


## A place by the town for a 4 x 4 m house and a fence beside it: level ground nobody holds, asked of the works' own
## rules; the south-west node, on whole quarter metres.
func _find_ground() -> Vector3:
	for ring in range(20, 110, 3):
		for k in 24:
			var a := TAU * float(k) / 24.0
			var p := Vector2(roundf(cos(a) * ring * 4.0) * 0.25, roundf(sin(a) * ring * 4.0) * 0.25)
			w._keep_at = Vector2(INF, INF)
			w._gather_keep(p + Vector2(2, 2))
			var y := lv.world.terrain_y_at(p.x + 2.0, p.y + 2.0)
			var ok := true
			for i in range(-5, 18):
				for j in range(-5, 22):
					var q := p + Vector2(i, j) * 0.25 * 1.0 + Vector2(0.125, 0.125)
					if absf(lv.world.terrain_y_at(q.x, q.y) - y) > 0.01 or (i % 3 == 0 and j % 3 == 0 and w.land_why(slot, q) != ""):
						ok = false
						break
				if not ok:
					break
			if ok:
				var probe := PhysicsShapeQueryParameters3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(5.5, 3.0, 6.5)
				probe.shape = box
				probe.transform.origin = Vector3(p.x + 2.0, y + 2.0, p.y + 2.5)
				if lv.world.get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty():
					return Vector3(p.x, y, p.y)
	return Vector3.INF


# ------------------------------------------------------------------ what is refused

func _refuse(label: String, at: Vector3, why: String, fault: StringName, piece := "wall") -> void:
	await _stand(at + Vector3(0.0, 0.0, 3.0))
	w._keep_at = Vector2(INF, INF)
	var rec := w.record_for(slot, piece, 0, at)
	var v := w.may_set(slot, rec)
	ValleyWorks.planted = fault
	var v2 := w.may_set(slot, rec)
	ValleyWorks.planted = &""
	_ok("REFUSED", label, not bool(v["ok"]) and String(v["why"]) == why and String(v["line"]) != "why_" + why, String(v2["why"]) == why, "'%s'" % String(v["line"]))


func _refusals(o: Vector3) -> void:
	var wd := lv.world
	var road := Vector3.ZERO
	for z in range(40, 120):
		for x in range(-60, 60, 2):
			if road == Vector3.ZERO and wd.road_edge_at(float(x), float(z)) < -1.0:
				road = Vector3(float(x), 0.0, float(z))
	await _refuse("not on a road", road, "road", &"any_land")
	await _refuse("not in the water", ValleyLandscapeBuilder.MILLPOND_CENTER.x * Vector3.RIGHT + ValleyLandscapeBuilder.MILLPOND_CENTER.y * Vector3.BACK, "water", &"any_land")
	var bar: Vector3 = wd.landscape.landmarks["sunken_barrow"]
	await _refuse("not over the dead", bar + Vector3(4.0, 0.0, 0.0), "grave", &"any_land")
	var yard := Vector3(-27.0 + 3.6, 0.0, 11.5)
	await _refuse("not in a townsman's yard", yard, "lot", &"any_land")
	var hs := ValleyHomestead.of(lv)
	await _refuse("not on ground that is for sale", hs.sites[hs.site_of(slot)]["pos"], "sale", &"any_land")
	# over a person: somebody of the town set down on the house's ground
	var ag: ValleyResidents.Agent = (lv.ai_director as AiDirector).residents.agents[0]
	var was := [ag.pos, ag.phase]
	var at := o + Vector3(1.0, 0.0, 0.0)
	await _stand(at + Vector3(0.0, 0.0, 3.0))
	ag.pos = at
	ag.phase = ValleyResidents.PH_AT
	var rec := w.record_for(slot, "wall", 0, at)
	var v := w.may_set(slot, rec)
	ValleyWorks.planted = &"no_people"
	var v2 := w.may_set(slot, rec)
	ValleyWorks.planted = &""
	ag.pos = was[0]
	ag.phase = was[1]
	_ok("REFUSED", "not over a person", String(v["why"]) == "person", String(v2["why"]) == "person", "'%s'" % String(v["line"]))
	# another player's ground
	var theirs := w.record_for(1, "wall", 0, at + Vector3(0.0, 0.0, 0.5))
	(w._st(1)["pieces"] as Array).append(theirs)
	var v3 := w.may_set(slot, rec)
	(w._st(1)["pieces"] as Array).clear()
	w.state.erase(1)
	_ok("REFUSED", "not against what another has built", String(v3["why"]) == "other", String(w.may_set(slot, rec)["why"]) == "other", "'%s'" % String(v3["line"]))
	# something solid
	var crate := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	crate.add_child(cs)
	lv.add_child(crate)
	crate.global_position = at + Vector3(0.0, 0.7, 0.0)
	await _frames(3)
	var v4 := w.may_set(slot, rec)
	crate.free()
	await _frames(3)
	_ok("REFUSED", "not through what stands there", String(v4["why"]) == "stands", String(w.may_set(slot, rec)["why"]) == "stands", "'%s'" % String(v4["line"]))
	var roof := w.record_for(slot, "roof", 0, at)
	var v5 := w.may_set(slot, roof)
	ValleyWorks.planted = &"no_lean"
	var v6 := w.may_set(slot, roof)
	ValleyWorks.planted = &""
	_ok("REFUSED", "no roof upon the air", String(v5["why"]) == "lean", String(v6["why"]) == "lean", "'%s'" % String(v5["line"]))
	# with empty hands
	var t := w.goods_of(slot, "timber")
	w._credit(slot, {"timber": t}, -1)
	var v7 := w.may_set(slot, rec)
	w._credit(slot, {"timber": t}, 1)
	_ok("REFUSED", "no wall without its timber", String(v7["why"]) == "goods", String(w.may_set(slot, rec)["why"]) == "goods", "'%s'" % String(v7["line"]))
	# and seen so: the ghost on the road is refused under the look, in words, and the click sets nothing
	await _stand(Vector3(0.0, 0.0, 3.0))
	await _pick_up("wall")
	await _look(Vector3(0.0, wd.ground_y_at(0.0, 0.0), 0.0))
	var red := not w.ghost.is_empty() and not bool(w.ghost["ok"]) and w.mode_words().begins_with("Not here: ") and lv.hud.prompt_text() == w.mode_words()
	var said := lv.hud.prompt_text()
	var n := _count()
	await _click()
	ValleyWorks.planted = &"any_land"
	await _frames(40)
	var green := bool(w.ghost["ok"])
	ValleyWorks.planted = &""
	_ok("GHOST", "on the square the ghost is refused in words and a click sets nothing", red and _count() == n, not green, said)


	# over his shoulder as well: the lens stands behind him, the piece before him
	lv.player_ctrl.set_view(&"tp")
	lv.player_ctrl.cam_yaw = 0.0
	lv.player_ctrl.cam_pitch = -0.35
	await _frames(40)
	var feet := lv.player_actor.global_position
	var lens: Vector3 = lv.player_ctrl.aim_ray()["origin"]
	var seen: Vector3 = w.ghost["at"]
	lv.player_ctrl.set_view(&"fp")
	_ok("GHOST", "in third person the piece lies before him, not before the lens", seen.z < feet.z - 0.5 and seen.distance_to(feet) < 8.5, lens.z < feet.z - 0.5,
		"%.1f m before him, the lens %.1f m behind" % [feet.z - seen.z, lens.z - feet.z])


# ------------------------------------------------------------------ the house

func _raise(o: Vector3) -> void:
	w.visuals = true                       # headless draws nothing by itself: the looks are asked for here, and timed
	var mid := o + Vector3(2.0, 0.0, 2.0)
	await _stand(mid + Vector3(0.0, 0.0, 0.0))
	var g0 := _goods()
	var walls := [["wall", Vector3(1.0, 0, 0.02), 2], ["wall_window", Vector3(3.0, 0, 0.02), 2], ["wall", Vector3(0.02, 0, 1.0), 3], ["wall_stone", Vector3(0.02, 0, 3.0), 3],
		["wall", Vector3(3.98, 0, 1.0), 1], ["wall", Vector3(3.98, 0, 3.0), 1], ["door", Vector3(1.0, 0, 3.98), 0], ["wall", Vector3(3.0, 0, 3.98), 0]]
	var ok := true
	var spent := 0
	var i := 0
	var worst := 0
	for p: Array in walls:
		ok = await _put(String(p[0]), o + (p[1] as Vector3), int(p[2]), i % 2 == 0) and ok
		for g: Variant in (ValleyWorks.piece_def(String(p[0]))["cost"] as Dictionary).values():
			spent += int(g)
		i += 1
		if i == 1:
			_ok("GHOST", "the first bay stands where the ghost stood, turned with the turn key", ok and int(w.here(slot)[0]["x"]) == int((_last["rec"] as Dictionary)["x"])
				and int(w.here(slot)[0]["rot"]) == 2, int(w.here(slot)[0]["rot"]) == 0, "%s" % str(w.works(slot)))
	var recs := w.here(slot)
	var ph := WorksRules.phase_of(recs[0])
	var one := WorksRules.clusters(recs).size() == 1
	_ok("SET", "eight bays set by click and by key lock into one frame, paid from the pack", ok and one and _count() == 8 and _goods() == g0 - spent and built.size() == 8,
		_goods() == g0, "%d goods for %d pieces, phase %s" % [spent, _count(), ph])
	_ok("HOUSE", "walls and a door without a roof are not yet a house", w.buildings(slot).is_empty(), not WorksRules.buildings(recs, false).size() == 1)
	# the roof, from inside: each square looked at from the floor
	var c := _corner(w.here(slot))
	var roofs := true
	for q: Vector3 in [Vector3(1, 0, 1), Vector3(3, 0, 1), Vector3(1, 0, 3), Vector3(3, 0, 3)]:
		roofs = await _put("roof", c + q, 0) and roofs
	var b := w.buildings(slot)
	var house: Dictionary = b[0] if b.size() == 1 else {}
	var rec: Dictionary = w.here(slot)[-1]
	w._all(slot).erase(rec)
	var without := w.buildings(slot).size() == 1
	w._all(slot).append(rec)
	_ok("HOUSE", "with four spans of roof it is a house, by its shape", roofs and not house.is_empty() and house["half"] == Vector2(2, 2) and bool(house["door"]) and not bool(house["hearth"])
		and (house["centre"] as Vector3).distance_to(c + Vector3(2, 0, 2)) < 0.3, without, "%s; '%s'" % [str(house.get("centre")), w.last_toast])
	await _stand(c + Vector3(1.0, 0.0, 3.0))
	var hearth := await _put("hearth", c + Vector3(3.0, 0.0, 1.0), 0)
	await _stand(c + Vector3(3.0, 0.0, 3.0))
	var bed := await _put("bed", c + Vector3(1.0, 0.0, 1.0), 0)
	var twice := _count()
	await _click()
	_ok("SET", "a hearth and a bed go in, one to a square", hearth and bed and _count() == twice and bool((w.buildings(slot)[0] as Dictionary)["hearth"]), _count("bed") == 0, w.last_toast)
	await _key(KEY_BRACKETRIGHT)
	_ok("MODE", "the build key puts the tools away, and the hands are the player's again", not w.active() and w.mode_words() == "" and lv.player_ctrl.muted_actions.is_empty(),
		w.ghost.has("rec"))
	# drawn by workers while the game runs: no frame waits for it
	for s_v: Variant in w._views.keys():
		w._free_node((w._views[s_v] as Dictionary)["node"])
	w._views.clear()
	var t0 := AiDirector.thread_busy_usec()
	w._stand(slot)
	var ask := AiDirector.thread_busy_usec() - t0
	var end := Time.get_ticks_msec() + 20000
	while w.drawing() and Time.get_ticks_msec() < end:
		var t1 := AiDirector.thread_busy_usec()
		w._poll()
		worst = maxi(worst, AiDirector.thread_busy_usec() - t1)
		await process_frame
	var looks := 0
	var surfaces := 0
	for n in w.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not n.is_queued_for_deletion():
			looks += 1
			surfaces += (n as MeshInstance3D).mesh.get_surface_count()
	var look_rec := w.record_for(slot, "roof", 0, _corner(w.here(slot)) + Vector3(9.0, 0.0, 9.0))
	var each := AiDirector.thread_busy_usec()
	for _q in 20:
		w._keep_at = Vector2(INF, INF)
		w.may_set(slot, look_rec)
	each = (AiDirector.thread_busy_usec() - each) / 20
	var straight := AiDirector.thread_busy_usec()
	var list: Array[Dictionary] = w.here(slot)
	WorksCraft.draw(list, w._culture(), w._biome())
	straight = AiDirector.thread_busy_usec() - straight
	_ok("LOOK", "the house is drawn on workers: the main thread is held under 4 ms by the asking and by the taking", looks == 1 and surfaces > 0 and ask < 4000 and worst < 4000, straight < 4000,
		"asking %d us, taking %d us, the drawing itself %d us; one look at the land %d us" % [ask, worst, straight, each])


## The house's north-west node on the ground.
func _corner(recs: Array[Dictionary]) -> Vector3:
	var lo := Vector2(INF, INF)
	for r: Dictionary in recs:
		if WorksRules.is_frame(String(r["kind"])):
			var m := WorksRules.rect_m(r)
			lo = Vector2(minf(lo.x, m.position.x), minf(lo.y, m.position.y))
	return Vector3(lo.x + 0.125, float(int(recs[0]["y"])) * 0.25, lo.y + 0.125)


# ------------------------------------------------------------------ living in it

func _door_rec() -> Dictionary:
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) == "door":
			return r
	return {}


## Walks north to south through the doorway's line with the forward key; how far south of the front wall he comes.
func _walk_out(c: Vector3, x: float) -> float:
	await _stand(c + Vector3(x, 0.0, 2.9))
	lv.player_actor.global_position.y = c.y + 0.05
	lv.player_ctrl.cam_yaw = PI
	lv.player_ctrl.cam_pitch = 0.0
	await _frames(6)
	await _hold(KEY_W, 60)
	return lv.player_actor.global_position.z - (c.z + 4.0)


func _use(_o: Vector3) -> void:
	var c := _corner(w.here(slot))
	var door := w.door_of(slot, int(_door_rec()["id"]))
	var shut := await _walk_out(c, 0.5)
	await _stand(c + Vector3(0.5, 0.0, 2.9))
	await _look(door.handle_position())
	var words := lv.interact_prompt()
	await _key(KEY_E)
	await _frames(70)
	var opened := door.is_open
	var out := await _walk_out(c, 0.5)
	var wall := await _walk_out(c, 3.0)
	_ok("DOOR", "the interact key opens the door and he walks out by it", words.ends_with(ValleyWorks.word("prompt_open")) and opened and out > 0.6, shut > 0.1,
		"shut %.2f m, open %.2f m past the front; '%s'" % [shut, out, words])
	for k: String in w._bodies.keys():
		w._bodies[k].process_mode = Node.PROCESS_MODE_DISABLED
		(w._bodies[k] as StaticBody3D).collision_layer = 0
	await _frames(3)
	var ghostly := await _walk_out(c, 3.0)
	for k2: String in w._bodies.keys():
		(w._bodies[k2] as StaticBody3D).collision_layer = 1
		w._bodies[k2].process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(3)
	_ok("SOLID", "the wall beside it holds him", wall < 0.0, ghostly < 0.0, "%.2f m; with the wall made air %.2f m" % [wall, ghostly])
	# he comes back in by the same door
	await _stand(c + Vector3(0.5, 0.0, 5.6))
	lv.player_ctrl.cam_yaw = 0.0
	await _frames(6)
	await _hold(KEY_W, 60)
	var inside := lv.player_actor.global_position.z - (c.z + 4.0)
	_ok("DOOR", "and in again over the sill", inside < -0.4, WorksRules.house_at(WorksRules.buildings(w.here(slot)), lv.player_actor.global_position).is_empty(), "%.2f m" % inside)
	# the fire
	var fire := Vector3.ZERO
	for f_v: Variant in w._fires.values():
		fire = f_v
	_ok("FIRE", "the hearth warms who sits by it, and it is among the world's fires", w.near_hearth(fire + Vector3(0.0, 0.0, 1.2)) and lv.world.fire_sources.has(fire), w.near_hearth(fire + Vector3(12.0, 0.0, 0.0)))
	await _stand(Vector3(fire.x, 0.0, fire.z + 1.1))
	await _look(fire)
	w._credit(slot, {"meat_fish": 1}, 1)
	await _key(KEY_E)
	var hm := ValleyHamlet.of(lv)
	if hm._card != null and hm._card.is_open():      # a house stands by it: the hearth's card is the place's, with a row for the fire
		hm._card.choice_selected.emit("fire")
		await _frames(2)
	var card := w.card_open() and w._card_kind == "hearth"
	var m0 := w.goods_of(slot, "meat_fish")
	var before := ValleyOrientation.visible_minute(lv)
	if card:
		w._card.choice_selected.emit("eat:meat_fish")
	await _frames(2)
	var ate := w.goods_of(slot, "meat_fish") == m0 - 1
	var minutes := ValleyOrientation.visible_minute(lv) - before
	if card:
		w._card.choice_selected.emit("eat:meat_fish")
	await _frames(2)
	_ok("FIRE", "a meal is cooked on it from the pack", card and ate and minutes != 0, w.goods_of(slot, "meat_fish") == m0 - 2, "%s; card %s, meat %d -> %d, %d minutes" % [w.last_toast, card, m0, w.goods_of(slot, "meat_fish"), minutes])
	w._card.choice_selected.emit("leave")
	await _frames(3)
	# the bed
	var bed := {}
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) == "bed":
			bed = r
	var bed_at := w.use_point(slot, bed)
	var s := lv.session.surfaces
	var rests0 := int(s.player_state(slot).get("rest_count", 0))
	var stand := Vector3(bed_at.x + 1.1, 0.0, bed_at.z)
	if not ValleyOrientation.may_sleep(lv):
		await _stand(stand)
		await _look(bed_at)
		await _key(KEY_E)
	var by_day := int(s.player_state(slot).get("rest_count", 0)) == rests0
	await _wait_for_night()
	await _stand(stand)
	await _look(bed_at)
	var pw := lv.interact_prompt()
	var roof_rec: Dictionary = {}
	for r2: Dictionary in w.here(slot):
		if String(r2["kind"]) == "roof":
			roof_rec = r2
	w._all(slot).erase(roof_rec)
	var unroofed := w.sleep(slot, slot, bed)
	w._all(slot).append(roof_rec)
	await _key(KEY_E)
	await _frames(6)
	var rests := int(s.player_state(slot).get("rest_count", 0))
	_ok("BED", "by night he sleeps in his own bed under his own roof and wakes in the morning; not by day, not under the open sky", by_day and pw.ends_with(ValleyWorks.word("prompt_bed"))
		and rests == rests0 + 1 and not ValleyOrientation.may_sleep(lv), bool(unroofed.get("ok", false)), "rests %d -> %d, '%s', without its roof '%s'" % [rests0, rests, w.last_toast, String(unroofed["line"])])


func _wait_for_night() -> void:
	var guard := 0
	while not ValleyOrientation.may_sleep(lv) and guard < 14:
		guard += 1
		if lv._is_any_modal_open():
			await _key(KEY_ESCAPE)
			continue
		await _key(KEY_N)
		var rest := ValleyRest.of(lv)
		if not rest.card_open():
			break
		rest._card.choice_selected.emit("wait_dusk" if rest.choice_ids().has("wait_dusk") else "wait_hour")
		await _frames(2)


# ------------------------------------------------------------------ taking down, a fence, the save

func _undo(o: Vector3) -> void:
	var c := _corner(w.here(slot))
	await _stand(c + Vector3(2.0, 0.0, 3.0))
	var n := _count()
	await _stand(c + Vector3(6.0, 0.0, 3.0))
	var fence := await _put("fence", Vector3(c.x + 8.0, o.y, c.z + 3.0), 1)
	await _stand(c + Vector3(2.0, 0.0, 3.0))
	_ok("FENCE", "a run of fence stands by itself in the yard", fence and WorksRules.clusters(w.here(slot)).size() == 1 and _count("fence") == 1, _count() == n)
	# the east wall from outside, under the roof: the roof leans on every wall of its squares only while no other holds it
	await _look(c + Vector3(3.9, 1.2, 3.0))
	var seen: Dictionary = w.ghost.get("take", {})
	var g0 := _goods()
	var n1 := _count()
	await _key(KEY_F)
	var took := _count() == n1 - 1 and _goods() == g0 + 1 and removed.size() == 1 and w.buildings(slot).is_empty()
	await _put("wall", c + Vector3(3.98, 0.0, 3.0), 1)
	_ok("DOWN", "the shove key takes down the wall he looks at for half its timber, and the house is open", String(seen.get("kind", "")) == "wall" and took, w.buildings(slot).is_empty(),
		"'%s'" % w.last_toast)
	var alone: Array[Dictionary] = []
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) == "roof" or String(r["kind"]) == "wall" and alone.is_empty():
			alone.append(r)
	var keep := w._all(slot).duplicate()
	w._st(slot)["pieces"] = alone
	var why := w.take_why(slot, alone[0])
	w._st(slot)["pieces"] = keep
	_ok("DOWN", "the last wall under a roof stays while the roof is on it", why == ValleyWorks.word("roof_leans"), w.take_why(slot, w.here(slot)[0]) != "", "'%s'" % why)
	if w.active():
		await _key(KEY_ESCAPE)
	_ok("MODE", "the pause key puts the tools away and opens no menu", not w.active() and not lv.pause_menu.visible, lv._is_any_modal_open())


## Stands in for the earth lane's node (CONTRACT.md's calls): what it is asked and told.
## The real ground (ValleyEarth): the footing is kept, and the card's simple block is set in it and paid as the hand pays.
func _earth() -> void:
	var e := ValleyEarth.of(lv)
	var c := _corner(w.here(slot))
	var under := EarthLedger.cell_of(c + Vector3(3.0, -0.1, 0.0))
	under.y = e.ledger.top(under.x, under.z) - 1
	var held := e.may_dig(slot, under)
	var far := under + Vector3i(0, 0, -6)
	far.y = e.ledger.top(far.x, far.z) - 1
	var beside := e.may_dig(slot, far)
	_ok("EARTH", "the ground under a wall may not be dug, the ground a stride off may", not bool(held["ok"]) and bool(beside["ok"]), not bool(beside["ok"]), "%s / %s" % [held.get("reason"), beside])
	await _stand(c + Vector3(6.0, 0.0, 6.0))
	await _look(c + Vector3(6.0, 0.0, 8.0))
	var h := e.hand(slot)
	var had := e.ledger.count
	h.spoil = 0
	await _key(KEY_BRACKETRIGHT)
	w._card.choice_selected.emit("block:block_earth")
	await _frames(3)
	var for_nothing := e.ledger.count != had
	h.spoil = 1                                     # the fault: with a clod in hand the same press would set one
	_ok("EARTH", "no earth to put down, no block of it", not for_nothing, not h.can_place(EarthStrata.SET_EARTH), w.last_toast)
	h.spoil = 0
	if w.card_open():
		w._card.dismiss()
		await _frames(2)
	if w.active():
		await _key(KEY_BRACKETRIGHT)
	await _look(c + Vector3(6.0, 0.0, 8.0))
	h.part.erase("block_stone")
	var stone := w.goods_of(slot, "stone")
	await _key(KEY_BRACKETRIGHT)
	w._card.choice_selected.emit("block:block_stone")
	await _frames(3)
	var put := e.ledger.count == had + 1
	_ok("EARTH", "the simple block goes into the real ground where he looks; one stone makes four of them",
		put and w.goods_of(slot, "stone") == stone - 1 and int(h.part.get("block_stone", 0)) == 3, e.ledger.count == had, "%d cells, stone %d -> %d; %s" % [e.ledger.count - had, stone, w.goods_of(slot, "stone"), w.last_toast])


func _save(_o: Vector3) -> void:
	var cap := JSON.stringify(w.capture_slot(slot))
	var n := _count()
	var houses := w.buildings(slot).size()
	var at := lv.player_actor.global_position
	var sv: Dictionary = lv.action_quick_save(true)
	await _frames(2)
	lv.request_return_to_menu()
	var title := await _wait_title(120.0)
	var cont: Dictionary = (_launcher.get("menu_node") as Node).call(&"trigger_continue") if title else {}
	var back := await _wait_valley(400.0)
	if not (bool(sv.get("ok", false)) and bool(cont.get("ok", false)) and back):
		_ok("SAVE", "save, title and Continue", false, false, "%s %s" % [str(sv.get("error", "")), str(cont.get("error", ""))])
		return
	_bind()
	await _frames(10)
	var same := JSON.stringify(w.capture_slot(slot)) == cap
	var bodies := 0
	for c in w.get_children():
		bodies += 1 if c is StaticBody3D else 0
	var solid := bodies == n - _count("roof") + 1
	w.visuals = true
	w._stand(slot)
	var end := Time.get_ticks_msec() + 30000
	while w.drawing() and Time.get_ticks_msec() < end:
		await _frames(1)
	var looks := 0
	for c2 in w.get_children():
		looks += 1 if c2 is MeshInstance3D and (c2 as MeshInstance3D).mesh != null else 0
	var ad := ValleyWorksSave.adapter_of(lv.session)
	ad.begin_staged_load()
	w.build(lv.world, false)
	var forgot := w.works(slot).size() == n
	_ok("SAVE", "after save, title and Continue it stands as it stood: every piece, solid, drawn, a house", same and _count() == 0 and solid and looks == 2 and houses == 1, forgot,
		"%d pieces, %d bodies, %d looks, he woke %.1f m off" % [n, bodies, looks, lv.player_actor.global_position.distance_to(at)])
