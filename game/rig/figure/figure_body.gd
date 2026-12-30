class_name FigureBody
extends RefCounted
## Sculpts everything below the chin of a FigureSpec: legs, trunk, skirts, arms, hands and the clothes on them, plus
## the armour of a gear kit. FigureHead does the face, FigureGear the hats and the things people carry.
##
## Every bone is sculpted on its own with round joints that overlap the next bone, so a bent elbow or a stride never
## opens a gap. Cloth that hangs round the legs is split down the middle, half on each thigh and shin, so it walks
## with the legs. Frame and sizes: FigureOps (1 unit = 1/16 m, x = 0 in the middle, right hand at -x).

const TORSO := &"torso"
const HIPS := &"hips"
const SKIRT := &"skirt"

var o: FigureOps
var s: Dictionary                  # the FigureSpec
var ty := 8.0                      # the hem row: the trunk's lower edge
var tt := 18.0                     # the neck joint
var half := 5.5                    # shoulder joint from the middle
var knee := 5.0
var elbow := 15.0
var wrist := 13.0
var az := 0.5                      # depth of the arms
var fem := false
var child := false
var old := false
var st := 0.0                      # -1 lean .. 1 stout
var kw := 1.0                      # trunk width against the reference (tw 11)
var limb := 1.0                    # limb girth
var fold := 0.0
var capes: Array = []              # what over_shoulders() laid there, for test_shoulder_cloth
static var planted_short := false  # test_shoulder_cloth: as they were cut before 25 December
var hems := {}                     # cloth -> where its skirt ends
var garb: FigureGarb


func _init(ops: FigureOps, spec: Dictionary) -> void:
	o = ops
	s = spec
	var j: Dictionary = s.joints
	ty = float(s.ty)
	tt = (j[&"head"] as Vector3).y
	half = (j[&"upper_arm_l"] as Vector3).x
	knee = (j[&"lower_leg_l"] as Vector3).y
	elbow = (j[&"lower_arm_l"] as Vector3).y
	wrist = (j[&"hand_l"] as Vector3).y
	az = (j[&"hand_l"] as Vector3).z
	fem = str(s.sex) == "f"
	child = str(s.age) == "child"
	old = str(s.age) == "elder"
	st = float(s.stout)
	kw = (1.0 + (half - 5.5) * 0.15) * float(o.physique.get("broad", 1.0))      # (broad shoulders are the trunk's; the neck on them is the head's)
	garb = FigureGarb.new(self)
	for side: int in [-1, 1]:
		o.heads[StringName("upper_arm" + ("_r" if side < 0 else "_l"))] = [Vector3(side * (half - 0.95), tt - 1.5, az * 0.4), Vector3(side * (half - 0.2), elbow, az)]
	limb = clampf(1.0 + st * 0.09 + (half - 5.5) * 0.07, 0.8, 1.2) * (0.94 if fem else 1.0) * (0.84 if child else 1.0)


func m(role: StringName) -> int:
	return int(s.mats.get(role, s.mats.get(&"tunic", 0)))


func has(role: StringName) -> bool:
	return s.mats.has(role)


func piece(k: String, fallback: Variant = null) -> Variant:
	return (s.pieces as Dictionary).get(k, fallback)


func build() -> void:
	_cloak()
	_skirts()
	_legs()
	_trunk()
	_arms()
	_hands()
	garb.legs()
	garb.cloth()
	var cloaked: bool = ["cloak", "fur_cloak"].has(s.over)
	if cloaked:
		_armour()                    # a cloak goes over mail and plate (they were drawn across its shoulders)
	_overs()
	if not cloaked:
		_armour()
	_cloak_arms()
	garb.over()
	if not garb.has("broad_belt"):
		_belt()


## A fold of cloth: a soft ridge from a to b. Folds are placed where cloth bunches (elbow, waist), never sprinkled.
## A fold is a drawn line in the cloth, where cloth does fold: it never breaks the plane it lies on.
func _fold(bone: StringName, mat: int, a: Vector3, b: Vector3, r := 0.17) -> void:
	o.cone(bone, mat, a, r, b, r * 0.45, {mode = FigureOps.PAINT, shade = 0.3})


# ---------- legs ----------

func _legs() -> void:
	var kind: String = s.garb
	var bare := not has(&"boot")
	var bare_shin: bool = kind in ["kilt", "wrap_skirt"] or s.get("bare_legs", false) or (kind == "dress" and not has(&"trous"))
	var r := minf(limb, 0.96) if bare_shin else limb        # (a bare knee must stay inside its own skirt)
	var seat := 1.0 if o.cloth.is_empty() else 0.8          # under a skirt: in a wide stance it came through the cloth behind
	for side: int in [-1, 1]:
		var b := "_r" if side < 0 else "_l"
		var up := StringName("upper_leg" + b)
		var lo := StringName("lower_leg" + b)
		var ft := StringName("foot" + b)
		var x := (s.joints[up] as Vector3).x
		var tm := m(&"trous")
		var leg := {shade = 0.1}
		o.loft(up, m(&"skin") if bare_shin else tm, 0, 2, [[knee, x, 0.0, 1.02 * r, 1.12 * r], [knee + 0.25, x, 0.0, 1.18 * r, 1.3 * r], [knee + 0.5, x, 0.02, 1.22 * r, 1.34 * r], [ty - 1.2, x * 0.94, 0.0, 1.55 * r * (seat + 1.0) * 0.5, 1.74 * r * (seat + 1.0) * 0.5], [ty + 0.9, x * 0.8, -0.1, 1.6 * r * seat, 1.8 * r * seat]], leg)
		var sm := m(&"skin") if bare_shin else tm
		var shin := {shade = 0.1} if bare_shin else leg
		o.loft(lo, sm, 0, 2, [[1.7, x, 0.0, 0.88 * r, 0.98 * r], [2.6, x, -0.02, 0.92 * r, 1.04 * r], [knee - 1.0, x, -0.16, 1.2 * r, 1.36 * r], [knee - 0.2, x, 0.0, 1.16 * r, 1.28 * r], [knee + 0.05, x, 0.0, 0.9 * r, 1.0 * r]], shin)
		# the knee is round, as the elbow is: on some builds the thigh ended 9 cm under a bent knee
		o.cone(lo, sm, Vector3(x, knee, 0.0), 1.19 * r, Vector3(x, knee - 0.12, 0.0), 1.19 * r, shin.merged({fz = 1.09}))
		if bare_shin:
			o.ell(lo, sm, Vector3(x, knee + 0.05, 0.85 * r), Vector3(0.7, 0.75, 0.6) * r, {k = 0.3, shade = -0.1})
		_foot(ft, lo, x, side, bare)
		if float(s.patches) > 1 and float(side) < 0:
			o.box(up, m(&"rag"), Vector3(x + 0.2, knee + 1.3, 1.3), Vector3(0.75, 0.7, 0.9), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = 0.1})


func _foot(ft: StringName, lo: StringName, x: float, side: int, bare: bool) -> void:
	var r := limb
	var out := side * 0.12
	if bare:
		var sk := m(&"skin")
		# the ankle goes up into the trouser leg narrower than its hem (0.88 by 0.98 at 1.7), so no skin stands on the cloth
		o.cone(ft, sk, Vector3(x, 2.1, -0.04), 0.7 * r, Vector3(x, 0.9, -0.35), 0.82 * r)
		o.ell(ft, sk, Vector3(x + out, 0.62, 0.75), Vector3(0.98 * r, 0.68, 1.75), {k = 0.4})
		o.box(ft, sk, Vector3(x + out, 0.1, 0.4), Vector3(0.85 * r, 0.12, 1.7), 0.1, {k = 0.3, shade = 0.4})
		for i in 4:
			o.ell(ft, sk, Vector3(x + out - 0.62 * side + side * i * 0.42, 0.34, 2.3 - i * 0.12), Vector3(0.25, 0.28, 0.42), {shade = 0.2 * (i % 2)})
		if s.wounds.get("frostbite", false):
			o.box(ft, o.mat(&"frost", [Color("#3a3238"), Color("#2a242a"), Color("#1c181e")], VoxelPalette.Surface.SKIN), Vector3(x, 0.4, 2.4), Vector3(1.4, 0.6, 0.45), 0.0, {mode = FigureOps.PAINT})
		return
	var bt := m(&"boot")
	var top: int = piece("boots", 2)                   # 1 shoe, 2 ankle boot, 3 tall boot
	var plated: bool = piece("plate", false)
	if s.clogs:
		o.ell(ft, bt, Vector3(x + out, 0.85, 0.7), Vector3(1.2 * r, 0.95, 2.1))
		o.box(ft, bt, Vector3(x + out, 0.2, 0.45), Vector3(1.0 * r, 0.22, 1.9), 0.1, {k = 0.2, shade = 0.5})
		o.cone(ft, m(&"trous"), Vector3(x, 2.1, -0.1), 0.86 * r, Vector3(x, 1.2, -0.3), 0.8 * r, {shade = 0.3})
		return
	o.cone(ft, bt, Vector3(x, 2.2, -0.08), 0.98 * r, Vector3(x, 1.0, -0.3), 0.98 * r, {shade = 0.1})
	o.ell(ft, bt, Vector3(x + out, 0.8, 0.62), Vector3(0.94 * r, 0.76, 1.62), {k = 0.35})
	# sole and heel
	o.box(ft, bt, Vector3(x + out, 0.16, 0.5), Vector3(0.88 * r, 0.16, 1.64), 0.12, {shade = 1.0})
	o.box(ft, bt, Vector3(x, 0.3, -0.72), Vector3(0.78 * r, 0.3, 0.46), 0.1, {shade = 1.0})
	# the seam over the instep
	o.box(ft, -1, Vector3(x + out, 1.2, 1.0), Vector3(1.4, 0.13, 0.12), 0.0, {mode = FigureOps.PAINT, shade = 0.6, rot = Vector3(0.6, 0, 0)})
	if plated:
		return
	if top >= 2:
		var y1 := 3.35 if top == 2 else minf(4.35, knee - 0.5)
		o.loft(lo, bt, 0, 2, [[1.8, x, 0.0, 1.04 * r, 1.12 * r], [y1 - 0.6, x, -0.1, 1.2 * r, 1.34 * r], [y1, x, -0.12, 1.28 * r, 1.45 * r]], {shade = 0.05})
		# the cuff, folded over
		o.loft(lo, bt, 0, 2, [[y1 - 0.55, x, -0.12, 1.42 * r, 1.6 * r], [y1, x, -0.12, 1.38 * r, 1.54 * r]], {shade = -0.45})
		if top >= 3:
			# a strap and its buckle round the ankle
			o.loft(lo, bt, 0, 2, [[2.35, x, -0.02, 1.2 * r, 1.3 * r], [2.7, x, -0.02, 1.2 * r, 1.3 * r]], {shade = 0.8})


# ---------- skirts: a tunic's hem, a dress, a robe, a kilt ----------

## Cloth round both legs from the waist to `hem`, `flare` wider at the bottom than at the hips. One piece on a bone of its
## own (SKIRT), hung on eight panels that the legs push from inside (FigureCloth): no stride opens it. Of two, one over the
## other, draw the outer first: the inner fills what is left.
func skirt(mat: int, hem: float, flare: float, grow := 0.0, opt := {}) -> void:
	var rx := (3.62 + grow) * kw + st * 0.25 + (0.12 if fem else 0.0)
	var rz := 2.42 + grow + st * 0.3
	var span := maxf(ty - hem, 1.0)
	hems[mat] = hem
	var at := func(y: float) -> Array:
		var t := clampf((ty - y) / span, 0.0, 1.0)
		return [y, 0.0, 0.0 - t * 0.12, rx + flare * t, rz + flare * 0.85 * t]
	var op := {pat = FigureOps.PLEATS, pf = 11.0, ps = 0.3, pd = 0.12}
	op.merge(opt, true)
	o.loft(SKIRT, mat, 0, 2, [at.call(hem), at.call((hem + ty) * 0.5), at.call(ty), [ty + 1.3, 0.0, -0.05, rx - 0.35, rz - 0.3]], op)
	var low: Array = at.call(hem)
	var top: Array = at.call(ty)
	o.loft(SKIRT, mat, 0, 2, [[hem - 0.5, 0, low[2], float(low[3]) - 0.9, float(low[4]) - 0.85], [ty, 0, 0, float(top[3]) - 0.9, float(top[4]) - 0.85], [ty + 1.6, 0, 0, rx - 1.05, rz - 1.0]], {mode = FigureOps.CUT, shade = 1.5})
	_hem(SKIRT, hem, true)
	# what the panels are cut to: the widest of them all, the longest hem
	var ring := knee + 0.3 if hem < knee - 0.4 else (hem + ty) * 0.5
	var k: Array = at.call(ring)
	var was: Array = o.cloth
	if was.is_empty():
		o.cloth = [ty + 0.45, ring, hem, [top[3], top[4]], [k[3], k[4]], [low[3], low[4]], 1.3 * limb]
	else:
		if hem < float(was[2]):
			was[1] = ring
			was[2] = hem
		for e: Array in [[3, top], [4, k], [5, low]]:
			was[e[0]] = [maxf(was[e[0]][0], e[1][3]), maxf(was[e[0]][1], e[1][4])]


## Cloth that hangs over the skirt in front or behind only (an apron, a tabard): cut from a skirt of its own.
func _fall(mat: int, half_w: float, hem: float, flare: float, front: bool, back: bool, opt := {}) -> void:
	skirt(mat, hem, flare, 0.34, {pd = 0.0, ps = 0.2}.merged(opt, true))
	for side: int in [-1, 1]:
		o.box(SKIRT, mat, Vector3(side * (half_w + 10.0), 5.0, 0), Vector3(10.0, 12.0, 14.0), 0.0, {mode = FigureOps.CUT, only = mat})
	for z: float in ([] if front and back else ([-7.0] if front else [7.0])):
		o.box(SKIRT, mat, Vector3(0, 5.0, z - signf(z) * 0.6), Vector3(14.0, 12.0, 7.0), 0.0, {mode = FigureOps.CUT, only = mat})


## The last finger of cloth, dark with the road; trimmed when the garment has a trim colour of its own.
func _hem(bone: StringName, y: float, last: bool) -> void:
	if not last:
		return
	if s.hem_trim:
		o.box(bone, m(&"trim"), Vector3(0, y + 0.62, 0), Vector3(9, 0.22, 9), 0.0, {mode = FigureOps.PAINT, shade = 0.1})
	o.box(bone, -1, Vector3(0, y + 0.15, 0), Vector3(9, 0.22, 9), 0.0, {mode = FigureOps.PAINT, shade = 0.55})


## An apron hangs well below the knee. Ending at the knee it had nothing to fall with when its wearer sat down: it stood out over
## the lap like a board.
func _apron_hem() -> float:
	return maxf(knee - 2.2, 1.9)


func _skirts() -> void:
	var over: String = s.over
	# two skirts, one over the other: the inner one hangs close and plain, or its folds come through
	var under := garb.has("apron_dress") or float(s.get("coat_hem", 0.0)) > 0.0
	var inner := {pd = 0.0, ps = 0.15}
	var hang := 1.35 if ["dress", "robe"].has(str(s.garb)) else 0.6
	match over:
		"apron", "leather_apron":
			var to := _apron_hem()
			if str(s.garb) == "tunic":
				# as steep as the tunic under it, or the tunic's hem comes through
				var th: float = minf(float(piece("hem", ty - 2.1)), knee + 0.1 if fem else 99.0)
				hang = (0.85 if fem else 0.5) * (ty - to) / maxf(ty - th, 1.0) / 0.75 * 1.05
			_fall(m(&"over") if has(&"over") else m(&"linen"), 3.0, to, hang * 0.75, true, false)
		"tabard":
			_fall(m(&"over"), 2.75, _tabard_hem(), hang * 0.7, true, true)
	if garb.has("apron_dress"):
		skirt(m(&"over"), 2.9, 1.45, 0.4)
	var long: float = s.get("coat_hem", 0.0)
	if over in ["coat", "wrap_coat"] and (str(s.garb) == "tunic" or long > 0.0):
		skirt(m(&"over"), long if long > 0.0 else knee + 0.2, 0.85 if long <= 0.0 else 1.6, 0.12 if long <= 0.0 else 0.42)
		if over == "coat":
			# open down the front
			for b: StringName in [SKIRT]:
				o.box(b, m(&"over"), Vector3(0, ty - 4.0, 3.4), Vector3(0.55 if long <= 0.0 else 0.75, 5.0, 2.6), 0.0, {mode = FigureOps.CUT, shade = 1.0})
	match s.garb as String:
		"robe":
			skirt(m(&"tunic"), 1.3, 0.7 if under else 1.1, 0.0, inner if under else {})
		"dress":
			skirt(m(&"tunic"), 1.7 if not child else 2.4, 0.85 if under else 1.35, 0.0, inner if under else {pf = 12.0})
		"kilt", "wrap_skirt":
			var g := m(&"skirt") if has(&"skirt") else m(&"tunic")
			if str(s.garb) == "kilt":
				skirt(g, knee + 0.8, 0.7, 0.0, {pat = FigureOps.PLAID, pf = 0.62, ps = 0.2, pd = 0.05, mat2 = m(&"trim") if has(&"trim") else -1})
			else:
				skirt(g, knee + 0.6, 0.75)
		_:
			if not over in ["coat", "wrap_coat"] and not bool(piece("plate", false)):
				var hem: float = piece("hem", ty - 2.1)
				skirt(m(&"tunic"), hem if not fem else minf(hem, knee + 0.1), 0.5 if not fem else 0.85, 0.16)
	# where the hem of what is under it comes flush with an apron or a tabard it is the apron one sees: no dark slit in it
	if over in ["apron", "leather_apron", "tabard"]:
		var on := m(&"over") if has(&"over") else m(&"linen")
		var wide := 2.7 if over == "tabard" else 2.95
		var low := _tabard_hem() if over == "tabard" else _apron_hem()
		for z: float in ([1.0, -1.0] if over == "tabard" else [1.0]):
			o.box(SKIRT, on, Vector3(0, (ty + 1.0 + low + 0.5) * 0.5, z * 8.0), Vector3(wide, (ty + 1.0 - low - 0.5) * 0.5, 7.0), 0.0, {mode = FigureOps.PAINT})


# ---------- trunk ----------

## The trunk's sections from hip to neck: [y, cx, cz, rx, rz]. `grow` adds thickness for what is worn over it.
func trunk(grow := 0.0) -> Array:
	var h := tt - ty
	var nk := neck() + 0.12
	var rows: Array
	if child:
		rows = [[ty + 1.6, 0, 0.05, 2.7, 2.0], [ty + 0.45 * h, 0, 0.12, 2.6, 2.0], [tt - 1.9, 0, 0.0, 2.45, 1.75], [tt - 0.9, 0, -0.1, 2.0, 1.4], [tt + 0.05, 0, -0.2, nk, nk * 0.96]]
	elif fem:
		rows = [[ty + 1.6, 0, 0, 3.3, 2.1], [ty + 0.42 * h, 0, 0.0, 2.75, 1.8], [tt - 4.0, 0, 0.12, 3.35, 2.2], [tt - 2.0, 0, -0.02, 3.7, 1.9], [tt - 1.1, 0, -0.12, 2.7, 1.5], [tt + 0.05, 0, -0.2, nk, nk * 0.96]]
	else:
		rows = [[ty + 1.6, 0, 0, 3.4, 2.15], [ty + 0.4 * h, 0, 0.0, 3.3, 2.08], [tt - 3.8, 0, 0.1, 3.95, 2.42], [tt - 2.0, 0, -0.02, 4.25, 2.2], [tt - 1.1, 0, -0.12, 3.2, 1.75], [tt + 0.05, 0, -0.2, nk, nk * 0.96]]
	if str(s.age) == "youth" and not fem:
		# not yet grown: straight from hip to armpit, the shoulders still narrow
		for e: Array in [[1, 3.15, 1.95], [2, 3.4, 2.05], [3, 3.6, 1.85]]:
			rows[e[0]][3] = e[1]
			rows[e[0]][4] = e[2]
	for i in rows.size():
		var r: Array = rows[i]
		var low := 1.0 - float(i) / float(rows.size() - 1)     # weight gathers at the waist
		if i == rows.size() - 1:
			break                                            # the neck is the neck, whoever wears it
		r[3] = float(r[3]) * (kw if not child else 1.0) + grow + st * (0.35 * low + 0.1)
		r[4] = float(r[4]) + grow + st * (0.5 * low + 0.08)
		if old and i >= 2:
			r[2] = float(r[2]) + 0.18 * float(i - 1) * 0.5   # the years bend a back
	return rows


## The slope from the neck into the sleeve: it ends in the very ball the upper arm turns in, so the line runs on without a
## step and no gap opens however the arm is held (ShoulderJoint keeps the arm in it). Laid out on the body itself, for trunk and arm are scaled apart.
func _shoulder(side: int, mat: int, r: float, op := {}) -> void:
	var up := StringName("upper_arm" + ("_r" if side < 0 else "_l"))
	var a := o._at(TORSO, Vector3(side * 1.2, tt - 0.95, -0.15))
	var b := o._at(up, (o.heads[up] as Array)[0])
	var rb := r * 0.98 * o._by(up, tt - 1.5, 0.1).x
	var body := o.physique
	o.physique = {}
	o.cone(TORSO, mat, a, 0.78 if not child else 0.62, b, rb, op)
	o.physique = body


## The rise of the back behind the neck: how far under the joint it is centred (and nearly as high), how far behind the
## neck's middle, and how wide and deep, the last three in neck widths.
static var NAPE := Vector4(0.2, 0.9, 2.0, 1.3)


## Half the width of the neck in the trunk's own units.
func neck() -> float:
	return FigureHead.neck_r(fem, child, st) * 0.67


func _trunk() -> void:
	var bare_chest := not has(&"tunic")
	var cm := m(&"skin") if bare_chest else m(&"tunic")
	var op := {}
	var plated: bool = piece("plate", false)           # under a breastplate there is only what holds the rest together
	o.loft(TORSO, cm, 0, 3, trunk(-0.5 if plated else 0.0), op)
	# the shoulders run from the neck into the sleeves
	for side: int in ([] if plated else [-1, 1]):
		_shoulder(side, cm, limb)
	if not plated:
		# the back climbs to the neck as the muscle under it does, by the neck's own width: a head thrown back (a rider's)
		# lays its nape on cloth and not out over the rim
		var nk := neck()
		o.ell(TORSO, cm, Vector3(0, tt - NAPE.x, -0.2 - nk * NAPE.y), Vector3(nk * NAPE.z, NAPE.x + 0.08, nk * NAPE.w), {k = 0.3})
		# and it runs down into the back: left as a ledge, its underside was a dark slot across the shoulders from behind
		o.ell(TORSO, cm, Vector3(0, tt - NAPE.x - 0.85, -0.2 - nk * NAPE.y * 1.05), Vector3(nk * NAPE.z * 0.95, 0.8, nk * NAPE.w * 0.9), {k = 0.2})
	if not bool(bare_chest) and not bool(child) and not bool(s.belly) and not bool(plated) and int(piece("jerkin", -1)) < 0:
		for side: int in [-1, 1]:
			var at := ty + 0.4 * (tt - ty)
			_fold(TORSO, cm, Vector3(side * 0.7, at - 0.75, 2.0), Vector3(side * 1.5, at + 0.9, 2.1))
			_fold(TORSO, cm, Vector3(side * 1.9, at - 0.8, 1.85), Vector3(side * 2.9, at + 0.5, 1.65))
	if child or plated:
		pass
	elif fem:
		for side: int in [-1, 1]:
			o.ell(TORSO, cm, Vector3(side * 1.45 * kw, tt - 3.75, 1.45), Vector3(1.35, 1.2, 0.95), {k = 0.7})
	else:
		for side: int in [-1, 1]:
			o.box(TORSO, cm, Vector3(side * 1.75 * kw, tt - 3.1, 1.75), Vector3(1.6, 1.15, 0.85), 0.7, {k = 0.6, shade = -0.1 if bare_chest else 0.0})
	if s.belly:
		# a paunch: it hangs over the belt, low and forward
		o.loft(TORSO, cm, 0, 3, [[ty + 1.9, 0, 0.75, 2.8 * kw, 1.9], [ty + 3.4, 0, 1.0, 3.2 * kw, 2.25], [ty + 5.6, 0, 0.85, 3.0 * kw, 2.0], [tt - 2.2, 0, 0.3, 2.4 * kw, 1.7]], op.merged({k = 0.5}))
		o.loft(HIPS, cm, 0, 3, [[ty + 0.6, 0, 0.6, 2.7 * kw, 1.75], [ty + 2.9, 0, 0.95, 3.1 * kw, 2.15]], op.merged({k = 0.4}))
	# hips
	var hx := (3.62 if fem else 3.45) * (kw if not child else 0.82) + st * 0.3
	var hz := (2.2 if not child else 1.85) + st * 0.35
	var hm := m(&"trous") if bare_chest else cm
	o.loft(HIPS, hm, 0, 3, [[ty - 1.1, 0, 0, hx * 0.76, hz * 0.8], [ty + 0.4, 0, 0, hx, hz], [ty + 1.7, 0, 0, hx * 0.96, hz * 0.97], [ty + 2.5, 0, 0, hx * 0.78, hz * 0.8]])
	if bare_chest:
		# collar bones, the line of the belly
		for side: int in [-1, 1]:
			o.tube(TORSO, m(&"skin"), [[side * 0.5, tt - 0.95, 1.6, 0.16], [side * 2.4, tt - 0.75, 1.35, 0.16]], {shade = -0.2})
		o.box(TORSO, -1, Vector3(0, tt - 4.6, 2.4), Vector3(0.14, 2.2, 1.0), 0.0, {mode = FigureOps.PAINT, shade = 0.5})
		if fem:
			o.box(TORSO, m(&"trous"), Vector3(0, tt - 3.8, 0), Vector3(9, 1.25, 9), 0.0, {mode = FigureOps.SHELL, thick = 0.26, pat = FigureOps.ROWS, pf = 1.2, ps = 0.4})
		if s.wounds.get("chest_scar", false):
			o.tube(TORSO, o.mat(&"scar", [Color("#d69a8c"), Color("#b07a6c")], VoxelPalette.Surface.SKIN), [[-1.4, tt - 2.0, 2.45, 0.2], [0.4, tt - 3.3, 2.75, 0.22], [1.6, tt - 4.6, 2.35, 0.2]])
		return
	if s.smock:
		o.box(TORSO, -1, Vector3(0, tt - 3.0, 2.2), Vector3(2.3, 1.1, 1.4), 0.0, {mode = FigureOps.PAINT, pat = FigureOps.QUILT, pf = 1.1, ps = 0.8, shade = 0.1})
	if not plated and int(piece("jerkin", -1)) < 0:
		_cut_of_cloth(cm)
	_collar_cut(cm)
	if float(s.patches) > 0:
		o.box(TORSO, m(&"rag"), Vector3(-2.1, ty + 4.6, 2.0), Vector3(0.8, 0.8, 1.4), 0.0, {mode = FigureOps.SHELL, thick = 0.26})
		if float(s.patches) > 2:
			o.box(TORSO, m(&"rag"), Vector3(2.0, tt - 4.0, -2.0), Vector3(0.9, 0.7, 1.4), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = 0.3})


## How the shirt was cut, so that no tunic is one flat colour: a yoke over the shoulders with a band under it, side panels
## of a darker weave, or a placket down the front. Which one goes with the person.
func _cut_of_cloth(cm: int) -> void:
	var band := m(&"trim") if has(&"trim") else cm
	var lift := 0.2 if has(&"trim") else -0.75
	var paint := {mode = FigureOps.PAINT, only = cm}
	match int(s.cut) % 3:
		0:
			o.box(TORSO, cm, Vector3(0, tt, 0), Vector3(9, 2.0, 9), 0.0, paint.merged({shade = 0.9}))
			o.box(TORSO, band, Vector3(0, tt - 2.125, 0), Vector3(9, 0.125, 9), 0.0, paint.merged({shade = lift}))
		1:
			for side: int in [-1, 1]:
				for bone: StringName in [TORSO, HIPS]:
					o.box(bone, cm, Vector3(side * (5.0 + 2.5 * kw), (tt + ty) * 0.5, 0), Vector3(5.0, 8.0, 9), 0.0, paint.merged({shade = 0.85}))
		_:
			o.box(TORSO, cm, Vector3(0, (tt + ty) * 0.5, 5.0), Vector3(0.875, 8.0, 5.0), 0.0, paint.merged({shade = 0.8}))
			for side: int in [-1, 1]:
				o.box(TORSO, band, Vector3(side * 0.875, (tt + ty) * 0.5, 5.0), Vector3(0.125, 8.0, 5.0), 0.0, paint.merged({shade = lift}))


## A collar that stands up the neck belongs to the head's bone: it leans with the neck it is buttoned round, so no skin
## can push through it. It lies `thick` off the skin and reaches `up` from the neck joint.
func neckband(mat: int, up: float, thick: float, op := {}) -> void:
	var r := FigureHead.neck_r(fem, child, st) * float(o.physique.get("neck_k", 1.0)) + thick
	o.loft(&"head", mat, 0, 2, [[tt - 0.35, 0, -0.3, r, r * 0.98], [tt + up, 0, -0.36, r, r]], op)


func _collar_cut(cm: int) -> void:
	if piece("mail_collar", false) or piece("plate", false):
		return
	if str(s.collar) == "open":
		# open at the throat: the skin lies flush between two turned edges, so nothing gapes and nothing stands off
		var deep := 1.75 if fem else 1.35
		o.ell(TORSO, cm, Vector3(0, tt - 0.2, 2.2), Vector3(0.98, deep + 0.35, 2.1), {mode = FigureOps.PAINT, shade = 0.75})
		o.ell(TORSO, m(&"skin"), Vector3(0, tt - 0.2, 2.2), Vector3(0.74, deep, 2.1), {mode = FigureOps.PAINT, shade = 0.1})
		if str(s.sex) == "m" and not child:
			for i in 2:
				o.tube(TORSO, m(&"belt") if has(&"belt") else cm, [[-0.6, tt - 1.45 - i * 0.6, 2.3 + i * 0.1, 0.12], [0.6, tt - 1.65 - i * 0.6, 2.3 + i * 0.1, 0.12]], {shade = 0.3})
	else:
		o.loft(TORSO, cm, 0, 2, [[tt - 0.8, 0, -0.2, 1.75, 1.6], [tt + 0.05, 0, -0.2, neck() + 0.18, neck() + 0.16]], {shade = -0.35})
		neckband(cm, 0.65, 0.16, {shade = -0.35})
		o.box(TORSO, -1, Vector3(0, tt - 2.0, 2.2), Vector3(0.14, 2.2, 1.4), 0.0, {mode = FigureOps.PAINT, shade = 0.7})
		for i in 3:
			o.ell(TORSO, m(&"metal"), Vector3(0.28, tt - 1.1 - i * 0.95, 2.3 + i * 0.13), Vector3(0.17, 0.17, 0.17), {mode = FigureOps.ADD})


# ---------- arms and hands ----------

## So far (body voxels) above the elbow, as a height on the board. The upper arm is 0.35 high on most bodies' board (1.35 on some)
## and is drawn some 3.4 long on every grown one: a sleeve that ended "0.2 over the elbow" on the board ended in the middle of the
## arm, with up to 9 cm of air above the forearm (test_elbows).
func _up_arm(over: float) -> float:
	var k: Array = o.physique.get("arms", [])
	if k.is_empty():
		return over
	return over * (float(k[3][0]) - float(k[2][0])) / maxf(float(k[3][1]) - float(k[2][1]), 0.1)


## A height said for an arm as it is drawn (`y`, under the shoulder joint at tt - 1.65), as a height on the board: a pauldron that is to
## end half a voxel under the joint covered the arm to the elbow and stood open there like a stovepipe.
func _down_arm(y: float) -> float:
	var joint := tt - 1.65
	return y if y >= joint else maxf(joint - _up_arm(joint - y), elbow)


func _arms() -> void:
	var over: String = s.over
	var r := limb + (0.2 if over in ["coat", "wrap_coat"] else 0.0)        # a coat's sleeve is as thick as the coat
	var sleeve := m(&"over") if over in ["coat", "wrap_coat"] else m(&"tunic")
	var bare := not has(&"tunic") and not over in ["coat", "wrap_coat"]
	if bare:
		sleeve = m(&"skin")
	var kind: String = piece("arms", "")
	for side: int in [-1, 1]:
		var b := "_r" if side < 0 else "_l"
		var up := StringName("upper_arm" + b)
		var lo := StringName("lower_arm" + b)
		var x := side * half
		var sh := Vector3(x - side * 0.95, tt - 1.65, az * 0.4)
		var el := Vector3(x - side * 0.2, elbow, az)
		var wr := Vector3(x, wrist, az)
		var op := {}
		if kind == "quilt":
			op = {pat = FigureOps.ROWS, pf = 1.15, ps = 0.55, pd = 0.1}
			sleeve = m(&"padding")
		elif kind == "mail":
			op = {pat = FigureOps.MAIL, pf = 4.0, ps = 0.55}
			sleeve = m(&"mail")
		# shoulder to elbow in one taper; joined plainly, for two skins that nearly agree must not be blended
		o.cone(up, sleeve, sh + Vector3(0, 0.15, 0), 1.0 * r, el + Vector3(0, _up_arm(0.1), 0), 0.77 * r, op)
		if bare:
			o.ell(up, sleeve, (sh + el) * 0.5 + Vector3(0, 0.1, 0.35), Vector3(0.75, 0.95, 0.68) * r, {k = 0.4})
		var fore := sleeve
		var fop := op
		if s.rolled and not bare and kind == "" and int(piece("bracers", -1)) < 0:
			fore = m(&"skin")
			fop = {}
		o.cone(lo, fore, el, (0.72 if fore == m(&"skin") else 0.8) * r, wr + Vector3(0, 0.1 if fore == m(&"skin") else (1.1 if s.mats.has(&"glove") else 0.55), 0), (0.56 if fore == m(&"skin") else 0.62) * r, fop)
		# The elbow is a ball of the forearm's round the joint, and the upper arm ends inside it: its own end stuck out behind a
		# sharp bend as a point, the more so since a closed shoulder draws that sleeve longer (QA, 24 December).
		# (a short cone, not an ellipsoid: the board stretches heights along an arm, and that made an egg of it)
		var ball := (0.8 if fore == m(&"skin") else 0.88) * r
		o.cone(lo, fore, el, ball, el + Vector3(0, -0.12, 0), ball, fop)
		if fore != m(&"skin") and not bool(s.wounds.get("lost_hand", false)):
			# the wrist inside the cuff: no gap opens between sleeve and hand
			o.cone(lo, int(s.mats.get(&"glove", m(&"skin"))), wr + Vector3(0, 0.95, 0), 0.44 * limb, wr + Vector3(0, 0.1 if s.mats.has(&"glove") else -0.25, 0), 0.40 * limb)
		if fore == m(&"skin"):
			o.ell(lo, fore, el + Vector3(0, -0.7, 0.05), Vector3(0.72, 0.85, 0.72) * r, {k = 0.4})
			if not bare:
				# Rolled clear of the elbow: the crook is bare on both sides, so a bent forearm folds against the upper
				# arm's skin and not into its sleeve (test_cover, the blade wind-ups). Two turns of cloth 12 cm above the
				# joint; above them the sleeve keeps its own slope from the shoulder.
				# Heights as shares of the upper arm on the board (elbow to armpit), which RigPhysique stretches unevenly.
				var seg := maxf(tt - 1.65 - elbow, 0.2)
				var top := elbow + 0.55 * seg
				o.box(up, m(&"skin"), Vector3(x, (elbow - 0.4 + top) * 0.5, az), Vector3(3.0, (top - elbow + 0.4) * 0.5, 3.0), 0.0, {mode = FigureOps.PAINT, only = sleeve})
				for i in 2:
					o.loft(up, sleeve, 0, 2, [[elbow + (0.56 + i * 0.1) * seg, x - side * 0.16, az, 0.88 * r, 0.88 * r], [elbow + (0.65 + i * 0.08) * seg, x - side * 0.17, az, 0.9 * r, 0.9 * r]], {shade = -0.3 + i * 0.35})
			if int(s.tattoo) > 0:
				o.box(lo, o.mat(&"tattoo", [Color("#2a3a4e"), Color("#22303e")], VoxelPalette.Surface.SKIN), wr + Vector3(0, 0.95, 0), Vector3(2, 0.5, 2), 0.0, {mode = FigureOps.PAINT, only = m(&"skin"), pat = FigureOps.QUILT, pf = 1.4, ps = 0.0, mat2 = m(&"skin")})
		elif str(s.garb) == "robe" or s.wide_sleeve:
			# a robe's sleeve opens toward the hand
			o.loft(lo, sleeve, 0, 2, [[wrist + 0.3, x, az - 0.05, 1.3 * r, 1.34 * r], [elbow - 0.2, x - side * 0.1, az, 0.8 * r, 0.8 * r], [elbow + 0.1, x - side * 0.1, az, 0.5 * r, 0.5 * r]], op)
			o.loft(lo, sleeve, 0, 2, [[wrist + 0.2, x, az - 0.05, 1.0 * r, 1.04 * r], [wrist + 0.45, x, az - 0.05, 1.0 * r, 1.04 * r]], {mode = FigureOps.PAINT, shade = 1.4})      # the dark inside it
			o.cone(lo, int(s.mats.get(&"glove", m(&"skin"))), wr + Vector3(0, 1.2, 0), 0.44 * limb, wr + Vector3(0, 0.1 if s.mats.has(&"glove") else -0.25, 0), 0.40 * limb)
		elif kind == "":
			# the cuff
			o.loft(lo, sleeve, 0, 2, [[wrist + 0.45, x, az, 0.76 * r, 0.8 * r], [wrist + 0.9, x, az, 0.76 * r, 0.8 * r]], {shade = -0.4})
		if not bare and kind == "" and fore != m(&"skin"):
			# the cloth bunches in the crook of the arm (a rolled sleeve has it in the roll: a bent bare forearm would
			# come through the bunch): shares of the upper arm, or they lay on the shoulder
			var bunch := (tt - 1.65 - elbow) / 1.35
			_fold(up, sleeve, Vector3(x - side * 0.85 * r, elbow + 0.05 * bunch, az + 0.4), Vector3(x + side * 0.2, elbow + 0.55 * bunch, az + 0.6 * r), 0.2)
			_fold(up, sleeve, Vector3(x - side * 1.0 * r, elbow + 0.5 * bunch, az + 0.25), Vector3(x, elbow + 0.95 * bunch, az + 0.6 * r), 0.17)
		if s.wounds.get("burn", false) and side > 0 and fore == m(&"skin"):
			o.cone(lo, m(&"skin"), el, 1.2, wr, 1.1, {mode = FigureOps.PAINT, pat = FigureOps.FUR, pf = 1.2, ps = 1.0, shade = 0.7})
		if float(s.patches) > 3 and float(side) > 0:
			o.box(up, m(&"rag"), el + Vector3(side * 0.8, _up_arm(0.9), 0), Vector3(0.9, _up_arm(0.6), 0.7), 0.0, {mode = FigureOps.SHELL, thick = 0.26})


## Hands are not sculpted: HandMesh draws them, and FigureModel puts them into the same mesh. Only a stump is.
func _hands() -> void:
	if not bool(s.wounds.get("lost_hand", false)):
		return
	var base := &"hand_r"
	var wr := Vector3(-half, wrist, az)
	o.ell(base, m(&"linen"), wr + Vector3(0, -0.1, 0), Vector3(0.85, 0.6, 0.85), {pat = FigureOps.ROWS, pf = 1.5, ps = 0.5})
	if s.wounds.get("hook", false):
		var st_m := m(&"metal")
		o.cone(base, st_m, wr + Vector3(0, -0.4, 0), 0.6, wr + Vector3(0, -0.8, 0), 0.4)
		o.tube(base, st_m, [[wr.x, wrist - 0.8, az, 0.26], [wr.x, wrist - 1.6, az - 0.35, 0.26], [wr.x, wrist - 2.3, az + 0.1, 0.24], [wr.x, wrist - 2.1, az + 0.75, 0.16]])


# ---------- over-garments ----------

## How far down its length a cloak goes wholly with its lower bone: at the hips, so that it can stand off from them there.
const CLOAK_GOES := 0.62
## Goes on before the trunk: the cloak is hollowed out, and then the body fills it.
func _cloak() -> void:
	if not ["cloak", "fur_cloak"].has(s.over):
		return
	var g := m(&"over")
	var low := maxf(knee - 1.6, 2.0)
	var w := half - 0.9
	var op := {pat = FigureOps.PLEATS, pf = 9.0, ps = 0.35, pd = 0.12}      # long soft folds
	# over a harness it hangs a finger further off: back plate and fauld came through it
	var off := 0.45 if piece("plate", false) else 0.0
	# ... and no wider at the hip than it must, for a scabbard hangs there; over a gown it needs the width
	var hip := Vector3(0.85, 0.35, 0.25) if off > 0.0 else Vector3(1.25, 0.5, 0.65)
	# drawn in round the neck at the top, as a cloak is gathered there: no hand's breadth of air between it and the neck
	o.loft(TORSO, g, 0, 3, [[low, 0, -2.1 - off, w + hip.x, 2.8], [ty, 0, -1.55 - off, w + hip.y, 2.5], [tt - 3.0, 0, -0.75 - off, w + 0.2, 2.35], [tt - 1.0, 0, -0.35, w - 0.1, 2.2], [tt + 0.35, 0, -0.25, neck() + 0.55, neck() + 0.5]], op)
	# (two cells of cloth and more are left: thinner, the dark of the lining came through the back in scraps)
	o.loft(TORSO, g, 0, 3, [[low - 0.5, 0, -1.9 - off, w + hip.z, 2.0], [ty, 0, -1.3 - off, w - 0.25, 1.65], [tt - 3.0, 0, -0.6 - off, w - 0.4, 1.55], [tt - 1.0, 0, -0.2, w - 0.75, 1.4]], {mode = FigureOps.CUT, shade = 1.5})
	o.box(TORSO, g, Vector3(0, tt - 13.0, 9.0 - 0.85), Vector3(12, 10.5, 9.0), 0.0, {mode = FigureOps.CUT, shade = 0.9})
	o.box(TORSO, -1, Vector3(0, low + 0.2, 0), Vector3(12, 0.3, 12), 0.0, {mode = FigureOps.PAINT, shade = 0.55})
	o.hang(&"cloak_low", TORSO, Vector3(0, tt - 2.5, -1.6), Vector3(0, low, -3.2), Vector3(0, 0, -1), 34.0)
	o.sway(TORSO, &"cloak_low", g, 1, tt - 4.5, lerpf(tt - 4.5, low, CLOAK_GOES), 1.0, Vector3(-99, -99, -99), Vector3(99, tt - 3.0, 99))
	o.sway(TORSO, &"cloak_hem", g, 1, lerpf(tt - 4.5, low, CLOAK_GOES), low + 1.0, 6.0, Vector3(-99, -99, -99), Vector3(99, tt - 3.0, 99))


## A cloak lies over the shoulders and the arms come out from under it: its cloth goes on down each arm to its middle, over
## whatever is worn there. (It ended beside the shoulders, and from behind the arms stood outside it: the owner, 23 December.)
func _cloak_arms() -> void:
	if not ["cloak", "fur_cloak"].has(s.over):
		return
	var seg := maxf(tt - 1.65 - elbow, 0.2)
	var low := elbow + 0.68 * seg
	# its edge falls from the front of the shoulder to the back of the arm: cut level, it was a sleeve
	const SLANT := 0.45
	var along := Vector3(0, cos(SLANT), -sin(SLANT))
	var at := Vector3(0, low, az * 0.7)
	for up: StringName in [&"upper_arm_r", &"upper_arm_l"]:
		o.box(up, m(&"over"), at + along * 5.0, Vector3(12, 5.0, 12), 0.0, {mode = FigureOps.SHELL, thick = 0.42, rot = Vector3(-SLANT, 0, 0), pat = FigureOps.PLEATS, pf = 9.0, ps = 0.35, pd = 0.12})
		o.box(up, m(&"over"), at + along * 0.14, Vector3(12, 0.16, 12), 0.0, {mode = FigureOps.PAINT, only = m(&"over"), shade = 0.55, rot = Vector3(-SLANT, 0, 0)})


func _panel(mat: int, x0: float, x1: float, y0: float, y1: float, back: bool, thick := 0.24, opt := {}) -> void:
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 4.2 if not back else -4.2)
	var r := Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, 4.0)
	var op := {mode = FigureOps.SHELL, thick = thick}
	op.merge(opt, true)
	for bone: StringName in [TORSO, HIPS, SKIRT]:
		if bone == SKIRT and y0 > ty + 0.5:
			continue
		if bone == TORSO and y1 < ty + 2.0:
			continue
		o.box(bone, mat, c, r, 0.0, op)


## A band of cloth from one shoulder across the chest and back to the other hip. `to_belt`: a strap, which ends under the
## belt before and behind; without a belt a ring holds its ends there.
func band(mat: int, width: float, side: int, thick := 0.28, opt := {}, to_belt := false) -> void:
	var op := {mode = FigureOps.SHELL, thick = thick, rot = Vector3(0, 0, side * -0.62)}
	op.merge(opt, true)
	var at := Vector3(side * 0.5, (tt + ty) * 0.5 + 1.2, 0)
	var long := 9.0
	if to_belt:
		var down := (at.y - (ty + 1.9)) / cos(0.62)
		var over := (9.0 - down) * 0.5
		at += Vector3(side * sin(0.62), cos(0.62), 0) * over
		long = (9.0 + down) * 0.5
	for bone: StringName in [TORSO, HIPS]:
		o.box(bone, mat, at, Vector3(width, long, 9.0), 0.0, op)
	if to_belt and not has(&"belt"):
		var end := Vector3(side * (0.5 - ((tt + ty) * 0.5 + 1.2 - ty - 1.9) * tan(0.62)), ty + 1.9, 0)
		for bone: StringName in [TORSO, HIPS]:
			o.box(bone, m(&"metal"), end, Vector3(width + 0.25, 0.5, 9.0), 0.0, {mode = FigureOps.SHELL, thick = thick + 0.1})


func _overs() -> void:
	var g := m(&"over") if has(&"over") else m(&"linen")
	match s.over as String:
		"apron", "leather_apron":
			var leather: bool = str(s.over) == "leather_apron"
			apron(g, _apron_hem(), leather)
		"coat", "wrap_coat":
			_coat(g, str(s.over) == "wrap_coat")
		"cloak", "fur_cloak":
			over_shoulders(g, tt - 1.7, {thick = 0.34, pat = FigureOps.PLEATS, pf = 10.0, ps = 0.25}, {hangs = true})
			# from the clasp its edges fall apart over the chest to the sides, one cloth with the back: cut off level, it was a
			# collar and a board (the owner, 23 December)
			# (and they reach the side at the armpit, where the arm's cloth hides their end: lower, that end hung out in teeth)
			# (under a cape of fur or leaves they stay away: two dark tongues of the cloak hung out below the lady's ermine)
			var furred: bool = ["ermine_cape", "fur_shoulders", "leaf_collar", "leaf_cape"].any(func(x: String) -> bool: return (s.get("extras", {}) as Dictionary).has(x))
			for side: int in ([-1, 1] if not furred or planted_short else []):
				o.box(TORSO, g, Vector3(side * 7.07, tt - 1.7, 5.15), Vector3(5.0, 5.0, 6.0), 0.0, {mode = FigureOps.SHELL, thick = 0.34, rot = Vector3(0, 0, PI / 4.0), pat = FigureOps.PLEATS, pf = 10.0, ps = 0.25})
			o.box(TORSO, g, Vector3(0, tt - 7.4, 5.2), Vector3(12, 3.0, 6.0), 0.0, {mode = FigureOps.CUT, only = g})
			_over_nape(g, {only = m(&"tunic")} if has(&"tunic") and not bool(piece("mail_collar", false)) else {})
			if str(s.over) == "fur_cloak":
				o.loft(TORSO, m(&"fur"), 0, 3, [[tt - 1.5, 0, -0.25, half - 0.4, 2.75], [tt - 0.5, 0, -0.25, 3.5, 2.5], [tt + 0.75, 0, -0.25, neck() + 0.6, neck() + 0.55]], {pat = FigureOps.FUR, pf = 1.3, ps = 0.8, pd = 0.22})
				if str(s.collar) == "open":
					for cut: int in [g, m(&"fur")]:
						o.box(TORSO, -1, Vector3(0, tt + 0.2, 2.3), Vector3(0.36, 1.2, 2.0), 0.0, {mode = FigureOps.CUT, only = cut})       # open at the throat by two fingers
				# the fur is a solid roll: hollow it where the neck is, or it fills the throat under the skin and its own
				# inside, the collar's, can be neither seen nor measured (test_cover, fjordfolk)
				o.loft(TORSO, m(&"fur"), 0, 2, [[tt - 0.6, 0, -0.2, neck() - 0.2, neck() - 0.31], [tt + 1.4, 0, -0.2, neck() - 0.05, neck() - 0.07]], {mode = FigureOps.CUT, only = m(&"fur")})
			_stud(m(&"metal"), -1.5, tt - 1.5, 0.5, 0.5)
		"mantle":
			band(g, 1.5, 1, 0.42, {pat = FigureOps.ROWS, pf = 1.1, ps = 0.3, pd = 0.05})
			o.ell(TORSO, g, Vector3(half - 2.2, tt - 0.7, -0.1), Vector3(1.9, 0.9, 2.1), {mode = FigureOps.SHELL, thick = 0.5})
		"stole":
			for side: int in [-1, 1]:
				_panel(g, side * 1.5 - 0.55, side * 1.5 + 0.55, ty - 2.4, tt + 0.3, false, 0.27)
				_panel(m(&"metal"), side * 1.5 - 0.55, side * 1.5 + 0.55, ty - 2.2, ty - 1.8, false, 0.3)
			o.loft(TORSO, g, 0, 2, [[tt - 0.9, 0, -0.3, 2.6, 2.2], [tt + 0.0, 0, -0.35, 1.9, 1.75]], {mode = FigureOps.SHELL, thick = 0.26, shade = 0.1})
		"tabard":
			tabard(g, m(&"trim") if has(&"trim") else m(&"metal"))
		"plaid":
			band(g, 1.35, 1, 0.36, {pat = FigureOps.PLAID, pf = 0.62, ps = 0.2, mat2 = m(&"trim") if has(&"trim") else -1})
			# over the shoulder it lies on the shoulder, not up beside the neck: what rose there stood a hand off it
			o.box(TORSO, g, Vector3(0, tt + 2.85, 0), Vector3(12, 3.0, 12), 0.0, {mode = FigureOps.CUT, only = g})
			_stud(m(&"metal"), 2.5, tt - 2.0, 0.5, 0.5)
		"collar":
			o.loft(TORSO, m(&"linen"), 0, 3, [[tt - 1.45, 0, 0.0, half - 1.0, 2.85], [tt - 0.6, 0, -0.15, 3.0, 2.1], [tt + 0.05, 0, -0.2, neck() + 0.28, neck() + 0.26]], {shade = -0.1})
	if has(&"sash"):
		o.loft(HIPS, m(&"sash"), 0, 3, [[ty + 0.7, 0, 0, 3.75 * kw, 2.5], [ty + 2.5, 0, 0, 3.6 * kw, 2.45]], {mode = FigureOps.SHELL, thick = 0.4, pat = FigureOps.ROWS, pf = 1.3, ps = 0.5})
		# its two ends lie on the skirt: a stick of their own stood off the cloth at every stride
		for e: Array in [[1.95, 0.42, knee + 0.2, 0.05], [2.45, 0.34, knee + 1.4, 0.2]]:
			o.box(SKIRT, m(&"sash"), Vector3(e[0], (ty + 1.2 + float(e[2])) * 0.5, 4.0), Vector3(e[1], (ty + 1.2 - float(e[2])) * 0.5, 3.6), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = e[3]})


## An apron: bib, skirt and strings.
func apron(g: int, hem: float, leather: bool) -> void:
	var op := {}
	# the straps lie where the shoulder is flat: clear of the neck, and of the rise of the back to the nape
	var at := maxf(half * 0.39, neck() * NAPE.z + 0.5)
	_panel(g, -at - 0.35, at + 0.35, ty + 2.0, tt - 2.0, false, 0.26, op)
	for bone: StringName in [TORSO, HIPS]:                    # (what hangs below is _skirts')
		o.box(bone, g, Vector3(0, ty + 1.2, 4.2), Vector3(3.0, 1.3, 4.0), 0.0, {mode = FigureOps.SHELL, thick = 0.26})
	for side: int in [-1, 1]:
		# the strings go straight over the shoulder, cut along the grid
		o.box(TORSO, g, Vector3(side * at, tt - 0.75, 0), Vector3(0.25, 1.5, 9.0), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = 0.3})
	if leather:
		for side: int in [-1, 1]:
			o.box(TORSO, m(&"metal"), Vector3(side * at, tt - 2.35, 2.7), Vector3(0.2, 0.2, 0.3), 0.0)
		o.box(TORSO, -1, Vector3(0, tt - 2.25, 3.0), Vector3(2.2, 0.16, 1.2), 0.0, {mode = FigureOps.PAINT, shade = -0.5})


func _coat(g: int, wrap: bool) -> void:
	var gap := 0.0 if wrap else 0.6
	var op := {}
	for side: int in [-1, 1]:
		var x0 := gap if side > 0 else -9.0
		var x1 := 9.0 if side > 0 else -gap
		for bone: StringName in [TORSO, HIPS]:
			o.box(bone, g, Vector3((x0 + x1) * 0.5, (tt + ty) * 0.5 - 1.55, 0), Vector3((x1 - x0) * 0.5, (tt - ty) * 0.5 + 1.5, 9.0), 0.0, op.merged({mode = FigureOps.SHELL, thick = 0.26}))
		if not wrap:
			# the back is one piece: only the front stands open
			if side > 0:
				for bone: StringName in [TORSO, HIPS]:
					o.box(bone, g, Vector3(0, (tt + ty) * 0.5 - 1.55, -5.0), Vector3(gap, (tt - ty) * 0.5 + 1.5, 4.6), 0.0, {mode = FigureOps.SHELL, thick = 0.26})
				if str(s.garb) != "tunic" and not s.has("coat_hem"):
					for up: StringName in [SKIRT]:
						o.box(up, g, Vector3(0, ty + 0.6, -5.0), Vector3(gap, 2.6, 4.6), 0.0, {mode = FigureOps.SHELL, thick = 0.27})
			# lapels
			o.box(TORSO, g, Vector3(side * 1.1, tt - 2.4, 2.5), Vector3(0.5, 1.6, 1.4), 0.0, {mode = FigureOps.PAINT, only = g, shade = -0.5})
		if str(s.garb) != "tunic" and not s.has("coat_hem"):
			# over a robe or a dress the coat's own skirt lies on the cloth below it
			for up: StringName in [SKIRT]:
				o.box(up, g, Vector3((x0 + x1) * 0.5, ty + 0.6, 0), Vector3((x1 - x0) * 0.5, 2.6, 9.0), 0.0, op.merged({mode = FigureOps.SHELL, thick = 0.27}))
				o.box(up, -1, Vector3(0, ty - 1.85, 0), Vector3(9, 0.2, 9), 0.0, {mode = FigureOps.PAINT, only = g, shade = 0.5})
	o.loft(TORSO, g, 0, 2, [[tt - 0.9, 0, -0.25, 2.2, 1.9], [tt + 0.05, 0, -0.2, neck() + 0.28, neck() + 0.26]], {shade = -0.2})
	neckband(g, 1.1, 0.24, {shade = -0.2} if wrap else {shade = -0.2, mode = FigureOps.SHELL, thick = 0.24})
	if not wrap:
		o.ell(&"head", -1, Vector3(0, tt + 0.9, 1.9), Vector3(0.75, 1.5, 1.3), {mode = FigureOps.CUT})       # open at the throat
	if wrap:
		o.box(TORSO, -1, Vector3(0.2, tt - 3.5, 2.6), Vector3(0.16, 4.2, 1.6), 0.0, {mode = FigureOps.PAINT, shade = 1.2, rot = Vector3(0, 0, -0.45)})
		o.box(TORSO, m(&"trim") if has(&"trim") else g, Vector3(-0.25, tt - 3.5, 2.6), Vector3(0.3, 4.2, 1.6), 0.0, {mode = FigureOps.PAINT, shade = -0.5, rot = Vector3(0, 0, -0.45)})
	else:
		for i in 3:
			_stud(m(&"metal"), 1.0, ty + 4.1 + i * 1.15, 0.25, 0.25)


## A button, a stud, a lace: laid on whatever the breast wears there, so it can neither float nor sink.
func _stud(mat: int, x: float, y: float, hx: float, hy: float) -> void:
	o.box(TORSO, mat, Vector3(x, y, 3.5), Vector3(hx, hy, 3.0), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = -0.2})


func _tabard_hem() -> float:
	return maxf(knee + 0.1, float(piece("hem", ty - 2.1)) - 0.3 if str(s.garb) == "tunic" else ty - 2.8)


func tabard(g: int, trim: int) -> void:
	var low := _tabard_hem()
	for back: bool in [false, true]:
		_panel(g, -2.75, 2.75, low, tt - 0.2, back, 0.3)
		_panel(trim, -2.75, 2.75, low, low + 0.45, back, 0.3, {shade = 0.2})
		for side: int in [-1, 1]:
			_panel(-1, side * 2.6 - 0.16, side * 2.6 + 0.16, low, tt, back, 0.3, {mode = FigureOps.PAINT, shade = 0.5})
	# the device: a pale on the breast with a chevron across it
	_panel(trim, -0.42, 0.42, ty + 2.6, tt - 1.6, false, 0.34)
	for side: int in [-1, 1]:
		o.box(TORSO, trim, Vector3(side * 0.95, tt - 4.0, 3.2), Vector3(1.05, 0.3, 1.6), 0.0, {mode = FigureOps.SHELL, thick = 0.34, rot = Vector3(0, 0, side * -0.6)})


# ---------- armour and the pieces of a gear kit ----------

## What is worn over the shoulders goes over the rise of the nape too (_trunk): short of it, the shirt's red showed above a
## mail collar from behind. Painted, not laid on: another layer there stands up inside the neck, and hides what test_cover
## has to see.
## THE way to lay anything over chest and shoulders (cloak, mantle, shawl, leaf cape, fur), down to the height `low`: a cloth of `op`
## over whatever the trunk wears there, on any chest and any back, so its edge is one level line. Never cut one to a measured shape:
## where a bust or a broad back stands further out the cloth ends inside the shape, in shreds and holes (the lady's ermine, the
## shepherdess's cloak, 25 December). test_shoulder_cloth looks at every one of them.
## `how`: open (half the width of what is cut out of it in front), hangs (more of the same cloth below), neck (open round it by a finger), hood (one lies rolled on it
## behind, longer than it).
func over_shoulders(mat: int, low: float, op: Dictionary, how := {}) -> void:
	var shell := ({mode = FigureOps.SHELL, thick = 0.3} as Dictionary).merged(op, true)
	var top := tt + 0.45
	if planted_short:
		o.loft(TORSO, mat, 0, 3, [[low, 0, -0.1, half - 0.55, 2.7], [tt - 0.4, 0, -0.2, 3.4, 2.3], [tt + 0.5, 0, -0.22, neck() + 0.4, neck() + 0.36]], shell)
	else:
		o.box(TORSO, mat, Vector3(0, (low + top) * 0.5, 0), Vector3(12, (top - low) * 0.5, 9), 0.0, shell)
	if how.get("neck", false):
		o.loft(TORSO, -1, 0, 2, [[tt - 0.5, 0, -0.2, neck() + 0.12, neck() + 0.08], [tt + 1.2, 0, -0.2, neck() + 0.3, neck() + 0.26]], {mode = FigureOps.CUT, only = mat})
	capes.append({"mat": mat, "low": low, "open": float(how.get("open", 0.0)), "hangs": bool(how.get("hangs", false)), "hood": bool(how.get("hood", false))})
	s["capes"] = capes


func _over_nape(mat: int, op: Dictionary) -> void:
	var nk := neck()
	o.box(TORSO, mat, Vector3(0, tt + 0.1, -0.2 - nk * NAPE.y - 3.0), Vector3(half - 1.1, 1.5, 3.0 + nk * 0.7), 0.0, op.merged({mode = FigureOps.PAINT}))


func _armour() -> void:
	var r := limb
	# a cloak hangs over mail and jerkin: they are worn in front of its edges only (they were drawn on its back)
	var front := 8.4 if ["cloak", "fur_cloak"].has(s.over) else 0.0
	if piece("mail_collar", false):
		o.loft(TORSO, m(&"mail"), 0, 3, [[tt - 1.6, 0, -0.1, half - 1.1, 2.5], [tt - 0.5, 0, -0.2, 2.8, 1.9], [tt + 0.05, 0, -0.2, neck() + (0.28 if s.get("extras", {}).is_empty() else 0.6), neck() + 0.26]], {mode = FigureOps.SHELL, thick = 0.26, pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
		_over_nape(m(&"mail"), {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
		neckband(m(&"mail"), 0.9, 0.2, {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6, shade = 0.2})
	if piece("mail_shirt", false):
		for bone: StringName in [TORSO, HIPS]:
			for side: int in [-1, 1]:
				o.box(bone, m(&"mail"), Vector3(side * 6.1, (tt + ty) * 0.5 - 1.55, front), Vector3(3.2, (tt - ty) * 0.5 + 1.5, 9.0), 0.0, {mode = FigureOps.SHELL, thick = 0.26, pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
	var jerkin: int = piece("jerkin", -1)
	if jerkin >= 0:
		var lacing: bool = piece("laced", true)
		for bone: StringName in [TORSO, HIPS]:
			o.box(bone, jerkin, Vector3(0, (tt + ty) * 0.5 - 0.6, front), Vector3(half - 1.15, (tt - ty) * 0.5 - 0.1, 9.0), 0.0, {mode = FigureOps.SHELL, thick = 0.28})
		# bound edges and a seam down each side
		o.box(TORSO, -1, Vector3(0, tt - 0.95, 0), Vector3(half - 1.15, 0.25, 9.0), 0.0, {mode = FigureOps.PAINT, only = jerkin, shade = -0.8})
		for side: int in [-1, 1]:
			o.box(TORSO, -1, Vector3(side * (half - 1.3), (tt + ty) * 0.5, 0), Vector3(0.25, 8.0, 9.0), 0.0, {mode = FigureOps.PAINT, only = jerkin, shade = -0.8})
			o.box(TORSO, -1, Vector3(side * 1.75, (tt + ty) * 0.5, 0), Vector3(0.125, 8.0, 9.0), 0.0, {mode = FigureOps.PAINT, only = jerkin, shade = 0.9})
		for up: StringName in [SKIRT]:
			o.box(up, jerkin, Vector3(0, ty + 1.0, 0), Vector3(9.0, 1.9, 9.0), 0.0, {mode = FigureOps.SHELL, thick = 0.28, shade = 0.15})
		if lacing:
			o.box(TORSO, m(&"tunic"), Vector3(0, tt - 4.0, 3.0), Vector3(0.3, 2.9, 1.5), 0.0, {mode = FigureOps.PAINT, shade = 0.4})
			for i in 5:
				_stud(m(&"cord"), 0.0, tt - 2.0 - i * 1.0, 0.625, 0.125)
		else:
			for side: int in [-1, 1]:
				o.box(TORSO, -1, Vector3(side * 2.0, tt - 4.0, 0), Vector3(0.15, 6.0, 9.0), 0.0, {mode = FigureOps.PAINT, shade = 1.0})
				for i in 4:
					_stud(m(&"metal"), side * 1.375, tt - 2.6 - i * 1.2, 0.125, 0.125)
	var mantle: int = piece("mantle", -1)
	if mantle >= 0:
		over_shoulders(mantle, tt - 2.3, {thick = 0.4, pat = FigureOps.PLEATS, pf = 11.0, ps = 0.25, pd = 0.08}, {open = 0.9, hood = piece("hood_roll", false)})
		_over_nape(mantle, {})
		o.ell(TORSO, -1, Vector3(0, tt + 0.1, 2.2), Vector3(0.8, 1.2, 1.2), {mode = FigureOps.CUT})
		if piece("hood_roll", false):
			# the hood rolled down lies against the nape, not a hand behind it
			# and its ends come round to the sides of the neck, not a hand out over the shoulders (test_cover, heroes)
			var nb := -0.25 - neck()
			var w := neck() + 0.45
			o.tube(TORSO, mantle, [[-w, tt + 0.1, -0.2, 0.45], [-w * 0.85, tt + 0.25, nb - 0.2, 0.7], [0, tt + 0.0, nb - 0.6, 0.92], [w * 0.85, tt + 0.25, nb - 0.2, 0.7], [w, tt + 0.1, -0.2, 0.45]], {shade = 0.1})
			o.ell(TORSO, mantle, Vector3(0, tt - 1.5, -2.7), Vector3(1.5, 1.6, 0.8), {k = 0.4, shade = 0.2})
		_stud(m(&"metal"), 0.0, tt - 1.5, 0.5, 0.5)
	if piece("badge", false):
		# a small shield sewn to the breast, cut square, with a pale down its middle
		for row: Array in [[0.25, 0.75, 0.75], [-0.625, 0.5, 0.125], [-0.875, 0.25, 0.125]]:
			o.box(TORSO, m(&"badge"), Vector3(1.875, tt - 3.5 + float(row[0]), 3.0), Vector3(row[1], row[2], 1.5), 0.0, {mode = FigureOps.SHELL, thick = 0.26})
	if piece("sash", false):
		band(m(&"sash_cloth"), 0.85, -1, 0.3)
	var br: int = piece("bracers", -1)
	for side: int in [-1, 1]:
		var b := "_r" if side < 0 else "_l"
		var x := side * half
		var lo := StringName("lower_arm" + b)
		if br >= 0:
			o.loft(lo, br, 0, 2, [[wrist + 0.45, x, az, 0.76 * r, 0.8 * r], [elbow - 0.35, x, az, 0.94 * r, 0.96 * r]], {shade = 0.0})
			for i in 2:
				o.loft(lo, br, 0, 2, [[wrist + 0.45 + i * 0.75, x, az, 0.88 * r + i * 0.07, 0.92 * r + i * 0.07], [wrist + 0.7 + i * 0.75, x, az, 0.88 * r + i * 0.07, 0.92 * r + i * 0.07]], {shade = 0.8})
		if piece("mail_sleeve", false):
			o.cone(StringName("upper_arm" + b), m(&"mail"), Vector3(x - side * 0.8, _down_arm(tt - 2.0), az * 0.4), 1.06 * r, Vector3(x - side * 0.25, elbow + _up_arm(0.75), az), 0.98 * r, {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
		var grade: int = piece("spaulder_r" if side < 0 else "spaulder_l", 0)
		if grade > 0:
			_spaulder(side, grade, int(piece("spaulder_mat", m(&"iron"))))
	if piece("greaves", false):
		_greaves()
	if piece("plate", false):
		_plate()


func _spaulder(side: int, grade: int, mat: int) -> void:
	var up := StringName("upper_arm" + ("_r" if side < 0 else "_l"))
	var x := side * (half - 0.95)
	var z := az * 0.4
	var f := maxf(limb, 0.9)
	if grade >= 2:
		# two lames below the cap, close on the arm
		for i in 2:
			var y := tt - 2.5 - i * 0.5
			var rr := (1.3 - i * 0.08) * f
			o.loft(up, mat, 0, 8, [[_down_arm(y - 0.35), x + side * 0.12, z, rr, rr * 1.05], [_down_arm(y + 0.45), x + side * 0.06, z, rr + 0.04, rr * 1.05 + 0.04]], {shade = 0.2 + 0.2 * i})
			o.box(up, mat, Vector3(x, _down_arm(y - 0.25), z), Vector3(3.0, _up_arm(0.125), 3.0), 0.0, {mode = FigureOps.PAINT, only = mat, shade = -0.7})
	# the cap sits on top of the shoulder: flat faces from a turned rim up to the crown
	o.loft(up, mat, 0, 8, [[_down_arm(tt - 2.15), x + side * 0.05, z, 1.42 * f, 1.5 * f], [tt - 1.15, x, z, 1.34 * f, 1.42 * f], [tt - 0.4, x - side * 0.1, z, 0.95 * f, 1.05 * f], [tt - 0.1, x - side * 0.15, z, 0.45 * f, 0.55 * f]], {})
	o.box(up, mat, Vector3(x, _down_arm(tt - 2.03), z), Vector3(3.0, _up_arm(0.125), 3.0), 0.0, {mode = FigureOps.PAINT, only = mat, shade = -0.8})


func _greaves() -> void:
	var r := limb
	for side: int in [-1, 1]:
		var lo := StringName("lower_leg" + ("_r" if side < 0 else "_l"))
		var x := (s.joints[lo] as Vector3).x
		o.loft(lo, m(&"iron"), 0, 9, [[2.1, x, 0.05, 1.1 * r, 1.2 * r], [knee - 1.0, x, -0.12, 1.42 * r, 1.62 * r], [knee - 0.2, x, -0.04, 1.38 * r, 1.54 * r]], {shade = 0.0})
		o.loft(lo, m(&"iron"), 0, 9, [[2.05, x, 0.05, 1.2 * r, 1.32 * r], [2.4, x, 0.05, 1.2 * r, 1.32 * r]], {shade = -0.8})      # its edge over the foot


## Full harness, plate by plate.
func _plate() -> void:
	var r := limb
	var iron := m(&"iron")
	var rim := {shade = -0.8}
	for side: int in [-1, 1]:
		_shoulder(side, iron, limb * 1.12)
	# breast and back with a keel down the front, then the plackart and the fauld's lames
	o.loft(TORSO, iron, 0, 9, [[ty + 2.0, 0, 0, 3.5 * kw, 2.4], [ty + 4.3, 0, 0.05, 3.7 * kw, 2.7], [tt - 3.7, 0, 0.12, 4.55 * kw, 3.2], [tt - 2.2, 0, 0.0, 4.6 * kw, 2.95], [tt - 0.9, 0, -0.1, 3.6 * kw, 2.2]], {})
	o.loft(TORSO, iron, 0, 9, [[ty + 2.2, 0, 0.1, 3.8 * kw, 2.75], [ty + 4.4, 0, 0.12, 3.85 * kw, 2.9]], {shade = 0.25})
	o.loft(TORSO, iron, 0, 9, [[ty + 4.3, 0, 0.12, 3.95 * kw, 3.02], [ty + 4.6, 0, 0.12, 3.95 * kw, 3.02]], rim)
	for i in 3:
		var y := ty + 1.9 - i * 0.95
		var g := 0.18 + i * 0.16
		o.loft(HIPS, iron, 0, 9, [[y - 0.75, 0, 0, (3.65 + g) * kw, 2.5 + g], [y + 0.35, 0, 0, (3.5 + g) * kw, 2.35 + g]], {shade = 0.15})
		o.loft(HIPS, iron, 0, 9, [[y - 0.8, 0, 0, (3.7 + g) * kw, 2.56 + g], [y - 0.5, 0, 0, (3.7 + g) * kw, 2.56 + g]], rim)
	# mail under the lames, so nothing shows between the thighs
	o.loft(HIPS, m(&"mail"), 0, 3, [[ty - 1.45, 0, 0, 1.7 * kw, 1.9], [ty - 0.3, 0, 0, 2.0 * kw, 2.2]], {pat = FigureOps.MAIL, pf = 4.0, ps = 0.6})
	# gorget
	o.loft(TORSO, iron, 0, 8, [[tt - 1.0, 0, -0.15, 2.9, 2.35], [tt - 0.2, 0, -0.25, 2.2, 2.0], [tt + 0.7, 0, -0.3, 1.95, 1.85]], {shade = 0.2})
	o.loft(TORSO, iron, 0, 2, [[tt + 0.45, 0, -0.3, 2.05, 1.95], [tt + 0.75, 0, -0.3, 2.05, 1.95]], rim)
	for side: int in [-1, 1]:
		var b := "_r" if side < 0 else "_l"
		var up := StringName("upper_leg" + b)
		var lo := StringName("lower_leg" + b)
		var ft := StringName("foot" + b)
		var x := (s.joints[up] as Vector3).x
		o.loft(up, iron, 0, 9, [[knee + 0.3, x, 0.05, 1.5 * r, 1.65 * r], [ty - 0.4, x, 0.0, 1.8 * r, 2.05 * r]], {shade = 0.1})
		o.box(up, iron, Vector3(x * 1.02, ty - 1.3, 2.1 * r), Vector3(1.05, 0.95, 0.22), 0.15, {shade = -0.15})          # the tasset
		# the poleyn, proud of the leg: round above, or its upper end stands out of a bent knee
		o.cone(lo, iron, Vector3(x, knee + 0.05, 0.12), 1.5 * r, Vector3(x, knee - 0.3, 0.14), 1.46 * r, {shade = -0.5, fz = 1.06})
		o.loft(lo, iron, 0, 9, [[knee - 0.95, x, 0.1, 1.5 * r, 1.72 * r], [knee - 0.67, x, 0.1, 1.5 * r, 1.72 * r]], rim)
		o.ell(lo, iron, Vector3(x + side * 1.2 * r, knee + 0.1, 0.3), Vector3(0.4, 0.85, 0.95), {shade = 0.0})
		for i in 3:
			o.box(ft, iron, Vector3(x + side * 0.12, 1.45 - i * 0.28, 0.5 + i * 0.75), Vector3(1.12 * r, 0.3, 0.5), 0.15, {rot = Vector3(0.45, 0, 0), shade = -0.3 if i % 2 == 0 else 0.2})
		o.cone(ft, iron, Vector3(x, 2.2, -0.08), 1.08 * r, Vector3(x, 1.0, -0.35), 1.1 * r)
		var ax := side * half
		var ua := StringName("upper_arm" + b)
		var la := StringName("lower_arm" + b)
		o.cone(ua, iron, Vector3(ax - side * 0.7, _down_arm(tt - 1.8), az * 0.5), 1.1 * r, Vector3(ax, elbow, az), 0.95 * r)
		# the couter is a ball round the joint, so the arm bends in it: a tube, as it was, stood out behind a bent elbow with
		# its end open to the eye (the lead, 23 December). On its outer side the fan that guards the crook.
		var el := Vector3(ax, elbow, az)
		o.cone(la, iron, el, 1.14 * r, el + Vector3(0, -0.12, 0), 1.14 * r, {shade = 0.1})
		o.ell(la, iron, el + Vector3(side * 1.0 * r, -0.05, 0.1), Vector3(0.36, 0.75, 0.8) * r, {shade = 0.0})
		o.loft(la, iron, 0, 8, [[wrist + 0.8, ax, az, 0.8 * r, 0.84 * r], [elbow - 0.6, ax, az, 0.94 * r, 0.98 * r]], {})
	_greaves()


# ---------- the belt ----------

func _belt() -> void:
	if not has(&"belt") or piece("plate", false):
		if piece("plate", false):
			_strap(m(&"belt") if has(&"belt") else m(&"boot"), m(&"latten"))
		return
	_strap(m(&"belt"), m(&"metal"))


func _strap(strap: int, buckle: int) -> void:
	var cord: bool = piece("cord", false)
	var y := ty + 1.9
	var tall := 0.28 if cord else 0.46
	# A cloak hangs over the belt: the belt is the gown's, under the cloak, so it shows only in front of the cloak's edges
	# (wrapped round the whole, it was drawn on the cloak's back, the cloaks sheet from behind).
	var cloaked: bool = ["cloak", "fur_cloak"].has(s.over)
	var bz := 6.9 if cloaked else 0.0
	var bd := 6.0 if cloaked else 12.0
	for bone: StringName in [HIPS, TORSO]:
		# the hips wear it; on the trunk it is only the same line, under it, for when the waist bends
		o.box(bone, strap, Vector3(0, y, bz), Vector3(12, tall if bone == HIPS else tall - 0.1, bd), 0.0, {mode = FigureOps.SHELL, thick = 0.42 if bone == HIPS else 0.2, shade = 0.0, pat = FigureOps.ROWS if cord else 0, pf = 2.0, ps = 0.3})
	var z := 2.5 + st * 0.45 + (0.75 if s.belly else 0.0) + (0.3 if ["apron", "leather_apron", "coat", "wrap_coat", "tabard"].has(s.over) or int(piece("jerkin", -1)) >= 0 else 0.0)
	if cord:
		# a square knot, and the two ends hanging
		o.box(HIPS, strap, Vector3(0.88, y, z + 0.1), Vector3(0.5, 0.38, 0.5), 0.15, {shade = -0.25})
		for k: float in [0.62, 1.12]:
			o.box(HIPS, strap, Vector3(k, y - 1.25 - k * 0.25, z + 0.3), Vector3(0.2, 1.0 + k * 0.25, 0.3), 0.06, {shade = 0.35 if k < 1.0 else 0.15})
	elif s.buckle:
		# a frame, the strap through it with its tongue, and the strap's end hanging straight
		var tb := 0.5 if ["apron", "leather_apron"].has(s.over) else 0.75          # (higher, its top came through the bib)
		o.box(HIPS, buckle, Vector3(0, y, 3.5), Vector3(0.75, tb, 3.0), 0.0, {mode = FigureOps.SHELL, thick = 0.26, shade = -0.2})
		o.box(HIPS, strap, Vector3(0, y, 3.5), Vector3(0.5, tb - 0.25, 3.5), 0.0, {mode = FigureOps.PAINT, shade = 1.1})
		o.box(HIPS, buckle, Vector3(0.25, y, 3.5), Vector3(0.375, 0.125, 3.5), 0.0, {mode = FigureOps.PAINT, shade = 0.1})
		o.box(HIPS, strap, Vector3(1.375, y - 1.0, 3.5), Vector3(0.375, 0.85, 3.0), 0.0, {mode = FigureOps.SHELL, thick = 0.28, shade = 0.35})
