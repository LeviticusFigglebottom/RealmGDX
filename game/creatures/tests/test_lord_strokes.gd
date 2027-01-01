extends SceneTree
## Bosses in a borrowed body (no lord's file of their own): is a blow that may be parried told from one that may not?
##   LS1 the clip follows the stroke, in any swing (planted: by turns, as it was)
##   LS2 PARRY and NO PARRY are told apart by the outline alone, 8 m off, from the front, at once: from a third of a second into the
##       wind-up on, and at its end; PARRY stands higher (planted: by turns they are often the very same picture)
##   LS3 one of the people too: over the head or from a side, and a false stroke turns him from the one into the other
##   LS5 the one language of all the foes: what may be parried never comes low and wide, and what may not always does. The lords with
##       bodies of their own, stroke by stroke (planted: one stroke shown as its opposite, one shown as the plain blow)
##   LS6 the same of every ordinary foe's two blows, which a guard and a parry always hold (planted: a lord's low blow among them)
##   LS7 the same of every blow of the valley's fighters (planted: the rules of Gorm's two blows swapped)
##   LS4 how often each is met (a table, nothing to pass)
## Run: godot --headless --path game --script res://creatures/tests/test_lord_strokes.gd

const Bodies := preload("res://creatures/tests/test_lord_bodies.gd")
const HEADS := {"blight_source": 1, "day_keeper": 1, "gaoler": 1, "sapper_captain": 1, "singing_drake": 1, "smuggler_queen": 1, "vault_warden": 1}
const READS := {"heavy": ["heavy", false], "sweep": ["sweep", true], "plain": ["", false]}      # tell, whether it breaks a guard
const SAME := 0.10                       # less than that of either's picture apart is one picture (test_lord_bodies EARLY)
const WIND_S := 1.2

var _pass := 0
var _fail := 0
var _b: Object = null
var _small := 1.0                        # how much smaller this body is drawn, the same in all its pictures


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s%s" % ["PASS" if good else "FAIL", what, "  (%s)" % more if more != "" else ""])
	_pass += int(good)
	_fail += int(not good)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_b = Bodies.new()
	var who := {}                        # species -> bosses
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		if HEADS.has(String(b.id)):
			for sp: String in b.get("bodies", []):
				who[sp] = (who.get(sp, []) as Array) + [String(b.id)]
	_ok("LS0 the seven are there", who.size() >= 10, str(who.keys()))
	for planted: bool in [true, false]:
		LordShow.planted_turns = planted
		for sp: String in who:
			_creature(sp, who[sp], planted)
	LordShow.planted_turns = false
	_people(who.keys().filter(func(s: String) -> bool: return PersonFoe.has(s)))
	_language()
	_met()
	print("SUMMARY %d passed, %d failed" % [_pass, _fail])
	_b.free()
	quit(0 if _fail == 0 else 1)


## What is drawn of `sp` in the wind-up of `read`, his `swing`th: [[clip, basis] after 0.35 s, the same at its end, the stroke's clip].
func _drawn(b: WildBestiary, read: String, swing: int) -> Array:
	var rec: Dictionary = b.occupants[0]
	rec["tell"] = READS[read][0]
	rec["guard_break_blow"] = READS[read][1]
	rec.swing_n = swing
	rec.windup_s = WIND_S
	rec.erase("turned")
	rec.attack_t = -1.0
	var out: Array = []
	var t := 0.0
	while t < WIND_S - 0.01:
		rec.hold_t = WIND_S - t
		b._sync_visuals(0.05)
		t += 0.05
		if out.is_empty() and t >= 0.35 or t >= WIND_S - 0.25 and out.size() == 1:
			out.append([String(rec.clip), rec.get("told_at", Basis.IDENTITY) if String(rec.get("told_by", "")) != "" else Basis.IDENTITY, (rec.play as CreatureCrowd.Play).phase])
	out.append(String(rec.clip))
	rec.hold_t = 0.0
	return out


func _picture(arr: Array, m: CreatureMotion, d: Array) -> PackedByteArray:
	var at := arr.duplicate()
	m.begin()
	m.add(m.clips[String(d[0])], float(d[2]))
	m.solve()
	# the body as it is turned and leant, by hand: the outline's own function poses a clip only
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var nv := PackedVector3Array()
	nv.resize(vs.size())
	var all := 0.0
	for i in vs.size():
		all = maxf(all, (m.xf[bi[i * 4]] * vs[i]).y)
	_small = minf(_small, 3.5 / maxf(all, 3.5))      # a drake of ten metres does not go into the picture: all of it smaller
	for i in vs.size():
		nv[i] = m.xf[bi[i * 4]].affine_inverse() * (((d[1] as Basis) * (m.xf[bi[i * 4]] * vs[i])) * _small)
	at[Mesh.ARRAY_VERTEX] = nv
	return _b._black(at, m, String(d[0]), float(d[2]))


func _top(p: PackedByteArray) -> int:
	return p.find(1) / int(Bodies.WIDE)


func _creature(sp: String, heads: Array, planted: bool) -> void:
	var w := Bodies.Level.new()
	get_root().add_child(w)
	var b := WildBestiary.new()
	get_root().add_child(b)
	b.setup_wild(w, "l_" + sp, [{"species": sp, "pos": Vector3.ZERO, "yaw": 0.0, "leads": false}], Vector3.ZERO, 5, true, MonsterData.new())
	if b.occupants.is_empty():
		_ok("LS1 %s stands in a bestiary" % sp, false)
		b.free()
		w.free()
		return
	var rec: Dictionary = b.occupants[0]
	rec.awake = true
	rec.yaw = 0.0
	rec.drawn_yaw = 0.0
	var spec := CreatureLibrary.spec_of(String(rec.figure))
	var m := CreatureMotion.new(spec)
	var arr: Array = CreatureMesh.new(spec).arrays({})
	_small = 1.0
	for c: String in ["rear", "rear2"]:
		_picture(arr, m, [c, Basis.IDENTITY, 1.0])
	var clips := {}
	var at_once := 1.0
	var at_end := 1.0
	var higher := true
	for s in [1, 2, 3, 4]:
		var got := {}
		for read: String in READS:
			got[read] = _drawn(b, read, s)
			clips[read] = (clips.get(read, []) as Array) + ["%s/%s" % [got[read][1][0], got[read][2]]]
	for s in [1, 2]:                     # any PARRY against any NO PARRY: he sees one and has to know which it is
		for s2 in [1, 2]:
			var up := _drawn(b, "heavy", s)
			var low := _drawn(b, "sweep", s2)
			var u0 := _picture(arr, m, up[0])
			var l0 := _picture(arr, m, low[0])
			var u1 := _picture(arr, m, up[1])
			var l1 := _picture(arr, m, low[1])
			at_once = minf(at_once, float(_b._apart(u0, l0)))
			at_end = minf(at_end, float(_b._apart(u1, l1)))
			higher = higher and _top(u1) < _top(l1)
	var one: bool = (clips.heavy as Array).all(func(c: String) -> bool: return c == clips.heavy[0]) and (clips.sweep as Array).all(func(c: String) -> bool: return c == clips.sweep[0]) and clips.heavy[0] != clips.sweep[0]
	var row := "%s (%s): PARRY %s, NO PARRY %s, plain %s; apart at once %.2f, at its end %.2f; PARRY the higher: %s" % [sp, ", ".join(PackedStringArray(heads)), clips.heavy, clips.sweep, clips.plain, at_once, at_end, higher]
	if planted:
		print("BEFORE " + row)
		_ok("LS1 planted: by turns %s's clip says nothing" % sp, not one and at_end < SAME, "%.2f" % at_end)
	else:
		print("AFTER  " + row)
		_ok("LS1 %s: the clip follows the stroke" % sp, one and not clips.sweep[0] in clips.plain, str(clips))
		_ok("LS2 %s: told apart by the outline, at once and at its end" % sp, at_once >= SAME and at_end >= 2.0 * SAME and higher, "%.2f, %.2f, higher %s" % [at_once, at_end, higher])
	b.free()
	w.free()


func _people(list: Array) -> void:
	FigureModel.enabled = true
	if not FigureModel.usable():
		_ok("LS3 the sculptor is here", false)
		return
	PersonFoe._style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	PersonFoe._warm = CrowdRigFactory.new(false)
	var world := Node3D.new()
	get_root().add_child(world)
	for sp: String in list:
		var p := PersonFoe.make(world, sp, String((PersonFoe.rows()[sp] as Dictionary).keys()[0]), 3, 11)
		p._got[0] = PersonFoe._describe(p.row, int(p._got[1]))
		p._raise()
		var hand := {}
		for read: String in ["heavy", "sweep"]:
			for s in [1, 2]:
				for i in 12:
					p.show(Transform3D.IDENTITY, LordShow.told_by_person(read, "rear_2h"), i / 11.0, 0.58, 0.05, 0.0, s + (0 if read == "heavy" else 10), Vector3.ZERO, 5.0)
				var h := (p.rig.bones[&"hand_r"] as Node3D).global_position
				hand["%s%d" % [read, s]] = h
		# a false one: up over the head, and round to the side in the same swing
		for i in 12:
			p.show(Transform3D.IDENTITY, LordShow.told_by_person("heavy" if i < 6 else "sweep", "rear"), i / 11.0, 0.58, 0.05, 0.0, 41, Vector3.ZERO, 5.0)
		var end := (p.rig.bones[&"hand_r"] as Node3D).global_position
		var least := minf(hand.heavy1.y, hand.heavy2.y) - maxf(hand.sweep1.y, hand.sweep2.y)
		_ok("LS3 %s: over the head or from a side" % sp, least > 0.2, "the hand %.2f m higher at the least; %s" % [least, hand])
		_ok("LS3 %s: a false one turns" % sp, end.y < minf(hand.heavy1.y, hand.heavy2.y) - 0.2, "%.2f" % end.y)
		p.free_all()
	world.free()


## "above", "low and wide" or "neither": the shape of `clip` at `phase`, measured as test_lord_bodies does for its lords.
func _shape(arr: Array, m: CreatureMotion, clip: String, phase: float, up: String) -> String:
	var stand: Dictionary = _b._outline(arr, m, "stand", 0.0)
	var o: Dictionary = _b._outline(arr, m, clip, phase)
	if _b._parry(o, stand):
		return "above"
	return "low and wide" if _b._no_parry(o, stand, _b._outline(arr, m, up, 1.0)) else "neither"


func _language() -> void:
	var odd := PackedStringArray()
	var strokes := 0
	var caught := [false, false]
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		var id := String(b.get("body", ""))
		if not CreatureLibrary.has(id) or not LordShow.is_lord(CreatureLibrary.spec_of(id)):
			continue
		var spec := CreatureLibrary.spec_of(id)
		var m := CreatureMotion.new(spec)
		var arr: Array = CreatureMesh.new(spec).arrays({})
		var rows := {"heavy": "parry", "sweep": "dodge"}
		for named: Dictionary in [b.get("strokes", {}), (b.get("hall", {}) as Dictionary).get("strokes", {})]:
			for st: String in named:
				rows[st] = String((named[st] as Dictionary).get("read", "")) + (" as " + String(named[st].shown) if (named[st] as Dictionary).has("shown") else "")
		var out := PackedStringArray()
		for st: String in rows:
			var as_ := String(rows[st]).get_slice(" as ", 1) if String(rows[st]).contains(" as ") else st
			var c: Array = LordShow.stroke(spec, as_, 0.0, "rear", 1.0, 0.2, 1.4, 0.2)
			var sh := _shape(arr, m, String(c[0]), float(c[1]), "rear")
			var wrong := _wrong(String(rows[st]), sh)
			strokes += 1
			if wrong:
				odd.append("%s %s (%s, %s)" % [b.id, st, rows[st], sh])
			elif st == "sweep":                       # planted: NO PARRY drawn as the heavy blow, and as the plain one
				caught[0] = bool(caught[0]) or _wrong("dodge", _shape(arr, m, String(LordShow.stroke(spec, "heavy", 0.0, "rear", 1.0, 0.2, 1.4, 0.2)[0]), 1.0, "rear"))
				var pl: Array = LordShow.stroke(spec, "", 0.0, "rear", 1.0, 0.2, 1.4, 0.2)
				caught[1] = bool(caught[1]) or _wrong("dodge", _shape(arr, m, String(pl[0]), float(pl[1]), "rear"))
			out.append("%s (%s) %s %s%s" % [st, rows[st], c[0], sh, " WRONG WAY" if wrong else ""])
		print("COUNT lord %s: %s" % [b.id, "; ".join(out)])
	_ok("LS5 the lords: each stroke's picture says its rule", odd.is_empty() and strokes > 40, "%d strokes; not so: %s" % [strokes, ", ".join(odd)])
	_ok("LS5 planted: NO PARRY drawn from above, and as the plain blow, are both seen", bool(caught[0]) and bool(caught[1]), str(caught))
	var low := PackedStringArray()
	var n := 0
	for id: String in CreatureSpec.species_ids():
		var spec := CreatureLibrary.spec_of(id)
		var clips := spec.get("clips", {}) as Dictionary
		if LordShow.is_lord(spec) or not clips.has("rear") or not clips.has("stand"):
			continue
		n += 1
		var m := CreatureMotion.new(spec)
		var arr: Array = CreatureMesh.new(spec).arrays({})
		var up := LordShow.high_of(id, spec) if clips.has("rear2") else "rear"
		for c: String in ["rear", "rear2"]:
			if clips.has(c) and _shape(arr, m, c, 1.0, up) == "low and wide":
				low.append("%s %s" % [id, c])
	_ok("LS6 ordinary foes: no blow that may be parried comes low and wide", low.is_empty() and n > 90, "%d bodies; not so: %s" % [n, ", ".join(low)])
	var lord := CreatureLibrary.spec_of("boss_thorn_queen")
	_ok("LS6 planted: a lord's low blow among them is seen", _shape(CreatureMesh.new(lord).arrays({}), CreatureMotion.new(lord), "rear2", 1.0, "rear") == "low and wide")
	_fighters()


## Whether the picture `sh` denies the rule. A named stroke that is hidden from ("hide", "look away") has a picture of its own.
static func _wrong(rule: String, sh: String) -> bool:
	if rule.begins_with("parry"):
		return sh != "above"
	return rule.begins_with("dodge") and sh != "low and wide"


const ABOVE := ["overhead", "slant"]
const LOW := ["under", "low"]

## The valley's fighters strike with the hero's own clips: the direction is the picture (test_windup_pose_face holds each to its look).
static func _fighter_odd(e: Dictionary, ce: ValleyCombatEncounters) -> PackedStringArray:
	var out := PackedStringArray()
	for a: Dictionary in e.get("attacks", []):
		if bool(a.get("projectile", false)):
			continue
		var breaks := bool(a.get("guard_break", false))
		var dir := String(ce._attack_spec({"attack_id": a.id, "windup_sec": a.windup_s, "active_sec": a.active_s, "recover_sec": a.recover_s, "attack_damage": 1.0, "attack_poise": 1.0, "guard_break": breaks}).dir)
		if breaks != (dir in LOW) or not breaks and String(a.get("arc", "")) == "wide" and not dir in ABOVE:
			out.append("%s %s (%s, %s)" % [e.id, a.id, "no parry" if breaks else "parry", dir])
	return out


func _fighters() -> void:
	var ce := ValleyCombatEncounters.new()
	var odd := PackedStringArray()
	var n := 0
	var gorm := {}
	for e: Dictionary in CombatData.file("ai/combat_enemies.json").get("enemies", []):
		if e.get("attacks") is Array:
			n += (e.attacks as Array).size()
			odd.append_array(_fighter_odd(e, ce))
			if String(e.id) == "bandit_cleaver":
				gorm = e.duplicate(true)
	_ok("LS7 the valley's fighters: each blow's picture says its rule", odd.is_empty() and n >= 10, "%d blows; not so: %s" % [n, ", ".join(odd)])
	for a: Dictionary in gorm.get("attacks", []):
		a["guard_break"] = not bool(a.get("guard_break", false))
	_ok("LS7 planted: the rules of Gorm's two blows swapped, both are seen", _fighter_odd(gorm, ce).size() == 2)
	ce.free()


func _met() -> void:
	for country: int in [RegionSwitch.NEW_JOURNEYS, RegionSwitch.QUARTERED]:
		var n := {}
		var as_who := {}
		var mouths := 0
		for s in range(1, 13):
			var plan := RegionDesign.make_plan(s, [], 0, {})
			plan["country_rev"] = country
			var all: Dictionary = SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({})).plans_by_site_id
			for sid: String in all:
				mouths += 1
				var site: Dictionary = all[sid]
				var id := String(DbBossBook.pick(site).get("id", "nobody"))
				n[id] = int(n.get(id, 0)) + 1
				if HEADS.has(id):
					var k := "%s as %s in %s" % [id, String(DbBossBook.boss_pack(site).get("species", "")), String(site.get("kind", ""))]
					as_who[k] = int(as_who.get(k, 0)) + 1
		print("MET twelve worlds of country %d, %d mouths: %s" % [country, mouths, n])
		print("MET the seven: %s" % as_who)
