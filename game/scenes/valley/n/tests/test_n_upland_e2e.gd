extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/second_plot.md): a second plot, lived with. New Journey, Needs: full; F7 and the signpost's button,
## W with the camera turned to the pines, E, the cards' buttons, F5, F9, the title and Continue. Code fills his purse,
## and stands him at the places of the valley (the land's own journeys walk there).
##   UP01 STRANGER  before his strip is carried: the pines are found on foot in Halungard, E says what is missing, nothing is for sale
##   UP02 TOLD      a hand on the strip some days, his wage paid: a traveller brings word that there is land to be had
##   UP03 BOUGHT    he buys the pines and takes on one of Halungard's own people; home again his purse and the hours agree
##   UP04 SAVE      F5 and F9 bring pines and hand back as they were
##   UP05 WORD      days pass: the stack grows with nobody of the valley's touching it, and a traveller brings word (the wage, a wish)
##   UP06 AGAIN     he goes up again: the hand stands at the stack and E speaks with him; paid; the village knows him better
##   UP07 FETCHED   what he shoulders comes home once, sells at the buyer, and the stack is the less for it
##   UP08 CART      told to send it, Tessa Merrow's cart brings timber to the loader's stand; it goes into the pack by the button
##   UP09 CONTINUE  saved, the title, Continue: the pines, the hand and his orders are there
##   WK06 ERRORS    0 script errors
## Planted (N_UPLAND_PLANT=lost): what he did in Halungard never comes home: UP03 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_upland_e2e.gd

var launcher: RealmLauncher = null


func _key(kc: Key, down_frames := 3) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(down_frames)


func _hold(kc: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = down
	Input.parse_input_event(ev)


## F7 and the button that leads to `scene`; true when he stands there.
func road(scene: String) -> bool:
	for _i in 6:
		await _key(KEY_F7)
		if launcher.realm_travel_signpost.is_overlay_open():
			break
		await _key(KEY_ESCAPE)
	if not launcher.realm_travel_signpost.is_overlay_open():
		return false
	launcher.realm_travel_signpost.get_depart_button(scene).pressed.emit()
	for _i in 3000:
		await process_frame
		if launcher.active_scene_id == scene and not launcher._transitioning:
			break
	await _frames(12)
	if scene == "valley":
		v = launcher.active_world as LivingValley
		if v != null:
			v.enable_autosave = false
			await _frames(30)
			land = ValleyLand.of(v)
			n = ValleyNeeds.of(v)
	return launcher.active_scene_id == scene


func hall() -> HamletDemo:
	return launcher.active_world as HamletDemo


func pines() -> ValleyUplandPlace:
	return hall().upland_place


func rec() -> Dictionary:
	return land.upland.rec_of(v.local_slot)


## Walks to `to` in Halungard: the camera turned that way, W held. How near he came (m).
func walk(to: Vector3, near: float) -> float:
	var a := hall().player_actor
	var d := INF
	_hold(KEY_W, true)
	for _i in 1500:
		var p := a.global_position
		d = Vector2(to.x - p.x, to.z - p.z).length()
		if d <= near:
			break
		hall().player_ctrl.cam_yaw = atan2(-(to.x - p.x), -(to.z - p.z))
		await physics_frame
	_hold(KEY_W, false)
	await _frames(8)
	return d


## Up to the pines (or the hand there) by keys, and E: true with the card open.
func at_pines(ref := "") -> bool:
	var pl := pines()
	if pl == null or not pl.at.is_finite():
		return false
	var a := hall().player_actor
	var from := a.global_position
	var to := pl.at
	if ref == "hand":
		to = pl._npc.global_position if pl._npc != null else pl.at
	var d := await walk(to, 1.3)
	a.face_yaw = atan2(to.x - a.global_position.x, to.z - a.global_position.z)
	await _frames(10)
	var t := hall().interact_target()
	print("      walked %.1f m, %.1f m short; HUD: %s; picks %s" % [from.distance_to(a.global_position), d, str(hall().hamlet_prompt_pairs()), String(t.get("id", ""))])
	for down: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"interact", down))
		Input.flush_buffered_events()
		await _frames(2)
	return pl.card_open() and String(t.get("kind", "")) == ValleyUplandPlace.SPEC_KIND


func up_offered(id: String) -> bool:
	return pines().card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c["enabled"]))


func up_pick(id: String) -> Dictionary:
	if not up_offered(id):
		return {}
	var card: Control = hall().world_hud.interaction_card
	for i in pines().card_choices.size():
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			await _frames(3)
			return pines().last_result if id != "leave" else {"ok": true}
	return {}


func up_first(prefix: String) -> String:
	for c: Dictionary in pines().card_choices:
		if String(c["id"]).begins_with(prefix) and bool(c["enabled"]):
			return String(c["id"])
	return ""


func up_card() -> String:
	return str(hall().world_hud.interaction_card.get(&"_spec").get("body", ""))


func _coin(cp: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, cp)
	v.session.purse.reconcile(v.local_slot)


func _night() -> void:
	_coin(40)                              # code: the night's money, this is no test of the purse
	await sleep()
	for _i in 4:                           # whoever stands at the door in the morning is sent on
		if not v._is_any_modal_open():
			break
		var ids := LJ.card_ids(v)
		var hit := false
		for want: String in ["leave", "later", "ok", "decline", "refuse", "listen", "no"]:
			if ids.has(want) and LJ.press_card(v, want):
				hit = true
				break
		if not hit:
			await _key(KEY_ESCAPE)
		await _frames(3)


func _until(h: float) -> void:
	for _i in 24:
		if hour() >= h and hour() < 19.0:
			return
		ValleyRest.of(v).wait(60)
		await _frames(1)


func _minute() -> int:
	return int(ValleyOrientation.visible_minute(v))


func _run() -> void:
	print("test_n_upland_e2e: a second plot, above Halungard")
	ValleyUpland.planted_lost = OS.get_environment("N_UPLAND_PLANT") == "lost"
	var j := await _boot("upland")
	launcher = j["launcher"]
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	_coin(900)
	var ok := await road("hamlet")
	var found := await at_pines()
	var said := up_card() if found else ""
	_ok("UP01", "in Halungard the pines are found on foot; without a hand on his strip nobody sells, and he is told why", ok and found and said.contains("no land at home") and up_first("buy") == "", said)
	await up_pick("leave")
	ok = await road("valley")

	await trade("field", "rent")
	await _night()
	await open("hiring")
	var key := ""
	for c: Dictionary in land.card_choices:
		if String(c["id"]).begins_with("hire:land:"):
			var k := String(c["id"]).get_slice(":", 2)
			if key == "" or ValleyHands.trait_of(ValleyHands.person_row(k)["traits"], &"honest") > 30.0:
				key = k
	await pick("hire:land:" + key)
	await leave()
	var nights := 0
	while nights < 9 and int(rec()["heard"]) == 0:
		await _night()
		nights += 1
	_ok("UP02", "some days of a paid hand on the strip, and a traveller brings word of land to be had", ok and key != "" and int(rec()["heard"]) == 1 and nights >= ValleyUpland.rule("carried_days") and land.upland.log_lines.size() == 1, "after %d nights: %s" % [nights, str(land.upland.log_lines)])

	await _until(8.0)
	var p0 := purse()
	var m0 := _minute()
	await road("hamlet")
	found = await at_pines()
	said = up_card() if found else ""
	var offer := up_first("buy")
	var bought := await up_pick("buy")
	var three: Array = pines().card_choices.filter(func(c2: Dictionary) -> bool: return String(c2["id"]).begins_with("hire:"))
	print("      ", up_card())
	var hire := up_first("hire:")
	var hired := await up_pick(hire)
	var hkey := hire.get_slice(":", 1)
	var lives := (hall().residents_info["residents"] as Array).any(func(r: Dictionary) -> bool: return String(r["resident_id"]) == hkey and int(r["household_id"]) != 0)
	print("      ", bought.get("line", ""), " / ", hired.get("line", ""))
	await up_pick("leave")
	await road("valley")
	var gone := _minute() - m0
	_ok("UP03", "he buys the pines and takes on one of Halungard's own; home again the purse is the less by the price and four hours are gone",
		offer == "buy" and bool(bought.get("ok", false)) and three.size() >= 2 and bool(hired.get("ok", false)) and lives and land.upland.owns(sl) and String(rec()["hand"].get("key", "")) == hkey and p0 - purse() == ValleyUpland.rule("price_cp") and gone >= 240 and gone < 330,
		"%d -> %d, %d minutes; %s (%s) of %d who came" % [p0, purse(), gone, String(rec()["hand"].get("name", "nobody")), hkey, three.size()])
	if not land.upland.owns(sl):
		print("test_n_upland_e2e: %d passed, %d failed" % [_passed, _failed])
		await LJ.finish(self, j)
		quit(_failed)
		return

	await _night()
	await _night()
	await _until(8.0)
	var before := JSON.stringify(ValleyLandSave.make_slot(land._ensure_slot(sl)))
	await _key(KEY_F5)
	await _frames(20)
	land._ensure_slot(sl).erase("upland")
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	_ok("UP04", "F5 and F9 bring pines and hand back as they were", JSON.stringify(ValleyLandSave.make_slot(land._ensure_slot(sl))) == before and land.upland.owns(sl), "%d bytes" % before.length())

	var told0 := land.upland.log_lines.size()
	for _d in 7:
		var home_h := land.hands.hand(sl, key)
		if not home_h.is_empty():
			home_h["since"] = 0                    # code: the wage at home is test_n_hands_e2e's
		await _night()
	var stack := ValleyUpland.count(rec()["stack"])
	var word := " | ".join(land.upland.log_lines.slice(told0))
	_ok("UP05", "nobody of the valley's has touched it: the stack grows, and word comes down of the wage and of a wish", stack >= 6 and word.contains("wage is due") and word.contains("Word from Halungard") and not (rec()["ask"] as Dictionary).is_empty(), "%d on the stack; %s" % [stack, word])

	await _until(8.0)
	var known := int(rec()["known"])
	var owes := ValleyHands.owed(rec()["hand"])
	p0 = purse()
	var timber0 := land._goods(sl, &"timber")
	await road("hamlet")
	found = await at_pines("hand")
	var stands := pines()._npc != null and String(pines()._npc.resident["resident_id"]) == hkey and pines()._npc.global_position.distance_to(pines().at) < 3.0
	var greet := up_card() if found else ""
	var paid := await up_pick("treat:pay")
	await up_pick("back")
	print("      ", up_card())
	_ok("UP06", "the hand stands at the stack, E speaks with him, and he is paid; they know the master's face now", found and stands and greet != "" and bool(paid.get("ok", false)) and int(paid.get("paid", 0)) == owes and int(pines().ctx["rec"]["known"]) > known, "%s; %d paid; known %d -> %d" % [greet, int(paid.get("paid", 0)), known, int(pines().ctx["rec"]["known"])])
	var gave := {}
	if up_offered("give"):
		gave = await up_pick("give")
		print("      ", gave.get("line", ""))
	var left := ValleyUpland.count(pines().ctx["rec"]["stack"])
	var took := await up_pick("take")
	var send := await up_pick("order:send")
	await up_pick("leave")
	await road("valley")
	var got := land._goods(sl, &"timber") - timber0
	var stock := ValleyUpland.count(rec()["stack"])
	await _until(8.0)
	var c0 := purse()
	await open("buyer")
	var sold := await pick("sell:timber")
	await leave()
	_ok("UP07", "what he shouldered comes home once and sells at the buyer; the stack up there is the less", int(took.get("qty", 0)) > 0 and got == int(took["qty"]) and stock == left - got and c0 == p0 - owes and bool(sold.get("ok", false)) and purse() - c0 == int(sold["paid"]),
		"%d shouldered, %d of %d left there; sold for %d" % [got, stock, left, int(sold.get("paid", 0))])

	var came := {}
	var days := 0
	while days < 14 and came.is_empty():
		var hh := land.hands.hand(sl, key)
		if not hh.is_empty():
			hh["since"] = 0
		if int(rec()["hand"].get("since", 0)) >= 7:
			await _until(8.0)
			await open("carter")
			await pick(ValleyUpland.PLACE)
			var sent := await pick("send_wage")
			print("      day %d: %s" % [days, String(sent.get("line", ""))])
			await leave()
		await _night()
		days += 1
		if String(ValleyShare.of(v).load_on(sl, "upland").get("stage", "")) == "home":
			await _until(8.0)
			timber0 = land._goods(sl, &"timber")
			if await open("carter"):
				print("      ", String(land.card_spec(sl, "carter")["body"]))
				came = await pick("share:upland:collect")
				await leave()
	_ok("UP08", "told to send it, his timber comes down on Tessa's cart and waits at the loader's stand", bool(send.get("ok", false)) and bool(came.get("ok", false)) and land._goods(sl, &"timber") > timber0, "after %d days: %s; told: %s" % [days, String(came.get("line", "")), " | ".join(land.upland.log_lines.slice(-3))])

	var was := rec().duplicate(true)
	var saved: Dictionary = v.call(&"action_quick_save", true)
	v.request_return_to_menu()
	for _i in 1200:
		await process_frame
		if not (launcher.active_world is LivingValley):
			break
	await _frames(12)
	launcher.menu_node.call(&"trigger_continue")
	for _i in 600:
		await process_frame
		if launcher.active_world is LivingValley and not launcher._transitioning:
			break
	await _frames(60)
	v = launcher.active_world as LivingValley
	land = ValleyLand.of(v) if v != null else null
	_ok("UP09", "the title and Continue: the pines, the hand and his orders are there", bool(saved.get("ok", false)) and v != null and land.upland.owns(sl) and String(rec()["hand"].get("key", "")) == String(was["hand"]["key"]) and String(rec()["order"]) == "send" and rec()["stack"] == was["stack"], str(rec()).left(300) if v != null else "no valley")
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_upland_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
