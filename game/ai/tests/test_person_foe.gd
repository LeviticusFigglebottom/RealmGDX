extends SceneTree
## Lane creatures: human foes on the people's figures, long bodies, ages (headless, the sculptor on).
##   PF1 every look of every human species of people.json is cut by the sculptor, one drawn skin, a weapon in the hand
##   PF2 he goes through every clip a foe has without a bone gone wrong, and his blow reaches out where the crowd's lands
##   PF3 near he is a person, far one of the crowd, further let go; let go in mid-cut he holds nobody up, and nothing is
##       left of him or his worker after
##   PF4 a leader's look in the band is a leader's here: the names are the coats'
##   PF5 a long body bites from its jaws and is struck at its flank: a dragon's reach is not its belly's
##   PF7 he wears his own: every garment the sculptor is given has the colours his row states, his hat is his row's, a cloth
##       hat has a colour stated, and nobody else's clothes (the items lane's worn_kit) are put over them
##   PF8 the smugglers' queen: her chain hangs from her left fist and flies out at the blow, her rope goes through both and is
##       caught, her blade is away while she holds it, and nothing of it is seen in any other clip or on anybody else
##   PF10 what her hall has her show, and a stroke that is an act, is what her figure does (planted: a clip nobody drew)
##   PF9 far off he is posed ten times a second, but stands in every frame where his act has carried him (chain, pulled_up, lets_go)
##   PF10 a row may ask for one certain person (person.seed), an ear cut off (sculpt.ear_gone "l" | "r"), and things on the
##       back and at the belt (wear); a row that asks for none has none
##   PF6 dragons are met young, grown and ancient; none is taller than its roof; a leader is no hatchling
## godot --headless --path game --script res://ai/tests/test_person_foe.gd

var _pass := 0
var _fail := 0


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s%s" % ["PASS" if good else "FAIL", what, "  (%s)" % more if more != "" else ""])
	_pass += int(good)
	_fail += int(not good)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	FigureModel.enabled = true
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	if not FigureModel.usable():
		_ok("PF0 the sculptor is here", false, "no realm_figure extension: nothing else can be tested")
		return _end()
	PersonFoe._style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	PersonFoe._warm = CrowdRigFactory.new(false)
	var bad: Array = []
	var wrong: Array = []
	var names: Array = []
	var n := 0
	var most := 0
	var tried := 0
	for sp: String in PersonFoe.rows():
		var coats: Array = (CreatureLibrary.spec_of(sp).get("coats", {}) as Dictionary).keys()
		var looks: Dictionary = PersonFoe.rows()[sp]
		for l: String in looks:
			if not coats.has(l) and not (looks[l] as Dictionary).get("by_name", false):           # by_name: only a record that asks for it wears it
				names.append(sp + ":" + l)
		if looks.values().filter(func(r: Dictionary) -> bool: return not r.get("by_name", false)).size() != coats.size():
			names.append(sp)
		for l: String in looks:
			n += 1
			var p := PersonFoe.make(world, sp, l, 3, 11)
			p._got[0] = PersonFoe._describe(p.row, int(p._got[1]))
			p._raise()
			if p.rig == null or p.rig.mesh_count() != 1 or p.rig.held(&"weapon_r") == null:
				bad.append("%s:%s" % [sp, l])
				p.free_all()
				continue
			most = maxi(most, ((p.rig.skins[0].mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			tried += 1
			var out := 0.0
			var idle := 0.0
			for c: String in ["stand", "walk", "run", "notice", "rear", "strike", "rear2", "strike2", "hurt", "rest", "stand", "dead"]:
				for i in 12:
					p.show(Transform3D(Basis.IDENTITY, Vector3(5, 0, 5)), c, i / 11.0, 0.58, 0.05, 1.4 if c == "walk" else (4.0 if c == "run" else 0.0), 2 if c.begins_with("rear2") or c.begins_with("strike2") else 1, Vector3.ZERO, 5.0)
					for b: StringName in RigParts.BONES:
						var t := (p.rig.bones[b] as Node3D).global_transform
						if not t.is_finite() or t.origin.distance_to(Vector3(5, 1, 5)) > 3.0:
							wrong.append("%s:%s %s %s" % [sp, l, c, b])
					var hand := (p.rig.bones[&"hand_r"] as Node3D).global_position.z - 5.0
					if c == "strike" and i in [6, 7, 8]:
						out = maxf(out, hand)
					elif c == "rear" and i == 11:
						idle = hand
			if out < idle + 0.05:
				wrong.append("%s:%s strikes no further out (%.2f) than he drew back (%.2f)" % [sp, l, out, idle])
			p.free_all()
	_ok("PF1 every human look is cut and armed", bad.is_empty() and n >= 40, "%d looks, at most %d vertices far mesh; bad %s" % [n, most, str(bad)])
	_ok("PF2 he goes through a foe's every clip, and his blow goes out", wrong.is_empty() and tried == n and n > 0, "%d tried; %s" % [tried, str(wrong.slice(0, 6))])
	_ok("PF4 looks are the coats' own names", names.is_empty(), str(names))
	# PF8: felled against a wall he does not fall into it
	var wall := StaticBody3D.new()
	wall.collision_layer = HitSweeper.WORLD_LAYER
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 3.0, 0.4)
	cs.shape = box
	wall.add_child(cs)
	world.add_child(wall)
	wall.position = Vector3(5.0, 1.5, 5.7)
	await physics_frame
	await physics_frame
	var into := {}
	for free: bool in [true, false]:
		FallRoom.on = free
		var f := PersonFoe.make(world, "bandit", String((PersonFoe.rows()["bandit"] as Dictionary).keys()[0]), 3, 11)
		f._got[0] = PersonFoe._describe(f.row, int(f._got[1]))
		f._raise()
		for i in 60:
			f.show(Transform3D(Basis.IDENTITY, Vector3(5, 0, 5)), "stand" if i < 5 else "dead", 0.0, 0.58, 0.05, 0.0, 2, Vector3.ZERO, 3.0)
		into[free] = snappedf((f.rig.bones[&"head"] as Node3D).global_position.z, 0.01)
		f.free_all()
	FallRoom.on = true
	wall.free()
	_ok("PF8 felled before a wall he lies before it, not in it", float(into[true]) < 5.5 and float(into[false]) > 5.5, "his head at z %s, the wall's face at 5.5 (false: planted)" % [into])
	# PF9
	var her := PersonFoe.make(world, PersonFoe.rows().keys()[0], (PersonFoe.rows().values()[0] as Dictionary).keys()[0], 3, 11)
	her._got[0] = PersonFoe._describe(her.row, int(her._got[1]))
	her._raise()
	var astray := 0.0
	var carried := 0.0
	for act: String in ["chain", "pulled_up", "lets_go"]:
		for i in 40:                         # a call every sixtieth of a second, posed at every sixth or so
			var xf := Transform3D(Basis.IDENTITY, Vector3(5, 0, 5))
			her.show(xf, act, i / 39.0, 0.55, 1.0 / 60.0, 0.0, 1, Vector3.ZERO, PersonFoe.FINE_M + 8.0)
			var want := PersonActs.placed(xf, StringName(act), i / 39.0)
			astray = maxf(astray, her.rig.transform.origin.distance_to(want.origin) + her.rig.transform.basis.orthonormalized().z.distance_to(want.basis.z))
			carried = maxf(carried, xf.origin.distance_to(want.origin))
	her.free_all()
	_ok("PF9 far off too he is where his act has carried him, between two poses as well", astray < 0.01 and carried > 0.9, "%.3f m off, carried up to %.2f m" % [astray, carried])
	# PF7
	var strange: Array = []
	for sp: String in PersonFoe.rows():
		for l: String in PersonFoe.rows()[sp]:
			var r: Dictionary = PersonFoe.rows()[sp][l]
			var d := PersonFoe._describe(r, 991)["desc"] as Dictionary
			var ops := FigureOps.new()
			var got := FigureSpec.from_desc(d, ops)
			if d.has("worn_kit"):
				strange.append("%s:%s dressed by another" % [sp, l])
			for role: String in (r["kit"]["ramps"] as Dictionary):
				var want := Color(String(r["kit"]["ramps"][role][0][0])).srgb_to_linear()
				if not (got.mats as Dictionary).has(StringName(role)) or not (ops.ramp_of(int(got.mats[StringName(role)]))[0] as Color).is_equal_approx(want):
					strange.append("%s:%s %s" % [sp, l, role])
			var hat := String((r["acc"] as Dictionary).get("hat", ""))
			if String(got.hat) != hat:
				strange.append("%s:%s hat %s, not %s" % [sp, l, got.hat, hat])
			if hat != "" and not hat in ["helmet", "nasal_helm", "mail_coif", "great_helm"] and not (r["kit"]["ramps"] as Dictionary).has("hat"):
				strange.append("%s:%s no colour for his %s" % [sp, l, hat])
	_ok("PF7 every one wears his own kit in its own colours", strange.is_empty(), str(strange.slice(0, 8)))
	# PF8
	var qn := PersonFoe.make(world, "smugglers", "queen", 3, 11)
	qn._got[0] = PersonFoe._describe(qn.row, 991)
	qn._raise()
	var off: Array = []
	var feet := Vector3(5, 0, 5)
	var tips := {}
	for m: Array in [["chain", 0.1], ["chain", 0.55], ["hook", 0.2], ["hook", 0.9], ["hook_stuck", 0.5], ["swings_over", 0.1], ["swings_over", 0.9], ["stand", 0.5], ["rear", 1.0]]:
		qn.show(Transform3D(Basis.IDENTITY, feet), String(m[0]), float(m[1]), 0.55, 0.05, 0.0, 1, Vector3.ZERO, 5.0)
		var has_line := not String(m[0]) in ["stand", "rear"]
		var lh := (qn.rig.sockets[&"weapon_l"] as Node3D).global_position
		var rh := (qn.rig.sockets[&"weapon_r"] as Node3D).global_position
		if qn.line == null or qn.line.visible != has_line:
			off.append("%s: line seen %s" % [m[0], qn.line != null and qn.line.visible])
			continue
		if qn.rig.held(&"weapon_r").visible == (has_line and m[0] != "chain"):
			off.append("%s: the blade" % [m[0]])
		if not has_line:
			continue
		var pts: PackedVector3Array = qn.line.points
		for h: Vector3 in ([lh] if m[0] == "chain" else [lh, rh]):
			if not Array(pts).any(func(p: Vector3) -> bool: return p.distance_to(h) < 0.03):
				off.append("%s %.2f: not in the fist" % m)
		if Array(pts).any(func(p: Vector3) -> bool: return not p.is_finite() or p.y < 0.0):
			off.append("%s %.2f: under the floor" % m)
		tips["%s %.2f" % m] = pts[pts.size() - 1] - feet
	var hall := {"show in the middle": [{"alive": true, "show": {"clip": "swings_over", "from": 10.0, "s": 1.0}}, "swings_over", 0.5], "held": [{"alive": true, "show": {"clip": "hook_stuck", "from": 9.0, "s": 0.0}}, "hook_stuck", 0.5],
		"sign": [{"alive": true, "tell": "hook", "hold_t": 1.0}, "hook", PersonActs.LANDS * 0.5], "struck": [{"alive": true, "tell": "chain", "hold_t": 0.0, "act_struck": 10.5 - PersonFoe.ACT_ENDS_S}, "chain", 1.0],
		"long struck": [{"alive": true, "tell": "chain", "hold_t": 0.0, "act_struck": 5.0}, "", 0.0], "struck out of it": [{"alive": true, "tell": "hook", "hold_t": 0.0, "act_struck": 10.4, "reel_kind": "staggered", "reel_t": 1.0}, "", 0.0],
		"slain": [{"alive": false, "tell": "hook", "hold_t": 1.0, "show": {"clip": "hangs", "from": 1.0, "s": 0.0}}, "", 0.0], "her death": [{"alive": false, "show": {"clip": "lets_go", "from": 0.0, "s": 2.0, "dead": true}}, "lets_go", 1.0],
		"the hand she takes, as the hall calls it": [{"alive": true, "show": {"clip": "taken_out", "from": 9.5, "s": 2.0, "dead": true}}, "pulled_up", 0.5], "her end, as the hall calls it": [{"alive": false, "show": {"clip": "sinks", "from": 9.0, "s": 3.0, "dead": true}}, "lets_go", 0.5],
		"planted, a clip nobody drew": [{"alive": true, "show": {"clip": "no_such", "from": 10.0, "s": 1.0}, "tell": "cutlass", "hold_t": 1.0}, "", 0.0]}
	var not_so: Array = []
	for k: String in hall:
		var act := PersonFoe.act_of(hall[k][0], 10.5, 2.0)
		if (String(act[0]) if not act.is_empty() else "") != hall[k][1] or not act.is_empty() and absf(float(act[1]) - float(hall[k][2])) > 0.01:
			not_so.append("%s: %s" % [k, act])
	_ok("PF10 her figure does what the hall and her stroke have her do", not_so.is_empty(), str(not_so))
	_ok("PF8 the queen's chain and rope hang from her fists", off.is_empty() and float((tips.get("chain 0.55", Vector3.ZERO) as Vector3).z) > 2.4 and float((tips.get("chain 0.10", Vector3.ZERO) as Vector3).z) < 0.0
		and (tips.get("hook 0.90", Vector3.ZERO) as Vector3).is_equal_approx(tips.get("hook_stuck 0.50", Vector3.ONE) as Vector3), "%s %s" % [off, tips])
	qn.free_all()
	_one_person(world)
	# PF3
	var nodes0 := world.get_child_count()
	var q := PersonFoe.make(world, "bandit", "baron", 1, 5)
	var far := q.near(200.0)
	var saw := false
	for i in 400:
		if q.near(20.0):
			saw = true
			break
		await create_timer(0.02).timeout
	var kept := q.near(41.0)
	var crowd := not q.near(50.0)
	q.near(120.0)
	await process_frame
	await process_frame
	_ok("PF3 near a person, far the crowd's, further let go", not far and saw and kept and crowd and q.rig == null and world.get_child_count() == nodes0)
	# Let go in mid-cut: nobody waits for the worker, whose answer is nobody's (this wait hung the game, 22 December).
	q.near(20.0)
	var asked := PersonFoe.working()
	var t0 := Time.get_ticks_usec()
	q.free_all()
	var took := (Time.get_ticks_usec() - t0) / 1000.0
	var still := PersonFoe.working()
	t0 = Time.get_ticks_usec()
	while PersonFoe.working() > 0 and Time.get_ticks_usec() - t0 < 30000000:
		await process_frame
	_ok("PF3b let go in mid-cut he holds nobody up", asked == 1 and still == 1 and PersonFoe.working() == 0, "%.3f ms; his worker went on alone for %.0f ms" % [took, (Time.get_ticks_usec() - t0) / 1000.0])
	_ok("PF3c nothing left of him", world.get_child_count() == nodes0 and q.rig == null and q._got[0] == null and q._task < 0 and PersonFoe.make(world, "bandit", "no_such_look", 1, 5) == null)
	# and one let go in the frame his body is ready, or asked for again after, is as good as new
	saw = false
	for i in 400:
		if q.near(20.0):
			saw = true
			break
		await create_timer(0.02).timeout
	q.free_all()
	_ok("PF3d asked for again he comes again, and goes", saw and q.rig == null and PersonFoe.working() == 0)
	await process_frame
	# PF5
	var b := DungeonBestiary.new()
	var rec := {"radius": 1.18, "front_m": DungeonBestiary._front_of(MonsterLook.stature("salamander_drake"), 1.0), "cell": Vector3.ZERO, "yaw": 0.0}
	var ahead := b._girth(rec, Vector3(0, 0, 20))
	var beside := b._girth(rec, Vector3(20, 0, 0))
	var manlike := b._girth({"radius": 0.3, "front_m": DungeonBestiary._front_of(MonsterLook.stature("bandit"), 1.0), "cell": Vector3.ZERO, "yaw": 0.0}, Vector3(0, 0, 9))
	b.free()
	_ok("PF5 jaws before, flank beside", ahead > 6.0 and absf(beside - 1.18) < 0.01 and absf(manlike - 0.3) < 0.001, "ahead %.1f m, beside %.2f m, a man %.2f m" % [ahead, beside, manlike])
	# PF6
	var seen := {}
	var tall := 0.0
	var young_lead := false
	for r in 60:
		seen[MonsterLook.age("salamander_drake", r, false, INF)[0]] = true
		young_lead = young_lead or MonsterLook.age("salamander_drake", r, true, INF)[0] == "young"
		tall = maxf(tall, float(MonsterLook.age("salamander_drake", r, true, 5.0)[1]) * float(MonsterLook.stature("salamander_drake")["height"]))
	_ok("PF6 young, grown and ancient, and none through the roof", seen.size() == 3 and not young_lead and tall <= 5.0 and MonsterLook.age("bandit", 4, false, INF) == ["", 1.0], "%s, %.1f m under 5 m" % [str(seen.keys()), tall])
	_end()


## How far the head reaches out to the right and to the left (his own), at the height of the ears.
func _ears(d: Dictionary) -> Vector2:
	var at := (d["figure_model"] as FigureModel).bone_arrays(&"head")[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var out := Vector2.ZERO
	for v: Vector3 in at:
		out = Vector2(maxf(out.x, -v.x), maxf(out.y, v.x))
	return out


func _one_person(world: Node3D) -> void:
	var r: Dictionary = (PersonFoe.rows()["bandit"]["cutter"] as Dictionary).duplicate(true)
	var free: Array = [PersonFoe.make(world, "bandit", "cutter", 1, 5)._got[1], PersonFoe.make(world, "bandit", "cutter", 2, 6)._got[1]]
	(r["person"] as Dictionary)["seed"] = 4711
	(PersonFoe.rows()["bandit"] as Dictionary)["_one"] = r
	var one: Array = [PersonFoe.make(world, "bandit", "_one", 1, 5)._got[1], PersonFoe.make(world, "bandit", "_one", 2, 6)._got[1]]
	(PersonFoe.rows()["bandit"] as Dictionary).erase("_one")
	_ok("PF10 a row's own seed is one person everywhere", free[0] != free[1] and one == [4711, 4711], "%s, without it %s" % [str(one), str(free)])
	(r["sculpt"] as Dictionary)["hair_style"] = "bald"
	(r["sculpt"] as Dictionary)["beard"] = "none"             # (a full beard's whiskers stand out beside the ear and were measured for it)
	(r["sculpt"] as Dictionary)["ears"] = "hidden"
	var none := _ears(PersonFoe._describe(r, 4711)["desc"] as Dictionary)
	(r["sculpt"] as Dictionary).erase("ears")
	var whole := _ears(PersonFoe._describe(r, 4711)["desc"] as Dictionary)
	var cut := {}
	for side: String in ["l", "r"]:
		(r["sculpt"] as Dictionary)["ear_gone"] = side
		cut[side] = _ears(PersonFoe._describe(r, 4711)["desc"] as Dictionary)
	var l: Vector2 = cut["l"]
	var rt: Vector2 = cut["r"]
	_ok("PF10b the ear that is gone is his own left or right, the other stays", absf(whole.x - whole.y) < 0.004 and whole.x > none.x + 0.006 and whole.y > none.y + 0.006
		and l.y < none.y + 0.003 and absf(l.x - whole.x) < 0.002 and rt.x < none.x + 0.003 and absf(rt.y - whole.y) < 0.002,
		"metres out, right and left: no ears %s, whole %s, left gone %s, right gone %s" % [str(none), str(whole), str(l), str(rt)])
	var bare := FigureSpec.from_desc(PersonFoe._describe(r, 4711)["desc"] as Dictionary, FigureOps.new())
	r["wear"] = {"back": "axe", "belt": ["purse", "dirk"]}
	var hung := FigureSpec.from_desc(PersonFoe._describe(r, 4711)["desc"] as Dictionary, FigureOps.new())
	_ok("PF10c what his row hangs on him is on him, and nothing else", String(bare.back) == "" and (bare.belt_items as Array).is_empty()
		and String(hung.back) == "axe" and hung.belt_items == ["purse", "dirk"], "%s %s, without it '%s' %s" % [hung.back, hung.belt_items, bare.back, bare.belt_items])


func _end() -> void:
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)
