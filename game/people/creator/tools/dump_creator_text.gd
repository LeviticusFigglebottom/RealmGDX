extends SceneTree
## Reads the creator's four pages as a player would: every visible label and button text, in order, per page, at a
## given window size, with the real lifepath / discipline data, for three contrasting characters. Flags text that
## does not fit (a one-line label or button wider than its box, a control running past the window's right edge)
## and text that reads like a key (snake_case, dotted ids).
##   godot --headless --path game --script res://people/creator/tools/dump_creator_text.gd -- [res=1920x1080]

const CHARS := [
	{"name": "Maud Fenwick", "preset": "wayfarer", "path": ["raised.market_town", "youth.poacher", "became.hunter", "drive.debt"], "disc": "bow"},
	{"name": "Osric Hale", "preset": "elder", "path": ["raised.cloister", "youth.scribe", "became.hedge_witch", "drive.vow"], "disc": "staff"},
	{"name": "Brannoc Vey", "preset": "drover", "path": ["raised.farmstead", "youth.drover", "became.sellsword", "drive.rival"], "disc": "hybrid"},
]

var _res := Vector2i(1920, 1080)
var _issues := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("res="):
			var p := a.substr(4).split("x")
			_res = Vector2i(int(p[0]), int(p[1]))
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = _res
	var host := Control.new()
	host.size = Vector2(_res)
	root.add_child(host)
	var cc := CharacterCreator.new()
	host.add_child(cc)
	await _frames(3)
	for ch: Dictionary in CHARS:
		cc.open(7, [String(ch.name)])
		cc.apply_preset(String(ch.preset))
		cc.set_page("lifepath")
		var ids := CreatorRules.stage_ids()
		for i in ids.size():
			cc.choose_option(ids[i], String(ch.path[i]), false)
		cc.choose_discipline(String(ch.disc))
		cc.set_character_name(String(ch.name))
		print("\n######## %s (%s, %s) at %dx%d" % [ch.name, ch.preset, ch.disc, _res.x, _res.y])
		for pg: String in CharacterCreator.PAGES:
			var stages := [0] if pg != "lifepath" else [0, 1, 2, 3]
			for st: int in stages:
				cc.set_page(pg)
				if pg == "lifepath":
					cc.set_stage(st)
				await _frames(4)
				print("\n=== page %s%s" % [pg, (" stage %d" % st) if pg == "lifepath" else ""])
				_dump(cc.window, cc)
	print("\nDUMP_CREATOR_TEXT issues=%d" % _issues)
	quit(0)


func _dump(n: Node, cc: Control) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	var t := ""
	if n is Label:
		t = (n as Label).text
	elif n is Button:
		t = (n as Button).text
	elif n is LineEdit:
		t = "[edit] " + (n as LineEdit).text
	if t.strip_edges() != "":
		var c := n as Control
		var r := c.get_global_rect()
		var flags: Array[String] = []
		var one_line := n is Button or (n is Label and (n as Label).autowrap_mode == TextServer.AUTOWRAP_OFF)
		if one_line and c.get_combined_minimum_size().x > c.size.x + 1.0 and not (n is Label and (n as Label).clip_text):
			flags.append("WIDER_THAN_BOX")
		if n is Label and (n as Label).clip_text:
			var f := c.get_theme_font(&"font")
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size(&"font_size")).x
			if w > c.size.x:
				flags.append("CLIPPED(%d>%d)" % [int(w), int(c.size.x)])
		if r.end.x > _res.x + 1 or r.position.x < -1:
			flags.append("OFF_WINDOW")
		var re := RegEx.create_from_string("\\b[a-z]+_[a-z_]+\\b|\\b[a-z]+\\.[a-z_]+\\b")
		if re.search(t) != null:
			flags.append("KEYLIKE")
		if not flags.is_empty():
			_issues += 1
		print("  %s%s  [%s %dx%d @%d,%d]" % [t.replace("\n", " / "), ("   <<" + ",".join(flags)) if not flags.is_empty() else "", n.get_class(), int(r.size.x), int(r.size.y), int(r.position.x), int(r.position.y)])
	for k in n.get_children():
		_dump(k, cc)
