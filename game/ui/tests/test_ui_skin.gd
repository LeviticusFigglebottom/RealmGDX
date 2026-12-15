extends SceneTree
## Headless verification suite for UiSkin, UiMaterials, and bundled SIL OFL fonts.
## Run with:
##   godot --headless --path game --script res://ui/tests/test_ui_skin.gd
## Exit code = number of failures.

const SkinLib := preload("res://ui/ui_skin.gd")
const Materials := preload("res://ui/ui_materials.gd")
const DataRoot := preload("res://core/data_root.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)
	else:
		print("ok   ", what)


func _init() -> void:
	_test_bundled_fonts()
	_test_all_13_skins_and_contrast()
	_test_dark_rot_ground_and_goblin_scavenged()
	_test_negative_contrast_control()
	_test_kit_contrast()
	_test_scaling_and_margins()
	_test_resolve_skin_id()
	_test_external_json_override()
	_test_determinism_and_frames()
	_test_multiplayer_and_rng_lint()
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)


func _test_bundled_fonts() -> void:
	var manifest_abs: String = ProjectSettings.globalize_path("res://fonts/FONT_MANIFEST.json")
	ok(FileAccess.file_exists(manifest_abs), "FONT_MANIFEST.json exists")
	var ofl_abs: String = ProjectSettings.globalize_path("res://fonts/OFL.txt")
	ok(FileAccess.file_exists(ofl_abs), "game/fonts/OFL.txt exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_abs))
	ok(parsed is Dictionary and parsed.has("fonts"), "FONT_MANIFEST.json parses cleanly")
	var fonts: Array = parsed.get("fonts", [])
	ok(fonts.size() >= 19, "at least 19 bundled fonts in manifest including JOB-036 weights (got %d)" % fonts.size())

	var loaded_count := 0
	for entry in fonts:
		var res_path: String = String(entry["res_path"])
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(abs_path)
		var magic_ok: bool = (
			bytes.size() > 10000
			and (
				(bytes[0] == 0x00 and bytes[1] == 0x01 and bytes[2] == 0x00 and bytes[3] == 0x00)
				or (bytes[0] == 0x4F and bytes[1] == 0x54 and bytes[2] == 0x54 and bytes[3] == 0x4F)
			)
		)
		ok(magic_ok, "valid TTF/OTF header and >10KB: %s (%d B)" % [String(entry["filename"]), bytes.size()])
		var ff: FontFile = SkinLib.load_font(res_path)
		var valid_ff: bool = ff != null and ff.get_font_name() != ""
		if valid_ff:
			loaded_count += 1
		ok(valid_ff, "Godot loads FontFile cleanly: %s -> '%s'" % [String(entry["filename"]), ff.get_font_name() if ff != null else "NULL"])
		if String(entry["filename"]) == "NotoSansRunic-Regular.ttf":
			ok(ff != null and ff.has_char(0x16BA), "NotoSansRunic has Runic glyph U+16BA (ᚺ)")
		else:
			ok(ff != null and ff.has_char(0x41) and ff.has_char(0x65), "Latin glyphs present in %s" % String(entry["filename"]))
	ok(loaded_count == fonts.size(), "all %d bundled fonts loaded cleanly" % fonts.size())


func _test_all_13_skins_and_contrast() -> void:
	var ids: PackedStringArray = SkinLib.known_skin_ids()
	ok(ids.size() == 13, "exactly 13 canonical skins (neutral + dark + 11 cultures)")
	var skin_dir: String = SkinLib.default_skin_dir()
	ok(skin_dir == DataRoot.path("themes/fantasy/ui"), "default_skin_dir resolves via Step 0 DataRoot (%s)" % skin_dir)

	var live_json_count := 0
	for sid: String in ids:
		var json_path: String = skin_dir.path_join(sid + ".json")
		ok(FileAccess.file_exists(json_path), "on-disk JOB-036 JSON exists: %s.json" % sid)
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path)) as Dictionary
		var spec: Dictionary = SkinLib.get_skin_spec(sid)
		var is_live: bool = String(spec.get("source", "")) == "data_json"
		if is_live:
			live_json_count += 1
		ok(is_live, "skin '%s' loads from real on-disk JSON (source == 'data_json', got '%s')" % [sid, String(spec.get("source", ""))])
		ok(String(spec.get("source_path", "")).ends_with(sid + ".json"), "skin '%s' records source_path ending with %s.json" % [sid, sid])

		# Exact JOB-036 hex & structured field parity assertions
		var exp_g: String = String(raw["ground"]["hex"]).to_lower()
		var exp_i: String = String(raw["ink"]["hex"]).to_lower()
		var exp_im: String = String(raw["ink_muted"]["hex"]).to_lower()
		var exp_a: String = String(raw["accent"]["hex"]).to_lower()
		var exp_m: String = String(raw["metal"]["hex"]).to_lower()
		ok(
			String(spec.get("ground_hex", "")) == exp_g
			and String(spec.get("ink_hex", "")) == exp_i
			and String(spec.get("ink_muted_hex", "")) == exp_im
			and String(spec.get("accent_hex", "")) == exp_a
			and String(spec.get("metal_hex", "")) == exp_m,
			"skin '%s' matches JOB-036 exact hexes (g=%s i=%s im=%s a=%s m=%s)" % [
				sid, exp_g, exp_i, exp_im, exp_a, exp_m
			]
		)
		var raw_mat: Dictionary = raw["material"] as Dictionary
		ok(
			String(spec.get("register", "")) == String(raw["register"])
			and String(spec.get("material", "")) == String(raw_mat["kind"])
			and String(spec.get("material_grain", "")) == String(raw_mat["grain"])
			and absf(float(spec.get("material_noise_opacity", -1.0)) - float(raw_mat["noise_opacity"])) < 0.0001
			and String(spec.get("frame", "")) == String(raw["frame_kind"])
			and int(spec.get("radius", -1)) == int(raw["radius"])
			and int(spec.get("margin_px", -1)) == int(raw["margin_px"])
			and bool(spec.get("upright_text", false)) == true,
			"skin '%s' matches JOB-036 register/material/frame/radius/margin_px/upright_text" % sid
		)
		ok(
			String(spec.get("title_font", "")) == String(raw["display_font"])
			and String(spec.get("body_font", "")) == String(raw["body_font"])
			and String(spec.get("label_font", "")) == String(raw["label_font"]),
			"skin '%s' matches JOB-036 display_font/body_font/label_font paths" % sid
		)
		if raw.has("rune_font"):
			ok(String(spec.get("rune_font", "")) == String(raw["rune_font"]), "skin '%s' matches JOB-036 rune_font" % sid)

		var val: Dictionary = SkinLib.validate_skin_spec(spec, 1080, 1.0)
		var c: float = float(val["contrast"])
		ok(bool(val["ok"]), "skin '%s' validates (contrast=%.2f:1, margin=%d, errors=%s)" % [
			sid, c, int(val["min_margin"]), str(val["errors"])
		])
		ok(c >= 4.5, "skin '%s' body contrast %.2f:1 >= 4.5:1" % [sid, c])
		var lbl_c: float = SkinLib.contrast_ratio(spec["label_ink_color"], spec["ground_color"])
		var mut_c: float = SkinLib.contrast_ratio(spec["muted_ink_color"], spec["ground_color"])
		ok(lbl_c >= 4.5 and mut_c >= 4.5, "skin '%s' label (%.2f) & muted (%.2f) contrast >= 4.5:1" % [sid, lbl_c, mut_c])

		var th: Theme = SkinLib.build_theme(sid, 1.0, 1080)
		ok(th != null and String(th.get_meta("source")) == "data_json", "skin '%s' builds Theme from data_json" % sid)
		var sb: StyleBox = th.get_stylebox("panel", "PanelContainer")
		# Texture-art skins: a nine-slice over checked-in frame art (2 px per du), the culture's ground colour
		# and its material's detail tile. The frame comes from the skin's style group.
		var sbt: StyleBox = sb
		var frame_tex: Texture2D = sb.get("texture") as Texture2D
		var detail_tex: Texture2D = sb.get("ground") as Texture2D
		ok(sb != null and not (sb is StyleBoxFlat) and frame_tex != null and frame_tex.get_width() == 192,
			"skin '%s' PanelContainer is a nine-slice over 192 px (96 du) frame art" % sid)
		ok(detail_tex != null and detail_tex.get_width() >= 256 and (sb.get("ground_color") as Color).a > 0.99,
			"skin '%s' has a ground colour and a material detail tile" % sid)
		var grp := String(th.get_meta("style_group", ""))
		ok(grp != "" and SkinLib.GROUP_FRAMES.has(grp) and String(th.get_meta("group_frame", "")) == String(SkinLib.GROUP_FRAMES[grp]),
			"skin '%s' takes its frame from style group '%s'" % [sid, grp])
		for btn_type: String in ["Button", "PrimaryButton"]:
			var bsb: StyleBox = th.get_stylebox("normal", btn_type)
			var fill: Color = bsb.get("ground_color") if bsb != null and not (bsb is StyleBoxFlat) else Color.BLACK
			var bc: float = SkinLib.contrast_ratio(th.get_color("font_color", btn_type), fill)
			ok(bsb != null and not (bsb is StyleBoxFlat) and bc >= 4.5, "skin '%s' %s is cut art with ink contrast %.2f:1 >= 4.5:1" % [sid, btn_type, bc])
		ok(th.get_font_size("font_size", "Label") >= 16 and th.get_font_size("font_size", "SectionLabel") >= 12
			and th.get_font_size("font_size", "Button") >= 16,
			"skin '%s' text floors hold: body %d >= 16, label %d >= 12, button %d >= 16" % [
				sid, th.get_font_size("font_size", "Label"), th.get_font_size("font_size", "SectionLabel"), th.get_font_size("font_size", "Button")])
		ok(
			sbt.content_margin_left >= 26.0
			and sbt.content_margin_right >= 26.0
			and sbt.content_margin_top >= 26.0
			and sbt.content_margin_bottom >= 26.0
			and int(sbt.content_margin_left) == int(raw["margin_px"]),
			"skin '%s' content_margin matches JOB-036 margin_px >= 26 at 1080p (got %.0f, expected %d)" % [
				sid, sbt.content_margin_left, int(raw["margin_px"])
			]
		)
		var title_f: Font = th.get_font("font", "TitleLabel")
		var label_f: Font = th.get_font("font", "SectionLabel")
		var body_f: Font = th.get_font("font", "Label")
		ok(title_f != null and label_f != null and body_f != null, "skin '%s' sets TitleLabel, SectionLabel, and body Label fonts" % sid)
	# Style groups: seven groups cover the 13 skins; the goblin frame is four stolen corners on iron.
	var groups := {}
	for gsid: String in SkinLib.known_skin_ids():
		groups[SkinLib.style_group(gsid)] = true
	ok(groups.size() == 7, "13 skins fall into 7 style groups (got %d: %s)" % [groups.size(), str(groups.keys())])
	var gob: StyleBox = SkinLib.build_theme("goblin_warren", 1.0, 1080).get_stylebox("panel", "PanelContainer")
	var corners: Array = gob.get("corner_textures") if gob != null else []
	var distinct := {}
	for ct: Variant in corners:
		if ct != null:
			distinct[(ct as Texture2D).get_rid()] = true
	ok(corners.size() == 4 and distinct.size() == 4 and (gob.get("corner_modulates") as PackedColorArray).size() == 4,
		"goblin_warren frame has four corners from four different frames, each its own metal (distinct=%d)" % distinct.size())
	var hearth_sb: StyleBox = SkinLib.build_theme("hearthfolk", 1.0, 1080).get_stylebox("panel", "PanelContainer")
	var fjord_sb: StyleBox = SkinLib.build_theme("fjordfolk", 1.0, 1080).get_stylebox("panel", "PanelContainer")
	var imp_sb: StyleBox = SkinLib.build_theme("imperial", 1.0, 1080).get_stylebox("panel", "PanelContainer")
	ok((hearth_sb.get("texture") as Texture2D) != (fjord_sb.get("texture") as Texture2D)
		and (fjord_sb.get("texture") as Texture2D) != (imp_sb.get("texture") as Texture2D),
		"anglo, norse and latin groups draw different frames")
	ok(live_json_count == 13, "all 13/13 canonical skins loaded from real data/themes/fantasy/ui/*.json (got %d/13)" % live_json_count)


func _test_dark_rot_ground_and_goblin_scavenged() -> void:
	# 1. Dark skin & rot_ground variant (dark.json)
	var dark_spec: Dictionary = SkinLib.get_skin_spec("dark")
	ok(bool(dark_spec.get("has_rot_ground", false)), "dark.json exposes rot_ground variant")
	ok(String(dark_spec.get("ground_hex", "")) == "#1a2a28", "dark default ground == #1a2a28 (dwater[0])")
	ok(String(dark_spec.get("rot_ground_hex", "")) == "#2a1430", "dark rot_ground == #2a1430 (corrupt[2])")
	ok(bool(dark_spec.get("rot_ground_active", true)) == false, "dark default has rot_ground_active == false")
	ok(bool(dark_spec.get("gore_frame_allowed", true)) == false, "dark gore_frame_allowed == false")
	ok(bool(dark_spec.get("iron_rivets", false)) == true, "dark iron_clamp sets iron_rivets == true")

	var rot_spec: Dictionary = SkinLib.get_skin_spec("dark", "", true)
	var rot_alias: Dictionary = SkinLib.get_skin_spec("dark_rot")
	ok(
		String(rot_spec.get("ground_hex", "")) == "#2a1430"
		and bool(rot_spec.get("rot_ground_active", false)) == true
		and String(rot_alias.get("ground_hex", "")) == "#2a1430",
		"dark rot-ground variant swaps ground to #2a1430 via use_rot_ground=true and 'dark_rot' alias"
	)
	var rot_val: Dictionary = SkinLib.validate_skin_spec(rot_spec, 1080, 1.0)
	ok(bool(rot_val["ok"]) and float(rot_val["contrast"]) >= 4.5 and float(rot_val["muted_contrast"]) >= 4.5,
		"dark rot-ground variant passes WCAG AA (ink=%.2f:1, muted=%.2f:1)" % [float(rot_val["contrast"]), float(rot_val["muted_contrast"])]
	)

	var dark_th: Theme = SkinLib.build_theme("dark", 1.0, 1080)
	var rot_th: Theme = SkinLib.build_theme("dark", 1.0, 1080, "", true)
	ok(
		(dark_th.get_meta("ground_color") as Color).to_html(false) == "1a2a28"
		and (rot_th.get_meta("ground_color") as Color).to_html(false) == "2a1430"
		and bool(rot_th.get_meta("rot_ground_active")) == true,
		"build_theme('dark', ..., true) renders rot_ground Theme distinct from standard dark"
	)
	var dark_h: String = Materials.panel_image_hash(
		dark_spec["ground_color"], dark_spec["ink_color"], dark_spec["accent_color"], dark_spec["metal_color"],
		String(dark_spec["material"]), String(dark_spec["frame"]), false, true,
		float(dark_spec["material_noise_opacity"]), String(dark_spec["material_grain"])
	)
	var rot_h: String = Materials.panel_image_hash(
		rot_spec["ground_color"], rot_spec["ink_color"], rot_spec["accent_color"], rot_spec["metal_color"],
		String(rot_spec["material"]), String(rot_spec["frame"]), false, true,
		float(rot_spec["material_noise_opacity"]), String(rot_spec["material_grain"])
	)
	ok(dark_h != rot_h, "dark rot-ground panel texture bytes differ from standard dark panel")
	ok(
		SkinLib.is_rot_ground_context("dialogue", {"place_kind": "rot_site"})
		and not SkinLib.is_rot_ground_context("dialogue", {"place_kind": "dungeon"}),
		"is_rot_ground_context distinguishes rot_site from standard dungeon"
	)

	# 2. Goblin Warren scavenged corners (goblin_warren.json)
	var gob_spec: Dictionary = SkinLib.get_skin_spec("goblin_warren")
	ok(
		String(gob_spec.get("frame", "")) == "scavenged"
		and bool(gob_spec.get("scavenged_corners", false)) == true
		and bool(gob_spec.get("upright_text", false)) == true,
		"goblin_warren parses frame_kind='scavenged', scavenged_corners=true, upright_text=true"
	)
	var sf: Dictionary = gob_spec.get("scavenged_frames", {}) as Dictionary
	ok(
		int(sf.get("text_column_rotation_deg", -1)) == 0
		and String(sf.get("top_left", {}).get("source_skin", "")) == "imperial"
		and String(sf.get("top_right", {}).get("source_skin", "")) == "fjordfolk"
		and String(sf.get("bottom_left", {}).get("source_skin", "")) == "hearthfolk"
		and String(sf.get("bottom_right", {}).get("source_skin", "")) == "steppe_riders",
		"goblin_warren parses all 4 JOB-036 scavenged_frames corners with 0-deg text rotation"
	)
	var gob_th: Theme = SkinLib.build_theme("goblin_warren", 1.0, 1080)
	ok(
		bool(gob_th.get_meta("scavenged_corners")) == true and String(gob_th.get_meta("frame")) == "scavenged",
		"goblin_warren Theme carries scavenged frame metadata"
	)


func _test_negative_contrast_control() -> void:
	var low_fg := Color.html("#7a2a22")
	var low_bg := Color.html("#22201a")
	var ratio: float = SkinLib.contrast_ratio(low_fg, low_bg)
	ok(ratio < 4.5 and not SkinLib.passes_wcag_aa(low_fg, low_bg), "negative control: low-contrast pair (%.2f:1) rejected by passes_wcag_aa" % ratio)
	var bad_spec: Dictionary = SkinLib.get_skin_spec("neutral")
	bad_spec["ground_hex"] = "#777777"
	bad_spec["ink_hex"] = "#999999"
	var bad_val: Dictionary = SkinLib.validate_skin_spec(bad_spec, 1080, 1.0)
	ok(not bool(bad_val["ok"]) and (bad_val["errors"] as Array).size() > 0, "negative control: bad skin spec rejected by validate_skin_spec")
	# Known exact WCAG sanity: white on black == 21.0:1
	var wb: float = SkinLib.contrast_ratio(Color.WHITE, Color.BLACK)
	ok(absf(wb - 21.0) < 0.05, "WCAG white-on-black contrast == 21.0:1 (got %.2f)" % wb)


## The mean colour of the middle of a kit stylebox's art (where its text sits), over `ground` where the art is clear.
func _kit_fill(sb: StyleBox, ground: Color) -> Color:
	if sb == null:
		return ground
	var tex: Texture2D = sb.get("texture") as Texture2D
	if tex == null:
		return ground
	var img := tex.get_image()
	if img == null or img.is_empty():
		return ground
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	var r := 0.0
	var g := 0.0
	var b := 0.0
	var n := 0
	for y in range(int(h * 0.35), maxi(int(h * 0.35) + 1, int(h * 0.65))):
		for x in range(int(w * 0.35), maxi(int(w * 0.35) + 1, int(w * 0.65))):
			var px := img.get_pixel(x, y)
			r += px.r * px.a + ground.r * (1.0 - px.a)
			g += px.g * px.a + ground.g * (1.0 - px.a)
			b += px.b * px.a + ground.b * (1.0 - px.a)
			n += 1
	return Color(r / n, g / n, b / n, 1.0) if n > 0 else ground


## WCAG AA (4.5:1) for every text colour the kit's four realm-material themes set, against what it is drawn on:
## the material's ground for labels, the art's own fill for buttons, tabs, fields, popups and panels.
## Disabled text is reported, not gated (WCAG 1.4.3 exempts inactive controls).
func _test_kit_contrast() -> void:
	var KitArt: GDScript = load("res://ui/kit/ui_art.gd")
	var pairs := 0
	var worst := 99.0
	var worst_what := ""
	var bad: Array[String] = []
	var disabled_low: Array[String] = []
	for mat: String in KitArt.MATERIALS:
		var th: Theme = KitArt.theme(mat, 1.0)
		var ground: Color = th.get_meta("ground_color")
		var rows: Array = []   # [what, ink, background]
		for type: String in th.get_type_list():
			if type == "TooltipLabel":
				rows.append(["TooltipLabel", th.get_color("font_color", type), _kit_fill(th.get_stylebox("panel", "TooltipPanel"), ground)])
				continue
			if type == "PopupMenu":
				var pf := _kit_fill(th.get_stylebox("panel", type), ground)
				for c: String in ["font_color", "font_hover_color"]:
					if th.has_color(c, type):
						rows.append(["PopupMenu." + c, th.get_color(c, type), pf if c == "font_color" else _kit_fill(th.get_stylebox("hover", type), pf)])
				continue
			if type == "RichTextLabel" and th.has_color("default_color", type):
				rows.append(["RichTextLabel.default_color", th.get_color("default_color", type), ground])
			for pair: Array in [["font_color", "normal"], ["font_hover_color", "hover"], ["font_pressed_color", "pressed"],
					["font_focus_color", "focus"], ["font_disabled_color", "disabled"], ["font_placeholder_color", "normal"]]:
				if not th.has_color(String(pair[0]), type):
					continue
				var bg := ground
				if th.has_stylebox(String(pair[1]), type):
					bg = _kit_fill(th.get_stylebox(String(pair[1]), type), ground)
				rows.append(["%s.%s" % [type, pair[0]], th.get_color(String(pair[0]), type), bg])
		# Panels: body, muted and label ink on each dark panel the theme offers; the leaf (parchment) takes dark ink.
		for pv: String in ["PanelContainer", "InnerRecessPanel", "CardPanel", "SelectedCardPanel", "LeafPanel"]:
			if not th.has_stylebox("panel", pv):
				continue
			var fill := _kit_fill(th.get_stylebox("panel", pv), ground)
			if fill.get_luminance() < 0.35:
				rows.append(["%s body ink" % pv, th.get_color("font_color", "Label"), fill])
				rows.append(["%s muted ink" % pv, th.get_color("font_color", "SubtitleLabel"), fill])
				rows.append(["%s label ink" % pv, th.get_color("font_color", "SectionLabel"), fill])
			else:
				rows.append(["%s dark ink" % pv, Color("#2a1c10"), fill])
		for row: Array in rows:
			var ink: Color = row[1]
			var bg: Color = row[2]
			var shown := Color(ink.r * ink.a + bg.r * (1.0 - ink.a), ink.g * ink.a + bg.g * (1.0 - ink.a), ink.b * ink.a + bg.b * (1.0 - ink.a), 1.0)
			var ratio: float = SkinLib.contrast_ratio(shown, bg)
			var what := "%s %s" % [mat, String(row[0])]
			if what.contains("disabled") or what.contains("placeholder"):
				if ratio < 4.5:
					disabled_low.append("%s %.2f" % [what, ratio])
				continue
			pairs += 1
			if ratio < worst:
				worst = ratio
				worst_what = what
			if ratio < 4.5:
				bad.append("%s %.2f:1 (ink #%s on #%s)" % [what, ratio, shown.to_html(false), bg.to_html(false)])
	ok(pairs >= 60, "kit contrast: %d text/background pairs measured across %d realm materials" % [pairs, KitArt.MATERIALS.size()])
	ok(bad.is_empty(), "kit contrast: every pair >= 4.5:1 (worst %.2f:1 at %s; failing=%s)" % [worst, worst_what, str(bad)])
	print("info kit contrast: inactive text under 4.5:1 (exempt, WCAG 1.4.3): %s" % str(disabled_low))


func _test_scaling_and_margins() -> void:
	var b1080: int = SkinLib.body_font_size(1080, 1.0)
	var d1080: int = SkinLib.dialogue_font_size(1080, 1.0)
	var l1080: int = SkinLib.label_font_size(1080, 1.0)
	ok(b1080 >= 17 and b1080 <= 23, "1080p body font size in 17..23 px (got %d)" % b1080)
	ok(d1080 == 27, "1080p dialogue font size matches vs.y/40 == 27 (got %d)" % d1080)
	ok(l1080 >= 12 and l1080 <= 14, "1080p Cinzel label size in 12..14 px (got %d)" % l1080)
	ok(SkinLib.label_font_size(900, 1.0) >= 12 and SkinLib.body_font_size(900, 0.75) >= 16,
		"text floors on the 900 du canvas: label %d >= 12, body at 0.75 scale %d >= 16" % [SkinLib.label_font_size(900, 1.0), SkinLib.body_font_size(900, 0.75)])
	ok(SkinLib.body_font_size(1080, 1.35) > b1080, "accessibility text_scale enlarges body text")
	for vh: int in [720, 900, 1080, 1440, 2160]:
		ok(SkinLib.content_margin_px(vh, 1.0) >= 26, "content_margin >= 26 px at %dp (got %d)" % [vh, SkinLib.content_margin_px(vh, 1.0)])


func _test_resolve_skin_id() -> void:
	# §2 Dialogue -> speaker's culture (Fjordfolk speaker in Imperial forum -> fjordfolk!)
	ok(
		SkinLib.resolve_skin_id("dialogue", {"speaker_culture": "fjordfolk", "settlement_culture": "imperial"}) == "fjordfolk",
		"§2 dialogue follows speaker culture (fjordfolk in imperial forum -> fjordfolk)"
	)
	# §2 Shop / price_board / settlement -> settlement culture
	ok(
		SkinLib.resolve_skin_id("settlement", {"speaker_culture": "fjordfolk", "settlement_culture": "imperial"}) == "imperial",
		"§2 settlement screen follows settlement culture"
	)
	ok(
		SkinLib.resolve_skin_id("price_board", {"settlement_culture": "wellfolk"}) == "wellfolk",
		"§2 price board follows settlement culture"
	)
	# §2 Chronicle / notice -> writer culture
	ok(
		SkinLib.resolve_skin_id("chronicle", {"writer_culture": "fenfolk", "origin_culture": "hearthfolk"}) == "fenfolk",
		"§2 chronicle follows writer culture"
	)
	# §2 Inventory / journal / map -> player origin culture
	ok(
		SkinLib.resolve_skin_id("inventory", {"origin_culture": "hearthfolk", "settlement_culture": "imperial"}) == "hearthfolk",
		"§2 inventory follows player origin culture"
	)
	ok(
		SkinLib.resolve_skin_id("map", {"player_origin": "Steppe riders"}) == "steppe_riders",
		"§2 map normalizes display name 'Steppe riders' -> 'steppe_riders'"
	)
	# §2 Item card -> maker culture
	ok(
		SkinLib.resolve_skin_id("item_card", {"maker_culture": "forgefolk", "origin_culture": "hearthfolk"}) == "forgefolk",
		"§2 item card follows maker culture"
	)
	# §2 HUD / pause / settings / main_menu -> neutral
	for sys_kind: String in ["hud", "pause", "settings", "main_menu"]:
		ok(
			SkinLib.resolve_skin_id(sys_kind, {"origin_culture": "hearthfolk", "settlement_culture": "imperial"}) == "neutral",
			"§2 %s uses neutral Realm skin" % sys_kind
		)
	# §2 Dark-place override -> dark
	ok(
		SkinLib.resolve_skin_id("dialogue", {"speaker_culture": "hearthfolk", "dark_place": true}) == "dark",
		"§2 dark_place overrides speaker skin to dark"
	)
	ok(
		SkinLib.resolve_skin_id("settlement", {"settlement_culture": "imperial", "place_kind": "gallows"}) == "dark",
		"§2 place_kind='gallows' overrides settlement skin to dark"
	)
	ok(
		SkinLib.resolve_skin_id("dungeon", {"origin_culture": "clanfolk"}) == "dark",
		"§2 screen_kind='dungeon' resolves to dark"
	)
	# Unknown culture safely falls back to neutral
	ok(
		SkinLib.resolve_skin_id("dialogue", {"speaker_culture": "nonexistent_tribe"}) == "neutral",
		"unknown culture falls back safely to neutral"
	)


func _test_external_json_override() -> void:
	var tmp_dir: String = OS.get_user_data_dir().path_join("uiskin_test_tmp")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var json_path: String = tmp_dir.path_join("hearthfolk.json")
	var payload := {
		"id": "hearthfolk",
		"register": "regal",
		"ground": "whitewash",
		"ground_hex": "#f0e8d4",
		"ink": "black",
		"ink_hex": "#181410",
		"accent": "madder",
		"accent_hex": "#8a3224",
		"metal": "gold",
		"metal_hex": "#b08a22",
		"material": "plaster",
		"frame_kind": "meander",
		"radius": 0,
		"display_font": "res://fonts/Cinzel-Bold.ttf",
	}
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(payload, "  "))
	f.close()

	var spec: Dictionary = SkinLib.get_skin_spec("hearthfolk", tmp_dir)
	ok(String(spec.get("source", "")) == "data_json" and String(spec.get("source_path", "")) == json_path, "external JSON skin loaded from json_dir (source == 'data_json')")
	ok(String(spec.get("frame", "")) == "meander", "JOB-036 'frame_kind' overrides fallback frame")
	ok(String(spec.get("material", "")) == "plaster", "external JSON overrides material")
	ok(String(spec.get("title_font", "")) == "res://fonts/Cinzel-Bold.ttf", "JOB-036 'display_font' overrides fallback font")
	ok((spec["ground_color"] as Color).to_html(false) == "f0e8d4", "external JSON overrides ground color")

	var th: Theme = SkinLib.build_theme("hearthfolk", 1.0, 1080, tmp_dir)
	ok(String(th.get_meta("frame")) == "meander" and String(th.get_meta("material")) == "plaster", "Theme built from external JSON carries overridden metadata")

	# Structured palette-group-only color objects ({group, shade_index/shade} with NO hex!) + structured material
	var pal_path: String = tmp_dir.path_join("paltest.json")
	var pal_payload := {
		"id": "paltest",
		"register": "whimsical",
		"ground": {"group": "linen", "shade_index": 0},
		"ink": {"group": "black", "shade": 2},
		"ink_muted": {"group": "leather", "shade_index": 3},
		"accent": {"group": "madder", "shade_index": 2},
		"metal": {"group": "brass", "shade_index": 1},
		"material": {"kind": "vellum", "grain": "fibre", "noise_opacity": 0.10},
		"frame_kind": "double_rule",
		"radius": 2,
		"margin_px": 28,
		"upright_text": true,
		"display_font": "res://fonts/IMFellEnglishSC-Regular.ttf",
		"body_font": "res://fonts/EBGaramond-Regular.ttf",
		"label_font": "res://fonts/Cinzel-Regular.ttf",
	}
	var pf := FileAccess.open(pal_path, FileAccess.WRITE)
	pf.store_string(JSON.stringify(pal_payload, "  "))
	pf.close()
	var pspec: Dictionary = SkinLib.get_skin_spec("paltest", tmp_dir)
	var pval: Dictionary = SkinLib.validate_skin_spec(pspec)
	ok(bool(pval["ok"]), "structured palette-group-only JSON resolves via VoxelPalette/_shared.json and passes WCAG (contrast=%.2f)" % float(pval["contrast"]))

	# Verify DataRoot.reset() dynamically redirects UiSkin.default_skin_dir()
	var dr_root: String = tmp_dir.path_join("dr_mock")
	var dr_skins: String = dr_root.path_join("themes/fantasy/ui")
	DirAccess.make_dir_recursive_absolute(dr_skins)
	var dr_json: String = dr_skins.path_join("hearthfolk.json")
	var df := FileAccess.open(dr_json, FileAccess.WRITE)
	df.store_string(JSON.stringify(payload, "  "))
	df.close()
	DataRoot.reset(dr_root)
	var dr_spec: Dictionary = SkinLib.get_skin_spec("hearthfolk")
	ok(
		String(dr_spec.get("source", "")) == "data_json"
		and String(dr_spec.get("frame", "")) == "meander",
		"UiSkin resolves skin JSONs through Step 0 DataRoot override"
	)
	DataRoot.reset()

	DirAccess.remove_absolute(dr_json)
	DirAccess.remove_absolute(dr_skins)
	DirAccess.remove_absolute(dr_root.path_join("themes/fantasy"))
	DirAccess.remove_absolute(dr_root.path_join("themes"))
	DirAccess.remove_absolute(dr_root)
	DirAccess.remove_absolute(json_path)
	DirAccess.remove_absolute(pal_path)
	DirAccess.remove_absolute(tmp_dir)


func _test_determinism_and_frames() -> void:
	var g := Color.html("#e2d6ba")
	var ink := Color.html("#221e1a")
	var acc := Color.html("#7a2a22")
	var met := Color.html("#9a7632")

	# Run 1
	SkinLib.clear_cache()
	var hashes_a: Dictionary = {}
	for frm: String in Materials.FRAMES:
		hashes_a["f:" + frm] = Materials.panel_image_hash(g, ink, acc, met, "vellum", frm, false, false)
	for mat: String in Materials.MATERIALS:
		hashes_a["m:" + mat] = Materials.panel_image_hash(g, ink, acc, met, mat, "double_rule", false, false)
	hashes_a["goblin"] = Materials.panel_image_hash(Color.html("#22201a"), Color.html("#e4cc78"), acc, Color.html("#c49c4a"), "plank", "stitched", true, false)
	hashes_a["dark"] = Materials.panel_image_hash(Color.html("#1a1f22"), Color.html("#d8ddd6"), Color.html("#4a2650"), Color.html("#6c7a78"), "stone", "double_rule", false, true)

	# Run 2 (cold cache)
	SkinLib.clear_cache()
	var all_match := true
	for frm: String in Materials.FRAMES:
		var h2: String = Materials.panel_image_hash(g, ink, acc, met, "vellum", frm, false, false)
		if h2 != hashes_a["f:" + frm]:
			all_match = false
	for mat: String in Materials.MATERIALS:
		var h2: String = Materials.panel_image_hash(g, ink, acc, met, mat, "double_rule", false, false)
		if h2 != hashes_a["m:" + mat]:
			all_match = false
	if Materials.panel_image_hash(Color.html("#22201a"), Color.html("#e4cc78"), acc, Color.html("#c49c4a"), "plank", "stitched", true, false) != hashes_a["goblin"]:
		all_match = false
	if Materials.panel_image_hash(Color.html("#1a1f22"), Color.html("#d8ddd6"), Color.html("#4a2650"), Color.html("#6c7a78"), "stone", "double_rule", false, true) != hashes_a["dark"]:
		all_match = false
	ok(all_match, "all 5 frames, 8 materials, goblin scavenged, and dark rivets hashes are 100% deterministic")

	# Ensure all 6 frames (including JOB-036 scavenged) produce distinct images and all 8 materials produce distinct images
	var unique_frames: Dictionary = {}
	for frm: String in Materials.FRAMES:
		unique_frames[hashes_a["f:" + frm]] = true
	ok(unique_frames.size() == 6, "all 6 frame styles (including scavenged) render distinct textures (got %d unique)" % unique_frames.size())

	var unique_mats: Dictionary = {}
	for mat: String in Materials.MATERIALS:
		unique_mats[hashes_a["m:" + mat]] = true
	ok(unique_mats.size() == 8, "all 8 surface materials render distinct textures (got %d unique)" % unique_mats.size())

	# Goblin scavenged_corners differs from plain stitched
	var plain_gob: String = Materials.panel_image_hash(Color.html("#22201a"), Color.html("#e4cc78"), acc, Color.html("#c49c4a"), "plank", "stitched", false, false)
	ok(plain_gob != hashes_a["goblin"], "goblin scavenged mismatched corners distinct from plain stitched frame")

	# Structured noise_opacity / grain changes texture deterministically
	var op_lo: String = Materials.panel_image_hash(g, ink, acc, met, "vellum", "double_rule", false, false, 0.04, "fibre")
	var op_hi: String = Materials.panel_image_hash(g, ink, acc, met, "vellum", "double_rule", false, false, 0.18, "mottle")
	ok(op_lo != op_hi, "material.noise_opacity & material.grain deterministically affect panel synthesis")


func _test_multiplayer_and_rng_lint() -> void:
	var bad_tokens: PackedStringArray = [
		"randf(", "randi(", "randfn(", "randf_range(", "randi_range(", "RandomNumberGenerator",
		"/root/Player", "Player.instance", "get_player()",
	]
	for rel_path: String in ["res://ui/ui_skin.gd", "res://ui/ui_materials.gd"]:
		var txt: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path(rel_path))
		var clean := true
		var hit := ""
		for line in txt.split("\n"):
			var trimmed: String = line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			for tok: String in bad_tokens:
				if trimmed.contains(tok):
					clean = false
					hit = tok
					break
			if not clean:
				break
		ok(clean, "MULTIPLAYER_READY + determinism lint clean for %s%s" % [rel_path, "" if clean else " (found: " + hit + ")"])
