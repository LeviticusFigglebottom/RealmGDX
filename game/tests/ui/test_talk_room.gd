extends SceneTree
## The talk panel gives its room to the rows (owner, 30 December: rows out of sight in a half empty box).
##   TR1  what all fits stands whole and the box is no higher than it needs
##   TR2  a longer list is shown for as many whole rows as the box has room for, the first time it opens and afterwards
##   PLANT (inside): the head measured as it stood before: a row or more of the box stays empty
##   godot --headless --path game --script res://tests/ui/test_talk_room.gd

const U := preload("res://people/tests/t_util.gd")
const Panel_ := preload("res://dialogue/ui/dialogue_panel.gd")
const LINES := [{"text": "Good day."}, {"text": "They change the coins when Edda of Loriwick's likeness gets old. That's how we get our news."},
	{"text": "You have an honest face. Can you ask a man for money without starting a fight?"}]


func _initialize() -> void:
	_run.call_deferred()


## [free height below the rows, height of the next row that is out of sight (0: none)]
func _room(p: DialoguePanel) -> Array:
	var body: float = p._text_scroll.size.y
	var seen: float = p._choice_scroll.size.y
	if not p._more.visible:
		return [body - maxf(p._choices.get_minimum_size().y, float(p._text.get_content_height()) + 2.0), 0.0]
	var next := 0.0
	for b: Button in p.choice_buttons():
		if b.position.y >= seen - 1.0:
			next = b.size.y
			break
	return [body - seen - p._more.size.y - 4.0, next]


func _run() -> void:
	var u: RefCounted = U.new("talk_room")
	var sv := SubViewport.new()
	sv.size = Vector2i(1600, 900)
	root.add_child(sv)
	for planted: bool in [false, true]:
		Panel_.planted_old_head = planted
		var wasted := 0
		for n: int in [3, 6, 13, 22]:
			var p: DialoguePanel = Panel_.new()
			p.set("sits_low", true)
			sv.add_child(p)
			await process_frame
			var menu: Array = []
			for i in n:
				menu.append({"id": "x%d" % i, "label": "What do they say of Katla of Caeludor, and is any of it true?" if i % 3 == 0 else "Heard any rumours?"})
			p.show_response({"npc": 5, "speaker": "Marta Quillfeather", "lines": LINES, "menu": menu})
			for _i in 10:
				await process_frame
			for again: bool in [false, true]:
				if again:
					p.call(&"_fit")
					for _i in 4:
						await process_frame
				var r := _room(p)
				var full := float(r[0]) <= maxf(3.0, float(r[1]) + 3.0)
				wasted += int(not full)
				if not planted:
					u.check(full, "TR%d %d rows, %s: no empty room" % [1 if r[1] == 0.0 else 2, n, "fitted again" if again else "as it opens"], [r, p._root.size])
			p.queue_free()
			await process_frame
		if planted:
			u.check(wasted > 0, "PLANT the head as it stood before: the box stays empty in part", wasted)
	Panel_.planted_old_head = false
	quit(u.finish())
