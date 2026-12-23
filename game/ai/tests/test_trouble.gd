extends SceneTree
## Beside a fire, a fight or a corpse nobody makes small talk (game/ai/trouble.gd).
##   TR0 the check bites: on a quiet day the same people do talk
##   TR1 where trouble is known, how far, through which floor, and when it is over
##   TR2 a body is trouble while it lies there, and not once it is gone or on its feet again
##   TR3 the valley: by a fight and by a corpse no ordinary line is said, and what is said is about it; later they talk again
##   TR4 a line whose words whistle or whittle loses them; a habit gives way to standing and looking that way
##   TR6 the store's people (BarkDirector) keep quiet by it too
##   TR5 blows make a fight, a bout does not
## godot --headless --path game --script res://ai/tests/test_trouble.gd

const VALLEY := "res://scenes/valley/living_valley.tscn"
var _bad := 0


class Body extends Node3D:
	var dead := true


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s  (%s)" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)


func _kind(p: Vector3) -> StringName:
	return Trouble.near(p).get("kind", &"")


## Two hours of a player walking from one person to the next: the lines said, ordinary and about trouble.
func _walk(d: AiDirector, words: Array, trouble: Callable) -> Array[int]:
	var n: Array[int] = [0, 0]
	for round_ in 4:
		for a: ValleyResidents.Agent in d.residents.agents:
			if a.phase != ValleyResidents.PH_AT:
				continue
			trouble.call(a.pos)
			for step in 12:
				var before := d.gate.shown
				d.gate.now_s += 5.0
				# Whoever has no body yet speaks on the strip. Its captions leave with the frames, and none pass in here: one
				# left standing would keep everybody quiet for good.
				if d.gate._strip != null and is_instance_valid(d.gate._strip) and d.gate._strip.has_method(&"clear_captions"):
					d.gate._strip.call(&"clear_captions")
				d.residents.tick_barks(1.0, a.pos + Vector3(0, 0, 1.5 if step % 2 == 0 else 12.0), Vector3.ZERO)
				for k in d.gate.shown - before:           # (the log keeps 64 lines and then stays as long as it is)
					n[1 if String(d.gate.log[-1 - k].text) in words else 0] += 1
	return n


func _run() -> void:
	Trouble.clear()
	var o := Vector3(3, 1, 3)
	var quiet := _kind(o)
	Trouble.tell(Trouble.CORPSE, 1, o, 30.0)
	var seen := [_kind(o + Vector3(8, 0, 0)), _kind(o + Vector3(14, 0, 0)), _kind(o + Vector3(1, 5, 0))]
	Trouble.tell(Trouble.FIGHT, 2, o + Vector3(18, 0, 0), 0.05)
	Trouble.tell(Trouble.FIRE, 3, o + Vector3(0, 9, 30), 0.05)
	var worst := _kind(o)
	OS.delay_msec(80)
	var later := _kind(o)
	Trouble.over(Trouble.CORPSE, 1)
	_ok("TR1 where, how far, how long", quiet == &"" and seen == [&"corpse", &"", &""] and worst == &"fire" and later == &"corpse" and _kind(o) == &"" and not Trouble.any(),
		"%s, worst %s, later %s" % [seen, worst, later])

	var b := Body.new()
	root.add_child(b)
	Trouble.body(b)
	var lies := _kind(Vector3(2, 0, 0))
	b.dead = false
	var up := _kind(Vector3(2, 0, 0))
	b.dead = true
	Trouble.body(b)
	b.free()
	_ok("TR2 a body, while it lies there", lies == &"corpse" and up == &"" and _kind(Vector3.ZERO) == &"" and not Trouble.any(), "%s, then '%s'" % [lies, up])

	var foe := RigActor.new()
	foe.set_meta(&"bout", true)
	var hero := RigActor.new()
	root.add_child(hero)
	hero.setup(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 5, lineage_seed = 5, culture = &"hearthfolk", role = &"commoner", wealth = &"common", sex = &"m", age_band = &"adult"},
			{culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})), ResourceLoader.load("res://rig/styles/default.tres") as RigStyle, RigBake.material(), null, &"", 1)
	root.add_child(foe)
	await physics_frame
	var blow := {attacker = foe, attacker_id = 9, target = hero, target_id = 1, push = Vector3(0, 0, 1), dir = Vector3(0, 0, 1), kind = &"swing", swing = &"right", heavy = false, family = &"blade",
		style = &"simple", stance = &"guard", damage = 1.0, dtype = "cut", knock = 0.0, poise = 0.0, guard_break = false, zone = &"torso", from_back = false, point = Vector3.ZERO, riposte = false}
	hero.receive_hit(blow.duplicate())
	var bout := Trouble.any()
	foe.remove_meta(&"bout")
	hero.receive_hit(blow.duplicate())
	_ok("TR5 blows make a fight, a bout does not", not bout and _kind(hero.global_position) == &"fight", "bout %s, blow '%s'" % [bout, _kind(hero.global_position)])
	hero.free()
	foe.free()
	Trouble.clear()

	var tmp := OS.get_user_data_dir().path_join("trouble_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := (load(VALLEY) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for k in 4:
		await physics_frame
		await process_frame
	lv.set_process(false)
	lv._mount_ai_stack(true)
	var d := lv.ai_director
	for k in 60:
		d.tick(0.1)
	var said: Dictionary = AiData.load_doc("ambient_barks").get("trouble", {})
	var words: Array = (said.fight as Array) + (said.corpse as Array)
	var calm := _walk(d, words, func(_p: Vector3) -> void: pass)
	_ok("TR0 on a quiet day they talk", calm[0] > 10 and calm[1] == 0, "%d ordinary lines, %d of trouble" % calm)
	for kind: StringName in [Trouble.FIGHT, Trouble.CORPSE]:
		var got := _walk(d, words, func(p: Vector3) -> void: Trouble.tell(kind, "t", p + Vector3(3, 0, 0), 60.0))
		_ok("TR3 by a %s" % kind, got[0] == 0 and got[1] > 0, "%d ordinary lines, %d about it" % got)
	Trouble.clear()
	var spent := _walk(d, words, func(_p: Vector3) -> void: pass)
	# Three walks round the hamlet have used up what these people have to say in a day (LineMemory: nobody says the same
	# thing twice to the player in a day): the same day is quiet whether there was trouble or not. The next one is not.
	d.gate.line_memory()._slots.clear()
	d.gate._line_last.clear()
	var again := _walk(d, words, func(_p: Vector3) -> void: pass)
	_ok("TR3 and afterwards they talk again", again[0] > 10 and again[1] == 0, "%d ordinary lines the next day, %d more on the same one" % [again[0], spent[0]])

	var who: ValleyResidents.Agent = d.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.rig != null)[0]
	var at := who.rig.global_position
	var line := [{"who": 7, "text": "Good day. *whistles a jig*"}]
	var free_text := line.duplicate(true)
	SaidGestures.fit(free_text, 7, who.rig)
	var stand := {&"plant": Vector3.RIGHT}
	Trouble.tell(Trouble.CORPSE, "x", at + who.rig.global_basis.x * 4.0, 60.0)
	SaidGestures.fit(line, 7, who.rig)
	var arms := false
	var turned := 0.0
	for k in 40:
		var p := IdleManners.apply(stand.duplicate(), who.look, k * 1.7, true, true, who.rig)
		arms = arms or p.has(&"upper_arm_r")
		turned = (p[&"head"] as Vector3).y + (p[&"torso"] as Vector3).y
	Trouble.clear()
	var before := false
	for k in 40:
		before = before or IdleManners.apply(stand.duplicate(), who.look, k * 1.7, true, true, who.rig).has(&"upper_arm_r")
	_ok("TR4 no whistling, no habits, eyes that way", "whistles" in String(free_text[0].text) and String(line[0].text) == "Good day." and before and not arms and turned > 0.9,
		"'%s', turned %.0f degrees" % [line[0].text, rad_to_deg(turned)])
	# the store's people (the inn, and the valley's deeds) speak through BarkDirector
	var dl: Object = lv._deeds_presenter()._deeds()
	var folk: Array = dl.store.persons.keys().filter(func(id: int) -> bool: return not dl.store.is_player(id)).slice(0, 9)
	var spots := {}
	for i in folk.size():
		spots[folk[i]] = Vector3(i % 3, 0, i / 3)
	var small := func(secs: int) -> int:
		dl.barks.log.clear()
		for k in secs * 2:
			dl.barks.update(0.5, [{"id": 0, "pos": Vector3(1, 0, 1)}], spots)
		return dl.barks.log.filter(func(l: Dictionary) -> bool: return String(l.kind) in ["idle", "quirk"]).size()
	Trouble.tell(Trouble.CORPSE, "b", Vector3(2, 0, 2), 60.0)
	var hushed: int = small.call(300)
	Trouble.clear()
	var chat: int = small.call(300)
	_ok("TR6 nor do the inn's", hushed == 0 and chat > 3, "%d small talk beside the body, %d without it" % [hushed, chat])
	lv.queue_free()
	await process_frame
	print("test_trouble: %d failed" % _bad)
	quit(1 if _bad else 0)
