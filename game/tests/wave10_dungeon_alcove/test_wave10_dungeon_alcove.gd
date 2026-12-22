extends SceneTree
## Wave 10A Sunken Vault Alchemist's Alcove, Sanctified Font & Crypt Lore Lectern Verification Suite
## (38 deterministic gates; 0 leaked orphan nodes; bit-identical WAVE10_DUNGEON_ALCOVE_DIGEST).
##
## Run TWICE headless and assert bit-identical WAVE10_DUNGEON_ALCOVE_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/wave10_dungeon_alcove/test_wave10_dungeon_alcove.gd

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
	var base := ProjectSettings.globalize_path("user://wave10_dungeon_alcove_tmp")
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
	print("=== WAVE 10A SUNKEN VAULT ALCHEMIST'S ALCOVE, SANCTIFIED FONT & CRYPT LORE SUITE ===")
	AudioServer.set_bus_mute(0, true)
	await _settle(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_bus_fx_count()

	var prefs_dir := _make_temp_dir("prefs")
	var saves_dir := _make_temp_dir("saves")

	# ==========================================================================
	# SECTION 1: Sunken Vault Boot, Solid Voxel Floor Grounding & >= 3.5 m Clearance
	# ==========================================================================
	print("\n--- [1] Sunken Vault Boot, Grounded Sanctuary Placement & Safe Clearance ---")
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
	var alcove: DungeonAlchemyAlcove = dung.get("alcove_sanctuary") as DungeonAlchemyAlcove if dung != null else null
	var hw: DungeonHazardsWarden = dung.get("hazards_warden") as DungeonHazardsWarden if dung != null else null
	var bridge: DungeonReliquaryBridge = dung.get("reliquary_bridge") as DungeonReliquaryBridge if dung != null else null
	_check(
		bool(d_res.get("ok", false)) and dung != null and alcove != null and hw != null and bridge != null
		and alcove.herbalism_sim != null and alcove.alchemy_forge != null and alcove.item_ledger != null
		and alcove.herbalism_sim.biome_ids().size() == _biome_n() and alcove.catalog_count() == 146,
		"1A. Sunken Vault boots with DungeonAlchemyAlcove + HerbalismSim (37 biomes) + M9AlchemyForge + 146-SFX",
		"alcove=%s biomes=%d sfx=%d" % [
			str(alcove != null),
			alcove.herbalism_sim.biome_ids().size() if alcove != null and alcove.herbalism_sim != null else 0,
			alcove.catalog_count() if alcove != null else 0,
		]
	)

	var cfg: DungeonSceneConfig = dung.get("scene_config") as DungeonSceneConfig
	var bench_pos := alcove.get_station_position("alchemy_bench")
	var font_pos := alcove.get_station_position("sanctified_font")
	var lectern_pos := alcove.get_station_position("crypt_lectern")

	_check(
		_is_voxel_floor_grounded(dung, bench_pos, alcove.get_station_voxel("alchemy_bench"), cfg),
		"1B. Alchemist's Alembic Bench grounded flush on verified solid voxel floor cell inside HALL",
		"pos=%s vox=%s" % [str(bench_pos), str(alcove.get_station_voxel("alchemy_bench"))]
	)
	_check(
		_is_voxel_floor_grounded(dung, font_pos, alcove.get_station_voxel("sanctified_font"), cfg),
		"1C. Sanctified Restorative Font grounded flush on verified solid voxel floor cell inside HALL",
		"pos=%s vox=%s" % [str(font_pos), str(alcove.get_station_voxel("sanctified_font"))]
	)
	_check(
		_is_voxel_floor_grounded(dung, lectern_pos, alcove.get_station_voxel("crypt_lectern"), cfg),
		"1D. Carved Crypt Lore Lectern grounded flush on verified solid voxel floor cell inside HALL",
		"pos=%s vox=%s" % [str(lectern_pos), str(alcove.get_station_voxel("crypt_lectern"))]
	)

	# Clearance >= 3.5 m against Reliquary Altar, ALL 4 Braziers, ALL 3 Traps, AND Vault Warden!
	var altar_pos: Vector3 = dung.call(&"get_reliquary_altar_position") as Vector3
	var hazard_points: Array[Vector3] = [altar_pos, hw.get_warden_position()]
	for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
		hazard_points.append(hw.get_brazier_position(bid))
	for tid: String in DungeonHazardsWarden.TRAP_ORDER:
		hazard_points.append(hw.get_trap_position(tid))

	var p_west: Vector3 = dung.call(&"vpos", Vector3(236.0, float(cfg.floor_y), 196.0)) as Vector3
	var p_east: Vector3 = dung.call(&"vpos", Vector3(330.0, float(cfg.floor_y), 196.0)) as Vector3
	var min_landmark_dist := 999.0
	var min_pillar_dist := 999.0
	for sp: Vector3 in [bench_pos, font_pos, lectern_pos]:
		for hp: Vector3 in hazard_points:
			min_landmark_dist = minf(min_landmark_dist, Vector2(sp.x - hp.x, sp.z - hp.z).length())
		min_pillar_dist = minf(min_pillar_dist, minf(
			Vector2(sp.x - p_west.x, sp.z - p_west.z).length(),
			Vector2(sp.x - p_east.x, sp.z - p_east.z).length()
		))
	_check(
		min_landmark_dist >= 3.5 and min_pillar_dist >= 1.8,
		"1E. All 3 sanctuary landmarks >= 3.5 m clear of Reliquary Altar, 4 Braziers, 3 Traps & Vault Warden",
		"min_landmark=%.2fm min_pillar=%.2fm" % [min_landmark_dist, min_pillar_dist]
	)

	var bench_beside: Dictionary = dung.call(&"dungeon_safe_spawn", bench_pos + Vector3(0.0, 0.5, 1.1)) as Dictionary
	var font_beside: Dictionary = dung.call(&"dungeon_safe_spawn", font_pos + Vector3(0.0, 0.5, 1.1)) as Dictionary
	var lectern_beside: Dictionary = dung.call(&"dungeon_safe_spawn", lectern_pos + Vector3(0.0, 0.5, 1.1)) as Dictionary
	_check(
		bool(bench_beside.get("ok", false)) and bool(font_beside.get("ok", false)) and bool(lectern_beside.get("ok", false))
		and AudioServer.is_bus_mute(0) and _ambience_bus_fx_count() == base_amb_fx + _director_bus_fx(),
		"1F. Safe-spawn clear beside all 3 sanctuary stations; headless mute & Ambience bus untouched"
	)

	var pr_bench := alcove.update_proximity_prompt(bench_pos + Vector3(0.0, 0.0, 1.0), true)
	var pr_font := alcove.update_proximity_prompt(font_pos + Vector3(0.0, 0.0, 1.0), true)
	var pr_lect := alcove.update_proximity_prompt(lectern_pos + Vector3(0.0, 0.0, 1.0), true)
	var pr_far_altar := not alcove.update_proximity_prompt(altar_pos, true)
	var pr_far_warden := not alcove.update_proximity_prompt(hw.get_warden_position(), true)
	_check(
		pr_bench and pr_font and pr_lect and pr_far_altar and pr_far_warden,
		"1G. Diegetic proximity prompts activate near all 3 sanctuary stations and stay hidden at Altar & Warden"
	)

	# ==========================================================================
	# SECTION 2: Alchemist's Alembic Bench (HerbalismSim + M9AlchemyForge)
	# ==========================================================================
	print("\n--- [2] Alchemist's Alembic Bench (Live HerbalismSim & M9AlchemyForge Actions) ---")
	var cam: Camera3D = dung.get("_cam") as Camera3D
	cam.global_position = (bench_beside["position"] as Vector3) + Vector3(0.0, cfg.eye_height_m(), 0.0)
	dung.call(&"_toggle_walk")
	await _settle_physics(2)
	dung._unhandled_input(_make_action_press(&"interact"))
	await _settle(2)

	var btn_oil := alcove.find_child("BtnAlcoveTorchOil", true, false) as Button
	var btn_venom := alcove.find_child("BtnAlcoveVenomAntidote", true, false) as Button
	var btn_iron := alcove.find_child("BtnAlcoveIronbarkTincture", true, false) as Button
	_check(
		bool(dung.call(&"is_alchemy_alcove_open")) and alcove.active_station_id == "alchemy_bench"
		and not bool(dung.get("_walking")) and bool(dung.get("_alcove_paused_walk"))
		and btn_oil != null and btn_venom != null and btn_iron != null,
		"2A. Canonical `interact` in walk mode near Alembic Bench opens Dark-Stone overlay & pauses walk"
	)

	btn_oil.pressed.emit()
	var p0_oil := alcove.get_slot_profile(0)
	var forge0 := alcove.alchemy_forge.get_slot_state(0)
	var herb0 := alcove.herbalism_sim.get_herbal_catalog(0)
	_check(
		int(p0_oil.get("torch_oil_flasks", 0)) == 1 and int(p0_oil.get("oil_charges", 0)) == 2
		and int(p0_oil.get("sightline_bonus_milli", 0)) == 150
		and int(forge0.get("brews_completed", 0)) == 1
		and herb0.has("myrrh_resin"),
		"2B. Distill Torch-Oil Flask mints live M9AlchemyForge flask via HerbalismSim (+2 oil, +15%% sightline)"
	)

	# Distill 3 more flasks -> charges climb while sightline caps cleanly at +45% (450 milli)
	btn_oil.pressed.emit()
	btn_oil.pressed.emit()
	btn_oil.pressed.emit()
	var p0_oil_cap := alcove.get_slot_profile(0)
	_check(
		int(p0_oil_cap.get("torch_oil_flasks", 0)) == 4 and int(p0_oil_cap.get("oil_charges", 0)) == 8
		and int(p0_oil_cap.get("sightline_bonus_milli", 0)) == DungeonAlchemyAlcove.TORCH_OIL_SIGHTLINE_CAP_MILLI,
		"2C. Repeated Torch-Oil distillation accumulates oil charges & caps sightline cleanly at +45%%"
	)

	btn_venom.pressed.emit()
	var p0_ven := alcove.get_slot_profile(0)
	var h0_st := alcove.herbalism_sim.get_slot_state(0)
	_check(
		int(p0_ven.get("venom_antidotes", 0)) == 1 and int(p0_ven.get("venom_ward_charges", 0)) == 2
		and bool(p0_ven.get("venom_ward_active", false))
		and (h0_st.get("poultices_brewed", []) as Array).size() >= 1,
		"2D. Brew Venom-Ward Antidote runs HerbalismSim.brew_poultice(`mycelia_antidote`) & activates Venom-Ward"
	)

	var poise_before := int(hw.combat_director.get_slot_state(0).get("max_poise_milli", 60000))
	btn_iron.pressed.emit()
	var p0_iron := alcove.get_slot_profile(0)
	var poise_after := int(hw.combat_director.get_slot_state(0).get("max_poise_milli", 60000))
	var cur_poise_after := int(hw.combat_director.get_slot_state(0).get("poise_milli", 60000))
	_check(
		int(p0_iron.get("ironbark_tinctures", 0)) == 1 and bool(p0_iron.get("ironbark_poise_buff_active", false))
		and int(p0_iron.get("ironbark_poise_bonus_milli", 0)) == 25000
		and poise_after == poise_before + 25000 and cur_poise_after == poise_after,
		"2E. Mix Ironbark Tincture grants +25 Poise buff & syncs live into hazards_warden CombatFeelDirector",
		"poise %d -> %d" % [poise_before, poise_after]
	)

	var bench_lt := alcove.find_child("AlchemyBenchGreenLanternLight", true, false) as OmniLight3D
	var lt_e0 := bench_lt.light_energy if bench_lt != null else 0.0
	alcove.step_visuals(0.41)
	var lt_e1 := bench_lt.light_energy if bench_lt != null else 0.0
	dung._unhandled_input(_make_action_press(&"menu_back"))
	await _settle(2)
	_check(
		bench_lt != null and lt_e1 > 2.0 and not is_equal_approx(lt_e0, lt_e1)
		and not bool(dung.call(&"is_alchemy_alcove_open")) and bool(dung.get("_walking"))
		and not bool(dung.get("_alcove_paused_walk")) and AudioServer.is_bus_mute(0),
		"2F. Alembic green lantern pulses deterministically; canonical `menu_back` closes panel & restores walk"
	)

	# ==========================================================================
	# SECTION 3: Sanctified Restorative Font & Live HazardsWarden HP/Stam Sync
	# ==========================================================================
	print("\n--- [3] Sanctified Restorative Font, Live HP/Stam Sync, Anointment & Offerings ---")
	# Inflict real combat wear on Slot 0 inside hazards_warden.combat_director
	var hw_slots: Dictionary = hw.combat_director.get("_slots") as Dictionary
	(hw_slots[0] as Dictionary)["hp_milli"] = 48000
	(hw_slots[0] as Dictionary)["stamina_milli"] = 35000
	var damaged_duel := hw.get_warden_duel_state(0)
	_check(
		int(damaged_duel.get("player_hp_milli", 100000)) == 48000
		and int(damaged_duel.get("player_stamina_milli", 100000)) == 35000,
		"3A. Delver Slot 0 carries combat wear (HP 48/100, STAM 35/100) inside hazards_warden before drinking"
	)

	var walker: CharacterBody3D = dung.get("_walker") as CharacterBody3D
	walker.global_position = font_beside["position"] as Vector3
	cam.global_position = walker.global_position + Vector3(0.0, cfg.eye_height_m(), 0.0)
	dung._unhandled_input(_make_action_press(&"interact"))
	await _settle(2)

	var btn_drink := alcove.find_child("BtnAlcoveDrinkSpring", true, false) as Button
	var btn_anoint := alcove.find_child("BtnAlcoveAnointBlade", true, false) as Button
	var btn_coin := alcove.find_child("BtnAlcoveOfferCoin", true, false) as Button
	_check(
		bool(dung.call(&"is_alchemy_alcove_open")) and alcove.active_station_id == "sanctified_font"
		and not bool(dung.get("_walking")) and btn_drink != null and btn_anoint != null and btn_coin != null,
		"3B. Canonical `interact` near Sanctified Font opens Restorative Font overlay with 3 sacred rites"
	)

	btn_drink.pressed.emit()
	var after_drink1 := hw.get_warden_duel_state(0)
	var p0_dr1 := alcove.get_slot_profile(0)
	_check(
		int(after_drink1.get("player_hp_milli", 0)) == 93000
		and int(after_drink1.get("player_stamina_milli", 0)) == 90000
		and int(p0_dr1.get("spring_drinks_count", 0)) == 1,
		"3C. Drink from Vault Spring restores HP (48->93) & Stamina (35->90) live inside hazards_warden!",
		"hp=%d stam=%d" % [int(after_drink1.get("player_hp_milli", 0)), int(after_drink1.get("player_stamina_milli", 0))]
	)

	btn_drink.pressed.emit()
	var after_drink2 := hw.get_warden_duel_state(0)
	_check(
		int(after_drink2.get("player_hp_milli", 0)) == 100000
		and int(after_drink2.get("player_stamina_milli", 0)) == 100000,
		"3D. Second spring drink tops HP & Stamina cleanly to 100/100 without exceeding max caps"
	)

	btn_anoint.pressed.emit()
	var p0_an := alcove.get_slot_profile(0)
	var font_lt := alcove.find_child("SanctifiedFontCyanLight", true, false) as OmniLight3D
	alcove.step_visuals(0.15)
	_check(
		bool(p0_an.get("blade_anointed", false)) and int(p0_an.get("anointed_strikes_remaining", 0)) == 5
		and int(p0_an.get("sanctified_edge_bonus_milli", 0)) == 200
		and font_lt != null and font_lt.light_energy > 2.5,
		"3E. Anoint Blade with Consecrated Water grants +20%% sanctified edge (5 strikes) & cyan shimmer"
	)

	btn_coin.pressed.emit()
	btn_coin.pressed.emit()
	var p0_coin := alcove.get_slot_profile(0)
	dung._unhandled_input(_make_action_press(&"ui_cancel"))
	await _settle(2)
	_check(
		int(p0_coin.get("silver_offerings_count", 0)) == 2
		and int(p0_coin.get("total_silver_offered_pence", 0)) == 50
		and int(p0_coin.get("silver_purse_pence", 0)) == 200
		and bool(p0_coin.get("delvers_blessing_active", false)) and int(p0_coin.get("blessing_tier", 0)) == 2
		and not bool(dung.call(&"is_alchemy_alcove_open")) and bool(dung.get("_walking")),
		"3F. Silver Coin offerings deduct 25p each, raise Delver's Blessing Tier I->II, & `ui_cancel` restores walk"
	)

	# ==========================================================================
	# SECTION 4: Carved Crypt Lore Lectern (4 Tablets -> 4/4 Crypt Scholar Award)
	# ==========================================================================
	print("\n--- [4] Carved Crypt Lore Lectern (4 Tablets & Crypt Scholar Bonus) ---")
	# Switch to fly mode and interact via canonical `shove` near Crypt Lore Lectern
	dung.call(&"_toggle_walk")
	cam.global_position = lectern_pos + Vector3(0.55, 1.35, 0.70)
	dung._unhandled_input(_make_action_press(&"shove"))
	await _settle(2)

	var btn_t0 := alcove.find_child("BtnAlcoveTablet_0", true, false) as Button
	var btn_t1 := alcove.find_child("BtnAlcoveTablet_1", true, false) as Button
	var btn_t2 := alcove.find_child("BtnAlcoveTablet_2", true, false) as Button
	var btn_t3 := alcove.find_child("BtnAlcoveTablet_3", true, false) as Button
	var halo := alcove.find_child("CryptScholarHalo", true, false) as MeshInstance3D
	_check(
		bool(dung.call(&"is_alchemy_alcove_open")) and alcove.active_station_id == "crypt_lectern"
		and btn_t0 != null and btn_t1 != null and btn_t2 != null and btn_t3 != null
		and halo != null and not halo.visible,
		"4A. Canonical `shove` in fly mode near Crypt Lectern opens Lore overlay (0/4, Scholar Halo hidden)"
	)

	btn_t0.pressed.emit()
	var p0_t1 := alcove.get_slot_profile(0)
	_check(
		(p0_t1.get("discovered_tablets", []) as Array).size() == 1
		and (p0_t1.get("discovered_tablets", []) as Array).has("builders_mirror_axiom")
		and not bool(p0_t1.get("crypt_scholar_awarded", true)),
		"4B. Deciphering Tablet I (The Builder's Mirror Axiom) records 1/4 discovery cleanly"
	)

	btn_t1.pressed.emit()
	btn_t0.pressed.emit()  # Re-reading Tablet I stays idempotent
	var p0_t2 := alcove.get_slot_profile(0)
	_check(
		(p0_t2.get("discovered_tablets", []) as Array).size() == 2
		and (p0_t2.get("discovered_tablets", []) as Array).has("song_of_five_flagstones"),
		"4C. Deciphering Tablet II (Song of the Five Flagstones) reaches 2/4; re-reads stay idempotent"
	)

	btn_t2.pressed.emit()
	var p0_t3 := alcove.get_slot_profile(0)
	_check(
		(p0_t3.get("discovered_tablets", []) as Array).size() == 3
		and (p0_t3.get("discovered_tablets", []) as Array).has("oath_of_iron_warden")
		and not bool(p0_t3.get("crypt_scholar_awarded", true)),
		"4D. Deciphering Tablet III (Oath of the Iron Warden) reaches 3/4 with Warden tactical hint"
	)

	btn_t3.pressed.emit()
	var p0_t4 := alcove.get_slot_profile(0)
	_check(
		(p0_t4.get("discovered_tablets", []) as Array).size() == 4
		and bool(p0_t4.get("crypt_scholar_awarded", false))
		and int(p0_t4.get("scholar_valor_pence", 0)) == DungeonAlchemyAlcove.CRYPT_SCHOLAR_BONUS_PENCE
		and halo.visible,
		"4E. Deciphering Tablet IV (Seal of the Sunken Reliquary) completes 4/4 -> awards Crypt Scholar (+350p) & Halo!"
	)

	var sw1 := alcove.switch_station_tab("alchemy_bench")
	var sw2 := alcove.switch_station_tab("sanctified_font")
	var sw3 := alcove.switch_station_tab("crypt_lectern")
	_check(
		bool(sw1.get("ok", false)) and bool(sw2.get("ok", false)) and bool(sw3.get("ok", false))
		and alcove.active_station_id == "crypt_lectern" and alcove.is_panel_open,
		"4F. Station tab switching cycles cleanly across Alembic Bench, Sanctified Font & Crypt Lectern"
	)
	dung.call(&"action_close_alchemy_alcove")

	# ==========================================================================
	# SECTION 5: Multi-Slot Isolation (Slot 0 vs Slot 1) & CaptionStrip Isolation
	# ==========================================================================
	print("\n--- [5] Multi-Slot Isolation (Slot 0 vs Slot 1) & CaptionStrip Isolation ---")
	alcove.register_slot(1, {"actor_name": "Apothecary Mira"})
	hw.register_slot(1, {"actor_name": "Apothecary Mira"})
	var cap0 := alcove.ensure_slot_caption_strip(0)
	var cap1 := alcove.ensure_slot_caption_strip(1)
	cap0.clear_captions()
	cap1.clear_captions()
	cap0.set_suppressed(false)
	cap1.set_suppressed(false)

	var p1_init := alcove.get_slot_profile(1)
	_check(
		int(p1_init.get("torch_oil_flasks", -1)) == 0
		and int(p1_init.get("silver_purse_pence", 0)) == 250
		and int(p1_init.get("silver_offerings_count", -1)) == 0
		and (p1_init.get("discovered_tablets", []) as Array).is_empty()
		and not bool(p1_init.get("crypt_scholar_awarded", true)),
		"5A. Slot 1 registers with completely independent flasks, purse, offerings & 0/4 Crypt Lore state"
	)

	var s0_before := alcove.get_slot_profile(0)
	alcove.action_alchemy_brew("venom_ward_antidote", 1)
	alcove.action_font_offer_silver_coin(1)
	alcove.action_decipher_tablet("builders_mirror_axiom", 1)
	alcove.action_decipher_tablet("oath_of_iron_warden", 1)

	var s0_after := alcove.get_slot_profile(0)
	var s1_after := alcove.get_slot_profile(1)
	_check(
		int(s0_after["venom_antidotes"]) == int(s0_before["venom_antidotes"])
		and int(s0_after["silver_purse_pence"]) == int(s0_before["silver_purse_pence"])
		and (s0_after["discovered_tablets"] as Array).size() == 4
		and int(s1_after["venom_antidotes"]) == 1
		and int(s1_after["silver_purse_pence"]) == 225
		and (s1_after["discovered_tablets"] as Array).size() == 2
		and not bool(s1_after["crypt_scholar_awarded"]),
		"5B. Slot 1 brews, silver offerings & lore discoveries isolate strictly to Slot 1 (0 bleed to Slot 0)"
	)

	# Slot 1 spring heal affects Slot 1 vitals only inside hazards_warden
	var hw_slots2: Dictionary = hw.combat_director.get("_slots") as Dictionary
	(hw_slots2[0] as Dictionary)["hp_milli"] = 70000
	(hw_slots2[1] as Dictionary)["hp_milli"] = 40000
	alcove.action_font_drink_spring(1)
	var d0_hp := int(hw.get_warden_duel_state(0).get("player_hp_milli", 0))
	var d1_hp := int(hw.get_warden_duel_state(1).get("player_hp_milli", 0))
	_check(
		d0_hp == 70000 and d1_hp == 85000,
		"5C. Slot 1 Sanctified Font drink heals Slot 1 live (40->85) without touching Slot 0 (stays 70)",
		"slot0_hp=%d slot1_hp=%d" % [d0_hp, d1_hp]
	)

	cap0.clear_captions()
	cap1.clear_captions()
	alcove.action_font_anoint_blade(1)
	_check(
		cap0.visible_caption_count() == 0 and cap1.visible_caption_count() >= 1,
		"5D. Slot 1 sanctuary cues route exclusively to Slot 1 CaptionStrip (0 bleed to Slot 0)",
		"cap0=%d cap1=%d" % [cap0.visible_caption_count(), cap1.visible_caption_count()]
	)

	# ==========================================================================
	# SECTION 6: Upright Dark-Stone UiSkin (720p & 1080p) & Lossless $i64 Round-Trip
	# ==========================================================================
	print("\n--- [6] Upright Dark-Stone UiSkin (720p & 1080p), 146-SFX & Lossless $i64 Round-Trip ---")
	var dark_spec := UiSkin.get_skin_spec("dark")
	var dark_val := UiSkin.validate_skin_spec(dark_spec, 1080, 1.0)
	dung.call(&"_toggle_walk")
	await _settle_physics(2)

	var all_layouts_ok := true
	for st_id: String in DungeonAlchemyAlcove.STATION_ORDER:
		dung.call(&"action_open_alchemy_alcove", st_id, 0)
		await _settle(2)
		var f720 := alcove.check_panel_fits_viewport(Vector2(1280.0, 720.0))
		var f1080 := alcove.check_panel_fits_viewport(Vector2(1920.0, 1080.0))
		if not bool(f720.get("ok", false)) or not bool(f1080.get("ok", false)):
			all_layouts_ok = false
	dung._unhandled_input(_make_action_press(&"pause"))
	await _settle(2)
	var esc_restored := (not bool(dung.call(&"is_alchemy_alcove_open"))) and bool(dung.get("_walking"))
	_check(
		bool(dark_val.get("ok", false)) and float(dark_val.get("contrast", 0.0)) >= 4.5
		and all_layouts_ok and esc_restored,
		"6A. Dark-Stone UiSkin across all 3 stations upright, WCAG >= 4.5:1, zero clipping at 720p & 1080p, Esc restores walk",
		"contrast=%.2f layouts=%s esc=%s" % [float(dark_val.get("contrast", 0.0)), str(all_layouts_ok), str(esc_restored)]
	)

	var digest_before := alcove.state_digest()
	var exported := alcove.export_state_dict()
	var json_txt := JSON.stringify(exported)
	var reparsed: Variant = JSON.parse_string(json_txt)
	var herb_exp: Dictionary = exported.get("herbalism_sim_state", {}) as Dictionary
	var has_i64_tags := (
		exported.get("alcove_seed") is Dictionary and (exported["alcove_seed"] as Dictionary).has("$i64")
		and herb_exp.get("botany_epoch_id") is Dictionary and (herb_exp["botany_epoch_id"] as Dictionary).has("$i64")
		and exported.has("alchemy_forge_state")
	)
	_check(
		has_i64_tags and reparsed is Dictionary,
		"6B. export_state_dict emits lossless $i64 tags (> 2^53) & survives JSON round-trip cleanly"
	)

	var clone_orph_before := _orphan_count()
	var restored := DungeonAlchemyAlcove.new()
	restored.name = "RestoredAlchemyAlcove"
	root.add_child(restored)
	restored.setup({
		"stations": {
			"alchemy_bench": bench_pos,
			"sanctified_font": font_pos,
			"crypt_lectern": lectern_pos,
		},
	}, 1234)
	var imp_ok := restored.import_state_dict(reparsed as Dictionary)
	var digest_after := restored.state_digest()
	_check(
		imp_ok and digest_before.length() == 64 and digest_before == digest_after
		and int(restored.get_slot_profile(0).get("torch_oil_flasks", 0)) == 4
		and bool(restored.get_slot_profile(0).get("crypt_scholar_awarded", false))
		and int(restored.get_slot_profile(1).get("venom_antidotes", 0)) == 1
		and (restored.get_slot_profile(1).get("discovered_tablets", []) as Array).size() == 2,
		"6C. import_state_dict restores exact multi-slot alchemy/font/lore state with bit-identical SHA-256 digest",
		"%s vs %s" % [digest_before.left(16), digest_after.left(16)]
	)

	var receipts := alcove.get_audio_receipts()
	var all_sfx_verified := not receipts.is_empty()
	for r: Dictionary in receipts:
		if not bool(r.get("verified_in_catalog", false)):
			all_sfx_verified = false
	_check(
		all_sfx_verified,
		"6D. All %d emitted sanctuary audio receipts verified against 146-SFX catalog" % receipts.size()
	)

	restored.prepare_for_teardown()
	root.remove_child(restored)
	restored.free()
	await _settle(2)
	var clone_orph_delta := _orphan_count() - clone_orph_before
	_check(
		clone_orph_delta == 0,
		"6E. Standalone DungeonAlchemyAlcove teardown leaves 0 leaked orphan nodes",
		"delta=%d" % clone_orph_delta
	)

	var summary: Dictionary = dung.call(&"get_alchemy_alcove_summary") as Dictionary
	_digest_payload["alchemy_alcove"] = {
		"state_digest": digest_before,
		"slot0_flasks": int(summary.get("slot_torch_oil_flasks", 0)),
		"slot0_sightline_milli": int(summary.get("slot_sightline_bonus_milli", 0)),
		"slot0_tablets": int(summary.get("slot_tablets_discovered", 0)),
		"slot0_scholar": bool(summary.get("slot_crypt_scholar_awarded", false)),
		"slot1_venom": int(alcove.get_slot_profile(1).get("venom_antidotes", 0)),
		"slot1_purse": int(alcove.get_slot_profile(1).get("silver_purse_pence", 0)),
		"slot1_hp_after_spring": d1_hp,
	}

	# ==========================================================================
	# SECTION 7: Zero-Orphan Teardown, Static Hygiene Audit & Canonical Digest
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
		"7A. RealmLauncher.return_to_menu() tears down Sunken Vault + AlchemyAlcove with 0 leaked orphans",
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
		"res://scenes/dungeon/dungeon_alchemy_alcove.gd",
		"res://scenes/dungeon/dungeon.gd",
		"res://tests/wave10_dungeon_alcove/test_wave10_dungeon_alcove.gd",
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
	_check(final_digest.length() == 64 and _failed == 0, "7D. Canonical SHA-256 WAVE10_DUNGEON_ALCOVE_DIGEST computed cleanly")
	print("\nWAVE10_DUNGEON_ALCOVE_DIGEST=%s" % final_digest)
	print("=== WAVE 10A DUNGEON ALCHEMY ALCOVE SUMMARY: %d PASS, %d FAIL ===" % [_passed, _failed])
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


## How many biomes the catalogue lists (data/biomes/_index.json): every system must know each of them, however many there are.
static func _biome_n() -> int:
	var idx: Variant = DataRoot.load_json("biomes/_index.json")
	return maxi(37, ((idx as Dictionary).get("biomes", []) as Array).size() if idx is Dictionary else 0)
