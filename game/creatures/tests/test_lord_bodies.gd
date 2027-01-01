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
##   ROW     the shader reads back the clip, the one before it, the blend and the coat it was given, for every clip a body may
##           have (planted: the row as it was, of 16 clips, does not)
##   EVENT   what the hall makes of a lord is shown (LordShow.event): once and held, or going on; before a stagger, not after
##           death, but for the way he ends; with the pillar in his hand he goes and strikes with it and wears it, live in a
##           bestiary (planted: the same body with nothing told shows none of it)
##   NAMED   every body a boss is given by name is there, so that no join loses one unseen (planted: a name nobody has)
##   SHOWN   whatever a hall has its lord show is drawn, by his own file or the people's acts; who has no file of a lord's own, and
##           so strikes and dies in the common pose, is named here (planted: a clip nobody drew, a hall nobody read)
## Run: godot --headless --path game --script res://creatures/tests/test_lord_bodies.gd

var _passed := 0
var _failed := 0


## Which lords' own bodies (`body` in data/dungeons/db/bosses.json) are not all there: the figure's file, its bake, or its row among
## the species, without which the game gives him a borrowed one. NOT_MADE: named there already, not made yet.
const NOT_MADE := ["boss_smuggler_queen", "boss_gaoler", "boss_sapper_captain"]

static func gone(bosses: Array, species: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in bosses:
		var id := String(b.get("body", ""))
		if id == "" or id in NOT_MADE:
			continue
		if not FileAccess.file_exists(DataRoot.path("creatures/%s.json" % id)):
			out.append(id + ": no figure")
		elif not ResourceLoader.exists("res://creatures/baked/%s.res" % id):
			out.append(id + ": no bake")
		elif not species.has(id):
			out.append(id + ": no row among the species")
	return out


## What halls ask for and nobody has drawn yet, and the lords without a body of their own: both lists are the whole truth, no more, no less.
const NOT_DRAWN := ["smuggler_queen: sinks", "smuggler_queen: taken_out"]
const COMMON_POSE := ["blight_source", "day_keeper", "gaoler", "sapper_captain", "singing_drake", "smuggler_queen", "vault_warden"]
const HALLS := {"": "lord_event", "roost": "lord_roost", "sluice": "lord_sluice", "ship": "lord_ship"}      # `play` -> who plays it

## Every clip a hall's script shows its lord in (the second word of each `_show`).
static func asked(play: String) -> Array[String]:
	var out: Array[String] = []
	var call_ := RegEx.create_from_string("(?<!func )_show\\([^,\\n]*,([^,\\n]*)")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	var src := FileAccess.get_file_as_string("res://world/dungeons/db/%s.gd" % String(HALLS[play])) if HALLS.has(play) else ""
	if src == "":
		return ["(nobody reads the hall '%s')" % play]
	for m: RegExMatch in call_.search_all(src):
		for w: RegExMatch in word.search_all(m.get_string(1)):
			if not w.get_string(1) in out:
				out.append(w.get_string(1))
	return out


static func undrawn(boss: Dictionary, also: Array = []) -> Array[String]:
	var out: Array[String] = []
	var hall: Dictionary = boss.get("hall", {})
	if hall.is_empty():
		return out
	var spec := CreatureLibrary.spec_of(String(boss.get("body", ""))) if CreatureLibrary.has(String(boss.get("body", ""))) else {}
	var person := not (boss.get("look_as", {}) as Dictionary).is_empty()
	for c: String in asked(String(hall.get("play", ""))) + also:
		if not (spec.get("clips", {}) as Dictionary).has(c) and not (person and PersonActs.has(c)):
			out.append("%s: %s" % [boss.id, c])
	return out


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
	var bosses: Array = DbBossBook.data().get("bosses", [])
	var named := bosses.filter(func(b: Dictionary) -> bool: return String(b.get("body", "")) != "" and not String(b.body) in NOT_MADE).size()
	var gone_now := gone(bosses, DbBossBook.species_ids())
	var fault := gone(bosses + [{"body": "boss_nobody"}], DbBossBook.species_ids())
	_ok("NAMED", "every lord has the body he is given", named >= 22 and gone_now.is_empty(), "%d named; gone: %s" % [named, gone_now])
	_ok("NAMED", "planted: a body that is not there is named", fault.has("boss_nobody: no figure"), str(fault))
	var dark: Array = []
	var common: Array = []
	for b: Dictionary in bosses:
		dark.append_array(undrawn(b))
		if not CreatureLibrary.has(String(b.get("body", ""))) or not LordShow.is_lord(CreatureLibrary.spec_of(String(b.body))):
			common.append(String(b.id))
	dark.sort()
	common.sort()
	_ok("SHOWN", "what the halls ask for is drawn, but for what is named", dark == NOT_DRAWN, str(dark))
	_ok("SHOWN", "who has no lord's body is named", common == COMMON_POSE, str(common))
	var troll: Dictionary = bosses.filter(func(b: Dictionary) -> bool: return b.id == "pillar_troll")[0]
	_ok("SHOWN", "planted: a clip nobody drew, and a hall nobody reads", undrawn(troll, ["no_such"]) == ["pillar_troll: no_such"] and undrawn({"id": "x", "hall": {"play": "new"}}).size() == 1
		and LordShow.nobody_draws({}, "smugglers", "no_such") and not LordShow.nobody_draws({}, "smugglers", "swings_over"), str(undrawn({"id": "x", "hall": {"play": "new"}})))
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
	_told_in_time(lords)
	_phases(lords)
	_after_the_fall()
	_rows()
	_events()
	_measure_of_all()
	_breathes()
	_own_piece_and_blood()
	_wounds()
	_stone_that_stays()
	_gives_ground()
	print("SUMMARY %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## A quick blow is told by the body alone (LordShow.wound). How long it stands in the shape of its stroke before it strikes: from when
## three quarters of the way from how it stood are behind it, by its joints, in a wind-up of `whole` seconds.
func _stands_clear(id: String, clip: String, top: float, whole: float) -> float:
	var sp := CreatureLibrary.spec_of(id)
	var m := CreatureMotion.new(sp)
	var wind := whole - OccupantBody.STRIKE_S
	var first := _joints(m, clip, 0.0)
	var end := _joints(m, clip, top)
	var all := _off(first, end)
	var clear := wind
	for i in range(240, -1, -1):
		if _off(_joints(m, clip, LordShow.wound(clip, top * i / 240.0, wind)), end) > all * 0.25:
			break
		clear = wind * i / 240.0
	return wind - clear


func _joints(m: CreatureMotion, clip: String, phase: float) -> PackedVector3Array:
	m.begin()
	m.add(m.clips[clip], phase)
	m.solve()
	var out := PackedVector3Array()
	for x: Transform3D in m.xf:
		out.append(x * Vector3.ZERO)
		out.append(x * Vector3(0.0, 2.0, 1.0))
	return out


func _off(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var sum := 0.0
	for i in a.size():
		sum += a[i].distance_to(b[i])
	return sum


## The six of game/tests/ui/test_boss_signs.gd that fall too quickly for words, at the time they have there, and every lord's strokes at
## the shortest any lord's stroke may have (`tell_s` in data/dungeons/db/bosses.json).
func _told_in_time(lords: Array[String]) -> void:
	var rows: Array = [["smugglers", "rear", 1.0, 0.66], ["smugglers", "rear2", 1.0, 0.66], ["boss_goblin_warchief", "rear2", 1.0, 0.74], ["boss_den_mother", "rear2", 1.0, 0.70], ["boss_thorn_queen", "rear2", 1.0, 0.69]]
	var least := float((DbBossBook.rules().tell_s as Array)[0])
	for id in lords:
		for c: Array in [["rear", 1.0], ["rear2", 1.0], ["blow", 0.5]]:
			if (CreatureLibrary.spec_of(id)["clips"] as Dictionary).has(c[0]):
				rows.append([id, c[0], c[1], least])
	var short: Array = []
	var was := 0
	for r: Array in rows:
		var s := _stands_clear(r[0], r[1], r[2], r[3])
		if s < LordShow.CLEAR_S - 0.011:
			short.append("%s %s of %.2f s: %.2f" % [r[0], r[1], r[3], s])
		LordShow.planted_slow = true
		was += int(_stands_clear(r[0], r[1], r[2], r[3]) < LordShow.CLEAR_S - 0.011)
		LordShow.planted_slow = false
	_ok("TOLD", "a quick blow is told by the body: it stands clear %.1f s before it strikes" % LordShow.CLEAR_S, short.is_empty(), "%d strokes; %s" % [rows.size(), short])
	_ok("TOLD", "planted: spread over its time, most are not", was > rows.size() / 4, "%d of %d" % [was, rows.size()])
	var quicker := _stands_clear("boss_thorn_queen", "rear2", 1.0, least - 0.1)
	_ok("TOLD", "planted: a tenth of a second less than that and it is not", quicker < LordShow.CLEAR_S - 0.011, "%.2f s" % quicker)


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


## As creature_body.gdshaderinc reads INSTANCE_CUSTOM: [clip, last, blend, coat].
func _read(c: Color) -> Array:
	var code := int(c.a + 0.5)
	var over := int(c.b * 0.5 + 0.0005)
	return [(code & 15) + 16 * (over & 1), ((code >> 4) & 15) + 16 * ((over >> 1) & 1), c.b - 2.0 * float(over), code >> 8, over >> 2]


func _rows() -> void:
	var bad := 0
	var old := 0
	for clip in CreatureLibrary.MAX_CLIPS:
		for last in CreatureLibrary.MAX_CLIPS:
			for fade: float in [0.0, 0.31, 1.0]:
				var p := CreatureCrowd.Play.new()
				p.clip = clip
				p.last = last
				p.fade = fade
				p.blood = float((clip + last) % 8) / 7.0
				var got := _read(CreatureCrowd.row(p, 3))
				bad += int(got[0] != clip or got[1] != last or absf(float(got[2]) - smoothstep(0.0, 1.0, fade)) > 0.001 or got[3] != 3 or got[4] != (clip + last) % 8)
				var was := _read(Color(0.0, 0.0, smoothstep(0.0, 1.0, fade), float(clip + 16 * last + 256 * 3)))
				old += int(was[0] != clip or was[1] != last or was[3] != 3)
	_ok("ROW", "every clip of %d is read back as it was given, with its blend, its coat and the blood on it" % CreatureLibrary.MAX_CLIPS, bad == 0 and old > 500, "%d wrong; planted, as it was: %d" % [bad, old])


class Level extends Node3D:
	var region: Variant = null
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0
	func is_walkable(_p: Vector3) -> bool:
		return true


## The way he steps goes by where he goes, not by where he looks.
## A clip more must not make a lord taller, or his halls are too low for him overnight: what he does of himself counts, what his
## hall calls for stands beside it (needs.shown).
func _measure_of_all() -> void:
	const OWN := ["stand", "walk", "run", "guard", "guard_walk", "guard_side", "rest", "idle", "notice", "signature", "rear", "strike", "rear2", "strike2", "blow", "feint", "gaze", "breath", "mend", "hurt", "reel", "dead", "fly"]
	var wrong := PackedStringArray()
	var n := 0
	for f in DirAccess.get_files_at(DataRoot.path("creatures")):
		if not f.begins_with("boss_") or f.get_extension() != "json":
			continue
		var sp := CreatureLibrary.spec_of(f.get_basename())
		if not sp.has("needs"):
			continue
		n += 1
		var shown := (sp["needs"] as Dictionary).get("shown", {}) as Dictionary
		for c: String in (sp["clips"] as Dictionary):
			if not OWN.has(c) and not c.ends_with("_c") and not shown.has(c):
				wrong.append("%s: %s" % [f, c])
		var tallest := 0.0
		for v: float in ((sp["needs"] as Dictionary).get("tall", {}) as Dictionary).values():
			tallest = maxf(tallest, v)
		if tallest > float((sp["needs"] as Dictionary)["high"]) + 0.011:
			wrong.append("%s: a blow of his own is taller (%.2f) than he is said to be" % [f, tallest])
		for c: String in shown:
			if OWN.has(c):
				wrong.append("%s: %s twice" % [f, c])
	_ok("EVENT", "a clip his hall calls for never counts into how tall he is", n >= 20 and wrong.is_empty() and is_equal_approx(float(CreatureLibrary.spec_of("boss_pillar_troll")["needs"]["high"]), 3.79)
		and is_equal_approx(float(CreatureLibrary.spec_of("boss_roost_dragon")["needs"]["high"]), 17.58), "%d lords %s" % [n, wrong])


## The dragon's fire comes out of its mouth, ends at the stone that stands in it, gives light while it blows and is out after.
func _breathes() -> void:
	const FIRE := preload("res://creatures/lord_fire.gd")
	var sp := CreatureLibrary.spec_of("boss_roost_dragon")
	var f := FIRE.new()
	root.add_child(f)
	f.build(sp)
	var low := INF
	var high := -INF
	var ahead := INF
	var mouths: PackedVector3Array = FIRE.mouths_of(sp)
	for m: Vector3 in mouths.slice(3, 19):                      # its head comes down from on high into it, and sinks to the floor after
		low = minf(low, m.y)
		high = maxf(high, m.y)
		ahead = minf(ahead, m.z)
	_ok("FIRE", "it comes out of its mouth, over the floor and before its body", low > 1.0 and high < 5.0 and ahead > 7.0 and mouths[0].y > 8.0 and mouths[23].y > 0.0, "%.2f to %.2f m high, %.2f ahead" % [low, high, ahead])
	var at := Transform3D(Basis(Vector3.UP, 0.7), Vector3(4, 1, -2))
	var stone := func(dir: Vector3, far: float) -> float: return 6.0 if absf(angle_difference(atan2(dir.x, dir.z), 0.7)) < 0.12 else far
	var lit := func() -> float:
		var s := 0.0
		for l: OmniLight3D in f.find_children("*", "OmniLight3D", true, false):
			s += l.light_energy if l.visible else 0.0
		return s
	f.blow(at, {"from": 10.0, "s": 2.5}, 11.2, stone)
	var bright := float(lit.call())
	_ok("FIRE", "what stands in it holds it off, on both sides of it it goes on", f.rays.size() == 24 and is_equal_approx(f.rays[11], 6.0) and is_equal_approx(f.rays[0], 14.0) and is_equal_approx(f.rays[23], 14.0) and f.global_position.is_equal_approx(at.origin), str(f.rays))
	f.blow(at, {}, 11.4, stone)
	f.blow(at, {}, 12.3, stone)
	var embers := float(lit.call())
	var still := f.visible
	f.blow(at, {}, 15.3, stone)
	var floor_hot := f.visible
	f.blow(at, {}, 15.5, stone)
	_ok("FIRE", "it lights the hall; broken off it leaves the floor glowing for four seconds, and then it is out", bright > 4.0 and still and embers < 2.0 and embers > 0.0 and floor_hot and not f.visible, "%.2f %.2f" % [bright, embers])
	f.free()


func _gives_ground() -> void:
	var w := Level.new()
	root.add_child(w)
	var b := WildBestiary.new()
	root.add_child(b)
	b.setup_wild(w, "l_back", [{"species": "boss_pillar_troll", "pos": Vector3.ZERO, "yaw": 0.0, "leads": false}], Vector3.ZERO, 5, true, MonsterData.new())
	var rec: Dictionary = b.occupants[0]
	rec.awake = true
	var turned := []
	for way: float in [1.0, -1.0]:
		var gone := 0.0
		var last := -1.0
		for i in 30:
			rec.yaw = 0.0
			rec.cell = (rec.cell as Vector3) + Vector3(0, 0, way * 0.04 * 16.0)
			b._sync_visuals(0.03)
			var p := (rec.play as CreatureCrowd.Play).phase
			if i > 10:
				gone += wrapf(p - last, -0.5, 0.5)
			last = p
		turned.append(gone)
	_ok("EVENT", "he goes forward with his steps forward and gives ground with them backward", float(turned[0]) > 0.2 and float(turned[1]) < -0.2 and String(rec.clip) in ["walk", "run"], "%s %s" % [turned, rec.clip])
	w.free()
	b.free()


func _stone_that_stays() -> void:
	var here := Node3D.new()
	root.add_child(here)
	here.position = Vector3(3, 0, 0)
	var stood := LordShow.stand_still(here, "boss_pillar_troll", "to_stone", Vector3(7, 2, -4), 1.0)
	var crowd := here.get_child(0) as CreatureCrowd if here.get_child_count() == 1 else null
	var at := crowd.global_transform if crowd != null else Transform3D()
	_ok("EVENT", "who comes back later finds him in stone where he went to his knees, and nobody who does not end so", stood and at.origin.distance_to(Vector3(7, 2, -4)) < 0.001
		and not LordShow.stand_still(here, "boss_pillar_troll", "charge", Vector3.ZERO, 0.0) and not LordShow.stand_still(here, "bandit", "to_stone", Vector3.ZERO, 0.0) and here.get_child_count() == 1, "%s" % at.origin)
	here.free()


func _events() -> void:
	const TROLL := "boss_pillar_troll"
	var sp := CreatureLibrary.spec_of(TROLL)
	var clips := sp["clips"] as Dictionary
	var missing := ["pillar", "rise", "scrape", "charge", "tear", "stand_c", "walk_c", "run_c", "rear_c", "strike_c", "rear2_c", "strike2_c", "hurt_c", "reel_c", "to_stone"].filter(func(n: String) -> bool: return not clips.has(n))
	_ok("EVENT", "the pillar troll has what his hall asks of him", missing.is_empty() and (sp["coats"] as Dictionary).has("carries"), str(missing))
	# the dragon: what his hall plays, how long (lord_roost.gd counts by it), and what goes on by itself; the breath is drawn in one and let out in the next
	var dragon := CreatureLibrary.spec_of("boss_roost_dragon")
	var wrong := PackedStringArray()
	for row: Array in [["glide", 0.0], ["land", 1.4], ["offer", 0.0], ["breath_in", 1.8], ["breath_out", 2.5], ["open", 0.0], ["up", 1.2], ["lie_down", 8.0]]:
		var c := (dragon["clips"] as Dictionary).get(row[0], {}) as Dictionary
		if c.is_empty() or bool(c.get("once", false)) != (float(row[1]) > 0.0) or (float(row[1]) > 0.0 and not is_equal_approx(float(c["cycle_s"]), float(row[1]))):
			wrong.append(String(row[0]))
	var bare_m := LordShow.blow_height(sp, "", false, 1.0)
	_ok("EVENT", "a pillar he may take up makes no hall too low for him before he has it; with it he does not raise it through a roof",
		bare_m < 2.8 and LordShow.blow_height(sp, "heavy", false, 1.0, true) > 5.0 and float(sp["needs"]["high"]) < 4.0 and float(sp["needs"]["shown"]["pillar"]) > 4.5
		and LordShow.under_roof(sp, "", false, 1.0, 3.0) == "" and LordShow.under_roof(sp, "", false, 1.0, 4.0, true) == "sweep", "%s" % sp["needs"])
	_ok("EVENT", "the dragon has what his hall asks of him, as long as it asks", wrong.is_empty(), str(wrong))
	_ok("EVENT", "his fire is drawn up in one and goes out in the next, and he may lie down dead", dragon.get("draws", []) == ["breath_in"] and dragon.get("cools", []) == ["breath_out"] and not (dragon.get("hot", []) as Array).has("breath_in")
		and LordShow.event(dragon, {"alive": false, "show": {"clip": "lie_down", "from": 0.0, "s": 8.0}}, 4.0) == ["lie_down", 0.5] and LordShow.event(dragon, {"alive": false, "show": {"clip": "up"}}, 4.0).is_empty())
	var w := Level.new()
	get_root().add_child(w)
	var b := WildBestiary.new()
	get_root().add_child(b)
	b.setup_wild(w, "l_troll", [{"species": TROLL, "pos": Vector3(0, 0, 0), "yaw": 0.0, "leads": false}], Vector3.ZERO, 5, true, MonsterData.new())
	if b.occupants.is_empty():
		_ok("EVENT", "he stands in a bestiary", false)
		return
	var rec: Dictionary = b.occupants[0]
	rec.awake = true
	var coats := (sp["coats"] as Dictionary).keys()
	var see := func(secs: float) -> Array:
		b.sim_time += secs
		b._sync_visuals(0.05)
		var p := rec.play as CreatureCrowd.Play
		return [String(rec.clip), p.phase]
	var plain: Array = see.call(0.0)
	rec["show"] = {"clip": "pillar"}
	var stone: Array = see.call(0.0)
	rec["show"] = {"clip": "rise", "from": b.sim_time, "s": 2.0}
	var half: Array = see.call(1.0)
	rec.reel_t = 1.0
	var still: Array = see.call(3.0)
	rec.reel_t = 0.0
	_ok("EVENT", "he stands as a pillar, gets up once over the time he is given and holds the end, whatever staggers him",
		plain[0] != "pillar" and stone[0] == "pillar" and half[0] == "rise" and absf(float(half[1]) - 0.5) < 0.01 and still[0] == "rise" and is_equal_approx(float(still[1]), 1.0), "%s %s %s %s" % [plain, stone, half, still])
	rec["show"] = {"clip": "tear", "from": b.sim_time, "s": 1.6}
	see.call(0.3)
	var before := LordShow.has_it(sp, rec, "tear", 0.2)
	var after := LordShow.has_it(sp, rec, "tear", 0.6)
	rec.erase("show")
	rec["in_hand"] = "pillar"
	var stands: Array = see.call(0.1)
	rec["tell"] = "club"
	rec.hold_t = 0.6
	var up: Array = see.call(0.05)
	rec.hold_t = 0.05
	var hits: Array = see.call(0.05)
	rec["tell"] = "sweep"
	var low: Array = see.call(0.05)
	rec.hold_t = 0.0
	rec.attack_t = -1.0
	_ok("EVENT", "the pillar comes into his hands as it breaks, and he stands and strikes with it", not before and after and stands[0] == "stand_c" and up[0] == "rear_c" and hits[0] == "strike_c" and low[0] == "strike2_c", "%s %s %s %s" % [stands[0], up[0], hits[0], low[0]])
	rec.erase("in_hand")
	var bare: Array = see.call(0.1)
	rec.alive = false
	rec["show"] = {"clip": "charge", "from": b.sim_time}
	var dead: Array = see.call(0.1)
	rec["show"] = {"clip": "to_stone", "from": b.sim_time, "s": 3.0}
	var kneels: Array = see.call(9.0)
	_ok("EVENT", "without it he is as he was; killed in his run he falls; his own end is shown and stays", not String(bare[0]).ends_with("_c") and dead[0] == "dead" and kneels[0] == "to_stone" and is_equal_approx(float(kneels[1]), 1.0) and coats.find("carries") > 0, "%s %s %s" % [bare[0], dead[0], kneels])
	b.free()
	w.free()


## His own thing is drawn on him by his own file, so nothing else hangs a second one beside him (the fight of 29 December: a tusk in the
## air); and a great body that has bled all it has still looks like itself, while a wolf is red.
func _own_piece_and_blood() -> void:
	var twice: Array = []
	var n := 0
	for f: String in DirAccess.get_files_at(DataRoot.dir().path_join("creatures")):
		var id := f.get_basename()
		var sp := CreatureLibrary.spec_of(id) if f.begins_with("boss_") else {}
		if not LordShow.is_lord(sp):
			continue
		n += 1
		if String(SiteTrophy.body_row(id).get("piece", "")) == "":
			twice.append(id)
	_ok("PIECE", "each of the %d lords says that his body draws his own thing" % n, n >= 21 and twice.is_empty(), "not said by %s" % [twice])
	var troll := CreatureLibrary.spec_of("boss_pillar_troll")
	var wolf := CreatureLibrary.spec_of("wolf")
	var steps := {}
	for i in 11:
		steps[int(LordShow.blood_on(troll, i / 10.0) * 7.0 + 0.5)] = true
	_ok("BLOOD", "the troll grows bloodier in steps and never red all over; the wolf does", LordShow.blood_on(troll, 1.0) <= 0.45 and steps.size() >= 4 and LordShow.blood_on(wolf, 1.0) == 1.0, "%.2f, %d steps" % [LordShow.blood_on(troll, 1.0), steps.size()])


## A blow opens the body where the blade met it, in whatever pose it was, and the wound rides on that limb; what he carries does not bleed.
const LordWounds := preload("res://creatures/lord_wounds.gd")

func _wounds() -> void:
	var lost: Array = []
	var off: Array = []
	var on_line := 0
	var n := 0
	for f: String in DirAccess.get_files_at(DataRoot.dir().path_join("creatures")):
		var id := f.get_basename()
		if not f.begins_with("boss_") or not LordShow.is_lord(CreatureLibrary.spec_of(id)):
			continue
		var model := CreatureLibrary.get_model(id, [])
		var tall := float(CreatureLibrary.spec_of(id)["stature"]["height"])
		var body := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 1.2), Vector3(3, 1, -2))
		for clip: String in ["stand", "strike", "hurt"]:
			var c := model.clip_index(clip)
			if c < 0:
				continue
			for k in 6:
				var dir := (body.basis * Vector3(sin(k * TAU / 6.0), 0.0, cos(k * TAU / 6.0))).normalized()
				var at := body * Vector3(0.0, minf(1.3, tall * 0.55), 0.0) - dir * 1.0
				var hit := LordWounds.find(model, body, c, 0.5, at, dir)
				n += 1
				if hit.is_empty():
					lost.append("%s %s %d" % [id, clip, k])
					continue
				var there := body * (LordWounds.bone(model, int(hit.bone), c, 0.5) * (hit.at as Vector3))
				on_line += int((there - at).cross(dir).length() < 0.02)
				if (there - at).length() > tall * 2.2:
					off.append("%s %s %d" % [id, clip, k])
	_ok("WOUND", "a blow from any side finds its place on the body (%d blows)" % n, n > 300 and lost.is_empty(), "lost %s" % [lost.slice(0, 6)])
	_ok("WOUND", "and that place is where the blade was, in the pose he had", off.is_empty() and on_line >= n * 0.6, "%s, %d of %d on the line of the blow" % [off.slice(0, 6), on_line, n])
	var troll := CreatureLibrary.get_model("boss_pillar_troll", [])
	var names := CreatureMotion.new(CreatureLibrary.spec_of("boss_pillar_troll")).names
	var rec := {play = CreatureCrowd.Play.new()}
	(rec.play as CreatureCrowd.Play).clip = troll.clip_index("stand_c")
	var on_stone := 0
	for k in 60:
		var way := Vector3(sin(k * 0.7), -0.1, cos(k * 0.7)).normalized()
		LordWounds.cut(rec, troll, Transform3D.IDENTITY, Vector3(0, 0.5 + 0.03 * k, 0) - way, way, Vector3.RIGHT, 0.07, 1.0)
	for c: Dictionary in rec.cuts:
		on_stone += int(names[int(c.bone)] == "drum")
	_ok("WOUND", "sixty blows are six wounds, none on the pillar in his hand", (rec.cuts as Array).size() == LordWounds.MOST and on_stone == 0 and names.has("drum"), "%d, %d on stone" % [(rec.cuts as Array).size(), on_stone])
	var node := MeshInstance3D.new()
	var shown := LordWounds.show_on(node, rec, 9.0)
	var first: Variant = node.get_instance_shader_parameter(&"wound0")
	LordWounds.show_on(node, {}, 9.0)
	_ok("WOUND", "they are told to what draws him, and the next one who is drawn there is whole; with wounds he has no pattern", shown == 6 and first is Vector4 and (first as Vector4).w > 0.1
		and node.get_instance_shader_parameter(&"wound5") == Vector4.ZERO and LordShow.blood_on(CreatureLibrary.spec_of("boss_pillar_troll"), 1.0, 3) == 0.0)
	node.free()
