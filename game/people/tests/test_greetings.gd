extends SceneTree
## Passing greetings and the peoples' own bearing (game/people/greetings.gd, WalkStyle.FOLK, IdleManners.BY_FOLK).
##   GR1 what makes somebody greet, one thing at a time; wanted, creeping or ill thought of: nobody
##   GR2 words: every people has enough for a stranger at every hour, weather and mood, and they fit over a head
##   GR3 a busy street: one at a time, with pauses, nobody twice; the same street beside a corpse says and does nothing
##   GR3 the check bites: with the pauses taken out the same street is a chorus
##   GR4 the body: hands go where the gesture has them and come back, without a jump; full hands and a seat keep their arms
##   GR5 no two peoples greet, stand and walk alike
## godot --headless --path game --script res://people/tests/test_greetings.gd

const DT := 1.0 / 60.0
var _bad := 0


class Someone extends RefCounted:
	var key := ""
	var eid := 0
	var name := ""
	var pos := Vector3.ZERO
	var yaw := 0.0
	var rig: CrowdRig = null
	var look: NpcLook = null
	var drawn := true
	var seated := false
	var talk_look := NAN


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)


func _look(folk: String, seed: int, role := &"commoner") -> NpcLook:
	return NpcAssembler.look_for({person_seed = seed, lineage_seed = 3, culture = StringName(folk), role = role, wealth = &"common", sex = &"m", age_band = &"adult"},
			{culture = StringName(folk), wealth = &"common", variety = 1.0, gore = "off"})


## A quarter of an hour of a player going up and down a street of thirty people: [when each greeted, by whom, words].
func _street(g: Greetings, folk: Array, who: Dictionary) -> Array:
	var out: Array = []
	var t := 0.0
	while t < 900.0:
		var z := pingpong(t * 1.4, 60.0)
		who.pos = Vector3(0, 0, z)
		who.fwd = Vector3(0, 0, 1.0 if fposmod(t * 1.4, 120.0) < 60.0 else -1.0)
		var before := g.log.size()
		var a := g.tick(0.1, who, [folk], 12.0, "clear")
		if a != null:
			out.append([t, a.get(&"key"), g.log[-1].line if g.log.size() > before or before == 64 else ""])
		if g.gate != null:
			g.gate.tick(0.1)
		t += 0.1
	return out


func _least(hits: Array) -> float:
	var out := INF
	for i in range(1, hits.size()):
		out = minf(out, float(hits[i][0]) - float(hits[i - 1][0]))
	return out


func _run() -> void:
	Trouble.clear()
	var folks: Array = Greetings.FOLK.keys()
	# GR1
	var base := {"role": "commoner", "hour": 12.0, "gait": "walk"}
	var p := func(more: Dictionary) -> float: return float(Greetings.mind("wellfolk", base.merged(more, true)).p)
	var plain: float = p.call({})
	var less := [{"mood": -60}, {"hour": 23.0}, {"weather": "rain"}, {"gait": "run"}, {"armed": true}, {"role": "ruler"}, {"role": "guard"}]
	var more := [{"mood": 60}, {"known": true}, {"regard": 400}, {"role": "innkeeper"}]
	var never := [{"wanted": true, "known": true}, {"crept": true}, {"regard": -400, "known": true}]
	var off: Array = less.filter(func(c: Dictionary) -> bool: return float(p.call(c)) >= plain or float(p.call(c)) <= 0.0) \
			+ more.filter(func(c: Dictionary) -> bool: return float(p.call(c)) <= plain or float(p.call(c)) > 0.92) \
			+ never.filter(func(c: Dictionary) -> bool: return float(p.call(c)) != 0.0)
	_ok("GR1 every circumstance moves it its own way", plain > 0.2 and plain < 0.8 and off.is_empty(), "plain %.2f, wrong %s" % [plain, off])
	_ok("GR1 no words to who runs by or has a blade out", not bool(Greetings.mind("wellfolk", base.merged({"armed": true})).words) and not bool(Greetings.mind("wellfolk", base.merged({"gait": "run"}, true)).words)
			and bool(Greetings.mind("wellfolk", base).words))
	# GR2
	var thin: Array = []
	var long: Array = []
	var twins := {}
	for f: String in folks:
		var all: Array = HamletPeople.culture_lines(f, "passing")
		if all.size() < 10:
			thin.append([f, all.size()])
		for l: Variant in all:
			var text := String(LineMemory.norm(l)["t"])
			if "Constantina: ".length() + text.length() > 48:
				long.append(text)
			twins[text] = int(twins.get(text, 0)) + 1
		for band in ["dawn", "day", "dusk", "night"]:
			for sky in ["rain", "storm", "snow", "dry"]:
				var n := 0
				for l: Variant in Greetings.lines_for(f, false, false):
					n += int(LineMemory.weight(LineMemory.norm(l), [band, sky]) > 0.0)
				if n < 4:
					thin.append([f, band, sky, n])
	_ok("GR2 enough to say at every hour and weather", thin.is_empty(), str(thin))
	_ok("GR2 a line fits over a head", long.is_empty(), str(long))
	var shared := twins.keys().filter(func(t: String) -> bool: return int(twins[t]) > 1)
	_ok("GR2 no people says another's words", shared.is_empty(), str(shared))
	_ok("GR2 what is for friends is not said to strangers", Greetings.lines_for("wellfolk", false, false).size() < Greetings.lines_for("wellfolk", true, false).size())
	# GR3
	var street: Array = []
	for i in 30:
		var s := Someone.new()
		s.key = "s%d" % i
		s.eid = 100 + i
		s.name = "Darad%s Khemi" % char(97 + i % 26)
		s.pos = Vector3(-2.0 if i % 2 == 0 else 2.0, 0, i * 2.0)
		s.yaw = PI * 0.5 if i % 2 == 0 else -PI * 0.5
		s.look = _look("wellfolk", 50 + i)
		s.rig = CrowdRig.new()
		root.add_child(s.rig)
		s.rig.position = s.pos
		street.append(s)
	await process_frame
	var g := Greetings.new()
	g.gate = AmbientBarkGate.new(1)
	g.gate.overhead_labels = false
	var hits := _street(g, street, {"gait": "walk"})
	var twice := {}
	for h: Array in hits:
		twice[h[1]] = int(twice.get(h[1], 0)) + 1
	var said := hits.filter(func(h: Array) -> bool: return String(h[2]) != "")
	_ok("GR3 a street greets one by one", hits.size() >= 8 and hits.size() <= 40 and _least(hits) >= Greetings.PAUSE_S - 0.11 and twice.values().max() == 1,
			"%d greetings in a quarter of an hour, %d with a word, at least %.1f s between two" % [hits.size(), said.size(), _least(hits)])
	_ok("GR3 some with a word and some without, and no word twice", said.size() >= 3 and said.size() < hits.size() and said.size() == _unlike(said), str(said.map(func(h: Array) -> String: return h[2])))
	var wild := Greetings.new()
	var chorus := 0
	var t := 0.0
	while t < 60.0:
		wild._free_at = 0.0
		chorus += int(wild.tick(0.1, {"pos": Vector3(0, 0, t), "fwd": Vector3(0, 0, 1)}, [street], 12.0, "clear") != null)
		t += 0.1
	_ok("GR3 the check bites: without pauses it is a chorus", chorus > 8, "%d in one minute" % chorus)
	for who: Array in [["wanted", {"gait": "walk", "wanted": true}], ["creeping", {"gait": "sneak", "crept": true}]]:
		var n := _street(Greetings.new(), street, who[1]).size()
		_ok("GR3 nobody greets who comes %s" % who[0], n == 0, str(n))
	for i in 7:
		Trouble.tell(Trouble.CORPSE, 900 + i, Vector3(0, 0, i * 10.0), 600.0)
	var beside := _street(Greetings.new(), street, {"gait": "walk"}).size()
	Trouble.clear()
	_ok("GR3 beside the dead nobody greets", beside == 0, str(beside))
	for s: Someone in street:
		s.rig.queue_free()
	# GR4
	var rough: Array = []
	var still: Array = []
	var stay: Array = []
	var bite := 0.0
	for f: String in folks:
		var look := _look(f, 77)
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), null, null)
		root.add_child(rig)
		await process_frame
		var anim := RigAnimator.new(load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		for name_: StringName in [(Greetings.FOLK[f] as Dictionary).g, (Greetings.FOLK[f] as Dictionary).high]:
			var free := _play(rig, look, anim, name_, true, false)
			var full := _play(rig, look, anim, name_, false, false)
			var seat := _play(rig, look, anim, name_, true, true)
			if free.step > 0.075 or free.back > 0.0001:
				rough.append([f, name_, free])
			var arms := (Greetings.GESTURES[name_] as Dictionary).keys().any(func(k: StringName) -> bool: return k in [&"r", &"l", &"both"])
			if (arms and free.far < 0.12) or free.head < 0.03:
				still.append([f, name_, free])
			if full.arm > 0.001 or seat.arm > 0.001 or seat.head < 0.03:
				stay.append([f, name_, full, seat])
		if f == "wellfolk":
			bite = float(_play(rig, look, anim, &"heart", true, false, 1.0).step)
		rig.queue_free()
	_ok("GR4 no hand jumps, and it comes back", rough.is_empty(), str(rough))
	_ok("GR4 every gesture is seen", still.is_empty(), str(still))
	_ok("GR4 full hands and sitters keep their arms and still bow the head", stay.is_empty(), str(stay))
	_ok("GR4 the check bites: a hand put there in one frame", bite > 0.075, "%.3f m" % bite)
	# GR5
	var ways := {}
	for f: String in folks:
		var row: Dictionary = Greetings.FOLK[f]
		ways[str([row.g, IdleManners.BY_FOLK.get(f, {}), WalkStyle.FOLK.get(StringName(f), {})])] = f
	var gs := {}
	for f: String in folks:
		gs[(Greetings.FOLK[f] as Dictionary).g] = f
	_ok("GR5 no two peoples alike", ways.size() == folks.size() and gs.size() == folks.size() and IdleManners.BY_FOLK.size() == folks.size() - 1 and WalkStyle.FOLK.size() == folks.size() - 1)
	var lost: Array = []
	for f: String in IdleManners.BY_FOLK:
		lost += ((IdleManners.BY_FOLK[f] as Dictionary).ways as Array).filter(func(h: StringName) -> bool: return not IdleManners.HABITS.has(h))
	_ok("GR5 every habit named is there", lost.is_empty(), str(lost))
	var a := WalkStyle.of(_look("steppe_riders", 5), 9)
	var b := WalkStyle.of(_look("imperial", 5), 9)
	_ok("GR5 it reaches the walk", float(a.sway) > float(b.sway) * 1.25 and float(a.lean) > float(b.lean), "sway %.2f and %.2f" % [a.sway, b.sway])
	var out_of: Array = []
	var free := 0.0
	for f: String in folks:
		for role: StringName in WalkStyle.TRADE:
			for age: StringName in WalkStyle.AGE:
				var look := _look(f, 5)
				look.recipe[&"role"] = role
				look.recipe[&"age_band"] = age
				free = maxf(free, float(WalkStyle.AGE[age].sway) * float((WalkStyle.TRADE[role] as Dictionary).get("sway", 1.0)) * float((WalkStyle.FOLK.get(StringName(f), {}) as Dictionary).get("sway", 1.0)))
				for n in 6:
					var w := WalkStyle.of(look, n * 31, [-80.0, 0.0, 80.0][n % 3])
					if w.sway > 1.5 or w.stride < 0.6 or w.lean < -2.5 or w.lean > 9.0 or (w.lift > 1.4 and age != &"child"):
						out_of.append([f, role, age, w])
	_ok("GR5 age, trade and people together make no caricature", out_of.is_empty() and free > 2.0, "%d out of bounds; without them the sway came to %.2f" % [out_of.size(), free])
	print("greetings: %d failed" % _bad)
	quit(1 if _bad else 0)


func _unlike(said: Array) -> int:
	var d := {}
	for h: Array in said:
		d[h[2]] = true
	return d.size()


## A gesture played over a standing body: {step: the longest way a hand goes in a frame (m), far: the farthest it goes, back: how
## far from the pose given it ends (radians), arm: how far the upper arms turned from the pose given, head: how far the head did}. `from`: begun that
## many seconds in.
func _play(rig: CrowdRig, look: NpcLook, anim: RigAnimator, g: StringName, free: bool, sitting: bool, from := 0.0) -> Dictionary:
	var out := {step = 0.0, far = 0.0, back = 0.0, arm = 0.0, head = 0.0}
	var first: Array = []
	var was: Array = []
	anim.speed = 0.0
	for i in 60:
		anim.evaluate(DT)
	for i in int(Greetings.HOLD_S / DT) + 24:
		if i == 6:
			Greetings.begin(rig, g, Vector3(0.4, 0, 3))
			rig.greeting.u = from
		var p := NpcAssembler.apply_posture(anim.evaluate(DT), look, false, 7.0)
		var bare := p.duplicate()
		Greetings.lay(p, rig, look, DT, Vector3.ZERO, 0.0, free, free, sitting)
		for b: StringName in [&"upper_arm_r", &"upper_arm_l"]:
			out.arm = maxf(out.arm, (p.get(b, Vector3.ZERO) as Vector3).distance_to(bare.get(b, Vector3.ZERO)))
		out.head = maxf(out.head, (p.get(&"head", Vector3.ZERO) as Vector3).distance_to(bare.get(&"head", Vector3.ZERO)))
		rig.set_pose(p)
		var now: Array = [&"hand_r", &"hand_l"].map(func(b: StringName) -> Vector3: return (rig.bones[b] as Node3D).global_position)
		if first.is_empty():
			first = now
		else:
			for k in 2:
				out.step = maxf(out.step, (now[k] as Vector3).distance_to(was[k]))
				out.far = maxf(out.far, (now[k] as Vector3).distance_to(first[k]))
		was = now
		out.back = (p.get(&"upper_arm_r", Vector3.ZERO) as Vector3).distance_to(bare.get(&"upper_arm_r", Vector3.ZERO)) + (p.get(&"head", Vector3.ZERO) as Vector3).distance_to(bare.get(&"head", Vector3.ZERO))
	return out
