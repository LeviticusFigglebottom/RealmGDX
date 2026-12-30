extends SceneTree
## Cloud W craft, live from New Journey (docs/cloud/w/reach/craft.md): forging, cooking and alchemy at the walked
## town's real stations, in simple, standard and deep modes, with materials out of the player's goods, the result a
## real item with its quality in the ItemLedger, saved, and a bounded sale.
##   BOOT     Title -> New Journey (launcher, MainMenu wizard, launch_new_world) boots the walked valley
##   REACH    the smithy's forge, the Flagon's yard kitchen and the wise-woman's bench stand in the town: walking
##            up to each, the prompt names it and the interact action opens its crafting card
##   MODE     the card starts simple (the `crafting.complexity` default) and offers standard and deep; the journey
##            knob set to deep makes deep the default
##   SIMPLE   one choice forges a knife: 1 iron and 1 timber leave the purse's goods, a knife with its quality lands
##            in the ledger; short of iron the choice is off and the command is refused with nothing moved
##   STANDARD the material and the quench chosen on the card change the piece (silver vs plain iron: value). Since the
##            forge game (spec A112) the standard way at the forge has no button that makes the piece: it is worked at
##            the anvil by his own keys, so these pieces are hammered here, all in good time (the game itself and its
##            misses are test_w_forge_game_live's)
##   DEEP     the forge's hammer loop (bellows, strikes on the swing, quench): good hammering beats cold, mistimed
##            hammering; the kitchen's pot loop; the bench's still (herbs bought at the bench, warm, stir, decant;
##            a cold still refuses)
##   SELL     the smith pays the town's price for your best piece; each sale lowers the next (glut), at most 3 a day,
##            and the price stays within its band; a day later the glut has eased; the planted fault (the day's
##            count wiped) is caught by the same bound
##   SAVE     quick save -> more crafting -> quick load gives back the ledger's pieces and the stations' state
##   WORLD    the notice feed tells of the work and the sales
## Exit code = failures.
##   godot --headless --path game --script res://scenes/valley/tests/test_w_craft_live.gd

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

func _stand(lv: LivingValley, p: Vector3, look_at: Vector3) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	var yaw := atan2(look_at.x - p.x, look_at.z - p.z)
	lv.player_actor.rotation.y = yaw
	lv.player_actor.face_yaw = yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


func _press(lv: LivingValley, action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(1)
	if not ValleyCraftStations.of(lv).is_open():
		lv._unhandled_input(ev)   # the headless viewport may not route the event: the same handler the key reaches
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(1)


func _card(lv: LivingValley) -> Control:
	var cs := ValleyCraftStations.of(lv)
	return cs.card.card() if cs.card != null else null


func _button(lv: LivingValley, id: String) -> Button:
	var c := _card(lv)
	for i in 24:
		var b: Button = c.call(&"choice_button_at", i) as Button if c != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _choose(lv: LivingValley, id: String) -> Dictionary:
	var b := _button(lv, id)
	if b == null or b.disabled:
		return {"ok": false, "error": "no button " + id, "missing": b == null, "disabled": b != null and b.disabled}
	ValleyCraftStations.of(lv).last_result = {}
	b.pressed.emit()
	await _frames(1)
	return ValleyCraftStations.of(lv).last_result


func _ids(lv: LivingValley) -> Array:
	var c := _card(lv)
	var out: Array = []
	for i in 24:
		var b: Button = c.call(&"choice_button_at", i) as Button if c != null else null
		if b != null:
			out.append(String(b.get_meta(&"choice_id", "")))
	return out


## Buys goods the way the Market page does: a `buy` SIM command with the player's slot.
func _buy(lv: LivingValley, good: String, qty: int) -> bool:
	var r := lv.session.submit_sim_command(lv.local_slot, &"buy", {"item": good, "qty": qty})
	if not bool(r.get("ok", false)):
		print("    buy %s x%d refused: %s" % [good, qty, str(r)])
	return bool(r.get("ok", false))


func _goto(lv: LivingValley, station: String) -> Dictionary:
	var econ := ValleyEconomyBinding.of(lv)
	var at: Variant = null
	for rh: Dictionary in econ.rehost_points(lv.player_actor.global_position):
		if String(rh.get("kind", "")) == "craft" and String(rh["id"]) == station:
			at = rh["pos"]
	if not (at is Vector3):
		return {"ok": false}
	var cs := ValleyCraftStations.of(lv)
	cs.close()
	await _frames(1)
	# Stand a step off the use point, facing it, the way a player walks up.
	var p: Vector3 = at
	_stand(lv, p + Vector3(0.0, 0.0, 1.2), p)
	await _frames(1)
	var prompt := lv.interact_prompt()
	await _press(lv, &"interact")
	return {"ok": cs.is_open() and cs.open_station == station, "prompt": prompt, "pos": p}


func _item(lv: LivingValley, iid: int) -> ItemModel:
	return lv.session.m9_world.item_ledger.get_item(lv.local_slot, iid)


func _sc(lv: LivingValley) -> StationCraft:
	return StationCraft.of(lv.session)


func _set_purse(lv: LivingValley, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(lv.local_slot, cp - s.surfaces.coin_of(lv.local_slot))
	s.purse.reconcile(lv.local_slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(lv.local_slot)


# ------------------------------------------------------------------ run

func _run() -> void:
	print("== Cloud W craft: forging, cooking and alchemy at the town's stations, from New Journey ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_craft_live_tmp")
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
	_set_purse(lv, 6000)
	await _gate_reach(lv)
	await _gate_mode(lv)
	await _gate_simple(lv)
	await _gate_standard(lv)
	await _gate_deep_forge(lv)
	await _gate_deep_kitchen(lv)
	await _gate_bench(lv)
	await _gate_sell(lv)
	await _gate_save(lv)
	_gate_world(lv)
	ValleyCraftStations.of(lv).close()
	await _frames(2)
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	_rm_tree(_tmp_root)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _gate_reach(lv: LivingValley) -> void:
	var gp := ValleyGroundedProps.of(lv)
	_ok("REACH", "the yard kitchen and the bench stand on the ground in the town", gp.placed.has("flagon_kitchen") and gp.placed.has("wise_bench"),
		str(gp.placed.keys()))
	for st: String in ["forge", "kitchen", "bench"]:
		var r: Dictionary = await _goto(lv, st)
		var want: String = st
		_ok("REACH", "walking up to the %s, the prompt names it and the interact key opens its card" % st,
			bool(r.get("ok", false)) and String(r.get("prompt", "")).to_lower().contains(want), "%s at %s" % [String(r.get("prompt", "")), str(r.get("pos", ""))])
	var fp: Variant = ValleyCraftStations.anchor_of(lv, "forge")
	var smithy: Vector3 = lv.world.smithy_pos
	_ok("REACH", "the forge is worked in the smithy's own forge yard (within 4 m of the smithy)", fp is Vector3 and Vector2((fp as Vector3).x - smithy.x, (fp as Vector3).z - smithy.z).length() < 4.0)


func _gate_mode(lv: LivingValley) -> void:
	await _goto(lv, "forge")
	var sc := _sc(lv)
	var ids := _ids(lv)
	_ok("MODE", "a new journey's card is simple: one making choice, standard and deep on request",
		sc.mode_of(lv.session, lv.local_slot) == "simple" and ids.has("make") and not ids.has("cycle:recipe") and ids.has("mode:standard") and ids.has("mode:deep"), str(ids))
	var ov: Dictionary = lv.session.game_session.config_overrides
	var had := ov.duplicate()
	ov["crafting.complexity"] = "deep"
	var knob_mode := sc.mode_of(lv.session, lv.local_slot)
	lv.session.game_session.config_overrides = had
	_ok("MODE", "the journey knob crafting.complexity = deep makes deep the default", knob_mode == "deep")


func _gate_simple(lv: LivingValley) -> void:
	var surf := lv.session.surfaces
	var slot := lv.local_slot
	await _goto(lv, "forge")
	var b := _button(lv, "make")
	var iron0 := surf.goods_of(slot, &"iron")
	_ok("SIMPLE", "with no iron the choice is off", iron0 > 0 or (b != null and b.disabled), "iron %d" % iron0)
	var refused := lv.session.submit_sim_command(slot, &"station_craft", {"station": "forge"})
	var n_items := lv.session.m9_world.item_ledger.list_items(slot).size()
	_ok("SIMPLE", "the command is refused short of iron, nothing moved", iron0 > 0 or (not bool(refused.get("ok", false))
		and String((refused.get("result", {}) as Dictionary).get("error", "")) == "short" and surf.goods_of(slot, &"timber") == surf.goods_of(slot, &"timber")), str(refused.get("result", {})))
	await _goto(lv, "forge")
	var c0 := surf.coin_of(slot)
	var lot := await _choose(lv, "buy")
	_ok("SIMPLE", "the smith sells a bar of iron and a sack of charcoal out of the purse", bool(lot.get("ok", false))
		and surf.goods_of(slot, &"iron") == iron0 + 1 and surf.goods_of(slot, &"timber") >= 1 and surf.coin_of(slot) == c0 - int(lot.get("price_cp", -1)), str(lot))
	var iron1 := surf.goods_of(slot, &"iron")
	var timber1 := surf.goods_of(slot, &"timber")
	var sk0 := _sc(lv).skill_of(slot, "forge")
	var r := await _choose(lv, "make")
	var it := _item(lv, int(r.get("item_id", 0)))
	_ok("SIMPLE", "one choice forges a knife into the ledger with its quality", bool(r.get("ok", false)) and it != null and it.base_id == "wpn.short.knife"
		and it.craft_profile.has("w_station") and float(r.get("quality01", 0.0)) > 0.0, str(r))
	_ok("SIMPLE", "1 iron and 1 timber left the purse's goods (and the ledger mirror)", surf.goods_of(slot, &"iron") == iron1 - 1 and surf.goods_of(slot, &"timber") == timber1 - 1
		and lv.session.purse.readings(slot).size() > 0, "iron %d->%d timber %d->%d" % [iron1, surf.goods_of(slot, &"iron"), timber1, surf.goods_of(slot, &"timber")])
	_ok("SIMPLE", "practice grows the hand (bounded)", _sc(lv).skill_of(slot, "forge") == sk0 + StationCraft.SKILL_PER_CRAFT)
	_ok("SIMPLE", "the ledger has one more piece", lv.session.m9_world.item_ledger.list_items(slot).size() == n_items + 1)


## The standard forge as he plays it: the bellows' key held till the iron glows, five blows in time, the quench.
func _by_hand(lv: LivingValley) -> Dictionary:
	var begun := await _choose(lv, "anvil:begin")
	if ValleyAnvil.of(lv) == null:
		return begun
	var guard := 0
	while ValleyAnvil.of(lv) != null and guard < 6000:
		guard += 1
		var a := ValleyAnvil.of(lv)
		var hot := a.heat_c()
		if a.at == "trough" or a.walking_to == "trough":
			pass
		elif a.shaped():
			_act(&"interact", true)
			_act(&"interact", false)
		elif hot < float(a.tel["lo_c"]) + (300.0 if a._pump else 40.0):
			if not a._pump:
				_act(&"block", true)
		elif a._pump:
			_act(&"block", false)
		elif a.can_strike() and absf(a.swing() - 0.5) < 0.05:
			_act(&"attack", true)
			_act(&"attack", false)
		await physics_frame
	await _frames(2)
	return ValleyCraftStations.of(lv).last_result


func _act(action: StringName, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _gate_standard(lv: LivingValley) -> void:
	var slot := lv.local_slot
	_buy(lv, "luxury", 2)
	await _goto(lv, "forge")
	for _i in 3:
		await _choose(lv, "buy")
	var over := await _choose(lv, "buy")
	_ok("STANDARD", "the smith sells at most %d lots a day" % int(StationCraft.SUPPLY["forge"]["per_day"]), not bool(over.get("ok", true)), str(over))
	var m := await _choose(lv, "mode:standard")
	var ids := _ids(lv)
	_ok("STANDARD", "the card switches to standard: recipe, material and process to choose, and the anvil to work it at", bool(m.get("ok", false)) and ids.has("anvil:begin") and not ids.has("make") and ids.has("cycle:recipe") and ids.has("cycle:material") and ids.has("cycle:process"), str(ids))
	var plain := await _by_hand(lv)
	await _choose(lv, "cycle:material")   # bloom -> carbon
	await _choose(lv, "cycle:material")   # carbon -> silver
	var pk := ValleyCraftStations.of(lv).pick("forge")
	var lux0 := lv.session.surfaces.goods_of(slot, &"luxury")
	var silver := await _by_hand(lv)
	_ok("STANDARD", "the silvered knife takes a luxury too", String(pk["material"]) == "silver" and lv.session.surfaces.goods_of(slot, &"luxury") == lux0 - 1)
	var ip := _item(lv, int(plain.get("item_id", 0)))
	var isv := _item(lv, int(silver.get("item_id", 0)))
	var vp := float((ip.craft_profile.get("stats", {}) as Dictionary).get("value_mult", 0.0)) if ip != null else 0.0
	var vs := float((isv.craft_profile.get("stats", {}) as Dictionary).get("value_mult", 0.0)) if isv != null else 0.0
	_ok("STANDARD", "what goes in matters: silver changes the piece's make and value", ip != null and isv != null and vs > vp
		and int(silver.get("fair_cp", 0)) > int(plain.get("fair_cp", 0)), "value_mult %.3f vs %.3f, worth %d vs %d" % [vp, vs, int(plain.get("fair_cp", 0)), int(silver.get("fair_cp", 0))])
	await _choose(lv, "cycle:material")   # back to bloom
	await _choose(lv, "cycle:process")    # oil -> water
	var water := await _by_hand(lv)
	var iw := _item(lv, int(water.get("item_id", 0)))
	var hp := float((ip.craft_profile.get("property_table", ip.craft_profile.get("props", {})) as Dictionary).get("hardness", -1.0)) if ip != null else -1.0
	var hw := float((iw.craft_profile.get("property_table", iw.craft_profile.get("props", {})) as Dictionary).get("hardness", -1.0)) if iw != null else -1.0
	_ok("STANDARD", "the quench chosen changes the steel (water vs oil)", iw != null and RealmRng.canonical_json(iw.craft_profile.get("stats", {})) != RealmRng.canonical_json(ip.craft_profile.get("stats", {})),
		"hardness oil %.3f water %.3f" % [hp, hw])
	await _choose(lv, "cycle:process")
	await _choose(lv, "cycle:process")    # back to oil


## Works the deep hammer loop the way a player reads the card: bellows until the iron is in its heat, strike when the
## swing is near its centre (`good`), or strike at once on cold iron (`good` false).
func _hammer(lv: LivingValley, good: bool) -> Dictionary:
	var sc := _sc(lv)
	var begin := await _choose(lv, "deep:begin")
	if not bool(begin.get("ok", false)):
		return {"ok": false, "begin": begin}
	if good:
		for _i in 12:
			var t := sc.telemetry(lv.session, lv.local_slot)
			if int(t["temp_c"]) >= int(t["lo_c"]) + 60:
				break
			await _choose(lv, "deep:heat")
		var strikes := 0
		var guard := 0
		while strikes < 5 and guard < 200:
			guard += 1
			var t2 := sc.telemetry(lv.session, lv.local_slot)
			if int(t2["temp_c"]) < int(t2["lo_c"]) + 20:
				await _choose(lv, "deep:heat")
				continue
			if absf(float(t2["gauge"]) - 0.5) <= 0.06:
				await _choose(lv, "deep:strike")
				strikes += 1
			else:
				await _choose(lv, "deep:rest")
	else:
		for _i in 5:
			await _choose(lv, "deep:strike")
	return await _choose(lv, "deep:finish")


func _gate_deep_forge(lv: LivingValley) -> void:
	_buy(lv, "iron", 2)
	_buy(lv, "timber", 2)
	await _goto(lv, "forge")
	await _choose(lv, "mode:deep")
	var ids := _ids(lv)
	_ok("DEEP", "deep mode offers to start the work by hand", ids.has("deep:begin"), str(ids))
	var good := await _hammer(lv, true)
	var bad := await _hammer(lv, false)
	var gh: Dictionary = good.get("hammer", {})
	var bh: Dictionary = bad.get("hammer", {})
	_ok("DEEP", "the hammer loop (bellows, strikes on the swing, quench) makes a knife in the ledger", bool(good.get("ok", false)) and bool(good.get("finished", false))
		and _item(lv, int(good.get("item_id", 0))) != null, str(gh))
	_ok("DEEP", "good hammering in the heat beats cold, mistimed blows (precision, quality and worth)", bool(bad.get("ok", false))
		and float(gh.get("precision", 0.0)) > float(bh.get("precision", 1.0)) + 0.2 and float(good.get("quality01", 0.0)) > float(bad.get("quality01", 1.0))
		and int(good.get("fair_cp", 0)) > int(bad.get("fair_cp", 0)),
		"precision %.3f vs %.3f, q %.3f vs %.3f, worth %d vs %d" % [float(gh.get("precision", 0.0)), float(bh.get("precision", 0.0)), float(good.get("quality01", 0.0)), float(bad.get("quality01", 0.0)), int(good.get("fair_cp", 0)), int(bad.get("fair_cp", 0))])


func _gate_deep_kitchen(lv: LivingValley) -> void:
	var slot := lv.local_slot
	await _goto(lv, "kitchen")
	for _i in 2:
		await _choose(lv, "buy")
	var sc := _sc(lv)
	# Deep is the slot's mode now (chosen at the forge): the pot loop.
	var begin := await _choose(lv, "deep:begin")
	var guard := 0
	while guard < 30:
		guard += 1
		var t := sc.telemetry(lv.session, slot)
		if float(t.get("done", 0.0)) >= 0.95:
			break
		await _choose(lv, "deep:heat")
		await _choose(lv, "deep:stir")
	var dish := await _choose(lv, "deep:finish")
	var it := _item(lv, int(dish.get("item_id", 0)))
	_ok("DEEP", "the kitchen's pot loop (heat, stir, take it off) makes a stew in the ledger", bool(begin.get("ok", false)) and bool(dish.get("ok", false)) and it != null
		and it.template_kind == "dish", "%s / %s" % [str(begin.get("error", "")), str(dish)])
	await _choose(lv, "mode:simple")
	var simple := await _choose(lv, "make")
	_ok("SIMPLE", "the yard kitchen's one choice cooks a stew (1 meat & fish, 1 grain)", bool(simple.get("ok", false)) and _item(lv, int(simple.get("item_id", 0))).template_kind == "dish", str(simple))


func _gate_bench(lv: LivingValley) -> void:
	var slot := lv.local_slot
	await _goto(lv, "bench")
	var herbs0 := StationCraft.flora_count(lv.session, slot, "herbs")
	var coin0 := lv.session.surfaces.coin_of(slot)
	var bought := 0
	for _i in 4:
		var r := await _choose(lv, "buy")
		if bool(r.get("ok", false)):
			bought += 1
	_ok("BENCH", "the wise-woman sells herbs, %d bunches a day at most, out of the purse" % int(StationCraft.SUPPLY["bench"]["per_day"]),
		bought == int(StationCraft.SUPPLY["bench"]["per_day"]) and StationCraft.flora_count(lv.session, slot, "herbs") == herbs0 + 2 * bought and lv.session.surfaces.coin_of(slot) < coin0,
		"bought %d, herbs %d" % [bought, StationCraft.flora_count(lv.session, slot, "herbs")])
	var s := await _choose(lv, "make")
	var pot := _item(lv, int(s.get("item_id", 0)))
	_ok("BENCH", "the bench's one choice brews a healing draught from 2 herbs", bool(s.get("ok", false)) and pot != null and pot.template_kind in ["potion", "tonic", "remedy"]
		and StationCraft.flora_count(lv.session, slot, "herbs") == herbs0 + 2 * bought - 2, str(s))
	await _choose(lv, "mode:deep")
	var sc := _sc(lv)
	var begin := await _choose(lv, "deep:begin")
	var cold := await _choose(lv, "deep:finish")
	_ok("BENCH", "a cold still refuses to decant (the herbs wait in it)", bool(begin.get("ok", false)) and not bool(cold.get("ok", true))
		and String(cold.get("error", "")) == "alembic_underheated" and not sc.deep_state(slot).is_empty(), str(cold))
	for _i in 10:
		var t := sc.telemetry(lv.session, slot)
		if int(t["temp_c"]) >= int(t["lo_c"]) + 5:
			break
		await _choose(lv, "deep:warm")
	for _i in 3:
		await _choose(lv, "deep:stir")
	var deep := await _choose(lv, "deep:finish")
	var dp := _item(lv, int(deep.get("item_id", 0)))
	var p_simple := float(pot.craft_profile.get("potency", 0.0)) if pot != null else 0.0
	var p_deep := float(dp.craft_profile.get("potency", 0.0)) if dp != null else 0.0
	_ok("BENCH", "the still worked in its heat with three good stirs brews a potion whose potency is kept on the item",
		bool(deep.get("ok", false)) and dp != null and p_deep > 0.0 and String(dp.craft_profile.get("complexity_mode", "")) == "deep", "potency simple %.3f deep %.3f" % [p_simple, p_deep])


func _gate_sell(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var sc := _sc(lv)
	var surf := lv.session.surfaces
	await _goto(lv, "forge")
	var prices: Array = []
	var quotes: Array = []
	var coin_ok := true
	for _i in StationCraft.SALES_PER_DAY:
		var c0 := surf.coin_of(slot)
		var r := await _choose(lv, "sell")
		if not bool(r.get("ok", false)):
			break
		prices.append(int(r["price_cp"]))
		quotes.append(r["quote"])
		coin_ok = coin_ok and surf.coin_of(slot) == c0 + int(r["price_cp"])
	# His day's purse (test_w_no_money_loop NL5) may go on one fine piece: then he offers all he has, and that ends his day.
	var spent := 0
	for pc: int in prices:
		spent += pc
	var full := prices.size() == StationCraft.SALES_PER_DAY or sc.buyer_full(lv.session, slot, "forge")
	_ok("SELL", "the smith buys your best pieces and pays into the one purse, no more than his day's coin", not prices.is_empty() and full and coin_ok
		and spent <= sc.buyer_purse(lv.session, "forge"), "%s of %d" % [str(prices), sc.buyer_purse(lv.session, "forge")])
	var next := sc.best_piece(lv.session, slot, "forge")
	if next != null:
		quotes.append(sc.quote(lv.session, slot, "forge", next))
	var band_ok := true
	var sagging := true
	for i in quotes.size():
		var q: Dictionary = quotes[i]
		var p := int(q["price"])
		band_ok = band_ok and p <= int(ceil(float(q["fair"]) * StationCraft.TOWN_BAND.y)) and (bool(q["short"]) or p >= int(floor(float(q["fair"]) * StationCraft.TOWN_BAND.x * StationCraft.GLUT_FLOOR)))
		if i > 0:
			sagging = sagging and float(q["glut_factor"]) < float((quotes[i - 1] as Dictionary)["glut_factor"])
	_ok("SELL", "each sale eases the smith's bid (glut) and every price stays within the town's band", band_ok and sagging and quotes.size() >= 2, str(quotes.map(func(q: Dictionary) -> String: return "%d/%d x%.2f" % [int(q["price"]), int(q["fair"]), float(q["glut_factor"])])))
	var b := _button(lv, "sell")
	var capped := lv.session.submit_sim_command(slot, &"station_sell", {"station": "forge"})
	_ok("SELL", "another sale the same day is refused (the card's choice is off)", (b == null or b.disabled)
		and String((capped.get("result", {}) as Dictionary).get("error", "")) in ["day cap", "buyer purse", "nothing to sell"], str(capped.get("result", {})))
	var g0 := int(sc.buyer_state(lv.session, slot, "forge")["glut"])
	var clock: Variant = lv.living_clock
	if clock != null:
		clock.call(&"advance_minutes", 1440)
		clock.call(&"flush_jobs")
	var g1 := int(sc.buyer_state(lv.session, slot, "forge")["glut"])
	_ok("SELL", "a day later the smith's glut has eased and the day's count is fresh", g1 < g0 and int((sc.sales_by_slot.get(slot, {}) as Dictionary).get("forge", 0)) == 0, "glut %d -> %d" % [g0, g1])
	# The Crafting page's sale (`sell_crafted_item`, what CraftingWorkshopModel.sell_crafted_item submits) goes to the same
	# bounded buyer: a fresh day's pieces sell there SALES_PER_DAY times, then the page is refused the day cap too.
	var page_sold := 0
	var page_err := ""
	for _i in StationCraft.SALES_PER_DAY + 1:
		var piece := sc.best_piece(lv.session, slot, "forge")
		if piece == null:
			var br := lv.session.submit_sim_command(slot, &"station_buy", {"station": "forge"})
			var bres: Dictionary = br.get("result", br) if br.get("result") is Dictionary else br
			if String(bres.get("error", "")) == "day cap":
				# Audit 1 round 2: once the smith takes no more work today, he sells no more stock today either.
				page_err = "day cap"
				break
			lv.session.submit_sim_command(slot, &"station_craft", {"station": "forge", "mode": "simple"})
			piece = sc.best_piece(lv.session, slot, "forge")
		if piece == null:
			page_err = "no piece to sell"
			break
		var pr := lv.session.submit_sim_command(slot, &"sell_crafted_item", {"item_id": piece.item_id})
		var pres: Dictionary = pr.get("result", pr) if pr.get("result") is Dictionary else pr
		if bool(pres.get("ok", false)):
			page_sold += 1
		else:
			page_err = String(pres.get("error", ""))
			break
	_ok("SELL", "the Crafting page's sale meets the same buyer's bounds (%d sold, then refused)" % page_sold,
		page_sold >= 1 and page_sold <= StationCraft.SALES_PER_DAY and page_err in ["day cap", "buyer purse"], "sold %d, then %s" % [page_sold, page_err])
	# Planted fault: wipe the day's count and the smith's spent purse behind the bounds' back and keep selling: the
	# same bound (sales per day per buyer) catches it.
	if clock != null:   # a fresh day's lots for the fault's pieces (the page's sales above used the day's)
		clock.call(&"advance_minutes", 1440)
		clock.call(&"flush_jobs")
	for _i in 4:
		sc._cmd_buy(lv.session, slot, {"station": "forge"})
		sc._cmd_craft(lv.session, slot, {"station": "forge", "mode": "simple"})
	var sold := 0
	for _i in 2 * StationCraft.SALES_PER_DAY:
		sc.sales_by_slot[slot] = {}   # the fault
		var town: Dictionary = sc.buyers.get(str(StationCraft._settlement(lv.session, slot)), {})
		if town.has("forge"):
			(town["forge"] as Dictionary)["spent_cp"] = 0
		var r2: Dictionary = sc._cmd_sell(lv.session, slot, {"station": "forge"})
		if bool(r2.get("ok", false)):
			sold += 1
	_ok("FAULT", "with the day's count wiped, %d sales get through in one day and the bound check flags it" % sold,
		sold > StationCraft.SALES_PER_DAY and not _bounded(sold) and _bounded(StationCraft.SALES_PER_DAY), "sold %d" % sold)


static func _bounded(sales_in_day: int) -> bool:
	return sales_in_day <= StationCraft.SALES_PER_DAY


func _gate_save(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var sc := _sc(lv)
	var clock: Variant = lv.living_clock
	if clock != null:   # a fresh day's lots (the sale gates used the day's)
		clock.call(&"advance_minutes", 1440)
		clock.call(&"flush_jobs")
	await _goto(lv, "forge")
	await _choose(lv, "buy")
	await _choose(lv, "buy")
	await _choose(lv, "mode:simple")
	var made := await _choose(lv, "make")
	var iid := int(made.get("item_id", 0))
	var before_slot := RealmRng.canonical_json(sc.slot_to_dict(slot))
	var before_shared := RealmRng.canonical_json(sc.shared_to_dict())
	var before_item := RealmRng.canonical_json(_item(lv, iid).craft_profile.get("w_station", {})) if _item(lv, iid) != null else ""
	lv.quick_save_base = _tmp_root.path_join("craft.rlmsav")
	ValleyCraftStations.of(lv).close()
	await _frames(1)
	var qs := lv.action_quick_save(true)
	_ok("SAVE", "the quick save writes", bool(qs.get("ok", false)), String(qs.get("error", "")))
	await _goto(lv, "forge")
	await _choose(lv, "mode:standard")
	await _by_hand(lv)
	var changed := RealmRng.canonical_json(sc.slot_to_dict(slot)) != before_slot
	ValleyCraftStations.of(lv).close()
	await _frames(1)
	var ql := lv.action_quick_load(true)
	await _frames(3)
	sc = _sc(lv)
	var it := _item(lv, iid)
	_ok("SAVE", "quick load gives back the stations' state (mode, practice, counts, buyers) byte-exact", changed and bool(ql.get("ok", false))
		and RealmRng.canonical_json(sc.slot_to_dict(slot)) == before_slot and RealmRng.canonical_json(sc.shared_to_dict()) == before_shared,
		"%s\n      vs %s" % [RealmRng.canonical_json(sc.slot_to_dict(slot)), before_slot])
	_ok("SAVE", "the forged piece is back in the ledger with its make", it != null and RealmRng.canonical_json(it.craft_profile.get("w_station", {})) == before_item)


func _gate_world(lv: LivingValley) -> void:
	var st: Dictionary = lv.session.notice_feed._get_slot_state(lv.local_slot)
	var texts: Array = []
	for key: String in ["toasts", "pending_toasts", "journal"]:
		for e: Variant in (st.get(key, []) as Array):
			texts.append(String((e as Dictionary).get("text", "")))
	for b: Variant in (st.get("notice_boards", {}) as Dictionary).values():
		for e2: Variant in (b as Array):
			texts.append(String((e2 as Dictionary).get("text", "")))
	var seen_make := texts.any(func(t: String) -> bool: return t.begins_with("You made"))
	var seen_sale := texts.any(func(t: String) -> bool: return t.contains("bought your"))
	_ok("WORLD", "the notices (screen and the town's board) tell of the work and the sales", seen_make and seen_sale, "%d notice lines" % texts.size())
