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
##                standing, a rumour told in the square, the debt carried with a surcharge). A slot that never comes
##                to the board has the due written as arrears when he leaves. Every number is on the card.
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
	var zzt := Time.get_ticks_usec()
	session = p_session
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _init:101")
	CommandOps.register(TAX_OP, CommandOps.Route.SIM, ["realm", "paid_cp", "outcome", "settlement"])


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> RealmCollectors:
	var zzt := Time.get_ticks_usec()
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd register:108")
	if not (gs is Object) or gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd register:110")
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd register:111")
	if cur is RealmCollectors:
		(cur as RealmCollectors).session = p_session
		return cur as RealmCollectors
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd register:114")
	var rc := RealmCollectors.new(p_session)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd register:115")
	(gs as Object).call(&"register_subsystem", SUB_NAME, rc)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd register:116")
	return rc


static func of(p_session: Object) -> RealmCollectors:
	var zzt := Time.get_ticks_usec()
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd of:121")
	if not (gs is Object) or gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd of:123")
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd of:124")
	if cur is RealmCollectors:
		return cur as RealmCollectors
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd of:126")
	return register(p_session)


## Hooks to a LivingClock: a day job (the visit's schedule, the toll, the refugees' market) and every Chronicle step
## (the visit opens and closes on the hour, refugees leave).
func bind_clock(clock: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if clock == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd bind_clock:134")
	if clock.has_method(&"add_day_job"):
		clock.call(&"add_day_job", &"realm_collectors", Callable(self, &"on_day"))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd bind_clock:136")
	if clock.has_signal(&"chronicle_advanced") and not clock.is_connected(&"chronicle_advanced", _on_advanced):
		clock.connect(&"chronicle_advanced", _on_advanced)


func _on_advanced(_from: int, to_t: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	step(to_t)


## A fresh world: forget everything.
func reset() -> void:
	var zzt := Time.get_ticks_usec()
	anchor_day = -1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:147")
	visit = {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:148")
	refugees.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:149")
	toll_last = {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:150")
	market_bump = {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:151")
	log.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:152")
	slots.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd reset:153")
	last_tick = -1


# ------------------------------------------------------------------ the realm's laws

func _book() -> RealmLawBook:
	var zzt := Time.get_ticks_usec()
	return RealmLawBook.of(session)


## Whether the realm's law `tag` stands in the walked town (a bare host without a law book keeps the old custom).
func _stands(tag: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := _book()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _stands:165")
	return b == null or b.stands(tag)


## The law `tag` as it stands: {name, reason, scale_bp...}; {} without one.
func _law(tag: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := _book()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _law:171")
	return b.law(tag) if b != null else {}


# ------------------------------------------------------------------ the clock

## Journey start (ValleyClockHooks.mount) or a test: the first collector is due the next morning; the toll is told.
func update(journey_start: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:179")
	if now < 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:181")
	_check_rewind(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:182")
	_ms_bump.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:183")
	if anchor_day < 0:
		anchor_day = now / TICKS_PER_DAY + 1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:185")
	var out := {"ok": true, "toll": 0}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:186")
	out.toll = _tell_toll(now, journey_start)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:187")
	_schedule(now / TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:188")
	var st := step(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:189")
	out.merge(st)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd update:190")
	return out


## A journey loaded from a save (ValleyClockHooks.mount, Continue): take up the watch where the save left it WITHOUT
## telling or settling anything (no toll notice, no journal entry, no visit opened or closed). What fell due while
## nobody watched (a visit whose evening has passed) is settled by the clock's next step, in play.
func resume() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd resume:198")
	if now < 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd resume:200")
	if anchor_day < 0:
		anchor_day = now / TICKS_PER_DAY + 1     # a save from before the collectors: the first visit comes tomorrow
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd resume:202")
	if toll_last.is_empty():
		var sh := _slots_here()
		var q0 := toll_quote(sh[0] if not sh.is_empty() else 0)
		toll_last = {"realm": int(q0.realm), "amount": int(q0.amount)}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd resume:206")
	if _book() != null:
		_book().apply()                            # the laws hold again; nothing is cried
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd resume:208")
	last_tick = now
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd resume:209")
	return {"ok": true, "resumed": true}


## The day job: today's visit (when due), the toll (told when it changed), the refugees' market bump.
func on_day() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:215")
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:216")
	if now < 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:218")
	_check_rewind(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:219")
	_ms_bump.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:220")
	if anchor_day < 0:
		anchor_day = now / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:222")
	_schedule(now / TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:223")
	var out := {"ok": true, "toll": _tell_toll(now, false)}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:224")
	out.merge(step(now))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:225")
	apply_market()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:226")
	last_usec = Time.get_ticks_usec() - us0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:227")
	max_usec = maxi(max_usec, last_usec)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:228")
	out["usec"] = last_usec
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd on_day:229")
	return out


## The hour: the visit opens (the collector is on the road) and closes (unpaid dues become arrears); refugees leave.
func step(now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	last_tick = now
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:235")
	if _book() != null:
		_book().check(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:237")
	var out := {"opened": false, "closed": false, "refugees_left": 0}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:238")
	if not visit.is_empty():
		if not bool(visit.get("open", false)) and not bool(visit.get("closed", false)) and now >= int(visit.arrive_tick):
			_open_visit(now)
			out.opened = true
		if bool(visit.get("open", false)) and now >= int(visit.leave_tick):
			_close_visit(now)
			out.closed = true
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:245")
	var gone := 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:246")
	for g: Dictionary in refugees:
		if not bool(g.get("left", false)) and now >= int(g.leave_tick):
			g["left"] = true
			gone += 1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:250")
	if gone > 0:
		apply_market()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:252")
	refugees = refugees.filter(func(g: Dictionary) -> bool: return now < int(g.leave_tick) + OUT_MINUTES)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:253")
	out.refugees_left = gone
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:254")
	_poll(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd step:255")
	return out


func _check_rewind(now: int) -> void:
	var zzt := Time.get_ticks_usec()
	if last_tick >= 0 and now < last_tick - TICKS_PER_DAY:
		reset()                                    # an older save without our section: start again


func _now() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _now:265")
	if s == null or s.get(&"chronicle") == null:
		return -1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _now:267")
	return int((s.get(&"chronicle") as Object).call(&"get_tick"))


# ------------------------------------------------------------------ a. the tithe

func is_visit_day(day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if anchor_day < 0 or day < anchor_day:
		return false
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd is_visit_day:275")
	return (day - anchor_day) % maxi(1, RealmKnobs.i(session, RealmKnobs.TITHE_EVERY_DAYS)) == 0


func _schedule(day: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_visit_day(day) or int(visit.get("day", -1)) == day or not _stands(RealmLaws.TITHES):
		return
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _schedule:281")
	var tc: Dictionary = _texts().get("tithe", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _schedule:282")
	var arrive := day * TICKS_PER_DAY + int(tc.get("arrive_minute", 540))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _schedule:283")
	var leave := day * TICKS_PER_DAY + int(tc.get("leave_minute", 1020))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _schedule:284")
	var v := _new_visit(day, arrive, leave)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _schedule:285")
	if not v.is_empty():
		visit = v


## Sends the collector now (the dev console, the photographer, tests): a visit arriving at `now` and staying
## `stay_minutes`. Returns the visit ({} when the town has no realm).
func summon_collector(stay_minutes: int = 480) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:293")
	if now < 0:
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:295")
	var v := _new_visit(now / TICKS_PER_DAY, now, now + maxi(60, stay_minutes))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:296")
	if v.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:298")
	v["summoned"] = true
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:299")
	visit = v
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:300")
	_ms_bump.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:301")
	step(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd summon_collector:302")
	return visit


func _new_visit(day: int, arrive: int, leave: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:307")
	var sid := _valley_sid()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:308")
	var rid := int((w.setl.get(sid, {}) as Dictionary).get("owner", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:309")
	if rid == 0 or not w.realms.has(rid):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:311")
	var r: Dictionary = w.realms[rid]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:312")
	var pol := _policy(rid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:313")
	var base_bp := clampi(int(round(float(pol.get("tax_rate", 0.02)) * float(BP))), 0, 5000)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:314")
	var law := _law(RealmLaws.TITHES)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:315")
	var law_bp := base_bp * (int(law.get("scale_bp", BP)) - BP) / BP      # the ruler's piety, on the realm's own rate
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:316")
	var wars := int(r.get("wars", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:317")
	var war_bp := wars * maxi(0, RealmKnobs.i(session, RealmKnobs.TITHE_WAR_BP))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:318")
	var enemies: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:319")
	for e_v: Variant in Array(r.get("enemies", PackedInt64Array())):
		enemies.append(String((w.realms.get(int(e_v), {}) as Dictionary).get("name", "the enemy")))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:321")
	var off := _pick_official(rid, day)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:322")
	var road := _road_towards(w, sid, int(r.get("capital", 0)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _new_visit:323")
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
	var zzt := Time.get_ticks_usec()
	var tc: Dictionary = _texts().get("tithe", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:336")
	var roles: Array = tc.get("official_roles", ["official"])
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:337")
	var ch: Object = session.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:338")
	var pool: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:339")
	var leader := 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:340")
	for r_v: Variant in ch.call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == rid:
			leader = int((r_v as Dictionary).get("leader", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:343")
	if ch.has_method(&"get_notables"):
		for role: Variant in roles:
			for p_v: Variant in ch.call(&"get_notables", 512):
				var p: Dictionary = p_v
				if int(p.get("liege", 0)) == rid and int(p.get("id", 0)) != leader and String(p.get("role", "")) == String(role):
					pool.append(p)
			if not pool.is_empty():
				break
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:351")
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:352")
	if not pool.is_empty():
		var k := RealmRng.draw_int_range(_seed(), rid, RealmRng.STREAM_GEN_NAME, day ^ SALT_COLLECTOR, 0, 0, pool.size() - 1)
		var p2: Dictionary = pool[k]
		return {"name": String(p2.get("name", "")), "id": int(p2.get("id", 0)), "role": String(p2.get("role", ""))}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:356")
	var cul := String(session.call(&"settlement_culture", _valley_sid())) if session.has_method(&"settlement_culture") else "hearthfolk"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:357")
	var ent := (rid & 0xFFFFFF) * 977 + day
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:358")
	var nm := "%s %s %s" % [String(tc.get("fallback_title", "Reeve")), _free_given(cul, "given_m", _seed() ^ SALT_COLLECTOR, ent, []),
		SettlementPeople._name(cul, "family", _seed() ^ SALT_COLLECTOR, ent + 50000)]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pick_official:360")
	return {"name": nm, "id": 0, "role": "reeve"}


func _open_visit(now: int) -> void:
	var zzt := Time.get_ticks_usec()
	visit["open"] = true
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _open_visit:365")
	var vars := _visit_vars()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _open_visit:366")
	var key := "tithe_coming_war" if int(visit.wars) > 0 else "tithe_coming"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _open_visit:367")
	var text := _fill(_line(key), vars)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _open_visit:368")
	_post_board("tithe|%d" % int(visit.day), _fill(_title("tithe_coming"), vars), text, now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _open_visit:369")
	for slot: int in _slots_here():
		assess(slot)
		_notify(slot, "event.TaxCollector", text, now, 0.75)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _open_visit:372")
	_log("tithe_open", text, now, {"realm": int(visit.realm), "collector": String(visit.collector), "rate_bp": int(visit.rate_bp)})


func _close_visit(now: int) -> void:
	var zzt := Time.get_ticks_usec()
	visit["open"] = false
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _close_visit:377")
	visit["closed"] = true
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _close_visit:378")
	for slot: int in slots.keys():
		var st: Dictionary = slots[slot]
		var due: Dictionary = st.get("due", {})
		if due.is_empty() or int(due.get("day", -1)) != int(visit.day) or String(due.get("outcome", "")) != "":
			continue
		var left := int(due.get("amount", 0))
		due["outcome"] = "absent"
		if left <= 0:
			continue
		st["arrears"] = left
		var text := _fill(_line("tithe_left_unpaid"), _visit_vars({"amount": left}))
		_notify(slot, "event.TaxCollector", text, now, 0.6)
		_journal(slot, "tithe_absent_%d" % int(visit.day), text, now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _close_visit:391")
	_log("tithe_close", "%s left the valley." % String(visit.collector), now, {})


## The slot's due at this visit (assessed once, when the collector arrives or the slot first meets him):
## {day, purse, holdings, holdings_value, base, rate_bp, base_bp, war_bp, arrears, arrears_with, amount, relief, outcome}.
func assess(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if visit.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:399")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:400")
	var due: Dictionary = st.get("due", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:401")
	if int(due.get("day", -1)) == int(visit.day):
		return due
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:403")
	var tc: Dictionary = _texts().get("tithe", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:404")
	var purse := maxi(0, _purse(slot))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:405")
	var hv := _holdings_value(slot, int(visit.realm))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:406")
	var hshare := int(tc.get("holdings_share_bp", 1000))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:407")
	var holdings := hv * hshare / BP
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:408")
	var base := purse + holdings
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:409")
	var rate := int(visit.rate_bp)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:410")
	var tax := (base * rate + BP - 1) / BP if base > 0 and rate > 0 else 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:411")
	var arrears := int(st.get("arrears", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:412")
	var arrears_with := arrears + arrears * int(tc.get("arrears_surcharge_bp", 2500)) / BP
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:413")
	due = {"day": int(visit.day), "purse": purse, "holdings_value": hv, "holdings": holdings, "base": base,
		"rate_bp": rate, "base_bp": int(visit.base_bp), "war_bp": int(visit.war_bp), "tax": tax, "arrears": arrears,
		"arrears_with": arrears_with, "amount": tax + arrears_with, "relief": 0, "pleaded": false, "paid": 0, "outcome": ""}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:416")
	st["arrears"] = 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:417")
	st["due"] = due
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd assess:418")
	return due


## Whether the collector is in the valley now (between his arrival and leaving).
func collector_here() -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(visit.get("open", false))


## The card for `slot` at the board: {title, subtitle, body, facts, choices} (InteractionCard spec).
func tithe_card(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not collector_here():
		return {"title": "The notice board", "body": _line("tithe_gone"), "facts": [], "choices": [{"id": "leave", "text": "Leave", "enabled": true}]}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:430")
	var due := assess(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:431")
	var vars := _visit_vars(_due_vars(slot, due))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:432")
	var war := int(visit.wars) > 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:433")
	var facts: Array[Dictionary] = [
		{"k": "Realm", "v": String(visit.realm_name)},
		{"k": "Rate", "v": "%s%s" % [_pct(int(visit.rate_bp)), (" (%s + %s war)" % [_pct(int(visit.base_bp) + int(visit.get("law_bp", 0))), _pct(int(visit.war_bp))]) if war else ""]},
		{"k": "Assessed on", "v": "purse %d cp + holdings %d cp (%s of %d cp in deeds)" % [int(due.purse), int(due.holdings),
			_pct(int((_texts().get("tithe", {}) as Dictionary).get("holdings_share_bp", 1000))), int(due.holdings_value)]},
		{"k": "Tax", "v": "%d cp" % int(due.tax)},
	]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:440")
	if int(due.arrears) > 0:
		facts.append({"k": "Arrears", "v": "%d cp + %d cp surcharge" % [int(due.arrears), int(due.arrears_with) - int(due.arrears)]})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:442")
	if String(visit.get("law_reason", "")) != "":
		facts.append({"k": _line("law_fact"), "v": _fill(_line("law_fact_v"), {"law": String(visit.law), "reason": String(visit.law_reason)})})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:444")
	if int(due.relief) > 0:
		facts.append({"k": "Relief", "v": "-%d cp" % int(due.relief)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:446")
	facts.append({"k": "Owed now", "v": "%d cp" % int(due.amount)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:447")
	if war:
		facts.append({"k": "Why higher", "v": "%s is at war with %s: +%s per war" % [String(visit.realm_name), _join(visit.enemies),
			_pct(maxi(0, RealmKnobs.i(session, RealmKnobs.TITHE_WAR_BP)))]})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:450")
	var done := String(due.get("outcome", "")) in ["paid", "refused"]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:451")
	var rk := _rank_of(slot, int(visit.realm))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:452")
	var relief_bp := _relief_bp(int(rk.get("rank_index", 0)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_card:453")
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
			{"id": "refuse", "text": "Refuse", "hint": "The debt stays on the roll with a surcharge; the realm and the square remember", "enabled": not done and int(due.amount) > 0},
			{"id": "leave", "text": _line("collector_silent"), "hint": _line("collector_silent_hint"), "enabled": true} if not done and int(due.amount) > 0 \
				else {"id": "leave", "text": "Step away", "hint": "He stays until evening", "enabled": true},
		],
		"show_hints": true,
		"realm_material": "manuscript",
	}


func _outcome_text(_slot: int, due: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(due.get("text", _line("tithe_nothing")))


## Pay, plead or refuse. {ok, outcome, text, amount, purse, deed} or {ok: false, reason_text}.
func tithe_act(slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not collector_here():
		return {"ok": false, "reason_text": _line("tithe_gone")}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:480")
	var due := assess(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:481")
	if String(due.get("outcome", "")) in ["paid", "refused"]:
		return {"ok": false, "reason_text": String(due.get("text", ""))}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:483")
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:484")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:485")
	var tc: Dictionary = _texts().get("tithe", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:486")
	var amount := int(due.amount)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:487")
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
			st["refusals"] = n + 1
			st["arrears"] = amount
			due["outcome"] = "refused"
			var text2 := _fill(_line("tithe_refused"), _visit_vars({"amount": amount}))
			var chron2 := submit_tax(slot, TAX_REFUSED, 0)
			var eff2 := effect_text(chron2)
			if eff2 != "":
				text2 += " " + eff2
			due["text"] = text2
			due["chronicle"] = chron2
			var kind := String(tc.get("refuse_deed_again", "Threaten")) if n > 0 else String(tc.get("refuse_deed", "Trespass"))
			var deed2 := _deed(slot, kind, clampf(1.0 + 0.5 * float(n), 0.1, 5.0))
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
			return {"ok": true, "outcome": "refused", "text": text2, "amount": amount, "deed": deed2, "deed_kind": kind, "chronicle": chron2}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_act:566")
	return {"ok": false, "reason_text": ""}


# ------------------------------------------------------------------ d. the treasury (OP_P_TAX)

## The Chronicle person of `slot` (0 if the slot has not joined the Chronicle).
func person_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd person_of:574")
	if ch == null:
		return 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd person_of:576")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd person_of:580")
	return 0


func _chronicle_seq(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _chronicle_seq:585")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			return int(row.get("last_client_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _chronicle_seq:589")
	return 1


## What the Chronicle says about the realm, the town and the slot's standing now (for the before/after of a tithe).
func _tax_state(slot: int, rid: int, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tax_state:595")
	var out := {"treasury": float(_policy(rid).get("treasury", 0.0)), "unrest": 0.0, "regard": 0, "officers_regard": 0}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tax_state:596")
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary and int((s_v as Dictionary).get("id", 0)) == sid:
			out["unrest"] = float((s_v as Dictionary).get("unrest", 0.0))
			out["town"] = String((s_v as Dictionary).get("name", ""))
			break
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tax_state:601")
	if ch.has_method(&"realm_standing"):
		var st: Dictionary = ch.call(&"realm_standing", rid, person_of(slot))
		out["regard"] = int(st.get("ruler", 0))
		out["officers_regard"] = int(st.get("officers_mean", 0))
		out["cp_per_coin"] = int(st.get("cp_per_coin", 10))
		out["refuse_opinion"] = int(st.get("refuse_opinion", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tax_state:607")
	return out


## Sends the slot's answer to the collector to the Chronicle (OP_P_TAX): through the session's CommandBus when the
## slot is on it (else straight to the Chronicle, a bare host), then runs the Chronicle on until P0 has taken it (the
## slot's client_seq moves; at most an hour, as RealmBattle). Returns {ok, reason, outcome, paid_cp, realm,
## settlement, treasury_before/after/delta (coin), unrest_before/after (0..1), regard_before/after (the ruler's
## opinion of the slot's person), officers_before/after (the officers' mean), cp_per_coin, town}.
func submit_tax(slot: int, outcome: int, paid_cp: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:617")
	var rid := int(visit.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:618")
	var sid := int(visit.get("settlement", _valley_sid()))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:619")
	var out := {"ok": false, "reason": "", "outcome": outcome, "paid_cp": paid_cp, "realm": rid, "settlement": sid}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:620")
	if ch == null or not ch.has_method(&"submit_tax"):
		out.reason = "no_binding"
		return out
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:623")
	if person_of(slot) == 0:
		out.reason = "no_slot"
		return out
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:626")
	var before := _tax_state(slot, rid, sid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:627")
	var rej0: int = (ch.call(&"tax_rejections", 0) as Array).size()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:628")
	var seq0 := _chronicle_seq(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:629")
	var args := {"realm": rid, "paid_cp": paid_cp, "outcome": outcome, "settlement": sid}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:630")
	var gs: Object = session.get(&"game_session") as Object
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:631")
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:632")
	var bus_slots: PlayerSlots = bus.slots if bus != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:633")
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
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:648")
	var t0 := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:649")
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if _chronicle_seq(slot) > seq0 or (ch.call(&"tax_rejections", 0) as Array).size() > rej0:
			break
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:653")
	var rej: Array = ch.call(&"tax_rejections", 0)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:654")
	if rej.size() > rej0:
		out.reason = String((rej.back() as Dictionary).get("reason", "rejected"))
		return out
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:657")
	if _chronicle_seq(slot) <= seq0:
		out.reason = "pending"
		return out
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:660")
	var after := _tax_state(slot, rid, sid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:661")
	out.merge({"ok": true, "treasury_before": float(before.treasury), "treasury_after": float(after.treasury),
		"treasury_delta": float(after.treasury) - float(before.treasury), "unrest_before": float(before.unrest),
		"unrest_after": float(after.unrest), "regard_before": int(before.regard), "regard_after": int(after.regard),
		"officers_before": int(before.officers_regard), "officers_after": int(after.officers_regard),
		"cp_per_coin": int(after.get("cp_per_coin", 10)), "town": String(after.get("town", ""))}, true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd submit_tax:666")
	return out


## The line naming what the Chronicle did with the answer ("" when it did not reach it).
func effect_text(r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not bool(r.get("ok", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd effect_text:673")
	if int(r.get("outcome", TAX_PAID)) == TAX_REFUSED:
		return _fill(_line("tithe_effect_refused"), _visit_vars({
			"town": session.call(&"settlement_name", int(r.settlement)) if session.has_method(&"settlement_name") else String(r.get("town", "")),
			"unrest_before": "%d%%" % int(round(float(r.unrest_before) * 100.0)),
			"unrest_after": "%d%%" % int(round(float(r.unrest_after) * 100.0)),
			"opinion": int(r.regard_before) - int(r.regard_after),
			"regard": "%+d" % int(r.regard_after)}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd effect_text:680")
	var coin := float(r.treasury_delta)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd effect_text:681")
	var tenths := absf(coin) < 10.0                    # a small payment shows in tenths of a coin, or it would not show
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd effect_text:682")
	return _fill(_line("tithe_effect_paid"), _visit_vars({
		"coin": ("%.1f" % coin) if tenths else ("%d" % int(round(coin))),
		"treasury_before": _coin(float(r.treasury_before), tenths), "treasury_after": _coin(float(r.treasury_after), tenths)}))


static func _coin(v: float, tenths: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if not tenths:
		return _num(int(floor(v)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _coin:690")
	var t := int(floor(v * 10.0 + 0.0001))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _coin:691")
	return "%s.%d" % [_num(t / 10), t % 10]


func _on_sim_command(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd.op == TAX_OP:
		_tax_to_chronicle(cmd.slot, cmd.args)
		return
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _on_sim_command:698")
	if _prev_sink.is_valid():
		_prev_sink.call(cmd)


func _tax_to_chronicle(slot: int, args: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tax_to_chronicle:704")
	ch.call(&"submit_tax", person_of(slot), slot, int(args.get("realm", 0)), int(args.get("paid_cp", 0)),
		int(args.get("outcome", 0)), int(args.get("settlement", 0)), _chronicle_seq(slot))


func _relief_bp(rank_index: int) -> int:
	var zzt := Time.get_ticks_usec()
	var tab: Array = (_texts().get("tithe", {}) as Dictionary).get("plead_relief_bp_by_rank", [0])
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _relief_bp:710")
	return int(tab[clampi(rank_index, 0, tab.size() - 1)]) if not tab.is_empty() else 0


func _visit_vars(extra: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := {"realm": String(visit.get("realm_name", "the realm")), "collector": String(visit.get("collector", "the collector")),
		"road": _road_name(String(visit.get("road", ""))), "rate": _share(int(visit.get("rate_bp", 0))),
		"law": String(visit.get("law", "")) if String(visit.get("law", "")) != "" else _line("law_unnamed"),
		"base_rate": _pct(int(visit.get("base_bp", 0)) + int(visit.get("law_bp", 0))).trim_suffix("%"), "war_rate": _pct(int(visit.get("war_bp", 0))).trim_suffix("%"),
		"enemies": _join(visit.get("enemies", []) as Array), "war_note": ""}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _visit_vars:719")
	v.merge(extra, true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _visit_vars:720")
	return v


func _due_vars(slot: int, due: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"player": _player_name(slot), "purse": int(due.get("purse", 0)), "holdings": int(due.get("holdings", 0)),
		"amount": int(due.get("amount", 0))}


# ------------------------------------------------------------------ b. the toll

## Today's toll for `slot` at the bridge: {realm, realm_name, amount, base, pressure_bp, war_bp, treasury, pop, why,
## waived, waive}. amount 0 and realm 0 when the town has no realm.
func toll_quote(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:734")
	var sid := _valley_sid()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:735")
	var rid := int((w.setl.get(sid, {}) as Dictionary).get("owner", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:736")
	var out := {"realm": rid, "amount": 0, "base": 0, "pressure_bp": 0, "war_bp": 0, "why": "", "waived": false, "waive": "",
		"stands": _stands("tolls"), "law": "", "law_bp": 0, "keeper": keeper_name(), "bridge": _bridge_name()}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:738")
	if rid == 0 or not w.realms.has(rid):
		return out
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:740")
	var r: Dictionary = w.realms[rid]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:741")
	if not bool(out.stands):
		out["realm_name"] = String(r.get("name", "the realm"))
		return out                                 # no such law here: the bridge is free and nobody keeps it
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:744")
	var law := _law("tolls")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:745")
	var law_bp := int(law.get("scale_bp", BP)) - BP       # the ruler's greed
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:746")
	var tc: Dictionary = _texts().get("toll", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:747")
	var pol := _policy(rid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:748")
	var treasury := float(pol.get("treasury", r.get("treasury", 0.0)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:749")
	var pop := maxi(1, int(r.get("population", 1)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:750")
	var full := maxf(0.0001, float(tc.get("treasury_per_head_full", 2.0)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:751")
	var tph := treasury / float(pop)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:752")
	var pressure_bp := int(round(clampf((full - tph) / full, 0.0, 1.0) * float(int(tc.get("pressure_max_bp", BP)))))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:753")
	var wars := int(r.get("wars", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:754")
	var war_bp := wars * int(tc.get("war_bp", 5000))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:755")
	var base := maxi(0, RealmKnobs.i(session, RealmKnobs.TOLL_BASE_CP))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:756")
	var amount := clampi(int(round(float(base) * float(BP + pressure_bp + war_bp + law_bp) / float(BP))), 0, maxi(0, RealmKnobs.i(session, RealmKnobs.TOLL_MAX_CP)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:757")
	var enemies: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:758")
	for e_v: Variant in Array(r.get("enemies", PackedInt64Array())):
		enemies.append(String((w.realms.get(int(e_v), {}) as Dictionary).get("name", "the enemy")))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:760")
	var rname := String(r.get("name", "the realm"))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:761")
	var parts: Array = [_sub(_line("toll_why_base"), {"base": base})]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:762")
	if law_bp != 0:
		parts.append(_sub(_line("toll_why_more" if law_bp > 0 else "toll_why_less"), {"ruler": String(r.get("leader_name", "")), "greed": _pct(absi(law_bp))}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:764")
	if pressure_bp > 0:
		parts.append(_sub(_line("toll_why_treasury"), {"realm": rname, "treasury": _num(int(round(treasury))), "pop": _num(pop), "pressure": _pct(pressure_bp)}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:766")
	if war_bp > 0:
		parts.append(_sub(_line("toll_why_war"), {"enemies": _join(enemies), "war": _pct(war_bp)}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:768")
	out.merge({"law": String(law.get("name", "")) if not law.is_empty() else _line("law_unnamed"), "law_bp": law_bp, "law_reason": String(law.get("reason", "")),
		"realm_name": rname, "amount": amount, "base": base, "pressure_bp": pressure_bp, "war_bp": war_bp,
		"treasury": treasury, "pop": pop, "wars": wars, "enemies": enemies, "why": "; ".join(PackedStringArray(parts))}, true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:771")
	var waive := _waiver(slot, rid, rname)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:772")
	out["waived"] = waive != ""
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:773")
	out["waive"] = waive
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_quote:774")
	return out


## Why the slot is waved through ("" when it pays): Sworn and above of the realm, or the lord of a manor in it.
func _waiver(slot: int, rid: int, rname: String) -> String:
	var zzt := Time.get_ticks_usec()
	var tc: Dictionary = _texts().get("toll", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _waiver:780")
	var rk := _rank_of(slot, rid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _waiver:781")
	var ri := int(rk.get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _waiver:782")
	if not rk.is_empty() and ri >= int(tc.get("waive_rank", 2)):
		return _fill(_line("waive_rank"), {"rank": RankPrivileges.rank_label(ri), "realm": rname})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _waiver:784")
	var mn: Variant = ValleyManor.of(session) if session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _waiver:785")
	if mn is ValleyManor and (mn as ValleyManor).sim != null:
		var m := mn as ValleyManor
		for eid: int in m.estates_of(slot):
			var e: Dictionary = m.sim.estates[eid]
			if int(e.get("chronicle_realm_id", 0)) == rid:
				return _fill(_line("waive_manor"), {"estate": String(e.get("name", "a manor"))})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _waiver:791")
	return ""


## The slot crosses the bridge: once a day it pays (or is waved through, or owes). {ok, outcome, amount, text} or
## {ok: false} when it already passed today.
func pass_toll(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:798")
	if now < 0:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:800")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:801")
	var day := now / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:802")
	if int(st.get("toll_day", -1)) == day:
		return {"ok": false, "outcome": "passed_today"}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:804")
	var q := toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:805")
	if int(q.realm) == 0 or not bool(q.stands):
		return {"ok": false, "outcome": "no_realm" if int(q.realm) == 0 else "no_law"}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:807")
	st["toll_day"] = day
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:808")
	var due := toll_due(slot, q)                   # today's, and what was written against the slot before
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:809")
	var vars := {"law": String(q.law), "keeper": String(q.keeper), "bridge": String(q.bridge), "amount": due, "realm": String(q.realm_name),
		"why": String(q.why), "waive": String(q.waive)}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:811")
	var outcome := "paid"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:812")
	var text := ""
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:813")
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
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:826")
	if text != "":
		_ms_bump.clear()
		_notify(slot, "event.Toll", text, now, 0.5)
		_journal(slot, "toll_%d" % day, text, now)
		_poll(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:831")
	_log("toll_" + outcome, text, now, {"slot": slot, "amount": due})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd pass_toll:832")
	return {"ok": true, "outcome": outcome, "amount": due, "text": text, "quote": q}


## What the warden asks of `slot` now: today's toll and what is owed from refusals and empty purses (0: waved through).
func toll_due(slot: int, q: Dictionary = {}) -> int:
	var zzt := Time.get_ticks_usec()
	if q.is_empty():
		q = toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_due:839")
	if bool(q.waived) or not bool(q.stands) or int(q.realm) == 0:
		return 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_due:841")
	return int(q.amount) + int(_st(slot).get("toll_owed", 0))


## Whether the warden has a question for `slot` today.
func toll_asks(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_asks:847")
	return now >= 0 and int(_st(slot).get("toll_day", -1)) != now / TICKS_PER_DAY and toll_due(slot) > 0


## G075: the slot refuses the toll, by word or (`walked`) by walking on without one. It crosses; the sum stays owed, the
## realm's ledger has the deed (a graver one the second time), the square talks. {ok, outcome, amount, text, deed_kind}.
func refuse_toll(slot: int, walked := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not toll_asks(slot):
		return {"ok": false, "outcome": "not_asked"}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:855")
	var now := _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:856")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:857")
	var q := toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:858")
	var due := toll_due(slot, q)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:859")
	var n := int(st.get("toll_refusals", 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:860")
	st["toll_day"] = now / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:861")
	st["toll_owed"] = due
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:862")
	st["toll_refusals"] = n + 1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:863")
	var tc: Dictionary = _texts().get("toll", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:864")
	var kind := String(tc.get("refuse_deed_again" if n > 0 else "refuse_deed", "Trespass"))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:865")
	var deed := _deed_in(int(q.realm), slot, kind, float(tc.get("refuse_deed_magnitude", 0.4)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:866")
	var vars := {"law": String(q.law), "keeper": String(q.keeper), "amount": due, "realm": String(q.realm_name), "player": _player_name(slot)}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:867")
	var text := _fill(_line("toll_walked" if walked else "toll_refused"), vars)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:868")
	_ms_bump.clear()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:869")
	_notify(slot, "event.Toll", text, now, 0.6)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:870")
	_journal(slot, "toll_refused_%d" % (now / TICKS_PER_DAY), text, now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:871")
	for s2: int in _slots_here():
		if s2 != slot:
			_rumour(s2, "toll_refused_%d_%d" % [now / TICKS_PER_DAY, slot], _fill(_rumour_line("toll_refused"), vars), now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:874")
	_log("toll_refused", text, now, {"slot": slot, "amount": due, "deed": kind, "walked": walked})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:875")
	_poll(now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refuse_toll:876")
	return {"ok": true, "outcome": "refused", "amount": due, "text": text, "deed": deed, "deed_kind": kind}


## The warden's question (InteractionCard spec): yes, no, or an empty purse.
func toll_ask_card(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var spec := toll_card(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:882")
	var q := toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:883")
	var due := toll_due(slot, q)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:884")
	var owed := due - int(q.amount)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:885")
	var vars := {"law": String(q.law), "keeper": String(q.keeper), "amount": due, "owed": owed, "realm": String(q.realm_name),
		"reason": String(q.get("law_reason", "")), "have": maxi(0, _purse(slot))}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:887")
	spec["body"] = _fill(_line("toll_ask_owed" if owed > 0 else "toll_ask"), vars)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:888")
	spec["choices"] = [
		{"id": "pay", "text": _fill(_line("toll_pay"), vars), "hint": _fill(_line("toll_pay_hint"), vars), "enabled": int(vars.have) >= due},
		{"id": "refuse", "text": _line("toll_refuse"), "hint": _fill(_line("toll_refuse_hint"), vars), "enabled": true},
		{"id": "leave", "text": _line("toll_back"), "hint": _line("toll_back_hint"), "enabled": true}]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:892")
	if int(vars.have) < due:
		(spec["choices"] as Array).insert(1, {"id": "owe", "text": _line("toll_owe"), "hint": _line("toll_owe_hint"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:894")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_ask_card:895")
	return spec


## Whether the collector still wants an answer of `slot` on this visit.
func tithe_asks(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not collector_here():
		return false
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_asks:902")
	var due := assess(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_asks:903")
	return String(due.get("outcome", "")) == "" and int(due.get("amount", 0)) > 0


## The slot walked off from the collector's question: a refusal, and it is told so.
func tithe_walked(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not tithe_asks(slot):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_walked:910")
	var r := tithe_act(slot, "refuse")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_walked:911")
	if bool(r.get("ok", false)):
		r["text"] = _fill(_line("collector_walked"), _visit_vars()) + " " + String(r.text)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd tithe_walked:913")
	return r


## The toll told to every slot in the town at journey start, and again when its amount changes.
func _tell_toll(now: int, arrival: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tell_toll:919")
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
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tell_toll:937")
	if n > 0 or arrival:
		var q0 := toll_quote(_slots_here()[0] if not _slots_here().is_empty() else 0)
		toll_last = {"realm": int(q0.realm), "amount": int(q0.amount)}
		_log("toll_told", "toll %d cp" % int(q0.amount), now, {"amount": int(q0.amount)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _tell_toll:941")
	return n


## The market page's line for `slot`: the toll and why, and the refugees' food bump when there is one.
func market_line(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var q := toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:947")
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:948")
	var b := _book()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:949")
	if b != null and not b.market_fact().is_empty():
		var mf := b.market_fact()
		parts.append(_fill(_line("law_market"), {"law": b.line("stall_fact", b.market_law()), "what": String(mf.v).left(1).to_lower() + String(mf.v).substr(1)}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:952")
	if int(q.get("realm", 0)) != 0 and bool(q.stands):
		parts.append(_fill(_line("toll_quote"), {"law": String(q.law), "amount": int(q.amount), "why": String(q.why)}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:954")
	var groups := refugees.filter(func(g: Dictionary) -> bool: return not bool(g.get("left", false)))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:955")
	if not groups.is_empty():
		var places: Array = []
		for g: Dictionary in groups:
			if not (String(g.place) in places):
				places.append(String(g.place))
		parts.append(_fill(_line("refugees_market"), {"place": _join(places), "pct": _pct(_food_bp())}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd market_line:961")
	return " · ".join(PackedStringArray(parts))


func keeper_name() -> String:
	var zzt := Time.get_ticks_usec()
	var tc: Dictionary = _texts().get("toll", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd keeper_name:966")
	var cul := String(session.call(&"settlement_culture", _valley_sid())) if session != null and session.has_method(&"settlement_culture") else "hearthfolk"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd keeper_name:967")
	var ent := (_valley_sid() & 0xFFFFFF) + 31
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd keeper_name:968")
	return "%s %s" % [String(tc.get("keeper_title", "Bridge-warden")), SettlementPeople._name(cul, "given_m", _seed() ^ SALT_KEEPER, ent)]


func _bridge_name() -> String:
	var zzt := Time.get_ticks_usec()
	return "the %s bridge" % _valley_name()


# ------------------------------------------------------------------ c. refugees in person

## RealmWatch raised refugees (`hid`, template `tpl`: refugees_captured | _sacked | _besieged | _famine) from
## settlement `from_sid`: named people walk in. Returns the group ({} when none come).
func refugees_arrive(hid: String, tpl: String, from_sid: int, vars: Dictionary, now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for g: Dictionary in refugees:
		if String(g.hid) == hid:
			return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:983")
	var cap := maxi(0, RealmKnobs.i(session, RealmKnobs.REFUGEE_WALKERS_MAX))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:984")
	if cap <= 0:
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:986")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:987")
	var src: Dictionary = w.setl.get(from_sid, {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:988")
	var rc: Dictionary = _texts().get("refugees", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:989")
	var n := clampi(int(ceil(float(int(src.get("population", 400))) / float(maxi(1, int(rc.get("per_people", 400)))))), 1, cap)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:990")
	var cul := String(session.call(&"settlement_culture", from_sid)) if session.has_method(&"settlement_culture") else "hearthfolk"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:991")
	var key := RealmRng.hash_string(hid) & 0x7FFFFFFF
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:992")
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:993")
	var sexes: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:994")
	var kin: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:995")
	var kins: Array = _texts().get("refugee_kin", ["nobody"])
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:996")
	for i in n:
		var ent := key * 7 + i
		var f := RealmRng.draw_chance(_seed(), ent, RealmRng.STREAM_GEN_NAME, SALT_REFUGEE & 0xFFFF, 0, 0.5)
		var nm := "%s %s" % [_free_given(cul, "given_f" if f else "given_m", _seed() ^ SALT_REFUGEE, ent, names),
			SettlementPeople._name(cul, "family", _seed() ^ SALT_REFUGEE, ent + 70000)]
		names.append(nm)
		sexes.append("f" if f else "m")
		kin.append(String(kins[RealmRng.draw_int_range(_seed(), ent, RealmRng.STREAM_CNT_TEXT, SALT_REFUGEE & 0xFFFF, 0, 0, maxi(0, kins.size() - 1))]) if not kins.is_empty() else "nobody")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1004")
	var g := {"hid": hid, "kind": tpl, "from": from_sid, "place": String(vars.get("place", src.get("name", ""))),
		"owner": String(vars.get("owner", "")), "road": _road_towards(w, _valley_sid(), from_sid), "names": names, "sexes": sexes,
		"kin": kin, "arrive_tick": now, "leave_tick": now + maxi(1, int(rc.get("stay_days", 3))) * TICKS_PER_DAY, "left": false}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1007")
	refugees.append(g)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1008")
	var why := _fill(String((_texts().get("refugee_why", {}) as Dictionary).get(tpl, "war")), {"owner": String(g.owner)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1009")
	var walk := _fill(_line("refugees_walk" if names.size() > 1 else "refugees_walk_one"), {"names": _join(names), "road": _road_name(String(g.road)), "place": String(g.place)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1010")
	for slot: int in _slots_here():
		_notify(slot, "event.Refugees", walk, now, 0.55)
		for i in names.size():
			_rumour(slot, "refugee_%s_%d" % [hid.replace("|", "_"), i], _fill(_rumour_line("refugee"), {"name": names[i],
				"place": String(g.place), "why": why, "valley": _valley_name(), "kin": kin[i]}), now)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1015")
	_log("refugees_walk", walk, now, {"hid": hid, "names": names.duplicate(), "from": from_sid})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1016")
	apply_market()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd refugees_arrive:1017")
	return g


func _food_bp() -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _food_bp:1022")
	for g: Dictionary in refugees:
		if not bool(g.get("left", false)):
			n += 1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _food_bp:1025")
	return n * maxi(0, RealmKnobs.i(session, RealmKnobs.REFUGEE_FOOD_BP))


## The refugees' extra mouths on the valley's GDScript market: food multipliers raised by _food_bp over whatever the
## Chronicle's price board last set (recorded so the bump is never applied twice and is taken off when they leave).
func apply_market() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var surf: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1032")
	if not (surf is ValleySurfaces):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1034")
	var mk: Dictionary = (surf as ValleySurfaces).market
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1035")
	var mult: Dictionary = mk.get("price_mult_bp", {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1036")
	var bump := _food_bp()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1037")
	var out := {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1038")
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
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd apply_market:1054")
	return out


# ------------------------------------------------------------------ who is where (for the view)

## The people this object puts on the road now: [{id, role, name, road, phase (in | stay | out), stand: Vector2,
## seed, sex, card}] sorted by id. `in`: walking from the road's far end to `stand`; `stay`: at `stand`; `out`:
## walking back out. The toll keeper stands by the bridge (stand from the view: Vector2.INF).
func walkers(now: int = -1) -> Array:
	var zzt := Time.get_ticks_usec()
	if now < 0:
		now = _now()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1065")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1066")
	if not visit.is_empty() and now >= int(visit.arrive_tick) and now < int(visit.leave_tick) + OUT_MINUTES:
		out.append({"id": "collector:%d" % int(visit.day), "role": "collector", "name": String(visit.collector),
			"road": String(visit.road), "phase": "stay" if now < int(visit.leave_tick) else "out", "stand": COLLECTOR_STAND,
			"seed": int(visit.collector_id) if int(visit.collector_id) != 0 else int(visit.day) * 977 + 5, "sex": "m"})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1070")
	var gi := 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1071")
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
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1082")
	var sid := _valley_sid()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1083")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1084")
	if int((w.setl.get(sid, {}) as Dictionary).get("owner", 0)) != 0 and _stands("tolls"):
		out.append({"id": "toll_keeper", "role": "toll_keeper", "name": keeper_name(), "road": TOLL_ROAD, "phase": "stay",
			"stand": Vector2.INF, "seed": (sid & 0xFFFFFF) + 31, "sex": "m"})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd walkers:1087")
	return out


## The card a refugee shows when spoken to (InteractionCard spec).
func refugee_card(walker: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"title": String(walker.get("name", "A refugee")), "subtitle": "From %s" % String(walker.get("from", "")),
		"body": _fill(_rumour_line("refugee"), {"name": String(walker.get("name", "")), "place": String(walker.get("from", "")),
			"why": String(walker.get("why", "")), "valley": _valley_name(), "kin": String(walker.get("kin", ""))}),
		"facts": [{"k": "Fled", "v": String(walker.get("from", ""))}, {"k": "Why", "v": String(walker.get("why", ""))},
			{"k": "Market", "v": "food +%s while they stay" % _pct(_food_bp())}],
		"choices": [{"id": "leave", "text": "Leave them be", "enabled": true}], "show_hints": false, "realm_material": "manuscript"}


## What the bridge-warden answers when he is asked why (S12: the card sent people to him, and he could not be asked): each
## of toll_quote's reasons in his own words, with the Chronicle's figures.
func toll_answer(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var q := toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1104")
	if int(q.realm) == 0:
		return ""
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1106")
	var vars := {"realm": String(q.realm_name), "base": int(q.base), "bridge": String(q.bridge), "amount": int(q.amount), "waive": String(q.waive),
		"treasury": _num(int(round(float(q.treasury)))), "pop": _num(int(q.pop)), "pressure": _share(int(q.pressure_bp)),
		"enemies": _join(q.enemies as Array), "war": _share(int(q.war_bp)),
		"law": String(q.law), "law_part": _share(absi(int(q.law_bp)))}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1110")
	var said: Array[String] = [_fill(_line("toll_told"), vars)]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1111")
	if int(q.law_bp) != 0:
		said.append(_fill(_line("toll_told_law_more" if int(q.law_bp) > 0 else "toll_told_law_less"), vars))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1113")
	if int(q.pressure_bp) > 0:
		said.append(_fill(_line("toll_told_treasury"), vars))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1115")
	if int(q.war_bp) > 0:
		said.append(_fill(_line("toll_told_war"), vars))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1117")
	if said.size() == 1:
		said.append(_fill(_line("toll_told_calm"), vars))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1119")
	said.append(_fill(_line("toll_told_waived" if bool(q.waived) else "toll_told_sum"), vars))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_answer:1120")
	return " ".join(said)


## The card of the bridge-warden (InteractionCard spec): the toll and every reason for it.
func toll_card(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var q := toll_quote(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1126")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1127")
	var facts: Array[Dictionary] = [{"k": "Toll", "v": "%d cp" % int(q.amount)}, {"k": "Base", "v": "%d cp" % int(q.base)}]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1128")
	if String(q.get("law_reason", "")) != "":
		facts.append({"k": _line("law_fact"), "v": _fill(_line("law_fact_v"), {"law": String(q.law), "reason": String(q.law_reason)})})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1130")
	if int(q.law_bp) != 0:
		facts.append({"k": _line("law_ruler"), "v": "%s%s" % ["+" if int(q.law_bp) > 0 else "-", _pct(absi(int(q.law_bp)))]})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1132")
	if int(q.pressure_bp) > 0:
		facts.append({"k": "Treasury", "v": "%s crowns for %s souls: +%s" % [_num(int(round(float(q.get("treasury", 0.0))))), _num(int(q.get("pop", 0))), _pct(int(q.pressure_bp))]})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1134")
	if int(q.war_bp) > 0:
		facts.append({"k": "War", "v": "%s: +%s" % [_join(q.get("enemies", []) as Array), _pct(int(q.war_bp))]})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1136")
	if bool(q.waived):
		facts.append({"k": "Waived", "v": String(q.waive)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1138")
	if int(st.get("toll_owed", 0)) > 0:
		facts.append({"k": "Owed", "v": "%d cp" % int(st.toll_owed)})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd toll_card:1140")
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
	var zzt := Time.get_ticks_usec()
	var w := _World.new()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _world:1156")
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _world:1157")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _world:1158")
	if ch == null:
		return w
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _world:1160")
	for r_v: Variant in ch.call(&"get_realms"):
		if r_v is Dictionary:
			w.realms[int(r_v["id"])] = r_v
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _world:1163")
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary:
			w.setl[int(s_v["id"])] = s_v
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _world:1166")
	return w


func _policy(rid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _policy:1171")
	if ch != null and ch.has_method(&"get_realm_policy") and rid != 0:
		var p: Variant = ch.call(&"get_realm_policy", rid)
		if p is Dictionary:
			return p
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _policy:1175")
	return {}


## The arterial road whose far end lies most nearly towards settlement `to_sid` (the east highroad when it is here).
func _road_towards(w: _World, from_sid: int, to_sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var a: Dictionary = w.setl.get(from_sid, {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1181")
	var b: Dictionary = w.setl.get(to_sid, {})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1182")
	var d := Vector2(float(int(b.get("x", 0)) - int(a.get("x", 0))), float(int(b.get("z", 0)) - int(a.get("z", 0))))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1183")
	if a.is_empty() or b.is_empty() or d.length() < 1.0:
		return "east_caravan_highroad"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1185")
	var best := "east_caravan_highroad"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1186")
	var best_dot := -INF
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1187")
	for id: String in ["west_bridge_mill", "east_caravan_highroad", "north_quarry_road"]:
		var dot := d.normalized().dot(ROAD_HEADINGS[id] as Vector2)
		if dot > best_dot:
			best_dot = dot
			best = id
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _road_towards:1192")
	return best


func _valley_sid() -> int:
	var zzt := Time.get_ticks_usec()
	return int(session.get(&"active_settlement_id")) if session != null else 0


func _valley_name() -> String:
	var zzt := Time.get_ticks_usec()
	return String(session.call(&"settlement_name", _valley_sid())) if session != null and session.has_method(&"settlement_name") else "the valley"


## Slots standing in the valley's town (sorted).
func _slots_here() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1206")
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1207")
	var nf: Object = s.get(&"notice_feed") if s != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1208")
	if nf == null:
		return out
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1210")
	var locs: Dictionary = s.get(&"slot_locations")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1211")
	var sid := _valley_sid()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1212")
	for slot: int in nf.call(&"slot_ids"):
		if int(locs.get(slot, sid)) == sid:
			out.append(slot)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1215")
	out.sort()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _slots_here:1216")
	return out


## The slot's rep row in realm `rid` (FactionLedger), {} when the ledger does not know it.
func _rank_of(slot: int, rid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _rank_of:1222")
	var fl: FactionLedger = (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _rank_of:1223")
	if fl == null or not fl.has_slot(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _rank_of:1225")
	for fid: String in fl.factions.keys():
		if int((fl.factions[fid] as Dictionary).get("chronicle_faction_id", 0)) == rid:
			return fl.get_faction_rep(slot, fid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _rank_of:1228")
	return {}


func _faction_key(rid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _faction_key:1233")
	var fl: FactionLedger = (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _faction_key:1234")
	if fl == null:
		return ""
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _faction_key:1236")
	for fid: String in fl.factions.keys():
		if int((fl.factions[fid] as Dictionary).get("chronicle_faction_id", 0)) == rid:
			return fid
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _faction_key:1239")
	return ""


func _deed(slot: int, kind: String, magnitude: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _deed_in(int(visit.get("realm", 0)), slot, kind, magnitude)


func _deed_in(rid: int, slot: int, kind: String, magnitude: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _deed_in:1248")
	var fid := _faction_key(rid)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _deed_in:1249")
	if not (prog is ProgressionWorld) or fid == "":
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _deed_in:1251")
	var sid := _valley_sid()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _deed_in:1252")
	var fl := (prog as ProgressionWorld).faction_ledger
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _deed_in:1253")
	if not fl.settlements.has(sid):
		sid = 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _deed_in:1255")
	return (prog as ProgressionWorld).dispatch_deed(slot, fid, kind, sid, magnitude, {"note": "realm_collectors"})


func _holdings_value(slot: int, rid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _holdings_value:1260")
	var book: PropertyDeeds = (prog as ProgressionWorld).property_deeds if prog is ProgressionWorld else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _holdings_value:1261")
	if book == null or not book.has_slot(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _holdings_value:1263")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _holdings_value:1264")
	var total := 0
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _holdings_value:1265")
	for d: Dictionary in book.get_slot_deeds(slot):
		if int((w.setl.get(int(d.settlement_id), {}) as Dictionary).get("owner", 0)) == rid:
			total += int(d.deed_value)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _holdings_value:1268")
	return total


func _purse(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(session)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _purse:1273")
	return mn.purse_of(slot) if mn != null else -1


func _purse_move(slot: int, delta: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(session)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _purse_move:1278")
	return mn.purse_move(slot, delta) if mn != null else false


func _player_name(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return PlayerWords.name_for(slot)


func _st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot):
		slots[slot] = {"arrears": 0, "refusals": 0, "due": {}, "toll_day": -1, "toll_owed": 0, "paid_total": 0, "toll_total": 0}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _st:1288")
	return slots[slot]


func slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (slots.get(slot, {}) as Dictionary).duplicate(true)


func _seed() -> int:
	var zzt := Time.get_ticks_usec()
	return int(session.get(&"world_seed")) if session != null else 1


# ------------------------------------------------------------------ surfaces

func _post_board(hid: String, title: String, text: String, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var bd: Variant = session.get(&"quest_board")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _post_board:1303")
	if not (bd is Object) or bd == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _post_board:1305")
	var procs: Array = (bd as Object).get(&"proclamations")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _post_board:1306")
	procs.push_front({"quest_id": "realm:" + hid, "kind": "collector", "source": "realm", "title": title, "text": text,
		"tick": now, "date": _ChronicleFmt.format_calendar_tick(now), "settlement_id": _valley_sid()})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _post_board:1308")
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _post_board:1309")
	if procs.size() > cap:
		procs.resize(cap)


func _notify(slot: int, entry_key: String, text: String, now: int, importance: float) -> void:
	var zzt := Time.get_ticks_usec()
	var nf: Object = session.get(&"notice_feed")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _notify:1315")
	if nf == null or text == "":
		return
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _notify:1317")
	var bump := int(_ms_bump.get(slot, 0))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _notify:1318")
	_ms_bump[slot] = bump + 1
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _notify:1319")
	var sid := _valley_sid()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _notify:1320")
	nf.call(&"push_notice", slot, entry_key, {"text": text, "settlement_id": sid, "player_settlement_id": sid,
		"in_settlement": true, "tick": now, "now_ms": now * 1000 + bump * int(nf.get(&"toast_min_interval_ms")),
		"importance": importance})


func _rumour(slot: int, rid: String, text: String, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ql: Object = session.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _rumour:1327")
	if ql != null and text != "":
		ql.call(&"record_rumor", slot, {"rumor_id": rid, "settlement_id": _valley_sid(), "tick": now, "text": text})


## The journal (the quest log's discovered rumours, which the Journal page lists).
func _journal(slot: int, rid: String, text: String, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	_rumour(slot, "realm_" + rid, text, now)


func _poll(now: int) -> void:
	var zzt := Time.get_ticks_usec()
	if notice_poll.is_valid() and not _ms_bump.is_empty():
		notice_poll.call(now * 1000)


func _log(kind: String, text: String, now: int, extra: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := {"kind": kind, "text": text, "tick": now}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _log:1343")
	rec.merge(extra)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _log:1344")
	log.append(rec)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _log:1345")
	if log.size() > 64:
		log = log.slice(log.size() - 64)


# ------------------------------------------------------------------ text

const _ChronicleFmt = preload("res://core/chronicle_format.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")


func _texts() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _text.is_empty():
		return _text
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _texts:1358")
	var theme := String(session.get(&"theme_id")) if session != null else "fantasy"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _texts:1359")
	var d: Variant = DataRoot.load_json(TEXT_REL % theme)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _texts:1360")
	if not (d is Dictionary):
		d = DataRoot.load_json(TEXT_DEFAULT)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _texts:1362")
	_text = d if d is Dictionary else {"titles": {}, "lines": {}, "rumours": {}}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _texts:1363")
	return _text


func _colony(rid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _colony:1368")
	if rid == 0 or ch == null or not ch.has_method(&"get_realms"):
		return false
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _colony:1370")
	for r: Variant in ch.call(&"get_realms"):
		if r is Dictionary and int((r as Dictionary).get("id", 0)) == rid:
			return String((r as Dictionary).get("government", "")) == "colony"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _colony:1373")
	return false


func _title(k: String) -> String:
	var zzt := Time.get_ticks_usec()
	if (_texts().get("titles", {}) as Dictionary).has(k + "_colony") and _colony(int(visit.get("realm", 0))):
		k += "_colony"
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _title:1379")
	return String((_texts().get("titles", {}) as Dictionary).get(k, k))


func _line(k: String) -> String:
	var zzt := Time.get_ticks_usec()
	var own := k + "_colony"      # a colony has no crown: its own folk pass the bowl (cloud PR)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _line:1384")
	if (_texts().get("lines", {}) as Dictionary).has(own) and _colony(int(visit.get("realm", 0))):
		k = own
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _line:1386")
	return String((_texts().get("lines", {}) as Dictionary).get(k, k))


func _rumour_line(k: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((_texts().get("rumours", {}) as Dictionary).get(k, k))


## A generated given name for someone who walks into the valley (a collector, a refugee): never a hand-written valley
## person's first name nor the first name of anyone in `others` (full names). Deterministic: the grammar is asked
## again at the next entity until a free name comes (at most 16 tries; then the last answer stands).
func _free_given(cul: String, rule: String, seed_v: int, ent: int, others: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var taken: Dictionary = ValleyNames.hand_first_names()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _free_given:1398")
	var used: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _free_given:1399")
	for o_v: Variant in others:
		used[ValleyNames.first_of(String(o_v))] = true
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _free_given:1401")
	var g := ""
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _free_given:1402")
	for k in 16:
		g = SettlementPeople._name(cul, rule, seed_v, ent + k * 1000003)
		if not taken.has(g) and not used.has(g):
			return g
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _free_given:1406")
	return g


func _road_name(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((_texts().get("roads", {}) as Dictionary).get(id, "road"))


static func _fill(tpl: String, vars: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return RealmWatch.fill(tpl, vars)


## Placeholders only (no sentence case): for clauses set inside a sentence.
static func _sub(tpl: String, vars: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := tpl
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _sub:1420")
	for k: String in vars.keys():
		out = out.replace("{%s}" % k, str(vars[k]))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _sub:1422")
	return out


static func _join(names: Array) -> String:
	var zzt := Time.get_ticks_usec()
	return RealmWatch._join(names)


static func _num(n: int) -> String:
	var zzt := Time.get_ticks_usec()
	return RealmWatch._num(n)


## A share as people say it ("6 in a hundred"): no percent sign in a spoken or written sentence (VOICE.md section 2).
static func _share(bp: int) -> String:
	var zzt := Time.get_ticks_usec()
	if bp < 100:
		return "%s in a hundred" % _pct(bp).trim_suffix("%")
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _share:1437")
	var near := roundi(float(bp) / 100.0)                  # nobody cries "2.26": the card has the figure
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _share:1438")
	var off := bp - near * 100
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _share:1439")
	return "%s%d in a hundred" % ["" if absi(off) < 5 else ("a little over " if off > 0 else "nearly "), near]


static func _pct(bp: int) -> String:
	var zzt := Time.get_ticks_usec()
	if bp % 100 == 0:
		return "%d%%" % (bp / 100)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pct:1445")
	if bp % 10 == 0:
		return "%d.%d%%" % [bp / 100, (bp % 100) / 10]
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd _pct:1447")
	return "%d.%02d%%" % [bp / 100, bp % 100]


# ------------------------------------------------------------------ save (NOTB, mixed)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "NOTB"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := ValleyPeopleSave.encode({"anchor_day": anchor_day, "visit": visit.duplicate(true), "refugees": refugees.duplicate(true),
		"toll_last": toll_last.duplicate(true), "market_bump": market_bump.duplicate(true), "log": log.duplicate(true),
		"last_tick": last_tick})
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd save_shared_dict:1472")
	if not bool(e.ok):
		push_warning("RealmCollectors: cannot save: %s" % String(e.error))
		return {"schema_version": SCHEMA_VERSION}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd save_shared_dict:1475")
	return {"schema_version": SCHEMA_VERSION, "state": e.v}


func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "realm_collectors: unsupported shared section"}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1481")
	reset()
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1482")
	var raw: Variant = (d as Dictionary).get("state", null)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1483")
	if not (raw is Dictionary):
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1485")
	var st: Variant = ValleyPeopleSave.decode(raw)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1486")
	if not (st is Dictionary):
		return {"ok": false, "error": "realm_collectors: undecodable state"}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1488")
	var sd: Dictionary = st
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1489")
	anchor_day = int(sd.get("anchor_day", -1))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1490")
	visit = (sd.get("visit", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1491")
	refugees = (sd.get("refugees", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1492")
	toll_last = (sd.get("toll_last", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1493")
	market_bump = (sd.get("market_bump", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1494")
	log = (sd.get("log", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1495")
	last_tick = int(sd.get("last_tick", -1))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd load_shared_dict:1496")
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd to_dict:1502")
	var e := ValleyPeopleSave.encode(slots[slot])
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd to_dict:1503")
	return {"schema_version": SCHEMA_VERSION, "slot": e.v} if bool(e.ok) else {}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "NOTB.realm_collectors needs a slot"}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd from_dict:1509")
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		slots.erase(int(slot))
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd from_dict:1512")
	if int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "NOTB[%d].realm_collectors: bad schema" % int(slot)}
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd from_dict:1514")
	var v: Variant = ValleyPeopleSave.decode((d as Dictionary).get("slot", {}))
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd from_dict:1515")
	if v is Dictionary:
		slots[int(slot)] = (v as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "realm_collectors.gd from_dict:1517")
	return {"ok": true, "error": ""}
