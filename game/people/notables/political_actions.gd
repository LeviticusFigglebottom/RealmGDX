class_name PoliticalActions
extends RefCounted
## Integrated Multiplayer-Ready Player Political Intervention Layer (`game/people/notables/political_actions.gd`).
## Built strictly on canonical Step 0 `RealmRng`, `CommandOps`, `GameCommand`, `NoticeFeed`, and `SaveGame` (`NOTB`).
##
## Strictly keyed by `slot: int` (ZERO player singletons!):
##   - Every slot has an isolated political ledger: coin, influence, reputation, infamy,
##     notable favors, known secrets, election endorsements, backed ambitions, and policy lobbies.
##   - Registers all 8 political verbs on `CommandOps` as `CommandOps.Route.SIM` ops and executes `GameCommand`s.
##   - Routes private slot-specific deeds/notices to `NoticeFeed` strictly for the acting slot.
##   - Serializes losslessly (`$i64`-safe) into `SaveGame`'s `NOTB` Format-3 mixed-scope chunk:
##       * section 255 (`SaveGame.SHARED_SECTION`): shared `NotablesV2Sim` + `lobby_tallies`
##       * slot sections `0..254`: isolated per-slot political ledgers
##     Compatible with BOTH `GameSession.register_subsystem("notables", political_actions)` AND direct
##     `SaveGame.build_envelope` / `SaveGame.atomic_write` / `SaveGame.validate_file`.

const SNAPSHOT_FORMAT := "realm-m6-notables-v2-bundle"
const SNAPSHOT_VERSION := 1
const SHARED_SECTION_FORMAT := "realm-notb-shared"
const SLOT_SECTION_FORMAT := "realm-notb-slot"

const POLITICAL_OPS := {
	&"endorse_candidate": {"req": ["realm_id", "candidate_id"], "types": {"realm_id": TYPE_INT, "candidate_id": TYPE_INT}},
	&"discover_plot_secret": {"req": ["plot_id"], "types": {"plot_id": TYPE_INT}},
	&"join_plot": {"req": ["plot_id"], "types": {"plot_id": TYPE_INT}},
	&"expose_plot": {"req": ["plot_id"], "types": {"plot_id": TYPE_INT}},
	&"warn_plot_target": {"req": ["plot_id"], "types": {"plot_id": TYPE_INT}},
	&"blackmail_plotter": {"req": ["plot_id"], "types": {"plot_id": TYPE_INT}},
	&"lobby_policy": {"req": ["realm_id", "policy_id"], "types": {"realm_id": TYPE_INT, "policy_id": TYPE_STRING}},
	&"back_ambition": {"req": ["notable_id", "ambition_id"], "types": {"notable_id": TYPE_INT, "ambition_id": TYPE_STRING}},
}

var sim: NotablesV2Sim
var notice_feed: NoticeFeed = null
var slot_ledgers: Dictionary = {}   # int slot -> Dictionary
var lobby_tallies: Dictionary = {}  # "realm_hex:policy_id" -> {"support": float, "oppose": float}
var last_command_result: Dictionary = {}


func _init(sim_ref: NotablesV2Sim, p_notice_feed: NoticeFeed = null) -> void:
	var zzt := Time.get_ticks_usec()
	sim = sim_ref
	zzt = LoadTrace.zz(zzt, "political_actions.gd _init:42")
	notice_feed = p_notice_feed if p_notice_feed != null else (sim_ref.notice_feed if sim_ref != null else null)
	zzt = LoadTrace.zz(zzt, "political_actions.gd _init:43")
	register_command_ops()


## Registers all 8 political verbs on canonical `CommandOps` as `Route.SIM` (idempotent).
static func register_command_ops() -> bool:
	var zzt := Time.get_ticks_usec()
	var all_ok := true
	zzt = LoadTrace.zz(zzt, "political_actions.gd register_command_ops:49")
	for op_name: StringName in POLITICAL_OPS.keys():
		var spec: Dictionary = POLITICAL_OPS[op_name]
		var ok := CommandOps.register(op_name, CommandOps.Route.SIM, spec["req"], spec["types"])
		if not ok:
			all_ok = false
	zzt = LoadTrace.zz(zzt, "political_actions.gd register_command_ops:54")
	return all_ok


func _active_notice_feed() -> NoticeFeed:
	var zzt := Time.get_ticks_usec()
	if notice_feed != null:
		return notice_feed
	zzt = LoadTrace.zz(zzt, "political_actions.gd _active_notice_feed:60")
	if sim != null:
		return sim.notice_feed
	zzt = LoadTrace.zz(zzt, "political_actions.gd _active_notice_feed:62")
	return null


func _push_slot_deed(slot: int, deed_kind: String, settlement_id: int, summary: String, extra: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	var nf := _active_notice_feed()
	zzt = LoadTrace.zz(zzt, "political_actions.gd _push_slot_deed:67")
	if nf == null or not nf.has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "political_actions.gd _push_slot_deed:69")
	var ctx := {
		"settlement_id": settlement_id,
		"tick": sim.sim_tick if sim != null else 0,
		"now_ms": (sim.sim_tick * 1000) if sim != null else 0,
		"text": summary,
		"witnessed": true,
		"is_actor": true,
		"succeeded": true,
		"acted_on": true,
		"discovered": true,
		"in_settlement": true,
		"player_caused": true,
	}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _push_slot_deed:82")
	for k in extra.keys():
		ctx[k] = extra[k]
	zzt = LoadTrace.zz(zzt, "political_actions.gd _push_slot_deed:84")
	nf.push_deed(slot, deed_kind, ctx)


# ==============================================================================
# SLOT LIFECYCLE (MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func join_slot(
	slot: int, display_name: String, realm_id: int, settlement_id: int,
	starting_coin: int = 150, starting_influence: float = 20.0
) -> Dictionary:
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	if slot < 0:
		return {"ok": false, "error": "slot must be >= 0"}
	if slot_ledgers.has(slot):
		return {"ok": false, "error": "slot already registered: %d" % slot}
	if not sim.realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	if not sim.settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if starting_coin < 0:
		return {"ok": false, "error": "starting_coin must be >= 0"}
	if not NotablesV2Sim._is_finite_number(starting_influence) or starting_influence < 0.0 or starting_influence > 10000.0:
		return {"ok": false, "error": "starting_influence must be finite in [0.0, 10000.0]"}

	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Envoy Slot %d" % slot
	var actor_id := 800000 + (slot & 0x7fffffff)
	slot_ledgers[slot] = {
		"slot": slot,
		"name": clean_name,
		"actor_id": actor_id,
		"realm_id": realm_id,
		"settlement_id": settlement_id,
		"active": true,
		"client_seq": 0,
		"coin": starting_coin,
		"influence": snappedf(starting_influence, 0.000001),
		"reputation": 0.0,
		"infamy": 0.0,
		"favors": {},
		"known_secrets": [],
		"endorsements": {},
		"backed_ambitions": [],
		"policy_lobbies": [],
		"plot_actions": [],
	}
	return {"ok": true, "slot": slot, "state": get_slot_state(slot)}


func leave_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slot_ledgers.has(slot):
		return {"ok": false, "error": "unknown slot: %d" % slot}
	zzt = LoadTrace.zz(zzt, "political_actions.gd leave_slot:139")
	var st: Dictionary = slot_ledgers[slot]
	zzt = LoadTrace.zz(zzt, "political_actions.gd leave_slot:140")
	if not bool(st["active"]):
		return {"ok": false, "error": "slot already inactive"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd leave_slot:142")
	st["active"] = false
	zzt = LoadTrace.zz(zzt, "political_actions.gd leave_slot:143")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd leave_slot:144")
	return {"ok": true, "slot": slot}


func slot_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var ks: Array[int] = []
	zzt = LoadTrace.zz(zzt, "political_actions.gd slot_ids:149")
	for k in slot_ledgers.keys():
		ks.append(int(k))
	zzt = LoadTrace.zz(zzt, "political_actions.gd slot_ids:151")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "political_actions.gd slot_ids:152")
	return ks


func get_slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slot_ledgers.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd get_slot_state:158")
	return (slot_ledgers[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not slot_ledgers.has(slot):
		return RealmRng.to_hex64(0)
	zzt = LoadTrace.zz(zzt, "political_actions.gd slot_hash:164")
	return RealmRng.hash_variant(slot_ledgers[slot])


func _require_active_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _require_active_slot:170")
	if slot < 0 or not slot_ledgers.has(slot):
		return {"ok": false, "error": "unknown or negative slot: %d" % slot}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _require_active_slot:172")
	var st: Dictionary = slot_ledgers[slot]
	zzt = LoadTrace.zz(zzt, "political_actions.gd _require_active_slot:173")
	if not bool(st["active"]):
		return {"ok": false, "error": "inactive/departed slot: %d" % slot}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _require_active_slot:175")
	return {"ok": true, "slot_state": st}


# ==============================================================================
# COMMAND BUS EXECUTOR (`CommandOps` Route.SIM)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cmd == null:
		last_command_result = {"ok": false, "error": "null GameCommand"}
		return last_command_result
	zzt = LoadTrace.zz(zzt, "political_actions.gd execute_command:186")
	var args: Dictionary = cmd.args
	zzt = LoadTrace.zz(zzt, "political_actions.gd execute_command:187")
	var slot := cmd.slot
	zzt = LoadTrace.zz(zzt, "political_actions.gd execute_command:188")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "political_actions.gd execute_command:189")
	match cmd.op:
		&"endorse_candidate":
			res = endorse_candidate(slot, int(args["realm_id"]), int(args["candidate_id"]), int(args.get("bribe_coin", 0)))
		&"discover_plot_secret":
			res = discover_plot_secret(slot, int(args["plot_id"]), String(args.get("source", "whisper_network")))
		&"join_plot":
			res = join_plot(slot, int(args["plot_id"]))
		&"expose_plot":
			res = expose_plot(slot, int(args["plot_id"]))
		&"warn_plot_target":
			res = warn_plot_target(slot, int(args["plot_id"]))
		&"blackmail_plotter":
			res = blackmail_plotter(slot, int(args["plot_id"]))
		&"lobby_policy":
			res = lobby_policy(slot, int(args["realm_id"]), String(args["policy_id"]), bool(args.get("support", true)), int(args.get("coin_spent", 0)))
		&"back_ambition":
			res = back_ambition(slot, int(args["notable_id"]), String(args["ambition_id"]), int(args.get("coin_gift", 0)), bool(args.get("clear_blocker", false)))
		_:
			res = {"ok": false, "error": "unsupported political op: %s" % String(cmd.op)}
	zzt = LoadTrace.zz(zzt, "political_actions.gd execute_command:208")
	last_command_result = res
	zzt = LoadTrace.zz(zzt, "political_actions.gd execute_command:209")
	return res


# ==============================================================================
# POLITICAL VERBS (STRICTLY PER-SLOT)
# ==============================================================================

func endorse_candidate(slot: int, realm_id: int, candidate_id: int, bribe_coin: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:218")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:220")
	if bribe_coin < 0:
		return {"ok": false, "error": "bribe_coin must be >= 0"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:222")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:223")
	if bribe_coin > int(st["coin"]):
		return {"ok": false, "error": "insufficient coin for bribe"}

	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:226")
	var reg := sim.register_slot_endorsement(slot, realm_id, candidate_id, float(st["influence"]), bribe_coin)
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:227")
	if not bool(reg["ok"]):
		return reg

	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:230")
	st["coin"] = int(st["coin"]) - bribe_coin
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:231")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:232")
	if bribe_coin > 0:
		st["infamy"] = snappedf(float(st["infamy"]) + 0.08, 0.000001)
		_push_slot_deed(slot, "Bribe", int(st["settlement_id"]), "Quiet coin passed to electors for candidate %d." % candidate_id)
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:235")
	_add_favor(st, candidate_id, 15 + int(bribe_coin / 10))
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:236")
	(st["endorsements"] as Dictionary)[RealmRng.to_hex64(realm_id)] = {
		"realm_id": realm_id,
		"candidate_id": candidate_id,
		"influence_weight": float(st["influence"]),
		"bribe_coin": bribe_coin,
		"day": sim.sim_day,
	}
	zzt = LoadTrace.zz(zzt, "political_actions.gd endorse_candidate:243")
	return {"ok": true, "slot": slot, "realm_id": realm_id, "candidate_id": candidate_id, "bribe_coin": bribe_coin}


func discover_plot_secret(slot: int, plot_id: int, source: String = "whisper_network") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:248")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:250")
	if not sim.plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id: %d" % plot_id}
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:252")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:253")
	var plot: Dictionary = sim.plots[plot_id]
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:254")
	for existing_v in (st["known_secrets"] as Array):
		if int((existing_v as Dictionary).get("plot_id", 0)) == plot_id:
			return {"ok": true, "already_known": true, "slot": slot, "plot_id": plot_id}
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:257")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:258")
	(st["known_secrets"] as Array).append({
		"plot_id": plot_id,
		"kind": String(plot["kind"]),
		"leader_id": int(plot["leader_id"]),
		"target_id": int(plot["target_id"]),
		"source": source,
		"day": sim.sim_day,
	})
	zzt = LoadTrace.zz(zzt, "political_actions.gd discover_plot_secret:266")
	return {"ok": true, "slot": slot, "plot_id": plot_id}


func join_plot(slot: int, plot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:271")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:273")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:274")
	var res := sim.apply_plot_join(plot_id, slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:275")
	if not bool(res["ok"]):
		return res
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:277")
	var plot: Dictionary = res["plot"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:278")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:279")
	st["infamy"] = snappedf(float(st["infamy"]) + 0.18, 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:280")
	_add_favor(st, int(plot["leader_id"]), 25)
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:281")
	discover_plot_secret(slot, plot_id, "co_conspirator")
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:282")
	(st["plot_actions"] as Array).append({"action": "join", "plot_id": plot_id, "day": sim.sim_day})
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:283")
	_push_slot_deed(slot, "Betray", int(plot["settlement_id"]), "Joined conspiracy '%s'." % String(plot["label"]))
	zzt = LoadTrace.zz(zzt, "political_actions.gd join_plot:284")
	return {"ok": true, "slot": slot, "plot": plot}


func expose_plot(slot: int, plot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:289")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:291")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:292")
	var res := sim.resolve_plot_exposed(plot_id, int(st["actor_id"]), slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:293")
	if not bool(res["ok"]):
		return res
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:295")
	var plot: Dictionary = res["plot"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:296")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:297")
	st["reputation"] = snappedf(float(st["reputation"]) + 28.0, 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:298")
	st["influence"] = snappedf(float(st["influence"]) + 8.0, 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:299")
	var tgt_id := int(plot["target_id"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:300")
	if tgt_id != 0 and sim.notables.has(tgt_id):
		_add_favor(st, tgt_id, 35)
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:302")
	_add_favor(st, int(plot["leader_id"]), -50)
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:303")
	(st["plot_actions"] as Array).append({"action": "expose", "plot_id": plot_id, "day": sim.sim_day})
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:304")
	_push_slot_deed(slot, "Accuse", int(plot["settlement_id"]), "Exposed conspiracy '%s' to the watch." % String(plot["label"]))
	zzt = LoadTrace.zz(zzt, "political_actions.gd expose_plot:305")
	return res


func warn_plot_target(slot: int, plot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:310")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:312")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:313")
	var res := sim.apply_plot_warning(plot_id, slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:314")
	if not bool(res["ok"]):
		return res
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:316")
	var plot: Dictionary = res["plot"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:317")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:318")
	st["reputation"] = snappedf(float(st["reputation"]) + 14.0, 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:319")
	var tgt_id := int(plot["target_id"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:320")
	if tgt_id != 0 and sim.notables.has(tgt_id):
		_add_favor(st, tgt_id, 22)
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:322")
	(st["plot_actions"] as Array).append({"action": "warn", "plot_id": plot_id, "day": sim.sim_day})
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:323")
	_push_slot_deed(slot, "Inform", int(plot["settlement_id"]), "Warned target about '%s'." % String(plot["label"]))
	zzt = LoadTrace.zz(zzt, "political_actions.gd warn_plot_target:324")
	return res


func blackmail_plotter(slot: int, plot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:329")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:331")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:332")
	var res := sim.apply_plot_blackmail(plot_id, slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:333")
	if not bool(res["ok"]):
		return res
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:335")
	var payout := int(res["payout"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:336")
	var plot: Dictionary = res["plot"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:337")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:338")
	st["coin"] = int(st["coin"]) + payout
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:339")
	st["infamy"] = snappedf(float(st["infamy"]) + 0.14, 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:340")
	_add_favor(st, int(plot["leader_id"]), -25)
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:341")
	discover_plot_secret(slot, plot_id, "blackmail_leverage")
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:342")
	(st["plot_actions"] as Array).append({"action": "blackmail", "plot_id": plot_id, "payout": payout, "day": sim.sim_day})
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:343")
	_push_slot_deed(slot, "Threaten", int(plot["settlement_id"]), "Extracted %d coin hush-money over '%s'." % [payout, String(plot["label"])])
	zzt = LoadTrace.zz(zzt, "political_actions.gd blackmail_plotter:344")
	return res


func lobby_policy(slot: int, realm_id: int, policy_id: String, support: bool = true, coin_spent: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _require_active_slot(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:349")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:351")
	if not sim.realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:353")
	if not bool(sim.realms[realm_id]["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:355")
	if not NotablesV2Sim.POLICY_CATALOG.has(policy_id):
		return {"ok": false, "error": "unknown policy_id: %s" % policy_id}
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:357")
	if coin_spent < 0:
		return {"ok": false, "error": "coin_spent must be >= 0"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:359")
	var active_pre: Array = sim.realms[realm_id]["active_policies"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:360")
	if support:
		if policy_id in active_pre:
			return {"ok": false, "error": "policy already active: %s" % policy_id}
		for ex_v in active_pre:
			if NotablesV2Sim.policies_conflict(policy_id, String(ex_v)):
				return {"ok": false, "error": "conflicting_policy: %s conflicts with active %s" % [policy_id, String(ex_v)]}
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:366")
	var st: Dictionary = chk["slot_state"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:367")
	if coin_spent > int(st["coin"]):
		return {"ok": false, "error": "insufficient coin for policy lobby"}

	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:370")
	st["coin"] = int(st["coin"]) - coin_spent
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:371")
	st["client_seq"] = int(st["client_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:372")
	var weight := snappedf(float(st["influence"]) + float(coin_spent) * 0.50, 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:373")
	var lkey := "%s:%s" % [RealmRng.to_hex64(realm_id), policy_id]
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:374")
	if not lobby_tallies.has(lkey):
		lobby_tallies[lkey] = {"support": 0.0, "oppose": 0.0}
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:376")
	var tally: Dictionary = lobby_tallies[lkey]
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:377")
	if support:
		tally["support"] = snappedf(float(tally["support"]) + weight, 0.000001)
	else:
		tally["oppose"] = snappedf(float(tally["oppose"]) + weight, 0.000001)

	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:382")
	var enacted := false
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:383")
	var repealed := false
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:384")
	var active: Array = sim.realms[realm_id]["active_policies"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:385")
	if support and not (policy_id in active) and float(tally["support"]) >= 30.0:
		var er := sim.enact_policy(realm_id, policy_id, int(st["actor_id"]), true)
		enacted = bool(er["ok"])
	elif (not support) and (policy_id in active) and float(tally["oppose"]) >= 30.0:
		var rr := sim.repeal_policy(realm_id, policy_id, int(st["actor_id"]), true)
		repealed = bool(rr["ok"])

	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:392")
	st["reputation"] = snappedf(float(st["reputation"]) + (6.0 if enacted or repealed else 2.0), 0.000001)
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:393")
	(st["policy_lobbies"] as Array).append({
		"realm_id": realm_id,
		"policy_id": policy_id,
		"support": support,
		"coin_spent": coin_spent,
		"weight_added": weight,
		"enacted": enacted,
		"repealed": repealed,
		"day": sim.sim_day,
	})
	zzt = LoadTrace.zz(zzt, "political_actions.gd lobby_policy:403")
	return {
		"ok": true,
		"slot": slot,
		"realm_id": realm_id,
		"policy_id": policy_id,
		"enacted": enacted,
		"repealed": repealed,
		"tally": tally.duplicate(true),
	}


func back_ambition(
	slot: int, notable_id: int, ambition_id: String,
	coin_gift: int = 0, clear_blocker: bool = false
) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	if coin_gift < 0:
		return {"ok": false, "error": "coin_gift must be >= 0"}
	var st: Dictionary = chk["slot_state"]
	if coin_gift > int(st["coin"]):
		return {"ok": false, "error": "insufficient coin for ambition backing"}

	var progress_delta := snappedf(clampf(0.18 + float(coin_gift) * 0.005, 0.0, 10.0), 0.000001)
	var res := sim.boost_ambition(notable_id, ambition_id, progress_delta, clear_blocker)
	if not bool(res["ok"]):
		return res

	st["coin"] = int(st["coin"]) - coin_gift
	st["client_seq"] = int(st["client_seq"]) + 1
	st["reputation"] = snappedf(float(st["reputation"]) + 8.0, 0.000001)
	_add_favor(st, notable_id, 18 + int(coin_gift / 8))
	(st["backed_ambitions"] as Array).append({
		"notable_id": notable_id,
		"ambition_id": ambition_id,
		"coin_gift": coin_gift,
		"progress_delta": progress_delta,
		"cleared_blocker": clear_blocker,
		"day": sim.sim_day,
	})
	return {"ok": true, "slot": slot, "ambition": res["ambition"]}


func _add_favor(st: Dictionary, notable_id: int, delta: int) -> void:
	var zzt := Time.get_ticks_usec()
	var favs: Dictionary = st["favors"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd _add_favor:449")
	var k := RealmRng.to_hex64(notable_id)
	zzt = LoadTrace.zz(zzt, "political_actions.gd _add_favor:450")
	favs[k] = int(favs.get(k, 0)) + delta


# ==============================================================================
# SAVEGAME `NOTB` CHUNK & `GameSession` MIXED-SCOPE SERIALIZATION (docs/SAVES.md)
# ==============================================================================

## Declares canonical SaveGame chunk tag `"NOTB"` (`mixed`: section 255 shared + sections 0..254 per-slot).
func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "NOTB"


## Section 255 (`SaveGame.SHARED_SECTION`): shared NotablesV2Sim + lobby tallies.
func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lob_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd save_shared_dict:465")
	var lks: Array = lobby_tallies.keys()
	zzt = LoadTrace.zz(zzt, "political_actions.gd save_shared_dict:466")
	lks.sort()
	zzt = LoadTrace.zz(zzt, "political_actions.gd save_shared_dict:467")
	for lk in lks:
		lob_out[String(lk)] = (lobby_tallies[lk] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "political_actions.gd save_shared_dict:469")
	var raw := {
		"format": SHARED_SECTION_FORMAT,
		"version": SNAPSHOT_VERSION,
		"sim": sim.to_save_dict() if sim != null else {},
		"lobby_tallies": lob_out,
	}
	zzt = LoadTrace.zz(zzt, "political_actions.gd save_shared_dict:475")
	return RealmRng.encode_json_safe(raw, false)


## Restores section 255 (`SaveGame.SHARED_SECTION`) atomically.
func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:482")
	if not (d is Dictionary):
		return {"ok": false, "error": "NOTB shared section must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:484")
	var dec := NotablesV2Sim.decode_i64_tree(d)
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:485")
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "NOTB shared decode failed: %s" % String(dec.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:487")
	var raw: Dictionary = dec["value"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:488")
	if String(raw.get("format", "")) != SHARED_SECTION_FORMAT:
		return {"ok": false, "error": "unexpected NOTB shared format"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:490")
	if not (raw.get("version") is int) or int(raw["version"]) != SNAPSHOT_VERSION:
		return {"ok": false, "error": "unsupported NOTB shared version"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:492")
	var lob_chk := _validate_lobby_tallies(raw.get("lobby_tallies", null))
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:493")
	if not bool(lob_chk["ok"]):
		return lob_chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:495")
	var sim_probe := NotablesV2Sim.new(1)
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:496")
	var probe_res := sim_probe.from_save_dict(raw.get("sim", null))
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:497")
	if not bool(probe_res["ok"]):
		return {"ok": false, "error": "NOTB shared sim validation failed: %s" % String(probe_res["error"])}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:499")
	var apply_res := sim.from_save_dict(raw["sim"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:500")
	if not bool(apply_res["ok"]):
		return apply_res
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:502")
	lobby_tallies = lob_chk["map"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_shared_dict:503")
	return {"ok": true, "error": ""}


## Slot section `0..254`: isolated per-slot political ledger (`$i64`-safe).
func to_slot_save_dict(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slot_ledgers.has(slot):
		return {"format": SLOT_SECTION_FORMAT, "version": SNAPSHOT_VERSION, "present": false, "slot": slot}
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_slot_save_dict:510")
	var raw := {
		"format": SLOT_SECTION_FORMAT,
		"version": SNAPSHOT_VERSION,
		"present": true,
		"slot": slot,
		"ledger": (slot_ledgers[slot] as Dictionary).duplicate(true),
	}
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_slot_save_dict:517")
	return RealmRng.encode_json_safe(raw, false)


## Restores one slot section `0..254` atomically.
func from_slot_save_dict(slot: int, d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "NOTB slot section out of range 0..254: %d" % slot}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:524")
	if not (d is Dictionary):
		return {"ok": false, "error": "NOTB slot section must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:526")
	var dec := NotablesV2Sim.decode_i64_tree(d)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:527")
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "NOTB slot decode failed: %s" % String(dec.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:529")
	var raw: Dictionary = dec["value"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:530")
	if String(raw.get("format", "")) != SLOT_SECTION_FORMAT:
		return {"ok": false, "error": "unexpected NOTB slot format"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:532")
	if not (raw.get("version") is int) or int(raw["version"]) != SNAPSHOT_VERSION:
		return {"ok": false, "error": "unsupported NOTB slot version"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:534")
	if not bool(raw.get("present", false)):
		slot_ledgers.erase(slot)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:537")
	var chk := _validate_slot_row(slot, raw.get("ledger", null))
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:538")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:540")
	slot_ledgers[slot] = chk["row"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_slot_save_dict:541")
	return {"ok": true, "error": ""}


## Builds a canonical SaveGame Format-3 `NOTB` sectioned chunk (section 255 + slot sections 0..254).
func build_notb_chunk(slot_filter: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sections: Array = []
	zzt = LoadTrace.zz(zzt, "political_actions.gd build_notb_chunk:547")
	sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, save_shared_dict()))
	zzt = LoadTrace.zz(zzt, "political_actions.gd build_notb_chunk:548")
	var slots_to_write: Array[int] = []
	zzt = LoadTrace.zz(zzt, "political_actions.gd build_notb_chunk:549")
	if slot_filter.is_empty():
		for s: int in slot_ids():
			if s >= 0 and s < SaveGame.SHARED_SECTION:
				slots_to_write.append(s)
	else:
		for s_v in slot_filter:
			var si := int(s_v)
			if si >= 0 and si < SaveGame.SHARED_SECTION and not (si in slots_to_write):
				slots_to_write.append(si)
		slots_to_write.sort()
	zzt = LoadTrace.zz(zzt, "political_actions.gd build_notb_chunk:559")
	for s: int in slots_to_write:
		sections.append(SaveGame.slot_section(s, to_slot_save_dict(s)))
	zzt = LoadTrace.zz(zzt, "political_actions.gd build_notb_chunk:561")
	return SaveGame.make_sectioned_chunk("NOTB", sections)


## Atomically restores from a decoded SaveGame Format-3 `NOTB` chunk (`chunks_by_tag["NOTB"]`).
func load_notb_chunk(chunk: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:568")
	if not chunk.has("decoded_sections") or not (chunk["decoded_sections"] is Dictionary):
		return {"ok": false, "error": "NOTB chunk missing decoded_sections"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:570")
	var dsecs: Dictionary = chunk["decoded_sections"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:571")
	var shared_k := str(SaveGame.SHARED_SECTION)
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:572")
	if not dsecs.has(shared_k):
		return {"ok": false, "error": "NOTB chunk missing section 255 (shared notables state)"}

	# Snapshot current state for atomic rollback on any error
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:576")
	var backup := to_save_dict()
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:577")
	var sh_res := load_shared_dict(dsecs[shared_k])
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:578")
	if not bool(sh_res["ok"]):
		from_save_dict(backup)
		return sh_res

	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:582")
	var new_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:583")
	for sk in dsecs.keys():
		var sks := String(sk)
		if sks == shared_k:
			continue
		if not sks.is_valid_int():
			from_save_dict(backup)
			return {"ok": false, "error": "NOTB non-integer section key: %s" % sks}
		var slot := sks.to_int()
		var dec := NotablesV2Sim.decode_i64_tree(dsecs[sk])
		if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
			from_save_dict(backup)
			return {"ok": false, "error": "NOTB slot %d decode failed" % slot}
		var raw_s: Dictionary = dec["value"]
		if String(raw_s.get("format", "")) != SLOT_SECTION_FORMAT:
			from_save_dict(backup)
			return {"ok": false, "error": "NOTB slot %d unexpected format" % slot}
		if bool(raw_s.get("present", false)):
			var rchk := _validate_slot_row(slot, raw_s.get("ledger", null))
			if not bool(rchk["ok"]):
				from_save_dict(backup)
				return rchk
			new_slots[slot] = rchk["row"]

	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:606")
	slot_ledgers = new_slots
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_notb_chunk:607")
	return {"ok": true, "state_hash": state_hash(), "slots_restored": slot_ids()}


# ==============================================================================
# FULL-BUNDLE DETERMINISTIC JSON SAVE / LOAD (`to_save_dict` / `from_save_dict`)
# ==============================================================================

func to_raw_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_raw_dict:616")
	for s: int in slot_ids():
		slots_out[RealmRng.to_hex64(s)] = (slot_ledgers[s] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "political_actions.gd to_raw_dict:619")
	var lob_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_raw_dict:620")
	var lks: Array = lobby_tallies.keys()
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_raw_dict:621")
	lks.sort()
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_raw_dict:622")
	for lk in lks:
		lob_out[String(lk)] = (lobby_tallies[lk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "political_actions.gd to_raw_dict:625")
	return {
		"format": SNAPSHOT_FORMAT,
		"version": SNAPSHOT_VERSION,
		"sim": sim.to_raw_dict() if sim != null else {},
		"slot_ledgers": slots_out,
		"lobby_tallies": lob_out,
	}


func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(to_raw_dict())


func to_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var raw := to_raw_dict()
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_save_dict:640")
	var h := RealmRng.hash_variant(raw)
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_save_dict:641")
	var enc: Dictionary = RealmRng.encode_json_safe(raw, false)
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_save_dict:642")
	enc["state_hash_hex"] = h
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_save_dict:643")
	return enc


## Dual-signature helper: `to_dict(slot)` for GameSession per-slot chunking, `to_dict()` for full bundle.
func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot >= 0:
		return to_slot_save_dict(slot)
	zzt = LoadTrace.zz(zzt, "political_actions.gd to_dict:650")
	return to_save_dict()


func save_json() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.canonical_json(to_save_dict(), false)


## Atomic validated restore of BOTH sim and all slot ledgers.
func from_save_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:661")
	if not (d is Dictionary):
		return {"ok": false, "error": "snapshot root must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:663")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:664")
	if String(dd.get("format", "")) != SNAPSHOT_FORMAT:
		return {"ok": false, "error": "unsupported bundle format: %s" % String(dd.get("format", ""))}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:666")
	if not dd.has("state_hash_hex") or not (dd["state_hash_hex"] is String):
		return {"ok": false, "error": "missing state_hash_hex checksum"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:668")
	var claimed_hash := String(dd["state_hash_hex"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:669")
	if not NotablesV2Sim._is_valid_digest_hex(claimed_hash):
		return {"ok": false, "error": "malformed state_hash_hex checksum"}

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:672")
	var body := dd.duplicate(true)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:673")
	body.erase("state_hash_hex")
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:674")
	var dec := NotablesV2Sim.decode_i64_tree(body)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:675")
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode error: %s" % String(dec.get("error", "not dict"))}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:677")
	var raw: Dictionary = dec["value"]

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:679")
	if not (raw.get("version") is int) or int(raw["version"]) != SNAPSHOT_VERSION:
		return {"ok": false, "error": "unsupported bundle version"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:681")
	if not raw.has("sim") or not (raw["sim"] is Dictionary):
		return {"ok": false, "error": "missing sim table"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:683")
	if not raw.has("slot_ledgers") or not (raw["slot_ledgers"] is Dictionary):
		return {"ok": false, "error": "slot_ledgers must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:685")
	if not raw.has("lobby_tallies") or not (raw["lobby_tallies"] is Dictionary):
		return {"ok": false, "error": "lobby_tallies must be Dictionary"}

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:688")
	var computed_hash := RealmRng.hash_variant(raw)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:689")
	if computed_hash != claimed_hash:
		return {"ok": false, "error": "checksum mismatch: expected %s got %s" % [claimed_hash, computed_hash]}

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:692")
	var new_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:693")
	for sk_v in (raw["slot_ledgers"] as Dictionary).keys():
		var sk_p := RealmRng.from_hex64(String(sk_v), true)
		if not bool(sk_p["ok"]):
			return {"ok": false, "error": "invalid hex64 slot key: %s" % String(sk_v)}
		var slot_int := int(sk_p["value"])
		if slot_int < 0:
			return {"ok": false, "error": "negative slot rejected: %d" % slot_int}
		var rchk := _validate_slot_row(slot_int, (raw["slot_ledgers"] as Dictionary)[sk_v])
		if not bool(rchk["ok"]):
			return rchk
		new_slots[slot_int] = rchk["row"]

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:705")
	var lob_chk := _validate_lobby_tallies(raw["lobby_tallies"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:706")
	if not bool(lob_chk["ok"]):
		return lob_chk

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:709")
	var sim_probe := NotablesV2Sim.new(1)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:710")
	var inner_enc: Dictionary = RealmRng.encode_json_safe(raw["sim"], false)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:711")
	inner_enc["state_hash_hex"] = RealmRng.hash_variant(raw["sim"])
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:712")
	var sim_chk := sim_probe.from_save_dict(inner_enc)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:713")
	if not bool(sim_chk["ok"]):
		return {"ok": false, "error": "inner sim validation failed: %s" % String(sim_chk["error"])}

	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:716")
	var sim_apply := sim.from_save_dict(inner_enc)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:717")
	if not bool(sim_apply["ok"]):
		return sim_apply
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:719")
	slot_ledgers = new_slots
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:720")
	lobby_tallies = lob_chk["map"]
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_save_dict:721")
	return {"ok": true, "state_hash": state_hash()}


## Dual-signature helper: `from_dict(slot, d)` for GameSession per-slot chunking, `from_dict(d)` for full bundle.
func from_dict(arg0: Variant, arg1: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if arg0 is int and arg1 != null:
		return from_slot_save_dict(int(arg0), arg1)
	zzt = LoadTrace.zz(zzt, "political_actions.gd from_dict:728")
	return from_save_dict(arg0)


func load_json(json_text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if json_text.strip_edges().is_empty():
		return {"ok": false, "error": "empty json"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_json:734")
	var parsed := RealmRng.parse_json_safe(json_text)
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_json:735")
	if not bool(parsed["ok"]):
		return {"ok": false, "error": "malformed json: %s" % String(parsed["error"])}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_json:737")
	if not (parsed["value"] is Dictionary):
		return {"ok": false, "error": "malformed json: root must be object"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd load_json:739")
	return from_save_dict(parsed["value"])


static func _validate_slot_row(slot_int: int, row_v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (row_v is Dictionary):
		return {"ok": false, "error": "slot row must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:745")
	var row: Dictionary = row_v
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:746")
	if not (row.get("slot") is int) or int(row["slot"]) != slot_int:
		return {"ok": false, "error": "slot mismatch in row"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:748")
	if not (row.get("name") is String) or not (row.get("active") is bool):
		return {"ok": false, "error": "invalid name/active in slot row"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:750")
	for ik: String in ["actor_id", "realm_id", "settlement_id", "client_seq", "coin"]:
		if not (row.get(ik) is int):
			return {"ok": false, "error": "invalid int field '%s' in slot row" % ik}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:753")
	if int(row["coin"]) < 0 or int(row["client_seq"]) < 0:
		return {"ok": false, "error": "negative coin or client_seq in slot row"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:755")
	if not NotablesV2Sim._is_finite_number(row.get("influence", NAN)) or float(row["influence"]) < 0.0 or float(row["influence"]) > 10000.0:
		return {"ok": false, "error": "invalid influence in slot row"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:757")
	if not NotablesV2Sim._is_finite_number(row.get("reputation", NAN)) or not NotablesV2Sim._is_finite_number(row.get("infamy", NAN)):
		return {"ok": false, "error": "non-finite reputation/infamy in slot row"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:759")
	if not (row.get("favors") is Dictionary) or not (row.get("endorsements") is Dictionary):
		return {"ok": false, "error": "invalid dict ledger types in slot row"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:761")
	for ak: String in ["known_secrets", "backed_ambitions", "policy_lobbies", "plot_actions"]:
		if not (row.get(ak) is Array):
			return {"ok": false, "error": "missing or invalid '%s' array in slot row" % ak}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_slot_row:764")
	return {"ok": true, "row": row.duplicate(true)}


static func _validate_lobby_tallies(raw_v: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "lobby_tallies must be Dictionary"}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_lobby_tallies:770")
	var new_lobbies: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_lobby_tallies:771")
	for lk_v in (raw_v as Dictionary).keys():
		var lv: Variant = (raw_v as Dictionary)[lk_v]
		if not (lv is Dictionary):
			return {"ok": false, "error": "lobby tally must be Dictionary"}
		var ld: Dictionary = lv
		if not NotablesV2Sim._is_finite_number(ld.get("support", NAN)) or not NotablesV2Sim._is_finite_number(ld.get("oppose", NAN)):
			return {"ok": false, "error": "non-finite lobby tally"}
		if float(ld["support"]) < 0.0 or float(ld["oppose"]) < 0.0:
			return {"ok": false, "error": "negative lobby tally"}
		new_lobbies[String(lk_v)] = ld.duplicate(true)
	zzt = LoadTrace.zz(zzt, "political_actions.gd _validate_lobby_tallies:781")
	return {"ok": true, "map": new_lobbies}
