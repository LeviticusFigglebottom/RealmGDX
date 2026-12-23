extends SceneTree
## Whoever sits, sits on the seat with the feet on the floor, long legs or short (RigAnimator, the sit pose).
##   ST0 the check bites: the old pose, one drop for every body, is found
##   ST1 the hip joints are over a seat of SCALE.md's height, and as high on every body
##   ST2 the soles are on the floor
##   ST3 the shoulders are over a table of SCALE.md's height
##   ST4 the height a sitter counts on is the one DungeonKit builds its stools, benches and armchairs to
## godot --headless --path game --script res://rig/figure/tests/test_seats.gd

const S := 1.0 / 16.0
var _bad := 0
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s  (%s)" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)
	_n += 1


func _y(rig: VoxelRig, b: String) -> float:
	return (rig.bones[StringName(b)] as Node3D).global_position.y


func _run() -> void:
	FigureModel.enabled = true          # off without a window: a server draws nobody
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var seat := float(DungeonKit.SEAT_H) * S
	var hips: Array[float] = []
	var soles: Array[float] = []
	var over: Array[float] = []
	var old: Array[float] = []
	for i in 24:
		var p := {person_seed = 300 + i * 17, lineage_seed = i, role = [&"farmer", &"merchant", &"guard"][i % 3], culture = [&"hearthfolk", &"clanfolk", &"steppe_riders", &"wellfolk"][i % 4],
			wealth = &"common", sex = &"m" if i % 2 else &"f", age_band = [&"adult", &"elder", &"adult", &"youth"][(i / 2) % 4]}
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = p.culture, wealth = &"common", variety = 1.0, gore = "off"})), null, null)
		root.add_child(rig)
		var stand := _y(rig, "foot_l")
		var an := RigAnimator.new(style).fit(rig)
		an.sit = &"sit"
		for f in 90:
			rig.set_pose(an.evaluate(1.0 / 60.0))
		hips.append(_y(rig, "hips") - seat)
		for sd: String in ["foot_r", "foot_l"]:
			soles.append(_y(rig, sd) - stand)
		over.append(_y(rig, "upper_arm_l") - DungeonKit.TABLE_H * S)
		old.append(rig.leg_k * -3.0 * S + (rig.rest[&"hips"] as Vector3).y - seat)
		rig.queue_free()
	var fits := func(a: Array) -> bool: return a.min() > 0.01 and a.max() < 0.07
	_ok("ST0 the old pose is found", not fits.call(old), "hip joints %.3f to %.3f m over the seat" % [old.min(), old.max()])
	_ok("ST1 they sit on the seat", fits.call(hips), "hip joints %.3f to %.3f m over it" % [hips.min(), hips.max()])
	_ok("ST2 the soles are on the floor", soles.min() > -0.015 and soles.max() < 0.015, "%.3f to %.3f m off it" % [soles.min(), soles.max()])
	_ok("ST3 the shoulders are over the table", over.min() > 0.04, "%.3f to %.3f m over it" % [over.min(), over.max()])
	_ok("ST4 a sitter counts on the kit's seats", is_equal_approx(RigAnimator.new(style).seat_m, seat), "%.4f m" % seat)
	print("test_seats: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)
