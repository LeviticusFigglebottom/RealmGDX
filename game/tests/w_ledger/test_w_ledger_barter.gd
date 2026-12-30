extends SceneTree
## Cloud W ledger, T B5 barter goods (INBOX_W 09:15 ET): the goods a player barters at the theme's places are
## ItemLedger goods stacks (src "t_theme"), not a second count in ThemeSitesLedger. Driven as the player would:
## Title -> New Journey -> the second theme's Setting button -> Begin (button presses); E at the barter ring
## (InputEventAction through the viewport), the card's buttons, I for the inventory, F5/F9 for quick save/load.
##   B1  the newcomer pack is in the ledger: ledger goods (src t_theme) by the theme's good ids, carried == ledger
##       count + the fraction kept for part-units; nothing of it in ThemeSitesLedger; it weighs on the body
##   B2  E at the ring opens the card; its first button trades a hide: the ledger's hides fall by one, the blade's
##       worth arrives (whole units in the ledger, the rest as a fraction under one unit); trade_history stays put
##   B3  I opens the one inventory: the bartered goods are on the K sheet's bag, the counts the ledger holds
##   B4  F5 then F9: the goods come back from the ledger's own chunk, the fraction from PLYR theme_sites
##   B5  trade back: the card's second button gives flint for hide; the hides come back up in the ledger
##   B6  an old save (PLYR theme_sites schema 1, `inventory`: good index -> float) loaded through a real file: the
##       goods are in the ledger after the load, once (a second save/load does not add them again), lossless
##   B7  planted fault: a second copy of the goods kept beside the ledger is caught by the one-place gate
##   godot --headless --path game --script res://tests/w_ledger/test_w_ledger_barter.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _tmp_root := ""
var u = null


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _press(action: StringName) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await _frames(2)
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


func _walk_to(v: LivingValley, s: Dictionary) -> void:
	# Stands the player just outside the site's footprint, facing it (test placement, as test_b5_second_theme_journey).
	var c: Vector3 = s.pos
	var half: Vector2 = s.half
	var at := Vector3(c.x, 0.0, c.z + half.y + 1.2)
	at.y = v.world.ground_y_at(at.x, at.z) + 0.1
	v.player_actor.global_position = at
	v.player_actor.face_yaw = PI
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(2)


static func _led_of(sess: Object) -> ItemLedger:
	var w: Variant = sess.get(&"m9_world") if sess != null else null
	return (w as Object).get(&"item_ledger") as ItemLedger if w is Object else null


## The one-place gate: every good the slot carries is the ledger's count plus a fraction under one unit, and
## ThemeSitesLedger holds no count of its own beside it.
static func _one_place(tsl: ThemeSitesLedger, led: ItemLedger, slot: int) -> Array:
	var bad: Array = []
	if led == null:
		return ["no ledger"]
	var st: Dictionary = tsl.slots.get(slot, {})
	for k: String in ["inventory", "pending"]:
		if st.has(k):
			bad.append("theme_sites keeps %s" % k)
	var fr: Dictionary = st.get("fraction", {})
	for i in 8:
		var id := tsl._good_id(i)
		if id == "":
			continue
		var f := float(fr.get(str(i), 0.0))
		var want := float(led.goods_count(slot, id)) + f
		if f < 0.0 or f >= 1.0 or absf(tsl.carried_idx(slot, i) - want) > 0.0001:
			bad.append("%s: carried %.3f, ledger %d + %.3f" % [id, tsl.carried_idx(slot, i), led.goods_count(slot, id), f])
	return bad


static func _t_rows(led: ItemLedger, slot: int) -> Array:
	return led.goods_rows(slot).filter(func(r: Dictionary) -> bool: return String(r.get("src", "")) == ThemeSitesLedger.GOODS_SRC)


func _go() -> void:
	u = U.new("w_ledger_barter")
	_tmp_root = OS.get_user_data_dir().path_join("w_ledger_barter")
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("prefs"))
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if id != ThemeData.DEFAULT_ID and ThemeData.normalize(id) == id and DataRoot.load_json("themes/%s/economy/exchange.json" % id) is Dictionary:
			theme_id = id
			break
	u.check(theme_id != "", "a data theme that barters ships", ThemeRegistry.data_theme_ids())

	# Title -> New Journey -> Setting row -> Begin
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = _tmp_root.path_join("saves")
	launcher.prefs_dir = _tmp_root.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.start_new_game_flow(1)
	menu.set_wizard_step(MainMenu.STEP_REALM)
	await _frames(2)
	var btn := menu.find_child("ThemeSelectButton_%s" % theme_id, true, false) as Button
	var offered := btn != null      # the page is made anew when the setting changes, its button with it
	if offered:
		btn.pressed.emit()
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	menu.select_experience("")
	var launch: Dictionary = menu.launch_new_world()
	await _frames(6)
	for _i in 20:
		await physics_frame
	var v := launcher.active_world as LivingValley
	u.check(offered and bool(launch.get("ok", false)) and v != null and v.session != null and ThemeData.active_id() == theme_id,
		"New Journey in '%s' opens the walked valley" % theme_id, [offered, launch.get("ok"), launch.get("error", ""), v != null, ThemeData.active_id()])
	if v == null or v.session == null:
		quit(u.finish())
		return
	var slot: int = v.local_slot
	var tsl := ThemeSitesLedger.of(v.session)
	var led := _led_of(v.session)

	# B1: the newcomer pack is in the ledger
	var start: Dictionary = ThemeSitesLedger.exchange_rule().get("pack", {})
	var _seed := tsl.carried_list(slot)   # the first ask gives the pack (the valley's own first look may have asked before)
	var pack_ok := led != null and not start.is_empty()
	for gid: Variant in start:
		pack_ok = pack_ok and led.goods_count(slot, String(gid)) == int(start[gid])
	var rows := _t_rows(led, slot) if led != null else []
	var kg_rows := 0.0
	for r: Dictionary in rows:
		kg_rows += float(r.count) * float(r.unit_kg)
	var kg_after := float(led.slot_state(slot).get("encumbrance_kg", 0.0)) if led != null else 0.0
	u.check(pack_ok and rows.size() == start.size(), "B1: the newcomer pack is ledger goods by the theme's ids (src %s): %s" % [ThemeSitesLedger.GOODS_SRC, str(rows.map(func(r: Dictionary) -> String: return "%s x%d" % [r.id, r.count]))], start)
	u.check(_one_place(tsl, led, slot).is_empty(), "B1: one place: carried == ledger + fraction, no count kept in theme_sites", _one_place(tsl, led, slot))
	# Laid down and taken up again: the body is lighter by just what the pack weighs.
	for r: Dictionary in rows:
		tsl.take_good(slot, String(r.id), float(r.count))
	var kg_before := float(led.slot_state(slot).get("encumbrance_kg", 0.0)) if led != null else 0.0
	for r: Dictionary in rows:
		tsl.give_good(slot, String(r.id), float(r.count))
	var kg_again := float(led.slot_state(slot).get("encumbrance_kg", 0.0)) if led != null else 0.0
	u.check(kg_rows > 0.0 and absf((kg_after - kg_before) - kg_rows) < 0.001 and absf(kg_again - kg_after) < 0.001, "B1: the pack weighs on the body (+%.2f kg)" % (kg_after - kg_before), [kg_before, kg_after, kg_rows])

	# B2: E at the ring, the card's first button
	var ts := v.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
	var ring := ts.site("barter_ring") if ts != null else {}
	var give := String(((ThemeSitesLedger.exchange_rule().get("offers", []) as Array)[0] as Dictionary).get("give", ""))
	var take := String(((ThemeSitesLedger.exchange_rule().get("offers", []) as Array)[0] as Dictionary).get("take", ""))
	var g0 := led.goods_count(slot, give)
	var t0 := tsl.carried(slot, take)
	var hist0: int = (tsl.slot_state(slot)["trade_history"] as Array).size()
	await _walk_to(v, ring)
	await _press(&"interact")
	var card := ts.card() if ts != null else null
	var b0 := card.choice_button_at(0) if card != null and card.is_open() else null
	u.check(b0 != null and not b0.disabled, "B2: E at the ring opens the barter card")
	if b0 != null:
		b0.pressed.emit()
	await _frames(2)
	var t1 := tsl.carried(slot, take)
	var fr1 := float((tsl.slot_state(slot).get("fraction", {}) as Dictionary).get(str(tsl.good_index(take)), 0.0))
	# Whole goods change hands: as many as the trade says were given (`offers` say the least of it).
	var gave := float((ts.last_result.get("given", {}) as Dictionary).get("qty", 0.0))
	u.check(bool(ts.last_result.get("ok", false)) and gave >= 1.0 and gave == floorf(gave) and led.goods_count(slot, give) == g0 - int(gave) and t1 > t0
		and absf(t1 - (float(led.goods_count(slot, take)) + fr1)) < 0.0001 and (tsl.slot_state(slot)["trade_history"] as Array).size() == hist0 + 1,
		"B2: the trade moved ledger goods: %s %d -> %d, %s %.2f -> %.2f (%d whole in the ledger + %.2f)" % [give, g0, led.goods_count(slot, give), take, t0, t1, led.goods_count(slot, take), fr1], ts.last_result)
	u.check(_one_place(tsl, led, slot).is_empty(), "B2: still one place after the trade", _one_place(tsl, led, slot))
	if card != null:
		card.dismiss()
	await _frames(2)

	# B3: I opens the one inventory
	await _press(&"open_inventory")
	var host = v.hud_orchestrator.screens_host if v.hud_orchestrator != null else null
	var inv = host.inventory_screen if host != null else null
	var socks: Dictionary = inv.get("_sockets") if inv != null else {}
	var shown := {}
	for r: Dictionary in _t_rows(led, slot):
		var k: Variant = socks.get("goods:" + String(r.id))
		if k != null:
			shown[String(r.id)] = int((k as Object).get(&"count"))
	var sheet_ok := not shown.is_empty()
	for r: Dictionary in _t_rows(led, slot):
		sheet_ok = sheet_ok and int(shown.get(String(r.id), -1)) == led.goods_count(slot, String(r.id))
	u.check(host != null and host.is_open() and host.active_screen_id() == &"inventory" and sheet_ok,
		"B3: I shows the bartered goods in the one inventory: %s" % str(shown))
	await _press(&"open_inventory")
	if host != null and host.is_open():
		await _press(&"ui_cancel")

	# B4: F5 / F9
	var before := {}
	for i in 8:
		before[i] = tsl.carried_idx(slot, i)
	var ledger_before := led.goods_rows(slot).duplicate(true)
	await _press(&"quick_save")
	await _frames(4)
	# spend some goods after the save, so the load must give them back
	tsl.settle_buy(slot, 40)
	await _press(&"quick_load")
	await _frames(10)
	led = _led_of(v.session)
	tsl = ThemeSitesLedger.of(v.session)
	var same := true
	for i in 8:
		same = same and absf(tsl.carried_idx(slot, i) - float(before[i])) < 0.0001
	u.check(FileAccess.file_exists(v.quick_save_path()) and same and led != null and led.goods_rows(slot) == ledger_before,
		"B4: F5 then F9 gives the goods back from the ledger (%s %d, %s %.2f)" % [give, led.goods_count(slot, give) if led != null else -1, take, tsl.carried(slot, take)])
	u.check(_one_place(tsl, led, slot).is_empty(), "B4: one place after the load", _one_place(tsl, led, slot))

	# B5: trade back (the keeper's second offer gives hide)
	var give2 := String(((ThemeSitesLedger.exchange_rule().get("offers", []) as Array)[1] as Dictionary).get("give", ""))
	var take2 := String(((ThemeSitesLedger.exchange_rule().get("offers", []) as Array)[1] as Dictionary).get("take", ""))
	var h0 := tsl.carried(slot, take2)
	var f0 := led.goods_count(slot, give2)
	ts = v.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites   # F9 rebuilt the world: the places are new nodes
	u.check(ts != null, "B5: the theme's places stand again after F9")
	if ts == null:
		quit(u.finish())
		return
	await _walk_to(v, ts.site("barter_ring"))
	await _press(&"interact")
	card = ts.card()
	var b1 := card.choice_button_at(1) if card != null and card.is_open() else null
	if b1 != null:
		b1.pressed.emit()
	await _frames(2)
	# Whole goods change hands (cloud T): as many flints go as one whole hide costs, and the ledger moves by what the deal says.
	var gave2 := int((ts.last_result.get("given", {}) as Dictionary).get("qty", 0))
	var got := float((ts.last_result.get("received", {}) as Dictionary).get("qty", 0.0))
	u.check(take2 == give and b1 != null and bool(ts.last_result.get("ok", false)) and absf(tsl.carried(slot, take2) - h0 - got) < 0.0001 and got >= 1.0 and gave2 >= 1 and led.goods_count(slot, give2) == f0 - gave2,
		"B5: trading back: %s %.2f -> %.2f, %s %d -> %d in the ledger" % [take2, h0, tsl.carried(slot, take2), give2, f0, led.goods_count(slot, give2)], ts.last_result)
	if card != null:
		card.dismiss()
	await _frames(2)

	# B6: an old save, through real files
	var p1 := _tmp_root.path_join("saves/w_barter_old.rsav")
	var p2 := _tmp_root.path_join("saves/w_barter_mig.rsav")
	var vs2 := ValleySession.new()
	var lr2: Dictionary = vs2.load_valley(v.quick_save_path())
	var led2 := _led_of(vs2)
	var tsl2 := ThemeSitesLedger.of(vs2)
	# the shape of a save from before the ledger: no t_theme goods in LDGR, PLYR theme_sites schema 1 `inventory`
	for r: Dictionary in _t_rows(led2, slot):
		led2.take_goods(slot, String(r.id), int(r.count))
	var hide_i := tsl2.good_index("mammoth_hide")
	var obs_i := tsl2.good_index("obsidian")
	var old_payload := {"schema_version": 1, "inventory": {str(hide_i): 2.5, str(obs_i): 1.25}, "trade_history": [{"tick": 3}], "seeded": true}
	var fr2: Dictionary = tsl2.from_dict(slot, old_payload)
	var sv2: Dictionary = vs2.save_valley(p1)
	vs2.release()
	var vs3 := ValleySession.new()
	var lr3: Dictionary = vs3.load_valley(p1)
	var led3 := _led_of(vs3)
	var tsl3 := ThemeSitesLedger.of(vs3)
	var had_pending: bool = (tsl3.slots.get(slot, {}) as Dictionary).has("pending")
	var hide3 := tsl3.carried(slot, "mammoth_hide")
	var obs3 := tsl3.carried(slot, "obsidian")
	u.check(bool(lr2.get("ok", false)) and bool(fr2.get("ok", false)) and bool(sv2.get("ok", false)) and bool(lr3.get("ok", false)) and had_pending
		and led3 != null and led3.goods_count(slot, "mammoth_hide") == 2 and led3.goods_count(slot, "obsidian") == 1
		and absf(hide3 - 2.5) < 0.0001 and absf(obs3 - 1.25) < 0.0001 and (tsl3.slot_state(slot)["trade_history"] as Array).size() == 1,
		"B6: an old save's barter goods are in the ledger after the load (hide %d + %.2f, obsidian %d + %.2f)" % [led3.goods_count(slot, "mammoth_hide") if led3 != null else -1, hide3 - 2.0, led3.goods_count(slot, "obsidian") if led3 != null else -1, obs3 - 1.0], [lr2.get("error", ""), sv2.get("error", ""), lr3.get("error", "")])
	var td3: Dictionary = tsl3.to_dict(slot)
	u.check(_one_place(tsl3, led3, slot).is_empty() and not td3.has("inventory") and int(td3.schema_version) == ThemeSitesLedger.SCHEMA_VERSION,
		"B6: the old store is gone after the move (theme_sites saves %s)" % str(td3.keys()), _one_place(tsl3, led3, slot))
	var sv3: Dictionary = vs3.save_valley(p2)
	vs3.release()
	var vs4 := ValleySession.new()
	var lr4: Dictionary = vs4.load_valley(p2)
	var led4 := _led_of(vs4)
	var tsl4 := ThemeSitesLedger.of(vs4)
	u.check(bool(sv3.get("ok", false)) and bool(lr4.get("ok", false)) and led4 != null and led4.goods_count(slot, "mammoth_hide") == 2
		and absf(tsl4.carried(slot, "mammoth_hide") - 2.5) < 0.0001 and absf(tsl4.carried(slot, "obsidian") - 1.25) < 0.0001,
		"B6: migrated once: a second save and load holds the same goods (hide %.2f)" % tsl4.carried(slot, "mammoth_hide"))

	# B7: planted fault: the old store kept as a second copy beside the ledger
	var plant := (tsl4.slots[slot] as Dictionary)
	plant["inventory"] = {str(hide_i): 2.5}
	var caught := _one_place(tsl4, led4, slot)
	plant.erase("inventory")
	plant["fraction"][str(hide_i)] = 1.5   # a count kept here that the ledger does not hold
	var caught2 := _one_place(tsl4, led4, slot)
	u.check(not caught.is_empty() and not caught2.is_empty(), "B7: planted faults (a mirrored inventory, a whole unit kept outside the ledger) are caught: %s / %s" % [str(caught), str(caught2)])
	vs4.release()

	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	ThemeData.set_active("")
	await _frames(2)
	quit(u.finish())
