class_name M9AlchemyForge
extends RefCounted
## M9 Alchemy Brewing, Exotic Heat Sources/Forges & Standard/Deep Crafting Engine (native in `game/`).
## Integrates natively with canonical `CraftingData`, `CraftProfile`, `ItemLedger`, `ItemModel`,
## `CommandOps`, `DataRoot`, and `RealmRng` (ZERO hardcoded per-item stat tables!).
##
## Features:
##   - Alchemy brewing: canonical reagents/herbs/monster parts -> extracts, decoctions, thrown flasks/bombs,
##     weapon/armour oils & calcined powders derived via `CraftProfile.derive_alchemy` + live MatterSim throw ops.
##   - Exotic heat sources & forges: `dragon_bellows` (`hs.monster_breath`, 1700 C), `volcanic_vent`
##     (`hs.volcanic_vent` @ `st.vent_forge`, 1250 C), `star_iron_kiln` (`hs.ember_core` @ `st.guild_forge`,
##     1450-1550 C star-iron crucible weld), plus `hs.magic_flame`, `hs.holy_flame`, `hs.profane_fire`, `hs.solar_lens`.
##   - Crafting complexity modes (`crafting.complexity`): `simple`, `standard` (50/50 skill + timing),
##     and `deep` (hands-on measured heat/evenness/soak, quench delay, folds, alembic temp & still/fume hazards).
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m9_alchemy_forge/2"
const MAX_SLOT := 254

const VALID_MODES: Array[String] = ["simple", "standard", "deep"]

## Exotic forge presets mapping M9 exotic names cleanly onto canonical data/crafting/processes.json rows.
const EXOTIC_FORGE_PRESETS := {
	"dragon_bellows": {
		"heat_source": "hs.monster_breath",
		"station": "st.guild_forge",
		"requires_site_tag": "dragon_pact",
		"min_skill": 50.0,
		"label": "Dragon-Bellows Hearth",
	},
	"volcanic_vent": {
		"heat_source": "hs.volcanic_vent",
		"station": "st.vent_forge",
		"requires_site_tag": "volcanic_vent",
		"min_skill": 25.0,
		"label": "Volcanic Vent Forge",
	},
	"star_iron_kiln": {
		"heat_source": "hs.ember_core",
		"station": "st.guild_forge",
		"requires_site_tag": "guild_kiln",
		"min_skill": 55.0,
		"bellows_default": true,
		"label": "Star-Iron Crucible Kiln",
	},
	"arcane_hearth": {
		"heat_source": "hs.magic_flame",
		"station": "st.forge",
		"requires_site_tag": "arcane_focus",
		"min_skill": 45.0,
		"label": "Arcane Flame Forge",
	},
	"consecrated_forge": {
		"heat_source": "hs.holy_flame",
		"station": "st.temple_forge",
		"requires_site_tag": "consecrated_hearth",
		"min_skill": 35.0,
		"label": "Temple Consecrated Forge",
	},
	"solar_forge": {
		"heat_source": "hs.solar_lens",
		"station": "st.forge",
		"requires_site_tag": "open_sky_day",
		"min_skill": 30.0,
		"label": "Solar Lens Array",
	},
}

## Convenient alchemy product archetypes mapped onto canonical alchemy.json bases/processes/deliveries.
const BREW_ARCHETYPES := {
	"extract": {"process": "alch.steep", "delivery": "drink", "default_base": "base.water"},
	"decoction": {"process": "alch.decoct", "delivery": "drink", "default_base": "base.water"},
	"tincture": {"process": "alch.distil", "delivery": "drink", "default_base": "base.spirit"},
	"bomb": {"process": "alch.distil", "delivery": "throw", "default_base": "base.spirit"},
	"flask": {"process": "alch.steep", "delivery": "throw", "default_base": "base.oil"},
	"oil": {"process": "alch.steep", "delivery": "coat", "default_base": "base.oil"},
	"powder": {"process": "alch.calcine", "delivery": "burn", "default_base": "base.water"},
}

var craft_data: CraftingData
var item_ledger: ItemLedger
var magic_reagents: Dictionary = {}  # tag -> row from data/magic/reagents.json
var complexity_mode: String = "standard"

var _slots: Dictionary = {}          # int slot -> slot alchemy/forge state


func _init(p_craft_data: CraftingData = null, p_ledger: ItemLedger = null, p_world_seed: int = 909) -> void:
	craft_data = p_craft_data if p_craft_data != null else CraftingData.new()
	item_ledger = p_ledger if p_ledger != null else ItemLedger.new(craft_data, p_world_seed)
	register_command_ops()
	load_data()


static func register_command_ops() -> void:
	CommandOps.register(&"m9_brew", CommandOps.Route.SIM, ["inputs"])
	CommandOps.register(&"m9_exotic_forge", CommandOps.Route.SIM, ["base", "inputs"])


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


func load_data() -> Dictionary:
	magic_reagents.clear()
	var rdoc: Variant = DataRoot.load_json("magic/reagents.json")
	if rdoc is Dictionary:
		for row_v in (rdoc as Dictionary).get("reagents", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var tag := String(row.get("tag", ""))
				if tag != "":
					magic_reagents[tag] = row
	return {
		"ok": craft_data.alchemy_bases.size() >= 5 and craft_data.alchemy_processes.size() >= 6 and craft_data.heat_sources.size() >= 10,
		"alchemy_bases": craft_data.alchemy_bases.size(),
		"alchemy_processes": craft_data.alchemy_processes.size(),
		"heat_sources": craft_data.heat_sources.size(),
		"magic_reagents": magic_reagents.size(),
	}


func set_complexity_mode(mode: String) -> Dictionary:
	var m := mode.strip_edges().to_lower()
	if not (m in VALID_MODES):
		return {"ok": false, "error": "invalid_complexity_mode", "mode": mode}
	complexity_mode = m
	return {"ok": true, "mode": complexity_mode}


func apply_knobs(cfg: Dictionary) -> Dictionary:
	if cfg.has("crafting.complexity"):
		return set_complexity_mode(String(cfg["crafting.complexity"]))
	return {"ok": true, "mode": complexity_mode}


# ------------------------------------------------------------------ Slot Management

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var mode := String(opts.get("complexity_mode", complexity_mode)).strip_edges().to_lower()
	if not (mode in VALID_MODES):
		mode = complexity_mode
	var person_id := int(opts.get("person_id", 1000 + slot))
	var display_name := String(opts.get("name", "Crafter_%d" % slot))
	if item_ledger != null and not item_ledger.is_slot_active(slot):
		item_ledger.join_player(slot, person_id, display_name)
	_slots[slot] = {
		"slot": slot,
		"complexity_mode": mode,
		"alchemy_skill": float(opts.get("alchemy_skill", 55.0)),
		"craft_skill": float(opts.get("craft_skill", 60.0)),
		"brews_completed": 0,
		"forges_completed": 0,
		"hazards_triggered": 0,
		"crafted_item_ids": [],
		"discovered_exotic_forges": [],
	}
	return {"ok": true, "slot": slot, "complexity_mode": mode}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot)
	if item_ledger != null and item_ledger.is_slot_active(slot):
		item_ledger.leave_player(slot)
	return {"ok": true}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slots:
		out.append(int(k))
	out.sort()
	return out


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func set_slot_mode(slot: int, mode: String) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var m := mode.strip_edges().to_lower()
	if not (m in VALID_MODES):
		return {"ok": false, "error": "invalid_complexity_mode", "mode": mode}
	(_slots[slot] as Dictionary)["complexity_mode"] = m
	return {"ok": true, "slot": slot, "mode": m}


# ------------------------------------------------------------------ Alchemy Brewing (Standard & Deep Modes)

func brew_alchemy(
	slot: int,
	spec: Dictionary,
	arena: M9SpellComposer.MatterArena = null,
	station_cell: Vector3 = Vector3(24.0, 3.0, 24.0)
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	var mode := String(spec.get("mode", st["complexity_mode"])).strip_edges().to_lower()
	if not (mode in VALID_MODES):
		return {"ok": false, "error": "invalid_complexity_mode", "mode": mode}

	var eff_spec := spec.duplicate(true)
	var archetype := String(eff_spec.get("archetype", "")).strip_edges().to_lower()
	if archetype != "" and BREW_ARCHETYPES.has(archetype):
		var arch: Dictionary = BREW_ARCHETYPES[archetype]
		if not eff_spec.has("process"):
			eff_spec["process"] = String(arch["process"])
		if not eff_spec.has("delivery"):
			eff_spec["delivery"] = String(arch["delivery"])
		if not eff_spec.has("base"):
			eff_spec["base"] = String(arch["default_base"])

	if not eff_spec.has("base"):
		eff_spec["base"] = "base.water"
	if not eff_spec.has("process"):
		eff_spec["process"] = "alch.steep"
	if not eff_spec.has("delivery"):
		eff_spec["delivery"] = "drink"
	if not eff_spec.has("station"):
		eff_spec["station"] = "st.alembic"

	var base_skill := float(eff_spec.get("skill", st["alchemy_skill"]))
	if not is_valid_finite(base_skill) or base_skill < 0.0 or base_skill > 100.0:
		return {"ok": false, "error": "invalid_alchemy_skill"}

	# Mode-dependent skill & hands-on measurement processing
	var mode_quality_mult := 1.0
	var mode_notes: Array[String] = []
	var triggered_hazards: Array[String] = []

	if mode == "standard":
		var timing := clampf(float(eff_spec.get("timing_score", 0.75)), 0.0, 1.0)
		var blended := 0.5 * base_skill + 0.5 * (timing * 100.0)
		eff_spec["skill"] = blended
		mode_quality_mult = clampf(0.85 + 0.25 * (blended / 100.0), 0.80, 1.10)
		mode_notes.append("standard_mode:blended_skill=%.1f" % blended)
	elif mode == "deep":
		var proc_id := String(eff_spec["process"])
		var prow: Dictionary = craft_data.alchemy_processes.get(proc_id, {})
		var hc: Array = prow.get("heat_c", [60, 100])
		var lo_c := float(hc[0]) if hc.size() >= 2 else 60.0
		var hi_c := float(hc[1]) if hc.size() >= 2 else 100.0
		var meas_c := float(eff_spec.get("measured_temp_c", (lo_c + hi_c) * 0.5))
		var timing := clampf(float(eff_spec.get("timing_score", 0.80)), 0.0, 1.0)
		if not is_valid_finite(meas_c):
			return {"ok": false, "error": "invalid_measured_temp_c"}
		if meas_c < lo_c - 15.0:
			return {
				"ok": false,
				"error": "alembic_underheated",
				"measured_temp_c": meas_c,
				"required_min_c": lo_c,
			}
		var temp_fit := 1.0
		if meas_c < lo_c:
			temp_fit = clampf(1.0 - (lo_c - meas_c) / 30.0, 0.55, 1.0)
		elif meas_c > hi_c:
			temp_fit = clampf(1.0 - (meas_c - hi_c) / 60.0, 0.45, 1.0)
			mode_notes.append("deep_mode:overheated_potency_loss")
		var blended := 0.5 * base_skill + 0.5 * (timing * 100.0)
		eff_spec["skill"] = blended
		mode_quality_mult = clampf((0.80 + 0.35 * (blended / 100.0)) * temp_fit, 0.55, 1.18)
		mode_notes.append("deep_mode:temp=%.0fC_fit=%.2f" % [meas_c, temp_fit])

	# Canonical derivation + ItemLedger commit (collision-free $i64 ItemModel!)
	var ledger_res := item_ledger.submit_command(slot, "brew_potion", eff_spec)
	if not bool(ledger_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(ledger_res.get("error", "alchemy_failed")),
			"mode": mode,
		}

	var prof: Dictionary = (ledger_res["profile"] as Dictionary).duplicate(true)
	var adj_potency := snappedf(clampf(float(prof["potency"]) * mode_quality_mult, 0.01, 0.60), 0.001)
	prof["potency"] = adj_potency
	prof["complexity_mode"] = mode
	prof["mode_notes"] = mode_notes

	# Deep-mode live MatterSim hazards (still fire on unshielded spirit distillation, rot_fumes on unventilated calcining)
	var prof_hazards: Array = prof.get("hazards", [])
	if mode == "deep":
		if "still_fire_risk" in prof_hazards and bool(eff_spec.get("open_flame", false)):
			triggered_hazards.append("still_fire")
			st["hazards_triggered"] = int(st["hazards_triggered"]) + 1
			if arena != null and arena.sim != null:
				var blame := clampi(10 + (slot % 200), 1, 250)
				arena.sim.call(&"set_op_blame", blame)
				arena.sim.call(&"add_heat", station_cell, 3.0, 420.0)
				var fm := arena.mid("fire")
				if fm > 0:
					arena.paint_sphere_air_only(station_cell + Vector3(0.0, 1.0, 0.0), 2.0, fm, blame)
		if "rot_fumes" in prof_hazards and not bool(eff_spec.get("ventilated", true)):
			triggered_hazards.append("rot_fumes")
			st["hazards_triggered"] = int(st["hazards_triggered"]) + 1
			if arena != null and arena.sim != null:
				var blame := clampi(10 + (slot % 200), 1, 250)
				var rf := arena.mid("rot_fumes")
				if rf > 0:
					arena.paint_sphere_air_only(station_cell + Vector3(0.0, 1.5, 0.0), 3.0, rf, blame)

	var item_id := int(ledger_res["item_id"])
	st["brews_completed"] = int(st["brews_completed"]) + 1
	(st["crafted_item_ids"] as Array).append(RealmRng.to_hex64(item_id))

	return {
		"ok": true,
		"slot": slot,
		"item_id": item_id,
		"item_id_i64": RealmRng.to_hex64(item_id),
		"mode": mode,
		"archetype": archetype,
		"profile": prof,
		"triggered_hazards": triggered_hazards,
	}


## Executes a thrown alchemical bomb/flask directly onto live C++ MatterSim (`alchemy.json -> effects.throw`).
func throw_alchemical_flask(
	slot: int,
	arena: M9SpellComposer.MatterArena,
	brew_profile: Dictionary,
	impact_cell: Vector3
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if arena == null or arena.sim == null or not impact_cell.is_finite():
		return {"ok": false, "error": "invalid_throw_target"}
	var dom := String(brew_profile.get("dominant_substance", ""))
	if dom == "":
		return {"ok": false, "error": "missing_dominant_substance"}
	var r_mult := float(brew_profile.get("burst_radius_mult", 1.0))
	var pot := clampf(float(brew_profile.get("potency", 0.3)), 0.1, 0.6)
	var blame := clampi(10 + (slot % 200), 1, 250)
	var sim := arena.sim
	sim.call(&"set_op_blame", blame)
	var ops := 0

	match dom:
		"heat":
			var oil := arena.mid("lamp_oil")
			if oil > 0:
				sim.call(&"paint", impact_cell, 2.5 * r_mult, oil, false, false)
				ops += 1
			sim.call(&"add_heat", impact_cell, 3.0 * r_mult, 400.0 * (0.75 + pot))
			ops += 1
		"cold":
			sim.call(&"add_heat", impact_cell, 3.0 * r_mult, -320.0 * (0.75 + pot))
			ops += 1
		"charge":
			sim.call(&"discharge", impact_cell, clampf(80.0 + pot * 120.0, 50.0, 220.0), 0.35)
			ops += 1
		"water":
			var sw := arena.mid("spring_water")
			if sw > 0:
				sim.call(&"paint", impact_cell, 3.0 * r_mult, sw, false, false)
				ops += 1
		"earth":
			var cs := arena.mid("conjured_stone")
			if cs > 0:
				sim.call(&"paint", impact_cell, 1.8 * r_mult, cs, false, true)
				ops += 1
		"rot":
			var ro := arena.mid("rot_ooze")
			if ro > 0:
				sim.call(&"paint", impact_cell, 2.5 * r_mult, ro, false, false)
				ops += 1
		"sanctity":
			var hw := arena.mid("sanctified_water")
			if hw > 0:
				sim.call(&"paint", impact_cell, 2.5 * r_mult, hw, false, false)
				ops += 1
		_:
			return {"ok": false, "error": "unthrowable_substance", "substance": dom}

	return {
		"ok": true,
		"slot": slot,
		"blame_slot": blame,
		"dominant_substance": dom,
		"burst_radius_mult": r_mult,
		"ops_emitted": ops,
	}


# ------------------------------------------------------------------ Exotic Heat Sources & Forges (Standard & Deep Modes)

func describe_exotic_forges() -> Dictionary:
	var out := {}
	for key: String in EXOTIC_FORGE_PRESETS:
		var preset: Dictionary = EXOTIC_FORGE_PRESETS[key]
		var hs_id := String(preset["heat_source"])
		var st_id := String(preset["station"])
		var hs_row: Dictionary = craft_data.heat_sources.get(hs_id, {})
		var st_row: Dictionary = craft_data.stations.get(st_id, {})
		var peak_raw: Variant = hs_row.get("base_peak_c", 1500)
		var peak_c := float(peak_raw) if (peak_raw is int or peak_raw is float) else 1500.0
		out[key] = {
			"id": key,
			"label": String(preset["label"]),
			"heat_source": hs_id,
			"station": st_id,
			"base_peak_c": peak_c,
			"bellows_c": float(hs_row.get("bellows_c", 0.0)),
			"evenness": float(hs_row.get("evenness", 0.7)),
			"impurity": float(hs_row.get("impurity", 0.0)),
			"transfer": (hs_row.get("transfer", {}) as Dictionary).duplicate(true),
			"station_tier": int(st_row.get("tier", 2)),
			"requires_site_tag": String(preset["requires_site_tag"]),
		}
	return out


func forge_exotic(slot: int, spec: Dictionary) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	var mode := String(spec.get("mode", st["complexity_mode"])).strip_edges().to_lower()
	if not (mode in VALID_MODES):
		return {"ok": false, "error": "invalid_complexity_mode", "mode": mode}

	var eff_spec := spec.duplicate(true)
	var proc: Dictionary = (eff_spec.get("process", {}) as Dictionary).duplicate(true)
	var forge_id := String(eff_spec.get("exotic_forge", "")).strip_edges().to_lower()
	var site_tags: Array = eff_spec.get("site_tags", [])
	var mode_notes: Array[String] = []

	if forge_id != "":
		if not EXOTIC_FORGE_PRESETS.has(forge_id):
			return {"ok": false, "error": "unknown_exotic_forge", "exotic_forge": forge_id}
		var preset: Dictionary = EXOTIC_FORGE_PRESETS[forge_id]
		var req_tag := String(preset["requires_site_tag"])
		if bool(eff_spec.get("enforce_site", true)) and not (req_tag in site_tags):
			return {
				"ok": false,
				"error": "missing_exotic_site_requirement",
				"exotic_forge": forge_id,
				"required_site_tag": req_tag,
			}
		proc["hs"] = String(preset["heat_source"])
		proc["station"] = String(preset["station"])
		if bool(preset.get("bellows_default", false)) and not proc.has("bellows"):
			proc["bellows"] = true
		mode_notes.append("exotic_forge:" + forge_id)

	var base_skill := float(proc.get("skill", st["craft_skill"]))
	if not is_valid_finite(base_skill) or base_skill < 0.0 or base_skill > 100.0:
		return {"ok": false, "error": "invalid_craft_skill"}

	if mode == "standard":
		var timing := clampf(float(eff_spec.get("timing_score", 0.75)), 0.0, 1.0)
		proc["skill"] = 0.5 * base_skill + 0.5 * (timing * 100.0)
		mode_notes.append("standard_mode:skill=%.1f" % float(proc["skill"]))
	elif mode == "deep":
		var timing := clampf(float(eff_spec.get("timing_score", 0.85)), 0.0, 1.0)
		proc["skill"] = 0.5 * base_skill + 0.5 * (timing * 100.0)
		# Hands-on deep forging: verify measured peak_c against heat source maximum & material work window!
		var hs_id := String(proc.get("hs", "hs.charcoal"))
		var hs_row: Dictionary = craft_data.heat_sources.get(hs_id, {})
		var bp_raw: Variant = hs_row.get("base_peak_c", 1500)
		var bp := float(bp_raw) if (bp_raw is int or bp_raw is float) else 1500.0
		var bell_skill := 0.5 + 0.5 * (float(proc["skill"]) / 100.0)
		var max_c := bp + (float(hs_row.get("bellows_c", 0.0)) * bell_skill if bool(proc.get("bellows", false)) else 0.0)

		var meas: Dictionary = (eff_spec.get("measured", {}) as Dictionary).duplicate(true)
		var peak_c := float(meas.get("peak_c", max_c * 0.92))
		if not is_valid_finite(peak_c) or peak_c <= 0.0:
			return {"ok": false, "error": "invalid_measured_peak_c"}
		if peak_c > max_c + 5.0:
			return {
				"ok": false,
				"error": "heat_exceeds_source_max",
				"measured_peak_c": peak_c,
				"source_max_c": snappedf(max_c, 1.0),
			}

		# Check minimum working temperature of primary base metal (e.g. star-iron requires >= 1250 C!)
		var req_lo := _required_min_work_c(eff_spec.get("inputs", []))
		if req_lo > 0.0 and peak_c < req_lo:
			return {
				"ok": false,
				"error": "not_hot_enough",
				"measured_peak_c": peak_c,
				"required_min_c": req_lo,
				"heat_source": hs_id,
			}

		# Late quench penalty per processes.json (`within 6s; late_s reduces effective quench`)
		var q_delay := maxf(0.0, float(eff_spec.get("quench_delay_s", 0.0)))
		if q_delay > 6.0:
			var late := q_delay - 6.0
			if late >= 8.0:
				proc["quench"] = "q.air"
			mode_notes.append("deep_mode:late_quench_%.1fs" % q_delay)

		meas["peak_c"] = peak_c
		if not meas.has("evenness"):
			meas["evenness"] = float(hs_row.get("evenness", 0.7))
		eff_spec["measured"] = meas
		mode_notes.append("deep_mode:peak=%.0fC_max=%.0fC" % [peak_c, max_c])
	else:
		# Simple mode still enforces heat source physical capability for exotic high-temp metals like star-iron!
		var hs_id := String(proc.get("hs", "hs.charcoal"))
		var hs_row: Dictionary = craft_data.heat_sources.get(hs_id, {})
		var bp_raw: Variant = hs_row.get("base_peak_c", 1500)
		var bp := float(bp_raw) if (bp_raw is int or bp_raw is float) else 1500.0
		var bell_skill := 0.5 + 0.5 * (base_skill / 100.0)
		var max_c := bp + (float(hs_row.get("bellows_c", 0.0)) * bell_skill if bool(proc.get("bellows", false)) else 0.0)
		var req_lo := _required_min_work_c(eff_spec.get("inputs", []))
		if req_lo > 0.0 and max_c < req_lo:
			return {
				"ok": false,
				"error": "not_hot_enough",
				"source_max_c": snappedf(max_c, 1.0),
				"required_min_c": req_lo,
				"heat_source": hs_id,
			}
		proc["skill"] = base_skill

	eff_spec["process"] = proc

	var ledger_res := item_ledger.submit_command(slot, "forge_item", eff_spec)
	if not bool(ledger_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(ledger_res.get("error", "forge_failed")),
			"mode": mode,
		}

	var prof: Dictionary = (ledger_res["profile"] as Dictionary).duplicate(true)
	prof["complexity_mode"] = mode
	prof["exotic_forge"] = forge_id
	prof["mode_notes"] = mode_notes

	var item_id := int(ledger_res["item_id"])
	st["forges_completed"] = int(st["forges_completed"]) + 1
	(st["crafted_item_ids"] as Array).append(RealmRng.to_hex64(item_id))
	if forge_id != "" and not (forge_id in (st["discovered_exotic_forges"] as Array)):
		(st["discovered_exotic_forges"] as Array).append(forge_id)
		(st["discovered_exotic_forges"] as Array).sort()

	return {
		"ok": true,
		"slot": slot,
		"item_id": item_id,
		"item_id_i64": RealmRng.to_hex64(item_id),
		"mode": mode,
		"exotic_forge": forge_id,
		"profile": prof,
	}


func _required_min_work_c(inputs_v: Variant) -> float:
	if not (inputs_v is Array):
		return 0.0
	var req := 0.0
	for entry in (inputs_v as Array):
		if not (entry is Dictionary):
			continue
		var mid := String((entry as Dictionary).get("material", ""))
		var sh := float((entry as Dictionary).get("share", 0.0))
		if sh < 0.125 or not craft_data.materials.has(mid):
			continue
		var mrow: Dictionary = craft_data.materials[mid]
		if String(mrow.get("kind", "")) == "additive":
			continue
		var cb: Dictionary = mrow.get("craft", {})
		if cb.has("work_c") and cb["work_c"] is Array and (cb["work_c"] as Array).size() >= 2:
			req = maxf(req, float((cb["work_c"] as Array)[0]))
	return req


# ------------------------------------------------------------------ Hashing & Lossless $i64 Persistence

func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_serialize_slot(slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func _serialize_slot(slot: int) -> Dictionary:
	var sd: Dictionary = (_slots[slot] as Dictionary).duplicate(true)
	sd["slot_i64"] = RealmRng.to_hex64(slot)
	return sd


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	return {
		"format": SCHEMA_FORMAT,
		"complexity_mode": complexity_mode,
		"slots": slots_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_alchemy_forge_format"}
	var mode := String(d.get("complexity_mode", "standard"))
	if not (mode in VALID_MODES):
		return {"ok": false, "error": "invalid_complexity_mode"}
	if not (d.get("slots", null) is Dictionary):
		return {"ok": false, "error": "missing_slots"}

	var new_slots := {}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var sv: Variant = (d["slots"] as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_not_dict"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		var slot_i := int(pk["slot"])
		var p_hex := RealmRng.from_hex64(sd.get("slot_i64", null))
		if not bool(p_hex["ok"]) or int(p_hex["value"]) != slot_i:
			return {"ok": false, "error": "slot_hex_mismatch"}
		sd.erase("slot_i64")
		var sm := String(sd.get("complexity_mode", mode))
		if not (sm in VALID_MODES):
			return {"ok": false, "error": "invalid_slot_complexity_mode"}
		sd["slot"] = slot_i
		sd["brews_completed"] = int(sd.get("brews_completed", 0))
		sd["forges_completed"] = int(sd.get("forges_completed", 0))
		sd["hazards_triggered"] = int(sd.get("hazards_triggered", 0))
		new_slots[slot_i] = sd

	complexity_mode = mode
	_slots = new_slots
	return {"ok": true}
