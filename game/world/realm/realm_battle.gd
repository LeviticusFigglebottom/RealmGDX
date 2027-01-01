class_name RealmBattle
extends RefCounted
## Lane M: the Chronicle side of an instanced battle (GAME_PLAN §4.5: "Inside the Bubble, a battle is instantiated
## around the player with real soldiers, and only that slice is simulated physically. Both paths feed results back
## the same way."). Pure reads and commands; the bodies are ValleyBattle's (game/combat/warband/valley_battle.gd).
##
##   find_meeting  two hostile Chronicle armies about to fight near a player: both within reach of the slot's
##                 settlement (politics.watch_reach_km) and within politics.battle_meet_km of each other or bound for
##                 the same place; or, for a slot that marches with its realm's host, that host and any enemy host
##                 within politics.battle_meet_km of it, wherever it is. The player's side ("ours") is the valley
##                 realm's host when it is in the fight, else the host whose realm is not at war with the valley's
##                 realm (else the lower id).
##   slice_sizes   (troops of both) / politics.battle_troops_per_soldier soldiers, clamped to [battle_slice_min,
##                 battle_slice_max], split by troops (406 vs 310 -> 14 vs 11), at least 2 a side.
##   open / close  OP_P_BATTLE through the session's CommandBus (slot owns actor, client_seq) to Chronicle: OPEN holds
##                 both armies (PTF_IN_BUBBLE: no march, siege or auto-battle); CLOSE applies the slice's losses and
##                 outcome by the Chronicle's own rule (apply.cpp apply_player_battle; no draw in GDScript).
## MULTIPLAYER_READY: every call names a player slot; no singleton. Draws: none.

const OP := &"realm_battle"
const VOX_PER_M := 16.0
const PHASE_OPEN := 0
const PHASE_CLOSE := 1
const PHASE_SIEGE := 2
const OUT_OURS := 0
const OUT_THEIRS := 1
const OUT_UNDECIDED := 2
const OUT_ABANDONED := 3
const OUTCOME_NAMES := ["ours", "theirs", "undecided", "abandoned"]

var session: Object = null
var _sink: Callable = Callable()
var _prev_sink: Callable = Callable()


func _init(p_session: Object = null) -> void:
	session = p_session
	CommandOps.register(OP, CommandOps.Route.SIM, ["ours", "theirs", "phase", "counts"])


func _ch() -> Object:
	return session.get(&"chronicle") as Object if session != null else null


# ------------------------------------------------------------------ reads

## Live armies by id (get_parties rows of kind army).
func armies() -> Dictionary:
	var out := {}
	var ch := _ch()
	if ch == null:
		return out
	for p_v: Variant in ch.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) == "army":
			out[int(p["id"])] = p
	return out


func _realms() -> Dictionary:
	var out := {}
	for r_v: Variant in _ch().call(&"get_realms"):
		out[int((r_v as Dictionary)["id"])] = r_v
	return out


func _settlements() -> Dictionary:
	var out := {}
	for s_v: Variant in _ch().call(&"get_settlements"):
		out[int((s_v as Dictionary)["id"])] = s_v
	return out


static func at_war(realms: Dictionary, a: int, b: int) -> bool:
	if a == 0 or b == 0 or a == b:
		return false
	return int(b) in Array((realms.get(a, {}) as Dictionary).get("enemies", PackedInt64Array()))


static func _dist(a: Dictionary, b: Dictionary) -> float:
	return Vector2(float(int(a.get("x", 0)) - int(b.get("x", 0))), float(int(a.get("z", 0)) - int(b.get("z", 0)))).length()


func slot_settlement(slot: int) -> int:
	var locs: Variant = session.get(&"slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		return int((locs as Dictionary)[slot])
	return int(session.get(&"active_settlement_id"))


static var planted_at_once := false     # op_lint: static ok, a test's planted fault: neighbours' hosts fight where they muster


## The war between `a` and `b` is declared and its hosts march at an hour that has not come (Chronicle.war_terms `march_tick`): they
## muster. Two capitals can lie within a battle's reach of each other, and then a battle stood round the ruler in the minute he
## declared war, a day before the hour he had been told (cloud W).
func still_musters(realms: Dictionary, a: int, b: int) -> bool:
	var ch := _ch()
	if not ch.has_method(&"war_terms"):
		return false
	var now := int(ch.call(&"get_tick"))
	for row: Dictionary in ch.call(&"war_terms", int((realms.get(a, {}) as Dictionary).get("leader", 0))):
		if int(row.get("realm", 0)) == b:
			return now < int(row.get("march_tick", 0))
	return false


## The pair of hosts about to fight near `slot` ({} if none): {ours, theirs, our_realm, their_realm, why, dist_m}.
## `marching_army`: the host the slot marches with (0: none).
func find_meeting(slot: int, marching_army: int = 0) -> Dictionary:
	var ch := _ch()
	if ch == null:
		return {}
	var realms := _realms()
	var setl := _settlements()
	var hosts := armies()
	var here: Dictionary = setl.get(slot_settlement(slot), {})
	if here.is_empty():
		return {}
	var vrealm := int(here.get("owner", 0))
	var reach_vox := RealmKnobs.f(session, RealmKnobs.WATCH_REACH_KM) * 1000.0 * VOX_PER_M
	var meet_vox := RealmKnobs.f(session, RealmKnobs.BATTLE_MEET_KM) * 1000.0 * VOX_PER_M
	var ids: Array = hosts.keys()
	ids.sort()
	var best: Dictionary = {}
	var best_score := INF
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = hosts[ids[i]]
			var b: Dictionary = hosts[ids[j]]
			if bool(a.get("in_bubble", false)) or bool(b.get("in_bubble", false)):
				continue
			if not at_war(realms, int(a.owner), int(b.owner)):
				continue
			var d := _dist(a, b)
			var same_goal := int(a.get("goal", 0)) != 0 and int(a.get("goal", 0)) == int(b.get("goal", 0))
			var marching := marching_army != 0 and (int(a.id) == marching_army or int(b.id) == marching_army)
			var why := ""
			if marching and d <= meet_vox:
				why = "march"
			elif _dist(here, a) <= reach_vox and _dist(here, b) <= reach_vox and (d <= meet_vox or same_goal):
				why = "near"
			if why == "near" and not planted_hopeless and hopeless(int(a.get("troops", 0)), int(b.get("troops", 0))):
				continue                    # forty do not offer battle to nine hundred: the Chronicle tells how they fared
			if why != "" and not planted_at_once and still_musters(realms, int(a.owner), int(b.owner)):
				continue
			if why == "":
				continue
			var ours := a
			var theirs := b
			if int(b.owner) == vrealm or int(b.id) == marching_army:
				ours = b
				theirs = a
			elif int(a.owner) != vrealm and int(a.id) != marching_army and at_war(realms, vrealm, int(a.owner)) and not at_war(realms, vrealm, int(b.owner)):
				ours = b
				theirs = a
			# Prefer the valley's own host, then the closest pair.
			var score := d - (1.0e9 if (int(ours.owner) == vrealm) else 0.0)
			if score < best_score:
				best_score = score
				best = {"ours": int(ours.id), "theirs": int(theirs.id), "our_realm": int(ours.owner),
					"their_realm": int(theirs.owner), "why": why, "dist_m": d / VOX_PER_M}
	return best


## One host so far outnumbers the other that nobody would draw up a line. Who marches with the small one has chosen it (`march`).
const HOPELESS := 6

static var planted_hopeless := false      # tests: every meeting is a field, as before


static func hopeless(ta: int, tb: int) -> bool:
	return maxi(ta, tb) >= HOPELESS * maxi(1, mini(ta, tb))


## The valley realm's host and one live host of a realm it is at war with ({} if there is none): the dev/test entry's
## pick (a deterministic pairing of real Chronicle armies: the enemy host closest to ours).
func valley_pair(slot: int) -> Dictionary:
	var realms := _realms()
	var here: Dictionary = _settlements().get(slot_settlement(slot), {})
	var vrealm := int(here.get("owner", 0))
	var ours_id := int((realms.get(vrealm, {}) as Dictionary).get("army", 0))
	var hosts := armies()
	if not hosts.has(ours_id):
		return {}
	var ours: Dictionary = hosts[ours_id]
	var best: Dictionary = {}
	var bd := INF
	var ids: Array = hosts.keys()
	ids.sort()
	for id: int in ids:
		var o: Dictionary = hosts[id]
		if id == ours_id or bool(o.get("in_bubble", false)) or not at_war(realms, vrealm, int(o.owner)):
			continue
		var d := _dist(ours, o)
		if d < bd:
			bd = d
			best = {"ours": ours_id, "theirs": id, "our_realm": vrealm, "their_realm": int(o.owner), "why": "forced", "dist_m": d / VOX_PER_M}
	return best


## Soldiers on the field for armies of `ta` and `tb` troops: [ours, theirs].
func slice_sizes(ta: int, tb: int) -> Array:
	var per := maxi(1, RealmKnobs.i(session, RealmKnobs.BATTLE_TROOPS_PER_SOLDIER))
	var lo := maxi(4, RealmKnobs.i(session, RealmKnobs.BATTLE_SLICE_MIN))
	var hi := maxi(lo, RealmKnobs.i(session, RealmKnobs.BATTLE_SLICE_MAX))
	var tot := clampi(int(roundf(float(ta + tb) / float(per))), lo, hi)
	var na := clampi(int(roundf(float(tot) * float(ta) / float(maxi(1, ta + tb)))), 2, tot - 2)
	return [na, tot - na]


# ------------------------------------------------------------------ commands

func person_of(slot: int) -> int:
	var ch := _ch()
	if ch == null:
		return 0
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	return 0


func _chronicle_seq(slot: int) -> int:
	for row_v: Variant in _ch().call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			return int(row.get("last_client_seq", 0)) + 1
	return 1


static func pack_counts(ours_n: int, ours_lost: int, theirs_n: int, theirs_lost: int) -> int:
	return (ours_n & 0xFFFF) | ((ours_lost & 0xFFFF) << 16) | ((theirs_n & 0xFFFF) << 32) | ((theirs_lost & 0x7FFF) << 48)


## OPEN: both hosts are held for the Bubble. {ok, reason}.
func open(slot: int, ours: int, theirs: int) -> Dictionary:
	var r := _submit(slot, ours, theirs, PHASE_OPEN, 0)
	if not bool(r.ok):
		return r
	var hosts := armies()
	r["ok"] = bool((hosts.get(ours, {}) as Dictionary).get("in_bubble", false)) and bool((hosts.get(theirs, {}) as Dictionary).get("in_bubble", false))
	if not bool(r.ok) and String(r.get("reason", "")) == "":
		r["reason"] = "not_held"
	return r


## CLOSE: the slice's result into the Chronicle. {ok, reason, before: {ours, theirs}, after: {...}, event: {...}}.
func close(slot: int, ours: int, theirs: int, outcome: int, ours_n: int, ours_lost: int, theirs_n: int, theirs_lost: int) -> Dictionary:
	var before := armies()
	var ev0 := int(_ch().call(&"event_count"))
	var r := _submit(slot, ours, theirs, PHASE_CLOSE | (outcome << 4), pack_counts(ours_n, ours_lost, theirs_n, theirs_lost))
	var after := armies()
	r["before"] = {"ours": (before.get(ours, {}) as Dictionary).duplicate(), "theirs": (before.get(theirs, {}) as Dictionary).duplicate()}
	r["after"] = {"ours": (after.get(ours, {}) as Dictionary).duplicate(), "theirs": (after.get(theirs, {}) as Dictionary).duplicate()}
	for ev_v: Variant in _ch().call(&"events_since", ev0, 0.0, false):
		var ev: Dictionary = ev_v
		if String(ev.get("text", "")).contains("BATTLE"):
			r["event"] = ev
	var held := bool((after.get(ours, {}) as Dictionary).get("in_bubble", false)) or bool((after.get(theirs, {}) as Dictionary).get("in_bubble", false))
	r["ok"] = bool(r.ok) and not held
	return r


## A day at the walls of `town`, besieged by the host `army` (core_tokens.h BP_SIEGE): what was done (SiegeAct), who won
## it, on which side the slot stood and the counts of the slice, the slot's side first. The Chronicle moves its own siege.
func siege_day(slot: int, army: int, town: int, act: int, outcome: int, with_town: bool, counts: int) -> Dictionary:
	return _submit(slot, army, town, PHASE_SIEGE | (outcome << 4) | (act << 8) | ((1 << 12) if with_town else 0), counts)


func _submit(slot: int, ours: int, theirs: int, phase_outcome: int, counts: int) -> Dictionary:
	var ch := _ch()
	if ch == null or not ch.has_method(&"submit_battle"):
		return {"ok": false, "reason": "no_binding"}
	var pid := person_of(slot)
	if pid == 0:
		return {"ok": false, "reason": "no_slot"}
	var rej0: int = (ch.call(&"battle_rejections", 0) as Array).size()
	var seq0 := _chronicle_seq(slot)
	var gs: Object = session.get(&"game_session") as Object
	_ensure_sink(gs)
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	var bus_slots: PlayerSlots = bus.slots if bus != null else null
	var args := {"ours": ours, "theirs": theirs, "phase": phase_outcome, "counts": counts}
	if bus != null and bus_slots != null and bus_slots.is_active(slot):
		var seq := int(bus_slots.row(slot).get("last_client_seq", 0)) + 1
		var err := bus.submit(GameCommand.make(bus_slots.person_of(slot), OP, args, slot, seq))
		if err != "":
			return {"ok": false, "reason": err}
		bus.flush()
	else:
		_to_chronicle(slot, args)                   # no bus slot (a bare Chronicle host)
	# The Chronicle applies a player command at its next arrival tick (P0), as a deed is: usually the next minute; the
	# Chronicle's own schedule may put it a little later (at most its next hour), so it runs on until the slot's
	# sequence number moves.
	var t0 := int(ch.call(&"get_tick"))
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if _chronicle_seq(slot) > seq0 or (ch.call(&"battle_rejections", 0) as Array).size() > rej0:
			break
	var rej: Array = ch.call(&"battle_rejections", 0)
	if rej.size() > rej0:
		return {"ok": false, "reason": String((rej.back() as Dictionary).get("reason", "rejected"))}
	if _chronicle_seq(slot) <= seq0:
		return {"ok": false, "reason": "pending"}
	return {"ok": true, "reason": ""}


func _ensure_sink(gs: Object) -> void:
	if gs == null:
		return
	var bus: CommandBus = gs.get(&"bus") as CommandBus
	if bus == null or bus.sink_has(self):
		return
	_prev_sink = bus.sim_sink
	_sink = _on_sim_command
	bus.sim_sink = _sink


func _on_sim_command(cmd: GameCommand) -> void:
	if cmd.op == OP:
		_to_chronicle(cmd.slot, cmd.args)
		return
	if _prev_sink.is_valid():
		_prev_sink.call(cmd)


func _to_chronicle(slot: int, args: Dictionary) -> void:
	var ch := _ch()
	ch.call(&"submit_battle", person_of(slot), slot, int(args.get("ours", 0)), int(args.get("theirs", 0)),
		int(args.get("phase", 0)), int(args.get("counts", 0)), _chronicle_seq(slot))


## Hosts held for a battle that no ValleyBattle is fighting (a save made mid-battle, loaded): released untouched
## (ABANDONED) so the Chronicle's own path settles them. Returns how many pairs were released.
func release_orphans(slot: int, fighting: Array = []) -> int:
	var held: Array = []
	for id: int in armies().keys():
		var p: Dictionary = armies()[id]
		if bool(p.get("in_bubble", false)) and not (id in fighting):
			held.append(id)
	held.sort()
	var realms := _realms()
	var hosts := armies()
	var n := 0
	while held.size() >= 2:
		var a: int = held.pop_front()
		var pair := -1
		for k in held.size():
			if at_war(realms, int(hosts[a].owner), int(hosts[held[k]].owner)):
				pair = k
				break
		if pair < 0 and not held.is_empty():
			pair = 0                                   # peace came meanwhile: release it with the next held host
		if pair < 0:
			continue
		var b: int = held.pop_at(pair)
		if bool(close(slot, a, b, OUT_ABANDONED, 0, 0, 0, 0).ok):
			n += 1
	return n
