class_name PlaceAskerTalk
extends RefCounted
## Cloud MQ: whoever wants a dungeon place ended (PlaceAskers), in the walked valley. The ValleyLife provider "place_askers" brings the matters
## up to the day and knows the villages that are laid out; the rest is the talk of the one who asks, at home (ValleyErrandTalk, also in the
## Flagon) and in a village (SettlementTalk), and where the journal's step is (QuestWhere). For lv.local_slot; no state of its own.

const NAME := "place_askers"
const PREFIX := ValleyErrandTalk.PREFIX + "place:"      # (the Flagon and ValleyTalk hand every row of ValleyErrandTalk's over to it)
const POLL_S := 1.5

var _poll_t := 0.0


static func _book(s: Object) -> PlaceAskers:
	return PlaceAskers.of(s) if s is ValleySession else null


# ------------------------------------------------------------------ the days

func on_valley_tick(lv: Node, dt: float) -> void:
	_poll_t -= dt
	if _poll_t > 0.0:
		return
	_poll_t = POLL_S
	var s := lv.get(&"session") as ValleySession
	if s == null or s.chronicle == null or SettlementTalk.crowd_of(lv) == null or not _country(lv, s):
		return
	var b := _book(s)
	var ref: WeakRef = weakref(lv)
	b.villages = func(sid: int) -> Dictionary: return _village(ref.get_ref(), sid)
	b.way = func(site: String) -> String: return _way(ref.get_ref(), site)
	b.tend(int(lv.get(&"local_slot")))


## The places of the country that is walked, laid out: planned once, on a worker while the ground was laid (SitePlansAhead). Nobody waits for it here.
static func _country(lv: Node, s: ValleySession) -> bool:
	if String(s.site_dungeon_roster.get("source", "")) == "region_plan":
		return true
	var d := _design(lv)
	if d == null or d.plan.is_empty() or (SitePlansAhead._task >= 0 and not WorkerThreadPool.is_task_completed(SitePlansAhead._task)):
		return false
	return not s.ensure_site_dungeon_roster(d.plan).is_empty()


static func _design(lv: Node) -> RegionDesign:
	var region: Variant = (lv.get(&"world") as Object).get(&"region") if lv.get(&"world") != null else null
	return (region as Object).get(&"design") as RegionDesign if region is Object else null


static func _village(lv: Node, sid: int) -> Dictionary:
	var sc := SettlementTalk.crowd_of(lv) if lv != null else null
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if sid != 0 and int(t.rec.get("settlement_id", 0)) == sid:
			return {"rec": t.rec, "cast": t.cast}
	return {}


static func _way(lv: Node, site: String) -> String:
	var at := mouth(lv, site) if lv != null else Vector3.INF
	return ValleyHamlets._dir(lv, ValleyHamlets.HOME, Vector2(at.x, at.z)) if at.is_finite() else ""


## The way down into `site`, as the country was laid out; Vector3.INF where it has none.
static func mouth(lv: Node, site: String) -> Vector3:
	var d := _design(lv)
	for r: Dictionary in (d.plan.get("sites", []) if d != null else []):
		if String(r.get("id", "")) == site and r.get("pos") is Vector2:
			return ValleyHamlets._ground(lv, r["pos"])
	return Vector3.INF


# ------------------------------------------------------------------ the talk

static func _kept(menu: Array) -> Array:
	return menu.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX))


## The menu with the rows of a place first. `asked`: the one just explained, to be taken or not.
static func rows(s: Object, slot: int, key: String, menu: Array, asked := "") -> Array:
	return _book(s).rows(slot, key, asked).map(func(r: Dictionary) -> Dictionary: return {"id": PREFIX + String(r["id"]), "label": r["label"]}) + _kept(menu)


## The talk `resp` of `key` with what they have to say of it. `kind`: how a line of it is marked where they live.
static func decorate(s: Object, slot: int, key: String, resp: Dictionary, opening: bool, kind := "errand", lv: Node = null) -> Dictionary:
	var b := _book(s)
	if b == null or key == "" or bool(resp.get("closed", false)):
		return resp
	if opening:
		var lines: Array = resp.get("lines", [])
		var got := b.opens(slot, key, lines.any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == kind))      # one thing at a time
		if not got.is_empty():
			lines.append({"who": int(resp.get("npc", 0)), "text": got["text"], "kind": kind})
			resp["lines"] = lines
			ValleyFirstHour.tell(lv, String(got["title"]), "story")
	var menu: Array = resp.get("menu", [])
	var narrow: bool = kind == "deed" and not menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == "topic:smalltalk")      # (as ValleyHamlets.decorate)
	if not narrow and not menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(PREFIX)):
		resp["menu"] = rows(s, slot, key, menu)
	return resp


## One of the rows chosen: {text, asked, paid, title}, and the screen says the sum where one changed hands. {} when it is not open any more.
static func said(s: Object, slot: int, key: String, choice: String, lv: Node = null) -> Dictionary:
	var b := _book(s)
	var got := b.answer(slot, key, choice.trim_prefix(PREFIX)) if b != null else {}
	ValleyFirstHour.tell(lv, String(got.get("title", "")), "story")
	return got


## The same as the next page of a talk in a village (SettlementTalk): the answer, the rows of it, and the way back.
static func answer(s: Object, slot: int, key: String, choice: String, resp: Dictionary, lv: Node) -> Dictionary:
	var got := said(s, slot, key, choice, lv)
	if got.is_empty():
		return {}
	var out := resp.duplicate(true)
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": got["text"], "kind": "deed"}]
	out["menu"] = rows(s, slot, key, [{"id": "topic:menu", "label": HamletBook.word("back")}] + (resp.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "farewell"), String(got["asked"]))
	return out


# ------------------------------------------------------------------ where the step is

## QuestWhere: the one who asked, or the way down; {} for no matter of this kind.
static func quest_at(lv: Node, slot: int, qid: String) -> Dictionary:
	var b := _book(lv.get(&"session"))
	var m := b.by_quest(slot, qid) if b != null else {}
	if m.is_empty():
		return {}
	if String(m["state"]) == "taken":
		var to := mouth(lv, String(m["site"]))
		return {"at": {"pos": to}} if to.is_finite() else {"at": {}, "why": "away"}
	if (m["hours"] as Array).is_empty():
		return {"person": String(m["key"])}                # of the home town: QuestWhere knows where its people are
	var t: Dictionary = _village(lv, String(m["sid"]).to_int())
	if t.is_empty():
		return {"at": {}, "why": "away"}
	var a := ValleyHamlets.agent(lv, String(m["key"]))
	var there := a != null and a.phase != SettlementCrowd.PH_INDOORS
	return {"at": {"pos": ValleyHamlets.person_pos(lv, {"id": t["rec"]["id"], "other": t["rec"]["id"], "people": {"who": {"key": m["key"], "far": 0, "hours": m["hours"]}}}, "who"),
		"person": there, "tall": 1.7 if there else 0.0}}
