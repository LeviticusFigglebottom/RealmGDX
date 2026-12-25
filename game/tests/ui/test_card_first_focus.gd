extends SceneTree
## Cloud T: the key that opens a card, pressed once more, must not commit a crime. A choice the presenter marks `harm`
## (a crime, an attack, or an end that cannot be taken back) keeps its place on the card and never takes the first focus.
##
##   CF1  a harmful first choice: focus goes to the first open choice that is not marked; the order stays
##   CF2  nothing else open: focus waits on the close button, and d-pad down is the harmful choice (one step)
##   CF3  the same card refreshed in place carries the new marks; rows rebuilt leave no stale neighbour
##   CF4  every stage of every story, with and without money: the mark leaves a choice to start on ("later" at the
##        least); a deed the data itself calls harmful is marked
##   CF5  every encounter in the wild, with and without money: a robbery, bribe or fight never starts the pad
##   CF7  the strong button face stands where the first focus is
##   CF6  PLANTED FAULT: the same sweeps with the marks taken off find the crimes that stood first
##   godot --headless --path game --script res://tests/ui/test_card_first_focus.gd   (exit = failures)

const InteractionCard := preload("res://ui/interaction_card.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const WildT := preload("res://world/wild/wild_encounters.gd")

var checks := 0
var fails := 0
var _vp: SubViewport = null
var card: Control = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _c(id: String, enabled := true, harm := false) -> Dictionary:
	return {"id": id, "text": id, "enabled": enabled, "harm": harm}


## Shows the choices on a card and returns the id of the choice with the first focus ("close" for the close button).
func _first(choices: Array) -> String:
	card.configure_card({"title": "A card", "body": "Words.", "choices": choices, "show_hints": true})
	var f: Control = card.focus_first_choice()
	if f == card.window.close_button:
		return "close"
	return String(f.get_meta(&"choice_id", "")) if f != null else ""


## The ids of the choices drawn with the strong face.
func _leads() -> Array:
	var out: Array = []
	for i in card.choice_ids().size():
		var b := card.choice_button_at(i) as Button
		if b.theme_type_variation == &"PrimaryButton":
			out.append(String(b.get_meta(&"choice_id", "")))
	return out


func _run() -> void:
	print("=== test_card_first_focus ===")
	InputBinder.new(true).apply_slot_to_input_map(0)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1600, 900)
	root.add_child(_vp)
	card = InteractionCard.new()
	_vp.add_child(card)
	card.open()
	await process_frame

	var f1 := _first([_c("shut", false), _c("rob", true, true), _c("talk"), _c("leave")])
	_gate("CF1", f1 == "talk" and card.choice_ids() == PackedStringArray(["shut", "rob", "talk", "leave"]), "a crime above it does not take the focus; the order stays", f1)

	var f2 := _first([_c("give", false), _c("burn", true, true)])
	await process_frame
	await process_frame
	Reach.push_pad(_vp, JOY_BUTTON_DPAD_DOWN)
	_gate("CF2", f2 == "close" and _vp.gui_get_focus_owner() == card.choice_button("burn"), "only the crime is open: focus on the way out, the crime one step down",
		"%s, then %s" % [f2, str(_vp.gui_get_focus_owner())])

	var f3a := _first([_c("give", true), _c("burn", true, true)])
	var f3b := _first([_c("give", false), _c("burn", true, false)])
	var f3c := _first([_c("other"), _c("leave")])
	_gate("CF3", f3a == "give" and f3b == "burn" and f3c == "other" and card.window.close_button.focus_neighbor_bottom == NodePath(), "a refresh in place reads the marks again; new rows clear the old step",
		"%s %s %s" % [f3a, f3b, f3c])

	# The strong face stands on the choice with the first focus and nowhere else; planted: without the mark it is the crime.
	_first([_c("rob", true, true), _c("talk"), _c("leave")])
	var l1 := _leads()
	_first([_c("rob", true, true), _c("talk", false), _c("leave")])
	var l2 := _leads()
	_first([_c("give", false), _c("burn", true, true)])
	var l3 := _leads()
	_first([_c("rob", true, false), _c("talk"), _c("leave")])
	var l4 := _leads()
	_gate("CF7", l1 == ["talk"] and l2 == ["leave"] and l3 == [] and l4 == ["rob"], "the strong button face follows the first focus, never a crime (planted: unmarked, the crime has it)",
		"%s %s %s %s" % [str(l1), str(l2), str(l3), str(l4)])

	var st := _stories(true)
	_gate("CF4", int(st["stages"]) > 50 and (st["bad"] as Array).is_empty(), "no story stage starts the pad on a crime (%d stages, each with and without money)" % int(st["stages"]), str(st["bad"]))
	var we := _wild(true)
	_gate("CF5", int(we["kinds"]) > 8 and (we["bad"] as Array).is_empty(), "no encounter in the wild starts the pad on a crime or a fight (%d kinds)" % int(we["kinds"]), str(we["bad"]))
	var st0 := _stories(false)
	var we0 := _wild(false)
	_gate("CF6", (st0["bad"] as Array).size() > 0 and (we0["bad"] as Array).size() > 0, "PLANTED FAULT: without the marks the crimes stand first again", "%s %s" % [str(st0["bad"]), str(we0["bad"])])

	_vp.queue_free()
	await process_frame
	print("CARD FIRST FOCUS: %d/%d passed" % [checks - fails, checks])
	quit(fails)


## The card of each stage as ValleyStories builds it: the stage's choices, "put aside", "later".
func _stories(marked: bool) -> Dictionary:
	var bad: Array[String] = []
	var n := 0
	for lid: String in StoryEngine.lines().keys():
		var stages: Dictionary = StoryEngine.line(lid).get("stages", {})
		for sid: String in stages.keys():
			n += 1
			for rich: bool in [true, false]:
				var rows: Array = []
				var harm := {}
				for c: Dictionary in stages[sid].get("choices", []):
					harm[String(c["id"])] = StoryEngine.harms(c)
					rows.append(_c(String(c["id"]), rich or int(c.get("cost", 0)) == 0, marked and StoryEngine.harms(c)))
				rows.append(_c("story:leave", true, marked))
				rows.append(_c("close:later"))
				var f := _first(rows)
				if bool(harm.get(f, f == "story:leave")):
					bad.append("%s/%s:%s" % [lid, sid, f])
	return {"stages": n, "bad": bad}


func _wild(marked: bool) -> Dictionary:
	var bad: Array[String] = []
	var kinds: Dictionary = WildEncounterDirector.doc().get("kinds", {})
	for k: String in kinds.keys():
		for rich: bool in [true, false]:
			var rows: Array = []
			var harm := {}
			for c: Dictionary in kinds[k].get("choices", []):
				harm[String(c["id"])] = WildT._harms(c)
				rows.append(_c(String(c["id"]), rich or not c.has("needs"), marked and WildT._harms(c)))
			var f := _first(rows)
			if bool(harm.get(f, false)):
				bad.append("%s:%s" % [k, f])
	return {"kinds": kinds.size(), "bad": bad}
