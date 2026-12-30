class_name BorderDesk
extends RefCounted
## The guard at the border post (cloud CT, docs/cloud/ct/REALM.md). The post is the war's own place (WarPlaces, cloud U) and its card
## ValleyPlaces'; what coming in costs is RealmCollectors' (the toll by the law, the treasury, the wars and the true tax of the realm
## whose land begins there; the one purse). Here is only who may pass today and what the guard sees.
##
##   the card    pay, or talk one's way through (charm, one draw a day), or neither; in a war between the two realms nobody comes through
##               from the other side but by talking; where no law asks a toll a name is enough
##   the hail    once, SEES_M before the bar, when there is something to settle
##   the eyes    who crosses within the guard's sight without having settled is written down: the sum owed, a deed in the realm's ledger.
##               Round by the fields, or low in the grass (ValleyStealth), he sees nobody.

const PRE := "border:"
const POI := "border_post"
const SEES_M := 26.0
const HAIL_M := 16.0
const ODDS := {"base": 0.3, "skill": 0.03}
const ODDS_WAR := {"base": 0.1, "skill": 0.025}
const SKILL := "charm"
const PRACTICE_XP := 12.0

static var last: Dictionary = {}       # what the guard last did (tests)
static var planted := ""               # tests only: "blind": he sees nobody; "free": nothing is ever due


# ------------------------------------------------------------------ where, and on which side

static func posts(lv: Node) -> Array:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	return vp.plan_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == POI and String(r.get("source", "")) == WarPlaces.SOURCE) if vp != null else []


static func near_post(lv: Node, p: Vector2, within: float) -> Dictionary:
	var out := {}
	var best := within
	for r: Dictionary in posts(lv):
		var d := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z).distance_to(p)
		if d < best:
			best = d
			out = r
	return out


## The two realms of a post for one who is in `here`: {from, to}: the land he would walk into is the one he is not in.
static func sides(row: Dictionary, here: int) -> Dictionary:
	var a := int(row["site"]["realm"])
	var b := int(row["site"]["other"])
	return {"from": b, "to": a} if here == b else {"from": a, "to": b}


## What stands between him and the other side: {to, from, post, war, due, quote, settled, waived}.
static func matter(lv: Node, row: Dictionary, here: int) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var rc := RealmCollectors.of(s)
	var sd := sides(row, here)
	var q := rc.toll_quote(slot, int(sd["to"]))
	var f := RealmHere.of(lv).now(lv)
	var war := RealmHere.at_war(f["realms"], int(sd["from"]), int(sd["to"]))
	return {"to": int(sd["to"]), "from": int(sd["from"]), "post": String(row["id"]), "war": war and not bool(q["waived"]), "quote": q, "waived": bool(q["waived"]),
		"due": 0 if planted == "free" else rc.border_due(slot, int(sd["to"]), q), "settled": rc.border_passed(slot, String(row["id"])),
		"to_name": String((f["realms"].get(int(sd["to"]), {}) as Dictionary).get("name", "")), "from_name": String((f["realms"].get(int(sd["from"]), {}) as Dictionary).get("name", ""))}


static func open_matter(m: Dictionary) -> bool:
	return not bool(m["settled"]) and (bool(m["war"]) or int(m["due"]) > 0)


# ------------------------------------------------------------------ words

static func word(key: String, vars: Dictionary = {}) -> String:
	return RealmLaws.fill(String((RealmHere.words()["guard"] as Dictionary).get(key, "")), vars)


static func vars_of(lv: Node, m: Dictionary) -> Dictionary:
	var q: Dictionary = m["quote"]
	var slot := int(lv.get(&"local_slot"))
	var rate := snappedf(float(q["tax_rate"]) * 100.0, 0.1)
	var v := {"amount": int(m["due"]), "today": int(q["amount"]), "owed": int(m["due"]) - int(q["amount"]), "realm": String(m["to_name"]), "from": String(m["from_name"]),
		"law": String(q["law"]), "base": int(q["base"]), "waive": String(q["waive"]), "have": maxi(0, RealmCollectors.of(lv.get(&"session"))._purse(slot)),
		"ruler": String((RealmHere.of(lv).now(lv)["realms"].get(int(m["to"]), {}) as Dictionary).get("leader_name", "")), "rate": str(rate).trim_suffix(".0")}
	v["tax"] = word("why_tax_more" if int(q["tax_bp"]) > 0 else "why_tax_less", v) if absi(int(q["tax_bp"])) >= 1000 else ""
	v["treasury"] = word("why_treasury") if int(q["pressure_bp"]) >= 1000 else ""
	v["war"] = word("why_war") if int(q["war_bp"]) > 0 else ""
	return v


static func odds(lv: Node, m: Dictionary) -> float:
	var b := SkillBook.of(lv.get(&"session"))
	return WildEncounterDirector.odds_of(ODDS_WAR if bool(m["war"]) else ODDS, {"skill": b.level(int(lv.get(&"local_slot")), SKILL) if b != null else 0}, 0)


# ------------------------------------------------------------------ the card (ValleyPlaces builds it, this adds to it)

static func on_card(lv: Node, row: Dictionary, card: Dictionary) -> void:
	if String(row.get("poi", "")) != POI or String(row.get("source", "")) != WarPlaces.SOURCE or RealmHere.of(lv) == null or not RealmHere.of(lv).started:
		return
	var m := matter(lv, row, RealmHere.of(lv).here)
	var v := vars_of(lv, m)
	var choices: Array = card["choices"]
	var leave: Dictionary = choices[-1]
	var said := ""
	if bool(m["settled"]):
		said = word("passed")
	elif bool(m["war"]):
		said = word("shut", v)
	elif bool(m["waived"]):
		said = word("waived", v)
	elif int(m["due"]) > 0:
		said = word("due_owed" if int(v["owed"]) > 0 else "due", v) + " " + word("why", v)
	else:
		said = word("free", v)
	card["body"] = String(card["body"]) + "\n" + said
	if not open_matter(m):
		leave["text"] = word("leave_free")
		return
	var rows: Array = []
	if not bool(m["war"]):
		var can := int(v["have"]) >= int(m["due"])
		rows.append({"id": PRE + "pay", "text": word("pay", v), "hint": word("pay_hint" if can else "pay_short", v), "enabled": can})
	var heard := RealmCollectors.of(lv.get(&"session")).border_asked(int(lv.get(&"local_slot")), String(m["post"]))
	var p := odds(lv, m)
	var o: Array = (RealmHere.words()["guard"] as Dictionary)["odds"]
	rows.append({"id": PRE + "talk", "text": word("talk"), "enabled": not heard,
		"hint": word("talk_done") if heard else word("talk_war_hint" if bool(m["war"]) else "talk_hint", {"odds": String(o[0 if p < 0.3 else (1 if p < 0.6 else 2)])})})
	leave["text"] = word("leave_due")
	leave["hint"] = word("leave_due_hint")
	card["choices"] = rows + choices


static func choose(lv: Node, row: Dictionary, id: String) -> Dictionary:
	var m := matter(lv, row, RealmHere.of(lv).here)
	if not open_matter(m):
		return {"ok": false, "text": word("passed")}
	var s: Object = lv.get(&"session")
	var rc := RealmCollectors.of(s)
	var slot := int(lv.get(&"local_slot"))
	var v := vars_of(lv, m)
	match id.trim_prefix(PRE):
		"pay":
			if bool(m["war"]) or not rc.border_pass(slot, String(m["post"]), int(m["to"]), int(m["due"])):
				return {"ok": false, "text": word("pay_short", v)}
			last = {"did": "paid", "amount": int(m["due"]), "to": int(m["to"])}
			return {"ok": true, "text": word("paid", v), "cost_cp": int(m["due"])}
		"talk":
			if rc.border_asked(slot, String(m["post"])):
				return {"ok": false, "text": word("talk_done")}
			rc.border_heard(slot, String(m["post"]))
			var b := SkillBook.of(s)
			var p := odds(lv, m)
			@warning_ignore("integer_division")
			var day := int((s.get(&"chronicle") as Object).call(&"get_tick")) / 1440
			var won := WildEncounterDirector.roll_odds(p, int(s.get(&"world_seed")), slot, RealmRng.hash_string("%s:%d" % [m["post"], day]) & 0x7FFFFFFF)
			if b != null:
				b.practise(slot, SKILL, PRACTICE_XP, "border_talk")
			if won:
				rc.border_pass(slot, String(m["post"]), int(m["to"]), 0)
			last = {"did": "talked", "won": won, "odds": p, "to": int(m["to"])}
			return {"ok": won, "text": word("talk_won" if won else "talk_lost")}
	return {"ok": false, "text": ""}


# ------------------------------------------------------------------ the guard's eyes

static var _hailed := {}               # post id + day -> true


static func watch(lv: Node, h: RealmHere, p: Vector2) -> void:
	var row := near_post(lv, p, HAIL_M * ValleyStealth.share(lv))
	if row.is_empty():
		return
	var s: Object = lv.get(&"session")
	var key := "%d|%s|%d|%d" % [s.get_instance_id(), row["id"], int((s.get(&"chronicle") as Object).call(&"get_tick")) / 1440, h.here]
	if _hailed.has(key):
		return
	var m := matter(lv, row, h.here)
	if not open_matter(m):
		return
	if _hailed.size() > 32:
		_hailed.clear()
	_hailed[key] = true
	last = {"did": "hailed", "to": int(m["to"]), "war": bool(m["war"])}
	_say(lv, word("hold_war" if bool(m["war"]) else "hold", vars_of(lv, m)))


## He has walked out of `was` into `here` at `p`: within the guard's sight and nothing settled, it is written down.
static func crossed(lv: Node, _h: RealmHere, p: Vector2, was: int, here: int) -> void:
	var row := near_post(lv, p, SEES_M * ValleyStealth.share(lv))
	if row.is_empty() or planted == "blind":
		last = {"did": "unseen", "to": here}
		return
	if not (int(row["site"]["realm"]) in [was, here] and int(row["site"]["other"]) in [was, here]):
		return
	var m := matter(lv, row, was)
	if not open_matter(m):
		return
	var rc := RealmCollectors.of(lv.get(&"session"))
	var v := vars_of(lv, m)
	var r := rc.border_broke(int(lv.get(&"local_slot")), String(m["post"]), int(m["to"]), 0 if bool(m["war"]) else int(m["due"]))
	last = {"did": "broke", "to": int(m["to"]), "war": bool(m["war"]), "amount": int(m["due"]), "deed": r["deed_kind"]}
	_say(lv, word("walked_war" if bool(m["war"]) else "walked", v))


## The guard speaks to him: his own business, so it is not paced.
static func _say(lv: Node, text: String) -> void:
	var hud: Variant = lv.get(&"hud")
	if hud is ValleyHUD and is_instance_valid(hud):
		(hud as ValleyHUD).show_toast(text, 6.0)
