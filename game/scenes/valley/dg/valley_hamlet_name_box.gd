class_name ValleyHamletNameBox
extends CanvasLayer
## Lane DG hamlet: a line to write the place's own name on, over the hearth's card (which stays open under it and keeps
## the hero's hands still). `chosen` carries the name, or "" when he thinks better of it.

signal chosen(name_text: String)

const LAYER := 40
var edit: LineEdit = null
var ok_button: Button = null


func setup(title: String, placeholder: String, ok_text: String, back_text: String, max_len: int) -> void:
	var zzt := Time.get_ticks_usec()
	layer = LAYER
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:15")
	name = "HamletNameBox"
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:16")
	var centre := CenterContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:17")
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:18")
	add_child(centre)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:19")
	var panel := PanelContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:20")
	panel.theme = UiSkin.build_theme("neutral")
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:21")
	panel.custom_minimum_size = Vector2(420.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:22")
	centre.add_child(panel)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:23")
	var pad := MarginContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:24")
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		pad.add_theme_constant_override(side, 18)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:26")
	panel.add_child(pad)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:27")
	var col := VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:28")
	col.add_theme_constant_override(&"separation", 12)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:29")
	pad.add_child(col)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:30")
	var head := Label.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:31")
	head.text = title
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:32")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:33")
	col.add_child(head)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:34")
	edit = LineEdit.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:35")
	edit.name = "PlaceName"
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:36")
	edit.placeholder_text = placeholder
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:37")
	edit.max_length = max_len
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:38")
	edit.text_submitted.connect(_done)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:39")
	col.add_child(edit)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:40")
	var row := HBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:41")
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:42")
	row.add_theme_constant_override(&"separation", 16)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:43")
	col.add_child(row)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:44")
	ok_button = Button.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:45")
	ok_button.text = ok_text
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:46")
	ok_button.pressed.connect(_on_ok)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:47")
	row.add_child(ok_button)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:48")
	var back := Button.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:49")
	back.text = back_text
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:50")
	back.pressed.connect(_done.bind(""))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:51")
	row.add_child(back)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_name_box.gd setup:52")
	edit.grab_focus.call_deferred()


func _on_ok() -> void:
	var zzt := Time.get_ticks_usec()
	_done(edit.text)


func _done(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	chosen.emit(text.strip_edges())
