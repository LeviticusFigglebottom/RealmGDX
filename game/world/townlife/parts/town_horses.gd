class_name TownHorses
extends RefCounted
## Lane N, a town's part "horses": the horse market (docs/cloud/n/HORSE_MARKET.md). On a town's market day horses from its villages stand
## at the rail before the stable's door, and the stable's card has a page for them: each has a breed that rides differently
## (HorseStock, cloud WE), the town's own price and, now and then, a fault that a hand down her legs will find and the seller will
## take something off for. Bought, she stands at that door and is ridden away on. He can sell one of his own there for a good deal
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

## Planted fault for the tests: "resale" (she is taken back at the price he paid, or better).
static var planted := ""
static var _doc: Dictionary = {}

var at_rail: Array = []            # what stands there now, for tests and the PC's pictures: [{hid, pos, yaw}]
var _wait := 0.0
var _drawn := ""
var _said := ""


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
	for l: Array in lots.slice(0, 1 if war else int(num("many"))):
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


# ------------------------------------------------------------------ on the stable's card

func _today(tl: TownLife, lv: Node, biz: Dictionary) -> Array:
	var sid := String(biz.get("sid", ""))
	if String(biz.get("kind", "")) != String(doc().get("kind", "")) or sid == TownLife.VALLEY_SID or HorseStock.ids("market").is_empty() \
			or not bool(tl.rhythm_at(lv, sid).get("market_day", false)):
		return []
	var h := TownLife.hour_of(lv)
	if h < num("from") or h >= num("until"):
		return []
	return on_day(TownLife._seed(lv.get(&"session")), int(tl.town_of(lv, sid).get("entity", 0)), TownLife.today(lv), tl.crises_at(lv, sid))


func _rec(lv: Node) -> Dictionary:
	var rec := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	if int(rec.get("day", -1)) != TownLife.today(lv):
		rec["day"] = TownLife.today(lv)
		rec["felt"] = []
		rec["got"] = []
	return rec


static func _mounts(lv: Node) -> ValleyMounts:
	return ValleyMounts.of(lv) if lv is LivingValley else null


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if t.banned(st) or not t.is_open_now(lv, biz) or _today(t, lv, biz).is_empty() or _mounts(lv) == null:
		return []
	return [{"id": PART + ":look", "text": word("look"), "enabled": true, "hint": word("look_hint")}]


func _page(tl: TownLife, lv: Node, biz: Dictionary, said: String) -> void:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var mine: Dictionary = vm.owned.get(slot, {})
	var purse := TownLife.money_of(lv.get(&"session"), slot)
	var rec := _rec(lv)
	var money := String(TownCatalog.top().get("money_word", ""))
	var facts: Array = []
	var choices: Array = []
	for row: Dictionary in _today(tl, lv, biz):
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
	choices.append({"id": PART + ":back", "text": word("back"), "enabled": true, "hint": ""})
	tl.show_page(lv, PART, {"title": word("title"), "subtitle": String(tl.town_of(lv, String(biz["sid"])).get("name", "")),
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
	if what == "back":
		t.present_main(lv, "")
		return {"ok": true, "text": "", "what": what}
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var said := ""
	var ok := what == "look"
	var rec := _rec(lv)
	var rows := _today(t, lv, biz).filter(func(r: Dictionary) -> bool: return String(r["hid"]) == hid)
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
				_lead_out(lv, vm, slot, hid, biz)
				ok = true
				said = word("bought", v)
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
	_drawn = ""                          # who stands at the rail is looked at again
	_page(t, lv, biz, said)
	return {"ok": ok, "text": said, "what": what}


## Bought: she stands before the stable's door, saddled, and he can ride her away.
func _lead_out(lv: Node, vm: ValleyMounts, slot: int, hid: String, biz: Dictionary) -> void:
	var hb := vm.body(slot, hid)
	if hb == null:
		return
	hb.mode = &"idle"
	vm.show_horse(hb, true)
	hb.befriend(vm._actor(slot))
	for r: Dictionary in _rail(lv, biz, 5):
		hb.place(r["pos"], float(r["yaw"]))
		if vm._clear_for(hb):
			break
	var b := HorseBook.of(lv.get(&"session"))
	if b != null:
		b.st(slot)["active"] = hid


# ------------------------------------------------------------------ at the rail

## `n` places along the front of the stable, a horse's length from its door, heads to the house: [{pos, yaw}].
static func _rail(lv: Node, biz: Dictionary, n: int) -> Array:
	var p: Vector3 = biz["pos"]
	var out := Vector2(0, 1)
	var d := SettlementServices.design_of(lv)
	for rec: Dictionary in d.settlement_recs if d != null else []:
		for b: Dictionary in rec["buildings"]:
			if String(b["id"]) == String(biz.get("building_id", "")):
				out = ((b["door"] as Vector2) - (b["pos"] as Vector2)).normalized()
				p = Vector3((b["door"] as Vector2).x, p.y, (b["door"] as Vector2).y)
	var side := Vector2(-out.y, out.x)
	var at: Array = []
	for k in n:
		var off := (2.4 + 1.7 * float(k / 2)) * (1.0 if k % 2 == 0 else -1.0)
		var q := Vector2(p.x, p.z) + out * 2.6 + side * off
		at.append({"pos": Vector3(q.x, float((lv.get(&"world") as Object).call(&"ground_y_at", q.x, q.y)), q.y), "yaw": atan2(-out.x, -out.y)})
	return at


## On a market day they are seen from the street, while he is within a stone's throw.
func tick(tl: Object, lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or not (lv is LivingValley):
		return
	_wait = LOOK_S
	var t := tl as TownLife
	var at := TownCity._where(lv)
	var biz := {}
	if at.is_finite():
		for b: Dictionary in t.businesses(lv):
			if String(b["kind"]) == String(doc().get("kind", "")) and at.distance_to(Vector2((b["pos"] as Vector3).x, (b["pos"] as Vector3).z)) < num("seen_m") and not _today(t, lv, b).is_empty():
				biz = b
				break
	var got: Array = _rec(lv)["got"] if not biz.is_empty() else []
	var key := "" if biz.is_empty() else "%s|%d|%s" % [biz["bid"], TownLife.today(lv), str(got)]
	if key == _drawn:
		return
	_drawn = key
	at_rail = []
	var old := (lv as Node).get_node_or_null(NODE)
	if old != null:
		old.free()
	if key == "":
		return
	var vm := _mounts(lv)
	var rows := _today(t, lv, biz).filter(func(r: Dictionary) -> bool:
		return not String(r["hid"]) in got and not (vm.owned.get(TownLife._slot(lv), {}) as Dictionary).has(String(r["hid"])))
	var places := _rail(lv, biz, rows.size())
	var hold := Node3D.new()
	hold.name = NODE
	lv.add_child(hold)
	for i in rows.size():
		var hid := String(rows[i]["hid"])
		at_rail.append({"hid": hid, "pos": places[i]["pos"], "yaw": places[i]["yaw"]})
		var hb := HorseBody.new()                 # a horse as those he can ride, but nobody's yet: she stands and breathes
		hb.name = "Market_" + hid
		hold.add_child(hb)
		hb.setup(hid, vm.terrain, vm.visuals)
		hb.owner_slot = -1
		hb.mode = &"idle"
		hb.place(places[i]["pos"], float(places[i]["yaw"]))


## The dusk bell's eve and a keeper asked about the town: nothing of its own; the stable says it on its card.
