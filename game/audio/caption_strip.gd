class_name CaptionStrip
extends Control
## Restrained UiSkin-styled bottom-center accessibility subtitle & bark-caption strip
## for RealmGDX (JOB-034, GAPS G-33, docs/UI_STYLE.md §3-§4).
##
## Features & Constraints:
##   - Driven directly by `SoundBank.caption_emitted(slot, cue_name, text, bus)` for a single
##     `player_slot: int` (ZERO player singletons; strictly per-slot isolated in co-op / split tests).
##   - Honors `ClientPrefsStore` accessibility settings live:
##       * `accessibility.subtitles` (spoken dialogue / narrated story lines)
##       * `accessibility.bark_captions` (ambient NPC barks / sound captions)
##       * `accessibility.caption_speaker_names` (prefix speaker label on/off)
##       * `accessibility.text_size` (0.85x..1.75x independent font scaling via UiSkin)
##       * `accessibility.motion_reduction` (gentle fade vs crisp cut)
##   - Restrained bottom-center `UiSkin` neutral theme (optional dark / rot_ground override),
##     strictly upright text (`rotation == 0.0`), WCAG 2.1 contrast >= 4.5:1, non-focus-stealing
##     (`FOCUS_NONE`, `MOUSE_FILTER_IGNORE`), and deterministic auto-fade (`step(delta)`).

const SkinLib := preload("res://ui/ui_skin.gd")

const DEFAULT_MAX_VISIBLE := 3
const DEFAULT_DURATION_S := 4.5
const DEFAULT_FADE_S := 0.85
const PILL_PAD_H := 18.0
const PILL_PAD_V := 9.0
const ROW_SEPARATION := 4.0
const SAFE_EDGE_PX := 16.0

signal caption_displayed(record: Dictionary)
signal caption_expired(record: Dictionary)

var sound_bank: SoundBank = null
var prefs_store: ClientPrefsStore = null
var player_slot: int = 0

var max_visible_captions: int = DEFAULT_MAX_VISIBLE
var caption_duration_s: float = DEFAULT_DURATION_S
var caption_fade_s: float = DEFAULT_FADE_S
var text_scale: float = 1.0
var dark_override: bool = false
var use_rot_ground: bool = false
var suppressed: bool = false

var active_skin_id: String = "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _panel: PanelContainer = null
var _caption_list: VBoxContainer = null
var _active_captions: Array[Dictionary] = []  # [{seq, cue_name, raw_text, speaker, display_text, bus, is_dialogue, age, row, lbl}]
var _seq: int = 0
var _built: bool = false
var _viewport_connected: bool = false
var _snapping_panel: bool = false


func _ready() -> void:
	if name == "":
		name = "CaptionStrip"
	_ensure_built()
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
	unbind()
	clear_captions()


func _process(delta: float) -> void:
	step(delta)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0

	_panel = PanelContainer.new()
	_panel.name = "CaptionPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.focus_mode = Control.FOCUS_NONE
	_panel.anchor_left = 0.0
	_panel.anchor_top = 0.0
	_panel.anchor_right = 0.0
	_panel.anchor_bottom = 0.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_panel.grow_vertical = Control.GROW_DIRECTION_END
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_panel.clip_contents = true
	_panel.rotation = 0.0
	_panel.resized.connect(_on_panel_resized)
	add_child(_panel)

	_caption_list = VBoxContainer.new()
	_caption_list.name = "CaptionList"
	_caption_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_list.focus_mode = Control.FOCUS_NONE
	_caption_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_caption_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_caption_list.rotation = 0.0
	_caption_list.add_theme_constant_override("separation", int(ROW_SEPARATION))
	_panel.add_child(_caption_list)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if is_finite(sz.x) and is_finite(sz.y) and sz.x >= 320.0 and sz.y >= 240.0:
			return sz
	return Vector2(1600.0, 900.0)


func _refresh_theme() -> void:
	_ensure_built()
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	var ctx := {
		"is_dark_place": dark_override,
		"dark_place": dark_override,
		"is_rot_site": use_rot_ground,
		"rot_site": use_rot_ground,
	}
	active_skin_id = SkinLib.resolve_skin_id("hud", ctx)
	var rot_flag: bool = active_skin_id == "dark" and SkinLib.is_rot_ground_context("hud", ctx)
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", rot_flag)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", rot_flag)

	if _panel != null:
		_panel.theme = active_theme
		_panel.add_theme_stylebox_override(&"panel", _build_pill_stylebox(active_skin_id, rot_flag))
		_panel.rotation = 0.0

	var cap_px := active_font_size()
	var ink: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted_ink: Color = active_spec.get("muted_ink_color", ink)
	for rec: Dictionary in _active_captions:
		var lbl: Label = rec.get("lbl", null)
		if is_instance_valid(lbl):
			lbl.rotation = 0.0
			lbl.add_theme_font_size_override("font_size", cap_px)
			lbl.add_theme_color_override("font_color", ink if bool(rec["is_dialogue"]) else muted_ink)


static func _build_pill_stylebox(skin_id: String, rot_flag: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if skin_id == "dark":
		sb.bg_color = Color(0.085, 0.045, 0.095, 0.84) if rot_flag else Color(0.045, 0.058, 0.068, 0.84)
		sb.border_color = Color(0.56, 0.66, 0.74, 0.45)
	else:
		sb.bg_color = Color(0.055, 0.048, 0.042, 0.80)
		sb.border_color = Color(0.76, 0.63, 0.38, 0.45)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.set_corner_radius_all(4)
	sb.content_margin_left = PILL_PAD_H
	sb.content_margin_right = PILL_PAD_H
	sb.content_margin_top = PILL_PAD_V
	sb.content_margin_bottom = PILL_PAD_V
	return sb


func _on_viewport_resized() -> void:
	_refresh_theme()
	_layout()


func _on_panel_resized() -> void:
	if _snapping_panel or _panel == null or not is_instance_valid(_panel):
		return
	var vs := _viewport_size()
	var max_allowed_h := _max_panel_height(vs)
	if _panel.size.y > max_allowed_h + 2.0:
		_snap_panel_size()


func _compute_strip_width(vs: Vector2) -> float:
	var max_w := maxf(260.0, minf(760.0, vs.x - SAFE_EDGE_PX * 2.0))
	var min_w := minf(380.0, max_w)
	return clampf(vs.x * 0.48, min_w, max_w)


func _max_panel_height(vs: Vector2) -> float:
	var base_cap := minf(vs.y * 0.145, 126.0)
	var scale_mult := clampf(text_scale, 1.0, 1.75)
	return minf(vs.y * 0.24, base_cap * scale_mult)


func _estimate_content_height(inner_w: float) -> float:
	var count := _active_captions.size()
	if count <= 0:
		return 0.0
	var fsz := active_font_size()
	var total_rows_h := 0.0
	for rec: Dictionary in _active_captions:
		var lbl: Label = rec.get("lbl", null)
		if not is_instance_valid(lbl):
			continue
		var font: Font = lbl.get_theme_font(&"font")
		var line_h := maxf(float(fsz) * 1.24, font.get_height(fsz) if font != null else float(fsz) * 1.24)
		var wrapped_h := line_h
		if font != null and not lbl.text.is_empty():
			var ms := font.get_multiline_string_size(
				lbl.text,
				HORIZONTAL_ALIGNMENT_CENTER,
				inner_w,
				fsz,
				-1,
				TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
			)
			wrapped_h = maxf(line_h, ms.y)
		total_rows_h += ceilf(wrapped_h)
	return total_rows_h + ROW_SEPARATION * float(maxi(0, count - 1)) + PILL_PAD_V * 2.0


func _snap_panel_size() -> void:
	if _snapping_panel or _panel == null or not is_instance_valid(_panel):
		return
	_snapping_panel = true
	var vs := _viewport_size()
	var strip_w := _compute_strip_width(vs)
	var inner_w := maxf(180.0, strip_w - PILL_PAD_H * 2.0)

	if _caption_list != null:
		_caption_list.custom_minimum_size = Vector2(inner_w, 0.0)
		_caption_list.size = Vector2(inner_w, 0.0)

	for rec: Dictionary in _active_captions:
		var lbl: Label = rec.get("lbl", null)
		if is_instance_valid(lbl):
			lbl.custom_minimum_size = Vector2(inner_w, 0.0)
			lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var est_h := _estimate_content_height(inner_w)
	var max_h := _max_panel_height(vs)
	var min_h := float(active_font_size()) + PILL_PAD_V * 2.0
	var target_h := clampf(est_h, min_h, max_h) if not _active_captions.is_empty() else 0.0

	_panel.anchor_left = 0.0
	_panel.anchor_top = 0.0
	_panel.anchor_right = 0.0
	_panel.anchor_bottom = 0.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_panel.grow_vertical = Control.GROW_DIRECTION_END
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_panel.custom_minimum_size = Vector2(strip_w, 0.0)
	_panel.size = Vector2(strip_w, target_h)

	var bottom_margin: float = clampf(vs.y * 0.115, 86.0, 116.0)
	var px := clampf(roundf((vs.x - strip_w) * 0.5), SAFE_EDGE_PX, maxf(SAFE_EDGE_PX, vs.x - strip_w - SAFE_EDGE_PX))
	var py := clampf(vs.y - bottom_margin - target_h, SAFE_EDGE_PX, maxf(SAFE_EDGE_PX, vs.y - target_h - SAFE_EDGE_PX))
	_panel.position = Vector2(px, py)
	_panel.rotation = 0.0
	_snapping_panel = false


func _layout() -> void:
	if _panel == null:
		return
	_snap_panel_size()
	if is_inside_tree():
		call_deferred(&"_snap_panel_size")


# ==============================================================================
# Binding & Live Accessibility Preference Sync
# ==============================================================================

## Binds this strip strictly to `p_slot` on `p_bank` (and optional `ClientPrefsStore`).
func bind(p_bank: SoundBank, p_slot: int = 0, p_prefs: ClientPrefsStore = null) -> void:
	unbind()
	_ensure_built()
	player_slot = maxi(0, p_slot)
	sound_bank = p_bank
	if sound_bank != null and not sound_bank.caption_emitted.is_connected(_on_caption_emitted):
		sound_bank.caption_emitted.connect(_on_caption_emitted)
	if p_prefs != null:
		sync_prefs(p_prefs)
	else:
		_refresh_theme()
		_layout()
	_sync_visibility()


## Alias for explicit callers.
func bind_sound_bank(p_bank: SoundBank, p_slot: int = 0, p_prefs: ClientPrefsStore = null) -> void:
	bind(p_bank, p_slot, p_prefs)


## Disconnects from SoundBank cleanly with zero signal leaks.
func unbind() -> void:
	if is_instance_valid(sound_bank) and sound_bank.caption_emitted.is_connected(_on_caption_emitted):
		sound_bank.caption_emitted.disconnect(_on_caption_emitted)
	sound_bank = null


## Synchronizes accessibility prefs (`subtitles`, `bark_captions`, `caption_speaker_names`, `text_size`)
## for `player_slot`, immediately pruning disabled categories and re-formatting visible captions.
func sync_prefs(p_prefs: ClientPrefsStore = null) -> void:
	if p_prefs != null:
		prefs_store = p_prefs
	if prefs_store == null:
		return
	var ts_v: Variant = prefs_store.get_pref(player_slot, "accessibility.text_size")
	if ts_v is float or ts_v is int:
		var next_ts := clampf(float(ts_v), 0.85, 1.75)
		if not is_equal_approx(next_ts, text_scale):
			text_scale = next_ts

	var allow_sub := subtitles_allowed()
	var allow_bark := bark_captions_allowed()
	var show_names := speaker_names_allowed()

	for i in range(_active_captions.size() - 1, -1, -1):
		var rec: Dictionary = _active_captions[i]
		var is_dlg := bool(rec["is_dialogue"])
		if (is_dlg and not allow_sub) or ((not is_dlg) and not allow_bark):
			_remove_caption_at(i, false)
			continue
		var sp := String(rec["speaker"])
		var raw_t := String(rec["raw_text"])
		var formatted := _format_caption_text(raw_t, sp, show_names, rec["bus"] as StringName, is_dlg)
		rec["display_text"] = formatted
		var lbl: Label = rec.get("lbl", null)
		if is_instance_valid(lbl):
			lbl.text = formatted

	_refresh_theme()
	_layout()
	_sync_visibility()


func set_dark_override(dark_on: bool, rot_on: bool = false) -> void:
	dark_override = dark_on
	use_rot_ground = rot_on and dark_on
	_refresh_theme()
	_layout()


func set_suppressed(on: bool) -> void:
	suppressed = on
	_sync_visibility()


func subtitles_allowed() -> bool:
	if prefs_store != null:
		return bool(prefs_store.get_pref(player_slot, "accessibility.subtitles"))
	if is_instance_valid(sound_bank):
		return sound_bank.subtitles_enabled(player_slot)
	return true


func bark_captions_allowed() -> bool:
	if prefs_store != null:
		return bool(prefs_store.get_pref(player_slot, "accessibility.bark_captions"))
	if is_instance_valid(sound_bank):
		return sound_bank.bark_captions_enabled(player_slot)
	return true


func speaker_names_allowed() -> bool:
	if prefs_store != null:
		return bool(prefs_store.get_pref(player_slot, "accessibility.caption_speaker_names"))
	if is_instance_valid(sound_bank):
		return sound_bank.caption_speaker_names_enabled(player_slot)
	return true


func motion_reduction_enabled() -> bool:
	if prefs_store != null:
		return bool(prefs_store.get_pref(player_slot, "accessibility.motion_reduction"))
	return false


# ==============================================================================
# Caption Intake, Formatting & Auto-Fade
# ==============================================================================

func _on_caption_emitted(emitted_slot: int, cue_name: StringName, text: String, bus: StringName) -> void:
	# Strictly per-slot isolated: never display another slot's captions.
	if emitted_slot != player_slot:
		return
	var raw_text := text.strip_edges()
	var speaker := ""
	var is_dialogue := (bus == SoundBank.BUS_VOICE and not String(cue_name).begins_with("bark_") and not String(cue_name).begins_with("voice_"))

	# Pull structured metadata (raw_text, speaker, is_dialogue) from SoundBank's latest record for this slot.
	if is_instance_valid(sound_bank):
		var slot_caps := sound_bank.captions_for_slot(player_slot)
		if not slot_caps.is_empty():
			var latest: Dictionary = slot_caps[slot_caps.size() - 1]
			if latest.get("cue_name", &"") == cue_name and String(latest.get("text", "")) == text:
				raw_text = String(latest.get("raw_text", raw_text)).strip_edges()
				speaker = String(latest.get("speaker", "")).strip_edges()
				is_dialogue = bool(latest.get("is_dialogue", is_dialogue))

	# Keep text_scale synchronized with ClientPrefsStore if changed since last caption.
	if prefs_store != null:
		var ts_v: Variant = prefs_store.get_pref(player_slot, "accessibility.text_size")
		if (ts_v is float or ts_v is int) and not is_equal_approx(clampf(float(ts_v), 0.85, 1.75), text_scale):
			text_scale = clampf(float(ts_v), 0.85, 1.75)
			_refresh_theme()

	push_caption(cue_name, raw_text, bus, speaker, is_dialogue)


## Directly pushes a caption line through the strip's accessibility filters and UiSkin stack.
func push_caption(
	cue_name: StringName,
	raw_text: String,
	bus: StringName = SoundBank.BUS_VOICE,
	speaker: String = "",
	is_dialogue: bool = false
) -> bool:
	var clean := raw_text.strip_edges()
	if clean == "":
		return false
	if is_dialogue and not subtitles_allowed():
		return false
	if (not is_dialogue) and not bark_captions_allowed():
		return false

	_ensure_built()
	if active_theme == null:
		_refresh_theme()

	while _active_captions.size() >= maxi(1, max_visible_captions):
		_remove_caption_at(0, false)

	_seq += 1
	var sp := speaker.strip_edges()
	var formatted := _format_caption_text(clean, sp, speaker_names_allowed(), bus, is_dialogue)

	var vs := _viewport_size()
	var strip_w := _compute_strip_width(vs)
	var inner_w := maxf(180.0, strip_w - PILL_PAD_H * 2.0)

	var lbl := Label.new()
	lbl.name = "CaptionRow_%d" % _seq
	lbl.text = formatted
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.focus_mode = Control.FOCUS_NONE
	lbl.rotation = 0.0
	lbl.add_theme_font_size_override("font_size", active_font_size())
	var ink: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted_ink: Color = active_spec.get("muted_ink_color", ink)
	lbl.add_theme_color_override("font_color", ink if is_dialogue else muted_ink)
	_caption_list.add_child(lbl)

	var rec := {
		"seq": _seq,
		"slot": player_slot,
		"cue_name": cue_name,
		"raw_text": clean,
		"speaker": sp,
		"display_text": formatted,
		"bus": bus,
		"is_dialogue": is_dialogue,
		"age": 0.0,
		"row": lbl,
		"lbl": lbl,
	}
	_active_captions.append(rec)
	_layout()
	_sync_visibility()
	caption_displayed.emit({
		"seq": _seq,
		"slot": player_slot,
		"cue_name": cue_name,
		"text": formatted,
		"bus": bus,
		"is_dialogue": is_dialogue,
	})
	return true


static func _format_caption_text(
	raw_text: String,
	speaker: String,
	show_speaker_names: bool,
	bus: StringName,
	is_dialogue: bool
) -> String:
	if speaker != "" and show_speaker_names:
		return "%s: %s" % [speaker, raw_text]
	if (not is_dialogue) and bus != SoundBank.BUS_VOICE and not raw_text.begins_with("["):
		return "[%s]" % raw_text
	return raw_text


func _remove_caption_at(idx: int, emit_expired: bool = true) -> void:
	if idx < 0 or idx >= _active_captions.size():
		return
	var rec: Dictionary = _active_captions[idx]
	_active_captions.remove_at(idx)
	var row: Control = rec.get("row", null)
	if is_instance_valid(row):
		if row.get_parent() == _caption_list:
			_caption_list.remove_child(row)
		row.free()
	if emit_expired:
		caption_expired.emit({
			"seq": int(rec["seq"]),
			"slot": int(rec["slot"]),
			"cue_name": rec["cue_name"],
			"text": String(rec["display_text"]),
			"bus": rec["bus"],
			"is_dialogue": bool(rec["is_dialogue"]),
		})


func clear_captions() -> void:
	while not _active_captions.is_empty():
		_remove_caption_at(0, false)
	_sync_visibility()


## Deterministic auto-fade tick (called by `_process` and directly testable headlessly).
func step(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	if _active_captions.is_empty():
		_sync_visibility()
		return
	var total_life := maxf(0.1, caption_duration_s)
	var fade_span := clampf(caption_fade_s, 0.05, total_life)
	var reduce_motion := motion_reduction_enabled()
	var changed := false

	for i in range(_active_captions.size() - 1, -1, -1):
		var rec: Dictionary = _active_captions[i]
		var age := float(rec["age"]) + delta
		rec["age"] = age
		if age >= total_life:
			_remove_caption_at(i, true)
			changed = true
		else:
			var row: Control = rec.get("row", null)
			if is_instance_valid(row):
				if reduce_motion:
					row.modulate.a = 1.0
				else:
					var fade_start := total_life - fade_span
					row.modulate.a = 1.0 if age < fade_start else clampf(1.0 - (age - fade_start) / fade_span, 0.0, 1.0)

	if changed:
		_layout()
	_sync_visibility()


func _sync_visibility() -> void:
	var has_content := not _active_captions.is_empty()
	if _panel != null:
		_panel.visible = has_content
	visible = (not suppressed) and has_content


# ==============================================================================
# Read-Only Inspection Helpers (Accessibility & Automated Verification)
# ==============================================================================

func visible_caption_count() -> int:
	return 0 if suppressed else _active_captions.size()


func active_caption_texts() -> Array[String]:
	var out: Array[String] = []
	for rec: Dictionary in _active_captions:
		out.append(String(rec["display_text"]))
	return out


func active_font_size() -> int:
	var vh := int(round(_viewport_size().y))
	var ts: float = clampf(text_scale, 0.85, 1.75)
	var base: float = clampf(float(vh) / 56.0, 14.0, 28.0)
	return clampi(int(round(base * ts)), 14, 34)


func contrast_ratio() -> float:
	if active_spec.is_empty():
		_refresh_theme()
	var ground: Color = active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
	return SkinLib.contrast_ratio(ink, ground)


func muted_contrast_ratio() -> float:
	if active_spec.is_empty():
		_refresh_theme()
	var ground: Color = active_spec.get("ground_color", Color.html("#16110c"))
	var muted: Color = active_spec.get("muted_ink_color", Color.html("#c4b69e"))
	return SkinLib.contrast_ratio(muted, ground)


func panel_rect() -> Rect2:
	if _panel == null:
		return Rect2()
	return Rect2(_panel.position, _panel.size)


func all_controls_upright() -> bool:
	return _check_upright_recursive(self)


func all_controls_non_focus_stealing() -> bool:
	return _check_non_focus_recursive(self)


static func _check_upright_recursive(n: Node) -> bool:
	if n is Control and not is_zero_approx((n as Control).rotation):
		return false
	for ch: Node in n.get_children():
		if not _check_upright_recursive(ch):
			return false
	return true


static func _check_non_focus_recursive(n: Node) -> bool:
	if n is Control:
		var c := n as Control
		if c.focus_mode != Control.FOCUS_NONE or c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return false
	for ch: Node in n.get_children():
		if not _check_non_focus_recursive(ch):
			return false
	return true


func is_effectively_visible() -> bool:
	return visible and (not suppressed) and (not _active_captions.is_empty())
