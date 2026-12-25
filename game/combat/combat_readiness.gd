class_name CombatReadiness
extends RefCounted
## combat-anim 12-17 (the lead's ruling): the hero is relaxed unless a fight is near. One per PlayerController,
## so one per player slot; it holds no global state. On guard (`ready`) when he attacked, blocked, dodged, shoved,
## aimed a bow, cast, is locked on, was hit, or a foe that knows of him is within FOE_M; and for `linger_s` after
## the last of these. `always` (pref gameplay.always_on_guard) keeps him on guard. Both are client prefs read live
## by PlayerController.apply_client_prefs.
##
## Presentation only: relaxed or ready, an attack, block or dodge starts on the same frame with the same timing
## and reach (RigAnimator snaps to the guard the moment one starts; game/rig/tests/test_relaxed_no_cost.gd).

const FOE_M := 12.0
const SCAN_S := 0.25          # the foe scan runs four times a second
const DEFAULT_LINGER_S := 6.0
## Out of a fight a polearm stands upright; where the room overhead is less than its top (a door's lintel, an
## awning) it is tipped forward (RigAnimator.low_carry). One ray up from the head, four times a second.
const UPRIGHT: Array[String] = ["ash_spear", "halberd", "great_dane_axe", "lucerne_warhammer"]
const UPRIGHT_TOP_M := 2.2
const HEAD_M := 1.45

var linger_s := DEFAULT_LINGER_S
var always := false
var ready := false
var _since := 1e9             # seconds since the last cue
var _scan_t := 0.0
var _foe_near := false
var _hit := false
var low_carry := false


## Connects to the actor's hit signal (a blow taken is a cue). Safe to call again with a new actor.
func watch(actor: RigActor) -> void:
	if actor != null and not actor.hit_taken.is_connected(_on_hit):
		actor.hit_taken.connect(_on_hit)


func _on_hit(_info: Dictionary) -> void:
	_hit = true


## Ticks once per frame. `locked`: lock-on held. `lock`: the slot's LockOnTargeter (its candidates are the foes).
func tick(dt: float, actor: RigActor, locked: bool, lock: LockOnTargeter, tree: SceneTree) -> bool:
	var zzt := Time.get_ticks_usec()
	var cue := _hit or locked or cue_now(actor)
	zzt = LoadTrace.zz(zzt, "combat_readiness.gd tick:44")
	_hit = false
	zzt = LoadTrace.zz(zzt, "combat_readiness.gd tick:45")
	_scan_t -= dt
	zzt = LoadTrace.zz(zzt, "combat_readiness.gd tick:46")
	if _scan_t <= 0.0:
		_scan_t = SCAN_S
		_foe_near = foe_near(actor, lock, tree)
		low_carry = room_low(actor)
		if actor != null and actor.anim != null:
			actor.anim.low_carry = low_carry
	zzt = LoadTrace.zz(zzt, "combat_readiness.gd tick:52")
	if cue or _foe_near:
		_since = 0.0
	else:
		_since += dt
	zzt = LoadTrace.zz(zzt, "combat_readiness.gd tick:56")
	ready = always or _since <= linger_s
	zzt = LoadTrace.zz(zzt, "combat_readiness.gd tick:57")
	return ready


## What the actor is doing right now that puts him on guard.
static func cue_now(actor: RigActor) -> bool:
	if actor == null or actor.fsm == null:
		return false
	var f := actor.fsm
	if f.is_attack() or f.state in [ActionFSM.State.BLOCK, ActionFSM.State.DODGE, ActionFSM.State.SHOVE,
			ActionFSM.State.HITSTUN, ActionFSM.State.STAGGER]:
		return true
	return actor.anim != null and (actor.anim.bow_draw_weight > 0.01 or actor.anim.cast_charge > 0.01)


## A foe that knows of him within FOE_M: a valid lock-on candidate whose row does not say it is unaware
## (`aware` false, or a resting state).
static func foe_near(actor: RigActor, lock: LockOnTargeter, tree: SceneTree) -> bool:
	return not foes_near(actor, lock, tree, FOE_M).is_empty()


## The lock-on rows of all such foes within `within` metres of him.
static func foes_near(actor: RigActor, lock: LockOnTargeter, tree: SceneTree, within: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if actor == null or lock == null or tree == null:
		return out
	var at := actor.global_position
	for row: Dictionary in lock.candidates(tree):
		if not bool(row.get("valid", true)):
			continue
		if (row.get("point", at + Vector3(1e6, 0, 0)) as Vector3).distance_to(at) > within:
			continue
		if knows_of_him(row):
			out.append(row)
	return out


## `aggro` is what the encounters and the bestiaries themselves fight by: a foe who has it counts whatever his state says (one
## between two blows, or who stands and waits his turn, may say "idle"). Without it the state decides.
static func knows_of_him(row: Dictionary) -> bool:
	var state := String(row.get("state", ""))
	if state in ["dead", "defeated", "yielded"]:
		return false
	if bool(row.get("aggro", false)):
		return true
	return bool(row.get("aware", true)) and not state in ["idle", "asleep", "sleeping", "patrol"]


## True when an upright-carried polearm would meet something overhead: a ray up from his head to the haft's top.
static func room_low(actor: RigActor) -> bool:
	if actor == null or actor.weapon == null or not actor.is_inside_tree():
		return false
	if not String(actor.weapon.get_meta(&"archetype", "")) in UPRIGHT:
		return false
	var space := actor.get_world_3d().direct_space_state
	if space == null:
		return false
	var up := actor.global_transform.basis.y.normalized()
	var q := PhysicsRayQueryParameters3D.create(actor.global_position + up * HEAD_M, actor.global_position + up * (UPRIGHT_TOP_M + 0.05), 1)
	q.exclude = [actor.get_rid()]
	return not space.intersect_ray(q).is_empty()
