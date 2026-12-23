extends SceneTree
## Wave 8B Sunken Vault Dungeon Hazards, Braziers & Crypt Warden Verification Suite
## (38 deterministic gates; 0 leaked orphan nodes; bit-identical WAVE8_DUNGEON_HAZARDS_DIGEST).
##
## Run TWICE headless and assert bit-identical WAVE8_DUNGEON_HAZARDS_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/wave8_dungeon_hazards/test_wave8_dungeon_hazards.gd

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")
const DeterministicRng := preload("res://core/rng.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _digest_payload: Dictionary = {}
var _temp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS %02d] %s" % [_passed, label])
	else:
		_failed += 1
		var msg := label if detail == "" else "%s (%s)" % [label, detail]
		_failures.append(msg)
		printerr("  [FAIL] %s" % msg)


func _settle(frames: int = 4) -> void:
	for _i in frames:
		await process_frame


func _settle_physics(frames: int = 3) -> void:
	for _i in frames:
		await physics_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_bus_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)

## The Ambience bus effects that belong to a live SpatialAcousticsDirector (its low-pass and reverb, which the world
## HUD's director keeps on the bus while a world is up, on every platform; it removes them on teardown). An in-world
## check expects baseline + exactly these, so any other effect still fails it; after return_to_menu the bus must be
## back at baseline (6A-style checks are unchanged).
func _director_bus_fx() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	var owned := {}
	for d: Node in root.find_children("*", "Node", true, false):
		if not (d is SpatialAcousticsDirector):
			continue
		for fx: Variant in [d.get("_lpf_fx"), d.get("_reverb_fx")]:
			if fx != null:
				owned[fx] = true
	var n := 0
	for i in AudioServer.get_bus_effect_count(idx):
		if owned.has(AudioServer.get_bus_effect(idx, i)):
			n += 1
	return n


func _make_temp_dir(tag: String) -> String:
	var base := ProjectSettings.globalize_path("user://wave8_dungeon_hazards_tmp")
	var p := base.path_join(tag)
	if DirAccess.dir_exists_absolute(p):
		_rm_tree(p)
	DirAccess.make_dir_recursive_absolute(p)
	if not (base in _temp_dirs):
		_temp_dirs.append(base)
	return p


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _make_action_press(act: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	ev.strength = 1.0
	return ev


func _is_voxel_floor_grounded(dung: Node3D, world_pos: Vector3, xz: Vector2i, cfg: DungeonSceneConfig) -> bool:
	var hall_lo_w: Vector3 = dung.call(&"vpos", Vector3(cfg.hall_lo)) as Vector3
	var hall_hi_w: Vector3 = dung.call(&"vpos", Vector3(cfg.hall_hi)) as Vector3
	var inside_hall := (
		world_pos.x > hall_lo_w.x + 1.0 and world_pos.x < hall_hi_w.x - 1.0
		and world_pos.z > hall_lo_w.z + 1.0 and world_pos.z < hall_hi_w.z - 1.0
	)
	var v_top := roundi(world_pos.y / cfg.voxel_scale)
	var solid_below := bool(dung.call(&"dungeon_solid_v", Vector3i(xz.x, v_top - 1, xz.y)))
	var air_above := not bool(dung.call(&"dungeon_solid_v", Vector3i(xz.x, v_top, xz.y)))
	var has_fl := bool(dung.call(&"dungeon_has_floor", world_pos))
	var expected_y := float(cfg.floor_y) * cfg.voxel_scale
	return inside_hall and solid_below and air_above and has_fl and absf(world_pos.y - expected_y) <= 0.08


func _run() -> void:
	print("=== WAVE 8B SUNKEN VAULT DUNGEON HAZARDS, BRAZIERS & CRYPT WARDEN SUITE ===")
	AudioServer.set_bus_mute(0, true)
	await _settle(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_bus_fx_count()

	var prefs_dir := _make_temp_dir("prefs")
	var saves_dir := _make_temp_dir("saves")

	# ==========================================================================
	# SECTION 1: Live Sunken Vault Launch, Solid Voxel Grounding & Clearance
	# ==========================================================================
	print("\n--- [1] Sunken Vault Boot, Solid Voxel Floor Grounding & Reliquary Clearance ---")
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.name = "RealmLauncher"
	launcher.prefs_dir = prefs_dir
	launcher.saves_root = saves_dir
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	root.add_child(launcher)
	await _settle(3)

	var d_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_DUNGEON,
		"theme_id": "fantasy",
		"slot": 0,
		"use_disk_cache": false,
	})
	await _settle_physics(4)
	await _settle(3)

	var dung: Node3D = launcher.active_world as Node3D
	var hw: DungeonHazardsWarden = dung.get("hazards_warden") as DungeonHazardsWarden if dung != null else null
	var bridge: DungeonReliquaryBridge = dung.get("reliquary_bridge") as DungeonReliquaryBridge if dung != null else null
	_check(
		bool(d_res.get("ok", false)) and dung != null and hw != null and bridge != null
		and hw.stealth_sim != null and hw.combat_director != null
		and hw.stealth_sim.catalog_count() == 146 and hw.combat_director.catalog_count() == 146,
		"1A. Sunken Vault boots with DungeonHazardsWarden + LockpickTrapStealthSim + CombatFeelDirector (146-SFX)",
		"hw=%s stealth=%d combat=%d" % [
			str(hw != null),
			hw.stealth_sim.catalog_count() if hw != null and hw.stealth_sim != null else 0,
			hw.combat_director.catalog_count() if hw != null and hw.combat_director != null else 0,
		]
	)

	var cfg: DungeonSceneConfig = dung.get("scene_config") as DungeonSceneConfig
	var all_braziers_grounded := true
	var brazier_pos_list: Array[Vector3] = []
	for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
		var bs := hw.get_brazier_state(bid)
		var bp: Vector3 = bs["world_position"] as Vector3
		var bxz: Vector2i = bs["voxel_xz"] as Vector2i
		brazier_pos_list.append(bp)
		if not _is_voxel_floor_grounded(dung, bp, bxz, cfg):
			all_braziers_grounded = false
	_check(
		all_braziers_grounded and brazier_pos_list.size() == 4,
		"1B. All 4 Sunken Braziers grounded on verified solid voxel floor cells inside HALL"
	)

	var all_traps_grounded := true
	var trap_pos_list: Array[Vector3] = []
	for tid: String in DungeonHazardsWarden.TRAP_ORDER:
		var ts := hw.get_trap_state(tid)
		var tp: Vector3 = ts["world_position"] as Vector3
		var txz: Vector2i = ts["voxel_xz"] as Vector2i
		trap_pos_list.append(tp)
		if not _is_voxel_floor_grounded(dung, tp, txz, cfg):
			all_traps_grounded = false
	_check(
		all_traps_grounded and trap_pos_list.size() == 3,
		"1C. All 3 Pressure-Plate Vault Traps grounded flush on verified solid voxel floor cells"
	)

	var warden_pos := hw.get_warden_position()
	var warden_grounded := _is_voxel_floor_grounded(dung, warden_pos, DungeonHazardsWarden.DEFAULT_WARDEN_VOXEL_XZ, cfg)
	_check(
		warden_grounded,
		"1D. Vault Warden Crypt Sentinel grounded flush on verified solid voxel floor cell",
		"pos=%s" % str(warden_pos)
	)

	var altar_pos: Vector3 = dung.call(&"get_reliquary_altar_position") as Vector3
	var p_west: Vector3 = dung.call(&"vpos", Vector3(236.0, float(cfg.floor_y), 196.0)) as Vector3
	var p_east: Vector3 = dung.call(&"vpos", Vector3(330.0, float(cfg.floor_y), 196.0)) as Vector3
	var min_altar_dist := 999.0
	var min_pillar_dist := 999.0
	var all_props: Array[Vector3] = []
	all_props.append_array(brazier_pos_list)
	all_props.append_array(trap_pos_list)
	all_props.append(warden_pos)
	for pp: Vector3 in all_props:
		min_altar_dist = minf(min_altar_dist, Vector2(pp.x - altar_pos.x, pp.z - altar_pos.z).length())
		min_pillar_dist = minf(min_pillar_dist, minf(
			Vector2(pp.x - p_west.x, pp.z - p_west.z).length(),
			Vector2(pp.x - p_east.x, pp.z - p_east.z).length()
		))
	_check(
		min_altar_dist >= 4.0 and min_pillar_dist >= 1.8,
		"1E. All 8 Wave 8B props well clear of Reliquary Altar (>= 4.0 m) & great hall pillars",
		"min_altar=%.2fm min_pillar=%.2fm" % [min_altar_dist, min_pillar_dist]
	)

	var std_spawn: Dictionary = dung.call(&"dungeon_safe_spawn", dung.call(&"vpos", Vector3(250.5, float(cfg.floor_y) + 2.0, 250.5))) as Dictionary
	var warden_beside: Dictionary = dung.call(&"dungeon_safe_spawn", warden_pos + Vector3(-0.4, 0.5, -1.3)) as Dictionary
	_check(
		bool(std_spawn.get("ok", false)) and bool(warden_beside.get("ok", false))
		and AudioServer.is_bus_mute(0) and _ambience_bus_fx_count() == base_amb_fx + _director_bus_fx(),
		"1F. Hall & beside-Warden safe-spawn clear; headless mute & Ambience bus untouched"
	)

	var prompt_b := hw.update_proximity_prompt(hw.get_brazier_position("brazier_1") + Vector3(1.2, 0.0, 0.0), true)
	var prompt_t := hw.update_proximity_prompt(hw.get_trap_position("trap_0") + Vector3(0.9, 0.0, 0.0), true)
	var prompt_w := hw.update_proximity_prompt(warden_pos + Vector3(1.5, 0.0, 1.0), true)
	var prompt_far := not hw.update_proximity_prompt(altar_pos, true)
	_check(
		prompt_b and prompt_t and prompt_w and prompt_far,
		"1G. Diegetic proximity prompts activate near brazier, trap & Warden and stay hidden at Reliquary Altar"
	)

	# ==========================================================================
	# SECTION 2: 4 Ignitable Sunken Braziers (`brazier_0`..`brazier_3`)
	# ==========================================================================
	print("\n--- [2] 4 Ignitable Sunken Braziers, OmniLight3D Flicker & Vault Sightline ---")
	var all_cold := hw.get_lit_brazier_count() == 0 and hw.get_sightline_bonus_milli() == 0
	for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
		if hw.is_brazier_lit(bid) or hw.get_brazier_light_energy(bid) > 0.001:
			all_cold = false
	_check(all_cold, "2A. All 4 Sunken Braziers start cold & unlit (0/4, OmniLight3D energy == 0.0)")

	var cam: Camera3D = dung.get("_cam") as Camera3D
	var b1_pos := hw.get_brazier_position("brazier_1")
	var b1_spawn: Dictionary = dung.call(&"dungeon_safe_spawn", b1_pos + Vector3(-1.0, 0.5, 0.4)) as Dictionary
	cam.global_position = (b1_spawn["position"] as Vector3) + Vector3(0.0, cfg.eye_height_m(), 0.0)
	dung.call(&"_toggle_walk")
	await _settle_physics(2)
	dung._unhandled_input(_make_action_press(&"interact"))
	await _settle(2)
	_check(
		hw.is_brazier_lit("brazier_1") and hw.get_lit_brazier_count() == 1
		and hw.get_brazier_light_energy("brazier_1") > 2.0 and hw.get_sightline_bonus_milli() == 150,
		"2B. Canonical `interact` in walk mode within 4.0 m ignites brazier_1 (light_energy=%.2f)" % hw.get_brazier_light_energy("brazier_1")
	)

	# Switch to fly mode and ignite brazier_0 via canonical `shove`
	dung.call(&"_toggle_walk")
	cam.global_position = hw.get_brazier_position("brazier_0") + Vector3(-1.0, 1.2, 0.4)
	dung._unhandled_input(_make_action_press(&"shove"))
	await _settle(2)
	_check(
		hw.is_brazier_lit("brazier_0") and hw.get_lit_brazier_count() == 2
		and hw.get_brazier_light_energy("brazier_0") > 2.0 and hw.get_sightline_bonus_milli() == 300,
		"2C. Canonical `shove` in fly mode within 4.0 m ignites brazier_0 (2/4 lit, +30%% sightline)"
	)

	var ig2: Dictionary = dung.call(&"action_ignite_brazier", "brazier_2", 0) as Dictionary
	var ig3: Dictionary = dung.call(&"action_ignite_brazier", "brazier_3", 0) as Dictionary
	var all_lit_ok := bool(ig2.get("ok", false)) and bool(ig3.get("ok", false)) and hw.get_lit_brazier_count() == 4 and hw.get_sightline_bonus_milli() == 600
	for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
		if not hw.is_brazier_lit(bid) or hw.get_brazier_light_energy(bid) <= 2.0:
			all_lit_ok = false
	_check(all_lit_ok, "2D. Igniting all 4 braziers reaches 4/4 lit (+60%% sightline) with every OmniLight3D > 2.0")

	var re_ig: Dictionary = dung.call(&"action_ignite_brazier", "brazier_0", 0) as Dictionary
	var b0_state := hw.get_brazier_state("brazier_0")
	_check(
		bool(re_ig.get("ok", false)) and bool(re_ig.get("already_lit", false))
		and hw.get_lit_brazier_count() == 4 and int(b0_state.get("ignite_count", 0)) == 1,
		"2E. Re-igniting an already lit brazier is cleanly idempotent (count stays 4/4, ignite_count=1)"
	)

	var e_before := hw.get_brazier_light_energy("brazier_1")
	hw.step_visuals(0.27)
	var e_after := hw.get_brazier_light_energy("brazier_1")
	_check(
		e_after > 2.0 and not is_equal_approx(e_before, e_after) and AudioServer.is_bus_mute(0),
		"2F. Deterministic brazier flame flicker modulates OmniLight3D smoothly while preserving headless mute",
		"before=%.3f after=%.3f" % [e_before, e_after]
	)

	# ==========================================================================
	# SECTION 3: 3 Disarmable Pressure-Plate Vault Traps (LockpickTrapStealthSim)
	# ==========================================================================
	print("\n--- [3] Pressure-Plate Step Hazard, Cooldown, Disarm Overlay & Salvage ---")
	var t0_pos := hw.get_trap_position("trap_0")
	var step_hit := hw.check_step_hazards(t0_pos, 0)
	_check(
		bool(step_hit.get("ok", false)) and bool(step_hit.get("triggered", false))
		and String(step_hit.get("trap_id", "")) == "trap_0"
		and int(step_hit.get("damage_milli", 0)) > 0
		and String(step_hit.get("telegraph", "")) == "SPRING_DART_SNAP"
		and not (step_hit.get("matter_hazard", {}) as Dictionary).is_empty(),
		"3A. Stepping onto armed trap_0 fires deterministic spring-dart telegraph & hazard strike receipt",
		"dmg=%d cue=%s" % [int(step_hit.get("damage_milli", 0)), String(step_hit.get("trigger_cue", ""))]
	)

	var step_cd := hw.check_step_hazards(t0_pos, 0)
	_check(
		not bool(step_cd.get("triggered", true)) and String(step_cd.get("reason", "")) == "cooldown"
		and float(step_cd.get("cooldown_remaining_s", 0.0)) > 0.0,
		"3B. Immediate repeat step on trap_0 is suppressed cleanly by mechanical cooldown"
	)

	hw.step_visuals(3.0)
	var t0_rearmed := hw.get_trap_state("trap_0")
	_check(
		String(t0_rearmed.get("state", "")) == "armed" and float(t0_rearmed.get("cooldown_remaining_s", 1.0)) <= 0.001,
		"3C. Spring-loaded trap_0 automatically re-cocks to armed once cooldown expires"
	)

	# Walk near trap_1 and press canonical `interact` -> opens Dark-Stone Trap Disarm Overlay & pauses walk!
	var t1_pos := hw.get_trap_position("trap_1")
	var t1_spawn: Dictionary = dung.call(&"dungeon_safe_spawn", t1_pos + Vector3(-0.65, 0.5, -0.50)) as Dictionary
	cam.global_position = (t1_spawn["position"] as Vector3) + Vector3(0.0, cfg.eye_height_m(), 0.0)
	dung.call(&"_toggle_walk")
	await _settle_physics(2)
	dung._unhandled_input(_make_action_press(&"interact"))
	await _settle(2)

	var btn_t_ins := hw.find_child("BtnTrapInspect", true, false) as Button
	var btn_t_dis := hw.find_child("BtnTrapDisarm", true, false) as Button
	var btn_t_slv := hw.find_child("BtnTrapSalvage", true, false) as Button
	var trap_overlay_ok := bool(dung.call(&"is_hazards_panel_open")) and hw.active_panel_mode == "trap" \
		and hw.active_trap_id == "trap_1" and not bool(dung.get("_walking")) and bool(dung.get("_hazards_paused_walk"))
	btn_t_ins.pressed.emit()
	var t1_ins_state := hw.get_trap_state("trap_1")
	_check(
		trap_overlay_ok and btn_t_ins != null and btn_t_dis != null and btn_t_slv != null
		and (t1_ins_state.get("inspected_by_slots", []) as Array).has(0),
		"3D. Canonical `interact` near trap_1 opens Dark-Stone Trap Disarm Overlay, pauses walk & inspects mechanism"
	)

	# Disarm trap_1 step-by-step via live UI button backed by LockpickTrapStealthSim
	var req_steps := int(t1_ins_state.get("steps_required", 3))
	for _s in req_steps:
		btn_t_dis.pressed.emit()
	var t1_dis_state := hw.get_trap_state("trap_1")
	var sim_slot0 := hw.stealth_sim.get_slot_state(0)
	var sim_stats0: Dictionary = sim_slot0.get("stats", {}) as Dictionary
	_check(
		String(t1_dis_state.get("state", "")) == "disarmed"
		and String(t1_dis_state.get("sim_state", "")) == "disarmed"
		and int(sim_stats0.get("traps_disarmed", 0)) >= 1
		and btn_t_dis.disabled and not btn_t_slv.disabled,
		"3E. Careful Tension Disarm neutralizes trap_1 via LockpickTrapStealthSim & unlocks Bronze Salvage",
		"state=%s disarmed=%d" % [String(t1_dis_state.get("state", "")), int(sim_stats0.get("traps_disarmed", 0))]
	)

	btn_t_slv.pressed.emit()
	var prof0_after_slv := hw.get_slot_profile(0)
	var dup_slv := hw.action_trap_salvage("trap_1", 0)
	_check(
		int(prof0_after_slv.get("bronze_dart_parts", 0)) == 2
		and int(prof0_after_slv.get("salvage_pence", 0)) == 140
		and bool(dup_slv.get("already_salvaged", false)) and btn_t_slv.disabled,
		"3F. Salvaging disarmed trap_1 awards +2 Bronze Dart Parts (+140p) idempotently to Slot 0"
	)

	var step_disarmed := hw.check_step_hazards(t1_pos, 0)
	dung._unhandled_input(_make_action_press(&"menu_back"))
	await _settle(2)
	_check(
		not bool(step_disarmed.get("triggered", true)) and String(step_disarmed.get("reason", "")) == "disarmed"
		and not bool(dung.call(&"is_hazards_panel_open")) and bool(dung.get("_walking"))
		and not bool(dung.get("_hazards_paused_walk")),
		"3G. Disarmed trap_1 stays permanently safe on step; canonical `menu_back` closes panel & restores walk"
	)

	# ==========================================================================
	# SECTION 4: Vault Warden: his card, what the record of the fight does (the fight itself: test_vault_warden)
	# ==========================================================================
	print("\n--- [4] Vault Warden: his card, his record, his seal ---")
	var walker: CharacterBody3D = dung.get("_walker") as CharacterBody3D
	walker.global_position = warden_beside["position"] as Vector3
	cam.global_position = walker.global_position + Vector3(0.0, cfg.eye_height_m(), 0.0)
	dung._unhandled_input(_make_action_press(&"interact"))
	await _settle(2)
	_check(
		bool(dung.call(&"is_hazards_panel_open")) and hw.active_panel_mode == "warden"
		and not bool(dung.get("_walking")) and bool(dung.get("_hazards_paused_walk")),
		"4A. Canonical `interact` near the Vault Warden opens his card and holds the walker"
	)
	_check(
		hw.find_children("BtnDuel*", "Button", true, false).is_empty() and not hw.has_method(&"action_warden_duel_move"),
		"4B. No fight by buttons is left on the card"
	)
	dung._unhandled_input(_make_action_press(&"menu_back"))
	await _settle(2)
	_check(
		not bool(dung.call(&"is_hazards_panel_open")) and bool(dung.get("_walking")) and not bool(dung.get("_hazards_paused_walk")),
		"4C. Closing the card gives the walker back"
	)

	var won := [0]
	hw.warden_defeated.connect(func(sid: int, rec: Dictionary) -> void: won[0] += int(sid == 0 and String(rec["seal_id"]) == "wardens_iron_seal"))
	hw.record_live_duel(0, "defeat", 5)
	var lost := hw.get_warden_duel_state(0)
	_check(
		String(lost.get("status", "")) == "defeat" and not bool(lost.get("iron_seal_awarded", true)) and int(won[0]) == 0,
		"4D. A fight lost is recorded and gives no seal"
	)
	hw.record_live_duel(0, "victory", 7)
	var duel_win := hw.get_warden_duel_state(0)
	var seal_ring := hw.find_child("WardenIronSealHalo", true, false) as MeshInstance3D
	_check(
		String(duel_win.get("status", "")) == "victory" and bool(duel_win.get("iron_seal_awarded", false))
		and int(duel_win.get("warden_victories", 0)) == 1 and int(won[0]) == 1
		and seal_ring != null and seal_ring.visible,
		"4E. A fight won gives the Warden's Iron Seal, once, and shows it"
	)
	hw.record_live_duel(0, "retreated", 2)
	hw.open_warden_duel_panel(0)
	var again := hw.get_warden_duel_state(0)
	hw.close_panel()
	_check(
		String(again.get("status", "")) == "active" and bool(again.get("iron_seal_awarded", false)),
		"4F. Who walked away may face him again, and keeps the seal he had"
	)

	# ==========================================================================
	# SECTION 5: Multi-Slot Isolation (Slot 0 vs Slot 1) & CaptionStrip Isolation
	# ==========================================================================
	print("\n--- [5] Multi-Slot Isolation (Slot 0 vs Slot 1) & CaptionStrip Isolation ---")
	hw.register_slot(1, {"actor_name": "Lady Rowena"})
	var cap0 := hw.ensure_slot_caption_strip(0)
	var cap1 := hw.ensure_slot_caption_strip(1)
	cap0.clear_captions()
	cap1.clear_captions()
	cap0.set_suppressed(false)
	cap1.set_suppressed(false)

	var p1_init := hw.get_slot_profile(1)
	var d1_init := hw.get_warden_duel_state(1)
	_check(
		int(p1_init.get("bronze_dart_parts", -1)) == 0
		and not bool(p1_init.get("iron_seal_awarded", true))
		and String(d1_init.get("status", "")) == "active"
		and int(d1_init.get("warden_hp_milli", 0)) == 120000,
		"5A. Slot 1 registers with completely independent salvage ledger & untouched Vault Warden duel state"
	)

	# Slot 1 disarms & salvages trap_2 and hits its own Warden instance -> Slot 0 completely unaffected!
	var s0_parts_before := int(hw.get_slot_profile(0).get("bronze_dart_parts", 0))
	var s0_status := String(hw.get_warden_duel_state(0).get("status", ""))
	hw.action_trap_inspect("trap_2", 1)
	var t2_req := int(hw.get_trap_state("trap_2").get("steps_required", 3))
	for _s2 in t2_req:
		hw.action_trap_disarm_step("trap_2", 1)
	hw.action_trap_salvage("trap_2", 1)
	hw.record_live_duel(1, "defeat", 3)

	var s0_parts_after := int(hw.get_slot_profile(0).get("bronze_dart_parts", 0))
	var s1_parts_after := int(hw.get_slot_profile(1).get("bronze_dart_parts", 0))
	_check(
		s0_parts_after == s0_parts_before and s1_parts_after == 2
		and String(hw.get_warden_duel_state(0).get("status", "")) == s0_status and String(hw.get_warden_duel_state(1).get("status", "")) == "defeat",
		"5B. Slot 1 trap salvage & its lost fight isolate strictly to Slot 1 (0 cross-slot bleed to Slot 0)",
		"s0_parts=%d s1_parts=%d" % [s0_parts_after, s1_parts_after]
	)

	cap0.clear_captions()
	cap1.clear_captions()
	hw.action_trap_inspect("trap_0", 1)
	_check(
		cap0.visible_caption_count() == 0 and cap1.visible_caption_count() >= 1,
		"5C. Slot 1 cues route exclusively to Slot 1 CaptionStrip (0 bleed to Slot 0)",
		"cap0=%d cap1=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count()]
	)

	# ==========================================================================
	# SECTION 6: Upright Dark-Stone UiSkin (1280x720 & 1920x1080) & Save/Load
	# ==========================================================================
	print("\n--- [6] Upright Dark-Stone UiSkin (720p & 1080p) & Lossless $i64 Round-Trip ---")
	var dark_spec := UiSkin.get_skin_spec("dark")
	var dark_val := UiSkin.validate_skin_spec(dark_spec, 1080, 1.0)
	dung.call(&"action_open_trap_disarm", "trap_0", 0)
	await _settle(2)
	var trap_720 := hw.check_panel_fits_viewport(Vector2(1280.0, 720.0))
	var trap_1080 := hw.check_panel_fits_viewport(Vector2(1920.0, 1080.0))
	dung.call(&"action_open_warden_duel", 0)
	await _settle(2)
	var duel_720 := hw.check_panel_fits_viewport(Vector2(1280.0, 720.0))
	var duel_1080 := hw.check_panel_fits_viewport(Vector2(1920.0, 1080.0))
	dung._unhandled_input(_make_action_press(&"ui_cancel"))
	await _settle(2)
	var esc_restored := (not bool(dung.call(&"is_hazards_panel_open"))) and bool(dung.get("_walking"))
	_check(
		bool(dark_val.get("ok", false)) and float(dark_val.get("contrast", 0.0)) >= 4.5
		and bool(trap_720.get("ok", false)) and bool(trap_1080.get("ok", false))
		and bool(duel_720.get("ok", false)) and bool(duel_1080.get("ok", false))
		and esc_restored,
		"6A. Dark-Stone UiSkin Trap & Duel overlays upright, WCAG >= 4.5:1, zero clipping at 1280x720 & 1920x1080, Esc restores walk",
		"contrast=%.2f t720=%s d720=%s esc=%s" % [
			float(dark_val.get("contrast", 0.0)), str(trap_720.get("ok", false)), str(duel_720.get("ok", false)), str(esc_restored)
		]
	)

	var digest_before := hw.state_digest()
	var exported := hw.export_state_dict()
	var json_txt := JSON.stringify(exported)
	var reparsed: Variant = JSON.parse_string(json_txt)
	var has_i64_tags := (
		exported.get("hazards_seed") is Dictionary and (exported["hazards_seed"] as Dictionary).has("$i64")
		and (exported.get("stealth_sim_state", {}) as Dictionary).get("sim_seed") is Dictionary
		and (exported.get("combat_director_state", {}) as Dictionary).get("sim_seed") is Dictionary
	)
	_check(
		has_i64_tags and reparsed is Dictionary,
		"6B. export_state_dict produces JSON-safe primitives with lossless $i64 tags & survives JSON round-trip"
	)

	var clone_orph_before := _orphan_count()
	var restored := DungeonHazardsWarden.new()
	restored.name = "RestoredHazardsWarden"
	root.add_child(restored)
	restored.setup({
		"braziers": {"brazier_0": hw.get_brazier_position("brazier_0"), "brazier_1": hw.get_brazier_position("brazier_1"),
			"brazier_2": hw.get_brazier_position("brazier_2"), "brazier_3": hw.get_brazier_position("brazier_3")},
		"traps": {"trap_0": hw.get_trap_position("trap_0"), "trap_1": hw.get_trap_position("trap_1"),
			"trap_2": hw.get_trap_position("trap_2")},
		"warden": warden_pos,
	}, 9999)
	var imp_ok := restored.import_state_dict(reparsed as Dictionary)
	var digest_after := restored.state_digest()
	_check(
		imp_ok and digest_before.length() == 64 and digest_before == digest_after
		and restored.get_lit_brazier_count() == 4
		and String(restored.get_trap_state("trap_1").get("state", "")) == "disarmed"
		and String(restored.get_trap_state("trap_2").get("state", "")) == "disarmed"
		and bool(restored.get_slot_profile(0).get("iron_seal_awarded", false))
		and int(restored.get_slot_profile(1).get("bronze_dart_parts", 0)) == 2,
		"6C. import_state_dict restores exact multi-slot braziers/traps/Warden state with bit-identical SHA-256 digest",
		"%s vs %s" % [digest_before.left(16), digest_after.left(16)]
	)

	restored.prepare_for_teardown()
	root.remove_child(restored)
	restored.free()
	await _settle(2)
	var clone_orph_delta := _orphan_count() - clone_orph_before
	_check(
		clone_orph_delta == 0,
		"6D. Standalone DungeonHazardsWarden teardown leaves 0 leaked orphan nodes",
		"delta=%d" % clone_orph_delta
	)

	var summary: Dictionary = dung.call(&"get_hazards_warden_summary") as Dictionary
	_digest_payload["hazards_warden"] = {
		"state_digest": digest_before,
		"lit_braziers": int(summary.get("lit_braziers", 0)),
		"traps_disarmed": int(summary.get("traps_disarmed", 0)),
		"sightline_bonus_milli": int(summary.get("sightline_bonus_milli", 0)),
		"slot0_parts": int(hw.get_slot_profile(0).get("bronze_dart_parts", 0)),
		"slot1_parts": int(hw.get_slot_profile(1).get("bronze_dart_parts", 0)),
		"slot0_seal": bool(hw.get_slot_profile(0).get("iron_seal_awarded", false)),
	}

	# ==========================================================================
	# SECTION 7: Zero-Orphan Teardown, Static Hygiene & Canonical SHA-256 Digest
	# ==========================================================================
	print("\n--- [7] Zero-Orphan Teardown, Static Hygiene Audit & Canonical Digest ---")
	var ret_res := launcher.return_to_menu()
	await _settle(5)
	await _settle_physics(2)
	var orphans_after_return := _orphan_count() - base_orphans
	var amb_after_return := _ambience_bus_fx_count()
	_check(
		bool(ret_res.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and launcher.active_world == null and orphans_after_return == 0 and amb_after_return == base_amb_fx,
		"7A. RealmLauncher.return_to_menu() tears down Sunken Vault + HazardsWarden with 0 leaked orphans",
		"orphans=%d amb_fx=%d/%d" % [orphans_after_return, amb_after_return, base_amb_fx]
	)

	launcher.get_parent().remove_child(launcher)
	launcher.free()
	await _settle(4)
	_cleanup_temp_dirs()
	var final_orphans := _orphan_count() - base_orphans
	_check(
		final_orphans == 0 and AudioServer.is_bus_mute(0),
		"7B. Full RealmLauncher teardown leaves 0 leaked orphan nodes & preserves headless mute",
		"orphans=%d muted=%s" % [final_orphans, str(AudioServer.is_bus_mute(0))]
	)

	var hygiene_hits := _run_static_hygiene([
		"res://scenes/dungeon/dungeon_hazards_warden.gd",
		"res://scenes/dungeon/dungeon.gd",
		"res://tests/wave8_dungeon_hazards/test_wave8_dungeon_hazards.gd",
	])
	_check(
		hygiene_hits.is_empty(),
		"7C. Static hygiene audit clean (0 raw keys, 0 singletons, 0 raw RNG, 0 unsafe binary serialization)",
		str(hygiene_hits)
	)

	_digest_payload["teardown"] = {
		"orphans_after_return": orphans_after_return,
		"final_orphans": final_orphans,
		"hygiene_hits": hygiene_hits.size(),
	}

	var final_digest := DeterministicRng.hash_variant(_digest_payload)
	_check(final_digest.length() == 64 and _failed == 0, "7D. Canonical SHA-256 WAVE8_DUNGEON_HAZARDS_DIGEST computed cleanly")
	print("\nWAVE8_DUNGEON_HAZARDS_DIGEST=%s" % final_digest)
	print("=== WAVE 8B DUNGEON HAZARDS & WARDEN SUMMARY: %d PASS, %d FAIL ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: %s" % f)
		quit(1)
		return
	quit(0)


func _run_static_hygiene(paths: Array[String]) -> Array[String]:
	var bad_patterns := [
		"\\b(KEY" + "_[A-Z0-9_]+|MOUSE_" + "BUTTON_[A-Z0-9_]+)\\b",
		"\\b(Global" + "Player|Player" + "Singleton|current_" + "player|local_" + "player|/root/" + "Player)\\b",
		"\\b(rand" + "f|rand" + "f_range|rand" + "i|rand" + "i_range|RandomNumber" + "Generator)\\b",
		"\\b(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\b",
		"^\\s*(?:static\\s+)?func\\s+(to_" + "dict|from_" + "dict)\\s*\\(",
	]
	var regs: Array[RegEx] = []
	for p: String in bad_patterns:
		var r := RegEx.new()
		r.compile(p)
		regs.append(r)
	var hits: Array[String] = []
	for spath: String in paths:
		var lines := FileAccess.get_file_as_string(spath).split("\n")
		for li in lines.size():
			var code := lines[li].split("#")[0]
			for rx: RegEx in regs:
				if rx.search(code) != null:
					hits.append("%s:%d" % [spath, li + 1])
	return hits
