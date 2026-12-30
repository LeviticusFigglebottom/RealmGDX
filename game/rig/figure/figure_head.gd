class_name FigureHead
extends RefCounted
## Sculpts a head: skull, cheek, jaw, brow, nose, ears, then hair, beard and age. Eyes, brows and mouth are FaceMesh's; here
## they are only painted on for the meshes seen from afar. Everything comes from one plain dictionary (FigureSpec's face)
## and the numbers FigureFaces makes of it, for the hero and every villager alike, so data decides who a person is.
##
## Sizes are figure units (1/16 m) above the neck joint; a face cell is a quarter of one (1/64 m). A grown head is
## about 6.5 tall from chin to crown and 5.3 wide; the eyes sit at 3.75, which is where VoxelRig puts the eye point.

const HEAD := &"head"
const SKIN := VoxelPalette.Surface.SKIN
static var CLOSE_HATS: Array = ["hood", "pointed_hood", "coif", "kerchief", "wrap", "mail_coif", "helmet", "nasal_helm", "bascinet", "exec_hood"] + FigureGarb.CLOSE      # (where a hat that sits on the hair ends: FigureGarb.RIM)
const STRANDS_ROUND := 4.2         # strands to a radian round the head: about 26, each three cells wide
const TONES: Array[float] = [0.0, 0.45, -0.35, 0.2, -0.2, 0.55, -0.45]

var o: FigureOps
var f: Dictionary
var n: Dictionary                  # FigureFaces.numbers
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
	if not f.has("num"):
		f.num = FigureFaces.numbers(f)
	n = f.num


func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, h + y, z)


func build() -> void:
	fem = str(f.get("sex", "m")) == "f"
	old = str(f.get("age", "adult")) == "elder"
	child = str(f.get("age", "adult")) == "child"
	w = float(n.wide) * (0.97 if child else 1.0)
	_materials()
	_skull()
	if str(f.hat) != "bascinet":
		_nose()
	var loose: bool = ["long", "wild", "curls"].has(f.get("hair_style", ""))      # falls over the ears
	if not bool(f.get("masked", false)):
		_hair()
		if FigureGarb.RIM.has(f.hat):
			# what the hat presses flat: hair over its rim is gone, so none of it can come through the crown
			o.box(HEAD, hair, v(0, float(FigureGarb.RIM[f.hat]) + 5.0, 0), Vector3(9, 5.0, 9), 0.0, {mode = FigureOps.CUT, only = hair})
		_beard()
	if not bool(f.get("masked", false)):
		# the jaw goes down with the lower lip: chin, stubble and beard under the mouth
		o.sway(HEAD, &"lip_low", -1, 1, h + float(n.mouth_y) - 0.1, h + float(n.chin_y) - 0.2, 0.55, v(-2.3, -0.2, 1.0), v(2.3, 2.2, 9), 0.7)
	if not loose and not CLOSE_HATS.has(str(f.hat)):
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
		# bright yellow is straw, not a canary: at noon a fair head of hair glowed (creator sheet 27, the scholar)
		if c.h > 0.09 and c.h < 0.17 and c.s > 0.38 and c.v > 0.5:
			c = Color.from_hsv(lerpf(c.h, 0.105, 0.35), 0.38 + (c.s - 0.38) * 0.55, c.v * 0.92)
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
	stub = o.mat(&"stubble", [base.lerp(br[1], 0.22), base.lerp(br[1], 0.32), (sk[2] as Color).lerp(br[2], 0.36), (sk[3] as Color).lerp(br[2], 0.32)], SKIN)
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
	teeth = o.mat(&"teeth", [Color("#e9dfc8").lerp(base, 0.12).lerp(Color("#b89a62"), 0.45 if old else 0.0)], SKIN)
	o.mat(&"tongue", [Color("#a8483e"), Color("#8a3630"), Color("#5e221f")], SKIN)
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
	# The neck: a column that fills its collar. Its foot is a ball about the joint, so a turned or bowed head turns
	# inside the collar and never swings a stump of neck out through the cloth.
	var nr := neck_r(fem, child, stout) * 0.98 * float(o.physique.get("neck_k", 1.0))      # (a round neck in an eight-sided collar)
	o.ell(HEAD, skin, v(0, 0.0, 0.18), Vector3(nr * 0.66, nr * 0.19, nr * 0.5), {shade = 0.35})
	o.loft(HEAD, skin, 0, 2, [[h + 0.12, 0, -0.33, nr * 0.74, nr * 0.62], [h + 1.0, 0, -0.36, nr, nr * 0.98], [h + 2.0, 0, -0.5, nr * 0.96, nr]], {shade = 0.35})
	if str(f.hat) == "bascinet" or f.get("sealed", false):
		return                         # a closed helm holds no head: nothing of one can show
	var cy := float(n.chin_y)
	var cw := float(n.chin_w)
	var jut := float(n.chin_z)
	var full := float(n.full)
	var hollow := float(n.hollow)
	var ridge := float(n.ridge)
	var tall := float(n.tall)
	# Cranium, then the mask of the face melted into it.
	o.ell(HEAD, skin, v(0, 4.75, -0.35), Vector3(2.66 * w, 2.52 * tall, 2.9))
	o.loft(HEAD, skin, 0, 3, [
		[h + cy, 0, 1.15 + jut * 0.4, cw * w, 1.12],
		[h + cy + 0.7, 0, 0.75 + jut * 0.3, float(n.jaw_w) * w, 1.72],
		[h + 2.55, 0, 0.35, (float(n.cheek_w) - 0.04) * w, 2.2],
		[h + 3.5, 0, 0.4, 2.44 * w, 2.05],
		[h + 4.7, 0, 0.6, float(n.brow_w) * w, 1.96],
		[h + 5.8, 0, 0.42, 2.1 * w, 1.72],
		[h + 6.6, 0, 0.0, 1.3 * w, 1.1]], {k = 0.6})
	# The profile: brow, the dip at the root of the nose, the nose, the mouth standing a little forward, the chin. Each of
	# them stands off the plane of the cheeks.
	var cz := (2.3 if not (fem or child) else (2.11 if fem else 2.02)) + jut
	var cr := 0.36 + cw * 0.3
	o.ell(HEAD, skin, v(0, cy + 0.32, cz), Vector3(cr * 1.2, 0.5, 0.62), {k = 0.6})
	o.ell(HEAD, skin, v(0, cy + 0.04, cz - 1.0), Vector3(cr * 1.1, 0.3, 0.9), {k = 0.4, shade = 0.2})        # under the chin the throat runs back into the neck
	o.ell(HEAD, skin, v(0, float(n.mouth_y) + 0.2, 2.16 - maxf(-jut, 0.0) * 0.2), Vector3(1.05 * w, 0.66, 0.52 if not child else 0.46), {k = 0.7})       # the mouth's own forward curve
	if not child:
		o.ell(HEAD, skin, v(0, lerpf(cy + 0.32, float(n.mouth_y), 0.52), 2.98 + jut * 0.6), Vector3(0.75, 0.15, 0.3), {mode = FigureOps.CUT, k = 0.4})       # the dip under the lip, which makes the chin a chin
	if n.cleft and ["", "none", "stubble", "moustache"].has(str(f.get("beard", ""))):
		o.ell(HEAD, skin, v(0, cy + 0.25, cz + 0.68), Vector3(0.1, 0.34, 0.22), {mode = FigureOps.CUT, k = 0.12})
	for s: int in [-1, 1]:
		var b := float(n.bone)
		if b > 0.02:
			o.ell(HEAD, skin, v(s * 1.66 * w, 2.98, 1.72), Vector3(0.7, 0.42 + b * 0.1, 0.66 + b * 0.24), {k = 0.75, shade = -0.1})
		if full > 0.05:
			o.ell(HEAD, skin, v(s * 1.5 * w, 2.42, 1.62), Vector3(0.62 + full * 0.42, 0.6 + full * 0.3, 0.72 + full * 0.36), {k = 0.8})
		if float(n.jowl) > 0.05:
			o.ell(HEAD, skin, v(s * 1.5 * w, cy + 0.55, 1.3), Vector3(0.5 + float(n.jowl) * 0.4, 0.4 + float(n.jowl) * 0.18, 0.7 + float(n.jowl) * 0.25), {k = 0.7, shade = 0.05})
		if hollow > 0.08 and ["", "none", "stubble", "moustache", "goatee"].has(str(f.get("beard", ""))):
			o.ell(HEAD, skin, v(s * 2.14 * w, 2.1, 2.05), Vector3(0.34 + hollow * 0.14, 0.62, 0.5), {mode = FigureOps.CUT, k = 0.6 + hollow * 0.5})
	if stout > 0.6 or float(n.jowl) > 0.75:
		o.ell(HEAD, skin, v(0, cy + 0.12, 1.0), Vector3(1.6, 0.4, 1.1), {k = 0.6, shade = 0.1})
	# the brow: a ledge over the eyes for everyone (a woman's and a child's softer), with the dip at the root of the nose
	o.ell(HEAD, skin, v(0, 4.84, 2.12 + ridge * 0.6), Vector3(1.95 * w, 0.42, 0.42 + ridge * 0.6), {k = 0.9, shade = 0.1})
	o.ell(HEAD, skin, v(0, 4.42, 2.78 + ridge * 0.6), Vector3(0.34, 0.22, 0.18), {mode = FigureOps.CUT, k = 0.6})
	# Sockets, and the ball of the eye on the floor of them
	for s: int in [-1, 1]:
		var ex := float(n.eye_x)
		o.ell(HEAD, skin, v(s * (ex + 0.02), float(n.eye_y) + 0.03, 2.72), Vector3(float(n.eye_w) + 0.2, 0.62, 0.66), {mode = FigureOps.CUT, k = 0.2})
		var c := FaceMesh.ball(n, s)
		o.ell(HEAD, skin, v(c.x, c.y, c.z), Vector3.ONE * (FaceMesh.R - 0.08), {shade = 0.3})        # FaceMesh lays the white over it
		if float(n.bag) > 0.35:
			o.ell(HEAD, -1, v(s * ex, float(n.eye_y) - 0.72, 2.6), Vector3(0.55, 0.1, 0.8), {mode = FigureOps.PAINT, only = skin, shade = 0.3 * float(n.bag)})     # the line under an old eye


func _nose() -> void:
	var bridge := v(0, 4.38, 2.5)
	var mid := v(0, 3.62 + float(n.nose_l) * 0.35, 2.84 + float(n.nose_z) * 0.6 + float(n.hump))
	var tip := v(0, 2.92 + float(n.nose_l) + float(n.turn) * 0.35, 3.08 + float(n.nose_z) + maxf(float(n.turn), 0.0) * 0.15)
	var tr := float(n.nose_tip)
	var wing := float(n.nose_w)
	var br := float(n.nose_root)
	if f.get("crooked", false):
		mid.x += 0.2
		tip.x -= 0.12
	o.cone(HEAD, skin, mid + Vector3(0, 0.1, -0.5), br, tip + Vector3(0, 0.2, -0.6), tr, {shade = -0.1})      # no daylight under a hooked bridge
	o.cone(HEAD, skin, bridge, br, mid, br * 1.02, {k = 0.35, shade = -0.2})
	o.cone(HEAD, skin, mid, br * 1.02, tip, tr * 0.92, {k = 0.2, shade = -0.2})
	var foot := minf(tip.y - 0.1, h + 2.92 + float(n.nose_l) - 0.06)
	for s: int in [-1, 1]:
		o.ell(HEAD, skin, Vector3(tip.x + s * wing, foot, tip.z - 0.34), Vector3(0.28, 0.25, 0.36), {k = 0.2, shade = 0.05})
		o.ell(HEAD, skin, Vector3(tip.x + s * wing * 0.55, foot - 0.2, tip.z - 0.06), Vector3(0.17, 0.13, 0.24), {mode = FigureOps.PAINT, only = skin, shade = 1.3})      # nostrils
	if f.get("rosy", false):
		o.ell(HEAD, blush, tip + Vector3(0, 0, 0.1), Vector3(0.6, 0.45, 0.6), {mode = FigureOps.PAINT, only = skin, shade = -0.2})


func _ears() -> void:
	var kind: String = f.get("ears", "normal")
	if kind == "hidden":
		return
	var big := (1.2 if kind == "large" else 1.0) * float(n.ear)
	var out := float(n.ear_out)
	for s: int in [-1, 1]:
		var c := v(s * (2.62 * w + 0.08 + out * 0.25), 3.45, -0.2)
		if str(f.get("ear_gone", "")) == ("l" if s > 0 else "r"):      # cut off: the hole, and the healed rim round it
			o.ell(HEAD, skin, c + Vector3(-s * 0.05, -0.1, 0.1), Vector3(0.2, 0.55 * big, 0.4 * big), {k = 0.2, shade = -0.35})
			o.ell(HEAD, blush, c + Vector3(s * 0.15, -0.1, 0.15), Vector3(0.4, 0.34 * big, 0.26 * big), {mode = FigureOps.PAINT, shade = 0.3})
			o.ell(HEAD, blush, c + Vector3(s * 0.15, -0.15, 0.2), Vector3(0.4, 0.15, 0.13), {mode = FigureOps.PAINT, shade = 1.2})
			continue
		o.ell(HEAD, skin, c, Vector3(0.3, 0.88 * big, 0.62 * big), {shade = -0.2, rot = Vector3(0.12, s * (-0.45 - out * 0.7), 0)})
		o.ell(HEAD, skin, c + Vector3(s * 0.1, -0.7 * big, 0.12), Vector3(0.22, 0.28, 0.26), {k = 0.2, shade = -0.1})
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


## A lock of the head's hair is a full, tapering strand that lies half sunk in the hair under it and comes to a point, so a
## head of hair has bulk and a broken outline and not a cap's.
func _blade(pts: Array, shade: float) -> void:
	var mid := v(0, 4.5, -0.35)
	var t: Array = []
	for i in pts.size():
		var p: Array = pts[i]
		var at := v(float(p[0]) * (w if absf(float(p[0])) > 1.0 else 1.0), p[1], p[2])
		var r := maxf(float(p[3]) * 0.98, 0.1)
		at -= (at - mid).normalized() * r * (0.42 if i < pts.size() - 1 else 0.2)
		t.append([at.x, at.y, at.z, r])
	o.tube(HEAD, hair, t, {shade = shade + _band(v(pts[1][0], pts[1][1], pts[1][2])), k = 0.12})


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
	var covered := hat not in FigureGarb.OPEN        # only what shows below a hat
	var hid := hat in CLOSE_HATS
	if hat == "wimple":
		return                                  # it covers all of it: the hair before its edge stood out at the temples as black splinters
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
				o.hang(&"hair_back", HEAD, v(0, 3.4, -3.1), v(0, -3.8, -3.2), Vector3(0, 0, -1), 34.0)
				for m: int in [hair, _tie()]:
					o.sway(HEAD, &"hair_back", m, 1, h + 3.0, h - 1.5, 1.0, v(-1.4, -9, -9), v(1.4, 9, -2.2))
				_plait([[0, 3.6, -3.15], [0, 1.4, -3.45], [0, -1.0, -3.35], [0, -3.6, -3.15]], 0.72, 9)
		"braids":
			_cap(5.5, 1.8, 0.3)
			if not covered:
				_parting()
			if not hid:
				for s: int in [-1, 1]:
					o.hang(&"hair_r" if s < 0 else &"hair_l", HEAD, v(s * 2.4, 3.0, 1.0), v(s * 2.2, -2.4, 2.75), Vector3(s * 0.2, 0, 1), 30.0)
					for m: int in [hair, _tie()]:
						o.sway(HEAD, &"hair_r" if s < 0 else &"hair_l", m, 1, h + 2.4, h - 1.0, 1.0, v(minf(s * 0.8, s * 9.0), -9, 0.4), v(maxf(s * 0.8, s * 9.0), 9, 9))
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
		o.ell(HEAD, hair, mid, reach, {mode = FigureOps.PAINT, only = hair, pat = FigureOps.HAIR, pf = STRANDS_ROUND, ps = 0.28, rot = turn})
		if style != "bald":
			var by := {mode = FigureOps.PAINT, only = hair, pat = FigureOps.HAIR, pf = STRANDS_ROUND, pd = 0.55, rot = turn}
			if hat in FigureGarb.OPEN:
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
		_lock([[s * 2.3, 5.7, 1.0, 0.42], [s * 2.5, 4.8, 0.95, 0.28], [s * 2.5, to_y + 0.9, 0.95, 0.12]], 0.1)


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
	o.hang(&"hair_back", HEAD, v(0, 3.85, -3.5), v(0, -0.3, -3.7), Vector3(0, 0, -1), 42.0)
	for m: int in [hair, _tie()]:
		o.sway(HEAD, &"hair_back", m, 1, h + 3.7, h + 0.8, 1.0, v(-1.6, -9, -9), v(1.6, 9, -3.0))
	for i in 5:
		var x := -0.5 + i * 0.25
		_lock([[x * 0.6, 4.4, -3.5, 0.34], [x * 1.3, 3.2, -4.0, 0.4], [x * 1.5, 1.4, -3.9, 0.34], [x * 0.8, -0.3 + 0.3 * float(i % 2), -3.55, 0.1]], _tone(i))
	o.ell(HEAD, _tie(), v(0, 3.85, -3.75), Vector3(1.0, 0.26, 0.72))       # the cord goes round the hair, not under it


## Long hair: a curtain behind the shoulders, and locks in front of the ears.
func _curtain(y: float) -> void:
	o.hang(&"hair_back", HEAD, v(0, 3.0, -2.6), v(0, y, -3.0), Vector3(0, 0, -1), 26.0)
	o.sway(HEAD, &"hair_back", hair, 1, h + 2.4, h + y, 0.9)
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

## Where a beard would grow, painted: the jaw, round the mouth, up the cheek to the ear. (One loft of it, as it was, ended in
## a straight line across the face.)
func _beard_ground(op: Dictionary) -> void:
	var sp := op.merged({mode = FigureOps.PAINT, only = skin})
	o.loft(HEAD, stub, 0, 3, [[h + 0.75, 0, 1.6, 2.7, 1.7], [h + 1.25, 0, 1.7, 2.8, 1.7], [h + 1.6, 0, 1.8, 2.0, 1.6]], sp)
	o.ell(HEAD, stub, v(0, 1.85, 2.7), Vector3(1.25, 0.72, 1.1), sp)
	for s: int in [-1, 1]:
		o.box(HEAD, stub, v(s * 2.2, 1.6, 1.1), Vector3(1.1, 0.55, 1.5), 0.0, sp.merged({rot = Vector3(0, 0, s * 0.65)}))
		o.box(HEAD, stub, v(s * 2.5, 2.9, 0.85), Vector3(0.5, 1.1, 0.4), 0.0, sp)


func _beard() -> void:
	var b: String = f.get("beard", "")
	if b in ["", "none"]:
		return
	if b == "stubble":
		_beard_ground({pat = FigureOps.STUBBLE, ps = 0.25})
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
	var low := {"long": -3.0, "forked": -2.4}.get(b, -0.9) as float
	o.hang(&"beard_tip", HEAD, v(0, 1.0, 2.2), v(0, low - 0.6, 3.0), Vector3(0, 0, 1), 24.0)
	o.sway(HEAD, &"beard_tip", beard, 1, h + 0.8, h + low, 0.95)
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
	var base: Color = f.skin[1]
	if f.get("freckles", false) or "freckles" in marks:
		# a warm band over the nose and cheeks; the freckles themselves are FaceMesh's
		o.ell(HEAD, blush, v(0, 3.05, 2.4), Vector3(2.2 * w, 0.42, 1.6), {mode = FigureOps.PAINT, only = skin, shade = -0.35})
	if f.get("pocks", false):
		o.ell(HEAD, skin, v(0, 2.4, 2.3), Vector3(2.4 * w, 1.0, 1.6), {mode = FigureOps.PAINT, only = skin, pat = FigureOps.SPECKS, ps = 0.55})
	if f.get("weathered", false):
		o.ell(HEAD, blush, v(0, 3.05, 2.3), Vector3(2.3 * w, 0.5, 1.6), {mode = FigureOps.PAINT, only = skin, shade = 0.25})
	if f.get("spots", false):
		var sp := o.mat(&"age_spot", [base.lerp(Color("#7a4a2a"), 0.3), base.lerp(Color("#7a4a2a"), 0.4)], SKIN)
		o.ell(HEAD, skin, v(0, 6.2, 0.6), Vector3(2.6 * w, 1.2, 2.4), {mode = FigureOps.PAINT, only = skin, pat = FigureOps.SPECKS, mat2 = sp})
	if f.get("shadow", false):
		_beard_ground({shade = -0.7})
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


# ---------- what is left of eyes, brows and mouth ----------

## Call last, when hair, beard and hat are in place: combs the hair, and paints the resting face for the far meshes, where a
## cell is as big as an iris.
func features() -> void:
	_comb()
	if f.get("eyepatch", false) and not bool(f.get("sealed", false)):
		_patch()
	if str(f.hat) == "bascinet" or f.get("sealed", false):
		return
	var near := o.list
	o.list = PackedFloat32Array()
	var paint := {mode = FigureOps.PAINT, only = white}
	var ey := h + float(n.eye_y)
	for s: int in [-1, 1]:
		var x := s * float(n.eye_x)
		o.box(HEAD, white, Vector3(x, ey, 2.6), Vector3(float(n.eye_w) + 0.05, 0.6, 1.2), 0.0, {mode = FigureOps.PAINT, only = skin})
		o.box(HEAD, iris, Vector3(x, ey, 2.6), Vector3(0.24, 0.5, 1.2), 0.0, paint.merged({shade = 0.6}))
		o.box(HEAD, skin, Vector3(x, ey + float(n.eye_up) * 0.9 + 0.5, 2.6), Vector3(1.0, 0.5, 1.2), 0.0, {mode = FigureOps.PAINT, only = white})
		o.box(HEAD, lash, Vector3(x, ey + float(n.eye_up) * 0.9, 2.6), Vector3(float(n.eye_w), 0.13, 1.2), 0.0, {mode = FigureOps.PAINT, only = white})
		o.box(HEAD, skin, Vector3(x, ey - float(n.eye_lo) - 0.45, 2.6), Vector3(1.0, 0.45, 1.2), 0.0, {mode = FigureOps.PAINT, only = white})
	if not bool(f.get("masked", false)):
		for s: int in [-1, 1]:
			var x0 := 0.0 if n.one_brow else float(n.brow_x)
			o.box(HEAD, browm, Vector3(s * (x0 + float(n.brow_x) + float(n.brow_l)) * 0.5, ey + float(n.brow_y) + 0.05, 2.6), Vector3((float(n.brow_x) + float(n.brow_l) - x0) * 0.5, maxf(float(n.brow_h), 0.13), 1.4), 0.0, {mode = FigureOps.PAINT, only = skin})
		o.box(HEAD, line_soft, v(0, float(n.mouth_y), 2.9), Vector3(float(n.mouth_w), 0.14, 0.9), 0.0, {mode = FigureOps.PAINT, only = skin})
	o.far = o.list
	o.list = near


func _patch() -> void:
	# Leather of its own brown, lighter than black hair and beard, so that one reads it for what it is on any head.
	var strap := o.mat(&"patch_strap", [Color("#4e3220"), Color("#482d1c"), Color("#412818"), Color("#392314")], VoxelPalette.Surface.WOOD)
	var hide := o.mat(&"patch", [Color("#8a5c3a"), Color("#6b452a"), Color("#4d301d"), Color("#352012")], VoxelPalette.Surface.WOOD)
	var at := v(float(n.eye_x), float(n.eye_y) - 0.12, 2.42)
	# One strap right round the head, over fringe and temple alike: from above the far ear across the brow and the patch, under the near
	# ear to the nape. (Two thin cords sank into the hair and came out again in bits.) A hat lies over it.
	# A hat is no thicker than the strap, which came through a kerchief in dashes and lay on top of a cap: under a hat it lies flat.
	var flat := not FigureGarb.OPEN.has(str(f.hat))
	for under: int in [skin, hair]:
		o.box(HEAD, strap, v(0.0, float(n.eye_y) + 0.62, 0.0), Vector3(6.0, 0.16, 6.0), 0.0, {mode = FigureOps.PAINT if flat else FigureOps.SHELL, thick = 0.2, only = under, rot = Vector3(0.0, 0.0, -0.42)})
	# the patch over it: a rounded piece with a sewn rim, a shade darker, and the leather standing out in the middle
	o.ell(HEAD, strap, at, Vector3(1.02, 0.98, 0.42))
	o.ell(HEAD, hide, at + Vector3(0.0, 0.0, 0.08), Vector3(0.8, 0.76, 0.52))
