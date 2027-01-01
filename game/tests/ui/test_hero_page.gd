extends SceneTree
## Interface, the Character page's first leaf for four kinds of life, off one list of holdings: what matters most first, the rest folded.
##   HP1  a newcomer's purse alone: one line, nothing to unfold
##   HP2  thirty holdings: five stand there, the crown and the purse among them, in the order of their kinds; all thirty under seven words when unfolded
##   HP3  a place of his that is chosen asks for the map at that place, by the button's own press
##   HP4  a line that only counts noughts is not said; one with a number in it is
## Run: godot --headless --path game --script res://tests/ui/test_hero_page.gd

const HeroPageModel := preload("res://ui/models/hero_page_model.gd")
const Page := preload("res://ui/screens_m7/character_screen.gd")
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	fails += 0 if ok else 1
	print("%s %s" % ["PASS" if ok else "FAIL", what])


func _rows(n: int, weight: int, site := 0) -> Array:
	return range(n).map(func(i: int) -> Dictionary: return HeroPageModel._row("thing %d of weight %d" % [i, weight], "", weight, site))


func _group(id: String, rows: Array) -> Dictionary:
	return {"id": id, "title": id, "rows": rows}


func _run() -> void:
	var scr: CharacterScreen = Page.new()
	root.add_child(scr)
	await process_frame
	var box: VBoxContainer = scr.get("_you_box")
	var texts := func() -> Array:
		return box.find_children("*", "", true, false).filter(func(x: Node) -> bool: return (x is Label or x is Button)).map(func(x: Node) -> String: return String(x.get("text")))
	scr.call(&"_render_yours", [_group("money", _rows(1, 95))])
	_ok((texts.call() as Array).size() == 2 and box.find_child("AllYours", true, false) == null, "HP1 a purse alone is one line: %s" % [texts.call()])
	_wipe(box)

	var many := [_group("houses", _rows(20, 50, 7)), _group("land", _rows(1, 100)), _group("trade", _rows(3, 65)), _group("horses", _rows(3, 60)), _group("men", _rows(1, 75)), _group("arms", _rows(1, 30)), _group("money", _rows(1, 95))]
	var top := HeroPageModel.first_of(many)
	var w := top.map(func(r: Dictionary) -> int: return int(r["weight"]))
	scr.call(&"_render_yours", many)
	var folded := (texts.call() as Array).size()
	_wipe(box)
	scr.set("_all_yours", true)
	scr.call(&"_render_yours", many)
	var all := (texts.call() as Array).size()
	_ok(HeroPageModel.count_of(many) == 30 and w == [100, 65, 65, 75, 95] and folded == 1 + 5 + 1 and all == 1 + 7 + 30 + 1, "HP2 thirty things: %s first, %d lines folded, %d unfolded" % [w, folded, all])

	var asked: Array = []
	scr.place_asked.connect(func(s: int, site: int) -> void: asked.append([s, site]))
	var b := box.find_children("*", "Button", true, false)[0] as Button
	b.pressed.emit()
	_ok(asked == [[0, 7]] and b.tooltip_text != "", "HP3 a house shows itself on the map: %s" % [asked])
	_ok(not Page._says_something("Standing +0") and Page._says_something("Standing +10") and Page._says_something("You are hungry.") and Page._says_something("Level 20 of a limit of 60"), "HP4 no line of noughts")
	print("HERO PAGE: %d failed" % fails)
	quit(mini(fails, 1))


func _wipe(box: Node) -> void:
	for c: Node in box.get_children():
		box.remove_child(c)
		c.free()
