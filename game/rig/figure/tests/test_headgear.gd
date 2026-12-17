extends SceneTree
## Nothing of the head comes through what is worn on it: every hat with every head of hair and every beard, for villagers
## (both sexes, an elder, a child) and for each dress of the hero, looked at from twenty sides. A texel of hair, brow, beard
## or ear where the hat should be is a failure; the limit is none. Then the gate is tried on faults made on purpose: a tuft
## of hair 0.5 and 1 cm outside every hat, at its side and at its back; one it misses is a failure.
## godot --headless --path game --script res://rig/figure/tests/test_headgear.gd [-- hat=<name>]

const HATS: Array[String] = ["cap", "brim", "straw", "fur_hat", "helmet", "nasal_helm", "bascinet", "hood", "pointed_hood", "exec_hood", "kerchief", "coif", "wrap", "mail_coif", "circlet"]
const HAIR: Array[String] = ["shaved", "bald", "receding", "cropped", "topknot", "curls", "wild", "long", "tied", "bun", "braid", "braids", "short"]
const BEARDS: Array[String] = ["stubble", "moustache", "goatee", "short", "full", "long", "forked"]
## Cloth or mail round the whole head: how far down it reaches behind (above the neck joint), and where its opening begins (z).
const LOW := {"hood": -0.6, "pointed_hood": -0.6, "kerchief": 1.75, "coif": 0.75, "wrap": 2.55, "mail_coif": -0.6, "helmet": 1.15, "nasal_helm": -0.6}
const MOUTH_OF_IT := 0.4
const COLS := 48
const ROWS := 60
const STEP := 0.25

var passed := 0
var failed := 0
var looked := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not FigureSculpt.available():
		print("HEADGEAR: no sculptor on this machine, nothing to test")
		quit(0)
		return
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("hat="):
			only = a.get_slice("=", 1)
	var t0 := Time.get_ticks_msec()
	for hat in HATS:
		if only != "" and hat != only:
			continue
		for i in HAIR.size():
			_one(hat, HAIR[i], "", &"f", &"adult")
			_one(hat, HAIR[i], "", &"m", [&"adult", &"elder", &"child"][i % 3])
		for i in BEARDS.size():
			_one(hat, HAIR[(i * 5) % HAIR.size()], BEARDS[i], &"m", &"adult" if i % 2 == 0 else &"elder")
	# the hero: every hair and beard the creator offers, under the helms the dresses put on
	if only == "":
		for dress: String in HeroLook.DRESSES:
			var d0 := FigureSculpt.new()
			if not d0.plan(HeroLook.rig_desc({}, dress)) or String(d0.spec.hat) == "":
				continue
			for hs: String in HeroLook.ids("hair_style"):
				_hero(dress, hs, "none")
			for bd: String in HeroLook.ids("beard"):
				_hero(dress, "long", bd)
		for kit: StringName in GearLayers.KITS:
			_look_at("kit %s" % kit, GearLayers.hero_desc(kit))
	for hat in HATS:
		if only == "" or hat == only:
			_planted(hat)
	print("%d views in %.1f s" % [looked, (Time.get_ticks_msec() - t0) / 1000.0])
	print("HEADGEAR: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _hero(dress: String, hair: String, beard: String) -> void:
	_look_at("hero %s, %s, %s" % [dress, hair, beard], HeroLook.rig_desc({hair = {style = hair}, beard = {style = beard}}, dress))


func _one(hat: String, hair: String, beard: String, sex: StringName, age: StringName) -> void:
	var look := NpcAssembler.look_for({person_seed = 1201 + hair.length() * 37 + beard.length(), sex = sex, age_band = age})
	look.face[&"sculpt"] = {"hat": hat, "hair_style": hair, "beard": beard, "ears": "large", "bare_face": true}
	_look_at("%s over %s hair, beard '%s', %s %s" % [hat, hair, beard, age, sex], NpcAssembler.build_rig_desc(look), hat)


func _look_at(who: String, d: Dictionary, want := "") -> void:
	var f := FigureSculpt.new()
	if not f.plan(d):
		return
	var hat := String(f.spec.hat)
	if want != "" and hat != want:
		failed += 1
		print("FAIL %s: wears '%s'" % [who, hat])
		return
	if hat == "":
		return
	f.sculpt()
	var r := _showing(f, hat)
	if r[0] == 0:
		passed += 1
	else:
		failed += 1
		print("FAIL %s: %d texels show through, last %s" % [who, r[0], r[1]])


## A tuft of hair through the hat, its crown so far outside it; grown until it does stand out when cells round it away.
func _planted(hat: String) -> void:
	var look := NpcAssembler.look_for({person_seed = 1201, sex = &"m", age_band = &"adult"})
	look.face[&"sculpt"] = {"hat": hat, "hair_style": "short", "beard": "", "ears": "large", "bare_face": true}
	var d := NpcAssembler.build_rig_desc(look)
	var bone := FigureOps.bone_index(&"head")
	var y: float = FigureHead.RIMS[hat] + 0.8 if FigureHead.RIMS.has(hat) else (5.62 if hat == "circlet" else 4.0)
	for at: Array in [["side", Vector3.RIGHT], ["back", Vector3.FORWARD]]:
		for cm: float in [0.5, 1.0]:
			var ask := cm * 0.16
			var out := 0.0
			var seen := 0
			for tries in 8:
				var f := FigureSculpt.new()
				f.plan(d)
				f.sculpt()
				var from := Vector3(0, y, -0.4)
				var k := f.scales[bone] if f.scales.size() > bone else 1.0
				var edge := _far(f, bone, from, at[1], k)
				f.ops.physique = {}
				f.ops.ell(&"head", int(f.ops.mats[&"hair"]), f.joints[bone] + from + (at[1] as Vector3) * (edge + ask - 0.45), Vector3.ONE * 0.45)
				f.sculpt()
				out = _far(f, bone, from, at[1], k) - edge
				seen = _showing(f, hat)[0]
				if out > 0.0:
					break
				ask += 0.03
			print("planted hair %.1f cm outside the %s's %s: stands %.1f mm out, %d texels seen" % [cm, hat, at[0], out * 62.5, seen])
			if seen > 0 and out > 0.0:
				passed += 1
			else:
				failed += 1
				print("FAIL hair %.1f cm outside the %s's %s is not noticed" % [cm, hat, at[0]])


## How far anything reaches from a point of the head, in the units it is sculpted in.
static func _far(f: FigureSculpt, bone: int, from: Vector3, dir: Vector3, k: float) -> float:
	var pts := PackedVector3Array()
	for n in 400:
		pts.append((from + dir * n * 0.02) * k)
	var m: PackedInt32Array = f.sculptor.call(&"surface_at", bone, pts)
	for n in range(399, -1, -1):
		if m[n] != 0:
			return n * 0.02
	return 0.0


## What of the head shows where the hat should be: [texels, the last of them].
func _showing(f: FigureSculpt, hat: String) -> Array:
	var hair := {}                       # the head's own stuff that a hat hides
	var flesh := {}
	var lining := {}                     # the mail or leather worn under a helm
	for k: StringName in f.ops.mats:
		var i: int = int(f.ops.mats[k]) + 1
		if k in [&"hair", &"beard", &"stubble", &"brow", &"brow_soft", &"tie"]:
			hair[i] = k
		elif k in [&"skin", &"blush"]:
			flesh[i] = k
		elif hat in ["helmet", "nasal_helm"] and k in [&"mail", &"leather"]:
			lining[i] = k
	var bone := FigureOps.bone_index(&"head")
	var k := f.scales[bone] if f.scales.size() > bone else 1.0
	var bad := 0
	var worst := ""
	for v in 20:
		var pitch := 0.0 if v < 8 else (0.55 if v < 16 else -0.3)
		var yaw := TAU * float(v % 8) / 8.0 if v < 16 else TAU * (float(v - 16) / 4.0 + 0.125)
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
		var eye := Transform3D(b, (Vector3(0, 3.6, -0.3) + b.z * 11.0) * k)
		var pic: PackedInt32Array = f.sculptor.call(&"look", bone, eye, STEP * k, COLS, ROWS, 22.0)
		looked += 1
		for i in pic.size():
			var m := pic[i] & 255
			if not hair.has(m) and not flesh.has(m) and not lining.has(m):
				continue
			var at := eye.origin / k + (b.x * ((i % COLS) + 0.5 - COLS * 0.5) - b.y * (i / COLS + 0.5 - ROWS * 0.5)) * STEP - b.z * 0.1 * (pic[i] >> 8)
			if (at.y > float(FigureHead.RIMS[hat]) + 0.3) if lining.has(m) else _hidden(hat, at, flesh.has(m)):
				bad += 1
				worst = "%s at %s" % [hair.get(m, lining.get(m, "skin")), at.snapped(Vector3.ONE * 0.1)]
	return [bad, worst]


## Whether a point of the head (above the neck joint, face to +z) belongs under this hat.
static func _hidden(hat: String, at: Vector3, flesh: bool) -> bool:
	if hat == "circlet":
		return at.y > 5.5 and at.y < 5.75
	if hat == "bascinet":
		return at.y > -0.9
	if hat == "exec_hood":
		return at.y > -0.6 and not (flesh and at.z > 0.6 and at.y > 2.8 and at.y < 5.0)
	if FigureHead.RIMS.has(hat) and at.y > float(FigureHead.RIMS[hat]) + 0.3:
		return true
	if LOW.has(hat):
		return at.y > 5.75 or (at.y > float(LOW[hat]) and at.z < MOUTH_OF_IT)
	return false
