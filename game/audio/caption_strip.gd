class_name CaptionStrip
extends Control
## The caption pill (surface S07): one caption on screen, on one line, as `hud_iron` text on a soft dark wash.
##
##   - Spoken lines: bottom centre, one line, 37 du tall at text size 1.0 (44 px at 1080p; the gate is 48). Width fits
##     the words, up to 900 du; a longer line is shown in parts, at every text size (two lines of large text stood over
##     the hero's legs).
##   - Sounds ("[Hens cluck]"): lower left, on the bars (HudLayout.sound_rect), narrow and up to SOUND_LINES lines, so
##     that they never stand on the hero's back or on the foe he faces (test_caption_places).
##   - The speaker is a name, never a role id: "merchant" shows as "Merchant". It is drawn in the accent colour
##     in the label face, the line in the body face.
##   - One caption at a time. Spoken dialogue > directed bark > ambient bark. A higher line replaces a lower one
##     at once; dialogue replaces dialogue; anything else waits up to 1.5 s for the pill and is then dropped.
##   - Duration clamp(0.9 + 0.06 x characters, 2, 6) s unless `caption_duration_s` is set; 0.3 s fade, cut when
##     `accessibility.motion_reduction` is on.
##   - Driven by `SoundBank.caption_emitted` for one `player_slot` (no player singletons), honours the
##     accessibility prefs live, never takes focus or the mouse, upright, 4.5:1 or better.

const SkinLib := preload("res://ui/ui_skin.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")

const DEFAULT_MAX_VISIBLE := 1
const AUTO_DURATION := -1.0
const DEFAULT_FADE_S := 0.3
const QUEUE_WAIT_S := 1.5
const FRESH_LINE_S := 0.4   # a spoken line younger than this has not been read yet
const PILL_PAD_H := 22.0
const PILL_HEIGHT := 37.0
## Distance from the safe frame's bottom edge to the pill's bottom edge (the prompt sits under it).
const BOTTOM_OFFSET := 64.0
const MAX_WIDTH := 900.0
const MAX_LINE_PILL := 45.0      # a spoken line's pill at the largest text: it reaches to his knees, never to his back
const SOUND_LINES := 4
const PRIORITY_AMBIENT := 1
const PRIORITY_DIRECTED := 2
const PRIORITY_DIALOGUE := 3

## Every scene system may own a strip (the vault has three); they all draw at the same place, so one speaks at a time.
const GROUP := &"caption_strips"

signal caption_displayed(record: Dictionary)
signal caption_expired(record: Dictionary)

var sound_bank: SoundBank = null
var prefs_store: ClientPrefsStore = null
var player_slot: int = 0

## Always one: kept as a field for callers that read it.
var max_visible_captions: int = DEFAULT_MAX_VISIBLE
## Seconds a caption stays; AUTO_DURATION (-1) sizes it from the line's length.
var caption_duration_s: float = AUTO_DURATION
var caption_fade_s: float = DEFAULT_FADE_S
var text_scale: float = 1.0
var dark_override: bool = false
var use_rot_ground: bool = false
var suppressed: bool = false

var active_skin_id: String = "hud_iron"
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _panel: PanelContainer = null
var _row: HBoxContainer = null
var _speaker_lbl: Label = null
var _line_lbl: Label = null
var _active_captions: Array[Dictionary] = []   # zero or one record
var _pending: Dictionary = {}
var _seq: int = 0
var _built: bool = false
var _viewport_connected: bool = false


func _ready() -> void:
	if name == "":
		name = "CaptionStrip"
	_ensure_built()
	add_to_group(GROUP)
	# Captions belong under windows and pause (layer table, UI spec 3.4): a bark must not draw over the inventory.
	var parent_layer := get_parent() as CanvasLayer
	if parent_layer != null and parent_layer.layer > Metrics.LAYER_CAPTION and parent_layer.layer < Metrics.LAYER_PAUSE:
		parent_layer.layer = Metrics.LAYER_CAPTION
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
	# P1 perf (round six): no caption on show and none waiting, nothing to do until one is pushed.
	if _active_captions.is_empty() and _pending.is_empty():
		set_process(false)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	_panel = PanelContainer.new()
	_panel.name = "CaptionPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.focus_mode = Control.FOCUS_NONE
	# Bottom centre; the pill grows from its words (anchored at a point, so it also shrinks back).
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)

	_row = HBoxContainer.new()
	_row.name = "CaptionRow"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.focus_mode = Control.FOCUS_NONE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 12)
	_panel.add_child(_row)

	_speaker_lbl = Label.new()
	_speaker_lbl.name = "Speaker"
	_speaker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker_lbl.focus_mode = Control.FOCUS_NONE
	_speaker_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_speaker_lbl)

	_line_lbl = Label.new()
	_line_lbl.name = "Line"
	_line_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_lbl.focus_mode = Control.FOCUS_NONE
	_line_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_row.add_child(_line_lbl)


func _viewport_size() -> Vector2:
	return Metrics.canvas_size(get_viewport())


func _refresh_theme() -> void:
	_ensure_built()
	active_skin_id = "dark" if dark_override else "hud_iron"
	active_theme = Art.theme("hud_iron", text_scale)
	var ink := Color("#dce4ec") if dark_override else Art.ink("hud_iron")
	var accent := Color("#b9c8d6") if dark_override else Art.accent("hud_iron")
	var ground := Color("#0b0810") if (dark_override and use_rot_ground) else Color("#0a0806")
	active_spec = {
		"id": active_skin_id, "ground_color": ground, "ink_color": ink, "muted_ink_color": ink, "accent_color": accent,
		"rot_ground_active": dark_override and use_rot_ground,
	}
	var ts := Metrics.text_scale(text_scale)
	var body: Font = SkinLib.load_font(Art.FONT_BODY)
	var label: Font = SkinLib.tracked_font(Art.FONT_LABEL, 1)
	var line_px := active_font_size()
	var speaker_px := Metrics.font(13, ts, Metrics.FLOOR_HUD_NUMBER)
	if body != null:
		_line_lbl.add_theme_font_override(&"font", body)
	_line_lbl.add_theme_font_size_override(&"font_size", line_px)
	_line_lbl.add_theme_color_override(&"font_color", ink)
	_speaker_lbl.add_theme_font_override(&"font", label)
	_speaker_lbl.add_theme_font_size_override(&"font_size", speaker_px)
	_speaker_lbl.add_theme_color_override(&"font_color", accent)
	Art.outline_label(_line_lbl, 4)
	Art.outline_label(_speaker_lbl, 4)
	# The pill is PILL_HEIGHT at text size 1.0 whatever the font's own line height turns out to be.
	var line_h := body.get_height(line_px) if body != null else float(line_px) * 1.3
	var target_h := minf(PILL_HEIGHT * maxf(1.0, ts), MAX_LINE_PILL)
	var pad_v := clampf((target_h - line_h) * 0.5, 2.0, 9.0)
	var mod := Color(0.82, 0.88, 1.0, 1.0) if dark_override else Color.WHITE
	_panel.theme = active_theme
	_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/caption_pill",
			{modulate = mod, content = Vector4(PILL_PAD_H, pad_v, PILL_PAD_H, pad_v)}))


func _on_viewport_resized() -> void:
	_layout()


## Widest pill: the HUD layout's centre column (HudLayout `subtitle` region), so it never reaches the vitals or
## the weapon strip.
func max_pill_width() -> float:
	if shows_sound():
		return Layout.SOUND_W
	return clampf(Layout.centre_width(_viewport_size()), 200.0, MAX_WIDTH)


func _layout() -> void:
	if _panel == null:
		return
	# The strip covers the canvas whatever rect its owner gave it, so "bottom centre" always means the screen's.
	var canvas := _viewport_size()
	if not (get_parent() is Container):
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 0.0
		anchor_bottom = 0.0
		position = Vector2.ZERO
		size = canvas
	_fit_line()
	if shows_sound():
		_panel.grow_horizontal = Control.GROW_DIRECTION_END
		_panel.anchor_left = 0.0
		_panel.anchor_right = 0.0
		_panel.anchor_top = 0.0
		_panel.anchor_bottom = 0.0
		var r := Layout.sound_rect(_panel.get_combined_minimum_size(), canvas)
		_panel.offset_left = r.position.x
		_panel.offset_right = r.position.x
		_panel.offset_top = r.end.y
		_panel.offset_bottom = r.end.y
		Layout.tag(_panel, Layout.SOUND)
		return
	# The pill's bottom edge is the subtitle region's (HudLayout), above the interact prompt.
	var bottom := -(canvas.y - Layout.region(Layout.SUBTITLE, canvas).end.y)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 0.0
	_panel.offset_right = 0.0
	_panel.offset_top = bottom
	_panel.offset_bottom = bottom
	Layout.tag(_panel, Layout.SUBTITLE)


## True while the caption on show tells of a sound: bracketed, nobody speaks it.
func shows_sound() -> bool:
	return not _active_captions.is_empty() and is_sound(_active_captions[0])


static func is_sound(rec: Dictionary) -> bool:
	return not bool(rec.get("is_dialogue", false)) and String(rec.get("speaker", "")) == "" and String(rec.get("display_text", "")).begins_with("[")


## One line: the line label is exactly as wide as its words, or clipped with an ellipsis at the cap (its parts fit). A
## sound wraps inside its narrow column instead.
func _fit_line() -> void:
	if _line_lbl == null:
		return
	var font: Font = _line_lbl.get_theme_font(&"font")
	var fs := _line_lbl.get_theme_font_size(&"font_size")
	var text := _line_lbl.text
	var room := _line_room()
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font != null else room
	var wrap := shows_sound() and text_w > room
	_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	_line_lbl.max_lines_visible = SOUND_LINES if wrap else 1
	_line_lbl.clip_text = (not wrap) and text_w > room
	_line_lbl.custom_minimum_size = Vector2(minf(ceilf(text_w) + 1.0, room), 0.0)
	_line_lbl.tooltip_text = text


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
## for `player_slot`, pruning a caption whose category was switched off and re-formatting the visible one.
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
	if not _pending.is_empty():
		var p_dlg := bool(_pending["is_dialogue"])
		if (p_dlg and not allow_sub) or ((not p_dlg) and not allow_bark):
			_pending = {}
	for i in range(_active_captions.size() - 1, -1, -1):
		var rec: Dictionary = _active_captions[i]
		var is_dlg := bool(rec["is_dialogue"])
		if (is_dlg and not allow_sub) or ((not is_dlg) and not allow_bark):
			_remove_caption_at(i, false)
	_refresh_theme()
	_show_active()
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


## A role id ("merchant", "town_guard") becomes a name a player can read ("Merchant", "Town Guard").
## A real name is left as it is.
static func display_speaker(speaker: String) -> String:
	var s := speaker.strip_edges()
	if s == "":
		return ""
	if s == s.to_lower() or s.contains("_"):
		var words := PackedStringArray()
		for w: String in s.replace("_", " ").split(" ", false):
			words.append(w.substr(0, 1).to_upper() + w.substr(1))
		return " ".join(words)
	return s


## A spoken line always has a name beside it. A source that gave none ("bark_merchant", "voice_town_guard")
## is named from its cue; a voice with nothing to go on is "A voice". Sound captions ("[Rain on the roof]") have none.
static func speaker_from_cue(cue_name: StringName, bus: StringName, text: String) -> String:
	if bus != SoundBank.BUS_VOICE or text.begins_with("["):
		return ""
	var c := String(cue_name).to_lower()
	for prefix: String in ["bark_directed_", "bark_to_player_", "bark_", "voice_"]:
		if c.begins_with(prefix):
			c = c.substr(prefix.length())
			break
	c = c.strip_edges()
	if c == "" or c == "line" or c.is_valid_int() or c.contains(".") or c.contains("/"):
		return "A voice"
	return c


## Cuts a line that is too wide for the pill into parts that each fit, at sentence ends first and word gaps
## otherwise. The strip shows the parts one after another, so a long line is read whole and never wraps.
static func split_to_fit(text: String, font: Font, font_size: int, room: float) -> PackedStringArray:
	var out := PackedStringArray()
	if font == null or room <= 0.0 or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= room:
		out.append(text)
		return out
	var words := text.split(" ", false)
	var cur := ""
	for i in words.size():
		var w := words[i]
		var trial := w if cur == "" else cur + " " + w
		var more := i < words.size() - 1
		var shown := trial + (" …" if more else "")
		if cur != "" and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
			var end := maxi(cur.rfind(". "), maxi(cur.rfind("! "), cur.rfind("? ")))
			if end > 0 and font.get_string_size(cur.left(end + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room * 0.25:
				out.append(cur.left(end + 1))      # back to the last whole sentence: half of the next one is worth nothing in a fight
				cur = cur.substr(end + 2) + " " + w
			else:
				out.append(cur + " …")
				cur = w
		else:
			cur = trial
			# A sentence end past the half-way mark is a better place to stop than the last word that fits.
			if more and (w.ends_with(".") or w.ends_with("!") or w.ends_with("?")) \
					and font.get_string_size(cur, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room * 0.5:
				out.append(cur)
				cur = ""
	if cur != "":
		out.append(cur)
	return out


static func caption_priority(cue_name: StringName, is_dialogue: bool) -> int:
	if is_dialogue:
		return PRIORITY_DIALOGUE
	var c := String(cue_name)
	if c.begins_with("bark_directed") or c.begins_with("bark_to_player") or c.begins_with("voice_"):
		return PRIORITY_DIRECTED
	return PRIORITY_AMBIENT


static func auto_duration(text: String) -> float:
	return clampf(0.9 + 0.06 * float(text.length()), 2.0, 6.0)


## Pushes a caption through the accessibility filters and the one-at-a-time rule. Returns false when the
## category is switched off or the line is empty; a line that has to wait for the pill still returns true.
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
	_seq += 1
	var rec := {
		"seq": _seq,
		"slot": player_slot,
		"cue_name": cue_name,
		"raw_text": clean,
		"speaker": display_speaker(speaker if speaker.strip_edges() != "" else speaker_from_cue(cue_name, bus, clean)),
		"display_text": "",
		"bus": bus,
		"is_dialogue": is_dialogue,
		"priority": caption_priority(cue_name, is_dialogue),
		"auto_life": auto_duration(clean),
		"age": 0.0,
		"wait": 0.0,
	}
	rec["display_text"] = _format_caption_text(clean, String(rec["speaker"]), speaker_names_allowed(), bus, is_dialogue)
	set_process(true)
	if _active_captions.is_empty():
		_activate(rec)
		return true
	var cur: Dictionary = _active_captions[0]
	# A new spoken line takes over from the one before it, as dialogue advancing does. Two lines handed over in the
	# same moment (an exchange between two companions) are both shown: the second waits for the first.
	var cur_fresh := float(cur["age"]) < FRESH_LINE_S
	if int(rec["priority"]) > int(cur["priority"]) or (is_dialogue and bool(cur["is_dialogue"]) and not cur_fresh):
		_remove_caption_at(0, false)
		_pending = {}
		_activate(rec)
	elif _pending.is_empty() or int(rec["priority"]) >= int(_pending["priority"]):
		_pending = rec
	return true


## Quiets the other strips of this player's screen, or false when one of them holds a line that matters more.
func _take_the_floor(priority: int) -> bool:
	if not is_inside_tree():
		return true
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		var o := n as CaptionStrip
		if o == null or o == self or o.player_slot != player_slot or o.get_viewport() != get_viewport() or o._active_captions.is_empty():
			continue
		if int(o._active_captions[0]["priority"]) > priority:
			return false
		o.clear_captions()
	return true


func _activate(rec: Dictionary) -> void:
	if not _take_the_floor(int(rec["priority"])):
		return
	_active_captions.append(rec)
	_show_active()
	_layout()
	_sync_visibility()
	caption_displayed.emit({
		"seq": int(rec["seq"]),
		"slot": player_slot,
		"cue_name": rec["cue_name"],
		"text": String(rec["display_text"]),
		"bus": rec["bus"],
		"is_dialogue": bool(rec["is_dialogue"]),
	})


func _show_active() -> void:
	if _line_lbl == null:
		return
	if _active_captions.is_empty():
		_line_lbl.text = ""
		_speaker_lbl.text = ""
		return
	var rec: Dictionary = _active_captions[0]
	var show_names := speaker_names_allowed()
	var sp := String(rec["speaker"])
	var raw := String(rec["raw_text"])
	rec["display_text"] = _format_caption_text(raw, sp, show_names, rec["bus"] as StringName, bool(rec["is_dialogue"]))
	_speaker_lbl.text = sp
	_speaker_lbl.visible = show_names and sp != ""
	# The speaker has its own label; the line label carries the words (or the bracketed sound caption).
	var full := raw if _speaker_lbl.visible else String(rec["display_text"])
	var parts := PackedStringArray([full])
	if not is_sound(rec):
		parts = split_to_fit(full, _line_lbl.get_theme_font(&"font"), _line_lbl.get_theme_font_size(&"font_size"), _line_room())
	rec["parts"] = parts
	var life := 0.0
	for part: String in parts:
		life += auto_duration(part)
	rec["auto_life"] = life
	_line_lbl.text = parts[_part_index(rec)]
	_panel.modulate.a = 1.0


## The caption as one readable string: "Speaker: line" when names are shown, "[sound]" for sound captions.
static func _format_caption_text(
	raw_text: String,
	speaker: String,
	show_speaker_names: bool,
	bus: StringName,
	is_dialogue: bool
) -> String:
	if speaker != "" and show_speaker_names:
		return "%s: %s" % [speaker, raw_text]
	if (not is_dialogue) and bus != SoundBank.BUS_VOICE and not raw_text.begins_with("[") and not is_narration(raw_text):
		return "[%s]" % raw_text
	return raw_text


## A told event ("A bolt springs from the wall and catches Edda.") is a whole sentence, capital to full stop, and reads
## as words; a sound caption ("Rain on the roof") is a tag and is bracketed.
static func is_narration(text: String) -> bool:
	var t := text.strip_edges()
	if t.length() < 8:
		return false
	var first := t.substr(0, 1)
	return first == first.to_upper() and first != first.to_lower() and (t.ends_with(".") or t.ends_with("!")) and t.contains(" ")


## Which part of a long line is on show at the record's age.
func _part_index(rec: Dictionary) -> int:
	var parts: PackedStringArray = rec.get("parts", PackedStringArray()) as PackedStringArray
	if parts.size() <= 1:
		return 0
	var total := maxf(0.1, caption_duration_s if caption_duration_s > 0.0 else float(rec["auto_life"]))
	var auto_total := maxf(0.1, float(rec["auto_life"]))
	var t := float(rec["age"]) / total * auto_total
	for i in parts.size():
		t -= auto_duration(parts[i])
		if t < 0.0:
			return i
	return parts.size() - 1


## The words on show now (one part of a long line), for tools and tests.
func visible_line_text() -> String:
	return _line_lbl.text if _line_lbl != null else ""


func _line_room() -> float:
	var speaker_w := 0.0
	if _speaker_lbl != null and _speaker_lbl.visible and _speaker_lbl.text != "":
		var sf: Font = _speaker_lbl.get_theme_font(&"font")
		speaker_w = sf.get_string_size(_speaker_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _speaker_lbl.get_theme_font_size(&"font_size")).x + 12.0
	return maxf(120.0, max_pill_width() - PILL_PAD_H * 2.0 - speaker_w)


func _remove_caption_at(idx: int, emit_expired: bool = true) -> void:
	if idx < 0 or idx >= _active_captions.size():
		return
	var rec: Dictionary = _active_captions[idx]
	_active_captions.remove_at(idx)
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
	_pending = {}
	_show_active()
	_sync_visibility()


## Deterministic tick (called by `_process`; tests call it directly).
func step(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	if not _pending.is_empty():
		_pending["wait"] = float(_pending["wait"]) + delta
		if float(_pending["wait"]) > QUEUE_WAIT_S and not _active_captions.is_empty() and not bool(_pending["is_dialogue"]):
			_pending = {}
	if _active_captions.is_empty():
		if not _pending.is_empty():
			var next := _pending
			_pending = {}
			_activate(next)
		_sync_visibility()
		return
	var rec: Dictionary = _active_captions[0]
	var total_life := maxf(0.1, caption_duration_s if caption_duration_s > 0.0 else float(rec["auto_life"]))
	var fade_span := clampf(caption_fade_s, 0.05, total_life)
	var age := float(rec["age"]) + delta
	rec["age"] = age
	if age >= total_life:
		_remove_caption_at(0, true)
		if not _pending.is_empty():
			var next2 := _pending
			_pending = {}
			_activate(next2)
		else:
			_show_active()
	elif motion_reduction_enabled():
		_step_part(rec)
		_panel.modulate.a = 1.0
	else:
		_step_part(rec)
		var fade_start := total_life - fade_span
		_panel.modulate.a = 1.0 if age < fade_start else clampf(1.0 - (age - fade_start) / fade_span, 0.0, 1.0)
	_sync_visibility()


func _step_part(rec: Dictionary) -> void:
	var parts: PackedStringArray = rec.get("parts", PackedStringArray()) as PackedStringArray
	if parts.size() <= 1 or _line_lbl == null:
		return
	var want := parts[_part_index(rec)]
	if _line_lbl.text != want:
		_line_lbl.text = want
		_fit_line()


func _sync_visibility() -> void:
	var has_content := not _active_captions.is_empty()
	if _panel != null:
		_panel.visible = has_content
	visible = (not suppressed) and has_content


# ==============================================================================
# Read-only helpers (accessibility checks and the layout probe)
# ==============================================================================

func visible_caption_count() -> int:
	return 0 if suppressed else _active_captions.size()


func active_caption_texts() -> Array[String]:
	var out: Array[String] = []
	for rec: Dictionary in _active_captions:
		out.append(String(rec["display_text"]))
	return out


## The labels that carry the visible caption (speaker first when shown).
func active_labels() -> Array[Label]:
	var out: Array[Label] = []
	if _active_captions.is_empty():
		return out
	if _speaker_lbl != null and _speaker_lbl.visible:
		out.append(_speaker_lbl)
	out.append(_line_lbl)
	return out


func has_pending_caption() -> bool:
	return not _pending.is_empty()


## The caption on the line and the one waiting behind it, in that order: what this slot has been given and not
## yet finished showing.
func held_caption_texts() -> Array[String]:
	var out := active_caption_texts()
	if not suppressed and not _pending.is_empty():
		out.append(String(_pending.get("display_text", "")))
	return out


## The caption waiting for its turn on the one line ("" when none waits).
func pending_caption_text() -> String:
	return "" if _pending.is_empty() else String(_pending.get("display_text", ""))


func active_font_size() -> int:
	return Metrics.font(Metrics.CAPTION_FONT, text_scale, Metrics.FLOOR_BODY)


func contrast_ratio() -> float:
	if active_spec.is_empty():
		_refresh_theme()
	return SkinLib.contrast_ratio(active_spec["ink_color"], active_spec["ground_color"])


func muted_contrast_ratio() -> float:
	if active_spec.is_empty():
		_refresh_theme()
	return SkinLib.contrast_ratio(active_spec["accent_color"], active_spec["ground_color"])


## The pill's rect in canvas units (du).
func panel_rect() -> Rect2:
	if _panel == null:
		return Rect2()
	return _panel.get_global_rect()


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
