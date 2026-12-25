extends SceneTree
## Wave 7 Sunken Vault Live Interactive Reliquary Puzzle Chamber — 1920x1080 Forward+ Vulkan MSAA 4x Showcase.
##
## Launches the live Sunken Vault Dungeon (`dungeon.tscn`) via `RealmLauncher`, solves all 5
## mechanisms live through `DungeonReliquaryBridge` (unsealing the 3D Reliquary Coffer with
## emerald-gold beacon, MatterSim steam wisps, golden mirror beam & 5 glowing seal gems),
## opens the upright dark-stone `UiSkin` 5-Chamber Reliquary Puzzle Panel (`5/5 UNSEALED` +
## G-33 Acoustic Visual Glyph Sequence + 4-Relic 10,650p Chronicle Treasure Ledger), and renders:
##   game/tests/wave7_dungeon/results/wave7_dungeon_live_puzzle_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave7_dungeon/tools/capture_wave7_dungeon_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/wave7_dungeon/results/wave7_dungeon_live_puzzle_showcase.png"
const CAP_W := 1920
const CAP_H := 1080

var _temp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
		root.unfocusable = true
	call_deferred(&"_run")


func _render_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int = 3) -> void:
	for _i in n:
		await physics_frame


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_cap_w7_dungeon_%s_%d" % [tag, OS.get_process_id()])
	if DirAccess.dir_exists_absolute(path):
		_rm_tree(path)
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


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


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave7_dungeon_showcase: failed to load launcher.tscn")
		quit(1)
		return

	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(4)

	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_DUNGEON,
		"theme_id": "fantasy",
		"slot": 0,
		"use_disk_cache": false,
	})
	await _physics_frames(5)
	await _render_frames(6)

	var dung: Node3D = launcher.active_world as Node3D
	var bridge: DungeonReliquaryBridge = dung.get("reliquary_bridge") as DungeonReliquaryBridge if dung != null else null
	if dung == null or bridge == null:
		printerr("capture_wave7_dungeon_showcase: Sunken Vault or DungeonReliquaryBridge missing")
		quit(1)
		return

	# Register 2-player party slots and solve all 5 chambers live!
	bridge.register_slot(0, 5001, {"actor_name": "Sir Aldric", "weight_milli_kg": 75000})
	bridge.register_slot(1, 5002, {"actor_name": "Lady Rowena", "weight_milli_kg": 75000})
	dung.call(&"action_open_reliquary", 0)

	# 1. Rune Dial Obelisk
	bridge.action_inspect_rune_obelisk(0)
	bridge.action_align_rune_obelisk(0)

	# 2. Counterweight Portcullis (Co-op Dual-Plate 150.0 kg!)
	bridge.action_step_portcullis_plate(0, "plate_a")
	bridge.action_step_portcullis_plate(1, "plate_b")

	# 3. Floodgate Sluice & MatterSim Oil-Fire Quench (600 / 1500 / 600 = 2700 mm exact)
	bridge.action_turn_sluice_valve(0, "valve_upper_to_canal", 1200)
	bridge.action_board_timber_raft(0)
	bridge.action_turn_sluice_valve(1, "valve_canal_to_grate", 600)
	bridge.action_turn_sluice_valve(0, "valve_upper_to_canal", 600)

	# 4. Brazier-Mirror Relay (Ignite + 3 Bronze Mirrors -> Wax Seal Melted)
	bridge.action_ignite_brazier(0)
	bridge.action_set_mirror_angle_step(0, "mirror_1", 7)
	bridge.action_set_mirror_angle_step(1, "mirror_2", 1)
	bridge.action_set_mirror_angle_step(1, "mirror_3", 3)

	# 5. Acoustic Bell Flagstones (G-33 Visual Glyph Melody -> 5/5 UNSEALED!)
	var frieze := bridge.action_inspect_acoustic_frieze(0)
	for st_id: String in (frieze.get("target_sequence", []) as Array):
		bridge.action_step_flagstone(0, st_id)

	# Suppress the floating bottom-center caption strip so it never collides with the altar or docked panel
	var cap0 := bridge.get_slot_caption_strip(0)
	if cap0 != null:
		cap0.set_suppressed(true)
		cap0.visible = false

	# Step altar animation so MatterSim steam wisps, golden beam & emerald-gold coffer beacon shine crisply
	bridge.step_visuals(0.45)

	# Frame the torchlit Sunken Vault main hall so the ENTIRE glowing 3D Sunken Reliquary Puzzle Altar
	# (from all 4 floor acoustic flagstones up to the rune dial finial & open emerald-gold coffer)
	# sits heroically in the left 43% of the 1920x1080 frame, framed by the dungeon pillars, torches & brazier!
	var altar_pos: Vector3 = dung.call(&"get_reliquary_altar_position") as Vector3
	var cam: Camera3D = dung.get("_cam") as Camera3D
	if cam != null:
		cam.fov = 54.0
		var cam_pos := altar_pos + Vector3(1.62, 2.08, 3.35)
		var to_altar := ((altar_pos + Vector3(0.0, 0.72, 0.0)) - cam_pos).normalized()
		var right_v := to_altar.cross(Vector3.UP).normalized()
		var look_target := altar_pos + Vector3(0.0, 0.76, 0.0) + right_v * 1.62
		cam.global_position = cam_pos
		cam.look_at(look_target, Vector3.UP)

	# Add a balanced top-left dark-stone title card matching the top-right DungeonLauncherHud
	var badge_layer := CanvasLayer.new()
	badge_layer.name = "Wave7ShowcaseBadge"
	badge_layer.layer = 25
	dung.add_child(badge_layer)
	_build_top_left_showcase_badge(badge_layer, bridge)

	# Settle Forward+ Vulkan lighting, shadows, volumetric fog & MSAA 4x cleanly
	for _f in 14:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame

	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGB8)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := img.save_png(out_abs) if img != null else ERR_CANT_CREATE
	print("CAPTURE_WAVE7_DUNGEON_SHOWCASE %s path=%s size=%dx%d digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
		bridge.state_digest().left(16),
	])

	# Clean teardown
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)


func _build_top_left_showcase_badge(layer: CanvasLayer, bridge: DungeonReliquaryBridge) -> void:
	var font_title := UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_lbl := UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 2)
	if font_title == null:
		font_title = ThemeDB.fallback_font
	if font_lbl == null:
		font_lbl = ThemeDB.fallback_font

	var pc := PanelContainer.new()
	pc.position = Vector2(20.0, 14.0)
	pc.rotation = 0.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.065, 0.105, 0.102, 0.93)
	sb.border_color = Color("#c89e48")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override(&"panel", sb)
	layer.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 3)
	vb.rotation = 0.0
	pc.add_child(vb)

	var t := Label.new()
	t.text = "REALM: LIVING WORLD  ·  SUNKEN VAULT LIVE RELIQUARY CHAMBER"
	t.rotation = 0.0
	t.add_theme_font_override(&"font", font_title)
	t.add_theme_font_size_override(&"font_size", 15)
	t.add_theme_color_override(&"font_color", Color("#f4e6c6"))
	vb.add_child(t)

	var prog := bridge.get_puzzle_progress()
	var au := bridge.get_audio_telemetry()
	var s := Label.new()
	s.text = "FORWARD+ VULKAN MSAA 4X (1920x1080)  ·  %d/%d UNSEALED  ·  %d PENCE  ·  %d/%d SFX VERIFIED" % [
		int(prog["locks_engaged"]),
		int(prog["locks_required"]),
		int(prog["total_treasure_pence"]),
		int(au["emitted_count"]),
		int(au["catalog_count"]),
	]
	s.rotation = 0.0
	s.add_theme_font_override(&"font", font_lbl)
	s.add_theme_font_size_override(&"font_size", 10)
	s.add_theme_color_override(&"font_color", Color("#9ef2c8"))
	vb.add_child(s)
