extends SceneTree
## Lane DG hamlet, end to end from New Journey through a season (docs/cloud/dg/HAMLET.md). The real launcher and world.
## The houses, beds and the hearth are the stand-in's records (ValleyWorks is another branch's; dg_works_stand_in.gd has its
## contract); the grain is put into the pack by the test. Everything else is the player's: the interact key, the card's own
## buttons, the line he writes the name on, and days that pass by the valley's own clock.
##
##   COUNT    two houses and a hearth are no place, and the card says what is missing; three are offered a name
##   NAME     proposals and a name of his own; the place is a settlement of the Chronicle, in a realm, with that name
##   NEEDS    the card says food is missing; grain from the pack goes into the store and the need is gone
##   SETTLE   within a season households come, one at a time, each told with the town they left and why
##   SEEN     by day they stand and walk out of doors, outside every wall; at night they are in
##   TALK     they say what brought them, and the place's name; the town next door has heard of the place
##   REALM    the realm's roll and levy hold it; the ground rent is paid once
##   SAVE     Save -> title -> Continue: the same place, name, people, store
##   LEAVE    the hearth taken down: they go, and it is told
## `-- --plant=NAME` breaks what one gate looks at (COUNT, NAME, NEEDS, SETTLE, SEEN, TALK, REALM, SAVE, LEAVE).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_hamlet_e2e.gd

const StandIn := preload("res://scenes/valley/dg/tests/dg_works_stand_in.gd")
const SCENE_LAUNCHER := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _root_dir := ""
var _launcher: Node = null
var _plant := ""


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


# ------------------------------------------------------------------ run

func _run() -> void:
	print("== lane DG hamlet: a place founded, settled, taxed, talked of, saved and left, from New Journey ==")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			_plant = a.get_slice("=", 1)
	_root_dir = ProjectSettings.globalize_path("user://dg_hamlet_e2e_%d" % OS.get_process_id())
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
	print("DG_HAMLET_E2E: passed=%d failed=%d" % [_passed, _failed])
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


## A level, dry spot by a road, out of the town: the middle of the place.
func _find_spot(lv: LivingValley) -> Vector3:
	var w := lv.world
	for r: float in [80.0, 95.0, 110.0, 125.0, 140.0]:
		for i in 48:
			var q := Vector2.from_angle(TAU * i / 48.0) * r
			var edge := w.road_edge_at(q.x, q.y)
			if edge < 22.0 or edge > 90.0:
				continue
			var y := w.ground_y_at(q.x, q.y)
			var ok := true
			for k in 16:
				var o := q + Vector2.from_angle(TAU * k / 16.0) * (6.0 + 6.0 * float(k % 3))
				if absf(w.ground_y_at(o.x, o.y) - y) > 1.6 or w.water_level_at(o.x, o.y) > w.ground_y_at(o.x, o.y) or w.road_edge_at(o.x, o.y) < 1.0:
					ok = false
					break
			if ok:
				return Vector3(q.x, y, q.y)
	return Vector3.INF


func _at(lv: LivingValley, c: Vector3, dx: float, dz: float) -> Vector3:
	return Vector3(c.x + dx, lv.world.ground_y_at(c.x + dx, c.z + dz), c.z + dz)


func _stand_by(lv: LivingValley, at: Vector3, back := 1.4) -> void:
	lv.world.teleport_player(lv.player_actor, _at(lv, at, 0.0, back) + Vector3(0, 0.05, 0))
	lv.player_actor.face_yaw = PI
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(3)


func _open(lv: LivingValley, hm: ValleyHamlet, fire: Vector3) -> bool:
	if hm.card_open():
		return true
	await _stand_by(lv, fire)
	await _press_interact()
	return hm.card_open()


func _press(hm: ValleyHamlet, id: String) -> bool:
	var i := hm.choice_index(id)
	var b := hm.card().choice_button_at(i) if i >= 0 else null
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await _frames(2)
	return true


func _body(hm: ValleyHamlet) -> String:
	return String(hm.card_spec(hm._card_slot, hm._card_page)["body"])


func _day(lv: LivingValley, to_hour: int) -> void:
	var now := posmod(ValleyOrientation.visible_minute(lv), 1440)
	var m := posmod(to_hour * 60 - now, 1440)
	ValleyOrientation.pass_minutes(lv, m if m > 0 else 1440)
	await _frames(2)


func _play(lv: LivingValley) -> void:
	var hm := ValleyHamlet.of(lv)
	var slot := lv.local_slot
	var s := lv.session
	var ch: Object = s.chronicle
	var fire := _find_spot(lv)
	_ok("COUNT", "there is a spot for a place", fire != Vector3.INF, str(fire))
	if fire == Vector3.INF:
		return
	s.deeds.ensure()                      # he has spoken to somebody in town before this: its people keep their own memory
	var works := StandIn.put_on(lv)
	works.call(&"add_work", slot, "hearth", fire)
	await _frames(40)
	_ok("COUNT", "a hearth alone in the grass has no card", hm.interact_candidates(fire).is_empty())
	works.call(&"add_house", slot, _at(lv, fire, -9.0, 0.0), Vector2(2.5, 2.0), true)
	works.call(&"add_house", slot, _at(lv, fire, 9.0, 1.0), Vector2(2.5, 2.0), true)
	if _plant == "COUNT":
		works.call(&"add_house", slot, _at(lv, fire, 0.0, -9.0), Vector2(2.5, 2.0), true)
	_ok("COUNT", "E at the hearth opens its card", await _open(lv, hm, fire), lv.interact_prompt())
	_ok("COUNT", "two houses are no place yet, and it says so", hm.choice_index("names") < 0 and _body(hm) == ValleyHamlet.word("count_2"), _body(hm))
	await _press(hm, "leave")
	works.call(&"add_house", slot, _at(lv, fire, 0.0, -10.0), Vector2(2.0, 2.5), true)
	await _open(lv, hm, fire)
	_ok("COUNT", "with the third it asks for a name", hm.choice_index("names") >= 0, _body(hm))

	# NAME
	var towns0 := (ch.call(&"get_settlements") as Array).size()
	await _press(hm, "names")
	var offered := hm.card_choices.map(func(c: Dictionary) -> String: return String(c["id"]))
	await _press(hm, "name_more")
	var again := hm.card_choices.map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("NAME", "four names are proposed, and four others when asked", offered.filter(func(x: String) -> bool: return x.begins_with("name:")).size() == 4 and offered != again, str(again.slice(0, 4)))
	await _press(hm, "name_own")
	var box := hm.name_box()
	_ok("NAME", "a line to write his own on", box != null)
	if box != null:
		box.edit.text = "Emberwick" if _plant != "NAME" else "x"
		box.ok_button.pressed.emit()
		await _frames(4)
	var p := hm.place(slot)
	var row := {}
	for t_v: Variant in ch.call(&"get_settlements"):
		if int((t_v as Dictionary)["id"]) == int(p.get("id", -1)):
			row = t_v
	_ok("NAME", "it is a settlement of the Chronicle with that name", (ch.call(&"get_settlements") as Array).size() == towns0 + 1 and String(row.get("name", "")) == "Emberwick", "%d towns, %s" % [towns0 + 1, str(hm.last_result)])
	if p.is_empty():
		return
	var pid := int(p["id"])
	_ok("NAME", "sworn to the realm whose land it is", int(row["owner"]) == int(p["owner"]) and String(p["owner_name"]) != "", String(p["owner_name"]))

	# NEEDS
	_ok("NEEDS", "the card says the store is thin", "food" in Array(p["needs"]) and _body(hm).contains(ValleyHamlet.word("need_food")), str(p["needs"]))
	s.surfaces.credit_goods(slot, &"grain", 12)
	hm._show("hearth", "")
	var had := s.surfaces.goods_of(slot, &"grain")
	if _plant != "NEEDS":
		await _press(hm, "give:grain:5")
		await _press(hm, "give:grain:5")
	p = hm.place(slot)
	_ok("NEEDS", "ten sacks out of the pack are in the store", s.surfaces.goods_of(slot, &"grain") == had - 10 and float(p["food"]) >= 500.0, "%.0f, %s" % [float(p["food"]), hm.last_toast])
	_ok("NEEDS", "and nothing is lacking but people", not ("food" in Array(p["needs"])) and not ("homes" in Array(p["needs"])) and not ("road" in Array(p["needs"])), str(p["needs"]))
	await _press(hm, "leave")

	# SETTLE: up to a season, day by day
	if _plant == "SETTLE":
		works.call(&"remove_kind", slot, "bed")
	var most_a_day := 0
	var known := 0
	var days := 0
	var t0 := Time.get_ticks_msec()
	while days < 90:
		await _day(lv, 10)
		days += 1
		await _wait_until(func() -> bool: return not hm._dirty, 5.0)
		p = hm.place(slot)
		var c := int(p["came"])
		most_a_day = maxi(most_a_day, c - known)
		if c > known:
			known = c
			print("  (info) day %d: %s" % [days, hm.last_toast])
		if float(p["food_days"]) < 25.0:
			hm.act(slot, ValleyHamlet.ACT_GIVE, PackedInt64Array([0, 500]))    # the player keeps the store filled
		if known >= 2 and days >= 20:
			break
	print("  (info) %d days in %.1f s" % [days, float(Time.get_ticks_msec() - t0) / 1000.0])
	_ok("SETTLE", "households have come within the season", known >= 1 and int(p["population"]) > 0, "%d came in %d days, %d people" % [known, days, int(p["population"])])
	_ok("SETTLE", "one household at a time, never more than the houses", most_a_day <= 1 and int(p["households"]) <= int(p["homes"]) + 1)
	var came := hm.told.filter(func(r: Dictionary) -> bool: return int(r["kind"]) == ValleyHamlet.EK_CAME)
	_ok("SETTLE", "each was told, with the town and the reason", came.size() == known and came.all(func(r: Dictionary) -> bool: return String(r["text"]).contains("Emberwick") and not String(r["text"]).contains("{") and String(r["text"]).contains(" out of ")),
		String((came[0] as Dictionary)["text"]) if not came.is_empty() else "")

	# SEEN
	await _day(lv, 10)
	await _stand_by(lv, fire)
	await _wait_until(func() -> bool: return not hm.people.folk.is_empty() and hm.people.folk.all(func(f: ValleyHamletPeople.Folk) -> bool: return f.walk == null), 60.0)
	if _plant == "SEEN" and not hm.people.folk.is_empty():
		hm.people.folk[0].pos = _at(lv, fire, -9.0, 0.0)
	var out := hm.people.folk.filter(func(f: ValleyHamletPeople.Folk) -> bool: return hm.people.out_of_doors(f))
	var walls := hm.people.folk.filter(func(f: ValleyHamletPeople.Folk) -> bool: return hm.people.inside_house(Vector2(f.pos.x, f.pos.z), 0.0))
	_ok("SEEN", "by day they are out, and in nobody's wall", not out.is_empty() and out.size() == hm.people.folk.size() and walls.is_empty(), "%d out, %d in a wall" % [out.size(), walls.size()])
	await _day(lv, 23)
	await _wait_until(func() -> bool: return hm.people.folk.all(func(f: ValleyHamletPeople.Folk) -> bool: return not hm.people.out_of_doors(f)), 60.0)
	_ok("SEEN", "by night they are in", not hm.people.folk.is_empty() and hm.people.talk_candidates().is_empty(), "%d still out" % hm.people.talk_candidates().size())

	# TALK
	await _day(lv, 10)
	await _stand_by(lv, fire)
	await _wait_until(func() -> bool: return hm.people.folk.any(func(f: ValleyHamletPeople.Folk) -> bool: return f.age != "child" and f.walk == null and hm.people.out_of_doors(f)), 60.0)
	var who: ValleyHamletPeople.Folk = null
	for f: ValleyHamletPeople.Folk in hm.people.folk:
		var alone := hm.people.folk.all(func(o: ValleyHamletPeople.Folk) -> bool: return o == f or o.pos.distance_to(f.pos) > 3.0)
		if f.age != "child" and f.walk == null and (alone or who == null):
			who = f
			if alone:
				break
	var said := ""
	var offers := []
	if who != null:
		await _stand_by(lv, who.pos, 1.2)
		await _press_interact()
		var talk := ValleyTalk.of(lv)
		await _wait_until(func() -> bool: return talk.is_open(), 5.0)
		_ok("TALK", "E speaks with them", talk.is_open() and hm.people.by_key(talk.talking_key) != null, "%s: %s" % [who.full_name, talk.talking_key])
		who = hm.people.by_key(talk.talking_key) if hm.people.by_key(talk.talking_key) != null else who
		var ans := talk._scene_choice("hamlet:why" if _plant != "TALK" else "farewell")
		offers = (hm.people.decorate_talk(talk, {"menu": [], "lines": []}, talk.talking, true)["menu"] as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
		said = String(((ans.get("lines", [{}]) as Array)[0] as Dictionary).get("text", "")) if not (ans.get("lines", []) as Array).is_empty() else ""
		talk.close()
		await _frames(4)
	_ok("TALK", "he can ask how they live, and a grown one why they came", offers == (["hamlet:life"] if who != null and who.age == "child" else ["hamlet:why", "hamlet:life"]), str(offers))
	_ok("TALK", "they say what brought them", who != null and said != "" and said == ValleyHamlet.why("say", who.reason, {"town": who.from_name, "place": "Emberwick"}), said)
	var st: Object = s.get(&"deeds").get(&"store")
	var heard := 0
	for ev_v: Variant in (st.get(&"events") as Dictionary).values() if st.get(&"events") is Dictionary else (st.get(&"events") as Array):
		var ev: Dictionary = ev_v
		if str(ev.get("kind", "")) in ["PlaceFounded", "HouseholdCame", "107", "108"]:
			var pl: Dictionary = (st.get(&"places") as Dictionary).get(int(ev.get("place", 0)) if ev.get("place", 0) is int else 0, {})
			if str(pl.get("name", "")) == "Emberwick":
				heard += 1
	_ok("TALK", "the town next door has heard of it by name", heard > 0, "%d pieces of news" % heard)

	# REALM
	p = hm.place(slot)
	var in_roll := false
	for r_v: Variant in ch.call(&"get_realms"):
		if int((r_v as Dictionary)["id"]) == int(p["owner"]):
			in_roll = int((r_v as Dictionary)["settlements"]) > 0
	_ok("REALM", "the levy counts its people", in_roll and float(p["levy_cp"]) > 0.0, "%.1f coppers a month from %d" % [float(p["levy_cp"]), int(p["population"])])
	var due := hm.rent_due(slot)
	var purse := s.surfaces.coin_of(slot)
	await _open(lv, hm, fire)
	var pressed := await _press(hm, "rent") if _plant != "REALM" else false
	_ok("REALM", "the ground rent is paid, and once", pressed and due > 0 and s.surfaces.coin_of(slot) == purse + due and hm.rent_due(slot) == 0, "%d coppers" % due)
	await _press(hm, "folk")
	_ok("REALM", "the card names who lives there", _body(hm).contains(hm.family_words(int(((p["people"] as Array)[0] as Dictionary)["id"]))), _body(hm).left(160))
	await _press(hm, "back")
	await _press(hm, "leave")

	# SAVE
	hm.tell_news(slot)
	var before := _sum(hm, slot)
	var sv: Dictionary = lv.action_quick_save(true)
	_ok("SAVE", "Save Journey", bool(sv.get("ok", false)), str(sv.get("error", "")))
	lv.request_return_to_menu()
	var back := await _wait_until(func() -> bool: return _world() == null, 120.0)
	await _frames(6)
	var cont: Dictionary = _menu().call(&"trigger_continue") if (back and _menu() != null) else {"ok": false}
	var ready := await _wait_until(_valley_ready, 300.0)
	_ok("SAVE", "Continue", bool(cont.get("ok", false)) and ready, str(cont.get("error", "")))
	if not ready:
		return
	lv = _world()
	var works2 := StandIn.put_on(lv)
	for k: StringName in [&"_works", &"_buildings"]:
		works2.set(k, (_kept[k] as Dictionary).duplicate(true)) if _kept.has(k) else null
	hm = ValleyHamlet.of(lv)
	if _plant == "SAVE":
		hm.state.clear()
	await _frames(40)
	var after := _sum(hm, slot)
	_ok("SAVE", "the place, its people, its store and what was told are as they were", after == before, "%s vs %s" % [after, before])

	# LEAVE
	works2.call(&"remove_kind", slot, "hearth" if _plant != "LEAVE" else "roof")
	hm._dirty = true
	days = 0
	while days < 40 and int(hm.place(slot).get("population", 0)) > 0:
		await _day(lv, 10)
		days += 1
		await _wait_until(func() -> bool: return not hm._dirty, 5.0)
	var left := hm.told.filter(func(r: Dictionary) -> bool: return int(r["kind"]) == ValleyHamlet.EK_LEFT)
	_ok("LEAVE", "without a fire they go, and it is told", int(hm.place(slot).get("population", -1)) == 0 and not left.is_empty(), "%d days: %s" % [days, String((left.back() as Dictionary)["text"]) if not left.is_empty() else ""])
	_ok("LEAVE", "and nobody is left standing there", hm.people.folk.is_empty() or await _wait_until(func() -> bool: return hm.people.folk.is_empty(), 5.0))


var _kept: Dictionary = {}


func _sum(hm: ValleyHamlet, slot: int) -> String:
	var w := hm.host.get_node_or_null("ValleyWorks")
	if w != null and w.get(&"_works") is Dictionary:
		_kept = {&"_works": (w.get(&"_works") as Dictionary).duplicate(true), &"_buildings": (w.get(&"_buildings") as Dictionary).duplicate(true)}
	var p := hm.place(slot)
	if p.is_empty():
		return "none"
	return "%s|%d|%d|%d|%.1f|%s|%s" % [p["name"], int(p["id"]) & 0xFFFFFFFF, int(p["population"]), int(p["homes"]), float(p["food"]),
		str((p["people"] as Array).map(func(h: Dictionary) -> String: return "%d %s" % [int(h["id"]) & 0xFFFFFFFF, h["reason"]])), RealmRng.canonical_json(hm.capture_slot(slot))]
