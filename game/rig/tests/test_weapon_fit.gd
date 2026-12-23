extends SceneTree
## Weapon fit (briefs/A_FIT.md, the owner's merge condition of 2026-12-17): every weapon and shield, in every pose,
## in third and first person, is held by the hand and points the right way. Items are read in item space
## (VoxelGear header: +Y pommel to tip, +Z the leading edge / a shield's face / where a bow shoots).
##   frame   the item has no rotation of its own in its socket, and the sockets have the two written frames
##   grip    the grip's axis passes within GRIP_CM of the closed fist's centre (both hands where both hold)
##   wrist   standing, walking and on guard the hand bends no more than WRIST_DEG from the forearm's line (third person)
##   edge    at the fastest moment of a cut's live frames the leading edge (either edge of a two-edged blade, either
##           face of a hammer; a mace has none) faces the tip's velocity within EDGE_DEG
##   meet    the same where the live tip is farthest toward the threat: the moment a cut meets somebody in front
##   thrust  at that moment of a thrust the weapon points along its motion within EDGE_DEG
##   guard   on guard the shield's face looks at the threat within GUARD_DEG
##   rest    at rest and walking the shield's face is not edge-on to somebody in front (REST_DEG) and its top is up
##   draw    at full draw the arrow lies on the aim line, the string on the archer's side
##   staff   the staff's head is up at rest, walking and on guard; a Flame cast ends with it at the threat (CAST_DEG)
##   ground  nothing held dips below the floor; a heavy two-handed blow may touch it, its tip 0 to 3 cm in
##   cross   the weapon does not pass through the shield
##   upright in a blow with one hand the strapped board stays upright (UPRIGHT): it lay on its side, its point over his shoulder
## Clipping with the body is gear_clearance_probe's job.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_weapon_fit.gd
##      [-- view=3p|1p  models=1 (the other weapons of the armoury, on the stances of their archetypes)  only=<item>  kit=soldier  out=<json>  all=1 (print passes too)]

const S := 1.0 / 16.0
## Weapons swung in both hands, whose heavy blows may touch the ground (the ground rule).
const TWO_HANDED: Array[String] = ["bastard_longsword", "great_dane_axe", "lucerne_warhammer", "halberd", "ash_spear"]
const DT := 1.0 / 60.0
const GRIP_CM := 2.0
const UPRIGHT := 0.7              # how much of a board's own up is up, at the least, from the wind-up to the guard
const EDGE_DEG := 25.0
const HOOK_DEG := 42.0            # a sickle's inner edge and a pick's point bite when they are drawn through, not when they are square on
const HOOKED: Array[String] = ["sickle", "war_pick"]
const GUARD_DEG := 30.0
const REST_DEG := 40.0            # beyond this a camera at the front quarter sees the board edge-on
const AIM_DEG := 6.0
const CAST_DEG := 45.0
const WRIST_DEG := 80.0
## Held, and never swung: crossbow, sling and what is thrown (test_ranged_holds.gd).
const NOT_SWUNG: Array[String] = ["crossbow", "sling", "throwing_knife", "throwing_axe", "javelin", "sling_stone", "oil_flask", "casting_net"]
const CUTS: Array[StringName] = [&"right", &"left", &"overhead"]

var _n := 0
var _fails: Array[String] = []
var _by_check := {}
var _rows: Array = []
var _verbose := false
var _only := ""
var _models := false
var _kit := "soldier"
var _planting := false        # a fault stands on purpose: _check only notes that it was seen
var _seen := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, view: String, check: String, what: String) -> void:
	if _planting:
		_seen += 0 if ok else 1
		return
	_n += 1
	var k := view + " " + check
	var c: Array = _by_check.get(k, [0, 0])
	c[0] += 1
	if not ok:
		c[1] += 1
		_fails.append("%s: %s" % [k, what])
		print("  FAILED %s: %s" % [k, what])
	elif _verbose:
		print("  ok     %s: %s" % [k, what])
	_by_check[k] = c
	_rows.append({"view": view, "check": check, "ok": ok, "what": what})


static func _deg(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(a.normalized().angle_to(b.normalized()))


func _run() -> void:
	FigureModel.enabled = true                  # headless runs switch them off; the player sees the sculpted hands
	var view := ""
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("view="):
			view = a.substr(5)
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a == "models=1":
			_models = true
		elif a.begins_with("kit="):
			_kit = a.substr(4)
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a == "all=1":
			_verbose = true
	var stage := Node3D.new()
	root.add_child(stage)
	if view != "1p":
		_third_person(stage)
	if view != "3p":
		await _first_person(stage)
	_planted(stage)
	stage.queue_free()
	await process_frame
	print("")
	for k: String in _by_check:
		print("  %-12s %3d checks, %d failed" % [k, _by_check[k][0], _by_check[k][1]])
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(_rows, "\t"))
		f.close()
	print("WEAPON FIT: %d checks, %d failed" % [_n, _fails.size()])
	quit(1 if not _fails.is_empty() else 0)


func _kits() -> Array:
	var out: Array = []
	if _models or not (_only == "" or _only in WeaponKit.list_archetypes() or _only in WeaponKit.list_shields()):
		for e: Array in GearHolds.every_weapon():
			if e[0] != e[1] and not (e[0] in NOT_SWUNG) and (_only == "" or e[0] == _only):
				out.append([e[0], ""])
		return out
	for arch: String in WeaponKit.list_archetypes():
		out.append([arch, ""])
	for kind: String in WeaponKit.list_shields():
		out.append(["arming_sword", kind])
	if _only == "":
		return out
	return out.filter(func(e: Array) -> bool: return (e[1] if e[1] != "" else e[0]) == _only)


## Does it cut with either of two sides?
static func either(name: String) -> bool:
	return GearHolds.edge_of(name) == &"two" or name in ["lucerne_warhammer", "warhammer"]


## `what`: an archetype or a model of one.
func _arm(actor: RigActor, what: String, shield: String) -> Array:
	var arch := GearHolds.archetype(what)
	# As the valley arms the hero (living_valley._apply_active_weapon_loadout_to_player) and EncounterActor a foe.
	var mv := WeaponLoadoutController.get_moveset_profile(arch, "", shield != "", "steel")
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	actor.fsm.set_block(false)
	actor.family = fam
	actor.fsm.family = fam
	actor.anim.family = fam
	actor.anim.bow_draw_weight = 0.0
	actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	var item := GearHolds.make(what)
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item
	var sh: Node3D = WeaponKit.make_shield(shield) if shield != "" else null
	actor.rig.hold(&"weapon_l", sh)
	actor.anim.shield_raised = false
	actor.anim.ready = true
	actor.anim.spell_gesture = &"flame" if arch == "spell_staff" else &""
	actor.vitals.stamina = actor.vitals.max_stamina
	return [item, sh]


# ---------- does it fail when it should? ----------

## Each shared measure is given a thing that is plainly wrong, and must say so.
func _planted(stage: Node3D) -> void:
	var sword := WeaponKit.make_archetype("arming_sword")
	var axe := WeaponKit.make_archetype("battle_axe")
	var bow := WeaponKit.make_archetype("recurve_bow")
	var sh := WeaponKit.make_shield("heater_shield")
	for n: Node3D in [sword, axe, bow, sh]:
		stage.add_child(n)
	var fwd := Vector3(0, 0, -1)
	var cut := {vel = Vector3(-5, 0, 0), basis = Basis(Vector3.UP, PI * 0.5), fwd = fwd, last = Basis.IDENTITY}      # +Z to +X: back first
	var edge := func(b: Basis, vel: Vector3, dir: StringName) -> void:
		_judge_swing("1p", "planted", "battle_axe", dir, {vel = vel, basis = b, fwd = fwd, last = b})
	_fault("grip off the axis", func() -> void: _grip("1p", "planted", sword, Vector3(0.05, 0.0, 0.0)))
	_fault("grip too far along", func() -> void: _grip("1p", "planted", sword, Vector3(0.0, 0.30, 0.0)))
	_fault("back of the axe first", func() -> void: edge.call(cut.basis, cut.vel, &"right"))
	_fault("thrust across the point", func() -> void: edge.call(Basis.IDENTITY, Vector3(0, 0, -5), &"thrust"))
	_fault("no live frames", func() -> void: _judge_swing("1p", "planted", "battle_axe", &"right", {}))
	_fault("shield face to the side", func() -> void: _shield_face("1p", "planted", sh, Vector3.RIGHT, true))
	_fault("blade through the board", func() -> void:
		sword.global_position = (sh.get_node("ShieldCenter") as Node3D).global_position
		_check(not _crosses(sword, sh), "1p", "cross", "planted"))
	_fault("bow aimed sideways", func() -> void: _bow("1p", "planted", bow, Vector3.RIGHT, Vector3(0, 0, 1)))
	# and a right thing passes
	_planting = true
	_seen = 0
	_grip("1p", "planted", axe, Vector3.ZERO)
	edge.call(Basis(Vector3.UP, -PI * 0.5), Vector3(-5, 0, 0), &"right")
	_planting = false
	_check(_seen == 0, "--", "planted", "a right grip and an edge that leads pass")


func _fault(what: String, fault: Callable) -> void:
	_planting = true
	_seen = 0
	fault.call()
	_planting = false
	_check(_seen > 0, "--", "planted", "seen: " + what)


# ---------- the shared measures ----------

## Distance (cm) from a fist's centre to the item's grip axis, and the turn the item has of its own (degrees).
func _grip(view: String, label: String, item: Node3D, fist: Vector3, along := 0.0) -> void:
	var l := item.global_transform.affine_inverse() * fist * 100.0
	var off := Vector2(l.x, l.z).length()
	_check(off <= GRIP_CM and absf(l.y - along * 100.0) <= 16.0, view, "grip",
			"%s: grip axis %.1f cm from the fist's centre (limit %.0f), %.0f cm along it" % [label, off, GRIP_CM, l.y - along * 100.0])


func _shield_face(view: String, label: String, sh: Node3D, threat: Vector3, guard: bool) -> void:
	var b := sh.global_transform.basis.orthonormalized()
	var d := _deg(b.z, threat)
	if guard:
		_check(d <= GUARD_DEG, view, "guard", "%s: face %.0f deg off the threat (limit %.0f)" % [label, d, GUARD_DEG])
	else:
		_check(d <= REST_DEG and b.y.y > 0.6, view, "rest", "%s: face %.0f deg off the front (limit %.0f), top edge up %.2f (0.6)" % [label, d, REST_DEG, b.y.y])


func _low(item: Node3D) -> float:
	var y := 1e9
	for p: Vector3 in _points(item):
		y = minf(y, p.y)
	return y


func _points(item: Node3D) -> PackedVector3Array:
	var mi := item.get_node("Mesh") as MeshInstance3D
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return mi.global_transform * v


## Does any part of the weapon stand in the shield's board? (the board as a slab round its centre, 3 cm thick)
func _crosses(item: Node3D, sh: Node3D) -> bool:
	var inv := sh.global_transform.affine_inverse()
	var box := (sh.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
	var c := (sh.get_node("ShieldCenter") as Node3D).position
	for p: Vector3 in _points(item):
		var q := inv * p
		if absf(q.z - c.z + 0.03) < 0.03 and absf(q.x) < box.size.x * 0.42 and absf(q.y - c.y) < box.size.y * 0.40:
			return true
	return false


## A swing: at the tip's fastest live frame, the edge (or the point) against the tip's velocity.
func _judge_swing(view: String, label: String, arch: String, dir: StringName, best: Dictionary) -> void:
	if best.is_empty():
		_check(false, view, "edge", "%s: no live frames" % label)
		return
	var b: Basis = best.basis
	var v: Vector3 = best.vel
	if arch == "spell_staff":
		if dir == &"thrust":
			var c := _deg((best.last as Basis).y, best.fwd)
			_check(c <= CAST_DEG, view, "staff", "%s: head %.0f deg off the threat as the cast leaves (limit %.0f)" % [label, c, CAST_DEG])
		return
	if dir == &"thrust":
		var d := _deg(b.y, v)
		_check(d <= EDGE_DEG, view, "thrust", "%s: point %.0f deg off its motion (limit %.0f)" % [label, d, EDGE_DEG])
		return
	if GearHolds.edge_of(arch) == &"none":
		return
	var across := v - b.y * v.dot(b.y)             # the part of the motion that cuts
	var limit := HOOK_DEG if arch in HOOKED else EDGE_DEG
	var e := _deg(b.z, across)
	if either(arch):
		e = minf(e, 180.0 - e)
	_check(e <= limit, view, "edge", "%s: edge %.0f deg off its motion (limit %.0f)" % [label, e, limit])
	if best.has("meet_vel"):
		var mb: Basis = best.meet_basis
		var mv: Vector3 = best.meet_vel
		var me := _deg(mb.z, mv - mb.y * mv.dot(mb.y))
		if either(arch):
			me = minf(me, 180.0 - me)
		_check(me <= limit, view, "meet", "%s: edge %.0f deg off its motion at %.1f m/s where it meets the threat (limit %.0f)" % [label, me, mv.length(), limit])


## Keeps the live frame at which the tip is farthest toward the threat.
func _meet(best: Dictionary, reach: float, v: Vector3, item: Node3D) -> void:
	if reach > float(best.get("meet_reach", -1e9)):
		best.meet_reach = reach
		best.meet_vel = v
		best.meet_basis = item.global_transform.basis.orthonormalized()


# ---------- third person ----------

func _tick(actor: RigActor, n: int) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))


func _fist(actor: RigActor, hand: StringName) -> Vector3:
	return (actor.rig.bones[hand] as Node3D).global_transform * Vector3(0.0, -VoxelRig.FIST_DROP * S, 0.0)


## Where the string lies in the drawing hand: in the crook of the two hooked fingers (HandMesh.STRING_AT), 6 cm out from the
## middle of a closed fist. (It was judged at the fist's middle, which a string never reaches: a hand that draws is not closed
## on it. Picture: docs/prod/weapons/frames/s4_string_hand.jpg.)
func _string_hook(actor: RigActor) -> Vector3:
	var size := float((actor.rig.desc.get("physique", {}) as Dictionary).get("hand", RigPhysique.HAND)) / RigPhysique.HAND
	return (actor.rig.bones[&"hand_r"] as Node3D).global_transform * HandMesh.string_at(true, size)


func _string(view: String, name: String, nock: Vector3, hook: Vector3) -> void:
	var gap := nock.distance_to(hook) * 100.0
	_check(gap <= GRIP_CM, view, "grip", "%s drawn: the string %.1f cm from the crook of the drawing fingers (limit %.0f)" % [name, gap, GRIP_CM])


func _fault_3p(what: String, fault: Callable) -> void:
	_fault(what, fault)


func _third_person(stage: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(StringName(_kit)))
	actor.standalone = false
	var fwd := Vector3(0, 0, 1)
	for s: Array in [[&"weapon_r", VoxelGear.GRIP_FRAME], [&"weapon_l", VoxelGear.GRIP_FRAME], [&"shield_l", VoxelGear.FOREARM_FRAME]]:
		_check((actor.rig.sockets[s[0]] as Node3D).basis.is_equal_approx(s[1]), "3p", "frame", "socket %s has its written frame" % s[0])
	for e: Array in _kits():
		var what: String = e[0]
		var arch := GearHolds.archetype(what)
		var shield: String = e[1]
		var name := shield if shield != "" else what
		var held := _arm(actor, what, shield)
		var item: Node3D = held[0]
		var sh: Node3D = held[1]
		_check((sh if sh != null else item).basis.is_equal_approx(Basis.IDENTITY), "3p", "frame", "%s has no rotation of its own" % name)
		for pose: String in ["idle", "walk", "guard"]:
			actor.anim.speed = 1.6 if pose == "walk" else 0.0
			actor.fsm.set_block(pose == "guard" and arch != "recurve_bow")
			_tick(actor, 60)
			var label := "%s %s" % [name, pose]
			_poses_3p(actor, label, arch, item, sh, fwd, pose)
		actor.fsm.set_block(false)
		actor.anim.speed = 0.0
		if arch == "recurve_bow":
			actor.anim.bow_draw_weight = 1.0
			item.call(&"set_draw_amount", 1.0)
			_tick(actor, 60)
			_grip("3p", "%s drawn, bow hand" % name, item, _fist(actor, &"hand_l"))
			_bow("3p", name, item, fwd, (actor.rig.bones[&"head"] as Node3D).global_position)
			var nock := (item.get(&"nock") as Node3D).global_position
			_string("3p", name, nock, _string_hook(actor))
			_fault_3p("string through the closed fist", func() -> void: _string("3p", name, nock, _string_hook(actor) + (_fist(actor, &"hand_r") - _string_hook(actor)) * 1.0))
			actor.anim.bow_draw_weight = 0.0
			continue
		for heavy: bool in [false, true]:
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				_tick(actor, 60)
				actor.vitals.stamina = actor.vitals.max_stamina
				actor.fsm.begin_attack(dir, heavy, false)
				var label := "%s %s %s" % [name, "heavy" if heavy else "light", dir]
				var tip := item.get_node("Tip") as Node3D
				var was := tip.global_position
				var best := {}
				var low := 1e9
				var cross := false
				var upright := 1.0
				for i in 240:
					_tick(actor, 1)
					var now := tip.global_position
					var v := (now - was) / DT
					was = now
					if actor.fsm.state == ActionFSM.State.ACTIVE and (not best.has("vel") or v.length() > (best.vel as Vector3).length()):
						best.merge({vel = v, basis = item.global_transform.basis.orthonormalized(), fwd = fwd}, true)
					if actor.fsm.state == ActionFSM.State.ACTIVE:
						best.last = item.global_transform.basis.orthonormalized()
						_meet(best, (tip.global_position - actor.global_position).dot(fwd), v, item)
					if i % 4 == 0:
						low = minf(low, _low(item))
					cross = cross or (sh != null and _crosses(item, sh))      # every tick: a cut is over the board's edge in two
					if sh != null:
						upright = minf(upright, sh.global_basis.y.normalized().y)
					if actor.fsm.state == ActionFSM.State.IDLE:
						break
				_judge_swing("3p", label, what, dir, best)
				# The ground rule (the lead, 12-17): a light blow ends above the ground; a heavy two-handed blow may be
				# carried down until the tip touches, 0 to 3 cm into it, and no further.
				var floor_cm := -3.0 if heavy and arch in TWO_HANDED else -2.0
				_check(low * 100.0 > floor_cm, "3p", "ground", "%s: lowest point %.0f cm (limit %.0f)" % [label, low * 100.0, floor_cm])
				if sh != null:
					_check(not cross, "3p", "cross", "%s: weapon clear of the shield" % label)
					if sh.get_meta(&"gear_mount", &"") != &"weapon_l":        # (a buckler turns in the fist)
						_check(upright > UPRIGHT, "3p", "upright", "%s: the board at its most aslant %.2f (%.2f)" % [label, upright, UPRIGHT])
	actor.queue_free()


func _poses_3p(actor: RigActor, label: String, arch: String, item: Node3D, sh: Node3D, fwd: Vector3, pose: String) -> void:
	_grip("3p", label + (", bow hand" if arch == "recurve_bow" else ""), item, _fist(actor, &"hand_l" if arch == "recurve_bow" else &"hand_r"))
	var side := "l" if arch == "recurve_bow" else "r"
	var bend := _deg(-(actor.rig.bones[StringName("lower_arm_" + side)] as Node3D).global_basis.y, -(actor.rig.bones[StringName("hand_" + side)] as Node3D).global_basis.y)
	_check(bend <= WRIST_DEG, "3p", "wrist", "%s: hand bent %.0f deg from the forearm (limit %.0f)" % [label, bend, WRIST_DEG])
	var gl := item.get_node_or_null("GripL") as Node3D
	if gl != null and int(item.get_meta(&"hands", 1)) >= 2 and arch != "spell_staff":
		_grip("3p", label + ", forward hand", item, _fist(actor, &"hand_l"), gl.position.y)
	if arch == "spell_staff":
		_check(item.global_transform.basis.orthonormalized().y.y > 0.6, "3p", "staff", "%s: head up %.2f (0.6)" % [label, item.global_transform.basis.orthonormalized().y.y])
	_check(_low(item) > -0.02, "3p", "ground", "%s: lowest point %.0f cm" % [label, _low(item) * 100.0])
	if sh == null:
		return
	if sh.get_meta(&"gear_mount", &"") == &"weapon_l":
		_grip("3p", label + ", shield hand", sh, _fist(actor, &"hand_l"))
	_shield_face("3p", label, sh, fwd, pose == "guard")
	_check(_low(sh) > 0.05, "3p", "ground", "%s: shield's lowest point %.0f cm" % [label, _low(sh) * 100.0])
	_check(not _crosses(item, sh), "3p", "cross", "%s: weapon clear of the shield" % label)


func _bow(view: String, name: String, bow: Node3D, fwd: Vector3, eye: Vector3) -> void:
	var nock := (bow.get(&"nock") as Node3D).global_position
	var line := bow.global_position - nock
	_check(_deg(line, fwd) <= AIM_DEG, view, "draw", "%s drawn: arrow %.0f deg off the aim line (limit %.0f)" % [name, _deg(line, fwd), AIM_DEG])
	_check(_deg(bow.global_transform.basis.z, fwd) <= 25.0, view, "draw", "%s drawn: stave square to the shot, %.0f deg off (limit 25)" % [name, _deg(bow.global_transform.basis.z, fwd)])
	_check((nock - eye).dot(fwd) < (bow.global_position - eye).dot(fwd), view, "draw", "%s drawn: the string is on the archer's side" % name)


# ---------- first person ----------

func _first_person(stage: Node3D) -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	stage.add_child(cam)
	cam.make_current()
	var mat := StandardMaterial3D.new()
	var desc := GearLayers.hero_desc(StringName(_kit))
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3(0, 0, 40), 0.0, mat, mat, desc)
	actor.standalone = false
	var fwd := Vector3(0, 0, -1)
	for e: Array in _kits():
		var what: String = e[0]
		var arch := GearHolds.archetype(what)
		var shield: String = e[1]
		var name := shield if shield != "" else what
		_arm(actor, what, shield)
		var vm := ViewModel.new(actor, actor.rig.desc, null, null)
		stage.add_child(vm)
		vm.attach_to_camera(cam, true)
		var item := GearHolds.make(what)
		vm.set_weapon(item, item.get_meta(&"family", &"blade"))
		var sh: Node3D = WeaponKit.make_shield(shield) if shield != "" else null
		vm.set_shield(sh)
		await process_frame
		_check((sh if sh != null else item).basis.is_equal_approx(Basis.IDENTITY), "1p", "frame", "%s has no rotation of its own" % name)
		for pose: String in ["idle", "guard"]:
			if pose == "guard" and arch == "recurve_bow":
				continue
			actor.fsm.set_block(pose == "guard")
			_tick_vm(actor, vm, 90)
			var label := "%s %s" % [name, pose]
			_grip("1p", label, item, _vm_fist(vm, arch == "recurve_bow"), _held_at(item, arch))
			if arch == "spell_staff":
				_check(item.global_transform.basis.orthonormalized().y.y > 0.6, "1p", "staff", "%s: head up %.2f (0.6)" % [label, item.global_transform.basis.orthonormalized().y.y])
			if sh != null:
				_shield_face("1p", label, sh, fwd, pose == "guard")
				_check(not _crosses(item, sh), "1p", "cross", "%s: weapon clear of the shield" % label)
		actor.fsm.set_block(false)
		if arch == "recurve_bow":
			item.call(&"set_draw_amount", 1.0)
			_tick_vm(actor, vm, 90)
			_grip("1p", "%s drawn" % name, item, _vm_fist(vm, true))
			_bow("1p", name, item, fwd, cam.global_position)
		else:
			for heavy: bool in [false, true]:
				for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
					_tick_vm(actor, vm, 90)
					actor.vitals.stamina = actor.vitals.max_stamina
					actor.fsm.begin_attack(dir, heavy, false)
					var tip := item.get_node("Tip") as Node3D
					var was := tip.global_position
					var best := {}
					for i in 240:
						_tick_vm(actor, vm, 1)
						var v := (tip.global_position - was) / DT
						was = tip.global_position
						if actor.fsm.state == ActionFSM.State.ACTIVE and (not best.has("vel") or v.length() > (best.vel as Vector3).length()):
							best.merge({vel = v, basis = item.global_transform.basis.orthonormalized(), fwd = fwd}, true)
						if actor.fsm.state == ActionFSM.State.ACTIVE:
							best.last = item.global_transform.basis.orthonormalized()
							_meet(best, (tip.global_position - actor.global_position).dot(fwd), v, item)
						if actor.fsm.state == ActionFSM.State.IDLE:
							break
					_judge_swing("1p", "%s %s %s" % [name, "heavy" if heavy else "light", dir], what, dir, best)
		vm.queue_free()
		await process_frame


func _tick_vm(actor: RigActor, vm: ViewModel, n: int) -> void:
	for i in n:
		_tick(actor, 1)
		vm.update_pose(DT)


## Where on the item the first-person fist belongs (m from the pivot): a long haft is carried at its forward hold, with the
## hand further up towards the head. Never on the head itself.
func _held_at(item: Node3D, arch: String) -> float:
	var gl := item.get_node_or_null("GripL") as Node3D
	var two: bool = int(item.get_meta(&"hands", 1)) >= 2 and gl != null and arch != "spell_staff" and arch != "recurve_bow"
	var at: float = (gl.position.y if two else 0.0) + ViewStances.choke(item)
	_check(at < (item.get_node("Tip") as Node3D).position.y * 0.75, "1p", "grip", "%s: the fist is on the haft, clear of the head" % arch)
	return at


## The first-person fist: the hand's box under the wrist joint, as the body has it.
func _vm_fist(vm: ViewModel, left: bool) -> Vector3:
	return (vm.arm_l if left else vm.arm_r).global_transform * Vector3(0.0, -VoxelRig.FIST_DROP * S, 0.0)
