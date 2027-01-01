extends "res://scenes/valley/tests/test_site_moments_played.gd"
## The captive by the keys in the living valley (moment_captive.gd): in by the mouth, the interact key, saved and loaded in the middle.
##   CG1  he calls; spoken to, he says where the key is; the cage offers the breaking of its hasp only after that
##   CG2  the key: not to be had from a guard who is awake, to be had from one who has not noticed, from a dead one, or off its post
##   CG3  saved and loaded with the key in hand it is his still; the cage opens by it, and he names another way
##   CG4  freed he comes along on the floor as far as he is able, stays when told to, and comes when called (`own`: walks out by himself)
##   CG5  saved and loaded he is there again; out by the mouth with him near, he is home, once, and the village has a word for it
##   CG6  the hasp broken: he is out, and they have heard it
##   CG7  one of them over him twice, and nobody between: he is dead, and it stands so when the level is built again
##   CP1  planted: he stays too far behind, and he is not home; CP2 planted: a foe beside him with the hero between does him no harm
## godot --headless --path game --script res://scenes/valley/tests/test_db_captive_played.gd [-- plays=0,1,2]


func _kinds() -> Array:
	return ["captive"]


func _foes_off(n: Live) -> void:
	for r: Dictionary in n.best.occupants:
		r.reel_t = 1.0e9


func _w(k: String) -> String:
	return Moments.words("captive/" + k)


## Until the fight's time runs again after a load, and he has been looked for.
func _till_seen(n: Live) -> void:
	for _i in 60 * 8:
		if float(n.get(&"_far")) != INF:
			return
		await _frames(1)


func _far_floor(n: Live, metres: float) -> Vector3:
	var from := n.best.world_to_cell(lv.player_actor.global_position)
	var got := from
	var off := INF
	for c: Vector3i in _cells(n):
		var d := absf(Vector3(c).distance_to(from) * Live.S - metres)
		if d < off and n.best.paths.room_at(Vector3(c)) and not n.best.paths.way(from, Vector3(c)).is_empty():
			off = d
			got = Vector3(c)
	return got


func _captive(e: Dictionary, p: Dictionary) -> void:
	var m := Moments.of(p)
	var way := String(m.play)
	print("     captive %s: a %s, in %s, the key in %s" % [way, p.kind, m.room, m.guard])
	var sid := String(p.site_id)
	var n := await _enter(e)
	if n == null:
		_ok(false, "CG1 %s: in by the mouth, and the cage is mounted" % way)
		return
	_foes_off(n)
	await _to(n, "cage", 1.5)
	await _frames(10)
	var look := lv.interact_prompt()
	var calls: bool = n.lines.has(_w("calls"))
	await _press()
	var said := n.lines[-1]
	_ok(calls and look == _w(way + "/look") and said.contains(String(n.call(&"_room", m.guard))) and not said.contains("{") and lv.interact_prompt() == _w("break"), "CG1 %s: he calls, and says where the key is" % way, "%s | %s | %s" % [look, said, lv.interact_prompt()])
	# the key
	var r: Dictionary = n.call(&"_holder")
	if way != "nail":
		r.awake = true
		var shut: bool = not (n.use_points() as Dictionary).has("key")
		r.awake = false
		_ok(not r.is_empty() and shut, "CG2 %s: no key off the belt of one who is awake" % way)
		if way == "own":
			n.best._damage_occupant(r, 1.0e5, "slash", lv.local_slot, Vector3.FORWARD, 0, "hand")
			await _frames(5)
	await _to(n, "key", 1.2)
	var kp := lv.interact_prompt()
	await _press()
	_ok(kp == _w({guard = "key_belt", nail = "key_nail", own = "key_dead"}[way]) and n.stands("key") and n.lines[-1] == _w("got_key"), "CG2 %s: and the key is his" % way, kp)
	lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "CG3 %s: loaded, he stands in the place again" % way)
		return
	_foes_off(n)
	await _to(n, "cage", 1.5)
	var up := lv.interact_prompt()
	await _press()
	said = n.lines[-1] if not n.lines.is_empty() else ""
	_ok(up == _w("unlock") and n.stands("freed") and said.begins_with(_w(way + "/free")) and said.length() > _w(way + "/free").length() + 10 and not said.contains("{"), "CG3 %s: loaded, the key opens the cage, and he names another way" % way, "%s | %s" % [up, said])
	if way == "own":
		var t0 := n.best.sim_time
		for _i in 60 * 90:
			await _frames(1)
			if n.stands("gone"):
				break
		_ok(n.stands("gone") and (n.use_points() as Dictionary).is_empty(), "CG4 own: he walks out by himself in %.0f s" % (n.best.sim_time - t0))
		lv.action_quick_save(true)
		n = await _reload()
		_ok(n != null and n.stands("gone") and n.get(&"him") == Vector3.INF, "CG5 own: loaded, he is gone")
		_town(sid, p, "gone")
		return
	# he comes along
	var goal := _far_floor(n, 12.0)
	vw.teleport_player(lv.player_actor, n.best.cell_to_world(goal) + Vector3(0, 0.05, 0))
	await _frames(2)
	await _till_seen(n)
	var d0 := float(n.get(&"_far"))
	await _frames(60 * (30 if way == "nail" else 14))
	var d1 := float(n.get(&"_far"))
	_ok(d1 < 2.6 and n.best.paths.room_at(n.get(&"him"), 1), "CG4 %s: he comes along on the floor (%.1f m, then %.1f)" % [way, d0, d1])
	await _to(n, "him", 1.2)
	var stay := lv.interact_prompt()
	await _press()
	var stood: Vector3 = n.get(&"him")
	vw.teleport_player(lv.player_actor, n.best.cell_to_world(_far_floor(n, 7.0)) + Vector3(0, 0.05, 0))
	await _frames(120)
	_ok(stay == _w("stay") and stood == n.get(&"him") and lv.interact_prompt() != _w("come"), "CG4 %s: told to wait, he waits" % way, stay)
	await _to(n, "him", 1.2)
	var come := lv.interact_prompt()
	await _press()
	_ok(come == _w("come") and not bool(n.get(&"waits")), "CG4 %s: and comes when he is told to" % way, come)
	lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "CG5 %s: loaded, he stands in the place again" % way)
		return
	_foes_off(n)
	await _till_seen(n)
	_ok(n.stands("freed") and float(n.get(&"_far")) < 4.0, "CG5 %s: loaded, he is there" % way, "%.1f" % float(n.get(&"_far")))
	n.set(&"_far", 60.0)                          # CP1
	n.goes_out(false)
	_ok(not n.stands("out"), "CP1 %s planted: too far behind, and he is not home" % way)
	await _frames(30)
	lv.action_toggle_dungeon()
	await _frames(10)
	var save := SiteDungeonSave.of(lv.session)
	_ok(Moments.stands(save, sid, p, "out"), "CG5 %s: out by the mouth with him near, and he goes home" % way)
	_town(sid, p, "out")
	if way == "guard":
		await _broken(e, p)


func _town(sid: String, p: Dictionary, how: String) -> void:
	var roster := {plans_by_site_id = {sid: p}, near_by_site_id = {sid: {name = "Ashford"}}}
	var w := Moments.town_word(SiteDungeonSave.of(lv.session), roster, "Ashford", func(_k: String) -> bool: return false)
	_ok(String(w.get("text", "")) != "" and not String(w.text).contains("{") and String(w.key).ends_with(how), "CG5 %s: the village has a word for it" % how, str(w))


## The same place as it was before anybody came: the hasp, and what comes of it.
func _broken(e: Dictionary, p: Dictionary) -> void:
	var sid := String(p.site_id)
	var save := SiteDungeonSave.of(lv.session)
	for how: String in ["key", "freed", "out"]:
		Moments._drop(save, sid, Moments.tag("captive", how))
	vw.site_dungeons._drain(int(e["slot"]))
	vw.site_dungeons.unmount(int(e["slot"]))
	var n := await _enter(e)
	if n == null:
		_ok(false, "CG6 in by the mouth again")
		return
	_foes_off(n)
	await _to(n, "cage", 1.5)
	await _press()
	await _press()
	var roused := (n.best.occupants as Array).filter(func(r: Dictionary) -> bool: return bool(r.alive) and (r.has("hark") or int(r.get("called_slot", -1)) >= 0)).size()
	_ok(n.stands("forced") and not n.stands("freed") and n.lines[-1] == _w("broke") and roused > 0, "CG6 the hasp is off, he is out, and %d of them have heard it" % roused)
	var foe: Dictionary = {}
	for r: Dictionary in n.best.occupants:
		if bool(r.alive) and not r.has("post") and not r.has("db_boss"):
			foe = r
			break
	await _frames(5)
	n.set(&"waits", true)
	foe.awake = true
	foe.cell = n.get(&"him")
	await _to(n, "him", 1.0)
	for _i in 60 * 7:
		foe.cell = n.get(&"him")
		foe.awake = true
		await _frames(1)
	_ok(not n.stands("dead") and int(n.get(&"hurt")) == 0, "CP2 planted: with the hero beside him nobody does him harm")
	vw.teleport_player(lv.player_actor, n.best.cell_to_world(_far_floor(n, 8.0)) + Vector3(0, 0.05, 0))
	for _i in 60 * 7:
		foe.cell = n.get(&"him")
		foe.awake = true
		await _frames(1)
		if n.stands("dead"):
			break
	_ok(n.stands("dead") and n.lines.has(_w("hit")) and n.lines[-1] == _w("dead"), "CG7 one of them over him, and he falls")
	lv.action_quick_save(true)
	n = await _reload()
	_ok(n != null and n.stands("dead") and (n.use_points() as Dictionary).is_empty(), "CG7 and it stands so when he comes back")
	_town(sid, p, "dead")
