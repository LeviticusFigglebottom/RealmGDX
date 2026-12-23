class_name ValleyCarter
extends RefCounted
## Grain for another village (docs/cloud/mq/BOARD_REACH.md): what a player gives into a carter's hands, until it is there
## or lost, and what is said of it. It is not a second set of carts: a load rides one of the valley road's own carts
## (RoadTraffic draws it, ValleyCaravanParties binds it, meets it, lets it be escorted and fallen upon) and the grain
## moves through ValleySurfaces' goods, which the ItemLedger follows.
##
##   way "sent"  the grain goes with a cart: given at the granary (a cart is hired) or to a carter already bound there. It
##               is on the road for its hours; half way there men may fall on it (rules.risk_share of the road's danger, less
##               if the player walked beside it out of the valley).
##   way "rode"  he rode with it (the country open): it is there when he is, nobody robs it, and he is paid as its guard.
##   way "hand"  he brought it himself and gave it at that town's road post: they pay him what the grain cost, too.
##
## There, the grain is the Chronicle's own relief (ValleySession.perform_deed "deliver_grain") with that town's id: the
## errand closes by its own predicate. Then the board, the player's journal and somebody of the town say what came of it.
## The GameSession subsystem `carter` (PLYR, per slot). RealmRng counter draws only. Rules and words:
## data/themes/<theme>/quests/carter.json.

const _PlayerWords := preload("res://ui/kit/player_words.gd")
const META := &"valley_carter"
const SUB_NAME := "carter"
const SCHEMA_VERSION := 1
const TABLE := "quests/carter.json"
const TICKS_PER_DAY := 1440
const KEEP := 8                       # loads kept per slot (the oldest finished ones go)
const STATES: Array[String] = ["road", "there", "in", "lost"]      # there: the deed is given, the Chronicle takes it in
const WAYS: Array[String] = ["sent", "rode", "hand"]
const NO_CART := 0
const WIDE: Array[String] = ["sid", "from", "cart", "caravan"]     # 64-bit ids: written as text

## The cards' choices: grain given for errand <id>, and riding along with it.
const GIVE := "carter:give:"
const RIDE := "carter:ride:"

## A planted fault for the tests: grain is only ever for the town it is given in, as before 2026-12-23.
static var planted_home_only := false

var _session_ref: WeakRef = null
## The valley's carts (ValleyCaravanParties.bind sets it); null while no valley is built round the session.
var carts: Object:
	get:
		return _carts_ref.get_ref() if _carts_ref != null else null
	set(v):
		_carts_ref = weakref(v) if v != null else null
var _carts_ref: WeakRef = null
var _slots: Dictionary = {}           # slot -> {"next": int, "runs": Array[Dictionary]}


static func register(p_session: Object) -> ValleyCarter:
	if p_session == null:
		return null
	var cur: ValleyCarter = p_session.get_meta(META) as ValleyCarter if p_session.has_meta(META) else null
	if cur == null:
		cur = ValleyCarter.new()
		cur._session_ref = weakref(p_session)
		p_session.set_meta(META, cur)
	var gs: Variant = p_session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(p_session: Object) -> ValleyCarter:
	return register(p_session)


func _s() -> ValleySession:
	return _session_ref.get_ref() as ValleySession if _session_ref != null else null


static func rule(key: String, dflt: float) -> float:
	return float((ThemeData.table(TABLE).get("rules", {}) as Dictionary).get(key, dflt))


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((ThemeData.table(TABLE).get("words", {}) as Dictionary).get(key, key)), args)


func _now() -> int:
	var s := _s()
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


# ------------------------------------------------------------------ the roads and the size of it

## Whether a traveller may take the road to another town today (ValleyRoadTravel.roads_shut). Without a walked valley
## round the session nobody travels.
static func roads_open(p_session: Object) -> bool:
	var gate: Variant = p_session.get(&"road_gate") if p_session != null else null
	return gate is Callable and (gate as Callable).is_valid() and String((gate as Callable).call()) == ""


## Whether he can go to `sid` himself today: the roads open, and one of them leading there (the country round the valley holds
## some of the realm's towns, not all of them).
static func road_to(p_session: Object, sid: int) -> bool:
	if not roads_open(p_session):
		return false
	var leads: Variant = p_session.get(&"road_leads")
	return not (leads is Callable and (leads as Callable).is_valid()) or bool((leads as Callable).call(sid))


## The hours a loaded cart takes to `sid` (its loading with it), from the road's own length.
func hours_to(slot: int, sid: int) -> float:
	var s := _s()
	var plan := s.plan_settlement_travel(slot, sid, "walk") if s != null else {}
	return snappedf(rule("load_hours", 1.0) + float(plan.get("distance_km", 10.0)) / maxf(0.5, rule("cart_kph", 4.0)), 0.5)


## The measures `slot` has to find himself for `sid`: what it wants (`all_wanted`), less what the home town's tithe sends with
## every measure of his (`tithe_share`). 0 when nothing more is wanted.
func measures_wanted(slot: int, sid: int, hours := -1.0) -> int:
	return ceili(float(all_wanted(slot, sid, hours)) / float(1 + tithe_share(slot, sid, hours)))


## How many measures the home town's tithe lays to each one a player gives for `sid`, so that no errand asks more of one
## purse than rules.own_max measures. None while the home town goes short itself.
func tithe_share(slot: int, sid: int, hours := -1.0) -> int:
	var own := roundi(rule("own_max", 4.0))
	var s := _s()
	if own <= 0 or bool(ValleyDeedConsequences.shortage(s, s.valley_map.hub_settlement_id())["open"]):
		return 0
	return maxi(0, ceili(float(all_wanted(slot, sid, hours)) / float(own)) - 1)


## The measures `sid` still wants to end its hunger: today's want, and what they will eat while the cart rolls, less what
## `slot` already has on the road to it. 0 when it is not short of bread.
func all_wanted(slot: int, sid: int, hours := -1.0) -> int:
	var s := _s()
	var snap := ValleyDeedConsequences.snapshot(s, sid)
	if snap.is_empty() or not bool(snap["shortage"]):
		return 0
	var h := hours if hours >= 0.0 else hours_to(slot, sid)
	var per_day := float(snap["demand"]) / float(ValleyDeedConsequences.DAYS_PER_MONTH)
	var need := per_day * (float(ValleyDeedConsequences.LIFT_DAYS) + ceilf(h / 24.0)) - float(snap["stock"])
	var on_road := 0
	for r: Dictionary in runs(slot):
		if int(r["sid"]) == sid and String(r["state"]) in ["road", "there"]:
			on_road += int(r["n"]) + int(r["tithe"])
	return maxi(0 if on_road > 0 else 1, ceili(need / float(ValleyDeedConsequences.UNITS_PER_MEASURE)) - on_road)


## The slot's accepted errands for bread in another town than `here`: [{quest_id, sid, name, title}], the nearest clock first.
func errands(slot: int, here: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s := _s()
	if s == null or planted_home_only:
		return out
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):
		if String(q.get("situation_kind", "")) != "shortage" or int(q.get("settlement_id", 0)) == here:
			continue
		if String(s.quest_log.get_entry(slot, String(q["quest_id"])).get("status", "")) != "active":
			continue
		out.append({"quest_id": String(q["quest_id"]), "sid": int(q["settlement_id"]), "name": s.settlement_name(int(q["settlement_id"])),
			"title": String((q.get("surfaces", {}) as Dictionary).get("title", "")), "days": int((q.get("clock", {}) as Dictionary).get("days_remaining", 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["days"]) < int(b["days"]) if int(a["days"]) != int(b["days"]) else String(a["quest_id"]) < String(b["quest_id"]))
	return out


# ------------------------------------------------------------------ the loads

func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"next": 1, "runs": []}
	return _slots[slot]


## The slot's loads, oldest first.
func runs(slot: int) -> Array:
	return _st(slot)["runs"] if _slots.has(slot) else []


## The slot's load on the road for errand `quest_id`, {} when there is none.
func on_road(slot: int, quest_id: String) -> Dictionary:
	for r: Dictionary in runs(slot):
		if String(r["quest"]) == quest_id and String(r["state"]) in ["road", "there"]:
			return r
	return {}


## The load cart `traffic_id` carries now: {slot, run}, {} when none (or it drives home empty: `with_empty` tells that too).
func load_of(traffic_id: int, with_empty := false) -> Dictionary:
	if traffic_id == NO_CART:
		return {}
	var now := _now()
	for sl: int in _slots:
		for r: Dictionary in runs(sl):
			if int(r["cart"]) == traffic_id and (String(r["state"]) == "road" or (with_empty and String(r["state"]) != "lost" and now < int(r["back"]))):
				return {"slot": sl, "run": r}
	return {}


## The carts out on a load or on their way home from one: traffic id -> metres driven in the valley (ValleyEconomyBinding
## hands them to RoadTraffic).
func hired() -> Dictionary:
	var out := {}
	var now := _now()
	for sl: int in _slots:
		for r: Dictionary in runs(sl):
			if int(r["cart"]) != NO_CART and bool(r["hired"]) and (String(r["state"]) == "road" or now < int(r["back"])):
				out[int(r["cart"])] = r
	return out


## Whether any cart can be hired now: "" or the words that say why not.
func why_no_cart() -> String:
	var c := carts
	if c == null:
		return ""                # no walked valley round the session: the granary's own carter
	return "" if int(c.call(&"cart_to_hire", 0)) != NO_CART else word("no_cart")


## Whether a cart drives the valley's roads at all (a robbed one does not until its wreck is cleared): one that is out comes
## home again, so grain can be sent, today or when it is back.
func any_cart() -> bool:
	var c := carts
	if c == null:
		return true
	return (c.call(&"parties") as Array).any(func(p: Dictionary) -> bool: return String(p["status"]) != "raided")


## Whether a cart sent for errand `q` would still be there before its clock is out: from now when he has grain, else from when
## the stalls sell it.
func in_time(slot: int, q: Dictionary) -> bool:
	var due := int((q.get("clock", {}) as Dictionary).get("due_tick", 0))
	if due <= 0:
		return true
	var now := _now()
	var start := now
	if _pack(slot) <= 0 and not ValleyDeedsPresenter.stalls_kept_at(now % TICKS_PER_DAY):
		var open := now / TICKS_PER_DAY * TICKS_PER_DAY + roundi(rule("stalls_open_min", 450.0))
		start = open if open > now else open + TICKS_PER_DAY
	return start + roundi(hours_to(slot, int(q["settlement_id"])) * 60.0) + roundi(rule("spare_min", 60.0)) <= due


## The way goods for `sid` are seen safely there from here: a cart bound for it, walked with along the valley's road (the
## Chronicle's escort deed). "" while no caravan is on its way there.
func cart_to_walk_with(sid: int) -> String:
	var s := _s()
	for cv: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if cv is Dictionary and int((cv as Dictionary).get("destination", 0)) == sid and String((cv as Dictionary).get("status", "idle")) != "idle":
			return word("way_walk", {"town": s.settlement_name(sid)})
	return ""


## Gives `n` measures (-1: the errand's own size, or all he carries of it) out of the slot's pack into a carter's hands for
## errand `quest_id`. `cart`: the carter he spoke to (already bound there), 0 hires one at the granary.
## {ok, line, run, error?}
func send(slot: int, quest_id: String, n := -1, cart := NO_CART) -> Dictionary:
	var s := _s()
	var q: Dictionary = s.quest_director.get_quest(quest_id) if s != null else {}
	if q.is_empty() or String(q.get("state", "")) != "active":
		return {"ok": false, "error": word("too_late", {"town": String(q.get("settlement_name", ""))})}
	var sid := int(q["settlement_id"])
	var have := _pack(slot)
	var want := measures_wanted(slot, sid)
	if have <= 0:
		return {"ok": false, "error": word("no_grain", {"n": want, "town": s.settlement_name(sid)})}
	if want <= 0:
		return {"ok": false, "error": word("enough_on_road", {"town": s.settlement_name(sid)})}
	var tid := cart
	var hired_here := false
	var c := carts
	if tid == NO_CART and c != null:
		tid = int(c.call(&"cart_to_hire", sid))
		hired_here = true
		if tid == NO_CART:
			return {"ok": false, "error": word("no_cart")}
	var give := mini(have, want if n < 0 else n)
	var tithe := mini(all_wanted(slot, sid) - give, give * tithe_share(slot, sid))
	var hours := hours_to(slot, sid)
	var plan := s.plan_settlement_travel(slot, sid, "walk")
	var now := _now()
	var arrive := now + maxi(60, roundi(hours * 60.0))
	var party: Dictionary = c.call(&"get_party", tid) if c != null and not hired_here else {}
	if int(party.get("caravan_id", 0)) != 0 and int(party.get("arrive", 0)) > now:
		arrive = int(party["arrive"])                  # the Chronicle's own caravan: its own hour
	var r := _open(slot, quest_id, sid, give, "sent", tid, now, arrive)
	r["hired"] = hired_here
	r["tithe"] = tithe
	r["caravan"] = int(party.get("caravan_id", 0))
	r["risk"] = clampi(roundi(float(plan.get("danger", 0.2)) * rule("risk_share", 0.35) * 10000.0), 0, 6000)
	s.deeds._pack_adjust(slot, 0, -give, word("j_sent_title", {"town": s.settlement_name(sid)}), word("j_sent", _vars(slot, r)))
	if c != null and hired_here:
		c.call(&"hire", tid)
	_reword(slot, quest_id)
	return {"ok": true, "run": r, "line": word("sent" if give >= want else "sent_part", _vars(slot, r).merged({"want": want}, true))}


func _open(slot: int, quest_id: String, sid: int, n: int, way: String, cart: int, depart: int, arrive: int) -> Dictionary:
	var st := _st(slot)
	var s := _s()
	var r := {"id": int(st["next"]), "quest": quest_id, "sid": sid, "from": int(s.slot_locations.get(slot, s.active_settlement_id)), "n": n, "tithe": 0, "way": way,
		"cart": cart, "hired": false, "caravan": 0, "depart": depart, "arrive": arrive, "back": arrive + (arrive - depart), "risk": 0,
		"looked": false, "guarded": false, "state": "road", "why": "", "closed": -1, "lifted": false, "late": false, "more": 0, "pay": 0,
		"told": false, "said": false, "s_mm": -1}
	st["next"] = int(st["next"]) + 1
	var rs: Array = st["runs"]
	rs.append(r)
	while rs.size() > KEEP:
		var old := -1
		for i in rs.size():
			if String((rs[i] as Dictionary)["state"]) in ["in", "lost"]:
				old = i
				break
		if old < 0:
			break
		rs.remove_at(old)
	return r


func _pack(slot: int) -> int:
	var s := _s()
	return s.deeds.pack_grain(slot) if s != null and s.deeds != null else 0


## He rides with the grain (the country open): it is given to a carter as `send` does, and is there when he is.
func ride(slot: int, quest_id: String) -> Dictionary:
	var out := send(slot, quest_id)
	if bool(out.get("ok", false)):
		var r: Dictionary = out["run"]
		r["way"] = "rode"
		r["risk"] = 0
	return out


## He is where the grain he rode with was going: it is given over now.
func rode_in(slot: int, sid: int) -> Dictionary:
	for r: Dictionary in runs(slot):
		if String(r["way"]) == "rode" and String(r["state"]) == "road" and int(r["sid"]) == sid:
			return _give_over(slot, r)
	return {}


## He turned back, or the road took him elsewhere: the carter drives on without him, as a load that was sent.
func rode_off(slot: int) -> void:
	for r: Dictionary in runs(slot):
		if String(r["way"]) == "rode" and String(r["state"]) == "road":
			r["way"] = "sent"


## The grain he brought himself to `sid`, given at that town's road post. {ok, line, run}
func give_by_hand(slot: int, sid: int) -> Dictionary:
	var s := _s()
	var want := measures_wanted(slot, sid, 0.0)
	var give := mini(_pack(slot), want)
	if give <= 0:
		return {"ok": false, "error": word("no_grain", {"n": want, "town": s.settlement_name(sid)}) if want > 0 else word("no_want", {"town": s.settlement_name(sid)})}
	var qid := ""
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):
		if String(q.get("situation_kind", "")) == "shortage" and int(q.get("settlement_id", 0)) == sid:
			qid = String(q["quest_id"])
	var now := _now()
	var tithe := mini(all_wanted(slot, sid, 0.0) - give, give * tithe_share(slot, sid, 0.0)) if String(s.quest_log.get_entry(slot, qid).get("status", "")) == "active" else 0
	var r := _open(slot, qid, sid, give, "hand", NO_CART, now, now)
	r["tithe"] = tithe                 # the cart with the tithe's part came in behind him
	r["from"] = s.valley_map.hub_settlement_id()
	s.deeds._pack_adjust(slot, 0, -give, word("j_hand_title", {"town": s.settlement_name(sid)}), word("j_hand", _vars(slot, r)))
	_give_over(slot, r)
	return {"ok": true, "run": r, "line": word("hand", _vars(slot, r))}


# ------------------------------------------------------------------ on the road

## Brings every slot's loads up to the Chronicle's minute. Returns what is told now: [{slot, run, line}].
func tick() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s := _s()
	if s == null or s.chronicle == null:
		return out
	var now := _now()
	var ids := _slots.keys()
	ids.sort()
	for sl: int in ids:
		for r: Dictionary in runs(sl).duplicate():
			if String(r["state"]) == "road":
				_roll(sl, r, now)
			if String(r["state"]) == "there" and now > int(r["closed"]):
				_settle(sl, r)
			if String(r["state"]) in ["in", "lost"] and not bool(r["told"]):
				r["told"] = true
				_reword(sl, String(r["quest"]))
				out.append({"slot": sl, "run": r, "line": outcome_line(sl, r)})
	return out


func _roll(slot: int, r: Dictionary, now: int) -> void:
	var s := _s()
	if int(r["caravan"]) != 0:                         # aboard one of the Chronicle's own caravans: its fate is the load's
		var p: Dictionary = s.chronicle.call(&"view").call(&"party", int(r["caravan"]))
		if int(p.get("destination", 0)) == int(r["sid"]) and int(p.get("arrive", 0)) > now:
			r["arrive"] = int(p["arrive"])
			return
		if now < int(r["arrive"]):
			lose(slot, r, "road")
			return
		_give_over(slot, r)
		return
	var half := int(r["depart"]) + (int(r["arrive"]) - int(r["depart"])) / 2
	if not bool(r["looked"]) and now >= half:
		r["looked"] = true
		var chance := float(int(r["risk"])) / 10000.0 * (rule("guarded_mult", 0.4) if bool(r["guarded"]) else 1.0)
		if RealmRng.draw_f01(s.world_seed, RealmRng.hash_string(String(r["quest"])) ^ (slot << 40), RealmRng.STREAM_ECO_CARAVAN, 41, int(r["depart"])) < chance:
			lose(slot, r, "road")
			return
	if now >= int(r["arrive"]) and String(r["way"]) != "rode":
		_give_over(slot, r)


## The load is lost: `why` "road" (men fell on it out there), "you" (the player did), so the errand stands.
func lose(slot: int, r: Dictionary, why: String) -> void:
	var s := _s()
	r["state"] = "lost"
	r["why"] = why
	r["closed"] = _now()
	r["back"] = maxi(int(r["back"]), int(r["closed"]) + TICKS_PER_DAY)
	r["more"] = measures_wanted(slot, int(r["sid"]))
	_post(slot, r, word("board_lost_title", _vars(slot, r)), word("board_lost_you" if why == "you" else "board_lost", _vars(slot, r)))
	if s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": word("j_lost_title", _vars(slot, r)), "body": outcome_line(slot, r)})
		s.surfaces.flush()


## Cart `traffic_id` was stripped by `raider`: what it carried for anybody is gone. Returns the measures taken off it.
func fallen_upon(traffic_id: int, raider: int) -> int:
	var l := load_of(traffic_id)
	if l.is_empty():
		return 0
	var r: Dictionary = l["run"]
	lose(int(l["slot"]), r, "you" if raider == int(l["slot"]) else "road")
	return int(r["n"])


## He walked beside the cart until the road was safe: the men who watch the road saw it guarded.
func guarded(traffic_id: int) -> void:
	var l := load_of(traffic_id)
	if not l.is_empty():
		(l["run"] as Dictionary)["guarded"] = true


## The grain is there: the Chronicle's own relief for THAT town, as the slot's deed.
func _give_over(slot: int, r: Dictionary) -> Dictionary:
	var s := _s()
	var sid := int(r["sid"])
	r["closed"] = _now()
	r["late"] = String(s.quest_director.get_quest(String(r["quest"])).get("state", "active")) != "active"
	r["state"] = "there"
	var before := ValleyDeedConsequences.snapshot(s, sid)
	var res := s.perform_deed(slot, "deliver_grain", {"settlement_id": sid, "amount": (int(r["n"]) + int(r["tithe"])) * ValleyDeedConsequences.UNITS_PER_MEASURE,
		"advance_days": 0, "witnessed": false, "sync": false})
	if not bool(res.get("ok", false)):
		push_warning("ValleyCarter: the Chronicle refused the grain (%s)" % String(res.get("error", "")))
	ValleyDeedConsequences.note(s, slot, "deliver_grain", sid, before)
	_thanks(slot, r, before)
	return r


## What his own company or his own legs were worth to them (rules rode_*, hand_*): money, and how they greet him there.
func _thanks(slot: int, r: Dictionary, before: Dictionary) -> void:
	var s := _s()
	var pay := 0
	var regard := 0
	match String(r["way"]):
		"rode":
			pay = roundi(rule("rode_pay", 30.0))
			regard = roundi(rule("rode_regard", 1.0))
		"hand":
			pay = mini(roundi(rule("hand_pay_max", 120.0)), roundi(rule("hand_pay", 20.0)) + int(r["n"]) * mini(int(before.get("grain_cp", 0)), roundi(rule("hand_per_measure_max", 24.0))))
			regard = roundi(rule("hand_regard", 2.0))
	r["pay"] = pay
	if pay > 0 and s.surfaces.has_player(slot):
		s.surfaces.credit_coin(slot, pay)
		if s.purse != null:
			s.purse.reconcile(slot)
	if regard > 0:
		var t := VillagesLog.of(s).town(slot, int(r["sid"]))
		t["regard"] = clampi(int(t["regard"]) + regard, -VillagesLog.REGARD_MAX, VillagesLog.REGARD_MAX)


## The Chronicle has taken the deed in (its next tick): that town's quests are read again, and it is known what it did.
func _settle(slot: int, r: Dictionary) -> void:
	var s := _s()
	var sid := int(r["sid"])
	s.valley_map.sync_from_chronicle(s.chronicle, s.structure_states)
	var q_sync := s.quest_director.sync(s.chronicle, s.quest_log, sid)
	r["state"] = "in"
	if s.quest_board != null:
		s.quest_board.on_sync(q_sync)
	var q := s.quest_director.get_quest(String(r["quest"]))
	r["lifted"] = not bool(r["late"]) and String(q.get("state", "")) == "resolved"
	r["more"] = measures_wanted(slot, sid) if String(q.get("state", "")) == "active" else 0
	if not bool(r["lifted"]):
		_post(slot, r, word("board_part_title", _vars(slot, r)), word("board_late" if bool(r["late"]) else "board_part", _vars(slot, r)))


## What the board adds to an errand's end when it was this slot's grain that did it: "" else.
func board_credit(quest_id: String) -> String:
	for sl: int in _slots:
		for r: Dictionary in runs(sl):
			if String(r["quest"]) == quest_id and String(r["state"]) in ["there", "in"] and not bool(r["late"]):
				return word("board_" + String(r["way"]), _vars(sl, r))
	return ""


func _post(slot: int, r: Dictionary, title: String, text: String) -> void:
	var bd: ValleyQuestBoard = _s().quest_board
	if bd == null:
		return
	var now := _now()
	bd.proclamations.push_front({"quest_id": "carter:%d:%d" % [slot, int(r["id"])], "kind": "carter", "source": "carter", "title": title, "text": text,
		"tick": now, "date": ChronicleFormat.format_calendar_tick(now), "settlement_id": int(r["sid"])})
	if bd.proclamations.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		bd.proclamations.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


# ------------------------------------------------------------------ the words

func vars_of(slot: int, r: Dictionary) -> Dictionary:
	return _vars(slot, r)


## What the granary's card says of errand `er` (a row of `errands`).
func errand_fact(slot: int, er: Dictionary) -> Dictionary:
	var r := on_road(slot, String(er["quest_id"]))
	var n := measures_wanted(slot, int(er["sid"]))
	return {"k": word("fact_k", {"town": String(er["name"])}), "v": word("fact_road", _vars(slot, r)) if not r.is_empty() and n <= 0 else word("fact_v", {"n": n})}


## "Whose bread is it?": the rows for errand `er` at the granary: by the carter, and riding with him while the roads are open.
func granary_rows(slot: int, er: Dictionary) -> Array[Dictionary]:
	var s := _s()
	var sid := int(er["sid"])
	var out: Array[Dictionary] = []
	var n := measures_wanted(slot, sid)
	var have := _pack(slot)
	var hours := hours_to(slot, sid)
	var v := {"town": String(er["name"]), "n": n, "give": mini(have, n), "when": when_words(_now() + roundi(hours * 60.0)), "hours": snappedf(hours, 0.5),
		"pay": roundi(rule("rode_pay", 30.0)), "price": s.surfaces.buy_price_for(slot, &"grain"), "risk": word(_risk_key(slot, sid))}
	var hint := ""
	if n <= 0:
		v["when"] = when_words(int(on_road(slot, String(er["quest_id"])).get("arrive", _now())))
		hint = word("ask_road_hint", v)
	elif have <= 0:
		hint = word("ask_none_hint", v)
	elif why_no_cart() != "":
		hint = why_no_cart()
	out.append({"id": GIVE + String(er["quest_id"]), "text": word("ask_send", v), "enabled": hint == "", "hint": hint if hint != "" else word("ask_send_hint", v)})
	if road_to(s, sid):
		out.append({"id": RIDE + String(er["quest_id"]), "text": word("ask_ride", v), "enabled": hint == "", "hint": hint if hint != "" else word("ask_ride_hint", v)})
	return out


## The row on a cart's own card, of a carter bound where errand `er` wants its grain.
func cart_row(slot: int, er: Dictionary) -> Dictionary:
	var n := measures_wanted(slot, int(er["sid"]))
	var have := _pack(slot)
	var v := {"town": String(er["name"]), "n": n, "give": mini(have, n), "price": _s().surfaces.buy_price_for(slot, &"grain"), "when": when_words(int(on_road(slot, String(er["quest_id"])).get("arrive", _now())))}
	return {"id": GIVE + String(er["quest_id"]), "text": word("cart_take", v), "enabled": have > 0 and n > 0,
		"hint": word("ask_road_hint", v) if n <= 0 else (word("ask_none_hint", v) if have <= 0 else word("cart_take_hint", v))}


func _risk_key(slot: int, sid: int) -> String:
	var d := float(_s().plan_settlement_travel(slot, sid, "walk").get("danger", 0.2))
	return "risk_low" if d < 0.25 else ("risk_mid" if d < 0.42 else "risk_high")


func _vars(slot: int, r: Dictionary) -> Dictionary:
	var s := _s()
	var sid := int(r["sid"])
	return {"town": s.settlement_name(sid), "home": s.settlement_name(int(r["from"])), "n": int(r["n"]), "all": int(r["n"]) + int(r["tithe"]), "more": int(r["more"]), "pay": int(r["pay"]),
		"who": _PlayerWords.name_for(slot), "when": when_words(int(r["arrive"])), "again": word("again_open" if road_to(s, sid) else "again_shut", {"town": s.settlement_name(sid), "more": int(r["more"])})}


## An hour to come as people say it: "tonight", "tomorrow about noon", "in 3 days".
func when_words(tick: int) -> String:
	var now := _now()
	var turn := 5 * 60                                  # the small hours belong to the night before
	var days := (tick - turn) / TICKS_PER_DAY - (now - turn) / TICKS_PER_DAY
	var h := (tick % TICKS_PER_DAY) / 60
	var part := "night" if h < 5 or h >= 21 else ("morning" if h < 11 else ("noon" if h < 14 else ("afternoon" if h < 18 else "evening")))
	if days <= 0:
		return word("when_today_" + part)
	if days == 1:
		return word("when_tomorrow_" + part)
	return word("when_days", {"days": days})


## What came of a load, as it is told to the one who gave it.
func outcome_line(slot: int, r: Dictionary) -> String:
	var v := _vars(slot, r)
	if String(r["state"]) == "lost":
		return word("lost_you" if String(r["why"]) == "you" else "lost", v)
	if bool(r["late"]):
		return word("came_late", v)
	var line := word("came_" + String(r["way"]) if bool(r["lifted"]) else "came_part", v)
	if int(r["pay"]) > 0:
		line += " " + word("came_paid", v)
	return line


## Somebody of the town says it to him, once: "" when there is nothing (left) to say.
func say(slot: int) -> String:
	for r: Dictionary in runs(slot):
		if bool(r["told"]) and not bool(r["said"]):
			r["said"] = true
			if _now() - int(r["closed"]) <= roundi(rule("talk_days", 10.0)) * TICKS_PER_DAY:
				return word("said", {"line": outcome_line(slot, r)})
	return ""


## ValleyTalk._decorate's hook: whoever he talks to next has heard what came of his grain.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv: Object = talk.get(&"host")
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null or not opening or bool(out.get("closed", false)):
		return out
	var t := ValleyCarter.of(s).say(int(talk.get(&"player_slot")))
	if t != "":
		var lines: Array = out.get("lines", [])
		lines.append({"who": npc, "text": t, "kind": "carter"})
		out["lines"] = lines
	return out


## The way an errand for bread in `sid` goes today, as the board, the giver and the journal say it: how much, and by whom.
func way_words(slot: int, quest_id: String, sid: int, here: int) -> String:
	var s := _s()
	if sid == here:
		var sh := ValleyDeedConsequences.shortage(s, sid)
		return word("way_home", {"n": maxi(1, int(sh.get("measures", 1)))})
	var r := on_road(slot, quest_id)
	if not r.is_empty():
		var v := _vars(slot, r)
		v["want"] = measures_wanted(slot, sid)
		return word("way_on_road" if int(v["want"]) <= 0 else "way_on_road_more", v)
	return word("way_open" if road_to(s, sid) else ("way_far" if roads_open(s) else "way_shut"), {"n": measures_wanted(slot, sid), "town": s.settlement_name(sid), "home": s.settlement_name(here)})


## What the grain for `sid` costs here today, said with the way on the board and by the giver ("" where goods are bartered).
func cost_words(slot: int, sid: int) -> String:
	var s := _s()
	var n := measures_wanted(slot, sid)
	var price: int = s.surfaces.buy_price_for(slot, &"grain")
	if n <= 0:
		return ""
	var share := tithe_share(slot, sid)
	if s.surfaces.exchange != null:
		return word("tithe", {"all": all_wanted(slot, sid), "share": share}) if share > 0 else ""
	return ((word("tithe", {"all": all_wanted(slot, sid), "share": share}) + " ") if share > 0 else "") \
		+ word("cost" if n * price <= s.surfaces.coin_of(slot) else "cost_parts", {"price": price})


## The errand's line in the slot's journal and on the HUD goes with the roads and the cart.
func _reword(slot: int, quest_id: String) -> void:
	var s := _s()
	var e := s.quest_log.get_entry(slot, quest_id)
	if String(e.get("status", "")) == "active":
		s.quest_log.set_objective(slot, quest_id, way_words(slot, quest_id, int(e["settlement_id"]), int(s.slot_locations.get(slot, s.active_settlement_id))))


func reword_all() -> void:
	var s := _s()
	if s.quest_log == null:
		return
	for slot: int in s.quest_log.slot_ids():
		for e: Dictionary in s.quest_log.get_entries(slot, "active"):
			if String(e.get("situation_kind", "")) == "shortage" and String(e.get("quest_id", "")).begins_with("q_"):
				_reword(slot, String(e["quest_id"]))


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0:
		return {}
	var c := carts
	var rs: Array = []
	for r: Dictionary in runs(slot):
		var d := r.duplicate()
		if c != null and String(r["state"]) == "road" and bool(r["hired"]):
			d["s_mm"] = int(c.call(&"driven_mm", int(r["cart"])))
		for k: String in WIDE:
			d[k] = str(int(d[k]))
		rs.append(d)
	return {"schema_version": SCHEMA_VERSION, "next": int(_st(slot)["next"]), "runs": rs}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.carter needs a slot"}
	var si := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].carter is not a Dictionary" % si}
	var dd: Dictionary = d
	_slots.erase(si)
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("runs") is Array):
		return {"ok": false, "error": "PLYR[%d].carter: bad schema" % si}
	var rs: Array = []
	for v: Variant in (dd["runs"] as Array):
		if not (v is Dictionary) or not (String((v as Dictionary).get("state", "")) in STATES) or not (String((v as Dictionary).get("way", "")) in WAYS):
			continue
		var r: Dictionary = v
		var o := {"quest": String(r.get("quest", "")), "way": String(r["way"]), "state": String(r["state"]), "why": String(r.get("why", ""))}
		for k: String in WIDE:
			o[k] = String(r.get(k, "0")).to_int()
		for k: String in ["id", "n", "tithe", "depart", "arrive", "back", "risk", "closed", "more", "pay", "s_mm"]:
			o[k] = int(r.get(k, 0))
		for k: String in ["hired", "looked", "guarded", "lifted", "late", "told", "said"]:
			o[k] = bool(r.get(k, false))
		rs.append(o)
	_slots[si] = {"next": maxi(1, int(dd.get("next", 1))), "runs": rs}
	return {"ok": true, "error": ""}
