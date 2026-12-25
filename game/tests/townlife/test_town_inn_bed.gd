extends SceneTree
## Cloud W (QA's audit 10, rows 2 and 3): a bed for the night at a country town's inn, by keys from New Journey. The door says "Take a
## room", so the first page has the bed; the morning has a word of the night, and the bell he hears is the town's he lies in.
##   IB0  New Journey boots the near country; a place in it has an inn
##   IB1  in the afternoon the first page has the bed, not to be had, and says from when
##   IB2  after dusk it can be had: the cheapest that is left, at the shelf's own price, and the hint names the dearer room
##   IB3  with an empty purse it says what a bed costs, what he holds and what he can do
##   IB4  one press: he pays that price once, wakes in the morning on the first page, with a word of the night, the hour, the weather
##   IB5  the dawn bell names the town he lies in, and no other
##   IB6  the dearer room, bought under "Buy", wakes him on the same page; and so does the bed on the door's other card, at one price
##   IB7  a shop shut on the day of rest says so, at its door, on its card and on the board
## Planted (TownLife.planted): "shelf" and "home_bell" are caught by IB1, IB4 and IB5's checks, "no_why" by IB7's.
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, the purse is set. The nights pass
## behind the loading card, as in a window.
##   godot --headless --path game --script res://tests/townlife/test_town_inn_bed.gd [-- seed=1]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var inn := {}
var town := ""                    # the inn's town by name
var heard := {}                   # every line the HUD's toast has shown -> true
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail.replace("\n", " / ") + "]") if detail != "" else ""])


func _listen() -> void:
	if v == null or not is_instance_valid(v) or v.hud == null:
		return
	var l: Variant = v.hud.get(&"_status_toast_lbl")
	for line: String in ((l as Label).text if l is Label else "").split("\n", false):
		heard[line] = true


func _to(hour: float) -> void:
	ValleyOrientation.pass_minutes(v, roundi(fposmod(hour - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(60)


func _purse(n: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, n - TownLife.money_of(v.session, v.local_slot))


func _money() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _shut() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await D.click(id)


## E at the door of `b` until its own card is up; the prompt he read there. Somebody may stand before the door and be spoken to by the
## same key: then he steps to the side until the key names the house.
func _door(b: Dictionary) -> String:
	var pr := ""
	await _shut()
	for i in 24:
		var at: Vector3 = b["pos"]
		var a := TAU * float(i) / 8.0
		if i % 8 == 0:
			await D.go_to({"pos": at})
		else:
			await D.run_to(at + Vector3(sin(a), 0.0, cos(a)) * 1.4, at)
		await D.frames(20)
		pr = D.prompt()
		if not pr.contains(String(b["name"])):
			continue
		await D.press(&"interact")
		if tl.card_open() and String(tl._talk.get("bid", "")) == String(b["bid"]):
			return pr
		await D.press(&"ui_cancel")
		await D.frames(30)
	print("  NOTE at %s, %.1f h: no card, '%s', %s (a window: %s)" % [b["name"], TownLife.hour_of(v), pr, str(D.card_ids()), v._is_any_modal_open()])
	return pr


func _choice(id: String) -> Dictionary:
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) == id:
			return c
	return {}


func _sum(text: String) -> int:
	var m := RegEx.create_from_string("(\\d+)").search(text)
	return int(m.get_string(1)) if m != null else -1


## The night goes by behind the loading card; until he may move again.
func _slept_until_morning(day: int) -> void:
	for _i in 6000:
		await process_frame
		if TownLife.today(v) > day and not ValleyPassage.is_running(v) and tl.card_open():
			break
	await D.frames(150)


## What is wrong with the page he wakes on, "" when nothing.
func _bad_morning(day: int) -> String:
	var body := String(tl.last_card.get("body", ""))
	var h := TownLife.hour_of(v)
	if TownLife.today(v) != day + 1 or h < 6.5 or h > 8.0:
		return "it is day %d (from %d), %.1f h" % [TownLife.today(v), day, h]
	if not tl.card_open() or not Array(D.card_ids()).has("buy") or Array(D.card_ids()).has("back"):
		return "not the first page: %s" % str(D.card_ids())
	if body.contains("You buy") or not body.contains("slept") or not body.contains("07:"):
		return "no word of the night"
	var sky := String((TownCatalog.top()["woke_sky"] as Dictionary).get(WeatherActs.state(v.session), "?"))
	return "" if body.contains(sky) and String(tl.last_card["subtitle"]).contains(String(inn["keeper"])) else "neither weather nor keeper"


## The bells he heard, by the towns they name: whether it was this one and no other.
func _bell_ok() -> bool:
	var bells := heard.keys().filter(func(l: String) -> bool: return l.contains("dawn bell"))
	return not bells.is_empty() and bells.all(func(l: String) -> bool: return l.contains(town))


func _run() -> void:
	var seed_v := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
	D = TD.new(self, "town_inn_bed_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v)
	v = D.v
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		for t: Dictionary in tl.towns(v):
			for b: Dictionary in t["businesses"]:
				if inn.is_empty() and String(b["kind"]) == "inn" and String(b["sid"]) != TownLife.VALLEY_SID and TownCatalog.tier_index(String(t["town"]["tier"])) >= TownCatalog.tier_index("village"):
					inn = b
					town = String(t["town"]["name"])
	_gate("IB0", not inn.is_empty(), "New Journey, seed %d: %s in %s" % [seed_v, inn.get("name", "no inn"), town])
	if not inn.is_empty():
		process_frame.connect(_listen)
		var orient := ValleyOrientation.of(v)
		if orient != null:
			orient.choose("skip")
		v.hours_behind_card = true
		await _nights()
		await _rest_day()
	print("TOWN INN BED: %d/%d passed" % [checks - fails, checks])
	TownLife.planted = ""
	await D.finish()
	quit(1 if fails > 0 else 0)


func _nights() -> void:
	_purse(300)
	await D.run_to(LJ.ground(v, inn["pos"]), Vector3.INF, 3.0)
	await _to(15.0)
	var pr := await _door(inn)
	var row := _choice("bed")
	_gate("IB1", pr.contains("Take a room") and not row.is_empty() and not bool(row["enabled"]) and String(row["hint"]).contains("18:00"), "by day the first page has the bed, and says from when", "%s | %s" % [pr, str(row)])
	await _shut()
	await _to(20.7)
	await _door(inn)
	row = _choice("bed")
	var ids := Array(D.card_ids())
	await D.click("buy")
	var beds: Array = (tl.last_card["choices"] as Array).filter(func(c: Dictionary) -> bool:
		return String(c["id"]).begins_with("buy:") and TownModel.sleeps(TownModel.row_of(inn, String(c["id"]).substr(4)).get("use", {})) and bool(c["enabled"]))
	beds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _sum(String(a["text"]).get_slice("—", 1)) < _sum(String(b["text"]).get_slice("—", 1)))
	var price := _sum(String(row.get("text", "")))
	var named := beds.size() < 2 or String(row.get("hint", "")).contains(String(beds[-1]["text"]).get_slice(" —", 0))
	_gate("IB2", not beds.is_empty() and bool(row.get("enabled", false)) and price == _sum(String(beds[0]["text"]).get_slice("—", 1)) and named, "after dusk: the cheapest bed on the shelf, and the dearer room is named", "%s | %s" % [str(row), str(beds.map(func(c: Dictionary) -> String: return c["text"]))])
	await _shut()
	TownLife.planted = "shelf"
	await _door(inn)
	_gate("IB1p", _choice("bed").is_empty(), "planted: a first page without a bed is seen")
	TownLife.planted = ""
	await _shut()
	_purse(price - 1)
	await _door(inn)
	row = _choice("bed")
	_gate("IB3", not row.is_empty() and not bool(row["enabled"]) and String(row["hint"]).contains(str(price)) and String(row["hint"]).contains(str(price - 1)) and String(row["hint"]).length() > 60, "a copper short: what it costs, what he holds, what he can do", str(row))
	await _shut()
	_purse(300)
	# ---- the night
	await _door(inn)
	var day := TownLife.today(v)
	heard.clear()
	var went: bool = ids.has("bed") and await D.click("bed")
	await _slept_until_morning(day)
	var bad := _bad_morning(day)
	_gate("IB4", went and bad == "" and _money() == 300 - price, "one press, %d coppers, and he wakes with a word of the night" % price, "%s | paid %d | %s" % [bad, 300 - _money(), tl.last_card.get("body", "")])
	_gate("IB5", _bell_ok(), "the bell of %s, and no other" % town, str(heard.keys()))
	_gate("IB1", not bool(_choice("bed").get("enabled", true)), "after a sleep no second one", str(_choice("bed")))
	await _shut()
	_gate("IB4", not tl.card_open() and not v._is_any_modal_open(), "and he walks away from it")
	# ---- the dearer room, under Buy
	if beds.size() > 1:
		_purse(300)
		await _to(21.0)
		await _door(inn)
		await D.click("buy")
		day = TownLife.today(v)
		await D.click(String(beds[-1]["id"]))
		await _slept_until_morning(day)
		bad = _bad_morning(day)
		_gate("IB6", bad == "" and _money() == 300 - _sum(String(beds[-1]["text"]).get_slice("—", 1)), "the dearer room wakes him on the same page", "%s | paid %d | %s" % [bad, 300 - _money(), tl.last_card.get("body", "")])
		await _shut()
	# ---- the door's other card (SettlementServices), which of the two answers hangs on a step to the side
	_purse(300)
	await _to(20.0)
	var svc := SettlementServices.of(v)
	var pts := SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v), Vector2(inn["pos"].x, inn["pos"].z)).filter(func(p: Dictionary) -> bool:
		return String(p["kind"]) == "bed" and String((p["service"] as Dictionary)["building"]) == String(inn["building_id"]))
	if pts.is_empty():
		print("  NOTE the inn has no second card here")
	else:
		var want := int(tl.bed_offer(v, inn)["price"])
		svc.open_inn_card(pts[0])
		await D.frames(4)
		day = TownLife.today(v)
		var pressed: bool = await D.click("sleep")
		await _slept_until_morning(day)
		bad = _bad_morning(day)
		_gate("IB6", pressed and bad == "" and _money() == 300 - want, "and so does the bed on the door's other card, at one price", "%s | paid %d of %d | %s" % [bad, 300 - _money(), want, tl.last_card.get("body", "")])
		await _shut()
	# ---- planted: a night as it was
	_purse(300)
	await _to(21.0)
	await _door(inn)
	await D.click("buy")
	day = TownLife.today(v)
	TownLife.planted = "shelf"
	await D.click(String(beds[0]["id"]))
	await _slept_until_morning(day)
	_gate("IB4p", _bad_morning(day).begins_with("not the first page"), "planted: waking on the price list is seen", _bad_morning(day))
	await _shut()
	heard.clear()
	TownLife.planted = "home_bell"
	await _to(5.5)
	await _to(8.0)
	await D.frames(120)
	_gate("IB5p", not _bell_ok(), "planted: Belorgard's bell, heard here, is caught", str(heard.keys()))
	TownLife.planted = ""


## The next day of rest of a place that keeps one: a house shut for it, at noon.
func _rest_day() -> void:
	var shop := {}
	for _d in 8:
		await _to(12.9)
		for t: Dictionary in tl.towns(v):
			for b: Dictionary in t["businesses"]:
				if shop.is_empty() and String(b["sid"]) != TownLife.VALLEY_SID and String(b["kind"]) == "general_shop" and bool(tl.rhythm_at(v, String(b["sid"])).get("rest_day", false)) and not tl.is_open_now(v, b):
					shop = b
		if not shop.is_empty():
			break
		await _to(5.0)
	if shop.is_empty():
		print("  NOTE nobody here keeps a day of rest: IB7 is not asked")
		return
	await D.run_to(LJ.ground(v, shop["pos"]), Vector3.INF, 3.0)
	for plant: String in ["", "no_why"]:
		TownLife.planted = plant
		await _shut()
		var pr := await _door(shop)
		var card := String(tl.last_card.get("body", ""))
		await _shut()
		(tl.handlers["board"] as Object).call(&"_find", tl, v, {"bid": "", "sid": shop["sid"], "keeper": ""}, "")
		var on_board := String(_choice("board:go:market").get("hint", ""))
		await _shut()
		var ok := pr.contains("day of rest") and card.contains("day of rest") and on_board.contains("day of rest")
		_gate("IB7" + ("p" if plant != "" else ""), ok == (plant == ""), "shut at noon, and why" if plant == "" else "planted: shut without a why is caught", "%s | %s | %s" % [pr, card, on_board])
	TownLife.planted = ""
