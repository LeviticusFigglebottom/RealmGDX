extends "res://tests/qa/pt15/qa_line.gd"
## QA: the first notice of world 2, "old: 1 battles won": which node carries it, what its text is whole, and its neighbours.
func _run() -> void:
	p = PT.new(self, "first_notice")
	process_frame.connect(look_)
	if not await p.boot_clicks("", 2):
		quit(1)
		return
	for _i in 60:
		await p.idle(0.2)
	for t: Dictionary in p.toasts.slice(0, 6):
		print("[notice] toast: %s" % str(t))
	quit(0)


var had := {}


func look_() -> void:
	for c: Node in root.find_children("*", "", true, false):
		if not (c is Label or c is RichTextLabel):
			continue
		var t := String(c.get("text"))
		if t.contains("battles won") and not had.has(str(c.get_path()) + t):
			had[str(c.get_path()) + t] = true
			print("[notice] %s %s, visible %s, size %s: text %s" % [c.get_class(), str(c.get_path()), (c as Control).is_visible_in_tree(), str((c as Control).size), var_to_str(t)])
			for s: Node in c.get_parent().get_children():
				if s is Label or s is RichTextLabel:
					print("[notice]    beside it %s: %s" % [s.name, var_to_str(String(s.get("text")))])
