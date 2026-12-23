class_name TownDuties
extends RefCounted
## Cloud W: a town's duties found by role, in any town (lead, INBOX_W 2026-12-23 08:01 ET). "Who forges here, and where"
## has one answer, `at`: the home valley's fixed places while its people live there, else the first house of the town whose
## kind serves the duty (the theme's `towns/duties.json`, in its order of choice). As a part of TownLife it puts the duty's
## row on that house's card, and the row opens the same station card the valley's own forge, kitchen and bench open
## (ValleyCraftStations): stock, prices, the buyer's purse and what was sold are by settlement in StationCraft already.
## Cloud X: a row without a `station` is a place of the law or the realm (watch, gaol, court, fence, hall): `opens` names whose
## card its row on the house's card brings up; a row without `row` only says where the duty is done. `home` is that place's
## name among the home valley's own (ValleyLawLife.home_places). `homes_of` are the empty houses a town sells.
## Nothing is saved here.

const PART := "duty"
const DATA_SUB := "towns/duties.json"
const _ThemeData := preload("res://themes/theme_data.gd")


static var _rows: Dictionary = {}        # theme id -> rows   # op_lint: static ok, the main thread's (a card is opened there)


static func rows() -> Array:
	var tid := DataPacks.active_theme()
	if not _rows.has(tid):
		var d: Variant = _ThemeData.load_json(DATA_SUB)
		_rows[tid] = (d as Dictionary).get("duties", []) as Array if d is Dictionary else []
	return _rows[tid]


static func row_of(duty: String) -> Dictionary:
	for r: Dictionary in rows():
		if String(r["id"]) == duty:
			return r
	return {}


## The house of `sid` ("s<settlement id>") that serves `duty` ({} when the town has none of its kinds).
static func house_of(tl: TownLife, lv: Node, sid: String, duty: String) -> Dictionary:
	var houses := tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid)
	for k: String in (row_of(duty).get("kinds", []) as Array):
		for b: Dictionary in houses:
			if String(b["kind"]) == k:
				return b
	return {}


## Where a duty is done in the settlement and who does it: {ok, pos, keeper, name, building_id, home}. `home`: the valley's
## own place, which has its prompt in the open.
static func at(tl: TownLife, lv: Node, settlement_id: int, duty: String) -> Dictionary:
	var sid := TownLife.VALLEY_SID
	for t: Dictionary in tl.towns(lv):
		if int((t["town"] as Dictionary).get("settlement_id", 0)) == settlement_id:
			sid = String((t["town"] as Dictionary)["sid"])
	if sid == TownLife.VALLEY_SID and row_of(duty).has("home"):
		var h: Variant = _home_place(lv, String(row_of(duty)["home"]))
		return {"ok": h is Vector3, "pos": h, "keeper": "", "name": "", "building_id": "", "home": true}
	if sid == TownLife.VALLEY_SID and row_of(duty).has("station"):
		var p: Variant = ValleyCraftStations.anchor_of(lv, String(row_of(duty).get("station", "")))
		return {"ok": p is Vector3, "pos": p, "keeper": "", "name": "", "building_id": "", "home": true}
	var b := house_of(tl, lv, sid, duty)
	return {"ok": false, "home": false} if b.is_empty() else {"ok": true, "pos": b["pos"], "keeper": String(b["keeper"]), "name": String(b["name"]),
		"building_id": String(b.get("building_id", "")), "home": false}


## The home valley's own place `named` (a row's `home`): the realm's hall by its door, the law's by ValleyLawLife. Null: none.
static func _home_place(lv: Node, named: String) -> Variant:
	if named != "hall":
		return ValleyLawLife.of(lv).home_places(lv).get(named)
	var at := (ValleyLife.of(lv).provider(ValleyFactionHall.NAME) as ValleyFactionHall).hall_pos(lv)
	return at if at.is_finite() else null


## The empty houses for sale in settlement `settlement_id` (0: the home valley's), as rows of ValleyHomes.houses.
static func homes_of(lv: Node, settlement_id: int) -> Array:
	var h := ValleyHomes.of(lv.get(&"session"))
	if h == null:
		return []
	h.ensure_houses(lv.get(&"world") as Object)
	return h.houses.values().filter(func(r: Dictionary) -> bool: return int(r.get("sid", 0)) == settlement_id)


static func _in_valley(biz: Dictionary) -> bool:
	return String(biz["sid"]).begins_with(TownLife.VALLEY_SID)


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if _in_valley(biz) or not t.is_open_now(lv, biz):
		return []
	var barred := t.banned(st) or t.manner_of(lv, biz) == "refuse"
	var out: Array = []
	var v := t.vars_of(lv, biz)
	for r: Dictionary in rows():
		if r.has("row") and (not barred or r.has("opens")) and _offered(lv, r) and String(house_of(t, lv, String(biz["sid"]), String(r["id"])).get("bid", "")) == String(biz["bid"]):
			var led_out := "_out" if String(r.get("opens", "")) == "stable" and _horse_here(lv, biz) else ""
			v.merge(_horse_words(lv, r), true)
			out.append({"id": "%s:%s" % [PART, String(r["id"])], "text": TownModel.fill(String(r["row" + led_out]), v), "enabled": true, "hint": TownModel.fill(String(r["hint" + led_out]), v)})
	return out


## What the keeper says to a man the watch is asking for, over his greeting.
func extra_body(_tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	return String(ValleyLawLife.of(lv).towns_of(lv).shop_manner(biz)["line"]) if lv is LivingValley else ""


## And what the risk costs him where it is taken for coin.
func price_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	return int((ValleyRegard.data().get("keepers", {}) as Dictionary).get("dear_bp", 15000)) - 10000 if (tl as TownLife).manner_of(lv, biz) == "dear" else 0


static func _horse_words(lv: Node, r: Dictionary) -> Dictionary:
	if String(r.get("opens", "")) != "stable":
		return {}
	return {"horse": String(ValleyMounts.of(lv).horse_state(int(lv.get(&"local_slot"))).get("name", "")), "price": int(r["price"])}      # theme-lint: ok (the token of the theme's own words)


## Whether his horse stands in this house's stable.
static func _horse_here(lv: Node, biz: Dictionary) -> bool:
	var hs := ValleyMounts.of(lv).horse_state(int(lv.get(&"local_slot")))
	return String(hs["state"]) == "stabled" and (hs["pos"] as Vector3).distance_to(biz["pos"]) < ValleyMounts.STABLE_NEAR_M


## His horse put up in a town's stable or led out of it: {ok, text}.
func _stable(t: TownLife, lv: Node, biz: Dictionary, r: Dictionary, v: Dictionary) -> Dictionary:
	var m := ValleyMounts.of(lv)
	var slot := int(lv.get(&"local_slot"))
	v.merge(_horse_words(lv, r), true)
	if _horse_here(lv, biz):
		m.lead_out(slot, biz["pos"])
		return {"ok": true, "text": TownModel.fill(String(r["out"]), v)}
	if TownLife.money_of(lv.get(&"session"), slot) < int(r["price"]):
		return {"ok": false, "text": TownModel.fill(String(r["poor"]), v)}
	if not bool(m.put_up(slot, biz["pos"]).get("ok", false)):
		return {"ok": false, "text": TownModel.fill(String(r["far"]), v)}
	t.pay(lv, -int(r["price"]))
	return {"ok": true, "text": TownModel.fill(String(r["in"]), v)}


## What the watch of the town has written of him: {ok, text}.
func _sheet(lv: Node, r: Dictionary, v: Dictionary) -> Dictionary:
	var lw := ValleyLawLife.of(lv).law(lv)
	var here := lw.charges_here(int(lv.get(&"local_slot")))
	v["charges"] = ", ".join(PackedStringArray(here.map(func(ch: Dictionary) -> String: return lw.charge_line(ch))))
	return {"ok": true, "text": TownModel.fill(String(r["clean" if here.is_empty() else "held"]), v)}


## A row for somebody the duty concerns: the court's is for whoever has a charge or a posted fine to answer, the hall's for
## whoever is in a realm's land, the stable's for whoever has a horse.
static func _offered(lv: Node, r: Dictionary) -> bool:
	if String(r.get("opens", "")) == "stable":
		return ValleyMounts.of(lv).owns_horse(int(lv.get(&"local_slot")))
	if String(r.get("opens", "")) == "hall":
		var cn := ValleyCouncil.of(lv.get(&"session"))
		return cn != null and cn.home(int(lv.get(&"local_slot"))) != ""
	if String(r.get("opens", "")) != "court":
		return true
	var lw := ValleyLawLife.of(lv).law(lv)
	var slot := int(lv.get(&"local_slot"))
	return lw != null and (not lw.charges_here(slot).is_empty() or lw.posted_fines(slot) > 0)


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var r := row_of(id.get_slice(":", 1))
	if r.is_empty() or _in_valley(biz):
		return {"ok": false, "text": ""}
	var v := (tl as TownLife).vars_of(lv, biz)
	v["house"] = String(biz["name"])
	if String(r.get("opens", "")) in ["stable", "sheet"]:
		var res := _stable(tl as TownLife, lv, biz, r, v) if String(r["opens"]) == "stable" else _sheet(lv, r, v)
		(tl as TownLife).present_main(lv, String(res["text"]))
		return res
	(tl as TownLife).put_down()        # one card at a time: the house's makes way for the station's
	if String(r.get("opens", "")) == "court":
		return {"ok": bool(ValleyLawLife.of(lv).open_court(lv).get("ok", true)), "text": ""}
	if String(r.get("opens", "")) == "hall":
		return {"ok": (ValleyLife.of(lv).provider(ValleyFactionHall.NAME) as ValleyFactionHall).use_interact_target(lv, {}), "text": ""}
	var ok := ValleyCraftStations.of(lv).open(String(r["station"]), {"title": TownModel.fill(String(r["title"]), v), "body": TownModel.fill(String(r["body"]), v)})
	return {"ok": ok, "text": ""}
