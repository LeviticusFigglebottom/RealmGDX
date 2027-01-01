extends SceneTree
## The great moments of a dungeon played by the keys in the living valley (SiteMomentsLive, docs/cloud/db/MOMENTS.md): in by the mouth, the
## interact key at the thing, a save and a load by the game's own keys in the middle of it. For each way the dead get up:
##   MG1  before: the heaps lie, the sign is read, the gift says what it is
##   MG2  the gift taken: it is in the pack, and they get up as that way has it (stand where they lay; each as he goes by; they come to him)
##   MG3  saved and loaded in the middle: the grave is empty, they are up (or lie in wait), nothing is given twice
##   MG4  laid back: out of the pack, on the grave again, and every one lies down; loaded once more it stands so
##   MG5  a heap struck to pieces before never rises, nor after the level is built again
## and for each way a gallery comes down:
##   GG1  he goes in from the near end, the sign is read, and the roof holds
##   GG2  it falls as that way has it (when he is through; when he runs, and not when he walks; when the wedge is out), three breaths
##        after it groaned, and he is beside it, alive
##   GG3  the rubble lies between the two ends: his own body does not pass, a foe's way leads round; he can still walk to the way out
##   GG4  saved and loaded: it lies there
##   GP1  planted: walked through at a walk, and GG2 of `walk` is red
## and for each way the water rises:
##   WG1  the sign is read; the gift is out of reach (or lies under water), and the wheel says what it does
##   WG2  the water comes, and he swims up onto the ledge by W and Space (`low`: it goes, and the bones get up)
##   WG3  the gift is in the pack; saved and loaded the room stands as he left it, and it is given once
##   WG4  he goes out by a door of the room with the water standing
##   WP1  planted: without the water he does not get onto the ledge
##   MP1  planted: nobody is woken, and MG2 is red
## godot --headless --path game --script res://scenes/valley/tests/test_site_moments_played.gd [-- plays=0,1,2 kinds=graves,gallery,water]

const Moments := preload("res://world/dungeons/db/site_moments.gd")
const Live := preload("res://world/dungeons/db/site_moments_live.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 200000

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []
var lv: LivingValley = null
var vw: ValleyWorld = null


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		if lv != null and lv.player_actor != null and lv.player_actor.vitals != null:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp      # (this proves what the key does, not that he lives)
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("moments_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _find(site_id: String, play: int, moment := "graves") -> Dictionary:
	var knobs := DungeonRoster.resolve_knobs({})
	var kinds: Array = Moments.rules(moment).kinds
	for n in 60:
		var rec := SiteDungeonRecord.from_dict({site_id = site_id, seed = 1000 + n * 37, kind = kinds[(n + play) % kinds.size()], tier = 2})
		rec["size"] = "delve"
		rec["moment"] = {kind = moment, play = play}
		var p := SiteDungeonPlanner.plan(rec, knobs)
		if not Moments.of(p).is_empty() and int(Moments.of(p).level) == 0 and (moment != "graves" or (Moments.of(p).heaps as Array).size() > 1):
			return p
	return {}


func _here() -> Live:
	var s := lv.site_dungeon_slot_here()
	return Live.here(vw.site_dungeons.state(s)) as Live if s >= 0 else null


func _enter(e: Dictionary) -> Live:
	if lv._in_dungeon:
		lv.action_toggle_dungeon()
		await _frames(10)
	var mouth: Vector2 = e["mouth"]
	var to := ((e["pos"] as Vector2) - mouth).normalized()
	vw.teleport_player(lv.player_actor, Vector3(mouth.x - to.x * 0.5, vw.ground_y_at(mouth.x, mouth.y) + 0.4, mouth.y - to.y * 0.5))
	while vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	await _press()
	await _frames(20)
	return _here()


func _press() -> void:
	lv.action_context_interact()
	await _frames(3)
	while SiteDescent.is_waiting(lv):
		await physics_frame


## Beside the point `id`, on floor, turned to it.
func _to(n: Live, id: String, off := 1.3) -> void:
	var at := n.at(id)
	var best := at
	var least := INF
	for c: Vector3i in SitePostsLive.here(vw.site_dungeons.state(n.slot)).reach() if SitePostsLive.here(vw.site_dungeons.state(n.slot)) != null else _cells(n):
		var w := vw.site_dungeons.cell_world(n.slot, Vector3(c) + Vector3(0.5, 0.3, 0.5))
		var d := absf(w.distance_to(at) - off)
		if absf(w.y - at.y) < 0.8 and d < least:
			least = d
			best = w
	vw.teleport_player(lv.player_actor, best + Vector3(0, 0.05, 0))
	lv.player_actor.face_yaw = atan2(at.x - best.x, at.z - best.z)
	await _frames(4)


func _cells(n: Live) -> Dictionary:
	var out := {}
	for col: Vector2i in n.best._stand_cols:
		for y: int in n.best._stand_cols[col]:
			out[Vector3i(col.x, y, col.y)] = true
	return out


func _count(n: Live, what: Callable) -> int:
	return (n.laid.heaps as Array).filter(func(id: String) -> bool: return bool(what.call(n._rec(id)))).size()


static func lies(r: Dictionary) -> bool:
	return not bool(r.get("alive", true)) and bool(r.get("dormant", false)) and not bool(r.waking)


static func up(r: Dictionary) -> bool:
	return bool(r.get("alive", false))


func _others_still(n: Live) -> void:
	for r: Dictionary in n.best.occupants:
		if not (n.laid.heaps as Array).has(String(r.id)):
			r.reel_t = 1.0e9


func _reload() -> Live:
	lv.action_quick_load(true)
	vw = lv.world
	vw.arrival_timeout_s = 280.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and (SiteDescent.is_waiting(lv) or vw.is_held(lv.player_actor) or lv.site_dungeon_slot_here() < 0):
		await physics_frame
	await _frames(10)
	return _here()


func _gifts(p: Dictionary) -> int:
	return SiteLoot.ledger_of(lv.session, lv.local_slot).list_items(lv.local_slot).filter(func(it: ItemModel) -> bool: return String(SiteLootGrant.meta(it).get("id", "")) == String(Moments.of(p).gift)).size()


## Those this suite plays (a kind with a suite of its own extends this one).
func _kinds() -> Array:
	return ["graves", "gallery", "water"]


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	vw = lv.world
	vw.arrival_timeout_s = 280.0
	var reader := ValleySiteDungeons.new(vw)
	var ents: Array = (vw.region.design.entrances as Array).filter(func(x: Dictionary) -> bool:
		var s := reader.site_for_slot(int(x["slot"]))
		return not s.is_empty() and String((s.plan as Dictionary).get("preset", "")) == "")
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var plays := PackedInt32Array([0, 1, 2])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plays="):
			plays = PackedInt32Array(Array(a.trim_prefix("plays=").split(",")).map(func(s: String) -> int: return s.to_int()))
	var kinds: Array = _kinds()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			kinds = Array(a.trim_prefix("kinds=").split(","))
	var turns: Array = []
	for k: String in kinds:
		for play: int in plays:
			turns.append([k, play])
	for ti: int in turns.size():
		var play: int = turns[ti][1]
		var e: Dictionary = ents[ti % ents.size()]
		var sid := String(reader.site_for_slot(int(e["slot"])).site_id)
		var p := _find(sid, play, String(turns[ti][0]))
		if p.is_empty():
			_ok(false, "a place for the way %d" % play)
			continue
		if lv._in_dungeon:
			lv.action_toggle_dungeon()
			await _frames(10)
		if vw.site_dungeons != null:
			vw.site_dungeons._drain(int(e["slot"]))
			vw.site_dungeons.unmount(int(e["slot"]))
		(ValleySiteDungeons.new(vw).roster().plans_by_site_id as Dictionary)[sid] = p
		await call("_" + String(turns[ti][0]), e, p)
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _graves(e: Dictionary, p: Dictionary) -> void:
	var m := Moments.of(p)
	var way := String(m.play)
	print("     %s: a %s, the gift in %s, the heaps in %s" % [way, p.kind, m.room, m.heaps])
	var n := await _enter(e)
	if n == null:
		_ok(false, "MG1 %s: in by the mouth, and the moment is mounted" % way)
		return
	_others_still(n)
	var all := (n.laid.heaps as Array).size()
	await _to(n, "sign")
	var look := lv.interact_prompt()
	await _press()
	var read: bool = n.lines.has(Moments.words("graves/%s/sign" % way))
	await _to(n, "gift")
	_ok(_count(n, lies) == all and look == Moments.words("graves/%s/look" % way) and read and lv.interact_prompt() == Moments.words("graves/take", n._gift()),
		"MG1 %s: %d heaps lie, the sign is read, and the gift says what it is" % [way, all], "%s | %s | %s" % [look, read, lv.interact_prompt()])
	# one of them broken beforehand
	var first := n._rec(String(n.laid.heaps[0]))
	n.best._break_bones(first, "smashed", lv.local_slot)
	await _frames(4)
	await _press()
	await _frames(20)
	var line := n.lines[-1]
	var quiet := _count(n, func(r: Dictionary) -> bool: return lies(r) and not bool(r.bones_broken)) if way == "pass" else 0
	if way == "pass":
		var r2 := n._rec(String(n.laid.heaps[1]))
		vw.teleport_player(lv.player_actor, n.best.cell_to_world(r2.cell as Vector3) + Vector3(1.2, 0.1, 0.0))
	await _frames(60 * 4)
	var risen := _count(n, up)
	var least := 1 if way == "pass" else all - 1
	_ok(_gifts(p) == 1 and line == Moments.words("graves/%s/took" % way) and risen >= least and (way != "pass" or quiet == all - 1),
		"MG2 %s: it is in the pack, and %d of %d get up" % [way, risen, all], "%s, quiet %d" % [line, quiet])
	_ok(not up(first) and bool(first.bones_broken), "MG5 %s: the one struck to pieces beforehand does not" % way)
	if way == "stand":
		var far := (n.laid.heaps as Array).map(func(id: String) -> float: return (n._rec(id).cell as Vector3).distance_to(n._rec(id).home as Vector3) * Live.S)
		_ok(far.max() < 9.0, "MG2 stand: they stay where they stand between him and the door", str(far))
	elif way == "come":
		await _to(n, "gift")
		await _frames(60 * 10)
		var gap := INF
		for id: String in n.laid.heaps:
			if up(n._rec(id)):
				gap = minf(gap, n.best.cell_to_world(n._rec(id).cell as Vector3).distance_to(lv.player_actor.global_position))
		_ok(gap < 4.0, "MG2 come: they come to him at the grave (%.1f m)" % gap)
	# saved in the middle
	await _to(n, "gift")
	var sv := lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "MG3 %s: loaded, he stands in the place again" % way, str(sv.get("error", "")))
		return
	_others_still(n)
	var there := _count(n, up if way != "pass" else func(r: Dictionary) -> bool: return up(r) or lies(r))
	_ok(bool(sv.get("ok", false)) and n.stands("taken") and _gifts(p) == 1 and there == all - 1 and not (n.laid.heaps as Array).any(func(id: String) -> bool: return id == String(first.id) and not n._rec(id).is_empty()),
		"MG3 %s: loaded, the grave is empty, %d of them are about, the broken one is gone" % [way, there], str([n.stands("taken"), _gifts(p), all]))
	# laid back
	await _to(n, "gift")
	var back := lv.interact_prompt()
	await _press()
	await _frames(60 * 3)
	_ok(back == Moments.words("graves/back", n._gift()) and _gifts(p) == 0 and n.stands("back") and not n.stands("taken") and _count(n, up) == 0 and _count(n, lies) == all - 1,
		"MG4 %s: laid back, it is out of the pack and all lie down" % way, "%s | %d up, %d lie" % [back, _count(n, up), _count(n, lies)])
	lv.action_quick_save(true)
	n = await _reload()
	_ok(n != null and n.stands("back") and _count(n, lies) == all - 1 and lv.site_dungeon_slot_here() == int(e["slot"]), "MG4 %s: and stands so when he comes back" % way)
	if way == "stand" and n != null:             # MP1
		await _to(n, "gift")
		n._broken = {}
		var was: Array = n.laid.heaps
		n.laid.heaps = []
		await _press()
		n.laid.heaps = was
		await _frames(60 * 3)
		_ok(_count(n, up) == 0, "MP1 planted: nobody is woken, and MG2 is red")


## On the passage, `d` cells along it from its middle, looking toward its far end.
func _on(n: Live, d: float) -> void:
	var b: Dictionary = n.get(&"box")
	vw.teleport_player(lv.player_actor, n.best.cell_to_world(Vector3(b.mid as Vector3i) + (b.along as Vector3) * d) + Vector3(0, 0.05, 0))
	lv.player_actor.face_yaw = atan2((b.along as Vector3).x, (b.along as Vector3).z)
	await _frames(3)


## Along the passage from `a` to `b` cells on his own feet, `how` the sprint key's state; where he got to.
func _walk(n: Live, a: float, b: float, run := false) -> float:
	await _on(n, a)
	var box: Dictionary = n.get(&"box")
	var dir := (box.along as Vector3) * signf(b - a)
	var got := a
	for _i in 60 * 12:
		lv.player_actor.command(&"move", {"dir": dir, "sprint": run})
		for row: Dictionary in n.best._rows:
			row["gait"] = "sprint" if run else "walk"
		await _frames(1)
		got = float(n.call(&"along", lv.player_actor.global_position))
		if got == INF or (got - b) * signf(b - a) >= 0.0:
			break
	lv.player_actor.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	return got


func _gallery(e: Dictionary, p: Dictionary) -> void:
	var m := Moments.of(p)
	var way := String(m.play)
	print("     gallery %s: a %s, %s between %s and %s" % [way, p.kind, m.edge, m.a, m.b])
	var n := await _enter(e)
	if n == null:
		_ok(false, "GG1 %s: in by the mouth, and the gallery is mounted" % way)
		return
	for r: Dictionary in n.best.occupants:
		r.reel_t = 1.0e9
	await _to(n, "sign")
	var look := lv.interact_prompt()
	await _press()
	await _frames(60)
	_ok(look == Moments.words("gallery/%s/look" % way) and n.lines.has(Moments.words("gallery/%s/sign" % way)) and not bool(n.get(&"down")) and float(n.get(&"due")) < 0.0, "GG1 %s: the sign is read and the roof holds" % way, look)
	var end := Moments.RUN * 0.5 + 14.0
	match way:
		"behind":
			await _walk(n, -end, end * 0.25)
		"walk":
			var got := await _walk(n, -end, end)
			_ok(float(n.get(&"due")) < 0.0 and not bool(n.get(&"down")) and got >= end - 1.0, "GP1 walk: through at a walk, and it holds", "%.0f of %.0f" % [got, end])
			await _walk(n, end, 0.0, true)
		"strike":
			await _walk(n, -end, end)
			_ok(float(n.get(&"due")) < 0.0, "GG2 strike: it does not fall by itself")
			await _to(n, "wedge", 0.9)
			await _press()
	var due := float(n.get(&"due"))
	var t0 := n.best.sim_time
	_ok(due >= 0.0 and n.lines.has(Moments.words("gallery/groan")), "GG2 %s: it groans, and holds %.1f s yet" % [way, due - t0])
	lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
	var hp := 0.0
	for _i in 60 * 6:
		await physics_frame
		if bool(n.get(&"down")):
			hp = lv.player_actor.vitals.hp
			break
	await _frames(10)
	var side := float(n.call(&"along", lv.player_actor.global_position))
	_ok(bool(n.get(&"down")) and hp >= 1.0 and (side == INF or absf(side) >= Moments.RUN * 0.5 + 2.0) and n.stands("down"), "GG2 %s: down, and he stands beside it (%.0f cells from its middle), alive" % [way, side], "hp %.0f" % hp)
	var stuck := await _walk(n, -end, end)
	var b: Dictionary = n.get(&"box")
	var a_c := Vector3(b.mid as Vector3i) - (b.along as Vector3) * end
	var b_c := Vector3(b.mid as Vector3i) + (b.along as Vector3) * end
	var round_it := n.best.paths.way(a_c, b_c)
	var long := 0.0
	for i: int in round_it.size() - 1:
		long += round_it[i].distance_to(round_it[i + 1])
	var out_way := n.best.paths.way(b_c, n.best.world_to_cell(vw.site_dungeons._stand_world(n.slot, (vw.site_dungeons.state(n.slot).built as Dictionary).entrance_pos)))
	_ok(stuck < -Moments.RUN * 0.5 and long > end * 3.0 and not out_way.is_empty() and n.best.wall_between(n.best.cell_to_world(a_c) + Vector3.UP, n.best.cell_to_world(b_c) + Vector3.UP),
		"GG3 %s: he does not pass (%.0f), the way round is %.0f m, and the way out is open" % [way, stuck, long * Live.S], "round %d, out %d" % [round_it.size(), out_way.size()])
	lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "GG4 %s: loaded, he stands in the place again" % way)
		return
	stuck = await _walk(n, -end, end)
	_ok(bool(n.get(&"down")) and stuck < -Moments.RUN * 0.5 and not n.best.paths.way(a_c, b_c).is_empty() and (n.use_points() as Dictionary).is_empty(), "GG4 %s: loaded, it lies there" % way, "%.0f" % stuck)


## Toward `at` on his own feet or strokes, with jump, for `secs`.
func _go_at(at: Vector3, secs: float, up := true) -> void:
	for i: int in int(secs * 60.0):
		var d := (at - lv.player_actor.global_position) * Vector3(1, 0, 1)
		lv.player_actor.command(&"move", {"dir": d.normalized() if d.length() > 0.25 else Vector3.ZERO, "sprint": false})
		if up:
			lv.player_actor.command(&"swim", {"vertical": 1.0})
			if i % 40 == 0:
				lv.player_actor.command(&"jump", {})
		await _frames(1)
	lv.player_actor.command(&"move", {"dir": Vector3.ZERO, "sprint": false})


func _water(e: Dictionary, p: Dictionary) -> void:
	var m := Moments.of(p)
	var way := String(m.play)
	print("     water %s: a %s, in %s" % [way, p.kind, m.room])
	var n := await _enter(e)
	if n == null:
		_ok(false, "WG1 %s: in by the mouth, and the water is mounted" % way)
		return
	_others_still(n)
	await _to(n, "sign")
	await _press()
	var read: bool = n.lines.has(Moments.words("water/%s/sign" % way))
	var tide: LordTide = n.get(&"tide")
	var top := n.at("gift").y
	await _to(n, "works", 0.9)
	var says := lv.interact_prompt()
	_ok(read and says == Moments.words("water/%s/works" % way) and (tide.y > 1.5) == (way == "low"), "WG1 %s: the sign is read, and the thing says what it does" % way, "%s | %s | %.1f" % [read, says, tide.y])
	if way != "low":
		var foot := (Vector3(n.laid.ledge[0] as Vector3i) + Vector3(n.laid.ledge[1] as Vector3i)) * 0.5
		var mid := SitePostsLive._mid({rooms = vw.site_dungeons.state(n.slot).built.rooms, origin = vw.site_dungeons.state(n.slot).built.get("origin", Vector3i.ZERO)}, String(m.room))
		var before := foot + (Vector3(mid.x, foot.y, mid.z) - foot).normalized() * 40.0
		before.y = float(n.laid.pool[0].y)
		var start := n.best.cell_to_world(before)
		vw.teleport_player(lv.player_actor, start + Vector3.UP * 0.1)
		await _go_at(n.at("gift"), 5.0)
		_ok(lv.player_actor.global_position.y < top - 1.0 and String(lv.interact_prompt()) != Moments.words("water/take", n._gift()), "WP1 %s: without the water he does not get up there" % way, "%.1f under it" % (top - lv.player_actor.global_position.y))
		await _to(n, "works", 0.9)
		await _press()
		await _frames(60 * 14)
		vw.teleport_player(lv.player_actor, start + Vector3.UP * 1.2)
		await _go_at(n.at("gift"), 9.0)
		_ok(lv.player_actor.global_position.y > top - 0.3 and lv.interact_prompt() == Moments.words("water/take", n._gift()), "WG2 %s: the water carries him up, and he is on the ledge" % way, "%.2f under it, water %.1f, %s" % [top - lv.player_actor.global_position.y, tide.y, lv.interact_prompt()])
	else:
		await _press()
		await _frames(60 * 12)
		_ok(tide.y < 0.05 and _count(n, up) == (n.laid.heaps as Array).size(), "WG2 low: the water is gone, and the bones get up", "%.2f, %d" % [tide.y, _count(n, up)])
		await _to(n, "gift")
	await _press()
	var had := _gifts(p)
	lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "WG3 %s: loaded, he stands in the place again" % way)
		return
	_others_still(n)
	tide = n.get(&"tide")
	_ok(had == 1 and _gifts(p) == 1 and not (n.use_points() as Dictionary).has("gift") and (tide.y > 1.5) == (way == "wheel"), "WG3 %s: it is his, once; loaded, the water stands at %.1f m" % [way, tide.y], "%d, %d" % [had, _gifts(p)])
	if way != "low":
		tide.y = 2.0
		tide.to = 2.0
		var b: Dictionary = vw.site_dungeons.state(n.slot).built
		var door := Vector3.INF
		var from := ""
		for x: Dictionary in (p.levels[int(m.level)] as Dictionary).edges:
			if String(m.room) in [String(x.a), String(x.b)] and String(x.get("lock", "")) == "" and not String(x.kind) in ["secret", "oneway"]:
				from = String(x.b) if String(x.a) == String(m.room) else String(x.a)
				door = n.best.cell_to_world(Vector3((x.path[x.path.size() / 2] as Vector3i) - (b.get("origin", Vector3i.ZERO) as Vector3i)))
				break
		await _to(n, "works", 0.9)
		var way_out := n.best.paths.way(n.best.world_to_cell(lv.player_actor.global_position), n.best.world_to_cell(door))
		for c: Vector3 in way_out:
			var at := n.best.cell_to_world(c)
			for _i in 60 * 4:
				if ((at - lv.player_actor.global_position) * Vector3(1, 0, 1)).length() < 0.6:
					break
				await _go_at(at, 1.0 / 60.0, false)
		_ok(lv.player_actor.global_position.distance_to(door) < 3.0, "WG4 %s: with the water standing he goes out by the door to %s" % [way, from], "%.1f m from it" % lv.player_actor.global_position.distance_to(door))
