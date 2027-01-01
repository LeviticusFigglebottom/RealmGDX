extends SceneTree
## The talk box after a farewell: a talk ends with words and no rows, the box shuts, and he speaks to the next one. That box is as high
## as it is for the first talk of all, and stands inside the screen. (1 January, found by the mouse test at the largest letters: rows
## never laid out counted their lines at no width, one letter each, and the box stood two to four screens high, its rows out of reach.)
##   AF1  three canvases, three sizes of letters, a long first row and a short one: the second talk's box is the first one's
##   AF2  PLANTED (DialoguePanel.planted_unlaid_rows): as it was, higher than the screen
##   AF3  Orin's first page as PEOPLE saw it on the screen (five rows, two of them three lines long): all of it stands, no "more below",
##        whether the box is new, or its head was laid out narrow a moment before
##   AF4  PLANTED (planted_old_head): the head as it was last laid out takes the rows' room, or leaves it empty
##   godot --headless --path game --script res://tests/ui/test_talk_after_a_farewell.gd

const U := preload("res://people/tests/t_util.gd")
const Panel_ := preload("res://dialogue/ui/dialogue_panel.gd")
const LINES := [{"text": "Good day."}, {"text": "They change the coins when Edda of Loriwick's likeness gets old. That's how we get our news."}]
const LONG := "What do they say of Katla of Caeludor, and is any of it true?"
const SHORT := "Heard any rumours?"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _menu(long_first: bool) -> Array:
	var out: Array = []
	for i in 16:
		out.append({"id": "x%d" % i, "label": LONG if (i % 3 == 0) == long_first else SHORT})
	return out


## [the box's height in the first talk, in the talk after the farewell, the screen's]
func _two_talks(canvas: Vector2i, letters: float, long_first: bool) -> Array:
	var sv := SubViewport.new()
	sv.size = canvas
	root.add_child(sv)
	var p: DialoguePanel = Panel_.new()
	p.set("sits_low", true)
	p.text_scale = letters
	sv.add_child(p)
	await _frames(1)
	var said := {"npc": 5, "speaker": "Marta Quillfeather", "lines": LINES, "menu": _menu(long_first)}
	p.show_response(said)
	await _frames(10)
	var first: float = p._root.size.y
	p.show_response({"npc": 5, "speaker": "Marta Quillfeather", "lines": [{"text": "Go well."}], "menu": [], "closed": true})
	await _frames(5)
	p.close()
	await _frames(5)
	p.show_response(said)
	await _frames(10)
	var second: float = p._root.size.y
	sv.queue_free()
	await _frames(2)
	return [first, second, float(canvas.y)]


## [is there "more below", the height the list has, the height its rows need, the box's]
func _orin(canvas: Vector2i, narrow: bool) -> Array:
	var sv := SubViewport.new()
	sv.size = canvas
	root.add_child(sv)
	var p: DialoguePanel = Panel_.new()
	p.set("sits_low", true)
	sv.add_child(p)
	await _frames(1)
	if narrow:
		p.show_response({"npc": 7, "speaker": "Mastersmith Orin Hartley", "lines": [{"text": "Aye?"}], "menu": []})
		await _frames(5)
	p.show_response({"npc": 7, "speaker": "Mastersmith Orin Hartley", "lines": [{"text": "I'd serve you round the back, if I had a back."},
		{"text": "Not a day ago you walked off with my purse bold as brass. Sleep light, friend. I don't sleep at all anymore."}],
		"menu": [{"id": "a", "label": "You wanted something of me."}, {"id": "b", "label": "Pay him to forget what you took from him (59 coppers) [even: it's a good deal of money]"},
			{"id": "c", "label": "Make him afraid to speak of what you took from him [even: he isn't easily frightened]"}, {"id": "d", "label": "I have some questions."}, {"id": "e", "label": "Goodbye."}]})
	await _frames(10)
	var out := [p._more.visible, p._choice_scroll.size.y, p._choices.get_minimum_size().y, p._root.size.y]
	sv.queue_free()
	await _frames(2)
	return out


func _run() -> void:
	var u: RefCounted = U.new("talk_after_a_farewell")
	for canvas: Vector2i in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(914, 514)]:
		for letters: float in [1.0, 1.3, 1.75]:
			for long_first: bool in [true, false]:
				var r := await _two_talks(canvas, letters, long_first)
				u.check(absf(float(r[0]) - float(r[1])) <= 2.0 and float(r[1]) < float(r[2]), "AF1 %s, letters %.2f, %s row first: the second talk's box is the first one's" % [canvas, letters, "a long" if long_first else "a short"], r)
	Panel_.planted_unlaid_rows = true
	var was := await _two_talks(Vector2i(1600, 900), 1.0, true)
	Panel_.planted_unlaid_rows = false
	for canvas: Vector2i in [Vector2i(1920, 1080), Vector2i(1600, 900)]:
		for narrow: bool in [false, true]:
			var o := await _orin(canvas, narrow)
			u.check(not bool(o[0]) and absf(float(o[1]) - float(o[2])) <= 2.0, "AF3 %s, %s: every row stands, and the list is as high as its rows" % [canvas, "a narrow head before" if narrow else "a new box"], o)
	Panel_.planted_old_head = true
	var old := await _orin(Vector2i(1600, 900), true)
	Panel_.planted_old_head = false
	u.check(bool(old[0]) or absf(float(old[1]) - float(old[2])) > 2.0, "AF4 PLANTED, the head as it was last laid out: a row is out of sight or the box stands half empty", old)
	u.check(float(was[1]) > float(was[2]), "AF2 PLANTED, as it was: the box is higher than the screen", was)
	quit(u.finish())
