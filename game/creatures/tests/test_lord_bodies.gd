extends SceneTree
## The bodies of the lords of the halls (data/creatures/boss_*.json, tools/creatures/monsters_lords.py).
##   READ    a tell is told by the outline alone: PARRY stands far above how it stands, NO PARRY lies low and wide to both
##           sides, the plain blow is neither; a body whose two are changed about does not pass (the planted fault)
##   SHOW    which clip answers which stroke, a false one turns when the rules say, a wind-up never jumps
##   END     the light goes out of a dead body after the fall and not with it; what is taken from it can be reached, is gone
##           from the body in the coat `taken`, and is all there is in the coat `alone`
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
		_ends(id)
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


const NO_FEINT := ["boss_rat_king"]          # the first boss one meets (docs/prod/creatures/BOSSES.md): what it shows is what it does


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
