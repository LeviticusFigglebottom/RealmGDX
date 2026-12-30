extends SceneTree
## Cloud CT, spec rows A40 and V109: a business of one's own, run for its first weeks from New Journey by player commands
## (walk, face, interact, a card's buttons, the wait key, beds, quick save and quick load).
##   OW1  the general shop rents him a frontage: the button names the price, the purse pays it
##   OW2  a stall stands there, apart from walls and from where market day's traders stand; its card opens; nobody is
##        behind it until he hires; prices are set and a hand is hired on the card
##   OW3  planted: before the week is out the till is empty and the card says the week is still running
##   OW4  the week is over: the card's line names takings, wages and levy, they add up to what is in the till, and a
##        first week of n days takes about n sevenths of a whole one
##   OW5  a whole week more; quick save, the till emptied into the purse, quick load: the till is full again, once
##   OW6  he is on the way to profit: in quiet weeks the stall has paid for itself within a season; a week in which a fire
##        or a war kept custom away leaves less, and (OW6b) its line on the card says so
##   OW7  while a week runs the book says each morning what has come in and something of the day before, never the same twice
## Run: godot --headless --path game --script res://tests/townlife/test_town_own_week.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const KIND := "cookshop"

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


func _of(kind: String) -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == kind:
			return b
	return {}


func _open(b: Dictionary) -> String:
	for _i in 6:
		await D.go_to(b)
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return pr
		await D.click("leave")
		await D.frames(30)
	return ""


func _night() -> void:
	await D.to_dusk()
	var inn := _of("inn")
	await _open(inn)
	await D.click("beds")
	for id: String in D.card_ids():
		if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(id):
			break
	await D.click("back")
	await D.click("leave")
	await D.frames(4)


func _money() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _text(id: String) -> String:
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) == id:
			return String(c["text"])
	return ""


func _entry(bid: String) -> Dictionary:
	return TownOwn.entry(TownLifeLog.of(v.session).part(v.local_slot, "own"), bid)


## His stall's page, by walking there and pressing the buttons.
func _manage(bid: String) -> bool:
	var pr := await _open(tl.business(v, bid))
	return pr != "" and await D.click("own:manage:" + bid)


func _shut() -> void:
	await D.click("back")
	await D.click("leave")


func _run() -> void:
	D = TD.new(self, "town_own_week")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("OW0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		v.session.surfaces.credit_coin(v.local_slot, 900)   # scaffolding: savings of some weeks' work, and the beds
		await _weeks()
	await D.finish()
	print("TOWN OWN WEEK: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _weeks() -> void:
	var own := tl.handlers["own"] as TownOwn
	var day0 := TownLife.today(v)
	# ---- the lease
	var bid := "%s:own:%s" % [TownLife.VALLEY_SID, KIND]
	await _open(_of("general_shop"))
	var asked: bool = await D.click("own:found:" + TownLife.VALLEY_SID)
	var open_id := "own:open:%s:%s" % [TownLife.VALLEY_SID, KIND]
	var said := _text(open_id)
	var m0 := _money()
	var signed: bool = await D.click(open_id)
	var paid := m0 - _money()
	_gate("OW1", asked and signed and paid > 0 and said.contains(str(paid)) and not _entry(bid).is_empty(), "the general shop rents a frontage for the price on the button", "'%s', purse %d -> %d" % [said, m0, _money()])
	await _shut()
	await D.frames(240)
	# ---- the stall
	var b := tl.business(v, bid)
	var st: Dictionary = own.look.get(bid, {})
	var at: Vector3 = b.get("pos", Vector3.ZERO)
	var walls := int(v.ai_director.nav.call(&"box_index_at", Vector2(at.x, at.z), 1.0))
	var vis := tl.handlers["visitors"] as TownVisitors
	var near := 99.0
	for p: Vector3 in vis.spots(tl, v).slice(0, 3):
		near = minf(near, Vector2(p.x - at.x, p.z - at.z).length())
	_gate("OW2a", not st.is_empty() and not bool(st.get("minded", true)) and v.get_node_or_null(TownOwn.NODE) != null and walls < 0 and near >= 4.0,
		"a stall stands there, nobody behind it yet, clear of walls and of the market day's three", "%s, wall box %d, nearest trader %.1f m" % [st, walls, near])
	var page := await _manage(bid)
	var staffed: bool = await D.click("own:staff:" + bid)
	var hire := ""
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]).begins_with("own:hire:") and hire == "":
			hire = String(c["id"])
	var hired: bool = await D.click(hire)
	await D.click("own:manage:" + bid)
	var priced: bool = await D.click("own:markup:low:" + bid) and await D.click("own:markup:fair:" + bid)
	_gate("OW2b", page and staffed and hired and priced and (_entry(bid)["staff"] as Array).size() == 1, "its card opens by the key; a hand is hired and prices are set", String(tl.last_card.get("body", "")).left(120))
	var h := TownLife.hour_of(v)
	await _shut()
	await D.frames(240)
	_gate("OW2c", bool((own.look.get(bid, {}) as Dictionary).get("minded", false)) == TownModel.is_open(b, h), "whoever is hired stands behind it in its hours", "%.1f h, %s" % [h, own.look])
	# ---- the first week
	await _manage(bid)
	_gate("OW3", int(_entry(bid)["till"]) == 0 and String(tl.last_card.get("body", "")).contains(TownOwn.word("page_body_new")) and not await D.click("own:collect:" + bid),
		"planted: before the week is out there is nothing to collect")
	await _shut()
	var nights := 0
	while TownOwn.week_of(TownLife.today(v)) == TownOwn.week_of(day0) and nights < 8:
		await _night()
		nights += 1
	await _manage(bid)
	var e := _entry(bid)
	var l1: Dictionary = (e["ledger"] as Array).back() if not (e["ledger"] as Array).is_empty() else {}
	var body := String(tl.last_card.get("body", ""))
	await _shut()
	_gate("OW4a", not l1.is_empty() and int(l1["net"]) == int(l1["takings"]) - int(l1["wages"]) - int(l1["tax"]) - int(l1["theft"]) and int(e["till"]) == maxi(0, int(l1["net"]))
		and ["takings", "wages", "tax"].all(func(k: String) -> bool: return body.contains(str(int(l1[k])))), "after %d nights the card tells the week, and it adds up" % nights, body.left(160))
	# ---- a whole week
	var w1 := TownLife.today(v)
	nights = 0
	var notes: Array = []
	while TownOwn.week_of(TownLife.today(v)) == TownOwn.week_of(w1) and nights < 8:
		await _night()
		nights += 1
		if nights in [1, 2, 3] and TownOwn.week_of(TownLife.today(v)) == TownOwn.week_of(w1):
			await _manage(bid)
			notes.append(String(tl.last_card.get("body", "")).get_slice("\n", 0))
			await _shut()
	_gate("OW7", notes.size() == 3 and notes[0] != notes[1] and notes[1] != notes[2] and notes.all(func(n: String) -> bool: return n.contains(TownOwn.word("running_line").get_slice("{", 0))),
		"three mornings, three different things in the book", str(notes))
	await _manage(bid)
	e = _entry(bid)
	var l2: Dictionary = (e["ledger"] as Array).back()
	body = String(tl.last_card.get("body", "")).get_slice("\n", 0)
	var told := (l2["hard"] as Array).all(func(c: String) -> bool: return body.contains(TownOwn._trait("hard", c))) and body.contains(TownOwn.word("hard_line").get_slice("{", 0)) == not (l2["hard"] as Array).is_empty()
	_gate("OW6b", told, "the week's line says what kept custom away, and nothing in a quiet week", "%s: %s" % [l2["hard"], body.left(220)])
	await _shut()
	var part := float(7 - posmod(day0, 7)) / 7.0
	var got := float(int(l1.get("takings", 0))) / maxf(1.0, float(int(l2["takings"])))
	_gate("OW4b", int(l2["takings"]) > 0 and absf(got - part) <= 0.25, "founded on day %d of the week, the first took %d of a whole week's %d" % [posmod(day0, 7) + 1, int(l1.get("takings", 0)), int(l2["takings"])], "%.2f for %.2f" % [got, part])
	# ---- saved, collected, loaded
	var till := int(e["till"])
	await D.press(&"quick_save")
	await D.frames(30)
	var m1 := _money()
	await _manage(bid)
	var took: bool = await D.click("own:collect:" + bid)
	var m2 := _money()
	await _shut()
	await D.press(&"quick_load")
	await D.frames(90)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	own = tl.handlers["own"] as TownOwn
	_gate("OW5a", took and till > 0 and m2 - m1 == till and _money() == m1 and int(_entry(bid)["till"]) == till, "the till goes into the purse once: after a quick load both are as saved", "till %d, purse %d -> %d -> %d" % [till, m1, m2, _money()])
	await D.frames(240)
	_gate("OW5b", own.look.has(bid) and not tl.business(v, bid).is_empty(), "the stall stands there after the load")
	await _manage(bid)
	var again: bool = await D.click("own:collect:" + bid)
	_gate("OW5c", again and _money() == m1 + till and int(_entry(bid)["till"]) == 0, "and pays then")
	await _shut()
	# In a town at peace the price is back within a season; in a hard week the card says what kept custom away.
	var quiet := int(TownOwn.week_result(e, int(l2["week"]), {"seed": int(v.session.world_seed), "slot": v.local_slot, "crises": [], "lord": false})["net"])
	var weeks := ceili(float(paid) / maxf(1.0, float(quiet)))
	var hard: Array = l2["hard"]
	_gate("OW6", int(l2["net"]) > 0 and weeks >= 3 and weeks <= 13 and (int(l2["net"]) >= quiet if hard.is_empty() else int(l2["net"]) < quiet),
		"a stall of %d leaves %d in a quiet week and has paid for itself in %d such weeks; this one left %d" % [paid, quiet, weeks, int(l2["net"])],
		"weeks %s; staff %s; crises %s; rival %s" % [str(e["ledger"]), str(e["staff"]), str(tl.crises_at(v, TownLife.VALLEY_SID)), str(e["rival"])])
