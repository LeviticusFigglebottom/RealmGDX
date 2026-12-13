extends SceneTree
## Headless verification suite for UiSkin, UiMaterials, and bundled SIL OFL fonts.
## Run with:
##   godot --headless --path game --script res://ui/tests/test_ui_skin.gd
## Exit code = number of failures.

const SkinLib := preload("res://ui/ui_skin.gd")
const Materials := preload("res://ui/ui_materials.gd")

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
	_test_negative_contrast_control()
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
	ok(fonts.size() >= 13, "at least 13 bundled fonts in manifest (got %d)" % fonts.size())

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
	for sid: String in ids:
		var spec: Dictionary = SkinLib.get_skin_spec(sid)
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
		ok(th != null, "skin '%s' builds Theme" % sid)
		var sb: StyleBox = th.get_stylebox("panel", "PanelContainer")
		ok(sb is StyleBoxTexture, "skin '%s' PanelContainer uses StyleBoxTexture" % sid)
		var sbt := sb as StyleBoxTexture
		ok(sbt.texture != null and sbt.texture.get_width() == Materials.TEX_SIZE, "skin '%s' has %dpx procedural texture" % [sid, Materials.TEX_SIZE])
		ok(
			sbt.content_margin_left >= 26.0
			and sbt.content_margin_right >= 26.0
			and sbt.content_margin_top >= 26.0
			and sbt.content_margin_bottom >= 26.0,
			"skin '%s' content_margin >= 26 px at 1080p (got %.0f)" % [sid, sbt.content_margin_left]
		)
		var title_f: Font = th.get_font("font", "TitleLabel")
		var label_f: Font = th.get_font("font", "SectionLabel")
		var body_f: Font = th.get_font("font", "Label")
		ok(title_f != null and label_f != null and body_f != null, "skin '%s' sets TitleLabel, SectionLabel, and body Label fonts" % sid)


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


func _test_scaling_and_margins() -> void:
	var b1080: int = SkinLib.body_font_size(1080, 1.0)
	var d1080: int = SkinLib.dialogue_font_size(1080, 1.0)
	var l1080: int = SkinLib.label_font_size(1080, 1.0)
	ok(b1080 >= 17 and b1080 <= 23, "1080p body font size in 17..23 px (got %d)" % b1080)
	ok(d1080 == 27, "1080p dialogue font size matches vs.y/40 == 27 (got %d)" % d1080)
	ok(l1080 >= 11 and l1080 <= 14, "1080p Cinzel label size in 11..14 px (got %d)" % l1080)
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
	ok(String(spec.get("source", "")) == json_path, "external JSON skin loaded from json_dir")
	ok(String(spec.get("frame", "")) == "meander", "JOB-036 'frame_kind' overrides fallback frame")
	ok(String(spec.get("material", "")) == "plaster", "external JSON overrides material")
	ok(String(spec.get("title_font", "")) == "res://fonts/Cinzel-Bold.ttf", "JOB-036 'display_font' overrides fallback font")
	ok((spec["ground_color"] as Color).to_html(false) == "f0e8d4", "external JSON overrides ground color")

	var th: Theme = SkinLib.build_theme("hearthfolk", 1.0, 1080, tmp_dir)
	ok(String(th.get_meta("frame")) == "meander" and String(th.get_meta("material")) == "plaster", "Theme built from external JSON carries overridden metadata")

	# Also test palette-group-only resolution (no *_hex fields!)
	var pal_path: String = tmp_dir.path_join("paltest.json")
	var pal_payload := {
		"id": "paltest",
		"register": "whimsical",
		"ground": "linen",
		"ink": "black",
		"accent": "madder",
		"metal": "brass",
		"material": "vellum",
		"frame": "double_rule",
		"title_font": "res://fonts/IMFellEnglishSC-Regular.ttf",
	}
	var pf := FileAccess.open(pal_path, FileAccess.WRITE)
	pf.store_string(JSON.stringify(pal_payload, "  "))
	pf.close()
	var pspec: Dictionary = SkinLib.get_skin_spec("paltest", tmp_dir)
	var pval: Dictionary = SkinLib.validate_skin_spec(pspec)
	ok(bool(pval["ok"]), "palette-group-only JSON resolves via VoxelPalette/_shared.json and passes WCAG (contrast=%.2f)" % float(pval["contrast"]))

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

	# Ensure all 5 frames produce distinct images and all 8 materials produce distinct images
	var unique_frames: Dictionary = {}
	for frm: String in Materials.FRAMES:
		unique_frames[hashes_a["f:" + frm]] = true
	ok(unique_frames.size() == 5, "all 5 frame styles render distinct textures (got %d unique)" % unique_frames.size())

	var unique_mats: Dictionary = {}
	for mat: String in Materials.MATERIALS:
		unique_mats[hashes_a["m:" + mat]] = true
	ok(unique_mats.size() == 8, "all 8 surface materials render distinct textures (got %d unique)" % unique_mats.size())

	# Goblin scavenged_corners differs from plain stitched
	var plain_gob: String = Materials.panel_image_hash(Color.html("#22201a"), Color.html("#e4cc78"), acc, Color.html("#c49c4a"), "plank", "stitched", false, false)
	ok(plain_gob != hashes_a["goblin"], "goblin scavenged mismatched corners distinct from plain stitched frame")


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
