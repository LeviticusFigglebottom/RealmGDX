class_name CcSession
extends RefCounted
## Integrated Multiplayer-Ready Orchestrator for M7 Craft Sessions & Crime (`game/crime/`).
## Composes `SimpleCraftSim` (`LDGR` slot chunk), `TrialSim`, `DisguiseSim`, and `UnderworldSim`
## (`CRIM` mixed chunk) under strict `player_slot: int` (0..254) isolation.
##
## Uses ONLY canonical Step 0 core helpers:
##   - `DataRoot` (via `CcData`), `RealmRng` (SplitMix64 + lossless `$i64` JSON + SHA-256),
##     `SaveGame` (`CRIM` + `LDGR` chunks), `NoticeFeed`, `CommandOps` (dynamic registration), `GameSession`.
## ZERO forked RNG/DataRoot helpers; ZERO player singletons; ZERO `*_hex` keys; ZERO `var_to_bytes`.

const SCHEMA_VERSION := 1

var data: CcData
var world_seed: int = 20261212
var current_tick: int = 0
var slots_by_id: Dictionary = {}   # int -> {slot, person_id, name, culture}

var craft: SimpleCraftSim
var trials: TrialSim
var disguise: DisguiseSim
var underworld: UnderworldSim
var notice_feed: NoticeFeed = null


static func register_ops() -> bool:
	var ok := true
	ok = CommandOps.register(&"forge_start", CommandOps.Route.SIM, ["material_id"]) and ok
	ok = CommandOps.register(&"forge_step", CommandOps.Route.SIM, ["dt_s"]) and ok
	ok = CommandOps.register(&"forge_strike", CommandOps.Route.SIM, []) and ok
	ok = CommandOps.register(&"forge_quench", CommandOps.Route.SIM, []) and ok
	ok = CommandOps.register(&"cook_start", CommandOps.Route.SIM, ["template_id"]) and ok
	ok = CommandOps.register(&"cook_step", CommandOps.Route.SIM, ["dt_s"]) and ok
	ok = CommandOps.register(&"cook_stir", CommandOps.Route.SIM, []) and ok
	ok = CommandOps.register(&"cook_pull", CommandOps.Route.SIM, []) and ok
	ok = CommandOps.register(&"trial_begin", CommandOps.Route.SIM, ["jurisdiction", "judge"]) and ok
	ok = CommandOps.register(&"trial_plea", CommandOps.Route.SIM, ["verb"]) and ok
	ok = CommandOps.register(&"trial_resolve", CommandOps.Route.SIM, []) and ok
	ok = CommandOps.register(&"disguise_equip", CommandOps.Route.SIM, ["garb_faction"]) and ok
	ok = CommandOps.register(&"disguise_clear", CommandOps.Route.SIM, []) and ok
	ok = CommandOps.register(&"disguise_check", CommandOps.Route.SIM, ["observer"]) and ok
	ok = CommandOps.register(&"fence_sell", CommandOps.Route.SIM, ["syndicate_id", "item_id"]) and ok
	ok = CommandOps.register(&"fence_launder_start", CommandOps.Route.SIM, ["syndicate_id", "item_id"]) and ok
	ok = CommandOps.register(&"fence_launder_collect", CommandOps.Route.SIM, ["syndicate_id", "item_id"]) and ok
	ok = CommandOps.register(&"underworld_contract_accept", CommandOps.Route.SIM, ["syndicate_id", "title", "reward_cp"]) and ok
	ok = CommandOps.register(&"underworld_contract_complete", CommandOps.Route.SIM, ["contract_id"]) and ok
	return ok


func _init(p_data: CcData, p_seed: int = 20261212) -> void:
	register_ops()
	data = p_data
	world_seed = p_seed
	craft = SimpleCraftSim.new(p_data, p_seed)
	trials = TrialSim.new(p_data, p_seed)
	disguise = DisguiseSim.new(p_seed)
	underworld = UnderworldSim.new(p_seed)


# ---- NoticeFeed, Chronicle & GameSession Integration ----

func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	trials.notice_feed = feed
	disguise.notice_feed = feed
	underworld.notice_feed = feed
	if feed != null:
		for s: int in active_slots():
			feed.register_slot(s)


## Registers both `CcSession` (`CRIM`, mixed) and `SimpleCraftSim` (`LDGR`, slot) on a `GameSession`.
func register_with_session(session: GameSession) -> void:
	if session == null:
		return
	attach_notice_feed(session.notice_feed)
	if session.is_chronicle_ready():
		bind_chronicle(session.chronicle)
	session.register_subsystem("crime", self)
	session.register_subsystem("craft_sessions", craft)
	for s: int in session.active_slot_ids():
		if not is_slot_active(s):
			var pid := int(session.slots.person_of(s)) if session.slots != null else 0
			on_join_slot(s, pid, current_tick)
		craft.on_join_slot(s, 0, current_tick)


## Binds live native Chronicle 64-bit realm, settlement, and notable IDs into trials, disguise, and underworld.
func bind_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	if chronicle.has_method(&"get_seed"):
		var cseed := int(chronicle.call(&"get_seed"))
		if cseed != 0:
			world_seed = cseed
			craft.world_seed = cseed
			trials.world_seed = cseed
			disguise.world_seed = cseed
			underworld.world_seed = cseed
	if chronicle.has_method(&"get_tick"):
		var ctick := int(chronicle.call(&"get_tick"))
		if ctick >= 0:
			current_tick = ctick
			underworld.current_tick = ctick

	var realms: Array = chronicle.call(&"get_realms") if chronicle.has_method(&"get_realms") else []
	var settlements: Array = chronicle.call(&"get_settlements") if chronicle.has_method(&"get_settlements") else []
	var notables: Array = chronicle.call(&"get_notables", 24) if chronicle.has_method(&"get_notables") else []

	var alive_realms: Array[Dictionary] = []
	for rv: Variant in realms:
		if rv is Dictionary and bool((rv as Dictionary).get("alive", true)):
			alive_realms.append(rv as Dictionary)
	var valid_setls: Array[Dictionary] = []
	for sv: Variant in settlements:
		if sv is Dictionary and int((sv as Dictionary).get("id", 0)) > 0:
			valid_setls.append(sv as Dictionary)

	if not valid_setls.is_empty():
		var sid0 := int(valid_setls[0]["id"])
		var sid1 := int(valid_setls[1]["id"]) if valid_setls.size() > 1 else sid0
		disguise.default_settlement_id = sid0
		trials.jurisdiction_settlement_ids["crown_watch"] = sid0
		trials.jurisdiction_settlement_ids["merchant_guild"] = sid1
		if underworld.syndicates_by_id.has("thieves_guild"):
			(underworld.syndicates_by_id["thieves_guild"] as Dictionary)["settlement_id"] = sid0
		if underworld.syndicates_by_id.has("smugglers_ring"):
			(underworld.syndicates_by_id["smugglers_ring"] as Dictionary)["settlement_id"] = sid1

	for i in alive_realms.size():
		var r: Dictionary = alive_realms[i]
		var rid := int(r.get("id", 0))
		var rser := int(r.get("serial", i + 1))
		var cap := int(r.get("capital", 0))
		if cap <= 0 and not valid_setls.is_empty():
			cap = int(valid_setls[i % valid_setls.size()]["id"])
		var rkey := "realm_%d" % rser
		if cap > 0:
			trials.jurisdiction_settlement_ids[rkey] = cap
			var rname := String(r.get("name", "")).strip_edges()
			if rname != "":
				trials.jurisdiction_settlement_ids[rname] = cap
		if i == 0:
			if cap > 0:
				trials.jurisdiction_settlement_ids["crown_watch"] = cap
				disguise.default_settlement_id = cap
			if underworld.syndicates_by_id.has("thieves_guild") and rid > 0:
				(underworld.syndicates_by_id["thieves_guild"] as Dictionary)["chronicle_faction_id"] = rid
		elif i == 1:
			if cap > 0:
				trials.jurisdiction_settlement_ids["merchant_guild"] = cap
			if underworld.syndicates_by_id.has("smugglers_ring") and rid > 0:
				(underworld.syndicates_by_id["smugglers_ring"] as Dictionary)["chronicle_faction_id"] = rid

	return {
		"ok": true,
		"error": "",
		"seed": world_seed,
		"tick": current_tick,
		"realm_count": alive_realms.size(),
		"settlement_count": valid_setls.size(),
		"notable_count": notables.size(),
		"realms": alive_realms,
		"settlements": valid_setls,
		"notables": notables,
	}


## Converts a live Chronicle notable Dictionary into a TrialSim judge_spec with real 64-bit PersonId & traits.
static func make_judge_from_chronicle(notable: Dictionary, culture_id: String = "hearthfolk") -> Dictionary:
	var pid := int(notable.get("id", 1))
	var pname := String(notable.get("name", "Magistrate")).strip_edges()
	if pname == "":
		pname = "Magistrate"
	var honest := 0
	var cruel := 0
	var greedy := 0
	var lawful := 0
	var tr: Variant = notable.get("traits", null)
	if (tr is PackedInt32Array or tr is Array) and tr.size() >= 8:
		# Chronicle trait order: [0]=bold, [1]=kind, [2]=honest, [3]=greedy, [4]=pious, [5]=ambitious, [6]=loyal, [7]=hot
		honest = clampi(int(tr[2]), -100, 100)
		cruel = clampi(-int(tr[1]), -100, 100)
		greedy = clampi(int(tr[3]), -100, 100)
		lawful = clampi(int(tr[6]), -100, 100)
	return {
		"judge_id": pid,
		"name": pname,
		"culture_id": culture_id,
		"honest": honest,
		"cruel": cruel,
		"greedy": greedy,
		"lawful": lawful,
	}


## Converts a live Chronicle notable Dictionary into a TrialSim witness entry with real 64-bit PersonId.
static func make_witness_from_chronicle(
	notable: Dictionary,
	hops: int = 0,
	confidence: int = 230,
	distortion: int = 0,
	credibility: float = 1.0
) -> Dictionary:
	var pid := int(notable.get("id", 1))
	var pname := String(notable.get("name", "Witness")).strip_edges()
	if pname == "":
		pname = "Witness"
	return {
		"witness_id": pid,
		"name": pname,
		"hops": hops,
		"confidence": confidence,
		"distortion": distortion,
		"credibility": credibility,
	}


## Converts a live Chronicle notable Dictionary into a DisguiseSim observer entry with real 64-bit PersonId.
static func make_observer_from_chronicle(notable: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var pid := int(notable.get("id", 1))
	var out := {
		"npc_id": pid,
		"role": String(opts.get("role", String(notable.get("role", "guard")))),
		"faction": String(opts.get("faction", "crown_watch")),
		"rank": int(opts.get("rank", 2)),
		"distance_m": float(opts.get("distance_m", 4.0)),
		"familiarity": float(opts.get("familiarity", 0.3)),
		"is_eyewitness": bool(opts.get("is_eyewitness", false)),
		"spoke_to_npc": bool(opts.get("spoke_to_npc", false)),
		"light_level": float(opts.get("light_level", 0.85)),
	}
	if opts.has("settlement_id"):
		out["settlement_id"] = int(opts["settlement_id"])
	return out


# ---- GameSession Subsystem Protocol (SaveGame CRIM Chunk, scope = "mixed") ----

func save_chunk_tag() -> String:
	return "CRIM"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(slot: int, person_id: int = 0, tick: int = 0) -> void:
	if not CcData.is_valid_slot(slot):
		return
	if not is_slot_active(slot):
		var res := join_slot(slot, "Player Slot %d" % slot, 300, "hearthfolk", person_id)
		if bool(res["ok"]) and tick > current_tick:
			current_tick = tick
	elif person_id != 0:
		(slots_by_id[slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if is_slot_active(slot):
		leave_slot(slot)


func join_slot(slot: int, display_name: String, initial_coin: int = 300, culture: String = "hearthfolk", person_id: int = 0) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not CcData.is_valid_slot(slot) or initial_coin < 0 or display_name.strip_edges() == "":
		return {"ok": false, "error": "invalid_join_params"}
	if not data.culture_laws.has(culture) and not data.cuisines.has(culture):
		return {"ok": false, "error": "unknown_culture:%s" % culture}
	if slots_by_id.has(slot):
		return {"ok": false, "error": "slot_already_active:%d" % slot}
	slots_by_id[slot] = {
		"slot": slot,
		"person_id": person_id,
		"name": display_name,
		"culture": culture,
	}
	trials.ensure_slot(slot, initial_coin, 10)
	disguise.ensure_slot(slot)
	underworld.ensure_slot(slot, initial_coin)
	craft._ensure_slot_lists(slot)
	if notice_feed != null:
		notice_feed.register_slot(slot)
	return {"ok": true, "error": "", "slot": slot}


func is_slot_active(slot: int) -> bool:
	return CcData.is_valid_slot(slot) and slots_by_id.has(slot)


func leave_slot(slot: int) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not slots_by_id.has(slot):
		return {"ok": false, "error": "slot_not_active:%d" % slot}
	slots_by_id.erase(slot)
	craft.forge_sessions_by_slot.erase(slot)
	craft.cook_sessions_by_slot.erase(slot)
	trials.active_trials_by_slot.erase(slot)
	return {"ok": true, "error": "", "slot": slot}


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in slots_by_id.keys():
		out.append(int(k))
	out.sort()
	return out


func advance_ticks(delta_ticks: int) -> Dictionary:
	if delta_ticks < 0:
		return {"ok": false, "error": "negative_delta_ticks"}
	var nxt := CcData.add_int_safe(current_tick, delta_ticks)
	if not bool(nxt["ok"]):
		return {"ok": false, "error": "tick_overflow"}
	var ur := underworld.advance_ticks(delta_ticks)
	if not bool(ur["ok"]):
		return ur
	current_tick = int(nxt["value"])
	return {"ok": true, "error": "", "current_tick": current_tick}


# ---- CommandBus / CommandOps Dispatch ----

## Dispatches validated SIM GameCommands (built-in `craft`/`pay`/`sell` + registered crime/craft ops).
func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null or not is_slot_active(cmd.slot):
		return {"ok": false, "error": "invalid_command_or_unregistered_slot"}
	var slot := cmd.slot
	var a := cmd.args
	match cmd.op:
		&"craft":
			var recipe := String(a["recipe"])
			var kind := String(a.get("kind", "cook" if recipe.begins_with("cook:") or recipe.begins_with("dish.") else "forge"))
			if kind == "cook":
				var spec := a.duplicate(true)
				if not spec.has("template_id"):
					spec["template_id"] = recipe.trim_prefix("cook:")
				return craft.start_cook_session(slot, spec, current_tick)
			var fspec := a.duplicate(true)
			if not fspec.has("material_id"):
				fspec["material_id"] = String(a.get("material_id", "iron.wrought"))
			if not fspec.has("base_id") and recipe.begins_with("wpn."):
				fspec["base_id"] = recipe
			return craft.start_forge_session(slot, fspec, current_tick)
		&"forge_start":
			return craft.start_forge_session(slot, a, current_tick)
		&"forge_step":
			return craft.step_forge(slot, float(a["dt_s"]), String(a.get("action", "")))
		&"forge_strike":
			return craft.hammer_strike(slot, float(a.get("gauge_pos_override", -1.0)))
		&"forge_quench":
			return craft.quench_and_finish(slot, String(a.get("quench_id", "")), String(a.get("temper_id", "")))
		&"cook_start":
			return craft.start_cook_session(slot, a, current_tick)
		&"cook_step":
			return craft.step_cook(slot, float(a["dt_s"]), float(a.get("heat_level", 0.72)))
		&"cook_stir":
			return craft.stir_pot(slot)
		&"cook_pull":
			return craft.pull_dish(slot, float(a.get("ambient_c", 20.0)), String(a.get("container_id", "open")))
		&"trial_begin":
			var judge_v: Variant = a["judge"]
			if not (judge_v is Dictionary):
				return {"ok": false, "error": "judge_must_be_dict"}
			var wits: Array = a.get("witnesses", []) if (a.get("witnesses") is Array) else []
			var evs: Array = a.get("evidence", []) if (a.get("evidence") is Array) else []
			return trials.begin_trial(
				slot,
				String(a["jurisdiction"]),
				judge_v as Dictionary,
				wits,
				evs,
				String(a.get("arrest_mode", "arrested")),
				current_tick
			)
		&"trial_plea":
			var pargs: Dictionary = a.get("args", {}) if (a.get("args") is Dictionary) else {}
			return trials.submit_defense(slot, String(a["verb"]), pargs)
		&"trial_resolve":
			return trials.resolve_trial(slot)
		&"pay":
			var target := String(a["to"])
			var amt := int(a["amount"])
			if target == "magistrate" and trials.active_trials_by_slot.has(slot):
				return trials.submit_defense(slot, "bribe_magistrate", {"coin_offered": amt})
			return trials.pay_bounty(slot, amt, String(a.get("jurisdiction", "")), current_tick)
		&"disguise_equip":
			return disguise.equip_disguise(slot, a)
		&"disguise_clear":
			return disguise.clear_disguise(slot)
		&"disguise_check":
			var obs_v: Variant = a["observer"]
			if not (obs_v is Dictionary):
				return {"ok": false, "error": "observer_must_be_dict"}
			return disguise.evaluate_recognition(slot, obs_v as Dictionary, current_tick)
		&"sell":
			return underworld.sell_to_legal_merchant(slot, String(a["item"]), String(a.get("merchant_id", "merchant_general")), current_tick)
		&"fence_sell":
			return underworld.sell_to_fence(slot, String(a["syndicate_id"]), String(a["item_id"]), current_tick)
		&"fence_launder_start":
			return underworld.start_launder_item(slot, String(a["syndicate_id"]), String(a["item_id"]), current_tick)
		&"fence_launder_collect":
			return underworld.collect_laundered_item(slot, String(a["syndicate_id"]), String(a["item_id"]), current_tick)
		&"underworld_contract_accept":
			return underworld.accept_contract(slot, String(a["syndicate_id"]), String(a["title"]), int(a["reward_cp"]), int(a.get("standing_gain", 12)))
		&"underworld_contract_complete":
			return underworld.complete_contract(slot, int(a["contract_id"]))
		_:
			return {"ok": false, "error": "unhandled_crime_craft_op:%s" % String(cmd.op)}


# ---- Deterministic SHA-256 Hashing ----

func slot_hash(slot: int) -> String:
	if not CcData.is_valid_slot(slot):
		return ""
	return RealmRng.hash_variant({
		"meta": slots_by_id.get(slot, {}),
		"craft": craft.slot_hash(slot),
		"trials": trials.slot_hash(slot),
		"disguise": disguise.slot_hash(slot),
		"underworld": underworld.slot_hash(slot),
	})


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


# ---- SaveGame CRIM (mixed) & LDGR (slot) Chunk Serialization ----

## Section 255 of CRIM chunk (shared seed, tick, syndicates, fence vault, trial/crime seq counters).
func save_shared_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"trials": trials.to_shared_save_dict(),
		"disguise": disguise.to_shared_save_dict(),
		"underworld": underworld.to_shared_save_dict(),
	}


func load_shared_dict(d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not (d is Dictionary):
		return {"ok": false, "error": "crim_shared_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_crim_shared"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_crim_schema_version"}
	var seed_p := CcData.as_int(src.get("world_seed", null))
	var tk_p := CcData.as_int(src.get("current_tick", -1))
	if not (bool(seed_p["ok"]) and bool(tk_p["ok"])) or int(tk_p["value"]) < 0:
		return {"ok": false, "error": "invalid_crim_shared_scalars"}

	var root_seed := int(seed_p["value"])
	var next_tr := TrialSim.new(data, root_seed)
	var r1 := next_tr.from_shared_save_dict(src.get("trials", null), true)
	if not bool(r1["ok"]):
		return {"ok": false, "error": "trials_shared:%s" % String(r1["error"])}
	var next_dg := DisguiseSim.new(root_seed)
	var r2 := next_dg.from_shared_save_dict(src.get("disguise", null), true)
	if not bool(r2["ok"]):
		return {"ok": false, "error": "disguise_shared:%s" % String(r2["error"])}
	var next_uw := UnderworldSim.new(root_seed)
	var r3 := next_uw.from_shared_save_dict(src.get("underworld", null), true)
	if not bool(r3["ok"]):
		return {"ok": false, "error": "underworld_shared:%s" % String(r3["error"])}
	if next_tr.world_seed != root_seed or next_dg.world_seed != root_seed or next_uw.world_seed != root_seed:
		return {"ok": false, "error": "subsystem_seed_mismatch"}

	world_seed = root_seed
	current_tick = int(tk_p["value"])
	craft.world_seed = root_seed
	trials = next_tr
	disguise = next_dg
	underworld = next_uw
	slots_by_id.clear()
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": ""}


## Per-slot section (0..254) of CRIM chunk: slot meta, trials, disguise, underworld.
func to_dict(slot: int) -> Dictionary:
	if not is_slot_active(slot):
		return {}
	return {
		"schema_version": SCHEMA_VERSION,
		"meta": (slots_by_id[slot] as Dictionary).duplicate(true),
		"trials": trials.to_slot_save_dict(slot),
		"disguise": disguise.to_slot_save_dict(slot),
		"underworld": underworld.to_slot_save_dict(slot),
	}


func from_dict(slot: int, d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not CcData.is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot:%d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "crim_slot_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_crim_slot"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_crim_slot_schema_version"}

	var meta_v: Variant = src.get("meta", null)
	if not (meta_v is Dictionary):
		return {"ok": false, "error": "invalid_slot_meta_entry"}
	var smd: Dictionary = meta_v
	var m_sl := CcData.as_int(smd.get("slot", -1))
	var m_pid := CcData.as_int(smd.get("person_id", 0))
	var m_nm := CcData.as_string(smd.get("name", ""))
	var m_cu := CcData.as_string(smd.get("culture", ""))
	if not (bool(m_sl["ok"]) and bool(m_pid["ok"]) and bool(m_nm["ok"]) and bool(m_cu["ok"])):
		return {"ok": false, "error": "invalid_slot_meta_fields"}
	if int(m_sl["value"]) != slot or String(m_nm["value"]).strip_edges() == "":
		return {"ok": false, "error": "invalid_slot_meta_values"}
	if not data.culture_laws.has(String(m_cu["value"])) and not data.cuisines.has(String(m_cu["value"])):
		return {"ok": false, "error": "invalid_slot_meta_culture"}

	# Capture per-slot rollback copies
	var had_slot := slots_by_id.has(slot)
	var prev_meta: Dictionary = (slots_by_id[slot] as Dictionary).duplicate(true) if had_slot else {}
	var prev_tr := trials.to_slot_save_dict(slot) if had_slot else {}
	var prev_dg := disguise.to_slot_save_dict(slot) if had_slot else {}
	var prev_uw := underworld.to_slot_save_dict(slot) if had_slot else {}

	var r1 := trials.from_slot_save_dict(slot, src.get("trials", null))
	if not bool(r1["ok"]):
		return {"ok": false, "error": "trials_slot:%s" % String(r1["error"])}
	var r2 := disguise.from_slot_save_dict(slot, src.get("disguise", null))
	if not bool(r2["ok"]):
		if had_slot:
			trials.from_slot_save_dict(slot, prev_tr)
		else:
			trials.unregister_slot(slot)
		return {"ok": false, "error": "disguise_slot:%s" % String(r2["error"])}
	var r3 := underworld.from_slot_save_dict(slot, src.get("underworld", null))
	if not bool(r3["ok"]):
		if had_slot:
			trials.from_slot_save_dict(slot, prev_tr)
			disguise.from_slot_save_dict(slot, prev_dg)
			underworld.from_slot_save_dict(slot, prev_uw)
			slots_by_id[slot] = prev_meta
		else:
			trials.unregister_slot(slot)
			disguise.unregister_slot(slot)
			underworld.unregister_slot(slot)
		return {"ok": false, "error": "underworld_slot:%s" % String(r3["error"])}

	slots_by_id[slot] = {
		"slot": slot,
		"person_id": int(m_pid["value"]),
		"name": String(m_nm["value"]),
		"culture": String(m_cu["value"]),
	}
	if notice_feed != null:
		notice_feed.register_slot(slot)
	return {"ok": true, "error": ""}


## Builds a canonical SaveGame sectioned CRIM chunk (section 255 = shared, sections 0..254 = per-slot).
func to_crim_chunk(slot_list: Array = []) -> Dictionary:
	var use_slots: Array[int] = []
	if slot_list.is_empty():
		use_slots = active_slots()
	else:
		for sv: Variant in slot_list:
			var si := int(sv)
			if is_slot_active(si) and not use_slots.has(si):
				use_slots.append(si)
		use_slots.sort()
	var sections: Array = []
	for s: int in use_slots:
		sections.append(SaveGame.slot_section(s, to_dict(s), SCHEMA_VERSION))
	sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, save_shared_dict(), SCHEMA_VERSION))
	return SaveGame.make_sectioned_chunk("CRIM", sections)


## Builds a canonical SaveGame sectioned LDGR chunk via `SimpleCraftSim` (sections 0..254 = per-slot).
func to_ldgr_chunk(slot_list: Array = []) -> Dictionary:
	var use_slots: Array = slot_list
	if use_slots.is_empty():
		use_slots = active_slots()
	return craft.to_ldgr_chunk(use_slots)


## Atomically restores crime state from a decoded SaveGame CRIM chunk.
func from_crim_chunk(chunk: Dictionary) -> Dictionary:
	if not (chunk is Dictionary) or String(chunk.get("tag", "")) != "CRIM":
		return {"ok": false, "error": "expected_crim_chunk"}
	var dsecs: Dictionary = chunk.get("decoded_sections", {})
	var shared_k := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_k):
		return {"ok": false, "error": "crim_chunk_missing_shared_255"}

	var staged := CcSession.new(data, world_seed)
	var sr := staged.load_shared_dict(dsecs[shared_k])
	if not bool(sr["ok"]):
		return sr

	var skeys: Array[int] = []
	for sk: Variant in dsecs.keys():
		if String(sk) == shared_k:
			continue
		if not CcData.is_canonical_slot_key(sk):
			return {"ok": false, "error": "invalid_crim_slot_key:%s" % str(sk)}
		skeys.append(String(sk).to_int())
	skeys.sort()

	for s: int in skeys:
		var lr := staged.from_dict(s, dsecs[str(s)])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	current_tick = staged.current_tick
	craft.world_seed = staged.world_seed
	trials = staged.trials
	disguise = staged.disguise
	underworld = staged.underworld
	slots_by_id = staged.slots_by_id
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": "", "state_hash": state_hash()}


## Atomically restores SimpleCraftSim state from a decoded SaveGame LDGR chunk.
func from_ldgr_chunk(chunk: Dictionary) -> Dictionary:
	return craft.from_ldgr_chunk(chunk)


## Atomically restores both CRIM and LDGR chunks together with seed cross-check.
func from_chunks(crim_chunk: Dictionary, ldgr_chunk: Dictionary) -> Dictionary:
	var staged := CcSession.new(data, world_seed)
	var cr := staged.from_crim_chunk(crim_chunk)
	if not bool(cr["ok"]):
		return cr
	var lr := staged.from_ldgr_chunk(ldgr_chunk)
	if not bool(lr["ok"]):
		return lr
	if staged.craft.world_seed != staged.world_seed:
		return {"ok": false, "error": "crim_ldgr_seed_mismatch"}
	world_seed = staged.world_seed
	current_tick = staged.current_tick
	craft = staged.craft
	trials = staged.trials
	disguise = staged.disguise
	underworld = staged.underworld
	slots_by_id = staged.slots_by_id
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": "", "state_hash": state_hash()}


# ---- Standalone Lossless $i64 Full Session Save / Load ----

func to_save_dict() -> Dictionary:
	var crim_slots: Dictionary = {}
	for s: int in active_slots():
		crim_slots[str(s)] = to_dict(s)
	return {
		"schema_version": SCHEMA_VERSION,
		"crim_shared": save_shared_dict(),
		"crim_slots": crim_slots,
		"ldgr": craft.to_save_dict(),
	}


func from_save_dict(d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not (d is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_snapshot"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}
	var cslots_v: Variant = src.get("crim_slots", null)
	if not (cslots_v is Dictionary):
		return {"ok": false, "error": "invalid_crim_slots"}

	var staged := CcSession.new(data, world_seed)
	var sr := staged.load_shared_dict(src.get("crim_shared", null))
	if not bool(sr["ok"]):
		return sr

	var skeys: Array[int] = []
	for sk: Variant in (cslots_v as Dictionary).keys():
		if not CcData.is_canonical_slot_key(sk):
			return {"ok": false, "error": "invalid_crim_slot_key"}
		skeys.append(String(sk).to_int())
	skeys.sort()
	for s: int in skeys:
		var lr := staged.from_dict(s, (cslots_v as Dictionary)[str(s)])
		if not bool(lr["ok"]):
			return lr

	var cr := staged.craft.from_save_dict(src.get("ldgr", null))
	if not bool(cr["ok"]):
		return {"ok": false, "error": "craft_load_failed:%s" % String(cr["error"])}
	if staged.craft.world_seed != staged.world_seed:
		return {"ok": false, "error": "subsystem_seed_mismatch"}

	world_seed = staged.world_seed
	current_tick = staged.current_tick
	craft = staged.craft
	trials = staged.trials
	disguise = staged.disguise
	underworld = staged.underworld
	slots_by_id = staged.slots_by_id
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": "", "state_hash": state_hash()}


func save_snapshot() -> Dictionary:
	var payload := to_save_dict()
	payload["state_hash"] = RealmRng.hash_variant(payload)
	return payload


func save_json() -> String:
	var res := RealmRng.canonical_json_checked(save_snapshot(), false)
	if not bool(res["ok"]):
		return ""
	return String(res["text"])


static func load_snapshot(p_data: CcData, snap: Variant) -> Dictionary:
	if p_data == null or not p_data.loaded:
		return {"ok": false, "error": "data_not_loaded", "session": null}
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict", "session": null}
	var src: Dictionary = snap
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_snapshot", "session": null}

	var hash_p := CcData.as_string(src.get("state_hash", ""))
	if not bool(hash_p["ok"]) or String(hash_p["value"]).length() != 64:
		return {"ok": false, "error": "missing_or_invalid_checksum", "session": null}
	var expected_hash := String(hash_p["value"]).strip_edges().to_lower()

	var verify_payload := src.duplicate(true)
	verify_payload.erase("state_hash")
	var computed_hash := RealmRng.hash_variant(verify_payload)
	if computed_hash == "" or computed_hash != expected_hash:
		return {"ok": false, "error": "checksum_mismatch", "session": null}

	var sess := CcSession.new(p_data, 0)
	var lr := sess.from_save_dict(verify_payload)
	if not bool(lr["ok"]):
		return {"ok": false, "error": String(lr["error"]), "session": null}
	if sess.state_hash() != expected_hash:
		return {"ok": false, "error": "post_hydrate_hash_mismatch", "session": null}
	return {"ok": true, "error": "", "session": sess}


static func load_json(p_data: CcData, raw_json: String) -> Dictionary:
	if raw_json.strip_edges() == "":
		return {"ok": false, "error": "empty_json", "session": null}
	var parsed := RealmRng.parse_json_safe(raw_json)
	if not bool(parsed["ok"]):
		return {"ok": false, "error": "malformed_json:%s" % String(parsed["error"]), "session": null}
	return load_snapshot(p_data, parsed["value"])
