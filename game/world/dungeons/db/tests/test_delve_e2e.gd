extends SceneTree
## Cloud DB difficulty, end to end (docs/cloud/db/REACH.md "## Difficulty"): from the title, with the region on
## (REALM_REGION=1), by the player's own keys:
##   NJ    New Journey with "The places below" (dungeon.delve_setting) set to Lantern lit on the menu reaches the valley
##   MOUTH walked up to a dungeon's mouth (the move keys, the last few metres), its prompt reads the danger: the signs at
##         the entrance, how big the place is, how dangerous for you, and the setting's name
##   IN    the interact key takes him down; the level's dwellers carry the setting (wits, tells) and the level's
##         supplies go into his pack, told
##   FALL  standing in a fight without a guard he falls; the defeat becomes the place's story: he wakes a step out of
##         the mouth he went in by, the story told, and it is kept (the save's delve marks, the place's falls, the
##         rumour at the settlement nearest the mouth)
##   SAVE  save -> title -> Continue: the journey keeps its setting and the fall
## [NEEDS PC GPU REVIEW] nothing here is a look.
## REALM_REGION=1 godot --headless --path game --script res://world/dungeons/db/tests/test_delve_e2e.gd   (exit = failures)

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const SETTING := "lantern_lit"

var _passed := 0
var _failed := 0
var _temp_root := ""
var _launcher: Node = null
var _notices: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		printerr("FAIL watchdog: the test ran past 1700 s")
		quit(2))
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


func _lv() -> LivingValley:
	var w: Variant = _launcher.get("active_world") if _launcher != null else null
	return w as LivingValley if (w is LivingValley and is_instance_valid(w) and (w as Node).is_inside_tree()) else null


func _wait_valley(timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		var lv := _lv()
		if lv != null and String(_launcher.get("active_scene_id")) == "valley" and bool(lv.get("_ready_done")):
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


func _key(action: StringName, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	ev.strength = 1.0 if down else 0.0
	Input.parse_input_event(ev)


func _press(action: StringName) -> void:
	_key(action, true)
	await _frames(2)
	_key(action, false)
	await _frames(2)


func _wait_unheld(lv: LivingValley, timeout_s: float) -> void:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end and lv.world.is_held(lv.player_actor):
		await physics_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


## The kinds of dressing and draught in the pack that no quick cell holds.
static func _off_the_bar(pg: PlayerGear) -> Array[String]:
	var on := {}
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := pg.item(int(pg.quick(c).get("item_id", 0)))
		if it != null:
			on[it.base_id.trim_prefix("kit.")] = true
	var out: Array[String] = []
	for it: ItemModel in pg.ledger.list_items(pg.slot):
		if GearCatalog.use_of(it) in ["bind", "drink"] and it.base_id.trim_prefix("kit.") in ["bandages", "healing_draught"] and not on.has(it.base_id.trim_prefix("kit.")) and not out.has(it.base_id.trim_prefix("kit.")):
			out.append(it.base_id.trim_prefix("kit."))
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	_temp_root = OS.get_user_data_dir().path_join("delve_e2e_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(_temp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_temp_root.path_join("prefs"))
	_launcher = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	_launcher.set("parse_cli_on_ready", false)
	_launcher.set("auto_quit_on_exit", false)
	_launcher.set("enable_menu_backdrop", false)
	_launcher.set("saves_root", _temp_root.path_join("saves"))
	_launcher.set("prefs_dir", _temp_root.path_join("prefs"))
	_launcher.set("slot", 0)
	root.add_child(_launcher)
	await _frames(6)
	var menu: Node = _launcher.get("menu_node")
	menu.call(&"ensure_initialized")
	var sc: M6SchemaConfig = menu.get("schema_config")
	# NJ: the row on the New Journey page, as the player sets it
	_ok("NJ", "the New Journey page offers the rule as '%s'" % sc.rule_label(DelveSettings.KNOB), sc.is_offered(DelveSettings.KNOB) and sc.rule_label(DelveSettings.KNOB) != "")
	var set_r := sc.set_knob(DelveSettings.KNOB, SETTING)
	var nj: Dictionary = menu.call(&"launch_new_world")
	var ready := await _wait_valley(400.0)
	_ok("NJ", "New Journey with %s reaches the valley" % SETTING, bool(set_r.get("ok", false)) and bool(nj.get("ok", false)) and ready,
		"%s %s" % [str(set_r.get("error", "")), str(nj.get("error", ""))])
	if not ready:
		await _finish()
		return
	var lv := _lv()
	_ok("NJ", "the journey carries the setting", String(preload("res://core/journey_knobs.gd").overrides_of(lv.session).get(DelveSettings.KNOB, "")) == SETTING)
	var vw: ValleyWorld = lv.world
	if vw == null or vw.region == null:
		_ok("NJ", "the region is on", false)
		await _finish()
		return
	vw.arrival_timeout_s = 280.0
	await _wait_unheld(lv, 300.0)
	await _section(lv, vw)
	await _finish()


## The mouth whose level 0 fields dwellers, nearest the player.
func _pick_mouth(lv: LivingValley, vw: ValleyWorld) -> Dictionary:
	var best := {}
	var bd := INF
	var me := lv.player_actor.global_position
	var reader := ValleySiteDungeons.new(vw)    # the roster, read as the mouth's prompt reads it
	for e: Dictionary in vw.region.design.entrances:
		var s := int(e.get("slot", 0))
		var site := reader.site_for_slot(s) if s > 0 else {}
		if site.is_empty():
			continue
		var on0 := 0
		for pk: Dictionary in (site.plan.occupants as Dictionary).get("packs", []):
			if int(pk.get("level", 0)) == 0:
				on0 += 1
		var d := me.distance_to(Vector3((e.mouth as Vector2).x, me.y, (e.mouth as Vector2).y))
		if on0 >= 2 and d < bd:
			bd = d
			best = e
	return best


func _section(lv: LivingValley, vw: ValleyWorld) -> void:
	var e := _pick_mouth(lv, vw)
	_ok("MOUTH", "a dungeon mouth with dwellers on its first level", not e.is_empty(), str(e.get("id", "")))
	if e.is_empty():
		return
	var slot := int(e.slot)
	var m: Vector2 = e.mouth
	var out_dir: Vector2 = e.get("out", (m - (e.pos as Vector2)).normalized())
	# Set down on the road some metres out from the mouth, facing it; then the move keys carry him in.
	var start := m + out_dir * 7.0
	vw.teleport_player(lv.player_actor, Vector3(start.x, vw.ground_y_at(start.x, start.y) + 0.4, start.y))
	await _wait_unheld(lv, 300.0)
	await _frames(10)
	var yaw := atan2(-out_dir.x, -out_dir.y)
	lv.player_actor.face_yaw = yaw
	lv.player_actor.rotation.y = yaw
	if lv.player_ctrl != null:
		lv.player_ctrl.set("cam_yaw", wrapf(yaw + PI, -PI, PI))
	var key := &"move_forward"
	var d0 := Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z).distance_to(m)
	_key(key, true)
	await _frames(20)
	_key(key, false)
	if Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z).distance_to(m) > d0:
		key = &"move_back"                     # the camera looks the other way: back carries him in
	var walked := false
	for _i in 600:
		if String(lv.interact_target().get("kind", "")) == "dungeon_mouth":
			walked = true
			break
		_key(key, true)
		await _frames(2)
	_key(key, false)
	await _frames(4)
	var prompt := lv.interact_prompt()
	print("     prompt: %s" % prompt.replace("\n", " | "))
	var reading := DelveLive.reading_at(lv, e)
	_ok("MOUTH", "the move keys carry him to the mouth (%.1f m)" % Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z).distance_to(m), walked)
	_ok("MOUTH", "the prompt reads the danger: signs, size, danger for him, the setting",
		prompt.begins_with("[@interact] Go down into") and prompt.contains("\n") and prompt.to_lower().contains(String(reading.get("size_line", "?")).to_lower())
		and prompt.to_lower().contains(String(reading.get("danger_line", "?"))) and prompt.contains(DelveSettings.name_of(SETTING)) and not (reading.signs as Array).is_empty(),
		"band %s ratio %s" % [str(reading.get("band", "")), str(reading.get("ratio", ""))])
	# IN
	var items0 := lv.session.m9_world.item_ledger.list_items(lv.local_slot).size()
	await _wait_unheld(lv, 60.0)           # (the ground he has walked onto may still be coming in: his keys wait with him, on a full machine for seconds)
	await _press(&"interact")
	var t_hold := Time.get_ticks_msec()   # the stepped builder may hold him at the door while the level is finished (SiteDescent)
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t_hold < 180000:
		await physics_frame
	await _wait_unheld(lv, 300.0)
	await _frames(30)
	var inside := lv._in_dungeon and ValleyWorld.dungeon_slot_at(lv.player_actor.global_position) == slot
	_ok("IN", "the interact key takes him down into slot %d" % slot, inside)
	if not inside:
		return
	var sd: ValleySiteDungeons = vw.site_dungeons
	var st := sd.state(slot)
	var best: DungeonBestiary = st.get("bestiary", null)
	_ok("IN", "the level's dwellers carry the setting", best != null and String(best.delve.get("id", "")) == SETTING)
	if best == null:
		return
	best.notice.connect(func(t: String) -> void: _notices.append(t))
	var rec0: Dictionary = best.occupants[0]
	_ok("IN", "their wits and tells: wake %.1f m, flank %s, wind-up %.2f s (floor %.2f s)" % [float(rec0.get("wake_m", 0.0)), rec0.get("flank_mode", ""), float(rec0.windup_s), CombatProfiles.telegraph_min_sec()],
		is_equal_approx(float(rec0.get("wake_m", 0.0)), DungeonBestiary.WAKE_M * 0.7) and String(rec0.get("flank_mode", "")) == "never" and float(rec0.windup_s) >= CombatProfiles.telegraph_min_sec())
	var items1 := lv.session.m9_world.item_ledger.list_items(lv.local_slot).size()
	var save := SiteDungeonSave.of(lv.session)
	_ok("IN", "the level's supplies go into his pack (%d -> %d things)" % [items0, items1], items1 > items0 and DelveRecord.has_supply(save, lv.local_slot, String(st.site_id), 0))
	var pg := PlayerGear.of(lv.session, lv.local_slot)
	var band := pg.ledger.list_items(lv.local_slot).filter(func(it: ItemModel) -> bool: return it.base_id.trim_prefix("kit.") == "bandages")
	var bare: Array[String] = _off_the_bar(pg)
	_ok("IN", "a dressing or draught found below is on his quick bar, not only in his pack (%s)" % ", ".join(bare), bare.is_empty() and not band.is_empty())
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		if not band.is_empty() and pg.item(int(pg.quick(c).get("item_id", 0))) in band:
			var was := pg.quick(c).duplicate()
			pg.set_quick(c, {})
			_ok("IN", "planted: a dressing off the bar is named (%s)" % str(_off_the_bar(pg)), _off_the_bar(pg).has("bandages"))
			pg.set_quick(c, was)
			break
	# FALL: he stands by the nearest dweller, no guard, no blow, until he goes down
	var me := lv.player_actor.global_position
	var near_rec: Dictionary = {}
	var nd := INF
	for r: Dictionary in best.occupants:
		if bool(r.alive) and best.cell_to_world(r.cell).distance_to(me) < nd:
			nd = best.cell_to_world(r.cell).distance_to(me)
			near_rec = r
	var hp0 := lv.player_actor.vitals.hp
	vw.teleport_player(lv.player_actor, best.cell_to_world(near_rec.cell) + Vector3(0.9, 0.3, 0.0))
	var t0 := Time.get_ticks_msec()
	var fell := false
	var frames := 0
	while Time.get_ticks_msec() - t0 < 400000 and frames < 60 * 600:
		await physics_frame
		frames += 1
		if lv.player_actor.is_down():
			fell = true
		if fell and not lv._in_dungeon:
			break
		if not fell and frames % 120 == 0 and best.cell_to_world(near_rec.cell).distance_to(lv.player_actor.global_position) > 3.0:
			# it backed off (or he was pushed): he stands by it again
			vw.teleport_player(lv.player_actor, best.cell_to_world(near_rec.cell) + Vector3(0.9, 0.3, 0.0))
	await _frames(10)
	print("     fell after %d frames (%.0f s); hp %.0f -> down; notices: %s" % [frames, frames / 60.0, hp0, str(_notices)])
	_ok("FALL", "standing unguarded among them he falls", fell)
	var ld: Dictionary = lv.last_defeat
	var f: Dictionary = ld.get("delve", {})
	print("     story: %s" % String(ld.get("text", "")))
	_ok("FALL", "the fall becomes the place's story (%s)" % String(f.get("outcome", "")), not f.is_empty() and String(ld.get("text", "")) == String(f.get("text", "")) and String(f.get("text", "")).length() > 30)
	var pos := lv.player_actor.global_position
	_ok("FALL", "he wakes outside, a step out of the mouth he went in by (%.1f m)" % Vector2(pos.x, pos.z).distance_to(m), not lv._in_dungeon and Vector2(pos.x, pos.z).distance_to(m) < 3.0)
	_ok("FALL", "the heavy blow was called in this setting", _notices.any(func(t: String) -> bool: return t.contains("heavy blow")), str(_notices))
	var sid := String(st.site_id)
	_ok("FALL", "the save keeps the fall, for him and for the place", DelveRecord.falls(save, lv.local_slot, sid) == 1 and DelveRecord.place_falls(save, sid) == 1)
	var near_id := SiteDungeonStory._near_id(st.near)
	var told := false
	for r: Dictionary in lv.session.quest_log.get_rumors(lv.local_slot):
		if String(r.get("rumor_id", "")).begins_with("delve_fall_") and int(r.get("settlement_id", 0)) == near_id:
			told = true
	_ok("FALL", "the settlement nearest the mouth tells of it (settlement %d)" % near_id, told or near_id == 0)
	var seeded := DelveLive.seed_rumours(lv.session, lv.local_slot, near_id)
	var read_told := false
	for r: Dictionary in lv.session.quest_log.get_rumors(lv.local_slot):
		if String(r.get("rumor_id", "")) == "delve_read_%s" % sid:
			read_told = true
			print("     town: %s" % String(r.get("text", "")))
	_ok("FALL", "the same settlement says how dangerous the place is (its talk's news, %d new)" % seeded, read_told or near_id == 0)
	# whoever struck him down does not wait by the door: hours have gone by, all are at their places
	var away := not is_instance_valid(best)
	_ok("FALL", "the level he fell in is put away while he lies outside", away)
	for _try in 5:                          # (the grace after a fall, or a card still up, may take the first press)
		await _press(&"interact")
		var t_in := Time.get_ticks_msec()     # held at the door while the level is built anew
		while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t_in < 180000:
			await physics_frame
		await _wait_unheld(lv, 120.0)
		await _frames(30)
		if lv._in_dungeon:
			break
		print("     not in yet: %s" % String(lv.interact_prompt()).substr(0, 90))
		await _frames(120)
	var best2: DungeonBestiary = vw.site_dungeons.state(lv.site_dungeon_slot_here()).get("bestiary", null) if lv._in_dungeon else null
	var astray: Array = []
	if best2 != null:
		for r: Dictionary in best2.occupants:
			# (one who keeps the first room may have seen him in this half second, and be a step on his way)
			if bool(r.alive) and Vector3(r.cell).distance_to(Vector3(r.home)) * DungeonBestiary.S > 3.0:
				astray.append(String(r.id))
	_ok("FALL", "gone in again by the key, he finds every one of them at its own place", best2 != null and astray.is_empty(), str(astray))
	lv.action_toggle_dungeon(true)
	await _frames(10)
	# SAVE
	var sv: Dictionary = lv.action_quick_save(true)
	await _frames(2)
	_ok("SAVE", "the journey saves", bool(sv.get("ok", false)), str(sv.get("error", "")))
	lv.request_return_to_menu()
	var on_title := await _wait_title(120.0)
	var cont: Dictionary = (_launcher.get("menu_node") as Node).call(&"trigger_continue") if on_title else {}
	var back := await _wait_valley(400.0)
	_ok("SAVE", "title -> Continue reaches the valley again", on_title and bool(cont.get("ok", false)) and back, str(cont.get("error", "")))
	if not back:
		return
	var lv2 := _lv()
	var save2 := SiteDungeonSave.of(lv2.session)
	_ok("SAVE", "the fall comes back, for him and for the place", DelveRecord.falls(save2, lv2.local_slot, sid) == 1 and DelveRecord.place_falls(save2, sid) == 1,
		str(save2.slot_state(lv2.local_slot, sid).get("delve_marks", [])))
	_ok("SAVE", "the supplies found come back (not found twice)", DelveRecord.has_supply(save2, lv2.local_slot, sid, 0))
	_ok("SAVE", "the journey keeps its setting (its journey record: a loaded session has no overrides)", String(DelveLive.setting_of(lv2.session).id) == SETTING,
		"%s; journey %s" % [str(DelveLive.setting_of(lv2.session).id), str(lv2.session.journey.get(DelveSettings.JOURNEY_KEY, ""))])


func _finish() -> void:
	var lv := _lv()
	if lv != null:
		lv.request_return_to_menu()
		await _wait_title(120.0)
	_launcher.queue_free()
	_launcher = null
	await _frames(10)
	_rm_tree(_temp_root)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
