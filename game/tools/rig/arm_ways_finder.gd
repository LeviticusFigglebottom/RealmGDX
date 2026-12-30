extends RefCounted
## Finds the way of hand and elbow through every cut (ArmWays) (tools/rig/arm_ways_bake.gd writes them down, test_arm_ways looks whether they are still those of the keys).
## Each cut is gone through in half ticks. At each the hand may lie at any of PLACES round the handle and the elbow at any of PLACES on
## its circle; what the wrist, the ribs and the face suffer by it costs, and how far it is from the pose as it was drawn (in the live
## part: from the knuckles, or the back edge, leading), and a step from place to place what it is in degrees a tick, squared.
## The cheapest way through is the shortest path (it knows at the turn where the cut goes).

const Table := preload("res://rig/arm_ways_table.gd")
const DT := 1.0 / 60.0
const PLACES := 36
const REACHES := 4                    # places in half a tick, at the most
const STEP_COST := 0.5                # a place in half a tick
const HAND_KEYED := 0.8
const OVER := 4.0
const EDGE := 0.35
const FAR := 12.0                      # a voxel by which the arm is too short (and two, by which it cannot fold so close: he would hold the weapon elsewhere)
const EASY := 62.0                    # degrees the wrist may bend for nothing ...
const LAST := 74.0                    # ... and what it may not (the gate says 80; the roll of the edge comes on top)
var _seen: Array = []
var say := ""
var out_ways := {}
var of := {}                          # key -> what it was found from, in hundredths of a voxel (is the table old?)
var only_keys := false                # (the test: what the keys are now, no search)



## {key: STEP * 4 + 1 times the hand's up and the elbow's direction, in hundredths}
func find_all(stage: Node3D) -> Dictionary:
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	RigPoseKit.probe = func(side: int, spec: Dictionary, dir: Vector3, authored: Vector3, held: Vector3, hand: Basis, a: float, d: float, sh: Vector3, wrist: Vector3) -> void:
		_seen.append([side, spec, dir, authored, held, hand, a, d, sh, wrist])
	for e: Array in kits():
		_kit(actor, e)
	RigPoseKit.probe = Callable()
	actor.queue_free()
	return out_ways


## Everything that is swung or thrown: [weapon, shield, how it is thrown, the staff's gesture].
static func kits() -> Array:
	var out: Array = []
	for arch: String in WeaponKit.list_archetypes():
		if GearHolds.archetype(arch) != "recurve_bow":
			out.append([arch, "", &"", &""])
	out.append_array([["arming_sword", "heater_shield", &"", &""], ["arming_sword", "buckler", &"", &""], ["fists", "", &"", &""],
		["ash_spear", "", &"javelin", &""], ["arming_sword", "", &"hand", &""], ["spell_staff", "", &"", &"tide"], ["spell_staff", "", &"", &"storm"], ["spell_staff", "", &"", &"flame"]])
	return out


static func equip(actor: RigActor, e: Array) -> void:
	var arch: String = e[0]
	var mv := WeaponLoadoutController.get_moveset_profile(GearHolds.archetype(arch), "", e[1] != "", "steel")
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	var anim := actor.anim
	actor.family = fam
	actor.fsm.family = fam
	anim.family = fam
	actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	var item: Node3D = GearHolds.make(arch) if arch != "fists" else null
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item
	actor.rig.hold(&"weapon_l", WeaponKit.make_shield(e[1]) if e[1] != "" else null)
	anim.shield_raised = e[1] != "" and e[1] != "buckler"
	anim.ready = true
	anim.throwing = &""
	anim.spell_gesture = e[3]


func _kit(actor: RigActor, e: Array) -> void:
	equip(actor, e)
	var anim := actor.anim
	for heavy: bool in [false, true]:
		for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
			if e[2] != &"" and dir != &"overhead":
				continue
			for i in 60:
				actor.fsm.tick(DT)
				actor._pose(anim.evaluate(DT))
			actor.vitals.stamina = actor.vitals.max_stamina
			actor.fsm.begin_attack(dir, heavy, false)
			anim.throwing = e[2]
			var was := actor.fsm.heavy
			actor.fsm.heavy = heavy                # (begun by hand it is one only after it has been held)
			anim._high = 1.0 if heavy else 0.0
			_cut(actor, actor.style.clip(actor.fsm.clip), heavy)
			anim.throwing = &""
			actor.fsm.heavy = was
			for i in 400:
				actor.fsm.tick(DT)
				actor._pose(anim.evaluate(DT))
				if actor.fsm.state == ActionFSM.State.IDLE:
					break


func _cut(actor: RigActor, c: Dictionary, heavy: bool) -> void:
	var anim := actor.anim
	if not RigCombatMotion.is_swing(c):
		return
	var keys: Array = c.keys
	var name := String(keys[3][1]).trim_suffix("_end")
	var far := heavy and anim._last_weapon_stance in RigAnimator.TWO_HAND_STANCES
	var sides := {-1: [], 1: [], 2: []}      # (2: the left hand on the haft, which the rig puts there)
	var hafted := far or anim._last_weapon_stance in RigAnimator.TWO_HAND_STANCES
	var state := actor.fsm.state
	var clip_t := actor.fsm.clip_t
	actor.fsm.state = ActionFSM.State.ACTIVE
	actor._edge_planning = true
	if hafted:
		actor._pose_at(0.0)
	anim._xfade = 0.0                           # (the new clip is blended in from the pose before it)
	var ats := PackedFloat32Array()
	var trunk: Array[Vector3] = []
	var n := ceili(float(c.length) * 60.0 * 2.0) + 1
	for i in n:
		_seen.clear()
		var p := anim._sample_targets(keys, float(i) * 0.5 * DT, c)
		ats.append(anim._way_at)
		trunk.append((p.get(&"torso", Vector3.ZERO) as Vector3) + (p.get(&"hips", Vector3.ZERO) as Vector3))
		var last := {}                      # (a key looked up for the first time is solved too, before the pose itself)
		for s: Array in _seen:
			last[s[0]] = s
		for side: int in last:
			sides[side].append(last[side])
		if hafted:
			actor._pose_at(float(i) * 0.5 * DT)
			anim._sample_targets(keys, float(i) * 0.5 * DT, c)
			var on := _on_haft(actor.rig)
			if not on.is_empty():
				sides[2].append(on)
	actor.fsm.state = state
	actor.fsm.clip_t = clip_t
	actor._edge_planning = false
	for side: int in sides:
		var key := anim.way_key(name, far, {-1: "r", 1: "l", 2: "haft"}[side])
		if (sides[side] as Array).size() == n and not out_ways.has(key):
			of[key] = _digest(sides[side])
			out_ways[key] = [] if only_keys else _way(key, sides[side], ats, trunk, out_ways.get(key.replace(" far ", " "), []) if far else [])


static func _digest(seen: Array) -> Array:
	var d := []
	for i in 9:
		var spec: Dictionary = seen[roundi(float(i) / 8.0 * float(seen.size() - 1))][1]
		for v: Vector3 in [spec.fist, (spec.fwd as Vector3).normalized()]:
			d.append_array([roundi(v.x * 100.0), roundi(v.y * 100.0), roundi(v.z * 100.0)])
	return d


## What the probe says of an arm that a pose is solved for, of the left arm as the rig put it on the haft.
func _on_haft(rig: VoxelRig) -> Array:
	var main := rig.held(&"weapon_r")
	var grip := main.get_node_or_null("GripL") as Node3D if main != null else null
	if grip == null or not rig._grip_l:
		return []
	var torso := (rig.bones[&"torso"] as Node3D).global_transform
	var into := torso.affine_inverse()
	var turn := torso.basis.orthonormalized().inverse()
	var sh := into * (rig.bones[&"upper_arm_l"] as Node3D).global_position / VoxelRig.S
	var elbow := into * (rig.bones[&"lower_arm_l"] as Node3D).global_position / VoxelRig.S
	var bone := rig.bones[&"hand_l"] as Node3D
	var wrist := into * bone.global_position / VoxelRig.S
	var hand := turn * (bone.global_basis * (rig._bind_inv.get(&"hand_l", Basis.IDENTITY) as Basis).inverse()).orthonormalized()
	var axis := (turn * main.global_basis.y).normalized()
	var dir := (wrist - sh).normalized()
	var held := dir.cross(elbow - sh).normalized()
	var spec := {fist = RigPoseKit.to_board(into * grip.global_position / VoxelRig.S), fwd = axis, up = axis, pole = rig._grip_pole / VoxelRig.S - sh}
	var a := acos(clampf(dir.dot((elbow - sh).normalized()), -1.0, 1.0))
	return [2, spec, dir, dir.cross(spec.pole).normalized(), held, hand, a, (wrist - sh).length(), sh, wrist]


## [dir, along, out_m, sh, wrist, hand] of an arm whose hand lies with `up` (RigPoseKit.arm, up to where the elbow is asked for).
static func reach(side: int, spec: Dictionary, up: Vector3) -> Array:
	var z := (spec.fwd as Vector3).normalized()
	var y := (up - z * up.dot(z)).normalized()
	var hand := Basis(y.cross(z), y, z) * VoxelGear.unslant(float(spec.get("thrust", 0.0)))
	var wrist := RigPoseKit.to_body(spec.fist) + hand.y * RigPoseKit.FIST
	var s0 := Vector3(RigPoseKit.SHOULDER.x * float(side), RigPoseKit.SHOULDER.y, RigPoseKit.SHOULDER.z) + (spec.get("shoulder", Vector3.ZERO) as Vector3)
	var to := wrist - s0
	var total := RigPoseKit.UPPER + RigPoseKit.LOWER
	var excess := to.length() - total * 0.985
	var sh := s0 + (to.normalized() * minf(excess, RigPoseKit.MAX_PROTRACT) if excess > 0.0 else Vector3.ZERO)
	to = wrist - sh
	var d := clampf(to.length(), RigPoseKit.NEAREST, total - 0.001)
	var a := acos(clampf((RigPoseKit.UPPER * RigPoseKit.UPPER + d * d - RigPoseKit.LOWER * RigPoseKit.LOWER) / (2.0 * RigPoseKit.UPPER * d), -1.0, 1.0))
	return [to.normalized(), RigPoseKit.UPPER * cos(a) - d, RigPoseKit.UPPER * sin(a), sh, wrist, hand, maxf(0.0, to.length() - total * 0.97) + 2.0 * maxf(0.0, RigPoseKit.NEAREST - to.length())]


func _way(key: String, seen: Array, ats: PackedFloat32Array, trunk: Array[Vector3], light: Array) -> Array:
	var side: int = signi(seen[0][0])
	var haft := int(seen[0][0]) == 2
	var free_over := 1.8 if haft else 0.8        # (radians)
	var last := LAST - 4.0 if haft else LAST
	var n := seen.size()
	var ups: Array[Vector3] = []             # the way of measuring: how hand and elbow lay in the stance, carried along by the arm
	var outs: Array[Vector3] = []
	var costs: Array[PackedFloat32Array] = []
	var uppers: Array[PackedVector3Array] = []
	var fores: Array[PackedVector3Array] = []
	var spec: Dictionary = seen[0][1]
	var z := (spec.fwd as Vector3).normalized()
	var up := (seen[0][5] as Basis * VoxelGear.unslant(float(spec.get("thrust", 0.0))).inverse()).y
	var out := (seen[0][4] as Vector3).cross(seen[0][2]).normalized()
	for i in n:
		spec = seen[i][1]
		z = (spec.fwd as Vector3).normalized()
		up = (up - z * up.dot(z)).normalized()
		ups.append(up)
		var keyed: Vector3 = spec.get("up", Vector3.UP)
		keyed = keyed - z * keyed.dot(z)
		var sure := smoothstep(0.1, 0.5, keyed.length())      # (beside the weapon's line it says little)
		keyed = keyed.normalized()
		var a: Dictionary = seen[maxi(i - 1, 0)][1]
		var b: Dictionary = seen[mini(i + 1, n - 1)][1]
		var goes := _tip(b, trunk[mini(i + 1, n - 1)]) - _tip(a, trunk[maxi(i - 1, 0)])
		goes = (Basis(Vector3.UP, deg_to_rad(trunk[i].y)).inverse() * goes)
		goes -= z * goes.dot(z)
		var live := 0.0 if int(seen[0][0]) == 2 else smoothstep(0.05, 0.4, goes.length()) * smoothstep(0.9, 1.2, ats[i]) * (1.0 - smoothstep(2.9, 3.05, ats[i]))
		goes = goes.normalized()
		# a held blow goes over from the light one's way to the heavy's while it is drawn back
		var near_up := Vector3.ZERO
		var near_out := Vector3.ZERO
		if not light.is_empty():
			var o := 6 * int(Table.STEP)
			near_up = Vector3(light[o], light[o + 1], light[o + 2]).normalized()
			near_out = Vector3(light[o + 3], light[o + 4], light[o + 5]).normalized()
		var drawn_back := 0.0 if light.is_empty() else smoothstep(0.8, 0.95, ats[i]) * (1.0 - smoothstep(1.02, 1.15, ats[i]))
		var row := PackedFloat32Array()
		var ups_i := PackedVector3Array()
		var fores_i := PackedVector3Array()
		var yaw := Basis(Vector3.UP, deg_to_rad(trunk[i].y))
		var carried := out
		for h in PLACES:
			var y := up.rotated(z, TAU * h / PLACES)
			var r := reach(side, spec, y)
			var dir: Vector3 = r[0]
			var along: float = r[1]
			var out_m: float = r[2]
			var sh: Vector3 = r[3]
			var wrist: Vector3 = r[4]
			var hand: Basis = r[5]
			var pole: Vector3 = spec.get("pole", Vector3(0.6 * float(side), -0.6, -0.5))
			var drawn := (pole - dir * pole.dot(dir)).normalized()
			var ref := (out - dir * out.dot(dir)).normalized()
			if h == 0:
				carried = ref
			var ortho := dir.cross(ref)
			var at_drawn := wrist + dir * along + drawn * out_m
			var lat := absf(at_drawn.x) - RigPoseKit.ELBOW_IN
			var face := RigPoseKit._before_face(at_drawn, wrist)
			var base := HAND_KEYED * sure * pow(y.angle_to(keyed) / PI, 2.0) * (1.0 - live)
			base += EDGE * live * (1.0 - absf(y.dot(goes)) + (0.25 if y.dot(goes) > 0.0 else 0.0))      # (the knuckles lead, or the back edge)
			base += FAR * float(r[6])
			if drawn_back > 0.0:
				base += OVER * drawn_back * pow(maxf(y.angle_to(near_up) - free_over, 0.0) / 1.3, 2.0)
			for k in PLACES:
				var phi := TAU * k / PLACES
				var way := ref * cos(phi) + ortho * sin(phi)
				var f := (dir * along + way * out_m) / RigPoseKit.LOWER
				var elbow := wrist + dir * along + way * out_m
				var bend := rad_to_deg(f.normalized().angle_to(hand.y))
				ups_i.append(yaw * (elbow - sh).normalized())
				fores_i.append(yaw * f.normalized())
				var cost := base + 0.6 * maxf(0.0, RigPoseKit.wrist_excess(hand, f)) + 0.5 * maxf(0.0, bend - EASY) / (LAST - EASY) + (4.0 if haft else 2.0) * maxf(0.0, bend - last)
				if cost < 40.0:
					cost += (30.0 if haft else 8.0) * maxf(0.0, RigPoseKit._arm_depth(sh, wrist, elbow) - (0.1 if haft else 0.3)) + 1.5 * RigPoseKit._medial(elbow, lat) + maxf(0.0, RigPoseKit._before_face(elbow, wrist) - face)
				if drawn_back > 0.0:
					cost += OVER * drawn_back * pow(maxf(way.angle_to(near_out) - free_over, 0.0) / 1.3, 2.0)
				row.append(cost + 0.35 * minf(out_m, 1.0) * pow(way.angle_to(drawn) / PI, 2.0))
		out = carried
		outs.append(out)
		costs.append(row)
		uppers.append(ups_i)
		fores.append(fores_i)
	# where it ends: as the stance has it
	spec = seen[-1][1]
	z = (spec.fwd as Vector3).normalized()
	var end_up := (seen[-1][5] as Basis * VoxelGear.unslant(float(spec.get("thrust", 0.0))).inverse()).y
	var h_end := posmod(roundi(ups[-1].signed_angle_to(end_up, z) / TAU * PLACES), PLACES)
	var dir_end: Vector3 = seen[-1][2]
	var end_out := (seen[-1][4] as Vector3).cross(dir_end).normalized()
	var ref_end := (outs[-1] - dir_end * outs[-1].dot(dir_end)).normalized()
	var k_end := posmod(roundi(ref_end.signed_angle_to(end_out, dir_end) / TAU * PLACES), PLACES)
	# the shortest way: over the elbow's places, then over the hand's
	var best := PackedFloat32Array()
	best.resize(PLACES * PLACES)
	best.fill(1e9)
	best[0] = 0.0
	var by_k: Array[PackedInt32Array] = []
	var by_h: Array[PackedInt32Array] = []
	for i in range(1, n):
		var slow := STEP_COST * (1.0 + 8.0 * maxf(1.0 - float(i) / 16.0, 0.0) + 3.0 * maxf(1.0 - float(n - 1 - i) / 10.0, 0.0))
		var mid := PackedFloat32Array()
		mid.resize(PLACES * PLACES)
		var bk := PackedInt32Array()
		bk.resize(PLACES * PLACES)
		var ua := uppers[i - 1]
		var ub := uppers[i]
		var fa := fores[i - 1]
		var fb := fores[i]
		for h in PLACES:
			for k in PLACES:
				var v := 1e18
				var u := ub[h * PLACES + k]
				var f := fb[h * PLACES + k]
				for r in range(-REACHES, REACHES + 1):
					var j := posmod(k + r, PLACES)
					var at := h * PLACES + j
					# (what upper arm and forearm really turn by, his trunk with them: a chord of 0.17 is a place)
					var c := best[at] + slow * (0.6 * float(r * r) + 2.0 * float(maxi(absi(r) - 2, 0)) + 14.0 * (u.distance_squared_to(ua[at]) + f.distance_squared_to(fa[at])))
					if c < v:
						v = c
						bk[h * PLACES + k] = j
				mid[h * PLACES + k] = v
		var now := PackedFloat32Array()
		now.resize(PLACES * PLACES)
		var bh := PackedInt32Array()
		bh.resize(PLACES * PLACES)
		for h in PLACES:
			for k in PLACES:
				var v := 1e18
				for r in range(-REACHES, REACHES + 1):
					var j := posmod(h + r, PLACES)
					var c := mid[j * PLACES + k] + slow * (float(r * r) + 2.0 * float(maxi(absi(r) - 2, 0)))
					if c < v:
						v = c
						bh[h * PLACES + k] = j
				now[h * PLACES + k] = v + costs[i][h * PLACES + k]
		best = now
		by_k.append(bk)
		by_h.append(bh)
	var hs := PackedFloat32Array()
	var ks := PackedFloat32Array()
	var h := h_end
	var k := k_end
	hs.append(h)
	ks.append(k)
	for i in range(n - 2, -1, -1):
		h = by_h[i][h * PLACES + k]
		k = by_k[i][h * PLACES + k]
		hs.append(hs[-1] + wrapf(h - hs[-1], -PLACES * 0.5, PLACES * 0.5))
		ks.append(ks[-1] + wrapf(k - ks[-1], -PLACES * 0.5, PLACES * 0.5))
	hs.reverse()
	ks.reverse()
	for pass_n in 6:                                  # (a place is ten degrees: evened out between them)
		for w: PackedFloat32Array in [hs, ks]:
			var was := w.duplicate()
			for i in range(1, n - 1):
				w[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25
	var most_h := 0.0
	var most_k := 0.0
	var bent := 0.0
	var at_bent := 0.0
	var rows: Array = []
	for i in n:
		spec = seen[i][1]
		z = (spec.fwd as Vector3).normalized()
		var y := ups[i].rotated(z, TAU * hs[i] / PLACES)
		var r := reach(side, spec, y)
		var dir: Vector3 = r[0]
		var way := (outs[i] - dir * outs[i].dot(dir)).normalized().rotated(dir, TAU * ks[i] / PLACES)
		rows.append([y, way])
		var bend := rad_to_deg((dir * float(r[1]) + way * float(r[2])).angle_to((r[5] as Basis).y))
		if bend > bent:
			bent = bend
			at_bent = ats[i]
		if i >= 2:
			most_h = maxf(most_h, absf(hs[i] - hs[i - 2]) * 360.0 / PLACES)
			most_k = maxf(most_k, absf(ks[i] - ks[i - 2]) * 360.0 / PLACES)
		if say != "" and key.contains(say):
			print("%s %3d at %.2f hand %.1f elbow %.1f bend %2.0f" % [key, i, ats[i], hs[i], ks[i], bend])
	print("WAY %-38s in a tick hand %2.0f elbow %2.0f, wrist %3.0f at %.2f, cost %.0f" % [key, most_h, most_k, bent, at_bent, best[h_end * PLACES + k_end]])
	# from the clip's time to the way from key to key
	var res := []
	var j := 0
	for s in 4 * Table.STEP + 1:
		var want := float(s) / Table.STEP
		while j < n - 1 and ats[j] < want:
			j += 1
		for what in 2:
			var w: Vector3 = rows[j][what]
			if j > 0 and ats[j] > ats[j - 1] + 1e-5:
				w = (rows[j - 1][what] as Vector3).lerp(w, clampf((want - ats[j - 1]) / (ats[j] - ats[j - 1]), 0.0, 1.0)).normalized()
			res.append_array([roundi(w.x * 100.0), roundi(w.y * 100.0), roundi(w.z * 100.0)])
	return res


## Where a point well out on the weapon stands, his turned trunk with it.
static func _tip(spec: Dictionary, trunk: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(trunk.y)) * ((spec.fist as Vector3) + (spec.fwd as Vector3).normalized() * 10.0)
