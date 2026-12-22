extends SceneTree
## The UI review lane's shared pieces: CardButton (a card that is one button), MoreBelow (a cut column says it goes on),
## PlainWords and LedgerPage.spoken (no shorthand, no noughts), ModalCard (an older modal shown on the shared card).
##   godot --headless --path game --script res://ui/tests/test_ui_review_kit.gd   (exit = failures)

const CardButton := preload("res://ui/kit/card_button.gd")
const MoreBelow := preload("res://ui/kit/more_below.gd")
const PlainWords := preload("res://ui/kit/plain_words.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const Art := preload("res://ui/kit/ui_art.gd")

var _failed := 0
var _passed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  %s: %s" % ["PASS" if cond else "FAIL", msg])


func _run() -> void:
	# K1: the card grows to hold its words, in a narrow and a wide column, and a press reaches it
	var host := Control.new()
	host.theme = Art.theme("menu_gilt")
	host.size = Vector2(300, 600)
	root.add_child(host)
	var hits := [0]
	var b := CardButton.build("Card", "A Land at War", ["Arrive in a country of many small realms that are seldom at peace, and have been for longer than anyone can say."],
		{"selected": true, "on_press": func() -> void: hits[0] += 1})
	host.add_child(b)
	b.size.x = 240
	for _i in 4:
		await process_frame
	var tall := b.custom_minimum_size.y
	b.size.x = 280
	b.pressed.emit()
	_ok(tall > 80.0 and b.find_child("Seal", true, false) != null and hits[0] == 1, "K1 a card grows with its words (%.0f du), wears the seal when chosen, and takes a press" % tall)

	# K2: more below shows only while there is more
	var sc := ScrollContainer.new()
	sc.size = Vector2(200, 100)
	host.add_child(sc)
	var tall_child := Control.new()
	tall_child.custom_minimum_size = Vector2(100, 400)
	sc.add_child(tall_child)
	var more := MoreBelow.attach(sc, Color.BLACK)
	for _i in 4:
		await process_frame
	var shown := more.visible
	sc.scroll_vertical = 1000
	for _i in 4:
		await process_frame
	_ok(shown and not more.visible, "K2 the fade stands while there is more below and goes at the end")

	# K3: plain words
	_ok(PlainWords.fact("0 Parries · 0 Ripostes") == "" and PlainWords.fact("Dur 64% · Edge 0.90") == "64% sound, Edge 0.90"
			and PlainWords.line("UNLIT & cold [ring]") == "unlit and cold" and PlainWords.line("12 cp") == "12 coin",
		"K3 shorthand becomes words and noughts are left out")
	_ok(LedgerPage.spoken(["0 pets · 2 boats", "Bounty owed: 0", "You carry 0 loads of goods", "Costs 40, leaving 80", "Carrying 10 of 40 kg"])
			== ["2 boats", "Costs 40, leaving 80", "Carrying 10 of 40 kg"], "K4 a ledger card does not list what there is none of")

	# K5: a modal on the shared card
	ModalCard.force = true
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var old := PanelContainer.new()
	layer.add_child(old)
	var picked: Array = []
	var left := [0]
	layer.visible = false
	ModalCard.present(layer, old, {"title": "The Still", "choices": [{"id": "a", "text": "Distil", "enabled": true}]},
		func(id: String) -> void: picked.append(id), func() -> void: left[0] += 1)
	var card := ModalCard.of(layer)
	var before: bool = card.visible
	layer.visible = true
	await process_frame
	(card.call(&"choice_button", "a") as Button).pressed.emit()
	var up: bool = card.visible
	layer.visible = false
	_ok(not before and up and not card.visible and not old.visible and picked == ["a"], "K5 the card is up only while its layer is, hands on the choice, and the old panel is not drawn")
	layer.visible = true
	(card.get(&"window") as Control).emit_signal(&"close_requested")
	_ok(left[0] == 1, "K6 Leave tells the system")
	ModalCard.force = false
	layer.queue_free()
	host.queue_free()
	await process_frame
	print("UI_REVIEW_KIT: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
