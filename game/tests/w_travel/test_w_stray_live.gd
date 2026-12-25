extends "res://scenes/valley/n/tests/test_n_horse_e2e.gd"
## Cloud W (lead, 24 December): a horse that cannot get out by herself is no longer lost. New Journey; E at Harrow's Stable and the
## card's buttons, the whistle's own key, nights at the Flagon, the reins. Code places hero and mare, and shuts her in: on an islet of
## the river when the valley has one, else in a ring of rock as she would be on any ledge.
##   HF1 WHISTLE  she does not come; he is told so, and who fetches strays; and from too far to be heard
##   HF2 ASK      the card names a fee that fits the way; pressed, the purse pays it and the row says a lad is out
##   HF3 SAVE     F5 and F9: he is still out, for the same hour
##   HF4 BACK     not an hour early; then she stands in her stall with what is in her bags, and he rides off on her
##   HF5 OWE      without the money he owes it; no second one on credit; the debt is paid at the card
##   HF6 FIRST    he gets to her before the lad: the lad turns back and the fee with him
##   HF7 OTHERS   a second player's horse has not stirred
##   HF8 PLANTED  with nobody sent (the game as it was) she is where she was after two nights
##   WK06 ERRORS  0 script errors
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/w_travel/test_w_stray_live.gd

var _ring: Array[Node] = []


## Dry ground she cannot leave: every way out within ten metres is refused. INF: the valley has none near.
func _islet() -> Vector3:
	var hb := mo.body(v.local_slot)
	var c: Vector3 = v.world.landscape.landmarks["market_cross"]
	for i in 6000:
		var a := RealmRng.draw_f01(1, 77, RealmRng.STREAM_GEN_QUIRKS, i, 0) * TAU
		var r := 60.0 + 240.0 * RealmRng.draw_f01(1, 77, RealmRng.STREAM_GEN_QUIRKS, i, 1)
		var p := Vector3(c.x + sin(a) * r, 0.0, c.z + cos(a) * r)
		p.y = mo.terrain.ground_y(p.x, p.z)
		if hb.refuses_at(p, 0.0, true):
			continue
		var out := false
		for k in 16:
			var b := TAU * float(k) / 16.0
			var free := true
			for m: float in [2.0, 3.5, 5.0, 7.0, 10.0]:
				free = free and not hb.refuses_at(p + Vector3(sin(b), 0.0, cos(b)) * m, b)
			out = out or free
		if not out:
			return p
	return Vector3.INF


func _shut_in(p: Vector3) -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(2.4, 6.0, 0.6)
		cs.shape = bx
		b.add_child(cs)
		v.world.add_child(b)
		b.global_position = p + Vector3(sin(a), 0.0, cos(a)) * 3.6 + Vector3(0.0, 1.5, 0.0)
		b.rotation.y = a
		_ring.append(b)


func _open_ring() -> void:
	for b in _ring:
		if is_instance_valid(b):
			b.queue_free()
	_ring.clear()


func _btn(id: String) -> Button:
	var card: Control = v.hud_orchestrator.interaction_card
	for i in 24:
		var b := card.call(&"choice_button_at", i) as Button
		if b != null and b.is_visible_in_tree() and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _click_row(id: String) -> bool:
	var b := _btn(id)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await _frames(4)
	return true


func _money(cp: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, cp - v.session.surfaces.coin_of(v.local_slot))
	v.session.purse.reconcile(v.local_slot)


func _pass(mins: int) -> void:
	ValleyOrientation.pass_minutes(v, mins)
	await _frames(40)


func _yard() -> bool:
	await leave()
	var h := hour()
	if h < 7.0 or h > 16.0:
		await _pass(posmod(8 * 60 - int(h * 60.0), 1440))
	return await _rail()


func _run() -> void:
	print("test_w_stray_live: a horse out of reach is fetched")
	var j := await _boot("stray")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	mo = ValleyMounts.of(v)
	mo.grant_horse(sl)
	_money(100)
	await _yard()
	mo._dealings().fit_bags(v, sl, "bramble")
	await leave()
	var led := mo._dealings()._ledger(v, sl)
	var bag := HorseBook.bag_id("bramble")
	led.add_goods(sl, "bread", 3, {}, bag)
	var packed := str(led.goods_rows(sl, bag))

	# HF1: shut in, called from near by.
	var pit := _islet()
	var isle := pit.is_finite()
	if not isle:
		pit = await _meadow()
	_set_mare(pit)
	if not isle:
		_shut_in(pit)
	print("  she stands on %s at %s, %.0f m from the yard" % ["an islet" if isle else "ground shut in by rock", pit.snappedf(0.1), pit.distance_to(mo.stable_anchor())])
	var away := (mo.stable_anchor() - pit) * Vector3(1, 0, 1)
	await be_at(pit + away.normalized() * 24.0, pit)
	mo.last_toast = ""
	await _press_call()
	for _i in 60 * 60:
		await physics_frame
		if mo.body(sl).comes == null and mo.body(sl).mode != &"called":
			break
	await _frames(6)
	var left := mo.body(sl).global_position.distance_to(pit)
	_ok("HF1", "she does not come, and he hears who fetches strays", left < 12.0 and mo.last_toast.contains("will not come") and mo.last_toast.contains("fetch strays"), "%.1f m from where she stood; '%s'" % [left, mo.last_toast])
	await be_at(mo.stable["use"], mo.stable["pos"])
	mo.call_horse(sl)
	if mo.body(sl).global_position.distance_to(mo._actor(sl).global_position) > 200.0:
		_ok("HF1", "too far to be heard he is told as well", mo.last_toast.contains("fetch strays"), mo.last_toast)
	mo.body(sl).comes = null
	_set_mare(pit)

	# HF2
	_money(100)
	await _yard()
	var b := _btn("fetch:bramble")
	var way := Vector2(pit.x - mo.stable_anchor().x, pit.z - mo.stable_anchor().z).length()
	var cp := ValleyHorseFetch.price(way)
	_ok("HF2", "the card offers to have her fetched for a fee that fits the way", b != null and not b.disabled and b.text.contains(VoiceWords.money(cp)) and cp >= 4 and cp <= 24, "%s; %d for %.0f m" % [b.text if b != null else "no row", cp, way])
	await _click_row("fetch:bramble")
	b = _btn("fetch:bramble")
	_ok("HF2", "the purse pays it and a lad is out", purse() == 100 - cp and b != null and b.disabled and b.text.contains("out for"), "purse %d; %s" % [purse(), b.text if b != null else "no row"])
	await leave()
	if not mo.keep_of(sl).has("fetch"):
		await LJ.finish(self, j)
		quit(1)
		return
	var due := int(mo.keep_of(sl)["fetch"]["due"])

	# HF3
	await _key(KEY_F5)
	await _frames(20)
	await _key(KEY_F9)
	await _frames(80)
	n = ValleyNeeds.of(v)
	mo = ValleyMounts.of(v)
	_ok("HF3", "saved and loaded, he is still out for the same hour", int((mo.keep_of(sl).get("fetch", {}) as Dictionary).get("due", 0)) == due and mo.body(sl).global_position.distance_to(pit) < 12.0, str(mo.keep_of(sl)))
	if not isle and not is_instance_valid(_ring[0] if not _ring.is_empty() else null):
		_shut_in(pit)

	# HF7: another player's horse, left loose out there from here on.
	mo.grant_horse(sl + 1)
	var other := mo.body(sl + 1)
	other.mode = &"idle"
	other.place(await _meadow(), 0.0)
	_set_mare(pit)
	var other_at := other.global_position

	# HF4
	var now := ValleyHorseFetch._now(mo)
	await _pass(maxi(due - now - 15, 0))
	var early := String(mo.horse_state(sl)["state"])
	await _pass(30)
	var st := String(mo.horse_state(sl)["state"])
	led = mo._dealings()._ledger(v, sl)
	_ok("HF4", "not before his time, then she stands in her stall with all that was in her bags", early == "at_large" and st == "stabled" and not mo.keep_of(sl).has("fetch") and str(led.goods_rows(sl, bag)) == packed and mo._book().has_bags(sl, "bramble"),
		"%s, then %s; bags %s" % [early, st, packed])
	_ok("HF4", "it is in his journal", _told("is found"))
	await _yard()
	await _click_row("saddle")
	await _frames(20)
	var hb := mo.body(sl)
	for side: float in [1.0, -1.0]:                      # at her shoulder, on the side where E is hers and not the yard's or her bags'
		await be_at(hb.global_position + hb.forward().cross(Vector3.UP) * 1.3 * side + hb.forward() * 0.5, hb.global_position + hb.forward() * 0.5)
		if v.interact_prompt().contains("Mount"):
			break
	await _press()
	await _frames(60)
	var from := hb.global_position
	var up := mo.is_mounted(sl)
	v.player_ctrl.cam_yaw = hb.heading            # (the view looks along -Z of its yaw) back from the rail she was tied to
	await _ride(3.0)
	_ok("HF4", "and he rides off on her", up and hb.global_position.distance_to(from) > 2.0, "up %s, %.1f m, prompt '%s', toast '%s', cards %s" % [up, hb.global_position.distance_to(from), v.interact_prompt(), mo.last_toast, LJ.card_ids(v)])
	await _get_off()

	# HF5
	_ok("HF4", "he is on his feet again", not mo.is_mounted(sl))
	_set_mare(pit)
	_money(2)
	await _yard()
	b = _btn("fetch:bramble")
	var owe_text := b.text if b != null else "no row"
	await _click_row("fetch:bramble")
	var fee := int(mo.keep_of(sl).get("fee", 0))
	await _pass(int(mo.keep_of(sl)["fetch"]["due"]) - ValleyHorseFetch._now(mo) + 20 if mo.keep_of(sl).has("fetch") else 0)
	var came := String(mo.horse_state(sl)["state"]) == "stabled"
	await leave()
	_set_mare(pit)
	await _yard()
	b = _btn("fetch:bramble")
	_ok("HF5", "without the money he owes it, she is brought all the same, and nobody goes a second time on credit", owe_text.contains("owe") and fee == cp and purse() <= 2 and came and b != null and b.disabled, "%s; owes %d; '%s'" % [owe_text, fee, b.text if b != null else ""])
	_money(60)
	await leave()
	await _yard()
	await _click_row("fetchpay")
	_ok("HF5", "he pays what he owes at the card", fee > 0 and purse() == 60 - fee and not mo.keep_of(sl).has("fee"), "purse %d" % purse())

	# HF6
	await _click_row("fetch:bramble")
	var paid := 60 - fee - purse()
	await leave()
	_open_ring()
	await _frames(4)
	hb = mo.body(sl)
	hb.mode = &"idle"
	var mounted := await _mount_at(pit if not isle else await _meadow())
	await _frames(40)
	_ok("HF6", "he gets to her first: the lad turns back, and the fee with him", mounted and paid == cp and purse() == 60 - fee and not mo.keep_of(sl).has("fetch") and _told("turned back"), "mounted %s, paid %d, purse %d" % [mounted, paid, purse()])
	await _get_off()

	_ok("HF7", "another player's horse has not stirred", (mo.owned.get(sl + 1, {}) as Dictionary).has("bramble") and mo.body(sl + 1).global_position.distance_to(other_at) < 1.0 and mo.body(sl + 1).mode == &"idle", str(mo.body(sl + 1).global_position))

	# HF8: as it was.
	ValleyHorseFetch.planted_deaf = true
	_set_mare(pit)
	await _yard()
	var none := _btn("fetch:bramble") == null
	await leave()
	mo.keep_of(sl)["belly"] = 100
	await _pass(2 * 1440)
	_ok("HF8", "planted: with nobody to send she is where she was two days later", none and String(mo.horse_state(sl)["state"]) == "at_large")
	ValleyHorseFetch.planted_deaf = false
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_w_stray_live: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)


## The whistle by its own key.
func _press_call() -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"call_horse"
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


## Off whatever card is open (the week's own `leave` knows the land's alone).
func leave() -> void:
	if not LJ.card_ids(v).is_empty():
		LJ.press_card(v, "leave")
	await _frames(4)

