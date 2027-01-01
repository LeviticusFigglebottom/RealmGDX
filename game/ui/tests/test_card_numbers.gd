extends SceneTree
## The card every station asks its question on takes the keys 1 to 9, as a talk does, and its rows show them.
##   CN11  every open row begins with its place in the list; a shut one has its mark and no number, and the rows below keep theirs
##   CN12  the key takes that very row, the one with a crime on it too; a shut row's key and a number past the end take nothing
##   CN13  no number reaches the game behind an open card; with the card away it does
##   CN14  the rows filled anew in place keep their numbers
##   CN15  PLANTED FAULT: a card deaf to the numbers is seen
##   godot --headless --path game --script res://ui/tests/test_card_numbers.gd   (exit = failures)

const InteractionCard := preload("res://ui/interaction_card.gd")

var _fails := 0
var _n := 0
var took: Array[String] = []


## Stands for the game behind the card: it counts the number keys that come through.
class Behind extends Node:
	var heard := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.is_pressed():
			heard += 1


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, more: Variant = "") -> void:
	_n += 1
	_fails += int(not good)
	print("  [%s] [%s] %s  [%s]" % ["PASS" if good else "FAIL", id, what, more])


func _press(number: int) -> Array[String]:
	took.clear()
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = (KEY_0 + number) as Key
		k.keycode = (KEY_0 + number) as Key
		k.pressed = down
		root.push_input(k)
		await process_frame
	return took.duplicate()


func _rows(card: Control) -> Array:
	return range(4).map(func(i: int) -> String: return (card.call(&"choice_button_at", i) as Button).text)


func _run() -> void:
	PlayerController._ensure_actions()
	var behind := Behind.new()
	root.add_child(behind)
	var card := InteractionCard.new()
	root.add_child(card)
	card.choice_selected.connect(func(id: String) -> void: took.append(id))
	var spec := {"title": "The kettle", "body": "It is warm.", "show_hints": true, "choices": [
		{"id": "ale", "text": "Order ale"}, {"id": "stew", "text": "Eat stew", "enabled": false, "hint": "Your purse is empty"},
		{"id": "round", "text": "Buy a round"}, {"id": "steal", "text": "Lift the spoon", "harm": true}]}
	card.configure_card(spec)
	card.open()
	for i in 4:
		await process_frame
	var rows := _rows(card)
	_ok("CN11", rows == ["1. Order ale", InteractionCard.SHUT_MARK + "Eat stew", "3. Buy a round", "4. Lift the spoon"], "each open row shows its number, a shut one its mark", rows)
	var first := await _press(1)
	var third := await _press(3)
	var crime := await _press(4)
	_ok("CN12", first == ["ale"] and third == ["round"] and crime == ["steal"], "the key takes its own row, once", [first, third, crime])
	var shut := await _press(2)
	var past := await _press(7)
	_ok("CN12", shut.is_empty() and past.is_empty(), "a shut row and a number past the end take nothing", [shut, past])
	_ok("CN13", behind.heard == 0, "nothing of it reaches the game behind the card", behind.heard)
	spec["choices"][1]["enabled"] = true
	card.configure_card(spec)
	await process_frame
	var opened := await _press(2)
	_ok("CN14", _rows(card)[1] == "2. Eat stew" and opened == ["stew"], "a row that opens has its number", [_rows(card), opened])
	InteractionCard.planted_mute = true
	var deaf := await _press(1)
	InteractionCard.planted_mute = false
	_ok("CN15", deaf.is_empty() and behind.heard == 1, "PLANTED FAULT: deaf to the numbers, the key goes through to the game", [deaf, behind.heard])
	card.close()
	var away := await _press(1)
	_ok("CN13", away.is_empty() and behind.heard == 2, "with the card away the number is the game's again", [away, behind.heard])
	card.queue_free()
	behind.queue_free()
	await process_frame
	print("CARD NUMBERS: %d passed, %d failed" % [_n - _fails, _fails])
	quit(_fails)
