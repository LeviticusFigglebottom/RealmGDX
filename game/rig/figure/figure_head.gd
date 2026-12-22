class_name FigureHead
extends RefCounted
## Sculpts a head: skull, cheek, jaw, brow, nose, ears, then hair, beard and age, then the eyes, brows and mouth as
## interchangeable plates (FigureOps.EXTRA) so the face can blink, talk, wince and smile. Everything comes from one
## plain dictionary (FigureSpec's face), shared by the hero and every villager, so data decides who a person is.
##
## Sizes are figure units (1/16 m) above the neck joint; a face cell is a quarter of one (1/64 m). A grown head is
## about 6.5 tall from chin to crown and 5.3 wide; the eyes sit at 3.75, which is where VoxelRig puts the eye point.

const HEAD := &"head"
const SKIN := VoxelPalette.Surface.SKIN
const CLOSE_HATS: Array[String] = ["hood", "pointed_hood", "coif", "kerchief", "wrap", "mail_coif", "helmet", "nasal_helm", "bascinet", "exec_hood"]
## Where a hat that sits on the hair ends, above the neck: no hair shows over that line.
const RIMS := {"cap": 5.5, "brim": 5.6, "straw": 5.6, "fur_hat": 5.4, "helmet": 5.3, "nasal_helm": 5.3}
const STRANDS_ROUND := 4.2         # strands to a radian round the head: about 26, each three cells wide
const TONES: Array[float] = [0.0, 0.45, -0.35, 0.2, -0.2, 0.55, -0.45]

var o: FigureOps
var f: Dictionary
var h := 18.0                      # the neck joint's height
var w := 1.0                       # width of the face against a grown man's
var skin := 0
var blush := 0
var hair := 0
var beard := 0
var stub := 0
var white := 0
var iris := 0
var pupil := 0
var glint := 0
var lash := 0
var lip := 0
var gap := 0                       # the dark inside the mouth
var line := 0
var teeth := 0
var browm := 0
var brow_soft := 0
var line_soft := 0
var fem := false
var old := false
var child := false


func _init(ops: FigureOps, face: Dictionary, neck_y: float) -> void:
	o = ops
	f = face
	h = neck_y


func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, h + y, z)


func build() -> void:
	fem = str(f.get("sex", "m")) == "f"
	old = str(f.get("age", "adult")) == "elder"
	child = str(f.get("age", "adult")) == "child"
	w = 0.95 if fem else (0.97 if child else 1.0)
	_materials()
	_skull()
	if str(f.hat) != "bascinet":
		_nose()
	var loose: bool = ["long", "wild", "curls"].has(f.get("hair_style", ""))      # falls over the ears
	if not bool(f.get("masked", false)):
		_hair()
		if RIMS.has(f.hat):
			# what the hat presses flat: hair over its rim is gone, so none of it can come through the crown
			o.box(HEAD, hair, v(0, float(RIMS[f.hat]) + 5.0, 0), Vector3(9, 5.0, 9), 0.0, {mode = FigureOps.CUT, only = hair})
		_beard()
	if not loose and not CLOSE_HATS.has(f.hat):
		_ears()                        # over the hair beside them, so an ear is whole and not eaten at its edge
	_skin_marks()


## Grey and white hair a little toward straw: a neutral grey takes the blue of the sky in shade and reads as mail.
## Light hair toned to silver-grey (only its light shades move; dark hair is left as it is).
static func _silver(ramp: Array) -> Array:
	var out: Array = []
	for c: Color in ramp:
		var lift := clampf((c.get_luminance() - 0.45) / 0.3, 0.0, 1.0)
		out.append(c.lerp(Color(c.v * 0.74, c.v * 0.72, c.v * 0.68), 0.55 * lift))
	return out


static func _warm(ramp: Array) -> Array:
	var out: Array = []
	for c: Color in ramp:
		# grey is what has little colour, and also the slate that a palette shades it with
		var grey := clampf(1.0 - c.s / 0.18, 0.0, 1.0)
		if c.h > 0.45 and c.h < 0.75 and c.s < 0.4:
			grey = 1.0
		# the shade tones too: in the sky's light a neutral shadow turns slate, and a slate head of hair is a mail coif
		out.append(c.lerp(Color(c.v * 1.04, c.v * 0.92, c.v * 0.7), 0.9 * grey * clampf((c.v - 0.08) / 0.2, 0.0, 1.0)))
	return out


func _materials() -> void:
	var sk: Array = f.skin
	skin = o.mat(&"skin", sk, SKIN)
	var base: Color = sk[1]
	var dark := base.get_luminance() < 0.3
	var warm := Color("#7c2c20") if dark else Color("#b8503c")
	blush = o.mat(&"blush", [(sk[0] as Color).lerp(warm, 0.16), base.lerp(warm, 0.15 if not dark else 0.1), (sk[2] as Color).lerp(warm, 0.2 if not dark else 0.1), (sk[3] as Color).lerp(warm, 0.15 if not dark else 0.06)], SKIN)
	var hr := _warm(FigureOps.full_ramp(f.hair))
	var br := _warm(FigureOps.full_ramp(f.beard_ramp))
	if dark:
		# White hair on dark skin is silver, not paper: a bright white beard round a dark face read as a mask (the elder)
		hr = _silver(hr)
		br = _silver(br)
	# MATTE, not CLOTH: the rig's shader warms grey hair in the sky's shade (rig_voxel.gdshader), not grey cloth
	hair = o.mat(&"hair", hr, VoxelPalette.Surface.MATTE)
	beard = o.mat(&"beard", br, VoxelPalette.Surface.MATTE)
	stub = o.mat(&"stubble", [base.lerp(br[1], 0.30), base.lerp(br[1], 0.42), (sk[2] as Color).lerp(br[2], 0.45), (sk[3] as Color).lerp(br[2], 0.4)], SKIN)
	# The white of the eye is toned down where the face is dark, so it reads without glaring.
	var wh := Color("#f3ede0").lerp(base, 0.22 if dark else 0.10)
	white = o.mat(&"eye_white", [wh, wh.darkened(0.14).lerp(Color("#8a7a72"), 0.12)], SKIN)
	var ir: Color = f.iris
	iris = o.mat(&"iris", [ir.lightened(0.36), ir.lightened(0.2), ir], VoxelPalette.Surface.GLASS)
	pupil = o.mat(&"pupil", [ir.darkened(0.62).lerp(Color("#0c0908"), 0.4)], VoxelPalette.Surface.GLASS)
	glint = o.mat(&"glint", [Color("#fffdf6")], VoxelPalette.Surface.GLASS)
	lash = o.mat(&"lash", [Color("#120b08") if dark else Color("#1d130e").lerp(hr[2], 0.18).lerp(base, 0.14), (sk[3] as Color).darkened(0.25)], SKIN)
	var lc: Color = f.get("lip", base.lerp(Color("#6e2a26") if dark else Color("#a03c34"), 0.38 if fem else 0.26))
	lip = o.mat(&"lip", [lc.lightened(0.10), lc, lc.darkened(0.18)], SKIN)
	line = o.mat(&"mouth_line", [(sk[3] as Color).darkened(0.35).lerp(Color("#3a1512"), 0.4).lerp(base, 0.16)], SKIN)
	gap = o.mat(&"mouth_gap", [Color("#2a0f0d")], SKIN)
	teeth = o.mat(&"teeth", [Color("#e9dfc8").lerp(base, 0.12)], SKIN)
	var bc: Color = f.brow_colour
	if child:
		bc = bc.lerp(base, 0.3)                # a child's brow is a light stroke
	browm = o.mat(&"brow", [bc, bc.darkened(0.16)])
	# half tones for the ends of a brow, the corners of a mouth and the lashes: a drawn line, not loose dots
	brow_soft = o.mat(&"brow_soft", [bc.lerp(base, 0.5)], SKIN)
	line_soft = o.mat(&"line_soft", [((sk[3] as Color).darkened(0.35).lerp(Color("#3a1512"), 0.4)).lerp(base, 0.55)], SKIN)


func _tie() -> int:
	return o.mat(&"tie", [Color("#6a2a20"), Color("#4e1f18"), Color("#341410")])


# ---------- the skull ----------

## Half the width of the neck, in the head's own units.
static func neck_r(woman: bool, young: bool, stoutness: float) -> float:
	return 1.18 if young else (1.28 if woman else 1.55) + clampf(stoutness, -0.4, 0.6) * 0.2


func _skull() -> void:
	var stout: float = f.get("stout", 0.0)          # -1 gaunt .. 1 fat
	var chin_w := 1.15
	var jaw_w := 1.95
	var chin_y := 1.1
	match str(f.get("jaw", "narrow")):
		"square":
			chin_w = 1.5
			jaw_w = 2.2
			chin_y = 1.0
		"round":
			chin_w = 1.3
			jaw_w = 2.1
			chin_y = 1.2
	if fem:
		chin_w *= 0.82
		jaw_w *= 0.9
	if child:
		chin_w = 1.35
		jaw_w = 2.15
		chin_y = 1.3
	jaw_w += stout * (0.22 if not fem else 0.12)
	var cheek := (2.36 if not fem else 2.24) + stout * (0.16 if not fem else 0.1)
	# The neck: a column that fills its collar. Its foot is a ball about the joint, so a turned or bowed head turns
	# inside the collar and never swings a stump of neck out through the cloth.
	var nr := neck_r(fem, child, stout)
	o.ell(HEAD, skin, v(0, 0.0, -0.12), Vector3(nr * 0.62, nr * 0.2, nr * 0.52), {shade = 0.35})
	o.loft(HEAD, skin, 0, 2, [[h + 0.28, 0, -0.33, nr * 0.72, nr * 0.56], [h + 0.7, 0, -0.33, nr, nr * 0.98], [h + 2.0, 0, -0.5, nr * 0.96, nr]], {shade = 0.35})
	if str(f.hat) == "bascinet" or f.get("sealed", false):
		return                         # a closed helm holds no head: nothing of one can show
	# Cranium, then the mask of the face melted into it.
	o.ell(HEAD, skin, v(0, 4.75, -0.35), Vector3(2.62 * w, 2.5, 2.85))
	o.loft(HEAD, skin, 0, 4, [
		[h + chin_y, 0, 1.15, chin_w * w, 1.12],
		[h + chin_y + 0.7, 0, 0.75, jaw_w * w, 1.72],
		[h + 2.5, 0, 0.35, (cheek - 0.04) * w, 2.2],
		[h + 3.5, 0, 0.4, 2.44 * w, 2.05],
		[h + 4.7, 0, 0.6, 2.5 * w, 1.96],
		[h + 5.8, 0, 0.42, 2.05 * w, 1.68],
		[h + 6.6, 0, 0.0, 1.1 * w, 0.95]], {k = 0.5})
	# Chin, cheekbones, brow ridge.
	var cr := 0.5 if fem else 0.62
	var jut := 0.22 if str(f.get("chin", "plain")) == "jut" else 0.0
	# The profile (the owner: faces "look off at a few angles"; from the side they read as a plane with a nose nub). A
	# face in profile is brow, the dip at the root of the nose, the nose, the mouth standing a little forward, the
	# chin: each of them stands off the plane of the cheeks.
	var cz := (2.34 if not (fem or child) else (2.18 if fem else 2.06)) + jut
	o.ell(HEAD, skin, v(0, chin_y + 0.3, cz), Vector3(cr * 1.35, 0.5, 0.62), {k = 0.5})
	o.ell(HEAD, skin, v(0, chin_y - 0.08, cz - 1.0), Vector3(cr * 1.5, 0.34, 0.9), {k = 0.3, shade = 0.2})        # under the chin the throat runs back into the neck
	o.ell(HEAD, skin, v(0, 2.2, 2.2), Vector3(1.05 * w, 0.62, 0.5 if not child else 0.42), {k = 0.6})       # the mouth's own forward curve
	if not child:
		o.ell(HEAD, skin, v(0, 1.8, 2.98), Vector3(0.75, 0.17, 0.3), {mode = FigureOps.CUT, k = 0.35})       # the dip under the lip, which makes the chin a chin
	for s: int in [-1, 1]:
		o.ell(HEAD, skin, v(s * 1.62 * w, 2.95, 1.78), Vector3(0.72, 0.5, 0.82) if not fem else Vector3(0.6, 0.5, 0.56), {k = 0.45 if not fem else 1.0, shade = -0.1})
		if stout > (0.3 if not fem else 0.5):
			o.ell(HEAD, skin, v(s * 1.55 * w, 1.95, 1.45), Vector3(0.85, 0.8, 1.0), {k = 1.0})
		elif (stout < -0.3 or old) and ["", "none", "stubble", "moustache", "goatee"].has(f.get("beard", "")):
			o.ell(HEAD, skin, v(s * 2.05 * w, 2.05, 2.15), Vector3(0.42, 0.62, 0.55), {mode = FigureOps.CUT, k = 0.8})
	if stout > 0.6:
		o.ell(HEAD, skin, v(0, 0.75, 1.0), Vector3(1.65, 0.5, 1.15), {k = 0.6, shade = 0.1})
	var ridge := 0.1 if child else (0.16 if fem else 0.27)
	if str(f.get("brows", "")) == "heavy" or str(f.get("eyes", "")) == "deep":
		ridge += 0.05
	# the brow: a ledge over the eyes for everyone (a woman's and a child's softer), with the dip at the root of the nose
	o.box(HEAD, skin, v(0, 4.86, 2.3 + ridge * 0.55), Vector3(1.75 * w, 0.4, 0.3 + ridge * 0.55), 0.0, {k = 1.1, shade = 0.25})
	o.ell(HEAD, skin, v(0, 4.45, 2.74 + ridge * 0.6), Vector3(0.3, 0.2, 0.16), {mode = FigureOps.CUT, k = 0.8})
	# Sockets, with the white of the eye on the floor of them: nothing stands out past the temple.
	var ez := 2.8 if str(f.get("eyes", "")) == "deep" else 2.95
	for s: int in [-1, 1]:
		o.box(HEAD, skin, v(s * 1.25, 3.85, ez + 0.1), Vector3(0.85, 0.55, 0.6), 0.0, {mode = FigureOps.CUT})
		o.box(HEAD, white, v(s * 1.25, 3.875, 2.6), Vector3(0.5, 0.375, 1.2), 0.0, {mode = FigureOps.PAINT, only = skin})
		if old:
			o.box(HEAD, -1, v(s * 1.25, 3.2, 2.6), Vector3(0.5, 0.125, 0.8), 0.0, {mode = FigureOps.PAINT, shade = 0.35})     # the line under an old eye


func _nose() -> void:
	var bridge := v(0, 4.35, 2.55)
	var mid := v(0, 3.55, 2.95)
	var tip := v(0, 2.9, 3.18)
	var tr := 0.46
	var wing := 0.46
	var br := 0.3
	match str(f.get("nose", "straight")):
		"button":
			mid = v(0, 3.5, 2.72)
			tip = v(0, 2.98, 3.12)
			tr = 0.4
			wing = 0.4
		"broad":
			tip = v(0, 2.82, 3.12)
			tr = 0.54
			wing = 0.66
			br = 0.38
		"long":
			mid = v(0, 3.45, 3.0)
			tip = v(0, 2.64, 3.36)
			tr = 0.42
		"hooked":
			mid = v(0, 3.72, 3.08)
			tip = v(0, 2.7, 3.22)
			tr = 0.42
	# How far it stands out is the person's own, and modest; the few who are known by their nose say so (nose_size).
	var big := float(f.get("nose_size", 0.0))
	if big <= 0.0:
		big = (0.9 + 0.26 * float(posmod(int(f.get("seed", 0)) / 17, 8)) / 7.0) * (0.84 if fem else 1.0)
	mid.z = 2.5 + (mid.z - 2.5) * big
	tip.z = 2.5 + (tip.z - 2.5) * big
	tr *= 0.92 if big < 1.05 else 1.0
	if fem:
		tr *= 0.92
		wing *= 0.86
		br *= 0.85
	if child:
		mid = v(0, 3.5, 2.65)
		tip = v(0, 3.0, 2.98)
		tr = 0.36
		wing = 0.34
	if f.get("crooked", false):
		mid.x += 0.16
		tip.x -= 0.1
	o.cone(HEAD, skin, mid + Vector3(0, 0.1, -0.5), br, tip + Vector3(0, 0.2, -0.6), tr, {shade = -0.1})      # no daylight under a hooked bridge
	o.cone(HEAD, skin, bridge, br, mid, br * 1.05, {k = 0.22, shade = -0.2})
	o.cone(HEAD, skin, mid, br * 1.05, tip, tr, {k = 0.15, shade = -0.2})
	for s: int in [-1, 1]:
		o.ell(HEAD, skin, tip + Vector3(s * wing, -0.12, -0.32), Vector3(0.3, 0.27, 0.34), {k = 0.12, shade = 0.1})
	if f.get("rosy", false):
		o.ell(HEAD, blush, tip + Vector3(0, 0, 0.1), Vector3(0.6, 0.45, 0.6), {mode = FigureOps.PAINT, only = skin, shade = -0.2})


func _ears() -> void:
	var kind: String = f.get("ears", "normal")
	if kind == "hidden":
		return
	var big := 1.2 if kind == "large" else 1.0
	for s: int in [-1, 1]:
		var c := v(s * (2.66 * w + 0.08), 3.45, -0.2)
		o.ell(HEAD, skin, c, Vector3(0.36, 0.86 * big, 0.62 * big), {shade = -0.2, rot = Vector3(0.12, s * -0.45, 0)})
		o.ell(HEAD, blush, c + Vector3(s * 0.34, 0.08, 0.16), Vector3(0.28, 0.5 * big, 0.3 * big), {mode = FigureOps.PAINT, shade = 0.1})
		if f.get("torn_ear", false) and s > 0:
			o.ell(HEAD, skin, c + Vector3(0.2, 0.75, 0.15), Vector3(0.5, 0.42, 0.35), {mode = FigureOps.CUT})


# ---------- hair ----------

## One lock of hair: a tapering strand through points, each with its own tone so the mass reads as strands.
func _lock(pts: Array, shade := 0.0, m := -1) -> void:
	if m < 0:
		_blade(pts, shade)
		return
	var t: Array = []
	for p: Array in pts:
		t.append([float(p[0]) * (w if absf(float(p[0])) > 1.0 else 1.0), h + float(p[1]), p[2], p[3]])
	o.tube(HEAD, hair if m < 0 else m, t, {shade = shade})


## A lock of the head's hair is a flat, sharp-edged blade that lies on the skull and comes to a point, so a head of hair
## is planes that catch the light one by one and not a smooth cap.
func _blade(pts: Array, shade: float) -> void:
	var mid := v(0, 4.6, -0.35)
	for i in pts.size() - 1:
		var p: Array = pts[i]
		var q: Array = pts[i + 1]
		var a := v(float(p[0]) * (w if absf(float(p[0])) > 1.0 else 1.0), p[1], p[2])
		var b := v(float(q[0]) * (w if absf(float(q[0])) > 1.0 else 1.0), q[1], q[2])
		var run := b - a
		if run.length() < 0.05:
			continue
		var y := -run.normalized()
		var c := (a + b) * 0.5
		var z := (c - mid).slide(y).normalized()
		var rot := Basis(y.cross(z), y, z).get_euler()
		var wide := (float(p[3]) + float(q[3])) * 0.5
		# rooted in the hair under it, so no slit opens between a lock and the head; its point stays thin
		var deep := 0.3 if i < pts.size() - 2 else 0.0
		o.box(HEAD, hair, c - z * deep, Vector3(maxf(wide * 1.15, 0.2), run.length() * 0.5 + wide * 0.3, maxf(wide * 0.62, 0.17) + deep), 0.06, {shade = shade + 0.04 * i + _band(c), rot = rot})


## Where on the head hair lies sets its tone: lit on the crown, the working tone over the sides, a darker under-layer at
## the nape and below the ears. Three bands, each running with the strands down the head.
func _band(c: Vector3) -> float:
	var y := c.y - h
	if y > 6.6:
		return -0.35
	if y > 3.6:
		return 0.0
	return 0.3 if c.z < 0.4 else 0.15


## Hair lying on the skull: a skin of it over the crown and down the back, with combed ridges.
func _cap(top_y: float, back_y: float, thick: float, opt := {}) -> void:
	var sh := {mode = FigureOps.SHELL, thick = thick, pat = FigureOps.STRANDS, pf = 4.2, ps = 0.25, pd = 0.07, only = skin}
	sh.merge(opt, true)
	# one piece: a second shell would grow on the first and stand up as a rim round the crown
	o.loft(HEAD, hair, 0, 3, [[h + back_y, 0, -2.6, 3.0, 1.7], [h + maxf(3.2, back_y + 0.1), 0, -2.2, 3.4, 1.95], [h + 5.0, 0, -1.6, 3.5, 2.3],
		[h + top_y, 0, -0.9, 3.6, 3.1], [h + top_y + 0.5, 0, -0.4, 3.6, 3.3], [h + 9.0, 0, 0, 4.0, 4.0]], sh)


func _hair() -> void:
	var hat: String = f.get("hat", "")
	var covered := hat not in ["", "circlet"]        # only what shows below a hat
	var hid := hat in CLOSE_HATS
	if hat in ["kerchief", "coif"]:
		_cap(5.6, 2.3, 0.26, {pd = 0.0})       # pinned flat, so the cloth over it lies smooth
		return
	match str(f.get("hair_style", "short")):
		"shaved":
			_cap(5.6, 2.6, 0.02)
			o.loft(HEAD, stub, 0, 3, [[h + 2.6, 0, -2.2, 3.4, 2.2], [h + 5.4, 0, -1.2, 3.6, 2.9], [h + 9.0, 0, 0, 4, 4]], {mode = FigureOps.PAINT, only = hair})
		"bald":
			# The bare crown takes the sun full on and the face under it does not: a crown a step lighter than the face
			# reads as a cap of hair over a dark mask (creator sheet 27, the elder). It is laid a step down, to the face's.
			o.ell(HEAD, skin, v(0, 8.2, -0.4), Vector3(3.3, 2.2, 3.4), {mode = FigureOps.PAINT, only = skin, shade = 1.0})
			# A horseshoe of hair round the back and forward over the ears to the temples, one piece with one clean edge. With
			# a beard it runs on down before the ear into it, in the beard's own stuff: one frame of hair round the face from
			# every side, and no skin showing between two whites (the owner's elder: loose patches on a brown head).
			var frame: bool = ["short", "full", "long", "forked"].has(f.get("beard", ""))
			var stuff := beard if frame else hair
			var fore := 1.45 if frame else 0.75
			o.loft(HEAD, stuff, 0, 3, [[h + 1.5, 0, fore - 3.0, 3.3, 3.0], [h + 3.6, 0, fore - 3.0, 3.4, 3.0], [h + 4.6, 0, fore - 3.3, 3.4, 3.0]],
				{mode = FigureOps.SHELL, thick = 0.3, only = skin, pat = FigureOps.STRANDS, pf = 4.2, pd = 0.2})        # its edges are ends of hair, not the rim of a cloth
		"receding":
			_cap(6.3, 1.9, 0.26)
			if not covered:
				for i in 7:
					var x := -1.8 + i * 0.6
					_lock([[x, 6.7, 1.0, 0.34], [x * 1.05, 7.25, -0.6, 0.4], [x * 1.1, 6.6, -2.2, 0.36]], _tone(i))
		"cropped":
			_cap(5.55, 2.1, 0.24, {pf = 6.0, ps = 0.35})
		"topknot":
			_cap(5.6, 4.3, 0.28)
			o.loft(HEAD, stub, 0, 3, [[h + 2.0, 0, -2.4, 3.2, 2.0], [h + 4.4, 0, -1.6, 3.4, 2.4]], {mode = FigureOps.PAINT, only = skin})
			if not covered:
				for i in 9:
					var a := -1.5 + i * 0.375
					_lock([[sin(a) * 2.3, 5.9, cos(a) * 1.9, 0.3], [sin(a) * 1.5, 7.1, cos(a) * 1.2 - 0.4, 0.36], [0, 7.7, -0.9, 0.4]], _tone(i))
				o.ell(HEAD, hair, v(0, 8.35, -0.95), Vector3(0.95, 0.8, 0.95), {pat = FigureOps.STRANDS, pf = 2.6, ps = 0.3, pd = 0.04})
				o.loft(HEAD, _tie(), 0, 2, [[h + 7.55, 0, -0.9, 0.72, 0.72], [h + 7.9, 0, -0.9, 0.72, 0.72]])
				_lock([[0.3, 8.8, -1.2, 0.3], [0.7, 8.6, -1.9, 0.24], [0.9, 7.9, -2.4, 0.1]], 0.2)
		"curls":
			_cap(5.4, 1.5, 0.42)
			if not hid:
				_curls(covered)
		"wild":
			_cap(5.4, 1.2, 0.5)
			if not hid:
				_wild(covered)
		"long":
			_cap(5.5, 0.6, 0.5)
			if not hid:
				_curtain(-1.6)
			if not covered:
				_parting()
		"tied":
			_cap(5.5, 2.3, 0.4)
			if not covered:
				_combed_back()
			if not hid:
				_sideburns(3.1)
				_tail()
		"bun":
			_cap(5.5, 2.3, 0.3)
			if not covered:
				_parting(0.55)
			if not hid:
				_sideburns(3.1)
				o.ell(HEAD, hair, v(0, 4.9, -3.75), Vector3(1.25, 1.15, 0.95), {pat = FigureOps.STRANDS, pf = 3.0, ps = 0.3, pd = 0.04})
				o.tube(HEAD, hair, [[-0.8, h + 4.3, -4.3, 0.3], [0, h + 5.5, -4.6, 0.36], [0.9, h + 4.9, -4.2, 0.28]], {shade = -0.35})
		"braid":
			_cap(5.5, 2.0, 0.4)
			if not covered:
				_combed_back()
			if not hid:
				_sideburns(3.0)
				_plait([[0, 3.6, -3.15], [0, 1.4, -3.45], [0, -1.0, -3.35], [0, -3.6, -3.15]], 0.72, 9)
		"braids":
			_cap(5.5, 1.8, 0.3)
			if not covered:
				_parting()
			if not hid:
				for s: int in [-1, 1]:
					_plait([[s * 2.35, 3.3, 0.9], [s * 2.6, 1.6, 1.5], [s * 2.35, -0.2, 2.35], [s * 2.2, -2.0, 2.75]], 0.56, 8)
		_:
			_cap(5.5, 1.7, 0.34)
			if not hid:
				_sideburns(2.9)
				_nape(1.3)
			if not covered:
				_swept_fringe()
	if not covered:
		# the fringe comes down flush to the brow: a step in it would hold a black line of shadow
		o.box(HEAD, hair, v(0, 6.0, 1.7), Vector3(3.4, 1.6, 1.8), 0.0, {mode = FigureOps.FILL, only = hair})


## The hair's own paint, over cap and locks alike: strands that run the way the hair is combed (FigureOps.HAIR), away
## from a whorl at the back of the crown, or up and back to the knot it is tied in; then the crown a step lighter, the
## under-layer at the nape a step darker, and the parting. The steps end strand by strand, never in a line across them.
func _comb() -> void:
	var style: String = f.get("hair_style", "short")
	var hat: String = f.get("hat", "")
	if style != "shaved":
		var knot: float = {"tied": -1.5, "braid": -1.45, "bun": -1.5, "topknot": -0.2, "bald": 0.0, "long": 0.0, "braids": 0.0, "wild": 0.0}.get(style, -0.12)
		# a plait has its own crossing tones
		var reach := Vector3(3.5, 3.4, 3.35) if style in ["braid", "braids"] else Vector3(12, 14, 12)
		var turn := Vector3(knot, 0, 0)
		var mid := v(0, 4.6, -0.35)
		o.ell(HEAD, hair, mid, reach, {mode = FigureOps.PAINT, only = hair, pat = FigureOps.HAIR, pf = STRANDS_ROUND, ps = 0.62, rot = turn})
		if style != "bald":
			var by := {mode = FigureOps.PAINT, only = hair, pat = FigureOps.HAIR, pf = STRANDS_ROUND, pd = 0.55, rot = turn}
			if hat in ["", "circlet"]:
				o.ell(HEAD, -1, v(0, 8.0, -0.3), Vector3(3.0, 1.7, 3.1), by.merged({shade = -0.3}))
				var part := {mode = FigureOps.PAINT, only = hair, shade = 0.7}
				match style:
					"long", "braids":
						o.box(HEAD, -1, v(0, 7.3, 0.4), Vector3(0.13, 0.7, 1.7), 0.0, part)
					"short", "":
						var side := 1.0 if int(f.get("seed", 0)) % 2 == 0 else -1.0
						o.box(HEAD, -1, v(side * 1.15, 7.2, 0.3), Vector3(0.13, 0.7, 1.5), 0.0, part)
			if not style in ["braid", "braids"]:
				o.ell(HEAD, -1, v(0, -1.0, -3.4), Vector3(4.2, 4.2, 3.6), by.merged({shade = 0.35}))
	if not ["", "none", "stubble"].has(f.get("beard", "")):
		o.ell(HEAD, beard, v(0, 3.2, -0.2), Vector3(12, 14, 12), {mode = FigureOps.PAINT, only = beard, pat = FigureOps.HAIR, pf = STRANDS_ROUND, ps = 0.55})
		o.ell(HEAD, -1, v(0, -0.6, 1.2), Vector3(3.0, 1.7, 3.6), {mode = FigureOps.PAINT, only = beard, shade = 0.25, pat = FigureOps.HAIR, pf = STRANDS_ROUND, pd = 0.5})


## A lock's own tone against its neighbours: small, so locks read as strands of one mass. The light and dark of the mass
## come from where a lock lies (_band), not from the lock: a full step between neighbours read as camouflage.
func _tone(i: int) -> float:
	return TONES[posmod(i * 3 + int(f.get("seed", 0)) % 5, 7)] * 0.3


func _sideburns(to_y: float) -> void:
	for s: int in [-1, 1]:
		_lock([[s * 2.3, 5.7, 1.0, 0.5], [s * 2.62, 4.7, 0.75, 0.42], [s * 2.66, to_y + 0.75, 0.6, 0.14]], 0.1)


func _nape(y: float) -> void:
	for i in 6:
		var x := -1.75 + i * 0.7
		_lock([[x * 1.1, 4.0, -2.75, 0.42], [x, 2.6, -2.85, 0.42], [x * 0.9, y + 0.3 * float(i % 2), -2.35, 0.16]], _tone(i))


## Hair brushed across the brow from a side parting.
func _swept_fringe() -> void:
	var side := 1.0 if int(f.get("seed", 0)) % 2 == 0 else -1.0
	for i in 5:
		var t := float(i) / 4.0
		var x0 := side * (1.3 - t * 0.9)
		var x1 := side * (1.75 - t * 4.2)
		var y1 := 5.95 + sin(t * PI) * 0.2 - t * 0.3
		var z1 := sqrt(maxf(0.2, 1.0 - pow(x1 / 2.95, 2.0))) * 2.85
		_lock([[x0, 7.2, 0.3 - t * 0.5, 0.45], [lerpf(x0, x1, 0.55), 7.0 - t * 0.25, 1.9 - t * 0.4, 0.58], [x1, y1 + 0.65, z1 - 0.1, 0.48], [x1 - side * 0.45, y1 - 0.25, z1 + 0.05, 0.1]], _tone(i))
	# from the parting the rest is combed over the crown and down the back
	for i in 5:
		var x := -2.1 + i * 1.05
		_lock([[side * 1.2 + x * 0.12, 7.25, 0.2 - absf(x) * 0.2, 0.42], [x, 7.0 - absf(x) * 0.25, -1.1, 0.6], [x * 1.12, 5.6, -2.6 + absf(x) * 0.3, 0.55], [x * 1.1, 4.3, -2.9 + absf(x) * 0.35, 0.2]], _tone(i + 3))


## A centre parting: hair falling to both sides from the crown. `tuck` draws it back to a knot.
func _parting(tuck := 0.0) -> void:
	for s: int in [-1, 1]:
		for i in 5:
			var t := float(i) / 4.0
			var z0 := 1.75 - t * 3.45              # nothing stands off the brow
			_lock([[s * 0.14, 7.0 - absf(t - 0.4) * 0.5, z0, 0.36], [s * 1.6, 6.7 - t * 0.1, z0 * 0.95 + 0.1, 0.46],
				[s * (2.75 - tuck * 0.3), 5.3, z0 * 0.8 + 0.2, 0.42], [s * (2.75 - tuck * 0.4), 4.2, z0 * 0.65 - tuck, 0.3]], _tone(i + (2 if s > 0 else 0)))


func _combed_back() -> void:
	for i in 9:
		var a := -1.45 + i * 0.3625
		var x := sin(a) * 2.45
		var z := cos(a) * 2.35
		_lock([[x, 5.75, z, 0.3], [x * 0.95, 6.95, z * 0.35, 0.4], [x * 0.8, 6.4, -2.1, 0.42], [x * 0.35, 5.0, -3.1, 0.34]], _tone(i))


func _tail() -> void:
	for i in 5:
		var x := -0.5 + i * 0.25
		_lock([[x * 0.6, 4.4, -3.5, 0.34], [x * 1.3, 3.2, -4.0, 0.4], [x * 1.5, 1.4, -3.9, 0.34], [x * 0.8, -0.3 + 0.3 * float(i % 2), -3.55, 0.1]], _tone(i))
	o.ell(HEAD, _tie(), v(0, 3.85, -3.75), Vector3(1.0, 0.26, 0.72))       # the cord goes round the hair, not under it


## Long hair: a curtain behind the shoulders, and locks in front of the ears.
func _curtain(y: float) -> void:
	for i in 8:
		var a := -1.35 + i * 0.386
		var x := sin(a) * 2.75
		var z := -cos(a) * 2.95 - 0.1
		_lock([[x, 4.6, z, 0.5], [x * 1.08, 2.4, z - 0.15, 0.55], [x * 1.12, 0.4, z - 0.25, 0.5], [x * 1.02, y + 0.45 * float(i % 3), z - 0.1, 0.18]], _tone(i))
	for s: int in [-1, 1]:
		_lock([[s * 2.5, 5.5, 1.5, 0.42], [s * 2.75, 3.8, 1.2, 0.42], [s * 2.8, 1.8, 1.15, 0.4], [s * 2.55, 0.1, 1.35, 0.14]], -0.2)
		_lock([[s * 2.6, 5.2, 0.5, 0.45], [s * 2.95, 3.2, 0.3, 0.5], [s * 2.95, 1.2, 0.2, 0.45], [s * 2.8, -0.5, 0.3, 0.16]], 0.3)


func _curls(covered: bool) -> void:
	for i in 54:
		var y := 1.0 - (i + 0.5) / 54.0 * 1.45
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996
		var p := Vector3(cos(a) * r * 2.85, 4.75 + y * 2.75, sin(a) * r * 3.0 - 0.35)
		if (p.z > 0.6 and p.y < 5.7) or (covered and p.y > 4.9):
			continue                   # the face stays open; a hat covers the crown
		var s := 0.52 + 0.16 * VoxelVolume.hash3(i, 3, 5)
		o.ell(HEAD, hair, v(p.x * w, p.y, p.z), Vector3(s, s, s), {shade = _tone(i) * 0.6})


func _wild(covered: bool) -> void:
	for i in 22:
		var y := 1.0 - (i + 0.5) / 22.0 * 1.5
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996 + 0.7
		var d := Vector3(cos(a) * r, y, sin(a) * r)
		if (d.z > 0.35 and d.y < 0.45) or (covered and d.y > 0.1):
			continue
		var b := Vector3(d.x * 2.5, 4.75 + d.y * 2.4, d.z * 2.7 - 0.35)
		var e := b + d * (0.6 + 0.4 * VoxelVolume.hash3(i, 1, 9)) + Vector3(0.3 * sin(i * 1.7), -1.1, 0.0)
		_lock([[b.x, b.y, b.z, 0.55], [(b.x + e.x) * 0.5, (b.y + e.y) * 0.5 + 0.2, (b.z + e.z) * 0.5, 0.42], [e.x, e.y, e.z, 0.1]], _tone(i))
	if not covered:
		for i in 6:
			var x := -1.7 + i * 0.68
			var z1 := sqrt(1.0 - pow(x / 3.0, 2.0)) * 2.85
			_lock([[x * 0.5, 7.2, 0.6, 0.42], [x * 0.9, 6.9, 2.0, 0.42], [x * 1.1 + 0.3 * float(i % 2), 5.15 + 0.3 * float((i + 1) % 2), z1 + 0.1, 0.12]], _tone(i + 1))


## A plait: crossing beads along a curve, bound at the end.
func _plait(path: Array, r: float, beads: int) -> void:
	var n := path.size() - 1
	var core: Array = []
	for p: Array in path:
		core.append([float(p[0]) * w, h + float(p[1]), p[2], r * 0.62])
	o.tube(HEAD, hair, core, {shade = 0.7})
	for i in beads:
		var t := float(i) / float(beads - 1) * n
		var k := mini(int(t), n - 1)
		var p := Vector3(path[k][0], path[k][1], path[k][2]).lerp(Vector3(path[k + 1][0], path[k + 1][1], path[k + 1][2]), t - k)
		var s := r * (1.0 - 0.35 * float(i) / beads)
		var side := 1.0 if i % 2 == 0 else -1.0
		o.ell(HEAD, hair, v(p.x + side * s * 0.36, p.y, p.z), Vector3(s * 0.85, s * 0.95, s * 0.85), {shade = 0.35 * side, rot = Vector3(0, 0, side * 0.6)})
	var e: Array = path[n]
	o.ell(HEAD, _tie(), v(e[0], float(e[1]) - 0.25, e[2]), Vector3(r * 0.6, 0.22, r * 0.6))
	o.ell(HEAD, hair, v(e[0], float(e[1]) - 0.75, e[2]), Vector3(r * 0.55, 0.45, r * 0.5), {shade = 0.2})


# ---------- beards ----------

func _beard() -> void:
	var b: String = f.get("beard", "")
	if b in ["", "none"]:
		return
	if b == "stubble":
		o.loft(HEAD, stub, 0, 3, [[h + 0.2, 0, 1.6, 2.6, 1.7], [h + 1.8, 0, 1.7, 2.7, 1.6], [h + 2.35, 0, 1.8, 2.3, 1.5]], {mode = FigureOps.PAINT, only = skin, pat = FigureOps.STUBBLE, ps = 0.25})
		return
	if b == "moustache":
		_moustache(1.0)
		return
	if b == "goatee":
		_moustache(0.8)
		return
	# the beard's skin: jaw and chin, up in front of the ears, below the cheekbone
	var thick := 0.26 if b == "short" else 0.34
	# (its top stays a hand below the eye: higher, a white beard on dark skin leaves only a band round the eyes, a mask)
	o.loft(HEAD, beard, 0, 3, [[h + 0.1, 0, 1.4, 2.5, 1.9], [h + 1.45, 0, 1.55, 3.0, 1.9], [h + 1.75, 0, 1.2, 3.0, 2.0]],
		{mode = FigureOps.SHELL, thick = thick, only = skin, pat = FigureOps.STRANDS, pf = 4.6, ps = 0.25})
	for s: int in [-1, 1]:
		_lock([[s * 2.45, 4.0, 0.9, 0.3], [s * 2.5, 3.2, 1.05, 0.32], [s * 2.3, 2.1, 1.4, 0.34]], 0.15, beard)
	# the beard's edge climbs the cheek to the ear
	for s: int in [-1, 1]:
		o.box(HEAD, beard, v(s * 2.15, 1.85, 1.1), Vector3(1.0, 0.5, 1.5), 0.05, {mode = FigureOps.SHELL, thick = thick * 0.8, only = skin, rot = Vector3(0, 0, s * 0.6)})
	# clear the lips and the cheek above them
	o.ell(HEAD, skin, v(0, 2.0, 3.05), Vector3(0.85, 0.27, 0.7), {mode = FigureOps.CUT})
	o.box(HEAD, skin, v(0, 2.02, 2.5), Vector3(0.7, 0.27, 0.4), 0.1)       # the lips stand forward, or the moustache throws its shadow over them like an open mouth
	_moustache(0.9 if b == "short" else 1.1)


## What hangs from the chin goes on after the headgear: a beard lies over a coif's chin cloth, it does not grow through it.
func whiskers() -> void:
	var b: String = f.get("beard", "")
	if f.get("masked", false) or b in ["", "none", "stubble", "moustache", "short"]:
		return
	if b == "goatee":
		o.ell(HEAD, beard, v(0, 0.95, 2.35), Vector3(0.85, 0.75, 0.7), {k = 0.2, shade = 0.1})
		for i in 3:
			_lock([[(i - 1) * 0.5, 1.1, 2.7, 0.34], [(i - 1) * 0.4, 0.2, 3.05, 0.34], [(i - 1) * 0.15, -0.7, 3.1, 0.1]], _tone(i), beard)
		return
	o.ell(HEAD, beard, v(0, 0.85, 2.15), Vector3(1.5, 0.95, 1.0), {k = 0.3, shade = 0.15})
	if b == "long":
		for i in 7:
			var x := -1.35 + i * 0.45
			_lock([[x * 1.15, 1.4, 2.4 - absf(x) * 0.25, 0.42], [x, -0.3, 3.15 - absf(x) * 0.2, 0.46], [x * 0.75, -1.8, 3.3 - absf(x) * 0.15, 0.38], [x * 0.35, -3.0 + absf(x) * 0.6, 3.1, 0.12]], _tone(i), beard)
		if f.get("beard_rings", false):
			var ring := o.mat(&"ring", [Color("#e0b840"), Color("#b08a22"), Color("#7a5414")], VoxelPalette.Surface.METAL)
			o.loft(HEAD, ring, 0, 2, [[h - 2.1, 0, 3.2, 0.72, 0.6], [h - 1.7, 0, 3.2, 0.78, 0.62]])
	elif b == "forked":
		for s: int in [-1, 1]:
			for i in 3:
				var x := s * (0.45 + i * 0.4)
				_lock([[x, 1.3, 2.45 - i * 0.1, 0.42], [x * 1.1, -0.2, 3.05 - i * 0.1, 0.42], [s * 0.95, -1.4, 3.15, 0.34], [s * 1.1, -2.4, 3.05, 0.1]], _tone(i + s), beard)
	else:
		for i in 7:
			var x := -1.5 + i * 0.5
			_lock([[x * 1.1, 1.5, 2.35 - absf(x) * 0.28, 0.4], [x, 0.6, 2.75 - absf(x) * 0.3, 0.42], [x * 0.75, -0.35 + absf(x) * 0.35, 2.75 - absf(x) * 0.25, 0.14]], _tone(i), beard)


## A moustache grows from the lip: rooted in the face from the nose to the corners of the mouth (melted in, so no line
## of shadow parts it from the skin), proud of the lip by a voxel, lit along its top and a step darker underneath.
func _moustache(size: float) -> void:
	o.ell(HEAD, beard, v(0, 2.4, 2.62), Vector3(0.5, 0.22, 0.32), {shade = -0.05, k = 0.5})       # it meets under the nose
	for s: int in [-1, 1]:
		o.ell(HEAD, beard, v(s * 0.75, 2.25, 2.55), Vector3(0.62 * size, 0.26, 0.4), {k = 0.6, shade = 0.0})
		_lock([[s * 0.12, 2.46, 2.98, 0.3 * size], [s * 0.7, 2.32, 2.92, 0.34 * size], [s * 1.25, 1.9, 2.66, 0.26 * size], [s * 1.5, 1.5, 2.42, 0.1]], -0.15, beard)
		o.box(HEAD, beard, v(s * 0.7, 2.08, 2.9), Vector3(0.75 * size, 0.1, 0.4), 0.0, {mode = FigureOps.PAINT, only = beard, shade = 0.35})


# ---------- age, scars, paint ----------

func _skin_marks() -> void:
	var marks: Array = f.get("marks", [])
	var rosy: bool = f.get("rosy", false) or child
	if rosy:
		for s: int in [-1, 1]:
			o.ell(HEAD, blush, v(s * 1.65 * w, 2.8, 2.15), Vector3(0.7, 0.5, 0.8), {mode = FigureOps.PAINT, only = skin, shade = -0.1})
	if old or f.get("wrinkles", false):
		# the brow's lines, crow's feet, and the folds from nose to mouth
		var k := {"a": FigureOps.code(skin, 0.5), "b": FigureOps.code(skin, 0.3)}
		o.stamp(HEAD, 0, -1.5, h + 5.85, 12, 3, FigureOps.codes([".abbbbbbbba.", "............", "..abbbbbba.."], k), 1.5)
		for s: int in [-1, 1]:
			o.stamp(HEAD, 0, 0.75 if s > 0 else -1.75, h + 2.75, 4, 5, FigureOps.codes(["a...", ".a..", ".a..", "..a.", "..b."], k, s < 0), 1.5)
	if f.get("freckles", false) or "freckles" in marks:
		# a warm band over the nose and cheeks; single dots read as dirt at any distance
		o.ell(HEAD, blush, v(0, 3.1, 2.4), Vector3(2.3 * w, 0.4, 1.6), {mode = FigureOps.PAINT, only = skin, shade = -0.45})
	var sc: Color = f.get("scar_colour", Color("#d69a8c"))
	var scar := o.mat(&"scar", [sc, sc.darkened(0.18)], SKIN)
	var sk := {"s": FigureOps.code(scar, 0.0), "d": FigureOps.code(scar, 1.0)}
	if "scar_cheek" in marks or f.get("scar", false):
		# over a beard only its upper end shows; the rest lies under the hair
		var bearded: bool = ["short", "full", "long", "forked"].has(f.get("beard", ""))
		o.stamp(HEAD, 0, 1.75 if bearded else 1.0, h + (3.75 if bearded else 3.25), 3 if bearded else 6, 4 if bearded else 6, FigureOps.codes(["..s", ".ss", "ss.", "s.."], sk) if bearded else FigureOps.codes([".....s", "....ss", "...ss.", "..ss..", ".ss...", ".s...."], sk), 0.5)
	if "scar_brow" in marks:
		o.stamp(HEAD, 0, 1.0, h + 5.75, 3, 5, FigureOps.codes(["..s", "..s", ".sd", ".s.", "..."], sk), 1.0)
		o.stamp(HEAD, 0, 1.25, h + 3.25, 2, 3, FigureOps.codes(["s.", "sd", ".s"], sk), 1.0)
	if "scar_lip" in marks:
		o.stamp(HEAD, 0, -0.75, h + 2.75, 2, 6, FigureOps.codes([".s", "s.", "s.", "sd", ".s", ".s"], sk), 1.5)
	if f.get("burn", false):
		o.ell(HEAD, scar, v(1.9, 2.4, 1.8), Vector3(0.95, 1.1, 1.0), {mode = FigureOps.PAINT, only = skin, pat = FigureOps.FUR, pf = 1.4, ps = 0.8, shade = 0.5})
	if f.get("brand", false):
		o.stamp(HEAD, 0, -2.0, h + 3.0, 3, 3, FigureOps.codes(["s.s", ".s.", "s.s"], {"s": FigureOps.code(lash)}), 1.0)
	if "woad" in marks:
		var wc: Color = f.get("woad_colour", Color("#34507e"))
		var wd := {"w": FigureOps.code(o.mat(&"woad", [wc, wc.darkened(0.2)], SKIN))}
		o.stamp(HEAD, 0, -0.25, h + 6.0, 2, 5, FigureOps.codes(["ww", "ww", "ww", ".w", "w."], wd), 1.0)
		for s: int in [-1, 1]:
			o.stamp(HEAD, 0, 0.75 if s > 0 else -2.25, h + 3.25, 6, 7, FigureOps.codes(["wwwww.", "....ww", ".www..", "...ww.", "..w...", "..ww..", "..w..."], wd, s < 0), 0.5)
	if int(f.get("tattoo", 0)) > 1:
		var tt := {"w": FigureOps.code(o.mat(&"tattoo", [Color("#2a3a4e"), Color("#22303e")], SKIN))}
		for s: int in [-1, 1]:
			o.stamp(HEAD, 0, 1.0 if s > 0 else -2.0, h + 3.0, 4, 5, FigureOps.codes(["w.w.", ".w.w", "w.w.", ".w..", "w..."], tt, s < 0), 0.5)
	if "kohl" in marks:
		var kh := {"k": FigureOps.code(o.mat(&"kohl", [Color("#1a1614"), Color("#2a2320")], SKIN))}
		for s: int in [-1, 1]:
			o.stamp(HEAD, 0, 1.75 if s > 0 else -2.5, h + 4.25, 3, 4, FigureOps.codes(["..k", ".kk", "kk.", "k.."], kh, s < 0), 0.5)
	if f.get("soot", false):
		o.ell(HEAD, skin, v(-1.7, 2.5, 2.2), Vector3(0.8, 0.5, 0.8), {mode = FigureOps.PAINT, only = skin, shade = 1.1})
	if str(f.get("chin", "")) == "cleft" and ["", "none", "stubble", "moustache"].has(f.get("beard", "")):
		o.stamp(HEAD, 0, -0.25, h + 1.5, 2, 2, FigureOps.codes(["aa", "bb"], {"a": FigureOps.code(skin, 0.7), "b": FigureOps.code(skin, 0.45)}), 1.5)


# ---------- the plates: eyes, brows, mouth ----------

## Call last, when hair, beard and hat are in place: the windows open only where the face shows.
func features() -> void:
	_comb()
	if f.get("masked", false):
		return
	var own: Array = [skin, blush, white, stub]
	for extra: StringName in [&"scar", &"woad", &"kohl", &"tattoo"]:
		if o.mats.has(extra):
			own.append(o.mats[extra])
	_eyes(own)
	_brows(own)
	_mouth(own)


## Six cells by five per eye, inner corner half a unit from the middle; the sixth column is the lashes' flick.
func _eyes(own: Array) -> void:
	for s: int in [-1, 1]:
		o.region(HEAD, 0 if s < 0 else 1, 0.5 if s > 0 else -2.0, h + 4.5, 6, 5, 1, 1.2, own)
	var key := {
		"L": FigureOps.code(lash), "l": FigureOps.code(brow_soft) if fem else FigureOps.code(skin, 0.4), "n": FigureOps.code(skin, 0.4),
		"W": FigureOps.code(white), "w": FigureOps.code(white, 1.0), "c": FigureOps.code(blush, 0.5),
		"I": FigureOps.code(iris, -0.6), "J": FigureOps.code(iris, 0.4), "P": FigureOps.code(pupil),
		"k": FigureOps.code(skin, -0.1), "K": FigureOps.code(skin, -0.35, 1), "s": FigureOps.code(skin, 0.2), "S": FigureOps.code(skin, 0.4),
	}
	# columns run from the nose outward: corner, white, iris, iris, white, flick
	var open: Array
	match str(f.get("eyes", "level")):
		"wide":
			open = [".LLLL.", "cwPPwl", "cWPPW.", "cWIJW.", ".ssss."]
		# Open is open. The white of the eye is painted on the floor of the socket, rows 1 to 3; the lash line lies on row 0,
		# over it, never across it: a lash on row 1 left two rows of eye under a lid, which read as half shut and bored
		# (the creator's sheet). The iris is three rows, its top under the lid, the pupil and its light in the middle.
		# Narrow eyes are shorter from corner to corner; heavy and deep ones sit under the brow's shadow.
		"narrow":
			open = [".LLLLl", ".wIJw.", ".WPPW.", ".sJJs.", ".ssss."]
		"heavy":
			open = ["nLLLLl", "cwIJwl", "cWPPW.", ".sJJs.", ".ssss."]
		"deep":
			open = ["nLLLLl", "cwIJw.", "cWPPW.", ".SJJS.", ".SSSS."]
		"close":
			open = ["LLLLl.", "wIJw..", "WPPW..", "sJJs..", ".sss.."]
		_:
			open = ["nLLLLl", "cwIJw.", "cWPPW.", ".wJJw.", ".ssss."]
	if child:
		open = [".LLLL.", "cWPPWl", "cWPPW.", "cWIJW.", ".kkkk."]
	var sets := {
		&"eyes_open": open,
		&"eyes_half": [".kkkk.", ".sSSs.", "LLLLLl", "cWPPW.", ".SssS."],
		&"eyes_shut": [".kkkk.", ".kkkk.", ".ssss.", "LLLLLl", ".ssss."],
	}
	var patch: bool = f.get("eyepatch", false)
	for b: StringName in sets:
		var rows: Array = sets[b]
		for s: int in [-1, 1]:
			var cells := FigureOps.codes(rows, key, s < 0)
			var first := true
			for r in rows.size():
				var at := (rows[r] as String).find("PP")
				if at < 0:
					continue
				var a := at if s > 0 else 4 - at               # left cell of the pair as seen
				if f.get("milky_eye", false) and s > 0:
					cells[r * 6 + a] = FigureOps.code(white, 1.0)
					cells[r * 6 + a + 1] = FigureOps.code(white)
				elif first and r + 1 < rows.size() and (rows[r + 1] as String).contains("J"):
					cells[r * 6 + a + 1] = FigureOps.code(glint)   # the catch of light, on the same side in both eyes
				elif first:
					cells[r * 6 + a + 1] = FigureOps.code(iris)    # a narrowed eye: no light gets in, only its colour
				first = false
			if patch and s > 0:
				cells.fill(0.0)
			o.plate(b, 0 if s < 0 else 1, cells)
	if patch:
		var dark := o.mat(&"patch", [Color("#3a2c24"), Color("#2a201a"), Color("#1c1512"), Color("#120d0b")], VoxelPalette.Surface.WOOD)
		o.ell(HEAD, dark, v(1.2, 3.8, 2.55), Vector3(0.9, 0.8, 0.45))
		o.tube(HEAD, dark, [[1.6, h + 4.4, 2.6, 0.14], [2.5, h + 5.2, 1.2, 0.14], [2.4, h + 5.6, -1.5, 0.14]])
		o.tube(HEAD, dark, [[0.6, h + 4.3, 2.75, 0.14], [-0.8, h + 5.2, 2.75, 0.14], [-2.3, h + 6.0, 1.0, 0.14], [-2.2, h + 5.8, -1.5, 0.14]])


## Brows: eight cells wide, five rows (5.75 down to 4.5). Their height and slope make the mood.
func _brows(own: Array) -> void:
	for s: int in [-1, 1]:
		o.region(HEAD, 2 if s < 0 else 3, 0.25 if s > 0 else -2.25, h + 5.75, 8, 5, 1, 1.2, own)
	var kind: String = f.get("brows", "soft")
	var furrow: bool = str(f.get("brow_set", "level")) == "furrow"
	# the row of each column's lower edge, from the nose outward: a calm, shallow arch unless the person is severe
	var low := [3, 3, 3, 3, 3, 3, 3, 3]
	var thick := 1
	var from := 1
	var to := 6
	match "arched" if child else kind:
		"thick":
			thick = 2
			low = [3, 3, 3, 3, 3, 3, 3, 3]
		"heavy":
			thick = 2
			low = [4, 4, 4, 4, 4, 4, 4, 4]
		"arched":
			low = [2, 2, 2, 2, 2, 2, 2, 3]
	if furrow:
		low = [4, 4, 4, 3, 3, 3, 3, 3]
	var moods := {
		&"brow_rest": [0, 0, 0, 0, 0, 0, 0, 0],
		&"brow_angry": [1, 1, 1, 0, 0, -1, -1, -1],
		&"brow_up": [-1, -1, -1, -1, -1, -1, -1, -1],
		&"brow_sad": [-2, -1, -1, 0, 0, 1, 1, 1],
	}
	for b: StringName in moods:
		var cells := PackedFloat32Array()
		cells.resize(40)
		var was := -1
		for i in range(from, to):
			var r := clampi(int(low[i]) + int(moods[b][i]), 0, 4)
			for t in thick:
				if r - t >= 0 and not (t > 0 and i >= to - 2):
					cells[(r - t) * 8 + i] = FigureOps.code(browm, 0.4 * t)
			if was >= 0 and r != was:
				# the step between two columns is filled in with a half tone, so the line never breaks
				var up := mini(r, was)
				var c := i if r > was else i - 1
				if cells[up * 8 + c] < 1.0:
					cells[up * 8 + c] = FigureOps.code(brow_soft)
			was = r
		if to < 8:
			cells[clampi(int(low[to]) + int(moods[b][to]), 0, 4) * 8 + to] = FigureOps.code(brow_soft)
		if b == &"brow_angry":
			cells[3 * 8] = FigureOps.code(skin, 0.7)       # the crease between them
			cells[4 * 8] = FigureOps.code(skin, 0.7)
		for s: int in [-1, 1]:
			var c2 := cells
			if s < 0:
				c2 = PackedFloat32Array()
				c2.resize(40)
				for r in 5:
					for i in 8:
						c2[r * 8 + i] = cells[r * 8 + 7 - i]
			o.plate(b, 2 if s < 0 else 3, c2)


## The mouth: twelve cells by six, two cells deep so an open mouth has an inside.
func _mouth(own: Array) -> void:
	o.region(HEAD, 4, -1.5, h + 2.75, 12, 6, 2, 1.2, own)
	var key := {
		"u": FigureOps.code(lip, -0.15), "U": FigureOps.code(lip, 1.0, 1), "w": FigureOps.code(lip), "Q": FigureOps.code(lip, -0.2, 1),
		"m": FigureOps.code(line), "n": FigureOps.code(line_soft), "d": FigureOps.code(gap, 0.0, -1), "g": FigureOps.code(blush, 1.2, -1),
		"t": FigureOps.code(gap if f.get("lost_teeth", false) else teeth, 0.0, -1),
		"s": FigureOps.code(skin, 0.6),
	}
	var no := "............"
	var rest: Array
	match str(f.get("mouth", "neutral")):
		"thin":
			rest = [no, no, "..n......n..", "...mmmmmm...", "....ssss....", no]
		"full":
			rest = [no, no, "...uuuuuu...", "...mmmmmm...", "...QQQQQQ...", "....wwww...."]
		"wide":
			rest = [no, no, "..n.uuuu.n..", "...mmmmmm...", "...wwwwww...", "....ssss...."]
		"stern", "frown":
			rest = [no, no, "....uuuu....", "...mmmmmm...", "..n.wwww.n..", "....ssss...."]
		"grim":
			rest = [no, no, no, "..mmmmmmmm..", "..n.wwww.n..", no]
		"smile":
			rest = [no, "..n......n..", "...nuuuun...", "....mmmm....", "....wwww....", "....ssss...."]
		_:
			rest = [no, no, "...nuuuun...", "...mmmmmm...", "....wwww....", "....ssss...."]
	if not ["", "none", "stubble"].has(f.get("beard", "")):
		rest = [no, no, no, "...nnnnnn...", "...wwwwww...", no]        # a line of mouth over the lower lip; the moustache covers the rest
	if child:
		rest = [no, no, "...nuuuun...", "....mmmm....", "....wwww....", no]
	var sets := {
		&"mouth_rest": rest,
		&"mouth_smile": [no, ".s........s.", "..mttttttm..", "...mmmmmm...", "....wwww....", "....ssss...."],
		&"mouth_grim": [no, no, "...uuuuuu...", "..mttttttm..", "..mmmmmmmm..", "...wwwwww..."],
		&"mouth_talk": [no, no, "....uuuu....", "...mddddm...", "...mggggm...", "....wwww...."],
		&"mouth_shout": [no, "....uuuu....", "...mttttm...", "...mddddm...", "...mggggm...", "....wwww...."],
	}
	for b: StringName in sets:
		o.plate(b, 4, FigureOps.codes(sets[b], key))
