extends CanvasLayer
## The inn's HUD for one local player, drawn in `hud_iron` like the valley's (docs/UI_STYLE.md §2, §6): words on soft
## dark washes, enamel bars, iron key caps. Every piece sits in its HudLayout region (game/ui/kit/hud_layout.gd), so
## nothing here can sit on anything else, at 16:9 or 21:9:
##   captions (top left)    the pinned opening hook and dusk line over the caption log (barks, deeds, the world)
##   story card (left)      the Arrival Horizon card ("Dusk at the Sunken Flagon")
##   vitals (bottom left)   the crest, health, stamina and will; weapons (bottom right): HeroPlates, as in the valley
##   prompt (bottom centre) the interact prompt: a key cap and the player's words ("Read the bounty notices")
##   help (right)           the controls help, F1: the keys that work in the inn, as key caps (ControlsHelp)
##   spell (over the weapons)  the three substances with the chosen one marked, and the stance, while magic is in use
##   toasts                 the per-slot NoticeToastBar (the WorldHudOrchestrator's calendar takes the clock slot)
## The onboarding card is the WorldHudOrchestrator's and sits in its own region above the vitals.
## The dialogue panel is its own CanvasLayer (game/dialogue/ui). Reads state; never writes it.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const NoticeBarT := preload("res://ui/notice_toast_bar.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const HelpT := preload("res://ui/hud/controls_help.gd")

const PIN_S := 45.0
const LOG_LINES := 5
const MAGIC_SHOW_S := 4.0
const STILL_S := 6.0                # a hero who only stands at the door is offered the prompts after this
const ASIDE_LINES := 2              # stage directions on the screen at a time
const ASIDE_KINDS := ["bark", "tell"]

var scene: Node
var player_slot := 0
var active_skin_id := "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}
var notice_feed: NoticeFeed = null
var notice_bar: NoticeToastBar = null
var text_scale := 1.0

var _root: Control
var _vitals_panel: Control
var _clock_panel: PanelContainer
var _spell_panel: PanelContainer
var _horizon_panel: PanelContainer
var _horizon_eyebrow: Label
var _horizon_title: Label
var _horizon_body: Label
var _horizon_data: Dictionary = {}
## First-look round nine: the story card shows in full for its reading time (OnboardingOverlay.reading_seconds), then
## only its title, fainter; a new beat brings it back in full. Hidden in talk as before.
const PromptSide := preload("res://ui/kit/prompt_side.gd")
var horizon_compact := false
var _horizon_sig := ""
var _horizon_left_s := 0.0
var _horizon_skin_id := "hud_iron"
var _plates: HeroPlates
var _stepped := false
var _magic_s := 0.0                  # seconds the spell bar still shows
var _loadout: WeaponLoadoutController = null
var _loadout_t := 0.0
var _cross: Control
var _prompt: Label                  # the prompt's words (tests read .text and .visible)
var _prompt_panel: PanelContainer
## First-look round nine: the prompt stands at the side of the bottom band where its target is (0 left, 1 right), so
## it never sits over the hero, who fills the middle of a third-person picture.
var prompt_side := 0.5
var _prompt_row: HBoxContainer
var _prompt_sig := ""
var _spell: Label
var _spell_names: Array[Label] = []
var _stance: Label
var _clock: Label
var _captions: VBoxContainer
var _log: RichTextLabel
var _help: HelpT
var _pin: RichTextLabel         # the opening hook + dusk line: pinned for PIN_S, above the scrolling log
var _pin_t := -1.0
var _in_talk := false
var _pin_lines: Array = []
var bars_top := 0.0             # screen y of the top of the bars (the dialogue panel stays above it)
var _lines: Array = []          # [{t, text, kind}]
var _time := 0.0
var _fs := 18
var _paused_ui := false
var _blocked_now := false


func _ready() -> void:
	layer = Metrics.LAYER_HUD
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.rotation = 0.0
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_root)

	var vs := _viewport_size()
	var vh := int(round(vs.y))
	_fs = SkinLib.body_font_size(vh, Metrics.hud_text_scale(text_scale))
	active_skin_id = SkinLib.resolve_skin_id("hud", {})
	active_spec = SkinLib.get_skin_spec(active_skin_id)
	active_theme = SkinLib.build_theme(active_skin_id, 1.0, vh)
	_root.theme = active_theme
	var ink := Art.ink("hud_iron")
	var muted: Color = Art.palette("hud_iron")["muted"]

	# 1. Vitals bottom left and weapons bottom right: the valley's own, so a door does not lead into another game
	_plates = HeroPlates.new()
	_plates.mount(_root, text_scale)
	_vitals_panel = _plates.vitals

	# 2. Spell bar, above the weapons: Flame / Tide / Storm with the chosen one in gilt and a diamond, and the stance.
	# Shown while the hero's magic is in use and for a moment after the school or the stance changes.
	_spell_panel = PanelContainer.new()
	_spell_panel.name = "SpellPlate"
	_spell_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spell_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(24.0, 6.0, 24.0, 8.0)}))
	_spell_panel.modulate.a = 0.0
	_root.add_child(_spell_panel)
	var sp_col := VBoxContainer.new()
	sp_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_col.add_theme_constant_override(&"separation", 0)
	_spell_panel.add_child(sp_col)
	var sp_row := HBoxContainer.new()
	sp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_row.alignment = BoxContainer.ALIGNMENT_END
	sp_row.add_theme_constant_override(&"separation", 16)
	sp_col.add_child(sp_row)
	for i in 3:
		var nl := _hud_label("", 17.0, Art.FONT_LABEL, ink, Metrics.FLOOR_BODY)
		nl.name = "Spell_%d" % i
		sp_row.add_child(nl)
		_spell_names.append(nl)
	_stance = _hud_label("", 15.0, Art.FONT_BODY_ITALIC, muted, Metrics.FLOOR_LABEL)
	_stance.name = "Stance"
	_stance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sp_col.add_child(_stance)
	_spell = _spell_names[0]
	Layout.tag(_spell_panel, Layout.SPELL)

	# 3. Crosshair (screen centre): a small ivory cross on a dark backing, readable on light and dark stone
	_cross = Control.new()
	_cross.name = "Crosshair"
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cross)
	for r: Rect2 in [Rect2(-9, -1, 6, 2), Rect2(3, -1, 6, 2), Rect2(-1, -9, 2, 6), Rect2(-1, 3, 2, 6)]:
		var sh := ColorRect.new()
		sh.color = Color(0.05, 0.04, 0.03, 0.72)
		sh.position = r.position - Vector2(1, 1)
		sh.size = r.size + Vector2(2, 2)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(sh)
		var c := ColorRect.new()
		c.color = Color(ink.r, ink.g, ink.b, 0.90)
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(c)

	# 4. Interact prompt, bottom centre: key caps and the player's words on a wash
	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "WorldPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_prompt_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(30.0, 8.0, 30.0, 8.0)}))
	_root.add_child(_prompt_panel)
	_prompt_row = HBoxContainer.new()
	_prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_row.add_theme_constant_override(&"separation", 10)
	_prompt_panel.add_child(_prompt_row)
	_prompt = _hud_label("", float(Metrics.PROMPT_FONT + 2), Art.FONT_BODY_SEMI, ink, Metrics.FLOOR_BODY)
	_prompt.name = "WorldPrompt"
	_prompt.visible = true
	_prompt_row.add_child(_prompt)
	Layout.tag(_prompt_panel, Layout.PROMPT)

	# 5. Clock plate (kept for scenes without a calendar; the inn hides it under the orchestrator's CalendarHud)
	_clock_panel = PanelContainer.new()
	_clock_panel.name = "ClockPlate"
	_clock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(24.0, 8.0, 24.0, 8.0)}))
	_root.add_child(_clock_panel)
	_clock = _hud_label("", 16.0, Art.FONT_BODY_SEMI, ink, Metrics.FLOOR_BODY)
	_clock.name = "ClockLabel"
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_panel.add_child(_clock)
	Layout.tag(_clock_panel, Layout.CLOCK)

	# 6. Captions, top left: the pinned opening hook over the caption log, one column on a soft wash
	_captions = VBoxContainer.new()
	_captions.name = "CaptionColumn"
	_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_captions.add_theme_constant_override(&"separation", 8)
	_root.add_child(_captions)
	Layout.tag(_captions, Layout.CAPTIONS)
	_pin = _rich("OpeningPin", Art.FONT_BODY_ITALIC, 17.0)
	_captions.add_child(_pin)
	_log = _rich("CaptionLog", Art.FONT_BODY, 16.0)
	var semi: Font = SkinLib.load_font(Art.FONT_BODY_SEMI)
	if semi != null:
		_log.add_theme_font_override(&"bold_font", semi)
	_captions.add_child(_log)

	# 6b. The awareness eye: who sees him while he sneaks or takes (the valley's own)
	_aware = AwarenessEye.new()
	_root.add_child(_aware)
	_aware.apply(Metrics.hud_text_scale(text_scale), ink, Art.accent("hud_iron"))
	Layout.tag(_aware, Layout.AWARENESS)

	# 7. Controls help (F1): the inn's keys as a key-cap list, in its own region
	_help = HelpT.new()
	_root.add_child(_help)
	_help.bind_scene(&"inn", scene, player_slot)

	# 8. Story card: the Arrival Horizon ("Dusk at the Sunken Flagon"), left column under the captions
	_build_arrival_horizon_panel()

	# 9. Unified NoticeFeed Toast Bar (per-slot, zero player singletons)
	_mount_notice_bar()

	get_viewport().size_changed.connect(_layout)
	_layout()


func _rich(node_name: String, font_path: String, base_du: float) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.name = node_name
	r.bbcode_enabled = true
	r.scroll_active = false
	r.fit_content = true
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f: Font = SkinLib.load_font(font_path)
	if f != null:
		r.add_theme_font_override(&"normal_font", f)
	var px := Metrics.font(base_du, Metrics.hud_text_scale(text_scale), Metrics.FLOOR_BODY)
	r.add_theme_font_size_override(&"normal_font_size", px)
	r.add_theme_font_size_override(&"bold_font_size", px)
	r.add_theme_constant_override(&"outline_size", 4)
	r.add_theme_color_override(&"font_outline_color", Color(0.04, 0.03, 0.02, 0.92))
	r.add_theme_color_override(&"default_color", Art.ink("hud_iron"))
	return r


func _hud_label(t: String, base_du: float, font_path: String, col: Color, floor_du: int = Metrics.FLOOR_BODY) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = SkinLib.load_font(font_path)
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", Metrics.font(base_du, Metrics.hud_text_scale(text_scale), floor_du))
	l.add_theme_color_override(&"font_color", col)
	Art.outline_label(l, 3 if base_du < 16.0 else 4)
	return l


func _build_arrival_horizon_panel() -> void:
	var ink := Art.ink("hud_iron")
	_horizon_panel = PanelContainer.new()
	_horizon_panel.name = "ArrivalHorizonPanel"
	_horizon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_horizon_panel.focus_mode = Control.FOCUS_NONE
	_horizon_panel.rotation = 0.0
	_horizon_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(26.0, 14.0, 26.0, 16.0)}))
	Layout.deepen(_horizon_panel)
	_horizon_panel.visible = false
	_root.add_child(_horizon_panel)
	Layout.tag(_horizon_panel, Layout.STORY_CARD)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 4)
	_horizon_panel.add_child(col)

	_horizon_eyebrow = _hud_label("", 13.0, Art.FONT_LABEL, Art.accent("hud_iron"), Metrics.FLOOR_LABEL)
	_horizon_eyebrow.name = "ArrivalHorizonEyebrow"
	col.add_child(_horizon_eyebrow)
	_horizon_title = _hud_label("", 20.0, Art.FONT_TITLE, ink, Metrics.FLOOR_BODY)
	_horizon_title.name = "ArrivalHorizonTitle"
	_horizon_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_horizon_title)
	_horizon_body = _hud_label("", 16.0, Art.FONT_BODY, ink, Metrics.FLOOR_BODY)
	_horizon_body.name = "ArrivalHorizonBody"
	_horizon_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_horizon_body)


## Updates the Arrival Horizon story card from OpeningArrivalDirector.
func set_arrival_horizon(prompt_data: Dictionary) -> void:
	_horizon_data = prompt_data.duplicate(true)
	if _horizon_panel == null:
		return
	var show_h := bool(_horizon_data.get("visible", false)) and String(_horizon_data.get("text", "")).strip_edges() != ""
	_horizon_eyebrow.text = _sentence_case(String(_horizon_data.get("eyebrow", "")))
	_horizon_title.text = String(_horizon_data.get("title", ""))
	_horizon_body.text = String(_horizon_data.get("text", ""))
	var sig := String(_horizon_data.get("pillar_id", _horizon_title.text))      # another hour or a fuller room opens no card again
	if show_h and sig != _horizon_sig:
		_horizon_sig = sig
		_horizon_left_s = OnboardingOverlay.reading_seconds(_horizon_title.text + " " + _horizon_body.text)
		_compact_horizon(false)
	_horizon_panel.visible = show_h and not _prompts_suppressed()
	_layout_horizon()
	if _pin != null and _pin_t >= 0.0:
		_write_pin()


## "DUSK AT THE SUNKEN FLAGON · II" -> "Dusk at the Sunken Flagon · II" (labels are mixed case, UI_STYLE §4).
static func _sentence_case(s: String) -> String:
	if s != s.to_upper():
		return s
	var small := ["at", "the", "of", "a", "an", "and", "in", "on", "to", "by"]
	var out: Array[String] = []
	var words := s.to_lower().split(" ")
	for i in words.size():
		var w := String(words[i])
		var roman := w.length() <= 4 and w.to_upper().lstrip("IVX") == ""
		if roman and w != "":
			out.append(w.to_upper())
		elif i > 0 and small.has(w):
			out.append(w)
		else:
			out.append(w.capitalize() if w.length() > 0 else w)
	return " ".join(out)


func _compact_horizon(on: bool) -> void:
	horizon_compact = on
	_horizon_eyebrow.visible = not on
	_horizon_body.visible = not on
	_horizon_panel.modulate.a = 0.82 if on else 1.0
	_layout_horizon()


func _layout_horizon() -> void:
	if _horizon_panel == null:
		return
	var vs := _viewport_size()
	var r := Layout.region(Layout.STORY_CARD, vs)
	var inner := r.size.x - 52.0
	_horizon_title.custom_minimum_size = Vector2(inner, 0.0)
	_horizon_body.custom_minimum_size = Vector2(inner, 0.0)
	_horizon_panel.custom_minimum_size = Vector2(r.size.x, 0.0)
	_horizon_panel.reset_size()
	Layout.place(_horizon_panel, Layout.STORY_CARD, vs, Vector2(0.0, 0.0), true)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _mount_notice_bar() -> void:
	player_slot = int(scene.get("local_slot")) if scene != null and scene.get("local_slot") != null else 0
	var existing_feed: Variant = scene.get("notice_feed") if scene != null else null
	if existing_feed is NoticeFeed:
		notice_feed = existing_feed as NoticeFeed
	else:
		notice_feed = NoticeFeed.new(true)
	if not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)

	notice_bar = NoticeBarT.new()
	notice_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(notice_bar)
	notice_bar.bind_feed(notice_feed, player_slot)

	# Wire live InnBubble deeds for this player_slot into the unified NoticeFeed (presentation-only).
	if scene != null and scene.get("bubble") != null:
		var b = scene.get("bubble")
		if b != null and b.has_signal("deed_recorded"):
			b.deed_recorded.connect(_on_bubble_deed)


## Allows callers or a GameSession to bind an external per-slot NoticeFeed onto the live HUD bar.
func bind_notice_feed(p_feed: NoticeFeed, p_slot: int) -> void:
	notice_feed = p_feed
	player_slot = p_slot
	if notice_bar != null:
		notice_bar.bind_feed(notice_feed, player_slot)


func _on_bubble_deed(deed: Dictionary) -> void:
	if notice_feed == null or notice_bar == null:
		return
	var d_slot: int = int(deed.get("slot", -1))
	if d_slot != player_slot:
		return
	var kind_name := String(deed.get("kind_name", "")).strip_edges()
	if kind_name == "":
		return
	if kind_name == "Defeat" and scene != null and scene.get("bubble") != null and (scene.bubble.players as Dictionary).has(player_slot) \
			and int(deed.get("agent", 0)) != int(scene.bubble.players[player_slot].person):
		return                                   # it is he who fell: that is no fight won
	var wit: Array = deed.get("witnesses", []) as Array
	var setl_id := 0
	if scene != null and scene.get("bubble") != null and scene.bubble.get("store") != null:
		setl_id = int(scene.bubble.store.settlement_id)
	var ctx := {
		"is_actor": true,
		"witnessed": not wit.is_empty(),
		"caught": not wit.is_empty(),
		"settlement_id": setl_id,
		"player_settlement_id": setl_id,
		"in_settlement": true,
		"tick": int(deed.get("tick", 0)),
		"now_ms": int(round(_time * 1000.0)),
		"player_caused": true,
	}
	notice_feed.push_deed(player_slot, kind_name, ctx)
	notice_bar.poll(int(round(_time * 1000.0)))


## Every rect comes from HudLayout; this only asks each piece for its size.
func _layout() -> void:
	if _root == null:
		return
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	_fs = SkinLib.body_font_size(vh, Metrics.hud_text_scale(text_scale))

	bars_top = _plates.layout(vs) - 10.0
	_layout_spell()
	_cross.position = (vs * 0.5).round()
	_fit_prompt()
	Layout.place(_clock_panel, Layout.CLOCK, vs, Vector2(1.0, 0.0))
	var cr := Layout.region(Layout.CAPTIONS, vs)
	_pin.custom_minimum_size = Vector2(cr.size.x, 0.0)
	_log.custom_minimum_size = Vector2(cr.size.x, 0.0)
	_place_log()
	_help.layout_in(vs)
	_layout_horizon()
	if notice_bar != null:
		notice_bar.call(&"_layout")


func _layout_spell() -> void:
	var vs := _viewport_size()
	_spell_panel.reset_size()
	Layout.place(_spell_panel, Layout.SPELL, vs, Vector2(1.0, 1.0))


func _prompts_suppressed() -> bool:
	if scene == null:
		return false
	if scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts")):
		return true
	if scene.panel != null and scene.panel.visible:
		return true
	var wh: Variant = scene.get("world_hud")
	if wh != null and (
		(wh.has_method(&"is_screens_open") and bool(wh.is_screens_open()))
		or (wh.has_method(&"is_dev_console_open") and bool(wh.is_dev_console_open()))
	):
		return true
	return false


## Anything that covers the room (pause, dialogue, a hub page, the console, an interaction card, an activity or
## tales window): the help and the story card step aside so they never sit on it.
func _cards_blocked() -> bool:
	if _prompts_suppressed():
		return true
	if scene == null:
		return false
	var wh: Variant = scene.get("world_hud")
	if wh != null and wh.has_method(&"is_any_modal_open") and bool(wh.is_any_modal_open()):
		return true
	if wh != null and wh.has_method(&"is_interaction_card_open") and bool(wh.is_interaction_card_open()):
		return true
	if scene.has_method(&"is_inn_activity_open") and bool(scene.is_inn_activity_open()):
		return true
	if scene.has_method(&"is_inn_tales_gear_open") and bool(scene.is_inn_tales_gear_open()):
		return true
	return false


func _fit_prompt() -> void:
	if _prompt_panel == null:
		return
	var vs := _viewport_size()
	_prompt_panel.reset_size()
	Layout.place(_prompt_panel, Layout.PROMPT, vs, Vector2(prompt_side, 1.0))


## The prompt: up to two [action, words] pairs, each a key cap and the player's words. `_prompt` is the first
## pair's words (the label tests and the orchestrator's prompt registry hold).
func _set_prompt(pairs: Array) -> void:
	var sig := ""
	for p: Array in pairs:
		sig += String(p[0]) + ":" + String(p[1]) + "|"
	_prompt.text = String((pairs[0] as Array)[1]) if not pairs.is_empty() else ""
	if sig == _prompt_sig:
		_sync_prompt_style()
		return
	_prompt_sig = sig
	for c in _prompt_row.get_children():
		_prompt_row.remove_child(c)
		if c != _prompt:
			c.queue_free()
	var ink := Art.ink("hud_iron")
	for i in pairs.size():
		var p: Array = pairs[i]
		if i > 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(18.0, 0.0)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_prompt_row.add_child(gap)
		var act := StringName(p[0])
		if act != &"":
			var caps := KeyCapT.action_caps(act, KeyCapT.pad_connected())
			if not caps.is_empty():
				_prompt_row.add_child(KeyCapT.new(caps[0], Metrics.hud_text_scale(text_scale), 15.0))
		if i == 0:
			_prompt_row.add_child(_prompt)
		else:
			var wl := _hud_label(String(p[1]), float(Metrics.PROMPT_FONT + 2), Art.FONT_BODY_SEMI, ink, Metrics.FLOOR_BODY)
			wl.name = "PromptWords%d" % i
			_prompt_row.add_child(wl)
	if _prompt.get_parent() == null:
		_prompt_row.add_child(_prompt)   # no action: the (empty) label stays in the tree, never an orphan
	_sync_prompt_style()


## Every action the prompt offers, in its words ("Talk to Marta · Lift Marta's purse"); "" when none shows.
## (`_prompt` itself carries the first action's words; each later action has its own key cap and words.)
func prompt_text() -> String:
	if _prompt == null or not _prompt.visible or _prompt.text.strip_edges() == "":
		return ""
	var words: PackedStringArray = []
	for c in _prompt_row.get_children():
		if c is Label and (c as Label).text.strip_edges() != "":
			words.append((c as Label).text)
	return " · ".join(words)


func _sync_prompt_style() -> void:
	if _prompt == null:
		return
	var has_txt: bool = _prompt.visible and _prompt.text.strip_edges() != ""
	_prompt_panel.visible = has_txt
	if has_txt:
		_fit_prompt()


func _sync_cards() -> void:
	var blocked := _cards_blocked()
	if _help != null:
		_help.set_blocked(blocked)
	if _horizon_panel != null:
		var want_h := bool(_horizon_data.get("visible", false)) and String(_horizon_data.get("text", "")).strip_edges() != ""
		var down := false
		var actor: RigActor = scene.local_actor() if scene != null and scene.has_method("local_actor") else null
		if actor != null:
			down = actor.is_down()
		var was := _horizon_panel.visible
		_horizon_panel.visible = want_h and not blocked and not down
		if _horizon_panel.visible and not was:
			_layout_horizon()
	_blocked_now = blocked
	# The inn's own windows (activities, tales and gear) are not the orchestrator's: tell its onboarding card.
	if scene != null:
		var wh: Variant = scene.get("world_hud")
		var ov: Variant = wh.get("onboarding_overlay") if wh != null else null
		if ov != null and is_instance_valid(ov):
			var inn_win := (scene.has_method(&"is_inn_activity_open") and bool(scene.is_inn_activity_open())) \
				or (scene.has_method(&"is_inn_tales_gear_open") and bool(scene.is_inn_tales_gear_open()))
			if bool(ov.get_meta(&"inn_window", false)) != inn_win:
				ov.set_meta(&"inn_window", inn_win)
				ov.set_suppressed_reason(&"inn_window", inn_win)


## The pause menu opened or closed: hide ALL world prompts, crosshair, help and toasts while paused,
## and restore normal prompt updates cleanly on resume (respecting dialogue / downed state).
func world_prompts(on: bool) -> void:
	var show_world: bool = on and not _prompts_suppressed()
	_prompt.visible = show_world
	var actor: RigActor = scene.local_actor() if scene != null and scene.has_method("local_actor") else null
	_cross.visible = show_world and (actor == null or not actor.is_down())
	if not show_world:
		_prompt.text = ""
	_sync_prompt_style()
	if notice_bar != null:
		notice_bar.set_suppressed(_prompts_suppressed())
	_paused_ui = not show_world
	_sync_cards()
	if show_world and actor != null:
		update_from(actor, 0.0)


func toggle_help() -> void:
	_help.toggle()
	_sync_cards()
	_help.layout_in(_viewport_size())


func set_help_visible(on: bool) -> void:
	_help.set_wanted(on)
	_sync_cards()
	_help.layout_in(_viewport_size())


func is_help_visible() -> bool:
	return _help != null and _help.visible


## The arrival lines (opening hook, dusk): pinned at the top for PIN_S so the room's first tells and barks
## cannot scroll them away before they are read.
func pin_opening(lines: Array) -> void:
	_pin_lines = lines.duplicate()
	_pin_t = _time
	_write_pin()


## A line the story card is telling is not told a second time beside it.
func _write_pin() -> void:
	var card := String(_horizon_data.get("text", "")) if bool(_horizon_data.get("visible", false)) else ""
	var out := []
	for l in _pin_lines:
		var t := String(l).strip_edges()
		if t != "" and not card.contains(t):
			out.append("[color=#e8d29c]%s[/color]" % t.replace("[", "("))
	_pin.text = "\n".join(out)
	_pin.visible = _pin.text != "" and _time - _pin_t < PIN_S and not _in_talk   # nothing is told over somebody's words
	_place_log.call_deferred()


func _place_log() -> void:
	if _captions == null:
		return
	var vs := _viewport_size()
	_captions.reset_size()
	Layout.place(_captions, Layout.CAPTIONS, vs, Vector2(0.0, 0.0), true)
	# The column never grows past its region: the oldest log lines give way first.
	var r := Layout.region(Layout.CAPTIONS, vs)
	_captions.clip_contents = true
	_captions.size = Vector2(r.size.x, minf(_captions.get_combined_minimum_size().y, r.size.y))


## The dialogue panel opened or closed: hide controls help, world prompt, crosshair, and toasts during dialogue.
func dialogue_open(on: bool) -> void:
	_in_talk = on
	_write_pin()
	_captions.visible = not on           # nor is anything told over it: only the speaker's words
	_plates.show(not on)                 # nobody is hurt by talk: the panel has the bottom of the screen
	_spell_panel.visible = not on
	if on:
		_prompt.visible = false
		_prompt.text = ""
		_sync_prompt_style()
		_cross.visible = false
		if notice_bar != null:
			notice_bar.set_suppressed(true)
		_sync_cards()
		_help.set_blocked(true)
		if _horizon_panel != null:
			_horizon_panel.visible = false
	else:
		world_prompts(true)


func add_caption(text: String, kind: String) -> void:
	if text.strip_edges() == "":
		return
	# Emotes read as prose, never as *markup*: "Wendel: *Whittles a spoon*" -> "Wendel whittles a spoon."
	if text.contains("*"):
		var cut := text.find(": ")
		text = BarkLabel.told(text.substr(0, cut), text.substr(cut + 2)) if cut > 0 and text.substr(cut + 2).begins_with("*") else BarkLabel.plain(text)
		if text == "":
			return
	_lines.append({t = _time, text = text, kind = kind})
	if _lines.size() > LOG_LINES:
		_lines = _lines.slice(_lines.size() - LOG_LINES)
	_render_log()


func _render_log() -> void:
	var out := []
	var asides := 0
	for li in range(_lines.size() - 1, -1, -1):
		var l: Dictionary = _lines[li]
		if String(l.kind) in ASIDE_KINDS:
			asides += 1
			if asides > ASIDE_LINES:
				continue
		var col: String = {
			"bark": "#f2e8d2",
			"tell": "#d8ccb0",
			"deed": "#ebb26c",
			"world": "#e6c486",
			"defeat": "#e87868",
			"opening": "#e8d29c",
			"refusal": "#d8ccb0",
			"event": "#e6c486",
			"ui": "#d8ccb0",
		}.get(String(l.kind), "#f2e8d2")
		var age := _time - float(l.t)
		var alpha := clampf(1.0 - (age - 9.0) / 3.0, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		out.push_front("[color=%s%02x]%s[/color]" % [col, int(alpha * 255.0), String(l.text).replace("[", "(")])
	_log.text = "\n".join(out)
	_log.visible = _log.text != ""
	_place_log()


## Whether the prompt keeps quiet about `it` (a hero who has only just come in is offered nobody yet): the key asks
## this too, so it does nothing while there are no words.
func offers_nothing(it: Dictionary) -> bool:
	return not _stepped and String(it.get("kind", "")) == "npc"


func update_from(a: RigActor, delta: float) -> void:
	if delta > 0.0:
		_time += delta
		if int(_time * 4.0) != int((_time - delta) * 4.0):
			_render_log()
			if _pin_t >= 0.0 and _pin.visible:
				var age := _time - _pin_t
				_pin.modulate.a = clampf(1.0 - (age - (PIN_S - 3.0)) / 3.0, 0.0, 1.0)
				if age >= PIN_S:
					_pin.visible = false
					_place_log()
	if _horizon_panel != null and _horizon_panel.visible and not horizon_compact:
		_horizon_left_s -= delta
		if _horizon_left_s <= 0.0:
			_compact_horizon(true)
	var b = scene.bubble
	var w: Dictionary = b.magic.will_of(a.actor_id)
	var wl := float(w.cur) / maxf(1.0, float(w.max))
	_plates.feed(delta, a.vitals.hp / maxf(1.0, a.vitals.max_hp), a.vitals.stamina / maxf(1.0, a.vitals.max_stamina), wl, false)
	_loadout_t -= delta
	if _loadout_t <= 0.0:
		_loadout_t = 0.25
		_sync_weapons(a)
	var disc := a.get_node_or_null(^"InnDiscipline")   # P5 creator: the discipline's weapon named over the stance
	_set_spell(int(scene.spell), String(a.stance), String(disc.call(&"hud_line")) if disc != null else "")
	_magic_s = MAGIC_SHOW_S if wl < 0.99 else maxf(0.0, _magic_s - delta)
	_spell_panel.modulate.a = move_toward(_spell_panel.modulate.a, 1.0 if _magic_s > 0.0 else 0.0, 3.0 * delta)
	var st = b.store
	var t: int = st.tick
	_clock.text = ScreenWords.w("inn.hud.the_sunken_flagon", {"upper_first": _upper_first(String(scene.call(&"realm_date"))) if scene.has_method(&"realm_date") else ScreenWords.w("inn.hud.day", {"st": int(st.day_of(t))}), "st": "%02d" % [st.hour_of(t)], "t": "%02d" % [t % 60]})

	var it: Dictionary = scene.interaction()
	var side := PromptSide.of(get_viewport().get_camera_3d() if get_viewport() != null else null, it.get("at"), prompt_side)
	if side != prompt_side:
		prompt_side = side
		_fit_prompt()
	var pairs: Array = []
	var nm := String(it.get("name", ""))
	match String(it.get("kind", "")):
		"npc":
			# Lead's ruling (round seven): the pickpocket's prompt shows only to someone sneaking (crouched).
			var calls: bool = scene.talk_scenes.first.calling(scene.talk_scenes.key_of(int(it.get("id", 0)))) != ""
			pairs = [[&"interact", ScreenWords.w("talk.scene.answer_inn" if calls else "inn.hud.talk_to", {"nm": nm})]]
			if a.crouched and not bool(it.get("placed", false)):
				pairs.append([&"steal", ScreenWords.w("inn.hud.lift_s_purse", {"nm": nm})])
		"door":
			if bool(it.get("locked", false)) and not bool(it.get("open", false)):
				pairs = [[&"interact", ScreenWords.w("inn.hud.try_the_door_locked")]]
			else:
				pairs = [[&"interact", ScreenWords.w("inn.hud.close_the_door") if bool(it.get("open", false)) else ScreenWords.w("inn.hud.open_the_door")]]
		"strongbox":
			pairs = [[&"steal", ScreenWords.w("inn.hud.take_the_takings_from", {"nm": nm})]]
		"hearth":
			pairs = [[&"interact", ScreenWords.w("inn.hud.warm_your_hands_at", {"nm": nm})]]
		"well":
			pairs = [[&"interact", ScreenWords.w("inn.hud.draw_water_from", {"nm": nm})]]
		"thatch":
			pairs = [[&"interact", ScreenWords.w("inn.hud.look_at", {"nm": nm})]]
		"inn_activity", "inn_tales_gear":
			var verb := String(it.get("verb", it.get("prompt_label", nm)))
			pairs = [[&"interact", verb]]
		"flagon_exit":
			pairs = [[&"interact", ScreenWords.w("inn.hud.step_back_out_into", {"nm": (nm if nm != "" else ScreenWords.w("inn.hud.the_night"))})]]
	if not _stepped:                     # the room first: nobody's purse is offered to a hero who has only just come in
		_stepped = a.global_position.distance_to(b.spawn_at) > 0.4 or _time > STILL_S
		if offers_nothing(it):
			pairs = []
	if a.is_down():
		pairs = [[&"", ScreenWords.w("inn.hud.you_are_down")]]
	var settled := SettledLine.of(a, bool(b.resting))
	if not settled.is_empty():
		pairs = [settled]
	# World prompts, reticle, story card, help and notice toasts are for the world: never while paused or in a modal.
	var sup := _prompts_suppressed()
	if notice_bar != null:
		notice_bar.set_suppressed(sup)
	if sup:
		_prompt.text = ""
		_prompt.visible = false
		_sync_prompt_style()
		_cross.visible = false
	else:
		_prompt.visible = true
		_set_prompt(pairs)
		_cross.visible = not a.is_down()
	_sync_cards()
	_sync_awareness(a, it, sup or _in_talk or _cards_blocked(), delta)


## The awareness eye at the inn: the room's own witnesses (InnBubble.observers, its sight lines) for the thing in reach.
var _aware: AwarenessEye
var _aware_t := 0.0
var _aware_deeds := -1
var _aware_deed: Dictionary = {}
var _aware_deed_t := 0.0

func _sync_awareness(a: RigActor, it: Dictionary, blocked: bool, delta: float) -> void:
	_aware_deed_t = maxf(0.0, _aware_deed_t - delta)
	_aware_t -= delta
	if _aware_t <= 0.0:
		_aware_t = 0.2
		var b: Variant = scene.bubble
		var n := (b.deed_log as Array).size()
		if n > _aware_deeds and _aware_deeds >= 0:
			var d: Dictionary = b.deed_log[n - 1]
			if int(d.agent) == a.actor_id and DeedJudge.is_crime(StringName(String(d.kind_name))):
				_aware_deed = Awareness.deed_reading(b.store, d.witnesses, true)
				_aware_deed_t = 6.0
		_aware_deeds = n
		var row := {}
		var kind := String(it.get("kind", ""))
		if a.is_down():
			row = {}
		elif _aware_deed_t > 0.0:
			row = _aware_deed
		elif a.crouched or kind == "strongbox":
			var victim := int(it.get("id", 0)) if kind == "npc" else int(b.props.takings.owner) if kind == "strongbox" else 0
			var at := a.global_position       # the act's own place (InnBubble._take_item)
			if kind == "npc" and b.npcs.has(victim):
				at = (b.npcs[victim] as Node3D).global_position + Vector3(0.0, 0.8, 0.0)
			elif kind == "strongbox":
				at = b.props.takings.pos
			row = Awareness.people_reading(b.store, Awareness.people(b.store, a.actor_id, victim, at, b.observers(), b._los), true)
		if _aware.show_row(row):
			_aware.reset_size()
			Layout.place(_aware, Layout.AWARENESS, _viewport_size(), Vector2(0.5, 0.5))
	_aware.visible = _aware.on and not blocked


func _set_spell(idx: int, stance: String, weapon := "") -> void:
	var spells: Array = scene.SPELLS if scene != null else []
	var gilt := Art.accent("hud_iron")
	var ink := Art.ink("hud_iron")
	var sig := "%d|%s|%s" % [idx, stance, weapon]
	if _spell_panel.get_meta(&"sig", "") == sig:
		return
	if _spell_panel.has_meta(&"sig"):
		_magic_s = MAGIC_SHOW_S
	_spell_panel.set_meta(&"sig", sig)
	for i in _spell_names.size():
		var l := _spell_names[i]
		if i >= spells.size():
			l.visible = false
			continue
		var nm := String((spells[i] as Dictionary).get("name", ""))
		var chosen := i == idx
		l.text = ("◆ " + nm) if chosen else nm
		l.add_theme_color_override(&"font_color", gilt if chosen else Color(ink, 0.78))
	_spell = _spell_names[clampi(idx, 0, _spell_names.size() - 1)]
	_stance.text = ScreenWords.w("inn.hud.stance", {"stance": stance.capitalize()}) if stance != "" else ""
	if weapon != "":
		_stance.text = weapon + ("  ·  " + _stance.text if _stance.text != "" else "")
	_layout_spell()


## The four weapons the hero came in with (the journey's valley waits at the door with them; without a journey the
## creator's own), the one in hand lit. Synced directly from InnEvening.weapon_loadout when present (A4).
func _sync_weapons(a: RigActor) -> void:
	var scene_lo: Variant = scene.get("weapon_loadout") if scene != null else null
	var scene_gear: Variant = scene.get("player_gear") if scene != null else null
	if scene_lo is WeaponLoadoutController:
		_loadout = scene_lo as WeaponLoadoutController
		if scene_gear is PlayerGear:
			_plates.gear = scene_gear as PlayerGear
		_plates.set_loadout(_loadout, false, _loadout.get_active_slot())
		return
	if _loadout == null:
		# The journey's own things: the inn's ledger holds them from the door (InnJourneyPurse), else the character's.
		var led: Variant = scene.get("item_ledger") if scene != null else null
		var g := SceneGear.for_slot(player_slot, led as ItemLedger if led is ItemLedger else null)
		_loadout = SceneGear.loadout(g)
		_plates.gear = g
	_plates.set_loadout(_loadout, false, _socket_in_hand(a))


## The socket to light: the loadout's own, unless the body holds the other kind (the room's blade or axe, swapped in).
func _socket_in_hand(a: RigActor) -> int:
	var two := a.family == &"heavy"
	var on := _loadout.get_active_slot()
	for n: int in [on, 1, 2, 3, 4]:
		var arch := String(_loadout.get_slot(n).get("archetype", ""))
		if (int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1)) >= 2) == two:
			return n
	return on


static func _upper_first(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)
