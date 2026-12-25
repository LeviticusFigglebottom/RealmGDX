class_name ValleySpellHud
extends PanelContainer
## The valley's spell bar (ws6b; P4 layout and look). One per player_slot, mounted on that slot's
## WorldHudOrchestrator (`mount_on`): it sits in the orchestrator's HUD root, takes its rect from the one HUD layout
## (`HudLayout.SPELL`: right column, directly above the weapon strip), and is registered as a HUD prompt, so it hides
## with dialogue, pause, the console and the player screens.
##
## It is drawn exactly as the inn's spell bar (`inn_hud.gd` SpellPlate): the `hud_iron` wash, the three substances in a
## row with the chosen one in gilt behind a diamond (so colour is never the only signal), and under them the two cast
## input (the staff's attack: a touch up close, a bolt further off) as an iron key cap read from this slot's bindings (InputBinder.get_effective_binding when a binder is given, else
## the InputMap; the pad's buttons when a pad is connected): never key text written in code. It follows
## ValleySpellCaster.spell_selected for its own slot only, and shows itself only while `ready_fn` says the staff is in
## hand.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _Art := preload("res://ui/kit/ui_art.gd")
const _Metrics := preload("res://ui/kit/ui_metrics.gd")
const _SkinLib := preload("res://ui/ui_skin.gd")
const _Layout := preload("res://ui/kit/hud_layout.gd")
const _KeyCap := preload("res://ui/kit/ui_keycap.gd")

## A flat stand-in for the `hud_iron/wash` nine-slice at its densest, for the contrast check.
const WASH := Color(0.039, 0.031, 0.024, 0.86)
const MARK := "◆"
## The cast input (Stage 3: one cast, no separate touch key): the staff's own attack casts the readied spell as a touch
## up close and a bolt further off, and its word says which it will be now (or Strike at arm's length). The cast key
## (cast_bolt, G) does the same and is listed in the controls help.
const ACTIONS := [&"attack"]
const ACTION_WORDS := ["hud.spell.cast"]
const TOUCH_WORD := "hud.spell.touch"

var player_slot := 0
var caster: ValleySpellCaster = null
var _written: Label = null
var binder: InputBinder = null
var ready_fn: Callable                 # () -> bool: the staff is in hand
var blow_fn: Callable                  # () -> bool: the attack would be a blow with the staff now, not a bolt
var touch_fn: Callable                 # () -> bool: a cast now would be the touch form (something within reach)
const BLOW_WORD := "hud.help.strike"
var selected := 0
var text_scale := 1.0
var _box: VBoxContainer
var _names: Array[Label] = []
var _caps: Array = []                  # UiKeyCap per ACTIONS entry
var _words: Array[Label] = []
var _keys_sig := ""
var _canvas := Vector2.ZERO
var _bound_cb := Callable()
var _orch: WeakRef = null


func _init() -> void:
	name = "ValleySpellHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {content = Vector4(24.0, 6.0, 24.0, 8.0)}))
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override(&"separation", 2)
	add_child(_box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 16)
	_box.add_child(row)
	for sp: Dictionary in ValleySpellCaster.SPELLS:
		var l := _label(17.0, _Art.FONT_LABEL, _Art.ink("hud_iron"), _Metrics.FLOOR_BODY)
		l.name = "Spell_%s" % String(sp.name)
		row.add_child(l)
		_names.append(l)
	var keys := HBoxContainer.new()
	keys.name = "CastKeys"
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys.alignment = BoxContainer.ALIGNMENT_END
	keys.add_theme_constant_override(&"separation", 6)
	_box.add_child(keys)
	for i in ACTIONS.size():
		if i > 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(12.0, 0.0)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			keys.add_child(gap)
		var cap = _KeyCap.new("", 1.0, 13.0)
		cap.name = "Cap_%s" % String(ACTIONS[i])
		keys.add_child(cap)
		_caps.append(cap)
		var w := _label(15.0, _Art.FONT_BODY_ITALIC, _Art.palette("hud_iron")["muted"], _Metrics.FLOOR_LABEL)
		w.name = "Word_%s" % String(ACTIONS[i])
		w.text = ScreenWords.w(ACTION_WORDS[i])
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		keys.add_child(w)
		_words.append(w)
	_refresh()


func _label(base_du: float, font_path: String, col: Color, floor_du: int) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.rotation = 0.0
	var f: Font = _SkinLib.load_font(font_path)
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.set_meta(&"base_du", base_du)
	l.set_meta(&"floor_du", floor_du)
	l.add_theme_font_size_override(&"font_size", _Metrics.font(base_du, _Metrics.hud_text_scale(text_scale), floor_du))
	l.add_theme_color_override(&"font_color", col)
	_Art.outline_label(l, 3 if base_du < 16.0 else 4)
	return l


## Binds to a caster for one slot (and the slot's InputBinder, when the scene has one).
func bind(p_caster: ValleySpellCaster, slot: int, p_binder: InputBinder = null, p_ready: Callable = Callable()) -> ValleySpellHud:
	if caster != null and _bound_cb.is_valid() and caster.spell_selected.is_connected(_bound_cb):
		caster.spell_selected.disconnect(_bound_cb)
	caster = p_caster
	player_slot = slot
	binder = p_binder
	ready_fn = p_ready
	if caster != null:
		selected = int(caster.selection.get(player_slot, 0))
		_bound_cb = _on_selected
		caster.spell_selected.connect(_bound_cb)
	_refresh()
	return self


## Puts this HUD on a slot's WorldHudOrchestrator: in its HUD root, in the layout's spell slot, and registered as a
## HUD prompt (hidden while a modal is open).
func mount_on(orch: WorldHudOrchestrator) -> ValleySpellHud:
	if orch == null:
		return self
	if orch.hud_root == null and orch.has_method(&"_ensure_built"):
		orch.call(&"_ensure_built")       # an orchestrator not yet in the tree builds its layers on first use
	if orch.hud_root == null:
		return self
	if get_parent() != null:
		get_parent().remove_child(self)
	orch.hud_root.add_child(self)
	_orch = weakref(orch)
	_layout_tag()
	orch.register_hud_prompt(self)
	relayout()
	return self


func _layout_tag() -> void:
	_Layout.tag(self, _Layout.SPELL)


## The text size from the player's HUD text scale (Settings > Accessibility), as the inn bar does.
func set_text_scale(v: float) -> void:
	text_scale = v
	var s := _Metrics.hud_text_scale(text_scale)
	for l: Label in labels():
		l.add_theme_font_size_override(&"font_size", _Metrics.font(float(l.get_meta(&"base_du", 17.0)), s, int(l.get_meta(&"floor_du", _Metrics.FLOOR_LABEL))))
	for c in _caps:
		c.apply(s, _Art.ink("hud_iron"))
	relayout()


## Places the bar in HudLayout.SPELL (bottom-right of the slot), from the canvas as drawn now.
func relayout() -> void:
	var vp := get_viewport() if is_inside_tree() else null
	_canvas = _Metrics.canvas_size(vp)
	reset_size()
	_Layout.place(self, _Layout.SPELL, _canvas, Vector2(1.0, 1.0))


func _on_selected(slot: int, index: int, _spell_name: String) -> void:
	if slot != player_slot:
		return
	selected = index
	_refresh()


func _process(_dt: float) -> void:
	var want := not ready_fn.is_valid() or bool(ready_fn.call())
	if _box.visible != want:
		_box.visible = want
		self_modulate.a = 1.0 if want else 0.0
	if want:
		var o := _orch.get_ref() as WorldHudOrchestrator if _orch != null else null
		if o != null and not is_equal_approx(o.text_scale, text_scale):
			set_text_scale(o.text_scale)
		_refresh_keys()
		var word := ScreenWords.w(BLOW_WORD) if (blow_fn.is_valid() and bool(blow_fn.call())) else (ScreenWords.w(TOUCH_WORD) if (touch_fn.is_valid() and bool(touch_fn.call())) else ScreenWords.w(ACTION_WORDS[0]))
		if not _words.is_empty() and _words[0].text != word:
			_words[0].text = word
			if is_inside_tree():
				relayout()
		if is_inside_tree() and _Metrics.canvas_size(get_viewport()) != _canvas:
			relayout()


func _refresh() -> void:
	var gilt := _Art.accent("hud_iron")
	var ink := _Art.ink("hud_iron")
	for i in _names.size():
		var on := i == selected
		var nm := String(ValleySpellCaster.SPELLS[i].name)
		_names[i].text = ("%s %s" % [MARK, nm]) if on else nm
		_names[i].add_theme_color_override(&"font_color", gilt if on else Color(ink, 0.78))
	_show_written(gilt)
	_refresh_keys()
	if is_inside_tree():
		relayout()


## Cloud SK magic: a spell past the three (learned from an errand, or written in the player's own book) is named after
## them while it is readied.
func _show_written(gilt: Color) -> void:
	if _written == null:
		_written = _label(17.0, _Art.FONT_LABEL, gilt, _Metrics.FLOOR_BODY)
		_written.name = "Spell_Written"
		_names[0].get_parent().add_child(_written)
	_written.visible = caster != null and selected >= ValleySpellCaster.SPELLS.size()
	_written.text = "%s %s" % [MARK, selected_name()] if _written.visible else ""


func _refresh_keys() -> void:
	var pad := _KeyCap.pad_connected(player_slot)
	var texts := PackedStringArray()
	for a: StringName in ACTIONS:
		texts.append(cap_of(a, pad))
	var sig := "|".join(texts)
	if sig == _keys_sig:
		return
	_keys_sig = sig
	for i in _caps.size():
		_caps[i].set_key(texts[i])
	if is_inside_tree():
		relayout()


## The selected substance's name (tests).
func selected_name() -> String:
	if caster != null:   # B8: a spell learned from an errand sits after the three (ValleySpellCaster.spells_of)
		return String(caster.spell_of(player_slot).name)
	return String(ValleySpellCaster.SPELLS[posmod(selected, ValleySpellCaster.SPELLS.size())].name)


## "G  Bolt    Caps Lock  Touch": the cast keys as this slot has them bound (the caps' words; tests and readers).
func keys_text() -> String:
	return "%s  %s" % [key_of(ACTIONS[0]), _words[0].text if not _words.is_empty() else ScreenWords.w(ACTION_WORDS[0])]


## The first keyboard or mouse key bound to `action` for this slot, in the key cap's words ("Caps Lock", "Esc").
func key_of(action: StringName) -> String:
	return cap_of(action, false)


## The cap text for `action` on this slot: its keyboard/mouse key, or its pad button when `pad`.
func cap_of(action: StringName, pad: bool) -> String:
	if not pad and binder != null:
		for t: Variant in binder.get_effective_binding(player_slot, String(action)).get("keys", []):
			var txt := _KeyCap.event_text(InputBinder.key_token_to_event(String(t)), false)
			if txt != "":
				return txt
	var caps := _KeyCap.action_caps(action, pad)
	if not caps.is_empty():
		return caps[0]
	return ScreenWords.w("hud.spell.unbound") if not pad else cap_of(action, false)


## Every text colour this HUD draws against its wash, over the darkest and the brightest world behind it (tests:
## WCAG contrast).
func contrast_pairs() -> Array:
	var out := []
	for behind: Color in [Color.BLACK, Color.WHITE]:
		var ground := Color(WASH.r * WASH.a + behind.r * (1.0 - WASH.a), WASH.g * WASH.a + behind.g * (1.0 - WASH.a),
			WASH.b * WASH.a + behind.b * (1.0 - WASH.a))
		for ink: Color in [ground.blend(Color(_Art.ink("hud_iron"), 0.78)), _Art.accent("hud_iron"), _Art.palette("hud_iron")["muted"]]:
			out.append([Color(ink, 1.0), ground])
	return out


func labels() -> Array[Label]:
	var out: Array[Label] = _names.duplicate()
	if _written != null:
		out.append(_written)
	out.append_array(_words)
	return out
