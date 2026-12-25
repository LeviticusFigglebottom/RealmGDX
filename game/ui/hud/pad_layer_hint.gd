extends CanvasLayer
## The pad layer card: while a layer modifier (LB, RB, View) is held a moment, a small card low in the middle of the
## screen lists that layer's buttons and what each does ("LB + A  Flame"), in the player's words from
## data/input/actions.json. Read from PadLayers (what the binder applied, so a remap shows); no player singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const _Art := preload("res://ui/kit/ui_art.gd")
const SKIN := "hud_iron"   # theme-lint: ok (the HUD art set's id, the same skin the controls help draws in)

var modifier: int = -1
var _panel: PanelContainer
var _title: Label
var _rows: VBoxContainer


func _init() -> void:
	name = "PadLayerHint"
	layer = 90
	visible = false
	_panel = PanelContainer.new()
	_panel.name = "Card"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -120.0
	_panel.add_theme_stylebox_override("panel", _Art.slice(SKIN + "/wash", {content = Vector4(18.0, 10.0, 18.0, 12.0)}))
	add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	_title = Label.new()
	_title.name = "Title"
	_title.add_theme_color_override("font_color", _Art.accent(SKIN))
	box.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_rows)


## Shows the card for a held modifier button.
func show_layer(mod: int) -> void:
	modifier = mod
	for c in _rows.get_children():
		c.queue_free()
	var mod_cap := String(_KeyCapT.PAD_BUTTONS.get(mod, "?"))
	_title.text = ScreenWords.w("hud.held", {"mod_cap": mod_cap})
	for row: Dictionary in PadLayers.layer_of(mod):
		var l := Label.new()
		l.text = "%s   %s" % [_KeyCapT.pad_token_text(String(row["base"])), String(row["label"])]
		l.add_theme_color_override("font_color", _Art.ink(SKIN))
		_rows.add_child(l)
	visible = true


## The lines the card shows now (tests).
func lines() -> PackedStringArray:
	var out := PackedStringArray()
	for c in _rows.get_children():
		if c is Label and not c.is_queued_for_deletion():
			out.append((c as Label).text)
	return out
