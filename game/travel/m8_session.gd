class_name M8Session
extends RefCounted
## M8 Scale & Travel — Unified Authoritative Session Integrator (`game/travel/`).
##
## Wires all 5 M8 subsystems cleanly onto RealmGDX Step 0 core:
##   - `WorldSilhouettes` -> DERIVED ONLY (regenerated from live Chronicle + seed; NEVER saved!)
##   - `TravelSim`        -> `TRVL` mixed-scope SaveGame chunk (section 255 + per-slot 0..N-1)
##   - `M8EconomySiege`   -> `ECON` mixed-scope SaveGame chunk (section 255 + per-slot 0..N-1)
##   - `WarbandBattle`    -> `WARB` world SaveGame chunk
##   - `RegionSchedules`  -> `RSCH` world SaveGame chunk (stores ONLY `last_tick` + `actor_override`!)
##   - `CommandOps`: uses built-in `&"travel_to"` & `&"request_compression"` + registers M8 ops dynamically.
##   - `NoticeFeed`: emits arrival digest trigger, siege onset/breach, famine/price shifts, battle outcomes.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO var_to_bytes/store_var.

const FORMAT_ID := "realm-m8-scale-travel"
const SCHEMA_VERSION := 1

var world_seed: int = 1
var world: WorldSilhouettes
var schedules: RegionSchedules
var travel: TravelSim
var battle: WarbandBattle
var civic: M8EconomySiege

var chronicle: Object = null
var notice_feed: NoticeFeed = null
var game_session: GameSession = null


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	world = WorldSilhouettes.new(seed_val)
	schedules = RegionSchedules.new(seed_val)
	travel = TravelSim.new(world, seed_val)
	battle = WarbandBattle.new(seed_val)
	civic = M8EconomySiege.new(world, seed_val)
	civic.travel_ref = travel
	register_command_ops()


static func register_command_ops() -> void:
	# Built-in SIM ops `&"travel_to"` and `&"request_compression"` already live in CommandOps.BUILTIN.
	CommandOps.register(&"mount_acquire", CommandOps.Route.SIM, ["breed"])
	CommandOps.register(&"mount_up", CommandOps.Route.SIM, ["mount_id"])
	CommandOps.register(&"dismount", CommandOps.Route.SIM, [])
	CommandOps.register(&"mount_gait", CommandOps.Route.SIM, ["gait"])
	CommandOps.register(&"board_ferry", CommandOps.Route.SIM, ["ferry_id"])
	CommandOps.register(&"warband_order", CommandOps.Route.SIM, ["battle_id", "order"])
	CommandOps.register(&"warband_resolve", CommandOps.Route.SIM, ["battle_id", "order"])
	CommandOps.register(&"bank_deposit", CommandOps.Route.SIM, ["branch_id", "amount"])
	CommandOps.register(&"bank_withdraw", CommandOps.Route.SIM, ["branch_id", "amount"])
	CommandOps.register(&"bank_issue_loc", CommandOps.Route.SIM, ["branch_id", "face_value"])
	CommandOps.register(&"bank_redeem_loc", CommandOps.Route.SIM, ["branch_id", "loc_id"])
	CommandOps.register(&"bank_loan", CommandOps.Route.SIM, ["branch_id", "principal", "term_days"])
	CommandOps.register(&"bank_repay", CommandOps.Route.SIM, ["loan_id", "amount"])
	CommandOps.register(&"siege_start", CommandOps.Route.SIM, ["settlement_id", "engine"])
	CommandOps.register(&"siege_bombard", CommandOps.Route.SIM, ["settlement_id", "section_id", "engine"])
	CommandOps.register(&"siege_lift", CommandOps.Route.SIM, ["settlement_id"])
	CommandOps.register(&"wall_repair", CommandOps.Route.SIM, ["settlement_id", "section_id", "coin_budget"])
	CommandOps.register(&"embargo_set", CommandOps.Route.SIM, ["settlement_id", "active"])


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if travel != null:
		travel.attach_notice_feed(feed)
	if battle != null:
		battle.attach_notice_feed(feed)
	if civic != null:
		civic.attach_notice_feed(feed, travel)


## Seed the entire 4 x 4 km M8 session directly from a live Chronicle instance.
## Atomic: validates Chronicle BEFORE replacing existing session state.
func seed_from_chronicle(ch: Object, actors_per_settlement: int = 32) -> Dictionary:
	var probe_w := WorldSilhouettes.new(world_seed)
	var w_res := probe_w.seed_from_chronicle(ch)
	if not bool(w_res["ok"]):
		return w_res
	var probe_sched := RegionSchedules.new(probe_w.world_seed)
	var sc_res := probe_sched.seed_for_world(probe_w, actors_per_settlement)
	if not bool(sc_res["ok"]):
		return sc_res

	chronicle = ch
	world_seed = probe_w.world_seed
	world = probe_w
	schedules = probe_sched
	travel = TravelSim.new(world, world_seed)
	if ch.has_method("get_tick"):
		travel.sim_tick = maxi(1440, int(ch.call("get_tick")))
	battle = WarbandBattle.new(world_seed)
	civic = M8EconomySiege.new(world, world_seed)
	civic.sim_day = maxi(1, int(floor(float(travel.sim_tick) / 1440.0)))
	civic.travel_ref = travel
	if notice_feed != null:
		attach_notice_feed(notice_feed)

	return {
		"ok": true,
		"world_size_m": world.world_size_m,
		"settlement_count": world.settlements.size(),
		"distinct_biomes": world.distinct_biome_ids().size(),
		"regional_actors": schedules.actor_count(),
		"ferry_count": travel.ferries.size(),
		"live_chronicle_hash": world.live_chronicle_hash,
	}


## Regenerates derived `WorldSilhouettes` from live Chronicle after loading `TRVL`/`ECON`/`WARB`/`RSCH`,
## re-seeds closed-form `RegionSchedules` and applies restored `RSCH` overrides + `ECON` wall breaches.
func regenerate_from_chronicle(ch: Object, actors_per_settlement: int = 32) -> Dictionary:
	var probe_w := WorldSilhouettes.new(world_seed)
	var w_res := probe_w.seed_from_chronicle(ch)
	if not bool(w_res["ok"]):
		return w_res
	chronicle = ch
	world_seed = probe_w.world_seed
	world = probe_w
	travel.world = world
	civic.world = world
	civic.travel_ref = travel
	civic.apply_fortifications_to_world()

	var saved_rsch := schedules.to_save_dict()
	var had_pending := schedules.has_pending_rsch()
	var sc_res := schedules.seed_for_world(world, actors_per_settlement)
	if not bool(sc_res["ok"]):
		return sc_res
	if not had_pending:
		var app := schedules.from_save_dict(saved_rsch)
		if not bool(app["ok"]):
			return app
	return {
		"ok": true,
		"world_size_m": world.world_size_m,
		"settlement_count": world.settlements.size(),
		"distinct_biomes": world.distinct_biome_ids().size(),
		"regional_actors": schedules.actor_count(),
	}


func join_slot(player_slot: int, display_name: String, settlement_id: int, coin: int = 200) -> Dictionary:
	var res := travel.join_slot(player_slot, display_name, settlement_id, coin)
	if bool(res["ok"]) and notice_feed != null and NoticeFeed.is_valid_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return res


func leave_slot(player_slot: int) -> Dictionary:
	return travel.leave_slot(player_slot)


func step_regional_schedules(at_tick: int = -1, storm_settlements: Dictionary = {}) -> Dictionary:
	var t := travel.sim_tick if at_tick < 0 else at_tick
	var day := maxi(1, int(floor(float(t) / 1440.0)))
	var flags := schedules.build_settlement_flags(
		civic.get_besieged_settlement_map(),
		civic.get_active_market_day_map(day),
		storm_settlements,
		civic.get_breached_settlement_map()
	)
	return schedules.step_tick(t, flags)


# ==============================================================================
# COMMANDOPS DISPATCHER (`travel_to`, `request_compression`, + dynamic M8 ops)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null GameCommand"}
	var arg_err := CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return {"ok": false, "error": arg_err}
	var sl := cmd.slot
	var a := cmd.args
	match cmd.op:
		&"travel_to":
			var dest_id := int(a["place"])
			var escort := int(a.get("escort_strength", 0))
			var force_enc := String(a.get("force_encounter_kind", ""))
			var tres := travel.fast_travel(sl, dest_id, chronicle, civic, escort, force_enc)
			if bool(tres.get("ok", false)) and chronicle != null:
				world.refresh_from_chronicle(chronicle)
				civic.apply_fortifications_to_world()
			return tres
		&"request_compression":
			var factor := float(a["factor"])
			if not is_finite(factor) or factor <= 0.0:
				return {"ok": false, "error": "compression factor must be finite > 0"}
			var add_ticks := int(a.get("ticks", 0))
			if add_ticks <= 0:
				var days := maxi(1, int(a.get("days", 1)))
				add_ticks = days * 1440
			var pre_t := travel.sim_tick
			if chronicle != null and chronicle.has_method("get_tick") and chronicle.has_method("run_to_tick"):
				pre_t = int(chronicle.call("get_tick"))
				chronicle.call("run_to_tick", pre_t + add_ticks)
				travel.sim_tick = int(chronicle.call("get_tick"))
				world.refresh_from_chronicle(chronicle)
				civic.apply_fortifications_to_world()
			else:
				travel.sim_tick += add_ticks
			var adv_days := int(floor(float(travel.sim_tick - pre_t) / 1440.0))
			if adv_days > 0:
				civic.advance_bank_days(mini(365, adv_days))
			var sc := step_regional_schedules(travel.sim_tick)
			return {
				"ok": true,
				"factor": factor,
				"pre_tick": pre_t,
				"post_tick": travel.sim_tick,
				"elapsed_ticks": travel.sim_tick - pre_t,
				"schedule_hash": String(sc.get("schedule_hash", "")),
			}
		&"mount_acquire":
			return travel.acquire_mount(sl, String(a["breed"]), String(a.get("name", "")), bool(a.get("charge_coin", true)))
		&"mount_up":
			return travel.mount_up(sl, int(a["mount_id"]))
		&"dismount":
			return travel.dismount(sl)
		&"mount_gait":
			return travel.set_gait(sl, String(a["gait"]))
		&"board_ferry":
			return travel.board_ferry(sl, int(a["ferry_id"]), int(a.get("at_tick", -1)), civic.get_besieged_settlement_map())
		&"warband_order":
			return battle.issue_order(sl, int(a["battle_id"]), String(a["order"]))
		&"warband_resolve":
			return battle.resolve_with_order(sl, int(a["battle_id"]), String(a["order"]), int(a.get("max_rounds", 8)), travel.sim_tick)
		&"bank_deposit":
			return civic.bank_deposit(sl, int(a["branch_id"]), int(a["amount"]), travel)
		&"bank_withdraw":
			return civic.bank_withdraw(sl, int(a["branch_id"]), int(a["amount"]), travel)
		&"bank_issue_loc":
			return civic.bank_issue_letter_of_credit(sl, int(a["branch_id"]), int(a["face_value"]), travel, bool(a.get("from_deposit", true)))
		&"bank_redeem_loc":
			return civic.bank_redeem_letter_of_credit(sl, int(a["branch_id"]), int(a["loc_id"]), travel)
		&"bank_loan":
			return civic.bank_take_loan(sl, int(a["branch_id"]), int(a["principal"]), int(a["term_days"]), int(a.get("collateral_value", 0)), travel)
		&"bank_repay":
			return civic.bank_repay_loan(sl, int(a["loan_id"]), int(a["amount"]), travel)
		&"siege_start":
			return civic.start_siege(int(a["settlement_id"]), int(a.get("attacker_faction", 999)), String(a["engine"]))
		&"siege_bombard":
			return civic.bombard_wall(int(a["settlement_id"]), String(a["section_id"]), String(a["engine"]), int(a.get("volleys", 1)))
		&"siege_lift":
			return civic.lift_siege(int(a["settlement_id"]))
		&"wall_repair":
			return civic.repair_wall(sl, int(a["settlement_id"]), String(a["section_id"]), int(a["coin_budget"]), travel)
		&"embargo_set":
			return civic.set_embargo(int(a["settlement_id"]), bool(a["active"]), String(a.get("reason", "trade_embargo")))
		_:
			return {"ok": false, "error": "unsupported M8 op: %s" % String(cmd.op)}


# ==============================================================================
# GAMESESSION / SAVEGAME FORMAT-3 ENVELOPE ADAPTERS (`TRVL`, `ECON`, `WARB`, `RSCH`)
# ==============================================================================

class TrvlSubsystem extends RefCounted:
	var session: M8Session
	func _init(p_session: M8Session) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "TRVL"
	func on_join_slot(slot: int, person_id: int, tick: int) -> void:
		session.travel.on_join_slot(slot, person_id, tick)
	func on_leave_slot(slot: int) -> void:
		session.travel.on_leave_slot(slot)
	func save_shared_dict() -> Dictionary:
		return session.travel.save_shared_dict()
	func load_shared_dict(d: Dictionary) -> Dictionary:
		return session.travel.load_shared_dict(d)
	func to_dict(slot: int) -> Dictionary:
		return session.travel.to_slot_save_dict(slot)
	func from_dict(slot: int, d: Dictionary) -> Dictionary:
		return session.travel.from_slot_save_dict(slot, d)


class EconSubsystem extends RefCounted:
	var session: M8Session
	func _init(p_session: M8Session) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "ECON"
	func save_shared_dict() -> Dictionary:
		return session.civic.save_shared_dict()
	func load_shared_dict(d: Dictionary) -> Dictionary:
		return session.civic.load_shared_dict(d)
	func to_dict(slot: int) -> Dictionary:
		return session.civic.to_slot_save_dict(slot)
	func from_dict(slot: int, d: Dictionary) -> Dictionary:
		return session.civic.from_slot_save_dict(slot, d)


class WarbSubsystem extends RefCounted:
	var session: M8Session
	func _init(p_session: M8Session) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "WARB"
	func to_dict() -> Dictionary:
		return session.battle.to_save_dict()
	func from_dict(d: Dictionary) -> Dictionary:
		return session.battle.from_save_dict(d)


class RschSubsystem extends RefCounted:
	var session: M8Session
	func _init(p_session: M8Session) -> void:
		session = p_session
	func save_chunk_tag() -> String:
		return "RSCH"
	func to_dict() -> Dictionary:
		return session.schedules.to_save_dict()
	func from_dict(d: Dictionary) -> Dictionary:
		return session.schedules.from_save_dict(d)


## Wires TRVL, ECON, WARB, RSCH (never WorldSilhouettes!) and NoticeFeed onto a GameSession.
func register_on_game_session(gs: GameSession) -> void:
	if gs == null:
		return
	game_session = gs
	if gs.chronicle != null:
		chronicle = gs.chronicle
	if gs.notice_feed != null:
		attach_notice_feed(gs.notice_feed)
	gs.register_subsystem("m8_travel", TrvlSubsystem.new(self))
	gs.register_subsystem("m8_econ", EconSubsystem.new(self))
	gs.register_subsystem("m8_warb", WarbSubsystem.new(self))
	gs.register_subsystem("m8_rsch", RschSubsystem.new(self))


## Call after `gs.load_from_file(path)` to rebind NoticeFeed & regenerate derived WorldSilhouettes + RSCH phases.
func sync_after_load(gs: GameSession = null, actors_per_settlement: int = 32) -> Dictionary:
	var target_gs := gs if gs != null else game_session
	if target_gs == null:
		return {"ok": false, "error": "no GameSession bound"}
	game_session = target_gs
	if target_gs.notice_feed != null:
		attach_notice_feed(target_gs.notice_feed)
	if target_gs.is_chronicle_ready():
		return regenerate_from_chronicle(target_gs.chronicle, actors_per_settlement)
	return {"ok": true, "world_regenerated": false}


## Builds all 4 M8 SaveGame chunks (`TRVL`, `ECON`, `WARB`, `RSCH`) — excludes derived `WorldSilhouettes`.
func build_save_chunks() -> Array:
	return [
		SaveGame.make_sectioned_chunk("TRVL", travel.to_trvl_sections()),
		SaveGame.make_sectioned_chunk("ECON", civic.to_econ_sections()),
		SaveGame.make_json_chunk("WARB", battle.to_save_dict()),
		SaveGame.make_json_chunk("RSCH", schedules.to_save_dict()),
	]


## Writes a real Format-3 `.rlmsav` file via GameSession (with live Chronicle) or standalone SaveGame.
func save_to_rlmsav(path: String, gs: GameSession = null, opts: Dictionary = {}) -> Dictionary:
	var target_gs := gs if gs != null else game_session
	if target_gs != null:
		register_on_game_session(target_gs)
		return target_gs.save_to_file(path, opts)

	var slot_ids: Array[int] = []
	for sl: int in WorldSilhouettes.sorted_int_keys(travel.slots):
		if sl >= 0 and sl < SaveGame.SHARED_SECTION:
			slot_ids.append(sl)
	var max_slot := slot_ids[slot_ids.size() - 1] if not slot_ids.is_empty() else 0
	var header := {
		"world_seed": world_seed,
		"tick": travel.sim_tick,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "realmgdx-step6-m8",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": maxi(1, max_slot + 1),
		"save_kind": int(opts.get("save_kind", SaveGame.SAVE_KIND_MANUAL)),
		"ironman": 0,
		"label": String(opts.get("label", "m8-travel")),
		"world_id": String(opts.get("world_id", "m8-%s" % RealmRng.to_hex64(world_seed))),
	}
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_ids)),
	]
	chunks.append_array(build_save_chunks())
	var built := SaveGame.build_envelope(header, chunks)
	if not bool(built["ok"]):
		return built
	return SaveGame.atomic_write(path, built["bytes"], bool(opts.get("keep_backup", true)))


## Loads a real Format-3 `.rlmsav` file via GameSession (restoring Chronicle + regenerating WorldSilhouettes)
## or standalone SaveGame envelope (atomic rollback on any error).
func load_from_rlmsav(path: String, gs: GameSession = null, opts: Dictionary = {}) -> Dictionary:
	var target_gs := gs if gs != null else game_session
	if target_gs != null:
		register_on_game_session(target_gs)
		var lres := target_gs.load_from_file(path, opts)
		if not bool(lres["ok"]):
			return lres
		var sres := sync_after_load(target_gs, int(opts.get("actors_per_settlement", 32)))
		if not bool(sres["ok"]):
			return sres
		lres["m8_sync"] = sres
		return lres

	var rec := SaveGame.load_file_with_recovery(path)
	if not bool(rec["ok"]):
		return rec
	var env: Dictionary = rec["envelope"]
	var ctags: Dictionary = env.get("chunks_by_tag", {})
	var backup := to_save_dict()

	if ctags.has("TRVL"):
		var rt := travel.load_trvl_chunk(ctags["TRVL"] as Dictionary)
		if not bool(rt["ok"]):
			from_save_dict(backup)
			return rt
	if ctags.has("ECON"):
		var re := civic.load_econ_chunk(ctags["ECON"] as Dictionary)
		if not bool(re["ok"]):
			from_save_dict(backup)
			return re
	if ctags.has("WARB"):
		var rw := battle.from_save_dict((ctags["WARB"] as Dictionary).get("json", null))
		if not bool(rw["ok"]):
			from_save_dict(backup)
			return rw
	if ctags.has("RSCH"):
		var rr := schedules.from_save_dict((ctags["RSCH"] as Dictionary).get("json", null))
		if not bool(rr["ok"]):
			from_save_dict(backup)
			return rr
	world_seed = int((env.get("header", {}) as Dictionary).get("world_seed", world_seed))
	return rec


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS `$i64` SNAPSHOT (`to_save_dict`/`from_save_dict`)
# ==============================================================================

func slot_hash(player_slot: int) -> String:
	return RealmRng.hash_variant({
		"travel_slot": travel.slot_hash(player_slot),
		"battle_slot": battle.slot_hash(player_slot),
		"civic_slot": civic.slot_hash(player_slot),
	})


func persistent_state_hash() -> String:
	return RealmRng.hash_variant({
		"world_seed": world_seed,
		"schedules": schedules.state_hash(),
		"travel": travel.state_hash(),
		"battle": battle.state_hash(),
		"civic": civic.state_hash(),
	})


func state_hash() -> String:
	return RealmRng.hash_variant({
		"world_seed": world_seed,
		"world": world.state_hash(),
		"schedules": schedules.state_hash(),
		"travel": travel.state_hash(),
		"battle": battle.state_hash(),
		"civic": civic.state_hash(),
	})


## Lossless `$i64` save dictionary of all 4 persisted chunks (`TRVL`, `ECON`, `WARB`, `RSCH`).
## WorldSilhouettes is NEVER saved (derived from Chronicle + seed).
func to_save_dict() -> Dictionary:
	return {
		"format": FORMAT_ID,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"TRVL": travel.to_save_dict(),
		"ECON": civic.to_save_dict(),
		"WARB": battle.to_save_dict(),
		"RSCH": schedules.to_save_dict(),
	}


func from_save_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "M8Session snapshot must be Dictionary"}
	var d: Dictionary = raw
	if String(d.get("format", "")) != FORMAT_ID:
		return {"ok": false, "error": "invalid M8Session format: %s" % String(d.get("format", ""))}
	var sv_v: Variant = d.get("schema_version", 0)
	if (sv_v is bool) or not (sv_v is int) or int(sv_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported M8Session schema_version"}
	var seed_v: Variant = d.get("world_seed", null)
	if (seed_v is bool) or not (seed_v is int):
		return {"ok": false, "error": "corrupt M8Session world_seed"}
	var new_seed := int(seed_v)

	# Stage in fresh instances so any rejection NEVER mutates live state!
	var new_tr := TravelSim.new(world, new_seed)
	var rtr := new_tr.from_save_dict(d.get("TRVL", null))
	if not bool(rtr["ok"]):
		return {"ok": false, "error": "TRVL load failed: %s" % String(rtr["error"])}

	var new_cv := M8EconomySiege.new(world, new_seed)
	var rcv := new_cv.from_save_dict(d.get("ECON", null))
	if not bool(rcv["ok"]):
		return {"ok": false, "error": "ECON load failed: %s" % String(rcv["error"])}

	var new_bt := WarbandBattle.new(new_seed)
	var rbt := new_bt.from_save_dict(d.get("WARB", null))
	if not bool(rbt["ok"]):
		return {"ok": false, "error": "WARB load failed: %s" % String(rbt["error"])}

	var new_sc := RegionSchedules.new(new_seed)
	if world != null and not world.settlements.is_empty():
		new_sc.seed_for_world(world, schedules.actors_per_settlement)
	var rsc := new_sc.from_save_dict(d.get("RSCH", null))
	if not bool(rsc["ok"]):
		return {"ok": false, "error": "RSCH load failed: %s" % String(rsc["error"])}

	# Atomic swap
	world_seed = new_seed
	travel = new_tr
	civic = new_cv
	civic.travel_ref = travel
	civic.apply_fortifications_to_world()
	battle = new_bt
	schedules = new_sc
	if notice_feed != null:
		attach_notice_feed(notice_feed)
	return {"ok": true, "error": "", "state_hash": persistent_state_hash()}


func save_json() -> String:
	var body := to_save_dict()
	var sha := RealmRng.hash_variant(body)
	var env := body.duplicate(true)
	env["checksum_sha256"] = sha
	return RealmRng.canonical_json(env)


func load_json(json_str: String) -> Dictionary:
	if json_str.strip_edges().is_empty():
		return {"ok": false, "error": "empty JSON snapshot"}
	var parsed := RealmRng.parse_json_safe(json_str)
	if not bool(parsed["ok"]) or not (parsed["value"] is Dictionary):
		return {"ok": false, "error": "malformed JSON: %s" % String(parsed.get("error", ""))}
	var d: Dictionary = parsed["value"]
	if not d.has("checksum_sha256") or not (d["checksum_sha256"] is String):
		return {"ok": false, "error": "missing checksum_sha256"}
	var expected := String(d["checksum_sha256"]).strip_edges().to_lower()
	var body := d.duplicate(true)
	body.erase("checksum_sha256")
	var computed := RealmRng.hash_variant(body)
	if computed == "" or computed != expected:
		return {"ok": false, "error": "checksum mismatch"}
	return from_save_dict(body)
