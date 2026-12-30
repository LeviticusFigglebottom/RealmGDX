class_name TownCourt
extends RefCounted
## Cloud CT part "court" (docs/cloud/ct/SEATS.md): the hall where a realm's ruler sits, in whichever walked place is that realm's capital
## today (the Chronicle's word, read live: a seat that moves takes the court with it). People on the road send a stranger there with his
## plea (SeatWays); here is what he can have done:
##   the day     who rules, the tax, war and peace, in a few lines, each one the Chronicle's
##   the clerk   strikes out what is posted on his name, for its price (ValleyLaw.pay_posted)
##   the letter  safe conduct: the guards at that realm's border posts ask him no toll while it runs (RealmCollectors._waiver asks `safe`)
## Where no capital lies near enough to ride to, the country has a governor's court (the record's `ruled_by`: "governor", RegionPlanner._choose_seat):
## the governor is the Chronicle's own (the notable whose office is that province), speaks in the ruler's name and never as the ruler: what only the
## ruler can give is refused in plain words, with the capital's name and the way there. A picture of the ruler and the realm's arms hang in the hall
## (GovernorWall). `title_of` is the one name of the court, for hall, talk, journal and map.
## The court is the seat's own hall where the country has one (rec["compounds"], SeatPlan), else the first house of `at` that is kept.
## At home the realm's own hall is it (ValleyFactionHall): its card has the letter too, while home is that realm's capital.
## Kept in TownLifeLog.part(slot, "court"): {safe: {realm id: the day it ends}}. No draws. MULTIPLAYER_READY.

const _ThemeData = preload("res://themes/theme_data.gd")
const SUB := "towns/court.json"
const PART := "court"
const PREFIX := "court:"

static var planted := ""                # tests only: "forged": every letter holds; "anywhere": every hall is a court; "crowned": a governor passes for the ruler

var _t := 0.0
var _walls: Dictionary = {}             # sid -> GovernorWall, while he is near


static func doc() -> Dictionary:
	return _ThemeData.table(SUB)


static func word(key: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((doc()["words"] as Dictionary)[key]), v)


# ------------------------------------------------------------------ whose court, and where

## The living realm whose ruler sits in the settlement, {} when none does. `realms`: get_realms().
static func realm_at(realms: Array, sid: int, owner: int) -> Dictionary:
	for r: Dictionary in realms:
		if bool(r.get("alive", false)) and int(r.get("capital", 0)) == sid and int(r["id"]) == owner:
			return r
	return {}


## The realm that holds `sid` through a governor: its row with `gov` {id, name, acting} (acting: the office is empty, and one of the realm's notables of that province stands in, by the order of `stand_in`; name "" where there is none) and `cap` (its capital's name), {} when
## nobody holds the place, or its own ruler sits there. `rows`: get_settlements(); `notables`: get_notables(0).
static func governed(realms: Array, rows: Array, notables: Array, sid: int) -> Dictionary:
	var here := {}
	var names := {}
	var at := {}
	for t: Dictionary in rows:
		at[int(t["id"])] = int(t.get("province", 0))
		names[int(t["id"])] = String(t.get("name", ""))
		if int(t["id"]) == sid:
			here = t
	for r: Dictionary in realms:
		if here.is_empty() or not bool(r.get("alive", false)) or int(r["id"]) != int(here.get("owner", 0)) or int(r.get("capital", 0)) == sid:
			continue
		if planted == "crowned":
			return r
		var gov := {"id": 0, "name": "", "acting": false}
		var best := [-99, 0, 0]
		var province := int(here.get("province", 0))
		for n: Dictionary in notables:
			if int(n.get("liege", 0)) != int(r["id"]) or not bool(n.get("alive", true)) or String(n.get("role", "")) in ["ruler", "heir", "child"]:      # theme-lint: ok (a key of the Chronicle's rows)
				continue
			if int(n.get("office", 0)) == province and province != 0:
				gov = {"id": int(n["id"]), "name": String(n.get("name", "")), "acting": false}
				break
			if int(n.get("office", 0)) != 0 or int(at.get(int(n.get("residence", 0)), -1)) != province:
				continue
			var standing := (doc()["stand_in"] as Array).find(String(n.get("role", "")))      # nobody is appointed: one of standing, a noble before a merchant, of the town itself first
			if standing < 0:
				continue
			var rank := [-standing, int(int(n["residence"]) == sid), -int(n["id"])]
			if rank > best:
				best = rank
				gov = {"id": int(n["id"]), "name": String(n.get("name", "")), "acting": true}
		return r.merged({"gov": gov, "cap": String(names.get(int(r.get("capital", 0)), ""))}, true)
	return {}


## Who sits in this court: {id, name}, the ruler, or the governor in the ruler's name.
static func sits(r: Dictionary) -> Dictionary:
	return r["gov"] if r.has("gov") else {"id": int(r.get("leader", 0)), "name": String(r.get("leader_name", ""))}


## The court's one name, "" for {}.
static func title_of(r: Dictionary) -> String:
	return "" if r.is_empty() else word("gov_title" if r.has("gov") else "title", {"realm": String(r["name"])})


## What a place is called on the map and in the journal for the court in it: "" where there is none.
static func title_at(lv: Node, sid: int) -> String:
	return title_of(realm_in(lv, sid))


## The realm whose ruler, or whose governor, has the court in the settlement today, {} for none.
static func realm_in(lv: Node, sid: int) -> Dictionary:
	var ch: Object = lv.get(&"session").get(&"chronicle")
	if ch == null or sid == 0:
		return {}
	var rows: Array = ch.call(&"get_settlements")
	var realms: Array = ch.call(&"get_realms")
	for t: Dictionary in rows:
		if int(t["id"]) == sid:
			var realm := realm_at(realms, sid, int(t.get("owner", 0)))
			if not realm.is_empty():
				return realm
	if String(_record(lv, sid).get("ruled_by", "")) != "governor" or not ch.has_method(&"get_notables"):
		return {}
	return governed(realms, rows, ch.call(&"get_notables", 0), sid)


## The building of the town that is the court: its seat's hall (`rec`: the planned place, {} at home), else the first of `at` that is kept.
static func house(rec: Dictionary, bizs: Array) -> String:
	for c: Dictionary in rec.get("compounds", []):
		var hall := String((c.get("serves", {}) as Dictionary).get("rule", ""))
		if hall != "" and bizs.any(func(b: Dictionary) -> bool: return String(b.get("building_id", "")) == hall):
			return hall
	for kind: String in doc()["at"]:
		for b: Dictionary in bizs:
			if String(b["kind"]) == kind:
				return String(b.get("building_id", ""))
	return ""


static func _settlement(tl: TownLife, lv: Node, biz: Dictionary) -> int:
	if String(biz["sid"]) == TownLife.VALLEY_SID:
		var vm: Variant = lv.get(&"valley_map")
		return int((vm as ValleyMap).hub_settlement_id()) if vm is ValleyMap else 0
	return int(tl.town_of(lv, String(biz["sid"])).get("settlement_id", 0))


## The realm whose court this business keeps, {} when it keeps none.
static func court_of(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var ch: Object = lv.get(&"session").get(&"chronicle")
	if ch == null or not (planted == "anywhere" or String(biz["kind"]) in (doc()["at"] as Array)):
		return {}
	var sid := _settlement(tl, lv, biz)
	if sid == 0:
		return {}
	var realm := realm_in(lv, sid)
	if realm.is_empty() or planted == "anywhere":
		return realm
	var bizs := tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == String(biz["sid"]))
	return realm if house(_record(lv, sid), bizs) == String(biz.get("building_id", "")) else {}


static func _record(lv: Node, sid: int) -> Dictionary:
	for x: Dictionary in _records(lv):
		if int(x.get("settlement_id", 0)) == sid and not x.has("of"):
			return x
	return {}


static func _records(lv: Node) -> Array:
	var d := SettlementServices.design_of(lv)
	return d.settlement_recs if d != null else []


# ------------------------------------------------------------------ the day at court (pure: a realm's row, the others, its tax)

static func facts(realm: Dictionary, realms: Array, policy: Dictionary) -> Dictionary:
	var name_of := {}
	for r: Dictionary in realms:
		if bool(r.get("alive", false)):
			name_of[int(r["id"])] = String(r["name"])
	var foes: Array = (realm.get("at_war_with", []) as Array).filter(func(i: Variant) -> bool: return name_of.has(int(i)))
	var pacts: Array = (realm.get("pacts", []) as Array).filter(func(i: Variant) -> bool: return name_of.has(int(i)))
	var out := {"realm": String(realm["name"]), "ruler": String(realm.get("leader_name", ""))}
	if realm.has("gov"):
		out.merge({"gov": String(realm["gov"]["name"]), "acting": bool(realm["gov"]["acting"]), "cap": String(realm["cap"])})
	if not foes.is_empty():
		out["enemy"] = name_of[int(foes[0])]
	if not pacts.is_empty():
		out["friend"] = name_of[int(pacts[0])]
	if policy.has("tax_rate"):
		out["rate"] = str(snappedf(float(policy["tax_rate"]) * 100.0, 0.1)).trim_suffix(".0")
	return out


## What is seen there today: the keys of `order` that are true, at most `most`.
static func said(realm: Dictionary, f: Dictionary, per_head: float) -> Array[String]:
	var holds := {
		"empty": String(f["ruler"]) == "" and not f.has("gov"), "ruler": String(f["ruler"]) != "" and not f.has("gov"),
		"gov_empty": String(f.get("gov", "x")) == "", "gov": String(f.get("gov", "")) != "" and String(f["ruler"]) != "", "gov_alone": String(f.get("gov", "")) != "" and String(f["ruler"]) == "",
		"war": f.has("enemy"), "claims": not (realm.get("claims", []) as Array).is_empty(),
		"crisis": float(realm.get("legitimacy", 1.0)) < 0.35, "tax": f.has("rate") and float(String(f["rate"])) >= 12.0, "poor": per_head < 0.4, "rich": per_head > 3.0,
		"pact": f.has("friend") and not f.has("gov"), "still": false}
	var out: Array[String] = []
	for k: String in doc()["order"]:
		if bool(holds.get(k, false)) and out.size() < int(doc()["most"]):
			out.append(k)
	if out.size() < 2:
		out.append("still")
	return out


# ------------------------------------------------------------------ the letter

static func _part(session: Object, slot: int) -> Dictionary:
	return TownLifeLog.of(session).part(slot, PART)


## Days the slot's letter from the realm still holds (0: none). Asked by RealmCollectors at the border.
static func safe(session: Object, slot: int, rid: int, day: int) -> int:
	if planted == "forged":
		return 1
	var parts: Dictionary = TownLifeLog.of(session).slot(slot)["parts"]
	return maxi(0, int(((parts.get(PART, {}) as Dictionary).get("safe", {}) as Dictionary).get(str(rid), 0)) - day)


static func price(toll: int) -> int:
	var l: Dictionary = doc()["safe"]
	return maxi(int(l["least"]), toll * int(l["tolls"]))


static func _day(lv: Node) -> int:
	@warning_ignore("integer_division")
	return int((lv.get(&"session").get(&"chronicle") as Object).call(&"get_tick")) / 1440


# ------------------------------------------------------------------ the keeper's card, and the court's own page

func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	if (tl as TownLife).banned(st):
		return []
	var r := court_of(tl as TownLife, lv, biz)
	if r.is_empty():
		return []
	var open := (tl as TownLife).is_open_now(lv, biz)
	return [{"id": PREFIX + "go", "text": word("gov_row" if r.has("gov") else "row", {"realm": String(r["name"])}), "enabled": open, "hint": word("row_hint") if open else word("shut")}]


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var r := court_of(t, lv, biz)
	if r.is_empty() or not t.is_open_now(lv, biz):
		t.present_main(lv, "")
		return {"ok": false, "text": ""}
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var law := ValleyLaw.of(s)
	match id.trim_prefix(PREFIX):
		"go":
			_page(t, lv, r, "")
			return {"ok": true, "text": ""}
		"fines":
			var paid := law.pay_posted(slot)
			_page(t, lv, r, String(paid["line"]))
			return {"ok": bool(paid["ok"]), "text": String(paid["line"])}
		"plea":
			_page(t, lv, r, plea(lv, r))
			return {"ok": true, "text": ""}
		"safe":
			var got := take_safe(lv, r)
			if bool(got["ok"]):
				_page(t, lv, r, String(got["text"]))
			return got
	return {"ok": false, "text": ""}


## What only the ruler can give, asked of the governor: refused in the governor's words, with the capital and the way there.
static func plea(lv: Node, r: Dictionary) -> String:
	var ch: Object = lv.get(&"session").get(&"chronicle")
	var f := facts(r, ch.call(&"get_realms"), {})
	var way: Dictionary = SeatWays.of(lv, _seat_sid(lv, r)).get("seat", {})
	var where := SeatWays.fill([word("gov_way")], way, 0) if not way.is_empty() else ""
	return word(("gov_plea_acting" if bool(f["acting"]) else "gov_plea") if String(f["gov"]) != "" else "gov_plea_empty", f) + " " + (where if where != "" else word("gov_far", f)) + " " + word("gov_plea_end" if String(f["ruler"]) != "" else "gov_plea_none", f)


## The settlement of the country a governor's realm row was read for.
static func _seat_sid(lv: Node, r: Dictionary) -> int:
	for x: Dictionary in _records(lv):
		if String(x.get("ruled_by", "")) == "governor" and not x.has("of") and int(realm_in(lv, int(x["settlement_id"])).get("id", -1)) == int(r["id"]):
			return int(x["settlement_id"])
	return 0


## He pays and has it: {ok, text}.
static func take_safe(lv: Node, r: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var o := offer(lv, r)
	if not bool(o["can"]):
		return {"ok": false, "text": String(o["hint"])}
	ValleyLaw.of(s).pay(slot, -int(o["price"]))
	var p := _part(s, slot)
	if not p.has("safe"):
		p["safe"] = {}
	(p["safe"] as Dictionary)[str(int(r["id"]))] = _day(lv) + int((doc()["safe"] as Dictionary)["days"])
	return {"ok": true, "text": word("safe_done")}


static func _safe_row(o: Dictionary) -> Dictionary:
	return {"id": PREFIX + "safe", "text": word("safe", {"price": int(o["price"])}), "enabled": bool(o["can"]), "hint": String(o["hint"])}


# ------------------------------------------------------------------ at home, in the realm's hall

## The realm whose capital home is, {} when it is none.
static func home_realm(lv: Node) -> Dictionary:
	var vm: Variant = lv.get(&"valley_map")
	var ch: Object = lv.get(&"session").get(&"chronicle")
	if not (vm is ValleyMap) or ch == null:
		return {}
	var sid := int((vm as ValleyMap).hub_settlement_id())
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == sid:
			return realm_at(ch.call(&"get_realms"), sid, int(t.get("owner", 0)))
	return {}


## The row the hall's card gets: the letter, where home is a capital and its realm asks a toll at the border; else none.
static func home_rows(lv: Node) -> Array:
	var r := home_realm(lv)
	if r.is_empty():
		return []
	var q := RealmCollectors.of(lv.get(&"session")).toll_quote(TownLife._slot(lv), int(r["id"]))
	return [_safe_row(offer(lv, r))] if bool(q["stands"]) and int(q["amount"]) > 0 else []


## What a letter costs him here now and why not: {price, can, hint}.
static func offer(lv: Node, r: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var rid := int(r["id"])
	var q := RealmCollectors.of(s).toll_quote(slot, rid)
	var cost := price(int(q["amount"]))
	var v := {"price": cost, "have": TownLife.money_of(s, slot), "realm": String(r["name"]), "days": int((doc()["safe"] as Dictionary)["days"])}
	var held := safe(s, slot, rid, _day(lv))
	var no := ""
	if held > 0:
		no = word("safe_held", {"left": VoiceWords.count(held, "day")})
	elif not bool(q["stands"]) or int(q["amount"]) <= 0:
		no = word("safe_no_toll", v)
	elif ValleyLaw.of(s).wanted_here(slot):
		no = word("safe_wanted")
	elif int(v["have"]) < cost:
		no = word("safe_short", v)
	return {"price": cost, "can": no == "", "hint": no if no != "" else word("safe_hint", v)}


func _page(t: TownLife, lv: Node, r: Dictionary, first: String) -> void:
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle")
	var slot := TownLife._slot(lv)
	var pol: Dictionary = ch.call(&"get_realm_policy", int(r["id"])) if ch.has_method(&"get_realm_policy") else {}
	var f := facts(r, ch.call(&"get_realms"), pol)
	var per_head := float(pol.get("treasury", r.get("treasury", 0.0))) / maxf(1.0, float(r.get("population", 1)))
	var lines: PackedStringArray = []
	if first != "":
		lines.append(first)
	else:
		for k: String in said(r, f, per_head):
			lines.append(word(k, f))
	var shown: Array = []
	if String(f.get("gov", "")) != "":
		shown.append({"k": word("fact_acting" if bool(f["acting"]) else "fact_gov"), "v": String(f["gov"])})
	if String(f["ruler"]) != "":
		shown.append({"k": word("fact_name" if f.has("gov") else "fact_ruler"), "v": String(f["ruler"])})
	if String(f.get("cap", "")) != "":
		shown.append({"k": word("fact_cap"), "v": String(f["cap"])})
	if f.has("rate"):
		shown.append({"k": word("fact_tax"), "v": word("fact_tax_v", f)})
	shown.append({"k": word("fact_peace"), "v": word("at_war", f) if f.has("enemy") else word("at_peace")})
	var due := ValleyLaw.of(s).posted_fines(slot)
	var v := {"price": due, "have": TownLife.money_of(s, slot)}
	var o := offer(lv, r)
	var rows: Array = [
		{"id": PREFIX + "fines", "text": word("fines", v), "enabled": due > 0 and int(v["have"]) >= due, "hint": word("fines_none") if due <= 0 else word("fines_hint") if int(v["have"]) >= due else word("fines_short", v)},
		_safe_row(o),
		{"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""}]
	if due <= 0:
		rows.pop_front()
	if f.has("gov"):
		rows.insert(rows.size() - 1, {"id": PREFIX + "plea", "text": word("gov_ask"), "enabled": true, "hint": word("gov_ask_hint")})
	t.show_page(lv, PART, {"title": title_of(r), "subtitle": "", "body": "\n".join(lines), "facts": shown, "choices": rows, "show_hints": true})


# ------------------------------------------------------------------ what is said of the governor, and what hangs in the hall

func about_more(tl: Object, lv: Node, sid: String) -> Array:
	var r := realm_in(lv, int((tl as TownLife).town_of(lv, sid).get("settlement_id", 0))) if sid != TownLife.VALLEY_SID else {}
	if not r.has("gov"):
		return []
	var f := facts(r, [], {})
	if String(f["gov"]) == "":
		return [word("gov_about_empty", f)]
	if bool(f["acting"]):
		return [word("gov_about_acting", f)]
	return [word("gov_about" if String(f["ruler"]) != "" and String(f["cap"]) != "" else "gov_about_alone", f)]


func tick(_tl: Object, lv: Node, dt: float) -> void:
	_t -= dt
	var a: Variant = lv.get(&"player_actor")
	if _t > 0.0 or bool(lv.get(&"_in_dungeon")) or not (a is Node3D) or not is_instance_valid(a) or not (a as Node3D).is_inside_tree():
		return
	_t = 1.0
	var p := Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z)
	for rec: Dictionary in _records(lv):
		if String(rec.get("ruled_by", "")) != "governor" or rec.has("of"):
			continue
		var sid := int(rec["settlement_id"])
		var near := p.distance_to(rec["pos"]) < float(rec.get("radius", 60.0)) + 20.0
		var r := realm_in(lv, sid) if near else {}
		var w: Variant = _walls.get(sid)
		if not r.has("gov"):
			if is_instance_valid(w):
				(w as Node).queue_free()
			_walls.erase(sid)
			continue
		if not is_instance_valid(w):
			w = GovernorWall.new()
			w.name = "GovernorWall_%d" % sid
			lv.add_child(w)
			_walls[sid] = w
		(w as GovernorWall).show_for(lv, r, _hall(rec))


## The hall's row among the record's buildings.
static func _hall(rec: Dictionary) -> Dictionary:
	for c: Dictionary in rec.get("compounds", []):
		var id := String((c.get("serves", {}) as Dictionary).get("rule", ""))
		for b: Dictionary in rec["buildings"]:
			if id != "" and String(b["id"]) == id:
				return b
	return {}
