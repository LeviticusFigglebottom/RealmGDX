class_name ValleyOwnTasks
extends RefCounted
## Lane N (docs/cloud/n/reach/own_tasks.md): what his own house, land and family ask of him, written as the one record every task has
## (PlayerQuestLog.set_task, cloud MQ): what, why, for whom, how large, by when, and what came of it. INTERFACE draws it, here is no card.
##
##   wants(fam, slot)   what there is to do now: rows {id, kind, v (the words' names), due, due_hour, sid, pos, sat}; only reads
##   sync(fam, slot)    opens an entry for each in the journal, keeps its words true, and closes it with what came of it
##   place(lv, slot, e) where the step of such an entry is (QuestWhere)
##
## It counts nothing itself: a danger to what he owns is ValleyHoldings' (what it says he may know), the family ValleyHousehold's. So an entry says what
## the page says. Nothing is announced: each of these is told where it happens, by a person or one notice, and this writes no second one.
## Words: data/ai/valley_own_tasks.json. Saved with the journal (an entry's "own"); an older save gets its entries at the first look.

const PREFIX := "own:"
const KIND := "own"
const HOLDINGS := {"house": "house", "estate": "estate", "wood": "wood", "hands": "wage"}

## Planted faults for the tests: "mute" (an entry is never closed), "twice" (each is announced here too).
static var planted := ""
static var _doc: Dictionary = {}      # op_lint: static ok, the page's thread


static func _words(kind: String) -> Dictionary:
	if _doc.is_empty():
		_doc = DataRoot.load_json("ai/valley_own_tasks.json")
	return _doc[kind]


static func word(kind: String, key: String, v: Dictionary) -> String:
	return VoiceWords.fill(String(_words(kind).get(key, "")), v)


# ------------------------------------------------------------------ what there is to do

static func wants(fam: ValleyFamily, slot: int) -> Array:
	var out: Array = []
	_family(fam, slot, out)
	for r: Dictionary in ValleyHoldings.holdings(fam._session(), slot):
		if String(r["urgent"]) == "" or not HOLDINGS.has(String(r["kind"])):
			continue
		var kind: String = HOLDINGS[String(r["kind"])]
		if kind == "wood" and not (r["hands"] as Array).is_empty():
			kind = "wage"
		var days := int(r["lost_in_days"])
		if kind == "house" and days == 0 and bool(r.get("shut", false)):
			kind = "house_shut"
			days = -1
		if kind == "wood" and days < 0:
			continue                                  # (the new lord's seal: no day, no loss; the wood's own card asks for it)
		var v := {"name": String(r["name"]), "sum": int(r["owed"]), "why": String(r["urgent"])}
		if kind == "wage":
			v["who"] = String(r.get("late_hand", ""))
			v["sum"] = int(r.get("late_owed", r["owed"]))
			days = int(r.get("late_days", days))
		out.append({"id": "%s:%s" % [kind, String(r["id"]) if kind != "wage" else String(v["who"])], "kind": kind, "v": v, "row": String(r["id"]),
			"due": fam.day() + days if days >= 0 else -1, "due_hour": -1, "sid": String(r["sid"]), "pos": r["cure_pos"]})
	return out


static func _family(fam: ValleyFamily, slot: int, out: Array) -> void:
	var book := ValleyHousehold.household(fam._session(), slot)
	if book.is_empty():
		return
	var b := fam.betrothed(slot)
	var wed: Dictionary = book["wedding"]
	if not b.is_empty() and not wed.is_empty():
		out.append({"id": "wedding:%d" % int(b["npc_id"]), "kind": "wedding", "v": {"who": HouseholdDay.first(String(b["name"])), "full": String(b["name"]), "place": String(wed["place"])}, "due": int(wed["tick"]) / 1440,
			"due_hour": int(HouseholdDay.num("wedding", "until")), "sid": _sid(int(b.get("town", 0))), "pos": wed["pos"]})
	for p: Dictionary in book["people"]:
		var ill: Dictionary = p["ill"]
		var grave: Dictionary = p["burial"]
		if not ill.is_empty():
			out.append({"id": "ill:%s:%d" % [p["key"], int(ill["since_tick"]) / 1440], "kind": "ill", "v": {"who": HouseholdDay.first(String(p["name"])), "full": String(p["name"])}, "sat": bool(ill["sat_today"]), "due": -1, "due_hour": -1,
				"sid": _sid(int((fam.state(slot).get("spouse", {}) as Dictionary).get("town", 0))), "pos": (p["habit"] as Dictionary).get("pos")})
		if not grave.is_empty() and not _stood(fam, slot, p) and fam.day() <= int(grave["tick"]) / 1440 and not _buried(fam, grave):
			out.append({"id": "burial:%s:%d" % [p["key"], int(grave["tick"]) / 1440], "kind": "burial", "v": {"who": HouseholdDay.first(String(p["name"])), "full": String(p["name"]), "place": String(grave["place"])}, "due": int(grave["tick"]) / 1440,
				"due_hour": (int(grave["tick"]) % 1440) / 60, "sid": _sid(int(fam_late(fam, slot).get("sid", 0))), "pos": grave["pos"]})
	for c: Dictionary in fam.state(slot).get("children", []):
		if c.has("passed"):
			var key := ValleyHousehold.child_key(slot, c)
			var at: Variant = null
			for q: Dictionary in book["people"]:
				if String(q["key"]) == key:
					at = (q["habit"] as Dictionary).get("pos")
			out.append({"id": "share:%s" % c["heir_id"], "kind": "share", "v": {"who": String(c["given_name"]), "sum": int((c["passed"] as Dictionary)["cp"])}, "due": -1, "due_hour": -1, "sid": TownLife.VALLEY_SID, "pos": at})


static func fam_late(fam: ValleyFamily, slot: int) -> Dictionary:
	return ValleyHousehold.of(fam.host).late(slot)


static func _sid(id: int) -> String:
	return TownLife.VALLEY_SID if id == 0 else "s%d" % id


## Whether he stood at the burial of `p`: in a village with them (ValleyHousehold.stand_vigil), in Belorgard at the graveside (ValleyLivesLife.attend).
static func _stood(fam: ValleyFamily, slot: int, p: Dictionary) -> bool:
	var l := fam_late(fam, slot)
	if String(l.get("key", "")) != String(p["key"]):
		return false
	if int(l["sid"]) != 0:
		return bool(l.get("stood", false))
	for f: Dictionary in (fam._store().get(&"lives") as Dictionary).get("funerals", []):
		if String(f.get("key", "")) == String(l["key"]) and slot in (f["came"] as Array):
			return true
	return false


static func _buried(fam: ValleyFamily, grave: Dictionary) -> bool:
	return fam.day() == int(grave["tick"]) / 1440 and ValleyHousehold.of(fam.host).hour() >= int(HouseholdDay.sec("death")["burial"][1]) + 2


# ------------------------------------------------------------------ the journal

static func sync(fam: ValleyFamily, slot: int) -> void:
	var s := fam._session()
	var ql: PlayerQuestLog = s.quest_log
	if ql == null or s.chronicle == null:
		return
	var rows := wants(fam, slot)
	var open := {}                                         # its id -> the entry's
	for e: Dictionary in ql.get_entries(slot, "active"):
		if String(e["quest_id"]).begins_with(PREFIX):
			open[String((ql.accepted_entry(slot, String(e["quest_id"])).get("own", {}) as Dictionary).get("id", ""))] = String(e["quest_id"])
	var tick := int(s.chronicle.call(&"get_tick"))
	for r: Dictionary in rows:
		var t := _task(r)
		var id := String(r["id"])
		if not open.has(id):
			var qid := "%s%s@%d" % [PREFIX, id, fam.day()]
			if not ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": KIND, "player_linked": true, "giver_name": String((r["v"] as Dictionary).get("full", (r["v"] as Dictionary).get("who", ""))),
					"settlement_name": "", "surfaces": {"title": word(String(r["kind"]), "title", r["v"]), "objective": String(t["aim"]), "journal_full": String(t["why"])}, "clock": {"clock_kind": "none"}}, tick):
				continue                                   # it was settled today already
			if planted == "twice":
				fam._toast(String(t["aim"]))
			ql.accepted_entry(slot, qid)["own"] = {"id": id}
			open[id] = qid
		var live := ql.accepted_entry(slot, String(open[id]))
		(live["own"] as Dictionary).merge({"kind": String(r["kind"]), "v": r["v"], "row": String(r.get("row", "")), "sid": String(r["sid"]),
			"pos": [(r["pos"] as Vector3).x, (r["pos"] as Vector3).y, (r["pos"] as Vector3).z] if r["pos"] is Vector3 else []}, true)
		ql.set_objective(slot, String(open[id]), String(t["aim"]))
		ql.set_task(slot, String(open[id]), t)
		open.erase(id)
	if planted == "mute":
		return
	for gone: String in open:
		var e2 := ql.accepted_entry(slot, String(open[gone]))
		var own: Dictionary = e2.get("own", {})
		if own.is_empty():
			continue
		var good := _came_good(fam, slot, own)
		var line := word(String(own["kind"]), "done" if good else "lost", own["v"])
		if good:
			ql.complete_quest(slot, String(open[gone]), tick, line, [], true, slot)
		else:
			ql.fail_quest(slot, String(open[gone]), tick, line)


static func _task(r: Dictionary) -> Dictionary:
	var k := String(r["kind"])
	var v: Dictionary = r["v"]
	return {"aim": word(k, "aim_sat" if bool(r.get("sat", false)) else "aim", v), "who": String(v.get("full", v.get("who", ""))), "why": String(v["why"]) if v.has("why") else word(k, "why", v),
		"scale": PlayerQuestLog.SCALE_ERRAND, "due": int(r["due"]), "due_hour": int(r["due_hour"]), "due_what": word(k, "due_what", v) if int(r["due"]) >= 0 else "",
		"if_late": word(k, "if_late", v), "gain": word(k, "gain", v), "loss": word(k, "loss", v), "fresh": false}


## Whether what an entry asked for was done, now that nothing asks for it any more; read from the thing itself.
static func _came_good(fam: ValleyFamily, slot: int, own: Dictionary) -> bool:
	var key := String(own["id"])
	match String(own["kind"]):
		"wedding":
			return str(int((fam.state(slot).get("spouse", {}) as Dictionary).get("npc_id", 0))) == key.get_slice(":", 1)
		"ill":
			return String((fam.state(slot).get("spouse", {}) as Dictionary).get("key", "")) == key.trim_prefix("ill:").get_slice(":", 0)
		"burial":
			return _stood(fam, slot, {"key": key.trim_prefix("burial:").get_slice(":", 0)})
		"share":
			return (fam.state(slot).get("children", []) as Array).any(func(c: Dictionary) -> bool: return "share:%s" % c["heir_id"] == key)
	for r: Dictionary in ValleyHoldings.holdings(fam._session(), slot):
		if String(r["id"]) == String(own["row"]):
			if String(own["kind"]) == "wage":
				return (r["hands"] as Array).any(func(h: Dictionary) -> bool: return String(h["name"]) == String((own["v"] as Dictionary)["who"]))
			return String(own["kind"]) == "house_shut" or not bool(r.get("shut", false))
	return false


# ------------------------------------------------------------------ where

## QuestWhere's answer for an entry of ours: {"at": {pos}}, or {"at": {}, "why": "away"} where no place can be named.
static func place(lv: Node, slot: int, e: Dictionary) -> Dictionary:
	var ql: PlayerQuestLog = (lv.get(&"session") as ValleySession).quest_log
	var own: Dictionary = ql.accepted_entry(slot, String(e["quest_id"])).get("own", {})
	var p: Array = own.get("pos", [])
	if p.size() != 3 or (String(own["sid"]) == TownLife.VALLEY_SID and AwayTown.is_away(lv)):
		return {"at": {}, "why": "away"}
	var w := lv.get(&"world") as ValleyWorld
	return {"at": {"pos": Vector3(float(p[0]), w.ground_y_at(float(p[0]), float(p[2])), float(p[2]))}}
