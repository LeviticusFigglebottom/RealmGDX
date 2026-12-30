extends SceneTree
## Cloud T, the country's own row beside test_life_companions (which never leaves Belorgard): somebody who goes with him goes with him
## out there too. New Journey, no rule touched; a run, E, the cards' buttons, F5 and F9.
##   CC1  one who asks nothing is asked in Belorgard and joins
##   CC2  he runs to the next town of the country: she comes after him, stands by him there, on the ground
##   CC3  E on her there opens her card, by her name
##   CC4  F5 and F9 there: she is still with him, beside him, not back in Belorgard
##   CC5  he parts from her there by her card: she says so, she goes, and waits in Belorgard as the card's own words have it
##   CC6  PLANTED: a companion left standing in Belorgard fails CC2's look
##   godot --headless --path game --script res://tests/country/test_country_companion.gd

const CR := preload("res://tests/country/country_rows.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const WHO := "comp_maren"
const BESIDE_M := 12.0

var c: RefCounted = null


func _initialize() -> void:
	_run.call_deferred()


func _comp() -> ValleyCompanionLife:
	return ValleyLife.of(c.v).provider("companions") as ValleyCompanionLife


func _body() -> EncounterActor:
	return _comp()._body_actor(c.v, c.slot(), WHO)


## She stands by him, on the ground: "" or what is wrong.
func _wrong(at: Vector3) -> String:
	var d := Vector2(at.x - c.pos().x, at.z - c.pos().z).length()
	if d > BESIDE_M:
		return "%.0f m from him" % d
	var g := float(c.v.world.ground_y_at(at.x, at.z))
	return "" if absf(at.y - g) < 1.2 else "%.1f m off the ground" % (at.y - g)


func _come_up() -> String:
	var said := "no body"
	for _i in 60:
		var a := _body()
		said = _wrong(a.global_position) if a != null else "no body"
		if said == "":
			break
		await c.seconds(0.5)
	return said


func _in_party() -> bool:
	return not _comp().party(c.v).get_companion(c.slot(), WHO).is_empty()


## Up to her and E, until her card has `want`.
func _card(want: String) -> bool:
	for _t in 5:
		var a := _body()
		if a == null:
			return false
		await LJ.walk_to(self, c.v, a.global_position, 1.0)
		if String(c.v.interact_target().get("id", "")) == "comp:card:" + WHO:
			await c.D.press(&"interact")
			await c.D.frames(3)
			if want in LJ.card_ids(c.v):
				return true
		await c.seconds(0.5)
	print("  [her card: he would use %s]" % str(c.v.interact_target().get("id", "nothing")))
	return false


func _run() -> void:
	c = CR.new()
	if not await c.begin(self, "country_companion"):
		quit(await c.end("COUNTRY COMPANION"))
		return
	var home: Vector3 = c.pos()
	var waits := _comp().candidate_body(WHO)
	var joined := false
	if waits != null:
		await c.D.run_to(waits.global_position, waits.global_position, 1.3)
		await c.D.press(&"interact")
		await c.D.frames(3)
		joined = LJ.press_card(c.v, "join")
		await c.D.frames(4)
		if "leave" in LJ.card_ids(c.v):
			LJ.press_card(c.v, "leave")
			await c.D.frames(2)
	if not c.gate("CC1", joined and _in_party(), "she is asked and joins him", str(LJ.card_ids(c.v))):
		quit(await c.end("COUNTRY COMPANION"))
		return
	var town: Dictionary = c.next_town()
	await c.into(town)
	var said := await _come_up()
	c.gate("CC2", said == "" and c.off(town) < 60.0, "in %s, %.0f m from Belorgard, she stands by him" % [town["name"], home.distance_to(c.pos())], said)
	c.gate("CC6", _wrong(home) != "", "planted: one left behind in Belorgard is told apart", _wrong(home))
	var opened := await _card("dismiss")
	c.gate("CC3", opened and c.card_text() != "", "E opens her card there", str(LJ.card_ids(c.v)))
	LJ.press_card(c.v, "leave")
	await c.D.frames(2)
	await c.save_load()
	var after := await _come_up()
	c.gate("CC4", _in_party() and after == "" and c.off(town) < 60.0, "after F5 and F9 she is with him there", after)
	var n := _comp().spoken.size()
	var can := await _card("dismiss")
	var hint := LJ.hint_of(c.v, "dismiss")
	LJ.press_card(c.v, "dismiss")
	await c.seconds(8.0)
	var bye: Array = _comp().spoken.slice(n).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "dismissed")
	var back := _comp().candidate_body(WHO)
	var where: Vector3 = _comp().place_of(c.v, WHO)
	c.gate("CC5", can and not bye.is_empty() and not _in_party() and where.distance_to(home) < 200.0 and (back == null or back.global_position.distance_to(where) < 6.0),
		"parted there, she waits in Belorgard again", "'%s' | %s" % [String(bye[0]["line"]) if not bye.is_empty() else "-", hint])
	quit(await c.end("COUNTRY COMPANION"))
