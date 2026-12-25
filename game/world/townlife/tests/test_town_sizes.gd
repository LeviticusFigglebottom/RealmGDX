extends SceneTree
## Cloud CT: towns by size and a town's rhythm (TownSizes, TownRhythm), headless, no world.
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --script res://world/townlife/tests/test_town_sizes.gd
## Exit 1 on any FAIL.

const SEED := 424242
const N_TOWNS := 30   # a kind at rarity 0.2 is in all of 10 towns one time in ten; in all of 30, one in a thousand

var _fail := 0
var _pass := 0


func _initialize() -> void:
	_run()
	print("test_town_sizes: %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
		print("PASS ", what)
	else:
		_fail += 1
		print("FAIL ", what)


func _plan(tier: String, i: int, opts := {}, chron_opts := {}) -> Array:
	var rec := TownSizes.synth(SEED, tier, i, opts)
	var town := TownSizes.from_record(rec, TownSizes.synth_chronicle(SEED, rec, chron_opts))
	return TownModel.plan_town(SEED, town)


static func _kinds(plan: Array) -> Array:
	var out: Array = []
	for b: Dictionary in plan:
		out.append(String(b["kind"]))
	return out


func _run() -> void:
	var ids := TownCatalog.kind_ids()
	print("kinds with files: %d %s" % [ids.size(), ids])
	_sizes(ids)
	_facts()
	_folk()
	_fires()
	_coast(ids)
	_rhythm()


## Who keeps a house: whoever works there, else whoever lives there without a trade, else the first who lives there; never a child, a
## lodger or a watchman, and an empty house nobody.
func _folk() -> void:
	var one := func(n: String, home: String, work := "", more := {}) -> Dictionary:
		return {"name": n, "home": home, "work": work, "age_band": "adult"}.merged(more, true)
	var by := TownSizes.people_of({"residents": [one.call("Smith", "a", "forge"), one.call("Wife", "a"), one.call("Miller", "b", "mill"), one.call("Carter", "b", "mill"),
		one.call("Child", "c", "", {"age_band": "child"}), one.call("Guest", "d", "mill", {"lodger": true})]})
	_check(by.get("forge") == ["Smith"] and by.get("a") == ["Wife"], "a forge has its smith, his house who is at home there")
	_check(by.get("b") == ["Miller"], "a house whose people all work elsewhere is kept by the first of them: %s" % str(by.get("b")))
	var rec := {"settlement_id": 9, "name": "X", "tier": "hamlet", "culture": "hearthfolk", "buildings": [{"id": "s", "type": "shop_house", "role": "work", "door": Vector2(1, 1)}, {"id": "h", "type": "cottage", "role": "home", "door": Vector2(9, 9)}]
		+ [1, 2, 3, 4, 5, 6].map(func(i: int) -> Dictionary: return {"id": "h%d" % i, "type": "cottage", "role": "home", "door": Vector2(9, 9 + i)})}
	var where := func(r: Dictionary) -> Array:
		var t := TownSizes.from_record(r)
		t["own_people"] = true
		return TownModel.plan_town(SEED, t).filter(func(b: Dictionary) -> bool: return b["kind"] == "general_shop").map(func(b: Dictionary) -> Array: return [b["bid"], b["building_id"]])
	var before: Array = where.call(rec)
	rec["buildings"][0]["role"] = "ruin"
	rec["buildings"][0]["was"] = "work"
	var after: Array = where.call(rec)
	_check(before == [["s9:general_shop", "s"]] and after.size() == 1 and after[0][0] == "s9:general_shop" and after[0][1] != "s", "a burnt shop has no card; the same business opens in another house: %s, then %s" % [str(before), str(after)])
	_check(not by.has("c") and not by.has("d"), "neither a child nor a lodger keeps a shop")


## A fire moves the trade of the house that burnt, and no other (lane N, 25 December: one tavern burnt, and five trades had changed houses).
func _fires() -> void:
	var fires := 0
	var moved := 0
	var kept := 0
	var gone := 0
	var in_ruins := 0
	var shifted := 0                                  # planted: a ruin that says nothing of what it was, as before the cure
	for tier: String in ["village", "town", "city"]:
		for i in 3:
			var rec := TownSizes.synth(SEED, tier, i)
			for b0: Dictionary in rec["buildings"]:
				b0["role"] = String(b0.get("role", "work"))
			for h in 6:                                 # and homes, as every place has
				(rec["buildings"] as Array).append({"id": "home%d" % h, "type": "cottage", "role": "home", "pos": Vector2(40.0 + h * 12.0, 0.0)})
			var houses := func(r: Dictionary) -> Dictionary:
				var t := TownSizes.from_record(r)
				t["own_people"] = true
				var out := {}
				for z: Dictionary in TownModel.plan_town(SEED, t):
					out[z["bid"]] = [z["building_id"], z["name"]]
				return out
			var before: Dictionary = houses.call(rec)
			for bid: String in before.keys().slice(0, 12):
				for said: bool in [true, false]:
					var r2: Dictionary = rec.duplicate(true)
					for b: Dictionary in r2["buildings"]:
						if String(b["id"]) == String(before[bid][0]):
							if said:
								b["was"] = b["role"]
							b["role"] = "ruin"
					var after: Dictionary = houses.call(r2)
					var others := 0
					for o: String in before:
						others += int(o != bid and (not after.has(o) or after[o] != before[o]))
					if not said:
						shifted += others
						continue
					fires += 1
					moved += others
					kept += int(after.has(bid))
					gone += int(not after.has(bid))
					in_ruins += int(after.has(bid) and after[bid][0] == before[bid][0])
	_check(moved == 0 and shifted > 0, "%d fires, and no trade but the burnt house's own has moved (planted: %d had, before the cure)" % [fires, shifted])
	_check(kept > 0 and in_ruins == 0, "of the burnt %d have found another house, %d wait until theirs stands again, none trades in a ruin" % [kept, gone])


# ------------------------------------------------------------------ by size

func _sizes(ids: Array) -> void:
	var city_ti := TownCatalog.tier_index("city")
	var n_city_kinds := 0
	for k: String in ids:
		if TownCatalog.tier_index(String(TownCatalog.kind(k).get("tier_min", "hamlet"))) <= city_ti:
			n_city_kinds += 1
	# Since batch 9 a settlement has duties by its tier (town_life.json `duties`, the lead's order of 24 December: every village has its
	# smith, healer, temple, watch and stable, a town its court and gaol too): those stand everywhere on purpose; no other kind may.
	var caps: Array = (TownCatalog.top()["tiers"] as Dictionary)["kinds_max"]
	var duties: Dictionary = TownCatalog.top().get("duties", {})
	for tier: String in ["hamlet", "village", "town", "city"]:
		var ti := TownCatalog.tier_index(tier)
		var always: Array = (TownSizes.doc().get("always", []) as Array).duplicate()
		for row: Variant in duties.get(tier if duties.has(tier) else "town", []):
			always.append_array(row as Array)
		var seen: Dictionary = {}
		var counts: Array = []
		var ok_size := true
		for i in N_TOWNS:
			var rec := TownSizes.synth(SEED, tier, i)
			var town := TownSizes.from_record(rec, TownSizes.synth_chronicle(SEED, rec))
			var plan := TownModel.plan_town(SEED, town)
			counts.append(plan.size())
			for k: String in _kinds(plan):
				seen[k] = int(seen.get(k, 0)) + 1
			var possible := 0
			for k2: String in ids:
				if TownModel.may_have(SEED, town, k2):
					possible += 1
			match tier:
				"hamlet":
					ok_size = ok_size and plan.size() <= int(caps[ti])
				"village":
					ok_size = ok_size and plan.size() <= int(caps[ti]) and plan.size() >= mini(2, possible)
				"town":
					if plan.size() < mini(5, possible):
						print("  town %d: %d businesses (may have %d); missing: %s" % [i, plan.size(), possible, _missing(town, plan, ids)])
					ok_size = ok_size and plan.size() <= int(caps[ti]) and plan.size() >= mini(5, possible)
				"city":
					var want := mini(30, mini(n_city_kinds, possible))
					if plan.size() < want:
						print("  city %d: %d businesses, want %d (may have %d); missing: %s" % [i, plan.size(), want, possible, _missing(town, plan, ids)])
					ok_size = ok_size and plan.size() >= want
		print("%s: businesses per town %s" % [tier, counts])
		match tier:
			"hamlet": _check(ok_size, "a hamlet keeps at most %d businesses" % int(caps[ti]))
			"village": _check(ok_size, "a village keeps a handful (2..%d when it may)" % int(caps[ti]))
			"town": _check(ok_size, "a town keeps up to %d" % int(caps[ti]))
			"city": _check(ok_size, "a city keeps >= min(30, %d kinds up to city tier, what it may have)" % n_city_kinds)
		var everywhere: Array = []
		for k: String in seen.keys():
			if int(seen[k]) == N_TOWNS and not (k in always):
				everywhere.append(k)
		_check(everywhere.is_empty(), "%s: no kind but the always-kinds %s in all %d (in all: %s)" % [tier, always, N_TOWNS, everywhere])


func _missing(town: Dictionary, plan: Array, ids: Array) -> String:
	var have := _kinds(plan)
	var out: Array = []
	for k: String in ids:
		if not (k in have):
			var w := TownSizes.why_not(SEED, town, k)
			out.append("%s(%s)" % [k, w if w != "" else "no building"])
	return ", ".join(PackedStringArray(out))


func _facts() -> void:
	var rec := TownSizes.synth(SEED, "city", 0, {"coast": true})
	var f := TownSizes.facts_of(rec, {"prosperity": 0.9, "unrest": 0.7, "at_war": true})
	_check(bool(f.get("coast", false)) and bool(f.get("water", false)), "a waterfront city is on the coast")
	_check(bool(f.get("temple", false)) and bool(f.get("garrison", false)) and bool(f.get("walls", false)), "a city has a temple, a garrison and walls")
	_check(bool(f.get("at_war", false)) and bool(f.get("unrest", false)) and bool(f.get("prosperous", false)), "the Chronicle's war, unrest and prosperity are facts")
	var town := TownSizes.from_record(rec, {"prosperity": 0.9, "unrest": 0.7, "at_war": true})
	_check("war" in (town["crises"] as Array) and "unrest" in (town["crises"] as Array), "war and unrest are the town's crises")
	_check(int(town["wealth"]) == int(rec["wealth"]), "wealth from the record")
	_check(TownSizes.wealth_of({}, {"prosperity": 0.9}) == 3 and TownSizes.wealth_of({}, {"prosperity": 0.1}) == 0, "wealth from prosperity")
	var h := TownSizes.synth(SEED, "hamlet", 0, {"coast": true})
	var hf := TownSizes.facts_of(h, {})
	_check(not bool(hf.get("walls", false)) and not bool(hf.get("garrison", false)), "a hamlet has no walls and no garrison")
	_check(TownSizes.family_of("fjordfolk") != "", "a culture's style family from the index")


func _coast(ids: Array) -> void:
	var water: Array = []
	for k: String in ["wharf", "shipyard"]:
		if k in ids:
			water.append(k)
	if water.is_empty():
		print("NOTE coast check skipped: no wharf or shipyard kind yet")
		return
	var coast_hits := 0
	var inland_hits := 0
	for i in 10:
		for tier: String in ["town", "city"]:
			for k: String in _kinds(_plan(tier, i, {"coast": true})):
				if k in water:
					coast_hits += 1
					break
			for k2: String in _kinds(_plan(tier, i, {"coast": false})):
				if k2 in water and not bool(TownCatalog.kind(k2).get("needs", {}).get("facts", []).has("water")):   # a river wharf is fine inland
					inland_hits += 1
					break
	print("coast: %d of 20 coastal towns and cities keep %s; inland %d" % [coast_hits, water, inland_hits])
	_check(coast_hits >= 10, "coastal towns get a wharf or a shipyard")
	_check(inland_hits == 0, "inland towns get none of the coast-only kinds (a river town may keep a wharf)")


# ------------------------------------------------------------------ rhythm

func _rhythm() -> void:
	var rec := TownSizes.synth(SEED, "town", 3, {"culture": "hearthfolk"})
	var town := TownSizes.from_record(rec, {})
	var m_off := TownRhythm.market_offset(SEED, town)
	var mday := 7 * 3 + m_off
	var plain := mday + 2
	while TownRhythm.day_of(SEED, town, plain, 10.0)["rest_day"] or String(TownRhythm.day_of(SEED, town, plain, 10.0)["feast"]) != "":
		plain += 7
	var rm := TownRhythm.day_of(SEED, town, mday, 10.0)
	var rp := TownRhythm.day_of(SEED, town, plain, 10.0)
	_check(bool(rm["market_day"]) and not bool(rp["market_day"]), "market day every 7th day (day %d)" % mday)
	var shop := {"kind": "general_shop"}
	var hm := TownModel.hours_of(shop, [], rm)
	var hp := TownModel.hours_of(shop, [], rp)
	print("general_shop hours: market %s, plain %s" % [hm, hp])
	_check(_span(hm) > _span(hp), "market-day hours are wider than a plain day's")
	_check(TownModel.is_open(shop, 6.5, [], rm) and not TownModel.is_open(shop, 6.5, [], rp), "the shop opens early on market day")
	_check(int(rm["stalls"]) > 0 and int(rp["stalls"]) == 0, "stalls on market day only")

	# rest day: the hearth culture keeps a weekly rite, the shop shuts that day
	var rest_day := -1
	for d in range(0, 14):
		if bool(TownRhythm.day_of(SEED, town, d, 10.0)["rest_day"]):
			rest_day = d
			break
	_check(rest_day >= 0, "a rest day in the week (day %d)" % rest_day)
	if rest_day >= 0:
		var rr := TownRhythm.day_of(SEED, town, rest_day, 10.0)
		_check(not TownModel.is_open(shop, 10.0, [], rr) or String(rr["feast"]) != "", "the shop is shut on the rest day")

	# feast: a culture holiday with a feast (the harvest home falls in autumn)
	var feast_day := -1
	for d2 in range(0, 360):
		var r2 := TownRhythm.day_of(SEED, town, d2, 12.0)
		if String(r2["feast"]) != "" and String(r2.get("feast_from", "")) == "holiday":
			feast_day = d2
			break
	_check(feast_day >= 0, "a calendar feast in the year (day %d)" % feast_day)
	if feast_day >= 0:
		var rf := TownRhythm.day_of(SEED, town, feast_day, 12.0)
		print("feast: %s (%s) in %s" % [rf["feast"], rf["feast_name"], rf["season"]])
		_check(String(rf["feast_name"]) != "" and String(rf["feast_name"]) != String(rf["feast"]), "the feast has the theme's name")

	# curfew under unrest
	var ru := TownRhythm.day_of(SEED, town, plain, 22.0, ["unrest"])
	_check(bool(ru["curfew"]) and int(ru["curfew_from"]) >= 0, "unrest brings a curfew")
	var tav := TownRhythm.curb({"open": 11, "close": 2}, int(ru["curfew_from"]), 6)
	_check(int(tav["close"]) == int(ru["curfew_from"]), "a tavern's hours end at the curfew (%s)" % tav)
	if "tavern" in TownCatalog.kind_ids():
		_check(not TownModel.is_open({"kind": "tavern"}, 22.5, ["unrest"], ru) and TownModel.is_open({"kind": "tavern"}, 22.5, [], rp),
			"curfew shuts the tavern at 22:30 under unrest")
	else:
		print("NOTE tavern kind not in yet: curfew checked on its hours only")
	var night := TownRhythm.curb({"open": 22, "close": 5}, 21, 6)
	_check(not bool(TownRhythm.curb({"open": 8, "close": 18}, 21, 6).get("shut", false)) and bool(night.get("shut", false)), "a night house stays shut in a curfew")
	var w_calm: Dictionary = TownRhythm.day_of(SEED, town, plain, 22.0)["watch"]
	var w_cf: Dictionary = ru["watch"]
	_check(int(w_cf["posts"]) == 2 * int(w_calm["posts"]) and int(w_calm["posts"]) > 0, "the watch doubles in a curfew (%d -> %d)" % [w_calm["posts"], w_cf["posts"]])
	_check(String(w_calm["shift"]) == "night" and String(TownRhythm.day_of(SEED, town, plain, 10.0)["watch"]["shift"]) == "day", "day and night watches")

	# bells at dawn, noon, dusk and curfew
	var bells: Dictionary = {}
	for h in 24:
		var b := String(TownRhythm.day_of(SEED, town, plain, float(h) + 0.5, ["unrest"])["bell"])
		if b != "":
			bells[b] = h
	print("bells: ", bells)
	_check(bells.size() == 4 and bells.has("dawn") and bells.has("noon") and bells.has("dusk") and bells.has("curfew"), "four bells: dawn, noon, dusk, curfew")
	var calm_bells := 0
	for h2 in 24:
		if String(TownRhythm.day_of(SEED, town, plain, float(h2))["bell"]) != "":
			calm_bells += 1
	_check(calm_bells == 3, "three bells on a calm day")
	var watch_change: bool = TownRhythm.day_of(SEED, town, plain, float(bells["dawn"]))["watch"]["change"]
	_check(watch_change, "the watch changes at the dawn bell")
	var rung: Dictionary = {}
	var b1 := TownRhythm.bells_crossed(SEED, town, plain * 1440.0 + 60.0, plain * 1440.0 + 13.0 * 60.0, [], rung)
	_check(String(b1.get("id", "")) == "noon" and rung.size() == 2, "a jump past dawn and noon rings noon once")
	var b2 := TownRhythm.bells_crossed(SEED, town, plain * 1440.0 + 60.0, plain * 1440.0 + 13.0 * 60.0, [], rung)
	_check(b2.is_empty(), "a bell rings once a day")
	_check(String(b1.get("words", "")).contains(String(town["name"])), "the bell's words name the town")

	# determinism and towns differ
	_check(TownRhythm.day_of(SEED, town, mday, 10.0) == TownRhythm.day_of(SEED, town, mday, 10.0), "deterministic for a seed")
	var offs: Dictionary = {}
	for i in 10:
		offs[TownRhythm.market_offset(SEED, TownSizes.from_record(TownSizes.synth(SEED, "town", i), {}))] = true
	_check(offs.size() >= 3, "towns keep different market days (%d of 7)" % offs.size())
	_check(TownRhythm.market_offset(SEED, {"sid": TownLife.VALLEY_SID, "entity": 1}) == posmod(int(AiData.load_doc("valley_clock").get("market_day_offset", 0)), 7),
		"Belorgard's market day is the valley clock's")

	# the feast's and the stall's effects
	var fe := TownRhythm.act_effects(SEED, 0, {"bid": "s1:tavern", "index": 0}, "feast", feast_day)
	_check((fe["effects"] as Array).size() >= 3 and String(fe["text"]) != "", "joining the feast feeds you and cheers you")
	var me := TownRhythm.act_effects(SEED, 0, {"bid": "s1:general_shop", "index": 0}, "market", mday)
	_check(int(((me["effects"] as Array)[0] as Dictionary).values()[0]) > 0 and String(me["text"]) != "", "working a stall pays")
	_check(TownRhythm.act_effects(SEED, 0, {"bid": "s1:general_shop", "index": 0}, "market", mday) == me, "the stall's takings are seeded")

	# the part is registered
	var tl := TownLife.new()
	_check(tl.handlers.has("rhythm") and (tl.handlers["rhythm"] as Object).has_method(&"rhythm_at"), "TownParts registers the rhythm part")
	_walked(tl, plain)


## The bells on a walked Belorgard's HUD (a stand-in valley: a clock, landmarks, a HUD that keeps its toasts).
func _walked(tl: TownLife, day: int) -> void:
	var lv := FakeValley.new()
	var ch := FakeClock.new()
	lv.session = FakeSession.new()
	lv.session.chronicle = ch
	lv.world = FakeWorld.new()
	lv.hud = FakeHud.new()
	ch.t = day * 1440 + 5 * 60 + 30
	tl.on_valley_tick(lv, 0.1)
	var rh := tl.rhythm_at(lv, TownLife.VALLEY_SID)
	_check(not rh.is_empty() and rh.has("hours") and rh.has("bells"), "rhythm_at answers for Belorgard")
	var dawn := int((rh["bells"] as Array)[0]["hour"])
	# Planted: before the player has used any business, the bells are silent (the first hour's notice budget).
	ch.t = (day - 1) * 1440 + dawn * 60 + 10
	tl.on_valley_tick(lv, 0.1)
	_check(lv.hud.toasts.is_empty(), "the bells are silent until the player has used a business (%s)" % [lv.hud.toasts])
	TownLifeLog.of(lv.session).set_biz(0, "valley:general_shop", {"day": day - 1})
	ch.t = day * 1440 + 5 * 60 + 30
	tl.on_valley_tick(lv, 0.1)
	lv.hud.toasts.clear()   # the night's dusk bell, rung on the way here
	ch.t = day * 1440 + dawn * 60 + 10
	tl.on_valley_tick(lv, 0.1)
	_check(lv.hud.toasts.size() == 1, "the dawn bell rings on the HUD (%s)" % [lv.hud.toasts])
	ch.t += 20
	tl.on_valley_tick(lv, 0.1)
	_check(lv.hud.toasts.size() == 1, "and only once")
	ch.t = day * 1440 + 13 * 60
	tl.on_valley_tick(lv, 0.1)
	var dusk := 0
	for b: Dictionary in rh["bells"]:
		dusk = maxi(dusk, int(b["hour"]))
	ch.t = day * 1440 + dusk * 60 + 10
	tl.on_valley_tick(lv, 0.1)
	ch.t = day * 1440 + 23 * 60 + 50
	tl.on_valley_tick(lv, 0.1)
	_check(lv.hud.toasts.size() == 3, "noon and dusk ring too, nothing else (%d toasts)" % lv.hud.toasts.size())
	# Cloud X, batch 10: a bell that rang more than TownRhythm.BELL_LATE_MIN ago, while he slept or waited, is not told any more.
	ch.t = (day + 1) * 1440 + 12 * 60 + 200
	tl.on_valley_tick(lv, 0.1)
	_check(lv.hud.toasts.size() == 3, "a bell long past is not told (%d toasts)" % lv.hud.toasts.size())
	lv.free()


class FakeValley extends Node:
	var session: Object = null
	var world: Object = null
	var hud: FakeHud = null
	var ai_director: Object = null
	var local_slot := 0


class FakeSession extends RefCounted:
	var world_seed := SEED
	var chronicle: Object = null


class FakeClock extends RefCounted:
	var t := 0

	func get_tick() -> int:
		return t


class FakeWorld extends RefCounted:
	var region: Object = null

	func get_landmarks() -> Dictionary:
		return {"market_cross": Vector3.ZERO}


class FakeHud extends RefCounted:
	var toasts: Array = []

	func show_toast(text: String) -> void:
		toasts.append(text)


static func _span(h: Dictionary) -> int:
	if bool(h.get("shut", false)):
		return 0
	var o := int(h.get("open", 0))
	var c := int(h.get("close", 24))
	if o == c or (o <= 0 and c >= 24):
		return 24
	return posmod(c - o, 24)
