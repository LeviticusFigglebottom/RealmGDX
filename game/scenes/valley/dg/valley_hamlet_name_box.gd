class_name ValleyHamletNameBox
extends CanvasLayer
## Lane DG hamlet: a line to write the place's own name on, over the hearth's card (which stays open under it and keeps
## the hero's hands still). `chosen` carries the name, or "" when he thinks better of it.

signal chosen(name_text: String)

const LAYER := 40
var edit: LineEdit = null
var ok_button: Button = null


func setup(title: String, placeholder: String, ok_text: String, back_text: String, max_len: int) -> void:
	layer = LAYER
	name = "HamletNameBox"
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.theme = UiSkin.build_theme("neutral")
	panel.custom_minimum_size = Vector2(420.0, 0.0)
	centre.add_child(panel)
	var pad := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		pad.add_theme_constant_override(side, 18)
	panel.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	pad.add_child(col)
	var head := Label.new()
	head.text = title
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	edit = LineEdit.new()
	edit.name = "PlaceName"
	edit.placeholder_text = placeholder
	edit.max_length = max_len
	edit.text_submitted.connect(_done)
	col.add_child(edit)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	col.add_child(row)
	ok_button = Button.new()
	ok_button.text = ok_text
	ok_button.pressed.connect(_on_ok)
	row.add_child(ok_button)
	var back := Button.new()
	back.text = back_text
	back.pressed.connect(_done.bind(""))
	row.add_child(back)
	edit.grab_focus.call_deferred()


func _on_ok() -> void:
	_done(edit.text)


func _done(text: String) -> void:
	chosen.emit(text.strip_edges())
