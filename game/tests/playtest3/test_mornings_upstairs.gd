extends "res://tests/playtest3/test_night_in_the_hall.gd"
## Can a player who has slept upstairs in the Flagon be kept there? (the lead, 1 January, after test_errands_walked EW1.) By keys in the
## town's own hall: the bed at the bar, his room, his door, the passage, the stair, the taproom with the guests about, the street.
##   MU1  a morning as it comes, at seven
##   MU2  at noon and at eight in the evening, when the hall is full
##   MU3  somebody stands still in his doorway, on the landing, at the stair's head, at its foot: he gets by, and out
##   MU4  by the plain walker alone, W held straight for the street door from his bed: where that ends (INFO, no verdict: nobody plays so)
##   godot --headless --path game --script res://tests/playtest3/test_mornings_upstairs.gd

var _hold: ValleyResidents.Agent = null
var _hold_at := Vector3.ZERO


func _stand_still() -> void:
	if _hold != null:
		_hold.pos = _hold_at


func _spot(k: int) -> Vector3:
	return FlagonHall.of(p.v).in_hall((UPSTAIRS[k][1] as Vector3) / 16.0)


## He lies in his room again: set down in it, as he wakes there.
func _upstairs_again() -> void:
	p.v.world.teleport_player(p.v.player_actor, _spot(5) + Vector3(0.0, 0.1, 0.0))
	p.v.player_actor.velocity = Vector3.ZERO
	for _i in 30:
		await process_frame


func _guests() -> int:
	return (p.v as LivingValley).ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool:
		return a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and bool(p.v.world.landscape.call(&"in_tavern", a.pos))).size()


func _go() -> void:
	if not await _begin():
		return
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await _along_the_street(door + od * 2.0)
	p.look_at(door)
	await p.go(door - od * 1.6, 0.5, false)
	await _until("he is in the hall", _in_hall, 5.0)
	await _talk_with("marta_quillfeather", ["who", "go"], "marta")
	p.v.session.surfaces.credit_coin(0, 200)
	p.v.session.purse.reconcile(0)
	await _put_on(19 * 60)
	await _sleeps("MU0", "19:00")
	var woke: Vector3 = p.v.player_actor.global_position
	var t0 := Time.get_ticks_msec()
	_ok("MU1", await _down_and_out(), "the morning as it comes: down and out by W", [woke.snappedf(0.1), p.v.player_actor.global_position.snappedf(0.1), _said_clock(), "%.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0), "%d guests" % _guests()])
	for at: int in [12 * 60, 20 * 60]:
		await _put_on(at)
		await _upstairs_again()
		var about := _guests()
		_ok("MU2", await _down_and_out(), "from his room through the hall at %s" % _said_clock(), "%d guests" % about)
	process_frame.connect(_stand_still)
	for k: int in [4, 2, 1, 0]:
		await _upstairs_again()
		_hold = p.v.ai_director.residents.agent("harl_tenpenny")
		_hold_at = _spot(k)
		for _i in 20:
			await process_frame
		var t1 := Time.get_ticks_msec()
		var out := await _down_and_out()
		_ok("MU3", out, "somebody stands at %s" % UPSTAIRS[k][0], [p.v.player_actor.global_position.snappedf(0.1), "%.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0), p.v.hud.prompt_text()])
		_hold = null
	process_frame.disconnect(_stand_still)
	await _upstairs_again()
	await p.walk_keys(door + od * 2.0, 1.0, 12.0, false)
	print("INFO MU4 W straight for the street from his room ends at %s" % p.v.player_actor.global_position.snappedf(0.1))
	print("MORNINGS UPSTAIRS: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	await p.finish()
	quit(1 if _fails > 0 else 0)
