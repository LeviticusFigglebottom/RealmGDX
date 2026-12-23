extends SceneTree
## The free hand of one who fights with one hand and has no shield (the owner, 23 December: "stiff ... arm on the left"):
## on guard half closed before the chest, the elbow by the ribs, never quite still; up before the face while a foe's blow is on
## its way; back and out in his own blow; and no jump on any of these ways. Tall and small, seven weapons.
##   godot --headless --path game --script res://rig/tests/test_free_hand.gd [-- plant=1]
## `plant=1`: the hand as it was (RigAnimator.free_hand off): must fail.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const ARMS := ["rondel_dagger", "arming_sword", "falchion", "flanged_mace", "battle_axe", "rapier", "sling"]
const DT := 1.0 / 60.0
const HAND_TICK := 0.14          # m: test_at_ease's
const BLOW_TICK := 0.24          # in his own blow the whole body goes with it

var _n := 0
var _bad := 0
var _plant := false


func _initialize() -> void:
	_plant = "plant=1" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _ok(what: String, ok: bool, more := "") -> void:
	_n += 1
	_bad += 0 if ok else 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if more == "" else " -- " + more])


func _run() -> void:
	for body: Array in [["tall", "tall"], ["small", "short"]]:
		for arch: String in ARMS:
			if GearHolds.make(arch) == null:
				print("  (no %s here)" % arch)
				continue
			var w: Dictionary = (Sheet.PEOPLE["shirt"] as Dictionary).duplicate()
			w.arch = arch
			w.height = body[1]
			var a := Sheet.dressed(root, w)
			await process_frame
			_one(a, "%s, %s" % [body[0], arch])
			a.queue_free()
			await process_frame
	print("FREE HAND: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad > 0 else 0)


## One tick; the hand where it is, in his own axes.
func _tick(a: RigActor) -> Vector3:
	a.fsm.tick(DT)
	a._pose(a.anim.evaluate(DT))
	if _plant:
		a.anim.free_hand = false
	return a.global_transform.affine_inverse() * (a.rig.bones[&"hand_l"] as Node3D).global_position


func _go(a: RigActor, ticks: int) -> Dictionary:
	var out := {"low": Vector3.INF, "high": -Vector3.INF, "step": 0.0, "end": Vector3.ZERO}
	var was := _tick(a)
	for i in ticks:
		var p := _tick(a)
		out.step = maxf(out.step, p.distance_to(was))
		out.low = (out.low as Vector3).min(p)
		out.high = (out.high as Vector3).max(p)
		was = p
	out.end = was
	return out


func _one(a: RigActor, who: String) -> void:
	var inv := a.global_transform.affine_inverse()
	a.anim.ready = true
	_go(a, 120)
	var still := _go(a, 240)
	var hand: Vector3 = still.end
	var neck := (inv * (a.rig.bones[&"head"] as Node3D).global_position).y
	var hips := (inv * (a.rig.bones[&"hips"] as Node3D).global_position).y
	var elbow := inv * (a.rig.bones[&"lower_arm_l"] as Node3D).global_position
	var chest := inv * (a.rig.bones[&"torso"] as Node3D).global_position
	_ok("%s: on guard the hand is before the chest" % who, hand.y > lerpf(hips, neck, 0.45) and hand.y < neck and hand.z > chest.z + 0.15, "%.2f m up, neck %.2f, hips %.2f" % [hand.y, neck, hips])
	_ok("%s: the elbow by the ribs, under the hand" % who, absf(elbow.x - chest.x) < 0.36 and elbow.y < hand.y, "%.2f m from the middle" % absf(elbow.x - chest.x))
	_ok("%s: half closed" % who, a.anim.lone_hand())
	var sway := ((still.high as Vector3) - (still.low as Vector3)).length()
	_ok("%s: it moves with the breath, a little" % who, sway > 0.012 and sway < 0.08 and still.step < 0.004, "%.1f cm, %.2f cm in a tick" % [sway * 100.0, still.step * 100.0])
	a.anim.ward(0.8)
	var up := _go(a, 30)
	_ok("%s: a foe winds up: the hand goes up before the face" % who, (up.end as Vector3).y > neck - 0.02 and (up.end as Vector3).z > chest.z + 0.15, "%.2f m, the neck %.2f" % [(up.end as Vector3).y, neck])
	var down := _go(a, 90)
	_ok("%s: and comes down again" % who, (down.end as Vector3).distance_to(hand) < 0.06, "%.2f m off" % (down.end as Vector3).distance_to(hand))
	_ok("%s: without a jump" % who, maxf(up.step, down.step) < HAND_TICK, "%.1f cm in a tick" % (maxf(up.step, down.step) * 100.0))
	if a.anim.get_effective_weapon_stance() == &"sling":
		return
	for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
		a.fsm.begin_attack(dir, false, false)
		var was := _tick(a)
		var step := 0.0
		var out := 0.0
		for i in 70:
			var on := a.fsm.state == ActionFSM.State.ACTIVE
			var p := _tick(a)
			step = maxf(step, p.distance_to(was))
			was = p
			if on or a.fsm.state == ActionFSM.State.ACTIVE:
				out = maxf(out, Vector2(p.x - hand.x, p.z - hand.z).length())
		_ok("%s: in his own blow (%s) it goes out for balance" % [who, dir], out > 0.12, "%.2f m" % out)
		_ok("%s: and does not jump (%s)" % [who, dir], step < BLOW_TICK, "%.1f cm in a tick" % (step * 100.0))
		_go(a, 40)
