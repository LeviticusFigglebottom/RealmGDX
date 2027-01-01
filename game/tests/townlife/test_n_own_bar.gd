extends SceneTree
## QA H6 (AUDIT_13, sections 6 and 7): at the Sunken Flagon's own bar the first E said "Take a room at The Crossed Keys" and opened that
## inn's page, with Marta standing there. By keys, from New Journey by the title's buttons, in the guided evening.
##   OB1  before the bar and round it, whichever way he looks, the words name no other house, and nothing offers a second inn
##   OB2  E at the bar opens the Flagon's card; its row for the rest of the house leads to the Flagon's own page: Marta keeps it,
##        no bed is let there a second time, and it is not for sale
##   OB3  the same after F5 and F9 (QA met it after F9)
##   OB4  what the house sells is paid for once, on that page
##   OB5  the bed is still asked for on the first card, and the night passes
##   OB6  every inn of the world, villages too: at its door the key finds that house, by its own name and keeper, and no other
##   OB7  at the dice, with a guest one step beside the table: whom he looks at has the key, and the table when he looks at that
##   PLANTED (`plant=table_first`: the table has it from 30 degrees off, as it had): OB7 is red
##   PLANTED (`plant=drawn_house`: the name is drawn as it was; `plant=two_bars`: the second place beside the bar): OB1 and OB2 are red
##   godot --headless --path game --script res://tests/townlife/test_n_own_bar.gd [-- seed=1 plant=drawn_house]

const QP := preload("res://tests/gauges/fun_qa_lib.gd")

var _fails := 0
var _n := 0
var p: Object


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _process(dt: float) -> bool:
	if p != null:
		p.sim_s += dt
	return false


func _arg(key: String, dflt: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.trim_prefix(key + "=")
	return dflt


func _tl() -> TownLife:
	return ValleyLife.of(p.v).provider("townlife") as TownLife


func _bar() -> Vector3:
	return FlagonDoor.of(p.v).rest_point(Vector3.ZERO)


## Every name an inn or tavern of the world goes by, but the Flagon's.
func _others() -> Array:
	return _tl().businesses(p.v).filter(func(b: Dictionary) -> bool: return String(b["kind"]) in ["inn", "tavern"] and String(b["name"]) != "The Sunken Flagon").map(func(b: Dictionary) -> String: return String(b["name"]))


## The words at the bar and a step to each side, all the way round.
func _round_the_bar(when: String) -> void:
	var bad: Array = []
	var seen := {}
	var others := _others()
	var to_side: Vector3 = (FlagonHall.of(p.v).at("bed") - _bar()).normalized()
	for step: float in [0.0, 0.6]:
		await p.go(_bar() - to_side * step, 0.3, false)
		for k in 8:
			var a: Vector3 = p.v.player_actor.global_position
			p.look_at(a + Vector3(sin(k * TAU / 8.0), 0.0, cos(k * TAU / 8.0)) * 3.0)
			await p.frames(6)
			var words: String = p.hud_prompt()
			seen[words] = true
			if others.any(func(o: String) -> bool: return words.contains(o)):
				bad.append(words)
	var at: Vector3 = p.v.player_actor.global_position
	for c: Dictionary in _tl().interact_candidates(p.v, at, Vector3.FORWARD):
		if String(c["id"]).begins_with("town:valley:inn"):
			bad.append(c["id"])
	_ok("OB1", bad.is_empty() and not seen.is_empty(), "round the bar no other house is named (%s)" % when, [bad, seen.keys()])


## Whoever speaks to him first (Marta on the first evening) is answered till they have done: the goodbye where there is one, else the last row.
func _heard_out() -> void:
	for _i in 30:
		await p.frames(20)
		var t := ValleyTalk.of(p.v)
		if not t.is_open():
			return
		var ids: Array = (t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
		print("NOTE %s speaks with him: %s" % [t.talking_key, ids])
		if ids.is_empty():
			await p.key("ESC")
		else:
			t.panel.choice_selected.emit(t.talking, "farewell" if ids.has("farewell") else String(ids[-1]))


## E at the bar, the bed looked at; the ids of the card.
func _ask() -> PackedStringArray:
	await p.go(_bar(), 0.4, false)
	await _heard_out()
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await p.frames(45)
	var t: Dictionary = p.v.interact_target()
	print("NOTE at the bar: '%s', %s, %.0f degrees off, %.1f m; open: %s" % [p.hud_prompt(), t.get("id", ""), float(t.get("angle_deg", 0.0)), float(t.get("distance_m", 0.0)), p.panel()])
	await p.key("E")
	await p.frames(20)
	return ValleyRest.of(p.v).choice_ids() if ValleyRest.of(p.v).card_open() else PackedStringArray()


## The row `id` of the open card, clicked.
func _row(id: String) -> bool:
	if not p.card_ids().has(id):
		return false
	var ok: bool = await p.press_card(id)
	await p.frames(20)
	return ok


func _the_house(when: String) -> void:
	var ids := await _ask()
	_ok("OB2", ids.has("house"), "E at the bar opens the Flagon's card, with a row for the rest of the house (%s)" % when, [ids, p.panel()])
	await _row("house")
	var card := _tl().last_card
	var facts: Array = (card.get("facts", []) as Array).map(func(f: Dictionary) -> String: return "%s: %s" % [f["k"], f["v"]])
	var text := " | ".join([str(card.get("title", "")), str(card.get("subtitle", ""))] + facts)
	var rows: Array = (card.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("OB2", _tl().card_open() and String(card.get("title", "")) == "The Sunken Flagon" and facts.any(func(f: String) -> bool: return f.contains("Marta")) and not text.contains("{"),
		"the row leads to the Flagon's own page, and Marta keeps it (%s)" % when, text)
	_ok("OB2", not rows.is_empty() and not rows.has("beds") and not rows.any(func(r: String) -> bool: return r.begins_with("own:buy") or r.begins_with("own:lease")),
		"no second bed is let there and the house is not for sale (%s)" % when, rows)


func _go() -> void:
	TownLife.planted = _arg("plant", "")
	ValleyFamily.planted_table_first = _arg("plant", "") == "table_first"
	QP.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	p = QP.new(self, "own_bar")
	var booted: bool = await p.boot_clicks("guided", int(_arg("seed", "1")))
	if not booted:
		_ok("OB0", false, "New Journey by its buttons", p.boot_info)
		quit(1)
		return
	FlagonDoor.one_verb = true
	await p.frames(200)
	p.stop_on_prompt = false
	await p.close_all()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	p.teleport(door + od * 2.5)                 # HARNESS: the street is test_first_evening_hall's
	await p.frames(30)
	await p.go(door - od * 1.6, 0.5, false)
	await p.frames(30)
	await _round_the_bar("first evening")
	await _the_house("first evening")
	await p.close_all()
	await p.key("F5")
	await p.frames(40)
	await p.key("F9")
	await p.frames(300)
	p.v = (p.j["launcher"] as RealmLauncher).active_world as LivingValley
	await _round_the_bar("after F9")
	await _the_house("after F9")
	# ---- a supper from that page, by its own rows
	p.v.session.surfaces.credit_coin(0, 100 - int(p.purse()))      # HARNESS: a purse that can pay
	var had: int = p.purse()
	await _row("buy")
	var wares: Array = Array(p.card_ids()).filter(func(i: String) -> bool: return i.begins_with("buy:"))
	var bought := not wares.is_empty() and await _row(String(wares[0]))
	_ok("OB4", bought and bool(_tl().last_outcome.get("ok", false)) and int(p.purse()) < had, "a thing of the house is bought and paid for", [wares, had, p.purse(), _tl().last_outcome.get("applied", "")])
	await p.close_all()
	# ---- and the night
	var t0: int = p.tick()
	var said: Array = []
	for _round in 3:
		var ids := await _ask()
		said.append(ids)
		if ids.has("sleep"):
			await _row("sleep")
			await p.frames(120)
			break
		if not await _row("wait_dusk"):
			break
		await p.frames(120)
	await p.close_all()
	_ok("OB5", p.tick() - t0 >= 300 and absf(TownLife.hour_of(p.v) - 7.0) < 0.6, "the bed is asked for on the first card, and he wakes at first light", [said, p.tick() - t0, p.clock_str()])
	_every_inn()
	await _beside_the_dice()
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("THE HOUSE'S OWN BAR: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	quit(1 if _fails > 0 else 0)


## HARNESS: he and one guest are set down by the table, the guest held there; the look and E are his.
func _beside_the_dice() -> void:
	var fam := ValleyFamily.of(p.v)
	var res: ValleyResidents = p.v.ai_director.residents
	var tb := fam.table_pos
	var mid: Vector3 = FlagonDoor.of(p.v).entry()["room_center"]
	var who: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in res.agents:
		if a.key != "marta_quillfeather" and int(p.v.session.deeds.person_by_key(StringName(a.key))) != 0:
			who = a
			break
	var way := Vector3(mid.x - tb.x, 0.0, mid.z - tb.z).normalized()
	await p.teleport(tb + way * 1.35)
	var me: Vector3 = p.v.player_actor.global_position
	var to := Vector3(tb.x - me.x, 0.0, tb.z - me.z)
	var got: Array = []
	for side: float in [1.0, -1.0]:
		var at := me + to.normalized().rotated(Vector3.UP, deg_to_rad(26.0 * side)) * (to.length() + 0.2)
		res.external_hold[who.eid] = {"talk": {}}
		who.pos = Vector3(at.x, me.y, at.z)
		who.phase = ValleyResidents.PH_AT
		p.look_at(who.pos)
		await p.frames(70)
		var words: String = p.hud_prompt()
		await p.key("E")
		await p.frames(30)
		var talks := ValleyTalk.of(p.v).is_open() and ValleyTalk.of(p.v).talking_key == who.key
		got.append([words, talks, p.panel()])
		await p.close_all()
		await p.frames(10)
	_ok("OB7", got.all(func(g: Array) -> bool: return bool(g[1])), "he looks at the guest beside the table: E speaks with them", got)
	p.look_at(tb)
	await p.frames(70)
	var said: String = p.hud_prompt()
	await p.key("E")
	await p.frames(20)
	_ok("OB7", fam.card_open(), "he looks at the table: E opens the dice", [said, p.panel()])
	await p.close_all()
	res.external_hold.erase(who.eid)


## At the door of every inn and tavern of the world the nearest place of a house is that house's, and its words are its own.
func _every_inn() -> void:
	var tl := _tl()
	var bad: Array = []
	var n := 0
	var towns := {}
	for b: Dictionary in tl.businesses(p.v):
		if not String(b["kind"]) in ["inn", "tavern"] or TownLife.asked_at_its_bar(p.v, b):
			continue
		n += 1
		towns[b["sid"]] = true
		var at: Vector3 = b["pos"]
		var best := {}
		for c: Dictionary in tl.interact_candidates(p.v, at, Vector3.FORWARD):
			if not tl._biz_of_target(p.v, c).is_empty() and (best.is_empty() or (c["pos"] as Vector3).distance_to(at) < (best["pos"] as Vector3).distance_to(at)):
				best = c
		var got: Dictionary = tl._biz_of_target(p.v, best) if not best.is_empty() else {}
		if got.is_empty() or String(got["bid"]) != String(b["bid"]) or not tl.interact_prompt(p.v, best).contains(String(b["name"])) or String(b["keeper"]) == "" or b.has("house"):
			bad.append([b["bid"], b["name"], got.get("bid", ""), got.get("name", "")])
	_ok("OB6", bad.is_empty() and n > 0, "%d inns and taverns in %d other places: each door has its own page" % [n, towns.size()], bad.slice(0, 8))
