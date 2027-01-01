extends SceneTree
## The king in the ship he was buried in (SiteHowe ship, LordShip), in a barrow the composer made.
##   SH1 he lies in her and stays lying while nobody is near; who comes near sees him sit up, stand and call before he is one to fight
##   SH2 he comes out of her by himself, onto the floor of his hall, and only then strikes; an arrow at him where he lies wakes him too
##   SH3 the mast stands through his first phases and through his dark; when that has ended it groans, and a moment later it lies there
##   SH4 it strikes whoever stands in its shadow and nobody who has left it; nobody is left standing in it, the way to him stays open
##   SH5 a load in the middle finds him out of his ship; the mast that lay lies, on the same side; who comes again after a fall has it standing
##   SH6 his people come out one after another
##   SH7 a blow of his and one of theirs never land within 0.6 s of each other; the one held back takes its own time again after that
##   SH8 his plain blow is shown 0.7 s at the least, in his dark too
##   SH9 the words that end the fight are not on offer while he stands strong, nor to one who has not read his name; then they are
##       (planted: a hall that does not say when offers them at once)
##   SH10 between two blows he goes round the hero on his guard, no faster than a slow walk, and keeps his eyes on him (planted: one
##       without the pace stands still)
##   SH11 whoever opens his hoard, however far from his bed, has woken him: he rises and comes (planted: he lets himself be robbed)
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_ship.gd

const SLOT := 1
const S := 0.0625

var fails := 0
var passes := 0
var vs: ValleySession
var world: DelveBotWorld
var plan: Dictionary
var hero: RigActor


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	plan = SitePresetProof.plan_for("made_bearers_fire_1").duplicate(true)
	_ok((DbBossBook.card(plan).def as Dictionary).has("event") and LordBowls.of(plan).has("ship"), "SH1 the hall has his ship, and the fight that goes with her")
	vs = DelveBotRun.boot("")
	world = DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	_hall()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _mount(fresh := true) -> DbBossLive:
	if fresh:
		plan.site_id = "sh_%d" % (passes + fails)
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	world.site_dungeons.unmount(SLOT)
	if world.mount(SLOT, int(DbBossBook.boss_pack(plan).level)) == null:
		return null
	if hero == null:
		var bot := DelveBot.new(world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 7)
		bot._spawn_hero()
		hero = bot.hero
	hero.vitals.hp = hero.vitals.max_hp
	return world.site_dungeons.state(SLOT).get("boss") as DbBossLive


func _tick(bl: DbBossLive, secs: float, each := Callable()) -> void:
	for i in int(secs * 30.0):
		bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}])
		bl.step()
		if each.is_valid() and bool(each.call()):
			return


func _put(bl: DbBossLive, c: Vector3) -> void:
	hero.global_position = bl.best.cell_to_world(c)


func _far(bl: DbBossLive, cells: float) -> Vector3:
	var row: Dictionary = LordBowls.of(plan).ship
	var c := Vector3(float(row.bed[0]) + float(row.way[0]) * cells, float(bl.event.get("_floor")), float(row.bed[1]) + float(row.way[1]) * cells)
	return bl.best.paths.roomy(c)


## Into his last phase, by the rules of the fight.
func _last(bl: DbBossLive) -> void:
	for share: float in [0.6, 0.3]:
		(bl.boss_rec().ai as MonsterAI).hp = (bl.boss_rec().ai as MonsterAI).max_hp * share
		bl._phases(bl.fight.on_hp(share), 0)


func _hall() -> void:
	var bl := _mount()
	if bl == null or bl.event == null or bl.event.get("mast") == null:
		_ok(false, "SH1 his hall stands")
		return
	var rec := bl.boss_rec()
	var bed: Vector3 = bl.event.get("_bed")
	_put(bl, _far(bl, 230.0))
	_tick(bl, 3.0)
	_ok(not bl.engaged and rec.has("lies") and (rec.cell as Vector3).distance_to(bed) < 1.0 and hero.vitals.hp == hero.vitals.max_hp, "SH1 he lies in his ship while nobody is near", str(rec.cell))
	_put(bl, _far(bl, 150.0))
	var steps: Array = []
	var struck_at := [-1.0]
	var t := [0.0]
	_tick(bl, 14.0, func() -> bool:
		t[0] += 1.0 / 30.0
		hero.vitals.hp = hero.vitals.max_hp
		if steps.is_empty() or steps[-1] != bl.event.arriving:
			steps.append(bl.event.arriving)
		if float(rec.hold_t) > 0.0 and float(struck_at[0]) < 0.0:
			struck_at[0] = t[0]
		return bl.event.arriving == "" and float(struck_at[0]) > 0.0)
	_ok(bl.engaged and steps == ["up", "call", "down", "to", ""], "SH1 he sits up, calls, comes down and out", str(steps))
	_ok(float(struck_at[0]) > 4.0 and absf((rec.cell as Vector3).y - float(bl.event.get("_floor"))) <= 6.0 and (rec.cell as Vector3).distance_to(bed) > 24.0 and not rec.has("lies"),
		"SH2 only out of his ship does he strike", "first wind-up after %.1f s, at %s" % [float(struck_at[0]), str(rec.cell)])
	_circles(bl)
	_mast(bl)
	_robbed()
	bl = _mount()
	_put(bl, _far(bl, 230.0))
	bl.engaged = true
	bl._rise(bl.boss_rec(), Vector3.INF)
	bl.event.struck()
	_tick(bl, 12.0, func() -> bool: return bl.event.arriving == "")
	_ok(bl.event.arriving == "" and not bl.boss_rec().has("lies"), "SH2 struck where he lies he gets up as well")
	_people(bl)


func _robbed() -> void:
	for planted: bool in [false, true]:
		DbBossLive.planted_robbed = planted
		var bl := _mount()
		var rec := bl.boss_rec()
		var points: Dictionary = (world.site_dungeons.state(SLOT).built as Dictionary).get("mission_points", {})
		var hoard := ""
		for id: String in points:
			if id.begins_with("reward:") and String((points[id] as Dictionary).get("room", "")) == String(bl.card.room):
				hoard = id
		if hoard == "":
			_ok(false, "SH11 his hall has a hoard", str(points.keys()))
			return
		_put(bl, _far(bl, 230.0))
		_tick(bl, 1.0)
		var lay := not bl.engaged and rec.has("lies")
		world.site_dungeons.use_point(SLOT, hoard, 0, String(bl.card.room))
		_tick(bl, 14.0, func() -> bool:
			hero.vitals.hp = hero.vitals.max_hp
			return bl.engaged and bl.event.arriving == "")
		if planted:
			_ok(lay and not bl.engaged, "SH11 planted: he lets himself be robbed")
		else:
			_ok(lay and bl.engaged and bl.event.arriving == "" and not bl.boss_rec().has("lies"), "SH11 whoever opens his hoard has woken him, from %.0f m" % (_far(bl, 230.0).distance_to(bl.event.get("_bed")) * S),
				str([lay, bl.engaged, bl.event.arriving, rec.hurt_by_slot, rec.awake]))
	DbBossLive.planted_robbed = false


func _mast(bl: DbBossLive) -> void:
	var ev := bl.event
	_put(bl, _far(bl, 170.0))
	_ok(String(ev.get("mast")) == "up", "SH3 the mast stands in his first phase")
	var offered := func() -> bool: return bl.use_points().has("end:rest")
	bl.points["end:rest"] = {kind = "end", ending = "rest", follow = true}
	bl._save().learn_boss(0, String(bl.site_id), "record")
	var early: bool = offered.call()
	var why := String(bl.use("end:rest", 0).get("why", ""))
	bl._save()._slot_site(0, String(bl.site_id)).erase("boss_known")
	var said: Variant = ev.H.get("end_from")
	ev.H.erase("end_from")
	_ok(bool(offered.call()), "SH9 planted: a hall that does not say when offers the end at once")
	ev.H["end_from"] = said
	_last(bl)
	var nameless: bool = offered.call()
	_ok(not early and why == "needs_phase" and not nameless and not bl.finished, "SH9 no word of ending it while he is strong, nor to one who does not know his name", str([early, why, nameless]))
	bl._save().learn_boss(0, String(bl.site_id), "record")
	_ok(bool(offered.call()), "SH9 who knows his name can speak it when he is brought low")
	_tick(bl, 2.5, func() -> bool:
		hero.vitals.hp = hero.vitals.max_hp
		return false)
	_ok(bl.fight.phase == 2 and bl.fight.dark and String(ev.get("mast")) == "up", "SH3 and in his dark")
	for i in 4:
		bl.use("bowl:%d" % i, 0)
	_tick(bl, 1.0, func() -> bool: return String(ev.get("mast")) == "groans")
	_ok(String(ev.get("mast")) == "groans", "SH3 the last bowl ends his dark, and the mast groans", String(ev.get("mast")))
	var a: Vector3 = ev.call("_butt")
	var c: Vector3 = ev.call("_tip")
	var under := bl.best.paths.roomy(Vector3(lerpf(a.x, c.x, 0.7), float(ev.get("_floor")), lerpf(a.z, c.z, 0.7)))
	rec_away(bl)
	_put(bl, under)
	hero.vitals.hp = hero.vitals.max_hp
	var hurt := [0.0]
	_tick(bl, 2.6, func() -> bool:
		rec_away(bl)
		if String(ev.get("mast")) == "down":
			hurt[0] = hero.vitals.max_hp - hero.vitals.hp
		return String(ev.get("mast")) == "down")
	var p: Array = ev.call("_patch")
	var hc := bl.best.world_to_cell(hero.global_position)
	_ok(String(ev.get("mast")) == "down" and float(hurt[0]) > 5.0, "SH4 it strikes who stands in its shadow", "%.0f of his health" % float(hurt[0]))
	_ok(not bool(ev.call("_in_patch", p, hc, 0.0)), "SH4 nobody is left standing in it", str(hc))
	_ok(not bl.best.paths.way(_far(bl, 170.0), ev.get("_out"), bl.best._wide(bl.boss_rec())).is_empty(), "SH4 the way to him is open")
	var side: float = ev.get("_side")
	(bl.boss_rec().ai as MonsterAI).hp = (bl.boss_rec().ai as MonsterAI).max_hp * 0.25
	var again := _mount(false)
	_ok(again.fight != null and again.fight.phase == 2 and String(again.event.get("mast")) == "down" and float(again.event.get("_side")) == side and again.event.arriving == "" \
		and (again.boss_rec().cell as Vector3).distance_to(again.event.get("_bed")) > 24.0, "SH5 a load in the middle: he is out of her, and the mast lies where it lay",
		"phase %d, mast %s, arriving \"%s\"" % [again.fight.phase if again.fight != null else -1, str(again.event.get("mast")), again.event.arriving])
	DbBossLive.forget(vs)
	var whole := _mount(false)
	_ok(String(whole.event.get("mast")) == "up" and whole.event.arriving == "still" and whole.event.seen_before, "SH5 who comes back after a fall finds her whole, and him quicker on his feet")


## Metres he goes round the hero in four seconds between blows, the most he makes in one, and how far his face strays from him.
func _round(bl: DbBossLive) -> Array:
	var rec := bl.boss_rec()
	var out := [0.0, 0.0]
	for _i in 4:
		rec.cell = bl.best.paths.roomy(_far(bl, 150.0))
		_put(bl, (rec.cell as Vector3) + Vector3(0.0, 0.0, 26.0))
		for _k in 30:
			hero.vitals.hp = hero.vitals.max_hp
			rec.hold_t = 0.0
			rec.reel_t = 0.0
			rec.attack_t = -1.0
			rec.hurt_t = -1.0
			var was: Vector3 = rec.cell
			bl.best._circle(rec, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}])
			out[0] += (rec.cell as Vector3).distance_to(was) * S
			var to := bl.best.world_to_cell(hero.global_position) - (rec.cell as Vector3)
			out[1] = maxf(out[1], absf(angle_difference(float(rec.yaw), atan2(to.x, to.z))))
	return out


func _circles(bl: DbBossLive) -> void:
	var rec := bl.boss_rec()
	var pace := float(rec.get("circles_mps", 0.0))
	var secs := 120.0 / DungeonBestiary.AI_HZ
	var way: Array = _round(bl)
	_ok(pace > 0.0 and pace < 1.0 and float(way[0]) > pace * secs * 0.6 and float(way[0]) <= pace * secs * 1.05 and float(way[1]) < 0.2,
		"SH10 he goes round the hero slowly, his eyes on him", "%.1f m in %.0f s, %.2f off" % [float(way[0]), secs, float(way[1])])
	var round_him := _blows(bl, 40.0)
	_ok(_went > 6.0, "SH10 and between his blows in the fight itself he goes round him", "%.1f m in 40 s" % _went)
	rec["circles_mps"] = 0.0
	_ok(float(_round(bl)[0]) < 0.01, "SH10 planted: without the pace he stands")
	var stood := _blows(bl, 40.0)
	_ok(_went < 1.0, "SH10 planted: without the pace not", "%.1f m" % _went)
	rec["circles_mps"] = pace
	_ok(round_him >= 6 and absi(round_him - stood) <= 2, "SH10 and strikes as often as one who stands", "%d and %d wind-ups in 40 s" % [round_him, stood])


## Metres he went round the hero in the last _blows, in the times between two blows.
var _went := 0.0

## How often he winds up in `secs` at a hero who stands there.
func _blows(bl: DbBossLive, secs: float) -> int:
	var rec := bl.boss_rec()
	rec.cell = bl.best.paths.roomy(_far(bl, 150.0))
	_put(bl, (rec.cell as Vector3) + Vector3(0.0, 0.0, 26.0))
	var n := [0, false]
	var last := [rec.cell, 0.0]
	_tick(bl, secs, func() -> bool:
		if float(rec.hold_t) <= 0.0 and float(rec.attack_t) < 0.0:
			var to := bl.best.world_to_cell(hero.global_position) - (rec.cell as Vector3)
			var step := (rec.cell as Vector3) - (last[0] as Vector3)
			last[1] += absf(step.dot(to.cross(Vector3.UP).normalized())) * S
		last[0] = rec.cell
		hero.vitals.hp = hero.vitals.max_hp
		var up := float(rec.hold_t) > 0.0
		n[0] += int(up and not bool(n[1]))
		n[1] = up
		return false)
	_went = float(last[1])
	return n[0]


func rec_away(bl: DbBossLive) -> void:
	bl.boss_rec().cell = _far(bl, 200.0)
	bl.boss_rec().reel_t = 1.0
	bl.boss_rec().hold_t = 0.0


func _people(_bl: DbBossLive) -> void:
	plan = SitePresetProof.plan_for("last_procession").duplicate(true)      # (he of the ship has nobody but his dead rowers)
	var bl := _mount()
	bl.engaged = true
	var ids: Array = bl.add_ids + bl.household
	bl._rise(bl.boss_rec(), Vector3.INF)
	bl._phases(bl.fight.on_hp(0.6), 0)
	var out := func() -> Array: return ids.filter(func(id: String) -> bool: return bool(bl.best.find(id).alive) and not bool(bl.best.find(id).get("db_held", false)))
	var first: Array = out.call()
	if ids.size() < 2:
		_ok(false, "SH6 he has people to call", str(ids))
		return
	_ok(first.size() == 1, "SH6 one of his people steps out at his word", "%d of %d" % [first.size(), ids.size()])
	var a := bl.best.find(first[0])
	a.alive = false
	a.bones_broken = true
	a.rise_at = -1.0
	(a.ai as MonsterAI).hp = 0.0
	bl.boss_rec().reel_t = 60.0
	_tick(bl, 2.0)
	var soon: int = (out.call() as Array).size()
	_tick(bl, 7.0)
	var o := bl.best.find((out.call() as Array)[0]) if not (out.call() as Array).is_empty() else {}
	if not o.is_empty():
		var rec := bl.boss_rec()
		var own := float(o.windup_s)
		rec.reel_t = 0.0
		rec.hold_t = 0.8
		o.hold_t = 0.9
		bl._apart(rec, bl.best.sim_time)
		_ok(float(o.hold_t) - float(rec.hold_t) >= 0.599 and float(o.windup_s) > own, "SH7 the second of two blows is held back", "%.2f and %.2f s" % [float(rec.hold_t), float(o.hold_t)])
		o.hold_t = 0.0
		o.erase("lands_at")
		bl._apart(rec, bl.best.sim_time)
		var gaze := bl._gaze_at
		bl._gaze_at = bl.best.sim_time + 9.0
		rec.hold_t = 0.9
		o.hold_t = 0.8
		bl._apart(rec, bl.best.sim_time)
		_ok(is_equal_approx(float(rec.hold_t), 0.9) and float(o.hold_t) - float(rec.hold_t) >= 0.599, "SH7 where his own cannot wait, theirs does", "%.2f and %.2f s" % [float(rec.hold_t), float(o.hold_t)])
		bl._gaze_at = gaze
		o.hold_t = 0.0
		o.erase("lands_at")
		bl._apart(rec, bl.best.sim_time)
		_ok(is_equal_approx(float(o.windup_s), own), "SH7 and is as quick as ever the next time")
	bl._phases(bl.fight.on_hp(0.3), 0)
	bl.turns_until = -1.0
	var least := [INF, 0]
	for i in 6:
		var rec2 := bl.boss_rec()
		rec2.reel_t = 0.0
		rec2.windup_at = bl.best.sim_time + 0.001 * i
		rec2.hold_t = float(bl.base_windup)
		bl.step()
		if String(bl._cur.get("sig", "")) == "" and String(bl._cur.get("stroke", "")) == "":
			least[0] = minf(least[0], float(bl._cur.s))
			least[1] = int(least[1]) + 1
	_ok(bl.fight.dark and int(least[1]) > 0 and float(least[0]) >= 0.699, "SH8 no plain blow of his is shown shorter than 0.7 s in his dark", "%.2f s, %d blows" % [float(least[0]), int(least[1])])
	_ok(soon == 0 and (out.call() as Array).size() == 1, "SH6 and the next some seconds after he has fallen", "%d, then %d" % [soon, (out.call() as Array).size()])
