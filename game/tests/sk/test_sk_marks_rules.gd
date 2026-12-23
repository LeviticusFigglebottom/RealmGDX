extends SceneTree
## Cloud SK magic, marks on the body, without a valley (docs/cloud/sk/reach/magic_marks.md): the count, the wearing off, the
## water, the saved form, the sculptor's part, and what a hand's mesh tells the shader. The numbers are the data's own
## (data/magic/body_marks.json); SK_MARKS_FAULT=<path>[=<json>] takes one out or sets it, to see its gate fail.
##   KR1  a handful of casts leaves nothing; the day's measure holds; enough days bring the first step (planted: no measure)
##   KR2  soot goes back when no fire is cast; scars never do (planted: read before the days are over)
##   KR3  water takes the soot down to a dozen fires short of the first step, and leaves rot and scars
##   KR4  rot takes the light away and hides it
##   KR5  the count saved and loaded is the same; a save from before has its deeds and nothing worn off; two slots apart
##   KR6  scars and girth go into the description beside the creator's own marks, and again without adding up
##   KR7  a bare hand's faces say where they lie, wrist to tips; a glove's and a gauntlet's say nothing
##   KR8  both shaders that draw a hand take the marks, and no more than one shared material is made
## Run: godot --headless --path game --script res://tests/sk/test_sk_marks_rules.gd

const DAY := 1440

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


static func plant() -> void:
	for f: String in OS.get_environment("SK_MARKS_FAULT").split(";", false):
		var kv := f.split("=", true, 1)
		var parts := kv[0].split(".")
		var d: Dictionary = BodyMarks.rules()
		for i in parts.size() - 1:
			d = d.get(parts[i], {})
		if kv.size() > 1:
			d[parts[-1]] = JSON.parse_string(kv[1])
		else:
			d.erase(parts[-1])
		print("planted fault: ", f)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _law() -> M9CasterLawMorph:
	var l := M9CasterLawMorph.new()
	l.register_slot(0)
	l.register_slot(1)
	return l


## `n` a day from day `from` on, until the mark shows `step`; the days it took.
static func _until(l: M9CasterLawMorph, mark: String, step: int, n: int, from := 0) -> int:
	var deed := String(BodyMarks.rule(mark)["deed"])
	for d in range(from, from + 400):
		for i in n:
			BodyMarks.count(l, 0, deed, 1, d * DAY + i)
		if BodyMarks.step_of(l, 0, mark) >= step:
			return d - from + 1
	return -1


func _run() -> void:
	plant()
	var l := _law()
	for i in 6:
		BodyMarks.count(l, 0, "fire_spells_cast", 1, i)
	var first := BodyMarks.step_of(l, 0, "soot")
	var lots := _law()
	for i in 400:
		BodyMarks.count(lots, 0, "fire_spells_cast", 1, i)
	var in_a_day := BodyMarks.amount(lots, 0, "soot")
	var days: Array = []
	for m: String in ["soot", "frost", "rot", "glow", "scars", "bulk"]:
		days.append(_until(_law(), m, 1, 60))
	var was: int = BodyMarks.rule("soot")["per_day"]
	BodyMarks.rule("soot")["per_day"] = 1000
	var planted := _until(_law(), "soot", 1, 60)
	BodyMarks.rule("soot")["per_day"] = was
	var by_bridge := _law()
	by_bridge.record_deed(0, "fire_spells_cast", 1)
	BodyMarks.count(by_bridge, 0, "fire_spells_cast", 1, 5, true)
	_gate("KR1", int(by_bridge.get_deeds(0)["fire_spells_cast"]) == 1 and BodyMarks.amount(by_bridge, 0, "soot") == 1 and first == 0 and in_a_day == was and int(lots.get_deeds(0)["fire_spells_cast"]) == 400 and days.min() >= 2 and days.max() <= 4 and planted == 1,
		"six fires leave no mark, four hundred in one day count as a day's, the first step takes days",
		"day's %d, days to the first step %s, planted %d" % [in_a_day, days, planted])

	l = _law()
	var d1 := _until(l, "soot", 1, 60)
	_until(l, "scars", 1, 2)
	var tick := d1 * DAY
	var rest := int(BodyMarks.rule("soot")["fade"]["rest_days"])
	BodyMarks.settle(l, 0, tick + rest * DAY - DAY / 2)
	var kept := BodyMarks.step_of(l, 0, "soot")
	var had := BodyMarks.amount(l, 0, "soot")
	BodyMarks.settle(l, 0, tick + (rest + 2) * DAY)
	var gone := BodyMarks.step_of(l, 0, "soot")
	var left := BodyMarks.amount(l, 0, "soot")
	BodyMarks.settle(l, 0, tick + (rest + 2) * DAY)
	var again := BodyMarks.amount(l, 0, "soot")
	BodyMarks.settle(l, 0, tick + 300 * DAY)
	_gate("KR2", kept == 1 and gone == 0 and left < had and again == left and BodyMarks.amount(l, 0, "soot") == 0 and BodyMarks.step_of(l, 0, "scars") == 1
		and int(l.get_deeds(0)["fire_spells_cast"]) == d1 * 60, "unused soot wears off after its rest, scars stay, the deeds stay counted",
		"%d -> %d after %d days" % [had, left, rest + 2])

	l = _law()
	for m: String in ["soot", "rot", "scars"]:
		_until(l, m, 2, 60)
	var seen := BodyMarks.wash(l, 0, 50 * DAY)
	var after := [BodyMarks.step_of(l, 0, "soot"), BodyMarks.step_of(l, 0, "rot"), BodyMarks.step_of(l, 0, "scars")]
	var short := int(BodyMarks.rule("soot")["steps"][0]) - BodyMarks.amount(l, 0, "soot")
	_gate("KR3", seen and after == [0, 2, 2] and short == int(BodyMarks.rules()["wash"]["again_after"]) and not BodyMarks.wash(l, 0, 50 * DAY),
		"water takes the soot, not the rot and not the scars; nothing to see the second time", "%s, %d short" % [after, short])

	l = _law()
	_until(l, "glow", 1, 60)
	var lit := BodyMarks.step_of(l, 0, "glow")
	var light := BodyMarks.amount(l, 0, "glow")
	BodyMarks.count(l, 0, "rot_corruptions", 1, 1 * DAY + 70)
	var dimmer := BodyMarks.amount(l, 0, "glow")
	l = _law()
	_until(l, "rot", 1, 60)
	l.record_deed(0, "sanctity_blessings", 60)
	_gate("KR4", lit == 1 and light - dimmer == int(BodyMarks.rules()["spoils"]["rot_corruptions"]["glow"]) and BodyMarks.amount(l, 0, "glow") == 60 and BodyMarks.step_of(l, 0, "glow") == 0,
		"a rot spell eats the light, and a rotted hand shows none", "%d -> %d" % [light, dimmer])

	l = _law()
	_until(l, "soot", 1, 60)
	var file: Variant = JSON.parse_string(JSON.stringify(l.to_dict()))
	var l2 := M9CasterLawMorph.new()
	var ok := l2.from_dict(l.to_dict())
	var old := l.to_dict()
	for s: String in old["slots"]:
		(old["slots"][s] as Dictionary).erase("marks")
	var l3 := M9CasterLawMorph.new()
	var ok3 := l3.from_dict(old)
	_gate("KR5", bool(ok["ok"]) and bool(ok3["ok"]) and file is Dictionary and l2.state_hash() == l.state_hash() and BodyMarks.amount(l2, 0, "soot") == BodyMarks.amount(l, 0, "soot")
		and BodyMarks.amount(l3, 0, "soot") == int(l.get_deeds(0)["fire_spells_cast"]) and BodyMarks.amount(l2, 1, "soot") == 0 and BodyMarks.step_of(l2, 1, "soot") == 0,
		"saved and loaded the same; an old save shows its deeds; the other slot has none", "%d, old %d" % [BodyMarks.amount(l2, 0, "soot"), BodyMarks.amount(l3, 0, "soot")])

	var a := HeroLook.default_appearance()
	a["marks"] = ["scar_cheek"]
	var bm := BodyMarks.new()
	bm.steps = {"scars": 2, "bulk": 1}
	var rd := bm.into(HeroLook.rig_desc(a))
	var arm0 := float(rd["physique_own"]["arm"])
	rd = bm.into(bm.into(rd))
	var sc := FigureSculpt.new()
	var plan := sc.plan(rd) if FigureSculpt.available() else false
	var face: Array = sc.spec["face"]["marks"] if plan else []
	_gate("KR6", rd["body_marks"]["face"] == ["scar_brow", "scar_lip"] and is_equal_approx(float(rd["physique"]["arm"]), arm0 * 1.04)
		and plan and "scar_cheek" in face and "scar_brow" in face and "scar_lip" in face and bool(sc.spec["wounds"]["chest_scar"]) and not (HeroLook.rig_desc(a).has("body_marks")),
		"two new scars beside the one he was made with, the arm a little thicker, once", "%s, arm %.3f of %.3f, sculptor %s" % [face, rd["physique"]["arm"], arm0, plan])

	var ramp := [Color(0.8, 0.6, 0.5), Color(0.7, 0.5, 0.4), Color(0.5, 0.35, 0.3), Color(0.3, 0.2, 0.15)]
	var reach := {}
	for kind: StringName in [&"skin", &"glove", &"plate"]:
		var arr := HandMesh.build(&"grip", true, 1.0, kind).arrays({"ramp": ramp, "surface": 8.0 if kind == &"skin" else 3.0, "kind": kind})
		var lo := 9.0
		var hi := -1.0
		for uv: Vector2 in (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array):
			lo = minf(lo, uv.x)
			hi = maxf(hi, uv.x)
		reach[kind] = [lo, hi]
	var sleeve := HandMesh.build(&"sleeve", true, 1.0, &"skin").arrays({"ramp": ramp, "surface": 8.0, "kind": &"skin"})
	var up := 1.0
	for uv: Vector2 in (sleeve[Mesh.ARRAY_TEX_UV] as PackedVector2Array):
		up = minf(up, uv.x)
	_gate("KR7", reach[&"skin"][0] > 0.15 and reach[&"skin"][1] > 0.45 and reach[&"skin"][1] < 0.5 and reach[&"glove"] == [0.0, 0.0] and reach[&"plate"] == [0.0, 0.0] and up > 0.0 and up < 0.05,
		"a bare hand's faces run from the wrist to the tips, a glove's say nothing", "%s, sleeve down to %.2f" % [reach, up])

	var takes := 0
	for path: String in ["res://rig/rig_voxel.gdshader", "res://shaders/viewmodel_depth.gdshader"]:
		var code := (load(path) as Shader).code
		takes += 1 if code.contains("instance uniform vec4 body_marks") and code.contains("marked_skin(") and code.contains("skin_light(") else 0
	_gate("KR8", takes == 2 and RigBake.material() == RigBake.material(), "both shaders take the marks")
	print("sk_marks_rules: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 8 else 0)
