extends SceneTree
## A skirt is one cloth (FigureCloth): in no stride, seat or saddle does it open, and no leg comes through it. Judged on the
## drawn cloth itself: the skirt's corners, moved by the panels the rig has just set.
##   closed   round the body in 16 directions, from the waist to the hem, there is cloth at every height
##   legs in  thigh, knee and shin lie inside it, as far down as it hangs there
##   acts     so it is on stairs, two steps at a time, on one knee and on both, and going there and back
##   one line no fold of it stands off the first by more than OFF degrees, whatever the legs do: with two stiff halves the lower one
##            flew out before a knee like a board (seen on an apron)                     (planted: a bend that gives way, set_bend)
##   planted  with the panels left where they were cut, the same stride does put a leg through it
## Run: godot --headless --path game --script res://rig/figure/tests/test_skirts.gd   (exit = failed checks)

const WHO := [["dress", {sex = &"f", culture = &"hearthfolk"}], ["robe", {sex = &"m", culture = &"wellfolk"}], ["robe under a caftan", {sex = &"m", culture = &"wellfolk", wealth = &"noble"}],
	["gown and apron dress", {sex = &"f", culture = &"fjordfolk"}], ["kilt", {sex = &"m", culture = &"clanfolk"}], ["wrap skirt", {sex = &"f", culture = &"canopy_kin"}], ["coat", {sex = &"m", culture = &"steppe_riders"}],
	["priest", {role = &"priest", culture = &"imperial"}], ["child in a dress", {sex = &"f", age_band = &"child", culture = &"hearthfolk"}], ["old and in a robe", {sex = &"m", age_band = &"elder", culture = &"wellfolk"}]]
const OFF := 41.0
## Degrees: right thigh, right knee, left thigh, left knee.
const ACTS := {"stairs": [[-62.0, 74.0, 6.0, 10.0], [-20.0, 24.0, -10.0, 40.0], [6.0, 10.0, -62.0, 74.0], [-10.0, 40.0, -20.0, 24.0]], "two steps": [[-92.0, 96.0, 14.0, 16.0], [14.0, 16.0, -92.0, 96.0]],
	"one knee": [[0.0, 0.0, 0.0, 0.0], [-88.0, 90.0, 4.0, 92.0], [-88.0, 90.0, 4.0, 92.0]], "both knees": [[0.0, 0.0, 0.0, 0.0], [-8.0, 98.0, -8.0, 98.0], [-52.0, 146.0, -52.0, 146.0]]}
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
		var p := {person_seed = 4100 + checks * 7, role = &"commoner", wealth = &"common", age_band = &"adult"}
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
					for k in 24:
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
		var standing := RigAnimator.new(style)
		var hinge := 0.0
		for bent: bool in [false, true]:
			if bent:
				rig._cloth.call(&"set_bend", 1.8)
			for act: String in ACTS:
				var keys: Array = ACTS[act]
				for i in 120:
					var at := i / 120.0 * keys.size() * 2.0
					var from: Array = keys[int(at) % keys.size()]
					var to: Array = keys[(int(at) + 1) % keys.size()]
					var k := smoothstep(0.0, 1.0, at - floorf(at))
					var pose := standing.evaluate(1.0 / 60.0)
					for w2: StringName in [&"plant", &"step", &"step_w", &"foot_turn", &"foot_lift", &"feet"]:
						pose.erase(w2)
					var q := 0
					for bone: StringName in [&"upper_leg_r", &"lower_leg_r", &"upper_leg_l", &"lower_leg_l"]:
						pose[bone] = Vector3(deg_to_rad(lerpf(from[q], to[q], k)), 0.0, 0.0)
						q += 1
					rig.set_pose(pose)
					rig.sync_skin(1.0 / 60.0)
					if bent:
						hinge = maxf(hinge, _stands_off(rig._cloth.call(&"panels"))[0])
					elif i % 3 == 0:
						_judge(rig, arr, rig._cloth.call(&"panels"), worst, act)
		check(hinge > OFF, "%s: planted, a bend that gives way: %.0f degrees" % [w[0], hinge])
		check(float(_most[0]) <= OFF, "%s: no fold stands off the first by more than %.0f degrees (%.1f, %s)" % [w[0], OFF, _most[0], _most[1]])
		_most = [0.0, ""]
		check(int(worst.open) == 0, "%s: the cloth is closed all round in every stride (%d gaps %s)" % [w[0], worst.open, worst.get("gap", "")])
		check(float(worst.through) < 0.012, "%s: no leg comes through (%.0f mm, %s)" % [w[0], float(worst.through) * 1000.0, worst.in])
		if not String(w[0]) in ["kilt", "wrap skirt", "coat"]:
			check(float(still.through) > 0.03, "%s: planted, a skirt that does not move is caught (%.0f mm)" % [w[0], float(still.through) * 1000.0])
		rig.queue_free()
		await process_frame
	FigureModel.settle()
	print("SKIRTS: %d checks, %d failed" % [checks, fails])
	quit(fails)


var _most := [0.0, ""]


## By how much a lower fold stands further out than the first of its panel, at most (degrees), and which.
func _stands_off(panels: Array) -> Array:
	var most := [0.0, -1]
	for i in 8:
		var d := Vector3(sin(TAU * i / 8.0), 0.0, cos(TAU * i / 8.0))
		var a := PackedFloat32Array()
		for n in 3:
			var u := -(panels[n * 8 + i] as Transform3D).basis.y
			a.append(rad_to_deg(atan2(Vector2(u.x, u.z).length() * signf(u.dot(d)), -u.y)))
		for n: int in [1, 2]:
			if a[n] - a[0] > most[0]:
				most = [a[n] - a[0], i]
	return most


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
	var third := FigureOps.bone_index(&"panel_0c")
	if at != "":
		var off := _stands_off(panels)
		if off[0] > _most[0]:
			_most = [off[0], "%s, panel %d" % [at, off[1]]]
	var out := PackedVector3Array()
	for i in v.size():
		var p := Vector3.ZERO
		for j in 4:
			var k := w[i * 4 + j]
			if k > 0.0:
				var bone := b[i * 4 + j]
				p += ((panels[bone - third + 16 if bone >= third else bone - first] as Transform3D) * v[i] if bone >= first else v[i]) * k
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
	# A leg against the cloth over it: both as seen from the waist's middle, each by how far off it is and how far from straight down.
	# (By height alone, as it was, a thigh lifted level was held against whatever cloth hung as high as it at that side of him, not
	# against the cloth that lies on it.)
	var swung := {}
	var far := PackedFloat32Array()
	far.resize(AZ)
	for p in out:
		var a := posmod(roundi(atan2(p.x, p.z) / TAU * AZ), AZ)
		var flat := Vector2(p.x, p.z).length()
		var off := Vector2(flat, top - p.y).length()
		var key := a * 1000 + int(floor(off / DY))
		swung[key] = maxf(swung.get(key, -1.0), atan2(flat, top - p.y))
		far[a] = maxf(far[a], off)
	var to_hips := hips.global_transform.affine_inverse()
	for sd: String in ["_r", "_l"]:
		var h: Vector3 = to_hips * (rig.bones[StringName("upper_leg" + sd)] as Node3D).global_position
		var k: Vector3 = to_hips * (rig.bones[StringName("lower_leg" + sd)] as Node3D).global_position
		var f: Vector3 = to_hips * (rig.bones[StringName("foot" + sd)] as Node3D).global_position
		for t in 9:
			var c := h.lerp(k, 0.4 + 0.15 * t) if t < 5 else k.lerp(f, 0.2 * (t - 4))
			var flat := Vector2(c.x, c.z).length()
			var off := Vector2(flat, top - c.y).length()
			var a := posmod(roundi(atan2(c.x, c.z) / TAU * AZ), AZ)
			if flat < 0.03 or off < 0.1 or off > far[a] - 0.03:
				continue                       # under the middle, at the waist itself, or bare below the hem
			var row := int(floor(off / DY))
			var over := -1.0
			for e: int in [-1, 0, 1]:
				over = maxf(over, swung.get(a * 1000 + row + e, -1.0))
			var by := (atan2(flat, top - c.y) - over) * off + LEG
			if over > -1.0 and by > float(worst.through):
				worst.through = by
				worst["in"] = "%s, %s, %s" % [at, "thigh" if t < 5 else "shin", sd]
