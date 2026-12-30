extends SceneTree
## The place in a fight (PlaceDanger, PlaceFight; data/combat/place.json): fights where the place kills. Beside each rule
## its planted fault, which must be seen.
##   PF1  what is read on the way of a push: an edge, lava, deep water, a fire, a set trap; not a rail, a wall, a slope, a step
##   PF2  a shove at an edge sends a body over: hurt by the height, dead of a deep one; without the edge it only gives ground
##   PF3  its loot and the kill are his who shoved it; who lives climbs out where it went over
##   PF4  lava, water and a fire do the same by their own measure; what flies has nothing to fear
##   PF5  a master and a giant are only shaken, and never lose the last breath to it
##   PF6  nobody walks into a fire by himself; one who is pushed goes in; one who is in it may come out
##   PF7  a set trap goes off under one who is pushed on it, once, and strikes who stands by
##   PF8  a foe with wits who has the hero before an edge shoves: longer wound up, told, no guard stops it, a roll does
##   PF9  those who wait come round to the side he can be driven from
##   PF10 a save with one on its way down: it stands where it went over, alive or dead as it was
##   PF11 in the valley: the hero's shove sends a bandit down a real drop, and into deep water; his pack lies on the edge
##   PF12 a bandit does not walk off a drop by himself; he sets his boot to a hero who stands before one
##   PF13 the hero, driven over, is hurt by the height; a drop he chose costs him nothing
##   godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_place_fight.gd

const U := preload("res://people/tests/t_util.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const PlaceFind := preload("res://tools/visual_audit/place_find.gd")
const FOE := "bandit_skirmisher"
const FLOOR := 48                     # the hall's floor: cells above its ground
const SZ := Vector3i(128, 80, 128)
var u = null
var lv: LivingValley
var stage: Node3D


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	u = U.new("place_fight")
	stage = Node3D.new()
	root.add_child(stage)
	_reads()
	_goes_over()
	_kinds()
	_strong()
	_own_will()
	_trap()
	_drives()
	_sides()
	_saved()
	stage.queue_free()
	await _valley()
	quit(u.finish())


# ------------------------------------------------------------------ a hall made for it

## A floor 8 m square. East of x = 80 a chasm of `deep` cells, 24 wide (behind it floor again); `what` lies in it.
func _hall(deep: int, bodies: Array, what := "", rail := false) -> DungeonBestiary:
	var pal := VoxelPalette.new()
	pal.groups[&"ember"] = [9]
	var vol := VoxelVolume.new()
	vol.create(SZ)
	var reach := {}
	for x in SZ.x:
		for z in SZ.z:
			var gap := x >= 80 and x < 104
			var top := FLOOR - deep if gap else FLOOR
			for y in top:
				vol.set_voxel(x, y, z, 9 if gap and what == "lava" and y == top - 1 else 1)
			if rail and x == 79:
				for y in range(FLOOR, FLOOR + 12):
					vol.set_voxel(x, y, z, 1)
			if x > 5 and x < 75 and z > 5 and z < 122:
				reach[Vector3i(x, FLOOR, z)] = true
	var occ: Array = []
	for b: Array in bodies:
		occ.append({id = "site_test#%d" % occ.size(), uid = occ.size() + 1, species = String(b[0]), display_name = String(b[0]).capitalize(), room_id = "r",
			matter = "", hoard = "", cell = Vector3i(int(b[1]), FLOOR, int(b[2])), yaw = 0.0})
	var built := {volume = vol, pal = pal, origin = Vector3i.ZERO, rooms = {}, entrance_pos = Vector3i(10, FLOOR, 10)}
	var cols := {}
	for p: Vector3i in reach:
		cols[Vector2i(p.x, p.z)] = PackedInt32Array([p.y])
	var md := MonsterData.new()
	var pre := {monster_data = md, md_res = md.load_all(), stand_cols = cols, roster = [{species = "goblin_tribe", count = [1, 1], where = "side_room", matter = ""}],
		paths = DungeonPaths.build(cols), layout = {ok = true, occupants = occ, lair_rooms = {}, errors = [], layout_hash = ""}}
	var best := DungeonBestiary.new()
	stage.add_child(best)
	best.pre_planned = pre
	best.setup(built, reach, 7, Vector3.ZERO, Vector3.ZERO, false, pre.roster)
	if what == "water":
		best.place.water_fn = func(p: Vector3) -> float: return (FLOOR - 3) / 16.0 if p.x >= 5.0 and p.x < 6.5 else -INF
	return best


func _drop(best: DungeonBestiary) -> void:
	best.prepare_for_teardown()
	best.free()


func _run_for(best: DungeonBestiary, s: float, rows: Array = []) -> void:
	for i in int(s * 30.0):
		best.tick_combat(1.0 / 30.0, rows)


func _at(x: int, z := 60) -> Vector3:
	return Vector3(x, FLOOR, z) / 16.0


# ------------------------------------------------------------------ the hall's tests

func _reads() -> void:
	var b := _hall(40, [["goblin_tribe", 72, 60]])
	var d := b.place.ahead(_at(72), Vector3.RIGHT, 1.0)
	u.check(d.get("kind", "") == "edge" and absf(float(d.get("drop", 0.0)) - 2.5) < 0.2, "PF1 an edge is read, and how deep it is", d)
	u.check(b.place.ahead(_at(40), Vector3.RIGHT, 1.0).is_empty(), "PF1 planted, in the middle of the floor there is none")
	u.check(b.place.ahead(_at(72), Vector3.LEFT, 1.0).is_empty(), "PF1 nor away from it")
	var fires := [{"at": _at(40), "r": 1.0}]
	b.place.fires_fn = func() -> Array: return fires
	u.check(b.place.ahead(_at(20), Vector3.RIGHT, 1.0).get("kind", "") == "fire", "PF1 a fire on the floor is read")
	_drop(b)
	b = _hall(40, [["goblin_tribe", 72, 60]], "", true)
	u.check(b.place.ahead(_at(72), Vector3.RIGHT, 1.0).is_empty(), "PF1 a rail keeps him")
	_drop(b)
	b = _hall(10, [["goblin_tribe", 72, 60]])
	u.check(b.place.ahead(_at(72), Vector3.RIGHT, 1.0).is_empty(), "PF1 a drop to the knee is no edge")
	_drop(b)
	b = _hall(26, [["goblin_tribe", 72, 60]], "lava")
	u.check(b.place.ahead(_at(72), Vector3.RIGHT, 1.0).get("kind", "") == "lava", "PF1 lava is read")
	_drop(b)
	b = _hall(26, [["goblin_tribe", 72, 60]], "water")
	u.check(b.place.ahead(_at(72), Vector3.RIGHT, 1.0).get("kind", "") == "water", "PF1 deep water is read", b.place.ahead(_at(72), Vector3.RIGHT, 1.0))
	_drop(b)
	var slope := PlaceDanger.new()
	slope.floor_fn = func(p: Vector3) -> Dictionary: return {"y": -p.x, "lava": false}
	u.check(slope.ahead(Vector3.ZERO, Vector3.RIGHT, 1.5).is_empty(), "PF1 a slope of one in one is no edge")
	slope.floor_fn = func(p: Vector3) -> Dictionary: return {"y": -p.x * 3.0, "lava": false}
	u.check(slope.ahead(Vector3.ZERO, Vector3.RIGHT, 1.5).get("kind", "") == "edge", "PF1 one of three in one is")


func _goes_over() -> void:
	var b := _hall(24, [["goblin_tribe", 71, 60], ["goblin_tribe", 40, 100]])
	var g := b.occupants[0]
	var ai: MonsterAI = g.ai
	var hits: Array = []
	b.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	u.check(not b.drive(g.id, Vector3.RIGHT, 0).is_empty() and bool(g.alive) and ai.hp < ai.max_hp * 0.85, "PF2 over a low edge: hurt by the height, alive", [ai.hp, ai.max_hp])
	b.tick_combat(1.0 / 30.0, [])
	var lowest := INF
	for i in 24:
		b.tick_combat(1.0 / 30.0, [])
		lowest = minf(lowest, b._body_pos(g).y)
	u.check(absf(lowest - float(FLOOR - 24) / 16.0) < 0.15 and b._is_below(g), "PF2 it lies at the bottom, out of a blade's reach", lowest)
	u.check(not bool(b.apply_player_melee_hit(Vector3.ZERO, Vector3.RIGHT, {"reach_m": 1.5}, _at(66)).hit), "PF2 and is not struck there")
	_run_for(b, 3.0)
	u.check(not g.has("over") and b._body_pos(g).distance_to(_at(71)) < 0.7, "PF3 it climbs out where it went over", b._body_pos(g))
	var o := b.occupants[1]
	var was := Vector3(o.cell)
	var hp := float((o.ai as MonsterAI).hp)
	u.check(b.drive(o.id, Vector3.RIGHT, 0).is_empty() and (o.ai as MonsterAI).hp == hp and Vector3(o.cell) == was, "PF2 planted, with floor behind it a push is only a push")
	_drop(b)
	b = _hall(46, [["goblin_tribe", 71, 60]])
	g = b.occupants[0]
	hits.clear()
	var loot: Array = []
	b.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	b.loot_rolled.connect(func(l: Dictionary) -> void: loot.append(l))
	(g.ai as MonsterAI).hp = (g.ai as MonsterAI).max_hp * 0.4
	b.drive(g.id, Vector3.RIGHT, 2)
	u.check(not bool(g.alive) and int(b.kills_by_slot.get(2, 0)) == 1 and hits.size() == 1 and bool(hits[0].defeated) and int(hits[0].slot) == 2, "PF3 dead of the fall, and the kill is his who shoved", [b.kills_by_slot, hits.size()])
	u.check(bool(g.loot_rolled) and (b.loot_by_slot.get(2, []) as Array).size() == 1, "PF3 what it carried is his", b.loot_by_slot)
	_run_for(b, 4.0)
	u.check(b._body_pos(g).y < _at(71).y - 2.0, "PF3 and the body lies below")
	_drop(b)


func _kinds() -> void:
	var part := {}
	for what: String in ["lava", "water"]:
		var b := _hall(26, [["goblin_tribe", 71, 60]], what)
		var g := b.occupants[0]
		b.drive(g.id, Vector3.RIGHT, 0)
		part[what] = 1.0 - maxf(0.0, (g.ai as MonsterAI).hp) / (g.ai as MonsterAI).max_hp
		u.check(float(part[what]) > 0.1 and (not bool(g.alive) or float(g.reel_t) > 1.0), "PF4 %s takes its part, and time" % what, [part[what], g.reel_t])
		_drop(b)
	u.check(float(part.lava) > float(part.water), "PF4 lava more than water", part)
	var w := _hall(40, [["restless_ghost", 71, 60]])
	u.check(w.drive(w.occupants[0].id, Vector3.RIGHT, 0).is_empty(), "PF4 a ghost has nothing to fear from an edge")
	_drop(w)


func _strong() -> void:
	var b := _hall(46, [["goblin_tribe", 71, 60]])
	var g := b.occupants[0]
	var ai: MonsterAI = g.ai
	g["db_boss"] = "test"
	b.drive(g.id, Vector3.RIGHT, 0)
	u.check(bool(g.alive) and not g.has("over") and ai.hp < ai.max_hp and ai.hp > ai.max_hp * 0.8, "PF5 a master is shaken, no more", [ai.hp, ai.max_hp])
	var hp := ai.hp
	b.drive(g.id, Vector3.RIGHT, 0)
	u.check(ai.hp == hp, "PF5 and not again at once")
	ai.hp = 20.0
	for i in 60:
		_run_for(b, 0.5)
		g.cell = Vector3(71, FLOOR, 60)
		b.drive(g.id, Vector3.RIGHT, 0)
	u.check(bool(g.alive) and ai.hp > 0.0, "PF5 however often: no master is won by pushing", ai.hp)
	g.erase("db_boss")
	g["place_at"] = -INF
	ai.hp = 20.0
	g.cell = Vector3(71, FLOOR, 60)
	b.drive(g.id, Vector3.RIGHT, 0)
	u.check(not bool(g.alive), "PF5 planted, the same one as nobody's master is dead of it")
	_drop(b)


func _own_will() -> void:
	var b := _hall(40, [["goblin_tribe", 30, 60]])
	var g := b.occupants[0]
	var fires := [{"at": _at(48), "r": 0.7}]
	b.place.fires_fn = func() -> Array: return fires
	var into := false
	for i in 120:
		g.cell = b._move_clamped(g, Vector3(g.cell), Vector3(g.cell) + Vector3(1.5, 0.0, 0.0))
		into = into or not b.place.burning(b.cell_to_world(g.cell)).is_empty()
	u.check(not into and Vector3(g.cell).x > 60.0, "PF6 it goes round a fire, not through it", g.cell)
	g.cell = Vector3(30, FLOOR, 60)
	b.nudge_target(g.id, Vector3(0.9, 0.0, 0.0))
	u.check(not b.place.burning(b.cell_to_world(g.cell)).is_empty(), "PF6 pushed, it goes in", g.cell)
	for i in 30:
		g.cell = b._move_clamped(g, Vector3(g.cell), Vector3(g.cell) + Vector3(-1.5, 0.0, 0.0))
	u.check(b.place.burning(b.cell_to_world(g.cell)).is_empty(), "PF6 and may come out again")
	fires.clear()
	g.cell = Vector3(30, FLOOR, 60)
	into = false
	for i in 20:
		g.cell = b._move_clamped(g, Vector3(g.cell), Vector3(g.cell) + Vector3(1.5, 0.0, 0.0))
		into = into or Vector3(g.cell).distance_to(Vector3(48, FLOOR, 60)) < 8.0
	u.check(into, "PF6 planted, with no fire it goes straight over the place")
	_drop(b)


func _trap() -> void:
	var b := _hall(40, [["goblin_tribe", 30, 60], ["goblin_tribe", 48, 70], ["goblin_tribe", 30, 110]])
	var g := b.occupants[0]
	var set_ := {"id": "trap:t", "trap": "rockfall", "pos": _at(44)}
	var sprung := [0]
	b.place.load_fn = func(p: Vector3) -> Dictionary: return set_ if sprung[0] == 0 and p.distance_to(set_.pos) < 0.5 else {}
	b.place.spring_fn = func(_l: Dictionary) -> bool:
		sprung[0] += 1
		return true
	var by: MonsterAI = b.occupants[1].ai
	var far: MonsterAI = b.occupants[2].ai
	b.drive(g.id, Vector3.RIGHT, 0)
	u.check(sprung[0] == 1 and (g.ai as MonsterAI).hp < (g.ai as MonsterAI).max_hp * 0.7, "PF7 pushed on the plate, it is under what comes down", [(g.ai as MonsterAI).hp, sprung])
	u.check(by.hp < by.max_hp and far.hp == far.max_hp, "PF7 so is one who stands by, and nobody else", [by.hp, far.hp])
	b.drive(g.id, Vector3.RIGHT, 0)
	u.check(sprung[0] == 1, "PF7 it goes off once")
	set_.trap = "alarm_bell"
	sprung[0] = 0
	u.check(b.drive(b.occupants[2].id, Vector3.RIGHT, 0).is_empty() and sprung[0] == 0, "PF7 planted, a bell is no load")
	_drop(b)


func _hero(at: Vector3) -> RigActor:
	var a := RigActor.new()
	stage.add_child(a)
	a.setup(RigParts.villager(), RigWorld.style(&"default"), RigBake.material(), null, &"blade", 990786)
	a.standalone = false
	a.global_position = at
	return a


## A bandit at x = 50 strikes at a hero at `x`: how the fight begins, blow by blow. {drove, told, windup, heavy, result, knock}
func _bout(b: DungeonBestiary, a: RigActor, x: int, secs := 6.0, answer := Callable()) -> Dictionary:
	var out := {"told": "", "windup": 0.0, "heavy": false, "drove": "", "result": "", "knock": 0.0, "blows": 0}
	var g := b.occupants[0]
	a.global_position = _at(x)
	a._pending_knock = Vector3.ZERO
	var seen := func(_id: String, _who: String, kind: String) -> void: out.told = kind
	var met := func(e: Dictionary) -> void:
		out.blows = int(out.blows) + 1
		if out.result == "":
			out.result = String(e.result)
			out.knock = a._pending_knock.length()
			out.drove = String((e.get("drove", {}) as Dictionary).get("kind", ""))
	b.drives.connect(seen)
	b.enemy_attack_resolved.connect(met)
	var rows := [{"slot": 0, "actor": a, "untouchable": false}]
	for i in int(secs * 30.0):
		a.vitals.hp = a.vitals.max_hp
		a.global_position = _at(x)
		b.tick_combat(1.0 / 30.0, rows)
		if float(g.hold_t) > 0.0:
			out.windup = maxf(out.windup, float(g.hold_t))
			for r: Dictionary in b.get_lock_on_candidates():
				out.heavy = bool(out.heavy) or bool(r.heavy)
			if answer.is_valid():
				answer.call(float(g.hold_t))
		if out.result != "":
			break
	b.drives.disconnect(seen)
	b.enemy_attack_resolved.disconnect(met)
	return out


func _drives() -> void:
	var b := _hall(40, [["bandit", 50, 60]])
	var a := _hero(_at(73))
	var g := b.occupants[0]
	g.awake = true
	a.rotation.y = -PI / 2.0                       # his face to it, his back to the drop
	var r := _bout(b, a, 73)
	u.check(r.told == "edge" and r.drove == "edge", "PF8 with the hero before an edge it shoves, and that is told", r)
	u.check(float(r.windup) >= 0.9 and bool(r.heavy), "PF8 the shove is longer wound up and shown as a heavy one", r)
	u.check(float(r.knock) > 6.0, "PF8 and carries him off his ground", r.knock)
	_drop(b)
	b = _hall(40, [["bandit", 50, 60]])
	b.occupants[0].awake = true
	a.fsm.set_block(true)
	a.fsm.tick(0.3)
	r = _bout(b, a, 73)
	u.check(a.fsm.state != ActionFSM.State.BLOCK and r.result == "hit" and float(r.knock) > 6.0, "PF8 no guard stops it", r)
	_drop(b)
	a.fsm.revive()
	b = _hall(40, [["bandit", 50, 60]])
	b.occupants[0].awake = true
	r = _bout(b, a, 73, 6.0, func(left: float) -> void:
		if left < 0.12 and a.fsm.state == ActionFSM.State.IDLE:
			a.fsm.dodge()
			a.fsm.tick(0.06))
	u.check(r.told == "edge" and r.result == "dodged" and r.drove == "" and float(r.knock) == 0.0, "PF8 a roll does", r)
	_drop(b)
	a.fsm.revive()
	b = _hall(40, [["bandit", 50, 60]])
	b.occupants[0].awake = true
	r = _bout(b, a, 60)
	u.check(r.result != "" and r.told == "" and r.drove == "" and float(r.knock) < 2.0, "PF8 planted, away from the edge it strikes as ever", r)
	_drop(b)
	a.fsm.revive()
	b = _hall(40, [["ghoul", 50, 60]])
	b.occupants[0].awake = true
	r = _bout(b, a, 73)
	u.check(r.result != "" and r.told == "", "PF8 the dead without wits do not think of it", r)
	_drop(b)
	a.free()


func _sides() -> void:
	var off := {}
	for deep: int in [40, 0]:
		var b := _hall(deep, [["bandit", 66, 80]])
		var a := _hero(_at(70))
		var g := b.occupants[0]
		g.awake = true
		var rows := [{"slot": 0, "actor": a, "untouchable": false}]
		for i in 40:
			b._press_side(g, rows)
			b.sim_time += 0.1
		var from := (b.cell_to_world(g.cell) - _at(70)) * Vector3(1, 0, 1)
		off[deep] = from.normalized().dot(Vector3.LEFT)
		_drop(b)
		a.free()
	u.check(float(off[40]) > 0.8, "PF9 who waits comes round to the side he can be driven from", off)
	u.check(float(off[0]) < 0.6, "PF9 planted, with no edge there it stays where it is", off)


func _saved() -> void:
	var b := _hall(46, [["goblin_tribe", 71, 60], ["goblin_tribe", 71, 90]])
	var g := b.occupants[0]
	var o := b.occupants[1]
	(o.ai as MonsterAI).hp = 5.0
	(g.ai as MonsterAI).hp = (g.ai as MonsterAI).max_hp
	b.place.floor_fn = func(p: Vector3) -> Dictionary:      # a drop it lives through
		return {"y": 3.0 if p.x < 5.0 else 0.5, "lava": false}
	b.drive(g.id, Vector3.RIGHT, 0)
	b.drive(o.id, Vector3.RIGHT, 0)
	_run_for(b, 0.3)
	var hp := (g.ai as MonsterAI).hp
	var st: Dictionary = JSON.parse_string(JSON.stringify(b.capture_state()))
	u.check(bool(g.alive) and g.has("over") and not bool(o.alive), "PF10 one is on its way down, one is dead of it", [hp, o.alive])
	_run_for(b, 0.4)
	u.check(b.restore_state(st) == "", "PF10 the save is taken")
	u.check(bool(g.alive) and not g.has("over") and absf((g.ai as MonsterAI).hp - hp) < 0.1 and b._body_pos(g).distance_to(_at(71)) < 0.7, "PF10 it stands where it went over, as hurt as it was", [b._body_pos(g), (g.ai as MonsterAI).hp])
	u.check(not bool(o.alive) and bool(o.loot_rolled), "PF10 the dead one is dead, and its loot was given once")
	u.check(b._stand_at(Vector3(g.cell)).x >= 0, "PF10 and has a floor under it")
	_drop(b)


# ------------------------------------------------------------------ the valley

func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _foe() -> Dictionary:
	return lv.combat_encounters._targets_by_id[FOE]


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, lv.world.ground_y_at(p.x, p.z), p.z)


func _set_foe(at: Vector3, yaw: float) -> Dictionary:
	var f := _foe()
	lv.combat_encounters._bandit_home = at           # (his leash goes with him)
	f["far_t"] = 0.0
	f["hp"] = f["max_hp"]
	f["alive"] = true
	f["state"] = "chase"
	f["stagger_t"] = 0.0
	f["cooldown_t"] = 9.0
	f["aggro"] = true
	f["blocking"] = false
	f["pos"] = at
	f["home_pos"] = at
	f["yaw"] = yaw
	return f


func _put(at: Vector3, yaw: float) -> void:
	lv.world.teleport_player(lv.player_actor, at + Vector3(0.0, 0.05, 0.0))
	lv.player_ctrl.cam_yaw = wrapf(yaw + PI, -PI, PI)
	lv.player_actor.face_yaw = yaw
	lv.player_actor.rotation.y = yaw
	lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
	lv.player_actor.vitals.stamina = lv.player_actor.vitals.max_stamina
	for i in 600:
		await physics_frame
		if not lv.world.is_held(lv.player_actor) and lv.player_actor.is_on_floor():
			break
	await _settle(3)
	await LJ.answer_official(self, lv)      # the drop may lie at the bridge: its warden asks his toll, and while a card is open every foe waits


func _valley() -> void:
	var base := OS.get_user_data_dir().path_join("place_fight")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _settle(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	lv.player_ctrl.input_enabled = false
	lv.session.weather_sim.weather_state = "clear"
	var ce := lv.combat_encounters
	for f: Dictionary in ce._fighters:
		if String(f["id"]) != FOE:
			f["present"] = false
			f["pos"] = (f["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)
	var edge: Dictionary = await PlaceFind.near(lv, _foe()["home_pos"], "edge")
	var wet: Dictionary = await PlaceFind.near(lv, _foe()["home_pos"], "water")
	print("PLACE edge %s water %s" % [edge, wet])
	if u.check(not edge.is_empty(), "PF11 there is a drop in the country by the camp"):
		await _valley_edge(ce, edge)
	if u.check(not wet.is_empty(), "PF11 there is deep water in the country by the camp"):
		await _valley_water(ce, wet)
	lv.prepare_for_teardown()
	lv.queue_free()
	await _settle(3)


func _shove() -> void:
	lv.player_actor.command(&"shove")
	for i in 40:
		await physics_frame


func _valley_edge(ce: ValleyCombatEncounters, e: Dictionary) -> void:
	var way: Vector3 = e.way
	var yaw := atan2(way.x, way.z)
	var feet: Vector3 = e.feet
	# his own will: he is walked at the drop and does not go
	var f := _set_foe(feet - way * 1.0, yaw)
	var at: Vector3 = f["pos"]
	for i in 200:
		at = ce.place.step(at, _ground(at + way * 0.03), true)
		at = _ground(at)
	u.check(at.y > feet.y - 1.0, "PF12 he does not walk off it", [feet, at])
	var raw := feet - way
	for i in 200:
		raw = _ground(raw + way * 0.03)
	u.check(raw.y < feet.y - 1.2, "PF12 planted, without the rule the same steps take him down", raw)
	# the shove
	f = _set_foe(feet, wrapf(yaw + PI, -PI, PI))
	await _put(_ground(feet - way * 1.3), yaw)
	_set_foe(feet, wrapf(yaw + PI, -PI, PI))
	await _shove()
	var last := lv.place_fight().last
	u.check(last.get("ev", "") == "went_over" and last.get("kind", "") == "edge", "PF11 the hero's shove sends him over", last)
	u.check(float(f["hp"]) < float(f["max_hp"]) * 0.85, "PF11 the ground hurts him", [f["hp"], f["max_hp"]])
	for i in 60:
		await physics_frame
	u.check(not bool(f["alive"]) or (f["pos"] as Vector3).y < feet.y - 1.0, "PF11 and he is below", f["pos"])
	# dead of it
	f = _set_foe(feet, wrapf(yaw + PI, -PI, PI))
	(f["actor"] as EncounterActor).stand_up(feet, yaw)
	f.erase("over")
	f.erase("over_from")
	f["loot_dropped"] = false
	f["hp"] = 6.0
	var packs := ce._loot_drops.size()
	ce.drive(FOE, way, 0)
	u.check(not bool(f["alive"]) and ce._loot_drops.size() == packs + 1 and absf((ce._loot_drops[-1]["pos"] as Vector3).y - feet.y) < 0.6, "PF11 dead of it, his pack lies on the edge", [f["alive"], ce._loot_drops.size() - packs])
	for i in 90:
		await physics_frame
	u.check((f["actor"] as Node3D).global_position.y < feet.y - 1.0, "PF11 and his body below", (f["actor"] as Node3D).global_position)
	# he drives the hero
	f["alive"] = true
	(f["actor"] as EncounterActor).stand_up(_ground(feet - way * 2.2), yaw)       # (not where the hero is put: two in one place are pressed apart)
	for k: String in ["over", "over_from", "lies_y"]:
		f.erase(k)
	f["corpse_t"] = -1.0
	f = _set_foe(_ground(feet - way * 2.2), yaw)
	ce.place.free_at = 0.0
	await _settle(3)
	await _put(_ground(feet - way * 0.25), wrapf(yaw + PI, -PI, PI))
	var stood := lv.player_actor.global_position
	f = _set_foe(_ground(feet - way * 2.2), yaw)
	u.check(not lv.hud_orchestrator.is_interaction_card_open(), "PF12 no card stands open as he is to act", LJ.card_ids(lv))
	f["cooldown_t"] = 0.0
	lv.place_fight().last = {}
	var told := false
	var shoved := false
	var fell := {}
	for i in 420:
		await physics_frame
		told = told or lv.place_fight().last.get("ev", "") == "drives"
		shoved = shoved or not lv.place_fight().driven.is_empty()
		if lv.place_fight().last.get("ev", "") == "hero_fell":
			fell = lv.place_fight().last
			break
		if not shoved:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
	print("PLACE boot: hero stood %s, now %s of %s, foe %s %s, drive %s, danger %s" % [stood, lv.player_actor.global_position, feet, f["pos"], f["state"], f.get("drive"),
		ce.place.ahead(lv.player_actor.global_position, way, 1.1)])
	u.check(told, "PF12 he sees the hero before the drop, and that is told")
	u.check(shoved, "PF12 his boot is meant to put him over")
	# (whether that one push carried him over is the ground's affair: the fall itself is set here)
	f["present"] = false
	f["pos"] = f["pos"] + Vector3(0.0, -200.0, 0.0)
	for driven: bool in [true, false]:
		await _put(feet, yaw)
		var a := lv.player_actor
		lv.place_fight().driven = {}
		lv.place_fight().last = {}
		if driven:
			lv.place_fight().hero_driven(e.d)
		a._pending_knock = way * 10.0
		for i in 120:
			await physics_frame
		var hurt := a.vitals.max_hp - a.vitals.hp
		var low := feet.y - a.global_position.y
		if driven:
			u.check(low > 1.2 and hurt > a.vitals.max_hp * 0.1, "PF13 driven over, he is hurt by the height", [low, hurt, fell])
		else:
			u.check(low > 1.2 and hurt < 1.0, "PF13 planted, the same drop of his own choice costs him nothing", [low, hurt])
		a.fsm.revive()


func _valley_water(ce: ValleyCombatEncounters, e: Dictionary) -> void:
	var way: Vector3 = e.way
	var f := _foe()
	f["present"] = true
	(f["actor"] as EncounterActor).stand_up(e.feet, 0.0)
	f = _set_foe(e.feet, 0.0)
	ce.drive(FOE, way, 0)
	u.check(bool(f["alive"]) and float(f["hp"]) < float(f["max_hp"]) and f.has("over"), "PF11 deep water takes him, and its part", [f["hp"], f["max_hp"]])
	for i in 260:
		await physics_frame
	u.check(not f.has("over") and _flat(f["pos"], e.feet) < 6.0 and ce.place.depth(f["pos"]) < 1.1, "PF11 he comes out where he went in", [f["pos"], e.feet])


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
