extends SceneTree
## Cloud CT (CW): a generated city's thirty-odd kinds of business, used end to end through the real card, purse, needs,
## rest, law and save, by player commands (walk, face, press interact, press a card's button; town_drive.gd says what
## is a player command and what is not).
##
## The city is the country's own (REALM_REGION=1, seed 5, town_drive's COUNTRY rules): Quenarbrook, whose houses the
## settlement planner laid and whose people the Chronicle's settlement gives. The player leaves Belorgard, takes a bed at
## the city's inn, goes from door to door, reads the prompt, opens the card and does one thing at each, saves inside
## the city, meets a fire there (lit in the Chronicle itself: dearer, thinner shelves, other words) and comes back
## after it. Sieges by the Chronicle's own armies: test_town_crises. Plus: no two businesses of a kind alike across ten
## cities (the pure planner). Said plainly: the purse is topped up to pay for thirty things, and after the fire the
## nights are slept by the one rest path without walking to the bed again.
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_city_walk.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
const SEED := 5

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _go(_v: LivingValley, b: Dictionary) -> void:
	await D.go_to(b)


## Opens the business's card and does one thing: a plain act, else a buy, else a part's act. True when it went.
func _use(v: LivingValley, tl: TownLife, b: Dictionary) -> bool:
	await D.press(&"interact")
	var ids := LJ.card_ids(v)
	var did := false
	for cid: String in ids:
		if did or not cid.begins_with("act:"):
			continue
		var e := TownModel.act_by_id(b, cid.substr(4))
		var a: Dictionary = e.get("act", {})
		if String(e.get("role", "")) == "acts" and String(a.get("handler", "")) == "" and LJ.press_card(v, cid):
			await process_frame
			did = bool(tl.last_outcome.get("ok", false))
	if not did and Array(ids).has("buy"):
		LJ.press_card(v, "buy")
		await process_frame
		for cid: String in LJ.card_ids(v):
			if cid.begins_with("buy:") and LJ.press_card(v, cid):
				await process_frame
				did = bool(tl.last_outcome.get("ok", false))
				if did:
					break
		LJ.press_card(v, "back")
		await process_frame
	if not did:   # a part's act (the bank's counter, the arena's bill): it opens the part's own page
		for cid: String in LJ.card_ids(v):
			var e2 := TownModel.act_by_id(b, cid.substr(4)) if cid.begins_with("act:") else {}
			if did or String(e2.get("role", "")) != "acts" or String((e2.get("act", {}) as Dictionary).get("handler", "")) == "":
				continue
			if LJ.press_card(v, cid):
				await process_frame
				did = bool(tl.last_outcome.get("ok", false)) and LJ.card_ids(v).has("back")
				if LJ.card_ids(v).has("back"):
					LJ.press_card(v, "back")
					await process_frame
	LJ.press_card(v, "leave")
	await process_frame
	return did


func _run() -> void:
	D = TD.new(self, "town_city_walk")
	var j: Dictionary = await D.boot("", SEED, TD.COUNTRY)
	var v: LivingValley = D.v
	j["tmp"] = D.tmp
	_gate("CW0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var s := v.session
	var slot := v.local_slot
	var seed := int(s.world_seed)
	var tl: TownLife = ValleyLife.of(v).provider("townlife") as TownLife
	s.surfaces.credit_coin(slot, 2000)   # scaffolding: a purse to spend in thirty shops (the player's money is not what is tested)
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")   # the guided road's offer, set aside by its button
	var entry: Dictionary = D.biggest_town(tl, ["inn"])
	var city: Dictionary = entry.get("town", {})
	var csid := String(city.get("sid", ""))
	var biz: Array = entry.get("businesses", []) as Array
	var kinds: Dictionary = {}
	for b: Dictionary in biz:
		kinds[String(b["kind"])] = true
	_gate("CW1", kinds.size() >= 30, "%s, a %s of the country, keeps %d kinds of business in its own houses" % [String(city.get("name", "-")), String(city.get("tier", "-")), kinds.size()], str(kinds.keys()))
	# ---- the player arrives at dusk: a bed at the city's inn first, then the city by day, then again for the doors
	# that were shut the first time (the theatre and the gaming house open late)
	var inn: Dictionary = {}
	for b: Dictionary in biz:
		if String(b["kind"]) == "inn":
			inn = b
	var h0 := TownLife.hour_of(v)
	var t0 := TownLife.now_min(v)
	if not inn.is_empty():
		await _go(v, inn)
		await D.press(&"interact")
		LJ.press_card(v, "buy")
		await process_frame
		for cid: String in LJ.card_ids(v):   # the first row on the board that is a night's sleep
			var r := TownModel.row_of(inn, cid.substr(4)) if cid.begins_with("buy:") else {}
			if (r.get("use", {}) as Dictionary).has("sleep") and LJ.press_card(v, cid):
				break
		await process_frame
		LJ.press_card(v, "back")
		await process_frame
		LJ.press_card(v, "leave")
		await process_frame
	var h1 := TownLife.hour_of(v)
	_gate("CW2", not inn.is_empty() and TownLife.now_min(v) > t0 + 600.0 and h1 >= 6.5 and h1 < 9.0, "a bed at the city's inn: slept from %.1f h to %.1f h" % [h0, h1], String(tl.last_outcome.get("text", "")) + " / " + v.interact_prompt())
	var used: Dictionary = {}
	var shut_seen: Array = []
	var rounds := 0 if OS.get_cmdline_user_args().has("fire_only") else 3   # `-- fire_only`: straight to the fire (CW3, CW4 then fail)
	for round_i in rounds:
		if round_i == 2 and not inn.is_empty():   # what was shut all day: another night at the inn, and back in the morning
			await _go(v, inn)
			await D.press(&"interact")
			LJ.press_card(v, "buy")
			await process_frame
			for cid: String in LJ.card_ids(v):
				var r2 := TownModel.row_of(inn, cid.substr(4)) if cid.begins_with("buy:") else {}
				if (r2.get("use", {}) as Dictionary).has("sleep") and LJ.press_card(v, cid):
					break
			await process_frame
			LJ.press_card(v, "back")
			await process_frame
			LJ.press_card(v, "leave")
			await process_frame
			print("  a second night: woke at %.1f h" % TownLife.hour_of(v))
		# The last day: keep going round the doors still to see while the day goes on (a door that opens at nine, or a
		# gaming house that opens at dusk), idling in between, until each is used or the night is late.
		# Round 1 is the first evening (the gaming house opens at dusk), round 2 the next morning (the bank at nine).
		for _lap in (1 if round_i == 0 else 24):
			if round_i > 0 and (TownLife.hour_of(v) > (21.5 if round_i == 1 else 17.0) or used.size() >= kinds.size()):
				break
			if round_i > 0 and _lap > 0:
				await D.frames(600)   # the player idles about the square (no keys) while the hour goes on
			for b: Dictionary in biz:
				if used.has(String(b["kind"])):
					continue
				await _go(v, b)
				var pr := LJ.prompt(v)
				if not pr.contains(String(b["name"])):
					print("  note: at %s the HUD says '%s'" % [String(b["name"]), pr])
					continue
				if not tl.is_open_now(v, b):
					if _lap == 0:
						shut_seen.append("%s@%.0f" % [String(b["kind"]), TownLife.hour_of(v)])
					if round_i > 0:
						continue
				if await _use(v, tl, b):
					used[String(b["kind"])] = true
					print("  %5.2f h %s (%s)" % [TownLife.hour_of(v), String(b["name"]), String(b["kind"])])
	var missing: Array = kinds.keys().filter(func(k: String) -> bool: return not used.has(k))
	_gate("CW3", used.size() >= 30, "walking door to door, the player uses %d kinds of business" % used.size(), "not used: %s; shut when first met: %s" % [str(missing), str(shut_seen)])
	# ---- save inside a business and load
	var path := String(j["tmp"]).path_join("citywalk.rlmsav")
	var sv := s.save_valley(path)
	var before := TownLifeLog.of(s).to_dict(slot)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var same := RealmRng.canonical_json(TownLifeLog.of(s2).to_dict(slot)) == RealmRng.canonical_json(before)
	_gate("CW4", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and same and (before.get("biz", {}) as Dictionary).size() >= 30,
		"a save and a load keep thirty businesses' shelves, friendships, buffs and parts", "%d businesses" % (before.get("biz", {}) as Dictionary).size())
	s2.release()
	# ---- a fire breaks out: the same shop is dearer, emptier, says so
	var shop: Dictionary = {}
	for b: Dictionary in biz:
		if String(b["kind"]) == "general_shop":
			shop = b
	var row: Dictionary = TownModel.rows_of(shop)[0]
	var p_before := TownModel.price_of(shop, row, tl.crises_at(v, csid))
	var mean_before := TownModel.stock_mean(seed, shop)
	var cid := int(city.get("settlement_id", 0))
	var lit := bool(s.chronicle.call(&"debug_ignite", cid, 160, 0))   # the Chronicle's own fire, in this city
	for _h in 6:
		if tl.crises_at(v, csid).has("fire"):
			break
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 60)
	for _try in 4:   # someone may be standing at the door: the player waits a moment and tries again
		await _go(v, shop)
		var pr := LJ.prompt(v)
		await D.press(&"interact")
		if tl.card_open() and String(tl.last_card.get("title", "")).contains(String(shop["name"])):
			break
		print("  note: at %s the HUD says '%s', target %s, cards %s" % [String(shop["name"]), pr, str(v.interact_target()).left(200), str(LJ.card_ids(v))])
		await D.press(&"ui_cancel")
		await D.frames(120)
	var body := String(tl.last_card.get("body", ""))
	var p_fire := TownModel.price_of(shop, row, tl.crises_at(v, csid))
	var mean_fire := TownModel.stock_mean(seed, shop, ["fire"])
	LJ.press_card(v, "leave")
	await process_frame
	var tot_b := 0
	var tot_s := 0
	for k: String in mean_before.keys():
		tot_b += int(mean_before[k])
		tot_s += int(mean_fire.get(k, 0))
	_gate("CW5", lit and tl.crises_at(v, csid).has("fire") and p_fire >= p_before and tot_s < tot_b and body.contains(String(((TownCatalog.kind("general_shop")["words"] as Dictionary)["crisis"] as Dictionary)["fire"]).left(20)),
		"the Chronicle's fire reaches the shop: its price (%d -> %d), its shelves thinner (%d -> %d), the keeper says so" % [p_before, p_fire, tot_b, tot_s], body.left(100))
	# ---- after the fire: the Chronicle's town rebuilds, and the shelves are back at their mean
	var rebuilt := 0
	while rebuilt < 400 and tl.crises_at(v, csid).has("fire"):
		s.chronicle.call(&"advance_days", 1)
		rebuilt += 1
	for _n in 3:
		ValleyOrientation.sleep_until_morning(v)   # nights pass (the rest itself is tested above at the inn)
		await process_frame
	mean_before = TownModel.stock_mean(seed, shop, tl.crises_at(v, csid))
	p_before = TownModel.price_of(shop, row, tl.crises_at(v, csid))
	var st := tl.state_of(v, shop)
	var back := true
	for k: String in mean_before.keys():
		if absi(int((st["stock"] as Dictionary).get(k, 0)) - int(mean_before[k])) > maxi(1, int(mean_before[k]) / 3):
			back = false
	_gate("CW6", back and not tl.crises_at(v, csid).has("fire"), "%d days on the town has rebuilt, the fire's words and prices are gone and the shelves refill" % rebuilt, str(st["stock"]))
	# ---- no two of a kind alike in ten cities
	var sigs: Dictionary = {}
	for i in 10:
		var rec := TownSizes.synth(seed + 17, "city", i, {"coast": i % 2 == 0})
		var town := TownSizes.from_record(rec, TownSizes.synth_chronicle(seed + 17, rec))
		for b: Dictionary in TownModel.plan_town(seed + 17, town):
			var sig := "%s|%s|%s|%s" % [String(b["name"]), String(b["keeper"]), TownModel.greeting(b, [], i), str(TownModel.stock_mean(seed + 17, b))]
			if not sigs.has(String(b["kind"])):
				sigs[String(b["kind"])] = []
			(sigs[String(b["kind"])] as Array).append(sig)
	var alike: Array = []
	for k: String in sigs.keys():
		var arr: Array = sigs[k]
		var uniq: Dictionary = {}
		for x: String in arr:
			uniq[x] = true
		if uniq.size() < arr.size():
			alike.append(k)
	_gate("CW7", alike.is_empty() and sigs.size() >= 30, "across ten cities no two businesses of a kind are alike (name, keeper, words, shelves; %d kinds)" % sigs.size(), str(alike))
	await _end(j)


func _end(j: Dictionary) -> void:
	await D.finish()
	print("TOWN CITY WALK: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
