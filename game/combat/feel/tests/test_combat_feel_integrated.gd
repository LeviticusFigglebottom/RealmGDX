extends SceneTree
## Integrated Determinism, 146-SFX Audio Coverage, Accessibility, Multi-Slot & 3D Orphan-Leak
## Verification Suite for `CombatFeelDirector` & `CombatFeelVfxArena` (`game/combat/feel/`).
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://combat/feel/tests/test_combat_feel_integrated.gd

const TEST_SEED := 7404740474047404

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS %02d] %s" % [_passed, label])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== COMBAT FEEL & 146-SFX CHOREOGRAPHY INTEGRATED TEST SUITE ===")
	var dir := CombatFeelDirector.new(TEST_SEED)

	# ------------------------------------------------------------------ 1. 146-SFX Catalog Validation
	_check(dir.catalog_count() == 146, "146-SFX catalog loaded from res://audio/sounds.json", "got %d" % dir.catalog_count())

	# 2. All 8 weapon families x 9 armour materials -> 100% sounds.json membership & distinct VFX
	var missing_cues: Array[String] = []
	var combo_count := 0
	var burst_kinds_seen: Dictionary = {}
	for wfam: String in CombatFeelDirector.WEAPON_FAMILIES:
		var sw := dir.resolve_weapon_swing_cue(wfam)
		if not dir.has_catalog_cue(sw):
			missing_cues.append("swing:%s->%s" % [wfam, sw])
		for amat: String in CombatFeelDirector.ARMOUR_MATERIALS:
			var hc := dir.resolve_armour_impact_cue(amat, "DIRECT_HIT")
			var bc := dir.resolve_armour_impact_cue(amat, "PARTIAL_BLOCK")
			var pc := dir.resolve_armour_impact_cue(amat, "PERFECT_PARRY")
			for c: String in [hc, bc, pc]:
				if not dir.has_catalog_cue(c):
					missing_cues.append("%s/%s->%s" % [wfam, amat, c])
			var vfx := dir.resolve_impact_vfx(wfam, amat, "DIRECT_HIT", "reduced", "off", combo_count)
			burst_kinds_seen[String(vfx["burst_kind"])] = true
			combo_count += 1
	_check(combo_count == 72, "All 8 weapon families x 9 armour materials evaluated (72 combos)", "got %d" % combo_count)
	_check(missing_cues.is_empty(), "100% of weapon swing, hit, block & parry cues exist in sounds.json", ", ".join(missing_cues))
	_check(burst_kinds_seen.size() == 9, "All 9 armour materials resolve to distinct material-aware VFX burst kinds", "got %d" % burst_kinds_seen.size())

	# 3. All 9 spell schools (cast + impact) verified against sounds.json
	var spell_missing: Array[String] = []
	var spell_cues_seen: Dictionary = {}
	for school: String in CombatFeelDirector.SPELL_SCHOOLS:
		for ph: String in ["cast", "impact"]:
			var sc := dir.resolve_spell_cue(school, ph)
			spell_cues_seen[sc] = true
			if not dir.has_catalog_cue(sc):
				spell_missing.append("%s:%s->%s" % [school, ph, sc])
	_check(spell_cues_seen.size() == 18 and spell_missing.is_empty(), "All 9 spell schools (18 cast/impact cues) verified in sounds.json", ", ".join(spell_missing))

	# 4. All 7 MatterSim reactions verified against sounds.json
	var matter_missing: Array[String] = []
	var matter_cues_seen: Dictionary = {}
	for rxn: String in CombatFeelDirector.MATTER_REACTIONS:
		var mc := dir.resolve_matter_reaction_cue(rxn)
		matter_cues_seen[mc] = true
		if not dir.has_catalog_cue(mc):
			matter_missing.append("%s->%s" % [rxn, mc])
	_check(matter_cues_seen.size() == 7 and matter_missing.is_empty(), "All 7 MatterSim reaction cues verified in sounds.json", ", ".join(matter_missing))

	# 5. All 8 actor body plans (16 hurt/death cues) + skeleton bone fallback verified against sounds.json
	var body_missing: Array[String] = []
	var body_cues_seen: Dictionary = {}
	for bp: String in CombatFeelDirector.ACTOR_BODY_PLANS:
		for ph: String in ["hurt", "death"]:
			var ac := dir.resolve_actor_vocal_cue(bp, ph)
			body_cues_seen[ac] = true
			if not dir.has_catalog_cue(ac):
				body_missing.append("%s:%s->%s" % [bp, ph, ac])
	var skel_h := dir.resolve_actor_vocal_cue("skeleton", "hurt")
	var skel_d := dir.resolve_actor_vocal_cue("skeleton", "death")
	_check(body_cues_seen.size() == 16 and body_missing.is_empty(), "All 8 actor body-plan hurt/death cues (16 cues) verified in sounds.json", ", ".join(body_missing))
	_check(dir.has_catalog_cue(skel_h) and dir.has_catalog_cue(skel_d), "Skeleton bone_snap/bone_rattle vocal cues verified in sounds.json")

	# ------------------------------------------------------------------ 2. Directional Telegraph FSM & Shape Glyphs
	_check(bool(dir.register_slot(0, {
		"display_name": "Sir Alaric",
		"weapon_family": "blade",
		"armour_material": "plate",
		"shield_material": "plate",
		"body_plan": "humanoid",
		"pos_x_mm": -800,
		"pos_z_mm": 0,
		"colour_blind_cues": "high_contrast_symbols",
	})["ok"]), "Registered player slot 0 (Sir Alaric)")
	_check(bool(dir.register_slot(10, {
		"display_name": "Sergeant Vane",
		"weapon_family": "heavy",
		"armour_material": "mail",
		"shield_material": "wood",
		"body_plan": "humanoid",
		"pos_x_mm": 800,
		"pos_z_mm": 0,
	})["ok"]), "Registered sparring opponent slot 10 (Sergeant Vane)")

	var expected_glyphs := {
		"HIGH": "triangle_up",
		"LEFT": "chevron_left",
		"RIGHT": "chevron_right",
		"THRUST": "diamond_thrust",
		"UNBLOCKABLE_HEAVY": "octagon_unblockable",
		"SPELL_CAST": "star_arcane",
	}
	var glyph_mismatch := []
	for arc: String in CombatFeelDirector.TELEGRAPH_ARCS:
		var d_tmp := CombatFeelDirector.new(TEST_SEED)
		d_tmp.register_slot(2, {"weapon_family": "blade", "colour_blind_cues": "deuteranopia"})
		var bt := d_tmp.begin_telegraph(2, arc, {"spell_school": "charge"})
		var desc := d_tmp.get_telegraph_hud_descriptor(2, 2)
		if String(bt.get("shape_glyph", "")) != String(expected_glyphs[arc]) or String(desc.get("shape_glyph", "")) != String(expected_glyphs[arc]):
			glyph_mismatch.append(arc)
	_check(glyph_mismatch.is_empty(), "All 6 telegraph arcs emit exact G-33 colour-blind-safe shape glyphs", ", ".join(glyph_mismatch))

	# Step windup -> active -> recovery -> idle transitions
	var t_start := dir.begin_telegraph(10, "HIGH")
	_check(bool(t_start["ok"]) and String(t_start["phase"]) == "windup", "Telegraph begins in windup phase")
	var wt := int(t_start["windup_ticks"])
	var at := int(t_start["active_ticks"])
	var rt := int(t_start["recovery_ticks"])
	dir.step_slot(10, wt - 1)
	_check(String((dir.get_slot_state(10)["telegraph"] as Dictionary)["phase"]) == "windup", "Telegraph remains in windup until final windup tick")
	dir.step_slot(10, 1)
	_check(String((dir.get_slot_state(10)["telegraph"] as Dictionary)["phase"]) == "active", "Telegraph transitions cleanly windup -> active")
	dir.step_slot(10, at)
	_check(String((dir.get_slot_state(10)["telegraph"] as Dictionary)["phase"]) == "recovery", "Telegraph transitions cleanly active -> recovery")
	dir.step_slot(10, rt)
	_check(String((dir.get_slot_state(10)["telegraph"] as Dictionary)["phase"]) == "idle", "Telegraph transitions cleanly recovery -> idle")

	# ------------------------------------------------------------------ 3. Perfect Parry -> Stagger -> Riposte -> Hitstop -> Knockback
	dir.step_ticks(80)  # full stamina recovery
	var atk_hi := dir.begin_telegraph(10, "HIGH")
	_check(bool(atk_hi["ok"]), "Attacker slot 10 begins HIGH overhead telegraph")
	# Advance to 2 ticks before active, then defender raises matching HIGH guard to open parry window!
	dir.step_ticks(int(atk_hi["windup_ticks"]) - 2)
	var grd := dir.raise_guard(0, "HIGH", true)
	_check(bool(grd["ok"]) and int(grd["parry_window_ticks"]) > 0, "Defender raises HIGH guard with active parry timing window")
	dir.step_ticks(2)
	# Drain a bit of defender stamina first so we verify stamina refund cleanly
	var s0_before_parry := dir.get_slot_state(0)
	var parry_res := dir.resolve_clash(10, 0)
	_check(bool(parry_res["ok"]) and String(parry_res["outcome"]) == "PERFECT_PARRY", "Matched guard inside parry window triggers PERFECT_PARRY")
	_check(int(parry_res["hp_damage_milli"]) == 0 and int(parry_res["stamina_refund_milli"]) > 0, "Perfect parry negates HP damage and refunds stamina")
	_check(int(parry_res["attacker_stagger_ticks"]) > 0 and int(parry_res["riposte_window_ticks"]) > 0, "Perfect parry staggers attacker and opens defender riposte window")
	_check(int(parry_res["hitstop_ticks"]) >= 8 and int(parry_res["knockback_mm_tick"]) > 0, "Perfect parry applies heavy hitstop ticks and $i64 knockback impulse")
	_check(String((parry_res["vfx"] as Dictionary)["burst_kind"]) == "parry_golden_sparks", "Perfect parry emits golden steel-on-plate spark burst VFX")
	_check(String(((parry_res["audio_events"] as Array)[0] as Dictionary)["audio"]["cue_id"]) == "combat_parry", "Perfect parry emits verified combat_parry audio cue")

	# Step past hitstop & verify knockback moves attacker backward deterministically!
	var pos_before_kb := int(dir.get_slot_state(10)["pos_x_mm"])
	dir.step_ticks(int(parry_res["hitstop_ticks"]) + 4)
	var pos_after_kb := int(dir.get_slot_state(10)["pos_x_mm"])
	_check(pos_after_kb > pos_before_kb, "Attacker knockback impulse displaces $i64 mm position after hitstop", "%d -> %d" % [pos_before_kb, pos_after_kb])

	# Defender executes riposte strike while attacker is exposed!
	var rip_tel := dir.begin_telegraph(0, "THRUST")
	_check(bool(rip_tel["ok"]), "Defender begins THRUST riposte telegraph")
	var rip_res := dir.resolve_clash(0, 10, {"auto_advance_to_active": true})
	_check(bool(rip_res["ok"]) and String(rip_res["outcome"]) == "RIPOSTE_STRIKE" and bool(rip_res["riposte_used"]), "Counter-strike against parried foe resolves as RIPOSTE_STRIKE")
	_check(int(rip_res["hp_damage_milli"]) > 15000, "Riposte strike deals amplified bonus damage through mail", "dmg=%d" % int(rip_res["hp_damage_milli"]))

	# ------------------------------------------------------------------ 4. Partial Block -> Poise Chip -> Guard Break Progression
	dir.step_ticks(120)
	dir.raise_guard(0, "LEFT", false)  # guard WITHOUT parry window
	dir.begin_telegraph(10, "LEFT")
	var blk1 := dir.resolve_clash(10, 0, {"auto_advance_to_active": true})
	_check(bool(blk1["ok"]) and String(blk1["outcome"]) == "PARTIAL_BLOCK", "Matched guard outside parry window triggers PARTIAL_BLOCK")
	_check(int(blk1["poise_damage_milli"]) > 0 and int(dir.get_slot_state(0)["poise_milli"]) < int(dir.get_slot_state(0)["max_poise_milli"]), "Partial block chips defender poise")

	# Unblockable heavy against raised guard -> instant GUARD_BREAK!
	dir.step_ticks(80)
	dir.raise_guard(0, "HIGH", true)
	var ub_tel := dir.begin_telegraph(10, "UNBLOCKABLE_HEAVY")
	_check(bool(ub_tel["ok"]) and String(ub_tel["shape_glyph"]) == "octagon_unblockable", "Attacker begins UNBLOCKABLE_HEAVY telegraph (octagon_unblockable)")
	var gbrk := dir.resolve_clash(10, 0, {"auto_advance_to_active": true})
	_check(bool(gbrk["ok"]) and String(gbrk["outcome"]) == "GUARD_BREAK" and bool(gbrk["poise_broken"]), "UNBLOCKABLE_HEAVY shatters raised guard into GUARD_BREAK", str(gbrk))
	_check(bool(dir.get_slot_state(0)["exposed_riposte"]) and int(dir.get_slot_state(0)["guard_break_ticks"]) > 0, "Guard break exposes defender for riposte window")

	# ------------------------------------------------------------------ 5. Accessibility ClientPrefsStore Gating & Multi-Slot Isolation
	var prefs := ClientPrefsStore.new(true)
	prefs.set_pref(1, "accessibility.motion_reduction", true)
	prefs.set_pref(1, "gameplay.gore", "off")
	prefs.set_pref(1, "accessibility.colour_blind_cues", "deuteranopia")

	# Register independent duel on Slot 1 vs Slot 11 (zero cross-talk with Slot 0!)
	var s0_snap_before_s1 := dir.get_slot_state(0)
	dir.register_slot(1, {
		"display_name": "Lady Rowan",
		"weapon_family": "polearm",
		"armour_material": "flesh",
		"body_plan": "humanoid",
		"pos_x_mm": -900,
		"pos_z_mm": 5000,
	})
	dir.sync_client_prefs(1, prefs)
	dir.register_slot(11, {
		"display_name": "Barrow Stalker",
		"weapon_family": "blade",
		"armour_material": "bone_chitin",
		"body_plan": "reptile",
		"pos_x_mm": 900,
		"pos_z_mm": 5000,
		"motion_reduction": true,
		"gore_level": "off",
	})
	dir.begin_telegraph(11, "RIGHT")
	var gore_off_hit := dir.resolve_clash(11, 1, {"auto_advance_to_active": true})
	var vfx_off: Dictionary = gore_off_hit["vfx"]
	_check(int(gore_off_hit["camera_trauma_milli"]) == 0 and int(dir.get_slot_state(1)["camera_trauma_milli"]) == 0, "motion_reduction=true strictly zeroes camera trauma impulse")
	_check(int(gore_off_hit["hitstop_ticks"]) <= CombatFeelDirector.MOTION_REDUCTION_MAX_HITSTOP, "motion_reduction=true strictly caps hitstop ticks (<= 2)", "got %d" % int(gore_off_hit["hitstop_ticks"]))
	_check(int(vfx_off["blood_particle_count"]) == 0 and not bool(vfx_off["has_crimson_blood"]) and String(vfx_off["burst_kind"]) == "impact_ring_dust", "gore_level='off' emits zero crimson blood particles (impact rings/dust instead)")

	# Compare gore_level='full' on flesh -> crimson blood particles active
	var vfx_full := dir.resolve_impact_vfx("blade", "flesh", "DIRECT_HIT", "full", "off", 99)
	_check(bool(vfx_full["has_crimson_blood"]) and int(vfx_full["blood_particle_count"]) >= 10, "gore_level='full' on flesh emits crimson blood burst")

	# Verify Slot 0 was 100% untouched by Slot 1's duel (strict multi-slot isolation!)
	_check(RealmRng.hash_variant(dir.get_slot_state(0)) == RealmRng.hash_variant(s0_snap_before_s1), "Multi-slot isolation: Slot 1 duel caused zero state mutation on Slot 0")

	# Emit Spell Choreography & MatterSim Reactions & verify every logged audio cue is in sounds.json
	var sp_cast_evt := dir.emit_spell_choreography(1, "frost", "cast", Vector3i(0, 1000, 5000))
	var mat_evt := dir.emit_matter_reaction(1, "quench_steam", Vector3i(0, 1000, 5000))
	_check(String((sp_cast_evt["audio"] as Dictionary)["cue_id"]) == "spell_cold_cast", "Spell choreography alias 'frost' resolves to spell_cold_cast")
	_check(String((mat_evt["audio"] as Dictionary)["cue_id"]) == "matter_quench_steam", "MatterSim reaction resolves to matter_quench_steam")

	var all_verified := true
	for al: Dictionary in dir.get_audio_log():
		if not bool(al.get("verified_in_catalog", false)) or not dir.has_catalog_cue(String(al.get("cue_id", ""))):
			all_verified = false
			break
	_check(all_verified and dir.get_audio_log().size() >= 8, "Every emitted audio log record is verified in 146-SFX sounds.json")

	# ------------------------------------------------------------------ 6. Live CaptionStrip (G-33) Slot Isolation Test
	var cap_strip0 := CaptionStrip.new()
	cap_strip0.player_slot = 0
	var cap_strip1 := CaptionStrip.new()
	cap_strip1.player_slot = 1
	root.add_child(cap_strip0)
	root.add_child(cap_strip1)
	dir.attach_caption_strip(0, cap_strip0)
	dir.attach_caption_strip(1, cap_strip1)
	dir.emit_matter_reaction(0, "electric_arc")
	_check(cap_strip0.visible_caption_count() == 1 and cap_strip1.visible_caption_count() == 0, "CaptionStrip per-slot isolation: slot 0 caption never leaks to slot 1")
	dir.detach_audio()
	cap_strip0.queue_free()
	cap_strip1.queue_free()
	await process_frame

	# ------------------------------------------------------------------ 7. Lossless $i64 Export / Import Round-Trip & Digest
	var digest_before := dir.state_digest()
	var exported := dir.export_state_dict()
	_check(exported.has("sim_seed") and exported["sim_seed"] is Dictionary and (exported["sim_seed"] as Dictionary).has("$i64"), "export_state_dict encodes 64-bit integers with lossless $i64 codec")
	var restored := CombatFeelDirector.new(12345)
	restored.import_state_dict(exported)
	var digest_after := restored.state_digest()
	_check(digest_before.length() == 64 and digest_before == digest_after, "export_state_dict / import_state_dict round-trip yields bit-identical SHA-256 digest", "%s vs %s" % [digest_before, digest_after])

	# ------------------------------------------------------------------ 8. 3D CombatFeelVfxArena Build, Step & 0-Orphan Cleanup
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var arena := CombatFeelVfxArena.new()
	root.add_child(arena)
	var build_res := arena.build_arena(TEST_SEED & 0x7FFFFFFF, {"use_voxel_shaders": false, "colour_blind_cues": true})
	_check(bool(build_res["ok"]) and int(build_res["courtyard_chunks"]) >= 1 and int(build_res["spark_count"]) == 40, "CombatFeelVfxArena builds 3D voxel courtyard, knights & 40 parry sparks")

	# Verify all 6 procedural 3D shape badge meshes build valid non-empty surfaces
	var badges_ok := true
	for glyph: String in ["triangle_up", "chevron_left", "chevron_right", "diamond_thrust", "octagon_unblockable", "star_arcane"]:
		var bm := CombatFeelVfxArena.build_shape_badge_mesh(glyph)
		if bm == null or bm.get_surface_count() == 0:
			badges_ok = false
			break
	_check(badges_ok, "All 6 procedural 3D colour-blind shape badge meshes build non-empty geometry")

	arena.apply_combat_state(parry_res, dir.get_telegraph_hud_descriptor(10, 0), "HIGH")
	for _step in 12:
		arena.step_vfx(1.0 / 60.0)
	_check(arena.elapsed_s > 0.15, "CombatFeelVfxArena steps VFX timelines cleanly")

	arena.clear_arena()
	_check(arena.get_child_count() == 0, "CombatFeelVfxArena.clear_arena() releases all child nodes cleanly")
	arena.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before, "Zero leaked orphan nodes after CombatFeelVfxArena queue_free()", "before=%d after=%d" % [orphans_before, orphans_after])

	print("COMBAT_FEEL_DIGEST=%s" % digest_before)
	print("=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
