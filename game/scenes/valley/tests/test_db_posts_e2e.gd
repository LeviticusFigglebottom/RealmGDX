extends SceneTree
## Cloud DB: things to decide below, end to end (docs/cloud/db/POSTS.md): in the living valley with the region on (seed 1,
## as New Journey makes it), by player commands only (set down at a stand, the interact key, the crouch key's command).
## Four mouths of the region lead to generated places picked for what they hold; everything after that is play:
##   PE1 a delve: the chest with a sleeper on it says its price by how he stands; taken low he sleeps on, the find is in
##       the pack; upright he wakes
##   PE2 the fire says the hours and the watch before he agrees; three hours pass on the Chronicle and the sky alike, he
##       is mended, the watch comes, it is saved, and it stands there when the level is built again
##   PE3 a hold: the dish says what it takes; the level's eyes go dark, the box is open, the find is in the pack
##   PE4 a held room: they shoot at who stands in the open, never leave it, and do not hear one who comes low behind them
##   PE5 a den: the riddle answered spares the fight: the boss is gone, settled in the save, his hoard still to be had
##   PE6 a den: the stone does nothing until he stands under it; then it takes a quarter of his health
## Planted faults beside each. [NEEDS PC GPU REVIEW] nothing here is a look.
## godot --headless --path game --script res://scenes/valley/tests/test_db_posts_e2e.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []
var lv: LivingValley = null
var vw: ValleyWorld = null
var sd: ValleySiteDungeons = null
var keep_whole := true


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		if keep_whole and lv != null and lv.player_actor != null and lv.player_actor.vitals != null:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp      # (this proves what the key does, not that he lives)
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("db_posts_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


## A generated plan of `size` for which `test` holds, under the roster's own site id.
func _find(site_id: String, size: String, tier: int, kinds: Array, test: Callable) -> Dictionary:
	var knobs := DungeonRoster.resolve_knobs({})
	for n in 400:
		var rec := SiteDungeonRecord.from_dict({site_id = site_id, seed = 1000 + n * 37, kind = String(kinds[n % kinds.size()]), tier = tier})
		rec["size"] = size
		var p := SiteDungeonPlanner.plan(rec, knobs)
		if test.call(SitePosts.of(p)):
			return p
	return {}


func _stand(at: Vector3) -> void:
	vw.teleport_player(lv.player_actor, at)
	await _frames(4)


func _press() -> void:
	lv.action_context_interact()
	await _frames(3)
	while SiteDescent.is_waiting(lv):
		await physics_frame


func _crouch(on: bool) -> void:
	lv.player_actor.command(&"crouch", {"on": on})
	await _frames(4)


func _things() -> int:
	return SiteLoot.ledger_of(lv.session, lv.local_slot).list_items(lv.local_slot).size()


func _enter(e: Dictionary) -> SitePostsLive:
	if lv._in_dungeon:
		lv.action_toggle_dungeon()
		await _frames(10)
	var m: Vector2 = e["mouth"]
	var to := ((e["pos"] as Vector2) - m).normalized()
	vw.teleport_player(lv.player_actor, Vector3(m.x - to.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to.y * 0.5))
	while vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	await _press()
	await _frames(20)
	return SitePostsLive.here(vw.site_dungeons.state(int(e["slot"])))


## A body as it stands before it knew of him.
static func _forget(rec: Dictionary) -> void:
	rec.merge({awake = false, hurt_by_slot = -1, special = "", hold_t = 0.0, called_slot = -1, hunt = {}, seen_t = -1.0}, true)
	rec.erase("special_s")
	rec.erase("last_hero")
	(rec.ai as MonsterAI).state = &"idle"
	(rec.ai as MonsterAI).target_slot = -1


func _hold_all(best: DungeonBestiary, but := "") -> void:
	for r: Dictionary in best.occupants:
		if String(r.id) != but:
			r.reel_t = 1.0e9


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
	if vw == null or vw.region == null:
		_ok(false, "the valley is up with the region on")
		_end()
		return
	vw.arrival_timeout_s = 280.0
	var reader := ValleySiteDungeons.new(vw)
	var roster := reader.roster()
	var ents: Array = (vw.region.design.entrances as Array).filter(func(x: Dictionary) -> bool: return not reader.site_for_slot(int(x["slot"])).is_empty())
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var want: Array = [
		["delve", 3, ["crypt", "ruin_hideout", "warren", "mine"], func(o: Dictionary) -> bool:
			return (o.price as Array).any(func(p: Dictionary) -> bool: return p.kind == "sleeper" and int(p.level) == 1) and (o.rests as Array).any(func(r: Dictionary) -> bool: return int(r.level) == 1)],
		["hold", 1, ["catacomb", "ruin_hideout", "sewer", "warren", "oubliette", "mine", "crypt"], func(o: Dictionary) -> bool:
			return o.price[0].kind == "light" and (o.held as Array).any(func(h: Dictionary) -> bool: return bool(h.shoots) and int(h.level) == 0)],
		["den", 1, ["crypt", "cult_shrine"], func(o: Dictionary) -> bool: return String(o.den.get("kind", "")) == "riddle"],
		["den", 1, ["cave", "lair", "crypt"], func(o: Dictionary) -> bool: return String(o.den.get("kind", "")) == "trap"]]
	var es: Array = []
	for i in want.size():
		var sid := String(reader.site_for_slot(int(ents[i % ents.size()]["slot"])).site_id)
		var p := _find(sid, want[i][0], want[i][1], want[i][2], want[i][3])
		if p.is_empty():
			_ok(false, "a %s that holds what is asked is found" % want[i][0])
			_end()
			return
		es.append([ents[i % ents.size()], p, sid])
		print("     slot %d: %s %s, %s" % [int(es[i][0]["slot"]), p.kind, p.size, str(SitePosts.of(p))])
	var tell: Array[Callable] = [_delve, _hold, _riddle, _trap]
	for i in tell.size():                              # (fewer mouths than tales: the last is a new place behind the first)
		if lv._in_dungeon:
			lv.action_toggle_dungeon()
			await _frames(10)
		if vw.site_dungeons != null:
			vw.site_dungeons._drain(int(es[i][0]["slot"]))
			vw.site_dungeons.unmount(int(es[i][0]["slot"]))
		(roster.plans_by_site_id as Dictionary)[es[i][2]] = es[i][1]
		await tell[i].call(es[i][0], es[i][1])
	_end()


func _delve(e: Dictionary, plan: Dictionary) -> void:
	var slot := int(e["slot"])
	await _enter(e)
	sd = vw.site_dungeons
	_hold_all(sd.state(slot).bestiary)
	var link := ""
	for id: String in (sd.state(slot).built as Dictionary).link_points:
		if int(sd.link_target(slot, id).get("level", -1)) == 1:
			link = id
	await _stand(sd._stand_world(slot, sd.state(slot).built.link_points[link]))
	await _press()
	await _frames(20)
	var pl := SitePostsLive.here(sd.state(slot))
	if pl == null or pl.level != 1:
		_ok(false, "PE1 the stair takes him to the level with the sleeper and the fire")
		return
	var sl: Dictionary = pl.laid.sleepers[0]
	var chest: String = pl.points.keys().filter(func(k: String) -> bool: return pl.points[k].kind == "prize" and pl.points[k].room == sl.room)[0]
	var use_id := chest if bool(pl.points[chest].get("chest", false)) else "p|" + chest
	_hold_all(pl.best, String(sl.id))
	await _crouch(true)
	await _stand(sd._stand_world(slot, pl.points[chest].cell))
	var low := lv.interact_prompt()
	var shown: String = lv.hud.prompt_text() if lv.hud.is_prompt_visible() else ""
	await _crouch(false)
	var tall := lv.interact_prompt()
	await _crouch(true)
	print("     low: %s\n     tall: %s" % [low, tall])
	_ok(low == SitePosts.line("price/sleeper/low", pl._who(pl.sleeper(sl.room))) and tall == SitePosts.line("price/sleeper/tall", pl._who(pl.sleeper(sl.room))) and low != tall and shown == low,
		"PE1 the chest says what it costs, low and upright, on the HUD (%s)" % use_id)
	var n0 := _things()
	await _press()
	await _frames(150)
	var rec := pl._rec(String(sl.id))
	_ok(pl.taken(sl.room) and _things() > n0 and bool(rec.get("asleep", false)) and not bool(rec.awake), "PE1 taken low: the find is in the pack (%d, %d), and he sleeps on" % [n0, _things()])
	pl.best.rouse_keeper(lv.local_slot, lv.player_actor.global_position, sl.room)
	await _frames(170)
	_ok(not bool(rec.get("asleep", false)) and bool(rec.awake), "PE1 planted: woken as an upright hand would wake him, the check sees it")
	await _crouch(false)
	# PE2
	_hold_all(pl.best)
	await _stand(pl._at("rest"))
	for r: Dictionary in pl.best.occupants:
		if bool(r.alive) and bool(r.awake):
			_forget(r)
	await _frames(2)
	keep_whole = false
	lv.player_actor.vitals.hp = 10.0
	var words := lv.interact_prompt()
	var m0 := ValleyOrientation.visible_minute(lv)
	var t0 := int(lv.session.chronicle.call(&"get_tick"))
	_ok(words.contains(SitePostsLive.clock(m0)) and words.contains(SitePostsLive.clock(m0 + 180)) and words.contains("watch"), "PE2 the fire says the hours and the watch before he agrees", words)
	lv.action_context_interact()
	var w0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - w0 < 120000 and (ValleyPassage.is_running(lv) or pl.lines.is_empty() or not pl.lines.back().contains(SitePostsLive.clock(m0 + 180))):
		await process_frame
	var hp := float(lv.player_actor.vitals.hp)
	keep_whole = true
	var m1 := ValleyOrientation.visible_minute(lv)
	_ok(absi(m1 - m0 - 180) <= 1 and _agree(t0), "PE2 three hours on the Chronicle (%d ticks) and on the sky (%.2f h)" % [int(lv.session.chronicle.call(&"get_tick")) - t0, lv.atmosphere_rig.get_hour()])
	lv.atmosphere_rig.set_hour(fposmod(lv.atmosphere_rig.get_hour() + 5.0, 24.0), lv.atmosphere_rig.is_clock_held())
	_ok(not _agree(t0), "PE2 planted: a sky moved by itself is caught")
	ValleyOrientation.sky_to_chronicle(lv)
	_ok(hp > lv.player_actor.vitals.max_hp * 0.6, "PE2 he is mended (%.0f)" % hp)
	var watch: Array = (pl.laid.watches[0].ids as Array).map(func(id: String) -> Dictionary: return pl._rec(id))
	await _frames(240)
	_ok(watch.all(func(r: Dictionary) -> bool: return bool(r.alive)) and watch.any(func(r: Dictionary) -> bool: return bool(r.awake)), "PE2 the next watch (%d) has come to the light" % watch.size())
	_ok((pl.laid.watches[1].ids as Array).all(func(id: String) -> bool: return not bool(pl._rec(id).alive)), "PE2 planted: the watch of a rest nobody took stays away")
	var save := SiteDungeonSave.of(lv.session)
	var copy := SiteDungeonSave.new()
	copy.load_shared_dict(JSON.parse_string(JSON.stringify(save.save_shared_dict())))
	_ok(SitePostsSave.rests(copy, String(plan.site_id), 1) == 1, "PE2 the rest is in the save")
	sd.unmount(slot)
	vw.site_dungeon_slot(slot, 1)
	var again := SitePostsLive.here(sd.state(slot))
	_ok(again != null and (again.laid.watches[0].ids as Array).all(func(id: String) -> bool: return bool(again._rec(id).alive)) and (again.laid.watches[1].ids as Array).all(func(id: String) -> bool: return not bool(again._rec(id).alive)),
		"PE2 built again, that watch stands on the level and the next does not")


## The sky and the Chronicle show the same time, and it has moved three hours (whole Chronicle steps, the rest owed).
func _agree(t0: int) -> bool:
	var t := int(lv.session.chronicle.call(&"get_tick"))
	var sky := int(lv.atmosphere_rig.get_hour() * 60.0)
	var off := posmod(sky - posmod(t, 1440) + 720, 1440) - 720
	return t - t0 >= 120 and t - t0 <= 240 and absi(off) <= 60


func _hold(e: Dictionary, _plan: Dictionary) -> void:
	var pl := await _enter(e)
	var slot := int(e["slot"])
	var price: Dictionary = (pl.posts.price as Array).filter(func(p: Dictionary) -> bool: return p.kind == "light")[0]
	var h: Dictionary = pl.laid.held[0]
	_hold_all(pl.best)
	# PE4 first: the light is still there
	var bow := {}
	for id: String in h.ids:
		if pl._rec(id).has("post") and bool(pl._rec(id).post.bow):
			bow = pl._rec(id)
	for id: String in h.ids:
		pl._rec(id).reel_t = 0.0
	# in the open before them, as far off as the room lets him, on their side of the door
	var me: Vector3 = bow.cell
	var spot := Vector3.INF
	var bd := -1.0
	for c: Vector3i in SiteDungeonOccupants._cells_by_room(pl.built().rooms, [h.room], pl.reach(), pl.built().origin)[h.room]:
		var v := Vector3(c)
		var f := (v - me).normalized().dot(Vector3(sin(float(bow.yaw)), 0.0, cos(float(bow.yaw))))
		if f > 0.5 and v.distance_to(me) > bd and not pl.best.wall_between(me, v):
			bd = v.distance_to(me)
			spot = v
	await _stand(pl.best.cell_to_world(spot))
	var shots := [0]
	var out_of := [0]
	var last := -1.0
	for _i in 60 * 8:
		await _frames(1)
		if float((bow.get("loosed", {}) as Dictionary).get("t", -1.0)) != last:
			last = float(bow.loosed.t)
			shots[0] += 1
		for id: String in h.ids:
			out_of[0] += int(bool(pl._rec(id).alive) and pl._rec(id).has("post") and not PostHold.inside(pl._rec(id).post, pl._rec(id).cell))
	_ok(bd * SitePostsLive.S < 3.3 or shots[0] > 0, "PE4 they shoot at who stands in the open (%.1f m, %d arrows)" % [bd * SitePostsLive.S, shots[0]], str({awake = bow.awake, state = (bow.ai as MonsterAI).state, reel = bow.reel_t, special = bow.special, cell = bow.cell, post = bow.get("post", {}), t = pl.best.sim_time, spot = spot, him = pl.best.world_to_cell(lv.player_actor.global_position)}))
	_ok(pl.lines.any(func(l: String) -> bool: return l == SitePosts.line("held/met_bow", pl._who(bow))), "PE4 he is told that they keep it, and that there is another way")
	await _stand(sd._stand_world(slot, pl.built().rooms[h.round].centre))
	for _i in 60 * 6:
		await _frames(1)
		for id: String in h.ids:
			out_of[0] += int(bool(pl._rec(id).alive) and pl._rec(id).has("post") and not PostHold.inside(pl._rec(id).post, pl._rec(id).cell))
	_ok(out_of[0] == 0, "PE4 nobody took a step out of the room they keep")
	_ok(not PostHold.may_step({post = bow.post}, bow.cell, Vector3(bow.post.hi) + Vector3(20.0, 0.0, 0.0)), "PE4 planted: a step past the edge is refused")
	for id: String in h.ids:
		_forget(pl._rec(id))
		pl._rec(id).yaw = SitePostsLive._yaw(pl._rec(id).cell, h.face)
	await _crouch(true)
	var back := -Vector3(sin(float(bow.yaw)), 0.0, cos(float(bow.yaw)))
	var row := {slot = 0, actor = lv.player_actor, gait = "sneak"}
	lv.player_actor.global_position = pl.best.cell_to_world(bow.cell) + back * 1.6
	var heard_low := PostHold.wake(pl.best, bow, row, 9.0)
	row.gait = "run"
	var heard_run := PostHold.wake(pl.best, bow, row, 9.0)
	lv.player_actor.global_position = pl.best.cell_to_world(bow.cell) - back * 1.6
	row.gait = "sneak"
	_ok(heard_low < 1.6 and heard_run > 1.6 and PostHold.wake(pl.best, bow, row, 9.0) == 9.0, "PE4 one who comes low behind them is not heard at 1.6 m; planted: at a run, or before their eyes, he is")
	await _crouch(false)
	# PE3
	_hold_all(pl.best)
	var dish := "light:" + String(price.room)
	await _stand(pl._at(dish))
	var words := lv.interact_prompt()
	_ok(words == SitePosts.line("price/light/pay"), "PE3 the dish says what it takes", words)
	var prize: String = pl.points.keys().filter(func(k: String) -> bool: return pl.points[k].kind == "prize" and pl.points[k].room == price.room)[0]
	_ok(pl.prompt(prize) == SitePosts.line("price/light/prize"), "PE3 the box says how else it opens")
	await _press()
	_ok(SitePostsSave.has(SiteDungeonSave.of(lv.session), pl.site_id, "dark:L00") and pl.best.occupants.all(func(r: Dictionary) -> bool: return r.has("post_dark")) and pl.prompt(prize) == SitePosts.line("price/light/open"),
		"PE3 the level is dark for good, and the box lies open")
	var n0 := _things()
	await _stand(sd._stand_world(slot, pl.points[prize].cell))
	await _press()
	_ok(pl.taken(price.room) and _things() > n0, "PE3 the find is in the pack (%d, %d)" % [n0, _things()])
	var n1 := _things()
	await _press()
	var o: Dictionary = pl.best.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive) and not r.has("post"))[0]
	pl._call(o, 0)
	var was := int(o.called_slot)
	pl.best.sim_time += 26.0
	pl.step()
	_ok(was == 0 and int(o.called_slot) == -1, "PE3 who is called by a noise looks for a while, not for ever (planted: before the while is over he still does)")
	_ok(_things() == n1, "PE3 planted: a second hand in the box finds nothing")


func _riddle(e: Dictionary, plan: Dictionary) -> void:
	var pl := await _enter(e)
	_hold_all(pl.best)
	await _stand(pl._at("ask"))
	_ok(lv.interact_prompt() == SitePosts.line("den/riddle/ask"), "PE5 the wall has something to read")
	await _press()
	print("     %s" % str(pl.lines))
	_ok(pl.lines.any(func(l: String) -> bool: return l.begins_with(String(pl.points.ask.q)) and l.contains(SitePosts.line("den/riddle/rule"))), "PE5 the question and its rule are read before he answers")
	_ok(not pl._boss().is_empty() and not SiteDungeonSave.of(lv.session).boss_settled(plan.site_id), "PE5 planted: before the answer the boss is there")
	await _stand(pl._at("answer:0"))
	_ok(lv.interact_prompt().contains(String(pl.points["answer:0"].answer)), "PE5 the stone says its answer", lv.interact_prompt())
	await _press()
	_ok(pl._boss().is_empty() and SiteDungeonSave.of(lv.session).boss_settled(plan.site_id), "PE5 answered well: he is gone, and it is settled in the save")
	await _stand(pl._at("ask"))
	_ok(not pl.use_points().has("answer:1"), "PE5 one try: the stones are only stones now")


func _trap(e: Dictionary, _plan: Dictionary) -> void:
	var pl := await _enter(e)
	_hold_all(pl.best)
	await _stand(pl._at("rope"))
	var b := pl._boss()
	_ok(lv.interact_prompt() == SitePosts.line("den/trap/far"), "PE6 planted: nobody under it, and it says so", lv.interact_prompt())
	var hp0 := float((b.ai as MonsterAI).hp)
	b.cell = pl.best.world_to_cell(sd._stand_world(int(e["slot"]), pl.points.rope.mark))
	await _frames(2)
	_ok(lv.interact_prompt() == SitePosts.line("den/trap/under"), "PE6 he stands under it: the prompt says so")
	await _press()
	var hp1 := float((b.ai as MonsterAI).hp)
	_ok(hp1 < hp0 * 0.85 and hp1 > 0.0 and SitePostsSave.den_said(SiteDungeonSave.of(lv.session), pl.site_id) == "hit", "PE6 the stone takes a quarter of him (%.0f, %.0f), once" % [hp0, hp1])


func _end() -> void:
	if lv != null and is_instance_valid(lv):
		root.remove_child(lv)
		lv.free()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
