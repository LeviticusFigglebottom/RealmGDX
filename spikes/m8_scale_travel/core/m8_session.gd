class_name M8Session
extends RefCounted
## M8 Track 1 — Unified Authoritative Session (Scale, Silhouettes, Schedules, Travel, War Band, Banking, Siege & Market Days).
##
## Bundles all 5 M8 subsystems under one deterministic, checksum-verified, lossless hex64 JSON snapshot
## contract with atomic rollback on any malformed/tampered/corrupt input and strict per-slot isolation.

const _Rng = preload("res://core/m8_rng.gd")

const FORMAT_ID := "realm-m8-scale-travel"
const FORMAT_VERSION := 1

var world_seed: int = 1
var world: WorldSilhouettes
var schedules: RegionSchedules
var travel: TravelSim
var battle: WarbandBattle
var civic: M8EconomySiege


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	world = WorldSilhouettes.new(seed_val)
	schedules = RegionSchedules.new(seed_val)
	travel = TravelSim.new(world, seed_val)
	battle = WarbandBattle.new(seed_val)
	civic = M8EconomySiege.new(world, seed_val)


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

	world_seed = probe_w.world_seed
	world = probe_w
	schedules = probe_sched
	travel = TravelSim.new(world, world_seed)
	if ch.has_method("get_tick"):
		travel.sim_tick = maxi(1440, int(ch.call("get_tick")))
	battle = WarbandBattle.new(world_seed)
	civic = M8EconomySiege.new(world, world_seed)
	civic.sim_day = maxi(1, int(travel.sim_tick / 1440))

	return {
		"ok": true,
		"world_size_m": world.world_size_m,
		"settlement_count": world.settlements.size(),
		"distinct_biomes": world.distinct_biome_ids().size(),
		"regional_actors": schedules.actor_count(),
		"ferry_count": travel.ferries.size(),
		"live_chronicle_hash": world.live_chronicle_hash,
	}


func join_slot(player_slot: int, display_name: String, settlement_id: int, coin: int = 200) -> Dictionary:
	return travel.join_slot(player_slot, display_name, settlement_id, coin)


func leave_slot(player_slot: int) -> Dictionary:
	return travel.leave_slot(player_slot)


## Evaluate all 1,200+ regional schedules synchronized with current siege, market-day, storm & breach flags.
func step_regional_schedules(at_tick: int = -1, storm_settlements: Dictionary = {}) -> Dictionary:
	var t := travel.sim_tick if at_tick < 0 else at_tick
	var day := maxi(1, int(t / 1440))
	var flags := schedules.build_settlement_flags(
		civic.get_besieged_settlement_map(),
		civic.get_active_market_day_map(day),
		storm_settlements,
		civic.get_breached_settlement_map()
	)
	return schedules.step_tick(t, flags)


## Composite per-slot hash covering Travel/Mount/Location + WarBand Battles + Counting House Bank!
func slot_hash(player_slot: int) -> String:
	return _Rng.to_hex64(_Rng.hash_variant({
		"travel_slot": travel.slot_hash(player_slot),
		"battle_slot": battle.slot_hash(player_slot),
		"civic_slot": civic.slot_hash(player_slot),
	}))


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant({
		"world_seed": world_seed,
		"world": world.state_hash(),
		"schedules": schedules.state_hash(),
		"travel": travel.state_hash(),
		"battle": battle.state_hash(),
		"civic": civic.state_hash(),
	}))


func to_dict() -> Dictionary:
	var payload := {
		"format": FORMAT_ID,
		"version": FORMAT_VERSION,
		"world_seed": _Rng.encode_json_lossless(world_seed),
		"world": world.to_dict(),
		"schedules": schedules.to_dict(),
		"travel": travel.to_dict(),
		"battle": battle.to_dict(),
		"civic": civic.to_dict(),
	}
	var dec := _Rng.decode_json_lossless(payload)
	payload["checksum_hex"] = _Rng.to_hex64(_Rng.hash_variant(dec["value"]))
	return payload


func save_json() -> String:
	return JSON.stringify(to_dict(), "  ", true)


func from_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "session snapshot must be Dictionary"}
	var d: Dictionary = raw
	if String(d.get("format", "")) != FORMAT_ID:
		return {"ok": false, "error": "invalid snapshot format: %s" % String(d.get("format", ""))}
	var ver_v: Variant = d.get("version", 0)
	if not _Rng.is_finite_number(ver_v) or int(ver_v) != FORMAT_VERSION:
		return {"ok": false, "error": "unsupported snapshot version"}
	if not d.has("checksum_hex") or not (d["checksum_hex"] is String):
		return {"ok": false, "error": "missing checksum_hex"}
	var expected_hex := String(d["checksum_hex"]).strip_edges().to_lower()
	if expected_hex.length() != 16:
		return {"ok": false, "error": "malformed checksum_hex"}

	# Verify integrity checksum BEFORE mutating any state!
	var body: Dictionary = d.duplicate(true)
	body.erase("checksum_hex")
	var dec_body := _Rng.decode_json_lossless(body)
	if not bool(dec_body["ok"]):
		return {"ok": false, "error": "corrupt lossless encoding: %s" % String(dec_body["error"])}
	var computed_hex := _Rng.to_hex64(_Rng.hash_variant(dec_body["value"]))
	if computed_hex != expected_hex:
		return {"ok": false, "error": "checksum mismatch (expected %s, got %s)" % [expected_hex, computed_hex]}

	var dec_seed := _Rng.decode_json_lossless(d.get("world_seed"))
	if not bool(dec_seed["ok"]) or not (dec_seed["value"] is int):
		return {"ok": false, "error": "corrupt session world_seed"}

	# Validate and stage all 5 subsystems in fresh instances so failures NEVER mutate live state!
	var new_w := WorldSilhouettes.new(int(dec_seed["value"]))
	var rw := new_w.from_dict(d.get("world"))
	if not bool(rw["ok"]):
		return {"ok": false, "error": "world load failed: %s" % String(rw["error"])}

	var new_sc := RegionSchedules.new(int(dec_seed["value"]))
	var rsc := new_sc.from_dict(d.get("schedules"))
	if not bool(rsc["ok"]):
		return {"ok": false, "error": "schedules load failed: %s" % String(rsc["error"])}

	var new_tr := TravelSim.new(new_w, int(dec_seed["value"]))
	var rtr := new_tr.from_dict(d.get("travel"))
	if not bool(rtr["ok"]):
		return {"ok": false, "error": "travel load failed: %s" % String(rtr["error"])}

	var new_bt := WarbandBattle.new(int(dec_seed["value"]))
	var rbt := new_bt.from_dict(d.get("battle"))
	if not bool(rbt["ok"]):
		return {"ok": false, "error": "battle load failed: %s" % String(rbt["error"])}

	var new_cv := M8EconomySiege.new(new_w, int(dec_seed["value"]))
	var rcv := new_cv.from_dict(d.get("civic"))
	if not bool(rcv["ok"]):
		return {"ok": false, "error": "civic load failed: %s" % String(rcv["error"])}

	# Atomic swap
	world_seed = int(dec_seed["value"])
	world = new_w
	schedules = new_sc
	travel = new_tr
	battle = new_bt
	civic = new_cv
	return {"ok": true, "state_hash": state_hash()}


func load_json(json_str: String) -> Dictionary:
	if json_str.strip_edges().is_empty():
		return {"ok": false, "error": "empty JSON snapshot"}
	var j := JSON.new()
	var err := j.parse(json_str)
	if err != OK:
		return {"ok": false, "error": "malformed JSON: %s" % j.get_error_message()}
	return from_dict(j.data)
