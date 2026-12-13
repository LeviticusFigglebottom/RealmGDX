extends SceneTree
## Wave 9B — Seamless Cross-Realm Fast-Travel Signposts & Journey Overlay 1920x1080 Showcase.
##
## Launches live `RealmLauncher` in Forward+ Vulkan MSAA 4x (1920x1080), executes a real
## 4-realm seamless journey loop (`valley -> hamlet -> inn -> dungeon -> valley`), opens the
## upright Hearthfolk UiSkin Cross-Realm Waypost & Carriage Route Overlay on the right ~36%,
## frames the sunlit Living Valley cobbled crossroads & grounded 4-arm timber-and-iron Waypost
## Signpost heroically on the left ~62%, and saves outside the repo:
##   C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave9b_cross_realm_travel_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game -s res://tests/wave9_realm_travel/capture_wave9_realm_travel_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_ABS := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave9b_cross_realm_travel_showcase.png"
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


func _physics_frames(n: int = 4) -> void:
	for _i in n:
		await physics_frame


func _make_temp_dir(tag: String) -> String:
	var p := OS.get_temp_dir().path_join("realm_cap_wave9b_%s_%d" % [tag, OS.get_process_id()])
	_rm_tree(p)
	DirAccess.make_dir_recursive_absolute(p)
	_temp_dirs.append(p)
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


func _cleanup_temps() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave9_realm_travel_showcase: failed to load launcher.tscn")
		_cleanup_temps()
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

	# 1. Boot Living Valley, then run a real 4-realm seamless journey loop so the Journey Log is 100% live!
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_VALLEY,
		"theme_id": "fantasy",
		"seed": 4242,
		"jump_in_year": 50,
		"slot": 0,
		"enable_autosave": false,
	})
	await _physics_frames(5)
	await _render_frames(4)

	launcher.travel_to_realm("hamlet", {"slot": 0, "build_visual_meshes": false})
	await _physics_frames(4)
	await _render_frames(4)

	launcher.travel_to_realm("inn", {"slot": 0})
	await _physics_frames(5)
	await _render_frames(4)

	launcher.travel_to_realm("dungeon", {"slot": 0})
	await _physics_frames(4)
	await _render_frames(4)

	launcher.travel_to_realm("valley", {
		"slot": 0,
		"seed": 4242,
		"jump_in_year": 50,
		"enable_autosave": false,
	})
	await _physics_frames(8)
	await _render_frames(6)

	var valley: LivingValley = launcher.active_world as LivingValley
	var sp: RealmTravelSignpost = launcher.get_realm_travel_signpost()
	var wp: RealmTravelWaypost3D = launcher.get_realm_travel_waypost()
	if valley == null or sp == null or wp == null:
		printerr("capture_wave9_realm_travel_showcase: missing valley, signpost, or 3D waypost")
		launcher.queue_free()
		_cleanup_temps()
		quit(1)
		return

	# 2. Stream crisp sunlit Living Valley terrain & clear sky
	if valley.world != null:
		for _p in 14:
			valley.world.pump_streamer(4, 2000)
			await _render_frames(1)
	if valley.has_method(&"set_live_weather"):
		valley.call(&"set_live_weather", "clear")

	# 3. Suppress background ambient HUD elements so the 3D Waypost & Waypost Overlay shine cleanly
	var orch: WorldHudOrchestrator = valley.hud_orchestrator
	if orch != null:
		orch.hide_calendar_in_modals = true
		if orch.onboarding_overlay != null:
			orch.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
		if orch.notice_toast_bar != null:
			orch.notice_toast_bar.set_suppressed(true)
		if orch.calendar_hud != null:
			orch.calendar_hud.visible = false
		if orch.atlas_status_pill != null:
			orch.atlas_status_pill.visible = false
		if orch.calendar_season_hud != null:
			orch.calendar_season_hud.visible = false
	if valley.caption_strip != null:
		valley.caption_strip.clear_captions()
		valley.caption_strip.set_suppressed(true)
		valley.caption_strip.visible = false
	if valley.hud != null:
		valley.hud.show_hints = false
		valley.hud.set_suppressed(true)
	if valley.player_actor != null and is_instance_valid(valley.player_actor):
		valley.player_actor.visible = false
	# Hide background floating 3D station/waystone labels so the carved 4-arm Waypost reads cleanly!
	_hide_background_labels(valley.pillar_hub)
	_hide_background_labels(valley.activity_stations)

	# 4. Open upright Hearthfolk Cross-Realm Waypost Overlay (docked right)
	sp.dock_right = true
	launcher.open_realm_travel(0)
	await _render_frames(4)

	# 5. Frame heroic 3/4 view of the grounded 4-arm Waypost Signpost on the cobbled Valley crossroads!
	# Rotate the Waypost cleanly toward camera so all 4 carved directional arms & hanging lantern read boldly.
	var wp_pos: Vector3 = wp.get_world_position()
	wp.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	wp.set_world_labels_visible(true)

	var cam := Camera3D.new()
	cam.name = "Wave9bShowcaseCam"
	cam.fov = 52.0
	cam.near = 0.05
	cam.far = 280.0
	valley.add_child(cam)

	# Camera placed cleanly inside the open cobbled crossroads (fully clear of Smithy eaves on the right!),
	# framing the ENTIRE grounded 4-arm Waypost (mossy stone plinth to brass compass finial + amber lantern)
	# heroically in the left-center with caravan wagon, Market Cross, and village green behind!
	var cam_pos := wp_pos + Vector3(0.15, 1.85, 4.15)
	var look_target := wp_pos + Vector3(1.05, 1.58, -0.35)
	cam.global_position = cam_pos
	cam.look_at(look_target, Vector3.UP)
	cam.make_current()

	# Warm golden key fill near the carved oak arms & stone plinth so grain & lettering gleam crisply
	var key_light := OmniLight3D.new()
	key_light.name = "ShowcaseWaypostKeyLight"
	key_light.light_color = Color("#ffdfa8")
	key_light.light_energy = 1.85
	key_light.omni_range = 8.5
	key_light.shadow_enabled = false
	key_light.position = wp_pos + Vector3(0.85, 2.45, 2.10)
	valley.add_child(key_light)

	# Balanced top-left Hearthfolk showcase banner badge
	var badge_layer := CanvasLayer.new()
	badge_layer.name = "Wave9bShowcaseBadge"
	badge_layer.layer = 28
	valley.add_child(badge_layer)
	_build_top_left_badge(badge_layer, sp)

	# Settle Forward+ Vulkan lighting, shadows & MSAA 4x
	for _f in 14:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame

	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(OUT_PNG_ABS.get_base_dir())
	var save_err := img.save_png(OUT_PNG_ABS) if img != null else ERR_CANT_CREATE
	print("CAPTURE_WAVE9B_SHOWCASE %s path=%s size=%dx%d leagues=%d visited=%d/4 digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		OUT_PNG_ABS,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
		sp.get_total_leagues(0),
		sp.get_visited_realms(0).size(),
		sp.state_digest().left(16),
	])

	# Clean 0-orphan teardown
	if is_instance_valid(badge_layer):
		badge_layer.queue_free()
	if is_instance_valid(cam):
		cam.queue_free()
	if is_instance_valid(key_light):
		key_light.queue_free()
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(4)
	_cleanup_temps()
	quit(0 if save_err == OK else 1)


func _hide_background_labels(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is Label3D:
		(node as Label3D).visible = false
	for ch: Node in node.get_children():
		_hide_background_labels(ch)


func _build_top_left_badge(layer: CanvasLayer, sp: RealmTravelSignpost) -> void:
	var font_title := UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_lbl := UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 2)
	if font_title == null:
		font_title = ThemeDB.fallback_font
	if font_lbl == null:
		font_lbl = ThemeDB.fallback_font

	var pc := PanelContainer.new()
	pc.position = Vector2(24.0, 20.0)
	pc.rotation = 0.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.105, 0.075, 0.92)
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
	t.text = "REALMGDX  ·  WAVE 9B CROSS-REALM FAST-TRAVEL WAYPOST"
	t.rotation = 0.0
	t.add_theme_font_override(&"font", font_title)
	t.add_theme_font_size_override(&"font_size", 15)
	t.add_theme_color_override(&"font_color", Color("#f5ebd2"))
	vb.add_child(t)

	var s := Label.new()
	s.text = "FORWARD+ VULKAN 1920x1080 MSAA 4X  ·  4 PLAYABLE REALMS LINKED  ·  %d JOURNEYS  ·  %d LEAGUES LOGGED" % [
		sp.get_journeys_completed(0),
		sp.get_total_leagues(0),
	]
	s.rotation = 0.0
	s.add_theme_font_override(&"font", font_lbl)
	s.add_theme_font_size_override(&"font_size", 10)
	s.add_theme_color_override(&"font_color", Color("#f2cf74"))
	vb.add_child(s)
