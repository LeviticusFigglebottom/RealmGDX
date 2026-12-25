class_name ValleyTownHouse
extends RefCounted
## Lane N by role (docs/cloud/n/reach/roles.md): the healer, a bed and a seat by the fire, the table, the barrel and the
## neighbours' orders at the houses of any town of the country. Which house serves which of them has one answer, TownDuties
## (data/themes/<theme>/towns/duties.json); its rows name one of OPENS, and this opens lane N's own card there with a `here`:
##   {id (settlement id), sid, town, house, keeper, healer (the keeper), bid, kind, building, pos}
## Belorgard's own places keep their prompts in the open and their words. Words of the towns: data/ai/valley_weave.json `towns`.
## Nothing is saved here: a town's fame of the player and a keeper's friendship are TownLifeLog's.

const OPENS := ["healer", "bed", "table", "barrel", "orders"]
const EDGE_M := 45.0
const FAVOUR_MIN := 60

## Planted fault for the tests: the rule as it was, one healer in the world and one table.
static var planted_home_only := false


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyWeave.doc().get("towns", {}) as Dictionary


## The town's word `key` of `group`, "" when it has none of its own (the caller keeps Belorgard's).
static func word(group: String, key: String, here: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = doc().get(group, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd word:25")
	return fill(String(g[key]), here) if g.has(key) else ""


## Only {names} the house has are filled: the words keep their %d and %s for the caller.
static func fill(text: String, here: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for k: String in here:
		if here[k] is String:
			text = text.replace("{%s}" % k, String(here[k]))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd fill:33")
	return text


static func here_of(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := tl.town_of(lv, String(biz["sid"]))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd here_of:38")
	return {"id": int(t.get("settlement_id", 0)), "sid": String(biz["sid"]), "town": String(t.get("name", "")), "house": String(biz["name"]),
		"keeper": String(biz["keeper"]), "healer": String(biz["keeper"]), "healer_full": String(biz["keeper"]), "bid": String(biz["bid"]), "kind": String(biz["kind"]),
		"building": String(biz.get("building_id", "")), "pos": biz["pos"]}


# ------------------------------------------------------------------ the rows (TownDuties)

## The key of the row's words on `biz`'s card ("row", or "row_own" where the house does the main thing by itself); "" for none.
static func row_key(r: Dictionary, biz: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var own := String(biz["kind"]) in (r.get("own", []) as Array)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd row_key:48")
	return ("row_own" if r.has("row_own") else "") if own else ("row" if r.has("row") else "")


static func open(tl: TownLife, lv: Node, r: Dictionary, biz: Dictionary, sub: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var here := here_of(tl, lv, biz)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd open:53")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd open:54")
	match String(r["opens"]):
		"healer":
			tl.put_down()
			ValleyNeeds.of(lv).open_card(slot, "healer", here)
			return {"ok": true, "text": ""}
		"table", "barrel":
			tl.put_down()
			ValleyFamily.of(lv).open_card(slot, "table" if String(r["opens"]) == "table" else "stage", "", here)
			return {"ok": true, "text": ""}
		"bed":
			return _bed(tl, lv, r, biz, here, sub)
		"orders":
			return _orders(tl, lv, biz, here, sub)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd open:67")
	return {"ok": false, "text": ""}


## The home valley's own place of a row's `home`: the healer's door, the inn's, the table, the barrel, the buyer's stand.
static func home_place(lv: Node, named: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	var p := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd home_place:73")
	match named:
		"healer":
			p = ValleyNeeds.of(lv).point("healer_door")
		"inn":
			var e := FlagonDoor.of(lv).entry()
			p = e["outside"] if not e.is_empty() else p
		"table":
			p = ValleyFamily.of(lv).table_pos
		"barrel":
			p = ValleyFamily.of(lv).stage_pos
		"buyer":
			p = (ValleyLand.of(lv).places.get("buyer", {}) as Dictionary).get("pos", p)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd home_place:85")
	return p if p.is_finite() and p != Vector3.ZERO else null


# ------------------------------------------------------------------ a bed, a seat by the fire

## A bed where the house lets none of its own (an inn's are on its shelf already), and at each of them the hours to sit out:
## one sleep a night, by TownLife's and the Flagon's one rule (no_bed).
static func _bed(tl: TownLife, lv: Node, r: Dictionary, biz: Dictionary, here: Dictionary, sub: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := ValleyOrientation.visible_minute(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:94")
	var rest := ValleyRest.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:95")
	var rate := bed_rate(biz)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:96")
	var why := tl.no_bed(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:97")
	if sub == "sleep":
		if why != "" or String(biz["kind"]) in (r.get("own", []) as Array) or TownLife.money_of(lv.get(&"session"), int(lv.get(&"local_slot"))) < rate:
			return {"ok": false, "text": why}
		tl.put_down()
		tl.pay(lv, -rate)
		return {"ok": tl._sleep(lv, int(lv.get(&"local_slot")), biz), "text": "", "paid": rate}
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:103")
	if sub == "favour":                        # cloud CT: a bed for an hour's work, where the house keeps no inn
		if why != "" or String(biz["kind"]) in (r.get("own", []) as Array):
			return {"ok": false, "text": why}
		tl.put_down()
		tl._pass_time(lv, FAVOUR_MIN)
		return {"ok": tl._sleep(lv, int(lv.get(&"local_slot")), biz), "text": "", "paid": 0}
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:109")
	for o: Dictionary in ValleyRest.wait_options(now):
		if String(o["id"]) == sub:
			tl.put_down()
			return rest.wait_indoors(int(o["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:113")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:114")
	if not String(biz["kind"]) in (r.get("own", []) as Array):
		var have := TownLife.money_of(lv.get(&"session"), int(lv.get(&"local_slot")))
		choices.append({"id": TownDuties.PART + ":bed:sleep", "text": word("bed", "sleep", here).replace("{rate}", str(rate)).replace("{wake}", ValleyRest.clock_text(ValleyOrientation.WAKE_HOUR * 60)),
			"enabled": why == "" and have >= rate, "hint": why if why != "" else ("" if have >= rate else word("bed", "short", here))})
		choices.append({"id": TownDuties.PART + ":bed:favour", "text": word("bed", "favour", here).replace("{wake}", ValleyRest.clock_text(ValleyOrientation.WAKE_HOUR * 60)),
			"enabled": why == "", "hint": why if why != "" else word("bed", "favour_hint", here)})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:120")
	for o2: Dictionary in ValleyRest.wait_options(now):
		choices.append({"id": TownDuties.PART + ":bed:" + String(o2["id"]), "text": word("bed", String(o2["id"]), here).replace("{until}", String(o2["until"])), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:122")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:123")
	tl.show_page(lv, TownDuties.PART, {"title": String(here["house"]), "subtitle": String(here["keeper"]), "body": word("bed", "body", here),
		"facts": [{"k": ValleyRest.word("fact_time"), "v": ValleyRest.clock_text(now)}], "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _bed:125")
	return {"ok": true, "text": ""}


## What a place on somebody's floor or bench costs: the inn's common bed, by the town's wealth.
static func bed_rate(biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var by: Array = doc().get("bed_cp_by_wealth", [6, 8, 10, 12])
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd bed_rate:131")
	return int(by[clampi(int(biz.get("wealth", 1)), 0, by.size() - 1)])


# ------------------------------------------------------------------ the neighbours' orders

static func _orders(tl: TownLife, lv: Node, biz: Dictionary, here: Dictionary, sub: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var land := ValleyLand.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:138")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:139")
	var out := {"ok": true, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:140")
	if sub != "":
		out = land.town_order(slot, here, sub)
		out["text"] = String(out.get("line", ""))
		if bool(out.get("ok", false)) and sub == "give":
			fame(lv, slot, here, int(doc().get("fame_order", 2)))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:145")
	var rows := land.town_order_rows(slot, here, askers(tl, lv, biz))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:146")
	var body := String(rows["body"])
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:147")
	if String(out["text"]) != "":
		body = String(out["text"]) + ("\n\n" + body if body != "" else "")
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:149")
	var choices: Array = (rows["choices"] as Array).map(func(c: Dictionary) -> Dictionary:
		var d := c.duplicate()
		d["id"] = TownDuties.PART + ":buyer:" + String(c["id"]).trim_prefix("order:")
		return d)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:153")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:154")
	tl.show_page(lv, TownDuties.PART, {"title": String(here["house"]), "subtitle": String(here["keeper"]), "body": body,
		"facts": [{"k": String((ValleyOrders.cfg()["words"] as Dictionary)["fact"]), "v": String(rows["fact"])}] if String(rows["fact"]) != "" else [], "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd _orders:156")
	return out


## Who in the town wants what the order kinds name: {kind id: the keeper of the first house of its `of`}, not the buyer's own.
static func askers(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return askers_in(tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == String(biz["sid"])), biz)


static func askers_in(town_houses: Array, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd askers_in:166")
	var houses := town_houses.filter(func(b: Dictionary) -> bool: return String(b["bid"]) != String(biz["bid"]))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd askers_in:167")
	for k: Dictionary in ValleyOrders.cfg().get("town_kinds", []):
		for want: Variant in (k["of"] as Array):
			for b: Dictionary in houses:
				if not out.has(String(k["id"])) and String(b["kind"]) == String(want):
					out[String(k["id"])] = String(b["keeper"])
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd askers_in:172")
	return out


# ------------------------------------------------------------------ the town's people

static func fame(lv: Node, slot: int, here: Dictionary, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	if n != 0:
		TownLifeLog.of(lv.get(&"session")).add_fame(slot, String(here["sid"]), n)


## The keeper thinks `n` better (or worse) of the player: the same friendship his card shows.
static func keeper_minds(lv: Node, here: Dictionary, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd keeper_minds:185")
	var b := tl.business(lv, String(here["bid"])) if tl != null else {}
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd keeper_minds:186")
	if b.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd keeper_minds:188")
	var st := tl.state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd keeper_minds:189")
	tl._friend(st, n)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd keeper_minds:190")
	TownLifeLog.of(lv.get(&"session")).set_biz(int(lv.get(&"local_slot")), String(here["bid"]), st)


## Its settlement record in the country's plan, {}.
static func record(lv: Node, id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd record:196")
	if d != null and id != 0:
		for r: Dictionary in d.settlement_recs:
			if int(r.get("settlement_id", 0)) == id:
				return r
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd record:200")
	return {}


## The townsfolk at a house's door and in it who could see or hear, [{who, role, pos}] (nobody asleep at home), nearest first.
static func folk(lv: Node, here: Dictionary, r_m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd folk:206")
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd folk:207")
	if sc == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd folk:209")
	var c := Vector2((here["pos"] as Vector3).x, (here["pos"] as Vector3).z)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd folk:210")
	for tw: SettlementCrowd.Town in sc.towns:
		if int(tw.rec.get("settlement_id", 0)) != int(here["id"]):
			continue
		for a: SettlementCrowd.Agent in tw.agents:
			if a.age != "child" and not (a.phase == SettlementCrowd.PH_INDOORS and a.place_kind == "home") and a.pos2.distance_to(c) <= r_m:
				out.append({"who": a.name, "role": HamletPeople._role(String(a.r.get("role", "commoner"))), "pos": Vector3(a.pos2.x, (here["pos"] as Vector3).y, a.pos2.y), "d": a.pos2.distance_to(c)})
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd folk:216")
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["d"]) < float(y["d"]))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd folk:217")
	return out


## How greedy the keeper is (-100..100): a resident's own nature, drawn as the people's store draws it for a townsman.
static func greed(lv: Node, here: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd greed:223")
	var rec := record(lv, int(here["id"]))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd greed:224")
	var key := String(here["bid"])
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd greed:225")
	if sc != null and not rec.is_empty():
		for r: Dictionary in SettlementServices.cast_of(rec, sc.seed_val)["residents"]:
			if String(r.get("name", "")).replace("~", "").replace("  ", " ").strip_edges() == String(here["keeper"]):
				key = String(r["id"])
				break
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd greed:230")
	var traits: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd greed:231")
	for i in 8:
		traits.append(RealmRng.draw_int_range((sc.seed_val if sc != null else 0) * 7919 + 0x7A11, AiData.key_id(key), RealmRng.STREAM_GEN_TRAITS, i, 0, -45, 65))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd greed:233")
	return ValleyFamily.E.pole(traits, &"greedy")


## What a singer there sings of: {names {settlement, realm, ruler, enemy}, reasons, mood}, from the Chronicle's own rows.
static func matters(lv: Node, here: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"names": {"settlement": String(here["town"])}, "reasons": [], "mood": 0}
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd matters:239")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd matters:240")
	if s == null or s.chronicle == null or s.deeds == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd matters:242")
	for v: Variant in s.chronicle.call(&"get_settlements"):
		if v is Dictionary and int((v as Dictionary).get("id", 0)) == int(here["id"]):
			var nm := s.deeds.realm_names(int((v as Dictionary).get("owner", 0)))
			(out["names"] as Dictionary).merge(nm)
			var tp := TownPressure.from_settlement(v, nm.has("enemy"))
			out["reasons"] = tp.reasons
			out["mood"] = int(tp.value)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd matters:249")
	return out


## The wells on the squares of the country's towns: [Vector3].
static func wells(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd wells:255")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd wells:256")
	if d != null:
		for r: Dictionary in d.settlement_recs:
			for p: Dictionary in r.get("centre_pieces", []):
				if String(p.get("type", "")).ends_with("_well"):
					var at: Vector2 = p["pos"]
					out.append(Vector3(at.x, float(r["ground_y"]), at.y))
	zzt = LoadTrace.zz(zzt, "valley_town_house.gd wells:262")
	return out
