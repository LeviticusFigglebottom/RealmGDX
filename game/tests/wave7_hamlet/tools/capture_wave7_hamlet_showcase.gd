extends SceneTree
## Wave 7 Belorgard Hamlet Live Interactive Stations — Forward+ Vulkan MSAA 4x 1920x1080 Showcase.
##
## Renders a warm sunlit 1920x1080 Forward+ Vulkan MSAA 4x PNG at:
##   game/tests/wave7_hamlet/results/wave7_hamlet_stations_showcase.png
##
## Framing:
##   - Left / Center 3D Viewport: Sunlit Belorgard Hamlet voxel village square with ALL FOUR
##     grounded physical 3D voxel stations clearly visible (Smithy Anvil & Whetstone Bench,
##     Canopied Market Stall & Grain Slate, Village Notice Board & Rumour Contracts, and
##     Courtyard Brazier Hearth & Hitching Post), surrounded by Belorgard's timber cottages,
##     central well, upland pines, and strolling Chronicle villagers.
##   - Right Docked Modal: Upright Hearthfolk Parchment `UiSkin` Interactive Station Modal
##     open on the Smithy Anvil & Whetstone Bench with live mutated CampcraftHearthSim telemetry,
##     verified `clang_metal` SFX receipt, 4-station bar, and 3 real interactive action buttons.
##
## Run windowed (Forward+ Vulkan GPU, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave7_hamlet/tools/capture_wave7_hamlet_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/wave7_hamlet/results/wave7_hamlet_stations_showcase.png"
const CAP_W := 1920
const CAP_H := 1080

var _temp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
		root.msaa_2d = Viewport.MSAA_4X
	call_deferred(&"_run")


func _frames(n: int = 4) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_cap_wave7_hamlet_%s_%d" % [tag, OS.get_process_id()])
	if DirAccess.dir_exists_absolute(path):
		_rm_tree(path)
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


static func _rm_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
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
		printerr("capture_wave7_hamlet_showcase: failed to load launcher.tscn")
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

	var res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_HAMLET,
		"seed": 1,
		"preset": "old_empire",
		"slot": 0,
		"build_visual_meshes": true,
	})
	if not bool(res.get("ok", false)):
		printerr("capture_wave7_hamlet_showcase: failed to launch Belorgard Hamlet: %s" % str(res))
		quit(1)
		return

	await _frames(10)
	await _render_frames(10)

	var hamlet: HamletDemo = launcher.active_world as HamletDemo
	if hamlet == null or hamlet.hamlet_stations == null:
		printerr("capture_wave7_hamlet_showcase: HamletDemo or hamlet_stations missing")
		quit(1)
		return

	# Set warm sunlit daytime for crisp architectural shadows & lively villagers on the square
	hamlet.live_clock = false
	hamlet.set_day_time(0.36)
	if hamlet.player_ctrl != null:
		hamlet.player_ctrl.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Suppress onboarding/toast clutter for clean museum-grade showcase
	if hamlet.world_hud != null:
		if hamlet.world_hud.onboarding_overlay != null:
			hamlet.world_hud.onboarding_overlay.set_suppressed_reason(&"showcase_capture", true)
		if hamlet.world_hud.notice_toast_bar != null:
			hamlet.world_hud.notice_toast_bar.set_suppressed(true)
	if hamlet.caption_strip != null:
		hamlet.caption_strip.clear_captions()
		hamlet.caption_strip.set_suppressed(true)
		hamlet.caption_strip.visible = false

	var stations := hamlet.hamlet_stations

	# Perform live mutations across all 4 stations so HUD & modal reflect authentic live state
	stations.perform_station_action(0, "hamlet_notice_board", "accept_contract")
	stations.perform_station_action(0, "hamlet_market_stall", "buy_staple", {"staple": "grain"})
	stations.perform_station_action(0, "hamlet_wayfarer_hearth", "brew_stew")
	stations.perform_station_action(0, "hamlet_wayfarer_hearth", "groom_steed")
	stations.perform_station_action(0, "hamlet_wayfarer_hearth", "water_steed")

	# Open Smithy Anvil & Whetstone Bench modal and perform live CampcraftHearthSim honing & patching!
	stations.open_station("hamlet_blacksmith_anvil", 0)
	stations.perform_station_action(0, "hamlet_blacksmith_anvil", "hone_sword")
	stations.perform_station_action(0, "hamlet_blacksmith_anvil", "patch_armour")

	# Position player cleanly near the Smithy Anvil in the square (so player isn't blocking the camera!)
	var p_anvil: Vector3 = stations.get_station("hamlet_blacksmith_anvil")["world_pos"] as Vector3
	var p_stall: Vector3 = stations.get_station("hamlet_market_stall")["world_pos"] as Vector3
	var p_board: Vector3 = stations.get_station("hamlet_notice_board")["world_pos"] as Vector3
	var p_hearth: Vector3 = stations.get_station("hamlet_wayfarer_hearth")["world_pos"] as Vector3

	# Position player cleanly beside the Smithy Anvil facing the anvil & whetstone!
	if hamlet.player_actor != null:
		hamlet.player_actor.global_position = p_anvil + Vector3(1.15, 0.02, -0.95)
		hamlet.player_actor.rotation.y = atan2(p_anvil.x - hamlet.player_actor.global_position.x, p_anvil.z - hamlet.player_actor.global_position.z)

	# Elevated WSW->ENE village-square diorama angle: puts the Smithy Anvil 100% unobstructed in
	# foreground-left, Canopied Market Stall in foreground-center, Wayfarer Hearth & Trough in
	# center-upper midground, and Notice Board in upper-right midground — ALL strictly left of the
	# right-docked Hearthfolk Parchment Modal with ZERO station-on-station occlusion!
	var center := (p_anvil + p_stall + p_board + p_hearth) * 0.25
	var cam_pos := center + Vector3(-9.4, 5.25, 4.9)
	var look_target := center + Vector3(2.9, 0.72, -0.45)

	var showcase_cam := Camera3D.new()
	showcase_cam.name = "Wave7ShowcaseCamera"
	showcase_cam.fov = 54.0
	showcase_cam.near = 0.1
	showcase_cam.far = 300.0
	hamlet.world.add_child(showcase_cam)
	showcase_cam.global_position = cam_pos
	showcase_cam.look_at(look_target, Vector3.UP)
	showcase_cam.current = true

	# Warm golden-hour directional sunlight boost for rich shadows & vibrant parchment/voxel readability
	for ch in hamlet.world.get_children():
		if ch.name == "Atmosphere":
			for sub in ch.get_children():
				if sub is DirectionalLight3D:
					var sun := sub as DirectionalLight3D
					sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
					sun.light_color = Color(1.0, 0.93, 0.80)
					sun.light_energy = 1.48

	await _render_frames(12)
	RenderingServer.force_draw(false)
	await _render_frames(4)

	# Print projected screen coordinates of all 4 stations & modal bounds for framing verification!
	var modal_rect := stations.get_modal_panel().get_global_rect() if stations.get_modal_panel() != null else Rect2()
	print("MODAL_RECT=%s" % str(modal_rect))
	for s: Dictionary in stations.list_stations():
		var wp: Vector3 = (s["world_pos"] as Vector3) + Vector3(0.0, 1.1, 0.0)
		var behind := showcase_cam.is_position_behind(wp)
		var proj := showcase_cam.unproject_position(wp)
		print("STATION_SCREEN %s pos=%s proj=(%.1f, %.1f) behind=%s left_of_modal=%s" % [
			String(s["id"]),
			str(s["world_pos"]),
			proj.x,
			proj.y,
			str(behind),
			str((not behind) and proj.x >= 40.0 and proj.x <= modal_rect.position.x - 20.0 and proj.y >= 40.0 and proj.y <= CAP_H - 40.0),
		])

	var img: Image = root.get_texture().get_image()
	var abs_out := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var err := img.save_png(abs_out) if img != null else ERR_CANT_CREATE
	print("WAVE7_HAMLET_SHOWCASE %s path=%s size=%dx%d" % [
		"OK" if err == OK else "FAIL",
		abs_out,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
	])

	# Clean zero-orphan teardown
	showcase_cam.queue_free()
	launcher.return_to_menu()
	await _render_frames(6)
	launcher.queue_free()
	await _render_frames(6)
	_cleanup_temp_dirs()
	quit(0 if err == OK else 1)
