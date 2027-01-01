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
##   ASKED     the serjeant of the watch at the town's works asks for DEFEND and SNEAK, with the reason and the days left; ATTACK and
##             BARGAIN are to be had at the besiegers' banner (SiegeWatch: the journal's record and the thanks too).
##   AFTER     a town that was besieged shows it for after_days: rubble and stakes, dear food and thin stalls that ease
##             day by day, burnt houses when it was taken or breached (ValleyWorld builds them so), the town's talk (P).
##   BARGAIN   "Ask for terms": a ransom by the besieging host's troops (bounded) buys truce_days: no assault and the
##             market open. The Chronicle's siege goes on (the walked town is not the host's whole war).
## SAVE      the siege's own record (start tick, breaches, relief, the day's assault) and every slot's answers ride in
##           the TRVL chunk (subsystem `valley_siege`); the camp is rebuilt from the Chronicle after a load.
## MULTIPLAYER_READY: answers are per slot (`slots`), the siege is the town's (shared). Draws: RealmRng only.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")
const _FreeGoal := preload("res://scenes/valley/free_goal.gd")
const NODE_NAME := "ValleySiege"
const WORKS_HALF_M := 10.0          # half the breadth of the works across the besiegers' way (_wall_at looks so far to each side)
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
var asks: SiegeWatch = null             # the serjeant who asks for the town's side
var _at := "lines"                      # whose card is open: "lines" the besiegers' banner, "watch" the serjeant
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
	if session == null:
		return null
	if session.has_meta(META):
		var v: Variant = session.get_meta(META)
		if v is State:
			return v as State
	var st := State.new()
	session.set_meta(META, st)
	return st


## ValleySession._register_session_subsystems (one line).
static func register(session: Object) -> void:
	var gs: Variant = session.get(&"game_session")
	if gs != null:
		(gs as Object).call(&"register_subsystem", SUB_NAME, state_of(session))


static func doc() -> Dictionary:
	var raw: Variant = DataRoot.load_json("combat/walked_siege.json")
	return raw if raw is Dictionary else {}


static func words(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _tick_of(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) if ch != null else 0


## Days since the siege began, less relief (whole days).
static func days(session: Object) -> int:
	var st := state_of(session)
	if st == null or st.siege.is_empty():
		return 0
	return maxi(0, (_tick_of(session) - int(st.siege.since_tick)) / 1440)


static func severity(session: Object) -> float:
	var st := state_of(session)
	return severity_of(session, st.siege) if st != null else 0.0


## The shortage of one siege's record: the walked one, or one he rode away from (`away`).
static func severity_of(session: Object, sg: Dictionary) -> float:
	if sg.is_empty():
		return 0.0
	var d := doc()
	var eff := float(maxi(0, maxi(0, (_tick_of(session) - int(sg.since_tick)) / 1440) - int(sg.get("relief_days", 0))))
	return clampf(eff / maxf(1.0, float(d.get("full_days", 10))) + float(int(sg.get("breaches", 0))) * float(d.get("breach_sev", 0.1)), 0.0, 1.0)


static func truce_on(session: Object, slot: int) -> bool:
	var st := state_of(session)
	return st != null and int(st.slot_state(slot).get("truce_until_tick", 0)) > _tick_of(session)


## The town's one stall is shut from suspend_after_days, unless a truce bought by any player slot holds.
static func market_shut(session: Object, _slot: int = 0) -> bool:
	var st := state_of(session)
	if st == null or st.siege.is_empty():
		return false
	for sl: Variant in st.slots.keys():
		if truce_on(session, int(sl)):
			return false
	return days(session) >= int(doc().get("suspend_after_days", 3))


## Town `sid` is the besieged one he is in, and a truce holds there.
static func under_truce(session: Object, sid: int) -> bool:
	var st := state_of(session)
	return st != null and not st.siege.is_empty() and int(st.siege.sid) == sid and st.slots.keys().any(func(sl: Variant) -> bool: return truce_on(session, int(sl)))


## After every Chronicle price sync (ValleySession, one line): the siege's shortage on the town's stall.
static func apply_market(session: Object) -> void:
	var sf: Variant = session.get(&"surfaces") if session != null else null
	if sf == null:
		return
	var surf := sf as ValleySurfaces
	var st := state_of(session)
	var d := doc()
	_press_country(session, surf, st)
	var here := int(session.get(&"active_settlement_id"))
	var on := st != null and not st.siege.is_empty() and int(st.siege.sid) == here
	var sev := severity(session) if on else after_severity(session, here)
	if not on and sev <= 0.0:
		surf.market_closed_reason = ""
		return
	var food: Array = d.get("food_goods", ["grain"])
	for g: Variant in surf.market.price_mult_bp.keys():
		var top := float(d.get("food_price_max_mult", 2.5)) if String(g) in food else float(d.get("other_price_max_mult", 1.4))
		var m := 1.0 + (top - 1.0) * sev
		surf.market.price_mult_bp[g] = clampi(roundi(float(int(surf.market.price_mult_bp[g])) * m), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	var keep := 1.0 - (1.0 - float(d.get("stock_min_frac", 0.3))) * sev
	for g2: Variant in surf.market.stock.keys():
		surf.market.stock[g2] = maxi(0, roundi(float(int(surf.market.stock[g2])) * keep) + int(st.siege.get("grain_in", 0)) * (1 if on and String(g2) == "grain" else 0))
	surf.market_closed_reason = words("market_shut") if on and market_shut(session) else ""


## The same shortage for the country's own markets (SettlementServices.open_market reads it): the siege he stands in, those he rode
## away from, and what the ended ones left. Before, only the board of the walked town knew of a siege: the counters of a besieged
## country town sold at the usual price.
static func _press_country(session: Object, surf: ValleySurfaces, st: State) -> void:
	surf.siege_press = {}
	if st == null or planted_blind_stalls:
		return
	var sieges := {}
	for a: Dictionary in st.away + ([st.siege] if not st.siege.is_empty() else []):
		sieges[int(a.sid)] = a
	for r: Dictionary in st.history:
		if not sieges.has(int(r.sid)):
			sieges[int(r.sid)] = {}
	for sid: int in sieges:
		var sg: Dictionary = sieges[sid]
		var sev := severity_of(session, sg) if not sg.is_empty() else after_severity(session, sid)
		if sg.is_empty() and sev <= 0.0:
			continue
		var d := doc()
		var shut := not sg.is_empty() and (market_shut(session) if sg == st.siege else true)
		surf.siege_press[sid] = {"food": 1.0 + (float(d.get("food_price_max_mult", 2.5)) - 1.0) * sev,
			"other": 1.0 + (float(d.get("other_price_max_mult", 1.4)) - 1.0) * sev,
			"keep": 1.0 - (1.0 - float(d.get("stock_min_frac", 0.3))) * sev, "grain_in": int(sg.get("grain_in", 0)),
			"shut": words("market_shut") if shut else ""}


static var planted_blind_stalls := false      # tests: the country's stalls know nothing of a siege, as before


## What the siege of town `sid` makes of a good's price there (1 without one).
static func press_on(surf: ValleySurfaces, sid: int, good: String) -> float:
	var p: Dictionary = surf.siege_press.get(sid, {})
	return float(p.get("food" if good in (doc().get("food_goods", ["grain"]) as Array) else "other", 1.0)) if not p.is_empty() else 1.0


# ------------------------------------------------------------------ after the siege

## The last siege of town `sid` while the town still shows it: {} or the history row with `age` in days.
static func aftermath(session: Object, sid: int) -> Dictionary:
	var st := state_of(session)
	if st == null or sid == 0 or (not st.siege.is_empty() and int(st.siege.sid) == sid):
		return {}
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
	return {}


## The shortage a siege leaves behind, easing to nothing over after_days.
static func after_severity(session: Object, sid: int) -> float:
	var a := aftermath(session, sid)
	if a.is_empty():
		return 0.0
	return clampf(float(int(a.get("severity_bp", 0))) / 10000.0 * (1.0 - float(int(a.age)) / maxf(1.0, float(doc().get("after_days", 20)))), 0.0, 1.0)


## The site ids (ValleySitePlan) that stand burnt out in town `sid`: one for each breach, all of them where the town was
## taken, and on through the siege itself. ValleyWorld asks when it builds the town.
static func burnt_sites(session: Object, sid: int) -> Array:
	var st := state_of(session)
	var all: Array = doc().get("burnt_sites", [])
	if st == null:
		return []
	if not st.siege.is_empty() and int(st.siege.sid) == sid:
		return all.slice(0, int(st.siege.get("breaches", 0)))
	var a := aftermath(session, sid)
	if a.is_empty():
		return []
	return all if String(a.get("outcome", "")) == "taken" else all.slice(0, int(a.get("breaches", 0)))


# ------------------------------------------------------------------ the node

static func of(p_host: Node) -> ValleySiege:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleySiege:
		return n as ValleySiege
	var vs := ValleySiege.new()
	vs.name = NODE_NAME
	vs.host = p_host
	vs.command = SiegeCommand.new(vs)
	vs.asks = SiegeWatch.new(vs)
	p_host.add_child(vs)
	return vs


func _session() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func state() -> State:
	return state_of(_session())


func local_slot() -> int:
	var v: Variant = host.get(&"local_slot") if host != null else 0
	return int(v) if v != null else 0


func is_besieged() -> bool:
	var st := state()
	return st != null and not st.siege.is_empty()


## LivingValley._process (one line).
func frame(dt: float) -> void:
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	var s := _session()
	if s == null or s.get(&"chronicle") == null:
		return
	var now := _tick_of(s)
	var here := int(s.get(&"active_settlement_id"))
	if now != _last_tick or here != _last_sid:
		_last_tick = now
		_last_sid = here                    # he walked into another town of the country between two minutes
		_poll(s)
	command.tick(dt)
	_acc += dt
	if _acc >= 0.2:
		_acc = 0.0
		_sync_props()
		ValleySiegeLook.of(host).step()   # lane N item 26: the town looks and acts besieged (bunting, stalls, people, watch)
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)


## The Chronicle's word on the town: begun, going on, lifted.
func _poll(s: Object) -> void:
	var st := state_of(s)
	var let_go := SiegeTurncoat.let_go(s)         # a town that changed hands hunts nobody for having stormed it
	for sl: int in let_go:
		_say(String(let_go[sl]), sl == local_slot())
	var sid := int(s.get(&"active_settlement_id"))
	var me := town_row(s, sid)
	var besieged := bool(me.get("besieged", false))
	var sack := 0 if st.siege.is_empty() else note_sack(s, st.siege)
	if not st.siege.is_empty() and int(st.siege.sid) != sid:
		_look_back(s, st)                       # he rode away: the siege he left goes on, or it ended without him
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
		if int(st.siege.sid) == sid:
			SiegeWatch.watch_pace(st.siege, _tick_of(s))
			for sl: int in st.slots:
				asks.refresh(sl)
		if sack != 0 and int(st.siege.sid) == sid:      # sacked, and another host lies before it still
			_say(words("sacked") % [String(s.call(&"settlement_name", sid)), _realm_name(s, sack)], true)


## Cloud U: a realm that holds all its land allows storms a town and does not keep it: the Chronicle has it sacked, the host goes and the
## owner is the same. That was told as "the siege is lifted". Marks it on the record of the siege `sg` (`sacked`: whose host) with a breach;
## the realm when it is news, else 0. Reads only what the Chronicle has written since it last looked.
static func note_sack(s: Object, sg: Dictionary) -> int:
	var ch: Variant = s.get(&"chronicle")
	if planted_no_sack or not (ch is Object) or not (ch as Object).has_method(&"event_count"):
		return 0
	var n := int((ch as Object).call(&"event_count"))
	var from := int(sg.get("ev_seen", maxi(0, n - 4096)))      # a siege of an older save looks a little way back
	sg["ev_seen"] = n
	var by := 0
	if from >= n:
		return 0
	for ev: Dictionary in (ch as Object).call(&"events_since", from, 0.5, false):
		if E.EVENT_KINDS[int(ev.get("kind", 0))] == &"Sacked" and int(ev.get("place", 0)) == int(sg.sid) and int(ev.get("tick", 0)) >= int(sg.since_tick):
			var who: PackedInt64Array = ev.get("realms", PackedInt64Array())
			by = int(who[0]) if not who.is_empty() else int(sg.get("besieger_realm", 0))
			sg["sacked"] = by
			sg["breaches"] = mini(int(doc().get("max_breaches", 3)), int(sg.get("breaches", 0)) + 1)
	return by


static var planted_told_twice := false   # tests: the herald's word, the banner's and the fight's each say it again, as before
static var planted_no_sack := false      # tests: a sacked town is told as one whose siege was lifted, as before


## The Chronicle's row of town `sid` (get_settlements), {} when there is none.
static func town_row(s: Object, sid: int) -> Dictionary:
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == sid:
			return st_v
	return {}


## The player left a besieged town. While that siege goes on its record is kept with the town (`away`) and comes back with him.
func _look_back(s: Object, st: State) -> void:
	var was := st.siege
	var row := town_row(s, int(was.sid))
	var sid := int(s.get(&"active_settlement_id"))
	if bool(row.get("besieged", false)) or bool(was.get("forced", false)):
		if not st.away.any(func(a: Dictionary) -> bool: return int(a.sid) == int(was.sid)):
			st.away.append(was)
		st.siege = {}
	else:
		lift(s, "taken" if int(row.get("owner", 0)) == int(was.besieger_realm) else "raised")
	for a: Dictionary in st.away.duplicate():
		note_sack(s, a)
		var r := town_row(s, int(a.sid))
		if not bool(r.get("besieged", false)) and not bool(a.get("forced", false)):
			st.away.erase(a)
			var end := _closed(s, a, "taken" if int(r.get("owner", 0)) == int(a.besieger_realm) else "raised")
			st.history.append(end)
			for sl: int in st.slots:
				asks.over(sl, a, String(end.outcome), _tick_of(s))
		elif int(a.sid) == sid:
			st.away.erase(a)
			st.siege = a


## The siege begins (the Chronicle's, or the dev/test entry `force`).
func begin(s: Object, sid: int, army: int, besieger_realm: int, realm: int, toward: Vector2, forced := false) -> void:
	var st := state_of(s)
	var dir := toward.normalized() if toward.length() > 0.01 else Vector2(1.0, 0.0)
	st.siege = {"sid": sid, "besieger": army, "besieger_realm": besieger_realm, "realm": realm, "since_tick": _tick_of(s),
		"breaches": 0, "relief_days": 0, "assault_day": -1, "dir_mx": roundi(dir.x * 1000.0), "dir_mz": roundi(dir.y * 1000.0), "grain_in": 0,
		"ev_seen": int((s.get(&"chronicle") as Object).call(&"event_count")) if s.get(&"chronicle") is Object and (s.get(&"chronicle") as Object).has_method(&"event_count") else 0}
	if forced:
		st.siege["forced"] = 1
	# Told once: whoever came here past the herald's word, or under it, sees the camp.
	var rw: Variant = s.get(&"realm_watch")
	if planted_told_twice or not (rw is Object) or not ((rw as Object).get(&"proclaimed") as Dictionary).has("siege|%d|%d" % [sid, army]):
		_say(words("began") % [_realm_name(s, besieger_realm), String(s.call(&"settlement_name", sid))] + _where_the_lines_are(), true)
	(s as Object).call(&"sync_all")


## Where somebody who wants to help has to go (cloud W: the siege was cried, and nothing said that there is anything to be done about it).
## "" to a ruler in it, whose captains ask him themselves.
func _where_the_lines_are() -> String:
	if command == null or command.side(local_slot()) != "":
		return ""
	var d := dir()
	return " " + words("where") % _FreeGoal.way_words(Vector2.ZERO, Vector2(d.x, d.z))


## outcome: "taken", "sacked" (stormed and left), "yielded" (a peace came with the siege all but done) or "raised".
func _closed(s: Object, sg: Dictionary, outcome: String) -> Dictionary:
	if outcome == "raised" and int(sg.get("sacked", 0)) != 0:
		outcome = "sacked"
	elif outcome == "raised" and int(sg.get("done_bp", 0)) >= 9000:
		outcome = "yielded"
	var sev := maxf(severity(s), 0.6 if outcome in ["taken", "sacked"] else 0.3)      # no siege leaves the larders as they were
	return {"sid": int(sg.sid), "since_tick": int(sg.since_tick), "end_tick": _tick_of(s), "breaches": int(sg.breaches), "outcome": outcome, "besieger_realm": int(sg.get("besieger_realm", 0)),
		"severity_bp": roundi(sev * 10000.0), "dir_mx": int(sg.get("dir_mx", 1000)), "dir_mz": int(sg.get("dir_mz", 0))}


func lift(s: Object, outcome := "raised") -> void:
	var st := state_of(s)
	if st.siege.is_empty():
		return
	var end := _closed(s, st.siege, outcome)
	st.history.append(end)
	while st.history.size() > 24:
		st.history.pop_front()
	var nm := String(s.call(&"settlement_name", int(st.siege.sid)))
	var by := _realm_name(s, int(st.siege.besieger_realm))
	var robbed := int(st.siege.get("sacked", 0))
	var told := false
	for sl: int in st.slots:
		told = asks.over(sl, st.siege, String(end.outcome), _tick_of(s)) and sl == local_slot() or told
	st.siege = {}
	_say("" if told else words("taken") % [nm, by] if outcome == "taken" else (words("sacked_gone") % [nm, _realm_name(s, robbed)] if robbed != 0 else words("lifted") % nm), true)
	(s as Object).call(&"sync_all")


## Dev/test entry: the nearest host of a realm at war with the town's lays siege now (as the Chronicle would). The
## Chronicle is not told (it never besieges by this path); `lift` ends it. Returns {ok, army}.
func force() -> Dictionary:
	var s := _session()
	if s == null:
		return {"ok": false}
	var sid := int(s.get(&"active_settlement_id"))
	var me: Dictionary = {}
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == sid:
			me = st_v
	var realms := {}
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		realms[int((r_v as Dictionary).id)] = r_v
	var enemies: Array = Array((realms.get(int(me.get("owner", 0)), {}) as Dictionary).get("enemies", PackedInt64Array()))
	var best := {}
	var bd := INF
	for p_v: Variant in s.chronicle.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) == "army" and int(p.get("owner", 0)) in enemies:
			var d := Vector2(float(int(p.x) - int(me.x)), float(int(p.z) - int(me.z))).length()
			if d < bd:
				bd = d
				best = p
	if best.is_empty():
		return {"ok": false, "reason": ScreenWords.w("valley.siege.no_enemy_host")}
	begin(s, sid, int(best.id), int(best.owner), int(me.get("owner", 0)), Vector2(float(int(best.x) - int(me.x)), float(int(best.z) - int(me.z))), true)
	return {"ok": true, "army": int(best.id)}


func _realm_name(s: Object, rid: int) -> String:
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary).id) == rid:
			return String((r_v as Dictionary).get("name", ScreenWords.w("valley.siege.the_enemy")))
	return ScreenWords.w("valley.siege.the_enemy")


func _troops(s: Object) -> int:
	var st := state_of(s)
	for p_v: Variant in s.chronicle.call(&"get_parties"):
		if int((p_v as Dictionary).id) == int(st.siege.get("besieger", 0)):
			return int((p_v as Dictionary).get("troops", 0))
	return 0


# ------------------------------------------------------------------ places

func _ground(x: float, z: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return 0.0


func dir() -> Vector3:
	var st := state()
	if st == null or st.siege.is_empty():
		return Vector3.RIGHT
	return _way(Vector3(float(int(st.siege.get("dir_mx", 1000))) / 1000.0, 0.0, float(int(st.siege.get("dir_mz", 0))) / 1000.0).normalized())


## The side they lay on in the last siege of the town he is in.
func last_dir() -> Vector3:
	var a := aftermath(_session(), int(_session().get(&"active_settlement_id")))
	return _way(Vector3(float(int(a.get("dir_mx", 1000))) / 1000.0, 0.0, float(int(a.get("dir_mz", 0))) / 1000.0).normalized())


const CAMP_ROOM_M := 9.0
var _land: WildCountry.RegionTerrain = null      # the open country as it was designed
var _ways := {}                        # town|direction -> the way out of that town with room for a camp

## The way out of the town the besiegers lie on: theirs; at a town of the open country the nearest to it, on the same side of the town, with
## clear, fairly level ground for the camp and the lines, and not where their own ditch (WarPlaces' siege_lines) already lies.
func _way(d: Vector3) -> Vector3:
	var rec := _country_rec()
	if rec.is_empty():
		return d
	var sid := int(rec.get("settlement_id", 0))
	var ditch := Vector2.INF
	var vl := ValleyLife.of(host)
	var pl := vl.provider("places") as ValleyPlaces if vl != null else null
	for p: Dictionary in (pl.plan_list if pl != null else []):
		if String(p["id"]) == "war:siege_lines:%d" % sid:
			ditch = Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
	var key := "%d|%s" % [sid, str(d)]              # chosen once: the camp that stands does not move when a ditch is dug later
	if _ways.has(key):
		return _ways[key]
	var mid := middle()
	var best := d
	var most := -INF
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
	_ways[key] = best
	return best


## The middle of the town the siege is about, and what the doc's distances (told for Belorgard, whose edge lies `wall_dist_m` out) come to
## round it: a town of the open country is besieged where it stands, its camp as far outside its own wall as Belorgard's is outside its.
func middle() -> Vector3:
	var rec := _country_rec()
	if rec.is_empty():
		return TOWN_ANCHOR
	var c: Vector2 = rec["pos"]
	return Vector3(c.x, 0.0, c.y)


func out_m(told: float, d: Vector3) -> float:
	var rec := _country_rec()
	if rec.is_empty():
		return told
	var c: Vector2 = rec["pos"]
	var edge := 30.0
	# Where the way out crosses the edge of its ground, over the breadth of the works: its farthest corner that way may stand far to one
	# side, and the breach stood more than forty metres before the wall.
	var ground: PackedVector2Array = rec.get("own_ground", PackedVector2Array())
	var way := Vector2(d.x, d.z)
	var side := Vector2(way.y, -way.x)
	for off: float in [-WORKS_HALF_M, 0.0, WORKS_HALF_M]:
		var from := c + side * off
		for i in ground.size():
			var hit: Variant = Geometry2D.segment_intersects_segment(from, from + way * 1000.0, ground[i], ground[(i + 1) % ground.size()])
			if hit is Vector2:
				edge = maxf(edge, ((hit as Vector2) - c).dot(way))
	return edge + 4.0 + told - float(doc().get("wall_dist_m", 24.0))


## The record of the besieged town (else of the one he is in) where it lies out in the country; {} for Belorgard.
func _country_rec() -> Dictionary:
	var s := _session()
	var w: Variant = host.get(&"world") if host != null else null
	if s == null or not (w is ValleyWorld) or not is_instance_valid(w) or (w as ValleyWorld).region == null or (w as ValleyWorld).region.design == null:
		return {}
	var st := state()
	var sid := int(st.siege.sid) if st != null and not st.siege.is_empty() else int(s.get(&"active_settlement_id"))
	for rec: Dictionary in (w as ValleyWorld).region.design.settlement_recs:
		if int(rec.get("settlement_id", 0)) == sid and sid != 0:
			return rec
	return {}


func camp_pos() -> Vector3:
	var p := middle() + dir() * out_m(float(doc().get("camp_dist_m", 70.0)), dir())
	p.y = _ground(p.x, p.z)
	return p


func lines_pos() -> Vector3:
	var p := middle() + dir() * out_m(float(doc().get("lines_dist_m", 44.0)), dir())
	p.y = _ground(p.x, p.z)
	return p


## Where the town's works stand across the besiegers' way: the first clear spot of the wall's line, the middle one first.
func wall_pos() -> Vector3:
	return _wall_at(dir())


func _wall_at(d: Vector3) -> Vector3:
	var out := middle() + d * out_m(float(doc().get("wall_dist_m", 24.0)), d)
	var side := Vector3(d.z, 0.0, -d.x)
	for off: float in [0.0, 5.0, -5.0, 10.0, -10.0]:
		var p := out + side * off
		if _clear_at(p.x, p.z) and _clear_at(p.x + d.x * 9.0, p.z + d.z * 9.0):
			out = p
			break
	out.y = _ground(out.x, out.z)
	return out


## No building, water or road at (x, z): a run of the works may stand there.
func _clear_at(x: float, z: float) -> bool:
	var w: Variant = host.get(&"world") if host != null else null
	if w == null or not is_instance_valid(w):
		return true
	if w is ValleyWorld and (w as ValleyWorld).region != null and not Rect2(-256.0, -256.0, 512.0, 512.0).has_point(Vector2(x, z)):
		if _land == null:
			_land = WildCountry.RegionTerrain.new((w as ValleyWorld).region.get(&"design"), (w as ValleyWorld).hamlet_places)
		return _land.building_clear(x, z) and _land.river_edge(x, z) > 2.0 and _land.road_edge(x, z) > 0.5
	var l: Variant = (w as Object).get(&"landscape")
	if l is ValleyLandscapeBuilder and not (l as ValleyLandscapeBuilder)._is_building_clear(x, z):
		return false
	return not (w as Object).has_method(&"river_edge_at") or float((w as Object).call(&"river_edge_at", x, z)) > 2.0


## The besiegers themselves: a serjeant by the banner, a picket in the palisade's gap, men at the engines and the tents.
func _man_the_camp() -> void:
	if not StandIns.shown() or props == null:
		return
	var men := StandIns.new()
	men.name = "Besiegers"
	men.host = host
	props.add_child(men)
	var d := dir()
	var side := Vector3(d.z, 0.0, -d.x)
	var face := atan2(-d.x, -d.z)
	var c := camp_pos()
	var l := lines_pos()
	var i := 0
	for r: Array in [[l + d * 1.2 - side * 1.0, &"sergeant", &"", 0.0], [l + d * 1.9 + side * 2.6, &"watch", &"spear", 0.1], [c - d * 10.0 - side * 1.1, &"watch", &"spear", 0.0],
			[c - d * 10.0 + side * 1.1, &"watch", &"spear", 0.0], [c - d * 2.0 + side * 4.4, &"watch", &"hammer", 1.4], [c - d * 5.5 - side * 5.4, &"watch", &"spear", -0.6],
			[c + d * 1.5 + side * 1.2, &"watch", &"sack", 2.2], [c + d * 2.4 - side * 0.9, &"sergeant", &"tankard", -1.9]]:
		men.person("besieger_%d" % i, {"role": &"guard", "gear_kit": r[1], "wealth": &"poor"}, StandIns.low_ground(host.get(&"world"), r[0]), face + float(r[3]), &"idle_look", r[2])
		i += 1


func _sync_props() -> void:
	var on := is_besieged()
	if props != null and on and int(props.get_meta(&"sid", 0)) != int(state().siege.sid):      # another besieged town: its own camp
		props.queue_free()
		props = null
	if on and props == null:
		props = ValleySiegeProps.build(self, middle(), dir(), camp_pos(), lines_pos(), _ground)
		props.set_meta(&"sid", int(state().siege.sid))
		ValleySiegeProps.works(props, wall_pos(), dir(), _ground, _clear_at)
		CampGround.under(props, host.get(&"world"))
		_man_the_camp()
	elif not on and props != null:
		props.queue_free()
		props = null
	if props != null:
		ValleySiegeProps.set_breaches(props, int(state().siege.get("breaches", 0)), wall_pos(), dir(), _ground)
		ValleySiegeProps.set_engines(props, _tick_of(_session()) >= int(state().siege.get("engines_out_until", 0)))
		ValleySiegeProps.set_ladders(props, int(state().siege.get("ladders", 0)) > 0)
	# What the last siege left lies about until the town has mended.
	var a := aftermath(_session(), int(_session().get(&"active_settlement_id"))) if not on else {}
	var key := "%d|%d" % [int(a.get("sid", 0)), int(a.get("end_tick", 0))] if not a.is_empty() else ""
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
	var a: Variant = host.get(&"player_actor") if host != null else null
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func near_lines() -> bool:
	var a := _leader()
	if not is_besieged() or a == null:
		return false
	var d := Vector2(a.global_position.x - lines_pos().x, a.global_position.z - lines_pos().z).length()
	return d <= float(doc().get("reach_m", 2.6)) and not ValleyKeyGate.yields(host, d, "", true)   # cloud Z: one press, one owner; foes stand at the lines, they ARE the fight


func _sync_prompt() -> void:
	var txt := ("[@interact] %s" % words("prompt")) if near_lines() and not _card_open() else ""
	if txt == "" and not _card_open() and asks.near(local_slot()):
		txt = "[@interact] %s" % words("watch.prompt")
	if command.near_climb():
		txt = "[@interact] %s" % command.climb_prompt()
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _unhandled_input(event: InputEvent) -> void:
	if host == null or not is_inside_tree():
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and command.near_climb():
		command.go_up()
		get_viewport().set_input_as_handled()
		return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_lines():
		open_card(local_slot())
		get_viewport().set_input_as_handled()
	elif InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and asks.near(local_slot()):
		open_card(local_slot(), {}, "watch")
		get_viewport().set_input_as_handled()


func _card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func sneak_chance(slot: int) -> float:
	var s := _session()
	var sd: Dictionary = doc().get("sneak", {})
	var stg := WarTip.standing(s, ValleyBattle.of(host).realm_battle().person_of(slot)) if s != null else 1.0
	var c := float(sd.get("base_chance", 0.55)) + float(sd.get("per_standing", 0.08)) * (stg - 1.0) + float(sd.get("per_breach", -0.05)) * float(int(state().siege.get("breaches", 0)))
	c = clampf(c, float(sd.get("min_chance", 0.2)), float(sd.get("max_chance", 0.85)))
	return sneak_with(s, slot, c)   # cloud SK: roguery.sneak_add


## Cloud SK: a sneak chance `c` with the slot's roguery.sneak_add (at most 0.95).
static func sneak_with(s: Object, slot: int, c: float) -> float:
	var bk := SkillBook.of(s) if s != null else null
	return minf(0.95, c + (bk.fx(slot, "roguery.sneak_add") if bk != null else 0.0))


## Cloud SK: the besiegers' pay for a won assault (assault.pay_cp x tactics.assault_pay_mult).
func assault_pay(slot: int) -> int:
	return assault_pay_of(_session(), slot)


static func assault_pay_of(s: Object, slot: int) -> int:
	var bk := SkillBook.of(s) if s != null else null
	return roundi(float(int((doc().get("assault", {}) as Dictionary).get("pay_cp", 60))) * (bk.fx(slot, "tactics.assault_pay_mult") if bk != null else 1.0))


## Cloud SK: days of relief a held assault gives (assault.relief_days_on_hold + engineering.relief_add at town scope).
func relief_on_hold(slot: int) -> int:
	return relief_of(_session(), slot)


static func relief_of(s: Object, slot: int) -> int:
	var bk := SkillBook.of(s) if s != null else null
	return int((doc().get("assault", {}) as Dictionary).get("relief_days_on_hold", 1)) + roundi(bk.fx(slot, "engineering.relief_add", "town") if bk != null else 0.0)


func ransom_cp() -> int:
	var bd: Dictionary = doc().get("bargain", {})
	return clampi(_troops(_session()) * int(bd.get("cp_per_troop", 2)), int(bd.get("min_cp", 40)), int(bd.get("max_cp", 400)))


func _coin(slot: int) -> int:
	var s := _session()
	return int(s.surfaces.coin_of(slot)) if s != null and s.surfaces.has_player(slot) else 0


func choices(slot: int) -> Array:
	var out: Array = []
	if not is_besieged():
		return out
	if command.side(slot) != "":
		return command.choices(slot)
	var s := _session()
	var d := doc()
	var today := _tick_of(s) / 1440
	var st := state()
	var ss := st.slot_state(slot)
	var truce := truce_on(s, slot)
	var fighting := ValleyBattle.of(host).is_active()
	var assault_free := int(st.siege.get("assault_day", -1)) != today and not truce and not fighting
	var not_now := words("fighting") if fighting else words("once_a_day")
	var sd: Dictionary = d.get("sneak", {})
	var bd: Dictionary = d.get("bargain", {})
	out.append({"id": "defend", "text": words("defend"), "hint": "" if assault_free else (words("truce_on") % (int(ss.truce_until_tick) / 1440) if truce else not_now),
		"enabled": assault_free})
	out.append({"id": "attack", "text": words("attack") % assault_pay(slot), "hint": SiegeTurncoat.hint(s, slot, int(st.siege.sid), int(st.siege.besieger), String(s.call(&"settlement_name", int(st.siege.sid)))) if assault_free else not_now, "enabled": assault_free})
	var sneak_free := int(ss.get("sneak_day", -1)) != today
	out.append({"id": "sneak", "text": words("sneak") % [int(sd.get("cost_cp", 30)), roundi(sneak_chance(slot) * 100.0)],
		"hint": "" if sneak_free else words("once_a_day"), "enabled": sneak_free and _coin(slot) >= int(sd.get("cost_cp", 30))})
	var r := ransom_cp()
	out.append({"id": "bargain", "text": words("bargain") % [r, int(bd.get("truce_days", 3))], "hint": words("truce_on") % (int(ss.truce_until_tick) / 1440) if truce else "",
		"enabled": not truce and _coin(slot) >= r})
	out.append({"id": "leave", "text": words("leave"), "hint": "", "enabled": true})
	return out


## `at`: "lines", the besiegers' banner (their pay, their captain's terms; a ruler's own orders), or "watch", the serjeant at the works.
func open_card(slot: int, notice: Dictionary = {}, at := "lines") -> void:
	_card_slot = slot
	_at = at
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SiegeCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), slot)
	var s := _session()
	var st := state()
	if at == "watch":
		var c := asks.card(slot)
		_card.present({"title": words("watch.card"), "subtitle": String(s.call(&"settlement_name", int(s.get(&"active_settlement_id")))), "body": String(c.body), "facts": c.facts,
			"notice": notice, "choices": c.choices, "show_hints": true, "realm_material": "forge_iron"})
		if host.has_method(&"sync_modal_input_state"):
			host.call(&"sync_modal_input_state", true)
		return
	var br := _realm_name(s, int(st.siege.besieger_realm))
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	if command.side(slot) == "" and int(st.slot_state(slot).get("lines", -1)) < int(st.siege.since_tick):
		if int(st.slot_state(slot).get("lines", -1)) >= 0:
			st.slot_state(slot)["sided"] = ""        # another siege: nobody's man yet
		st.slot_state(slot)["lines"] = _tick_of(s)          # from now on it is a matter of his (WordGiven, the journal)
	if command.side(slot) != "":
		_card.present({"title": words("title"), "subtitle": words("subtitle") % [br, town], "body": command.body(slot), "facts": command.facts(slot),
			"notice": notice, "choices": choices(slot), "show_hints": true, "realm_material": "forge_iron"})
		if host.has_method(&"sync_modal_input_state"):
			host.call(&"sync_modal_input_state", true)
		return
	_card.present({"title": words("title"), "subtitle": words("subtitle") % [br, town], "body": words("body") % [br, days(s) + 1],
		"facts": [{"k": ScreenWords.w("valley.siege.breaches"), "v": str(int(st.siege.breaches))}, {"k": ScreenWords.w("valley.deeds_presenter.shortage"), "v": "%d%%" % roundi(severity(s) * 100.0)},
			{"k": ScreenWords.w("valley.siege.market"), "v": "shut" if market_shut(s, slot) else "open"}, {"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(_coin(slot))}],
		"notice": notice, "choices": choices(slot).filter(func(c: Dictionary) -> bool: return not String(c.id) in ["defend", "sneak"]), "show_hints": true, "realm_material": "forge_iron"})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_card_choice(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		if _at == "watch" and asks.owes(_card_slot):
			asks.thanked(_card_slot)
		_card.dismiss()
		return
	var r := choose(_card_slot, choice_id)
	if bool(r.get("fight", false)) or not is_besieged() or bool(r.get("gone", false)):
		_card.dismiss()             # the fight is on the field now, or the siege is behind him
		return
	open_card(_card_slot, {"title": words("watch.card" if _at == "watch" else "title"), "text": String(r.get("line", ""))}, _at)


func _on_card_dismissed() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the four answers

func choose(slot: int, id: String) -> Dictionary:
	if command.side(slot) != "":
		return command.choose(slot, id)
	var ok := false
	for c: Dictionary in choices(slot):
		if String(c.id) == id:
			ok = bool(c.enabled)
	if not ok:
		return {"ok": false, "error": "not offered", "line": words("once_a_day")}
	match id:
		"defend":
			return _assault(slot, true)
		"attack":
			return _assault(slot, false)
		"sneak":
			return _sneak(slot)
		"bargain":
			return _bargain(slot)
	return {"ok": false}


func _assault(slot: int, defend: bool) -> Dictionary:
	var s := _session()
	var st := state()
	var ad: Dictionary = doc().get("assault", {})
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	var br := _realm_name(s, int(st.siege.besieger_realm))
	st.siege["assault_day"] = _tick_of(s) / 1440
	var ss := st.slot_state(slot)
	ss["assaults"] = int(ss.get("assaults", 0)) + 1
	ss["sided"] = "town" if defend else "besiegers"
	asks.count(slot, "stood" if defend else "foe")
	if defend:
		asks.take(slot)
	var tn := int(ad.get("town_n", 5))
	var bn := EarthWaysSiege.besiegers(s, int(ad.get("besieger_n", 5)))   # lane DG ways: fewer with their stakes down
	var center := middle() + dir() * out_m(float(doc().get("lines_dist_m", 44.0)) - 14.0, dir())
	center.y = _ground(center.x, center.z)
	var face := dir() if defend else -dir()
	var d := {"why": "siege_assault", "names": [ScreenWords.w("valley.siege.the_militia_of", {"town": town}), br] if defend else [br, ScreenWords.w("valley.siege.the_militia_of", {"town": town})],
		"n": [tn, bn] if defend else [bn, tn], "realms": [int(st.siege.realm), int(st.siege.besieger_realm)] if defend else [int(st.siege.besieger_realm), int(st.siege.realm)],
		"center": center, "dir": face, "on_battle_over": _on_assault_closed.bind(slot, defend),
		"open_text": ScreenWords.w("valley.siege.the_besiegers_come_at_the_walls", {"town": town}) if defend else ScreenWords.w("valley.siege.you_go_at_the_walls_of_with_the", {"town": town})}
	var r := ValleyBattle.of(host).open_local(slot, d)
	r["fight"] = bool(r.get("ok", false))
	if bool(r.fight) and not defend:
		var turned := SiegeTurncoat.storm(s, slot, int(st.siege.sid), int(st.siege.realm), int(st.siege.besieger), center, town)
		if not turned.is_empty():
			_say(SiegeTurncoat.text("again" if bool(turned.again) else "told", {"town": town}), slot == local_slot())
	return r


func _on_assault_closed(outcome: int, lost: Array, b: Dictionary, slot: int, defend: bool) -> String:
	var s := _session()
	var st := state()
	if st.siege.is_empty():
		return ""
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	var won := outcome == RealmBattle.OUT_OURS
	var line := ""
	if defend:
		if won:
			st.siege["relief_days"] = int(st.siege.get("relief_days", 0)) + relief_on_hold(slot)
			asks.count(slot, "held")
			asks.stood_for(slot, int(st.siege.sid))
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
	if not bool(st.siege.get("forced", false)):
		ValleyBattle.of(host).realm_battle().siege_day(slot, int(st.siege.besieger), int(st.siege.sid), SiegeCommand.ACT_STORM, outcome, defend,
			RealmBattle.pack_counts(int(b.n[0]), int(lost[0]), int(b.n[1]), int(lost[1])))
		_last_tick = -1
	(s as Object).call(&"sync_all")
	_say(line, slot == local_slot(), not planted_told_twice)          # the fight's own caption has it as well (ValleyBattle.close_battle)
	return line


func _pay(slot: int, cp: int) -> void:
	var s := _session()
	s.surfaces.credit_coin(slot, cp)
	if s.purse != null:
		s.purse.reconcile(slot)
	if s.deeds != null and slot == local_slot():
		s.deeds.reconcile_purse(slot)


func _sneak(slot: int) -> Dictionary:
	var s := _session()
	var st := state()
	var sd: Dictionary = doc().get("sneak", {})
	var today := _tick_of(s) / 1440
	var ss := st.slot_state(slot)
	ss["sneak_day"] = today
	var cost := int(sd.get("cost_cp", 30))
	var p := sneak_chance(slot)
	var seed_v := int(s.get(&"world_seed")) if s.get(&"world_seed") != null else 1
	var through := RealmRng.draw_chance(seed_v, 7001 + slot, RealmRng.STREAM_POL_WAR, today, int(ss.get("sneaks_ok", 0)) + int(ss.get("sneaks_caught", 0)), p)
	_pay(slot, -cost)
	var town := String(s.call(&"settlement_name", int(st.siege.sid)))
	var clock: Variant = host.get(&"living_clock")
	var res := {"ok": true, "through": through, "chance": p}
	if through:
		ss["sneaks_ok"] = int(ss.get("sneaks_ok", 0)) + 1
		var grain := int(sd.get("grain", 600))
		var rec: Dictionary = s.deeds.call(&"record", slot, &"Gift", {"chronicle": "deliver_grain", "amount": grain,
			"settlement_id": int(st.siege.sid), "magnitude": 0.6, "subkind": "siege_grain"}) if s.deeds != null else {}
		res["chronicle_ok"] = bool(rec.get("chronicle_ok", false))
		st.siege["grain_in"] = int(st.siege.get("grain_in", 0)) + maxi(1, grain / 100)
		res["line"] = words("sneak_ok") % town
		asks.count(slot, "grain")
	else:
		ss["sneaks_caught"] = int(ss.get("sneaks_caught", 0)) + 1
		res["line"] = words("sneak_caught")
	if clock is LivingClock and is_instance_valid(clock):       # the sky's hours with the Chronicle's
		ValleyOrientation.pass_minutes(host, 60 * int(sd.get("hours", 4) if through else sd.get("caught_hours", 8)))
	asks.take(slot)
	(s as Object).call(&"sync_all")
	_say(String(res.line), slot == local_slot() and (not _card_open() or planted_told_twice))      # the card says it
	return res


func _bargain(slot: int) -> Dictionary:
	var s := _session()
	var st := state()
	var bd: Dictionary = doc().get("bargain", {})
	var r := ransom_cp()
	if _coin(slot) < r:
		return {"ok": false, "error": "short"}
	_pay(slot, -r)
	var ss := st.slot_state(slot)
	var days_n := int(bd.get("truce_days", 3))
	ss["truce_until_tick"] = _tick_of(s) + days_n * 1440
	ss["bargains"] = int(ss.get("bargains", 0)) + 1
	if s.deeds != null:
		s.deeds.call(&"record", slot, &"Mediate", {"magnitude": 0.5, "subkind": "siege_terms", "coin": r})
	(s as Object).call(&"sync_all")
	var line := words("truce") % [r, days_n]
	_say(line, slot == local_slot() and (not _card_open() or planted_told_twice))
	return {"ok": true, "ransom": r, "line": line}


func _say(text: String, local: bool, captioned := false) -> void:
	if text == "" or host == null:
		return
	caption_log.append(text)
	if not local:
		return
	var cs: Variant = host.get(&"caption_strip")
	if not captioned and cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"siege", text, SoundBank.BUS_VOICE, "", false)
	var h: Variant = host.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)
