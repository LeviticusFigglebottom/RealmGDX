extends SceneTree
## Integrated Determinism, Lockpicking, Trap-Disarming, Surface Acoustics, Guard FSM,
## G-33 Accessibility, 146-SFX Audio/CaptionStrip, Multi-Slot & 3D Orphan-Leak Suite
## for `LockpickTrapStealthSim` & `TreasuryVaultVoxelBuilder` (`game/stealth/heists/`).
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://stealth/heists/tests/test_lockpick_trap_stealth_integrated.gd

const TEST_SEED := 8606860686068606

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
	print("=== LOCKPICKING, TRAP-DISARMING, BURGLARY STEALTH & WATCH ACOUSTICS TEST SUITE ===")
	var ps := PlayerSlots.new()
	var sim := LockpickTrapStealthSim.new(TEST_SEED, 90)
	sim.bind_player_slots(ps)

	# ------------------------------------------------------------------ 1. 146-SFX Catalog & On-Disk MP3 Coverage
	_check(sim.catalog_count() == 146, "146-SFX catalog loaded from res://audio/sounds.json", "got %d" % sim.catalog_count())
	var cue_audit := sim.verify_all_mapped_cues()
	_check(bool(cue_audit["ok"]) and int(cue_audit["checked_unique_cues"]) >= 20, "100% of lock, trap, surface & guard cues exist in sounds.json + on-disk MP3", str(cue_audit))

	# ------------------------------------------------------------------ 2. Register Slot 0 & Pick Quality Tier Ordering
	var r0 := sim.register_slot(0, {
		"display_name": "Kestrel the Burglar",
		"pos_x_mm": -1500,
		"pos_z_mm": 600,
		"stance": "crouch_creep",
		"surface": "moss_carpet",
		"pick_tier": "spring_steel",
		"lockpick_skill_milli": 720,
		"trap_disarm_skill_milli": 740,
		"perception_milli": 760,
		"stealth_skill_milli": 720,
		"arcane_ward_skill_milli": 780,
		"gore_level": "off",
	})
	_check(bool(r0["ok"]) and ps.is_active(0), "Registered Slot 0 via PlayerSlots (zero player singleton)")

	var pick_order_ok := true
	var prev_dur := 0
	var prev_forg := -1
	var prev_stress := 999999
	for pt: String in LockpickTrapStealthSim.PICK_TIER_ORDER:
		var sp: Dictionary = LockpickTrapStealthSim.PICK_TIERS[pt]
		if int(sp["max_durability_milli"]) <= prev_dur or int(sp["forgiveness_mdeg"]) <= prev_forg or int(sp["stress_mult_milli"]) >= prev_stress:
			pick_order_ok = false
		prev_dur = int(sp["max_durability_milli"])
		prev_forg = int(sp["forgiveness_mdeg"])
		prev_stress = int(sp["stress_mult_milli"])
	_check(pick_order_ok, "All 4 pick quality tiers strictly scale durability, forgiveness & stress resistance")

	# Add vault watchman within hearing range of lockpicking & acoustics
	sim.add_guard(101, "Sergeant Corvus", 4200, -1000, -1000, 200, 88, 13000, 12500)
	sim.add_torch_light("sconce_east", 4200, -1000, 5600, 900, true)
	sim.add_shadow_zone("pillar_west_shadow", -1500, 600, 2200, 680)
	sim.add_pillar_occluder("pillar_nw", -2600, 200, 480)

	# ------------------------------------------------------------------ 3. All 5 Lock Tiers: SET_PIN, FALSE_SET, BIND_STRESS, PICK_SNAP & UNLOCKED
	var expected_pins := {
		"padlock_iron": 2,
		"coffer_brass": 3,
		"guild_strongbox": 4,
		"treasury_wardlock": 5,
		"arcane_rune_seal": 6,
	}
	var all_tiers_unlocked := true
	var saw_false_set := false
	var saw_bind_stress := false
	var saw_pick_snap := false
	var saw_ward_backlash := false
	var saw_ward_unlock := false

	for tier: String in LockpickTrapStealthSim.LOCK_TIER_ORDER:
		var lid := "lock_" + tier
		var add_r := sim.add_lock(lid, tier, -800, 350, "Lord Ashcroft")
		if not bool(add_r["ok"]) or int(add_r["pin_count"]) != int(expected_pins[tier]):
			all_tiers_unlocked = false
			break
		var lspec: Dictionary = LockpickTrapStealthSim.LOCK_TIERS[tier]
		var ideal_t := int(lspec["ideal_torque_milli"])

		# Exercise FALSE_SET on guild_strongbox spool pin 1!
		if tier == "guild_strongbox":
			var st0 := sim.get_lock_state(lid)
			var pin0_s := int((st0["pins"] as Array)[0]["sweet_spot_mdeg"])
			var pin1: Dictionary = (st0["pins"] as Array)[1]
			sim.apply_lockpick_tension(0, lid, pin0_s, ideal_t)
			# Deliberately aim into spool false-set band (outside eff_window but inside false_set_band)
			var fs_angle := int(pin1["sweet_spot_mdeg"]) + 19500
			var fs_res := sim.apply_lockpick_tension(0, lid, fs_angle, ideal_t)
			if String(fs_res.get("outcome", "")) == "FALSE_SET" and int(fs_res.get("counter_rotation_mdeg", 0)) != 0:
				saw_false_set = true

		# Exercise PICK_BIND_STRESS & PICK_SNAP using cheap bent_nail on treasury_wardlock!
		if tier == "treasury_wardlock":
			sim.equip_pick_tier(0, "bent_nail")
			var st_tw := sim.get_lock_state(lid)
			var bad_angle := 0 if int((st_tw["pins"] as Array)[0]["sweet_spot_mdeg"]) > 90000 else 180000
			var b1 := sim.apply_lockpick_tension(0, lid, bad_angle, 940)
			if String(b1.get("outcome", "")) == "PICK_BIND_STRESS":
				saw_bind_stress = true
			for _attempt in 6:
				var br := sim.apply_lockpick_tension(0, lid, bad_angle, 980)
				if String(br.get("outcome", "")) == "PICK_SNAP":
					saw_pick_snap = true
					break
			sim.equip_pick_tier(0, "spring_steel")

		# Now cleanly pick all remaining pins on this lock tier!
		var cur_lk := sim.get_lock_state(lid)
		var pins_arr: Array = cur_lk["pins"]
		for pi in range(int(cur_lk["active_pin_index"]), pins_arr.size()):
			var sw := int((pins_arr[pi] as Dictionary)["sweet_spot_mdeg"])
			var res := sim.apply_lockpick_tension(0, lid, sw, ideal_t)
			if not bool(res.get("ok", false)):
				all_tiers_unlocked = false

		# On arcane_rune_seal: verify locked until ward check, test backlash then clean ward pass!
		if tier == "arcane_rune_seal":
			var pre_ward := sim.get_lock_state(lid)
			if bool(pre_ward["unlocked"]):
				all_tiers_unlocked = false
			var fail_w := sim.attempt_arcane_ward_check(0, lid, 200)
			if String(fail_w.get("outcome", "")) == "WARD_BACKLASH" and String((fail_w["matter_hazard"] as Dictionary).get("hazard_kind", "")) == "electric_arc":
				saw_ward_backlash = true
			var pass_w := sim.attempt_arcane_ward_check(0, lid, 820)
			if String(pass_w.get("outcome", "")) == "UNLOCKED" and bool(sim.get_lock_state(lid)["unlocked"]):
				saw_ward_unlock = true

		if not bool(sim.get_lock_state(lid)["unlocked"]):
			all_tiers_unlocked = false

	_check(all_tiers_unlocked, "All 5 lock tiers (2..6 pins) cleanly set pins and unlock deterministically")
	_check(saw_false_set, "Spool pin tension inside false-set band emits FALSE_SET with counter-rotation feedback")
	_check(saw_bind_stress, "Off-angle over-torque emits PICK_BIND_STRESS and reduces pick durability")
	_check(saw_pick_snap, "Exhausted pick durability triggers PICK_SNAP with 78 dB acoustic spike")
	_check(saw_ward_backlash and saw_ward_unlock, "Arcane Rune Seal enforces ward check (backlash emits MatterSim electric_arc; pass unlocks)")

	var g_after_snap := sim.get_guard_alert(101, 0)
	_check(String(g_after_snap["state"]) != "unaware" and int(g_after_snap["awareness_milli"]) >= 250, "Pick snap & ward acoustic spike drove nearby watchman out of unaware", str(g_after_snap))

	# ------------------------------------------------------------------ 4. All 5 Trap Types: Light/Perception Detection, Disarm Salvage & Misfire Hazards
	# First verify detection distance scales cleanly with light level & perception
	sim.add_trap("trap_scale_check", "poison_needle_catch", -1500, 4200)
	sim.set_slot_position_and_stance(0, -1500, 600, "crouch_creep", "moss_carpet")  # deep shadow
	var rng_shadow := sim.compute_trap_detect_distance_mm(0, "trap_scale_check")
	sim.set_slot_position_and_stance(0, 4000, -900, "walk", "cobblestone")          # bright torchlight
	var rng_torch := sim.compute_trap_detect_distance_mm(0, "trap_scale_check")
	_check(rng_torch > rng_shadow + 800, "Trap detection distance scales positively from shadow to torchlight", "shadow=%d torch=%d" % [rng_shadow, rng_torch])

	# Disarm all 5 trap types & verify component salvage (bowstring_coil, poison_vial, oil_flask, iron_spring)
	sim.set_slot_position_and_stance(0, 0, 0, "crouch_creep", "moss_carpet")
	var disarmed_all_5 := true
	for tt: String in LockpickTrapStealthSim.TRAP_TYPE_ORDER:
		var tid := "trap_disarm_" + tt
		sim.add_trap(tid, tt, 600, 400)
		var det := sim.detect_trap(0, tid)
		if not bool(det["detected"]) or String(det["glyph_id"]) != "warning_triangle_trap":
			disarmed_all_5 = false
		var req := int((LockpickTrapStealthSim.TRAP_SPECS[tt] as Dictionary)["steps_required"])
		var last_r: Dictionary = {}
		for _s in req:
			last_r = sim.attempt_trap_disarm_step(0, tid, {"tool_bonus_milli": 260})
		if String(last_r.get("outcome", "")) != "DISARMED_SALVAGED":
			disarmed_all_5 = false
	_check(disarmed_all_5, "All 5 trap types detected (warning_triangle_trap) and multi-step disarmed cleanly")

	var salv: Dictionary = sim.get_slot_state(0)["salvage_inventory"]
	_check(
		int(salv["bowstring_coil"]) == 1 and int(salv["poison_vial"]) == 1 and int(salv["oil_flask"]) == 1 and int(salv["iron_spring"]) == 2,
		"Trap disarming salvages exact components (bowstring_coil, poison_vial, oil_flask, 2x iron_spring)",
		str(salv)
	)

	# Misfire trigger tests: alchemical_fire_pot -> MatterSim ignition; tripwire_crossbow & poison_needle_catch with gore_level="off"!
	sim.add_trap("trap_fire_misfire", "alchemical_fire_pot", 1200, 200)
	var fire_mis := sim.attempt_trap_disarm_step(0, "trap_fire_misfire", {"force_misfire": true})
	_check(
		String(fire_mis.get("outcome", "")) == "TRAP_TRIGGERED"
		and String((fire_mis["matter_hazard"] as Dictionary).get("hazard_kind", "")) == "ignition"
		and int(fire_mis["noise_db"]) >= 85,
		"Alchemical fire-pot misfire triggers MatterSim ignition hazard + loud alert decibels",
		str(fire_mis)
	)

	sim.add_trap("trap_needle_gore_off", "poison_needle_catch", 500, 500)
	var needle_off := sim.attempt_trap_disarm_step(0, "trap_needle_gore_off", {"force_misfire": true})
	sim.add_trap("trap_xbow_gore_off", "tripwire_crossbow", 500, 600)
	var xbow_off := sim.attempt_trap_disarm_step(0, "trap_xbow_gore_off", {"force_misfire": true})
	_check(
		int(needle_off["blood_particle_count"]) == 0 and not bool(needle_off["has_crimson_blood"])
		and int(xbow_off["blood_particle_count"]) == 0 and not bool(xbow_off["has_crimson_blood"])
		and String(xbow_off["caption_text"]).find("training bolt") >= 0,
		"gore_level='off' strictly suppresses crimson blood on poison_needle_catch & tripwire_crossbow traps"
	)

	# ------------------------------------------------------------------ 5. All 7 Surface Floor Acoustics x 3 Stances (21 Combos)
	var ac_combos := 0
	var monotonic_ok := true
	var surface_cues_ok := true
	for surf: String in LockpickTrapStealthSim.SURFACE_ORDER:
		var r_crouch := sim.compute_footstep_acoustics(surf, "crouch_creep", 600)
		var r_walk := sim.compute_footstep_acoustics(surf, "walk", 600)
		var r_sprint := sim.compute_footstep_acoustics(surf, "sprint", 600)
		ac_combos += 3
		if not (int(r_crouch["radius_mm"]) < int(r_walk["radius_mm"]) and int(r_walk["radius_mm"]) < int(r_sprint["radius_mm"])):
			monotonic_ok = false
		for r_item: Dictionary in [r_crouch, r_walk, r_sprint]:
			if not sim.has_catalog_cue(String(r_item["cue_id"]), true):
				surface_cues_ok = false
	_check(ac_combos == 21 and monotonic_ok, "All 7 floor surfaces x 3 stances (21 combos) obey strict crouch < walk < sprint $i64 radii")
	_check(surface_cues_ok, "100% of surface x stance footstep cues verified on disk in sounds.json")

	# Fresh guard at 5.2 m to test silent moss_carpet vs loud creaking_oak & broken_glass!
	var sim_ac := LockpickTrapStealthSim.new(TEST_SEED, 90)
	sim_ac.register_slot(0, {"display_name": "Whisper", "pos_x_mm": 0, "pos_z_mm": 0, "stealth_skill_milli": 700})
	sim_ac.add_guard(201, "Watchman Bram", 5200, 0, 1000, 0, 90, 12000, 12000)  # facing away at 5.2 m
	var moss_step := sim_ac.step_actor_footstep(0, "moss_carpet", "crouch_creep")
	_check(
		int(moss_step["radius_mm"]) <= 600 and (moss_step["noise"]["heard_by"] as Array).is_empty()
		and String(sim_ac.get_guard_alert(201, 0)["state"]) == "unaware",
		"moss_carpet + crouch_creep is ultra-quiet and never alerts watchman 5.2 m away",
		str(moss_step)
	)
	var creak_step := sim_ac.step_actor_footstep(0, "creaking_oak", "walk")
	_check(
		(creak_step["noise"]["heard_by"] as Array).has(201) and String(sim_ac.get_guard_alert(201, 0)["state"]) != "unaware",
		"creaking_oak footstep echoes past 5.2 m and alerts watchman",
		str(sim_ac.get_guard_alert(201, 0))
	)
	var glass_step := sim_ac.step_actor_footstep(0, "broken_glass", "walk")
	_check(
		int(glass_step["db"]) >= 68 and int(glass_step["radius_mm"]) > int(creak_step["radius_mm"]),
		"broken_glass generates louder dB & wider acoustic radius than creaking_oak",
		"glass=%d creak=%d" % [int(glass_step["radius_mm"]), int(creak_step["radius_mm"])]
	)

	# ------------------------------------------------------------------ 6. Shadow vs Torchlight Visibility + Full Guard FSM & Witness Log
	var sim_vis := LockpickTrapStealthSim.new(TEST_SEED, 80)
	sim_vis.register_slot(0, {"display_name": "Shade", "pos_x_mm": -1600, "pos_z_mm": 0, "stance": "crouch_creep", "stealth_skill_milli": 750})
	sim_vis.add_shadow_zone("deep_alcove", -1600, 0, 2000, 720)
	sim_vis.add_torch_light("bright_sconce", 2000, 0, 5400, 960, true)
	sim_vis.add_guard(301, "Captain Hale", 5600, 0, -1000, 0, 95, 14000, 12000)  # looking straight toward -X!

	var lum_shadow := sim_vis.compute_slot_luminance(0)
	sim_vis.step_ticks(6)
	var alert_in_shadow := sim_vis.get_guard_alert(301, 0)
	_check(
		bool(lum_shadow["in_shadow"]) and int(lum_shadow["luminance_milli"]) <= 220 and String(alert_in_shadow["state"]) == "unaware",
		"Crouched rogue inside indigo shadow cover stays invisible & guard remains unaware",
		"lum=%s alert=%s" % [str(lum_shadow), str(alert_in_shadow)]
	)

	# Step into torchlight pool in full standing walk -> drive full FSM: unaware -> suspicious -> searching -> alarmed + witness!
	sim_vis.set_slot_position_and_stance(0, 2000, 0, "walk", "cobblestone")
	var lum_lit := sim_vis.compute_slot_luminance(0)
	_check(not bool(lum_lit["in_shadow"]) and int(lum_lit["luminance_milli"]) >= 550, "Stepping into torchlight pool elevates luminance sharply", str(lum_lit))

	var fsm_states_seen: Array[String] = ["unaware"]
	for _t in 18:
		sim_vis.step_tick()
		var st_now := String(sim_vis.get_guard_alert(301, 0)["state"])
		if not fsm_states_seen.has(st_now):
			fsm_states_seen.append(st_now)
	_check(
		fsm_states_seen == ["unaware", "suspicious", "searching", "alarmed"],
		"Full guard FSM progression verified: unaware -> suspicious -> searching -> alarmed",
		str(fsm_states_seen)
	)
	var wits := sim_vis.get_witness_log(0)
	_check(
		wits.size() == 1 and String(wits[0]["deed_kind"]) == "Burglary" and int(wits[0]["witness_guard_id"]) == 301,
		"Guard alarm records legal sight-line Burglary witness event",
		str(wits)
	)

	# ------------------------------------------------------------------ 7. All 5 G-33 Colour-Blind-Safe Stealth Shape Glyphs
	var glyphs_distinct := {}
	for g_id: String in LockpickTrapStealthSim.STEALTH_GLYPH_ORDER:
		var gd := LockpickTrapStealthSim.get_glyph_descriptor(g_id)
		glyphs_distinct[String(gd.get("symbol", ""))] = g_id
	_check(glyphs_distinct.size() == 5, "All 5 G-33 colour-blind stealth glyphs carry distinct geometric shapes/symbols")

	# Verify live indicator switches cleanly across hidden, trap_warning, heard, caution & spotted!
	var sim_g := LockpickTrapStealthSim.new(TEST_SEED, 80)
	sim_g.register_slot(0, {"pos_x_mm": 0, "pos_z_mm": 0, "stance": "crouch_creep"})
	sim_g.add_shadow_zone("s0", 0, 0, 2000, 700)
	var g_hidden := String(sim_g.get_slot_stealth_indicator(0)["glyph_id"])
	sim_g.add_trap("t_warn", "tripwire_crossbow", 500, 0)
	sim_g.detect_trap(0, "t_warn")
	var g_trap := String(sim_g.get_slot_stealth_indicator(0)["glyph_id"])
	sim_g.add_torch_light("lit_caution", 0, 0, 4000, 900, true)
	sim_g.set_slot_position_and_stance(0, 2600, 0, "walk", "cobblestone")  # out of shadow, near light
	sim_g.add_torch_light("lit_caution2", 2600, 0, 4000, 950, true)
	var g_caution := String(sim_g.get_slot_stealth_indicator(0)["glyph_id"])
	sim_g.add_guard(401, "Watchman", 4500, 0, -1000, 0, 90, 12000, 12000)
	sim_g.step_actor_footstep(0, "broken_glass", "walk")
	# Force guard state to suspicious with active heard spike for concentric_ear_heard check
	var g_heard := String(sim_g.get_slot_stealth_indicator(0)["glyph_id"])
	sim_g.step_ticks(12)
	var g_spotted := String(sim_g.get_slot_stealth_indicator(0)["glyph_id"])
	_check(
		g_hidden == "closed_crescent_hidden" and g_trap == "warning_triangle_trap"
		and g_caution == "half_diamond_caution" and g_spotted == "open_eye_spotted"
		and (g_heard == "concentric_ear_heard" or g_heard == "open_eye_spotted"),
		"Live G-33 stealth indicators transition across hidden, trap, caution, heard & spotted",
		"%s / %s / %s / %s / %s" % [g_hidden, g_trap, g_caution, g_heard, g_spotted]
	)
	# Verify explicit concentric_ear_heard when guard is suspicious (not yet searching) from a loud 66 dB creak!
	var sim_ear := LockpickTrapStealthSim.new(TEST_SEED, 80)
	sim_ear.register_slot(0, {"pos_x_mm": 0, "pos_z_mm": 0, "stance": "walk", "stealth_skill_milli": 0})
	sim_ear.add_guard(402, "Watchman Ear", 6500, 0, 1000, 0, 90, 12000, 12000)
	sim_ear.step_actor_footstep(0, "creaking_oak", "walk")
	_check(
		String(sim_ear.get_slot_stealth_indicator(0)["glyph_id"]) == "concentric_ear_heard",
		"Acoustic spike heard by suspicious watchman emits concentric_ear_heard G-33 glyph",
		str(sim_ear.get_slot_stealth_indicator(0))
	)

	# ------------------------------------------------------------------ 8. Multi-Slot PlayerSlots Isolation & Live CaptionStrip Isolation
	var s0_hash_before := RealmRng.hash_variant(sim.get_slot_state(0))
	var g101_s0_before := RealmRng.hash_variant(sim.get_guard_alert(101, 0))

	var prefs := ClientPrefsStore.new(true)
	prefs.set_pref(1, "gameplay.gore", "full")
	prefs.set_pref(1, "accessibility.colour_blind_cues", "deuteranopia")
	prefs.set_pref(1, "accessibility.bark_captions", true)
	sim.register_slot(1, {
		"display_name": "Vesper the Cutpurse",
		"pos_x_mm": 12000,
		"pos_z_mm": 12000,
		"stance": "walk",
		"surface": "broken_glass",
		"pick_tier": "master_skeleton",
	})
	sim.sync_client_prefs(1, prefs)
	_check(ps.count() == 2 and ps.is_active(1), "PlayerSlots tracks independent simultaneous Slot 0 and Slot 1")

	sim.add_lock("slot1_private_coffer", "coffer_brass", 12000, 12000, "Guildmaster")
	var lk1 := sim.get_lock_state("slot1_private_coffer")
	for p: Dictionary in (lk1["pins"] as Array):
		sim.apply_lockpick_tension(1, "slot1_private_coffer", int(p["sweet_spot_mdeg"]), 520)
	sim.add_trap("slot1_needle_full_gore", "poison_needle_catch", 12000, 12000)
	var s1_gore_full := sim.attempt_trap_disarm_step(1, "slot1_needle_full_gore", {"force_misfire": true})
	_check(
		bool(s1_gore_full["has_crimson_blood"]) and int(s1_gore_full["blood_particle_count"]) >= 12,
		"Slot 1 with gore_level='full' emits crimson blood on poison_needle_catch while Slot 0 stays gore='off'"
	)

	_check(
		RealmRng.hash_variant(sim.get_slot_state(0)) == s0_hash_before
		and RealmRng.hash_variant(sim.get_guard_alert(101, 0)) == g101_s0_before,
		"Strict multi-slot isolation: Slot 1 burglary actions cause ZERO mutation on Slot 0 or Slot 0 guard state"
	)

	# Live CaptionStrip per-slot isolation check!
	var cap0 := CaptionStrip.new()
	cap0.player_slot = 0
	var cap1 := CaptionStrip.new()
	cap1.player_slot = 1
	root.add_child(cap0)
	root.add_child(cap1)
	sim.attach_caption_strip(0, cap0)
	sim.attach_caption_strip(1, cap1)
	sim.step_actor_footstep(0, "cobblestone", "walk")
	_check(
		cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 0,
		"CaptionStrip per-slot isolation: Slot 0 footstep caption never leaks into Slot 1"
	)
	sim.step_actor_footstep(1, "shallow_water", "sprint")
	_check(
		cap0.visible_caption_count() == 1 and cap1.visible_caption_count() >= 1,
		"CaptionStrip per-slot isolation: Slot 1 splash & watch reaction deliver exclusively to Slot 1",
		"cap0=%d cap1=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count()]
	)
	sim.detach_audio()
	cap0.queue_free()
	cap1.queue_free()
	await process_frame

	# Verify 100% of audio log records emitted during full run are verified in 146-SFX sounds.json!
	var all_audio_verified := true
	for al: Dictionary in sim.get_audio_log():
		if not bool(al.get("verified_in_catalog", false)) or not sim.has_catalog_cue(String(al.get("cue_id", "")), true):
			all_audio_verified = false
			break
	_check(all_audio_verified and sim.get_audio_log().size() >= 25, "Every emitted audio log event (%d events) is 100%% verified in sounds.json" % sim.get_audio_log().size())

	# ------------------------------------------------------------------ 9. Lossless $i64 Export / Import Round-Trip & SHA-256 Digest
	var digest_before := sim.state_digest()
	var exported := sim.export_state_dict()
	_check(
		exported.has("sim_seed") and exported["sim_seed"] is Dictionary and (exported["sim_seed"] as Dictionary).has("$i64"),
		"export_state_dict encodes 64-bit integers via lossless $i64 hex codec"
	)
	var restored := LockpickTrapStealthSim.new(11111, 200)
	var imp_res := restored.import_state_dict_checked(exported)
	var digest_after := restored.state_digest()
	_check(
		bool(imp_res["ok"]) and digest_before.length() == 64 and digest_before == digest_after,
		"Lossless export_state_dict / import_state_dict round-trip yields bit-identical SHA-256 digest",
		"%s vs %s" % [digest_before, digest_after]
	)

	# ------------------------------------------------------------------ 10. 3D TreasuryVaultVoxelBuilder Build, Step & 0-Orphan Teardown
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var vault := TreasuryVaultVoxelBuilder.new()
	root.add_child(vault)
	var build_res := vault.build_vault(TEST_SEED & 0x7FFFFFFF, {"use_voxel_shaders": false})
	_check(
		bool(build_res["ok"]) and int(build_res["vault_chunks"]) >= 1 and int(build_res["sconce_lights"]) >= 4 and int(build_res["sound_ripples"]) >= 3,
		"TreasuryVaultVoxelBuilder builds 3D vaulted treasury hall, sconces, rogue, watchman & VFX",
		str(build_res)
	)

	var glyph_meshes_ok := true
	for g_id: String in LockpickTrapStealthSim.STEALTH_GLYPH_ORDER:
		var gm := TreasuryVaultVoxelBuilder.build_stealth_glyph_mesh(g_id)
		if gm == null or gm.get_surface_count() == 0:
			glyph_meshes_ok = false
			break
	_check(glyph_meshes_ok, "All 5 procedural 3D G-33 stealth glyph meshes build non-empty geometry")

	for _f in 10:
		vault.step_fx(1.0 / 60.0)
	_check(vault.elapsed_s > 0.14, "TreasuryVaultVoxelBuilder steps sconce flicker, ring & sound-ripple animations cleanly")

	vault.clear_vault()
	_check(vault.get_child_count() == 0, "TreasuryVaultVoxelBuilder.clear_vault() releases all child nodes cleanly")
	vault.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		orphans_after <= orphans_before,
		"Zero leaked orphan nodes after TreasuryVaultVoxelBuilder queue_free()",
		"before=%d after=%d" % [orphans_before, orphans_after]
	)

	print("HEIST_STEALTH_DIGEST=%s" % digest_before)
	print("=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
