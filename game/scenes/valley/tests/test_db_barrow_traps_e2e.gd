extends "res://scenes/valley/tests/test_db_barrow_e2e.gd"
## Cloud DB (docs/cloud/db/HOME_SITE.md, rows A55 and V55): the barrow's two traps and its secret as a player meets them,
## from New Journey, by keys (W with the camera turned, the mouse, the interact key where the HUD shows words). The region
## is off. The other lodgers and the king are held still: they have their own tests.
##   TE1  he goes from hall to hall and looks about him in each: the web is told before he is near it, the husk before he is in
##   TE2  E takes a stone from the heap, the mouse throws it at the web: a spider drops there, dazed, and he is unhurt; what
##        he held before is in his hand again
##   TE3  the same place again from the save: his blade cuts the web and the thread, by E and its words, and he stands under
##        the spider unhurt
##   TE4  the words scratched in the entrance hall name a hall and a wall; E at that wall turns it; what is behind is his
##   TE5  Continue: web and thread stay cut, the wall stands open, the place behind it is empty, the mace is in his pack
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_db_barrow_traps_e2e.gd

var saves := ""


func _t() -> DbBarrowTraps:
	return lv.world.barrow.traps


func _up() -> int:
	return _t().drops.filter(func(d: Dictionary) -> bool: return bool(_best().find(String(d.occupant)).get("lurk", false))).size()


## He does not walk into silk: the way he takes goes round every web that still hangs.
func _walk(to: Vector3, stop := 0.6, until := Callable()) -> bool:
	var ways := _best().paths
	var kept: Array[String] = []
	for w: Dictionary in _t().webs:
		if not bool(w.spent):
			var side := Vector3i(absi((w.into as Vector3i).z), 0, absi((w.into as Vector3i).x)) * int(w.half)
			var along := (w.into as Vector3i).abs() * 6
			ways.shut_door("walk:" + String(w.id), (w.at as Vector3i) - side - along, (w.at as Vector3i) + side + along + Vector3i(0, 40, 0))
			kept.append("walk:" + String(w.id))
	var there: bool = await super(to, stop, until)
	for id: String in kept:
		ways.open_door(id)
	return there


## He stands and looks about him, a turn of the camera.
func _look_round(until: Callable) -> void:
	for k in 8:
		if until.call():
			return
		p.look_at(_me() + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)) * 6.0 + Vector3(0.0, 1.4, 0.0))
		await p.frames(16)


func _hold_the_rest() -> void:
	for rec: Dictionary in _best().occupants:
		if String(rec.species) != String(DbBarrowTraps.rules().species):
			rec.hold_t = 1.0e9
			rec["wake_m"] = 0.0


## The save at `path` in a scene of its own, as Continue does it.
func _again(path: String) -> void:
	var old := lv
	old.prepare_for_teardown()
	if p.j.get("launcher") != null and is_instance_valid(p.j.launcher):
		var lch: Node = p.j.launcher
		p.j.launcher = null
		lch.get_parent().remove_child(lch)
		lch.free()
	else:
		root.remove_child(old)
		old.free()
	await process_frame
	lv = (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = saves
	lv.prefs_dir = saves
	lv.enable_autosave = false
	lv.apply_session_config({"save_path": path, "enable_autosave": false})
	root.add_child(lv)
	p.v = lv
	for _i in 40:
		await physics_frame
	_hold_the_rest()


func _save_as(file: String) -> String:
	lv.quick_save_base = saves.path_join(file)
	var r: Dictionary = lv.action_quick_save(true)
	return saves.path_join(file) if bool(r.get("ok", false)) else ""


func _w(c: Vector3i) -> Vector3:
	return lv.world.barrow._stand_world(0, c)


## E, where the HUD shows words with `has` in them.
func _press(has: String) -> String:
	await p.frames(12)
	var words := p.hud_prompt()
	if words.contains(has):
		await p.key("E")
		await p.frames(12)
	return words


func _said(key: String, since := 0) -> bool:
	return _toasted(String(DbBarrowTraps.words()[key]).left(40), since)


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	p = QP.new(self, "db_barrow_traps")
	if not await p.boot():
		_ok(false, "TE0 New Journey")
		_end()
		return
	lv = p.v
	saves = OS.get_user_data_dir().path_join("db_barrow_traps")
	DirAccess.make_dir_recursive_absolute(saves)
	await _to_the_mouth()
	await p.key("E")
	await p.frames(30)
	var here := lv.world.barrow
	if not lv._in_dungeon or here.traps == null or here.secret == null:
		_ok(false, "TE0 down in the barrow, with its traps and its secret")
		_end()
		return
	_hold_the_rest()
	print("    seed %s, webs %d, spiders %d, the secret off %s" % [str(_best().dungeon_seed), here.traps.webs.size(), here.traps.drops.size(), str(here.secret.at.host)])

	# TE1: from hall to hall, the nearest first, looking where he goes
	var plan := lv.world.dungeon_built["plan"] as DungeonGrammar.Plan
	var near := DbBarrowTraps._before(plan, here.traps.hall)
	var halls: Array = near.keys()
	halls.sort_custom(func(a: String, b: String) -> bool: return int(near[a]) < int(near[b]) if int(near[a]) != int(near[b]) else a < b)
	var told := func() -> bool: return _said("web_seen")
	for h: String in halls:
		if told.call():
			break
		var r: Dictionary = here.found.rooms[h]
		await _walk(_w((r.lo + r.hi) / 2 * Vector3i(1, 0, 1) + Vector3i(0, int(r.floor_y), 0)), 1.5, told)
		await _look_round(told)
	var w: Dictionary = {}
	for x: Dictionary in _t().webs:
		if w.is_empty() or _w(x.at).distance_to(_me()) < _w(w.at).distance_to(_me()):
			w = x
	var off := _w(w.at).distance_to(_me())
	_ok(_said("web_seen") and off > 2.0 and not bool(w.spent) and lv.player_actor.hp >= lv.player_actor.max_hp, "TE1 going from hall to hall he is told of the web %.1f m before it" % off, String(w.id))
	w = _t().webs[0]
	var got := await _walk(_t().stones, 0.7)
	p.look_at(_w(w.at) + Vector3(0.0, 1.2, 0.0))
	await p.frames(5)
	var first := _save_as("first.rlmsav")
	var hp := lv.player_actor.hp

	# TE2
	var had := lv.valley_gear.gear.in_hand()
	var had_id := had.item_id if had != null else 0
	var words := await _press("stone")
	await p.frames(40)
	var stone := lv.valley_gear.gear.in_hand()
	_ok(got and words.contains("Take up a stone") and stone != null and stone.base_id == "wpn.thrown.rock", "TE2 E takes a stone from the heap into his hand", "%s, before: %s" % [words, had.base_id if had != null else "nothing"])
	var up := _up()
	p.look_at(_w(w.at) + Vector3(0.0, 1.2, 0.0))
	await p.frames(10)
	await p.click_left(3)
	await p.frames(80)
	_ok(bool(w.spent) and _said("web_lured") and _up() == up - 1 and lv.player_actor.hp >= hp, "TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt", "%d of %d hang, %.0f health" % [_up(), up, lv.player_actor.hp])
	await p.frames(60)
	var now := lv.valley_gear.gear.in_hand()
	_ok(had_id == 0 or (now != null and now.item_id == had_id), "TE2 and his own weapon is in his hand again", now.base_id if now != null else "nothing")

	# TE3
	await _again(first)
	w = _t().webs[0]
	_ok(lv._in_dungeon and not bool(w.spent) and _up() == _t().drops.size(), "TE3 the save from before: web and spiders are where they were")
	var t0 := p.toasts.size()
	got = await _walk(_w(w.at) - Vector3(w.into as Vector3i) * 1.1, 0.35)
	p.look_at(_w(w.at) + Vector3(0.0, 1.2, 0.0))
	words = await _press("Cut the web")
	_ok(words.contains("Cut the web") and bool(w.spent) and _said("web_cut", t0) and _up() == _t().drops.size(), "TE3 E cuts the web by its words, and nothing has felt it", words)
	var d: Dictionary = _t().drops[0]
	await _walk(_w(w.at) + Vector3(w.into as Vector3i) * 0.9, 0.4)
	p.look_at(_t()._husk(d))
	await p.frames(200)
	_ok(_toasted(String(DbBarrowTraps.words().drop_seen).left(30)), "TE3 from the door he is told of the husk and its thread")
	for x: Dictionary in _t().drops:
		got = await _walk(_w(x.foot), 0.5)
		words = await _press("Cut the thread")
		_ok(got and words.contains("Cut the thread") and bool(x.spent), "TE3 E cuts the thread of %s where it comes down the wall" % String(x.id), words)
	hp = lv.player_actor.hp
	await _walk(_w(d.perch), 0.6)
	await p.frames(300)
	_ok(lv.player_actor.hp >= hp and _up() == _t().drops.size(), "TE3 he stands under the spider for five seconds, and it hangs there", "%.0f health" % lv.player_actor.hp)

	# TE4: the words are where he came down
	var sec := lv.world.barrow.secret
	got = await _walk(_w(sec.at.note), 0.5)
	p.look_at(_w(sec.at.note) + Vector3(sec.at.note_wall as Vector3i))
	t0 = p.toasts.size()
	words = await _press("scratches")
	var line := String((p.toasts.back() as Dictionary).text) if p.toasts.size() > t0 else ""
	_ok(got and words.contains("scratches") and line.contains("wall turns if you lean on it"), "TE4 E reads the words scratched on the wall", line)
	got = await _walk(_w(sec.at.floor), 0.4)
	p.look_at(_w(sec.at.inside))
	var shut := not sec._open
	Input.action_press(&"move_forward")
	await p.frames(60)
	Input.action_release(&"move_forward")
	_ok(got and shut and not sec.behind(_me()), "TE4 the wall is a wall to whoever walks at it")
	words = await _press("shoulder")
	_ok(words.contains("Put your shoulder to the wall") and sec.is_open(), "TE4 E puts his shoulder to it, and it turns", words)
	await p.frames(110)
	p.look_at(_w(sec.at.inside))
	Input.action_press(&"move_forward")
	for _i in 120:
		await p.frames(1)
		if _w(sec.at.inside).distance_to(_me()) < 0.6:
			break
	Input.action_release(&"move_forward")
	t0 = p.toasts.size()
	words = await _press("Take what he kept")
	_ok(sec.behind(_me()) and words.contains("Take what he kept") and p.items().has("The Ninth Man's Mace") and _toasted("Mace", t0), "TE4 he walks in, and E gives him what lies there", String((p.toasts.back() as Dictionary).text))

	# TE5
	var last := _save_as("last.rlmsav")
	var items := p.items()
	await _again(last)
	sec = lv.world.barrow.secret
	var c := _w(sec.at.floor)
	_ok(lv._in_dungeon and _t().webs.any(func(x: Dictionary) -> bool: return bool(x.spent)) and _t().drops.all(func(x: Dictionary) -> bool: return bool(x.spent)), "TE5 Continue: the web is gone and the threads are cut")
	_ok(sec._open and sec.is_empty() and str(p.items()) == str(items), "TE5 Continue: the wall stands open, nothing more lies behind it, and the mace is in his pack")
	got = await _walk(c, 0.5)
	_ok(got and not sec.behind(_me()), "TE5 and he walks out of there by keys")
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await process_frame
	_end()
