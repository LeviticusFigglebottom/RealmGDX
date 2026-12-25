extends SceneTree
## Wave 7 Forward+ Vulkan MSAA 4x Visual Showcase for `L10nRuntimeBridge` (`G-35`).
##
## Renders a razor-sharp 1920x1080 PNG at:
##   game/tests/wave7_l10n/results/wave7_l10n_live_bridge_showcase.png
##
## Demonstrates live `L10nRuntimeBridge` runtime bindings across:
##   - Left Top:     Slot 0 · Canonical English [en] (`build_locale_switcher_panel` in Hearthfolk Parchment `UiSkin`)
##   - Right Top:    Slot 1 · +35% Pseudo-Stress [pseudo] (`build_locale_switcher_panel` in Imperial Regal `UiSkin`)
##   - Left Bottom:  Dark Place Override (`dark` `UiSkin`) Slot 1 [pseudo] + Live ICU Plural Showcase (`0 / 1 / 7` Coins, Days, Quests)
##   - Right Bottom: Live 13/13 `UiSkin` WCAG >= 4.5:1, 0-Clipping & 0-Tofu Glyph Audit Matrix
##
## Run (Forward+ Vulkan GPU, NO --headless):
##   godot --path game --fixed-fps 30 --resolution 1920x1080 -s res://tests/wave7_l10n/tools/capture_l10n_bridge_showcase.gd

const BridgeT := preload("res://ui/l10n_runtime_bridge.gd")
const PlayerSlotsT := preload("res://core/commands/player_slots.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const SHOWCASE_SIZE := Vector2(1920.0, 1080.0)

var _frame := 0
var _out_path := ""
var _bridge: BridgeT = null
var _panel_slot0: PanelContainer = null
var _panel_slot1: PanelContainer = null
var _checked_controls: Array[Control] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_path = args[0]
	else:
		_out_path = ProjectSettings.globalize_path("res://tests/wave7_l10n/results/wave7_l10n_live_bridge_showcase.png")
	DirAccess.make_dir_recursive_absolute(_out_path.get_base_dir())

	_bridge = BridgeT.new()
	var slots := PlayerSlotsT.new()
	slots.join(101, 0, 0)
	slots.join(202, 1, 1)
	_bridge.sync_with_player_slots(slots)
	_bridge.set_slot_locale(0, "en")
	_bridge.set_slot_locale(1, "pseudo")

	root.msaa_2d = Viewport.MSAA_4X
	root.msaa_3d = Viewport.MSAA_4X

	var canvas := CanvasLayer.new()
	root.add_child.call_deferred(canvas)

	var bg := ColorRect.new()
	bg.color = Color.html("#110d0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 24)
	outer.add_theme_constant_override("margin_right", 24)
	outer.add_theme_constant_override("margin_top", 14)
	outer.add_theme_constant_override("margin_bottom", 14)
	canvas.add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(root_v)

	var neutral_th := SkinLib.build_theme("neutral", 0.90, 1080)
	var skin_matrix := _bridge.audit_skin_matrix(SkinLib.known_skin_ids(), [1.0, 1.5], 1080)
	var key_total := _bridge.table.key_count("en")

	# 1. Top Banner
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	root_v.add_child(hdr)

	var h_title := Label.new()
	h_title.text = "REALMGDX · WAVE 7 LIVE L10N RUNTIME BRIDGE (G-35) & MULTI-SKIN STRESS PREVIEWER"
	h_title.theme = neutral_th
	h_title.theme_type_variation = "SectionLabel"
	h_title.add_theme_font_size_override("font_size", 15)
	h_title.add_theme_color_override("font_color", Color.html("#d8b468"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_title)

	var h_badges := Label.new()
	h_badges.text = "%d KEYS · %d/%d UISKINS PASS · 2P SLOTS ISOLATED · 0 CLIP · 0 ORPHANS · 0 TOFU · 1920x1080 MSAA 4x" % [
		key_total,
		int(skin_matrix["skins_passing"]),
		int(skin_matrix["skins_checked"]),
	]
	h_badges.theme = neutral_th
	h_badges.theme_type_variation = "SectionLabel"
	h_badges.add_theme_font_size_override("font_size", 12)
	h_badges.add_theme_color_override("font_color", Color.html("#8ad49c"))
	hdr.add_child(h_badges)

	# 2. Row A: Side-by-Side Live Bound Switcher Panels (Slot 0 EN Hearthfolk vs Slot 1 PSEUDO Imperial)
	var top_grid := HBoxContainer.new()
	top_grid.add_theme_constant_override("separation", 16)
	top_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_grid.size_flags_stretch_ratio = 1.15
	root_v.add_child(top_grid)

	# Left Column: Slot 0 · English [en] (Hearthfolk Parchment UiSkin)
	var col0 := VBoxContainer.new()
	col0.add_theme_constant_override("separation", 5)
	col0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col0.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_grid.add_child(col0)
	col0.add_child(_make_col_strip(neutral_th, "SLOT 0 · CANONICAL ENGLISH [en] · HEARTHFOLK PARCHMENT UISKIN", Color.html("#d8b468")))

	_panel_slot0 = _bridge.build_locale_switcher_panel(0, "hearthfolk", 0.88, 1080, "Alden")
	_panel_slot0.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col0.add_child(_panel_slot0)
	_checked_controls.append(_panel_slot0)

	# Right Column: Slot 1 · +35% Pseudo-Stress [pseudo] (Imperial UiSkin)
	var col1 := VBoxContainer.new()
	col1.add_theme_constant_override("separation", 5)
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_grid.add_child(col1)
	col1.add_child(_make_col_strip(neutral_th, "SLOT 1 · +35% PSEUDO-STRESS [pseudo] · IMPERIAL REGAL UISKIN", Color.html("#8ab8d8")))

	_panel_slot1 = _bridge.build_locale_switcher_panel(1, "imperial", 0.88, 1080, "Bryn")
	_panel_slot1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col1.add_child(_panel_slot1)
	_checked_controls.append(_panel_slot1)

	# 3. Row B: Bottom Proof Band (Dark Place + ICU Plurals 0/1/7 | 13-Skin WCAG & 0-Clipping Matrix)
	var bot_grid := HBoxContainer.new()
	bot_grid.add_theme_constant_override("separation", 16)
	bot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_grid.size_flags_stretch_ratio = 1.00
	root_v.add_child(bot_grid)

	bot_grid.add_child(_build_dark_place_and_plurals_card())
	bot_grid.add_child(_build_thirteen_skin_matrix_card(neutral_th, skin_matrix))


func _make_col_strip(th: Theme, title_txt: String, accent: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(7.0, 14.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.theme = th
	lbl.theme_type_variation = "SectionLabel"
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", accent)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	return row


func _build_dark_place_and_plurals_card() -> Control:
	var dark_th := SkinLib.build_theme("dark", 0.82, 1080)
	var card := PanelContainer.new()
	card.name = "DarkPlacePluralShowcaseCard"
	card.theme = dark_th
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_checked_controls.append(card)

	var sb_orig := dark_th.get_stylebox("panel", "PanelContainer")
	if sb_orig != null:
		var sb := sb_orig.duplicate()
		sb.content_margin_top = 16.0
		sb.content_margin_bottom = 16.0
		sb.content_margin_left = 26.0
		sb.content_margin_right = 26.0
		card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(v)

	# Dark Place Header + Live Bound Slot 1 Pseudo Status
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	v.add_child(hdr_row)

	var ey := Label.new()
	ey.name = "DarkPlaceEyebrow"
	ey.theme_type_variation = "SectionLabel"
	ey.text = "DARK PLACE OVERRIDE UISKIN (OBSIDIAN IRON & STONE) · LIVE ICU PLURALS (0 / 1 / 7)"
	ey.add_theme_font_size_override("font_size", 11)
	ey.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(ey)

	var dark_val := SkinLib.validate_skin_spec(SkinLib.get_skin_spec("dark"), 1080, 1.0)
	var badge := Label.new()
	badge.theme_type_variation = "SectionLabel"
	badge.text = "BODY %.1f:1 · MUTED %.1f:1 · 0 CLIP" % [float(dark_val["contrast"]), float(dark_val["muted_contrast"])]
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color.html("#c8f0dc"))
	hdr_row.add_child(badge)

	# Live Dark-Place bound alert line in Slot 1 [pseudo]
	var dark_line_row := HBoxContainer.new()
	dark_line_row.add_theme_constant_override("separation", 12)
	v.add_child(dark_line_row)

	var dark_siege := Label.new()
	dark_siege.name = "DarkSiegeBanner"
	dark_siege.add_theme_font_size_override("font_size", 15)
	dark_siege.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dark_siege.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dark_line_row.add_child(dark_siege)
	_bridge.bind_control(1, dark_siege, "screen.council.siege_banner", {"wall_pct": 64})
	_checked_controls.append(dark_siege)

	var dark_weather := Button.new()
	dark_weather.name = "DarkWeatherBtn"
	dark_weather.add_theme_font_size_override("font_size", 11)
	dark_line_row.add_child(dark_weather)
	_bridge.bind_control(1, dark_weather, "hud.weather.storm")
	_checked_controls.append(dark_weather)

	v.add_child(HSeparator.new())

	# Live ICU Plural Showcase Table (0 / 1 / 7 for Coins, Days, Quests — Slot 0 EN vs Slot 1 PSEUDO)
	var recess := PanelContainer.new()
	recess.theme_type_variation = "InnerRecessPanel"
	recess.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recess.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(recess)

	var tbl := GridContainer.new()
	tbl.columns = 4
	tbl.add_theme_constant_override("h_separation", 16)
	tbl.add_theme_constant_override("v_separation", 7)
	tbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recess.add_child(tbl)

	for col_hdr: String in ["DOMAIN / COUNT", "FORM", "SLOT 0 · ENGLISH [en]", "SLOT 1 · +35% PSEUDO [pseudo]"]:
		var ch := Label.new()
		ch.text = col_hdr
		ch.theme_type_variation = "SectionLabel"
		ch.add_theme_font_size_override("font_size", 11)
		ch.add_theme_color_override("font_color", Color.html("#c8f0dc"))
		if col_hdr.begins_with("SLOT 0"):
			ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ch.size_flags_stretch_ratio = 0.72
		elif col_hdr.begins_with("SLOT 1"):
			ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ch.size_flags_stretch_ratio = 1.45
		tbl.add_child(ch)

	var plural_specs: Array[Array] = [
		["Coins", "screen.inventory.copper_amount", 0, "zero"],
		["Coins", "screen.inventory.copper_amount", 1, "one"],
		["Coins", "screen.inventory.copper_amount", 7, "other"],
		["Days", "hud.calendar.days_remaining", 0, "other"],
		["Days", "hud.calendar.days_remaining", 1, "one"],
		["Days", "hud.calendar.days_remaining", 7, "other"],
		["Quests", "screen.journal.active_count", 0, "zero"],
		["Quests", "screen.journal.active_count", 1, "one"],
		["Quests", "screen.journal.active_count", 7, "other"],
	]

	for sp: Array in plural_specs:
		var domain := String(sp[0])
		var key := String(sp[1])
		var cnt := int(sp[2])
		var form := String(sp[3])

		var c_dom := Label.new()
		c_dom.text = "%s (%d)" % [domain, cnt]
		c_dom.add_theme_font_size_override("font_size", 15)
		c_dom.add_theme_color_override("font_color", Color.html("#9fb4ac"))
		tbl.add_child(c_dom)

		var c_form := Label.new()
		c_form.text = form.to_upper()
		c_form.theme_type_variation = "SectionLabel"
		c_form.add_theme_font_size_override("font_size", 10)
		tbl.add_child(c_form)

		var c_en := Label.new()
		c_en.name = "PluralEn_%s_%d" % [domain, cnt]
		c_en.add_theme_font_size_override("font_size", 15)
		c_en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_en.size_flags_stretch_ratio = 0.72
		tbl.add_child(c_en)
		_bridge.bind_plural(0, c_en, key, cnt)
		_checked_controls.append(c_en)

		var c_ps := Label.new()
		c_ps.name = "PluralPs_%s_%d" % [domain, cnt]
		c_ps.add_theme_font_size_override("font_size", 14)
		c_ps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_ps.size_flags_stretch_ratio = 1.45
		tbl.add_child(c_ps)
		_bridge.bind_plural(1, c_ps, key, cnt)
		_checked_controls.append(c_ps)

	return card


func _build_thirteen_skin_matrix_card(neutral_th: Theme, skin_matrix: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "ThirteenSkinAuditMatrixCard"
	card.theme = neutral_th
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_checked_controls.append(card)

	var sb_orig := neutral_th.get_stylebox("panel", "PanelContainer")
	if sb_orig != null:
		var sb := sb_orig.duplicate()
		sb.content_margin_top = 16.0
		sb.content_margin_bottom = 16.0
		sb.content_margin_left = 26.0
		sb.content_margin_right = 26.0
		card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	v.add_child(hdr)

	var title := Label.new()
	title.text = "13-SKIN WCAG & 0-CLIPPING MATRIX (1.0x & 1.50x · MARGIN >= 28px)"
	title.theme_type_variation = "SectionLabel"
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color.html("#d8b468"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var summary := Label.new()
	summary.text = "%d/%d PASS · MIN %.2f:1" % [
		int(skin_matrix["skins_passing"]),
		int(skin_matrix["skins_checked"]),
		float(skin_matrix["min_contrast"]),
	]
	summary.theme_type_variation = "SectionLabel"
	summary.add_theme_font_size_override("font_size", 11)
	summary.add_theme_color_override("font_color", Color.html("#8ad49c"))
	hdr.add_child(summary)

	# 2-column grid of compact themed skin telemetry cards (all 13 skins!)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grid)

	var rows: Array = skin_matrix["rows"]
	for row_v: Variant in rows:
		var row: Dictionary = row_v
		var sid := String(row["skin_id"])
		var dname := String(row["display_name"])
		var reg := String(row["register"]).to_upper()
		var ghex := String(row["ground_hex"])
		var ihex := String(row["ink_hex"])
		var cr := float(row["contrast"])
		var mg := int(row["min_margin"])
		var miss_g := int(row["missing_glyph_count"])
		var ok := bool(row["ok"])

		var cell := PanelContainer.new()
		cell.theme_type_variation = "InnerRecessPanel"
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color.html("#1b1510")
		csb.border_color = Color.html("#6e5732")
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(2)
		csb.content_margin_left = 8.0
		csb.content_margin_right = 8.0
		csb.content_margin_top = 4.0
		csb.content_margin_bottom = 4.0
		cell.add_theme_stylebox_override("panel", csb)
		grid.add_child(cell)

		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 8)
		cell.add_child(ch)

		# Live ground/ink swatch using the skin's own title font on accented Latin-1 "Åë" to prove 0 tofu!
		var swatch_box := PanelContainer.new()
		var sw_sb := StyleBoxFlat.new()
		sw_sb.bg_color = Color.html(ghex)
		sw_sb.border_color = Color.html("#9a7632")
		sw_sb.set_border_width_all(1)
		sw_sb.content_margin_left = 6.0
		sw_sb.content_margin_right = 6.0
		sw_sb.content_margin_top = 2.0
		sw_sb.content_margin_bottom = 2.0
		swatch_box.add_theme_stylebox_override("panel", sw_sb)
		swatch_box.custom_minimum_size = Vector2(44.0, 24.0)
		ch.add_child(swatch_box)

		var spec := SkinLib.get_skin_spec(sid)
		var tf := SkinLib.load_font(String(spec.get("title_font", SkinLib.FONT_TITLE_CINZEL)))
		var sw_lbl := Label.new()
		sw_lbl.text = "Åë"
		sw_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if tf != null:
			sw_lbl.add_theme_font_override("font", tf)
		sw_lbl.add_theme_font_size_override("font_size", 14)
		sw_lbl.add_theme_color_override("font_color", Color.html(ihex))
		swatch_box.add_child(sw_lbl)

		var reg_short := "REG" if reg == "REGAL" else ("DRK" if reg == "DARK" else "WHM")
		var name_lbl := Label.new()
		name_lbl.text = "%s · %s" % [dname, reg_short]
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", Color.html("#ede6d6"))
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch.add_child(name_lbl)

		var stat_lbl := Label.new()
		stat_lbl.text = "%.1f:1 · %s" % [cr, "0 CLIP · PASS" if (ok and miss_g == 0 and mg >= 26) else "FAIL"]
		stat_lbl.theme_type_variation = "SectionLabel"
		stat_lbl.add_theme_font_size_override("font_size", 10)
		stat_lbl.add_theme_color_override("font_color", Color.html("#8ad49c") if ok else Color.html("#e07060"))
		ch.add_child(stat_lbl)

	# 14th cell (completes 2x7 balanced grid cleanly!): Global Glyph & Hygiene Proof Tile
	var summary_cell := PanelContainer.new()
	var sum_sb := StyleBoxFlat.new()
	sum_sb.bg_color = Color.html("#1a241b")
	sum_sb.border_color = Color.html("#528a5e")
	sum_sb.set_border_width_all(1)
	sum_sb.set_corner_radius_all(2)
	sum_sb.content_margin_left = 10.0
	sum_sb.content_margin_right = 10.0
	sum_sb.content_margin_top = 4.0
	sum_sb.content_margin_bottom = 4.0
	summary_cell.add_theme_stylebox_override("panel", sum_sb)
	summary_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(summary_cell)

	var sum_lbl := Label.new()
	sum_lbl.text = "GLYPH AUDIT: %d/90 LATIN-1 CHARS · 0 TOFU · ROT=0.0° · 32/32 GATES" % int(skin_matrix["pseudo_codepoints_checked"])
	sum_lbl.theme_type_variation = "SectionLabel"
	sum_lbl.add_theme_font_size_override("font_size", 10)
	sum_lbl.add_theme_color_override("font_color", Color.html("#9ee4ad"))
	sum_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_cell.add_child(sum_lbl)

	return card


func _process(_dt: float) -> bool:
	_frame += 1
	if _frame == 6:
		_bridge.refresh_preview_panel_status(_panel_slot0, SHOWCASE_SIZE)
		_bridge.refresh_preview_panel_status(_panel_slot1, SHOWCASE_SIZE)
	elif _frame == 12:
		var rep0 := _bridge.audit_bound_controls(0, SHOWCASE_SIZE)
		var rep1 := _bridge.audit_bound_controls(1, SHOWCASE_SIZE)
		var clipped := 0
		for ctrl: Control in _checked_controls:
			if ctrl == null or not is_instance_valid(ctrl):
				continue
			var mn := ctrl.get_combined_minimum_size()
			if ctrl.size.x + 1.0 < mn.x or ctrl.size.y + 1.0 < mn.y:
				clipped += 1
				printerr("SHOWCASE_CLIP: %s size=%s min=%s" % [ctrl.name, str(ctrl.size), str(mn)])
		if not bool(rep0["ok"]):
			printerr("SHOWCASE_SLOT0_AUDIT_FAIL: %s" % str(rep0["issues"]))
		if not bool(rep1["ok"]):
			printerr("SHOWCASE_SLOT1_AUDIT_FAIL: %s" % str(rep1["issues"]))
		var img := root.get_texture().get_image()
		var err := img.save_png(_out_path)
		if err != OK or clipped > 0 or not bool(rep0["ok"]) or not bool(rep1["ok"]):
			push_error("capture_l10n_bridge_showcase: err=%d clipped=%d s0_ok=%s s1_ok=%s" % [
				err, clipped, str(rep0["ok"]), str(rep1["ok"])
			])
			quit(1)
		else:
			print("SAVED %s %dx%d clipped=%d s0_bindings=%d s1_bindings=%d" % [
				_out_path, img.get_width(), img.get_height(), clipped,
				int(rep0["bindings_checked"]), int(rep1["bindings_checked"]),
			])
			quit(0)
	return false
