extends SceneTree
## Wave 8B Sunken Vault Dungeon Hazards, Braziers & Crypt Warden — 1920x1080 Forward+ Vulkan Showcase.
##
## Launches the live Sunken Vault Dungeon (`dungeon.tscn`) via `RealmLauncher`, ignites all 4
## sunken braziers (warm orange OmniLight3D flicker + rising embers), showcases the brass-trimmed
## pressure-plate trap in foreground alongside the towering armoured Vault Warden Crypt Sentinel,
## and opens the upright Dark-Stone Vault Warden Duel Overlay (with live CombatFeelDirector
## Unblockable Heavy telegraph, hit-stop receipt, and brazier sightline telemetry).
##
## Output PNG (outside git repo):
##   C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_post2\renders\wave8_dungeon_hazards_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave8_dungeon_hazards/capture_wave8_dungeon_hazards_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const DEFAULT_OUT_PNG := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave8_dungeon_hazards_showcase.png"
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
	var path := OS.get_temp_dir().path_join("realm_cap_w8_hazards_%s_%d" % [tag, OS.get_process_id()])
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


func _resolve_out_path() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			return a.substr(6)
	return DEFAULT_OUT_PNG


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave8_dungeon_hazards_showcase: failed to load launcher.tscn")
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
	var hw: DungeonHazardsWarden = dung.get("hazards_warden") as DungeonHazardsWarden if dung != null else null
	if dung == null or hw == null:
		printerr("capture_wave8_dungeon_hazards_showcase: Sunken Vault or DungeonHazardsWarden missing")
		quit(1)
		return

	# Register hero delver, ignite all 4 sunken braziers, disarm & salvage trap_1 (keep trap_0 armed & visible!)
	hw.register_slot(0, {"actor_name": "Sir Aldric"})
	for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
		dung.call(&"action_ignite_brazier", bid, 0)
	hw.action_trap_inspect("trap_1", 0)
	var t1_steps := int(hw.get_trap_state("trap_1").get("steps_required", 3))
	for _s in t1_steps:
		hw.action_trap_disarm_step("trap_1", 0)
	hw.action_trap_salvage("trap_1", 0)

	# Open Dark-Stone Vault Warden Duel Overlay & play 2 crisp CombatFeel exchanges (Parry -> Heavy Riposte)
	# so the UI shows live battle vitals, Riposte receipt & imminent UNBLOCKABLE HEAVY [OCTAGON!] telegraph!
	dung.call(&"action_open_warden_duel", 0)
	hw.action_warden_duel_move("timed_parry", 0)
	hw.action_warden_duel_move("heavy_overhead", 0)

	# Suppress floating bottom-center caption strip so foreground trap & panel stay pristine
	var cap0 := hw.get_slot_caption_strip(0)
	if cap0 != null:
		cap0.set_suppressed(true)
		cap0.visible = false

	# Step brazier flames, ember motes & Warden breathing pose
	hw.step_visuals(0.42)

	# Heroic camera framing: place Brazier 1 (foreground-left), Armoured Vault Warden (center-left),
	# glowing Brass Pressure-Plate Trap 0 (complete foreground floor plate with margin), and background
	# Brazier 0 + Nave Pillar cleanly inside the left 47% beside the docked Dark-Stone Duel Panel!
	var warden_pos := hw.get_warden_position()
	var cam: Camera3D = dung.get("_cam") as Camera3D
	if cam != null:
		cam.fov = 60.0
		# Strictly inside HALL (voxel ~(238, 280), 20 vox clear of south wall) so ZERO foreground lintel occlusion!
		var cam_pos := warden_pos + Vector3(1.65, 2.28, 3.65)
		var to_warden := ((warden_pos + Vector3(-0.35, 0.92, 0.35)) - cam_pos).normalized()
		var right_v := to_warden.cross(Vector3.UP).normalized()
		var look_target := warden_pos + Vector3(-0.35, 0.78, 0.35) + right_v * 2.15
		cam.global_position = cam_pos
		cam.look_at(look_target, Vector3.UP)

	# Balanced top-left dark-stone showcase title badge
	var badge_layer := CanvasLayer.new()
	badge_layer.name = "Wave8HazardsShowcaseBadge"
	badge_layer.layer = 25
	dung.add_child(badge_layer)
	_build_top_left_showcase_badge(badge_layer, hw)

	for _f in 14:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame

	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGB8)
	var out_abs := _resolve_out_path()
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := img.save_png(out_abs) if img != null else ERR_CANT_CREATE
	print("CAPTURE_WAVE8_DUNGEON_HAZARDS_SHOWCASE %s path=%s size=%dx%d digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
		hw.state_digest().left(16),
	])

	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)


func _build_top_left_showcase_badge(layer: CanvasLayer, hw: DungeonHazardsWarden) -> void:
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
	sb.bg_color = Color(0.065, 0.105, 0.102, 0.94)
	sb.border_color = Color("#c89e48")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	pc.add_theme_stylebox_override(&"panel", sb)
	layer.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 3)
	vb.rotation = 0.0
	pc.add_child(vb)

	var t := Label.new()
	t.text = "REALM: LIVING WORLD  ·  SUNKEN VAULT HAZARDS, BRAZIERS & CRYPT WARDEN"
	t.rotation = 0.0
	t.add_theme_font_override(&"font", font_title)
	t.add_theme_font_size_override(&"font_size", 14)
	t.add_theme_color_override(&"font_color", Color("#f4e6c6"))
	vb.add_child(t)

	var sum := hw.get_summary()
	var s := Label.new()
	s.text = "FORWARD+ VULKAN MSAA 4X (1920x1080)  ·  %d/%d BRAZIERS LIT (+%d%%)  ·  %d/%d TRAPS DISARMED  ·  LIVE COMBATFEEL" % [
		int(sum.get("lit_braziers", 0)),
		int(sum.get("total_braziers", 4)),
		int(sum.get("sightline_bonus_milli", 0)) / 10,
		int(sum.get("traps_disarmed", 0)),
		int(sum.get("total_traps", 3)),
	]
	s.rotation = 0.0
	s.add_theme_font_override(&"font", font_lbl)
	s.add_theme_font_size_override(&"font_size", 10)
	s.add_theme_color_override(&"font_color", Color("#9ef2c8"))
	vb.add_child(s)
