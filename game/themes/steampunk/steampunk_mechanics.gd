class_name SteampunkMechanics
extends RefCounted
## Post-M14 Steampunk Theme Pack #3 — Real Deterministic Steampunk Gameplay Mechanics.
##
## Strictly fixed-point integer math (ZERO floats in simulation state or state_hash),
## `RealmRng`-only determinism, per-slot multiplayer safe (`PlayerSlots` + `CommandBus` + `CommandOps`),
## lossless `$i64` serialization via `export_state_dict()` / `import_state_dict()` and `SaveGame` Format-3 `.rlmsav`:
##
##   1. Steam Pressure Network:
##        coal/coke fuel -> boiler temperature (deci-Celsius) -> PSI pressure (milli-PSI)
##        -> pipe network conduction (per-hop pressure drop & leak) -> flywheel torque (milli-torque)
##        -> relief-valve safe venting vs jammed-valve overpressure blowback hooking live C++ `MatterSim`!
##   2. Guild Scrip & Brass-Cog Economy:
##        exact integer minor units (100 brass cogs = 1 guild scrip, 250 bps brokerage fee),
##        integrated directly with live C++ `Chronicle` settlement prices via `BarterPriceEngine` & `CommandOps`.
##   3. Clockwork Automation Stations:
##        deterministic batch production driven by flywheel torque, accumulating wear (bps) until
##        seizure (`>= 9000 bps`) and restored via `steam_oil_station` maintenance!

const AMBIENT_TEMP_DC := 200          # 20.0 C (deci-Celsius)
const BOIL_TEMP_DC := 1000            # 100.0 C
const MAX_TEMP_DC := 5200             # 520.0 C
const DEFAULT_RELIEF_MPSI := 150000   # 150.0 PSI
const DEFAULT_BLOWBACK_MPSI := 200000 # 200.0 PSI
const SEIZE_WEAR_BPS := 9000          # 90.0% wear -> clockwork seizes
const COGS_PER_SCRIP := 100           # 100 brass cogs = 1 guild scrip
const EXCHANGE_FEE_BPS := 250         # 2.5% guild scrip exchange brokerage fee
const HIGH_I64_MASK := 0x5374656100000000  # Forces > 2^53 int64 to exercise lossless $i64 JSON codec

const STEAM_COMMANDS := [
	[&"steam_stoke_boiler", ["boiler_id", "fuel_units"]],
	[&"steam_refill_water", ["boiler_id", "water_ml"]],
	[&"steam_toggle_valve_jam", ["boiler_id", "jammed"]],
	[&"steam_oil_station", ["station_id", "oil_units"]],
	[&"steam_exchange_scrip", ["good_index", "qty", "side"]],
]

var world_seed: int = 1
var tick: int = 0
var ledger_nonce_i64: int = 0
var slots: PlayerSlots = null
var bus: CommandBus = null

# Canonical string-keyed integer state tables (ZERO floats anywhere!)
var _slot_states: Dictionary = {}     # "0" -> Dictionary
var _boilers: Dictionary = {}         # boiler_id -> Dictionary
var _pipes: Dictionary = {}           # pipe_id -> Dictionary
var _flywheels: Dictionary = {}       # flywheel_id -> Dictionary
var _stations: Dictionary = {}        # station_id -> Dictionary
var _market_cogs: Dictionary = {}     # "0".."7" -> int unit price in brass cogs
var _event_log: Array = []            # Array of pure int/String dicts
var last_results: Array[Dictionary] = []

# Optional live C++ MatterSim region hook (not serialized; bound at runtime in bubble/tests)
var _matter_region: MatterRegion = null
var _matter_reactions: Array[Dictionary] = []


static func ensure_commands_registered() -> void:
	for row: Array in STEAM_COMMANDS:
		CommandOps.register(row[0] as StringName, CommandOps.Route.SIM, row[1] as Array)


func _init(p_seed: int = 1) -> void:
	ensure_commands_registered()
	world_seed = p_seed
	tick = 0
	ledger_nonce_i64 = _compute_nonce_i64(world_seed, 0)
	slots = PlayerSlots.new()
	bus = CommandBus.new(slots)
	bus.sim_sink = Callable(self, "_on_sim_command")
	_init_default_market_cogs()


func _init_default_market_cogs() -> void:
	# Canonical integer fallback prices in brass cogs (100 cogs = 1 scrip) matching BarterPriceEngine base prices
	var defaults := [100, 150, 120, 200, 400, 800, 300, 2000]
	for i in 8:
		_market_cogs[str(i)] = int(defaults[i])


static func _compute_nonce_i64(p_seed: int, p_tick: int) -> int:
	# Always sets high bits above 2^53 so SaveGame/RealmRng exercises lossless {"$i64": "..."} encoding.
	var low := RealmRng.draw_u64(p_seed, 0x53544541, RealmRng.STREAM_SYS_ID_SALT, p_tick, 0) & 0x00000000FFFFFFFF
	return HIGH_I64_MASK | low


## Bind a live C++ MatterSim-backed `MatterRegion` so boiler heat, venting steam, and overpressure blowback
## trigger real thermodynamic combustion, steam gas, and blame attribution inside `MatterSim`.
func bind_matter_region(region: MatterRegion) -> void:
	_matter_region = region


func get_matter_reactions() -> Array[Dictionary]:
	return _matter_reactions.duplicate(true)


# ===================================================================== Player Slot Management

func join_player(
	actor_id: int,
	initial_cogs: int = 5000,
	initial_stock: Dictionary = {},
	want_slot: int = -1
) -> Dictionary:
	var slot := slots.join(actor_id, tick, want_slot)
	var inv: Dictionary = {}
	for i in 8:
		inv[str(i)] = int(initial_stock.get(i, initial_stock.get(str(i), 10)))
	_slot_states[str(slot)] = {
		"slot": slot,
		"actor_id": actor_id,
		"brass_cogs": maxi(0, initial_cogs),
		"scrip_fees_paid_cogs": 0,
		"trades_executed": 0,
		"inventory": inv,
	}
	return {"ok": true, "slot": slot, "actor_id": actor_id}


func get_player_state(slot: int) -> Dictionary:
	var sk := str(slot)
	if not _slot_states.has(sk):
		return {}
	return (_slot_states[sk] as Dictionary).duplicate(true)


func list_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slot_states.keys():
		out.append(int(String(k)))
	out.sort()
	return out


func submit_command(slot: int, actor_id: int, client_seq: int, op: StringName, args: Dictionary = {}) -> String:
	var cmd := GameCommand.make(actor_id, op, args.duplicate(true), slot, client_seq)
	return bus.submit(cmd)


# ===================================================================== Network Topology Builders

func add_boiler(
	boiler_id: String,
	owner_slot: int,
	cfg: Dictionary = {}
) -> Dictionary:
	if boiler_id.strip_edges().is_empty():
		return {"ok": false, "error": "empty_boiler_id"}
	var cell_arr: Array = cfg.get("cell", [16, 6, 16])
	_boilers[boiler_id] = {
		"id": boiler_id,
		"owner_slot": owner_slot,
		"fuel_coke": maxi(0, int(cfg.get("fuel_coke", 0))),
		"water_ml": maxi(0, int(cfg.get("water_ml", 5000))),
		"temp_dc": int(cfg.get("temp_dc", AMBIENT_TEMP_DC)),
		"pressure_mpsi": maxi(0, int(cfg.get("pressure_mpsi", 0))),
		"burn_rate": maxi(1, int(cfg.get("burn_rate", 2))),
		"heat_per_coke_dc": maxi(50, int(cfg.get("heat_per_coke_dc", 260))),
		"relief_threshold_mpsi": maxi(50000, int(cfg.get("relief_threshold_mpsi", DEFAULT_RELIEF_MPSI))),
		"blowback_limit_mpsi": maxi(80000, int(cfg.get("blowback_limit_mpsi", DEFAULT_BLOWBACK_MPSI))),
		"valve_jammed": bool(cfg.get("valve_jammed", false)),
		"hull_hp": clampi(int(cfg.get("hull_hp", 100)), 0, 100),
		"vented_mpsi_total": 0,
		"blowback_count": 0,
		"fuel_burned_total": 0,
		"status": "cold_idle",
		"cell_x": int(cell_arr[0]),
		"cell_y": int(cell_arr[1]),
		"cell_z": int(cell_arr[2]),
	}
	return {"ok": true, "boiler_id": boiler_id}


func add_pipe_node(
	pipe_id: String,
	owner_slot: int,
	from_id: String,
	length_hops: int = 2,
	drop_mpsi_per_hop: int = 8000,
	leak_bps: int = 200
) -> Dictionary:
	if pipe_id.strip_edges().is_empty() or from_id.strip_edges().is_empty():
		return {"ok": false, "error": "invalid_pipe_spec"}
	_pipes[pipe_id] = {
		"id": pipe_id,
		"owner_slot": owner_slot,
		"from_id": from_id,
		"length_hops": maxi(1, length_hops),
		"drop_mpsi_per_hop": maxi(0, drop_mpsi_per_hop),
		"leak_bps": clampi(leak_bps, 0, 9500),
		"pressure_mpsi": 0,
		"pressure_drop_mpsi": 0,
	}
	return {"ok": true, "pipe_id": pipe_id}


func add_flywheel(
	flywheel_id: String,
	owner_slot: int,
	source_id: String,
	cfg: Dictionary = {}
) -> Dictionary:
	if flywheel_id.strip_edges().is_empty() or source_id.strip_edges().is_empty():
		return {"ok": false, "error": "invalid_flywheel_spec"}
	_flywheels[flywheel_id] = {
		"id": flywheel_id,
		"owner_slot": owner_slot,
		"source_id": source_id,
		"max_torque_mt": maxi(10000, int(cfg.get("max_torque_mt", 120000))),
		"inertia_bps": clampi(int(cfg.get("inertia_bps", 4000)), 500, 10000),
		"torque_gain_num": maxi(1, int(cfg.get("torque_gain_num", 9))),
		"torque_gain_den": maxi(1, int(cfg.get("torque_gain_den", 10))),
		"torque_mt": 0,
		"rpm_centi": 0,
	}
	return {"ok": true, "flywheel_id": flywheel_id}


func add_clockwork_station(
	station_id: String,
	owner_slot: int,
	flywheel_id: String,
	cfg: Dictionary = {}
) -> Dictionary:
	if station_id.strip_edges().is_empty() or flywheel_id.strip_edges().is_empty():
		return {"ok": false, "error": "invalid_station_spec"}
	_stations[station_id] = {
		"id": station_id,
		"owner_slot": owner_slot,
		"flywheel_id": flywheel_id,
		"recipe_id": String(cfg.get("recipe_id", "clockwork_gears_press")),
		"required_torque_mt": maxi(1000, int(cfg.get("required_torque_mt", 40000))),
		"cycle_work_target": maxi(100, int(cfg.get("cycle_work_target", 2400))),
		"work_progress": 0,
		"wear_bps": clampi(int(cfg.get("wear_bps", 0)), 0, 10000),
		"base_wear_per_tick": maxi(1, int(cfg.get("base_wear_per_tick", 180))),
		"jammed": false,
		"batches_completed": 0,
		"total_items_produced": 0,
		"output_good_index": clampi(int(cfg.get("output_good_index", 5)), 0, 7),
		"output_qty_per_batch": maxi(1, int(cfg.get("output_qty_per_batch", 2))),
		"oiling_count": 0,
	}
	return {"ok": true, "station_id": station_id}


func get_boiler(boiler_id: String) -> Dictionary:
	return (_boilers.get(boiler_id, {}) as Dictionary).duplicate(true)


func get_pipe(pipe_id: String) -> Dictionary:
	return (_pipes.get(pipe_id, {}) as Dictionary).duplicate(true)


func get_flywheel(flywheel_id: String) -> Dictionary:
	return (_flywheels.get(flywheel_id, {}) as Dictionary).duplicate(true)


func get_station(station_id: String) -> Dictionary:
	return (_stations.get(station_id, {}) as Dictionary).duplicate(true)


func get_event_log() -> Array:
	return _event_log.duplicate(true)


# ===================================================================== Live Chronicle Guild Scrip Pricing

## Pull live settlement prices from C++ `Chronicle` and quantize into exact integer brass cogs (100 cogs = 1 scrip).
static func extract_cog_prices_from_chronicle(chronicle: Object, settlement_id: int) -> Dictionary:
	var snap := BarterPriceEngine.snapshot_from_chronicle(chronicle, settlement_id)
	if not bool(snap.get("ok", false)):
		return snap
	var cogs_map: Dictionary = {}
	var goods: Array = snap["goods"]
	for i in 8:
		var g: Dictionary = goods[i]
		var price_f := maxf(0.01, float(g.get("price", 1.0)))
		cogs_map[str(i)] = maxi(1, int(round(price_f * float(COGS_PER_SCRIP))))
	return {
		"ok": true,
		"settlement": int(snap["settlement"]),
		"tick": int(snap["tick"]),
		"cogs_by_index": cogs_map,
		"snapshot": snap,
	}


func sync_market_cogs(cogs_by_index: Dictionary) -> void:
	for i in 8:
		var k := str(i)
		if cogs_by_index.has(k):
			_market_cogs[k] = maxi(1, int(cogs_by_index[k]))
		elif cogs_by_index.has(i):
			_market_cogs[k] = maxi(1, int(cogs_by_index[i]))


func get_market_cogs() -> Dictionary:
	return _market_cogs.duplicate(true)


static func format_scrip_cogs(total_cogs: int) -> String:
	var sign_prefix := "-" if total_cogs < 0 else ""
	var ab := absi(total_cogs)
	var scrip := ab / COGS_PER_SCRIP
	var cogs := ab % COGS_PER_SCRIP
	return "%s%ds %02dc" % [sign_prefix, scrip, cogs]


# ===================================================================== CommandBus SIM Execution

func _on_sim_command(cmd: GameCommand) -> void:
	var sk := str(cmd.slot)
	if not _slot_states.has(sk):
		last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "unknown_slot"})
		return
	var st: Dictionary = _slot_states[sk]
	var args: Dictionary = cmd.args
	match cmd.op:
		&"steam_stoke_boiler":
			var bid := String(args.get("boiler_id", ""))
			var qty := int(args.get("fuel_units", 0))
			if not _boilers.has(bid):
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "unknown_boiler"})
				return
			var b: Dictionary = _boilers[bid]
			if int(b["owner_slot"]) != cmd.slot:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "not_boiler_owner"})
				return
			var inv: Dictionary = st["inventory"]
			var have_coke := int(inv.get("2", 0)) # index 2 = FUEL (anthracite_coke)
			if qty <= 0 or have_coke < qty:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "insufficient_coke"})
				return
			inv["2"] = have_coke - qty
			b["fuel_coke"] = int(b["fuel_coke"]) + qty
			last_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "boiler_id": bid, "fuel_coke": int(b["fuel_coke"])})

		&"steam_refill_water":
			var bid := String(args.get("boiler_id", ""))
			var ml := int(args.get("water_ml", 0))
			if not _boilers.has(bid):
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "unknown_boiler"})
				return
			var b: Dictionary = _boilers[bid]
			if int(b["owner_slot"]) != cmd.slot:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "not_boiler_owner"})
				return
			if ml <= 0:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "nonpositive_water"})
				return
			b["water_ml"] = mini(20000, int(b["water_ml"]) + ml)
			last_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "boiler_id": bid, "water_ml": int(b["water_ml"])})

		&"steam_toggle_valve_jam":
			var bid := String(args.get("boiler_id", ""))
			var jammed := bool(args.get("jammed", false))
			if not _boilers.has(bid):
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "unknown_boiler"})
				return
			var b: Dictionary = _boilers[bid]
			if int(b["owner_slot"]) != cmd.slot:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "not_boiler_owner"})
				return
			b["valve_jammed"] = jammed
			last_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "boiler_id": bid, "valve_jammed": jammed})

		&"steam_oil_station":
			var sid := String(args.get("station_id", ""))
			var oil := int(args.get("oil_units", 0))
			if not _stations.has(sid):
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "unknown_station"})
				return
			var cs: Dictionary = _stations[sid]
			if int(cs["owner_slot"]) != cmd.slot:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "not_station_owner"})
				return
			if oil <= 0:
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "nonpositive_oil"})
				return
			var repair := oil * 2500
			cs["wear_bps"] = maxi(0, int(cs["wear_bps"]) - repair)
			if int(cs["wear_bps"]) < SEIZE_WEAR_BPS:
				cs["jammed"] = false
			cs["oiling_count"] = int(cs["oiling_count"]) + 1
			last_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "station_id": sid, "wear_bps": int(cs["wear_bps"]), "jammed": bool(cs["jammed"])})

		&"steam_exchange_scrip":
			var gidx := int(args.get("good_index", -1))
			var qty := int(args.get("qty", 0))
			var side := String(args.get("side", ""))
			if gidx < 0 or gidx >= 8 or qty <= 0 or (side != "buy" and side != "sell"):
				last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "invalid_exchange_args"})
				return
			var gk := str(gidx)
			var unit_cogs := maxi(1, int(_market_cogs.get(gk, 100)))
			var gross_cogs := unit_cogs * qty
			var fee_cogs := maxi(1, (gross_cogs * EXCHANGE_FEE_BPS) / 10000)
			var inv: Dictionary = st["inventory"]
			var wallet := int(st["brass_cogs"])
			if side == "buy":
				var total_cost := gross_cogs + fee_cogs
				if wallet < total_cost:
					last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "insufficient_scrip_cogs"})
					return
				st["brass_cogs"] = wallet - total_cost
				st["scrip_fees_paid_cogs"] = int(st["scrip_fees_paid_cogs"]) + fee_cogs
				st["trades_executed"] = int(st["trades_executed"]) + 1
				inv[gk] = int(inv.get(gk, 0)) + qty
				last_results.append({
					"ok": true, "slot": cmd.slot, "op": String(cmd.op), "side": "buy",
					"good_index": gidx, "qty": qty, "unit_cogs": unit_cogs,
					"gross_cogs": gross_cogs, "fee_cogs": fee_cogs, "net_cogs": -total_cost,
				})
			else:
				var have := int(inv.get(gk, 0))
				if have < qty:
					last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "insufficient_inventory"})
					return
				var net_proceeds := maxi(0, gross_cogs - fee_cogs)
				inv[gk] = have - qty
				st["brass_cogs"] = wallet + net_proceeds
				st["scrip_fees_paid_cogs"] = int(st["scrip_fees_paid_cogs"]) + fee_cogs
				st["trades_executed"] = int(st["trades_executed"]) + 1
				last_results.append({
					"ok": true, "slot": cmd.slot, "op": String(cmd.op), "side": "sell",
					"good_index": gidx, "qty": qty, "unit_cogs": unit_cogs,
					"gross_cogs": gross_cogs, "fee_cogs": fee_cogs, "net_cogs": net_proceeds,
				})
		_:
			last_results.append({"ok": false, "slot": cmd.slot, "op": String(cmd.op), "error": "unhandled_steam_op"})


# ===================================================================== Deterministic Simulation Step

func step_tick(market_cogs_override: Dictionary = {}) -> Dictionary:
	if not market_cogs_override.is_empty():
		sync_market_cogs(market_cogs_override)

	last_results.clear()
	bus.flush()

	# 1. Step Boilers in canonical sorted ID order
	var boiler_ids := _sorted_keys(_boilers)
	for bid: String in boiler_ids:
		_step_boiler(_boilers[bid] as Dictionary)

	# 2. Propagate Pressure across Pipe Network (3 canonical relaxation sweeps for multi-hop chains)
	var pipe_ids := _sorted_keys(_pipes)
	for _pass in 3:
		for pid: String in pipe_ids:
			_step_pipe(_pipes[pid] as Dictionary)

	# 3. Update Flywheel Angular Torque
	var fw_ids := _sorted_keys(_flywheels)
	for fid: String in fw_ids:
		_step_flywheel(_flywheels[fid] as Dictionary)

	# 4. Advance Clockwork Automation Stations
	var st_ids := _sorted_keys(_stations)
	for sid: String in st_ids:
		_step_station(_stations[sid] as Dictionary)

	tick += 1
	bus.arrival = tick
	ledger_nonce_i64 = _compute_nonce_i64(world_seed, tick)

	return {
		"ok": true,
		"tick": tick,
		"command_results": last_results.duplicate(true),
		"state_hash": state_hash(),
	}


func _step_boiler(b: Dictionary) -> void:
	var bid := String(b["id"])
	var bhash := RealmRng.hash_string(bid)
	var hp := int(b["hull_hp"])
	var fuel := int(b["fuel_coke"])
	var water := int(b["water_ml"])
	var temp := int(b["temp_dc"])
	var psi := int(b["pressure_mpsi"])

	if hp <= 0:
		temp = maxi(AMBIENT_TEMP_DC, temp - maxi(20, (temp - AMBIENT_TEMP_DC) / 6))
		psi = 0
		b["temp_dc"] = temp
		b["pressure_mpsi"] = psi
		b["status"] = "blowback"
		return

	if fuel > 0:
		var burn := mini(fuel, int(b["burn_rate"]))
		fuel -= burn
		b["fuel_coke"] = fuel
		b["fuel_burned_total"] = int(b["fuel_burned_total"]) + burn
		var heat_gain := burn * int(b["heat_per_coke_dc"])
		var cool_loss := (temp - AMBIENT_TEMP_DC) / 25
		temp = clampi(temp + heat_gain - cool_loss, AMBIENT_TEMP_DC, MAX_TEMP_DC)
		if temp > BOIL_TEMP_DC and water > 0:
			var steam_gen := (temp - BOIL_TEMP_DC) * 14
			var water_used := mini(water, maxi(1, steam_gen / 1400))
			water -= water_used
			b["water_ml"] = water
			psi += steam_gen
			_emit_matter_boiler_heat(b, false)
		else:
			psi = (psi * 820) / 1000
	else:
		# Zero fuel -> deterministic cooling and pressure decay cleanly to 0
		var cool := maxi(20, (temp - AMBIENT_TEMP_DC) / 6)
		temp = maxi(AMBIENT_TEMP_DC, temp - cool)
		psi = (psi * 600) / 1000
		if psi < 1500:
			psi = 0

	var relief := int(b["relief_threshold_mpsi"])
	var blowback_lim := int(b["blowback_limit_mpsi"])
	var jammed := bool(b["valve_jammed"])

	if not jammed and psi > relief:
		var excess := psi - relief
		b["vented_mpsi_total"] = int(b["vented_mpsi_total"]) + excess
		psi = relief
		b["status"] = "venting"
		_emit_matter_steam_vent(b)
	elif jammed and psi >= blowback_lim:
		var dmg := RealmRng.draw_int_range(world_seed, bhash, RealmRng.STREAM_FIRE_IGNITE, tick, 0, 28, 46)
		b["blowback_count"] = int(b["blowback_count"]) + 1
		b["hull_hp"] = maxi(0, hp - dmg)
		psi = 0
		b["status"] = "blowback"
		_event_log.append({
			"tick": tick,
			"kind": "overpressure_blowback",
			"boiler_id": bid,
			"owner_slot": int(b["owner_slot"]),
			"damage": dmg,
			"remaining_hp": int(b["hull_hp"]),
		})
		_emit_matter_boiler_heat(b, true)
	else:
		b["status"] = "nominal" if psi >= 20000 else "cold_idle"

	b["temp_dc"] = temp
	b["pressure_mpsi"] = psi


func _step_pipe(p: Dictionary) -> void:
	var src_id := String(p["from_id"])
	var upstream := 0
	if _boilers.has(src_id):
		upstream = int((_boilers[src_id] as Dictionary)["pressure_mpsi"])
	elif _pipes.has(src_id):
		upstream = int((_pipes[src_id] as Dictionary)["pressure_mpsi"])
	var hop_drop := int(p["length_hops"]) * int(p["drop_mpsi_per_hop"])
	var after_drop := maxi(0, upstream - hop_drop)
	var delivered := (after_drop * (10000 - int(p["leak_bps"]))) / 10000
	p["pressure_mpsi"] = delivered
	p["pressure_drop_mpsi"] = maxi(0, upstream - delivered)


func _step_flywheel(fw: Dictionary) -> void:
	var src_id := String(fw["source_id"])
	var in_psi := 0
	if _pipes.has(src_id):
		in_psi = int((_pipes[src_id] as Dictionary)["pressure_mpsi"])
	elif _boilers.has(src_id):
		in_psi = int((_boilers[src_id] as Dictionary)["pressure_mpsi"])

	var target := mini(int(fw["max_torque_mt"]), (in_psi * int(fw["torque_gain_num"])) / int(fw["torque_gain_den"]))
	var cur := int(fw["torque_mt"])
	var delta := ((target - cur) * int(fw["inertia_bps"])) / 10000
	if delta == 0 and target != cur:
		delta = 1 if target > cur else -1
	var next_t := maxi(0, cur + delta)
	if target == 0 and next_t < 800:
		next_t = 0
	fw["torque_mt"] = next_t
	fw["rpm_centi"] = (next_t * 36) / 1000


func _step_station(cs: Dictionary) -> void:
	var fid := String(cs["flywheel_id"])
	var torque := int((_flywheels[fid] as Dictionary)["torque_mt"]) if _flywheels.has(fid) else 0
	var wear := int(cs["wear_bps"])
	if wear >= SEIZE_WEAR_BPS:
		cs["jammed"] = true
		return
	if bool(cs["jammed"]) or torque < int(cs["required_torque_mt"]):
		return

	var eff_bps := clampi(10000 - wear / 2, 2500, 10000)
	var work_gain := maxi(1, (torque * eff_bps) / 100000)
	var prog := int(cs["work_progress"]) + work_gain
	var target := int(cs["cycle_work_target"])

	var st_hash := RealmRng.hash_string(String(cs["id"]))
	var wear_jitter := RealmRng.draw_int_range(world_seed, st_hash, RealmRng.STREAM_CRF_VARIANCE, tick, 0, 0, 15)
	wear = mini(10000, wear + int(cs["base_wear_per_tick"]) + wear_jitter)
	cs["wear_bps"] = wear
	if wear >= SEIZE_WEAR_BPS:
		cs["jammed"] = true

	var owner_sk := str(int(cs["owner_slot"]))
	while prog >= target:
		prog -= target
		cs["batches_completed"] = int(cs["batches_completed"]) + 1
		var qty := int(cs["output_qty_per_batch"])
		cs["total_items_produced"] = int(cs["total_items_produced"]) + qty
		if _slot_states.has(owner_sk):
			var inv: Dictionary = (_slot_states[owner_sk] as Dictionary)["inventory"]
			var gkey := str(int(cs["output_good_index"]))
			inv[gkey] = int(inv.get(gkey, 0)) + qty
	cs["work_progress"] = prog


# ===================================================================== Live C++ MatterSim Hooks

func _boiler_actor_id(b: Dictionary) -> int:
	var sk := str(int(b["owner_slot"]))
	if _slot_states.has(sk):
		return int((_slot_states[sk] as Dictionary)["actor_id"])
	return 9000 + int(b["owner_slot"])


func _emit_matter_boiler_heat(b: Dictionary, is_blowback: bool) -> void:
	if _matter_region == null:
		return
	var cell := Vector3(float(int(b["cell_x"])), float(int(b["cell_y"])), float(int(b["cell_z"])))
	var wpos := _matter_region.cell_to_world(cell)
	var actor_id := _boiler_actor_id(b)
	var act_name: StringName = &"steam_blowback" if is_blowback else &"steam_boiler_fire"
	var blame_slot := _matter_region.begin_act(actor_id, act_name)
	if is_blowback:
		_matter_region.add_heat(blame_slot, wpos, 4.0, 950.0)
		_matter_region.paint(blame_slot, _matter_region.cell_to_world(cell + Vector3(0, 2, 0)), 2.5, "fire", false, false)
		_matter_region.paint(blame_slot, _matter_region.cell_to_world(cell + Vector3(0, 4, 0)), 3.0, "steam", false, false)
		_matter_region.paint(blame_slot, _matter_region.cell_to_world(cell + Vector3(1, 5, 0)), 2.0, "smoke", false, false)
		for _s in 16:
			_matter_region.step_once()
		_matter_reactions.append({
			"tick": tick,
			"kind": "blowback_ignition",
			"boiler_id": String(b["id"]),
			"blame_slot": blame_slot,
			"actor_id": actor_id,
		})
	else:
		_matter_region.add_heat(blame_slot, wpos, 2.0, 120.0)
		_matter_region.step_once()


func _emit_matter_steam_vent(b: Dictionary) -> void:
	if _matter_region == null:
		return
	var vent_cell := Vector3(float(int(b["cell_x"])), float(int(b["cell_y"]) + 4), float(int(b["cell_z"])))
	var actor_id := _boiler_actor_id(b)
	var blame_slot := _matter_region.begin_act(actor_id, &"steam_relief_vent")
	_matter_region.paint(blame_slot, _matter_region.cell_to_world(vent_cell), 2.2, "steam", false, false)
	for _s in 4:
		_matter_region.step_once()
	_matter_reactions.append({
		"tick": tick,
		"kind": "relief_steam_vent",
		"boiler_id": String(b["id"]),
		"blame_slot": blame_slot,
		"actor_id": actor_id,
	})


# ===================================================================== Lossless $i64 State Export/Import & Format-3 SaveGame

## Pure integer/String/bool state export (ZERO floats anywhere, lossless `$i64` for >2^53 ints).
func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for s: int in list_slots():
		slots_out[str(s)] = (_slot_states[str(s)] as Dictionary).duplicate(true)

	var boilers_out: Dictionary = {}
	for k: String in _sorted_keys(_boilers):
		boilers_out[k] = (_boilers[k] as Dictionary).duplicate(true)

	var pipes_out: Dictionary = {}
	for k: String in _sorted_keys(_pipes):
		pipes_out[k] = (_pipes[k] as Dictionary).duplicate(true)

	var fw_out: Dictionary = {}
	for k: String in _sorted_keys(_flywheels):
		fw_out[k] = (_flywheels[k] as Dictionary).duplicate(true)

	var st_out: Dictionary = {}
	for k: String in _sorted_keys(_stations):
		st_out[k] = (_stations[k] as Dictionary).duplicate(true)

	var mkt_out: Dictionary = {}
	for i in 8:
		var k := str(i)
		mkt_out[k] = int(_market_cogs.get(k, 100))

	return {
		"format": "realm-steampunk-mechanics/1",
		"world_seed": world_seed,
		"tick": tick,
		"ledger_nonce_i64": ledger_nonce_i64,
		"slots": slots_out,
		"boilers": boilers_out,
		"pipes": pipes_out,
		"flywheels": fw_out,
		"stations": st_out,
		"market_cogs": mkt_out,
		"event_log": _event_log.duplicate(true),
	}


func import_state_dict(d: Dictionary) -> Dictionary:
	if d.is_empty() or String(d.get("format", "")) != "realm-steampunk-mechanics/1":
		return {"ok": false, "error": "invalid_steampunk_state_format"}
	world_seed = int(d["world_seed"])
	tick = int(d["tick"])
	ledger_nonce_i64 = int(d["ledger_nonce_i64"])

	slots = PlayerSlots.new()
	bus = CommandBus.new(slots)
	bus.sim_sink = Callable(self, "_on_sim_command")
	bus.arrival = tick

	_slot_states.clear()
	var s_in: Dictionary = d.get("slots", {})
	var s_keys := _sorted_keys(s_in)
	for sk: String in s_keys:
		var row: Dictionary = (s_in[sk] as Dictionary).duplicate(true)
		var s_idx := int(sk)
		slots.join(int(row["actor_id"]), 0, s_idx)
		_slot_states[sk] = row

	_boilers = (d.get("boilers", {}) as Dictionary).duplicate(true)
	_pipes = (d.get("pipes", {}) as Dictionary).duplicate(true)
	_flywheels = (d.get("flywheels", {}) as Dictionary).duplicate(true)
	_stations = (d.get("stations", {}) as Dictionary).duplicate(true)
	_market_cogs = (d.get("market_cogs", {}) as Dictionary).duplicate(true)
	_event_log = (d.get("event_log", []) as Array).duplicate(true)
	last_results.clear()
	return {"ok": true, "tick": tick, "state_hash": state_hash()}


func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Serialize complete Steampunk mechanics session into a canonical `SaveGame` Format-3 RLMSAVE envelope.
func save_to_envelope(registry: ThemeRegistry, settlement_id: int = 0) -> Dictionary:
	var slot_ids := list_slots()
	var pack := registry.get_pack(SteampunkPack.PACK_ID)
	var reg_u64 := int(pack.get("registry_hash_u64", RealmRng.hash_string(SteampunkPack.PACK_ID)))
	var sh_u64 := RealmRng.hash_string(state_hash())

	var header := {
		"world_seed": world_seed,
		"tick": tick,
		"theme_id": SteampunkPack.PACK_ID,
		"registry_hash": reg_u64,
		"game_build": "realm-steampunk-pack/1",
		"schema_version": 1,
		"knob_table": "default",
		"journal_cursor": bus.journal.size(),
		"player_slot_count": maxi(1, slot_ids.size()),
		"state_hash": sh_u64,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "steampunk_mechanics",
	}

	var plyr_sections: Array = []
	var econ_sections: Array = []
	for s: int in slot_ids:
		var st: Dictionary = (_slot_states[str(s)] as Dictionary).duplicate(true)
		plyr_sections.append(SaveGame.slot_section(s, st, 1))
		econ_sections.append(SaveGame.slot_section(s, {
			"brass_cogs": int(st["brass_cogs"]),
			"scrip_fees_paid_cogs": int(st["scrip_fees_paid_cogs"]),
			"trades_executed": int(st["trades_executed"]),
		}, 1))

	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, {
		"settlement": settlement_id,
		"steampunk_state": export_state_dict(),
	}, 1))

	var chunks := [
		SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0]), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_ids), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PLYR", plyr_sections),
		SaveGame.make_sectioned_chunk("ECON", econ_sections),
	]
	return SaveGame.build_envelope(header, chunks)


## Restore a `SteampunkMechanics` instance cleanly from a canonical `SaveGame` Format-3 RLMSAVE envelope.
static func restore_from_envelope(data: PackedByteArray) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res.get("ok", false)):
		return env_res
	var env: Dictionary = env_res["envelope"]
	var hdr: Dictionary = env["header"]
	var by_tag: Dictionary = env["chunks_by_tag"]
	if not by_tag.has("ECON"):
		return {"ok": false, "error": "missing_ECON_chunk"}
	var econ_decoded: Dictionary = (by_tag["ECON"] as Dictionary).get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not econ_decoded.has(shared_key):
		return {"ok": false, "error": "missing_shared_steampunk_section"}
	var shared_obj: Dictionary = econ_decoded[shared_key]
	var state_dict: Dictionary = shared_obj.get("steampunk_state", {})

	var restored := SteampunkMechanics.new(int(hdr["world_seed"]))
	var imp := restored.import_state_dict(state_dict)
	if not bool(imp.get("ok", false)):
		return imp
	return {
		"ok": true,
		"mechanics": restored,
		"header": hdr,
		"state_hash": restored.state_hash(),
	}


static func _sorted_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in d.keys():
		out.append(String(k))
	out.sort()
	return out
