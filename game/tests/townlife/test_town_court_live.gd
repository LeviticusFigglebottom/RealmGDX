extends SceneTree
## Cloud CT, the ruler's court as a player meets it (TownCourt, docs/cloud/ct/SEATS.md): New Journey by the menu's buttons, then by keys
## to the hall of a walked place that is its realm's capital today, at eleven in the morning.
##   CT0  New Journey boots, and a place of it is a realm's capital
##   CT1  the hall's keeper says so on the card, and the same row stands on no other house of the place nor in a place that is no capital
##   CT2  the court's page: who rules, the tax, war or peace, as the Chronicle has them, and no {token} left over
##   CT3  the letter: what it costs is on the button, the purse loses that, the button is out after it; the border's quote waives the toll of that
##        realm, and only of that one
##   CT4  F5 and F9: the letter is still his
##   CT5  after its days it is no letter any more (asked of later days, the clock is not turned)
##   CT6  a purse too short: the button says so and takes nothing
##   CT7  at home, where home is a capital, the realm's hall has the letter among its rows; else it has none
##   CT8  the country's records are read: where a place has a seat, the court is in its own hall
##   planted: with every hall a court CT1 fails
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, his purse is filled for the letter.
##   godot --headless --path game --script res://tests/townlife/test_town_court_live.gd [-- seed=1] [preset=free_cities]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _take() -> void:
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	tl = ValleyLife.of(v).provider("townlife") as TownLife


func _to(hour: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(hour - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(30)


func _open(b: Dictionary) -> bool:
	for _i in 5:
		await D.go_to(b)
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return true
		await _shut()
		await D.frames(40)
	return false


func _shut() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await D.click(id)
	if tl.card_open():
		await D.press(&"ui_cancel")


func _courts() -> Array:
	return tl.businesses(v).filter(func(b: Dictionary) -> bool: return not TownCourt.court_of(tl, v, b).is_empty())


func _choice(id: String) -> Dictionary:
	for c: Dictionary in tl.last_card.get("choices", []):
		if String(c["id"]) == id:
			return c
	return {}


func _run() -> void:
	var seed_v := 1
	var knobs := {"preset": "free_cities"}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
	D = TD.new(self, "town_court_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v, knobs)
	var up := bool(j.get("ok", false))
	var at: Array = []
	if up:
		_take()
		var orient := ValleyOrientation.of(v)
		if orient != null:
			orient.choose("skip")
		await D.frames(20)
		at = _courts()
	_gate("CT0", up and not at.is_empty(), "New Journey, %s seed %d: a walked place is a realm's capital" % [knobs["preset"], seed_v], str(at.map(func(b: Dictionary) -> String: return "%s, %s in %s" % [b["name"], b["kind"], tl.town_of(v, String(b["sid"])).get("name", "?")])))
	if up:
		await _home()
	if not at.is_empty():
		await _court(at[0])
	await D.finish()
	print("TOWN COURT LIVE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## The realm's hall at home, by the key at its door.
func _home() -> void:
	var fh := ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
	var r := TownCourt.home_realm(v)
	var q := RealmCollectors.of(v.session).toll_quote(v.local_slot, int(r.get("id", 0)))
	var want := not r.is_empty() and bool(q["stands"]) and int(q["amount"]) > 0
	await _to(11.0)
	var ids: Array = []
	for _i in 5:
		await D.go_to({"pos": fh.hall_pos(v)})
		await D.press(&"interact")
		await D.frames(2)
		ids = Array(D.card_ids())
		if ids.has("motion"):
			break
		await D.press(&"ui_cancel")
		await D.frames(40)
	_gate("CT7", ids.has("motion") and ids.has("court:safe") == want, "the realm's hall at home %s" % ("has the letter" if want else "has none: no capital, or no toll"), "%s; %s" % [r.get("name", "no capital"), str(ids)])
	await D.press(&"ui_cancel")
	await D.frames(4)


## How many houses of each place are courts: one in a capital, none elsewhere.
func _per_place() -> Dictionary:
	var out := {}
	for b: Dictionary in tl.businesses(v):
		out[b["sid"]] = int(out.get(b["sid"], 0)) + int(not TownCourt.court_of(tl, v, b).is_empty())
	return out


func _one_each() -> bool:
	var caps := {}
	var own := {}
	for t: Dictionary in v.session.chronicle.call(&"get_settlements"):
		own[int(t["id"])] = int(t["owner"])
	for r: Dictionary in v.session.chronicle.call(&"get_realms"):
		if bool(r["alive"]) and own.get(int(r["capital"]), 0) == int(r["id"]):
			caps[int(r["capital"])] = true
	var n := _per_place()
	return n.keys().all(func(sid: String) -> bool:
		var id := TownCourt._settlement(tl, v, {"sid": sid})
		return int(n[sid]) <= 1 and (int(n[sid]) == 0 or caps.has(id)))


func _court(b: Dictionary) -> void:
	# Where the country has seats (REALM_COUNTRY=towns) the court is the seat's own hall; it was the town's hall while nobody found the records.
	var recs := TownCourt._records(v)
	var halls: Array = []
	for rec: Dictionary in recs:
		for comp: Dictionary in rec.get("compounds", []) if "s%d" % int(rec.get("settlement_id", 0)) == String(b["sid"]) else []:
			if comp.has("serves"):
				halls.append(String(comp["serves"]["rule"]))
	_gate("CT8", not recs.is_empty() and (halls.is_empty() or halls.has(String(b["building_id"]))), "the country's records are found, and a seat's own hall is its court", "%d places, halls %s, the court in %s" % [recs.size(), str(halls), b["building_id"]])
	var r := TownCourt.court_of(tl, v, b)
	var rid := int(r["id"])
	var p: Vector3 = b["pos"]
	await D.run_to(LJ.ground(v, Vector3(p.x + 6.0, 0.0, p.z + 6.0)))
	await _to(11.0)
	for _d in 8:                                       # not on a day of rest or a feast
		if tl.is_open_now(v, b):
			break
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(20)
	print("  HOME keeps %s" % str(tl.businesses(v).filter(func(x: Dictionary) -> bool: return String(x["sid"]) == TownLife.VALLEY_SID).map(func(x: Dictionary) -> String: return String(x["kind"]))))
	var opened := await _open(b)
	_gate("CT1", opened and not _choice("court:go").is_empty() and String(_choice("court:go")["text"]).contains(String(r["name"])) and _one_each(), "its keeper names the court, and there is one in a capital and none elsewhere",
		"%s; %s; %s" % [opened, str(D.card_ids()), str(_per_place())])
	TownCourt.planted = "anywhere"
	_gate("planted", not _one_each(), "every hall a court is seen")
	TownCourt.planted = ""
	v.session.surfaces.credit_coin(v.local_slot, 2000)      # scaffolding: a purse
	await D.click("court:go")
	var card: Dictionary = tl.last_card
	var pol: Dictionary = v.session.chronicle.call(&"get_realm_policy", rid)
	var told := ", ".join(PackedStringArray((card.get("facts", []) as Array).map(func(f: Dictionary) -> String: return "%s %s" % [f["k"], f["v"]]))) + String(card.get("body", "")) + String(card.get("title", ""))
	print("  CARD %s | %s | %s" % [card.get("title", ""), card.get("facts", []), String(card.get("body", "")).replace("\n", " / ")])
	_gate("CT2", told.contains(String(r["name"])) and (String(r["leader_name"]) == "" or told.contains(String(r["leader_name"]))) and told.contains(str(snappedf(float(pol["tax_rate"]) * 100.0, 0.1)).trim_suffix(".0"))
		and not told.contains("{"), "who rules, the tax, war or peace", "%s, %s" % [r["leader_name"], pol["tax_rate"]])
	var rc := RealmCollectors.of(v.session)
	var before := rc.toll_quote(v.local_slot, rid)
	if not bool(before["stands"]) or int(before["amount"]) <= 0:
		_gate("CT3", not bool(_choice("court:safe").get("enabled", true)), "no toll there, no letter: the button says why", str(_choice("court:safe")))
		return
	var cost := TownCourt.price(int(before["amount"]))
	var purse := TownLife.money_of(v.session, v.local_slot)
	v.session.surfaces.credit_coin(v.local_slot, 3 - purse)
	await _shut()
	await _open(b)
	await D.click("court:go")
	var poor: bool = not bool(_choice("court:safe").get("enabled", true)) and not await D.click("court:safe")
	_gate("CT6", poor and TownLife.money_of(v.session, v.local_slot) == 3, "three copper: the button is out and says so", String(_choice("court:safe").get("hint", "")))
	v.session.surfaces.credit_coin(v.local_slot, 500)
	await _shut()
	await _open(b)
	await D.click("court:go")
	var had := TownLife.money_of(v.session, v.local_slot)
	var lit: bool = String(_choice("court:safe").get("text", "")).contains(str(cost)) and await D.click("court:safe")
	var other := 0
	for r2: Dictionary in v.session.chronicle.call(&"get_realms"):
		if bool(r2["alive"]) and int(r2["id"]) != rid:
			other = int(r2["id"])
	var q := rc.toll_quote(v.local_slot, rid)
	_gate("CT3", lit and TownLife.money_of(v.session, v.local_slot) == had - cost and not bool(_choice("court:safe").get("enabled", true)) and not bool(before["waived"]) and bool(q["waived"])
		and not bool(rc.toll_quote(v.local_slot, other)["waived"]), "%d copper for thirty days without that realm's toll" % cost, "%s; %s" % [q["waive"], String(tl.last_card.get("body", ""))])
	await _shut()
	await D.press(&"quick_save")
	await D.frames(60)
	await D.press(&"quick_load")
	await D.frames(80)
	_take()
	_gate("CT4", bool(RealmCollectors.of(v.session).toll_quote(v.local_slot, rid)["waived"]), "after F5 and F9 the letter is still his")
	var day := TownCourt._day(v)
	_gate("CT5", TownCourt.safe(v.session, v.local_slot, rid, day + 29) == 1 and TownCourt.safe(v.session, v.local_slot, rid, day + 30) == 0, "thirty days and no more")
