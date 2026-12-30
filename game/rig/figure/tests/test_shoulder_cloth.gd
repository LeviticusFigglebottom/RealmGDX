extends SceneTree
## Whatever is laid over chest and shoulders (FigureBody.over_shoulders: cloak, mantle, shawl, leaf cape, fur) has no hole and no ragged
## rim, on a narrow, a broad and a full-bosomed trunk. Looked at from eight sides, on everybody test_body_rules draws and on nobles,
## rulers, guards, herders and commoners of seven peoples beside them:
##   SC1  between its rim and the neck nothing of the clothes under it shows
##   SC2  under its rim nothing of it shows (what hangs on below, a cloak, is left out)
##   SC3  at least six kinds of it were looked at, on narrow and broad men and on women
##   SC5  below a cape of fur no tongue of the cloak under it hangs on the chest
##   SC4  planted: cut to a measured shape, as before 25 December, it is found, on women too
## Run: godot --headless --path game --script res://rig/figure/tests/test_shoulder_cloth.gd

const People := preload("res://rig/figure/tests/test_body_rules.gd")
const STEP := 0.125                      # voxels of the board (1/16 m) from one look to the next
const COLS := 104
const PACE := 0.4 / FigureSculpt.RES     # how deep one step of the sculptor's look goes
const UNDER: Array[StringName] = [&"tunic", &"linen", &"over", &"skin", &"padding", &"jerkin"]
const RIM := 0.5                         # 3 cm: the rounding of a thick cloth's edge; a torn one hangs further
const LET := 2                           # looks out of a few thousand: a rim runs between two cells

var passed := 0
var failed := 0


func _ok(id: String, good: bool, what: String) -> void:
	passed += int(good)
	failed += int(not good)
	print("  [%s] %s %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	_run.call_deferred()


static func _all() -> Array:
	var out: Array = People.people()
	for land: String in ["hearthfolk", "fjordfolk", "fenfolk", "forgefolk", "clanfolk", "steppe_riders", "canopy_kin"]:
		for r: Array in [[&"noble", &"noble", ""], [&"ruler", &"noble", ""], [&"commoner", &"common", "shepherd"], [&"commoner", &"common", ""], [&"guard", &"common", ""]]:
			for sex: StringName in [&"m", &"f"]:
				for sd: int in [911, 40, 77]:
					var p := {person_seed = sd, lineage_seed = sd, age_band = &"adult", sex = sex, culture = StringName(land), role = r[0], wealth = r[1]}
					if r[2] != "":
						p[&"calling"] = StringName(r[2])
					out.append(["%s %s%s %s %d" % [land, r[0], " " + r[2] if r[2] != "" else "", sex, sd], NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = p.culture, wealth = p.wealth}))])
	return out


static func _own(f: FigureSculpt, y: float) -> float:
	return f.ops._at(&"torso", Vector3(0, y, 0)).y


## Of one thing worn over the shoulders: [looks at it, how many saw the clothes under it, how many saw it below its rim].
static func seen(f: FigureSculpt, cape: Dictionary) -> Array:
	var bone := FigureOps.bone_index(&"torso")
	var joint: Vector3 = f.joints[bone]
	var tt: float = (f.spec.joints[&"head"] as Vector3).y
	var mine := int(cape.mat) + 1
	var under := {}
	for k: StringName in UNDER:
		if f.spec.mats.has(k) and int(f.spec.mats[k]) + 1 != mine:
			under[int(f.spec.mats[k]) + 1] = true
	# a short man, a stout one: his clothes are written on the usual body and drawn on his own (FigureOps._at)
	var low := _own(f, cape.low)
	var top := _own(f, tt - 1.1)
	var slit: float = f.ops._at(&"torso", Vector3(float(cape.open) + 0.2, cape.low, 0)).x
	var from := low - (0.0 if cape.hangs else 1.0)
	var rows := ceili((top - from) / STEP)
	var out := [0, 0, 0]
	var shield: bool = str(f.spec.back) == "shield"
	for v in 8:
		var b := Basis(Vector3.UP, TAU * v / 8.0)
		var eye := Transform3D(b, Vector3(0, (top + from) * 0.5, 0) + b.z * 14.0 - joint)
		var pic: PackedInt32Array = f.sculptor.call(&"look", bone, eye, STEP, COLS, rows, 28.0)
		for i in pic.size():
			var m := pic[i] & 255
			if m == 0:
				continue
			var y := (top + from) * 0.5 - (i / COLS + 0.5 - rows * 0.5) * STEP
			var at := b.x * ((i % COLS) + 0.5 - COLS * 0.5) * STEP + b.z * (14.0 - (pic[i] >> 8) * PACE)
			if at.z > 0.0 and float(cape.open) > 0.0 and absf(at.x) < slit:
				continue                                 # cut out of it on purpose
			if shield and at.z < -2.0 and absf(at.x) < 0.6:
				continue                                 # the white stripe down the shield on his back
			if y > low + 0.25:
				out[0] += 1
				out[1] += int(under.has(m))
			elif y < low - RIM and m == mine and not cape.hangs and not (cape.hood and at.z < 0.0):
				out[2] += 1
	return out


## [[who, kind, seen()], ...] of what is wrong on one person; `kinds`: kind -> on whom it was looked at.
func _look(who: String, d: Dictionary, kinds: Dictionary) -> Array:
	var f := FigureSculpt.new()
	if not f.plan(d, true) or (f.spec.get("capes", []) as Array).is_empty():
		return []
	f.sculpt()
	var wrong: Array = []
	for cape: Dictionary in f.spec.capes:
		var got := seen(f, cape)
		var kind := _name_of(f, cape)
		(kinds.get_or_add(kind, []) as Array).append("woman" if str(f.spec.sex) == "f" else ("broad man" if float(f.spec.stout) > 0.2 else "narrow man"))
		if not cape.hangs:
			for under: Dictionary in (f.spec.capes as Array).filter(func(q: Dictionary) -> bool: return q.hangs):
				var n := tongues(f, cape, under)
				if n > LET:
					wrong.append([who, "tongues under " + kind, [got[0], 0, 0, n]])
		if int(got[0]) < 100 or int(got[1]) > LET or int(got[2]) > LET:
			wrong.append([who, kind, got])
	return wrong


## From straight before him: how often the cloak `under` is seen on the chest below the cape, within its middle.
static func tongues(f: FigureSculpt, cape: Dictionary, under: Dictionary) -> int:
	var bone := FigureOps.bone_index(&"torso")
	var rows := 40
	var mid := _own(f, cape.low) - 0.25 - rows * 0.5 * STEP
	var eye := Transform3D(Basis.IDENTITY, Vector3(0, mid, 14.0) - (f.joints[bone] as Vector3))
	var pic: PackedInt32Array = f.sculptor.call(&"look", bone, eye, STEP, COLS, rows, 28.0)
	var n := 0
	for i in pic.size():
		n += int((pic[i] & 255) == int(under.mat) + 1 and absf((i % COLS) + 0.5 - COLS * 0.5) * STEP < 3.0 and 14.0 - (pic[i] >> 8) * PACE > 0.5)
	return n


static func _name_of(f: FigureSculpt, cape: Dictionary) -> String:
	for k: StringName in f.ops.mats:
		if int(f.ops.mats[k]) == int(cape.mat):
			return "%s of %s" % [k, f.spec.over if k == &"over" else "a kit or a people"]
	return "?"


func _run() -> void:
	if not FigureSculpt.available():
		print("no sculptor here")
		quit(1)
		return
	var holes: Array = []
	var rims: Array = []
	var hung: Array = []
	var kinds := {}
	for e: Array in _all():
		for w: Array in _look(e[0], e[1], kinds):
			if (w[2] as Array).size() > 3:
				hung.append(w)
				continue
			if int(w[2][1]) > LET or int(w[2][0]) < 100:
				holes.append(w)
			if int(w[2][2]) > LET:
				rims.append(w)
	var on := {}
	for k: String in kinds:
		var by := {}
		for r: String in kinds[k]:
			by[r] = int(by.get(r, 0)) + 1
			on[r] = true
		print("    %s: %s" % [k, by])
	for w: Array in (holes + rims + hung).slice(0, 24):
		print("    ", w)
	_ok("SC1", holes.is_empty(), "no clothes show through it: %d wrong" % holes.size())
	_ok("SC2", rims.is_empty(), "its rim is one line: %d wrong" % rims.size())
	_ok("SC3", kinds.size() >= 6 and on.size() == 3, "%d kinds, on %s" % [kinds.size(), on.keys()])
	_ok("SC5", hung.is_empty(), "no tongue of a cloak below the fur over it: %d wrong" % hung.size())
	FigureBody.planted_short = true
	var found: Array = []
	for e: Array in _all().filter(func(q: Array) -> bool: return String(q[0]).ends_with("911")):
		found.append_array(_look(e[0], e[1], {}))
	FigureBody.planted_short = false
	_ok("SC4", found.size() >= 3 and found.any(func(w: Array) -> bool: return String(w[0]).contains(" f ")) and found.any(func(w: Array) -> bool: return (w[2] as Array).size() > 3), "planted: cut short it is found on %d, such as %s" % [found.size(), found.slice(0, 3)])
	print("SHOULDER CLOTH: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
