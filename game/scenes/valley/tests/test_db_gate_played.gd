extends "res://scenes/valley/tests/test_site_moments_played.gd"
## The gate that drops, by the keys in the living valley (moment_gate.gd): in by the mouth, his own feet, the interact key, saved and loaded.
##   TG1  the rope can be read before anything falls; he stands in the hall, and it is up
##   TG2  it falls as that way has it (crossing the middle; taking the purse; seen by one of them), and they are on their feet
##   TG3  down, nobody passes: not he on his feet, and no foe's way leads through; the winch is on his side and its way is open
##   TG4  saved and loaded in the middle: it is down, he is in the hall, and the winch is there
##   TG5  the winch: whoever lets go starts again; whoever stays has the gate up, for good, also after a load
##   TG6  the rope cut first: the middle crossed, all of them awake, and nothing falls
##   TG7  down, and he comes to be outside: the chain raises it; out of the place any other way, it is up when he comes back
##   TP1  planted: the way through the gate is asked for with it up, and TG3 is red
## godot --headless --path game --script res://scenes/valley/tests/test_db_gate_played.gd [-- plays=0,1,2]


func _kinds() -> Array:
	return ["gate"]


func _w(k: String) -> String:
	return Moments.words("gate/" + k)


func _foes_off(n: Live) -> void:
	for r: Dictionary in n.best.occupants:
		r.reel_t = 1.0e9


## Floor of the hall `past` cells from the gate (below 0: before it, in the passage).
func _floor(n: Live, past: float) -> Vector3:
	var b: Dictionary = n.laid.box
	var want := Vector3(b.door as Vector3i) - Vector3(b.into as Vector3i) * past
	var got := want
	var off := INF
	for c: Vector3i in _cells(n):
		var d := Vector3(c).distance_to(want)
		if d < off and n.best.paths.room_at(Vector3(c)):
			off = d
			got = Vector3(c)
	return got


func _stand(n: Live, past: float) -> void:
	vw.teleport_player(lv.player_actor, n.best.cell_to_world(_floor(n, past)) + Vector3(0, 0.05, 0))
	await _frames(4)


## On his own feet along the way to `c`, for at most `secs`; how near he came (m).
func _walk_to(n: Live, c: Vector3, secs: float, straight := false) -> float:
	var goal := n.best.cell_to_world(c)
	var way := n.best.paths.way(n.best.world_to_cell(lv.player_actor.global_position), c) if not straight else PackedVector3Array([c])
	var i := 0
	for _f in int(secs * 60.0):
		if i >= way.size():
			break
		var d := (n.best.cell_to_world(way[i]) - lv.player_actor.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.4:
			i += 1
			continue
		lv.player_actor.command(&"move", {"dir": d.normalized(), "sprint": false})
		await _frames(1)
	lv.player_actor.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	return ((goal - lv.player_actor.global_position) * Vector3(1, 0, 1)).length()


func _again(e: Dictionary, sid: String) -> Live:
	var save := SiteDungeonSave.of(lv.session)
	for how: String in ["cut", "down", "up"]:
		Moments._drop(save, sid, Moments.tag("gate", how))
	vw.site_dungeons._drain(int(e["slot"]))
	vw.site_dungeons.unmount(int(e["slot"]))
	return await _enter(e)


func _spring(n: Live, way: String) -> void:
	match way:
		"cross":
			await _stand(n, 8.0)
			await _walk_to(n, _floor(n, float(n.call(&"_middle")) + 12.0), 15.0)
		"bait":
			await _to(n, "bait", 1.0)
			await _press()
		"watch":
			await _stand(n, 10.0)
			n._rec(String(n.laid.keepers[0])).awake = true
	await _frames(5)


func _gate(e: Dictionary, p: Dictionary) -> void:
	var m := Moments.of(p)
	var way := String(m.play)
	var sid := String(p.site_id)
	print("     gate %s: a %s, the hall %s from %s" % [way, p.kind, m.room, m.from])
	var n := await _enter(e)
	if n == null:
		_ok(false, "TG1 %s: in by the mouth, and the gate is mounted" % way)
		return
	_foes_off(n)
	await _to(n, "sign", 1.0)
	var look := lv.interact_prompt()
	await _press()
	_ok(look == _w(way + "/look") and n.lines.has(_w(way + "/sign")) and lv.interact_prompt() == _w("cut") and not n.stands("down"), "TG1 %s: the rope is read, and nothing has fallen" % way, "%s | %s" % [look, lv.interact_prompt()])
	var before := n.best.paths.way(_floor(n, 12.0), _floor(n, -24.0))
	_ok(not before.is_empty() and DungeonPaths.length_of(before) < 60.0, "TP1 %s planted: with the gate up the way goes through it, and TG3 is red" % way, "%.0f cells" % DungeonPaths.length_of(before))
	await _spring(n, way)
	var up := (n.laid.keepers as Array).filter(func(id: String) -> bool: return bool(n._rec(id).get("alive", false)) and bool(n._rec(id).awake)).size()
	_ok(n.stands("down") and up == (n.laid.keepers as Array).size() and n.lines.has(_w("falls_watch" if way == "watch" else "falls")), "TG2 %s: it falls, and %d of them are on their feet" % [way, up], str(n.lines.slice(-2)))
	_foes_off(n)
	await _stand(n, 12.0)
	await _walk_to(n, _floor(n, -24.0), 5.0, true)
	var past := float(n.call(&"_past", n.best.world_to_cell(lv.player_actor.global_position)))
	var through := n.best.paths.way(_floor(n, 12.0), _floor(n, -24.0))
	var winch := await _walk_to(n, n.best.world_to_cell(n.at("winch")), 25.0)
	_ok(past > -4.0 and (through.is_empty() or through[-1].distance_to(_floor(n, -24.0)) > 16.0 or DungeonPaths.length_of(through) > 80.0) and winch < 2.0, "TG3 %s: nobody passes, and he walks to the winch" % way, "past %.0f, through %d, winch %.1f m" % [past, through.size(), winch])
	lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "TG4 %s: loaded, he stands in the place again" % way)
		return
	_foes_off(n)
	_ok(n.stands("down") and bool(n.call(&"_inside", lv.player_actor.global_position)) and (n.use_points() as Dictionary).has("winch"), "TG4 %s: loaded, it is down and the winch is with him" % way)
	await _to(n, "winch", 1.0)
	var turn := lv.interact_prompt()
	await _press()
	await _frames(60)
	await _stand(n, 12.0)
	await _frames(60 * 4)
	var slipped: bool = n.stands("down") and n.lines.has(_w("slips"))
	await _to(n, "winch", 1.0)
	await _press()
	await _frames(60 * 5)
	var open := n.best.paths.way(_floor(n, 12.0), _floor(n, -24.0))
	_ok(turn == _w("winch") and slipped and n.stands("up") and not n.stands("down") and DungeonPaths.length_of(open) < 60.0, "TG5 %s: let go it drops back, held to the end it is up" % way, "%s | slipped %s, up %s, %.0f" % [turn, slipped, n.stands("up"), DungeonPaths.length_of(open)])
	await _stand(n, 12.0)
	await _walk_to(n, _floor(n, -24.0), 8.0)
	past = float(n.call(&"_past", n.best.world_to_cell(lv.player_actor.global_position)))
	lv.action_quick_save(true)
	n = await _reload()
	_ok(past < -12.0 and n != null and n.stands("up") and (n.use_points() as Dictionary).is_empty(), "TG5 %s: he walks out under it, and it stays up after a load" % way, "%.0f" % past)
	# the rope first
	n = await _again(e, sid)
	if n == null:
		_ok(false, "TG6 %s: in by the mouth again" % way)
		return
	_foes_off(n)
	await _to(n, "sign", 1.0)
	await _press()
	await _press()
	var cut: bool = n.stands("cut")
	if way == "bait":
		await _stand(n, 10.0)
		await _walk_to(n, _floor(n, float(n.call(&"_middle")) + 12.0), 15.0)
	else:
		await _spring(n, way)
	for id: String in n.laid.keepers:
		n._rec(id).awake = true
	await _frames(30)
	_ok(cut and not n.stands("down") and (n.use_points() as Dictionary).is_empty(), "TG6 %s: the rope cut first, nothing falls" % way)
	# the chain, and the way out
	n = await _again(e, sid)
	if n == null:
		_ok(false, "TG7 %s: in by the mouth again" % way)
		return
	_foes_off(n)
	await _spring(n, way)
	var was_down: bool = n.stands("down")
	_foes_off(n)
	await _to(n, "chain", 0.8)
	var chain := lv.interact_prompt()
	await _press()
	_ok(was_down and chain == _w("chain") and n.stands("up"), "TG7 %s: from outside the chain raises it" % way, "%s | %s" % [was_down, chain])
	n = await _again(e, sid)
	_foes_off(n)
	await _spring(n, way)
	was_down = n.stands("down")
	lv.action_toggle_dungeon()
	await _frames(10)
	_ok(was_down and Moments.stands(SiteDungeonSave.of(lv.session), sid, p, "up"), "TG7 %s: out of the place, and it is up when he comes back" % way)
