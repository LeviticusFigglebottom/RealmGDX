extends SceneTree
## Cloud DB: a lord's fight as an event (docs/cloud/db/LORDS_THREE.md): the pieces of his hall and the pillar troll among them.
##   LE1 pure: a piece goes from state to state by what it names and by nothing else; a square of pillars fits a hall; planted: one before a
##       door, one in another, one nothing happens to are named
##   LE2 the hall's strokes and phases stand only where the pieces are; a place without them has the fight it had
##   LE3 a phase begins by a deed, or by his health, whichever is first, and never goes back
##   LE4 he stands as a pillar until one comes near; then up, to the nearest pillar, and his first stroke splits it; a blow ends that at once
##   LE5 lured: a stroke of his that meets a pillar breaks it, its roof comes down after a warning, then he is stunned; on him who stands under it and nobody
##       else; his next phase begins; planted: a hero under it is hurt, one beside it is not
##   LE6 a standing pillar stops blows and ways; the heap closes the floor, and whoever is under it is set beside it
##   LE7 the charge: he runs into the pillar behind the hero who stepped aside; whoever stays is run down once
##   LE8 never more than three quarters of the roof; the last pillar stands
##   LE9 a load in the middle: phase, pillars and his health as they were; whoever leaves finds the hall whole
##   LE11 he loses patience with whoever keeps a pillar between them
##   LE10 slain, he is a pillar for good: after a load, and with nobody of the level left; slain by the roof he is not
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_event.gd [-- draw=1]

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
	LordEvent.planted_cut_short = true       # (these rows bring him to a part, or to his end, by one blow; that a part does not end so is LE18's)
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


## A lair whose lord is the pillar troll, its hall wide enough (a common one is 13 m across) and four pillars in it.
static func troll_place(id: String, seed_v := 4131, tier := 2) -> Dictionary:
	for s in 12:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = id, seed = seed_v + 131 * s, kind = "lair", tier = tier}), DungeonRoster.resolve_knobs({}))
		var pk := DbBossBook.boss_pack(p)
		pk["species"] = "cave_troll"
		if String(DbBossBook.pick(p).get("id", "")) != "pillar_troll":
			continue
		var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
		var d: Vector3i = (r.hi as Vector3i) - (r.lo as Vector3i)
		if mini(d.x, d.z) < 300:
			continue
		(p.occupants as Dictionary).packs = [pk]
		pk["escort"] = [0, 0]
		p.mission.boss["lord"] = {pieces = LordPieces.square(r, 144)}
		if LordPieces.violations(p).is_empty():
			p.digest = SiteDungeonPlanner.digest(p)
			return p
	return {}


func _run() -> void:
	plan = troll_place("le")
	var only := "only=ways" in OS.get_cmdline_user_args()      # (the parts of his fight alone)
	_ok(not plan.is_empty(), "a lair with a hall for him")
	if not plan.is_empty():
		_pure()
		vs = DelveBotRun.boot("")
		world = DelveBotWorld.new()
		root.add_child(world)
		world.setup(vs)
		if "only=again" in OS.get_cmdline_user_args():
			_comes_again()
		elif only:
			_his_ways()
		else:
			_hall()
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	LordEvent.has_clip = Callable()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _pure() -> void:
	var p: Dictionary = LordPieces.of(plan)[0]
	_ok(LordPieces.next_of(p, "whole", "stroke") == "cracked" and LordPieces.next_of(p, "cracked", "stroke") == "down" and LordPieces.next_of(p, "down", "stroke") == "down"
		and LordPieces.next_of(p, "whole", "tear") == "down" and LordPieces.next_of(p, "whole", "breath") == "whole", "LE1 a piece changes by what it names, and by nothing else")
	var bad := plan.duplicate(true)
	var ps: Array = bad.mission.boss.lord.pieces
	var L: Dictionary = bad.levels[int(bad.mission.boss.level)]
	var e: Dictionary = L.edges.filter(func(x: Dictionary) -> bool: return String(x.a) == String(bad.mission.boss.room) or String(x.b) == String(bad.mission.boss.room))[0]
	var d: Vector3i = e.path[0] if String(e.a) == String(bad.mission.boss.room) else e.path[-1]
	ps[0].at = [d.x, d.z]
	ps[1].at = ps[2].at.duplicate()
	ps[3].on = {}
	var v := LordPieces.violations(bad)
	_ok(LordPieces.violations(plan).is_empty() and ["before_a_door", "too_near_another", "nothing_happens_to_it"].all(func(w: String) -> bool: return v.any(func(x: String) -> bool: return x.contains(w))), "LE1 planted: a pillar in the door, one in another, a dead one are named", str(v))
	var with := DbBossBook.card(plan)
	var bare := plan.duplicate(true)
	bare.mission.boss.erase("lord")
	var without := DbBossBook.card(bare)
	_ok((with.def as Dictionary).has("event") and (with.def.phases[0] as Dictionary).has("strokes") and not (without.def as Dictionary).has("event") and without.def == DbBossBook.def_of("pillar_troll"), "LE2 the hall's fight where its pillars are, his old one where they are not")
	var f := DbBossFight.new(with.def, DbBossBook.rules())
	var one := f.on_deed({"down": 1})
	var none := f.on_hp(0.95) + f.on_deed({"down": 0})
	var two := f.on_hp(0.2)
	_ok(one.size() == 1 and none.is_empty() and two.size() == 1 and f.phase == 2 and f.on_deed({"down": 3}).is_empty(), "LE3 a phase by a deed, or by health, and none twice")


# ------------------------------------------------------------------ in the hall

func _mount(fresh := true) -> DbBossLive:
	if fresh:
		plan.site_id = "le_%d" % (passes + fails)
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	world.site_dungeons.unmount(SLOT)
	if world.mount(SLOT, int(plan.mission.boss.level)) == null:
		return null
	var bl := world.site_dungeons.state(SLOT).get("boss") as DbBossLive
	if hero == null:
		var bot := DelveBot.new(world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 7)      # (for his body and his kit)
		bot._spawn_hero()
		hero = bot.hero
		hero.process_mode = Node.PROCESS_MODE_DISABLED
	hero.vitals.hp = hero.vitals.max_hp
	return bl


func _tick(bl: DbBossLive, secs: float, each := Callable()) -> void:
	for i in int(secs * 30.0):
		if hero.vitals.hp < hero.vitals.max_hp * 0.6:             # (he outlives every row: one who has fallen is nobody to fight)
			hero.vitals.hp = hero.vitals.max_hp
		if bl.best != null:
			bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}])
		bl.step()
		if each.is_valid() and bool(each.call()):
			return


func _put(bl: DbBossLive, c: Vector3) -> void:
	hero.global_position = bl.best.cell_to_world(c)


func _at(bl: DbBossLive, id: String) -> Vector3:
	return bl.event._middle(id)


## On the floor `off` cells from pillar `id`, away from the hall's middle (or toward it).
func _by(bl: DbBossLive, id: String, off: float) -> Vector3:
	var m := _at(bl, id)
	var mid := bl.best.world_to_cell(bl._centre_world())
	var out := ((m - mid) * Vector3(1, 0, 1)).normalized()
	return m + out * off


func _hall() -> void:
	# LE4
	var bl := _mount()
	if bl == null or bl.event == null:
		_ok(false, "LE4 the hall stands with its pieces", "no level" if bl == null else "no event")
		return
	var rec := bl.boss_rec()
	var ev := bl.event
	var mid := bl.best.world_to_cell(bl._centre_world())
	print("     he stands at %s, the middle %s, pillars %s, %.1f m to a wall" % [Vector3i(rec.cell), Vector3i(mid), ev.pieces.specs.keys().map(func(i: String) -> Vector3i: return Vector3i(_at(bl, i))), float(rec.radius)])
	var far := Vector3.INF
	for c: Vector3i in bl.reach:
		if bl.sd.room_at(SLOT, bl.best.cell_to_world(Vector3(c))) == String(bl.card.room) and (not far.is_finite() or Vector3(c).distance_to(rec.cell) > far.distance_to(rec.cell)):
			far = Vector3(c)
	_put(bl, far)
	_tick(bl, 2.0)
	var still := not bl.engaged and ev.arriving == "still"
	bl.best.rouse_keeper(0, bl.best.cell_to_world(far), "another_room")
	_tick(bl, 3.0)
	var deaf := not bl.engaged
	var heard := bl.best.rouse_keeper(0, bl.best.cell_to_world(far), String(bl.card.room)) == bl.boss_id
	_tick(bl, DungeonBestiary.ROUSE_S * 0.6)
	var turns := not bl.engaged
	_tick(bl, DungeonBestiary.ROUSE_S * 0.6)
	_ok(heard and turns and bl.engaged, "LE4 whoever opens the hoard in his hall has him up, however far from him it lies, after the pause a robber is given", "heard %s, engaged %s" % [heard, bl.engaged])
	_ok(deaf, "LE4 planted: the hoard of another room does not get him up")
	bl = _mount()
	rec = bl.boss_rec()
	ev = bl.event
	_put(bl, far)
	_tick(bl, 1.0)
	hero.global_position = bl.best.cell_to_world(rec.cell as Vector3) + Vector3(7.0, 0, 0)
	_tick(bl, 0.2)
	var up := bl.engaged and ev.arriving == "up"
	_put(bl, far)
	var t0 := bl.best.sim_time
	_tick(bl, 14.0, func() -> bool: return ev.arriving == "")
	_ok(still and up and ev.pieces.count("cracked") == 1 and ev.arriving == "" and bl.best.sim_time - t0 < 10.0, "LE4 a pillar until one comes near; then up, and his first stroke splits the nearest", "still %s up %s, %s after %.1f s, %.1f m to a far place" % [still, up, ev.pieces.state, bl.best.sim_time - t0, far.distance_to(rec.cell) * S])
	bl = _mount()
	hero.global_position = bl.best.cell_to_world(bl.boss_rec().cell as Vector3) + Vector3(6.0, 0, 0)
	_tick(bl, 0.3)
	bl.best._damage_occupant(bl.boss_rec(), 5.0, "cut", 0, Vector3.FORWARD, 0, "melee")
	_ok(bl.event.arriving == "" and not bool(bl.boss_rec().db_seated) and bl.event.pieces.count("whole") == 4, "LE4 struck while he rises he fights at once")

	# LE5: the fists meet a pillar
	rec = bl.boss_rec()
	ev = bl.event
	var ai: MonsterAI = rec.ai
	var fell: Array = []
	ev.pieces.fell.connect(func(id: String, who: Array) -> void: fell.append([id, who, bl.best.sim_time]))
	for n in 2:                                           # (the stroke itself is put on him: whether he chooses it is the fight's)
		rec.cell = _by(bl, "p0", -30.0)
		rec.reel_t = 0.0
		_put(bl, _by(bl, "p0", 40.0))                      # behind the pillar: he strikes at him, and at what is between
		ev._wind_up(rec, "fists", bl.best.sim_time)
		ev._landing = "fists"
		rec["db_seated"] = true
		_tick(bl, 1.5, func() -> bool: return ev._landing == "")
		rec["db_seated"] = false
	var early := ev.pieces._solid("p0")
	_ok(ev.pieces.state.p0 == "down" and early.is_empty() and ev.pieces.falls.size() >= 5 and not ev.pieces._laid.has("p0"), "LE5 until its roof has come there is a stump and no heap", str(early))
	_put(bl, _by(bl, "p3", 40.0))                          # and away
	var broke := bl.best.sim_time
	var hp0 := ai.hp
	var h0 := hero.vitals.hp
	_tick(bl, 2.0, func() -> bool: return not fell.is_empty())
	var open := float(rec.reel_t)                          # (first the roof, then his stun: the lead, 30 December; his next part begins when that is over)
	var in_stun := bl.fight.phase
	var lost := hp0 - ai.hp
	_tick(bl, 4.0, func() -> bool: return bl.fight.phase > 0)
	_ok(ev.pieces.state.p0 == "down" and fell.size() == 1 and float(fell[0][2]) - broke > 0.4 and float(fell[0][2]) - broke < 0.8 and open > 2.0, "LE5 two strokes break it, the first stone comes down on him at once, and then he stands stunned", "%s, open %.1f s, roof after %.2f s" % [ev.pieces.state, open, float(fell[0][2]) - broke if not fell.is_empty() else -1.0])
	_ok(absf(lost - ai.max_hp * 0.2) < ai.max_hp * 0.03 and hero.vitals.hp >= h0 and in_stun == 0 and bl.fight.phase == 1, "LE5 on him who stood under it and on nobody else; and when his stun is over he has learnt", "he lost %.0f of %.0f, the hero %.0f, phase %d, then %d" % [lost, ai.max_hp, h0 - hero.vitals.hp, in_stun, bl.fight.phase])
	rec["db_seated"] = true
	_put(bl, _by(bl, "p1", 40.0))
	ev._break(rec, "p1", "stroke")
	ev._break(rec, "p1", "stroke")
	rec.cell = _by(bl, "p2", -20.0)
	ev._roof_over = ""
	var other_stones: Array = ev.pieces.falls.filter(func(f: Dictionary) -> bool: return String(f.id) == "p1" and not bool(f.his))
	_tick(bl, 4.5, func() -> bool:
		var sq: Array = (other_stones[0] as Dictionary).roof               # (the hero stays where the first of the others comes down)
		_put(bl, Vector3((sq[0].x + sq[1].x) * 0.5, ev.pieces._floor, (sq[0].y + sq[1].y) * 0.5))
		return hero.vitals.hp < h0)
	var c1 := bl.best.world_to_cell(hero.global_position)
	_ok(fell.size() == 2 and h0 - hero.vitals.hp > 5.0 and (fell[1][1] as Array) == [bl.boss_id], "LE5 his stone finds him alone; planted: a hero who stays under one of the others is hurt", "%.0f health, %s" % [h0 - hero.vitals.hp, fell])

	# LE6
	var heap := ev.pieces._solid("p1")
	_ok(not (c1.x > heap[0].x and c1.x < heap[1].x and c1.z > heap[0].y and c1.z < heap[1].y) and bl.best._stand_at(_at(bl, "p1")).x < 0 and bl.best.wall_between(_by(bl, "p2", -40.0), _by(bl, "p2", 40.0))
		and bl.best._stand_at(_by(bl, "p2", 2.0)).x < 0, "LE6 the heap closes the floor and sets him beside it; a standing pillar stops a blow and a step")
	var way := bl.best.paths.way(_by(bl, "p2", -50.0), _by(bl, "p2", 34.0))
	_ok(not way.is_empty() and way[-1].distance_to(_by(bl, "p2", 34.0)) * S < 1.5, "LE6 and the way goes round it", "%.1f m" % (DungeonPaths.length_of(way) * S))

	# LE8: he tears one out; the last stands
	print("     phase %d, in his hand %s, falls to come %s" % [bl.fight.phase, rec.get("in_hand", "nothing"), ev.pieces.falls])
	var third := ev.pieces.count("down")
	_put(bl, mid)
	var tore: Array = [0.0, Vector3.INF, 0.0]
	_tick(bl, 13.0, func() -> bool:
		if LordEvent.clip_of(rec) == "tear":
			if not (tore[1] as Vector3).is_finite():
				tore[1] = rec.cell
			tore[0] = bl.best.sim_time - float(rec.show.from)          # (he has begun already: the tick before)
			tore[2] = maxf(float(tore[2]), (rec.cell as Vector3).distance_to(tore[1]) * S)
		return false)
	_ok(absf(float(tore[0]) - 1.6) < 0.15 and float(tore[2]) < 0.05 and String(rec.get("in_hand", "")) == "pillar" and LordEvent.clip_of(rec) != "tear", "LE8 he goes to it and stands still for as long as he has his arms round it; then it is in his hand", "%.1f s, moved %.2f m" % [tore[0], tore[2]])
	for id: String in ev.pieces.standing():
		rec.cell = _by(bl, id, -28.0)
		bl.best._face(rec, bl.best.cell_to_world(_at(bl, id)))
		for n2 in 3:
			ev._lands(rec, "club")
	_ok(bl.fight.phase == 2 and third == 2 and ev.pieces.count("down") == 3 and ev.pieces.standing().size() == 1, "LE8 in his last phase he has one in his hand; the fourth stands, whatever he does", str(ev.pieces.state))

	# LE9
	var left := ai.hp / ai.max_hp
	ev.write()
	var state := ev.pieces.state.duplicate()
	bl = _mount(false)
	ai = bl.boss_rec().ai
	_ok(bl.fight.phase == 2 and bl.event.pieces.state == state and absf(ai.hp / ai.max_hp - maxf(left, 0.3)) < 0.02 and bl.event.arriving == "", "LE9 a load in the middle finds him, his health and his hall as they were", "%.2f and %.2f" % [ai.hp / ai.max_hp, left])
	DbBossLive.forget(vs)
	bl = _mount(false)
	_ok(bl.fight.phase == 0 and bl.event.pieces.count("whole") == 4 and bl.event.seen_before, "LE9 whoever leaves finds it whole, and him where he stood")

	# LE7
	bl = _mount()
	rec = bl.boss_rec()
	ev = bl.event
	bl.engaged = true
	ev._free()
	for stay: bool in [false, true]:
		var s0 := String(ev.pieces.state.p3)
		var a := _by(bl, "p0", -18.0)                      # across the hall's middle from the first pillar to the last
		rec.cell = bl.best.paths.roomy(a, bl.best._wide(rec))
		rec.reel_t = 0.0
		rec.hold_t = 0.0
		_put(bl, _by(bl, "p3", -26.0))
		hero.vitals.hp = hero.vitals.max_hp
		ev._scrape(rec, {actor = hero, slot = 0}, bl.best.sim_time)
		var stood: Array = [0.0]
		_tick(bl, 6.0, func() -> bool:
			if ev.charging == "run" and not stay:
				var side := Vector3(ev._dir.z, 0, -ev._dir.x)
				_put(bl, _by(bl, "p3", -26.0) + side * 40.0)
			stood[0] = float(rec.reel_t)
			return ev.charging == "")
		if stay:
			_ok(hero.vitals.hp < hero.vitals.max_hp, "LE7 who stays is run down", "%.0f health" % (hero.vitals.max_hp - hero.vitals.hp))
		else:
			_ok(s0 == "whole" and String(ev.pieces.state.p3) == "cracked" and hero.vitals.hp == hero.vitals.max_hp and stood[0] > 1.5, "LE7 aside, and he runs on into the pillar behind", "%s, open %.1f s, ran %.1f m" % [ev.pieces.state, stood[0], ev._ran])

	# LE11
	bl = _mount()
	rec = bl.boss_rec()
	ev = bl.event
	bl.engaged = true
	ev._free()
	ev._next_charge = 1.0e9
	rec.cell = _by(bl, "p1", -34.0)
	rec.awake = true
	var from := bl.best.sim_time
	_tick(bl, 12.0, func() -> bool:                      # he keeps the pillar between them, whatever the troll does
		var m := _at(bl, "p1")
		var off := ((m - (rec.cell as Vector3)) * Vector3(1, 0, 1)).normalized()
		_put(bl, m + off * 30.0)
		return ev.pieces.count("cracked") > 0)
	_ok(ev.pieces.count("cracked") == 1 and bl.best.sim_time - from < 8.0 and not bool(rec.get("db_seated", false)), "LE11 whoever keeps a pillar between them has it broken before him: nobody goes round it for ever", "%.1f s, %s" % [bl.best.sim_time - from, ev.pieces.state])

	# LE10
	for under: bool in [true, false]:
		bl = _mount()
		rec = bl.boss_rec()
		ev = bl.event
		_put(bl, _by(bl, "p3", 40.0))
		bl.engaged = true
		ev._free()
		ai = rec.ai
		if under:
			rec["db_seated"] = true
			rec.cell = _by(bl, "p0", -24.0)
			ai.hp = ai.max_hp * 0.1
			ev._break(rec, "p0", "tear")
			_tick(bl, 7.0)
		else:
			rec.cell = mid
			bl.best._damage_occupant(rec, 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
		_tick(bl, 4.0)
		var is_stone := ev.pieces.specs.has("lord")
		bl = _mount(false)
		var again := bl != null and bl.event != null and bl.event.pieces.specs.has("lord")
		_ok(bl.finished and is_stone == not under and again == not under, "LE10 %s" % ("under his roof he lies under his roof" if under else "slain in the open he is a pillar, and is one still when somebody comes again"), "stone %s, again %s, anybody left %s" % [is_stone, again, bl.best != null])
	_his_ways()
	if "draw=1" in OS.get_cmdline_user_args():
		print("     (nothing is drawn headless)")


## A fight begun, he at `c` and awake, the hero at `h`.
func _begun(c: Vector3, h: Vector3) -> DbBossLive:
	var bl := _mount()
	bl.engaged = true
	bl.event._free()
	bl.boss_rec().awake = true
	bl.boss_rec().cell = bl.best.paths.roomy(c, bl.best._wide(bl.boss_rec()))
	_put(bl, h)
	return bl


func _his_ways() -> void:
	var bl := _mount()
	# LE26: set down beside the door he stands across the hall all the same; planted: with nobody asking he would wake as one comes in
	var dc := bl.event._door_cell()
	var h0 := bl.best.world_to_cell(bl._centre_world())
	bl.boss_rec().cell = bl.best.paths.roomy(dc + ((h0 - dc) * Vector3(1, 0, 1)).normalized() * 40.0, bl.best._wide(bl.boss_rec()))
	var at_door := (bl.boss_rec().cell as Vector3).distance_to(dc) * S
	bl.event._stands_far(bl.boss_rec())
	var across := (bl.boss_rec().cell as Vector3).distance_to(dc) * S
	_ok(at_door < 9.0 and across > 11.0 and bl.event.in_hall(bl.boss_rec().cell), "LE26 he stands across the hall from the door, not beside it", "%.1f m, set down at %.1f" % [across, at_door])
	var mid := bl.best.world_to_cell(bl._centre_world())
	var a := _by(bl, "p0", -24.0)
	_shows_it_twice()
	# LE17: what is said as a phase begins has happened
	for deed: bool in [true, false]:
		bl = _begun(mid, mid + Vector3(60, 0, 0))
		bl.lines.clear()
		if deed:
			bl.event.pieces.state["p0"] = LordPieces.DOWN
			bl.event._roof_down("p0", [])
		else:
			var ai: MonsterAI = bl.boss_rec().ai
			bl.best._damage_occupant(bl.boss_rec(), ai.max_hp * 0.45 / maxf(ai.damage_multiplier("cut"), 0.05), "cut", 0, Vector3.FORWARD, 0, "melee")
		var of_roof := bl.lines.any(func(l: String) -> bool: return l.contains("hole in the roof"))
		_ok(bl.fight.phase == 1 and of_roof == deed, "LE17 %s" % ("the roof has come down, and he looks at the hole" if deed else "brought to it by blows nobody speaks of a hole that is not there"), str(bl.lines))
	# LE12: he goes back from who hews at him, and what lands meanwhile finds his arm
	for bold: bool in [false, true]:
		LordEvent.planted_bold = bold
		bl = _begun(mid, mid + Vector3(18, 0, 0))
		var ev := bl.event
		var rec := bl.boss_rec()
		var went := 0.0
		var full := 0.0
		var on_arm := 0.0
		for n in 25:
			bl.best._damage_occupant(rec, 10.0, "cut", 0, Vector3.FORWARD, 0, "melee")
			if n == 0:
				full = (rec.ai as MonsterAI).max_hp - (rec.ai as MonsterAI).hp
			_tick(bl, 0.2)
			var hp: float = (rec.ai as MonsterAI).hp
			if not ev._back.is_empty():
				bl.best._damage_occupant(rec, 10.0, "cut", 0, Vector3.FORWARD, 0, "melee")
				on_arm = hp - (rec.ai as MonsterAI).hp
				break
		var off: Array = [0.0]
		_tick(bl, 1.2, func() -> bool:
			off[0] = maxf(float(off[0]), (rec.cell as Vector3).distance_to(bl.best.world_to_cell(hero.global_position)) * S)
			return float(off[0]) > 6.0)
		went = float(off[0])
		if bold:
			_ok(went < 4.0 and on_arm == 0.0, "LE12 planted: one who knows no care is found", "%.1f m" % went)
		else:
			_ok(went > 4.5 and on_arm > 0.0 and on_arm < full * 0.6, "LE12 after so many blows he goes back; what lands on him then finds his arm", "%.1f against %.1f, %.1f m off" % [on_arm, full, went])
	LordEvent.planted_bold = false
	# LE13: he does not leave his hall
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var door := SceneParts._door(plan, bl.built, tree, String(bl.card.room))
	var outside := Vector3.INF
	for c: Vector3i in bl.reach:
		if not bl.event.in_hall(Vector3(c)) and Vector3(c).distance_to(door) > 110.0 and (not outside.is_finite() or Vector3(c).distance_to(door) < outside.distance_to(door)):
			outside = Vector3(c)
	for roams: bool in [false, true]:
		LordEvent.planted_roams = roams
		bl = _begun(door + ((mid - door) * Vector3(1, 0, 1)).normalized() * 40.0, outside)
		bl.event._next_charge = 1.0e9
		var rec := bl.boss_rec()
		rec.hurt_by_slot = 0
		var out: Array = [0.0]
		_tick(bl, 12.0, func() -> bool:
			if not bl.event.in_hall(rec.cell as Vector3):
				out[0] = float(out[0]) + 1.0
			return false)
		var hid := bl.best.wall_between(rec.cell as Vector3, outside) or bl.event.at_rest(rec)
		var was_at := rec.cell as Vector3                    # and whatever sets him down outside, he is not there a moment later
		rec.cell = outside
		bl.step()
		if not bl.event.in_hall(rec.cell as Vector3):
			out[0] = float(out[0]) + 1.0
		rec.cell = was_at
		if roams:
			_ok(float(out[0]) > 0.0, "LE13 planted: one who follows anybody anywhere is found", "%.0f ticks outside" % out[0])
			continue
		_ok(float(out[0]) == 0.0 and hid and bool(rec.db_seated), "LE13 drawn to the door he stops in it, and goes back to where nobody outside sees him", "%.0f ticks outside, hidden %s" % [out[0], hid])
		_put(bl, mid + Vector3(30, 0, 0))
		_tick(bl, 0.3)
		_ok(not bool(rec.db_seated) or bl.event.charging != "", "LE13 and comes out again as soon as somebody comes in")
	LordEvent.planted_roams = false
	# LE16: two players. One draws him to the door and stays outside; the other is in the hall: he does not go and hide from him
	bl = _begun(door + ((mid - door) * Vector3(1, 0, 1)).normalized() * 40.0, outside)
	var second := DelveBot.new(world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 11)
	second._spawn_hero()
	second.hero.process_mode = Node.PROCESS_MODE_DISABLED
	for both: bool in [true, false]:
		second.hero.global_position = bl.best.cell_to_world(mid + Vector3(30, 0, 0) if both else outside + Vector3(6, 0, 0))
		var hides := false
		for i in 150:
			for h: RigActor in [hero, second.hero]:
				h.vitals.hp = h.vitals.max_hp
			bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}, {slot = 1, actor = second.hero, untouchable = false, gait = "walk"}])
			bl.step()
			hides = hides or not bl.event._off_to.is_empty()
		_ok(hides != both, "LE16 of two players %s" % ("one in the hall is enough: he fights on" if both else "both outside: he goes back"), "went back: %s" % hides)
	second._teardown()
	# LE14: his steps are as long whether he is asked ten times a second or sixty
	var went2: Array = []
	for hz: float in [10.0, 60.0]:
		bl = _begun(a, mid)
		var rec := bl.boss_rec()
		var from := rec.cell as Vector3
		var w := {way = bl.best.paths.way(from, _by(bl, "p3", -24.0), bl.best._wide(rec)), i = 0}
		for i in int(hz):
			bl.event._goes(rec, w, 3.0, 1.0 / hz)
		went2.append((rec.cell as Vector3).distance_to(from) * S)
	_ok(absf(float(went2[0]) - float(went2[1])) < 0.35 and float(went2[1]) > 2.0 and float(went2[1]) < 3.4, "LE14 a second's walk is a second's walk at any rate of frames", "%.2f and %.2f m" % went2)
	# LE15: what his body is to show, moment by moment; the last of it goes before his death, and stays
	bl = _mount()
	var r := bl.boss_rec()
	var seen: Array = [LordEvent.clip_of(r)]
	hero.global_position = bl.best.cell_to_world(r.cell as Vector3) + Vector3(6.0, 0, 0)
	_tick(bl, 0.2)
	seen.append(LordEvent.clip_of(r))
	bl.event._free()
	seen.append(LordEvent.clip_of(r))
	bl.event._scrape(r, {actor = hero, slot = 0}, bl.best.sim_time)
	seen.append(LordEvent.clip_of(r))
	_tick(bl, 4.0, func() -> bool:
		hero.vitals.hp = hero.vitals.max_hp
		return bl.event.charging == "run")
	seen.append(LordEvent.clip_of(r))
	_tick(bl, 4.0, func() -> bool: return bl.event.charging == "")
	seen.append(LordEvent.clip_of(r))
	for drawn: bool in [false, true]:
		LordEvent.has_clip = (func(_s: String, c: String) -> bool: return c == "to_stone") if drawn else (func(_s: String, _c: String) -> bool: return false)
		bl = _begun(mid, mid + Vector3(60, 0, 0))
		r = bl.boss_rec()
		var t0 := bl.best.sim_time
		bl.best._damage_occupant(r, 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
		var at_once := LordEvent.clip_of(r) == "to_stone" and bool(r.show.dead) and absf(float(r.show.from) - t0) < 0.1
		_tick(bl, 6.0)
		var boxes := (bl.event.pieces._shown["lord"] as Node3D).get_children().filter(func(c: Node) -> bool: return c is VisualInstance3D and (c as VisualInstance3D).visible).size() if bl.event.pieces._shown.has("lord") else -1
		var body_there := float(r.corpse_t) < 2.0 and LordEvent.clip_of(r) == "to_stone"
		_ok(at_once and body_there == drawn and (not drawn or boxes <= 0), "LE15 %s" % ("with the clip his own body stays, and no boxes over it" if drawn else "his end begins with the last blow; without the clip the figure stands in"), "body %s, %d boxes seen, corpse_t %.1f" % [body_there, boxes, float(r.corpse_t)])
	LordEvent.has_clip = Callable()
	# a later visit: whoever draws the lords is asked for him, and the boxes stand in only where nobody does
	var asked: Array = []
	LordEvent.draw_still = func(_p: Node3D, _b: String, c: String, at: Vector3, _y: float) -> bool:
		asked.append([c, at])
		return true
	bl = _mount(false)
	bl.event.pieces._drawn = true
	bl.event._stand_as_stone()
	var left := (bl.event.pieces._shown["lord"] as Node3D).get_children().filter(func(c: Node) -> bool: return c is VisualInstance3D and (c as VisualInstance3D).visible).size()
	LordEvent.draw_still = Callable()
	_ok(asked.size() == 1 and String(asked[0][0]) == "to_stone" and left == 0 and LordEvent._theirs("res://world/dungeons/db/lord_event.gd", &"read").is_valid() and not LordEvent._theirs("res://world/dungeons/db/lord_event.gd", &"nothing_of_the_kind").is_valid()
		and not LordEvent._theirs("res://no/such.gd", &"read").is_valid(), "LE15 on a later visit his own stone body is asked for; what is not there yet is not asked", "%s, %d boxes" % [asked, left])
	_ok(seen == ["pillar", "rise", "", "scrape", "charge", ""], "LE15 pillar, rise, scrape, charge, each in its time and gone after it", str(seen))


## LE18: no part ends before its own move has come twice; then it does. LE19: the charge goes to where he stood, and only what stands on that
## line stops it. LE20: a blow with the pillar throws up stones, and its sign is said as one.
func _shows_it_twice() -> void:
	for cut: bool in [false, true]:
		LordEvent.planted_cut_short = cut
		var bl := _mount()
		var mid := bl.best.world_to_cell(bl._centre_world())
		bl = _begun(mid, mid + Vector3(40, 0, 0))
		var rec := bl.boss_rec()
		var ev := bl.event
		_tick(bl, 0.1)
		var at_part: Array = []
		var half: Array = []
		for part in 3:
			bl.best._damage_occupant(rec, 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
			at_part.append([bl.fight.phase, bool(rec.alive)])
			if cut:
				break
			var from := ev._part_from
			var ends := float((bl.fight.phases()[part + 1] as Dictionary).at) if part < 2 else 0.02
			half.append(absf((rec.ai as MonsterAI).hp / (rec.ai as MonsterAI).max_hp - (from + ends) * 0.5) < 0.02)
			ev._saw(String(bl.fight.phase_row().own))
			_tick(bl, 0.1)
			bl.best._damage_occupant(rec, 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
			half.append(absf((rec.ai as MonsterAI).hp / (rec.ai as MonsterAI).max_hp - ends) < 0.02 and bl.fight.phase == part)
			ev._saw(String(bl.fight.phase_row().own))
			ev._back = {}
			_tick(bl, 0.1)
			bl.turns_until = -1.0             # (his face is turned: until it is he is hardly hurt)
			bl.best._damage_occupant(rec, (rec.ai as MonsterAI).max_hp * 0.02 / maxf((rec.ai as MonsterAI).damage_multiplier("cut"), 0.05) * 3.0, "cut", 0, Vector3.FORWARD, 0, "melee")
			if bool(rec.alive):
				ev._tearing = {}
				rec["db_seated"] = false
				rec.reel_t = 0.0
				_tick(bl, 0.1)
		if cut:
			_ok(not bool(rec.alive), "LE18 planted: where health alone counts one great blow ends it all")
		else:
			_ok(at_part == [[0, true], [1, true], [2, true]] and not bool(rec.alive), "LE18 no part ends before its own move has come twice, whatever the blow; then the next begins, and at the end he falls", str(at_part))
			_ok(half.size() == 6 and not half.has(false), "LE22 a part's end comes down in steps: half of its health before his move has come once, the rest before it has come twice", str(half))
	LordEvent.planted_cut_short = false
	var stuck := _mount()
	var m0 := stuck.best.world_to_cell(stuck._centre_world())
	stuck = _begun(m0, m0 + Vector3(40, 0, 0))
	var sr := stuck.boss_rec()
	_tick(stuck, 0.1)
	stuck.best._damage_occupant(sr, 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
	var held := stuck.fight.phase == 0
	_tick(stuck, 24.0, func() -> bool:
		stuck.event._shown_own = 0                        # (his move never comes, whatever the reason)
		return not stuck.event.owes())
	_ok(held and not stuck.event.owes(), "LE18 and where his move does not come he can be hurt again after %.0f s" % LordEvent.OWES_AT_MOST_S)
	_comes_again()
	# LE21: at the last of his health he fights on, in a common hall too (his own keeps him by other means); planted: one with a beast's heart
	# turns and runs
	var ran: Array = []
	var whole := plan
	plan = whole.duplicate(true)
	(plan.mission.boss as Dictionary).erase("lord")
	for faint: bool in [false, true]:
		var last := _mount()
		var m1 := last.best.world_to_cell(last._centre_world())
		last.engaged = true
		last.boss_rec().awake = true
		last.boss_rec().cell = last.best.paths.roomy(m1, last.best._wide(last.boss_rec()))
		_put(last, m1 + Vector3(40, 0, 0))
		var lai := last.boss_rec().ai as MonsterAI
		lai.hp = lai.max_hp * 0.1
		if faint:
			lai.morale = 50.0
		var fled := [false]
		_tick(last, 12.0, func() -> bool:
			fled[0] = fled[0] or lai.state == &"flee"
			return fled[0])
		ran.append(fled[0])
	plan = whole
	_ok(ran == [false, true], "LE21 at the last of his health he does not run; planted with a beast's heart he does", str(ran))
	# LE23: two pillars down in his first part, and the middle is fought all the same; then what lies brings the last
	var two := _mount()
	var m2 := two.best.world_to_cell(two._centre_world())
	two = _begun(m2, m2 + Vector3(40, 0, 0))
	_tick(two, 0.1)
	for id: String in ["p0", "p1"]:
		for _k in 2:
			two.event.pieces.happens(id, "stroke", 0.0)
	for _k in 2:
		two.event._saw("fists")
	two.event._deed_due = true
	_tick(two, 0.1)
	var middle := two.fight.phase
	_tick(two, 0.3)
	var stays := two.fight.phase
	for _k in 2:
		two.event._saw("charge")
	_tick(two, 0.1)
	_ok(middle == 1 and stays == 1 and two.fight.phase == 2, "LE23 with two pillars down the middle still comes, stays until he has charged twice, and then the last", "%d, %d, %d" % [middle, stays, two.fight.phase])
	# LE24: while he tears a pillar out he is not cut down to his end
	var rt := two.boss_rec()
	var tears := two.event.guard_k()
	var was_t := two.event._tearing
	two.event._tearing = {}
	two.event._back = {}
	_ok(not was_t.is_empty() and tears < 0.5 and two.event.guard_k() == 1.0 and bool(rt.alive), "LE24 with his arms round the pillar a third of a blow finds him, and all of it after", "%.2f" % tears)
	LordEvent.planted_cut_short = true
	# LE19
	var bl := _mount()
	var mid := bl.best.world_to_cell(bl._centre_world())
	var stopped: Array = []
	for lured: bool in [true, false]:
		plan.site_id = "le_lured_%s" % lured                      # (a place of its own: the save keeps the pillar the first one split)
		bl = _mount(false)
		bl.engaged = true
		bl.event._free()
		var rec := bl.boss_rec()
		var ev := bl.event
		rec.cell = bl.best.paths.roomy(_by(bl, "p0", -18.0), bl.best._wide(rec))
		var before_it := _by(bl, "p3", -26.0)                     # p3 stands behind him on the line, or he stands in the middle and it is far behind
		_put(bl, before_it if lured else mid)
		ev._scrape(rec, {actor = hero, slot = 0}, bl.best.sim_time)
		_tick(bl, 6.0, func() -> bool:
			if ev.charging == "run":
				_put(bl, (before_it if lured else mid) + Vector3(ev._dir.z, 0, -ev._dir.x) * 40.0)
			return ev.charging == "")
		stopped.append(ev.pieces.count("cracked"))
	_ok(stopped == [1, 0], "LE19 lured before a pillar he runs into it; else he runs past where the hero stood and finds none by himself", str(stopped))
	# LE20
	bl = _begun(mid, mid + Vector3(40, 0, 0))
	var signs: Array = []
	bl.best.notice_sign.connect(func(t: String, s: float) -> void: signs.append([t, s]))
	bl._phases(bl.fight.on_hp(0.2), 0)
	bl.event._tearing = {}
	bl.hazards.clear()
	bl.event._wind_up(bl.boss_rec(), "club", bl.best.sim_time)
	var known_as := String(bl.boss_rec().tell)
	bl.event._throws_stones(bl.boss_rec(), "club", {actor = hero, slot = 0}, bl.best.sim_time)
	_ok(bl.hazards.size() >= 2 and bl.hazards.all(func(h: Dictionary) -> bool: return float(h.lands) - bl.best.sim_time > 1.0) and known_as == "sweep" and signs.size() == 1 and String(signs[0][0]) == BossLessons.short(bl.card, "club", "dodge", true, true) and float(signs[0][1]) > 1.0,
		"LE20 the pillar comes low and all round, is told as a sign with its time, and throws up stones a second before they fall", "%d stones, %s, %s" % [bl.hazards.size(), known_as, signs])


func _comes_again() -> void:
	# LE25: at the end of the last part, a man on his heels: he goes back and comes again with the pillar, twice; planted: he only goes round
	LordEvent.planted_cut_short = false
	var came: Array = []
	var walked: Array = []
	for round_he_goes: bool in [false, true]:
		LordEvent.planted_goes_round = round_he_goes
		LordEvent.planted_kept_from_it = round_he_goes    # (now he would come to it by himself after a while: test_db_lords_owe)
		var end := _mount()
		var m2 := end.best.world_to_cell(end._centre_world())
		end = _begun(m2, m2 + Vector3(40, 0, 0))
		var er := end.boss_rec()
		end.fight.phase = 2
		end.event._new_part(er)
		(er.ai as MonsterAI).hp = (er.ai as MonsterAI).max_hp * 0.02
		var way := [0.0]                                  # for so long he went back before the man
		_tick(end, 18.0, func() -> bool:
			var his := end.best.cell_to_world(er.cell as Vector3)
			var gap := (his - hero.global_position) * Vector3(1, 0, 1)
			if gap.length() > 2.0:                       # he runs after him, as anybody would
				hero.global_position += gap.normalized() * minf(4.0 / 30.0, gap.length() - 2.0)
			if not end.event._back.is_empty():
				way[0] += 1.0 / 30.0
			return end.event._shown_own >= 2)
		came.append(end.event._shown_own)
		walked.append(snappedf(way[0], 0.1))
	LordEvent.planted_goes_round = false
	LordEvent.planted_kept_from_it = false
	_ok(came[0] >= 2 and float(walked[1]) > float(walked[0]) * 1.5, "LE25 followed at the end of his last part he comes again with the pillar, twice; planted, he goes round before the man far longer", "shown %s, seconds gone back %s" % [came, walked])
