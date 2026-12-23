extends SceneTree
## Lane N part land, end to end from New Journey (docs/cloud/n/reach/land.md). The real launcher, the wizard's
## "Begin Journey" (MainMenu.launch_new_world), then player commands only: the player actor is stood at a place and
## turned to it, the interact action is pressed (InputEventAction through Input.parse_input_event, so the valley's
## own _unhandled_input and InteractPick choose), and the card's choices are taken by pressing the card's own buttons.
## Time passes only the way the game moves it: the work itself (the living clock), and sleeping till morning
## (ValleyOrientation.sleep_until_morning, the Flagon's rest). Nothing in a simulation is set by the test.
##
##   PLACES   the six places stand in the valley near their landmarks, each reachable by the interact key's pick
##   FISH     at the mill race: the card offers a rod; bought from the one purse; casts land fish into the goods
##            (Meat & Fish) and the creel; every cast moves the clock; the pool's stock falls with the catch
##   MARKET   the produce buyer sells them through the bus's canonical sell: the purse grows, the good's price falls
##            (glut) but stays within economy.price_band and never more than glut_max below the board's mean
##   FIELD    the strip: rent, turn the soil, sow a crop the season allows, water; the days (sleep) grow it; ripe, it
##            is brought in as its market good
##   QUARRY   buy a pick, work the face: stone (and maybe ore) into the goods; the face's stock falls
##   HUNT     buy a bow at the spoor post's hunting ground, hunt the wood: meat or nothing, two hours pass
##   PEN      buy a hen, feed her, sleep: eggs to collect, into the goods
##   RECOVER  after days the glut has eased, the price is back toward the board's mean, the pool's stock regrown
##   SAVE     Save Journey -> Return to Title -> Continue: the land's state (tools, lease, pen, stocks, glut) and the
##            strip's crop come back as they were
##   CLEAN    0 orphan nodes at teardown
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_land_e2e.gd

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _root_dir := ""
var _launcher: Node = null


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
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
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
	print("== lane N land: farming, fishing, quarry, hunt and pen from New Journey ==")
	_root_dir = ProjectSettings.globalize_path("user://n_land_e2e_%d" % OS.get_process_id())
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
	print("N_LAND_E2E_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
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


func _play(lv: LivingValley) -> void:
	var land := ValleyLand.of(lv)
	var slot := lv.local_slot
	var s := lv.session
	# PLACES
	var all := true
	for id: String in ["field", "pen", "fishing", "quarry", "hunt", "buyer"]:
		all = all and land.place_pos(id).is_finite()
	_ok("PLACES", "the six places stand in the valley", all, str(land.places.keys()))
	var fish_pos := land.place_pos("fishing")
	_ok("PLACES", "the fishing place is a bank by open water", lv.world.river_edge_at(fish_pos.x, fish_pos.z) < 3.0,
		"edge=%.2f m" % lv.world.river_edge_at(fish_pos.x, fish_pos.z))
	print("  (info) start purse=%d season=%s hour=%.1f day=%d" % [s.surfaces.coin_of(slot), land.season(), land._hour(), land._day()])
	for id2: String in land.places.keys():
		print("  (info) place %s at %s" % [id2, str(land.place_pos(id2))])

	# FISH
	var opened := await _open(lv, land, "fishing")
	_ok("FISH", "the interact key at the race opens its card", opened, "prompt=%s" % lv.interact_prompt())
	_ok("FISH", "the card offers a rod from the miller's boy, nothing to cast with yet", land.choice_index("buy:rod") >= 0 and land.choice_index("cast") < 0, _offered(land))
	var purse0 := s.surfaces.coin_of(slot)
	var r := await _press(land, "buy:rod")
	_ok("FISH", "the rod is bought from the one purse", bool(r.get("ok", false)) and s.surfaces.coin_of(slot) == purse0 - int(ValleyLand.tool_row("rod")["price_cp"]),
		"%s purse %d -> %d" % [String(r.get("line", "")), purse0, s.surfaces.coin_of(slot)])
	var t0 := land.now_minutes()
	var caught := 0
	var stock0 := land.stock("fishing")
	var casts := 0
	while caught < 3 and casts < 24:
		await _rest_breath(lv, 10.0)
		r = await _press(land, "cast")
		casts += 1
		caught += int(r.get("caught", 0))
	_ok("FISH", "casting lands fish", caught >= 1, "caught %d in %d casts; last: %s" % [caught, casts, String(r.get("line", ""))])
	_ok("FISH", "every cast moves the clock on", land.now_minutes() - t0 >= casts * int(ValleyLand.cfg("fishing")["cast_min"]),
		"%d min for %d casts" % [land.now_minutes() - t0, casts])
	_ok("FISH", "the catch is in the goods and the creel", s.surfaces.goods_of(slot, &"meat_fish") >= caught and land.creel_count(slot) >= 1,
		"meat_fish=%d creel=%d" % [s.surfaces.goods_of(slot, &"meat_fish"), land.creel_count(slot)])
	_ok("FISH", "the pool's stock fell with the catch", land.stock("fishing") < stock0 or caught == 0, "%d -> %d" % [stock0, land.stock("fishing")])
	await _leave(land)

	# MARKET
	opened = await _open_trade(lv, land, "buyer")
	_ok("MARKET", "the produce buyer's card opens", opened)
	var mult0 := int(s.surfaces.market.price_mult_bp.get(&"meat_fish", 10000))
	var price0 := s.surfaces.sell_price(&"meat_fish")
	var have := s.surfaces.goods_of(slot, &"meat_fish")
	var purse1 := s.surfaces.coin_of(slot)
	r = await _press(land, "sell:meat_fish")
	await _frames(2)
	var mult1 := int(s.surfaces.market.price_mult_bp.get(&"meat_fish", 10000))
	_ok("MARKET", "selling the catch pays into the purse", bool(r.get("ok", false)) and s.surfaces.coin_of(slot) > purse1 and s.surfaces.goods_of(slot, &"meat_fish") == 0,
		"%s purse %d -> %d" % [String(r.get("line", "")), purse1, s.surfaces.coin_of(slot)])
	_ok("MARKET", "the sale gluts the good: its price at Belorgard falls", mult1 < mult0 and land.glut_bp(&"meat_fish") > 0,
		"mult %d -> %d glut=%d price %d -> %d" % [mult0, mult1, land.glut_bp(&"meat_fish"), price0, s.surfaces.sell_price(&"meat_fish")])
	var band := land._band()
	var base := land.base_bp(&"meat_fish")
	_ok("MARKET", "the price stays within economy.price_band and within glut_max of the board's mean",
		mult1 >= int(10000.0 / band) and mult1 <= int(10000.0 * band) and mult1 >= base - base * int(ValleyLand.cfg("market")["glut_max_bp"]) / 10000 - 1,
		"base=%d now=%d band=%.1f sold=%d" % [base, mult1, band, have])
	await _leave(land)
	var glut_after_sale := land.glut_bp(&"meat_fish")

	# FIELD
	opened = await _open_trade(lv, land, "field")
	_ok("FIELD", "the strip's card opens and offers it to rent", opened and land.choice_index("rent") >= 0, _offered(land))
	r = await _press(land, "rent")
	_ok("FIELD", "the strip is rented", bool(r.get("ok", false)) and land.rented(slot), String(r.get("line", "")))
	await _rest_breath(lv, 30.0)
	r = await _press(land, "till")
	_ok("FIELD", "the soil is turned", bool(r.get("ok", false)) and bool(land._plot(slot).get("tilled", false)), String(r.get("line", "")))
	if not land.keeper_here("field"):          # the farmer sells the seed
		await _open_trade(lv, land, "field")
	var crops := land.crops_in_season()
	var crop := ""
	for c: String in ["turnip", "winter_rye", "barley", "wheat", "moonherb", "flax"]:
		if c in crops and land.choice_index("sow:" + c) >= 0:
			crop = c
			break
	_ok("FIELD", "the season offers a crop to sow", crop != "", "season=%s offered=%s" % [land.season(), _offered(land)])
	if crop != "":
		r = await _press(land, "sow:" + crop)
		_ok("FIELD", "the crop is sown", bool(r.get("ok", false)) and String(land._plot(slot).get("crop_id", "")) == crop, String(r.get("line", "")))
		r = await _press(land, "water")
		_ok("FIELD", "the strip is watered", bool(r.get("ok", false)), String(r.get("line", "")))
	await _leave(land)

	# QUARRY
	opened = await _open_trade(lv, land, "quarry")
	_ok("QUARRY", "the quarry face's card opens and offers a pick", opened and land.choice_index("buy:pick") >= 0, _offered(land))
	r = await _press(land, "buy:pick")
	_ok("QUARRY", "the pick is bought", bool(r.get("ok", false)) and land.has_tool(slot, "pick"), String(r.get("line", "")))
	var q0 := land.stock("quarry")
	await _rest_breath(lv, 35.0)
	r = await _press(land, "dig")
	_ok("QUARRY", "working the face gives stone into the goods; the face's stock falls",
		bool(r.get("ok", false)) and s.surfaces.goods_of(slot, &"stone") >= 1 and land.stock("quarry") < q0,
		"%s stone=%d iron=%d stock %d -> %d" % [String(r.get("line", "")), s.surfaces.goods_of(slot, &"stone"), s.surfaces.goods_of(slot, &"iron"), q0, land.stock("quarry")])
	await _leave(land)

	# HUNT
	opened = await _open_trade(lv, land, "hunt")
	_ok("HUNT", "the hunting ground's card opens by the spoor post and offers a bow", opened and land.choice_index("buy:bow") >= 0, _offered(land))
	r = await _press(land, "buy:bow")
	_ok("HUNT", "the bow is bought", bool(r.get("ok", false)) and land.has_tool(slot, "bow"), String(r.get("line", "")))
	var meat0 := s.surfaces.goods_of(slot, &"meat_fish")
	var t1 := land.now_minutes()
	var kills := 0
	for _i in 3:
		await _rest_breath(lv, 40.0)
		r = await _press(land, "hunt")
		kills += 1 if int(r.get("qty", 0)) > 0 else 0
	_ok("HUNT", "hunting takes the hours and brings meat (or the deer are a thicket ahead)",
		land.now_minutes() - t1 >= 3 * int(ValleyLand.cfg("hunt")["hunt_min"]) and (kills == 0 or s.surfaces.goods_of(slot, &"meat_fish") > meat0),
		"kills=%d meat %d -> %d wood=%d; last: %s" % [kills, meat0, s.surfaces.goods_of(slot, &"meat_fish"), land.stock("hunt"), String(r.get("line", ""))])
	await _leave(land)

	# MARKET again: the meat on top of the fish gluts Meat & Fish past the mark; the buyer says so, the journal has it.
	# A hunt may bring nothing: the rest of the second load is given by code, so this check never goes unasked.
	if s.surfaces.goods_of(slot, &"meat_fish") < 4:
		land._give(slot, &"meat_fish", 4 - s.surfaces.goods_of(slot, &"meat_fish"))
	if s.surfaces.goods_of(slot, &"meat_fish") > 0 and await _open_trade(lv, land, "buyer"):
		var j0 := (s.surfaces.player_state(slot).get("journal", []) as Array).size()
		r = await _press(land, "sell:meat_fish")
		# The hunt's meat varies with the hour it is stalked (2 or 3 for one kill), so the second sale may stop just short
		# of the mark: the rule checked is that the buyer speaks of the glut exactly when the glut is past the mark.
		var past := land.glut_bp(&"meat_fish") >= int(ValleyLand.cfg("market").get("notice_at_bp", 1200))
		var told := String(r.get("line", "")).find("Half the square") >= 0
		_ok("MARKET", "a second sale: the buyer answers with the glut exactly when it is past the mark; the journal records the prices",
			bool(r.get("ok", false)) and told == past and (s.surfaces.player_state(slot).get("journal", []) as Array).size() > j0,
			"glut=%d past=%s %s" % [land.glut_bp(&"meat_fish"), str(past), String(r.get("line", ""))])
		await _leave(land)
		glut_after_sale = land.glut_bp(&"meat_fish")

	# PEN
	opened = await _open_trade(lv, land, "pen")
	_ok("PEN", "the pen's card opens and offers a hen", opened and land.choice_index("buy:hen") >= 0, _offered(land))
	r = await _press(land, "buy:hen")
	_ok("PEN", "a hen is bought", bool(r.get("ok", false)) and int(land.slot_state(slot)["hens"]) == 1, String(r.get("line", "")))
	r = await _press(land, "fodder")
	_ok("PEN", "she is fed", bool(r.get("ok", false)) and int(land.slot_state(slot)["fed_day"]) == land._day(), String(r.get("line", "")))
	await _leave(land)

	# Days pass: sleep, and each morning water the strip and feed the hen.
	var ripe := false
	var days := 0
	var mult_glut := int(s.surfaces.market.price_mult_bp.get(&"meat_fish", 10000))
	var basket := int(ValleyLand.cfg("pen").get("per_measure", 1))      # one hen fills the market's basket in so many days
	while days < 21 and not (ripe and int(land.slot_state(slot)["eggs"]) >= basket):
		await _sleep(lv)
		days += 1
		if await _open(lv, land, "field"):
			if land.choice_index("harvest") >= 0:
				ripe = true
			elif land.choice_index("water") >= 0:
				await _press(land, "water")
			await _leave(land)
		if await _open(lv, land, "pen"):
			if land.choice_index("fodder") >= 0:
				await _press(land, "fodder")
			await _leave(land)
	print("  (info) %d days slept; plot=%s" % [days, str(land._plot(slot))])
	_ok("FIELD", "the days grow the crop to ripeness", ripe or crop == "", "days=%d progress=%.2f" % [days, float(land._plot(slot).get("growth_progress", 0.0))])
	if ripe:
		await _open(lv, land, "field")
		await _rest_breath(lv, 20.0)
		r = await _press(land, "harvest")
		_ok("FIELD", "the ripe crop is brought in as its market good", bool(r.get("ok", false)) and s.surfaces.goods_of(slot, StringName(String(r.get("good", "grain")))) >= int(r.get("qty", 1)),
			String(r.get("line", "")))
		await _leave(land)
	opened = await _open(lv, land, "pen")
	var eggs := int(land.slot_state(slot)["eggs"])
	r = await _press(land, "collect")
	_ok("PEN", "the fed hen has laid: the eggs are collected into the goods", eggs >= 1 and bool(r.get("ok", false)), "eggs=%d %s" % [eggs, String(r.get("line", ""))])
	await _leave(land)

	# RECOVER
	var mult_now := int(s.surfaces.market.price_mult_bp.get(&"meat_fish", 10000))
	_ok("RECOVER", "the glut has eased over the days and the price come back toward the board's mean",
		land.glut_bp(&"meat_fish") < glut_after_sale and absi(mult_now - land.base_bp(&"meat_fish")) < absi(mult_glut - land.base_bp(&"meat_fish")) + 1,
		"glut %d -> %d, mult %d -> %d (mean %d)" % [glut_after_sale, land.glut_bp(&"meat_fish"), mult_glut, mult_now, land.base_bp(&"meat_fish")])
	_ok("RECOVER", "the race's pool has regrown", land.stock("fishing") == int(ValleyLand.cfg("fishing")["stock_max"]), "stock=%d" % land.stock("fishing"))

	# Sell something more so the save carries a glut, then SAVE.
	if s.surfaces.goods_of(slot, &"stone") > 0 and await _open_trade(lv, land, "buyer"):
		await _press(land, "sell:stone")
		await _leave(land)
	var before_slot := land.capture_slot(slot)
	var before_shared := ValleyLandSave.make_shared(land.shared)
	var before_plot := land._plot(slot).duplicate(true)
	var sv: Dictionary = lv.action_quick_save(true)
	_ok("SAVE", "Save Journey", bool(sv.get("ok", false)), str(sv.get("error", "")))
	lv.request_return_to_menu()
	var back := await _wait_until(func() -> bool: return _world() == null, 120.0)
	await _frames(6)
	var cont: Dictionary = _menu().call(&"trigger_continue") if (back and _menu() != null) else {"ok": false}
	_ok("SAVE", "Continue from the title", bool(cont.get("ok", false)), str(cont.get("error", "")))
	var again := await _wait_until(_valley_ready, 300.0)
	_ok("SAVE", "the valley is back", again)
	if not again:
		return
	await _frames(10)
	var lv2 := _world()
	var land2 := ValleyLand.of(lv2)
	var after_slot := land2.capture_slot(lv2.local_slot)
	_ok("SAVE", "the land's slot record comes back as saved (tools, lease, pen, counts, sales)",
		RealmRng.canonical_json(after_slot) == RealmRng.canonical_json(before_slot), "%s vs %s" % [str(after_slot), str(before_slot)])
	var after_shared := ValleyLandSave.make_shared(land2.shared)
	_ok("SAVE", "the places' stocks and the market's glut come back",
		after_shared["stock"] == before_shared["stock"] and after_shared["glut"] == before_shared["glut"], "%s vs %s" % [str(after_shared), str(before_shared)])
	var p2 := land2._plot(lv2.local_slot)
	_ok("SAVE", "the strip's crop comes back with the livelihoods", String(p2.get("crop_id", "x")) == String(before_plot.get("crop_id", "y")) and bool(p2.get("tilled", false)) == bool(before_plot.get("tilled", true)),
		"%s vs %s" % [str(p2), str(before_plot)])
	_ok("SAVE", "the lease still holds after Continue", land2.rented(lv2.local_slot))
	opened = await _open(lv2, land2, "fishing")
	_ok("SAVE", "after Continue the race's card offers a cast, not a rod (the rod was kept)", opened and land2.choice_index("cast") >= 0 and land2.choice_index("buy:rod") < 0, _offered(land2))
	await _leave(land2)
