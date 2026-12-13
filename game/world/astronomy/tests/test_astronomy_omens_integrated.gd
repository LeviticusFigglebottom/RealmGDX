extends SceneTree
## Integrated Headless Gate Suite for Procedural Astronomy, Constellations, Moon Phases,
## Coastal Tides & Chronicle Prophecy Omens (`game/world/astronomy/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/astronomy/tests/test_astronomy_omens_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7373737373737373  # > 2^52, exercises lossless $i64 encoding

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX PROCEDURAL ASTRONOMY, CONSTELLATIONS, TIDES & PROPHECY OMENS GATE SUITE ===")

	AstronomyOmensSim.ensure_commands_registered()

	_gate_a1_commands_and_16_observatory_dioramas()
	_gate_a2_lunar_ephemeris_tides_and_multi_year_omens()
	_gate_a3_eight_cultural_constellations_dataroot()
	_gate_a4_systemic_world_couplings()
	_gate_a5_two_player_stargazing_and_negative_controls()
	_gate_a6_format3_save_roundtrip_i64_and_tamper()
	_gate_a7_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ASTRONOMY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate A1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_a1_commands_and_16_observatory_dioramas() -> void:
	print("\n[Gate A1] Slot-Scoped CommandOps & 4 Observatory Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in AstronomyOmensSim.ASTRO_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"astro_proclaim_omen", {"omen_kind": "omen_blood_moon"})
	var bad_type := CommandOps.check_args(&"astro_predict_eclipse", {"horizon_days": "not_an_int"})
	_check(cmds_ok and AstronomyOmensSim.ASTRO_COMMANDS.size() == 4 and bad_args != "" and bad_type != "",
		"A1.1: All 4 slot-scoped Astronomy CommandOps registered & argument schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [AstronomyOmensSim.ASTRO_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	for i in ObservatoryVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = ObservatoryVoxelBuilder.ALL_DIORAMAS[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var plan := ObservatoryVoxelBuilder.plan_for({"diorama_id": did, "seed": 4201 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ObservatoryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ObservatoryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]):
				all_pal_audit_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["a1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := ObservatoryVoxelBuilder.plan_for({"diorama_id": did, "seed": 4201 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], ObservatoryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ObservatoryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ObservatoryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ObservatoryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "A1 4-way %-27s" % did,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok,
		"A1.6: All 16 observatory builds verified — palette < 255 & matte non-swaying cloth",
		"builds=%d max_pal=%d/255 cloth_audit=%s" % [total_builds, max_pal, str(all_pal_audit_ok)])

	# Negative Controls: injected floater, lot overflow, and cloth sway violation MUST be caught!
	var nc_p := ObservatoryVoxelBuilder.plan_for({"diorama_id": &"stone_observatory_rotunda", "seed": 4299})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ObservatoryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ObservatoryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 8, nc_o.y + 84, nc_o.z + 8, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "A1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "A1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"parchment"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.75
	var bad_audit := ObservatoryVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"A1.9 NegControl: swaying cloth palette violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate A2: 28-Day Lunar Ephemeris, Tides & Rare Omens

func _gate_a2_lunar_ephemeris_tides_and_multi_year_omens() -> void:
	print("\n[Gate A2] 28-Day Lunar Ephemeris Monotonicity/Symmetry, Spring/Neap Tides & Multi-Year Omen Scan")
	var sim := AstronomyOmensSim.new(WORLD_SEED, 0, "clear")

	# 1. Monotonicity & Mirror Symmetry across day 0..28
	var mono_up := true
	var mono_down := true
	var sym_ok := true
	var phases_seen := {}
	for d in range(0, 29):
		var ill := AstronomyOmensSim.illumination_bps_for_day(d)
		var ph := AstronomyOmensSim.phase_name_for_lunar_day(d)
		phases_seen[ph] = true
		if d > 0 and d <= 14:
			if ill <= AstronomyOmensSim.illumination_bps_for_day(d - 1):
				mono_up = false
		if d > 14 and d <= 28:
			if ill >= AstronomyOmensSim.illumination_bps_for_day(d - 1):
				mono_down = false
		if d >= 1 and d <= 13:
			if ill != AstronomyOmensSim.illumination_bps_for_day(28 - d):
				sym_ok = false

	var d0 := AstronomyOmensSim.illumination_bps_for_day(0)
	var d7 := AstronomyOmensSim.illumination_bps_for_day(7)
	var d14 := AstronomyOmensSim.illumination_bps_for_day(14)
	var d21 := AstronomyOmensSim.illumination_bps_for_day(21)
	var d28 := AstronomyOmensSim.illumination_bps_for_day(28)
	var endpoints_ok := d0 == 0 and d7 == 5000 and d14 == 10000 and d21 == 5000 and d28 == 0
	_check(mono_up and mono_down and sym_ok and endpoints_ok and phases_seen.size() == 8,
		"A2.1: 28-day lunar ephemeris exact monotonicity, mirror symmetry & all 8 phases",
		"d0=%d d7=%d d14=%d d21=%d d28=%d phases=%d/8" % [d0, d7, d14, d21, d28, phases_seen.size()])

	# 2. Coastal Spring vs Neap Tides (New/Full vs Quarter Moons)
	var t_new_high := sim.compute_tide_at_tick(0 * AstronomyOmensSim.TICKS_PER_DAY + 0)
	var t_new_low := sim.compute_tide_at_tick(0 * AstronomyOmensSim.TICKS_PER_DAY + 6 * 60)
	var t_q1 := sim.compute_tide_at_tick(7 * AstronomyOmensSim.TICKS_PER_DAY + 0)
	var t_full := sim.compute_tide_at_tick(14 * AstronomyOmensSim.TICKS_PER_DAY + 0)
	var t_q3 := sim.compute_tide_at_tick(21 * AstronomyOmensSim.TICKS_PER_DAY + 0)

	var tides_ok := String(t_new_high["tide_regime"]) == "spring_tide" \
		and String(t_full["tide_regime"]) == "spring_tide" \
		and String(t_q1["tide_regime"]) == "neap_tide" \
		and String(t_q3["tide_regime"]) == "neap_tide" \
		and int(t_new_high["tide_amplitude_mm"]) > int(t_q1["tide_amplitude_mm"]) \
		and bool(t_new_high["shallow_bar_passable"]) \
		and bool(t_new_low["sea_cave_accessible"]) \
		and (not bool(t_q1["daily_sea_cave_window"])) \
		and (not bool(t_q1["daily_shallow_bar_window"]))
	_check(tides_ok, "A2.2: Spring vs Neap tides (New/Full open sea caves & shallow bars; Quarter moons block)",
		"spring_amp=%dmm (hi=%d lo=%d) neap_amp=%dmm (hi=%d lo=%d)" % [
			int(t_new_high["tide_amplitude_mm"]), int(t_new_high["daily_high_mm"]), int(t_new_high["daily_low_mm"]),
			int(t_q1["tide_amplitude_mm"]), int(t_q1["daily_high_mm"]), int(t_q1["daily_low_mm"])])

	# 3. Multi-Year Rare Celestial Event Detection (5 years = 1800 days)
	var scan := sim.scan_celestial_events(0, 1800)
	var bms: Array = scan["blood_moons"]
	var ses: Array = scan["solar_eclipses"]
	var cms: Array = scan["comets"]
	var bm_phase_ok := not bms.is_empty()
	for bm: Dictionary in bms:
		if int(bm["lunar_day"]) != 14:
			bm_phase_ok = false
	var se_phase_ok := not ses.is_empty()
	for se: Dictionary in ses:
		if int(se["lunar_day"]) != 0:
			se_phase_ok = false
	_check(bm_phase_ok and se_phase_ok and cms.size() >= 4,
		"A2.3: 5-year deterministic celestial scan detects Blood Moons (full), Solar Eclipses (new) & Comets",
		"blood_moons=%d solar_eclipses=%d comets=%d" % [bms.size(), ses.size(), cms.size()])

	_digest_parts.append(["a2_ephem", d0, d7, d14, d21, int(t_new_high["tide_level_mm"]), int(t_new_low["tide_level_mm"]),
		bms.size(), ses.size(), cms.size(),
		int((bms[0] as Dictionary)["total_days"]), int((ses[0] as Dictionary)["total_days"]), String((cms[0] as Dictionary)["comet_name"])])


# ===================================================================== Gate A3: 8 Cultural Constellations (DataRoot)

func _gate_a3_eight_cultural_constellations_dataroot() -> void:
	print("\n[Gate A3] 8 Cultural Constellations Enriched from DataRoot (cultures/*.json & _myth.json)")
	var sim := AstronomyOmensSim.new(WORLD_SEED, 0, "clear")
	var clist := sim.list_constellations()
	var seasons_cov := {}
	var all_loaded := clist.size() == 8
	var total_stars := 0
	var total_edges := 0
	var distinct_lore := {}
	for c: Dictionary in clist:
		if not bool(c.get("culture_loaded", false)):
			all_loaded = false
		var stars: Array = c.get("stars", [])
		var edges: Array = c.get("edges", [])
		if stars.size() < 6 or edges.size() < 6:
			all_loaded = false
		total_stars += stars.size()
		total_edges += edges.size()
		seasons_cov[String(c["zenith_season"])] = true
		distinct_lore[String(c["primary_cultural_lore_name"])] = true

	var cross_lore_ok := sim.get_constellation_cultural_name("the_longship", "fjordfolk") != sim.get_constellation_cultural_name("the_longship", "imperial") \
		and sim.get_constellation_cultural_name("the_anvil", "forgefolk") != sim.get_constellation_cultural_name("the_anvil", "hearthfolk")
	_check(all_loaded and seasons_cov.size() == 4 and distinct_lore.size() == 8 and cross_lore_ok and sim.myth_omen_hooks.size() >= 3,
		"A3.1: All 8 constellations loaded live from DataRoot across all 4 seasons with cultural lore & myth hooks",
		"constellations=%d stars=%d edges=%d cultures=%d myth_hooks=%d" % [
			clist.size(), total_stars, total_edges, sim.culture_profiles.size(), sim.myth_omen_hooks.size()])
	_digest_parts.append(["a3_constellations", clist.size(), total_stars, total_edges, sim.culture_profiles.size(), sim.myth_omen_hooks])


# ===================================================================== Gate A4: Systemic World Couplings

func _gate_a4_systemic_world_couplings() -> void:
	print("\n[Gate A4] Systemic Couplings (StealthSim Moonlight, Blood Moon Boss/Lair Surge, Religion Zeal & NoticeFeed)")
	var sim := AstronomyOmensSim.new(WORLD_SEED, 0, "clear")
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.register_slot(0, "Aldric Starwatcher", "hearthfolk")
	sim.register_slot(1, "Freya Ice-Keel", "fjordfolk")

	# 1. Full Moon vs New Moon nocturnal StealthSim visibility delta!
	var new_night_tick := 0 * AstronomyOmensSim.TICKS_PER_DAY + 23 * AstronomyOmensSim.TICKS_PER_HOUR
	var full_night_tick := 14 * AstronomyOmensSim.TICKS_PER_DAY + 23 * AstronomyOmensSim.TICKS_PER_HOUR
	# Ensure day 14 is NOT a Blood Moon for pure bright Full Moon stealth comparison; if it is, step +28 days
	while bool(sim.evaluate_celestial_events_for_day(full_night_tick / AstronomyOmensSim.TICKS_PER_DAY)["is_blood_moon"]):
		full_night_tick += 28 * AstronomyOmensSim.TICKS_PER_DAY

	var stealth := StealthSim.new(42, 0.25, 0.14)
	stealth.add_observer(1, "Watchman", "guard", Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), 95.0, 16.0, 14.0)
	stealth.set_actor_slot(0, Vector3(0.0, 0.0, 4.2), "crouch", false, "grass", 0.0, 1.0, 1.0, 50)

	var st_new := sim.apply_to_stealth_sim(stealth, new_night_tick, "clear")
	var sight_new := stealth.evaluate_sight(1, 0, null)
	var st_full := sim.apply_to_stealth_sim(stealth, full_night_tick, "clear")
	var sight_full := stealth.evaluate_sight(1, 0, null)

	var stealth_delta_ok := int(st_full["nocturnal_light_bps"]) > int(st_new["nocturnal_light_bps"]) * 4 \
		and int(st_new["stealth_shadow_bonus_bps"]) > 2000 \
		and int(st_full["stealth_shadow_bonus_bps"]) == 0 \
		and float(sight_full["exposure"]) > float(sight_new["exposure"]) * 3.0 \
		and float(sight_full["eff_sight_m"]) > float(sight_new["eff_sight_m"]) \
		and (not bool(sight_new["visible"])) and bool(sight_full["visible"])
	_check(stealth_delta_ok, "A4.1: New Moon hides crouching infiltrator vs bright Full Moon exposes them on live StealthSim",
		"new_light=%dbp (vis=%s sight=%.2fm) vs full_light=%dbp (vis=%s sight=%.2fm)" % [
			int(st_new["nocturnal_light_bps"]), str(sight_new["visible"]), float(sight_new["eff_sight_m"]),
			int(st_full["nocturnal_light_bps"]), str(sight_full["visible"]), float(sight_full["eff_sight_m"])])

	# 2. Find first Blood Moon, Solar Eclipse & Comet days from deterministic scan
	var scan := sim.scan_celestial_events(0, 720)
	var bm_day := int((scan["blood_moons"][0] as Dictionary)["total_days"])
	var se_day := int((scan["solar_eclipses"][0] as Dictionary)["total_days"])
	var cm_day := int((scan["comets"][0] as Dictionary)["total_days"])

	var bm_tick := bm_day * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR
	sim.set_time(bm_tick, "clear")

	# Live LairSim + BossEncounterSim Blood Moon surge!
	var lair_sim := LairSim.new(null, 42)
	var lair_norm := sim.apply_to_lair_sim(lair_sim, 1.2, 1.25, new_night_tick)
	var lair_bm := sim.apply_to_lair_sim(lair_sim, 1.2, 1.25, bm_tick)

	var boss_sim := BossEncounterSim.new(WORLD_SEED, bm_tick, 100)
	boss_sim.generate_chronicle_bosses(null)
	var boss_bm := sim.apply_to_boss_sim(boss_sim, bm_tick)
	var wight_surge_bps := 0
	for bs: Dictionary in (boss_bm["boss_surges"] as Array):
		if String(bs["archetype"]) == "barrow_wight":
			wight_surge_bps = int(bs["threat_mult_bps"])

	var threat_ok := bool(lair_bm["is_blood_moon"]) \
		and int(lair_bm["undead_threat_mult_bps"]) == 16500 \
		and float(lair_bm["knob_pressure"]) > float(lair_norm["knob_pressure"]) * 1.5 \
		and wight_surge_bps == 18500
	_check(threat_ok, "A4.2: Blood Moon surges LairSim raid pressure & BossEncounterSim undead wight threat",
		"bm_day=%d pressure=%.2f->%.2f wight_mult=%dbp" % [
			bm_day, float(lair_norm["knob_pressure"]), float(lair_bm["knob_pressure"]), wight_surge_bps])

	# Live ReligionMythsSim zeal & prophecy resonance + NoticeFeed surfacing!
	var rel_sim := ReligionMythsSim.new(WORLD_SEED, nf)
	var f_res := rel_sim.found_faith("Order of the Watchful Star", "imperial", {
		"asceticism": 10, "charity": 25, "zeal": 30, "iconoclasm": -10, "afterlife": 40,
	})
	var fid := int(f_res["faith_id"])
	var rel_bm := sim.apply_to_religion_sim(rel_sim, bm_tick)
	var zeal_after := int((rel_sim.faiths[fid]["doctrines"] as Dictionary)["zeal"])
	var notice_bm := sim.emit_omen_notices(101, [0, 1], bm_tick)

	# Also verify Solar Eclipse midday darkness + NoticeFeed `omen_solar_eclipse` & Comet `omen_comet`!
	var se_noon_tick := se_day * AstronomyOmensSim.TICKS_PER_DAY + 12 * AstronomyOmensSim.TICKS_PER_HOUR
	var norm_noon_tick := (se_day + 3) * AstronomyOmensSim.TICKS_PER_DAY + 12 * AstronomyOmensSim.TICKS_PER_HOUR
	var se_light := sim.compute_nocturnal_light(se_noon_tick, "clear")
	var norm_light := sim.compute_nocturnal_light(norm_noon_tick, "clear")
	var notice_se := sim.emit_omen_notices(101, [0, 1], se_noon_tick)
	var cm_tick := cm_day * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR
	var notice_cm := sim.emit_omen_notices(101, [0, 1], cm_tick)

	var toasts0 := nf.get_toasts(0)
	var saw_bm := false
	var saw_se := false
	var saw_cm := false
	for t_rec: Dictionary in toasts0:
		var txt := String(t_rec.get("text", ""))
		if txt.contains("omen_blood_moon"):
			saw_bm = true
		if txt.contains("omen_solar_eclipse"):
			saw_se = true
		if txt.contains("omen_comet"):
			saw_cm = true

	var omen_coupling_ok := int(rel_bm["zeal_delta"]) >= 22 \
		and zeal_after == 30 + int(rel_bm["zeal_delta"]) \
		and int(rel_bm["prophecy_resonance_bps"]) == 9200 \
		and int(se_light["nocturnal_light_bps"]) < 2000 \
		and int(norm_light["nocturnal_light_bps"]) > 8500 \
		and int(notice_bm["count"]) >= 1 and int(notice_se["count"]) >= 1 and int(notice_cm["count"]) >= 1 \
		and saw_bm and saw_se and saw_cm
	_check(omen_coupling_ok, "A4.3: Blood Moon spikes ReligionMythsSim zeal (+%d) & NoticeFeed emits blood_moon/solar_eclipse/comet" % int(rel_bm["zeal_delta"]),
		"zeal=30->%d eclipse_noon=%dbp (norm=%dbp) toasts=%d (bm=%s se=%s cm=%s)" % [
			zeal_after, int(se_light["nocturnal_light_bps"]), int(norm_light["nocturnal_light_bps"]),
			toasts0.size(), str(saw_bm), str(saw_se), str(saw_cm)])

	_digest_parts.append(["a4_couplings", int(st_new["nocturnal_light_bps"]), int(st_full["nocturnal_light_bps"]),
		bm_day, se_day, cm_day, zeal_after, wight_surge_bps, toasts0.size()])


# ===================================================================== Gate A5: 2P Isolated Stargazing + Negative Controls

func _gate_a5_two_player_stargazing_and_negative_controls() -> void:
	print("\n[Gate A5] 2-Player Isolated Constellation Charting (slot 0 vs slot 1) & Clean Negative Controls")
	var sim := AstronomyOmensSim.new(WORLD_SEED, 0, "clear")
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.register_slot(0, "Aldric", "hearthfolk")
	sim.register_slot(1, "Freya", "fjordfolk")

	# Negative Control 1: Daytime blocks stargazing!
	sim.set_time(20 * AstronomyOmensSim.TICKS_PER_DAY + 13 * AstronomyOmensSim.TICKS_PER_HOUR, "clear")
	var r_day := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_hearth"})
	_check((not bool(r_day["ok"])) and String(r_day["error"]) == "daytime_blocks_stargazing",
		"A5.1 NegControl: Daytime cleanly rejects stargazing", "err=%s" % String(r_day["error"]))

	# Negative Control 2: Cloudy & Storm weather block stargazing at night!
	sim.set_time(20 * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR, "cloudy")
	var r_cloud := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_hearth"})
	sim.set_weather("storm")
	var r_storm := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_hearth"})
	_check((not bool(r_cloud["ok"])) and String(r_cloud["error"]) == "weather_blocks_stargazing" \
		and (not bool(r_storm["ok"])) and String(r_storm["error"]) == "weather_blocks_stargazing",
		"A5.2 NegControl: Cloudy & Storm weather cleanly reject nocturnal stargazing",
		"cloud=%s storm=%s" % [String(r_cloud["error"]), String(r_storm["error"])])

	# Clear Spring Night (day 20, 22:00, clear): Slot 0 & Slot 1 build independent Star Atlases!
	sim.set_weather("clear")
	var s0_c1 := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_hearth"})
	var s0_c2 := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_stag"})
	var s0_c3 := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_anvil"})
	var s0_dup := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_hearth"})
	var s0_pred := sim.submit_command(0, &"astro_predict_eclipse", {"horizon_days": 360})
	var s0_tide := sim.submit_command(0, &"astro_read_tide_table", {"days_ahead": 28})
	var s0_proc := sim.submit_command(0, &"astro_proclaim_omen", {"omen_kind": "omen_blood_moon", "settlement_id": 201})

	# Slot 1 charts ONLY the_longship
	var s1_c1 := sim.submit_command(1, &"astro_chart_constellation", {"constellation_id": "the_longship"})
	var s1_bad := sim.submit_command(1, &"astro_chart_constellation", {"constellation_id": "the_nonexistent"})

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var isolated_ok := bool(s0_c1["ok"]) and bool(s0_c2["ok"]) and bool(s0_c3["ok"]) \
		and (not bool(s0_dup["ok"])) and String(s0_dup["error"]) == "already_charted" \
		and bool(s0_pred["ok"]) and bool(s0_tide["ok"]) and bool(s0_proc["ok"]) \
		and bool(s1_c1["ok"]) and (not bool(s1_bad["ok"])) \
		and (st0["charted_constellations"] as Array).size() == 3 \
		and (st1["charted_constellations"] as Array).size() == 1 \
		and not ("the_hearth" in (st1["charted_constellations"] as Array)) \
		and not ("the_longship" in (st0["charted_constellations"] as Array)) \
		and (st0["proclaimed_omens"] as Array).size() == 1 \
		and (st1["proclaimed_omens"] as Array).is_empty() \
		and sim.slot_hash(0) != sim.slot_hash(1)
	_check(isolated_ok, "A5.3: 2-Player slot isolation verified (slot 0 vs slot 1 Star Atlas, predictions, tide table & proclamations)",
		"s0=%d charts (%s, xp=%d) vs s1=%d chart (%s, xp=%d)" % [
			(st0["charted_constellations"] as Array).size(), String(st0["astronomer_rank"]), int(st0["astronomy_xp"]),
			(st1["charted_constellations"] as Array).size(), String(st1["astronomer_rank"]), int(st1["astronomy_xp"])])

	_digest_parts.append(["a5_2p", sim.slot_hash(0), sim.slot_hash(1), int(s0_tide["spring_days"]), int(s0_tide["neap_days"])])


# ===================================================================== Gate A6: SaveGame Format-3 .rlmsav $i64 Round-Trip & Tamper

func _gate_a6_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate A6] SaveGame Format-3 .rlmsav Lossless $i64 Persistence & Tamper Rejection")
	var sim := AstronomyOmensSim.new(WORLD_SEED, 20 * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR, "clear")
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.register_slot(0, "Aldric", "hearthfolk")
	sim.register_slot(1, "Freya", "fjordfolk")

	var c0 := sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_crown"})
	var c1 := sim.submit_command(1, &"astro_chart_constellation", {"constellation_id": "the_serpent"})
	var p0 := sim.submit_command(0, &"astro_predict_eclipse", {"horizon_days": 360})
	var pr0 := sim.submit_command(0, &"astro_proclaim_omen", {"omen_kind": "omen_comet", "settlement_id": 77})
	var bm_day := int((sim.scan_celestial_events(0, 360)["blood_moons"][0] as Dictionary)["total_days"])
	var em := sim.emit_omen_notices(77, [0, 1], bm_day * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR)

	var chart_id_0 := int(c0["chart_id"])
	var pred_id_0 := int(p0["prediction_id"])
	var proc_id_0 := int(pr0["proclamation_id"])
	var omen_id_0 := int((em["emitted"][0] as Dictionary)["omen_id"])
	var orig_hash := sim.state_hash()

	# 1. Direct export_state_dict -> import_state_dict + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_direct := AstronomyOmensSim.new(1, 0, "clear")
	var imp_ok := sim_direct.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = int(tampered["current_tick"]) + 999
	var imp_bad := AstronomyOmensSim.new(1, 0, "clear").import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_direct.state_hash() == orig_hash \
		and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"A6.1: export_state_dict / import_state_dict lossless & rejects tampered checksum",
		"hash=%s tamper_err=%s" % [orig_hash.substr(0, 16), String(imp_bad["error"])])

	# 2. SaveGame Format-3 .rlmsav envelope pack -> disk write -> binary $i64 check -> unpack -> tamper checks
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res["bytes"]
	var save_path := "user://astronomy_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var unp := AstronomyOmensSim.unpack_format3_envelope(disk_bytes)
	var sim_rt: AstronomyOmensSim = unp.get("sim", null)

	var rt_chart_id := int(((sim_rt.get_slot_state(0)["star_atlas"] as Dictionary)["the_crown"] as Dictionary)["chart_id"]) if sim_rt != null else 0
	var rt_pred_id := int((sim_rt.get_slot_state(0)["eclipse_predictions"][0] as Dictionary)["prediction_id"]) if sim_rt != null else 0
	var rt_proc_id := int((sim_rt.get_slot_state(0)["proclaimed_omens"] as Array)[0]) if sim_rt != null else 0
	var rt_omen_id := int((sim_rt.omen_log[0] as Dictionary)["omen_id"]) if sim_rt != null else 0
	var i64_exact := sim_rt != null \
		and sim_rt.world_seed == WORLD_SEED \
		and rt_chart_id == chart_id_0 \
		and rt_pred_id == pred_id_0 \
		and rt_proc_id == proc_id_0 \
		and rt_omen_id == omen_id_0 \
		and sim_rt.state_hash() == orig_hash \
		and bool(c1["ok"])

	# Corrupt Magic & Corrupt CRC negative controls
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := AstronomyOmensSim.unpack_format3_envelope(bad_magic)
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := AstronomyOmensSim.unpack_format3_envelope(bad_crc)

	_check(bool(env_res["ok"]) and found_i64 and bool(unp["ok"]) and i64_exact \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"A6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic & bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["a6_format3", orig_hash, env_bytes.size(),
		RealmRng.to_hex64(chart_id_0), RealmRng.to_hex64(omen_id_0), RealmRng.to_hex64(proc_id_0)])


# ===================================================================== Gate A7: Static Hygiene Lint

func _gate_a7_static_hygiene_scan() -> void:
	print("\n[Gate A7] Static Hygiene Scan Across game/world/astronomy/**")
	var files := _list_gd_files("res://world/astronomy")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])
			if rx_tdf.search(code_part) != null:
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"A7.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ===================================================================== Shared Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var cur := q[head]
		head += 1
		var rem := cur
		var cy := rem / stride_y
		rem -= cy * stride_y
		var cz := rem / stride_z
		var cx := rem - cz * stride_z

		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
