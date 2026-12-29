extends SceneTree
## The bodies of the lords of the halls (data/creatures/boss_*.json, tools/creatures/monsters_lords.py).
##   READ    a tell is told by the outline alone: PARRY stands far above how it stands, NO PARRY lies low and wide to both
##           sides, the plain blow is neither; a body whose two are changed about does not pass (the planted fault)
##   FALSE   the false wind-up is told from the true one by its outline alone, from the front, in black, FAR_M away: a little
##           at a third of the way to its turn (one that shouts from the start is no feint), plainly at six tenths
##           (planted: the hive queen as she was first made, nothing in the arms)
##   MEND    who loses a limb by its false stroke is without it as long as he is open and GROW_S more, and strikes with
##           neither PARRY nor NO PARRY till then
##   SHOW    which clip answers which stroke, a false one turns when the rules say, a wind-up never jumps
##   END     the light goes out of a dead body after the fall and not with it; what is taken from it can be reached, is gone
##           from the body in the coat `taken`, and is all there is in the coat `alone`
##   LIES    nobody takes a dead lord for one asleep: his bones end far from where they are at rest, however one turns him
##           (planted: one that only sinks down where it stands, as the basilisk first did)
## Run: godot --headless --path game --script res://creatures/tests/test_lord_bodies.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" - " + detail) if detail != "" else ""])
	else:
		_failed += 1
		print("  [FAIL] %s :: %s%s" % [gate, label, (" - " + detail) if detail != "" else ""])


func _run() -> void:
	var lords: Array[String] = []
	for id: String in CreatureSpec.species_ids():
		if LordShow.is_lord(CreatureLibrary.spec_of(id)):
			lords.append(id)
	_ok("READ", "there are lords", lords.size() >= 3, str(lords))
	for id in lords:
		_reads(id)
		_shows(id)
		_false(id)
		_mends(id)
		_ends(id)
		_lies(id)
	_far_planted()
	_phases(lords)
	_after_the_fall()
	print("SUMMARY %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## {top, left, right}: metres, over all of a body at one moment; the sides only above the knee of a man.
func _outline(arr: Array, m: CreatureMotion, clip: String, phase: float) -> Dictionary:
	for c in m.clip_list:
		if String(c.name) == clip:
			m.begin()
			m.add(c, phase)
			m.solve()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var out := {"top": 0.0, "left": 0.0, "right": 0.0}
	for i in vs.size():
		var p := m.xf[bi[i * 4]] * vs[i]
		out.top = maxf(float(out.top), p.y)
		if p.y > 0.5:
			out.left = maxf(float(out.left), p.x)
			out.right = maxf(float(out.right), -p.x)
	return out


const NO_FEINT := ["boss_rat_king", "boss_bandit_captain"]          # the first bosses one meets (docs/prod/creatures/BOSSES.md): what it shows is what it does


func _parry(o: Dictionary, stand: Dictionary) -> bool:
	return float(o.top) >= float(stand.top) * 1.18


func _no_parry(o: Dictionary, stand: Dictionary, rear: Dictionary) -> bool:
	# out to both sides, and much wider in all than it stands (one that trails a wing is wide on one side always)
	var need := 1.25 * minf(float(stand.left), float(stand.right))
	var wide := float(o.left) + float(o.right) >= 1.4 * (float(stand.left) + float(stand.right))
	return float(o.top) <= float(rear.top) * 0.72 and float(o.left) >= need and float(o.right) >= need and wide


func _reads(id: String) -> void:
	var sp := CreatureLibrary.spec_of(id)
	var m := CreatureMotion.new(sp)
	var arr: Array = CreatureMesh.new(sp).arrays({})
	var stand := _outline(arr, m, "stand", 0.0)
	var rear := _outline(arr, m, "rear", 1.0)
	var wide := _outline(arr, m, "rear2", 1.0)
	var plain := _outline(arr, m, "blow", 0.5)
	_ok("READ", "%s: PARRY goes up" % id, _parry(rear, stand), "%.2f m, standing %.2f" % [rear.top, stand.top])
	_ok("READ", "%s: NO PARRY is low and wide" % id, _no_parry(wide, stand, rear), "%.2f m high, %.2f left, %.2f right; standing %.2f, %.2f" % [wide.top, wide.left, wide.right, stand.left, stand.right])
	_ok("READ", "%s: the plain blow is neither" % id, not _parry(plain, stand) and not _no_parry(plain, stand, rear), "%.2f m high, %.2f left, %.2f right" % [plain.top, plain.left, plain.right])
	_ok("READ", "%s: planted: the two changed about do not pass" % id, not _parry(wide, stand) and not _no_parry(rear, stand, rear))
	var fe := sp.get("feint", {}) as Dictionary
	if id in NO_FEINT:
		_ok("READ", "%s: a beginner's boss does not lie to him" % id, fe.is_empty() and not (sp["clips"] as Dictionary).has("feint"))
		return
	_ok("READ", "%s: it breaks its habit once" % id, not fe.is_empty())
	if fe.is_empty():
		return
	var lie := _outline(arr, m, "feint", float(fe["turn"]))
	var true_ := _outline(arr, m, "feint", lerpf(float(fe["turn"]), float(fe["end"]), 0.75))
	# it goes from the one shape to the other, whichever the boss book has first: `hit` names the stroke it ends in
	var up := String(fe.get("hit", "")) == "strike"
	var high := true_ if up else lie
	var low := lie if up else true_
	_ok("READ", "%s: the false stroke begins %s" % [id, "low and ends high" if up else "high and ends low"], float(high.top) > float(stand.top) * 1.05 and float(low.top) < float(high.top) * 0.82, "%.2f then %.2f m" % [lie.top, true_.top])


const FAR_M := 8.0
const EYE_M := 1.55
const PX := 20.0                     # to a metre, at the body
const WIDE := 240
const HIGH := 150
const EARLY := 0.1                   # of all that either covers, so much is covered by only one: at a third of the way ...
const LATER := 0.2                   # ... and at six tenths of it

## What he covers of the picture, seen from in front: 1 where he is.
func _black(arr: Array, m: CreatureMotion, clip: String, phase: float) -> PackedByteArray:
	for c in m.clip_list:
		if String(c.name) == clip:
			m.begin()
			m.add(c, phase)
			m.solve()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var at := PackedVector2Array()
	at.resize(vs.size())
	for i in vs.size():
		var p := m.xf[bi[i * 4]] * vs[i]
		var k := FAR_M / maxf(FAR_M - p.z, 0.5) * PX
		at[i] = Vector2(p.x * k + WIDE * 0.5, HIGH * 0.65 - (p.y - EYE_M) * k)
	var out := PackedByteArray()
	out.resize(WIDE * HIGH)
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		var tri: Array[Vector2] = [at[ix[t]], at[ix[t + 1]], at[ix[t + 2]]]
		var top := minf(tri[0].y, minf(tri[1].y, tri[2].y))
		var foot := maxf(tri[0].y, maxf(tri[1].y, tri[2].y))
		for y in range(maxi(0, ceili(top)), mini(HIGH - 1, floori(foot)) + 1):
			var lo := INF
			var hi := -INF
			for e in 3:
				var p := tri[e]
				var q := tri[(e + 1) % 3]
				if (p.y <= y and q.y >= y) or (q.y <= y and p.y >= y):
					var x := p.x if is_equal_approx(p.y, q.y) else p.x + (q.x - p.x) * (y - p.y) / (q.y - p.y)
					lo = minf(lo, x)
					hi = maxf(hi, x)
			if lo > hi:
				continue
			for x in range(maxi(0, ceili(lo)), mini(WIDE - 1, floori(hi)) + 1):
				out[y * WIDE + x] = 1
	return out


func _apart(a: PackedByteArray, b: PackedByteArray) -> float:
	var one := 0
	var all := 0
	for i in a.size():
		one += int(a[i] != b[i])
		all += int(a[i] + b[i] > 0)
	return float(one) / maxf(all, 1)


## The least the wind-up `lie` (up to `turn`) differs from `of` at `part` of the way: against the nearest moments of `of`
## too, so that being early or late is no difference.
func _told_apart(arr: Array, m: CreatureMotion, lie: String, turn: float, of: String, part: float) -> float:
	var his := _black(arr, m, lie, turn * part)
	var least := 1.0
	for off: float in [-0.12, -0.06, 0.0, 0.06, 0.12]:
		least = minf(least, _apart(his, _black(arr, m, of, clampf(part + off, 0.0, 1.0))))
	return least


func _false(id: String) -> void:
	if id in NO_FEINT:
		return
	var sp := CreatureLibrary.spec_of(id)
	var arr: Array = CreatureMesh.new(sp).arrays({})
	var m := CreatureMotion.new(sp)
	var fe := sp["feint"] as Dictionary
	var of := "rear2" if String(fe.get("hit", "")) == "strike" else "rear"
	var early := _told_apart(arr, m, "feint", float(fe["turn"]), of, 1.0 / 3.0)
	var later := _told_apart(arr, m, "feint", float(fe["turn"]), of, 0.6)
	_ok("FALSE", "%s: his false stroke has a shape of its own" % id, early >= EARLY and later >= LATER, "%.3f of it at a third, %.3f at six tenths; at least %.2f, %.2f" % [early, later, EARLY, LATER])
	if id != "boss_hive_queen":
		return
	var old := sp.duplicate(true)                    # planted: the true one again, only its feelers and wings held otherwise
	var clip := ((old["clips"] as Dictionary)["rear"] as Dictionary).duplicate(true)
	for key: Dictionary in clip["keys"]:
		var pose := key.get("pose", {}) as Dictionary
		for bone: String in pose:
			if bone.begins_with("feel") or bone.contains("wing"):
				(pose[bone] as Array)[0] = float((pose[bone] as Array)[0]) + 40.0
	(old["clips"] as Dictionary)["feint"] = clip
	var was := _told_apart(arr, CreatureMotion.new(old), "feint", 1.0, "rear", 0.6)
	_ok("FALSE", "planted: feelers and wings alone are not told apart", was < LATER, "%.3f" % was)


func _mends(id: String) -> void:
	var sp := CreatureLibrary.spec_of(id)
	if not sp.has("mend"):
		return
	var rec := {"attack_t": 0.0, "turns_s": 0.8, "reel_t": 0.0}
	LordShow.maim(sp, rec, 0.0)
	rec.attack_t = -1.0
	rec.reel_t = 0.9
	var whole_after := 0.0
	var seen: Array = []
	var jump := 0.0
	var last := 0.0
	while rec.has("maimed_s") and whole_after < 9.0:
		var r := LordShow.maimed(sp, rec, "stand", -1.0)
		if not seen.has(r[0]):
			seen.append(r[0])
		jump = maxf(jump, absf(float(r[1]) - last))
		last = float(r[1])
		LordShow.maim(sp, rec, 1.0 / 60.0)
		rec.reel_t = maxf(0.0, float(rec.reel_t) - 1.0 / 60.0)
		whole_after += 1.0 / 60.0
	_ok("MEND", "%s: it is off while he is open, and grows after that" % id, seen == ["mend"] and absf(whole_after - 0.9 - LordShow.GROW_S) < 0.05 and jump < 0.05, "whole after %.2f s, most in a frame %.3f" % [whole_after, jump])
	var true_one := {"attack_t": 0.0, "turns_s": 0.0, "reel_t": 0.0}
	LordShow.maim(sp, true_one, 0.0)
	_ok("MEND", "%s: a true stroke costs him nothing, and he has a coat without the limb" % id, not true_one.has("maimed_s") and (sp["coats"] as Dictionary).has("stump"))


func _shows(id: String) -> void:
	var sp := CreatureLibrary.spec_of(id)
	var clips := sp["clips"] as Dictionary
	var missing := []
	for n: String in ["stand", "walk", "run", "rear", "strike", "rear2", "strike2", "blow", "feint", "reel", "hurt", "rest", "signature", "dead"]:
		if not clips.has(n) and not (n == "feint" and id in NO_FEINT):
			missing.append(n)
	_ok("SHOW", "%s: every clip of a lord" % id, missing.is_empty(), str(missing))
	var got := []
	for t: String in ["heavy", "sweep", "", "left_cut"]:
		got.append([LordShow.stroke(sp, t, 0.0, "rear", 0.5, 1.0, 1.4, 0.2)[0], LordShow.stroke(sp, t, 0.0, "strike", 0.3, 0.1, 1.4, 0.2)[0]])
	_ok("SHOW", "%s: its stroke, its clip" % id, got == [["rear", "strike"], ["rear2", "strike2"], ["blow", "blow"], ["blow", "blow"]], str(got))
	if id in NO_FEINT:
		return
	# a false stroke of 1.6 s that turns 0.8 s before it lands
	var worst := 0.0
	var last := 0.0
	var turned := -1.0
	var left := 1.6
	while left > 0.2:
		var tell := "heavy" if left > 0.8 else "sweep"
		var r := LordShow.stroke(sp, tell, 0.8, "rear", clampf((1.6 - left) / 1.4, 0.0, 1.0), left, 1.6, 0.2)
		if String(r[0]) != "feint":
			worst = 9.0
		worst = maxf(worst, absf(float(r[1]) - last))
		last = float(r[1])
		if turned < 0.0 and last > float(sp["feint"]["turn"]) + 1e-4:
			turned = left
		left -= 1.0 / 60.0
	_ok("SHOW", "%s: the false stroke turns when the rules turn it, without a jump" % id, worst < 0.03 and absf(turned - 0.8) < 0.04, "turns %.2f s before it lands, most in a frame %.3f" % [turned, worst])
	var hit := LordShow.stroke(sp, "sweep", 0.8, "strike", 0.0, 0.2, 1.6, 0.2)
	_ok("SHOW", "%s: and goes over into its blow" % id, (String(hit[0]).begins_with("strike") and String(hit[0]) == String(sp["feint"].get("hit", ""))) or (String(hit[0]) == "feint" and absf(float(hit[1]) - last) < 0.03), str(hit))


func _ends(id: String) -> void:
	var sp := CreatureLibrary.spec_of(id)
	var t := sp["trophy"] as Dictionary
	var at := LordShow.trophy_at(sp, Transform3D.IDENTITY, false)
	var alone := LordShow.trophy_at(sp, Transform3D.IDENTITY, true)
	_ok("END", "%s: what one takes is within a man's reach where it lies" % id, at.y > -0.05 and at.y < 1.5 and alone.y < 0.6 and alone.y > -0.1, "%s, alone at %.2f m" % [at, alone.y])
	var coats := (sp["coats"] as Dictionary).keys()
	_ok("END", "%s: whole, taken and alone are three looks" % id, LordShow.coat(sp, 0, false, false) == 0 and coats[LordShow.coat(sp, 0, true, false)] == "taken" and coats[LordShow.coat(sp, 0, false, true)] == "alone" and MonsterLook.coat(id, 7, true) == 0)
	var cut_t := {}
	var cut_a := {}
	var whole: Array = []                           # what his first look leaves out: other faces for later (the hierophant)
	for r: Dictionary in ((sp["coats"][coats[0]] as Dictionary).get("paint", []) as Array):
		if String(r.get("mode", "")) == "cut":
			whole.append_array(r["parts"] as Array)
	var parts := 0
	for p: Dictionary in (sp["parts"] as Array):
		var n := String(p["name"])
		if whole.any(func(g: String) -> bool: return n.match(g)):
			continue
		parts += 1
		for g: String in (sp["coats"]["taken"]["paint"][0]["parts"] as Array):
			if n.match(g):
				cut_t[n] = true
		for g: String in (sp["coats"]["alone"]["paint"][0]["parts"] as Array):
			if n.match(g):
				cut_a[n] = true
	var both := cut_t.keys().filter(func(n: String) -> bool: return cut_a.has(n))
	_ok("END", "%s: every piece is either the thing or the body" % id, both.is_empty() and cut_t.size() + cut_a.size() == parts and not cut_t.is_empty(), "%d pieces of it, %d of the body" % [cut_t.size(), cut_a.size()])


## With the phase he shows himself, whole, and wears that phase's face from then on; one who has only one face keeps it.
const FAR := 0.16                                                   # of his own greatest length, the mean of his bones; the basilisk's and the wyrm's first ends had 0.07 and 0.13
const LIGHT := ["sway", "lid", "film", "brow", "ball", "petri"]     # what turns by itself, or in its socket

const HERSELF := {"boss_thorn_queen": ["head", "sway_bust", "sway_waist", "sway_face", "sway_larm", "sway_rarm", "sway_lhand", "sway_rhand"]}      # she is asked, not the seat she falls out of


## Does this bone count? One that hangs by its own nature does not, unless he is made of nothing else (the lady, the wight).
func _counts(id: String, m: CreatureMotion, bone: String) -> bool:
	if HERSELF.has(id):
		return (HERSELF[id] as Array).any(func(q: String) -> bool: return bone.begins_with(q))
	var firm := 0
	for n in m.names:
		firm += int(not n.begins_with("sway"))
	return not LIGHT.any(func(q: String) -> bool: return bone.begins_with(q) and (q != "sway" or firm >= 8))


## Where his bones are at one moment, metres: the middle of what hangs on each.
func _bones(sp: Dictionary, m: CreatureMotion, clip: String, phase: float) -> PackedVector3Array:
	for c in m.clip_list:
		if String(c.name) == clip:
			m.begin()
			m.add(c, phase)
			m.solve()
	var arr: Array = CreatureMesh.new(sp).arrays({})
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var at := PackedVector3Array()
	at.resize(m.names.size())
	var n := PackedInt32Array()
	n.resize(m.names.size())
	for i in vs.size():
		at[bi[i * 4]] += vs[i]
		n[bi[i * 4]] += 1
	var out := PackedVector3Array()
	for b in m.names.size():
		if n[b] > 0 and _counts(String(sp["id"]), m, m.names[b]):
			out.append(m.xf[b] * (at[b] / float(n[b])))
	return out


## How far the bones of `a` are from those of `b` on the whole, laid over each other as well as pushing and turning on the floor allow.
func _far(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var ca := Vector3.ZERO
	var cb := Vector3.ZERO
	for i in a.size():
		ca += a[i] / float(a.size())
		cb += b[i] / float(b.size())
	ca.y = 0.0
	cb.y = 0.0
	var best := INF
	for k in 72:
		var turn := Basis(Vector3.UP, TAU * k / 72.0)
		var sum := 0.0
		for i in a.size():
			sum += (turn * (a[i] - ca)).distance_to(b[i] - cb)
		best = minf(best, sum / float(a.size()))
	return best


func _long(p: PackedVector3Array) -> float:
	var box := AABB(p[0], Vector3.ZERO)
	for q in p:
		box = box.expand(q)
	return box.get_longest_axis_size()


func _lies(id: String) -> void:
	var sp := CreatureLibrary.spec_of(id)
	var m := CreatureMotion.new(sp)
	var far := _far(_bones(sp, m, "dead", 1.0), _bones(sp, m, "rest", 0.0)) / _long(_bones(sp, m, "stand", 0.0))
	_ok("LIES", "%s: at least five of his bones are asked" % id, _bones(sp, m, "rest", 0.0).size() >= 5)
	_ok("LIES", "%s: dead, he does not lie as he sleeps" % id, is_finite(far) and far >= FAR, "his bones %.2f of his length away" % far)


func _far_planted() -> void:
	var sp := CreatureLibrary.spec_of("boss_basilisk")
	var m := CreatureMotion.new(sp)
	var stand := _bones(sp, m, "stand", 0.0)
	var far := _far(stand, _bones(sp, m, "rest", 0.0)) / _long(stand)
	_ok("LIES", "planted: one that sinks down over its own legs is not dead enough", far < FAR * 0.8, "%.2f" % far)


func _phases(lords: Array[String]) -> void:
	var b := DungeonBestiary.new()
	var faces := 0
	for id in lords:
		var sp := CreatureLibrary.spec_of(id)
		var coats := (sp["coats"] as Dictionary).keys()
		var two := coats.has("second")
		faces += int(two)
		for n in 3:
			var rec := {"figure": id, "coat": 0}
			b.show_phase(rec, n)
			var now := LordShow.coat(sp, LordShow.face(sp, 0, int(rec["face"])), false, false)
			var want := ["", "second", "third"][n] as String
			var good := now == (coats.find(want) if two and n > 0 else 0)
			if (sp["clips"] as Dictionary).has("signature"):
				good = good and String(rec.get("seen_clip", "")) == "signature" and bool(rec.get("seen_whole", false))
			if not good or (two and n == 2):
				_ok("PHASE", "%s: in phase %d the face `%s`" % [id, n, coats[now]], good)
	_ok("PHASE", "somebody has more than one face", faces >= 1, "%d" % faces)
	b.free()


## The crowd hands the shader how long ago a fall ended, and only then.
func _after_the_fall() -> void:
	var crowd := CreatureCrowd.make("T", "boss_barrow_king", [], 1, true)
	get_root().add_child(crowd)
	var play := CreatureCrowd.Play.new()
	var s := float((CreatureLibrary.spec_of("boss_barrow_king")["clips"]["dead"] as Dictionary)["cycle_s"])
	var during := 0.0
	var t := 0.0
	while t < s - 0.1:
		crowd.advance(play, "dead", 0.05, 0.0)
		during = maxf(during, play.over)
		t += 0.05
	for i in 30:
		crowd.advance(play, "dead", 0.05, 0.0)
	var y := CreatureCrowd.row(play, 0).g          # without a renderer the multimesh gives nothing back
	_ok("END", "the light goes out after the fall, not with it", during == 0.0 and play.over > 1.0 and absf(y - 2.0 - play.over) < 0.01, "%.2f s after a fall of %.2f" % [play.over, s])
	crowd.advance(play, "stand", 0.05, 0.0)
	_ok("END", "and one that stands again has its eyes", play.over == 0.0)
	crowd.free()
