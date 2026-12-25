extends SceneTree
## Comprehensive Headless Gate Suite for the Post-M14 Deep Living-World Systems Pack (`game/post_m14/`).
##
## Verifies ALL 4 pillars + negative controls + 2-player isolation (`slot 0` vs `slot 1`) +
## real SaveGame Format-3 `.rlmsav` `$i64` round-trip + tamper atomic rollback + static hygiene lint!
##
## Run TWICE and prove 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://post_m14/tests/test_post_m14_world_systems.gd

const TEST_SEED := 141414
const ALT_SEED := 282828

var _passed := 0
var _failed := 0
var _digest: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	var orphans_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("=== POST-M14 DEEP LIVING-WORLD SYSTEMS GATE SUITE (game/post_m14/) ===")

	_gate_g1_hygiene_and_command_ops()
	_gate_g2_religion_doctrines_myths_and_schism()
	_gate_g3_mind_magic_law_willpower_and_backlash()
	_gate_g4_epoch_scrubber_300y_and_divergence()
	_gate_g5_culture_drift_and_3tier_vassalage()
	_gate_g6_session_2p_isolation_and_rlmsav_roundtrip()

	var orphans_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_end == orphans_start, "Zero orphan nodes leaked by suite", "before=%d after=%d" % [orphans_start, orphans_end])
	_digest["orphan_delta"] = orphans_end - orphans_start

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := RealmRng.hash_variant(_digest)
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== POST-M14 GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"
	])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	printerr("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


# ==============================================================================
# G1: Static Hygiene Lint & CommandOps Registration
# ==============================================================================

func _gate_g1_hygiene_and_command_ops() -> void:
	print("\n[G1] Static Hygiene Lint & CommandOps Registration")
	var reg_ok := PostM14Session.register_all_command_ops()
	var ops := PostM14Session.all_command_ops()
	var missing: Array[String] = []
	for op: StringName in ops:
		if not CommandOps.has(op):
			missing.append(String(op))
	_check(reg_ok and ops.size() == 18 and missing.is_empty(),
		"All 18 Post-M14 CommandOps registered cleanly",
		"ops=%d missing=%s" % [ops.size(), str(missing)])

	var owned_files: Array[String] = [
		"res://post_m14/religion_myths.gd",
		"res://post_m14/mind_magic.gd",
		"res://post_m14/epoch_scrubber.gd",
		"res://post_m14/culture_drift_vassalage.gd",
		"res://post_m14/post_m14_session.gd",
	]
	var forbidden := [
		[r'\b(randf|randi|randf_range|randi_range|randomize)\s*\(', "raw_rng"],
		[r'\bRandomNumberGenerator\b', "raw_rng_class"],
		[r'\b(var_to_bytes|bytes_to_var|store_var|get_var)\b', "forbidden_var_ser"],
		[r'^\s*func\s+(to_dict|from_dict)\s*\(', "unmapped_to_from_dict"],
		[r'\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b', "raw_key_token"],
		[r'static var (the_)?player\b', "player_singleton"],
		[r'get_first_node_in_group\(&?"player"\)', "player_group"],
	]
	var compiled: Array = []
	for spec: Array in forbidden:
		var rx := RegEx.new()
		rx.compile(String(spec[0]))
		compiled.append([rx, String(spec[1])])

	var hits: Array[String] = []
	for fp: String in owned_files:
		_check(FileAccess.file_exists(fp), "Module exists: %s" % fp.get_file())
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for idx in lines.size():
			var ln := lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			var code := ln.get_slice("#", 0)
			for item: Array in compiled:
				if (item[0] as RegEx).search(code) != null:
					hits.append("%s:%d:%s" % [fp.get_file(), idx + 1, String(item[1])])
	_check(hits.is_empty(), "Zero hygiene violations (RNG, raw keys, var_to_bytes, singletons, to_dict/from_dict)", str(hits))
	_digest["g1"] = {"ops": ops.size(), "hygiene_hits": hits.size()}


# ==============================================================================
# G2: Pillar 1 — Religion as Doctrines & Generated Myths
# ==============================================================================

func _gate_g2_religion_doctrines_myths_and_schism() -> void:
	print("\n[G2] Pillar 1 — Religion Doctrines, Chronicle Myths, Relics, Schisms & Heresy")
	var chron: Object = ClassDB.instantiate(&"Chronicle")
	chron.call(&"set_threads", 1)
	var ok_c := bool(chron.call(&"create_with", DataRoot.preset_path("old_empire"), TEST_SEED, DataRoot.schema_path(), {"world.size": "tiny"}))
	_check(ok_c, "Booted live C++ Chronicle for religion myth anchoring")
	chron.call(&"run_years", 15)

	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	var rel := ReligionMythsSim.new(TEST_SEED, nf)
	rel.register_slot(0)
	rel.register_slot(1)

	# Seed faiths directly from live Chronicle & generate creation myths + real historical legends
	var seed_res := rel.seed_from_chronicle(chron)
	_check(bool(seed_res["ok"]) and int(seed_res["count"]) >= 1,
		"Seeded orthodox faiths & 7-beat creation myths from live Chronicle",
		"faiths=%d" % int(seed_res["count"]))

	# Found two distinct doctrinal faiths: ornate Hearth faith (-65 iconoclasm) vs austere Iconoclast faith (+85 iconoclasm)
	var f_ornate_res := rel.found_faith("Vigil of the Hearth-Flame", "hearthfolk", {
		"asceticism": -20, "charity": 70, "zeal": 55, "iconoclasm": -65, "afterlife": 60
	}, {"structure": "monolatry", "settlement_ids": [101, 102]})
	var f_icon_res := rel.found_faith("Austere White-Wall Canon", "clanfolk", {
		"asceticism": 85, "charity": 25, "zeal": 65, "iconoclasm": 85, "afterlife": 40
	}, {"structure": "dualist", "settlement_ids": [201]})
	var fid_ornate := int(f_ornate_res["faith_id"])
	var fid_icon := int(f_icon_res["faith_id"])
	var docs_ornate: Dictionary = (f_ornate_res["faith"] as Dictionary)["doctrines"]
	_check(bool(f_ornate_res["ok"]) and bool(f_icon_res["ok"]) and docs_ornate.size() == 5 and fid_ornate > RealmRng.MAX_JSON_SAFE_INT,
		"5-axis integer doctrines (-100..+100) & >2^53 $i64 faith IDs created",
		"ornate_id=%s" % RealmRng.to_hex64(fid_ornate))

	# Anchor Creation Myth + Hero Legend + Martyr Legend + Miracle Canon to real Chronicle history!
	var cm := rel.generate_creation_myth(fid_ornate, chron)
	var leg := rel.ingest_chronicle_legends(chron, fid_ornate, 3)
	var ornate_myths := rel.get_myths_for_faith(fid_ornate)
	var myth_kinds: Array[String] = []
	var anchored_real_ids := 0
	for m: Dictionary in ornate_myths:
		myth_kinds.append(String(m["kind"]))
		if int(m["chronicle_event_id"]) != 0 and int(m["settlement_id"]) != 0 and String(m["chronicle_text"]).length() > 40:
			anchored_real_ids += 1
	_check(bool(cm["ok"]) and bool(leg["ok"]) and ("creation_myth" in myth_kinds) and ("hero_legend" in myth_kinds)
		and ("martyr_legend" in myth_kinds) and ("miracle_canon" in myth_kinds) and anchored_real_ids >= 4,
		"Creation myth, hero/martyr legends & miracle canon anchored to real Chronicle IDs",
		"kinds=%s anchored=%d" % [str(myth_kinds), anchored_real_ids])

	# Relic veneration: ornate faith gets strong pilgrim/ward bonus; iconoclast faith gets iconoclast penalty!
	var r_orn := rel.enshrine_relic(fid_ornate, 101, "Lantern of Saint Corvus", int((ornate_myths[0] as Dictionary)["notable_id"]), int((ornate_myths[0] as Dictionary)["myth_id"]), 3, 0)
	var r_ico := rel.enshrine_relic(fid_icon, 201, "Gilded Ossuary Casket", 0, 0, 3, 1)
	var ven_orn := rel.compute_relic_veneration(101)
	var ven_ico := rel.compute_relic_veneration(201)
	_check(bool(r_orn["ok"]) and bool(r_ico["ok"])
		and int(ven_orn["pilgrim_morale_bp"]) > int(ven_ico["pilgrim_morale_bp"]) * 2
		and int(ven_orn["iconoclast_penalties"]) == 0 and int(ven_ico["iconoclast_penalties"]) == 1,
		"Relic veneration scales strongly for ornate faith and penalizes high-iconoclasm faith",
		"ornate_bp=%d iconoclast_bp=%d" % [int(ven_orn["pilgrim_morale_bp"]), int(ven_ico["pilgrim_morale_bp"])])

	# NEGATIVE CONTROL: Stable faith with aligned local doctrine & zero crisis must NOT schism!
	var stable_chk := rel.evaluate_and_trigger_schism(fid_ornate, 101, {
		"asceticism": -15, "charity": 65, "zeal": 50, "iconoclasm": -60, "afterlife": 55
	}, {}, 0)
	_check(bool(stable_chk["ok"]) and not bool(stable_chk["schism_triggered"]) and int(stable_chk["rival_faith_id"]) == 0,
		"Neg control: stable aligned faith with zero crisis does NOT schism",
		"pressure=%d/%d" % [int(stable_chk["pressure"]), int(stable_chk["threshold"])])

	# POSITIVE: Extreme doctrine divergence + famine & iconoclast dispute -> deterministic sectarian schism!
	var faith_count_before := rel.faiths.size()
	var schism_res := rel.evaluate_and_trigger_schism(fid_ornate, 102, {
		"asceticism": 90, "charity": -20, "zeal": 95, "iconoclasm": 90, "afterlife": -40
	}, {"famine_severity": 75, "iconoclast_dispute": 85, "clergy_corruption": 60}, 0)
	var rival_id := int(schism_res["rival_faith_id"])
	_check(bool(schism_res["ok"]) and bool(schism_res["schism_triggered"])
		and rival_id != 0 and rival_id != fid_ornate
		and rel.faiths.size() == faith_count_before + 1
		and int((rel.faiths[rival_id] as Dictionary)["parent_faith_id"]) == fid_ornate
		and not (102 in ((rel.faiths[fid_ornate] as Dictionary)["adherent_settlements"] as Array))
		and (102 in ((rel.faiths[rival_id] as Dictionary)["adherent_settlements"] as Array)),
		"Schism pressure triggers deterministic sectarian split with new rival faith ID",
		"rival=%s pressure=%d/%d" % [String(schism_res["rival_faith_name"]), int(schism_res["pressure"]), int(schism_res["threshold"])])

	# Heresy accusation bridged cleanly to NoticeFeed (slot 0 ONLY; slot 1 unaffected!)
	var s1_j_before := nf.get_journal(1).size()
	var acc := rel.accuse_heresy(0, fid_ornate, 90001, 101, "Smashing altar icons during winter vigil", "Brother Vane", 82)
	var s0_j := nf.get_journal(0)
	var saw_accuse := false
	var saw_trial := false
	for item_v in s0_j:
		var ek := String((item_v as Dictionary).get("entry_key", ""))
		if ek == "deed.Accuse":
			saw_accuse = true
		elif ek == "event.WitchTrial":
			saw_trial = true
	_check(bool(acc["ok"]) and bool(acc["acted_on"]) and bool(acc["trial_escalated"])
		and saw_accuse and saw_trial and nf.get_journal(1).size() == s1_j_before,
		"Heresy accusation bridged to NoticeFeed (deed.Accuse + event.WitchTrial) strictly on slot 0",
		"verdict=%s s0_journal=%d" % [String(acc["verdict"]), s0_j.size()])

	_digest["g2"] = {
		"state_hash": rel.state_hash(),
		"rival_name": String(schism_res["rival_faith_name"]),
		"rival_id_hex": RealmRng.to_hex64(rival_id),
		"ornate_ven_bp": int(ven_orn["pilgrim_morale_bp"]),
		"icon_ven_bp": int(ven_ico["pilgrim_morale_bp"]),
		"accuse_verdict": String(acc["verdict"]),
	}


# ==============================================================================
# G3: Pillar 2 — Mind Magic Discipline
# ==============================================================================

func _gate_g3_mind_magic_law_willpower_and_backlash() -> void:
	print("\n[G3] Pillar 2 — Mind Magic (5 Spells, M9CasterLawMorph, Willpower Save, Backlash, 2P Isolation)")
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	var morph := M9CasterLawMorph.new()
	var mind := MindMagicSim.new(TEST_SEED, morph, nf)
	mind.register_slot(0, {"mind_skill": 28, "caster_rank": 2})
	mind.register_slot(1, {"mind_skill": 28, "caster_rank": 2})

	# Configure regional legality: 10 = legal ("free"), 20 = licensed, 30 = banned
	mind.set_region_law(10, "legal")
	mind.set_region_law(20, "licensed")
	mind.set_region_law(30, "banned")
	mind.grant_licence(0, 20)

	# Targets with canonical Notables trait axes (bold, pious, honest, hot)
	var weak_target := {
		"id": 40001, "name": "Timid Peddler",
		"traits": {"bold": -55, "kind": 20, "honest": -25, "greedy": 40, "pious": -35, "ambitious": 0, "loyal": -10, "hot": 85},
		"rank": 0, "ward_strength": 0,
	}
	var iron_will_target := {
		"id": 40002, "name": "High Inquisitor Valen",
		"traits": {"bold": 92, "kind": 10, "honest": 88, "greedy": -20, "pious": 95, "ambitious": 30, "loyal": 80, "hot": -50},
		"rank": 7, "ward_strength": 55,
	}

	# 1. Lawful cast in LEGAL region (`calm`) -> NO illegal deed, NO bounty!
	var r_legal := mind.cast_mind_spell(0, "calm", weak_target, 10, {"witness_count": 2, "guards_in_sight": true})
	_check(bool(r_legal["ok"]) and bool(r_legal["succeeded"]) and not bool(r_legal["is_unlawful"])
		and (r_legal["deeds_emitted"] as Array).is_empty() and int(r_legal["bounty_incurred"]) == 0,
		"Lawful 'calm' in legal region succeeds with zero IllegalCasting deed & zero bounty",
		"save=%d vs power=%d" % [int(r_legal["save_total"]), int(r_legal["caster_power"])])

	# 2. Licensed vs unlicensed cast in LICENSED region (`illusion_decoy`)
	var r_lic_ok := mind.cast_mind_spell(0, "illusion_decoy", weak_target, 20, {"witness_count": 1})
	var r_unlic := mind.cast_mind_spell(1, "illusion_decoy", weak_target, 20, {"witness_count": 2, "guards_in_sight": true})
	_check(bool(r_lic_ok["ok"]) and not bool(r_lic_ok["is_unlawful"]),
		"Licensed slot 0 casts 'illusion_decoy' lawfully in licensed region")
	_check(bool(r_unlic["ok"]) and bool(r_unlic["is_unlawful"]) and String(r_unlic["legality_reason"]) == "unlicensed_casting"
		and ("IllegalCasting" in (r_unlic["deeds_emitted"] as Array)),
		"Neg control: unlicensed slot 1 triggers IllegalCasting deed in licensed region")

	# 3. BANNED region cast (`dread`) -> unlawful coercion emits BOTH IllegalCasting & Bewitch + bounty!
	var r_ban := mind.cast_mind_spell(0, "dread", weak_target, 30, {"witness_count": 3, "guards_in_sight": true})
	var ban_deeds: Array = r_ban["deeds_emitted"]
	_check(bool(r_ban["ok"]) and bool(r_ban["is_unlawful"]) and ("IllegalCasting" in ban_deeds) and ("Bewitch" in ban_deeds)
		and int(r_ban["bounty_incurred"]) > 0,
		"Banned region 'dread' emits IllegalCasting + Bewitch deeds and accrues bounty",
		"deeds=%s bounty=%d" % [str(ban_deeds), int(r_ban["bounty_incurred"])])

	# 4. Also exercise `memory_veil` cleanly on weak target
	var r_veil := mind.cast_mind_spell(0, "memory_veil", weak_target, 10, {"witness_count": 0, "has_licence": true})
	_check(bool(r_veil["ok"]) and bool(r_veil["succeeded"]) and String((mind.active_effects[40001] as Dictionary)["effect_tag"]) == "veiled_memory",
		"'memory_veil' lands cleanly on low-willpower target")

	# 5. NEGATIVE CONTROL: High-willpower target (Bold+Pious+Honest+Rank+Ward) RESISTS `truth_compel` -> psychic backlash!
	var strain_pre := int(mind.get_slot_state(0)["mental_strain"])
	var r_resist := mind.cast_mind_spell(0, "truth_compel", iron_will_target, 30, {"witness_count": 2, "guards_in_sight": true})
	var s0_after := mind.get_slot_state(0)
	_check(bool(r_resist["ok"]) and bool(r_resist["target_resisted"]) and not bool(r_resist["succeeded"])
		and bool(r_resist["backlash_triggered"]) and int(r_resist["backlash_stun_ticks"]) > 0
		and int(s0_after["mental_strain"]) > strain_pre + 22
		and ("Bewitch" in (r_resist["deeds_emitted"] as Array)) and ("IllegalCasting" in (r_resist["deeds_emitted"] as Array)),
		"Neg control: high-willpower target resists 'truth_compel', triggering psychic backlash & unlawful coercion deeds",
		"will=%d save=%d vs power=%d backlash=%s strain=%d" % [
			int((r_resist["willpower"] as Dictionary)["willpower_score"]),
			int(r_resist["save_total"]),
			int(r_resist["caster_power"]),
			String(r_resist["backlash_severity"]),
			int(s0_after["mental_strain"]),
		])

	# Backlash stun blocks immediate recast until recovery!
	var r_stunned := mind.cast_mind_spell(0, "calm", weak_target, 10, {})
	_check(not bool(r_stunned["ok"]) and String(r_stunned["error"]) == "caster_recovering_from_backlash",
		"Neg control: backlash stun prevents immediate recast on slot 0")

	# Verify 2-player isolation: slot 1 can STILL cast cleanly while slot 0 is backlash-stunned!
	var s0_hash_pre := mind.slot_hash(0)
	var s0_j_pre := nf.get_journal(0).size()
	var r_s1 := mind.cast_mind_spell(1, "calm", weak_target, 10, {})
	_check(bool(r_s1["ok"]) and mind.slot_hash(0) == s0_hash_pre and nf.get_journal(0).size() == s0_j_pre,
		"2-player isolation: slot 1 cast leaves backlash-stunned slot 0 & its NoticeFeed bit-identical")

	# Recovery clears stun & lowers strain
	var rec := mind.recover_strain(0, 180)
	_check(bool(rec["ok"]) and int(rec["backlash_stun_ticks"]) == 0 and int(rec["mental_strain"]) < int(s0_after["mental_strain"]),
		"recover_strain clears backlash stun and eases mental strain",
		"strain=%d" % int(rec["mental_strain"]))

	_digest["g3"] = {
		"state_hash": mind.state_hash(),
		"slot0_hash": mind.slot_hash(0),
		"slot1_hash": mind.slot_hash(1),
		"iron_will_score": int((r_resist["willpower"] as Dictionary)["willpower_score"]),
		"backlash_severity": String(r_resist["backlash_severity"]),
	}


# ==============================================================================
# G4: Pillar 3 — 300-Year Epoch Keyframe Scrubber & Divergence Diff
# ==============================================================================

func _gate_g4_epoch_scrubber_300y_and_divergence() -> void:
	print("\n[G4] Pillar 3 — 300-Year Epoch Keyframe Scrubber & Deterministic Divergence Diff")
	var sc := EpochScrubber.new(TEST_SEED)
	sc.register_slot(0)
	sc.register_slot(1)

	var t_cap0 := Time.get_ticks_msec()
	var cap_a := sc.capture_epoch_timeline(TEST_SEED, "old_empire", 300, 10, {
		"label": "baseline_300y",
		"world_size": "tiny",
		"threads": 1,
		"base_religion_count": 2,
	})
	var ms_a := Time.get_ticks_msec() - t_cap0
	_check(bool(cap_a["ok"]) and int(cap_a["keyframe_count"]) == 31 and int(cap_a["final_year"]) == 300,
		"Captured full 300-year live Chronicle timeline (31 decadal keyframes Y0..Y300)",
		"elapsed=%dms digest=%s" % [ms_a, String(cap_a["timeline_digest"]).substr(0, 12)])

	# Verify strict monotonicity & keyframe completeness
	var tl_a: Dictionary = sc.get_timeline("baseline_300y")
	var kfs_a: Array = tl_a["keyframes"]
	var mono_ok := true
	var prev_tick := -1
	var prev_ev := -1
	for i in kfs_a.size():
		var kf: Dictionary = kfs_a[i]
		if int(kf["year"]) != i * 10:
			mono_ok = false
		if int(kf["tick"]) <= prev_tick or int(kf["event_count"]) < prev_ev:
			mono_ok = false
		if String(kf["chronicle_state_hash"]).is_empty() or String(kf["canonical_digest"]).length() != 64:
			mono_ok = false
		if int(kf["population"]) <= 0 or int(kf["dynasties"]) <= 0 or int(kf["religions"]) <= 0:
			mono_ok = false
		prev_tick = int(kf["tick"])
		prev_ev = int(kf["event_count"])
	_check(mono_ok, "All 31 KEYF keyframes strictly monotonic with live Chronicle hashes & SHA-256 digests")

	# Non-destructive scrub_to_year (exact decadal + interpolated mid-decade + isolated per-slot cursors)
	var live_tick_before := int(sc.last_chronicle().call(&"get_tick"))
	var live_hash_before := String(sc.last_chronicle().call(&"state_hash"))
	var tl_hash_before := sc.state_hash()

	var scrub_120 := sc.scrub_to_year(120, "baseline_300y", 0)
	var scrub_145 := sc.scrub_to_year(145, "baseline_300y", 1)
	var scrub_oob := sc.scrub_to_year(350, "baseline_300y", 0)
	# Mutate the returned copy to prove stored keyframes are immutable!
	if bool(scrub_120["ok"]):
		(scrub_120["keyframe"] as Dictionary)["population"] = -999999

	var scrub_120_again := sc.scrub_to_year(120, "baseline_300y", 0)
	_check(bool(scrub_120["ok"]) and String(scrub_120["mode"]) == "exact"
		and bool(scrub_145["ok"]) and String(scrub_145["mode"]) == "interpolated"
		and int(scrub_145["prev_year"]) == 140 and int(scrub_145["next_year"]) == 150
		and not bool(scrub_oob["ok"])
		and int((scrub_120_again["keyframe"] as Dictionary)["population"]) > 0
		and int(sc.last_chronicle().call(&"get_tick")) == live_tick_before
		and String(sc.last_chronicle().call(&"state_hash")) == live_hash_before,
		"Non-destructive scrub_to_year preserves live Chronicle & keyframe immutability (Y120 exact, Y145 bracketed)")
	_check(int(sc.get_slot_state(0)["scrub_year"]) == 120 and int(sc.get_slot_state(1)["scrub_year"]) == 145,
		"Per-slot scrub cursors isolated (slot 0 @ Y120, slot 1 @ Y145)")
	_check(tl_hash_before != "", "Pre-scrub scrubber state hash captured")

	# NEGATIVE CONTROL: Self-diff must report identical=true, first_divergence_year=-1
	var diff_self := sc.diff_timelines("baseline_300y", "baseline_300y")
	_check(bool(diff_self["ok"]) and bool(diff_self["identical"]) and int(diff_self["first_divergence_year"]) == -1,
		"Neg control: self-diff reports identical=true with zero divergence")

	# Same-seed INTERVENTION timeline (Year 40 crisis nudge + town fire) vs baseline!
	var cap_int := sc.capture_epoch_timeline(TEST_SEED, "old_empire", 300, 10, {
		"label": "intervened_y40",
		"world_size": "tiny",
		"threads": 1,
		"base_religion_count": 2,
		"interventions": {
			40: [
				{"kind": "nudge", "target": 0, "trait": 0, "delta": 55},
				{"kind": "ignite", "settlement_index": 0, "intensity": 230, "delay_hours": 1},
			],
		},
	})
	var diff_int := sc.diff_timelines("baseline_300y", "intervened_y40")
	_check(bool(cap_int["ok"]) and bool(diff_int["ok"]) and not bool(diff_int["identical"])
		and int(diff_int["first_divergence_year"]) == 40
		and int(diff_int["compared_keyframes"]) == 31,
		"Same-seed Year-40 intervention timeline matches Y0..Y30 and diverges deterministically at Y40!",
		"first_div=Y%d max_pop_delta=%d@Y%d" % [
			int(diff_int["first_divergence_year"]),
			int(diff_int["max_pop_delta"]),
			int(diff_int["max_pop_delta_year"]),
		])

	# Different-seed timeline divergence diff
	var cap_alt := sc.capture_epoch_timeline(ALT_SEED, "old_empire", 300, 10, {
		"label": "alt_seed_300y",
		"world_size": "tiny",
		"threads": 1,
		"base_religion_count": 2,
	})
	var diff_alt := sc.diff_timelines("baseline_300y", "alt_seed_300y")
	_check(bool(cap_alt["ok"]) and bool(diff_alt["ok"]) and not bool(diff_alt["identical"])
		and int(diff_alt["first_divergence_year"]) == 0,
		"Different-seed 300-year divergence diff cleanly detects Y0 divergence",
		"diff_digest=%s" % String(diff_alt["diff_digest"]).substr(0, 12))

	_digest["g4"] = {
		"baseline_digest": String(cap_a["timeline_digest"]),
		"intervened_digest": String(cap_int["timeline_digest"]),
		"diff_int_digest": String(diff_int["diff_digest"]),
		"diff_alt_digest": String(diff_alt["diff_digest"]),
		"y300_pop_base": int((kfs_a[30] as Dictionary)["population"]),
	}


# ==============================================================================
# G5: Pillar 4 — Culture Drift & Deep 3-Tier Vassalage
# ==============================================================================

func _gate_g5_culture_drift_and_3tier_vassalage() -> void:
	print("\n[G5] Pillar 4 — Culture Drift & Deep 3-Tier Feudal Vassalage (Crown -> Duke -> Baron -> Reeve)")
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	var cf := CultureDriftVassalage.new(TEST_SEED, nf)
	cf.register_slot(0)
	cf.register_slot(1)

	# --- Part A: Multi-generation settlement culture drift ---
	var reg_s := cf.register_settlement_culture(501, "Oakhaven", "hearthfolk")
	_check(bool(reg_s["ok"]) and String((reg_s["settlement"] as Dictionary)["core_lineage"]) == "hearthfolk",
		"Registered settlement 'Oakhaven' with core_lineage='hearthfolk'")

	var init_traits: Dictionary = ((reg_s["settlement"] as Dictionary)["trait_weights"] as Dictionary).duplicate(true)
	var pressures := [
		{"source_culture": "imperial", "kind": "trade_route", "intensity_bp": 8000},
		{"source_culture": "fjordfolk", "kind": "migration", "intensity_bp": 6500},
		{"source_culture": "imperial", "kind": "conquest_occupation", "intensity_bp": 5000},
	]
	var last_drift: Dictionary = {}
	for _g in 5:
		last_drift = cf.step_culture_generation(501, pressures, 0)

	var shares: Dictionary = last_drift["culture_shares_bp"]
	var banners: Dictionary = last_drift["banner_accent_weights_bp"]
	var shares_sum := 0
	for k in shares.keys():
		shares_sum += int(shares[k])
	var banners_sum := 0
	for k in banners.keys():
		banners_sum += int(banners[k])
	var drifted_traits: Dictionary = last_drift["trait_weights"]
	var traits_changed := int(drifted_traits["bold"]) != int(init_traits["bold"]) or int(drifted_traits["ambitious"]) != int(init_traits["ambitious"])

	_check(bool(last_drift["ok"]) and int(last_drift["generation"]) == 5
		and String(last_drift["core_lineage"]) == "hearthfolk"
		and int(shares.get("hearthfolk", 0)) >= CultureDriftVassalage.CORE_LINEAGE_FLOOR_BP
		and shares_sum == 10000 and banners_sum == 10000
		and traits_changed
		and (last_drift["loanwords"] as Array).size() >= 2
		and (last_drift["dialect_markers"] as Array).size() >= 3
		and banners.size() >= 3,
		"5-gen culture drift shifts traits, adopts loanwords/dialects & banner accents while preserving core_lineage & exact 10000 bp!",
		"core_bp=%d loanwords=%d banners=%d" % [
			int(shares["hearthfolk"]),
			(last_drift["loanwords"] as Array).size(),
			banners.size(),
		])

	# --- Part B: Deep 3-Tier Feudal Vassalage (Crown -> Duke -> Baron -> Reeve) ---
	var r_crown := cf.create_feudal_node("High Crown of Aldmoor", CultureDriftVassalage.TIER_CROWN, 5000, 1200, {"settlement_ids": [501], "admin_vassal_cap": 2})
	var r_duke_a := cf.create_feudal_node("Duchy of Northmark", CultureDriftVassalage.TIER_DUKE, 2600, 700, {"settlement_ids": [502], "loyalty": 760})
	var r_duke_b := cf.create_feudal_node("Duchy of Ironvale", CultureDriftVassalage.TIER_DUKE, 2100, 650, {"settlement_ids": [503], "loyalty": 620})
	var r_baron := cf.create_feudal_node("Barony of Briarford", CultureDriftVassalage.TIER_BARON, 1350, 400, {"settlement_ids": [504], "loyalty": 750})
	var r_reeve_1 := cf.create_feudal_node("Reeve of Millbrook", CultureDriftVassalage.TIER_REEVE, 777, 180, {"settlement_ids": [505], "loyalty": 740})
	var r_reeve_2 := cf.create_feudal_node("Reeve of Ashcroft", CultureDriftVassalage.TIER_REEVE, 913, 210, {"settlement_ids": [506], "loyalty": 730})

	var id_crown := int(r_crown["vassal_id"])
	var id_duke_a := int(r_duke_a["vassal_id"])
	var id_duke_b := int(r_duke_b["vassal_id"])
	var id_baron := int(r_baron["vassal_id"])
	var id_reeve_1 := int(r_reeve_1["vassal_id"])
	var id_reeve_2 := int(r_reeve_2["vassal_id"])

	# NEGATIVE CONTROL: Skipping tiers (Reeve swearing directly to Crown) must fail!
	var bad_homage := cf.swear_homage(id_reeve_1, id_crown, 2000, 2000)
	_check(not bool(bad_homage["ok"]) and String(bad_homage["error"]) == "tier_hierarchy_mismatch",
		"Neg control: tier-skipping homage (Reeve -> Crown) rejected cleanly")

	# Swear full 4-tier chain with tricky non-round integer basis points (1750, 2333, 3125 bp)!
	var h1 := cf.swear_homage(id_duke_a, id_crown, 1750, 2500, 0)
	var h2 := cf.swear_homage(id_duke_b, id_crown, 1800, 2500, 0)
	var h3 := cf.swear_homage(id_baron, id_duke_a, 2333, 3000, 0)
	var h4 := cf.swear_homage(id_reeve_1, id_baron, 3125, 3500, 0)
	var h5 := cf.swear_homage(id_reeve_2, id_baron, 2875, 3500, 0)
	_check(bool(h1["ok"]) and bool(h2["ok"]) and bool(h3["ok"]) and bool(h4["ok"]) and bool(h5["ok"]),
		"Sworn full 3-tier homage hierarchy (Crown -> Duke -> Baron -> Reeve)")

	# Exact integer tax cascade conservation across all 4 tiers!
	var tax_res := cf.collect_tax_cascade(id_crown, 0)
	var split_r1 := cf.compute_effective_tier_split_bp(id_reeve_1)
	var split_r2 := cf.compute_effective_tier_split_bp(id_reeve_2)
	_check(bool(tax_res["ok"]) and int(tax_res["conservation_error"]) == 0
		and int(tax_res["total_net_retained"]) == int(tax_res["total_gross_income"])
		and bool(tax_res["all_leaf_splits_exact_10000_bp"])
		and int(split_r1["sum_bp"]) == 10000 and int(split_r2["sum_bp"]) == 10000
		and int(split_r1["crown_bp"]) > 0 and int(split_r1["duke_bp"]) > 0
		and int(split_r1["baron_bp"]) > 0 and int(split_r1["reeve_bp"]) > 0,
		"Recursive 4-tier integer tax cascade conserves exact 100.00% (0 coin drift & exact 10000 bp split!)",
		"gross=%d retained=%d r1_split=[R:%d B:%d D:%d C:%d]" % [
			int(tax_res["total_gross_income"]),
			int(tax_res["total_net_retained"]),
			int(split_r1["reeve_bp"]),
			int(split_r1["baron_bp"]),
			int(split_r1["duke_bp"]),
			int(split_r1["crown_bp"]),
		])

	# Liege-levy muster gathers troops recursively across all 4 tiers
	var muster := cf.muster_liege_levies(id_crown, 0)
	_check(bool(muster["ok"]) and int(muster["total_levies"]) > 1600 and (muster["contributors"] as Array).size() == 6,
		"Recursive liege-levy muster gathers banners across Crown, Dukes, Barons & Reeves",
		"total_levies=%d contributors=%d" % [int(muster["total_levies"]), (muster["contributors"] as Array).size()])

	# NEGATIVE CONTROL: Under fair taxation & within admin cap, 3 seasons yield ZERO rebellions!
	var fair_s := cf.step_feudal_season(id_crown, 3, 0)
	_check(bool(fair_s["ok"]) and int(fair_s["secession_count"]) == 0 and not bool((cf.vassals[id_duke_b] as Dictionary)["seceded"]),
		"Neg control: fair tax rate & balanced realm produces ZERO rebellions over 3 seasons")

	# POSITIVE: Tyrannical tax rate (7000 bp = 70%) on Duke of Ironvale -> loyalty collapse & SECESSION!
	cf.set_vassal_tax_rate(id_duke_b, 7000)
	var rebel_s := cf.step_feudal_season(id_crown, 4, 0)
	var duke_b_post: Dictionary = cf.vassals[id_duke_b]
	var saw_revolt_notice := false
	for item_v in nf.get_journal(0):
		if String((item_v as Dictionary).get("entry_key", "")) == "event.Revolt":
			saw_revolt_notice = true
			break
	_check(bool(rebel_s["ok"]) and int(rebel_s["secession_count"]) >= 1
		and bool(duke_b_post["seceded"]) and int(duke_b_post["tier"]) == CultureDriftVassalage.TIER_CROWN
		and int(duke_b_post["liege_id"]) == 0 and int(duke_b_post["seceded_realm_id"]) != 0
		and not bool((duke_b_post["homage_oath"] as Dictionary)["active"])
		and saw_revolt_notice,
		"Tyrannical 70% tax triggers deterministic secession/rebellion & bridges event.Revolt to NoticeFeed!",
		"seceded_realm=%s loyalty=%d" % [RealmRng.to_hex64(int(duke_b_post["seceded_realm_id"])), int(duke_b_post["loyalty"])])

	_digest["g5"] = {
		"state_hash": cf.state_hash(),
		"r1_split": split_r1,
		"tax_gross": int(tax_res["total_gross_income"]),
		"total_levies": int(muster["total_levies"]),
		"rebellions": cf.rebellion_log.size(),
	}


# ==============================================================================
# G6: Unified PostM14Session, 2-Player Isolation & Format-3 `.rlmsav` Round-Trip
# ==============================================================================

func _gate_g6_session_2p_isolation_and_rlmsav_roundtrip() -> void:
	print("\n[G6] PostM14Session Coordinator, 2-Player Isolation & SaveGame Format-3 (.rlmsav) $i64 Round-Trip")
	var sess := PostM14Session.new(TEST_SEED)
	var j0 := sess.join_player(0, "Archivist Lyra", {"mind_skill": 30, "caster_rank": 3})
	var j1 := sess.join_player(1, "Envoy Garrick", {"mind_skill": 25, "caster_rank": 2})
	_check(bool(j0["ok"]) and bool(j1["ok"]) and sess.slots.count() == 2,
		"PostM14Session joined slots 0 & 1 cleanly via PlayerSlots & NoticeFeed")

	# Slot 0 baseline commands across all 4 pillars via canonical GameCommand + CommandOps
	var c0_faith := sess.execute_command(GameCommand.make(1, &"pm14_found_faith", {
		"name": "Order of the Brass Lantern", "culture_id": "hearthfolk",
		"doctrines": {"asceticism": 10, "charity": 60, "zeal": 45, "iconoclasm": -30, "afterlife": 50},
	}, 0, 1))
	var fid0 := int(c0_faith["faith_id"])
	var c0_relic := sess.execute_command(GameCommand.make(1, &"pm14_enshrine_relic", {
		"faith_id": fid0, "settlement_id": 701, "relic_name": "Bronze Astrolabe", "tier": 2,
	}, 0, 2))
	sess.mind_magic.set_region_law(701, "legal")
	sess.mind_magic.set_region_law(702, "banned")
	var c0_mind := sess.execute_command(GameCommand.make(1, &"pm14_mind_cast", {
		"spell_form": "calm",
		"target": {"id": 8001, "name": "Excitable Baker", "traits": {"bold": -20, "pious": 0, "honest": 10, "hot": 70}, "rank": 0, "ward_strength": 0},
		"region_id": 701,
		"context": {"settlement_id": 701},
	}, 0, 3))
	var c0_ep := sess.execute_command(GameCommand.make(1, &"pm14_epoch_capture", {
		"seed": TEST_SEED, "preset": "old_empire", "target_years": 60, "interval_years": 10,
		"opts": {"label": "sess_ep", "world_size": "tiny", "threads": 1},
	}, 0, 4))
	var c0_sc := sess.execute_command(GameCommand.make(1, &"pm14_epoch_scrub", {"year": 30, "timeline": "sess_ep"}, 0, 5))
	sess.culture_feudal.register_settlement_culture(701, "Lanternford", "hearthfolk")
	var c0_dr := sess.execute_command(GameCommand.make(1, &"pm14_step_culture_drift", {
		"settlement_id": 701,
		"pressures": [{"source_culture": "imperial", "kind": "trade_route", "intensity_bp": 6000}],
	}, 0, 6))
	_check(bool(c0_faith["ok"]) and bool(c0_relic["ok"]) and bool(c0_mind["ok"])
		and bool(c0_ep["ok"]) and bool(c0_sc["ok"]) and bool(c0_dr["ok"]),
		"Slot 0 executed canonical GameCommands across all 4 Post-M14 pillars")

	# Snapshot Slot 0 hashes & NoticeFeed BEFORE heavy Slot 1 mutations!
	var s0_hash_before := sess.slot_hash(0)
	var s0_journal_before := sess.notice_feed.get_journal(0).size()

	# Heavy mutations strictly on Slot 1 across ALL 4 pillars!
	sess.execute_command(GameCommand.make(2, &"pm14_accuse_heresy", {
		"faith_id": fid0, "target_notable_id": 9901, "settlement_id": 702,
		"charge": "Profaning temple tithe seals", "target_name": "Clerk Hobb", "evidence_strength": 85,
	}, 1, 1))
	sess.advance_ticks(20)
	sess.execute_command(GameCommand.make(2, &"pm14_mind_cast", {
		"spell_form": "dread",
		"target": {"id": 8002, "name": "City Bailiff", "traits": {"bold": 10, "pious": 20, "honest": 30, "hot": 40}, "rank": 1, "ward_strength": 0},
		"region_id": 702,
		"context": {"settlement_id": 702, "witness_count": 3, "guards_in_sight": true},
	}, 1, 2))
	sess.advance_ticks(20)
	sess.execute_command(GameCommand.make(2, &"pm14_epoch_scrub", {"year": 50, "timeline": "sess_ep"}, 1, 3))
	var cr := sess.culture_feudal.create_feudal_node("Crown of Westmarch", 0, 3000, 800)
	var dk := sess.culture_feudal.create_feudal_node("Duke of Moss", 1, 1500, 400)
	sess.execute_command(GameCommand.make(2, &"pm14_swear_homage", {
		"vassal_id": int(dk["vassal_id"]), "liege_id": int(cr["vassal_id"]), "tax_rate_bp": 2250, "levy_rate_bp": 3000,
	}, 1, 4))
	sess.execute_command(GameCommand.make(2, &"pm14_collect_taxes", {"crown_id": int(cr["vassal_id"])}, 1, 5))

	var s0_hash_after := sess.slot_hash(0)
	var s0_journal_after := sess.notice_feed.get_journal(0).size()
	var s1_journal := sess.notice_feed.get_journal(1).size()
	_check(s0_hash_before == s0_hash_after and s0_journal_before == s0_journal_after
		and s0_hash_before != sess.slot_hash(1) and s1_journal >= 3,
		"2-player isolation: heavy slot 1 actions across all 4 pillars leave slot 0 hash & NoticeFeed bit-identical!",
		"s0_j=%d s1_j=%d" % [s0_journal_after, s1_journal])

	# Real SaveGame Format-3 `.rlmsav` round-trip (`KEYF` + `PLYR` + `RSCH` + `END_`)!
	var pre_state_hash := sess.state_hash()
	var pre_s0 := sess.slot_hash(0)
	var pre_s1 := sess.slot_hash(1)
	var pre_nf0 := RealmRng.hash_variant(sess.notice_feed.to_dict(0))
	var pre_nf1 := RealmRng.hash_variant(sess.notice_feed.to_dict(1))
	var save_path := OS.get_user_data_dir().path_join("test_post_m14_world_v3.rlmsav")

	var sv := sess.save_to_rlmsav(save_path, {"label": "post_m14_gate"})
	var val := SaveGame.validate_file(save_path)
	_check(bool(sv["ok"]) and bool(val["ok"]),
		"SaveGame Format-3 (.rlmsav) wrote & validated RLMSAVE envelope (KEYF + PLYR + RSCH + END_)",
		"bytes=%d" % int(sv.get("bytes", 0)))

	var sess2 := PostM14Session.new(0)
	var ld := sess2.load_from_rlmsav(save_path)
	_check(bool(ld["ok"]) and int(ld.get("format_version", 0)) == SaveGame.FORMAT_VERSION
		and sess2.state_hash() == pre_state_hash
		and sess2.slot_hash(0) == pre_s0 and sess2.slot_hash(1) == pre_s1
		and RealmRng.hash_variant(sess2.notice_feed.to_dict(0)) == pre_nf0
		and RealmRng.hash_variant(sess2.notice_feed.to_dict(1)) == pre_nf1
		and sess2.religion.faiths.has(fid0),
		"Reloaded Format-3 .rlmsav matches state_hash, per-slot hashes, NoticeFeed & >2^53 $i64 IDs bit-for-bit!")

	# Negative control: Tampered SHA-256 snapshot rejected with atomic rollback (ZERO live mutation!)
	var tampered := sess2.export_state_dict(true)
	tampered["current_tick_i64"] = RealmRng.to_hex64(99999999)
	var bad_imp := sess2.import_state_dict(tampered, true)
	_check(not bool(bad_imp["ok"]) and String(bad_imp["error"]) == "checksum_mismatch" and sess2.state_hash() == pre_state_hash,
		"Neg control: tampered snapshot rejected with checksum_mismatch & atomic rollback")

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")

	_digest["g6"] = {
		"state_hash": pre_state_hash,
		"slot0_hash": pre_s0,
		"slot1_hash": pre_s1,
	}
