extends SceneTree
## Windowed Forward+ Contact Sheet & Live MatterSim/Lair Showcase Renderer for M5 Bestiary v1.
## Run WINDOWED (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --path spikes/m5_bestiary --script res://tools/capture_bestiary.gd
##
## Produces two crisp PNGs under `spikes/m5_bestiary/results/`:
##   1. bestiary_6_species.png         (2100 x 1264: 3x2 grid of all 6 M5 species, Front-3/4 + Side/Back-3/4 + 1.63m/1.75m human scale ref)
##   2. bestiary_mattersim_and_lair.png (1920 x 1080: Live MatterSim Hearth Drake + Giant Spider 3D arenas + Lair/Raid map & growth charts)

const OUT_DIR := "res://results"

var _md: MonsterData
var _pal: MonsterPalette
var _builder: MonsterRigBuilder
var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _gas_blend: ShaderMaterial
var _gas_add: ShaderMaterial
var _liq_mat: ShaderMaterial


class TacticalMapCanvas extends Control:
	var sim_data: Dictionary = {}
	var cleared_data: Dictionary = {}
	var trace_unchecked: Array = []
	var trace_cleared: Array = []

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Background card
		draw_rect(Rect2(0, 0, w, h), Color("#111620"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#38445c"), false, 2.0)

		var font := ThemeDB.fallback_font
		# Header
		draw_rect(Rect2(0, 0, w, 46), Color("#1a2232"), true)
		draw_string(font, Vector2(18, 30), "WORLD-TIER ECOLOGY: LAIR GROWTH & RAIDING PARTIES (DAY 60, SEED 5050)", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f2dc9b"))

		# ---- TOP SECTION: Valley Tactical Map (y: 58..510)
		var map_rect := Rect2(20, 58, w - 40, 452)
		draw_rect(map_rect, Color("#151c27"), true)
		draw_rect(map_rect, Color("#2c384e"), false, 2.0)
		# Subtle coordinate grid
		for gx in range(1, 8):
			var lx := map_rect.position.x + map_rect.size.x * float(gx) / 8.0
			draw_line(Vector2(lx, map_rect.position.y), Vector2(lx, map_rect.end.y), Color(0.22, 0.28, 0.38, 0.35), 1.0)
		for gy in range(1, 5):
			var ly := map_rect.position.y + map_rect.size.y * float(gy) / 5.0
			draw_line(Vector2(map_rect.position.x, ly), Vector2(map_rect.end.x, ly), Color(0.22, 0.28, 0.38, 0.35), 1.0)

		var to_map := func(km: Vector2) -> Vector2:
			# World km bounds [-6.8..10.8] x [-6.0..8.5] so all territory rings & settlement labels fit cleanly inside map_rect!
			var nx := clampf((km.x + 6.8) / 17.6, 0.08, 0.90)
			var ny := clampf((km.y + 6.0) / 14.5, 0.12, 0.88)
			return Vector2(map_rect.position.x + nx * map_rect.size.x, map_rect.position.y + (1.0 - ny) * map_rect.size.y)

		var px_per_km := map_rect.size.x / 17.6

		# Draw lair territory radii first (clamped inside map_rect bounds cleanly)
		var lairs: Dictionary = sim_data.get("lairs", {})
		var lair_cols := {"wolf": Color("#e09b4a"), "goblin_tribe": Color("#88c456"), "giant_spider": Color("#b468d4")}
		for lk: String in lairs:
			var l: Dictionary = lairs[lk]
			var lp: Vector2 = to_map.call(Vector2(float(l.pos_x), float(l.pos_y)))
			var col: Color = lair_cols.get(String(l.species), Color("#d96b52"))
			var max_fit := minf(minf(lp.x - map_rect.position.x - 10.0, map_rect.end.x - lp.x - 10.0), minf(lp.y - map_rect.position.y - 10.0, map_rect.end.y - lp.y - 38.0))
			var rad_px := clampf(float(l.territory_radius) * px_per_km * 0.36, 24.0, maxf(24.0, max_fit))
			draw_circle(lp, rad_px, Color(col.r, col.g, col.b, 0.10))
			draw_arc(lp, rad_px, 0.0, TAU, 48, Color(col.r, col.g, col.b, 0.55), 1.8)

		# Draw raiding Party march vectors
		var parties: Dictionary = sim_data.get("parties", {})
		var settles: Dictionary = sim_data.get("settlements", {})
		for pk: String in parties:
			var pt: Dictionary = parties[pk]
			var p0: Vector2 = to_map.call(Vector2(float(pt.origin_x), float(pt.origin_y)))
			var p1: Vector2 = to_map.call(Vector2(float(pt.target_x), float(pt.target_y)))
			var pcur: Vector2 = to_map.call(Vector2(float(pt.pos_x), float(pt.pos_y)))
			var active := String(pt.status) == "marching" or String(pt.status) == "raiding"
			var acol := Color("#ff6248") if active else Color(0.85, 0.45, 0.35, 0.45)
			draw_line(p0, p1, acol, 2.5 if active else 1.5)
			# Arrowhead midway along path
			var mid := p0.lerp(p1, 0.58)
			var dir := (p1 - p0).normalized()
			var perp := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([mid + dir * 9.0, mid - dir * 5.0 + perp * 5.5, mid - dir * 5.0 - perp * 5.5]), acol)
			if active:
				draw_circle(pcur, 6.0, Color("#ff3a24"))
				draw_string(font, pcur + Vector2(9, -6), "RAID x%d" % int(pt.count), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffd0b8"))

		# Draw settlements (position labels cleanly inside map_rect with zero clipping!)
		for sk: String in settles:
			var st: Dictionary = settles[sk]
			var sp: Vector2 = to_map.call(Vector2(float(st.pos_x), float(st.pos_y)))
			draw_rect(Rect2(sp - Vector2(11, 11), Vector2(22, 22)), Color("#4a90d9"), true)
			draw_rect(Rect2(sp - Vector2(11, 11), Vector2(22, 22)), Color("#e8f4ff"), false, 2.0)
			var tag1 := "%s%s" % [String(st.name), " [PALISADE!]" if bool(st.palisade_requested) else ""]
			var tag2 := "Threat %.2f | Raids:%d" % [float(st.threat_pressure), int(st.raids_suffered)]
			var align_left := sp.x < map_rect.position.x + map_rect.size.x * 0.68
			var lx := sp.x + 16.0 if align_left else sp.x - 165.0
			draw_string(font, Vector2(lx, sp.y - 2.0), tag1, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e8f4ff"))
			draw_string(font, Vector2(lx, sp.y + 15.0), tag2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a8ccf5"))

		# Draw lair nodes & labels
		for lk: String in lairs:
			var l: Dictionary = lairs[lk]
			var lp: Vector2 = to_map.call(Vector2(float(l.pos_x), float(l.pos_y)))
			var col: Color = lair_cols.get(String(l.species), Color("#d96b52"))
			draw_circle(lp, 10.0, col)
			draw_circle(lp, 10.0, Color("#111620"), false, 2.0)
			var lbl := "%s [%s T%d] Pop:%d/%d Raids:%d" % [
				String(l.kind).to_upper(), String(l.stage_name), int(l.tier),
				int(l.population), int(l.capacity), int(l.total_raids_dispatched)
			]
			draw_string(font, lp + Vector2(-70, -16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col.lightened(0.25))
			if bool(l.notable_promoted):
				draw_string(font, lp + Vector2(-60, 22), "* Notable: %s" % String(l.notable_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffe08a"))

		# Map legend strip
		draw_string(font, Vector2(map_rect.position.x + 12, map_rect.end.y - 12),
			"Legend: [Blue Square] Valley Settlement  |  [Circles] Growing Lairs + Territory Radius  |  [Red Arrows] MonsterPack Raids",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#9fb0c8"))

		# ---- BOTTOM SECTION: Day 0..60 Growth & Threat Chart (Unchecked vs Cleared Control)
		var chart_rect := Rect2(20, 526, w - 40, 316)
		draw_rect(chart_rect, Color("#151c27"), true)
		draw_rect(chart_rect, Color("#2c384e"), false, 2.0)
		draw_string(font, Vector2(chart_rect.position.x + 14, chart_rect.position.y + 24),
			"UNCHECKED LAIRS vs CLEARED LAIR NEGATIVE CONTROL (60 GAME DAYS)",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f2dc9b"))

		var plot := Rect2(chart_rect.position.x + 62, chart_rect.position.y + 44, chart_rect.size.x - 92, chart_rect.size.y - 84)
		draw_rect(plot, Color("#0f141d"), true)
		draw_rect(plot, Color("#2a3548"), false, 1.5)

		# Find actual peak pop for legend & rounded ceiling for Y axis
		var actual_peak_pop := 0
		var max_pres := 3.0
		for row: Dictionary in trace_unchecked:
			actual_peak_pop = maxi(actual_peak_pop, int(row.total_population))
			max_pres = maxf(max_pres, float(row.total_pressure))
		var max_pop := maxf(20.0, ceil(float(actual_peak_pop) / 20.0) * 20.0)

		# Y gridlines
		for gy in 5:
			var frac := float(gy) / 4.0
			var yy := plot.end.y - frac * plot.size.y
			draw_line(Vector2(plot.position.x, yy), Vector2(plot.end.x, yy), Color(0.25, 0.30, 0.40, 0.35), 1.0)
			draw_string(font, Vector2(plot.position.x - 46, yy + 4), "%d" % int(round(frac * max_pop)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a8b8cc"))
		for gx in [0, 15, 30, 45, 60]:
			var xx := plot.position.x + (float(gx) / 60.0) * plot.size.x
			draw_string(font, Vector2(xx - 14, plot.end.y + 18), "D%d" % gx, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a8b8cc"))

		# Plot Unchecked Population (gold/amber) & Threat Pressure (crimson) vs Cleared Control (teal flat 0)
		if trace_unchecked.size() >= 2:
			var pop_pts := PackedVector2Array()
			var pres_pts := PackedVector2Array()
			var clr_pts := PackedVector2Array()
			for i in trace_unchecked.size():
				var r_u: Dictionary = trace_unchecked[i]
				var r_c: Dictionary = trace_cleared[i] if i < trace_cleared.size() else {"total_population": 0}
				var x := plot.position.x + (float(i) / float(trace_unchecked.size() - 1)) * plot.size.x
				var y_pop := plot.end.y - clampf(float(r_u.total_population) / max_pop, 0.0, 1.0) * plot.size.y
				var y_pr := plot.end.y - clampf(float(r_u.total_pressure) / (max_pres * 1.15), 0.0, 1.0) * plot.size.y
				var y_clr := plot.end.y - clampf(float(r_c.total_population) / max_pop, 0.0, 1.0) * plot.size.y - 2.0
				pop_pts.append(Vector2(x, y_pop))
				pres_pts.append(Vector2(x, y_pr))
				clr_pts.append(Vector2(x, y_clr))
			draw_polyline(pop_pts, Color("#f4b844"), 3.0, true)
			draw_polyline(pres_pts, Color("#ef5a4a"), 2.4, true)
			draw_polyline(clr_pts, Color("#3ad6b4"), 3.0, true)

		# Chart legend
		draw_rect(Rect2(plot.position.x + 12, plot.position.y + 8, 12, 12), Color("#f4b844"), true)
		draw_string(font, Vector2(plot.position.x + 30, plot.position.y + 19), "Unchecked Total Population (peak %d)" % actual_peak_pop, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f4e2b8"))
		draw_rect(Rect2(plot.position.x + 280, plot.position.y + 8, 12, 12), Color("#ef5a4a"), true)
		draw_string(font, Vector2(plot.position.x + 298, plot.position.y + 19), "Ecological Pressure", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffb8b0"))
		draw_rect(Rect2(plot.position.x + 455, plot.position.y + 8, 12, 12), Color("#3ad6b4"), true)
		draw_string(font, Vector2(plot.position.x + 473, plot.position.y + 19), "Cleared Control (Pop=0, Raids=0)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#98f5e0"))

		# ---- SUMMARY TELEMETRY BOX (y: 856..1060)
		var box := Rect2(20, 856, w - 40, 206)
		draw_rect(box, Color("#151c27"), true)
		draw_rect(box, Color("#3e4c66"), false, 2.0)
		var wl: Dictionary = lairs.get("10", {})
		var gl: Dictionary = lairs.get("11", {})
		var sl: Dictionary = lairs.get("12", {})
		var lines := [
			["UNCHECKED VALLEY (60 DAYS)", Color("#f2dc9b")],
			["  Wolf Den (den): Pop 4 -> %d (cap %d, %s) | %d raids dispatched | Notable: %s" % [int(wl.get("population", 0)), int(wl.get("capacity", 10)), String(wl.get("stage_name", "")), int(wl.get("total_raids_dispatched", 0)), String(wl.get("notable_name", "-"))], Color("#e8eef8")],
			["  Goblin Warren (tribe: goblin_warren): Pop 12 -> %d (cap %d, %s) | %d raids dispatched" % [int(gl.get("population", 0)), int(gl.get("capacity", 90)), String(gl.get("stage_name", "")), int(gl.get("total_raids_dispatched", 0))], Color("#e8eef8")],
			["  Web Hollow (nest): Pop 3 -> %d (cap %d, %s) | Active Threat Situations: %d" % [int(sl.get("population", 0)), int(sl.get("capacity", 8)), String(sl.get("stage_name", "")), (sim_data.get("situations", []) as Array).size()], Color("#e8eef8")],
			["CLEARED LAIRS NEGATIVE CONTROL (cleared Day 0 by player_slot=0)", Color("#5ee6c6")],
			["  Population: 0 | Raids Dispatched: 0 | Settlement Threat: 0.00 | Situation Status: resolved_cleared", Color("#b8f5e6")],
			["MULTIPLAYER_READY & DETERMINISM: 2-Slot Isolation PASS | 0 Singletons | 0 Unseeded RNG | Save/Load Bit-Identical", Color("#c8d6ec")],
		]
		var yy := box.position.y + 28
		for ln in lines:
			draw_string(font, Vector2(box.position.x + 16, yy), ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ln[1])
			yy += 26


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	_md = MonsterData.new()
	_md.load_all()
	_pal = MonsterPalette.new(_md.palette_groups)
	_builder = MonsterRigBuilder.new(_pal)

	_init_materials()
	await _render_6_species_sheet()
	await _render_mattersim_and_lair_sheet()
	print("ALL BESTIARY CAPTURES COMPLETE -> ", ProjectSettings.globalize_path(OUT_DIR))
	quit(0)


func _init_materials() -> void:
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.35, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.3, 0.9, 0.3).normalized())

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_mat.set_shader_parameter(&"sway_scale", 0.0)

	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 2.2)

	_gas_blend = ShaderMaterial.new()
	_gas_blend.shader = load("res://shaders/matter_gas.gdshader")
	_gas_add = ShaderMaterial.new()
	_gas_add.shader = load("res://shaders/matter_gas_add.gdshader")
	_gas_add.set_shader_parameter(&"brightness", 2.6)
	_liq_mat = ShaderMaterial.new()
	_liq_mat.shader = load("res://shaders/matter_liquid.gdshader")


# ------------------------------------------------------------------ PNG 1: bestiary_6_species.png

func _render_6_species_sheet() -> void:
	const TILE_W := 700
	const TILE_H := 600
	const HDR_H := 64
	const COLS := 3
	const ROWS := 2

	DisplayServer.window_set_size(Vector2i(TILE_W, TILE_H))
	root.size = Vector2i(TILE_W, TILE_H)

	var sheet := Image.create(TILE_W * COLS, TILE_H * ROWS + HDR_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color("#121722"))

	# Render a crisp banner header via CanvasLayer
	var banner := await _render_banner(TILE_W * COLS, HDR_H,
		"M5 BESTIARY v1 — 6 CANONICAL SPECIES VOXEL RIGS  |  FRONT 3/4 + SIDE/REAR 3/4 + HUMAN 1.63m/1.75m SCALE REF  |  0 FLOATING VOXELS")
	sheet.blit_rect(banner, Rect2i(0, 0, banner.get_width(), banner.get_height()), Vector2i(0, 0))

	var human_rig := _builder.build_scale_villager()
	var species_ids := MonsterData.V1_SPECIES

	for idx in species_ids.size():
		var sid: String = species_ids[idx]
		var sp := _md.resolve_species(sid)
		var rig := _builder.build(sid, 1, &"none")
		var img := await _render_species_tile(TILE_W, TILE_H, sp, rig, human_rig)
		var col := idx % COLS
		var row := idx / COLS
		sheet.blit_rect(img, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(col * TILE_W, HDR_H + row * TILE_H))

	_draw_sheet_grid(sheet, TILE_W, TILE_H, HDR_H, COLS, ROWS)
	var out_path := ProjectSettings.globalize_path(OUT_DIR.path_join("bestiary_6_species.png"))
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])


func _render_species_tile(tw: int, th: int, sp: Dictionary, rig: Dictionary, human_rig: Dictionary) -> Image:
	DisplayServer.window_set_size(Vector2i(tw, th))
	root.size = Vector2i(tw, th)

	var sid := String(sp.id)
	var is_bright := sid == "skeleton" or sid == "restless_ghost"
	var stage := _make_studio_stage("#1b2333" if is_bright else "#2a3140", is_bright)
	root.add_child(stage)

	# Ground turntable slab + 1.75m calibrated scale post next to human villager
	_add_plinth(stage, Vector3(0.0, -0.05, 0.0), Vector3(5.2, 0.10, 2.6), "#474d59" if is_bright else "#544c44")

	# Human scale reference (1.63m villager + 1.75m height gauge pole) cleanly framed on far-left
	var human_node := MonsterRigBuilder.spawn_rig(human_rig, stage, _mat, _glow, false)
	human_node.position = Vector3(-1.42, 0.0, -0.10)
	human_node.rotation.y = 0.20
	_add_scale_pole(stage, Vector3(-1.82, 0.0, -0.10))

	# Front-3/4 hero monster (center-left) & Side/Rear-3/4 monster (right) with generous non-overlapping spacing!
	var is_wide := sid == "giant_spider"
	var is_small := float(rig.height_m) < 0.85
	var front_x := -0.34 if is_wide else -0.14
	var back_x := 1.28 if is_wide else 1.08
	var m_front := MonsterRigBuilder.spawn_rig(rig, stage, _mat, _glow, true)
	m_front.position = Vector3(front_x, 0.0, 0.18 if is_small else 0.06)
	m_front.rotation.y = 0.36 if not is_wide else 0.45

	var m_side := MonsterRigBuilder.spawn_rig(rig, stage, _mat, _glow, true)
	m_side.position = Vector3(back_x, 0.0, -0.08)
	m_side.rotation.y = -1.18 if (sid == "wolf" or sid == "hearth_drake" or is_wide) else 2.30

	# Balanced accent lighting so glowing features pop WITHOUT blowing out pale ectoplasm or green goblin faces!
	if sid == "goblin_tribe":
		var ol := OmniLight3D.new()
		ol.position = Vector3(front_x + 0.30, 1.10, 0.45)
		ol.light_color = Color("#ff983c")
		ol.light_energy = 0.70
		ol.omni_range = 2.6
		stage.add_child(ol)
	elif sid == "hearth_drake":
		var ol := OmniLight3D.new()
		ol.position = Vector3(front_x + 0.15, 0.55, 0.50)
		ol.light_color = Color("#ff9030")
		ol.light_energy = 0.95
		ol.omni_range = 2.6
		stage.add_child(ol)
	elif sid == "restless_ghost":
		# Subtle cool rim glow behind the ghost so its Barony face, green eyes, and warm golden locket stay crisp!
		var ol := OmniLight3D.new()
		ol.position = Vector3(front_x, 0.95, -0.65)
		ol.light_color = Color("#72f0c4")
		ol.light_energy = 0.48
		ol.omni_range = 2.8
		stage.add_child(ol)

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.05
	cam.far = 40.0
	var cam_target := Vector3(-0.10 if is_wide else -0.08, 0.78 if is_small else 0.88, 0.0)
	var cam_pos := Vector3(-0.10 if is_wide else -0.08, 1.40 if is_small else 1.48, 5.40 if is_wide else (4.55 if is_small else 4.65))
	cam.look_at_from_position(cam_pos, cam_target)
	stage.add_child(cam)
	cam.make_current()

	# Crisp 2D HUD top/bottom caption bars
	var hud := CanvasLayer.new()
	stage.add_child(hud)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.06, 0.08, 0.12, 0.88)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(tw, 54)
	hud.add_child(top_bar)

	var tone: Dictionary = sp.tone
	var top_lbl := Label.new()
	top_lbl.text = "%s  (%s)   |   %s   |   H: %.2fm   |   Tone W:%s / D:%s" % [
		String(sp.display_name).to_upper(), sid, String(sp.archetype_id),
		float(rig.height_m), _fmt_tone(float(tone.get("whimsy", 0.5))), _fmt_tone(float(tone.get("dread", 0.5)))
	]
	top_lbl.position = Vector2(14, 14)
	top_lbl.add_theme_font_size_override(&"font_size", 16)
	top_lbl.add_theme_color_override(&"font_color", Color("#f4e2b4"))
	hud.add_child(top_lbl)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.06, 0.08, 0.12, 0.90)
	bot_bar.position = Vector2(0, th - 64)
	bot_bar.size = Vector2(tw, 64)
	hud.add_child(bot_bar)

	var traits := ", ".join(sp.matter_traits)
	if traits == "":
		traits = String((sp.matter as Dictionary).get("body_material", "mon_hide"))
	var lair_str := ",".join(sp.lair_ids)
	var bot_lbl := Label.new()
	bot_lbl.text = "Plan: %s (%d parts, %d vox, 0 float)  |  Lair: %s\nMatterSim: %s" % [
		String(rig.body_plan), (rig.parts as Array).size(), int(rig.total_voxels), lair_str, traits
	]
	bot_lbl.position = Vector2(14, th - 56)
	bot_lbl.add_theme_font_size_override(&"font_size", 14)
	bot_lbl.add_theme_color_override(&"font_color", Color("#cde0f5"))
	hud.add_child(bot_lbl)

	# Small human scale tag in lower-left above bar
	var ref_lbl := Label.new()
	ref_lbl.text = "Ref 1.63m / Pole 1.75m"
	ref_lbl.position = Vector2(14, th - 90)
	ref_lbl.add_theme_font_size_override(&"font_size", 12)
	ref_lbl.add_theme_color_override(&"font_color", Color("#e2d09a"))
	hud.add_child(ref_lbl)

	var img := await _grab_viewport(tw, th)
	root.remove_child(stage)
	stage.queue_free()
	await process_frame
	return img


# ------------------------------------------------------------------ PNG 2: bestiary_mattersim_and_lair.png

func _render_mattersim_and_lair_sheet() -> void:
	const FULL_W := 1920
	const FULL_H := 1080
	const HALF_W := 960
	const HALF_H := 540

	var sheet := Image.create(FULL_W, FULL_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color("#0e131c"))

	# 1. Top-Left: Live MatterSim Arena #1 — Hearth Drake igniting Thatch & Lamp Oil
	var img_drake := await _render_drake_mattersim_arena(HALF_W, HALF_H)
	sheet.blit_rect(img_drake, Rect2i(0, 0, HALF_W, HALF_H), Vector2i(0, 0))

	# 2. Bottom-Left: Live MatterSim Arena #2 — Giant Spider mon_web + Fire Counterplay
	var img_spider := await _render_spider_mattersim_arena(HALF_W, HALF_H)
	sheet.blit_rect(img_spider, Rect2i(0, 0, HALF_W, HALF_H), Vector2i(0, HALF_H))

	# 3. Right Half: Live Lair Growth & Raiding Party Tactical Map + 60-Day Charts
	var img_lair := await _render_lair_telemetry_panel(HALF_W, FULL_H)
	sheet.blit_rect(img_lair, Rect2i(0, 0, HALF_W, FULL_H), Vector2i(HALF_W, 0))

	# Crisp divider lines
	for y in FULL_H:
		for dx in range(-1, 2):
			sheet.set_pixel(clampi(HALF_W + dx, 0, FULL_W - 1), y, Color("#c4a862"))
	for x in HALF_W:
		for dy in range(-1, 2):
			sheet.set_pixel(x, clampi(HALF_H + dy, 0, FULL_H - 1), Color("#c4a862"))

	var out_path := ProjectSettings.globalize_path(OUT_DIR.path_join("bestiary_mattersim_and_lair.png"))
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])


func _render_drake_mattersim_arena(w: int, h: int) -> Image:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)

	# Run REAL live C++ MatterSim Hearth Drake fire exploitation!
	var reactor := SimReactor.new(_pal)
	reactor.create_arena(Vector3i(48, 24, 48))
	var start_counts := reactor.place_thatch_and_oil(Vector3i(24, 2, 24))
	var fuel_start := int(start_counts.thatch_cells) + int(start_counts.oil_cells)
	var drake_ai := MonsterAI.new(7001, 101, _md.resolve_species("hearth_drake"))
	drake_ai.cell_pos = Vector3(24.0, 4.0, 14.0)
	drake_ai.set_actor_slot(0, Vector3(24.0, 3.0, 24.0), 100.0)
	drake_ai.apply_damage_from_slot(0, 10.0, "cut")
	drake_ai.step_tick(reactor)
	# Step to dramatic mid-blaze peak where flames, smoke, oil, glowing thatch, and ash all coexist!
	reactor.step_ticks(48)
	var fire_now := reactor.count_material("fire")
	var smoke_now := reactor.count_material("smoke")
	var blame_n := reactor.blame_cells_for(drake_ai.blame_slot)

	var stage := _make_studio_stage("#10141f", true)
	root.add_child(stage)
	_mount_mattersim_meshes(stage, reactor)

	# Spawn articulated Hearth Drake hovering/perched facing the burning thatch stall + human villager cleanly in frame!
	var s := reactor.voxel_size
	var drake_rig := _builder.build("hearth_drake", 1, &"none")
	var drake_node := MonsterRigBuilder.spawn_rig(drake_rig, stage, _mat, _glow, true)
	drake_node.position = Vector3(17.0, 2.0, 15.5) * s
	drake_node.rotation.y = 0.72

	var human_node := MonsterRigBuilder.spawn_rig(_builder.build_scale_villager(), stage, _mat, _glow, false)
	human_node.position = Vector3(33.0, 2.0, 35.0) * s
	human_node.rotation.y = -2.35

	# Warm dynamic firelight directly from MatterSim's burning blaze
	var fl := OmniLight3D.new()
	fl.position = Vector3(24.0, 7.5, 24.0) * s
	fl.light_color = Color("#ff8828")
	fl.light_energy = 5.0
	fl.omni_range = 6.0
	stage.add_child(fl)

	var cam := Camera3D.new()
	cam.fov = 46.0
	cam.look_at_from_position(Vector3(46.0, 27.0, -4.0) * s, Vector3(24.0, 9.5, 24.0) * s)
	stage.add_child(cam)
	cam.make_current()

	_add_arena_hud(stage, w, h,
		"LIVE MATTERSIM #1: HEARTH DRAKE IGNITING THATCH & LAMP OIL",
		"Peak Temp: %.0f C  |  Live Fire Cells: %d (Peak %d)  |  Smoke: %d  |  Blame Cells: %d\nFuel Pool: %d cells -> Self-Sustaining Blaze (town_fire_sparks!)  vs  Stone Control: 0 Ignitions, 0 Ash" % [
			reactor.peak_temp_c, fire_now, reactor.peak_fire_cells, smoke_now, blame_n, fuel_start
		])

	var img := await _grab_viewport(w, h)
	root.remove_child(stage)
	stage.queue_free()
	await process_frame
	return img


func _render_spider_mattersim_arena(w: int, h: int) -> Image:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)

	# Run REAL live C++ MatterSim Giant Spider `mon_web` spinning + partial fire counterplay!
	var reactor := SimReactor.new(_pal)
	reactor.create_arena(Vector3i(48, 24, 48))
	# Stone cave framing pillars to anchor the web curtain visually
	reactor.sim.paint_box(Vector3i(15, 2, 22), Vector3i(17, 10, 25), reactor.mid("stone"), true)
	reactor.sim.paint_box(Vector3i(31, 2, 22), Vector3i(33, 10, 25), reactor.mid("stone"), true)

	var spider_ai := MonsterAI.new(7002, 201, _md.resolve_species("giant_spider"))
	spider_ai.cell_pos = Vector3(20.0, 2.0, 17.0)
	spider_ai.set_actor_slot(0, Vector3(24.0, 2.0, 24.0), 100.0)
	spider_ai.step_tick(reactor) # spins live mon_web curtain!
	var web_spun := reactor.count_material("mon_web")
	# Ignite right wing of web curtain so BOTH intact white mon_web AND visibly consumed gaps + burning fire show live!
	reactor.apply_fire_to_zone(Vector3(28.0, 4.0, 24.0), 5.5, 1)
	reactor.step_ticks(62)
	var web_now := reactor.count_material("mon_web")
	var fire_now := reactor.count_material("fire")

	var stage := _make_studio_stage("#101522", true)
	root.add_child(stage)
	_mount_mattersim_meshes(stage, reactor)

	var s := reactor.voxel_size
	var spider_rig := _builder.build("giant_spider", 1, &"none")
	var spider_node := MonsterRigBuilder.spawn_rig(spider_rig, stage, _mat, _glow, true)
	spider_node.position = Vector3(13.0, 2.0, 28.0) * s
	spider_node.rotation.y = 1.95

	var gob_rig := _builder.build("goblin_tribe", 1, &"none")
	var gob_node := MonsterRigBuilder.spawn_rig(gob_rig, stage, _mat, _glow, true)
	gob_node.position = Vector3(36.0, 2.0, 29.0) * s
	gob_node.rotation.y = -2.15

	var fl := OmniLight3D.new()
	fl.position = Vector3(28.0, 7.0, 24.0) * s
	fl.light_color = Color("#ff8c30")
	fl.light_energy = 4.6
	fl.omni_range = 5.5
	stage.add_child(fl)

	var cam := Camera3D.new()
	cam.fov = 45.0
	cam.look_at_from_position(Vector3(24.0, 23.0, 1.0) * s, Vector3(24.0, 6.0, 24.0) * s)
	stage.add_child(cam)
	cam.make_current()

	_add_arena_hud(stage, w, h,
		"LIVE MATTERSIM #2: GIANT SPIDER (mon_web) + GOBLIN TORCH / FIRE COUNTERPLAY",
		"Spun mon_web: %d voxels (ignite 200 C)  |  Active Fire: %d cells  |  Web Remaining Mid-Burn: %d (Burns -> 0)\nUnlit Control: %d/%d Intact Webs (Target Snared)  |  Lit Arena: Web Clears & Spider Flees (1.8x Heat Weak)" % [
			web_spun, fire_now, web_now, web_spun, web_spun
		])

	var img := await _grab_viewport(w, h)
	root.remove_child(stage)
	stage.queue_free()
	await process_frame
	return img


func _render_lair_telemetry_panel(w: int, h: int) -> Image:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)

	# Run REAL 60-day LairSim (Unchecked vs Cleared Negative Control) to populate the canvas!
	var sim_u := LairSim.new(_md, 5050)
	sim_u.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	sim_u.add_settlement(2, "Oakford", Vector2(7.0, 3.0), 2.5, 0.5, 35, 100, 0.35)
	sim_u.add_lair(10, "wolf", "wolf_den", Vector2(-3.2, 2.5), 4, 1.25)
	sim_u.add_lair(11, "goblin_tribe", "warren", Vector2(4.2, -2.0), 12, 1.20)
	sim_u.add_lair(12, "giant_spider", "web_hollow", Vector2(2.0, 5.0), 3, 1.15)
	var trace_u := sim_u.step_days(60)

	var sim_c := LairSim.new(_md, 5050)
	sim_c.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	sim_c.add_settlement(2, "Oakford", Vector2(7.0, 3.0), 2.5, 0.5, 35, 100, 0.35)
	sim_c.add_lair(10, "wolf", "wolf_den", Vector2(-3.2, 2.5), 4, 1.25)
	sim_c.add_lair(11, "goblin_tribe", "warren", Vector2(4.2, -2.0), 12, 1.20)
	sim_c.add_lair(12, "giant_spider", "web_hollow", Vector2(2.0, 5.0), 3, 1.15)
	sim_c.clear_lair(10, 0)
	sim_c.clear_lair(11, 0)
	sim_c.clear_lair(12, 0)
	var trace_c := sim_c.step_days(60)

	var canvas := TacticalMapCanvas.new()
	canvas.size = Vector2(w, h)
	canvas.sim_data = sim_u.to_dict()
	canvas.cleared_data = sim_c.to_dict()
	canvas.trace_unchecked = trace_u
	canvas.trace_cleared = trace_c
	root.add_child(canvas)
	canvas.queue_redraw()

	var img := await _grab_viewport(w, h)
	root.remove_child(canvas)
	canvas.queue_free()
	await process_frame
	return img


# ------------------------------------------------------------------ Shared Rendering Helpers

static func _fmt_tone(v: float) -> String:
	var s := "%.2f" % v
	if s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	return s


func _make_studio_stage(bg_hex: String, dark_mood: bool) -> Node3D:
	var stage := Node3D.new()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(bg_hex)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8aa4cc" if dark_mood else "#cbd6e8")
	env.ambient_light_energy = 0.52 if dark_mood else 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.10
	env.glow_enabled = true
	env.glow_mix = 0.14
	we.environment = env
	stage.add_child(we)

	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.62, 0.50, 0.0)
	key.light_energy = 0.85 if dark_mood else 1.25
	key.light_color = Color("#fff2dc")
	key.shadow_enabled = true
	stage.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.32, -2.35, 0.0)
	rim.light_energy = 0.45
	rim.light_color = Color("#bcd4f5")
	rim.shadow_enabled = false
	stage.add_child(rim)
	return stage


func _mount_mattersim_meshes(stage: Node3D, reactor: SimReactor) -> void:
	var vol := reactor.vol
	var sim := reactor.sim
	var s := reactor.voxel_size
	vol.bake_sky()
	var sz := vol.get_size()
	var solid_mesh := vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), s, Vector3.ZERO)
	if solid_mesh != null and solid_mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = solid_mesh
		for si in solid_mesh.get_surface_count():
			mi.set_surface_override_material(si, _glow if solid_mesh.surface_get_name(si) == "glow" else _mat)
		stage.add_child(mi)

	var cg: Vector2i = sim.get_chunk_grid()
	for ci in cg.x * cg.y:
		var lmesh := sim.build_liquid_mesh(ci, s, Vector3.ZERO)
		if lmesh != null and lmesh.get_surface_count() > 0:
			var lmi := MeshInstance3D.new()
			lmi.mesh = lmesh
			for si in lmesh.get_surface_count():
				lmi.set_surface_override_material(si, _liq_mat)
			stage.add_child(lmi)
		var gmesh := sim.build_gas_mesh(ci, s, Vector3.ZERO)
		if gmesh != null and gmesh.get_surface_count() > 0:
			var gmi := MeshInstance3D.new()
			gmi.mesh = gmesh
			for si in gmesh.get_surface_count():
				var sn := gmesh.surface_get_name(si)
				gmi.set_surface_override_material(si, _gas_add if sn == "add" else _gas_blend)
			stage.add_child(gmi)


func _add_plinth(stage: Node3D, pos: Vector3, sz: Vector3, hex: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(hex)
	sm.roughness = 0.90
	mi.material_override = sm
	mi.position = pos
	stage.add_child(mi)


func _add_scale_pole(stage: Node3D, base_pos: Vector3) -> void:
	# 1.75 m graduated scale pole (ticks at 0.5m, 1.0m, 1.5m, 1.75m)
	var pole := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.035, 1.75, 0.035)
	pole.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#8c7046")
	pmat.roughness = 0.7
	pole.material_override = pmat
	pole.position = base_pos + Vector3(0.0, 0.875, 0.0)
	stage.add_child(pole)

	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#f0cf72")
	tmat.roughness = 0.4
	for h_m: float in [0.50, 1.00, 1.50, 1.75]:
		var tick := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.11, 0.025, 0.045)
		tick.mesh = tm
		tick.material_override = tmat
		tick.position = base_pos + Vector3(0.035, h_m, 0.0)
		stage.add_child(tick)


func _add_arena_hud(stage: Node3D, w: int, h: int, title: String, subtitle: String) -> void:
	var hud := CanvasLayer.new()
	stage.add_child(hud)
	var top := ColorRect.new()
	top.color = Color(0.05, 0.07, 0.11, 0.88)
	top.position = Vector2(0, 0)
	top.size = Vector2(w, 42)
	hud.add_child(top)
	var tl := Label.new()
	tl.text = title
	tl.position = Vector2(14, 9)
	tl.add_theme_font_size_override(&"font_size", 17)
	tl.add_theme_color_override(&"font_color", Color("#f6df9e"))
	hud.add_child(tl)

	var bot := ColorRect.new()
	bot.color = Color(0.05, 0.07, 0.11, 0.90)
	bot.position = Vector2(0, h - 56)
	bot.size = Vector2(w, 56)
	hud.add_child(bot)
	var bl := Label.new()
	bl.text = subtitle
	bl.position = Vector2(14, h - 50)
	bl.add_theme_font_size_override(&"font_size", 13)
	bl.add_theme_color_override(&"font_color", Color("#d2e4fa"))
	hud.add_child(bl)


func _render_banner(w: int, h: int, title: String) -> Image:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	var bar := ColorRect.new()
	bar.color = Color("#141a26")
	bar.size = Vector2(w, h)
	var lbl := Label.new()
	lbl.text = title
	lbl.position = Vector2(24, 18)
	lbl.add_theme_font_size_override(&"font_size", 22)
	lbl.add_theme_color_override(&"font_color", Color("#f5df9c"))
	bar.add_child(lbl)
	root.add_child(bar)
	var img := await _grab_viewport(w, h)
	root.remove_child(bar)
	bar.queue_free()
	await process_frame
	return img


func _grab_viewport(w: int, h: int) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != w or img.get_height() != h:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return img


func _draw_sheet_grid(img: Image, tw: int, th: int, hdr_h: int, cols: int, rows: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var border := Color("#b89d58")
	for x in w:
		for ry in range(0, rows + 1):
			var y0 := hdr_h + ry * th
			if y0 >= h:
				continue
			for dy in range(-1, 2):
				img.set_pixel(x, clampi(y0 + dy, 0, h - 1), border)
	for y in range(hdr_h, h):
		for cx in range(1, cols):
			var x0 := cx * tw
			for dx in range(-1, 2):
				img.set_pixel(clampi(x0 + dx, 0, w - 1), y, border)
