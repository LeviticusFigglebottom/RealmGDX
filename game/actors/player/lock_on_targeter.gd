class_name LockOnTargeter
extends RefCounted
## Lock-on for one player slot (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 2.5). One per PlayerController; it only
## picks and keeps a target. The controller turns the camera and the hero; a HUD adapter draws the marker.
##
## Candidates come from two places:
##   - nodes in group `lock_on_target` that expose `lock_on_point() -> Vector3` and
##     `is_lock_on_valid(slot: int) -> bool` (and optionally `lock_on_id() -> String`);
##   - `providers`: Callables returning Array[Dictionary] for things that are not nodes (the valley's
##     encounter enemies are rows from `combat_encounters.get_lock_on_candidates(slot)`).
## A candidate is {id: String, point: Vector3, valid: bool} plus anything the provider adds
## (name, hp, max_hp, state, windup_frac ...), which the HUD and the telegraph VFX read.
##
## Acquire: within 15 m of the hero, inside +/-35 degrees of the camera's flat forward, with a clear line
## on world collision (layer 1) from the camera. Score = angle in degrees + 2 x metres; lowest wins; ties
## go to the smaller id, never to chance. Break: beyond 20 m, no line of sight for 1.5 s, target invalid
## (then the nearest valid one within 8 m is taken, else the lock drops), or the button again.

signal target_changed(slot: int, target_id: String)

const GROUP := &"lock_on_target"
const ACQUIRE_RANGE_M := 15.0
const ACQUIRE_HALF_ANGLE_DEG := 35.0
const BREAK_RANGE_M := 20.0
const LOS_BREAK_SEC := 1.5
const RETARGET_RANGE_M := 8.0
const FELL_HOLD_SEC := 0.55       # P3: the view stays on a foe that falls this long before it turns to the next one
const SWITCH_FLICK_PX := 120.0
const SWITCH_FLICK_SEC := 0.15
const SWITCH_STICK_ON := 0.7      # right stick past this to one side asks for a switch
const SWITCH_STICK_REARM := 0.3   # and must come back under this before it can ask again
const SWITCH_MAX_ANGLE_DEG := 100.0
const SOFT_LOCK_DEG := 2.5
const SOFT_LOCK_RANGE_M := 40.0
const WORLD_MASK := 1

var slot := 0
var target_id := ""
var providers: Array[Callable] = []
var side_sign := 1.0             # which side the locked camera sits on (kept for the whole lock)
var _current: Dictionary = {}
var _los_lost_t := 0.0
var _fell_t := 0.0
var _flick_x := 0.0
var _flick_t := 0.0
var _switch_cool := 0.0
var _stick_armed := true


func _init(p_slot := 0) -> void:
	slot = p_slot


func has_target() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_target_q0()
	ValleyLife.QE("lock_on_targeter.has_target", _qt)
	return _qr


func has_target_q0() -> bool:
	return target_id != ""


## The current target's candidate row as of the last update ({} when not locked).
func current() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = current_q0()
	ValleyLife.QE("lock_on_targeter.current", _qt)
	return _qr


func current_q0() -> Dictionary:
	return _current


func target_point() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = target_point_q0()
	ValleyLife.QE("lock_on_targeter.target_point", _qt)
	return _qr


func target_point_q0() -> Vector3:
	return _current.get("point", Vector3.ZERO) as Vector3


func clear() -> void:
	var _qt := ValleyLife.QB()
	clear_q0()
	ValleyLife.QE("lock_on_targeter.clear", _qt)


func clear_q0() -> void:
	if target_id == "":
		return
	target_id = ""
	_current = {}
	_los_lost_t = 0.0
	target_changed.emit(slot, "")


## A named method of a node (Callable(self, &"rows")), never a lambda that uses `self`: that holds the node's bare address,
## and asking a freed node's lambda whether it is valid reads freed memory (tools/perf/freed_lambda_hammer.gd).
func add_provider(p: Callable) -> void:
	var _qt := ValleyLife.QB()
	add_provider_q0(p)
	ValleyLife.QE("lock_on_targeter.add_provider", _qt)


func add_provider_q0(p: Callable) -> void:
	if p.is_valid() and not providers.has(p):
		providers.append(p)


func remove_provider(p: Callable) -> void:
	var _qt := ValleyLife.QB()
	remove_provider_q0(p)
	ValleyLife.QE("lock_on_targeter.remove_provider", _qt)


func remove_provider_q0(p: Callable) -> void:
	providers.erase(p)


## Every candidate this slot may lock, valid or not.
func candidates(tree: SceneTree) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = candidates_q0(tree)
	ValleyLife.QE("lock_on_targeter.candidates", _qt)
	return _qr


func candidates_q0(tree: SceneTree) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if tree != null:
		for n: Node in tree.get_nodes_in_group(GROUP):
			if not is_instance_valid(n) or not n.has_method(&"lock_on_point"):   # signal_fit: ok as below
				continue
			# signal_fit: ok the door for a node that joins GROUP; only the camera's tests do today, the rest are `providers`
			var nid := String(n.call(&"lock_on_id")) if n.has_method(&"lock_on_id") else "node:%d" % n.get_instance_id()
			var ok := bool(n.call(&"is_lock_on_valid", slot)) if n.has_method(&"is_lock_on_valid") else true   # signal_fit: ok as above
			out.append({"id": nid, "point": n.call(&"lock_on_point") as Vector3, "valid": ok, "node": n})   # signal_fit: ok as above
	var live: Array[Callable] = []
	for p: Callable in providers:
		if not p.is_valid():
			continue
		live.append(p)
		var rows: Variant = p.call(slot)
		if rows is Array:
			for r_v: Variant in (rows as Array):
				if r_v is Dictionary and (r_v as Dictionary).has("id") and (r_v as Dictionary).has("point"):
					out.append(r_v as Dictionary)
	providers = live
	return out


static func _flat(v: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _flat_q0(v)
	ValleyLife.QE("lock_on_targeter._flat", _qt)
	return _qr


static func _flat_q0(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length_squared() > 0.000001 else Vector3.ZERO


static func _has_los(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _has_los_q0(space, from, to, exclude)
	ValleyLife.QE("lock_on_targeter._has_los", _qt)
	return _qr


static func _has_los_q0(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, exclude)
	return space.intersect_ray(q).is_empty()


## Whether a foe is in sight: its point (the chest) or its head. Round eleven: a low foe (a spider's point is half a metre up)
## behind ankle-high clutter (bones, silk on the floor) is in sight if its top is.
static func _in_sight(space: PhysicsDirectSpaceState3D, from: Vector3, row: Dictionary, exclude: Array[RID]) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _in_sight_q0(space, from, row, exclude)
	ValleyLife.QE("lock_on_targeter._in_sight", _qt)
	return _qr


static func _in_sight_q0(space: PhysicsDirectSpaceState3D, from: Vector3, row: Dictionary, exclude: Array[RID]) -> bool:
	var pt: Vector3 = row["point"]
	return _has_los(space, from, pt, exclude) or _has_los(space, from, pt + Vector3(0.0, maxf(0.3, float(row.get("height", 1.0)) * 0.4), 0.0), exclude)


## As _has_los, for a shot: it goes through a shrub.
static func _shot_reaches(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _shot_reaches_q0(space, from, to, exclude)
	ValleyLife.QE("lock_on_targeter._shot_reaches", _qt)
	return _qr


static func _shot_reaches_q0(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	return space == null or RangedArrowProjectile.shot_ray(space, PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, exclude)).is_empty()


## Signed flat angle in degrees from `fwd` to the direction hero -> point (+ = to the right of `fwd`).
static func side_angle_deg(hero: Vector3, fwd: Vector3, point: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = side_angle_deg_q0(hero, fwd, point)
	ValleyLife.QE("lock_on_targeter.side_angle_deg", _qt)
	return _qr


static func side_angle_deg_q0(hero: Vector3, fwd: Vector3, point: Vector3) -> float:
	var f := _flat(fwd)
	var d := _flat(point - hero)
	if f == Vector3.ZERO or d == Vector3.ZERO:
		return 0.0
	var right := Vector3(-f.z, 0.0, f.x)
	return rad_to_deg(atan2(d.dot(right), d.dot(f)))


## The acquire rule. Returns the winning candidate or {}.
func pick(rows: Array[Dictionary], hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID], max_range := ACQUIRE_RANGE_M,
		half_angle_deg := ACQUIRE_HALF_ANGLE_DEG, skip_id := "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pick_q0(rows, hero, cam_pos, cam_fwd, space, exclude, max_range, half_angle_deg, skip_id)
	ValleyLife.QE("lock_on_targeter.pick", _qt)
	return _qr


func pick_q0(rows: Array[Dictionary], hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID], max_range := ACQUIRE_RANGE_M,
		half_angle_deg := ACQUIRE_HALF_ANGLE_DEG, skip_id := "") -> Dictionary:
	var best: Dictionary = {}
	var best_score := INF
	for r: Dictionary in rows:
		if not bool(r.get("valid", true)) or String(r["id"]) == skip_id:
			continue
		var pt: Vector3 = r["point"]
		var dist := Vector2(pt.x - hero.x, pt.z - hero.z).length()
		if dist > max_range:
			continue
		var ang := absf(side_angle_deg(hero, cam_fwd, pt))
		if ang > half_angle_deg:
			continue
		if not _in_sight(space, cam_pos, r, exclude):
			continue
		var score := ang + 2.0 * dist
		if score < best_score - 0.0001 or (absf(score - best_score) <= 0.0001 and String(r["id"]) < String(best.get("id", "~"))):
			best = r
			best_score = score
	return best


## `lock_on` pressed with no target. True if something was locked.
## `face_fwd`: where the hero himself faces, given when a room's view has walked round him: the foe before his sword is then
## his to lock as well as one the view shows, and the nearer of the two is taken (in a small crypt the view looked down the
## passage and the lock went to a goblin at its far end, or to nobody, with a skeleton 2.5 m in front of him).
func acquire(tree: SceneTree, hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID], face_fwd := Vector3.ZERO) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = acquire_q0(tree, hero, cam_pos, cam_fwd, space, exclude, face_fwd)
	ValleyLife.QE("lock_on_targeter.acquire", _qt)
	return _qr


func acquire_q0(tree: SceneTree, hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID], face_fwd := Vector3.ZERO) -> bool:
	var rows := candidates(tree)
	var got := pick(rows, hero, cam_pos, cam_fwd, space, exclude)
	if face_fwd != Vector3.ZERO:
		var faced := pick(rows, hero, cam_pos, face_fwd, space, exclude)
		if not faced.is_empty() and (got.is_empty() or hero.distance_squared_to(faced["point"]) < hero.distance_squared_to(got["point"])):
			got = faced
			cam_fwd = face_fwd
	if got.is_empty():
		return false
	_set_target(got)
	# The camera stays on the side of the hero-target line it is already on, so locking never swings it across.
	var ang := side_angle_deg(hero, cam_fwd, got["point"] as Vector3)
	side_sign = 1.0 if ang >= 0.0 else -1.0
	return true


func _set_target(row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_set_target_q0(row)
	ValleyLife.QE("lock_on_targeter._set_target", _qt)


func _set_target_q0(row: Dictionary) -> void:
	target_id = String(row["id"])
	_current = row
	_los_lost_t = 0.0
	_fell_t = 0.0
	target_changed.emit(slot, target_id)


## Switch to the nearest candidate by flat angle on one side (-1 left, +1 right) of the current target.
func switch_target(tree: SceneTree, dir_sign: float, hero: Vector3, cam_pos: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = switch_target_q0(tree, dir_sign, hero, cam_pos, space, exclude)
	ValleyLife.QE("lock_on_targeter.switch_target", _qt)
	return _qr


func switch_target_q0(tree: SceneTree, dir_sign: float, hero: Vector3, cam_pos: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> bool:
	if target_id == "" or _switch_cool > 0.0:
		return false
	var to_cur := _flat(target_point() - hero)
	if to_cur == Vector3.ZERO:
		return false
	var best: Dictionary = {}
	var best_ang := INF
	for r: Dictionary in candidates(tree):
		if not bool(r.get("valid", true)) or String(r["id"]) == target_id:
			continue
		var pt: Vector3 = r["point"]
		if Vector2(pt.x - hero.x, pt.z - hero.z).length() > BREAK_RANGE_M:
			continue
		var ang := side_angle_deg(hero, to_cur, pt)
		if ang * dir_sign <= 0.5 or absf(ang) > SWITCH_MAX_ANGLE_DEG:
			continue                                  # the wrong side, or behind the hero
		if not _in_sight(space, cam_pos, r, exclude):
			continue
		if absf(ang) < best_ang - 0.0001 or (absf(absf(ang) - best_ang) <= 0.0001 and String(r["id"]) < String(best.get("id", "~"))):
			best = r
			best_ang = absf(ang)
	if best.is_empty():
		return false
	_set_target(best)
	_switch_cool = 0.25
	return true


## Mouse motion while locked: a flick of more than 120 px inside 0.15 s asks for a switch. Returns -1, 0, +1.
func feed_flick(rel_x: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = feed_flick_q0(rel_x)
	ValleyLife.QE("lock_on_targeter.feed_flick", _qt)
	return _qr


func feed_flick_q0(rel_x: float) -> int:
	if target_id == "":
		return 0
	if _flick_t <= 0.0 or signf(rel_x) != signf(_flick_x):
		_flick_x = 0.0
		_flick_t = SWITCH_FLICK_SEC
	_flick_x += rel_x
	if absf(_flick_x) >= SWITCH_FLICK_PX:
		var s := int(signf(_flick_x))
		_flick_x = 0.0
		_flick_t = 0.0
		return s
	return 0


## The look stick's horizontal axis (-1..1) while locked, once per poll: pushed past SWITCH_STICK_ON it asks
## for one switch to that side, then nothing until it has come back under SWITCH_STICK_REARM. Returns -1, 0, +1.
func feed_stick(axis_x: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = feed_stick_q0(axis_x)
	ValleyLife.QE("lock_on_targeter.feed_stick", _qt)
	return _qr


func feed_stick_q0(axis_x: float) -> int:
	if target_id == "":
		_stick_armed = true
		return 0
	var mag := absf(axis_x)
	if mag < SWITCH_STICK_REARM:
		_stick_armed = true
	elif _stick_armed and mag >= SWITCH_STICK_ON:
		_stick_armed = false
		return int(signf(axis_x))
	return 0


## Once per frame: refresh the target row and apply the break rules.
func update(dt: float, tree: SceneTree, hero: Vector3, cam_pos: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> void:
	var _qt := ValleyLife.QB()
	update_q0(dt, tree, hero, cam_pos, space, exclude)
	ValleyLife.QE("lock_on_targeter.update", _qt)


func update_q0(dt: float, tree: SceneTree, hero: Vector3, cam_pos: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> void:
	_flick_t = maxf(0.0, _flick_t - dt)
	_switch_cool = maxf(0.0, _switch_cool - dt)
	if target_id == "":
		return
	var rows := candidates(tree)
	var row: Dictionary = {}
	for r: Dictionary in rows:
		if String(r["id"]) == target_id:
			row = r
			break
	if not row.is_empty() and bool(row.get("fallen", false)) and _fell_t < FELL_HOLD_SEC:
		_fell_t += dt
		_current = row
		return
	if row.is_empty() or not bool(row.get("valid", true)):
		# Dead, downed or gone: take the nearest valid one within 8 m that he sees, else release. (It took one behind a wall.)
		var near: Dictionary = {}
		var near_d := INF
		for r: Dictionary in rows:
			if not bool(r.get("valid", true)) or String(r["id"]) == target_id:
				continue
			var pt: Vector3 = r["point"]
			var d := Vector2(pt.x - hero.x, pt.z - hero.z).length()
			if d <= RETARGET_RANGE_M and (d < near_d - 0.0001 or (absf(d - near_d) <= 0.0001 and String(r["id"]) < String(near.get("id", "~")))) \
					and _in_sight(space, cam_pos, r, exclude):
				near = r
				near_d = d
		if near.is_empty():
			clear()
		else:
			_set_target(near)
		return
	_current = row
	var p: Vector3 = row["point"]
	if Vector2(p.x - hero.x, p.z - hero.z).length() > BREAK_RANGE_M:
		clear()
		return
	if _in_sight(space, cam_pos, row, exclude):
		_los_lost_t = 0.0
	else:
		_los_lost_t += dt
		if _los_lost_t >= LOS_BREAK_SEC:
			clear()


## Soft-lock for aiming (spec 5.3): the valid candidate nearest the aim ray within `deg` degrees and 40 m,
## with line of sight, or {}. Never turns the camera.
func soft_lock(tree: SceneTree, origin: Vector3, forward: Vector3, space: PhysicsDirectSpaceState3D,
		exclude: Array[RID], deg := SOFT_LOCK_DEG) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = soft_lock_q0(tree, origin, forward, space, exclude, deg)
	ValleyLife.QE("lock_on_targeter.soft_lock", _qt)
	return _qr


func soft_lock_q0(tree: SceneTree, origin: Vector3, forward: Vector3, space: PhysicsDirectSpaceState3D,
		exclude: Array[RID], deg := SOFT_LOCK_DEG) -> Dictionary:
	if deg <= 0.0:
		return {}
	var best: Dictionary = {}
	var best_ang := deg
	var f := forward.normalized()
	for r: Dictionary in candidates(tree):
		if not bool(r.get("valid", true)):
			continue
		var to: Vector3 = (r["point"] as Vector3) - origin
		var dist := to.length()
		if dist < 0.5 or dist > SOFT_LOCK_RANGE_M:
			continue
		var ang := rad_to_deg(acos(clampf(to.normalized().dot(f), -1.0, 1.0)))
		if ang <= best_ang and _shot_reaches(space, origin, r["point"] as Vector3, exclude):
			best = r
			best_ang = ang
	return best
