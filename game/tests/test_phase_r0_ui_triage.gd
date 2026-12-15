extends SceneTree
## Phase R0 Emergency Broken-UI Triage & Claude Audit Brief Verification Suite.
##
## Run TWICE headless and assert 0 failures, 0 leaked orphan nodes, and bit-identical SHA-256 digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/test_phase_r0_ui_triage.gd

const CaptionStripT := preload("res://audio/caption_strip.gd")
const UiMaterialsT := preload("res://ui/ui_materials.gd")
const UiSkinT := preload("res://ui/ui_skin.gd")
const ValleyHudT := preload("res://scenes/valley/valley_hud.gd")
const NoticeToastBarT := preload("res://ui/notice_toast_bar.gd")

const TEST_VIEWPORTS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1080),
]

var _passed: int = 0
var _failed: int = 0
var _digest_parts: PackedStringArray = []
var _base_orphans: int = 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "", token: String = "") -> void:
	_digest_parts.append("%s|%s|%s" % [gid, "1" if cond else "0", token])
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _settle(frames: int = 3) -> void:
	for _i in frames:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


static func _is_upright(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return true
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _is_upright(ch):
			return false
	return true


static func _rect_in_bounds(r: Rect2, vs: Vector2, pad_x: float, pad_top: float, pad_bottom: float) -> bool:
	return (
		r.size.x > 0.0
		and r.size.y > 0.0
		and r.position.x >= pad_x - 0.5
		and r.position.y >= pad_top - 0.5
		and (r.position.x + r.size.x) <= (vs.x - pad_x + 0.5)
		and (r.position.y + r.size.y) <= (vs.y - pad_bottom + 0.5)
	)


func _run() -> void:
	print("==========================================================================")
	print("PHASE R0 UI TRIAGE -- MULTI-RES LAYOUT, CALM MATERIALS & CLAUDE BRIEF SUITE")
	print("==========================================================================")

	await _settle(2)
	_base_orphans = _orphan_count()

	await _test_caption_strip_multires()
	_test_ui_materials_no_checkerboard()
	await _test_valley_hud_multires()
	await _test_notice_toast_bar_multires()
	_test_project_godot_stretch()
	_test_claude_audit_brief()

	if root != null:
		root.size = Vector2i(1600, 900)
	await _settle(4)
	var orphan_delta := _orphan_count() - _base_orphans
	_gate(
		"R0-08",
		orphan_delta == 0,
		"Full Phase R0 UI triage suite leaves 0 leaked orphan nodes",
		"baseline=%d final=%d delta=%d" % [_base_orphans, _orphan_count(), orphan_delta],
		"orph=%d" % orphan_delta
	)

	var digest := "\n".join(_digest_parts).sha256_text()
	print("==========================================================================")
	print("PHASE_R0_UI_TRIAGE_DIGEST=%s" % digest)
	print("PHASE_R0_UI_TRIAGE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------------------
# 1. CaptionStrip Multi-Resolution Compactness & Safe-Zone Regression
# ------------------------------------------------------------------------------

func _make_test_viewport(vp_sz: Vector2i) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = vp_sz
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(sv)
	return sv


func _free_test_viewport(sv: SubViewport) -> void:
	if sv != null and is_instance_valid(sv):
		if sv.get_parent() != null:
			sv.get_parent().remove_child(sv)
		sv.free()


func _test_caption_strip_multires() -> void:
	print("\n-- 1. CaptionStrip Compact Floating Pill Across 4 Resolutions (720p..2560x1080) --")
	var one_line_ok := true
	var three_line_ok := true
	var max_one_h := 0.0
	var max_three_h := 0.0
	var max_ratio_pct := 0.0
	var tok_parts: PackedStringArray = []

	for vp_sz: Vector2i in TEST_VIEWPORTS:
		var sv := _make_test_viewport(vp_sz)
		await _settle(2)
		var vs := Vector2(vp_sz)

		var strip: CaptionStrip = CaptionStripT.new()
		strip.set_anchors_preset(Control.PRESET_FULL_RECT)
		sv.add_child(strip)
		await _settle(2)

		# Single 1-line bark observed in live playtest Photo #2
		strip.push_caption(&"bark_merchant", "Fine goods, fair weight.", SoundBank.BUS_VOICE, "merchant", false)
		await _settle(3)
		var r1 := strip.panel_rect()
		var pct1 := (r1.size.y / vs.y) * 100.0
		var pill_sb: StyleBox = strip._panel.get_theme_stylebox(&"panel", &"PanelContainer") if strip._panel != null else null
		max_one_h = maxf(max_one_h, r1.size.y)
		max_ratio_pct = maxf(max_ratio_pct, pct1)
		var ok1 := (
			(pill_sb != null)
			and r1.size.y > 20.0
			and r1.size.y <= 48.0
			and pct1 <= 15.0
			and _rect_in_bounds(r1, vs, 20.0, 20.0, 20.0)
			and strip.active_caption_texts() == ["Merchant: Fine goods, fair weight."]
			and strip._line_lbl.get_line_count() == 1
			and absf((r1.position.x + r1.size.x * 0.5) - vs.x * 0.5) <= 2.0
			and strip.all_controls_upright()
			and strip.all_controls_non_focus_stealing()
			and strip.contrast_ratio() >= UiSkinT.MIN_WCAG_BODY_CONTRAST
		)
		if not ok1:
			one_line_ok = false
			printerr("    CaptionStrip 1-line FAIL at %s: rect=%s pct=%.1f%%" % [str(vp_sz), str(r1), pct1])

		# 3 lines at once: still one pill, one line; spoken dialogue takes it from the bark
		strip.push_caption(&"bark_guard", "Keep your steel sheathed in the square.", SoundBank.BUS_VOICE, "guard", false)
		strip.push_caption(&"dlg_marta", "Warm broth on the hearth if the wind bites.", SoundBank.BUS_VOICE, "Marta", true)
		await _settle(3)
		var r3 := strip.panel_rect()
		var pct3 := (r3.size.y / vs.y) * 100.0
		max_three_h = maxf(max_three_h, r3.size.y)
		max_ratio_pct = maxf(max_ratio_pct, pct3)
		var ok3 := (
			is_equal_approx(r3.size.y, r1.size.y)
			and r3.size.y <= 48.0
			and pct3 <= 15.0
			and _rect_in_bounds(r3, vs, 20.0, 20.0, 20.0)
			and strip.visible_caption_count() == 1
			and strip.active_caption_texts() == ["Marta: Warm broth on the hearth if the wind bites."]
			and strip._line_lbl.get_line_count() == 1
			and strip.all_controls_upright()
			and strip.all_controls_non_focus_stealing()
		)
		if not ok3:
			three_line_ok = false
			printerr("    CaptionStrip 3-line FAIL at %s: rect=%s pct=%.1f%%" % [str(vp_sz), str(r3), pct3])

		tok_parts.append("%dx%d:%.0f/%.0f" % [vp_sz.x, vp_sz.y, r1.size.y, r3.size.y])

		strip.clear_captions()
		sv.remove_child(strip)
		strip.free()
		_free_test_viewport(sv)
		await _settle(2)

	_gate(
		"R0-01",
		one_line_ok,
		"CaptionStrip 1-line bark ('merchant: Fine goods, fair weight.') shows as 'Merchant: ...' on one line in a <=48px pill, 20px inside every edge, across 4 viewports",
		"max_1line_h=%.1fpx" % max_one_h,
		"1L=%.0f" % max_one_h
	)
	_gate(
		"R0-02",
		three_line_ok,
		"CaptionStrip given 3 lines at once still shows one one-line pill <=48px (dialogue wins) across 4 viewports",
		"max_3line_h=%.1fpx max_vp_pct=%.1f%%" % [max_three_h, max_ratio_pct],
		",".join(tok_parts)
	)


# ------------------------------------------------------------------------------
# 2. UiMaterials Calm Micro-Grain & Zero-Checkerboard Verification
# ------------------------------------------------------------------------------

static func _center_tile_luma_stats(img: Image) -> Dictionary:
	var margin := UiMaterialsT.SLICE_MARGIN
	var span := UiMaterialsT.CENTER_SPAN
	var n := span * span
	var lumas := PackedFloat32Array()
	lumas.resize(n)
	var sum := 0.0
	var lo := 1.0
	var hi := 0.0
	var quad_sums := [0.0, 0.0, 0.0, 0.0]
	var quad_cnts := [0, 0, 0, 0]
	var idx := 0
	for ty in span:
		for tx in span:
			var c := img.get_pixel(margin + tx, margin + ty)
			var lum := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			lumas[idx] = lum
			idx += 1
			sum += lum
			if lum < lo:
				lo = lum
			if lum > hi:
				hi = lum
			var q := (1 if (tx / 24) % 2 == 1 else 0) + (2 if (ty / 24) % 2 == 1 else 0)
			quad_sums[q] = float(quad_sums[q]) + lum
			quad_cnts[q] = int(quad_cnts[q]) + 1
	var mean := sum / float(n)
	var var_sum := 0.0
	for v: float in lumas:
		var d := v - mean
		var_sum += d * d
	var stddev := sqrt(var_sum / float(n))
	var q_lo := 1.0
	var q_hi := 0.0
	for q in 4:
		var qm := float(quad_sums[q]) / float(maxi(1, int(quad_cnts[q])))
		q_lo = minf(q_lo, qm)
		q_hi = maxf(q_hi, qm)
	return {
		"mean": mean,
		"stddev": stddev,
		"spread": hi - lo,
		"quad_spread": q_hi - q_lo,
	}


func _test_ui_materials_no_checkerboard() -> void:
	print("\n-- 2. UiMaterials Calm Micro-Grain (Zero Quilted Checkerboard), WCAG & Determinism --")
	UiSkinT.clear_cache()

	var skins_to_check := ["neutral", "hearthfolk", "dark"]
	var stats_ok := true
	var detail_parts: PackedStringArray = []
	var hash_a: Dictionary = {}

	for sid: String in skins_to_check:
		var spec := UiSkinT.get_skin_spec(sid)
		var img := UiMaterialsT.get_panel_image(
			spec["ground_color"], spec["ink_color"], spec["accent_color"], spec["metal_color"],
			String(spec["material"]), String(spec["frame"]),
			bool(spec.get("scavenged_corners", false)), bool(spec.get("iron_rivets", false)),
			float(spec.get("material_noise_opacity", -1.0)), String(spec.get("material_grain", ""))
		)
		var st := _center_tile_luma_stats(img)
		var sd := float(st["stddev"])
		var sp := float(st["spread"])
		var qs := float(st["quad_spread"])
		if not (sd < 0.025 and sp < 0.09 and qs < 0.015):
			stats_ok = false
		detail_parts.append("%s(sd=%.4f,sp=%.4f,qs=%.4f)" % [sid, sd, sp, qs])
		hash_a[sid] = UiMaterialsT.panel_image_hash(
			spec["ground_color"], spec["ink_color"], spec["accent_color"], spec["metal_color"],
			String(spec["material"]), String(spec["frame"]),
			bool(spec.get("scavenged_corners", false)), bool(spec.get("iron_rivets", false)),
			float(spec.get("material_noise_opacity", -1.0)), String(spec.get("material_grain", ""))
		)

	# Determinism parity after cache clear + 13/13 WCAG AA + 8/8 distinct material hashes
	UiSkinT.clear_cache()
	var det_ok := true
	for sid: String in skins_to_check:
		var spec := UiSkinT.get_skin_spec(sid)
		var h2 := UiMaterialsT.panel_image_hash(
			spec["ground_color"], spec["ink_color"], spec["accent_color"], spec["metal_color"],
			String(spec["material"]), String(spec["frame"]),
			bool(spec.get("scavenged_corners", false)), bool(spec.get("iron_rivets", false)),
			float(spec.get("material_noise_opacity", -1.0)), String(spec.get("material_grain", ""))
		)
		if h2 != String(hash_a[sid]):
			det_ok = false

	var wcag_count := 0
	for sid: String in UiSkinT.known_skin_ids():
		var val := UiSkinT.validate_skin_spec(UiSkinT.get_skin_spec(sid), 1080, 1.0)
		if bool(val["ok"]) and float(val["contrast"]) >= 4.5:
			wcag_count += 1

	var mat_hashes: Dictionary = {}
	for m: String in UiMaterialsT.MATERIALS:
		mat_hashes[UiMaterialsT.panel_image_hash(Color.html("#e2d6ba"), Color.html("#221e1a"), Color.html("#7a2a22"), Color.html("#9a7632"), m, "double_rule")] = true

	var ok_mat := stats_ok and det_ok and wcag_count == 13 and mat_hashes.size() == 8
	_gate(
		"R0-03",
		ok_mat,
		"UiMaterials neutral leather, hearthfolk vellum & dark stone center tiles stay calm (stddev<0.025, spread<0.09, zero checkerboard) with 13/13 WCAG & deterministic SHA-256",
		"%s wcag=%d/13 mats=%d/8" % [" ".join(detail_parts), wcag_count, mat_hashes.size()],
		"%s|%d|%d" % [String(hash_a["neutral"]).substr(0, 12), wcag_count, mat_hashes.size()]
	)


# ------------------------------------------------------------------------------
# 3. ValleyHUD Multi-Resolution Safe-Zone & Zero Left-Edge Clipping
# ------------------------------------------------------------------------------

func _test_valley_hud_multires() -> void:
	print("\n-- 3. ValleyHUD Bottom-Left Vitals, Weapon Slots & Banners Strictly Inside Safe Zone --")
	var all_ok := true
	var min_left_x := 9999.0
	var max_toast_h := 0.0
	var tok_parts: PackedStringArray = []

	for vp_sz: Vector2i in TEST_VIEWPORTS:
		var sv := _make_test_viewport(vp_sz)
		await _settle(2)
		var vs := Vector2(vp_sz)

		var hud: ValleyHUD = ValleyHudT.new()
		sv.add_child(hud)
		await _settle(2)

		hud.set_weapon_loadout(1, ["Sword", "Dane Axe", "Bow", "Staff"], "Arming Sword & Heater Shield")
		hud.set_vitals(0.85, 0.72, 0.90, "Arming Sword & Heater Shield", true, false, false, "Chilled")
		hud.show_prompt("[E] Speak with Marta at the Sunken Flagon")
		hud.show_location_banner("Belorgard", "Golden Afternoon", 3.5)
		hud.show_toast("Journey saved safely in Belorgard before dusk, with all deeds recorded in the ledger.", 3.5)
		await _settle(3)

		var vitals_r := hud._vitals_box.get_global_rect()
		var compass_r := hud._compass_ribbon.get_global_rect()
		var prompt_r := hud._prompt_panel.get_global_rect()
		var loc_r := hud._location_banner.get_global_rect()
		var toast_r := hud._status_toast_panel.get_global_rect()

		min_left_x = minf(min_left_x, vitals_r.position.x)
		max_toast_h = maxf(max_toast_h, toast_r.size.y)

		var vp_ok := (
			_rect_in_bounds(vitals_r, vs, 20.0, 20.0, 20.0)
			and _rect_in_bounds(compass_r, vs, 20.0, 20.0, 20.0)
			and _rect_in_bounds(prompt_r, vs, 20.0, 20.0, 20.0)
			and _rect_in_bounds(loc_r, vs, 20.0, 20.0, 20.0)
			and _rect_in_bounds(toast_r, vs, 20.0, 20.0, 20.0)
			and toast_r.size.y <= 96.0
			and _is_upright(hud)
		)
		if not vp_ok:
			all_ok = false
			printerr("    ValleyHUD FAIL at %s: vitals=%s compass=%s prompt=%s loc=%s toast=%s" % [
				str(vp_sz), str(vitals_r), str(compass_r), str(prompt_r), str(loc_r), str(toast_r)
			])
		tok_parts.append("%dx%d:x=%.0f" % [vp_sz.x, vp_sz.y, vitals_r.position.x])

		sv.remove_child(hud)
		hud.free()
		_free_test_viewport(sv)
		await _settle(2)

	_gate(
		"R0-04",
		all_ok,
		"ValleyHUD vitals ('ARMING SWORD & HEATER SHIELD' + 'Chilled' + 4 slots), compass, prompt & toast stay 100% inside safe zone across 4 viewports",
		"min_vitals_x=%.1fpx max_toast_h=%.1fpx" % [min_left_x, max_toast_h],
		",".join(tok_parts)
	)


# ------------------------------------------------------------------------------
# 4. NoticeToastBar Multi-Resolution Compact Cards & Arrival Digest Regression
# ------------------------------------------------------------------------------

func _test_notice_toast_bar_multires() -> void:
	print("\n-- 4. NoticeToastBar Compact Multi-Sentence Cards & Arrival Digest Across 4 Resolutions --")
	var all_ok := true
	var max_card_h := 0.0
	var max_digest_h := 0.0
	var tok_parts: PackedStringArray = []

	for vp_sz: Vector2i in TEST_VIEWPORTS:
		var sv := _make_test_viewport(vp_sz)
		await _settle(2)
		var vs := Vector2(vp_sz)

		var feed := NoticeFeed.new(true)
		feed.register_slot(0)

		var bar: NoticeToastBar = NoticeToastBarT.new()
		bar.auto_poll = false
		bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		sv.add_child(bar)
		await _settle(2)
		bar.bind_feed(feed, 0)

		feed.push_deed(0, "Arson", {
			"is_actor": true,
			"witnessed": true,
			"settlement_id": 10,
			"now_ms": 5000,
			"player_caused": true,
			"text": "The miller's watchmen saw sparks rise from the dry barn eaves along the east highroad, and riders carry word toward Belorgard.",
		})
		feed.push_deed(0, "Theft", {
			"is_actor": true,
			"witnessed": true,
			"settlement_id": 10,
			"now_ms": 12000,
			"player_caused": true,
			"text": "A merchant's coinbox was lifted beside the market well while the tavern bells struck dusk and the bailiff took testimony.",
		})
		bar.poll(12000)

		var digest_items: Array = []
		for i in 5:
			digest_items.append({
				"text": "Season news #%d: Caravans along the stone bridge report fair wool trade and quiet roads since your last visit." % (i + 1),
				"player_caused": (i == 4),
			})
		bar.show_arrival_digest(digest_items, "Belorgard", "hearthfolk")
		await _settle(3)

		var cards_ok := bar._active_toasts.size() == 2
		for rec: Dictionary in bar._active_toasts:
			var card: PanelContainer = rec.get("card", null)
			if card == null or not is_instance_valid(card):
				cards_ok = false
				continue
			max_card_h = maxf(max_card_h, card.size.y)
			if card.size.y < 44.0 or card.size.y > 140.0:
				cards_ok = false
				printerr("    NoticeToast card height FAIL at %s: size=%s" % [str(vp_sz), str(card.size)])

		var stack_r := bar._toast_stack.get_global_rect()
		var digest_r := bar._digest_panel.get_global_rect()
		max_digest_h = maxf(max_digest_h, digest_r.size.y)

		var vp_ok := (
			cards_ok
			and _rect_in_bounds(stack_r, vs, 20.0, 20.0, 20.0)
			and _rect_in_bounds(digest_r, vs, 20.0, 20.0, 20.0)
			and digest_r.size.y <= 390.0
			and _is_upright(bar)
		)
		if not vp_ok:
			all_ok = false
			printerr("    NoticeToastBar FAIL at %s: stack=%s digest=%s" % [str(vp_sz), str(stack_r), str(digest_r)])

		tok_parts.append("%dx%d:dh=%.0f" % [vp_sz.x, vp_sz.y, digest_r.size.y])

		bar.clear_toasts()
		bar.dismiss_arrival_digest()
		sv.remove_child(bar)
		bar.free()
		_free_test_viewport(sv)
		await _settle(2)

	_gate(
		"R0-05",
		all_ok,
		"NoticeToastBar multi-sentence cards (<=140px) & 5-line ArrivalDigestBanner stay compact and inside safe bounds across 4 viewports",
		"max_card_h=%.1fpx max_digest_h=%.1fpx" % [max_card_h, max_digest_h],
		",".join(tok_parts)
	)


# ------------------------------------------------------------------------------
# 5. project.godot Responsive Display Stretch Settings
# ------------------------------------------------------------------------------

func _test_project_godot_stretch() -> void:
	print("\n-- 5. game/project.godot Responsive canvas_items Stretch Settings --")
	var proj_path := ProjectSettings.globalize_path("res://project.godot")
	var raw := FileAccess.get_file_as_string(proj_path) if FileAccess.file_exists(proj_path) else ""
	var has_mode := raw.find('window/stretch/mode="canvas_items"') >= 0
	var has_aspect := raw.find('window/stretch/aspect="keep_height"') >= 0
	var ps_mode := String(ProjectSettings.get_setting("display/window/stretch/mode", ""))
	var ps_aspect := String(ProjectSettings.get_setting("display/window/stretch/aspect", ""))
	var root_vis := root.get_visible_rect().size if root != null else Vector2.ZERO
	var finite_ok := is_finite(root_vis.x) and is_finite(root_vis.y) and root_vis.x > 0.0 and root_vis.y > 0.0
	var ok_cfg := has_mode and has_aspect and ps_mode == "canvas_items" and ps_aspect == "keep_height" and finite_ok
	_gate(
		"R0-06",
		ok_cfg,
		"game/project.godot configures window/stretch/mode='canvas_items' and aspect='keep_height' (ultrawide-safe & headless NaN-free)",
		"mode=%s aspect=%s headless_vis=%s" % [ps_mode, ps_aspect, str(root_vis)],
		"%s|%s" % [ps_mode, ps_aspect]
	)


# ------------------------------------------------------------------------------
# 6. docs/CLAUDE_VISUAL_AUDIT_BRIEF.md Completeness Verification
# ------------------------------------------------------------------------------

func _test_claude_audit_brief() -> void:
	print("\n-- 6. docs/CLAUDE_VISUAL_AUDIT_BRIEF.md Presence & 5 Audit Packages --")
	var repo_root := ProjectSettings.globalize_path("res://").simplify_path().get_base_dir()
	var brief_path := repo_root.path_join("docs/CLAUDE_VISUAL_AUDIT_BRIEF.md")
	var exists := FileAccess.file_exists(brief_path)
	var txt := FileAccess.get_file_as_string(brief_path) if exists else ""
	var required_tokens := [
		"Package A",
		"Package B",
		"Package C",
		"Package D",
		"Package E",
		"VOXEL_WORLD_OVERHAUL_SPEC.md",
		"VOXEL_GEAR_SPEC.md",
		"UI_GODOT_AUDIT_SPEC.md",
		"COMBAT_CONTROLS_AUDIT_SPEC.md",
		"AI_BEHAVIOR_AUDIT_SPEC.md",
		"12-Shot",
	]
	var missing: PackedStringArray = []
	for tok: String in required_tokens:
		if txt.find(tok) < 0:
			missing.append(tok)
	var ok_brief := exists and missing.is_empty() and txt.length() >= 4000
	_gate(
		"R0-07",
		ok_brief,
		"docs/CLAUDE_VISUAL_AUDIT_BRIEF.md exists with all 5 Audit Packages (A..E) & 12-Shot Visual Gate",
		"chars=%d missing=%s" % [txt.length(), str(missing)],
		"ok=%s|miss=%d" % [str(ok_brief), missing.size()]
	)
