extends SceneTree
## People at a council and in a court (game/ai/assembly.gd).
##   AS1 left alone the floor goes round: every speaker has it, one at a time, never the same twice running
##   AS2 the hearers follow: most look at who speaks, but not all at one moment; left without a speaker they do not stare
##   AS3 hands: the speaker's work, loud and quiet talk differ, for and against listen differently
##   AS4 a vote: hands go up on the one side only and not in one frame; an oath, a verdict, the accused
##   AS5 nothing jumps, and nobody's arm goes over sideways; AS5 the check bites
##   AS7 the floor (AssemblyFloor): everybody has room, the way in and the player's two places are free, the head sits higher
##   AS8 they get up, step forward, are held back, are led off: nobody through another, nobody slides, all come home
##   AS9 a silence that comes one after another; a judgement one can read: who is glad, who is not, who walks out
##   AS6 the same seed and calls give the same movements
## godot --headless --path game --script res://ai/tests/test_assembly.gd

const DT := 1.0 / 30.0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)


## Three speakers, a judge and nine hearers on two rows before them.
func _hall(kind: String, sd := 5) -> Assembly:
	var a := Assembly.new(kind, sd)
	a.seat("judge", "judge", Vector3(0, 0, -2), 0.0, {lean = 0.4})
	for i in 3:
		a.seat("s%d" % i, "speaker", Vector3((i - 1) * 1.6, 0, -0.6), 0.0, {lean = [0.8, -0.8, 0.3][i]})
	for i in 9:
		a.seat("h%d" % i, "hearer", Vector3((i % 5 - 2) * 0.9, 0, 2.5 + i / 5), PI, {lean = -0.9 + 0.225 * i})
	a.seat("accused", "accused", Vector3(1.4, 0, 0.8), PI)
	return a


func _floor(kind: String, folk: String) -> Assembly:
	var a := Assembly.new(kind, 5)
	var plan := AssemblyFloor.places(kind, folk)
	var ids := {}
	for r: Dictionary in plan.rows:
		ids[r.place] = (ids.get(r.place, []) as Array) + ["%s%d" % [r.place, (ids.get(r.place, []) as Array).size()]]
	a.fill(plan, ids)
	return a


func _pose(a: Assembly, id: String) -> Dictionary:
	var p := {}
	a.pose(id, p, null, null)
	return p


func _hand(p: Dictionary) -> float:
	return (p.get(&"upper_arm_r", Vector3.ZERO) as Vector3).length() + (p.get(&"upper_arm_l", Vector3.ZERO) as Vector3).length()


func _run() -> void:
	var a := _hall("council")
	var turns: Array = []
	var had := ""
	for k in int(180.0 / DT):
		a.tick(DT)
		var on := String(a.now.who) if a.now.what == "speak" else ""
		if on != had and on != "":
			turns.append(on)
		had = on
	var twice := range(1, turns.size()).filter(func(i: int) -> bool: return turns[i] == turns[i - 1])
	_ok("AS1 the floor goes round", turns.has("s0") and turns.has("s1") and turns.has("s2") and twice.is_empty() and turns.size() > 12, "%d turns in three minutes, %s" % [turns.size(), str(turns.slice(0, 8))])

	a = _hall("council")
	a.floor_to("s1", 12.0, 0.2)
	var on_him := 0
	var seen := 0
	var ways := {}
	for k in int(11.0 / DT):
		a.tick(DT)
		for i in 9:
			var p := _pose(a, "h%d" % i)
			if a.t > 4.0:
				var s: Dictionary = a.seats["h%d" % i]
				var to: Vector3 = (a.seats["s1"].pos as Vector3) - (s.pos as Vector3)
				seen += 1
				on_him += int(absf(wrapf(atan2(to.x, to.z) - PI, -PI, PI) - (p[&"head"] as Vector3).y) < 0.35)
			if k == int(8.0 / DT):
				ways[str(a.does("h%d" % i))] = true
	_ok("AS2 they look at who speaks, each in his own way", float(on_him) / seen > 0.7 and on_him < seen and ways.size() >= 4, "%.0f %% of the time, %d ways to listen at one moment" % [100.0 * on_him / seen, ways.size()])

	var said := {}
	for hot: float in [0.1, 0.95]:
		var got := {}
		for turn in 30:
			a.floor_to("s0", 9.0, hot)
			for k in 18:
				a.tick(0.5 if k < 17 else 0.4)
				var g: Dictionary = a.does("s0")
				for n: StringName in Assembly.SPEAK:
					if g == Assembly.SPEAK[n]:
						got[n] = true
		said[hot] = got
	_ok("AS3 quiet talk and loud talk have their own hands", said[0.1].has(&"count_off") and not said[0.1].has(&"fist") and said[0.95].has(&"fist") and not said[0.95].has(&"count_off"), "%s | %s" % [said[0.1].keys(), said[0.95].keys()])
	var way := {"h0": {}, "h8": {}}
	for k in 400:
		a.floor_to("s0", 5.0)
		a.tick(1.7)
		for id: String in way:
			for n: StringName in Assembly.LISTEN:
				if a.does(id) == Assembly.LISTEN[n]:
					way[id][n] = true
	_ok("AS3 for nods, against shakes the head", way.h8.has(&"nod") and not way.h8.has(&"shake") and way.h0.has(&"shake") and not way.h0.has(&"nod"), "for %s, against %s" % [way.h8.keys(), way.h0.keys()])

	a = _hall("council")
	a.call_for("vote", 5.0)
	var up := {}
	var first := {}
	for k in int(4.0 / DT):
		a.tick(DT)
		for i in 9:
			var g: Dictionary = a.does("h%d" % i)
			if g == Assembly.AYE:
				up["h%d" % i] = true
				if not first.has(i):
					first[i] = k
	var frames := {}
	for i: int in first:
		frames[first[i]] = true
	_ok("AS4 a vote: hands on the one side, one after another", up.has("h8") and not up.has("h0") and up.size() < 9 and frames.size() >= 3, "%s at frames %s" % [up.keys(), first.values()])
	a = _hall("court")
	a.call_for("oath", 5.0, "s0")
	a.tick(2.0)
	var oath: bool = a.does("s0") == Assembly.OATH and a.looks_at("s0").get("id") == "judge"
	a.call_for("verdict", 6.0, "accused")
	a.tick(0.7)
	var knock: bool = a.does("judge") == Assembly.KNOCK
	var all_eyes := range(9).all(func(i: int) -> bool: return a.looks_at("h%d" % i).get("id") == "judge")
	_ok("AS4 an oath to the judge, a knock before the verdict, all eyes there", oath and knock and all_eyes and a.does("accused") == Assembly.BOUND, "%s %s %s" % [oath, knock, all_eyes])

	a = _hall("court", 9)
	var was := {}
	var worst := 0.0
	var who := ""
	for k in int(120.0 / DT):
		if k % 700 == 350:
			a.call_for(["vote", "hush", "verdict"][(k / 700) % 3], 5.0, "accused")
		a.tick(DT)
		for id: String in a.seats:
			var p := _pose(a, id)
			for b: StringName in p:
				if not b in [&"upper_arm_r", &"upper_arm_l", &"head", &"torso"]:
					continue
				var q := Quaternion(Basis.from_euler(p[b]))
				var step := rad_to_deg(q.angle_to(was.get([id, b], q)))
				if step > worst:
					worst = step
					who = "%s %s at %.1f s, %s" % [id, b, a.t, a.now.what]
				was[[id, b]] = q
	_ok("AS5 nothing jumps", worst < 24.0, "%.1f degrees in a thirtieth of a second at most: %s" % [worst, who])
	a.call_for("vote", 5.0)
	var down := {}
	for k in int(1.6 / DT):
		a.tick(DT)
		down = _pose(a, "h8")
	a.call_for("rest", 1.0)
	a.tick(0.01)
	var now := _pose(a, "h8")
	var cut := rad_to_deg(Quaternion(Basis.from_euler(down.get(&"upper_arm_r", Vector3.ZERO))).angle_to(Quaternion(Basis.from_euler(now.get(&"upper_arm_r", Vector3.ZERO)))))
	_ok("AS5 cut short in the middle, the hand still comes down slowly", _hand(down) > 0.5 and cut < 24.0, "%.0f degrees" % cut)
	var hu := _floor("council", "steppe_riders")
	hu.call_for("vote", 4.0)
	for k in int(3.0 / DT):
		hu.tick(DT)
		for id: String in hu.seats:
			_pose(hu, id)
	hu.call_for("hush", 6.0)
	var last := 0.0
	var rose := INF
	for k in int(5.0 / DT):
		hu.tick(DT)
		for id: String in hu.seats:
			var p := _pose(hu, id)
			if hu.seats[id].place != "judge" and hu.seats[id].get("does", {}) == Assembly.AYE and float(hu.seats[id].get("share", 0.0)) > 0.4:
				last = maxf(last, k * DT)
			if hu.seats[id].place == "judge" and float(hu.seats[id].up) > 0.0:
				rose = minf(rose, k * DT)
	_ok("AS5 the hands come down, then the head rises", last > 0.0 and rose > last and rose < 3.0, "hands %.1f s, head %.1f s" % [last, rose])
	var sunk_in := {&"sit_cross": "", &"sit_ground": ""}
	for body: Dictionary in [{sex = &"m", culture = &"steppe_riders"}, {sex = &"f", culture = &"wellfolk"}, {sex = &"m", culture = &"canopy_kin", age_band = &"elder"}]:
		var p := {person_seed = 77, role = &"commoner", wealth = &"common", age_band = &"adult"}
		p.merge(body, true)
		var rig := VoxelRig.new()
		rig.build(NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = p.culture})), null, null)
		root.add_child(rig)
		for way_down: StringName in sunk_in:
			var on := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
			on.fit(rig)
			on.sit = way_down
			for k in 60:
				rig.set_pose(on.evaluate(DT))
			var mat := hu.stand("speaker0")
			rig.position = mat.pos
			rig.rotation.y = mat.yaw
			for bone: StringName in [&"hips", &"lower_leg_r", &"lower_leg_l", &"foot_r", &"foot_l"]:
				var at := (Transform3D(Basis(Vector3.UP, hu.seats["speaker0"].face), hu.seats["speaker0"].home)).affine_inverse() * (rig.bones[bone] as Node3D).global_position
				if maxf(absf(at.x), absf(at.z)) > 0.46 or at.y < 0.05 or at.y > 0.3:
					sunk_in[way_down] += "%s %s %s; " % [p.culture, bone, at.snapped(Vector3.ONE * 0.01)]
		rig.queue_free()
	_ok("AS5 who sits on the ground is on the mat, legs and all", sunk_in[&"sit_cross"] == "", sunk_in[&"sit_cross"])
	_ok("AS5 planted, legs stretched out through the mat are caught", sunk_in[&"sit_ground"] != "", sunk_in[&"sit_ground"])
	var wide: Array = []
	for row: Dictionary in Assembly.SPEAK.values() + Assembly.LISTEN.values() + [Assembly.NAY, Assembly.OATH, Assembly.KNOCK, Assembly.HOLD_STILL, Assembly.BOUND, Assembly.TAKE_ARMS, Assembly.HOLD_ARMS, Assembly.PAY]:
		for k: String in ["r", "l", "both"]:
			if row.has(k):
				var s := 1 if k != "r" else -1
				var arm := RigPoseKit.arm(s, {wrist = RigPoseKit.to_board(row[k][0]), out = Vector3(s, 0.0, 0.2), pole = row[k][1]}, 0.5)
				var y := -Basis.from_euler((arm[&"upper_arm_l" if s > 0 else &"upper_arm_r"] as Vector3) * PI / 180.0).y
				if (y.x * s > 0.5 and y.y > 0.2) or y.y > 0.7:
					wide.append(row)
	_ok("AS5 no arm goes over sideways", wide.is_empty(), str(wide))

	var aye := RigPoseKit.arm(-1, {wrist = RigPoseKit.to_board(Assembly.AYE.r[0]), out = Assembly.AYE.r[2], pole = Assembly.AYE.r[1]}, 0.5)
	var high := -Basis.from_euler((aye[&"upper_arm_r"] as Vector3) * PI / 180.0).y
	_ok("AS5 a vote is an arm stretched up, the hand over the hats", (Assembly.AYE.r[0] as Vector3).y > 11.0 and high.y > 0.7, "upper arm %s" % high)

	var tight: Array = []
	for kind: String in ["council", "court", "bench"]:
		for folk: String in AssemblyFloor.SEATS:
			var pl := AssemblyFloor.places(kind, folk)
			var rows: Array = pl.rows
			var free: Array = [pl.player_listen.pos, pl.player_step_in.pos]
			for k in 8:                            # the way in
				free.append((pl.out as Vector3).lerp(pl.player_listen.pos, k / 7.0))
			for i in rows.size():
				for j in i:
					if (rows[i].pos as Vector3).distance_to(rows[j].pos) < 0.6:
						tight.append([kind, folk, rows[i].place, rows[j].place])
				for f: Vector3 in free:
					if rows[i].place != "accused" and Vector2(f.x - rows[i].pos.x, f.z - rows[i].pos.z).length() < 0.62:
						tight.append([kind, folk, rows[i].place, "way"])
			if rows[0].place != "judge" or (rows[0].pos.y < 0.2 and kind != "bench") or rows.any(func(r: Dictionary) -> bool: return r.place != "judge" and r.pos.y > 0.0):
				tight.append([kind, folk, "the head"])
	_ok("AS7 room for everybody, the way and the player's places free, the head higher", tight.is_empty(), str(tight.slice(0, 6)))

	for run: Array in [["council", "speak", "speaker1", 0.95, ""], ["court", "verdict", "accused0", 0.0, "guilty"], ["court", "verdict", "accused0", 0.0, "free"], ["bench", "verdict", "accused0", 0.0, "fined"], ["bench", "verdict", "accused0", 0.0, "guilty"], ["bench", "verdict", "accused0", 0.0, "free"]]:
		var h := _floor(run[0], "hearthfolk")
		if run[1] == "speak":
			h.floor_to("speaker0", 3.0, 0.2)
			h.tick(3.0 - DT)
			h.floor_to(run[2], 9.0, run[3])
		else:
			h.call_for(run[1], 16.0, run[2], run[4])
		var near := 9.0
		var pair := ""
		var fast := 0.0
		var held := false
		var pointed := false
		var knees := 0.0
		var open := 9.0
		var hides := ""
		var met := false
		var listen: Vector3 = AssemblyFloor.places(run[0], "hearthfolk").player_listen.pos
		var paid := false
		var close := 9.0
		var was_at := {}
		for k in int(15.5 / DT):
			h.tick(DT)
			var all: Array = h.seats.keys().filter(func(id: String) -> bool: return not h.seats[id].gone)
			for id: String in all:
				_pose(h, id)
				var at: Vector3 = h.stand(id).pos
				fast = maxf(fast, at.distance_to(was_at.get(id, at)) / DT - float(h.stand(id).speed))
				was_at[id] = at
				open = minf(open, (at * Vector3(1, 0, 1)).distance_to(listen))
				if run[0] == "council" and id != "judge0" and absf(at.x) < 0.45 and at.z < -0.6:
					hides = id
				paid = paid or h.does(id) == Assembly.PAY
				met = met or (id == run[2] and h.does(id) == Assembly.TAKE_ARMS and h.does(h.kin()) == Assembly.HOLD_ARMS)
				if met and run[4] == "free":
					close = minf(close, h.stand(run[2]).pos.distance_to(h.stand(h.kin()).pos))
				held = held or h.does(id) in [Assembly.HOLD_BACK, Assembly.HOLD_BACK_L]
				pointed = pointed or (id == run[2] and h.does(id) == Assembly.POINT)
				for o: String in all:
					if o < id and (h.seats[o].pos as Vector3).distance_to(at) < near:
						near = (h.seats[o].pos as Vector3).distance_to(at)
						pair = "%s, %s at %.1f s" % [id, o, k * DT]
			if h.seats.has("accused0"):
				knees = maxf(knees, float(h.seats["accused0"].sunk))
		var gone: Array = h.seats.keys().filter(func(id: String) -> bool: return h.seats[id].gone)
		var how := "nearest %.2f m (%s), gone %s" % [near, pair, gone]
		_ok("AS8 %s %s: nobody through another, nobody slides" % [run[1], run[4]], near > 0.42 and fast < 0.9, how)
		_ok("AS8 %s %s: the player's place stays free, nobody stands before the head" % [run[1], run[4]], open > 0.55 and hides == "", "%.2f m, %s" % [open, hides])
		if run[4] == "free":
			var apart := absf((h.stand(h.kin()).pos as Vector3).x)
			_ok("AS9 %s: they take each other's arms, an arm's length apart, and not through the rail" % run[0], met and close > 0.7 and (h.rail_at == INF or apart < AssemblyFloor.GAP - 0.3), "%.2f m, %.2f from the middle" % [close, apart])
		if run[1] == "speak":
			_ok("AS8 the hot one points and is held back", held and pointed, "%s %s" % [held, pointed])
			h.call_for("rest", 8.0)
			for k in int(7.0 / DT):
				h.tick(DT)
			_ok("AS8 all come home and sit", h.seats.keys().all(func(id: String) -> bool: return (h.seats[id].pos as Vector3).distance_to(h.seats[id].home) < 0.05 and h.stand(id).sit == h.seats[id].sit))
		elif run[4] == "fined":
			_ok("AS9 fined: he pays at the table and goes alone, the watch stays", paid and knees == 0.0 and gone.has("accused0") and not gone.has("guard0"), "%s %s" % [paid, gone])
		elif run[4] == "guilty":
			_ok("AS9 guilty: to his knees, led off between two, somebody walks out", knees > 0.95 and gone.has("accused0") and gone.has("guard0") and gone.has("guard1") and gone.any(func(id: String) -> bool: return id.begins_with("hearer")), str(gone))
		else:
			var apart := h.seats.values().filter(func(e: Dictionary) -> bool: return e.place == "hearer" and not e.gone)
			var least := INF
			for e: Dictionary in apart:
				if e != h.seats[h.kin()]:
					least = minf(least, absf(e.pos.x))
			var back := wrapf(float(h.seats["wronged0"].yaw) - atan2(-h.seats["wronged0"].pos.x, 0.5), -PI, PI)
			_ok("AS9 free: he goes to his own and they have him back, the watch stays, she turns away, the crowd is in two halves", knees == 0.0 and met and not gone.has("accused0") and not gone.has("guard0") and absf(back) > 1.7 and least > 2.0, "met %s, gone %s, turned %.1f, %.2f m from the middle" % [met, gone, back, least])
	var q := _floor("court", "hearthfolk")
	q.floor_to("wronged0", 4.0, 0.9)
	q.tick(3.9)
	for id: String in q.seats:
		_pose(q, id)
	q.call_for("hush", 6.0)
	var ends := {}
	for k in int(5.0 / DT):
		q.tick(DT)
		for i in 8:
			var id := "hearer%d" % i
			_pose(q, id)
			if not ends.has(id) and q.does(id) == {}:
				ends[id] = k
	var moments := {}
	for id: String in ends:
		moments[int(ends[id]) / 6] = true
	_ok("AS9 silence comes one after another", ends.size() == 8 and moments.size() >= 3 and q.stand("judge0").sit == &"", str(ends))
	q.seat("player", "player", Vector3(0, 0, 3), PI)
	q.floor_to("player", 6.0)
	q.move("player", Vector3(1.5, 0, 0.5))
	q.tick(1.0)
	_ok("AS9 the player speaks: every eye is on him, wherever he goes", q.seats.keys().all(func(id: String) -> bool: return id == "player" or q.looks_at(id).get("pos") == Vector3(1.5, 0, 0.5)))

	var x := _hall("council", 3)
	var y2 := _hall("council", 3)
	var z := _hall("council", 4)
	var same := true
	var other := false
	for k in 900:
		for h: Assembly in [x, y2, z]:
			h.tick(DT)
		same = same and str(_pose(x, "s1")) == str(_pose(y2, "s1"))
		other = other or str(x.now) != str(z.now)
	_ok("AS6 the same again from the same seed, another from another", same and other)
	print("assembly: %d failed" % _bad)
	quit(1 if _bad else 0)
