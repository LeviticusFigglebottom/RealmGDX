extends "res://tests/qa/pt14/pz_lord.gd"
## QA AUDIT_14: why nobody moves and no blow lands in a lord's hall (kind=smuggler_queen). As pz_lord, but he WALKS from the way in (no setting
## down in the hall) toward the lord by the bot's rooms, and every second it is written: who is near, how far, awake or not, the hero's own state.
var tick_n := 0


func stand_at_(at: Vector3) -> void:
	if not Array(OS.get_cmdline_user_args()).has("walk"):
		await super.stand_at_(at)
	row("as he is set down or stands")
	for i in 8:
		await p.idle(1.0)
		row("+%d s" % (i + 1))


func row(t: String) -> void:
	var a := p.v.player_actor
	var fs: Array = p.foes()
	fs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return a.global_position.distance_to(x.pos) < a.global_position.distance_to(y.pos))
	print("[stand] %s | hero %s floor %s held %s paused %s modal %s fsm %s swing %d | %s" % [t, str(a.global_position.snappedf(0.1)), a.is_on_floor(), w.is_held(a), paused, p.v._is_any_modal_open(), a.fsm.state, a.fsm.swing_id,
		str(fs.slice(0, 4).map(func(f: Dictionary) -> String: return "%s %.1f m (%.1f higher) %s aggro %s hp %.0f" % [f.get("name", "?"), a.global_position.distance_to(f.pos), (f.pos as Vector3).y - a.global_position.y, f.get("state", "?"), f.get("aggro", "?"), float(f.get("hp", 0))]))])


func leg_(t: String) -> void:
	super.leg_(t)
	if not t.begins_with("in the hall"):
		return
	for k in 5:                                   # he goes up to the nearest and strikes, by the keys
		var f := p.nearest_foe(40.0)
		if f.is_empty():
			break
		await p.seek(f["pos"], 1.6, 6.0)
		p.look_at(f["pos"])
		await p.idle(0.3)
		row("up to %s" % f.get("name", "?"))
		await p.click_left(3)
		await p.idle(0.8)
		row("after his blow; the swing met %s" % str(p.v.last_melee_swing).left(200))
	print("[stand] END errors %d %s" % [p.trap.count, str(p.trap.lines).left(600)])
	quit(0)
