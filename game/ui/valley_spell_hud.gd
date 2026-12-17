class_name ValleySpellHud
extends PanelContainer
## The valley's spell HUD (ws6b; docs/UI_STYLE.md: `hud_iron`, text on a soft dark wash, upright, contrast >= 4.5:1).
## One per player_slot, mounted on that slot's WorldHudOrchestrator (`mount_on`): it sits in the orchestrator's HUD
## root and is registered as a HUD prompt, so it hides with dialogue, pause, the console and the player screens.
##
## It shows the three substances with the selected one marked (a gilt name and a diamond, so colour is never the only
## signal) and the cast keys, read from the input map for this slot (InputBinder.get_effective_binding when a binder is
## given, else the InputMap): never key text written in code. It follows ValleySpellCaster.spell_selected for its own
## slot only, and shows itself only while `ready_fn` says the staff is in hand.

const _Art := preload("res://ui/kit/ui_art.gd")
const _SkinLib := preload("res://ui/ui_skin.gd")

const WASH := Color(0.055, 0.047, 0.04, 0.86)
const INK := Color(0.80, 0.76, 0.68)           # the substances not chosen, and the key words
const GILT := Color(0.96, 0.80, 0.44)          # the chosen substance and the key caps
const EDGE := Color(0.55, 0.45, 0.28, 0.9)
const MARK := "◆"
const ACTIONS := [&"cast_bolt", &"cast_touch"]

var player_slot := 0
var caster: ValleySpellCaster = null
var binder: InputBinder = null
var ready_fn: Callable                 # () -> bool: the staff is in hand
var selected := 0
var _box: VBoxContainer
var _names: Array[Label] = []
var _keys: Label
var _bound_cb := Callable()


func _init() -> void:
	name = "ValleySpellHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotation = 0.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = WASH
	sb.border_color = EDGE
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override(&"panel", sb)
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
		var l := _label(_Art.FONT_LABEL, 18)
		l.name = "Spell_%s" % String(sp.name)
		row.add_child(l)
		_names.append(l)
	_keys = _label(_Art.FONT_BODY, 17)
	_keys.name = "CastKeys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_box.add_child(_keys)
	_refresh()


func _label(font_path: String, size_px: int) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.rotation = 0.0
	var f: Font = _SkinLib.load_font(font_path)
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", size_px)
	l.add_theme_color_override(&"font_color", INK)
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


## Puts this HUD on a slot's WorldHudOrchestrator: in its HUD root, bottom right above the weapon strip, and
## registered as a HUD prompt (hidden while a modal is open).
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
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -40.0
	offset_bottom = -178.0
	orch.register_hud_prompt(self)
	return self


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
		var kt := keys_text()
		if _keys.text != kt:
			_keys.text = kt


func _refresh() -> void:
	for i in _names.size():
		var on := i == selected
		var nm := String(ValleySpellCaster.SPELLS[i].name)
		_names[i].text = ("%s %s" % [MARK, nm]) if on else nm
		_names[i].add_theme_color_override(&"font_color", GILT if on else INK)
	_keys.text = keys_text()


## The selected substance's name (tests).
func selected_name() -> String:
	return String(ValleySpellCaster.SPELLS[selected].name)


## "G  Cast a bolt    CapsLock  Touch": the cast keys as this slot has them bound.
func keys_text() -> String:
	return "%s  Cast a bolt      %s  Touch" % [key_of(ACTIONS[0]), key_of(ACTIONS[1])]


## The first keyboard or mouse key bound to `action` for this slot, as the keyboard names it.
func key_of(action: StringName) -> String:
	var tokens: Array = []
	if binder != null:
		tokens = binder.get_effective_binding(player_slot, String(action)).get("keys", [])
	for t: Variant in tokens:
		var ev := InputBinder.key_token_to_event(String(t))
		var txt := _event_text(ev)
		if txt != "":
			return txt
	if InputMap.has_action(action):
		for ev2: InputEvent in InputMap.action_get_events(action):
			var txt2 := _event_text(ev2)
			if txt2 != "":
				return txt2
	return "Unbound"


static func _event_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var code := k.physical_keycode if int(k.physical_keycode) != 0 else k.keycode
		return OS.get_keycode_string(code)
	return ""


## Every text colour this HUD draws against its wash, over the darkest and the brightest world behind it (tests:
## WCAG contrast).
func contrast_pairs() -> Array:
	var out := []
	for behind: Color in [Color.BLACK, Color.WHITE]:
		var ground := Color(WASH.r * WASH.a + behind.r * (1.0 - WASH.a), WASH.g * WASH.a + behind.g * (1.0 - WASH.a),
			WASH.b * WASH.a + behind.b * (1.0 - WASH.a))
		for ink: Color in [INK, GILT]:
			out.append([ink, ground])
	return out


func labels() -> Array[Label]:
	var out: Array[Label] = _names.duplicate()
	out.append(_keys)
	return out
