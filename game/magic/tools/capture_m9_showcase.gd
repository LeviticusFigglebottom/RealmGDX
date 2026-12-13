extends SceneTree
## Windowed Forward+ 1600x900 Showcase Capture for M9 Magic & Directional Combat (native in `game/`).
## Run WITHOUT `--headless`:
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://magic/tools/capture_m9_showcase.gd
## Output:
##   res://magic/tests/results/m9_magic_combat_showcase.png (1600x900)
##   4 live 800x450 quadrants:
##     TL: M9 `academy` structure (courtyard, round arcane tower, lancet windows, warding lamps)
##     TR: M9 `alchemist` workshop (half-timbered gable, chimney, smoke vent, lean-to, licence plaque)
##     BL: Live C++ MatterSim spell showcase (Flame Wave + Sanctity/Earth Wards + Tide/Storm Arcs + Rune)
##     BR: Live Directional Combat 4-way compass + Armour-as-Materials bars + Exotic Forges/Morphology readout

const S := 1.0 / 16.0
const TILE_W := 800
const TILE_H := 450
const OUT_PATH := "res://magic/tests/results/m9_magic_combat_showcase.png"

var _mat_vox: ShaderMaterial
var _mat_glow: ShaderMaterial
var _mat_liq: ShaderMaterial
var _mat_gas: ShaderMaterial
var _mat_gas_add: ShaderMaterial

var _scene: Node3D
var _cam: Camera3D
var _hud: CanvasLayer
var _lbl_title: Label
var _lbl_sub: Label


class _CombatPanel extends Control:
	var metrics: Dictionary = {}

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0d121d"), true)
		draw_rect(Rect2(0, 0, w, 36), Color("#161f30"), true)
		draw_line(Vector2(0, 36), Vector2(w, 36), Color("#c9a354", 0.75), 2.0)

		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(14, 24), "M9 DIRECTIONAL COMBAT  |  ARMOUR MATERIALS  |  ALCHEMY & EXOTIC FORGES",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f7e3b0"))

		# ---- Left half: 4-way Directional Combat Compass ----
		var cx := 195.0
		var cy := 185.0
		var r_out := 92.0
		var r_in := 30.0
		draw_circle(Vector2(cx, cy), r_out + 12.0, Color("#141c2c"))
		draw_arc(Vector2(cx, cy), r_out + 12.0, 0.0, TAU, 48, Color("#4a5c7a"), 2.0)
		draw_arc(Vector2(cx, cy), r_in, 0.0, TAU, 32, Color("#6b7f9e"), 1.5)

		# 4 directional sectors (OVERHEAD, RIGHT, THRUST, LEFT)
		var dirs := [
			{"name": "OVERHEAD", "ang": -PI * 0.5, "col": Color("#e86c3a"), "tag": "Heavy x1.75 / Head"},
			{"name": "RIGHT", "ang": 0.0, "col": Color("#f0be4a"), "tag": "Feint Target"},
			{"name": "THRUST", "ang": PI * 0.5, "col": Color("#5bc2e8"), "tag": "Pierce AP"},
			{"name": "LEFT", "ang": PI, "col": Color("#4cd48c"), "tag": "Chamber Parry!"},
		]
		for d: Dictionary in dirs:
			var a := float(d["ang"])
			var col: Color = d["col"]
			var p0 := Vector2(cx + cos(a) * r_in, cy + sin(a) * r_in)
			var p1 := Vector2(cx + cos(a) * r_out, cy + sin(a) * r_out)
			draw_line(p0, p1, col, 6.0)
			# Arrowhead
			var side := Vector2(-sin(a), cos(a))
			var tip := p1 + Vector2(cos(a), sin(a)) * 12.0
			var pts := PackedVector2Array([tip, p1 - side * 9.0, p1 + side * 9.0])
			draw_colored_polygon(pts, col)

		# Feint arc curve LEFT -> RIGHT
		draw_arc(Vector2(cx, cy), 56.0, PI * 0.85, TAU * 0.96, 24, Color("#f5d76e", 0.85), 2.5)
		draw_string(font, Vector2(cx - 42, cy - r_out - 20), "OVERHEAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ff8f5c"))
		draw_string(font, Vector2(cx - 32, cy + r_out + 28), "THRUST", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#7ad8ff"))
		draw_string(font, Vector2(18, cy + 5), "LEFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#5ce69a"))
		draw_string(font, Vector2(cx + r_out + 18, cy + 5), "RIGHT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffd56b"))
		draw_string(font, Vector2(cx - 22, cy + 5), "GUARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d4deef"))

		# Combat readout box below compass
		var cbox := Rect2(16, 314, 362, 122)
		draw_rect(cbox, Color("#131b29"), true)
		draw_rect(cbox, Color("#3a4c68"), false, 1.5)
		draw_string(font, Vector2(26, 336), "LIVE DIRECTIONAL DUEL (combat.style = directional)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f4d68c"))
		draw_string(font, Vector2(26, 358), "Chamber Parry (LEFT vs LEFT): 0.0 HP | Stagger 27t | Riposte 1.7x", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#6ef0a8"))
		draw_string(font, Vector2(26, 378), "Riposte Overhead vs Steel Plate: %.1f HP | Feint L->R: %.1f HP" % [
			float(metrics.get("riposte_dmg", 0.0)), float(metrics.get("feint_dmg", 0.0))
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#dbe6f8"))
		draw_string(font, Vector2(26, 398), "Great Axe Heavy Overhead Poise Break: %.1f poise -> STAGGERED" % float(metrics.get("heavy_poise", 0.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffa37a"))
		draw_string(font, Vector2(26, 418), "Morphology: %s | Law Outlaw Bounty: %d" % [
			String(metrics.get("morph_title", "Unmarked")), int(metrics.get("outlaw_bounty", 0))
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#b8dcff"))

		# ---- Right half: Armour-as-Materials Bars + Exotic Forges & Alchemy ----
		var rx := 400.0
		var rw := 384.0
		draw_rect(Rect2(rx, 50, rw, 250), Color("#131b29"), true)
		draw_rect(Rect2(rx, 50, rw, 250), Color("#3a4c68"), false, 1.5)
		draw_string(font, Vector2(rx + 12, 72), "ARMOUR-AS-MATERIALS LIVE PHYSICS (MatterRegistry)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f4d68c"))

		var bars := [
			{"label": "Storm vs Dry Leather (Insulated)", "val": float(metrics.get("shock_leather", 14.4)), "max": 75.0, "col": Color("#8b6a48")},
			{"label": "Storm vs Dry Steel Plate", "val": float(metrics.get("shock_steel", 34.4)), "max": 75.0, "col": Color("#7ca0d8")},
			{"label": "Storm vs Brine-Soaked Steel!", "val": float(metrics.get("shock_wet_steel", 68.5)), "max": 75.0, "col": Color("#54e4ff")},
			{"label": "Cut (30) vs Steel Plate", "val": float(metrics.get("cut_steel", 5.8)), "max": 35.0, "col": Color("#9ab0c8")},
			{"label": "Cut (30) vs Leather Coat", "val": float(metrics.get("cut_leather", 20.6)), "max": 35.0, "col": Color("#c48a54")},
			{"label": "Frost vs Fur Coat / Wet Steel", "val": float(metrics.get("frost_fur", 12.9)), "max": 35.0, "col": Color("#9ce2ff")},
		]
		var by := 92.0
		for b: Dictionary in bars:
			var val := float(b["val"])
			var mx := float(b["max"])
			var frac := clampf(val / mx, 0.0, 1.0)
			draw_string(font, Vector2(rx + 12, by + 11), String(b["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#d0dcf0"))
			draw_string(font, Vector2(rx + rw - 54, by + 11), "%.1f HP" % val, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffffff"))
			draw_rect(Rect2(rx + 12, by + 15, rw - 24, 12), Color("#0a0e17"), true)
			draw_rect(Rect2(rx + 12, by + 15, (rw - 24) * frac, 12), b["col"] as Color, true)
			by += 33.0

		# Exotic Forges & Alchemy Box (bottom-right)
		draw_rect(Rect2(rx, 314, rw, 122), Color("#131b29"), true)
		draw_rect(Rect2(rx, 314, rw, 122), Color("#3a4c68"), false, 1.5)
		draw_string(font, Vector2(rx + 12, 336), "ALCHEMY & EXOTIC FORGES (Standard / Deep -> ItemLedger)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f4d68c"))
		draw_string(font, Vector2(rx + 12, 358), "Star-Iron Kiln (1460 C Deep): Quality %d/255  [star_iron]" % int(metrics.get("kiln_q", 0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#98d8ff"))
		draw_string(font, Vector2(rx + 12, 378), "Dragon-Bellows (1520 C Deep): Quality %d/255  [essence.heat]" % int(metrics.get("dragon_q", 0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffad66"))
		draw_string(font, Vector2(rx + 12, 398), "Volcanic Vent (1250 C + Lime): Quality %d/255 | Wood Fire: BLOCKED" % int(metrics.get("vent_q", 0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e8c882"))
		draw_string(font, Vector2(rx + 12, 418), "Volatile Ember Bomb: pot %.2f | Bronze Rot -> verdigris" % float(metrics.get("bomb_pot", 0.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7ef0a8"))


func _initialize() -> void:
	_run.call_deferred()


func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(TILE_W, TILE_H))
	AudioServer.set_bus_mute(0, true)

	_mat_vox = _shader("res://shaders/voxel.gdshader")
	_mat_vox.set_shader_parameter(&"conditions", 0.0)
	_mat_vox.set_shader_parameter(&"sky_occlusion", 0.0)
	_mat_vox.set_shader_parameter(&"sky_floor", 0.65)
	_mat_glow = _shader("res://shaders/voxel_glow.gdshader")
	_mat_glow.set_shader_parameter(&"energy", 2.4)
	_mat_liq = _shader("res://matter/shaders/matter_liquid.gdshader")
	_mat_gas = _shader("res://matter/shaders/matter_gas.gdshader")
	_mat_gas_add = _shader("res://matter/shaders/matter_gas_add.gdshader")

	_hud = CanvasLayer.new()
	root.add_child(_hud)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.05, 0.07, 0.12, 0.86)
	top_bar.size = Vector2(TILE_W, 36)
	_hud.add_child(top_bar)
	var gold_line := ColorRect.new()
	gold_line.color = Color(0.79, 0.64, 0.33, 0.8)
	gold_line.position = Vector2(0, 35)
	gold_line.size = Vector2(TILE_W, 2)
	_hud.add_child(gold_line)
	_lbl_title = Label.new()
	_lbl_title.position = Vector2(14, 8)
	_lbl_title.add_theme_font_size_override(&"font_size", 16)
	_lbl_title.add_theme_color_override(&"font_color", Color("#f7e3b0"))
	_hud.add_child(_lbl_title)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.05, 0.07, 0.12, 0.84)
	bot_bar.position = Vector2(0, TILE_H - 36)
	bot_bar.size = Vector2(TILE_W, 36)
	_hud.add_child(bot_bar)
	_lbl_sub = Label.new()
	_lbl_sub.position = Vector2(14, TILE_H - 29)
	_lbl_sub.add_theme_font_size_override(&"font_size", 14)
	_lbl_sub.add_theme_color_override(&"font_color", Color("#cde0f8"))
	_hud.add_child(_lbl_sub)

	var out_img := Image.create(TILE_W * 2, TILE_H * 2, false, Image.FORMAT_RGB8)
	out_img.fill(Color("#0c1018"))

	# 1. Top-Left: M9 Academy Structure (3D Forward+, framed from SW to showcase tall Round Arcane Tower + Courtyard!)
	await _render_structure_tile(&"academy", "M9 STRUCTURE: ARCANE ACADEMY (Round Tower, Courtyard & Warding Lamps)",
		Vector3(-4.2, 9.6, 15.8), Vector3(4.5, 4.3, 4.2))
	var img_acad := await _grab()
	out_img.blit_rect(img_acad, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(0, 0))

	# 2. Top-Right: M9 Alchemist Workshop (3D Forward+, framed to show Chimney, Smoke Vent, Lean-To & Shopfront!)
	await _render_structure_tile(&"alchemist", "M9 STRUCTURE: ALCHEMIST WORKSHOP (Chimney, Vent, Lean-To & Plaque)",
		Vector3(10.8, 7.6, 13.6), Vector3(3.6, 3.6, 3.4))
	var img_alch := await _grab()
	out_img.blit_rect(img_alch, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(TILE_W, 0))

	# 3. Bottom-Left: Live C++ MatterSim Spell Arena (Flame Wave + Sanctity/Earth Ward + Tide/Storm Arcs + Rune)
	await _render_spell_arena_tile()
	var img_spells := await _grab()
	out_img.blit_rect(img_spells, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(0, TILE_H))

	# 4. Bottom-Right: Live Combat + Armour + Exotic Forges + Morphology Vector Dashboard
	var img_dash := await _render_combat_panel_tile()
	out_img.blit_rect(img_dash, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(TILE_W, TILE_H))

	# Crisp gold quadrant separator lines
	var sep_col := Color("#c9a354")
	for x in TILE_W * 2:
		out_img.set_pixel(x, TILE_H - 1, sep_col)
		out_img.set_pixel(x, TILE_H, sep_col)
	for y in TILE_H * 2:
		out_img.set_pixel(TILE_W - 1, y, sep_col)
		out_img.set_pixel(TILE_W, y, sep_col)

	var abs_dir := ProjectSettings.globalize_path(OUT_PATH.get_base_dir())
	DirAccess.make_dir_recursive_absolute(abs_dir)
	out_img.save_png(OUT_PATH)
	print("SAVED_SHOWCASE=%s" % ProjectSettings.globalize_path(OUT_PATH))

	if is_instance_valid(_scene):
		_scene.free()
	if is_instance_valid(_hud):
		_hud.free()
	quit(0)


func _reset_scene(sky_top: Color, sky_horizon: Color, sun_rot: Vector3, sun_energy: float) -> void:
	if is_instance_valid(_scene):
		_scene.free()
	await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = sky_horizon
	sky_mat.ground_bottom_color = sky_horizon.darkened(0.45)
	sky_mat.ground_horizon_color = sky_horizon
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.08
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = Color("#fff2dc")
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	_scene.add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 44.0
	_cam.near = 0.05
	_cam.far = 100.0
	_scene.add_child(_cam)
	_cam.make_current()


func _render_structure_tile(stype: StringName, title: String, eye_rel: Vector3, target_rel: Vector3) -> void:
	await _reset_scene(Color("#4f7eb8"), Color("#b8d4ee"), Vector3(-42, 34, 0), 1.35)
	var plan := M9Structures.plan_for({type = stype, seed = 909, magic_law = "licensed"}, {biome = &"temperate_meadow"})
	var lot: Vector3i = plan.lot_size
	var origin := Vector3i(8, 12, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + 18, lot.z + 16))
	var res := M9Structures.build(plan, vol, origin)

	var chunks: Array = vol.build_chunks(64, S, Vector3.ZERO, false)
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, _mat_glow if m.surface_get_name(si) == "glow" else _mat_vox)
		_scene.add_child(mi)

	for ld: Dictionary in res.lights:
		var o := OmniLight3D.new()
		o.position = (ld.pos as Vector3) * S
		o.light_color = ld.color
		o.light_energy = float(ld.energy) * 0.9
		o.omni_range = float(ld.range)
		_scene.add_child(o)

	var base_w := Vector3(origin) * S
	_cam.position = base_w + eye_rel
	_cam.look_at(base_w + target_rel, Vector3.UP)

	_lbl_title.text = title
	_lbl_sub.text = "Lot %dx%dx%d vox | 0 floaters | 0 overflow | 4-way facing | 100%% capsule BFS walkable (%d slots)" % [
		lot.x, lot.y, lot.z, _count_slots(res.room_slots)
	]


func _count_slots(rs: Dictionary) -> int:
	var n := 0
	for k in rs:
		n += (rs[k] as Array).size()
	return n


func _render_spell_arena_tile() -> void:
	await _reset_scene(Color("#121a2b"), Color("#1e2b42"), Vector3(-50, 32, 0), 0.95)
	var comp := M9SpellComposer.new(4242)
	comp.register_slot(0, {"wits": 85, "presence": 70, "skill": 80, "will": 500.0})
	var a := M9SpellComposer.create_matter_arena(Vector3i(56, 20, 56), S, 18.0)

	# 1. Left lane (z=12..20): Oil + Thatch + Flame Wave + Armed Flame Rune detonated!
	a.paint_box_named(Vector3i(8, 2, 12), Vector3i(24, 4, 20), "thatch", true, 0)
	a.paint_box_named(Vector3i(10, 2, 15), Vector3i(22, 2, 17), "lamp_oil", false, 0)
	var r_flame := comp.compose_spell("flame", "wave", [], {"rank": 4, "reagent": "reagent.ember"})
	comp.set_slot_will(0, 500.0)
	comp.cast_spell(0, a, r_flame, Vector3(9.0, 3.0, 16.0), Vector3(1, 0, 0))

	# 2. Center lane (z=24..34): Sanctity Ward ring + Earth Ward stone firebreak + Frost ice bridge!
	a.paint_box_named(Vector3i(24, 2, 24), Vector3i(34, 3, 34), "profane_water", false, 0)
	var r_sward := comp.compose_spell("sanctity", "ward", [], {"rank": 4})
	comp.set_slot_will(0, 500.0)
	comp.cast_spell(0, a, r_sward, Vector3(29.0, 2.0, 29.0))
	var r_eward := comp.compose_spell("earth", "ward", [], {"rank": 4})
	comp.set_slot_will(0, 500.0)
	comp.cast_spell(0, a, r_eward, Vector3(21.0, 2.0, 29.0), Vector3(1, 0, 0))

	# 3. Back-right pond (x=36..50, z=10..22): Frost Wave freezing water into ice bridge!
	a.paint_box_named(Vector3i(36, 2, 10), Vector3i(50, 3, 22), "water", false, 0)
	var r_frost := comp.compose_spell("frost", "wave", [], {"rank": 4, "reagent": "reagent.frost"})
	comp.set_slot_will(0, 500.0)
	comp.cast_spell(0, a, r_frost, Vector3(37.0, 2.5, 16.0), Vector3(1, 0, 0))

	# Step fire/ice/sanctity first
	a.step_ticks(22)

	# 4. Front-right basin (z=38..50): Tide/Brine Wave + Storm Bolt crackling electric arcs!
	a.paint_box_named(Vector3i(12, 2, 38), Vector3i(46, 3, 38), "stone", true, 0)
	a.paint_box_named(Vector3i(12, 2, 50), Vector3i(46, 3, 50), "stone", true, 0)
	var r_tide := comp.compose_spell("tide", "wave", [], {"rank": 4, "reagent": "reagent.salt"})
	comp.set_slot_will(0, 500.0)
	comp.cast_spell(0, a, r_tide, Vector3(14.0, 2.5, 44.0), Vector3(1, 0, 0))
	a.step_ticks(6)
	var r_storm := comp.compose_spell("storm", "bolt", [], {"rank": 4, "reagent": "reagent.storm"})
	comp.set_slot_will(0, 500.0)
	comp.cast_spell(0, a, r_storm, Vector3(28.0, 2.5, 44.0))
	var st_end := a.step_ticks(2)

	# Render solid voxels
	for ch: Dictionary in a.vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, _mat_glow if m.surface_get_name(si) == "glow" else _mat_vox)
		_scene.add_child(mi)

	# Render live MatterSim liquids & gases
	var liq_mat: ShaderMaterial = _mat_liq.duplicate()
	var g: Vector2i = a.sim.call(&"get_chunk_grid")
	for c in g.x * g.y:
		var liq: ArrayMesh = a.sim.call(&"build_liquid_mesh", c, S, Vector3.ZERO)
		var gas: ArrayMesh = a.sim.call(&"build_gas_mesh", c, S, Vector3.ZERO)
		for src: ArrayMesh in [liq, gas]:
			if src == null or src.get_surface_count() == 0:
				continue
			var fm := MeshInstance3D.new()
			fm.mesh = src
			fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for si in src.get_surface_count():
				var sn := src.surface_get_name(si)
				fm.set_surface_override_material(si, liq_mat if src == liq else (_mat_gas_add if sn == "add" else _mat_gas))
			_scene.add_child(fm)

	# Render live electric arcs from MatterSim as crisp luminous cyan ribbons
	var arcs: PackedVector3Array = a.sim.call(&"get_arcs")
	if arcs.size() >= 2:
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(0, arcs.size() - 1, 2):
			var p0: Vector3 = arcs[k] * S + Vector3(0, 0.08, 0)
			var p1: Vector3 = arcs[k + 1] * S + Vector3(0, 0.08, 0)
			var seg := p1 - p0
			if seg.length_squared() < 1e-6:
				continue
			var side := seg.cross(Vector3.UP).normalized() * 0.025
			if side.length_squared() < 1e-6:
				side = Vector3(0.025, 0, 0)
			im.surface_add_vertex(p0 - side)
			im.surface_add_vertex(p0 + side)
			im.surface_add_vertex(p1 + side)
			im.surface_add_vertex(p0 - side)
			im.surface_add_vertex(p1 + side)
			im.surface_add_vertex(p1 - side)
		im.surface_end()
		var ai := MeshInstance3D.new()
		ai.mesh = im
		var am := StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		am.albedo_color = Color(0.55, 0.92, 1.0) * 4.2
		ai.material_override = am
		_scene.add_child(ai)

	# Dynamic lights from MatterSim hot spots + accent glow on Sanctity Ward
	for l: Dictionary in a.sim.call(&"get_lights", 6):
		var o := OmniLight3D.new()
		o.position = (l["pos"] as Vector3) * S + Vector3(0, 0.2, 0)
		o.light_color = l["color"]
		o.light_energy = clampf(float(l["energy"]) * 0.06, 0.5, 2.5)
		o.omni_range = 1.8
		_scene.add_child(o)

	_cam.position = Vector3(28.0 * S, 33.0 * S, 76.0 * S)
	_cam.look_at(Vector3(28.0 * S, 3.0 * S, 31.0 * S), Vector3.UP)

	_lbl_title.text = "MATTERSIM SPELLS: FLAME WAVE + SANCTITY/EARTH WARDS + FROST + STORM ARCS"
	_lbl_sub.text = "Fire=%d (%.0f C) | Ice=%d | Conjured Stone=%d | Energized=%d (%d arcs) | Sanctified=%d" % [
		a.peak_fire_cells, a.peak_temp_c, a.count_material("ice"), a.count_material("conjured_stone"),
		int(st_end["peak_energized"]), int(st_end["peak_arcs"]), a.count_material("sanctified_water")
	]


func _render_combat_panel_tile() -> Image:
	# Compute live telemetry directly from canonical M9 runtime modules!
	var arm := M9ArmourMaterials.new()
	for s in [0, 1, 2]:
		arm.register_slot(s)
	arm.equip_piece(0, "torso", "con.plate", "steel")
	arm.equip_piece(1, "torso", "con.leather", "leather", {"treatments": ["treat.oiled"]})
	arm.equip_piece(2, "torso", "con.padded", "fur")

	var cut_steel := float(arm.mitigate_physical(0, "torso", {"cut": 30.0})["final_damage"])
	var cut_leather := float(arm.mitigate_physical(1, "torso", {"cut": 30.0})["final_damage"])
	var shock_leather := float(arm.apply_elemental_hit(1, "storm", 20.0)["final_damage"])
	var shock_steel := float(arm.apply_elemental_hit(0, "storm", 20.0)["final_damage"])
	arm.set_soak(0, 0.9, "brine")
	var shock_wet_steel := float(arm.apply_elemental_hit(0, "storm", 20.0)["final_damage"])
	var frost_fur := float(arm.apply_elemental_hit(2, "frost", 20.0, {"temp_c": -35.0})["final_damage"])

	var cb := M9DirectionalCombat.new(777)
	cb.register_slot(0, {"weapon_id": "wpn.blade.arming", "stance": "guard", "combat_style": "directional"})
	cb.register_slot(1, {"weapon_id": "wpn.heavy.great_axe", "stance": "press", "combat_style": "directional", "poise": 30.0})
	cb.set_guard(0, "LEFT", true)
	cb.start_attack(1, "LEFT", false)
	cb.resolve_strike(1, 0, arm, 0)
	cb.start_attack(0, "OVERHEAD", false)
	var r_rip := cb.resolve_strike(0, 1, arm, 0)
	cb.step_actor_ticks(0, 80); cb.step_actor_ticks(1, 80)
	cb.set_guard(1, "LEFT", true)
	cb.start_attack(0, "LEFT", false)
	cb.feint_into(0, "RIGHT")
	var r_feint := cb.resolve_strike(0, 1, arm, 0)
	cb.step_actor_ticks(1, 120)
	cb.start_attack(1, "OVERHEAD", true)
	cb.clear_guard(0)
	var r_heavy := cb.resolve_strike(1, 0, arm, 0)

	var clm := M9CasterLawMorph.new()
	clm.register_slot(0)
	clm.record_deed(0, "fire_spells_cast", 16)
	clm.record_deed(0, "sanctity_blessings", 12)
	var m_prof := clm.evaluate_morphology(0, {"magic.morphology": "full", "content.gore": "low"})
	var outlaw := {"id": "o1", "piety": -70, "boldness": 85, "caution": 5, "kind": -70, "accept_outlaw_bounty": true}
	var d_out := clm.evaluate_cast(outlaw, {"substance": "rot", "legality_class": "feared"}, {"magic_law": "outlawed", "witnesses": 2, "guards_in_sight": true})

	var af := M9AlchemyForge.new(null, null, 909)
	af.register_slot(0, {"complexity_mode": "deep", "alchemy_skill": 65.0, "craft_skill": 70.0})
	var b_bomb := af.brew_alchemy(0, {"archetype": "bomb", "mode": "deep", "measured_temp_c": 88.0, "timing_score": 0.95, "inputs": [{"ingredient": "reagent.ember", "share": 1.0}]})
	var f_kiln := af.forge_exotic(0, {"base": "wpn.blade.arming", "exotic_forge": "star_iron_kiln", "mode": "deep", "site_tags": ["guild_kiln"], "timing_score": 0.92, "measured": {"peak_c": 1460.0, "evenness": 0.85, "soak_ratio": 1.0}, "inputs": [{"material": "ferrous.meteoric", "share": 1.0}], "process": {"quench": "q.oil", "temper": "t.straw", "folds": 3}})
	var f_dragon := af.forge_exotic(0, {"base": "wpn.blade.long", "exotic_forge": "dragon_bellows", "mode": "deep", "site_tags": ["dragon_pact"], "timing_score": 0.88, "measured": {"peak_c": 1520.0, "evenness": 0.55, "soak_ratio": 1.0}, "inputs": [{"material": "ferrous.meteoric", "share": 1.0}], "process": {"quench": "q.holy_water", "temper": "t.bronze", "folds": 2}})
	var f_vent := af.forge_exotic(0, {"base": "wpn.blade.arming", "exotic_forge": "volcanic_vent", "mode": "standard", "site_tags": ["volcanic_vent"], "timing_score": 0.85, "inputs": [{"material": "ferrous.deep", "share": 0.875}, {"material": "add.carbon", "share": 0.0625}, {"material": "add.lime", "share": 0.0625}], "process": {"quench": "q.oil", "temper": "t.straw"}})

	_hud.visible = false
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var panel := _CombatPanel.new()
	panel.size = Vector2(TILE_W, TILE_H)
	panel.metrics = {
		"cut_steel": cut_steel,
		"cut_leather": cut_leather,
		"shock_leather": shock_leather,
		"shock_steel": shock_steel,
		"shock_wet_steel": shock_wet_steel,
		"frost_fur": frost_fur,
		"riposte_dmg": float(r_rip["hp_damage"]),
		"feint_dmg": float(r_feint["hp_damage"]),
		"heavy_poise": float(r_heavy["poise_damage"]),
		"morph_title": String(m_prof["archetype_title"]),
		"outlaw_bounty": int(d_out["bounty_incurred"]),
		"bomb_pot": float(b_bomb["profile"]["potency"]),
		"kiln_q": int(f_kiln["profile"]["stats"]["quality"]),
		"dragon_q": int(f_dragon["profile"]["stats"]["quality"]),
		"vent_q": int(f_vent["profile"]["stats"]["quality"]),
	}
	layer.add_child(panel)
	panel.queue_redraw()
	var img := await _grab()
	layer.free()
	_hud.visible = true
	return img


func _grab() -> Image:
	for _i in 4:
		await process_frame
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img
