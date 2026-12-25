extends SceneTree
## Cloud MQ: the watch's arrest answered in the talk panel (he spoke to the guard before the card opened) is the same arrest.
##   AT1  a warrant, the guard spoken to: he names the fine of the charge sheet
##   AT2  "Pay the fine" there: the purse pays that fine once, no charge is left open, nobody comes after him again
##   AT3  "Go quietly" there: he serves his time
##   AT4  planted: the old way (the talk alone, the law not told) leaves the charge open
##   godot --headless --path game --script res://tests/slice_ws3/test_ws3_arrest_in_talk.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0
var v: LivingValley


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(500)])


func _initialize() -> void:
	_go.call_deferred()


## A theft before the whole town, and the hours till the watch has its warrant.
func _wanted(slot: int) -> Dictionary:
	var dl := v.session.deeds
	var torwald := v.ai_director.residents.agent("torwald_reed")
	dl.record(slot, &"Theft", {"victim_key": "vela_loom", "pos": torwald.pos + Vector3(1.0, 0.0, 0.0), "observers": v.deeds_presenter.observers(), "magnitude": 1.0, "coin": 20, "report_to": "torwald_reed"})
	for _h in 24:
		if not dl.arrest_goal(slot).is_empty():
			break
		dl.advance_minutes(60)
	return dl.arrest_goal(slot)


func _go() -> void:
	var j := await LJ.begin(self, "arrest_talk")
	if not bool(j.ok):
		_ok("AT1", false, "New Journey", j.error)
		quit(1)
		return
	v = j.v
	var slot := v.local_slot
	for _i in 20:
		await process_frame
	v.set_process(false)                       # the card must not open by itself first
	var law := ValleyLaw.of(v.session)
	var talk := ValleyTalk.of(v)
	var dl := v.session.deeds
	ValleyManor.of(v.session).purse_move(slot, 500)

	var g := _wanted(slot)
	var due := law.open_charges(slot).size()
	talk.talk_to(int(g.get("guard", 0)))
	dl.dialogue.choose(dl.person_of(slot), int(g.get("guard", 0)), "arrest:pay")
	_ok("AT4", not g.is_empty() and not law.open_charges(slot).is_empty(), "planted: paid in the talk alone, the charge stands", [due, law.open_charges(slot).size()])
	talk.close()

	law.answer_all(slot)
	g = _wanted(slot)
	law.charge_known(slot)
	var fine := law.fine_due(slot, law.open_charges(slot))
	var p0 := dl.purse_coin(slot)
	talk.talk_to(int(g.get("guard", 0)))
	var label := ""
	for r: Dictionary in talk.last_response.get("menu", []):
		if String(r["id"]) == "arrest:pay":
			label = String(r["label"])
	_ok("AT1", fine > 0 and label.contains(str(fine)), "the guard names the sheet's fine", [label, fine])
	talk.choose("arrest:pay")
	var p1 := dl.purse_coin(slot)
	_ok("AT2", p0 - p1 == fine and law.open_charges(slot).is_empty() and dl.arrest_goal(slot).is_empty(), "paid once, and answered", [p0, p1, fine, law.open_charges(slot)])
	talk.close()

	g = _wanted(slot)
	talk.talk_to(int(g.get("guard", 0)))
	talk.choose("arrest:jail")
	_ok("AT3", not g.is_empty() and law.serving(slot) and law.minutes_left(slot) > 0, "gone quietly, he serves his time", [g, law.minutes_left(slot)])
	v.set_process(true)
	await LJ.finish(self, j)
	print("ARREST IN TALK: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)
