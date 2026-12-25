class_name NoticeBoardView
extends Control
## The notice board (`game/quests/emergent/notice_board_view.gd`): the writs posted in this settlement on the
## left, and the writ being read on the right with its clue web, what the reader has learned and what they can do.
##
## Built on the UI kit (res://ui/kit): the manuscript theme, kit panels and buttons, text at the kit's floors.
## It draws no backdrop of its own; the window that hosts it (WorldHudOrchestrator's "Notice Board" window, or any
## panel in a tool) is the page. Wax seals and the clue web are drawn by hand, upright.
##
## Per `viewer_slot`; commands go out as `command_requested` and are never applied here. No raw keys, no raw RNG.

signal contract_selected(contract_id: int)
signal command_requested(op_name: StringName, args: Dictionary, player_slot: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _Skin = preload("res://ui/ui_skin.gd")
const _Art = preload("res://ui/kit/ui_art.gd")
const _Metrics = preload("res://ui/kit/ui_metrics.gd")
const _PadNav = preload("res://ui/kit/pad_nav.gd")

const LIST_WIDTH := 320.0
const MIN_SIZE := Vector2(940.0, 540.0)

const CLUE_KIND_LABELS := {
	"rumour_corroboration": "Rumour",
	"witness_testimony": "Witness",
	"ledger_audit": "Ledger",
	"physical_evidence": "Found thing",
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
var _action_row: Container = null

var _outcome_panel: PanelContainer = null
var _outcome_title: Label = null
var _outcome_text: Label = null


# ==============================================================================
# INNER DRAWING WIDGETS (UPRIGHT TEXT ONLY, PURE DETERMINISTIC 2D DRAWING)
# ==============================================================================

class _WaxSealBadge extends Control:
	var seal_color: Color = Color.html("#8a221c")
	var coin_text: String = "250"
	var sub_text: String = "cp"
	var is_escalated: bool = false
	var label_font: Font = null
	var body_font: Font = null

	func _init() -> void:
		custom_minimum_size = Vector2(58, 58)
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
		draw_string(f_num, Vector2(0.0, c.y + 1.0), coin_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, ink)
		draw_string(f_sub, Vector2(0.0, c.y + 15.0), sub_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color.html("#f8e6c0"))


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
		draw_string(f_lbl, Vector2(lx + 13.0, leg_y), "Points to", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.html("#221a14"))
		lx += 116.0
		draw_circle(Vector2(lx + 4.0, leg_y - 4.0), 4.0, Color.html("#226040"))
		draw_string(f_lbl, Vector2(lx + 13.0, leg_y), "Clears", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.html("#221a14"))
		lx += 196.0
		_draw_dashed_line(Vector2(lx, leg_y - 4.0), Vector2(lx + 18.0, leg_y - 4.0), Color.html("#9a5b14"), 2.2, 5.0, 3.0)
		draw_string(f_lbl, Vector2(lx + 24.0, leg_y), "False trail", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.html("#221a14"))

		if case_obj == null:
			draw_string(f_semi, Vector2(0.0, h * 0.5), "Choose a writ to see what is known about it", HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color.html("#3a2d20"))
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
			var hdr_txt := "False trail" if (is_rh and is_refuted) else k_lbl
			draw_string(f_lbl, Vector2(r.position.x + 6.0, r.position.y + 15.0), hdr_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12.0, 12, Color.html("#faf2e2"))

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
				foot_txt = "Not yet followed"
				foot_col = Color.html("#5e4d38")
			elif is_rh and is_refuted:
				foot_txt = "Disproved"
				foot_col = Color.html("#8a221c")
			elif is_rh:
				foot_txt = "Unproven"
				foot_col = Color.html("#9a5b14")
			else:
				var has_ex := not (c.get("exonerates_suspect_ids", []) as Array).is_empty()
				foot_txt = "Holds, and clears a name" if has_ex else "Holds"
				foot_col = Color.html("#1f5a3a")
			draw_string(f_lbl, Vector2(r.position.x + 7.0, r.position.y + r.size.y - 10.0), _clip_text(foot_txt, max_ch + 4), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14.0, 12, foot_col)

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
			var badge_txt := "The evidence points here" if is_culprit else ("Cleared" if is_ex else "Suspect")
			draw_string(f_lbl, Vector2(r.position.x + 8.0, r.position.y + 16.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 12, Color.html("#faf2e2"))

			# Suspect name, role, score & alibi/motive line (strictly upright!)
			var max_ch := maxi(16, int((r.size.x - 16.0) / 6.8))
			draw_string(f_semi, Vector2(r.position.x + 8.0, r.position.y + 42.0), _clip_text(String(s["name"]), max_ch), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 15, Color.html("#1a140f"))

			var role_sc := String(s["role"])
			draw_string(f_reg, Vector2(r.position.x + 8.0, r.position.y + 60.0), _clip_text(role_sc, max_ch + 4), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 13, Color.html("#463626"))

			var detail_txt := ""
			if is_ex:
				var ex_ids: Array = ev.get("exonerated_by", [])
				var ex_names: Array[String] = []
				for ecid in ex_ids:
					var ec := case_obj.clue_by_id(String(ecid))
					ex_names.append(String(CLUE_KIND_LABELS.get(String(ec.get("kind", "")), "CLUE")))
				detail_txt = "Cleared by: %s" % (", ".join(ex_names).to_lower() if not ex_names.is_empty() else "their alibi")
			elif is_culprit:
				detail_txt = "Their alibi does not hold"
			else:
				detail_txt = String(s.get("alibi_claim", ""))
			# What they say for themselves, whole: it wraps into the room under it instead of being cut mid-word.
			var rows := maxi(1, int((r.size.y - 68.0) / 17.0))
			draw_multiline_string(f_reg, Vector2(r.position.x + 8.0, r.position.y + 80.0), detail_txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 13, rows, Color.html("#2e241b"))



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
	var zzt := Time.get_ticks_usec()
	selected_contract_id = contract_id
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd select_contract:437")
	contract_selected.emit(contract_id)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd select_contract:438")
	refresh()


func set_showcase_focus(contract_id: int, forced_deduction: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	showcase_highlight_contract_id = contract_id
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd set_showcase_focus:443")
	selected_contract_id = contract_id
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd set_showcase_focus:444")
	_forced_deduction_override = forced_deduction.duplicate(true)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd set_showcase_focus:445")
	refresh()


func _ensure_ui() -> void:
	var zzt := Time.get_ticks_usec()
	if _ui_built:
		return
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:451")
	_ui_built = true
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:452")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:453")
	theme = _Art.theme("manuscript", 1.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:454")
	_board_theme = theme
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:455")
	_ledger_theme = theme

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:457")
	var cols := HBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:458")
	cols.name = "Columns"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:459")
	cols.set_anchors_preset(Control.PRESET_FULL_RECT)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:460")
	cols.custom_minimum_size = MIN_SIZE
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:461")
	cols.add_theme_constant_override("separation", 20)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:462")
	add_child(cols)

	# ---- left: the writs posted here
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:465")
	var left := VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:466")
	left.name = "Writs"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:467")
	left.custom_minimum_size = Vector2(LIST_WIDTH, 0.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:468")
	left.add_theme_constant_override("separation", 8)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:469")
	cols.add_child(left)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:470")
	var l_head := HBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:471")
	left.add_child(l_head)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:472")
	var l_title := Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:473")
	l_title.text = ScreenWords.w("emergent.notice_board_view.writs_posted")
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:474")
	l_title.theme_type_variation = "SectionLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:475")
	l_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:476")
	l_head.add_child(l_title)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:477")
	_board_count_lbl = Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:478")
	_board_count_lbl.theme_type_variation = "SubtitleLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:479")
	_board_count_lbl.add_theme_font_size_override("font_size", 14)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:480")
	l_head.add_child(_board_count_lbl)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:481")
	left.add_child(HSeparator.new())
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:482")
	var l_scroll := ScrollContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:483")
	l_scroll.name = "WritScroll"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:484")
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:485")
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:486")
	l_scroll.follow_focus = true
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:487")
	left.add_child(l_scroll)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:488")
	_contract_list_box = VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:489")
	_contract_list_box.name = "WritCards"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:490")
	_contract_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:491")
	_contract_list_box.add_theme_constant_override("separation", 8)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:492")
	l_scroll.add_child(_contract_list_box)

	# ---- right: the writ being read
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:495")
	var right := VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:496")
	right.name = "Case"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:497")
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:498")
	right.add_theme_constant_override("separation", 8)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:499")
	cols.add_child(right)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:500")
	_case_title_lbl = Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:501")
	_case_title_lbl.name = "CaseTitle"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:502")
	_case_title_lbl.theme_type_variation = "HeadingLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:503")
	_case_title_lbl.add_theme_font_size_override("font_size", 22)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:504")
	_case_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:505")
	_case_title_lbl.custom_minimum_size = Vector2(420.0, 0.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:506")
	right.add_child(_case_title_lbl)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:507")
	_case_meta_lbl = Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:508")
	_case_meta_lbl.name = "CaseMeta"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:509")
	_case_meta_lbl.theme_type_variation = "SubtitleLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:510")
	_case_meta_lbl.add_theme_font_size_override("font_size", _Metrics.FLOOR_BODY)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:511")
	_case_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:512")
	_case_meta_lbl.custom_minimum_size = Vector2(420.0, 0.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:513")
	right.add_child(_case_meta_lbl)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:514")
	var conf_row := HBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:515")
	conf_row.add_theme_constant_override("separation", 12)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:516")
	right.add_child(conf_row)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:517")
	_case_conf_bar = ProgressBar.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:518")
	_case_conf_bar.name = "Certainty"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:519")
	_case_conf_bar.min_value = 0.0
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:520")
	_case_conf_bar.max_value = 100.0
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:521")
	_case_conf_bar.show_percentage = false
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:522")
	_case_conf_bar.custom_minimum_size = Vector2(160.0, 12.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:523")
	_case_conf_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:524")
	_case_conf_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:525")
	conf_row.add_child(_case_conf_bar)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:526")
	_case_conf_lbl = Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:527")
	_case_conf_lbl.name = "CertaintyLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:528")
	_case_conf_lbl.add_theme_font_size_override("font_size", 14)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:529")
	conf_row.add_child(_case_conf_lbl)

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:531")
	_clue_web = _ClueWebCanvas.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:532")
	_clue_web.name = "ClueWeb"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:533")
	_clue_web.custom_minimum_size = Vector2(520.0, 250.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:534")
	right.add_child(_clue_web)

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:536")
	var know := Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:537")
	know.text = ScreenWords.w("emergent.notice_board_view.what_you_know")
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:538")
	know.theme_type_variation = "SectionLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:539")
	right.add_child(know)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:540")
	_evidence_notes_box = VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:541")
	_evidence_notes_box.name = "Evidence"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:542")
	_evidence_notes_box.add_theme_constant_override("separation", 2)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:543")
	right.add_child(_evidence_notes_box)

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:545")
	_outcome_panel = PanelContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:546")
	_outcome_panel.name = "Outcome"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:547")
	_outcome_panel.theme_type_variation = "InnerRecessPanel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:548")
	_outcome_panel.visible = false
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:549")
	right.add_child(_outcome_panel)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:550")
	var o_col := VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:551")
	o_col.add_theme_constant_override("separation", 2)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:552")
	_outcome_panel.add_child(o_col)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:553")
	_outcome_title = Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:554")
	_outcome_title.theme_type_variation = "SectionLabel"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:555")
	o_col.add_child(_outcome_title)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:556")
	_outcome_text = Label.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:557")
	_outcome_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:558")
	_outcome_text.custom_minimum_size = Vector2(400.0, 0.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:559")
	o_col.add_child(_outcome_text)

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:561")
	_action_row = (load("res://ui/kit/word_row.gd") as GDScript).new() as Container     # wraps on a narrow board
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:562")
	_action_row.name = "Actions"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:563")
	_action_row.set(&"separation", 10)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:564")
	right.add_child(_action_row)
	# Lane b-pad: focus lands on the writ being read when the board opens; the right stick / Page keys scroll.
	# The back keys stay with the window's owner (WorldHudOrchestrator).
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _ensure_ui:567")
	_PadNav.attach(self, {preferred = focus_target})


## The writ being read: its title button (the board sorts it first). Null before the board has writs.
func focus_target() -> Control:
	var zzt := Time.get_ticks_usec()
	if _contract_list_box == null:
		return null
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd focus_target:574")
	var card := _contract_list_box.get_node_or_null("Writ_%d" % selected_contract_id)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd focus_target:575")
	var b: Control = card.find_child("Read", true, false) as Control if card != null else null
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd focus_target:576")
	return b if b != null and b.is_visible_in_tree() else null


func _focus_inside() -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_inside_tree():
		return false
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _focus_inside:582")
	var fo := get_viewport().gui_get_focus_owner()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _focus_inside:583")
	return fo != null and is_ancestor_of(fo)


func _refocus_after_rebuild() -> void:
	var zzt := Time.get_ticks_usec()
	if not is_visible_in_tree() or _focus_inside():
		return
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _refocus_after_rebuild:589")
	var t := focus_target()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _refocus_after_rebuild:590")
	if t == null:
		t = _PadNav.first_focusable(self)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _refocus_after_rebuild:592")
	if t != null:
		t.grab_focus()


func refresh() -> void:
	var zzt := Time.get_ticks_usec()
	if not _ui_built or engine == null:
		return
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:599")
	var all_contracts := engine.list_contracts()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:600")
	_board_count_lbl.text = ScreenWords.w("emergent.notice_board_view.in_all", {"all_contracts": all_contracts.size()})
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:601")
	var had_focus := _focus_inside()

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:603")
	if selected_contract_id == 0 or engine.get_contract(selected_contract_id).is_empty():
		if showcase_highlight_contract_id != 0 and not engine.get_contract(showcase_highlight_contract_id).is_empty():
			selected_contract_id = showcase_highlight_contract_id
		elif not all_contracts.is_empty():
			selected_contract_id = int((all_contracts[0] as Dictionary)["contract_id"])

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:609")
	_rebuild_contract_cards(all_contracts)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:610")
	_rebuild_clue_web_panel()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:611")
	_rebuild_outcome()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd refresh:612")
	if had_focus:
		_refocus_after_rebuild.call_deferred()


func _clear_children(node: Node) -> void:
	var zzt := Time.get_ticks_usec()
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


## "RELIC INQUEST" -> "Relic inquest"
static func _sentence(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := text.strip_edges()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _sentence:625")
	if t == "" or t != t.to_upper():
		return t
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _sentence:627")
	t = t.to_lower()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _sentence:628")
	return t.left(1).to_upper() + t.substr(1)


func _rebuild_contract_cards(all_contracts: Array[Dictionary]) -> void:
	var zzt := Time.get_ticks_usec()
	_clear_children(_contract_list_box)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:633")
	var f_lbl: Font = _Skin.tracked_font(_Skin.FONT_LABEL_REGULAR, 1)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:634")
	var f_semi: Font = _Skin.load_font(_Skin.FONT_BODY_SEMIBOLD)

	# One card for each kind of writ on the board (the chosen or the settled one of a kind first).
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:637")
	var by_arch: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:638")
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

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:652")
	var shown: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:653")
	for arch: String in RumourContractEngine.ARCHETYPE_ORDER:
		if by_arch.has(arch):
			shown.append(by_arch[arch] as Dictionary)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:656")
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
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_contract_cards:667")
	for c: Dictionary in shown:
		var cid := int(c["contract_id"])
		var is_sel := (cid == selected_contract_id)
		var card := PanelContainer.new()
		card.name = "Writ_%d" % cid
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = "LeafPanel" if is_sel else "InnerRecessPanel"

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var seal := _WaxSealBadge.new()
		seal.seal_color = Color.html(String(c.get("seal_color", "#8a221c")))
		seal.coin_text = str(int(c["escrow_coin_cp"]))
		seal.is_escalated = bool(c.get("escalated", false))
		seal.label_font = f_lbl
		seal.body_font = f_semi
		seal.tooltip_text = ScreenWords.w("emergent.notice_board_view.reward_copper", {"escrow_coin_cp": int(c["escrow_coin_cp"])})
		row.add_child(seal)

		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var kind_lbl := Label.new()
		kind_lbl.text = "%s · %s" % [_sentence(String(c.get("badge", ScreenWords.w("emergent.notice_board_view.writ")))), _format_status_pill(c)]
		kind_lbl.theme_type_variation = "SectionLabel"
		kind_lbl.add_theme_font_size_override("font_size", _Metrics.FLOOR_LABEL)
		kind_lbl.add_theme_color_override("font_color", _status_color(c))
		kind_lbl.clip_text = true
		kind_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(kind_lbl)

		var title_btn := Button.new()
		title_btn.name = "Read"
		title_btn.text = String(c["title"])
		title_btn.tooltip_text = String(c["title"])
		title_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_btn.theme_type_variation = "FlatChoiceButton"
		title_btn.add_theme_font_size_override("font_size", _Metrics.FLOOR_BODY)
		title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_btn.pressed.connect(func() -> void: select_contract(cid))
		info.add_child(title_btn)

		var meta := Label.new()
		meta.text = String(c["settlement_name"])
		meta.theme_type_variation = "SubtitleLabel"
		meta.add_theme_font_size_override("font_size", 14)
		meta.clip_text = true
		meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(meta)

		_contract_list_box.add_child(card)


func _rebuild_clue_web_panel() -> void:
	var zzt := Time.get_ticks_usec()
	var c := engine.get_contract(selected_contract_id)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:727")
	var ic := engine.get_case(selected_contract_id)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:728")
	_clear_children(_evidence_notes_box)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:729")
	_clear_children(_action_row)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:730")
	if c.is_empty() or ic == null:
		_case_title_lbl.text = ScreenWords.w("emergent.notice_board_view.no_writ_chosen")
		_case_meta_lbl.text = ScreenWords.w("emergent.notice_board_view.nothing_is_posted_here_yet")
		_case_conf_bar.value = 0.0
		_case_conf_lbl.text = ""
		_clue_web.bind_case(null, {}, {}, null, null, null)
		return

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:738")
	var ded: Dictionary = _forced_deduction_override if not _forced_deduction_override.is_empty() else engine.evaluate_deduction_for_slot(viewer_slot, selected_contract_id)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:739")
	if ded.is_empty():
		ded = ic.solve_for_clues([])

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:742")
	var conf_pct := int(ded.get("confidence_bps", 0)) / 100
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:743")
	var g_cnt := int(ded.get("gathered_count", 0))
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:744")
	var tot_cnt := int(ded.get("total_clues", ic.clues.size()))
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:745")
	_case_title_lbl.text = String(c["title"])
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:746")
	_case_meta_lbl.text = ScreenWords.w("emergent.notice_board_view.posted_by_at_reward_copper_and", {"issuer_name": String(c["issuer_name"]), "settlement_name": String(c["settlement_name"]), "faction_name": String(c["faction_name"]), "escrow_coin_cp": int(c["escrow_coin_cp"]), "full_evidence_bonus_": int(c["full_evidence_bonus_cp"])})
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:747")
	_case_conf_bar.value = float(conf_pct)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:748")
	_case_conf_lbl.text = (ScreenWords.w("emergent.notice_board_view.of_leads_followed", {"g_cnt": g_cnt, "tot_cnt": tot_cnt})) + ("" if g_cnt == 0 else ScreenWords.w("emergent.notice_board_view.sure", {"conf_pct": conf_pct}))

	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:750")
	var f_body: Font = _Skin.load_font(_Skin.FONT_BODY_REGULAR)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:751")
	var f_bold: Font = _Skin.load_font(_Skin.FONT_BODY_SEMIBOLD)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:752")
	var f_lbl: Font = _Skin.tracked_font(_Skin.FONT_LABEL_REGULAR, 1)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:753")
	_clue_web.bind_case(ic, ded, c, f_body, f_bold, f_lbl)

	# What the reader has learned
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:756")
	var gathered_ids: Array = ded.get("gathered_clue_ids", [])
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:757")
	if gathered_ids.is_empty():
		var empty_l := Label.new()
		empty_l.text = ScreenWords.w("emergent.notice_board_view.nothing_yet_take_the_writ_and")
		empty_l.theme_type_variation = "SubtitleLabel"
		empty_l.add_theme_font_size_override("font_size", _Metrics.FLOOR_BODY)
		_evidence_notes_box.add_child(empty_l)
	else:
		var refuted_rh: Array = ded.get("refuted_red_herrings", [])
		var max_lines := mini(3, gathered_ids.size())
		for i in max_lines:
			var cid_s := String(gathered_ids[i])
			var cl := ic.clue_by_id(cid_s)
			var false_trail := bool(cl.get("is_red_herring", false)) and (cid_s in refuted_rh)
			var tag_s := "False trail" if false_trail else String(CLUE_KIND_LABELS.get(String(cl.get("kind", "")), "Clue"))
			var line := Label.new()
			line.text = "%s: %s. %s" % [tag_s, String(cl["title"]), String(cl["summary"])]
			line.add_theme_font_size_override("font_size", _Metrics.FLOOR_BODY)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.custom_minimum_size = Vector2(400.0, 0.0)
			if false_trail:
				line.add_theme_color_override("font_color", Color.html("#7c2520"))
			_evidence_notes_box.add_child(line)
		if gathered_ids.size() > max_lines:
			var more := Label.new()
			more.text = ScreenWords.w("emergent.notice_board_view.and_more_on_the_web_above", {"gathered_ids": int((gathered_ids.size() - max_lines))})
			more.theme_type_variation = "SubtitleLabel"
			more.add_theme_font_size_override("font_size", 14)
			_evidence_notes_box.add_child(more)

	# What the reader can do (requests only; the engine decides)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:787")
	var is_open := String(c["status"]) == "open"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:788")
	var deduced_id := int(ded.get("deduced_culprit_id", 0))
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:789")
	var next_clue_id := ""
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:790")
	for cl: Dictionary in ic.clues:
		var clid := String(cl["clue_id"])
		if not (clid in gathered_ids):
			next_clue_id = clid
			break
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:795")
	var accused_name := ""
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:796")
	for sus_v: Variant in ic.suspects:
		if sus_v is Dictionary and int((sus_v as Dictionary).get("suspect_id", 0)) == deduced_id:
			accused_name = String((sus_v as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:799")
	var contract_id := selected_contract_id
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:800")
	_add_action("Take", "Take the Writ", "Put your name to this writ.", not is_open, false,
		&"emergent_accept_contract", {"contract_id": contract_id})
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:802")
	_add_action("Lead", "Follow a Lead", "Look into the next lead on the web.", (not is_open) or next_clue_id.is_empty(), false,
		&"emergent_investigate_clue", {"contract_id": contract_id, "clue_id": next_clue_id})
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:804")
	_add_action("Accuse", "Accuse" if accused_name == "" else "Accuse %s" % accused_name.get_slice(" ", 0),
		"Name the one the evidence points to. A wrong name ruins an innocent.", (not is_open) or deduced_id == 0, conf_pct >= 50,
		&"emergent_deduce_culprit", {"contract_id": contract_id, "accused_suspect_id": deduced_id})
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:807")
	_add_action("Bribe", "Take the Bribe", "Bury the matter for hush money. The culprit goes free.", not is_open, false,
		&"emergent_cover_up", {"contract_id": contract_id})
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_clue_web_panel:809")
	if String(c["resolution_kind"]) == "true_conviction" and not bool(c["bounty_claimed"]):
		_add_action("Claim", "Claim the Reward", "Collect what the writ promised.", false, true,
			&"emergent_claim_bounty", {"contract_id": contract_id})


func _add_action(node_name: String, text: String, hint: String, off: bool, primary: bool, op: StringName, args: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var b := Button.new()
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:816")
	b.name = node_name
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:817")
	b.text = text
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:818")
	b.tooltip_text = hint
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:819")
	b.disabled = off
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:820")
	b.clip_text = true
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:821")
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:822")
	b.add_theme_font_size_override("font_size", 14)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:823")
	b.custom_minimum_size = Vector2(0.0, 40.0)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:824")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:825")
	if primary and not off:
		b.theme_type_variation = "PrimaryButton"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:827")
	b.pressed.connect(func() -> void: command_requested.emit(op, args, viewer_slot))
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _add_action:828")
	_action_row.add_child(b)


## How the chosen writ ended, once it has: one plain paragraph, from the engine's own record of it.
func _rebuild_outcome() -> void:
	var zzt := Time.get_ticks_usec()
	_outcome_panel.visible = false
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:834")
	var rec: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:835")
	var restrike: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:836")
	for r: Dictionary in engine.world_consequences:
		if int(r.get("contract_id", -1)) == selected_contract_id and String(r.get("outcome", "")) != "culprit_restrike":
			rec = r
		if String(r.get("outcome", "")) == "culprit_restrike" and int(r.get("prior_contract_id", 0)) == selected_contract_id:
			restrike = r
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:841")
	if rec.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:843")
	var title := ""
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:844")
	var text := ""
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:845")
	match String(rec.get("outcome", "")):
		"true_conviction":
			title = ScreenWords.w("emergent.notice_board_view.justice_done")
			text = ScreenWords.w("emergent.notice_board_view.was_convicted_in_on_of_leads", {"accused_name": String(rec.get("accused_name", ScreenWords.w("emergent.notice_board_view.the_culprit"))), "settlement_name": String(rec.get("settlement_name", ScreenWords.w("emergent.notice_board_view.the_town"))), "clues_gathered": int(rec.get("clues_gathered", 0)), "total_clues": int(rec.get("total_clues", 0))})
			var c_con := engine.get_contract(selected_contract_id)
			var iid := int(c_con.get("provenance_item_id", 0))
			if iid != 0 and ledger != null:
				var it := ledger.get_item(int(rec.get("player_slot", viewer_slot)), iid)
				if it != null:
					text += ScreenWords.w("emergent.notice_board_view.you_were_given", {"display_name": it.display_name})
		"false_accusation":
			title = ScreenWords.w("emergent.notice_board_view.an_innocent_disgraced")
			text = ScreenWords.w("emergent.notice_board_view.was_wrongly_named_in_the", {"accused_name": String(rec.get("accused_name", ScreenWords.w("emergent.notice_board_view.an_innocent"))), "settlement_name": String(rec.get("settlement_name", ScreenWords.w("emergent.notice_board_view.the_town")))})
		"bribe_cover_up":
			title = ScreenWords.w("emergent.notice_board_view.buried_for_coin")
			text = ScreenWords.w("emergent.notice_board_view.you_took_copper_to_bury_the", {"hush_money_cp": int(rec.get("hush_money_cp", 0)), "settlement_name": String(rec.get("settlement_name", ScreenWords.w("emergent.notice_board_view.the_town"))), "culprit_name": String(rec.get("culprit_name", ScreenWords.w("emergent.notice_board_view.the_culprit")))})
			if not restrike.is_empty():
				text += ScreenWords.w("emergent.notice_board_view.they_have_struck_again_and_a", {"settlement_name": String(restrike.get("settlement_name", ScreenWords.w("emergent.notice_board_view.the_town")))})
		_:
			return
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:865")
	_outcome_title.text = title
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:866")
	_outcome_text.text = text
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:867")
	_outcome_text.add_theme_font_size_override("font_size", _Metrics.FLOOR_BODY)
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _rebuild_outcome:868")
	_outcome_panel.visible = true


static func _format_status_pill(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if bool(c.get("escalated", false)) and String(c["status"]) == "open":
		return "Urgent"
	zzt = LoadTrace.zz(zzt, "notice_board_view.gd _format_status_pill:874")
	match String(c.get("resolution_kind", "")):
		"true_conviction":
			return "Settled and paid" if bool(c.get("bounty_claimed", false)) else "Settled"
		"false_accusation":
			return "Wrongly settled"
		"bribe_cover_up":
			return "Buried"
		_:
			return "Open"


static func _status_color(c: Dictionary) -> Color:
	var zzt := Time.get_ticks_usec()
	match String(c.get("resolution_kind", "")):
		"true_conviction":
			return Color.html("#1a5233")
		"false_accusation":
			return Color.html("#8e1e18")
		"bribe_cover_up":
			return Color.html("#6b3b08")
		_:
			return Color.html("#4a2e12")
