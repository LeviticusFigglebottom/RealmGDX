extends SceneTree
## What is on the string points where it flies. The hero shoots in the living valley, seen from behind him, and in every tick from
## the moment the arrow lies on the string to the loose the DRAWN arrow (its nock and its head, from the mesh node) is
## measured against the way the shot would leave; at the loose against the velocity it did leave with. The owner's finding on the
## published build 34a68b2fa: "a drawn bow was held horizontal to the character instead of where they were aiming".
##   AS1  standing: level, as high and as low as the lens goes
##   AS2  walking ahead, to either side and back; crouched
##   AS3  the lens swung round by 150 degrees while he holds it drawn: on the mark again within TURN_S, and the arrow is never
##        further off than the lens has turned in that time
##   AS4  from the saddle, to every side a bow can be brought round to
##   AS5  the limbs stand upright across it, the eyes are on the mark
##   AS6  a crossbow's tiller the same; a foe's archer the same, against the arrow he looses
##   ASP  planted: the pose of the published build (RigAim off) is far off with the lens up
##   godot --headless --path game --script res://scenes/valley/tests/test_shot_as_drawn.gd

const OFF := 3.0              # degrees
const TURN_S := 0.45
const RAISED := 8              # ticks to the shoulder; the earliest shot leaves in the twelfth

var lv: LivingValley
var a: RigActor
var yaw := 0.0
var pitch := 0.0
var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _go(n: int) -> void:
	for i in n:
		_hold()
		await physics_frame


func _hold() -> void:
	lv.player_ctrl.cam_yaw = yaw
	lv.player_ctrl.cam_pitch = pitch
	a.vitals.reset()


static func _drawn(w: Node3D) -> Vector3:
	var arrow: Variant = w.get(&"arrow_node")
	if arrow is Node3D:
		return (arrow as Node3D).global_basis.z.normalized() if (arrow as Node3D).visible else Vector3.ZERO
	return w.global_basis.y.normalized()                 # a crossbow's tiller


func _weapon() -> Node3D:
	return lv.get(&"_equipped_world_weapon") as Node3D


## One shot: {most: the worst tick of the draw, loose: at the loose, cant, eyes, ticks}. `mid` is called half a second in.
func _shoot(hold_ticks: int, mid := Callable()) -> Dictionary:
	var r := {most = 0.0, loose = -1.0, cant = 0.0, eyes = 0.0, ticks = 0, back = -1}
	lv.set(&"last_projectile_fired", {})
	a.command(&"attack_press", {"dir": &"auto"})
	var last := Vector3.ZERO
	var swung := false
	var way_was := Vector3.ZERO
	var bolt := GearHolds.model(_weapon()) == "crossbow"      # its bolt lies on it while it is carried too: measured once it can be shouldered
	for i in hold_ticks + 60:
		_hold()
		if mid.is_valid() and i == 45:
			mid.call()
			swung = true
		if i == hold_ticks:
			a.command(&"attack_release", {})
		await physics_frame
		var fired: Dictionary = lv.get(&"last_projectile_fired")
		if fired.has("projectile") or fired.has("speed_mps"):
			var v: Vector3 = fired.get("velocity", Vector3.ZERO)
			if v == Vector3.ZERO and is_instance_valid(fired.get("projectile")):
				v = (fired["projectile"] as RangedArrowProjectile).velocity
			if v != Vector3.ZERO and last != Vector3.ZERO:
				r.loose = rad_to_deg(last.angle_to(v))
			break
		var d := _drawn(_weapon())
		var way := (lv.call(&"_hero_shot_way") as Vector3).normalized()
		var before := way_was if way_was != Vector3.ZERO else way
		way_was = way
		if d == Vector3.ZERO or a.fsm.state != ActionFSM.State.WINDUP or a.anim.bow_draw_weight <= 0.0 or (bolt and i < RAISED):
			continue
		last = d
		var off := rad_to_deg(minf(d.angle_to(way), d.angle_to(before)))      # (the body was posed on the way of the tick before)
		if swung:
			if off <= OFF and int(r.back) < 0:
				r.back = i - 45
			elif off > OFF:
				r.back = -1
			continue
		r.most = maxf(float(r.most), off)
		r.ticks = int(r.ticks) + 1
		if a.anim.bow_draw_weight > 0.9:
			var up := _weapon().global_basis.y.normalized()
			var side := way.cross(Vector3.UP).normalized()
			r.cant = maxf(float(r.cant), rad_to_deg(asin(clampf(absf(up.dot(side)), 0.0, 1.0))))
			var eyes := (a.rig.bones[&"head"] as Node3D).global_basis.orthonormalized() * a.rig.bind_front(&"head")
			r.eyes = maxf(float(r.eyes), rad_to_deg(eyes.angle_to(way)))
	await _go(50)
	return r


func _row(id: String, what: String, r: Dictionary) -> void:
	_ok(id, int(r.ticks) > 10 and float(r.most) <= OFF and float(r.loose) >= 0.0 and float(r.loose) <= OFF,
		"%s: the arrow is at most %.1f degrees off its way in %d ticks of the draw, %.1f at the loose" % [what, r.most, r.ticks, r.loose])


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("shot_as_drawn")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	a = lv.player_actor
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
	lv.action_select_weapon_slot(1)
	lv.player_ctrl.set_view(&"tp")
	await _open()
	for p: Array in [["level", 0.0], ["as high as the lens goes", PlayerController.TP_PITCH_MAX], ["down", -0.52], ["as low as the lens goes", PlayerController.TP_PITCH_MIN]]:
		pitch = float(p[1])
		await _go(20)
		var r := await _shoot(70)
		_row("AS1", "standing, %s" % p[0], r)
		if String(p[0]) != "as low as the lens goes":
			_ok("AS5", float(r.cant) <= 25.0 and float(r.eyes) <= 14.0, "standing, %s: the limbs lean %.0f degrees, his eyes are %.0f off the mark" % [p[0], r.cant, r.eyes])
	pitch = 0.0
	for w: Array in [["ahead", &"move_forward"], ["to his left", &"move_left"], ["to his right", &"move_right"], ["back", &"move_back"]]:
		Input.action_press(w[1])
		await _go(20)
		var r := await _shoot(50)
		Input.action_release(w[1])
		_row("AS2", "walking %s" % w[0], r)
	a.command(&"crouch", {"on": true})
	await _go(20)
	_row("AS2", "crouched", await _shoot(60))
	a.command(&"crouch", {"on": false})
	for by: float in [150.0, -150.0]:
		var t := await _shoot(110, func() -> void: yaw += deg_to_rad(by))
		_ok("AS3", int(t.back) >= 0 and float(t.back) / 60.0 <= TURN_S and float(t.loose) >= 0.0 and float(t.loose) <= OFF,
			"the lens swung %.0f degrees: on the mark again after %.2f s, %.1f off at the loose" % [by, float(t.back) / 60.0, t.loose])
	pitch = PlayerController.TP_PITCH_MAX
	await _go(20)
	RigAim.off = true
	var old := await _shoot(70)
	RigAim.off = false
	_ok("ASP", float(old.most) > 8.0, "as it was, the lens up: %.1f degrees off" % old.most)
	pitch = 0.0
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.crossbow", "steel")
	await _go(30)
	for p2: float in [0.0, PlayerController.TP_PITCH_MAX, -0.52]:
		pitch = p2
		await _go(20)
		_row("AS6", "a crossbow, the lens %.0f degrees up" % rad_to_deg(p2), await _shoot(70))
		await _go(330)                                 # wound again
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
	pitch = 0.0
	await _saddle()
	await _foe()
	print("SHOT AS DRAWN: %d of %d" % [checks - fails, checks])
	quit(mini(fails, 100))


func _saddle() -> void:
	var vm := ValleyMounts.of(lv)
	vm.grant_horse(0, "bramble", "earned")
	vm.saddle_horse(0)
	var hb := vm.body(0)
	var vs := lv.find_child(ValleySaddle.NODE_NAME, true, false) as ValleySaddle
	vs.owned[0] = ["war_saddle"]
	vs.fit(0, "war_saddle")
	await _go(60)
	hb.place(a.global_position + Vector3(1.5, 0.1, 0.0), yaw)
	await _go(20)
	var got := vm.mount(0)
	await _go(150)
	_ok("AS4", a.saddle != null and vs.can_fight(0), "he sits in the war saddle %s" % got)
	if a.saddle == null:
		return
	var arc := a.saddle.arc()
	for off: float in [0.0, arc.x, arc.x * 0.5, arc.y * 0.5, arc.y]:
		for up: float in [0.0, 0.5]:
			yaw = hb.heading + PI + off
			pitch = up
			await _go(20)
			_row("AS4", "from the saddle, %.0f degrees to her %s, %.0f up" % [rad_to_deg(absf(off)), "left" if off > 0.0 else "right", rad_to_deg(up)], await _shoot(70))


## The camp's marksman, from the moment his arrow lies on the string to its flight.
func _foe() -> void:
	var vm := ValleyMounts.of(lv)
	if vm.is_mounted(0):
		vm.dismount(0, true)
	var enc := lv.combat_encounters
	var f: Dictionary = (enc.get(&"_targets_by_id") as Dictionary)["bandit_marksman"]
	var pos: Vector3 = f["pos"]
	var at := pos + Vector3(0.0, 0.0, 15.0)
	at.y = lv.world.ground_y_at(at.x, at.z)
	lv.world.teleport_player(a, at + Vector3.UP * 0.1)
	for o: Dictionary in enc.get(&"_fighters") as Array:
		if String(o["kind"]) == "bandit" and not is_same(o, f):
			o["alive"] = false
	var actor := f["actor"] as EncounterActor
	var most := 0.0
	var loose := -1.0
	var ticks := 0
	var last := Vector3.ZERO
	var had := (enc.get(&"_enemy_arrows") as Array).size()
	for i in 1500:
		a.vitals.reset()
		f["aggro"] = true
		await physics_frame
		var arrows: Array = enc.get(&"_enemy_arrows")
		if arrows.size() > had and last != Vector3.ZERO:
			loose = rad_to_deg(last.angle_to((arrows[-1]["node"] as RangedArrowProjectile).velocity))
			break
		if actor.fsm.state == ActionFSM.State.WINDUP and actor.anim.bow_draw_weight >= 0.12 and actor.weapon != null:
			last = _drawn(actor.weapon)
			if last != Vector3.ZERO and actor.shot_dir != Vector3.ZERO:
				ticks += 1
				most = maxf(most, rad_to_deg(last.angle_to(actor.shot_dir)))
	_ok("AS6", ticks > 10 and most <= OFF and loose >= 0.0 and loose <= OFF, "the camp's marksman: at most %.1f degrees off in %d ticks, %.1f at the loose" % [most, ticks, loose])


## Open, level ground.
func _open() -> void:
	var from := a.global_position
	var best := INF
	var at := from
	for i in 60:
		var p := from + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (4.0 + i * 0.6)
		p.y = lv.world.ground_y_at(p.x, p.z)
		var bad := 0.0
		for k in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0)
			bad += absf(lv.world.ground_y_at(p.x + d.x * 5.0, p.z + d.z * 5.0) - p.y)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.UP * 1.2 + d * 7.0, 1, [a.get_rid()])
			bad += 0.0 if a.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1.5
		if bad < best:
			best = bad
			at = p
	lv.world.teleport_player(a, at + Vector3.UP * 0.05)
	yaw = a.rotation.y + PI
	await _go(60)
