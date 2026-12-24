extends SceneTree
## Cloud W: a cooked dish does something for whoever eats it, and goes off (docs/cloud/w/reach/craft.md section 7; spec
## A13, P79). Played as QA plays: New Journey, the body walked to the Flagon's yard kitchen, E, card rows and page buttons
## clicked, F5 and F9 pressed, nights slept at the Flagon.
##   TB1  the kitchen's card says what the dish does and how it keeps, when it is cooked and on its tag in the pack
##   TB2  eaten from the pack: the notice names the effect and its time, the HUD's condition line keeps it in sight, and the
##        hero's stamina does come back faster (measured on the body, blow after blow, not read from the rule)
##   TB3  planted: a meal that is written down and does nothing is caught by the same measure
##   TB4  one meal at a time: the second does not add to the first
##   TB5  ingredients and heat change it: spice, and a hot quick fire (stronger, shorter)
##   TB6  F5, hours, F9: the effect's time and the dish's freshness are as they were saved
##   TB7  it ends on time, says so, and the stamina is as it was
##   TB8  a dish in the pack goes off by the days, its tag says so; spoilt it feeds nobody and turns his stomach; the
##        innkeeper will not have it
##   TB10 as it goes off, what its tag says it fills and what the innkeeper offers for it both fall
##   TB9  the same with the needs off and with the needs full, from the kitchen's own card
##   godot --headless --path game --script res://tests/w_travel/test_w_table_live.gd
const TC := preload("res://tests/w_travel/w_table_common.gd")

var p: TC
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


## How fast his stamina comes back, a second: he strikes the air until some is spent, then stands, and the best rise of a
## physics tick is taken.
func _breath() -> float:
	var vit := p.v.player_actor.vitals
	await p.close_all()
	for _i in 48:          # (after a meal his hands are full for some seconds: he strikes until the blows cost him)
		if vit.stamina < vit.max_stamina * 0.6:
			break
		Input.parse_input_event(TC.LJ.action_event(&"attack", true))
		await physics_frame
		Input.parse_input_event(TC.LJ.action_event(&"attack", false))
		for _j in 24:
			await physics_frame
	if vit.stamina > vit.max_stamina - 1.0:
		print("  his blows cost nothing: stamina %.1f of %.1f, modal '%s', prompt '%s', action %s" % [vit.stamina, vit.max_stamina, p.modal_state(), p.v.interact_prompt(), p.v.player_actor.get(&"action_state")])
	var best := 0.0
	var last := vit.stamina
	for _i in 300:
		await physics_frame
		if vit.stamina < vit.max_stamina - 0.5:
			best = maxf(best, vit.stamina - last)
		last = vit.stamina
	return best * float(Engine.physics_ticks_per_second)


static func _quicker(now: float, plain: float) -> bool:
	return plain > 0.1 and now > plain * 1.03


## Cooks at the open kitchen card; the item id (0 when it did not come off).
func _cook() -> int:
	if p.row("make").is_empty() or not bool(p.row("make").get("on", false)):
		await p.choose("buy")
	var got: bool = await p.choose("make")
	return int(StationCraft.of(p.v.session).last_by_slot.get(p.v.local_slot, {}).get("item_id", 0)) if got else 0


func _meal() -> Dictionary:
	var rows: Array = p.v.session.livelihoods.needs_disease.meal_bonus(p.v.local_slot)["rows"]
	return rows[0] if rows.size() == 1 else {"rows": rows.size()}


## Eats it off the pack's page: the thing clicked, its Eat button clicked. What the tag said before, "" when it cannot.
func _eat_from_pack(iid: int) -> String:
	var page := await p.look_at_thing(iid)
	if page == null:
		return ""
	var said := p.tag_text(page)
	var b := page._card_box.find_child("EquipActionButton", true, false) as Button
	if b == null or b.disabled:
		return ""
	var verb := b.text
	b.pressed.emit()
	await p.frames(3)
	print("    clicked %s; the page says: \"%s\"; notice: %s; still there: %s" % [verb, page.get_error(), p.toast().replace("\n", " | "), p.ledger().get_item(p.v.local_slot, iid) != null])
	return said


func _rule(iid: int) -> Dictionary:
	return TableRules.effect(p.ledger(), p.ledger().get_item(p.v.local_slot, iid), p.tick())


func _fresh(iid: int) -> Dictionary:
	return TableRules.freshness(p.ledger(), p.ledger().get_item(p.v.local_slot, iid), p.tick())


func _run() -> void:
	p = TC.new(self, "table")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("TB0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	p.v.enable_autosave = false
	await p.sleep_flagon()
	var slot := p.v.local_slot
	var needs := ValleyNeeds.of(p.v)
	_ok("TB0", not needs.active() and p.condition() == "" , "a journey as it is offered: the needs do not drain (%s)" % p.v.session.player_needs_mode, p.condition())
	var plain := await _breath()

	# ---- cooked, and what is said of it
	var up := await p.station("kitchen")
	_ok("TB1", up, "E at the Flagon's yard kitchen opens its card", str(p.read_card().get("title", "")))
	if not up:
		await _finish()
		return
	for _i in 3:
		await p.choose("buy")
	var stew := await _cook()
	var said := String(p.read_card().get("notice", ""))
	_ok("TB1", stew != 0 and said.contains("Eaten now") and said.contains("Fresh"), "a pot of stew: the card says what it does and how it keeps", said)
	await p.choose("mode:standard")
	var kept := await _cook()                 # one to keep in the pack
	await p.choose("cycle:process")
	var hot := await _cook()
	await p.close_all()
	p.v.session.submit_sim_command(slot, &"buy", {"item": "luxury", "qty": 1})      # the Market page's own command
	await p.station("kitchen")
	await p.choose("buy")
	await p.choose("cycle:process")
	await p.choose("cycle:material")
	var spiced := await _cook()
	var rp := _rule(kept)
	var rh := _rule(hot)
	var rs := _rule(spiced)
	_ok("TB5", kept != 0 and hot != 0 and float(rh["stamina_bonus"]) > float(rp["stamina_bonus"]) and float(rh["remaining_hours"]) < float(rp["remaining_hours"]),
		"a hot, quick fire: stronger and sooner gone", "steady %s, hot %s" % [rp, rh])
	_ok("TB5", spiced != 0 and float(rs.get("warmth_bonus", 0.0)) > float(rp["warmth_bonus"]) * 1.3 and float(rs.get("remaining_hours", 0.0)) > float(rp["remaining_hours"]) + 1.0, "spice and honey: warmer, and it lasts longer", "%s" % rs)

	# ---- eaten from the pack
	var regen0 := p.v.player_actor.vitals.regen_per_s
	var tag := await _eat_from_pack(stew)
	var note := p.toast()
	_ok("TB1", tag.contains("Fresh") and tag.contains("Eaten now"), "its tag in the pack says the same", tag.left(260))
	await p.close_all()
	await p.frames(20)
	_ok("TB2", p.ledger().get_item(slot, stew) == null and note.contains("Well fed") and note.contains("faster") and note.contains("hours"), "the notice names what it does and for how long", note.replace("\n", " | "))
	_ok("TB2", p.condition().contains("Well fed") and p.condition().contains("hour"), "the HUD's condition line keeps it in sight with its time", p.condition())
	var fed := await _breath()
	_ok("TB2", _quicker(fed, plain), "his stamina does come back faster", "%.2f a second, %.2f before; rule %.2f -> %.2f" % [fed, plain, regen0, p.v.player_actor.vitals.regen_per_s])
	ValleyNeeds.planted_idle_meal = true
	await p.frames(30)
	await create_timer(0.6).timeout
	var idle := await _breath()
	ValleyNeeds.planted_idle_meal = false
	_ok("TB3", not _quicker(idle, plain), "planted: a meal that does nothing is caught", "%.2f against %.2f" % [idle, plain])
	await create_timer(0.6).timeout

	# ---- a second takes its place; saved and loaded
	await _eat_from_pack(hot)
	await p.close_all()
	await create_timer(0.6).timeout
	_ok("TB4", is_equal_approx(float(_meal().get("stamina_bonus", 0.0)), float(rh["stamina_bonus"])), "one meal at a time: the second takes the first one's place", str(_meal()))
	p.v.quick_save_base = OS.get_user_data_dir().path_join("w_table.rlmsav")
	await p.press(&"quick_save")
	await p.frames(4)
	var meal0 := _meal().duplicate()
	var f0 := _fresh(kept)
	var t0 := p.tick()
	var cond0 := p.condition()
	await p.station("kitchen")
	await _cook()                                     # an hour goes by
	await p.close_all()
	await p.sleep_flagon()                              # and a night
	var f1 := _fresh(kept)
	_ok("TB7", _meal().get("rows", -1) == 0 and not p.condition().contains("Well fed"), "its hours over, it is gone from the HUD", p.condition())
	var told := false
	for l: Dictionary in p.new_toasts():
		told = told or String(l.get("text", "")).contains("worn off")
	_ok("TB7", told or needs.last_toast.contains("worn off"), "and the game says so", needs.last_toast)
	var after := await _breath()
	_ok("TB7", absf(after - plain) < plain * 0.02, "his stamina comes back as it did before", "%.2f against %.2f" % [after, plain])
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(30)
	needs = ValleyNeeds.of(p.v)
	var f2 := _fresh(kept)
	_ok("TB6", p.tick() - t0 < 60 and absf(float(_meal().get("remaining_hours", 0.0)) - float(meal0["remaining_hours"])) < 1.01 and float(_meal().get("stamina_bonus", 0.0)) == float(meal0["stamina_bonus"]),
		"F5 and F9: the meal is on him with the time it had", "%s, was %s; HUD %s, was %s" % [_meal(), meal0, p.condition(), cond0])
	_ok("TB6", float(f1["freshness"]) < float(f0["freshness"]) - 0.1 and absf(float(f2["freshness"]) - float(f0["freshness"])) < 0.03, "and the dish in the pack is as fresh as it was", "%s, then %s, loaded %s" % [f0, f1, f2])
	await create_timer(0.6).timeout
	var again := await _breath()
	_ok("TB6", _quicker(again, plain), "and it acts", "%.2f" % again)

	# ---- it goes off
	var words: Array = []
	var fills: Array = []       # [state, what its tag says it fills, what the innkeeper offers] by the day
	var rx := RegEx.create_from_string("Fills you\\D*(\\d+)")
	for _i in 4:
		var page := await p.look_at_thing(kept)
		if page != null:
			words.append(p.tag_text(page).get_slice("Eaten now", 0).right(60))
			var m := rx.search(p.tag_text(page))
			var q := StationCraft.of(p.v.session).quote(p.v.session, slot, "kitchen", p.ledger().get_item(slot, kept))
			fills.append([String(_fresh(kept)["state"]), int(m.get_string(1)) if m != null else 0, int(q["price"])])
		await p.close_all()
		if String(_fresh(kept)["state"]) == "spoiled":
			break
		await p.sleep_flagon()
	_ok("TB8", String(_fresh(kept)["state"]) == "spoiled" and words.size() >= 3, "a stew goes off in the pack by the days", " | ".join(PackedStringArray(words)))
	var less := fills.size() >= 3
	for i in range(1, fills.size()):
		if fills[i][0] != fills[i - 1][0]:
			less = less and int(fills[i][1]) < int(fills[i - 1][1]) and int(fills[i][2]) < int(fills[i - 1][2])
	_ok("TB10", less and fills[0][0] != fills[-1][0] and int(fills[-1][1]) == 0, "as it goes off its tag says it fills him less, and it is worth less", str(fills))
	await p.station("kitchen")
	var c0 := p.purse()
	var sells := p.row("sell")
	if bool(sells.get("on", false)):
		await p.choose("sell")
	_ok("TB8", p.ledger().get_item(slot, kept) != null, "the innkeeper does not take it", "%s, purse %d -> %d" % [sells, c0, p.purse()])
	var hp0 := p.v.player_actor.vitals.hp
	p.v.player_actor.vitals.hp = minf(hp0, p.v.player_actor.vitals.max_hp - 20.0)        # (hurt a little, to see that it mends nothing)
	hp0 = p.v.player_actor.vitals.hp
	var off := await _eat_from_pack(kept)
	var hp1 := p.v.player_actor.vitals.hp
	note = p.toast()
	await p.close_all()
	await create_timer(0.6).timeout
	var sick := await _breath()
	_ok("TB8", off.contains("Spoilt") and off.contains("turn your stomach"), "its tag says do not", off.left(240))
	_ok("TB8", note.contains("gone off") and p.condition().contains("Queasy") and hp1 - hp0 < 1.0 and sick < plain * 0.85, "eaten all the same: no good of it, and a queasy stomach",
		"%s; HUD %s; hp %.1f -> %.1f; stamina %.2f against %.2f" % [note.replace("\n", " | "), p.condition(), hp0, hp1, sick, plain])
	await p.close_journey()

	for mode: String in ["off", "full"]:
		await _setting(mode)
	await _finish()


## The same meal in a journey of another needs setting, eaten off the kitchen's card.
func _setting(mode: String) -> void:
	p = TC.new(self, "table_" + mode)
	var b: Dictionary = await p.boot_life(mode)
	if not bool(b.get("ok", false)):
		_ok("TB9", false, "a journey with the needs %s begins" % mode, str(b))
		return
	var needs := ValleyNeeds.of(p.v)
	await p.frames(20)
	var plain := await _breath()
	var up := await p.station("kitchen")
	await p.choose("buy")
	var iid := await _cook()
	var eat := p.row("eat:")
	await p.choose("eat:")
	var note := String(p.read_card().get("notice", ""))
	await p.close_all()
	await create_timer(0.6).timeout
	var fed := await _breath()
	_ok("TB9", up and iid != 0 and needs.active() == (mode == "full") and String(p.v.session.player_needs_mode) == mode and note.contains("Well fed") and p.condition().contains("Well fed") and _quicker(fed, plain),
		"needs %s: cooked, eaten off the card, and it acts" % mode, "purse %s, %s; %s; HUD %s; stamina %.2f against %.2f" % [b["purse"], eat.get("text", "no row"), note, p.condition(), fed, plain])
	await p.sleep_flagon()
	_ok("TB9", int(_meal().get("rows", -1)) == 0 and not p.condition().contains("Well fed") and needs.last_toast.contains("worn off"), "needs %s: it ends by the clock and says so" % mode, "%s; HUD %s; %s" % [str(_meal()), p.condition(), needs.last_toast])
	await p.close_journey()


func _finish() -> void:
	print("W TABLE: %d passed, %d failed" % [_passed, _failed])
	await p.close_journey()
	await process_frame
	quit(1 if _failed > 0 else 0)
