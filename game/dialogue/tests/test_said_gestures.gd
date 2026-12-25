extends SceneTree
## What a line says its speaker does, the speaker does (game/ai/said_gestures.gd).
##   SG0 the check bites: a gesture no row knows is found in a planted text
##   SG1 every gesture written in data/themes/**.json has a row in SaidGestures.TABLE; SG2 and no row is left over
##   SG3 every habit named there is in IdleManners.SAID, and the things it takes out are models
##   SG4 a body: the flask is in the hand and comes to the mouth, and is gone when the panel closes
##   SG5 a hand that holds a hoe, and a body that sits, does nothing of it: the words lose the gesture, or another line comes
##   SG7 no habit lifts an arm sideways above the shoulder, where the sculpted arm comes off it
##   SG8 a gesture is never a caption, nor does the mouth say it
##   SG6 who stops standing there (walks off) puts the thing away by himself; a "still" line stops his own habits
## godot --headless --path game --script res://dialogue/tests/test_said_gestures.gd

const DT := 1.0 / 60.0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s  (%s)" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)


## Every "*...*" in the strings of `v`, as text -> where.
func _find(v: Variant, where: String, into: Dictionary) -> void:
	if v is Dictionary:
		for k: Variant in v:
			# (chroniclers.json: a row with an "re" has patterns in "re" and "truth", which nobody says)
			if not str(k) in ["doc", "_doc", "note"] and not ((v as Dictionary).has("re") and str(k) in ["re", "truth"]):
				_find(v[k], where, into)
	elif v is Array:
		for x: Variant in v:
			_find(x, where, into)
	elif v is String:
		var parts := (v as String).split("*")
		for i in range(1, parts.size() - 1, 2):
			into["*%s*" % parts[i]] = where


func _cues(v: Variant, into: Dictionary) -> void:
	if v is Dictionary:
		if (v as Dictionary).has("cue"):
			into[String(v["cue"])] = true
		v = (v as Dictionary).values()
	if v is Array:
		for x: Variant in v:
			_cues(x, into)


func _files(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_files(dir.path_join(d), out)


func _unknown(texts: Dictionary) -> Array:
	return texts.keys().filter(func(t: String) -> bool: return not SaidGestures.known(t))


func _pose(rig: VoxelRig, look: NpcLook, secs: float, kind := &"") -> Dictionary:
	var anim := RigAnimator.new(load("res://rig/styles/default.tres") as RigStyle)
	anim.on_floor = true
	var p := {}
	for k in 30:
		p = anim.evaluate(DT)
	if rig._said != &"":
		rig._said_from = Time.get_ticks_msec() - int(secs * 1000.0)
		rig._said_seen = Time.get_ticks_msec()
	if kind == &"":
		IdleManners.apply(p, look, 0.0, rig.hand_free(&"weapon_r"), rig.hand_free(&"weapon_l"), rig)
	rig.set_pose(p)
	return p


## Metres from `at` to the nearest corner of a thing in the hand.
func _nearest(thing: Node3D, at: Vector3) -> float:
	var best := INF
	for mi: MeshInstance3D in ([thing] if thing is MeshInstance3D else []) + thing.find_children("*", "MeshInstance3D", true, false):
		for v: Vector3 in mi.mesh.get_faces():
			best = minf(best, (mi.global_transform * v).distance_to(at))
	return best


## The habits whose upper arm goes out to the side and up, or straight up: there the sculpted arm leaves its shoulder.
func _sideways(habits: Dictionary) -> Array:
	var out: Array = []
	for h: StringName in habits:
		for k: String in ["r", "l", "both", "up"]:
			if not (habits[h] as Dictionary).has(k):
				continue
			var e: Array = habits[h][k]
			var s := 1 if k in ["l", "both"] else -1
			var a := RigPoseKit.arm(s, {wrist = RigPoseKit.to_board(e[0]), out = Vector3(s, 0.0, 0.2), pole = e[1]}, 0.5)
			var down := -Basis.from_euler((a[&"upper_arm_l" if s > 0 else &"upper_arm_r"] as Vector3) * PI / 180.0).y
			if (down.x * s > 0.5 and down.y > 0.2) or down.y > 0.7:
				out.append(h)
	return out


func _run() -> void:
	var plant := {}
	_find({"a": ["Well. *juggles three apples* There.", "*whittles*"]}, "plant", plant)
	_ok("SG0 the check sees a gesture without a row", _unknown(plant) == ["*juggles three apples*"], str(_unknown(plant)))

	var files: Array = []
	_files(ProjectSettings.globalize_path("res://").path_join("../data/themes").simplify_path(), files)
	var texts := {}
	for f: String in files:
		_find(JSON.parse_string(FileAccess.get_file_as_string(f)), f.get_file(), texts)
	_ok("SG1 every gesture in the data has a row", texts.size() > 40 and _unknown(texts).is_empty(), "%d gestures in %d files, without: %s" % [texts.size(), files.size(), _unknown(texts)])
	var idle: Array = SaidGestures.TABLE.keys().filter(func(k: String) -> bool:
		return not texts.keys().any(func(t: String) -> bool: return SaidGestures.words(t).to_lower().begins_with(k)))
	_ok("SG2 every row is a gesture somebody wrote", idle.is_empty(), str(idle))

	var cues := {}
	_cues(JSON.parse_string(FileAccess.get_file_as_string("res://people/data/quirks.json")), cues)
	_ok("SG1 every tell of a quirk has a row", cues.size() > 8 and SaidGestures.TELLS.has_all(cues.keys()), str(cues.keys()))
	var prose: Dictionary = (load("res://scenes/inn/inn_captions.gd") as GDScript).get_script_constant_map()["TELL_PROSE"]
	_ok("SG2 every sentence of the inn has a row, and none is over", SaidGestures.TELLS.has_all(prose.keys()) and prose.has_all(SaidGestures.TELLS.keys()))

	var gone: Array = []
	for h: StringName in SaidGestures.TABLE.values() + SaidGestures.TELLS.values():
		if h == SaidGestures.SOUND:
			continue
		if not IdleManners.SAID.has(h):
			gone.append(h)
			continue
		for m: StringName in ((IdleManners.SAID[h] as Dictionary).get("things", {}) as Dictionary).values():
			if not AiVoxelModels.has_model(String(m)):
				gone.append(m)
	_ok("SG3 every habit and every thing is there", gone.is_empty(), str(gone))

	_ok("SG7 the check bites: an elbow lifted out to the side", _sideways({&"plant": {r = [Vector3(-3.3, 7.7, -0.6), Vector3(-1.0, 0.0, -0.1)]}}).size() == 1)
	var side := _sideways(IdleManners.HABITS) + _sideways(IdleManners.SAID) + _sideways(Greetings.GESTURES)
	_ok("SG7 no arm is lifted sideways above its shoulder", side.is_empty(), str(side))

	var look := NpcAssembler.look_for({person_seed = 4242, lineage_seed = 3, culture = &"hearthfolk", role = &"farmer", wealth = &"common", sex = &"m", age_band = &"adult"},
			{culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := VoxelRig.new()
	rig.build(NpcAssembler.build_rig_desc(look), null, null)
	root.add_child(rig)
	await process_frame
	const SWIG := "*takes a swig from a flask*"
	var hand := rig.bones[&"hand_r"] as Node3D
	var mouth := func() -> Vector3: return rig.eye_global() + Vector3.DOWN * 0.09
	rig.say([["Good day.", "rest"], [SWIG, "rest"]])
	_pose(rig, look, 0.9)
	var low := hand.global_position.distance_to(mouth.call() as Vector3)
	var has := rig.held(&"weapon_r") != null and rig.held(&"weapon_l") == null
	_pose(rig, look, 2.08)
	var high := hand.global_position.distance_to(mouth.call() as Vector3)
	var neck := _nearest(rig.held(&"weapon_r"), mouth.call() as Vector3)
	_ok("SG4 he drinks", has and high < low - 0.1 and neck < 0.08, "flask in the hand %s, wrist to mouth %.2f m, then %.2f m; flask to mouth %.3f m" % [has, low, high, neck])
	rig.stop_talking()
	_ok("SG4 the flask is put away with the panel", rig.held(&"weapon_r") == null and rig.said_now().is_empty())

	rig.hold(&"weapon_r", AiProps.make_prop(&"hoe"))
	var hoe := rig.held(&"weapon_r")
	var lines: Array = [{who = 7, text = "Good day."}, {who = 7, text = SWIG}, {who = 7, text = "*shudders* Wolves."}, {who = 7, text = "*hums a little tune*"}, {who = 8, text = SWIG}]
	SaidGestures.fit(lines, 7, rig)
	var left: Array = lines.map(func(l: Dictionary) -> String: return l.text)
	_ok("SG5 with a hoe in the hand", left == ["Good day.", "Wolves.", "*hums a little tune*", SWIG], str(left))
	lines = [{who = 7, text = "Good day."}, {who = 7, text = SWIG}]
	SaidGestures.fit(lines, 7, rig, func() -> String: return "I like a drink.")
	_ok("SG5 another line instead", String(lines[1].text) == "I like a drink.", str(lines))
	rig.say([[SWIG, "rest"]])
	_pose(rig, look, 1.0)
	_ok("SG5 the hoe stays in the hand", rig.held(&"weapon_r") == hoe)
	rig.stop_talking()
	rig.hold(&"weapon_r", null)
	var own: Variant = look.accessories.get(&"face_items")
	look.accessories[&"face_items"] = [&"pipe"]
	_ok("SG5 with a pipe in the teeth he does not drink, and may shudder", not SaidGestures.can(rig, SWIG) and SaidGestures.can(rig, "*shudders* Wolves."))
	look.accessories[&"face_items"] = own if own != null else []
	_ok("SG5 a standing body with free hands can", SaidGestures.can(rig, SWIG))
	var p := _pose(rig, look, 0.0, &"sit")
	p = NpcAssembler.apply_posture(p, look, true, 7.0)
	ResidentPoses.apply(p, &"sit", 0.5, 0.0)
	rig.set_pose(p)
	_ok("SG5 a sitting one cannot", not SaidGestures.can(rig, SWIG) and SaidGestures.can(rig, "*hums a little tune*"), "hips at %.2f of %.2f" % [(rig.bones[&"hips"] as Node3D).position.y, (rig.rest[&"hips"] as Vector3).y])

	rig.say([[SWIG, "rest"]])
	_pose(rig, look, 1.0)
	has = rig.held(&"weapon_r") != null
	rig._said_seen -= 1000
	rig._process(DT)
	_ok("SG6 walking off he puts it away", has and rig.held(&"weapon_r") == null)
	rig.say([["*smiles dreamily* Cheese...", "rest"]])
	var a := {&"plant": Vector3(1, 0, 0)}
	var moved := false
	for i in 400:
		var q := a.duplicate()
		IdleManners.apply(q, look, i * 0.5, true, true, rig)
		moved = moved or not (q.get(&"upper_arm_r", Vector3.ZERO) as Vector3).is_zero_approx()
	_ok("SG6 a line of the face alone: the hands stay quiet", not moved)
	rig.stop_talking()
	for i in 400:
		var q := a.duplicate()
		IdleManners.apply(q, look, i * 0.5, true, true, rig)
		moved = moved or not (q.get(&"upper_arm_r", Vector3.ZERO) as Vector3).is_zero_approx()
	_ok("SG6 and without a line his own habits come", moved)
	var gate := AmbientBarkGate.new(1)
	var mute := gate.say("Marta", "*hums a little tune*")
	var half := gate.say("Marta", "*sniffs* Soup's on.")
	_ok("SG8 the caption strip has his words and never what he does", not mute and half and String(gate.last_record["text"]) == "Soup's on." and BarkLabel.spoken("*sniffs* Soup. *sniffs*") == "Soup.", str(gate.last_record))
	rig.say([["*hums a little tune*", "rest"]])
	_ok("SG8 the mouth does not say what he does", rig._talk_ms <= Time.get_ticks_msec(), "%d ms of talk" % (rig._talk_ms - Time.get_ticks_msec()))
	rig.queue_free()
	await process_frame
	print("said_gestures: %d failed" % _bad)
	quit(1 if _bad else 0)
