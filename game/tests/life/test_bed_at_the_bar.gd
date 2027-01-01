extends SceneTree
## The bed at the end of Marta's bar, in a journey as a player begins it: the goal line speaks of Marta and she stands beside the place.
##   BB1  before she has greeted him, by day, no words for a bed stand there: the first word is hers
##   BB2  greeted and no more, he looks at the place: the words ask for a bed, and E opens its card
##   BB3  he looks at her: she has the key again
##   BB4  planted: whoever the goal names has the key wherever he looks, as it was: no bed while she stands there
##   godot --headless --path game --script res://tests/life/test_bed_at_the_bar.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _n := 0
var _fails := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(300)])


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _go() -> void:
	var j: Dictionary = await LJ.begin(self, "bed_at_the_bar")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_ok("BB0", false, "New Journey", j.get("error", ""))
		quit(1)
		return
	await _frames(30)
	var door := FlagonDoor.of(v)
	var bar := door.rest_point(Vector3.ZERO)
	var ids := func() -> Array: return v.interact_candidates().map(func(c: Dictionary) -> String: return String(c.get("id", "")))
	LJ.stand(v, bar, FlagonHall.of(v).at("bed"))
	await _frames(20)
	_ok("BB1", door.own_hall() and door.first_visit() and not (ids.call() as Array).has("hall:bed"), "on his first visit no bed is offered past Marta", v.hud.prompt_text())
	var stands: bool = await LJ.stand_for_rest(self, v, 3)
	_ok("BB2", stands and not door.first_visit(), "greeted, he looks at the place and may ask for a bed", v.hud.prompt_text())
	var she := v.ai_director.residents.agent("marta_quillfeather")
	LJ.stand(v, she.pos + (bar - she.pos).normalized() * 1.5, she.pos)
	await _frames(45)
	_ok("BB3", v.hud.prompt_text().contains("Marta"), "he looks at her, and she has the key", v.hud.prompt_text())
	ValleyFirstHour.planted_goal_over_look = true
	LJ.stand(v, bar, FlagonHall.of(v).at("bed"))
	she.pos = bar + (she.pos - bar).normalized() * 1.6
	await _frames(20)
	_ok("BB4", v.hud.prompt_text().contains("Marta"), "planted: the goal's person has the key though he looks past her", v.hud.prompt_text())
	ValleyFirstHour.planted_goal_over_look = false
	LJ.stand(v, bar, FlagonHall.of(v).at("bed"))
	await _frames(45)
	await LJ.press(self, v, &"interact")
	await _frames(6)
	_ok("BB2", ValleyRest.of(v).card_open(), "E opens the card for it", Array(ValleyRest.of(v).choice_ids()))
	await LJ.finish(self, j)
	print("BED AT THE BAR: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
