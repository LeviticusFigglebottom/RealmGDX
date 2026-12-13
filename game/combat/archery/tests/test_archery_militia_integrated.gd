extends SceneTree
## Integrated Headless 27-Gate Suite for Shire Archery Butts, Seasoned Yew Bowyers,
## Goose-Feather Fletchers, Popinjay Crossbow Guilds & Sunday Militia Law
## (`game/combat/archery/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://combat/archery/tests/test_archery_militia_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8484848484848484  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 143) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX SHIRE ARCHERY BUTTS, YEW BOWYERS, POPINJAY GUILDS & SUNDAY MILITIA LAW GATE SUITE ===")

	ArcheryMilitiaSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_forestry_yew_warbow_and_green_snap()
	_gate_g3_weather_ballistics_wet_string_armour_and_fauna()
	_gate_g4_sunday_archery_law_and_popinjay_shoot()
	_gate_g5_strict_2p_coop_isolation_and_zero_drift()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== SHIRE ARCHERY & MILITIA GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Archery/Fletcher Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ArcheryMilitiaSim.ARCHERY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"archery_craft_bow_and_sheaf", {"shire_id": 1, "weapon_kind": "warbow_120lb_yew"})
	var bad_type := CommandOps.check_args(&"archery_harvest_and_season_yew", {"shire_id": "bad_int", "wood_grade": "alpine_yew", "seasoning_months": 24})
	_check(cmds_ok and ArcheryMilitiaSim.ARCHERY_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Archery CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [ArcheryMilitiaSim.ARCHERY_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	var arms_shire := HeraldryGenerator.generate_arms(WORLD_SEED, 811, "hearthfolk", {
		"division": "chevron", "field_primary": "vert", "field_secondary": "or",
		"charge": "stag", "charge_tincture": "argent", "entity_name": "Shire Yeomen of Oakhaven",
	})
	var arms_guild := HeraldryGenerator.generate_arms(WORLD_SEED, 812, "imperial", {
		"division": "cross", "field_primary": "gules", "field_secondary": "argent",
		"charge": "crown", "charge_tincture": "azure", "entity_name": "Free-City Crossbow Brotherhood",
	})
	var arms_border := HeraldryGenerator.generate_arms(WORLD_SEED, 813, "hearthfolk", {
		"division": "quarterly", "field_primary": "azure", "field_secondary": "or",
		"charge": "tower", "charge_tincture": "gules", "entity_name": "Marcher Border Wardens",
	})

	for i in ArcheryButtsVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = ArcheryButtsVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := ArcheryButtsVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 8401 + i * 37,
				"facing": fac,
				"arms": arms_shire,
				"arms_guild": arms_guild,
				"arms_border": arms_border,
			})
			var pad := _make_padded_volume(plan["lot_size"], ArcheryButtsVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ArcheryButtsVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		var p_a := ArcheryButtsVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 8401 + i * 37,
			"arms": arms_shire, "arms_guild": arms_guild, "arms_border": arms_border,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], ArcheryButtsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ArcheryButtsVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ArcheryButtsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ArcheryButtsVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := ArcheryButtsVoxelBuilder.audit_palette(ArcheryButtsVoxelBuilder.make_archery_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 archery/fletcher builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow & swaying Popinjay guild ribbon MUST be caught!
	var nc_p := ArcheryButtsVoxelBuilder.plan_for({"diorama_id": &"popinjay_crossbow_festival_mast", "seed": 8499, "arms": arms_shire})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ArcheryButtsVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ArcheryButtsVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 88, nc_o.z + 14, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 18, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"ribbon_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.35
	var bad_audit := ArcheryButtsVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying Popinjay ribbon cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, ForestryGlassworksSim & Yew Warbow vs Green Snap

func _gate_g2_chronicle_forestry_yew_warbow_and_green_snap() -> void:
	print("\n[Gate G2] Live Chronicle Shires, ForestryGlassworksSim 2-Year Seasoned Yew 120-lb Warbow vs Green-Stave Snap")
	var ch := _make_live_chronicle(143)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 108, 1440 * 14)
	ledger.join_player(0, 84100, "Master Bowyer Hal", "Oakhaven", "hearthfolk", 4000)
	ledger.join_player(1, 84101, "Hedge-Fletcher Wat", "Ironmarch", "hearthfolk", 2800)

	var fsim := ForestryGlassworksSim.new(WORLD_SEED, 1440 * 14, 108)
	fsim.attach_notice_feed(nf)
	fsim.attach_item_ledger(ledger)
	fsim.bind_chronicle(ch)
	fsim.join_slot(0, 84100, "Master Bowyer Hal", 4000, "hearthfolk")
	var comp0 := fsim.list_compartment_ids()[0]
	fsim.purchase_woodreeve_charter(0, comp0, ledger)

	var sim := ArcheryMilitiaSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, fsim, null, null, null, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Bowyer Hal", "hearthfolk", 4000, 84100)
	sim.register_slot(1, "Hedge-Fletcher Wat", "hearthfolk", 2800, 84101)

	var seen_roles := {}
	var rot_ok := true
	for sid: int in sim.list_shire_ids():
		var sh := sim.get_shire(sid)
		seen_roles[String(sh["role"])] = true
		if not bool(HeraldryGenerator.validate_arms(sh["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["shire_count"]) >= 4 \
		and seen_roles.size() == 4 and rot_ok,
		"G2.1: Bound live Chronicle shire butts, border garrisons, crossbow brotherhoods & bowyers (100% RoT heraldry)",
		"shires=%d roles=%d rot=%s" % [int(sync_r["shire_count"]), seen_roles.size(), str(rot_ok)])

	var sh_butts := sim.shire_id_for_role("shire_butts")
	var sh_guild := sim.shire_id_for_role("crossbow_brotherhood")

	# G2.2: Harvest 2-Year Seasoned Alpine Yew via live ForestryGlassworksSim -> Craft promoted $i64 120 lb Warbow!
	var stv0 := sim.submit_command(0, &"archery_harvest_and_season_yew", {
		"shire_id": sh_butts, "wood_grade": "alpine_yew", "seasoning_months": 24, "compartment_id": comp0,
	})
	var bow0 := sim.submit_command(0, &"archery_craft_bow_and_sheaf", {
		"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "needle_bodkin", "string_kind": "beeswaxed_silk",
	})
	var warbow_iid := int(bow0.get("ledger_item_id", 0))
	var warbow_it := ledger.get_item(0, warbow_iid)
	_check(bool(stv0["ok"]) and bool(stv0["used_live_forestry_sim"]) and bool(stv0["seasoned_2yr_alpine_yew"]) \
		and bool(bow0["ok"]) and int(bow0["draw_lb_bp"]) == 12000 \
		and warbow_iid > RealmRng.MAX_JSON_SAFE_INT and warbow_it != null and warbow_it.promoted,
		"G2.2: Live ForestryGlassworksSim 2-Year Seasoned Alpine Yew tillered to 120 lb Warbow ($i64 promoted)",
		"comp=0x%s draw=%d lb_bp item=0x%s" % [
			RealmRng.to_hex64(int(stv0["forestry_compartment_id"])).substr(0, 10),
			int(bow0["draw_lb_bp"]), RealmRng.to_hex64(warbow_iid)])

	# G2.3 NegControl: Rushing green hazel / unseasoned yew snaps under 120-lb full draw (`bow_stave_snapped`)!
	var stv1 := sim.submit_command(1, &"archery_harvest_and_season_yew", {
		"shire_id": sh_butts, "wood_grade": "green_hazel", "seasoning_months": 2,
	})
	var snap1 := sim.submit_command(1, &"archery_craft_bow_and_sheaf", {
		"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "broadhead", "string_kind": "unwaxed_hemp",
	})
	_check(bool(stv1["ok"]) and (not bool(stv1["seasoned_2yr_alpine_yew"])) \
		and (not bool(snap1["ok"])) and String(snap1["error"]) == "bow_stave_snapped" \
		and String(snap1["event_code"]) == "bow_stave_snapped" \
		and int(sim.get_slot_state(1)["snapped_staves_count"]) == 1 \
		and int(sim.get_slot_state(1)["warbow_item_id"]) == 0,
		"G2.3 NegControl: Rushed unseasoned green_hazel snaps under 120-lb draw (bow_stave_snapped)",
		"error=%s snaps=%d" % [String(snap1["error"]), int(sim.get_slot_state(1)["snapped_staves_count"])])

	# G2.4: Craft Steel Windlass Arbalest + Broadhead & Fire-Arrow sheaves, verifying 0 cp drift!
	var arb0 := sim.submit_command(0, &"archery_craft_bow_and_sheaf", {
		"shire_id": sh_guild, "weapon_kind": "steel_windlass_arbalest", "arrow_kind": "broadhead", "string_kind": "beeswaxed_silk",
	})
	var hunt1 := sim.submit_command(1, &"archery_craft_bow_and_sheaf", {
		"shire_id": sh_butts, "weapon_kind": "hunting_selfbow", "arrow_kind": "fire_arrow", "string_kind": "unwaxed_hemp",
	})
	var acct := sim.audit_copper_accounting()
	_check(bool(arb0["ok"]) and int(arb0["draw_lb_bp"]) == 15000 and bool(hunt1["ok"]) \
		and int(sim.get_slot_state(0)["arrow_quiver"]["needle_bodkin"]) == 24 \
		and int(sim.get_slot_state(0)["arrow_quiver"]["broadhead"]) == 24 \
		and int(sim.get_slot_state(1)["arrow_quiver"]["fire_arrow"]) == 24 \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G2.4: All 3 weapon classes & 3 arrow sheaves crafted cleanly with 0 cp drift",
		"arbalest=%d lb_bp drift=%d cp" % [int(arb0["draw_lb_bp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g2_forestry_yew", sim.state_hash(), RealmRng.to_hex64(warbow_iid)])


# ===================================================================== Gate G3: WeatherClimateSim Ballistics, Wet String, M9ArmourMaterials & Fauna

func _gate_g3_weather_ballistics_wet_string_armour_and_fauna() -> void:
	print("\n[Gate G3] Live WeatherClimateSim Rain Wet-String Penalty, 200m Crosswind Drift, M9ArmourMaterials Bodkin Inversion & Fauna Hunt")
	var ch := _make_live_chronicle(143)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 108, 1440 * 14)
	ledger.join_player(0, 84200, "Yeoman Hal", "Oakhaven", "hearthfolk", 4000)

	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 14, true)
	var asim := M9ArmourMaterials.new()
	var fauna := FaunaEcologySim.new(WORLD_SEED, 1440 * 14)
	fauna.attach_notice_feed(nf)
	fauna.join_slot(0, 84200, "Yeoman Hal")

	var sim := ArcheryMilitiaSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, wsim, asim, fauna, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Yeoman Hal", "hearthfolk", 4000, 84200)
	var sh_butts := sim.shire_id_for_role("shire_butts")
	sim.submit_command(0, &"archery_harvest_and_season_yew", {"shire_id": sh_butts, "wood_grade": "alpine_yew", "seasoning_months": 24})
	sim.submit_command(0, &"archery_craft_bow_and_sheaf", {"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "needle_bodkin", "string_kind": "beeswaxed_silk"})

	# G3.1: Driving Rainstorm in live WeatherClimateSim -> Unwaxed Hemp loses exact -35% (-3500 bp) vs Beeswaxed Silk 0%!
	wsim.set_weather_override("storm", "Autumn", 14, 240, 90, 90, 9400, 120, 0)
	var shot_hemp := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "clout_butt",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "unwaxed_hemp",
	})
	var shot_silk := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "clout_butt",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	_check(bool(shot_hemp["ok"]) and bool(shot_silk["ok"]) \
		and bool(shot_hemp["used_live_weather_sim"]) and bool(shot_silk["used_live_weather_sim"]) \
		and int(shot_hemp["wet_string_draw_penalty_bp"]) == 3500 \
		and int(shot_hemp["effective_draw_lb_bp"]) == 7800 \
		and int(shot_silk["wet_string_draw_penalty_bp"]) == 0 \
		and int(shot_silk["effective_draw_lb_bp"]) == 12000 \
		and int(shot_hemp["drop_cm"]) > int(shot_silk["drop_cm"]),
		"G3.1: Live WeatherClimateSim storm inflicts exact -35% wet_string_draw_penalty on unwaxed hemp vs 0% on beeswaxed silk",
		"hemp=%d lb_bp(-%dbp,drop=%dcm) silk=%d lb_bp(-%dbp,drop=%dcm)" % [
			int(shot_hemp["effective_draw_lb_bp"]), int(shot_hemp["wet_string_draw_penalty_bp"]), int(shot_hemp["drop_cm"]),
			int(shot_silk["effective_draw_lb_bp"]), int(shot_silk["wet_string_draw_penalty_bp"]), int(shot_silk["drop_cm"])])

	# G3.2: Crosswind 200m clout deflection (`drift_cm`): calm air = 0 cm; 24kt crosswind deflects broadhead > bodkin!
	var shot_broad_wind := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0,
		"arrow_kind": "broadhead", "target_profile": "clout_butt",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	wsim.set_weather_override("clear", "Summer", 12, 0, 90, 210, 0, 800, 0)
	var shot_calm := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "clout_butt",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	_check(int(shot_calm["drift_cm"]) == 0 \
		and int(shot_silk["abs_drift_cm"]) >= 600 \
		and int(shot_broad_wind["abs_drift_cm"]) > int(shot_silk["abs_drift_cm"]) \
		and int(shot_hemp["abs_drift_cm"]) > int(shot_silk["abs_drift_cm"]),
		"G3.2: Exact 200m crosswind drift_cm physics (calm=0cm; 24kt crosswind broadhead & wet hemp drift > sleek dry bodkin)",
		"calm=%dcm bodkin_24kt=%dcm broad_24kt=%dcm wet_hemp_24kt=%dcm" % [
			int(shot_calm["drift_cm"]), int(shot_silk["drift_cm"]),
			int(shot_broad_wind["drift_cm"]), int(shot_hemp["drift_cm"])])

	# G3.3: Live M9ArmourMaterials Broadhead vs Hardened Steel Bodkin Penetration Inversion!
	var bh_un := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0,
		"arrow_kind": "broadhead", "target_profile": "unarmored",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bk_un := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "unarmored",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bh_mail := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0,
		"arrow_kind": "broadhead", "target_profile": "riveted_maille",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bk_mail := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "riveted_maille",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bh_iron := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0,
		"arrow_kind": "broadhead", "target_profile": "munitions_iron",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bk_iron := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "munitions_iron",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	_check(bool(bk_mail["used_live_armour_sim"]) and bool(bk_iron["used_live_armour_sim"]) \
		and int(bh_un["final_damage_bp"]) > int(bk_un["final_damage_bp"]) \
		and int(bk_mail["final_damage_bp"]) > int(bh_mail["final_damage_bp"]) \
		and int(bk_iron["final_damage_bp"]) > int(bh_iron["final_damage_bp"]) \
		and bool(bk_mail["penetrated"]) and bool(bk_iron["penetrated"]) and (not bool(bh_iron["penetrated"])),
		"G3.3: Live M9ArmourMaterials inversion — Broadhead wins unarmored, Steel Bodkin crushes Maille & Munitions Iron",
		"unarmored(BH=%d>BK=%d) maille(BK=%d>BH=%d) iron(BK=%d>BH=%d)" % [
			int(bh_un["final_damage_bp"]), int(bk_un["final_damage_bp"]),
			int(bk_mail["final_damage_bp"]), int(bh_mail["final_damage_bp"]),
			int(bk_iron["final_damage_bp"]), int(bh_iron["final_damage_bp"])])

	# G3.4: Live FaunaEcologySim hunting bridge — Broadhead maximizes shearing venison yield vs Bodkin!
	var hunt_bh := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 45, "target_azimuth_deg": 0,
		"arrow_kind": "broadhead", "target_profile": "fauna_stag",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var hunt_bk := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 45, "target_azimuth_deg": 0,
		"arrow_kind": "needle_bodkin", "target_profile": "fauna_stag",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	_check(bool(hunt_bh["used_live_fauna_sim"]) and bool(hunt_bk["used_live_fauna_sim"]) \
		and int(hunt_bh["hunting_yield_bp"]) > int(hunt_bk["hunting_yield_bp"]) \
		and int(hunt_bh["fauna_harvest_meat"]) > int(hunt_bk["fauna_harvest_meat"]),
		"G3.4: Live FaunaEcologySim red_stag hunt — Broadhead yields superior meat harvest vs Needle-Bodkin",
		"BH_meat=%d(%dbp) > BK_meat=%d(%dbp)" % [
			int(hunt_bh["fauna_harvest_meat"]), int(hunt_bh["hunting_yield_bp"]),
			int(hunt_bk["fauna_harvest_meat"]), int(hunt_bk["hunting_yield_bp"])])

	# G3.5: Fire-arrow war trial executes cleanly through live M9ArmourMaterials!
	var fire_r := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 110, "target_azimuth_deg": 0,
		"arrow_kind": "fire_arrow", "target_profile": "riveted_maille",
		"weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	_check(bool(fire_r["ok"]) and bool(fire_r["used_live_armour_sim"]) and int(sim.get_slot_state(0)["ballistic_trials_run"]) == 13,
		"G3.5: Fire-arrow ballistic trial & telemetry log verified",
		"fire_dmg=%d bp trials=%d" % [int(fire_r["final_damage_bp"]), int(sim.get_slot_state(0)["ballistic_trials_run"])])

	_digest_parts.append(["g3_ballistics", sim.state_hash(), int(shot_silk["drift_cm"]), int(bk_mail["final_damage_bp"])])


# ===================================================================== Gate G4: Crown Sunday Archery Law & Schützenfest Popinjay Shoot

func _gate_g4_sunday_archery_law_and_popinjay_shoot() -> void:
	print("\n[Gate G4] Crown Sunday Archery Law (+2200 bp Levy vs sunday_butts_fine) & Popinjay Shoot ($i64 Medallion)")
	var ch := _make_live_chronicle(143)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 108, 1440 * 14)
	ledger.join_player(0, 84300, "Yeoman Champion Hal", "Oakhaven", "hearthfolk", 4000)
	ledger.join_player(1, 84301, "Truant Dice-Player Wat", "Ironmarch", "hearthfolk", 2400)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = nf
	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 14, true)
	wsim.set_weather_override("rain", "Autumn", 13, 180, 90, 105, 6500, 220, 0)

	var sim := ArcheryMilitiaSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, wsim, null, null, tsim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Yeoman Champion Hal", "hearthfolk", 4000, 84300)
	sim.register_slot(1, "Truant Dice-Player Wat", "hearthfolk", 2400, 84301)

	var sh_butts := sim.shire_id_for_role("shire_butts")
	var sh_guild := sim.shire_id_for_role("crossbow_brotherhood")

	# G4.1: Sunday Butts Training builds Shire Yeoman Levy readiness (+2200 bp!)
	var drill0 := sim.submit_command(0, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "practice_butts"})
	_check(bool(drill0["ok"]) and String(drill0["event_code"]) == "sunday_butts_drilled" \
		and int(drill0["readiness_boost_bp"]) == 2200 \
		and int(sim.get_slot_state(0)["fines_paid_cp"]) == 0,
		"G4.1: Crown Sunday Butts muster builds Shire Yeoman Levy defense by +2200 bp (0 fines)",
		"readiness=%d->%d bp (+%d bp)" % [
			int(drill0["readiness_before_bp"]), int(drill0["readiness_after_bp"]), int(drill0["readiness_boost_bp"])])

	# G4.2 NegControl: Truant caught playing unlawful dice/football incurs `sunday_butts_fine` + TrialSim citation + NoticeFeed!
	var read_before_truant := int(sim.get_shire(sh_butts)["yeoman_levy_readiness_bp"])
	var fine1 := sim.submit_command(1, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "skip_for_dice_or_football"})
	var t_stat1 := tsim.get_slot_status(1)
	var nf1_notices := nf.get_toasts(1).size() + nf.get_notice_board(1, int(sim.get_shire(sh_butts)["settlement_id"])).size()
	_check(bool(fine1["ok"]) and String(fine1["event_code"]) == "sunday_butts_fine" \
		and int(fine1["fine_cp"]) == ArcheryMilitiaSim.SUNDAY_BUTTS_FINE_CP \
		and bool(fine1["used_live_trial_sim"]) and int(fine1["trial_crime_id"]) > 0 \
		and int(t_stat1["bounty_cp"]) == ArcheryMilitiaSim.SUNDAY_BUTTS_FINE_CP \
		and int(sim.get_shire(sh_butts)["yeoman_levy_readiness_bp"]) == read_before_truant \
		and nf1_notices >= 1,
		"G4.2 NegControl: Unlawful dice/football truancy triggers sunday_butts_fine (TrialSim crime + NoticeFeed!)",
		"fine=%d cp crime_id=%d notices=%d" % [int(fine1["fine_cp"]), int(fine1["trial_crime_id"]), nf1_notices])

	# G4.3: Annual Schützenfest Popinjay Shoot crowns Slot 0 Popinjay King + promoted $i64 Silver Popinjay Medallion!
	sim.submit_command(0, &"archery_sunday_butts_muster", {"shire_id": sh_guild, "action": "practice_butts"})
	var pop0 := sim.submit_command(0, &"archery_popinjay_shoot", {
		"shire_id": sh_guild, "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var med_iid := int(pop0.get("medallion_item_id", 0))
	var med_it := ledger.get_item(0, med_iid)
	var acct := sim.audit_copper_accounting()
	_check(bool(pop0["ok"]) and bool(pop0["crowned"]) and String(pop0["event_code"]) == "popinjay_king_crowned" \
		and med_iid > RealmRng.MAX_JSON_SAFE_INT and med_it != null and med_it.promoted \
		and int(pop0["tavern_tax_exempt_year"]) == sim.current_year + 1 \
		and int(pop0["prize_paid_cp"]) == ArcheryMilitiaSim.POPINJAY_PRIZE_CP \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G4.3: Annual Popinjay Shoot crowns Shire Popinjay King ($i64 Silver Popinjay Medallion + tax exemption, 0 cp drift)",
		"score=%dbp prize=%dcp medallion=0x%s" % [
			int(pop0["score_bp"]), int(pop0["prize_paid_cp"]), RealmRng.to_hex64(med_iid)])

	# G4.4 NegControl: Rain-soaked unwaxed hemp string & untrained shooter misses the wooden Popinjay Bird!
	var pop1 := sim.submit_command(1, &"archery_popinjay_shoot", {
		"shire_id": sh_guild, "weapon_kind": "hunting_selfbow", "string_kind": "unwaxed_hemp",
	})
	_check(bool(pop1["ok"]) and (not bool(pop1["crowned"])) and String(pop1["event_code"]) == "popinjay_shot_missed" \
		and int(pop1["medallion_item_id"]) == 0 and int(pop1["wet_string_draw_penalty_bp"]) == 3500,
		"G4.4 NegControl: Rain-soaked unwaxed hemp shooter misses Popinjay Bird (0 medallion minted)",
		"score=%d/%dbp wet_pen=-%dbp" % [
			int(pop1["score_bp"]), int(pop1["threshold_bp"]), int(pop1["wet_string_draw_penalty_bp"])])

	_digest_parts.append(["g4_law_popinjay", sim.state_hash(), RealmRng.to_hex64(med_iid)])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation & 0 cp Drift

func _gate_g5_strict_2p_coop_isolation_and_zero_drift() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Popinjay King vs Slot 1 Truant Hedge-Fletcher) & 0 cp Drift")
	var ch := _make_live_chronicle(143)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 108, 1440 * 14)
	ledger.join_player(0, 84400, "Master Bowyer Hal", "Oakhaven", "hearthfolk", 5000)
	ledger.join_player(1, 84401, "Truant Hedge-Fletcher Wat", "Ironmarch", "hearthfolk", 3000)

	var fsim := ForestryGlassworksSim.new(WORLD_SEED, 1440 * 14, 108)
	fsim.bind_chronicle(ch)
	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 14, true)
	wsim.set_weather_override("storm", "Autumn", 15, 220, 90, 85, 9200, 140, 0)
	var asim := M9ArmourMaterials.new()
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = nf

	var sim := ArcheryMilitiaSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, fsim, wsim, asim, null, tsim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Bowyer Hal", "hearthfolk", 5000, 84400)
	sim.register_slot(1, "Truant Hedge-Fletcher Wat", "hearthfolk", 3000, 84401)

	var sh_butts := sim.shire_id_for_role("shire_butts")
	var sh_guild := sim.shire_id_for_role("crossbow_brotherhood")

	# Slot 0: Master Bowyer & Popinjay King completes full clean progression through the rainstorm!
	sim.submit_command(0, &"archery_harvest_and_season_yew", {"shire_id": sh_butts, "wood_grade": "alpine_yew", "seasoning_months": 28})
	sim.submit_command(0, &"archery_craft_bow_and_sheaf", {"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "needle_bodkin", "string_kind": "beeswaxed_silk"})
	sim.submit_command(0, &"archery_shoot_ballistic_trial", {"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0, "arrow_kind": "needle_bodkin", "target_profile": "riveted_maille"})
	sim.submit_command(0, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "practice_butts"})
	sim.submit_command(0, &"archery_popinjay_shoot", {"shire_id": sh_guild, "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk"})

	var s0_hash_before := sim.slot_hash(0)
	var s0_before := sim.get_slot_state(0)

	# Slot 1: Truant Hedge-Fletcher snaps a green stave, suffers -35% wet hemp penalty, misses Popinjay & gets fined!
	sim.submit_command(1, &"archery_harvest_and_season_yew", {"shire_id": sh_butts, "wood_grade": "green_yew", "seasoning_months": 3})
	sim.submit_command(1, &"archery_craft_bow_and_sheaf", {"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "broadhead", "string_kind": "unwaxed_hemp"})
	sim.submit_command(1, &"archery_craft_bow_and_sheaf", {"shire_id": sh_butts, "weapon_kind": "hunting_selfbow", "arrow_kind": "broadhead", "string_kind": "unwaxed_hemp"})
	sim.submit_command(1, &"archery_shoot_ballistic_trial", {"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0, "arrow_kind": "broadhead", "target_profile": "riveted_maille"})
	sim.submit_command(1, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "skip_for_dice_or_football"})
	sim.submit_command(1, &"archery_popinjay_shoot", {"shire_id": sh_guild, "weapon_kind": "hunting_selfbow", "string_kind": "unwaxed_hemp"})

	var s0_hash_after := sim.slot_hash(0)
	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)

	_check(s0_hash_before == s0_hash_after \
		and int(s0_after["fines_paid_cp"]) == 0 and int(s0_after["snapped_staves_count"]) == 0 \
		and int(s0_after["wet_penalties_suffered"]) == 0 and int(s0_after["popinjay_medallion_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and int(s1_after["fines_paid_cp"]) == ArcheryMilitiaSim.SUNDAY_BUTTS_FINE_CP \
		and int(s1_after["snapped_staves_count"]) == 1 and int(s1_after["wet_penalties_suffered"]) >= 2 \
		and int(s1_after["popinjay_medallion_item_id"]) == 0 \
		and int(tsim.get_slot_status(0)["bounty_cp"]) == 0 and int(tsim.get_slot_status(1)["bounty_cp"]) == ArcheryMilitiaSim.SUNDAY_BUTTS_FINE_CP,
		"G5.1: Strict 2P Co-op Isolation — Slot 1 snap, wet penalties & sunday_butts_fine have ZERO bleed into Slot 0",
		"s0_hash_preserved=%s s0_fines=%d s1_fines=%d s1_snaps=%d" % [
			str(s0_hash_before == s0_hash_after), int(s0_after["fines_paid_cp"]),
			int(s1_after["fines_paid_cp"]), int(s1_after["snapped_staves_count"])])

	var acct := sim.audit_copper_accounting()
	_check(bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0 and int(s0_before["coin_cp"]) == int(s0_after["coin_cp"]),
		"G5.2: Exact 0 cp copper conservation across both players, bailiff treasuries, guild purses & material sinks",
		"init=%d cp cur=%d cp drift=%d cp" % [int(acct["initial_total_cp"]), int(acct["current_total_cp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash(), s0_hash_before, sim.slot_hash(1)])


# ===================================================================== Gate G6: Format-3 .rlmsav Lossless $i64 & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export/import, SaveGame Format-3 .rlmsav Binary Envelope & Static Hygiene")
	var ch := _make_live_chronicle(143)
	var ledger := ItemLedger.new(null, WORLD_SEED, 108, 1440 * 14)
	ledger.join_player(0, 84500, "Master Bowyer Hal", "Oakhaven", "hearthfolk", 5000)

	var sim := ArcheryMilitiaSim.new(WORLD_SEED)
	sim.attach_subsystems(null, ledger, null, null, null, null, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Bowyer Hal", "hearthfolk", 5000, 84500)
	sim.register_slot(1, "Truant Wat", "hearthfolk", 3000, 84501)

	var sh_butts := sim.shire_id_for_role("shire_butts")
	var sh_guild := sim.shire_id_for_role("crossbow_brotherhood")
	sim.submit_command(0, &"archery_harvest_and_season_yew", {"shire_id": sh_butts, "wood_grade": "alpine_yew", "seasoning_months": 24})
	var bow0 := sim.submit_command(0, &"archery_craft_bow_and_sheaf", {"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "needle_bodkin", "string_kind": "beeswaxed_silk"})
	sim.submit_command(0, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "practice_butts"})
	var pop0 := sim.submit_command(0, &"archery_popinjay_shoot", {"shire_id": sh_guild, "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk"})

	var orig_hash := sim.state_hash()
	var bow_iid := int(bow0["ledger_item_id"])
	var med_iid := int(pop0["medallion_item_id"])

	# G6.1: Lossless $i64 export_state_dict / import_state_dict + tampered checksum rejected!
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var dec_snap: Variant = parsed_r.get("value", {})
	var sim2 := ArcheryMilitiaSim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["materials_sink_cp"] = int(bad_snap["materials_sink_cp"]) + 777
	var bad_imp := ArcheryMilitiaSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and sh_butts > RealmRng.MAX_JSON_SAFE_INT and bow_iid > RealmRng.MAX_JSON_SAFE_INT and med_iid > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.shires.has(sh_butts) \
		and int(sim2.get_slot_state(0)["warbow_item_id"]) == bow_iid \
		and int(sim2.get_slot_state(0)["popinjay_medallion_item_id"]) == med_iid \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s shire=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(sh_butts), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := ArcheryMilitiaSim.unpack_format3_envelope(env_bytes)
	var restored: ArcheryMilitiaSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := ArcheryMilitiaSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := ArcheryMilitiaSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/combat/archery/**
	var files := _list_gd_files("res://combat/archery")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var code_part := lines[li].split("#")[0].strip_edges()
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(bow_iid), RealmRng.to_hex64(med_iid)])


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
