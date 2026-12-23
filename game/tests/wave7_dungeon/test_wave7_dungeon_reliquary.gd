extends SceneTree
## Wave 7 Sunken Vault Live Interactive Reliquary Puzzle Chamber Verification Suite
## (>= 30 deterministic assertions; 0 leaked orphan nodes; bit-identical WAVE7_DUNGEON_DIGEST).
##
## Run TWICE headless and assert identical WAVE7_DUNGEON_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/wave7_dungeon/test_wave7_dungeon_reliquary.gd

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")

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
	var base := ProjectSettings.globalize_path("user://wave7_dungeon_tmp")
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


func _run() -> void:
	print("=== WAVE 7 SUNKEN VAULT LIVE INTERACTIVE RELIQUARY PUZZLE CHAMBER SUITE ===")
	AudioServer.set_bus_mute(0, true)
	await _settle(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_bus_fx_count()

	var prefs_dir := _make_temp_dir("prefs")
	var saves_dir := _make_temp_dir("saves")

	# ==========================================================================
	# SECTION 1: Launch Sunken Vault via RealmLauncher & Verify Altar Grounding
	# ==========================================================================
	print("\n--- [1] Sunken Vault Launch, 3D Reliquary Altar Grounding & Clearance ---")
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
	var bridge: DungeonReliquaryBridge = dung.get("reliquary_bridge") as DungeonReliquaryBridge if dung != null else null
	_check(
		bool(d_res.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_DUNGEON
		and dung != null and bridge != null and bridge.puzzle_engine != null
		and bridge.puzzle_engine.catalog_count() == 146,
		"1A. Sunken Vault launches via RealmLauncher with DungeonReliquaryBridge & 146-SFX catalog",
		"scene=%s catalog=%d" % [launcher.active_scene_id, bridge.puzzle_engine.catalog_count() if bridge != null and bridge.puzzle_engine != null else 0]
	)

	var altar_pos: Vector3 = dung.call(&"get_reliquary_altar_position") as Vector3
	var cfg: DungeonSceneConfig = dung.get("scene_config") as DungeonSceneConfig
	var hall_lo_w: Vector3 = dung.call(&"vpos", Vector3(cfg.hall_lo)) as Vector3
	var hall_hi_w: Vector3 = dung.call(&"vpos", Vector3(cfg.hall_hi)) as Vector3
	var inside_hall := (
		altar_pos.x > hall_lo_w.x + 1.5 and altar_pos.x < hall_hi_w.x - 1.5
		and altar_pos.z > hall_lo_w.z + 1.5 and altar_pos.z < hall_hi_w.z - 1.5
	)
	var floor_under_ok := bool(dung.call(&"dungeon_has_floor", altar_pos))
	var expected_floor_y := float(cfg.floor_y) * cfg.voxel_scale
	var grounded_ok := absf(altar_pos.y - expected_floor_y) <= 0.08 and floor_under_ok
	_check(
		inside_hall and grounded_ok,
		"1B. 3D Sunken Reliquary Puzzle Altar grounded flush inside main hall floor",
		"pos=%s expected_y=%.3f floor_ok=%s" % [str(altar_pos), expected_floor_y, str(floor_under_ok)]
	)

	# Clearance against hall spawn, all doors, and both great hall pillars!
	var std_spawn_probe: Dictionary = dung.call(&"dungeon_safe_spawn", dung.call(&"vpos", Vector3(250.5, float(cfg.floor_y) + 2.0, 250.5))) as Dictionary
	var beside_probe: Dictionary = dung.call(&"dungeon_safe_spawn", altar_pos + Vector3(1.4, 0.5, 1.4)) as Dictionary
	var doors: Array = dung.get("_doors") as Array
	var min_door_dist := 999.0
	for dr: DungeonDoor in doors:
		min_door_dist = minf(min_door_dist, altar_pos.distance_to(dr.handle_position()))
	var p_west_w: Vector3 = dung.call(&"vpos", Vector3(236.0, float(cfg.floor_y), 196.0)) as Vector3
	var p_east_w: Vector3 = dung.call(&"vpos", Vector3(330.0, float(cfg.floor_y), 196.0)) as Vector3
	var min_pillar_dist := minf(altar_pos.distance_to(p_west_w), altar_pos.distance_to(p_east_w))
	_check(
		bool(std_spawn_probe.get("ok", false)) and bool(beside_probe.get("ok", false))
		and min_door_dist > 2.0 and min_pillar_dist > 2.0,
		"1C. Zero spawn collision & zero door/pillar overlap around Reliquary Altar",
		"min_door=%.2fm min_pillar=%.2fm" % [min_door_dist, min_pillar_dist]
	)

	_check(
		AudioServer.is_bus_mute(0) and _ambience_bus_fx_count() == base_amb_fx + _director_bus_fx(),
		"1D. Headless Master bus mute & baseline Ambience bus effects preserved",
		"muted=%s amb_fx=%d/%d+%d director" % [str(AudioServer.is_bus_mute(0)), _ambience_bus_fx_count(), base_amb_fx, _director_bus_fx()]
	)

	var near_yes := bridge.is_position_near_altar(altar_pos + Vector3(1.5, 0.0, 1.2))
	var near_no := bridge.is_position_near_altar(altar_pos + Vector3(6.5, 0.0, 0.0))
	var prompt_shown := bridge.update_proximity_prompt(altar_pos + Vector3(1.5, 0.0, 1.2), true)
	var prompt_hidden := not bridge.update_proximity_prompt(altar_pos + Vector3(6.5, 0.0, 0.0), true)
	_check(
		near_yes and (not near_no) and prompt_shown and prompt_hidden,
		"1E. Altar proximity reach & diegetic prompt activate near altar and hide afar"
	)

	# ==========================================================================
	# SECTION 2: Canonical Interact / Menu-Back Flow, Walk Pause & UiSkin Hygiene
	# ==========================================================================
	print("\n--- [2] Canonical Input, Walk Pause/Restore & Dark-Stone UiSkin Hygiene ---")
	# Place camera near altar and toggle into Walk Mode
	var cam: Camera3D = dung.get("_cam") as Camera3D
	cam.global_position = (beside_probe["position"] as Vector3) + Vector3(0.0, cfg.eye_height_m(), 0.0)
	dung.call(&"_toggle_walk")
	await _settle_physics(2)
	var walking_before := bool(dung.get("_walking"))

	# Press canonical `interact` near altar -> opens panel & pauses walk mode!
	dung._unhandled_input(_make_action_press(&"interact"))
	await _settle(2)
	var opened_via_interact := bool(dung.call(&"is_reliquary_open"))
	var walk_paused := (not bool(dung.get("_walking"))) and bool(dung.get("_reliquary_paused_walk"))
	_check(
		walking_before and opened_via_interact and walk_paused,
		"2A. Canonical `interact` near altar opens Reliquary Panel & pauses walker movement",
		"walk_before=%s open=%s paused=%s" % [str(walking_before), str(opened_via_interact), str(walk_paused)]
	)

	var dark_spec := UiSkin.get_skin_spec("dark")
	var dark_val := UiSkin.validate_skin_spec(dark_spec, 1080, 1.0)
	_check(
		bridge.all_ui_upright() and bool(dark_val.get("ok", false)) and float(dark_val.get("contrast", 0.0)) >= 4.5,
		"2B. Dark-Stone UiSkin Reliquary Overlay strictly upright & WCAG AA contrast >= 4.5:1",
		"upright=%s contrast=%.2f:1" % [str(bridge.all_ui_upright()), float(dark_val.get("contrast", 0.0))]
	)

	var walker: CharacterBody3D = dung.get("_walker") as CharacterBody3D
	var w_pos_0 := walker.global_position
	dung._process(1.0 / 30.0)
	await _settle_physics(2)
	_check(
		walker.global_position.distance_to(w_pos_0) < 0.001,
		"2C. Walker movement stays cleanly paused while Reliquary Puzzle Panel is open"
	)

	# Close via canonical `menu_back` -> restores walk mode seamlessly!
	dung._unhandled_input(_make_action_press(&"menu_back"))
	await _settle(2)
	var closed_via_back := not bool(dung.call(&"is_reliquary_open"))
	var walk_restored := bool(dung.get("_walking")) and (not bool(dung.get("_reliquary_paused_walk")))
	_check(
		closed_via_back and walk_restored,
		"2D. Canonical `menu_back` closes Reliquary Panel & restores walker movement cleanly",
		"closed=%s walk_restored=%s" % [str(closed_via_back), str(walk_restored)]
	)

	# Exit walk mode and verify fly-mode canonical `shove` opens panel too
	dung.call(&"_toggle_walk")
	cam.global_position = altar_pos + Vector3(1.6, 1.4, 1.4)
	dung._unhandled_input(_make_action_press(&"shove"))
	await _settle(2)
	_check(
		bool(dung.call(&"is_reliquary_open")),
		"2E. Canonical `shove` in camera mode near altar opens Reliquary Puzzle Panel cleanly"
	)

	# ==========================================================================
	# SECTION 3: Solve All 5 Mechanisms Live (0/5 -> 5/5) via UI Buttons & Bridge
	# ==========================================================================
	print("\n--- [3] Live 5-Chamber Puzzle Progression (0/5 -> 5/5), Steam Quench & Reliquary Unseal ---")
	var prog0 := bridge.get_puzzle_progress()
	var vis0 := bridge.get_altar_visual_state()
	_check(
		int(prog0["locks_engaged"]) == 0 and not bool(prog0["vault_unlocked"])
		and not bool(vis0["coffer_open"]) and is_zero_approx(float(vis0["coffer_lid_deg"]))
		and bool(vis0["wax_seal_visible"]) and not bool(vis0["emerald_beacon_active"]),
		"3A. Reliquary starts at 0/5 seals with closed coffer lid, intact crimson wax seal & dormant beacon"
	)

	# 3B. Chamber 1 — Rune Dial Obelisk via live UI Buttons
	var btn_rune_ins := bridge.find_child("BtnRuneInspect", true, false) as Button
	var btn_rune_out := bridge.find_child("BtnRuneOuter", true, false) as Button
	var btn_rune_al := bridge.find_child("BtnRuneAlign", true, false) as Button
	_check(
		btn_rune_ins != null and btn_rune_out != null and btn_rune_al != null,
		"3B-pre. Chamber 1 Rune Dial interactive buttons mounted live in dark-stone panel"
	)
	var rings_before: Array = (bridge.puzzle_engine.get_mechanism_state("rune_dial_obelisk")["rings"] as Array).duplicate()
	btn_rune_ins.pressed.emit()
	btn_rune_out.pressed.emit()
	var rings_after_outer: Array = bridge.puzzle_engine.get_mechanism_state("rune_dial_obelisk")["rings"] as Array
	var coupled_ok := int(rings_after_outer[0]) == posmod(int(rings_before[0]) + 1, 6) \
		and int(rings_after_outer[1]) == posmod(int(rings_before[1]) + 1, 6) \
		and int(rings_after_outer[2]) == int(rings_before[2])
	btn_rune_al.pressed.emit()
	var prog1 := bridge.get_puzzle_progress()
	_check(
		coupled_ok and bool((prog1["mechanisms_solved"] as Dictionary)["rune_dial_obelisk"]) and int(prog1["locks_engaged"]) == 1,
		"3B. Chamber 1 Rune Dial Obelisk coupled gears & UI Align Seal advance progress 0/5 -> 1/5",
		"coupled=%s locks=%d" % [str(coupled_ok), int(prog1["locks_engaged"])]
	)

	# 3C. Chamber 2 — Counterweight Portcullis (Crates -> Overload Jam -> Unjam -> Co-op Dual-Plate Sync!)
	var btn_crate := bridge.find_child("BtnPortCrate", true, false) as Button
	var btn_plate_a := bridge.find_child("BtnPortcullisPlateA", true, false) as Button
	var btn_plate_b := bridge.find_child("BtnPortcullisPlateB", true, false) as Button
	var btn_clear := bridge.find_child("BtnPortClear", true, false) as Button
	for _c in 6:
		btn_crate.pressed.emit()  # 180 kg > 175 kg -> overload jam!
	var pc_jammed := bridge.puzzle_engine.get_mechanism_state("counterweight_portcullis")
	var jam_ok := bool(pc_jammed["jammed"]) and int(pc_jammed["lift_pct_milli"]) == 350
	btn_clear.pressed.emit()
	btn_plate_a.pressed.emit()  # Slot 0 = 75 kg
	btn_plate_b.pressed.emit()  # Partner Slot 1 = 75 kg -> 150.0 kg exact Co-op Sync!
	var pc_solved := bridge.puzzle_engine.get_mechanism_state("counterweight_portcullis")
	var prog2 := bridge.get_puzzle_progress()
	_check(
		jam_ok and bool(pc_solved["solved"]) and bool(pc_solved["coop_synchronized"])
		and int(pc_solved["total_load_milli_kg"]) == 150000 and int(prog2["locks_engaged"]) == 2,
		"3C. Chamber 2 Counterweight Portcullis jam + Co-op dual-plate 150.0 kg advances 1/5 -> 2/5",
		"jam=%s load=%d locks=%d" % [str(jam_ok), int(pc_solved["total_load_milli_kg"]), int(prog2["locks_engaged"])]
	)

	# 3D & 3E. Chamber 3 — Floodgate Sluice & Fire Grate (Water conservation + Raft + MatterSim Quench!)
	var btn_uc := bridge.find_child("BtnSluiceUpperToCanal", true, false) as Button
	var btn_cg := bridge.find_child("BtnSluiceCanalToGrate", true, false) as Button
	var btn_raft := bridge.find_child("BtnSluiceBoardRaft", true, false) as Button
	btn_uc.pressed.emit()  # +600 -> canal 900
	btn_uc.pressed.emit()  # +600 -> canal 1500 (raft ledge reachable!)
	btn_raft.pressed.emit()
	btn_cg.pressed.emit()  # +600 canal->grate -> grate 600 -> MatterSim steam quench!
	btn_uc.pressed.emit()  # +600 upper->canal -> 600 / 1500 / 600 = 2700 mm exact!
	var fl_st := bridge.puzzle_engine.get_mechanism_state("floodgate_sluice_cistern")
	var fl_h: Dictionary = fl_st["heights_mm"]
	var total_mm := int(fl_h["cistern_upper"]) + int(fl_h["cistern_canal"]) + int(fl_h["cistern_grate"])
	_check(
		total_mm == 2700 and int(fl_h["cistern_canal"]) == 1500 and int(fl_h["cistern_grate"]) == 600,
		"3D. Chamber 3 Floodgate Sluice conserves exact $i64 2,700 mm water across 3 chambers",
		str(fl_h)
	)
	var vis3 := bridge.get_altar_visual_state()
	var prog3 := bridge.get_puzzle_progress()
	_check(
		bool(fl_st["fire_quenched"]) and int(fl_st["steam_plume_milli"]) == 1000
		and bool(fl_st["upper_ledge_reachable"]) and bool(vis3["steam_active"]) and int(prog3["locks_engaged"]) == 3,
		"3E. Chamber 3 MatterSim fire-grate steam quench + raft ledge advance progress 2/5 -> 3/5",
		"quenched=%s steam_3d=%s locks=%d" % [str(fl_st["fire_quenched"]), str(vis3["steam_active"]), int(prog3["locks_engaged"])]
	)

	# 3F. Chamber 4 — Brazier-Mirror Relay (Ignite + Align 3 Mirrors -> Melt Crimson Wax Seal!)
	var btn_ign := bridge.find_child("BtnMirrorIgnite", true, false) as Button
	var btn_m1 := bridge.find_child("BtnMirror1", true, false) as Button
	var btn_mal := bridge.find_child("BtnMirrorAlign", true, false) as Button
	btn_ign.pressed.emit()
	btn_m1.pressed.emit()
	var bm_mid := bridge.puzzle_engine.get_mechanism_state("brazier_mirror_relay")
	var unmelted_mid := not bool(bm_mid["wax_seal_melted"])
	btn_mal.pressed.emit()
	var bm_end := bridge.puzzle_engine.get_mechanism_state("brazier_mirror_relay")
	var vis4 := bridge.get_altar_visual_state()
	var prog4 := bridge.get_puzzle_progress()
	_check(
		unmelted_mid and bool(bm_end["wax_seal_melted"]) and String(bm_end["beam_hit_type"]) == "wax_seal"
		and (not bool(vis4["wax_seal_visible"])) and bool(vis4["beam_active"])
		and int(prog4["locks_engaged"]) == 4 and (not bool(prog4["vault_unlocked"])),
		"3F. Chamber 4 Brazier-Mirror 45° relay melts wax seal (3/5 -> 4/5; vault still sealed at 4/5)",
		"melted=%s beam=%s locks=%d" % [str(bm_end["wax_seal_melted"]), str(vis4["beam_active"]), int(prog4["locks_engaged"])]
	)

	# 3G & 3H. Chamber 5 — Acoustic Bell Flagstones (G-33 Visual Glyph Sequence + Wrong-Step Reset + Solve!)
	var btn_frieze := bridge.find_child("BtnAcousticFrieze", true, false) as Button
	btn_frieze.pressed.emit()
	var ac_pre := bridge.puzzle_engine.get_mechanism_state("acoustic_bell_flagstones")
	var target_seq: Array = ac_pre["target_sequence"]
	var visual_glyphs: Array = ac_pre["target_visual_glyphs"]

	# Step 1 right, then 1 wrong -> reset + rumble + G-33 visual reset cue!
	(bridge.find_child("BtnStone_%s" % String(target_seq[0]), true, false) as Button).pressed.emit()
	(bridge.find_child("BtnStone_%s" % String(target_seq[3]), true, false) as Button).pressed.emit()
	var ac_reset := bridge.puzzle_engine.get_mechanism_state("acoustic_bell_flagstones")
	_check(
		target_seq.size() == 4 and visual_glyphs.size() == 4
		and int(ac_reset["reset_count"]) == 1 and int(ac_reset["progress_index"]) == 0
		and String(ac_reset["last_visual_cue"]).contains("starts again"),
		"3G. Chamber 5 exposes 4 G-33 visual glyphs & wrong flagstone triggers visual RESET cue",
		"glyphs=%s cue=%s" % [str(visual_glyphs), String(ac_reset["last_visual_cue"])]
	)

	# Click the 4 real flagstone UI buttons in G-33 visual sequence order -> 5/5 UNSEALED!
	for st_id: String in target_seq:
		var sbtn := bridge.find_child("BtnStone_%s" % st_id, true, false) as Button
		sbtn.pressed.emit()
	bridge.step_visuals(0.45)

	var ac_done := bridge.puzzle_engine.get_mechanism_state("acoustic_bell_flagstones")
	var prog5 := bridge.get_puzzle_progress()
	_check(
		bool(ac_done["solved"]) and int(ac_done["progress_index"]) == 4 and int(prog5["locks_engaged"]) == 5,
		"3H. Stepping all 4 Acoustic Bell Flagstones in G-33 visual sequence unlocks Seal #5 (4/5 -> 5/5)"
	)

	# 3I. 3D Reliquary Coffer Unseal Visual State
	var vis5 := bridge.get_altar_visual_state()
	var hdr_lbl := bridge.find_child("VaultProgressLabel", true, false) as Label
	_check(
		bool(prog5["vault_unlocked"]) and bool(vis5["coffer_open"])
		and float(vis5["coffer_lid_deg"]) <= -60.0 and bool(vis5["emerald_beacon_active"])
		and int(vis5["gems_lit"]) == 5 and hdr_lbl != null and hdr_lbl.text.contains("5 / 5 UNSEALED"),
		"3I. Master Reliquary unlocks: 3D coffer lid swings open (-68°), emerald-gold beacon & 5/5 gems glow",
		"lid=%.1f beacon=%s gems=%d" % [float(vis5["coffer_lid_deg"]), str(vis5["emerald_beacon_active"]), int(vis5["gems_lit"])]
	)

	# 3J. 4-Relic Chronicle Discovery Record (900 pence)
	var chron: Dictionary = prog5["chronicle_record"]
	_check(
		String(chron.get("entry_kind", "")) == "secret_vault_discovery"
		and int(prog5["relic_count"]) == 4 and int(prog5["total_treasure_pence"]) == 900
		and int(chron.get("record_id", 0)) > 0,
		"3J. Vault unlock awards 4-relic Chronicle Discovery Record totaling exactly 900 pence",
		"relics=%d pence=%d" % [int(prog5["relic_count"]), int(prog5["total_treasure_pence"])]
	)

	# 3K. Verified 146-SFX Audio Choreography + Headless Mute
	var au := bridge.get_audio_telemetry()
	var emitted_cues: Array = au.get("cues", [])
	_check(
		int(au["catalog_count"]) == 146 and int(au["emitted_count"]) >= 20
		and bool(au["all_verified"]) and bool(au["live_sound_bank_attached"])
		and ("matter_quench_steam" in emitted_cues) and ("door_open" in emitted_cues)
		and ("ui_notice_chime" in emitted_cues) and ("ui_coin_clink" in emitted_cues)
		and AudioServer.is_bus_mute(0),
		"3K. 100%% of emitted SFX cues (%d events) verified in 146-SFX catalog with headless mute intact" % int(au["emitted_count"])
	)

	# ==========================================================================
	# SECTION 4: Multi-Slot PlayerSlots & CaptionStrip Isolation
	# ==========================================================================
	print("\n--- [4] Multi-Slot PlayerSlots & Per-Slot CaptionStrip Isolation ---")
	var pslots := PlayerSlots.new()
	pslots.join(6001, 0, 0)
	pslots.join(6002, 0, 1)
	var synced_ids := bridge.sync_player_slots(pslots, {"weight_milli_kg": 75000})
	var cap0 := bridge.ensure_slot_caption_strip(0)
	var cap1 := bridge.ensure_slot_caption_strip(1)
	cap0.clear_captions()
	cap1.clear_captions()
	cap0.set_suppressed(false)
	cap1.set_suppressed(false)
	_check(
		synced_ids == [0, 1] and cap0 != null and cap1 != null and cap0 != cap1,
		"4A. PlayerSlots sync registers Slot 0 & Slot 1 with independent CaptionStrip instances"
	)

	# (by the newest line of each slot: the log of all slots holds so many lines and lets the oldest go, so its length stands still)
	var newest := func(slot: int) -> int:
		var rows: Array[Dictionary] = bridge.puzzle_engine.get_caption_log(slot)
		return int(rows[-1]["seq"]) if not rows.is_empty() else -1
	var log0_before: int = newest.call(0)
	var log1_before: int = newest.call(1)
	bridge.action_inspect_rune_obelisk(0)
	_check(
		cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 0
		and int(newest.call(0)) > log0_before and int(newest.call(1)) == log1_before,
		"4B. Slot 0 solo inspection routes exclusively to Slot 0 CaptionStrip & log (0 bleed to Slot 1)",
		"c0=%d c1=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count()]
	)

	var log0_after: int = newest.call(0)
	bridge.action_inspect_acoustic_frieze(1)
	_check(
		cap0.visible_caption_count() == 1 and cap1.visible_caption_count() == 1
		and int(newest.call(0)) == log0_after and int(newest.call(1)) > log1_before,
		"4C. Slot 1 solo frieze inspection routes exclusively to Slot 1 CaptionStrip & log (0 bleed to Slot 0)",
		"c0=%d c1=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count()]
	)

	# ==========================================================================
	# SECTION 5: Lossless `$i64` Export / Import Round-Trip & Identical Digest
	# ==========================================================================
	print("\n--- [5] Lossless $i64 Export / Import Round-Trip & Bit-Identical Digest ---")
	var digest_before := bridge.state_digest()
	var exported := bridge.export_state_dict()
	var json_txt := JSON.stringify(exported)
	var reparsed: Variant = JSON.parse_string(json_txt)
	var ps_exp: Dictionary = exported.get("puzzle_state", {}) as Dictionary
	var chron_exp: Dictionary = (ps_exp.get("vault", {}) as Dictionary).get("chronicle_record", {}) as Dictionary
	var has_i64_tags := (
		exported.get("bridge_seed") is Dictionary and (exported["bridge_seed"] as Dictionary).has("$i64")
		and exported.get("chamber_id") is Dictionary and (exported["chamber_id"] as Dictionary).has("$i64")
		and ps_exp.get("sim_seed") is Dictionary and (ps_exp["sim_seed"] as Dictionary).has("$i64")
		and chron_exp.get("record_id") is Dictionary and (chron_exp["record_id"] as Dictionary).has("$i64")
	)
	_check(
		has_i64_tags and reparsed is Dictionary,
		"5A. export_state_dict encodes all 64-bit IDs with lossless $i64 tags & survives JSON round-trip"
	)

	var clone_orph_before := _orphan_count()
	var restored_bridge := DungeonReliquaryBridge.new()
	restored_bridge.name = "RestoredReliquaryBridge"
	root.add_child(restored_bridge)
	restored_bridge.setup(altar_pos, 12345, "Placeholder")
	var imp_res := restored_bridge.import_state_dict_checked(reparsed as Dictionary)
	var digest_after := restored_bridge.state_digest()
	var r_vis := restored_bridge.get_altar_visual_state()
	var r_prog := restored_bridge.get_puzzle_progress()
	_check(
		bool(imp_res.get("ok", false)) and digest_before.length() == 64 and digest_before == digest_after
		and bool(r_prog["vault_unlocked"]) and int(r_prog["total_treasure_pence"]) == 900
		and bool(r_vis["coffer_open"]) and float(r_vis["coffer_lid_deg"]) <= -60.0,
		"5B. import_state_dict restores 5/5 unsealed state, 3D coffer open & bit-identical digest",
		"%s vs %s" % [digest_before.left(16), digest_after.left(16)]
	)

	restored_bridge.prepare_for_teardown()
	root.remove_child(restored_bridge)
	restored_bridge.free()
	await _settle(2)
	var clone_orph_delta := _orphan_count() - clone_orph_before
	_check(
		clone_orph_delta == 0,
		"5C. Standalone DungeonReliquaryBridge teardown leaves 0 leaked orphan nodes",
		"delta=%d" % clone_orph_delta
	)

	_digest_payload["reliquary"] = {
		"bridge_digest": digest_before,
		"locks_engaged": int(prog5["locks_engaged"]),
		"total_pence": int(prog5["total_treasure_pence"]),
		"relic_count": int(prog5["relic_count"]),
		"conserved_mm": total_mm,
		"catalog_count": int(au["catalog_count"]),
		"emitted_count": int(au["emitted_count"]),
		"visual_glyphs": visual_glyphs,
		"coffer_lid_deg": float(vis5["coffer_lid_deg"]),
	}

	# ==========================================================================
	# SECTION 6: Zero-Orphan RealmLauncher.return_to_menu() & Static Hygiene
	# ==========================================================================
	print("\n--- [6] Zero-Orphan Return-to-Menu Teardown & Static Hygiene Audit ---")
	var ret_res := launcher.return_to_menu()
	await _settle(5)
	await _settle_physics(2)
	var orphans_after_return := _orphan_count() - base_orphans
	var amb_after_return := _ambience_bus_fx_count()
	_check(
		bool(ret_res.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and launcher.active_world == null and orphans_after_return == 0 and amb_after_return == base_amb_fx,
		"6A. RealmLauncher.return_to_menu() tears down Sunken Vault + Reliquary with 0 leaked orphans",
		"scene=%s orphans=%d amb_fx=%d/%d" % [launcher.active_scene_id, orphans_after_return, amb_after_return, base_amb_fx]
	)

	launcher.get_parent().remove_child(launcher)
	launcher.free()
	await _settle(4)
	_cleanup_temp_dirs()
	var final_orphans := _orphan_count() - base_orphans
	_check(
		final_orphans == 0 and AudioServer.is_bus_mute(0),
		"6B. Full RealmLauncher teardown leaves 0 leaked orphan nodes & preserves headless mute",
		"orphans=%d muted=%s" % [final_orphans, str(AudioServer.is_bus_mute(0))]
	)

	# Static hygiene audit on Wave 7 owned scripts
	var hygiene_hits := _run_static_hygiene([
		"res://scenes/dungeon/dungeon_reliquary_bridge.gd",
		"res://scenes/dungeon/dungeon.gd",
		"res://tests/wave7_dungeon/test_wave7_dungeon_reliquary.gd",
	])
	_check(
		hygiene_hits.is_empty(),
		"6C. Static hygiene audit clean (0 raw keys, 0 singletons, 0 raw RNG, 0 unsafe binary serialization)",
		str(hygiene_hits)
	)

	_digest_payload["teardown"] = {
		"orphans_after_return": orphans_after_return,
		"final_orphans": final_orphans,
		"hygiene_hits": hygiene_hits.size(),
	}

	var final_digest := RealmRng.hash_variant(_digest_payload)
	_check(final_digest.length() == 64 and _failed == 0, "6D. Canonical SHA-256 WAVE7_DUNGEON_DIGEST computed cleanly")
	print("\nWAVE7_DUNGEON_DIGEST=%s" % final_digest)
	print("=== WAVE 7 DUNGEON RELIQUARY SUMMARY: %d PASS, %d FAIL ===" % [_passed, _failed])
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
