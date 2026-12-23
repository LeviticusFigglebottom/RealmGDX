extends SceneTree
## Items lane, the owner's loop in the real Living Valley, headless, by keys and pad as a player would:
##   LV1  a taken-over beggar stands in the valley with empty hands; his fists hit a straw man and hurt a bandit
##   LV2  he brings the bandit down, searches him with the interact key, and the first weapon found is in his hand
##   LV3  1 puts it away and takes it up; = eats; the bar, the hands and the ledger agree
##   LV4  the inventory opens on I; a thing in focus goes to a cell by its number; Enter on a garment wears it, and the body
##        is drawn in it; the armour turns part of a real blow
##   LV5  dropped, it lies on the ground and E takes it up again; the smith's rack opens for sale and closes on Esc
##   LV6  quick save, change everything, quick load: the hands, the bar, the clothes and the pack are as saved
##   LV7  no script errors, no orphans
##   godot --headless --path game --script res://items/tests/test_items_valley_live.gd

const U := preload("res://people/tests/t_util.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var u = null
var lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _settle(2)


func _pad(btn: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		root.push_input(e)
	await _settle(2)


## Where two saved slots differ, one line for each place (so a lost thing has a name).
func _tell_change(at: String, a: Variant, b: Variant) -> void:
	if a is Dictionary and b is Dictionary:
		for k: Variant in (a as Dictionary).keys() + (b as Dictionary).keys().filter(func(x: Variant) -> bool: return not (a as Dictionary).has(x)):
			_tell_change("%s/%s" % [at, k], (a as Dictionary).get(k, "<none>"), (b as Dictionary).get(k, "<none>"))
	elif JSON.stringify(a) != JSON.stringify(b):
		print("CHANGED %s: %s -> %s" % [at, JSON.stringify(a).left(200), JSON.stringify(b).left(200)])


func _run() -> void:
	u = U.new("items_valley_live")
	var base := OS.get_user_data_dir().path_join("items_live")
	DirAccess.make_dir_recursive_absolute(base)
	var plan := StartGear.plan_takeover("beggar", 1, 4242)
	var c := CreatorRules.default_creator()
	c["taken_over"] = {"role": "beggar", "coin_cp": 10}
	c = CreatorRules.finalize(c)
	lv = (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	lv.session_config = {"mode": "new_game", "creator": c, "background": {"id": "t", "takeover": true, "role": "beggar", "things": plan, "starting_coin": 1, "archetype": "adopt_notable"}}
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _settle(6)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	var vg := lv.valley_gear
	var g := vg.gear
	var led := vg.ledger()

	# LV1
	u.check(led.list_items(0).size() == plan.size() and g.in_hand() == null and not lv.weapon_loadout.is_armed() and lv.player_actor.weapon == null and lv.player_actor.family == &"",
		"LV1 the beggar has his rags, bowl and bread, and empty hands", led.list_items(0).map(func(i: ItemModel) -> String: return i.base_id))
	u.check(lv.session.purse.coin(0) == 10, "LV1 and one crown", lv.session.purse.coin(0))
	var ce := lv.combat_encounters
	var sk: Vector3 = ce.get_target_status("bandit_skirmisher")["pos"]
	var stand := func() -> void:
		var at: Vector3 = ce.get_target_status("bandit_skirmisher")["pos"]
		lv.world.teleport_player(lv.player_actor, at + Vector3(0.0, 0.2, 1.1))
		lv.player_actor.face_yaw = PI
		lv.player_actor.rotation.y = lv.player_actor.face_yaw
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		lv.player_actor.rotation.y = PI
	var hp0 := float(ce.get_target_status("bandit_skirmisher")["hp"])
	var blows := 0
	var hits := 0
	while bool(ce.get_target_status("bandit_skirmisher").get("alive", false)) and blows < 80:
		stand.call()
		await physics_frame
		hits += 1 if bool(lv.action_perform_melee_swing(blows % 4 == 3).get("hit", false)) else 0
		blows += 1
	u.check(hits > 0 and hp0 > 0.0 and String(lv.last_melee_swing.get("archetype", "")) == "unarmed", "LV1 fists land (%d of %d blows; %.0f health)" % [hits, blows, hp0], lv.last_melee_swing)
	u.check(blows > 5 and not bool(ce.get_target_status("bandit_skirmisher").get("alive", true)), "LV2 and bring him down in %d blows" % blows)

	# LV2
	await _settle(2)
	lv.world.teleport_player(lv.player_actor, sk + Vector3(0.0, 0.2, 0.7))
	lv.player_actor.face_yaw = PI
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _settle(2)
	var tgt := lv.interact_target()
	var n0 := led.list_items(0).size()
	await _key(KEY_E)
	await _settle(3)
	var w := g.in_hand()
	u.check(String(tgt.get("prompt", "")).contains("Search") and led.list_items(0).size() > n0 and w != null and lv.weapon_loadout.is_armed() and lv.player_actor.weapon != null,
		"LV2 E searches him and his weapon is in the empty hand", [tgt.get("prompt", ""), w.display_name if w != null else "none"])
	if w == null:
		quit(u.finish())
		return
	var cell := g.quick_cell_of(w.item_id)

	# LV3
	var keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
	await _key(keys[cell - 1])
	var away := g.in_hand() == null and lv.player_actor.weapon == null
	await _key(keys[cell - 1])
	u.check(away and g.in_hand() == w and lv.weapon_loadout.get_active_slot() == cell, "LV3 its key puts it away and takes it up", cell)
	lv.player_actor.vitals.hp = 90.0
	var bread0 := led.list_items(0).filter(func(i: ItemModel) -> bool: return GearCatalog.food_of(i) > 0.0).size()
	await _key(KEY_EQUAL)
	u.check(led.list_items(0).filter(func(i: ItemModel) -> bool: return GearCatalog.food_of(i) > 0.0).size() == bread0 - 1 and lv.player_actor.vitals.hp > 90.0, "LV3 = eats from the bar and it does him good", lv.player_actor.vitals.hp)

	# LV4
	var ctx := GearMaker.context(lv.session, int(led.slot_state(0)["person_id"]))
	var gam := GearMaker.make(led.data, "arm.gambeson", ctx)
	var knife := GearMaker.make(led.data, "wpn.short.knife", ctx)
	g.take_new(gam)
	g.take_new(knife)
	await _settle(2)
	await _key(KEY_I)
	await _settle(4)
	var inv := lv.hud_orchestrator.screens_host.inventory_screen
	u.check(lv.hud_orchestrator.is_screens_open() and inv.is_visible_in_tree() and inv._sockets.has("pack:%d" % gam.item_id), "LV4 I opens the pack and the gambeson is in it")
	(inv._sockets["pack:%d" % knife.item_id] as Control).grab_focus()
	await _settle(2)
	await _key(KEY_6)
	u.check(g.quick_cell_of(knife.item_id) == 6, "LV4 6 on the knife in focus puts it on cell 6", g.quick(6))
	(inv._sockets["pack:%d" % gam.item_id] as Control).grab_focus()
	await _settle(2)
	await _pad(JOY_BUTTON_X)
	await _settle(4)
	var kit: Dictionary = lv.player_actor.rig.desc.get("worn_kit", {})
	u.check(g.worn("torso:under") == gam and (kit.get("pieces", {}) as Dictionary).get("arms") == "quilt", "LV4 the pad's X puts the gambeson on, and the body wears it", kit.get("pieces"))
	u.check(lv.player_actor.armour_turn.is_valid() and float(lv.player_actor.armour_turn.call(&"torso", "cut")) > 0.2, "LV4 and it turns part of a cut")
	await _key(KEY_ESCAPE)
	await _settle(3)
	var hp1 := lv.player_actor.vitals.hp
	var info := {attacker = null, attacker_id = 0, target = lv.player_actor, target_id = lv.player_actor.actor_id, zone = &"torso", bone = &"", point = lv.player_actor.global_position,
		local_point = Vector3.ZERO, zone_gap = 0.0, from = lv.player_actor.global_position + Vector3(0, 0, 1), dir = Vector3.FORWARD, push = Vector3.FORWARD, swing = &"right", heavy = false,
		family = &"blade", kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 20.0, dtype = "cut", knock = 0.0, guard_break = false, poise = 1.0, riposte = false, clip_t = 0.0}
	lv.player_actor.receive_hit(info)
	u.check(hp1 - lv.player_actor.vitals.hp < 19.0 and hp1 - lv.player_actor.vitals.hp > 5.0, "LV4 a 20-point cut costs him %.1f" % (hp1 - lv.player_actor.vitals.hp))

	# LV5
	vg.drop(w.item_id)
	await _settle(3)
	var bare := g.in_hand() == null and lv.player_actor.weapon == null
	var heap := lv.interact_candidates().filter(func(x: Dictionary) -> bool: return String(x["kind"]) == "gear_heap")
	if not heap.is_empty():
		lv.use_interact_target(heap[0])
	await _settle(3)
	u.check(bare and heap.size() == 1 and g.in_hand() == w and g.heaps().is_empty(), "LV5 laid down it leaves the hand, and taken up it is back")
	var shop := vg.open_shop("smith")
	await _settle(3)
	var opened := shop != null and vg.is_exchange_open()
	var blocked := not lv.player_ctrl.input_enabled
	await _key(KEY_E)                 # the world does not hear keys meant for the boards
	blocked = blocked and vg.is_exchange_open() and not lv.pause_menu.visible
	await _key(KEY_ESCAPE)
	await _settle(4)
	u.check(opened and blocked and not vg.is_exchange_open() and lv.player_ctrl.input_enabled, "LV5 the smith's boards open, hold the player's input, and close on Esc", {"opened": opened, "held": blocked, "still_open": vg.is_exchange_open(), "input_back": lv.player_ctrl.input_enabled, "screens": lv.hud_orchestrator.is_screens_open()})

	# LV6
	var before := RealmRng.canonical_json(led.to_slot_save_dict(0))
	var qs := lv.action_quick_save(true)
	for it: ItemModel in led.list_items(0):
		led.remove_item(0, it.item_id)
	await _settle(3)
	var stripped := lv.player_actor.weapon == null
	var ql := lv.action_quick_load(true)
	await _settle(6)
	vg = lv.valley_gear
	_tell_change("", JSON.parse_string(before), JSON.parse_string(RealmRng.canonical_json(vg.ledger().to_slot_save_dict(0))))
	u.check(bool(qs.get("ok", false)) and bool(ql.get("ok", false)) and stripped and RealmRng.canonical_json(vg.ledger().to_slot_save_dict(0)) == before, "LV6 quick load brings the pack back byte for byte", [qs.get("error", ""), ql.get("error", "")])
	var g2 := vg.gear
	u.check(g2.in_hand() != null and g2.in_hand().item_id == w.item_id and lv.weapon_loadout.is_armed() and lv.player_actor.weapon != null and g2.quick_cell_of(knife.item_id) == 6
		and ((lv.player_actor.rig.desc.get("worn_kit", {}) as Dictionary).get("pieces", {}) as Dictionary).get("arms") == "quilt", "LV6 and the hands, the bar and the coat with it")
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	quit(u.finish())
