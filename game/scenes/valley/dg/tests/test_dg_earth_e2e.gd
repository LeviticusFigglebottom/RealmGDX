extends SceneTree
## Lane DG, digging in the walked valley, end to end from New Journey (docs/cloud/dg/EARTH.md): the real launcher and
## wizard, then the player's own keys (InputEventAction through Input.parse_input_event): interact, dig_tool, attack,
## block, move. Nothing in a simulation is set by the test; it only stands him somewhere and turns his eye.
##
##   TOOL    the foreman sells pick and spade; dig_tool takes one in hand, again the other, again none
##   GROUND  opening a plot changes no floor (rays before and after); a stroke takes ground; the hole is walked into
##   GOODS   earth is carried as clods, stone by the measure into the one pack; the clock moves
##   LAW     a road, a house's ground and a story's place are refused; the farmer's field is a deed
##   BLOCK   a clod goes back; a hole filled as it was leaves nothing
##   SAVE    Save, title, Continue: the same cells, and the floor is where he left it
##   HITCH   the swap of finished ground on the main thread stays short
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_earth_e2e.gd

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _root_dir := ""
var _launcher: Node = null
var summary := "DG_EARTH_E2E_SUMMARY"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _wait_until(cond: Callable, timeout_s: float) -> bool:
	var end_ms := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _world() -> LivingValley:
	var w: Variant = _launcher.get("active_world") if _launcher != null else null
	return w as LivingValley if (w is LivingValley and is_instance_valid(w) and (w as Node).is_inside_tree()) else null


func _valley_ready() -> bool:
	var w := _world()
	return w != null and String(_launcher.get("active_scene_id")) == "valley" and bool(w.get("_ready_done"))


func _menu() -> Node:
	var m: Variant = _launcher.get("menu_node")
	return m as Node if (m is Node and is_instance_valid(m)) else null


# ------------------------------------------------------------------ player commands

## Stands the player at `id`'s place, a step back from it, facing it.
func _go_to(lv: LivingValley, land: ValleyLand, id: String) -> void:
	var at := land.place_pos(id)
	var back := Vector3(0.0, 0.0, 1.2)
	for dir: Vector3 in [Vector3(0, 0, 1.2), Vector3(1.2, 0, 0), Vector3(0, 0, -1.2), Vector3(-1.2, 0, 0)]:
		var p := at + dir
		if absf(lv.world.ground_y_at(p.x, p.z) - at.y) < 0.6:
			back = dir
			break
	var stand := at + back
	lv.world.teleport_player(lv.player_actor, Vector3(stand.x, lv.world.ground_y_at(stand.x, stand.z) + 0.05, stand.z))
	lv.player_actor.face_yaw = atan2(-back.x, -back.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(3)


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = &"interact"
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


## Opens `id`'s card the way the player does. True when our card is open on that place.
func _open(lv: LivingValley, land: ValleyLand, id: String) -> bool:
	await _go_to(lv, land, id)
	await _press_interact()
	return land.card_open() and land._card_place == id


## Presses the card's button for choice `choice_id` (the button the player clicks). The result of the choice.
func _press(land: ValleyLand, choice_id: String) -> Dictionary:
	var i := land.choice_index(choice_id)
	if i < 0:
		return {"ok": false, "line": "not offered: %s (offered: %s)" % [choice_id, _offered(land)]}
	var b := land.card().choice_button_at(i)
	if b == null:
		return {"ok": false, "line": "no button %d" % i}
	land.last_result = {}
	b.pressed.emit()
	await _frames(2)
	return land.last_result


func _offered(land: ValleyLand) -> String:
	var ids: Array[String] = []
	for c: Dictionary in land.card_choices:
		ids.append(String(c["id"]) + ("" if bool(c.get("enabled", true)) else "(off)"))
	return ",".join(ids)


func _leave(land: ValleyLand) -> void:
	if land.card_open():
		await _press(land, "leave")
	await _frames(2)


## Waits (real time, frames running) for the hero's stamina to come back for work.
func _rest_breath(lv: LivingValley, need: float) -> void:
	await _wait_until(func() -> bool: return lv.player_actor.vitals.stamina >= need and lv.player_actor.vitals.winded <= 0.0, 30.0)


## Sleeps till morning, the way the game does it.
func _sleep(lv: LivingValley) -> void:
	ValleyOrientation.sleep_until_morning(lv)
	await _frames(4)


## Opens `id`'s card for a trade with its keeper. Since the play review (item 12, docs/cloud/n/reach/review_cards.md)
## a keeper trades only within his hours: a player who finds him gone home sleeps and comes back in the morning.
func _open_trade(lv: LivingValley, land: ValleyLand, id: String) -> bool:
	if not land.keeper_here(id):
		await _leave(land)
		print("  (info) %s's keeper has gone home at %.1f h: sleep till morning" % [id, land._hour()])
		await _sleep(lv)
	return await _open(lv, land, id)


# ------------------------------------------------------------------ run

func _run() -> void:
	print("== lane DG: a hand in the ground, from New Journey ==")
	_root_dir = ProjectSettings.globalize_path("user://dg_earth_e2e_%d" % OS.get_process_id())
	_rm(_root_dir)
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed := ResourceLoader.load(SCENE_LAUNCHER) as PackedScene
	_launcher = packed.instantiate()
	_launcher.set("parse_cli_on_ready", false)
	_launcher.set("auto_quit_on_exit", false)
	_launcher.set("enable_menu_backdrop", false)
	_launcher.set("saves_root", _root_dir.path_join("saves"))
	_launcher.set("prefs_dir", _root_dir.path_join("prefs"))
	_launcher.set("slot", 0)
	root.add_child(_launcher)
	await _frames(6)
	var menu := _menu()
	var res: Dictionary = menu.call(&"launch_new_world") if menu != null else {"ok": false}
	_ok("BOOT", "New Journey launches", bool(res.get("ok", false)), str(res.get("error", "")))
	var ready := await _wait_until(_valley_ready, 300.0)
	_ok("BOOT", "the Living Valley is ready", ready)
	if ready:
		await _frames(10)
		await _play(_world())
	await _teardown()
	var leaked := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("CLEAN", "0 orphan nodes at teardown", leaked <= 0, "orphans=%d" % leaked)
	_rm(_root_dir)
	print("%s: passed=%d failed=%d" % [summary, _passed, _failed])
	quit(_failed)


func _teardown() -> void:
	if _launcher == null:
		return
	var lv := _world()
	if lv != null:
		lv.request_return_to_menu()
		await _wait_until(func() -> bool: return _world() == null, 60.0)
	_launcher.queue_free()
	await _frames(8)
	_launcher = null


## Presses `action` for `frames` physics frames.
func _tap(action: StringName, frames := 2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await _frames(frames)


func _stand(lv: LivingValley, x: float, z: float) -> void:
	lv.world.teleport_player(lv.player_actor, Vector3(x, lv.world.ground_y_at(x, z) + 0.05, z))
	await _frames(4)


## Turns his eye to a point.
func _look(lv: LivingValley, at: Vector3) -> void:
	for _k in 6:
		var from: Vector3 = lv.player_ctrl.aim_ray()["origin"]
		var d := (at - from).normalized()
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		lv.player_ctrl.cam_pitch = asin(clampf(d.y, -1.0, 1.0))
		await _frames(2)


## One stroke with the attack key, once the arms are free and he has breath for it. True when it was struck.
func _strike(lv: LivingValley, h: ValleyEarthHand) -> bool:
	await _wait_until(func() -> bool: return not lv.player_actor.fsm.is_busy() and lv.player_actor.vitals.stamina > 12.0, 20.0)
	var n := h.strokes
	await _tap(&"attack")
	return await _wait_until(func() -> bool: return h.strokes > n, 3.0)


## The floor under (x, z), from under the trees' crowns.
func _floor(lv: LivingValley, x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, lv.world.natural_y_at(x, z) + 2.0, z), Vector3(x, -60.0, z), 1)
	q.exclude = [lv.player_actor.get_rid()]
	var r := lv.get_world_3d().direct_space_state.intersect_ray(q)
	return (r["position"] as Vector3).y if not r.is_empty() else NAN


## The unaltered columns within a metre of the pit at cell `pit` that lie on nature's slope: how many, and how far (m) their floor is off it.
func _rim_off(lv: LivingValley, e: ValleyEarth, pit: Vector2i) -> Vector2:
	var seen := {}
	var worst := 0.0
	for c: Vector2i in e.ledger.tops:
		if absi(c.x - pit.x) > 12 or absi(c.y - pit.y) > 12:      # his own pit: the country has holes of its own (the old cellar)
			continue
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var q := c + Vector2i(dx, dz)
				if seen.has(q) or e.ledger.tops.has(q):
					continue
				var x := (float(q.x) + 0.5) * 0.25
				var z := (float(q.y) + 0.5) * 0.25
				var f := lv.world.terrain_field_at(x, z)
				if f == null or not f.cell_bends(floori((x - f.x0) / 0.25), floori((z - f.z0) / 0.25)):
					continue
				seen[q] = true
				worst = maxf(worst, absf(_floor(lv, x, z) - f.surface_at(x, z)))
	return Vector2(float(seen.size()), worst)


## Open ground nobody minds, level for a few metres.
func _free_ground(lv: LivingValley, e: ValleyEarth, deed := false) -> Vector2:
	for r in range(70, 220, 6):
		for a in 24:
			var at := Vector2.from_angle(TAU * float(a) / 24.0) * float(r)
			var hr := lv.world.height_range_at(at.x, at.y, 3.0, 3.0)
			if hr.y - hr.x > 0.3:
				continue
			var ok := true
			for o: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
				var p := at + o
				var m := e.may_dig(0, Vector3i(floori(p.x * 4.0), roundi(lv.world.ground_y_at(p.x, p.y) * 4.0) - 1, floori(p.y * 4.0)))
				ok = ok and bool(m["ok"]) and (StringName(m["deed"]) != &"") == deed
			if ok:
				return at
	return Vector2.INF


func _play(lv: LivingValley) -> void:
	var land := ValleyLand.of(lv)
	var e := ValleyEarth.of(lv)
	var h := e.hand(lv.local_slot)
	_ok("TOOL", "the hand is there, and empty", h != null and h.held == &"")
	await _tap(&"dig_tool")
	_ok("TOOL", "with nothing in the pack the key tells him where to buy", h.held == &"" and h.last_line.contains("foreman"), h.last_line)
	var qp := land.place_pos("quarry")
	await _stand(lv, qp.x, qp.z + 1.2)
	lv.player_actor.face_yaw = PI
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(3)
	await _tap(&"interact")
	var names: Array = []
	for want: String in ["buy:pick", "buy:spade"]:
		var i := land.choice_index(want)
		if i >= 0:
			land.card().choice_button_at(i).pressed.emit()
			await _frames(4)
			names.append(want)
			if not land.card_open():
				await _tap(&"interact")
	_ok("TOOL", "the foreman sells a pick and a spade", h.has(&"pick") and h.has(&"spade"), str(names))
	if land.card_open():
		await _tap(&"menu_back")
		await _tap(&"ui_cancel")
	await _wait_until(func() -> bool: return not land.card_open(), 3.0)

	# GROUND
	var at := _free_ground(lv, e)
	_ok("GROUND", "there is open ground nobody minds", at != Vector2.INF, str(at))
	if at == Vector2.INF:
		return
	await _stand(lv, at.x, at.y)
	var before := {}
	for gz in range(-20, 21):
		for gx in range(-20, 21):
			before[Vector2i(gx, gz)] = _floor(lv, at.x + float(gx) * 0.5, at.y + float(gz) * 0.5)
	await _tap(&"dig_tool")
	var third := lv.player_ctrl.view
	if third != &"fp":
		await _tap(&"toggle_view")
	print("  (info) view %s -> %s" % [third, lv.player_ctrl.view])
	_ok("TOOL", "the key takes the spade in hand", h.held == &"spade" and lv.player_actor.rig.held(&"weapon_r") != null)
	var spot := Vector3(at.x, lv.world.ground_y_at(at.x, at.y), at.y) + Vector3(0.0, 0.0, -1.0)
	await _look(lv, spot)
	_ok("GROUND", "his eye rests on a cell of turf", not h.target.is_empty() and int(h.target.get("mat", 0)) == EarthStrata.TURF, str(h.target))
	if h.target.is_empty():
		var ar := lv.player_ctrl.aim_ray()
		var qd := PhysicsRayQueryParameters3D.create(ar["origin"], (ar["origin"] as Vector3) + (ar["forward"] as Vector3) * 12.0, 1)
		qd.exclude = [lv.player_actor.get_rid()]
		print("  (info) awake %s, input %s, card %s, body %s, ray %s, meets %s" % [h._awake(), lv.player_ctrl.input_enabled, land.card_open(), lv.player_actor.global_position, ar, lv.get_world_3d().direct_space_state.intersect_ray(qd)])
		return
	await _wait_until(func() -> bool: return not e._open.is_empty() and not e.busy(), 30.0)
	await _frames(3)
	var worst := 0.0
	var fell := 0
	var moved: Array[String] = []
	for k: Vector2i in before:
		var y := _floor(lv, at.x + float(k.x) * 0.5, at.y + float(k.y) * 0.5)
		if is_nan(y):
			fell += 1
		elif not is_nan(before[k]):
			worst = maxf(worst, absf(y - float(before[k])))
			if absf(y - float(before[k])) >= 0.02:
				moved.append("%s %.3f -> %.3f" % [Vector2(at.x + float(k.x) * 0.5, at.y + float(k.y) * 0.5), before[k], y])
	if not moved.is_empty():
		print("  (info) %d floors moved: %s" % [moved.size(), str(moved.slice(0, 12))])
	_ok("GROUND", "opening the ground moves no floor", fell == 0 and worst < 0.02 and not e._open.is_empty(), "%d rays, %d fell through, worst %.3f m; %d plots open" % [before.size(), fell, worst, e._open.size()])
	var orphan := EarthLedger.plot_of(floori(at.x * 4.0), floori(at.y * 4.0))          # planted: the same rays with one plot's floor away
	var floor_of := e._nodes[orphan]["body"] as StaticBody3D
	floor_of.collision_layer = 0
	await _frames(3)
	var gone := 0
	for k: Vector2i in before:
		var y2 := _floor(lv, at.x + float(k.x) * 0.5, at.y + float(k.y) * 0.5)
		gone += int(is_nan(y2) or absf(y2 - float(before[k])) > 1.0)
	floor_of.collision_layer = 1
	await _frames(3)
	_ok("GROUND", "planted: a plot without its floor is seen", gone > 0, "%d rays" % gone)

	var t0 := land.now_minutes()
	var c0: Vector3i = h.target.get("cell", Vector3i.ZERO)
	await _strike(lv, h)
	await _strike(lv, h)
	# A pit a metre square before his feet, cell by cell.
	var struck := 0
	var o := Vector2i(floori(at.x * 4.0) - 2, floori((at.y - 1.6) * 4.0))
	for _round in 3:
		for k in 16:
			var x := o.x + k % 4
			var z := o.y + k / 4
			for _try in 4:
				if e.ledger.altered(x, z):
					break
				await _look(lv, Vector3((float(x) + 0.5) * 0.25, float(e.ledger.top(x, z)) * 0.25, (float(z) + 0.5) * 0.25))
				var aim: Variant = h.target.get("cell")
				if absf(lv.player_actor.global_position.x - at.x) > 0.2 or absf(lv.player_actor.global_position.z - at.y) > 0.2:
					print("  (info) he stands %s off his place" % str(lv.player_actor.global_position - Vector3(at.x, lv.player_actor.global_position.y, at.y)))
					await _stand(lv, at.x, at.y)
					continue
				struck += int(await _strike(lv, h))
				if _round == 0 and _try == 0 and k < 6:
					print("  (info) wanted (%d, %d), eye on %s, struck %s" % [x, z, str(aim), str(h._mark.get("cell"))])
	var pit := 0
	for k in 16:
		pit += int(e.ledger.altered(o.x + k % 4, o.y + k / 4))
	_ok("GROUND", "he digs where he looks: a pit a metre square", pit == 16, "%d of 16 columns, %d strokes" % [pit, struck])
	await _wait_until(func() -> bool: return not e.busy(), 10.0)
	await _frames(3)
	_ok("GROUND", "attack with the spade takes the ground away", e.ledger.count >= 9 and not e.solid(c0), "%d cells in %d strokes; last %s" % [e.ledger.count, struck, str(h.last)])
	var off := 0
	for col: Vector2i in e.ledger.tops:
		off += int(absf(_floor(lv, (float(col.x) + 0.5) * 0.25, (float(col.y) + 0.5) * 0.25) - lv.world.ground_y_at((float(col.x) + 0.5) * 0.25, (float(col.y) + 0.5) * 0.25)) > 0.01)
	for col: Vector2i in e.ledger.tops:
		var cx := (float(col.x) + 0.5) * 0.25
		var cz := (float(col.y) + 0.5) * 0.25
		var qq := PhysicsRayQueryParameters3D.create(Vector3(cx, lv.world.natural_y_at(cx, cz) + 2.0, cz), Vector3(cx, -60.0, cz), 1)
		var rr := lv.get_world_3d().direct_space_state.intersect_ray(qq)
		if absf((rr["position"] as Vector3).y - lv.world.ground_y_at(cx, cz)) > 0.01:
			print("  (info) column %s: ground %.2f, ray %.2f on %s, plot %s" % [col, lv.world.ground_y_at(cx, cz), (rr["position"] as Vector3).y, rr["collider"], EarthLedger.plot_of(col.x, col.y)])
	_ok("GROUND", "the hole's floor under a ray is the ground everybody walks by", off == 0 and not e.ledger.tops.is_empty(), "%d of %d columns differ" % [off, e.ledger.tops.size()])
	var rim := _rim_off(lv, e, o)
	EarthSnap.planted_steps = true                      # planted: the slope beside the hole taken for steps
	for corner: Vector2i in [Vector2i.ZERO, Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		e._touch(Vector3i(o.x + corner.x, e.ledger.top(o.x + corner.x, o.y + corner.y), o.y + corner.y))
	await _wait_until(func() -> bool: return not e.busy(), 10.0)
	await _frames(3)
	var rim2 := _rim_off(lv, e, o)
	EarthSnap.planted_steps = false
	for corner2: Vector2i in [Vector2i.ZERO, Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		e._touch(Vector3i(o.x + corner2.x, e.ledger.top(o.x + corner2.x, o.y + corner2.y), o.y + corner2.y))
	await _wait_until(func() -> bool: return not e.busy(), 10.0)
	await _frames(3)
	_ok("GROUND", "beside the hole a natural slope is walked where it was", rim.x > 0.0 and rim.y < 0.03 and rim2.y > 0.03, "%d columns on the slope, %.3f m off at most; taken for steps %.3f m" % [int(rim.x), rim.y, rim2.y])
	_ok("GOODS", "earth is carried as clods", h.spoil > 0, "%d clods" % h.spoil)

	# Into the hole on his own feet.
	var dp := (Vector2(o) + Vector2(2.5, 2.5)) * 0.25      # a cell's middle, not the line between four
	var pm := (Vector2(o) + Vector2(2.0, 2.0)) * 0.25      # the pit's own middle: a hand's breadth off it he rests on the lip
	await _stand(lv, pm.x, dp.y + 1.6)
	var y_was := lv.world.natural_y_at(dp.x, dp.y)
	await _look(lv, Vector3(pm.x, y_was + 1.4, pm.y))
	await _wait_until(func() -> bool: return not lv.player_actor.fsm.is_busy(), 5.0)
	for _step in 90:                        # step by step, as one goes down into a hole: at a stride he is over a metre's pit before he falls
		var b := lv.player_actor.global_position
		var left := Vector2(b.x, b.z).distance_to(pm)
		if left < 0.1 or b.y < y_was - 0.15:      # to its middle: he is 0.7 m wide, and a little off it he rests on the rim
			break
		lv.player_ctrl.cam_yaw = atan2(b.x - pm.x, b.z - pm.y)
		for pressed: bool in [true, false]:
			var fwd := InputEventAction.new()
			fwd.action = &"move_forward"
			fwd.pressed = pressed
			fwd.strength = float(pressed)
			Input.parse_input_event(fwd)
			await _frames(3 if left > 0.6 else 1)
	var down := await _wait_until(func() -> bool:
		var b := lv.player_actor.global_position
		return b.y < y_was - 0.15 and absf(b.x - dp.x) < 0.6 and absf(b.z - dp.y) < 0.6, 4.0)
	_ok("GROUND", "he walks down into it", down, "%.2f m (its floor %.2f), %s off its middle" % [lv.player_actor.global_position.y - y_was, e.ground_y(dp.x, dp.y) - y_was, Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z) - pm])

	# LAW
	await _stand(lv, at.x, at.y)
	var road := Vector2.INF
	for x in range(-120, 121, 2):
		if lv.world.road_edge_at(float(x), 40.0) < -0.5:
			road = Vector2(float(x), 40.0)
	if road != Vector2.INF:
		var mr := e.may_dig(0, Vector3i(floori(road.x * 4.0), roundi(lv.world.ground_y_at(road.x, road.y) * 4.0) - 1, floori(road.y * 4.0)))
		_ok("LAW", "a road stays whole", not bool(mr["ok"]) and String(mr["key"]) == "road", str(mr))
	for lm: String in ["standing_stones", "sunken_barrow", "smithy"]:
		var lp: Vector3 = lv.world.landscape.landmarks[lm]
		var ml := e.may_dig(0, Vector3i(floori(lp.x * 4.0), roundi(lp.y * 4.0) - 1, floori(lp.z * 4.0)))
		_ok("LAW", "%s is not dug up" % lm, not bool(ml["ok"]), str(ml))
	var field := _free_ground(lv, e, true)
	_ok("LAW", "another's field can be dug, and is a deed", field != Vector2.INF, str(field))

	if third != &"fp":
		await _tap(&"toggle_view")
		var hit3 := 0
		for k3 in 4:
			await _wait_until(func() -> bool: return not lv.player_actor.fsm.is_busy() and lv.player_actor.vitals.stamina > 40.0, 20.0)
			await _look(lv, Vector3(at.x + 1.2, lv.world.ground_y_at(at.x + 1.2, at.y), at.y + float(k3) * 0.25))
			await _frames(20)
			var m3: Variant = h.target.get("cell")
			var was := e.ledger.count
			for _t in 3:
				if e.ledger.count == was:
					await _strike(lv, h)
			hit3 += int(m3 != null and not e.solid(m3))
			print("  (info) shoulder: marked %s, struck %s, busy %s, last %s" % [str(m3), str(h._mark.get("cell")), lv.player_actor.fsm.is_busy(), str(h.last)])
		_ok("GROUND", "over the shoulder too the blow lands where the mark was", hit3 >= 3, "%d of 4" % hit3)
		await _tap(&"toggle_view")

	# STONE, with the pick, at the hole's foot
	await _tap(&"dig_tool")
	_ok("TOOL", "the key changes spade for pick", h.held == &"pick")
	var qs := Vector2.INF
	for r in range(4, 40, 2):
		for a in 16:
			var q := Vector2(qp.x, qp.z) + Vector2.from_angle(TAU * float(a) / 16.0) * float(r)
			var qc := Vector3i(floori(q.x * 4.0), roundi(lv.world.ground_y_at(q.x, q.y) * 4.0) - 1, floori(q.y * 4.0))
			var hr := lv.world.height_range_at(q.x, q.y, 1.5, 1.5)
			if qs == Vector2.INF and hr.y - hr.x < 0.3 and bool(e.may_dig(0, qc)["ok"]) and e.material(qc) >= EarthStrata.STONE:
				qs = q
	_ok("GOODS", "there is bare stone to work by the quarry", qs != Vector2.INF, str(qs))
	if qs != Vector2.INF:
		await _stand(lv, qs.x, qs.y + 1.0)
		var stone0 := lv.session.surfaces.goods_of(0, &"stone")
		var n0 := e.ledger.count
		for k in 170:
			if lv.session.surfaces.goods_of(0, &"stone") > stone0:
				break
			if h.target.is_empty() or bool(h.last.get("broken", false)) or k == 0:
				await _look(lv, Vector3(qs.x + float(k % 3 - 1) * 0.25, e.ground_y(qs.x, qs.y), qs.y + float((k / 3) % 3 - 1) * 0.25))
			await _strike(lv, h)
		_ok("GOODS", "twenty-eight cells of stone are a measure in the pack", lv.session.surfaces.goods_of(0, &"stone") > stone0, "%d cells, parts %s" % [e.ledger.count - n0, str(h.part)])
		_ok("GOODS", "and the world's clock has moved", land.now_minutes() > t0, "%d min" % (land.now_minutes() - t0))

	# BLOCK
	await _wait_until(func() -> bool: return not lv.player_actor.fsm.is_busy(), 5.0)
	var spoil0 := h.spoil
	for k4 in 6:                            # on the hole's floor before him; the wall at his elbow would set it where he stands
		await _look(lv, Vector3(qs.x + (float(k4 % 3) - 1.0) * 0.25, e.ground_y(qs.x, qs.y), qs.y - 0.25 * float(k4 / 3)))
		if not h.target.is_empty() and (h.target["normal"] as Vector3).y > 0.5:
			break
	h.last_line = ""
	await _tap(&"block")
	_ok("BLOCK", "block puts a clod down before him", h.spoil == spoil0 - 1, "%d -> %d %s '%s'" % [spoil0, h.spoil, str(h.target), h.last_line])
	var fc: Vector3 = lv.player_actor.global_position
	var his := e.set_block(lv.local_slot, Vector3i(floori(fc.x * 4.0), e.ledger.top(floori(fc.x * 4.0), floori(fc.z * 4.0)), floori(fc.z * 4.0)), EarthStrata.SET_EARTH)
	_ok("BLOCK", "none where he stands himself, and he is told why", not bool(his["ok"]) and String(his["reason"]) == ValleyEarth.word("in_the_way"), str(his))
	await _tap(&"dig_tool")
	_ok("TOOL", "and once more puts it away", h.held == &"")
	# The line that says what the tool would bite goes with the tool; left standing it would hold the interact key back.
	await _frames(12)
	_ok("TOOL", "and its words leave the HUD", h._hint == "" and not (lv.hud.prompt_is_manual() and lv.hud.prompt_text() == h._shown and h._shown != ""), "'%s'" % lv.hud.prompt_text())
	await _stand(lv, qp.x, qp.z + 1.2)
	lv.player_actor.face_yaw = PI
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	lv.hud.show_prompt("Pick: stone")               # the fault: the line left behind
	await _tap(&"interact")
	var deaf := not land.card_open()
	lv.hud.clear_prompt()
	await _tap(&"interact")
	_ok("TOOL", "and the interact key speaks to the foreman again (with the line left behind it is deaf)", deaf and land.card_open(), "deaf %s" % deaf)
	if land.card_open():
		land.card().dismiss()
		await _frames(4)
	print("  (info) %s" % str(e.stats))
	print("  (info) the engine's pool took a job in %d us at most (its own lock; told, not judged)" % int(e.stats["pool_us_max"]))
	_ok("HITCH", "finished ground is put in place within 8 ms", int(e.stats["swap_us_max"]) < 8000 and int(e.stats["start_us_max"]) < 8000, "%d us, a job begun in %d us" % [int(e.stats["swap_us_max"]), int(e.stats["start_us_max"])])

	# SAVE
	await _wait_until(func() -> bool: return not e.busy(), 10.0)
	var cells := JSON.stringify(e.ledger.to_dict())
	var mine := JSON.stringify(h.capture())
	var sv: Dictionary = lv.action_quick_save(true)
	_ok("SAVE", "Save Journey", bool(sv.get("ok", false)), str(sv.get("error", "")))
	lv.request_return_to_menu()
	var back := await _wait_until(func() -> bool: return _world() == null, 120.0)
	await _frames(6)
	var cont: Dictionary = _menu().call(&"trigger_continue") if (back and _menu() != null) else {"ok": false}
	_ok("SAVE", "Continue from the title", bool(cont.get("ok", false)), str(cont.get("error", "")))
	if not await _wait_until(_valley_ready, 300.0):
		_ok("SAVE", "the valley is back", false)
		return
	await _frames(10)
	var lv2 := _world()
	var e2 := ValleyEarth.of(lv2)
	_ok("SAVE", "the same cells are gone", JSON.stringify(e2.ledger.to_dict()) == cells and e2.ledger.count > 0, "%d cells, %d bytes" % [e2.ledger.count, cells.length()])
	_ok("SAVE", "the digger's clods and parts too", JSON.stringify(e2.hand(0).capture()) == mine, mine)
	var qs2 := PhysicsRayQueryParameters3D.create(Vector3(dp.x, lv2.world.natural_y_at(dp.x, dp.y) + 2.0, dp.y), Vector3(dp.x, -60.0, dp.y), 1)
	qs2.exclude = [lv2.player_actor.get_rid()]
	print("  (info) at %s: natural %.2f, ground %.2f, ray %s, open %s, want %s, node %s, he is at %s" % [dp, lv2.world.natural_y_at(dp.x, dp.y), e2.ground_y(dp.x, dp.y),
		str(lv2.get_world_3d().direct_space_state.intersect_ray(qs2)), str(e2._open.keys()), str(e2._want.keys()), str(e2._nodes.keys()), lv2.player_actor.global_position])
	_ok("SAVE", "the hole has its floor again", absf(_floor(lv2, dp.x, dp.y) - e2.ground_y(dp.x, dp.y)) < 0.01 and e2.dug_depth(dp.x, dp.y) > 0.2, "%.2f m deep" % e2.dug_depth(dp.x, dp.y))
