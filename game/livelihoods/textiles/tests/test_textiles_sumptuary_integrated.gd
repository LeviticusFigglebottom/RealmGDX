extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Medieval Silk Sericulture,
## Woad & Madder Dye-Vats, Heraldic Tapestry Looms & Sumptuary Dress Laws
## natively inside `game/livelihoods/textiles/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/textiles/tests/test_textiles_sumptuary_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9393939393939393  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL SILK SERICULTURE, DYE-VATS, HERALDIC TAPESTRIES & SUMPTUARY LAWS GATE SUITE ===")

	TextileSumptuarySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_botany_dyes_and_alum_mordant()
	_gate_g3_weather_mattersim_sericulture_and_dye_vats()
	_gate_g4_heraldry_tapestries_manor_prestige_and_sumptuary_law()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== TEXTILES, SERICULTURE & SUMPTUARY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 127) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_trial_sim(seed_val: int) -> TrialSim:
	var ccd := CcData.new()
	ccd.load_all()
	return TrialSim.new(ccd, seed_val)


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Textile Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Textile CommandOps & 4 Medieval Textile/Dye Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in TextileSumptuarySim.TEXTILE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"textile_steep_dye_vat", {"hall_id": 1})
	_check(cmds_ok and TextileSumptuarySim.TEXTILE_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Textile/Sumptuary CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [TextileSumptuarySim.TEXTILE_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var arms_rot_ok := true

	for i in TextileLoomVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = TextileLoomVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := TextileLoomVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7300 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], TextileLoomVoxelBuilder.GROUND_PAD_DEPTH)
			var res := TextileLoomVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 \
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness_min"]) < 0.85 \
					or float(pa["cloth_metallic"]) != 0.0:
				cloth_all_ok = false
			var arm_val := HeraldryGenerator.validate_arms(res.get("arms", {}))
			if not bool(arm_val.get("rule_of_tincture_ok", false)):
				arms_rot_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := TextileLoomVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7300 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], TextileLoomVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := TextileLoomVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], TextileLoomVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := TextileLoomVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-35s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 textile/dye builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := TextileLoomVoxelBuilder.plan_for({"assembly_id": &"velvet_drapers_sumptuary_hall", "seed": 7399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], TextileLoomVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := TextileLoomVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var tyrian_id: int = pal.groups[&"cloth_tyrian"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 26, nc_o.y + 70, nc_o.z + 94, tyrian_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 32, tyrian_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[tyrian_id] as Array)[1] = 0.50
	var cloth_neg := TextileLoomVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying cloth_tyrian violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Cloth-Halls, 5 Botanical Dyes & Alum Mordant Guard

func _gate_g2_chronicle_botany_dyes_and_alum_mordant() -> void:
	print("\n[Gate G2] Live Chronicle Cloth-Halls, 5 Botanical Dyes (HerbalismSim) & Alum Mordant Colorfastness vs Fugitive Rejection")
	var ch := _make_live_chronicle(127)
	var hsim := HerbalismSim.new(WORLD_SEED + 3, 720, true)
	var w_spring := WeatherClimateSim.new(9311, "temperate_meadow", 720, true)
	w_spring.set_weather_override("clear", "Spring", 12, 70, 180, 195, 0, 800, 0)
	var nf := NoticeFeed.new(true)

	var sim := TextileSumptuarySim.new(WORLD_SEED, 2880, 114)
	sim.attach_herbalism_sim(hsim)
	sim.attach_weather_sim(w_spring)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch, hsim)

	var hids := sim.list_cloth_hall_ids()
	var coastal_id := 0
	var inland_id := 0
	for hid: int in hids:
		var h := sim.get_cloth_hall(hid)
		if bool(h["coastal_murex"]) and coastal_id == 0:
			coastal_id = hid
		elif (not bool(h["coastal_murex"])) and inland_id == 0:
			inland_id = hid

	var all_realms_rot := sim.chronicle_realms.size() >= 1
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_realms_rot = false

	_check(bool(b_res["ok"]) and hids.size() >= 3 and coastal_id != 0 and inland_id != 0 and all_realms_rot,
		"G2.1: Live Chronicle bound across cloth-hall & coastal murex silk-port cities with 100% Rule-of-Tincture realm arms",
		"halls=%d realms=%d coastal_ok=%s rot=%s" % [hids.size(), sim.chronicle_realms.size(), str(coastal_id != 0), str(all_realms_rot)])

	sim.join_slot(0, 81001, "Master Draper Eleanor", 4000, "hearthfolk")
	sim.join_slot(1, 81002, "Corner-Cutter Wat", 2500, "clanfolk")

	# Harvest ALL 5 regional botanical dyes (including coastal rare `tyrian_murex` -> `tyrian_purple`!)
	var all_five_ok := true
	var dyes_req := ["woad_azure", "madder_scarlet", "weld_gold", "walnut_russet", "tyrian_murex"]
	for raw_d: String in dyes_req:
		var hr := sim.submit_command(0, &"textile_harvest_dye_botanical", {
			"hall_id": coastal_id,
			"dye_id": raw_d,
			"botanical_units": 3,
		})
		if not bool(hr.get("ok", false)) or int(hr.get("herbal_species_count", 0)) < 1:
			all_five_ok = false
	var inland_murex := sim.submit_command(0, &"textile_harvest_dye_botanical", {
		"hall_id": inland_id,
		"dye_id": "tyrian_murex",
		"botanical_units": 2,
	})
	_check(all_five_ok and (not bool(inland_murex["ok"])) and String(inland_murex.get("error", "")) == "murex_requires_coastal_port",
		"G2.2: All 5 botanical dyes harvested via live HerbalismSim (including coastal tyrian_murex) & inland port rejects murex",
		"inland_err=%s" % String(inland_murex.get("error", "")))

	# Alum-mordanted copper dye-vat steeping across all 5 colors -> colorfastness >= 9200 bp!
	var min_mordant_bp := 99999
	var all_cert := true
	for did: String in TextileSumptuarySim.DYE_ORDER:
		var vr := sim.submit_command(0, &"textile_steep_dye_vat", {
			"hall_id": coastal_id,
			"dye_id": did,
			"cloth_bolts": 2,
			"use_alum_mordant": true,
			"simmer_stoked": true,
		})
		if not bool(vr.get("ok", false)) or not bool(vr.get("guild_certified", false)):
			all_cert = false
		min_mordant_bp = mini(min_mordant_bp, int(vr.get("colorfastness_bp", 0)))

	_check(all_cert and min_mordant_bp >= TextileSumptuarySim.MORDANT_COLORFAST_MIN_BP,
		"G2.3: Alum mordant locks guild-grade colorfastness >= 9200 bp across all 5 botanical dyes",
		"min_fastness=%d bp" % min_mordant_bp)

	# Slot 1 skips alum mordant -> `dye_faded_fugitive` Drapers' Guild rejection + NoticeFeed alert!
	sim.submit_command(1, &"textile_harvest_dye_botanical", {"hall_id": coastal_id, "dye_id": "madder_scarlet", "botanical_units": 3})
	var fug := sim.submit_command(1, &"textile_steep_dye_vat", {
		"hall_id": coastal_id,
		"dye_id": "madder_scarlet",
		"cloth_bolts": 2,
		"use_alum_mordant": false,
		"simmer_stoked": true,
	})
	var s1_st := sim.get_slot_state(1)
	var s1_toasts := nf.get_toasts(1)
	var has_fug_toast := false
	for tv in s1_toasts:
		if String((tv as Dictionary).get("text", "")).contains("dye_faded_fugitive"):
			has_fug_toast = true

	_check((not bool(fug["ok"])) and String(fug.get("error", "")) == "dye_faded_fugitive" \
			and bool(fug.get("guild_rejected", false)) \
			and int(fug.get("colorfastness_bp", 9999)) <= TextileSumptuarySim.FUGITIVE_COLORFAST_MAX_BP \
			and int((s1_st["dyed_bolt_stock"] as Dictionary)["madder_scarlet"]) == 0 \
			and int(s1_st["fugitive_rejections"]) == 1 and has_fug_toast,
		"G2.4: Skipping alum mordant triggers dye_faded_fugitive Drapers' Guild rejection (0 bolts certified & NoticeFeed alert)",
		"fastness=%d bp rejections=%d" % [int(fug.get("colorfastness_bp", 0)), int(s1_st["fugitive_rejections"])])

	_digest_parts.append(["g2_botany_alum", min_mordant_bp, int(fug.get("colorfastness_bp", 0)), sim.state_hash()])


# ===================================================================== Gate G3: WeatherClimateSim + MatterSim Sericulture & Dye-Vat Thermal Physics

func _gate_g3_weather_mattersim_sericulture_and_dye_vats() -> void:
	print("\n[Gate G3] Live WeatherClimateSim + C++ MatterSim Mulberry Sericulture (Warm vs Frost Kill) & Copper Dye-Vat Simmer")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var sim := TextileSumptuarySim.new(WORLD_SEED + 17, 4320, 115)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	var hall0 := sim.list_cloth_hall_ids()[0]

	sim.join_slot(0, 82001, "Silk-Mistress Clara", 3200, "hearthfolk")
	sim.join_slot(1, 82002, "Negligent Rearer Gib", 2200, "clanfolk")

	# Live WeatherClimateSim freezing winter snowstorm (-6.0°C = -60 dc in arg 6 `p_temp_dc`!)
	var w_winter := WeatherClimateSim.new(9322, "alpine", 720, true)
	w_winter.set_weather_override("snow", "Winter", 18, 140, 310, -60, 5200, 120, 0)

	# 1. Heated sheltered silk-rearing cottage keeps bamboo trays in 22..28°C despite outdoor -6.0°C Winter -> Prized raw silk!
	var warm_s := sim.submit_command(0, &"textile_rear_silkworms", {
		"hall_id": hall0,
		"trays_count": 4,
		"brazier_heated": true,
		"mulberry_baskets": 4,
		"sheltered": true,
	}, null, w_winter)
	var warm_probe: Dictionary = warm_s.get("matter_probe", {})
	_check(bool(warm_s["ok"]) and (not bool(warm_s["silkworm_frost_kill"])) \
			and int(warm_s["tray_temp_dc"]) >= TextileSumptuarySim.SILKWORM_WARM_MIN_DC \
			and int(warm_s["tray_temp_dc"]) <= TextileSumptuarySim.SILKWORM_OPTIMAL_MAX_DC \
			and int(warm_s["raw_silk_hanks"]) >= 12 and int(warm_s["cocoons_harvested"]) >= 40 \
			and (warm_probe.get("thermal_curve_dc", []) as Array).size() == 10,
		"G3.1: Sheltered brazier-heated silkworm cottage holds live MatterSim trays at 22..28°C in -6°C Winter & reels prized raw silk",
		"tray=%d.%d°C hanks=%d cocoons=%d q=%d" % [
			int(warm_s["tray_temp_dc"]) / 10, absi(int(warm_s["tray_temp_dc"]) % 10),
			int(warm_s["raw_silk_hanks"]), int(warm_s["cocoons_harvested"]), int(warm_s["silk_quality"])])

	# 2. Unheated silkworm trays in -6.0°C Winter drop < 5.0°C in live MatterSim -> `silkworm_frost_kill` (0 yield)!
	var cold_s := sim.submit_command(1, &"textile_rear_silkworms", {
		"hall_id": hall0,
		"trays_count": 4,
		"brazier_heated": false,
		"mulberry_baskets": 4,
		"sheltered": true,
	}, null, w_winter)
	var s1_after := sim.get_slot_state(1)
	var has_frost_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("SILKWORM FROST KILL"):
			has_frost_toast = true

	_check((not bool(cold_s["ok"])) and String(cold_s.get("error", "")) == "silkworm_frost_kill" \
			and bool(cold_s["silkworm_frost_kill"]) \
			and int(cold_s["tray_temp_dc"]) < TextileSumptuarySim.SILKWORM_FROST_KILL_DC \
			and int(cold_s["raw_silk_hanks"]) == 0 and int(s1_after["raw_silk_hanks"]) == 0 \
			and int(s1_after["frost_kill_incidents"]) == 1 and has_frost_toast,
		"G3.2: Unheated winter silkworm trays drop < 5.0°C in live MatterSim -> silkworm_frost_kill (0 silk yield & alert)",
		"tray=%d.%d°C frost_incidents=%d" % [
			int(cold_s["tray_temp_dc"]) / 10, absi(int(cold_s["tray_temp_dc"]) % 10),
			int(s1_after["frost_kill_incidents"])])

	# 3. Controlled copper dye-vat simmer (>= 75.0°C in live MatterSim) sets madder scarlet cleanly!
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "madder_scarlet", "botanical_units": 4})
	var hot_vat := sim.submit_command(0, &"textile_steep_dye_vat", {
		"hall_id": hall0,
		"dye_id": "madder_scarlet",
		"cloth_bolts": 2,
		"use_alum_mordant": true,
		"simmer_stoked": true,
	})
	_check(bool(hot_vat["ok"]) and int(hot_vat["bath_temp_dc"]) >= TextileSumptuarySim.DYE_VAT_SIMMER_MIN_DC \
			and int(hot_vat["colorfastness_bp"]) >= TextileSumptuarySim.MORDANT_COLORFAST_MIN_BP,
		"G3.3: Live C++ MatterSim stoked copper dye-vat holds >= 75.0°C controlled simmer & sets vivid alum-mordanted madder scarlet",
		"bath=%d.%d°C fastness=%d bp" % [
			int(hot_vat["bath_temp_dc"]) / 10, absi(int(hot_vat["bath_temp_dc"]) % 10), int(hot_vat["colorfastness_bp"])])

	# 4. Unstoked cold copper dye-vat stays < 75.0°C in live MatterSim -> rejected (`dye_vat_too_cold`)!
	var cold_vat := sim.submit_command(0, &"textile_steep_dye_vat", {
		"hall_id": hall0,
		"dye_id": "madder_scarlet",
		"cloth_bolts": 1,
		"use_alum_mordant": true,
		"simmer_stoked": false,
	})
	_check((not bool(cold_vat["ok"])) and String(cold_vat.get("error", "")) == "dye_vat_too_cold" \
			and int(cold_vat["bath_temp_dc"]) < TextileSumptuarySim.DYE_VAT_SIMMER_MIN_DC,
		"G3.4: Unstoked cold copper dye-vat stays < 75.0°C in live MatterSim & cleanly rejects (dye_vat_too_cold)",
		"bath=%d.%d°C" % [int(cold_vat["bath_temp_dc"]) / 10, absi(int(cold_vat["bath_temp_dc"]) % 10)])

	_digest_parts.append(["g3_mattersim", int(warm_s["tray_temp_dc"]), int(cold_s["tray_temp_dc"]), int(hot_vat["bath_temp_dc"]), int(cold_vat["bath_temp_dc"])])


# ===================================================================== Gate G4: Heraldic Great-Tapestry, Imperial Velvet, Manor Prestige & Sumptuary Dress Laws

func _gate_g4_heraldry_tapestries_manor_prestige_and_sumptuary_law() -> void:
	print("\n[Gate G4] Live HeraldryGenerator Great-Tapestries, $i64 Imperial Tyrian Velvet, ManorEstateSim Prestige & Sumptuary Laws")
	var ch := _make_live_chronicle(127)
	var hsim := HerbalismSim.new(WORLD_SEED + 29, 720, true)
	var w_spring := WeatherClimateSim.new(9331, "temperate_meadow", 720, true)
	w_spring.set_weather_override("clear", "Spring", 14, 65, 190, 210, 0, 800, 0)
	var tsim := _make_trial_sim(WORLD_SEED + 31)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, WORLD_SEED + 33, 115, 5760)
	ledger.join_player(0, 83001, "Lady Beatrice of Loomhaven", "Loomhaven", "imperial", 5000)
	ledger.join_player(1, 83002, "Commoner Hob", "Loomhaven", "hearthfolk", 2500)

	# Attach live ManorEstateSim for real Great-Tapestry heirloom prestige!
	var manor := ManorEstateSim.new(WORLD_SEED + 35, 5760, 115)
	manor.bind_chronicle(ch)
	manor.join_slot(0, 83001, "Lady Beatrice of Loomhaven", 4000, "imperial")
	var deed := manor.purchase_deed(0, "hilltop_lord_manor", 0)
	var estate_id := int(deed.get("estate_id", 0))
	var prestige_before := int(manor.get_estate(estate_id).get("prestige_score", 0))

	var sim := TextileSumptuarySim.new(WORLD_SEED + 37, 5760, 115)
	sim.attach_herbalism_sim(hsim)
	sim.attach_weather_sim(w_spring)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_manor_sim(manor)
	sim.bind_chronicle(ch, hsim)

	var hall0 := sim.list_cloth_hall_ids()[0]
	sim.join_slot(0, 83001, "Lady Beatrice of Loomhaven", 5000, "imperial")
	sim.join_slot(1, 83002, "Commoner Hob", 2500, "hearthfolk")

	# Slot 0: Rear warm silk, harvest & mordant woad + madder + coastal Tyrian Murex -> Imperial Tyrian Velvet Bolt ($i64) + Great-Tapestry ($i64)!
	sim.submit_command(0, &"textile_rear_silkworms", {"hall_id": hall0, "trays_count": 4, "brazier_heated": true, "mulberry_baskets": 4})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "woad_azure", "botanical_units": 3})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "madder_scarlet", "botanical_units": 3})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "tyrian_murex", "botanical_units": 3})
	sim.submit_command(0, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "woad_azure", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true})
	sim.submit_command(0, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "madder_scarlet", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true})
	var vel0 := sim.submit_command(0, &"textile_steep_dye_vat", {
		"hall_id": hall0, "dye_id": "tyrian_purple", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true,
	})
	var tap0 := sim.submit_command(0, &"textile_weave_heraldic_tapestry", {
		"hall_id": hall0, "realm_index": 0, "silk_hanks": 4, "dyed_bolts": 3,
	})

	var vel_iid := int(vel0.get("ledger_item_id", 0))
	var tap_iid := int(tap0.get("ledger_item_id", 0))
	var vel_itm: ItemModel = ledger.get_item(0, vel_iid)
	var tap_itm: ItemModel = ledger.get_item(0, tap_iid)
	var tap_rot := bool(tap0.get("rule_of_tincture_ok", false))

	_check(bool(vel0["ok"]) and bool(vel0["velvet_promoted"]) and vel_itm != null and vel_itm.promoted \
			and int(vel0["velvet_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and bool(tap0["ok"]) and bool(tap0["promoted"]) and tap_itm != null and tap_itm.promoted \
			and int(tap0["tapestry_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and tap_rot and String(tap0.get("blazon", "")) != "",
		"G4.1: Minted promoted $i64 Imperial Tyrian Velvet Bolt & 100% Rule-of-Tincture Woven Heraldic Great-Tapestry in ItemLedger",
		"blazon='%s' tap_q=%d vel_fast=%d bp" % [String(tap0.get("blazon", "")), int(tap0["quality"]), int(vel0["colorfastness_bp"])])

	# Mount the promoted $i64 Woven Heraldic Great-Tapestry directly onto the live ManorEstateSim wall rack!
	var m_res := sim.mount_tapestry_in_manor(0, int(tap0["tapestry_id"]), estate_id, "great_hall_tapestry_wall", manor, ledger)
	var prestige_after := int(manor.get_estate(estate_id).get("prestige_score", 0))
	_check(bool(m_res["ok"]) and int(m_res["prestige_bonus"]) >= 75 and prestige_after > prestige_before \
			and ledger.get_item(0, tap_iid) == null,
		"G4.2: Woven Heraldic Great-Tapestry mounted in live ManorEstateSim great hall (+%d real Manor prestige!)" % int(m_res.get("prestige_bonus", 0)),
		"estate_prestige=%d->%d" % [prestige_before, prestige_after])

	# 3. Licensed Noble Patent Bearer (Slot 0) parades Imperial Tyrian Velvet -> +1200 bp Court Prestige & 0 fines!
	var pat0 := sim.grant_sumptuary_patent(0, hall0, "noble_patent", ledger)
	var par0 := sim.submit_command(0, &"textile_parade_sumptuary_attire", {
		"hall_id": hall0,
		"attire_id": "imperial_tyrian_velvet",
		"garment_item_id": vel_iid,
	})
	_check(bool(pat0["ok"]) and int(pat0["patent_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and bool(par0["ok"]) and (not bool(par0["sumptuary_violation"])) \
			and int(par0["court_prestige_delta_bp"]) == TextileSumptuarySim.SUMPTUARY_PRESTIGE_BOOST_BP \
			and ledger.get_item(0, vel_iid) != null,
		"G4.3: Noble Patent bearer parading Imperial Tyrian Velvet gains +1200 bp Court Prestige (0 fines, garment kept)",
		"prestige=+%d bp manor_delta=+%d" % [int(par0["court_prestige_delta_bp"]), int(par0["manor_prestige_delta"])])

	# 4. Unlicensed Commoner (Slot 1) obtains Tyrian velvet & parades without Patent -> `sumptuary_law_fine` + TrialSim citation + GARMENT SEIZURE!
	sim.submit_command(1, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "tyrian_murex", "botanical_units": 2})
	var vel1 := sim.submit_command(1, &"textile_steep_dye_vat", {
		"hall_id": hall0, "dye_id": "tyrian_purple", "cloth_bolts": 1, "use_alum_mordant": true, "simmer_stoked": true,
	})
	var vel1_iid := int(vel1.get("ledger_item_id", 0))
	var coin_s1_before := int(sim.get_slot_state(1)["coin_cp"])
	var par1 := sim.submit_command(1, &"textile_parade_sumptuary_attire", {
		"hall_id": hall0,
		"attire_id": "imperial_tyrian_velvet",
		"garment_item_id": vel1_iid,
	})
	var trial_s1 := tsim.get_slot_status(1)
	var has_seizure_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("SUMPTUARY LAW PROCLAMATION"):
			has_seizure_toast = true

	_check((not bool(par1["ok"])) and String(par1.get("error", "")) == "sumptuary_law_fine" \
			and bool(par1["sumptuary_violation"]) and bool(par1["garment_seized"]) and bool(par1["seized_from_ledger"]) \
			and ledger.get_item(1, vel1_iid) == null \
			and int(sim.get_slot_state(1)["coin_cp"]) == coin_s1_before - TextileSumptuarySim.SUMPTUARY_FINE_CP \
			and int(trial_s1["active_crime_count"]) >= 1 and bool(trial_s1["wanted"]) and has_seizure_toast,
		"G4.4: Unlicensed commoner parading Imperial Tyrian Velvet triggers sumptuary_law_fine (TrialSim citation, fine, garment seizure & NoticeFeed edict)",
		"fine=%d cp seized_from_ledger=%s trial_crimes=%d" % [
			int(par1["fine_cp"]), str(par1["seized_from_ledger"]), int(trial_s1["active_crime_count"])])

	# 5. Exact Zero-Drift Accounting Conservation!
	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["crown_treasury_cp"]) > 0,
		"G4.5: Exact copper-pence accounting conservation across all slots, Crown Treasury & Vendor Sinks (0 cp drift)",
		"treasury=%d cp vendor=%d cp gross=%d cp drift=%d cp" % [
			int(acct["crown_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g4_heraldry_sumptuary", String(tap0["arms_hash"]), int(par0["court_prestige_total_bp"]), int(par1["fine_cp"]), int(acct["crown_treasury_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Draper vs Slot 1 Sumptuary Offender — ZERO Bleed)")
	var ch := _make_live_chronicle(127)
	var hsim := HerbalismSim.new(WORLD_SEED + 41, 720, true)
	var w_winter := WeatherClimateSim.new(9341, "alpine", 720, true)
	w_winter.set_weather_override("snow", "Winter", 18, 145, 300, -65, 5000, 110, 0)
	var tsim := _make_trial_sim(WORLD_SEED + 43)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, WORLD_SEED + 45, 116, 7200)
	ledger.join_player(0, 84001, "Master Draper Isolde", "Loomhaven", "imperial", 5000)
	ledger.join_player(1, 84002, "Corner-Cutter Simkin", "Loomhaven", "hearthfolk", 2500)

	var sim := TextileSumptuarySim.new(WORLD_SEED + 47, 7200, 116)
	sim.attach_herbalism_sim(hsim)
	sim.attach_weather_sim(w_winter)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch, hsim)

	var hall0 := sim.list_cloth_hall_ids()[0]
	sim.join_slot(0, 84001, "Master Draper Isolde", 5000, "imperial")
	sim.join_slot(1, 84002, "Corner-Cutter Simkin", 2500, "hearthfolk")

	# Slot 0: Master Draper (Noble Patent + Heated Silkworms + Alum Mordant + Heraldic Great-Tapestry + Licensed Imperial Velvet)
	sim.grant_sumptuary_patent(0, hall0, "noble_patent", ledger)
	sim.submit_command(0, &"textile_rear_silkworms", {"hall_id": hall0, "trays_count": 4, "brazier_heated": true, "mulberry_baskets": 4})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "madder_scarlet", "botanical_units": 3})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "tyrian_murex", "botanical_units": 3})
	sim.submit_command(0, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "madder_scarlet", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true})
	var s0_vel := sim.submit_command(0, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "tyrian_purple", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true})
	var s0_tap := sim.submit_command(0, &"textile_weave_heraldic_tapestry", {"hall_id": hall0, "realm_index": 0, "silk_hanks": 4, "dyed_bolts": 3})
	sim.submit_command(0, &"textile_parade_sumptuary_attire", {"hall_id": hall0, "attire_id": "imperial_tyrian_velvet", "garment_item_id": int(s0_vel["ledger_item_id"])})

	var s0_before := sim.get_slot_state(0)
	var s0_toasts_before := nf.get_toasts(0).size()

	# Slot 1: Corner-Cutting Commoner commits ALL 3 mistakes: skips alum (`dye_faded_fugitive`), freezes silkworms (`silkworm_frost_kill`), flaunts unlicensed Ermine/Tyrian (`sumptuary_law_fine`)!
	sim.submit_command(1, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "woad_azure", "botanical_units": 2})
	var s1_fug := sim.submit_command(1, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "woad_azure", "cloth_bolts": 2, "use_alum_mordant": false, "simmer_stoked": true})
	var s1_frz := sim.submit_command(1, &"textile_rear_silkworms", {"hall_id": hall0, "trays_count": 3, "brazier_heated": false, "mulberry_baskets": 3})
	var s1_sump := sim.submit_command(1, &"textile_parade_sumptuary_attire", {"hall_id": hall0, "attire_id": "ermine_trimmed_velvet", "garment_item_id": 0})

	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var tr0 := tsim.get_slot_status(0)
	var tr1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()

	var iso_ok := String(s1_fug.get("error", "")) == "dye_faded_fugitive" \
		and String(s1_frz.get("error", "")) == "silkworm_frost_kill" \
		and String(s1_sump.get("error", "")) == "sumptuary_law_fine" \
		and int(s0_after["coin_cp"]) == int(s0_before["coin_cp"]) \
		and int(s0_after["fugitive_rejections"]) == 0 \
		and int(s0_after["frost_kill_incidents"]) == 0 \
		and int(s0_after["sumptuary_citations"]) == 0 \
		and int(s0_after["garments_seized_count"]) == 0 \
		and int(s0_after["court_prestige_bp"]) == TextileSumptuarySim.SUMPTUARY_PRESTIGE_BOOST_BP \
		and int(tr0["active_crime_count"]) == 0 and (not bool(tr0["wanted"])) \
		and nf.get_toasts(0).size() == s0_toasts_before \
		and int(s1_after["fugitive_rejections"]) == 1 \
		and int(s1_after["frost_kill_incidents"]) == 1 \
		and int(s1_after["sumptuary_citations"]) == 1 \
		and int(s1_after["garments_seized_count"]) == 1 \
		and int(tr1["active_crime_count"]) >= 1 and bool(tr1["wanted"]) \
		and bool(acct["ok"]) and int(acct["drift_cp"]) == 0
	_check(iso_ok,
		"G5.1: Slot 1 fugitive rejection, silkworm frost kill & sumptuary fine/seizure have ZERO bleed into Slot 0 (0 cp drift)",
		"s0_coin=%d s0_fines=0 s1_citations=%d s1_seized=%d" % [
			int(s0_after["coin_cp"]), int(s1_after["sumptuary_citations"]), int(s1_after["garments_seized_count"])])

	var s0_vel_iid := int(s0_vel["ledger_item_id"])
	var s0_tap_iid := int(s0_tap["ledger_item_id"])
	_check(ledger.get_item(0, s0_vel_iid) != null and ledger.get_item(0, s0_tap_iid) != null \
			and ledger.get_item(1, s0_vel_iid) == null and ledger.get_item(1, s0_tap_iid) == null,
		"G5.2: Slot 0 promoted $i64 Imperial Tyrian Velvet & Heraldic Great-Tapestry strictly isolated from Slot 1 ItemLedger",
		"s0_items=%d s1_items=%d" % [ledger.list_items(0).size(), ledger.list_items(1).size()])

	_digest_parts.append(["g5_2p_iso", sim.state_hash(), int(s0_after["coin_cp"]), int(s1_after["coin_cp"])])


# ===================================================================== Gate G6: Lossless $i64 SaveGame Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var hsim := HerbalismSim.new(WORLD_SEED + 61, 720, true)
	var sim := TextileSumptuarySim.new(WORLD_SEED + 63, 8640, 118)
	var ledger := ItemLedger.new(null, WORLD_SEED + 63, 118, 8640)
	ledger.join_player(0, 85001, "Guildmistress Margot", "Loomhaven", "imperial", 5000)
	ledger.join_player(1, 85002, "Offender Piers", "Loomhaven", "hearthfolk", 2000)
	sim.attach_herbalism_sim(hsim)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch, hsim)

	var hall0 := sim.list_cloth_hall_ids()[0]
	sim.join_slot(0, 85001, "Guildmistress Margot", 5000, "imperial")
	sim.join_slot(1, 85002, "Offender Piers", 2000, "hearthfolk")

	sim.grant_sumptuary_patent(0, hall0, "guild_master_charter", ledger)
	sim.submit_command(0, &"textile_rear_silkworms", {"hall_id": hall0, "trays_count": 4, "brazier_heated": true, "mulberry_baskets": 4})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "woad_azure", "botanical_units": 3})
	sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "tyrian_murex", "botanical_units": 3})
	sim.submit_command(0, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "woad_azure", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true})
	var vel_res := sim.submit_command(0, &"textile_steep_dye_vat", {"hall_id": hall0, "dye_id": "tyrian_purple", "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true})
	var tap_res := sim.submit_command(0, &"textile_weave_heraldic_tapestry", {"hall_id": hall0, "realm_index": 0, "silk_hanks": 4, "dyed_bolts": 3})
	sim.submit_command(1, &"textile_parade_sumptuary_attire", {"hall_id": hall0, "attire_id": "imperial_tyrian_velvet", "garment_item_id": 0})

	var orig_hash := sim.state_hash()
	var tap_id := int(tap_res["tapestry_id"])
	var vel_iid := int(vel_res["ledger_item_id"])
	var tap_iid := int(tap_res["ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := TextileSumptuarySim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 63 \
			and sim_json.tapestry_ledger.has(tap_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "textiles_sumptuary_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_textiles_sumptuary_test.rlmsav")
	if tmp_path == "realmgdx_textiles_sumptuary_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://textiles_sumptuary_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 63, 118, 8640)
	var unp := TextileSumptuarySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: TextileSumptuarySim = unp.get("sim", null)
	var vel_rt: ItemModel = restored_ledger.get_item(0, vel_iid)
	var tap_rt: ItemModel = restored_ledger.get_item(0, tap_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := TextileSumptuarySim.unpack_format3_envelope(bad_magic)
	var r_bc := TextileSumptuarySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and vel_rt != null and vel_rt.item_id == vel_iid and vel_rt.promoted \
		and tap_rt != null and tap_rt.item_id == tap_iid and tap_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/textiles/**!
	var files := _list_gd_files("res://livelihoods/textiles")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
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
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(vel_iid),
		RealmRng.to_hex64(tap_iid),
	])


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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": surfs > 0, "surfaces": surfs, "chunks": chunks.size()}
