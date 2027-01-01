extends "res://scenes/valley/tests/test_db_barrow_e2e.gd"
## Pictures, no test: the arrival's card with the first aim; badly hurt below the crag; well again; the card at the king of
## Hollowbone's fall with the line's own third line. The king is weakened, so that it stays short.
##   godot --path game --script res://tests/prod_quest/film_newcomer.gd -- shots=<dir>

const LineAt := preload("res://quests/tests/line_at.gd")
var shots := ""
var _after := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.trim_prefix("shots=")
	process_frame.connect(_watch)
	super()


func _shot(name: String) -> void:
	await process_frame
	if shots != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_jpg(shots.path_join(name + ".jpg"), 0.9)
	print("SHOT ", name, " | ", lv.hud.goal_text())


func _answer_the_road() -> void:
	for _i in 600:
		if ValleyOrientation.is_asking(lv):
			break
		await p.frames(1)
	await p.frames(60)
	await _shot("1_arrival")
	for _i in 5:
		if ValleyOrientation.is_asking(lv):
			await p.key("1")
			await p.frames(40)
	print("SHOT the card is put away: ", not ValleyOrientation.is_asking(lv))
	var o := ValleyOrientation.of(lv)
	LineAt.put(o.line(), lv.local_slot, "crag", o)
	var at := lv.world.barrow_pos + lv.world.barrow_out() * 30.0
	lv.world.teleport_player(lv.player_actor, Vector3(at.x, float(lv.world.ground_y_at(at.x, at.z)) + 0.1, at.z))
	lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp * 0.17
	p.look_at(FlagonDoor.of(lv).entry()["door"])
	await p.frames(150)
	await _shot("2_badly_hurt")
	lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
	await p.frames(90)
	await _shot("3_well_again")
	LineAt.put(o.line(), lv.local_slot, "clear", o)


func _watch() -> void:
	if lv == null or not is_instance_valid(lv) or lv.world == null or lv.world.barrow == null:
		return
	var bl: DbBossLive = lv.world.barrow.boss_live()
	if bl == null or _after > 1200:
		return
	if bl.engaged and not bl.finished and bl.boss_rec().get("ai") is MonsterAI:
		var ai := bl.boss_rec()["ai"] as MonsterAI
		ai.hp = minf(ai.hp, 40.0)
	if bl.finished:
		_after += 1
		if _after % 60 == 0 and _after <= 600 and shots != "" and DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_jpg(shots.path_join("4_king_%02d.jpg" % (_after / 60)), 0.9)
		if _after == 620:
			print("FILM the card: ", bl.get("fallen_card"))
			quit(0)
