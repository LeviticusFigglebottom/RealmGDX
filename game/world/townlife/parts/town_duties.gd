class_name TownDuties
extends RefCounted
## Cloud W: a town's duties found by role, in any town (lead, INBOX_W 2026-12-23 08:01 ET). "Who forges here, and where"
## has one answer, `at`: the home valley's fixed places while its people live there, else the first house of the town whose
## kind serves the duty (the theme's `towns/duties.json`, in its order of choice). As a part of TownLife it puts the duty's
## row on that house's card, and the row opens the same station card the valley's own forge, kitchen and bench open
## (ValleyCraftStations): stock, prices, the buyer's purse and what was sold are by settlement in StationCraft already.
## Any lane may add a row and ask `at`: only `id` and `kinds` are needed. `station` (with row, hint, title, body) puts a craft
## station's row on the house's card; `opens`: "ferry" puts the boat's there, at the ferry's far town; `home_prop` names the home valley's grounded prop for a duty without a station.
## Lane N: a row whose `opens` is one of ValleyTownHouse.OPENS opens lane N's card for that house (healer, bed, table, barrel,
## the neighbours' orders). `own`: kinds of house that do the thing by themselves already, so the row stands there only with
## its `row_own` words, if it has any. `home`: the home valley's own place of that name.
## Cloud X: a row without a `station` is a place of the law or the realm (watch, gaol, court, fence, hall): `opens` names whose
## card its row on the house's card brings up; a row without `row` only says where the duty is done. `home` is that place's
## name among the home valley's own (ValleyLawLife.home_places). `homes_of` are the empty houses a town sells.
## Nothing is saved here.

const PART := "service"      # row ids "service:<duty>"; `duty` is the household's day's work (TownDuty)
const DATA_SUB := "towns/duties.json"
const LAW_OPENS := ["stable", "sheet", "court", "hall"]      # cloud X's cards
const _ThemeData := preload("res://themes/theme_data.gd")


static var _rows: Dictionary = {}        # theme id -> rows   # op_lint: static ok, the main thread's (a card is opened there)


static func rows() -> Array:
	var zzt := Time.get_ticks_usec()
	var tid := DataPacks.active_theme()
	zzt = LoadTrace.zz(zzt, "town_duties.gd rows:29")
	if not _rows.has(tid):
		var d: Variant = _ThemeData.load_json(DATA_SUB)
		_rows[tid] = (d as Dictionary).get("duties", []) as Array if d is Dictionary else []
	zzt = LoadTrace.zz(zzt, "town_duties.gd rows:32")
	return _rows[tid]


static func row_of(duty: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows():
		if String(r["id"]) == duty:
			return r
	zzt = LoadTrace.zz(zzt, "town_duties.gd row_of:39")
	return {}


## The house of `sid` ("s<settlement id>") that serves `duty` ({} when the town has none of its kinds).
static func house_of(tl: TownLife, lv: Node, sid: String, duty: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return house_in(tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid), duty)


## The same among the `houses` of one town.
static func house_in(houses: Array, duty: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ValleyTownHouse.planted_home_only and String(row_of(duty).get("opens", "")) in ValleyTownHouse.OPENS:
		return {}
	zzt = LoadTrace.zz(zzt, "town_duties.gd house_in:51")
	for k: String in (row_of(duty).get("kinds", []) as Array):
		for b: Dictionary in houses:
			if String(b["kind"]) == k:
				return b
	zzt = LoadTrace.zz(zzt, "town_duties.gd house_in:55")
	return {}


## Where a duty is done in the settlement and who does it: {ok, pos, keeper, name, building_id, home}. `home`: the valley's
## own place, which has its prompt in the open.
static func at(tl: TownLife, lv: Node, settlement_id: int, duty: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := TownLife.VALLEY_SID
	zzt = LoadTrace.zz(zzt, "town_duties.gd at:62")
	for t: Dictionary in tl.towns(lv):
		if int((t["town"] as Dictionary).get("settlement_id", 0)) == settlement_id:
			sid = String((t["town"] as Dictionary)["sid"])
	zzt = LoadTrace.zz(zzt, "town_duties.gd at:65")
	if sid == TownLife.VALLEY_SID and row_of(duty).has("home"):
		var h: Variant = _home_place(lv, String(row_of(duty)["home"]))
		return {"ok": h is Vector3, "pos": h, "keeper": "", "name": "", "building_id": "", "home": true}
	zzt = LoadTrace.zz(zzt, "town_duties.gd at:68")
	if sid == TownLife.VALLEY_SID:
		var r := row_of(duty)
		var p: Variant = null
		if r.has("station"):
			p = ValleyCraftStations.anchor_of(lv, String(r["station"]))
		elif r.has("home_prop"):                     # a grounded prop of the home valley (ValleyGroundedProps)
			p = ValleyGroundedProps.use_point_of(lv, String(r["home_prop"]))
		return {"ok": p is Vector3, "pos": p, "keeper": "", "name": "", "building_id": "", "home": true}
	zzt = LoadTrace.zz(zzt, "town_duties.gd at:76")
	var b := house_of(tl, lv, sid, duty)
	zzt = LoadTrace.zz(zzt, "town_duties.gd at:77")
	return {"ok": false, "home": false} if b.is_empty() else {"ok": true, "pos": b["pos"], "keeper": String(b["keeper"]), "name": String(b["name"]),
		"building_id": String(b.get("building_id", "")), "home": false}


## The home valley's own place `named` (a row's `home`): the realm's hall by its door, the law's by ValleyLawLife, lane N's by ValleyTownHouse. Null: none.
static func _home_place(lv: Node, named: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	if named in ["cell", "court", "fence"]:
		return ValleyLawLife.of(lv).home_places(lv).get(named)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _home_place:85")
	if named != "hall":
		return ValleyTownHouse.home_place(lv, named)      # lane N's: the healer's door, the inn, the tables, the buyer
	zzt = LoadTrace.zz(zzt, "town_duties.gd _home_place:87")
	var at := (ValleyLife.of(lv).provider(ValleyFactionHall.NAME) as ValleyFactionHall).hall_pos(lv)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _home_place:88")
	return at if at.is_finite() else null


## The empty houses for sale in settlement `settlement_id` (0: the home valley's), as rows of ValleyHomes.houses.
static func homes_of(lv: Node, settlement_id: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var h := ValleyHomes.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "town_duties.gd homes_of:94")
	if h == null:
		return []
	zzt = LoadTrace.zz(zzt, "town_duties.gd homes_of:96")
	h.ensure_houses(lv.get(&"world") as Object)
	zzt = LoadTrace.zz(zzt, "town_duties.gd homes_of:97")
	return h.houses.values().filter(func(r: Dictionary) -> bool: return int(r.get("sid", 0)) == settlement_id and not h.is_ruin_for_nobody(int(r["bid"])))


static func _in_valley(biz: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(biz["sid"]).begins_with(TownLife.VALLEY_SID)


## The home valley's ferry lands at this town, so the boat back is asked for here (nothing stood on the far shore to ask).
static func _ferry_lands(lv: Node, biz: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var far: int = ValleyRoadTravel.of(lv).ferry_far_town()
	zzt = LoadTrace.zz(zzt, "town_duties.gd _ferry_lands:107")
	return far != 0 and String(biz["sid"]) == "s%d" % far


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var t := tl as TownLife
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:112")
	if _in_valley(biz):
		return []
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:114")
	var open := t.is_open_now(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:115")
	var barred := t.banned(st)
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:116")
	var shut := t.manner_of(lv, biz) == "refuse"      # a keeper who knows him wanted (SP S26)
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:117")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:118")
	var v := t.vars_of(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:119")
	for r: Dictionary in rows():
		if String(r.get("opens", "")) == "stray":                       # his horse is out of his reach (ValleyHorseFetch): a row for each
			if open and String(house_of(t, lv, String(biz["sid"]), String(r["id"])).get("bid", "")) == String(biz["bid"]):
				for q: Dictionary in _strays(lv, biz):
					out.append(q.merged({"id": "%s:%s:%s" % [PART, String(r["id"]), String(q["id"])]}, true))
			continue
		# Of the boat he may ask at a shut door too: who came over by the morning ferry found the alehouse not yet open, and
		# nobody to ask. The ferryman keeps his own hours.
		var opens := String(r.get("opens", ""))
		var ferry := opens == "ferry"
		if not open and not ferry:
			continue
		# The law's houses and the stable serve everybody; who is barred from the house gets nothing else of it, and to a wanted
		# man nobody lends a workbench or a bed. Cuts are seen to whoever he is.
		var law := opens in LAW_OPENS
		if not law and (barred or shut and opens != "healer" and not ferry):
			continue
		# A duty without a station or a card is only looked up (its lane has a card of its own).
		var key := ("row" if _ferry_lands(lv, biz) else "") if ferry else ValleyTownHouse.row_key(r, biz)
		if law:
			key = "row" if _offered(lv, r) else ""
		if key != "" and String(house_of(t, lv, String(biz["sid"]), String(r["id"])).get("bid", "")) == String(biz["bid"]):
			var led_out := "_out" if opens == "stable" and _horse_here(lv, biz) else ""
			v.merge(_horse_words(lv, r), true)
			out.append({"id": "%s:%s" % [PART, String(r["id"])], "text": TownModel.fill(String(r[key + led_out]), v), "enabled": true, "hint": TownModel.fill(String(r["hint" + led_out]), v)})
	zzt = LoadTrace.zz(zzt, "town_duties.gd extra_choices:144")
	return out


static func _strays(lv: Node, biz: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var vm := ValleyHorseDealings.mounts(lv)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _strays:149")
	return ValleyHorseFetch.rows(vm, int(lv.get(&"local_slot")), biz["pos"]) if vm != null and biz["pos"] is Vector3 else []


## What the keeper says to a man the watch is asking for, over his greeting.
func extra_body(_tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(ValleyLawLife.of(lv).towns_of(lv).shop_manner(biz)["line"]) if lv is LivingValley else ""


static func _horse_words(lv: Node, r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if String(r.get("opens", "")) != "stable":
		return {}
	zzt = LoadTrace.zz(zzt, "town_duties.gd _horse_words:160")
	return {"horse": String(ValleyMounts.of(lv).horse_state(int(lv.get(&"local_slot"))).get("name", "")), "price": int(r["price"])}      # theme-lint: ok (the token of the theme's own words)


## Whether his horse stands in this house's stable.
static func _horse_here(lv: Node, biz: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var hs := ValleyMounts.of(lv).horse_state(int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _horse_here:166")
	return String(hs["state"]) == "stabled" and (hs["pos"] as Vector3).distance_to(biz["pos"]) < ValleyMounts.STABLE_NEAR_M


## His horse put up in a town's stable or led out of it: {ok, text}.
func _stable(t: TownLife, lv: Node, biz: Dictionary, r: Dictionary, v: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := ValleyMounts.of(lv)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:172")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:173")
	v.merge(_horse_words(lv, r), true)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:174")
	if _horse_here(lv, biz):
		m.lead_out(slot, biz["pos"])
		return {"ok": true, "text": TownModel.fill(String(r["out"]), v)}
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:177")
	if TownLife.money_of(lv.get(&"session"), slot) < int(r["price"]):
		return {"ok": false, "text": TownModel.fill(String(r["poor"]), v)}
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:179")
	if not bool(m.put_up(slot, biz["pos"]).get("ok", false)):
		return {"ok": false, "text": TownModel.fill(String(r["far"]), v)}
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:181")
	t.pay(lv, -int(r["price"]))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _stable:182")
	return {"ok": true, "text": TownModel.fill(String(r["in"]), v)}


## What the watch of the town has written of him: {ok, text}.
func _sheet(lv: Node, r: Dictionary, v: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := ValleyLawLife.of(lv).law(lv)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _sheet:188")
	var here := lw.charges_here(int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _sheet:189")
	v["charges"] = ", ".join(PackedStringArray(here.map(func(ch: Dictionary) -> String: return lw.charge_line(ch))))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _sheet:190")
	return {"ok": true, "text": TownModel.fill(String(r["clean" if here.is_empty() else "held"]), v)}


## A row for somebody the duty concerns: the court's is for whoever has a charge or a posted fine to answer, the hall's for
## whoever is in a realm's land, the stable's for whoever has a horse.
static func _offered(lv: Node, r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if String(r.get("opens", "")) == "stable":
		return ValleyMounts.of(lv).owns_horse(int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _offered:198")
	if String(r.get("opens", "")) == "hall":
		var cn := ValleyCouncil.of(lv.get(&"session"))
		return cn != null and cn.home(int(lv.get(&"local_slot"))) != ""
	zzt = LoadTrace.zz(zzt, "town_duties.gd _offered:201")
	if String(r.get("opens", "")) != "court":
		return true
	zzt = LoadTrace.zz(zzt, "town_duties.gd _offered:203")
	var lw := ValleyLawLife.of(lv).law(lv)
	zzt = LoadTrace.zz(zzt, "town_duties.gd _offered:204")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "town_duties.gd _offered:205")
	return lw != null and (not lw.charges_here(slot).is_empty() or lw.posted_fines(slot) > 0)


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := row_of(id.get_slice(":", 1))
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:210")
	if String(r.get("opens", "")) == "ferry" and _ferry_lands(lv, biz):
		(tl as TownLife).put_down()
		return {"ok": bool(ValleyRoadTravel.of(lv).open_ferry(int(lv.get(&"local_slot"))).get("ok", false)), "text": ""}
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:213")
	if _in_valley(biz):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:215")
	if String(r.get("opens", "")) == "stray":
		var vm := ValleyHorseDealings.mounts(lv)
		var slot := int(lv.get(&"local_slot"))
		if vm == null or not (biz["pos"] is Vector3):
			return {"ok": false, "text": ""}
		var did := ValleyHorseFetch.pay(vm, slot) if id.get_slice(":", 2) == "fetchpay" else ValleyHorseFetch.send(vm, slot, id.get_slice(":", 3), biz["pos"], String(biz["name"]), false)
		return {"ok": bool(did["ok"]), "text": String(did["line"])}
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:222")
	if String(r.get("opens", "")) in ValleyTownHouse.OPENS:
		return ValleyTownHouse.open(tl as TownLife, lv, r, biz, id.get_slice(":", 2) if id.get_slice_count(":") > 2 else "")
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:224")
	if not r.has("station") and not String(r.get("opens", "")) in LAW_OPENS:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:226")
	var v := (tl as TownLife).vars_of(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:227")
	v["house"] = String(biz["name"])
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:228")
	if String(r.get("opens", "")) in ["stable", "sheet"]:
		var res := _stable(tl as TownLife, lv, biz, r, v) if String(r["opens"]) == "stable" else _sheet(lv, r, v)
		(tl as TownLife).present_main(lv, String(res["text"]))
		return res
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:232")
	(tl as TownLife).put_down()        # one card at a time: the house's makes way for the station's
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:233")
	if String(r.get("opens", "")) == "court":
		return {"ok": bool(ValleyLawLife.of(lv).open_court(lv).get("ok", true)), "text": ""}
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:235")
	if String(r.get("opens", "")) == "hall":
		return {"ok": (ValleyLife.of(lv).provider(ValleyFactionHall.NAME) as ValleyFactionHall).use_interact_target(lv, {}), "text": ""}
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:237")
	var ok := ValleyCraftStations.of(lv).open(String(r["station"]), {"title": TownModel.fill(String(r["title"]), v), "body": TownModel.fill(String(r["body"]), v), "keeper": String(biz["keeper"])})
	zzt = LoadTrace.zz(zzt, "town_duties.gd choose:238")
	return {"ok": ok, "text": ""}
