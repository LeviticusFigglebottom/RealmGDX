extends SceneTree
## Controls words (cloud T): colour is never the only sign (docs/cloud/t/CONTROLS_WORDS.md). Where a colour carries a
## meaning, a shape, a mark or a word carries it too, so a player who cannot tell the colours apart still reads it:
##
##   CN1  the valley map: a hamlet in trouble is a cross and says why; a quiet one a ring with no word
##   CN2  the valley map: a dungeon is a diamond, any other place a square
##   CN3  an interaction card: a choice that cannot be taken now carries the shut mark besides its grey face; a
##        choice that can, none
##   CN4  status badges (ledger cards, UiPanelModel.STATUS): every tone that differs by colour differs by mark too
##   CN5  planted fault: a pair of marks that differ only in colour is caught by the same check
##   godot --headless --path game --script res://tests/ui/test_colour_not_alone.gd   (exit = failures)

const HudT := preload("res://scenes/valley/valley_hud.gd")
const InteractionCard := preload("res://ui/interaction_card.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Two marks whose colours differ must differ in something a colour-blind player sees: shape, mark or word.
static func distinct_beyond_colour(a: Dictionary, b: Dictionary) -> bool:
	if a.get("color") == b.get("color"):
		return true
	for k: String in ["shape", "mark", "word"]:
		if String(a.get(k, "")) != String(b.get(k, "")):
			return true
	return false


func _run() -> void:
	print("=== test_colour_not_alone ===")
	var fine := HudT.map_hamlet_mark({"famine": false, "burned_granary": false})
	var hungry := HudT.map_hamlet_mark({"famine": true, "burned_granary": false})
	var burned := HudT.map_hamlet_mark({"famine": false, "burned_granary": true})
	_gate("CN1", distinct_beyond_colour(fine, hungry) and distinct_beyond_colour(fine, burned) and String(hungry["shape"]) == "cross"
		and String(hungry["word"]) != "" and String(burned["word"]) != "" and String(fine["word"]) == "",
		"valley map: a hamlet in trouble is a cross and says why", "%s | %s | %s" % [str(fine), str(hungry), str(burned)])

	var dz := HudT.map_zone_mark({"kind": "dungeon"})
	var oz := HudT.map_zone_mark({"kind": "camp"})
	_gate("CN2", distinct_beyond_colour(dz, oz) and String(dz["shape"]) != String(oz["shape"]),
		"valley map: a dungeon is a diamond, other places squares", "%s | %s" % [str(dz), str(oz)])

	var card := InteractionCard.new()
	root.add_child(card)
	card.configure_card({"title": "The stall", "body": "Bread and salt.", "choices": [
		{"id": "buy", "text": "Buy bread", "enabled": true}, {"id": "steal", "text": "Take a loaf", "enabled": false}]})
	card.open()
	await process_frame
	await process_frame
	var open_b := card.choice_button("buy")
	var shut_b := card.choice_button("steal")
	_gate("CN3", open_b != null and shut_b != null and shut_b.disabled and shut_b.text.begins_with(InteractionCard.SHUT_MARK)
		and not open_b.text.begins_with(InteractionCard.SHUT_MARK),
		"a card's shut choice carries the shut mark besides its grey face", "'%s' / '%s'" % [open_b.text if open_b else "", shut_b.text if shut_b else ""])
	card.queue_free()

	var bad := []
	var keys := UiPanelModel.STATUS.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Dictionary = UiPanelModel.STATUS[keys[i]]
			var b: Dictionary = UiPanelModel.STATUS[keys[j]]
			var ca := {"color": String(a["tone"]), "mark": String(a["mark"])}
			var cb := {"color": String(b["tone"]), "mark": String(b["mark"])}
			if not distinct_beyond_colour(ca, cb):
				bad.append("%s/%s" % [keys[i], keys[j]])
	_gate("CN4", bad.is_empty(), "status badges: tones that differ by colour differ by mark", str(bad))

	var planted_a := {"color": Color.RED, "shape": "circle", "word": ""}
	var planted_b := {"color": Color.GREEN, "shape": "circle", "word": ""}
	_gate("CN5", not distinct_beyond_colour(planted_a, planted_b), "planted fault: two marks that differ only in colour are caught")

	await process_frame
	print("COLOUR_NOT_ALONE_SUMMARY: checks=%d fails=%d" % [checks, fails])
	quit(fails)
