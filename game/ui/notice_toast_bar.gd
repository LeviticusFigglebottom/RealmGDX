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

const SkinLib := preload("res://ui/ui_skin.gd")
const MAX_ARRIVAL_LINES := 5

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
var _digest_eyebrow: Label
var _digest_title: Label
var _digest_list: VBoxContainer
var _digest_lines: Array[String] = []
var _digest_age: float = -1.0


func _ready() -> void:
	name = "NoticeToastBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	_build()
	_refresh_theme()
	var vp := get_viewport()
	if vp != null:
		vp.size_changed.connect(_on_viewport_resized)
	_layout()
	_sync_visibility()


func _build() -> void:
	_toast_stack = VBoxContainer.new()
	_toast_stack.name = "ToastStack"
	_toast_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_stack.focus_mode = Control.FOCUS_NONE
	_toast_stack.add_theme_constant_override("separation", 8)
	add_child(_toast_stack)

	# Arrival Digest banner (hidden until show_arrival_digest / drain_arrival_digest is called)
	_digest_panel = PanelContainer.new()
	_digest_panel.name = "ArrivalDigestBanner"
	_digest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_digest_panel.focus_mode = Control.FOCUS_NONE
	_digest_panel.rotation = 0.0
	_digest_panel.visible = false
	add_child(_digest_panel)

	var dv := VBoxContainer.new()
	dv.name = "DigestColumn"
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_theme_constant_override("separation", 6)
	_digest_panel.add_child(dv)

	_digest_eyebrow = Label.new()
	_digest_eyebrow.name = "DigestEyebrow"
	_digest_eyebrow.theme_type_variation = "SectionLabel"
	_digest_eyebrow.text = "NEWS SINCE YOU LEFT"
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
	_digest_list.add_theme_constant_override("separation", 4)
	dv.add_child(_digest_list)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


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
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", rot_flag)
	if _toast_stack != null:
		_toast_stack.theme = active_theme
	for rec: Dictionary in _active_toasts:
		var card: PanelContainer = rec["card"]
		if is_instance_valid(card):
			card.theme = active_theme
			card.rotation = 0.0


func _on_viewport_resized() -> void:
	_refresh_theme()
	if _digest_panel != null and _digest_panel.visible:
		_apply_digest_theme(digest_skin_id)
	_layout()


func _layout() -> void:
	var vs := _viewport_size()
	var toast_w: float = clampf(vs.x * 0.27, 320.0, 440.0)
	var top_y: float = clampf(vs.y * 0.11, 78.0, 128.0)
	if _toast_stack != null:
		_toast_stack.position = Vector2(vs.x - toast_w - 20.0, top_y)
		_toast_stack.custom_minimum_size = Vector2(toast_w, 0.0)
		_toast_stack.size = Vector2(toast_w, 0.0)
	if _digest_panel != null:
		var dw: float = clampf(vs.x * 0.44, 460.0, 700.0)
		_digest_panel.custom_minimum_size = Vector2(dw, 0.0)
		_digest_panel.reset_size()
		_digest_panel.position = Vector2((vs.x - maxf(dw, _digest_panel.size.x)) * 0.5, clampf(vs.y * 0.12, 72.0, 130.0))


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
			_seen_counts[seq] = cnt
			_push_toast_card(item)
			touched += 1
		elif cnt > int(_seen_counts[seq]):
			_seen_counts[seq] = cnt
			if not _update_active_toast(seq, cnt, String(item.get("text", ""))):
				_push_toast_card(item)
			touched += 1
	_sync_visibility()
	return touched


func _category_label(entry_key: String, player_caused: bool) -> String:
	var k := entry_key.to_lower()
	if k.begins_with("deed."):
		var suffix := entry_key.substr(5).replace("_", " ").to_upper()
		return "◆ DEED · %s" % suffix
	if k.begins_with("situation."):
		return "◈ SITUATION"
	if k.begins_with("event."):
		var suffix := entry_key.substr(6).replace("_", " ").to_upper()
		return "✦ WORLD · %s" % suffix
	return "◆ YOUR DEED" if player_caused else "✦ NOTICE"


func _push_toast_card(item: Dictionary) -> void:
	if _toast_stack == null:
		return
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

	var card := PanelContainer.new()
	card.name = "NoticeToast_%d" % seq
	card.theme = active_theme
	card.rotation = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.focus_mode = Control.FOCUS_NONE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var cat := Label.new()
	cat.name = "CategoryLabel"
	cat.theme_type_variation = "SectionLabel"
	cat.text = _category_label(entry_key, player_caused)
	cat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	body.text = text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
					body_lbl.text = new_text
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
	_digest_eyebrow.text = "NEWS SINCE YOU LEFT"
	_digest_title.text = settlement_name if settlement_name.strip_edges() != "" else "Arrival Digest"
	_digest_title.visible = _digest_title.text != ""

	var capped: Array = items.slice(0, mini(MAX_ARRIVAL_LINES, items.size()))
	var idx := 0
	for it_v in capped:
		if not (it_v is Dictionary):
			continue
		var it: Dictionary = it_v
		idx += 1
		var txt := String(it.get("text", "")).strip_edges()
		if txt == "":
			continue
		var prefix := "◆ [Your Deed] " if bool(it.get("player_caused", false)) else "%d. " % idx
		var line_str := "%s%s" % [prefix, txt]
		_digest_lines.append(line_str)
		var lbl := Label.new()
		lbl.text = line_str
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	if delta > 0.0:
		_elapsed_ms += int(round(delta * 1000.0))
	if auto_poll and feed != null:
		poll(now_ms if now_ms >= 0 else _elapsed_ms)

	if delta <= 0.0:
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
