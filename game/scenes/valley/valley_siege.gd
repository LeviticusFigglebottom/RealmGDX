class_name ValleySiege
extends Node3D
## A Chronicle siege of the walked town (part "war", item 2). The Chronicle decides the siege: a host of a realm at
## war with the town's realm whose goal is the town (Chronicle get_settlements `besieged`; its progress is the
## Chronicle's own, politics.siege_rate). This node makes the walked town look and work like it, and gives the player
## four answers, every one bounded (data/combat/walked_siege.json):
##
##   LOOKS     ValleySiegeProps: the besiegers' camp on the side their host came from (tents, a palisade, a
##             trebuchet and a ram), a banner at the siege lines, rubble at each breach. Built when the siege begins,
##             taken down when it lifts.
##   SHORTAGE  severity = clamp((days besieged - relief_days) / full_days + breaches x breach_sev, 0, 1). After each
##             Chronicle price sync (ValleySession._sync_market_prices_from_chronicle, one line) food costs up to
##             food_price_max_mult, other goods up to other_price_max_mult, and stocks fall to stock_min_frac; from
##             suspend_after_days the market is shut (ValleySurfaces.market_closed_reason: buy and sell refused)
##             unless a truce holds. The loop back: the Chronicle lifts or wins the siege; prices return at the next sync.
##   DEFEND    "Man the walls": a real fight (ValleyBattle.open_local, the instanced battle's soldiers, rows, rout and
##             Kill deeds) of the town's militia and the player's band against an assault party. Held: a day of
##             relief; lost: a breach (at most max_breaches). Once a day.
##   ATTACK    "Join the besiegers' assault": the same fight on the other side, for the besiegers' pay; won: a breach
##             and the pay; the militia the player kills are Kill deeds the town witnesses (crime and memory as ever). A man
##             with ties in the town loses standing, is remembered and is wanted for it (SiegeTurncoat; the card says so).
##   SNEAK     "Slip past the lines with grain": costs coin; a RealmRng counter draw (chance by standing and
##             breaches, bounded) decides; through, the grain reaches the town by the Chronicle's own deliver_grain deed
##             (bounded by the Chronicle's rules) and the stall's grain stock; caught, the coin is lost and the
##             pickets hold the player for hours (the clock runs on). Once a day.
##   RULERS    the ruler of the besieging realm, in his camp, and of the besieged one, in his town, have answers of
##             their own on the same card (SiegeCommand, siege_command.gd): the storm fought by the ladders or the
##             breach, engines, the gates asked for, a sally, the works mended. These, and a passer-by's DEFEND and ATTACK
##             a third as far, move the Chronicle's own siege (RealmBattle.siege_day).
##   AFTER     a town that was besieged shows it for after_days: rubble and stakes, dear food and thin stalls that ease
##             day by day, burnt houses when it was taken or breached (ValleyWorld builds them so), the town's talk (P).
##   BARGAIN   "Ask for terms": a ransom by the besieging host's troops (bounded) buys truce_days: no assault and the
##             market open. The Chronicle's siege goes on (the walked town is not the host's whole war).
## SAVE      the siege's own record (start tick, breaches, relief, the day's assault) and every slot's answers ride in
##           the TRVL chunk (subsystem `valley_siege`); the camp is rebuilt from the Chronicle after a load.
## MULTIPLAYER_READY: answers are per slot (`slots`), the siege is the town's (shared). Draws: RealmRng only.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleySiege"
const META := &"valley_siege_state"
const SUB_NAME := "valley_siege"
const SCHEMA_VERSION := 1
const TOWN_ANCHOR := Vector3(6.5, 0.0, -22.5)     # the notice board (ValleyDeeds.NOTICE_BOARD_POS): the town's middle

var host: Node = null
var auto_tick := true
var last_prompt := ""
var caption_log: Array = []
var props: Node3D = null
var command: SiegeCommand = null
var _ruins: Node3D = null              # what a siege left (ValleySiegeProps.ruins)
var _ruins_of := ""
var _last_tick := -1
var _last_sid := 0
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _prompt_owned := false
var _acc := 0.0


# ------------------------------------------------------------------ the model (on the session, saved)

class State extends RefCounted:
	var siege: Dictionary = {}        # {} or {sid, besieger, realm, besieger_realm, since_tick, breaches, relief_days, assault_day, dir}
	var slots: Dictionary = {}        # slot -> {truce_until_tick, sneak_day, sneaks_ok, sneaks_caught, assaults, sided, bargains}
	var away: Array = []              # sieges the player rode away from that still go on, as `siege`
	var history: Array = []           # closed sieges: {sid, since_tick, end_tick, breaches, outcome, severity_bp, dir_mx, dir_mz}

	func save_chunk_tag() -> String:
		return "TRVL"  # l10n: ok (a tag of the save file)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		return {"schema_version": SCHEMA_VERSION, "siege": siege.duplicate(true), "away": away.duplicate(true), "history": history.duplicate(true)}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary) or int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
			return {"ok": false, "error": "valley_siege shared section: unsupported"}
		var sg: Variant = (d as Dictionary).get("siege", {})
		siege = (sg as Dictionary).duplicate(true) if sg is Dictionary else {}
		for k: String in siege.keys():
			siege[k] = int(siege[k])
		away = []
		for a_v: Variant in ((d as Dictionary).get("away", []) as Array):
			var a: Dictionary = (a_v as Dictionary).duplicate(true)
			for k3: String in a.keys():
				a[k3] = int(a[k3])
			away.append(a)
		var h: Variant = (d as Dictionary).get("history", [])
		history = (h as Array).duplicate(true) if h is Array else []
		for row_v: Variant in history:
			if row_v is Dictionary:
				for k2: String in (row_v as Dictionary).keys():
					if k2 != "outcome":
						row_v[k2] = int(row_v[k2])
		return {"ok": true, "error": ""}

	func to_dict(slot: int) -> Dictionary:
		return (slots.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_siege[%d] is not a Dictionary" % slot}
		var r: Dictionary = {}
		for k: String in (d as Dictionary).keys():
			var v: Variant = (d as Dictionary)[k]
			if k == "turns":                    # storms of his own town: [{ev, sid, realm, host}] (SiegeTurncoat)
				r[k] = (v as Array).map(func(t: Variant) -> Dictionary: return _ints(t)) if v is Array else []
				continue
			r[k] = String(v) if v is String else int(v)
		if r.is_empty():
			slots.erase(slot)
		else:
			slots[slot] = r
		return {"ok": true, "error": ""}

	static func _ints(v: Variant) -> Dictionary:
		var out := {}
		if v is Dictionary:
			for k: String in (v as Dictionary):
				out[k] = int(v[k])
		return out

	func begin_staged_load() -> void:
		siege = {}
		slots = {}
		away = []
		history = []

	func slot_state(slot: int) -> Dictionary:
		if not slots.has(slot):
			slots[slot] = {"truce_until_tick": 0, "sneak_day": -1, "sneaks_ok": 0, "sneaks_caught": 0, "assaults": 0, "sided": "", "bargains": 0}
		return slots[slot]


static func state_of(session: Object) -> State:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd state_of:141")
	if session.has_meta(META):
		var v: Variant = session.get_meta(META)
		if v is State:
			return v as State
	zzt = LoadTrace.zz(zzt, "valley_siege.gd state_of:145")
	var st := State.new()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd state_of:146")
	session.set_meta(META, st)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd state_of:147")
	return st


## ValleySession._register_session_subsystems (one line).
static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd register:153")
	if gs != null:
		(gs as Object).call(&"register_subsystem", SUB_NAME, state_of(session))


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var raw: Variant = DataRoot.load_json("combat/walked_siege.json")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd doc:159")
	return raw if raw is Dictionary else {}


static func words(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _tick_of(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Variant = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _tick_of:168")
	return int((ch as Object).call(&"get_tick")) if ch != null else 0


## Days since the siege began, less relief (whole days).
static func days(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd days:174")
	if st == null or st.siege.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd days:176")
	return maxi(0, (_tick_of(session) - int(st.siege.since_tick)) / 1440)


static func severity(session: Object) -> float:
	var zzt := Time.get_ticks_usec()
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd severity:181")
	if st == null or st.siege.is_empty():
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd severity:183")
	var d := doc()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd severity:184")
	var eff := float(maxi(0, days(session) - int(st.siege.get("relief_days", 0))))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd severity:185")
	return clampf(eff / maxf(1.0, float(d.get("full_days", 10))) + float(int(st.siege.get("breaches", 0))) * float(d.get("breach_sev", 0.1)), 0.0, 1.0)


static func truce_on(session: Object, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd truce_on:190")
	return st != null and int(st.slot_state(slot).get("truce_until_tick", 0)) > _tick_of(session)


## The town's one stall is shut from suspend_after_days, unless a truce bought by any player slot holds.
static func market_shut(session: Object, _slot: int = 0) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd market_shut:196")
	if st == null or st.siege.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege.gd market_shut:198")
	for sl: Variant in st.slots.keys():
		if truce_on(session, int(sl)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_siege.gd market_shut:201")
	return days(session) >= int(doc().get("suspend_after_days", 3))


## After every Chronicle price sync (ValleySession, one line): the siege's shortage on the town's stall.
static func apply_market(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:207")
	if sf == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:209")
	var surf := sf as ValleySurfaces
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:210")
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:211")
	var d := doc()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:212")
	var here := int(session.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:213")
	var on := st != null and not st.siege.is_empty() and int(st.siege.sid) == here
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:214")
	var sev := severity(session) if on else after_severity(session, here)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:215")
	if not on and sev <= 0.0:
		surf.market_closed_reason = ""
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:218")
	var food: Array = d.get("food_goods", ["grain"])
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:219")
	for g: Variant in surf.market.price_mult_bp.keys():
		var top := float(d.get("food_price_max_mult", 2.5)) if String(g) in food else float(d.get("other_price_max_mult", 1.4))
		var m := 1.0 + (top - 1.0) * sev
		surf.market.price_mult_bp[g] = clampi(roundi(float(int(surf.market.price_mult_bp[g])) * m), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:223")
	var keep := 1.0 - (1.0 - float(d.get("stock_min_frac", 0.3))) * sev
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:224")
	for g2: Variant in surf.market.stock.keys():
		surf.market.stock[g2] = maxi(0, roundi(float(int(surf.market.stock[g2])) * keep) + int(st.siege.get("grain_in", 0)) * (1 if on and String(g2) == "grain" else 0))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd apply_market:226")
	surf.market_closed_reason = words("market_shut") if on and market_shut(session) else ""


# ------------------------------------------------------------------ after the siege

## The last siege of town `sid` while the town still shows it: {} or the history row with `age` in days.
static func aftermath(session: Object, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd aftermath:234")
	if st == null or sid == 0 or (not st.siege.is_empty() and int(st.siege.sid) == sid):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd aftermath:236")
	for i in range(st.history.size() - 1, -1, -1):
		var r: Dictionary = st.history[i]
		if int(r.sid) != sid:
			continue
		var age := (_tick_of(session) - int(r.end_tick)) / 1440
		if age < 0 or age >= int(doc().get("after_days", 20)):
			return {}
		var out := r.duplicate()
		out["age"] = age
		return out
	zzt = LoadTrace.zz(zzt, "valley_siege.gd aftermath:246")
	return {}


## The shortage a siege leaves behind, easing to nothing over after_days.
static func after_severity(session: Object, sid: int) -> float:
	var zzt := Time.get_ticks_usec()
	var a := aftermath(session, sid)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd after_severity:252")
	if a.is_empty():
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd after_severity:254")
	return clampf(float(int(a.get("severity_bp", 0))) / 10000.0 * (1.0 - float(int(a.age)) / maxf(1.0, float(doc().get("after_days", 20)))), 0.0, 1.0)


## The site ids (ValleySitePlan) that stand burnt out in town `sid`: one for each breach, all of them where the town was
## taken, and on through the siege itself. ValleyWorld asks when it builds the town.
static func burnt_sites(session: Object, sid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var st := state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd burnt_sites:261")
	var all: Array = doc().get("burnt_sites", [])
	zzt = LoadTrace.zz(zzt, "valley_siege.gd burnt_sites:262")
	if st == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_siege.gd burnt_sites:264")
	if not st.siege.is_empty() and int(st.siege.sid) == sid:
		return all.slice(0, int(st.siege.get("breaches", 0)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd burnt_sites:266")
	var a := aftermath(session, sid)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd burnt_sites:267")
	if a.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_siege.gd burnt_sites:269")
	return all if String(a.get("outcome", "")) == "taken" else all.slice(0, int(a.get("breaches", 0)))


# ------------------------------------------------------------------ the node

static func of(p_host: Node) -> ValleySiege:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:276")
	if n is ValleySiege:
		return n as ValleySiege
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:278")
	var vs := ValleySiege.new()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:279")
	vs.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:280")
	vs.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:281")
	vs.command = SiegeCommand.new(vs)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:282")
	p_host.add_child(vs)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd of:283")
	return vs


func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _session:288")
	return s as Object if s != null and is_instance_valid(s) else null


func state() -> State:
	var zzt := Time.get_ticks_usec()
	return state_of(_session())


func local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	var v: Variant = host.get(&"local_slot") if host != null else 0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd local_slot:297")
	return int(v) if v != null else 0


func is_besieged() -> bool:
	var zzt := Time.get_ticks_usec()
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd is_besieged:302")
	return st != null and not st.siege.is_empty()


## LivingValley._process (one line).
func frame(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:313")
	if s == null or s.get(&"chronicle") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:315")
	var now := _tick_of(s)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:316")
	var here := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:317")
	if now != _last_tick or here != _last_sid:
		_last_tick = now
		_last_sid = here                    # he walked into another town of the country between two minutes
		_poll(s)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:321")
	command.tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:322")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:323")
	if _acc >= 0.2:
		_acc = 0.0
		_sync_props()
		ValleySiegeLook.of(host).step()   # lane N item 26: the town looks and acts besieged (bunting, stalls, people, watch)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd tick:327")
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)


## The Chronicle's word on the town: begun, going on, lifted.
func _poll(s: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var st := state_of(s)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:333")
	var let_go := SiegeTurncoat.let_go(s)         # a town that changed hands hunts nobody for having stormed it
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:334")
	for sl: int in let_go:
		_say(String(let_go[sl]), sl == local_slot())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:336")
	var sid := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:337")
	var me := town_row(s, sid)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:338")
	var besieged := bool(me.get("besieged", false))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:339")
	if not st.siege.is_empty() and int(st.siege.sid) != sid:
		_look_back(s, st)                       # he rode away: the siege he left goes on, or it ended without him
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _poll:341")
	if besieged and st.siege.is_empty():
		var army := {}
		for p_v: Variant in s.chronicle.call(&"get_parties"):
			var p: Dictionary = p_v
			if String(p.get("kind", "")) == "army" and int(p.get("goal", 0)) == sid and int(p.get("owner", 0)) != int(me.get("owner", 0)):
				if army.is_empty() or int(p.id) == int(me.get("besieger", 0)):
					army = p
		begin(s, sid, int(army.get("id", 0)), int(army.get("owner", 0)), int(me.get("owner", 0)),
			Vector2(float(int(army.get("x", 0)) - int(me.get("x", 0))), float(int(army.get("z", 0)) - int(me.get("z", 0)))))
	elif not besieged and not st.siege.is_empty() and not bool(st.siege.get("forced", false)):
		lift(s, "taken" if int(me.get("owner", 0)) == int(st.siege.besieger_realm) else "raised")
	elif besieged and int(me.get("besieger", 0)) != 0:
		st.siege["done_bp"] = roundi(float(me.get("siege_progress", 0.0)) * 10000.0)


## The Chronicle's row of town `sid` (get_settlements), {} when there is none.
static func town_row(s: Object, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == sid:
			return st_v
	zzt = LoadTrace.zz(zzt, "valley_siege.gd town_row:361")
	return {}


## The player left a besieged town. While that siege goes on its record is kept with the town (`away`) and comes back with him.
func _look_back(s: Object, st: State) -> void:
	var zzt := Time.get_ticks_usec()
	var was := st.siege
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _look_back:367")
	var row := town_row(s, int(was.sid))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _look_back:368")
	var sid := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _look_back:369")
	if bool(row.get("besieged", false)) or bool(was.get("forced", false)):
		if not st.away.any(func(a: Dictionary) -> bool: return int(a.sid) == int(was.sid)):
			st.away.append(was)
		st.siege = {}
	else:
		lift(s, "taken" if int(row.get("owner", 0)) == int(was.besieger_realm) else "raised")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _look_back:375")
	for a: Dictionary in st.away.duplicate():
		var r := town_row(s, int(a.sid))
		if not bool(r.get("besieged", false)) and not bool(a.get("forced", false)):
			st.away.erase(a)
			st.history.append(_closed(s, a, "taken" if int(r.get("owner", 0)) == int(a.besieger_realm) else "raised"))
		elif int(a.sid) == sid:
			st.away.erase(a)
			st.siege = a


## The siege begins (the Chronicle's, or the dev/test entry `force`).
func begin(s: Object, sid: int, army: int, besieger_realm: int, realm: int, toward: Vector2, forced := false) -> void:
	var zzt := Time.get_ticks_usec()
	var st := state_of(s)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd begin:388")
	var dir := toward.normalized() if toward.length() > 0.01 else Vector2(1.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd begin:389")
	st.siege = {"sid": sid, "besieger": army, "besieger_realm": besieger_realm, "realm": realm, "since_tick": _tick_of(s),
		"breaches": 0, "relief_days": 0, "assault_day": -1, "dir_mx": roundi(dir.x * 1000.0), "dir_mz": roundi(dir.y * 1000.0), "grain_in": 0}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd begin:391")
	if forced:
		st.siege["forced"] = 1
	zzt = LoadTrace.zz(zzt, "valley_siege.gd begin:393")
	_say(words("began") % [_realm_name(s, besieger_realm), String(s.call(&"settlement_name", sid))], true)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd begin:394")
	(s as Object).call(&"sync_all")


## outcome: "taken", "yielded" (a peace came with the siege all but done) or "raised".
func _closed(s: Object, sg: Dictionary, outcome: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if outcome == "raised" and int(sg.get("done_bp", 0)) >= 9000:
		outcome = "yielded"
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _closed:401")
	var sev := maxf(severity(s), 0.6 if outcome == "taken" else 0.3)      # no siege leaves the larders as they were
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _closed:402")
	return {"sid": int(sg.sid), "since_tick": int(sg.since_tick), "end_tick": _tick_of(s), "breaches": int(sg.breaches), "outcome": outcome,
		"severity_bp": roundi(sev * 10000.0), "dir_mx": int(sg.get("dir_mx", 1000)), "dir_mz": int(sg.get("dir_mz", 0))}


func lift(s: Object, outcome := "raised") -> void:
	var zzt := Time.get_ticks_usec()
	var st := state_of(s)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:408")
	if st.siege.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:410")
	st.history.append(_closed(s, st.siege, outcome))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:411")
	while st.history.size() > 24:
		st.history.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:413")
	var nm := String(s.call(&"settlement_name", int(st.siege.sid)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:414")
	var by := _realm_name(s, int(st.siege.besieger_realm))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:415")
	st.siege = {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:416")
	_say(words("taken") % [nm, by] if outcome == "taken" else words("lifted") % nm, true)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lift:417")
	(s as Object).call(&"sync_all")


## Dev/test entry: the nearest host of a realm at war with the town's lays siege now (as the Chronicle would). The
## Chronicle is not told (it never besieges by this path); `lift` ends it. Returns {ok, army}.
func force() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:424")
	if s == null:
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:426")
	var sid := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:427")
	var me: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:428")
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == sid:
			me = st_v
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:431")
	var realms := {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:432")
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		realms[int((r_v as Dictionary).id)] = r_v
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:434")
	var enemies: Array = Array((realms.get(int(me.get("owner", 0)), {}) as Dictionary).get("enemies", PackedInt64Array()))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:435")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:436")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:437")
	for p_v: Variant in s.chronicle.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) in enemies:
			var d := Vector2(float(int(p.x) - int(me.x)), float(int(p.z) - int(me.z))).length()
			if d < bd:
				bd = d
				best = p
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:444")
	if best.is_empty():
		return {"ok": false, "reason": ScreenWords.w("valley.siege.no_enemy_host")}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:446")
	begin(s, sid, int(best.id), int(best.owner), int(me.get("owner", 0)), Vector2(float(int(best.x) - int(me.x)), float(int(best.z) - int(me.z))), true)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd force:447")
	return {"ok": true, "army": int(best.id)}


func _realm_name(s: Object, rid: int) -> String:
	var zzt := Time.get_ticks_usec()
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary).id) == rid:
			return String((r_v as Dictionary).get("name", ScreenWords.w("valley.siege.the_enemy")))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _realm_name:454")
	return ScreenWords.w("valley.siege.the_enemy")


func _troops(s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var st := state_of(s)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _troops:459")
	for p_v: Variant in s.chronicle.call(&"get_parties"):
		if int((p_v as Dictionary).id) == int(st.siege.get("besieger", 0)):
			return int((p_v as Dictionary).get("troops", 0))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _troops:462")
	return 0


# ------------------------------------------------------------------ places

func _ground(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _ground:469")
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _ground:471")
	return 0.0


func dir() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd dir:476")
	if st == null or st.siege.is_empty():
		return Vector3.RIGHT
	zzt = LoadTrace.zz(zzt, "valley_siege.gd dir:478")
	return _way(Vector3(float(int(st.siege.get("dir_mx", 1000))) / 1000.0, 0.0, float(int(st.siege.get("dir_mz", 0))) / 1000.0).normalized())


const CAMP_ROOM_M := 9.0
var _land: WildCountry.RegionTerrain = null      # the open country as it was designed
var _ways := {}                        # town|direction -> the way out of that town with room for a camp

## The way out of the town the besiegers lie on: theirs; at a town of the open country the nearest to it, on the same side of the town, with
## clear, fairly level ground for the camp and the lines, and not where their own ditch (WarPlaces' siege_lines) already lies.
func _way(d: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var rec := _country_rec()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:489")
	if rec.is_empty():
		return d
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:491")
	var sid := int(rec.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:492")
	var ditch := Vector2.INF
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:493")
	var vl := ValleyLife.of(host)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:494")
	var pl := vl.provider("places") as ValleyPlaces if vl != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:495")
	for p: Dictionary in (pl.plan_list if pl != null else []):
		if String(p["id"]) == "war:siege_lines:%d" % sid:
			ditch = Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:498")
	var key := "%d|%s" % [sid, str(d)]              # chosen once: the camp that stands does not move when a ditch is dug later
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:499")
	if _ways.has(key):
		return _ways[key]
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:501")
	var mid := middle()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:502")
	var best := d
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:503")
	var most := -INF
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:504")
	for k: int in range(-8, 9) if ditch != Vector2.INF else range(-4, 5):      # on the side they came from, further round only past a ditch
		var q := d.rotated(Vector3.UP, deg_to_rad(6.0 * float(k)))
		var score := -float(absi(k)) * 0.15                  # their own way first
		for m: Array in [["camp_dist_m", 70.0, 3.0], ["lines_dist_m", 44.0, 1.0]]:
			var c := mid + q * out_m(float(doc().get(m[0], m[1])), q)
			var lo := INF
			var hi := -INF
			for off: Vector3 in [Vector3.ZERO, Vector3(CAMP_ROOM_M, 0, 0), Vector3(-CAMP_ROOM_M, 0, 0), Vector3(0, 0, CAMP_ROOM_M), Vector3(0, 0, -CAMP_ROOM_M)]:
				var at := c + off
				score -= 0.0 if _clear_at(at.x, at.z) else float(m[2])
				lo = minf(lo, _ground(at.x, at.z))
				hi = maxf(hi, _ground(at.x, at.z))
			score -= maxf(0.0, hi - lo - 3.0) * float(m[2])
			if ditch != Vector2.INF and ditch.distance_to(Vector2(c.x, c.z)) < 45.0:
				score -= 20.0
		if score > most:
			most = score
			best = q
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:522")
	_ways[key] = best
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _way:523")
	return best


## The middle of the town the siege is about, and what the doc's distances (told for Belorgard, whose edge lies `wall_dist_m` out) come to
## round it: a town of the open country is besieged where it stands, its camp as far outside its own wall as Belorgard's is outside its.
func middle() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var rec := _country_rec()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd middle:530")
	if rec.is_empty():
		return TOWN_ANCHOR
	zzt = LoadTrace.zz(zzt, "valley_siege.gd middle:532")
	var c: Vector2 = rec["pos"]
	zzt = LoadTrace.zz(zzt, "valley_siege.gd middle:533")
	return Vector3(c.x, 0.0, c.y)


func out_m(told: float, d: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var rec := _country_rec()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd out_m:538")
	if rec.is_empty():
		return told
	zzt = LoadTrace.zz(zzt, "valley_siege.gd out_m:540")
	var c: Vector2 = rec["pos"]
	zzt = LoadTrace.zz(zzt, "valley_siege.gd out_m:541")
	var edge := 30.0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd out_m:542")
	for g: Vector2 in rec.get("own_ground", PackedVector2Array()):
		edge = maxf(edge, (g - c).dot(Vector2(d.x, d.z)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd out_m:544")
	return edge + 4.0 + told - float(doc().get("wall_dist_m", 24.0))


## The record of the besieged town (else of the one he is in) where it lies out in the country; {} for Belorgard.
func _country_rec() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _country_rec:550")
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _country_rec:551")
	if s == null or not (w is ValleyWorld) or not is_instance_valid(w) or (w as ValleyWorld).region == null or (w as ValleyWorld).region.design == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _country_rec:553")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _country_rec:554")
	var sid := int(st.siege.sid) if st != null and not st.siege.is_empty() else int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _country_rec:555")
	for rec: Dictionary in (w as ValleyWorld).region.design.settlement_recs:
		if int(rec.get("settlement_id", 0)) == sid and sid != 0:
			return rec
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _country_rec:558")
	return {}


func camp_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := middle() + dir() * out_m(float(doc().get("camp_dist_m", 70.0)), dir())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd camp_pos:563")
	p.y = _ground(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd camp_pos:564")
	return p


func lines_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := middle() + dir() * out_m(float(doc().get("lines_dist_m", 44.0)), dir())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lines_pos:569")
	p.y = _ground(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd lines_pos:570")
	return p


## Where the town's works stand across the besiegers' way: the first clear spot of the wall's line, the middle one first.
func wall_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _wall_at(dir())


func _wall_at(d: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var out := middle() + d * out_m(float(doc().get("wall_dist_m", 24.0)), d)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _wall_at:580")
	var side := Vector3(d.z, 0.0, -d.x)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _wall_at:581")
	for off: float in [0.0, 5.0, -5.0, 10.0, -10.0]:
		var p := out + side * off
		if _clear_at(p.x, p.z) and _clear_at(p.x + d.x * 9.0, p.z + d.z * 9.0):
			out = p
			break
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _wall_at:586")
	out.y = _ground(out.x, out.z)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _wall_at:587")
	return out


## No building, water or road at (x, z): a run of the works may stand there.
func _clear_at(x: float, z: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _clear_at:593")
	if w == null or not is_instance_valid(w):
		return true
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _clear_at:595")
	if w is ValleyWorld and (w as ValleyWorld).region != null and not Rect2(-256.0, -256.0, 512.0, 512.0).has_point(Vector2(x, z)):
		if _land == null:
			_land = WildCountry.RegionTerrain.new((w as ValleyWorld).region.get(&"design"), (w as ValleyWorld).hamlet_places)
		return _land.building_clear(x, z) and _land.river_edge(x, z) > 2.0 and _land.road_edge(x, z) > 0.5
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _clear_at:599")
	var l: Variant = (w as Object).get(&"landscape")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _clear_at:600")
	if l is ValleyLandscapeBuilder and not (l as ValleyLandscapeBuilder)._is_building_clear(x, z):
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _clear_at:602")
	return not (w as Object).has_method(&"river_edge_at") or float((w as Object).call(&"river_edge_at", x, z)) > 2.0


## The besiegers themselves: a serjeant by the banner, a picket in the palisade's gap, men at the engines and the tents.
func _man_the_camp() -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown() or props == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:609")
	var men := StandIns.new()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:610")
	men.name = "Besiegers"
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:611")
	men.host = host
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:612")
	props.add_child(men)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:613")
	var d := dir()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:614")
	var side := Vector3(d.z, 0.0, -d.x)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:615")
	var face := atan2(-d.x, -d.z)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:616")
	var c := camp_pos()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:617")
	var l := lines_pos()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:618")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _man_the_camp:619")
	for r: Array in [[l + d * 1.2 - side * 1.0, &"sergeant", &"", 0.0], [l + d * 1.9 + side * 2.6, &"watch", &"spear", 0.1], [c - d * 10.0 - side * 1.1, &"watch", &"spear", 0.0],
			[c - d * 10.0 + side * 1.1, &"watch", &"spear", 0.0], [c - d * 2.0 + side * 4.4, &"watch", &"hammer", 1.4], [c - d * 5.5 - side * 5.4, &"watch", &"spear", -0.6],
			[c + d * 1.5 + side * 1.2, &"watch", &"sack", 2.2], [c + d * 2.4 - side * 0.9, &"sergeant", &"tankard", -1.9]]:
		men.person("besieger_%d" % i, {"role": &"guard", "gear_kit": r[1], "wealth": &"poor"}, StandIns.low_ground(host.get(&"world"), r[0]), face + float(r[3]), &"idle_look", r[2])
		i += 1


func _sync_props() -> void:
	var zzt := Time.get_ticks_usec()
	var on := is_besieged()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_props:628")
	if props != null and on and int(props.get_meta(&"sid", 0)) != int(state().siege.sid):      # another besieged town: its own camp
		props.queue_free()
		props = null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_props:631")
	if on and props == null:
		props = ValleySiegeProps.build(self, middle(), dir(), camp_pos(), lines_pos(), _ground)
		props.set_meta(&"sid", int(state().siege.sid))
		ValleySiegeProps.works(props, wall_pos(), dir(), _ground, _clear_at)
		CampGround.under(props, host.get(&"world"))
		_man_the_camp()
	elif not on and props != null:
		props.queue_free()
		props = null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_props:640")
	if props != null:
		ValleySiegeProps.set_breaches(props, int(state().siege.get("breaches", 0)), wall_pos(), dir(), _ground)
		ValleySiegeProps.set_engines(props, _tick_of(_session()) >= int(state().siege.get("engines_out_until", 0)))
		ValleySiegeProps.set_ladders(props, int(state().siege.get("ladders", 0)) > 0)
	# What the last siege left lies about until the town has mended.
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_props:645")
	var a := aftermath(_session(), int(_session().get(&"active_settlement_id"))) if not on else {}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_props:646")
	var key := "%d|%d" % [int(a.get("sid", 0)), int(a.get("end_tick", 0))] if not a.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_props:647")
	if key != _ruins_of:
		_ruins_of = key
		if _ruins != null:
			_ruins.queue_free()
			_ruins = null
		if key != "":
			var d := Vector3(float(int(a.get("dir_mx", 1000))) / 1000.0, 0.0, float(int(a.get("dir_mz", 0))) / 1000.0).normalized()
			d = _way(d)
			_ruins = ValleySiegeProps.ruins(self, _wall_at(d), d, int(a.get("breaches", 0)), String(a.get("outcome", "")) == "taken", _ground, _clear_at)
			CampGround.under(_ruins, host.get(&"world"))


# ------------------------------------------------------------------ the card at the siege lines

func _leader() -> Node3D:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _leader:663")
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func near_lines() -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _leader()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd near_lines:668")
	if not is_besieged() or a == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege.gd near_lines:670")
	var d := Vector2(a.global_position.x - lines_pos().x, a.global_position.z - lines_pos().z).length()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd near_lines:671")
	return d <= float(doc().get("reach_m", 2.6)) and not ValleyKeyGate.yields(host, d, "", true)   # cloud Z: one press, one owner; foes stand at the lines, they ARE the fight


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var txt := ("[@interact] %s" % words("prompt")) if near_lines() and not _card_open() else ""
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_prompt:676")
	if command.near_climb():
		txt = "[@interact] %s" % command.climb_prompt()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_prompt:678")
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sync_prompt:679")
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _unhandled_input:685")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _unhandled_input:687")
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and command.near_climb():
		command.go_up()
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _unhandled_input:691")
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_lines():
		open_card(local_slot())
		get_viewport().set_input_as_handled()


func _card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func sneak_chance(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd sneak_chance:702")
	var sd: Dictionary = doc().get("sneak", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd sneak_chance:703")
	var stg := WarTip.standing(s, ValleyBattle.of(host).realm_battle().person_of(slot)) if s != null else 1.0
	zzt = LoadTrace.zz(zzt, "valley_siege.gd sneak_chance:704")
	var c := float(sd.get("base_chance", 0.55)) + float(sd.get("per_standing", 0.08)) * (stg - 1.0) + float(sd.get("per_breach", -0.05)) * float(int(state().siege.get("breaches", 0)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd sneak_chance:705")
	c = clampf(c, float(sd.get("min_chance", 0.2)), float(sd.get("max_chance", 0.85)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd sneak_chance:706")
	return sneak_with(s, slot, c)   # cloud SK: roguery.sneak_add


## Cloud SK: a sneak chance `c` with the slot's roguery.sneak_add (at most 0.95).
static func sneak_with(s: Object, slot: int, c: float) -> float:
	var zzt := Time.get_ticks_usec()
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd sneak_with:712")
	return minf(0.95, c + (bk.fx(slot, "roguery.sneak_add") if bk != null else 0.0))


## Cloud SK: the besiegers' pay for a won assault (assault.pay_cp x tactics.assault_pay_mult).
func assault_pay(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return assault_pay_of(_session(), slot)


static func assault_pay_of(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd assault_pay_of:722")
	return roundi(float(int((doc().get("assault", {}) as Dictionary).get("pay_cp", 60))) * (bk.fx(slot, "tactics.assault_pay_mult") if bk != null else 1.0))


## Cloud SK: days of relief a held assault gives (assault.relief_days_on_hold + engineering.relief_add at town scope).
func relief_on_hold(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return relief_of(_session(), slot)


static func relief_of(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege.gd relief_of:732")
	return int((doc().get("assault", {}) as Dictionary).get("relief_days_on_hold", 1)) + roundi(bk.fx(slot, "engineering.relief_add", "town") if bk != null else 0.0)


func ransom_cp() -> int:
	var zzt := Time.get_ticks_usec()
	var bd: Dictionary = doc().get("bargain", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd ransom_cp:737")
	return clampi(_troops(_session()) * int(bd.get("cp_per_troop", 2)), int(bd.get("min_cp", 40)), int(bd.get("max_cp", 400)))


func _coin(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _coin:742")
	return int(s.surfaces.coin_of(slot)) if s != null and s.surfaces.has_player(slot) else 0


func choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:747")
	if not is_besieged():
		return out
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:749")
	if command.side(slot) != "":
		return command.choices(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:751")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:752")
	var d := doc()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:753")
	var today := _tick_of(s) / 1440
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:754")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:755")
	var ss := st.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:756")
	var truce := truce_on(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:757")
	var assault_free := int(st.siege.get("assault_day", -1)) != today and not truce and not ValleyBattle.of(host).is_active()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:758")
	var sd: Dictionary = d.get("sneak", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:759")
	var bd: Dictionary = d.get("bargain", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:760")
	out.append({"id": "defend", "text": words("defend"), "hint": "" if assault_free else (words("truce_on") % (int(ss.truce_until_tick) / 1440) if truce else words("once_a_day")),
		"enabled": assault_free})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:762")
	out.append({"id": "attack", "text": words("attack") % assault_pay(slot), "hint": SiegeTurncoat.hint(s, slot, int(st.siege.sid), int(st.siege.besieger), String(s.call(&"settlement_name", int(st.siege.sid)))) if assault_free else words("once_a_day"), "enabled": assault_free})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:763")
	var sneak_free := int(ss.get("sneak_day", -1)) != today
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:764")
	out.append({"id": "sneak", "text": words("sneak") % [int(sd.get("cost_cp", 30)), roundi(sneak_chance(slot) * 100.0)],
		"hint": "" if sneak_free else words("once_a_day"), "enabled": sneak_free and _coin(slot) >= int(sd.get("cost_cp", 30))})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:766")
	var r := ransom_cp()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:767")
	out.append({"id": "bargain", "text": words("bargain") % [r, int(bd.get("truce_days", 3))], "hint": words("truce_on") % (int(ss.truce_until_tick) / 1440) if truce else "",
		"enabled": not truce and _coin(slot) >= r})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:769")
	out.append({"id": "leave", "text": words("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choices:770")
	return out


func open_card(slot: int, notice: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:775")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SiegeCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:781")
	_card.bind(host.get(&"hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:782")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:783")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:784")
	var br := _realm_name(s, int(st.siege.besieger_realm))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:785")
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:786")
	if command.side(slot) != "":
		_card.present({"title": words("title"), "subtitle": words("subtitle") % [br, town], "body": command.body(slot), "facts": command.facts(slot),
			"notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
		if host.has_method(&"sync_modal_input_state"):
			host.call(&"sync_modal_input_state", true)
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:792")
	_card.present({"title": words("title"), "subtitle": words("subtitle") % [br, town], "body": words("body") % [br, days(s) + 1],
		"facts": [{"k": ScreenWords.w("valley.siege.breaches"), "v": str(int(st.siege.breaches))}, {"k": ScreenWords.w("valley.deeds_presenter.shortage"), "v": "%d%%" % roundi(severity(s) * 100.0)},
			{"k": ScreenWords.w("valley.siege.market"), "v": "shut" if market_shut(s, slot) else "open"}, {"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_coin(slot))}],
		"notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd open_card:796")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_card_choice:804")
	var r := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_card_choice:805")
	if bool(r.get("fight", false)) or not is_besieged() or bool(r.get("gone", false)):
		_card.dismiss()             # the fight is on the field now, or the siege is behind him
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_card_choice:808")
	open_card(_card_slot, {"title": words("title"), "text": String(r.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the four answers

func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if command.side(slot) != "":
		return command.choose(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choose:821")
	var ok := false
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choose:822")
	for c: Dictionary in choices(slot):
		if String(c.id) == id:
			ok = bool(c.enabled)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choose:825")
	if not ok:
		return {"ok": false, "error": "not offered", "line": words("once_a_day")}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choose:827")
	match id:
		"defend":
			return _assault(slot, true)
		"attack":
			return _assault(slot, false)
		"sneak":
			return _sneak(slot)
		"bargain":
			return _bargain(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd choose:836")
	return {"ok": false}


func _assault(slot: int, defend: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:841")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:842")
	var ad: Dictionary = doc().get("assault", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:843")
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:844")
	var br := _realm_name(s, int(st.siege.besieger_realm))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:845")
	st.siege["assault_day"] = _tick_of(s) / 1440
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:846")
	var ss := st.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:847")
	ss["assaults"] = int(ss.get("assaults", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:848")
	ss["sided"] = "town" if defend else "besiegers"
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:849")
	var tn := int(ad.get("town_n", 5))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:850")
	var bn := EarthWaysSiege.besiegers(s, int(ad.get("besieger_n", 5)))   # lane DG ways: fewer with their stakes down
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:851")
	var center := middle() + dir() * out_m(float(doc().get("lines_dist_m", 44.0)) - 14.0, dir())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:852")
	center.y = _ground(center.x, center.z)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:853")
	var face := dir() if defend else -dir()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:854")
	var d := {"why": "siege_assault", "names": [ScreenWords.w("valley.siege.the_militia_of", {"town": town}), br] if defend else [br, ScreenWords.w("valley.siege.the_militia_of", {"town": town})],
		"n": [tn, bn] if defend else [bn, tn], "realms": [int(st.siege.realm), int(st.siege.besieger_realm)] if defend else [int(st.siege.besieger_realm), int(st.siege.realm)],
		"center": center, "dir": face, "on_battle_over": _on_assault_closed.bind(slot, defend),
		"open_text": ScreenWords.w("valley.siege.the_besiegers_come_at_the_walls", {"town": town}) if defend else ScreenWords.w("valley.siege.you_go_at_the_walls_of_with_the", {"town": town})}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:858")
	var r := ValleyBattle.of(host).open_local(slot, d)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:859")
	r["fight"] = bool(r.get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:860")
	if bool(r.fight) and not defend:
		var turned := SiegeTurncoat.storm(s, slot, int(st.siege.sid), int(st.siege.realm), int(st.siege.besieger), center, town)
		if not turned.is_empty():
			_say(SiegeTurncoat.text("again" if bool(turned.again) else "told", {"town": town}), slot == local_slot())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _assault:864")
	return r


func _on_assault_closed(outcome: int, lost: Array, b: Dictionary, slot: int, defend: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:869")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:870")
	if st.siege.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:872")
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:873")
	var won := outcome == RealmBattle.OUT_OURS
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:874")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:875")
	if defend:
		if won:
			st.siege["relief_days"] = int(st.siege.get("relief_days", 0)) + relief_on_hold(slot)
			line = words("held") % town
		else:
			st.siege["breaches"] = mini(int(doc().get("max_breaches", 3)), int(st.siege.get("breaches", 0)) + 1)
			line = words("breached") % town
	else:
		if won:
			st.siege["breaches"] = mini(int(doc().get("max_breaches", 3)), int(st.siege.get("breaches", 0)) + 1)
			var pay := assault_pay(slot)
			_pay(slot, pay)
			line = words("attack_won") % pay
		else:
			line = words("attack_lost")
	# The Chronicle's own siege feels it too, a third as far as when a ruler leads (OP_P_BATTLE, BP_SIEGE).
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:891")
	if not bool(st.siege.get("forced", false)):
		ValleyBattle.of(host).realm_battle().siege_day(slot, int(st.siege.besieger), int(st.siege.sid), SiegeCommand.ACT_STORM, outcome, defend,
			RealmBattle.pack_counts(int(b.n[0]), int(lost[0]), int(b.n[1]), int(lost[1])))
		_last_tick = -1
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:895")
	(s as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:896")
	_say(line, slot == local_slot())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _on_assault_closed:897")
	return line


func _pay(slot: int, cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _pay:902")
	s.surfaces.credit_coin(slot, cp)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _pay:903")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _pay:905")
	if s.deeds != null and slot == local_slot():
		s.deeds.reconcile_purse(slot)


func _sneak(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:911")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:912")
	var sd: Dictionary = doc().get("sneak", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:913")
	var today := _tick_of(s) / 1440
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:914")
	var ss := st.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:915")
	ss["sneak_day"] = today
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:916")
	var cost := int(sd.get("cost_cp", 30))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:917")
	var p := sneak_chance(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:918")
	var seed_v := int(s.get(&"world_seed")) if s.get(&"world_seed") != null else 1
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:919")
	var through := RealmRng.draw_chance(seed_v, 7001 + slot, RealmRng.STREAM_POL_WAR, today, int(ss.get("sneaks_ok", 0)) + int(ss.get("sneaks_caught", 0)), p)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:920")
	_pay(slot, -cost)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:921")
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:922")
	var clock: Variant = host.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:923")
	var res := {"ok": true, "through": through, "chance": p}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:924")
	if through:
		ss["sneaks_ok"] = int(ss.get("sneaks_ok", 0)) + 1
		var grain := int(sd.get("grain", 600))
		var rec: Dictionary = s.deeds.call(&"record", slot, &"Gift", {"chronicle": "deliver_grain", "amount": grain,
			"settlement_id": int(st.siege.sid), "magnitude": 0.6, "subkind": "siege_grain"}) if s.deeds != null else {}
		res["chronicle_ok"] = bool(rec.get("chronicle_ok", false))
		st.siege["grain_in"] = int(st.siege.get("grain_in", 0)) + maxi(1, grain / 100)
		res["line"] = words("sneak_ok") % town
	else:
		ss["sneaks_caught"] = int(ss.get("sneaks_caught", 0)) + 1
		res["line"] = words("sneak_caught")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:935")
	if clock is LivingClock and is_instance_valid(clock):       # the sky's hours with the Chronicle's
		ValleyOrientation.pass_minutes(host, 60 * int(sd.get("hours", 4) if through else sd.get("caught_hours", 8)))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:937")
	(s as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:938")
	_say(String(res.line), slot == local_slot())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _sneak:939")
	return res


func _bargain(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:944")
	var st := state()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:945")
	var bd: Dictionary = doc().get("bargain", {})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:946")
	var r := ransom_cp()
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:947")
	if _coin(slot) < r:
		return {"ok": false, "error": "short"}
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:949")
	_pay(slot, -r)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:950")
	var ss := st.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:951")
	var days_n := int(bd.get("truce_days", 3))
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:952")
	ss["truce_until_tick"] = _tick_of(s) + days_n * 1440
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:953")
	ss["bargains"] = int(ss.get("bargains", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:954")
	if s.deeds != null:
		s.deeds.call(&"record", slot, &"Mediate", {"magnitude": 0.5, "subkind": "siege_terms", "coin": r})
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:956")
	(s as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:957")
	var line := words("truce") % [r, days_n]
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:958")
	_say(line, slot == local_slot())
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _bargain:959")
	return {"ok": true, "ransom": r, "line": line}


func _say(text: String, local: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "" or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _say:965")
	caption_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _say:966")
	if not local:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _say:968")
	var cs: Variant = host.get(&"caption_strip")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _say:969")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"siege", text, SoundBank.BUS_VOICE, "", false)
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _say:971")
	var h: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_siege.gd _say:972")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)
