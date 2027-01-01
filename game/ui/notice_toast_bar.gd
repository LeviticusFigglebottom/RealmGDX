class_name NoticeToastBar
extends Control
## Reusable unified surfacing toast & arrival-digest bar (docs/UI_SCREENS.md §3.6, docs/SURFACING.md).
##
## Binds to a Step 0 NoticeFeed (res://core/notice_feed.gd) for a single `player_slot: int`:
##   - Zero player singletons (strictly MULTIPLAYER_READY; each slot gets its own bar/cursor).
##   - Polls `now` toasts (respecting rate-limit flushes and ×N repeat merges) with a capped visible stack.
##   - Renders `news_on_arrival` digest banners (up to 5 lines, destination culture skin, player-caused badge).
##   - Styled via UiSkin (neutral Realm skin by default; supports dark / rot_ground override).
##   - Auto-fades cleanly without stealing focus, and hides cleanly when suppressed by dialogue or pause menus.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const PlayerWordsT := preload("res://ui/kit/player_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const MAX_ARRIVAL_LINES := 5
const TOAST_PAD_H := 26.0
const TOAST_PAD_V := 8.0
const TOAST_MAX_CARD_H := 136.0
const SAFE_EDGE_PX := 32.0   # Metrics.SAFE: nothing sits closer to the canvas edge

var feed: NoticeFeed = null
var player_slot: int = 0
var max_visible_toasts: int = 2
var toast_duration_s: float = 5.5
var toast_fade_s: float = 1.0
var digest_duration_s: float = 9.0
var digest_fade_s: float = 1.2
var auto_poll: bool = true
var text_scale: float = 1.0
var dark_override: bool = false
var use_rot_ground: bool = false
var suppressed: bool = false
## P3 combat-feel: the host holds notices while this player is fighting. Only what he must know at once still shows
## (URGENT_IN_FIGHT, or importance at or above URGENT_IMPORTANCE); the rest wait and come one at a time afterwards.
var held: bool = false
## A window stands over the picture (a trade, a chest): nothing is shown half behind it. What comes meanwhile waits, all of it, and what
## stood there has its time when the window is shut.
var behind_window := false
const URGENT_IN_FIGHT: Array[String] = ["event.FireStarted", "event.Sacked", "event.PlayerJoined", "event.PlayerLeft"]
const URGENT_IMPORTANCE := 0.95
const AFTER_HOLD_GAP_S := 2.4
var _backlog := false
## Cloud Z first hour: the host's pacing gate (ValleyFirstHour.feed_gate): Callable(item) -> GATE_SHOW, GATE_WAIT
## (asked again on the next poll) or GATE_DROP (let go unshown: the board and the journal keep it). Unset: all show.
var gate: Callable = Callable()
const GATE_SHOW := 0
const GATE_WAIT := 1
const GATE_DROP := 2
## Notices that reached the screen as a card, and their words (the first 200), for tests that count what a player saw.
signal fall_told(who: String)
## Tests only (test_one_event_one_notice.gd): a card does not silence the notice of the same fall, as it was.
static var planted_says_twice := false
var _card_told := {}          # the name of who fell -> how long a notice of the same fall stays unsaid
const CARD_TOLD_S := 20.0
var cards_shown := 0
var shown_texts: Array[String] = []
var _backlog_gap := 0.0

var active_skin_id: String = "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}
var digest_skin_id: String = "neutral"
var digest_theme: Theme = null

var _toast_stack: VBoxContainer
var _active_toasts: Array[Dictionary] = []   # [{seq, count, age, text, entry_key, card, count_lbl, body_lbl}]
var _seen_counts: Dictionary = {}            # seq (int) -> last seen merge count (int)
var _elapsed_ms: int = 0

var _digest_panel: PanelContainer
var _digest_col: VBoxContainer
var _digest_eyebrow: Label
var _digest_title: Label
var _digest_list: VBoxContainer
var _digest_lines: Array[String] = []
var _digest_age: float = -1.0
var _snapping_layout: bool = false
var _viewport_connected: bool = false


func _ready() -> void:
	name = "NoticeToastBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	_build()
	_refresh_theme()
	var vp := get_viewport()
	if vp != null and not _viewport_connected:
		vp.size_changed.connect(_on_viewport_resized)
		_viewport_connected = true
	_layout()
	_sync_visibility()


func _exit_tree() -> void:
	if _viewport_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_viewport_connected = false


static func _lock_top_left(ctrl: Control) -> void:
	ctrl.anchor_left = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_right = 0.0
	ctrl.anchor_bottom = 0.0
	ctrl.grow_horizontal = Control.GROW_DIRECTION_END
	ctrl.grow_vertical = Control.GROW_DIRECTION_END
	ctrl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _build() -> void:
	_toast_stack = VBoxContainer.new()
	_toast_stack.name = "ToastStack"
	_toast_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_stack.focus_mode = Control.FOCUS_NONE
	_toast_stack.add_theme_constant_override("separation", 8)
	_lock_top_left(_toast_stack)
	add_child(_toast_stack)

	# Arrival Digest banner (hidden until show_arrival_digest / drain_arrival_digest is called)
	_digest_panel = PanelContainer.new()
	_digest_panel.name = "ArrivalDigestBanner"
	_digest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_digest_panel.focus_mode = Control.FOCUS_NONE
	_digest_panel.rotation = 0.0
	_digest_panel.visible = false
	_digest_panel.clip_contents = true
	_lock_top_left(_digest_panel)
	_digest_panel.resized.connect(_on_digest_resized)
	add_child(_digest_panel)

	var dv := VBoxContainer.new()
	dv.name = "DigestColumn"
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dv.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dv.add_theme_constant_override("separation", 2)
	_digest_panel.add_child(dv)
	_digest_col = dv

	_digest_eyebrow = Label.new()
	_digest_eyebrow.name = "DigestEyebrow"
	_digest_eyebrow.theme_type_variation = "SectionLabel"
	_digest_eyebrow.text = ScreenWords.w("notice.digest_eyebrow")
	_digest_eyebrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(_digest_eyebrow)

	_digest_title = Label.new()
	_digest_title.name = "DigestTitle"
	_digest_title.theme_type_variation = "TitleLabel"
	_digest_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(_digest_title)

	var dsep := HSeparator.new()
	dsep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(dsep)

	_digest_list = VBoxContainer.new()
	_digest_list.name = "DigestLines"
	_digest_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_digest_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_digest_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_digest_list.add_theme_constant_override("separation", 2)
	dv.add_child(_digest_list)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if is_finite(sz.x) and is_finite(sz.y) and sz.x >= 320.0 and sz.y >= 240.0:
			return sz
	return Vector2(1600.0, 900.0)


func _toast_body_font_size(vh: int) -> int:
	return Metrics.font(16.0, Metrics.hud_text_scale(text_scale), Metrics.FLOOR_BODY)


func _digest_body_font_size(vh: int) -> int:
	return Metrics.font(16.0, Metrics.hud_text_scale(text_scale), Metrics.FLOOR_BODY)


func _refresh_theme() -> void:
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	var ctx := {
		"is_dark_place": dark_override,
		"dark_place": dark_override,
		"is_rot_site": use_rot_ground,
		"rot_site": use_rot_ground,
	}
	active_skin_id = SkinLib.resolve_skin_id("toasts", ctx)
	var rot_flag: bool = active_skin_id == "dark" and SkinLib.is_rot_ground_context("toasts", ctx)
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", rot_flag)
	# Notices are HUD furniture: hud_iron words on a soft wash, never a bordered card.
	active_theme = Art.theme("hud_iron", text_scale)
	if _toast_stack != null:
		_toast_stack.theme = active_theme
	var card_sb := _build_toast_card_stylebox(active_skin_id, rot_flag)
	var toast_fsz := _toast_body_font_size(vh)
	for rec: Dictionary in _active_toasts:
		var card: PanelContainer = rec["card"]
		if is_instance_valid(card):
			card.theme = active_theme
			card.add_theme_stylebox_override(&"panel", card_sb)
			card.rotation = 0.0
		var body_lbl: Label = rec.get("body_lbl", null)
		if is_instance_valid(body_lbl):
			body_lbl.add_theme_font_size_override(&"font_size", toast_fsz)


static func _build_toast_card_stylebox(skin_id: String, _rot_flag: bool) -> StyleBox:
	var mod := Color(0.8, 0.86, 1.0, 1.0) if skin_id == "dark" else Color.WHITE
	return Art.slice("hud_iron/wash", {modulate = mod, content = Vector4(TOAST_PAD_H, TOAST_PAD_V, TOAST_PAD_H, TOAST_PAD_V + 2.0)})


func _on_viewport_resized() -> void:
	_refresh_theme()
	if _digest_panel != null and _digest_panel.visible:
		_apply_digest_theme(digest_skin_id)
	_layout()


func _on_digest_resized() -> void:
	if _snapping_layout or _digest_panel == null or not is_instance_valid(_digest_panel):
		return
	var vs := _viewport_size()
	var max_dh := clampf(vs.y * 0.45, 260.0, 380.0)
	if _digest_panel.size.y > max_dh + 2.0:
		_snap_layout()


func _estimate_wrapped_label_height(lbl: Label, max_w: float, fallback_fsz: int) -> float:
	if lbl == null or not is_instance_valid(lbl):
		return float(fallback_fsz) * 1.25
	var fsz := lbl.get_theme_font_size(&"font_size")
	if fsz <= 0:
		fsz = fallback_fsz
	var font: Font = lbl.get_theme_font(&"font")
	var line_h := maxf(float(fsz) * 1.25, font.get_height(fsz) if font != null else float(fsz) * 1.25)
	if font == null or lbl.text.is_empty():
		return line_h
	var ms := font.get_multiline_string_size(
		lbl.text,
		lbl.horizontal_alignment,
		max_w,
		fsz,
		-1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	)
	return maxf(line_h, ms.y)


func _snap_layout() -> void:
	if _snapping_layout:
		return
	_snapping_layout = true
	var vs := _viewport_size()
	# Toasts live in the HUD layout's `toasts` region (right column, under the clock; HudLayout).
	var treg := Layout.region(Layout.TOASTS, vs)
	var toast_w: float = treg.size.x
	var inner_toast_w: float = maxf(200.0, toast_w - TOAST_PAD_H * 2.0)
	var top_y: float = treg.position.y
	var n_cards := maxi(1, _active_toasts.size())
	var card_cap := minf(TOAST_MAX_CARD_H, floorf((treg.size.y - 8.0 * float(n_cards - 1)) / float(n_cards)))

	if _toast_stack != null:
		_lock_top_left(_toast_stack)
		var total_stack_h := 0.0
		var body_fsz := _toast_body_font_size(int(round(vs.y)))
		var lbl_fsz := Metrics.font(13.0, Metrics.hud_text_scale(text_scale), Metrics.FLOOR_HUD_NUMBER)
		for i in _active_toasts.size():
			var rec: Dictionary = _active_toasts[i]
			var card: PanelContainer = rec.get("card", null)
			var vb: VBoxContainer = rec.get("vb", null)
			var body_lbl: Label = rec.get("body_lbl", null)
			if is_instance_valid(vb):
				vb.custom_minimum_size = Vector2(inner_toast_w, 0.0)
				vb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if is_instance_valid(body_lbl):
				body_lbl.add_theme_font_size_override(&"font_size", body_fsz)
				body_lbl.custom_minimum_size = Vector2(inner_toast_w, 0.0)
				body_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				body_lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if is_instance_valid(card):
				var hdr_h := maxf(16.0, float(lbl_fsz) * 1.35)
				var raw_body_h := _estimate_wrapped_label_height(body_lbl, inner_toast_w, body_fsz)
				var line_h := ceilf(float(body_fsz) * 1.38)
				var room_h := card_cap - hdr_h - 4.0 - TOAST_PAD_V * 2.0
				var max_lines := clampi(int(floorf(room_h / line_h)), 1, 3)
				if is_instance_valid(body_lbl):
					body_lbl.max_lines_visible = max_lines
				var body_h := minf(raw_body_h, line_h * float(max_lines))
				var card_h := clampf(ceilf(hdr_h + 4.0 + body_h + TOAST_PAD_V * 2.0), 48.0, card_cap)
				_lock_top_left(card)
				card.custom_minimum_size = Vector2(toast_w, card_h)
				card.size = Vector2(toast_w, card_h)
				total_stack_h += card_h
				if i > 0:
					total_stack_h += 8.0
		_toast_stack.position = Vector2(treg.end.x - toast_w, top_y).round()
		Layout.tag(_toast_stack, Layout.TOASTS)
		_toast_stack.custom_minimum_size = Vector2(toast_w, 0.0)
		_toast_stack.size = Vector2(toast_w, total_stack_h)

	if _digest_panel != null:
		_lock_top_left(_digest_panel)
		# The arrival digest is a centred card under the compass: the HUD layout's `digest` region.
		var dreg := Layout.region(Layout.DIGEST, vs)
		var dw: float = dreg.size.x
		var sb: StyleBox = _digest_panel.get_theme_stylebox(&"panel", &"PanelContainer")
		var pad_x := (sb.content_margin_left + sb.content_margin_right) if sb != null else 56.0
		var pad_y := (sb.content_margin_top + sb.content_margin_bottom) if sb != null else 56.0
		var inner_dw := maxf(240.0, dw - pad_x)
		var digest_fsz := _digest_body_font_size(int(round(vs.y)))
		var title_fsz := clampi(int(round(float(vs.y) / 42.0 * clampf(text_scale, 0.85, 1.3))), 17, 24)
		if _digest_title != null:
			_digest_title.add_theme_font_size_override(&"font_size", title_fsz)
		if _digest_col != null:
			_digest_col.custom_minimum_size = Vector2(inner_dw, 0.0)
		if _digest_list != null:
			_digest_list.custom_minimum_size = Vector2(inner_dw, 0.0)
			for ch: Node in _digest_list.get_children():
				if ch is Label:
					var dl := ch as Label
					dl.add_theme_font_size_override(&"font_size", digest_fsz)
					dl.custom_minimum_size = Vector2(inner_dw, 0.0)
					dl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
					dl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var max_2line_h := ceilf(float(digest_fsz) * 1.38 * 2.0)
		var est_dh := pad_y + 18.0 + (float(title_fsz) * 1.35 if (_digest_title != null and _digest_title.visible) else 0.0) + 18.0
		if _digest_list != null:
			var l_idx := 0
			for ch: Node in _digest_list.get_children():
				if ch is Label:
					est_dh += minf(ceilf(_estimate_wrapped_label_height(ch as Label, inner_dw, digest_fsz)), max_2line_h)
					if l_idx > 0:
						est_dh += 4.0
					l_idx += 1
		var dh := clampf(ceilf(est_dh), 96.0, dreg.size.y)
		_digest_panel.custom_minimum_size = Vector2(dw, 0.0)
		_digest_panel.size = Vector2(dw, dh)
		_digest_panel.position = Vector2(dreg.position.x, dreg.position.y).round()
		_digest_panel.clip_contents = true
		Layout.tag(_digest_panel, Layout.DIGEST)
	_snapping_layout = false


func _layout() -> void:
	_snap_layout()
	if is_inside_tree():
		call_deferred(&"_snap_layout")


## Switches toast styling between Neutral Realm (default) and Dark Place override (with optional rot ground).
func set_dark_override(dark_on: bool, rot_on: bool = false) -> void:
	dark_override = dark_on
	use_rot_ground = rot_on and dark_on
	_refresh_theme()


## Binds this toast bar strictly to one player_slot on a NoticeFeed instance (no singletons).
func bind_feed(p_feed: NoticeFeed, p_slot: int) -> void:
	feed = p_feed
	player_slot = p_slot
	_seen_counts.clear()
	clear_toasts()
	if feed != null and NoticeFeed.is_valid_slot(player_slot) and not feed.has_slot(player_slot):
		feed.register_slot(player_slot)
	poll()


## Suppresses or restores visual display (e.g. hidden while dialogue or pause menu is open).
func set_suppressed(on: bool) -> void:
	suppressed = on
	_sync_visibility()


func _sync_visibility() -> void:
	var has_content: bool = (not _active_toasts.is_empty()) or (_digest_panel != null and _digest_panel.visible)
	visible = (not suppressed) and has_content


## Polls the bound NoticeFeed for this slot's new or merged `now` toasts. Returns count of added/updated entries.
func poll(now_ms: int = -1) -> int:
	if feed == null or not feed.has_slot(player_slot):
		return 0
	if now_ms >= 0:
		feed.flush_pending_toasts(player_slot, now_ms)
	var toasts: Array = feed.get_toasts(player_slot)
	var touched := 0
	for item_v in toasts:
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v
		var seq: int = int(item.get("seq", 0))
		var cnt: int = maxi(1, int(item.get("count", 1)))
		var item_ms: int = int(item.get("last_ms", 0))
		if item_ms > _elapsed_ms:
			_elapsed_ms = item_ms
		if not _seen_counts.has(seq):
			if _must_wait(item):
				continue
			var g := int(gate.call(item)) if gate.is_valid() else GATE_SHOW
			if g == GATE_WAIT:
				continue
			_seen_counts[seq] = cnt
			if g == GATE_DROP or _told_by_card(item):
				continue
			_push_toast_card(item)
			touched += 1
		elif cnt > int(_seen_counts[seq]):
			_seen_counts[seq] = cnt
			if not _update_active_toast(seq, cnt, String(item.get("text", ""))):
				_push_toast_card(item)
			touched += 1
	if not held and not behind_window and _backlog and _backlog_gap <= 0.0:
		_backlog = false                  # nothing left waiting
	_sync_visibility()
	return touched


## A card of its own has just told who fell: the notice of the same fall ("A fight won") goes into the journal only, whether it comes
## after the card or already stands. Every place that shows such a card says so here, with the name its notice has.
func card_tells(who_fell: String) -> void:
	if who_fell.strip_edges() == "" or planted_says_twice:
		return
	_card_told[who_fell] = CARD_TOLD_S
	fall_told.emit(who_fell)
	for i in range(_active_toasts.size() - 1, -1, -1):
		if _told_by_card(_active_toasts[i]):
			_remove_toast_at(i)


func _told_by_card(item: Dictionary) -> bool:
	return String(item.get("entry_key", "")) in ["deed.Defeat", "deed.Kill"] and _card_told.keys().any(func(n: String) -> bool: return String(item.get("text", "")).contains(n))


## True while `item` has to wait: a fight is on, or others held by it are still being shown one by one.
func _must_wait(item: Dictionary) -> bool:
	if behind_window:
		_backlog = true
		return true
	if held:
		if String(item.get("entry_key", "")) in URGENT_IN_FIGHT or float(item.get("importance", 0.0)) >= URGENT_IMPORTANCE:
			return false
		_backlog = true
		return true
	if not _backlog:
		return false
	if _backlog_gap > 0.0:
		return true
	_backlog_gap = AFTER_HOLD_GAP_S
	return false


func set_behind_window(on: bool) -> void:
	if behind_window and not on:
		_backlog_gap = 1.0                # a breath after the page is gone
	behind_window = on


func set_held(on: bool) -> void:
	if held and not on:
		_backlog_gap = 1.0                # a breath after the last blow before anything speaks
	elif on and not held:
		for rec: Dictionary in _active_toasts:          # what is up when the fight starts clears the view
			if not (String(rec["entry_key"]) in URGENT_IN_FIGHT):
				rec["age"] = maxf(float(rec["age"]), toast_duration_s)
	held = on


## The small heading over a notice, in the player's words (P3 combat-feel: it was the event's code name in capitals,
## "WORLD · SPELLDISCOVERED", "DEED · KILL"). A kind with no heading of its own takes its family's.
const HEADINGS := {
	"deed": "notice.word_of_your_deed", "situation": "notice.trouble_brewing", "event": "notice.tidings", "": "notice.notice",
	"deed.kill": "notice.blood_on_your_hands", "deed.wound": "notice.blood_drawn", "deed.assault": "notice.a_blow_struck", "deed.theft": "notice.light_fingers",
	"deed.pickpocket": "notice.light_fingers", "deed.arson": "notice.fire_set", "deed.trespass": "notice.where_you_should_not_be",
	"deed.rescue": "notice.a_life_saved", "deed.spared": "notice.mercy_shown", "deed.defeat": "notice.a_fight_won", "deed.yield": "notice.a_fight_lost",
	"deed.recruit": "notice.a_new_companion", "deed.extinguish": "notice.fire_fought",
	"event.spelldiscovered": "notice.something_learned", "event.techniquelearned": "notice.something_learned", "event.duel": "notice.steel_drawn",
	"event.brawl": "notice.steel_drawn", "event.firestarted": "notice.fire", "event.firefought": "notice.fire", "event.monsterraid": "notice.beasts_abroad",
	"event.playerjoined": "notice.fellow_travellers", "event.playerleft": "notice.fellow_travellers",
}


func _category_label(entry_key: String, player_caused: bool) -> String:
	var k := entry_key.to_lower()
	var family := k.get_slice(".", 0) if k.contains(".") else ("deed" if player_caused else "")
	return ScreenWords.w(HEADINGS.get(k, HEADINGS.get(family, HEADINGS[""])))


func _push_toast_card(item: Dictionary) -> void:
	if _toast_stack == null:
		return
	cards_shown += 1
	if shown_texts.size() < 200:
		shown_texts.append(String(item.get("text", "")))
	if active_theme == null:
		_refresh_theme()

	# Enforce visible stack cap (evict oldest card first so newest urgent notice is always shown).
	while _active_toasts.size() >= maxi(1, max_visible_toasts):
		_remove_toast_at(0)

	var seq: int = int(item.get("seq", 0))
	var cnt: int = maxi(1, int(item.get("count", 1)))
	var text: String = String(item.get("text", "")).strip_edges()
	var entry_key: String = String(item.get("entry_key", ""))
	var player_caused: bool = bool(item.get("player_caused", false))

	var vs := _viewport_size()
	var toast_w: float = clampf(vs.x * 0.27, 300.0, minf(440.0, maxf(300.0, vs.x - SAFE_EDGE_PX * 2.0)))
	var inner_toast_w: float = maxf(200.0, toast_w - TOAST_PAD_H * 2.0)

	var card := PanelContainer.new()
	card.name = "NoticeToast_%d" % seq
	card.theme = active_theme
	card.add_theme_stylebox_override(&"panel", _build_toast_card_stylebox(active_skin_id, use_rot_ground and active_skin_id == "dark"))
	card.rotation = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.focus_mode = Control.FOCUS_NONE
	card.clip_contents = true
	_lock_top_left(card)
	card.custom_minimum_size = Vector2(toast_w, 48.0)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.custom_minimum_size = Vector2(inner_toast_w, 0.0)
	vb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var cat := Label.new()
	cat.name = "CategoryLabel"
	cat.theme_type_variation = "SectionLabel"
	cat.text = _category_label(entry_key, player_caused)
	cat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat.clip_text = true
	cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(cat)

	var count_lbl := Label.new()
	count_lbl.name = "CountBadge"
	count_lbl.theme_type_variation = "SectionLabel"
	count_lbl.text = "×%d" % cnt if cnt > 1 else ""
	count_lbl.visible = cnt > 1
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(count_lbl)

	var body := Label.new()
	body.name = "ToastBody"
	body.text = InputPrompt.fill(PlayerWordsT.our_names(text), player_slot)   # "[@action]" reads as the key bound now
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.max_lines_visible = 3
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	body.add_theme_font_size_override(&"font_size", _toast_body_font_size(int(round(vs.y))))
	body.custom_minimum_size = Vector2(inner_toast_w, 0.0)
	body.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(body)

	_toast_stack.add_child(card)
	_active_toasts.append({
		"seq": seq,
		"count": cnt,
		"age": 0.0,
		"text": text,
		"entry_key": entry_key,
		"card": card,
		"vb": vb,
		"count_lbl": count_lbl,
		"body_lbl": body,
	})
	_layout()
	_sync_visibility()


func _update_active_toast(seq: int, new_count: int, new_text: String) -> bool:
	for rec: Dictionary in _active_toasts:
		if int(rec["seq"]) == seq:
			rec["count"] = new_count
			rec["age"] = 0.0
			var card: PanelContainer = rec["card"]
			if is_instance_valid(card):
				card.modulate.a = 1.0
			var count_lbl: Label = rec["count_lbl"]
			if is_instance_valid(count_lbl):
				count_lbl.text = "×%d" % new_count if new_count > 1 else ""
				count_lbl.visible = new_count > 1
			if new_text != "":
				rec["text"] = new_text
				var body_lbl: Label = rec["body_lbl"]
				if is_instance_valid(body_lbl):
					body_lbl.text = InputPrompt.fill(PlayerWordsT.our_names(new_text), player_slot)
				_layout()
			return true
	return false


func _remove_toast_at(idx: int) -> void:
	if idx < 0 or idx >= _active_toasts.size():
		return
	var rec: Dictionary = _active_toasts[idx]
	_active_toasts.remove_at(idx)
	var card: PanelContainer = rec["card"]
	if is_instance_valid(card):
		if card.get_parent() == _toast_stack:
			_toast_stack.remove_child(card)
		card.queue_free()


func clear_toasts() -> void:
	while not _active_toasts.is_empty():
		_remove_toast_at(0)
	_sync_visibility()


func _apply_digest_theme(culture_id: String) -> void:
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	var ctx := {
		"destination_settlement": culture_id,
		"settlement_culture": culture_id,
		"is_dark_place": dark_override,
		"dark_place": dark_override,
		"is_rot_site": use_rot_ground,
		"rot_site": use_rot_ground,
	}
	digest_skin_id = SkinLib.resolve_skin_id("arrival_news", ctx)
	var rot_flag: bool = digest_skin_id == "dark" and SkinLib.is_rot_ground_context("arrival_news", ctx)
	digest_theme = SkinLib.build_theme(digest_skin_id, text_scale, vh, "", rot_flag)
	if _digest_panel != null:
		_digest_panel.theme = digest_theme
		_digest_panel.rotation = 0.0


## Renders a News-on-Arrival digest banner (capped at MAX_ARRIVAL_LINES = 5) styled in destination culture skin.
func show_arrival_digest(items: Array, settlement_name: String = "", settlement_culture: String = "") -> void:
	if _digest_panel == null or _digest_list == null:
		return
	for c in _digest_list.get_children():
		_digest_list.remove_child(c)
		c.queue_free()
	_digest_lines.clear()

	if items.is_empty():
		_digest_panel.visible = false
		_digest_age = -1.0
		_sync_visibility()
		return

	_apply_digest_theme(settlement_culture)
	_digest_eyebrow.text = ScreenWords.w("notice.digest_eyebrow")
	_digest_title.text = settlement_name if settlement_name.strip_edges() != "" else ScreenWords.w("notice.on_the_road")
	_digest_title.visible = _digest_title.text != ""

	var capped: Array = items.slice(0, mini(MAX_ARRIVAL_LINES, items.size()))
	var vs := _viewport_size()
	var dw: float = clampf(vs.x * 0.44, 420.0, minf(700.0, maxf(420.0, vs.x - SAFE_EDGE_PX * 2.0)))
	var inner_dw := maxf(240.0, dw - 56.0)
	var idx := 0
	for it_v in capped:
		if not (it_v is Dictionary):
			continue
		var it: Dictionary = it_v
		idx += 1
		var txt := String(it.get("text", "")).strip_edges()
		if txt == "":
			continue
		var prefix := ScreenWords.w("notice.your_deed") if bool(it.get("player_caused", false)) else "%d. " % idx
		var line_str := "%s%s" % [prefix, txt]
		_digest_lines.append(line_str)
		var lbl := Label.new()
		lbl.text = VoiceWords.say(line_str)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.max_lines_visible = 2
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override(&"font_size", _digest_body_font_size(int(round(vs.y))))
		lbl.custom_minimum_size = Vector2(inner_dw, 0.0)
		lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_digest_list.add_child(lbl)

	if _digest_lines.is_empty():
		_digest_panel.visible = false
		_digest_age = -1.0
	else:
		_digest_panel.visible = true
		_digest_panel.modulate.a = 1.0
		_digest_age = 0.0
		_layout()
	_sync_visibility()


## Drains the bound slot's arrival queue for settlement_id and displays up to 5 ranked items.
func drain_arrival_digest(settlement_id: int, settlement_name: String = "", settlement_culture: String = "") -> Array[Dictionary]:
	if feed == null or not feed.has_slot(player_slot):
		return []
	var items: Array[Dictionary] = feed.pop_arrival_digest(player_slot, settlement_id, MAX_ARRIVAL_LINES)
	show_arrival_digest(items, settlement_name, settlement_culture)
	return items


func dismiss_arrival_digest() -> void:
	if _digest_panel != null:
		_digest_panel.visible = false
	_digest_lines.clear()
	_digest_age = -1.0
	_sync_visibility()


## Advances auto-fade timers (and optionally polls the bound feed). Callable deterministically in tests.
func step(delta: float, now_ms: int = -1) -> void:
	for n: String in _card_told.keys():
		_card_told[n] = float(_card_told[n]) - delta
		if _card_told[n] <= 0.0:
			_card_told.erase(n)
	if delta > 0.0:
		_elapsed_ms += int(round(delta * 1000.0))
		if not held:
			_backlog_gap = maxf(0.0, _backlog_gap - delta)
	if auto_poll and feed != null:
		poll(now_ms if now_ms >= 0 else _elapsed_ms)

	if delta <= 0.0 or behind_window:
		return

	var total_toast_life: float = maxf(0.1, toast_duration_s)
	var fade_span: float = clampf(toast_fade_s, 0.05, total_toast_life)
	for i in range(_active_toasts.size() - 1, -1, -1):
		var rec: Dictionary = _active_toasts[i]
		var age: float = float(rec["age"]) + delta
		rec["age"] = age
		if age >= total_toast_life:
			_remove_toast_at(i)
		else:
			var card: PanelContainer = rec["card"]
			if is_instance_valid(card):
				var fade_start: float = total_toast_life - fade_span
				card.modulate.a = 1.0 if age < fade_start else clampf(1.0 - (age - fade_start) / fade_span, 0.0, 1.0)

	if _digest_age >= 0.0 and _digest_panel != null and _digest_panel.visible:
		_digest_age += delta
		var total_d_life: float = maxf(0.1, digest_duration_s)
		var d_fade: float = clampf(digest_fade_s, 0.05, total_d_life)
		if _digest_age >= total_d_life:
			dismiss_arrival_digest()
		else:
			var d_start: float = total_d_life - d_fade
			_digest_panel.modulate.a = 1.0 if _digest_age < d_start else clampf(1.0 - (_digest_age - d_start) / d_fade, 0.0, 1.0)

	_sync_visibility()


func _process(delta: float) -> void:
	step(delta)


# ---- Read-only inspection helpers (for HUD coordination & tests) ----

func visible_toast_count() -> int:
	return 0 if suppressed else _active_toasts.size()


func active_toast_texts() -> Array[String]:
	var out: Array[String] = []
	for rec: Dictionary in _active_toasts:
		out.append(String(rec["text"]))
	return out


func visible_digest_line_count() -> int:
	if suppressed or _digest_panel == null or not _digest_panel.visible:
		return 0
	return _digest_lines.size()


func is_effectively_visible() -> bool:
	return visible and not suppressed and (not _active_toasts.is_empty() or (_digest_panel != null and _digest_panel.visible))
