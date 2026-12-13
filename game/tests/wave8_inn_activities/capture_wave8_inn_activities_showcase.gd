extends SceneTree
## Wave 8C — Sunken Flagon Inn Hearthside Tavern Activities 1920x1080 Forward+ Vulkan Showcase.
##
## Launches live `inn_evening.tscn` in Forward+ Vulkan MSAA 4x (1920x1080), executes real
## hearthside gameplay across all 3 stations (Taproom Kettle ale/stew/round, Bounty Post
## Road-Salt Escort contract & pinned rumour, Knucklebones 2d6 Hazard hand), opens the
## upright Hearthfolk UiSkin overlay, frames the warm taproom with grounded stations on
## the left 60% and the Hearthfolk panel on the right 36%, and saves:
##   C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_post2\renders\wave8_inn_activities_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game -s res://tests/wave8_inn_activities/capture_wave8_inn_activities_showcase.gd

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"
const OUT_PNG_ABS := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave8_inn_activities_showcase.png"
const CAP_W := 1920
const CAP_H := 1080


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


func _run() -> void:
	var packed: PackedScene = ResourceLoader.load(SCENE_PATH) as PackedScene
	if packed == null:
		printerr("capture_wave8_inn_activities_showcase: failed to load inn_evening.tscn")
		quit(1)
		return

	var sc: Node = packed.instantiate()
	sc.local_preset = "sellsword"
	sc.auto_save_timer_enabled = false
	root.add_child(sc)
	await _physics_frames(18)
	while not sc.mview.stream.complete():
		await _physics_frames(4)
	await _render_frames(10)

	var act: InnHearthActivities = sc.hearth_activities as InnHearthActivities
	if act == null:
		printerr("capture_wave8_inn_activities_showcase: hearth_activities missing")
		quit(1)
		return

	# Execute live hearthside actions across all 3 stations so telemetry & ledger shine with live data!
	act.perform_action("taproom_hearth", "order_spiced_ale", 0)
	act.perform_action("taproom_hearth", "eat_mutton_stew", 0)
	act.perform_action("taproom_hearth", "buy_round_regulars", 0)
	act.perform_action("inn_bounty_post", "inspect_valley_contracts", 0)
	act.perform_action("inn_bounty_post", "accept_road_salt_contract", 0)
	act.perform_action("inn_bounty_post", "pin_local_rumour", 0)
	act.perform_action("inn_bounty_post", "collect_warmth_provision", 0)
	# Play a winning doubled Knucklebones hand (roll + press + stand -> VICTORY! +10 silver, Streak 1!)
	act.set_knucklebones_stake(0, 5)
	act.perform_action("knucklebones_table", "roll_bones", 0)
	act.perform_action("knucklebones_table", "press_double", 0)
	act.perform_action("knucklebones_table", "stand_settle", 0)

	# Open Knucklebones Table in upright Hearthfolk UiSkin overlay (docked right)
	sc.action_open_inn_activity("knucklebones_table", 0)
	await _render_frames(4)

	# Clean HUD framing for crisp 1920x1080 showcase photography (no overlapping help box or opening pin)
	if sc.hud != null:
		for k: String in ["_help", "_pin", "_log", "_horizon_panel", "_vitals_panel", "_spell_panel", "_clock_panel"]:
			var c: Variant = sc.hud.get(k)
			if c is Control:
				(c as Control).visible = false
		if sc.hud.notice_bar != null:
			sc.hud.notice_bar.set_suppressed(true)
			sc.hud.notice_bar.visible = false
	if sc.world_hud != null and sc.world_hud.calendar_hud != null:
		sc.world_hud.calendar_hud.visible = false
	if sc.caption_strip != null:
		sc.caption_strip.set_suppressed(true)
		sc.caption_strip.visible = false

	# Keep world 3D station labels crisp & readable on background stations; hide foreground
	# Knucklebones floating 3D label while its Hearthfolk modal is open so nothing collides!
	act.set_world_labels_visible(true)
	for st_n: Node3D in act._visual_nodes:
		if is_instance_valid(st_n) and st_n.name == "InnActivity_knucklebones_table":
			var sl := st_n.get_node_or_null("StationLabel")
			if sl is Label3D:
				(sl as Label3D).visible = false

	# Frame the warm Sunken Flagon taproom heroically from the open SE lounge (completely clear of stair!):
	# - Foreground left-center: full grounded Knucklebones & Hazard Dice Table (brass cup, ivory bone dice, silver pot, tallow candle & stools)
	# - Midground center-left: warm taproom tables, patrons, Marta's bar & chandelier
	# - Background north wall: Taproom Kettle & Mead Cask + Flagon Bounty & Rumour Post
	# - Right 36%: snug upright Hearthfolk UiSkin Activity Overlay
	var pos_map: Dictionary = sc.get_inn_activity_positions()
	var kb_pos: Vector3 = pos_map["knucklebones_table"] as Vector3
	var hearth_pos: Vector3 = pos_map["taproom_hearth"] as Vector3
	var bounty_pos: Vector3 = pos_map["inn_bounty_post"] as Vector3

	var showcase_cam := Camera3D.new()
	showcase_cam.name = "Wave8InnShowcaseCam"
	showcase_cam.fov = 56.0
	showcase_cam.near = 0.05
	showcase_cam.far = 120.0
	sc.add_child(showcase_cam)

	var cam_pos := kb_pos + Vector3(0.85, 1.85, 1.95)
	var look_target := kb_pos.lerp((hearth_pos + bounty_pos) * 0.5, 0.28) + Vector3(0.85, 0.72, -0.35)
	showcase_cam.global_position = cam_pos
	showcase_cam.look_at(look_target, Vector3.UP)
	showcase_cam.make_current()

	# Add warm key fill light near the foreground dice table so carved bone dice, brass cup & baize gleam cleanly
	var fill_light := OmniLight3D.new()
	fill_light.name = "ShowcaseWarmFill"
	fill_light.light_color = Color("#ffd496")
	fill_light.light_energy = 1.65
	fill_light.omni_range = 7.0
	fill_light.shadow_enabled = false
	fill_light.position = kb_pos + Vector3(0.45, 1.75, 0.85)
	sc.add_child(fill_light)

	# Balanced top-left Hearthfolk showcase header card
	var badge_layer := CanvasLayer.new()
	badge_layer.name = "Wave8InnShowcaseBadge"
	badge_layer.layer = 28
	sc.add_child(badge_layer)
	_build_top_left_badge(badge_layer, act)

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
	print("CAPTURE_WAVE8_INN_SHOWCASE %s path=%s size=%dx%d digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		OUT_PNG_ABS,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
		act.state_digest().left(16),
	])

	# Clean 0-orphan teardown
	if is_instance_valid(badge_layer):
		badge_layer.queue_free()
	if is_instance_valid(showcase_cam):
		showcase_cam.queue_free()
	if is_instance_valid(fill_light):
		fill_light.queue_free()
	sc.prepare_for_teardown()
	sc.queue_free()
	await _render_frames(4)
	quit(0 if save_err == OK else 1)


func _build_top_left_badge(layer: CanvasLayer, act: InnHearthActivities) -> void:
	var font_title := UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_lbl := UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 2)
	if font_title == null:
		font_title = ThemeDB.fallback_font
	if font_lbl == null:
		font_lbl = ThemeDB.fallback_font

	var pc := PanelContainer.new()
	pc.position = Vector2(22.0, 18.0)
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
	t.text = "THE SUNKEN FLAGON INN  ·  WAVE 8C HEARTHSIDE ACTIVITIES"
	t.rotation = 0.0
	t.add_theme_font_override(&"font", font_title)
	t.add_theme_font_size_override(&"font_size", 15)
	t.add_theme_color_override(&"font_color", Color("#f5ebd2"))
	vb.add_child(t)

	var st0 := act.get_slot_state(0)
	var s := Label.new()
	s.text = "FORWARD+ VULKAN 1920x1080 MSAA 4X  ·  3 GROUNDED STATIONS  ·  GOODWILL +%d  ·  PURSE %d SILVER" % [
		int(st0.get("regulars_goodwill", 0)),
		int(st0.get("silver", 0)),
	]
	s.rotation = 0.0
	s.add_theme_font_override(&"font", font_lbl)
	s.add_theme_font_size_override(&"font_size", 10)
	s.add_theme_color_override(&"font_color", Color("#f2cf74"))
	vb.add_child(s)
