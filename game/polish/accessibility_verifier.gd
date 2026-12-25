class_name AccessibilityVerifier
extends RefCounted
## M14 Ship Quality Pack — Automated Accessibility Sign-Off Engine for RealmGDX.
##
## Audits and verifies:
##   1. All 15 live UI skins: all 13 JOB-036 skins (`UiSkin.SKIN_ORDER`) + `dark_rot` +
##      M10 `prehistoric` (`PrehistoricThemePack`) for WCAG 2.1 AA (>= 4.5:1) & AAA (>= 7.0:1)
##      body, muted, and label contrast, upright text, >= 26 px margin at 1080p, and valid fonts.
##   2. Physically grounded Colour-Vision Deficiency (CVD) simulation via Machado (2009) /
##      Brettel linear-RGB matrices (`deuteranopia`, `protanopia`, `tritanopia`) verifying:
##        - Foreground/background contrast across all 15 skins under every CVD mode.
##        - Semantic status indicator distinguishability (`market_bands`: cheap/fair/dear/scarce,
##          `vitals_bars`: health/stamina/will, `crisis_alerts`: crisis/warning/safe/info)
##          including WCAG 1.4.1 non-colour shape/symbol cues & WCAG 1.4.11 non-text contrast.
##   3. `ClientPrefsStore` accessibility settings: `accessibility.text_size` (0.85..1.50+),
##      `accessibility.motion_reduction` (`effective_head_bob == 0.0`), `accessibility.colour_blind_cues`,
##      plus live `SoundBank` + `CaptionStrip` subtitles & bark-caption verification.
##   4. `UiStrings` full catalog & M14 pseudo-localization verification (542 keys).
##   5. `InputBinder` gamepad coverage & zero-conflict audit across `data/input/actions.json`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw engine RNG calls, ZERO raw keys.

const SkinLib := preload("res://ui/ui_skin.gd")
const StringsLib := preload("res://ui/strings/ui_strings.gd")
const CaptionStripT := preload("res://audio/caption_strip.gd")
const PrehistoricPackT := preload("res://themes/prehistoric/prehistoric_pack.gd")

const WCAG_AA_TEXT := 4.5
const WCAG_AAA_TEXT := 7.0
const WCAG_AA_LARGE_OR_UI := 3.0
const MIN_CVD_COLOR_DELTA := 0.16
const MIN_EXPECTED_STRING_KEYS := 542

const CVD_MODES: PackedStringArray = ["deuteranopia", "protanopia", "tritanopia"]

## Machado et al. (2009) linear-RGB severity-1.0 dichromacy simulation matrices (row-major).
## Row sums equal 1.000 so achromatic neutrals remain invariant.
const CVD_MATRICES := {
	"protanopia": [
		[0.152286, 1.052583, -0.204868],
		[0.114503, 0.786281, 0.099216],
		[-0.003882, -0.048116, 1.051998],
	],
	"deuteranopia": [
		[0.367322, 0.860646, -0.227968],
		[0.280085, 0.672501, 0.047413],
		[-0.011820, 0.042940, 0.968881],
	],
	"tritanopia": [
		[1.255528, -0.076749, -0.178779],
		[-0.078411, 0.930809, 0.147602],
		[0.004733, 0.691367, 0.303900],
	],
}

## Non-debug world/dialogue actions that are keyboard shortcuts routed via a gamepad-bound hub/cycle.
const GAMEPAD_ROUTE_MAP := {
	"sit": "interact",
	"camera_zoom_in": "toggle_view",
	"camera_zoom_out": "toggle_view",
	"heavy_attack": "attack",
	"toggle_style": "pause",
	"stance_guard": "stance_cycle",
	"stance_flow": "stance_cycle",
	"stance_press": "stance_cycle",
	"yield": "pause",
	"spell_slot_1": "spell_radial",
	"spell_slot_2": "spell_radial",
	"spell_slot_3": "spell_radial",
	"steal": "interact",
	"rest_wait": "pause",
	"companion_order": "spell_radial",
	"warband_follow": "spell_radial",
	"warband_hold": "spell_radial",
	"warband_charge": "spell_radial",
	"warband_fall_back": "spell_radial",
	"open_journal": "open_inventory",
	"open_map": "open_inventory",
	"open_character": "open_inventory",
	"open_chronicle": "open_inventory",
	"open_companions": "open_inventory",
	"open_council": "open_inventory",
	"open_crime": "open_inventory",
	"open_market": "open_inventory",
	"open_crafting": "open_inventory",
	"open_travel": "interact",
	"open_chronicle_book": "open_inventory",
	"open_worldline": "open_inventory",
	"open_ledger": "open_inventory",
	"lock_on_switch_left": "lock_on",
	"lock_on_switch_right": "lock_on",
	"toggle_help": "pause",
	"quick_save": "pause",
	"quick_load": "pause",
	"dialogue_choice_1": "dialogue_confirm",
	"dialogue_choice_2": "dialogue_confirm",
	"dialogue_choice_3": "dialogue_confirm",
	"dialogue_choice_4": "dialogue_confirm",
	"dialogue_choice_5": "dialogue_confirm",
	"dialogue_choice_6": "dialogue_confirm",
	"dialogue_choice_7": "dialogue_confirm",
	"dialogue_choice_8": "dialogue_confirm",
	"dialogue_choice_9": "dialogue_confirm",
}


## Lane b-pad: every player page of the slice week and the actions that open, move, take, switch and close it.
## audit_gamepad_coverage checks each named action exists and has a gamepad binding (the pad path) and a key (the
## keyboard path); "ui_*" are Godot's built-in focus actions (InputBinder mirrors menu_confirm / menu_back onto them).
const PAD_PAGE_PATHS := {
	"hub": {"open": ["open_inventory"], "tabs": ["menu_tab_prev", "menu_tab_next"], "close": ["menu_back"]},
	"chronicle_book": {"open": ["open_inventory", "menu_secondary"], "tabs": ["menu_tab_prev", "menu_tab_next"],
		"scroll": ["menu_scroll_up", "menu_scroll_down"], "close": ["menu_back"]},
	"worldline": {"open": ["open_inventory", "menu_tertiary"], "scroll": ["menu_scroll_up", "menu_scroll_down"], "close": ["menu_back"]},
	"deed_and_arrest_cards": {"open": ["interact"], "close": ["menu_back"]},
	"stall_and_granary_cards": {"open": ["interact"], "close": ["menu_back"]},
	"notice_board": {"open": ["interact"], "scroll": ["menu_scroll_up", "menu_scroll_down"], "close": ["menu_back"]},
	"spell_select": {"open": ["spell_radial"]},
	"talk": {"open": ["interact"], "move": ["dialogue_prev", "dialogue_next"], "take": ["dialogue_confirm"], "close": ["dialogue_close"]},
	"character_creator": {"tabs": ["menu_tab_prev", "menu_tab_next"], "close": ["menu_back"]},
}
const PAD_FOCUS_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_cancel"]


# ==============================================================================
# Colour-Vision Deficiency (Machado 2009) Linear-RGB Simulation & Colour Metrics
# ==============================================================================

static func _srgb_to_linear(c: float) -> float:
	var cl := clampf(c, 0.0, 1.0)
	if cl <= 0.04045:
		return cl / 12.92
	return pow((cl + 0.055) / 1.055, 2.4)


static func _linear_to_srgb(c: float) -> float:
	var cl := clampf(c, 0.0, 1.0)
	if cl <= 0.0031308:
		return cl * 12.92
	return clampf(1.055 * pow(cl, 1.0 / 2.4) - 0.055, 0.0, 1.0)


## Simulates `mode` ("deuteranopia", "protanopia", "tritanopia", or "normal") on an sRGB Color.
static func simulate_cvd(col: Color, mode: String) -> Color:
	var m := mode.strip_edges().to_lower()
	if not CVD_MATRICES.has(m):
		return col
	var mat: Array = CVD_MATRICES[m]
	var lr := _srgb_to_linear(col.r)
	var lg := _srgb_to_linear(col.g)
	var lb := _srgb_to_linear(col.b)
	var r0: Array = mat[0]
	var r1: Array = mat[1]
	var r2: Array = mat[2]
	var nr := float(r0[0]) * lr + float(r0[1]) * lg + float(r0[2]) * lb
	var ng := float(r1[0]) * lr + float(r1[1]) * lg + float(r1[2]) * lb
	var nb := float(r2[0]) * lr + float(r2[1]) * lg + float(r2[2]) * lb
	return Color(_linear_to_srgb(nr), _linear_to_srgb(ng), _linear_to_srgb(nb), col.a)


static func cvd_contrast_ratio(fg: Color, bg: Color, mode: String) -> float:
	return SkinLib.contrast_ratio(simulate_cvd(fg, mode), simulate_cvd(bg, mode))


## Perceptual Euclidean distance in weighted sRGB space (Redmean approximation, [0..~1.73]).
static func perceptual_color_distance(a: Color, b: Color) -> float:
	var rmean := 0.5 * (a.r + b.r)
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	var wr := 2.0 + rmean
	var wg := 4.0
	var wb := 3.0 - rmean
	return sqrt(maxf(0.0, (wr * dr * dr + wg * dg * dg + wb * db * db) / 9.0))


## Adjusts `fg` toward `target_ink` until it meets `min_ratio` under normal AND all 3 CVD modes.
static func recommend_cvd_safe_color(
	fg: Color,
	bg: Color,
	target_ink: Color,
	min_ratio: float = WCAG_AA_TEXT
) -> Color:
	if _passes_all_cvd_contrast(fg, bg, min_ratio):
		return fg
	for step in range(1, 33):
		var c := fg.lerp(target_ink, float(step) / 32.0)
		if _passes_all_cvd_contrast(c, bg, min_ratio):
			return c
	return target_ink


static func _passes_all_cvd_contrast(fg: Color, bg: Color, min_ratio: float) -> bool:
	if SkinLib.contrast_ratio(fg, bg) < min_ratio:
		return false
	for mode: String in CVD_MODES:
		if cvd_contrast_ratio(fg, bg, mode) < min_ratio:
			return false
	return true


# ==============================================================================
# 1. Full 15-Skin WCAG AA/AAA + CVD Audit (13 JOB-036 + dark_rot + Prehistoric)
# ==============================================================================

## Audits a single resolved or raw skin Dictionary against WCAG AA/AAA & all 3 CVD matrices.
static func audit_skin_spec(spec: Dictionary, viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	var copy := spec.duplicate(true)
	var resolved := SkinLib._resolve_spec_colors(copy)
	var sid := String(resolved.get("id", "unknown"))
	var base_val := SkinLib.validate_skin_spec(resolved, viewport_h, text_scale)

	var ground: Color = resolved["ground_color"]
	var ink: Color = resolved["ink_color"]
	var muted: Color = resolved["muted_ink_color"]
	var label_ink: Color = resolved["label_ink_color"]

	var body_cr := SkinLib.contrast_ratio(ink, ground)
	var muted_cr := SkinLib.contrast_ratio(muted, ground)
	var label_cr := SkinLib.contrast_ratio(label_ink, ground)

	var errors: Array[String] = []
	for e_v in (base_val.get("errors", []) as Array):
		errors.append(String(e_v))
	if label_cr < WCAG_AA_TEXT:
		errors.append("normal label contrast %.2f:1 < %.1f:1" % [label_cr, WCAG_AA_TEXT])

	var advisories: Array[String] = []
	var cvd_metrics: Dictionary = {}
	var min_cvd_body := body_cr
	var min_cvd_muted := muted_cr
	var min_cvd_label := label_cr

	for mode: String in CVD_MODES:
		var c_body := cvd_contrast_ratio(ink, ground, mode)
		var c_muted := cvd_contrast_ratio(muted, ground, mode)
		var c_label := cvd_contrast_ratio(label_ink, ground, mode)
		min_cvd_body = minf(min_cvd_body, c_body)
		min_cvd_muted = minf(min_cvd_muted, c_muted)
		min_cvd_label = minf(min_cvd_label, c_label)
		cvd_metrics[mode] = {
			"body": snappedf(c_body, 0.01),
			"muted": snappedf(c_muted, 0.01),
			"label": snappedf(c_label, 0.01),
		}
		if c_body < WCAG_AA_TEXT:
			errors.append("%s body contrast %.2f:1 < %.1f:1" % [mode, c_body, WCAG_AA_TEXT])
		if c_muted < WCAG_AA_TEXT:
			errors.append("%s muted contrast %.2f:1 < %.1f:1" % [mode, c_muted, WCAG_AA_TEXT])
		if c_label < WCAG_AA_LARGE_OR_UI:
			errors.append("%s label contrast %.2f:1 < %.1f:1" % [mode, c_label, WCAG_AA_LARGE_OR_UI])
		elif c_label < WCAG_AA_TEXT:
			var rec_col := recommend_cvd_safe_color(label_ink, ground, ink, WCAG_AA_TEXT)
			advisories.append("%s label contrast %.2f:1 (passes Large/UI >=3.0:1; CVD-AA suggestion #%s)" % [
				mode, c_label, rec_col.to_html(false)
			])

	return {
		"ok": errors.is_empty(),
		"skin_id": sid,
		"source": String(resolved.get("source", "custom")),
		"ground_hex": String(resolved.get("ground_hex", "")),
		"ink_hex": String(resolved.get("ink_hex", "")),
		"muted_hex": String(resolved.get("muted_ink_hex", "")),
		"label_hex": "#" + label_ink.to_html(false).to_lower(),
		"body_contrast": snappedf(body_cr, 0.01),
		"muted_contrast": snappedf(muted_cr, 0.01),
		"label_contrast": snappedf(label_cr, 0.01),
		"body_aaa": body_cr >= WCAG_AAA_TEXT,
		"min_cvd_body": snappedf(min_cvd_body, 0.01),
		"min_cvd_muted": snappedf(min_cvd_muted, 0.01),
		"min_cvd_label": snappedf(min_cvd_label, 0.01),
		"cvd": cvd_metrics,
		"min_margin": int(base_val.get("min_margin", 0)),
		"errors": errors,
		"advisories": advisories,
	}


## Audits all 15 canonical skins: 13 JOB-036 fantasy skins + `dark_rot` + M10 `prehistoric`.
static func audit_all_skins(viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	var results: Array[Dictionary] = []
	var failed_skins: Array[String] = []
	var aaa_count := 0
	var min_body := 99.0
	var min_muted := 99.0
	var min_label := 99.0
	var advisory_count := 0

	# 1. All 13 JOB-036 skins
	for sid: String in SkinLib.SKIN_ORDER:
		var spec := SkinLib.get_skin_spec(sid)
		var r := audit_skin_spec(spec, viewport_h, text_scale)
		results.append(r)

	# 2. dark_rot override skin
	var dark_rot_spec := SkinLib.get_skin_spec("dark_rot")
	dark_rot_spec["id"] = "dark_rot"
	results.append(audit_skin_spec(dark_rot_spec, viewport_h, text_scale))

	# 3. M10 Prehistoric theme skin
	var pre_spec := PrehistoricPackT.get_ui_skin_spec()
	if not pre_spec.is_empty():
		pre_spec["source"] = "prehistoric_pack"
		results.append(audit_skin_spec(pre_spec, viewport_h, text_scale))
	else:
		results.append({
			"ok": false,
			"skin_id": "prehistoric_ochre",
			"errors": ["PrehistoricThemePack skin missing"],
			"advisories": [],
			"body_contrast": 0.0,
			"muted_contrast": 0.0,
			"label_contrast": 0.0,
			"body_aaa": false,
		})

	for r: Dictionary in results:
		if not bool(r.get("ok", false)):
			failed_skins.append(String(r.get("skin_id", "")))
		if bool(r.get("body_aaa", false)):
			aaa_count += 1
		min_body = minf(min_body, float(r.get("body_contrast", 0.0)))
		min_muted = minf(min_muted, float(r.get("muted_contrast", 0.0)))
		min_label = minf(min_label, float(r.get("label_contrast", 0.0)))
		advisory_count += (r.get("advisories", []) as Array).size()

	return {
		"ok": failed_skins.is_empty() and results.size() == 15,
		"skin_count": results.size(),
		"passed_count": results.size() - failed_skins.size(),
		"aaa_body_count": aaa_count,
		"failed_skins": failed_skins,
		"min_body_contrast": snappedf(min_body, 0.01),
		"min_muted_contrast": snappedf(min_muted, 0.01),
		"min_label_contrast": snappedf(min_label, 0.01),
		"advisory_count": advisory_count,
		"skins": results,
	}


# ==============================================================================
# 2. Semantic Status Indicator Distinguishability under CVD
# ==============================================================================

## Returns the canonical RealmGDX semantic status indicator groups (market bands, vitals, alerts).
static func canonical_semantic_groups() -> Array[Dictionary]:
	return [
		{
			"id": "market_bands",
			"label": "Market Price Bands (MarketScreen)",
			"bg_hex": "#1c2124",
			"min_contrast": WCAG_AA_TEXT,
			"items": [
				{"id": "cheap", "label": "CHEAP", "symbol": "▼", "hex": "#a4d8b4"},
				{"id": "fair", "label": "FAIR", "symbol": "●", "hex": "#e6dcc2"},
				{"id": "dear", "label": "DEAR", "symbol": "▲", "hex": "#f0a486"},
				{"id": "scarce", "label": "SCARCE", "symbol": "◆", "hex": "#f6d076"},
			],
		},
		{
			"id": "vitals_bars",
			"label": "HUD Vitals Bars (CVD-Safe + Shape Cues)",
			"bg_hex": "#0c0907",
			"min_contrast": WCAG_AA_LARGE_OR_UI,
			"items": [
				{"id": "health", "label": "HEALTH", "symbol": "♥", "hex": "#df5e46"},
				{"id": "stamina", "label": "STAMINA", "symbol": "⚡", "hex": "#e4b43a"},
				{"id": "will", "label": "WILL", "symbol": "✦", "hex": "#5a98e6"},
			],
		},
		{
			"id": "crisis_alerts",
			"label": "Map & Notice Crisis Alerts",
			"bg_hex": "#16110c",
			"min_contrast": WCAG_AA_LARGE_OR_UI,
			"items": [
				{"id": "crisis", "label": "CRISIS", "symbol": "!", "hex": "#e05a3a"},
				{"id": "warning", "label": "WARNING", "symbol": "▲", "hex": "#e8b440"},
				{"id": "safe", "label": "SAFE", "symbol": "●", "hex": "#72b86e"},
				{"id": "info", "label": "NOTICE", "symbol": "◆", "hex": "#6ea8e0"},
			],
		},
	]


## Audits one semantic indicator group for contrast AND CVD pairwise distinguishability.
## Fails if any item drops below `min_contrast` OR if any pair lacks BOTH distinct non-colour
## symbols AND perceptual colour separation >= `MIN_CVD_COLOR_DELTA` under any CVD mode!
static func audit_semantic_group(group: Dictionary) -> Dictionary:
	var gid := String(group.get("id", "semantic_group"))
	var bg := Color.html(String(group.get("bg_hex", "#16110c")))
	var min_cr := float(group.get("min_contrast", WCAG_AA_LARGE_OR_UI))
	var items: Array = group.get("items", []) as Array
	var errors: Array[String] = []
	var item_reports: Array[Dictionary] = []
	var symbols_seen: Dictionary = {}
	var unique_symbols := true

	for it_v in items:
		if not (it_v is Dictionary):
			continue
		var it: Dictionary = it_v
		var iid := String(it.get("id", ""))
		var sym := String(it.get("symbol", "")).strip_edges()
		var col := Color.html(String(it.get("hex", "#ffffff")))
		if sym == "" or symbols_seen.has(sym):
			unique_symbols = false
		else:
			symbols_seen[sym] = iid

		var norm_cr := SkinLib.contrast_ratio(col, bg)
		var min_cvd_cr := norm_cr
		var cvd_cr_map: Dictionary = {}
		if norm_cr < min_cr:
			errors.append("%s.%s normal contrast %.2f:1 < %.1f:1" % [gid, iid, norm_cr, min_cr])
		for mode: String in CVD_MODES:
			var c_cr := cvd_contrast_ratio(col, bg, mode)
			cvd_cr_map[mode] = snappedf(c_cr, 0.01)
			min_cvd_cr = minf(min_cvd_cr, c_cr)
			if c_cr < min_cr:
				errors.append("%s.%s %s contrast %.2f:1 < %.1f:1" % [gid, iid, mode, c_cr, min_cr])

		item_reports.append({
			"id": iid,
			"symbol": sym,
			"hex": "#" + col.to_html(false).to_lower(),
			"normal_contrast": snappedf(norm_cr, 0.01),
			"min_cvd_contrast": snappedf(min_cvd_cr, 0.01),
			"cvd_contrast": cvd_cr_map,
		})

	# Pairwise CVD distinguishability audit (colour separation + non-colour symbol fallback)
	var min_pair_delta := 9.99
	var pair_failures := 0
	for i in range(items.size()):
		for j in range(i + 1, items.size()):
			var a: Dictionary = items[i]
			var b: Dictionary = items[j]
			var ca := Color.html(String(a.get("hex", "#ffffff")))
			var cb := Color.html(String(b.get("hex", "#ffffff")))
			var sa := String(a.get("symbol", "")).strip_edges()
			var sb := String(b.get("symbol", "")).strip_edges()
			var distinct_shape := (sa != "" and sb != "" and sa != sb)
			for mode: String in CVD_MODES:
				var d := perceptual_color_distance(simulate_cvd(ca, mode), simulate_cvd(cb, mode))
				min_pair_delta = minf(min_pair_delta, d)
				if d < MIN_CVD_COLOR_DELTA and not distinct_shape:
					pair_failures += 1
					errors.append("%s pair (%s, %s) collapses under %s (delta=%.3f) without distinct shape cues" % [
						gid, String(a.get("id", "")), String(b.get("id", "")), mode, d
					])

	return {
		"ok": errors.is_empty(),
		"id": gid,
		"item_count": item_reports.size(),
		"unique_symbols": unique_symbols,
		"min_pair_cvd_delta": snappedf(min_pair_delta if min_pair_delta < 9.0 else 0.0, 0.001),
		"pair_failures": pair_failures,
		"items": item_reports,
		"errors": errors,
	}


static func audit_all_semantic_indicators() -> Dictionary:
	var groups := canonical_semantic_groups()
	var reports: Array[Dictionary] = []
	var errors: Array[String] = []
	for g: Dictionary in groups:
		var r := audit_semantic_group(g)
		reports.append(r)
		if not bool(r["ok"]):
			for e_v in (r["errors"] as Array):
				errors.append(String(e_v))
	return {
		"ok": errors.is_empty(),
		"group_count": reports.size(),
		"groups": reports,
		"errors": errors,
	}


# ==============================================================================
# 3. ClientPrefsStore Accessibility + Subtitles / Bark Captions Audit
# ==============================================================================

static func audit_client_prefs_and_captions() -> Dictionary:
	var errors: Array[String] = []
	var prefs := ClientPrefsStore.new(true)
	if prefs.pref_count() < 35:
		errors.append("ClientPrefsStore loaded only %d prefs (expected >= 35)" % prefs.pref_count())

	# A. accessibility.text_size (0.85..1.50 + 1.75 upper bound) monotonic scaling
	var scales: Array[float] = [0.85, 1.0, 1.25, 1.50, 1.75]
	var prev_body := 0
	var prev_dial := 0
	var scale_table: Array[Dictionary] = []
	for sc: float in scales:
		var sr := prefs.set_pref(0, "accessibility.text_size", sc, false)
		if not bool(sr.get("ok", false)):
			errors.append("text_size=%.2f rejected: %s" % [sc, String(sr.get("error", ""))])
			continue
		var eff_sc := float(prefs.get_pref(0, "accessibility.text_size"))
		var b_px := SkinLib.body_font_size(1080, eff_sc)
		var d_px := SkinLib.dialogue_font_size(1080, eff_sc)
		var m_px := SkinLib.content_margin_px(1080, eff_sc)
		if b_px < prev_body or d_px < prev_dial:
			errors.append("font size failed monotonicity at text_size=%.2f" % sc)
		if m_px < SkinLib.MIN_CONTENT_MARGIN_1080P:
			errors.append("content_margin %d < %d at text_size=%.2f" % [m_px, SkinLib.MIN_CONTENT_MARGIN_1080P, sc])
		prev_body = b_px
		prev_dial = d_px
		scale_table.append({"scale": sc, "body_px": b_px, "dialogue_px": d_px, "margin_px": m_px})

	# Negative control: out-of-range text_size rejected in strict mode
	var bad_ts := prefs.set_pref(0, "accessibility.text_size", 4.0, false)
	if bool(bad_ts.get("ok", true)):
		errors.append("out-of-range text_size=4.0 should have been rejected in strict mode")

	# B. accessibility.motion_reduction -> effective_head_bob == 0.0 (per-slot isolated)
	prefs.set_pref(0, "camera.head_bob", 0.90)
	prefs.set_pref(1, "camera.head_bob", 0.75)
	prefs.set_pref(0, "accessibility.motion_reduction", true)
	prefs.set_pref(1, "accessibility.motion_reduction", false)
	var bob_s0_reduced := prefs.effective_head_bob(0)
	var bob_s1_normal := prefs.effective_head_bob(1)
	if not is_zero_approx(bob_s0_reduced):
		errors.append("motion_reduction=true did not force effective_head_bob==0.0 (got %.3f)" % bob_s0_reduced)
	if absf(bob_s1_normal - 0.75) > 0.001:
		errors.append("slot 1 head_bob bled from slot 0 motion_reduction (got %.3f)" % bob_s1_normal)
	prefs.set_pref(0, "accessibility.motion_reduction", false)
	if absf(prefs.effective_head_bob(0) - 0.90) > 0.001:
		errors.append("disabling motion_reduction did not restore camera.head_bob")

	# C. accessibility.colour_blind_cues enum validation
	var cb_modes: Array[String] = ["off", "deuteranopia", "protanopia", "tritanopia", "high_contrast_symbols"]
	for cb: String in cb_modes:
		var cbr := prefs.set_pref(0, "accessibility.colour_blind_cues", cb)
		if not bool(cbr.get("ok", false)):
			errors.append("colour_blind_cues '%s' rejected" % cb)
	var bad_cb := prefs.set_pref(0, "accessibility.colour_blind_cues", "invalid_cvd_mode")
	if bool(bad_cb.get("ok", true)):
		errors.append("invalid colour_blind_cues option was not rejected")

	# D. Live SoundBank + CaptionStrip subtitles / bark captions / speaker names (zero-leak!)
	var bank := SoundBank.new()
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)
	var strip0 := CaptionStripT.new()
	var strip1 := CaptionStripT.new()
	strip0.bind(bank, 0, prefs)
	strip1.bind(bank, 1, prefs)

	prefs.set_pref(0, "accessibility.subtitles", true)
	prefs.set_pref(0, "accessibility.bark_captions", true)
	prefs.set_pref(0, "accessibility.caption_speaker_names", true)
	prefs.set_pref(1, "accessibility.subtitles", false)
	prefs.set_pref(1, "accessibility.bark_captions", false)
	strip0.sync_prefs(prefs)
	strip1.sync_prefs(prefs)

	var sub_ok := bank.emit_subtitle(0, &"dlg_inn_greet", "Warm hearth and dry bread inside.", "Marta")
	var bark_ok := bank.emit_bark_caption(0, &"bark_guard_hail", "Halt! Who goes by the north gate?", "Watchman")
	var sub_s1_blocked := bank.emit_subtitle(1, &"dlg_inn_greet", "Should not show for slot 1.", "Marta")
	if not sub_ok or not bark_ok:
		errors.append("SoundBank failed to emit subtitle or bark caption for enabled slot 0")
	if sub_s1_blocked:
		errors.append("SoundBank emitted subtitle despite slot 1 subtitles=false")
	# The HUD strip shows one caption at a time and holds the next one (docs/UI_GODOT_AUDIT_SPEC.md section 7):
	# the subtitle and the bark are both delivered when one is on screen and the other is waiting.
	var delivered0 := strip0.visible_caption_count() + (1 if strip0.has_pending_caption() else 0)
	if delivered0 != 2:
		errors.append("CaptionStrip slot 0 expected 2 captions, got %d" % delivered0)
	if strip1.visible_caption_count() != 0:
		errors.append("CaptionStrip slot 1 bled captions from slot 0 (count=%d)" % strip1.visible_caption_count())
	if strip0.contrast_ratio() < WCAG_AA_TEXT or not strip0.all_controls_upright():
		errors.append("CaptionStrip failed WCAG contrast or upright check")

	# Toggle speaker names off and verify live reformat
	prefs.set_pref(0, "accessibility.caption_speaker_names", false)
	strip0.sync_prefs(prefs)
	var cap_texts := strip0.active_caption_texts()
	if not cap_texts.is_empty() and cap_texts[0].begins_with("Marta:"):
		errors.append("CaptionStrip failed to strip speaker prefix when caption_speaker_names=false")

	# Zero-leak teardown of temporary nodes
	strip0.unbind()
	strip1.unbind()
	strip0.clear_captions()
	strip1.clear_captions()
	strip0.free()
	strip1.free()
	bank.free()

	return {
		"ok": errors.is_empty(),
		"text_scales_tested": scale_table.size(),
		"scale_table": scale_table,
		"motion_reduction_bob_zero": is_zero_approx(bob_s0_reduced),
		"colour_blind_modes_count": cb_modes.size(),
		"captions_verified": true,
		"errors": errors,
	}


# ==============================================================================
# 4. UiStrings Pseudo-Localization Verification (542 Keys)
# ==============================================================================

static func audit_ui_strings_pseudo_loc() -> Dictionary:
	var errors: Array[String] = []
	var ui := StringsLib.new(true, "en", StringsLib.DEFAULT_BASE_DIR, true)
	var table_audit := ui.audit_table("en")
	if not bool(table_audit.get("ok", false)):
		errors.append("en_ui.json table audit failed: %s" % str(table_audit.get("errors", [])))
	var total_keys := ui.key_count()
	if total_keys < MIN_EXPECTED_STRING_KEYS:
		errors.append("UiStrings key count %d < expected %d" % [total_keys, MIN_EXPECTED_STRING_KEYS])

	var expanded_ok := 0
	var placeholder_preserved := 0
	var placeholder_checked := 0
	var all_k := ui.all_keys()
	for k: String in all_k:
		ui.set_pseudo_localize(false)
		var orig := ui.tr_plural(k, 2) if ui.is_plural_key(k) else ui.tr_key(k)
		var ph_orig: PackedStringArray = StringsLib.inspect_placeholders(orig)["placeholders"]
		ui.set_pseudo_localize(true)
		var pseudo := ui.tr_plural(k, 2) if ui.is_plural_key(k) else ui.tr_key(k)
		if not pseudo.begins_with("[!!") or not pseudo.ends_with("!!]"):
			errors.append("pseudo_localize framing missing on key '%s'" % k)
			continue
		if pseudo.length() <= orig.length():
			errors.append("pseudo_localize did not expand key '%s'" % k)
			continue
		expanded_ok += 1
		if not ph_orig.is_empty():
			placeholder_checked += 1
			var all_present := true
			for ph: String in ph_orig:
				if pseudo.find("{%s}" % ph) < 0:
					all_present = false
					errors.append("pseudo_localize corrupted placeholder '{%s}' in '%s'" % [ph, k])
			if all_present:
				placeholder_preserved += 1

	ui.set_pseudo_localize(false)
	return {
		"ok": errors.is_empty(),
		"key_count": total_keys,
		"expanded_count": expanded_ok,
		"placeholder_keys_checked": placeholder_checked,
		"placeholder_keys_preserved": placeholder_preserved,
		"table_digest": String(table_audit.get("digest", "")),
		"errors": errors,
	}


# ==============================================================================
# 5. InputBinder Gamepad Coverage & Zero-Conflict Verification
# ==============================================================================

static func audit_gamepad_coverage() -> Dictionary:
	var errors: Array[String] = []
	var binder := InputBinder.new(true)
	var prefs := ClientPrefsStore.new(true)
	var total_actions := binder.action_count()
	if total_actions <= 0:
		errors.append("InputBinder loaded 0 actions")
		return {"ok": false, "errors": errors}

	# Apply slot 0 to InputMap and verify zero same-context gamepad conflicts
	var apply_res := binder.apply_slot_to_input_map(0)
	if not bool(apply_res.get("ok", false)):
		errors.append("apply_slot_to_input_map(0) failed: %s" % String(apply_res.get("error", "")))

	var direct_bound := 0
	var routed_bound := 0
	var debug_only := 0
	var conflicts: Array[String] = []
	var uncovered: Array[String] = []
	var menu_total := 0
	var menu_direct := 0
	var world_direct := 0
	var dialogue_direct := 0

	for rec: Dictionary in binder.actions_ordered:
		var aid := String(rec["id"])
		var ctxs: Array = rec["contexts"]
		var gp: Variant = rec["gamepad"]
		var is_debug_only := (ctxs.size() == 1 and String(ctxs[0]) == "debug") or String(rec.get("group", "")) == "debug"

		if "menu" in ctxs:
			menu_total += 1
		if gp != null and String(gp) != "":
			direct_bound += 1
			if "menu" in ctxs:
				menu_direct += 1
			if "world" in ctxs:
				world_direct += 1
			if "dialogue" in ctxs:
				dialogue_direct += 1

			# Validate token -> InputEvent conversion & InputMap presence
			# A layered chord ("LB+X", docs/CONTROLS.md) is valid without being one InputMap event.
			var token_ok := InputBinder.is_valid_gamepad_token(gp)
			if not InputBinder.is_pad_chord(gp):
				token_ok = token_ok and InputBinder.gamepad_token_to_event(gp) != null
			if not token_ok:
				errors.append("invalid gamepad token '%s' on '%s'" % [String(gp), aid])
			elif not InputMap.has_action(StringName(aid)):
				errors.append("InputMap missing action '%s'" % aid)

			# Verify ZERO same-context gamepad conflicts
			var conf := binder.find_gamepad_conflict(0, aid, gp)
			if conf != "":
				conflicts.append("%s <-> %s (%s)" % [aid, conf, String(gp)])
				errors.append("same-context gamepad conflict: %s vs %s on %s" % [aid, conf, String(gp)])
		elif is_debug_only:
			debug_only += 1
		else:
			# Verify every non-debug shortcut action has a verified gamepad-bound route
			if GAMEPAD_ROUTE_MAP.has(aid):
				var hub_id := String(GAMEPAD_ROUTE_MAP[aid])
				var hub_def := binder.get_action_def(hub_id)
				if hub_def.is_empty() or hub_def.get("gamepad", null) == null:
					uncovered.append(aid)
					errors.append("action '%s' gamepad route '%s' is not gamepad-bound" % [aid, hub_id])
				else:
					routed_bound += 1
			else:
				uncovered.append(aid)
				errors.append("gameplay/menu action '%s' lacks direct or routed gamepad binding" % aid)

	if menu_total == 0 or menu_direct != menu_total:
		errors.append("menu context gamepad direct coverage incomplete (%d/%d)" % [menu_direct, menu_total])

	# Lane b-pad: each slice page has a pad path and a keyboard path, and focus answers the pad.
	var pad_pages_ok := 0
	for page: String in PAD_PAGE_PATHS.keys():
		var spec: Dictionary = PAD_PAGE_PATHS[page]
		var page_ok := true
		for role: String in spec.keys():
			for aid_v: Variant in spec[role]:
				var def := binder.get_action_def(String(aid_v))
				if def.is_empty() or def.get("gamepad", null) == null or (def.get("default_keys", []) as Array).is_empty():
					page_ok = false
					errors.append("pad page '%s': %s action '%s' lacks a gamepad or keyboard binding" % [page, role, String(aid_v)])
		if page_ok:
			pad_pages_ok += 1
	for ui_act: StringName in PAD_FOCUS_ACTIONS:
		var has_pad := false
		if InputMap.has_action(ui_act):
			for ev: InputEvent in InputMap.action_get_events(ui_act):
				has_pad = has_pad or ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if not has_pad:
			errors.append("focus action '%s' has no gamepad event (pad A / B / d-pad cannot drive focused controls)" % ui_act)

	# Verify hold-to-toggle accessibility actions sync cleanly from ClientPrefsStore
	var toggle_actions := binder.get_toggleable_hold_actions()
	for ta: String in toggle_actions:
		prefs.set_pref(0, "input.toggle_" + ta, true)
	var sync_res := binder.sync_from_client_prefs(0, prefs)
	if not bool(sync_res.get("ok", false)) or int(sync_res.get("synced_toggle_actions", 0)) != toggle_actions.size():
		errors.append("hold-to-toggle sync mismatch with ClientPrefsStore")

	# Negative control: conflicting gamepad rebind MUST be rejected cleanly
	var conflict_rebind := binder.rebind_gamepad(0, "dodge", "JOY_BUTTON_A", false)
	if bool(conflict_rebind.get("ok", true)) or String(conflict_rebind.get("code", "")) != "conflict":
		errors.append("InputBinder failed to reject conflicting gamepad rebind (dodge -> JOY_BUTTON_A)")

	return {
		"ok": errors.is_empty(),
		"total_actions": total_actions,
		"direct_gamepad_bound": direct_bound,
		"routed_gamepad_bound": routed_bound,
		"debug_only_actions": debug_only,
		"menu_direct_coverage": "%d/%d" % [menu_direct, menu_total],
		"world_direct_count": world_direct,
		"dialogue_direct_count": dialogue_direct,
		"toggleable_hold_count": toggle_actions.size(),
		"conflict_count": conflicts.size(),
		"uncovered_actions": uncovered,
		"pad_pages": "%d/%d" % [pad_pages_ok, PAD_PAGE_PATHS.size()],
		"errors": errors,
	}


# ==============================================================================
# Full Consolidated M14 Accessibility Sign-Off Run
# ==============================================================================

static func run_full_audit(viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	var skins := audit_all_skins(viewport_h, text_scale)
	var semantics := audit_all_semantic_indicators()
	var prefs_caps := audit_client_prefs_and_captions()
	var strings := audit_ui_strings_pseudo_loc()
	var gamepad := audit_gamepad_coverage()

	var all_ok := (
		bool(skins["ok"])
		and bool(semantics["ok"])
		and bool(prefs_caps["ok"])
		and bool(strings["ok"])
		and bool(gamepad["ok"])
	)
	var summary := {
		"ok": all_ok,
		"skins": skins,
		"semantics": semantics,
		"prefs_and_captions": prefs_caps,
		"ui_strings": strings,
		"gamepad": gamepad,
	}
	summary["digest"] = RealmRng.hash_variant(summary)
	return summary
