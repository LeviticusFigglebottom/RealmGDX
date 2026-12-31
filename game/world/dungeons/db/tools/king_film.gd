extends "res://scenes/valley/tests/test_db_barrow_e2e.gd"
## The whole fight with Hollowbone's king by keys, a frame every 0.3 s of it, and a line for each blow that cost him something.
var _n := 0
var _k := 0
var _t := 0.0
var _hooked := false


func _run() -> void:
	root.size = Vector2i(1280, 720)
	process_frame.connect(_look)
	await super._run()


func _look() -> void:
	if lv == null or not is_instance_valid(lv) or lv.world == null or lv.world.barrow == null:
		return
	var bl := lv.world.barrow.boss_live()
	if bl == null or not bl.engaged:
		return
	if not _hooked:
		_hooked = true
		_best().enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
			if float(ev.get("hp_lost", 0.0)) > 0.0:
				print("HURT %.1f s by %s: %.0f (%s), health %.0f, frame %d" % [_t, String(ev.attacker_id), float(ev.hp_lost), String(ev.result), lv.player_actor.hp, _n]))
	_t += 1.0 / 60.0
	_k += 1
	if _k % 18 == 0 and _n < 700 and DisplayServer.get_name() != "headless":
		var im := root.get_texture().get_image()
		im.resize(960, 540)
		im.save_jpg(OS.get_environment("KING_OUT").path_join("king_%03d.jpg" % _n), 0.82)
		var out := lv.world.barrow.boss_live().add_ids.filter(func(id: String) -> bool:
			var a := _best().find(id)
			return bool(a.alive) and not bool(a.get("db_held", false))).size()
		var k := bl.boss_rec()
		print("AT %03d %.1f s king %.0f hero %.0f people fighting %d of %d phase %d hold %.1f" % [_n, _t, (k.ai as MonsterAI).hp if not k.is_empty() else 0.0, lv.player_actor.hp, out, bl.add_ids.size(), bl.fight.phase, float(k.get("hold_t", 0.0))])
		_n += 1


## The film begins at the mouth: the road there is another test's.
func _to_the_mouth() -> String:
	var w := lv.world
	var out := w.barrow_out()
	var at := w.barrow_pos + out * 5.0
	lv.player_actor.global_position = Vector3(at.x, w.ground_y_at(at.x, at.z) + 0.1, at.z)
	await p.frames(90)
	return await super._to_the_mouth()
