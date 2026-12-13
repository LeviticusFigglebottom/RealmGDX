extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Archaeological Expedition Showcase Capture (1600 x 900)
## for Chronicle-Anchored Ancient Ruins, Stratigraphy & Lost-Age Artifact Restoration
## (`game/world/archaeology/`).
##
## Renders into:
##   game/world/archaeology/tests/results/archaeology_ruins_showcase.png
##
## Panels:
##   1. Stratified Dig Trench — 3 color-coded geological strata, Imperial mosaic floor, string grid, sifting screen & lanterns
##   2. Overgrown Sunken Archway — Weathered Imperial triumphal arch in mossy forest twilight with fallen carved capital & vines
##   3. Scholar's Restoration Tent — Open canvas pavilion with blueprint drafting table, shard trays, restored bronze crown & chests
##   4. UiSkin 3-Era Stratigraphy Column, Careful vs Hasty Integrity Audit, Vanished-House Heraldry Seal & Museum Provenance Card
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/archaeology/tools/capture_archaeology_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/archaeology/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.0)

	# Keep gentle foliage motion while all canvas/banner cloths strictly have sway == 0.0 (STYLE_RULES §3.4)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.45, 0.25, 0.70, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX ANCIENT RUINS & ARCHAEOLOGY EXPEDITION FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live C++ Chronicle + EpochScrubber + ExcavationSim + HeraldryGenerator + ItemLedger scenario!
	var sim_data := _run_live_showcase_sim()
	var dawn_seal: Dictionary = sim_data["dawn_seal"]

	# 2. Render 3 Forward+ 3D voxel showcase panels
	var panels_3d := [
		{
			"assembly_id": &"stratified_dig_trench",
			"biome": &"temperate_meadow",
			"seed": 8101,
			"dynasty_arms": dawn_seal,
			"lighting": &"dig_morning",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.32, 0.39, 0.86),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.05, -0.52, 0.48),
			"label": "1. Stratified Dig Trench — 3-Era Geological Strata & Mosaic",
			"tag": "Topsoil · Scorched Ash Layer · First Dawn Ochre Clay · Imperial Mosaic Floor · String Grid · Sifting Screen",
		},
		{
			"assembly_id": &"overgrown_sunken_archway",
			"biome": &"deepwood",
			"seed": 8202,
			"dynasty_arms": dawn_seal,
			"lighting": &"forest_twilight",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.28, 0.16, 0.94),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.12, -0.32, 0.30),
			"label": "2. Overgrown Sunken Archway — Mossy Forest Twilight",
			"tag": "Weathered Imperial Voussoir Arch · Vine-Wrapped Columns · Fallen Carved Capital · Explorer Trail Lantern",
		},
		{
			"assembly_id": &"scholars_restoration_tent",
			"biome": &"temperate_meadow",
			"seed": 8303,
			"dynasty_arms": dawn_seal,
			"lighting": &"camp_afternoon",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.16, 0.19, 0.97),
			"cam_zoom": 1.74,
			"look_offset": Vector3(-0.08, -0.34, 0.38),
			"label": "3. Scholar's Restoration Tent — Relics & Cartography Pavilion",
			"tag": "Illuminated Drafting Table · Numbered Ceramic Shard Trays · Restored Bronze Crown · Vanished-House Banner",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_arch_panel(pd))

	print("  [4/4] Composing UiSkin 3-Era Stratigraphy Column, Integrity Audit, Heraldry Seal & Provenance Card...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#13110e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Archaeological Expedition Header Banner
	var hdr := _flat_panel(Color("#1d1914"), Color("#c89e48"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ANCIENT RUINS, ARCHAEOLOGICAL STRATA & LOST-AGE ARTIFACT RESTORATION", 15, Color("#f7e8c4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Chronicle & Epoch Lineage · VOXD Strata · Vanished-House Heraldry · UiSkin", 11, Color("#d4c49e"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_twilight: bool = pd["lighting"] == &"forest_twilight"

		var frame := ColorRect.new()
		frame.color = Color("#6ba288") if is_twilight else Color("#c29748")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.07, 0.06, 0.88), Color("#6ba288") if is_twilight else Color("#cfa24c"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff3d4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d4d8df"), font_body))

	# Place Panel 4 (Bottom-Right): UiSkin 3-Era Stratigraphy + Integrity Audit + Heraldry Seal + Provenance Card!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89e48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_archaeology_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#181410"), Color("#6d5534"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Archaeology Voxel Dioramas (16/16 4-Way, 0 Floaters) · Careful Brush vs Hasty Pickaxe (3× VOXD) · $i64 ItemLedger Relics · 2P Isolated Museum vs Collector", 10, Color("#cbbba0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("archaeology_ruins_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + ExcavationSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var scrubber := EpochScrubber.new(88)
	scrubber.capture_epoch_timeline(88, "old_empire", 30, 10, {"label": "showcase_lineage", "world_size": "tiny", "threads": 1})
	var ch: Object = scrubber.last_chronicle()

	var sim := ExcavationSim.new(6262626262626262, 5760, 330)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, 6262626262626262, 330, 5760)
	ledger.join_player(0, 72001, "Magister Elowen", "Old Keep", "imperial", 300)
	ledger.join_player(1, 72002, "Broker Tarn", "Old Keep", "hearthfolk", 300)
	sim.join_slot(0, 72001, "Magister Elowen", 300, "imperial")
	sim.join_slot(1, 72002, "Broker Tarn", 300, "hearthfolk")

	var gen := sim.generate_sites_from_chronicle(ch, {"max_sites": 2}, scrubber)
	var sid := int((gen["site_ids"] as Array)[0])
	sim.submit_command(0, &"arch_survey_site", {"site_id": sid})
	sim.submit_command(1, &"arch_survey_site", {"site_id": sid})

	# Slot 0 carefully brushes all 3 strata down to First Dawn!
	var brush_finds: Array[Dictionary] = []
	for depth: int in [1, 2, 3]:
		var last_r := {}
		for _p in 4:
			last_r = sim.submit_command(0, &"arch_excavate_layer", {"site_id": sid, "stratum": depth, "method": "brush"})
		brush_finds.append(last_r["find"] as Dictionary)

	# Slot 1 uses Hasty Pickaxe on Stratum 1 (shattered negative control!) and Careful Brush on Stratum 2 (collector sale!)
	var pick_r := {}
	for _p in 2:
		pick_r = sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": 1, "method": "pickaxe"})
	var pick_find: Dictionary = pick_r["find"]

	var emp_r := {}
	for _p in 4:
		emp_r = sim.submit_command(1, &"arch_excavate_layer", {"site_id": sid, "stratum": 2, "method": "brush"})
	var emp_find: Dictionary = emp_r["find"]

	# Slot 0 restores First Dawn relic -> Donates to Great Library Museum!
	var dawn_find := brush_finds[2]
	var r0 := sim.submit_command(0, &"arch_restore_artifact", {"find_id": int(dawn_find["find_id"])}, ledger)
	var art0: Dictionary = r0["artifact"]
	var don0 := sim.submit_command(0, &"arch_donate_museum", {"artifact_id": int(r0["artifact_id"])}, ledger)

	# Slot 1 restores Old Empire relic -> Sells to Private Collector!
	var r1 := sim.submit_command(1, &"arch_restore_artifact", {"find_id": int(emp_find["find_id"])}, ledger)
	var sell1 := sim.submit_command(1, &"arch_sell_antiquities", {"artifact_id": int(r1["artifact_id"])}, ledger)

	return {
		"sim": sim,
		"site": sim.get_site(sid),
		"brush_find": dawn_find,
		"pickaxe_find": pick_find,
		"dawn_artifact": art0,
		"dawn_seal": dawn_find["dynasty_seal"],
		"codex_entry": don0["codex_entry"],
		"donation": don0,
		"sale": sell1,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
	}


# ===================================================================== Panel 4: UiSkin Stratigraphy + Integrity + Heraldry + Provenance

func _build_uiskin_archaeology_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4a3f36"))
	var accent: Color = theme.get_meta("accent_color", Color("#6a2e52"))
	var metal: Color = theme.get_meta("metal_color", Color("#8c6c24"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		# Respect Imperial meander border frame cleanly (never overlap meander ornament!)
		custom_sb.content_margin_left = 24
		custom_sb.content_margin_right = 24
		custom_sb.content_margin_top = 22
		custom_sb.content_margin_bottom = 20
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 4)
	outer.add_child(root_vb)

	var site: Dictionary = data["site"]
	var art: Dictionary = data["dawn_artifact"]
	var seal: Dictionary = data["dawn_seal"]
	var bf: Dictionary = data["brush_find"]
	var pf: Dictionary = data["pickaxe_find"]
	var don: Dictionary = data["donation"]
	var sale: Dictionary = data["sale"]
	var codex: Dictionary = data["codex_entry"]

	# Header Row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. STRATIGRAPHY COLUMN, INTEGRITY AUDIT & PROVENANCE", 11, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl(_short_name(String(site["site_name"]), 24), 10, accent, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# Main 2-Column Split
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(cols)

	# ---- LEFT COLUMN: 3-Era Geological Stratigraphy Column + Careful vs Hasty Integrity Audit ----
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_stretch_ratio = 1.02
	left_vb.add_theme_constant_override(&"separation", 6)
	cols.add_child(left_vb)

	var strat_card := _recess_card(theme, 8, 6)
	left_vb.add_child(strat_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 4)
	strat_card.add_child(svb)
	svb.add_child(_lbl("3-ERA GEOLOGICAL STRATIGRAPHY (CHRONICLE ANCHORED)", 9, muted, font_label))

	var strata_map: Dictionary = site["strata"]
	var stratum_colors := {
		1: [Color("#6a4628"), Color("#fff3e0"), "STRATUM 1 · TOPSOIL"],
		2: [Color("#54524e"), Color("#f2efe9"), "STRATUM 2 · ASH LAYER"],
		3: [Color("#a8742a"), Color("#fff7e2"), "STRATUM 3 · OCHRE DAWN"],
	}
	for depth: int in [1, 2, 3]:
		var sd: Dictionary = strata_map[str(depth)]
		var sc: Array = stratum_colors[depth]
		var band := _flat_panel(Color((sc[0] as Color).r, (sc[0] as Color).g, (sc[0] as Color).b, 0.16), sc[0] as Color, 5, 3, 1)
		svb.add_child(band)
		var bhb := HBoxContainer.new()
		bhb.add_theme_constant_override(&"separation", 6)
		band.add_child(bhb)

		# Color swatch chip matching exact voxel stratum pigment!
		var sw := ColorRect.new()
		sw.color = sc[0] as Color
		sw.custom_minimum_size = Vector2(9, 30)
		bhb.add_child(sw)

		var bvb := VBoxContainer.new()
		bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bvb.add_theme_constant_override(&"separation", 0)
		bhb.add_child(bvb)

		var row1 := HBoxContainer.new()
		bvb.add_child(row1)
		row1.add_child(_lbl("%s — %s" % [String(sc[2]), String(sd["era_name"]).to_upper()], 8, ink, font_label))
		var sp1 := Control.new()
		sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row1.add_child(sp1)
		row1.add_child(_lbl("Yr %d" % int(sd["historical_year"]), 9, accent, font_label))

		bvb.add_child(_lbl("%s · %s" % [
			_short_name(String(sd["vanished_dynasty"]), 18),
			_short_name(String(sd["artifact_base_name"]), 30),
		], 10, muted, font_body))

	# Careful Brush vs Hasty Pickaxe Integrity Audit Box
	var aud_card := _recess_card(theme, 8, 6)
	aud_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(aud_card)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override(&"separation", 4)
	aud_card.add_child(avb)
	avb.add_child(_lbl("CAREFUL BRUSH VS HASTY PICKAXE (VOXD INTEGRITY AUDIT)", 9, muted, font_label))

	avb.add_child(_integrity_bar_row(
		"Careful Brush (Slot 0)",
		int(bf["integrity_pct"]),
		"1× Speed · 3 VOXD/pass · MUSEUM-GRADE",
		Color("#23693c"),
		ink, muted, font_label, font_body
	))
	avb.add_child(_integrity_bar_row(
		"Hasty Pickaxe (Slot 1)",
		int(pf["integrity_pct"]),
		"3× Speed · 9 VOXD/pass · SHATTERED (REJECTED)",
		Color("#9c2420"),
		ink, muted, font_label, font_body
	))

	# ---- RIGHT COLUMN: Vanished-House Heraldry Seal + Restored Relic Museum Provenance Card ----
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 0.98
	right_vb.add_theme_constant_override(&"separation", 6)
	cols.add_child(right_vb)

	# Vanished-House HeraldryGenerator Seal Card
	var seal_card := _flat_panel(Color(0.69, 0.54, 0.16, 0.13), Color("#9a7428"), 8, 4, 1)
	right_vb.add_child(seal_card)
	var shb := HBoxContainer.new()
	shb.add_theme_constant_override(&"separation", 10)
	seal_card.add_child(shb)

	var sh_img := HeraldryGenerator.render_shield_image(seal, 96, 114)
	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(sh_img)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_tr.custom_minimum_size = Vector2(62, 74)
	shb.add_child(sh_tr)

	var seal_info := VBoxContainer.new()
	seal_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seal_info.add_theme_constant_override(&"separation", 1)
	shb.add_child(seal_info)
	seal_info.add_child(_lbl("VANISHED-HOUSE HERALDRY SEAL", 8, accent, font_label))
	seal_info.add_child(_lbl(String(art["vanished_dynasty"]), 12, ink, font_label))
	var blz := _lbl("“%s”" % String(seal["blazon"]), 11, ink, font_italic)
	blz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	seal_info.add_child(blz)
	seal_info.add_child(_lbl("Culture: %s · Rule of Tincture: PASS" % String(seal["culture_id"]).capitalize(), 10, muted, font_body))

	# Restored Relic Museum Provenance Card ($i64 ItemLedger + 2P Choice Comparison)
	var prov_card := _recess_card(theme, 8, 5)
	prov_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(prov_card)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 2)
	prov_card.add_child(pvb)
	pvb.add_child(_lbl("RESTORED RELIC MUSEUM PROVENANCE CARD", 8, accent, font_label))

	var r_title := _lbl(String(art["display_name"]), 10, ink, font_label)
	r_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb.add_child(r_title)

	pvb.add_child(_lbl("Era: %s (Yr %d) · Excavated: Yr %d · Integrity: %d%%" % [
		String(art["era_name"]), int(art["historical_year"]), int(art["excavation_year"]), int(art["integrity_pct"])
	], 10, ink, font_body))
	pvb.add_child(_lbl("ItemLedger $i64: 0x%s · Promoted & Donated" % RealmRng.to_hex64(int(art["ledger_item_id"])), 10, muted, font_body))

	# 2-Player Choice Summary Pill (Slot 0 Museum Acclaim vs Slot 1 Collector Windfall)
	var ch_box := _flat_panel(Color(0.14, 0.32, 0.24, 0.12), Color("#356a4e"), 4, 3, 1)
	pvb.add_child(ch_box)
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override(&"separation", 1)
	ch_box.add_child(ch_vb)
	ch_vb.add_child(_lbl("Slot 0 Museum Donation: +%d Prestige · Codex Unlocked · 0 cp" % int(don["prestige_awarded"]), 10, Color("#1a5232"), font_body))
	ch_vb.add_child(_lbl("Slot 1 Private Collector: +%d cp Windfall · 0 Prestige · Isolated" % int(sale["gold_paid_cp"]), 10, Color("#78361c"), font_body))

	var lore_clean := "Recovered from %s (%s, Yr %d) bearing the vanished seal of %s." % [
		String(art["site_name"]), String(art["era_name"]), int(art["historical_year"]), String(art["vanished_dynasty"])
	]
	var lore_lbl := _lbl("Codex: “%s”" % lore_clean, 10, ink, font_italic)
	lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb.add_child(lore_lbl)

	return outer


func _integrity_bar_row(
	title: String,
	pct: int,
	subtitle: String,
	bar_col: Color,
	ink: Color,
	muted: Color,
	font_label: Font,
	font_body: Font
) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl(title, 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_lbl("%d%%" % pct, 10, bar_col, font_label))

	# Crisp percentage bar rendered with nested ColorRects
	var track := ColorRect.new()
	track.color = Color(0.18, 0.15, 0.12, 0.22)
	track.custom_minimum_size = Vector2(0, 10)
	vb.add_child(track)

	var fill := ColorRect.new()
	fill.color = bar_col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(float(pct) / 100.0, 0.04, 1.0)
	track.add_child(fill)

	vb.add_child(_lbl(subtitle, 10, muted, font_body))
	return vb


func _recess_card(skin_theme: Theme, pad_x: int, pad_y: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"InnerRecessPanel"
	var csb: StyleBox = skin_theme.get_stylebox("panel", "InnerRecessPanel")
	if csb != null:
		var dsb := csb.duplicate()
		dsb.content_margin_left = pad_x
		dsb.content_margin_right = pad_x
		dsb.content_margin_top = pad_y
		dsb.content_margin_bottom = pad_y
		pc.add_theme_stylebox_override(&"panel", dsb)
	return pc


static func _short_name(s: String, max_len: int) -> String:
	var clean := s.strip_edges()
	if clean.length() <= max_len:
		return clean
	return clean.substr(0, max_len - 1) + "…"


# ===================================================================== Forward+ 3D Archaeology Panel Renderer

func _render_arch_panel(pd: Dictionary) -> Image:
	var plan := ArchaeologyVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"dynasty_arms": pd.get("dynasty_arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ArchaeologyVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ArchaeologyVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for clean hero framing
	var bmin := Vector3i(origin.x + lot.x, origin.y + lot.y, origin.z + lot.z)
	var bmax := Vector3i(origin.x, origin.y, origin.z)
	var data := vol.get_data()
	var vsz := vol.get_size()
	var sx := vsz.x
	var szz := vsz.z
	for y in range(origin.y, origin.y + lot.y):
		var yb := y * szz
		for z in range(origin.z, origin.z + lot.z):
			var row := sx * (z + yb)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row] != 0:
					bmin.x = mini(bmin.x, x)
					bmin.y = mini(bmin.y, y)
					bmin.z = mini(bmin.z, z)
					bmax.x = maxi(bmax.x, x)
					bmax.y = maxi(bmax.y, y)
					bmax.z = maxi(bmax.z, z)
	if bmin.x > bmax.x:
		bmin = origin
		bmax = origin + lot

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var lmode: StringName = pd["lighting"]
	var sky_mat := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"forest_twilight":
		# Deep mossy forest twilight contrasting cool emerald canopy twilight with warm explorer lantern!
		sky_mat.sky_top_color = Color("#0c1c22")
		sky_mat.sky_horizon_color = Color("#2e4f44")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#101b16")
		sky_mat.ground_horizon_color = Color("#243b2e")
		sun.light_color = Color("#9fd8ce")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-28.0, 34.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.58
		env.glow_bloom = 0.07
		omni_scale = 1.15
		_vox_glow.set_shader_parameter(&"energy", 2.1)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.42, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.16, 0.20))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.40, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.70, 0.92, 0.88, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.36)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	elif lmode == &"camp_afternoon":
		# Warm golden late-afternoon expedition sunlight illuminating canvas tent, bronze crown & drafting maps!
		sky_mat.sky_top_color = Color("#245da8")
		sky_mat.sky_horizon_color = Color("#f2d8a6")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#3a4822")
		sky_mat.ground_horizon_color = Color("#6c824c")
		sun.light_color = Color("#ffe8be")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-32.0, -32.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.03
		env.glow_intensity = 0.48
		env.glow_bloom = 0.05
		omni_scale = 1.10
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.46, 0.52, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.42, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.84, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	else:
		# Crisp bright morning sunlight raking across the stepped geological strata & Imperial mosaic floor!
		sky_mat.sky_top_color = Color("#246ac4")
		sky_mat.sky_horizon_color = Color("#d2e8fa")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#345022")
		sky_mat.ground_horizon_color = Color("#64884c")
		sun.light_color = Color("#fff4d8")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-40.0, 28.0, 0.0)
		env.ambient_light_energy = 0.70
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 1.05
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.68, 0.60).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.46, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.89, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	for ld: Dictionary in res["lights"]:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"RUNE":
			ol.light_color = Color("#5ae2f0")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		else:
			ol.light_color = Color("#ffc86e")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 7.5))
		ol.shadow_enabled = false
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.1
	cam.far = 300.0
	var cdir: Vector3 = (pd["cam_dir"] as Vector3).normalized()
	var czoom: float = float(pd["cam_zoom"])
	var loff: Vector3 = pd["look_offset"]
	cam.position = ctr + loff + cdir * (radius * czoom)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(ctr + loff, Vector3.UP)

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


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


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
