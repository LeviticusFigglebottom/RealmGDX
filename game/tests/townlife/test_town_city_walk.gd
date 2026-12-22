extends SceneTree
## Cloud CT (CW): a city's thirty-odd kinds of business, used end to end through the real card, purse, needs, rest,
## law and save, by player commands (walk, face, press interact, press a card's button).
##
## Scaffolding, said plainly: the walked world has no city yet (Belorgard is a village; with the region on, seed 11
## has three hamlets; walked towns and cities are the PC towns lane's work). So this test lays a planned city's town
## record (TownSizes.synth + from_record, the same path the region's settlements take) on open ground east of
## Belorgard through the session meta `town_life_extra_towns`, and a siege through `town_life_crises` (the walked
## town's crises otherwise come from the Chronicle). Everything after that is the player's: walking from door to
## door, reading the prompt, opening the card, buying or doing one thing at each, sleeping at the city's inn (the
## save inside), coming back under a siege (dearer, emptier, some doors shut, other words) and after it (the shelves
## refill). Plus: no two businesses of a kind alike across ten cities.
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_city_walk.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
const ORIGIN := Vector3(70.0, 0.0, 60.0)
const STEP := 9.0
const COLS := 7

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


## A planned city with the most kinds among a few draws, its buildings laid on a grid of streets at ORIGIN.
func _city(seed: int, v: LivingValley) -> Dictionary:
	var best: Dictionary = {}
	var best_n := -1
	for i in 6:
		var rec := TownSizes.synth(seed, "city", i, {"coast": true})
		rec["wealth"] = 3
		var town := TownSizes.from_record(rec, TownSizes.synth_chronicle(seed, rec))
		town["sid"] = "citywalk"
		town["name"] = "Saltmere"
		town["crises"] = []
		var n := TownModel.plan_town(seed, town).size()
		if n > best_n:
			best_n = n
			best = town
	var k := 0
	for b: Dictionary in (best["buildings"] as Array):
		var p := ORIGIN + Vector3(float(k % COLS) * STEP, 0.0, float(k / COLS) * STEP)
		b["pos"] = LJ.ground(v, p)
		k += 1
	return best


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
	var j: Dictionary = await D.boot()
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
	var city := _city(seed, v)
	s.set_meta(&"town_life_extra_towns", [city])
	tl.replan()
	var biz: Array = tl.businesses(v).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == "citywalk")
	var kinds: Dictionary = {}
	for b: Dictionary in biz:
		kinds[String(b["kind"])] = true
	_gate("CW1", kinds.size() >= 30, "a planned city keeps %d kinds of business" % kinds.size(), str(kinds.keys()))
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
	_gate("CW2", not inn.is_empty() and TownLife.now_min(v) > t0 + 600.0 and h1 >= 6.5 and h1 < 9.0, "a bed at the city's inn: slept from %.1f h to %.1f h" % [h0, h1])
	var used: Dictionary = {}
	var shut_seen: Array = []
	for round_i in 3:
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
	# ---- a siege comes: the same shop is dearer, emptier, says so; the gate is shut
	var shop: Dictionary = {}
	var gate: Dictionary = {}
	for b: Dictionary in biz:
		match String(b["kind"]):
			"general_shop": shop = b
			"gatehouse": gate = b
	var row: Dictionary = TownModel.rows_of(shop)[0]
	var p_before := TownModel.price_of(shop, row, tl.crises_at(v, "citywalk"))
	var mean_before := TownModel.stock_mean(seed, shop)
	s.set_meta(&"town_life_crises", {"citywalk": ["siege"]})
	await _go(v, shop)
	await D.press(&"interact")
	var body := String(tl.last_card.get("body", ""))
	var p_siege := TownModel.price_of(shop, row, tl.crises_at(v, "citywalk"))
	var mean_siege := TownModel.stock_mean(seed, shop, ["siege"])
	LJ.press_card(v, "leave")
	await process_frame
	var gate_shut := gate.is_empty() or not tl.is_open_now(v, gate)
	var tot_b := 0
	var tot_s := 0
	for k: String in mean_before.keys():
		tot_b += int(mean_before[k])
		tot_s += int(mean_siege.get(k, 0))
	_gate("CW5", p_siege > p_before and tot_s < tot_b and body.contains(String(((TownCatalog.kind("general_shop")["words"] as Dictionary)["crisis"] as Dictionary)["siege"]).left(20)) and gate_shut,
		"under siege the shop is dearer (%d -> %d), its shelves thinner (%d -> %d), the keeper says so, the gate is shut" % [p_before, p_siege, tot_b, tot_s], body.left(100))
	# ---- after the siege: a few nights and the shelves are back at their mean
	s.set_meta(&"town_life_crises", {})
	for _n in 3:
		ValleyOrientation.sleep_until_morning(v)   # nights pass (the rest itself is tested above at the inn)
		await process_frame
	var st := tl.state_of(v, shop)
	var back := true
	for k: String in mean_before.keys():
		if absi(int((st["stock"] as Dictionary).get(k, 0)) - int(mean_before[k])) > maxi(1, int(mean_before[k]) / 3):
			back = false
	_gate("CW6", back and TownModel.price_of(shop, row, tl.crises_at(v, "citywalk")) == p_before, "after the siege the prices come down and the shelves refill", str(st["stock"]))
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
