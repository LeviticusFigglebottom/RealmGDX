extends SceneTree
## What a boss's fight says is read whole (lead, the Warden's film: the tells ended in "..."): every line of every boss of
## boss_text.json, in the caption strip and in the action line the open country shows it in, at 16:9 (1080p and 720p are the
## same canvas), 16:10, 4:3 and 21:9, and at three text sizes.
##   CB1  a warning (what a blow is and what to do about it) stands whole, at once: on two lines, on more only where the
##        letters are bigger or the screen narrower than 16:9
##   CB2  no line of any boss is ever cut with dots
##   CB4  the action line below shows three of the longest of them one after the other, whole; planted: at three lines it does not
##   CB3  planted: the same warnings on one line, as it was, are cut
## godot --headless --path game --script res://world/dungeons/db/tests/test_boss_captions.gd

const CANVAS: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1440, 900), Vector2i(1200, 900), Vector2i(2100, 900)]
const SIZES: Array[float] = [1.0, 1.25, 1.5]

var _fails := 0


func _ok(good: bool, what: String) -> void:
	_fails += int(not good)
	print("  [%s] %s" % ["PASS" if good else "FAIL", what])


func _initialize() -> void:
	_run.call_deferred()


## The boss's card with the longest name he can have, in a place with a long name.
static func _card(id: String) -> Dictionary:
	var tx: Dictionary = (DbBossBook.text().get("bosses", {}) as Dictionary).get(id, {})
	var nm := String(tx.get("title", "the {body} of {place}")).replace("{body}", "revenant soldier").replace("{place}", "the Drowned Stair")
	var given := nm
	if not (tx.get("names", []) as Array).is_empty():
		var by_length := func(a: String, b: String) -> bool: return a.length() > b.length()
		var names := (tx.names as Array).duplicate()
		names.sort_custom(by_length)
		given = String(names[0])
		var ep: Array = (tx.get("epithets", [""]) as Array).duplicate()
		ep.sort_custom(by_length)
		nm = ("%s %s" % [given, String(ep[0]) if not ep.is_empty() else ""]).strip_edges()
	return {id = id, def = DbBossBook.def_of(id), tx = tx, name = nm, given = given, body = "revenant soldier", place = "the Drowned Stair", near = "Aldermere"}


static func _all(v: Variant, path: String, out: Array[String]) -> void:
	if v is Dictionary:
		for k: String in v:
			if k not in ["sound", "visual", "what", "names", "epithets", "title"]:
				_all(v[k], path + "/" + k if path != "" else k, out)
	elif v is Array:
		for i in (v as Array).size():
			_all(v[i], "%s/%d" % [path, i], out)
	elif v is String and v != "":
		out.append(path)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var cards := {}
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		cards[String(b.id)] = _card(String(b.id))
	var reads: Array = [""] + ((DbBossBook.text().get("generic", {}) as Dictionary).get("reads", {}) as Dictionary).keys()
	reads.erase("turned")
	for canvas: Vector2i in CANVAS:
		var vp := SubViewport.new()
		vp.size = canvas
		root.add_child(vp)
		for size: float in SIZES:
			var strip := CaptionStrip.new()
			vp.add_child(strip)
			strip.text_scale = size
			strip.call(&"_refresh_theme")
			strip.call(&"_layout")
			var font: Font = strip._line_lbl.get_theme_font(&"font")
			var fs: int = strip._line_lbl.get_theme_font_size(&"font_size")
			var room := float(strip.call(&"_line_room")) - 4.0
			var most := CaptionStrip.lines_for(room, size)
			if size == 1.0 and canvas.x * 9 >= canvas.y * 16:
				_ok(most == 2, "CB1 %dx%d: two lines at the ordinary size" % [canvas.x, canvas.y])
			var warns := 0
			var split: Array[String] = []
			var cut: Array[String] = []
			var one := 0
			var lines := 0
			for id: String in cards:
				var c: Dictionary = cards[id]
				for blow: String in (c.tx as Dictionary).get("tells", {}):
					for read: String in reads:
						for answer: bool in [false, true]:
							var t := DbBossBook.told(c, blow, read) + ((" " + DbBossBook.line(c, "answer/" + blow)) if answer else "")
							warns += 1
							# (with his answer known it is three sentences: the first page must hold what to do and what he does)
							var pages := CaptionStrip.split_to_fit(t.strip_edges(), font, fs, room, most)
							if pages[0].length() < DbBossBook.told(c, blow, read).length() or "…" in "".join(pages):
								split.append("%s %s/%s %d px" % [id, blow, read, int(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)])
							one += int(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room)
				var paths: Array[String] = []
				_all(c.tx, "", paths)
				for p: String in paths:
					lines += 1
					if "…" in "".join(CaptionStrip.split_to_fit(DbBossBook.line(c, p, {"cost": "240", "more": "1200"}), font, fs, room, most)):
						cut.append("%s %s" % [id, p])
			_ok(split.is_empty() and warns > 100, "CB1 %dx%d, text %.2f: %d warnings, room %d px, not whole %d %s" % [canvas.x, canvas.y, size, warns, int(room), split.size(), str(split.slice(0, 6))])
			_ok(cut.is_empty(), "CB2 %dx%d, text %.2f: %d lines, cut %d %s" % [canvas.x, canvas.y, size, lines, cut.size(), str(cut.slice(0, 6))])
			if size == 1.0:
				_ok(one > warns / 10, "CB3 planted, one line only: %d of %d would be cut" % [one, warns])
				# what is really on the strip
				var c0: Dictionary = cards["vault_warden"]
				strip.push_caption(&"warden_line", DbBossBook.told(c0, "great_sweep", "dodge"), SoundBank.BUS_SFX)
				await process_frame
				var lbl: Label = strip._line_lbl
				_ok(lbl.text.ends_with("behind him.") and lbl.get_line_count() <= most and lbl.get_visible_line_count() == lbl.get_line_count() and lbl.size.x <= room + 6.0,
					"CB1 drawn: \"%s\" on %d lines, %d px wide" % [lbl.text, lbl.get_line_count(), int(lbl.size.x)])
			strip.queue_free()
		vp.queue_free()
	# CB5: the same rule of words for every lord
	var off: Array[String] = []
	var blows := 0
	for id: String in cards:
		for blow: String in (cards[id].tx as Dictionary).get("tells", {}):
			for read: String in reads:
				blows += 1
				var n := Always.new()
				n.card = cards[id]
				var a := n._words_for(blow, read, 0)
				var b := n._words_for(blow, read, 0)
				var c3 := n._words_for(blow, read, 0)
				n._hurt_run[blow] = 2
				var d := n._words_for(blow, read, 0)
				n._hurt_run[blow] = 0
				var e := n._words_for(blow, read, 0)
				n.always = true
				var f := n._words_for(blow, read, 0)
				if a != DbBossBook.told(cards[id], blow, read) or b == "" or b.length() > 32 or b.count(".") > 1 or c3 != "" or d != a or e != "" or f != a:
					off.append("%s %s/%s: %s" % [id, blow, read, str([a, b, c3, d, e])])
				n.free()
	_ok(off.is_empty() and blows > 100, "CB5 %d blows: in full, in short, then nothing until it has hurt twice running; always when asked for: %d otherwise %s" % [blows, off.size(), str(off.slice(0, 4))])
	var told: Array[String] = []
	for id: String in cards:
		for blow: String in (cards[id].tx as Dictionary).get("tells", {}):
			told.append(DbBossBook.told(cards[id], blow, "dodge") + " " + DbBossBook.line(cards[id], "answer/" + blow))
	told.sort_custom(func(x: String, y: String) -> bool: return x.length() > y.length())
	var hud := ValleyHUD.new()
	root.add_child(hud)
	await process_frame
	var tl: Label = hud._status_toast_lbl
	for size: float in SIZES:
		tl.add_theme_font_size_override(&"font_size", int(17.0 * size))
		tl.text = ""
		for i in 3:
			hud.show_toast(told[i])
		await process_frame
		await process_frame
		_ok(tl.get_visible_line_count() == tl.get_line_count() and tl.get_line_count() >= 3, "CB4 action line, text %.2f: %d of %d lines seen" % [size, tl.get_visible_line_count(), tl.get_line_count()])
	tl.max_lines_visible = 3
	await process_frame
	_ok(tl.get_visible_line_count() < tl.get_line_count(), "CB4 planted, three lines: %d of %d" % [tl.get_visible_line_count(), tl.get_line_count()])
	print("BOSS CAPTIONS: %d failed" % _fails)
	quit(_fails)


class Always extends DbBossLive:
	var always := false

	func _names_answers(_slot: int) -> bool:
		return false

	func _always_told(_slot: int) -> bool:
		return always
