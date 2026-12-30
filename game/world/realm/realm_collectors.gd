class_name RealmCollectors
extends RefCounted
## Lane M part 3: the realm felt through people who physically arrive in the valley (GAME_PLAN §1 P3 "every number is
## visible", P5 personal scale, §4.2 cadence). Three arrivals, all read from the Chronicle, none of them a draw of it:
##   a. TITHE     every `politics.tithe_every_days` (the first the morning after a journey starts) a named official of
##                the realm that holds the valley's town (a Chronicle notable of that realm, else a named reeve) walks
##                in from the road facing the realm's capital at `tithe.arrive_minute`, stands by the notice board
##                until `tithe.leave_minute` and asks EACH player slot standing in the town the realm's own rate
##                (Chronicle get_realm_policy tax_rate: greedy rulers and tax directives included) plus
##                `politics.tithe_war_bp` per war, on purse + `tithe.holdings_share_bp` of the deed value of the slot's
##                holdings in that realm, plus arrears. Pay (a small civic deed), plead (relief by rank in the realm,
##                `tithe.plead_relief_bp_by_rank`, once a visit) or refuse (a deed against the realm's ledger
##                standing, a rumour told in the square, the debt carried with a surcharge), by the size of the sum
##                (`refusal_share`). Who has been before him and gave no answer has the due written as arrears when he
##                leaves; who never met him (away, asleep) owes nothing for that visit: the next one asks anew, once.
##                Every number is on the card.
##   b. TOLL      the bridge on the west road has a named bridge-warden. Crossing it once a day costs the toll:
##                `politics.toll_base_cp` raised by the realm's treasury pressure (treasury per head under
##                `toll.treasury_per_head_full`) and by each war, capped at `politics.toll_max_cp`. Sworn and above
##                of the realm, or a lord of a manor in it, are waved through. Told on arrival (journey start) and
##                whenever it changes, on the market page's line and in the journal (rumours), with its reasons.
##   c. REFUGEES  when RealmWatch raises refugees (captured, sacked, besieged, starving place within reach) up to
##                `politics.refugee_walkers_max` NAMED refugees (names from the origin's culture rules) walk in on
##                the road facing where they fled from and stay by the green `refugees.stay_days`; each tells a
##                rumour naming the place and why. While they stay the valley's GDScript market asks
##                `politics.refugee_food_bp` more for food (the Chronicle's prices are not touched).
##   d. TREASURY  pay / plead / refuse reach the realm in the Chronicle (SIM_CONTRACT §20.10): OP_P_TAX through the
##                session's CommandBus for the slot (op `realm_tax`; slot owns actor, client_seq) to
##                Chronicle.submit_tax. Paid cp enter the realm's treasury as cp / politics.tax_cp_per_coin coin (10 cp
##                a coin); a refusal raises the town's unrest (politics.tax_refuse_unrest) and lowers the ruler's and
##                officers' opinion of the slot's person (politics.tax_refuse_opinion). The result card and notice
##                name the treasury and unrest change, read back from the Chronicle (`chronicle` in tithe_act's result).
## Cloud U laws (docs/cloud/u/LAWS.md): the collector comes and the bridge asks a toll only where the realm's laws say
## so (RealmLawBook: `tithes`, `tolls`), each at the ruler's own temper: piety moves the tithe's rate, greed the toll.
## Where no toll stands there is no warden. The law is named on the notice, the card and in the reasons.
## The bodies are RealmArrivalsView's (game/world/realm/realm_arrivals_view.gd): this object only says who is where.
## Strictly per player slot (dues, arrears, tolls); shared state (the visit, the refugees) is one per session. No
## player singleton; no randf: names and picks are RealmRng counter draws keyed by world seed, realm and day.
## GameSession subsystem `realm_collectors` (NOTB, mixed): shared section the visit/refugees, each slot its dues.

const ValleyNames := preload("res://people/valley_names.gd")
const SUB_NAME := "realm_collectors"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const BP := 10000
const VOX_PER_M := 16.0
## Minutes a leaving walker is still listed (walking out) after the end of its stay.
const OUT_MINUTES := 120
const TEXT_REL := "themes/%s/realm/collectors.json"
const TEXT_DEFAULT := "surfacing/realm_collectors.json"
## The valley's arterial roads and the way their far ends lie from the square (x east, z south; ValleyLandscapeBuilder:
## the stone bridge west, the caravan highroad east, the old quarry north).
const ROAD_HEADINGS := {
	"west_bridge_mill": Vector2(-1.0, 0.0),
	"east_caravan_highroad": Vector2(1.0, 0.0),
	"north_quarry_road": Vector2(0.0, -1.0),
}
const TOLL_ROAD := "west_bridge_mill"
## Where the collector stands (in front of ValleyDeeds.NOTICE_BOARD_POS) and where refugees sit (south of the market
## cross, on the green), in valley metres (x, z).
const COLLECTOR_STAND := Vector2(6.5, -20.4)
const GREEN_CENTRE := Vector2(-4.0, -15.5)
const SALT_COLLECTOR := 0x5449_5448     # "TITH"
const SALT_REFUGEE := 0x5245_4655       # "REFU"
const SALT_KEEPER := 0x544F_4C4C        # "TOLL"
## The CommandBus op of a tithe answer (SIM route -> Chronicle.submit_tax, OP_P_TAX).
const TAX_OP := &"realm_tax"
## OP_P_TAX outcomes (chronicle/src/core_tokens.h TaxOutcome).
const TAX_PAID := 0
const TAX_PLEADED := 1
const TAX_REFUSED := 2

## Planted faults (tests): who was away is written down as before; every refusal costs the whole.
static var planted_absent_owes := false
static var planted_whole := false

## The ValleySession, held weakly (its GameSession owns this object).
var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null
var _session_ref: WeakRef = null
## Called (now_ms) after notices were pushed (ValleyClockHooks sets it: the toast bar poll).
var notice_poll: Callable = Callable()

# Shared state (saved).
var anchor_day: int = -1                # the first collector's day; visits every tithe_every_days from it
var visit: Dictionary = {}              # the current or last tithe visit (see _new_visit)
var refugees: Array = []                # groups: {hid, from, place, kind, road, names, sexes, kin, arrive_tick, leave_tick}
var toll_last: Dictionary = {}          # the last toll told: {realm, amount}
var market_bump: Dictionary = {}        # good -> [base_bp, written_bp] (the refugee food bump on the GDScript market)
var log: Array = []                     # newest last: {kind, text, tick, ...}
var last_tick: int = -1
# Per-slot state (saved per slot): slot -> {arrears, refusals, due: {...}, toll_day, toll_owed, paid_total, toll_total}
var slots: Dictionary = {}

var _text: Dictionary = {}
var _ms_bump: Dictionary = {}
var _prev_sink: Callable = Callable()
var last_usec: int = 0
var max_usec: int = 0


func _init(p_session: Object = null) -> void:
	session = p_session
	CommandOps.register(TAX_OP, CommandOps.Route.SIM, ["realm", "paid_cp", "outcome", "settlement"])


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> RealmCollectors:
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	if not (gs is Object) or gs == null:
		return null
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	if cur is RealmCollectors:
		(cur as RealmCollectors).session = p_session
		return cur as RealmCollectors
	var rc := RealmCollectors.new(p_session)
	(gs as Object).call(&"register_subsystem", SUB_NAME, rc)
	return rc


static func of(p_session: Object) -> RealmCollectors:
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	if not (gs is Object) or gs == null:
		return null
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	if cur is RealmCollectors:
		return cur as RealmCollectors
	return register(p_session)


## Hooks to a LivingClock: a day job (the visit's schedule, the toll, the refugees' market) and every Chronicle step
## (the visit opens and closes on the hour, refugees leave).
func bind_clock(clock: Object) -> void:
	if clock == null:
		return
	if clock.has_method(&"add_day_job"):
		clock.call(&"add_day_job", &"realm_collectors", Callable(self, &"on_day"))
	if clock.has_signal(&"chronicle_advanced") and not clock.is_connected(&"chronicle_advanced", _on_advanced):
		clock.connect(&"chronicle_advanced", _on_advanced)


func _on_advanced(_from: int, to_t: int, _days: int) -> void:
	step(to_t)


## A fresh world: forget everything.
func reset() -> void:
	anchor_day = -1
	visit = {}
	refugees.clear()
	toll_last = {}
	market_bump = {}
	log.clear()
	slots.clear()
	last_tick = -1


# ------------------------------------------------------------------ the realm's laws

func _book() -> RealmLawBook:
	return RealmLawBook.of(session)


## Whether the realm's law `tag` stands in the walked town (a bare host without a law book keeps the old custom).
func _stands(tag: String, rid := 0) -> bool:
	var b := _book()
	return b == null or b.stands(tag, rid)


## The law `tag` as it stands: {name, reason, scale_bp...}; {} without one.
func _law(tag: String, rid := 0) -> Dictionary:
	var b := _book()
	return b.law(tag, rid) if b != null else {}


# ------------------------------------------------------------------ the clock

## Journey start (ValleyClockHooks.mount) or a test: the first collector is due the next morning; the toll is told.
func update(journey_start: bool = false) -> Dictionary:
	var now := _now()
	if now < 0:
		return {"ok": false}
	_check_rewind(now)
	_ms_bump.clear()
	if anchor_day < 0:
		anchor_day = now / TICKS_PER_DAY + 1
	var out := {"ok": true, "toll": 0}
	out.toll = _tell_toll(now, journey_start)
	_schedule(now / TICKS_PER_DAY)
	var st := step(now)
	out.merge(st)
	return out


## A journey loaded from a save (ValleyClockHooks.mount, Continue): take up the watch where the save left it WITHOUT
## telling or settling anything (no toll notice, no journal entry, no visit opened or closed). What fell due while
## nobody watched (a visit whose evening has passed) is settled by the clock's next step, in play.
func resume() -> Dictionary:
	var now := _now()
	if now < 0:
		return {"ok": false}
	if anchor_day < 0:
		anchor_day = now / TICKS_PER_DAY + 1     # a save from before the collectors: the first visit comes tomorrow
	if toll_last.is_empty():
		var sh := _slots_here()
		var q0 := toll_quote(sh[0] if not sh.is_empty() else 0)
		toll_last = {"realm": int(q0.realm), "amount": int(q0.amount)}
	if _book() != null:
		_book().apply()                            # the laws hold again; nothing is cried
	last_tick = now
	return {"ok": true, "resumed": true}


## The day job: today's visit (when due), the toll (told when it changed), the refugees' market bump.
func on_day() -> Dictionary:
	var us0 := Time.get_ticks_usec()
	var now := _now()
	if now < 0:
		return {"ok": false}
	_check_rewind(now)
	_ms_bump.clear()
	if anchor_day < 0:
		anchor_day = now / TICKS_PER_DAY
	_schedule(now / TICKS_PER_DAY)
	var out := {"ok": true, "toll": _tell_toll(now, false)}
	out.merge(step(now))
	apply_market()
	last_usec = Time.get_ticks_usec() - us0
	max_usec = maxi(max_usec, last_usec)
	out["usec"] = last_usec
	return out


## The hour: the visit opens (the collector is on the road) and closes (unpaid dues become arrears); refugees leave.
func step(now: int) -> Dictionary:
	last_tick = now
	if _book() != null:
		_book().check(now)
	var out := {"opened": false, "closed": false, "refugees_left": 0}
	if not visit.is_empty():
		if not bool(visit.get("open", false)) and not bool(visit.get("closed", false)) and now >= int(visit.arrive_tick):
			_open_visit(now)
			out.opened = true
		if bool(visit.get("open", false)) and now >= int(visit.leave_tick):
			_close_visit(now)
			out.closed = true
	var gone := 0
	for g: Dictionary in refugees:
		if not bool(g.get("left", false)) and now >= int(g.leave_tick):
			g["left"] = true
			gone += 1
	if gone > 0:
		apply_market()
	refugees = refugees.filter(func(g: Dictionary) -> bool: return now < int(g.leave_tick) + OUT_MINUTES)
	out.refugees_left = gone
	_poll(now)
	return out


func _check_rewind(now: int) -> void:
	if last_tick >= 0 and now < last_tick - TICKS_PER_DAY:
		reset()                                    # an older save without our section: start again


func _now() -> int:
	var s := session
	if s == null or s.get(&"chronicle") == null:
		return -1
	return int((s.get(&"chronicle") as Object).call(&"get_tick"))


# ------------------------------------------------------------------ a. the tithe

func is_visit_day(day: int) -> bool:
	if anchor_day < 0 or day < anchor_day:
		return false
	return (day - anchor_day) % maxi(1, RealmKnobs.i(session, RealmKnobs.TITHE_EVERY_DAYS)) == 0


func _schedule(day: int) -> void:
	if not is_visit_day(day) or int(visit.get("day", -1)) == day or not _stands(RealmLaws.TITHES):
		return
	var tc: Dictionary = _tax_rules()
	var arrive := day * TICKS_PER_DAY + int(tc.get("arrive_minute", 540))
	var leave := day * TICKS_PER_DAY + int(tc.get("leave_minute", 1020))
	var v := _new_visit(day, arrive, leave)
	if not v.is_empty():
		visit = v


## Sends the collector now (the dev console, the photographer, tests): a visit arriving at `now` and staying
## `stay_minutes`. Returns the visit ({} when the town has no realm).
func summon_collector(stay_minutes: int = 480) -> Dictionary:
	var now := _now()
	if now < 0:
		return {}
	var v := _new_visit(now / TICKS_PER_DAY, now, now + maxi(60, stay_minutes))
	if v.is_empty():
		return {}
	v["summoned"] = true
	visit = v
	_ms_bump.clear()
	step(now)
	return visit


func _new_visit(day: int, arrive: int, leave: int) -> Dictionary:
	var w := _world()
	var sid := _valley_sid()
	var rid := int((w.setl.get(sid, {}) as Dictionary).get("owner", 0))
	if rid == 0 or not w.realms.has(rid):
		return {}
	var r: Dictionary = w.realms[rid]
	var pol := _policy(rid)
	var base_bp := clampi(int(round(float(pol.get("tax_rate", 0.02)) * float(BP))), 0, 5000)
	var law := _law(RealmLaws.TITHES)
	var law_bp := base_bp * (int(law.get("scale_bp", BP)) - BP) / BP      # the ruler's piety, on the realm's own rate
	var wars := int(r.get("wars", 0))
	var war_bp := wars * maxi(0, RealmKnobs.i(session, RealmKnobs.TITHE_WAR_BP))
	var enemies: Array = []
	for e_v: Variant in Array(r.get("enemies", PackedInt64Array())):
		enemies.append(String((w.realms.get(int(e_v), {}) as Dictionary).get("name", "the enemy")))
	var off := _pick_official(rid, day)
	var road := _road_towards(w, sid, int(r.get("capital", 0)))
	return {"day": day, "realm": rid, "realm_name": String(r.get("name", "the realm")), "settlement": sid,
		"collector": String(off.name), "collector_id": int(off.id), "collector_role": String(off.role),
		"road": road, "arrive_tick": arrive, "leave_tick": leave, "base_bp": base_bp, "law_bp": law_bp, "war_bp": war_bp,
		"law": String(law.get("name", "")), "law_reason": String(law.get("reason", "")),
		"rate_bp": clampi(base_bp + law_bp + war_bp, 0, 5000), "wars": wars, "enemies": enemies,
		"treasury": float(pol.get("treasury", r.get("treasury", 0.0))), "ruler": String(r.get("leader_name", "")),
		"open": false, "closed": false}


## A notable of the realm (an official first), picked by a counter draw on (world seed, realm, day); else a reeve
## with a name from the town's culture.
func _pick_official(rid: int, day: int) -> Dictionary:
	var tc: Dictionary = _tax_rules()
	var roles: Array = tc.get("official_roles", ["official"])
	var ch: Object = session.get(&"chronicle")
	var pool: Array = []
	var leader := 0
	for r_v: Variant in ch.call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == rid:
			leader = int((r_v as Dictionary).get("leader", 0))
	if ch.has_method(&"get_notables"):
		for role: Variant in roles:
			for p_v: Variant in ch.call(&"get_notables", 512):
				var p: Dictionary = p_v
				if int(p.get("liege", 0)) == rid and int(p.get("id", 0)) != leader and String(p.get("role", "")) == String(role):
					pool.append(p)
			if not pool.is_empty():
				break
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	if not pool.is_empty():
		var k := RealmRng.draw_int_range(_seed(), rid, RealmRng.STREAM_GEN_NAME, day ^ SALT_COLLECTOR, 0, 0, pool.size() - 1)
		var p2: Dictionary = pool[k]
		return {"name": String(p2.get("name", "")), "id": int(p2.get("id", 0)), "role": String(p2.get("role", ""))}
	var cul := String(session.call(&"settlement_culture", _valley_sid())) if session.has_method(&"settlement_culture") else "hearthfolk"
	var ent := (rid & 0xFFFFFF) * 977 + day
	var nm := "%s %s %s" % [String(tc.get("fallback_title", "Reeve")), _free_given(cul, "given_m", _seed() ^ SALT_COLLECTOR, ent, []),
		SettlementPeople._name(cul, "family", _seed() ^ SALT_COLLECTOR, ent + 50000)]
	return {"name": nm, "id": 0, "role": "reeve"}


func _open_visit(now: int) -> void:
	visit["open"] = true
	var vars := _visit_vars()
	var key := "tithe_coming_war" if int(visit.wars) > 0 else "tithe_coming"
	var text := _fill(_line(key), vars)
	_post_board("tithe|%d" % int(visit.day), _fill(_title("tithe_coming"), vars), text, now)
	for slot: int in _slots_here():
		assess(slot)
		_notify(slot, "event.TaxCollector", text, now, 0.75)
	_log("tithe_open", text, now, {"realm": int(visit.realm), "collector": String(visit.collector), "rate_bp": int(visit.rate_bp)})


func _close_visit(now: int) -> void:
	visit["open"] = false
	visit["closed"] = true
	for slot: int in slots.keys():
		var st: Dictionary = slots[slot]
		var due: Dictionary = st.get("due", {})
		if due.is_empty() or int(due.get("day", -1)) != int(visit.day) or String(due.get("outcome", "")) != "":
			continue
		var left := int(due.get("amount", 0))
		due["outcome"] = "absent"
		if not bool(due.get("met", false)) and not planted_absent_owes:
			st["arrears"] = int(due.get("arrears", 0))          # what he owed before stands as it stood; nobody asked him today
			continue
		if left <= 0:
			continue
		st["arrears"] = left
		var text := _fill(_line("tithe_left_unpaid"), _visit_vars({"amount": left}))
		_notify(slot, "event.TaxCollector", text, now, 0.6)
		_journal(slot, "tithe_absent_%d" % int(visit.day), text, now)
	_log("tithe_close", "%s left the valley." % String(visit.collector), now, {})


## The slot's due at this visit (assessed once, when the collector arrives or the slot first meets him):
## {day, purse, holdings, holdings_value, base, rate_bp, base_bp, war_bp, arrears, arrears_with, amount, relief, outcome}.
func assess(slot: int) -> Dictionary:
	if visit.is_empty():
		return {}
	var st := _st(slot)
	var due: Dictionary = st.get("due", {})
	if int(due.get("day", -1)) == int(visit.day):
		return due
	var tc: Dictionary = _tax_rules()
	var purse := maxi(0, _purse(slot))
	var hv := _holdings_value(slot, int(visit.realm))
	var hshare := int(tc.get("holdings_share_bp", 1000))
	var holdings := hv * hshare / BP
	var base := purse + holdings
	var rate := int(visit.rate_bp)
	var tax := (base * rate + BP - 1) / BP if base > 0 and rate > 0 else 0
	var arrears := int(st.get("arrears", 0))
	var arrears_with := arrears + arrears * int(tc.get("arrears_surcharge_bp", 2500)) / BP
	due = {"day": int(visit.day), "purse": purse, "holdings_value": hv, "holdings": holdings, "base": base,
		"rate_bp": rate, "base_bp": int(visit.base_bp), "war_bp": int(visit.war_bp), "tax": tax, "arrears": arrears,
		"arrears_with": arrears_with, "amount": tax + arrears_with, "relief": 0, "pleaded": false, "paid": 0, "outcome": ""}
	st["arrears"] = 0
	st["due"] = due
	return due


## The collector's own numbers and words out of the theme's table.
func _tax_rules() -> Dictionary:
	return _texts().get("tithe", {}) as Dictionary


## How much of a refusal's price (the town's unrest, the ruler's and officers' opinion) `amount` copper costs, in 1/10000:
## the whole from `refuse_whole_cp` on; a refuser of old pays for each time before as well.
func refusal_share(slot: int, amount: int) -> int:
	if planted_whole:
		return BP
	var whole := maxi(1, int(_tax_rules().get("refuse_whole_cp", 50)))
	return clampi(amount * BP / whole * (1 + int(_st(slot).get("refusals", 0))), 100, BP)


## What a refusal would cost `slot` now, in words for the card.
func refusal_hint(slot: int) -> String:
	var amount := int(assess(slot).get("amount", 0))
	var full := int(_tax_state(slot, int(visit.get("realm", 0)), int(visit.get("settlement", 0))).get("refuse_opinion", 0))
	return _fill(_line("collector_refusal_hint"), _visit_vars({"amount": amount, "opinion": maxi(1, full * refusal_share(slot, amount) / BP)}))


## Whether the collector is in the valley now (between his arrival and leaving).
func collector_here() -> bool:
	return bool(visit.get("open", false))


## The card for `slot` at the board: {title, subtitle, body, facts, choices} (InteractionCard spec).
func tithe_card(slot: int) -> Dictionary:
	if not collector_here():
		return {"title": "The notice board", "body": _line("tithe_gone"), "facts": [], "choices": [{"id": "leave", "text": "Leave", "enabled": true}]}
	var due := assess(slot)
	due["met"] = true
	var vars := _visit_vars(_due_vars(slot, due))
	var war := int(visit.wars) > 0
	var facts: Array[Dictionary] = [
		{"k": "Realm", "v": String(visit.realm_name)},
		{"k": "Rate", "v": "%s%s" % [_pct(int(visit.rate_bp)), (" (%s + %s war)" % [_pct(int(visit.base_bp) + int(visit.get("law_bp", 0))), _pct(int(visit.war_bp))]) if war else ""]},
		{"k": "Assessed on", "v": "purse %d cp + holdings %d cp (%s of %d cp in deeds)" % [int(due.purse), int(due.holdings),
			_pct(int(_tax_rules().get("holdings_share_bp", 1000))), int(due.holdings_value)]},
		{"k": "Tax", "v": "%d cp" % int(due.tax)},
	]
	if int(due.arrears) > 0:
		facts.append({"k": "Arrears", "v": "%d cp + %d cp surcharge" % [int(due.arrears), int(due.arrears_with) - int(due.arrears)]})
	if String(visit.get("law_reason", "")) != "":
		facts.append({"k": _line("law_fact"), "v": _fill(_line("law_fact_v"), {"law": String(visit.law), "reason": String(visit.law_reason)})})
	if int(due.relief) > 0:
		facts.append({"k": "Relief", "v": "-%d cp" % int(due.relief)})
	facts.append({"k": "Owed now", "v": "%d cp" % int(due.amount)})
	if war:
		facts.append({"k": "Why higher", "v": "%s is at war with %s: +%s per war" % [String(visit.realm_name), _join(visit.enemies),
			_pct(maxi(0, RealmKnobs.i(session, RealmKnobs.TITHE_WAR_BP)))]})
	var done := String(due.get("outcome", "")) in ["paid", "refused"]
	var rk := _rank_of(slot, int(visit.realm))
	var relief_bp := _relief_bp(int(rk.get("rank_index", 0)))
	return {
		"title": _fill(_title("tithe_card"), vars),
		"subtitle": "Roll of %s · %s" % [String(visit.realm_name), _ChronicleFmt.format_calendar_tick(int(visit.arrive_tick))],
		"body": _fill(_line("tithe_body_war" if war else "tithe_body"), vars) if not done else _outcome_text(slot, due),
		"facts": facts,
		"choices": [
			{"id": "pay", "text": "Pay %d cp" % int(due.amount), "hint": "Your purse holds %d cp" % maxi(0, _purse(slot)), "enabled": not done and int(due.amount) > 0},
			{"id": "plead", "text": "Plead for relief", "hint": "%s of %s: %s off" % [RankPrivileges.rank_label(int(rk.get("rank_index", 0))),
				String(visit.realm_name), _pct(relief_bp)] if relief_bp > 0 else "Relief is for the realm's own (Initiate and above)",
				"enabled": not done and not bool(due.pleaded) and int(due.amount) > 0},
			{"id": "refuse", "text": "Refuse", "hint": refusal_hint(slot), "enabled": not done and int(due.amount) > 0},
			{"id": "leave", "text": _line("collector_silent"), "hint": _fill(_line("collector_silent_hint"), vars), "enabled": true} if not done and int(due.amount) > 0 \
				else {"id": "leave", "text": "Step away", "hint": "He stays until evening", "enabled": true},
		],
		"show_hints": true,
		"realm_material": "manuscript",
	}


func _outcome_text(_slot: int, due: Dictionary) -> String:
	return String(due.get("text", _line("tithe_nothing")))


## Pay, plead or refuse. {ok, outcome, text, amount, purse, deed} or {ok: false, reason_text}.
func tithe_act(slot: int, choice: String) -> Dictionary:
	if not collector_here():
		return {"ok": false, "reason_text": _line("tithe_gone")}
	var due := assess(slot)
	if String(due.get("outcome", "")) in ["paid", "refused"]:
		return {"ok": false, "reason_text": String(due.get("text", ""))}
	var now := _now()
	var st := _st(slot)
	var tc: Dictionary = _tax_rules()
	var amount := int(due.amount)
	match choice:
		"pay":
			var purse := maxi(0, _purse(slot))
			var take := mini(purse, amount)
			if take > 0 and not _purse_move(slot, -take):
				return {"ok": false, "reason_text": "Your purse will not open."}
			var left := amount - take
			var text := ""
			if left > 0:
				st["arrears"] = left
				text = _fill(_line("tithe_paid_short"), _visit_vars({"amount": amount, "purse": take, "left": left}))
			else:
				text = _fill(_line("tithe_paid"), _visit_vars({"amount": amount}))
			var chron := {}
			if take > 0:
				chron = submit_tax(slot, TAX_PLEADED if int(due.relief) > 0 else TAX_PAID, take)
				var eff := effect_text(chron)
				if eff != "":
					text += " " + eff
			due["paid"] = take
			due["amount"] = left
			due["outcome"] = "paid"
			due["text"] = text
			due["chronicle"] = chron
			st["paid_total"] = int(st.get("paid_total", 0)) + take
			var deed := _deed(slot, String(tc.get("pay_deed", "civic_service")), float(tc.get("pay_deed_magnitude", 0.25)))
			_journal(slot, "tithe_paid_%d" % int(visit.day), _fill(_rumour_line("tithe_paid"), _visit_vars({"war_note": _rumour_line("tithe_war_note") if int(visit.wars) > 0 else ""})), now)
			_log("tithe_paid", text, now, {"slot": slot, "amount": take, "left": left, "treasury_delta": float(chron.get("treasury_delta", 0.0))})
			if bool(chron.get("ok", false)):
				_notify(slot, "event.TaxCollector", text, now, 0.5)
				_poll(now)
			return {"ok": true, "outcome": "paid", "text": text, "amount": take, "left": left, "purse": _purse(slot), "deed": deed,
				"chronicle": chron}
		"plead":
			if bool(due.pleaded):
				return {"ok": false, "reason_text": _fill(_line("tithe_plead_again"), _visit_vars())}
			due["pleaded"] = true
			var rk := _rank_of(slot, int(visit.realm))
			var ri := int(rk.get("rank_index", 0))
			var rbp := _relief_bp(ri)
			if rbp <= 0:
				var no := _fill(_line("tithe_plead_no"), _visit_vars())
				_log("tithe_plead_no", no, now, {"slot": slot})
				return {"ok": true, "outcome": "plead_refused", "text": no, "relief": 0, "amount": amount, "rank": ri}
			var relief := (amount * rbp + BP - 1) / BP
			due["relief"] = int(due.relief) + relief
			due["amount"] = amount - relief
			var ok := _fill(_line("tithe_plead_ok"), _visit_vars({"rank": RankPrivileges.rank_label(ri), "relief": "%d cp" % relief, "amount": amount - relief}))
			if int(due.amount) <= 0:
				due["outcome"] = "paid"
				due["text"] = ok
			_log("tithe_plead", ok, now, {"slot": slot, "relief": relief, "rank": ri})
			return {"ok": true, "outcome": "relief", "text": ok, "relief": relief, "amount": int(due.amount), "rank": ri}
		"refuse":
			var n := int(st.get("refusals", 0))
			var share := refusal_share(slot, amount)
			st["refusals"] = n + 1
			st["arrears"] = amount
			due["outcome"] = "refused"
			var text2 := _fill(_line("tithe_refused"), _visit_vars({"amount": amount}))
			var chron2 := submit_tax(slot, TAX_REFUSED, share)
			var eff2 := effect_text(chron2)
			if eff2 != "":
				text2 += " " + eff2
			due["text"] = text2
			due["chronicle"] = chron2
			var kind := String(tc.get("refuse_deed_again", "Threaten")) if n > 0 else String(tc.get("refuse_deed", "Trespass"))
			var deed2 := _deed(slot, kind, clampf((1.0 + 0.5 * float(n)) * float(share) / float(BP), 0.1, 5.0))
			var rum := _fill(_rumour_line("tithe_refused"), _visit_vars({"player": _player_name(slot)}))
			for s2: int in _slots_here():
				_rumour(s2, "tithe_refused_%d_%d" % [int(visit.day), slot], rum, now)
				if s2 != slot:
					_notify(s2, "event.TaxCollector", rum, now, 0.5)
			_journal(slot, "tithe_refused_self_%d" % int(visit.day), text2, now)
			_log("tithe_refused", text2, now, {"slot": slot, "amount": amount, "deed": kind,
				"unrest_delta": float(chron2.get("unrest_after", 0.0)) - float(chron2.get("unrest_before", 0.0))})
			if bool(chron2.get("ok", false)):
				_notify(slot, "event.TaxCollector", text2, now, 0.6)
			_poll(now)
			return {"ok": true, "outcome": "refused", "text": text2, "amount": amount, "share_bp": share, "deed": deed2, "deed_kind": kind, "chronicle": chron2}
	return {"ok": false, "reason_text": ""}


# ------------------------------------------------------------------ d. the treasury (OP_P_TAX)

## The Chronicle person of `slot` (0 if the slot has not joined the Chronicle).
func person_of(slot: int) -> int:
	var ch: Object = session.get(&"chronicle") if session != null else null
	if ch == null:
		return 0
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	return 0


func _chronicle_seq(slot: int) -> int:
	var ch: Object = session.get(&"chronicle")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			return int(row.get("last_client_seq", 0)) + 1
	return 1


## What the Chronicle says about the realm, the town and the slot's standing now (for the before/after of a tithe).
func _tax_state(slot: int, rid: int, sid: int) -> Dictionary:
	var ch: Object = session.get(&"chronicle")
	var out := {"treasury": float(_policy(rid).get("treasury", 0.0)), "unrest": 0.0, "regard": 0, "officers_regard": 0}
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary and int((s_v as Dictionary).get("id", 0)) == sid:
			out["unrest"] = float((s_v as Dictionary).get("unrest", 0.0))
			out["town"] = String((s_v as Dictionary).get("name", ""))
			break
	if ch.has_method(&"realm_standing"):
		var st: Dictionary = ch.call(&"realm_standing", rid, person_of(slot))
		out["regard"] = int(st.get("ruler", 0))
		out["officers_regard"] = int(st.get("officers_mean", 0))
		out["cp_per_coin"] = int(st.get("cp_per_coin", 10))
		out["refuse_opinion"] = int(st.get("refuse_opinion", 0))
	return out


## Sends the slot's answer to the collector to the Chronicle (OP_P_TAX): through the session's CommandBus when the
## slot is on it (else straight to the Chronicle, a bare host), then runs the Chronicle on until P0 has taken it (the
## slot's client_seq moves; at most an hour, as RealmBattle). `paid_cp` of a refusal is its share (`refusal_share`). Returns {ok, reason, outcome, paid_cp, realm,
## settlement, treasury_before/after/delta (coin), unrest_before/after (0..1), regard_before/after (the ruler's
## opinion of the slot's person), officers_before/after (the officers' mean), cp_per_coin, town}.
func submit_tax(slot: int, outcome: int, paid_cp: int) -> Dictionary:
	var ch: Object = session.get(&"chronicle") if session != null else null
	var rid := int(visit.get("realm", 0))
	var sid := int(visit.get("settlement", _valley_sid()))
	var out := {"ok": false, "reason": "", "outcome": outcome, "paid_cp": paid_cp, "realm": rid, "settlement": sid}
	if ch == null or not ch.has_method(&"submit_tax"):
		out.reason = "no_binding"
		return out
	if person_of(slot) == 0:
		out.reason = "no_slot"
		return out
	var before := _tax_state(slot, rid, sid)
	var rej0: int = (ch.call(&"tax_rejections", 0) as Array).size()
	var seq0 := _chronicle_seq(slot)
	var args := {"realm": rid, "paid_cp": paid_cp, "outcome": outcome, "settlement": sid}
	var gs: Object = session.get(&"game_session") as Object
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	var bus_slots: PlayerSlots = bus.slots if bus != null else null
	if bus != null and bus_slots != null and bus_slots.is_active(slot):
		var bseq := int(bus_slots.row(slot).get("last_client_seq", 0)) + 1
		# The SIM sink is ours only while this command is flushed (other ops go where they went before): no chain left.
		_prev_sink = bus.sim_sink
		bus.sim_sink = _on_sim_command
		var err := bus.submit(GameCommand.make(bus_slots.person_of(slot), TAX_OP, args, slot, bseq))
		if err == "":
			bus.flush()
		bus.sim_sink = _prev_sink
		_prev_sink = Callable()
		if err != "":
			out.reason = err
			return out
	else:
		_tax_to_chronicle(slot, args)
	var t0 := int(ch.call(&"get_tick"))
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if _chronicle_seq(slot) > seq0 or (ch.call(&"tax_rejections", 0) as Array).size() > rej0:
			break
	var rej: Array = ch.call(&"tax_rejections", 0)
	if rej.size() > rej0:
		out.reason = String((rej.back() as Dictionary).get("reason", "rejected"))
		return out
	if _chronicle_seq(slot) <= seq0:
		out.reason = "pending"
		return out
	var after := _tax_state(slot, rid, sid)
	out.merge({"ok": true, "treasury_before": float(before.treasury), "treasury_after": float(after.treasury),
		"treasury_delta": float(after.treasury) - float(before.treasury), "unrest_before": float(before.unrest),
		"unrest_after": float(after.unrest), "regard_before": int(before.regard), "regard_after": int(after.regard),
		"officers_before": int(before.officers_regard), "officers_after": int(after.officers_regard),
		"cp_per_coin": int(after.get("cp_per_coin", 10)), "town": String(after.get("town", ""))}, true)
	return out


## The line naming what the Chronicle did with the answer ("" when it did not reach it).
func effect_text(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return ""
	if int(r.get("outcome", TAX_PAID)) == TAX_REFUSED:
		var seen := roundi(float(r.unrest_before) * 100.0) != roundi(float(r.unrest_after) * 100.0)
		return _fill(_line("tithe_effect_refused" if seen else "tithe_effect_refused_small"), _visit_vars({
			"town": session.call(&"settlement_name", int(r.settlement)) if session.has_method(&"settlement_name") else String(r.get("town", "")),
			"unrest_before": "%d%%" % int(round(float(r.unrest_before) * 100.0)),
			"unrest_after": "%d%%" % int(round(float(r.unrest_after) * 100.0)),
			"opinion": int(r.regard_before) - int(r.regard_after),
			"regard": "%+d" % int(r.regard_after)}))
	var coin := float(r.treasury_delta)
	var tenths := absf(coin) < 10.0                    # a small payment shows in tenths of a coin, or it would not show
	return _fill(_line("tithe_effect_paid"), _visit_vars({
		"coin": ("%.1f" % coin) if tenths else ("%d" % int(round(coin))),
		"treasury_before": _coin(float(r.treasury_before), tenths), "treasury_after": _coin(float(r.treasury_after), tenths)}))


static func _coin(v: float, tenths: bool) -> String:
	if not tenths:
		return _num(int(floor(v)))
	var t := int(floor(v * 10.0 + 0.0001))
	return "%s.%d" % [_num(t / 10), t % 10]


func _on_sim_command(cmd: GameCommand) -> void:
	if cmd.op == TAX_OP:
		_tax_to_chronicle(cmd.slot, cmd.args)
		return
	if _prev_sink.is_valid():
		_prev_sink.call(cmd)


func _tax_to_chronicle(slot: int, args: Dictionary) -> void:
	var ch: Object = session.get(&"chronicle")
	ch.call(&"submit_tax", person_of(slot), slot, int(args.get("realm", 0)), int(args.get("paid_cp", 0)),
		int(args.get("outcome", 0)), int(args.get("settlement", 0)), _chronicle_seq(slot))


func _relief_bp(rank_index: int) -> int:
	var tab: Array = _tax_rules().get("plead_relief_bp_by_rank", [0])
	return int(tab[clampi(rank_index, 0, tab.size() - 1)]) if not tab.is_empty() else 0


func _visit_vars(extra: Dictionary = {}) -> Dictionary:
	var v := {"realm": String(visit.get("realm_name", "the realm")), "collector": String(visit.get("collector", "the collector")),
		"road": _road_name(String(visit.get("road", ""))), "rate": _share(int(visit.get("rate_bp", 0))),
		"law": String(visit.get("law", "")) if String(visit.get("law", "")) != "" else _line("law_unnamed"),
		"base_rate": _pct(int(visit.get("base_bp", 0)) + int(visit.get("law_bp", 0))).trim_suffix("%"), "war_rate": _pct(int(visit.get("war_bp", 0))).trim_suffix("%"),
		"enemies": _join(visit.get("enemies", []) as Array), "war_note": ""}
	v.merge(extra, true)
	return v


func _due_vars(slot: int, due: Dictionary) -> Dictionary:
	return {"player": _player_name(slot), "purse": int(due.get("purse", 0)), "holdings": int(due.get("holdings", 0)),
		"amount": int(due.get("amount", 0))}


# ------------------------------------------------------------------ b. the toll

## Today's toll for `slot` at the bridge: {realm, realm_name, amount, base, pressure_bp, war_bp, treasury, pop, why,
## waived, waive}. amount 0 and realm 0 when the town has no realm.
## `at_border`: the realm a border post stands for (cloud CT, BorderDesk) in place of the one that holds the bridge: its own law, and
## its true rate of tax moves the toll (`tax_bp`; the bridge's sum is as it was).
func toll_quote(slot: int, at_border := 0) -> Dictionary:
	var w := _world()
	var sid := _valley_sid()
	var rid := at_border if at_border != 0 else int((w.setl.get(sid, {}) as Dictionary).get("owner", 0))
	var out := {"realm": rid, "amount": 0, "base": 0, "pressure_bp": 0, "war_bp": 0, "why": "", "waived": false, "waive": "",
		"stands": _stands("tolls", at_border), "law": "", "law_bp": 0, "tax_bp": 0, "tax_rate": 0.0, "keeper": keeper_name(), "bridge": _bridge_name()}
	if rid == 0 or not w.realms.has(rid):
		return out
	var r: Dictionary = w.realms[rid]
	if not bool(out.stands):
		out["realm_name"] = String(r.get("name", "the realm"))
		return out                                 # no such law here: the bridge is free and nobody keeps it
	var law := _law("tolls", at_border)
	var law_bp := int(law.get("scale_bp", BP)) - BP       # the ruler's greed
	var tc: Dictionary = _texts().get("toll", {})
	var pol := _policy(rid)
	var treasury := float(pol.get("treasury", r.get("treasury", 0.0)))
	var pop := maxi(1, int(r.get("population", 1)))
	var full := maxf(0.0001, float(tc.get("treasury_per_head_full", 2.0)))
	var tph := treasury / float(pop)
	var pressure_bp := int(round(clampf((full - tph) / full, 0.0, 1.0) * float(int(tc.get("pressure_max_bp", BP)))))
	var wars := int(r.get("wars", 0))
	var war_bp := wars * int(tc.get("war_bp", 5000))
	var base := maxi(0, RealmKnobs.i(session, RealmKnobs.TOLL_BASE_CP))
	var rate := float(pol.get("tax_rate", FAIR_TAX))
	var tax_bp := clampi(roundi((rate - FAIR_TAX) / FAIR_TAX * float(BP)), -BP / 2, BP) if at_border != 0 else 0
	var amount := clampi(int(round(float(base) * float(BP + pressure_bp + war_bp + law_bp + tax_bp) / float(BP))), 0, maxi(0, RealmKnobs.i(session, RealmKnobs.TOLL_MAX_CP)))
	var enemies: Array = []
	for e_v: Variant in Array(r.get("enemies", PackedInt64Array())):
		enemies.append(String((w.realms.get(int(e_v), {}) as Dictionary).get("name", "the enemy")))
	var rname := String(r.get("name", "the realm"))
	var parts: Array = [_sub(_line("toll_why_base"), {"base": base})]
	if law_bp != 0:
		parts.append(_sub(_line("toll_why_more" if law_bp > 0 else "toll_why_less"), {"ruler": String(r.get("leader_name", "")), "greed": _pct(absi(law_bp))}))
	if pressure_bp > 0:
		parts.append(_sub(_line("toll_why_treasury"), {"realm": rname, "treasury": _num(int(round(treasury))), "pop": _num(pop), "pressure": _pct(pressure_bp)}))
	if war_bp > 0:
		parts.append(_sub(_line("toll_why_war"), {"enemies": _join(enemies), "war": _pct(war_bp)}))
	out.merge({"law": String(law.get("name", "")) if not law.is_empty() else _line("law_unnamed"), "law_bp": law_bp, "law_reason": String(law.get("reason", "")),
		"realm_name": rname, "amount": amount, "base": base, "pressure_bp": pressure_bp, "war_bp": war_bp, "tax_bp": tax_bp, "tax_rate": rate,
		"treasury": treasury, "pop": pop, "wars": wars, "enemies": enemies, "why": "; ".join(PackedStringArray(parts))}, true)
	var waive := _waiver(slot, rid, rname)
	out["waived"] = waive != ""
	out["waive"] = waive
	return out


## Why the slot is waved through ("" when it pays): Sworn and above of the realm, or the lord of a manor in it.
func _waiver(slot: int, rid: int, rname: String) -> String:
	var tc: Dictionary = _texts().get("toll", {})
	var rk := _rank_of(slot, rid)
	var ri := int(rk.get("rank_index", 0))
	if not rk.is_empty() and ri >= int(tc.get("waive_rank", 2)):
		return _fill(_line("waive_rank"), {"rank": RankPrivileges.rank_label(ri), "realm": rname})
	var mn: Variant = ValleyManor.of(session) if session != null else null
	if mn is ValleyManor and (mn as ValleyManor).sim != null:
		var m := mn as ValleyManor
		for eid: int in m.estates_of(slot):
			var e: Dictionary = m.sim.estates[eid]
			if int(e.get("chronicle_realm_id", 0)) == rid:
				return _fill(_line("waive_manor"), {"estate": String(e.get("name", "a manor"))})
	if session != null and TownCourt.letter(session, slot, rid, _now() / TICKS_PER_DAY) > 0:      # cloud CT: safe conduct from that realm's court
		return TownCourt.word("waive")
	return ""


## The slot crosses the bridge: once a day it pays (or is waved through, or owes). {ok, outcome, amount, text} or
## {ok: false} when it already passed today.
func pass_toll(slot: int) -> Dictionary:
	var now := _now()
	if now < 0:
		return {"ok": false}
	var st := _st(slot)
	var day := now / TICKS_PER_DAY
	if int(st.get("toll_day", -1)) == day:
		return {"ok": false, "outcome": "passed_today"}
	var q := toll_quote(slot)
	if int(q.realm) == 0 or not bool(q.stands):
		return {"ok": false, "outcome": "no_realm" if int(q.realm) == 0 else "no_law"}
	st["toll_day"] = day
	var due := toll_due(slot, q)                   # today's, and what was written against the slot before
	var vars := {"law": String(q.law), "keeper": String(q.keeper), "bridge": String(q.bridge), "amount": due, "realm": String(q.realm_name),
		"why": String(q.why), "waive": String(q.waive)}
	var outcome := "paid"
	var text := ""
	if bool(q.waived):
		outcome = "waived"
		text = _fill(_line("toll_waived"), vars)
	elif due <= 0:
		outcome = "free"
	elif maxi(0, _purse(slot)) >= due and _purse_move(slot, -due):
		text = _fill(_line("toll_paid"), vars)
		st["toll_total"] = int(st.get("toll_total", 0)) + due
		st["toll_owed"] = 0
	else:
		outcome = "owed"
		st["toll_owed"] = due
		text = _fill(_line("toll_short"), vars)
	if text != "":
		_ms_bump.clear()
		_notify(slot, "event.Toll", text, now, 0.5)
		_journal(slot, "toll_%d" % day, text, now)
		_poll(now)
	_log("toll_" + outcome, text, now, {"slot": slot, "amount": due})
	return {"ok": true, "outcome": outcome, "amount": due, "text": text, "quote": q}


## What the warden asks of `slot` now: today's toll and what is owed from refusals and empty purses (0: waved through).
func toll_due(slot: int, q: Dictionary = {}) -> int:
	if q.is_empty():
		q = toll_quote(slot)
	if bool(q.waived) or not bool(q.stands) or int(q.realm) == 0:
		return 0
	return int(q.amount) + int(_st(slot).get("toll_owed", 0))


## Whether the warden has a question for `slot` today.
func toll_asks(slot: int) -> bool:
	var now := _now()
	return now >= 0 and int(_st(slot).get("toll_day", -1)) != now / TICKS_PER_DAY and toll_due(slot) > 0


## G075: the slot refuses the toll, by word or (`walked`) by walking on without one. It crosses; the sum stays owed, the
## realm's ledger has the deed (a graver one the second time), the square talks. {ok, outcome, amount, text, deed_kind}.
func refuse_toll(slot: int, walked := false) -> Dictionary:
	if not toll_asks(slot):
		return {"ok": false, "outcome": "not_asked"}
	var now := _now()
	var st := _st(slot)
	var q := toll_quote(slot)
	var due := toll_due(slot, q)
	var n := int(st.get("toll_refusals", 0))
	st["toll_day"] = now / TICKS_PER_DAY
	st["toll_owed"] = due
	st["toll_refusals"] = n + 1
	var tc: Dictionary = _texts().get("toll", {})
	var kind := String(tc.get("refuse_deed_again" if n > 0 else "refuse_deed", "Trespass"))
	var deed := _deed_in(int(q.realm), slot, kind, float(tc.get("refuse_deed_magnitude", 0.4)))
	var vars := {"law": String(q.law), "keeper": String(q.keeper), "amount": due, "realm": String(q.realm_name), "player": _player_name(slot)}
	var text := _fill(_line("toll_walked" if walked else "toll_refused"), vars)
	_ms_bump.clear()
	_notify(slot, "event.Toll", text, now, 0.6)
	_journal(slot, "toll_refused_%d" % (now / TICKS_PER_DAY), text, now)
	for s2: int in _slots_here():
		if s2 != slot:
			_rumour(s2, "toll_refused_%d_%d" % [now / TICKS_PER_DAY, slot], _fill(_rumour_line("toll_refused"), vars), now)
	_log("toll_refused", text, now, {"slot": slot, "amount": due, "deed": kind, "walked": walked})
	_poll(now)
	return {"ok": true, "outcome": "refused", "amount": due, "text": text, "deed": deed, "deed_kind": kind}


# ------------------------------------------------------------------ b2. the border posts (cloud CT, docs/cloud/ct/REALM.md)

## What a ruler who is neither greedy nor kind takes (TownWorld.HARD_TAX says when people complain).
const FAIR_TAX := 0.02


func _border(slot: int) -> Dictionary:
	return _st(slot).get_or_add("border", {"passed": {}, "asked": {}, "owed": {}}) as Dictionary


## Whether `slot` has settled at `post` today, and whether the guard has already answered his talk today.
func border_passed(slot: int, post: String) -> bool:
	return int((_border(slot)["passed"] as Dictionary).get(post, -1)) == _now() / TICKS_PER_DAY


func border_asked(slot: int, post: String) -> bool:
	return int((_border(slot)["asked"] as Dictionary).get(post, -1)) == _now() / TICKS_PER_DAY


func border_owed(slot: int, rid: int) -> int:
	return int((_border(slot)["owed"] as Dictionary).get(str(rid), 0))


## What the guard of a post before the land of `rid` asks of `slot`: today's toll and what is written against him there.
func border_due(slot: int, rid: int, q: Dictionary = {}) -> int:
	if q.is_empty():
		q = toll_quote(slot, rid)
	return 0 if bool(q.waived) or not bool(q.stands) or int(q.amount) <= 0 else int(q.amount) + border_owed(slot, rid)


## The day's leave to pass, by coin (`due` from the one purse) or by word (0). False when the purse is short.
func border_pass(slot: int, post: String, rid: int, due: int) -> bool:
	if due > 0 and (maxi(0, _purse(slot)) < due or not _purse_move(slot, -due)):
		return false
	var b := _border(slot)
	var day := _now() / TICKS_PER_DAY
	for part: String in ["passed", "asked"]:                       # only today's are of any use
		for k: String in (b[part] as Dictionary).keys():
			if int(b[part][k]) != day:
				(b[part] as Dictionary).erase(k)
	b["passed"][post] = day
	if due > 0:
		(b["owed"] as Dictionary).erase(str(rid))
		_st(slot)["toll_total"] = int(_st(slot).get("toll_total", 0)) + due
	_log("border_paid" if due > 0 else "border_let_by", post, _now(), {"slot": slot, "amount": due, "realm": rid})
	return true


func border_heard(slot: int, post: String) -> void:
	_border(slot)["asked"][post] = _now() / TICKS_PER_DAY


## Past the bar unpaid, or through it in a war, under the guard's eyes: the sum is written down and the realm has the deed.
func border_broke(slot: int, post: String, rid: int, due: int) -> Dictionary:
	var b := _border(slot)
	b["passed"][post] = _now() / TICKS_PER_DAY                     # written down once a day
	if due > 0:
		b["owed"][str(rid)] = due
	var tc: Dictionary = _texts().get("toll", {})
	var kind := String(tc.get("refuse_deed", "Trespass"))
	_log("border_broken", post, _now(), {"slot": slot, "amount": due, "realm": rid, "deed": kind})
	return {"deed": _deed_in(rid, slot, kind, float(tc.get("refuse_deed_magnitude", 0.4))), "deed_kind": kind}


## The warden's question (InteractionCard spec): yes, no, or an empty purse.
func toll_ask_card(slot: int) -> Dictionary:
	var spec := toll_card(slot)
	var q := toll_quote(slot)
	var due := toll_due(slot, q)
	var owed := due - int(q.amount)
	var vars := {"law": String(q.law), "keeper": String(q.keeper), "amount": due, "owed": owed, "realm": String(q.realm_name),
		"reason": String(q.get("law_reason", "")), "have": maxi(0, _purse(slot))}
	spec["body"] = _fill(_line("toll_ask_owed" if owed > 0 else "toll_ask"), vars)
	spec["choices"] = [
		{"id": "pay", "text": _fill(_line("toll_pay"), vars), "hint": _fill(_line("toll_pay_hint"), vars), "enabled": int(vars.have) >= due},
		{"id": "refuse", "text": _line("toll_refuse"), "hint": _fill(_line("toll_refuse_hint"), vars), "enabled": true},
		{"id": "leave", "text": _line("toll_back"), "hint": _line("toll_back_hint"), "enabled": true}]
	if int(vars.have) < due:
		(spec["choices"] as Array).insert(1, {"id": "owe", "text": _line("toll_owe"), "hint": _line("toll_owe_hint"), "enabled": true})
	spec["show_hints"] = true
	return spec


## Whether the collector still wants an answer of `slot` on this visit.
func tithe_asks(slot: int) -> bool:
	if not collector_here():
		return false
	var due := assess(slot)
	return String(due.get("outcome", "")) == "" and int(due.get("amount", 0)) > 0


## The slot walked off from the collector's question: a refusal, and it is told so.
func tithe_walked(slot: int) -> Dictionary:
	if not tithe_asks(slot):
		return {"ok": false}
	var r := tithe_act(slot, "refuse")
	if bool(r.get("ok", false)):
		r["text"] = _fill(_line("collector_walked"), _visit_vars()) + " " + String(r.text)
	return r


## The toll told to every slot in the town at journey start, and again when its amount changes.
func _tell_toll(now: int, arrival: bool) -> int:
	var n := 0
	for slot: int in _slots_here():
		var q := toll_quote(slot)
		if int(q.realm) == 0:
			continue
		if not arrival and int(toll_last.get("realm", 0)) == int(q.realm) and int(toll_last.get("amount", -1)) == int(q.amount):
			continue
		if not bool(q.stands):
			# No toll by law: said only to a town that had one.
			if not arrival and int(toll_last.get("amount", 0)) > 0:
				_notify(slot, "event.Toll", _book().line("toll_lifted", "", {"bridge": String(q.bridge), "realm": String(q.realm_name)}), now, 0.45)
				n += 1
			continue
		var vars := {"law": String(q.law), "keeper": String(q.keeper), "bridge": String(q.bridge), "amount": int(q.amount), "realm": String(q.realm_name),
			"why": String(q.why), "waive": String(q.waive)}
		var text := _fill(_line("toll_arrival_waived" if bool(q.waived) else "toll_arrival"), vars)
		_notify(slot, "event.Toll", text, now, 0.45)
		_journal(slot, "toll_rate_%d_%d" % [now / TICKS_PER_DAY, int(q.amount)], text, now)
		n += 1
	if n > 0 or arrival:
		var q0 := toll_quote(_slots_here()[0] if not _slots_here().is_empty() else 0)
		toll_last = {"realm": int(q0.realm), "amount": int(q0.amount)}
		_log("toll_told", "toll %d cp" % int(q0.amount), now, {"amount": int(q0.amount)})
	return n


## The market page's line for `slot`: the toll and why, and the refugees' food bump when there is one.
func market_line(slot: int) -> String:
	var q := toll_quote(slot)
	var parts: Array = []
	var b := _book()
	if b != null and not b.market_fact().is_empty():
		var mf := b.market_fact()
		parts.append(_fill(_line("law_market"), {"law": b.line("stall_fact", b.market_law()), "what": String(mf.v).left(1).to_lower() + String(mf.v).substr(1)}))
	if int(q.get("realm", 0)) != 0 and bool(q.stands):
		parts.append(_fill(_line("toll_quote"), {"law": String(q.law), "amount": int(q.amount), "why": String(q.why)}))
	var groups := refugees.filter(func(g: Dictionary) -> bool: return not bool(g.get("left", false)))
	if not groups.is_empty():
		var places: Array = []
		for g: Dictionary in groups:
			if not (String(g.place) in places):
				places.append(String(g.place))
		parts.append(_fill(_line("refugees_market"), {"place": _join(places), "pct": _pct(_food_bp())}))
	return " · ".join(PackedStringArray(parts))


func keeper_name() -> String:
	var tc: Dictionary = _texts().get("toll", {})
	var cul := String(session.call(&"settlement_culture", _valley_sid())) if session != null and session.has_method(&"settlement_culture") else "hearthfolk"
	var ent := (_valley_sid() & 0xFFFFFF) + 31
	return "%s %s" % [String(tc.get("keeper_title", "Bridge-warden")), SettlementPeople._name(cul, "given_m", _seed() ^ SALT_KEEPER, ent)]


func _bridge_name() -> String:
	return "the %s bridge" % _valley_name()


# ------------------------------------------------------------------ c. refugees in person

## RealmWatch raised refugees (`hid`, template `tpl`: refugees_captured | _sacked | _besieged | _famine) from
## settlement `from_sid`: named people walk in. Returns the group ({} when none come).
func refugees_arrive(hid: String, tpl: String, from_sid: int, vars: Dictionary, now: int) -> Dictionary:
	for g: Dictionary in refugees:
		if String(g.hid) == hid:
			return {}
	var cap := maxi(0, RealmKnobs.i(session, RealmKnobs.REFUGEE_WALKERS_MAX))
	if cap <= 0:
		return {}
	var w := _world()
	var src: Dictionary = w.setl.get(from_sid, {})
	var rc: Dictionary = _texts().get("refugees", {})
	var n := clampi(int(ceil(float(int(src.get("population", 400))) / float(maxi(1, int(rc.get("per_people", 400)))))), 1, cap)
	var cul := String(session.call(&"settlement_culture", from_sid)) if session.has_method(&"settlement_culture") else "hearthfolk"
	var key := RealmRng.hash_string(hid) & 0x7FFFFFFF
	var names: Array = []
	var sexes: Array = []
	var kin: Array = []
	var kins: Array = _texts().get("refugee_kin", ["nobody"])
	for i in n:
		var ent := key * 7 + i
		var f := RealmRng.draw_chance(_seed(), ent, RealmRng.STREAM_GEN_NAME, SALT_REFUGEE & 0xFFFF, 0, 0.5)
		var nm := "%s %s" % [_free_given(cul, "given_f" if f else "given_m", _seed() ^ SALT_REFUGEE, ent, names),
			SettlementPeople._name(cul, "family", _seed() ^ SALT_REFUGEE, ent + 70000)]
		names.append(nm)
		sexes.append("f" if f else "m")
		kin.append(String(kins[RealmRng.draw_int_range(_seed(), ent, RealmRng.STREAM_CNT_TEXT, SALT_REFUGEE & 0xFFFF, 0, 0, maxi(0, kins.size() - 1))]) if not kins.is_empty() else "nobody")
	var g := {"hid": hid, "kind": tpl, "from": from_sid, "place": String(vars.get("place", src.get("name", ""))),
		"owner": String(vars.get("owner", "")), "road": _road_towards(w, _valley_sid(), from_sid), "names": names, "sexes": sexes,
		"kin": kin, "arrive_tick": now, "leave_tick": now + maxi(1, int(rc.get("stay_days", 3))) * TICKS_PER_DAY, "left": false}
	refugees.append(g)
	var why := _fill(String((_texts().get("refugee_why", {}) as Dictionary).get(tpl, "war")), {"owner": String(g.owner)})
	var walk := _fill(_line("refugees_walk" if names.size() > 1 else "refugees_walk_one"), {"names": _join(names), "road": _road_name(String(g.road)), "place": String(g.place)})
	for slot: int in _slots_here():
		_notify(slot, "event.Refugees", walk, now, 0.55)
		for i in names.size():
			_rumour(slot, "refugee_%s_%d" % [hid.replace("|", "_"), i], _fill(_rumour_line("refugee"), {"name": names[i],
				"place": String(g.place), "why": why, "valley": _valley_name(), "kin": kin[i]}), now)
	_log("refugees_walk", walk, now, {"hid": hid, "names": names.duplicate(), "from": from_sid})
	apply_market()
	return g


func _food_bp() -> int:
	var n := 0
	for g: Dictionary in refugees:
		if not bool(g.get("left", false)):
			n += 1
	return n * maxi(0, RealmKnobs.i(session, RealmKnobs.REFUGEE_FOOD_BP))


## The refugees' extra mouths on the valley's GDScript market: food multipliers raised by _food_bp over whatever the
## Chronicle's price board last set (recorded so the bump is never applied twice and is taken off when they leave).
func apply_market() -> Dictionary:
	var surf: Variant = session.get(&"surfaces") if session != null else null
	if not (surf is ValleySurfaces):
		return {}
	var mk: Dictionary = (surf as ValleySurfaces).market
	var mult: Dictionary = mk.get("price_mult_bp", {})
	var bump := _food_bp()
	var out := {}
	for g_v: Variant in ((_texts().get("refugees", {}) as Dictionary).get("food_goods", ["grain"]) as Array):
		var good := StringName(String(g_v))
		if not mult.has(good):
			continue
		var cur := int(mult[good])
		var rec: Array = market_bump.get(String(good), [])
		var base := int(rec[0]) if rec.size() == 2 and cur == int(rec[1]) else cur
		if bump <= 0:
			mult[good] = base
			market_bump.erase(String(good))
			out[String(good)] = base
			continue
		var wrote := clampi(base * (BP + bump) / BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		mult[good] = wrote
		market_bump[String(good)] = [base, wrote]
		out[String(good)] = wrote
	return out


# ------------------------------------------------------------------ who is where (for the view)

## The people this object puts on the road now: [{id, role, name, road, phase (in | stay | out), stand: Vector2,
## seed, sex, card}] sorted by id. `in`: walking from the road's far end to `stand`; `stay`: at `stand`; `out`:
## walking back out. The toll keeper stands by the bridge (stand from the view: Vector2.INF).
func walkers(now: int = -1) -> Array:
	if now < 0:
		now = _now()
	var out: Array = []
	if not visit.is_empty() and now >= int(visit.arrive_tick) and now < int(visit.leave_tick) + OUT_MINUTES:
		out.append({"id": "collector:%d" % int(visit.day), "role": "collector", "name": String(visit.collector),
			"road": String(visit.road), "phase": "stay" if now < int(visit.leave_tick) else "out", "stand": COLLECTOR_STAND,
			"seed": int(visit.collector_id) if int(visit.collector_id) != 0 else int(visit.day) * 977 + 5, "sex": "m"})
	var gi := 0
	for g: Dictionary in refugees:
		var names: Array = g.names
		for i in names.size():
			var ang := float(gi * 3 + i) * 0.9
			out.append({"id": "refugee:%s:%d" % [String(g.hid), i], "role": "refugee", "name": String(names[i]),
				"road": String(g.road), "phase": "out" if bool(g.get("left", false)) else "stay",
				"stand": GREEN_CENTRE + Vector2(cos(ang), sin(ang)) * (2.2 + 0.6 * float(i)),
				"seed": (RealmRng.hash_string(String(g.hid)) & 0xFFFFFF) * 8 + i, "sex": String((g.sexes as Array)[i]),
				"from": String(g.place), "why": _fill(String((_texts().get("refugee_why", {}) as Dictionary).get(String(g.kind), "war")),
					{"owner": String(g.get("owner", ""))}), "kin": String((g.kin as Array)[i])})
		gi += 1
	var sid := _valley_sid()
	var w := _world()
	if int((w.setl.get(sid, {}) as Dictionary).get("owner", 0)) != 0 and _stands("tolls"):
		out.append({"id": "toll_keeper", "role": "toll_keeper", "name": keeper_name(), "road": TOLL_ROAD, "phase": "stay",
			"stand": Vector2.INF, "seed": (sid & 0xFFFFFF) + 31, "sex": "m"})
	return out


## The card a refugee shows when spoken to (InteractionCard spec).
func refugee_card(walker: Dictionary) -> Dictionary:
	return {"title": String(walker.get("name", "A refugee")), "subtitle": "From %s" % String(walker.get("from", "")),
		"body": _fill(_rumour_line("refugee"), {"name": String(walker.get("name", "")), "place": String(walker.get("from", "")),
			"why": String(walker.get("why", "")), "valley": _valley_name(), "kin": String(walker.get("kin", ""))}),
		"facts": [{"k": "Fled", "v": String(walker.get("from", ""))}, {"k": "Why", "v": String(walker.get("why", ""))},
			{"k": "Market", "v": "food +%s while they stay" % _pct(_food_bp())}],
		"choices": [{"id": "leave", "text": "Leave them be", "enabled": true}], "show_hints": false, "realm_material": "manuscript"}


## What the bridge-warden answers when he is asked why (S12: the card sent people to him, and he could not be asked): each
## of toll_quote's reasons in his own words, with the Chronicle's figures.
func toll_answer(slot: int) -> String:
	var q := toll_quote(slot)
	if int(q.realm) == 0:
		return ""
	var vars := {"realm": String(q.realm_name), "base": int(q.base), "bridge": String(q.bridge), "amount": int(q.amount), "waive": String(q.waive),
		"treasury": _num(int(round(float(q.treasury)))), "pop": _num(int(q.pop)), "pressure": _share(int(q.pressure_bp)),
		"enemies": _join(q.enemies as Array), "war": _share(int(q.war_bp)),
		"law": String(q.law), "law_part": _share(absi(int(q.law_bp)))}
	var said: Array[String] = [_fill(_line("toll_told"), vars)]
	if int(q.law_bp) != 0:
		said.append(_fill(_line("toll_told_law_more" if int(q.law_bp) > 0 else "toll_told_law_less"), vars))
	if int(q.pressure_bp) > 0:
		said.append(_fill(_line("toll_told_treasury"), vars))
	if int(q.war_bp) > 0:
		said.append(_fill(_line("toll_told_war"), vars))
	if said.size() == 1:
		said.append(_fill(_line("toll_told_calm"), vars))
	said.append(_fill(_line("toll_told_waived" if bool(q.waived) else "toll_told_sum"), vars))
	return " ".join(said)


## The card of the bridge-warden (InteractionCard spec): the toll and every reason for it.
func toll_card(slot: int) -> Dictionary:
	var q := toll_quote(slot)
	var st := _st(slot)
	var facts: Array[Dictionary] = [{"k": "Toll", "v": "%d cp" % int(q.amount)}, {"k": "Base", "v": "%d cp" % int(q.base)}]
	if String(q.get("law_reason", "")) != "":
		facts.append({"k": _line("law_fact"), "v": _fill(_line("law_fact_v"), {"law": String(q.law), "reason": String(q.law_reason)})})
	if int(q.law_bp) != 0:
		facts.append({"k": _line("law_ruler"), "v": "%s%s" % ["+" if int(q.law_bp) > 0 else "-", _pct(absi(int(q.law_bp)))]})
	if int(q.pressure_bp) > 0:
		facts.append({"k": "Treasury", "v": "%s crowns for %s souls: +%s" % [_num(int(round(float(q.get("treasury", 0.0))))), _num(int(q.get("pop", 0))), _pct(int(q.pressure_bp))]})
	if int(q.war_bp) > 0:
		facts.append({"k": "War", "v": "%s: +%s" % [_join(q.get("enemies", []) as Array), _pct(int(q.war_bp))]})
	if bool(q.waived):
		facts.append({"k": "Waived", "v": String(q.waive)})
	if int(st.get("toll_owed", 0)) > 0:
		facts.append({"k": "Owed", "v": "%d cp" % int(st.toll_owed)})
	return {"title": String(q.keeper), "subtitle": "%s · %s" % [String(q.bridge).capitalize(), String(q.get("realm_name", ""))],
		"body": _fill(_line("toll_arrival_waived" if bool(q.waived) else "toll_arrival"), {"law": String(q.law), "keeper": String(q.keeper),
			"bridge": String(q.bridge), "amount": int(q.amount), "realm": String(q.get("realm_name", "")), "why": String(q.why), "waive": String(q.waive)}),
		"facts": facts, "choices": [{"id": "why", "text": _fill(_line("toll_ask_why"), {"keeper": String(q.keeper), "amount": int(q.amount)}), "enabled": int(q.realm) != 0},
			{"id": "leave", "text": "Nod and go on", "enabled": true}], "show_hints": false, "realm_material": "forge_iron"}


# ------------------------------------------------------------------ the world

class _World extends RefCounted:
	var realms: Dictionary = {}
	var setl: Dictionary = {}


func _world() -> _World:
	var w := _World.new()
	var s := session
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null:
		return w
	for r_v: Variant in ch.call(&"get_realms"):
		if r_v is Dictionary:
			w.realms[int(r_v["id"])] = r_v
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary:
			w.setl[int(s_v["id"])] = s_v
	return w


func _policy(rid: int) -> Dictionary:
	var ch: Object = session.get(&"chronicle")
	if ch != null and ch.has_method(&"get_realm_policy") and rid != 0:
		var p: Variant = ch.call(&"get_realm_policy", rid)
		if p is Dictionary:
			return p
	return {}


## The arterial road whose far end lies most nearly towards settlement `to_sid` (the east highroad when it is here).
func _road_towards(w: _World, from_sid: int, to_sid: int) -> String:
	var a: Dictionary = w.setl.get(from_sid, {})
	var b: Dictionary = w.setl.get(to_sid, {})
	var d := Vector2(float(int(b.get("x", 0)) - int(a.get("x", 0))), float(int(b.get("z", 0)) - int(a.get("z", 0))))
	if a.is_empty() or b.is_empty() or d.length() < 1.0:
		return "east_caravan_highroad"
	var best := "east_caravan_highroad"
	var best_dot := -INF
	for id: String in ["west_bridge_mill", "east_caravan_highroad", "north_quarry_road"]:
		var dot := d.normalized().dot(ROAD_HEADINGS[id] as Vector2)
		if dot > best_dot:
			best_dot = dot
			best = id
	return best


func _valley_sid() -> int:
	return int(session.get(&"active_settlement_id")) if session != null else 0


func _valley_name() -> String:
	return String(session.call(&"settlement_name", _valley_sid())) if session != null and session.has_method(&"settlement_name") else "the valley"


## Slots standing in the valley's town (sorted).
func _slots_here() -> Array[int]:
	var out: Array[int] = []
	var s := session
	var nf: Object = s.get(&"notice_feed") if s != null else null
	if nf == null:
		return out
	var locs: Dictionary = s.get(&"slot_locations")
	var sid := _valley_sid()
	for slot: int in nf.call(&"slot_ids"):
		if int(locs.get(slot, sid)) == sid:
			out.append(slot)
	out.sort()
	return out


## The slot's rep row in realm `rid` (FactionLedger), {} when the ledger does not know it.
func _rank_of(slot: int, rid: int) -> Dictionary:
	var prog: Variant = session.get(&"progression")
	var fl: FactionLedger = (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null
	if fl == null or not fl.has_slot(slot):
		return {}
	for fid: String in fl.factions.keys():
		if int((fl.factions[fid] as Dictionary).get("chronicle_faction_id", 0)) == rid:
			return fl.get_faction_rep(slot, fid)
	return {}


func _faction_key(rid: int) -> String:
	var prog: Variant = session.get(&"progression")
	var fl: FactionLedger = (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null
	if fl == null:
		return ""
	for fid: String in fl.factions.keys():
		if int((fl.factions[fid] as Dictionary).get("chronicle_faction_id", 0)) == rid:
			return fid
	return ""


func _deed(slot: int, kind: String, magnitude: float) -> Dictionary:
	return _deed_in(int(visit.get("realm", 0)), slot, kind, magnitude)


func _deed_in(rid: int, slot: int, kind: String, magnitude: float) -> Dictionary:
	var prog: Variant = session.get(&"progression")
	var fid := _faction_key(rid)
	if not (prog is ProgressionWorld) or fid == "":
		return {}
	var sid := _valley_sid()
	var fl := (prog as ProgressionWorld).faction_ledger
	if not fl.settlements.has(sid):
		sid = 0
	return (prog as ProgressionWorld).dispatch_deed(slot, fid, kind, sid, magnitude, {"note": "realm_collectors"})


func _holdings_value(slot: int, rid: int) -> int:
	var prog: Variant = session.get(&"progression")
	var book: PropertyDeeds = (prog as ProgressionWorld).property_deeds if prog is ProgressionWorld else null
	if book == null or not book.has_slot(slot):
		return 0
	var w := _world()
	var total := 0
	for d: Dictionary in book.get_slot_deeds(slot):
		if int((w.setl.get(int(d.settlement_id), {}) as Dictionary).get("owner", 0)) == rid:
			total += int(d.deed_value)
	return total


func _purse(slot: int) -> int:
	var mn := ValleyManor.of(session)
	return mn.purse_of(slot) if mn != null else -1


func _purse_move(slot: int, delta: int) -> bool:
	var mn := ValleyManor.of(session)
	return mn.purse_move(slot, delta) if mn != null else false


func _player_name(slot: int) -> String:
	return PlayerWords.name_for(slot)


func _st(slot: int) -> Dictionary:
	if not slots.has(slot):
		slots[slot] = {"arrears": 0, "refusals": 0, "due": {}, "toll_day": -1, "toll_owed": 0, "paid_total": 0, "toll_total": 0}
	return slots[slot]


func slot_state(slot: int) -> Dictionary:
	return (slots.get(slot, {}) as Dictionary).duplicate(true)


func _seed() -> int:
	return int(session.get(&"world_seed")) if session != null else 1


# ------------------------------------------------------------------ surfaces

func _post_board(hid: String, title: String, text: String, now: int) -> void:
	var bd: Variant = session.get(&"quest_board")
	if not (bd is Object) or bd == null:
		return
	var procs: Array = (bd as Object).get(&"proclamations")
	procs.push_front({"quest_id": "realm:" + hid, "kind": "collector", "source": "realm", "title": title, "text": text,
		"tick": now, "date": _ChronicleFmt.format_calendar_tick(now), "settlement_id": _valley_sid()})
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	if procs.size() > cap:
		procs.resize(cap)


func _notify(slot: int, entry_key: String, text: String, now: int, importance: float) -> void:
	var nf: Object = session.get(&"notice_feed")
	if nf == null or text == "":
		return
	var bump := int(_ms_bump.get(slot, 0))
	_ms_bump[slot] = bump + 1
	var sid := _valley_sid()
	nf.call(&"push_notice", slot, entry_key, {"text": text, "settlement_id": sid, "player_settlement_id": sid,
		"in_settlement": true, "tick": now, "now_ms": now * 1000 + bump * int(nf.get(&"toast_min_interval_ms")),
		"importance": importance})


func _rumour(slot: int, rid: String, text: String, now: int) -> void:
	var ql: Object = session.get(&"quest_log")
	if ql != null and text != "":
		ql.call(&"record_rumor", slot, {"rumor_id": rid, "settlement_id": _valley_sid(), "tick": now, "text": text})


## The journal (the quest log's discovered rumours, which the Journal page lists).
func _journal(slot: int, rid: String, text: String, now: int) -> void:
	_rumour(slot, "realm_" + rid, text, now)


func _poll(now: int) -> void:
	if notice_poll.is_valid() and not _ms_bump.is_empty():
		notice_poll.call(now * 1000)


func _log(kind: String, text: String, now: int, extra: Dictionary) -> void:
	var rec := {"kind": kind, "text": text, "tick": now}
	rec.merge(extra)
	log.append(rec)
	if log.size() > 64:
		log = log.slice(log.size() - 64)


# ------------------------------------------------------------------ text

const _ChronicleFmt = preload("res://core/chronicle_format.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")


func _texts() -> Dictionary:
	if not _text.is_empty():
		return _text
	var theme := String(session.get(&"theme_id")) if session != null else "fantasy"
	var d: Variant = DataRoot.load_json(TEXT_REL % theme)
	if not (d is Dictionary):
		d = DataRoot.load_json(TEXT_DEFAULT)
	_text = d if d is Dictionary else {"titles": {}, "lines": {}, "rumours": {}}
	return _text


func _colony(rid: int) -> bool:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if rid == 0 or ch == null or not ch.has_method(&"get_realms"):
		return false
	for r: Variant in ch.call(&"get_realms"):
		if r is Dictionary and int((r as Dictionary).get("id", 0)) == rid:
			return String((r as Dictionary).get("government", "")) == "colony"
	return false


func _title(k: String) -> String:
	if (_texts().get("titles", {}) as Dictionary).has(k + "_colony") and _colony(int(visit.get("realm", 0))):
		k += "_colony"
	return String((_texts().get("titles", {}) as Dictionary).get(k, k))


func _line(k: String) -> String:
	var own := k + "_colony"      # a colony has no crown: its own folk pass the bowl (cloud PR)
	if (_texts().get("lines", {}) as Dictionary).has(own) and _colony(int(visit.get("realm", 0))):
		k = own
	return String((_texts().get("lines", {}) as Dictionary).get(k, k))


func _rumour_line(k: String) -> String:
	return String((_texts().get("rumours", {}) as Dictionary).get(k, k))


## A generated given name for someone who walks into the valley (a collector, a refugee): never a hand-written valley
## person's first name nor the first name of anyone in `others` (full names). Deterministic: the grammar is asked
## again at the next entity until a free name comes (at most 16 tries; then the last answer stands).
func _free_given(cul: String, rule: String, seed_v: int, ent: int, others: Array) -> String:
	var taken: Dictionary = ValleyNames.hand_first_names()
	var used: Dictionary = {}
	for o_v: Variant in others:
		used[ValleyNames.first_of(String(o_v))] = true
	var g := ""
	for k in 16:
		g = SettlementPeople._name(cul, rule, seed_v, ent + k * 1000003)
		if not taken.has(g) and not used.has(g):
			return g
	return g


func _road_name(id: String) -> String:
	return String((_texts().get("roads", {}) as Dictionary).get(id, "road"))


static func _fill(tpl: String, vars: Dictionary) -> String:
	return RealmWatch.fill(tpl, vars)


## Placeholders only (no sentence case): for clauses set inside a sentence.
static func _sub(tpl: String, vars: Dictionary) -> String:
	var out := tpl
	for k: String in vars.keys():
		out = out.replace("{%s}" % k, str(vars[k]))
	return out


static func _join(names: Array) -> String:
	return RealmWatch._join(names)


static func _num(n: int) -> String:
	return RealmWatch._num(n)


## A share as people say it ("6 in a hundred"): no percent sign in a spoken or written sentence (VOICE.md section 2).
static func _share(bp: int) -> String:
	if bp < 100:
		return "%s in a hundred" % _pct(bp).trim_suffix("%")
	var near := roundi(float(bp) / 100.0)                  # nobody cries "2.26": the card has the figure
	var off := bp - near * 100
	return "%s%d in a hundred" % ["" if absi(off) < 5 else ("a little over " if off > 0 else "nearly "), near]


static func _pct(bp: int) -> String:
	if bp % 100 == 0:
		return "%d%%" % (bp / 100)
	if bp % 10 == 0:
		return "%d.%d%%" % [bp / 100, (bp % 100) / 10]
	return "%d.%02d%%" % [bp / 100, bp % 100]


# ------------------------------------------------------------------ save (NOTB, mixed)

func save_chunk_tag() -> String:
	return "NOTB"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


func save_shared_dict() -> Dictionary:
	var e := ValleyPeopleSave.encode({"anchor_day": anchor_day, "visit": visit.duplicate(true), "refugees": refugees.duplicate(true),
		"toll_last": toll_last.duplicate(true), "market_bump": market_bump.duplicate(true), "log": log.duplicate(true),
		"last_tick": last_tick})
	if not bool(e.ok):
		push_warning("RealmCollectors: cannot save: %s" % String(e.error))
		return {"schema_version": SCHEMA_VERSION}
	return {"schema_version": SCHEMA_VERSION, "state": e.v}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "realm_collectors: unsupported shared section"}
	reset()
	var raw: Variant = (d as Dictionary).get("state", null)
	if not (raw is Dictionary):
		return {"ok": true, "error": ""}
	var st: Variant = ValleyPeopleSave.decode(raw)
	if not (st is Dictionary):
		return {"ok": false, "error": "realm_collectors: undecodable state"}
	var sd: Dictionary = st
	anchor_day = int(sd.get("anchor_day", -1))
	visit = (sd.get("visit", {}) as Dictionary).duplicate(true)
	refugees = (sd.get("refugees", []) as Array).duplicate(true)
	toll_last = (sd.get("toll_last", {}) as Dictionary).duplicate(true)
	market_bump = (sd.get("market_bump", {}) as Dictionary).duplicate(true)
	log = (sd.get("log", []) as Array).duplicate(true)
	last_tick = int(sd.get("last_tick", -1))
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not slots.has(slot):
		return {}
	var e := ValleyPeopleSave.encode(slots[slot])
	return {"schema_version": SCHEMA_VERSION, "slot": e.v} if bool(e.ok) else {}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "NOTB.realm_collectors needs a slot"}
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		slots.erase(int(slot))
		return {"ok": true, "error": ""}
	if int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "NOTB[%d].realm_collectors: bad schema" % int(slot)}
	var v: Variant = ValleyPeopleSave.decode((d as Dictionary).get("slot", {}))
	if v is Dictionary:
		slots[int(slot)] = (v as Dictionary).duplicate(true)
	return {"ok": true, "error": ""}
