extends SceneTree
## Cloud DB: the dragon's fight as an event (docs/cloud/db/LORDS_THREE.md, LordRoost).
##   RO1 a roost with its stones stands by the rules; the roost's fight only where they are
##   RO2 nothing is there until he comes to the middle; a shadow, and it lands between him and his way out; "Put it back"
##   RO3 he puts it back: it is gone and does not fight; when he comes again it does not ask, and no roost of the journey asks again
##   RO4 breath: in the open it burns, behind a stone not; the stone glows, and after the second breath it is no more; planted: no stone, no cover
##   RO5 after its breath it stands open; its own people in the fan burn too
##   RO6 at two thirds it goes up: a shade first, then fire along it that stays; beside it nobody burns; then it lands
##   RO7 three hits in the air bring it down, and it lies open
##   RO8 at one third it keeps to its hoard; whoever stays off is only breathed at
##   RO13 a roost laid out by the planner in a new journey: hers
##   RO9 a load in the middle; a dead dragon lies on the floor
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_roost.gd

const SLOT := 1
const S := 0.0625
const Troll := preload("res://world/dungeons/db/tests/test_db_lord_event.gd")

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


## A roost wide enough (the halls of generated roosts are 13 m across: a lair's, of 27 m, stands for it), three stones about its middle.
static func roost_place(id: String, seed_v := 5200, tier := 3) -> Dictionary:
	for s in 14:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = id, seed = seed_v + 131 * s, kind = "lair", tier = tier}), DungeonRoster.resolve_knobs({}))
		var pk := DbBossBook.boss_pack(p)
		if pk.is_empty():
			continue
		p.kind = "dragon_roost"
		var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
		var d: Vector3i = (r.hi as Vector3i) - (r.lo as Vector3i)
		if mini(d.x, d.z) < 380:
			continue
		pk["species"] = "hearth_drake"
		(p.occupants as Dictionary).packs = [pk]
		pk["escort"] = [0, 0]
		p.mission.boss["lord"] = {pieces = LordPieces.bow(r)}
		if String(DbBossBook.pick(p).get("id", "")) == "roost_dragon" and LordPieces.violations(p).is_empty():
			p.digest = SiteDungeonPlanner.digest(p)
			return p
	return {}


func _run() -> void:
	plan = roost_place("ro")
	var bare := plan.duplicate(true)
	if not plan.is_empty():
		bare.mission.boss.erase("lord")
	_ok(not plan.is_empty() and (DbBossBook.card(plan).def as Dictionary).has("event") and not (DbBossBook.card(bare).def as Dictionary).has("event"), "RO1 a roost with its stones, and the fight that goes with them")
	if not plan.is_empty():
		vs = DelveBotRun.boot("")
		world = DelveBotWorld.new()
		root.add_child(world)
		world.setup(vs)
		_roost()
		_hers()
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _mount(fresh := true) -> DbBossLive:
	if fresh:
		plan.site_id = "ro_%d" % (passes + fails)
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	world.site_dungeons.unmount(SLOT)
	if world.mount(SLOT, int(plan.mission.boss.level)) == null:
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


## The fight is on, it stands on the ground at `at`, he at `him`.
func _on(at: Vector3, him: Vector3) -> DbBossLive:
	var bl := _mount()
	var ev := bl.event as LordRoost
	_put(bl, him)
	bl.engaged = true
	ev._fights(bl.boss_rec())
	bl.boss_rec().cell = at
	bl.boss_rec().awake = true
	ev._next_breath = 1.0e9
	return bl


func _breathe(bl: DbBossLive) -> void:
	var ev := bl.event as LordRoost
	ev._next_breath = 0.0
	bl.boss_rec().hold_t = 0.0
	bl.boss_rec().reel_t = 0.0
	(bl.boss_rec().ai as MonsterAI).state = &"idle"
	ev.pieces._drawn = true                              # (its light is asked for as well)
	var lit: Array = [0.0, 0.0]
	bl.set_meta(&"lit", lit)
	_tick(bl, 6.0, func() -> bool:
		if ev._glow != null and ev._glow.visible:
			var j := 0 if ev.mode == "breath_in" else 1
			lit[j] = maxf(float(lit[j]), ev._glow.light_energy)
		if ev.mode == "breath_out":
			ev._next_breath = 1.0e9
		return ev.mode == "ground" and float(bl.boss_rec().reel_t) > 1.0 and String(bl.boss_rec().reel_kind) == "recover")
	ev._next_breath = 1.0e9
	bl.set_meta(&"after_breath", LordEvent.clip_of(bl.boss_rec()))


## RO13: a roost as the planner lays it out in a new journey (LordHalls): she is there in her own body, comes through the roof between him and
## his way out, breathes, goes up, and nothing of the hall is in her way.
func _hers() -> void:
	var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "ro_hers", seed = 4131, kind = "dragon_roost", tier = 3}).merged({"fits": true}, true), DungeonRoster.resolve_knobs({}))
	var bk := DbBossBook.boss_pack(p)
	var was := plan
	plan = p
	var bl := _mount(false)
	plan = was
	_ok(bl != null and bl.event is LordRoost and String(bl.boss_rec().figure) == "boss_roost_dragon" and LordPieces.of(p).size() == 3 and int(bk.level) == (p.levels as Array).size() - 1,
		"RO13 a new journey's roost is hers: her body, her stones, the last level of %d" % (p.levels as Array).size(), "%s" % [bl.boss_rec().figure if bl != null else "no level"])
	if bl == null or not bl.event is LordRoost:
		return
	var ev := bl.event as LordRoost
	var rec := bl.boss_rec()
	_put(bl, bl.best.paths.roomy(ev._mid + Vector3(0, 0, 40), DungeonPaths.TIGHT))
	var seen := {}
	hero.vitals.hp = hero.vitals.max_hp
	_tick(bl, 9.0, func() -> bool:
		seen[ev.mode] = true
		return ev.mode == "ground" or ev.mode == "offer")
	bl.points.erase("offer")
	var lands := (rec.cell as Vector3).distance_to(ev._mid) * S
	_tick(bl, 40.0, func() -> bool:
		seen[ev.mode] = true
		hero.vitals.hp = hero.vitals.max_hp
		return seen.has("breath_out"))
	bl._phases(bl.fight.on_hp(0.5), 0)
	_tick(bl, 30.0, func() -> bool:
		seen[ev.mode] = true
		hero.vitals.hp = hero.vitals.max_hp
		return seen.has("pass") and ev.mode == "ground")
	_ok(["shadow", "lands", "breath_out", "hover", "shade", "pass", "ground"].all(func(m: String) -> bool: return seen.has(m)) and lands < 6.0 and ev.in_hall(rec.cell),
		"RO13 shadow, landing by the middle, fire, flight and back to the ground, in the hall itself", "landed %.1f m from the middle; %s" % [lands, seen.keys()])


func _roost() -> void:
	var bl := _mount()
	if bl == null or not bl.event is LordRoost:
		_ok(false, "RO2 the roost stands with its stones")
		return
	var ev := bl.event as LordRoost
	var mid := ev._mid
	var rec := bl.boss_rec()
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var door := SceneParts._door(plan, bl.built, tree, String(bl.card.room))
	_put(bl, door + ((mid - door) * Vector3(1, 0, 1)).normalized() * 30.0)
	_tick(bl, 2.0)
	var none := not bl.engaged and (rec.cell as Vector3).y > mid.y + 200.0
	_put(bl, mid)
	_tick(bl, 0.2)
	var dark := ev.mode == "shadow"
	_tick(bl, 6.0, func() -> bool: return ev.mode == "offer")
	var at := rec.cell as Vector3
	var between := (at - mid).dot(door - mid) > 0.0
	_ok(none and dark and ev.mode == "offer" and between and at.distance_to(mid) * S > 2.0 and bl.use_points().has("offer") and hero.vitals.hp == hero.vitals.max_hp,
		"RO2 a shadow, and it stands between him and his way out, and asks", "nothing %s, shadow %s, %s, %.1f m from him, between %s" % [none, dark, ev.mode, at.distance_to(mid) * S, between])
	# RO3
	var r := bl.use("offer", 0)
	var clips: Array = [LordEvent.clip_of(rec)]
	_tick(bl, 0.5)
	var rises := ev.mode == "leaves" and not bl.use_points().has("offer")
	_tick(bl, 1.6)
	clips.append(LordEvent.clip_of(rec))
	rises = rises and (rec.cell as Vector3).y > mid.y + 2.0 and (rec.cell as Vector3).y < mid.y + 250.0
	_tick(bl, 10.0)
	_ok(rises and clips == ["up", "glide"], "RO3 and it is seen to go: up, and out of the roof", "%s, %s" % [clips, ev.mode])
	var let := String(r.text) != "" and ev.mode == "gone" and not bl.engaged and hero.vitals.hp == hero.vitals.max_hp
	bl = _mount(false)
	ev = bl.event as LordRoost
	_put(bl, mid)
	_tick(bl, 5.0, func() -> bool: return ev.mode == "ground")
	var asks_not := ev.mode == "ground" and not bl.use_points().has("offer")
	var other := _mount()
	_put(other, mid)
	_tick(other, 5.0, func() -> bool: return (other.event as LordRoost).mode in ["ground", "offer"])
	_ok(let and asks_not and (other.event as LordRoost).mode == "ground", "RO3 put back: it lets him go, once; the next time, and in any other roost, it does not ask", "%s, %s, %s: %s" % [let, asks_not, (other.event as LordRoost).mode, r.text])
	# RO4
	var stone := Vector3.ZERO
	bl = _on(mid, mid + Vector3(0, 0, 60))
	ev = bl.event as LordRoost
	stone = ev._middle("s0")
	var out := ((stone - mid) * Vector3(1, 0, 1)).normalized()
	var lost: Array = []
	var states: Array = []
	for n in 3:
		_put(bl, stone + out * 26.0)
		hero.vitals.hp = hero.vitals.max_hp
		bl.boss_rec().cell = mid
		_breathe(bl)
		lost.append(hero.vitals.max_hp - hero.vitals.hp)
		states.append(String(ev.pieces.state.s0))
	_ok(lost[0] == 0.0 and lost[1] == 0.0 and lost[2] > 20.0 and states == ["glowing", "down", "down"], "RO4 behind a stone nothing, twice; the third time there is none", "lost %s, the stone %s" % [lost, states])
	var lit: Array = bl.get_meta(&"lit")
	_ok(float(lit[0]) > 0.5 and float(lit[1]) > float(lit[0]) * 1.5 and not ev._glow.visible, "RO5 its fire is light: it grows as it draws breath, fills the hall, and goes out", "%.1f, %.1f" % lit)
	_ok(bl.get_meta(&"after_breath", "") == "open", "RO5 its head lies on the floor for as long as it stands open", str(bl.get_meta(&"after_breath", "")))
	# RO5
	var open := float(bl.boss_rec().reel_t)
	_put(bl, mid - out * 60.0 + Vector3(0, 0, 0))
	hero.vitals.hp = hero.vitals.max_hp
	bl.boss_rec().cell = mid
	ev._next_breath = 0.0
	bl.boss_rec().reel_t = 0.0
	_tick(bl, 6.0, func() -> bool:
		if ev.mode == "breath_out":                            # round to its flank, once it has let go
			ev._next_breath = 1.0e9
			_put(bl, mid + out.rotated(Vector3.UP, PI * 0.5) * 60.0)
		return ev.mode == "ground" and float(bl.boss_rec().reel_t) > 1.0)
	_ok(open > 1.5 and hero.vitals.max_hp - hero.vitals.hp <= 8.0, "RO5 after it, it stands open; and whoever gets to its flank has got away", "open %.1f s, lost %.0f" % [open, hero.vitals.max_hp - hero.vitals.hp])
	# RO10: the floor glows where it lay; beside it nothing, on it he burns, and after `stays_s` it is a floor again
	bl = _on(mid, mid + out * 90.0)
	ev = bl.event as LordRoost
	var hurt: Array = []
	for on_it: bool in [false, true]:
		bl.boss_rec().cell = mid
		_put(bl, mid + out.rotated(Vector3.UP, PI * 0.5) * 60.0)
		bl.boss_rec().reel_t = 0.0
		ev._glows = {cell = mid, yaw = atan2(out.x, out.z), radius = float(bl.boss_rec().radius), until = bl.best.sim_time + 4.0}
		ev._glow_at = 0.0
		ev._next_breath = 1.0e9
		if on_it:
			_put(bl, mid + out.rotated(Vector3.UP, 0.35) * 70.0)
		var before: float = hero.vitals.hp
		bl.boss_rec()["db_seated"] = true
		_tick(bl, 2.0)
		hurt.append(before - hero.vitals.hp)
	_tick(bl, 2.5)
	var cooled := ev._glows.is_empty()
	_ok(float(hurt[0]) == 0.0 and float(hurt[1]) > 5.0 and cooled, "RO10 the floor glows where the fire lay: beside it nothing, on it he burns, and then it is cool", "%s, cool %s" % [hurt, cooled])
	# RO6
	for hits: int in [0, 3]:
		bl = _on(mid, mid + Vector3(50, 0, 30))
		ev = bl.event as LordRoost
		rec = bl.boss_rec()
		var ai: MonsterAI = rec.ai
		bl.best._damage_occupant(rec, ai.max_hp * 0.4 / maxf(ai.damage_multiplier("pierce"), 0.05), "pierce", 0, Vector3.FORWARD, 0, "melee")
		var up := ev.mode == "hover" and bl.fight.phase == 1
		var shades := 0
		var was := ""
		hero.vitals.hp = hero.vitals.max_hp
		var shot := 0
		for i in 900:
			_tick(bl, 0.034)
			if ev.mode != was:
				was = ev.mode
				shades += int(was == "shade")
				if was == "shade":
					var c := ev.cover(bl.best.world_to_cell(hero.global_position))
					if c.is_finite():
						_put(bl, c)
				if hits > 0 and was == "hover":
					shot = 0
			if hits > 0 and ev.mode == "hover" and shot < hits and i % 10 == 0:
				bl.best._damage_occupant(rec, 2.0, "pierce", 0, Vector3.UP, 0, "arrow")
				shot += 1
			if ev.mode == "ground":
				break
		if hits > 0:
			LordEvent.planted_cut_short = false
			_tick(bl, 0.2)
			_ok(not ev.owes() and not rec.has("hp_floor"), "RO7 and shot down before its second pass it owes nothing more: it can be hurt again")
			LordEvent.planted_cut_short = true
		if hits == 0:
			var burning := bl.hazards.filter(func(h: Dictionary) -> bool: return String(h.kind) == "fire").size()
			_ok(up and shades == 2 and burning > 10 and hero.vitals.max_hp - hero.vitals.hp < 6.0 and ev.mode == "ground" and (rec.cell as Vector3).y < mid.y + 10.0, "RO6 up; twice a shade and then fire along it, which stays; beside it nobody burns; then it lands", "up %s, %d shades, %d places burn, lost %.0f, %s" % [up, shades, burning, hero.vitals.max_hp - hero.vitals.hp, ev.mode])
			_put(bl, bl.best.world_to_cell(bl.hazards[3].at as Vector3))
			var h0 := hero.vitals.hp
			_tick(bl, 2.0)
			_ok(hero.vitals.hp < h0 - 5.0, "RO6 planted: who steps into it burns", "%.0f" % (h0 - hero.vitals.hp))
		else:
			_ok(up and shades == 0 and ev.mode == "ground" and float(rec.reel_t) > 2.0 and String(rec.reel_kind) == "staggered", "RO7 three hits in the air bring it down, and it lies open", "%s, %.1f s %s, up %s, %d shades, %d hits" % [ev.mode, float(rec.reel_t), rec.reel_kind, up, shades, shot])
	# RO8
	bl = _on(mid, mid + Vector3(0, 0, 150))
	ev = bl.event as LordRoost
	rec = bl.boss_rec()
	var ai2: MonsterAI = rec.ai
	bl._phases(bl.fight.on_hp(0.2), 0)
	ai2.hp = ai2.max_hp * 0.2
	ev.mode = "ground"
	rec.erase("aloft")
	rec.cell = mid
	ev._next_breath = 0.0
	var far := 0.0
	var blew := 0
	var last := ""
	for i in 500:
		hero.vitals.hp = hero.vitals.max_hp
		_tick(bl, 0.034)
		far = maxf(far, ((rec.cell as Vector3) - mid).length() * S)
		if ev.mode != last:
			last = ev.mode
			blew += int(last == "breath_out")
	_ok(bl.fight.phase == 2 and far < 2.0 and blew >= 2, "RO8 on its hoard it stays, and breathes at whoever stays off", "%.1f m from it at most, %d breaths in 17 s" % [far, blew])
	# RO9
	ev.write()
	var st := ev.pieces.state.duplicate()
	bl = _mount(false)
	ev = bl.event as LordRoost
	_ok(bl.fight.phase == 2 and ev.pieces.state == st and ev.mode == "ground" and (bl.boss_rec().cell as Vector3).y < mid.y + 20.0, "RO9 a load in the middle finds it on the ground, in its phase, its stones as they were", "%s, phase %d" % [ev.mode, bl.fight.phase])
	bl.boss_rec().cell = mid + Vector3(0, 70, 0)
	bl.best._damage_occupant(bl.boss_rec(), 1.0e6, "pierce", 0, Vector3.UP, 0, "arrow")
	_ok(bl.finished and (bl.boss_rec().cell as Vector3).y < mid.y + 10.0, "RO9 shot out of the air it lies on the floor")
	_ok(LordEvent.clip_of(bl.boss_rec()) == "lie_down" and bool(bl.boss_rec().show.dead), "RO9 and lies down from the last blow on")
