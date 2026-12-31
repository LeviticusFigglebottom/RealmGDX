extends SceneTree
## Cloud W (docs/cloud/w/COIN_FINDINGS.md, 29 December): what filled a purse without end, played from New Journey.
##   CE1  a cart: E, "Walk with them", 90 m beside it, 30 coppers; then the same cart does not want him, a second pays, a third is one too
##        many that day; in three days they want him again. Planted: with the mark taken off it is offered again at once, as before
##   CE2  a lord's round of every house of the town: no more than the town bears in a day (town_life.json lord.a_day), the rest say why;
##        tomorrow again. Planted: without the bound the round is worth days of work (the number is printed)
##   CE3  what the dead carried, to the smith: his day's purse, and he says so; one great piece sells whatever it costs; tomorrow again
##        Planted: with nothing written down he buys all of it
##   CE4  what is written down is saved: the carts, the dues, the keeper's day
##   HARNESS: rank, blades and the days are given to him; beside the cart his body is set down every frame, and the first 72 m are given him.
##   godot --headless --path game --script res://tests/w_travel/test_w_coin_ends_live.gd
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted
var v: LivingValley
var tl: TownLife
var cv: ValleyCaravanParties
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _purse() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _button(text: String) -> Button:
	for b: Node in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and text in (b as Button).text:
			return b as Button
	return null


func _carts() -> Array:
	return cv.parties().filter(func(p: Dictionary) -> bool: return String(p["status"]) != "raided")


func _party(tid: int) -> Dictionary:
	for p: Dictionary in cv.parties():
		if int(p["traffic_id"]) == tid:
			return p
	return {}


## His card at the cart `tid` by E: the button "Walk with them", null when the cart's card did not open.
func _at_cart(tid: int) -> Button:
	for _i in 12:
		var p := _party(tid)
		v.player_actor.global_position = (p["pos"] as Vector3) + Vector3(1.6, 0.4, 0.0)
		await D.frames(2)
		await D.press(&"interact")
		await D.frames(3)
		var b := _button("Walk with them")
		if b != null and ValleyEconomyBinding.of(v)._card_tid == tid:
			return b
		await D.press(&"ui_cancel")
		await D.frames(10)
	return null


## Presses it and goes beside the cart until it is over. Coppers gained; -1: the button would not have it.
func _walk(tid: int) -> int:
	var b := await _at_cart(tid)
	if b == null or b.disabled:
		return -1
	var c := _purse()
	b.pressed.emit()
	await D.frames(2)
	(cv._escorts[v.local_slot] as Dictionary)["progress_m"] = 72.0      # HARNESS: the whole 90 m take a minute and a half of his evening
	for _i in 4000:
		if cv.escort_of(v.local_slot).is_empty():
			break
		v.player_actor.global_position = (_party(tid)["pos"] as Vector3) + Vector3(5.0, 1.0, 5.0)      # not before the mules: they would stand
		await physics_frame
		if _i % 600 == 0:
			print("  beside cart %d: s %.0f, %s" % [tid, float(_party(tid)["s"]), cv.escort_of(v.local_slot)])
	print("  the end of it: %s" % cv.last_outcome)
	return _purse() - c


func _cart() -> void:
	cv = ValleyEconomyBinding.of(v).caravans
	var all := _carts()
	_gate("CE1", all.size() >= 2, "carts on the road", all.size())
	if all.size() < 2:
		return
	all.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["traffic_id"]) < int(y["traffic_id"]))
	var a := int(all[0]["traffic_id"])
	var b := int(all[1]["traffic_id"])
	var got := await _walk(a)
	_gate("CE1", got == ValleyCaravanParties.ESCORT_FEE_CP, "90 m beside a cart, by its card", got)
	if got <= 0:
		return
	var again := await _at_cart(a)
	_gate("CE1", again != null and again.disabled and _button("Hail the carters") != null, "the same cart does not want him again", [again, cv.escort_refused(0, a)])
	await D.press(&"ui_cancel")
	var mark: int = cv._state[a]["seen_home_day"]
	(cv._state[a] as Dictionary).erase("seen_home_day")
	var old := await _at_cart(a)
	_gate("CE1p", old != null and not old.disabled, "planted: without the mark it is offered again at once")
	await D.press(&"ui_cancel")
	cv._state[a]["seen_home_day"] = mark
	var second := await _walk(b)
	_gate("CE1", second == ValleyCaravanParties.ESCORT_FEE_CP, "another cart pays too", second)
	var third := 999001          # a cart nobody has met yet
	_gate("CE1", cv.escort_refused(0, third) != "" and cv.escort_refused(1, third) == "", "a third in one day is too many for him, not for another player", cv.escort_refused(0, third))
	var was := cv.export_state_dict()
	var fresh := ValleyCaravanParties.new(v.session)
	fresh.import_state_dict(JSON.parse_string(JSON.stringify(was)))
	_gate("CE4", fresh.escort_refused(0, a) != "" and fresh.escort_refused(0, third) != "", "a save keeps what was walked")
	v.session.chronicle.call(&"advance_days", 1)
	_gate("CE1", cv.escort_refused(0, third) == "" and cv.escort_refused(0, a) != "", "tomorrow other carts, not this one")
	v.session.chronicle.call(&"advance_days", 2)
	_gate("CE1", cv.escort_refused(0, a) == "", "in three days this one too")


## Every lord's act of the town's houses, each asked once: {cp, goods, dues (whom they turned away)}.
func _round() -> Dictionary:
	var out := {"cp": 0, "worth": 0, "acts": 0, "dues": 0}
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) != TownLife.VALLEY_SID:
			continue
		var st := tl.state_of(v, b)
		var ctx := tl.act_ctx(v, b, st)
		ctx["open"] = true
		for e: Dictionary in TownModel.acts_for(b, ctx):
			if String(e["role"]) != "lord" or not TownModel.takes_dues(e["act"]):
				continue
			if String(e.get("why", "")) == "dues":
				out["dues"] += 1
			if not bool(e["enabled"]):
				continue
			var c := _purse()
			var r := tl.do_act(v, b, String((e["act"] as Dictionary)["id"]))
			if bool(r.get("ok", false)):
				out["acts"] += 1
				out["cp"] += _purse() - c + int((e["act"] as Dictionary).get("cost", 0))
				for x: Dictionary in r["applied"]:
					if String(x["key"]) == "good":
						out["worth"] += int(ValleySurfaces.BASE_PRICES[StringName(String(x["value"][0]))]) * int(x["value"][1])
	return out


func _noon() -> void:
	for _i in 30:
		if absf(TownLife.hour_of(v) - 10.0) < 1.0:
			return
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(8)


func _lord() -> void:
	var fl: Object = v.session.progression.faction_ledger
	var fid := ValleyRankVerbs.of(v.session).home_faction(v.local_slot)
	(fl.call(&"get_faction_rep", v.local_slot, fid) as Dictionary)["rank_index"] = 3
	((fl._slots[v.local_slot]["factions"] as Dictionary)[fid] as Dictionary)["rank_index"] = 3
	await _noon()
	var by: Array = TownCatalog.top()["lord"]["a_day"]
	var wealth := 0
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == TownLife.VALLEY_SID:
			wealth = int(b["wealth"])
	var r := _round()
	_gate("CE2", tl.rank_of(v) >= 3 and int(r["acts"]) > 0 and int(r["cp"]) <= int(by[wealth]) and int(r["dues"]) > 0,
		"a lord's round of the town: no more than it bears", [r, "bears", by[wealth], "wealth", wealth])
	var kept: Dictionary = TownLifeLog.of(v.session).to_dict(v.local_slot)
	var other := TownLifeLog.new()
	other.from_dict(v.local_slot, JSON.parse_string(JSON.stringify(kept)))
	_gate("CE4", int(other.part(v.local_slot, "dues").get(TownLife.VALLEY_SID, {}).get("cp", 0)) >= int(r["cp"]) and int(r["cp"]) > 0, "a save keeps what he took", other.part(v.local_slot, "dues"))
	ValleyOrientation.pass_minutes(v, 1440)
	await D.frames(10)
	await _noon()
	TownCatalog.top()["lord"]["a_day"] = []
	var p := _round()
	TownCatalog.top()["lord"]["a_day"] = by
	_gate("CE2p", int(p["cp"]) > 2 * int(by[wealth]), "planted: with no bound, the round of the next day", p)
	ValleyOrientation.pass_minutes(v, 1440)
	await D.frames(10)
	await _noon()
	var n := _round()
	_gate("CE2", int(n["acts"]) > 0 and int(n["cp"]) <= int(by[wealth]), "and tomorrow it gives again", n)


## Sells `ids` to the smith one by one: {cp, sold, no (his words when he would not)}.
func _sell(ids: Array, forgetful := false) -> Dictionary:
	var out := {"cp": 0, "sold": 0, "no": ""}
	for id: int in ids:
		var shop := ItemTrade.open(v.session, v.local_slot, "smith")
		if forgetful:
			shop._record().erase("paid")
			shop._record().erase("makes")
		var r := shop.sell(id)
		if bool(r["ok"]):
			out["cp"] += int(r["got_cp"])
			out["sold"] += 1
		else:
			out["no"] = String(r["error"])
	return out


func _blades(n: int, tier: String, base := "wpn.short.dagger") -> Array:
	var led := v.session.m9_world.item_ledger
	var out: Array = []
	for i in n:
		out.append(int(led.add_item(v.local_slot, GearMaker.make(led.data, base, GearMaker.context(v.session, 0, "middling", 900 + i), {"tier": tier})).get("item_id", 0)))
	return out


func _smith() -> void:
	var purse := ItemTrade.open(v.session, v.local_slot, "smith").day_purse()
	var r := _sell(_blades(16, "common"))
	var more := _sell(_blades(2, "masterwork", "wpn.blade.great"))
	_gate("CE3", int(r["sold"]) > 1 and int(r["cp"]) + int(more["cp"]) <= purse and "another morning" in String(more["no"]), "sixteen daggers of the dead to one smith, then two great swords the same day", [r, more, "purse", purse])
	v.session.chronicle.call(&"advance_days", 1)
	var p := _sell(_blades(16, "common"), true)
	_gate("CE3p", int(p["sold"]) == 16 and int(p["cp"]) > purse and int(p["cp"]) * 2 > int(r["cp"]) * 3, "planted: with nothing written down he takes them all", p)
	v.session.chronicle.call(&"advance_days", 1)
	ItemTrade.open(v.session, v.local_slot, "smith")._record()["paid"] = [int(v.session.chronicle.call(&"get_tick")) / 1440, 0]
	var g := _sell(_blades(3, "masterwork", "wpn.blade.great"))
	_gate("CE3", int(g["sold"]) == 1 and int(g["cp"]) > 300 and "another morning" in String(g["no"]), "of three great pieces one sells in a day, whatever it costs", g)
	var shops: Dictionary = JSON.parse_string(JSON.stringify(v.session.journey["shops"]))
	v.session.journey["shops"] = shops
	_gate("CE4", ItemTrade.open(v.session, v.local_slot, "smith").paid_today() == int(g["cp"]), "a save keeps what the keeper laid out")


func _run() -> void:
	D = TD.new(self, "w_coin_ends")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("CE0", bool(j.get("ok", false)), "Title, New Journey, Begin", j.get("error", ""))
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		await D.frames(60)
		var only := OS.get_environment("CE_ONLY")      # cart | rest: one half, for a quick look
		if only != "rest":
			await _cart()
		if only != "cart":
			await _lord()
			_smith()
	await D.finish()
	print("== W COIN ENDS: %s ==" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
