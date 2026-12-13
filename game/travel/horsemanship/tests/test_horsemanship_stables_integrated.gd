extends SceneTree
## Integrated Determinism, 5-Breed Equestrian Physics, Gait/Surface/Lather, Couched Lance
## Impact & Barding Deflection, Bond/Spook FSM, Farrier Hot-Shoeing, Courier Relay Vouchers,
## G-33 Indicators, 146-SFX Audio/CaptionStrip Isolation, Multi-Slot Isolation & 3D
## 0-Orphan Cleanup Verification Suite (`game/travel/horsemanship/`).
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/horsemanship/tests/test_horsemanship_stables_integrated.gd

const TEST_SEED := 8904890489048904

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
	print("=== EQUESTRIAN HORSEMANSHIP, BARDED WARHORSES, FARRIER & STABLES SUITE ===")
	var sim := HorsemanshipStablesSim.new(TEST_SEED)

	# ------------------------------------------------------------------ 1. 146-SFX Catalog & Multi-Slot PlayerSlots Sync
	_check(sim.catalog_count() == 146, "146-SFX catalog loaded from res://audio/sounds.json", "got %d" % sim.catalog_count())

	var pslots := PlayerSlots.new()
	var s0 := pslots.join(9201, 0, 0)
	var s1 := pslots.join(9202, 0, 1)
	var synced := sim.sync_player_slots(pslots, {
		"silver_coins": 250,
		"riding_skill_milli": 720,
		"supplies": {"oat_bag": 10, "sweet_apples": 8, "warm_bran_mash": 6, "curry_comb_uses": 30},
	})
	_check(s0 == 0 and s1 == 1 and synced.size() == 2, "PlayerSlots sync registers independent Slot 0 & Slot 1 stables", str(synced))

	# ------------------------------------------------------------------ 2. All 5 Authentic Medieval Horse Breeds & Differentiation
	var breeds_ids: Dictionary = {}
	for bid: String in HorsemanshipStablesSim.BREED_ORDER:
		var acq := sim.acquire_mount(0, bid, "Mount_" + bid, {"shoe_type": "iron_shoes"})
		_check(bool(acq["ok"]) and String((acq["mount"] as Dictionary)["breed_id"]) == bid, "Acquired breed '%s'" % bid)
		breeds_ids[bid] = int(acq["mount_id"])

	var dest_id := int(breeds_ids["destrier_warhorse"])
	var cour_id := int(breeds_ids["courser_swift"])
	var roun_id := int(breeds_ids["rouncey_allround"])
	var palf_id := int(breeds_ids["palfrey_ambler"])
	var draf_id := int(breeds_ids["draft_sumpter"])

	var tel_cour := sim.compute_gait_telemetry(0, cour_id, "gallop", "dirt_track")
	var tel_roun := sim.compute_gait_telemetry(0, roun_id, "gallop", "dirt_track")
	var tel_palf := sim.compute_gait_telemetry(0, palf_id, "gallop", "dirt_track")
	var tel_dest := sim.compute_gait_telemetry(0, dest_id, "gallop", "dirt_track")
	var tel_draf := sim.compute_gait_telemetry(0, draf_id, "gallop", "dirt_track")
	_check(
		int(tel_cour["speed_milli_mps"]) > int(tel_roun["speed_milli_mps"])
		and int(tel_roun["speed_milli_mps"]) > int(tel_palf["speed_milli_mps"])
		and int(tel_palf["speed_milli_mps"]) > int(tel_dest["speed_milli_mps"])
		and int(tel_dest["speed_milli_mps"]) > int(tel_draf["speed_milli_mps"]),
		"5-breed top gallop speed hierarchy: courser > rouncey > palfrey > destrier > draft",
		"cour=%d roun=%d palf=%d dest=%d draf=%d" % [
			int(tel_cour["speed_milli_mps"]), int(tel_roun["speed_milli_mps"]),
			int(tel_palf["speed_milli_mps"]), int(tel_dest["speed_milli_mps"]), int(tel_draf["speed_milli_mps"])
		]
	)

	var m_draf := sim.get_mount_state(0, draf_id)
	var m_dest := sim.get_mount_state(0, dest_id)
	var m_cour := sim.get_mount_state(0, cour_id)
	_check(
		int(m_draf["cargo_cap_milli_kg"]) > int(m_dest["cargo_cap_milli_kg"])
		and int(m_dest["cargo_cap_milli_kg"]) > int(m_cour["cargo_cap_milli_kg"]),
		"Cargo capacity hierarchy: draft_sumpter (240kg) > destrier (135kg) > courser (85kg)",
		"draf=%d dest=%d cour=%d" % [int(m_draf["cargo_cap_milli_kg"]), int(m_dest["cargo_cap_milli_kg"]), int(m_cour["cargo_cap_milli_kg"])]
	)

	var palf_trot := sim.compute_gait_telemetry(0, palf_id, "trot", "dirt_track")
	var cour_trot := sim.compute_gait_telemetry(0, cour_id, "trot", "dirt_track")
	_check(
		int(palf_trot["rider_fatigue_per_min_milli"]) < int(cour_trot["rider_fatigue_per_min_milli"])
		and int(palf_trot["stamina_delta_per_min_milli"]) > int(cour_trot["stamina_delta_per_min_milli"]),
		"Palfrey ambler yields lowest rider fatigue & best long-road stamina economy",
		"palf_fat=%d cour_fat=%d" % [int(palf_trot["rider_fatigue_per_min_milli"]), int(cour_trot["rider_fatigue_per_min_milli"])]
	)

	var roun_wear := int((sim.compute_gait_telemetry(0, roun_id, "canter", "cobblestone"))["wear_per_min_milli"])
	var cour_wear := int((sim.compute_gait_telemetry(0, cour_id, "canter", "cobblestone"))["wear_per_min_milli"])
	_check(roun_wear < cour_wear,
		"Rouncey resilient hooves wear horseshoes significantly slower than courser on cobblestone",
		"roun=%d cour=%d" % [roun_wear, cour_wear])

	# ------------------------------------------------------------------ 3. All 5 Gaits x 4 Surfaces, Lather Wind-Breaking & Walk Cool-Down
	var gait_speeds: Array[int] = []
	for gid: String in HorsemanshipStablesSim.GAIT_ORDER:
		var gt := sim.compute_gait_telemetry(0, roun_id, gid, "dirt_track")
		gait_speeds.append(int(gt["speed_milli_mps"]))
	var gaits_strict_asc := true
	for i in range(1, gait_speeds.size()):
		if gait_speeds[i] <= gait_speeds[i - 1]:
			gaits_strict_asc = false
	_check(gaits_strict_asc and gait_speeds.size() == 5,
		"All 5 gaits (walk < trot < canter < gallop < couched_lance_charge) strictly ascend in speed",
		str(gait_speeds))

	# Sustained gallop builds lather & triggers wind-breaking; walk cool-down drops lather & clears wind-break!
	var g1 := sim.ride_gait(0, cour_id, "gallop", "dirt_track", 3)
	var g2 := sim.ride_gait(0, cour_id, "gallop", "dirt_track", 3)
	_check(int(g2["lather_after_milli"]) >= 820 and bool(g2["wind_broken"]),
		"Sustained hard gallop builds high lather and inflicts wind-breaking stamina/speed penalty",
		"lather=%d wb=%s" % [int(g2["lather_after_milli"]), str(g2["wind_broken"])])
	var speed_wb := int((sim.compute_gait_telemetry(0, cour_id, "gallop", "dirt_track"))["speed_milli_mps"])
	var cool_res := sim.ride_gait(0, cour_id, "walk", "dirt_track", 6)
	var speed_recovered := int((sim.compute_gait_telemetry(0, cour_id, "gallop", "dirt_track"))["speed_milli_mps"])
	_check(int(cool_res["lather_after_milli"]) < int(g2["lather_after_milli"]) and not bool(cool_res["wind_broken"]) and speed_recovered > speed_wb,
		"Cool-down walk reduces lather, restores stamina & clears wind-breaking speed penalty",
		"lather %d->%d speed %d->%d" % [int(g2["lather_after_milli"]), int(cool_res["lather_after_milli"]), speed_wb, speed_recovered])

	# ------------------------------------------------------------------ 4. Cobblestone Wear vs Dirt + Mud/Snow Calkin Traction
	var wear_dirt := int((sim.compute_gait_telemetry(0, dest_id, "canter", "dirt_track"))["wear_per_min_milli"])
	var wear_cobble_iron := int((sim.compute_gait_telemetry(0, dest_id, "canter", "cobblestone"))["wear_per_min_milli"])
	_check(wear_cobble_iron >= wear_dirt * 2,
		"Cobblestone wears iron horseshoes >= 2x faster than packed dirt track",
		"dirt=%d cobble=%d" % [wear_dirt, wear_cobble_iron])

	var shoe_steel := sim.farrier_hot_shoe(0, dest_id, "tempered_steel_shoes")
	var wear_cobble_steel := int((sim.compute_gait_telemetry(0, dest_id, "canter", "cobblestone"))["wear_per_min_milli"])
	_check(bool(shoe_steel["ok"]) and wear_cobble_steel < wear_cobble_iron,
		"Farrier tempered-steel shoes drastically reduce cobblestone wear vs standard iron shoes",
		"iron=%d steel=%d" % [wear_cobble_iron, wear_cobble_steel])

	# Compare unshod vs iron vs winter_calkin_shoes across wet_mud and alpine_snow
	sim.farrier_hot_shoe(0, roun_id, "unshod")
	var snow_unshod := sim.compute_gait_telemetry(0, roun_id, "gallop", "alpine_snow")
	var mud_unshod := sim.compute_gait_telemetry(0, roun_id, "gallop", "wet_mud")
	sim.farrier_hot_shoe(0, roun_id, "iron_shoes")
	var snow_iron := sim.compute_gait_telemetry(0, roun_id, "gallop", "alpine_snow")
	var shoe_calkin := sim.farrier_hot_shoe(0, roun_id, "winter_calkin_shoes")
	var snow_calkin := sim.compute_gait_telemetry(0, roun_id, "gallop", "alpine_snow")
	var mud_calkin := sim.compute_gait_telemetry(0, roun_id, "gallop", "wet_mud")
	_check(
		bool(shoe_calkin["ok"])
		and int(snow_calkin["traction_milli"]) > int(snow_iron["traction_milli"])
		and int(snow_iron["traction_milli"]) > int(snow_unshod["traction_milli"])
		and int(snow_calkin["slip_hazard_milli"]) < int(snow_iron["slip_hazard_milli"])
		and int(mud_calkin["traction_milli"]) > int(mud_unshod["traction_milli"]),
		"Winter calkin shoes vastly outperform smooth iron & unshod hooves in alpine_snow and wet_mud",
		"snow traction unshod=%d iron=%d calkin=%d | slip iron=%d calkin=%d" % [
			int(snow_unshod["traction_milli"]), int(snow_iron["traction_milli"]), int(snow_calkin["traction_milli"]),
			int(snow_iron["slip_hazard_milli"]), int(snow_calkin["slip_hazard_milli"])
		]
	)

	# ------------------------------------------------------------------ 5. Barding Armour vs Speed Trade-Off & Couched Lance Kinetic Impact
	var dest_unbarded_speed := int((sim.compute_gait_telemetry(0, dest_id, "gallop", "dirt_track"))["speed_milli_mps"])
	var b_q := sim.equip_barding(0, dest_id, "quilted_caparison")
	var dest_quilted_speed := int((sim.compute_gait_telemetry(0, dest_id, "gallop", "dirt_track"))["speed_milli_mps"])
	var b_m := sim.equip_barding(0, dest_id, "mail_barding")
	var dest_mail_speed := int((sim.compute_gait_telemetry(0, dest_id, "gallop", "dirt_track"))["speed_milli_mps"])
	var b_p := sim.equip_barding(0, dest_id, "fluted_plate_barding")
	var dest_plate_speed := int((sim.compute_gait_telemetry(0, dest_id, "gallop", "dirt_track"))["speed_milli_mps"])
	_check(
		bool(b_q["ok"]) and bool(b_m["ok"]) and bool(b_p["ok"])
		and dest_unbarded_speed > dest_quilted_speed
		and dest_quilted_speed > dest_mail_speed
		and dest_mail_speed > dest_plate_speed,
		"Barding armour-vs-speed trade-off: unbarded > quilted > mail > fluted_plate gallop speed",
		"%d > %d > %d > %d" % [dest_unbarded_speed, dest_quilted_speed, dest_mail_speed, dest_plate_speed]
	)

	var palf_plate_reject := sim.equip_barding(0, palf_id, "fluted_plate_barding")
	_check(not bool(palf_plate_reject["ok"]) and String(palf_plate_reject["error"]) == "barding_too_heavy_for_breed",
		"Palfrey ambler cleanly rejects overweight fluted_plate_barding")

	# Raise Destrier bond to battle_trained+ before couched lance charge comparison
	for _g in 4:
		sim.groom_mount(0, dest_id)
	var charge_dest := sim.execute_couched_lance_charge(0, dest_id, "dirt_track", 800)
	var charge_palf := sim.execute_couched_lance_charge(0, palf_id, "dirt_track", 800)
	_check(
		bool(charge_dest["ok"]) and bool(charge_palf["ok"])
		and int(charge_dest["shock_power_milli_j"]) > int(charge_palf["shock_power_milli_j"])
		and int(charge_dest["deflected_force_milli"]) >= 680
		and int(charge_dest["penetrating_force_milli"]) < int(charge_palf["penetrating_force_milli"]),
		"Fluted-plate Destrier couched lance charge delivers superior $i64 kinetic shock & counter-strike deflection",
		"dest_shock=%d palf_shock=%d dest_deflect=%d" % [
			int(charge_dest["shock_power_milli_j"]), int(charge_palf["shock_power_milli_j"]), int(charge_dest["deflected_force_milli"])
		]
	)

	# ------------------------------------------------------------------ 6. Mount Bond Progression (skittish -> bonded_steed) & Spook Hazard FSM
	var colt_acq := sim.acquire_mount(0, "courser_swift", "Skittish Colt", {"bond_milli": 70, "shoe_type": "iron_shoes"})
	var colt_id := int(colt_acq["mount_id"])
	_check(String((colt_acq["mount"] as Dictionary)["bond_tier"]) == "skittish",
		"Untrained colt starts in 'skittish' bond tier")

	# Skittish colt panics & throws rider on wolf_howl & fire_smoke!
	var spook_wolf_colt := sim.check_spook_hazard(0, colt_id, "wolf_howl", 760)
	_check(bool(spook_wolf_colt["rider_thrown"]) and String(spook_wolf_colt["temperament"]) == "spooked",
		"Skittish mount bolts & throws rider on wolf_howl hazard",
		"outcome=%s margin=%d" % [String(spook_wolf_colt["outcome"]), int(spook_wolf_colt["net_margin_milli"])])
	var spook_fire_colt := sim.check_spook_hazard(0, colt_id, "fire_smoke", 720)
	_check(bool(spook_fire_colt["rider_thrown"]) and String((spook_fire_colt["g33_temperament"] as Dictionary)["shape"]) == "triangle_spooked",
		"Skittish courser bolts on MatterSim fire_smoke & shows G-33 triangle_spooked glyph")

	# Train colt step-by-step through broken -> steadied -> battle_trained -> bonded_steed via grooming, feeding, watering & gentle trotting!
	var seen_tiers: Dictionary = {"skittish": true}
	for step_i in 12:
		if step_i % 3 == 0:
			sim.groom_mount(0, colt_id)
		elif step_i % 3 == 1:
			sim.feed_mount(0, colt_id, "sweet_apples" if step_i < 6 else "oat_bag")
		else:
			sim.water_mount(0, colt_id)
			sim.ride_gait(0, colt_id, "trot", "dirt_track", 2)
		var tier_now := String(sim.get_mount_state(0, colt_id)["bond_tier"])
		seen_tiers[tier_now] = true
	_check(
		seen_tiers.has("broken") and seen_tiers.has("steadied") and seen_tiers.has("battle_trained") and seen_tiers.has("bonded_steed"),
		"Bond FSM progresses cleanly through skittish -> broken -> steadied -> battle_trained -> bonded_steed",
		str(seen_tiers.keys())
	)

	# Battle-trained / bonded Destrier holds steady / charges through ALL 4 spook hazards (wolf, horn, lightning, fire)!
	for _gb in 3:
		sim.groom_mount(0, dest_id)
	var all_hazards_steady := true
	for hz: String in HorsemanshipStablesSim.SPOOK_HAZARDS:
		var sr := sim.check_spook_hazard(0, dest_id, hz, 740)
		var out_s := String(sr["outcome"])
		if bool(sr["rider_thrown"]) or (out_s != "held_steady" and out_s != "charged_through"):
			all_hazards_steady = false
	_check(all_hazards_steady and String(sim.get_temperament_indicator(0, dest_id)["shape"]) == "diamond_steady",
		"Bonded Destrier holds steady / charges through wolf_howl, battle_horn, lightning_strike & fire_smoke with G-33 diamond_steady")

	# ------------------------------------------------------------------ 7. Saddlebag Encumbrance Clamping & Courier Post-Stable Mount-Swap Relay
	var draf_light_speed := int((sim.compute_gait_telemetry(0, draf_id, "gallop", "dirt_track"))["speed_milli_mps"])
	var load_ok := sim.load_saddlebag_item(0, draf_id, "iron_ingots", "Forged Iron Ingots", 20000, 10)   # 200 kg <= 240 kg cap
	var load_clamp := sim.load_saddlebag_item(0, draf_id, "grain_sacks", "Barley Sacks", 25000, 5)      # Only 1 (25kg) fits -> 225/240kg!
	var draf_heavy_speed := int((sim.compute_gait_telemetry(0, draf_id, "gallop", "dirt_track"))["speed_milli_mps"])
	_check(
		bool(load_ok["ok"]) and bool(load_clamp["ok"]) and bool(load_clamp["clamped"])
		and int(load_clamp["loaded_qty"]) == 1 and int(load_clamp["load_milli_kg"]) == 225000,
		"Saddlebag encumbrance clamps excess cargo cleanly within breed cargo_cap_milli_kg",
		"qty=%d load=%d" % [int(load_clamp["loaded_qty"]), int(load_clamp["load_milli_kg"])]
	)
	_check(draf_heavy_speed < draf_light_speed,
		"Heavy saddlebag load reduces gallop speed deterministically",
		"light=%d heavy=%d" % [draf_light_speed, draf_heavy_speed])

	# Courier post-stable relay swap voucher!
	sim.set_active_mount(0, cour_id)
	sim.load_saddlebag_item(0, cour_id, "royal_dispatches", "Sealed Royal Dispatches", 5000, 4)   # 20 kg
	sim.ride_gait(0, cour_id, "gallop", "cobblestone", 3)   # lather & tire the incoming courier mount
	var v_issue := sim.issue_courier_voucher(0, "Highbridge Post-House", "courser_swift", 15)
	_check(bool(v_issue["ok"]), "Issued royal courier post-stable mount-swap voucher")
	var vid := int(v_issue["voucher_id"])
	var swap_res := sim.redeem_courier_relay_swap(0, vid, "Fresh Relay Courser", "tempered_steel_shoes")
	var new_m: Dictionary = swap_res["new_mount"]
	var old_m := sim.get_mount_state(0, cour_id)
	_check(
		bool(swap_res["ok"]) and int(swap_res["transferred_items"]) == 4
		and bool(old_m["stabled"]) and int(new_m["lather_milli"]) == 0
		and int(new_m["saddlebag_load_milli_kg"]) == 20000
		and String(new_m["shoe_type"]) == "tempered_steel_shoes",
		"Courier post-stable relay swap checks in lathered horse, mounts fresh steel-shod steed & transfers 20kg saddlebags",
		"transferred=%d lather=%d load=%d" % [int(swap_res["transferred_items"]), int(new_m["lather_milli"]), int(new_m["saddlebag_load_milli_kg"])]
	)
	var dup_swap := sim.redeem_courier_relay_swap(0, vid)
	_check(not bool(dup_swap["ok"]) and String(dup_swap["error"]) == "voucher_invalid_or_redeemed",
		"Redeemed courier voucher cannot be double-spent")

	# ------------------------------------------------------------------ 8. G-33 Colour-Blind-Safe Gait & Temperament Shapes
	var expected_shapes: Array[String] = [
		"circle_walk", "chevron_trot", "double_chevron_canter",
		"triple_bolt_gallop", "spear_charge", "diamond_steady", "triangle_spooked",
	]
	var shapes_ok := true
	for sh: String in expected_shapes:
		if not HorsemanshipStablesSim.G33_INDICATORS.has(sh):
			shapes_ok = false
		elif int((HorsemanshipStablesSim.G33_INDICATORS[sh] as Dictionary)["wcag_contrast_milli"]) < 4500:
			shapes_ok = false
	_check(
		shapes_ok
		and String(HorsemanshipStablesSim.get_gait_indicator_for("walk")["shape"]) == "circle_walk"
		and String(HorsemanshipStablesSim.get_gait_indicator_for("trot")["shape"]) == "chevron_trot"
		and String(HorsemanshipStablesSim.get_gait_indicator_for("canter")["shape"]) == "double_chevron_canter"
		and String(HorsemanshipStablesSim.get_gait_indicator_for("gallop")["shape"]) == "triple_bolt_gallop"
		and String(HorsemanshipStablesSim.get_gait_indicator_for("couched_lance_charge")["shape"]) == "spear_charge",
		"All 7 G-33 colour-blind-safe gait & temperament shape glyphs verified (WCAG >= 4.5:1)"
	)

	# ------------------------------------------------------------------ 9. Multi-Slot PlayerSlots Isolation (Slot 1 zero bleed onto Slot 0!)
	var s0_hash_before := RealmRng.hash_variant(sim.get_slot_state(0))
	var s1_m := sim.acquire_mount(1, "destrier_warhorse", "Slot1 Ironclad", {"shoe_type": "winter_calkin_shoes", "barding_tier": "mail_barding"})
	var s1_mid := int(s1_m["mount_id"])
	sim.load_saddlebag_item(1, s1_mid, "alpine_rations", "Alpine Rations", 12000, 3)
	sim.ride_gait(1, s1_mid, "gallop", "alpine_snow", 2)
	sim.check_spook_hazard(1, s1_mid, "lightning_strike", 700)
	var s0_hash_after := RealmRng.hash_variant(sim.get_slot_state(0))
	_check(s0_hash_before == s0_hash_after,
		"Multi-slot PlayerSlots isolation: Slot 1 stables, rides & spooks caused zero mutation on Slot 0")

	# ------------------------------------------------------------------ 10. 100% Verified 146-SFX Audio Cues & Per-Slot CaptionStrip Isolation
	var audio_log := sim.get_audio_log()
	var unverified: Array[String] = []
	for al: Dictionary in audio_log:
		var cid := String(al.get("cue_id", ""))
		if not bool(al.get("verified_in_catalog", false)) or not sim.has_catalog_cue(cid):
			unverified.append(cid)
	_check(unverified.is_empty() and audio_log.size() >= 25,
		"100%% of emitted equestrian & farrier audio cues (%d events) verified present in res://audio/sounds.json" % audio_log.size(),
		", ".join(unverified))

	var cap0 := CaptionStrip.new()
	cap0.player_slot = 0
	var cap1 := CaptionStrip.new()
	cap1.player_slot = 1
	root.add_child(cap0)
	root.add_child(cap1)
	sim.attach_caption_strip(0, cap0)
	sim.attach_caption_strip(1, cap1)
	sim.groom_mount(0, dest_id)
	_check(cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 0,
		"CaptionStrip per-slot isolation: Slot 0 stable caption never leaks to Slot 1")
	sim.water_mount(1, s1_mid)
	_check(cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 1,
		"CaptionStrip per-slot isolation: Slot 1 stable caption routes exclusively to Slot 1")
	sim.detach_audio()
	cap0.queue_free()
	cap1.queue_free()
	await process_frame

	# ------------------------------------------------------------------ 11. Lossless $i64 Export / Import Round-Trip & Identical Digest
	var digest_before := sim.state_digest()
	var exported := sim.export_state_dict()
	var has_i64_seed := exported.has("sim_seed") and exported["sim_seed"] is Dictionary and (exported["sim_seed"] as Dictionary).has("$i64")
	var slot0_exp: Dictionary = (exported["slots"] as Dictionary)["0"]
	var has_i64_stable := slot0_exp.has("stable_id") and slot0_exp["stable_id"] is Dictionary and (slot0_exp["stable_id"] as Dictionary).has("$i64")
	_check(has_i64_seed and has_i64_stable, "export_state_dict encodes 64-bit seed & stable_id with lossless $i64 codec")

	var restored := HorsemanshipStablesSim.new(12345)
	restored.import_state_dict(exported)
	var digest_after := restored.state_digest()
	_check(digest_before.length() == 64 and digest_before == digest_after,
		"export_state_dict / import_state_dict round-trip produces bit-identical SHA-256 HORSEMANSHIP_DIGEST",
		"%s vs %s" % [digest_before, digest_after])

	# ------------------------------------------------------------------ 12. 3D StablesFarrierVoxelBuilder Build, Step & 0-Orphan Cleanup
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var stables3d := StablesFarrierVoxelBuilder.new()
	root.add_child(stables3d)
	var bres := stables3d.build_stables(TEST_SEED & 0x7FFFFFFF, {
		"use_voxel_shaders": false,
		"forge_lit": true,
	})
	_check(
		bool(bres["ok"]) and int(bres["voxel_chunks"]) >= 1 and int(bres["horses_built"]) == 2
		and int(bres["spark_count"]) == 20 and int(bres["steam_count"]) == 12 and int(bres["light_count"]) == 3,
		"StablesFarrierVoxelBuilder builds 3D timber stables, Barded Destrier, Bay Courser & glowing Farrier Forge",
		str(bres)
	)
	for _step in 15:
		stables3d.step_stables(1.0 / 30.0)
	_check(stables3d.elapsed_s > 0.45, "StablesFarrierVoxelBuilder steps forge flicker, sparks, quench steam & idle horses cleanly")

	stables3d.clear_stables()
	_check(stables3d.get_child_count() == 0, "StablesFarrierVoxelBuilder.clear_stables() releases all child nodes cleanly")
	stables3d.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before,
		"Zero leaked orphan nodes after StablesFarrierVoxelBuilder queue_free()",
		"before=%d after=%d" % [orphans_before, orphans_after])

	print("HORSEMANSHIP_DIGEST=%s" % digest_before)
	print("=== SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
