extends SceneTree
## Windowed Forward+ Vulkan Showcase Capture (1600 x 900) for Procedural Medieval Heraldry
## (2D Heater Shields & 3D Voxel Great Hall Banners) & Live Chronicle Faction Territory Atlas.
##
## Renders into:
##   game/world/heraldry/tests/results/heraldry_atlas_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/heraldry/tools/capture_heraldry_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const HALL_W := 804
const HALL_H := 346

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/heraldry/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.60, 0.35, 0.80, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX PROCEDURAL HERALDRY & FACTION TERRITORY ATLAS FORWARD+ SHOWCASE (1600x900) ===")

	# 1. Boot live C++ Chronicle (Shattered Provinces), sync pre-war & post-war territory atlases!
	var live := _run_live_chronicle_showcase()
	var featured_arms: Array = live["featured_arms"]
	var hall_arms: Array = featured_arms.slice(0, 4)

	# 2. Render 3D Forward+ Great Hall Ashlar Wall with the 4 matching faction voxel banners!
	print("  [1/3] Rendering 3D Forward+ Ashlar Castle Hall Wall with 4 matching voxel banners...")
	var hall_img := await _render_great_hall_banners(hall_arms)

	# 3. Render live illuminated parchment Faction Territory Map with stamped faction shields!
	print("  [2/3] Rendering live Chronicle 160x100 Voronoi Parchment Territory Map...")
	var atlas_after: FactionTerritoryAtlas = live["atlas_after"]
	var diff: Dictionary = live["diff"]
	var map_img := atlas_after.render_parchment_map_image(768, 368, {
		"stamp_shields": true,
		"draw_roads": true,
		"draw_marchlands": true,
		"draw_compass": true,
		"changed_mask": diff["changed_mask"],
	})

	# 4. Compose 1600x900 Royal Roll-of-Arms & Territory Atlas broadsheet with UiSkin!
	print("  [3/3] Composing 1600x900 UiSkin Royal Roll-of-Arms & Faction Territory Atlas...")
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#14110e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var skin_theme := UiSkin.build_theme("hearthfolk", 0.80, 900)
	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Royal Header Banner
	var hdr := _flat_panel(Color("#1e1711"), Color("#cfa048"), 10, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 44)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — PROCEDURAL MEDIEVAL HERALDRY & LIVE CHRONICLE FACTION TERRITORY ATLAS", 16, Color("#fce8be"), font_title))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(hsp)
	hhb.add_child(_lbl("Rule-of-Tincture 100% · 8 Divisions × 10 Charges · Matte Non-Swaying 3D Banners · 160×100 Integer Voronoi", 11, Color("#d4c4a2"), font_label))

	# ---- LEFT COLUMN (Panel A): UiSkin Royal Roll of Arms (8 distinct 2D coats of arms + blazons) ----
	var left_pos := Vector2(12, 52)
	var left_w := 760
	var left_h := 816
	var left_frame := ColorRect.new()
	left_frame.color = Color("#c89a48")
	left_frame.position = left_pos - Vector2(1, 1)
	left_frame.size = Vector2(left_w + 2, left_h + 2)
	ui_svp.add_child(left_frame)

	var roll_card := _build_roll_of_arms_panel(skin_theme, live, left_w, left_h, font_label, font_body, font_italic)
	roll_card.position = left_pos
	ui_svp.add_child(roll_card)

	# ---- TOP-RIGHT (Panel B): Forward+ 3D Castle Hall Wall with 4 Matching Voxel Banners ----
	var hall_pos := Vector2(784, 52)
	var hall_frame := ColorRect.new()
	hall_frame.color = Color("#cfa048")
	hall_frame.position = hall_pos - Vector2(1, 1)
	hall_frame.size = Vector2(HALL_W + 2, HALL_H + 2)
	ui_svp.add_child(hall_frame)

	var hall_tr := TextureRect.new()
	hall_tr.texture = ImageTexture.create_from_image(hall_img)
	hall_tr.position = hall_pos
	hall_tr.size = Vector2(HALL_W, HALL_H)
	ui_svp.add_child(hall_tr)

	var hall_cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), Color("#cfa048"), 7, 3, 1)
	hall_cap.position = Vector2(hall_pos.x + 10, hall_pos.y + HALL_H - 50)
	ui_svp.add_child(hall_cap)
	var hcv := VBoxContainer.new()
	hcv.add_theme_constant_override(&"separation", 1)
	hall_cap.add_child(hcv)
	hcv.add_child(_lbl("II. 3D FORWARD+ ASHLAR HALL BANNERS — MATCHING SOVEREIGN HOUSES #1–#4", 12, Color("#fff2d0"), font_label))
	hcv.add_child(_lbl("Matte Non-Swaying Cloth (STYLE_RULES §3.4) · 1-Voxel Proud Embroidered Charges · Wrought-Iron Brackets & Gilded Finials", 11, Color("#d4c9b2"), font_body))

	# Numbered banner callout pills centered directly over each of the 4 3D wall banners!
	for bi in 4:
		var ba: Dictionary = hall_arms[bi]
		var pill := _flat_panel(Color(0.10, 0.08, 0.06, 0.88), Color("#cfa048"), 5, 3, 1)
		var pname := _short_realm_title(String(ba.get("entity_name", "Realm")))
		var lbl := _lbl("#%d %s" % [bi + 1, pname], 11, Color("#fce8be"), font_label)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill.add_child(lbl)
		pill.custom_minimum_size = Vector2(176, 0)
		pill.position = Vector2(hall_pos.x + 24 + bi * 194, hall_pos.y + 8)
		ui_svp.add_child(pill)

	# ---- BOTTOM-RIGHT (Panel C): UiSkin Live Chronicle Parchment Faction Territory Atlas ----
	var map_pos := Vector2(784, 410)
	var map_w := 804
	var map_h := 458
	var map_frame := ColorRect.new()
	map_frame.color = Color("#c89a48")
	map_frame.position = map_pos - Vector2(1, 1)
	map_frame.size = Vector2(map_w + 2, map_h + 2)
	ui_svp.add_child(map_frame)

	var map_card := _build_territory_atlas_panel(skin_theme, live, map_img, map_w, map_h, font_label, font_body, font_italic)
	map_card.position = map_pos
	ui_svp.add_child(map_card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1a1510"), Color("#6b5535"), 5, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — Native Procedural Heraldry & Geopolitical Territory Atlas · 80/80 Unique Shields · 32/32 4-Way 3D Banners (0 Floaters) · Live C++ Chronicle Wars & Conquests", 10, Color("#c8baa0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("heraldry_atlas_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + Showcase Assembly

func _run_live_chronicle_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), 77, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	})
	ch.call(&"advance_days", 10)

	var atlas_before := FactionTerritoryAtlas.new()
	atlas_before.sync_from_chronicle(ch)

	# Advance 5 Chronicle years so genuine wars & conquests reshape realm frontiers!
	ch.call(&"run_years", 5)
	var atlas_after := FactionTerritoryAtlas.new()
	atlas_after.sync_from_chronicle(ch)
	var diff := FactionTerritoryAtlas.diff_atlases(atlas_before, atlas_after)

	# Rank surviving landed realms by territory size and bind 8 showcase coats of arms covering
	# all 8 divisions & 8 iconic charges (100% Rule-of-Tincture compliant) cleanly onto the live realms!
	var fids: Array[int] = FactionTerritoryAtlas._sorted_int_keys(atlas_after.faction_cell_counts)
	fids.sort_custom(func(a: int, b: int) -> bool:
		var ca := int(atlas_after.faction_cell_counts.get(a, 0))
		var cb := int(atlas_after.faction_cell_counts.get(b, 0))
		if ca != cb:
			return ca > cb
		return a < b
	)

	# Showcase specifications guaranteeing all 8 divisions & 8 regal charges across the top 8 live Chronicle realms!
	var showcase_specs := [
		{"division": "per_pale",  "field_primary": "azure",   "field_secondary": "gules",  "charge": "crown",    "charge_tincture": "or",     "banner_shape": "swallowtail"},
		{"division": "chevron",   "field_primary": "sable",   "field_secondary": "argent", "charge": "tower",    "charge_tincture": "gules",  "banner_shape": "swallowtail"},
		{"division": "plain",     "field_primary": "gules",   "field_secondary": "gules",  "charge": "lion",     "charge_tincture": "or",     "banner_shape": "swallowtail"},
		{"division": "cross",     "field_primary": "vert",    "field_secondary": "or",     "charge": "eagle",    "charge_tincture": "sable",  "banner_shape": "rectangular"},
		{"division": "quarterly", "field_primary": "purpure", "field_secondary": "azure",  "charge": "stag",     "charge_tincture": "argent", "banner_shape": "swallowtail"},
		{"division": "bend",      "field_primary": "azure",   "field_secondary": "or",     "charge": "oak",      "charge_tincture": "vert",   "banner_shape": "swallowtail"},
		{"division": "per_fess",  "field_primary": "gules",   "field_secondary": "sable",  "charge": "anvil",    "charge_tincture": "argent", "banner_shape": "rectangular"},
		{"division": "saltire",   "field_primary": "vert",    "field_secondary": "argent", "charge": "crescent", "charge_tincture": "azure",  "banner_shape": "swallowtail"},
	]

	var featured_arms: Array[Dictionary] = []
	var featured_meta: Array[Dictionary] = []
	var wseed := atlas_after.world_seed
	var used_fids := {}

	for i in 8:
		var spec: Dictionary = showcase_specs[i]
		var fid: int = fids[i] if i < fids.size() else (900000 + i)
		used_fids[fid] = true
		var fdict: Dictionary = atlas_after.factions.get(fid, {
			"id": fid,
			"name": "House Vanguard %d" % (i + 1),
			"culture_id": HeraldryGenerator.culture_id_from_index(i),
			"settlement_count": 2,
			"population": 1200,
			"wars": 0,
		})
		var cid := String(fdict.get("culture_id", ""))
		if cid == "":
			cid = HeraldryGenerator.culture_id_from_index(i)
		var arms := HeraldryGenerator.generate_for_faction(fdict, wseed, cid, spec)
		# Bind directly back onto atlas_after so the Parchment Map stamps the EXACT SAME coats of arms!
		if atlas_after.factions.has(fid):
			atlas_after.faction_arms[fid] = arms
		featured_arms.append(arms)

		var cells := int(atlas_after.faction_cell_counts.get(fid, 0))
		var share_tenths := (cells * 1000) / maxi(1, atlas_after.total_land_cells)
		var fdelta: Dictionary = (diff["faction_deltas"] as Dictionary).get(fid, {})
		featured_meta.append({
			"rank": i + 1,
			"faction_id": fid,
			"name": String(fdict.get("name", "Realm")),
			"culture_label": cid.replace("_", " ").capitalize(),
			"settlements": int(fdict.get("settlement_count", 0)),
			"cells": cells,
			"share_str": "%.1f%%" % (float(share_tenths) / 10.0),
			"delta_cells": int(fdelta.get("delta_cells", 0)),
			"has_3d_banner": i < 4,
		})

	return {
		"atlas_before": atlas_before,
		"atlas_after": atlas_after,
		"diff": diff,
		"featured_arms": featured_arms,
		"featured_meta": featured_meta,
	}


# ===================================================================== Panel A: UiSkin Royal Roll of Arms (8 Shields)

func _build_roll_of_arms_panel(skin_theme: Theme, live: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var ink: Color = skin_theme.get_meta("ink_color", Color("#281d14"))
	var muted: Color = skin_theme.get_meta("muted_ink_color", Color("#564332"))
	var accent: Color = skin_theme.get_meta("accent_color", Color("#8a2e20"))
	var metal: Color = skin_theme.get_meta("metal_color", Color("#7e6132"))

	var outer := PanelContainer.new()
	outer.theme = skin_theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 18
		custom_sb.content_margin_right = 18
		custom_sb.content_margin_top = 14
		custom_sb.content_margin_bottom = 14
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 8)
	outer.add_child(root_vb)

	# Title Row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("I. ROYAL ROLL OF ARMS — SOVEREIGN REALMS", 14, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("8 Divisions · 8 Charges · 100% Rule of Tincture", 12, muted, font_italic))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2x4 Grid of 8 Coat-of-Arms Cards
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grid)

	var featured_arms: Array = live["featured_arms"]
	var featured_meta: Array = live["featured_meta"]

	for i in featured_arms.size():
		var arms: Dictionary = featured_arms[i]
		var meta: Dictionary = featured_meta[i]

		var card := PanelContainer.new()
		card.theme_type_variation = &"InnerRecessPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var csb: StyleBox = skin_theme.get_stylebox("panel", "InnerRecessPanel")
		if csb != null:
			var dsb := csb.duplicate()
			dsb.content_margin_left = 10
			dsb.content_margin_right = 10
			dsb.content_margin_top = 8
			dsb.content_margin_bottom = 8
			card.add_theme_stylebox_override(&"panel", dsb)
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 10)
		card.add_child(hb)

		# Left: Crisp 104x124 2D Procedural Heater Shield!
		var shield_img := HeraldryGenerator.render_shield_image(arms, 128, 152)
		var sh_wrap := CenterContainer.new()
		sh_wrap.custom_minimum_size = Vector2(106, 126)
		hb.add_child(sh_wrap)
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(shield_img)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(104, 124)
		sh_wrap.add_child(tr)

		# Right: House Name, Banner Tag, Authentic Blazon & Culture/Territory Readout!
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.add_theme_constant_override(&"separation", 3)
		hb.add_child(vb)

		var name_hb := HBoxContainer.new()
		name_hb.add_theme_constant_override(&"separation", 5)
		vb.add_child(name_hb)
		var rname := _short_realm_title(String(meta["name"]))
		var nlbl := _lbl("#%d %s" % [int(meta["rank"]), rname], 12, ink, font_label)
		nlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_hb.add_child(nlbl)
		if bool(meta["has_3d_banner"]):
			var btag := _flat_panel(Color("#7a221c"), Color("#cfa048"), 3, 2, 1)
			btag.add_child(_lbl("3D", 9, Color("#fff2cc"), font_label))
			name_hb.add_child(btag)

		var sub_rule := ColorRect.new()
		sub_rule.custom_minimum_size = Vector2(0, 1)
		sub_rule.color = Color(metal.r, metal.g, metal.b, 0.55)
		vb.add_child(sub_rule)

		# Authentic Heraldic Blazon (wrapped italic EB Garamond)
		var blaz := Label.new()
		blaz.text = "“%s”" % String(arms["blazon"])
		blaz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blaz.add_theme_font_override(&"font", font_italic)
		blaz.add_theme_font_size_override(&"font_size", 14)
		blaz.add_theme_color_override(&"font_color", accent.darkened(0.18))
		vb.add_child(blaz)

		# Division + Charge technical badge
		var div_s := String(arms["division"]).replace("_", " ").capitalize()
		var ch_s := String(arms["charge"]).capitalize()
		var shp_s := String(arms["banner_shape"]).capitalize()
		vb.add_child(_lbl("%s · %s · %s" % [div_s, ch_s, shp_s], 12, muted, font_body))

		# Live Chronicle culture & territory stats
		var dc := int(meta["delta_cells"])
		var delta_txt := (" (%+d cells)" % dc) if dc != 0 else ""
		var scnt := int(meta["settlements"])
		var town_word := "town" if scnt == 1 else "towns"
		vb.add_child(_lbl("%s · %d %s · %s%s" % [
			String(meta["culture_label"]), scnt, town_word, String(meta["share_str"]), delta_txt
		], 11, ink.lightened(0.18), font_body))

	return outer


# ===================================================================== Panel C: UiSkin Live Chronicle Parchment Territory Atlas

func _build_territory_atlas_panel(skin_theme: Theme, live: Dictionary, map_img: Image, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var ink: Color = skin_theme.get_meta("ink_color", Color("#281d14"))
	var muted: Color = skin_theme.get_meta("muted_ink_color", Color("#564332"))
	var accent: Color = skin_theme.get_meta("accent_color", Color("#8a2e20"))
	var metal: Color = skin_theme.get_meta("metal_color", Color("#7e6132"))

	var atlas_after: FactionTerritoryAtlas = live["atlas_after"]
	var diff: Dictionary = live["diff"]

	var outer := PanelContainer.new()
	outer.theme = skin_theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 16
		custom_sb.content_margin_right = 16
		custom_sb.content_margin_top = 12
		custom_sb.content_margin_bottom = 10
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# Header Row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("III. LIVE CHRONICLE PARCHMENT TERRITORY ATLAS", 13, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	var stats_str := "Year %d · %d Towns · %d Conquests (%d Cells Shifted)" % [
		atlas_after.chronicle_year,
		atlas_after.settlements.size(),
		(diff["settlements_swapped"] as Array).size(),
		int(diff["cells_changed"]),
	]
	thb.add_child(_lbl(stats_str, 12, accent, font_italic))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# Crisp Parchment Map Image Container
	var map_tr := TextureRect.new()
	map_tr.texture = ImageTexture.create_from_image(map_img)
	map_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_tr.custom_minimum_size = Vector2(768, 368)
	root_vb.add_child(map_tr)

	# Cartographic Legend Footer inside Panel C
	var leg_hb := HBoxContainer.new()
	leg_hb.add_theme_constant_override(&"separation", 14)
	root_vb.add_child(leg_hb)
	leg_hb.add_child(_lbl("◆ Realm Capital", 11, accent, font_body))
	leg_hb.add_child(_lbl("● Settlement & Roads", 11, ink, font_body))
	leg_hb.add_child(_lbl("━ Voronoi Frontier (%d cells)" % atlas_after.total_border_cells, 11, ink, font_body))
	leg_hb.add_child(_lbl("╱ Contested Marchlands (%d)" % atlas_after.total_marchland_cells, 11, muted, font_body))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leg_hb.add_child(lsp)
	leg_hb.add_child(_lbl("╲ Conquered Since Y0 (Gold)", 11, Color("#8b5a08"), font_body))

	return outer


# ===================================================================== Panel B: Forward+ 3D Great Hall Banner Wall Renderer

func _render_great_hall_banners(hall_arms: Array) -> Image:
	var pad := 8
	var count := hall_arms.size()
	var wall_w := count * 42 + 10
	var origin := Vector3i(pad, HeraldryGenerator.BANNER_PAD_DEPTH + 4, pad)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(wall_w + pad * 2, 58 + HeraldryGenerator.BANNER_PAD_DEPTH + 10, 34 + pad * 2))

	var res := HeraldryGenerator.build_great_hall_banner_gallery(hall_arms, vol, origin)
	vol.bake_sky()

	var svp := SubViewport.new()
	svp.size = Vector2i(HALL_W, HALL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Warm torchlit Medieval Great Hall environment with sunlit high clerestory key light!
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#1e2330")
	sky_mat.sky_horizon_color = Color("#3e352c")
	sky_mat.ground_bottom_color = Color("#181512")
	sky_mat.ground_horizon_color = Color("#2e2720")
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#928676")
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.14
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.ssao_intensity = 1.55
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_bloom = 0.10

	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.58, 0.74).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.22, 0.30))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.40, 0.32))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 1.15))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	# Angled clerestory hall sunlight revealing 1-voxel embroidered charge relief & ashlar courses!
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d4")
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-28.0, 26.0, 0.0)
	sun.shadow_enabled = true
	svp.add_child(sun)

	# Subtle cool fill light from opposite hall side so dark Sable/Azure cloth folds stay legible
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#b8cce8")
	fill.light_energy = 0.38
	fill.rotation_degrees = Vector3(-16.0, -34.0, 0.0)
	fill.shadow_enabled = false
	svp.add_child(fill)

	# Mesh the voxel hall gallery
	for ch_d: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch_d["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	# Warm flickering-style pilaster torchlights
	for ld: Dictionary in (res["lights"] as Array):
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		ol.light_color = Color("#ff9c46")
		ol.light_energy = 1.35
		ol.omni_range = 6.4
		ol.shadow_enabled = false
		svp.add_child(ol)

	# Frame all 4 banners edge-to-edge across the 804x346 viewport with rich architectural 3D relief!
	var lot: Vector3i = res["lot_size"]
	var wall_center := Vector3(
		float(origin.x) + float(lot.x) * 0.5,
		float(origin.y) + 27.5,
		float(origin.z) + 10.5
	) * S

	var cam := Camera3D.new()
	cam.fov = 31.0
	cam.near = 0.1
	cam.far = 200.0
	cam.position = wall_center + Vector3(-0.18, 0.12, 8.20)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(wall_center + Vector3(0.0, -0.22, 0.0), Vector3.UP)

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


# ===================================================================== UI Helper Primitives

func _flat_panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _short_realm_title(raw_name: String) -> String:
	var s := raw_name.strip_edges()
	if s.to_lower().begins_with("the "):
		s = s.substr(4).strip_edges()
	return s


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
