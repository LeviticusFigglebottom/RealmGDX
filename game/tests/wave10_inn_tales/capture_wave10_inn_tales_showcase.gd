extends SceneTree
## Wave 10B — Sunken Flagon Inn Travelling Peddler, Hearth Skald & Guest-Book Chest
## 1920x1080 Forward+ Vulkan MSAA 4x Showcase Capture.
##
## Launches live `inn_evening.tscn` in Forward+ Vulkan MSAA 4x (1920x1080), executes live
## gameplay across all 3 Wave 10B landmarks (Peddler road kit trades + road curio sale,
## Hearth Skald ballads + Dusk Drinking Chorus victory_flourish, Guest-Book >2^53 $i64
## signing + First-Light Hearth Rest), opens the upright Hearthfolk UiSkin overlay,
## frames the warm candlelit Sunken Flagon taproom showing all 3 landmarks cleanly on the
## left 60% with the Hearthfolk panel docked right, and saves:
##   C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_post2\renders\wave10b_inn_tales_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game -s res://tests/wave10_inn_tales/capture_wave10_inn_tales_showcase.gd

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"
const OUT_PNG_ABS := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave10b_inn_tales_showcase.png"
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
		printerr("capture_wave10_inn_tales_showcase: failed to load inn_evening.tscn")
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

	var tg: InnPatronTalesAndGear = sc.patron_tales_gear as InnPatronTalesAndGear
	if tg == null:
		printerr("capture_wave10_inn_tales_showcase: patron_tales_gear missing")
		quit(1)
		return

	# Execute live gameplay across all 3 landmarks so telemetry tiles & outcome ledger shine!
	tg.perform_action("inn_peddler_pack", "buy_flint_tinder", 0)
	tg.perform_action("inn_peddler_pack", "buy_cloak_patch", 0)
	tg.perform_action("inn_peddler_pack", "buy_torch_oil", 0)
	tg.perform_action("inn_peddler_pack", "sell_road_curio", 0)
	tg.perform_action("inn_hearth_skald", "request_sunken_vault_ballad", 0)
	tg.perform_action("inn_hearth_skald", "request_belorgard_harvest_air", 0)
	tg.perform_action("inn_hearth_skald", "lead_dusk_drinking_chorus", 0)
	tg.perform_action("inn_guestbook_chest", "sign_guestbook", 0)
	tg.perform_action("inn_guestbook_chest", "inspect_wayfarer_stash", 0)
	tg.perform_action("inn_guestbook_chest", "rest_until_first_light", 0)

	# Open Peddler's Pack in upright Hearthfolk UiSkin overlay (docked right)
	sc.action_open_inn_tales_gear("inn_peddler_pack", 0)
	await _render_frames(4)

	# Switch PlayerController out of 1st-person view so the 1st-person ViewModel sword never peeks into showcase photography
	if sc.pc != null:
		sc.pc.set_view(&"tp")

	# Clean HUD framing for crisp 1920x1080 showcase photography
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

	# Keep crisp 3D labels legible on midground/background landmarks; hide foreground Skald label so it never overlaps Peddler's Pack
	if sc.hearth_activities != null:
		sc.hearth_activities.set_world_labels_visible(false)
	tg.set_world_labels_visible(true)
	for st_n: Node3D in tg._visual_nodes:
		if is_instance_valid(st_n) and st_n.name == "InnTalesGear_inn_hearth_skald":
			var sl := st_n.get_node_or_null("StationLabel")
			if sl is Label3D:
				(sl as Label3D).visible = false

	# Frame the warm candlelit Sunken Flagon south gallery cleanly from the open SW stage edge:
	# - Foreground lower-left: Hearthside Skald's Stool, Celtic Harp (6 strings), Lute, Candle Stand & Lyric Lectern
	# - Midground center: Flagon Guest-Book & Wayfarer Chest by the inn stairs (open ledger, inkwell, goose-quill)
	# - Midground upper-left: Travelling Peddler's Pack & Curio Trunk (bedroll, lantern & hanging road-wares rack)
	# - Right 37%: snug upright Hearthfolk UiSkin Landmark Overlay
	var pos_map: Dictionary = sc.get_inn_tales_gear_positions()
	var ped_pos: Vector3 = pos_map["inn_peddler_pack"] as Vector3
	var skald_pos: Vector3 = pos_map["inn_hearth_skald"] as Vector3
	var gb_pos: Vector3 = pos_map["inn_guestbook_chest"] as Vector3

	var showcase_cam := Camera3D.new()
	showcase_cam.name = "Wave10InnTalesShowcaseCam"
	showcase_cam.fov = 58.0
	showcase_cam.near = 0.05
	showcase_cam.far = 120.0
	sc.add_child(showcase_cam)

	var cam_pos: Vector3 = sc.vpos(Vector3(172.0, 48.0 + 26.0, 557.0))
	var look_target: Vector3 = sc.vpos(Vector3(276.0, 48.0 + 11.0, 561.0))
	showcase_cam.global_position = cam_pos
	showcase_cam.look_at(look_target, Vector3.UP)
	showcase_cam.make_current()

	# Warm candlelit fill lights accentuating harp strings, open Guest Ledger, goose-quill & Peddler's trunk/wares
	var fill_lights: Array[OmniLight3D] = []
	for lspec: Array in [
		[skald_pos + Vector3(-0.75, 1.45, 0.35), Color("#ffd598"), 1.95, 6.0],
		[gb_pos + Vector3(-0.65, 1.35, -0.45), Color("#ffd088"), 1.85, 6.0],
		[ped_pos + Vector3(-0.95, 1.65, 0.35), Color("#ffcb7e"), 2.15, 7.0],
	]:
		var fl := OmniLight3D.new()
		fl.light_color = lspec[1] as Color
		fl.light_energy = float(lspec[2])
		fl.omni_range = float(lspec[3])
		fl.shadow_enabled = false
		fl.position = lspec[0] as Vector3
		sc.add_child(fl)
		fill_lights.append(fl)

	var badge_layer := CanvasLayer.new()
	badge_layer.name = "Wave10InnTalesShowcaseBadge"
	badge_layer.layer = 28
	sc.add_child(badge_layer)
	_build_top_left_badge(badge_layer, tg)

	for _f in 14:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame

	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(OUT_PNG_ABS.get_base_dir())
	var save_err := img.save_png(OUT_PNG_ABS) if img != null else ERR_CANT_CREATE
	print("CAPTURE_WAVE10_INN_TALES_SHOWCASE %s path=%s size=%dx%d digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		OUT_PNG_ABS,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
		tg.state_digest().left(16),
	])

	# Clean 0-orphan teardown
	if is_instance_valid(badge_layer):
		badge_layer.queue_free()
	if is_instance_valid(showcase_cam):
		showcase_cam.queue_free()
	for fl: OmniLight3D in fill_lights:
		if is_instance_valid(fl):
			fl.queue_free()
	sc.prepare_for_teardown()
	sc.queue_free()
	await _render_frames(4)
	quit(0 if save_err == OK else 1)


func _build_top_left_badge(layer: CanvasLayer, tg: InnPatronTalesAndGear) -> void:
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
	t.text = "THE SUNKEN FLAGON INN  ·  WAVE 10B PEDDLER, SKALD & GUEST-BOOK"
	t.rotation = 0.0
	t.add_theme_font_override(&"font", font_title)
	t.add_theme_font_size_override(&"font_size", 15)
	t.add_theme_color_override(&"font_color", Color("#f5ebd2"))
	vb.add_child(t)

	var st0 := tg.get_slot_state(0)
	var sk0: Dictionary = st0.get("skald", {}) as Dictionary
	var gb0: Dictionary = st0.get("guestbook", {}) as Dictionary
	var s := Label.new()
	s.text = "FORWARD+ VULKAN 1920x1080 MSAA 4X  ·  PURSE %dS  ·  MORALE +%d  ·  GUEST-BOOK SEALS: %d" % [
		int(st0.get("silver", 0)),
		int(sk0.get("morale_bonus", 0)),
		(gb0.get("entries", []) as Array).size(),
	]
	s.rotation = 0.0
	s.add_theme_font_override(&"font", font_lbl)
	s.add_theme_font_size_override(&"font_size", 10)
	s.add_theme_color_override(&"font_color", Color("#f2cf74"))
	vb.add_child(s)
