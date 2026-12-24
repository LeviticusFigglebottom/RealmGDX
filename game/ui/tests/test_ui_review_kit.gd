extends SceneTree
## The UI review lane's shared pieces: CardButton (a card that is one button), MoreBelow (a cut column says it goes on),
## PlainWords and LedgerPage.spoken (no shorthand, no noughts), ModalCard (an older modal shown on the shared card).
##   godot --headless --path game --script res://ui/tests/test_ui_review_kit.gd   (exit = failures)

const CardButton := preload("res://ui/kit/card_button.gd")
const MoreBelow := preload("res://ui/kit/more_below.gd")
const PlainWords := preload("res://ui/kit/plain_words.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const WhoMay := preload("res://ui/ledger/who_may.gd")
const Plates := preload("res://ui/codex/codex_plates.gd")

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
			and PlainWords.line("UNLIT & cold [ring]") == "unlit and cold" and PlainWords.line("12 cp") == "12 coppers",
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

	# K7: the ledger offers a newcomer only what a newcomer may do, and says who may do the rest and how to get there
	var m := UiPanelModel.new(0, UiPanelModel.shared_strings())
	var mint := {"id": "x", "title": "Royal Mint", "lines": [], "action_details": [{"op": "mint_strike_coinage", "label": "Strike Coinage"}, {"op": "cambist_exchange", "label": "Exchange Currency"}]}
	var new_here := WhoMay.offer(m, mint, {})
	var crowned := WhoMay.offer(m, mint, {"crown": true})
	var ops := func(c: Dictionary) -> Array: return (c["action_details"] as Array).map(func(d: Dictionary) -> String: return d["op"])
	_ok(ops.call(new_here) == ["cambist_exchange"] and not bool(new_here["closed"]) and String(new_here["lines"][0]).contains("Strike Coinage") and String(new_here["lines"][0]).contains("crown")
		and (ops.call(crowned) as Array).size() == 2 and (crowned["lines"] as Array).is_empty(), "K7 striking coin is the crown's: %s" % str(new_here["lines"]))
	var only_crown := WhoMay.offer(m, {"title": "Dynasties", "lines": [], "action_details": [{"op": "dynasty_hold_coronation", "label": "Hold Coronation"}]}, {"guild": true})
	_ok(bool(only_crown["closed"]), "K8 a house with nothing open to them is counted closed")
	var none := func(_p: StringName) -> Object: return null
	_ok(WhoMay.met(&"journal", {}, none) and not WhoMay.met(&"institutions", {}, none) and WhoMay.met(&"artisans", {"guild": true}, none), "K9 a newcomer's index starts short; a guild opens the workshops")

	# K10: two towns of one name are told apart, and only in the Chronicle's own text
	ChronicleFormat.twin_town = ["Belorgard", "Far Belorgard"]
	_ok(ChronicleFormat.format_why_prose("CARAVAN a caravan of Galormar bound for Belorgard is held up").contains("Far Belorgard")
		and ChronicleFormat.tell_twin("Far Belorgard") == "Far Belorgard", "K10 the other Belorgard is the far one")
	ChronicleFormat.twin_town = []
	var home := ChronicleFormat.format_why_prose("DELAY a caravan of Galormar bound for Galormar is held up near Galormar by the weather: 2 days late")
	_ok(home == "A caravan on its way home to Galormar is held up within sight of it by the weather: 2 days late", "K10 a caravan going home says so (%s)" % home)

	# K11: every woodcut the map names is there, and the pages that have one of their own find it
	var map: Dictionary = DataRoot.load_json(Plates.DATA_REL)
	var lost: Array = []
	for group: String in ["alias", "kind"]:
		for k: String in map[group]:
			if not FileAccess.file_exists("%s%s.plate" % [Plates.DIR, map[group][k]]):
				lost.append(map[group][k])
	_ok(lost.is_empty() and Plates.plate_name("arch:academy", "structure") == "arch_academy" and Plates.plate_name("biome:fen", "biome") == "biome_fen", "K11 no page names a woodcut that is not there %s" % str(lost))

	# K12: strips that draw at one place speak one at a time, and a spoken line is not cut off by a creak
	var one := CaptionStrip.new()
	var two := CaptionStrip.new()
	root.add_child(one)
	root.add_child(two)
	one.push_caption(&"creak", "A door creaks", SoundBank.BUS_SFX, "Vault")
	two.push_caption(&"step", "You step up to the still", SoundBank.BUS_SFX, "Vault")
	_ok(one._active_captions.is_empty() and two._active_captions.size() == 1, "K12 the newer strip takes the floor")
	one.push_caption(&"line", "Halt there.", SoundBank.BUS_VOICE, "Guard", true)
	two.push_caption(&"creak", "A door creaks", SoundBank.BUS_SFX, "Vault")
	_ok(one._active_captions.size() == 1 and two._active_captions.is_empty(), "K12 a spoken line keeps it")
	one.queue_free()
	two.queue_free()
	layer.queue_free()
	host.queue_free()
	await process_frame
	print("UI_REVIEW_KIT: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
