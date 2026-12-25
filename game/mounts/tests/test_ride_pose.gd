extends SceneTree
## combat-anim round two: the rider on Bramble (RigAnimator ride layer, HorseBody ride inputs).
##   RIDER     astride is riding, not sitting: `sitting` stays empty and the sit command is ignored in the saddle
##   SEAT      at a halt the hips are on the saddle's seat
##   CLEAR     at every gait, through a whole stride, no point of the rider's legs is inside her as she is drawn
##   STIRRUP   the ball of each foot stands on its iron's tread, at the halt and at every gait
##   STRAP     the iron hangs from the saddle's bar by the same length with nobody in it, at the halt and at every gait
##   KNEE      at the halt the leg hangs long: each knee below its hip, the heel under the hip (the lead, 12-17: not a jockey)
##   SHEATHE   the sword goes to the belt and the shield to the back before he climbs up; a blow from the saddle has it out
##   SWORD     at every gait the drawn sword is clear of her neck, chest and shoulders (carried outward and up)
##   REINS     both fists are before the rider's belly, over the pommel, and give with her head at the canter
##   POST      at the trot the rider rises out of the saddle on one beat and sits on the next
##   GALLOP    the forward seat: the trunk folded forward, the seat off the saddle
##   LEAN      in a bend at the canter the rider leans into it
##   MOUNT     getting on starts where the hips stood beside her, never jumps, and ends on the seat
##   DISMOUNT  getting off starts in the saddle, never jumps, and ends standing; his knees are the seat's in the first frame, his
##             hands are on the pommel and the cantle until his feet are down, and none reaches out into the air
##   HELD      getting on and off something carries him at every tick: the floor, a stirrup, the seat, or his hands on the saddle
##   WHISTLE   the call: the left hand comes to the mouth, the `whistle` beat is emitted
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_ride_pose.gd

const DT := 1.0 / 60.0
const S := 1.0 / 16.0

var _passed := 0
var _failed := 0
var _beats: Array = []
var _tri_v := PackedVector3Array()     # her mesh's corners, each from its own bone
var _tri_b := PackedInt32Array()
var _tri_keep := PackedInt32Array()    # the triangles of her barrel and saddle (first corner)
var _deepest := 0.0
var _fore_keep := PackedInt32Array()   # the triangles of her neck, chest and forelegs' tops (first corner)
## The points are the middle of the leg, not its skin, so none may be inside her; this is only for rounding.
const PRESS := 0.1


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


## Her barrel, cloth and saddle as they are drawn: triangles in voxels of her own frame, posed by her bones now. (Until
## 12-17 this read the voxel flipbook of the horse before her, which nothing draws any more.)
func _barrel(hb: HorseBody) -> Array[PackedVector3Array]:
	var rig := hb.rig
	if _tri_v.is_empty():
		var arr: Array = CreatureMesh.new(CreatureLibrary.spec_of(hb.species, hb.tack)).arrays({})
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var keep := {}
		for n: String in ["body", "hind", "chest"]:
			keep[rig._bone(n)] = true
		for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
			_tri_v.append(vs[i])
			_tri_b.append(bi[i * 4])
		for t in range(0, _tri_v.size(), 3):
			if keep.has(_tri_b[t]) and keep.has(_tri_b[t + 1]) and keep.has(_tri_b[t + 2]):
				_tri_keep.append(t)
	var out: Array[PackedVector3Array] = []
	for t in _tri_keep:
		out.append(PackedVector3Array([rig.motion.xf[_tri_b[t]] * _tri_v[t] / S, rig.motion.xf[_tri_b[t + 1]] * _tri_v[t + 1] / S, rig.motion.xf[_tri_b[t + 2]] * _tri_v[t + 2] / S]))
	return out


## Her neck, chest and shoulders as drawn (voxels, her frame), for the sword.
func _forehand(hb: HorseBody) -> Array[PackedVector3Array]:
	var rig := hb.rig
	_barrel(hb)
	if _fore_keep.is_empty():
		var keep := {}
		for n: String in ["chest", "neck", "neck1", "neck2", "fore_l", "fore_r"]:
			if rig._bone(n) >= 0:
				keep[rig._bone(n)] = true
		for t in range(0, _tri_v.size(), 3):
			if keep.has(_tri_b[t]) and keep.has(_tri_b[t + 1]) and keep.has(_tri_b[t + 2]):
				_fore_keep.append(t)
	var out: Array[PackedVector3Array] = []
	for t in _fore_keep:
		out.append(PackedVector3Array([rig.motion.xf[_tri_b[t]] * _tri_v[t] / S, rig.motion.xf[_tri_b[t + 1]] * _tri_v[t + 1] / S, rig.motion.xf[_tri_b[t + 2]] * _tri_v[t + 2] / S]))
	return out


## How deep the held weapon (grip to tip, 9 points) goes into her forehand, voxels; -1 when nothing with a tip is held.
func _sword_depth(a: RigActor, hb: HorseBody) -> float:
	var sock := a.rig.sockets.get(&"weapon_r") as Node3D
	var tip: Node3D = null
	if sock != null:
		tip = sock.find_child("Tip", true, false) as Node3D
	if tip == null:
		return -1.0
	var tris := _forehand(hb)
	var inv := hb.rig.global_transform.affine_inverse()
	var worst := 0.0
	for i in 9:
		var p := sock.global_position.lerp(tip.global_position, float(i) / 8.0)
		worst = maxf(worst, _depth(tris, inv * p / S))
	return worst


## How deep `p` (voxels, her frame) is inside her, measured straight out to the side he sits; 0 outside.
func _depth(tris: Array[PackedVector3Array], p: Vector3) -> float:
	var sx := 1.0 if p.x >= 0.0 else -1.0
	var far := 0.0
	for t in tris:
		var a := Vector2(t[0].y - p.y, t[0].z - p.z)
		var b := Vector2(t[1].y - p.y, t[1].z - p.z)
		var c := Vector2(t[2].y - p.y, t[2].z - p.z)
		var d := (b - a).cross(c - a)
		if absf(d) < 1e-6:
			continue
		var u := b.cross(c) / d
		var v := c.cross(a) / d
		if u < 0.0 or v < 0.0 or u + v > 1.0:
			continue
		far = maxf(far, (u * t[0].x + v * t[1].x + (1.0 - u - v) * t[2].x - p.x) * sx)
	return far


## Points on the rider's legs (hips to toes), world space: the bone line and a ring round it a voxel out.
func _leg_points(a: RigActor) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for sd: String in ["_r", "_l"]:
		var hip := (a.rig.bones[StringName("upper_leg" + sd)] as Node3D).global_position
		var knee := (a.rig.bones[StringName("lower_leg" + sd)] as Node3D).global_position
		var foot_n := a.rig.bones[StringName("foot" + sd)] as Node3D
		var ankle := foot_n.global_position
		var toe := foot_n.global_transform * (Vector3(0.0, -1.5, 1.5) * S)
		for seg: Array in [[hip, knee], [knee, ankle], [ankle, toe]]:
			for i in 5:
				out.append((seg[0] as Vector3).lerp(seg[1], (float(i) + 0.5) / 5.0))
	return out


## How many leg points are inside her by more than PRESS; the deepest goes to _deepest.
func _inside(a: RigActor, hb: HorseBody) -> int:
	var tris := _barrel(hb)
	var inv := hb.rig.global_transform.affine_inverse()
	var n := 0
	var idx := 0
	for p: Vector3 in _leg_points(a):
		var l := inv * p / S
		var dp := _depth(tris, l)
		_deepest = maxf(_deepest, dp)
		if dp > PRESS:
			n += 1
			if OS.has_environment("RIDE_TRACE"):
				print("   inside: point %d at %s by %.2f, phase %.2f gait %s" % [idx, l, dp, a.anim.ride_phase, a.anim.ride_gait])
		idx += 1
	return n


## The ball of a foot against its tread, in the foot's own axes (voxels): x across, y the sole above the tread, z along.
func _on_tread(a: RigActor, hb: HorseBody, sd: String) -> Vector3:
	var foot := a.rig.bones[StringName("foot_" + sd)] as Node3D
	var tread := hb.rig.global_transform * hb.rig.point("stirrup_" + sd)
	return (hb._ball_of(sd) - foot.global_transform.affine_inverse() * tread) / S


## From the bar on the saddle to the iron's tread (m).
func _strap(hb: HorseBody, sd: String) -> float:
	return (hb.rig.point("stirrup_" + sd) - hb.rig.point("seat") - Vector3(HorseBody.STRAP.x * (1.0 if sd == "l" else -1.0), HorseBody.STRAP.y, HorseBody.STRAP.z)).length()


func _ride(a: RigActor, hb: HorseBody, secs: float, dir: Vector3, sprint := false, collect := false, each := Callable()) -> void:
	a.command(&"move", {"dir": dir, "sprint": sprint})
	a.command(&"crouch", {"on": collect})
	for i in int(round(secs / DT)):
		a.tick(DT)
		hb.tick(DT)
		hb.animate(DT)                    # as HorseBody's own physics tick does: her back and the irons move too
		if each.is_valid():
			each.call()
		if i % 6 == 0:
			await process_frame


## What carries him now: "floor", "iron", "seat", "hands" (both on the saddle), or "" and how far (m) his lower sole is over the floor.
func _held(a: RigActor, hb: HorseBody) -> Array:
	var rest := a.rig.rest
	var ankle := ((rest[&"hips"] as Vector3).y + (rest[&"upper_leg_l"] as Vector3).y + (rest[&"lower_leg_l"] as Vector3).y + (rest[&"foot_l"] as Vector3).y) * a.rig.scale.y
	var low := INF
	for side: StringName in [&"foot_r", &"foot_l"]:
		var f := a.rig.bones[side] as Node3D
		var turn := f.global_basis.orthonormalized()
		for z: float in [-0.04, 0.13]:
			low = minf(low, (f.global_position + turn * Vector3(0.0, -ankle, z)).y)
	if low < 0.04:
		return ["floor", low]
	var rider: Variant = hb.rider
	hb.rider = a                        # (the ball of the foot is asked of her rider, and getting off he is none any more)
	var iron := minf(_on_tread(a, hb, "l").length(), _on_tread(a, hb, "r").length()) * S
	hb.rider = rider
	if iron < 0.1:
		return ["iron", low]
	var to := _hips(a) - hb.seat_world()
	if Vector2(to.x, to.z).length() < 0.2 and to.y < 0.3:
		return ["seat", low]
	var n := 0
	for sd: String in ["r", "l"]:
		var q := hb.global_basis.inverse() * ((a.rig.bones[StringName("hand_" + sd)] as Node3D).global_position - hb.seat_world())
		if absf(q.x) < 0.4 and q.y > -0.35 and q.y < 0.4 and absf(q.z) < 0.6:
			n += 1
	return ["hands" if n == 2 else "", low]


func _hips(a: RigActor) -> Vector3:
	return (a.rig.bones[&"hips"] as Node3D).global_position


var _hung := 0
var _hung_most := 0
var _hung_low := 0.0
var _by := ""


func _carried_by(a: RigActor, hb: HorseBody, tick: int) -> void:
	var by := _held(a, hb)
	if not _by.ends_with(String(by[0]) + " ") or by[0] == "" and not _by.ends_with("- "):
		_by += "%d:%s " % [tick, by[0] if by[0] != "" else "-"]
	_hung = _hung + 1 if by[0] == "" else 0
	_hung_most = maxi(_hung_most, _hung)
	if by[0] == "":
		_hung_low = maxf(_hung_low, float(by[1]))


## A step or a drop may leave him in the air for a moment, no longer than a hop.
func _told(gate: String) -> void:
	_ok("HELD", "%s: something carries him all the way" % gate.to_lower(), _hung_most <= 6, "%d ticks at most with nothing under him, his soles %.2f m up then; %s" % [_hung_most, _hung_low, _by])
	_hung = 0
	_hung_most = 0
	_hung_low = 0.0
	_by = ""


func _run() -> void:
	print("== combat-anim: the rider ==")
	AudioServer.set_bus_mute(0, true)
	var stage := Node3D.new()
	root.add_child(stage)
	var floor := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	fs.shape = box
	fs.position = Vector3(0.0, -0.5, 0.0)
	floor.add_child(fs)
	stage.add_child(floor)
	var mat := StandardMaterial3D.new()
	var hb := HorseBody.new()
	stage.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", HorseTerrain.new(), false)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, PI * 0.5)        # facing +x
	var left := hb.global_basis.x            # her left (the figure frame's +x)
	var a: RigActor = RigWorld.spawn_actor(stage, left * 1.3 + Vector3(0.2, 0.0, 0.0), PI * 0.5, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.standalone = false
	a.anim_event.connect(func(kind: StringName, _info: Dictionary) -> void: _beats.append(kind))
	for i in 30:
		a.tick(DT)
	await process_frame

	hb._irons_hang()                         # (what animate() does while nobody rides her; without her looks it does nothing then)
	hb.rig.meet()
	var strap := _strap(hb, "l")
	# ---- MOUNT (what ValleyMounts.mount does, then the clip)
	var stand_hips := _hips(a)
	var hips_before := _hips(a)
	a.command(&"sit", {"pose": &""})
	a.carrier = hb
	hb.rider = a
	hb.mode = &"ridden"
	hb._place_rider()
	a.begin_mount_clip(&"mount", hips_before)
	var prev := hips_before
	var jump := 0.0
	var jerk := 0.0
	var last_step := 0.0
	var first := Vector3.INF
	var peak_y := -INF
	var put_at := -1
	var left_at := -1
	var holds: Array[Array] = []
	for i in 110:
		a.tick(DT)
		hb.tick(DT)
		hb.animate(DT)                    # (her irons come to his feet there)
		var h := _hips(a)
		if put_at < 0 and a.weapon.has_meta(&"in_hand"):
			put_at = i
		if left_at < 0 and h.y - stand_hips.y > 0.04:
			left_at = i
		if first == Vector3.INF:
			first = h
		if OS.has_environment("RIDE_TRACE"):
			print("   mount f%d hips %s actor %s off %s" % [i, h, a.global_position, (a.rig.bones[&"hips"] as Node3D).position])
		jump = maxf(jump, h.distance_to(prev))
		jerk = maxf(jerk, absf(h.distance_to(prev) - last_step))
		last_step = h.distance_to(prev)
		peak_y = maxf(peak_y, h.y)
		prev = h
		_carried_by(a, hb, i)
		var way := a.anim.mount_u()
		if a.anim.getting_on != null and way > 0.37 and way < 0.83:
			for sd: String in ["r", "l"]:
				var hand := a.rig.bones[StringName("hand_" + sd)] as Node3D
				# (low on the flap his wrist, over it his fist)
				var at := hand.global_position if way < 0.55 else hand.global_transform * (HorseBody.FIST / 16.0)
				holds.append([way, sd, hb.global_basis.inverse() * (at - hb.seat_world()), a.anim.getting_on.near])
	_told("MOUNT")
	var sits: Vector3 = hb.global_basis.inverse() * (_hips(a) - hb.seat_world())      # POMMEL and CANTLE are from his hips as he sits
	var up_off := 0.0
	var up_where := ""
	for h: Array in holds:
		var q: Vector3 = (h[2] as Vector3) - sits - (RigAnimator.PALM if float(h[0]) >= 0.55 else Vector3.ZERO)
		q.x *= float(h[3])
		var fl := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.y), Vector2(0.0, RigAnimator.POMMEL.y), Vector2(RigAnimator.FLAP.x, RigAnimator.POMMEL.y + RigAnimator.FLAP.y))
		var off := q.distance_to(Vector3(fl.x, fl.y, clampf(q.z, RigAnimator.CANTLE.z, RigAnimator.POMMEL.z)))
		if OS.has_environment("MOUNT_TRACE"):
			print("   TR %.2f %s %s, %.2f off" % [h[0], h[1], q, off])
		if off > up_off:
			up_off = off
			up_where = "%s at %.2f, %s" % [h[1], h[0], q]
	_ok("MOUNT", "both hands are on the saddle until he is over it", holds.size() > 60 and up_off < 0.12, "%d readings, %.3f m off at the worst: %s" % [holds.size(), up_off, up_where])
	var seat := hb.seat_world()
	_ok("MOUNT", "the climb starts where the hips stood beside her", first.distance_to(stand_hips) < 0.06, "%.3f m" % first.distance_to(stand_hips))
	_ok("MOUNT", "the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm", jump < 0.09 and jerk < 0.02, "largest step %.3f m, largest change %.3f m" % [jump, jerk])
	_ok("MOUNT", "the hips rise over the seat on the way", peak_y > seat.y + 0.05, "peak %.2f seat %.2f" % [peak_y, seat.y])
	_ok("MOUNT", "mount_start and mount_seated are emitted", _beats.has(&"mount_start") and _beats.has(&"mount_seated"), str(_beats))
	await _ride(a, hb, 0.6, Vector3.ZERO)

	# ---- SHEATHE: the sword to the belt and the shield to the back before he leaves the ground; out at once for a blow
	var shield := a.rig.held(&"weapon_l")
	_ok("SHEATHE", "the sword is at the belt before he climbs", put_at >= 0 and left_at > put_at, "put away at tick %d, off the ground at %d" % [put_at, left_at])
	_ok("SHEATHE", "at the left hip, where its scabbard hangs; a shield on the back", String(a.weapon.get_parent().name) == "stow_hip" and a.weapon.transform.is_equal_approx(ArmsWorn.rest(a.rig, a.weapon)[1])
		and (shield == null or String(shield.get_parent().name) == "shield_back"), "%s, %s" % [a.weapon.get_parent().name, shield.get_parent().name if shield != null else &"no shield"])
	_ok("SHEATHE", "in a scabbard", a.weapon.has_node(^"Scabbard") or (ArmsWorn.rest(a.rig, a.weapon)[0] as Node3D).find_child("Scabbard*", false, false) != null)
	var belt := 0.0
	for i in 40:
		a.tick(DT)
		hb.tick(DT)
		belt = maxf(belt, _sword_depth(a, hb))
	_ok("SHEATHE", "it hangs beside her, not in her", belt <= 1.5, "deepest %.2f voxels" % belt)
	a.command(&"attack_press", {"dir": &"right"})
	a.command(&"attack_release", {})
	var out_at := -1
	for i in 30:
		a.tick(DT)
		hb.tick(DT)
		if out_at < 0 and a.fsm.is_attack():
			out_at = i
			_ok("SHEATHE", "a blow from the saddle has the sword in the hand from its first tick", not a.weapon.has_meta(&"in_hand") and a.weapon.get_parent() == a.rig.sockets[&"weapon_r"], String(a.weapon.get_parent().name))
	_ok("SHEATHE", "he does strike from the saddle", out_at >= 0)
	await _ride(a, hb, 1.0, Vector3.ZERO)
	_ok("SHEATHE", "it stays out for a while after", not a.weapon.has_meta(&"in_hand"))
	a._fought_t = -1.0e9                     # drawn for the gates below (SWORD)

	# ---- RIDER / SEAT
	_ok("RIDER", "astride is riding, not sitting", a.is_riding() and a.sitting == &"" and a.anim.ride, "sitting '%s'" % a.sitting)
	a.command(&"sit", {"pose": &"sit_ground"})
	_ok("RIDER", "the sit command is ignored in the saddle", a.sitting == &"")
	seat = hb.seat_world()
	var hp := _hips(a)
	_ok("SEAT", "at a halt the hips sit on the seat (the thighs on the leather)", Vector2(hp.x - seat.x, hp.z - seat.z).length() < 0.15 and hp.y - seat.y > 0.06 and hp.y - seat.y < 0.18,
		"hips %s seat %s" % [hp, seat])

	# ---- STIRRUP / REINS at the halt
	# Control for CLEAR: a point a hand below the seat is inside her, and one a leg's width out from her is not.
	var ctl := hb.rig.global_transform.affine_inverse() * (hb.seat_world() - Vector3(0.0, 0.3, 0.0)) / S
	var tr := _barrel(hb)
	_ok("CLEAR", "control: a point under the saddle reads as inside her, one beside her as outside", _depth(tr, ctl) > 2.0 and _depth(tr, ctl + Vector3(9.0, 0.0, 0.0)) == 0.0, "%.2f deep, %d triangles" % [_depth(tr, ctl), tr.size()])
	for sd: String in ["l", "r"]:
		var on := _on_tread(a, hb, sd)
		_ok("STIRRUP", "halt: the ball of the %s foot stands on the tread" % ("left" if sd == "l" else "right"), on.length() < 0.15, "off by %s voxels" % on)
	var hinv := hb.rig.global_transform.affine_inverse()
	for sd: String in ["l", "r"]:
		var hip := hinv * (a.rig.bones[StringName("upper_leg_" + sd)] as Node3D).global_position / S
		var knee := hinv * (a.rig.bones[StringName("lower_leg_" + sd)] as Node3D).global_position / S
		var heel := hinv * (a.rig.bones[StringName("foot_" + sd)] as Node3D).global_position / S
		_ok("KNEE", "halt: the %s knee is below its hip and the heel under the hip" % ("left" if sd == "l" else "right"),
			knee.y < hip.y - 1.0 and absf(heel.z - hip.z) < 3.0,
			"knee %.1f voxels below the hip, heel %.1f voxels before it" % [hip.y - knee.y, heel.z - hip.z])
		var bent := rad_to_deg((hip - knee).angle_to(knee - heel))
		_ok("KNEE", "halt: it is bent, not drawn up", bent > 10.0 and bent < 70.0, "%.0f degrees" % bent)
		_ok("STRAP", "halt: as long as with nobody in the iron", absf(_strap(hb, sd) - strap) < 0.05, "%.3f m, %.3f with nobody" % [_strap(hb, sd), strap])
	var torso := a.rig.bones[&"torso"] as Node3D
	var tinv := torso.global_transform.affine_inverse()
	var hl := tinv * (a.rig.bones[&"hand_l"] as Node3D).global_position / S
	var hr := tinv * (a.rig.bones[&"hand_r"] as Node3D).global_position / S
	_ok("REINS", "both fists are before the belly (torso frame, voxels)", hl.z > 3.6 and hr.z > 3.6 and hl.y < 4.0 and hr.y < 4.0 and absf(hl.x) < 4.5 and absf(hr.x) < 4.5,
		"l %s r %s" % [hl, hr])

	# ---- CLEAR / POST / GALLOP / walk, trot, canter, gallop over whole strides
	var fwd := hb.forward()
	var st := {"post_hi": -INF, "post_lo": INF, "nod_lo": INF, "nod_hi": -INF, "pitch": 0.0, "gap": 0.0, "roll": 0.0}
	for gait: Array in [["walk", false, true, 2.5], ["trot", false, false, 2.5], ["canter", true, false, 0.9], ["gallop", true, false, 2.5]]:
		var name := String(gait[0])
		await _ride(a, hb, float(gait[3]), fwd, bool(gait[1]), bool(gait[2]))
		var bad := [0, 0]
		var stats := {"gait": hb.gait}
		var off := [0.0]
		var slack := [0.0]
		var blade := [-1.0]
		_deepest = 0.0
		var each := func() -> void:
			bad[0] += _inside(a, hb)
			bad[1] += 1
			for sd: String in ["l", "r"]:
				off[0] = maxf(off[0], _on_tread(a, hb, sd).length())
				slack[0] = maxf(slack[0], absf(_strap(hb, sd) - strap))
			blade[0] = maxf(blade[0], _sword_depth(a, hb))
			var h := _hips(a)
			var sy := hb.seat_world().y
			if name == "trot":
				st.post_hi = maxf(st.post_hi, h.y - sy)
				st.post_lo = minf(st.post_lo, h.y - sy)
			if name == "canter":
				# The fist along her (seat frame: the rider's own torso moves with the rocking seat).
				var hz := hb.global_transform.affine_inverse() * (a.rig.bones[&"hand_l"] as Node3D).global_position
				st.nod_lo = minf(st.nod_lo, hz.z / S)
				st.nod_hi = maxf(st.nod_hi, hz.z / S)
			if name == "gallop":
				var up := (a.rig.bones[&"torso"] as Node3D).global_basis.y.normalized()
				st.pitch = maxf(st.pitch, rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0))))
				st.gap = maxf(st.gap, h.y - sy)
		await _ride(a, hb, 1.2 if name != "canter" else 0.25, fwd, bool(gait[1]), bool(gait[2]), each)
		_ok("CLEAR", "%s: no point of the legs inside her" % name, int(bad[0]) == 0 and _tri_keep.size() > 100,
			"%d of %d samples' points deeper than %.1f voxel; deepest %.2f (gait %s)" % [bad[0], int(bad[1]) * 30, PRESS, _deepest, stats.gait])
		_ok("STIRRUP", "%s: both feet stay on their treads" % name, off[0] < 0.15, "worst %.2f voxels" % off[0])
		_ok("STRAP", "%s: it stays that long" % name, float(slack[0]) < 0.08, "%.3f m longer or shorter at worst" % slack[0])
		_ok("SWORD", "%s: the drawn sword stays clear of her neck, chest and shoulders" % name, float(blade[0]) >= 0.0 and float(blade[0]) <= PRESS,
			("no sword in hand" if float(blade[0]) < 0.0 else "deepest %.2f voxels" % float(blade[0])))
	_ok("POST", "at the trot the rider rises and sits", st.post_hi - st.post_lo > 0.1 and st.post_lo < 0.18, "hips over the seat %.3f .. %.3f m" % [st.post_lo, st.post_hi])
	_ok("REINS", "at the canter the fists give with her head", st.nod_hi - st.nod_lo > 1.0, "fist z %.2f .. %.2f vox" % [st.nod_lo, st.nod_hi])
	_ok("GALLOP", "the forward seat: trunk folded forward", st.pitch > 25.0, "%.1f deg" % st.pitch)
	_ok("GALLOP", "the forward seat: off the saddle", st.gap > 0.06, "%.3f m" % st.gap)

	# ---- LEAN: a bend at the canter
	await _ride(a, hb, 0.5, fwd, true, false)
	await _ride(a, hb, 0.6, fwd.rotated(Vector3.UP, 1.2), true, false, func() -> void:
		var inv := hb.global_transform.affine_inverse()
		var lean := (inv * (a.rig.bones[&"head"] as Node3D).global_position).x - (inv * _hips(a)).x
		if OS.has_environment("RIDE_TRACE"):
			print("   lean %.3f turn %.2f torso %s" % [lean, a.anim.ride_turn, (a.rig.bones[&"torso"] as Node3D).rotation_degrees])
		st.roll = maxf(st.roll, lean))
	_ok("LEAN", "turning left at speed the rider leans left (head over the hips toward her left)", st.roll > 0.04, "%.3f m (yaw rate %.2f)" % [st.roll, hb.yaw_rate])

	# ---- DISMOUNT (halt, then what ValleyMounts.dismount does)
	await _ride(a, hb, 6.0, Vector3.ZERO)
	var in_saddle := _hips(a)
	var spot := hb.global_position + hb.global_basis.x * MountData.rf("dismount_side_m", 1.0)
	a.carrier = null
	hb.rider = null
	hb.mode = &"idle"
	a.global_position = spot
	a.face_yaw = hb.heading
	var thigh := func() -> float: return ((a.rig.bones[&"lower_leg_l"] as Node3D).global_position - (a.rig.bones[&"upper_leg_l"] as Node3D).global_position).dot(hb.forward())
	var knee_was: float = thigh.call()
	a.begin_mount_clip(&"dismount", in_saddle, NAN, hb)
	_ok("DISMOUNT", "he goes down by the iron", a.anim.getting_down != null, "")
	var tread_off := 0.0
	var tread_n := 0
	var knee_now: float = thigh.call()
	var horn := in_saddle + hb.global_basis * RigAnimator.POMMEL
	var near_sd := "r" if (in_saddle - spot).dot(hb.global_basis.x) < 0.0 else "l"
	var held_off := 0.0
	var held_n := 0
	var air := 0
	prev = in_saddle
	jump = 0.0
	jerk = 0.0
	last_step = 0.0
	first = Vector3.INF
	for i in 80:
		a.tick(DT)
		hb.animate(DT)
		var h := _hips(a)
		var way := a.anim.down_u()
		if way > 0.44 and way < 0.95:
			hb.rider = a
			tread_off = maxf(tread_off, _on_tread(a, hb, "l" if near_sd == "r" else "r").length() * S)
			hb.rider = null
			tread_n += 1
		for sd: String in ["r", "l"]:
			var hand := a.rig.bones[StringName("hand_" + sd)] as Node3D
			# (low on the flap his wrist, over it his fist, as he gets on)
			var wr := hand.global_position if way < 0.55 else hand.global_transform * (HorseBody.FIST / 16.0) - hb.global_basis * RigAnimator.PALM
			var sh := (a.rig.bones[StringName("upper_arm_" + sd)] as Node3D).global_position
			# From the saddle: its top from pommel to cantle, and the flap on his side.
			var q := hb.global_basis.inverse() * (wr - in_saddle)
			q.x *= 1.0 if near_sd == "r" else -1.0
			var fl := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.y), Vector2(0.0, RigAnimator.POMMEL.y), Vector2(RigAnimator.FLAP.x, RigAnimator.POMMEL.y + RigAnimator.FLAP.y))
			var off := q.distance_to(Vector3(fl.x, fl.y, clampf(q.z, RigAnimator.CANTLE.z, RigAnimator.POMMEL.z)))
			if OS.has_environment("DISMOUNT_TRACE"):
				print("   f%02d %s wrist to pommel %.2f, shoulder to pommel %.2f, wrist below shoulder %.2f" % [i, sd, off, sh.distance_to(horn), sh.y - wr.y])
			# (The hand that is still putting the sword away has no hold yet.)
			if way > 0.4 and way < 0.83 and not (a.anim.reach_t >= 0.0 and a.anim.reach_left == (sd == "l")):
				held_off = maxf(held_off, off)
				held_n += 1
			if off > 0.25 and wr.y > sh.y - 0.15:
				air += 1
		if first == Vector3.INF:
			first = h
		else:
			jerk = maxf(jerk, absf(h.distance_to(prev) - last_step))
		jump = maxf(jump, h.distance_to(prev))
		last_step = h.distance_to(prev)
		prev = h
		_carried_by(a, hb, i)
	_told("DISMOUNT")
	a.rig.position.y += 0.3
	var hung := _held(a, hb)
	a.rig.position.y -= 0.3
	_ok("HELD", "planted: beside her with his feet in the air nothing carries him", hung[0] == "", str(hung))
	await _ride(a, hb, 0.5, Vector3.ZERO)
	_ok("DISMOUNT", "in the first frame he still sits: his knee is where it was", absf(knee_now - knee_was) < 0.05 and knee_was > 0.1, "%.2f m before the hip, %.2f before" % [knee_now, knee_was])
	_ok("DISMOUNT", "his hands are on the saddle until his feet are down", held_n >= 30 and held_off < 0.12, "%d ticks, %.3f m off at the worst" % [held_n, held_off])
	_ok("DISMOUNT", "one foot stands in the iron until the other is on the floor", tread_n > 25 and tread_off < 0.1, "%d ticks, %.3f m off at the worst" % [tread_n, tread_off])
	_ok("DISMOUNT", "no hand reaches out into the air: what lets go falls to his side at once", air <= 8, "%d ticks with a hand up and nothing in it" % air)
	var stand := a.global_position
	var hs := _hips(a)
	_ok("DISMOUNT", "the descent starts in the saddle", first.distance_to(in_saddle) < 0.06, "%.3f m" % first.distance_to(in_saddle))
	_ok("DISMOUNT", "the hips never jump: at most 5.4 m/s, no step changes by 2 cm", jump < 0.09 and jerk < 0.02, "largest step %.3f m, largest change %.3f m" % [jump, jerk])
	_ok("DISMOUNT", "it ends standing beside her", absf((hs - stand).y - (stand_hips.y - 0.0)) < 0.08 and not a.anim.mount_active() and a.anim.sit_w < 0.05,
		"hips %.2f m over the feet (standing %.2f)" % [(hs - stand).y, stand_hips.y])
	a._fought_t = INF
	_ok("SHEATHE", "the blade is bare in his hand", not a.weapon.has_node(^"Scabbard"))
	_ok("SHEATHE", "on his feet again he has it in his hand", a.weapon.get_parent() == a.rig.sockets[&"weapon_r"] and not a.rig.stowed)
	_ok("DISMOUNT", "dismount_start and dismount_land are emitted", _beats.has(&"dismount_start") and _beats.has(&"dismount_land"))

	# ---- WHISTLE
	_beats.clear()
	a.play_gesture(&"whistle")
	var near := INF
	for i in 60:
		a.tick(DT)
		var head := a.rig.bones[&"head"] as Node3D
		var mouth := head.global_transform * (Vector3(0.0, 2.5, 4.5) * S)
		var hand := a.rig.bones[&"hand_l"] as Node3D
		var fist := hand.global_transform * (Vector3(0.0, -1.5, 0.0) * S)
		near = minf(near, fist.distance_to(mouth))
	_ok("WHISTLE", "the left hand comes to the mouth", near < 0.12, "closest %.3f m" % near)
	_ok("WHISTLE", "the whistle beat is emitted", _beats.has(&"whistle"))

	a.queue_free()
	hb.queue_free()
	stage.queue_free()
	await process_frame
	await process_frame
	_ok("ORPHANS", "no orphan nodes", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
