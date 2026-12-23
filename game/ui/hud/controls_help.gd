extends PanelContainer
## The controls help (F1, `toggle_help`): a tidy key-cap list of the keys that work in this scene, in the player's
## words, drawn in `hud_iron` (text on the soft dark wash, upright, 4.5:1 or better). It lives in the HUD layout's
## `help` region (HudLayout, right column), which no card shares, and it hides whenever a card, window, dialogue
## or pause is up (`set_blocked`).
##
## The list is per scene (`entries_for`): only actions the scene answers, and only actions bound on the device in
## use (a connected gamepad shows pad buttons and drops rows the pad has no binding for). Key names come from the
## InputMap through UiKeyCap, never from text in code, so a remap shows at once.
## One per player slot (the owning HUD holds it); no player singletons, no RNG.

const _Art := preload("res://ui/kit/ui_art.gd")
const _Metrics := preload("res://ui/kit/ui_metrics.gd")
const _SkinLib := preload("res://ui/ui_skin.gd")
const _Layout := preload("res://ui/kit/hud_layout.gd")
const _KeyCapT := preload("res://ui/kit/ui_keycap.gd")

const ROW_FONT_DU := 15.0
const CAP_FONT_DU := 13.0
const CAP_CELL_DU := 84.0

## Rows: [actions, words]. Several actions on one row show their caps side by side ("5 6 7").
## `move` is the movement cluster (W A S D or the left stick).
const ROWS_MOVE := [
	[[&"move_forward", &"move_left", &"move_back", &"move_right"], "Move"],
	[[&"sprint"], "Sprint"],
	[[&"jump"], "Jump"],
	[[&"crouch"], "Crouch"],
	[[&"toggle_view"], "First or third person"],
]
const ROWS_FIGHT := [
	[[&"attack"], "Strike (hold: heavy)"],
	[[&"block"], "Block"],
	[[&"dodge"], "Dodge"],
	[[&"shove"], "Shove"],
]

var player_slot: int = 0
var scene_id: StringName = &"valley"
var text_scale: float = 1.0
var _scene: Object = null
var _wanted: bool = false
var _blocked: bool = false
var _pad: bool = false
var _title: Label
var _hint: Label
var _cols: HBoxContainer
var _row_count: int = 0
var _glyphs: int = -1


var _syncing := false


func _init() -> void:
	name = "ControlsHelp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	visible = false
	visibility_changed.connect(_on_visibility_changed)
	_Layout.tag(self, _Layout.HELP)
	_Layout.deepen(self)
	var v := VBoxContainer.new()
	v.name = "HelpColumn"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override(&"separation", 6)
	add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 10)
	v.add_child(head)
	_title = Label.new()
	_title.name = "HelpTitle"
	_title.text = "Controls"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_hint = Label.new()
	_hint.name = "HelpHint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_hint)
	var rule := ColorRect.new()
	rule.name = "HelpRule"
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.color = Color(_Art.accent("hud_iron"), 0.45)
	v.add_child(rule)
	_cols = HBoxContainer.new()
	_cols.name = "HelpRows"
	_cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cols.add_theme_constant_override(&"separation", 18)
	v.add_child(_cols)
	_apply_style()


## Binds the help to a scene ("valley", "inn", "dungeon") and the object that answers its keys (used to leave out
## keys the scene does not handle in this build).
func bind_scene(p_scene_id: StringName, p_scene: Object = null, p_slot: int = 0) -> Control:
	scene_id = p_scene_id
	_scene = p_scene
	player_slot = p_slot
	rebuild()
	return self


func set_text_scale(v: float) -> void:
	text_scale = v
	_apply_style()
	rebuild()


## F1: flips the player's wish to see the list. It shows only while nothing blocks it.
func toggle() -> bool:
	set_wanted(not _wanted)
	return _wanted


func set_wanted(on: bool) -> void:
	_wanted = on
	if on and _pad != _KeyCapT.pad_connected():
		rebuild()
	_sync()


func is_wanted() -> bool:
	return _wanted


## Dialogue, pause, a hub window, an interaction card or an activity window is up: the help steps aside and comes
## back when it closes (the player's wish is kept).
func set_blocked(on: bool) -> void:
	_blocked = on
	_sync()


func is_shown() -> bool:
	return visible


func row_count() -> int:
	return _row_count


func _sync() -> void:
	_syncing = true
	visible = _wanted and not _blocked
	_syncing = false


## A caller that writes `visible` directly (older scripts, capture tools) is taken as the player's wish, so the
## next sync does not undo it.
func _on_visibility_changed() -> void:
	if _syncing:
		return
	if visible:
		_wanted = true
		_blocked = false
	else:
		_wanted = false


func _apply_style() -> void:
	var hs := _Metrics.hud_text_scale(text_scale)
	add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {content = Vector4(24.0, 10.0, 24.0, 12.0)}))
	var lf: Font = _SkinLib.load_font(_Art.FONT_LABEL)
	var bf: Font = _SkinLib.load_font(_Art.FONT_BODY_ITALIC)
	if lf != null:
		_title.add_theme_font_override(&"font", lf)
	if bf != null:
		_hint.add_theme_font_override(&"font", bf)
	_title.add_theme_font_size_override(&"font_size", _Metrics.font(17.0, hs, _Metrics.FLOOR_BODY))
	_title.add_theme_color_override(&"font_color", _Art.accent("hud_iron"))
	_hint.add_theme_font_size_override(&"font_size", _Metrics.font(14.0, hs, _Metrics.FLOOR_LABEL))
	_hint.add_theme_color_override(&"font_color", _Art.palette("hud_iron")["muted"])
	_Art.outline_label(_title, 4)
	_Art.outline_label(_hint, 4)


## The rows for a scene. `scene` (optional) leaves out actions it has no handler for in this build.
static func entries_for(p_scene_id: StringName, scene: Object = null) -> Array:
	var rows: Array = []
	rows.append_array(ROWS_MOVE)
	match p_scene_id:
		&"inn":
			rows.append([[&"sit"], "Sit"])
			rows.append_array(ROWS_FIGHT)
			rows.append([[&"stance_cycle"], "Change stance"])
			rows.append([[&"cast_bolt"], "Cast (a touch up close)"])
			rows.append([[&"spell_slot_1", &"spell_slot_2", &"spell_slot_3"], "Flame, Tide, Storm"])
			rows.append([[&"interact"], "Talk, open, use"])
			rows.append([[&"steal"], "Lift a purse (crouched)"])
			rows.append([[&"rest_wait"], "Rest until evening"])
			rows.append([[&"open_journal", &"open_inventory", &"open_map"], "Journal, satchel, map"])
			rows.append([[&"quick_save"], "Quick save"])
			rows.append([[&"pause"], "Pause and settings"])
		&"dungeon":
			rows.append_array(ROWS_FIGHT)
			rows.append([[&"interact"], "Open, use"])
			rows.append([[&"pause"], "Pause and settings"])
		&"vault":
			# Lane scenes: the Sunken Vault's hero (first or third person; no fight in the vault yet): what it answers.
			rows.clear()
			rows.append_array(ROWS_MOVE)
			rows.append([[&"interact"], "Open, light, use"])
			rows.append([[&"pause"], "Pause and settings"])
		&"hamlet":
			# Lane scenes: a hamlet's lanes (talk, stations, the fair; the hub pages from the orchestrator).
			rows.append([[&"interact"], "Talk, use"])
			rows.append([[&"open_journal", &"open_inventory", &"open_map"], "Journal, satchel, map"])
			rows.append([[&"pause"], "Pause and settings"])
		_:
			rows.append_array(ROWS_FIGHT)
			rows.append([[&"weapon_slot_1", &"spell_slot_3"], "Quick bar, first to last"])
			rows.append([[&"swap_weapon", &"use_quick_item"], "Next weapon, eat or bind"])
			rows.append([[&"lock_on"], "Lock on"])
			rows.append([[&"cast_bolt"], "Cast (a touch up close)"])
			rows.append([[&"spell_radial"], "Next spell"])
			rows.append([[&"interact"], "Talk, open, use"])
			rows.append([[&"rest_wait"], "Wait, pass the time"])  # lane N time: ValleyRest
			rows.append([[&"build_mode"], "Build, with a mallet and a saw"])  # lane DG: ValleyWorks
			rows.append([[&"open_journal", &"open_inventory", &"open_map"], "Journal, satchel, map"])
			rows.append([[&"open_character"], "Character"])
			rows.append([[&"quick_save"], "Quick save"])
			rows.append([[&"pause"], "Pause and settings"])
	return rows


## Pad <-> keys, or new bindings: the list is drawn again for the device in use, within a frame.
func _process(_dt: float) -> void:
	if visible and _glyphs != _KeyCapT.glyph_stamp():
		rebuild()


func rebuild() -> void:
	_glyphs = _KeyCapT.glyph_stamp()
	_pad = _KeyCapT.pad_connected(player_slot)
	for c in _cols.get_children():
		_cols.remove_child(c)
		c.queue_free()
	var hs := _Metrics.hud_text_scale(text_scale)
	var help_caps := _KeyCapT.action_caps(&"toggle_help", _pad)
	_hint.text = ("%s hides this" % help_caps[0]) if not help_caps.is_empty() else ""
	var made: Array[Control] = []
	for row: Array in entries_for(scene_id, _scene):
		var r := _make_row(row[0] as Array, String(row[1]), hs)
		if r != null:
			made.append(r)
	_row_count = made.size()
	var per_col := int(ceil(float(made.size()) / 2.0))
	var col: VBoxContainer = null
	for i in made.size():
		if i % maxi(1, per_col) == 0:
			col = VBoxContainer.new()
			col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_theme_constant_override(&"separation", 1)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_cols.add_child(col)
		col.add_child(made[i])


func _make_row(actions: Array, words: String, hs: float) -> Control:
	# A row with several actions (W A S D, 5 6 7) shows one cap with their keys spaced, so every row has one cap.
	var keys := PackedStringArray()
	var movement := actions.size() == 4 and StringName(actions[0]) == &"move_forward"
	if movement and _pad:
		keys.append("L-Stick")
	else:
		for a: Variant in actions:
			var c := _KeyCapT.action_caps(StringName(a), _pad)
			if not c.is_empty() and not keys.has(c[0]):
				keys.append(c[0])
	if keys.is_empty():
		return null
	var cap_text := " ".join(keys)
	if keys.size() > 1:
		for k: String in keys:
			if k.begins_with("@") or k.length() > 3:
				cap_text = keys[0]       # mixed or long names: the first key stands for the row
				break
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	var cell := HBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.alignment = BoxContainer.ALIGNMENT_END
	cell.custom_minimum_size = Vector2(CAP_CELL_DU * hs, 0.0)
	row.add_child(cell)
	cell.add_child(_KeyCapT.new(cap_text, hs, CAP_FONT_DU))
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = words
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var f: Font = _SkinLib.load_font(_Art.FONT_BODY_SEMI)
	if f != null:
		lbl.add_theme_font_override(&"font", f)
	lbl.add_theme_font_size_override(&"font_size", _Metrics.font(ROW_FONT_DU, hs, _Metrics.FLOOR_BODY))
	lbl.add_theme_color_override(&"font_color", _Art.ink("hud_iron"))
	_Art.outline_label(lbl, 4)
	row.add_child(lbl)
	return row


## Lays the help out in its region of the canvas (top-right aligned in the right column).
func layout_in(canvas: Vector2) -> void:
	var r := _Layout.region(_Layout.HELP, canvas)
	custom_minimum_size = Vector2(r.size.x, 0.0)
	_Layout.place(self, _Layout.HELP, canvas, Vector2(1.0, 0.0), true)
