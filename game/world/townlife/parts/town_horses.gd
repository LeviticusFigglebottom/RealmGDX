class_name TownHorses
extends RefCounted
## Lane N, a town's part "horses": the horse market (docs/cloud/n/HORSE_MARKET.md). On a place's market day horses stand beside the road
## just inside it, three in a town and two in a village, with their dealer's page a key away: each has a breed that rides differently
## (HorseStock, cloud WE), the town's own price and, now and then, a fault that a hand down her legs will find and the seller will
## take something off for. Bought, she is led out to the road and ridden away on. He can sell one of his own there for a good deal
## less than she cost, so nobody lives by it. In a war the armies have been first: one horse, and dear.
##
## Which horses, which price and which fault are a function of the seed, the town and the day (RealmRng STREAM_TWN_LIFE, keys from
## SALT); kept per slot in TownLifeLog part "horses": {day, felt [ids], got [ids]} of the last market he dealt at. The horses he owns are
## ValleyMounts'. Numbers and words: the theme's towns/horses.json.

const PART := "horses"      # theme-lint: ok (save key and part id)
const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/horses.json"      # theme-lint: ok (a file of the theme)
const SALT := 0x7E00
const NODE := "TownHorseMarket"
const LOOK_S := 1.0
const LED_M := 4.0                 # a bought horse is led so far out of the row
const CLEAR_M := 5.5               # from the road post: its key and hers are never both in reach

## Planted fault for the tests: "resale" (she is taken back at the price he paid, or better).
static var planted := ""
static var _doc: Dictionary = {}

var at_rail: Array = []            # what stands there now, for tests and the PC's pictures: [{hid, pos, yaw}]
var _wait := 0.0
var _drawn := ""
var _here := ""                    # the place whose market he is at


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func num(key: String) -> float:
	return float((doc().get("numbers", {}) as Dictionary).get(key, 0.0))


static func word(key: String, vars: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), vars)


# ------------------------------------------------------------------ the market (pure)

## The horses at the market of town `ent` on `day`: [{hid, price, fault (bool)}]. `crises`: a war or a siege leaves one, and dearer.
static func on_day(seed: int, ent: int, day: int, crises: Array) -> Array:
	var ids := HorseStock.ids("market")
	var lots: Array = []
	for i in ids.size():
		lots.append([RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + i, day), ids[i]])
	lots.sort()
	var war := crises.any(func(c: Variant) -> bool: return String(c) in (doc().get("war", []) as Array))
	var out: Array = []
	for l: Array in lots.slice(0, 1 if war else int(num("walked_in"))):
		var k := ids.find(l[1])
		var bp := int(num("price_lo_bp")) + int(RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + 32 + k, day) * (num("price_hi_bp") - num("price_lo_bp")))
		if war:
			bp += int(num("war_bp"))
		out.append({"hid": String(l[1]), "price": roundi(float(HorseStock.horse(String(l[1])).get("price_cp", 0)) * bp / 10000.0),
			"fault": RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT + 64 + k, day) < num("fault_p")})
	return out


## What is asked for `row` of one who has found her fault.
static func asked(row: Dictionary, felt: bool) -> int:
	return roundi(int(row["price"]) * (1.0 - num("fault_off_bp") / 10000.0)) if felt and bool(row["fault"]) else int(row["price"])


## What a dealer gives for a horse of his: never more than the cheapest she could have been had for, less a share.
static func gives(hid: String) -> int:
	var base := float(HorseStock.horse(hid).get("price_cp", 0))
	return roundi(base * (1.2 if planted == "resale" else num("price_lo_bp") / 10000.0 * (1.0 - num("fault_off_bp") / 10000.0) * num("back_bp") / 10000.0))


# ------------------------------------------------------------------ who is there today

static func _record(lv: Node, sid: String) -> Dictionary:
	var d := SettlementServices.design_of(lv)
	for rec: Dictionary in d.settlement_recs if d != null else []:
		if "s%d" % int(rec.get("settlement_id", 0)) == sid:
			return rec
	return {}


## The horses at the market of the place `sid` now, [] on any other day and outside its hours.
func _today(tl: TownLife, lv: Node, sid: String) -> Array:
	var rec := _record(lv, sid)
	var many := int((doc().get("many", {}) as Dictionary).get(String(rec.get("tier", "")), 0))
	var h := TownLife.hour_of(lv)
	if many <= 0 or h < num("from") or h >= num("until") or HorseStock.ids("market").is_empty() or not bool(tl.rhythm_at(lv, sid).get("market_day", false)):
		return []
	return on_day(TownLife._seed(lv.get(&"session")), int(tl.town_of(lv, sid).get("entity", 0)), TownLife.today(lv), tl.crises_at(lv, sid)).slice(0, many)


func _rec(lv: Node) -> Dictionary:
	var rec := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	if int(rec.get("day", -1)) != TownLife.today(lv):
		rec["day"] = TownLife.today(lv)
		rec["felt"] = []
		rec["got"] = []
	return rec


static func _mounts(lv: Node) -> ValleyMounts:
	return ValleyMounts.of(lv) if lv is LivingValley else null


## The dealer's page is a key away wherever one of them stands.
func part_candidates(_tl: Object, _lv: Node, pos: Vector3) -> Array:
	var best := Vector3.INF
	for r: Dictionary in at_rail:
		var p: Vector3 = r["pos"]
		if not bool(r["sold"]) and (not best.is_finite() or pos.distance_to(p) < pos.distance_to(best)):
			best = p
	if not best.is_finite() or Vector2(pos.x - best.x, pos.z - best.z).length() > num("reach_m"):
		return []
	return [{"id": "look", "pos": best, "reach": num("reach_m"), "bias_deg": 20.0}]


func part_prompt(_tl: Object, _lv: Node, _id: String) -> String:
	return word("look")


func part_open(tl: Object, lv: Node, _id: String) -> void:
	_page(tl as TownLife, lv, {"bid": PART + ":" + _here, "sid": _here, "kind": "", "name": "", "keeper": ""}, "")


func _page(tl: TownLife, lv: Node, biz: Dictionary, said: String) -> void:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var mine: Dictionary = vm.owned.get(slot, {})
	var purse := TownLife.money_of(lv.get(&"session"), slot)
	var rec := _rec(lv)
	var money := String(TownCatalog.top().get("money_word", ""))
	var facts: Array = []
	var choices: Array = []
	for row: Dictionary in _today(tl, lv, String(biz["sid"])):
		var hid := String(row["hid"])
		if mine.has(hid) or hid in (rec["got"] as Array):
			continue
		var felt := hid in (rec["felt"] as Array)
		var v := HorseStock.vars_of(hid)
		var cost := asked(row, felt)
		v.merge({"cost": cost, "money": money, "fault": word("fault") if felt and bool(row["fault"]) else (word("sound") if felt else "")}, true)
		facts.append({"k": v["name"], "v": "%s, %s" % [v["mark"], v["of"]]})
		choices.append({"id": "%s:buy:%s" % [PART, hid], "text": word("buy", v), "enabled": purse >= cost,
			"hint": ("%s %s" % [v["told"], ". ".join(PackedStringArray(HorseStock.facts(hid).map(func(f: Dictionary) -> String: return "%s: %s" % [f["k"], f["v"]])))]) if purse >= cost else TownModel.fill(TownCatalog.word("short"), {"price": cost, "money": money})})
		if not felt:
			choices.append({"id": "%s:feel:%s" % [PART, hid], "text": word("feel", v), "enabled": true, "hint": word("feel_hint")})
	for hid2: String in _his_to_sell(lv, vm, slot):
		var v2 := HorseStock.vars_of(hid2)
		v2.merge({"cost": gives(hid2), "money": money}, true)
		choices.append({"id": "%s:sell:%s" % [PART, hid2], "text": word("sell", v2), "enabled": true, "hint": word("sell_hint", v2), "harm": true})
	choices.append({"id": "leave", "text": word("back"), "enabled": true, "hint": ""})
	tl.open_part_page(lv, biz, PART, {"title": word("title"), "subtitle": String(tl.town_of(lv, String(biz["sid"])).get("name", "")),
		"body": said if said != "" else word("body" if not facts.is_empty() else "none"), "facts": facts, "choices": choices, "show_hints": true})


## His own that a dealer would take: bought ones (never the stable's own first horse, never another's), not under him, their bags empty.
static func _his_to_sell(lv: Node, vm: ValleyMounts, slot: int) -> Array:
	var out: Array = []
	var dl := ValleyHorseDealings.of(lv)
	for hid: String in (vm.owned.get(slot, {}) as Dictionary).keys():
		if bool(HorseStock.horse(hid).get("market", false)) and String(vm.owned[slot][hid]) != ValleyMounts.TAKEN and String(vm.riding.get(slot, "")) != hid \
				and not vm.is_gone(slot, hid) and (dl == null or dl.bag_kg(lv, slot, hid) <= 0.0):
			out.append(hid)
	return out


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var what := id.get_slice(":", 1)
	var hid := id.get_slice(":", 2)
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var said := ""
	var ok := false
	var rec := _rec(lv)
	var rows := _today(t, lv, String(biz["sid"])).filter(func(r: Dictionary) -> bool: return String(r["hid"]) == hid)
	var v := HorseStock.vars_of(hid)
	match what:
		"feel":
			if not rows.is_empty() and not hid in (rec["felt"] as Array):
				(rec["felt"] as Array).append(hid)
				t._pass_time(lv, int(num("feel_min")))
				ok = true
				v["off"] = int(rows[0]["price"]) - asked(rows[0], true)
				v["money"] = String(TownCatalog.top().get("money_word", ""))
				said = word("felt_fault" if bool(rows[0]["fault"]) else "felt_sound", v)
		"buy":
			var cost := asked(rows[0], hid in (rec["felt"] as Array)) if not rows.is_empty() else -1
			if cost > 0 and not (vm.owned.get(slot, {}) as Dictionary).has(hid) and not hid in (rec["got"] as Array) and TownLife.money_of(lv.get(&"session"), slot) >= cost:
				t.pay(lv, -cost)
				(rec["got"] as Array).append(hid)
				vm.grant_horse(slot, hid, "bought")
				_lead_out(lv, vm, slot, hid)
				ok = true
				said = word("bought", v)
				TownMemory.note(lv.get(&"session"), slot, int(t.town_of(lv, String(biz["sid"])).get("settlement_id", 0)), TownMemory.ALL, "mount", String(v.get("name", "")))
		"sell":
			if hid in _his_to_sell(lv, vm, slot):
				t.pay(lv, gives(hid))
				(vm.owned[slot] as Dictionary).erase(hid)
				(rec["got"] as Array).append(hid)            # she is not for sale again on the same day
				vm.show_horse(vm.body(slot, hid), false)
				var b := HorseBook.of(lv.get(&"session"))
				if b != null and String(b.st(slot)["active"]) == hid:
					b.st(slot)["active"] = ""
				ok = true
				said = word("sold", v)
	_drawn = "?"                         # who stands at the rail is looked at again
	_page(t, lv, biz, said)
	return {"ok": ok, "text": said, "what": what}


## Bought: she is led out of the row, saddled, and he can ride her away.
func _lead_out(lv: Node, vm: ValleyMounts, slot: int, hid: String) -> void:
	var hb := vm.body(slot, hid)
	if hb == null:
		return
	hb.mode = &"idle"
	vm.show_horse(hb, true)
	hb.befriend(vm._actor(slot))
	for r: Dictionary in at_rail:
		if String(r["hid"]) == hid:
			# led out of the row toward the road, so that the key beside her is hers and not the dealer's
			var q: Vector2 = Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z) + (r["road"] as Vector2) * LED_M
			hb.place(Vector3(q.x, float((lv.get(&"world") as Object).call(&"ground_y_at", q.x, q.y)), q.y), float(r["yaw"]) + PI * 0.5)
	var b := HorseBook.of(lv.get(&"session"))
	if b != null:
		b.st(slot)["active"] = hid


# ------------------------------------------------------------------ beside the road

## `n` places in a row beside the road, near where it comes into the place `rec`, on open ground: [{pos: Vector2, yaw, road (the way to it)}], [] where there
## is none. The first row that fits, going out from the way in; the same every time.
## `keep`: things beside the road that have a key of their own (the road post): neither the row nor the place where a bought one is led
## out comes within CLEAR_M of them.
static func rail_of(rec: Dictionary, n: int, keep: Array = []) -> Array:
	var at: Vector2 = rec.get("arrival", rec["pos"])
	var to := ((rec["pos"] as Vector2) - at).normalized()
	if to == Vector2.ZERO:
		to = Vector2(0, 1)
	for step in 24:
		for side: float in [1.0, -1.0]:
			for off: float in [5.0, 7.0, 9.5, 12.5, 16.0]:
				var along := (float(step / 2) * 4.0) * (1.0 if step % 2 == 0 else -1.0)
				var mid := at + to * along + to.orthogonal() * side * off
				var row: Array = []
				for k in n:
					var p := mid + to * (float(k) - (n - 1) * 0.5) * 2.3
					var led := p - to.orthogonal() * side * LED_M
					if _open_ground(rec, p) and keep.all(func(q: Vector2) -> bool: return p.distance_to(q) > CLEAR_M and led.distance_to(q) > CLEAR_M):
						row.append({"pos": p, "yaw": atan2(-to.orthogonal().x * side, -to.orthogonal().y * side) + PI, "road": -to.orthogonal() * side})
				if row.size() == n:
					return row
	return []


## The road posts of the country (ValleyRoadTravel), as places.
static func posts(lv: Node) -> Array:
	var out: Array = []
	var s: Variant = lv.get(&"session")
	if lv is LivingValley and s != null and (s as Object).get(&"valley_map") != null:
		for i in ((s as ValleySession).valley_map.hamlets as Array).size():
			var p: Dictionary = ValleyRoadTravel.of(lv).town_post(i)
			if p.get("pos") is Vector3:
				out.append(Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z))
	return out


## Whether a horse has room at `p`: no house, field, wall or piece of the square there, and off the street.
static func _open_ground(rec: Dictionary, p: Vector2) -> bool:
	for b: Dictionary in rec["buildings"]:
		var half: Vector2 = b["half"] if b.get("half") is Vector2 else Vector2(6, 6)
		if p.distance_to(b["pos"]) < maxf(half.x, half.y) + 2.2 or p.distance_to(b["door"]) < 3.5:
			return false
	for f: Rect2 in rec.get("fields", []):
		if f.grow(2.0).has_point(p):
			return false
	for q: Dictionary in rec.get("centre_pieces", []):
		if p.distance_to(q["pos"]) < 4.0:
			return false
	for w: Dictionary in rec.get("walls", []):
		if w.get("pos") is Vector2 and p.distance_to(w["pos"]) < 6.0:
			return false
	for st: Dictionary in rec.get("streets", []):
		if SettlementPlanner.poly_dist(p, st["points"]) < float(st.get("half_width", 1.5)) + 1.6:
			return false
	return true


## On a market day they are seen from the street, while he is within a stone's throw.
func tick(tl: Object, lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_wait -= dt
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:301")
	if _wait > 0.0 or not (lv is LivingValley):
		return
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:303")
	_wait = LOOK_S
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:304")
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:305")
	var at := TownCity._where(lv)
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:306")
	var sid := ""
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:307")
	var design := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:308")
	if at.is_finite() and design != null:
		for rec: Dictionary in design.settlement_recs:
			if at.distance_to(rec.get("arrival", rec["pos"])) < num("seen_m") and not _today(t, lv, "s%d" % int(rec["settlement_id"])).is_empty():
				sid = "s%d" % int(rec["settlement_id"])
				break
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:313")
	_here = sid
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:314")
	var got: Array = _rec(lv)["got"] if sid != "" else []
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:315")
	var key := "" if sid == "" else "%s|%d|%s" % [sid, TownLife.today(lv), str(got)]
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:316")
	if key == _drawn:
		return
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:318")
	_drawn = key
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:319")
	at_rail = []
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:320")
	var old := (lv as Node).get_node_or_null(NODE)
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:321")
	if old != null:
		old.free()
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:323")
	if key == "":
		return
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:325")
	var vm := _mounts(lv)
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:326")
	var rows := _today(t, lv, sid)
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:327")
	var places := rail_of(_record(lv, sid), rows.size(), posts(lv))
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:328")
	if vm == null or places.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:330")
	var mine: Dictionary = vm.owned.get(TownLife._slot(lv), {})
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:331")
	var hold := Node3D.new()
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:332")
	hold.name = NODE
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:333")
	lv.add_child(hold)
	zzt = LoadTrace.zz(zzt, "town_horses.gd tick:334")
	for i in rows.size():
		var hid := String(rows[i]["hid"])
		var p2: Vector2 = places[i]["pos"]
		var p3 := Vector3(p2.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p2.x, p2.y)), p2.y)
		at_rail.append({"hid": hid, "pos": p3, "yaw": places[i]["yaw"], "road": places[i]["road"], "sold": hid in got or mine.has(hid)})
		if at_rail[i]["sold"]:
			continue                              # sold: her place in the row stays empty
		var hb := HorseBody.new()                 # a horse as those he can ride, but nobody's yet: she stands and breathes
		hb.name = "Market_" + hid
		hold.add_child(hb)
		hb.setup(hid, vm.terrain, vm.visuals)
		hb.owner_slot = -1
		hb.mode = &"idle"
		hb.place(p3, float(places[i]["yaw"]))
