extends SceneTree
## Step 3a Integrated Crafting Gate Suite (M5 Crafting + RealmRng + CommandOps + SaveGame LDGR + GameSession)
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/tests/test_crafting_integrated.gd
## Exit code = number of failed checks (0 = PASS).

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player ', "a static player variable"],
	[r'static var (local_)?(player|controller)s?\s*[:=]', "a static player/controller store"],
	[r'static var player_\w+', "a static per-player store"],
	[r'/root/(Player|player)', "a fixed /root/Player path"],
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "a node path to Player"],
	[r'get_first_node_in_group\(&?"player"\)', "the player group lookup"],
	[r'add_to_group\(&?"player"\)', "a player group"],
	[r'PlayerController\.(instance|current|singleton)', "a controller singleton"],
	[r'Engine\.(register|get)_singleton\(&?"Player', "an engine singleton for the player"],
	[r'\b(is_local_player|local_player)\b', "a local-player flag in sim code"],
]

const UNSEEDED_RNG_PATTERNS := [
	[r'\brandf\s*\(', "raw randf()"],
	[r'\brandi\s*\(', "raw randi()"],
	[r'\brandfn\s*\(', "raw randfn()"],
	[r'\brandf_range\s*\(', "raw randf_range()"],
	[r'\brandi_range\s*\(', "raw randi_range()"],
	[r'\brandomize\s*\(', "raw randomize()"],
	[r'\bRandomNumberGenerator\b', "RandomNumberGenerator instead of RealmRng"],
	[r'\bvar_to_bytes\b', "forbidden var_to_bytes"],
	[r'\bstore_var\b', "forbidden store_var"],
]

var checks: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func check(gate: String, ok: bool, msg: String) -> void:
	checks.append({"gate": gate, "ok": ok, "msg": msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + "[%s] %s" % [gate, msg])


func _run() -> void:
	print("=== STEP 3a INTEGRATED CRAFTING, CRAFTPROFILES & LDGR GATES ===")
	var t0 := Time.get_ticks_msec()

	var data := CraftingData.new()
	_gate_c1_data_and_parity(data)
	_gate_c2_physics_monotonicity(data)
	_gate_c3_cooking_and_alchemy(data)
	_gate_c4_history_and_loot(data)
	_gate_c5_multiplayer_and_lint(data)
	var final_hash_hex := _gate_c6_save_load_determinism(data)
	_gate_c7_adversarial_and_formula_regressions(data)
	var integ_hash_hex := _gate_c8_ldgr_savegame_and_commandops(data)

	var fails := 0
	for c: Dictionary in checks:
		if not bool(c.ok):
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	var combined_digest := RealmRng.hash_variant({
		"ledger_hash": final_hash_hex,
		"integ_hash": integ_hash_hex,
		"total": checks.size(),
		"passed": checks.size() - fails,
	})
	print("CRAFTING_DIGEST=%s" % combined_digest)
	print("INTEGRATED CRAFTING GATES: %s (%d/%d passed, %d ms)" % [
		"PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


# ------------------------------------------------------------------------------
# Gate C1: Full data/crafting/*.json + loot.json load, R104 refs, examples & 37 biomes parity
# ------------------------------------------------------------------------------
func _gate_c1_data_and_parity(data: CraftingData) -> void:
	print("-- Gate C1: Data Load, R104 Resolution, examples.json & 37-Biome Parity (+ Neg Controls) --")
	var integ := data.validate_integrity()
	var cnt: Dictionary = integ.counts
	check("C1", bool(integ.ok) and int(cnt.crafting_files) == 16 and int(cnt.loot_items) > 40 and int(cnt.loot_hoards) >= 20,
		"Loaded 16/16 crafting JSONs + 6 theme files + loot.json (%d items, %d hoards, %d mats, %d ings) with 0 errors (%s)" % [
			int(cnt.loot_items), int(cnt.loot_hoards), int(cnt.materials), int(cnt.ingredients),
			"CLEAN" if integ.ok else "; ".join(integ.errors)])

	var r104: Dictionary = integ.r104_resolved
	var r104_all := true
	for rmat: String in CraftingData.R104_MATERIALS:
		if not bool(r104.get(rmat, false)):
			r104_all = false
	check("C1", r104_all,
		"R104 MatterSim materials resolve against data/magic/materials.json (verdigris=%s, tarnish=%s, milk=%s, tallow=%s, char=%s)" % [
			r104.get("verdigris", false), r104.get("tarnish", false), r104.get("milk", false),
			r104.get("tallow", false), r104.get("char", false)])

	var ex_diffs: Array[String] = []
	for ex_v: Variant in data.examples:
		var ex: Dictionary = ex_v
		var ex_name := String(ex.get("name", "?"))
		var spec := {
			"base": ex["base"],
			"inputs": ex["inputs"],
			"process": ex["process"],
			"technique": ex.get("technique", null),
			"measured": ex.get("measured", null),
			"culture": "fenfolk",
		}
		if ex_name.contains("drake"):
			spec["creature_essence"] = {"heat": 0.4}
		var res := CraftProfile.derive_forge(data, spec)
		if not res.ok:
			ex_diffs.append("%s: derive failed (%s)" % [ex_name, "; ".join(res.get("errors", []))])
			continue
		var exp_heat: Dictionary = ex["heat"]
		if int(res.heat.source_max_c) != int(exp_heat.source_max_c):
			ex_diffs.append("%s: source_max_c %d != %d" % [ex_name, int(res.heat.source_max_c), int(exp_heat.source_max_c)])
		if (res.heat.peak_c == null) != (exp_heat.peak_c == null) or (res.heat.peak_c != null and int(res.heat.peak_c) != int(exp_heat.peak_c)):
			ex_diffs.append("%s: peak_c %s != %s" % [ex_name, str(res.heat.peak_c), str(exp_heat.peak_c)])
		if absf(float(res.heat.working_factor_W) - float(exp_heat.working_factor_W)) > 0.002:
			ex_diffs.append("%s: W %.3f != %.3f" % [ex_name, float(res.heat.working_factor_W), float(exp_heat.working_factor_W)])
		if absf(float(res.precision) - float(ex["precision"])) > 0.002:
			ex_diffs.append("%s: prec %.3f != %.3f" % [ex_name, float(res.precision), float(ex["precision"])])
		var exp_pt: Dictionary = ex["property_table"]
		for ax: Variant in exp_pt:
			var axs := String(ax)
			if axs == "essence":
				var exp_e: Dictionary = exp_pt["essence"]
				var got_e: Dictionary = res.property_table["essence"]
				if exp_e.size() != got_e.size():
					ex_diffs.append("%s: essence keys %s != %s" % [ex_name, str(got_e), str(exp_e)])
				else:
					for ek: Variant in exp_e:
						if absf(float(got_e.get(String(ek), 0.0)) - float(exp_e[ek])) > 0.002:
							ex_diffs.append("%s: essence.%s %.3f != %.3f" % [ex_name, String(ek), float(got_e.get(String(ek), 0.0)), float(exp_e[ek])])
			else:
				if absf(float(res.property_table.get(axs, 0.0)) - float(exp_pt[axs])) > 0.002:
					ex_diffs.append("%s: prop.%s %.3f != %.3f" % [ex_name, axs, float(res.property_table.get(axs, 0.0)), float(exp_pt[axs])])
		var exp_st: Dictionary = ex["stats"]
		var got_st: Dictionary = res.stats
		if int(got_st.quality) != int(exp_st.quality) or String(got_st.band) != String(exp_st.band):
			ex_diffs.append("%s: quality %d/%s != %d/%s" % [ex_name, int(got_st.quality), String(got_st.band), int(exp_st.quality), String(exp_st.band)])
		for sk: String in ["dmg_mult", "durability_mult", "mass_mult", "mass_kg", "light_damage", "durability_hits"]:
			var tol := 0.11 if sk == "light_damage" else (1.1 if sk == "durability_hits" else (0.015 if sk == "mass_kg" else 0.002))
			if absf(float(got_st[sk]) - float(exp_st[sk])) > tol:
				ex_diffs.append("%s: stats.%s %s != %s" % [ex_name, sk, str(got_st[sk]), str(exp_st[sk])])
		if res.quirks != ex["quirks"]:
			ex_diffs.append("%s: quirks %s != %s" % [ex_name, str(res.quirks), str(ex["quirks"])])
	check("C1", data.examples.size() == 7 and ex_diffs.is_empty(),
		"examples.json derivation parity: 7/7 worked examples match across heat, precision, 15 axes, essences, stats & quirks (%s)" % [
			"EXACT" if ex_diffs.is_empty() else "; ".join(ex_diffs)])

	var biome_diffs: Array[String] = []
	for bid: String in data.biome_profiles:
		var row: Dictionary = data.biome_profiles[bid]
		var inps: Array = []
		for pair: Variant in row["inputs"]:
			inps.append({"material": String((pair as Array)[0]), "share": float((pair as Array)[1])})
		var res := CraftProfile.derive_forge(data, {
			"base": "wpn.blade.arming",
			"inputs": inps,
			"process": {
				"hs": String(row["heat_source"]),
				"bellows": true,
				"quench": String(row["quench"]),
				"temper": String(row["temper"]),
				"folds": int(row["folds"]),
				"skill": float(row["typical_smith_skill"]),
				"tool_q": 0.5,
				"station": String(row["station"]),
			},
			"culture": String(row["culture"]),
		})
		var rb: Dictionary = row["ref_blade"]
		if not res.ok:
			biome_diffs.append("%s: failed" % bid)
			continue
		if int(res.stats.quality) != int(rb.quality) or String(res.stats.band) != String(rb.band):
			biome_diffs.append("%s: q %d != %d" % [bid, int(res.stats.quality), int(rb.quality)])
		if absf(float(res.stats.dmg_mult) - float(rb.dmg_mult)) > 0.002 or absf(float(res.stats.durability_mult) - float(rb.durability_mult)) > 0.002:
			biome_diffs.append("%s: combat mult mismatch" % bid)
		if absf(float(res.stats.mass_kg) - float(rb.mass_kg)) > 0.015 or absf(float(res.stats.value_mult) - float(rb.value_mult)) > 0.002:
			biome_diffs.append("%s: mass/value mismatch" % bid)
		if absf(float(res.property_table.sanctity) - float(rb.sanctity)) > 0.002 or absf(float(res.property_table.brittle) - float(rb.brittle)) > 0.002:
			biome_diffs.append("%s: sanctity/brittle mismatch" % bid)
		if res.quirks != rb.quirks:
			biome_diffs.append("%s: quirks %s != %s" % [bid, str(res.quirks), str(rb.quirks)])
	check("C1", data.biome_profiles.size() == 37 and biome_diffs.is_empty(),
		"npc_profiles.json parity: 37/37 regional biomes match all 9 ref_blade fields (333/333 checks, %s)" % [
			"EXACT" if biome_diffs.is_empty() else "; ".join(biome_diffs)])

	var fen_prof := CraftProfile.derive_settlement_profile(data, {"settlement_id": "wilgsluis", "biome": "fen", "culture": "fenfolk"})
	check("C1", bool(fen_prof.ok) and (fen_prof.products as Dictionary).size() == 8 and bool(fen_prof.products.blade.ok) and bool(fen_prof.products.staple_dish.ok) and bool(fen_prof.products.remedy.ok),
		"Settlement CraftProfile derives all 8 product classes")

	var neg_mat := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.unobtanium_fake", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
	})
	var neg_part := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.nonexistent",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
	})
	var neg_part_mat := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"parts": {"grip": "wood.corrupted_fake"},
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
	})
	var neg_station_hs := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 1.0}],
		"process": {"hs": "hs.peat", "quench": "q.water", "temper": "t.none", "folds": 0, "skill": 35, "tool_q": 0.5, "station": "st.forge"},
	})
	check("C1", not neg_mat.ok and not neg_part.ok and not neg_part_mat.ok and not neg_station_hs.ok,
		"Negative controls: corrupt material, corrupt base, corrupt part material & illegal (st.forge, hs.peat) all fail cleanly")


# ------------------------------------------------------------------------------
# Gate C2: Physics-derived property monotonicity + Negative Controls
# ------------------------------------------------------------------------------
func _gate_c2_physics_monotonicity(data: CraftingData) -> void:
	print("-- Gate C2: Physics Monotonicity (Alloys, Quench Media, Overdose, Armour + Neg Controls) --")
	var base_proc := {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 3, "skill": 55, "tool_q": 0.6, "station": "st.forge"}
	var steel := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc})
	var bloom := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.bloom", "share": 1.0}], "process": base_proc})
	var bog := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.bog", "share": 1.0}], "process": base_proc})
	var copper := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "cuprous.copper", "share": 1.0}], "process": base_proc})
	var bone := CraftProfile.derive_forge(data, {"base": "wpn.short.dagger", "inputs": [{"material": "mon.bone", "share": 1.0}], "process": {"hs": "hs.wood_fire", "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 55, "tool_q": 0.6, "station": "st.workbench"}})
	var gold := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "noble.gold", "share": 1.0}], "process": base_proc})

	var hard_mono := float(steel.property_table.hardness) > float(bloom.property_table.hardness) and float(bloom.property_table.hardness) > float(bog.property_table.hardness) and float(bog.property_table.hardness) > float(copper.property_table.hardness)
	var edge_mono := float(steel.property_table.edge) > float(bloom.property_table.edge) and float(bloom.property_table.edge) > float(bog.property_table.edge) and float(bog.property_table.edge) > float(copper.property_table.edge)
	var dmg_mono := float(steel.stats.dmg_mult) > float(bloom.stats.dmg_mult) and float(bloom.stats.dmg_mult) > float(bog.stats.dmg_mult) and float(bog.stats.dmg_mult) > float(copper.stats.dmg_mult)
	var mass_mono := (
		float(gold.stats.mass_kg) > float(copper.stats.mass_kg)
		and float(copper.stats.mass_kg) > float(steel.stats.mass_kg)
		and float(steel.stats.mass_kg) > float(bone.stats.mass_kg)
		and float(steel.property_table.density) > float(bone.property_table.density)
	)
	check("C2", hard_mono and edge_mono and dmg_mono and mass_mono,
		"Alloy physics ordering holds: steel>bloom>bog>copper on hardness, edge & dmg_mult; gold>copper>steel>bone on mass")

	var q_results: Dictionary = {}
	for qid: String in ["q.air", "q.fat", "q.oil", "q.water", "q.brine"]:
		q_results[qid] = CraftProfile.derive_forge(data, {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.steel", "share": 1.0}],
			"process": {"hs": "hs.charcoal", "bellows": true, "quench": qid, "temper": "t.none", "folds": 2, "skill": 60, "tool_q": 0.6, "station": "st.forge"},
		})
	var q_hard_mono := (
		float(q_results["q.air"].property_table.hardness) < float(q_results["q.fat"].property_table.hardness)
		and float(q_results["q.fat"].property_table.hardness) < float(q_results["q.oil"].property_table.hardness)
		and float(q_results["q.oil"].property_table.hardness) < float(q_results["q.water"].property_table.hardness)
		and float(q_results["q.water"].property_table.hardness) < float(q_results["q.brine"].property_table.hardness)
	)
	var q_brit_mono := (
		float(q_results["q.air"].property_table.brittle) < float(q_results["q.fat"].property_table.brittle)
		and float(q_results["q.fat"].property_table.brittle) < float(q_results["q.oil"].property_table.brittle)
		and float(q_results["q.oil"].property_table.brittle) < float(q_results["q.water"].property_table.brittle)
		and float(q_results["q.water"].property_table.brittle) < float(q_results["q.brine"].property_table.brittle)
	)
	var fat_tough_gain := float(q_results["q.fat"].property_table.toughness) > float(q_results["q.air"].property_table.toughness)
	check("C2", q_hard_mono and q_brit_mono and fat_tough_gain,
		"Quench severity monotonicity air<fat(tallow)<oil<water<brine on hardness & brittle; tallow adds toughness")

	var ag_ok := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": base_proc,
	})
	var ag_over := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 0.75}, {"material": "add.silver_dust", "share": 0.25}],
		"process": base_proc,
	})
	check("C2", float(ag_over.property_table.purity) < float(ag_ok.property_table.purity) - 0.10 and float(ag_over.property_table.brittle) > float(ag_ok.property_table.brittle) + 0.05 and not (ag_over.notes as Array).is_empty(),
		"Additive overdose (>max_share) penalizes purity & brittle with journal warning")

	var arm_steel := CraftProfile.derive_forge(data, {"base": "arm.cuirass", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc})
	var arm_bronze := CraftProfile.derive_forge(data, {"base": "arm.cuirass", "inputs": [{"material": "cuprous.bronze", "share": 1.0}], "process": base_proc})
	var arm_leather := CraftProfile.derive_forge(data, {"base": "arm.jerkin", "inputs": [{"material": "hide.tanned", "share": 1.0}], "process": {"hs": "hs.wood_fire", "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 55, "tool_q": 0.6, "station": "st.tannery"}})
	check("C2", bool(arm_steel.ok) and bool(arm_bronze.ok) and bool(arm_leather.ok) and float(arm_steel.stats.cut_reduce) > float(arm_bronze.stats.cut_reduce) and float(arm_bronze.stats.cut_reduce) > float(arm_leather.stats.cut_reduce),
		"Armour derivation ordering: steel cuirass > bronze cuirass > leather jerkin")

	var neg_zero := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 0.0}], "process": base_proc})
	var neg_minus := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": -0.5}], "process": base_proc})
	var neg_quench := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {"hs": "hs.charcoal", "quench": "q.lava_fake", "temper": "t.straw", "folds": 1, "skill": 50, "tool_q": 0.5, "station": "st.forge"}})
	var neg_hs := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {"hs": "hs.plasma_fake", "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 50, "tool_q": 0.5, "station": "st.forge"}})
	var neg_folds := CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 99, "skill": 50, "tool_q": 0.5, "station": "st.forge"}})
	check("C2", not neg_zero.ok and not neg_minus.ok and not neg_quench.ok and not neg_hs.ok and not neg_folds.ok,
		"Negative controls: zero share, negative share, unknown quench, unknown heat source & folds=99 all rejected cleanly")

	var v_spec := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.holy_water", "temper": "t.blue", "folds": 3, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
		"variance_knob": 1.0, "world_seed": 4242, "crafter_id": 0x1234, "craft_serial": 7,
	}
	var v_a := CraftProfile.derive_forge(data, v_spec)
	var v_b := CraftProfile.derive_forge(data, v_spec)
	check("C2", int(v_a.stats.quality) == int(v_b.stats.quality) and absi(int(v_a.stats.quality) - 158) <= 6 and v_a.quirks == ["holy_edge", "rusts_fast"],
		"RealmRng CRF_Variance repeatable (q=%d vs mean 158, delta=%+d, quirks untouched=%s)" % [
			int(v_a.stats.quality), int(v_a.stats.quality) - 158, str(v_a.quirks)])


# ------------------------------------------------------------------------------
# Gate C3: Cooking & Alchemy Derivation (including R104 milk base & tallow quench)
# ------------------------------------------------------------------------------
func _gate_c3_cooking_and_alchemy(data: CraftingData) -> void:
	print("-- Gate C3: Cooking & Alchemy Derivation (R104 milk base & tallow quench + Neg Controls) --")
	var eel_fen := CraftProfile.derive_cook(data, {
		"template": "dish.cured",
		"method": "cook.smoke",
		"inputs": [{"ingredient": "fish.fatty", "share": 0.875}, {"ingredient": "salt", "share": 0.125}],
		"hs": "hs.peat",
		"station": "st.smokehouse",
		"eater_culture": "fenfolk",
		"biome": "fen",
		"skill": 60,
	})
	var eel_well := CraftProfile.derive_cook(data, {
		"template": "dish.cured",
		"method": "cook.smoke",
		"inputs": [{"ingredient": "fish.fatty", "share": 0.875}, {"ingredient": "salt", "share": 0.125}],
		"hs": "hs.peat",
		"station": "st.smokehouse",
		"eater_culture": "wellfolk",
		"biome": "fen",
		"skill": 60,
	})
	check("C3", bool(eel_fen.ok) and "smoked_peat" in eel_fen.quirks and float(eel_fen.harmony) > float(eel_well.harmony) and float(eel_fen.spoil_days) >= 120.0,
		"Fenfolk peat-smoked eel: harmony fenfolk=%.3f > wellfolk=%.3f, spoil=%.0fd" % [
			float(eel_fen.harmony), float(eel_well.harmony), float(eel_fen.spoil_days)])

	var stew_done := CraftProfile.derive_cook(data, {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [{"ingredient": "meat.game", "share": 0.5}, {"ingredient": "root_veg", "share": 0.3125}, {"ingredient": "spice.hot", "share": 0.1875}],
		"hs": "hs.wood_fire",
		"station": "st.kitchen",
		"eater_culture": "clanfolk",
		"skill": 55,
		"core_temp_c": 98.0,
	})
	var stew_under := CraftProfile.derive_cook(data, {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [{"ingredient": "meat.game", "share": 0.625}, {"ingredient": "legume", "share": 0.375}],
		"hs": "hs.wood_fire",
		"station": "st.kitchen",
		"core_temp_c": 45.0,
	})
	var stew_burnt := CraftProfile.derive_cook(data, {
		"template": "dish.roast",
		"method": "cook.roast",
		"inputs": [{"ingredient": "meat.game", "share": 1.0}],
		"hs": "hs.wood_fire",
		"station": "st.kitchen",
		"core_temp_c": 360.0,
	})
	var buff_ids: Array[String] = []
	for b: Dictionary in stew_done.buffs:
		buff_ids.append(String(b.id))
	check("C3", bool(stew_done.ok) and "buff.fed" in buff_ids and "buff.warming" in buff_ids and String(stew_under.doneness) == "underdone" and float(stew_under.toxicity) >= 0.15 and String(stew_burnt.doneness) == "burnt" and float(stew_burnt.flavours.bitter) >= 0.40,
		"Pepper stew buffs & doneness physics (underdone tox, burnt bitter) verified")

	var sp_open := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "open")
	var sp_crock := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "crock")
	var sp_salt := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "salt_box")
	var sp_ice := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "ice_house")
	check("C3", int(sp_open.freshness_u8) < int(sp_crock.freshness_u8) and int(sp_crock.freshness_u8) < int(sp_salt.freshness_u8) and int(sp_salt.freshness_u8) < int(sp_ice.freshness_u8),
		"Closed-form spoilage: open(%d) < crock(%d) < salt_box(%d) < ice_house(%d)" % [
			int(sp_open.freshness_u8), int(sp_crock.freshness_u8), int(sp_salt.freshness_u8), int(sp_ice.freshness_u8)])

	var milk_rem := CraftProfile.derive_alchemy(data, {
		"base": "base.milk",
		"process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink",
		"station": "st.hearth",
	})
	var fire_flask := CraftProfile.derive_alchemy(data, {
		"base": "base.oil",
		"process": "alch.distil",
		"inputs": [{"ingredient": "reagent.ember", "share": 0.75}, {"ingredient": "spice.hot", "share": 0.25}],
		"delivery": "throw",
		"station": "st.alembic",
	})
	var tallow_blade := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.curved",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"process": {"hs": "hs.dung", "bellows": true, "quench": "q.fat", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.bloomery"},
		"culture": "steppe_riders",
	})
	var milk_mp: Dictionary = milk_rem.get("base_matter_props", {})
	var tallow_mp := data.resolve_matter_by_name("tallow")
	check("C3", bool(milk_rem.ok) and String(milk_rem.base_material) == "milk" and String(milk_mp.get("phase", "")) == "liquid" and String(milk_rem.dominant_substance) == "healing" and float(milk_rem.potency) > 0.0 and "folk_remedy_milk_base" in milk_rem.side_effects,
		"R104 milk alchemy base verified (dom=healing, phase=liquid)")
	check("C3", bool(fire_flask.ok) and String(fire_flask.dominant_substance) == "heat" and float(fire_flask.burst_radius_mult) == 1.5 and bool(tallow_blade.ok) and String(tallow_blade.process_summary).contains("tallow-quenched") and float(tallow_mp.get("melt", 0.0)) == 45.0,
		"Fire flask & R104 tallow quench verified")

	var neg_curdle := CraftProfile.derive_alchemy(data, {
		"base": "base.holy_water",
		"process": "alch.steep",
		"inputs": [{"ingredient": "reagent.grave", "share": 1.0}],
		"delivery": "drink",
		"station": "st.alembic",
	})
	var neg_5inps := CraftProfile.derive_alchemy(data, {
		"base": "base.water",
		"process": "alch.steep",
		"inputs": [
			{"ingredient": "herb.bitter", "share": 0.2}, {"ingredient": "honey", "share": 0.2},
			{"ingredient": "herb.mild", "share": 0.2}, {"ingredient": "spice.hot", "share": 0.2},
			{"ingredient": "allium", "share": 0.2},
		],
		"delivery": "drink",
		"station": "st.hearth",
	})
	var neg_alch_base := CraftProfile.derive_alchemy(data, {
		"base": "base.mercury_fake",
		"process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 1.0}],
		"delivery": "drink",
		"station": "st.hearth",
	})
	var neg_cook := CraftProfile.derive_cook(data, {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [{"ingredient": "ing.mystery_plastic", "share": 1.0}],
		"station": "st.kitchen",
	})
	check("C3", not neg_curdle.ok and bool(neg_curdle.get("curdled", false)) and not neg_5inps.ok and not neg_alch_base.ok and not neg_cook.ok,
		"Negative controls: holy_water curdles on profane grave dust, >4 alchemy inputs, unknown base & unknown ingredient rejected cleanly")


# ------------------------------------------------------------------------------
# Gate C4: Item History, Provenance, Corrosion, Repair & Deterministic LootRoller
# ------------------------------------------------------------------------------
func _gate_c4_history_and_loot(data: CraftingData) -> void:
	print("-- Gate C4: Item History, Provenance, Corrosion/Repair & Deterministic LootRoller --")
	var ledger := ItemLedger.new(data, 5001, 212, 500)
	ledger.join_player(0, 0x1001, "Aric Fenborn", "Wilgsluis", "fenfolk", 200)
	ledger.join_player(1, 0x1002, "Bera Ironhand", "Harrow Ford", "hearthfolk", 200)

	var f_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.holy_water", "temper": "t.blue", "folds": 3, "skill": 50, "tool_q": 0.6, "station": "st.forge"},
		"culture": "fenfolk",
	})
	var iid := int(f_res.item_id)
	ledger.submit_command(0, "name_item", {"item_id": iid, "name": "Fen-Light"})
	ledger.submit_command(0, "record_slay", {"item_id": iid, "victim_name": "King Aldo", "place": "Sunken Bridge"})
	ledger.submit_command(0, "wear_item", {"item_id": iid, "hits_lost": 210, "place": "Sunken Bridge"})
	ledger.submit_command(0, "corrode_item", {"item_id": iid, "steps": 1, "place": "Rot Fen", "cause": "rot_ooze"})
	var rep_ok := ledger.submit_command(0, "repair_item", {"item_id": iid, "smith_name": "Jelle ter Aaldijk", "settlement": "Wilgsluis"})
	var tr_ok := ledger.submit_command(0, "transfer_item", {"item_id": iid, "to_slot": 1, "price_cp": 40})

	var moved := ledger.get_item(1, iid)
	var kinds: Array[String] = []
	for ev: Dictionary in moved.history:
		kinds.append(String(ev.kind))
	var seq_mono := true
	for i in range(1, moved.history.size()):
		if int(moved.history[i].seq) != int(moved.history[i - 1].seq) + 1 or int(moved.history[i].tick) < int(moved.history[i - 1].tick):
			seq_mono = false
	var has_all := ("forged" in kinds) and ("quenched" in kinds) and ("named" in kinds) and ("slayed" in kinds) and ("promoted" in kinds) and ("damaged" in kinds) and ("corroded" in kinds) and ("repaired" in kinds) and ("traded" in kinds)
	check("C4", bool(rep_ok.ok) and bool(tr_ok.ok) and moved != null and has_all and seq_mono and moved.promoted and String(moved.condition.state) == "sound",
		"Full provenance timeline preserved in chronological order (%d events, promoted=%s, hash=%s)" % [
			moved.history.size(), moved.promoted, RealmRng.to_hex64(moved.item_hash())])

	var cu_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.short.dagger",
		"inputs": [{"material": "cuprous.copper", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": true, "quench": "q.water", "temper": "t.none", "folds": 1, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
	})
	var ag_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.short.dagger",
		"inputs": [{"material": "noble.silver", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": true, "quench": "q.water", "temper": "t.none", "folds": 1, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
	})
	var cu_corr := ledger.submit_command(0, "corrode_item", {"item_id": int(cu_res.item_id), "steps": 1})
	var ag_corr := ledger.submit_command(0, "corrode_item", {"item_id": int(ag_res.item_id), "steps": 2})
	check("C4", String(cu_corr.corrosion_material) == "verdigris" and String(ag_corr.corrosion_material) == "tarnish",
		"R104 corrosion targets resolved from materials.json: copper->%s, silver->%s" % [
			String(cu_corr.corrosion_material), String(ag_corr.corrosion_material)])

	ledger.submit_command(0, "wear_item", {"item_id": int(cu_res.item_id), "hits_lost": 9999})
	var broken_rep := ledger.submit_command(0, "repair_item", {"item_id": int(cu_res.item_id)})
	check("C4", not broken_rep.ok and String(ledger.get_item(0, int(cu_res.item_id)).condition.state) == "broken",
		"Negative control: broken item (0 hits) rejects repair cleanly")

	var dr1 := LootRoller.roll_hoard(data, "dragon_hoard", 777, 42, "alpine", "Frosthold", 212, 900, {"looter_id": 0x1001, "looter_name": "Aric"})
	var dr2 := LootRoller.roll_hoard(data, "dragon_hoard", 777, 42, "alpine", "Frosthold", 212, 900, {"looter_id": 0x1001, "looter_name": "Aric"})
	var gob := LootRoller.roll_hoard(data, "goblin_hoard", 777, 88, "fen", "Wilgsluis", 212, 900, {"looter_id": 0x1001, "looter_name": "Aric"})
	var neg_hoard := LootRoller.roll_hoard(data, "nonexistent_hoard", 777, 1, "fen", "Wilgsluis", 212, 900)
	var same_dr := bool(dr1.ok) and bool(dr2.ok) and (dr1.items as Array).size() >= 2 and (dr1.items as Array).size() == (dr2.items as Array).size() and int(dr1.coin_cp) == int(dr2.coin_cp)
	if same_dr:
		for i in (dr1.items as Array).size():
			if (dr1.items[i] as ItemModel).item_hash() != (dr2.items[i] as ItemModel).item_hash():
				same_dr = false
	check("C4", same_dr and bool(gob.ok) and not neg_hoard.ok,
		"LootRoller deterministic parity: dragon_hoard (%d heirlooms, %d cp) bit-identical across runs; goblin_hoard ok; bad hoard rejected" % [
			(dr1.items as Array).size(), int(dr1.coin_cp)])

	var npc_poor := LootRoller.roll_npc_weapon(data, "alpine", "Frosthold", 0x9001, "Poor Guard", "poor", 777, 212, 900)
	var npc_noble := LootRoller.roll_npc_weapon(data, "alpine", "Frosthold", 0x9002, "Lord Thane", "noble", 777, 212, 900)
	check("C4", bool(npc_poor.ok) and bool(npc_noble.ok) and int(npc_noble.profile.stats.quality) > int(npc_poor.profile.stats.quality),
		"NPC regional loadout weapon scales with wealth tier (poor q=%d < noble q=%d)" % [
			int(npc_poor.profile.stats.quality), int(npc_noble.profile.stats.quality)])

	var cap_ledger := ItemLedger.new(data, 888, 212, 100)
	cap_ledger.promoted_cap = 3
	cap_ledger.join_player(0, 0xC001, "CapTester", "Wilgsluis", "fenfolk", 500)
	var prom_ids: Array[int] = []
	for k in 4:
		var fr := cap_ledger.submit_command(0, "forge_item", {
			"base": "wpn.blade.arming",
			"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
			"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": 50, "tool_q": 0.5, "station": "st.forge"},
		})
		var fid := int(fr.item_id)
		prom_ids.append(fid)
		cap_ledger.submit_command(0, "record_slay", {"item_id": fid, "victim_name": "Bandit_%d" % k})
	var oldest_demoted := not cap_ledger.get_item(0, prom_ids[0]).promoted and not cap_ledger.get_item(0, prom_ids[0]).history.is_empty()
	var newest_prom := cap_ledger.get_item(0, prom_ids[3]).promoted and (cap_ledger.slot_state(0).promoted_item_ids as Array).size() == 3
	check("C4", oldest_demoted and newest_prom,
		"Bounded promotion cap (cap=3): 4th promoted item demotes oldest LRU item while keeping provenance")


# ------------------------------------------------------------------------------
# Gate C5: 2-Player Isolation (MULTIPLAYER_READY.md) + Static Singleton & Unseeded RNG Lint
# ------------------------------------------------------------------------------
func _gate_c5_multiplayer_and_lint(data: CraftingData) -> void:
	print("-- Gate C5: 2-Player Slot Isolation, Container Rules & Static Singleton/RNG Lint --")
	var ledger := ItemLedger.new(data, 9001, 215, 1000)
	ledger.join_player(0, 0xA001, "Alden", "Wilgsluis", "fenfolk", 300)
	ledger.join_player(1, 0xA002, "Brynn", "Harrow Ford", "hearthfolk", 300)
	ledger.join_player(2, 0xA003, "Corin", "Frosthold", "clanfolk", 300)

	var s1_hash_before := ledger.slot_hash(1)
	var s2_hash_before := ledger.slot_hash(2)

	var sw := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.9375}, {"material": "add.silver_dust", "share": 0.0625}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 3, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
	})
	var gs := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.great",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.blue", "folds": 4, "skill": 70, "tool_q": 0.7, "station": "st.forge"},
	})
	var dish := ledger.submit_command(0, "cook_dish", {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [{"ingredient": "fish.fatty", "share": 0.625}, {"ingredient": "greens", "share": 0.375}],
		"station": "st.kitchen",
	})
	var pot := ledger.submit_command(0, "brew_potion", {
		"base": "base.milk",
		"process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink",
		"station": "st.hearth",
	})
	var loot_r := ledger.submit_command(0, "add_loot_hoard", {"hoard_id": "goblin_hoard", "lair_id": 77, "biome": "fen"})
	var eq_r := ledger.submit_command(0, "equip_item", {"item_id": int(sw.item_id), "equip_slot": "main_hand"})
	var pack_pot := ledger.submit_command(0, "store_in_container", {"item_id": int(pot.item_id), "container_id": "ct.belt_pouch"})
	var pack_dish := ledger.submit_command(0, "store_in_container", {"item_id": int(dish.item_id), "container_id": "ct.salt_box"})
	var bulky_rej := ledger.submit_command(0, "store_in_container", {"item_id": int(gs.item_id), "container_id": "ct.pack"})
	var bulky_back := ledger.submit_command(0, "equip_item", {"item_id": int(gs.item_id), "equip_slot": "back_0"})
	var nest1 := ledger.submit_command(0, "add_container", {"container_id": "sub_pouch", "type_id": "ct.belt_pouch", "parent_id": "ct.pack"})
	var nest2_rej := ledger.submit_command(0, "add_container", {"container_id": "sub_sub", "type_id": "ct.belt_pouch", "parent_id": "sub_pouch"})
	ledger.submit_command(0, "assay_material", {"material": "ferrous.bog", "tool": "handle"})
	ledger.submit_command(0, "observe_npc_craft", {"pattern_key": "fen_blade_pat", "label": "Fen Bog-Blade"})
	ledger.submit_command(0, "observe_npc_craft", {"pattern_key": "fen_blade_pat", "label": "Fen Bog-Blade"})
	var obs3 := ledger.submit_command(0, "observe_npc_craft", {"pattern_key": "fen_blade_pat", "label": "Fen Bog-Blade"})

	var s1_hash_after := ledger.slot_hash(1)
	var s2_hash_after := ledger.slot_hash(2)
	check("C5", bool(eq_r.ok) and bool(pack_pot.ok) and bool(pack_dish.ok) and not bulky_rej.ok and bool(bulky_back.ok) and bool(nest1.ok) and not nest2_rej.ok and bool(obs3.unlocked) and bool(loot_r.ok),
		"Slot 0 crafting, containers (bulky pack rejection, max nesting depth 2), equipment & 3x observation unlock verified")
	check("C5", s1_hash_before == s1_hash_after and s2_hash_before == s2_hash_after and ledger.list_items(1).is_empty() and (ledger.slot_state(1).knowledge.journal as Array).is_empty(),
		"2-PLAYER ISOLATION: Slot 1 & Slot 2 hashes 100%% untouched during all Slot 0 crafting/looting/knowledge ops (s1=%s)" % RealmRng.to_hex64(s1_hash_after))

	var tr := ledger.submit_command(0, "transfer_item", {"item_id": int(sw.item_id), "to_slot": 1, "price_cp": 25})
	var s2_hash_post_tr := ledger.slot_hash(2)
	ledger.leave_player(1)
	var left_cmd := ledger.submit_command(1, "assay_material", {"material": "ferrous.steel", "tool": "handle"})
	check("C5", bool(tr.ok) and ledger.get_item(1, int(sw.item_id)) != null and ledger.get_item(0, int(sw.item_id)) == null and s2_hash_before == s2_hash_post_tr and not left_cmd.ok,
		"Slot 0->Slot 1 transfer clean (Slot 2 isolated=%s); leave_player(1) blocks further commands" % (s2_hash_before == s2_hash_post_tr))

	var lint_res := _run_static_lint(["res://crafting"])
	check("C5", (lint_res.singleton_hits as Array).is_empty(),
		"MULTIPLAYER_READY player-singleton lint: 0 hits across res://crafting (%s)" % [
			"CLEAN" if (lint_res.singleton_hits as Array).is_empty() else "; ".join(lint_res.singleton_hits)])
	check("C5", (lint_res.rng_hits as Array).is_empty(),
		"Deterministic RNG & no var_to_bytes lint: 0 hits across res://crafting (%s)" % [
			"CLEAN" if (lint_res.rng_hits as Array).is_empty() else "; ".join(lint_res.rng_hits)])


# ------------------------------------------------------------------------------
# Gate C6: Deterministic Save/Load Round-Trip + Negative Controls
# ------------------------------------------------------------------------------
func _gate_c6_save_load_determinism(data: CraftingData) -> String:
	print("-- Gate C6: Deterministic Save/Load Round-Trip & Checksum Verification (+ Neg Controls) --")
	var orig := ItemLedger.new(data, 20261212, 214, 400)
	orig.join_player(0, 0x5001, "Elda Smithson", "Wilgsluis", "fenfolk", 500)
	orig.join_player(1, 0x5002, "Halvor", "Frosthold", "fjordfolk", 400)

	var f0 := orig.submit_command(0, "forge_item", {
		"base": "wpn.blade.long",
		"inputs": [
			{"material": "ferrous.bloom", "share": 0.6875},
			{"material": "ferrous.deep", "share": 0.125},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.0625},
		],
		"process": {"hs": "hs.coal", "bellows": true, "quench": "q.brine", "temper": "t.straw", "folds": 8, "skill": 85, "tool_q": 0.85, "station": "st.guild_forge"},
		"technique": "pattern_weld",
		"culture": "fjordfolk",
	})
	orig.submit_command(0, "name_item", {"item_id": int(f0.item_id), "name": "Frost-Carver"})
	orig.submit_command(0, "record_slay", {"item_id": int(f0.item_id), "victim_name": "Barrow-Wight", "place": "Old Crypt"})
	orig.submit_command(0, "wear_item", {"item_id": int(f0.item_id), "hits_lost": 120, "place": "Old Crypt"})
	orig.submit_command(0, "repair_item", {"item_id": int(f0.item_id), "smith_name": "Elda Smithson", "settlement": "Wilgsluis"})
	orig.submit_command(0, "equip_item", {"item_id": int(f0.item_id), "equip_slot": "main_hand"})
	orig.submit_command(0, "cook_dish", {
		"template": "dish.cured",
		"method": "cook.smoke",
		"inputs": [{"ingredient": "fish.fatty", "share": 0.875}, {"ingredient": "salt", "share": 0.125}],
		"hs": "hs.peat",
		"station": "st.smokehouse",
		"biome": "fen",
	})
	var p0 := orig.submit_command(0, "brew_potion", {
		"base": "base.milk",
		"process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink",
		"station": "st.hearth",
	})
	orig.submit_command(0, "store_in_container", {"item_id": int(p0.item_id), "container_id": "ct.belt_pouch"})
	orig.submit_command(1, "add_loot_hoard", {"hoard_id": "dragon_hoard", "lair_id": 303, "biome": "alpine"})

	var saved_json := orig.save_json()
	var loaded_res := ItemLedger.load_json(data, saved_json)
	var orig_h := orig.state_hash()
	var orig_h_hex := RealmRng.to_hex64(orig_h)
	var roundtrip_ok := bool(loaded_res.ok)
	var items_match := true
	if roundtrip_ok:
		var rel: ItemLedger = loaded_res.ledger
		roundtrip_ok = (rel.state_hash() == orig_h and rel.slot_hash(0) == orig.slot_hash(0) and rel.slot_hash(1) == orig.slot_hash(1))
		for sl: int in [0, 1]:
			var l_orig := orig.list_items(sl)
			var l_rel := rel.list_items(sl)
			if l_orig.size() != l_rel.size():
				items_match = false
			else:
				for i in l_orig.size():
					if l_orig[i].item_hash() != l_rel[i].item_hash() or l_orig[i].history.size() != l_rel[i].history.size():
						items_match = false
	check("C6", roundtrip_ok and items_match,
		"Save/load canonical $i64 JSON round-trip bit-identical: state_hash=%s, slot0=%s, slot1=%s" % [
			orig_h_hex, RealmRng.to_hex64(orig.slot_hash(0)), RealmRng.to_hex64(orig.slot_hash(1))])

	# Test in-place to_save_dict / from_save_dict contract on ItemLedger & ItemModel
	var inplace := ItemLedger.new(data)
	inplace.from_save_dict(orig.to_save_dict())
	var item_clone := ItemModel.new()
	item_clone.from_save_dict(orig.get_item(0, int(f0.item_id)).to_save_dict())
	check("C6", inplace.state_hash() == orig_h and item_clone.item_hash() == orig.get_item(0, int(f0.item_id)).item_hash(),
		"to_save_dict()/from_save_dict() in-place round-trip bit-identical on ItemLedger & ItemModel")

	var neg_json := ItemLedger.load_json(data, "{broken json!!!")
	var snap_tamper_hash: Dictionary = orig.save_snapshot()
	snap_tamper_hash["state_hash_hex"] = "deadbeef00000000"
	var neg_hash := ItemLedger.load_snapshot(data, snap_tamper_hash)
	var snap_tamper_coin: Dictionary = orig.save_snapshot()
	((snap_tamper_coin["slots"] as Dictionary)["0"] as Dictionary)["coin"] = 999999
	var neg_coin := ItemLedger.load_snapshot(data, snap_tamper_coin)
	var snap_bad_ver: Dictionary = orig.save_snapshot()
	snap_bad_ver["schema_version"] = 99
	var neg_ver := ItemLedger.load_snapshot(data, snap_bad_ver)
	var snap_bad_item: Dictionary = orig.save_snapshot()
	var s0_items: Dictionary = ((snap_bad_item["slots"] as Dictionary)["0"] as Dictionary)["items"]
	s0_items["bad_key"] = {"item_id_hex": "not_hex"}
	var neg_item := ItemLedger.load_snapshot(data, snap_bad_item)
	check("C6", not neg_json.ok and not neg_hash.ok and not neg_coin.ok and not neg_ver.ok and not neg_item.ok,
		"Negative controls: malformed JSON, tampered checksum, tampered payload coin, bad schema_version & corrupt item rejected")

	return orig_h_hex


# ------------------------------------------------------------------------------
# Gate C7: Brand-New Non-Example Formulas & Adversarial Edge-Case Regressions
# ------------------------------------------------------------------------------
func _gate_c7_adversarial_and_formula_regressions(data: CraftingData) -> void:
	print("-- Gate C7: Non-Example Formula Verification & Adversarial Edge-Case Regressions --")
	var base_proc := {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 3, "skill": 50.0, "tool_q": 0.5, "station": "st.forge"}

	var elec := CraftProfile.derive_forge(data, {
		"base": "wpn.short.dagger",
		"inputs": [{"material": "noble.gold", "share": 0.5}, {"material": "noble.silver", "share": 0.5}],
		"process": {"hs": "hs.charcoal", "bellows": false, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 50, "tool_q": 0.5, "station": "st.forge"},
	})
	var cruc := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.carbon", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 0, "skill": 80, "tool_q": 0.8, "station": "st.guild_forge"},
		"recipe": "crucible",
	})
	var nocruc := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.carbon", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 0, "skill": 80, "tool_q": 0.8, "station": "st.guild_forge"},
	})
	var steel_plain := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.long",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.straw", "folds": 4, "skill": 70, "tool_q": 0.7, "station": "st.forge"},
	})
	var steel_diff := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.long",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.straw", "folds": 4, "skill": 70, "tool_q": 0.7, "station": "st.forge"},
		"technique": "differential",
	})
	var steel_inlay := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.long",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.straw", "folds": 4, "skill": 70, "tool_q": 0.7, "station": "st.forge"},
		"technique": "inlay", "inlay_material": "noble.silver", "inlay_share": 0.125,
	})
	var steel_etch := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.long",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.straw", "folds": 4, "skill": 70, "tool_q": 0.7, "station": "st.forge"},
		"technique": "etch",
	})
	var steel_wh := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.long",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.water", "temper": "t.straw", "folds": 4, "skill": 70, "tool_q": 0.7, "station": "st.forge"},
		"technique": "work_hammer",
	})
	var bronze_wh := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "cuprous.bronze", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": true, "quench": "q.air", "temper": "t.none", "folds": 4, "skill": 60, "tool_q": 0.6, "station": "st.forge"},
		"technique": "work_hammer",
	})
	var bronze_nowh := CraftProfile.derive_forge(data, {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "cuprous.bronze", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": true, "quench": "q.air", "temper": "t.none", "folds": 4, "skill": 60, "tool_q": 0.6, "station": "st.forge"},
	})
	var lbow := CraftProfile.derive_forge(data, {
		"base": "wpn.ranged.longbow",
		"inputs": [{"material": "wood.yew", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": false, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 60, "tool_q": 0.6, "station": "st.workbench"},
	})
	var javelin := CraftProfile.derive_forge(data, {
		"base": "wpn.thrown.javelin",
		"inputs": [{"material": "ferrous.bloom", "share": 1.0}],
		"process": base_proc,
	})
	var pole_fit := CraftProfile.derive_forge(data, {
		"base": "wpn.polearm.spear",
		"inputs": [{"material": "cuprous.copper", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": true, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
		"compute_fit": true,
	})
	var pole_nofit := CraftProfile.derive_forge(data, {
		"base": "wpn.polearm.spear",
		"inputs": [{"material": "cuprous.copper", "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": true, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 40, "tool_q": 0.5, "station": "st.forge"},
		"compute_fit": false,
	})
	var disjoint_br := CraftProfile.derive_forge(data, {
		"base": "wpn.polearm.spear",
		"inputs": [{"material": "cuprous.copper", "share": 0.75}, {"material": "cuprous.tin", "share": 0.25}],
		"process": {"hs": "hs.wood_fire", "bellows": false, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": 50, "tool_q": 0.5, "station": "st.forge"},
	})
	var formulas_ok: bool = (
		bool(elec.ok) and String(elec.snapped_alloy) == "electrum" and absf(float(elec.property_table.hardness) - 0.475) <= 0.002 and absf(float(elec.stats.value_mult) - 6.6) <= 0.01
		and bool(cruc.ok) and absf(float(cruc.property_table.purity) - float(nocruc.property_table.purity) - 0.10) <= 0.002
		and absf(float(steel_diff.property_table.toughness) - float(steel_plain.property_table.toughness) - 0.08) <= 0.002
		and absf(float(steel_inlay.property_table.sanctity) - 0.125) <= 0.002
		and absf(float(steel_etch.stats.value_mult) - float(steel_plain.stats.value_mult) * 1.2) <= 0.005
		and absf(float(steel_wh.property_table.hardness) - float(steel_plain.property_table.hardness)) <= 0.001
		and float(bronze_wh.property_table.hardness) > float(bronze_nowh.property_table.hardness) + 0.05
		and bool(lbow.ok) and String(lbow.family) == "ranged" and absf(float(lbow.stats.get("bow_draw_mult", 0.0)) - 1.14) <= 0.002 and "supple" in lbow.quirks
		and bool(javelin.ok) and String(javelin.family) == "thrown" and float(javelin.stats.light_damage) > 25.0
		and int(pole_fit.stats.quality) < int(pole_nofit.stats.quality)
		and bool(disjoint_br.ok) and disjoint_br.heat.work_c == null
	)
	check("C7", formulas_ok,
		"Non-example formulas verified: electrum, crucible, differential, inlay, etch, work_hammer, ranged bow, thrown javelin, polearm fit & disjoint work_c")

	var f_attacks := [
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [], "process": base_proc}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 0.25}, {"material": "ferrous.bloom", "share": 0.25}], "process": base_proc}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 0.875}, {"material": "ferrous.bloom", "share": 0.875}], "process": base_proc}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.bog", "share": 0.75}, {"material": "add.silver_dust", "share": 0.125}, {"material": "add.silver_dust", "share": 0.125}], "process": base_proc}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.bog", "share": 0.5}, {"material": "ferrous.bog", "share": 0.5}], "process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 6, "skill": 50, "tool_q": 0.5, "station": "st.forge"}}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": NAN, "tool_q": 0.5, "station": "st.forge"}}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": -10, "tool_q": NAN, "station": "st.forge"}}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc, "measured": {"peak_c": -500.0, "evenness": 0.5}}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc, "measured": {"peak_c": NAN, "evenness": NAN, "soak_ratio": INF}}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc, "technique": "fake_tech"}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc, "culture": "fake_culture"}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {"hs": "hs.peat", "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": 50, "tool_q": 0.5, "station": "st.workbench"}}),
		CraftProfile.derive_forge(data, {"base": "wpn.blade.arming", "inputs": [{"material": "fuel.charcoal", "share": 1.0}], "process": base_proc}),
		CraftProfile.derive_forge(data, {"base": "arm.cuirass", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc, "construction": "con.fake"}),
	]
	var f_all_rej := true
	for r: Dictionary in f_attacks:
		if bool(r.get("ok", false)):
			f_all_rej = false
	check("C7", f_all_rej,
		"Forge adversarial hardening: all %d malformed/exploit specs rejected" % f_attacks.size())

	var c_cold := CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 1.0}], "station": "st.kitchen", "core_temp_c": -20.0})
	var c_attacks := [
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": ["not_a_dict"], "station": "st.kitchen"}),
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 0.5}, {"ingredient": "meat.game", "share": 0.5}], "station": "st.kitchen"}),
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 1.0}], "station": "st.kitchen", "skill": NAN}),
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 1.0}], "station": "st.kitchen", "core_temp_c": NAN}),
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 1.0}], "station": "st.kitchen", "hs": "hs.fake"}),
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 1.0}], "station": "st.kitchen", "eater_culture": "fake_cuisine"}),
		CraftProfile.derive_cook(data, {"template": "dish.stew", "method": "cook.boil", "inputs": [{"ingredient": "meat.game", "share": 1.0}], "station": "st.loom"}),
		CraftProfile.derive_alchemy(data, {"base": "base.water", "process": "alch.steep", "inputs": ["not_a_dict"], "delivery": "drink", "station": "st.alembic"}),
		CraftProfile.derive_alchemy(data, {"base": "base.water", "process": "alch.steep", "inputs": [{"ingredient": "herb.bitter", "share": 0.5}, {"ingredient": "herb.bitter", "share": 0.5}], "delivery": "drink", "station": "st.alembic"}),
		CraftProfile.derive_alchemy(data, {"base": "base.water", "process": "alch.steep", "inputs": [{"ingredient": "herb.bitter", "share": 5.0}], "delivery": "drink", "station": "st.alembic"}),
		CraftProfile.derive_alchemy(data, {"base": "base.water", "process": "alch.steep", "inputs": [{"ingredient": "herb.bitter", "share": 1.0}], "delivery": "drink", "station": "st.knapping_stone"}),
	]
	var ca_all_rej := true
	for r: Dictionary in c_attacks:
		if bool(r.get("ok", false)):
			ca_all_rej = false
	var f_nan := CraftProfile.compute_freshness(data, NAN, 5.0, 20.0, "open")
	var calc_forge := CraftProfile.derive_alchemy(data, {"base": "base.water", "process": "alch.calcine", "inputs": [{"ingredient": "reagent.grave", "share": 1.0}], "delivery": "throw", "station": "st.forge"})
	check("C7", bool(c_cold.ok) and String(c_cold.doneness) == "underdone" and ca_all_rej and not bool(f_nan.get("ok", true)) and bool(calc_forge.ok) and "rot_fumes" in calc_forge.hazards,
		"Cook/Alchemy hardening: -20C stew=underdone, %d malformed inputs rejected, NaN freshness guarded, calcine@forge ok" % c_attacks.size())

	var ldg := ItemLedger.new(data, 7070, 210, 100)
	var j_neg_s := ldg.join_player(-1, 1, "Neg", "S", "fenfolk", 100)
	var j_neg_c := ldg.join_player(0, 1, "NegCoin", "S", "fenfolk", -100)
	var j_ok0 := ldg.join_player(0, 10, "Aric", "Wilgsluis", "fenfolk", 100)
	var j_ok_big := ldg.join_player(999999, 20, "FarSlot", "Frosthold", "clanfolk", 100)
	var sw0 := ldg.submit_command(0, "forge_item", {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.bloom", "share": 1.0}], "process": base_proc})
	var j_dup0 := ldg.join_player(0, 99, "Wiper", "Nowhere", "fenfolk", 50)
	var h_pre := ldg.state_hash()
	var t_pre := ldg.current_tick
	var bad_c1 := ldg.submit_command(0, "does_not_exist", {})
	var bad_c2 := ldg.submit_command(0, "add_loot_hoard", {"hoard_id": "nonexistent_hoard"})
	var bad_c3 := ldg.submit_command(42, "assay_material", {"material": "ferrous.steel", "tool": "handle"})
	var bad_c4 := ldg.submit_command(-1, "assay_material", {"material": "ferrous.steel", "tool": "handle"})
	check("C7", not j_neg_s.ok and not j_neg_c.ok and bool(j_ok0.ok) and bool(j_ok_big.ok) and not j_dup0.ok and ldg.get_item(0, int(sw0.item_id)) != null and not bad_c1.ok and not bad_c2.ok and not bad_c3.ok and not bad_c4.ok and ldg.state_hash() == h_pre and ldg.current_tick == t_pre,
		"Ledger atomicity & slot guards verified (including large slot 999999)")

	var sw0_id := int(sw0.item_id)
	ldg.submit_command(0, "equip_item", {"item_id": sw0_id, "equip_slot": "main_hand"})
	var neg_tr := ldg.submit_command(0, "transfer_item", {"item_id": sw0_id, "to_slot": 999999, "price_cp": -25})
	var ghost_tr := ldg.submit_command(0, "transfer_item", {"item_id": 8888888, "to_slot": 999999, "price_cp": 5})
	var self_tr := ldg.submit_command(0, "transfer_item", {"item_id": sw0_id, "to_slot": 0, "price_cp": 0})
	var rem_ghost := ldg.submit_command(0, "remove_from_container", {"item_id": 8888888})
	var rem_uncont := ldg.submit_command(0, "remove_from_container", {"item_id": sw0_id})
	var self_cont := ldg.submit_command(0, "add_container", {"container_id": "ct.pack", "type_id": "ct.pack", "parent_id": "ct.pack"})
	var good_tr := ldg.submit_command(0, "transfer_item", {"item_id": sw0_id, "to_slot": 999999, "price_cp": 15})
	var eq_cleared := int((ldg.slot_state(0).equipment as Dictionary)["main_hand"]) == 0
	check("C7", not neg_tr.ok and not ghost_tr.ok and not self_tr.ok and not rem_ghost.ok and not rem_uncont.ok and not self_cont.ok and bool(good_tr.ok) and eq_cleared and ldg.get_item(999999, sw0_id) != null,
		"Transfer/container guards verified; equipped transfer cleanly clears main_hand")

	var snap_circ: Dictionary = ldg.save_snapshot()
	var sc0: Dictionary = ((snap_circ["slots"] as Dictionary)["0"] as Dictionary)["containers"]
	(sc0["ct.pack"] as Dictionary)["parent_id"] = "ct.belt_pouch"
	(sc0["ct.belt_pouch"] as Dictionary)["parent_id"] = "ct.pack"
	snap_circ.erase("state_hash_hex")
	snap_circ["state_hash_hex"] = RealmRng.to_hex64(CraftProfile.hash64_variant(snap_circ))
	var res_circ := ItemLedger.load_snapshot(data, snap_circ)

	var snap_negc: Dictionary = ldg.save_snapshot()
	((snap_negc["slots"] as Dictionary)["0"] as Dictionary)["coin"] = -10
	snap_negc.erase("state_hash_hex")
	snap_negc["state_hash_hex"] = RealmRng.to_hex64(CraftProfile.hash64_variant(snap_negc))
	var res_negc := ItemLedger.load_snapshot(data, snap_negc)

	var snap_badtype: Dictionary = ldg.save_snapshot()
	((snap_badtype["slots"] as Dictionary)["0"] as Dictionary)["equipment"] = "corrupt_string"
	var res_badtype := ItemLedger.load_snapshot(data, snap_badtype)
	var res_non_dict := ItemLedger.load_snapshot(data, "not_a_dict")
	var res_item_nondict := ItemModel.from_dict(12345)
	check("C7", not res_circ.ok and not res_negc.ok and not res_badtype.ok and not res_non_dict.ok and not res_item_nondict.ok,
		"Snapshot structural validation: circular containers, neg coin & wrong-typed Variant payloads rejected cleanly")

	var none_h := LootRoller.roll_hoard(data, "none", 1, 1, "fen", "Wilgsluis", 200, 100)
	var empty_id := LootRoller.roll_hoard(data, "", 1, 1, "fen", "Wilgsluis", 200, 100)
	var nan_rich := LootRoller.roll_hoard(data, "goblin_hoard", 1, 1, "fen", "Wilgsluis", 200, 100, {"loot_richness": NAN})
	var neg_rich := LootRoller.roll_hoard(data, "goblin_hoard", 1, 1, "fen", "Wilgsluis", 200, 100, {"loot_richness": -1.0})
	var bad_tier := LootRoller.roll_npc_weapon(data, "alpine", "Frosthold", 1, "Guard", "mythic_fake", 1, 200, 100)
	var h_nan := CraftProfile.hash64_variant(NAN)
	var h_inf := CraftProfile.hash64_variant(INF)
	var h_ninf := CraftProfile.hash64_variant(-INF)
	check("C7", bool(none_h.ok) and int(none_h.roll_count) == 0 and (none_h.items as Array).is_empty() and not empty_id.ok and not nan_rich.ok and not neg_rich.ok and not bad_tier.ok and h_nan == CraftProfile.hash64_variant(NAN) and h_nan != h_inf and h_inf != h_ninf,
		"LootRoller edge cases & NaN/Inf fallback hashes deterministic & distinct")


# ------------------------------------------------------------------------------
# Gate C8: Per-Slot (slot, seq) ID Non-Collision + CommandOps + Format-3 SaveGame LDGR Round-Trip
# ------------------------------------------------------------------------------
func _gate_c8_ldgr_savegame_and_commandops(data: CraftingData) -> String:
	print("-- Gate C8: Per-Slot (slot, seq) ID Minting, CommandOps & Format-3 SaveGame LDGR Round-Trip --")
	var base_proc := {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 2, "skill": 55, "tool_q": 0.6, "station": "st.forge"}
	var forge_args := {"base": "wpn.blade.arming", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": base_proc}

	# 1. Per-slot (slot, seq) item ID minting non-collision & slot independence
	var l_a := ItemLedger.new(data, 424242, 220, 100)
	l_a.join_player(0, 0x101, "Player0", "Wilgsluis", "fenfolk", 500)
	l_a.join_player(1, 0x102, "Player1", "Frosthold", "fjordfolk", 500)
	var seen_ids: Dictionary = {}
	var s0_ids: Array[int] = []
	var s1_ids: Array[int] = []
	var all_i64_range := true
	var seq_slot_exact := true
	for k in 5:
		var r0 := l_a.submit_command(0, "forge_item", forge_args)
		var r1 := l_a.submit_command(1, "forge_item", forge_args)
		var id0 := int(r0.item_id)
		var id1 := int(r1.item_id)
		if id0 <= RealmRng.MAX_JSON_SAFE_INT or id1 <= RealmRng.MAX_JSON_SAFE_INT:
			all_i64_range = false
		if ItemLedger.item_id_slot(id0) != 0 or ItemLedger.item_id_seq(id0) != k + 1:
			seq_slot_exact = false
		if ItemLedger.item_id_slot(id1) != 1 or ItemLedger.item_id_seq(id1) != k + 1:
			seq_slot_exact = false
		seen_ids[id0] = true
		seen_ids[id1] = true
		s0_ids.append(id0)
		s1_ids.append(id1)

	# Verify Slot 1 mints identical IDs even if Slot 0 never forged anything!
	var l_b := ItemLedger.new(data, 424242, 220, 100)
	l_b.join_player(0, 0x101, "Player0", "Wilgsluis", "fenfolk", 500)
	l_b.join_player(1, 0x102, "Player1", "Frosthold", "fjordfolk", 500)
	var s1_indep := true
	for k in 5:
		var r1b := l_b.submit_command(1, "forge_item", forge_args)
		if int(r1b.item_id) != s1_ids[k]:
			s1_indep = false
	check("C8", seen_ids.size() == 10 and all_i64_range and seq_slot_exact and s1_indep,
		"Per-slot (slot, seq) item ID minting: 10/10 unique >2^53 $i64 IDs, exact (slot, seq) decoding & Slot 1 100%% independent of Slot 0 mints")

	# 2. CommandOps registration & GameCommand execution (built-in &'craft' + &'give_item' + registered ops)
	var ops_ok := CommandOps.has(&"craft") and CommandOps.has(&"give_item") and CommandOps.has(&"forge_item") and CommandOps.has(&"cook_dish") and CommandOps.has(&"brew_potion")
	var cmd_craft := GameCommand.make(0x101, &"craft", {"recipe": "steel_arming", "domain": "forge", "spec": forge_args}, 0, 1)
	var cmd_err := CommandOps.check_args(cmd_craft.op, cmd_craft.args)
	var craft_res := l_a.execute_command(cmd_craft)
	var cmd_give := GameCommand.make(0x101, &"give_item", {"to": 1, "item": int(craft_res.item_id), "price_cp": 10}, 0, 2)
	var give_err := CommandOps.check_args(cmd_give.op, cmd_give.args)
	var give_res := l_a.execute_command(cmd_give)
	check("C8", ops_ok and cmd_err == "" and bool(craft_res.ok) and give_err == "" and bool(give_res.ok) and l_a.get_item(1, int(craft_res.item_id)) != null,
		"CommandOps & GameCommand dispatch (&'craft' + &'give_item' + registered crafting ops) verified")

	# 3. Direct Format-3 .rlmsav SaveGame LDGR chunk write/validate/read round-trip
	var tmp_dir := OS.get_user_data_dir().path_join("step3_crafting_test")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var direct_path := tmp_dir.path_join("ldgr_direct.rlmsav")
	var ldgr_chunk := SaveGame.make_sectioned_chunk("LDGR", l_a.to_ldgr_sections())
	var hdr := {
		"world_seed": l_a.world_seed,
		"tick": l_a.current_tick,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "step3-test",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 2,
	}
	var env_chunks := [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0, 1])),
		ldgr_chunk,
	]
	var built := SaveGame.build_envelope(hdr, env_chunks)
	var wrote := SaveGame.atomic_write(direct_path, built["bytes"], false)
	var read_res := SaveGame.validate_file(direct_path)
	var restored := ItemLedger.new(data, l_a.world_seed, l_a.current_year, l_a.current_tick)
	var loaded_ldgr := {"ok": false}
	if bool(read_res["ok"]):
		var cbt: Dictionary = (read_res["envelope"] as Dictionary)["chunks_by_tag"]
		if cbt.has("LDGR"):
			loaded_ldgr = restored.load_ldgr_chunk(cbt["LDGR"])
	var direct_ok := bool(built["ok"]) and bool(wrote["ok"]) and bool(read_res["ok"]) and bool(loaded_ldgr["ok"]) and restored.slot_hash(0) == l_a.slot_hash(0) and restored.slot_hash(1) == l_a.slot_hash(1)
	check("C8", direct_ok,
		"Format-3 SaveGame LDGR direct write/validate/read round-trip bit-identical (slot0=%s, slot1=%s)" % [
			RealmRng.to_hex64(restored.slot_hash(0)), RealmRng.to_hex64(restored.slot_hash(1))])

	# 4. Full GameSession.register_subsystem("item_ledger", ...) save_to_file / load_from_file round-trip!
	var sess_path := tmp_dir.path_join("ldgr_session.rlmsav")
	var sess1 := GameSession.new(424242, "craft-world", false)
	var sess_ledger1 := ItemLedger.new(data, 424242, 220, 100)
	sess1.register_subsystem("item_ledger", sess_ledger1)
	sess1.join_slot(0x5101, 0, 0)
	sess1.join_slot(0x5102, 0, 1)
	var sf0 := sess_ledger1.submit_command(0, "forge_item", forge_args)
	sess_ledger1.submit_command(0, "name_item", {"item_id": int(sf0.item_id), "name": "Session-Blade"})
	sess_ledger1.submit_command(1, "brew_potion", {
		"base": "base.milk", "process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink", "station": "st.hearth",
	})
	var sv_r := sess1.save_to_file(sess_path, {"keep_backup": false})
	var sess2 := GameSession.new(0, "", false)
	var sess_ledger2 := ItemLedger.new(data, 424242, 220, 100)
	sess2.register_subsystem("item_ledger", sess_ledger2)
	var ld_r := sess2.load_from_file(sess_path, {"load_chronicle": false})
	var sess_ok := (
		bool(sv_r["ok"]) and bool(ld_r["ok"])
		and sess_ledger2.slot_hash(0) == sess_ledger1.slot_hash(0)
		and sess_ledger2.slot_hash(1) == sess_ledger1.slot_hash(1)
		and sess_ledger2.get_item(0, int(sf0.item_id)) != null
		and sess_ledger2.get_item(0, int(sf0.item_id)).display_name == "Session-Blade"
	)
	check("C8", sess_ok,
		"GameSession Format-3 .rlmsav LDGR subsystem round-trip bit-identical across both slots")

	# Clean up temp save files
	DirAccess.remove_absolute(direct_path)
	DirAccess.remove_absolute(sess_path)
	return RealmRng.to_hex64(CraftProfile.hash64_variant({
		"s0": restored.slot_hash(0),
		"s1": restored.slot_hash(1),
		"sess0": sess_ledger2.slot_hash(0),
		"sess1": sess_ledger2.slot_hash(1),
	}))


func _run_static_lint(dirs: Array) -> Dictionary:
	var s_regs: Array = []
	for p: Array in SINGLETON_PATTERNS:
		var r := RegEx.new()
		r.compile(String(p[0]))
		s_regs.append([r, String(p[1])])
	var r_regs: Array = []
	for p: Array in UNSEEDED_RNG_PATTERNS:
		var r := RegEx.new()
		r.compile(String(p[0]))
		r_regs.append([r, String(p[1])])

	var s_hits: Array[String] = []
	var r_hits: Array[String] = []
	for dir_path: String in dirs:
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		for fname: String in d.get_files():
			if not fname.ends_with(".gd"):
				continue
			var fp := dir_path.path_join(fname)
			var lines := FileAccess.get_file_as_string(fp).split("\n")
			for i in lines.size():
				var line := lines[i]
				var trimmed := line.strip_edges()
				if trimmed.begins_with("#"):
					continue
				var code := line.split("#")[0]
				for rp: Array in s_regs:
					if (rp[0] as RegEx).search(code):
						s_hits.append("%s:%d (%s)" % [fp, i + 1, rp[1]])
				for rp: Array in r_regs:
					if (rp[0] as RegEx).search(code):
						r_hits.append("%s:%d (%s)" % [fp, i + 1, rp[1]])
	return {"singleton_hits": s_hits, "rng_hits": r_hits}
