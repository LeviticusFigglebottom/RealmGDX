class_name SaddleFight
extends RefCounted
## Fighting from the saddle: the rider's half (stage four, round six). One per rider who may fight (RigActor.saddle), made by
## whoever holds the rules (ValleySaddle: the war saddle, the stamina, the multipliers) and gone when he gets down.
##
## A cut is the body's own blow (ActionFSM), played by the ride layer (RigAnimator._ride_fight) and landed by the strike host
## when the steel meets the body (DungeonFight.on_strike, MeleeContact), as on foot. Here is only what the saddle adds:
##   side    a plain press cuts to the side the foe is on (the locked one, else the nearest within reach soon, else where he looks);
##           a hafted point is thrust down at a foe before him
##   wait    let go too soon at a gallop, the arm stays up until the foe comes alongside (WAIT_MAX_S at most): the blade is there
##           when he is
##   lance   a polearm after a run-up at the gallop comes down by itself and is couched; the press braces it, and it strikes on
##           the tick its point reaches a body. Nothing is struck by a lance that did not touch.
##   twist   shooting, guarding and cutting turn him in the saddle toward where he aims, as far as a seat allows
##   horse   she checks at the shock of a lance, and flinches at a blow (HorseBody.struck)
## Lengths in metres, angles in radians; yaw as everywhere (atan2(x, z), + = to his left).

signal lance_ready                                 # it came down: the charge is on
signal struck(kind: StringName, res: Dictionary)   # &"swing" | &"lance", with what the foes answered (hit false: a miss)
signal refused(why: StringName)                    # &"no_shield" | &"bow_side"

const RUN_UP_M := 12.0
const COUCH_MPS := 7.5
const LOWER_S := 0.42            # the lance comes down in this
const RAISE_S := 0.6
const BRACE_S := 0.9             # a press braces it for this long
const BRACE_MPS := 4.0           # slower than this a couched lance is no charge: the key thrusts
const LANCE_SIDE := 0.80         # how far the point may be led to either side of her way ...
const LANCE_DOWN := 0.72         # ... and down to a man on foot
const LANCE_SEEK_M := 16.0
const LANCE_AT := 0.79           # of his height: the upper breast
const LANCE_LEVEL := 0.10        # rad down, as it is carried
const LANCE_DROP_S := Vector2(1.0, 0.22)     # it begins to come down this long before it meets him, and is down by then
const BUTT_LEFT_M := 0.28        # of the shaft behind his fist, under the arm, when it is couched
const LANCE_TOUCH_M := 0.05
const SHOCK_SPEED := 0.62        # what is left of her speed after a lance has struck
const WAIT_MAX_S := 0.9
const HASTE := 0.5               # a wind-up is cut to no less than this share of itself, for a foe who is alongside too soon
const WAIT_AHEAD_M := 0.45       # a cut meets a foe this far before the rider's own middle
const JAB_REACH_M := 1.75        # from the rider to where a jab has gone home
const SIDE_REACH_M := 2.6        # a foe further out to the side than this is not waited for
const CUT_REACH_X := 0.9         # metres the seat and the long downward cut add to a weapon's reach
const TWIST_GUARD := Vector2(-0.7, 1.6)      # right, left: what a rider can turn to in each trade
const TWIST_BOW := Vector2(-0.35, 2.5)
const TWIST_SHOT := Vector2(-2.3, 0.9)       # crossbow and sling, from the right hand
const TWIST_CUT := Vector2(-0.5, 0.5)
const LOW_MAX_M := 0.6           # a cut is bent down to a man who stands up to this much lower than her hooves

static var bends := true         # (tests set it false to show what it was: every cut fell as if he stood on her own ground)

var hb: HorseBody = null
var rider: RigActor = null
## () -> Array of lock-on rows (DungeonFight's fight_foes(...).get_lock_on_candidates). Unset: nobody.
var foes: Callable = Callable()
## (row, point: Vector3, speed: float) -> Dictionary: a lance's blow landed on `row`. Unset: a hit that hurts nobody.
var land_lance: Callable = Callable()
## (ctx: Dictionary) -> void: the rules' share of a cut (damage, stamina), on the blow as DungeonFight begins it.
var shape_cut: Callable = Callable()
var wait := true                 # (a test takes it away)
var locked_id := ""              # the host's locked target, if any
var look_yaw := 0.0              # world: where the player looks
var look_pitch := 0.0
var run_up := 0.0
var lance_down := 0.0            # 0 carried upright .. 1 couched
var lance_aim := Vector2.ZERO    # yaw (+ left), pitch (+ down) of the couched shaft from her way
var brace_t := 0.0               # seconds the lance is braced for yet
var shock := 0.0                 # 1 as a lance strikes, gone in half a second
var twist := 0.0                 # the trunk's turn in the saddle, now
var side := &"right"             # the side of the cut in hand
var far := 0.0                   # 0 .. 1: ... and whether he is at the end of the arm's reach to the side
var low := 0.0                   # m: how much lower than her hooves the man stands whom it is meant for (RigAnimator bends the cut by it)
var last := {}                   # what the last blow met
var _seg := []                   # the shaft last tick [butt, point]
var _announced := false
var _spent := false              # the lance has struck and is not up again yet
var _wait_t := 0.0
var _swing := -1                 # the FSM swing whose end is still to be told
var _landed := -1


func _init(p_hb: HorseBody = null, p_rider: RigActor = null) -> void:
	hb = p_hb
	rider = p_rider
	if rider != null:
		look_yaw = rider.face_yaw
		if not rider.hit_taken.is_connected(_on_hit):
			rider.hit_taken.connect(_on_hit)


func drop() -> void:
	if rider != null and is_instance_valid(rider):
		if rider.hit_taken.is_connected(_on_hit):
			rider.hit_taken.disconnect(_on_hit)
		if rider.fsm != null:
			rider.fsm.stay = false
			rider.fsm.haste = 1.0
	rider = null
	hb = null


# ------------------------------------------------------------------ what is in his hands

func arch() -> String:
	return String(rider.weapon.get_meta(&"archetype", "")) if rider != null and rider.weapon != null and is_instance_valid(rider.weapon) else ""


## A shaft with a point: it can be couched, and it is thrust, not swung, at a foe before him.
func hafted() -> bool:
	return arch() in ["ash_spear", "halberd"] and GearHolds.model(rider.weapon) != "javelin"


## How far the couched shaft is run out through his fist: it is held by the butt, a hand's breadth or two before the end, so
## that the point goes well before her head.
func haft_out() -> float:
	if lance_down <= 0.0 or not hafted():
		return 0.0
	return clampf(float(rider.weapon.get_meta(&"butt_m", 0.0)) - BUTT_LEFT_M, 0.0, 0.7) * smoothstep(0.2, 1.0, lance_down)


func shoots() -> bool:
	return arch() == "recurve_bow"


func casts() -> bool:
	return arch() == "spell_staff"


func has_board() -> bool:
	return rider != null and rider.rig != null and rider.rig.held(&"weapon_l") != null and not shoots()


## He looks this far round from her way (+ left).
func look_off() -> float:
	return wrapf(look_yaw - hb.heading, -PI, PI)


## The turn his trade allows him in the saddle.
func arc() -> Vector2:
	if shoots():
		return TWIST_SHOT if GearHolds.model(rider.weapon) in ["crossbow", "sling"] else TWIST_BOW
	return TWIST_GUARD


## Can what he shoots be brought to bear where he looks?
func bears() -> bool:
	var a := arc()
	var off := look_off()
	return off >= a.x - 0.12 and off <= a.y + 0.12


## Must what he holds be in his hand now? (For whoever puts weapons away: RigActor.) A shaft always: it is carried upright, and
## a lance is couched and strikes with no blow of the FSM's at all. Anything else while he strikes, guards or aims.
func wants_weapon() -> bool:
	return hafted() or lance_down > 0.0 or brace_t > 0.0 or hands_busy()


## Aiming, guarding or striking: the reins lie on her neck and she keeps her way; the stick leans her, it does not turn her to the view.
func hands_busy() -> bool:
	return rider != null and rider.fsm != null and (rider.fsm.is_attack() or rider.fsm.state == ActionFSM.State.BLOCK)


# ------------------------------------------------------------------ commands

func look(yaw: float, pitch: float) -> void:
	look_yaw = yaw
	look_pitch = pitch


## The attack key. True: the lance took it (nothing for the body's own blow to do).
func press() -> bool:
	if _spent:
		return true                      # (it has just struck: it is lifted before it strikes again, however fast he presses)
	if hafted() and lance_down > 0.35 and hb.speed >= BRACE_MPS:
		brace_t = BRACE_S
		return true
	return false


## The body's own blow for a press asking for `d` (&"auto": where the foe is).
func pick_dir(d: StringName) -> StringName:
	if shoots() or casts():
		return d if d != &"auto" else &"right"
	var row := mark()
	var off := _bearing(row) if not row.is_empty() else look_off()
	if hafted() and d in [&"auto", &"thrust", &"overhead"]:
		side = &"left" if off > 0.0 else &"right"
		return &"thrust"
	side = d if d in [&"right", &"left"] else (&"left" if off > 0.12 else &"right")
	return side


## The foe a cut is meant for: the locked one if he can be reached soon, else the nearest that can.
func mark() -> Dictionary:
	var best := {}
	var best_c := INF
	for row: Dictionary in rows():
		var to := _local(row)
		var out := absf(to.x) - float(row.get("radius", 0.45))
		if to.z < -1.2 or out > SIDE_REACH_M or to.z > maxf(3.2, hb.speed * 1.3):
			continue
		var c := Vector2(to.x, to.z).length() - (100.0 if String(row.get("id", "")) == locked_id and locked_id != "" else 0.0)
		if c < best_c:
			best_c = c
			best = row
	return best


func rows() -> Array:
	var out: Array = []
	if foes.is_valid():
		for r: Dictionary in foes.call():
			if bool(r.get("valid", true)):
				out.append(r)
	return out


# ------------------------------------------------------------------ each tick, before the body's own

func tick(dt: float) -> void:
	if hb == null or rider == null or not is_instance_valid(hb) or rider.fsm == null:
		return
	var fsm := rider.fsm
	if fsm.hitstop > 0.0:
		return
	run_up = run_up + hb.speed * dt if hb.speed >= COUCH_MPS else 0.0
	shock = maxf(0.0, shock - dt / 0.5)
	_tick_lance(dt)
	# Let go too soon: the arm waits for him.
	var hold := false
	var haste := 1.0
	if fsm.state == ActionFSM.State.WINDUP and not fsm.charging and not shoots() and not casts():
		var row := mark()
		if not row.is_empty() and hb.speed > 0.6:
			var to := _local(row)
			var on_side := (to.x > 0.0) == (side == &"left") or absf(to.x) < 0.5
			var ahead := WAIT_AHEAD_M
			if fsm.dir == &"thrust":
				var out := absf(to.x) + (0.3 if to.x > 0.0 else 0.0)      # (the point goes over to her near side: that much shorter)
				ahead = sqrt(maxf(0.1, JAB_REACH_M * JAB_REACH_M - out * out))
			var due := (to.z - ahead) / hb.speed      # until he is where the steel passes
			hold = on_side and due > _mid_active_s() and due < WAIT_MAX_S
			# Pressed late, or a slow blade at a fast pace: he winds up no longer than there is time for.
			var needs := fsm.windup_left()
			if on_side and wait and needs > 0.01:
				haste = clampf((due - _mid_active_s()) / needs, HASTE, 1.0)
		_wait_t = _wait_t + dt if hold else _wait_t
	else:
		_wait_t = 0.0
	if fsm.is_attack() and bends:
		var m := mark()
		if not m.is_empty():
			low = lerpf(low, clampf(hb.global_position.y - (m.get("feet", m.get("pos", hb.global_position)) as Vector3).y, 0.0, LOW_MAX_M), 1.0 - exp(-14.0 * dt))
			far = smoothstep(0.95, 1.2, absf(_local(m).x))
	else:
		low = 0.0
	fsm.haste = haste
	fsm.stay = wait and hold and _wait_t < WAIT_MAX_S
	# A cut that met nobody is told when it is over.
	if fsm.state == ActionFSM.State.ACTIVE:
		_swing = fsm.swing_id
	elif _swing >= 0:
		if _landed != _swing and not shoots() and not casts():
			_tell(&"swing", {"hit": false, "target_id": "", "damage": 0.0})
		_swing = -1
	_turn(dt)


func _mid_active_s() -> float:
	var c := rider.style.clip(rider.fsm.clip)
	var a: Array = c.get("active", [0.2, 0.3])
	var row := rider.fsm.attack_frames()
	return (float(row.get("a", 6)) / 60.0 if not row.is_empty() else float(a[1]) - float(a[0])) * 0.5


func _turn(dt: float) -> void:
	var fsm := rider.fsm
	var to := 0.0
	var lim := arc()
	if fsm.state == ActionFSM.State.BLOCK or (shoots() and (fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE] or (fsm.state == ActionFSM.State.RECOVER and fsm.state_t < 0.3))):
		to = clampf(look_off(), lim.x, lim.y)
	elif fsm.is_attack() and not casts():
		var row := mark()
		to = clampf(_bearing(row) if not row.is_empty() else 0.0, TWIST_CUT.x, TWIST_CUT.y) * (1.0 if fsm.state != ActionFSM.State.RECOVER else 0.5)
	twist = lerpf(twist, to, 1.0 - exp(-11.0 * dt)) if dt > 0.0 else to


# ------------------------------------------------------------------ the lance

func _tick_lance(dt: float) -> void:
	var seg: Array = rider.weapon_segment() if rider.weapon != null and is_instance_valid(rider.weapon) else []
	if not hafted():
		_spent = false
		lance_down = 0.0
		brace_t = 0.0
		_seg = []
		return
	if hb.speed < BRACE_MPS:
		brace_t = 0.0                    # she balked, or was reined in: the charge is over, the shaft comes up
	var on := run_up >= RUN_UP_M - COUCH_MPS * LOWER_S and not hb.blown and not hands_busy()
	if on and not _announced and run_up >= RUN_UP_M:
		_announced = true
		lance_ready.emit()
	if not on and brace_t <= 0.0:
		_announced = false
	lance_down = move_toward(lance_down, 1.0 if on or brace_t > 0.0 else 0.0, dt / (LOWER_S if on or brace_t > 0.0 else RAISE_S))
	if lance_down < 0.3:
		_spent = false
	# The point is led onto the man in her way.
	var row := _in_the_way()
	var want := Vector2(0.0, LANCE_LEVEL)
	if not row.is_empty():
		want = _aim_at(row)
	lance_aim = lance_aim.lerp(want, 1.0 - exp(-9.0 * dt))
	if brace_t > 0.0:
		brace_t -= dt
		if _seg.size() == 2 and seg.size() == 2 and lance_down > 0.6:
			var hit := _met(seg)
			if not hit.is_empty():
				_strike(hit[0], hit[1])
			elif brace_t <= 0.0:
				_tell(&"lance", {"hit": false, "target_id": "", "damage": 0.0})
	_seg = seg


## Who a couched lance is for: before her, near her line.
func _in_the_way() -> Dictionary:
	var best := {}
	var best_z := INF
	for row: Dictionary in rows():
		var to := _local(row)
		if to.z < 0.6 or to.z > LANCE_SEEK_M or absf(to.x) - float(row.get("radius", 0.45)) > 2.2:
			continue
		var z := to.z - (100.0 if String(row.get("id", "")) == locked_id and locked_id != "" else 0.0)
		if z < best_z:
			best_z = z
			best = row
	return best


## Yaw and pitch that bring the point onto his chest as she goes by: he will be a shaft's length off by then.
func _aim_at(row: Dictionary) -> Vector2:
	var fist := (rider.rig.sockets[&"weapon_r"] as Node3D).global_position if rider.rig != null else rider.global_position + Vector3.UP * 1.3
	var tip := _reach_m()
	var chest := (row.get("feet", row.get("point", Vector3.ZERO)) as Vector3) + Vector3.UP * float(row.get("height", 1.7)) * LANCE_AT
	var rel := Basis(Vector3.UP, hb.heading).inverse() * (chest - fist)
	var down := asin(clampf(-rel.y / tip, -0.2, sin(LANCE_DOWN)))
	var flat := tip * cos(down)
	# Carried level down the course, and brought down onto him in the last second (pointed at a man on foot from sixteen metres
	# off, it hung before her knees all the way).
	var left_s := (rel.z - flat) / maxf(hb.speed, 1.0)
	down = lerpf(minf(LANCE_LEVEL, down), down, smoothstep(LANCE_DROP_S.x, LANCE_DROP_S.y, left_s))
	return Vector2(asin(clampf(rel.x / flat, -sin(LANCE_SIDE), sin(LANCE_SIDE))), down)


## Where a jab is pointed: at the foe before him, or down past her shoulder on the side he looks.
func jab_aim() -> Vector2:
	var row := mark()
	if row.is_empty():
		return Vector2(clampf(look_off(), -0.5, 0.5), 0.45)
	# From the fist to where his chest will be as the point goes home.
	var fist := (rider.rig.sockets[&"weapon_r"] as Node3D).global_position
	var chest := (row.get("feet", row.get("point", Vector3.ZERO)) as Vector3) + Vector3.UP * float(row.get("height", 1.7)) * 0.68
	var left := 0.0
	if rider.fsm.state == ActionFSM.State.WINDUP:
		left = _mid_active_s()
	var rel := Basis(Vector3.UP, hb.heading).inverse() * (chest - fist) - Vector3(0.0, 0.0, hb.speed * left)
	return Vector2(clampf(atan2(rel.x, maxf(rel.z, 0.05)), -1.2, 1.1), clampf(atan2(-rel.y, Vector2(rel.x, rel.z).length()), 0.0, 0.9))


## From the fist to the point.
func _reach_m() -> float:
	var tip := rider.weapon.get_node_or_null("Tip") as Node3D
	var fist := rider.rig.sockets[&"weapon_r"] as Node3D
	return maxf(0.6, tip.global_position.distance_to(fist.global_position)) if tip != null else 1.4


## [row, point] of the body the shaft has gone into between the last tick and this one, or [].
func _met(seg: Array) -> Array:
	var best := []
	var best_g := LANCE_TOUCH_M
	for row: Dictionary in rows():
		if _local(row).z < -0.5:
			continue
		var boxes := MeleeContact.boxes_of(row)
		for i in 4:
			var u := float(i + 1) / 4.0
			var tip := (_seg[1] as Vector3).lerp(seg[1], u)
			var butt := (_seg[0] as Vector3).lerp(seg[0], u)
			var fore := [butt.lerp(tip, 0.55), tip]
			var g := MeleeContact.blade_gap(fore, row, boxes)
			if float(g[0]) < best_g:
				best_g = float(g[0])
				best = [row, g[1]]
				break
	return best


func _strike(row: Dictionary, point: Vector3) -> void:
	var speed := hb.speed
	brace_t = 0.0
	run_up = 0.0
	_announced = false
	_spent = true
	shock = 1.0
	hb.checked(SHOCK_SPEED)
	var res: Dictionary = land_lance.call(row, point, speed) if land_lance.is_valid() else {"hit": true, "target_id": String(row.get("id", "")), "damage": 0.0}
	res["speed_mps"] = speed
	res["point"] = point
	_tell(&"lance", res)


# ------------------------------------------------------------------ the strike host's questions (DungeonFight)

## A swing as DungeonFight begins it: the seat's reach, and the way this cut goes.
func on_swing(ctx: Dictionary) -> void:
	ctx["reach"] = float(ctx["reach"]) + CUT_REACH_X
	ctx["arc_cos"] = cos(deg_to_rad(80.0))
	ctx["arc_deg"] = 200.0
	if shape_cut.is_valid():
		shape_cut.call(ctx)


## Where the blade goes, for the choice of who is struck.
func strike_face() -> Vector3:
	var off := 0.0 if rider.fsm.dir == &"thrust" else (1.05 if side == &"left" else -1.05)
	return Vector3(sin(hb.heading + off), 0.0, cos(hb.heading + off))


func on_landed(res: Dictionary) -> void:
	_landed = rider.fsm.swing_id
	_tell(&"swing", res)


func _tell(kind: StringName, res: Dictionary) -> void:
	last = res
	struck.emit(kind, res)


# ------------------------------------------------------------------

## He was hit: she feels it.
func _on_hit(info: Dictionary) -> void:
	if hb != null and is_instance_valid(hb):
		hb.struck(info.get("push", Vector3.ZERO), bool(info.get("heavy", false)))


## A row's feet in her frame (x + to the left, z + ahead).
func _local(row: Dictionary) -> Vector3:
	var feet: Vector3 = row.get("feet", row.get("pos", row.get("point", Vector3.ZERO)))
	var d := feet - rider.global_position
	return Basis(Vector3.UP, hb.heading).inverse() * Vector3(d.x, 0.0, d.z)


func _bearing(row: Dictionary) -> float:
	var to := _local(row)
	return atan2(to.x, to.z)
