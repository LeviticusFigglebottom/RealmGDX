extends SceneTree
## Whoever sits, sits on the seat with the feet on the floor, long legs or short (RigAnimator, the sit pose).
##   ST0 the check bites: the old pose, one drop for every body, is found
##   ST1 the hip joints are over a seat of SCALE.md's height, and as high on every body
##   ST2 the soles are on the floor
##   ST3 the shoulders are over a table of SCALE.md's height
##   ST5 the check bites: hands left where the old pose has them hang in the air
##   ST6 hands at rest lie on the thighs, none in the air and none in the leg
##   ST7 with a table before him one hand is on the board, the other round his tankard, which has not moved
##   ST8 the tankard he drinks from is that one: gone from the table meanwhile, and back where it stood
##   ST9 no wrist is bent further than a wrist goes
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


var _air: Array[float] = []
var _lap: Array[float] = []
var _board: Array[float] = []
var _grip: Array[float] = []
var _bent: Array[float] = []
var _wrong: Array[String] = []
var _no_cup := 0


## How far the palm is from the line of the thigh, less what lies between.
func _off_thigh(rig: VoxelRig, s: String) -> float:
	var h := (rig.bones[StringName("hand_" + s)] as Node3D).global_transform
	var palm := h.origin - h.basis.y.normalized() * HandRests.PALM
	var a := (rig.bones[StringName("upper_leg_" + s)] as Node3D).global_position
	var b := (rig.bones[StringName("lower_leg_" + s)] as Node3D).global_position
	return palm.distance_to(Geometry3D.get_closest_point_to_segment(palm, a, b)) - HandRests.THIGH


func _bend(rig: VoxelRig, s: String) -> float:
	var h := (rig.bones[StringName("hand_" + s)] as Node3D).global_transform
	var e := (rig.bones[StringName("lower_arm_" + s)] as Node3D).global_position
	return rad_to_deg(h.basis.y.angle_to(e - h.origin))


func _hands(rig: VoxelRig, an: RigAnimator, i: int) -> void:
	for s: String in ["r", "l"]:
		_lap.append(_off_thigh(rig, s))
		_bent.append(_bend(rig, s))
	var p := an.evaluate(1.0 / 60.0)
	p.erase(&"rest_r")
	p.erase(&"rest_l")
	rig.set_pose(p)
	for s: String in ["r", "l"]:
		_air.append(absf(_off_thigh(rig, s)))
	# a board 26 cm before him with one tankard on it, not where he would have it
	var top := DungeonKit.TABLE_H * S
	var things := TableThings.make([["tankard", Vector3(0.05, top, 0.6), 1.0]], func(v: Vector3) -> Vector3: return v)
	root.add_child(things)
	things.set_physics_process(false)
	rig.rests.sit(i * 3 + 1, 0.26, top, things, true)
	if rig.rests.cup < 0:
		_no_cup += 1
	var stood := things.xf(0)
	an.action = &"drink"
	an.t = 5.0                              # between two draughts
	var seen := [false, false]
	var ms := Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < ms:
		rig.set_pose(an.evaluate(0.0001))
		OS.delay_msec(20)
	_grip.append((rig.global_transform * rig.rests._cup_hand()).origin.distance_to((rig.bones[&"hand_r"] as Node3D).global_position))
	_board.append(absf((rig.bones[&"hand_l"] as Node3D).global_position.y - top - HandRests.BOARD))
	_bent.append(_bend(rig, "r"))
	_bent.append(_bend(rig, "l"))
	var head := (rig.bones[&"head"] as Node3D).global_position
	for f in 200:                            # one draught, from the board and back
		an.t = 9.0 + f * 0.02
		rig.set_pose(an.evaluate(0.0001))
		if f % 10 == 0:
			_bent.append(_bend(rig, "r"))
		var it := rig.held(&"weapon_r")
		if (it != null) != bool(things.things[0].off):
			_wrong.append("%d: two tankards or none at %.2f s" % [i, f * 0.02])
			break
		seen[0] = seen[0] or it != null
		seen[1] = seen[1] or (it != null and it.global_position.distance_to(head) < 0.32)
	if not (seen[0] and seen[1]):
		_wrong.append("%d: it never came to his mouth" % i)
	if rig.held(&"weapon_r") != null or not things.xf(0).is_equal_approx(stood):
		_wrong.append("%d: it is not back" % i)
	things.queue_free()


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
		_hands(rig, an, i)
		rig.queue_free()
	var fits := func(a: Array) -> bool: return a.min() > 0.01 and a.max() < 0.07
	_ok("ST0 the old pose is found", not fits.call(old), "hip joints %.3f to %.3f m over the seat" % [old.min(), old.max()])
	_ok("ST1 they sit on the seat", fits.call(hips), "hip joints %.3f to %.3f m over it" % [hips.min(), hips.max()])
	_ok("ST2 the soles are on the floor", soles.min() > -0.015 and soles.max() < 0.015, "%.3f to %.3f m off it" % [soles.min(), soles.max()])
	_ok("ST3 the shoulders are over the table", over.min() > 0.04, "%.3f to %.3f m over it" % [over.min(), over.max()])
	_ok("ST4 a sitter counts on the kit's seats", is_equal_approx(RigAnimator.new(style).seat_m, seat), "%.4f m" % seat)
	_ok("ST5 hands in the air are found", _air.max() > 0.06, "up to %.3f m off the thigh" % _air.max())
	_ok("ST6 resting hands lie on the thighs", _lap.min() > -0.012 and _lap.max() < 0.012, "%.3f to %.3f m off their place" % [_lap.min(), _lap.max()])
	_ok("ST7 a hand on the board, one round the tankard", _board.max() < 0.02 and _grip.max() < 0.02 and _no_cup == 0, "board %.3f, tankard %.3f m, %d without one" % [_board.max(), _grip.max(), _no_cup])
	_ok("ST8 he drinks from the table's own", _wrong.is_empty(), "%s" % ("%d drank" % _grip.size() if _wrong.is_empty() else ", ".join(_wrong.slice(0, 4))))
	_ok("ST9 the wrists", _bent.max() < 72.0, "%.0f degrees at most" % _bent.max())
	print("test_seats: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)
