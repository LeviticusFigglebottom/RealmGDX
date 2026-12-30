extends SceneTree
## Bow draw pose (gear/README: "the bow is held, not drawn"; WS10). The hero holds the recurve bow the way
## the valley equips it (RigActor family + stance from the loadout spec, the bow in weapon_r, which the rig's
## gear IK hands to the bow hand). At rest the string hand hangs low; at full draw (bow_draw_weight 1, what
## the valley sets while the attack button is held) the string is pulled back from the bow hand, the string
## hand is up at the shoulder by the face, the arrow points where he aims (level, up and down), the bow shows its
## full-draw frame and the arrow is nocked (feel/after/06f).
## Negative control: the same checks on the rest pose must fail (the held bow is not a drawn bow).
## Run: godot --headless --path game --script res://rig/tests/test_bow_draw_pose.gd

const DT := 1.0 / 60.0
const AIM_OFF := 3.0          # degrees
const DRAW_M := 0.30          # nock to bow hand: a drawn recurve, not a braced one

var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _settle(actor: RigActor, n: int) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))


## {draw: nock to bow hand, lift: string hand over its shoulder, line: shot line . facing} in metres.
func _measure(actor: RigActor, bow: Node3D) -> Dictionary:
	var b: Dictionary = actor.rig.bones
	var nock: Vector3 = (bow.get("nock") as Node3D).global_position
	var hl: Vector3 = (b[&"hand_l"] as Node3D).global_position
	var hr: Vector3 = (b[&"hand_r"] as Node3D).global_position
	var fwd := actor.global_transform.basis.z.normalized()
	return {draw = nock.distance_to(hl), lift = hr.y - (b[&"upper_arm_r"] as Node3D).global_position.y,
		line = (hl - nock).normalized().dot(fwd)}


## How far his bow hand trembles in a second and a half of holding, metres: off the mean of its own way over a fifth of a second, so that
## his breath and the last of the draw, slow both of them, are not counted.
func _shakes(actor: RigActor, how_tired: float) -> float:
	var hand := actor.rig.bones[&"hand_l"] as Node3D
	var way := PackedVector3Array()
	for i in 120:
		actor.anim.aim_off = Vector2.ZERO
		actor.anim.tired = how_tired
		actor.anim._bow_wind_t = 1.0
		actor.anim._bow_hold_t = 1.0
		actor.fsm.state = ActionFSM.State.WINDUP
		actor.anim.bow_draw_weight = 1.0
		actor._pose(actor.anim.evaluate(DT))
		way.append(actor.to_local(hand.global_position))
	var most := 0.0
	for i in range(36, way.size() - 6):
		var mean := Vector3.ZERO
		for k in range(-6, 7):
			mean += way[i + k] / 13.0
		most = maxf(most, way[i].distance_to(mean))
	return most


## Degrees between the drawn arrow and the way he aims, straight before him and `up` degrees over the level.
func _aimed(actor: RigActor, bow: Node3D, up: float) -> float:
	for i in 20:
		actor.anim.aim_off = Vector2(0.0, deg_to_rad(up))
		actor.anim.aim_w = 1.0 + DT / RigAnimator.AIM_UP_S      # (no wind-up runs here: the animator takes a tick's worth off again)
		actor._pose(actor.anim.evaluate(DT))
	var way := actor.global_transform.basis.orthonormalized() * RigAim.way(0.0, deg_to_rad(up))
	return rad_to_deg((bow.get("arrow_node") as Node3D).global_basis.z.angle_to(way))


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	var spec: Dictionary = WeaponLoadoutController._archetype_spec("recurve_bow")
	var bow := WeaponKit.make_archetype("recurve_bow")
	actor.family = &"ranged"
	actor.fsm.family = &"ranged"
	actor.anim.family = &"ranged"
	actor.set_weapon_stance(StringName(String(spec.get("stance_id", "bow_draw"))))
	actor.rig.hold(&"weapon_r", bow)
	actor.weapon = bow
	check(actor.anim.weapon_stance == &"bow_draw", "the recurve bow takes the bow stance (%s)" % actor.anim.weapon_stance)
	actor.anim.ready = true
	actor.anim.bow_draw_weight = 0.0
	check(bow.has_method(&"set_draw_amount"), "the recurve bow is the drawable voxel bow (VoxelGear.BowRig)")
	if not bow.has_method(&"set_draw_amount"):
		quit(1)
		return
	bow.call(&"set_draw_amount", 0.0)
	_settle(actor, 60)
	var rest := _measure(actor, bow)
	actor.anim.bow_draw_weight = 1.0
	bow.call(&"set_draw_amount", 1.0)
	_settle(actor, 60)
	var drawn := _measure(actor, bow)
	print("    rest:  draw %.3f m, string hand %+.3f m over its shoulder, shot line . facing %.2f" % [rest.draw, rest.lift, rest.line])
	print("    drawn: draw %.3f m, string hand %+.3f m over its shoulder, shot line . facing %.2f" % [drawn.draw, drawn.lift, drawn.line])
	check(float(drawn.draw) >= DRAW_M, "full draw: the string is pulled %.3f m back from the bow hand (at least %.2f)" % [drawn.draw, DRAW_M])
	check(float(drawn.lift) >= 0.0, "full draw: the string hand is up at the shoulder, not at the hip (%+.3f m)" % drawn.lift)
	# (it asked for 53 degrees or better, and the bow of build 34a68b2fa, held across him, went through)
	for up: float in [0.0, 30.0, -30.0]:
		var off := _aimed(actor, bow, up)
		check(off <= AIM_OFF, "full draw, aimed %.0f degrees up: the arrow lies %.1f degrees off the way it is aimed" % [up, off])
	RigAim.off = true
	var fault := _aimed(actor, bow, 30.0)
	RigAim.off = false
	check(fault > AIM_OFF * 2.0, "planted fault: without the aim it lies %.1f degrees off" % fault)
	check(float(rest.draw) < DRAW_M and float(rest.lift) < 0.0, "negative control: the bow at rest is held, not drawn (draw %.3f m, string hand %+.3f m)" % [rest.draw, rest.lift])
	check(float(bow.get("draw_amount")) >= 0.99, "the bow shows its full-draw frame (draw_amount %.2f)" % float(bow.get("draw_amount")))
	var arrow: Node3D = bow.get("arrow_node")
	check(arrow != null and arrow.visible, "an arrow is nocked at full draw")
	# The arms shake at full draw; more in one who is out of wind, and the arrow still goes where he aims to within a hand
	actor.fsm.begin_attack(&"right", true)
	var fresh := _shakes(actor, 0.0)
	var spent := _shakes(actor, 1.0)
	RigAnimator.bow_tires = false
	var lies := _shakes(actor, 1.0)
	RigAnimator.bow_tires = true
	check(fresh > 0.0005 and fresh < 0.008, "held at full draw his bow hand moves %.1f mm to and fro" % (fresh * 1e3))
	check(spent > fresh * 1.5 and spent < 0.03, "out of wind it shakes %.1f mm" % (spent * 1e3))
	check(lies < fresh * 1.5, "planted fault: one who never tires shakes %.1f mm" % (lies * 1e3))
	stage.queue_free()
	await process_frame
	print("BOW DRAW POSE: %d checks, %d failed" % [checks, fails])
	quit(fails)
