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
##   AS8  a spell and a throw have no arrow: when they leave, the hand that sends them is before him within SENT_OFF
##        of the shot's own plane, his eyes on the mark; standing, up, down, walking, crouched
##   AS9  the same from the saddle. A javelin besides lies along the way it goes, held back (within SHAFT_OFF), on foot and astride
##   AS10 held back for a level throw he does not bend away from the mark (within LEAN); planted: he does
##   AS7  at every full draw above: shoulder, elbow, hand and arrow in one line as an archer has them. The forearm against the
##        arrow from above and from the side, and the elbow behind the shoulder
##   ASQ  planted: the elbow thrown forward (the pose of the first repair) fails AS7
##   ASR  planted: the crossbow turned by its grip instead of its groove is far off
##   ASP  planted: the pose of the published build (RigAim off) is far off with the lens up
##   godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_shot_as_drawn.gd
## (a tick a frame, as the others here: on a machine under load several ticks fell into one frame, the lens went in leaps, and now one
## row was red and now another)

const OFF := 3.0              # degrees
const TURN_S := 0.45
const CATCH_UP := 6            # ticks: when somebody walks through the crosshair the mark itself leaps, from far off to two steps
                               # away; his arms are given a tenth of a second to follow it. The loose is never let off.
const SENT_OFF := 25.0          # degrees beside the shot: it leaves the right hand, and he is two hands broad
const ARM_ABOVE := 13.0        # degrees the forearm may stand off the arrow, seen from above
const ARM_SIDE := Vector2(-10.0, 18.0)       # and from the side: the elbow a little under the arrow .. a hand over it
const RAISED := 8              # ticks to the shoulder; the earliest shot leaves in the twelfth

var lv: LivingValley
var a: RigActor
var yaw := 0.0
var pitch := 0.0
var fails := 0
var checks := 0
var want := ""                 # only=foot|crossbow|cast|saddle|saddle_sent|foe: a part of it, for whoever works on it


const SHAFT_OFF := 6.0
const LEAN := 16.0
const SENT := [["a spell", "spell_staff", "masterwork_gilt"], ["a javelin", "wpn.thrown.javelin", "steel"], ["a knife", "wpn.thrown.knife", "steel"]]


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
	var from := w.get_node(^"Base") as Node3D              # a crossbow's groove
	return ((w.get_node(^"Tip") as Node3D).global_position - from.global_position).normalized()


func _weapon() -> Node3D:
	return lv.get(&"_equipped_world_weapon") as Node3D


## The arm on the string, at full draw: {above, side: degrees of the forearm off the arrow; fore: metres the elbow is forward
## of its shoulder along the arrow}.
func _string_arm(r: Dictionary, line: Vector3) -> void:
	var nock := (_weapon().get(&"nock") as Node3D).global_position
	var elbow := (a.rig.bones[&"lower_arm_r"] as Node3D).global_position
	var shoulder := (a.rig.bones[&"upper_arm_r"] as Node3D).global_position
	var fore := (nock - elbow).normalized()
	var flat := Vector3(line.x, 0.0, line.z).normalized()
	r.above = maxf(float(r.get("above", 0.0)), rad_to_deg(absf(Vector2(fore.x, fore.z).angle_to(Vector2(line.x, line.z)))))
	var side := rad_to_deg(asin(clampf(line.y, -1.0, 1.0)) - asin(clampf(fore.y, -1.0, 1.0)))      # + the elbow over the arrow's line
	r.down = maxf(float(r.get("down", 0.0)), -rad_to_deg(asin(clampf(line.y, -1.0, 1.0))))      # (nearly at his feet the elbow stays under the ear)
	r.low = minf(float(r.get("low", INF)), side)
	r.high = maxf(float(r.get("high", -INF)), side)
	r.fore = maxf(float(r.get("fore", -INF)), (elbow - shoulder).dot(flat))


static func _arm_ok(r: Dictionary) -> bool:
	return r.has("above") and float(r.above) <= ARM_ABOVE and float(r.low) >= ARM_SIDE.x - maxf(0.0, float(r.get("down", 0.0)) - 30.0) and float(r.high) <= ARM_SIDE.y and (float(r.fore) <= 0.0 or float(r.down) > 45.0)      # (at his own feet the arm comes down from over the shoulder)


static func _arm_say(r: Dictionary) -> String:
	return "no full draw" if not r.has("above") else "the forearm is %.0f degrees off the arrow from above, %.0f to %.0f from the side, the elbow %.0f cm behind its shoulder" % [r.above, r.low, r.high, float(r.fore) * -100.0]


## What the shot is reckoned from now, seen from his feet: where it leaves him, what lies under the crosshair, the lens.
func _mark() -> String:
	var o := a.global_position
	var s: Dictionary = lv.call(&"_solve_shot", 50.0, RangedArrowProjectile.GRAVITY)
	var ray: Dictionary = lv.call(&"_player_aim_ray")
	var ap := AimSolver.aim_point(a.get_world_3d().direct_space_state, ray["origin"], ray["forward"], lv.call(&"_player_shot_exclude"), o + Vector3(0.0, 1.2, 0.0))
	var on: Variant = ap["collider"]
	return "hand %.2v mark %.2v (%.2f m off, on %s) lens %.2v body %s" % [(s["muzzle"] as Vector3) - o, (s["aim_point"] as Vector3) - o, Vector2(s["aim_point"].x - o.x, s["aim_point"].z - o.z).length(),
		(on as Node).get_path() if on is Node else "nothing", (ray["origin"] as Vector3) - o, s["on_body"]]


## One shot: {most: the worst tick of the draw, loose: at the loose, cant, eyes, ticks}. `mid` is called half a second in.
var counts_from := 0            # ticks: what the arrow turns before is his own turn (_round)
func _shoot(hold_ticks: int, mid := Callable()) -> Dictionary:
	var r := {most = 0.0, loose = -1.0, cant = 0.0, eyes = 0.0, ticks = 0, back = -1}
	lv.set(&"last_projectile_fired", {})
	a.command(&"attack_press", {"dir": &"auto"})
	var last := Vector3.ZERO
	var swung := false
	var way_was := Vector3.ZERO
	var mark_now := ""
	var leapt := 0
	var bolt := GearHolds.model(_weapon()) == "crossbow"      # its bolt lies on it while it is carried too: measured once it can be shouldered
	for i in hold_ticks + 60:
		_hold()
		if mid.is_valid() and i == 45:
			mid.call()
			swung = true
		if i == hold_ticks:
			a.command(&"attack_release", {})
		await physics_frame
		if i >= hold_ticks and not r.has("why"):
			r.why = "state %d swing %d charging %s" % [a.fsm.state, a.fsm.swing_id, a.fsm.charging]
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
		var mark_was := mark_now
		mark_now = _mark()
		way_was = way
		if d == Vector3.ZERO or a.fsm.state != ActionFSM.State.WINDUP or a.anim.bow_draw_weight <= 0.0 or (bolt and i < RAISED):
			continue
		if last != Vector3.ZERO and i >= counts_from and a.anim.bow_draw_weight > 0.98:      # (the lens stands still in these rows: whatever the arrow turns is the mark's leap)
			r.step = maxf(float(r.get("step", 0.0)), rad_to_deg(last.angle_to(d)))
			r.leap = maxf(float(r.get("leap", 0.0)), rad_to_deg(before.angle_to(way)))
		last = d
		var off := rad_to_deg(minf(d.angle_to(way), d.angle_to(before)))      # (the body was posed on the way of the tick before)
		if swung:
			if off <= OFF and int(r.back) < 0:
				r.back = i - 45
			elif off > OFF:
				r.back = -1
			continue
		if way.angle_to(before) > deg_to_rad(OFF):
			leapt = CATCH_UP
			r.why_leapt = String(r.get("why_leapt", "")) + " | tick %d by %.1f: %s -> %s" % [i, rad_to_deg(way.angle_to(before)), mark_was, mark_now]
		leapt -= 1
		if leapt < 0:
			if off > float(r.most):
				r.most = off
				r.at = "tick %d, draw %.2f, %s" % [i, a.anim.bow_draw_weight, mark_now]
		else:
			r.leaps = int(r.get("leaps", 0)) + 1
		r.ticks = int(r.ticks) + 1
		if a.anim.bow_draw_weight > 0.98 and not bolt:
			_string_arm(r, d)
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
		"%s: the arrow is at most %.1f degrees off its way in %d ticks of the draw (%d after a leap of the mark let off), %.1f at the loose" % [what, r.most, r.ticks, int(r.get("leaps", 0)), r.loose])
	if float(r.most) > OFF:
		print("  [FAIL] %s why: worst at %s; leaps%s" % [id, r.get("at"), r.get("why_leapt", " none")])
	if float(r.loose) < 0.0:
		print("       nothing flew: %s" % r.get("why"))


func _bow_row(id: String, what: String, r: Dictionary) -> void:
	_row(id, what, r)
	_ok("AS7", _arm_ok(r), "%s: %s" % [what, _arm_say(r)])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("only="):
			want = s.trim_prefix("only=")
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
	if want == "" or want == "foot":
		await _on_foot()
	if want == "" or want == "crossbow":
		await _crossbow()
	pitch = 0.0
	if want == "" or want == "cast":
		await _casts()
		lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
		await _go(40)
	if want == "" or want.begins_with("saddle"):
		await _saddle()
	if want == "" or want == "foe":
		await _foe()
	print("SHOT AS DRAWN: %d of %d" % [checks - fails, checks])
	quit(mini(fails, 100))


func _on_foot() -> void:
	for p: Array in [["level", 0.0], ["as high as the lens goes", PlayerController.TP_PITCH_MAX], ["down", -0.52], ["as low as the lens goes", PlayerController.TP_PITCH_MIN]]:
		pitch = float(p[1])
		await _go(20)
		var r := await _shoot(70)
		_bow_row("AS1", "standing, %s" % p[0], r)
		if String(p[0]) != "as low as the lens goes":
			_ok("AS5", float(r.cant) <= 25.0 and float(r.eyes) <= 14.0, "standing, %s: the limbs lean %.0f degrees, his eyes are %.0f off the mark" % [p[0], r.cant, r.eyes])
	pitch = 0.0
	for w: Array in [["ahead", &"move_forward"], ["to his left", &"move_left"], ["to his right", &"move_right"], ["back", &"move_back"]]:
		await _lane(Vector3({&"move_left": -1.0, &"move_right": 1.0}.get(w[1], 0.0), 0.0, {&"move_forward": -1.0, &"move_back": 1.0}.get(w[1], 0.0)))
		Input.action_press(w[1])
		await _go(20)
		var r := await _shoot(66)
		Input.action_release(w[1])
		_bow_row("AS2", "walking %s" % w[0], r)
	await _trunks()
	a.command(&"crouch", {"on": true})
	await _go(20)
	_bow_row("AS2", "crouched", await _shoot(60))
	a.command(&"crouch", {"on": false})
	for by: float in [150.0, -150.0]:
		var t := await _shoot(110, func() -> void: yaw += deg_to_rad(by))
		_ok("AS3", int(t.back) >= 0 and float(t.back) / 60.0 <= TURN_S and float(t.loose) >= 0.0 and float(t.loose) <= OFF,
			"the lens swung %.0f degrees: on the mark again after %.2f s, %.1f off at the loose" % [by, float(t.back) / 60.0, t.loose])
	var rise := VoxelRig.STRING_RISE
	var blade := VoxelRig.STRING_BLADE
	VoxelRig.STRING_RISE = 1.2
	VoxelRig.STRING_BLADE = 0.0
	var out_there := await _shoot(70)
	VoxelRig.STRING_RISE = rise
	VoxelRig.STRING_BLADE = blade
	_ok("ASQ", out_there.has("above") and not _arm_ok(out_there), "the elbow as it was: %s" % _arm_say(out_there))
	pitch = PlayerController.TP_PITCH_MAX
	await _go(20)
	RigAim.off = true
	var old := await _shoot(70)
	RigAim.off = false
	_ok("ASP", float(old.most) > 8.0, "as it was, the lens up: %.1f degrees off" % old.most)


func _crossbow() -> void:
	pitch = 0.0
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.crossbow", "steel")
	await _go(30)
	for p2: float in [0.0, PlayerController.TP_PITCH_MAX, -0.52]:
		pitch = p2
		await _go(20)
		_row("AS6", "a crossbow, the lens %.0f degrees up" % rad_to_deg(p2), await _shoot(70))
		await _go(330)                                 # wound again
	pitch = 0.0
	await _go(20)
	RigAim.old_tiller = true
	var old := await _shoot(70)
	RigAim.old_tiller = false
	_ok("ASR", float(old.most) > 45.0 and float(old.loose) > 45.0, "a crossbow aimed by its grip, as f48713ff3 did: %.0f degrees off, %.0f at the loose" % [old.most, old.loose])
	await _go(330)
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
	await _go(30)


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
	if want == "saddle_sent":
		await _sent_astride(hb)
		return
	for off: float in [0.0, arc.x, arc.x * 0.5, arc.y * 0.5, arc.y * 0.97]:          # (at the very edge a step of hers takes it out of his reach)
		for up: float in [0.0, 0.5]:
			yaw = hb.heading + PI + off
			pitch = up
			await _go(20)
			_bow_row("AS4", "from the saddle, %.0f degrees to her %s, %.0f up" % [rad_to_deg(absf(off)), "left" if off > 0.0 else "right", rad_to_deg(up)], await _shoot(70))
	await _no_draw(hb, arc)
	await _sent_astride(hb)


func _sent_astride(hb: HorseBody) -> void:
	for arm: Array in SENT:
		lv.action_equip_weapon_in_slot(1, arm[1], arm[2])
		await _go(40)
		for way: Vector2 in [Vector2(0.0, 0.0), Vector2(0.0, 0.5), Vector2(0.6, 0.0), Vector2(-0.6, 0.0)]:
			yaw = hb.heading + PI + way.x
			pitch = way.y
			await _go(20)
			await _sent("AS9", "%s from the saddle, %.0f degrees to her left, %.0f up" % [arm[0], rad_to_deg(way.x), rad_to_deg(way.y)], arm)


## Behind her on the off side no bow comes round: he does not sit there with an arrow drawn across himself.
func _no_draw(hb: HorseBody, arc: Vector2) -> void:
	yaw = hb.heading + PI + arc.x - 0.9
	pitch = 0.0
	await _go(20)
	lv.set(&"last_projectile_fired", {})
	a.command(&"attack_press", {"dir": &"auto"})
	await _go(70)
	var most := float(_weapon().get(&"draw_amount"))
	a.command(&"attack_release", {})
	await _go(50)
	_ok("AS4", most < 0.05 and not (lv.get(&"last_projectile_fired") as Dictionary).has("projectile"), "where he cannot turn the bow he does not draw it (%.2f) and nothing flies" % most)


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


## How far his trunk is tipped back from upright, away from where he throws.
func _leans_back() -> float:
	var t := (a.rig.bones[&"torso"] as Node3D).global_position
	var neck := (a.rig.bones[&"head"] as Node3D).global_position
	var way: Vector3 = lv.call(&"_hero_shot_way")
	var up := neck - t
	return rad_to_deg(atan2(-up.dot(Vector3(way.x, 0.0, way.z).normalized()), up.y))


## A cast or a throw: the staff's head, or the hand that throws, stands out from the shoulders along the shot when it leaves.
func _sent(id: String, what: String, arm: Array) -> void:
	lv.action_equip_weapon_in_slot(1, arm[1], arm[2])       # (what was thrown lies out there)
	await _go(30)
	lv.set(&"last_projectile_fired", {})
	a.command(&"attack_press", {"dir": &"auto"})
	await _go(45)
	if String(arm[1]).ends_with("javelin"):
		var lies := rad_to_deg(_weapon().global_basis.y.angle_to(lv.call(&"_hero_shot_way")))
		_ok(id, lies <= SHAFT_OFF, "%s, held back: the shaft lies %.1f degrees off its way" % [what, lies])
	if pitch == 0.0 and String(arm[1]).contains("thrown") and a.saddle == null:
		var back := _leans_back()
		_ok("AS10", back <= LEAN, "%s, held back: his trunk leans %.0f degrees back from the mark" % [what, back])
		if what.ends_with("level"):
			RigAim.leans = true
			await _go(20)
			var was := _leans_back()
			RigAim.leans = false
			await _go(20)
			_ok("AS10", was > back + 4.0, "planted, bent for as a bow's shot: %.0f degrees back" % was)
	a.command(&"attack_release", {})
	var staff := String(arm[1]) == "spell_staff"
	var off := -1.0
	var up := 0.0
	var eyes := 0.0
	var hand := Vector3.ZERO        # from his shoulder (a staff: from between his shoulders) to what sends it, as it goes
	var looks := Vector3.ZERO
	for i in 60:
		_hold()
		await physics_frame
		var fired: Dictionary = lv.get(&"last_projectile_fired")
		# (measured in the tick it goes; a slow frame notices it a tick or two later)
		if hand == Vector3.ZERO and (fired.has("velocity") or a.fsm.state == ActionFSM.State.ACTIVE and a.anim.let_go()):
			var tip := _weapon().get_node_or_null(^"Tip") as Node3D if staff else null
			var right := (a.rig.bones[&"upper_arm_r"] as Node3D).global_position
			var from := right.lerp((a.rig.bones[&"upper_arm_l"] as Node3D).global_position, 0.5) if staff else right
			hand = ((tip.global_position if tip != null else (a.rig.bones[&"hand_r"] as Node3D).global_position) - from).normalized()
			looks = (a.rig.bones[&"head"] as Node3D).global_basis.orthonormalized() * a.rig.bind_front(&"head")
		if not fired.has("velocity"):
			continue
		var v: Vector3 = (fired["velocity"] as Vector3).normalized()
		# (off the upright plane the shot flies in: the angle of the two seen from above grows without end as both rise)
		var flat := Vector3(v.x, 0.0, v.z).normalized()
		off = rad_to_deg(absf(asin(clampf(hand.dot(flat.cross(Vector3.UP)), -1.0, 1.0))))
		off = off if hand.dot(flat) > 0.0 else 180.0 - off
		up = rad_to_deg(asin(hand.y) - asin(v.y))
		eyes = rad_to_deg(looks.angle_to(v))
		break
	await _go(60)
	var good := off >= 0.0 and off <= SENT_OFF and eyes <= 14.0
	_ok(id, good, "%s: it leaves from %.0f degrees beside the shot, %.0f over it, his eyes %.0f off" % [what, off, up, eyes])


func _casts() -> void:
	for arm: Array in SENT:
		lv.action_equip_weapon_in_slot(1, arm[1], arm[2])
		pitch = 0.0
		await _go(40)
		for p: Array in [["level", 0.0], ["up", PlayerController.TP_PITCH_MAX], ["down", -0.25]]:          # (steeper it is a touch of the staff on the ground before him, no bolt)
			pitch = float(p[1])
			await _go(20)
			await _sent("AS8", "%s, %s" % [arm[0], p[0]], arm)
		pitch = 0.0
		for w: Array in [["walking to his left", &"move_left"], ["walking back", &"move_back"]]:
			Input.action_press(w[1])
			await _go(20)
			await _sent("AS8", "%s, %s" % [arm[0], w[0]], arm)
			Input.action_release(w[1])
			await _go(20)
		a.command(&"crouch", {"on": true})
		await _go(20)
		await _sent("AS8", "%s, crouched" % arm[0], arm)
		a.command(&"crouch", {"on": false})
		await _go(20)


## Open, level ground outside the town, where nobody walks through the crosshair (they do in the market, and the mark leaps).
## Past three trunks at full draw, the lens held still: as an edge crosses the crosshair the mark leaps by degrees, and the bow is
## swung over to it, not thrown. Let go at any moment of it, the arrow leaves along the string.
const TRUNK_STEP := 1.6                # degrees a frame: a degree of the swing, and the walk
func _trunks() -> void:
	await _lane(Vector3.RIGHT)
	var home := a.global_position
	var stood: Array[Node] = []
	var b := Basis(Vector3.UP, yaw)
	for k in 3:
		var trunk := StaticBody3D.new()
		var sh := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.3
		cyl.height = 9.0
		sh.shape = cyl
		trunk.add_child(sh)
		root.add_child(trunk)
		trunk.global_position = home + b * Vector3(1.9 + 1.1 * k, 0.0, -4.0 - 1.5 * k)
		stood.append(trunk)
	for hold: int in [100, 118, 136, 154, 172]:
		var r := await _past(home, hold)
		_ok("ASE", float(r.get("leap", 0.0)) > OFF and float(r.get("step", 99.0)) <= TRUNK_STEP and float(r.loose) >= 0.0 and float(r.loose) <= OFF + 0.5,
			"past three trunks, let go after %d ticks: the mark leaps by %.1f degrees, the arrow turns by at most %.1f in a frame, %.1f off at the loose" % [hold, r.get("leap", 0.0), r.get("step", 99.0), r.loose])
	# he turns across the north with the bow drawn, and then walks past them (the owner's window: there the arrow still leapt)
	for owes: bool in [false, true]:
		RigActor.aim_owes = owes
		var r := await _round(home)
		RigActor.aim_owes = false
		var step := float(r.get("step", 0.0))
		_ok("ASL" if owes else "ASE", float(r.get("leap", 0.0)) > OFF and float(r.get("round", 0.0)) > PI and (step > TRUNK_STEP * 1.5 if owes else step <= TRUNK_STEP),
			"%sturned across the north first (the bow's angle counts %.2f): the mark leaps by %.1f degrees, the arrow turns by at most %.1f in a frame" % ["planted, more is owed than he is behind by, " if owes else "", r.get("round", 0.0), r.get("leap", 0.0), step])
	RigActor.aim_leaps = true
	var old := await _past(home, 172)
	RigActor.aim_leaps = false
	_ok("ASL", float(old.get("step", 0.0)) > TRUNK_STEP * 1.5, "planted, as it was: %.1f degrees in one frame" % old.get("step", 0.0))
	for t: Node in stood:
		t.queue_free()
	lv.world.teleport_player(a, home + Vector3.UP * 0.05)
	await _go(30)


## Past them after a turn: he draws looking away, turns with the string drawn the way that leads over the north, and only then walks.
func _round(home: Vector3) -> Dictionary:
	lv.world.teleport_player(a, home + Vector3.UP * 0.05)
	var lane := yaw
	var way := wrapf(lane + PI, -PI, PI)                   # the way he shoots, as RigActor counts it
	yaw = lane - signf(-way) * (PI - absf(way) + 0.6)
	await _go(40)
	counts_from = 110
	var furthest := [0.0]
	var walks := func() -> void:
		yaw = lane
		for i in 60:
			await physics_frame
		furthest[0] = absf(a._aim_yaw)
		Input.action_press(&"move_right")
	var r := await _shoot(270, walks)
	Input.action_release(&"move_right")
	counts_from = 0
	yaw = lane
	r.round = furthest[0]
	return r


func _past(home: Vector3, hold: int) -> Dictionary:
	lv.world.teleport_player(a, home + Vector3.UP * 0.05)
	await _go(40)
	Input.action_press(&"move_right")
	var r := await _shoot(hold)
	Input.action_release(&"move_right")
	return r


## A lane to shoot along while he walks `way` (as the lens sees it): he turns to where what lies under the crosshair stays the longest
## way off, or changes its distance least, over the five metres he goes. Past the edge of a near trunk the mark leaps from it into the
## field, the shot's way with it by up to 8 degrees, and once in some runs that fell into the very tick of the loose.
func _lane(way: Vector3) -> void:
	var space := a.get_world_3d().direct_space_state
	var best := INF
	var to := yaw
	for k in 48:
		var b := Basis(Vector3.UP, yaw + TAU * k / 48.0)
		var worst := 0.0
		var was := INF
		for i in 26:
			var eye := a.global_position + Vector3.UP * 1.62 + b * (way * 0.2 * i + Vector3(0.8, 0.0, 0.0))
			var ap := AimSolver.aim_point(space, eye, b * Vector3.FORWARD, lv.call(&"_player_shot_exclude"), a.global_position + Vector3.UP * 1.2)
			var off := rad_to_deg(atan(0.8 / maxf(float(ap["distance"]), 0.5)))
			worst = maxf(worst, off * 0.2 + (absf(off - was) if was != INF else 0.0))
			was = off
		if worst < best:
			best = worst
			to = yaw + TAU * k / 48.0
	yaw = to
	print("  a lane: the mark leaps by %.1f degrees at most along it" % best)
	await _go(50)


func _open() -> void:
	var from := a.global_position
	var spots: Array = []
	for i in 160:
		var p := from + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (90.0 + i * 0.8)
		p.y = lv.world.ground_y_at(p.x, p.z)
		var bad := 0.0
		for k in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0)
			for far: float in [5.0, 14.0]:
				bad += absf(lv.world.ground_y_at(p.x + d.x * far, p.z + d.z * far) - p.y) * (1.0 if far < 6.0 else 0.4)
		spots.append([bad, p])
	spots.sort_custom(func(l: Array, r: Array) -> bool: return float(l[0]) < float(r[0]))
	for n in 12:
		lv.world.teleport_player(a, (spots[n][1] as Vector3) + Vector3.UP * 0.05)
		yaw = a.rotation.y + PI
		await _go(90)
		var clear := a.is_on_floor() and not a.is_swimming
		for k in 24:
			var eye := a.global_position + Vector3.UP * 1.2
			var q := PhysicsRayQueryParameters3D.create(eye, eye + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0) * 10.0, AimSolver.AIM_MASK, [a.get_rid()])
			clear = clear and a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		if clear:
			print("  he stands %.0f m out, spot %d" % [a.global_position.distance_to(from), n])
			return
	_ok("AS0", false, "open ground outside the town")
