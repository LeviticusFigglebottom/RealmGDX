class_name SimpleCraftSim
extends RefCounted
## Integrated Interactive `simple`-Mode Forging & Cooking Session Kernel (`game/crime/`).
## Strictly MULTIPLAYER_READY: every active session, completed item, craft serial, and item sequence
## is strictly keyed by `player_slot: int` (0..254).
## Uses canonical `DataRoot` (via `CcData`), `RealmRng` (SplitMix64 + lossless `$i64` JSON), and `SaveGame`
## (`LDGR` chunk, pure `"slot"` scope). ZERO forked RNG helpers; ZERO `*_hex` keys; ZERO `var_to_bytes`.

const SCHEMA_VERSION := 1
const FLAVOUR_AXES := ["sweet", "salty", "sour", "bitter", "savoury", "pungent"]
const TIER_MULT := {1: 1.0, 2: 1.8, 3: 4.0, 4: 8.0}
const SWEET_SPOT_CENTER := 0.50
const PERFECT_HALF_WIDTH := 0.07
const GOOD_HALF_WIDTH := 0.16
const GRAZE_HALF_WIDTH := 0.30

var data: CcData
var world_seed: int = 20261212
var forge_sessions_by_slot: Dictionary = {}    # int -> Dictionary (active forge session)
var cook_sessions_by_slot: Dictionary = {}     # int -> Dictionary (active cook session)
var completed_forges_by_slot: Dictionary = {}  # int -> Array[Dictionary]
var completed_cooks_by_slot: Dictionary = {}   # int -> Array[Dictionary]
var craft_serial_by_slot: Dictionary = {}      # int -> int
var item_seq_by_slot: Dictionary = {}          # int -> int (per-slot next item seq >= 1)


func _init(p_data: CcData, p_seed: int = 20261212) -> void:
	data = p_data
	world_seed = p_seed


# ---- GameSession Subsystem Protocol (SaveGame LDGR Chunk, scope = "slot") ----

func save_chunk_tag() -> String:
	return "LDGR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	if CcData.is_valid_slot(slot):
		_ensure_slot_lists(slot)


func on_leave_slot(slot: int) -> void:
	forge_sessions_by_slot.erase(slot)
	cook_sessions_by_slot.erase(slot)


func clear_all_slots() -> void:
	forge_sessions_by_slot.clear()
	cook_sessions_by_slot.clear()
	completed_forges_by_slot.clear()
	completed_cooks_by_slot.clear()
	craft_serial_by_slot.clear()
	item_seq_by_slot.clear()


func _next_serial(slot: int) -> int:
	var s := int(craft_serial_by_slot.get(slot, 0)) + 1
	craft_serial_by_slot[slot] = s
	return s


func _alloc_item_id(slot: int, domain_tag: String) -> int:
	var seq := int(item_seq_by_slot.get(slot, 1))
	item_seq_by_slot[slot] = seq + 1
	var h := RealmRng.draw_u64(
		world_seed,
		slot + 100,
		RealmRng.STREAM_CRF_VARIANCE,
		seq,
		RealmRng.hash_string(domain_tag) & 0xffff
	)
	return (8 << 56) | (h & 0x007fffffffffffff)


func _ensure_slot_lists(slot: int) -> void:
	if not completed_forges_by_slot.has(slot):
		completed_forges_by_slot[slot] = []
	if not completed_cooks_by_slot.has(slot):
		completed_cooks_by_slot[slot] = []
	if not craft_serial_by_slot.has(slot):
		craft_serial_by_slot[slot] = 0
	if not item_seq_by_slot.has(slot):
		item_seq_by_slot[slot] = 1


static func _essence_soft(x: float) -> float:
	if x <= 0.0:
		return 0.0
	return (x * 0.6) / (x + 0.6)


static func _round_n(v: float, decimals: int) -> float:
	return CcData.round_n(v, decimals)


## Evaluates deterministic triangle ping-pong hammer gauge position in [0.0, 1.0].
static func gauge_pos_at(phase_acc: float) -> float:
	if not is_finite(phase_acc):
		return 0.0
	var cycle := fposmod(phase_acc, 2.0)
	return cycle if cycle <= 1.0 else (2.0 - cycle)


## The billet's heat after `dt_s` more seconds of `act` (bellows: up toward the fire's most; heat: toward the best working
## heat; anything else: it cools on the anvil). step_forge advances by it, and a live gauge draws the time between by it.
static func billet_after(sess: Dictionary, dt_s: float, act: String) -> float:
	var temp := float(sess.get("billet_temp_c", 25.0))
	if act == "anvil":
		return 25.0 + (temp - 25.0) * exp(-0.036 * dt_s)
	var src_max := float(sess.get("source_max_c", 1100.0))
	var target_t := src_max if act == "bellows" else minf(src_max, float(sess.get("optimal_c", 1000.0)) + 35.0)
	return temp + (target_t - temp) * (1.0 - exp(-(0.42 if act == "bellows" else 0.28) * dt_s))


## Grades a hammer timing strike position (0.0..1.0, sweet spot centered at 0.50).
static func evaluate_timing_gauge(pos: float) -> Dictionary:
	if not is_finite(pos):
		return {
			"gauge_pos": 0.0,
			"timing_offset": 0.5,
			"grade": "miss",
			"timing_score": 0.0,
		}
	var p := clampf(pos, 0.0, 1.0)
	var offset := absf(p - SWEET_SPOT_CENTER)
	var grade := "miss"
	var score := 0.0
	if offset <= PERFECT_HALF_WIDTH:
		grade = "perfect"
		score = 1.0 - (offset / PERFECT_HALF_WIDTH) * 0.08
	elif offset <= GOOD_HALF_WIDTH:
		grade = "good"
		var t := (offset - PERFECT_HALF_WIDTH) / (GOOD_HALF_WIDTH - PERFECT_HALF_WIDTH)
		score = 0.90 - t * 0.18
	elif offset <= GRAZE_HALF_WIDTH:
		grade = "graze"
		var t := (offset - GOOD_HALF_WIDTH) / (GRAZE_HALF_WIDTH - GOOD_HALF_WIDTH)
		score = 0.65 - t * 0.30
	else:
		grade = "miss"
		var t := clampf((offset - GRAZE_HALF_WIDTH) / (0.50 - GRAZE_HALF_WIDTH), 0.0, 1.0)
		score = 0.15 * (1.0 - t)
	return {
		"gauge_pos": _round_n(p, 4),
		"timing_offset": _round_n(offset, 4),
		"grade": grade,
		"timing_score": _round_n(clampf(score, 0.0, 1.0), 4),
	}


# ==============================================================================
# 1. FORGING `simple` MODE (HAMMER TIMING & HEAT WINDOW)
# ==============================================================================

func start_forge_session(slot: int, spec: Dictionary, tick: int = 0) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not CcData.is_valid_slot(slot) or tick < 0:
		return {"ok": false, "error": "invalid_slot_or_tick"}
	if not (spec is Dictionary) or spec.is_empty():
		return {"ok": false, "error": "empty_forge_spec"}
	if CcData.has_non_finite(spec):
		return {"ok": false, "error": "non_finite_forge_spec"}
	if forge_sessions_by_slot.has(slot):
		return {"ok": false, "error": "forge_session_already_active"}

	var mat_p := CcData.as_string(spec.get("material_id", ""))
	var base_p := CcData.as_string(spec.get("base_id", "wpn.blade.arming"))
	var st_p := CcData.as_string(spec.get("station_id", "st.forge"))
	var hs_p := CcData.as_string(spec.get("heat_source_id", "hs.charcoal"))
	var q_p := CcData.as_string(spec.get("quench_id", "q.oil"))
	var tmp_p := CcData.as_string(spec.get("temper_id", "t.straw"))
	var sk_p := CcData.as_float(spec.get("skill", 50.0))
	var tq_p := CcData.as_float(spec.get("tool_q", 0.5))
	var bel_p := CcData.as_bool(spec.get("bellows", true))
	var ts_p := CcData.as_int(spec.get("target_strikes", 5))
	var var_p := CcData.as_float(spec.get("variance_knob", 0.0))

	if not (bool(mat_p["ok"]) and bool(base_p["ok"]) and bool(st_p["ok"]) and bool(hs_p["ok"])
			and bool(q_p["ok"]) and bool(tmp_p["ok"]) and bool(sk_p["ok"]) and bool(tq_p["ok"])
			and bool(bel_p["ok"]) and bool(ts_p["ok"]) and bool(var_p["ok"])):
		return {"ok": false, "error": "invalid_forge_spec_types"}

	var mat_id := String(mat_p["value"])
	var base_id := String(base_p["value"])
	var station_id := String(st_p["value"])
	var hs_id := String(hs_p["value"])
	var quench_id := data.resolve_quench_id(String(q_p["value"]))
	var temper_id := data.resolve_temper_id(String(tmp_p["value"]))
	var skill := float(sk_p["value"])
	var tool_q := float(tq_p["value"])
	var bellows := bool(bel_p["value"])
	var target_strikes := int(ts_p["value"])
	var variance_knob := float(var_p["value"])

	if skill < 0.0 or skill > 100.0 or tool_q < 0.0 or tool_q > 1.0:
		return {"ok": false, "error": "skill_or_tool_out_of_range"}
	if target_strikes < 1 or target_strikes > 12:
		return {"ok": false, "error": "target_strikes_out_of_range"}
	if variance_knob < 0.0 or variance_knob > 2.0:
		return {"ok": false, "error": "variance_knob_out_of_range"}
	if not data.materials.has(mat_id):
		return {"ok": false, "error": "unknown_material:%s" % mat_id}
	var mrow: Dictionary = data.materials[mat_id]
	if String(mrow.get("kind", "")) != "metal":
		return {"ok": false, "error": "material_not_forgeable_metal:%s" % mat_id}
	var craft_blk: Dictionary = mrow.get("craft", {})
	var wc_v: Variant = craft_blk.get("work_c", null)
	if not (wc_v is Array) or (wc_v as Array).size() != 2:
		return {"ok": false, "error": "material_missing_work_window:%s" % mat_id}
	if not data.weapons.has(base_id):
		return {"ok": false, "error": "unknown_weapon_base:%s" % base_id}
	if not data.stations.has(station_id):
		return {"ok": false, "error": "unknown_station:%s" % station_id}
	if not data.heat_sources.has(hs_id):
		return {"ok": false, "error": "unknown_heat_source:%s" % hs_id}
	if not data.is_station_heat_legal(station_id, hs_id):
		return {"ok": false, "error": "illegal_station_heat_pair:%s+%s" % [station_id, hs_id]}
	if not data.quench_media.has(quench_id):
		return {"ok": false, "error": "unknown_quench_medium:%s" % quench_id}
	if not data.tempers.has(temper_id):
		return {"ok": false, "error": "unknown_temper:%s" % temper_id}

	var hs_row: Dictionary = data.heat_sources[hs_id]
	var base_peak_v: Variant = hs_row.get("base_peak_c", 1100.0)
	var base_peak_c := float(base_peak_v) if (base_peak_v is int or base_peak_v is float) else 1500.0
	var bellows_c := float(hs_row.get("bellows_c", 0.0))
	var bellows_skill := 0.5 + 0.5 * (skill / 100.0)
	var src_max_c := base_peak_c + (bellows_c * bellows_skill if bellows else 0.0)
	var work_lo := float((wc_v as Array)[0])
	var work_hi := float((wc_v as Array)[1])
	var opt_c := work_lo + 0.60 * (work_hi - work_lo)

	var sess := {
		"slot": slot,
		"mode": "simple",
		"material_id": mat_id,
		"base_id": base_id,
		"station_id": station_id,
		"heat_source_id": hs_id,
		"quench_id": quench_id,
		"temper_id": temper_id,
		"bellows": bellows,
		"skill": _round_n(skill, 2),
		"tool_q": _round_n(tool_q, 3),
		"variance_knob": _round_n(variance_knob, 3),
		"target_strikes": target_strikes,
		"start_tick": tick,
		"work_c_lo": work_lo,
		"work_c_hi": work_hi,
		"optimal_c": _round_n(opt_c, 1),
		"source_max_c": _round_n(src_max_c, 1),
		"billet_temp_c": 25.0,
		"peak_temp_c": 25.0,
		"time_s": 0.0,
		"gauge_phase": 0.0,
		"gauge_pos": 0.0,
		"gauge_speed": 1.25,
		"phase": "heating",
		"reheat_count": 0,
		"strikes": [],
		"temp_curve": [{"time_s": 0.0, "temp_c": 25.0, "phase": "heating", "event": "start"}],
	}
	forge_sessions_by_slot[slot] = sess
	_ensure_slot_lists(slot)
	return {"ok": true, "error": "", "session": sess.duplicate(true)}


func get_forge_session(slot: int) -> Dictionary:
	if not forge_sessions_by_slot.has(slot):
		return {}
	return (forge_sessions_by_slot[slot] as Dictionary).duplicate(true)


## Advances live billet temperature curve (heating, anvil cooling, or reheating) and hammer gauge phase.
func step_forge(slot: int, dt_s: float, action: String = "") -> Dictionary:
	if not forge_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_forge_session"}
	if not is_finite(dt_s) or dt_s <= 0.0 or dt_s > 600.0:
		return {"ok": false, "error": "invalid_dt_s"}
	var act := action.strip_edges().to_lower()
	if act != "" and not (act in ["heat", "bellows", "anvil", "cool", "reheat"]):
		return {"ok": false, "error": "unknown_forge_action:%s" % action}

	var sess: Dictionary = forge_sessions_by_slot[slot]
	var cur_phase := String(sess["phase"])
	if act == "heat":
		cur_phase = "heating"
	elif act == "reheat":
		if cur_phase != "reheating":
			sess["reheat_count"] = int(sess["reheat_count"]) + 1
		cur_phase = "reheating"
	elif act == "bellows":
		if not bool(sess["bellows"]):
			return {"ok": false, "error": "bellows_not_available"}
		if not (sess["strikes"] as Array).is_empty():
			if cur_phase != "reheating":
				sess["reheat_count"] = int(sess["reheat_count"]) + 1
			cur_phase = "reheating"
		else:
			cur_phase = "heating"
	elif act == "anvil" or act == "cool":
		cur_phase = "forging"
	sess["phase"] = cur_phase

	var fired := cur_phase == "heating" or cur_phase == "reheating"
	var temp := billet_after(sess, dt_s, ("bellows" if act == "bellows" else "heat") if fired else "anvil")
	temp = _round_n(clampf(temp, 20.0, 2200.0), 2)
	sess["billet_temp_c"] = temp
	sess["peak_temp_c"] = _round_n(maxf(float(sess["peak_temp_c"]), temp), 2)
	sess["time_s"] = _round_n(float(sess["time_s"]) + dt_s, 3)
	sess["gauge_phase"] = _round_n(float(sess["gauge_phase"]) + dt_s * float(sess["gauge_speed"]), 4)
	sess["gauge_pos"] = _round_n(gauge_pos_at(float(sess["gauge_phase"])), 4)

	var in_win := (temp >= float(sess["work_c_lo"])) and (temp <= float(sess["work_c_hi"]))
	var ev_name := act if act != "" else cur_phase
	(sess["temp_curve"] as Array).append({
		"time_s": sess["time_s"],
		"temp_c": temp,
		"phase": cur_phase,
		"event": ev_name,
	})
	return {
		"ok": true,
		"error": "",
		"billet_temp_c": temp,
		"in_heat_window": in_win,
		"gauge_pos": sess["gauge_pos"],
		"phase": cur_phase,
		"time_s": sess["time_s"],
	}


## Executes a hammer strike against the billet on the anvil.
func hammer_strike(slot: int, gauge_pos_override: float = -1.0) -> Dictionary:
	if not forge_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_forge_session"}
	if not is_finite(gauge_pos_override) or gauge_pos_override > 1.0 or (gauge_pos_override < 0.0 and gauge_pos_override != -1.0):
		return {"ok": false, "error": "invalid_gauge_pos"}

	var sess: Dictionary = forge_sessions_by_slot[slot]
	sess["phase"] = "forging"
	var pos := gauge_pos_override if gauge_pos_override >= 0.0 else float(sess["gauge_pos"])
	var tg := evaluate_timing_gauge(pos)

	var temp := float(sess["billet_temp_c"])
	var lo := float(sess["work_c_lo"])
	var hi := float(sess["work_c_hi"])
	var heat_zone := "optimal"
	var heat_score := 1.0
	var cold_pen := 0.0
	var burn_pen := 0.0
	if temp < lo:
		heat_zone = "cold"
		heat_score = clampf(1.0 - (lo - temp) / 300.0, 0.08, 0.85)
		cold_pen = clampf((lo - temp) / 400.0, 0.05, 0.48)
	elif temp > hi:
		heat_zone = "overheated"
		heat_score = clampf(1.0 - (temp - hi) / 300.0, 0.25, 0.90)
		burn_pen = clampf((temp - hi) / 500.0, 0.05, 0.35)

	var timing_score := float(tg["timing_score"])
	var strike_prec := clampf(timing_score * (0.30 + 0.70 * heat_score), 0.0, 1.0)
	if String(tg["grade"]) == "miss":
		strike_prec = minf(strike_prec, 0.14)

	var strike_idx := (sess["strikes"] as Array).size() + 1
	var rec := {
		"strike_idx": strike_idx,
		"time_s": sess["time_s"],
		"billet_temp_c": temp,
		"in_heat_window": (heat_zone == "optimal"),
		"heat_zone": heat_zone,
		"gauge_pos": float(tg["gauge_pos"]),
		"timing_offset": float(tg["timing_offset"]),
		"grade": String(tg["grade"]),
		"timing_score": timing_score,
		"heat_score": _round_n(heat_score, 4),
		"strike_precision": _round_n(strike_prec, 4),
		"cold_work_penalty": _round_n(cold_pen, 4),
		"burn_penalty": _round_n(burn_pen, 4),
	}
	(sess["strikes"] as Array).append(rec)

	sess["time_s"] = _round_n(float(sess["time_s"]) + 0.8, 3)
	var post_temp := _round_n(maxf(25.0, temp - 32.0), 2)
	sess["billet_temp_c"] = post_temp
	sess["gauge_phase"] = _round_n(float(sess["gauge_phase"]) + 0.8 * float(sess["gauge_speed"]), 4)
	sess["gauge_pos"] = _round_n(gauge_pos_at(float(sess["gauge_phase"])), 4)
	(sess["temp_curve"] as Array).append({
		"time_s": sess["time_s"],
		"temp_c": post_temp,
		"phase": "forging",
		"event": "strike:%s" % String(tg["grade"]),
	})
	return {"ok": true, "error": "", "strike": rec.duplicate(true), "post_temp_c": post_temp}


## Quenches and finishes the active forging session, deriving full weapon stats.
func quench_and_finish(slot: int, quench_override: String = "", temper_override: String = "") -> Dictionary:
	if not forge_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_forge_session"}
	var sess: Dictionary = forge_sessions_by_slot[slot]
	var strikes: Array = sess["strikes"]
	if strikes.is_empty():
		return {"ok": false, "error": "no_strikes_performed"}

	var q_id := data.resolve_quench_id(quench_override) if quench_override != "" else String(sess["quench_id"])
	var t_id := data.resolve_temper_id(temper_override) if temper_override != "" else String(sess["temper_id"])
	if not data.quench_media.has(q_id):
		return {"ok": false, "error": "unknown_quench_medium:%s" % q_id}
	if not data.tempers.has(t_id):
		return {"ok": false, "error": "unknown_temper:%s" % t_id}

	var mat_id := String(sess["material_id"])
	var base_id := String(sess["base_id"])
	var station_id := String(sess["station_id"])
	var hs_id := String(sess["heat_source_id"])
	var mrow: Dictionary = data.materials[mat_id]
	var mprops := data.get_material_props(mat_id)
	var mcraft: Dictionary = mrow.get("craft", {})
	var wrow: Dictionary = data.weapons[base_id]
	var hs_row: Dictionary = data.heat_sources[hs_id]
	var q_row: Dictionary = data.quench_media[q_id]
	var t_row: Dictionary = data.tempers[t_id]
	var st_row: Dictionary = data.stations[station_id]

	var sum_prec := 0.0
	var sum_timing := 0.0
	var sum_heat := 0.0
	var sum_cold := 0.0
	var sum_burn := 0.0
	var grade_counts := {"perfect": 0, "good": 0, "graze": 0, "miss": 0}
	var in_win_count := 0
	for s_v: Variant in strikes:
		var sd: Dictionary = s_v
		sum_prec += float(sd["strike_precision"])
		sum_timing += float(sd["timing_score"])
		sum_heat += float(sd["heat_score"])
		sum_cold += float(sd["cold_work_penalty"])
		sum_burn += float(sd["burn_penalty"])
		var g := String(sd["grade"])
		grade_counts[g] = int(grade_counts.get(g, 0)) + 1
		if bool(sd["in_heat_window"]):
			in_win_count += 1

	var n := float(strikes.size())
	var completion_ratio := clampf(n / float(int(sess["target_strikes"])), 0.35, 1.0)
	var hammer_precision := clampf((sum_prec / n) * completion_ratio, 0.0, 1.0)
	var mean_timing := clampf(sum_timing / n, 0.0, 1.0)
	var mean_heat := clampf(sum_heat / n, 0.0, 1.0)
	var mean_cold := sum_cold / n
	var mean_burn := sum_burn / n

	var evenness := float(hs_row.get("evenness", 0.65))
	var working_W := clampf(mean_heat * (0.60 + 0.40 * evenness), 0.05, 1.0)

	var density := float(mprops.get("density", 7.8))
	var hardness := float(mprops.get("hardness", 1.0))
	var brittle := float(mprops.get("brittle", 0.15))
	var toughness := float(mcraft.get("toughness", 0.55))
	var edge := float(mcraft.get("edge", 0.55))
	var purity := float(mcraft.get("purity", 0.55))
	var lustre := float(mcraft.get("lustre", 0.35))
	var resonance := float(mcraft.get("resonance", 0.10))
	var hardenability := float(mcraft.get("hardenability", 0.45))

	purity -= float(hs_row.get("impurity", 0.01))
	brittle += 0.35 * mean_cold
	purity -= 0.30 * mean_burn
	purity = clampf(purity, 0.05, 1.0)

	var severity := float(q_row.get("severity", 0.45))
	var hg := hardenability * severity * 0.35
	hardness += hg
	brittle += hardenability * severity * severity * 0.40
	var uptake := 0.5 + 0.5 * resonance
	var q_trans: Dictionary = q_row.get("transfer", {})
	if q_trans.has("toughness"):
		toughness += float(q_trans["toughness"]) * uptake

	var k_temp := float(t_row.get("k", 0.35))
	brittle *= (1.0 - 0.6 * k_temp)
	hardness -= 0.4 * k_temp * hg
	toughness += 0.25 * k_temp * (1.0 - toughness)

	var skill := float(sess["skill"])
	var tool_q := float(sess["tool_q"])
	var effective_skill := 0.40 * (skill / 100.0) + 0.60 * hammer_precision
	var precision := clampf(0.20 * working_W + 0.60 * effective_skill + 0.20 * tool_q, 0.0, 1.0)
	edge = clampf(edge * (0.68 + 0.32 * precision) + 0.10 * purity, 0.05, 1.0)
	hardness = clampf(hardness * (0.84 + 0.16 * hammer_precision), 0.10, 1.60)
	toughness = clampf(toughness * (0.80 + 0.20 * working_W), 0.05, 1.0)
	brittle = clampf(brittle, 0.02, 0.98)

	var station_score := float(st_row.get("score", 0.50))
	var fit := clampf(0.5 * edge + 0.3 * toughness + 0.2 * (1.0 - brittle), 0.0, 1.0)
	var serial := _next_serial(slot)
	var variance_knob := float(sess["variance_knob"])
	var var_delta := 0.0
	if variance_knob > 0.0:
		var_delta = RealmRng.draw_bell(world_seed, slot + 1000, RealmRng.STREAM_CRF_VARIANCE, serial, 0.01 * variance_knob, 0)
	var q01 := clampf(0.15 * working_W + 0.40 * precision + 0.20 * purity + 0.15 * station_score + 0.10 * fit + var_delta, 0.0, 1.0)
	var quality_u8 := clampi(int(round(255.0 * q01)), 0, 255)
	var band := data.quality_band_of(quality_u8)
	var qmult := data.quality_multipliers(band)

	var hardness_n := hardness / 1.6
	var density_n := density / 8.0
	var dmg_mult := clampf(0.75 + 0.30 * edge + 0.15 * hardness_n + 0.05 * minf(density_n, 1.0), 0.60, 1.25)
	var dur_mult := clampf(0.30 + 1.20 * toughness * (1.0 - brittle) + 0.20 * hardness_n, 0.25, 2.00)
	var swing_blk: Dictionary = wrow.get("swing", {"cut": 18})
	var base_cut := float(swing_blk.get("cut", swing_blk.get("crush", 16)))
	var base_dur := int(wrow.get("durability", 400))
	var base_val := float(wrow.get("value", 1.0))
	var tier := int(mrow.get("tier", 1))
	var tier_m := float(TIER_MULT.get(tier, 1.0))

	var light_dmg := _round_n(minf(base_cut * dmg_mult * float(qmult.get("dmg", 1.0)), base_cut * 1.40), 2)
	var dur_hits := mini(int(round(float(base_dur) * dur_mult * float(qmult.get("durability", 1.0)))), base_dur * 3)
	var value_cp := maxi(10, int(round(base_val * 60.0 * (0.5 + lustre) * tier_m * float(qmult.get("value", 1.0)))))

	sess["time_s"] = _round_n(float(sess["time_s"]) + 1.5, 3)
	sess["billet_temp_c"] = 45.0
	(sess["temp_curve"] as Array).append({
		"time_s": sess["time_s"],
		"temp_c": 45.0,
		"phase": "quenched",
		"event": "quench:%s" % q_id,
	})

	var item_id := _alloc_item_id(slot, "forge:%s:%s" % [base_id, mat_id])
	var craft_key_json := RealmRng.canonical_json({
		"domain": "forge_simple",
		"base_id": base_id,
		"material_id": mat_id,
		"station_id": station_id,
		"hs_id": hs_id,
		"quench_id": q_id,
		"temper_id": t_id,
		"prec_band": int(round(hammer_precision * 100.0)),
	})
	var craft_key := RealmRng.hash_string(craft_key_json)

	var result := {
		"item_id": item_id,
		"craft_key": craft_key,
		"owner_slot": slot,
		"stolen": false,
		"base_id": base_id,
		"material_id": mat_id,
		"station_id": station_id,
		"heat_source_id": hs_id,
		"quench_id": q_id,
		"temper_id": t_id,
		"quench_variant": String(q_row.get("palette_variant", "scaled")),
		"hammer_precision_score": _round_n(hammer_precision, 4),
		"mean_timing_score": _round_n(mean_timing, 4),
		"mean_heat_score": _round_n(mean_heat, 4),
		"working_factor_W": _round_n(working_W, 4),
		"precision": _round_n(precision, 4),
		"grade_counts": grade_counts,
		"strikes_in_window": in_win_count,
		"total_strikes": strikes.size(),
		"reheat_count": int(sess["reheat_count"]),
		"quality_u8": quality_u8,
		"band": band,
		"hardness": _round_n(hardness, 4),
		"edge": _round_n(edge, 4),
		"toughness": _round_n(toughness, 4),
		"brittle": _round_n(brittle, 4),
		"purity": _round_n(purity, 4),
		"dmg_mult": _round_n(dmg_mult, 4),
		"durability_mult": _round_n(dur_mult, 4),
		"light_damage": light_dmg,
		"durability_hits": dur_hits,
		"base_value_cp": value_cp,
		"work_c_lo": float(sess["work_c_lo"]),
		"work_c_hi": float(sess["work_c_hi"]),
		"strikes": strikes.duplicate(true),
		"temp_curve": (sess["temp_curve"] as Array).duplicate(true),
		"history": ["forged:%s" % mat_id, "quenched:%s" % q_id],
	}

	_ensure_slot_lists(slot)
	(completed_forges_by_slot[slot] as Array).append(result)
	forge_sessions_by_slot.erase(slot)
	return {"ok": true, "error": "", "item": result.duplicate(true)}


# ==============================================================================
# 2. COOKING `simple` MODE (POT HEAT & STIR/PULL TIMING)
# ==============================================================================

func start_cook_session(slot: int, spec: Dictionary, tick: int = 0) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not CcData.is_valid_slot(slot) or tick < 0:
		return {"ok": false, "error": "invalid_slot_or_tick"}
	if not (spec is Dictionary) or spec.is_empty():
		return {"ok": false, "error": "empty_cook_spec"}
	if CcData.has_non_finite(spec):
		return {"ok": false, "error": "non_finite_cook_spec"}
	if cook_sessions_by_slot.has(slot):
		return {"ok": false, "error": "cook_session_already_active"}

	var tpl_p := CcData.as_string(spec.get("template_id", "dish.stew"))
	var mth_p := CcData.as_string(spec.get("method_id", "cook.boil"))
	var st_p := CcData.as_string(spec.get("station_id", "st.kitchen"))
	var hs_p := CcData.as_string(spec.get("heat_source_id", "hs.wood_fire"))
	var cul_p := CcData.as_string(spec.get("eater_culture", "hearthfolk"))
	var sk_p := CcData.as_float(spec.get("skill", 50.0))

	if not (bool(tpl_p["ok"]) and bool(mth_p["ok"]) and bool(st_p["ok"]) and bool(hs_p["ok"])
			and bool(cul_p["ok"]) and bool(sk_p["ok"])):
		return {"ok": false, "error": "invalid_cook_spec_types"}

	var tpl_id := String(tpl_p["value"])
	var mth_id := String(mth_p["value"])
	var station_id := String(st_p["value"])
	var hs_id := String(hs_p["value"])
	var culture := String(cul_p["value"])
	var skill := float(sk_p["value"])

	if skill < 0.0 or skill > 100.0:
		return {"ok": false, "error": "skill_out_of_range"}
	if not data.dish_templates.has(tpl_id):
		return {"ok": false, "error": "unknown_dish_template:%s" % tpl_id}
	if not data.cook_methods.has(mth_id):
		return {"ok": false, "error": "unknown_cook_method:%s" % mth_id}
	if not data.stations.has(station_id):
		return {"ok": false, "error": "unknown_station:%s" % station_id}
	if not data.heat_sources.has(hs_id):
		return {"ok": false, "error": "unknown_heat_source:%s" % hs_id}
	if not data.is_station_heat_legal(station_id, hs_id):
		return {"ok": false, "error": "illegal_station_heat_pair:%s+%s" % [station_id, hs_id]}
	if not data.cuisines.has(culture):
		return {"ok": false, "error": "unknown_cuisine_culture:%s" % culture}

	var mth_row: Dictionary = data.cook_methods[mth_id]
	var hc_v: Variant = mth_row.get("heat_c", [95, 100])
	var mth_lo := 95.0
	var mth_hi := 100.0
	if hc_v is Array and (hc_v as Array).size() == 2:
		mth_lo = float((hc_v as Array)[0])
		mth_hi = float((hc_v as Array)[1])

	var sess := {
		"slot": slot,
		"mode": "simple",
		"template_id": tpl_id,
		"method_id": mth_id,
		"station_id": station_id,
		"heat_source_id": hs_id,
		"eater_culture": culture,
		"skill": _round_n(skill, 2),
		"start_tick": tick,
		"ingredients": [],
		"cook_lo_c": mth_lo,
		"cook_hi_c": mth_hi,
		"pot_temp_c": 22.0,
		"peak_pot_c": 22.0,
		"time_s": 0.0,
		"doneness_progress": 0.0,
		"scorch_accum": 0.0,
		"stir_count": 0,
		"last_stir_time_s": 0.0,
		"temp_curve": [{"time_s": 0.0, "temp_c": 22.0, "progress": 0.0, "stage": "underdone", "event": "start"}],
	}

	var init_ings: Variant = spec.get("ingredients", [])
	if not (init_ings is Array):
		return {"ok": false, "error": "invalid_ingredients_list"}
	cook_sessions_by_slot[slot] = sess
	for item_v: Variant in (init_ings as Array):
		var iid := ""
		var sh := 0.25
		if item_v is String or item_v is StringName:
			iid = String(item_v)
		elif item_v is Dictionary:
			var id_p := CcData.as_string((item_v as Dictionary).get("id", (item_v as Dictionary).get("ingredient", "")))
			var sh_p := CcData.as_float((item_v as Dictionary).get("share", 0.25))
			if not (bool(id_p["ok"]) and bool(sh_p["ok"])):
				cook_sessions_by_slot.erase(slot)
				return {"ok": false, "error": "invalid_ingredient_entry"}
			iid = String(id_p["value"])
			sh = float(sh_p["value"])
		else:
			cook_sessions_by_slot.erase(slot)
			return {"ok": false, "error": "invalid_ingredient_entry"}
		var add_r := add_cook_ingredient(slot, iid, sh)
		if not bool(add_r["ok"]):
			cook_sessions_by_slot.erase(slot)
			return add_r

	_ensure_slot_lists(slot)
	return {"ok": true, "error": "", "session": (cook_sessions_by_slot[slot] as Dictionary).duplicate(true)}


func add_cook_ingredient(slot: int, ingredient_id: String, share: float = 0.25) -> Dictionary:
	if not cook_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_cook_session"}
	if not is_finite(share) or share <= 0.0 or share > 1.0:
		return {"ok": false, "error": "invalid_ingredient_share"}
	var rounded_share := _round_n(share, 4)
	if rounded_share <= 0.0:
		return {"ok": false, "error": "invalid_ingredient_share"}
	if not data.ingredients.has(ingredient_id):
		return {"ok": false, "error": "unknown_ingredient:%s" % ingredient_id}
	var sess: Dictionary = cook_sessions_by_slot[slot]
	var ings: Array = sess["ingredients"]
	if ings.size() >= 5:
		return {"ok": false, "error": "too_many_ingredients"}
	for existing: Variant in ings:
		if String((existing as Dictionary)["id"]) == ingredient_id:
			return {"ok": false, "error": "duplicate_ingredient:%s" % ingredient_id}
	ings.append({"id": ingredient_id, "share": rounded_share})
	var irow: Dictionary = data.ingredients[ingredient_id]
	var cw: Variant = irow.get("cook_window_c", null)
	if cw is Array and (cw as Array).size() == 2:
		sess["cook_lo_c"] = maxf(float(sess["cook_lo_c"]), float((cw as Array)[0]) * 0.90)
		sess["cook_hi_c"] = maxf(float(sess["cook_hi_c"]), float(sess["cook_lo_c"]) + 10.0)
	return {"ok": true, "error": "", "count": ings.size()}


func get_cook_session(slot: int) -> Dictionary:
	if not cook_sessions_by_slot.has(slot):
		return {}
	return (cook_sessions_by_slot[slot] as Dictionary).duplicate(true)


static func _cook_stage_of(pot_temp_c: float, cook_lo_c: float, progress: float, scorch: float) -> String:
	if scorch >= 0.85 or progress > 1.22:
		return "burnt"
	if pot_temp_c < cook_lo_c * 0.92 or progress < 0.55:
		return "underdone"
	if progress <= 1.00 and scorch < 0.55:
		return "done"
	return "overdone"


func step_cook(slot: int, dt_s: float, heat_level: float = 0.72) -> Dictionary:
	if not cook_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_cook_session"}
	if not is_finite(dt_s) or dt_s <= 0.0 or dt_s > 600.0:
		return {"ok": false, "error": "invalid_dt_s"}
	if not is_finite(heat_level) or heat_level < 0.0 or heat_level > 1.0:
		return {"ok": false, "error": "invalid_heat_level"}

	var sess: Dictionary = cook_sessions_by_slot[slot]
	var lo := float(sess["cook_lo_c"])
	var hi := float(sess["cook_hi_c"])
	var over_surge := maxf(0.0, heat_level - 0.75) * 180.0
	var target_c := lo * clampf(heat_level / 0.55, 0.25, 1.0) + (hi - lo) * clampf((heat_level - 0.45) / 0.30, 0.0, 1.0) + over_surge
	var temp := float(sess["pot_temp_c"])
	temp = temp + (target_c - temp) * (1.0 - exp(-0.22 * dt_s))
	temp = _round_n(clampf(temp, 20.0, 420.0), 2)
	sess["pot_temp_c"] = temp
	sess["peak_pot_c"] = _round_n(maxf(float(sess["peak_pot_c"]), temp), 2)
	sess["time_s"] = _round_n(float(sess["time_s"]) + dt_s, 3)

	var prog := float(sess["doneness_progress"])
	if temp >= lo * 0.75:
		var temp_ratio := clampf((temp - lo * 0.65) / maxf(25.0, hi - lo * 0.65), 0.20, 2.2)
		prog += (dt_s / 18.0) * temp_ratio
	sess["doneness_progress"] = _round_n(prog, 4)

	var scorch := float(sess["scorch_accum"])
	var unstirred_s := float(sess["time_s"]) - float(sess["last_stir_time_s"])
	if temp > hi * 1.12:
		scorch += (dt_s / 14.0) * ((temp - hi * 1.12) / 30.0)
	if prog > 0.92 and unstirred_s > 6.0:
		scorch += (dt_s / 16.0)
	sess["scorch_accum"] = _round_n(clampf(scorch, 0.0, 2.0), 4)

	var stage := _cook_stage_of(temp, lo, prog, float(sess["scorch_accum"]))
	(sess["temp_curve"] as Array).append({
		"time_s": sess["time_s"],
		"temp_c": temp,
		"progress": sess["doneness_progress"],
		"stage": stage,
		"event": "cook",
	})
	return {
		"ok": true,
		"error": "",
		"pot_temp_c": temp,
		"doneness_progress": sess["doneness_progress"],
		"scorch_accum": sess["scorch_accum"],
		"stage": stage,
		"time_s": sess["time_s"],
	}


func stir_pot(slot: int) -> Dictionary:
	if not cook_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_cook_session"}
	var sess: Dictionary = cook_sessions_by_slot[slot]
	sess["stir_count"] = int(sess["stir_count"]) + 1
	sess["last_stir_time_s"] = float(sess["time_s"])
	sess["scorch_accum"] = _round_n(maxf(0.0, float(sess["scorch_accum"]) - 0.30), 4)
	sess["pot_temp_c"] = _round_n(maxf(25.0, float(sess["pot_temp_c"]) - 4.0), 2)
	var stage := _cook_stage_of(float(sess["pot_temp_c"]), float(sess["cook_lo_c"]), float(sess["doneness_progress"]), float(sess["scorch_accum"]))
	(sess["temp_curve"] as Array).append({
		"time_s": sess["time_s"],
		"temp_c": sess["pot_temp_c"],
		"progress": sess["doneness_progress"],
		"stage": stage,
		"event": "stir",
	})
	return {"ok": true, "error": "", "stir_count": int(sess["stir_count"]), "scorch_accum": float(sess["scorch_accum"]), "stage": stage}


## Computes closed-form spoilage freshness (cooking.json) without per-tick updates.
func compute_spoilage(spoil_days: float, elapsed_days: float, ambient_c: float = 20.0, container_id: String = "open") -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not is_finite(spoil_days) or spoil_days <= 0.0:
		return {"ok": false, "error": "invalid_spoil_days"}
	if not is_finite(elapsed_days) or elapsed_days < 0.0:
		return {"ok": false, "error": "invalid_elapsed_days"}
	if not is_finite(ambient_c) or ambient_c < -100.0 or ambient_c > 200.0:
		return {"ok": false, "error": "invalid_ambient_c"}
	var cm_map: Dictionary = data.spoilage_cfg.get("container_mult", {})
	if not cm_map.has(container_id):
		return {"ok": false, "error": "unknown_container:%s" % container_id}
	var eff_ambient := ambient_c
	if container_id == "cellar":
		eff_ambient = 10.0
	elif container_id == "ice_house":
		eff_ambient = 0.0
	var temp_mult := maxf(0.1, 1.0 + 0.07 * (eff_ambient - 10.0))
	var cont_mult := float(cm_map[container_id])
	var rate := (255.0 / maxf(0.5, spoil_days)) * temp_mult * cont_mult
	var fresh_u8 := clampi(int(round(255.0 - rate * maxf(0.0, elapsed_days))), 0, 255)
	var frac := float(fresh_u8) / 255.0
	var st := "spoiled"
	if frac >= 0.75:
		st = "fresh"
	elif frac >= 0.50:
		st = "stale"
	elif frac >= 0.25:
		st = "turning"
	return {"ok": true, "freshness_u8": fresh_u8, "freshness_frac": _round_n(frac, 4), "state": st}


func pull_dish(slot: int, ambient_c: float = 20.0, container_id: String = "open") -> Dictionary:
	if not cook_sessions_by_slot.has(slot):
		return {"ok": false, "error": "no_active_cook_session"}
	if not is_finite(ambient_c) or ambient_c < -100.0 or ambient_c > 200.0:
		return {"ok": false, "error": "invalid_ambient_c"}
	var cm_map: Dictionary = data.spoilage_cfg.get("container_mult", {})
	if not cm_map.has(container_id):
		return {"ok": false, "error": "unknown_container:%s" % container_id}

	var sess: Dictionary = cook_sessions_by_slot[slot]
	var ings: Array = sess["ingredients"]
	if ings.is_empty():
		return {"ok": false, "error": "no_ingredients_in_pot"}

	var tpl_row: Dictionary = data.dish_templates[String(sess["template_id"])]
	var mth_row: Dictionary = data.cook_methods[String(sess["method_id"])]
	var st_row: Dictionary = data.stations[String(sess["station_id"])]
	var effects: Dictionary = mth_row.get("effects", {})

	var total_share := 0.0
	for it: Variant in ings:
		total_share += float((it as Dictionary)["share"])
	if total_share <= 0.0:
		return {"ok": false, "error": "invalid_ingredient_shares"}

	var flavours := {}
	for ax: String in FLAVOUR_AXES:
		flavours[ax] = 0.0
	var nutrition := 0.0
	var fat := 0.0
	var moisture := 0.0
	var max_tox := 0.0
	var min_spoil := 9999.0
	var ess_raw := {}
	var ing_ids: Array[String] = []
	var has_spice_hot := false
	var has_soothing_ing := false

	for it_v: Variant in ings:
		var it: Dictionary = it_v
		var iid := String(it["id"])
		ing_ids.append(iid)
		var sh := float(it["share"]) / total_share
		var irow: Dictionary = data.ingredients[iid]
		var fblk: Dictionary = irow.get("food", {})
		for ax: String in FLAVOUR_AXES:
			flavours[ax] = float(flavours[ax]) + sh * float(fblk.get(ax, 0.0))
		nutrition += sh * float(fblk.get("nutrition", 0.4))
		fat += sh * float(fblk.get("fat", 0.0))
		moisture += sh * float(fblk.get("moisture", 0.2))
		max_tox = maxf(max_tox, float(fblk.get("toxicity", 0.0)))
		min_spoil = minf(min_spoil, float(irow.get("spoil_days", 5.0)))
		var iess: Variant = irow.get("essence", {})
		if iess is Dictionary:
			for ek: Variant in (iess as Dictionary).keys():
				var eks := String(ek)
				ess_raw[eks] = float(ess_raw.get(eks, 0.0)) + sh * float((iess as Dictionary)[ek])
		if iid == "spice.hot" and sh >= 0.125:
			has_spice_hot = true
		if iid in ["honey", "milk", "herb.mild"]:
			has_soothing_ing = true

	for ax: String in FLAVOUR_AXES:
		if effects.has(ax):
			flavours[ax] = clampf(float(flavours[ax]) + float(effects[ax]), 0.0, 1.0)
	if effects.has("flavour_blend"):
		var bf := float(effects["flavour_blend"])
		var fmean := 0.0
		for ax: String in FLAVOUR_AXES:
			fmean += float(flavours[ax])
		fmean /= float(FLAVOUR_AXES.size())
		for ax: String in FLAVOUR_AXES:
			flavours[ax] = float(flavours[ax]) + (fmean - float(flavours[ax])) * bf
	if String(sess["method_id"]) == "cook.smoke":
		var sf_map: Dictionary = mth_row.get("smoke_flavours", {})
		var hs_f: Dictionary = sf_map.get(String(sess["heat_source_id"]), {})
		for fk: Variant in hs_f.keys():
			var fks := String(fk)
			if flavours.has(fks):
				flavours[fks] = clampf(float(flavours[fks]) + float(hs_f[fk]), 0.0, 1.0)

	var doneness := _cook_stage_of(float(sess["pot_temp_c"]), float(sess["cook_lo_c"]), float(sess["doneness_progress"]), float(sess["scorch_accum"]))
	var tox_x := float(effects.get("toxicity_x", 0.2))
	var toxicity := max_tox
	var doneness_score := 0.0
	var char_flag := false
	match doneness:
		"underdone":
			toxicity = max_tox
			doneness_score = 0.25
		"done":
			toxicity = max_tox * tox_x
			doneness_score = 1.00
		"overdone":
			toxicity = max_tox * tox_x
			flavours["savoury"] = maxf(0.0, float(flavours["savoury"]) - 0.20)
			moisture = maxf(0.0, moisture - 0.20)
			doneness_score = 0.65
		"burnt":
			toxicity = max_tox * tox_x + 0.12
			nutrition *= 0.50
			flavours["bitter"] = clampf(float(flavours["bitter"]) + 0.40, 0.0, 1.0)
			doneness_score = 0.10
			char_flag = true

	var extract := float(effects.get("essence_extract", 0.4))
	var essence := {}
	for ek: Variant in ess_raw.keys():
		essence[String(ek)] = _round_n(_essence_soft(float(ess_raw[ek]) * extract), 4)

	var target_arr: Array = (data.cuisines[String(sess["eater_culture"])] as Dictionary).get("target", [0.3, 0.3, 0.1, 0.15, 0.5, 0.1])
	var dist_sq := 0.0
	for i in FLAVOUR_AXES.size():
		var d := float(flavours[FLAVOUR_AXES[i]]) - float(target_arr[i])
		dist_sq += d * d
	var harmony := clampf(1.0 - sqrt(dist_sq) / sqrt(6.0), 0.0, 1.0)

	var stir_bonus := minf(0.15, float(int(sess["stir_count"])) * 0.06)
	var prec := clampf(0.55 * (float(sess["skill"]) / 100.0) + 0.30 * doneness_score + stir_bonus, 0.0, 1.0)
	var st_score := float(st_row.get("score", 0.5))
	var q01 := clampf(0.35 * harmony + 0.20 * doneness_score + 0.20 * prec + 0.15 * 1.0 + 0.10 * st_score, 0.0, 1.0)
	if doneness == "burnt":
		q01 = minf(q01, 0.24)
	elif doneness == "underdone":
		q01 = minf(q01, 0.38)
	var quality_u8 := clampi(int(round(255.0 * q01)), 0, 255)
	var band := data.quality_band_of(quality_u8)

	var buffs: Array[Dictionary] = []
	if doneness == "done" or doneness == "overdone":
		var bmult := 1.0 if doneness == "done" else 0.5
		if nutrition >= 0.30:
			buffs.append({
				"id": "buff.fed",
				"slot": "meal",
				"minutes": int(360 * bmult),
				"stamina_regen_mult": _round_n(1.0 + 0.15 * q01 * bmult, 3),
			})
		var heat_e := float(essence.get("heat", 0.0))
		if heat_e >= 0.15 or has_spice_hot or (String(sess["template_id"]) == "dish.stew" and float(sess["pot_temp_c"]) >= 85.0):
			buffs.append({
				"id": "buff.warming",
				"slot": "meal",
				"minutes": int(240 * bmult),
				"cold_offset_c": _round_n((10.0 + 30.0 * heat_e) * bmult, 1),
			})
		if nutrition >= 0.55 and fat >= 0.25:
			buffs.append({
				"id": "buff.hearty",
				"slot": "meal",
				"minutes": int(480 * bmult),
				"max_stamina_bonus_pct": _round_n(10.0 * q01 * bmult, 1),
			})
		if float(essence.get("earth", 0.0)) >= 0.15:
			buffs.append({
				"id": "buff.fortified",
				"slot": "meal",
				"minutes": int(240 * bmult),
				"poise_bonus_pct": _round_n(10.0 * q01 * bmult, 1),
			})
		if has_soothing_ing:
			buffs.append({
				"id": "buff.soothing",
				"slot": "meal",
				"minutes": int(360 * bmult),
			})

	var keeps_days := float(tpl_row.get("keeps_days", 2.0))
	var spoil_x := float(effects.get("spoil_x", 1.0))
	var spoil_days := _round_n(maxf(0.5, minf(keeps_days, min_spoil) / maxf(0.1, spoil_x)), 1)
	var spoil_after_2d := compute_spoilage(spoil_days, 2.0, ambient_c, container_id)

	for ax: String in FLAVOUR_AXES:
		flavours[ax] = _round_n(float(flavours[ax]), 4)

	var item_id := _alloc_item_id(slot, "cook:%s" % String(sess["template_id"]))
	var dish := {
		"item_id": item_id,
		"owner_slot": slot,
		"template_id": String(sess["template_id"]),
		"method_id": String(sess["method_id"]),
		"station_id": String(sess["station_id"]),
		"heat_source_id": String(sess["heat_source_id"]),
		"eater_culture": String(sess["eater_culture"]),
		"ingredients": ing_ids,
		"doneness": doneness,
		"charred": char_flag,
		"pot_temp_c": float(sess["pot_temp_c"]),
		"peak_pot_c": float(sess["peak_pot_c"]),
		"doneness_progress": float(sess["doneness_progress"]),
		"stir_count": int(sess["stir_count"]),
		"nutrition": _round_n(nutrition, 4),
		"fat": _round_n(fat, 4),
		"toxicity": _round_n(toxicity, 4),
		"harmony": _round_n(harmony, 4),
		"quality_u8": quality_u8,
		"band": band,
		"flavours": flavours,
		"essence": essence,
		"buffs": buffs,
		"spoil_days": spoil_days,
		"freshness_after_2d": spoil_after_2d,
		"temp_curve": (sess["temp_curve"] as Array).duplicate(true),
	}

	_ensure_slot_lists(slot)
	(completed_cooks_by_slot[slot] as Array).append(dish)
	cook_sessions_by_slot.erase(slot)
	return {"ok": true, "error": "", "dish": dish.duplicate(true)}


# ==============================================================================
# 3. SERIALISATION (LDGR SLOT SECTIONS & FULL SNAPSHOTS) & SHA-256 HASHING
# ==============================================================================

func known_slots() -> Array[int]:
	var seen: Dictionary = {}
	for m: Dictionary in [forge_sessions_by_slot, cook_sessions_by_slot, completed_forges_by_slot, completed_cooks_by_slot, craft_serial_by_slot, item_seq_by_slot]:
		for k: Variant in m.keys():
			seen[int(k)] = true
	var out: Array[int] = []
	for k: Variant in seen.keys():
		out.append(int(k))
	out.sort()
	return out


## Per-slot LDGR section dict (pure slot scope, lossless plain int64 via $i64).
func to_dict(slot: int) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {}
	var fs: Variant = (forge_sessions_by_slot[slot] as Dictionary).duplicate(true) if forge_sessions_by_slot.has(slot) else null
	var cs: Variant = (cook_sessions_by_slot[slot] as Dictionary).duplicate(true) if cook_sessions_by_slot.has(slot) else null
	var cf: Array = (completed_forges_by_slot.get(slot, []) as Array).duplicate(true)
	var cc: Array = (completed_cooks_by_slot.get(slot, []) as Array).duplicate(true)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"slot": slot,
		"forge_session": fs,
		"cook_session": cs,
		"completed_forges": cf,
		"completed_cooks": cc,
		"craft_serial": int(craft_serial_by_slot.get(slot, 0)),
		"next_item_seq": int(item_seq_by_slot.get(slot, 1)),
	}


func slot_hash(slot: int) -> String:
	if not CcData.is_valid_slot(slot):
		return ""
	return RealmRng.hash_variant(to_dict(slot))


func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for s: int in known_slots():
		slots_out[str(s)] = to_dict(s)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"slots": slots_out,
	}


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


static func _validate_forge_session_dict(p_data: CcData, expected_slot: int, d: Dictionary) -> bool:
	var sl_p := CcData.as_int(d.get("slot", -1))
	var mat_p := CcData.as_string(d.get("material_id", ""))
	var base_p := CcData.as_string(d.get("base_id", ""))
	var st_p := CcData.as_string(d.get("station_id", ""))
	var hs_p := CcData.as_string(d.get("heat_source_id", ""))
	var q_p := CcData.as_string(d.get("quench_id", ""))
	var t_p := CcData.as_string(d.get("temper_id", ""))
	var bel_p := CcData.as_bool(d.get("bellows", null))
	var sk_p := CcData.as_float(d.get("skill", -1.0))
	var tq_p := CcData.as_float(d.get("tool_q", -1.0))
	var vk_p := CcData.as_float(d.get("variance_knob", -1.0))
	var ts_p := CcData.as_int(d.get("target_strikes", 0))
	var wlo_p := CcData.as_float(d.get("work_c_lo", -1.0))
	var whi_p := CcData.as_float(d.get("work_c_hi", -1.0))
	var opt_p := CcData.as_float(d.get("optimal_c", -1.0))
	var smax_p := CcData.as_float(d.get("source_max_c", -1.0))
	var bt_p := CcData.as_float(d.get("billet_temp_c", -1.0))
	var pt_p := CcData.as_float(d.get("peak_temp_c", -1.0))
	var tm_p := CcData.as_float(d.get("time_s", -1.0))
	var gph_p := CcData.as_float(d.get("gauge_phase", -1.0))
	var gpo_p := CcData.as_float(d.get("gauge_pos", -1.0))
	var gsp_p := CcData.as_float(d.get("gauge_speed", 0.0))
	var ph_p := CcData.as_string(d.get("phase", ""))
	var rh_p := CcData.as_int(d.get("reheat_count", -1))
	var tk_p := CcData.as_int(d.get("start_tick", 0))
	if not (bool(sl_p["ok"]) and bool(mat_p["ok"]) and bool(base_p["ok"]) and bool(st_p["ok"]) and bool(hs_p["ok"])
			and bool(q_p["ok"]) and bool(t_p["ok"]) and bool(bel_p["ok"]) and bool(sk_p["ok"]) and bool(tq_p["ok"])
			and bool(vk_p["ok"]) and bool(ts_p["ok"]) and bool(wlo_p["ok"]) and bool(whi_p["ok"]) and bool(opt_p["ok"])
			and bool(smax_p["ok"]) and bool(bt_p["ok"]) and bool(pt_p["ok"]) and bool(tm_p["ok"]) and bool(gph_p["ok"])
			and bool(gpo_p["ok"]) and bool(gsp_p["ok"]) and bool(ph_p["ok"]) and bool(rh_p["ok"]) and bool(tk_p["ok"])):
		return false
	if int(sl_p["value"]) != expected_slot or int(tk_p["value"]) < 0:
		return false
	var mat_id := String(mat_p["value"])
	if not p_data.materials.has(mat_id) or String((p_data.materials[mat_id] as Dictionary).get("kind", "")) != "metal":
		return false
	if not p_data.weapons.has(String(base_p["value"])):
		return false
	if not p_data.is_station_heat_legal(String(st_p["value"]), String(hs_p["value"])):
		return false
	if not p_data.quench_media.has(String(q_p["value"])) or not p_data.tempers.has(String(t_p["value"])):
		return false
	if float(sk_p["value"]) < 0.0 or float(sk_p["value"]) > 100.0 or float(tq_p["value"]) < 0.0 or float(tq_p["value"]) > 1.0:
		return false
	if float(vk_p["value"]) < 0.0 or float(vk_p["value"]) > 2.0 or int(ts_p["value"]) < 1 or int(ts_p["value"]) > 12:
		return false
	if float(wlo_p["value"]) <= 0.0 or float(whi_p["value"]) < float(wlo_p["value"]) or float(smax_p["value"]) <= 0.0:
		return false
	if float(bt_p["value"]) < 0.0 or float(pt_p["value"]) < 0.0 or float(tm_p["value"]) < 0.0:
		return false
	if float(gpo_p["value"]) < 0.0 or float(gpo_p["value"]) > 1.0 or float(gsp_p["value"]) <= 0.0 or int(rh_p["value"]) < 0:
		return false
	if not (String(ph_p["value"]) in ["heating", "reheating", "forging", "quenched"]):
		return false
	var st_arr: Variant = d.get("strikes", null)
	var tc_arr: Variant = d.get("temp_curve", null)
	if not (st_arr is Array) or not (tc_arr is Array):
		return false
	for sv: Variant in (st_arr as Array):
		if not (sv is Dictionary):
			return false
		var sd: Dictionary = sv
		var sp_p := CcData.as_float(sd.get("strike_precision", -1.0))
		var st_ts := CcData.as_float(sd.get("timing_score", -1.0))
		var st_hs := CcData.as_float(sd.get("heat_score", -1.0))
		var st_cp := CcData.as_float(sd.get("cold_work_penalty", -1.0))
		var st_bp := CcData.as_float(sd.get("burn_penalty", -1.0))
		var st_gr := CcData.as_string(sd.get("grade", ""))
		var st_iw := CcData.as_bool(sd.get("in_heat_window", null))
		if not (bool(sp_p["ok"]) and bool(st_ts["ok"]) and bool(st_hs["ok"]) and bool(st_cp["ok"]) and bool(st_bp["ok"]) and bool(st_gr["ok"]) and bool(st_iw["ok"])):
			return false
	for tv: Variant in (tc_arr as Array):
		if not (tv is Dictionary):
			return false
	return true


static func _validate_cook_session_dict(p_data: CcData, expected_slot: int, d: Dictionary) -> bool:
	var sl_p := CcData.as_int(d.get("slot", -1))
	var tpl_p := CcData.as_string(d.get("template_id", ""))
	var mth_p := CcData.as_string(d.get("method_id", ""))
	var st_p := CcData.as_string(d.get("station_id", ""))
	var hs_p := CcData.as_string(d.get("heat_source_id", ""))
	var cul_p := CcData.as_string(d.get("eater_culture", ""))
	var sk_p := CcData.as_float(d.get("skill", -1.0))
	var clo_p := CcData.as_float(d.get("cook_lo_c", -1.0))
	var chi_p := CcData.as_float(d.get("cook_hi_c", -1.0))
	var pt_p := CcData.as_float(d.get("pot_temp_c", -1.0))
	var pk_p := CcData.as_float(d.get("peak_pot_c", -1.0))
	var tm_p := CcData.as_float(d.get("time_s", -1.0))
	var dp_p := CcData.as_float(d.get("doneness_progress", -1.0))
	var sc_p := CcData.as_float(d.get("scorch_accum", -1.0))
	var sr_p := CcData.as_int(d.get("stir_count", -1))
	var ls_p := CcData.as_float(d.get("last_stir_time_s", -1.0))
	var tk_p := CcData.as_int(d.get("start_tick", 0))
	if not (bool(sl_p["ok"]) and bool(tpl_p["ok"]) and bool(mth_p["ok"]) and bool(st_p["ok"]) and bool(hs_p["ok"])
			and bool(cul_p["ok"]) and bool(sk_p["ok"]) and bool(clo_p["ok"]) and bool(chi_p["ok"]) and bool(pt_p["ok"])
			and bool(pk_p["ok"]) and bool(tm_p["ok"]) and bool(dp_p["ok"]) and bool(sc_p["ok"]) and bool(sr_p["ok"])
			and bool(ls_p["ok"]) and bool(tk_p["ok"])):
		return false
	if int(sl_p["value"]) != expected_slot or int(tk_p["value"]) < 0:
		return false
	if not p_data.dish_templates.has(String(tpl_p["value"])) or not p_data.cook_methods.has(String(mth_p["value"])):
		return false
	if not p_data.is_station_heat_legal(String(st_p["value"]), String(hs_p["value"])):
		return false
	if not p_data.cuisines.has(String(cul_p["value"])):
		return false
	if float(sk_p["value"]) < 0.0 or float(sk_p["value"]) > 100.0 or float(clo_p["value"]) < 0.0 or float(chi_p["value"]) < float(clo_p["value"]):
		return false
	if float(pt_p["value"]) < 0.0 or float(pk_p["value"]) < 0.0 or float(tm_p["value"]) < 0.0 or float(dp_p["value"]) < 0.0 or float(sc_p["value"]) < 0.0 or int(sr_p["value"]) < 0 or float(ls_p["value"]) < 0.0:
		return false
	var ings_v: Variant = d.get("ingredients", null)
	var tc_v: Variant = d.get("temp_curve", null)
	if not (ings_v is Array) or not (tc_v is Array):
		return false
	for iv: Variant in (ings_v as Array):
		if not (iv is Dictionary):
			return false
		var id_p := CcData.as_string((iv as Dictionary).get("id", ""))
		var sh_p := CcData.as_float((iv as Dictionary).get("share", 0.0))
		if not (bool(id_p["ok"]) and bool(sh_p["ok"])) or not p_data.ingredients.has(String(id_p["value"])) or float(sh_p["value"]) <= 0.0 or float(sh_p["value"]) > 1.0:
			return false
	for tv: Variant in (tc_v as Array):
		if not (tv is Dictionary):
			return false
	return true


## Restores a single slot's LDGR section atomically (GameSession LDGR protocol).
func from_dict(slot: int, d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not CcData.is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot:%d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "ldgr_slot_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_craft_slot"}

	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_craft_schema_version"}
	var seed_p := CcData.as_int(src.get("world_seed", world_seed))
	if not bool(seed_p["ok"]):
		return {"ok": false, "error": "invalid_craft_world_seed"}
	var sl_p := CcData.as_int(src.get("slot", slot))
	if not bool(sl_p["ok"]) or int(sl_p["value"]) != slot:
		return {"ok": false, "error": "mismatched_craft_slot"}
	var ser_p := CcData.as_int(src.get("craft_serial", 0))
	var seq_p := CcData.as_int(src.get("next_item_seq", 1))
	if not (bool(ser_p["ok"]) and bool(seq_p["ok"])) or int(ser_p["value"]) < 0 or int(seq_p["value"]) < 1:
		return {"ok": false, "error": "invalid_craft_counters"}

	var fs_v: Variant = src.get("forge_session", null)
	if fs_v != null:
		if not (fs_v is Dictionary) or not _validate_forge_session_dict(data, slot, fs_v as Dictionary):
			return {"ok": false, "error": "invalid_forge_session_dict"}

	var cs_v: Variant = src.get("cook_session", null)
	if cs_v != null:
		if not (cs_v is Dictionary) or not _validate_cook_session_dict(data, slot, cs_v as Dictionary):
			return {"ok": false, "error": "invalid_cook_session_dict"}

	var cf_v: Variant = src.get("completed_forges", [])
	if not (cf_v is Array):
		return {"ok": false, "error": "invalid_completed_forges_array"}
	var clean_cf: Array = []
	for it_v: Variant in (cf_v as Array):
		if not (it_v is Dictionary):
			return {"ok": false, "error": "invalid_forged_item"}
		var item_d: Dictionary = (it_v as Dictionary).duplicate(true)
		var id_p := CcData.as_int(item_d.get("item_id", null))
		var ck_p := CcData.as_int(item_d.get("craft_key", null))
		var ow_p := CcData.as_int(item_d.get("owner_slot", -1))
		var qu_p := CcData.as_int(item_d.get("quality_u8", -1))
		var mt_p := CcData.as_string(item_d.get("material_id", ""))
		if not (bool(id_p["ok"]) and bool(ck_p["ok"]) and bool(ow_p["ok"]) and bool(qu_p["ok"]) and bool(mt_p["ok"])):
			return {"ok": false, "error": "invalid_forged_item_fields"}
		if int(ow_p["value"]) != slot or int(qu_p["value"]) < 0 or int(qu_p["value"]) > 255 or not data.materials.has(String(mt_p["value"])):
			return {"ok": false, "error": "invalid_forged_item_values"}
		item_d["item_id"] = int(id_p["value"])
		item_d["craft_key"] = int(ck_p["value"])
		clean_cf.append(item_d)

	var cc_v: Variant = src.get("completed_cooks", [])
	if not (cc_v is Array):
		return {"ok": false, "error": "invalid_completed_cooks_array"}
	var clean_cc: Array = []
	for it_v: Variant in (cc_v as Array):
		if not (it_v is Dictionary):
			return {"ok": false, "error": "invalid_cooked_dish"}
		var dish_d: Dictionary = (it_v as Dictionary).duplicate(true)
		var id_p := CcData.as_int(dish_d.get("item_id", null))
		var ow_p := CcData.as_int(dish_d.get("owner_slot", -1))
		var qu_p := CcData.as_int(dish_d.get("quality_u8", -1))
		var tp_p := CcData.as_string(dish_d.get("template_id", ""))
		if not (bool(id_p["ok"]) and bool(ow_p["ok"]) and bool(qu_p["ok"]) and bool(tp_p["ok"])):
			return {"ok": false, "error": "invalid_cooked_dish_fields"}
		if int(ow_p["value"]) != slot or int(qu_p["value"]) < 0 or int(qu_p["value"]) > 255 or not data.dish_templates.has(String(tp_p["value"])):
			return {"ok": false, "error": "invalid_cooked_dish_values"}
		dish_d["item_id"] = int(id_p["value"])
		clean_cc.append(dish_d)

	world_seed = int(seed_p["value"])
	if fs_v != null:
		forge_sessions_by_slot[slot] = (fs_v as Dictionary).duplicate(true)
	else:
		forge_sessions_by_slot.erase(slot)
	if cs_v != null:
		cook_sessions_by_slot[slot] = (cs_v as Dictionary).duplicate(true)
	else:
		cook_sessions_by_slot.erase(slot)
	completed_forges_by_slot[slot] = clean_cf
	completed_cooks_by_slot[slot] = clean_cc
	craft_serial_by_slot[slot] = int(ser_p["value"])
	item_seq_by_slot[slot] = int(seq_p["value"])
	return {"ok": true, "error": ""}


## Builds a canonical SaveGame sectioned LDGR chunk (sections 0..254 per-slot).
func to_ldgr_chunk(slot_list: Array = []) -> Dictionary:
	var use_slots: Array[int] = []
	if slot_list.is_empty():
		use_slots = known_slots()
	else:
		for sv: Variant in slot_list:
			var si := int(sv)
			if CcData.is_valid_slot(si) and not use_slots.has(si):
				use_slots.append(si)
		use_slots.sort()
	var sections: Array = []
	for s: int in use_slots:
		sections.append(SaveGame.slot_section(s, to_dict(s), SCHEMA_VERSION))
	return SaveGame.make_sectioned_chunk("LDGR", sections)


## Atomically restores SimpleCraftSim from a decoded SaveGame LDGR chunk.
func from_ldgr_chunk(chunk: Dictionary) -> Dictionary:
	if not (chunk is Dictionary) or String(chunk.get("tag", "")) != "LDGR":
		return {"ok": false, "error": "expected_ldgr_chunk"}
	var dsecs: Dictionary = chunk.get("decoded_sections", {})
	var staged := SimpleCraftSim.new(data, world_seed)
	var skeys: Array[int] = []
	for sk: Variant in dsecs.keys():
		if not CcData.is_canonical_slot_key(sk):
			return {"ok": false, "error": "invalid_ldgr_slot_key:%s" % str(sk)}
		skeys.append(String(sk).to_int())
	skeys.sort()
	var seen_seed := false
	var expected_seed := world_seed
	for s: int in skeys:
		var lr := staged.from_dict(s, dsecs[str(s)])
		if not bool(lr["ok"]):
			return lr
		if not seen_seed:
			expected_seed = staged.world_seed
			seen_seed = true
		elif staged.world_seed != expected_seed:
			return {"ok": false, "error": "ldgr_slot_seed_mismatch"}
	world_seed = staged.world_seed
	forge_sessions_by_slot = staged.forge_sessions_by_slot
	cook_sessions_by_slot = staged.cook_sessions_by_slot
	completed_forges_by_slot = staged.completed_forges_by_slot
	completed_cooks_by_slot = staged.completed_cooks_by_slot
	craft_serial_by_slot = staged.craft_serial_by_slot
	item_seq_by_slot = staged.item_seq_by_slot
	return {"ok": true, "error": ""}


func from_save_dict(d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not (d is Dictionary):
		return {"ok": false, "error": "craft_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_craft_state"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_craft_schema_version"}
	var seed_p := CcData.as_int(src.get("world_seed", null))
	if not bool(seed_p["ok"]):
		return {"ok": false, "error": "invalid_craft_seed"}
	var slots_v: Variant = src.get("slots", null)
	if not (slots_v is Dictionary):
		return {"ok": false, "error": "invalid_craft_slots"}

	var root_seed := int(seed_p["value"])
	var staged := SimpleCraftSim.new(data, root_seed)
	var skeys: Array[int] = []
	for sk: Variant in (slots_v as Dictionary).keys():
		if not CcData.is_canonical_slot_key(sk):
			return {"ok": false, "error": "invalid_craft_slot_key"}
		skeys.append(String(sk).to_int())
	skeys.sort()
	for s: int in skeys:
		var lr := staged.from_dict(s, (slots_v as Dictionary)[str(s)])
		if not bool(lr["ok"]):
			return lr
		if staged.world_seed != root_seed:
			return {"ok": false, "error": "craft_slot_seed_mismatch"}

	world_seed = staged.world_seed
	forge_sessions_by_slot = staged.forge_sessions_by_slot
	cook_sessions_by_slot = staged.cook_sessions_by_slot
	completed_forges_by_slot = staged.completed_forges_by_slot
	completed_cooks_by_slot = staged.completed_cooks_by_slot
	craft_serial_by_slot = staged.craft_serial_by_slot
	item_seq_by_slot = staged.item_seq_by_slot
	return {"ok": true, "error": ""}


static func load_save_dict(p_data: CcData, d: Variant) -> Dictionary:
	var sim := SimpleCraftSim.new(p_data, 0)
	var res := sim.from_save_dict(d)
	if not bool(res["ok"]):
		return {"ok": false, "error": String(res["error"]), "sim": null}
	return {"ok": true, "error": "", "sim": sim}
