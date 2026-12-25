extends SceneTree
## What a person's body has to obey, checked on everybody the game can draw: every hero kit and preset, every body /
## build / height of the creator in every dress, every NPC kit, the named cast, every age and sex in every culture.
##   pairs        left and right limbs the same: bone lengths, joint offsets and mesh bounds within 1 mm (what a kit
##                hangs on one side only is listed in FigureSpec.ONE_SIDED and left out of the comparison)
##   proportions  adults 5.9 to 6.7 heads tall, crotch 45 to 50 % of the height, fingertips at mid-thigh, a hand about
##                three quarters of a face; children 4.5 to 5.6 heads
## godot --headless --path game --script res://rig/figure/tests/test_body_rules.gd

const MM := 0.001
const S := 1.0 / 16.0

var passed := 0
var failed := 0
var worst_pair := 0.0
var hands := {0.25: [], 0.0: [], 0.4: []}     # steps browner than the face -> how bright against it, person by person


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


static func people() -> Array:
	var out: Array = []
	for k: StringName in GearLayers.KITS:
		out.append(["kit %s" % k, GearLayers.hero_desc(k)])
	for p: Dictionary in HeroLook.presets():
		out.append(["preset %s" % p.get("id", p.get("name", "")), HeroLook.rig_desc(p.appearance)])
	for body: String in ["masc", "fem"]:
		for build: String in ["lean", "average", "broad", "heavy"]:
			for height: String in ["short", "average", "tall"]:
				out.append(["hero %s %s %s" % [body, build, height], HeroLook.rig_desc({body = body, build = build, height = height}, HeroLook.DRESSES[out.size() % HeroLook.DRESSES.size()])])
	for k: StringName in (GearLayers.NPC_KITS + GearLayers.CIVIL_KITS):
		for sex: StringName in [&"m", &"f"]:
			out.append(["npc kit %s %s" % [k, sex], NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 71 + out.size(), sex = sex, gear_kit = k, age_band = &"child" if k == &"child" else &"adult"}))])
	for n: String in NamedFaces.keys():
		out.append(["named %s" % n, NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 7 + out.size(), named = StringName(n)}))])
	# by trade, for a trade dresses a person too: rolled sleeves, aprons, robes and cloaks
	for r: StringName in [&"smith", &"baker", &"farmer", &"fisher", &"miner", &"woodcutter", &"hunter", &"merchant", &"priest", &"bard", &"scholar", &"healer"]:
		for sex: StringName in [&"m", &"f"]:
			out.append(["%s %s" % [r, sex], NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 500 + out.size(), role = r, sex = sex, age_band = &"adult", culture = &"hearthfolk"}, {culture = &"hearthfolk"}))])
	# by name: StringNames sort by where they lie in memory, which is another order in another program
	var lands: Array = Array(CultureDress.people_cultures()).map(func(c: StringName) -> String: return String(c))
	lands.sort()
	for land: String in lands:
		var c := StringName(land)
		for ag: StringName in [&"child", &"youth", &"adult", &"elder"]:
			for sex: StringName in [&"m", &"f"]:
				out.append(["%s %s %s" % [c, ag, sex], NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 300 + out.size(), age_band = ag, sex = sex, culture = c}, {culture = c}))])
		# by rank and calling: each people dresses these its own way (FigureGarb)
		var i := 0
		for more: Dictionary in [{role = &"ruler", wealth = &"noble"}, {role = &"priest"}, {role = &"guard"}, {role = &"merchant", wealth = &"wealthy"}, {wealth = &"wealthy"}, {wealth = &"wealthy"}]:
			var sex: StringName = &"m" if (i + lands.find(land)) % 2 == 0 else &"f"
			var p := {person_seed = 300 + out.size(), age_band = &"adult", sex = sex, culture = c}
			p.merge(more)
			out.append(["%s %s %s" % [c, more.get("role", "rich"), sex], NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = c}))])
			i += 1
	return out


func _run() -> void:
	var all := people()
	print("people: ", all.size())
	for e: Array in all:
		_joints(e[0], e[1])
		if FigureSculpt.available():
			_meshes(e[0], e[1])
	# planted: a pale hand on a brown face, and one sleeve of another cloth, are seen
	var brown: Array = [Color("#7e5234"), Color("#5f3b25")]
	check(not same_ramp([Color("#f0cfae"), Color("#dcb08c")], brown), "a planted pale hand is caught")
	check(not alike(Color("#d8d0bc").srgb_to_linear(), Color("#8d9096").srgb_to_linear()), "a planted grey sleeve is caught")
	# hands against faces, over everybody: a powdered face or a painted one is no measure of his own hands, the middle of them all is
	var mid := middle(hands[0.25])
	print("bare hands: the middle one %.2f times as bright as the face (as white gloves %.2f, as brown ones %.2f; %d people)" % [mid, middle(hands[0.0]), middle(hands[0.4]), hands[0.25].size()])
	check(is_equal_approx(HandMesh.weathered, 0.25) and hand_like_face(mid), "the hands are %.2f times as bright as the faces" % mid)
	check(not hand_like_face(middle(hands[0.0])), "planted hands in the face's own paint are caught (white gloves)")
	check(not hand_like_face(middle(hands[0.4])), "planted hands of before 25 December are caught (brown gloves)")
	_trades()
	print("worst left/right difference: %.3f mm" % (worst_pair * 1000.0))
	print("BODY RULES: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


## A trade's pose may not pull an arm off its shoulder: on a slight body 9 cm of roll showed daylight between sleeve and
## yoke (the hoe, trades sheet 2026-12-21).
func _trades() -> void:
	for kind: StringName in [&"hammer", &"quench", &"stoke", &"sweep", &"sit_drink", &"carry", &"hawk", &"pack", &"kneel", &"tend", &"hoe", &"mow", &"drill",
			&"guard", &"talk", &"tally", &"warm_hands", &"crouch_fire", &"lean_rest", &"lean_staff", &"split", &"shoulder"]:
		var worst := 0.0
		for i in 60:
			var p := ResidentPoses.apply({}, kind, i * 0.11)
			for s: StringName in [&"shoulder_r", &"shoulder_l"]:
				worst = maxf(worst, (p.get(s, Vector3.ZERO) as Vector3).length())
		check(worst <= ResidentPoses.SHOULDER_ROLL + 1e-4, "%s: a shoulder rolls %.1f cm off its place" % [kind, worst * 100.0])


## Colours: a bare hand is painted in the face's own skin, and a sleeve is the same cloth on both arms (trades sheet,
## 2026-12-19: hands like white gloves, one grey sleeve and one cream).
func _colours(who: String, f: FigureSculpt) -> void:
	var wear := HandMesh.wear_of(f)
	if wear.kind == &"skin":
		var skin: Array = (f.spec.face.skin as Array).map(func(c: Color) -> Color: return c.srgb_to_linear())
		check(same_ramp(wear.ramp, skin), "%s: bare hands in another skin than the face" % who)
		var fm := FigureModel.new()
		fm.sculpt = f
		var face := maxf(mean_colour(fm.bone_mesh(&"head"), VoxelPalette.Surface.SKIN).g, 1e-4)
		var is_so := HandMesh.weathered
		for t: float in hands:
			HandMesh.weathered = t
			(hands[t] as Array).append(mean_colour(fm.hand_mesh(&"open", false)).g / face)
		HandMesh.weathered = is_so
	else:
		check(f.spec.mats.has(&"glove"), "%s: gloved hands without a glove" % who)
	var m := FigureModel.new()
	m.sculpt = f
	for part: String in ["upper_arm", "lower_arm"]:
		var r := mean_colour(m.bone_mesh(StringName(part + "_r")))
		var l := mean_colour(m.bone_mesh(StringName(part + "_l")))
		check(alike(r, l), "%s: %s right %s, left %s" % [who, part, r, l])


## Browner than the face, for hands are out in the weather, but the same person's.
static func hand_like_face(k: float) -> bool:
	return k > 0.76 and k < 0.84                                 # half way to white gloves (0.89) and to brown ones (0.73)


static func middle(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2] if not b.is_empty() else 0.0


static func same_ramp(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not (a[i] as Color).is_equal_approx(b[i] as Color):
			return false
	return true


static func alike(a: Color, b: Color) -> bool:
	# within a tenth of its own brightness: the weave and the planes fall a little differently on each side
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) < maxf(0.02, 0.12 * maxf(a.r, maxf(a.g, a.b)))


## A mesh's paint, each face by its size.
static func mean_colour(mesh: ArrayMesh, only := -1) -> Color:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var sum := Color(0, 0, 0, 0)
	var area := 0.0
	for i in range(0, idx.size(), 3):
		if only >= 0 and roundi(uv[idx[i]].y) != only:
			continue
		var a := (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length()
		sum += c[idx[i]] * a
		area += a
	return sum / maxf(area, 1e-9)


func _joints(who: String, d: Dictionary) -> void:
	var root: Vector3 = d.root
	var ok := true
	for b: StringName in RigParts.BONES:
		if not String(b).ends_with("_r"):
			continue
		var o := StringName(String(b).trim_suffix("_r") + "_l")
		var a: Vector3 = ((d.joints[b] as Vector3) - root) * S
		var c: Vector3 = ((d.joints[o] as Vector3) - root) * S
		var off := maxf(absf(a.x + c.x), maxf(absf(a.y - c.y), absf(a.z - c.z)))
		worst_pair = maxf(worst_pair, off)
		ok = ok and off < MM
	check(ok, "%s: joints mirror" % who)


func _meshes(who: String, d: Dictionary) -> void:
	var f := FigureSculpt.new()
	if not f.plan(d, true):
		check(false, "%s: not a figure the sculptor draws" % who)
		return
	f.sculpt()
	for pair: Array in [[&"upper_arm_r", &"upper_arm_l"], [&"lower_arm_r", &"lower_arm_l"], [&"hand_r", &"hand_l"], [&"hand_r_open", &"hand_l_open"], [&"hand_r_grip", &"hand_l_grip"],
			[&"upper_leg_r", &"upper_leg_l"], [&"lower_leg_r", &"lower_leg_l"], [&"foot_r", &"foot_l"]]:
		var a: AABB = f.sculptor.call(&"bone_box", FigureOps.bone_index(pair[0]))
		var b: AABB = f.sculptor.call(&"bone_box", FigureOps.bone_index(pair[1]))
		var off := maxf(absf(a.position.x + b.end.x), absf(a.end.x + b.position.x))
		for i in [1, 2]:
			off = maxf(off, maxf(absf(a.position[i] - b.position[i]), absf(a.end[i] - b.end[i])))
		off *= S
		worst_pair = maxf(worst_pair, off)
		check(off < MM, "%s: %s and %s differ by %.1f mm (%s / %s)" % [who, pair[0], pair[1], off * 1000.0, a, b])
	_colours(who, f)
	# proportions, on the sculpted body itself
	var j := f.joints
	var at := func(b: StringName) -> Vector3: return j[FigureOps.bone_index(b)]
	var h := float(d.height) / S
	var head: float = (f.ops.physique.head as float) * (7.25 - (1.3 if f.spec.age == "child" else 1.1))
	var heads := h / head
	var child: bool = f.spec.age == "child"
	check(heads > (4.5 if child else 5.9) and heads < (5.6 if child else 6.7), "%s: %.2f heads tall" % [who, heads])
	var crotch: float = ((at.call(&"upper_leg_l") as Vector3).y - 0.8) / h
	check(crotch > (0.41 if child else 0.45) and crotch < 0.50, "%s: crotch at %.2f of the height" % [who, crotch])
	var palm: AABB = f.sculptor.call(&"bone_box", FigureOps.bone_index(&"hand_l_open"))
	if palm.size.y > 0.0:
		var tip: float = (at.call(&"hand_l") as Vector3).y + palm.position.y
		var mid: float = ((at.call(&"upper_leg_l") as Vector3).y - 0.8 + (at.call(&"lower_leg_l") as Vector3).y) * 0.5
		check(absf(tip - mid) < h * 0.045, "%s: fingertips %.1f, mid-thigh %.1f" % [who, tip, mid])
		check(-palm.position.y / (head * 0.8) > 0.6 and -palm.position.y / (head * 0.8) < 0.9, "%s: hand %.2f of a face" % [who, -palm.position.y / (head * 0.8)])
