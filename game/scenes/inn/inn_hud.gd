extends CanvasLayer
## Minimal M2 HUD for one local player: health / stamina / will bars, a crosshair, the interaction prompt, the
## selected spell and stance, the game clock, and a caption log (barks, deeds, world events). The dialogue panel
## is its own CanvasLayer (game/dialogue/ui). Reads state; never writes it.

const HELP := """[b]Controls[/b]
WASD move · Shift sprint · Space jump · C crouch · mouse look · V first/third person
LMB attack (tap light, hold heavy) · RMB block · Alt dodge · F shove · Q blade / axe · R or 1 2 3 stance
E talk / open · T lift a purse (or the strongbox) · G cast bolt · H cast touch · 4 Flame · 5 Tide · 6 Storm
Y (hold) yield · X sit · N rest until tomorrow evening · Esc menu (settings) · F1 this help"""

var scene: Node
var _bars := {}
var _cross: Control
var _prompt: Label
var _spell: Label
var _clock: Label
var _log: RichTextLabel
var _help: RichTextLabel
var _pin: RichTextLabel         # the opening hook + dusk line: pinned for PIN_S, above the scrolling log
var _pin_t := -1.0
const PIN_S := 45.0
const LOG_LINES := 7
var bars_top := 0.0             # screen y of the top of the bars (the dialogue panel stays above it)
var _lines: Array = []          # [{t, text, kind}]
var _time := 0.0
var _fs := 18
var _paused_ui := false
var _help_before_pause := false


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var vs := get_viewport().get_visible_rect().size
	_fs = int(clampf(vs.y / 48.0, 13.0, 34.0))
	# Bars, bottom left.
	var y := vs.y - 24.0 - 3.0 * (_fs + 10)
	bars_top = y - 8.0
	for b: Array in [["hp", Color(0.78, 0.16, 0.12), "Health"], ["st", Color(0.82, 0.7, 0.2), "Stamina"], ["will", Color(0.3, 0.5, 0.95), "Will"]]:
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.55)
		back.position = Vector2(24, y)
		back.size = Vector2(vs.x * 0.16, _fs * 0.7)
		root.add_child(back)
		var fill := ColorRect.new()
		fill.color = b[1]
		fill.position = back.position + Vector2(2, 2)
		fill.size = back.size - Vector2(4, 4)
		root.add_child(fill)
		var lab := _label(String(b[2]), int(_fs * 0.7))
		lab.position = back.position + Vector2(back.size.x + 8, -_fs * 0.15)
		root.add_child(lab)
		_bars[b[0]] = [back, fill, lab]
		y += _fs + 10
	# Crosshair.
	_cross = Control.new()
	_cross.position = vs * 0.5
	root.add_child(_cross)
	for r: Rect2 in [Rect2(-9, -1, 6, 2), Rect2(3, -1, 6, 2), Rect2(-1, -9, 2, 6), Rect2(-1, 3, 2, 6)]:
		var c := ColorRect.new()
		c.color = Color(1, 0.96, 0.88, 0.85)
		c.position = r.position
		c.size = r.size
		_cross.add_child(c)
	_prompt = _label("", _fs)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(vs.x * 0.3, vs.y * 0.5 + 28)
	_prompt.size = Vector2(vs.x * 0.4, _fs * 2)
	root.add_child(_prompt)
	_spell = _label("", int(_fs * 0.85))
	_spell.position = Vector2(vs.x * 0.16 + 110, vs.y - 24.0 - (_fs + 10))
	root.add_child(_spell)
	_clock = _label("", int(_fs * 0.85))
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.position = Vector2(vs.x - 520, 14)
	_clock.size = Vector2(500, _fs * 2)
	root.add_child(_clock)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_active = false
	_log.fit_content = true
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin = RichTextLabel.new()
	_pin.bbcode_enabled = true
	_pin.scroll_active = false
	_pin.fit_content = true
	_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.position = Vector2(20, 14)
	_pin.size = Vector2(vs.x * 0.46, 0)
	_pin.add_theme_font_size_override("normal_font_size", int(_fs * 0.85))
	_pin.add_theme_constant_override("outline_size", 4)
	_pin.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_pin)
	_log.position = Vector2(20, 14)
	_log.size = Vector2(vs.x * 0.46, vs.y * 0.3)
	_log.add_theme_font_size_override("normal_font_size", int(_fs * 0.8))
	_log.add_theme_font_size_override("bold_font_size", int(_fs * 0.8))
	_log.add_theme_constant_override("outline_size", 4)
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_log)
	_help = RichTextLabel.new()
	_help.bbcode_enabled = true
	_help.fit_content = true
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.text = HELP
	_help.position = Vector2(vs.x * 0.18, vs.y * 0.62)
	_help.size = Vector2(vs.x * 0.64, vs.y * 0.2)
	_help.add_theme_font_size_override("normal_font_size", int(_fs * 0.8))
	_help.add_theme_font_size_override("bold_font_size", int(_fs * 0.85))
	_help.add_theme_constant_override("outline_size", 5)
	_help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_help.visible = true
	root.add_child(_help)
	get_tree().create_timer(25.0).timeout.connect(func() -> void: _help.visible = false)


func _label(t: String, size: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _prompts_suppressed() -> bool:
	if scene == null:
		return false
	if scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts")):
		return true
	if scene.panel != null and scene.panel.visible:
		return true
	return false


## The pause menu opened or closed: hide ALL world prompts, crosshair and help overlay while paused, and restore
## normal prompt updates cleanly on resume (respecting dialogue / downed state).
func world_prompts(on: bool) -> void:
	var pause_active: bool = scene != null and scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts"))
	var show_world: bool = on and not _prompts_suppressed()
	_prompt.visible = show_world
	var actor: RigActor = scene.local_actor() if scene != null and scene.has_method("local_actor") else null
	_cross.visible = show_world and (actor == null or not actor.is_down())
	if not show_world:
		_prompt.text = ""
	if pause_active:
		if not _paused_ui:
			_help_before_pause = _help.visible
			_paused_ui = true
		_help.visible = false
	elif _paused_ui:
		_paused_ui = false
		_help.visible = _help_before_pause and not (scene != null and scene.panel != null and scene.panel.visible)
		_help_before_pause = false
	if show_world and actor != null:
		update_from(actor, 0.0)


func toggle_help() -> void:
	_help.visible = not _help.visible


## The arrival lines (opening hook, dusk): pinned at the top for PIN_S so the room's first tells and barks
## cannot scroll them away before they are read.
func pin_opening(lines: Array) -> void:
	var out := []
	for l in lines:
		if String(l).strip_edges() != "":
			out.append("[color=#a8d0ff]%s[/color]" % String(l).replace("[", "("))
	_pin.text = "
".join(out)
	_pin_t = _time
	_place_log.call_deferred()


func _place_log() -> void:
	_log.position.y = 14.0 + (_pin.get_content_height() + 10.0 if _pin.visible and _pin.text != "" else 0.0)


## The dialogue panel opened or closed: hide the controls help, world prompt and crosshair during dialogue.
func dialogue_open(on: bool) -> void:
	if on:
		_help.visible = false
		_prompt.visible = false
		_prompt.text = ""
		_cross.visible = false
	else:
		world_prompts(true)


func add_caption(text: String, kind: String) -> void:
	if text.strip_edges() == "":
		return
	_lines.append({t = _time, text = text, kind = kind})
	if _lines.size() > LOG_LINES:
		_lines = _lines.slice(_lines.size() - LOG_LINES)
	_render_log()


func _render_log() -> void:
	var out := []
	for l: Dictionary in _lines:
		var col: String = {"bark": "#efe6d2", "tell": "#bdb39e", "deed": "#ffb070", "world": "#ffd98a", "defeat": "#ff7a6a",
			"opening": "#a8d0ff", "refusal": "#b0a090", "event": "#ffd98a", "ui": "#c8c8c8"}.get(String(l.kind), "#efe6d2")
		var age := _time - float(l.t)
		var alpha := clampf(1.0 - (age - 9.0) / 3.0, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		out.append("[color=%s%02x]%s[/color]" % [col, int(alpha * 255.0), String(l.text).replace("[", "(")])
	_log.text = "\n".join(out)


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
	var b = scene.bubble
	var w: Dictionary = b.magic.will_of(a.actor_id)
	_set_bar("hp", a.vitals.hp / maxf(1.0, a.vitals.max_hp))
	_set_bar("st", a.vitals.stamina / maxf(1.0, a.vitals.max_stamina))
	_set_bar("will", float(w.cur) / maxf(1.0, float(w.max)))
	var sp: Dictionary = scene.SPELLS[scene.spell]
	_spell.text = "%s  ·  stance %s  ·  %s" % [sp.name, String(a.stance), String(a.input_style)]
	_spell.add_theme_color_override("font_color", sp.color)
	var st = b.store
	var t: int = st.tick
	_clock.text = "Day %d  %02d:%02d\nthe Sunken Flagon" % [st.day_of(t), st.hour_of(t), t % 60]
	var it: Dictionary = scene.interaction()
	var txt := ""
	match String(it.get("kind", "")):
		"npc":
			txt = "E  Talk to %s      T  Lift %s's purse" % [it.name, it.name]
		"door":
			txt = "E  %s door%s" % ["Close" if it.open else "Open", " (locked)" if it.locked else ""]
		"strongbox":
			txt = "T  Take the takings from %s" % it.name
	if a.is_down():
		txt = "You are down."
	# world prompts and reticle are for the world: never while a conversation or the pause menu is up
	if _prompts_suppressed():
		_prompt.text = ""
		_prompt.visible = false
		_cross.visible = false
		if scene.menu != null and scene.menu.visible and not bool(scene.menu.get("keep_prompts")):
			_help.visible = false
	else:
		_prompt.text = txt
		_prompt.visible = true
		_cross.visible = not a.is_down()


func _set_bar(k: String, f: float) -> void:
	var e: Array = _bars[k]
	var back: ColorRect = e[0]
	var fill: ColorRect = e[1]
	fill.size.x = maxf(0.0, (back.size.x - 4.0) * clampf(f, 0.0, 1.0))
