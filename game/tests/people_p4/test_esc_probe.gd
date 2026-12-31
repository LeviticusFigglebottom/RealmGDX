extends "res://tests/people_p4/test_talk_scenes.gd"
func _escape(vp: Viewport) -> void:
	var v: LivingValley = null
	for n: Node in root.find_children("*", "", true, false):
		if n is LivingValley:
			v = n
	var t := ValleyTalk.of(v) if v != null else null
	if t != null:
		print("DBG before open %s vis %s modal %s asking %s key %s after %s last %s" % [t.is_open(), t.panel.visible, v._is_any_modal_open(), ValleyOrientation.is_asking(v), t.talking_key, t.last_response.has("after"), t.last_response.get("scene", "-")])
	for n: Node in root.find_children("*", "", true, false):
		if n.get_script() != null and (n.has_method(&"_input") or n.has_method(&"_shortcut_input") or n.has_method(&"_unhandled_input") or n.has_method(&"_unhandled_key_input")) and (not (n is CanvasItem) or (n as CanvasItem).is_visible_in_tree()):
			print("DBG hears %s %s input %s unhandled %s" % [root.get_path_to(n), (n.get_script() as Script).resource_path, n.is_processing_input(), n.is_processing_unhandled_input()])
	print("DBG focus ", root.gui_get_focus_owner(), " vp ", vp)
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	vp.push_input(e, true)
	if t != null:
		print("DBG pushed handled %s open %s vis %s menu %s" % [vp.is_input_handled(), t.is_open(), t.panel.visible, _ids(t.last_response)])
	for i in 60:
		await process_frame
		if t != null and (i < 6 or i == 59):
			print("DBG f%d open %s vis %s lines %s menu %s" % [i, t.is_open(), t.panel.visible, _said(t.last_response), _ids(t.last_response)])
	if t != null:
		quit(0)
