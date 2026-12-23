extends SceneTree
## Measures the barrow's first spider by herself (valley seed 11), all other foes held still. No pass or fail: numbers.
##   DROP  her warning, her wind-up and the drop, against a hero who stands, walks off, guards or dodges
##   BITE  20 s of her on the floor against one who stands, holds the guard, steps back at each wind-up, or dodges at it
##   SILK  her spit from 6 m, against one who stands, steps aside or dodges
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/measure_barrow_spider.gd

const DT := 1.0 / 60.0
var lv: LivingValley
var a: RigActor
var b: DungeonBestiary
var g := {}
var home := Vector3.ZERO
var blows: Array[String] = []
var said: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


## The clear floor `want` metres from the spider's place, on the side with the longest open way behind him.
func _spot(want: float) -> Vector3:
	var h := b.cell_to_world(home)
	var best := Vector3.INF
	var room := -1.0
	for k in 32:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 32.0)
		var st := b._stand_at(b.world_to_cell(Vector3(h.x, a.global_position.y, h.z) + d * want))
		if st.x < 0 or b.wall_between(home, Vector3(st)):
			continue
		var run := 0.0
		while run < 6.0 and b._stand_at(b.world_to_cell(b.cell_to_world(Vector3(st)) + d * (run + 0.25))).x >= 0:
			run += 0.25
		if run > room:
			room = run
			best = b.cell_to_world(Vector3(st))
	return best


func _fresh(me: Vector3, lurk: bool, cell: Vector3) -> void:
	await _phys(30)                       # (a guard let go under a blow stays up: a fault of its own, 2026-12-23)
	a.command(&"block", {"on": false})
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	lv._downed_t = -1.0
	lv._revive_grace_t = 0.0
	lv.world.teleport_player(a, me)
	a.velocity = Vector3.ZERO
	await _phys(60)
	a.vitals.reset()
	a.hp = a.vitals.max_hp
	g.cell = cell
	var ai := g.ai as MonsterAI
	ai.cell_pos = cell
	ai.state = &"idle"
	ai.hp = ai.max_hp
	ai.debuffs_by_slot.clear()
	g.lurk = lurk
	g.awake = not lurk
	g.hold_t = 0.0
	g.reel_t = 0.0
	g.special = ""
	g["stir_t"] = -1.0
	g["round"] = false
	g.erase("way")
	g.web_cool_t = b.sim_time + (0.0 if lurk else 1e6)
	b._dropped.clear()
	_face_her()
	blows.clear()
	said.clear()


func _face_her() -> void:
	var d := b.cell_to_world(Vector3(g.cell)) - a.global_position
	a.face_yaw = atan2(d.x, d.z)
	a.rotation.y = a.face_yaw
	lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)


func _off() -> Vector3:
	var d := a.global_position - b.cell_to_world(Vector3(g.cell))
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else Vector3.FORWARD


func _drop(what: String) -> void:
	await _fresh(_spot(4.0), true, home)
	var t := 0.0
	var stir := -1.0
	var wind := -1.0
	var land := -1.0
	var did := false
	var from := a.global_position
	while t < 9.0 and land < 0.0:
		await physics_frame
		t += DT
		if stir < 0.0 and float(g.get("stir_t", -1.0)) >= 0.0:
			stir = t
		if wind < 0.0 and String(g.special) == "drop":
			wind = t
		if not bool(g.lurk):
			land = t
			break
		if what == "guard":
			a.command(&"block", {"on": true})
		elif what == "walk off at the warning" and stir >= 0.0 or what == "walk off at the wind-up" and wind >= 0.0:
			a.command(&"move", {"dir": _off(), "sprint": false})
		elif what == "run at the wind-up" and wind >= 0.0:
			a.command(&"move", {"dir": _off(), "sprint": true})
		elif what == "dodge at the wind-up" and wind >= 0.0 and not did:
			a.command(&"dodge", {"dir": _off()})
			did = true
		elif what == "dodge 0.15 s before" and wind >= 0.0 and not did and t - wind > b._cur_windup(g) - 0.15:
			a.command(&"dodge", {"dir": _off()})
			did = true
	await _phys(3)
	print("  [DROP] %s: warned at %.2f s, wind-up at %.2f, down at %.2f (-1: never); he had gone %.1f m; blow %s; health lost %.1f" % [what, stir, wind, land, a.global_position.distance_to(from), " / ".join(blows), a.vitals.max_hp - a.hp])


func _bite(what: String) -> void:
	var me := _spot(2.5)
	var st := Vector3(b._stand_at(b.world_to_cell(me + (b.cell_to_world(home) - me).normalized() * 1.6)))
	await _fresh(me, false, st)
	var t := 0.0
	var winds := 0
	var was := false
	var lost := 0.0
	var first := -1.0
	var hp := a.hp
	var step := 0.0
	while t < 20.0:
		await physics_frame
		t += DT
		if a.hp < hp - 0.05:
			lost += hp - a.hp
			if first < 0.0:
				first = t
		a.hp = a.vitals.max_hp
		hp = a.hp
		var tele := (g.ai as MonsterAI).state == &"telegraph"
		if tele and not was:
			winds += 1
			step = 0.6
			if what == "dodge":
				a.command(&"dodge", {"dir": _off()})
		was = tele
		if what == "guard":
			_face_her()
			a.command(&"block", {"on": true})
		elif what == "step back":
			step -= DT
			a.command(&"move", {"dir": _off() if step > 0.0 else Vector3.ZERO, "sprint": false})
	var n := {}
	for s: String in blows:
		n[s] = int(n.get(s, 0)) + 1
	print("  [BITE] %s: %d wind-ups of %.2f s in 20 s, first wound at %.2f s, blows %s, health lost %.1f" % [what, winds, float(g.windup_s), first, n, lost])


func _silk(what: String) -> void:
	await _fresh(_spot(6.0), false, Vector3(b._stand_at(home)) if b._stand_at(home).x >= 0 else home)
	g.web_cool_t = 0.0
	var t := 0.0
	var wind := -1.0
	var spat := false
	var from := a.global_position
	while t < 6.0 and not spat:
		await physics_frame
		t += DT
		if wind < 0.0 and String(g.special) == "web_shot":
			wind = t
			if what == "dodge":
				a.command(&"dodge", {"dir": _off().rotated(Vector3.UP, PI / 2.0)})
		if wind >= 0.0 and what == "step aside":
			a.command(&"move", {"dir": _off().rotated(Vector3.UP, PI / 2.0), "sprint": false})
		spat = wind >= 0.0 and String(g.special) == ""
	await _phys(3)
	var bad := (g.ai as MonsterAI).debuffs_by_slot.values().map(func(d: Dictionary) -> int: return int(d.get("snared", 0)))
	print("  [SILK] %s: wind-up at %.2f s, spat %s at %.2f; he had gone %.1f m; snared for %s steps; said: %s" % [what, wind, spat, t, a.global_position.distance_to(from), bad, " / ".join(said)])


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("measure_barrow_spider")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 11
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	a = lv.player_actor
	lv.player_ctrl.input_enabled = false
	lv.action_equip_weapon_in_slot(1, "dagger", "iron")
	lv.action_select_weapon_slot(1)
	lv.action_toggle_dungeon()
	await _phys(20)
	b = lv.world.dungeon_bestiary
	b.enemy_attack_resolved.connect(func(ev: Dictionary) -> void: blows.append(String(ev.get("result", "?"))))
	b.notice.connect(func(s: String) -> void: said.append(s))
	var near := INF
	for rec: Dictionary in b.occupants:
		rec.hold_t = 1e9
		var d := b.cell_to_world(Vector3(rec.cell)).distance_to(a.global_position)
		if String(rec.species) == "giant_spider" and bool(rec.lurk) and d < near:
			near = d
			g = rec
	if g.is_empty():
		print("  no lurking spider")
	else:
		home = Vector3(g.cell)
		print("  her place %s, %.1f m from the way in; special moves %s" % [b.cell_to_world(home), near, [b._attack((g.ai as MonsterAI).species_data, "drop"), b._attack((g.ai as MonsterAI).species_data, "web_shot")]])
		for w: String in ["stand", "guard", "walk off at the warning", "walk off at the wind-up", "run at the wind-up", "dodge at the wind-up", "dodge 0.15 s before"]:
			await _drop(w)
		for w: String in ["stand", "guard", "step back", "dodge"]:
			await _bite(w)
		for w: String in ["stand", "step aside", "dodge"]:
			await _silk(w)
	print("MEASURE_BARROW_SPIDER_SUMMARY: done")
	lv.queue_free()
	await _phys(3)
	quit(0)
