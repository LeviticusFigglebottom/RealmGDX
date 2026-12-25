extends SceneTree
## A skirt is one cloth (FigureCloth): in no stride, seat or saddle does it open, and no leg comes through it. Judged on the
## drawn cloth itself: the skirt's corners, moved by the panels the rig has just set.
##   closed   round the body in 16 directions, from the waist to the hem, there is cloth at every height
##   legs in  thigh, knee and shin lie inside it, as far down as it hangs there
##   hangs    at a walk the hem is not much wider than standing: it swings with the leg and falls back, it is no bell
##   planted  with the panels left where they were cut, the same stride does put a leg through it
## Run: godot --headless --path game --script res://rig/figure/tests/test_skirts.gd   (exit = failed checks)

const WHO := [["dress", {sex = &"f", culture = &"hearthfolk"}], ["robe", {sex = &"m", culture = &"wellfolk"}], ["robe under a caftan", {sex = &"m", culture = &"wellfolk", wealth = &"noble"}],
	["gown and apron dress", {sex = &"f", culture = &"fjordfolk"}], ["kilt", {sex = &"m", culture = &"clanfolk"}], ["wrap skirt", {sex = &"f", culture = &"canopy_kin"}], ["coat", {sex = &"m", culture = &"steppe_riders"}],
	["priest", {role = &"priest", culture = &"imperial"}], ["child in a dress", {sex = &"f", age_band = &"child", culture = &"hearthfolk"}], ["old and in a robe", {sex = &"m", age_band = &"elder", culture = &"wellfolk"}]]
const LEG := 0.045                  # metres: the middle of a leg, well inside its surface

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	RigBake.material()
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	for w: Array in WHO:
		var p := {person_seed = 4100 + WHO.find(w) * 77, role = &"commoner", wealth = &"common", age_band = &"adult"}
		p.merge(w[1], true)
		var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = p.culture}))
		rd["figure_model"] = FigureModel.make(rd, false)
		var rig := VoxelRig.new()
		rig.build(rd, null, null)
		root.add_child(rig)
		await process_frame
		if rig._cloth == null:
			check(false, "%s wears no skirt at all" % w[0])
			continue
		var arr: Array = _arrays(rig)
		var worst := {"open": 0, "through": 0.0, "in": ""}
		var still := {"through": 0.0}
		for speed: float in [0.0, 1.4, 3.0, 4.6]:
			var an := RigAnimator.new(style)
			an.on_floor = true
			an.speed = speed
			an.local_vel = Vector3(0, 0, speed)
			for i in 40:
				an.evaluate(1.0 / 60.0)
			for i in 40:
				var pose := {}
				for k in 3:
					pose = an.evaluate(1.0 / 60.0)
					rig.set_pose(pose)
					rig.sync_skin(1.0 / 60.0)
				_judge(rig, arr, rig._cloth.call(&"panels"), worst, "%.1f m/s" % speed)
				if speed == 3.0:
					var flat: Array = []
					for k in 16:
						flat.append(Transform3D.IDENTITY)
					_judge(rig, arr, flat, still, "")
		var sit := RigAnimator.new(style)
		sit.sit = &"sit"
		var seated := {}
		for i in 60:
			seated = sit.evaluate(1.0 / 60.0)
		rig.set_pose(seated)
		rig.sync_skin(0.0)
		_judge(rig, arr, rig._cloth.call(&"panels"), worst, "seated")
		check(int(worst.open) == 0, "%s: the cloth is closed all round in every stride (%d gaps %s)" % [w[0], worst.open, worst.get("gap", "")])
		check(float(worst.through) < 0.012, "%s: no leg comes through (%.0f mm, %s)" % [w[0], float(worst.through) * 1000.0, worst.in])
		if not String(w[0]) in ["kilt", "wrap skirt", "coat"]:
			check(float(still.through) > 0.03, "%s: planted, a skirt that does not move is caught (%.0f mm)" % [w[0], float(still.through) * 1000.0])
		var by_measure := FigureSculpt.new()
		by_measure.plan(rig.desc)
		var m: PackedFloat32Array = by_measure.cloth().measures
		var long := m[2] < _legs(rig)[2].y * 0.8      # it reaches the shins, on a child as on a man
		var got := _hem(rig, style, w[1], p, m, 1.0)
		# (the feet of a stride are apart themselves: a robe that reaches them cannot stay as narrow as a tunic)
		check(got[0] < (1.8 if long else 1.5) and got[1] < (2.0 if long else 1.75), "%s: at a walk the hem is %.2f times as wide as it is cut on the mean, %.2f at most" % [w[0], got[0], got[1]])
		got = _hem(rig, style, w[1], p, m, 6.0)
		check(got[0] > (1.8 if long else 1.5), "%s: planted, a gale in it is caught (%.2f)" % [w[0], got[0]])
		var skin := _skin(rig)
		for speed: float in [1.4, 2.1]:
			var out := _knees(rig, style, w[1], p, m, skin, speed, true)
			check(out < 0.02, "%s: at %.1f m/s no knee stands out of the cloth (%.0f mm)" % [w[0], speed, out * 1000.0])
		var bare := _knees(rig, style, w[1], p, m, skin, 2.1, false)
		if not String(w[0]) in ["kilt", "wrap skirt", "coat"]:
			check(bare > 0.03, "%s: planted, cloth that does not give way shows the knee (%.0f mm)" % [w[0], bare * 1000.0])
		var kneel: Dictionary = RigAnimator.new(style).evaluate(1.0 / 60.0)
		ResidentPoses.apply(kneel, &"kneel", 0.0, (((rig.desc.joints[&"lower_leg_l"] as Vector3) - (rig.desc.root as Vector3)).y - 1.0) / 16.0 / rig.leg_k)
		rig.set_pose(kneel)
		for i in 60:
			rig._cloth.call(&"step", RID(), 0, Transform3D.IDENTITY, _legs(rig), Vector3.ZERO, 1.0 / 60.0)
		var up := -9.0
		var which := -1
		for r: Array in _ring(rig, m):
			if r[2].y - r[1].y > up:
				up = r[2].y - r[1].y
				which = _ring(rig, m).find(r)
		var wide := 0.0
		var past := 0.0
		var at_hem := ""
		var feet := _legs(rig)
		for r: Array in _ring(rig, m):
			wide = maxf(wide, absf(r[2].x))
			at_hem += "%s>%s " % [(r[1] as Vector3).snapped(Vector3.ONE * 0.01), (r[2] as Vector3).snapped(Vector3.ONE * 0.01)]
			past = maxf(past, minf(feet[2].z, feet[5].z) - r[2].z)
		if long:
			print("      seams, bend>hem: ", at_hem, "legs ", feet, " measures ", m)
			check(wide < m[8] * 1.35 and past < 0.26, "%s: on the knees it lies along the shins, no train behind (%.2f times as wide as cut, %.2f m past the ankles; hem %.2f m, knees %.2f m, feet %.2f m from the middle)" % [w[0], wide / m[8], past, wide, maxf(absf(feet[1].x), absf(feet[4].x)), maxf(absf(feet[2].x), absf(feet[5].x))])
			var heels := _heels(rig, m, skin, 0.0)
			check(heels < 0.0, "%s: who kneels has the feet under the cloth (heels %.0f mm over it)" % [w[0], heels * 1000.0])
			heels = _heels(rig, m, skin, 0.08)
			check(heels > 0.0, "%s: planted, who kneels in cloth that lies 8 cm lower is caught (%.0f mm)" % [w[0], heels * 1000.0])
		check(up < 0.01, "%s: who kneels has the hem on the ground, not standing up round them (%.3f m over the bend, seam %d)" % [w[0], up, which])
		rig.queue_free()
		await process_frame
	for k: int in [5, 8, 11, 17, 20, 29, 32]:
		var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 4100 + k * 173, lineage_seed = 4100 + k * 173, sex = &"f", role = &"commoner", wealth = &"common", age_band = &"adult", culture = &"hearthfolk"}, {culture = &"hearthfolk"}))
		rd["figure_model"] = FigureModel.make(rd, false)
		var rig := VoxelRig.new()
		rig.build(rd, null, null)
		root.add_child(rig)
		await process_frame
		var out := _hips_out(rig, 1.0)
		check(out < 0.002, "a dress of the hearthfolk (%d): the thighs do not stand out through it at the hips (%.0f mm)" % [k, out * 1000.0])
		if k == 8:
			out = _hips_out(rig, 1.3)
			check(out > 0.006, "planted, thighs wider by three tenths are caught (%.0f mm)" % (out * 1000.0))
		rig.queue_free()
	FigureModel.settle()
	print("SKIRTS: %d checks, %d failed" % [checks, fails])
	quit(fails)


## How far the thighs stand out of the skirt's own surface where the body stands at rest, by direction and height. `wide`: planted.
func _hips_out(rig: VoxelRig, wide: float) -> float:
	var hips := (rig.bones[&"hips"] as Node3D).global_transform.affine_inverse()
	var cloth := {}
	for v: Vector3 in _arrays(rig)[0]:
		var key := Vector2i(posmod(roundi(atan2(v.x, v.z) / TAU * 32), 32), floori(v.y / 0.025))
		cloth[key] = maxf(cloth.get(key, 0.0), Vector2(v.x, v.z).length())
	var skin := _skin(rig, 1)
	var worst := -1.0
	for b: StringName in [&"upper_leg_r", &"upper_leg_l"]:
		var t := hips * (rig.bones[b] as Node3D).global_transform
		for v0: Vector3 in skin[b]:
			var v := t * v0
			var key := Vector2i(posmod(roundi(atan2(v.x, v.z) / TAU * 32), 32), floori(v.y / 0.025))
			if v.y < -0.02 and cloth.has(key):
				worst = maxf(worst, Vector2(v.x, v.z).length() * wide - float(cloth[key]))
	return worst


## The legs' joints in the hips' space, as the cloth is given them.
func _legs(rig: VoxelRig) -> PackedVector3Array:
	var inv := (rig.bones[&"hips"] as Node3D).global_transform.affine_inverse()
	var legs := PackedVector3Array()
	for b: StringName in [&"upper_leg_r", &"lower_leg_r", &"foot_r", &"upper_leg_l", &"lower_leg_l", &"foot_l"]:
		legs.append(inv * (rig.bones[b] as Node3D).global_position)
	return legs


## How far the feet stand up over the cloth that lies behind who kneels (`lower`: planted, the cloth lies so much lower).
func _heels(rig: VoxelRig, m: PackedFloat32Array, skin: Dictionary, lower: float) -> float:
	var ring := _ring(rig, m)
	var inv := (rig.bones[&"hips"] as Node3D).global_transform.affine_inverse()
	var over := -1.0
	for b: StringName in [&"foot_r", &"foot_l"]:
		var t: Transform3D = inv * (rig.bones[b] as Node3D).global_transform
		for v: Vector3 in skin[b]:
			var p := t * v
			var cloth := -INF
			for k in 8:
				var one: Array = ring[k]
				var next: Array = ring[(k + 1) % 8]
				for q in 2:
					for tri: Array in [[one[q], next[q], next[q + 1]], [one[q], next[q + 1], one[q + 1]]]:
						var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, 2.0, p.z), Vector3.DOWN, tri[0], tri[1], tri[2])
						if hit != null:
							cloth = maxf(cloth, (hit as Vector3).y)
			if cloth > -INF:
				over = maxf(over, p.y - cloth + lower)
	return over


## The legs' own surface, bone by bone, every seventh corner.
func _skin(rig: VoxelRig, every := 7) -> Dictionary:
	var f := FigureSculpt.new()
	f.plan(rig.desc)
	f.sculpt()
	var skin := {}
	for b: StringName in [&"upper_leg_r", &"lower_leg_r", &"foot_r", &"upper_leg_l", &"lower_leg_l", &"foot_l"]:
		var a: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(b)]), 1, PackedInt32Array(), true)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var keep := PackedVector3Array()
		for i in range(0, v.size(), every):
			keep.append(v[i])
		skin[b] = keep
	return skin


## The eight seams of the cloth as it hangs: [waist, bend, hem] each.
func _ring(rig: VoxelRig, m: PackedFloat32Array, hangs := true) -> Array:
	var pn: Array = rig._cloth.call(&"panels")
	var ring: Array = []
	for k in 8:
		var t := k * TAU / 8.0
		var s := Vector2(sin(t), cos(t))
		var a: Transform3D = pn[k] if hangs else Transform3D.IDENTITY
		var b: Transform3D = pn[8 + k] if hangs else Transform3D.IDENTITY
		ring.append([a * Vector3(s.x * m[4], m[0], s.y * m[5] + m[3]), a * Vector3(s.x * m[6], m[1], s.y * m[7] + m[3]), b * Vector3(s.x * m[8], m[2], s.y * m[9] + m[3])])
	return ring


static func _cut(r: Array, y: float) -> Vector3:
	if y > r[0].y or y < r[2].y:
		return Vector3.INF
	return (r[0] as Vector3).lerp(r[1], (r[0].y - y) / maxf(r[0].y - r[1].y, 0.001)) if y >= r[1].y else (r[1] as Vector3).lerp(r[2], (r[1].y - y) / maxf(r[1].y - r[2].y, 0.001))


## How far the legs' surface itself stands out of the cloth in a second and a half of a walk (the centres of the limbs, which
## `_judge` asks for, never saw a kneecap: the head of the shin tips forward over the joint as the knee bends).
func _knees(rig: VoxelRig, style: RigStyle, who: Dictionary, p: Dictionary, m: PackedFloat32Array, skin: Dictionary, speed: float, hangs: bool) -> float:
	var an := RigAnimator.new(style)
	an.on_floor = true
	an.speed = speed
	an.local_vel = Vector3(0, 0, speed)
	an.walk = WalkStyle.of(NpcAssembler.look_for(p, {culture = who.culture}), 7)
	var worst := 0.0
	for i in 150:
		rig.set_pose(an.evaluate(1.0 / 60.0))
		rig._cloth.call(&"step", RID(), 0, Transform3D.IDENTITY, _legs(rig), Vector3(0, 0, -0.22 * speed), 1.0 / 60.0)
		if i < 60 or i % 3:
			continue
		var inv := (rig.bones[&"hips"] as Node3D).global_transform.affine_inverse()
		var ring := _ring(rig, m, hangs)
		for b: StringName in skin:
			if String(b).begins_with("foot"):
				continue
			var t := inv * (rig.bones[b] as Node3D).global_transform
			for v0: Vector3 in skin[b]:
				var v := t * v0
				for k in 8:
					var c0 := _cut(ring[k], v.y)
					var c1 := _cut(ring[(k + 1) % 8], v.y)
					if c0 == Vector3.INF or c1 == Vector3.INF:
						continue
					var e := c1 - c0
					var l2 := e.x * e.x + e.z * e.z
					var q := (v.x - c0.x) * e.x + (v.z - c0.z) * e.z
					if l2 < 1e-4 or q < 0.0 or q > l2:
						continue
					var out := ((v.z - c0.z) * e.x - (v.x - c0.x) * e.z) / sqrt(l2)
					if out < 0.15:
						worst = maxf(worst, out)
	return worst


## Fore and aft at the hem over two seconds of a walk of 1.4 m/s (a child's as its legs are shorter: the same walk goes by the root of the height), against the cut: [mean, most]. `wind`: times the drag of it.
func _hem(rig: VoxelRig, style: RigStyle, who: Dictionary, p: Dictionary, m: PackedFloat32Array, wind: float) -> Array:
	var an := RigAnimator.new(style)
	an.on_floor = true
	var pace := 1.4 * minf(1.0, sqrt(rig.height / 1.7))
	an.speed = pace
	an.local_vel = Vector3(0, 0, pace)
	an.walk = WalkStyle.of(NpcAssembler.look_for(p, {culture = who.culture}), 7)
	var sum := 0.0
	var most := 0.0
	for i in 180:
		rig.set_pose(an.evaluate(1.0 / 60.0))
		var inv := (rig.bones[&"hips"] as Node3D).global_transform.affine_inverse()
		var legs := PackedVector3Array()
		for b: StringName in [&"upper_leg_r", &"lower_leg_r", &"foot_r", &"upper_leg_l", &"lower_leg_l", &"foot_l"]:
			legs.append(inv * (rig.bones[b] as Node3D).global_position)
		rig._cloth.call(&"step", RID(), 0, Transform3D.IDENTITY, legs, Vector3(0, 0, -0.22 * pace * wind), 1.0 / 60.0)
		if i < 60:
			continue
		var pn: Array = rig._cloth.call(&"panels")
		var lo := 9.0
		var hi := -9.0
		for k in 8:
			var t := k * TAU / 8.0
			var z := ((pn[8 + k] as Transform3D) * Vector3(sin(t) * m[8], m[2], cos(t) * m[9] + m[3])).z
			lo = minf(lo, z)
			hi = maxf(hi, z)
		sum += (hi - lo) / (2.0 * m[9])
		most = maxf(most, (hi - lo) / (2.0 * m[9]))
	return [sum / 120.0, most]


## The skirt's corners as they are hung: [places, bones, weights].
func _arrays(rig: VoxelRig) -> Array:
	var f := FigureSculpt.new()
	f.plan(rig.desc)
	f.sculpt()
	var a: Array = f.sculptor.call(&"bake", PackedInt32Array([FigureOps.bone_index(&"skirt")]), 1, PackedInt32Array(), true)
	return [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_BONES], a[Mesh.ARRAY_WEIGHTS]]


func _judge(rig: VoxelRig, arr: Array, panels: Array, worst: Dictionary, at: String) -> void:
	var v: PackedVector3Array = arr[0]
	var b: PackedInt32Array = arr[1]
	var w: PackedFloat32Array = arr[2]
	var first := FigureOps.bone_index(&"panel_0a")
	var out := PackedVector3Array()
	for i in v.size():
		var p := Vector3.ZERO
		for j in 4:
			var k := w[i * 4 + j]
			if k > 0.0:
				var bone := b[i * 4 + j]
				p += ((panels[bone - first] as Transform3D) * v[i] if bone >= first else v[i]) * k
		out.append(p)
	# by direction and height: how far out the cloth is
	const AZ := 16
	const DY := 0.04
	var hips := rig.bones[&"hips"] as Node3D
	var reach := {}
	var low := PackedFloat32Array()
	low.resize(AZ)
	low.fill(9.0)
	var top := -9.0
	for p in out:
		var a := posmod(roundi(atan2(p.x, p.z) / TAU * AZ), AZ)
		var key := a * 1000 + int(floor((p.y + 5.0) / DY))
		reach[key] = maxf(reach.get(key, 0.0), Vector2(p.x, p.z).length())
		low[a] = minf(low[a], p.y)
		top = maxf(top, p.y)
	if worst.has("open"):
		for a in AZ:
			var y := low[a] + DY * 1.5
			while y < minf(top - 0.08, -0.1):          # (nearer the waist a lifted lap runs level: a column of directions says nothing there)
				var row := int(floor((y + 5.0) / DY))
				if not reach.has(a * 1000 + row):
					worst.open = int(worst.open) + 1
					worst["gap"] = "%s, direction %d, %.2f m under the hips' joint" % [at, a * 360 / AZ, -y]
				y += DY
	var to_hips := hips.global_transform.affine_inverse()
	for sd: String in ["_r", "_l"]:
		var h: Vector3 = to_hips * (rig.bones[StringName("upper_leg" + sd)] as Node3D).global_position
		var k: Vector3 = to_hips * (rig.bones[StringName("lower_leg" + sd)] as Node3D).global_position
		var f: Vector3 = to_hips * (rig.bones[StringName("foot" + sd)] as Node3D).global_position
		for t in 9:
			var c := h.lerp(k, 0.4 + 0.15 * t) if t < 5 else k.lerp(f, 0.2 * (t - 4))
			var flat := Vector2(c.x, c.z)
			if flat.length() < 0.03:
				continue
			var a := posmod(roundi(atan2(c.x, c.z) / TAU * AZ), AZ)
			if c.y < low[a] + 0.03 or c.y > top - 0.1:
				continue                       # bare below the hem, or in the lap
			var row := int(floor((c.y + 5.0) / DY))
			var r := 0.0
			for e: int in [-1, 0, 1]:
				r = maxf(r, reach.get(a * 1000 + row + e, 0.0))
			var by := flat.length() + LEG - r
			if r > 0.0 and by > float(worst.through):
				worst.through = by
				worst["in"] = "%s, %s, %s" % [at, "thigh" if t < 5 else "shin", sd]
