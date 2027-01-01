class_name WordGiven
extends RefCounted
## Cloud W (the lead's rule for every quest, 31 December): what he has promised or ordered in trade stands where every goal stands.
## The ValleyLife provider "word_given". It owns nothing: the counting house keeps its loans (M8EconomySiege), the smith his orders
## (CommissionSim by StationCraft), the road its escorts (ValleyCaravanParties); once a second they are read and the journal is
## brought up to them, so every way in and out counts (the card, the collector, a load).
##   loan    in the journal from the day he borrows: how much, where, by which day, and what comes after it; paid or broken there
##   order   what is made for him, by whom, when it is ready and what is still to pay
##   wish    the thing he has set his heart on (TownSavedFor): what it costs, where it hangs, how much is wanting
##   escort  a minute and a half beside a cart: the goal line and the mark while it lasts, no journal entry
## Per player slot; nothing saved here (the journal saves its entries). Words: data/surfacing/word_given.json.

const NAME := "word_given"
const QUEST := "word_"
const DOC := "surfacing/word_given.json"
const POLL_S := 1.0
const TPD := 1440
const _Fmt := preload("res://core/chronicle_format.gd")

static var planted_silent := false      # tests: as it was, a debt nobody reminded him of

static var _doc: Dictionary = {}
var _t := 0.0


static func word(kind: String, key: String, a: Dictionary = {}) -> String:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DOC)
		_doc = d if d is Dictionary else {}
	return String((_doc[kind] as Dictionary)[key]).format(a)


func on_loaded(_lv: Node) -> void:
	_t = 0.0


func on_valley_tick(lv: Node, dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = POLL_S
		sync(lv)


static func sync(lv: Node) -> void:
	var s := lv.get(&"session") as ValleySession
	if s == null or s.chronicle == null or s.quest_log == null or planted_silent:
		return
	var slot := int(lv.get(&"local_slot"))
	var now := int(s.chronicle.call(&"get_tick"))
	_loans(s, slot, now)
	_orders(s, slot, now)
	_wish(lv, s, slot, now)


static func _enter(s: ValleySession, slot: int, qid: String, kind: String, sid: int, a: Dictionary, left: int, now: int, aim := "aim") -> void:
	var objective := word(kind, aim, a)
	if s.quest_log.accepted_entry(slot, qid).is_empty():
		s.quest_log.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "errand", "settlement_id": sid,
			"settlement_name": s.settlement_name(sid), "player_linked": true, "clock": {"days_remaining": left},
			"surfaces": {"title": word(kind, "title", a), "objective": objective, "journal_full": word(kind, "why", a)}}, now)
	var e := s.quest_log.accepted_entry(slot, qid)
	if String(e.get("status", "")) == "active":
		e["days_remaining"] = left
		if String(e["objective"]) != objective:
			s.quest_log.set_objective(slot, qid, objective)
		@warning_ignore("integer_division")
		task(s.quest_log, slot, qid, {"aim": objective, "who": word(kind, "who", a), "why": word(kind, "why", a), "scale": 0, "due": now / TPD + left if kind == "loan" else -1, "if_late": word(kind, "if_late", a)})


## The one record every kind of quest has (cloud MQ, PlayerQuestLog.set_task); a log that has none yet does without.
static func task(ql: PlayerQuestLog, slot: int, qid: String, fields: Dictionary) -> void:
	if ql.has_method(&"set_task"):
		ql.call(&"set_task", slot, qid, fields)


static func _open(s: ValleySession, slot: int, qid: String) -> bool:
	return String(s.quest_log.accepted_entry(slot, qid).get("status", "")) == "active"


static func _loans(s: ValleySession, slot: int, now: int) -> void:
	if s.hub_m8 == null or s.hub_m8.civic == null:
		return
	var m8 := s.hub_m8.civic
	for l: Dictionary in (m8.bank_slots.get(slot, {}) as Dictionary).get("loans", []):
		var qid := QUEST + "loan_%d" % int(l["loan_id"])
		var left := int(l["due_day"]) - int(m8.sim_day)
		var sid := int(l["branch_id"])
		var a := {"sum": VoiceWords.money(int(ceil(float(l["balance"])))), "place": s.settlement_name(sid), "day": day_words(now + left * TPD)}
		match String(l["status"]):
			"active":
				_enter(s, slot, qid, "loan", sid, a, maxi(0, left), now)
			"repaid":
				if _open(s, slot, qid):
					s.quest_log.complete_quest(slot, qid, now, word("loan", "kept", a))
			_:
				if _open(s, slot, qid):
					s.quest_log.fail_quest(slot, qid, now, word("loan", "broken", a))


static func _orders(s: ValleySession, slot: int, now: int) -> void:
	var sc := StationCraft.of(s)
	if sc == null:
		return
	var here := {}
	for o: Dictionary in sc.orders_of(s, slot):
		var qid := QUEST + "order_%d" % int(o["commission_id"])
		here[qid] = true
		@warning_ignore("integer_division")
		var left := maxi(0, int(o["ready_tick"]) / TPD - now / TPD)
		word("order", "title")                             # (the words are read)
		var when: Array = _doc["when"]
		_enter(s, slot, qid, "order", int(o.get("settlement_id", 0)), order_args(o).merged({"when": String(when[mini(left, 2)]).format({"days": VoiceWords.count(left, "day")})}),
			left, now, "aim_ready" if int(o["ready_tick"]) <= now else "aim")
	for e: Dictionary in s.quest_log.get_entries(slot, "active"):
		var q := String(e["quest_id"])
		if q.begins_with(QUEST + "order_") and not here.has(q) and int(e["settlement_id"]) == int(s.slot_locations.get(slot, s.active_settlement_id)):
			s.quest_log.complete_quest(slot, q, now, word("order", "kept"))


static func _wish(lv: Node, s: ValleySession, slot: int, now: int) -> void:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if tl == null or TownLifeLog.of(s) == null:
		return
	var rec := TownSavedFor._rec(lv)
	var aim: Dictionary = rec["aim"]
	var own: Dictionary = rec["own"]
	var active := s.quest_log.get_entries(slot, "active").map(func(e: Dictionary) -> String: return String(e["quest_id"])).filter(func(q: String) -> bool: return q.begins_with(QUEST + "wish_"))
	var is_open := ""
	if not aim.is_empty():
		var v := TownSavedFor.vars(tl, lv, String(aim["sid"]), String(aim["id"]))
		if String(v["house"]) == "":
			return                                          # its town is not laid yet: nothing can be said of it now
		var key := "%s|%s" % [aim["sid"], aim["id"]]
		for q: String in active:
			if q.begins_with(QUEST + "wish_" + key + "|"):
				is_open = q
		if is_open == "":                                   # the day he last got one, and now: bought later, the day has changed
			is_open = QUEST + "wish_%s|%d|%d" % [key, int(own.get(key, -1)), now]
		var left := int(v["price"]) - TownLife.money_of(s, slot)
		_enter(s, slot, is_open, "wish", int(tl.town_of(lv, String(aim["sid"])).get("settlement_id", 0)),
			{"a": v["a"], "house": v["house"], "town": v["town"], "sum": VoiceWords.money(int(v["price"])), "left": VoiceWords.money(maxi(0, left))}, 0, now, "aim" if left > 0 else "aim_ready")
	for q: String in active:
		if q != is_open:
			var part := q.trim_prefix(QUEST + "wish_").split("|")
			if int(own.get(part[0] + "|" + part[1], -1)) != int(part[2]):
				s.quest_log.complete_quest(slot, q, now, word("wish", "kept"))
			else:
				s.quest_log.mark_moot(slot, q, now, "", word("wish", "left"))


static func order_args(o: Dictionary) -> Dictionary:
	return {"piece": ValleyCraftStations._piece_of(String((o["spec"] as Dictionary)["recipe"])), "smith": String(o.get("master_name", "")), "sum": VoiceWords.money(int(o["due_cp"]))}


## "day 24 of Ciderfall", as people say it.
static func day_words(tick: int) -> String:
	var said: String = _Fmt.format_calendar_tick(tick).get_slice(",", 0)
	return said.left(1).to_lower() + said.substr(1)


# ------------------------------------------------------------------ the escort under way

## The cart he walks beside, {} when he walks beside none.
static func cart(lv: Node) -> Dictionary:
	var eb := ValleyEconomyBinding.of(lv)
	if eb == null or eb.caravans == null or planted_silent:
		return {}
	var e := eb.caravans.escort_of(int(lv.get(&"local_slot")))
	return eb.caravans.get_party(int(e["traffic_id"])) if not e.is_empty() else {}


static func goal(lv: Node) -> String:
	var c := cart(lv)
	if c.is_empty():
		return ""
	var to := int(c.get("destination", 0))
	return word("escort", "aim", {"to": (lv.get(&"session") as ValleySession).settlement_name(to)}) if to != 0 else word("escort", "aim_on")


## QuestWhere: where a word given is kept in the town he is in; INF for another town (its road is QuestGoal's).
static func quest_at(lv: Node, qid: String, sid: int) -> Vector3:
	var s := lv.get(&"session") as ValleySession
	var w := lv.get(&"world") as ValleyWorld
	if w == null or sid != int(s.active_settlement_id):
		return Vector3.INF
	if qid.begins_with(QUEST + "loan_"):
		var at: Variant = ValleyTravelPlaces.ensure(lv).use_point("counting_house")
		return at if at is Vector3 else Vector3.INF
	return w.smithy_pos
