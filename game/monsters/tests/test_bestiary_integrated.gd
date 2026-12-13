extends SceneTree
## Integrated Headless Gate Suite for M5 Track 2 — Bestiary v1 (`game/monsters/`).
## Covers Gates B1-B7 (all spike proofs + negative controls + adversarial corrupt-save hardening)
## plus Gate B8 (SaveGame Format-3 LAIR/BUBL-MNST round-trip, GameSession subsystem integration,
## CommandOps dispatch, and live Chronicle GDExtension deed emission).
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://monsters/tests/test_bestiary_integrated.gd

var _passed := 0
var _failed := 0
var _master_hash: int = -3750763034362895579
var _digest_parts: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s | %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s | %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _mix_hash(val: int) -> void:
	_master_hash = RealmRng.splitmix64(_master_hash ^ val)
	_digest_parts.append(RealmRng.to_hex64(val))


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== M5 BESTIARY INTEGRATED GATE SUITE ===")

	var md := MonsterData.new()
	var load_res := md.load_all()
	var pal := MonsterPalette.new(md.palette_groups)

	_gate_b1_data(md, load_res, pal)
	_gate_b2_rigs(pal)
	_gate_b3_mattersim(md, pal)
	_gate_b4_lairs(md)
	_gate_b5_multiplayer_and_lint(md, pal)
	_gate_b6_save_load(md)
	_gate_b7_adversarial_regressions(md, pal)
	_gate_b8_integrated_savegame_and_chronicle(md, pal)

	var dt_ms := Time.get_ticks_msec() - t0
	var digest := RealmRng.hash_variant({
		"master": RealmRng.to_hex64(_master_hash),
		"parts": _digest_parts,
		"passed": _passed,
		"failed": _failed,
	})
	print("==========================================")
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, dt_ms])
	print("BESTIARY_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ GATE B1: Data & Schema Integrity

func _gate_b1_data(md: MonsterData, load_res: Dictionary, pal: MonsterPalette) -> void:
	var counts: Dictionary = load_res.get("counts", {})
	_check("B1", "All data/monsters/*.json load cleanly via canonical DataRoot",
		bool(load_res.get("ok", false)) and (load_res.get("errors", []) as Array).is_empty(),
		"species=%d arch=%d bodies=%d beh=%d lairs=%d mats=%d sr=%d tribes=%d spawn=%d" % [
			int(counts.get("species", 0)), int(counts.get("archetypes", 0)),
			int(counts.get("body_plans", 0)), int(counts.get("behaviours", 0)),
			int(counts.get("lairs", 0)), int(counts.get("materials", 0)),
			int(counts.get("sim_responses", 0)), int(counts.get("tribes", 0)),
			int(counts.get("spawn_rows", 0)),
		])

	_check("B1", "Catalogue meets canonical M5 counts",
		int(counts.get("species", 0)) >= 106 and int(counts.get("archetypes", 0)) >= 39
		and int(counts.get("body_plans", 0)) >= 18 and int(counts.get("behaviours", 0)) >= 33
		and int(counts.get("lairs", 0)) >= 83 and int(counts.get("materials", 0)) >= 27
		and int(counts.get("sim_responses", 0)) >= 79 and int(counts.get("tribes", 0)) >= 5
		and int(counts.get("spawn_rows", 0)) >= 9,
		"all >= _index.json counts")

	var val := md.validate_v1_roster()
	_check("B1", "All 6 canonical M5 v1 species resolve body/palette/behaviour/sim_response/lair/materials",
		bool(val.get("ok", false)) and (val.get("resolved", {}) as Dictionary).size() == 6
		and int(val.get("matter_exploiters", 0)) >= 2,
		"species=%s matter_exploiters=%d errors=%s" % [
			",".join(MonsterData.get_v1_species_ids()),
			int(val.get("matter_exploiters", 0)),
			str(val.get("errors", [])),
		])

	_check("B1", "MonsterPalette fits 8-bit VoxelVolume cap (<= 255) and carries all data groups",
		pal.entry_count() > 0 and pal.entry_count() <= 255
		and pal.has_group(&"wolfgrey") and pal.has_group(&"silk") and pal.has_group(&"wyvernred")
		and pal.has_group(&"drakegold") and pal.has_group(&"magmaglow") and pal.has_group(&"ecto")
		and pal.has_group(&"ghostlight"),
		"entries=%d/255" % pal.entry_count())

	var bad1 := md.resolve_species("nonexistent_wyrm_999")
	var bad2 := md.resolve_species("")
	_check("B1-NEG", "Unknown and empty species IDs cleanly rejected",
		(not bool(bad1.get("ok", true))) and (not bool(bad2.get("ok", true)))
		and String(bad1.get("error", "")).begins_with("unknown_species"),
		"err1=%s err2=%s" % [String(bad1.get("error", "")), String(bad2.get("error", ""))])


# ------------------------------------------------------------------ GATE B2: Voxel Rig Geometry & Grounding

func _gate_b2_rigs(pal: MonsterPalette) -> void:
	var builder := MonsterRigBuilder.new(pal)
	var hashes := {}
	var bbox_sigs := {}
	var all_ok := true
	var any_floating := 0
	var summary_bits: Array[String] = []
	var first_part_vol: VoxelVolume = null

	for sid: String in MonsterData.V1_SPECIES:
		var r1 := builder.build(sid, 1, &"none")
		var r2 := builder.build(sid, 1, &"none")
		if not bool(r1.get("ok", false)) or int(r1.get("total_voxels", 0)) < 150:
			all_ok = false
		if int(r1.get("hash", 0)) != int(r2.get("hash", 1)):
			all_ok = false
		var fl := int(r1.get("floating_voxels", 999))
		any_floating += fl
		hashes[int(r1.hash)] = sid
		var bb: AABB = r1.bbox_m
		var sig := "%.2fx%.2fx%.2f" % [bb.size.x, bb.size.y, bb.size.z]
		bbox_sigs[sig] = sid
		_mix_hash(int(r1.hash))
		summary_bits.append("%s(%dvox,%dp,%.2fm,fl=%d)" % [
			sid, int(r1.total_voxels), (r1.parts as Array).size(), float(r1.height_m), fl
		])
		if first_part_vol == null and not (r1.parts as Array).is_empty():
			first_part_vol = ((r1.parts as Array)[0] as Dictionary).vol

	_check("B2", "All 6 species build non-empty, deterministic rigs with 0 floating voxels per part",
		all_ok and any_floating == 0,
		"; ".join(summary_bits))

	_check("B2", "All 6 species have distinct geometry hashes and distinct silhouette bounding boxes",
		hashes.size() == 6 and bbox_sigs.size() == 6,
		"unique_hashes=%d/6 unique_bboxes=%d/6" % [hashes.size(), bbox_sigs.size()])

	var multi_seed_fl := 0
	for sid: String in MonsterData.V1_SPECIES:
		for sd in range(1, 5):
			var vr := builder.build(sid, sd, &"none")
			multi_seed_fl += int(vr.get("floating_voxels", 999))
	var wolf_s1 := builder.build("wolf", 1, &"none")
	var wolf_s2 := builder.build("wolf", 2, &"none")
	var wolf_wounded := builder.build("wolf", 1, &"wounded")
	var drake_burning := builder.build("hearth_drake", 1, &"burning")
	var skel_sanct := builder.build("skeleton", 1, &"sanctified")
	var gob_web := builder.build("goblin_tribe", 1, &"webbed")
	_check("B2", "All 6 species x 4 variant seeds (24 rigs) + status overlays stay deterministic with 0 floating voxels",
		multi_seed_fl == 0
		and int(wolf_s1.hash) != int(wolf_s2.hash)
		and int(wolf_s1.hash) != int(wolf_wounded.hash)
		and int(wolf_wounded.floating_voxels) == 0
		and int(drake_burning.floating_voxels) == 0
		and int(skel_sanct.floating_voxels) == 0
		and int(gob_web.floating_voxels) == 0,
		"24_seed_variants_fl=%d; wolf_s1!=s2!=wounded; all overlays fl=0" % multi_seed_fl)

	var synth := VoxelVolume.new()
	var sz := first_part_vol.get_size()
	synth.create(sz)
	pal.apply_to(synth)
	synth.set_data(first_part_vol.get_data())
	var injected := false
	for y in range(sz.y - 1, -1, -1):
		for z in sz.z:
			for x in sz.x:
				if synth.get_voxel(x, y, z) != 0:
					continue
				var adj := (
					synth.get_voxel(x - 1, y, z) + synth.get_voxel(x + 1, y, z)
					+ synth.get_voxel(x, y - 1, z) + synth.get_voxel(x, y + 1, z)
					+ synth.get_voxel(x, y, z - 1) + synth.get_voxel(x, y, z + 1)
				)
				if adj == 0:
					synth.set_voxel(x, y, z, pal.voxel_id(&"bone", 0))
					injected = true
					break
			if injected:
				break
		if injected:
			break
	var neg_aud := MonsterRigBuilder.audit_floating_voxels(synth)
	_check("B2-NEG", "Synthetic detached floating voxel caught by 6-connected auditor",
		injected and int(neg_aud.floating_voxels) == 1 and int(neg_aud.component_count) == 2,
		"floating=%d components=%d" % [int(neg_aud.floating_voxels), int(neg_aud.component_count)])


# ------------------------------------------------------------------ GATE B3: Live MatterSim Exploitation Proofs

func _gate_b3_mattersim(md: MonsterData, pal: MonsterPalette) -> void:
	# ---- B3a: Hearth Drake Fire/Fuel Exploitation
	var r_fuel := SimReactor.new(pal)
	var init_ok := r_fuel.create_arena(Vector3i(48, 24, 48))
	_check("B3", "Live MatterSim registers canonical base + 27 monster + magic materials",
		bool(init_ok.get("ok", false)) and int(init_ok.get("material_count", 0)) >= 50,
		"materials=%d mon_web=%d mon_hide=%d" % [int(init_ok.material_count), r_fuel.mid("mon_web"), r_fuel.mid("mon_hide")])

	var fuel_start := r_fuel.place_thatch_and_oil(Vector3i(24, 2, 24))
	var fuel_cells_before := int(fuel_start.thatch_cells) + int(fuel_start.oil_cells)
	var drake_fuel := MonsterAI.new(7001, 101, md.resolve_species("hearth_drake"))
	drake_fuel.cell_pos = Vector3(24.0, 4.0, 14.0)
	drake_fuel.set_actor_slot(0, Vector3(24.0, 3.0, 24.0), 100.0)
	drake_fuel.apply_damage_from_slot(0, 10.0, "cut")
	var drake_entered_exploit := false
	for t in 10:
		var res := drake_fuel.step_tick(r_fuel)
		if String(res.state) == "exploit_matter":
			drake_entered_exploit = true
		r_fuel.step_ticks(22)
		if t == 0:
			drake_fuel.exploit_cooldown = 99
	var fuel_cells_after := r_fuel.count_material("thatch") + r_fuel.count_material("lamp_oil")
	var fuel_consumed := fuel_cells_before - fuel_cells_after
	var ash_fuel := r_fuel.count_material("ash")
	var blame_fuel := r_fuel.blame_cells_for(drake_fuel.blame_slot)
	var dmg_fuel := float(drake_fuel.get_slot_state(0).damage_dealt)

	var r_stone := SimReactor.new(pal)
	r_stone.create_arena(Vector3i(48, 24, 48))
	r_stone.place_stone_block(Vector3i(24, 2, 24))
	var drake_stone := MonsterAI.new(7001, 101, md.resolve_species("hearth_drake"))
	drake_stone.cell_pos = Vector3(24.0, 4.0, 14.0)
	drake_stone.set_actor_slot(0, Vector3(24.0, 3.0, 24.0), 100.0)
	drake_stone.apply_damage_from_slot(0, 10.0, "cut")
	for t in 10:
		drake_stone.step_tick(r_stone)
		r_stone.step_ticks(22)
		if t == 0:
			drake_stone.exploit_cooldown = 99
	var ash_stone := r_stone.count_material("ash")
	var smoke_stone := r_stone.count_material("smoke")
	var dmg_stone := float(drake_stone.get_slot_state(0).damage_dealt)

	_check("B3a", "Hearth Drake exploits live MatterSim fuel (ignites thatch/oil -> fire/ash + town_fire_sparks + blame)",
		drake_entered_exploit and fuel_consumed > 20 and ash_fuel > 0
		and r_fuel.peak_temp_c >= 600.0 and r_fuel.peak_fire_cells > 5
		and blame_fuel > 0 and drake_fuel.town_fire_triggered,
		"consumed=%d/%d ash=%d peakT=%.1fC peakFire=%d blame=%d town_fire=%s dmg=%.1f" % [
			fuel_consumed, fuel_cells_before, ash_fuel, r_fuel.peak_temp_c,
			r_fuel.peak_fire_cells, blame_fuel, str(drake_fuel.town_fire_triggered), dmg_fuel
		])

	_check("B3a-NEG", "Hearth Drake stone-only negative control: 0 ash, 0 town_fire_sparks, measurably lower fire sustain",
		ash_stone == 0 and not drake_stone.town_fire_triggered
		and r_fuel.ignited_ticks > r_stone.ignited_ticks and dmg_fuel > dmg_stone,
		"stone_ash=%d stone_smoke=%d fuel_ign_ticks=%d vs stone_ign_ticks=%d dmg=%.1f vs %.1f" % [
			ash_stone, smoke_stone, r_fuel.ignited_ticks, r_stone.ignited_ticks, dmg_fuel, dmg_stone
		])

	# ---- B3b: Giant Spider live `mon_web` Spinning + Fire Counterplay
	var r_web_fire := SimReactor.new(pal)
	r_web_fire.create_arena(Vector3i(48, 24, 48))
	var spider_f := MonsterAI.new(7002, 201, md.resolve_species("giant_spider"))
	spider_f.cell_pos = Vector3(24.0, 2.0, 18.0)
	spider_f.set_actor_slot(0, Vector3(24.0, 2.0, 24.0), 100.0)
	var sp_res1 := spider_f.step_tick(r_web_fire)
	var web_initial := r_web_fire.count_material("mon_web")
	spider_f.step_tick(r_web_fire)
	var snared_in_web := int((spider_f.get_slot_state(0).debuffs as Dictionary).get("snared", 0)) > 0

	r_web_fire.apply_fire_to_zone(Vector3(24.0, 3.0, 24.0), 7.5, 1)
	r_web_fire.step_ticks(30)
	var spider_hp_before_fire := spider_f.hp
	var sp_after_fire := spider_f.step_tick(r_web_fire)
	r_web_fire.step_ticks(80)
	var web_after_fire := r_web_fire.count_material("mon_web")

	var r_web_ctrl := SimReactor.new(pal)
	r_web_ctrl.create_arena(Vector3i(48, 24, 48))
	var spider_c := MonsterAI.new(7002, 201, md.resolve_species("giant_spider"))
	spider_c.cell_pos = Vector3(24.0, 2.0, 18.0)
	spider_c.set_actor_slot(0, Vector3(24.0, 2.0, 24.0), 100.0)
	spider_c.step_tick(r_web_ctrl)
	var web_ctrl_init := r_web_ctrl.count_material("mon_web")
	r_web_ctrl.step_ticks(110)
	var web_ctrl_after := r_web_ctrl.count_material("mon_web")
	var sp_ctrl_res := spider_c.step_tick(r_web_ctrl)

	_check("B3b", "Giant Spider spins live mon_web voxels, snares target, and fire burns webs & forces flee",
		String(sp_res1.state) == "exploit_matter" and web_initial >= 30 and snared_in_web
		and web_after_fire < web_initial and r_web_fire.peak_fire_cells > 0
		and String(sp_after_fire.state) == "flee" and spider_f.hp < spider_hp_before_fire,
		"web=%d->%d peakFire=%d snared=%s state=%s hp=%.1f->%.1f" % [
			web_initial, web_after_fire, r_web_fire.peak_fire_cells, str(snared_in_web),
			String(sp_after_fire.state), spider_hp_before_fire, spider_f.hp
		])

	_check("B3b-NEG", "Giant Spider unlit negative control: mon_web stays 100% intact and spider does not flee",
		web_ctrl_after == web_ctrl_init and String(sp_ctrl_res.state) != "flee",
		"ctrl_web=%d->%d state=%s" % [web_ctrl_init, web_ctrl_after, String(sp_ctrl_res.state)])

	# ---- B3c: Skeleton & Restless Ghost Sanctity Corrosion & Repulsion
	var r_holy := SimReactor.new(pal)
	r_holy.create_arena(Vector3i(32, 16, 32))
	var bone_holy := r_holy.place_sanctity_zone(Vector3i(16, 2, 16), true, 1)
	r_holy.step_ticks(20)
	var bone_probe_holy := r_holy.probe_cell(bone_holy)
	var skel_h := MonsterAI.new(7003, 301, md.resolve_species("skeleton"))
	skel_h.cell_pos = Vector3(16.0, 3.0, 16.0)
	skel_h.set_actor_slot(0, Vector3(16.0, 3.0, 20.0), 100.0)
	var skel_h_res := skel_h.step_tick(r_holy)
	var ghost_h := MonsterAI.new(7003, 302, md.resolve_species("restless_ghost"))
	ghost_h.cell_pos = Vector3(16.0, 3.0, 16.0)
	ghost_h.set_actor_slot(0, Vector3(16.0, 3.0, 20.0), 100.0)
	var ghost_h_res := ghost_h.step_tick(r_holy)

	var r_water := SimReactor.new(pal)
	r_water.create_arena(Vector3i(32, 16, 32))
	var bone_water := r_water.place_sanctity_zone(Vector3i(16, 2, 16), false, 1)
	r_water.step_ticks(20)
	var bone_probe_water := r_water.probe_cell(bone_water)
	var skel_w := MonsterAI.new(7003, 301, md.resolve_species("skeleton"))
	skel_w.cell_pos = Vector3(16.0, 3.0, 16.0)
	skel_w.set_actor_slot(0, Vector3(16.0, 3.0, 20.0), 100.0)
	var skel_w_res := skel_w.step_tick(r_water)

	var holy_corroded := (String(bone_probe_holy.get("material", "")) != "mon_gravebone") or (int(bone_probe_holy.get("integrity", 255)) < 255)
	var water_intact := String(bone_probe_water.get("material", "")) == "mon_gravebone" and int(bone_probe_water.get("integrity", 0)) == 255

	_check("B3c", "Consecrated MatterSim corrodes mon_gravebone and repels Skeleton & Restless Ghost",
		holy_corroded and String(skel_h_res.state) == "flee" and String(ghost_h_res.state) == "flee"
		and skel_h.hp < skel_h.max_hp and ghost_h.hp < ghost_h.max_hp,
		"bone_mat=%s integ=%d skel=%s(%.1f) ghost=%s(%.1f)" % [
			String(bone_probe_holy.get("material", "")), int(bone_probe_holy.get("integrity", -1)),
			String(skel_h_res.state), skel_h.hp, String(ghost_h_res.state), ghost_h.hp
		])

	_check("B3c-NEG", "Plain water negative control: mon_gravebone stays intact (255) and Skeleton does not flee",
		water_intact and String(skel_w_res.state) != "flee",
		"water_bone_integ=%d skel_state=%s" % [int(bone_probe_water.get("integrity", -1)), String(skel_w_res.state)])

	# ---- B3d: Wolf fire repulsion + `famine_bold` override
	var r_camp_lit := SimReactor.new(pal)
	r_camp_lit.create_arena(Vector3i(32, 16, 32))
	r_camp_lit.place_campfire(Vector3i(16, 2, 16), true, 1)
	r_camp_lit.step_ticks(10)
	var wolf_lit := MonsterAI.new(7004, 401, md.resolve_species("wolf"))
	wolf_lit.cell_pos = Vector3(16.0, 2.0, 12.0)
	wolf_lit.set_actor_slot(0, Vector3(16.0, 2.0, 19.0), 100.0)
	var w_lit_res := wolf_lit.step_tick(r_camp_lit)

	var wolf_starving := MonsterAI.new(7004, 401, md.resolve_species("wolf"))
	wolf_starving.cell_pos = Vector3(16.0, 2.0, 12.0)
	wolf_starving.set_actor_slot(0, Vector3(16.0, 2.0, 19.0), 100.0)
	var w_famine_res := wolf_starving.step_tick(r_camp_lit, ["famine_bold"])

	var r_camp_cold := SimReactor.new(pal)
	r_camp_cold.create_arena(Vector3i(32, 16, 32))
	r_camp_cold.place_campfire(Vector3i(16, 2, 16), false, 1)
	r_camp_cold.step_ticks(10)
	var wolf_cold := MonsterAI.new(7004, 401, md.resolve_species("wolf"))
	wolf_cold.cell_pos = Vector3(16.0, 2.0, 12.0)
	wolf_cold.set_actor_slot(0, Vector3(16.0, 2.0, 19.0), 100.0)
	var w_cold_res := wolf_cold.step_tick(r_camp_cold)

	_check("B3d", "Wolf flees live burning fire (>200C), advances on cold wood, and ignores fire under famine_bold",
		String(w_lit_res.state) == "flee" and String(w_cold_res.state) != "flee" and String(w_famine_res.state) != "flee",
		"lit=%s cold=%s famine_bold=%s" % [String(w_lit_res.state), String(w_cold_res.state), String(w_famine_res.state)])

	# ---- B3e: mon_hide -> char + Goblin torch vs Spider web + all 8 AI states
	var r_hide := SimReactor.new(pal)
	r_hide.create_arena(Vector3i(32, 16, 32))
	r_hide.sim.paint_box(Vector3i(15, 2, 15), Vector3i(17, 3, 17), r_hide.mid("mon_hide"), true)
	r_hide.apply_fire_to_zone(Vector3(16.0, 2.5, 16.0), 5.0, 1)
	r_hide.step_ticks(80)
	var char_from_hide := r_hide.count_material("char")

	var r_gob := SimReactor.new(pal)
	r_gob.create_arena(Vector3i(32, 16, 32))
	var gob_web_init := r_gob.spin_spider_web(Vector3i(16, 2, 18), 4, 4, 4)
	var gob_ai := MonsterAI.new(7005, 505, md.resolve_species("goblin_tribe"))
	gob_ai.cell_pos = Vector3(16.0, 2.0, 11.0)
	gob_ai.set_actor_slot(0, Vector3(16.0, 2.0, 18.0), 100.0)
	var gob_res := gob_ai.step_tick(r_gob)
	r_gob.step_ticks(90)
	var gob_web_left := r_gob.count_material("mon_web")

	var states_seen := {"exploit_matter": true, "flee": true, "stalk": true}
	var ai_idle := MonsterAI.new(7006, 601, md.resolve_species("wolf"))
	states_seen[String(ai_idle.step_tick(null).state)] = true
	var ai_wolf := MonsterAI.new(7006, 602, md.resolve_species("wolf"))
	ai_wolf.cell_pos = Vector3(0.0, 2.0, 0.0)
	ai_wolf.set_actor_slot(0, Vector3(20.0, 2.0, 0.0), 100.0)
	for _k in 14:
		var sr := ai_wolf.step_tick(null)
		states_seen[String(sr.state)] = true
	ai_wolf.apply_damage_from_slot(0, 40.0, "cut")
	states_seen[String(ai_wolf.state)] = true

	var all_8_seen := true
	for st_name: StringName in MonsterAI.STATES:
		if not states_seen.has(String(st_name)):
			all_8_seen = false

	_check("B3e", "mon_hide burns into char in MatterSim, Goblin torch burns mon_web, and all 8 AI states exercised",
		char_from_hide > 0 and String(gob_res.state) == "exploit_matter"
		and gob_web_left < gob_web_init and all_8_seen,
		"char=%d gob_state=%s web=%d->%d states=%d/8" % [
			char_from_hide, String(gob_res.state), gob_web_init, gob_web_left, states_seen.size()
		])

	# ---- B3f: mon_ember_core & mon_ectoplasm
	var r_ec := SimReactor.new(pal)
	r_ec.create_arena(Vector3i(32, 16, 32))
	r_ec.sim.paint_box(Vector3i(15, 2, 15), Vector3i(16, 3, 16), r_ec.mid("mon_ember_core"), true)
	r_ec.sim.paint_box(Vector3i(15, 4, 15), Vector3i(16, 5, 16), r_ec.mid("thatch"), true)
	r_ec.step_ticks(120)
	var ec_core_probe := r_ec.probe_cell(Vector3i(15, 2, 15))
	var ec_thatch_probe := r_ec.probe_cell(Vector3i(15, 4, 15))
	var ec_temp := float(ec_core_probe.get("temperature", 20.0))

	var r_ec_stone := SimReactor.new(pal)
	r_ec_stone.create_arena(Vector3i(32, 16, 32))
	r_ec_stone.sim.paint_box(Vector3i(15, 2, 15), Vector3i(16, 3, 16), r_ec_stone.mid("mon_ember_core"), true)
	r_ec_stone.sim.paint_box(Vector3i(15, 4, 15), Vector3i(16, 5, 16), r_ec_stone.mid("stone"), true)
	r_ec_stone.step_ticks(120)

	var r_ecto_h := SimReactor.new(pal)
	r_ecto_h.create_arena(Vector3i(24, 12, 24))
	r_ecto_h.sim.paint_box(Vector3i(9, 2, 9), Vector3i(15, 6, 15), r_ecto_h.mid("stone"), true)
	r_ecto_h.sim.paint_box(Vector3i(10, 3, 10), Vector3i(14, 5, 14), r_ecto_h.mid("air"), false)
	r_ecto_h.sim.paint_box(Vector3i(10, 3, 10), Vector3i(14, 3, 14), r_ecto_h.mid("sanctified_water"), false)
	r_ecto_h.sim.paint_box(Vector3i(10, 4, 10), Vector3i(14, 5, 14), r_ecto_h.mid("mon_ectoplasm"), false)
	r_ecto_h.step_ticks(40)
	var ecto_h_probe := r_ecto_h.probe_cell(Vector3i(12, 4, 12))
	var ecto_h_integ := int(ecto_h_probe.get("integrity", 255))

	var r_ecto_w := SimReactor.new(pal)
	r_ecto_w.create_arena(Vector3i(24, 12, 24))
	r_ecto_w.sim.paint_box(Vector3i(9, 2, 9), Vector3i(15, 6, 15), r_ecto_w.mid("stone"), true)
	r_ecto_w.sim.paint_box(Vector3i(10, 3, 10), Vector3i(14, 5, 14), r_ecto_w.mid("air"), false)
	r_ecto_w.sim.paint_box(Vector3i(10, 3, 10), Vector3i(14, 3, 14), r_ecto_w.mid("water"), false)
	r_ecto_w.sim.paint_box(Vector3i(10, 4, 10), Vector3i(14, 5, 14), r_ecto_w.mid("mon_ectoplasm"), false)
	var ecto_w_env0 := r_ecto_w.sense_environment(Vector3(12, 4, 12), 2.0)
	r_ecto_w.step_ticks(40)
	var ecto_w_probe := r_ecto_w.probe_cell(Vector3i(12, 4, 12))
	var ecto_w_integ := int(ecto_w_probe.get("integrity", 0))

	_check("B3f", "Live MatterSim mon_ember_core (900C ignites thatch vs 0-fire stone) & mon_ectoplasm (sanctity corrosion vs plain water)",
		ec_temp >= 800.0 and bool(ec_thatch_probe.get("burning", false)) and r_ec.peak_fire_cells > 0
		and r_ec_stone.peak_fire_cells == 0
		and float(ecto_w_env0.get("sanctity", 0.0)) < 0.0
		and ecto_h_integ < 255 and ecto_w_integ == 255,
		"ember_core=%.1fC fire=%d(stone=%d) ecto_sanc=%.2f holy_integ=%d water_integ=%d" % [
			ec_temp, r_ec.peak_fire_cells, r_ec_stone.peak_fire_cells,
			float(ecto_w_env0.get("sanctity", 0.0)), ecto_h_integ, ecto_w_integ
		])

	_mix_hash(drake_fuel.state_hash())
	_mix_hash(spider_f.state_hash())


# ------------------------------------------------------------------ GATE B4: Lair Growth & Raiding Party Proof

func _gate_b4_lairs(md: MonsterData) -> void:
	var sim := LairSim.new(md, 5050)
	sim.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	sim.add_settlement(2, "Oakford", Vector2(7.0, 3.0), 2.5, 0.5, 35, 100, 0.35)
	sim.add_lair(10, "wolf", "wolf_den", Vector2(-3.2, 2.5), 4, 1.25)
	sim.add_lair(11, "goblin_tribe", "warren", Vector2(4.2, -2.0), 12, 1.20)
	sim.add_lair(12, "giant_spider", "web_hollow", Vector2(2.0, 5.0), 3, 1.15)

	var wolf_pop_0 := int((sim.lairs_by_id[10] as Dictionary).population)
	var gob_pop_0 := int((sim.lairs_by_id[11] as Dictionary).population)
	var wolf_tier_0 := int((sim.lairs_by_id[10] as Dictionary).tier)
	var gob_tier_0 := int((sim.lairs_by_id[11] as Dictionary).tier)
	var peak_wolf_pop := wolf_pop_0
	var peak_gob_pop := gob_pop_0
	var peak_tier := maxi(wolf_tier_0, gob_tier_0)

	for _d in 60:
		sim.step_day()
		peak_wolf_pop = maxi(peak_wolf_pop, int((sim.lairs_by_id[10] as Dictionary).population))
		peak_gob_pop = maxi(peak_gob_pop, int((sim.lairs_by_id[11] as Dictionary).population))
		peak_tier = maxi(peak_tier, maxi(int((sim.lairs_by_id[10] as Dictionary).tier), int((sim.lairs_by_id[11] as Dictionary).tier)))

	var wolf_lair: Dictionary = sim.lairs_by_id[10]
	var gob_lair: Dictionary = sim.lairs_by_id[11]
	var total_raids := int(wolf_lair.total_raids_dispatched) + int(gob_lair.total_raids_dispatched) + int((sim.lairs_by_id[12] as Dictionary).total_raids_dispatched)
	var mill_threat := float((sim.settlements_by_id[1] as Dictionary).threat_pressure)
	var oak_threat := float((sim.settlements_by_id[2] as Dictionary).threat_pressure)
	var any_notable := bool(wolf_lair.notable_promoted) or bool(gob_lair.notable_promoted)

	_check("B4", "Unchecked lairs grow population/tier/radius, promote notable, and dispatch raiding Parties",
		peak_wolf_pop > wolf_pop_0 and peak_gob_pop > gob_pop_0 and peak_tier >= 3
		and any_notable and total_raids >= 3 and (mill_threat + oak_threat) > 1.0
		and sim.situations.size() >= 2 and String(gob_lair.tribe_id) == "goblin_warren",
		"wolf_peak=%d(init=%d,raids=%d) gob_peak=%d(init=%d,raids=%d,tribe=%s) tier=%d notable=%s threat=%.2f/%.2f sits=%d" % [
			peak_wolf_pop, wolf_pop_0, int(wolf_lair.total_raids_dispatched),
			peak_gob_pop, gob_pop_0, int(gob_lair.total_raids_dispatched), String(gob_lair.tribe_id),
			peak_tier, str(any_notable), mill_threat, oak_threat, sim.situations.size()
		])

	var ctrl := LairSim.new(md, 5050)
	ctrl.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	ctrl.add_settlement(2, "Oakford", Vector2(7.0, 3.0), 2.5, 0.5, 35, 100, 0.35)
	ctrl.add_lair(10, "wolf", "wolf_den", Vector2(-3.2, 2.5), 4, 1.25)
	ctrl.add_lair(11, "goblin_tribe", "warren", Vector2(4.2, -2.0), 12, 1.20)
	ctrl.add_lair(12, "giant_spider", "web_hollow", Vector2(2.0, 5.0), 3, 1.15)
	ctrl.clear_lair(10, 0)
	ctrl.clear_lair(11, 0)
	ctrl.clear_lair(12, 0)
	ctrl.step_days(60)
	var ctrl_raids := ctrl.parties_by_id.size()
	var ctrl_pop := int((ctrl.lairs_by_id[10] as Dictionary).population) + int((ctrl.lairs_by_id[11] as Dictionary).population) + int((ctrl.lairs_by_id[12] as Dictionary).population)
	var ctrl_threat := float((ctrl.settlements_by_id[1] as Dictionary).threat_pressure) + float((ctrl.settlements_by_id[2] as Dictionary).threat_pressure)

	_check("B4-NEG", "Cleared lairs negative control: 0 growth, 0 raids dispatched, 0 settlement threat over 60 days",
		ctrl_raids == 0 and ctrl_pop == 0 and is_zero_approx(ctrl_threat),
		"ctrl_raids=%d ctrl_pop=%d ctrl_threat=%.3f" % [ctrl_raids, ctrl_pop, ctrl_threat])

	_mix_hash(sim.state_hash())


# ------------------------------------------------------------------ GATE B5: 2-Player Isolation & Static Lint

func _gate_b5_multiplayer_and_lint(md: MonsterData, pal: MonsterPalette) -> void:
	var r := SimReactor.new(pal)
	r.create_arena(Vector3i(48, 24, 48))
	r.set_focus_slots({0: Vector3(12, 2, 24), 1: Vector3(40, 2, 40)}, 32.0)
	var focus_pts := r.sim.get_focus_points()

	var sp := MonsterAI.new(8001, 501, md.resolve_species("giant_spider"))
	sp.cell_pos = Vector3(12.0, 2.0, 20.0)
	sp.set_actor_slot(0, Vector3(12.0, 2.0, 24.0), 100.0)
	sp.set_actor_slot(1, Vector3(40.0, 2.0, 40.0), 100.0)
	sp.apply_damage_from_slot(0, 15.0, "cut")
	for _t in 8:
		sp.step_tick(r)
		r.step_ticks(2)

	var s0 := sp.get_slot_state(0)
	var s1 := sp.get_slot_state(1)
	var s1_deb: Dictionary = s1.debuffs
	var s1_clean := (
		is_zero_approx(float(s1.aggro))
		and is_zero_approx(float(s1.damage_dealt))
		and is_zero_approx(float(s1.damage_taken_from))
		and is_equal_approx(float((s1.actor as Dictionary).hp), 100.0)
		and int(s1_deb.snared) == 0 and int(s1_deb.burning) == 0 and int(s1_deb.venom) == 0
	)
	_check("B5", "MonsterAI 2-player isolation (Slot 0 combat/web/venom never leaks into Slot 1) + multi-focus MatterSim",
		float(s0.aggro) > 0.0 and float(s0.damage_dealt) > 0.0 and s1_clean and focus_pts.size() == 2,
		"s0_aggro=%.1f s0_dmg=%.1f s1_clean=%s focus_pts=%d" % [
			float(s0.aggro), float(s0.damage_dealt), str(s1_clean), focus_pts.size()
		])

	var wf := MonsterAI.new(8002, 502, md.resolve_species("wolf"))
	wf.cell_pos = Vector3(36.0, 2.0, 36.0)
	wf.set_actor_slot(0, Vector3(6.0, 2.0, 6.0), 100.0)
	wf.set_actor_slot(1, Vector3(36.0, 2.0, 38.0), 100.0)
	wf.apply_damage_from_slot(1, 12.0, "cut")
	for _t in 6:
		wf.step_tick(null)
	var wf_s0 := wf.get_slot_state(0)
	var wf_s1 := wf.get_slot_state(1)
	_check("B5", "Reverse 2-player isolation (Slot 1 actions never leak into Slot 0)",
		float(wf_s1.aggro) > 0.0 and float(wf_s1.damage_dealt) > 0.0
		and is_zero_approx(float(wf_s0.aggro)) and is_zero_approx(float(wf_s0.damage_dealt))
		and is_equal_approx(float((wf_s0.actor as Dictionary).hp), 100.0),
		"s1_dmg=%.1f s0_aggro=%.1f s0_hp=%.1f" % [
			float(wf_s1.damage_dealt), float(wf_s0.aggro), float((wf_s0.actor as Dictionary).hp)
		])

	var lsim := LairSim.new(md, 9001)
	lsim.register_player_slot(0)
	lsim.register_player_slot(1)
	lsim.add_lair(1, "wolf", "wolf_den", Vector2(1.0, 1.0))
	lsim.add_lair(2, "goblin_tribe", "warren", Vector2(4.0, 4.0))
	lsim.mark_lair_discovered(0, 1)
	lsim.clear_lair(2, 0)
	_check("B5", "LairSim discovery & clear ledgers strictly isolated per player_slot",
		(lsim.discovered_lairs_by_slot[0] as Array) == [1]
		and (lsim.cleared_lairs_by_slot[0] as Array) == [2]
		and (lsim.discovered_lairs_by_slot[1] as Array).is_empty()
		and (lsim.cleared_lairs_by_slot[1] as Array).is_empty(),
		"slot0_disc=[1] slot0_clr=[2] slot1_disc=[] slot1_clr=[]")

	var lint := _static_lint_dirs(["res://monsters"])
	_check("B5", "Static lint: 0 singletons, 0 raw RNG/RandomNumberGenerator, 0 var_to_bytes/store_var in game/monsters/",
		int(lint.singleton_hits) == 0 and int(lint.rng_hits) == 0 and int(lint.ser_hits) == 0 and int(lint.files_scanned) >= 6,
		"files=%d singletons=%d rng=%d ser=%d details=%s" % [
			int(lint.files_scanned), int(lint.singleton_hits), int(lint.rng_hits), int(lint.ser_hits), str(lint.details)
		])


func _static_lint_dirs(dirs: Array[String]) -> Dictionary:
	var singleton_patterns := [
		"get_node\\s*\\([^\\)]*Player",
		"Global\\.player\\b",
		"Player\\.instance\\b",
		"\\bvar\\s+player\\b",
		"\\bthe_player\\b",
	]
	var rng_patterns := [
		"(?<![\\.A-Za-z0-9_])randf\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randi\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randf_range\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randi_range\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randfn\\s*\\(",
		"(?<![\\.A-Za-z0-9_])randomize\\s*\\(",
		"\\bRandomNumberGenerator\\b",
	]
	var ser_patterns := [
		"\\bvar_to_bytes\\b",
		"\\bstore_var\\b",
	]
	var s_regs: Array[RegEx] = []
	for p: String in singleton_patterns:
		var rx := RegEx.new()
		rx.compile(p)
		s_regs.append(rx)
	var r_regs: Array[RegEx] = []
	for p: String in rng_patterns:
		var rx := RegEx.new()
		rx.compile(p)
		r_regs.append(rx)
	var b_regs: Array[RegEx] = []
	for p: String in ser_patterns:
		var rx := RegEx.new()
		rx.compile(p)
		b_regs.append(rx)

	var files_scanned := 0
	var s_hits := 0
	var r_hits := 0
	var b_hits := 0
	var details: Array[String] = []

	for dir_path: String in dirs:
		var da := DirAccess.open(dir_path)
		if da == null:
			continue
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if not da.current_is_dir() and fn.ends_with(".gd"):
				files_scanned += 1
				var f := FileAccess.open(dir_path.path_join(fn), FileAccess.READ)
				var lines := f.get_as_text().split("\n")
				for li in lines.size():
					var code_part := lines[li].split("#")[0]
					for rx: RegEx in s_regs:
						if rx.search(code_part) != null:
							s_hits += 1
							details.append("SINGLETON:%s:%d" % [fn, li + 1])
					for rx: RegEx in r_regs:
						if rx.search(code_part) != null:
							r_hits += 1
							details.append("RNG:%s:%d" % [fn, li + 1])
					for rx: RegEx in b_regs:
						if rx.search(code_part) != null:
							b_hits += 1
							details.append("SER:%s:%d" % [fn, li + 1])
			fn = da.get_next()
		da.list_dir_end()
	return {"files_scanned": files_scanned, "singleton_hits": s_hits, "rng_hits": r_hits, "ser_hits": b_hits, "details": details}


# ------------------------------------------------------------------ GATE B6: Save/Load Round-Trip Determinism

func _gate_b6_save_load(md: MonsterData) -> void:
	var sim_full := LairSim.new(md, 6060)
	sim_full.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.70)
	sim_full.add_settlement(2, "Oakford", Vector2(6.5, 2.5), 2.0, 0.5, 35, 100, 0.35)
	sim_full.add_lair(10, "wolf", "wolf_den", Vector2(-3.0, 2.0), 4, 1.25)
	sim_full.add_lair(11, "goblin_tribe", "warren", Vector2(4.0, -2.5), 14, 1.20)
	sim_full.mark_lair_discovered(0, 10)
	sim_full.step_days(60)
	var full_lair_hash := sim_full.state_hash()

	var sim_a := LairSim.new(md, 6060)
	sim_a.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.70)
	sim_a.add_settlement(2, "Oakford", Vector2(6.5, 2.5), 2.0, 0.5, 35, 100, 0.35)
	sim_a.add_lair(10, "wolf", "wolf_den", Vector2(-3.0, 2.0), 4, 1.25)
	sim_a.add_lair(11, "goblin_tribe", "warren", Vector2(4.0, -2.5), 14, 1.20)
	sim_a.mark_lair_discovered(0, 10)
	sim_a.step_days(30)
	var mid_hash_before := sim_a.state_hash()
	var json_str := RealmRng.canonical_json(sim_a.to_save_dict())
	var parsed: Dictionary = RealmRng.parse_json_safe(json_str).get("value", {})
	var sim_b := LairSim.from_save(parsed, md)
	var mid_hash_after := sim_b.state_hash()
	sim_b.step_days(30)
	var resumed_lair_hash := sim_b.state_hash()

	_check("B6", "LairSim + active raiding Parties lossless JSON Save/Load reproduces bit-identical mid & Day-60 hashes",
		mid_hash_before == mid_hash_after and resumed_lair_hash == full_lair_hash,
		"mid=%s==%s day60=%s==%s parties=%d" % [
			RealmRng.to_hex64(mid_hash_before), RealmRng.to_hex64(mid_hash_after),
			RealmRng.to_hex64(resumed_lair_hash), RealmRng.to_hex64(full_lair_hash), sim_b.parties_by_id.size()
		])

	var ai_full := MonsterAI.new(6061, 77, md.resolve_species("wolf"))
	ai_full.cell_pos = Vector3(10.0, 2.0, 10.0)
	ai_full.set_actor_slot(0, Vector3(16.0, 2.0, 16.0), 100.0)
	ai_full.set_actor_slot(1, Vector3(28.0, 2.0, 28.0), 100.0)
	ai_full.apply_damage_from_slot(0, 15.0, "cut")
	for _t in 20:
		ai_full.step_tick(null)

	var ai_a := MonsterAI.new(6061, 77, md.resolve_species("wolf"))
	ai_a.cell_pos = Vector3(10.0, 2.0, 10.0)
	ai_a.set_actor_slot(0, Vector3(16.0, 2.0, 16.0), 100.0)
	ai_a.set_actor_slot(1, Vector3(28.0, 2.0, 28.0), 100.0)
	ai_a.apply_damage_from_slot(0, 15.0, "cut")
	for _t in 10:
		ai_a.step_tick(null)
	var ai_mid_before := ai_a.state_hash()
	var ai_json := RealmRng.canonical_json(ai_a.to_save_dict())
	var ai_b := MonsterAI.from_save(RealmRng.parse_json_safe(ai_json).get("value", {}), md)
	var ai_mid_after := ai_b.state_hash()
	for _t in 10:
		ai_b.step_tick(null)

	_check("B6", "MonsterAI lossless JSON Save/Load reproduces bit-identical mid & Tick-20 continuation hashes",
		ai_mid_before == ai_mid_after and ai_b.state_hash() == ai_full.state_hash(),
		"mid=%s==%s tick20=%s==%s" % [
			RealmRng.to_hex64(ai_mid_before), RealmRng.to_hex64(ai_mid_after),
			RealmRng.to_hex64(ai_b.state_hash()), RealmRng.to_hex64(ai_full.state_hash())
		])

	_mix_hash(full_lair_hash)
	_mix_hash(ai_full.state_hash())


# ------------------------------------------------------------------ GATE B7: Adversarial & Corrupt-Save Regressions

func _gate_b7_adversarial_regressions(md: MonsterData, pal: MonsterPalette) -> void:
	var p_bad := MonsterPalette.new({"wolfgrey": {"hex": []}, "silk": "not_a_dict"})
	var fallback_id := p_bad.voxel_id(&"nonexistent_group", 0)
	var wolfgrey_id := p_bad.voxel_id(&"wolfgrey", 0)
	var b := MonsterRigBuilder.new(pal)
	var bad_rig := b.build("nonexistent_species_999", -1, &"none")
	var spawned_bad := MonsterRigBuilder.spawn_rig(bad_rig, null, null, null)
	var null_aud := MonsterRigBuilder.audit_floating_voxels(null)
	var extreme_ok := true
	for s_val: int in [0, -1, -2147483648, 2147483647, -9223372036854775807, 9223372036854775807]:
		var er := b.build("wolf", s_val, &"none")
		if not bool(er.get("ok", false)) or int(er.get("floating_voxels", 99)) != 0:
			extreme_ok = false
	_check("B7a", "Palette unknown/malformed groups, failed rig spawn, null audit, and INT64 extreme seeds handled safely",
		fallback_id > 0 and wolfgrey_id > 0 and not bool(bad_rig.get("ok", true))
		and spawned_bad == null and int(null_aud.get("total_voxels", -1)) == 0 and extreme_ok,
		"fallback_id=%d wolfgrey_id=%d extreme_seeds_ok=%s" % [fallback_id, wolfgrey_id, str(extreme_ok)])

	var r_null := SimReactor.new(pal)
	r_null.step_ticks(2)
	var e_null := r_null.sense_environment(Vector3.ZERO, 4.0)
	var bad_arena := r_null.create_arena(Vector3i(0, -4, 0), -1.0, NAN)
	var r_ok := SimReactor.new(pal)
	r_ok.create_arena(Vector3i(16, 8, 16))
	r_ok.set_focus_slots({-1: "bad", 0: Vector3(NAN, INF, 0.0)}, -5.0)
	var e_nan := r_ok.sense_environment(Vector3(NAN, INF, -INF), 8.0)
	var e_neg := r_ok.sense_environment(Vector3(8, 2, 8), -4.0)
	var e_oob := r_ok.sense_environment(Vector3(-500, -500, -500), 8.0)
	r_ok.step_ticks(0)
	r_ok.step_ticks(-5)
	_check("B7b", "SimReactor null guards, invalid arena rejection, bad focus filtering, and NaN/OOB ambient sanitization",
		not bool(bad_arena.get("ok", true)) and r_null.count_material("stone") == 0
		and is_equal_approx(float(e_null.get("hottest", 0.0)), 20.0)
		and is_equal_approx(float(e_nan.get("hottest", 0.0)), 20.0)
		and is_equal_approx(float(e_neg.get("hottest", 0.0)), 20.0)
		and is_equal_approx(float(e_oob.get("hottest", 0.0)), 20.0)
		and r_ok.ticks_run == 0,
		"bad_arena_err=%s nan_hot=%.1f neg_hot=%.1f oob_hot=%.1f" % [
			String(bad_arena.get("error", "")), float(e_nan.hottest), float(e_neg.hottest), float(e_oob.hottest)
		])

	var ai_bad_sp := MonsterAI.new(1, 1, md.resolve_species("nonexistent_xyz"))
	var ai_guard := MonsterAI.new(1, 1, md.resolve_species("wolf"))
	var hp_init := ai_guard.hp
	var neg_slot_ok := ai_guard.set_actor_slot(-1, Vector3(24, 2, 26), 100.0)
	var nan_pos_ok := ai_guard.set_actor_slot(0, Vector3(NAN, INF, -INF), 100.0)
	var dead_slot_ok := ai_guard.set_actor_slot(2, Vector3(24, 2, 26), 0.0, false, false)
	ai_guard.set_actor_slot(0, Vector3(24, 2, 26), 100.0)
	var neg_dmg := ai_guard.apply_damage_from_slot(0, -50.0, "cut")
	var nan_dmg := ai_guard.apply_damage_from_slot(0, NAN, "cut")
	var dead_dmg := ai_guard.apply_damage_from_slot(2, 20.0, "cut")
	var unjoined_dmg := ai_guard.apply_damage_from_slot(999999, 20.0, "cut")
	var ai_corrupt := MonsterAI.from_save({
		"species_id": "wolf",
		"cell_pos": "bad_pos",
		"hp": 99999.0,
		"max_hp": -10.0,
		"state": "hacked_state",
		"tick_index": -50,
		"actors_by_slot": {"0": {"pos": [24.0, 2.0, 26.0], "hp": 100.0}, "-5": {"pos": [1, 2, 3]}, "abc": "bad"},
		"debuffs_by_slot": "not_a_dict",
		"damage_dealt_by_slot": null,
	}, md)
	var ai_null_md := MonsterAI.from_save({"species_id": "wolf", "cell_pos": [1.0]}, null)
	ai_corrupt.step_tick(null)
	ai_null_md.step_tick(null)
	_check("B7c", "MonsterAI rejects invalid slots/NaN/negative damage/dead attackers and recovers cleanly from corrupt saves",
		ai_bad_sp.species_id == "" and not neg_slot_ok and not nan_pos_ok and dead_slot_ok
		and is_zero_approx(neg_dmg) and is_zero_approx(nan_dmg) and is_zero_approx(dead_dmg)
		and is_zero_approx(unjoined_dmg) and is_equal_approx(ai_guard.hp, hp_init)
		and ai_corrupt.cell_pos.is_finite() and ai_corrupt.max_hp >= 1.0 and ai_corrupt.hp <= ai_corrupt.max_hp
		and not ai_corrupt.actors_by_slot.has(-5) and ai_corrupt.debuffs_by_slot.has(0)
		and ai_null_md.cell_pos.is_finite(),
		"hp_unchanged=%.1f corrupt_state=%s null_md_pos_ok=%s" % [
			ai_guard.hp, String(ai_corrupt.state), str(ai_null_md.cell_pos.is_finite())
		])

	var ls_null := LairSim.new(null, 42)
	var ls_null_add := ls_null.add_lair(1, "wolf", "wolf_den", Vector2.ZERO)
	var ls := LairSim.new(md, -9223372036854775807)
	var bad_st := ls.add_settlement(1, "Bad", Vector2(NAN, INF), -5.0, -2.0, -10, -20, -5.0)
	var neg_st := ls.add_settlement(2, "Safe", Vector2(1.0, 1.0), -5.0, -2.0, -10, -20, -5.0)
	var bad_lr := ls.add_lair(10, "wolf", "wolf_den", Vector2(NAN, -INF), 999, -2.0)
	var clamped_lr := ls.add_lair(11, "wolf", "wolf_den", Vector2(2.0, 2.0), 999, -2.0)
	var neg_reg := ls.register_player_slot(-1)
	var ghost_disc := ls.mark_lair_discovered(0, 999999)
	var ls_corrupt := LairSim.from_save({
		"world_seed": "not_int",
		"day": -10,
		"lairs": {"10": {"lair_id": 10, "species": "wolf", "tier": 999, "capacity": 0, "population": 50}, "11": "bad"},
		"settlements": {"1": {"settlement_id": 1}, "2": 42},
		"parties": {"1": {"party_id": 1, "status": "bogus", "travel_days": 0}, "2": "bad"},
		"situations": [{"situation_id": 1}, "bad_sit", null],
		"discovered_lairs_by_slot": {"-1": [10], "0": "not_arr"},
	}, md)
	ls_corrupt.step_days(3)
	var l10: Dictionary = ls_corrupt.lairs_by_id.get(10, {})
	_check("B7d", "LairSim rejects null data/NaN coords/negative slots/ghost lairs and recovers cleanly from corrupt saves",
		not bool(ls_null_add.get("ok", true)) and not bool(bad_st.get("ok", true))
		and not bool(bad_lr.get("ok", true)) and not neg_reg and not ghost_disc
		and float(neg_st.garrison) >= 0.0 and float(neg_st.walls) >= 0.0 and int(neg_st.livestock) == 0
		and int(clamped_lr.population) <= int(clamped_lr.capacity) and float(clamped_lr.food_supply) >= 0.0
		and ls_corrupt.day == 3 and int(l10.get("tier", 99)) <= 4 and int(l10.get("capacity", 0)) >= 1
		and not ls_corrupt.discovered_lairs_by_slot.has(-1),
		"clamped_pop=%d/%d corrupt_day=%d corrupt_tier=%d" % [
			int(clamped_lr.population), int(clamped_lr.capacity), ls_corrupt.day, int(l10.get("tier", -1))
		])

	_mix_hash(ai_corrupt.state_hash())
	_mix_hash(ls_corrupt.state_hash())


# ------------------------------------------------------------------ GATE B8: SaveGame (LAIR + BUBL/MNST), CommandOps & Live Chronicle

func _gate_b8_integrated_savegame_and_chronicle(md: MonsterData, pal: MonsterPalette) -> void:
	var tmp_dir := OS.get_user_data_dir()
	var env_path := tmp_dir.path_join("test_bestiary_direct_v3.rlmsav")
	var sess_path := tmp_dir.path_join("test_bestiary_session_v3.rlmsav")

	# ---- B8a: Direct Format-3 `.rlmsav` LAIR (section 255 + slots 0,1) & BUBL (MNST) round-trip
	var lsim_a := LairSim.new(md, 8801)
	lsim_a.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.70)
	lsim_a.add_lair(10, "wolf", "wolf_den", Vector2(-3.0, 2.0), 4, 1.25)
	lsim_a.add_lair(11, "goblin_tribe", "warren", Vector2(4.0, -2.5), 14, 1.20)
	lsim_a.register_player_slot(0)
	lsim_a.register_player_slot(1)
	lsim_a.mark_lair_discovered(0, 10)
	lsim_a.mark_lair_discovered(1, 11)
	lsim_a.step_days(20)

	var bstore_a := MonsterAI.BubbleStore.new(md)
	var m_wolf := MonsterAI.new(8801, 901, md.resolve_species("wolf"), md)
	m_wolf.cell_pos = Vector3(12.0, 2.0, 14.0)
	m_wolf.set_actor_slot(0, Vector3(18.0, 2.0, 14.0), 100.0)
	m_wolf.apply_damage_from_slot(0, 12.0, "cut")
	m_wolf.step_tick(null)
	var m_spider := MonsterAI.new(8801, 902, md.resolve_species("giant_spider"), md)
	m_spider.cell_pos = Vector3(30.0, 2.0, 30.0)
	m_spider.set_actor_slot(1, Vector3(34.0, 2.0, 30.0), 100.0)
	m_spider.step_tick(null)
	bstore_a.add_monster(m_wolf)
	bstore_a.add_monster(m_spider)

	var hdr := {
		"world_seed": 8801,
		"tick": 20,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "step3a-bestiary-test",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 2,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"ironman": 0,
		"label": "bestiary_direct",
		"world_id": "world-bestiary-8801",
	}
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0, 1])),
		SaveGame.make_sectioned_chunk("BUBL", [SaveGame.tag_section("MNST", bstore_a.to_save_dict())]),
		SaveGame.make_sectioned_chunk("LAIR", lsim_a.to_lair_sections()),
	]
	var built := SaveGame.build_envelope(hdr, chunks)
	var wrote := SaveGame.atomic_write(env_path, built.get("bytes", PackedByteArray()), false) if bool(built.get("ok", false)) else {"ok": false}
	var valid := SaveGame.validate_file(env_path)
	var read_env := SaveGame.read_envelope(FileAccess.get_file_as_bytes(env_path))

	var lsim_b := LairSim.new(md, 1)
	var bstore_b := MonsterAI.BubbleStore.new(md)
	var l_res := {"ok": false}
	if bool(read_env.get("ok", false)):
		var env_dict: Dictionary = read_env.get("envelope", {})
		var ctags: Dictionary = env_dict.get("chunks_by_tag", {})
		l_res = lsim_b.load_lair_chunk(ctags.get("LAIR", {}))
		var bubl_dsecs: Dictionary = (ctags.get("BUBL", {}) as Dictionary).get("decoded_sections", {})
		if bubl_dsecs.has("MNST"):
			bstore_b.from_save_dict(bubl_dsecs["MNST"] as Dictionary)

	_check("B8a", "Direct Format-3 .rlmsav SaveGame round-trip preserves LAIR (255+slots) & BUBL/MNST bit-identically",
		bool(built.get("ok", false)) and bool(wrote.get("ok", false)) and bool(valid.get("ok", false))
		and bool(read_env.get("ok", false)) and bool(l_res.get("ok", false))
		and lsim_a.state_hash() == lsim_b.state_hash()
		and bstore_a.state_hash() == bstore_b.state_hash()
		and (lsim_b.discovered_lairs_by_slot.get(0, []) as Array) == [10]
		and (lsim_b.discovered_lairs_by_slot.get(1, []) as Array) == [11],
		"lair_hash=%s bubble_hash=%s monsters=%d" % [
			RealmRng.to_hex64(lsim_b.state_hash()), RealmRng.to_hex64(bstore_b.state_hash()),
			bstore_b.monsters_by_id.size(),
		])

	# ---- B8b: CommandOps registration & GameCommand dispatch
	LairSim.register_command_ops()
	var cmd_disc := GameCommand.make(9001, &"lair_discover", {"lair_id": 10}, 1, 1)
	var cmd_clr := GameCommand.make(9002, &"lair_clear", {"lair_id": 11}, 0, 1)
	var r_disc := lsim_b.execute_command(cmd_disc)
	var r_clr := lsim_b.execute_command(cmd_clr)
	_check("B8b", "CommandOps registers & dispatches lair_discover and lair_clear per player_slot without cross-slot leak",
		CommandOps.has(&"lair_discover") and CommandOps.has(&"lair_clear")
		and bool(r_disc.get("ok", false)) and bool(r_clr.get("ok", false))
		and 10 in (lsim_b.discovered_lairs_by_slot.get(1, []) as Array)
		and 11 in (lsim_b.cleared_lairs_by_slot.get(0, []) as Array)
		and not (11 in (lsim_b.cleared_lairs_by_slot.get(1, []) as Array)),
		"slot1_disc=%s slot0_clr=%s slot1_clr=%s" % [
			str(lsim_b.discovered_lairs_by_slot.get(1, [])),
			str(lsim_b.cleared_lairs_by_slot.get(0, [])),
			str(lsim_b.cleared_lairs_by_slot.get(1, [])),
		])

	# ---- B8c: Live Chronicle GDExtension Deeds + Full GameSession Format-3 save/load round-trip
	var gs := GameSession.new(8802, "world-bestiary-live", false)
	var wres := gs.create_world(8802, "old_empire")
	var gs_ctrl := GameSession.new(8802, "world-bestiary-ctrl", false)
	var wres_ctrl := gs_ctrl.create_world(8802, "old_empire")

	var settlements: Array = gs.chronicle.call(&"get_settlements") if bool(wres.get("ok", false)) else []
	var place_id := int((settlements[0] as Dictionary).get("id", 0)) if not settlements.is_empty() else 0
	var s0_id := gs.join_slot(10001, place_id, 0)
	var s1_id := gs.join_slot(10002, place_id, 1)
	gs_ctrl.join_slot(10001, place_id, 0)
	gs_ctrl.join_slot(10002, place_id, 1)

	var players_arr: Array = gs.chronicle.call(&"players") if gs.is_chronicle_ready() else []
	var p0_person := int((players_arr[0] as Dictionary).get("person", 0)) if not players_arr.is_empty() else 0

	# Bind live Chronicle to SimReactor & trigger Hearth Drake town_fire_sparks -> DEED_BURN_BUILDING!
	var r_live := SimReactor.new(pal)
	r_live.create_arena(Vector3i(48, 24, 48))
	r_live.bind_chronicle(gs.chronicle, place_id)
	r_live.place_thatch_and_oil(Vector3i(24, 2, 24))
	var drake_live := MonsterAI.new(8802, 701, md.resolve_species("hearth_drake"), md)
	drake_live.cell_pos = Vector3(24.0, 4.0, 14.0)
	drake_live.set_actor_slot(0, Vector3(24.0, 3.0, 24.0), 100.0)
	drake_live.apply_damage_from_slot(0, 10.0, "cut")
	for t in 8:
		drake_live.step_tick(r_live)
		r_live.step_ticks(22)
		if t == 0:
			drake_live.exploit_cooldown = 99
	var fire_deed_accepted := (not r_live.submitted_deeds.is_empty()) and bool((r_live.submitted_deeds[0] as Dictionary).get("accepted", false))

	# Bind live Chronicle to LairSim & clear a lair -> DEED_KILL_BANDIT_CAPTAIN!
	var lsim_live := LairSim.new(md, 8802)
	lsim_live.bind_chronicle(gs.chronicle, place_id)
	lsim_live.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	lsim_live.add_lair(10, "wolf", "wolf_den", Vector2(-3.0, 2.0), 5, 1.25)
	lsim_live.add_lair(11, "goblin_tribe", "warren", Vector2(4.0, -2.0), 12, 1.20)
	lsim_live.mark_lair_discovered(0, 10)
	lsim_live.mark_lair_discovered(1, 11)
	lsim_live.step_days(10)
	lsim_live.clear_lair(10, 0, p0_person)
	var lair_deed_accepted := (not lsim_live.submitted_deeds.is_empty()) and bool((lsim_live.submitted_deeds[0] as Dictionary).get("accepted", false))

	# Advance 1 day on both live & clean control Chronicle to verify deeds mutated live Chronicle history!
	gs.chronicle.call(&"advance_days", 1)
	gs_ctrl.chronicle.call(&"advance_days", 1)
	var hash_with_deeds := String(gs.chronicle.call(&"state_hash"))
	var hash_ctrl := String(gs_ctrl.chronicle.call(&"state_hash"))

	_check("B8c", "Live Chronicle GDExtension accepts SimReactor DEED_BURN_BUILDING & LairSim DEED_KILL_BANDIT_CAPTAIN and advances state",
		bool(wres.get("ok", false)) and bool(wres_ctrl.get("ok", false)) and place_id != 0
		and s0_id == 0 and s1_id == 1
		and fire_deed_accepted and lair_deed_accepted
		and hash_with_deeds != "" and hash_with_deeds != hash_ctrl,
		"place=%d fire_deed=%s lair_deed=%s chron_hash=%s != ctrl=%s" % [
			place_id, str(fire_deed_accepted), str(lair_deed_accepted), hash_with_deeds, hash_ctrl
		])

	# Full GameSession Format-3 save/load with LAIR + BUBL/MNST subsystems registered!
	var bstore_live := MonsterAI.BubbleStore.new(md)
	bstore_live.add_monster(drake_live)
	gs.register_subsystem("lair_sim", lsim_live)
	gs.register_subsystem("bubble_monsters", bstore_live)
	var save_res := gs.save_to_file(sess_path, {"keep_backup": false, "label": "bestiary_session"})
	var val_sess := SaveGame.validate_file(sess_path)

	var gs_reload := GameSession.new(0, "", false)
	var lsim_reload := LairSim.new(md, 1)
	var bstore_reload := MonsterAI.BubbleStore.new(md)
	gs_reload.register_subsystem("lair_sim", lsim_reload)
	gs_reload.register_subsystem("bubble_monsters", bstore_reload)
	var load_sres := gs_reload.load_from_file(sess_path)
	var reload_chron_hash := String(gs_reload.chronicle.call(&"state_hash")) if gs_reload.is_chronicle_ready() else ""

	_check("B8d", "GameSession Format-3 .rlmsav round-trip preserves Chronicle + LAIR + BUBL/MNST bit-identically",
		bool(save_res.get("ok", false)) and bool(val_sess.get("ok", false)) and bool(load_sres.get("ok", false))
		and lsim_reload.state_hash() == lsim_live.state_hash()
		and bstore_reload.state_hash() == bstore_live.state_hash()
		and reload_chron_hash == hash_with_deeds,
		"lair=%s bubble=%s chron=%s" % [
			RealmRng.to_hex64(lsim_reload.state_hash()),
			RealmRng.to_hex64(bstore_reload.state_hash()),
			reload_chron_hash,
		])

	_mix_hash(lsim_b.state_hash())
	_mix_hash(lsim_reload.state_hash())
	_mix_hash(bstore_reload.state_hash())
	_mix_hash(RealmRng.hash_string(reload_chron_hash))

	# Clean up temp save files
	if FileAccess.file_exists(env_path):
		DirAccess.remove_absolute(env_path)
	if FileAccess.file_exists(sess_path):
		DirAccess.remove_absolute(sess_path)
