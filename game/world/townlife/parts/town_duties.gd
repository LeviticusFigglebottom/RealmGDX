class_name TownDuties
extends RefCounted
## Cloud W: a town's duties found by role, in any town (lead, INBOX_W 2026-12-23 08:01 ET). "Who forges here, and where"
## has one answer, `at`: the home valley's fixed places while its people live there, else the first house of the town whose
## kind serves the duty (the theme's `towns/duties.json`, in its order of choice). As a part of TownLife it puts the duty's
## row on that house's card, and the row opens the same station card the valley's own forge, kitchen and bench open
## (ValleyCraftStations): stock, prices, the buyer's purse and what was sold are by settlement in StationCraft already.
## Any lane may add a row and ask `at`: only `id` and `kinds` are needed. `station` (with row, hint, title, body) puts a craft
## station's row on the house's card; `opens`: "ferry" puts the boat's there, at the ferry's far town; `home_prop` names the home valley's grounded prop for a duty without a station.
## Nothing is saved here.

const PART := "service"      # row ids "service:<duty>"; `duty` is the household's day's work (TownDuty)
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
	if sid == TownLife.VALLEY_SID:
		var r := row_of(duty)
		var p: Variant = null
		if r.has("station"):
			p = ValleyCraftStations.anchor_of(lv, String(r["station"]))
		elif r.has("home_prop"):                     # a grounded prop of the home valley (ValleyGroundedProps)
			p = ValleyGroundedProps.use_point_of(lv, String(r["home_prop"]))
		return {"ok": p is Vector3, "pos": p, "keeper": "", "name": "", "building_id": "", "home": true}
	var b := house_of(tl, lv, sid, duty)
	return {"ok": false, "home": false} if b.is_empty() else {"ok": true, "pos": b["pos"], "keeper": String(b["keeper"]), "name": String(b["name"]),
		"building_id": String(b.get("building_id", "")), "home": false}


static func _in_valley(biz: Dictionary) -> bool:
	return String(biz["sid"]).begins_with(TownLife.VALLEY_SID)


## The home valley's ferry lands at this town, so the boat back is asked for here (nothing stood on the far shore to ask).
static func _ferry_lands(lv: Node, biz: Dictionary) -> bool:
	var far: int = ValleyRoadTravel.of(lv).ferry_far_town()
	return far != 0 and String(biz["sid"]) == "s%d" % far


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if _in_valley(biz) or t.banned(st):
		return []
	var open := t.is_open_now(lv, biz)
	var out: Array = []
	var v := t.vars_of(lv, biz)
	for r: Dictionary in rows():
		if r.has("station") and not open:
			continue
		# Of the boat he may ask at a shut door too: who came over by the morning ferry found the alehouse not yet open, and
		# nobody to ask. The ferryman keeps his own hours.
		if not r.has("station") and not (String(r.get("opens", "")) == "ferry" and _ferry_lands(lv, biz)):      # only looked up: its lane has a card of its own
			continue
		if String(house_of(t, lv, String(biz["sid"]), String(r["id"])).get("bid", "")) == String(biz["bid"]):
			out.append({"id": "%s:%s" % [PART, String(r["id"])], "text": TownModel.fill(String(r["row"]), v), "enabled": true, "hint": TownModel.fill(String(r["hint"]), v)})
	return out


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var r := row_of(id.get_slice(":", 1))
	if String(r.get("opens", "")) == "ferry" and _ferry_lands(lv, biz):
		(tl as TownLife).put_down()
		return {"ok": bool(ValleyRoadTravel.of(lv).open_ferry(int(lv.get(&"local_slot"))).get("ok", false)), "text": ""}
	if not r.has("station") or _in_valley(biz):
		return {"ok": false, "text": ""}
	var v := (tl as TownLife).vars_of(lv, biz)
	v["house"] = String(biz["name"])
	(tl as TownLife).put_down()        # one card at a time: the house's makes way for the station's
	var ok := ValleyCraftStations.of(lv).open(String(r["station"]), {"title": TownModel.fill(String(r["title"]), v), "body": TownModel.fill(String(r["body"]), v), "keeper": String(biz["keeper"])})
	return {"ok": ok, "text": ""}
