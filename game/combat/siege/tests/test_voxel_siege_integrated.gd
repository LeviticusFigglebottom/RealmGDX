extends SceneTree
## Integrated Headless Gate Suite for Voxel Siege Artillery & Destructible Fortification Breaching
## (`game/combat/siege/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://combat/siege/tests/test_voxel_siege_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const WORLD_SEED := 5252525252525252  # > 2^51, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX VOXEL SIEGE ARTILLERY & DESTRUCTIBLE FORTIFICATION GATE SUITE ===")

	VoxelBreachSim.ensure_commands_registered()

	_gate_s1_commands_and_4way_siege_engines()
	await _gate_s2_curtain_wall_bombardment_and_rig_actor_breach()
	await _gate_s3_gatehouse_ram_and_live_mattersim_pitch()
	_gate_s4_economy_siege_repair_and_2p_isolation()
	_gate_s5_format3_voxd_i64_roundtrip_and_tamper()
	_gate_s6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== VOXEL SIEGE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate S1: CommandOps + 4x4=16 Siege Engines

func _gate_s1_commands_and_4way_siege_engines() -> void:
	print("\n[Gate S1] Slot-Scoped CommandOps & 4 Siege Engines x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in VoxelBreachSim.SIEGE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and VoxelBreachSim.SIEGE_COMMANDS.size() == 4,
		"S1.1: All 4 slot-scoped Siege CommandOps registered cleanly",
		"ops=%d" % VoxelBreachSim.SIEGE_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0

	for i in SiegeEngineBuilder.ALL_ENGINES.size():
		var eid: StringName = SiegeEngineBuilder.ALL_ENGINES[i]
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
			var plan := SiegeEngineBuilder.plan_for({"engine_id": eid, "seed": 4100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], SiegeEngineBuilder.GROUND_PAD_DEPTH)
			var res := SiegeEngineBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := SiegeEngineBuilder.count_floating_voxels(
				res["volume"], res["lot_origin"], res["lot_size"], SiegeEngineBuilder.GROUND_PAD_DEPTH, int(res["ground_y"]))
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
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["s1_%s_%d_%d" % [eid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := SiegeEngineBuilder.plan_for({"engine_id": eid, "seed": 4100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], SiegeEngineBuilder.GROUND_PAD_DEPTH)
		var r_a := SiegeEngineBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], SiegeEngineBuilder.GROUND_PAD_DEPTH)
		var r_b := SiegeEngineBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "S1 4-way %-24s" % eid, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255, "S1 Total 4x4=16 medieval siege engine builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floater & lot overflow MUST be caught!
	var nc_p := SiegeEngineBuilder.plan_for({"engine_id": &"counterweight_trebuchet", "seed": 4199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], SiegeEngineBuilder.GROUND_PAD_DEPTH)
	var nc_res := SiegeEngineBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 88, nc_o.z + 14, stone_id)
	var flt_neg := SiegeEngineBuilder.count_floating_voxels(
		nc_res["volume"], nc_o, nc_res["lot_size"], SiegeEngineBuilder.GROUND_PAD_DEPTH, int(nc_res["ground_y"]))
	_check(int(flt_neg["floating"]) == 1, "S1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 3, nc_o.y + 4, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "S1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate S2: Real M8 curtain_wall Bombardment + RigActor Walkability Proof

func _gate_s2_curtain_wall_bombardment_and_rig_actor_breach() -> void:
	print("\n[Gate S2] Real M8CityStructureBuilder curtain_wall Bombardment & Live RigActor Breach Proof")
	var cw_plan := M8CityStructureBuilder.plan_for({"type": &"curtain_wall", "biome": &"temperate_meadow", "seed": 5101})
	var pad := _make_padded_volume(cw_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	var cw_res := M8CityStructureBuilder.build(cw_plan, pad["vol"], pad["origin"])
	cw_res["volume"] = pad["vol"]
	var cw_orig: Vector3i = cw_res["lot_origin"]

	var sim := VoxelBreachSim.new(WORLD_SEED, 2000)
	sim.join_slot(0, 61001, "attacker", "SiegeMaster_0", 500)
	sim.join_slot(1, 61002, "defender", "Castellan_1", 500)
	var bind_r := sim.bind_fortification(cw_res, "south_wall")
	_check(bool(bind_r["ok"]) and int(bind_r["initial_voxels"]) > 10000,
		"S2.1: Bound real M8CityStructureBuilder curtain_wall fortification",
		"init_vox=%d pal=%d/255" % [int(bind_r["initial_voxels"]), ((cw_res["palette"] as VoxelPalette).get("_entries") as Array).size()])

	# 1. Pre-bombardment RigActor assault sweep straight north through solid west curtain wing (lx=34, lz=90 -> 36) MUST BE BLOCKED!
	var assault_wps: Array[Vector3i] = [
		cw_orig + Vector3i(34, 0, 90),
		cw_orig + Vector3i(34, 0, 36),
	]
	var pre_walk: Dictionary = await _test_rig_actor_route(cw_res, assault_wps, 220)
	_check((not bool(pre_walk["arrived"])) and int(pre_walk["falls"]) == 0,
		"S2.2: Intact curtain_wall physically blocks RigActor assault sweep",
		"arrived=%s falls=%d end_z=%d" % [str(pre_walk["arrived"]), int(pre_walk["falls"]), int(pre_walk["end_vox_z"])])

	# 2. Deploy Counterweight Trebuchet & fire 3 deterministic stone-shot volleys via CommandOps!
	var treb_reg := sim.register_engine(0, "counterweight_trebuchet", cw_orig + Vector3i(34, 62, 108), Vector3i(0, 0, -1), "south_wall")
	var treb_id := int(treb_reg["engine_id"])
	var target_pt := cw_orig + Vector3i(34, 14, 56)

	var total_removed := 0
	var total_rubble := 0
	var max_floaters := 0
	var last_shot := {}
	for _v in 3:
		last_shot = sim.submit_command(0, &"siege_fire_trebuchet", {
			"engine_id": treb_id,
			"target_x": target_pt.x,
			"target_y": target_pt.y,
			"target_z": target_pt.z,
			"ammo_kind": "stone_shot",
		})
		total_removed += int(last_shot.get("removed_vox", 0))
		total_rubble += int(last_shot.get("rubble_vox", 0))
		max_floaters = maxi(max_floaters, int(last_shot.get("floating_after", 0)))

	var flt_post := SiegeEngineBuilder.count_floating_voxels(
		cw_res["volume"], cw_orig, cw_res["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH, cw_orig.y - 1)
	var breach_ok := bool(last_shot.get("ok", false)) \
		and total_removed > 4000 and total_rubble > 200 \
		and max_floaters == 0 and int(flt_post["floating"]) == 0 \
		and bool(last_shot.get("breached", false)) and bool(last_shot.get("passable", false)) \
		and sim.get_voxd_delta_count() > 4000
	_check(breach_ok, "S2.3: Trebuchet stone volleys carve jagged curtain_wall breach with grounded rubble & 0 floaters",
		"removed=%d rubble=%d flt=%d voxd=%d integrity=%dbps" % [
			total_removed, total_rubble, int(flt_post["floating"]), sim.get_voxd_delta_count(), int(last_shot.get("integrity_bps", -1))])

	# 3. Post-bombardment RigActor assault sweep walks STRAIGHT THROUGH the rubble-strewn breach into the bailey!
	var post_walk: Dictionary = await _test_rig_actor_route(cw_res, assault_wps, 260)
	_check(bool(post_walk["arrived"]) and int(post_walk["falls"]) == 0,
		"S2.4: Post-bombardment RigActor walks straight through breached curtain_wall into bailey",
		"arrived=%s falls=%d dist=%.2fm end_z=%d" % [
			str(post_walk["arrived"]), int(post_walk["falls"]), float(post_walk["dist_m"]), int(post_walk["end_vox_z"])])

	_digest_parts.append([
		"s2_curtain_breach",
		bool(pre_walk["arrived"]), bool(post_walk["arrived"]), int(post_walk["falls"]),
		total_removed, total_rubble, int(flt_post["floating"]),
		sim.get_voxd_delta_count(), sim.compute_volume_sha256(),
	])


# ===================================================================== Gate S3: Real M8 gatehouse Battering Ram + Live C++ MatterSim Pitch

func _gate_s3_gatehouse_ram_and_live_mattersim_pitch() -> void:
	print("\n[Gate S3] Real M8CityStructureBuilder gatehouse Battering Ram & Live C++ MatterSim Pitch Coupling")
	var gh_plan := M8CityStructureBuilder.plan_for({"type": &"gatehouse", "biome": &"temperate_meadow", "seed": 5202})
	var pad := _make_padded_volume(gh_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	var gh_res := M8CityStructureBuilder.build(gh_plan, pad["vol"], pad["origin"])
	gh_res["volume"] = pad["vol"]
	var gh_orig: Vector3i = gh_res["lot_origin"]

	var sim := VoxelBreachSim.new(WORLD_SEED + 1, 2400)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 71001, "attacker", "RamCaptain_0", 500)
	sim.join_slot(1, 71002, "defender", "GateWarden_1", 500)
	sim.bind_fortification(gh_res, "gatehouse")
	var gate_r := sim.install_siege_gate("gatehouse")

	# Bind live C++ MatterRegion tightly around the wooden gatehouse gate (40x36x32 voxels)
	var m_bind := sim.bind_matter_zone(gh_orig + Vector3i(44, -2, 42), Vector3i(40, 36, 32))
	_check(bool(gate_r["ok"]) and int(gate_r["gate_voxels"]) > 2000 and bool(m_bind["ok"]),
		"S3.1: Real M8 gatehouse sealed with siege gate & live C++ MatterRegion bound",
		"gate_vox=%d matter_mats=%d" % [int(gate_r["gate_voxels"]), int(m_bind.get("materials", 0))])

	# Pre-breach RigActor blocked by closed oak gate across drawbridge (lx=64, lz=104 -> 36)
	var gate_wps: Array[Vector3i] = [
		gh_orig + Vector3i(64, 0, 102),
		gh_orig + Vector3i(64, 0, 36),
	]
	var pre_gate_walk: Dictionary = await _test_rig_actor_route(gh_res, gate_wps, 220)
	_check((not bool(pre_gate_walk["arrived"])) and int(pre_gate_walk["falls"]) == 0,
		"S3.2: Closed gatehouse siege gate blocks RigActor advance across drawbridge",
		"arrived=%s falls=%d" % [str(pre_gate_walk["arrived"]), int(pre_gate_walk["falls"])])

	# 1. Attacker (slot 0) fires incendiary pitch_pot at wooden gate -> live C++ MatterSim fire >= 500C + BlameTable -> slot 0 actor!
	var treb_r := sim.register_engine(0, "counterweight_trebuchet", gh_orig + Vector3i(64, 58, 108), Vector3i(0, 0, -1), "gatehouse")
	var ram_r := sim.register_engine(0, "roofed_battering_ram", gh_orig + Vector3i(64, 14, 72), Vector3i(0, 0, -1), "gatehouse")
	var caul_r := sim.register_engine(1, "flaming_pitch_cauldron", gh_orig + Vector3i(64, 48, 64), Vector3i(0, 0, 1), "gatehouse")

	var gate_tgt := gh_orig + Vector3i(64, 12, 58)
	var pitch_shot := sim.submit_command(0, &"siege_fire_trebuchet", {
		"engine_id": int(treb_r["engine_id"]),
		"target_x": gate_tgt.x,
		"target_y": gate_tgt.y,
		"target_z": gate_tgt.z,
		"ammo_kind": "pitch_pot",
	})
	var m_att: Dictionary = pitch_shot.get("matter_res", {})
	var matter_att_ok := bool(pitch_shot.get("ok", false)) \
		and bool(m_att.get("ok", false)) \
		and int(m_att.get("fire_cells", 0)) > 0 \
		and int(m_att.get("peak_temp_c", 0)) >= 500 \
		and int(m_att.get("resolved_actor", 0)) == 71001 \
		and int(m_att.get("blamed_cells", 0)) > 0
	_check(matter_att_ok, "S3.3: Live C++ MatterSim incendiary pitch pot ignites gate timber with BlameTable -> slot 0 attacker",
		"fire=%d smoke=%d char=%d peak_T=%dC blame_actor=%d blamed=%d" % [
			int(m_att.get("fire_cells", 0)), int(m_att.get("smoke_cells", 0)), int(m_att.get("char_ash_cells", 0)),
			int(m_att.get("peak_temp_c", 0)), int(m_att.get("resolved_actor", 0)), int(m_att.get("blamed_cells", 0))])

	# 2. Defender (slot 1) pours defensive boiling pitch from parapet cauldron onto ram approach -> MatterSim BlameTable -> slot 1 defender!
	var pour_tgt := gh_orig + Vector3i(64, 10, 62)
	var pour_res := sim.submit_command(1, &"siege_pour_pitch", {
		"cauldron_id": int(caul_r["engine_id"]),
		"target_x": pour_tgt.x,
		"target_y": pour_tgt.y,
		"target_z": pour_tgt.z,
	})
	var m_def: Dictionary = pour_res.get("matter_res", {})
	var ram_hp_after := int((sim.engines[int(ram_r["engine_id"])] as Dictionary)["hp"])
	var matter_def_ok := bool(pour_res.get("ok", false)) \
		and bool(m_def.get("ok", false)) \
		and int(m_def.get("fire_cells", 0)) > 0 \
		and int(m_def.get("peak_temp_c", 0)) >= 500 \
		and int(m_def.get("resolved_actor", 0)) == 71002 \
		and ram_hp_after < 100
	_check(matter_def_ok, "S3.4: Defender boiling pitch pour ignites live MatterSim fire with BlameTable -> slot 1 defender & damages ram",
		"fire=%d peak_T=%dC blame_actor=%d ram_hp=%d" % [
			int(m_def.get("fire_cells", 0)), int(m_def.get("peak_temp_c", 0)),
			int(m_def.get("resolved_actor", 0)), ram_hp_after])

	# 3. Attacker (slot 0) batters gatehouse with 3 roofed_battering_ram strikes -> shatters gate & RigActor storms through!
	var ram_removed := 0
	var ram_rubble := 0
	var last_ram := {}
	for _r in 3:
		last_ram = sim.submit_command(0, &"siege_ram_gate", {"engine_id": int(ram_r["engine_id"])})
		ram_removed += int(last_ram.get("removed_vox", 0))
		ram_rubble += int(last_ram.get("rubble_vox", 0))

	var flt_gh := SiegeEngineBuilder.count_floating_voxels(
		gh_res["volume"], gh_orig, gh_res["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH, gh_orig.y - 1)
	var post_gate_walk: Dictionary = await _test_rig_actor_route(gh_res, gate_wps, 260)
	_check(bool(last_ram.get("ok", false)) and ram_removed > 1500 and ram_rubble > 100 and int(flt_gh["floating"]) == 0 \
			and bool(post_gate_walk["arrived"]) and int(post_gate_walk["falls"]) == 0,
		"S3.5: Battering ram shatters gatehouse leaves (0 floaters) & RigActor storms through into bailey",
		"removed=%d rubble=%d flt=%d arrived=%s falls=%d" % [
			ram_removed, ram_rubble, int(flt_gh["floating"]), str(post_gate_walk["arrived"]), int(post_gate_walk["falls"])])

	_digest_parts.append([
		"s3_gate_matter",
		int(m_att.get("resolved_actor", 0)), int(m_def.get("resolved_actor", 0)),
		int(m_att.get("peak_temp_c", 0)) >= 500, int(m_def.get("peak_temp_c", 0)) >= 500,
		ram_removed, ram_rubble, int(flt_gh["floating"]), bool(post_gate_walk["arrived"]),
	])


# ===================================================================== Gate S4: Live M8EconomySiege, Repair & 2-Player Isolation

func _gate_s4_economy_siege_repair_and_2p_isolation() -> void:
	print("\n[Gate S4] Live M8EconomySiege Integrity Drop, Defender Repair & 2-Player Isolation Negative Controls")
	var gs := GameSession.new(0x51E6E001, "siege-econ-world")
	var cw := gs.create_world(0x51E6E001, "old_empire")
	var ws := WorldSilhouettes.new(0x51E6E001)
	var w_seed := ws.seed_from_chronicle(gs.chronicle)
	var econ := M8EconomySiege.new(ws, 0x51E6E001)
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	econ.attach_notice_feed(nf)

	# Locate a real walled settlement in WorldSilhouettes
	var walled_sid := 0
	for sid: int in WorldSilhouettes.sorted_int_keys(ws.settlements):
		if bool((ws.settlements[sid] as Dictionary).get("has_walls", false)):
			walled_sid = sid
			break
	_check(bool(cw.get("ok", false)) and bool(w_seed.get("ok", false)) and walled_sid != 0,
		"S4.1: Live Chronicle + WorldSilhouettes + M8EconomySiege booted with real walled settlement",
		"walled_sid=%d name=%s" % [walled_sid, String((ws.settlements[walled_sid] as Dictionary).get("name", "?"))])

	var cw_plan := M8CityStructureBuilder.plan_for({"type": &"curtain_wall", "biome": &"temperate_meadow", "seed": 5303})
	var pad := _make_padded_volume(cw_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	var cw_res := M8CityStructureBuilder.build(cw_plan, pad["vol"], pad["origin"])
	cw_res["volume"] = pad["vol"]
	var cw_orig: Vector3i = cw_res["lot_origin"]

	var sim := VoxelBreachSim.new(WORLD_SEED + 2, 3000)
	sim.attach_economy_siege(econ, walled_sid, 202)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 81001, "attacker", "Besieger_0", 600)
	sim.join_slot(1, 81002, "defender", "Defender_1", 600)
	sim.bind_fortification(cw_res, "south_wall")

	var treb_id := int(sim.register_engine(0, "counterweight_trebuchet", cw_orig + Vector3i(34, 62, 108), Vector3i(0, 0, -1), "south_wall")["engine_id"])
	var caul_id := int(sim.register_engine(1, "flaming_pitch_cauldron", cw_orig + Vector3i(34, 48, 66), Vector3i(0, 0, 1), "south_wall")["engine_id"])

	# Negative Controls: 2-player strict ownership & role isolation!
	var tgt := cw_orig + Vector3i(34, 14, 56)
	var def_hijack_treb := sim.submit_command(1, &"siege_fire_trebuchet", {
		"engine_id": treb_id, "target_x": tgt.x, "target_y": tgt.y, "target_z": tgt.z, "ammo_kind": "stone_shot"
	})
	var att_hijack_caul := sim.submit_command(0, &"siege_pour_pitch", {
		"cauldron_id": caul_id, "target_x": tgt.x, "target_y": tgt.y, "target_z": tgt.z
	})
	var att_hijack_rep := sim.submit_command(0, &"siege_repair_breach", {
		"section_id": "south_wall", "coin_budget": 100
	})
	_check((not bool(def_hijack_treb["ok"])) and (not bool(att_hijack_caul["ok"])) and (not bool(att_hijack_rep["ok"])),
		"S4.2: 2-Player isolation NegControls reject defender firing attacker trebuchet & attacker using defender pitch/repair",
		"def_treb=%s att_pitch=%s att_rep=%s" % [
			String(def_hijack_treb.get("error", "")),
			String(att_hijack_caul.get("error", "")),
			String(att_hijack_rep.get("error", ""))])

	# Attacker (slot 0) bombards south_wall -> M8EconomySiege HP drops 100% -> 0% breached + NoticeFeed alert!
	var pre_st := econ.get_siege_status(walled_sid)
	var pre_hp := float((pre_st["sections"]["south_wall"] as Dictionary)["hp"])
	for _v in 3:
		sim.submit_command(0, &"siege_fire_trebuchet", {
			"engine_id": treb_id, "target_x": tgt.x, "target_y": tgt.y, "target_z": tgt.z, "ammo_kind": "stone_shot"
		})
	var br_st := econ.get_siege_status(walled_sid)
	var br_hp := float((br_st["sections"]["south_wall"] as Dictionary)["hp"])
	var def_notices := nf.pop_arrival_digest(1, walled_sid, 10)
	var def_toasts := nf.get_toasts(1)
	var has_breach_notice := (not def_notices.is_empty()) or (not def_toasts.is_empty())
	_check(pre_hp == 100.0 and br_hp == 0.0 and bool(br_st["wall_breached"]) and bool(br_st["assault_path_open"]) \
			and float(br_st["garrison_defense_mult"]) < 0.7 and has_breach_notice,
		"S4.3: Wall bombardment drives M8EconomySiege 100% -> breached & fires NoticeFeed siege alert",
		"hp=%.1f->%.1f def_mult=%.2f notices(digest=%d,toasts=%d)" % [
			pre_hp, br_hp, float(br_st["garrison_defense_mult"]), def_notices.size(), def_toasts.size()])

	# Defender (slot 1) repairs breached south_wall via CommandOps -> restores M8EconomySiege HP & rebuilds voxels (0 floaters!)
	var pre_def_coin := int(sim.get_slot_state(1)["coin_cp"])
	var rep_res := sim.submit_command(1, &"siege_repair_breach", {"section_id": "south_wall", "coin_budget": 200})
	var post_st := econ.get_siege_status(walled_sid)
	var post_hp := float((post_st["sections"]["south_wall"] as Dictionary)["hp"])
	var post_def_coin := int(sim.get_slot_state(1)["coin_cp"])
	var post_att_coin := int(sim.get_slot_state(0)["coin_cp"])
	var flt_rep := SiegeEngineBuilder.count_floating_voxels(
		cw_res["volume"], cw_orig, cw_res["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH, cw_orig.y - 1)
	_check(bool(rep_res["ok"]) and int(rep_res["rebuilt_voxels"]) > 1000 and int(flt_rep["floating"]) == 0 \
			and post_hp >= 99.0 and (not bool(post_st["wall_breached"])) \
			and post_def_coin == pre_def_coin - 200 and post_att_coin == 600,
		"S4.4: Defender siege_repair_breach rebuilds physical masonry (0 floaters) & restores M8EconomySiege (isolated purse)",
		"rebuilt=%d flt=%d hp=%.1f->%.1f coin(s0/s1)=%d/%d" % [
			int(rep_res.get("rebuilt_voxels", 0)), int(flt_rep["floating"]), br_hp, post_hp, post_att_coin, post_def_coin])

	_digest_parts.append([
		"s4_econ_repair",
		walled_sid, int(br_hp), int(post_hp), int(rep_res.get("rebuilt_voxels", 0)),
		post_att_coin, post_def_coin, econ.state_hash(),
	])


# ===================================================================== Gate S5: Format-3 .rlmsav $i64 + VOXD Round-Trip & Tamper Rejection

func _gate_s5_format3_voxd_i64_roundtrip_and_tamper() -> void:
	print("\n[Gate S5] Lossless $i64 + VOXD Breach Delta Format-3 .rlmsav Round-Trip & Tamper Rejection")
	var gs := GameSession.new(0x51E6E002, "siege-save-world")
	gs.create_world(0x51E6E002, "old_empire")
	var ws := WorldSilhouettes.new(0x51E6E002)
	ws.seed_from_chronicle(gs.chronicle)
	var econ := M8EconomySiege.new(ws, 0x51E6E002)
	var walled_sid := 0
	for sid: int in WorldSilhouettes.sorted_int_keys(ws.settlements):
		if bool((ws.settlements[sid] as Dictionary).get("has_walls", false)):
			walled_sid = sid
			break

	var cw_plan := M8CityStructureBuilder.plan_for({"type": &"curtain_wall", "biome": &"temperate_meadow", "seed": 5404})
	var pad := _make_padded_volume(cw_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	var cw_res := M8CityStructureBuilder.build(cw_plan, pad["vol"], pad["origin"])
	cw_res["volume"] = pad["vol"]
	var cw_orig: Vector3i = cw_res["lot_origin"]

	var sim := VoxelBreachSim.new(WORLD_SEED + 3, 4200)
	sim.attach_economy_siege(econ, walled_sid, 303)
	sim.join_slot(0, 91001, "attacker", "SiegeSaveAtt_0", 400)
	sim.join_slot(1, 91002, "defender", "SiegeSaveDef_1", 400)
	sim.bind_fortification(cw_res, "south_wall")
	var treb_id := int(sim.register_engine(0, "counterweight_trebuchet", cw_orig + Vector3i(34, 62, 108), Vector3i(0, 0, -1), "south_wall")["engine_id"])
	var tgt := cw_orig + Vector3i(34, 14, 56)
	for _v in 3:
		sim.submit_command(0, &"siege_fire_trebuchet", {
			"engine_id": treb_id, "target_x": tgt.x, "target_y": tgt.y, "target_z": tgt.z, "ammo_kind": "stone_shot"
		})
	var pre_vol_sha := sim.compute_volume_sha256()

	# 1. export_state_dict / import_state_dict exact round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_d := VoxelBreachSim.new(1, 0)
	var imp_ok := sim_d.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 9999999
	var imp_bad := VoxelBreachSim.new(1, 0).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_d.state_hash() == sim.state_hash() and sim_d.world_seed == WORLD_SEED + 3 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"S5.1: export_state_dict / import_state_dict lossless round-trip + checksum tamper rejection",
		"hash=%s deltas=%d tamper=%s" % [sim_d.state_hash().substr(0, 16), sim_d.get_voxd_delta_count(), String(imp_bad["error"])])

	# 2. Full Format-3 .rlmsav binary envelope (KNOB + PSLT + VOXD + ECON + END_) with literal $i64 tags!
	var env_res := sim.pack_format3_envelope([0, 1], econ)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://voxel_siege_format3_test.rlmsav"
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

	var econ_rt := M8EconomySiege.new(ws, 0x51E6E002)
	var unp := VoxelBreachSim.unpack_format3_envelope(disk_bytes, econ_rt)
	var sim_rt: VoxelBreachSim = unp.get("sim", null)

	# Rebuild fresh intact curtain_wall & replay restored VOXD deltas -> MUST match breached volume bit-for-bit!
	var fresh_pad := _make_padded_volume(cw_plan["lot_size"], M8CityStructureBuilder.GROUND_PAD_DEPTH)
	M8CityStructureBuilder.build(cw_plan, fresh_pad["vol"], fresh_pad["origin"])
	var replay_res := sim_rt.apply_vox_deltas_to_volume(fresh_pad["vol"]) if sim_rt != null else {}
	var post_vol_sha := String(replay_res.get("volume_sha256", ""))

	# Tamper controls: bad magic & flipped CRC byte MUST fail!
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := VoxelBreachSim.unpack_format3_envelope(bad_magic)
	var r_bc := VoxelBreachSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("econ_restored", false)) and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and econ_rt.state_hash() == econ.state_hash() \
		and sim_rt.engines.has(treb_id) and treb_id > RealmRng.MAX_JSON_SAFE_INT \
		and post_vol_sha == pre_vol_sha \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "S5.2: SaveGame Format-3 .rlmsav lossless $i64 + VOXD delta replay bit-identical + tamper rejection",
		"bytes=%d $i64=%s vol_match=%s deltas=%d bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), str(post_vol_sha == pre_vol_sha),
			int(replay_res.get("applied_deltas", 0)), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["s5_format3_voxd", sim.state_hash(), pre_vol_sha, env_bytes.size(), RealmRng.to_hex64(treb_id)])


# ===================================================================== Gate S6: Static Hygiene Lint

func _gate_s6_static_hygiene_scan() -> void:
	print("\n[Gate S6] Static Hygiene Scan Across game/combat/siege/**")
	var files := _list_gd_files("res://combat/siege")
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
		"S6 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1}


## Real RigActor physics assault walk test via ActorHost + CommandBus on the live fortification VoxelVolume!
func _test_rig_actor_route(b: Dictionary, waypoints_vox: Array[Vector3i], max_frames_per_leg: int = 240) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var scene := Node3D.new()
	root.add_child(scene)

	var step := 64
	for z in range(origin.z, origin.z + lot.z, step):
		for x in range(origin.x, origin.x + lot.x, step):
			var faces := vol.build_collision(
				Vector2i(x, z),
				Vector2i(mini(x + step, origin.x + lot.x), mini(z + step, origin.z + lot.z)),
				VOX, Vector3.ZERO)
			RigWorld.add_collision(scene, faces)

	var host := ActorHost.new()
	host.paused = true
	scene.add_child(host)

	var start_v: Vector3i = waypoints_vox[0]
	var start_pos := Vector3((float(start_v.x) + 0.5) * VOX, (float(start_v.y) + 0.5) * VOX, (float(start_v.z) + 0.5) * VOX)
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_7077)
	actor.step_over = true
	var slot := host.join_player(actor)
	var src := host.source_for(slot)

	await physics_frame
	await physics_frame

	for _s in 12:
		host.step(1.0 / 60.0)
		await physics_frame

	var arrived := true
	var falls := 0
	var kill_y := float(origin.y - 8) * VOX
	var total_dist := 0.0
	var prev_p := actor.global_position
	if actor.global_position.y < kill_y:
		falls += 1
		arrived = false

	if falls == 0:
		for wi in range(1, waypoints_vox.size()):
			var tv: Vector3i = waypoints_vox[wi]
			var target_pos := Vector3((float(tv.x) + 0.5) * VOX, (float(tv.y) + 0.5) * VOX, (float(tv.z) + 0.5) * VOX)
			var leg_ok := false
			for _f in max_frames_per_leg:
				var diff := Vector3(target_pos.x - actor.global_position.x, 0.0, target_pos.z - actor.global_position.z)
				if diff.length() <= 0.45:
					leg_ok = true
					break
				src.send(&"move", {"dir": diff.normalized()})
				host.step(1.0 / 60.0)
				await physics_frame
				total_dist += Vector2(actor.global_position.x - prev_p.x, actor.global_position.z - prev_p.z).length()
				prev_p = actor.global_position
				if actor.global_position.y < kill_y:
					falls += 1
					break
			if not leg_ok:
				arrived = false
				break

	var end_vox_z := int(round(actor.global_position.z / VOX))
	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		"arrived": arrived,
		"falls": falls,
		"dist_m": total_dist,
		"end_vox_z": end_vox_z,
	}
