class_name ProgressionWorld
extends RefCounted
## Integrated Multiplayer-Ready Coordinator for All 4 M7 Progression Systems (Step 5):
##   1. WeaponSkills   (res://progression/weapon_skills.gd)
##   2. FactionLedger  (res://progression/faction_ledger.gd)
##   3. CompanionParty (res://progression/companion_party.gd)
##   4. PropertyDeeds  (res://progression/property_deeds.gd)
##
## Features:
##   - GameSession subsystem protocol (`save_chunk_tag() == "PROG"`, mixed scope: sections 0..254 per-slot, section 255 shared)
##   - Lossless $i64 JSON serialization via RealmRng & SaveGame (ZERO legacy *_hex keys, ZERO var_to_bytes)
##   - Dynamic CommandOps.register() for progression ops + built-in join_faction / set_directive dispatch
##   - Attached per-slot NoticeFeed surfacing for rank promotions, council votes, property transfers, perks & recruits
##   - Live Chronicle DLL binding for 64-bit faction, settlement, building, and person EntityIds
## Strictly MULTIPLAYER_READY.md compliant: ZERO player singletons, ZERO raw RNG.

const SCHEMA_VERSION := 1

var world_seed: int = 1
var current_tick: int = 1440 * 10

var weapon_skills: WeaponSkills
var faction_ledger: FactionLedger
var companion_party: CompanionParty
var property_deeds: PropertyDeeds
var notice_feed: NoticeFeed = null

var _slots: Dictionary = {} # int player_slot (0..254) -> {player_slot, person_id, display_name, home_settlement_id, joined_tick}


static func register_ops() -> bool:
	var ok := true
	ok = CommandOps.register(&"record_weapon_use", CommandOps.Route.SIM, ["weapon", "action"]) and ok
	ok = CommandOps.register(&"promote_rank", CommandOps.Route.SIM, ["faction"]) and ok
	ok = CommandOps.register(&"invoke_rank_verb", CommandOps.Route.SIM, ["faction", "verb"]) and ok
	ok = CommandOps.register(&"propose_motion", CommandOps.Route.SIM, ["faction", "motion_kind"]) and ok
	ok = CommandOps.register(&"lobby_councillor", CommandOps.Route.SIM, ["faction", "motion_id", "councillor_id"]) and ok
	ok = CommandOps.register(&"cast_council_vote", CommandOps.Route.SIM, ["faction", "motion_id", "vote"]) and ok
	ok = CommandOps.register(&"recruit_companion", CommandOps.Route.SIM, ["companion_id"]) and ok
	ok = CommandOps.register(&"dismiss_companion", CommandOps.Route.SIM, ["companion_id"]) and ok
	ok = CommandOps.register(&"companion_order", CommandOps.Route.SIM, ["order"]) and ok
	ok = CommandOps.register(&"purchase_property", CommandOps.Route.SIM, ["building_id"]) and ok
	ok = CommandOps.register(&"claim_inheritance", CommandOps.Route.SIM, ["building_id"]) and ok
	ok = CommandOps.register(&"set_hearth_home", CommandOps.Route.SIM, ["building_id"]) and ok
	ok = CommandOps.register(&"stash_deposit", CommandOps.Route.SIM, ["building_id", "item_id", "qty"]) and ok
	return ok


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	register_ops()
	weapon_skills = WeaponSkills.new()
	faction_ledger = FactionLedger.new(seed_val)
	companion_party = CompanionParty.new(seed_val)
	property_deeds = PropertyDeeds.new()


static func _is_valid_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		return is_finite(float(v))
	return false


static func _is_valid_int(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		return is_finite(f) and absf(f - round(f)) < 1e-9 and absf(f) <= float(RealmRng.MAX_JSON_SAFE_INT)
	return false


static func is_valid_slot(v: Variant) -> bool:
	if not _is_valid_int(v):
		return false
	var s := int(v)
	return s >= 0 and s < SaveGame.SHARED_SECTION


static func _add_int_safe(a: int, b: int) -> Dictionary:
	if b > 0 and a > RealmRng.INT64_MAX - b:
		return {"ok": false, "value": 0, "error": "int64 overflow"}
	if b < 0 and a < RealmRng.INT64_MIN - b:
		return {"ok": false, "value": 0, "error": "int64 underflow"}
	return {"ok": true, "value": a + b, "error": ""}


static func _parse_slot_key(k: Variant) -> Dictionary:
	if not (k is String or k is StringName or k is int) or k is bool:
		return {"ok": false, "slot": -1, "error": "slot key must be String or int"}
	var s := str(k)
	if s.is_empty() or s != s.strip_edges() or (s.length() > 1 and s.unicode_at(0) == 48) or s.length() > 3:
		return {"ok": false, "slot": -1, "error": "invalid slot key: %s" % s}
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "slot": -1, "error": "non-digit slot key: %s" % s}
	var val := s.to_int()
	if val < 0 or val >= SaveGame.SHARED_SECTION or str(val) != s:
		return {"ok": false, "slot": -1, "error": "slot key out of range: %s" % s}
	return {"ok": true, "slot": val, "error": ""}


# ---- NoticeFeed & Chronicle Integration ----

func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	weapon_skills.notice_feed = feed
	faction_ledger.notice_feed = feed
	companion_party.notice_feed = feed
	property_deeds.notice_feed = feed
	if feed != null:
		for sid: int in active_slots():
			feed.register_slot(sid)


func bind_chronicle(chronicle: Object, clear_default_properties: bool = false) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null Chronicle object"}
	if chronicle.has_method(&"get_seed"):
		var cseed := int(chronicle.call(&"get_seed"))
		if cseed != 0:
			world_seed = cseed
			faction_ledger.world_seed = cseed
			companion_party.world_seed = cseed
	if chronicle.has_method(&"get_tick"):
		var ctick := int(chronicle.call(&"get_tick"))
		if ctick >= 0:
			current_tick = ctick
	var fl_r := faction_ledger.bind_chronicle(chronicle)
	var cp_r := companion_party.bind_chronicle(chronicle)
	var pd_r := property_deeds.bind_chronicle(chronicle, clear_default_properties)
	return {
		"ok": bool(fl_r["ok"]) and bool(cp_r["ok"]) and bool(pd_r["ok"]),
		"factions": fl_r,
		"companions": cp_r,
		"properties": pd_r,
	}


# ---- GameSession Subsystem Protocol (SaveGame PROG Chunk, scope = "mixed") ----

func save_chunk_tag() -> String:
	return "PROG"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(player_slot: int, person_id: int = 0, tick: int = 0) -> void:
	if not is_valid_slot(player_slot):
		return
	if not has_slot(player_slot):
		var home_sid := 1001
		if not faction_ledger.settlements.has(home_sid) and not faction_ledger.settlements.is_empty():
			var sks: Array = faction_ledger.settlements.keys()
			sks.sort()
			home_sid = int(sks[0])
		var res := join_player(player_slot, "Player Slot %d" % player_slot, 1000, home_sid, person_id)
		if bool(res["ok"]) and tick >= 0:
			(_slots[player_slot] as Dictionary)["joined_tick"] = tick
	elif person_id != 0:
		(_slots[player_slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(player_slot: int) -> void:
	if has_slot(player_slot):
		leave_player(player_slot)


func join_player(player_slot: int, display_name: String, starting_coin_cp: int = 1000, home_settlement_id: int = 1001, person_id: int = 0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already joined"}
	if display_name.strip_edges().is_empty():
		return {"ok": false, "error": "display_name required"}
	if not _is_valid_int(starting_coin_cp) or starting_coin_cp < 0:
		return {"ok": false, "error": "starting_coin_cp must be non-negative int"}
	if not _is_valid_int(home_settlement_id) or not faction_ledger.settlements.has(home_settlement_id):
		return {"ok": false, "error": "unknown home_settlement_id"}
	if not _is_valid_int(person_id):
		return {"ok": false, "error": "invalid person_id"}

	var r1 := weapon_skills.register_slot(player_slot)
	var r2 := faction_ledger.register_slot(player_slot)
	var r3 := companion_party.register_slot(player_slot)
	var r4 := property_deeds.register_slot(player_slot, starting_coin_cp)
	if not (bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"])):
		if weapon_skills.has_slot(player_slot): weapon_skills.unregister_slot(player_slot)
		if faction_ledger.has_slot(player_slot): faction_ledger.unregister_slot(player_slot)
		if companion_party.has_slot(player_slot): companion_party.unregister_slot(player_slot)
		if property_deeds.has_slot(player_slot): property_deeds.unregister_slot(player_slot)
		return {"ok": false, "error": "slot registration rollback"}

	_slots[player_slot] = {
		"player_slot": player_slot,
		"person_id": person_id,
		"display_name": display_name,
		"home_settlement_id": home_settlement_id,
		"joined_tick": current_tick,
	}
	if notice_feed != null:
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "display_name": display_name}


func leave_player(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	weapon_skills.unregister_slot(player_slot)
	faction_ledger.unregister_slot(player_slot)
	companion_party.unregister_slot(player_slot)
	property_deeds.unregister_slot(player_slot)
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func advance_ticks(delta_ticks: int) -> Dictionary:
	if not _is_valid_int(delta_ticks) or delta_ticks < 0:
		return {"ok": false, "error": "delta_ticks must be non-negative int"}
	var nxt := _add_int_safe(current_tick, delta_ticks)
	if not bool(nxt["ok"]):
		return {"ok": false, "error": "current_tick overflow"}
	current_tick = int(nxt["value"])
	return {"ok": true, "current_tick": current_tick}


func dispatch_deed(player_slot: int, faction_id: String, deed_kind: String, settlement_id: int = 1001, magnitude: float = 1.0, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	if not faction_ledger.factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	if not _is_valid_finite_number(magnitude) or magnitude <= 0.0 or magnitude > 5.0:
		return {"ok": false, "error": "magnitude must be finite in (0, 5]"}
	if settlement_id < 0 or (settlement_id > 0 and not faction_ledger.settlements.has(settlement_id)):
		return {"ok": false, "error": "invalid or unknown settlement_id: %d" % settlement_id}
	if faction_ledger.resolve_canonical_deed(deed_kind).is_empty() or companion_party.resolve_canonical_deed(deed_kind).is_empty():
		return {"ok": false, "error": "unknown deed_kind: %s" % deed_kind}

	var fac_res := faction_ledger.record_deed(player_slot, faction_id, deed_kind, settlement_id, magnitude, opts)
	if not bool(fac_res["ok"]):
		return fac_res
	var comp_res := companion_party.apply_deed(player_slot, deed_kind, magnitude, opts)
	if not bool(comp_res["ok"]):
		return comp_res
	return {
		"ok": true,
		"player_slot": player_slot,
		"deed_kind": deed_kind,
		"faction": fac_res,
		"companions": comp_res,
	}


func buy_property(player_slot: int, building_id: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	var prop := property_deeds.get_property(building_id)
	if prop.is_empty():
		return {"ok": false, "error": "unknown building_id: %d" % building_id}
	var setl_id := int(prop["settlement_id"])
	var srep := faction_ledger.get_settlement_rep(player_slot, setl_id)
	var standing := int(srep.get("standing", 0))
	return property_deeds.purchase_property(player_slot, building_id, standing, current_tick)


## Dispatches a validated CommandBus GameCommand onto the progression subsystems.
func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null or not has_slot(cmd.slot):
		return {"ok": false, "error": "invalid command or unregistered slot"}
	var slot := cmd.slot
	var a := cmd.args
	match cmd.op:
		&"record_weapon_use":
			var opts: Dictionary = a.get("opts", {}) if (a.get("opts") is Dictionary) else {}
			opts = opts.duplicate(true)
			opts["tick"] = current_tick
			return weapon_skills.record_combat_use(slot, String(a["weapon"]), String(a["action"]), opts)
		&"join_faction":
			var fid := String(a["faction"])
			if not faction_ledger.factions.has(fid):
				return {"ok": false, "error": "unknown faction: %s" % fid}
			return faction_ledger.promote_rank(slot, fid, false, current_tick)
		&"promote_rank":
			return faction_ledger.promote_rank(slot, String(a["faction"]), bool(a.get("step_all", false)), current_tick)
		&"invoke_rank_verb":
			var vargs: Dictionary = a.get("args", {}) if (a.get("args") is Dictionary) else {}
			return faction_ledger.invoke_rank_verb(slot, String(a["faction"]), String(a["verb"]), vargs)
		&"propose_motion":
			return faction_ledger.propose_motion(slot, String(a["faction"]), String(a["motion_kind"]), String(a.get("title", "")))
		&"lobby_councillor":
			return faction_ledger.lobby_councillor(slot, String(a["faction"]), String(a["motion_id"]), int(a["councillor_id"]), String(a.get("method", "persuade")))
		&"cast_council_vote":
			return faction_ledger.cast_player_vote(slot, String(a["faction"]), String(a["motion_id"]), String(a["vote"]))
		&"recruit_companion":
			return companion_party.recruit_companion(slot, String(a["companion_id"]), current_tick)
		&"dismiss_companion":
			return companion_party.dismiss_companion(slot, String(a["companion_id"]), String(a.get("reason", "dismissed_by_player")))
		&"companion_order":
			return companion_party.issue_order(slot, String(a["order"]), String(a.get("companion_id", "")))
		&"set_directive":
			var order := String(a["directive"])
			if CompanionParty.VALID_ORDERS.has(order):
				return companion_party.issue_order(slot, order, String(a.get("companion_id", "")))
			return {"ok": false, "error": "unsupported directive: %s" % order}
		&"purchase_property":
			return buy_property(slot, int(a["building_id"]))
		&"claim_inheritance":
			return property_deeds.claim_inheritance(
				slot, int(a["building_id"]),
				float(a.get("tax_rate", 0.10)),
				bool(a.get("bind_hearth", true)),
				current_tick
			)
		&"set_hearth_home":
			return property_deeds.set_hearth_home(slot, int(a["building_id"]))
		&"stash_deposit":
			return property_deeds.stash_deposit(slot, int(a["building_id"]), String(a["item_id"]), int(a["qty"]))
		_:
			return {"ok": false, "error": "unhandled progression op: %s" % String(cmd.op)}


# ---- Deterministic Hashing via Canonical RealmRng ----

func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	return RealmRng.hash_variant(to_dict(player_slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


# ---- SaveGame PROG Chunk & Lossless $i64 Serialization ----

## Section 255 of PROG chunk (shared council votes, factions, settlements, world property catalog, knobs).
func save_shared_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"weapon_skills": weapon_skills.to_shared_save_dict(),
		"faction_ledger": faction_ledger.to_shared_save_dict(),
		"companion_party": companion_party.to_shared_save_dict(),
		"property_deeds": property_deeds.to_shared_save_dict(),
	}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "PROG shared section must be a Dictionary"}
	var snap: Dictionary = d
	if not _is_valid_int(snap.get("schema_version")) or int(snap["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported PROG shared schema_version"}
	if not _is_valid_int(snap.get("world_seed")):
		return {"ok": false, "error": "invalid world_seed in PROG shared"}
	if not _is_valid_int(snap.get("current_tick")) or int(snap["current_tick"]) < 0:
		return {"ok": false, "error": "invalid current_tick in PROG shared"}

	var seed_val := int(snap["world_seed"])
	var next_ws := WeaponSkills.new()
	var r1 := next_ws.from_shared_save_dict(snap.get("weapon_skills"), true)
	if not bool(r1["ok"]):
		return {"ok": false, "error": "weapon_skills: %s" % r1["error"]}

	var next_fl := FactionLedger.new(seed_val)
	var r2 := next_fl.from_shared_save_dict(snap.get("faction_ledger"), true)
	if not bool(r2["ok"]):
		return {"ok": false, "error": "faction_ledger: %s" % r2["error"]}

	var next_cp := CompanionParty.new(seed_val)
	var r3 := next_cp.from_shared_save_dict(snap.get("companion_party"), true)
	if not bool(r3["ok"]):
		return {"ok": false, "error": "companion_party: %s" % r3["error"]}

	var next_pd := PropertyDeeds.new()
	var r4 := next_pd.from_shared_save_dict(snap.get("property_deeds"), true)
	if not bool(r4["ok"]):
		return {"ok": false, "error": "property_deeds: %s" % r4["error"]}

	if next_fl.world_seed != seed_val or next_cp.world_seed != seed_val:
		return {"ok": false, "error": "cross-module world_seed mismatch in PROG shared"}

	world_seed = seed_val
	current_tick = int(snap["current_tick"])
	weapon_skills = next_ws
	faction_ledger = next_fl
	companion_party = next_cp
	property_deeds = next_pd
	_slots.clear()
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": ""}


## Per-slot section (0..254) of PROG chunk: slot meta, weapon skills, faction/settlement rep, companions, deeds.
func to_dict(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	return {
		"schema_version": SCHEMA_VERSION,
		"meta": (_slots[player_slot] as Dictionary).duplicate(true),
		"weapon_skills": weapon_skills.to_slot_save_dict(player_slot),
		"faction_ledger": faction_ledger.to_slot_save_dict(player_slot),
		"companion_party": companion_party.to_slot_save_dict(player_slot),
		"property_deeds": property_deeds.to_slot_save_dict(player_slot),
	}


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "PROG slot section must be a Dictionary"}
	var snap: Dictionary = d
	if not _is_valid_int(snap.get("schema_version")) or int(snap["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported PROG slot schema_version"}
	if not (snap.get("meta") is Dictionary):
		return {"ok": false, "error": "PROG slot section missing meta"}
	var meta: Dictionary = snap["meta"]
	if meta.has("player_slot") and (not _is_valid_int(meta["player_slot"]) or int(meta["player_slot"]) != player_slot):
		return {"ok": false, "error": "mismatched player_slot in PROG slot meta"}
	if not (meta.get("display_name") is String) or String(meta["display_name"]).strip_edges().is_empty():
		return {"ok": false, "error": "empty or invalid display_name in PROG slot meta"}
	if not _is_valid_int(meta.get("home_settlement_id")):
		return {"ok": false, "error": "invalid home_settlement_id in PROG slot meta"}
	var home_sid := int(meta["home_settlement_id"])
	if not faction_ledger.settlements.has(home_sid):
		return {"ok": false, "error": "unknown home_settlement_id %d in PROG slot meta" % home_sid}
	if not _is_valid_int(meta.get("joined_tick", 0)) or int(meta.get("joined_tick", 0)) < 0:
		return {"ok": false, "error": "invalid joined_tick in PROG slot meta"}
	if not _is_valid_int(meta.get("person_id", 0)):
		return {"ok": false, "error": "invalid person_id in PROG slot meta"}

	# Stage per-slot rollback copies before mutating any subsystem
	var prev_meta: Variant = (_slots[player_slot] as Dictionary).duplicate(true) if _slots.has(player_slot) else null
	var prev_ws := weapon_skills.to_slot_save_dict(player_slot) if weapon_skills.has_slot(player_slot) else {}
	var prev_fl := faction_ledger.to_slot_save_dict(player_slot) if faction_ledger.has_slot(player_slot) else {}
	var prev_cp := companion_party.to_slot_save_dict(player_slot) if companion_party.has_slot(player_slot) else {}
	var prev_pd := property_deeds.to_slot_save_dict(player_slot) if property_deeds.has_slot(player_slot) else {}

	var r1 := weapon_skills.from_slot_save_dict(player_slot, snap.get("weapon_skills"))
	if not bool(r1["ok"]):
		return {"ok": false, "error": "weapon_skills: %s" % r1["error"]}
	var r2 := faction_ledger.from_slot_save_dict(player_slot, snap.get("faction_ledger"))
	if not bool(r2["ok"]):
		if prev_ws.is_empty(): weapon_skills.unregister_slot(player_slot)
		else: weapon_skills.from_slot_save_dict(player_slot, prev_ws)
		return {"ok": false, "error": "faction_ledger: %s" % r2["error"]}
	var r3 := companion_party.from_slot_save_dict(player_slot, snap.get("companion_party"))
	if not bool(r3["ok"]):
		if prev_ws.is_empty(): weapon_skills.unregister_slot(player_slot)
		else: weapon_skills.from_slot_save_dict(player_slot, prev_ws)
		if prev_fl.is_empty(): faction_ledger.unregister_slot(player_slot)
		else: faction_ledger.from_slot_save_dict(player_slot, prev_fl)
		return {"ok": false, "error": "companion_party: %s" % r3["error"]}
	var r4 := property_deeds.from_slot_save_dict(player_slot, snap.get("property_deeds"))
	if not bool(r4["ok"]):
		if prev_ws.is_empty(): weapon_skills.unregister_slot(player_slot)
		else: weapon_skills.from_slot_save_dict(player_slot, prev_ws)
		if prev_fl.is_empty(): faction_ledger.unregister_slot(player_slot)
		else: faction_ledger.from_slot_save_dict(player_slot, prev_fl)
		if prev_cp.is_empty(): companion_party.unregister_slot(player_slot)
		else: companion_party.from_slot_save_dict(player_slot, prev_cp)
		if not prev_pd.is_empty():
			property_deeds.from_slot_save_dict(player_slot, prev_pd)
		if prev_meta != null:
			_slots[player_slot] = prev_meta
		return {"ok": false, "error": "property_deeds: %s" % r4["error"]}

	_slots[player_slot] = {
		"player_slot": player_slot,
		"person_id": int(meta.get("person_id", 0)),
		"display_name": String(meta["display_name"]).strip_edges(),
		"home_settlement_id": home_sid,
		"joined_tick": int(meta.get("joined_tick", 0)),
	}
	return {"ok": true, "error": ""}


## Builds a canonical SaveGame sectioned PROG chunk (section 255 = shared, sections 0..254 = per-slot).
func to_prog_chunk(slot_list: Array = []) -> Dictionary:
	var use_slots: Array[int] = []
	if slot_list.is_empty():
		use_slots = active_slots()
	else:
		for sv: Variant in slot_list:
			var si := int(sv)
			if has_slot(si) and not use_slots.has(si):
				use_slots.append(si)
		use_slots.sort()

	var sections: Array = []
	for s: int in use_slots:
		sections.append(SaveGame.slot_section(s, to_dict(s), SCHEMA_VERSION))
	sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, save_shared_dict(), SCHEMA_VERSION))
	return SaveGame.make_sectioned_chunk("PROG", sections)


## Atomically restores ProgressionWorld from a decoded SaveGame PROG chunk.
func from_prog_chunk(chunk: Dictionary) -> Dictionary:
	if not (chunk is Dictionary) or String(chunk.get("tag", "")) != "PROG":
		return {"ok": false, "error": "expected PROG chunk"}
	var dsecs: Dictionary = chunk.get("decoded_sections", {})
	var shared_k := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_k):
		return {"ok": false, "error": "PROG chunk missing shared section 255"}

	var staged := ProgressionWorld.new(world_seed)
	var sr := staged.load_shared_dict(dsecs[shared_k])
	if not bool(sr["ok"]):
		return sr

	var skeys: Array[int] = []
	for sk: Variant in dsecs.keys():
		if String(sk) == shared_k:
			continue
		var pk := _parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid PROG section key: %s" % str(sk)}
		skeys.append(int(pk["slot"]))
	skeys.sort()

	for s: int in skeys:
		var lr := staged.from_dict(s, dsecs[str(s)])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	current_tick = staged.current_tick
	weapon_skills = staged.weapon_skills
	faction_ledger = staged.faction_ledger
	companion_party = staged.companion_party
	property_deeds = staged.property_deeds
	_slots = staged._slots
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": "", "state_hash": state_hash()}


## Full world lossless $i64 save dictionary (used for standalone persistence & state_hash).
func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		slots_out[str(sid)] = to_dict(sid)
	return {
		"schema_version": SCHEMA_VERSION,
		"shared": save_shared_dict(),
		"slots": slots_out,
	}


func from_save_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not _is_valid_int(d.get("schema_version")) or int(d["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported ProgressionWorld schema_version"}
	if not (d.get("shared") is Dictionary) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "ProgressionWorld snapshot missing shared/slots"}

	var staged := ProgressionWorld.new(world_seed)
	var sr := staged.load_shared_dict(d["shared"])
	if not bool(sr["ok"]):
		return sr

	var raw_s: Dictionary = d["slots"]
	var slot_ids: Array[int] = []
	var seen: Dictionary = {}
	for sk: Variant in raw_s.keys():
		var pk := _parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var sid := int(pk["slot"])
		if seen.has(sid):
			return {"ok": false, "error": "duplicate slot_id %d" % sid}
		seen[sid] = true
		slot_ids.append(sid)
	slot_ids.sort()

	for sid: int in slot_ids:
		var lr := staged.from_dict(sid, raw_s[str(sid)])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	current_tick = staged.current_tick
	weapon_skills = staged.weapon_skills
	faction_ledger = staged.faction_ledger
	companion_party = staged.companion_party
	property_deeds = staged.property_deeds
	_slots = staged._slots
	attach_notice_feed(notice_feed)
	return {"ok": true, "error": "", "state_hash": state_hash()}


## Lossless canonical RFC-8259 $i64 JSON serialization via RealmRng (ZERO precision loss for int64!).
func save_json() -> String:
	var res := RealmRng.canonical_json_checked(to_save_dict(), false)
	if not bool(res["ok"]):
		return ""
	return String(res["text"])


func load_json(raw_json: String) -> Dictionary:
	if raw_json.strip_edges().is_empty():
		return {"ok": false, "error": "empty JSON string"}
	var parsed := RealmRng.parse_json_safe(raw_json)
	if not bool(parsed["ok"]):
		return {"ok": false, "error": String(parsed["error"])}
	return from_save_dict(parsed["value"])
