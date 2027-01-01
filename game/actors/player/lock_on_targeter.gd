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
## go to the smaller id, never to chance. Before the score comes what he does (rank()): who fights this hero now, then who fights
## another, then who only stands, sleeps or has not seen him, then the peaceful. One who fights him is taken up to 44 degrees off.
## The button pressed on one who only stands goes over to one who fights, instead of letting go. A row with `bystander` (a townsman, a guest) is locked only when the button asks
## for it: the lock never goes over to one from a foe that fell, a flick away from a foe never finds one,
## and no shot is drawn onto one. Break: beyond 20 m, no line of sight for 1.5 s, target invalid
## (then the nearest valid one within 8 m is taken, else the lock drops), or the button again.

signal target_changed(slot: int, target_id: String)

const GROUP := &"lock_on_target"
const ACQUIRE_RANGE_M := 15.0
const ACQUIRE_HALF_ANGLE_DEG := 35.0
const BREAK_RANGE_M := 20.0
const LOS_BREAK_SEC := 1.5
const RETARGET_RANGE_M := 8.0
const FIGHTS_HALF_ANGLE_DEG := 44.0
const SWITCH_STANDS_DEG := 30.0   # a flick finds one who only stands as if he stood so much further round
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
	return target_id != ""


## The current target's candidate row as of the last update ({} when not locked).
func current() -> Dictionary:
	return _current


func target_point() -> Vector3:
	return _current.get("point", Vector3.ZERO) as Vector3


func clear() -> void:
	if target_id == "":
		return
	target_id = ""
	_current = {}
	_los_lost_t = 0.0
	target_changed.emit(slot, "")


## A named method of a node (Callable(self, &"rows")), never a lambda that uses `self`: that holds the node's bare address,
## and asking a freed node's lambda whether it is valid reads freed memory (tools/perf/freed_lambda_hammer.gd).
func add_provider(p: Callable) -> void:
	if p.is_valid() and not providers.has(p):
		providers.append(p)


func remove_provider(p: Callable) -> void:
	providers.erase(p)


## Every candidate this slot may lock, valid or not.
func candidates(tree: SceneTree) -> Array[Dictionary]:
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
	var f := Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length_squared() > 0.000001 else Vector3.ZERO


static func _has_los(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, exclude)
	return space.intersect_ray(q).is_empty()


## Whether a foe is in sight: its point (the chest) or its head. Round eleven: a low foe (a spider's point is half a metre up)
## behind ankle-high clutter (bones, silk on the floor) is in sight if its top is.
static func _in_sight(space: PhysicsDirectSpaceState3D, from: Vector3, row: Dictionary, exclude: Array[RID]) -> bool:
	var pt: Vector3 = row["point"]
	return _has_los(space, from, pt, exclude) or _has_los(space, from, pt + Vector3(0.0, maxf(0.3, float(row.get("height", 1.0)) * 0.4), 0.0), exclude)


## As _has_los, for a shot: it goes through a shrub.
static func _shot_reaches(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	return space == null or RangedArrowProjectile.shot_ray(space, PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, exclude)).is_empty()


## Signed flat angle in degrees from `fwd` to the direction hero -> point (+ = to the right of `fwd`).
static func side_angle_deg(hero: Vector3, fwd: Vector3, point: Vector3) -> float:
	var f := _flat(fwd)
	var d := _flat(point - hero)
	if f == Vector3.ZERO or d == Vector3.ZERO:
		return 0.0
	var right := Vector3(-f.z, 0.0, f.x)
	return rad_to_deg(atan2(d.dot(right), d.dot(f)))


## What a candidate is to this hero, the lowest first. A row that says nothing of itself fights him.
const FIGHTS_HIM := 0
const FIGHTS := 1
const STANDS := 2
const PEACEFUL := 3
const NOT_IN_IT := ["idle", "sleep", "asleep", "return", "flee", "parted"]
static var fights_first := true          # (false: planted, test_lock_choice: a skeleton that waits is as good as the king)


static func rank(r: Dictionary, for_slot: int) -> int:
	if bool(r.get("bystander", false)) or bool(r.get("friendly", false)):
		return PEACEFUL
	if not fights_first:
		return FIGHTS_HIM if bool(r.get("hostile", true)) else PEACEFUL
	if not bool(r.get("hostile", true)):
		return STANDS if r.has("aggro") else PEACEFUL
	if not bool(r.get("aggro", true)):
		return STANDS
	if String(r.get("state", "")) in NOT_IN_IT:
		return STANDS
	var whom := int(r.get("target_slot", -1))
	return FIGHTS_HIM if whom < 0 or whom == for_slot else FIGHTS


## The acquire rule. Returns the winning candidate or {}: the lowest rank that is valid, in range, in cone and in sight, in it the best score.
func pick(rows: Array[Dictionary], hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID], max_range := ACQUIRE_RANGE_M,
		half_angle_deg := ACQUIRE_HALF_ANGLE_DEG, skip_id := "") -> Dictionary:
	var best: Dictionary = {}
	var best_rank := 9
	var best_score := INF
	for r: Dictionary in rows:
		if not bool(r.get("valid", true)) or String(r["id"]) == skip_id:
			continue
		var at := rank(r, slot)
		if at > best_rank:
			continue
		var pt: Vector3 = r["point"]
		var dist := Vector2(pt.x - hero.x, pt.z - hero.z).length()
		if dist > max_range:
			continue
		var ang := absf(side_angle_deg(hero, cam_fwd, pt))
		# who fights him is taken from the edge of the picture too, before one in the middle who only stands there
		if ang > (maxf(half_angle_deg, FIGHTS_HALF_ANGLE_DEG) if at == FIGHTS_HIM and fights_first and half_angle_deg == ACQUIRE_HALF_ANGLE_DEG else half_angle_deg):
			continue
		var score := ang + 2.0 * dist
		if at == best_rank and (score > best_score + 0.0001 or (absf(score - best_score) <= 0.0001 and String(r["id"]) >= String(best.get("id", "~")))):
			continue
		if not _in_sight(space, cam_pos, r, exclude):
			continue
		best = r
		best_rank = at
		best_score = score
	return best


## `lock_on` pressed with no target. True if something was locked.
## `face_fwd`: where the hero himself faces, given when a room's view has walked round him: the foe before his sword is then
## his to lock as well as one the view shows, and the nearer of the two is taken (in a small crypt the view looked down the
## passage and the lock went to a goblin at its far end, or to nobody, with a skeleton 2.5 m in front of him).
func acquire(tree: SceneTree, hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID], face_fwd := Vector3.ZERO) -> bool:
	var rows := candidates(tree)
	var got := pick(rows, hero, cam_pos, cam_fwd, space, exclude)
	if face_fwd != Vector3.ZERO:
		var faced := pick(rows, hero, cam_pos, face_fwd, space, exclude)
		if not faced.is_empty() and not got.is_empty() and rank(faced, slot) != rank(got, slot):
			if rank(faced, slot) < rank(got, slot):
				got = faced
				cam_fwd = face_fwd
		elif not faced.is_empty() and (got.is_empty() or hero.distance_squared_to(faced["point"]) < hero.distance_squared_to(got["point"])):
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
	target_id = String(row["id"])
	_current = row
	_los_lost_t = 0.0
	_fell_t = 0.0
	target_changed.emit(slot, target_id)


## The button on one who only stands, with somebody fighting him: over to that one. False: nobody better, the lock lets go.
func to_who_fights(tree: SceneTree, hero: Vector3, cam_pos: Vector3, cam_fwd: Vector3, space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> bool:
	if target_id == "" or not fights_first or rank(_current, slot) < STANDS:
		return false
	var got := pick(candidates(tree), hero, cam_pos, cam_fwd, space, exclude, ACQUIRE_RANGE_M, ACQUIRE_HALF_ANGLE_DEG, target_id)
	if got.is_empty() or rank(got, slot) >= STANDS:
		return false
	_set_target(got)
	return true


## Switch to the nearest candidate by flat angle on one side (-1 left, +1 right) of the current target.
func switch_target(tree: SceneTree, dir_sign: float, hero: Vector3, cam_pos: Vector3,
		space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> bool:
	if target_id == "" or _switch_cool > 0.0:
		return false
	var to_cur := _flat(target_point() - hero)
	if to_cur == Vector3.ZERO:
		return false
	var best: Dictionary = {}
	var best_ang := INF
	var from_foe := not bool(current().get("bystander", false))
	for r: Dictionary in candidates(tree):
		if not bool(r.get("valid", true)) or String(r["id"]) == target_id or (from_foe and bool(r.get("bystander", false))):
			continue
		var pt: Vector3 = r["point"]
		if Vector2(pt.x - hero.x, pt.z - hero.z).length() > BREAK_RANGE_M:
			continue
		var ang := side_angle_deg(hero, to_cur, pt)
		if ang * dir_sign <= 0.5 or absf(ang) > SWITCH_MAX_ANGLE_DEG:
			continue                                  # the wrong side, or behind the hero
		if not _in_sight(space, cam_pos, r, exclude):
			continue
		var aside := bool(r.get("bystander", false))
		if not best.is_empty() and aside != bool(best.get("bystander", false)):
			if not aside:
				best = r
				best_ang = absf(ang) + (SWITCH_STANDS_DEG if rank(r, slot) == STANDS else 0.0)
			continue
		var far := absf(ang) + (SWITCH_STANDS_DEG if rank(r, slot) == STANDS else 0.0)
		if far < best_ang - 0.0001 or (absf(far - best_ang) <= 0.0001 and String(r["id"]) < String(best.get("id", "~"))):
			best = r
			best_ang = far
	if best.is_empty():
		return false
	_set_target(best)
	_switch_cool = 0.25
	return true


## Mouse motion while locked: a flick of more than 120 px inside 0.15 s asks for a switch. Returns -1, 0, +1.
func feed_flick(rel_x: float) -> int:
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
		# Dead, downed or gone: take the nearest valid one within 8 m that he sees (who fights him within 15 m first), else release. (It took one behind a wall.)
		var near: Dictionary = {}
		var near_d := INF
		var near_rank := 9
		for r: Dictionary in rows:
			if not bool(r.get("valid", true)) or String(r["id"]) == target_id or bool(r.get("bystander", false)):
				continue
			var pt: Vector3 = r["point"]
			var d := Vector2(pt.x - hero.x, pt.z - hero.z).length()
			var at := rank(r, slot)
			if d <= (ACQUIRE_RANGE_M if at == FIGHTS_HIM and r.has("aggro") else RETARGET_RANGE_M) and at <= near_rank \
					and (at < near_rank or d < near_d - 0.0001 or (absf(d - near_d) <= 0.0001 and String(r["id"]) < String(near.get("id", "~")))) \
					and _in_sight(space, cam_pos, r, exclude):
				near = r
				near_d = d
				near_rank = at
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
	if deg <= 0.0:
		return {}
	var best: Dictionary = {}
	var best_ang := deg
	var f := forward.normalized()
	for r: Dictionary in candidates(tree):
		if not bool(r.get("valid", true)) or bool(r.get("bystander", false)):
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
