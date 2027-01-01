extends SceneTree
## What the game told nobody about before 29 December and now tells the bridge (docs/cloud/au/SILENT.md).
##   TS1  every row of data/audio/deeds.json has its file (planted: a row whose cue has none is found)
##   TS2  a scene's deed is heard at the hero or where it is said to be; a scene without a bridge is owed nothing
##   TS3  a lock, a key, a trap made safe, a way that opens: each its own sound; what is worked by hand has its own already
##   TS4  a torch is heard as it takes, burns on, and dies; a lantern clicks and burns without a sound
##   TS5  the beasts of the hall he stands in are listened to beside those of the wilds (planted: the old choice loses them)
##   TS6  an archer's shot is a string, not a blade; a man who reels cries out, a wolf does not cry like a man
##   TS7  blows between others are heard near him, not far off, and not more than one in a moment
##   TS8  kneeling is heard; no name of a sound of the pages is left without a file
##   godot --headless --path game --script res://audio/tests/test_told_sounds.gd


class Hero extends Node3D:
	var slot := 0
	var rig: Node3D = null


class Scene extends Node3D:
	var audio_bridge: WorldAudioBridge = null
	var player_actor: Node3D = null
	var session: Object = null
	var local_slot := 0


class Hall extends DungeonBestiary:
	var rows: Array = []
	func get_lock_on_candidates(_slot: int = 0, _lockable_only := true) -> Array:
		return rows


class World extends Node3D:
	var dungeon_bestiary: DungeonBestiary = null
	var here: DungeonBestiary = null
	func bestiary_at(_p: Vector3) -> DungeonBestiary:
		return here


class Director extends AiDirector:
	var ear := Vector3.ZERO
	func _listener() -> Dictionary:
		return {"pos": ear, "fwd": Vector3.FORWARD}


var _pass := 0
var _fail := 0
var _s: Scene = null
var _bank: SoundBank = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, got := "") -> void:
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, what, "" if cond or got == "" else ": " + got])
	_pass += int(cond)
	_fail += int(not cond)


func _heard() -> Array:
	return _s.audio_bridge.event_log().map(func(r: Dictionary) -> String: return "%s:%s" % [r["category"], r.get("cue", r.get("resolved_name", ""))])


func _without_file(deeds: Dictionary) -> Array:
	return deeds.keys().filter(func(k: String) -> bool: return deeds[k] is Array and String(_bank.resolve_stream_info(StringName(String((deeds[k] as Array)[0])))["source"]) != "disk")


func _run() -> void:
	_s = Scene.new()
	root.add_child(_s)
	_bank = SoundBank.new()
	_s.add_child(_bank)
	_bank.setup()
	for m: String in ["moment_sounds", "creature_sounds", "deed_sounds", "people_sounds"]:         # as LivingValley takes them in
		_bank.add_manifest("res://audio/%s.json" % m)
	var hero := Hero.new()
	hero.rig = Node3D.new()
	hero.add_child(hero.rig)
	_s.add_child(hero)
	hero.global_position = Vector3(5, 1, 5)
	_s.player_actor = hero

	_ok("TS2", WorldAudioBridge.told(_s, "hand.takes").is_empty() and WorldAudioBridge.told(null, "hand.takes").is_empty(), "a scene without a bridge is owed nothing")
	var br := WorldAudioBridge.new()
	br.auto_tick = false
	_s.add_child(br)
	br.setup(_bank, null, 0, 7)
	_s.audio_bridge = br

	var deeds: Dictionary = DataRoot.load_json("audio/deeds.json")
	_ok("TS1", _without_file(deeds).is_empty(), "every deed has its file", str(_without_file(deeds)))
	_ok("TS1", _without_file({"no.such": ["no_such_cue", 0.0, 10.0]}) == ["no.such"], "planted: a deed without a file is found")

	br.clear_event_log()
	WorldAudioBridge.told(_s, "hand.takes")
	WorldAudioBridge.told(_s, "trap.bell", Vector3(9, 3, 9))
	var log_ := br.event_log()
	_ok("TS2", log_.size() == 2 and (log_[0]["pos"] as Vector3).is_equal_approx(Vector3(5, 2, 5)) and (log_[1]["pos"] as Vector3).is_equal_approx(Vector3(9, 3, 9)), "at the hero's breast, or where it is said", str(log_))
	_ok("TS2", WorldAudioBridge.told(_s, "no.such.row").is_empty(), "planted: a deed nobody wrote down plays nothing")

	_site()
	await _light()
	_beasts()
	_blows()
	await _others()
	print("SUMMARY: %d passed, %d failed" % [_pass, _fail])
	_s.queue_free()
	await process_frame
	await process_frame
	quit(1 if _fail else 0)


func _site() -> void:
	var lv: GDScript = load("res://scenes/valley/living_valley.gd")
	var want := {
		"lock:a": [{"ok": false, "why": "no_key", "opened": []}, "site.locked"],
		"oneway:b": [{"ok": false, "why": "barred_from_this_side"}, "site.locked"],
		"lock:c": [{"ok": true, "why": "", "opened": ["lock:c"]}, "site.opens"],
		"secret:d": [{"ok": true, "why": "", "opened": ["secret:d"]}, "site.opens"],
		"key:e": [{"ok": true, "why": "", "opened": []}, "site.key"],
		"key:f": [{"ok": true, "why": "already_held", "opened": []}, ""],
		"trap:g": [{"ok": true, "why": "", "opened": []}, "site.disarms"],
		"h|lever": [{"ok": true, "why": "", "opened": ["lock:x"]}, ""],
		"s|clue": [{"ok": true, "why": "", "opened": []}, ""],
	}
	var wrong := want.keys().filter(func(id: String) -> bool: return String(lv.call(&"site_use_deed", id, want[id][0])) != String(want[id][1]))
	_ok("TS3", wrong.is_empty(), "each hand on a thing of a dungeon has its sound", str(wrong))
	var rows: Dictionary = DataRoot.load_json("audio/deeds.json")
	_ok("TS3", want.values().all(func(w: Array) -> bool: return String(w[1]) == "" or rows.has(w[1])), "and each is a row of deeds.json")


func _light() -> void:
	var br := _s.audio_bridge
	var l := WeHandLight.of(_s)
	l.set_process(false)
	var flame := String((WeatherActs.rules().get("open_flames", []) as Array)[0])
	for row: Array in [[flame, "torch", ["deed:torch_takes", "deed:torch_dies"]], ["no_open_flame", "lantern", ["deed:lantern_lit", "deed:lantern_out"]]]:
		var it := ItemModel.new()
		it.item_id = 41
		it.base_id = String(row[0])
		br.clear_event_log()
		l.toggle(it)
		for i in 40:
			await process_frame
		var burns: LoopVoice = l._voice
		var going := burns != null and is_instance_valid(burns) and burns.cue == &"torch_burns"
		l.toggle(it)
		for i in 60:
			await process_frame
		_ok("TS4", _heard() == row[2] and going == (row[1] == "torch") and not is_instance_valid(burns) and l.lit == 0, "a %s taken in the hand and put out" % row[1], "%s, burning %s" % [_heard(), going])
	br.clear_event_log()
	l.put_out()
	_ok("TS4", _heard().is_empty(), "with nothing in the hand nothing goes out")


func _beasts() -> void:
	var d := Director.new()
	var w := World.new()
	_s.add_child(w)
	var barrow := Hall.new()
	barrow.rows = [{"id": "barrow"}]
	var hall := Hall.new()
	hall.rows = [{"id": "hall"}]
	w.dungeon_bestiary = barrow
	w.here = hall
	d.world = w
	var ids := func() -> Array: return d._barrow_fighters().map(func(r: Dictionary) -> String: return String(r["id"]))
	_ok("TS5", ids.call() == ["hall"], "in a site's hall its own beasts are heard", str(ids.call()))
	w.here = barrow
	_ok("TS5", ids.call() == ["barrow"], "in the barrow the barrow's", str(ids.call()))
	_ok("TS5", w.dungeon_bestiary.get_lock_on_candidates() != hall.rows, "planted: who reads the barrow alone never hears the hall")
	for kind: String in ["skeleton_risen", "rat", "bat"]:
		var kin := String((CreatureLibrary.spec_of(kind).get("voice", {}) as Dictionary).get("kin", ""))
		var row: Dictionary = ((DataRoot.load_json("ai/animal_voices.json") as Dictionary)["kin"] as Dictionary).get(kin, {})
		_ok("TS5", row.has("notice") and row.has("hurt"), "%s has a voice" % kind)
	var v := CreatureVoices.new(1)
	v._ear = Vector3.ZERO
	v.play = func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null, _f: Variant = null) -> void: pass
	_ok("TS5", ["deer", "boar", "rabbit"].all(func(k: String) -> bool: return v.cry(k, "kill", Vector3(3, 0, 0))) and not v.cry("crow", "kill", Vector3(3, 0, 0)), "what is hunted cries as it falls (planted: a kind without that call says nothing)")
	d.free()
	barrow.free()
	hall.free()


func _blows() -> void:
	var cues := func(a: Array) -> Array: return a.map(func(l: Dictionary) -> String: return String(l["cue"]))
	_ok("TS6", cues.call(CombatImpactFeel.loosing()) == ["wpn_ranged_release"], "a string let go")
	var ev := {"kind": "hit_dealt", "staggered": true, "foe": "bandit bandit_reaver", "material": "leather"}
	_ok("TS6", (cues.call(CombatImpactFeel.audio(ev)) as Array).has("actor_humanoid_hurt"), "a man who reels cries out")
	_ok("TS6", (cues.call(CombatImpactFeel.audio(ev.merged({"foe": "townsman resident:7"}, true))) as Array).has("actor_humanoid_hurt"), "one of the town as well")
	_ok("TS6", not (cues.call(CombatImpactFeel.audio(ev.merged({"staggered": false}, true))) as Array).has("actor_humanoid_hurt")
		and not (cues.call(CombatImpactFeel.audio(ev.merged({"kill": true}, true))) as Array).has("actor_humanoid_hurt")
		and not (cues.call(CombatImpactFeel.audio(ev.merged({"foe": "wolf wolf_1"}, true))) as Array).has("actor_humanoid_hurt"), "planted: unshaken, dead or a wolf he does not")


func _others() -> void:
	var br := _s.audio_bridge
	var e := ValleyCombatEncounters.new()
	e.set_process(false)
	e.set_physics_process(false)
	_s.add_child(e)
	var near := _s.player_actor.global_position + Vector3(6, 1, 0)
	br.clear_event_log()
	e.sim_time = 1.0
	e._others_blow("hit", "leather", near)
	e._others_blow("hit", "leather", near)
	_ok("TS7", _heard().size() == 1 and br.event_log()[0]["category"] == &"hit", "two blows in one moment are one", str(_heard()))
	e.sim_time = 2.0
	e._others_blow("blocked", "metal", near)
	e.sim_time = 3.0
	e._others_blow("parried", "metal", near)
	e.sim_time = 4.0
	e._others_blow("hit", "leather", near + Vector3(60, 0, 0))
	_ok("TS7", br.event_log().map(func(r: Dictionary) -> StringName: return r["category"]) == [&"hit", &"block", &"parry"], "a shield, a parry, and nothing from 60 m off", str(_heard()))
	e.queue_free()

	var arena := RigArena.new()
	root.add_child(arena)
	var man := RigWorld.spawn_actor(arena, arena.ground(60, 86, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", 9401)
	br.attach_actor(man, "humanoid", "flesh")
	await physics_frame
	br.clear_event_log()
	man.noise.emit(&"yield", man.global_position)
	_ok("TS8", _heard() == ["deed:thud_cloth"], "he goes down on his knees", str(_heard()))
	var lost := WorldAudioBridge.UI_FOLEY_CUES.values().filter(func(c: StringName) -> bool: return String(_bank.resolve_stream_info(c)["source"]) != "disk")
	_ok("TS8", lost.is_empty() and WorldAudioBridge.UI_FOLEY_CUES.has(&"button_click") and WorldAudioBridge.UI_FOLEY_CUES.has(&"ui_refuse"), "every sound of the pages is a file", str(lost))
	br.detach_all()
	arena.queue_free()
