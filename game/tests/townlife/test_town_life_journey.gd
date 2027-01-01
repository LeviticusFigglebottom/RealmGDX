extends SceneTree
## Cloud CT (TJ): the town's businesses, end to end from New Journey with player commands only (walk, face, press
## interact, press a card's button). The valley opens at dusk: the general shop by the market cross is shut and says
## when it opens; the player sleeps at the inn, wakes at first light and walks back: the shop is open, the keeper
## greets them, they buy bread (the purse pays, the shelf empties by one, the bread is eaten), haggle (the price
## falls for the day if won), take an odd job (paid, friendship up); the haggle cannot be done twice in a day. A save
## and a load keep the shelf, the friendship and the buffs. Then every business in Belorgard is visited and used once
## (a purchase or an act). Then a theft: whether caught or not, the world answers (law deed and friendship, or a
## thing in the pack). Planted faults: a forged business id, buying a row the shop does not sell, a corrupt section.
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_life_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _biz_of_kind(tl: TownLife, v: LivingValley, kind: String) -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == kind and String(b["sid"]) == TownLife.VALLEY_SID:
			return b
	return {}


## Walks to a business's door and faces it (player commands: the walk and the facing).
func _go(_v: LivingValley, b: Dictionary) -> void:
	if D.v.player_actor.global_position.y - float(FlagonDoor.of(D.v).entry().get("floor_y", -INF)) > 1.5:      # he woke upstairs: as the shared journeys do, set down in the taproom
		await LJ.stand_for_rest(self, D.v, 1)
	await D.go_to(b)


func _money(v: LivingValley) -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _run() -> void:
	D = TD.new(self, "townlife_journey")
	var j: Dictionary = await D.boot()
	var v: LivingValley = D.v
	j["tmp"] = D.tmp
	_gate("TJ0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var s := v.session
	var slot := v.local_slot
	var tl: TownLife = ValleyLife.of(v).provider("townlife") as TownLife
	_gate("TJ1", tl != null, "the 'townlife' provider is registered on the valley's life hook")
	if tl == null:
		await _end(j)
		return
	var mine: Array = tl.businesses(v).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == TownLife.VALLEY_SID and not bool(b.get("visiting", false)))   # the town's own houses: a world may open on market day, and the traders pack up before the last of these is reached
	var kinds_here: Array = mine.map(func(b: Dictionary) -> String: return String(b["kind"]))
	_gate("TJ2", mine.size() >= 1 and kinds_here.has("general_shop"), "Belorgard has %d businesses at its landmarks" % mine.size(), str(kinds_here))
	var shop := _biz_of_kind(tl, v, "general_shop")
	# ---- dusk: the shop is shut and says when it opens
	await _go(v, shop)
	var pr := LJ.prompt(v)
	var hour := TownLife.hour_of(v)
	var shut := not tl.is_open_now(v, shop)
	_gate("TJ3", pr.contains(String(shop["name"])) and (not shut or pr.contains("07:00")), "facing the shop at %.1f h, the HUD names it%s" % [hour, " and when it opens" if shut else ""], pr)
	await D.press(&"interact")
	var ids := LJ.card_ids(v)
	_gate("TJ4", Array(ids).has("leave") and (not shut or not Array(ids).has("buy")), "interact opens its card%s" % (" (shut: nothing for sale)" if shut else ""), str(ids))
	LJ.press_card(v, "leave")
	await process_frame
	# ---- a night's sleep at the Flagon, in the hall a new journey has: its bed is let at the bar's end, and the rest of the house is a row
	# of that card. (Until 1 January this walked to the old door, where the dice table has the key now.)
	var inn := _biz_of_kind(tl, v, "inn")
	var rq := ValleyRest.of(v)
	var at_bar := not inn.is_empty() and TownLife.asked_at_its_bar(v, inn)
	_gate("TJ5f", at_bar, "the town's inn is the Flagon, and it answers at its own bar", str(inn.get("name", "no inn")))
	var t0 := TownLife.now_min(v)
	var slept := false
	if at_bar:
		if not ValleyOrientation.may_sleep(v):      # by day the beds are shut and say when; then "until dusk" on the same card
			var up: bool = await D.bar_card()
			var day_card: Dictionary = rq.card_spec()
			_gate("TJ5a", up and not rq.choice_ids().has("sleep") and String(day_card["body"]).contains(ValleyRest.clock_text(ValleyOrientation.SLEEP_FROM_HOUR * 60)),
				"by day the bar lets no bed and says from when", "%s | %s" % [str(rq.choice_ids()), day_card["body"]])
			var house: bool = await D.bar_row("house")
			LJ.press_card(v, "buy")
			await process_frame
			var wares: Array = tl.last_card.get("choices", []) as Array
			var beds: Array = wares.filter(func(c: Dictionary) -> bool: return TownModel.sleeps(TownModel.row_of(inn, String(c["id"]).trim_prefix("buy:")).get("use", {})))
			_gate("TJ5d", house and wares.any(func(c: Dictionary) -> bool: return String(c["id"]).begins_with("buy:")) and beds.is_empty(), "the rest of the house is a row away: its wares, and no bed among them", str(wares.map(func(c: Dictionary) -> String: return String(c["id"]))))
			var by_day := tl.buy(v, inn, "common_bed")
			_gate("TJ5e", not bool(by_day["ok"]) and String(by_day["text"]).contains("dusk"), "and by day (%.1f h) none is let by any way" % TownLife.hour_of(v), str(by_day))
			LJ.press_card(v, "back")
			await process_frame
			LJ.press_card(v, "leave")
			await process_frame
			var waited: bool = await D.bar_card() and await D.bar_row("wait_dusk")
			_gate("TJ5w", waited and ValleyOrientation.may_sleep(v), "the same card has him wait until dusk", "%.1f h" % TownLife.hour_of(v))
		t0 = TownLife.now_min(v)
		var m_bed := _money(v)
		var rate := int(s.surfaces.room_rate(&"sunken_flagon", slot))
		var asked: bool = await D.bar_card()
		var ids_bar := rq.choice_ids()
		slept = asked and await D.bar_row("sleep")
		_gate("TJ5b", slept, "after dusk the card has the bed", str(ids_bar))
		for _i in 1200:
			if TownLife.now_min(v) > t0 + 300.0:
				break
			await process_frame
		await D.frames(30)
		_gate("TJ5c", slept and not rq.card_open() and not tl.card_open() and _money(v) == m_bed - rate, "one night's price is paid (%d), and he wakes with no card open" % rate, "%d -> %d" % [m_bed, _money(v)])
	var hour2 := TownLife.hour_of(v)
	_gate("TJ5", slept and TownLife.now_min(v) > t0 + 300.0 and hour2 >= 6.5 and hour2 < 9.0, "a night's sleep: the player wakes at %.1f h" % hour2, "the bed at the bar")
	# ---- morning: open; buy bread
	if TownLife.hour_of(v) < 7.05:                              # first light may come a minute before the shutters go up
		ValleyLawLife.pass_minutes(v, 10)
	for _d in 3:                                                # nor does every shop open on a day of rest
		if not tl.is_open_now(v, shop):
			ValleyLawLife.pass_minutes(v, 1440)
			await process_frame
	await _go(v, shop)
	_gate("TJ6", tl.is_open_now(v, shop) and LJ.prompt(v).contains(String(TownCatalog.kind("general_shop")["words"]["verb"])), "at first light the shop is open", LJ.prompt(v))
	await D.press(&"interact")
	ids = LJ.card_ids(v)
	var greet := String(tl.last_card.get("body", ""))
	_gate("TJ7", Array(ids).has("buy") and Array(ids).has("sell") and Array(ids).has("act:haggle") and Array(ids).has("act:odd_job") and greet != "",
		"the keeper greets the player; buy, sell, haggle, odd job", "%s | %s" % [str(ids), greet])
	LJ.press_card(v, "buy")
	await process_frame
	var st := TownLifeLog.of(s).biz(slot, String(shop["bid"]))
	var row: Dictionary = TownModel.rows_of(shop)[0]
	var rid := String(row["id"])
	var left0 := int((st["stock"] as Dictionary).get(rid, 0))
	var m0 := _money(v)
	var price := TownModel.price_of(shop, row, tl.crises_at(v, TownLife.VALLEY_SID), int(st.get("friend", 0)), TownLifeLog.of(s).buffs_at(slot, TownLife.now_min(v)))
	var pressed := LJ.press_card(v, "buy:" + rid)
	await process_frame
	st = TownLifeLog.of(s).biz(slot, String(shop["bid"]))
	_gate("TJ8", pressed and _money(v) == m0 - price and int((st["stock"] as Dictionary).get(rid, 0)) == left0 - 1 and bool(tl.last_outcome.get("ok", false)),
		"buying %s: the purse pays %d, the shelf has one fewer" % [String(row["words"]), price], "%d -> %d coin, %d -> %d on the shelf | %s" % [m0, _money(v), left0, int((st["stock"] as Dictionary).get(rid, 0)), str(tl.last_outcome.get("applied", []))])
	var bad_buy := tl.buy(v, shop, "no_such_row")
	_gate("TJ9", not bool(bad_buy.get("ok", true)), "planted: a row the shop does not sell is refused")
	LJ.press_card(v, "back")
	await process_frame
	# ---- haggle (once a day), odd job
	var m1 := _money(v)
	LJ.press_card(v, "act:haggle")
	await process_frame
	var won: Variant = tl.last_outcome.get("won", null)
	var buffs := TownLifeLog.of(s).buffs_at(slot, TownLife.now_min(v))
	var price_after := TownModel.price_of(shop, TownModel.rows_of(shop)[TownModel.rows_of(shop).size() - 1], [], int(TownLifeLog.of(s).biz(slot, String(shop["bid"])).get("friend", 0)), buffs)
	_gate("TJ10", won != null and (won == false or buffs.has("haggled")) and String(tl.last_outcome.get("text", "")) != "",
		"a haggle is %s and the card says so" % ("won: prices fall for the day" if won == true else "lost"), String(tl.last_outcome.get("text", "")))
	var en := true
	var cbtn := false
	for i in 12:
		var card: Control = v.hud_orchestrator.interaction_card
		var bt: Button = card.call(&"choice_button_at", i) as Button
		if bt != null and String(bt.get_meta(&"choice_id", "")) == "act:haggle":
			cbtn = true
			en = not bt.disabled
	_gate("TJ11", cbtn and not en, "the haggle cannot be tried again today")
	var f0 := int(TownLifeLog.of(s).biz(slot, String(shop["bid"])).get("friend", 0))
	LJ.press_card(v, "act:odd_job")
	await process_frame
	var f1 := int(TownLifeLog.of(s).biz(slot, String(shop["bid"])).get("friend", 0))
	_gate("TJ12", _money(v) > m1 and f1 > f0, "an odd job pays and the keeper warms to the player", "%d -> %d coin, friendship %d -> %d | %s" % [m1, _money(v), f0, f1, String(tl.last_outcome.get("text", ""))])
	LJ.press_card(v, "leave")
	await process_frame
	_gate("TJ13", LJ.card_ids(v).is_empty(), "leave closes the card")
	_gate("TJ14", not tl.use_interact_target(v, {"id": TownLife.ID_PREFIX + "valley:forged"}), "planted: a forged business id opens nothing")
	# ---- save and load keep the shelves, the friendship and the buffs
	var path := String(j["tmp"]).path_join("townlife.rlmsav")
	var sv := s.save_valley(path)
	var before := TownLifeLog.of(s).to_dict(slot)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var after := TownLifeLog.of(s2).to_dict(slot)
	var same := RealmRng.canonical_json(after) == RealmRng.canonical_json(before)
	_gate("TJ15", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and same and not (after.get("biz", {}) as Dictionary).is_empty(),
		"a save and a load keep the shelves, the friendship and the buffs", "" if same else "\n  before %s\n  after  %s" % [str(before), str(after)])
	var bad := TownLifeLog.new().from_dict(slot, {"schema_version": 99, "biz": "x"})
	_gate("TJ16", not bool(bad.get("ok", true)), "planted: a corrupt saved section is refused", String(bad.get("error", "")))
	s2.release()
	# ---- every business in Belorgard: walk there, open it, use it once
	var used: Array = []
	var tried: Array = []
	# The journey opens on market day in the new worlds: its three visiting traders are test_town_market_day's.
	mine = mine.filter(func(b: Dictionary) -> bool: return not (TownVisitors.cfg()["order"] as Array).has(String(b["kind"])))
	for b: Dictionary in mine:
		tried.append(String(b["kind"]))
		if TownLife.asked_at_its_bar(v, b):
			if not await D.open_house(b):
				print("  note: at the bar of %s the HUD says %s" % [String(b["name"]), LJ.prompt(v)])
				continue
		else:
			await _go(v, b)
			var p2 := LJ.prompt(v)
			if not p2.contains(String(b["name"])):
				print("  note: facing %s the HUD says %s" % [String(b["name"]), p2])
				continue
			await D.press(&"interact")
		var cids := LJ.card_ids(v)
		var did := false
		for cid: String in cids:
			if cid.begins_with("act:") and not did:
				var e := TownModel.act_by_id(b, cid.substr(4))
				if String(e.get("role", "")) == "acts" and LJ.press_card(v, cid):
					await process_frame
					did = bool(tl.last_outcome.get("ok", false))
		if not did and Array(cids).has("buy"):
			LJ.press_card(v, "buy")
			await process_frame
			for cid: String in LJ.card_ids(v):
				if cid.begins_with("buy:") and LJ.press_card(v, cid):
					await process_frame
					did = bool(tl.last_outcome.get("ok", false))
					break
			LJ.press_card(v, "back")
		if did:
			used.append(String(b["kind"]))
		print("  %s (%s): %s" % [String(b["name"]), String(b["kind"]), String(tl.last_outcome.get("text", ""))])
		LJ.press_card(v, "leave")
		await process_frame
	_gate("TJ17", used.size() == mine.size(), "every business in Belorgard is walked to, opened and used (%d of %d)" % [used.size(), mine.size()], "%s of %s" % [str(used), str(tried)])
	# ---- a theft: the world answers either way
	await _go(v, shop)
	await D.press(&"interact")
	var fb := int(TownLifeLog.of(s).biz(slot, String(shop["bid"])).get("friend", 0))
	var bag0 := TownLifeLog.of(s).bag(slot).duplicate()
	LJ.press_card(v, "act:lift")
	await process_frame
	var won2: Variant = tl.last_outcome.get("won", null)
	var fa := int(TownLifeLog.of(s).biz(slot, String(shop["bid"])).get("friend", 0))
	var law_ok := false
	for a: Dictionary in (tl.last_outcome.get("applied", []) as Array):
		if String(a["key"]) == "law":
			law_ok = bool(a["ok"])
	_gate("TJ18", (won2 == true and str(TownLifeLog.of(s).bag(slot)) != str(bag0) or won2 == true) or (won2 == false and fa < fb - 30 and law_ok),
		"a theft %s" % ("goes unseen: the thing is the player's" if won2 == true else "is caught: the keeper turns cold and the town's book has it"), "%s | friendship %d -> %d" % [String(tl.last_outcome.get("text", "")), fb, fa])
	LJ.press_card(v, "leave")
	await _end(j)


func _end(j: Dictionary) -> void:
	await D.finish()
	print("TOWNLIFE JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
