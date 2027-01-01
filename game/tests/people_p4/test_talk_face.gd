extends SceneTree
## The face of whoever speaks: lit, never burnt white, and in the mood of the words. No world built (seconds).
##   TF1  the lens's own light makes up only what the face lacks: full in the dark, less by a lamp, none under the sun or by a bright
##        hearth; with it no face is brighter than in the open at noon; planted: the whole candle on top of the day
##   TF2  a lamp behind a wall, a hidden one and one out of reach do not count
##   TF4  the palest and the darkest skin there is, in the hall by day and of an evening; planted: the same light for both
##   TF3  every sentence of the boy's story that carries worry, grief or fear is said without a laughing mouth, however much the speaker
##        likes him, and stays on the face while the talk stands open; words of no weight keep the smile; planted: she laughs at all of it
##   godot --headless --path game --script res://tests/people_p4/test_talk_face.gd

const FACE := Vector3(0.0, 1.6, 0.0)
const LAUGHS := 0.9                       # FacePlay's smile of a laughing face
const WEIGHT := "(?i)sister's boy|hasn't\\.|is he alive|on a rope|watch the door|wait that long|never him|then look in it|shot at him|took you for somebody|tied a rope|dead lord|lamp in the window"

var _passed := 0
var _failed := 0
var lens: TalkLens


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(900)])


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	lens = TalkLens.new()
	world.add_child(lens)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 1.0)
	lens.environment = env
	lens.make_current()
	lens.skin = TalkLens.PALE
	await _light(world, env)
	_moods()
	print("TALK FACE: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _settle() -> Array:
	lens.cut()
	for _i in 3:
		await physics_frame
		await process_frame
		lens.frame(FACE + Vector3(0.0, 0.0, 1.9), FACE, 0.0, 0.7)
	lens.cut()
	lens.frame(FACE + Vector3(0.0, 0.0, 1.9), FACE, 0.0, 0.7)
	return [snappedf(lens.lies, 0.01), snappedf(lens.adds, 0.01)]


func _light(world: Node3D, env: Environment) -> void:
	var lamp := OmniLight3D.new()
	lamp.omni_range = 6.0
	lamp.shadow_enabled = true
	world.add_child(lamp)
	lamp.position = Vector3(0.8, 2.0, 2.2)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	world.add_child(sun)
	sun.rotation_degrees = Vector3(-45.0, 10.0, 0.0)
	var got := {}
	for how: Array in [["dark", 0.1, 0.0, 0.0], ["lamp", 0.25, 0.1, 0.0], ["hall", 0.5, 1.6, 0.0], ["hearth", 0.5, 4.0, 0.0], ["noon", 0.5, 0.0, 2.05]]:
		env.ambient_light_energy = how[1]
		lamp.light_energy = how[2]
		sun.light_energy = how[3]
		lens.suns = [sun]
		got[how[0]] = await _settle()
	var all: Array = got.values()
	_ok("TF1", got["dark"][1] > got["lamp"][1] and got["lamp"][1] > 0.05 and got["hall"][1] == 0.0 and got["hearth"][1] == 0.0 and got["noon"][1] == 0.0, "[light there, light added], a pale face", got)
	env.ambient_light_energy = 0.5
	lamp.light_energy = 1.6
	sun.light_energy = 0.0
	TalkLens.planted_candle = true
	var old: Array = await _settle()
	TalkLens.planted_candle = false
	await _skins(env, lamp)
	env.ambient_light_energy = 0.5
	lamp.light_energy = 1.6
	lens.skin = TalkLens.PALE
	_ok("TF1", got["noon"][0] <= TalkLens.NOON and got["hall"][0] + got["hall"][1] <= got["noon"][0] and old[0] + old[1] > TalkLens.NOON, "no brighter than at noon; planted: brighter", [got["noon"], got["hall"], old])
	var free: float = (await _settle())[0]
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(4.0, 4.0, 0.1)
	wall.add_child(cs)
	world.add_child(wall)
	wall.position = Vector3(0.0, 2.0, 1.0)
	var behind: float = (await _settle())[0]
	wall.free()
	lamp.visible = false
	var hidden: float = (await _settle())[0]
	lamp.visible = true
	lamp.position.z = 30.0
	var far_off: float = (await _settle())[0]
	_ok("TF2", free > behind + 0.1 and is_equal_approx(behind, hidden) and is_equal_approx(hidden, far_off), "free, behind a wall, hidden, far", [free, behind, hidden, far_off])


## TF4. What the face gives back: its skin's share of the light on it, as the picture shows it (0 to 1, without the picture's own curve).
func _skins(env: Environment, lamp: OmniLight3D) -> void:
	var all := {}
	for k: String in VillagerPalette.EXTRA:
		if k.begins_with("skin"):
			all[k] = TalkLens._lum(Color(String(VillagerPalette.EXTRA[k][0][0])))
	var by: Array = all.keys()
	by.sort_custom(func(p: String, q: String) -> bool: return all[p] > all[q])
	var got := {}
	for how: Array in [["hall by day", 0.3, 0.1], ["evening", 0.1, 0.05]]:
		env.ambient_light_energy = how[1]
		lamp.light_energy = how[2]
		for planted: bool in [false, true]:
			TalkLens.planted_candle = planted
			for k: String in [by[0], by[-1]]:
				lens.skin = all[k]
				var r: Array = await _settle()
				got["%s %s%s" % [how[0], k, " planted" if planted else ""]] = [snappedf((r[0] + r[1]) * float(all[k]), 0.01), snappedf(r[0] + r[1], 0.01)]
	TalkLens.planted_candle = false
	var good := func(tail: String) -> bool: return ["hall by day", "evening"].all(func(h: String) -> bool:
		var p: Array = got["%s %s%s" % [h, by[0], tail]]
		var d: Array = got["%s %s%s" % [h, by[-1], tail]]
		return p[0] >= 0.22 and p[0] <= 0.34 and d[0] >= 0.12 and d[0] < p[0] and d[1] <= TalkLens.NOON)
	_ok("TF4", good.call("") and not good.call(" planted"), "the palest skin is not burnt and the darkest is not lost; planted: the old light on both", got)


func _moods() -> void:
	var rx := RegEx.create_from_string(WEIGHT)
	var got: Array = []
	var kept: Array = []
	var n := 0
	for planted: bool in [false, true]:
		TalkScenes.planted_no_feel = planted
		var laughs: Array = []
		for f: String in DataPacks.list_json(TalkScenes.DIR):
			if not f.begins_with("wilkin"):
				continue
			var d: Dictionary = DataPacks.load_json(TalkScenes.DIR + "/" + f)
			var ts := TalkScenes.new()
			for node: Dictionary in (d["nodes"] as Dictionary).values():
				for l: Variant in TalkScenes._all_said(node):
					if l is Dictionary:
						l = (l as Dictionary).duplicate()
						(l as Dictionary).erase("when")
					for line: Dictionary in ts._lines(5, ts._said(0, "", l)):
						var m := String(line.get("feel", ""))
						m = m if m != "" else String(FacePlay.mood_of(String(line["text"]), 100))
						var smile := float((FacePlay.MOODS[StringName(m)] as Dictionary).get("smile", 0.0))
						if rx.search(String(line["text"])) != null:
							n += int(not planted)
							if smile >= LAUGHS:
								laughs.append(String(line["text"]).left(40))
						elif not planted and not line.has("feel"):
							kept.append(m)
		got.append(laughs)
	TalkScenes.planted_no_feel = false
	_ok("TF3", got[0].is_empty() and n > 30 and (got[1] as Array).size() > 20 and kept.has("joy"), "[laughed at, planted, sentences with weight, words of no weight said gladly]", [got[0], got[1].size(), n, kept.count("joy")])
	var rig := VoxelRig.new()
	root.add_child(rig)
	ResidentTalk.play_lines(rig, 5, [{"who": 5, "text": "Wilkin hasn't.", "feel": "worried"}], 100, null)
	var stays: StringName = rig._saying[-1][1]
	ResidentTalk.play_lines(rig, 5, [{"who": 5, "text": "Sit down."}], 100, null)
	_ok("TF3", stays == &"worried" and rig._saying[-1][1] == &"rest", "the worry stays while the talk stands open; a smile does not", [stays, rig._saying])
	rig.queue_free()
