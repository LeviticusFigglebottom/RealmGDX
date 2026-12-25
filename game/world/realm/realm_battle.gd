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
	var zzt := Time.get_ticks_usec()
	session = p_session
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _init:38")
	CommandOps.register(OP, CommandOps.Route.SIM, ["ours", "theirs", "phase", "counts"])


func _ch() -> Object:
	var zzt := Time.get_ticks_usec()
	return session.get(&"chronicle") as Object if session != null else null


# ------------------------------------------------------------------ reads

## Live armies by id (get_parties rows of kind army).
func armies() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd armies:50")
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd armies:51")
	if ch == null:
		return out
	zzt = LoadTrace.zz(zzt, "realm_battle.gd armies:53")
	for p_v: Variant in ch.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) == "army":
			out[int(p["id"])] = p
	zzt = LoadTrace.zz(zzt, "realm_battle.gd armies:57")
	return out


func _realms() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _realms:62")
	for r_v: Variant in _ch().call(&"get_realms"):
		out[int((r_v as Dictionary)["id"])] = r_v
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _realms:64")
	return out


func _settlements() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _settlements:69")
	for s_v: Variant in _ch().call(&"get_settlements"):
		out[int((s_v as Dictionary)["id"])] = s_v
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _settlements:71")
	return out


static func at_war(realms: Dictionary, a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if a == 0 or b == 0 or a == b:
		return false
	zzt = LoadTrace.zz(zzt, "realm_battle.gd at_war:77")
	return int(b) in Array((realms.get(a, {}) as Dictionary).get("enemies", PackedInt64Array()))


static func _dist(a: Dictionary, b: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(float(int(a.get("x", 0)) - int(b.get("x", 0))), float(int(a.get("z", 0)) - int(b.get("z", 0)))).length()


func slot_settlement(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var locs: Variant = session.get(&"slot_locations")
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slot_settlement:86")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		return int((locs as Dictionary)[slot])
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slot_settlement:88")
	return int(session.get(&"active_settlement_id"))


## The pair of hosts about to fight near `slot` ({} if none): {ours, theirs, our_realm, their_realm, why, dist_m}.
## `marching_army`: the host the slot marches with (0: none).
func find_meeting(slot: int, marching_army: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:95")
	if ch == null:
		return {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:97")
	var realms := _realms()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:98")
	var setl := _settlements()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:99")
	var hosts := armies()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:100")
	var here: Dictionary = setl.get(slot_settlement(slot), {})
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:101")
	if here.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:103")
	var vrealm := int(here.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:104")
	var reach_vox := RealmKnobs.f(session, RealmKnobs.WATCH_REACH_KM) * 1000.0 * VOX_PER_M
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:105")
	var meet_vox := RealmKnobs.f(session, RealmKnobs.BATTLE_MEET_KM) * 1000.0 * VOX_PER_M
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:106")
	var ids: Array = hosts.keys()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:107")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:108")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:109")
	var best_score := INF
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:110")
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
	zzt = LoadTrace.zz(zzt, "realm_battle.gd find_meeting:142")
	return best


## The valley realm's host and one live host of a realm it is at war with ({} if there is none): the dev/test entry's
## pick (a deterministic pairing of real Chronicle armies: the enemy host closest to ours).
func valley_pair(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var realms := _realms()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:149")
	var here: Dictionary = _settlements().get(slot_settlement(slot), {})
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:150")
	var vrealm := int(here.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:151")
	var ours_id := int((realms.get(vrealm, {}) as Dictionary).get("army", 0))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:152")
	var hosts := armies()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:153")
	if not hosts.has(ours_id):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:155")
	var ours: Dictionary = hosts[ours_id]
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:156")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:157")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:158")
	var ids: Array = hosts.keys()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:159")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:160")
	for id: int in ids:
		var o: Dictionary = hosts[id]
		if id == ours_id or bool(o.get("in_bubble", false)) or not at_war(realms, vrealm, int(o.owner)):
			continue
		var d := _dist(ours, o)
		if d < bd:
			bd = d
			best = {"ours": ours_id, "theirs": id, "our_realm": vrealm, "their_realm": int(o.owner), "why": "forced", "dist_m": d / VOX_PER_M}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd valley_pair:168")
	return best


## Soldiers on the field for armies of `ta` and `tb` troops: [ours, theirs].
func slice_sizes(ta: int, tb: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var per := maxi(1, RealmKnobs.i(session, RealmKnobs.BATTLE_TROOPS_PER_SOLDIER))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slice_sizes:174")
	var lo := maxi(4, RealmKnobs.i(session, RealmKnobs.BATTLE_SLICE_MIN))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slice_sizes:175")
	var hi := maxi(lo, RealmKnobs.i(session, RealmKnobs.BATTLE_SLICE_MAX))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slice_sizes:176")
	var tot := clampi(int(roundf(float(ta + tb) / float(per))), lo, hi)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slice_sizes:177")
	var na := clampi(int(roundf(float(tot) * float(ta) / float(maxi(1, ta + tb)))), 2, tot - 2)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd slice_sizes:178")
	return [na, tot - na]


# ------------------------------------------------------------------ commands

func person_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd person_of:185")
	if ch == null:
		return 0
	zzt = LoadTrace.zz(zzt, "realm_battle.gd person_of:187")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd person_of:191")
	return 0


func _chronicle_seq(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	for row_v: Variant in _ch().call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			return int(row.get("last_client_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _chronicle_seq:199")
	return 1


static func pack_counts(ours_n: int, ours_lost: int, theirs_n: int, theirs_lost: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (ours_n & 0xFFFF) | ((ours_lost & 0xFFFF) << 16) | ((theirs_n & 0xFFFF) << 32) | ((theirs_lost & 0x7FFF) << 48)


## OPEN: both hosts are held for the Bubble. {ok, reason}.
func open(slot: int, ours: int, theirs: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _submit(slot, ours, theirs, PHASE_OPEN, 0)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd open:209")
	if not bool(r.ok):
		return r
	zzt = LoadTrace.zz(zzt, "realm_battle.gd open:211")
	var hosts := armies()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd open:212")
	r["ok"] = bool((hosts.get(ours, {}) as Dictionary).get("in_bubble", false)) and bool((hosts.get(theirs, {}) as Dictionary).get("in_bubble", false))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd open:213")
	if not bool(r.ok) and String(r.get("reason", "")) == "":
		r["reason"] = "not_held"
	zzt = LoadTrace.zz(zzt, "realm_battle.gd open:215")
	return r


## CLOSE: the slice's result into the Chronicle. {ok, reason, before: {ours, theirs}, after: {...}, event: {...}}.
func close(slot: int, ours: int, theirs: int, outcome: int, ours_n: int, ours_lost: int, theirs_n: int, theirs_lost: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var before := armies()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:221")
	var ev0 := int(_ch().call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:222")
	var r := _submit(slot, ours, theirs, PHASE_CLOSE | (outcome << 4), pack_counts(ours_n, ours_lost, theirs_n, theirs_lost))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:223")
	var after := armies()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:224")
	r["before"] = {"ours": (before.get(ours, {}) as Dictionary).duplicate(), "theirs": (before.get(theirs, {}) as Dictionary).duplicate()}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:225")
	r["after"] = {"ours": (after.get(ours, {}) as Dictionary).duplicate(), "theirs": (after.get(theirs, {}) as Dictionary).duplicate()}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:226")
	for ev_v: Variant in _ch().call(&"events_since", ev0, 0.0, false):
		var ev: Dictionary = ev_v
		if String(ev.get("text", "")).contains("BATTLE"):
			r["event"] = ev
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:230")
	var held := bool((after.get(ours, {}) as Dictionary).get("in_bubble", false)) or bool((after.get(theirs, {}) as Dictionary).get("in_bubble", false))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:231")
	r["ok"] = bool(r.ok) and not held
	zzt = LoadTrace.zz(zzt, "realm_battle.gd close:232")
	return r


## A day at the walls of `town`, besieged by the host `army` (core_tokens.h BP_SIEGE): what was done (SiegeAct), who won
## it, on which side the slot stood and the counts of the slice, the slot's side first. The Chronicle moves its own siege.
func siege_day(slot: int, army: int, town: int, act: int, outcome: int, with_town: bool, counts: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _submit(slot, army, town, PHASE_SIEGE | (outcome << 4) | (act << 8) | ((1 << 12) if with_town else 0), counts)


func _submit(slot: int, ours: int, theirs: int, phase_outcome: int, counts: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:243")
	if ch == null or not ch.has_method(&"submit_battle"):
		return {"ok": false, "reason": "no_binding"}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:245")
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:246")
	if pid == 0:
		return {"ok": false, "reason": "no_slot"}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:248")
	var rej0: int = (ch.call(&"battle_rejections", 0) as Array).size()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:249")
	var seq0 := _chronicle_seq(slot)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:250")
	var gs: Object = session.get(&"game_session") as Object
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:251")
	_ensure_sink(gs)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:252")
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:253")
	var bus_slots: PlayerSlots = bus.slots if bus != null else null
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:254")
	var args := {"ours": ours, "theirs": theirs, "phase": phase_outcome, "counts": counts}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:255")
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
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:266")
	var t0 := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:267")
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if _chronicle_seq(slot) > seq0 or (ch.call(&"battle_rejections", 0) as Array).size() > rej0:
			break
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:271")
	var rej: Array = ch.call(&"battle_rejections", 0)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:272")
	if rej.size() > rej0:
		return {"ok": false, "reason": String((rej.back() as Dictionary).get("reason", "rejected"))}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:274")
	if _chronicle_seq(slot) <= seq0:
		return {"ok": false, "reason": "pending"}
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _submit:276")
	return {"ok": true, "reason": ""}


func _ensure_sink(gs: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if gs == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _ensure_sink:282")
	var bus: CommandBus = gs.get(&"bus") as CommandBus
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _ensure_sink:283")
	if bus == null or bus.sink_has(self):
		return
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _ensure_sink:285")
	_prev_sink = bus.sim_sink
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _ensure_sink:286")
	_sink = _on_sim_command
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _ensure_sink:287")
	bus.sim_sink = _sink


func _on_sim_command(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd.op == OP:
		_to_chronicle(cmd.slot, cmd.args)
		return
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _on_sim_command:294")
	if _prev_sink.is_valid():
		_prev_sink.call(cmd)


func _to_chronicle(slot: int, args: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd _to_chronicle:300")
	ch.call(&"submit_battle", person_of(slot), slot, int(args.get("ours", 0)), int(args.get("theirs", 0)),
		int(args.get("phase", 0)), int(args.get("counts", 0)), _chronicle_seq(slot))


## Hosts held for a battle that no ValleyBattle is fighting (a save made mid-battle, loaded): released untouched
## (ABANDONED) so the Chronicle's own path settles them. Returns how many pairs were released.
func release_orphans(slot: int, fighting: Array = []) -> int:
	var zzt := Time.get_ticks_usec()
	var held: Array = []
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:308")
	for id: int in armies().keys():
		var p: Dictionary = armies()[id]
		if bool(p.get("in_bubble", false)) and not (id in fighting):
			held.append(id)
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:312")
	held.sort()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:313")
	var realms := _realms()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:314")
	var hosts := armies()
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:315")
	var n := 0
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:316")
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
	zzt = LoadTrace.zz(zzt, "realm_battle.gd release_orphans:330")
	return n
