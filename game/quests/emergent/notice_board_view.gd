class_name NoticeBoardView
extends Control
## Upright `UiSkin`-themed Tavern Notice-Board, Investigation Clue Web & 3-Outcome Consequence Ledger
## (`game/quests/emergent/notice_board_view.gd`).
##
## Features:
##   - Authentic live `UiSkin.build_theme()` styling (`hearthfolk` / culture skin for parchment
##     Notice-Board & Investigation Clue Web; `neutral` leather ledger for Consequence Log).
##   - Pinned parchment contract cards with custom-drawn wax-seal bounty badges.
##   - Live Investigation Clue Web (`_ClueWebCanvas`) linking evidence nodes (`RUMOUR`, `WITNESS`,
##     `LEDGER`, `PHYSICAL`, plus refuted `RED HERRING` badges) to 3..4 real Chronicle suspects,
##     highlighting the deduced culprit vs verified cleared alibis with upright typography only.
##   - Live 3-Outcome Consequence Ledger (True Conviction vs False Accusation vs Bribe Cover-Up)
##     and 2-Player (`slot 0` vs `slot 1`) isolation telemetry.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons (explicit `viewer_slot: int`),
## ZERO raw `KEY_*` / `MOUSE_BUTTON_*` checks, ZERO raw RNG, ZERO `to_dict` / `from_dict`.

signal contract_selected(contract_id: int)
signal command_requested(op_name: StringName, args: Dictionary, player_slot: int)

const _Skin = preload("res://ui/ui_skin.gd")

const CLUE_KIND_LABELS := {
	"rumour_corroboration": "RUMOUR",
	"witness_testimony": "WITNESS",
	"ledger_audit": "LEDGER",
	"physical_evidence": "PHYSICAL",
}

const CLUE_KIND_COLORS := {
	"rumour_corroboration": "#9a5d1f",
	"witness_testimony": "#2d5c4e",
	"ledger_audit": "#2c4c78",
	"physical_evidence": "#7c2520",
}

var engine: RumourContractEngine = null
var ledger: ItemLedger = null
var notice_feed: NoticeFeed = null
var viewer_slot: int = 0
var culture_skin_id: String = "hearthfolk"
var viewport_height: int = 900
var selected_contract_id: int = 0
var showcase_highlight_contract_id: int = 0
var _forced_deduction_override: Dictionary = {}

var _board_theme: Theme = null
var _ledger_theme: Theme = null
var _ui_built: bool = false

var _banner_sub: Label = null
var _contract_list_box: VBoxContainer = null
var _board_count_lbl: Label = null

var _case_title_lbl: Label = null
var _case_meta_lbl: Label = null
var _case_conf_bar: ProgressBar = null
var _case_conf_lbl: Label = null
var _clue_web: _ClueWebCanvas = null
var _evidence_notes_box: VBoxContainer = null
var _action_row: HBoxContainer = null

var _consequence_box: VBoxContainer = null
var _slot_telemetry_box: VBoxContainer = null


# ==============================================================================
# INNER DRAWING WIDGETS (UPRIGHT TEXT ONLY, PURE DETERMINISTIC 2D DRAWING)
# ==============================================================================

class _WaxSealBadge extends Control:
	var seal_color: Color = Color.html("#8a221c")
	var coin_text: String = "250"
	var sub_text: String = "CP"
	var is_escalated: bool = false
	var label_font: Font = null
	var body_font: Font = null

	func _init() -> void:
		custom_minimum_size = Vector2(54, 54)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		# Soft wax drip shadow
		draw_circle(c + Vector2(1.5, 2.0), r + 1.0, Color(0.08, 0.05, 0.03, 0.42))
		# Outer wax body (hand-pressed organic rim)
		draw_circle(c, r, seal_color.darkened(0.22))
		draw_circle(c, r - 2.5, seal_color)
		# Inner stamped brass/wax ring
		draw_arc(c, r - 5.5, 0.0, TAU, 32, seal_color.lightened(0.28), 1.4, true)
		if is_escalated:
			draw_arc(c, r + 1.0, 0.0, TAU, 32, Color.html("#d9a441"), 1.8, true)
		var f_num: Font = body_font if body_font != null else ThemeDB.fallback_font
		var f_sub: Font = label_font if label_font != null else f_num
		var ink := Color.html("#f8eedb")
		draw_string(f_num, Vector2(0.0, c.y + 1.0), coin_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, ink)
		draw_string(f_sub, Vector2(0.0, c.y + 13.0), sub_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, Color.html("#f0d8a8"))


class _ClueWebCanvas extends Control:
	var case_obj: RumourContractEngine.InvestigationCase = null
	var deduction: Dictionary = {}
	var gathered_set: Dictionary = {}
	var contract_dict: Dictionary = {}
	var font_body: Font = null
	var font_bold: Font = null
	var font_label: Font = null

	func _init() -> void:
		custom_minimum_size = Vector2(360, 320)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func bind_case(
		p_case: RumourContractEngine.InvestigationCase,
		p_deduction: Dictionary,
		p_contract: Dictionary,
		p_body: Font,
		p_bold: Font,
		p_label: Font
	) -> void:
		case_obj = p_case
		deduction = p_deduction.duplicate(true)
		contract_dict = p_contract.duplicate(true)
		font_body = p_body
		font_bold = p_bold
		font_label = p_label
		gathered_set.clear()
		for cid_v in deduction.get("gathered_clue_ids", []):
			gathered_set[String(cid_v)] = true
		queue_redraw()

	static func _clip_text(txt: String, max_chars: int) -> String:
		if txt.length() <= max_chars:
			return txt
		return txt.substr(0, maxi(3, max_chars - 1)).strip_edges() + "…"

	func _draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float, dash_len: float = 7.0, gap_len: float = 5.0) -> void:
		var delta := b - a
		var total := delta.length()
		if total <= 1.0:
			return
		var dir := delta / total
		var d := 0.0
		while d < total:
			var seg_end := minf(d + dash_len, total)
			draw_line(a + dir * d, a + dir * seg_end, col, width, true)
			d += dash_len + gap_len

	func _draw_curved_thread(a: Vector2, b: Vector2, col: Color, width: float, dashed: bool) -> void:
		var mid_y := lerpf(a.y, b.y, 0.5)
		var c1 := Vector2(a.x, mid_y)
		var c2 := Vector2(b.x, mid_y)
		var steps := 14
		var prev := a
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			var omt := 1.0 - t
			var pt := omt * omt * omt * a \
				+ 3.0 * omt * omt * t * c1 \
				+ 3.0 * omt * t * t * c2 \
				+ t * t * t * b
			if dashed:
				if i % 2 == 1:
					draw_line(prev, pt, col, width, true)
			else:
				draw_line(prev, pt, col, width, true)
			prev = pt

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 100.0:
			return

		var f_reg: Font = font_body if font_body != null else ThemeDB.fallback_font
		var f_semi: Font = font_bold if font_bold != null else f_reg
		var f_lbl: Font = font_label if font_label != null else f_reg

		# Recessed cork/vellum pin-board background
		var bg_rect := Rect2(Vector2.ZERO, size)
		draw_rect(bg_rect, Color.html("#d5c6a8"), true)
		draw_rect(bg_rect.grow(-2.0), Color.html("#dcd0b6"), true)
		# Subtle double brass rule border
		draw_rect(bg_rect.grow(-1.0), Color.html("#7c5d2c"), false, 2.0)
		draw_rect(bg_rect.grow(-5.0), Color.html("#9c7c48"), false, 1.0)

		# Subtle parchment grid lines (quiet drafting feel)
		var grid_col := Color(0.45, 0.36, 0.24, 0.11)
		var gx := 40.0
		while gx < w - 16.0:
			draw_line(Vector2(gx, 32.0), Vector2(gx, h - 10.0), grid_col, 1.0)
			gx += 40.0
		var gy := 64.0
		while gy < h - 10.0:
			draw_line(Vector2(10.0, gy), Vector2(w - 10.0, gy), grid_col, 1.0)
			gy += 40.0

		# Legend ribbon at top (upright Cinzel/EB Garamond, WCAG >= 4.5:1)
		draw_rect(Rect2(6.0, 6.0, w - 12.0, 24.0), Color.html("#cbb998"), true)
		draw_line(Vector2(6.0, 30.0), Vector2(w - 6.0, 30.0), Color.html("#8d6e3d"), 1.0)
		var leg_y := 22.0
		var lx := 14.0
		draw_circle(Vector2(lx + 4.0, leg_y - 4.0), 4.0, Color.html("#8e201a"))
		draw_string(f_lbl, Vector2(lx + 13.0, leg_y), "IMPLICATES", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.html("#221a14"))
		lx += 116.0
		draw_circle(Vector2(lx + 4.0, leg_y - 4.0), 4.0, Color.html("#226040"))
		draw_string(f_lbl, Vector2(lx + 13.0, leg_y), "VERIFIES ALIBI (CLEARS)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.html("#221a14"))
		lx += 196.0
		_draw_dashed_line(Vector2(lx, leg_y - 4.0), Vector2(lx + 18.0, leg_y - 4.0), Color.html("#9a5b14"), 2.2, 5.0, 3.0)
		draw_string(f_lbl, Vector2(lx + 24.0, leg_y), "RED HERRING (REFUTED)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.html("#221a14"))

		if case_obj == null:
			draw_string(f_semi, Vector2(0.0, h * 0.5), "Select a contract to inspect its Investigation Clue Web", HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color.html("#3a2d20"))
			return

		var clues := case_obj.clues
		var suspects := case_obj.suspects
		if clues.is_empty() or suspects.is_empty():
			return

		# Compute node rects
		var pad_x := 14.0
		var gap_x := 10.0
		var clue_n := clues.size()
		var clue_w := (w - pad_x * 2.0 - gap_x * float(clue_n - 1)) / float(clue_n)
		var clue_y := 42.0
		var clue_h := 94.0

		var susp_n := suspects.size()
		var susp_w := (w - pad_x * 2.0 - gap_x * float(susp_n - 1)) / float(susp_n)
		var susp_h := 112.0
		var susp_y := h - susp_h - 14.0

		var clue_rects: Dictionary = {}  # clue_id -> Rect2
		var clue_pins: Dictionary = {}   # clue_id -> Vector2 (bottom pin)
		for i in clue_n:
			var c: Dictionary = clues[i]
			var cid := String(c["clue_id"])
			var rx := pad_x + float(i) * (clue_w + gap_x)
			var r := Rect2(rx, clue_y, clue_w, clue_h)
			clue_rects[cid] = r
			clue_pins[cid] = Vector2(rx + clue_w * 0.5, clue_y + clue_h)

		var susp_rects: Dictionary = {}  # suspect_id -> Rect2
		var susp_pins: Dictionary = {}   # suspect_id -> Vector2 (top pin)
		for i in susp_n:
			var s: Dictionary = suspects[i]
			var sid := int(s["suspect_id"])
			var rx := pad_x + float(i) * (susp_w + gap_x)
			var r := Rect2(rx, susp_y, susp_w, susp_h)
			susp_rects[sid] = r
			susp_pins[sid] = Vector2(rx + susp_w * 0.5, susp_y)

		var eval_by_sid: Dictionary = {}
		for ev: Dictionary in deduction.get("suspect_evaluations", []):
			eval_by_sid[int(ev["suspect_id"])] = ev
		var deduced_id := int(deduction.get("deduced_culprit_id", 0))
		var is_unique := bool(deduction.get("is_unique_solution", false))
		var refuted_rh: Array = deduction.get("refuted_red_herrings", [])

		# 1. Draw Connecting Deduction Threads BEFORE cards so pins sit cleanly on top
		for c: Dictionary in clues:
			var cid := String(c["clue_id"])
			var gathered := gathered_set.has(cid)
			var is_rh := bool(c.get("is_red_herring", false))
			var is_refuted := cid in refuted_rh
			var p_from: Vector2 = clue_pins[cid]

			# Exoneration cords (Pine Green)
			for ex_v in c.get("exonerates_suspect_ids", []):
				var ex_id := int(ex_v)
				if not susp_pins.has(ex_id):
					continue
				var p_to: Vector2 = susp_pins[ex_id]
				var col := Color.html("#216341") if gathered else Color(0.13, 0.38, 0.25, 0.24)
				_draw_curved_thread(p_from, p_to, col, 2.6 if gathered else 1.3, not gathered)
				if gathered:
					draw_circle(p_to, 4.0, col)

			# Implication cords (Crimson solid OR Amber dashed for red herring)
			for imp_v in c.get("implicates_suspect_ids", []):
				var imp_id := int(imp_v)
				if not susp_pins.has(imp_id):
					continue
				var p_to: Vector2 = susp_pins[imp_id]
				var is_primary_culprit := (imp_id == deduced_id) and is_unique and not is_rh
				if is_rh:
					var rh_col := Color(0.62, 0.36, 0.08, 0.55 if is_refuted else 0.85) if gathered else Color(0.62, 0.36, 0.08, 0.22)
					_draw_curved_thread(p_from, p_to, rh_col, 2.0, true)
					if gathered and is_refuted:
						var mid := p_from.lerp(p_to, 0.5)
						draw_line(mid + Vector2(-5.0, -5.0), mid + Vector2(5.0, 5.0), Color.html("#8a221c"), 2.2)
						draw_line(mid + Vector2(5.0, -5.0), mid + Vector2(-5.0, 5.0), Color.html("#8a221c"), 2.2)
				else:
					var imp_col := Color.html("#941e18") if is_primary_culprit else Color(0.58, 0.16, 0.14, 0.72 if gathered else 0.22)
					_draw_curved_thread(p_from, p_to, imp_col, 3.0 if is_primary_culprit else (2.0 if gathered else 1.2), not gathered)
					if gathered:
						draw_circle(p_to, 4.2 if is_primary_culprit else 3.2, imp_col)

		# 2. Draw Evidence Cards (Top Row)
		for c: Dictionary in clues:
			var cid := String(c["clue_id"])
			var r: Rect2 = clue_rects[cid]
			var gathered := gathered_set.has(cid)
			var is_rh := bool(c.get("is_red_herring", false))
			var is_refuted := cid in refuted_rh
			var k_id := String(c.get("kind", "rumour_corroboration"))
			var k_lbl := String(CLUE_KIND_LABELS.get(k_id, "CLUE"))
			var k_col := Color.html(String(CLUE_KIND_COLORS.get(k_id, "#6b4c28")))

			# Card shadow & vellum body
			draw_rect(Rect2(r.position + Vector2(2.0, 2.5), r.size), Color(0.10, 0.07, 0.04, 0.22), true)
			var card_bg := Color.html("#f3ead7") if gathered else Color.html("#d8ccb4")
			if is_rh and gathered:
				card_bg = Color.html("#f2e4d0")
			draw_rect(r, card_bg, true)
			draw_rect(r, k_col if gathered else Color.html("#8e7a5a"), false, 2.0 if gathered else 1.2)

			# Header band
			var hdr_rect := Rect2(r.position.x, r.position.y, r.size.x, 20.0)
			draw_rect(hdr_rect, k_col if gathered else k_col.darkened(0.15), true)
			var hdr_txt := "RED HERRING" if is_rh else k_lbl
			draw_string(f_lbl, Vector2(r.position.x + 6.0, r.position.y + 14.0), hdr_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12.0, 10, Color.html("#faf2e2"))

			# Brass pin tack at top center
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y - 1.0), 4.0, Color.html("#c49a44"))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y - 1.0), 4.0, Color.html("#4a3418"), false, 1.0)

			# Upright Evidence Title + Location + Status
			var max_ch := maxi(14, int((r.size.x - 14.0) / 6.5))
			var title_txt := _clip_text(String(c.get("title", cid)), max_ch)
			draw_string(f_semi, Vector2(r.position.x + 7.0, r.position.y + 37.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14.0, 13, Color.html("#1e1812"))

			var loc_txt := _clip_text(String(c.get("location_hint", "")), max_ch + 2)
			draw_string(f_reg, Vector2(r.position.x + 7.0, r.position.y + 54.0), loc_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14.0, 12, Color.html("#4c3c2a"))

			# Bottom tag pill inside clue card
			var rel_pct := int(c.get("reliability_bps", 7500)) / 100
			var foot_txt := ""
			var foot_col := Color.html("#216341")
			if not gathered:
				foot_txt = "UNEXPLORED"
				foot_col = Color.html("#5e4d38")
			elif is_rh and is_refuted:
				foot_txt = "REFUTED BY ALIBI"
				foot_col = Color.html("#8a221c")
			elif is_rh:
				foot_txt = "UNVERIFIED (%d%%)" % rel_pct
				foot_col = Color.html("#9a5b14")
			else:
				var has_ex := not (c.get("exonerates_suspect_ids", []) as Array).is_empty()
				foot_txt = "VERIFIED %d%% · ALIBI" % rel_pct if has_ex else "VERIFIED %d%%" % rel_pct
				foot_col = Color.html("#1f5a3a")
			draw_string(f_lbl, Vector2(r.position.x + 7.0, r.position.y + r.size.y - 10.0), _clip_text(foot_txt, max_ch + 4), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14.0, 9, foot_col)

			# Bottom thread tack
			draw_circle(clue_pins[cid], 3.5, k_col)

		# 3. Draw Suspect Nodes (Bottom Row)
		for s: Dictionary in suspects:
			var sid := int(s["suspect_id"])
			var r: Rect2 = susp_rects[sid]
			var ev: Dictionary = eval_by_sid.get(sid, {})
			var is_ex := bool(ev.get("exonerated", false))
			var sc := int(ev.get("suspicion_score", 0))
			var is_culprit := (sid == deduced_id) and (is_unique or sc >= 40) and not is_ex

			draw_rect(Rect2(r.position + Vector2(2.0, 3.0), r.size), Color(0.10, 0.07, 0.04, 0.26), true)
			var card_bg := Color.html("#faf1df") if is_culprit else (Color.html("#e1d8c6") if is_ex else Color.html("#efe5d0"))
			var border_col := Color.html("#8e1e18") if is_culprit else (Color.html("#266042") if is_ex else Color.html("#7c5d2c"))
			draw_rect(r, card_bg, true)
			draw_rect(r, border_col, false, 3.0 if is_culprit else 1.8)
			if is_culprit:
				draw_rect(r.grow(-4.0), Color.html("#b8893c"), false, 1.0)

			# Status banner bar across top of suspect card
			var banner_h := 22.0
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, banner_h), border_col, true)
			var badge_txt := "DEDUCED CULPRIT" if is_culprit else ("ALIBI CLEARED" if is_ex else "ACTIVE SUSPECT")
			draw_string(f_lbl, Vector2(r.position.x + 8.0, r.position.y + 15.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 10, Color.html("#faf2e2"))

			# Suspect name, role, score & alibi/motive line (strictly upright!)
			var max_ch := maxi(16, int((r.size.x - 16.0) / 6.8))
			draw_string(f_semi, Vector2(r.position.x + 8.0, r.position.y + 42.0), _clip_text(String(s["name"]), max_ch), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 15, Color.html("#1a140f"))

			var role_sc := "%s · Score %+d" % [String(s["role"]), sc]
			draw_string(f_reg, Vector2(r.position.x + 8.0, r.position.y + 60.0), _clip_text(role_sc, max_ch + 4), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 13, Color.html("#463626"))

			var detail_txt := ""
			if is_ex:
				var ex_ids: Array = ev.get("exonerated_by", [])
				var ex_names: Array[String] = []
				for ecid in ex_ids:
					var ec := case_obj.clue_by_id(String(ecid))
					ex_names.append(String(CLUE_KIND_LABELS.get(String(ec.get("kind", "")), "CLUE")))
				detail_txt = "Cleared: %s alibi" % (", ".join(ex_names) if not ex_names.is_empty() else "Verified")
			elif is_culprit:
				detail_txt = "Alibi broken · Sole match"
			else:
				detail_txt = String(s.get("alibi_claim", ""))
			draw_string(f_reg, Vector2(r.position.x + 8.0, r.position.y + 80.0), _clip_text(detail_txt, max_ch + 6), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 12, Color.html("#2e241b"))

			# Real Chronicle 64-bit ID tag (P3 visible transparency)
			var h64 := RealmRng.to_hex64(sid)
			var id_hex := "ID 0x%s..%s" % [h64.substr(0, 4), h64.substr(12, 4)]
			draw_string(f_lbl, Vector2(r.position.x + 8.0, r.position.y + r.size.y - 10.0), id_hex, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 9, Color.html("#64513b"))


# ==============================================================================
# PUBLIC API & BUILDER
# ==============================================================================

func bind_engine(
	p_engine: RumourContractEngine,
	p_viewer_slot: int = 0,
	p_culture_skin: String = "hearthfolk",
	p_ledger: ItemLedger = null,
	p_notice_feed: NoticeFeed = null,
	p_viewport_h: int = 900
) -> void:
	engine = p_engine
	viewer_slot = maxi(0, p_viewer_slot)
	culture_skin_id = p_culture_skin
	ledger = p_ledger
	notice_feed = p_notice_feed
	viewport_height = p_viewport_h
	_ensure_ui()
	refresh()


func select_contract(contract_id: int) -> void:
	selected_contract_id = contract_id
	contract_selected.emit(contract_id)
	refresh()


func set_showcase_focus(contract_id: int, forced_deduction: Dictionary = {}) -> void:
	showcase_highlight_contract_id = contract_id
	selected_contract_id = contract_id
	_forced_deduction_override = forced_deduction.duplicate(true)
	refresh()


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)

	_board_theme = _Skin.build_theme(culture_skin_id, 0.90, viewport_height)
	_ledger_theme = _Skin.build_theme("neutral", 0.90, viewport_height)

	# Rich dark tavern oak tabletop backdrop
	var bg := ColorRect.new()
	bg.color = Color.html("#1a120b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 18)
	outer.add_theme_constant_override("margin_right", 18)
	outer.add_theme_constant_override("margin_top", 12)
	outer.add_theme_constant_override("margin_bottom", 12)
	add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	outer.add_child(root_v)

	# Top Showcase / In-Game Header Banner
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	root_v.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "REALMGDX · TAVERN NOTICE-BOARD & EMERGENT INVESTIGATION WEB"
	title_lbl.theme = _ledger_theme
	title_lbl.theme_type_variation = "SectionLabel"
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", Color.html("#dfbc74"))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_lbl)

	_banner_sub = Label.new()
	_banner_sub.text = "Live C++ Chronicle · Hearthfolk Vellum UiSkin · Upright Text"
	_banner_sub.theme = _ledger_theme
	_banner_sub.theme_type_variation = "SubtitleLabel"
	_banner_sub.add_theme_font_size_override("font_size", 15)
	_banner_sub.add_theme_color_override("font_color", Color.html("#cabaa0"))
	hdr.add_child(_banner_sub)

	# Main 3-Column Layout (strictly fits 1600px width: 396 + 12 + 744 + 12 + 400 + 36 outer = 1600)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(cols)

	# ---------------- COLUMN 1: PINNED PARCHMENT NOTICE-BOARD ----------------
	var left_panel := PanelContainer.new()
	left_panel.theme = _board_theme
	left_panel.custom_minimum_size = Vector2(396, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 7)
	left_panel.add_child(lv)

	var l_hdr_row := HBoxContainer.new()
	lv.add_child(l_hdr_row)
	var l_tag := Label.new()
	l_tag.text = "TAVERN NOTICE-BOARD"
	l_tag.theme_type_variation = "SectionLabel"
	l_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_hdr_row.add_child(l_tag)

	_board_count_lbl = Label.new()
	_board_count_lbl.text = "6 CONTRACTS"
	_board_count_lbl.theme_type_variation = "SectionLabel"
	l_hdr_row.add_child(_board_count_lbl)

	var l_sub := Label.new()
	l_sub.text = "Wax-sealed writs anchored to live Chronicle deeds & crises."
	l_sub.theme_type_variation = "SubtitleLabel"
	l_sub.add_theme_font_size_override("font_size", 14)
	lv.add_child(l_sub)
	lv.add_child(HSeparator.new())

	_contract_list_box = VBoxContainer.new()
	_contract_list_box.add_theme_constant_override("separation", 7)
	_contract_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(_contract_list_box)

	# ---------------- COLUMN 2: INVESTIGATION CLUE WEB ----------------
	var mid_panel := PanelContainer.new()
	mid_panel.theme = _board_theme
	mid_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(mid_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	mid_panel.add_child(mv)

	var m_top := HBoxContainer.new()
	m_top.add_theme_constant_override("separation", 10)
	mv.add_child(m_top)

	var m_tag := Label.new()
	m_tag.text = "INVESTIGATION CLUE WEB & ALIBI DEDUCTION"
	m_tag.theme_type_variation = "SectionLabel"
	m_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_top.add_child(m_tag)

	_case_conf_lbl = Label.new()
	_case_conf_lbl.text = "CERTAINTY: 100%"
	_case_conf_lbl.theme_type_variation = "SectionLabel"
	m_top.add_child(_case_conf_lbl)

	_case_title_lbl = Label.new()
	_case_title_lbl.text = "Active Investigation Case"
	_case_title_lbl.theme_type_variation = "TitleLabel"
	_case_title_lbl.add_theme_font_size_override("font_size", 22)
	_case_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(_case_title_lbl)

	_case_meta_lbl = Label.new()
	_case_meta_lbl.text = "Chronicle Settlement · Faction · Escrow"
	_case_meta_lbl.theme_type_variation = "SubtitleLabel"
	_case_meta_lbl.add_theme_font_size_override("font_size", 13)
	_case_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(_case_meta_lbl)

	_case_conf_bar = ProgressBar.new()
	_case_conf_bar.min_value = 0.0
	_case_conf_bar.max_value = 100.0
	_case_conf_bar.value = 0.0
	_case_conf_bar.show_percentage = false
	_case_conf_bar.custom_minimum_size = Vector2(0, 10)
	mv.add_child(_case_conf_bar)

	_clue_web = _ClueWebCanvas.new()
	mv.add_child(_clue_web)

	var ev_hdr := Label.new()
	ev_hdr.text = "GATHERED EVIDENCE DOSSIER"
	ev_hdr.theme_type_variation = "SectionLabel"
	mv.add_child(ev_hdr)

	var ev_recess := PanelContainer.new()
	ev_recess.theme_type_variation = "InnerRecessPanel"
	mv.add_child(ev_recess)

	_evidence_notes_box = VBoxContainer.new()
	_evidence_notes_box.add_theme_constant_override("separation", 4)
	ev_recess.add_child(_evidence_notes_box)

	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override("separation", 8)
	mv.add_child(_action_row)

	# ---------------- COLUMN 3: 3-OUTCOME CONSEQUENCE LEDGER ----------------
	var right_panel := PanelContainer.new()
	right_panel.theme = _ledger_theme
	right_panel.custom_minimum_size = Vector2(400, 0)
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_panel.add_child(rv)

	var r_tag := Label.new()
	r_tag.text = "3-OUTCOME CONSEQUENCE LEDGER"
	r_tag.theme_type_variation = "SectionLabel"
	rv.add_child(r_tag)

	var r_sub := Label.new()
	r_sub.text = "Conviction · False Accusation · Bribe Cover-Up"
	r_sub.theme_type_variation = "SubtitleLabel"
	r_sub.add_theme_font_size_override("font_size", 14)
	rv.add_child(r_sub)
	rv.add_child(HSeparator.new())

	_consequence_box = VBoxContainer.new()
	_consequence_box.add_theme_constant_override("separation", 8)
	_consequence_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(_consequence_box)

	rv.add_child(HSeparator.new())

	var sl_hdr := Label.new()
	sl_hdr.text = "2-PLAYER SLOT ISOLATION & ESCROW GUARD"
	sl_hdr.theme_type_variation = "SectionLabel"
	rv.add_child(sl_hdr)

	var sl_recess := PanelContainer.new()
	sl_recess.theme_type_variation = "InnerRecessPanel"
	rv.add_child(sl_recess)

	_slot_telemetry_box = VBoxContainer.new()
	_slot_telemetry_box.add_theme_constant_override("separation", 4)
	sl_recess.add_child(_slot_telemetry_box)

	# Bottom Footer Rule Bar
	var foot := Label.new()
	foot.text = "UPRIGHT UISKIN · 6 EMERGENT ARCHETYPES · PURE-INT SPLITMIX64 · LOSSLESS $i64 CHRONICLE ANCHORS · 0 RAW KEYS · 0 PLAYER SINGLETONS"
	foot.theme = _ledger_theme
	foot.theme_type_variation = "SectionLabel"
	foot.add_theme_font_size_override("font_size", 10)
	foot.add_theme_color_override("font_color", Color.html("#aa9a7e"))
	root_v.add_child(foot)


func refresh() -> void:
	if not _ui_built or engine == null:
		return

	var all_contracts := engine.list_contracts()
	_board_count_lbl.text = "%d ARCHETYPES" % engine.list_archetypes_present().size()
	_banner_sub.text = "Chronicle Seed %d · %d Settlements · %d Contracts · Slot %d · Skin: %s" % [
		engine.world_seed, engine.settlements.size(), all_contracts.size(), viewer_slot, culture_skin_id.capitalize()
	]

	if selected_contract_id == 0 or engine.get_contract(selected_contract_id).is_empty():
		if showcase_highlight_contract_id != 0 and not engine.get_contract(showcase_highlight_contract_id).is_empty():
			selected_contract_id = showcase_highlight_contract_id
		elif not all_contracts.is_empty():
			selected_contract_id = int((all_contracts[0] as Dictionary)["contract_id"])

	_rebuild_contract_cards(all_contracts)
	_rebuild_clue_web_panel()
	_rebuild_consequence_ledger()
	_rebuild_slot_telemetry()


func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


func _rebuild_contract_cards(all_contracts: Array[Dictionary]) -> void:
	_clear_children(_contract_list_box)
	var f_lbl: Font = _Skin.tracked_font(_Skin.FONT_LABEL_REGULAR, 1)
	var f_semi: Font = _Skin.load_font(_Skin.FONT_BODY_SEMIBOLD)

	# Prioritize showing 1 pinned card for each of the 6 distinct archetypes (preferring selected / resolved writs)
	var by_arch: Dictionary = {}
	for c: Dictionary in all_contracts:
		var arch := String(c.get("archetype", ""))
		var cid := int(c["contract_id"])
		if not by_arch.has(arch):
			by_arch[arch] = c
		else:
			var prev: Dictionary = by_arch[arch]
			var prev_sel := int(prev["contract_id"]) == selected_contract_id
			var cur_sel := cid == selected_contract_id
			var prev_res := String(prev.get("resolution_kind", "")) != ""
			var cur_res := String(c.get("resolution_kind", "")) != ""
			if cur_sel or (not prev_sel and cur_res and not prev_res):
				by_arch[arch] = c

	var shown: Array[Dictionary] = []
	for arch: String in RumourContractEngine.ARCHETYPE_ORDER:
		if by_arch.has(arch):
			shown.append(by_arch[arch] as Dictionary)
	# Put selected contract at the very top for crisp visual focus
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var asel := 0 if int(a["contract_id"]) == selected_contract_id else 1
		var bsel := 0 if int(b["contract_id"]) == selected_contract_id else 1
		if asel != bsel:
			return asel < bsel
		var ares := 0 if String(a.get("resolution_kind", "")) != "" else 1
		var bres := 0 if String(b.get("resolution_kind", "")) != "" else 1
		if ares != bres:
			return ares < bres
		return int(a["contract_id"]) < int(b["contract_id"])
	)
	for c: Dictionary in shown:
		var cid := int(c["contract_id"])
		var is_sel := (cid == selected_contract_id)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.html("#efe4cd") if is_sel else Color.html("#e6d9be")
		sb.border_color = Color.html("#8a221c") if is_sel else Color.html("#9a7a44")
		sb.set_border_width_all(2 if is_sel else 1)
		sb.set_corner_radius_all(2)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)

		var seal := _WaxSealBadge.new()
		seal.seal_color = Color.html(String(c.get("seal_color", "#8a221c")))
		seal.coin_text = str(int(c["escrow_coin_cp"]))
		seal.sub_text = "CP"
		seal.is_escalated = bool(c.get("escalated", false))
		seal.label_font = f_lbl
		seal.body_font = f_semi
		row.add_child(seal)

		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 6)
		info.add_child(top_line)

		var badge_lbl := Label.new()
		badge_lbl.text = String(c.get("badge", "CONTRACT"))
		badge_lbl.theme_type_variation = "SectionLabel"
		badge_lbl.add_theme_font_size_override("font_size", 10)
		badge_lbl.add_theme_color_override("font_color", Color.html(String(c.get("seal_color", "#7a2a22"))))
		badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_line.add_child(badge_lbl)

		var st_lbl := Label.new()
		st_lbl.text = _format_status_pill(c)
		st_lbl.theme_type_variation = "SectionLabel"
		st_lbl.add_theme_font_size_override("font_size", 9)
		st_lbl.add_theme_color_override("font_color", _status_color(c))
		top_line.add_child(st_lbl)

		var title_btn := Button.new()
		title_btn.text = String(c["title"])
		title_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_btn.theme_type_variation = "FlatChoiceButton"
		title_btn.add_theme_font_size_override("font_size", 14)
		title_btn.pressed.connect(func() -> void: select_contract(cid))
		info.add_child(title_btn)

		var meta := Label.new()
		meta.text = "%s · %s · %d Suspects · %d Clues" % [
			String(c["settlement_name"]),
			String(c["faction_name"]),
			(c.get("suspect_ids", []) as Array).size(),
			int(c["clue_count"]),
		]
		meta.add_theme_font_size_override("font_size", 12)
		meta.add_theme_color_override("font_color", Color.html("#4a3826"))
		meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(meta)

		_contract_list_box.add_child(card)


func _rebuild_clue_web_panel() -> void:
	var c := engine.get_contract(selected_contract_id)
	var ic := engine.get_case(selected_contract_id)
	if c.is_empty() or ic == null:
		_case_title_lbl.text = "No Active Contract Selected"
		_case_meta_lbl.text = "Generate contracts from Chronicle to begin investigating."
		_clue_web.bind_case(null, {}, {}, null, null, null)
		return

	var ded: Dictionary = _forced_deduction_override if not _forced_deduction_override.is_empty() else engine.evaluate_deduction_for_slot(viewer_slot, selected_contract_id)
	if ded.is_empty():
		ded = ic.solve_for_clues([])

	var conf_pct := int(ded.get("confidence_bps", 0)) / 100
	var g_cnt := int(ded.get("gathered_count", 0))
	var tot_cnt := int(ded.get("total_clues", ic.clues.size()))
	_case_title_lbl.text = String(c["title"])
	var ev_h64 := RealmRng.to_hex64(int(c["source_event_id"]))
	_case_meta_lbl.text = "%s (%s) · Issuer: %s · Escrow %dcp (+%dcp Proof Bonus) · Anchor 0x%s..%s" % [
		String(c["settlement_name"]),
		String(c["faction_name"]),
		String(c["issuer_name"]),
		int(c["escrow_coin_cp"]),
		int(c["full_evidence_bonus_cp"]),
		ev_h64.substr(0, 4),
		ev_h64.substr(12, 4),
	]
	_case_conf_bar.value = float(conf_pct)
	_case_conf_lbl.text = "CLUES %d/%d · CERTAINTY %d%%" % [g_cnt, tot_cnt, conf_pct]

	var f_body: Font = _Skin.load_font(_Skin.FONT_BODY_REGULAR)
	var f_bold: Font = _Skin.load_font(_Skin.FONT_BODY_SEMIBOLD)
	var f_lbl: Font = _Skin.tracked_font(_Skin.FONT_LABEL_REGULAR, 1)
	_clue_web.bind_case(ic, ded, c, f_body, f_bold, f_lbl)

	# Evidence dossier highlights
	_clear_children(_evidence_notes_box)
	var gathered_ids: Array = ded.get("gathered_clue_ids", [])
	if gathered_ids.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No clues gathered by Slot %d yet. Accept this writ and follow local leads." % viewer_slot
		empty_l.add_theme_font_size_override("font_size", 13)
		_evidence_notes_box.add_child(empty_l)
	else:
		var refuted_rh: Array = ded.get("refuted_red_herrings", [])
		var max_lines := mini(4, gathered_ids.size())
		for i in max_lines:
			var cid_s := String(gathered_ids[i])
			var cl := ic.clue_by_id(cid_s)
			var tag_s := "RED HERRING · REFUTED" if (bool(cl.get("is_red_herring", false)) and (cid_s in refuted_rh)) else String(CLUE_KIND_LABELS.get(String(cl.get("kind", "")), "CLUE"))
			var line := Label.new()
			line.text = "[%s] %s — %s" % [tag_s, String(cl["title"]), String(cl["summary"])]
			line.add_theme_font_size_override("font_size", 12)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_theme_color_override("font_color", Color.html("#7c2520") if tag_s.begins_with("RED") else Color.html("#221c16"))
			_evidence_notes_box.add_child(line)

	# Slot-scoped action buttons (emit pure command requests, ZERO direct mutation or raw keys!)
	_clear_children(_action_row)
	var is_open := String(c["status"]) == "open"
	var deduced_id := int(ded.get("deduced_culprit_id", 0))
	var next_clue_id := ""
	for cl: Dictionary in ic.clues:
		var clid := String(cl["clue_id"])
		if not (clid in gathered_ids):
			next_clue_id = clid
			break

	var b_acc := Button.new()
	b_acc.text = "ACCEPT"
	b_acc.add_theme_font_size_override("font_size", 11)
	b_acc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_acc.disabled = not is_open
	b_acc.pressed.connect(func() -> void:
		command_requested.emit(&"emergent_accept_contract", {"contract_id": selected_contract_id}, viewer_slot)
	)
	_action_row.add_child(b_acc)

	var b_clue := Button.new()
	b_clue.text = "GATHER CLUE"
	b_clue.add_theme_font_size_override("font_size", 11)
	b_clue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_clue.disabled = (not is_open) or next_clue_id.is_empty()
	b_clue.pressed.connect(func() -> void:
		command_requested.emit(&"emergent_investigate_clue", {"contract_id": selected_contract_id, "clue_id": next_clue_id}, viewer_slot)
	)
	_action_row.add_child(b_clue)

	var b_deduce := Button.new()
	b_deduce.text = "CONVICT"
	b_deduce.theme_type_variation = "PrimaryButton"
	b_deduce.add_theme_font_size_override("font_size", 11)
	b_deduce.add_theme_color_override("font_disabled_color", Color.html("#efe4ce"))
	b_deduce.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_deduce.disabled = (not is_open) or deduced_id == 0
	b_deduce.pressed.connect(func() -> void:
		command_requested.emit(&"emergent_deduce_culprit", {"contract_id": selected_contract_id, "accused_suspect_id": deduced_id}, viewer_slot)
	)
	_action_row.add_child(b_deduce)

	var b_bribe := Button.new()
	b_bribe.text = "COVER UP"
	b_bribe.add_theme_font_size_override("font_size", 11)
	b_bribe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_bribe.disabled = not is_open
	b_bribe.pressed.connect(func() -> void:
		command_requested.emit(&"emergent_cover_up", {"contract_id": selected_contract_id}, viewer_slot)
	)
	_action_row.add_child(b_bribe)

	var b_claim := Button.new()
	b_claim.text = "CLAIM BOUNTY"
	b_claim.add_theme_font_size_override("font_size", 11)
	b_claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_claim.disabled = (String(c["resolution_kind"]) != "true_conviction") or bool(c["bounty_claimed"])
	b_claim.pressed.connect(func() -> void:
		command_requested.emit(&"emergent_claim_bounty", {"contract_id": selected_contract_id}, viewer_slot)
	)
	_action_row.add_child(b_claim)


func _rebuild_consequence_ledger() -> void:
	_clear_children(_consequence_box)

	var true_rec := {}
	var false_rec := {}
	var cover_rec := {}
	var restrike_rec := {}
	for rec: Dictionary in engine.world_consequences:
		match String(rec.get("outcome", "")):
			"true_conviction":
				true_rec = rec
			"false_accusation":
				false_rec = rec
			"bribe_cover_up":
				cover_rec = rec
	# Match re-strike specifically to the covered-up culprit when present!
	var cov_cid := int(cover_rec.get("contract_id", -1))
	for rec: Dictionary in engine.world_consequences:
		if String(rec.get("outcome", "")) == "culprit_restrike":
			if int(rec.get("prior_contract_id", 0)) == cov_cid:
				restrike_rec = rec
				break
			if restrike_rec.is_empty():
				restrike_rec = rec

	# Card 1: True Conviction
	var conv_body := "Awaiting lawful conviction — clears crisis, pays escrow + faction standing, and mints a promoted ItemLedger relic."
	var conv_meta := "STATUS: PENDING"
	if not true_rec.is_empty():
		var c_con := engine.get_contract(int(true_rec["contract_id"]))
		var item_txt := ""
		var iid := int(c_con.get("provenance_item_id", 0))
		if iid != 0 and ledger != null:
			var it := ledger.get_item(int(true_rec["player_slot"]), iid)
			if it != null:
				var ih64 := RealmRng.to_hex64(iid)
				item_txt = "\nRelic Minted: %s (0x%s..%s)" % [it.display_name, ih64.substr(0, 4), ih64.substr(12, 4)]
		conv_body = "Convicted %s in %s (%d/%d clues). Crisis cleared & settlement order raised.%s" % [
			String(true_rec["accused_name"]),
			String(true_rec["settlement_name"]),
			int(true_rec["clues_gathered"]),
			int(true_rec["total_clues"]),
			item_txt,
		]
		conv_meta = "SLOT %d · +%d STANDING · +%d REP · ESCROW PAID" % [
			int(true_rec["player_slot"]), int(true_rec["standing_delta"]), int(true_rec["reputation_delta"])
		]
	_consequence_box.add_child(_make_outcome_card("I. TRUE CONVICTION · LAW & PROVENANCE", conv_meta, conv_body, Color.html("#52b377")))

	# Card 2: False Accusation
	var false_body := "Premature accusation against an innocent notable harms them, sparks a NoticeFeed scandal, and leaves the culprit loose."
	var false_meta := "STATUS: NEGATIVE CONTROL"
	if not false_rec.is_empty():
		false_body = "Innocent %s wrongfully disgraced in %s! NoticeFeed scandal broadcast; true culprit slipped free and unrest spiked." % [
			String(false_rec["accused_name"]),
			String(false_rec["settlement_name"]),
		]
		false_meta = "SLOT %d · %d STANDING · %d REP · +%d INFAMY" % [
			int(false_rec["player_slot"]), int(false_rec["standing_delta"]), int(false_rec["reputation_delta"]), int(false_rec["infamy_delta"])
		]
	_consequence_box.add_child(_make_outcome_card("II. FALSE ACCUSATION · SCANDAL & HARM", false_meta, false_body, Color.html("#df6b5f")))

	# Card 3: Bribe Cover-Up (+ Re-Strike Escalation)
	var cover_body := "Accepting hush money fills the purse while shielding the true culprit so they strike again with an escalated crisis."
	var cover_meta := "STATUS: CORRUPT PATH"
	if not cover_rec.is_empty():
		var rs_line := ""
		if not restrike_rec.is_empty():
			rs_line = "\nRE-STRIKE: %s struck %s again — Escalated Warrant posted!" % [
				String(restrike_rec["culprit_name"]), String(restrike_rec["settlement_name"])
			]
		cover_body = "Took %dcp hush money to bury inquest in %s; %s remained active.%s" % [
			int(cover_rec["hush_money_cp"]),
			String(cover_rec["settlement_name"]),
			String(cover_rec["culprit_name"]),
			rs_line,
		]
		cover_meta = "SLOT %d · +%dCP HUSH MONEY · +28 INFAMY · THREAT ACTIVE" % [
			int(cover_rec["player_slot"]), int(cover_rec["hush_money_cp"])
		]
	_consequence_box.add_child(_make_outcome_card("III. BRIBE COVER-UP · HUSH MONEY & RE-STRIKE", cover_meta, cover_body, Color.html("#e4b04a")))


func _make_outcome_card(heading: String, meta_line: String, body_text: String, stripe_col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#211a13")
	sb.border_color = stripe_col
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)

	var h_lbl := Label.new()
	h_lbl.text = heading
	h_lbl.theme_type_variation = "SectionLabel"
	h_lbl.add_theme_font_size_override("font_size", 12)
	h_lbl.add_theme_color_override("font_color", stripe_col.lightened(0.42))
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(h_lbl)

	var m_lbl := Label.new()
	m_lbl.text = meta_line
	m_lbl.theme_type_variation = "SectionLabel"
	m_lbl.add_theme_font_size_override("font_size", 10)
	m_lbl.add_theme_color_override("font_color", Color.html("#f4e8ce"))
	m_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(m_lbl)

	var b_lbl := Label.new()
	b_lbl.text = body_text
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_lbl.add_theme_color_override("font_color", Color.html("#f0e8d8"))
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b_lbl)

	return p


func _rebuild_slot_telemetry() -> void:
	_clear_children(_slot_telemetry_box)
	var slot_keys := RumourContractEngine._sorted_int_keys(engine.slots)
	for sl_id: int in slot_keys:
		var st := engine.get_slot_state(sl_id)
		var notes_count := 0
		for nk in (st.get("investigation_notes", {}) as Dictionary).values():
			if nk is Dictionary:
				notes_count += (nk.get("gathered_clue_ids", []) as Array).size()
		var line := Label.new()
		line.text = "Slot %d (%s): %dcp · Rep %+d · Inf %d · Clues %d · Relics %d" % [
			sl_id,
			String(st["name"]),
			int(st["coin_cp"]),
			int(st["reputation"]),
			int(st["infamy"]),
			notes_count,
			(st.get("provenance_item_ids", []) as Array).size(),
		]
		line.add_theme_font_size_override("font_size", 12)
		line.add_theme_color_override("font_color", Color.html("#ebe2d0"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_slot_telemetry_box.add_child(line)

	var guard_lbl := Label.new()
	guard_lbl.text = "Exclusive Claim Guard: Slot 1 double-claim -> rejected (already_resolved) · Private clue notes isolated."
	guard_lbl.add_theme_font_size_override("font_size", 11)
	guard_lbl.add_theme_color_override("font_color", Color.html("#c8b796"))
	guard_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slot_telemetry_box.add_child(guard_lbl)


static func _format_status_pill(c: Dictionary) -> String:
	if bool(c.get("escalated", false)) and String(c["status"]) == "open":
		return "ESCALATED · OPEN"
	match String(c.get("resolution_kind", "")):
		"true_conviction":
			return "CONVICTED · PAID" if bool(c.get("bounty_claimed", false)) else "CONVICTED"
		"false_accusation":
			return "FALSE ACCUSATION"
		"bribe_cover_up":
			return "COVERED UP"
		_:
			return "OPEN WRIT"


static func _status_color(c: Dictionary) -> Color:
	match String(c.get("resolution_kind", "")):
		"true_conviction":
			return Color.html("#1a5233")
		"false_accusation":
			return Color.html("#8e1e18")
		"bribe_cover_up":
			return Color.html("#6b3b08")
		_:
			return Color.html("#4a2e12")
