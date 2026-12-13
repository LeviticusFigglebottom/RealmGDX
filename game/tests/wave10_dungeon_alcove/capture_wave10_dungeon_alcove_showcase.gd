extends SceneTree
## Wave 10A Sunken Vault Alchemist's Alcove, Sanctified Font & Crypt Lore Lectern
## — 1920x1080 Forward+ Vulkan MSAA 4x Showcase.
##
## Launches the live Sunken Vault Dungeon (`dungeon.tscn`) via `RealmLauncher`,
## exercises the Alchemist's Alembic Bench (HerbalismSim + M9AlchemyForge brews),
## Sanctified Restorative Font (HP/Stamina live sync + blade anointment + silver offering),
## and Carved Crypt Lore Lectern (all 4 tablets deciphered -> golden Crypt Scholar halo!),
## framing all 3 glowing grounded sanctuary landmarks cleanly beside the upright Dark-Stone
## UiSkin overlay!
##
## Output PNG (outside git repo):
##   C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_post2\renders\wave10a_dungeon_alcove_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave10_dungeon_alcove/capture_wave10_dungeon_alcove_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const DEFAULT_OUT_PNG := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave10a_dungeon_alcove_showcase.png"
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
	var path := OS.get_temp_dir().path_join("realm_cap_w10a_alcove_%s_%d" % [tag, OS.get_process_id()])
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
		printerr("capture_wave10_dungeon_alcove_showcase: failed to load launcher.tscn")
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
	var alcove: DungeonAlchemyAlcove = dung.get("alcove_sanctuary") as DungeonAlchemyAlcove if dung != null else null
	var hw: DungeonHazardsWarden = dung.get("hazards_warden") as DungeonHazardsWarden if dung != null else null
	if dung == null or alcove == null:
		printerr("capture_wave10_dungeon_alcove_showcase: Sunken Vault or DungeonAlchemyAlcove missing")
		quit(1)
		return

	# Populate rich live sanctuary state across all 3 landmarks for the showcase!
	alcove.register_slot(0, {"actor_name": "Sir Aldric"})
	if hw != null:
		hw.register_slot(0, {"actor_name": "Sir Aldric"})
		for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
			dung.call(&"action_ignite_brazier", bid, 0)

	# Brew all 3 live HerbalismSim + M9AlchemyForge elixirs
	alcove.action_alchemy_brew("torch_oil_flask", 0)
	alcove.action_alchemy_brew("venom_ward_antidote", 0)
	alcove.action_alchemy_brew("ironbark_tincture", 0)

	# Perform Sanctified Font rites (blessed shimmer + anointed edge)
	alcove.action_font_anoint_blade(0)
	alcove.action_font_offer_silver_coin(0)

	# Decipher all 4 Carved Crypt Lore Tablets so golden Crypt Scholar Halo illuminates!
	for tid: String in DungeonAlchemyAlcove.TABLET_ORDER:
		alcove.action_decipher_tablet(tid, 0)

	# Open upright Dark-Stone Alchemy Bench overlay showing minted $i64 elixirs & live buffs
	dung.call(&"action_open_alchemy_alcove", "alchemy_bench", 0)

	# Suppress bottom-center caption strip so foreground basin & panel remain pristine
	var cap0 := alcove.get_slot_caption_strip(0)
	if cap0 != null:
		cap0.set_suppressed(true)
		cap0.visible = false
	if hw != null:
		var hcap0 := hw.get_slot_caption_strip(0)
		if hcap0 != null:
			hcap0.set_suppressed(true)
			hcap0.visible = false

	alcove.step_visuals(0.45)

	# Frame all 3 glowing sanctuary landmarks cleanly inside the left 47% of the 1920x1080 frame
	# looking directly between the oak gallery posts into the vaulted north sanctuary bay!
	var bench_pos := alcove.get_station_position("alchemy_bench")
	var font_pos := alcove.get_station_position("sanctified_font")
	var lectern_pos := alcove.get_station_position("crypt_lectern")
	var centroid := (bench_pos + font_pos + lectern_pos) / 3.0

	var cam: Camera3D = dung.get("_cam") as Camera3D
	if cam != null:
		cam.fov = 58.0
		# Position cleanly inside the wide unobstructed east-central bay so ZERO gallery post occludes
		# the brass alembic still & green lantern on the left, sapphire font center, or candlelit lectern right!
		var cam_pos := Vector3(font_pos.x + 1.38, font_pos.y + 1.84, font_pos.z + 2.40)
		var focus := Vector3(centroid.x - 0.04, centroid.y + 0.94, centroid.z - 0.04)
		var to_focus := (focus - cam_pos).normalized()
		var right_v := to_focus.cross(Vector3.UP).normalized()
		var look_target := focus + right_v * 1.50
		cam.global_position = cam_pos
		cam.look_at(look_target, Vector3.UP)

	var badge_layer := CanvasLayer.new()
	badge_layer.name = "Wave10AlcoveShowcaseBadge"
	badge_layer.layer = 25
	dung.add_child(badge_layer)
	_build_top_left_showcase_badge(badge_layer, alcove)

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
	print("CAPTURE_WAVE10_DUNGEON_ALCOVE_SHOWCASE %s path=%s size=%dx%d digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
		alcove.state_digest().left(16),
	])

	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)


func _build_top_left_showcase_badge(layer: CanvasLayer, alcove: DungeonAlchemyAlcove) -> void:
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
	sb.bg_color = Color(0.062, 0.102, 0.104, 0.94)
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
	t.text = "REALM: LIVING WORLD  ·  SUNKEN VAULT ALCHEMIST'S ALCOVE, FONT & CRYPT LORE"
	t.rotation = 0.0
	t.add_theme_font_override(&"font", font_title)
	t.add_theme_font_size_override(&"font_size", 14)
	t.add_theme_color_override(&"font_color", Color("#f4e6c6"))
	vb.add_child(t)

	var sum := alcove.get_summary()
	var s := Label.new()
	s.text = "FORWARD+ VULKAN MSAA 4X (1920x1080)  ·  3 LIVE ELIXIRS  ·  SANCTIFIED FONT  ·  CRYPT SCHOLAR (%d/%d)" % [
		int(sum.get("slot_tablets_discovered", 0)),
		int(sum.get("total_tablets", 4)),
	]
	s.rotation = 0.0
	s.add_theme_font_override(&"font", font_lbl)
	s.add_theme_font_size_override(&"font_size", 10)
	s.add_theme_color_override(&"font_color", Color("#9ef2c8"))
	vb.add_child(s)
