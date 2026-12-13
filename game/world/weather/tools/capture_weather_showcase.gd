extends SceneTree
## Windowed Forward+ Vulkan 4-Season Atmospheric Showcase Capture (1600 x 900).
## Renders the SAME charming voxel valley cottage, sheltered hearth & orchard across 4 live
## `WeatherClimateSim` + `AtmosphereRig` weather states into:
##   game/world/weather/tests/results/weather_seasons_showcase.png
##
## Panels:
##   1. Spring Rainstorm   — dark slate sky, glistening rain streaks, sheltered warm interior hearth
##                           & dry porch fire vs rain-drenched exterior & quenched outdoor firepit
##   2. Summer Clear Noon  — vibrant blue sky, crisp sun shadows, thriving green fruiting orchard
##   3. Autumn Golden Fog  — warm amber mist, low harvest sun, russet orchard, cozy lantern glow
##   4. Winter Blizzard    — icy pale twilight, snow-dusted eaves, driving snow & glowing chimney
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/weather/tools/capture_weather_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900

const HDR_H := 42
const FTR_H := 74
const GAP := 8
const PAD_X := 8
const PANEL_W := 788
const PANEL_H := 380

const VOL_SIZE := Vector3i(248, 148, 224)
const GROUND_Y := 22
const COTTAGE_ORIGIN := Vector3i(86, GROUND_Y, 66) # x: 86..150, z: 66..114, front faces +Z

var _vox_shader: Shader
var _vox_glow_shader: Shader


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("capture_weather_showcase: VoxelVolume GDExtension unavailable. Run --headless --import first.")
		quit(1)
		return

	var out_dir := ProjectSettings.globalize_path("res://world/weather/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_shader = load("res://shaders/voxel.gdshader")
	_vox_glow_shader = load("res://shaders/voxel_glow.gdshader")

	await process_frame
	print("=== REALMGDX 4-SEASON CLIMATE & ATMOSPHERE SHOWCASE (1600x900) ===")

	var sim := WeatherClimateSim.new(202604, "temperate_meadow", 720, true)
	var scenarios := [
		{
			"id": "spring_storm",
			"title": "1. SPRING RAINSTORM",
			"subtitle": "Dark Slate Sky · Glistening Rain · Sheltered Warm Hearth vs Quenched Exterior",
			"season": "Spring",
			"state": "storm",
			"hour": 11,
			"wind_dkts": 265,
			"wind_az": 235,
			"temp_dc": 92,
			"precip_bps": 9400,
			"vis_m": 105,
			"sun_yaw": 34.0,
			"border_hex": "#5f88a8",
			"badge_accent": "#8bc6f2",
			"pos": Vector2(PAD_X, HDR_H + GAP),
			"bridge_note": "MatterSim: Open fire QUENCHED (0 flame) · Sheltered hearth BURNING",
		},
		{
			"id": "summer_clear",
			"title": "2. SUMMER CLEAR NOON",
			"subtitle": "Vibrant Blue Sky · Crisp Sun Shadows · Thriving Green Orchard & Brook",
			"season": "Summer",
			"state": "clear",
			"hour": 13,
			"wind_dkts": 75,
			"wind_az": 215,
			"temp_dc": 248,
			"precip_bps": 0,
			"vis_m": 800,
			"sun_yaw": 26.0,
			"border_hex": "#c9a04e",
			"badge_accent": "#ffe086",
			"pos": Vector2(PAD_X + PANEL_W + GAP, HDR_H + GAP),
			"bridge_note": "Sailing: 7.5 kt beam reach · Crops: Peak sun growth · Vis 800 m",
		},
		{
			"id": "autumn_fog",
			"title": "3. AUTUMN GOLDEN FOG",
			"subtitle": "Warm Amber Harvest Mist · Low Slanting Sun · Russet Orchard & Lantern Glow",
			"season": "Autumn",
			"state": "fog",
			"hour": 17,
			"wind_dkts": 48,
			"wind_az": 250,
			"temp_dc": 116,
			"precip_bps": 320,
			"vis_m": 64,
			"sun_yaw": 54.0,
			"border_hex": "#c97d3c",
			"badge_accent": "#ffb96e",
			"pos": Vector2(PAD_X, HDR_H + GAP * 2 + PANEL_H),
			"bridge_note": "Microclimate: Amber mist · Low harvest sun · Calm 4.8 kt drift",
		},
		{
			"id": "winter_blizzard",
			"title": "4. WINTER BLIZZARD",
			"subtitle": "Icy Pale Twilight · Snow-Dusted Eaves · Driving Snow & Glowing Chimney",
			"season": "Winter",
			"state": "blizzard",
			"hour": 17,
			"wind_dkts": 340,
			"wind_az": 320,
			"temp_dc": -96,
			"precip_bps": 9600,
			"vis_m": 24,
			"sun_yaw": 42.0,
			"border_hex": "#85afd6",
			"badge_accent": "#c8e4ff",
			"pos": Vector2(PAD_X + PANEL_W + GAP, HDR_H + GAP * 2 + PANEL_H),
			"bridge_note": "NeedsSim: Slot 0 warm/dry · Slot 1 shivering (-9.6 C, 34 kt gale)",
		},
	]

	var imgs: Array[Image] = []
	var snaps: Array[Dictionary] = []
	for i in scenarios.size():
		var sc: Dictionary = scenarios[i]
		var snap := sim.set_weather_override(
			String(sc["state"]), String(sc["season"]), int(sc["hour"]),
			int(sc["wind_dkts"]), int(sc["wind_az"]), int(sc["temp_dc"]),
			int(sc["precip_bps"]), int(sc["vis_m"]), 0
		)
		snaps.append(snap)
		print("  [%d/4] Rendering %s (%s, %s, %.1f C, %.1f kt)..." % [
			i + 1, sc["id"], sc["season"], sc["state"], float(snap["ambient_temp_dc"]) / 10.0, float(snap["wind_speed_dkts"]) / 10.0
		])
		var img := await _render_season_panel(sc, snap)
		imgs.append(img)

	# Compose final 1600x900 showcase using canonical UiSkin (`neutral` theme, Cinzel + EB Garamond)!
	var ui_theme: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)
	var ui_spec: Dictionary = UiSkin.get_skin_spec("neutral")
	var ground_col: Color = ui_spec.get("ground_color", Color("#16110c"))
	var ink_col: Color = ui_spec.get("ink_color", Color("#ede6d6"))
	var muted_col: Color = ui_spec.get("muted_ink_color", Color("#c4b69e"))
	var metal_col: Color = ui_spec.get("metal_color", Color("#9e7a47"))
	var font_title: Font = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 1)
	var font_body: Font = UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	var font_semi: Font = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0f0d0b")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Sleek UiSkin Top Header Bar
	var hdr := _styled_panel(ground_col, metal_col, 8, 0, 1)
	hdr.theme = ui_theme
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(hhb)
	hhb.add_child(_make_lbl("REALM: LIVING WORLD — 4-SEASON CLIMATE & ATMOSPHERE ENGINE", 17, Color("#f7e5be"), font_title))
	var h_sp := Control.new()
	h_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(h_sp)
	hhb.add_child(_make_lbl("37 Biomes · 9 Weather States · Fixed-Point Markov · Live AtmosphereRig & MatterSim", 13, muted_col, font_semi))

	# Place 4 Forward+ Season Panels with subtle seasonal frames & sleek corner telemetry plates
	for i in scenarios.size():
		var sc: Dictionary = scenarios[i]
		var snap: Dictionary = snaps[i]
		var p: Vector2 = sc["pos"]

		var border_rect := ColorRect.new()
		border_rect.color = Color.html(String(sc["border_hex"]))
		border_rect.position = Vector2(p.x - 1, p.y - 1)
		border_rect.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(border_rect)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		# Top-left seasonal title plate sitting neatly in sky corner!
		var badge := _styled_panel(Color(0.08, 0.06, 0.05, 0.80), Color.html(String(sc["border_hex"])), 5, 3, 1)
		badge.position = Vector2(p.x + 10, p.y + 8)
		ui_svp.add_child(badge)
		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override(&"separation", 1)
		badge.add_child(bvb)
		bvb.add_child(_make_lbl(String(sc["title"]), 12, Color.html(String(sc["badge_accent"])), font_label))
		bvb.add_child(_make_lbl(String(sc["subtitle"]), 11, ink_col, font_body))

		# Bottom-right compact climate pill (leaves the entire sky, roof ridge & glowing chimney 100% unobstructed!)
		var temp_c := float(snap["ambient_temp_dc"]) / 10.0
		var wind_kt := float(snap["wind_speed_dkts"]) / 10.0
		var precip_pct := int(snap["precipitation_bps"]) / 100
		var pill_txt := "%+.1f °C  ·  %.1f kt %s  ·  Precip %d%%  ·  Vis %d m" % [
			temp_c, wind_kt, _compass(int(snap["wind_azimuth_deg"])), precip_pct, int(snap["visibility_m"])
		]
		var pill := _styled_panel(Color(0.08, 0.06, 0.05, 0.82), Color.html(String(sc["border_hex"])), 5, 3, 1)
		pill.position = Vector2(p.x + PANEL_W - 294, p.y + PANEL_H - 32)
		pill.custom_minimum_size = Vector2(284, 0)
		ui_svp.add_child(pill)
		var plbl := _make_lbl(pill_txt, 11, Color("#f2e6cf"), font_semi)
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pill.add_child(plbl)

	# Sleek UiSkin Climate Telemetry Footer (4 seasonal telemetry columns + live subsystem hooks!)
	var ftr := _styled_panel(ground_col, metal_col, 7, 0, 1)
	ftr.theme = ui_theme
	ftr.position = Vector2(0, CAP_H - FTR_H)
	ftr.size = Vector2(CAP_W, FTR_H)
	ui_svp.add_child(ftr)

	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override(&"separation", 12)
	ftr.add_child(fhb)

	for i in scenarios.size():
		var sc: Dictionary = scenarios[i]
		var snap: Dictionary = snaps[i]
		var col_box := _styled_panel(Color("#1f1912"), Color.html(String(sc["border_hex"])).darkened(0.2), 5, 3, 1)
		col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fhb.add_child(col_box)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 2)
		col_box.add_child(cvb)
		var hdr_s := "%s  (%02d:00 · %s)" % [String(sc["season"]).to_upper(), int(snap["hour"]), String(snap["weather_label"]).to_upper()]
		cvb.add_child(_make_lbl(hdr_s, 11, Color.html(String(sc["badge_accent"])), font_label))
		var stats_s := "Temp %+.1f°C · Wind %.1f kt (%d°) · Cloud %d%% · Hum %d%%" % [
			float(snap["ambient_temp_dc"]) / 10.0,
			float(snap["wind_speed_dkts"]) / 10.0,
			int(snap["wind_azimuth_deg"]),
			int(snap["cloud_coverage_bps"]) / 100,
			int(snap["humidity_bps"]) / 100,
		]
		cvb.add_child(_make_lbl(stats_s, 11, ink_col, font_semi))
		cvb.add_child(_make_lbl(String(sc["bridge_note"]), 10, muted_col, font_body))

	for _f in 8:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("weather_seasons_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# SHARED VOXEL VALLEY COTTAGE, SHELTERED HEARTH & ORCHARD DIORAMA BUILDER
# ==============================================================================

func _alloc_pal(vol: VoxelVolume, next_ref: Array[int], hex: String, sway: float, glow: bool, surf: int) -> int:
	var id := next_ref[0]
	next_ref[0] = id + 1
	vol.set_palette_entry(id, Color.html(hex).srgb_to_linear(), sway, glow)
	vol.set_palette_surface(id, surf)
	return id


func _build_valley_cottage_volume(season_mode: String) -> Dictionary:
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(VOL_SIZE)
	pal.apply_to(vol)

	# Boxed counter so EVERY custom palette shade gets its own unique ID (196..220 < 255)!
	var next_ref: Array[int] = [pal._entries.size()]
	var c_snow: Array[int] = [
		_alloc_pal(vol, next_ref, "#f4f8fd", 0.0, false, VoxelPalette.Surface.MATTE),
		_alloc_pal(vol, next_ref, "#e2edf8", 0.0, false, VoxelPalette.Surface.MATTE),
		_alloc_pal(vol, next_ref, "#c8dcf0", 0.0, false, VoxelPalette.Surface.MATTE),
	]
	var c_ice: Array[int] = [
		_alloc_pal(vol, next_ref, "#bce4f8", 0.0, false, VoxelPalette.Surface.GLASS),
		_alloc_pal(vol, next_ref, "#8dc2e0", 0.0, false, VoxelPalette.Surface.GLASS),
	]
	var c_brook: Array[int] = [
		_alloc_pal(vol, next_ref, "#2c688c", 0.0, false, VoxelPalette.Surface.GLASS),
		_alloc_pal(vol, next_ref, "#4488ae", 0.0, false, VoxelPalette.Surface.GLASS),
		_alloc_pal(vol, next_ref, "#6cb0d2", 0.0, false, VoxelPalette.Surface.GLASS),
	]
	var c_flame: Array[int] = [
		_alloc_pal(vol, next_ref, "#fff4b0", 0.0, true, VoxelPalette.Surface.MATTE),
		_alloc_pal(vol, next_ref, "#ffa432", 0.0, true, VoxelPalette.Surface.MATTE),
		_alloc_pal(vol, next_ref, "#f05a1a", 0.0, true, VoxelPalette.Surface.MATTE),
	]
	var c_char: Array[int] = [
		_alloc_pal(vol, next_ref, "#201b18", 0.0, false, VoxelPalette.Surface.WOOD),
		_alloc_pal(vol, next_ref, "#342d28", 0.0, false, VoxelPalette.Surface.WOOD),
	]
	var c_smoke: Array[int] = [
		_alloc_pal(vol, next_ref, "#dce4ec", 0.0, false, VoxelPalette.Surface.MATTE),
		_alloc_pal(vol, next_ref, "#a6b4c2", 0.0, false, VoxelPalette.Surface.MATTE),
	]
	var c_apple: int = _alloc_pal(vol, next_ref, "#d83028", 0.35, false, VoxelPalette.Surface.SKIN)
	var c_pumpkin: Array[int] = [
		_alloc_pal(vol, next_ref, "#e47420", 0.0, false, VoxelPalette.Surface.SKIN),
		_alloc_pal(vol, next_ref, "#c85a14", 0.0, false, VoxelPalette.Surface.SKIN),
	]
	var c_autumn_bright: Array[int] = [
		_alloc_pal(vol, next_ref, "#e69a30", 0.5, false, VoxelPalette.Surface.LEAF),
		_alloc_pal(vol, next_ref, "#ce6222", 0.5, false, VoxelPalette.Surface.LEAF),
		_alloc_pal(vol, next_ref, "#f4c046", 0.5, false, VoxelPalette.Surface.LEAF),
		_alloc_pal(vol, next_ref, "#ab3e1c", 0.5, false, VoxelPalette.Surface.LEAF),
	]
	var c_winter_glass: int = _alloc_pal(vol, next_ref, "#ffe596", 0.0, true, VoxelPalette.Surface.GLASS)

	var g_dirt: Array = pal.groups[&"dirt"]
	var g_grass: Array = pal.groups[&"grass"]
	var g_stone: Array = pal.groups[&"stone"]
	var g_ashlar: Array = pal.groups[&"ashlar"]
	var g_cobble: Array = pal.groups[&"cobble"]
	var g_path: Array = pal.groups[&"path"]
	var g_oak: Array = pal.groups[&"oak"]
	var g_plank: Array = pal.groups[&"plank"]
	var g_straw: Array = pal.groups[&"straw"]
	var g_soil: Array = pal.groups[&"soil"]
	var g_crop: Array = pal.groups[&"crop"]
	var g_wheat: Array = pal.groups[&"wheat"]
	var g_flower: Array = pal.groups[&"flower"]
	var g_tuft: Array = pal.groups[&"tuft"]
	var g_oakleaf: Array = pal.groups[&"oakleaf"]
	var g_bark: Array = pal.groups[&"bark"]
	var g_pine: Array = pal.groups[&"pine"]
	var g_iron: Array = pal.groups[&"iron"]
	var g_lamp: Array = pal.groups[&"lamp"]

	# 1. Rolling valley terrain pad + charming winding foreground brook + gentle wooded rear ridge
	for z in VOL_SIZE.z:
		for x in VOL_SIZE.x:
			var hill := 0
			if z < 52:
				hill = clampi(int(round(float(52 - z) * 0.30 + sin(float(x) * 0.045) * 3.0)), 0, 16)
			elif x < 24:
				hill = clampi(int(round(float(24 - x) * 0.14)), 0, 4)
			elif x > VOL_SIZE.x - 24:
				hill = clampi(int(round(float(x - (VOL_SIZE.x - 24)) * 0.14)), 0, 4)
			var h_top := GROUND_Y + hill
			var brook_cz := 162.0 + sin(float(x) * 0.038) * 7.5
			var dist_brook := absf(float(z) - brook_cz)
			var is_brook := dist_brook < 7.0 and z > 144
			if is_brook:
				h_top = GROUND_Y - 3
			for y in range(0, h_top):
				vol.set_voxel(x, y, z, int(g_stone[0]) if y < 6 else int(g_dirt[(x + y + z) % g_dirt.size()]))
			if is_brook:
				var water_ids: Array[int] = c_ice if season_mode == "winter_blizzard" else c_brook
				for wy in range(h_top, GROUND_Y - 1):
					vol.set_voxel(x, wy, z, water_ids[(x / 2 + z / 2) % water_ids.size()])
			else:
				var top_id := int(g_grass[int(VoxelVolume.hash3(x, 0, z) * g_grass.size()) % g_grass.size()])
				if season_mode == "autumn_fog":
					var ah := VoxelVolume.hash3(x, 3, z)
					if ah > 0.72:
						top_id = c_autumn_bright[int(ah * 13.0) % c_autumn_bright.size()]
					elif ah > 0.44:
						top_id = int(g_wheat[int(ah * 7.0) % g_wheat.size()])
				elif season_mode == "winter_blizzard":
					top_id = c_snow[int(VoxelVolume.hash3(x, 5, z) * c_snow.size()) % c_snow.size()]
				vol.set_voxel(x, h_top - 1, z, top_id)
				if season_mode == "winter_blizzard" and dist_brook >= 7.2:
					vol.set_voxel(x, h_top, z, c_snow[(x + z) % 2])

	# 2. Winding stone-bordered cobble path from cottage front door over arched timber footbridge!
	var door_cx := COTTAGE_ORIGIN.x + 2 * 16 + 8 # x = 126
	for z in range(115, 200):
		var px_c := int(round(float(door_cx) + sin(float(z - 115) * 0.048) * 6.5))
		var brook_cz := 162.0 + sin(float(px_c) * 0.038) * 7.5
		var over_brook := absf(float(z) - brook_cz) < 8.5
		for dx in range(-6, 7):
			var px := px_c + dx
			if px < 2 or px >= VOL_SIZE.x - 2:
				continue
			if over_brook:
				var arch := 2 if absf(float(z) - brook_cz) < 4.0 else 1
				vol.set_voxel(px, GROUND_Y + arch - 1, z, int(g_plank[(z / 2) % g_plank.size()]))
				if absi(dx) == 6:
					vol.set_voxel(px, GROUND_Y + arch, z, int(g_oak[0]))
					if posmod(z, 4) == 0:
						for ry in range(1, 6):
							vol.set_voxel(px, GROUND_Y + arch + ry, z, int(g_oak[0]))
					vol.set_voxel(px, GROUND_Y + arch + 5, z, int(g_oak[1]))
			else:
				var is_edge: bool = absi(dx) == 6
				var pmat: int = int(g_cobble[(px + z) % g_cobble.size()]) if (is_edge or (px + z) % 3 == 0) else int(g_path[(px * 3 + z) % g_path.size()])
				vol.set_voxel(px, GROUND_Y - 1, z, pmat)
				if season_mode == "winter_blizzard":
					vol.set_voxel(px, GROUND_Y, z, 0)

	# 3. Canonical Charming Voxel Valley Cottage (`CottageBuilder` — EXACT same cottage in all 4 panels!)
	var plan := BuildingPlan.from_reference_cottage()
	var cottage := CottageBuilder.new(vol, pal, plan, COTTAGE_ORIGIN)
	cottage.build()

	# Open doorway revealing glowing interior stone hearth (lit warmly in storm/fog/blizzard!)
	var door_x0 := COTTAGE_ORIGIN.x + 2 * 16 + 3
	var door_x1 := door_x0 + 10
	for y in range(GROUND_Y + 7, GROUND_Y + 32):
		for x in range(door_x0 + 2, door_x1 - 1):
			vol.set_voxel(x, y, COTTAGE_ORIGIN.z + 48, 0)
			vol.set_voxel(x, y, COTTAGE_ORIGIN.z + 47, 0)
	for y in range(GROUND_Y + 7, GROUND_Y + 26):
		for x in range(door_x0 + 1, door_x1):
			vol.set_voxel(x, y, COTTAGE_ORIGIN.z + 39, int(g_ashlar[(x + y) % g_ashlar.size()]))
	if season_mode != "summer_clear":
		for y in range(GROUND_Y + 8, GROUND_Y + 17):
			for x in range(door_x0 + 3, door_x1 - 2):
				var d_c := absf(float(x) - float(door_x0 + 5.5)) + float(y - (GROUND_Y + 8)) * 0.45
				if d_c < 3.6:
					vol.set_voxel(x, y, COTTAGE_ORIGIN.z + 40, c_flame[0 if d_c < 1.6 else (1 if d_c < 2.6 else 2)])
	else:
		# Unlit summer doorway interior (warm plank floor & stacked wood)
		for x in range(door_x0 + 3, door_x1 - 2):
			vol.set_voxel(x, GROUND_Y + 8, COTTAGE_ORIGIN.z + 40, int(g_oak[1]))

	# 4. Sheltered Timber-Roofed Hearth Pavilion (West Front Yard: x=46..74, z=88..116)
	var px0 := 46
	var px1 := 74
	var pz0 := 88
	var pz1 := 116
	vol.fill_box(Vector3i(px0, GROUND_Y - 2, pz0), Vector3i(px1, GROUND_Y + 1, pz1), int(g_ashlar[1]))
	for cx_p: int in [px0 + 1, px1 - 2]:
		for cz_p: int in [pz0 + 1, pz1 - 2]:
			vol.fill_box(Vector3i(cx_p, GROUND_Y + 2, cz_p), Vector3i(cx_p + 1, GROUND_Y + 26, cz_p + 1), int(g_oak[0]))
	vol.fill_box(Vector3i(px0 + 2, GROUND_Y + 2, pz0 + 1), Vector3i(px1 - 2, GROUND_Y + 15, pz0 + 3), int(g_ashlar[0]))
	for z in range(pz0 - 3, pz1 + 4):
		var dist_e := mini(z - (pz0 - 3), (pz1 + 3) - z)
		var ry := GROUND_Y + 25 + int(float(dist_e) * 0.72)
		for x in range(px0 - 2, px1 + 3):
			for t in 3:
				vol.set_voxel(x, ry - t, z, int(g_straw[(x + z + t) % g_straw.size()]))
	# Stone hearth pedestal inside the sheltered pavilion!
	var hx := (px0 + px1) / 2
	var hz := (pz0 + pz1) / 2 + 2
	vol.fill_box(Vector3i(hx - 4, GROUND_Y + 2, hz - 4), Vector3i(hx + 4, GROUND_Y + 4, hz + 4), int(g_stone[1]))
	if season_mode == "summer_clear":
		# Summer noon: tidy unlit firewood ready for dusk
		vol.fill_box(Vector3i(hx - 2, GROUND_Y + 4, hz - 1), Vector3i(hx + 2, GROUND_Y + 6, hz + 1), int(g_oak[0]))
	else:
		# Spring Storm / Autumn Fog / Winter Blizzard: roaring sheltered fire safely dry beneath the roof!
		vol.fill_box(Vector3i(hx - 2, GROUND_Y + 3, hz - 2), Vector3i(hx + 2, GROUND_Y + 4, hz + 2), c_char[0])
		for fy in range(GROUND_Y + 5, GROUND_Y + 14):
			var rad := maxf(0.9, 3.4 - float(fy - (GROUND_Y + 5)) * 0.34)
			for fz in range(hz - 3, hz + 4):
				for fx in range(hx - 3, hx + 4):
					var dd := Vector2(float(fx - hx), float(fz - hz)).length()
					if dd <= rad:
						var fid: int = c_flame[0] if dd < rad * 0.45 else (c_flame[1] if dd < rad * 0.78 else c_flame[2])
						vol.set_voxel(fx, fy, fz, fid)

	# 5. Open-Sky Yard Campfire Ring (East Front Yard: x=162..176, z=120..134)
	# Spring Rainstorm: QUENCHED dark wet char + rising pale grey steam!
	# Autumn Fog: Warm golden brazier embers!
	var fx_o := 168
	var fz_o := 126
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var d := Vector2(float(dx), float(dz)).length()
			if d >= 4.2 and d <= 6.0:
				vol.set_voxel(fx_o + dx, GROUND_Y, fz_o + dz, int(g_stone[(dx + dz + 10) % g_stone.size()]))
				vol.set_voxel(fx_o + dx, GROUND_Y + 1, fz_o + dz, int(g_ashlar[(dx + 10) % g_ashlar.size()]))
	vol.fill_box(Vector3i(fx_o - 3, GROUND_Y, fz_o - 3), Vector3i(fx_o + 3, GROUND_Y + 1, fz_o + 3), c_char[0])
	if season_mode == "spring_storm":
		# Quenched wet char + curling steam puffs rising off cooled wet logs!
		for sy in range(GROUND_Y + 3, GROUND_Y + 14, 2):
			var ox := int(round(sin(float(sy) * 0.5) * 1.5))
			vol.set_voxel(fx_o + ox, sy, fz_o, c_smoke[1])
			vol.set_voxel(fx_o + ox + 1, sy, fz_o, c_smoke[0])
	elif season_mode == "autumn_fog":
		for fy in range(GROUND_Y + 2, GROUND_Y + 8):
			for fz in range(fz_o - 2, fz_o + 3):
				for fx in range(fx_o - 2, fx_o + 3):
					if Vector2(float(fx - fx_o), float(fz - fz_o)).length() <= 2.4 - float(fy - GROUND_Y - 2) * 0.35:
						vol.set_voxel(fx, fy, fz, c_flame[1 if fy < GROUND_Y + 5 else 2])
	elif season_mode == "summer_clear":
		vol.fill_box(Vector3i(fx_o - 2, GROUND_Y + 1, fz_o - 1), Vector3i(fx_o + 2, GROUND_Y + 2, fz_o + 1), int(g_oak[0]))

	# 6. Low Stone Orchard Wall & Gate Lantern Post
	for x in range(24, 224):
		if x >= door_cx - 10 and x <= door_cx + 10:
			continue
		var wz := 142
		for wy in range(GROUND_Y, GROUND_Y + 7):
			if wy == GROUND_Y + 6 and (x % 5 == 0):
				continue
			vol.set_voxel(x, wy, wz, int(g_ashlar[(x + wy) % g_ashlar.size()]))
			vol.set_voxel(x, wy, wz + 1, int(g_stone[(x + wy) % g_stone.size()]))

	var lx := door_cx - 12
	var lz := 141
	vol.fill_box(Vector3i(lx, GROUND_Y, lz), Vector3i(lx + 1, GROUND_Y + 22, lz + 1), int(g_oak[0]))
	vol.fill_box(Vector3i(lx + 1, GROUND_Y + 21, lz), Vector3i(lx + 5, GROUND_Y + 22, lz + 1), int(g_iron[0]))
	for ly in range(GROUND_Y + 16, GROUND_Y + 21):
		for dz_l in range(0, 2):
			for dx_l in range(4, 6):
				var is_cap := (ly == GROUND_Y + 16 or ly == GROUND_Y + 20)
				vol.set_voxel(lx + dx_l, ly, lz + dz_l, int(g_iron[1]) if is_cap else (c_winter_glass if season_mode == "winter_blizzard" else int(g_lamp[0])))

	# Cultivated crop bed (East side of cottage: x=162..202, z=84..112)
	for gz in range(84, 112):
		for gx in range(162, 202):
			var row_ridge := (posmod(gz, 4) != 0)
			vol.set_voxel(gx, GROUND_Y - 1, gz, int(g_soil[(gx + gz) % g_soil.size()]))
			if row_ridge:
				if season_mode == "summer_clear":
					var h_c := 4 + (posmod(gx * 7 + gz * 13, 3))
					for cy in range(GROUND_Y, GROUND_Y + h_c):
						vol.set_voxel(gx, cy, gz, int(g_wheat[cy % g_wheat.size()]) if gx > 182 else int(g_crop[cy % g_crop.size()]))
				elif season_mode == "spring_storm":
					for cy in range(GROUND_Y, GROUND_Y + 2):
						vol.set_voxel(gx, cy, gz, int(g_crop[(gx + cy) % g_crop.size()]))
				elif season_mode == "autumn_fog":
					if posmod(gx, 9) == 2 and posmod(gz, 8) == 2:
						vol.fill_box(Vector3i(gx, GROUND_Y, gz), Vector3i(gx + 3, GROUND_Y + 3, gz + 3), c_pumpkin[0])
						vol.set_voxel(gx + 1, GROUND_Y + 4, gz + 1, int(g_crop[0]))
					else:
						vol.set_voxel(gx, GROUND_Y, gz, int(g_wheat[0]))

	# 7. Thriving Valley Orchard & Distant Pine Ridge (EXACT SAME tree placements across all 4 seasons!)
	var tree_specs := [
		{"pos": Vector3i(192, GROUND_Y, 68), "seed": 4101, "kind": "orchard"},
		{"pos": Vector3i(212, GROUND_Y, 108), "seed": 4102, "kind": "orchard"},
		{"pos": Vector3i(32, GROUND_Y, 64), "seed": 4103, "kind": "orchard"},
		{"pos": Vector3i(16, GROUND_Y + 7, 36), "seed": 4104, "kind": "pine"},
		{"pos": Vector3i(48, GROUND_Y + 9, 26), "seed": 4105, "kind": "pine"},
		{"pos": Vector3i(198, GROUND_Y + 8, 28), "seed": 4106, "kind": "pine"},
		{"pos": Vector3i(226, GROUND_Y + 6, 46), "seed": 4107, "kind": "pine"},
	]
	var flora := Flora.new(vol, pal)
	for ts: Dictionary in tree_specs:
		var tp: Vector3i = ts["pos"]
		var tseed := int(ts["seed"])
		if String(ts["kind"]) == "pine":
			flora.pine(tp.x, tp.y, tp.z, tseed)
		else:
			_build_seasonal_orchard_tree(vol, tp, tseed, season_mode, g_bark, g_oakleaf, c_autumn_bright, c_apple, c_snow)

	# Meadow wildflowers & lush tufts in Spring & Summer
	if season_mode == "summer_clear" or season_mode == "spring_storm":
		for i in 140:
			var fx := 26 + RealmRng.draw_int_range(9001, i, RealmRng.STREAM_CNT_FLORA, 1, 0, 0, VOL_SIZE.x - 52)
			var fz := 118 + RealmRng.draw_int_range(9001, i, RealmRng.STREAM_CNT_FLORA, 2, 0, 0, 22)
			if absi(fx - door_cx) < 11 or (fx > 158 and fx < 178 and fz > 118 and fz < 136):
				continue
			if vol.get_voxel(fx, GROUND_Y, fz) == 0 and vol.get_voxel(fx, GROUND_Y - 1, fz) in g_grass:
				vol.set_voxel(fx, GROUND_Y, fz, int(g_flower[i % g_flower.size()]) if (season_mode == "summer_clear" and i % 2 == 0) else int(g_tuft[i % g_tuft.size()]))

	# 8. Chimney hearth glow + billowing cozy smoke plume (clearly framed against twilight/storm sky!)
	var chim_anchor: Vector3i = cottage.anchors.get(&"chimney", Vector3i(COTTAGE_ORIGIN.x + 68, GROUND_Y + 82, COTTAGE_ORIGIN.z + 24))
	if season_mode != "summer_clear":
		# Warm glowing flue ember crown & sparks at chimney top!
		vol.fill_box(chim_anchor + Vector3i(-2, -1, -2), chim_anchor + Vector3i(2, 2, 2), c_flame[2])
		vol.fill_box(chim_anchor + Vector3i(-1, 0, -1), chim_anchor + Vector3i(1, 3, 1), c_flame[0])
		var plume_steps := 26 if season_mode == "winter_blizzard" else 16
		var drift_x := 1.35 if season_mode == "winter_blizzard" else 0.70
		for k in plume_steps:
			var sy := chim_anchor.y + 4 + k
			if sy >= VOL_SIZE.y - 2:
				break
			var sx := chim_anchor.x + int(round(float(k) * drift_x))
			var sz := chim_anchor.z - int(round(float(k) * 0.22))
			var rad := 2 if k < 6 else (3 if k < 16 else 4)
			for dz_s in range(-rad, rad + 1):
				for dx_s in range(-rad, rad + 1):
					if dx_s * dx_s + dz_s * dz_s <= rad * rad:
						var px := sx + dx_s
						var pz := sz + dz_s
						if px > 1 and px < VOL_SIZE.x - 2 and pz > 1 and pz < VOL_SIZE.z - 2:
							if ((px + sy + pz) % 2 == 0) or k < 8:
								vol.set_voxel(px, sy, pz, c_smoke[0 if k < 12 else 1])

	# 9. Winter Blizzard Top-Surface Snow Accumulation Pass (snow-dusted eaves, roof ridge, icicles,
	#    orchard boughs & walls; sheltered hearth interior stays snow-free!)
	if season_mode == "winter_blizzard":
		for z in range(2, VOL_SIZE.z - 2):
			for x in range(2, VOL_SIZE.x - 2):
				for y in range(VOL_SIZE.y - 4, GROUND_Y + 1, -1):
					var m := vol.get_voxel(x, y, z)
					if m == 0:
						continue
					if m in c_flame or m in c_smoke or m in g_lamp or m == c_winter_glass or m in g_iron or m in c_snow or m in c_ice:
						break
					var snow_h := 2 if (m in g_straw or m in g_pine or m in g_ashlar) else 1
					for sy in range(1, snow_h + 1):
						if y + sy < VOL_SIZE.y - 1 and vol.get_voxel(x, y + sy, z) == 0:
							vol.set_voxel(x, y + sy, z, c_snow[(x + z + sy) % c_snow.size()])
					break
		# Sparkling icicles hanging under the cottage south eave!
		var eave_z := COTTAGE_ORIGIN.z + 48 + 7
		var eave_y := GROUND_Y + 38
		for x in range(COTTAGE_ORIGIN.x - 4, COTTAGE_ORIGIN.x + 69, 4):
			var ic_len := 2 + (posmod(x * 3, 3))
			for iy in range(1, ic_len + 1):
				if vol.get_voxel(x, eave_y - iy, eave_z) == 0:
					vol.set_voxel(x, eave_y - iy, eave_z, c_ice[iy % c_ice.size()])

	vol.bake_sky()

	var shelter_aabb := AABB(
		Vector3(float(px0), float(GROUND_Y), float(COTTAGE_ORIGIN.z)) * S,
		Vector3(float(COTTAGE_ORIGIN.x + 68 - px0), 48.0, 56.0) * S
	)

	return {
		"vol": vol,
		"pal": pal,
		"cottage": cottage,
		"shelter_aabb": shelter_aabb,
		"hearth_pos": Vector3(float(hx), float(GROUND_Y + 8), float(hz)) * S,
		"door_hearth_pos": Vector3(float(door_cx), float(GROUND_Y + 14), float(COTTAGE_ORIGIN.z + 44)) * S,
		"lantern_pos": Vector3(float(lx + 4), float(GROUND_Y + 18), float(lz + 1)) * S,
		"chimney_pos": Vector3(chim_anchor + Vector3i(0, 2, 0)) * S,
		"yard_fire_pos": Vector3(float(fx_o), float(GROUND_Y + 6), float(fz_o)) * S,
	}


func _build_seasonal_orchard_tree(
	vol: VoxelVolume,
	base_pos: Vector3i,
	tseed: int,
	season_mode: String,
	g_bark: Array,
	g_oakleaf: Array,
	c_autumn: Array[int],
	c_apple: int,
	c_snow: Array[int]
) -> void:
	var bark := PackedInt32Array(g_bark)
	var base := Vector3(base_pos.x + 0.5, base_pos.y - 2, base_pos.z + 0.5)
	var top := base + Vector3(0.0, 28.0, 0.0)
	vol.fill_taper(base, top, 3.8, 2.2, bark, tseed)
	var crowns: Array[Vector3] = [top + Vector3(0.0, 7.0, 0.0)]
	for i in 4:
		var ang := float(i) * (TAU / 4.0) + 0.35
		var limb_from := base.lerp(top, 0.65)
		var limb_to := limb_from + Vector3(cos(ang) * 12.0, 8.0, sin(ang) * 12.0)
		vol.fill_taper(limb_from, limb_to, 2.0, 0.9, bark, tseed + i + 1)
		crowns.append(limb_to + Vector3(0.0, 2.5, 0.0))

	if season_mode == "winter_blizzard":
		for i in crowns.size():
			var c := crowns[i]
			vol.fill_blob(c, Vector3(7.0, 2.5, 7.0), PackedInt32Array(c_snow), 0.35, tseed + i + 20, true)
	else:
		var leaf_ids := PackedInt32Array(c_autumn) if season_mode == "autumn_fog" else PackedInt32Array(g_oakleaf)
		for i in crowns.size():
			var c := crowns[i]
			var rr := 13.0 if i == 0 else 10.0
			vol.fill_blob(c, Vector3(rr, rr * 0.68, rr), leaf_ids, 0.32, tseed + i + 10, true)
			if season_mode == "summer_clear":
				for a in 5:
					var aa := float(a) * 1.25 + float(i)
					var ap := Vector3i(int(round(c.x + cos(aa) * (rr * 0.68))), int(round(c.y - rr * 0.25 + float(a % 2) * 2.0)), int(round(c.z + sin(aa) * (rr * 0.68))))
					if ap.x > 1 and ap.x < VOL_SIZE.x - 2 and ap.z > 1 and ap.z < VOL_SIZE.z - 2:
						vol.set_voxel(ap.x, ap.y, ap.z, c_apple)
						vol.set_voxel(ap.x + 1, ap.y, ap.z, c_apple)


# ==============================================================================
# FORWARD+ PANEL RENDERER DRIVEN BY LIVE AtmosphereRig
# ==============================================================================

func _render_season_panel(sc: Dictionary, snap: Dictionary) -> Image:
	var mode := String(sc["id"])
	var built := _build_valley_cottage_volume(mode)
	var vol: VoxelVolume = built["vol"]

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var vox_mat := ShaderMaterial.new()
	vox_mat.shader = _vox_shader
	vox_mat.set_shader_parameter(&"conditions", 0.0)
	vox_mat.set_shader_parameter(&"sky_floor", 0.44 if mode == "spring_storm" or mode == "winter_blizzard" else 0.50)

	var vox_glow := ShaderMaterial.new()
	vox_glow.shader = _vox_glow_shader
	var glow_e := 2.6 if (mode == "spring_storm" or mode == "winter_blizzard") else (2.2 if mode == "autumn_fog" else 0.75)
	vox_glow.set_shader_parameter(&"energy", glow_e)

	# Activate real C++ VoxelConditions wetness darkening on exterior surfaces in Spring Rainstorm!
	if mode == "spring_storm" and ClassDB.class_exists(&"VoxelConditions"):
		var sc_node := SurfaceConditions.new()
		svp.add_child(sc_node)
		var wl := PackedFloat32Array()
		wl.resize(4)
		wl.fill(float(GROUND_Y - 2))
		sc_node.setup(vol, wl, Vector2i(2, 2), Vector3.ZERO, S, [vox_mat])
		sc_node.soak(35.0, 1.0)
		vox_mat.set_shader_parameter(&"conditions", 1.0)

	# Identical heroic panoramic valley camera across ALL 4 panels:
	# Shows full cottage + roof ridge + glowing chimney & smoke + dramatic sky + orchard + sheltered hearth + brook!
	var cam_pos := Vector3(128.0, 62.0, 238.0) * S
	var look_pos := Vector3(119.0, 54.0, 82.0) * S

	var rig := AtmosphereRig.new()
	svp.add_child(rig)
	var center_w := Vector3(122.0, float(GROUND_Y + 38), 112.0) * S
	rig.apply_snapshot(snap, {
		"target_center": center_w,
		"volume_radius": 9.4,
		"volume_height": 9.2,
		"shelter_aabb": built["shelter_aabb"],
		"exclude_near_pos": cam_pos,
		"exclude_near_radius": 4.8,
		"apply_shader_globals": true,
		"sun_yaw_override_deg": float(sc["sun_yaw"]),
		"phase_seed": 777 + int(snap["season_index"]) * 31,
		"precip_density_scale": 1.85 if mode == "winter_blizzard" else (1.50 if mode == "spring_storm" else 1.1),
	})

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, vox_glow if m.surface_get_name(si) == "glow" else vox_mat)
			svp.add_child(mi)

	# Warm hearth, doorway, lantern & chimney point lights calibrated per season (zero snow clipping!)
	if mode != "summer_clear":
		var hearth_mult := 1.45 if mode == "spring_storm" else (1.15 if mode == "autumn_fog" else 0.95)
		_add_omni(svp, built["hearth_pos"], Color("#ff8e2c"), 3.8 * hearth_mult, 6.8)
		_add_omni(svp, built["door_hearth_pos"], Color("#ff9f3c"), 3.0 * hearth_mult, 5.8)
		var lantern_e := 1.45 if mode == "winter_blizzard" else (2.9 if mode == "autumn_fog" else 2.6)
		_add_omni(svp, built["lantern_pos"], Color("#ffbe54"), lantern_e, 4.8)
	if mode == "winter_blizzard":
		_add_omni(svp, built["chimney_pos"], Color("#ff8c28"), 3.4, 5.8)
	elif mode == "autumn_fog":
		_add_omni(svp, built["yard_fire_pos"], Color("#ff9030"), 2.4, 4.8)

	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.near = 0.1
	cam.far = 280.0
	cam.position = cam_pos
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(look_pos, Vector3.UP)

	for _f in 12:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)

	rig.teardown()
	svp.queue_free()
	await process_frame
	return img


func _add_omni(parent: Node, pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.35
	parent.add_child(l)


static func _compass(deg: int) -> String:
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return dirs[posmod(int(round(float(deg) / 45.0)), 8)]


func _styled_panel(bg: Color, border: Color, pad: int, radius: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _make_lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if font != null:
		l.add_theme_font_override(&"font", font)
	return l
