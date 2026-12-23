extends SceneTree
## Cloud W ledger, the craft lane's gathered herbs and mushrooms (INBOX_W 09:15 ET, docs/cloud/z/OWNERS.md "One
## inventory"): a pick in the walked valley lands in the ItemLedger as goods (seen in the one inventory, weighed),
## the wise-woman's bench counts and takes them from there, and the gather sim keeps no second count.
##   BOOT     Title -> New Journey (launcher, MainMenu wizard, launch_new_world) boots the walked valley
##   GLADE    walking up to the herbalist's beds, the prompt shows and the interact key opens the glade's card; its
##            "gather" choice puts the picked herbs into the ledger (herb.* goods), the carried weight grows by them,
##            and the gather sim holds no herbs
##   FORAGE   the ledger page's forage verb (CampGatherModel.forage -> gather_forage) puts the pick into the ledger
##            as goods (src w_gather, fresh_tick, unit_kg), not into the gather sim's records, and no market good is
##            credited for it on top (one count); the gather card shows it
##   BENCH    at the wise-woman's bench the card's "You carry" is the ledger's count; the one choice brews a draught
##            and exactly 2 herbs leave the ledger (the plain forage stack first)
##   FAULT    planted: a bench that brews but leaves the herbs in the ledger is caught by the BENCH bound
##   SAVE     F5 -> brew again -> F9 gives back the ledger's herb stacks byte-exact
##   MIGRATE  an old save whose gather sim records hold picked herbs and mushrooms: F5 with them, F9 moves them into
##            the ledger once (the records are empty after); a second F5/F9 does not move them again
## Exit code = failures.
##   godot --headless --path game --script res://tests/w_ledger/test_w_ledger_herbs.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame
		await process_frame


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


func _make_launcher() -> RealmLauncher:
	var saves := _tmp_root.path_join("saves")
	var prefs := _tmp_root.path_join("prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _wizard_journey(launcher: RealmLauncher) -> LivingValley:
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return null
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	if roster.is_empty():
		return null
	var sid := int((roster[0] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bg_id := ""
	for bg: Dictionary in (gen.get("backgrounds", []) as Array):
		if String(bg.get("archetype", "")) == "history_forged":
			bg_id = String(bg["id"])
			break
	if bg_id == "":
		return null
	menu.spawn_picker.select_background(0, bg_id)
	var cfg := menu.launch_new_world()
	await _frames(4)
	if not bool(cfg.get("ok", false)):
		return null
	return launcher.active_world as LivingValley


# ------------------------------------------------------------------ player actions

func _led(lv: LivingValley) -> ItemLedger:
	return lv.session.m9_world.item_ledger


## Every herb stack the slot carries (plain forage `herbs` and the botany `herb.*`), keyed by stack key.
func _herb_rows(lv: LivingValley, f: String = "herbs") -> Dictionary:
	var out := {}
	for r: Dictionary in _led(lv).goods_rows(lv.local_slot):
		if StationCraft.is_flora_of(f, String(r["id"])):
			out[String(r["key"])] = r
	return out


func _sum(rows: Dictionary) -> int:
	var n := 0
	for k: Variant in rows:
		n += int((rows[k] as Dictionary)["count"])
	return n


## The gather sim's own records for the slot (what the old code counted herbs in).
func _sg_items(lv: LivingValley) -> Dictionary:
	var sg: Variant = lv.session.get(&"gather_sim")
	if not (sg is SgSession):
		return {}
	var rec: Variant = (sg as SgSession).ledgers_by_slot.get(lv.local_slot, {})
	return ((rec as Dictionary).get("items", {}) as Dictionary) if rec is Dictionary else {}


func _sg_flora(lv: LivingValley) -> int:
	var items := _sg_items(lv)
	var n := 0
	for id: String in StationCraft.FORAGE_FLORA:
		n += int(items.get(id, 0))
	return n


func _stand(lv: LivingValley, p: Vector3, look_at: Vector3) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	var yaw := atan2(look_at.x - p.x, look_at.z - p.z)
	lv.player_actor.rotation.y = yaw
	lv.player_actor.face_yaw = yaw
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


## Presses an input action the way the key does; `done` says whether it took (the headless viewport may not route
## the event: then the same handler the key reaches).
func _press(lv: LivingValley, action: StringName, done: Callable) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(1)
	if not bool(done.call()):
		lv._unhandled_input(ev)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(1)


func _goto_glade(lv: LivingValley) -> Dictionary:
	var gp := ValleyGroundedProps.of(lv)
	var rec: Dictionary = gp.placed.get("herbalist_glade", {})
	if rec.is_empty():
		return {"ok": false, "why": "no glade prop"}
	lv.action_close_wilderness_site(false)
	ValleyCraftStations.of(lv).close()
	await _frames(1)
	var use: Vector3 = rec["use"]
	var fp: Rect2 = rec["footprint"]
	var mid := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
	var out := Vector3(use.x - mid.x, 0.0, use.z - mid.z)
	out = out.normalized() if out.length() > 0.05 else Vector3(sin(float(rec["yaw"])), 0.0, cos(float(rec["yaw"])))
	var stand := use + out * 1.5
	stand.y = lv.world.ground_y_at(stand.x, stand.z)
	lv.world.teleport_player(lv.player_actor, stand)
	lv.player_actor.global_position = stand
	lv.player_actor.face_yaw = atan2(-out.x, -out.z)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(1)
	var prompt := lv.interact_prompt()
	await _press(lv, &"interact", func() -> bool: return lv.is_wilderness_site_open())
	return {"ok": lv.is_wilderness_site_open() and lv.wilderness_sites.active_site_id() == "herbalist_glade", "prompt": prompt}


func _site_choose(lv: LivingValley, id: String) -> Dictionary:
	for i in 12:
		var b := lv.wilderness_sites.get_action_button(i)
		if b != null and String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			lv.last_wilderness_receipt = {}
			b.pressed.emit()
			await _frames(1)
			return lv.last_wilderness_receipt
	return {"ok": false, "error": "no button " + id}


func _goto_bench(lv: LivingValley) -> bool:
	lv.action_close_wilderness_site(false)
	var econ := ValleyEconomyBinding.of(lv)
	var at: Variant = null
	for rh: Dictionary in econ.rehost_points(lv.player_actor.global_position):
		if String(rh.get("kind", "")) == "craft" and String(rh["id"]) == "bench":
			at = rh["pos"]
	if not (at is Vector3):
		return false
	var cs := ValleyCraftStations.of(lv)
	cs.close()
	await _frames(1)
	var p: Vector3 = at
	_stand(lv, p + Vector3(0.0, 0.0, 1.2), p)
	await _frames(1)
	await _press(lv, &"interact", func() -> bool: return cs.is_open())
	return cs.is_open() and cs.open_station == "bench"


func _bench_choose(lv: LivingValley, id: String) -> Dictionary:
	var cs := ValleyCraftStations.of(lv)
	var c: Control = cs.card.card() if cs.card != null else null
	for i in 24:
		var b: Button = c.call(&"choice_button_at", i) as Button if c != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			if b.disabled:
				return {"ok": false, "error": "disabled " + id}
			cs.last_result = {}
			b.pressed.emit()
			await _frames(1)
			return cs.last_result
	return {"ok": false, "error": "no button " + id}


func _carry_fact(lv: LivingValley) -> String:
	for f: Dictionary in ValleyCraftStations.of(lv).facts("bench"):
		if String(f.get("k", "")) == "You carry":
			return String(f["v"])
	return ""


## The BENCH bound: one brew of a draught took exactly `n` herbs out of the ledger and none came from elsewhere.
static func _took_exactly(before: int, after: int, n: int) -> bool:
	return after == before - n


func _quick_save(lv: LivingValley) -> bool:
	var path := lv.quick_save_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	ValleyCraftStations.of(lv).close()
	lv.action_close_wilderness_site(false)
	await _frames(1)
	await _press(lv, &"quick_save", func() -> bool: return FileAccess.file_exists(path))
	return FileAccess.file_exists(path)


func _quick_load(lv: LivingValley, loaded: Callable) -> void:
	ValleyCraftStations.of(lv).close()
	lv.action_close_wilderness_site(false)
	await _frames(1)
	await _press(lv, &"quick_load", loaded)
	await _frames(3)


# ------------------------------------------------------------------ run

func _run() -> void:
	print("== Cloud W ledger: gathered herbs and mushrooms are ItemLedger goods, from New Journey ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_ledger_herbs_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := _make_launcher()
	await _frames(3)
	var lv: LivingValley = await _wizard_journey(launcher)
	_ok("BOOT", "New Journey boots the walked valley", lv != null and lv.session != null and lv.player_actor != null)
	if lv == null:
		quit(1)
		return
	await _frames(4)
	lv.enable_autosave = false
	lv.quick_save_base = _tmp_root.path_join("herbs.rlmsav")
	await _gate_glade(lv)
	_gate_forage(lv)
	await _gate_bench(lv)
	await _gate_save(lv)
	await _gate_migrate(lv)
	ValleyCraftStations.of(lv).close()
	lv.action_close_wilderness_site(false)
	await _frames(2)
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	_rm_tree(_tmp_root)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _gate_glade(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var st := _led(lv).slot_state(slot)
	var kg0 := float(st["encumbrance_kg"])
	var h0 := _sum(_herb_rows(lv))
	var r := await _goto_glade(lv)
	_ok("GLADE", "walking up to the herbalist's beds the prompt shows and the interact key opens the glade's card",
		bool(r.get("ok", false)) and String(r.get("prompt", "")) != "", str(r))
	var g := await _site_choose(lv, "gather_herbs")
	var q := int((g.get("sim_result", {}) as Dictionary).get("gathered_qty", 0))
	var rows := _herb_rows(lv)
	_ok("GLADE", "the glade's gather choice puts the picked herbs into the ledger as goods", bool(g.get("ok", false)) and q > 0
		and _sum(rows) == h0 + q, "picked %d, ledger herbs %d -> %d %s" % [q, h0, _sum(rows), str(rows.keys())])
	var kg1 := float(_led(lv).slot_state(slot)["encumbrance_kg"])
	_ok("GLADE", "the picked herbs weigh on the carry (encumbrance grew)", kg1 > kg0 + 0.05 * float(q), "%.3f -> %.3f kg" % [kg0, kg1])
	_ok("GLADE", "the bench counts the glade's herbs (one count, from the ledger)", StationCraft.flora_count(lv.session, slot, "herbs") == _sum(rows))
	_ok("GLADE", "the gather sim holds no herbs", int(_sg_items(lv).get("herbs", 0)) == 0)
	# The one inventory (the K sheet's inventory screen) renders the ledger's commodities: the herb rows are there.
	var comms: Dictionary = _led(lv).slot_state(slot)["commodities"]
	var shown := 0
	for k: Variant in comms:
		if StationCraft.is_flora_of("herbs", String((comms[k] as Dictionary).get("id", ""))):
			shown += int((comms[k] as Dictionary)["count"])
	_ok("GLADE", "the herbs are among the one inventory's commodities", shown == _sum(rows), "%d shown" % shown)
	lv.action_close_wilderness_site(false)


func _gate_forage(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var model := CampGatherModel.new(lv.session, slot)
	var grain0 := lv.session.surfaces.goods_of(slot, &"grain")
	var picked := {}
	var all_in := true
	for _i in 6:
		var r := model.forage()
		var res: Dictionary = r.get("result", {}) if r.get("result") is Dictionary else {}
		all_in = all_in and bool(res.get("in_ledger", false))
		var id := String(res.get("item_id", ""))
		picked[id] = int(picked.get(id, 0)) + int(res.get("qty", 0))
	var in_led := true
	for id: String in picked:
		in_led = in_led and _led(lv).goods_count(slot, id) >= int(picked[id])
	_ok("FORAGE", "the forage verb puts every pick into the ledger as goods", all_in and in_led and not picked.is_empty(), str(picked))
	var marked := true
	for r: Dictionary in _led(lv).goods_rows(slot):
		if String(r["id"]) in StationCraft.FORAGE_FLORA:
			marked = marked and String(r.get("src", "")) == StationCraft.SRC_GATHER and r.has("fresh_tick") \
				and is_equal_approx(float(r["unit_kg"]), StationCraft.FLORA_UNIT_KG)
	_ok("FORAGE", "the forage stacks carry src w_gather, the tick they were picked and their weight", marked)
	_ok("FORAGE", "the gather sim's records hold none of it (no second count)", _sg_flora(lv) == 0, str(_sg_items(lv)))
	_ok("FORAGE", "no market good is credited for the pick on top (herbs are not also grain)", lv.session.surfaces.goods_of(slot, &"grain") == grain0,
		"grain %d -> %d" % [grain0, lv.session.surfaces.goods_of(slot, &"grain")])
	var card := model.gather_ledger_card()
	var items: Dictionary = card.get("items", {})
	var listed := true
	for id: String in picked:
		listed = listed and int(items.get(id, 0)) == _led(lv).goods_count(slot, id)
	_ok("FORAGE", "the gather card lists the picks from the ledger", listed, str(items))
	# The bench needs herbs: make sure the forage gave some (the plain stack the bench takes first).
	if _led(lv).goods_count(slot, "herbs") == 0:
		StationCraft.add_flora(lv.session, slot, "herbs", 1)


func _gate_bench(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var opened := await _goto_bench(lv)
	_ok("BENCH", "walking up to the wise-woman's bench the interact key opens its card", opened)
	var h0 := StationCraft.flora_count(lv.session, slot, "herbs")
	var plain0 := _led(lv).goods_count(slot, "herbs")
	var fact := _carry_fact(lv)
	_ok("BENCH", "the card's \"You carry\" is the ledger's count", fact.begins_with("%d herbs" % h0), fact)
	var s := await _bench_choose(lv, "make")
	var pot := _led(lv).get_item(slot, int(s.get("item_id", 0)))
	var h1 := StationCraft.flora_count(lv.session, slot, "herbs")
	_ok("BENCH", "the bench's one choice brews a draught from the ledger's herbs", bool(s.get("ok", false)) and pot != null
		and pot.template_kind in ["potion", "tonic", "remedy"], str(s))
	_ok("BENCH", "exactly 2 herbs left the ledger", _took_exactly(h0, h1, 2) and _sum(_herb_rows(lv)) == h1, "%d -> %d" % [h0, h1])
	_ok("BENCH", "the plain forage stack went first", _led(lv).goods_count(slot, "herbs") == maxi(0, plain0 - 2), "%d -> %d" % [plain0, _led(lv).goods_count(slot, "herbs")])
	_ok("BENCH", "the gather sim was not touched for them", _sg_flora(lv) == 0)
	# FAULT (planted): a bench that brews but leaves the herbs where they were (the old double count: the herbs
	# taken from one store while the inventory shows another). Put the taken herbs back; the BENCH bound must fail.
	if StationCraft.flora_count(lv.session, slot, "herbs") < 2:
		StationCraft.add_flora(lv.session, slot, "herbs", 2)
	var before := StationCraft.flora_count(lv.session, slot, "herbs")
	var s2 := await _bench_choose(lv, "make")
	var put_back := StationCraft.add_flora(lv.session, slot, "herbs", 2, "planted_fault")
	var after := StationCraft.flora_count(lv.session, slot, "herbs")
	_ok("FAULT", "planted: a bench that keeps the herbs in the ledger is caught by the BENCH bound",
		bool(s2.get("ok", false)) and put_back == 2 and not _took_exactly(before, after, 2), "%d -> %d" % [before, after])
	StationCraft.take_flora(lv.session, slot, "herbs", 2)   # undo the planted fault
	ValleyCraftStations.of(lv).close()


func _gate_save(lv: LivingValley) -> void:
	var slot := lv.local_slot
	StationCraft.add_flora(lv.session, slot, "herbs", 4)   # enough for one more draught after the save
	var before := RealmRng.canonical_json(_herb_rows(lv))
	var mush := RealmRng.canonical_json(_herb_rows(lv, "mushrooms"))
	var saved := await _quick_save(lv)
	_ok("SAVE", "F5 writes the quick save", saved)
	await _goto_bench(lv)
	var s := await _bench_choose(lv, "make")
	var changed := RealmRng.canonical_json(_herb_rows(lv)) != before
	await _quick_load(lv, func() -> bool: return RealmRng.canonical_json(_herb_rows(lv)) == before)
	_ok("SAVE", "F9 gives back the ledger's herb and mushroom stacks byte-exact (after a brew changed them)",
		bool(s.get("ok", false)) and changed and RealmRng.canonical_json(_herb_rows(lv)) == before
		and RealmRng.canonical_json(_herb_rows(lv, "mushrooms")) == mush, RealmRng.canonical_json(_herb_rows(lv)))
	lv.session.ensure_gather_sim(slot)
	_ok("SAVE", "after the load the gather sim still holds no flora", _sg_flora(lv) == 0, str(_sg_items(lv)))


func _gate_migrate(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var sg := lv.session.ensure_gather_sim(slot)
	var plain_h := _led(lv).goods_count(slot, "herbs")
	var plain_m := _led(lv).goods_count(slot, "mushrooms")
	# The old shape: picked flora counted in the gather sim's slot records (what an older save carries in GATH).
	var items: Dictionary = (sg.ledgers_by_slot[slot] as Dictionary)["items"]
	items["herbs"] = 5
	items["mushrooms"] = 2
	var saved := await _quick_save(lv)
	_ok("MIGRATE", "F5 writes a save whose gather records hold 5 herbs and 2 mushrooms (the old shape)", saved
		and int(_sg_items(lv).get("herbs", 0)) == 5)
	items.erase("herbs")
	items.erase("mushrooms")
	await _quick_load(lv, func() -> bool: return _led(lv).goods_count(slot, "herbs") == plain_h + 5)
	var h1 := _led(lv).goods_count(slot, "herbs")
	var m1 := _led(lv).goods_count(slot, "mushrooms")
	_ok("MIGRATE", "F9 moves the old records' herbs and mushrooms into the ledger", h1 == plain_h + 5 and m1 == plain_m + 2,
		"herbs %d -> %d, mushrooms %d -> %d" % [plain_h, h1, plain_m, m1])
	var g_st: Dictionary = lv.session._staged_gather_state
	var staged_flora := 0
	for sl_k: Variant in g_st:
		var led_v: Variant = (g_st[sl_k] as Dictionary).get("ledger", {})
		staged_flora += int(((led_v as Dictionary).get("items", {}) as Dictionary).get("herbs", 0)) if led_v is Dictionary else 0
	lv.session.ensure_gather_sim(slot)
	_ok("MIGRATE", "the gather records hold none of it after (moved, not copied)", staged_flora == 0 and _sg_flora(lv) == 0, str(_sg_items(lv)))
	var weighed := false
	for r: Dictionary in _led(lv).goods_rows(slot):
		if String(r["id"]) == "herbs":
			weighed = String(r.get("src", "")) == StationCraft.SRC_GATHER and float(r["unit_kg"]) > 0.0
	_ok("MIGRATE", "the moved herbs are ordinary forage stacks (src w_gather, they weigh)", weighed)
	var saved2 := await _quick_save(lv)
	StationCraft.take_flora(lv.session, slot, "herbs", 1)   # change something so the load must restore it
	await _quick_load(lv, func() -> bool: return _led(lv).goods_count(slot, "herbs") == h1)
	_ok("MIGRATE", "a second F5/F9 does not move them again (once)", saved2 and _led(lv).goods_count(slot, "herbs") == h1
		and _led(lv).goods_count(slot, "mushrooms") == m1, "herbs %d mushrooms %d" % [_led(lv).goods_count(slot, "herbs"), _led(lv).goods_count(slot, "mushrooms")])
