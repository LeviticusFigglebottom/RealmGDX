class_name WordGiven
extends RefCounted
## Cloud W (the lead's rule for every quest, 31 December): what he has promised or ordered in trade stands where every goal stands.
## The ValleyLife provider "word_given". It owns nothing: the counting house keeps its loans (M8EconomySiege), the smith his orders
## (CommissionSim by StationCraft), the road its escorts (ValleyCaravanParties); once a second they are read and the journal is
## brought up to them, so every way in and out counts (the card, the collector, a load).
##   loan    in the journal from the day he borrows: how much, where, by which day, and what comes after it; paid or broken there
##   order   what is made for him, by whom, when it is ready and what is still to pay
##   wish    the thing he has set his heart on (TownSavedFor): what it costs, where it hangs, how much is wanting
##   envoy   a ruler let a neighbour's envoy wait for his answer: what he asks, and the day he goes home with none
##   war     a ruler's realm is at war and he has been told: against whom, why, when the hosts march; over with the peace
##   siege   he has stood at the siege lines of a town and is no captain there: whose side, what he can do today, how far it has gone;
##           won or lost with the town, as the side he took would have it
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
	_realm(lv, s, slot, now)
	_siege(s, slot, now)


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
		s.quest_log.set_task(slot, qid, {"aim": objective, "who": word(kind, "who", a), "why": word(kind, "why", a), "scale": PlayerQuestLog.SCALE_ERRAND,
			"due": now / TPD + left if kind == "owed" else -1, "if_late": word(kind, "if_late", a)})


static func _open(s: ValleySession, slot: int, qid: String) -> bool:
	return String(s.quest_log.accepted_entry(slot, qid).get("status", "")) == "active"


static func _loans(s: ValleySession, slot: int, now: int) -> void:
	if s.hub_m8 == null or s.hub_m8.civic == null:
		return
	var m8 := s.hub_m8.civic
	for l: Dictionary in (m8.bank_slots.get(slot, {}) as Dictionary).get("loans", []):
		var qid := QUEST + "owed_%d" % int(l["loan_id"])      # theme-lint: ok (the key of the bank's own record)
		var left := int(l["due_day"]) - int(m8.sim_day)
		var sid := int(l["branch_id"])
		var a := {"sum": VoiceWords.money(int(ceil(float(l["balance"])))), "place": s.settlement_name(sid), "day": day_words(now + left * TPD)}
		match String(l["status"]):
			"active":
				_enter(s, slot, qid, "owed", sid, a, maxi(0, left), now)
			"repaid":
				if _open(s, slot, qid):
					s.quest_log.complete_quest(slot, qid, now, word("owed", "kept", a))
			_:
				if _open(s, slot, qid):
					s.quest_log.fail_quest(slot, qid, now, word("owed", "broken", a))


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


static func _active(s: ValleySession, slot: int, part: String) -> Array:
	return s.quest_log.get_entries(slot, "active").map(func(e: Dictionary) -> String: return String(e["quest_id"])).filter(func(q: String) -> bool: return q.begins_with(QUEST + part))


## What a ruler has before him from other realms (ValleyWarCampaign, EnvoyDesk): cloud MQ's word of 1 January, rows of the realm's size.
static func _realm(lv: Node, s: ValleySession, slot: int, now: int) -> void:
	var c := lv.get_node_or_null(ValleyWarCampaign.NODE_NAME) as ValleyWarCampaign
	var desk := c._desk() if c != null else null
	if desk == null:
		return
	var home := int(s.active_settlement_id)
	var keep := {}
	for k: Dictionary in desk.embassies(slot):
		var key := EnvoyDesk._key(k)
		var qid := QUEST + "envoy_" + key
		if not (c.slot_state(slot)["told"] as Dictionary).has("embassy_wait|" + key) and not _open(s, slot, qid):
			continue                                        # he has not heard him yet, or answers him now
		keep[qid] = true
		var way := "demand" if bool(k.demand) else "offer"
		var a := {"realm": String(k.realm_name), "ruler": String(k.ruler_name), "coin": int(k.coin), "when": ValleyWarCampaign.when(int(k.until), now)}      # theme-lint: ok (the Chronicle's own key)
		_realm_row(s, slot, qid, "envoy", way, home, a, int(k.until), now)
	for q: String in _active(s, slot, "envoy_"):
		if not keep.has(q):
			s.quest_log.complete_quest(slot, q, now, word("envoy", "kept"))
	var line := ValleyFirstHour.crown_goal(lv, slot)           # "" until their herald has been heard
	var wars: Array = desk.wars(slot)
	for w: Dictionary in wars if line != "" else []:
		var foe := QUEST + "war_%d_" % int(w["realm"])
		var had := _active(s, slot, foe.trim_prefix(QUEST))
		var qid := String(had[0]) if not had.is_empty() else foe + str(now)
		keep[qid] = true
		var theirs := int(w.get("declared_by", 0)) == int(w["realm"])
		var marches := int(w.get("march_tick", 0))
		_realm_row(s, slot, qid, "war", "theirs" if theirs else "ours", home, {"realm": String(w["realm_name"]), "why": ValleyWarCampaign.why_war(w) if theirs else "",
			"aim": line if w == wars[0] else ""}, marches if now < marches else -1, now)
		if had.is_empty():
			s.quest_log.pin_quest(slot, qid)
	for q: String in _active(s, slot, "war_"):
		if not keep.has(q) and not wars.any(func(w: Dictionary) -> bool: return q.begins_with(QUEST + "war_%d_" % int(w["realm"]))):
			s.quest_log.complete_quest(slot, q, now, word("war", "kept"))


## A siege he has been to the lines of (ValleySiege). The record is the siege's own; `lines` is the minute he first had their card.
@warning_ignore("integer_division")
static func _siege(s: ValleySession, slot: int, now: int) -> void:
	var st := ValleySiege.state_of(s)
	var on := {}
	for sg: Dictionary in ([st.siege] if not st.siege.is_empty() else []) + st.away:
		var ss := st.slot_state(slot)
		var qid := QUEST + "siege_%d_%d" % [int(sg.sid), int(sg.since_tick)]
		on[qid] = true
		if int(ss.get("lines", -1)) < int(sg.since_tick) or (sg != st.siege and not _open(s, slot, qid)):
			continue
		var theirs := String(ss.get("sided", "")) == "besiegers"
		var side := "_for" if theirs else ""
		var a := _siege_args(s, sg)
		var why := word("siege", "why" + side + ("_new" if int(a["done"]) < 10 else ""), a)
		var aim := "aim" + side
		if not theirs and int(ss.get("truce_until_tick", -1)) > now:
			aim = "aim_truce"
			a["when"] = day_words(int(ss["truce_until_tick"]))
		elif int(sg.get("assault_day", -1)) == now / TPD:
			aim += "_waits"
		if s.quest_log.accepted_entry(slot, qid).is_empty():
			s.quest_log.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "realm", "settlement_id": int(sg.sid), "settlement_name": a["town"],
				"player_linked": true, "surfaces": {"title": word("siege", "title", a), "objective": word("siege", aim, a), "journal_full": why}}, now)
			s.quest_log.pin_quest(slot, qid)                # he went to the lines himself: a host at the gates stands before a bed for the night
		if not _open(s, slot, qid):
			continue
		s.quest_log.set_objective(slot, qid, word("siege", aim, a))
		s.quest_log.set_task(slot, qid, {"aim": word("siege", aim, a), "who": word("siege", "who" + side, a), "why": why, "scale": PlayerQuestLog.SCALE_TOWN,
			"due": -1, "if_late": word("siege", "if_late" + side, a)})
	for q: String in _active(s, slot, "siege_"):
		if on.has(q):
			continue
		for h: Dictionary in st.history:
			if q == QUEST + "siege_%d_%d" % [int(h.sid), int(h.since_tick)]:
				var end := String(h.outcome) if String(h.outcome) in ["taken", "sacked"] else "raised"
				var a := _siege_args(s, h)
				if (end == "raised") != (String(st.slot_state(slot).get("sided", "")) == "besiegers"):
					s.quest_log.complete_quest(slot, q, now, word("siege", end, a))
				else:
					s.quest_log.fail_quest(slot, q, now, word("siege", end, a))
		if _open(s, slot, q):
			s.quest_log.mark_moot(slot, q, now, "", "")      # so long ago that no record of its end is left


static func _siege_args(s: ValleySession, sg: Dictionary) -> Dictionary:
	var realm := ""
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r.id) == int(sg.get("besieger_realm", 0)):
			realm = String(r.name)
	return {"town": s.settlement_name(int(sg.sid)), "realm": realm, "done": roundi(float(int(sg.get("done_bp", 0))) / 100.0)}


## One row of the realm's size: `way` picks the sentences, `due` a tick or -1.
@warning_ignore("integer_division")
static func _realm_row(s: ValleySession, slot: int, qid: String, kind: String, way: String, sid: int, a: Dictionary, due: int, now: int) -> void:
	var aim := String(a.get("aim", ""))
	if aim == "":
		aim = word(kind, "aim_" + way, a)
	if s.quest_log.accepted_entry(slot, qid).is_empty():
		s.quest_log.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "realm", "settlement_id": sid, "settlement_name": s.settlement_name(sid),
			"player_linked": true, "surfaces": {"title": word(kind, "title", a), "objective": aim, "journal_full": word(kind, "why_" + way, a)}}, now)
	s.quest_log.set_objective(slot, qid, aim)
	s.quest_log.set_task(slot, qid, {"aim": aim, "who": String(a["realm"]), "why": word(kind, "why_" + way, a), "scale": PlayerQuestLog.SCALE_REALM,
		"due": due / TPD if due >= 0 else -1, "due_hour": due % TPD / 60 if due >= 0 else -1, "if_late": word(kind, "if_late_" + way, a) if due >= 0 else ""})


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
	if w == null or sid != int(s.active_settlement_id) or qid.begins_with(QUEST + "war_") or qid.begins_with(QUEST + "envoy_"):
		return Vector3.INF
	if qid.begins_with(QUEST + "siege_"):
		var vs := ValleySiege.of(lv)
		return vs.lines_pos() if vs != null and vs.is_besieged() else Vector3.INF
	if qid.begins_with(QUEST + "owed_"):
		var at: Variant = ValleyTravelPlaces.ensure(lv).use_point(word("owed", "point"))
		return at if at is Vector3 else Vector3.INF
	return w.smithy_pos
