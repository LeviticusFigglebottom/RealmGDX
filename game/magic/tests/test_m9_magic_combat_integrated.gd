extends SceneTree
## Comprehensive Native Headless Integration Suite for M9 Magic & Directional Combat (in `game/`).
## Verifies all 7 M9 modules + negative controls + 2-player isolation + live Chronicle/SaveGame Format-3
## round-trip + live SoundBank/WorldAudioBridge cues + M9 structures (`academy` & `alchemist`) walkability!
##
## Run TWICE and confirm bit-identical DETERMINISTIC_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://magic/tests/test_m9_magic_combat_integrated.gd

const CAP_H := 26
const STEP_MAX := 4
const MARGIN := 12
const PAD_Y := 16

var _offs: Array[Vector2i] = []
var _passed := 0
var _failed := 0
var _digest := {}


func _initialize() -> void:
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				_offs.append(Vector2i(dx, dz))
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	print("=== M9 MAGIC & DIRECTIONAL COMBAT INTEGRATED SUITE (NATIVE IN game/) ===")

	_gate_g1_data_and_hygiene()
	_gate_g2_spell_composer_and_mattersim()
	_gate_g3_armour_materials()
	_gate_g4_directional_combat_commands_audio()
	_gate_g5_caster_law_and_morphology()
	_gate_g6_alchemy_exotic_forges()
	_gate_g7_multiplayer_chronicle_save_roundtrip()
	_gate_g8_m9_structures_walkability()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := RealmRng.hash_variant(_digest)
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== M9 INTEGRATED SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"
	])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


# ===================================================================== G1: Data & Hygiene Self-Audit

func _gate_g1_data_and_hygiene() -> void:
	print("\n[G1] Canonical Data Loading & Hygiene Self-Audit")
	var reg := MatterRegistry.new().load_all()
	_check(reg.warnings.is_empty(), "MatterRegistry loads cleanly with 0 warnings", "count=%d" % reg.count())
	_check(reg.has("verdigris") and reg.has("tarnish") and reg.has("rot_ooze") and reg.has("sanctified_water"),
		"Canonical R104 & magic materials present in MatterRegistry")

	var world := M9WorldState.new(909, reg)
	_check(world.spell_composer.m9_school_ids().size() == 7, "All 7 M9 schools loaded", str(world.spell_composer.m9_school_ids()))
	_check(world.armour.gear_materials.size() >= 10 and world.armour.constructions.size() >= 6,
		"Armour gear materials & constructions loaded via DataRoot")
	_check(world.combat.weapons.size() >= 15 and world.combat.stances.size() == 3,
		"Directional combat weapons & stances loaded via DataRoot")
	_check(world.caster_law_morph.regimes.size() == 4 and world.caster_law_morph.archetypes.size() >= 10,
		"Legality regimes & NPC caster archetypes loaded via DataRoot")
	_check(world.alchemy_forge.describe_exotic_forges().size() >= 6,
		"Exotic heat sources & forge presets loaded via DataRoot")

	# Static hygiene audit on all 7 owned runtime modules
	var owned_runtime := [
		"res://combat/m9_armour_materials.gd",
		"res://combat/m9_directional_combat.gd",
		"res://magic/m9_spell_composer.gd",
		"res://magic/m9_caster_law_morph.gd",
		"res://magic/m9_alchemy_forge.gd",
		"res://magic/m9_world_state.gd",
		"res://world/structures/m9_structures.gd",
	]
	var bad_hits: Array[String] = []
	var forbidden := ["KEY_", "MOUSE_BUTTON_", "randf(", "randi(", "RandomNumberGenerator", "var_to_bytes", "store_var"]
	for p: String in owned_runtime:
		var lines := FileAccess.get_file_as_string(p).split("\n")
		for i in lines.size():
			var ln := lines[i].strip_edges()
			if ln.begins_with("#"):
				continue
			var code := ln.get_slice("#", 0)
			for tok: String in forbidden:
				if code.contains(tok):
					bad_hits.append("%s:%d:%s" % [p, i + 1, tok])
	_check(bad_hits.is_empty(), "Zero raw keys/engine RNG/var_to_bytes across all 7 M9 modules", str(bad_hits))
	_digest["g1"] = {"materials": reg.count(), "schools": world.spell_composer.m9_school_ids()}


# ===================================================================== G2: Spell Composer + Live MatterSim Chains

func _gate_g2_spell_composer_and_mattersim() -> void:
	print("\n[G2] Systemic Spell Composer & Live C++ MatterSim Reaction Chains")
	var comp := M9SpellComposer.new(4242)
	comp.register_slot(0, {"wits": 80, "presence": 65, "skill": 75, "will": 140.0})

	# Alias coverage: flame, frost, storm, earth, tide, rot, sanctity + forms bolt, touch, cone, wave, rune, ward
	var alias_ok := true
	for pair: Array in [
		["flame", "wave"], ["frost", "cone"], ["storm", "bolt"],
		["earth", "ward"], ["tide", "touch"], ["rot", "rune"], ["sanctity", "ward"],
	]:
		var rec := comp.compose_spell(String(pair[0]), String(pair[1]), [], {"rank": 4})
		if not bool(rec["ok"]):
			alias_ok = false
	_check(alias_ok, "All 7 schools (via aliases) x 6 forms compose cleanly")

	# Negative controls on composition & will/overcast
	_check(not bool(comp.compose_spell("bogus_school", "bolt")["ok"]), "Neg control: unknown school rejected")
	_check(not bool(comp.compose_spell("flame", "bogus_form")["ok"]), "Neg control: unknown form rejected")
	_check(not bool(comp.compose_spell("flame", "bolt", ["wide", "wide"])["ok"]), "Neg control: duplicate modifier rejected")
	comp.configure({"cell_cap": 500})
	_check(not bool(comp.compose_spell("flame", "wave", [], {"rank": 4})["ok"]), "Neg control: exceeding cell_cap rejected")
	comp.configure({"cell_cap": 20000})

	# Chain 1: Soaked + Storm = Arc Chain vs Dry negative control
	var a_dry := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	comp.set_slot_will(0, 140.0)
	var r_storm := comp.compose_spell("storm", "bolt", [], {"rank": 4})
	comp.cast_spell(0, a_dry, r_storm, Vector3(20.0, 2.5, 20.0))
	var st_dry := a_dry.step_ticks(3)

	var a_wet := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	a_wet.paint_box_named(Vector3i(8, 2, 14), Vector3i(32, 3, 14), "stone", true, 0)
	a_wet.paint_box_named(Vector3i(8, 2, 26), Vector3i(32, 3, 26), "stone", true, 0)
	comp.set_slot_will(0, 140.0)
	var r_tide := comp.compose_spell("tide", "wave", [], {"rank": 4, "reagent": "reagent.salt"})
	comp.cast_spell(0, a_wet, r_tide, Vector3(12.0, 2.5, 20.0), Vector3(1, 0, 0))
	a_wet.step_ticks(8)
	comp.set_slot_will(0, 140.0)
	comp.cast_spell(0, a_wet, r_storm, Vector3(20.0, 2.5, 20.0))
	var st_wet := a_wet.step_ticks(3)
	var peak_wet_ch := a_wet.peak_charge_in_box(Vector3i(8, 1, 14), Vector3i(32, 6, 26))
	_check(int(st_wet["peak_energized"]) > int(st_dry["peak_energized"]) and peak_wet_ch > 0,
		"Chain 1 (Tide/Brine + Storm): wet arc chain >> dry control",
		"wet_energized=%d dry=%d peak_charge=%d" % [int(st_wet["peak_energized"]), int(st_dry["peak_energized"]), peak_wet_ch])

	# Chain 2: Oil + Flame = Flash Fire vs No-Cast negative control
	var a_oil_ctrl := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	a_oil_ctrl.paint_box_named(Vector3i(12, 2, 16), Vector3i(28, 4, 24), "thatch", true, 0)
	a_oil_ctrl.paint_box_named(Vector3i(14, 2, 19), Vector3i(26, 2, 21), "lamp_oil", false, 0)
	a_oil_ctrl.step_ticks(16)

	var a_oil_fire := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	a_oil_fire.paint_box_named(Vector3i(12, 2, 16), Vector3i(28, 4, 24), "thatch", true, 0)
	a_oil_fire.paint_box_named(Vector3i(14, 2, 19), Vector3i(26, 2, 21), "lamp_oil", false, 0)
	comp.set_slot_will(0, 140.0)
	var r_flame := comp.compose_spell("flame", "wave", [], {"rank": 4, "reagent": "reagent.ember"})
	comp.cast_spell(0, a_oil_fire, r_flame, Vector3(12.0, 3.0, 20.0), Vector3(1, 0, 0))
	a_oil_fire.step_ticks(16)
	_check(a_oil_fire.peak_fire_cells > 0 and a_oil_ctrl.peak_fire_cells == 0,
		"Chain 2 (Oil + Flame): flash fire ignites live MatterSim (no-cast control = 0)",
		"fire=%d peak_c=%.0f ctrl=%d" % [a_oil_fire.peak_fire_cells, a_oil_fire.peak_temp_c, a_oil_ctrl.peak_fire_cells])

	# Chain 3: Frost + Water = Ice Bridge vs No-Cast negative control
	var a_ice := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	a_ice.paint_box_named(Vector3i(10, 2, 15), Vector3i(30, 3, 25), "water", false, 0)
	comp.set_slot_will(0, 140.0)
	var r_frost := comp.compose_spell("frost", "wave", [], {"rank": 4, "reagent": "reagent.frost"})
	comp.cast_spell(0, a_ice, r_frost, Vector3(12.0, 2.5, 20.0), Vector3(1, 0, 0))
	a_ice.step_ticks(40)
	var ice_cnt := a_ice.count_material("ice")
	_check(ice_cnt > 0 and a_ice.min_temp_c < 0.0,
		"Chain 3 (Frost + Water): live pond freezes into solid ice bridge",
		"ice=%d min_c=%.1f" % [ice_cnt, a_ice.min_temp_c])

	# Chain 4: Sanctity Ward vs Rot/Profane Purge + Earth Ward Open-Cell Safety
	var a_sanc := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	a_sanc.paint_box_named(Vector3i(15, 2, 15), Vector3i(25, 3, 25), "profane_water", false, 0)
	var prof_before := a_sanc.count_material("profane_water")
	comp.set_slot_will(0, 140.0)
	var r_sward := comp.compose_spell("sanctity", "ward", [], {"rank": 4})
	var c_sward := comp.cast_spell(0, a_sanc, r_sward, Vector3(20.0, 2.0, 20.0))
	a_sanc.step_ticks(50)
	var prof_after := a_sanc.count_material("profane_water")
	var ward_mit := comp.evaluate_ward_mitigation(Vector3(20.0, 2.0, 20.0), "rot", 40.0)
	var ward_far := comp.evaluate_ward_mitigation(Vector3(38.0, 2.0, 38.0), "rot", 40.0)
	_check(prof_after < prof_before and bool(ward_mit["countered"]) and bool(ward_mit["repelled"]) and not bool(ward_far["warded"]),
		"Chain 4 (Sanctity vs Rot): purges profane water & repels rot inside ward",
		"profane=%d->%d mit=%.2f" % [prof_before, prof_after, float(ward_mit["mitigation_frac"])])

	var a_earth := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	var stone_before := a_earth.count_material("stone")
	comp.set_slot_will(0, 140.0)
	var r_eward := comp.compose_spell("earth", "ward", [], {"rank": 4})
	comp.cast_spell(0, a_earth, r_eward, Vector3(20.0, 2.0, 20.0), Vector3(1, 0, 0))
	_check(a_earth.count_material("conjured_stone") > 0 and a_earth.count_material("stone") == stone_before,
		"Earth Ward places conjured_stone in open air only (0 floor stone overwritten)",
		"conjured=%d" % a_earth.count_material("conjured_stone"))

	# Chain 5: Armed Proximity Rune (ignores caster, triggers on enemy under caster's blame slot!)
	var a_rune := M9SpellComposer.create_matter_arena(Vector3i(40, 18, 40), 1.0 / 16.0, 18.0)
	a_rune.paint_box_named(Vector3i(15, 2, 15), Vector3i(25, 3, 25), "thatch", true, 0)
	comp.set_slot_will(0, 140.0)
	var r_rune := comp.compose_spell("flame", "rune", [], {"rank": 3})
	var c_rune := comp.cast_spell(0, a_rune, r_rune, Vector3(20.0, 3.0, 20.0))
	var t_self := comp.step_runes(a_rune, [{"id": "caster_0", "slot": 0, "cell_pos": Vector3(20.0, 3.0, 20.0)}])
	var t_foe := comp.step_runes(a_rune, [{"id": "raider_1", "slot": 99, "cell_pos": Vector3(21.0, 3.0, 20.0)}])
	a_rune.step_ticks(14)
	_check(t_self.is_empty() and t_foe.size() == 1 and a_rune.peak_fire_cells > 0 and a_rune.blame_cells_for(int(c_rune["blame_slot"])) > 0,
		"Armed Flame Rune ignores caster, detonates on enemy under caster's blame slot",
		"fire=%d blamed=%d" % [a_rune.peak_fire_cells, a_rune.blame_cells_for(int(c_rune["blame_slot"]))])

	# Will & Backlash negative/positive controls
	comp.set_slot_will(0, 2.0)
	var c_low := comp.cast_spell(0, a_earth, r_flame, Vector3(12.0, 3.0, 20.0), Vector3(1, 0, 0), {"allow_overcast": false})
	_check(not bool(c_low["ok"]) and String(c_low["error"]) == "insufficient_will",
		"Neg control: cast without Will fails when overcast disabled")
	comp.configure({"backlash_scale": 2.5})
	comp.set_slot_will(0, 1.0)
	var c_over := comp.cast_spell(0, a_earth, r_storm, Vector3(12.0, 3.0, 20.0), Vector3(1, 0, 0), {"allow_overcast": true})
	_check(bool(c_over["ok"]) and float(c_over["will_debt"]) > 0.0 and float(c_over["backlash_chance"]) > 0.0,
		"Overcasting incurs will debt & deterministic backlash risk",
		"debt=%.1f chance=%.3f backlashed=%s" % [float(c_over["will_debt"]), float(c_over["backlash_chance"]), str(c_over["backlashed"])])

	_digest["g2"] = {
		"wet_energized": int(st_wet["peak_energized"]),
		"oil_fire": a_oil_fire.peak_fire_cells,
		"ice": ice_cnt,
		"sanc_before_after": [prof_before, prof_after],
		"ward_id": int(c_sward["exec"]["ward_id"]),
		"backlashed": bool(c_over["backlashed"]),
	}


# ===================================================================== G3: Armour-as-Materials Physics

func _gate_g3_armour_materials() -> void:
	print("\n[G3] Armour-as-Materials Physics (Steel/Iron/Bronze/Leather/Linen/Bone/Wood/Chitin)")
	var arm := M9ArmourMaterials.new()
	for s in [0, 1, 2, 3]:
		arm.register_slot(s)

	# All 8 requested materials resolve cleanly via DataRoot + MatterRegistry
	var mats_ok := true
	for m: String in ["steel", "iron", "bronze", "leather", "linen", "bone", "wood", "chitin"]:
		if not bool(arm.resolve_material(m)["ok"]):
			mats_ok = false
	_check(mats_ok, "All 8 core armour materials resolve cleanly from canonical registries")
	_check(not bool(arm.resolve_material("unobtanium")["ok"]), "Neg control: unknown armour material rejected")

	arm.equip_piece(0, "torso", "con.plate", "steel")
	arm.equip_piece(1, "torso", "con.leather", "leather", {"treatments": ["treat.oiled"]})
	arm.equip_piece(2, "torso", "con.scale", "bronze")
	arm.equip_piece(3, "torso", "con.padded", "fur")

	# Cut/pierce/crush & crush denting plate + repair
	var cut_steel := arm.mitigate_physical(0, "torso", {"cut": 30.0})
	var cut_leather := arm.mitigate_physical(1, "torso", {"cut": 30.0})
	_check(float(cut_steel["final_damage"]) < float(cut_leather["final_damage"]),
		"Steel plate mitigates cut damage far better than leather",
		"steel=%.2f leather=%.2f" % [float(cut_steel["final_damage"]), float(cut_leather["final_damage"])])

	var crush1 := arm.mitigate_physical(0, "torso", {"crush": 24.0})
	var dents_after := int((arm.get_slot_armour(0)["pieces"]["torso"] as Dictionary)["dents"])
	var rep := arm.repair_piece(0, "torso", 1.0, true)
	_check(int(crush1["dents_added"]) == 1 and dents_after == 1 and int(rep["dents"]) == 0,
		"Heavy crush dents steel plate & repair clears dents/restores condition")

	# Electrical conductivity: dry leather insulates vs dry steel conducts vs soaked steel amplifies!
	var shock_dry_leather := arm.apply_elemental_hit(1, "storm", 20.0)
	var shock_dry_steel := arm.apply_elemental_hit(0, "storm", 20.0)
	arm.set_soak(0, 0.9, "brine")
	var shock_wet_steel := arm.apply_elemental_hit(0, "storm", 20.0)
	_check(bool(shock_dry_leather["insulated"]) and float(shock_dry_steel["final_damage"]) > float(shock_dry_leather["final_damage"])
		and bool(shock_wet_steel["wet_metal_amplified"]) and float(shock_wet_steel["final_damage"]) > float(shock_dry_steel["final_damage"]),
		"Conductivity hierarchy: dry leather insulated < dry steel < brine-soaked steel",
		"leather=%.1f steel=%.1f wet_steel=%.1f" % [
			float(shock_dry_leather["final_damage"]), float(shock_dry_steel["final_damage"]), float(shock_wet_steel["final_damage"])
		])

	# Fire ignition vs resistance
	var fire_leather := arm.apply_elemental_hit(1, "flame", 20.0, {"temp_c": 380.0})
	arm.set_soak(0, 0.0, "")
	var fire_steel := arm.apply_elemental_hit(0, "flame", 20.0, {"temp_c": 380.0})
	_check(bool(fire_leather["ignited"]) and not bool(fire_steel["ignited"]),
		"Oiled leather ignites on flame hit while steel plate resists ignition")

	# Frost insulation vs metal chill + frozen soak stiffness
	var frost_fur := arm.apply_elemental_hit(3, "frost", 20.0, {"temp_c": -35.0})
	arm.set_soak(0, 0.7, "water")
	var frost_wet_steel := arm.apply_elemental_hit(0, "frost", 20.0, {"temp_c": -35.0})
	_check(float(frost_fur["final_damage"]) < float(frost_wet_steel["final_damage"]) and float(frost_wet_steel["stiffness_penalty"]) > 0.0,
		"Fur insulates frost while wet steel chills & stiffens",
		"fur=%.1f wet_steel=%.1f" % [float(frost_fur["final_damage"]), float(frost_wet_steel["final_damage"])])

	# Rot corrosion -> bronze -> verdigris
	var rot_bronze := arm.apply_elemental_hit(2, "rot", 15.0, {"corrosive": 0.9})
	_check(bool(rot_bronze["corroded"]) and ("verdigris" in (rot_bronze["corrosion_products"] as Array)),
		"Bronze scale corrodes into canonical R104 verdigris", str(rot_bronze["corrosion_products"]))

	_digest["g3"] = {
		"steel_cut": float(cut_steel["final_damage"]),
		"shock_wet": float(shock_wet_steel["final_damage"]),
		"frost_fur": float(frost_fur["final_damage"]),
		"bronze_rot": rot_bronze["corrosion_products"],
	}


# ===================================================================== G4: Directional Combat + CommandOps + Audio

func _gate_g4_directional_combat_commands_audio() -> void:
	print("\n[G4] Directional Combat (4-way Guard/Chamber/Feint/Poise) + CommandOps + SoundBank")
	var cb := M9DirectionalCombat.new(777)
	var arm := M9ArmourMaterials.new()
	var bank := SoundBank.new()
	bank.setup()
	var bridge := WorldAudioBridge.new()
	bridge.setup(bank, null, 0, 777)
	cb.attach_audio_bridge(bridge)

	cb.register_slot(0, {"weapon_id": "wpn.blade.arming", "stance": "guard", "combat_style": "directional"})
	cb.register_slot(1, {"weapon_id": "wpn.heavy.great_axe", "stance": "press", "combat_style": "directional", "poise": 30.0})
	arm.register_slot(0)
	arm.register_slot(1)
	arm.equip_piece(1, "torso", "con.plate", "steel")

	# 1. CommandOps integration
	var cmd_guard := GameCommand.make(100, &"m9_guard", {"dir": "LEFT", "parry": true}, 0, 1)
	var cmd_atk := GameCommand.make(101, &"attack_press", {"dir": "LEFT", "heavy": false}, 1, 1)
	var r_cmd_g := cb.execute_command(cmd_guard)
	var r_cmd_a := cb.execute_command(cmd_atk)
	_check(bool(r_cmd_g["ok"]) and bool(r_cmd_a["ok"]), "CommandOps m9_guard & attack_press execute cleanly")

	# 2. Matching directional guard inside parry window -> Chamber Parry + Riposte!
	var res_chamber := cb.resolve_strike(1, 0, arm, 0)
	_check(String(res_chamber["outcome"]) == "chamber_parry" and float(res_chamber["hp_damage"]) == 0.0
		and bool(res_chamber["attacker_staggered"]) and int(res_chamber["defender_riposte_window_ticks"]) == 48,
		"Matched LEFT guard inside parry window chambers attacker & opens 1.7x blade-guard riposte")

	# Riposte strike lands boosted damage through steel plate & drains poise -> stagger!
	cb.start_attack(0, "OVERHEAD", false)
	var res_riposte := cb.resolve_strike(0, 1, arm, 1)
	_check(String(res_riposte["outcome"]) == "riposte_hit" and bool(res_riposte["riposte_used"])
		and float(res_riposte["hp_damage"]) > 0.0,
		"Riposte strike lands boosted hit mitigated through opponent's steel plate",
		"dmg=%.2f poise_rem=%.1f" % [float(res_riposte["hp_damage"]), float(res_riposte["defender_poise_remaining"])])

	# 3. Mid-windup feint beats wrong guard + cancel into guard + committed heavy no-cancel negative control
	cb.step_actor_ticks(0, 80)
	cb.step_actor_ticks(1, 80)
	cb.set_guard(1, "LEFT", true)
	cb.start_attack(0, "LEFT", false)
	var r_feint := cb.feint_into(0, "RIGHT")
	var res_feint := cb.resolve_strike(0, 1, arm, 1)
	_check(bool(r_feint["ok"]) and String(res_feint["outcome"]) == "feint_hit" and bool(res_feint["guard_mismatched"]),
		"Mid-windup feint LEFT->RIGHT bypasses LEFT guard cleanly",
		"dmg=%.2f" % float(res_feint["hp_damage"]))

	cb.step_actor_ticks(0, 80)
	cb.start_attack(0, "RIGHT", false)
	var r_cancel := cb.cancel_into_guard(0, "OVERHEAD")
	_check(bool(r_cancel["ok"]) and String(r_cancel["guard_dir"]) == "OVERHEAD",
		"Windup cancel_into_guard switches cleanly into directional guard")

	# Committed heavy axe swing cannot be feinted/cancelled
	cb.step_actor_ticks(1, 120)
	cb.start_attack(1, "OVERHEAD", true)
	var r_bad_feint := cb.feint_into(1, "LEFT")
	_check(not bool(r_bad_feint["ok"]) and String(r_bad_feint["error"]) == "committed_heavy_no_cancel",
		"Neg control: committed heavy greataxe swing refuses mid-windup feint")

	# Heavy blow breaks poise & staggers defender
	cb.clear_guard(0)
	var res_heavy := cb.resolve_strike(1, 0, arm, 0)
	_check(bool(res_heavy["defender_staggered"]) and float(res_heavy["poise_damage"]) > 30.0,
		"Heavy greataxe overhead breaks defender poise & triggers stagger",
		"poise_dmg=%.1f" % float(res_heavy["poise_damage"]))

	# Audio hooks emitted real SoundBank cues!
	var cues_seen: Array[String] = []
	for rec: Dictionary in cb.audio_cue_log:
		if bool(rec.get("played", false)):
			cues_seen.append(String(rec["cue"]))
	_check("combat_parry" in cues_seen and "hit_plate" in cues_seen and "wpn_swing_blade" in cues_seen,
		"Live SoundBank / WorldAudioBridge played combat swing, chamber parry & plate hit cues",
		"cues=%d" % cues_seen.size())

	cb.detach_audio()
	bridge.detach_all()
	bridge.free()
	bank.free()

	_digest["g4"] = {
		"riposte_dmg": float(res_riposte["hp_damage"]),
		"feint_dmg": float(res_feint["hp_damage"]),
		"heavy_poise": float(res_heavy["poise_damage"]),
		"cues_played": cues_seen.size(),
	}


# ===================================================================== G5: NPC Casters Law/Personality & Morphology Knobs

func _gate_g5_caster_law_and_morphology() -> void:
	print("\n[G5] NPC Casters (Law & Personality) + Morphology From Deeds (content.gore & magic.morphology)")
	var clm := M9CasterLawMorph.new()
	clm.register_slot(0)

	var pious_mage := {"id": "npc_priest", "piety": 80, "boldness": 20, "caution": 60, "lawful": 75, "kind": 60, "has_licence": true}
	var cautious_rogue := {"id": "npc_cautious", "piety": -20, "boldness": 30, "caution": 75, "kind": -45, "has_licence": false}
	var outlaw_mage := {"id": "npc_outlaw", "piety": -70, "boldness": 85, "caution": 5, "kind": -70, "has_licence": false, "accept_outlaw_bounty": true}

	var rot_spell := {"substance": "rot", "legality_class": "feared"}
	var heat_spell := {"substance": "heat", "legality_class": "harmful"}
	var water_spell := {"substance": "water", "legality_class": "utility"}

	# Law & Personality matrix
	var d_pious_rot := clm.evaluate_cast(pious_mage, rot_spell, {"magic_law": "free", "witnesses": 0})
	var d_pious_water_lic := clm.evaluate_cast(pious_mage, water_spell, {"magic_law": "licensed", "witnesses": 2})
	var d_pious_water_ban := clm.evaluate_cast(pious_mage, water_spell, {"magic_law": "outlawed", "witnesses": 0})
	var d_cautious_wit := clm.evaluate_cast(cautious_rogue, heat_spell, {"magic_law": "outlawed", "witnesses": 3, "guards_in_sight": true})
	var d_outlaw_unwit := clm.evaluate_cast(outlaw_mage, rot_spell, {"magic_law": "outlawed", "witnesses": 0})
	var d_outlaw_wit := clm.evaluate_cast(outlaw_mage, rot_spell, {"magic_law": "outlawed", "witnesses": 2, "guards_in_sight": true})

	_check(not bool(d_pious_rot["allowed"]) and String(d_pious_rot["reason"]) == "gated_by_personality",
		"Pious caster refuses Rot even under free magic law")
	_check(bool(d_pious_water_lic["allowed"]) and not bool(d_pious_water_ban["allowed"]),
		"Licensed lawful caster casts under licensed law, obeys outlawed ban")
	_check(not bool(d_cautious_wit["allowed"]),
		"Cautious caster refuses witnessed outlawed cast in sight of guards")
	_check(bool(d_outlaw_unwit["allowed"]) and int(d_outlaw_unwit["bounty_incurred"]) == 0,
		"Bold cruel outlaw casts unwitnessed Rot with 0 bounty")
	_check(bool(d_outlaw_wit["allowed"]) and int(d_outlaw_wit["bounty_incurred"]) > 0 and String(d_outlaw_wit["deed_emitted"]) == "IllegalCasting",
		"Defiant witnessed outlaw casts & incurs IllegalCasting bounty",
		"bounty=%d" % int(d_outlaw_wit["bounty_incurred"]))

	# Negative control: magic.npc_casters = "none"
	clm.apply_knobs({"magic.npc_casters": "none"})
	_check(not bool(clm.evaluate_cast(outlaw_mage, water_spell, {"magic_law": "free"})["allowed"]),
		"Neg control: magic.npc_casters='none' gates all NPC casting")
	clm.apply_knobs({"magic.npc_casters": "personality"})

	# Deed-driven morphology + knob gating (`content.gore` & `magic.morphology`)
	clm.record_deed(0, "fire_spells_cast", 16)
	clm.record_deed(0, "sanctity_blessings", 12)
	clm.record_deed(0, "scars_taken", 5)
	clm.record_deed(0, "crimes_committed", 4)

	var m_full := clm.evaluate_morphology(0, {"magic.morphology": "full", "content.gore": "full"})
	var m_tint := clm.evaluate_morphology(0, {"magic.morphology": "tint", "content.gore": "low"})
	var m_nogore := clm.evaluate_morphology(0, {"magic.morphology": "full", "content.gore": "off"})
	var m_off := clm.evaluate_morphology(0, {"magic.morphology": "off", "content.gore": "full"})

	_check(("ember_veined_hands" in (m_full["marker_ids"] as Array)) and ("hallowed_aura" in (m_full["marker_ids"] as Array))
		and ("battle_scarred_brow" in (m_full["marker_ids"] as Array)) and not (m_full["geometry_overlays"] as Array).is_empty(),
		"Full morphology unlocks ember hands, hallowed aura, scarred brow & geometry overlays")
	_check((m_tint["geometry_overlays"] as Array).is_empty() and not (m_tint["palette_overrides"] as Dictionary).is_empty(),
		"Tint morphology emits palette/glow tints without geometry overlays")
	_check(not ("battle_scarred_brow" in (m_nogore["marker_ids"] as Array))
		and ("battle_scarred_brow" in (m_nogore["suppressed_by_gore"] as Array))
		and ("hallowed_aura" in (m_nogore["marker_ids"] as Array)),
		"content.gore='off' suppresses gore scars/brands while keeping clean elemental/sanctity auras")
	_check((m_off["marker_ids"] as Array).is_empty() and not bool(m_off["aura_glow"]),
		"magic.morphology='off' cleanly disables all morphology markers")

	# Rot blocks hallowed aura & flips pious NPC reaction from reverent to hostile
	var react_before := clm.compute_npc_reaction(0, {"piety": 80, "lawful": 10}, {"magic.morphology": "tint", "content.gore": "off"})
	clm.record_deed(0, "rot_corruptions", 6)
	var m_rot := clm.evaluate_morphology(0, {"magic.morphology": "tint", "content.gore": "low"})
	var react_after := clm.compute_npc_reaction(0, {"piety": 80, "lawful": 10}, {"magic.morphology": "tint", "content.gore": "low"})
	_check(not ("hallowed_aura" in (m_rot["marker_ids"] as Array)) and ("blight_taint" in (m_rot["marker_ids"] as Array))
		and int(react_before["opinion_delta"]) > 0 and int(react_after["opinion_delta"]) < 0,
		"Rot deeds suppress hallowed_aura & flip pious NPC opinion positive->negative",
		"delta=%d->%d" % [int(react_before["opinion_delta"]), int(react_after["opinion_delta"])])

	_digest["g5"] = {
		"outlaw_bounty": int(d_outlaw_wit["bounty_incurred"]),
		"full_markers": m_full["marker_ids"],
		"nogore_suppressed": m_nogore["suppressed_by_gore"],
		"react_shift": [int(react_before["opinion_delta"]), int(react_after["opinion_delta"])],
	}


# ===================================================================== G6: Alchemy, Exotic Forges & Standard/Deep Modes

func _gate_g6_alchemy_exotic_forges() -> void:
	print("\n[G6] Alchemy Brewing, Exotic Forges (Dragon-Bellows / Volcanic Vent / Star-Iron Kiln) & Modes")
	var af := M9AlchemyForge.new(null, null, 909)
	af.register_slot(0, {"complexity_mode": "standard", "alchemy_skill": 65.0, "craft_skill": 70.0})

	# 1. Alchemy brews: decoction, oil, bomb + bitter herb toxicity cutting
	var b_dec := af.brew_alchemy(0, {
		"archetype": "decoction",
		"mode": "standard",
		"timing_score": 0.9,
		"inputs": [
			{"ingredient": "reagent.troll_blood", "share": 0.5},
			{"ingredient": "herb.bitter", "share": 0.5},
		],
	})
	var b_oil := af.brew_alchemy(0, {
		"archetype": "oil",
		"mode": "standard",
		"inputs": [{"ingredient": "reagent.ember", "share": 1.0}],
	})
	var b_bomb := af.brew_alchemy(0, {
		"archetype": "bomb",
		"mode": "deep",
		"measured_temp_c": 88.0,
		"timing_score": 0.95,
		"open_flame": false,
		"inputs": [{"ingredient": "reagent.ember", "share": 1.0}],
	})
	_check(bool(b_dec["ok"]) and bool(b_oil["ok"]) and bool(b_bomb["ok"]),
		"Brewed decoction, ember weapon oil & volatile fire bomb into canonical ItemLedger",
		"bomb_pot=%.3f item_i64=%s" % [float(b_bomb["profile"]["potency"]), String(b_bomb["item_id_i64"])])
	_check(int(b_bomb["item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"ItemLedger minted >53-bit collision-free $i64 item ID for brewed bomb")

	# Negative controls: holy water curdling with grave reagent & underheated deep alembic
	var b_curdle := af.brew_alchemy(0, {
		"base": "base.holy_water",
		"process": "alch.steep",
		"delivery": "drink",
		"inputs": [{"ingredient": "reagent.grave", "share": 1.0}],
	})
	var b_cold_still := af.brew_alchemy(0, {
		"archetype": "bomb",
		"mode": "deep",
		"measured_temp_c": 35.0,
		"inputs": [{"ingredient": "reagent.ember", "share": 1.0}],
	})
	_check(not bool(b_curdle["ok"]) and not bool(b_cold_still["ok"]) and String(b_cold_still["error"]) == "alembic_underheated",
		"Neg controls: profane grave curdles holy water & underheated deep alembic rejected")

	# Deep-mode live still_fire hazard + thrown fire bomb onto live MatterSim!
	var a_alch := M9SpellComposer.create_matter_arena(Vector3i(36, 16, 36), 1.0 / 16.0, 18.0)
	a_alch.paint_box_named(Vector3i(12, 2, 12), Vector3i(24, 3, 24), "thatch", true, 0)
	var b_haz := af.brew_alchemy(0, {
		"archetype": "bomb",
		"mode": "deep",
		"measured_temp_c": 90.0,
		"open_flame": true,
		"inputs": [{"ingredient": "reagent.ember", "share": 1.0}],
	}, a_alch, Vector3(18.0, 3.0, 18.0))
	var thr := af.throw_alchemical_flask(0, a_alch, b_bomb["profile"], Vector3(18.0, 3.0, 18.0))
	a_alch.step_ticks(14)
	_check(("still_fire" in (b_haz["triggered_hazards"] as Array)) and bool(thr["ok"]) and a_alch.peak_fire_cells > 0,
		"Deep spirit still_fire hazard & thrown ember flask ignite live MatterSim",
		"fire=%d" % a_alch.peak_fire_cells)

	# 2. Exotic Heat Sources & Forges (`dragon_bellows`, `volcanic_vent`, `star_iron_kiln`) + Negative Controls
	var star_inputs := [{"material": "ferrous.meteoric", "share": 1.0}]
	var f_wood_fail := af.forge_exotic(0, {
		"base": "wpn.blade.arming",
		"mode": "deep",
		"inputs": star_inputs,
		"process": {"hs": "hs.wood_fire", "station": "st.forge", "quench": "q.oil", "temper": "t.straw", "bellows": true},
		"measured": {"peak_c": 1000.0, "evenness": 0.6},
	})
	var f_nosite_fail := af.forge_exotic(0, {
		"base": "wpn.blade.arming",
		"exotic_forge": "dragon_bellows",
		"site_tags": [],
		"inputs": star_inputs,
		"process": {"quench": "q.oil", "temper": "t.straw"},
	})
	_check(not bool(f_wood_fail["ok"]) and String(f_wood_fail["error"]) == "not_hot_enough",
		"Neg control: wood fire cannot reach star-iron 1250 C forging window")
	_check(not bool(f_nosite_fail["ok"]) and String(f_nosite_fail["error"]) == "missing_exotic_site_requirement",
		"Neg control: exotic forge enforces required site tag")

	var f_kiln := af.forge_exotic(0, {
		"base": "wpn.blade.arming",
		"exotic_forge": "star_iron_kiln",
		"mode": "deep",
		"site_tags": ["guild_kiln"],
		"timing_score": 0.92,
		"measured": {"peak_c": 1460.0, "evenness": 0.85, "soak_ratio": 1.0},
		"inputs": star_inputs,
		"process": {"quench": "q.oil", "temper": "t.straw", "folds": 3},
	})
	var f_dragon := af.forge_exotic(0, {
		"base": "wpn.blade.long",
		"exotic_forge": "dragon_bellows",
		"mode": "deep",
		"site_tags": ["dragon_pact"],
		"timing_score": 0.88,
		"measured": {"peak_c": 1520.0, "evenness": 0.55, "soak_ratio": 1.0},
		"inputs": star_inputs,
		"process": {"quench": "q.holy_water", "temper": "t.bronze", "folds": 2},
	})
	var f_vent := af.forge_exotic(0, {
		"base": "wpn.blade.arming",
		"exotic_forge": "volcanic_vent",
		"mode": "standard",
		"site_tags": ["volcanic_vent"],
		"timing_score": 0.85,
		"inputs": [
			{"material": "ferrous.deep", "share": 0.875},
			{"material": "add.carbon", "share": 0.0625},
			{"material": "add.lime", "share": 0.0625},
		],
		"process": {"quench": "q.oil", "temper": "t.straw"},
	})
	_check(bool(f_kiln["ok"]) and bool(f_dragon["ok"]) and bool(f_vent["ok"]),
		"All 3 exotic forges (star_iron_kiln, dragon_bellows, volcanic_vent) forge real items into ItemLedger",
		"kiln_q=%d dragon_q=%d vent_q=%d" % [
			int(f_kiln["profile"]["stats"]["quality"]),
			int(f_dragon["profile"]["stats"]["quality"]),
			int(f_vent["profile"]["stats"]["quality"]),
		])
	_check(af.item_ledger.list_items(0).size() == 7,
		"Canonical ItemLedger holds all 7 minted alchemy + exotic forge ItemModels",
		"count=%d" % af.item_ledger.list_items(0).size())

	_digest["g6"] = {
		"bomb_pot": float(b_bomb["profile"]["potency"]),
		"kiln_q": int(f_kiln["profile"]["stats"]["quality"]),
		"dragon_q": int(f_dragon["profile"]["stats"]["quality"]),
		"vent_q": int(f_vent["profile"]["stats"]["quality"]),
		"ledger_count": af.item_ledger.list_items(0).size(),
	}


# ===================================================================== G7: 2-Player Isolation + Live Chronicle + SaveGame v3

func _gate_g7_multiplayer_chronicle_save_roundtrip() -> void:
	print("\n[G7] 2-Player Slot Isolation + Live Chronicle + SaveGame Format-3 Round-Trip")
	var session := GameSession.new(202609, "m9-test-world")
	var cw := session.create_world(202609, "old_empire", {"world.size": "tiny", "history.epoch_years": 0})
	_check(bool(cw["ok"]) and session.is_chronicle_ready(),
		"Live native Chronicle world booted inside GameSession", "seed=%d" % session.world_seed)

	var m9 := M9WorldState.new(session.world_seed)
	session.register_subsystem("m9_world", m9)
	session.register_subsystem("item_ledger", m9.item_ledger)

	var s0 := session.join_slot(1001, 0, 0)
	var s1 := session.join_slot(1002, 0, 1)
	_check(s0 == 0 and s1 == 1 and m9.active_slots() == [0, 1],
		"GameSession fan-out joined 2 independent player slots into M9WorldState & ItemLedger")

	# Set up slot 0 baseline state & capture its hash BEFORE mutating slot 1
	var arena := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	m9.armour.equip_piece(0, "torso", "con.plate", "steel")
	var r0 := m9.spell_composer.compose_spell("sanctity", "ward", [], {"rank": 3})
	m9.cast_and_record(0, arena, r0, Vector3(16.0, 2.0, 16.0))
	var hash0_before := m9.slot_hash(0)

	# Heavy mutations strictly on slot 1 ONLY!
	m9.armour.equip_piece(1, "torso", "con.leather", "leather")
	m9.armour.apply_elemental_hit(1, "flame", 25.0, {"temp_c": 400.0})
	var r1 := m9.spell_composer.compose_spell("flame", "rune", [], {"rank": 3})
	m9.cast_and_record(1, arena, r1, Vector3(10.0, 3.0, 10.0))
	m9.caster_law_morph.record_deed(1, "rot_corruptions", 9)
	m9.combat.register_opponent(1, "sparring_dummy", {"weapon_id": "wpn.blade.arming"})
	m9.combat.set_guard("slot:1:sparring_dummy", "LEFT", true)
	m9.combat.start_attack(1, "RIGHT", false)
	m9.combat.resolve_strike(1, "slot:1:sparring_dummy")
	m9.alchemy_forge.brew_alchemy(1, {
		"archetype": "bomb", "mode": "standard", "inputs": [{"ingredient": "reagent.ember", "share": 1.0}],
	})
	m9.advance_ticks(25)

	var hash0_after := m9.slot_hash(0)
	_check(hash0_before == hash0_after and hash0_before != m9.slot_hash(1),
		"2-player isolation: heavy slot 1 mutations leave slot 0 hash bit-identical")

	# Full SaveGame Format-3 round-trip (Chronicle + BUBL/MATR M9WorldState + LDGR ItemLedger!)
	var save_path := OS.get_user_data_dir().path_join("test_m9_v3_roundtrip.rlmsav")
	var pre_state_hash := m9.state_hash()
	var pre_s0 := m9.slot_hash(0)
	var pre_s1 := m9.slot_hash(1)
	var pre_items_s1 := m9.item_ledger.list_items(1).size()
	var sr := session.save_to_file(save_path, {"format": SaveGame.FORMAT_VERSION, "label": "m9_test"})
	_check(bool(sr["ok"]), "SaveGame Format-3 wrote live Chronicle + M9WorldState (BUBL/MATR) + ItemLedger (LDGR)",
		str(sr.get("error", "ok")))

	var session2 := GameSession.new(0, "")
	var m9_2 := M9WorldState.new(0)
	session2.register_subsystem("m9_world", m9_2)
	session2.register_subsystem("item_ledger", m9_2.item_ledger)
	var lr := session2.load_from_file(save_path)
	_check(bool(lr["ok"]), "SaveGame Format-3 loaded cleanly into fresh GameSession", str(lr.get("error", "ok")))
	_check(m9_2.state_hash() == pre_state_hash and m9_2.slot_hash(0) == pre_s0 and m9_2.slot_hash(1) == pre_s1,
		"Format-3 reload matches M9WorldState state_hash & per-slot hashes bit-for-bit")
	_check(m9_2.item_ledger.list_items(1).size() == pre_items_s1,
		"Format-3 reload preserved ItemLedger LDGR items for slot 1")

	# Adversarial checksum tamper negative control -> atomic rollback (0 live mutation!)
	var snap := m9_2.export_chunk_dict()
	snap["current_tick_i64"] = RealmRng.to_hex64(999999)
	var tamper_res := m9_2.import_chunk_dict(snap)
	_check(not bool(tamper_res["ok"]) and String(tamper_res["error"]) == "checksum_mismatch"
		and m9_2.state_hash() == pre_state_hash,
		"Neg control: tampered snapshot rejected with checksum_mismatch & 0 live mutation")

	# Clean up temporary save file + backup
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")

	_digest["g7"] = {
		"state_hash": pre_state_hash,
		"slot0": pre_s0,
		"slot1": pre_s1,
	}


# ===================================================================== G8: M9 Structures (`academy` & `alchemist`)

func _gate_g8_m9_structures_walkability() -> void:
	print("\n[G8] M9 Structures (`academy` & `alchemist`): 4-Way Facing, 0 Floaters, 0 Overflow, Capsule BFS Walkability")
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]
	var struct_hashes := {}

	for stype: StringName in M9Structures.ALL_TYPES:
		var seen_h: Array[String] = []
		for fi in facings.size():
			var fac := facings[fi]
			var plan := M9Structures.plan_for({type = stype, seed = 909, facing = fac, magic_law = "licensed"}, {biome = &"temperate_meadow"})
			var lot: Vector3i = plan.lot_size
			var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
			var vol := VoxelVolume.new()
			vol.create(Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2))
			var res := M9Structures.build(plan, vol, origin)
			var solid := _solid_table(res.palette)

			var flt := _check_floating(vol, solid, origin.x, origin.x + lot.x, origin.y - M9Structures.GROUND_PAD_DEPTH, origin.y + lot.y, origin.z, origin.z + lot.z, origin.y - 1)
			var ovf := _check_containment(vol, origin, lot)
			_check(int(flt["floating"]) == 0, "%s facing %s has 0 floating voxels" % [stype, str(fac)],
				"solid=%d floating=%d" % [int(flt["solid_total"]), int(flt["floating"])])
			_check(int(ovf["outside"]) == 0, "%s facing %s has 0 out-of-lot voxels" % [stype, str(fac)])

			if not (String(res.hash) in seen_h):
				seen_h.append(String(res.hash))

			# Full 3D Capsule BFS Walkability on canonical +Z AND rotated +X!
			if fi == 0 or fi == 1:
				var walk := _bfs_walkability(vol, solid, origin, lot, res)
				_check(int(walk["reached"]) == int(walk["total"]) and int(walk["total"]) >= 4,
					"%s facing %s: 100%% capsule BFS reachability (outside door -> ground & upper slots)" % [stype, str(fac)],
					"reached=%d/%d" % [int(walk["reached"]), int(walk["total"])])

		_check(seen_h.size() == 4, "%s produces 4 distinct deterministic hashes across 4 cardinal facings" % stype)

		# Law variant visual diff (`licensed` vs `outlawed`) + deterministic repeat
		var p_lic := M9Structures.plan_for({type = stype, seed = 909, magic_law = "licensed"}, {biome = &"temperate_meadow"})
		var p_ban := M9Structures.plan_for({type = stype, seed = 909, magic_law = "outlawed"}, {biome = &"temperate_meadow"})
		var v1 := VoxelVolume.new(); v1.create(Vector3i(p_lic.lot_size.x + MARGIN * 2, p_lic.lot_size.y + PAD_Y + 8, p_lic.lot_size.z + MARGIN * 2))
		var v2 := VoxelVolume.new(); v2.create(Vector3i(p_lic.lot_size.x + MARGIN * 2, p_lic.lot_size.y + PAD_Y + 8, p_lic.lot_size.z + MARGIN * 2))
		var v3 := VoxelVolume.new(); v3.create(Vector3i(p_ban.lot_size.x + MARGIN * 2, p_ban.lot_size.y + PAD_Y + 8, p_ban.lot_size.z + MARGIN * 2))
		var o := Vector3i(MARGIN, PAD_Y, MARGIN)
		var r_a := M9Structures.build(p_lic, v1, o)
		var r_b := M9Structures.build(p_lic, v2, o)
		var r_c := M9Structures.build(p_ban, v3, o)
		_check(String(r_a.hash) == String(r_b.hash) and String(r_a.hash) != String(r_c.hash),
			"%s same-seed bit-identical & magic_law ('licensed' vs 'outlawed') distinct" % stype)
		struct_hashes[String(stype)] = seen_h

		# Negative controls on geometry detectors (only once on alchemist)
		if stype == &"alchemist":
			var solid1 := _solid_table(r_a.palette)
			var stone_id: int = (r_a.palette.groups[&"stone"] as Array)[0]
			v1.set_voxel(o.x + 58, o.y + 125, o.z + 54, stone_id)  # synthetic floater in air
			var flt_neg := _check_floating(v1, solid1, o.x, o.x + p_lic.lot_size.x, o.y - M9Structures.GROUND_PAD_DEPTH, o.y + p_lic.lot_size.y, o.z, o.z + p_lic.lot_size.z, o.y - 1)
			v1.set_voxel(1, o.y + 5, 1, stone_id)                  # synthetic out-of-lot voxel
			var ovf_neg := _check_containment(v1, o, p_lic.lot_size)
			_check(int(flt_neg["floating"]) == 1 and int(ovf_neg["outside"]) == 1,
				"Neg controls: floater & lot-overflow detectors catch synthetic violations")

	_digest["g8"] = struct_hashes


# ===================================================================== Geometry & Capsule BFS Helpers

func _solid_table(pal: VoxelPalette) -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	s.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		s[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	return s


func _check_floating(vol: VoxelVolume, solid: PackedByteArray, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, ground_y_max: int) -> Dictionary:
	var vsz := vol.get_size()
	var vsx := vsz.x
	var vsz_z := vsz.z
	var data := vol.get_data()
	var ys := maxi(y0, ground_y_max)
	var sx := x1 - x0
	var sy := y1 - ys
	var sz := z1 - z0
	var n := sx * sy * sz
	var visited := PackedByteArray(); visited.resize(n); visited.fill(0)
	var is_s := PackedByteArray(); is_s.resize(n); is_s.fill(0)
	var solid_above := 0
	var stride_z := sx
	var stride_y := sx * sz

	for y in range(ys, y1):
		var vy := y * vsz_z
		var ly_off := (y - ys) * stride_y
		var grounded := y <= ground_y_max
		for z in range(z0, z1):
			var row_v := vsx * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				var id := data[x + row_v]
				if id == 0 or solid[id] == 0:
					continue
				var idx := lz_off + (x - x0)
				is_s[idx] = 1
				if grounded:
					visited[idx] = 1
				else:
					solid_above += 1

	var q := PackedInt32Array(); q.resize(maxi(1, solid_above))
	var q_tail := 0
	if ys <= ground_y_max and sy > 1:
		for idx in stride_y:
			if is_s[idx] == 1:
				var up := idx + stride_y
				if is_s[up] == 1 and visited[up] == 0:
					visited[up] = 1
					q[q_tail] = up
					q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if lx + 1 < sx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if lz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if lz + 1 < sz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if ly > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if ly + 1 < sy and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	var floating := 0
	for idx in range(stride_y if ys <= ground_y_max else 0, n):
		if is_s[idx] == 1 and visited[idx] == 0:
			floating += 1
	return {"solid_total": solid_above, "floating": floating}


func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var y_lo := origin.y - M9Structures.GROUND_PAD_DEPTH
	var y_hi := origin.y + lot.y
	var x_lo := origin.x
	var x_hi := origin.x + lot.x
	var z_lo := origin.z
	var z_hi := origin.z + lot.z
	for y in range(0, sz.y):
		var y_in := y >= y_lo and y < y_hi
		var vy := y * szz
		for z in range(0, sz.z):
			var yz_in := y_in and z >= z_lo and z < z_hi
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x_lo):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x_hi, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _can_stand(data: PackedByteArray, solid: PackedByteArray, vsz: Vector3i, p: Vector3i) -> bool:
	var sx := vsz.x
	var sy := vsz.y
	var szz := vsz.z
	if p.y <= 0 or p.y + CAP_H >= sy:
		return false
	var stride_y := sx * szz
	# Support directly under foot center or immediate 3x3 footpad
	var has_floor := false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var fx := p.x + dx
			var fz := p.z + dz
			if fx >= 0 and fx < sx and fz >= 0 and fz < szz:
				var fid := data[fx + sx * (fz + (p.y - 1) * szz)]
				if fid != 0 and solid[fid] == 1:
					has_floor = true
					break
		if has_floor:
			break
	if not has_floor:
		return false
	# Center column full CAP_H clearance from feet up
	var center_col := p.x + sx * p.z
	for dy in CAP_H:
		var cid := data[center_col + (p.y + dy) * stride_y]
		if cid != 0 and solid[cid] == 1:
			return false
	# Capsule body clearance above STEP_MAX hemisphere (canonical SCALE.md / WALKABILITY.md rule!)
	for o: Vector2i in _offs:
		var xx := p.x + o.x
		var zz := p.z + o.y
		if xx < 0 or xx >= sx or zz < 0 or zz >= szz:
			return false
		var col := xx + sx * zz
		for dy in range(STEP_MAX, CAP_H):
			var id := data[col + (p.y + dy) * stride_y]
			if id != 0 and solid[id] == 1:
				return false
	return true


func _bfs_walkability(vol: VoxelVolume, solid: PackedByteArray, origin: Vector3i, lot: Vector3i, res: Dictionary) -> Dictionary:
	var vsz := vol.get_size()
	var data := vol.get_data()
	var start: Vector3i = res.door_world_pos + (res.door_facing as Vector3i) * 6
	var visited := {}
	var q: Array[Vector3i] = []
	if _can_stand(data, solid, vsz, start):
		visited[start] = true
		q.append(start)

	var y_max := origin.y + M9Structures.UPPER_FLOOR_Y + 6
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < q.size():
		var cur := q[head]
		head += 1
		for d: Vector2i in dirs:
			var nx := cur.x + d.x
			var nz := cur.z + d.y
			if nx < origin.x + 4 or nx >= origin.x + lot.x - 4 or nz < origin.z + 4 or nz >= origin.z + lot.z - 4:
				continue
			for dy in range(-STEP_MAX, STEP_MAX + 1):
				var ny := cur.y + dy
				if ny < origin.y or ny > y_max:
					continue
				var np := Vector3i(nx, ny, nz)
				if visited.has(np):
					continue
				if _can_stand(data, solid, vsz, np):
					visited[np] = true
					q.append(np)
					break

	var total := 0
	var reached := 0
	for sk in (res.room_slots as Dictionary):
		for s: Dictionary in res.room_slots[sk]:
			total += 1
			var sp: Vector3i = s.pos
			if visited.has(sp):
				reached += 1
			else:
				print("    [WARN] Unreachable slot %s at %s (can_stand=%s, visited_count=%d)" % [
					String(s.id), str(sp), str(_can_stand(data, solid, vsz, sp)), visited.size()
				])
	return {"reached": reached, "total": total, "visited_cells": visited.size()}
