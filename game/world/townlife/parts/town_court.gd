class_name TownCourt
extends RefCounted
## Cloud CT part "court" (docs/cloud/ct/SEATS.md): the hall where a realm's ruler sits, in whichever walked place is that realm's capital
## today (the Chronicle's word, read live: a seat that moves takes the court with it). People on the road send a stranger there with his
## plea (SeatWays); here is what he can have done:
##   the day     who rules, the tax, war and peace, in a few lines, each one the Chronicle's
##   the clerk   strikes out what is posted on his name, for its price (ValleyLaw.pay_posted)
##   the letter  safe conduct: the guards at that realm's border posts ask him no toll while it runs (RealmCollectors._waiver asks `letter`)
## The court is the seat's own hall where the country has one (rec["compounds"], SeatPlan), else the first house of `at` that is kept.
## At home the realm's own hall is it (ValleyFactionHall): its card has the letter too, while home is that realm's capital.
## Kept in TownLifeLog.part(slot, "court"): {letters: {realm id: the day it ends}}. No draws. MULTIPLAYER_READY.

const _ThemeData = preload("res://themes/theme_data.gd")
const SUB := "towns/court.json"
const PART := "court"
const PREFIX := "court:"

static var planted := ""                # tests only: "forged": every letter holds; "anywhere": every hall is a court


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
	var owner := 0
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == sid:
			owner = int(t.get("owner", 0))
	var realm := realm_at(ch.call(&"get_realms"), sid, owner)
	if realm.is_empty() or planted == "anywhere":
		return realm
	var bizs := tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == String(biz["sid"]))
	var rec: Dictionary = {}
	for x: Dictionary in _records(lv):
		if int(x.get("settlement_id", 0)) == sid and not x.has("of"):
			rec = x
	return realm if house(rec, bizs) == String(biz.get("building_id", "")) else {}


static func _records(lv: Node) -> Array:
	var rg: Variant = lv.get(&"region")
	var d: Variant = (rg as Object).get(&"design") if rg is Object and is_instance_valid(rg) else null
	return (d as RegionDesign).settlement_recs if d is RegionDesign else []


# ------------------------------------------------------------------ the day at court (pure: a realm's row, the others, its tax)

static func facts(realm: Dictionary, realms: Array, policy: Dictionary) -> Dictionary:
	var name_of := {}
	for r: Dictionary in realms:
		if bool(r.get("alive", false)):
			name_of[int(r["id"])] = String(r["name"])
	var foes: Array = (realm.get("at_war_with", []) as Array).filter(func(i: Variant) -> bool: return name_of.has(int(i)))
	var pacts: Array = (realm.get("pacts", []) as Array).filter(func(i: Variant) -> bool: return name_of.has(int(i)))
	var out := {"realm": String(realm["name"]), "ruler": String(realm.get("leader_name", ""))}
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
		"empty": String(f["ruler"]) == "", "ruler": String(f["ruler"]) != "", "war": f.has("enemy"), "claims": not (realm.get("claims", []) as Array).is_empty(),
		"crisis": float(realm.get("legitimacy", 1.0)) < 0.35, "tax": f.has("rate") and float(String(f["rate"])) >= 12.0, "poor": per_head < 0.4, "rich": per_head > 3.0,
		"pact": f.has("friend"), "still": false}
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
static func letter(session: Object, slot: int, rid: int, day: int) -> int:
	if planted == "forged":
		return 1
	var parts: Dictionary = TownLifeLog.of(session).slot(slot)["parts"]
	return maxi(0, int(((parts.get(PART, {}) as Dictionary).get("letters", {}) as Dictionary).get(str(rid), 0)) - day)


static func price(toll: int) -> int:
	var l: Dictionary = doc()["letter"]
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
	return [{"id": PREFIX + "go", "text": word("row", {"realm": String(r["name"])}), "enabled": open, "hint": word("row_hint") if open else word("shut")}]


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
		"letter":
			var got := take_letter(lv, r)
			if bool(got["ok"]):
				_page(t, lv, r, String(got["text"]))
			return got
	return {"ok": false, "text": ""}


## He pays and has it: {ok, text}.
static func take_letter(lv: Node, r: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var o := offer(lv, r)
	if not bool(o["can"]):
		return {"ok": false, "text": String(o["hint"])}
	ValleyLaw.of(s).pay(slot, -int(o["price"]))
	var p := _part(s, slot)
	if not p.has("letters"):
		p["letters"] = {}
	(p["letters"] as Dictionary)[str(int(r["id"]))] = _day(lv) + int((doc()["letter"] as Dictionary)["days"])
	return {"ok": true, "text": word("letter_done")}


static func _letter_row(o: Dictionary) -> Dictionary:
	return {"id": PREFIX + "letter", "text": word("letter", {"price": int(o["price"])}), "enabled": bool(o["can"]), "hint": String(o["hint"])}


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
	return [_letter_row(offer(lv, r))] if bool(q["stands"]) and int(q["amount"]) > 0 else []


## What a letter costs him here now and why not: {price, can, hint}.
static func offer(lv: Node, r: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var rid := int(r["id"])
	var q := RealmCollectors.of(s).toll_quote(slot, rid)
	var cost := price(int(q["amount"]))
	var v := {"price": cost, "have": TownLife.money_of(s, slot), "realm": String(r["name"]), "days": int((doc()["letter"] as Dictionary)["days"])}
	var held := letter(s, slot, rid, _day(lv))
	var no := ""
	if held > 0:
		no = word("letter_held", {"left": VoiceWords.count(held, "day")})
	elif not bool(q["stands"]) or int(q["amount"]) <= 0:
		no = word("letter_no_toll", v)
	elif ValleyLaw.of(s).wanted_here(slot):
		no = word("letter_wanted")
	elif int(v["have"]) < cost:
		no = word("letter_short", v)
	return {"price": cost, "can": no == "", "hint": no if no != "" else word("letter_hint", v)}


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
	if String(f["ruler"]) != "":
		shown.append({"k": word("fact_ruler"), "v": String(f["ruler"])})
	if f.has("rate"):
		shown.append({"k": word("fact_tax"), "v": word("fact_tax_v", f)})
	shown.append({"k": word("fact_peace"), "v": word("at_war", f) if f.has("enemy") else word("at_peace")})
	var due := ValleyLaw.of(s).posted_fines(slot)
	var v := {"price": due, "have": TownLife.money_of(s, slot)}
	var o := offer(lv, r)
	var rows: Array = [
		{"id": PREFIX + "fines", "text": word("fines", v), "enabled": due > 0 and int(v["have"]) >= due, "hint": word("fines_none") if due <= 0 else word("fines_hint") if int(v["have"]) >= due else word("fines_short", v)},
		_letter_row(o),
		{"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""}]
	if due <= 0:
		rows.pop_front()
	t.show_page(lv, PART, {"title": word("title", f), "subtitle": "", "body": "\n".join(lines), "facts": shown, "choices": rows, "show_hints": true})
