extends SceneTree
## Lane N, the wishes of the second month (docs/cloud/n/reach/wishes.md): their rules on a real session and its Chronicle, without a walked
## country (~1 min).
##   DEEDS    a house granted and released keeps the roll whole: one owner or none, no price paid, the hearth never at a house not his
##   DEBT     an estate four weeks in the red is told of three times and lost once; paid in between, the count begins anew; planted "never_lost"
##   SELL     an estate sold pays what the card said, and buying it to sell it always loses
##   CART     coin on every cart of a town for 120 days earns less than a day's honest work and ruins nobody; planted: a cart without end or carriage, stalls that give their goods away
##   SAVE     a load of a town's cart and a wood of a town go through make -> JSON -> validate -> read unchanged; without its town each is refused
##   WHO      three a week want the work of a wood, never one who left, the same whoever asks
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_wishes.gd

const HONEST_DAY_CP := 102      # docs/cloud/n/reach/pasture.md: a first day at the race
const DAYS := 120

var _passed := 0
var _failed := 0


class Host extends Node:
	var session: ValleySession = null
	var world: Object = null
	var local_slot := 0
	var living_clock: Object = null


func _initialize() -> void:
	_run()
	print("test_n_wishes: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func _session(sd: int) -> ValleySession:
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": sd, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	s.purse.reconcile(0)
	s.surfaces.credit_coin(0, 3000)
	s.purse.reconcile(0)
	return s


func _deeds(s: ValleySession) -> void:
	var b := s.progression.property_deeds
	for k in 2:
		b.register_property({"building_id": 7700 + k, "settlement_id": 5, "settlement_name": "A", "label": "House %d" % k, "building_type": "cottage", "lot": [9000 + 200 * k, 0, 9100 + 200 * k, 100],
			"storeys": 1, "plan_seed": k, "culture": "hearthfolk", "condition": "new", "deed_value": 100, "upkeep_cp": 6, "min_standing": 0, "available_for_sale": true,
			"storage_chest_id": "t%d" % k, "npc_owner_id": 0, "npc_owner_name": ""})
	var coin := b.get_coin(0)
	var a := b.grant(0, 7700, 0)
	var twice := b.grant(0, 7700, 0)
	b.grant(0, 7701, 0)
	var hearth := int(b._slots[0]["hearth_building_id"])
	var free := b.get_coin(0) == coin
	b.release(0, hearth, 6)
	var next := int(b._slots[0]["hearth_building_id"])
	_ok("DEEDS", "granted without a price, once; the hearth goes over to the house that is left", bool(a["ok"]) and not bool(twice["ok"]) and free and hearth in [7700, 7701] and next in [7700, 7701] and next != hearth, str([hearth, next]))
	b.release(0, next, 6)
	var stranger := b.release(0, 7700, 6)
	_ok("DEEDS", "released it is for sale at its own upkeep, and his no more", not bool(stranger["ok"]) and bool(b.properties[7700]["available_for_sale"]) and int(b.properties[7700]["upkeep_cp"]) == 6
		and not (b._slots[0]["deed_ids"] as Array).has(7700) and int(b._slots[0]["hearth_building_id"]) != 7700 and b.lot_overlaps() == 0)


func _week(s: ValleySession, eid: int, debt: int) -> void:
	var m := ValleyManor.of(s)
	if m.sim.estates[eid]["sold"]:
		return
	m.sim.estates[eid]["treasury_cp"] = -debt if debt > 0 else 500
	for _d in 7:
		s.chronicle.call(&"advance_days", 1)
		s._on_p5_day(0, 1)


func _debt(s: ValleySession, planted := "") -> Array:
	ValleyManor.planted = planted
	var m := ValleyManor.of(s)
	var a := m.acquire(0, "rustic_cottage")
	var eid := int(a.get("estate_id", 0))
	var before := JSON.stringify(s.notice_feed.to_dict(0)).count("owes the exchequer")
	var held := []
	for owed: int in [500, 500, 500, 0, 500, 500, 500, 500]:
		_week(s, eid, owed)
		held.append(m.estate_here(0) == eid)
	ValleyManor.planted = ""
	if planted != "":
		m.sim.estates[eid]["treasury_cp"] = -400
		var r := m.sim.resolve_night_raid(eid, 999)
		_ok("DEBT", "raiders take nothing from an estate in debt, and do not pay it", int(m.sim.estates[eid]["treasury_cp"]) == -400 and int(r.get("stolen_coin_cp", -1)) == 0, str(r).left(160))
	if m.estate_here(0) == eid:
		m._end(0, eid)
	return [held, JSON.stringify(s.notice_feed.to_dict(0)).count("owes the exchequer") - before, JSON.stringify(s.notice_feed.to_dict(0)).count("has taken")]


func _sell(s: ValleySession) -> void:
	var m := ValleyManor.of(s)
	var bad := PackedStringArray()
	for tier: String in ["rustic_cottage", "town_merchant_house"]:
		var p0 := m.purse_of(0)
		var a := m.acquire(0, tier)
		var eid := int(a.get("estate_id", 0))
		if eid == 0:
			bad.append("%s: %s" % [tier, a.get("reason_text", "")])
			continue
		var worth := m.worth_of(eid)
		var p1 := m.purse_of(0)
		var r := m.sell(0)
		if m.purse_of(0) - p1 != worth or m.purse_of(0) >= p0 or not bool(r["ok"]) or m.estate_here(0) != 0:
			bad.append("%s %d %d %d" % [tier, p0, worth, m.purse_of(0)])
	_ok("SELL", "sold for what the card said, always at a loss, and gone", bad.is_empty(), ", ".join(bad))


func _cart(sd: int, greedy: bool) -> Dictionary:
	var h := Host.new()
	h.session = ValleySession.new()
	var s := h.session
	s.boot({"world_seed": sd, "seed": sd})
	root.add_child(h)
	var land := ValleyLand.of(h)
	land.shared = land._new_shared()
	land._bind_surfaces()
	var sh := ValleyShare.of(h)
	sh.set_process(false)
	land.set_process(false)
	var keep_m := ValleyLand.cfg("market").duplicate(true)
	if greedy:
		ValleyShare._doc = ValleyShare.doc().duplicate(true)
		ValleyShare._doc.merge({"room": 60, "coin_units": 60, "carriage_bp": 0, "carriage_min_cp": 0, "town_purse_cp": 1000000}, true)
		ValleyShare._doc["village"].merge({"ask_bp": 3000, "dearer_bp": 0}, true)
		for k: String in ValleyLand.cfg("market").keys():
			if k.contains("glut_step_bp") or k.contains("dearth_step_bp"):
				ValleyLand.cfg("market")[k] = {} if ValleyLand.cfg("market")[k] is Dictionary else 0
	var purse0 := 20000 if greedy else 2000
	s.surfaces.credit_coin(0, purse0 - s.surfaces.coin_of(0))
	sh.stand_sid = 0
	for r: Dictionary in s.valley_map.hamlets:
		if sh.stand_sid == 0 and int(r.get("settlement_id", 0)) != 0 and not sh.village_offer(int(r["settlement_id"])).is_empty():
			sh.stand_sid = int(r["settlement_id"])
	var out := {"net": 0, "trips": 0, "town": s.settlement_name(sh.stand_sid)}
	for d in DAYS + 24:                                  # what is on the road at the end comes home
		sh.settle(0)
		var l := sh.load_on(0, ValleyShare.VILLAGE)
		if String(l.get("stage", "")) in ["home", "lost"]:
			out["trips"] = int(out["trips"]) + 1
			sh.choose(0, "share:village:collect")
			l = {}
		if l.is_empty() and d < DAYS:
			var o := sh.village_offer(sh.stand_sid)
			var b := sh._best_buy_there(0, int(o["to"]), int(ValleyShare.doc()["room"])) if not o.is_empty() else {}
			if not b.is_empty():
				sh.choose(0, "share:village:coin:%s" % b["g"])
		s.chronicle.call(&"advance_days", 1)
		s.call(&"sync_place")
		land._catch_up()
		land._apply_market()
	out["net"] = s.surfaces.coin_of(0) - purse0
	ValleyShare._doc = {}
	ValleyLand.cfg("market").merge(keep_m, true)
	h.free()
	return out


func _save() -> void:
	var rec := {"loads": [{"cart": "village", "party": 0, "from": 216172782113783811, "to": 216172782113783812, "stage": "out", "why": "", "leaves": 720, "way_min": 200, "home": 2000, "chance_bp": 900, "chance": 0.09,
		"guarded": 0, "late_min": 0, "sum": 0, "paid": 0, "cost": 0, "goods": {"cloth": 3}, "taken": {}, "sold": {}}], "tell": {}}
	var d: Dictionary = JSON.parse_string(JSON.stringify(ValleyShareSave.make_slot(rec)))
	var back := ValleyShareSave.read_slot(d)
	var bad: Dictionary = d.duplicate(true)
	bad["loads"][0].erase("from")
	_ok("SAVE", "a load of a town's cart comes back as it went; without its town it is refused", ValleyShareSave.validate(d) == "" and back["loads"] == rec["loads"] and ValleyShareSave.validate(bad) != "", str(back["loads"]))
	var w := ValleyUpland.new_record()
	w.merge({"bought": 1, "sid": 216172782113783811, "stack": {"timber": 5}, "reeve": "A", "folk": ["B"]}, true)
	w["hand"] = ValleyUpland.new_hand({"key": "pines_1_2", "name": "A B", "first": "A", "sex": "f", "age_band": "adult", "traits": [1, 2, 3, 4, 5, 6, 7, 8]})
	var o := {}
	ValleyUpland.put(o, {CountryPines.KEY: w}, CountryPines.KEY)
	var j: Dictionary = JSON.parse_string(JSON.stringify(o))
	var got := {}
	ValleyUpland.take(got, j, CountryPines.KEY)
	var bad2: Dictionary = j.duplicate(true)
	(bad2[CountryPines.KEY] as Dictionary).erase("sid")
	var g: Dictionary = got.get(CountryPines.KEY, {})
	_ok("SAVE", "a wood too, its hand in it; without its town it is refused", ValleyUpland.validate(j, CountryPines.KEY) == "" and int(g.get("sid", 0)) == int(w["sid"]) and g.get("hand") == w["hand"] and g.get("stack") == w["stack"]
		and ValleyUpland.validate(bad2, CountryPines.KEY) != "", str(g).left(300))


func _who() -> void:
	var rec := {"id": "x_1", "settlement_id": 77, "culture": "fjordfolk"}
	var bad := PackedStringArray()
	var faces := {}
	for week in 8:
		var a := CountryPines.seekers(rec, 5, week * 7, {})
		if a.size() != 3 or a != CountryPines.seekers(rec, 5, week * 7 + 6, {}):
			bad.append("week %d: %s" % [week, str(a.map(func(p: Dictionary) -> String: return String(p["name"])))])
		for p: Dictionary in a:
			faces[p["key"]] = true
		var left := CountryPines.seekers(rec, 5, week * 7, {a[0]["key"]: 9})
		if left.any(func(p: Dictionary) -> bool: return p["key"] == a[0]["key"]):
			bad.append("week %d: one who left him asks again" % week)
	_ok("WHO", "three a week, the same all week, none who left", bad.is_empty() and faces.size() >= 9, "%s; %d faces" % [", ".join(bad), faces.size()])


func _run() -> void:
	_save()
	_who()
	var s := _session(42)
	_deeds(s)
	var d := _debt(s)
	_ok("DEBT", "three weeks and paid: his still; four on end: told each week, and lost", d[0] == [true, true, true, true, true, true, true, false] and int(d[1]) == 6 * int(d[2]) and int(d[2]) >= 1, str(d))
	var never := _debt(s, "never_lost")
	_ok("PLANTED", "debts without an end are caught", (never[0] as Array)[-1] == true, str(never[0]))
	_sell(s)
	var per := PackedStringArray()
	var best := -INF
	var worst := INF
	for sd: int in [1, 11]:
		var r := _cart(sd, false)
		per.append("seed %d %s" % [sd, str(r)])
		best = maxf(best, float(r["net"]) / DAYS)
		worst = minf(worst, float(r["net"]))
	_ok("CART", "coin on every cart of a town: less than an honest day, and nobody ruined", best <= HONEST_DAY_CP and worst > -200.0, "best %.1f a day; %s" % [best, "; ".join(per)])
	var g := _cart(11, true)
	_ok("PLANTED", "a cart without end or carriage, and stalls that ask a third of what they pay, break the bound", float(g["net"]) / DAYS > HONEST_DAY_CP, str(g))
